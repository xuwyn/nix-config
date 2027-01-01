{
  types,
  flakeInputs,
  username,
  promise,
  ...
}: {
  inputs = {
    nixpkgs.from = {parent}: parent.nixpkgs;
  };

  options = {
    package = {
      type = types.derivation;
      default = promise ({inputs}: flakeInputs.umbriel.packages.${inputs.nixpkgs.pkgs.stdenv.hostPlatform.system}.default);
    };

    desktop = {
      type = types.attrs;
      default = {
        startupCommands = [];
        monitors = [];
        cursor = {
          name = "Bibata-Modern-Ice";
          size = "24";
        };
        terminal = "kitty";
        browser = "firefox";
        editor = "nvim";
      };
    };

    extraSettings = {
      type = types.attrs;
      default = {};
    };

    extraWindowRules = {
      type = types.listOf types.attrs;
      default = [];
    };

    extraAnimation = {
      type = types.attrs;
      default = {};
    };

    extraEnvironment = {
      type = types.attrs;
      default = {};
    };

    extraKeybinds = {
      type = types.attrs;
      default = {};
    };

    settings = {
      type = types.attrs;
      default = promise ({
        options,
        inputs,
      }: let
        inherit (inputs.nixpkgs) lib;
      in
        (lib.recursiveUpdate (import ./settings.nix {
            inherit (options) desktop;
            inherit username lib;
          })
          options.extraSettings)
        // {
          window_rule = import ./windowrules.nix ++ options.extraWindowRules;
          animation = lib.recursiveUpdate (import ./animation.nix) options.extraAnimation;
          environment =
            lib.recursiveUpdate (import ./environment.nix {
              inherit (options) desktop;
            })
            options.extraEnvironment;
          keybinds =
            lib.recursiveUpdate (import ./keybinds.nix {
              inherit (options) desktop;
              inherit lib;
            })
            options.extraKeybinds;
        });
    };
  };

  result = promise ({
    options,
    inputs,
  }: let
    inherit (inputs.nixpkgs) lib pkgs;
    configFile = (pkgs.formats.toml {}).generate "umbriel-config.toml" options.settings;
    umbriel = "${options.package}/bin/umbriel";

    # inject -c when run bare (the session/service case) or with -s,
    # leave subcommands like config-replace untouched
    umbriel-wrapped = pkgs.writeShellScript "umbriel" ''
      if [ "$#" -eq 0 ] || [ "$1" = "-s" ]; then
        set -- -c ${lib.escapeShellArg configFile} "$@"
      fi
      exec ${umbriel} "$@"
    '';

    # hot reload service
    unitExec = ''
      ExecStart=$out/bin/umbriel
      ExecReload=$out/bin/umbriel config-replace ${configFile}
      X-ReloadIfChanged=true
      X-RestartIfChanged=false
    '';
  in
    pkgs.symlinkJoin {
      pname = "umbriel";
      inherit (options.package) version;
      paths = [options.package];
      meta = options.package.meta;
      passthru.providedSessions = ["umbriel"];
      passthru.configFile = configFile; # expose this for hjem on non-nixos
      postBuild = ''
        ${umbriel} config validate -c ${configFile}

        rm $out/bin/umbriel
        ln -s ${umbriel-wrapped} $out/bin/umbriel

        rm $out/share/systemd/user/umbriel.service
        substitute ${options.package}/share/systemd/user/umbriel.service $out/share/systemd/user/umbriel.service \
          --replace-fail "ExecStart=${umbriel}" "${unitExec}"
      '';
    });
}
