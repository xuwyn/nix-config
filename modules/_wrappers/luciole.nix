{
  types,
  merge,
  promise,
  # username,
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
        browser = {
          directories_first = false;
          group_by = "none";
          hidden_last = false;
          remember_folder_views = true;
          sort_by = "name";
          sort_descending = false;
          always_show_full_path = true;
          drop_action = "move";
          expandable_folders = true;
          show_hidden = true;
          show_preview = true;
          sidebar_tree = true;
          view_mode = "miller";
          chooser_show_hidden = true;
          chooser_view_mode = "miller";
          chooser_show_preview = true;
        };
      };
    };

    package = {
      type = types.derivation;
      default =
        promise ({inputs}:
          flakeInputs.luciole.packages.${inputs.nixpkgs.pkgs.stdenv.hostPlatform.system}.default);
    };

    # package = {
    #   type = types.derivation;
    #   default = promise ({inputs}: let
    #     pkgs = inputs.nixpkgs.pkgs;
    #   in
    #     pkgs.writeShellScriptBin "luciole" ''
    #       exec /home/${username}/Projects/luciole/build-debug/luciole "$@"
    #     ''
    #     // {
    #       pname = "luciole";
    #       meta.mainProgram = "luciole";
    #     });
    # };
  };

  inputs.mkWrapper.options = promise (
    {
      options,
      inputs,
    }: let
      inherit (inputs.nixpkgs.lib) makeBinPath;
      generator = inputs.nixpkgs.pkgs.formats.toml {};
    in {
      inherit (options) package;
      symlinks = {
        "$out/luciole/luciole.toml" =
          if options ? configFile
          then options.configFile
          else if options ? settings
          then generator.generate "luciole.toml" options.settings
          else null;
      };
      wrapperArgs =
        if options ? extraPackages
        then ''
          --prefix PATH : ${makeBinPath options.extraPackages}
        ''
        else "";
      environment = {
        LUCIOLE_CONFIG = "$out/luciole/luciole.toml";
      };
    }
  );

  result = promise ({
    options,
    results,
    inputs,
  }: let
    inherit (inputs.nixpkgs) pkgs;
    portalService = "share/dbus-1/services/org.freedesktop.impl.portal.desktop.luciole.service";
    fileManagerService = "share/dbus-1/services/dev.noctalia.luciole.FileManager1.service";
  in
    pkgs.symlinkJoin {
      pname = "luciole";
      inherit (options.package) version;
      paths = [results.mkWrapper];
      meta = options.package.meta;
      postBuild = ''
        ${options.package}/bin/luciole config validate ${results.mkWrapper}/luciole/luciole.toml

        rm $out/${portalService}
        substitute ${options.package}/${portalService} $out/${portalService} \
          --replace-fail "Exec=${options.package}/bin/luciole" "Exec=$out/bin/luciole"

        rm $out/${fileManagerService}
        substitute ${options.package}/${fileManagerService} $out/${fileManagerService} \
          --replace-fail "Exec=${options.package}/bin/luciole" "Exec=$out/bin/luciole"
      '';
    });
}
