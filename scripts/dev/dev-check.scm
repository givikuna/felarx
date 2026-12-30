#!/usr/bin/env guile
!#
(use-modules (lib)
             (ice-9 match))

(define root (repo-root))

(define (check-ocaml)
  (with-cwd root
    (if (or (has-file? "backend/bin/main.ml")
            (has-file? "backend/lib/dune")
            (has-file? "backend/dune"))
        (begin
          (log-info "Checking OCaml format, build, and tests...")
          (run! "dune" "build" "@fmt")
          (run! "dune" "runtest")
          (log-ok "OCaml checks passed."))
        (log-warn "No OCaml sources yet; skipping OCaml checks."))))

(define (check-frontend)
  (let ((fe-dir (path-join root "frontend")))
    (if (has-file? (path-join fe-dir "package.json"))
        (begin
          (log-info "Checking Astro + Vue + TypeScript...")
          (run! "npm" "--prefix" fe-dir "run" "check")
          (log-ok "Frontend checks passed."))
        (log-warn "frontend/package.json not found yet; skipping frontend checks."))))

(define (check-elm)
  (let ((docs-dir (path-join root "client-docs")))
    (if (has-file? (path-join docs-dir "elm.json"))
        (begin
          (log-info "Checking Elm client-docs...")
          (with-cwd docs-dir
            (run! "elm-format" "--validate" "src")
            (run! "elm" "make" "src/Main.elm" "--output=/dev/null"))
          (log-ok "Elm checks passed."))
        (log-warn "client-docs/elm.json not found yet; skipping Elm checks."))))

(define (check-nix-and-scripts)
  (with-cwd root
    (log-info "Checking Nix formatting and Bash scripts...")
    (run! "nixfmt" "--check" "devenv.nix" "devenv")
    (when (has-file? "scripts/vscode/vscode-setup.sh")
      (run! "shellcheck" "scripts/vscode/vscode-setup.sh"))
    (log-ok "Nix & shell checks passed.")))

(define (main args)
  (match args
    (() (check-nix-and-scripts) (check-ocaml) (check-frontend) (check-elm))
    (("fast") (check-nix-and-scripts))
    (("ocaml") (check-ocaml))
    (("frontend") (check-frontend))
    (("elm") (check-elm))
    (_ (die "Usage: dev-check [fast|ocaml|frontend|elm]"))))

(main (cdr (command-line)))
