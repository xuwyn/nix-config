{
  hjemCompat = true;
  module = {
    self,
    lib,
    config,
    users,
    system,
    ...
  }: let
    cfg = config.custom.git;
  in {
    options.custom.git.enable =
      (lib.mkEnableOption "Install the git wrapper and its SSH key secrets")
      // {default = true;};

    config = lib.mkIf cfg.enable (let
      git = self.wrapperModules.${system}.git {};
    in {
      environment.systemPackages = [git];
      hj.packages = [git];

      nix-secrets.secrets = let
        owner = lib.head users;
        recipients = ["lettuce" "xuwyn"];
      in {
        git_key = {
          inherit owner recipients;
          path = "${config.hj.directory}/.ssh/id_ed25519";
        };
        git_key_pub = {
          inherit owner recipients;
          path = "${config.hj.directory}/.ssh/id_ed25519.pub";
        };
      };
    });
  };
}
