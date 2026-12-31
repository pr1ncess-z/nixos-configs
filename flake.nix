{
  description = "NixOS for pr1ncess";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
    chaotic.url = "github:chaotic-cx/nyx/nyxpkgs-unstable";
    # nix-cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel/release";
    pi.url = "github:lukasl-dev/pi.nix";
    
    sonora.url = "github:sonorahq/sonora/stable";
    
    slippi.url = "github:lytedev/slippi-nix";
    slippi.inputs.nixpkgs.follows = "nixpkgs";

    
    twintaillauncher = {
      url = "github:axioncs/twintaillauncher-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    silentSDDM = {
       url = "github:uiriansan/SilentSDDM";
       inputs.nixpkgs.follows = "nixpkgs";
    };

    cachyos-settings = {
      url = "github:Daaboulex/cachyos-settings-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    /*-- zsh --*/
    plugin-zsh-autosuggestions = {
      url = "github:zsh-users/zsh-autosuggestions";
      flake = false;
    };
    plugin-zsh-syntax-highlighting = {
      url = "github:zsh-users/zsh-syntax-highlighting";
      flake = false;
    };
  };

  outputs = { self, nixpkgs, home-manager, chaotic, slippi, ... } @ inputs:
  let
    system = "x86_64-linux";
    pkgs = nixpkgs.legacyPackages.${system};

    # slippi-nix's common.nix and nixpkgs' appimage-run both leave libgpg-error
    # out of their FHS envs, but the bundled libgcrypt.so.20 needs it: Dolphin
    # dies with exit 127 and the launcher reports "Required libraries for
    # launching Dolphin may be missing". The dip below wraps the nix-packaged
    # AppImages, and the overlay below fixes appimage-run which runs the
    # GitHub-downloaded ones.
    # shortcut: drop once slippi-nix adds libgpg-error itself AND nixpkgs'
    # appimage-run adds it to extraPkgs.
    appimageTools = pkgs.appimageTools // {
      wrapType2 = args:
        pkgs.appimageTools.wrapType2 (args // {
          extraPkgs = p: (args.extraPkgs or (_: [ ])) p ++ [ p.libgpg-error ];
        });
    };
    slippiSrc = slippi.outPath;
    slippiSources = pkgs.callPackage "${slippiSrc}/_sources/generated.nix" { };
    slippiPackages = {
      slippi-launcher = pkgs.callPackage "${slippiSrc}/packages/slippi-launcher.nix" {
        inherit appimageTools;
        source = slippiSources.launcher;
      };
      slippi-netplay = pkgs.callPackage "${slippiSrc}/packages/slippi-netplay.nix" {
        inherit appimageTools;
        source = slippiSources.netplay;
      };
      slippi-netplay-beta = pkgs.callPackage "${slippiSrc}/packages/slippi-netplay-beta.nix" {
        inherit appimageTools;
        source = slippiSources.netplay-beta;
      };
      slippi-playback = pkgs.callPackage "${slippiSrc}/packages/slippi-playback.nix" {
        inherit appimageTools;
        source = slippiSources.playback;
      };
    };
    slippi-launcher-desktop = pkgs.callPackage "${slippiSrc}/packages/slippi-launcher-desktop.nix" (
      slippiPackages // { inherit (pkgs) formats; }
    );
  in
  {
    nixosConfigurations.nixos-durian = nixpkgs.lib.nixosSystem {
      inherit system;
      specialArgs = { inherit inputs; }; # This passes `inputs` to configuration.nix
      modules = [
        (
          { pkgs, inputs, ... }:
            {
              nixpkgs.overlays = [
                inputs.pi.overlays.default

                # appimage-run's FHS env lacks libgpg-error, which the
                # Dolphin AppImages downloaded by slippi-launcher need at runtime.
                (final: prev: {
                  appimage-run = prev.appimage-run.override {
                    extraPkgs = pkgs: [ pkgs.libgpg-error ];
                  };
                })
              ];
            }
        )

        ./hosts/durian/configuration.nix
        ./hosts/durian/hardware-configuration.nix
        ./modules/gaming.nix
        ./users/will/nixos.nix

        chaotic.nixosModules.default
        inputs.cachyos-settings.nixosModules.default
        slippi.nixosModules.default
        {
          environment.systemPackages = [
            slippi-launcher-desktop
          ];
        }

        home-manager.nixosModules.home-manager
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            users.will = import ./users/will/home.nix;
            backupFileExtension = "backup";
            extraSpecialArgs = { inherit inputs; };
          };
        }
      ];
    };
  };
  nixConfig = {
    extra-substituters = [
      "https://nyx-cache.chaotic.cx/"
      "https://chaotic-nyx.cachix.org"
      "https://nix-community.cachix.org"
      "https://yazi.cachix.org"
      "https://hyprland.cachix.org"
      # "https://attic.xuyh0120.win/lantian"
      "https://noctalia.cachix.org"
      "https://pi.cachix.org"
      "https://sonora.cachix.org"
    ];
    extra-trusted-public-keys = [
      "nyx-cache.chaotic.cx:dJxTrgMC3V3cFfyIiBQDQorG6k1LsqurH/srpMSq7qk="
      "chaotic-nyx.cachix.org-1:HfnXSw4pj95iI/n17rIDy40agHj12WfF+Gqk6SonIT8="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
      "yazi.cachix.org-1:Dcdz63NZKfvUCbDGngQDAZq6kOroIrFoyO064uvLh8k="
      "hyprland.cachix.org-1:a7pgxzMz7+chwVL3/pzj6jIBMioiJM7ypFP8PwtkuGc="
      # "lantian:EeAUQ+W+6r7EtwnmYjeVwx5kOGEBpjlBfPlzGlTNvHc="
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "pi.cachix.org-1:lGeoGJaZ5ZDabuRzkcD5EBTNnDM4HJ1vqeOxlWk1Flk="
      "sonora.cachix.org-1:qbPeDsvZPbwUWHpQS5Oe0bjz5oHAVscHem+MCzwrc9Q="
    ];
  };
}
