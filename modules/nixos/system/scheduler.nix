{
  platforms = ["linux"];
  tags = ["desktop"];
  module = {
    pkgs,
    config,
    lib,
    ...
  }: let
    cfg = config.custom.scheduler;
  in {
    options.custom.scheduler.enable =
      (lib.mkEnableOption "sched-ext scheduler and ananicy-cpp auto-nice daemon")
      // {default = true;};

    config = lib.mkIf cfg.enable {
      # Please read https://wiki.cachyos.org/configuration/sched-ext/
      services.scx-loader = {
        enable = lib.mkDefault true;
        config = {
          scheduler = lib.mkDefault "scx_lavd";
          extraArgs = lib.mkDefault ["--autopower"];
        };
      };

      services.ananicy = {
        enable = lib.mkDefault true;
        package = pkgs.ananicy-cpp;
        rulesProvider = pkgs.ananicy-rules-cachyos;
      };
    };
  };
}
