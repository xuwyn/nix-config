# The original belongs to iynaix, thank you for making Lamina!
# Source     : https://github.com/iynaix/lamina
# Disclaimer : This version of Lamina is vibe-coded to fit my usage
{
  inputs,
  self,
  ...
}: let
  inherit (inputs) nixpkgs;
  inherit (nixpkgs) lib;
  hjemShim = import ./hjem-shim.nix {inherit lib inputs;};

  # ---------------------------------------------------------------- discovery
  recursivelyImport = root:
    root
    |> lib.fileset.fileFilter (file: file.hasExt "nix")
    |> lib.fileset.toList
    |> lib.filter (
      file:
        toString file
        |> lib.removePrefix "${toString root}/"
        |> lib.splitString "/"
        |> lib.all (part: !lib.hasPrefix "_" part)
    );

  allowedKeys = ["module" "targets" "target" "tags" "tag" "platforms" "platform" "hjemCompat"];

  isStringList = v: builtins.isList v && lib.all builtins.isString v;

  keyTypes = {
    module = v: lib.isAttrs v || lib.isFunction v;
    targets = isStringList;
    tags = isStringList;
    platforms = isStringList;
    target = builtins.isString;
    tag = builtins.isString;
    platform = builtins.isString;
    hjemCompat = builtins.isBool;
  };

  loadModules = dir:
    recursivelyImport dir
    |> map (
      path: let
        imported = import path;

        isRemina = lib.isAttrs imported && lib.any (k: imported ? ${k}) allowedKeys;

        unknown =
          lib.attrNames imported
          |> lib.filter (k: !lib.elem k allowedKeys);

        wrongType =
          keyTypes
          |> lib.attrNames
          |> lib.filter (k: imported ? ${k} && !keyTypes.${k} imported.${k});

        duplicatedKeys =
          {
            targets = "target";
            tags = "tag";
            platforms = "platform";
          }
          |> lib.filterAttrs (plural: singular: imported ? ${plural} && imported ? ${singular})
          |> lib.mapAttrsToList (plural: singular: "[${singular} ${plural}]");

        remina =
          if isRemina
          then
            assert lib.assertMsg (
              imported ? module
              && lib.any (k: imported ? ${k}) (lib.remove "module" allowedKeys)
              && unknown == []
            ) ''
              ${toString path}: invalid remina metadata

              Needs a `module` key plus at least one other valid key, and no unknown keys.
              If no filtering is needed, drop the metadata and write the module directly as
              an attrset or function.
              Unknown keys: ${toString unknown}
              Allowed keys: ${toString allowedKeys}
            '';
            assert lib.assertMsg (wrongType == []) ''
              ${toString path}: wrong value type for: ${toString wrongType}

              plural keys (targets, tags, platforms) take a list of strings,
              singular keys (target, tag, platform) take a single string,
              hjemCompat takes a bool,
              module takes an attrset or a function.
            '';
            assert lib.assertMsg (duplicatedKeys == []) ''
              ${toString path}: duplicated keys: ${toString duplicatedKeys}

              Use either the plural (list) or the singular (string), not both.
            ''; imported
          else
            # no valid key: a bare module, but throw warning for `modules` typo
            lib.warnIf (lib.isAttrs imported && imported ? modules) ''
              ${toString path}: has a `modules` key but no valid remina key
              Treating this file as: module = { modules = {...}; ... };
              Did you mean `module`?
            ''
            {module = imported;};
      in
        remina
        // {
          # wrap `module` so eval errors name this file instead of <unknown-file>
          module = lib.setDefaultModuleLocation path remina.module;
        }
    );

  # ---------------------------------------------------------------- filtering
  matchesTarget = m: target: let
    # Read a filter as a list, accepting either spelling:
    #   tags = [ "a" "b" ]   or   tag = "a"
    # Returns null when the module sets neither
    pick = plural: singular:
      if m ? ${plural}
      then m.${plural}
      else if m ? ${singular}
      then [m.${singular}]
      else null;

    targets = pick "targets" "target";
    tags = pick "tags" "tag";
    platforms = pick "platforms" "platform";

    # a target is a host name, or "user@host" on hjem-only hosts
    # (a bare host name matches every user on that host)
    targetOk = targets == null || lib.any (t: lib.elem t target.names) targets;
    tagsOk = tags == null || lib.all (tag: lib.elem tag target.tags) tags;
    platformOk = platforms == null || lib.any (p: lib.elem p target.platforms) platforms;
    hjemOk = !target.isHjem || (m.hjemCompat or false);
  in
    targetOk && tagsOk && platformOk && hjemOk;

  # ------------------------------------------------------------------ builders
  # "user@host" -> { user; host; }
  parseHjem = target: let
    m = builtins.match "([^@]+)@([^@]+)" target;
  in
    if m == null
    then throw ''remina: hjem target "${target}" must look like "user@host"''
    else {
      user = lib.elemAt m 0;
      host = lib.elemAt m 1;
    };

  mkHost = target: args: let
    system = args.system or "x86_64-linux";
    isHjem = args.isHjem or false;

    host =
      if isHjem
      then (parseHjem target).host
      else target;

    tags = args.tags or [];

    targetInfo = {
      inherit system isHjem tags;
      names = lib.unique [host target];
      # "aarch64-linux" -> [ "aarch64" "linux" "aarch64-linux" ]
      platforms = lib.splitString "-" system ++ [system];
    };

    filteredModules =
      args.modules or []
      |> lib.unique
      |> lib.concatMap loadModules
      |> lib.filter (m: matchesTarget m targetInfo);

    # extraModules are never filtered (overlays, allowUnfree...)
    modules = map (m: m.module) filteredModules ++ (args.extraModules or []);
  in
    if isHjem
    then
      hjemShim {
        inherit system modules;
        specialArgs =
          (args.specialArgs or {})
          // {
            inherit system tags host;
            inherit (parseHjem target) user;
            users = [(parseHjem target).user];
          };
        pkgs = args.mkPkgs system;
        user = (parseHjem target).user;
        home =
          args.home
          or (
            if lib.hasSuffix "-darwin" system
            then "/Users/${(parseHjem target).user}"
            else "/home/${(parseHjem target).user}"
          );
      }
    else
      (
        (args.builder or (import "${nixpkgs}/nixos/lib/eval-config.nix")) {
          inherit system modules;
          specialArgs = (args.specialArgs or {}) // {inherit system tags host;};
        }
      )
      # used by ci to read system per config without eval
      // {remina = {inherit system;};};

  # Build an attrset of hosts that share `defaults`. Per-host values win,
  # except modules / extraModules (concatenated) and specialArgs (merged).
  mkHosts = defaults: hosts:
    lib.mapAttrs (
      name: cfg:
        mkHost name (
          defaults
          // cfg
          // {
            modules = (defaults.modules or []) ++ (cfg.modules or []);
            extraModules = (defaults.extraModules or []) ++ (cfg.extraModules or []);
            specialArgs = (defaults.specialArgs or {}) // (cfg.specialArgs or {});
          }
        )
    )
    hosts;

  # ------------------------------------------------------------------- presets
  # applyOverlays - whether the flake-level `overlays` list is applied
  # isHjem        - built with ./hjem-shim.nix instead of a system builder
  presets = {
    nixos = {
      builder = nixpkgs.lib.nixosSystem;
      system = "x86_64-linux";
      applyOverlays = true;
    };
    rpi = {
      builder = inputs.nixos-raspberrypi.lib.nixosSystem;
      system = "aarch64-linux";
      applyOverlays = false;
    };
    darwin = {
      builder = inputs.nix-darwin.lib.darwinSystem;
      system = "aarch64-darwin";
      applyOverlays = true;
    };
    hjem = {
      isHjem = true;
      system = "x86_64-linux";
      applyOverlays = true;
    };
  };

  # The whole flake-level block
  #   modules     - directories to scan
  #   specialArgs - extra specialArgs for every host (inputs and self are added)
  #   overlays    - applied to every preset that has `applyOverlays = true`
  #   nixos / rpi / darwin / hjem - attrsets of hosts:
  #     { name = { tags, system?, specialArgs?, modules? }; }
  mkReminaOutputs = {
    modules ? [],
    specialArgs ? {},
    overlays ? [],
    nixos ? {},
    rpi ? {},
    darwin ? {},
    hjem ? {},
  }: let
    mkPreset = name: hosts: let
      preset = presets.${name};
      isHjem = preset.isHjem or false;
    in
      mkHosts (
        removeAttrs preset ["applyOverlays"]
        // {
          inherit modules;
          specialArgs = {inherit inputs self;} // specialArgs;
          # nixpkgs.* options don't exist outside a NixOS-style eval
          extraModules = lib.optionals (!isHjem) (
            [
              {
                nixpkgs.config.allowUnfree = true;
              }
            ]
            ++ lib.optional (preset.applyOverlays && overlays != []) {
              nixpkgs.overlays = overlays;
            }
          );
        }
        // lib.optionalAttrs isHjem {
          # hjem has no nixpkgs module, so pkgs is built here per host system
          mkPkgs = system:
            import nixpkgs {
              inherit system;
              config.allowUnfree = true;
              overlays = lib.optionals preset.applyOverlays overlays;
            };
        }
      )
      hosts;

    nixosSets = [
      (mkPreset "nixos" nixos)
      (mkPreset "rpi" rpi)
    ];

    nixosHosts = nixosSets |> lib.mergeAttrsList;
    darwinHosts = mkPreset "darwin" darwin;
    hjemHosts = mkPreset "hjem" hjem;

    findDuplicates = names:
      names
      |> builtins.groupBy (name: name)
      |> lib.filterAttrs (_: occurrences: lib.length occurrences > 1)
      |> lib.attrNames;

    # Error: rpi would silently override nixos, since both are nixosConfigurations
    duplicatedNixos = nixosSets |> lib.concatMap lib.attrNames |> findDuplicates;

    # Warning: the same name reused across different outputs, not fatal
    # hjem keys are "user@host", only count host names (users on the same host count once)
    duplicatedHosts =
      [
        (lib.attrNames nixosHosts)
        (lib.attrNames darwinHosts)
        (hjemHosts |> lib.attrNames |> map (key: (parseHjem key).host) |> lib.unique)
      ]
      |> lib.concatLists
      |> findDuplicates;
  in
    assert lib.assertMsg (duplicatedNixos == [])
    "remina: duplicated hostnames in more than one nixos preset: ${toString duplicatedNixos}";
      lib.warnIf (duplicatedHosts != [])
      "remina: hostnames reused in more than one output (not a collision): ${toString duplicatedHosts}"
      {
        nixosConfigurations = nixosHosts;
        darwinConfigurations = darwinHosts;
        hjemConfigurations = hjemHosts;
      };
in {
  inherit recursivelyImport mkReminaOutputs;
}
