{
  platforms = ["darwin"];
  module = {
    config,
    lib,
    host,
    ...
  }: {
    options.custom.network.enable =
      (lib.mkEnableOption "Hostname, application firewall, and sshd")
      // {default = true;};

    config = lib.mkIf config.custom.network.enable {
      networking = {
        hostName = host;
        computerName = host;
        applicationFirewall.enable = true;
      };

      services.openssh = {
        enable = true;
        # same settings as nixos' openssh
        extraConfig = ''
          PermitRootLogin no
          PasswordAuthentication no
          KbdInteractiveAuthentication no
        '';
      };
    };
  };
}
