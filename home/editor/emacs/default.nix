{ pkgs-unstable, ... }:

let
  emacs = pkgs-unstable.emacs-pgtk;
  epkgs = pkgs-unstable.emacsPackagesFor emacs;
in
{
  home.packages = [
    (epkgs.withPackages (p: with p; [
      nix-ts-mode
      vterm
      zig-ts-mode
      (dark-krystal-theme.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace dark-krystal-theme.el --replace-fail ':background nil' ""
        '';
      }))

      (treesit-grammars.with-grammars (grammars: [
        grammars.tree-sitter-c
        grammars.tree-sitter-cpp
        grammars.tree-sitter-go
        grammars.tree-sitter-java
        grammars.tree-sitter-json
        grammars.tree-sitter-markdown
        grammars.tree-sitter-markdown-inline
        grammars.tree-sitter-nix
        grammars.tree-sitter-python
        grammars.tree-sitter-rust
        grammars.tree-sitter-toml
        grammars.tree-sitter-yaml
        grammars.tree-sitter-zig
      ]))
    ]))
  ];

  home.file.".emacs.d/init.el".source = ./init.el;
}
