{
  tags = ["desktop"];
  platforms = ["linux"];
  module = {
    pkgs,
    lib,
    config,
    ...
  }: {
    # Keyboard input for other languages
    i18n.inputMethod = {
      enable = lib.mkDefault true;
      type = "fcitx5";
      fcitx5 = {
        waylandFrontend = true;
        addons = with pkgs; [
          fcitx5-mozc
          fcitx5-bamboo
        ];
      };
    };

    # backend for gsettings, gtk stuffs need it
    programs.dconf.enable = lib.mkDefault true;

    environment.systemPackages = with pkgs; [
      brightnessctl # laptop backlight
      ddcutil # monitor brightness
      file-roller # file archive
      playerctl # media control
    ];

    hardware.bluetooth.enable = lib.mkDefault true;

    # Services to start
    services = {
      oo7.enable = lib.mkDefault true;
      envfs.enable = true; # luciole kinda needs this
      gvfs.enable = true;
      udev.packages = [pkgs.ddcutil];
      xserver = {
        enable = lib.mkDefault true;
        excludePackages = [pkgs.xterm];
      };
      udisks2.enable = lib.mkDefault true; # mounting drives
      upower.enable = lib.mkDefault true; # battery
      power-profiles-daemon.enable = lib.mkDefault true;
      blueman.enable = lib.mkDefault true; # bluetooth tray
      pipewire = {
        enable = lib.mkDefault true;
        alsa.enable = lib.mkDefault true;
        alsa.support32Bit = true;
        pulse.enable = lib.mkDefault true;
      };
    };

    # security features only relevant on desktop
    security = {
      pam.services = {
        login.oo7.enable = config.services.oo7.enable; # tty
        sddm.oo7.enable = config.services.displayManager.sddm.enable;
        ly.oo7.enable = config.services.displayManager.ly.enable;
      };
      rtkit.enable = lib.mkDefault true;
      polkit = {
        enable = lib.mkDefault true;
        extraConfig = ''
          polkit.addRule(function(action, subject) {
            if ( subject.isInGroup("users") && (
             action.id == "org.freedesktop.login1.reboot" ||
             action.id == "org.freedesktop.login1.reboot-multiple-sessions" ||
             action.id == "org.freedesktop.login1.power-off" ||
             action.id == "org.freedesktop.login1.power-off-multiple-sessions"
            ))
            { return polkit.Result.YES; }
          })
        '';
      };
    };
  };
}
