#!/usr/bin/env guile
!#
(use-modules (lib))

(define root (repo-root))
(define public-dir (path-join root (env-or "FELARX_PUBLIC_DIR" "public")))

(log-info "Running production asset build (Nushell)...")
(with-cwd root
  (run! "nu" "nix/scripts/build-assets.nu" "--out" public-dir)
  (when (or (has-file? "backend/bin/main.ml") (has-file? "backend/dune"))
    (log-info "Building OCaml release profile...")
    (run! "dune" "build" "--profile=release"))
  (log-ok "Production verification complete."))
