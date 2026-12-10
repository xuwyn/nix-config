{
  showBattery ? false,
  monitors,
  lib,
}: {
  bar = let
    mkGroup = id: members: {
      inherit id members;
      accordion = false;
      accordion_direction = "end";
      border = "primary";
      border_width = 0.0;
      enabled = true;
      fill = "surface_container";
      foreground = "primary";
      opacity = 0.0;
      padding = 0.0;
    };

    mkBar = g1: {
      background_opacity = 1;
      capsule = true;
      capsule_border_width = 0.0;
      capsule_opacity = 0.0;
      capsule_border = "primary";
      capsule_foreground = "primary";
      start = ["group:g4" "group:g5"];
      center = ["group:g8" "group:g6" "group:g7"];
      end = ["bracket_left" "group:g9" "bracket_right" "group:g3" "group:g1" "group:g2"];
      font_family = "Maple Mono NF";
      margin_edge = 0;
      margin_ends = 0;
      padding = 15;
      panel_overlap = 0;
      radius = 20;
      radius_bottom_left = 10;
      radius_bottom_right = 10;
      radius_top_left = 0;
      radius_top_right = 0;
      shadow = false;
      thickness = 32;
      capsule_group = [
        (mkGroup "g1" g1)
        (mkGroup "g2" ["bracket_left" "network" "slash" "bluetooth" "bracket_right"])
        (mkGroup "g3" ["bracket_left" "nix-monitor" "bracket_right"])
        (mkGroup "g4" ["bracket_left" "workspaces" "bracket_right"])
        (mkGroup "g5" ["bracket_left" "radio" "media" "bracket_right"])
        (mkGroup "g6" ["bracket_left" "cat_2" "clock" "cat" "bracket_right"])
        (mkGroup "g7" ["bracket_left" "audio_visualizer" "bracket_right"])
        (mkGroup "g8" ["bracket_left" "audio_visualizer" "bracket_right"])
        ((mkGroup "g9" ["launcher" "slash" "recorder" "slash" "widget" "slash" "notifications" "slash" "tray"]) // {accordion = true;})
      ];
    };

    g1Common = ["bracket_left" "temp" "slash" "cpu" "slash" "ram"];
    g1Default = g1Common ++ ["slash" "sysmon" "bracket_right"];
    g1Laptop = g1Common ++ ["slash" "battery" "bracket_right"];
  in {
    order = ["default" "laptop"];
    default = mkBar g1Default // {enabled = !showBattery;};
    laptop = mkBar g1Laptop // {enabled = showBattery;};
  };

  brightness.enable_ddcutil = true;
  control_center = {
    sidebar_section = "none";
    shortcuts = [
      {type = "wifi";}
      {type = "bluetooth";}
      {type = "dark_mode";}
      {type = "caffeine";}
      {type = "audio";}
      {type = "notification";}
    ];
  };
  dock = {
    auto_hide = true;
    background_opacity = 0.65;
    enabled = true;
    icon_size = 35;
    inactive_opacity = 0.60;
    item_spacing = 8;
    reserve_space = false;
    shadow = false;
    show_dots = true;
    show_instance_count = false;
  };
  idle = {
    behavior_order = ["lock" "screen-off" "lock-and-suspend"];
    behavior = {
      lock = {
        action = "lock";
        enabled = true;
        timeout = 600.0;
      };
      "lock-and-suspend" = {
        action = "lock_and_suspend";
        enabled = false;
        timeout = 900.0;
      };
      "screen-off" = {
        action = "screen_off";
        enabled = false;
        timeout = 660.0;
      };
    };
  };
  keybinds.cancel = ["Delete" "Escape"];
  location.auto_locate = true;
  lockscreen.blur_intensity = 0.0;
  lockscreen_widgets = let
    margin = 28.0; # fixed gap between login box bottom and screen bottom
    loginSize = {
      w = 810.0;
      h = 196.0;
    };
    vizSize = {
      w = 800.0;
      h = 208.0;
    };

    # round to nearest, keep as float so TOML emits 960.0 not 960
    round = x: builtins.floor (x + 0.5) * 1.0;

    placement = mon: {
      output = mon.name;
      placement_width = mon.width * 1.0;
      placement_height = mon.height * 1.0;
      rotation = 0.0;
    };

    geometry = mon: let
      w = mon.width * 1.0;
      h = mon.height * 1.0;
      loginCy = h - margin - loginSize.h / 2;
      vizCy = h - margin - loginSize.h - vizSize.h / 2; # sits directly on top of the login box
    in {
      clock = {
        cx = round (w / 2);
        cy = round (h / 2); # true screen centre
        box_width = 0.0;
        box_height = 0.0;
      };
      login = {
        cx = round (w / 2);
        cy = round loginCy;
        box_width = loginSize.w;
        box_height = loginSize.h;
      };
      viz = {
        cx = round (w / 2);
        cy = round vizCy;
        box_width = vizSize.w;
        box_height = vizSize.h;
      };
    };

    loginSettings = {
      background_color = "surface_container";
      background_opacity = 0.88;
      background_radius = 12.0;
      center_password_text = true;
      input_opacity = 1.0;
      input_radius = 6.0;
      layout = "regular";
      show_caps_lock = true;
      show_keyboard_layout = true;
      show_login_button = true;
      show_media = true;
      show_media_controls = true;
      show_password_reveal = true;
      show_session_buttons = true;
      show_unlock_hint = false;
      show_weather = true;
    };

    clockSettings = {
      background = false;
      format = "{:%H:%M:%S}";
    };

    vizSettings = {
      background = false;
      background_color = "surface";
      background_opacity = 0.80;
      background_padding = 10;
      background_radius = 12;
      bands = 52;
      centered = false;
      color_1 = "primary";
      color_2 = "primary";
      mirrored = true;
      reversed = false;
      show_wave = false;
      show_when_idle = false;
    };

    mkWidgets = mon: let
      geo = geometry mon;
      place = placement mon;
    in {
      "lockscreen-login-box@${mon.name}" =
        place
        // geo.login
        // {
          type = "login_box";
          settings = loginSettings;
        };
      "lockscreen-clock@${mon.name}" =
        place
        // geo.clock
        // {
          type = "clock";
          settings = clockSettings;
        };
      "lockscreen-audio-visualizer@${mon.name}" =
        place
        // geo.viz
        // {
          type = "audio_visualizer";
          settings = vizSettings;
        };
    };
  in {
    enabled = true;
    schema_version = 1;
    widget_order =
      lib.concatMap (m: [
        "lockscreen-login-box@${m.name}"
        "lockscreen-clock@${m.name}"
        "lockscreen-audio-visualizer@${m.name}"
      ])
      monitors;
    grid = {
      cell_size = 16;
      major_interval = 4;
      visible = true;
    };
    widget = lib.mergeAttrsList (map mkWidgets monitors);
  };

  plugin_settings = {
    "nilsonlinux/world-radio" = {
      Panel_open_near_click = true;
      Panel_placement = "attached";
      Panel_position = "auto";
    };
    "noctalia/screen_recorder" = {
      video_encoder = "cpu"; # nvidia driver is a bit behind
      video_source = "region";
    };
    "avivbintangaringga/nix-monitor" = {
      clean_command = "nh clean all";
    };
    "noctalia/notes".panel_open_near_click = true;
    "yocraft/web-launcher" = {
      icon_provider = "duckduckgo";
      links = [
        "Nixsearch|https://nixsearch.thekoppe.com/nixpkgs"
        "Cressida|https://github.com/Ly-sec/Cressida"
        "Umbriel|https://docs.noctalia.dev/umbriel/"
        "UmbrielGit|https://github.com/noctalia-dev/umbriel"
        "Noctalia|https://docs.noctalia.dev/noctalia/"
        "NoctaliaGit|https://github.com/noctalia-dev/noctalia"
        "Luciole|https://docs.noctalia.dev/luciole/"
        "LucioleGit|https://github.com/noctalia-dev/luciole"
        "Rummage|https://github.com/barrulus/rummage"
        "GitHub|https://github.com"
        "GitLab|https://gitlab.com"
        "YouTube|https://youtube.com"
      ];
    };
  };
  plugins = {
    enabled = [
      "noctalia/screen_recorder"
      "noctalia/bongocat"
      "noctalia/notes"
      "noctalia/kaomoji"
      "noctalia/translator"
      "avivbintangaringga/nix-monitor"
      "nightwatch75/todo"
      "yocraft/web-launcher"
      "noctalia/world_clock"
      "nilsonlinux/world-radio"
      "rylos/tailnet"
      "srounce/systemd"
      "h-jangra/keyviz"
    ];
    source = [
      {
        kind = "git";
        location = "https://github.com/noctalia-dev/official-plugins";
        name = "official";
      }
      {
        kind = "git";
        location = "https://github.com/noctalia-dev/community-plugins";
        name = "community";
      }
    ];
  };
  shell = {
    show_location = false;
    window_switcher = {
      mru = true;
      show_caption = false;
    };
    launcher = {
      category_icons_only = true;
      layout = "full";
      show_navigation_labels = false;
    };

    # bug when focus with keyboard in spread overview (2026-12-10)
    umbriel_overview_type_to_launch_enabled = false;

    avatar_path = "~/.face";
    screenshot.directory = "~/Pictures/Screenshots";
    date_format = "%A, %Y %b %d";
    font_family = "Maple Mono NF";
    password_style = "random";
    polkit_agent = true;
    screen_time_enabled = true;
    panel = {
      control_center_placement = "attached";
      open_near_click_control_center = true;
      session_placement = "floating";
      session_position = "center";
      transparency_mode = "glass";
      wallpaper_placement = "attached";
    };
    screen_corners = {
      enabled = true;
      size = 20;
    };
    session.actions = [
      {
        action = "lock";
        countdown_seconds = 0.0;
        enabled = true;
        shortcut = "1";
        variant = "default";
      }
      {
        action = "logout";
        countdown_seconds = 0.0;
        enabled = true;
        shortcut = "2";
        variant = "default";
      }
      {
        action = "lock_and_suspend";
        countdown_seconds = 0.0;
        enabled = true;
        shortcut = "3";
        variant = "default";
      }
      {
        action = "reboot";
        countdown_seconds = 0.0;
        enabled = true;
        shortcut = "4";
        variant = "default";
      }
      {
        action = "command";
        command = "systemctl reboot --firmware-setup";
        countdown_seconds = 0.0;
        enabled = true;
        glyph = "cpu";
        label = "UEFI Reboot";
        shortcut = "5";
        variant = "default";
      }
      {
        action = "shutdown";
        countdown_seconds = 0.0;
        enabled = true;
        shortcut = "6";
        variant = "default";
      }
    ];
  };
  system.monitor = {
    cpu_poll_seconds = 1;
    network_poll_seconds = 1;
  };
  notification = {
    filter_order = ["no_sound"];
    filter.no_sound = {
      enabled = true;
      match_content = ".*";
      show_toast = true;
      save_history = true;
      play_sound = false;
    };
  };
  theme = {
    mode = "dark";
    source = "wallpaper";
    wallpaper_scheme = "faithful";
    templates = {
      builtin_ids = ["btop" "cava" "gtk3" "gtk4" "helix" "ghostty" "kitty" "umbriel" "qt" "luciole"];
      community_ids = ["rummage" "yazi" "zellij" "sonora" "pywalfox" "discord" "cressida" "zed" "neovim" "papirus-icons"];
    };
  };
  wallpaper = {
    directory = "~/Pictures/Wallpapers";
    automation = {
      enabled = true;
      interval_seconds = 300;
    };
  };
  widget = let
    noPadding = {capsule_padding = 0;};
  in {
    # ah yes, very descriptive naming 🥴
    widget = noPadding // {type = "h-jangra/keyviz:widget";};
    audio_visualizer =
      noPadding
      // {
        width = 100;
        centered = true;
        show_when_idle = true;
      };
    bluetooth = noPadding;
    bracket_left =
      noPadding
      // {
        text = "[";
        type = "text";
        interactive = false;
      };
    bracket_right =
      noPadding
      // {
        text = "]";
        type = "text";
        interactive = false;
      };
    slash =
      noPadding
      // {
        text = "/";
        type = "text";
        interactive = false;
      };
    battery = noPadding // {peek = true;};
    cat =
      noPadding
      // {
        audio_spectrum = true;
        scale = 1.3;
        tappy_mode = true;
        type = "noctalia/bongocat:cat";
      };
    cat_2 =
      noPadding
      // {
        audio_spectrum = true;
        scale = 1.3;
        tappy_mode = true;
        type = "noctalia/bongocat:cat";
      };
    clock = noPadding;
    cpu =
      noPadding
      // {
        label_show_units = false;
        show_value = false;
      };
    launcher = noPadding;
    media =
      noPadding
      // {
        hide_album_art = true;
        max_length = 150;
        hide_when_no_media = true;
        title_scroll = "always";
      };
    network = noPadding // {show_label = false;};
    nix-monitor =
      noPadding
      // {
        show_text = false;
        type = "avivbintangaringga/nix-monitor:nix-monitor";
      };
    radio =
      noPadding
      // {
        type = "nilsonlinux/world-radio:radio";
        show_now_playing = true;
      };
    recorder = noPadding // {type = "noctalia/screen_recorder:recorder";};
    ram = noPadding // {show_value = false;};
    sysmon =
      noPadding
      // {
        show_value = false;
        stat = "disk_used_pct";
      };
    temp =
      noPadding
      // {
        label_show_units = false;
        show_value = false;
      };
    tray =
      noPadding
      // {
        drawer = true;
        hidden = ["network" "blueman"];
      };
    workspaces =
      noPadding
      // {
        separator = "/";
        separator_color = "primary";
        style = "minimal";
      };
  };
}
