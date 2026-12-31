{ config, ... }:
let
  ocamlPackages = config.languages.ocaml.packages;
in
{
  languages.ocaml = {
    enable = true;
    lsp.enable = true;
  };

  packages = with ocamlPackages; [
    ocamlformat
    dream
    caqti
    caqti-lwt
    caqti-driver-postgresql
    yojson
    ppx_deriving
    ppx_deriving_yojson
    cmarkit
    alcotest
    zarith
  ];
}
