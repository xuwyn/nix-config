{
  platforms = ["linux"];
  module = {
    pkgs,
    config,
    lib,
    ...
  }: {
    options.custom.nix-ld.enable =
      (lib.mkEnableOption "dynamic libraries for fhs stuffs")
      // {default = true;};

    config = lib.mkIf config.custom.nix-ld.enable {
      programs.nix-ld = {
        enable = true;
        libraries = with pkgs; [
          stdenv.cc.cc
          stdenv.cc.cc.lib
          zlib
        ];
      };
    };
  };
}
