{
  inputs,
  self,
  ...
}: let
  multiverseOverlays = pkgs: final: prev:
    builtins.listToAttrs (map
      (p: {
        name = p.name;
        value = inputs.multiverse.multiverse.${final.stdenv.hostPlatform.system}.version p.name p.version;
      })
      pkgs);
in [
  (multiverseOverlays [])

  (final: prev: {
    zsh = self.wrapperModules.${final.stdenv.hostPlatform.system}.zsh {};
  })
]
