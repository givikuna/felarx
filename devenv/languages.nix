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
    ./languages/typescript.nix
    ./languages/vue.nix
    ./languages/elm.nix
    ./languages/javascript.nix
    ./languages/javascript.nix

    # dev
    ./languages/nix.nix
  ];
}
