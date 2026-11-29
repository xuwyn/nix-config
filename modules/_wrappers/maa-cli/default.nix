{
  flakeInputs,
  types,
  ...
} @ adios: {
  inputs.nixpkgs.from = {parent}: parent.nixpkgs;

  options = {
    package = {
      type = types.derivation;
      default =
        adios.promise ({inputs}:
          inputs.nixpkgs.pkgs.callPackage ./package.nix {inputs = flakeInputs;});
    };

    profile = {
      type = types.path;
      default = adios.promise ({inputs}:
        if inputs.nixpkgs.pkgs.stdenv.hostPlatform.isDarwin
        then ./profiles/playcover.json
        else ./profiles/waydroid.json);
    };

    configDir = {
      type = types.derivation;
      default = adios.promise ({
        options,
        inputs,
      }:
        inputs.nixpkgs.pkgs.runCommand "maa-config" {} ''
          mkdir -p $out/profiles
          ln -s ${options.profile} $out/profiles/default.json
          ln -s ${./tasks} $out/tasks
        '');
    };
  };

  result = adios.promise ({
    options,
    inputs,
  }: let
    pkgs = inputs.nixpkgs.pkgs;
    lib = pkgs.lib;
  in
    pkgs.symlinkJoin {
      pname = "maa-cli-wrapped";
      version = options.package.version;
      paths = [options.package];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        wrapProgram $out/bin/maa \
          ${lib.optionalString pkgs.stdenv.hostPlatform.isLinux
          "--prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath [pkgs.stdenv.cc.cc.lib pkgs.zlib]}"} \
          --set MAA_CONFIG_DIR ${options.configDir}
      '';
      meta = options.package.meta;
    });
}
