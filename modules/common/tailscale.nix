{
  config,
  lib,
  inputs,
  system,
  ...
}: let
  cfg = config.custom.tailscale;
  authKey = config.nix-secrets.secrets.tailscale_key.path;

  # based on the `system` and not pkgs/config to avoid infinite recursion
  isLinux = lib.hasSuffix "-linux" system;
  isDarwin = lib.hasSuffix "-darwin" system;
in {
  options.custom.tailscale.enable =
    lib.mkEnableOption "Tailscale daemon, authenticated with the secret auth key"
    // {default = true;};

  config = lib.mkIf cfg.enable (lib.mkMerge [
    {
      nix-secrets.secrets.tailscale_key = {
        recipients = ["allHosts"]; # NOTE: do not use mkDefault for recipients
      };

      # can't set authKey here cause darwin does not have the same option (╯`Д´）╯︵ ┻━┻
      services.tailscale = {
        enable = true;
        package = inputs.nixpkgs.legacyPackages.${system}.tailscale;
      };
    }

    (lib.optionalAttrs isLinux {
      services.tailscale = {
        authKeyFile = authKey;
        extraUpFlags = lib.mkDefault ["--advertise-tags=tag:personal"];
      };

      # allow traffic from tailscale
      networking = {
        nftables.enable = true;
        firewall = {
          enable = true;
          trustedInterfaces = [config.services.tailscale.interfaceName];
          allowedUDPPorts = [config.services.tailscale.port];
          checkReversePath = "loose";
        };
      };

      # Force tailscaled to use nftables (Critical for clean nftables-only systems)
      # This avoids the "iptables-compat" translation layer issues.
      systemd.services.tailscaled.serviceConfig.Environment = [
        "TS_DEBUG_FIREWALL_MODE=nftables"
      ];

      # Optimization: Prevent systemd from waiting for network online
      # (Optional but recommended for faster boot with VPNs)
      systemd.network.wait-online.enable = false;
      boot.initrd.systemd.network.wait-online.enable = false;
    })

    (lib.optionalAttrs isDarwin {
      # nix-darwin has no authKeyFile, so authenticate from a launchd job
      launchd.daemons.tailscale-auth.serviceConfig = {
        Label = "com.tailscale.auth";
        ProgramArguments = [
          "/bin/sh"
          "-c"
          "${config.services.tailscale.package}/bin/tailscale up --auth-key=file:${authKey} --advertise-tags=tag:personal"
        ];
        WatchPaths = ["/var/run/tailscaled.socket"];
        RunAtLoad = false;
      };
    })
  ]);
}
