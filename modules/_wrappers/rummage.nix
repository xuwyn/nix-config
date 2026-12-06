{
  types,
  merge,
  promise,
  flakeInputs,
  ...
}: {
  inputs = {
    mkWrapper.from = {parent}: parent.mkWrapper;
    nixpkgs.from = {parent}: parent.nixpkgs;
  };

  options = {
    settings = {
      type = types.attrs;
      merge = merge.attrs.recursively;
      default = {
        interface.language = "system";

        sidebar.expand_folders = true;

        windows = {
          reuse = true;
          separate_settings = true;
        };

        animations = {
          enabled = false;
          events.directory_open = "none";
        };

        appearance = {
          keep_parent_column = true;
          background_opacity = 1;
          transparent_settings = false;
          palette_source = "auto";
          color_scheme = "system";
          preview_position = "right";
        };

        font = {
          family = "sans-serif";
          size = 13.0;
          monospace = "monospace";
        };

        open.programs = true;

        pointer = {
          double_click_ms = 400;
          double_click_distance = 4;
        };

        icon = {
          theme = "builtin";
          follow_accent = true;
        };

        startup.mode = "home";

        keyboard = {
          type_to_jump = false; # conflict with yazi
          preset = "yazi";
          wrap = true;
          vim = true;
        };

        previews = {
          media = true;
          pdf = true;
        };

        bindings = [
          {
            id = "goto-pictures";
            context = "files";
            keys = ["g" "p" "i"];
            command = "go_to";
            args = {path = "~/Pictures";};
            description = "Goto ~/Pictures";
          }
          {
            id = "goto-projects";
            context = "files";
            keys = ["g" "p" "r"];
            command = "go_to";
            args = {path = "~/Projects";};
            description = "Goto ~/Projects";
          }
          {
            id = "goto-videos";
            context = "files";
            keys = ["g" "v"];
            command = "go_to";
            args = {path = "~/Videos";};
            description = "Goto ~/Videos";
          }
          {
            id = "goto-local";
            context = "files";
            keys = ["g" "l"];
            command = "go_to";
            args = {path = "~/.local";};
            description = "Goto ~/.local";
          }
        ];
      };
    };

    package = {
      type = types.derivation;
      default =
        promise ({inputs}:
          flakeInputs.rummage.packages.${inputs.nixpkgs.pkgs.stdenv.hostPlatform.system}.default);
    };
  };

  inputs.mkWrapper.options = promise (
    {
      options,
      inputs,
    }: let
      pkgs = inputs.nixpkgs.pkgs;
      generator = pkgs.formats.toml {};

      unchecked = generator.generate "config.toml" options.settings;

      configFile = pkgs.runCommand "rummage-config.toml" {} ''
        ${options.package}/bin/rummage --config ${unchecked} --check-config
        cp ${unchecked} $out
      '';
    in {
      inherit (options) package;
      symlinks = {
        "$out/rummage/config.toml" =
          if options ? settings
          then configFile
          else null;
      };
      flags =
        if options ? settings
        then [
          "--config"
          "$out/rummage/config.toml"
        ]
        else [];
    }
  );

  result = promise ({
    results,
    options,
    inputs,
    ...
  }: let
    pkgs = inputs.nixpkgs.pkgs;
    wrapped-rummage = results.mkWrapper;
    svc = "share/dbus-1/services/org.freedesktop.impl.portal.desktop.rummage.service";
  in
    pkgs.symlinkJoin {
      name = "rummage-wrapped";
      paths = [wrapped-rummage options.package];
      meta = options.package.meta;
      postBuild = ''
        rm $out/${svc}
        substitute ${options.package}/${svc} $out/${svc} \
          --replace-fail "Exec=${options.package}/bin/rummage" \
                         "Exec=${options.package}/bin/rummage --config ${wrapped-rummage}/rummage/config.toml"
      '';
    });
}
