{
  config,
  lib,
  users,
  ...
}: {
  nix-secrets = {
    secrets = lib.genAttrs ["github_token" "gitlab_token"] (_: {
      recipients = ["allHosts"];
    });

    templates."nix-access-tokens.conf" = {
      owner = lib.head users; # tack needs this to read the tokens
      content = ''
        access-tokens = github.com=${config.nix-secrets.secrets.github_token.templateKey} gitlab.com=PAT:${config.nix-secrets.secrets.gitlab_token.templateKey}
      '';
    };
  };

  nix = {
    optimise.automatic = true;
    settings =
      {
        experimental-features = [
          "nix-command"
          "flakes"
          "pipe-operators"
        ];
        netrc-file = config.nix-secrets.templates.".netrc".path;
        allowed-users = users;
        trusted-users = users;
      }
      // import ../../caches.nix;
    extraOptions = ''
      !include ${config.nix-secrets.templates."nix-access-tokens.conf".path}
    '';
  };
}
