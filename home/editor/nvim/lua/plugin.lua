vim.pack.add({
  { src = 'https://github.com/ellisonleao/gruvbox.nvim' },
  { src = 'https://github.com/nvim-mini/mini.nvim' },
  { src = 'https://github.com/nvim-lua/plenary.nvim' },
  { src = 'https://github.com/nvim-telescope/telescope.nvim' },
  { src = 'https://github.com/nvim-treesitter/nvim-treesitter' },
  { src = 'https://github.com/kdheepak/monochrome.nvim' },
})

require('gruvbox').setup({
  contrast = 'hard',
  transparent_mode = true,
  italic = { folds = false },
})
vim.cmd.colorscheme('gruvbox')

require('mini.pairs').setup()
require('mini.cmdline').setup()
require('mini.completion').setup({ lsp_completion = { auto_setup = true } })
require('mini.diff').setup({
  view = { style = 'sign' },
  mappings = { apply = '<LocalLeader>h', reset = '<LocalLeader>H', textobject = '<LocalLeader>h' },
})
require('mini.files').setup({ windows = { width_focus = 30 } })
require('mini.git').setup()
require('mini.tabline').setup({ show_icons = false })

vim.api.nvim_create_autocmd('User', {
  pattern = 'MiniGitUpdated',
  callback = function(args)
    local buf = (type(args.data) == 'table' and args.data.buf) or vim.api.nvim_get_current_buf()
    local summary = vim.b[buf].minigit_summary
    if summary ~= nil then
      vim.b[buf].minigit_summary_string = summary.head_name or ''
    end
  end,
})

local tree_keys = {
  ['<Esc>'] = '<Cmd>lua require("mini.files").close()<CR>',
  ['<Left>'] = 'h',
  ['<Right>'] = 'L',
  ['<CR>'] = 'L',
  ['<Up>'] = 'k',
  ['<Down>'] = 'j',
}
vim.api.nvim_create_autocmd('FileType', {
  pattern = 'minifiles',
  callback = function(args)
    for lhs, rhs in pairs(tree_keys) do
      -- remap: vim.keymap.set is non-recursive by default
      vim.keymap.set('n', lhs, rhs, { buffer = args.buf, remap = true })
    end
  end,
})

local function update_tabline()
  vim.o.showtabline = #vim.fn.getbufinfo({ buflisted = 1 }) > 1 and 2 or 0
end
vim.api.nvim_create_autocmd({ 'VimEnter', 'BufAdd', 'BufDelete', 'BufEnter' }, { callback = update_tabline })

local sl = require('mini.statusline')

local function file_name()
  local name = vim.fn.expand('%:t')
  return (name == '' and '[No Name]' or name) .. (vim.bo.modified and '[+]' or '')
end

sl.setup({
  use_icons = false,
  content = {
    active = function()
      local mode, mode_hl = sl.section_mode({ trunc_width = 120 })
      local enc = vim.bo.fileencoding ~= '' and vim.bo.fileencoding or vim.o.encoding
      return sl.combine_groups({
        { hl = mode_hl, strings = { mode } },
        { hl = 'MiniStatuslineGitBranch', strings = { vim.trim(sl.section_git({ trunc_width = 75, icon = '' })) } },
        { hl = 'MiniStatuslineFilename', strings = { file_name() } },
        '%<',
        '%=',
        { hl = 'MiniStatuslineLang', strings = { vim.bo.filetype } },
        { hl = 'MiniStatuslineFileinfo', strings = { enc .. '[' .. vim.bo.fileformat .. ']' } },
        { hl = 'MiniStatuslineLocation', strings = { '%l|%v' } },
      })
    end,
  },
})

require('mini.clue').setup({
  triggers = {
    { mode = { 'n', 'x' }, keys = '<Leader>' },
    { mode = { 'n', 'v' }, keys = 'g' },
  },
  clues = {
    { mode = 'n', keys = '<Leader>b', desc = '+Buffers' },
    { mode = 'n', keys = '<Leader>w', desc = '+Windows' },
  },
  window = { config = { anchor = 'SE', border = 'single' }, delay = 300 },
})
-- setup runs after the first buffer, so enable its keys
vim.api.nvim_create_autocmd('VimEnter', { callback = require('mini.clue').enable_all_triggers })

local close = require('telescope.actions').close
require('telescope').setup({
  defaults = {
    mappings = {
      i = { ['<Esc>'] = close },
      n = { ['<Esc>'] = close },
    },
  },
})

vim.lsp.config('clangd', {
  cmd = { 'clangd' },
  filetypes = { 'c', 'cpp' },
  root_markers = { 'compile_commands.json', 'compile_flags.txt', '.clangd', '.git' },
})
vim.lsp.config('zls', {
  cmd = { 'zls' },
  filetypes = { 'zig' },
  root_markers = { 'build.zig', 'build.zig.zon', '.git' },
})
vim.lsp.config('hls', {
  cmd = { 'haskell-language-server-wrapper', '--lsp' },
  filetypes = { 'haskell' },
  root_markers = { 'hie.yaml', 'stack.yaml', 'cabal.project', 'package.yaml', '.git' },
})
vim.lsp.config('pyright', {
  cmd = { 'pyright-langserver', '--stdio' },
  filetypes = { 'python' },
  root_markers = { 'pyrightconfig.json', 'pyproject.toml', 'pixi.toml', 'requirements.txt', '.git' },
})
vim.lsp.enable({ 'clangd', 'zls', 'hls', 'pyright' })

require('nvim-treesitter').setup({ install_dir = vim.fn.stdpath('data') .. '/site' })
require('nvim-treesitter').install({ 'c', 'bash', 'zig', 'rust', 'asm', 'haskell', 'nix', 'python' }):wait(600000)
vim.treesitter.language.register('bash', 'sh')
vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'c', 'sh', 'bash', 'zig', 'rust', 'asm', 'haskell', 'nix', 'python' },
  callback = function(args)
    pcall(vim.treesitter.start, args.buf)
  end,
})
