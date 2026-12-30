{ ... }:
{
  imports = [
    # backend
    ./languages/ocaml.nix

    # scripts
    ./languages/scheme.nix
    ./languages/elvish.nix
    ./languages/nushell.nix

    # frontend
    ./languages/javascript.nix
    ./languages/typescript.nix
    ./languages/vue.nix
    ./languages/elm.nix

    # dev
    ./languages/nix.nix
  ];
}
