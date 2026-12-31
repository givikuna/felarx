{ ... }:
{
  imports = [
    ./hooks/check-merge-conflicts.nix
    ./hooks/elm-format.nix
    ./hooks/end-of-file-fixer.nix
    ./hooks/narancia.nix
    ./hooks/nixfmt.nix
    ./hooks/ocamlformat.nix
    ./hooks/prettier.nix
    ./hooks/shellcheck.nix
    ./hooks/trim-trailing-whitespace.nix
  ];
}
