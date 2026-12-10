{
  types,
  promise,
  ...
}: {
  inputs = {
    mkWrapper.from = {parent}: parent.mkWrapper;
    nixpkgs.from = {parent}: parent.nixpkgs;
  };

  options = {
    package = {
      type = types.derivation;
      default = promise ({inputs}: inputs.nixpkgs.pkgs.swayimg);
    };

    initLuaFile = {
      type = types.pathLike;
      default = ./init.lua;
    };

    extraPackages = {
      type = types.listOf types.derivation;
      default = promise ({inputs}:
        with inputs.nixpkgs.pkgs; [
          imagemagick
          wl-clipboard
        ]);
      description = "Packages added to the wrapper's PATH.";
    };
  };

  inputs.mkWrapper.options = promise (
    {
      options,
      inputs,
    }: {
      inherit (options) package;
      flags = [
        "--config"
        "${options.initLuaFile}"
      ];
      wrapperArgs = ''
        --prefix PATH : ${inputs.nixpkgs.lib.makeBinPath options.extraPackages}
      '';
    }
  );

  result = promise ({results}: results.mkWrapper);
}
