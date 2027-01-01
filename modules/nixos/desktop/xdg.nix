{
  hjemCompat = true;
  tags = ["desktop"];
  platforms = ["linux"];
  module = {
    pkgs,
    lib,
    config,
    self,
    system,
    ...
  }: let
    userDirs = [
      {
        key = "DOWNLOAD";
        path = "Downloads";
      }
      {
        key = "DOCUMENTS";
        path = "Documents";
      }
      {
        key = "PICTURES";
        path = "Pictures";
      }
      {
        key = "SCREENSHOTS";
        path = "Pictures/Screenshots";
      }
      {
        key = "MUSIC";
        path = "Music";
      }
      {
        key = "VIDEOS";
        path = "Videos";
      }
      {
        key = "PROJECTS";
        path = "Projects";
      }
    ];
  in {
    environment.systemPackages = with pkgs; [
      xdg-user-dirs
      xdg-user-dirs-gtk
    ];

    hj.xdg.config.files."user-dirs.dirs".text =
      lib.concatMapStringsSep "\n" (
        d: ''XDG_${d.key}_DIR="$HOME/${d.path}"''
      )
      userDirs;

    # GTK bookmarks (xdg user-dirs is not enough)
    hj.xdg.config.files."gtk-3.0/bookmarks".text =
      lib.concatMapStringsSep "\n" (
        d: "file://${config.hj.directory}/${d.path} ${baseNameOf d.path}"
      )
      userDirs;

    hj.files = lib.listToAttrs (
      map (d: lib.nameValuePair d.path {type = "directory";}) userDirs
    );

    xdg.portal = {
      enable = true;
      extraPortals = [
        pkgs.xdg-desktop-portal-gtk
        (self.wrapperModules.${system}.rummage {})
        (self.wrapperModules.${system}.luciole {})
      ];
      config.common = {
        default = ["luciole" "rummage" "gtk"];
        "org.freedesktop.portal.FileChooser" = ["luciole"];
        "org.freedesktop.portal.OpenURI" = ["gtk"];
        "org.freedesktop.impl.portal.Secret" = ["oo7-portal"];
      };
    };

    hj.xdg.mime-apps.default-applications = let
      # NOTE: This is IFD but harmless since the path is cached and eval just substitutes it
      # IFD-free alternative is a runCommand that builds mimeapps.list
      allMimes = lib.splitString "\n" (builtins.readFile "${pkgs.shared-mime-info}/share/mime/types");
      matchingMimes = prefix: builtins.filter (mime: lib.hasPrefix prefix mime) allMimes;
      defaultsFor = prefix: app: lib.genAttrs (matchingMimes prefix) (_: app);

      # Default Applications
      defaultTextEditor = "dev.zed.Zed.desktop";
      defaultImageViewer = "swayimg.desktop";
      defaultVideoPlayer = "mpv.desktop";
      defaultAudioPlayer = "mpv.desktop";
      defaultBrowser = "firefox.desktop";
      defaultFileManager = "rummage.desktop";

      mediaDefaults = lib.mkMerge [
        (defaultsFor "image/" defaultImageViewer)
        (defaultsFor "video/" defaultVideoPlayer)
        (defaultsFor "audio/" defaultAudioPlayer)
      ];

      manualDefaults = {
        # Directory
        "inode/directory" = defaultFileManager;
        "x-scheme-handler/file" = defaultFileManager;
        # Text
        "application/json" = defaultTextEditor;
        "application/toml" = defaultTextEditor;
        "application/x-sh" = defaultTextEditor;
        "application/x-shellscript" = defaultTextEditor;
        "application/xml" = defaultTextEditor;
        "application/yaml" = defaultTextEditor;
        # Browser
        "x-scheme-handler/http" = defaultBrowser;
        "x-scheme-handler/https" = defaultBrowser;
      };
    in
      lib.mkMerge [mediaDefaults manualDefaults];
  };
}
