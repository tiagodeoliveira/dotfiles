-- vim-plug setup
local Plug = vim.fn['plug#']
vim.call('plug#begin', '~/.config/nvim/plugged')
Plug 'nvim-tree/nvim-web-devicons'
Plug 'nvim-tree/nvim-tree.lua'
Plug 'nvim-lualine/lualine.nvim'
Plug 'junegunn/fzf'
Plug('junegunn/fzf', {dir = '~/.fzf', ['do'] = './install --all'})
Plug 'junegunn/fzf.vim'
Plug 'scrooloose/nerdcommenter'
Plug 'neomake/neomake'
Plug 'airblade/vim-gitgutter'
Plug 'folke/tokyonight.nvim'
Plug '3rd/image.nvim'
Plug 'nvim-lua/plenary.nvim'
Plug 'RRethy/vim-illuminate'
Plug 'fei6409/log-highlight.nvim'
Plug 'neovim/nvim-lspconfig'
Plug('neoclide/coc.nvim', {branch='release'})
Plug 'drewipson/glowing-vim-markdown-preview'
Plug 'MeanderingProgrammer/render-markdown.nvim'
-- DAP (debugging)
Plug 'mfussenegger/nvim-dap'
Plug 'rcarriga/nvim-dap-ui'
Plug 'nvim-neotest/nvim-nio'          -- required by nvim-dap-ui
Plug 'mfussenegger/nvim-dap-python'   -- python adapter glue
Plug 'theHamsta/nvim-dap-virtual-text'-- show variable values inline
vim.call('plug#end')

-- coc.nvim runs on Node. Odd "Current" releases (e.g. 25) break coc-pyright with a
-- Web Storage localStorage error, so pin coc to Node 22 LTS explicitly -- a guard
-- that holds even if the global `node` later drifts to a non-LTS release. Resolve
-- via mise so it works regardless of home dir, mise data location, or patch version.
-- Must be set before coc starts its language servers.
local node22 = vim.trim(vim.fn.system({ 'mise', 'where', 'node@22' }))
if vim.v.shell_error == 0 and node22 ~= '' then
  vim.g.coc_node_path = node22 .. '/bin/node'
end

if vim.fn.has('nvim') == 1 then
  vim.api.nvim_create_autocmd('VimEnter', {
    pattern = '*',
    command = 'set wildmode=full'
  })
end

vim.cmd('syntax enable')
vim.cmd('filetype plugin indent on')

vim.o.autoread = true
vim.o.updatetime = 300
vim.o.scrolloff = 3
vim.o.encoding = 'utf-8'
vim.o.fileencoding = 'utf-8'
vim.o.showcmd = true
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.expandtab = true
vim.o.backspace = 'indent,eol,start'
vim.o.autoindent = true
vim.o.number = true
vim.o.ignorecase = true
vim.o.smartcase = true
vim.o.incsearch = true
vim.o.hlsearch = true
vim.o.showmatch = true
vim.o.list = true
vim.o.backup = false
vim.o.writebackup = false
vim.o.swapfile = false

vim.opt.clipboard:append('unnamedplus')

-- Over ssh there is no system clipboard: send yanks to the local terminal via OSC 52.
-- A pane on a remote Rex host starts from the Rex server, not from sshd, so it has no SSH_TTY;
-- every Rex pane on Linux counts as remote.
-- Pasting stays on the terminal (Cmd+V), since reads would need a terminal prompt.
if vim.env.SSH_TTY or (vim.env.REX_BLOCK and vim.fn.has('mac') == 0) then
  local osc52 = require('vim.ui.clipboard.osc52')
  local function paste()
    return { vim.fn.split(vim.fn.getreg(''), '\n'), vim.fn.getregtype('') }
  end
  vim.g.clipboard = {
    name = 'OSC 52',
    copy = { ['+'] = osc52.copy('+'), ['*'] = osc52.copy('*') },
    paste = { ['+'] = paste, ['*'] = paste },
  }
end
-- tmux sends End/Home as ESC[4~ / ESC[1~. When nvim's TERM is xterm-like (a pane
-- that inherited TERM=xterm-ghostty, or nvim launched from Claude Code) it reads
-- those as <Select>/<Find> and inserts them as text; treat them as End/Home.
vim.keymap.set({ 'n', 'i', 'v', 'c' }, '<Select>', '<End>')
vim.keymap.set({ 'n', 'i', 'v', 'c' }, '<Find>', '<Home>')
vim.opt.termguicolors = true
vim.opt.signcolumn = "yes"

vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1
vim.g.mapleader = ','

-- buffer navigation 
-- -- next and previous
vim.keymap.set('', '<leader>b', vim.cmd.bnext)
vim.keymap.set('', '<leader>bb', vim.cmd.bprev)
-- -- leader 1,2,3...
vim.keymap.set('n', '<leader>1', ':b1<CR>')
vim.keymap.set('n', '<leader>2', ':b2<CR>')
vim.keymap.set('n', '<leader>3', ':b3<CR>')
vim.keymap.set('n', '<leader>4', ':b4<CR>')
vim.keymap.set('n', '<leader>5', ':b5<CR>')
vim.keymap.set('n', '<leader>6', ':b6<CR>')
vim.keymap.set('n', '<leader>7', ':b7<CR>')
vim.keymap.set('n', '<leader>8', ':b8<CR>')
vim.keymap.set('n', '<leader>9', ':b9<CR>')
-- -- close buffer
vim.keymap.set('', '<leader>q', ':bd<CR>')

-- FZF shortcuts
vim.keymap.set('n', '<leader>f', ':Files<CR>')
vim.keymap.set('n', '<leader>g', ':GFiles<CR>')
vim.keymap.set('n', '<leader>r', ':Rg<CR>')
vim.keymap.set('n', '<leader>l', ':BLines<CR>')
vim.keymap.set('n', '<leader>h', ':History<CR>')
vim.keymap.set('n', '<leader>a', ':Files -a<CR>')  -- Show all files including hidden

vim.keymap.set('n', '<leader>-', ':NvimTreeResize -10<CR>')
vim.keymap.set('n', '<leader>+', ':NvimTreeResize +10<CR>')

vim.keymap.set('n', '<F1>', '<nop>', { noremap = true})
vim.keymap.set('i', '<F1>', '<nop>', { noremap = true})

vim.keymap.set('v', '>', '>gv')
vim.keymap.set('v', '<', '<gv')

-- Option+Arrow word jumping (insert and normal mode)
vim.keymap.set({'i', 'n'}, '<M-Left>', '<C-Left>', { noremap = true })
vim.keymap.set({'i', 'n'}, '<M-Right>', '<C-Right>', { noremap = true })

-- Copy the current file's absolute path to the system clipboard (+ register,
-- aliased to unnamed via 'clipboard=unnamedplus' above).
vim.keymap.set('n', '<leader>cp', function()
  local path = vim.fn.expand('%:p')
  vim.fn.setreg('+', path)
  print('Copied: ' .. path)
end, { desc = 'Copy absolute file path' })

vim.keymap.set('i', '<CR>', function()
  if vim.fn['coc#pum#visible']() == 1 then
    return vim.fn['coc#pum#confirm']()
  else
    return vim.api.nvim_replace_termcodes('<CR>', true, false, true)
  end
end, { expr = true, noremap = true })

-- FZF configuration to show hidden files by default
vim.cmd([[
  let $FZF_DEFAULT_COMMAND = 'find . -type f -not -path "*/\.git/*"'
]])

-- fzf.vim's bundled preview.sh calls `bat --style="${BAT_STYLE:-numbers}"`,
-- which drops bat's own default header -- add it back so :Rg previews show
-- which file the selected line is in.
vim.env.BAT_STYLE = 'numbers,header-filename'

-- :Rg hardcodes --preview-window '+{2}/2' (scroll-to-center, 0 fixed header
-- lines), which doesn't know about the 1-line file header BAT_STYLE now
-- adds -- it scrolls the header off-screen for any match not near the top
-- of a file. ~1 pins that line; +1 compensates the center-scroll math for
-- it. This is fzf's own documented pattern (see `man fzf`, --preview-window
-- section) for pairing a fixed bat header with scroll-to-center. Redefined
-- here (not patched in the plugin) so `:PlugUpdate` doesn't wipe it out.
vim.cmd([[
  command! -bang -nargs=* Rg
    \ call fzf#vim#grep(
    \   "rg --column --line-number --no-heading --color=always --smart-case -- ".fzf#shellescape(<q-args>),
    \   fzf#vim#with_preview({'options': ['--preview-window', '~1,+{2}+1/2']}),
    \   <bang>0)
]])

-- Autocommands
vim.api.nvim_create_autocmd('InsertEnter', {
  pattern = '*',
  command = 'set number'
})

vim.api.nvim_create_autocmd('StdinReadPre', {
  pattern = '*',
  command = 'let s:std_in=1'
})

require("nvim-tree").setup({
  view = {
    width = 30,
  },
  filters = {
    dotfiles = false,  -- Show dotfiles (hidden files)
    custom = {},       -- Don't filter any files
  },
  git = {
    ignore = false,    -- Show files in .gitignore
  },
  renderer = {
    root_folder_label = ":t:s?$?/?",
    highlight_git = "icon",
    highlight_opened_files = "name",
  },
  update_focused_file = {
    enable = true,  -- reveal + expand to the current buffer on every jump (fzf, gd, buffer switch, ...)
  },
})

vim.keymap.set('n', '<leader>e', ':NvimTreeFindFile<CR>')

vim.api.nvim_create_autocmd({ "BufEnter", "CursorHold", "CursorHoldI", "FocusGained" }, {
  command = "if mode() != 'c' | checktime | endif",
  pattern = { "*" },
})

require("tokyonight").setup({
  transparent = true
})

-- Set colorscheme after plugins load
vim.cmd('colorscheme tokyonight')

vim.o.title = true
-- getcwd(): project path; fnamemodify(..., ':t') = last path component (project dir)
vim.o.titlestring = "nvim - %{fnamemodify(getcwd(), ':t')} · %t"

-- Image.nvim configuration
require("image").setup({
  backend = "kitty",  -- or "ueberzug" 
  integrations = {
    markdown = {
      enabled = true,
      clear_in_insert_mode = false,
      download_remote_images = true,
      only_render_image_at_cursor = false,
      filetypes = { "markdown", "vimwiki" },
    },
    neorg = {
      enabled = true,
      clear_in_insert_mode = false,
      download_remote_images = true,
      only_render_image_at_cursor = false,
      filetypes = { "norg" },
    },
  },
  max_width = nil,
  max_height = nil,
  max_width_window_percentage = nil,
  max_height_window_percentage = 50,
  window_overlap_clear_enabled = false,
  window_overlap_clear_ft_ignore = { "cmp_menu", "cmp_docs", "" },
  editor_only_render_when_focused = false,
  tmux_show_only_in_active_window = false,
  hijack_file_patterns = { "*.png", "*.jpg", "*.jpeg", "*.gif", "*.webp" },
})

require('lualine').setup({
  tabline = {
    lualine_a = {'buffers'},
    lualine_z = {'tabs'}
  },
  sections = {
    -- path = 1: relative to cwd, so the statusline disambiguates same-named
    -- files (e.g. multiple index.html) instead of showing the bare filename.
    lualine_c = {{ 'filename', path = 1 }},
  }
})

-- ============================================================================
-- DAP: line-by-line debugging (python via debugpy)
-- ============================================================================
local dap = require('dap')
local dapui = require('dapui')

-- Point dap-python at the active python3 on PATH (mise-managed). It must have
-- debugpy + your project deps installed; setup.sh provisions the global one.
local python3 = vim.fn.exepath('python3')
require('dap-python').setup(python3 ~= '' and python3 or 'python3')

-- C / C++ via lldb-dap (ships with Xcode). Resolve through xcrun so there is no
-- hardcoded Xcode path. Reuses the same DAP keymaps and UI as the Python setup.
local lldb_dap = vim.fn.executable('xcrun') == 1 and vim.trim(vim.fn.system({ 'xcrun', '-f', 'lldb-dap' })) or ''
if vim.v.shell_error == 0 and lldb_dap ~= '' then
  dap.adapters.lldb = { type = 'executable', command = lldb_dap, name = 'lldb' }
  dap.configurations.c = {
    {
      name = 'Launch (lldb)',
      type = 'lldb',
      request = 'launch',
      program = function()
        return vim.fn.input('Executable: ', vim.fn.getcwd() .. '/', 'file')
      end,
      args = function()
        return vim.split(vim.fn.input('Args: '), ' ', { trimempty = true })
      end,
      cwd = '${workspaceFolder}',
      stopOnEntry = false,
    },
  }
  dap.configurations.cpp = dap.configurations.c
end

dapui.setup()
require('nvim-dap-virtual-text').setup()

-- Auto open/close the UI panes when a session starts/ends
dap.listeners.before.attach.dapui_config       = function() dapui.open() end
dap.listeners.before.launch.dapui_config        = function() dapui.open() end
dap.listeners.before.event_terminated.dapui_config = function() dapui.close() end
dap.listeners.before.event_exited.dapui_config     = function() dapui.close() end

-- Breakpoint sign in the gutter
vim.fn.sign_define('DapBreakpoint', { text = '●', texthl = 'DiagnosticError', linehl = '', numhl = '' })

-- Keymaps: F-keys for stepping, <leader>d* for the rest
vim.keymap.set('n', '<F5>',  dap.continue,          { desc = 'DAP continue/start' })
vim.keymap.set('n', '<F10>', dap.step_over,         { desc = 'DAP step over' })
vim.keymap.set('n', '<F11>', dap.step_into,         { desc = 'DAP step into' })
vim.keymap.set('n', '<F12>', dap.step_out,          { desc = 'DAP step out' })
vim.keymap.set('n', '<leader>db', dap.toggle_breakpoint, { desc = 'DAP toggle breakpoint' })
vim.keymap.set('n', '<leader>dB', function()
  dap.set_breakpoint(vim.fn.input('Breakpoint condition: '))
end, { desc = 'DAP conditional breakpoint' })
vim.keymap.set('n', '<leader>dr', dap.repl.open,    { desc = 'DAP open REPL' })
vim.keymap.set('n', '<leader>du', dapui.toggle,     { desc = 'DAP toggle UI' })
vim.keymap.set('n', '<leader>dt', dap.terminate,    { desc = 'DAP terminate' })
-- Eval: word under cursor (normal) or visual selection -> floating value.
-- Press the same key again to jump INTO the float and expand nested values.
vim.keymap.set({ 'n', 'v' }, '<leader>de', function() dapui.eval() end, { desc = 'DAP eval expression' })

-- tmux-style window zoom: ,z fills the screen with the current window (via a temp
-- tab) and ,z again restores the exact prior layout. Works on any window,
-- including the DAP UI panes.
vim.keymap.set('n', '<leader>z', function()
  if vim.fn.winnr('$') > 1 then
    vim.cmd('tab split')        -- zoom in
  elseif vim.fn.tabpagenr('$') > 1 then
    vim.cmd('tabclose')         -- zoom out
  end
end, { desc = 'Zoom window (tmux-style)' })

-- ============================================================================
-- KEYMAP CHEAT-SHEET  (leader = ",")  -- keep in sync when you add mappings
-- ============================================================================
--
-- BUFFERS
--   ,b            next buffer            ,bb           previous buffer
--   ,1 .. ,9      jump to buffer 1..9    ,q            close buffer
--
-- FILES / SEARCH (fzf)
--   ,f            Files                  ,g            Git files
--   ,r            Rg (grep in project)   ,l            BLines (lines in buffer)
--   ,h            History                ,a            Files incl. hidden
--   ,cp           copy absolute file path to clipboard
--
-- NVIM-TREE
--   ,-            shrink tree (-10)      ,+            widen tree (+10)
--   ,e            reveal current file in tree (auto-syncs on jump too)
--
-- EDITING
--   > / <  (visual) reindent, keep selection
--   M-Left / M-Right   jump word left/right (insert & normal)
--   <CR>   (insert)    confirm coc completion if popup is open
--   <F1>               disabled (no-op)
--
-- WINDOWS
--   ,z            zoom / unzoom current window (tmux-style)
--   <C-w>h/j/k/l  move between windows (incl. DAP panes)
--
-- DEBUG (nvim-dap)  -- Python (debugpy) + C/C++ (lldb-dap); same keys for both
--                   -- panes: <C-w>h/j/k/l to move between them
--   <F5>          continue / start       ,db           toggle breakpoint
--   <F10>         step over              ,dB           conditional breakpoint
--   <F11>         step into              ,dr           open REPL
--   <F12>         step out               ,du           toggle DAP UI
--   ,dt           terminate              ,de           eval (cursor / visual)
--   in UI panes:  i = add watch   <CR> = expand   e = edit   d = remove
-- ============================================================================

