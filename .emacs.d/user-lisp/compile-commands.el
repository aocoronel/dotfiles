;;; compile-commands.el --- compile-mode commands per major mode -*- lexical-binding: t; -*-

;;; Commentary:

;; Per-major-mode build commands.
;;
;; Example config:
;;
;;   (setq compile-commands-config
;;         '((odin-mode
;;            ((build odin build "%d")
;;             (check odin check "%d")))))
;;
;; Each recipe has the form:
;;
;;   (RECIPE_NAME ARG...)
;;
;; M-x compile-commands
;;   Choose and execute a configured command.
;;
;; M-x compile-commands-show
;;   Choose a command and show it in the compile minibuffer.
;;
;; With no configuration for the current mode, both commands fall
;; back to interactive `compile'.
;;
;; String arguments are expanded printf-style
;;
;; Placeholders:
;;   %d  directory name
;;   %D  directory fullpath
;;   %f  file name
;;   %F  file fullpath
;;   %e  file extension
;;   %E  file name without extension
;;   %r  project root directory name
;;   %R  project root fullpath
;;   %x  shorthand for "%D/%d"
;;
;; * project root is marked by .git or .fslck (fossil).

;;; Code:

(require 'compile)

(defgroup compile-commands nil
  "Per-major-mode compile command configuration"
  :group 'tools)

(defcustom compile-commands-config nil
  "Alist mapping major modes to command recipes"
  :type 'alist
  :group 'compile-commands)

(defun compile-commands--specs (mode)
  "Return command specs for the current buffer's major mode"
  (alist-get mode compile-commands-config))

(defun compile-commands--select-major-mode ()
  "Prompt for and return a configured major mode."
  (intern
   (completing-read
    "Major mode: "
    (mapcar (lambda (entry)
              (symbol-name (car entry)))
            compile-commands-config)
    nil t)))

(defun compile-commands--find-root ()
  "Find root with .git or .fslck"
  (locate-dominating-file
   default-directory
   (lambda (dir)
     (or (file-exists-p (expand-file-name ".git" dir))
         (file-exists-p (expand-file-name ".fslck" dir))))))

(defun compile-commands--table ()
  "Return the placeholder expansion table for the current buffer"
  (let* ((full (buffer-file-name))
         (dir-full (directory-file-name default-directory))
         (dir-name (file-name-nondirectory dir-full))
         (fname (if full
                    (file-name-nondirectory full)
                  (buffer-name)))
         (root-full (compile-commands--find-root))
         (root-full (when root-full
                      (directory-file-name root-full))))
    (list
     (cons ?d dir-name)
     (cons ?D dir-full)
     (cons ?f fname)
     (cons ?F (or full ""))
     (cons ?e (if full
                  (or (file-name-extension full) "")
                ""))
     (cons ?E (if full
                  (file-name-base full)
                fname))
     (cons ?r (if root-full
                  (file-name-nondirectory root-full)
                ""))
     (cons ?R (or root-full ""))
     (cons ?x (concat dir-full "/" dir-name)))))

(defun compile-commands--expand (arg &optional table)
  "Expand placeholders in string `arg'"
  (let ((table (or table (compile-commands--table))))
    (replace-regexp-in-string
     (rx "%" (group (any "dDfFeErRxR")))
     (lambda (match)
       (or (cdr (assq (aref match 1) table))
           match))
     arg
     t)))

(defun compile-commands--valid-recipe-p (recipe)
  "Return non-nil if `recipe' has a valid structure"
  (and
   (consp recipe)
   (or (symbolp (car recipe))
       (stringp (car recipe)))
   (condition-case nil
       (progn
         (length recipe)
         (let ((args (cdr recipe))
               (valid t))
           (while args
             (unless (or (symbolp (car args))
                         (stringp (car args)))
               (setq valid nil))
             (setq args (cdr args)))
           valid))
     (error nil))))

(defun compile-commands--build-command (recipe)
  "Build a shell command string from `recipe'"
  (unless (compile-commands--valid-recipe-p recipe)
    (user-error "Invalid compile-commands recipe: %S" recipe))

  (let ((table (compile-commands--table)))
    (mapconcat
     (lambda (arg)
       (cond
        ((symbolp arg)
         (symbol-name arg))
        ((stringp arg)
         (compile-commands--expand arg table))
        (t
         (user-error "Invalid command argument: %S" arg))))
     (cdr recipe)
     " ")))

(defun compile-commands--choose-and-expand (mode)
  "Prompt for a configured command and return its expanded string"
  (let ((specs (compile-commands--specs mode)))
    (when specs
      (let ((candidates nil))
        (dolist (recipe specs)
          (unless (compile-commands--valid-recipe-p recipe)
            (user-error "Invalid compile-commands recipe: %S"
                        recipe))
          (push (cons (if (symbolp (car recipe))
                          (symbol-name (car recipe))
                        (car recipe))
                      recipe)
                candidates))

        (setq candidates (nreverse candidates))

        (let* ((names (mapcar #'car candidates))
               (choice
                (completing-read
                 (format "Recipes (%s): " major-mode)
                 names
                 nil
                 t))
               (recipe (cdr (assoc choice candidates))))
          (unless recipe
            (user-error "Unknown compile-commands command: %s"
                        choice))
          (when (null (cdr recipe))
            (user-error "Empty compile-commands recipe: %s"
                        choice))
          (compile-commands--build-command recipe))))))

;;;###autoload
(defun compile-commands ()
  "Run a configured compile command via `compile'"
  (interactive)
  (let ((cmd (compile-commands--choose-and-expand major-mode)))
    (if cmd
        (compile cmd)
      (call-interactively #'compile))))

;;;###autoload
(defun compile-commands-any ()
  "Prompt for major mode and run a configured compile
command via `compile'"
  (interactive)
    (let* ((mode (compile-commands--select-major-mode))
          (cmd (compile-commands--choose-and-expand mode)))
    (if cmd
        (compile cmd)
      (call-interactively #'compile))))

;;;###autoload
(defun compile-commands-any-show ()
  "Prompt for major mode and inserts the recipe into
the `compile' minibuffer"
  (interactive)
    (let* ((mode (compile-commands--select-major-mode))
          (cmd (compile-commands--choose-and-expand mode)))
      (if cmd
          (progn
            (setq-local compile-command cmd)
            (call-interactively #'compile))
        (call-interactively #'compile))))

;;;###autoload
(defun compile-commands-show ()
  "Inserts the recipe into the `compile' minibuffer"
    (interactive)
    (let ((cmd (compile-commands--choose-and-expand major-mode)))
      (if cmd
          (progn
            (setq-local compile-command cmd)
            (call-interactively #'compile))
        (call-interactively #'compile))))

(provide 'compile-commands)
;;; compile-commands.el ends here
