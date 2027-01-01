{
  types,
  merge,
  promise,
  ...
}: {
  inputs.nixpkgs.from = {parent}: parent.nixpkgs;

  options = {
    noctaliaThemeEnabled = {
      type = types.bool;
      default = false;
    };

    package = {
      type = types.derivation;
      default = promise ({inputs}: inputs.nixpkgs.pkgs.zed-editor);
    };

    extraSettings = {
      type = types.attrs;
      default = {};
    };

    settings = {
      type = types.attrs;
      merge = merge.attrs.recursively;
      default = promise ({
        options,
        inputs,
      }: let
        pkgs = inputs.nixpkgs.pkgs;
      in {
        buffer_font_size = 10;
        ui_font_size = 12;
        theme =
          if options.noctaliaThemeEnabled
          then "Noctalia Dark Transparent"
          else "Ayu Mirage";

        auto_install_extensions = {
          nix = true;
          lua = true;
        };

        # c/cpp
        lsp.clangd.binary.path = "${pkgs.clang-tools}/bin/clangd";
        languages.C.format_on_save = "on";
        languages."C++".format_on_save = "on";

        # rust
        lsp.rust-analyzer.binary.path = "${pkgs.rust-analyzer}/bin/rust-analyzer";
        languages.Rust.format_on_save = "on";

        # nix
        lsp.nil = {
          binary.path = "${pkgs.nil}/bin/nil";
          settings.diagnostics.ignored = [];
        };
        languages.Nix = {
          language_servers = ["nil" "!nixd"];
          format_on_save = "on";
          formatter.external = {
            command = "${pkgs.alejandra}/bin/alejandra";
            arguments = ["--quiet" "--"];
          };
        };

        # lua
        lsp.lua-language-server = {
          binary.path = "${pkgs.lua-language-server}/bin/lua-language-server";
          settings.Lua.diagnostics.disable = ["unused-local" "undefined-global" "lowercase-global"];
        };
        languages.Lua = {
          language_servers = ["lua-language-server" "..."];
          format_on_save = "on";
          formatter.external = {
            command = "${pkgs.stylua}/bin/stylua";
            arguments = [
              "--syntax=Lua54"
              "--respect-ignores"
              "--stdin-filepath"
              "{buffer_path}"
              "-"
            ];
          };
        };
      });
    };
  };

  result = promise ({
    options,
    inputs,
  }: let
    pkgs = inputs.nixpkgs.pkgs;
    lib = pkgs.lib;
    json = pkgs.formats.json {};
    settingsFile = json.generate "zed-settings.json" (lib.recursiveUpdate options.settings options.extraSettings);
  in
    pkgs.symlinkJoin {
      pname = "zeditor";
      inherit (options.package) version;
      paths = [options.package];
      nativeBuildInputs = [pkgs.makeWrapper];
      passthru.settingsFile = settingsFile; # expose for hjem on darwin
      postBuild = ''
        wrapProgram $out/bin/zeditor \
          --set ZED_ALLOW_EMULATED_GPU 1 \
          --run 'cfg="''${XDG_CONFIG_HOME:-$HOME/.config}/zed"; mkdir -p "$cfg"; ln -sf ${settingsFile} "$cfg/settings.json"'
      '';
      meta = options.package.meta;
    });
}
