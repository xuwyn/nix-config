{
  types,
  username,
  flakePath,
  promise,
  ...
}: {
  inputs = {
    mkWrapper.from = {parent}: parent.mkWrapper;
    nixpkgs.from = {parent}: parent.nixpkgs;
  };

  options = {
    username = {
      type = types.string;
      default = username;
    };
    flakePath = {
      type = types.string;
      default = flakePath;
      description = "Path to the flake relative to $HOME";
    };
    package = {
      type = types.derivation;
      default = promise ({inputs}: inputs.nixpkgs.pkgs.nh);
    };
  };

  inputs.mkWrapper.options = promise ({
    options,
    inputs,
  }: let
    isDarwin = inputs.nixpkgs.pkgs.stdenv.hostPlatform.isDarwin;
    homeDirectory =
      if isDarwin
      then "/Users/${options.username}"
      else "/home/${options.username}";
  in {
    inherit (options) package;
    environment.NH_FLAKE = "${homeDirectory}/${options.flakePath}";
  });

  result = promise ({results}: results.mkWrapper);
}
