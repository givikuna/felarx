{ ... }:
{
  processes = {
    backend = {
      exec = ''
        set -euo pipefail
        cd "$DEVENV_ROOT"
        if [ -f backend/bin/main.ml ] || [ -f backend/src/main.ml ]; then
          dev-db-migrate
          exec dune exec --watch felarx
        else
          echo "[backend] No OCaml entry point yet; idling until scaffolded."
          exec sleep infinity
        fi
      '';
      process-compose.depends_on.postgres.condition = "process_healthy";
    };

    frontend = {
      exec = ''
        set -euo pipefail
        cd "$DEVENV_ROOT"
        if [ -f frontend/package.json ]; then
          [ -d frontend/node_modules ] || npm --prefix frontend ci
          exec npm --prefix frontend run dev
        else
          echo "[frontend] No frontend/package.json yet; idling until scaffolded."
          exec sleep infinity
        fi
      '';
    };
  };
}
