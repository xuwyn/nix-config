{
  tags = ["server"];
  platforms = ["linux"];
  module = {
    config,
    lib,
    inputs,
    system,
    ...
  }: let
    cfg = config.custom.atticd;
    domain = config.custom.attic.tailscaleDomain;
    unstableNixpkgs = inputs.nixpkgs.legacyPackages.${system};
  in {
    options.custom.atticd = {
      enable =
        (lib.mkEnableOption "Enable attic server")
        // {default = true;};
      device = lib.mkOption {
        type = lib.types.str;
        description = "Disk UUID for atticd storage";
      };
      port = lib.mkOption {
        type = lib.types.port;
        default = 8080;
        description = "Port atticd listens on (internal, behind nginx)";
      };
    };

    config = lib.mkIf cfg.enable {
      services.tailscale.extraUpFlags = ["--advertise-tags=tag:server"];

      # attic-server
      environment.systemPackages = [unstableNixpkgs.attic-server];
      nix-secrets.secrets.atticd_env = {
        recipients = ["servers"];
      };
      services.atticd = {
        enable = true;
        package = unstableNixpkgs.attic-server;
        environmentFile = config.nix-secrets.secrets.atticd_env.path;
        settings = {
          listen = "127.0.0.1:${toString cfg.port}";
          database.url = "postgres://atticd@localhost/atticd?host=/run/postgresql";
          storage = {
            type = "local";
            path = "/mnt/atticd/storage";
          };
          compression = {type = "zstd";};
          chunking = {
            nar-size-threshold = 64 * 1024; # 64 KiB
            min-size = 16 * 1024; # 16 KiB
            avg-size = 64 * 1024; # 64 KiB
            max-size = 256 * 1024; # 256 KiB
          };
        };
      };

      # Mount atticd storage
      fileSystems."/mnt/atticd" = {
        inherit (cfg) device;
        fsType = "ext4";
        options = ["noatime"];
      };

      # postgresl only stores metadata
      services.postgresql = {
        enable = true;
        ensureDatabases = ["atticd"];
        ensureUsers = [
          {
            name = "atticd";
            ensureDBOwnership = true;
          }
        ];
      };

      systemd.services.atticd = {
        after = ["postgresql.service"];
        requires = ["postgresql.service"];
      };

      # generate tailscale certs
      systemd.services.tailscale-cert-renew = {
        after = ["tailscaled.service"];
        wants = ["tailscaled.service"];
        serviceConfig = {
          Type = "oneshot";
          ExecStartPre = "${unstableNixpkgs.tailscale}/bin/tailscale wait";
        };
        script = ''
          ${unstableNixpkgs.tailscale}/bin/tailscale cert \
            --cert-file /var/lib/atticd-certs/tailscale.crt \
            --key-file /var/lib/atticd-certs/tailscale.key \
            ${domain}
          chown root:${config.services.nginx.group} /var/lib/atticd-certs/tailscale.key
          chmod 640 /var/lib/atticd-certs/tailscale.key
          ${config.systemd.package}/bin/systemctl reload-or-restart nginx.service
        '';
      };

      systemd.timers.tailscale-cert-renew = {
        wantedBy = ["timers.target"];
        timerConfig = {
          OnBootSec = "2min";
          OnCalendar = "weekly";
        };
      };

      # fix permission
      systemd.tmpfiles.rules = [
        "d /var/lib/atticd-certs 0750 root ${config.services.nginx.group} -"
        "d /mnt/atticd/storage 0750 atticd atticd -"
      ];

      # setup nginx for tailscale
      services.nginx = {
        enable = true;
        package = unstableNixpkgs.nginxMainline;
        recommendedProxySettings = true;
        recommendedTlsSettings = true;
        recommendedGzipSettings = true;
        recommendedOptimisation = true;
        sslCiphers = "AES256+EECDH:AES256+EDH:!aNULL";
        virtualHosts = {
          ${domain} = {
            onlySSL = true;
            sslCertificate = "/var/lib/atticd-certs/tailscale.crt";
            sslCertificateKey = "/var/lib/atticd-certs/tailscale.key";
            locations."/" = {
              proxyPass = "http://127.0.0.1:${toString cfg.port}";
              # remove payload size limit
              extraConfig = ''
                client_max_body_size 0;
              '';
            };
          };
        };
      };

      # open port 443 on tailscale0
      networking.firewall.interfaces."tailscale0".allowedTCPPorts = [443];
    };
  };
}
