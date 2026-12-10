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
    owner = lib.head users;
    sopsFile = ./sops/git.yaml;
  in {
    options.custom.git.enable =
      (lib.mkEnableOption "Install the git wrapper and its SSH key secrets")
      // {default = true;};

    config = lib.mkIf cfg.enable (let
      git = self.wrapperModules.${system}.git {};
    in {
      environment.systemPackages = [git];
      hj.packages = [git];

      sops.secrets = {
        git_key = {
          inherit owner sopsFile;
          path = "${config.hj.directory}/.ssh/id_ed25519";
        };
        git_key_pub = {
          inherit owner sopsFile;
          path = "${config.hj.directory}/.ssh/id_ed25519.pub";
        };
      };
    });
  };
}
