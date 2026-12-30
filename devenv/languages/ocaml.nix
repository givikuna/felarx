{ pkgs, ... }:
let
  ocamlPkgs = pkgs.ocamlPackages;
in
{
  packages = with ocamlPkgs; [
    ocaml
    dune_3
    findlib
    ocaml-lsp
    ocamlformat
    utop
    odoc
    dream
    caqti
    caqti-lwt
    caqti-driver-postgresql
    yojson
    ppx_deriving
    ppx_deriving_yojson
    cmarkit
    alcotest
  ];
}
