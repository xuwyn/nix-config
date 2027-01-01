{
  platforms = ["linux"];
  module = {
    config,
    lib,
    host,
    options,
    ...
  }: {
    options.custom.network.enable =
      (lib.mkEnableOption "Hostname, firewall, NetworkManager, avahi, and sshd")
      // {default = true;};

    config = lib.mkIf config.custom.network.enable {
      networking = {
        hostName = host;
        firewall = {
          enable = lib.mkDefault true;
          allowedTCPPorts = [22];
        };
        networkmanager.enable = lib.mkDefault true;
        timeServers = options.networking.timeServers.default ++ ["pool.ntp.org"];
      };

      services = {
        avahi = {
          enable = true;
          nssmdns4 = true;
          openFirewall = true; # port 5353
        };
        openssh = {
          enable = true;
          settings = {
            PermitRootLogin = "no";
            PasswordAuthentication = false;
            KbdInteractiveAuthentication = false;
          };
          ports = [22];
        };
      };

      # tailscale can potentially trigger start-limit-hit on boot
      # increase restart limit for nscd only (2027-01-01)
      systemd.services.nscd.startLimitBurst = 20;
    };
  };
}
