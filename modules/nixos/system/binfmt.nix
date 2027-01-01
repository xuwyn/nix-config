{
  platforms = ["linux"];
  module = {
    config,
    lib,
    pkgs,
    ...
  }: {
    options.custom.binfmt.enable =
      (lib.mkEnableOption "Extra architecture emulation (aarch64-linux) and AppImage support")
      // {default = true;};

    config = lib.mkIf config.custom.binfmt.enable {
      boot.binfmt = {
        # emulated extra architecture
        emulatedSystems = ["aarch64-linux"];
        preferStaticEmulators = true;

        # Appimage Support
        registrations.appimage = {
          wrapInterpreterInShell = false;
          interpreter = "${pkgs.appimage-run}/bin/appimage-run";
          recognitionType = "magic";
          offset = 0;
          mask = ''\xff\xff\xff\xff\x00\x00\x00\x00\xff\xff\xff'';
          magicOrExtension = ''\x7fELF....AI\x02'';
        };
      };
    };
  };
}
