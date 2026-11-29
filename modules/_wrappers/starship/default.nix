{
  types,
  promise,
  ...
}: {
  options = {
    extraSettings = {
      type = types.attrs;
      default = {};
    };

    settings.default = promise ({options}:
      (builtins.fromTOML (builtins.readFile ./preset.toml))
      // {scan_timeout = 250;}
      // options.extraSettings);
  };

  mutations."/zsh".extraZshrc = promise ({
    inputs,
    result,
  }: let
    inherit (inputs.nixpkgs.lib) getExe;
  in ''
    eval "$(${getExe result} init zsh)"
  '');

  mutations."/zsh".extraPackages = promise ({result}: [result]);
}
