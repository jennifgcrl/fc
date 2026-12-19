{
  description = "jennifcrl systems";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    nixpkgs-fast.url = "github:NixOS/nixpkgs/nixos-unstable";

    nix-darwin.url = "github:nix-darwin/nix-darwin";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";

    lanzaboote.url = "github:nix-community/lanzaboote";
    lanzaboote.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      nixpkgs-fast,
      nix-darwin,
      home-manager,
      lanzaboote,
      ...
    }:
    let
      forAllSystems =
        f:
        nixpkgs.lib.genAttrs [
          "x86_64-linux"
          "aarch64-linux"
          "aarch64-darwin"
        ] (system: f system);

      forAllSystemsPkgs = f: forAllSystems (system: f nixpkgs.legacyPackages.${system});

      darwinSystem =
        hostName:
        nix-darwin.lib.darwinSystem {
          system = "aarch64-darwin";
          specialArgs = {
            inherit self hostName home-manager;
          };
          modules = [
            ./hosts/${hostName}
          ];
        };

      nixosSystem =
        hostName:
        nixpkgs.lib.nixosSystem {
          system = "x86_64-linux";
          specialArgs = {
            inherit
              self
              hostName
              home-manager
              lanzaboote
              nixpkgs-fast
              ;
          };
          modules = [
            ./hosts/${hostName}
          ];
        };
    in
    {
      darwinConfigurations."laptop3" = darwinSystem "laptop3";
      darwinConfigurations."laptop4" = darwinSystem "laptop4";
      nixosConfigurations."server1" = nixosSystem "server1";
      nixosConfigurations."server3" = nixosSystem "server3";
      nixosConfigurations."router0" = nixosSystem "router0";

      formatter = forAllSystemsPkgs (pkgs: pkgs.nixfmt-tree);

      checks = forAllSystemsPkgs (pkgs: {
        formatting = pkgs.runCommand "formatting" { nativeBuildInputs = [ pkgs.nixfmt ]; } ''
          find ${self} -name '*.nix' -exec nixfmt --check {} +
          touch $out
        '';
      });

      devShells = forAllSystemsPkgs (pkgs: {
        default = pkgs.mkShell {
          packages = with pkgs; [
            pre-commit
          ];
        };
      });
    };
}
