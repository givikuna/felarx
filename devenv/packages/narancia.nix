{ pkgs, inputs, ... }:
let
  system = pkgs.stdenv.hostPlatform.system;
in
{
  packages = [
    inputs.narancia.packages.${system}.narancia
  ];
}
