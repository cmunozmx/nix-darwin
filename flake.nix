{
  description = "macOS system — nix-darwin + home-manager (ported from Bluefin-dx)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = inputs@{ self, nixpkgs, nix-darwin, home-manager }:
    let
      # ── EDIT THESE for the target Mac ────────────────────────────────
      system   = "aarch64-darwin"; # Intel Mac → "x86_64-darwin"
      username = "deanvlue";       # your macOS short user name (`whoami`)
      hostname = "work-mac";
      vmUser   = "deploy";         # login user on the NixOS dev VM
      # ─────────────────────────────────────────────────────────────────
    in {
      darwinConfigurations.${hostname} = nix-darwin.lib.darwinSystem {
        inherit system;
        specialArgs = { inherit inputs username hostname; };
        modules = [
          ./hosts/work-mac.nix
          ./modules/packages.nix
          ./modules/homebrew.nix
          ./modules/aerospace.nix
        ];
      };

      # Standalone home-manager: run as your user, no sudo needed:
      #   home-manager switch --flake .#deanvlue
      homeConfigurations.${username} = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          inherit system;
          config.allowUnfree = true;
        };
        extraSpecialArgs = { inherit username; };
        modules = [ ./home/home.nix ];
      };

      # NixOS C/C++ dev VM (UTM, Apple Virtualization, aarch64). Inside the VM:
      #   sudo nixos-rebuild switch --flake .#devvm
      nixosConfigurations.devvm = nixpkgs.lib.nixosSystem {
        system = "aarch64-linux";
        specialArgs = { inherit inputs; username = vmUser; hostname = "devvm"; };
        modules = [
          ./hosts/devvm/configuration.nix
          ./modules/nixos/cdev.nix
          # home-manager CLI on PATH; the user env itself is standalone below.
          ({ pkgs, ... }: { environment.systemPackages = [ home-manager.packages.aarch64-linux.home-manager ]; })
        ];
      };

      # Standalone home-manager for the VM user, no sudo. Inside the VM:
      #   home-manager switch --flake .#deploy@devvm
      homeConfigurations."${vmUser}@devvm" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "aarch64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = { username = vmUser; };
        modules = [ ./hosts/devvm/home.nix ];
      };

      # `nix fmt`
      formatter.${system} = nixpkgs.legacyPackages.${system}.nixpkgs-fmt;
    };
}
