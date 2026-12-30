#!/usr/bin/env guile
!#
(use-modules (lib)
             (ice-9 match))

(define root (repo-root))
(define public-dir (path-join root (env-or "FELARX_PUBLIC_DIR" "public")))

(define (build-backend)
  (log-info "Building OCaml backend...")
  (with-cwd root
    (if (or (has-file? "backend/bin/main.ml")
            (has-file? "backend/lib/dune")
            (has-file? "backend/dune"))
        (begin
          (run! "dune" "build")
          (log-ok "Backend built."))
        (log-warn "No backend dune targets found yet; skipping."))))

(define (build-frontend)
  (let ((fe-dir (path-join root "frontend")))
    (if (has-file? (path-join fe-dir "package.json"))
        (begin
          (log-info "Building Astro + Vue frontend...")
          (unless (has-dir? (path-join fe-dir "node_modules"))
            (run! "npm" "--prefix" fe-dir "ci"))
          (run! "npm" "--prefix" fe-dir "run" "build")
          (ensure-dir public-dir)
          (when (has-dir? (path-join fe-dir "dist"))
            (run! "rsync" "-a" "--delete" "--exclude=docs"
                  (string-append (path-join fe-dir "dist") "/")
                  (string-append public-dir "/")))
          (log-ok "Frontend built -> ~a" public-dir))
        (log-warn "frontend/package.json not found yet; skipping frontend build."))))

(define (build-docs)
  (let* ((docs-dir (path-join root "client-docs"))
         (out-dir (path-join public-dir "docs"))
         (out-js (path-join out-dir "elm.js")))
    (if (has-file? (path-join docs-dir "elm.json"))
        (begin
          (log-info "Building Elm client-docs...")
          (ensure-dir out-dir)
          (with-cwd docs-dir
            (run! "elm" "make" "src/Main.elm" "--output" out-js))
          (when (has-file? (path-join docs-dir "index.html"))
            (run! "cp" (path-join docs-dir "index.html") (path-join out-dir "index.html")))
          (when (has-dir? (path-join root "docs/client"))
            (run! "rsync" "-a"
                  (string-append (path-join root "docs/client") "/")
                  (string-append (path-join out-dir "content") "/")))
          (log-ok "Client docs built -> ~a" out-dir))
        (log-warn "client-docs/elm.json not found yet; skipping docs build."))))

(define (main args)
  (ensure-dir public-dir)
  (match args
    (() (build-backend) (build-frontend) (build-docs))
    (("all") (build-backend) (build-frontend) (build-docs))
    (("backend") (build-backend))
    (("frontend") (build-frontend))
    (("docs") (build-docs))
    (_ (die "Usage: dev-build [all|backend|frontend|docs]"))))

(main (cdr (command-line)))
