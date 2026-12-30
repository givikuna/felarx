{ ... }:
let
  guileRun = script: ''
    ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
    exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/${script}" "$@"
  '';
in
{
  scripts = {
    # ocaml & dune
    ocaml-lock.exec = "dune pkg lock";
    ocaml-deps.exec = "dune build @pkg-install";
    ocaml-depexts.exec = "dune show depexts";
    ocaml-build.exec = "dune build";
    ocaml-dev.exec = ''dune exec felarx -- "$@"'';
    ocaml-watch.exec = ''dune exec --watch felarx -- "$@"'';
    ocaml-fmt.exec = "dune fmt";
    ocaml-test.exec = "dune runtest";

    # dev lifecycle (guileeee scheme)
    dev-up.exec = guileRun "scripts/dev/dev-up.scm";
    dev-build.exec = guileRun "scripts/dev/dev-build.scm";
    dev-check.exec = guileRun "scripts/dev/dev-check.scm";
    dev-db-migrate.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/scripts/dev/dev-db.scm" migrate "$@"
    '';
    dev-db-reset.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/scripts/dev/dev-db.scm" reset "$@"
    '';
    dev-db-backup.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/scripts/dev/dev-db.scm" backup "$@"
    '';
    dev-db-restore.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/scripts/dev/dev-db.scm" restore "$@"
    '';
    dev-db-status.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/scripts/dev/dev-db.scm" status "$@"
    '';
    dev-db-psql.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec guile --no-auto-compile -L "$ROOT/scripts/dev" "$ROOT/scripts/dev/dev-db.scm" psql "$@"
    '';

    # prod build & local prod verification
    prod-build.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec nu "$ROOT/nix/scripts/build-assets.nu" "$@"
    '';
    prod-verify.exec = guileRun "scripts/prod/prod-verify.scm";

    # editor tooling (Bash)
    vscode-setup.exec = ''
      ROOT="''${DEVENV_ROOT:-$(git rev-parse --show-toplevel)}"
      exec bash "$ROOT/scripts/vscode/vscode-setup.sh" "$@"
    '';
  };
}
