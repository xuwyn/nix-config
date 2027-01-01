{
  platform = "darwin";
  module = {
    config,
    users,
    lib,
    pkgs,
    ...
  }: let
    installLabel = "system/org.nixos.nix-secrets-activate";
    wipeLabel = "system/org.nixos.nix-secrets-wipe";
    kick = label: "/bin/launchctl kickstart -k ${label}";
  in {
    # disable nix-secrets default activation services
    launchd.daemons.nix-secrets-activate.serviceConfig = {
      RunAtLoad = lib.mkForce false;
      KeepAlive = lib.mkForce false;
    };

    # neededForUsers is always false on darwin but disable it anyway
    launchd.daemons.nix-secrets-activate-before-users.serviceConfig = {
      RunAtLoad = lib.mkForce false;
      KeepAlive = lib.mkForce false;
    };

    # wipe secrets
    # https://github.com/unnamed-systems/nix-secrets/blob/066b63f92e22c0029d4ce5c4215fb8036cd691a2/crates/nix-secrets-activate/src/main.rs#L138-L150
    # https://github.com/unnamed-systems/nix-secrets/blob/066b63f92e22c0029d4ce5c4215fb8036cd691a2/crates/nix-secrets-activate/src/main.rs#L456
    launchd.daemons.nix-secrets-wipe = {
      script = ''
        rm -rf "${config.nix-secrets.baseDir}" /run/.nix-secrets

        # nothing to detach if the directory doesn't exist
        if [ ! -d "${config.nix-secrets.generationsDir}" ]; then
          exit 0
        fi

        # mount lists the real path at /private/var/run/
        mountpoint=$(realpath "${config.nix-secrets.generationsDir}")

        # every disk mounted there, newest first
        devices=$(/sbin/mount \
          | /usr/bin/awk -v path="$mountpoint" '$3 == path { print $1 }' \
          | /usr/bin/tail -r)

        for device in $devices; do
          /sbin/umount -f "$device" && /usr/bin/hdiutil detach "$device" \
            || echo "failed to remove $device" >&2
        done
      '';
      serviceConfig = {
        RunAtLoad = false;
        StandardErrorPath = "/var/log/nix-secrets-wipe.log";
      };
    };

    # install at login if key present, wipe at logout
    launchd.user.agents.nix-secrets-session = {
      serviceConfig = {
        ProgramArguments = [
          "/bin/sh"
          "-c"
          ''
            trap 'sudo -n ${kick wipeLabel}' TERM EXIT
            if /usr/sbin/ioreg -r -c IOUSBHostDevice | /usr/bin/grep -q '"idVendor" = 4176'; then
              sudo -n ${kick installLabel}
            else
              sudo -n ${kick wipeLabel}
            fi
            tail -f /dev/null &
            wait $!
          ''
        ];
        KeepAlive = true;
        RunAtLoad = true;
      };
    };

    # pick up changed secrets on rebuild, only if they're already installed
    # https://github.com/unnamed-systems/nix-secrets/blob/066b63f92e22c0029d4ce5c4215fb8036cd691a2/crates/nix-secrets-activate/src/main.rs#L838-L905
    # https://github.com/unnamed-systems/nix-secrets/blob/066b63f92e22c0029d4ce5c4215fb8036cd691a2/crates/nix-secrets-activate/src/main.rs#L974-L978
    system.activationScripts.postActivation.text = lib.mkAfter ''
      if [ -e "${config.nix-secrets.generationsDir}/nix-secrets-anchor" ]; then
        ${kick installLabel}
      fi
    '';

    security.sudo.extraConfig = ''
      ${lib.head users} ALL=(root) NOPASSWD: ${kick installLabel}, ${kick wipeLabel}
    '';
  };
}
