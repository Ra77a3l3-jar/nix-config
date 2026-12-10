{
  description = "My first Nix + distro config";

  nixConfig = {
    # Binary cache for the CachyOS-signed kernel/bootloader packages (palantir EAC)
    extra-substituters = [ "https://cache.lantian.pub/lantian" ];
    extra-trusted-public-keys = [ "lantian:WVGO7vsRMSEN+h7Lp7kv6SAmrkEXgUGbbXm7jMDjBuQ=" ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-26.11";
    nixpkgs-unstable.url = "github:nixos/nixpkgs/nixos-unstable";

    # Keep Hyprland and GUI utilities on one compatible HyprWM release
    hyprnix.url = "github:hyprwm/hyprnix";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helium = {
      url = "github:AlvaroParker/helium-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    helix-steel = {
      url = "github:Ra77a3l3-jar/helix/steel-personal-branch";
    };

    nhx = {
      url = "github:Ra77a3l3-jar/nhx";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    sonora.url = "github:sonorahq/sonora";

    mistral-vibe = {
      url = "github:mistralai/mistral-vibe";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    # CachyOS-signed EAC kernel + signed systemd-boot for Fortnite on palantir
    cachyos-kernel.url = "github:xddxdd/nix-cachyos-kernel";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-unstable,
      home-manager,
      zen-browser,
      helium,
      helix-steel,
      nhx,
      mistral-vibe,
      ...
    }@inputs:
    let
      system = "x86_64-linux";
      pkgs = import nixpkgs {
        inherit system;
        config = {
          allowUnfree = true;
          nvidia.acceptLicense = true;
        };
      };
      pkgs-unstable = import nixpkgs-unstable {
        inherit system;
        config.allowUnfree = true;
      };
      extraSpecialArgs = {
        inherit
          inputs
          pkgs-unstable
          zen-browser
          helium
          helix-steel
          nhx
          mistral-vibe
          ;
        inherit system;
      };
    in
    {
      nixosConfigurations = {
        bobasek = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs pkgs-unstable;
          };
          modules = [
            ./hosts/bobasek/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                extraSpecialArgs = extraSpecialArgs // {
                  isNixOS = true;
                  hostName = "bobasek";
                };
                users.raffaele = import ./hosts/bobasek/home.nix;
              };
            }
          ];
        };

        palantir = nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            inherit inputs pkgs-unstable;
          };
          modules = [
            ./hosts/palantir/configuration.nix
            home-manager.nixosModules.home-manager
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                extraSpecialArgs = extraSpecialArgs // {
                  isNixOS = true;
                  hostName = "palantir";
                };
                users.raffaele = import ./hosts/palantir/home.nix;
              };
            }
          ];
        };
      };

      homeConfigurations = {
        "raffaele@legion" = home-manager.lib.homeManagerConfiguration {
          inherit pkgs;
          extraSpecialArgs = extraSpecialArgs // {
            isNixOS = false;
            hostName = "legion";
          };
          modules = [
            ./hosts/legion/home.nix
          ];
        };
      };
    };
}
