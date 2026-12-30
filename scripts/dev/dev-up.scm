#!/usr/bin/env guile
!#
(use-modules (lib)
             (ice-9 match))

(define root (repo-root))
(define public-dir (path-join root (env-or "FELARX_PUBLIC_DIR" "public")))
(define backup-dir (path-join root (env-or "FELARX_BACKUP_DIR" ".felarx-backups")))

(define (preflight build?)
  (ensure-dir (path-join public-dir "docs"))
  (ensure-dir backup-dir)
  (when build?
    (run! "guile" "--no-auto-compile"
          "-L" (path-join root "scripts/dev")
          (path-join root "scripts/dev/dev-build.scm")
          "all")))

(define (main args)
  (with-cwd root
    (match args
      (("--db-only")
       (log-info "Starting Postgres only via devenv...")
       (execlp "devenv" "devenv" "processes" "up" "postgres"))
      (("--no-build")
       (preflight #f)
       (log-info "Starting Felarx stack via devenv up...")
       (execlp "devenv" "devenv" "up"))
      (()
       (preflight #t)
       (log-info "Starting Felarx stack via devenv up...")
       (execlp "devenv" "devenv" "up"))
      (_
       (die "Usage: dev-up [--db-only | --no-build]")))))

(main (cdr (command-line)))
