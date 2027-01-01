{
  config,
  lib,
  users,
  system,
  inputs,
  ...
}: let
  cfg = config.custom.deploy;

  isLinux = lib.hasSuffix "-linux" system;
  isDarwin = lib.hasSuffix "-darwin" system;

  activateRsCommand = "/nix/store/*/activate-rs";
  canaryRmGlob = "/tmp/deploy-rs-canary-*";
in {
  options.custom.deploy = {
    enable =
      lib.mkEnableOption "deploy-rs support: deploy user assertion and sudoers rules"
      // {default = true;};

    controller.enable = lib.mkEnableOption "controller role: this host can deploy to other hosts";
  };

  config = lib.mkIf cfg.enable (lib.mkMerge [
    # Target side
    {
      assertions = [
        {
          assertion = config.custom.users ? deploy;
          message = ''
            deploy-rs requires a user named "deploy" to be declared in
            this host's users, but none was found.
          '';
        }
      ];
    }

    (lib.optionalAttrs isLinux (let
      deployers = lib.filterAttrs (_: u: u.isDeployer) config.custom.users;
    in {
      security.sudo.extraRules = lib.optional (deployers != {}) {
        users = lib.attrNames deployers;
        commands =
          map (command: {
            inherit command;
            options = ["NOPASSWD"];
          }) [
            activateRsCommand
            "/run/current-system/sw/bin/rm ${canaryRmGlob}"
          ];
      };
    }))

    (lib.optionalAttrs isDarwin {
      environment.etc."sudoers.d/deploy".text = ''
        deploy ALL=(root) NOPASSWD: ${activateRsCommand}, /bin/rm ${canaryRmGlob}
      '';
    })

    # Controller side
    (lib.mkIf cfg.controller.enable {
      environment.systemPackages = [inputs.deploy-rs.packages.${system}.default];

      nix-secrets.secrets.deploy_key = {
        owner = lib.head users;
        recipients = ["xuwyn"];
        path = "${config.hj.directory}/.ssh/deploy_key";
      };
    })
  ]);
}
