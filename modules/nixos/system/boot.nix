{
  tags = ["desktop"];
  platforms = ["linux"];
  module = {
    pkgs,
    config,
    lib,
    inputs,
    ...
  }: {
    options.custom.boot.enable =
      (lib.mkEnableOption "systemd-boot, latest kernel, and plymouth")
      // {default = true;};

    config = lib.mkIf config.custom.boot.enable {
      boot = {
        kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;
        kernel.sysctl."vm.max_map_count" = 2147483642;
        loader.systemd-boot.enable = true;
        loader.efi.canTouchEfiVariables = true;
      };
      services.bootvine.enable = true;
    };
  };
}
