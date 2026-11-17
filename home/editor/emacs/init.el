;;; init.el --- Emacs config -*- lexical-binding: t; -*-

(setq inhibit-startup-screen t
      initial-scratch-message nil
      auto-save-default nil)

(which-key-mode 1)
(column-number-mode t)
(menu-bar-mode -1)
(tool-bar-mode -1)
(scroll-bar-mode -1)
(fringe-mode 0)

(setq-default indent-tabs-mode nil) ; spaces only
(setq-default cursor-type 'box)

;;; Cursor block

(when (and (not noninteractive) (not window-system)
           (string-prefix-p "xterm" (or (getenv "TERM") "")))
  (send-string-to-terminal "\e[2 q"))

(load-theme 'dark-krystal t)

(put 'narrow-to-region 'disabled nil)

;;; Tree-sitter

(setq major-mode-remap-alist
      '((c-mode . c-ts-mode)
        (c++-mode . c++-ts-mode)
        (c-or-c++-mode . c-or-c++-ts-mode)
        (python-mode . python-ts-mode)
        (java-mode . java-ts-mode)
        (js-json-mode . json-ts-mode)))

(dolist (entry '(("\\.rs\\'" . rust-ts-mode)
                 ("\\.go\\'" . go-ts-mode)
                 ("\\.ya?ml\\'" . yaml-ts-mode)
                 ("\\.toml\\'" . toml-ts-mode)
                 ("\\.md\\'" . markdown-ts-mode)
                 ("\\.markdown\\'" . markdown-ts-mode)
                 ("\\.nix\\'" . nix-ts-mode)))
  (add-to-list 'auto-mode-alist entry))

(setq sh-basic-offset 2
      sh-indentation 2
      nix-ts-mode-indent-offset 2)

(setq c-ts-indent-offset 4)
