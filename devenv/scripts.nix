{ ... }:
{
  scripts = {
    ocaml-lock.exec = "dune pkg lock";
    ocaml-deps.exec = "dune build @pkg-install";
    ocaml-depexts.exec = "dune show depexts";
    ocaml-build.exec = "dune build";
    ocaml-dev.exec = ''dune exec felarx -- "$@"'';
    ocaml-watch.exec = ''dune exec --watch felarx -- "$@"'';
    ocaml-fmt.exec = "dune fmt";
    ocaml-test.exec = "dune runtest";

    dev-up.exec = ''
      exec guile --no-auto-compile scripts/dev-up.scm "$@"
    '';

    dev-build.exec = ''
      exec guile --no-auto-compile scripts/dev-build.scm "$@"
    '';

    dev-check.exec = ''
      exec guile --no-auto-compile scripts/dev-check.scm "$@"
    '';

    dev-db-migrate.exec = ''
      exec guile --no-auto-compile scripts/dev-db.scm migrate "$@"
    '';

    dev-db-backup.exec = ''
      exec guile --no-auto-compile scripts/dev-db.scm backup "$@"
    '';

    dev-db-restore.exec = ''
      exec guile --no-auto-compile scripts/dev-db.scm restore "$@"
    '';

    vscode-setup.exec = ''
      exec bash scripts/vscode-setup.sh "$@"
    '';

    prod-build.exec = ''
      exec nu nix/scripts/build-assets.nu "$@"
    '';
  };
}
