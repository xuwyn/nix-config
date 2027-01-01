{
  config,
  lib,
  pkgs,
  users,
  inputs,
  system,
  ...
}: let
  cfg = config.custom.attic;
  tomlFormat = pkgs.formats.toml {};
in {
  options.custom.attic = {
    tailscaleDomain = lib.mkOption {
      type = lib.types.str;
      default = "puffin.tail9fb2b9.ts.net";
      description = "Tailnet of the cache server";
    };
  };

  config = {
    # TODO: Every host uses the same token for all caches... ¯\_(ツ)_/¯
    nix-secrets.secrets.attic_token = {
      owner = lib.head users;
      recipients = ["puffin" "lettuce" "xuwyn"]; # fucking hate this
    };

    nix-secrets.templates.".netrc".content = ''
      machine ${cfg.tailscaleDomain}
      password ${config.nix-secrets.secrets.attic_token.templateKey}
    '';

    environment.systemPackages = [inputs.nixpkgs.legacyPackages.${system}.attic-client];

    hj.xdg.config.files."attic/config.toml".source = tomlFormat.generate "attic-config.toml" {
      default-server = "tailscale";
      servers.tailscale = {
        endpoint = "https://${cfg.tailscaleDomain}";
        token-file = config.nix-secrets.secrets.attic_token.path;
      };
    };
  };
}
