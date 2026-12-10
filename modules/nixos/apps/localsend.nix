{
  tags = ["desktop"];
  platforms = ["linux"];
  module = {
    pkgs,
    lib,
    ...
  }: {
    # is this file even necessary...? 😔
    programs.localsend = {
      enable = lib.mkDefault true;
      package = pkgs.localsend;
      openFirewall = true;
    };
  };
}
