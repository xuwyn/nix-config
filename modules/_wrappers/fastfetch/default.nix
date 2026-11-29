{promise, ...}: {
  options.settings.default = promise ({inputs}: let
    logos = import ./logos.nix inputs.nixpkgs.pkgs;
  in
    import ./profiles/mini.nix logos.nixos);
}
