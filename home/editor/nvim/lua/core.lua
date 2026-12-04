vim.opt.termguicolors = true
vim.opt.background = 'dark'
vim.opt.expandtab = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.virtualedit = 'onemore' -- cursor after curr char
vim.opt.timeoutlen = 300
vim.opt.number = true
vim.opt.relativenumber = true
vim.opt.signcolumn = 'yes'
vim.opt.statuscolumn = '%s%=%{v:relnum == 0 ? v:lnum : v:relnum} '
vim.opt.wildoptions = 'pum'
vim.opt.pumborder = 'single'
vim.opt.pumblend = 0
vim.opt.pumheight = 12

vim.api.nvim_create_autocmd('FileType', {
  pattern = { 'sh', 'bash', 'nix' },
  callback = function()
    vim.opt_local.tabstop = 2
    vim.opt_local.shiftwidth = 2
    vim.opt_local.softtabstop = 2
  end,
})

local ui = {
  StatusLine = {},
  StatusLineNC = {},
  MiniStatuslineFilename = { fg = '#ebdbb2' },
  MiniStatuslineGitBranch = { fg = '#a89984', bg = '#3c3836' },
  MiniStatuslineLang = { fg = '#83a598', bg = '#3c3836' },
  MiniStatuslineFileinfo = { fg = '#a89984', bg = '#32302f' },
  MiniStatuslineLocation = { fg = '#d5c4a1', bg = '#504945' },
  Pmenu = { fg = '#ebdbb2' },
  PmenuSel = { fg = '#b8bb26', bold = true },
  PmenuMatch = { fg = '#fabd2f' },
  PmenuMatchSel = { fg = '#fabd2f', bold = true },
  PmenuBorder = { fg = '#ebdbb2' },
  PmenuSbar = {},
  PmenuThumb = {},
  PmenuKind = { fg = '#928374' },
  PmenuExtra = { fg = '#928374' },
  WildMenu = { fg = '#b8bb26', bold = true },
  TabLine = { fg = '#d5c4a1' },
  TabLineFill = { fg = '#d5c4a1' },
  TabLineSel = { fg = '#ebdbb2', bold = true },
  MiniTablineCurrent = { fg = '#ebdbb2', bold = true },
  MiniTablineVisible = { fg = '#d5c4a1' },
  MiniTablineHidden = { fg = '#928374' },
  MiniTablineModifiedCurrent = { fg = '#fabd2f', bold = true },
  MiniTablineModifiedVisible = { fg = '#fabd2f' },
  MiniTablineModifiedHidden = { fg = '#fabd2f' },
  MiniTablineTabpagesection = { fg = '#b8bb26' },
  MiniTablineTrunc = { fg = '#928374' },
  MiniFilesNormal = { fg = '#ebdbb2' },
  MiniFilesCursorLine = { bg = '#32302f' },
  MiniFilesDirectory = { fg = '#83a598' },
  MiniFilesFile = { fg = '#ebdbb2' },
  MiniFilesBorderModified = { fg = '#fabd2f' },
}

local function paint()
  for name, value in pairs(ui) do
    vim.api.nvim_set_hl(0, name, value)
  end
end

paint()
vim.api.nvim_create_autocmd('ColorScheme', { callback = paint })
