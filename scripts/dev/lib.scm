(define-module (lib)
  #:use-module (ice-9 format)
  #:use-module (ice-9 popen)
  #:use-module (ice-9 rdelim)
  #:export (repo-root
            env-or
            log-info
            log-ok
            log-warn
            log-err
            die
            ensure-dir
            with-cwd
            cmd-ok?
            run!
            capture-line
            path-join
            has-file?
            has-dir?))

(define (capture-line cmd)
  (let* ((port (open-input-pipe cmd))
         (line (read-line port)))
    (close-pipe port)
    (if (eof-object? line) #f line)))

(define (repo-root)
  (or (getenv "DEVENV_ROOT")
      (capture-line "git rev-parse --show-toplevel")
      (getcwd)))

(define (env-or key default)
  (let ((v (getenv key)))
    (if (and v (not (string-null? v))) v default)))

(define (log-info fmt . args)
  (apply format (current-output-port) (string-append "\x1b[36m[felarx]\x1b[0m " fmt "\n") args)
  (force-output))

(define (log-ok fmt . args)
  (apply format (current-output-port) (string-append "\x1b[32m[ok]\x1b[0m     " fmt "\n") args)
  (force-output))

(define (log-warn fmt . args)
  (apply format (current-output-port) (string-append "\x1b[33m[warn]\x1b[0m   " fmt "\n") args)
  (force-output))

(define (log-err fmt . args)
  (apply format (current-error-port) (string-append "\x1b[31m[err]\x1b[0m    " fmt "\n") args)
  (force-output (current-error-port)))

(define (die fmt . args)
  (apply log-err fmt args)
  (exit 1))

(define (path-join . parts)
  (string-join parts "/"))

(define (has-file? path)
  (and (file-exists? path) (not (file-is-directory? path))))

(define (has-dir? path)
  (and (file-exists? path) (file-is-directory? path)))

(define (cmd-ok? prog . args)
  (let* ((status (apply system* prog args))
         (code (status:exit-val status)))
    (and code (zero? code))))

(define (run! prog . args)
  (unless (apply cmd-ok? prog args)
    (die "Command failed: ~a ~a" prog (string-join args " "))))

(define (ensure-dir path)
  (unless (has-dir? path)
    (run! "mkdir" "-p" path)))

(define (with-cwd dir thunk)
  (let ((prev (getcwd)))
    (dynamic-wind
      (lambda () (chdir dir))
      thunk
      (lambda () (chdir prev)))))
