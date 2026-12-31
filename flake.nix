{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs =
    { self, nixpkgs }:
    let
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f (import nixpkgs { inherit system; }));
    in
    {
      packages = forAllSystems (pkgs: rec {
        felarx = pkgs.callPackage ./nix/packages/felarx.nix {
          ocamlPackages = pkgs.ocaml-ng.ocamlPackages_5_2;
        };
        default = felarx;
      });

      nixosModules = {
        felarx = import ./nix/modules/felarx.nix { flake = self; };
        default = self.nixosModules.felarx;
      };
    };
}
