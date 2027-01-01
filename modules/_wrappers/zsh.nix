{
  flakeInputs,
  types,
  merge,
  promise,
  ...
}: {
  options = {
    extraAliases = {
      type = types.attrs;
      default = {};
    };
    hostZshrc = {
      type = types.string;
      default = "";
    };
    aliases.default = promise ({options, ...}: import ./shell/aliases.nix // options.extraAliases);

    extraPackages.mutators = ["/eza" "/zoxide" "/starship"];

    interactiveShellInit = {
      type = types.string;
      mutators = ["/direnv"];
      merge = merge.strings.concatLines;
    };

    plugins.default = promise ({inputs, ...}: let
      inherit (inputs.nixpkgs) pkgs;
    in
      with pkgs; [
        zsh-autosuggestions
        zsh-history-substring-search
        zsh-syntax-highlighting
      ]);

    settings.default = {
      histignoredups = true;
      histignorespace = true;
      sharehistory = true;
    };

    variables.default = {
      HISTSIZE = 10000;
      SAVEHIST = 10000;
    };

    zshrc.default = promise ({inputs, ...}: let
      inherit (inputs.nixpkgs) pkgs;
    in ''
      HISTFILE="$HOME/.zsh_history"
      mkdir -p "$HOME/.cache/oh-my-zsh"

      fpath=(
        ${pkgs.zsh}/share/zsh/${pkgs.zsh.version}/functions
        ${pkgs.nix-zsh-completions}/share/zsh/site-functions
        $fpath
      )

      export ZSH="${pkgs.oh-my-zsh}/share/oh-my-zsh"
      export ZSH_CACHE_DIR="$HOME/.cache/oh-my-zsh"
      ZSH_COMPDUMP="$ZSH_CACHE_DIR/.zcompdump-$HOST-$ZSH_VERSION"
      ZSH_THEME=""
      plugins=()
      DISABLE_AUTO_UPDATE="true"
      source "$ZSH/oh-my-zsh.sh"

      # must be set before zsh-autosuggestions/zsh-syntax-highlighting is sourced
      ZSH_AUTOSUGGEST_STRATEGY=(history completion)
      ZSH_HIGHLIGHT_HIGHLIGHTERS=(main brackets pattern regexp root line)
    '');

    extraZshrc = {
      mutators = ["/zsh" "/starship" "/zoxide"];
      merge = merge.strings.concatLines;
    };
  };

  mutations."/zsh".extraZshrc = promise ({
    options,
    inputs,
  }: let
    inherit (inputs.nixpkgs) lib pkgs;
    microfetch = flakeInputs.microfetch.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      patches = (old.patches or []) ++ [../../patches/microfetch-logo.patch];
    });
  in ''
    ${import ./shell/env.nix}

    # fix for MacOS losing wrapped tools when kitty is launched from Spotlight
    typeset -U path PATH
    export PATH="${lib.makeBinPath options.extraPackages}:$PATH"

    ${options.hostZshrc}

    # upstream bug, missing $ (2026-12-24)
    ${builtins.replaceStrings ["eval \"("] ["eval \"$("] options.interactiveShellInit}

    ${lib.getExe microfetch}
  '');

  mutations."/kitty".shell = promise ({
    result,
    inputs,
  }:
    inputs.nixpkgs.lib.getExe result);

  mutations."/ghostty".shell = promise ({
    result,
    inputs,
  }:
    inputs.nixpkgs.lib.getExe result);
}
