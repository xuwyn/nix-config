{
  platforms = ["linux"];
  module = {
    config,
    lib,
    pkgs,
    inputs,
    system,
    ...
  }: {
    options.custom.yubikey.enable =
      (lib.mkEnableOption "Enable yubikey support for nix-secrets")
      // {default = true;};

    config = lib.mkIf config.custom.yubikey.enable {
      # Read: https://themaxmur.github.io/RS-Key/linux.html#nixos-declarative
      environment.systemPackages = with pkgs; [
        yubikey-manager # ykman
        libfido2 # fido2-token, fido2-assert
        opensc # opensc-tool -l, pkcs11
        pcsc-tools # pcsc_scan
        age-plugin-yubikey # age in yubikey format
      ];

      services.pcscd.enable = true;

      # Let a non-root user (e.g. over SSH) talk to pcscd. Without this, CCID works
      # only as root and `ykman`/`gpg --card-status` fail from an SSH session.
      security.polkit.extraConfig = ''
        polkit.addRule(function(action, subject) {
          if ((action.id == "org.debian.pcsc-lite.access_pcsc" ||
               action.id == "org.debian.pcsc-lite.access_card") &&
              subject.isInGroup("wheel")) {
            return polkit.Result.YES;
          }
        });
      '';

      # Yubikey is used as key for nix-secrets' user secrets
      # needs a systemd service to restart nix-secrets decryption if key is detected
      services.udev.extraRules = ''
        ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device", \
          ENV{ID_VENDOR_ID}=="1050", ENV{ID_SMARTCARD_READER}=="1", \
          TAG+="systemd", ENV{SYSTEMD_WANTS}+="nix-secrets-yubikey.service"
      '';

      systemd.services.nix-secrets-yubikey = {
        description = "Reactivate nix-secrets when a YubiKey is detected";
        wants = ["pcscd.service"];
        after = ["pcscd.service" "nix-secrets-activate.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStartPre = "${pkgs.coreutils}/bin/sleep 2"; # let pcscd enumerate the card
          ExecStart = "${config.systemd.package}/bin/systemctl restart nix-secrets-activate.service";
        };
      };

      # NOTE: nix-secrets-activate's polling takes lots of resources if an incorrect key is inserted
      # need to be manually stopped (switching back to the correct key does not work)
      # also might fuck up rebuild process too if it's left running 🫠
      systemd.services.nix-secrets-activate.serviceConfig.TimeoutStartSec = "30s";
    };
  };
}
