#!/usr/bin/env guile
!#
(use-modules (lib)
             (ice-9 ftw)
             (ice-9 format)
             (ice-9 match)
             (srfi srfi-1)
             (srfi srfi-19))

(define root (repo-root))
(define db-url (env-or "FELARX_DATABASE_URL" "postgresql://felarx:felarx@127.0.0.1:5432/felarx_dev"))
(define migrations-dir (path-join root (env-or "FELARX_MIGRATIONS_DIR" "backend/migrations")))
(define backup-dir (path-join root (env-or "FELARX_BACKUP_DIR" ".felarx-backups")))
(define backup-keep (or (string->number (env-or "FELARX_BACKUP_KEEP" "2")) 2))

(define (wait-for-pg)
  (let loop ((tries 20))
    (cond
      ((cmd-ok? "pg_isready" "-d" db-url "-q") #t)
      ((<= tries 0)
       (die "Postgres is not reachable at ~a. Start it with `dev-up --db-only` or `dev-up`." db-url))
      (else
       (sleep 1)
       (loop (- tries 1))))))

(define (psql-exec sql)
  (run! "psql" db-url "-v" "ON_ERROR_STOP=1" "-q" "-c" sql))

(define (psql-query-line sql)
  (capture-line (format #f "psql ~s -t -A -c ~s" db-url sql)))

(define (ensure-migrations-table)
  (psql-exec
   "CREATE TABLE IF NOT EXISTS schema_migrations (
      version TEXT PRIMARY KEY,
      applied_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );"))

(define (sql-files)
  (if (has-dir? migrations-dir)
      (or (scandir migrations-dir (lambda (f) (string-suffix? ".sql" f)) string<?) '())
      '()))

(define (cmd-migrate)
  (wait-for-pg)
  (ensure-migrations-table)
  (let ((files (sql-files)))
    (if (null? files)
        (log-warn "No SQL migrations found in ~a." migrations-dir)
        (for-each
         (lambda (fname)
           (let ((applied (psql-query-line
                           (format #f "SELECT 1 FROM schema_migrations WHERE version = '~a';" fname))))
             (if (equal? applied "1")
                 (log-info "Already applied: ~a" fname)
                 (begin
                   (log-info "Applying migration: ~a" fname)
                   (run! "psql" db-url "-v" "ON_ERROR_STOP=1" "-f" (path-join migrations-dir fname))
                   (psql-exec (format #f "INSERT INTO schema_migrations (version) VALUES ('~a');" fname))
                   (log-ok "Applied: ~a" fname)))))
         files))))

(define (cmd-reset)
  (wait-for-pg)
  (log-warn "Dropping and recreating public schema in ~a..." db-url)
  (psql-exec "DROP SCHEMA public CASCADE; CREATE SCHEMA public;")
  (cmd-migrate)
  (log-ok "Database reset complete."))

(define (backup-files-desc)
  (if (has-dir? backup-dir)
      (or (scandir backup-dir (lambda (f) (string-suffix? ".dump" f)) string>?) '())
      '()))

(define (prune-backups)
  (let ((files (backup-files-desc)))
    (when (> (length files) backup-keep)
      (for-each
       (lambda (old)
         (let ((full (path-join backup-dir old)))
           (delete-file full)
           (log-info "Pruned old backup (keeping ~a): ~a" backup-keep old)))
       (drop files backup-keep)))))

(define (cmd-backup)
  (wait-for-pg)
  (ensure-dir backup-dir)
  (let* ((stamp (date->string (current-date) "~Y~m~d-~H~M~S"))
         (target (path-join backup-dir (format #f "felarx-~a.dump" stamp))))
    (log-info "Creating backup -> ~a" target)
    (run! "pg_dump" "--format=custom" "--no-owner" "--no-privileges" "--file" target db-url)
    (prune-backups)
    (log-ok "Backup saved. Retained backups (~a max): ~a"
            backup-keep
            (string-join (backup-files-desc) ", "))))

(define (cmd-restore args)
  (wait-for-pg)
  (let* ((files (backup-files-desc))
         (chosen (match args
                   (() (if (null? files)
                           (die "No backups found in ~a." backup-dir)
                           (path-join backup-dir (car files))))
                   ((path) (if (has-file? path) path (path-join backup-dir path)))
                   (_ (die "Usage: dev-db-restore [backup-file]")))))
    (unless (has-file? chosen)
      (die "Backup file not found: ~a" chosen))
    (log-warn "Restoring ~a into ~a..." chosen db-url)
    (run! "pg_restore" "--clean" "--if-exists" "--no-owner" "--no-privileges" "-d" db-url chosen)
    (log-ok "Restore complete from ~a" chosen)))

(define (cmd-status)
  (if (cmd-ok? "pg_isready" "-d" db-url "-q")
      (begin
        (log-ok "Postgres reachable: ~a" db-url)
        (log-info "Migrations dir: ~a (~a files)" migrations-dir (length (sql-files)))
        (let ((backups (backup-files-desc)))
          (log-info "Backups (~a/~a): ~a"
                    (length backups)
                    backup-keep
                    (if (null? backups) "none" (string-join backups ", ")))))
      (log-warn "Postgres not running at ~a" db-url)))

(define (cmd-psql args)
  (wait-for-pg)
  (apply execlp "psql" "psql" db-url args))

(define (main args)
  (match args
    (("migrate") (cmd-migrate))
    (("reset") (cmd-reset))
    (("backup") (cmd-backup))
    (("restore" . rest) (cmd-restore rest))
    (("status") (cmd-status))
    (("psql" . rest) (cmd-psql rest))
    (_ (die "Usage: dev-db.scm <migrate|reset|backup|restore [file]|status|psql>"))))

(main (cdr (command-line)))
