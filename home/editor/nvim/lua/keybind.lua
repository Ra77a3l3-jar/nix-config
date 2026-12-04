local map = vim.keymap.set

local function wrap_left()
  return vim.fn.col('.') == 1 and 'k$l' or 'h'
end

local function wrap_right()
  return vim.fn.col('.') >= vim.fn.col('$') - 1 and 'j0' or 'l'
end

local function insert_left()
  return vim.fn.col('.') == 1 and '<Up><End>' or '<Left>'
end

local function insert_right()
  return vim.fn.col('.') >= vim.fn.col('$') and '<Down><Home>' or '<Right>'
end

local expr = { noremap = true, silent = true, expr = true }
local wrap = {
  h = wrap_left,
  l = wrap_right,
  ['<Left>'] = wrap_left,
  ['<Right>'] = wrap_right,
}
for _, mode in ipairs({ 'n', 'v' }) do
  for lhs, rhs in pairs(wrap) do
    map(mode, lhs, rhs, expr)
  end
end
map('i', '<Left>', insert_left, expr)
map('i', '<Right>', insert_right, expr)

local simple = {
  { { 'n', 'v' }, 'gg', 'gg', 'Top of file' },
  { { 'n', 'v' }, 'ge', 'G', 'Bottom of file' },
  { { 'n', 'v' }, 'gh', '0', 'Start of line' },
  { { 'n', 'v' }, 'gl', '$', 'End of line' },
  { 'n', '<Tab>', '>>', 'Indent line' },
  { 'n', '<S-Tab>', '<<', 'Deindent line' },
  { 'v', '<Tab>', '>gv', 'Indent selection' },
  { 'v', '<S-Tab>', '<gv', 'Deindent selection' },
  { 'n', 'x', 'V', 'Select the line' },
  { 'x', '<leader>y', '"+y', 'Yank selection' },
  { 'n', '<leader>wv', '<C-w>v', 'Split window vertical' },
  { 'n', '<leader>ws', '<C-w>s', 'Split window horizontal' },
  { 'n', '<leader>wh', '<C-w>h', 'Window left' },
  { 'n', '<leader>wj', '<C-w>j', 'Window down' },
  { 'n', '<leader>wk', '<C-w>k', 'Window up' },
  { 'n', '<leader>wl', '<C-w>l', 'Window right' },
  { 'n', '<leader>wc', '<C-w>c', 'Close window' },
  { 'n', '<leader>wo', '<C-w>o', 'Close all other windows' },
  { 'n', '<leader>bn', '<Cmd>bnext<CR>', 'Next buffer' },
  { 'n', '<leader>bp', '<Cmd>bprevious<CR>', 'Previous buffer' },
  { 'n', '<leader>bd', '<Cmd>bdelete<CR>', 'Close buffer' },
  { 'n', '<leader>bD', '<Cmd>bdelete!<CR>', 'Close buffer (force)' },
  { 'n', '<leader>ba', '<Cmd>%bdelete<CR>', 'Close all buffers' },
  { 'n', '<leader>bA', '<Cmd>%bdelete!<CR>', 'Close all buffers (force)' },
}

-- noremap keeps gg from looping
for _, row in ipairs(simple) do
  map(row[1], row[2], row[3], { noremap = true, silent = true, desc = row[4] })
end

map('n', '<leader>c', 'gcc', { remap = true, desc = 'Toggle comment line' })
map('x', '<leader>c', 'gc', { remap = true, desc = 'Toggle comment' })

map('n', '<leader>e', function()
  require('mini.files').open(vim.api.nvim_buf_get_name(0))
end, { desc = 'File tree' })

local telescope = require('telescope.builtin')
map('n', '<leader>f', telescope.find_files, { desc = 'Find files' })
map('n', '<leader>g', telescope.live_grep, { desc = 'Live grep' })
map('n', '<leader>B', telescope.buffers, { desc = 'Buffers' })
map('n', '<leader>d', telescope.diagnostics, { desc = 'Diagnostics' })
map('n', '<localleader>?', telescope.help_tags, { desc = 'Help tags' })

local kept = vim.split('function method constructor struct class interface namespace module enum constant', ' ')

local function is_kept(item)
  local kind = type(item.kind) == 'string' and item.kind or vim.lsp.protocol.SymbolKind[item.kind]
  return kind ~= nil and vim.tbl_contains(kept, kind:lower())
end

local function file_symbols()
  local bufnr, items = vim.api.nvim_get_current_buf(), {}
  for _, client in ipairs(vim.lsp.get_clients({ bufnr = bufnr, method = 'textDocument/documentSymbol' })) do
    local doc = { textDocument = vim.lsp.util.make_text_document_params(bufnr) }
    local res = client:request_sync('textDocument/documentSymbol', doc, 2000, bufnr)
    local symbols = vim.lsp.util.symbols_to_items(res and res.result or {}, bufnr, client.offset_encoding)
    vim.list_extend(items, symbols or {})
  end

  items = vim.tbl_filter(is_kept, items)
  if #items == 0 then
    vim.notify('No symbols found', vim.log.levels.INFO)
    return
  end

  -- file order, the flat score keeps it while filtering
  table.sort(items, function(a, b)
    return a.lnum == b.lnum and (a.col or 0) < (b.col or 0) or a.lnum < b.lnum
  end)

  require('telescope.pickers')
    .new({ sorting_strategy = 'ascending' }, {
      prompt_title = 'Symbols',
      finder = require('telescope.finders').new_table({
        results = items,
        entry_maker = require('telescope.make_entry').gen_from_lsp_symbols({}),
      }),
      sorter = require('telescope.sorters').new({
        scoring_function = function(_, prompt, line)
          if prompt == '' then
            return 1
          end
          return line:lower():find(prompt:lower(), 1, true) and 1 or -1
        end,
      }),
      previewer = require('telescope.config').values.qflist_previewer({}),
    })
    :find()
end
map('n', '<leader>s', file_symbols, { desc = 'File symbols' })

map('n', 'gd', vim.lsp.buf.definition, { desc = 'Goto definition' })
map('n', '<localleader>i', vim.lsp.buf.implementation, { desc = 'Implementation' })
map('n', '<localleader>r', vim.lsp.buf.references, { desc = 'References' })
map('n', '<localleader>t', vim.lsp.buf.type_definition, { desc = 'Type definition' })
map('n', '<localleader>n', vim.lsp.buf.rename, { desc = 'Rename symbol' })
map({ 'n', 'x' }, '<localleader>a', vim.lsp.buf.code_action, { desc = 'Code action' })
map('n', '<localleader>x', vim.lsp.codelens.run, { desc = 'Run codelens' })
map({ 'n', 'i' }, '<C-S>', vim.lsp.buf.signature_help, { desc = 'Signature help' })

-- nvim defaults that only add noise to the clue menu
local dropped = { 'gri', 'grr', 'grt', 'grn', 'gra', 'grx', 'gO', 'gx', 'g%' }
vim.api.nvim_create_autocmd('VimEnter', {
  once = true,
  callback = function()
    for _, mode in ipairs({ 'n', 'x' }) do
      for _, lhs in ipairs(dropped) do
        pcall(vim.keymap.del, mode, lhs)
      end
    end
  end,
})
