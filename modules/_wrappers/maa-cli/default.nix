{
  flakeInputs,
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
      default = promise (
        {inputs}: inputs.nixpkgs.pkgs.callPackage ./package.nix {inputs = flakeInputs;}
      );
    };

    profile = {
      type = types.pathLike;
      default = promise (
        {inputs}:
          if inputs.nixpkgs.pkgs.stdenv.hostPlatform.isDarwin
          then ./profiles/playcover.json
          else ./profiles/waydroid.json
      );
    };

    tasks = {
      type = types.pathLike;
      default = ./tasks;
    };
  };

  inputs.mkWrapper.options = promise (
    {
      options,
      inputs,
    }: let
      pkgs = inputs.nixpkgs.pkgs;
    in {
      inherit (options) package;
      binaryPaths = ["$out/bin/maa"];
      symlinks = {
        "$out/config/profiles/default.json" =
          if options ? profile
          then options.profile
          else null;
        "$out/config/tasks" =
          if options ? tasks
          then options.tasks
          else null;
      };
      environment = {
        MAA_CONFIG_DIR = "$out/config";
      };
      wrapperArgs =
        if pkgs.stdenv.hostPlatform.isLinux
        then "--prefix LD_LIBRARY_PATH : ${pkgs.lib.makeLibraryPath [pkgs.stdenv.cc.cc.lib pkgs.zlib]}"
        else "";
    }
  );

  result = promise ({results}: results.mkWrapper);
}
