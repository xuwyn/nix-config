{
  types,
  promise,
  merge,
  ...
}: {
  options = {
    package.default = promise ({inputs}: let
      inherit (inputs.nixpkgs) pkgs;
    in
      if pkgs.stdenv.hostPlatform.isDarwin
      then pkgs.ghostty-bin
      else pkgs.ghostty);

    shell = {
      type = types.string;
      mutators = ["/zsh"];
      merge = merge.strings.concatLines;
    };

    fontFamily = {
      type = types.string;
      default = "Maple Mono NF";
    };

    fontSize = {
      type = types.string;
      default = "8";
    };

    noctaliaThemeEnabled = {
      type = types.bool;
      default = false;
    };

    extraSettings = {
      type = types.attrs;
      default = {};
    };

    settings.default = promise ({
      options,
      inputs,
    }: let
      inherit (inputs.nixpkgs) lib;
    in
      {
        font-family = options.fontFamily;
        font-size = options.fontSize;
        theme =
          if options.noctaliaThemeEnabled
          then "noctalia"
          else "Catppuccin Mocha";
        confirm-close-surface = "false";
        window-theme = "dark";
        background-opacity = "0.85";
        cursor-style = "bar";
        mouse-hide-while-typing = "true";
        wait-after-command = "false";
        shell-integration = "detect";
        window-save-state = "always";
        gtk-single-instance = "true";
        unfocused-split-opacity = "0.5";
        quick-terminal-position = "center";
        shell-integration-features = "cursor,sudo";
        focus-follows-mouse = "true";
        resize-overlay = "never";

        # fix io_uring false report as IO wait by kernel
        # https://github.com/ghostty-org/ghostty/discussions/9474
        async-backend = "epoll";

        keybind = [
          # replaces clearDefaultKeybinds = true; must stay first
          "clear"

          # Copy/Paste
          "ctrl+shift+c=copy_to_clipboard"
          "ctrl+shift+v=paste_from_clipboard"

          # Font size control
          "ctrl+shift+plus=increase_font_size:1"
          "ctrl+shift+minus=decrease_font_size:1"
          "ctrl+shift+zero=reset_font_size"

          "alt+s>r=reload_config"
          "alt+s>x=close_surface"
          "alt+s>n=new_window"

          # tabs
          "alt+s>c=new_tab"
          "alt+s>shift+l=next_tab"
          "alt+s>shift+h=previous_tab"
          "alt+s>comma=move_tab:-1"
          "alt+s>period=move_tab:1"

          # quick tab switch
          "alt+s>1=goto_tab:1"
          "alt+s>2=goto_tab:2"
          "alt+s>3=goto_tab:3"
          "alt+s>4=goto_tab:4"
          "alt+s>5=goto_tab:5"
          "alt+s>6=goto_tab:6"
          "alt+s>7=goto_tab:7"
          "alt+s>8=goto_tab:8"
          "alt+s>9=goto_tab:9"

          # split
          "alt+s>\\=new_split:right"
          "alt+s>-=new_split:down"
          "alt+s>j=goto_split:bottom"
          "alt+s>k=goto_split:top"
          "alt+s>h=goto_split:left"
          "alt+s>l=goto_split:right"
          "alt+s>z=toggle_split_zoom"
          "alt+s>e=equalize_splits"
        ];
      }
      // lib.optionalAttrs (options ? shell) {command = options.shell;}
      // options.extraSettings);
  };

  inputs.mkWrapper.options = promise ({
    options,
    inputs,
  }: let
    inherit (inputs.nixpkgs) pkgs lib;
    generator = pkgs.formats.keyValue {listsAsDuplicateKeys = true;};
  in {
    inherit (options) package;

    # ghostty-bin (darwin) ships no systemd unit, so only rewrite it on linux
    postWrap = lib.optionalString (!pkgs.stdenv.hostPlatform.isDarwin) ''
      cp $out/share/systemd/user/app-com.mitchellh.ghostty.service app-com.mitchellh.ghostty.service
      chmod +w app-com.mitchellh.ghostty.service
      substituteInPlace app-com.mitchellh.ghostty.service \
        --replace-fail "${options.package}/bin/ghostty" "$out/bin/ghostty"
      cp --remove-destination app-com.mitchellh.ghostty.service $out/share/systemd/user/app-com.mitchellh.ghostty.service
    '';

    symlinks = {
      "$out/ghostty/config.ghostty" =
        if options ? configFile
        then options.configFile
        else if options ? settings
        then generator.generate "config.ghostty" options.settings
        else null;
    };

    flags = [
      "--config-default-files=false"
      "--config-file=$out/ghostty/config.ghostty"
    ];
  });
}
