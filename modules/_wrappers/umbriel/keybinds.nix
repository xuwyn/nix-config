{
  desktop,
  lib,
  ...
}: let
  inherit (desktop) browser terminal;
  noctaliaBinds = import ./noctalia-keybinds.nix;
  toUmbrielKey = key: let
    parts = lib.splitString " + " key;
    rename = p:
      if p == "SUPER"
      then "Mod"
      else if p == "ALT"
      then "Alt"
      else if p == "SHIFT"
      then "Shift"
      else if p == "CTRL" || p == "CONTROL"
      then "Ctrl"
      else if p == "TAB"
      then "Tab"
      else if p == "DELETE"
      then "Delete"
      else if p == "ESCAPE"
      then "Escape"
      else p;
  in
    lib.concatStringsSep "+" (map rename parts);
in
  {
    # Applications and session
    "Mod+Return" = "spawn ${terminal}";
    "Mod+W" = "spawn ${browser}";
    "Mod+D" = "spawn cressida";
    "Mod+S" = "spawn sonora";
    "Mod+M" = "spawn spotify";
    "Mod+Z" = "spawn zeditor";
    "Mod+E" = "spawn luciole";
    "Mod+Shift+E" = "spawn rummage";
    "Mod+Y" = "scratchpad-toggle yazi";
    "Ctrl+Shift+Escape" = "scratchpad-toggle btop";
    "Mod+Q" = "window-close";
    "Mod+Shift+Q" = ''spawn pkill -9 "$(umbriel focused-window --json | , jq -r .app_id)"''; # need comma
    "Mod+Delete" = "session-quit";
    "Mod+Slash" = "cheatsheet-toggle";

    # Focus navigation
    "Mod+Alt+WheelUp" = "window-focus-right";
    "Mod+Alt+WheelDown" = "window-focus-left";
    "Mod+Left" = "window-focus-left";
    "Mod+Down" = "window-focus-or-workspace-down";
    "Mod+Up" = "window-focus-or-workspace-up";
    "Mod+Right" = "window-focus-right";
    "Mod+H" = "window-focus-left";
    "Mod+J" = "window-focus-or-workspace-down";
    "Mod+K" = "window-focus-or-workspace-up";
    "Mod+L" = "window-focus-right";

    # Window state and layout
    "Mod+Shift+F" = "window-toggle-floating";
    "Mod+F" = "window-toggle-fullscreen";
    "Mod+Ctrl+F" = "window-toggle-maximize";
    "Mod+Alt+F" = "window-toggle-windowed-fullscreen";

    # Overview
    "Mod+Tab" = {
      action = "overview-toggle";
      repeat = false;
    };
    "Mod+Ctrl+Tab" = {
      action = "overview-toggle spread";
      repeat = false;
    };

    # Windows/columns movement
    "Mod+Shift+WheelUp" = "window-move-or-workspace-up";
    "Mod+Shift+WheelDown" = "window-move-or-workspace-down";
    "Mod+Shift+Left" = "window-move-left";
    "Mod+Shift+Down" = "window-move-or-workspace-down";
    "Mod+Shift+Up" = "window-move-or-workspace-up";
    "Mod+Shift+Right" = "window-move-right";
    "Mod+Shift+H" = "window-move-left";
    "Mod+Shift+J" = "window-move-or-workspace-down";
    "Mod+Shift+K" = "window-move-or-workspace-up";
    "Mod+Shift+L" = "window-move-right";
    "Mod+Ctrl+Shift+Up" = "window-move-to-workspace-previous";
    "Mod+Ctrl+Shift+Down" = "window-move-to-workspace-next";
    "Mod+Ctrl+Shift+K" = "window-move-to-workspace-previous";
    "Mod+Ctrl+Shift+J" = "window-move-to-workspace-next";
    "Mod+Bracketright" = "window-consume-or-expel-right";
    "Mod+Bracketleft" = "window-consume-or-expel-left";
    "Mod+Shift+O" = "window-center";

    # Workspace movement
    "Mod+Alt+J" = "workspace-move-down";
    "Mod+Alt+K" = "workspace-move-up";
    "Mod+Alt+Down" = "workspace-move-down";
    "Mod+Alt+Up" = "workspace-move-up";

    # Tab groups
    "Mod+Period" = {
      action = "column-toggle-tabbed";
      repeat = false;
    };
    "Mod+Alt+Right" = "column-focus-tab-next";
    "Mod+Alt+Left" = "column-focus-tab-previous";
    "Mod+Alt+L" = "column-focus-tab-next";
    "Mod+Alt+H" = "column-focus-tab-previous";

    # Workspaces
    "Mod+Shift+Tab" = "workspace-set-layout toggle";
    "Mod+WheelDown" = "workspace-next";
    "Mod+WheelUp" = "workspace-previous";
    "Mod+Ctrl+Up" = "workspace-previous";
    "Mod+Ctrl+Down" = "workspace-next";
    "Mod+Ctrl+J" = "workspace-next";
    "Mod+Ctrl+K" = "workspace-previous";

    # Scratchpads
    "Mod+Shift+Space" = "window-move-to-scratchpad empty";
    "Mod+Space" = "scratchpad-toggle empty";
    "Mod+Ctrl+Space" = "window-restore-from-scratchpad empty";
    "Mod+Alt+Space" = "scratchpad-window-show-next empty";

    # Window Resize
    "Mod+Minus" = "window-modify-width-right -0.1";
    "Mod+Equal" = "window-modify-width-right 0.1";
    "Mod+Alt+Minus" = "window-modify-height-down -0.1";
    "Mod+Alt+Equal" = "window-modify-height-down 0.1";

    # Media and brightness
    "XF86AudioRaiseVolume" = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+";
    "XF86AudioLowerVolume" = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
    "XF86AudioMute" = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
    "XF86AudioPlay" = "spawn playerctl play-pause";
    "XF86AudioNext" = "spawn playerctl next";
    "XF86AudioPrev" = "spawn playerctl previous";
  }
  // lib.listToAttrs (map (b: {
      name = toUmbrielKey b.key;
      value = "spawn ${b.command}";
    })
    noctaliaBinds)
  // lib.mergeAttrsList (map (n: {
    "Mod+${n}" = "workspace-switch --index ${n}";
    "Mod+Shift+${n}" = "window-move-to-workspace --index ${n}";
  }) (map toString (lib.range 1 9)))
