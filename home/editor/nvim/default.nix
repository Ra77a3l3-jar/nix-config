{ pkgs-unstable, ... }:

{
  programs.neovim = {
    enable = true;
    package = pkgs-unstable.neovim-unwrapped;

    plugins = [
      (pkgs-unstable.vimPlugins.nvim-treesitter.withPlugins (
        p: with p; [
          asm
          bash
          c
          haskell
          lua
          markdown
          markdown_inline
          nix
          python
          query
          rust
          vim
          vimdoc
          zig
        ]
      ))
    ];
  };

  xdg.configFile."nvim/init.lua".source = ./init.lua;
  xdg.configFile."nvim/lua".source = ./lua;
}
