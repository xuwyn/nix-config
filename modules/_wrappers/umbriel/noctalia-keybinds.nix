# This weird format is leftover from when I have to share noctalia with more than compositor
[
  {
    key = "ALT + TAB";
    command = "noctalia msg window-switcher";
  }
  {
    key = "SUPER + A";
    command = "noctalia msg panel-toggle launcher";
  }
  {
    key = "SUPER + CTRL + A";
    command = "noctalia msg screenshot-region --annotate";
  }
  {
    key = "SUPER + SHIFT + A";
    command = "noctalia msg panel-toggle launcher /win";
  }
  {
    key = "SUPER + V";
    command = "noctalia msg panel-toggle clipboard";
  }
  {
    key = "SUPER + SHIFT + V";
    command = "noctalia msg clipboard-clear";
  }
  {
    key = "SUPER + C";
    command = "noctalia msg panel-toggle control-center";
  }
  {
    key = "SUPER + CTRL + C";
    command = "noctalia msg settings-toggle";
  }
  {
    key = "SUPER + CTRL + SHIFT + W";
    command = "noctalia msg panel-toggle wallpaper";
  }
  {
    key = "SUPER + SHIFT + W";
    command = "noctalia msg wallpaper-random";
  }
  {
    key = "SUPER + ALT + W";
    command = "noctalia msg panel-toggle launcher /web";
  }
  {
    key = "SUPER + CTRL + W";
    command = "noctalia msg panel-toggle noctalia/world_clock:panel";
  }
  {
    key = "SUPER + CTRL + ESCAPE";
    command = "noctalia msg panel-toggle launcher /svc";
  }
  {
    key = "SUPER + N";
    command = "noctalia msg panel-toggle control-center notifications";
  }
  {
    key = "SUPER + SHIFT + N";
    command = "noctalia msg notification-clear-history";
  }
  {
    key = "SUPER + CTRL + N";
    command = "noctalia msg panel-toggle noctalia/notes:panel";
  }
  {
    key = "SUPER + SHIFT + E";
    command = "noctalia msg panel-toggle launcher /emo";
  }
  {
    key = "SUPER + CTRL + E";
    command = "noctalia msg panel-toggle launcher /kao";
  }
  {
    key = "SUPER + SHIFT + T";
    command = "noctalia msg panel-toggle launcher /tr";
  }
  {
    key = "SUPER + CTRL + T";
    command = "noctalia msg panel-toggle nightwatch75/todo:panel";
  }
  {
    key = "SUPER + ALT + T";
    command = "noctalia msg panel-toggle rylos/tailnet:panel";
  }
  {
    key = "SUPER + CTRL + S";
    command = "noctalia msg screenshot-fullscreen";
  }
  {
    key = "SUPER + SHIFT + S";
    command = "noctalia msg screenshot-region";
  }
  {
    key = "SUPER + ALT + S";
    command = "noctalia msg screenshot-window";
  }
  {
    key = "SUPER + CTRL + SHIFT + S";
    command = ''
      noctalia msg screenshot-region --no-annotate --no-save-to-file --no-copy-to-clipboard \
        --pipe-to-command --pipe-command 'sh -c "tesseract stdin stdout | wl-copy" && \
        noctalia msg notification-show "Copied to clipboard"'
    '';
  }
  {
    key = "SUPER + O";
    command = "noctalia msg plugin h-jangra/keyviz:keylistener all toggle";
  }
  {
    key = "SUPER + R";
    command = "noctalia msg plugin noctalia/screen_recorder:service all toggle";
  }
  {
    key = "SUPER + SHIFT + R";
    command = "pkill noctalia; sleep 1; noctalia";
  }
  {
    key = "CTRL + ALT + DELETE";
    command = "noctalia msg panel-toggle session";
  }
  {
    key = "XF86MonBrightnessDown";
    command = "noctalia msg brightness-down";
  }
  {
    key = "XF86MonBrightnessUp";
    command = "noctalia msg brightness-up";
  }
  {
    key = "SUPER + CTRL + L";
    command = "noctalia msg session lock";
  }
]
