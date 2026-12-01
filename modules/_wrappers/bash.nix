# copy from: https://github.com/llakala/adios-wrappers/blob/bb2f3db20a330104392f62c8d142ea9489c2f3b7/modules/zsh.nix
{
  types,
  merge,
  promise,
  ...
}: {
  inputs = {
    mkWrapper.from = {parent}: parent.mkWrapper;
    nixpkgs.from = {parent}: parent.nixpkgs;
  };

  options = {
    bashrc = {
      type = types.string;
      mutators = ["/bash"];
      merge = merge.strings.concatLines;
    };
    extraBashrc = {
      type = types.string;
      mutators = ["/bash" "/zoxide"];
      merge = merge.strings.concatLines;
    };
    variables = {
      type = types.attrs;
      merge = merge.attrs.recursively;
    };
    extraAliases = {
      type = types.attrs;
      default = {};
    };
    aliases = {
      type = types.attrsOf types.string;
      merge = merge.attrs.recursively;
      default = promise ({options}: import ./shell/aliases.nix // options.extraAliases);
    };
    extraPackages = {
      type = types.listOf types.derivation;
      mutators = ["/eza" "/zoxide"];
      merge = merge.lists.concat;
    };
    package = {
      type = types.derivation;
      default = promise ({inputs}: inputs.nixpkgs.pkgs.bashInteractive);
    };
  };

  # https://github.com/NixOS/nixpkgs/blob/e713fda5ec9fad59317d86214b1ee646a11896ea/nixos/modules/programs/bash/bash-completion.nix#L28-L47
  mutations."/bash".bashrc = promise ({inputs}: ''
    if shopt -q progcomp &>/dev/null; then
      . "${inputs.nixpkgs.pkgs.bash-completion}/etc/profile.d/bash_completion.sh"
      nullglobStatus=$(shopt -p nullglob)
      shopt -s nullglob
      for p in $NIX_PROFILES; do
        for m in "$p/etc/bash_completion.d/"*; do
          . "$m"
        done
      done
      eval "$nullglobStatus"
      unset nullglobStatus p m
    fi
  '');

  mutations."/bash".extraBashrc = ''
    ${import ./shell/env.nix}
  '';

  inputs.mkWrapper.options = promise ({
    options,
    inputs,
  }: let
    inherit (inputs.nixpkgs.pkgs) writeText;
    inherit (inputs.nixpkgs.lib) makeBinPath optionalString;
    inherit (builtins) concatStringsSep attrNames;
    mapAndConcat = func: elems: (concatStringsSep "\n" (map func elems)) + "\n";

    bashrcText = optionalString (options ? bashrc) "${options.bashrc}\n";
    extraBashrcText = optionalString (options ? extraBashrc) "${options.extraBashrc}\n";
    variables = optionalString (options ? variables) (
      mapAndConcat (name: "export ${name}=${toString options.variables.${name}}")
      (attrNames options.variables)
    );
    aliases = optionalString (options ? aliases) (
      mapAndConcat (name: "alias ${name}='${options.aliases.${name}}'")
      (attrNames options.aliases)
    );

    bashrc =
      bashrcText
      + variables
      + aliases
      + extraBashrcText;
  in {
    inherit (options) package;
    wrapperArgs =
      if options ? extraPackages
      then "--prefix PATH : ${makeBinPath options.extraPackages}"
      else null;
    symlinks = {
      "$out/.bashrc" = writeText ".bashrc" bashrc;
    };
    flags = ["--rcfile" "$out/.bashrc"];
  });

  result = promise ({results}: results.mkWrapper);
}
