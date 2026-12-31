{ pkgs, config, ... }:
let
  ocamlPackages = config.languages.ocaml.packages;
in
{
  languages.ocaml = {
    enable = true;
    lsp.enable = true;
  };

  packages =
    (with ocamlPackages; [
      ocamlformat
    ])
    ++ (with pkgs; [
      pkg-config
      libev
      gmp
      openssl
      postgresql_16.lib
    ]);
}
