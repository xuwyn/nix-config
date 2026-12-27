{
  outputs = args: let
    inputs = import ./.tack {overrides = args.tackOverrides or {};};
    inherit (inputs.nixpkgs) lib;

    systems = ["x86_64-linux" "aarch64-darwin" "aarch64-linux"];
    perSystem = f: lib.genAttrs systems (system: f inputs.nixpkgs.legacyPackages.${system} system);

    overlays = import ./modules/_overlays {
      inherit inputs;
      inherit (args) self;
    };

    username = "wyn";
    flakePath = "nix-config"; # relative to $HOME

    # Thanks iynaix! <3
    remina = import ./lib/remina.nix {
      inherit inputs;
      inherit (args) self;
    };

    reminaOutputs = remina.mkReminaOutputs {
      modules = [./modules];
      inherit overlays;
      specialArgs = {
        users = [username "deploy"];
        inherit flakePath;
      };
      nixos = {
        mango.tags = ["desktop" "nvidia"];
        nopal.tags = ["desktop"];
        lettuce.tags = ["wsl"];
      };
      rpi.puffin.tags = ["rpi5" "server"];
      darwin.apricot.tags = ["desktop"];
      hjem."${username}@capybara".tags = ["desktop"];
    };

    deployOutputs = import ./deploy.nix {
      inherit inputs lib;
      inherit (reminaOutputs) nixosConfigurations darwinConfigurations;
    };

    ci = import ./ci.nix {
      inherit lib;
      inherit (reminaOutputs) nixosConfigurations darwinConfigurations;
    };

    wrappersDir = ./modules/_wrappers;

    wrapperModules = perSystem (_: system: let
      pkgs = import inputs.nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
      inherit (inputs.adios) adios;
      root.modules = adios.lib.inject [
        inputs.adios-wrappers.wrapperModules
        (adios.lib.importModules {
          directory = wrappersDir;
          args =
            adios
            // {
              flakeInputs = inputs; # to differentiate from adios' inputs
              inherit username flakePath;
            };
        })
        {nixpkgs.options.pkgs.default = pkgs;}
      ];
    in
      (adios.eval root).modules);

    # filter only locally declared wrappers
    localWrappers = lib.concatLists (lib.mapAttrsToList (
        name: type:
          if type == "directory"
          then lib.optional (builtins.pathExists (wrappersDir + "/${name}/default.nix")) name
          else lib.optional (lib.hasSuffix ".nix" name) (lib.removeSuffix ".nix" name)
      )
      (builtins.readDir wrappersDir));

    isoConfigurations = lib.listToAttrs (lib.concatMap (
      system:
        lib.mapAttrsToList (name: iso: lib.nameValuePair "${name}-${system}" iso) (
          import ./iso.nix {
            inherit inputs lib system;
            inherit (args) self;
          }
        )
    ) ["x86_64-linux" "aarch64-linux"]);
  in {
    inherit (reminaOutputs) darwinConfigurations hjemConfigurations;
    nixosConfigurations = reminaOutputs.nixosConfigurations // isoConfigurations;
    inherit (deployOutputs) deploy checks;
    inherit (ci) ciChecks ciMatrix;
    inherit wrapperModules;

    formatter = perSystem (pkgs: _: pkgs.alejandra);

    # `nix run github:xuwyn/nix-config#<wrapped-package>`
    packages = perSystem (_: system:
      builtins.mapAttrs (_: module: module {})
      (lib.getAttrs localWrappers wrapperModules.${system}));
  };
}
