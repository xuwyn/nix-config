{
  targets = ["apricot"];
  module = {
    self,
    system,
    config,
    pkgs,
    lib,
    inputs,
    ...
  }: let
    wm = self.wrapperModules.${system};
    kitty = wm.kitty {fontSize = "10";};
    zeditor = wm.zeditor {};
  in {
    imports = [inputs.mac-app-util.darwinModules.default];

    environment.systemPackages = with wm; [
      kitty
      zeditor
      (zellij {})
      (cava {})
      (bottom {})
      (btop {})
      (yazi {})
      (spicetify {})
      (maa-cli {})
      (nvf {})
      (ff {})
    ];

    # necessary for gui apps launched from Spotlight to load the correct config
    hj.xdg.config.files = {
      "kitty/kitty.conf".source = "${kitty}/kitty/kitty.conf";
      "zed/settings.json".source = zeditor.settingsFile;
    };

    custom = {
      ssh.hosts = {
        puffin = {};
        mango = {};
        capybara = {};
        lettuce = {};
        nopal = {};
        "nopal.local" = {};
        "puffin.local" = {};
        "mango.local" = {};
        "capybara.local" = {};
        "lettuce.local" = {};
      };

      deploy.controller.enable = true;
    };
  };
}
