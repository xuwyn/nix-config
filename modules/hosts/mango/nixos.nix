{
  targets = ["mango"];
  module = {
    self,
    pkgs,
    config,
    lib,
    system,
    inputs,
    ...
  }: let
    wm = self.wrapperModules.${system};
  in {
    imports = [
      ./_hardware-configuration.nix
      inputs.chaotic.nixosModules.default # for cachyos kernel
    ];

    environment.systemPackages = with wm; [
      (ff {})
      (bottom {})
      (cava {noctaliaThemeEnabled = true;})
      (btop {noctaliaThemeEnabled = true;})
      (kitty {noctaliaThemeEnabled = true;})
      (zeditor {noctaliaThemeEnabled = true;})
      (sonora {noctaliaThemeEnabled = true;})
      (yazi {noctaliaThemeEnabled = true;})
      (zellij {noctaliaThemeEnabled = true;})
      (firefox {})
      (spicetify {})
      (maa-cli {})
      (helix {})
      (nvf {})
      (shop {})
      pkgs.cressida-ccache
      inputs.umbrella-fetch.packages.${system}.default
    ];

    # cachyos kernel
    chaotic.nyx.cache.enable = false; # disable this due to duplication
    boot.kernelPackages = pkgs.linuxPackages_cachyos;
    hardware.nvidia.package = pkgs.nvidia_cachyos;

    services = {
      upower.enable = false;
      power-profiles-daemon.enable = false;
    };

    # use cressida for now
    programs.nixcord.enable = false;

    custom = {
      printing.enable = false;

      ccache.packages = {
        cressida-ccache = _:
          inputs.cressida.packages.${system}.default.overrideAttrs (old: {
            patches =
              (old.patches or [])
              ++ [
                inputs.cressida-pr82
                inputs.cressida-pr83
              ];
          });
      };

      ssh.hosts = {
        apricot = {};
        puffin = {};
        nopal = {};
        "nopal.local" = {};
        "apricot.local" = {};
        "puffin.local" = {};
      };

      zram.tmpMaxSize = "4096";

      nvidia.hybrid = {
        enable = true;
        mode = "sync";
        nvidiaBusId = "PCI:1:0:0";
        amdgpuBusId = "PCI:15:0:0";
      };

      deploy.controller.enable = true;

      preservation.users.wyn = {
        directories = [
          ".android"
          ".steam"
        ];
      };

      displayManager.mode = "silent";
      # nixcord.noctaliaThemeEnabled = true;

      desktop = {
        monitors = map (name: {
          inherit name;
          width = 1920;
          height = 1080;
          x = 0;
          y = 0;
          refresh = 164.955;
          workspaces = 3;
        }) ["DP-1" "DP-4"];

        startupCommands = [
          "fcitx5 -d -r"
          "pkill openrgb; sleep 1; openrgb --startminimized --profile purple;"
        ];
      };
    };
  };
}
