{promise, ...}: {
  options.flags.default = ["--cmd cd"];

  mutations."/zsh".extraZshrc = promise ({
    options,
    inputs,
    result,
  }: let
    inherit (inputs.nixpkgs.lib) getExe;
    inherit (builtins) concatStringsSep;
  in ''
    eval "$(${getExe result} init zsh ${concatStringsSep " " options.flags})"
  '');

  mutations."/bash".extraBashrc = promise ({
    options,
    inputs,
    result,
  }: let
    inherit (inputs.nixpkgs.lib) getExe;
    inherit (builtins) concatStringsSep;
  in ''
    eval "$(${getExe result} init bash ${concatStringsSep " " options.flags})"
  '');

  mutations."/zsh".extraPackages = promise ({result}: [result]);
  mutations."/bash".extraPackages = promise ({result}: [result]);
}
