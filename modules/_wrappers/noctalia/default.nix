{
  types,
  flakeInputs,
  # username,
  promise,
  merge,
  ...
}: {
  options = {
    desktop = {
      type = types.attrs;
      default = {
        monitors = [];
        showBattery = false;
      };
    };

    package.default = promise ({inputs}: flakeInputs.noctalia.packages.${inputs.nixpkgs.pkgs.stdenv.hostPlatform.system}.default);
    # package.default = promise ({inputs}: let
    #   pkgs = inputs.nixpkgs.pkgs;
    # in
    #   pkgs.writeShellScriptBin "noctalia" ''
    #     exec /home/${username}/Projects/noctalia/build-debug/noctalia "$@"
    #   ''
    #   // {
    #     pname = "noctalia";
    #     meta.mainProgram = "noctalia";
    #   });

    extraSettings = {
      type = types.attrs;
      default = {};
      merge = merge.attrs.recursively;
    };

    settings.default = promise ({
      options,
      inputs,
    }:
      inputs.nixpkgs.lib.recursiveUpdate
      (import ./settings.nix {
        inherit (options.desktop) monitors showBattery;
        inherit (inputs.nixpkgs) lib;
      })
      options.extraSettings);
  };

  result = promise ({
    results,
    options,
    inputs,
  }: let
    inherit (inputs.nixpkgs) lib pkgs;
    noctalia-config = options.configFile or ((pkgs.formats.toml {}).generate "noctalia.toml" options.settings);
  in
    results.mkWrapper.overrideAttrs (old: {
      buildCommand =
        old.buildCommand
        + ''
          ${lib.getExe options.package} config validate ${noctalia-config}
        '';
    }));
}
