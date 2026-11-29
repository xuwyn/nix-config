{promise, ...}: {
  options = {
    scripts.default = promise ({inputs, ...}: let
      inherit (inputs.nixpkgs) pkgs;
    in
      with pkgs.mpvScripts; [
        autoload
        modernz
        thumbfast
        mpris
      ]);
    configFile.default = ./mpv.conf;
  };
}
