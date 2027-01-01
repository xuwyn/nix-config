# https://github.com/sonorahq/sonora/blob/8bac90bbd41de8dc9c7f93c9ff3c99818932f09b/nix/modules/hm/sonora.nix
{
  flakeInputs,
  types,
  merge,
  promise,
  ...
}: {
  inputs.nixpkgs.from = {parent}: parent.nixpkgs;

  options = {
    package = {
      type = types.derivation;
      default = promise ({inputs}: flakeInputs.sonora.packages.${inputs.nixpkgs.pkgs.stdenv.hostPlatform.system}.default);
    };

    noctaliaThemeEnabled = {
      type = types.bool;
      default = false;
    };

    settings = {
      type = types.attrs;
      merge = merge.attrs.recursively;
      default = promise ({options}: {
        provider = "youtube";
        appearance = {
          theme =
            if options.noctaliaThemeEnabled
            then "noctalia"
            else "catppuccin/mocha";
          adaptive_theme = false;
          ambient = false;
          ambient_motion = true;
          visualizer = true;
          visualizer_style = "both";
          visualizer_absolute = true;
          player_bar_layout = "classic";
          player_bar_transparent = true;
          icons = "lucide";
          rounding = "rounded";
          blur = true;
          blur_window = true;
          font_size = 14.0;
          transparent = true;
          transparency = 0.25;
        };
      });
    };
  };

  result = promise ({
    inputs,
    options,
    ...
  }: let
    pkgs = inputs.nixpkgs.pkgs;
    lib = pkgs.lib;
    sonora = options.package;

    generated =
      (pkgs.formats.json {}).generate "sonora-settings.json"
      ({version = 1;} // options.settings);

    configPath =
      if pkgs.stdenv.hostPlatform.isDarwin
      then "$HOME/Library/Application Support/sonora/settings.json"
      else "\${XDG_CONFIG_HOME:-$HOME/.config}/sonora/settings.json";

    apply = pkgs.writeShellApplication {
      name = "sonora-apply-settings";
      runtimeInputs = [pkgs.jq];
      text = ''
        generated=$1
        dest="${configPath}"
        mkdir -p "$(dirname "$dest")"
        if [[ -f "$dest" ]]; then
          jq --indent 2 -s '.[0] * .[1]' "$dest" "$generated" > "$dest.tmp"
          mv "$dest.tmp" "$dest"
        else
          cp "$generated" "$dest"
        fi
      '';
    };
  in
    pkgs.symlinkJoin {
      pname = "sonora";
      inherit (options.package) version;
      paths = [sonora];
      nativeBuildInputs = [pkgs.makeWrapper];
      postBuild = ''
        rm -f $out/bin/sonora
        makeWrapper ${lib.getExe sonora} $out/bin/sonora \
          --run ${lib.escapeShellArg "${lib.getExe apply} ${generated}"}
      '';
      meta = sonora.meta;
    });
}
