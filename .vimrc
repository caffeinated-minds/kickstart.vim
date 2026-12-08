" kickstart.vim | Archive-based starter | Vim 9.0+ with the standard runtime
" Settings live here. The bundled Fuzzbox plugin supplies the picker UI.
" Its file and text searches use Git, find and grep.
" Trial from this directory with genuine Vim: vim -u "$PWD/.vimrc"
" For a disposable home and example files, use: bash tests/archive-candidate.sh --trial
" Space is the leader (the first key of starter shortcuts).
" Type :help, :help user-manual, or :help single-repeat to learn inside Vim.
" First customization: try :set norelativenumber, then :help relativenumber.
" To keep it, edit the Timing and editing section. For a shortcut, edit the
" Space shortcuts table. The README walks through both in a disposable copy.
" Recover from a broken config by starting Vim with: vim -Nu NONE
" Save with Space w, then use Space c to check Bash or Python syntax.
" Space q opens the location list. Space r runs the saved file. Space t
" runs Python unittest discovery from :pwd. Check uses no language server.
" let g:kickstart_lsp = 1
" let g:kickstart_clipboard = 1

scriptencoding utf-8
if has('nvim') || v:version < 900
  echoerr 'kickstart.vim requires genuine Vim 9.0 or newer.'
  finish
endif

" === Startup and editor state ===
set nocompatible noexrc nomodeline
let mapleader = get(g:, 'mapleader', ' ')
let maplocalleader = get(g:, 'maplocalleader', ' ')
let s:vimrc = expand('<sfile>:p')

" The same ten pinned Vim plugins ship in the checkout and installed vendor/.
" Keep this list explicit: a directory copied into vendor/ cannot enable LSP.
let s:plugins = ['bullets.vim', 'catppuccin', 'fuzzbox', 'targets.vim', 'vim-gitgutter',
      \ 'vim-repeat', 'vim-sleuth', 'vim-table-mode', 'vim-unimpaired', 'vim-which-key']
" Defaults for files without a project convention. Sleuth owns detection.
let g:sleuth_python_defaults = 'et sw=4 ts=8'
let g:sleuth_sh_defaults = 'et sw=2 ts=8'
let g:sleuth_vim_defaults = 'et sw=2 ts=8'
let g:bullets_enabled_file_types = ['markdown']
let g:bullets_outline_levels = ['std-']
let g:bullets_custom_mappings = [
      \ ['imap', '<Tab>', '<Plug>(bullets-demote)'],
      \ ['imap', '<S-Tab>', '<Plug>(bullets-promote)']]
let g:table_mode_map_prefix = '<leader>T'
let g:table_mode_corner = '|'
let g:gitgutter_enabled = executable('git')
let g:gitgutter_map_keys = 0
let g:gitgutter_sign_added = '+'
let g:gitgutter_sign_modified = '~'
let g:gitgutter_sign_removed = '_'
let g:gitgutter_preview_win_floating = has('popupwin')
let g:gitgutter_close_preview_on_escape = 1
let g:which_key_use_floating_win = 1
let g:which_key_sep = '→'

let g:fuzzbox_mappings = 0
let g:fuzzbox_devicons = 1
let g:fuzzbox_respect_wildignore = 0
let g:fuzzbox_grep_executable = has('win32') && !executable('grep') ? 'findstr' : 'grep'
let g:fuzzbox_grep_exclude_dir = ['.*', 'node_modules', '__pycache__', 'html']
if !exists('s:runtime_initialized')
  let &runtimepath = escape($VIMRUNTIME, ',')
  let &packpath = &runtimepath
  let s:config_home = empty($XDG_CONFIG_HOME) ? expand('~/.config') : $XDG_CONFIG_HOME
  for s:dir in [fnamemodify(s:vimrc, ':h'), s:config_home . '/kickstart.vim']
    let s:vendor = s:dir . '/vendor'
    if isdirectory(s:vendor)
      break
    endif
  endfor
  let s:after = []
  for s:name in s:plugins
    let s:path = s:vendor . '/' . s:name
    if isdirectory(s:path)
      let &runtimepath .= ',' . escape(s:path, ',')
      if isdirectory(s:path . '/after')
        call add(s:after, escape(s:path . '/after', ','))
      endif
    endif
  endfor
  if !empty(s:after)
    let &runtimepath .= ',' . join(s:after, ',')
  endif

  let s:runtime_initialized = 1
endif

" Use the OS state directory for history, undo and transient write backups.
" Honor an explicit -i argument, including -i NONE for a disposable session.
let s:state_base = expand('~/.local/state')
if has('win32') && isabsolutepath($LOCALAPPDATA)
  let s:state_base = $LOCALAPPDATA
elseif isabsolutepath($XDG_STATE_HOME)
  let s:state_base = $XDG_STATE_HOME
endif
let s:state = s:state_base . '/kickstart-vim'
set noswapfile nobackup nowritebackup
if has('persistent_undo')
  set noundofile
endif
silent! call mkdir(s:state . '/backup', 'p', 0700)
if filewritable(s:state . '/backup') == 2
  let &backupdir = escape(s:state . '/backup//', ',')
  set writebackup
endif
if has('persistent_undo')
  silent! call mkdir(s:state . '/undo', 'p', 0700)
  if filewritable(s:state . '/undo') == 2
    let &undodir = escape(s:state . '/undo', ',')
    set undofile
  endif
endif
if has('viminfo') && empty(&viminfofile)
  let &viminfofile = filewritable(s:state) == 2 ? s:state . '/viminfo' : 'NONE'
endif

" === Timing and editing ===
" Wait 300 ms for a mapped sequence and 10 ms for a terminal key sequence.
set timeout timeoutlen=300 ttimeout ttimeoutlen=10 updatetime=250
set number relativenumber cursorline signcolumn=yes
set splitright splitbelow scrolloff=8 sidescrolloff=8
set mouse=a breakindent nowrap linebreak
set list listchars=tab:»\ ,trail:·,nbsp:␣
set ignorecase smartcase hlsearch incsearch
set autoindent expandtab tabstop=2 shiftwidth=2 softtabstop=2
set backspace=indent,eol,start hidden confirm autoread
set wildmenu wildmode=longest:full,full
if has('unnamedplus') && get(g:, 'kickstart_clipboard', 0)
  set clipboard+=unnamedplus
endif
" Ctrl-N and Ctrl-P complete words from the current and other open buffers.
set complete=.,w,b,u completeopt=menuone,noinsert

filetype plugin indent on
syntax enable

" === Theme and statusline ===
if exists('+termguicolors')
  set termguicolors
endif
if filereadable(s:vendor . '/catppuccin/colors/catppuccin_frappe.vim')
  colorscheme catppuccin_frappe
endif

let s:mode_names = {
      \ 'n': 'NORMAL', 'i': 'INSERT', 'R': 'REPLACE', 'c': 'COMMAND',
      \ 'v': 'VISUAL', 'V': 'V-LINE', "\<C-v>": 'V-BLOCK',
      \ 's': 'SELECT', 'S': 'S-LINE', "\<C-s>": 'S-BLOCK', 't': 'TERMINAL',
      \ }

function! s:Statusline() abort
  let l:file = ' %<%f %m%r '
  " StatusLine and StatusLineNC provide the theme's active and inactive colors.
  if g:statusline_winid != win_getid()
    return l:file . '%=%l:%c '
  endif
  let l:mode = get(s:mode_names, strpart(mode(1), 0, 1), 'NORMAL')
  return ' [' . l:mode . ']' . l:file . '%=%y %l:%c %p%% '
endfunction

set laststatus=2 noshowmode
let &statusline = '%!' . expand('<SID>') . 'Statusline()'

" === Window keys and editing keys ===
" Ctrl-W followed by h, j, k or l is Vim's built-in equivalent.
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l
nnoremap <silent> <Esc> <Cmd>nohlsearch<CR>

" In Normal mode, . repeats the last change. Try ciwX<Esc>, then w and .
" Press u to undo the repeat. Use @: to repeat an Ex command or n to
" continue a search. Moving and searching preserve the last change.

" Space a wraps the inner word under the cursor. Choose (, [, {, <, or a
" quote character. Escape cancels. Move to another word and press . to
" reuse the pair. Vim's g@ operator supplies a fresh range for every repeat.
let s:pairs = {'(': ')', '[': ']', '{': '}', '<': '>', '"': '"', "'": "'", '`': '`'}
let s:surround = get(s:, 'surround', [])

function! s:ChooseSurround() abort
  if !&l:modifiable || empty(getline('.'))
    return ''
  endif
  echo 'Surround word with (, [, {, <, ", '', or ` (Esc cancels): '
  let l:opening = getcharstr()
  if !has_key(s:pairs, l:opening)
    echo ''
    return ''
  endif
  " Leave the previous pair and operator alone until a new pair is accepted.
  let s:surround = [l:opening, s:pairs[l:opening]]
  let &operatorfunc = expand('<SID>') . 'SurroundWord'
  echo ''
  return 'g@iw'
endfunction

function! s:SurroundWord(type) abort
  if a:type !=# 'char' || !&l:modifiable || empty(s:surround)
    return
  endif
  let [l:first, l:start] = getpos("'[")[1:2]
  let [l:last, l:finish] = getpos("']")[1:2]
  let l:lines = getline(l:first, l:last)
  " Marks use byte columns. Include the entire final character before closing.
  let l:end = matchend(l:lines[-1], '.', l:finish - 1)
  if l:end < 0
    let l:end = strlen(l:lines[-1])
  endif
  let l:lines[-1] = strpart(l:lines[-1], 0, l:end)
        \ . s:surround[1] . strpart(l:lines[-1], l:end)
  let l:lines[0] = strpart(l:lines[0], 0, l:start - 1)
        \ . s:surround[0] . strpart(l:lines[0], l:start - 1)
  call setline(l:first, l:lines)
endfunction


" sr changes an enclosing pair; sd deletes it. Locate it again at the cursor
" on repeat. Never move forward to an unrelated quoted string.
function! s:EnclosingPair(open) abort
  let view = winsaveview()
  let close = s:pairs[a:open]
  try
    if close ==# a:open
      let text = getline('.')
      let left = -1
      let i = stridx(text, close)
      while i >= 0
        if strlen(matchstr(strpart(text, 0, i), '\\\+$')) % 2 == 0
          if left < 0
            let left = i
          elseif left <= col('.') - 1 && col('.') - 1 <= i
            return [[line('.'), left + 1], [line('.'), i + 1]]
          else
            let left = -1
          endif
        endif
        let i = stridx(text, close, i + 1)
      endwhile
      return []
    endif
    let start = '\V' . a:open
    let end = '\V' . close
    let left = searchpairpos(start, '', end,
          \ getline('.')[col('.') - 1] ==# a:open ? 'bcW' : 'bW', '', 0, 150)
    if left[0]
      let right = searchpairpos(start, '', end, 'W', '', 0, 150)
      if right[0] > view.lnum || right[0] == view.lnum && right[1] > view.col
        return [left, right]
      endif
    endif
    return []
  finally
    call winrestview(view)
  endtry
endfunction

function! s:EditPair(old, new) abort
  if !&l:modifiable
    return
  endif
  let bounds = s:EnclosingPair(a:old)
  if empty(bounds)
    return s:message('Cursor is outside that pair')
  endif
  let [first, left] = bounds[0]
  let [last, right] = bounds[1]
  let lines = getline(first, last)
  " Replace the right delimiter first so deletion on one line keeps left valid.
  let lines[-1] = strpart(lines[-1], 0, right-1) . get(s:pairs, a:new, '') . strpart(lines[-1], right)
  let lines[0] = strpart(lines[0], 0, left-1) . a:new . strpart(lines[0], left)
  call setline(first, lines)
  let s:last_pair_edit = [a:old, a:new]
  call repeat#set("\<Plug>(KickstartRepeatPair)", -1)
endfunction

function! s:PromptPair(change) abort
  echo 'Existing delimiter (Esc cancels): '
  let old = getcharstr()
  let new = ''
  if has_key(s:pairs, old) && a:change
    echo 'New delimiter (Esc cancels): '
    let new = getcharstr()
  endif
  echo ''
  if has_key(s:pairs, old) && (!a:change || has_key(s:pairs, new)) && old !=# new
    call s:EditPair(old, new)
  endif
endfunction

function! s:RepeatPair() abort
  call call(function('s:EditPair'), s:last_pair_edit)
endfunction

nnoremap <silent> sr <Cmd>call <SID>PromptPair(1)<CR>
nnoremap <silent> sd <Cmd>call <SID>PromptPair(0)<CR>
nnoremap <silent> <Plug>(KickstartRepeatPair) <Cmd>call <SID>RepeatPair()<CR>

" === Reopen ordinary files at the last editing position ===
function! s:RestoreCursor() abort
  if &l:buftype !=# '' || !filereadable(expand('%:p'))
    return
  endif
  let [l:line, l:col] = getpos("'\"")[1:2]
  if l:line >= 1 && l:line <= line('$')
        \ && l:col >= 1 && l:col <= strlen(getline(l:line)) + 1
    call cursor(l:line, l:col)
  endif
endfunction

augroup kickstart_restore_cursor
  autocmd!
  autocmd BufReadPost * call <SID>RestoreCursor()
augroup END

" === Project search and navigation ===
" Bounded, literal search. No subprocess, recursive glob, or hidden cwd changes.
function! s:count_entry(budget, name) abort
  if a:budget.left == 0
    let a:budget.limited = 1
    return -1
  endif
  let a:budget.left -= 1
  return 1
endfunction

function! s:Search(text) abort
  if empty(a:text) || a:text =~# '[\r\n]'
    return s:message('Search needs a nonempty, single-line literal string')
  endif
  let root = getcwd()
  let result = s:Scan(root, a:text)
  let [items, limited, scanned, skipped] = [result.items, result.limited, result.scanned, result.skipped]
  let title = 'Search: ' . a:text . ' in ' . root . (limited ? ' [LIMIT REACHED]' : '')
  call setqflist([], ' ', {'title': title, 'items': items})
  echomsg printf('kickstart: %d matching lines; %d files examined; %d excluded/skipped%s',
        \ len(items), scanned, skipped, limited ? '; LIMIT REACHED — narrow the working directory' : '')
  if !empty(items) && get(g:, 'kickstart_open_diagnostics', 1)
    let source = win_getid()
    copen
    call win_gotoid(source)
  endif
  return result
endfunction

" The explicit :Search command collects bounded literal matches for quickfix.
function! s:Scan(root, text) abort
  let root = a:root
  let queue = [[root, 0]]
  let excluded = get(g:, 'kickstart_search_exclude',
        \ ['.git', '.venv', 'venv', '__pycache__', 'node_modules', 'target',
        \ 'dist', 'build', '.tox', '.pytest_cache', '.mypy_cache', '.ruff_cache'])
  let maxfiles = max([1, get(g:, 'kickstart_search_max_files', 2000)])
  let maxresults = max([1, get(g:, 'kickstart_search_max_results', 500)])
  let maxbytes = max([1, get(g:, 'kickstart_search_max_bytes', 1048576)])
  let maxdepth = max([0, get(g:, 'kickstart_search_max_depth', 8)])
  let items = []
  let scanned = 0
  let budget = {'left': max([1, get(g:, 'kickstart_search_max_entries', 10000)]), 'limited': 0}
  let dirs = 0
  let skipped = 0
  let limited = 0
  while !empty(queue) && scanned < maxfiles && len(items) < maxresults && !budget.limited
    let [directory, depth] = remove(queue, 0)
    let dirs += 1
    try
      let names = readdir(directory, function('s:count_entry', [budget]))
    catch
      let skipped += 1
      continue
    endtry
    for name in names
      if index(excluded, name) >= 0
        let skipped += 1
        continue
      endif
      let file = substitute(directory, '[/\\]$', '', '') . '/' . name
      let kind = getftype(file)
      if kind ==# 'dir'
        if depth < maxdepth && dirs + len(queue) < 1000
          call add(queue, [file, depth + 1])
        else
          let limited = 1
        endif
        continue
      endif
      " Never follow symlinks, devices, sockets, or named pipes.
      if kind !=# 'file' || file =~# '[\r\n]' || !filereadable(file)
        let skipped += 1
        continue
      endif
      if scanned >= maxfiles || len(items) >= maxresults
        let limited = 1
        break
      endif
      let scanned += 1
      if getfsize(file) > maxbytes
        let skipped += 1
        continue
      endif
      try
        let content = readfile(file, 'b', 20001)
      catch
        let skipped += 1
        continue
      endtry
      if len(content) > 20000 || !empty(filter(copy(content), 'stridx(v:val, "\n") >= 0'))
        let skipped += 1
        continue
      endif
      let lnum = 0
      for line in content
        let lnum += 1
        let col = stridx(line, a:text)
        if col >= 0
          call add(items, {'filename': file, 'lnum': lnum, 'col': col + 1, 'text': line})
          if len(items) >= maxresults
            let limited = 1
            break
          endif
        endif
      endfor
    endfor
  endwhile
  let limited = limited || budget.limited || !empty(queue)
  return {'items': items, 'limited': limited, 'scanned': scanned, 'skipped': skipped}
endfunction

function! s:HasPopups() abort
  return has('popupwin') && get(g:, 'kickstart_popups', 1)
endfunction

" Fuzzbox owns the prompt, results, preview and selection for every picker.
" Use Git's ignore rules in a worktree and standard find elsewhere.
function! s:FilesCommand() abort
  if executable('git') && system('git rev-parse --is-inside-work-tree') =~# '^true'
    return 'git ls-files --cached --others --exclude-standard'
  endif
  let find = 'find'
  if has('win32')
    " System32's FIND.EXE is a text search. Use find shipped with Git Bash.
    let bashdir = fnamemodify(exepath('bash'), ':h')
    for candidate in [bashdir . '/find.exe', bashdir . '/../usr/bin/find.exe',
          \ fnamemodify(exepath('git'), ':h:h') . '/usr/bin/find.exe',
          \ 'C:/Program Files/Git/usr/bin/find.exe']
      if executable(candidate)
        let find = '"' . candidate . '"'
        break
      endif
    endfor
    if find ==# 'find'
      return ''
    endif
  endif
  return find . ' . -type f ! -path "*/.*/*" ! -path "*/node_modules/*"'
        \ . ' ! -path "*/__pycache__/*" ! -path "*/html/*" ! -name "*.swp" ! -name tags'
endfunction

function! s:SelectSymbol(wid, result) abort
  if !empty(a:result)
    call cursor(str2nr(a:result), 1)
    normal! zz
  endif
endfunction

function! s:ShowMapping(wid, result) abort
  echomsg a:result
endfunction

function! s:ChoosePicker(wid, result) abort
  if !empty(a:result)
    " The current selector must finish closing before opening the next one.
    call timer_start(0, {timer -> s:Fuzzy(a:result)})
  endif
endfunction

function! s:Fuzzy(kind, ...) abort
  if !s:HasPopups() || !exists(':FuzzyFiles')
    return s:message('Picker needs Vim popup support and the bundled vendor/fuzzbox directory (see README).')
  endif
  if a:kind ==# 'previous'
    FuzzyPrevious
  elseif a:kind ==# 'pickers'
    call fuzzbox#Select(['files', 'grep', 'buffers', 'mru', 'help', 'commands',
          \ 'inbuffer', 'symbols', 'keymaps', 'quickfix', 'loclist'],
          \ {'title': 'Choose a picker', 'callback': function('s:ChoosePicker')})
  elseif a:kind ==# 'keymaps'
    let items = []
    for mapping in maplist()
      if !mapping.abbr && mapping.lhs !~? '^<Plug>\|^<SNR>'
        call add(items, printf('%s  %s  →  %s', mapping.mode, mapping.lhs, mapping.rhs))
      endif
    endfor
    call fuzzbox#Select(sort(items), {'title': 'Keymaps (mode, keys, action)',
          \ 'callback': function('s:ShowMapping')})
  elseif a:kind ==# 'symbols'
    let items = []
    let n = 0
    for text in getline(1, '$')
      let n += 1
      if text =~# '^\s*\%(\%(async\|export\)\s\+\)\?\%(def\s\|class\s\|fu\%[nction]!\?\s\|\h\w*\s*()\)'
        call add(items, printf('%d  %s', n, text))
      endif
    endfor
    call fuzzbox#Select(items, {'title': 'Symbols', 'callback': function('s:SelectSymbol')})
  else
    let opts = a:kind ==# 'files' ? {'command': s:FilesCommand()} : {}
    if has_key(opts, 'command') && empty(opts.command)
      return s:message('Files outside a Git worktree need Git Bash find.exe.')
    endif
    if a:0
      let opts.prompt_text = a:1
    endif
    call fuzzbox#Launch(a:kind, opts)
  endif
endfunction

function! s:GrepSelection() abort
  " Use Vim's own selection semantics, including multibyte and exclusive
  " selections. Restore both the scratch register and the unnamed pointer.
  let scratch = getreginfo('z')
  let unnamed = getreginfo('"')
  try
    silent normal! "zy
    let selected = getreg('z', 1, 1)
  finally
    call setreg('z', scratch)
    if has_key(unnamed, 'points_to')
      call setreg('"', {'points_to': unnamed.points_to})
    endif
  endtry
  if len(selected) != 1 || empty(selected[0])
    return s:message('Select text on one line for literal grep')
  endif
  call s:Fuzzy('grep', selected[0])
endfunction

command! -nargs=+ Search call <SID>Search(<q-args>)
command! Files call <SID>Fuzzy('files')
command! Grep call <SID>Fuzzy('grep')
command! Buffers call <SID>Fuzzy('buffers')
command! Recent call <SID>Fuzzy('mru')
command! Help call <SID>Fuzzy('help')
command! Lines call <SID>Fuzzy('inbuffer')
command! Symbols call <SID>Fuzzy('symbols')
command! KickstartConfig execute 'edit ' . fnameescape(s:vimrc)
xnoremap <silent> <leader>sw <Cmd>call <SID>GrepSelection()<CR>
nnoremap gO <Cmd>Symbols<CR>

" === Markdown ===
" Table Mode aligns a row as you type its closing pipe. Space m t realigns
" an existing table. Bullets supplies Markdown list continuation and nesting.
command! MarkdownTable TableModeRealign
augroup kickstart_markdown
  autocmd!
  autocmd FileType markdown if exists(':TableModeEnable') | call tablemode#Enable() | endif
augroup END

" === Space shortcuts and discovery ===
" Each entry declares the keys, menu label and command in one place.
" Pausing at a prefix waits for a menu. Typing a known sequence runs it directly.
let s:groups = {'s': 'Search and navigate', 'h': 'Git', 'm': 'Markdown', 'T': 'Table Mode'}
let s:shortcuts = [
      \ ['w', 'Write current file', 'write'],
      \ ['mt', 'Format Markdown table', 'MarkdownTable'],
      \ ['a', 'Surround word', ''],
      \ ['<Space>', 'Find open buffers', 'Buffers'],
      \ ['/', 'Find a line in this buffer', 'Lines'],
      \ ['e', 'Browse the current directory', 'Explore'],
      \ ['sf', 'Find files', 'Files'],
      \ ['sg', 'Find text in the project', 'Grep'],
      \ ['sw', 'Find the word under the cursor', 'call <SID>Fuzzy("grep", expand("<cword>"))'],
      \ ['sh', 'Search Vim help', 'Help'],
      \ ['s.', 'Find recent files', 'Recent'],
      \ ['sr', 'Resume the last picker', 'call <SID>Fuzzy("previous")'],
      \ ['sn', 'Open this vimrc', 'KickstartConfig'],
      \ ['ss', 'Choose a picker', 'call <SID>Fuzzy("pickers")'],
      \ ['sk', 'Search key mappings', 'call <SID>Fuzzy("keymaps")'],
      \ ['sc', 'Search commands', 'call <SID>Fuzzy("commands")'],
      \ ['sq', 'Open quickfix list', 'copen'],
      \ ['c', 'Check syntax', 'Check'],
      \ ['q', 'Open location list', 'lopen'],
      \ ['l', 'Open location list', 'lopen'],
      \ ['r', 'Run current file', 'Run'],
      \ ['t', 'Run Python tests', 'Test'],
      \ ]

" Register labels separately from the actual mappings so fast sequences and
" the discovery menu always invoke the same action.
function! s:MapShortcuts() abort
  let g:which_key_map = {}
  for [key, label] in items(s:groups)
    let g:which_key_map[key] = {'name': label}
  endfor
  for [key, label, command] in s:shortcuts
    if !empty(command)
      execute 'nnoremap <silent> <leader>' . key . ' <Cmd>' . substitute(command, '|', '<Bar>', 'g') . '<CR>'
    endif
    if strlen(key) == 2
      let g:which_key_map[key[0]][key[1]] = label
    else
      let g:which_key_map[key] = label
    endif
  endfor
  nnoremap <expr> <Plug>(KickstartSurround) <SID>ChooseSurround()
  nmap <leader>a <Plug>(KickstartSurround)
  if isdirectory(s:vendor . '/vim-which-key')
    let prefix = g:mapleader ==# ' ' ? '<Space>' : g:mapleader
    call which_key#register(prefix, 'g:which_key_map')
    execute 'nnoremap <silent> <leader> :<C-U>WhichKey ' . string(prefix) . '<CR>'
  endif
endfunction

" === Bash, Python and Vimscript ===
" Vim supplies language defaults. Sleuth applies project or file indentation.

" Python compiles saved source for syntax only. It honors encoding cookies and
" emits JSON. It never imports the checked module or writes bytecode.
let s:python_check = join([
      \ '"""Syntax-only checker. Standard library only; never import the checked module."""',
      \ 'import json',
      \ 'import sys',
      \ 'import tokenize',
      \ 'import warnings',
      \ '',
      \ '',
      \ 'def main():',
      \ '    filename = sys.argv[1]',
      \ '    try:',
      \ '        # Respect Python encoding cookies and the UTF-8 BOM.',
      \ '        with tokenize.open(filename) as source:',
      \ '            text = source.read()',
      \ '        with warnings.catch_warnings():',
      \ '            warnings.simplefilter("ignore", SyntaxWarning)',
      \ '            compile(text, filename, "exec", dont_inherit=True)',
      \ '    except SyntaxError as error:',
      \ '        print(json.dumps({',
      \ '            "filename": filename,',
      \ '            "lnum": error.lineno or 1,',
      \ '            "col": error.offset or 1,',
      \ '            "message": error.msg,',
      \ '        }))',
      \ '        return 1',
      \ '    except (OSError, UnicodeError, ValueError) as error:',
      \ '        print(json.dumps({',
      \ '            "filename": filename, "lnum": 1, "col": 1,',
      \ '            "message": str(error),',
      \ '        }))',
      \ '        return 2',
      \ '    return 0',
      \ '',
      \ '',
      \ 'if __name__ == "__main__":',
      \ '    sys.exit(main())',
      \ ], "\n")

let s:checks = get(s:, "checks", {})

function! s:message(text) abort
  echohl WarningMsg
  echomsg 'kickstart: ' . a:text
  echohl None
  return 0
endfunction

function! s:windows() abort
  return has('win32') || has('win64')
endfunction

function! s:argv(value) abort
  if type(a:value) != v:t_list || empty(a:value)
    throw 'Expected a nonempty argument list, e.g. [''python3'']'
  endif
  for item in a:value
    if type(item) != v:t_string || item =~# '[\r\n]' || empty(item)
      throw 'Command arguments must be nonempty strings without newlines'
    endif
  endfor
  return copy(a:value)
endfunction

" Probes use the same process API as checks. No shell quoting or pip packages.
function! s:probe(argv) abort
  let out = tempname()
  let err = tempname()
  try
    let job = job_start(a:argv, {'in_io': 'null', 'out_io': 'file',
          \ 'out_name': out, 'err_io': 'file', 'err_name': err})
    let deadline = reltime()
    while job_status(job) ==# 'run' && reltimefloat(reltime(deadline)) < 2.0
      sleep 10m
    endwhile
    if job_status(job) ==# 'run'
      call job_stop(job, 'kill')
      return {'ok': 0, 'output': 'process timed out', 'lines': [], 'error': 'process timed out'}
    endif
    let lines = filereadable(out) ? readfile(out) : []
    return {'ok': job_status(job) !=# 'fail' && get(job_info(job), 'exitval', -1) == 0,
          \ 'output': get(lines, 0, ''), 'lines': lines,
          \ 'error': filereadable(err) ? get(readfile(err, '', 1), 0, '') : ''}
  finally
    call delete(out)
    call delete(err)
  endtry
endfunction

function! s:interpreter(language, probe_version) abort
  if !has('job')
    throw 'Vim needs +job for language commands; see :version'
  endif
  let key = 'kickstart_' . a:language
  let configured = get(b:, key, get(g:, key, []))
  if !empty(configured)
    let candidates = [s:argv(configured)]
  elseif a:language ==# 'bash'
    let candidates = [['bash']]
  else
    let candidates = []
    if !empty($VIRTUAL_ENV)
      let venv = $VIRTUAL_ENV . (s:windows() ? '/Scripts/python.exe' : '/bin/python')
      call add(candidates, [venv])
    endif
    call extend(candidates, s:windows()
          \ ? [['python'], ['py', '-3'], ['python3']]
          \ : [['python3'], ['python']])
  endif
  for argv in candidates
    if !executable(argv[0])
      continue
    endif
    let argv[0] = exepath(argv[0])
    if !a:probe_version
      return {'argv': argv}
    endif
    let probe = a:language ==# 'python'
          \ ? s:probe(argv + ['-I', '-S', '-c', 'import sys; print(sys.version.split()[0]); sys.exit(sys.version_info.major != 3)'])
          \ : s:probe(argv + ['--version'])
    if probe.ok && (a:language !=# 'bash' || probe.output =~# 'GNU bash')
      return {'argv': argv, 'version': probe.output}
    endif
  endfor
  throw 'No working ' . (a:language ==# 'python' ? 'Python 3' : 'Bash')
        \ . ' found. Set g:' . key . ' to an argument list; see README.md'
endfunction

function! s:bash_shebang(first) abort
  " Match the interpreter position, not a later argument/comment saying bash.
  let direct = '^#!\s*\%(\S*/\)\?bash\%(\s\|$\)'
  let via_env = '^#!\s*\%(\S*/\)\?env\s\+\%(-S\s\+\)\?bash\%(\s\|$\)'
  return a:first =~# direct || a:first =~# via_env
endfunction

function! s:is_bash() abort
  let override = get(b:, 'kickstart_shell', '')
  let first = getline(1)
  return override ==# 'bash' || (empty(override) &&
          \ (s:bash_shebang(first) || &filetype ==# 'bash' ||
          \ (first !~# '^#!' && (expand('%:e') ==# 'bash' || expand('%:t') ==# '.bashrc'))))
endfunction

function! s:target() abort
  if &buftype !=# '' || empty(expand('%:p'))
    throw 'Open a named source file first'
  endif
  if &modified
    throw 'Save this file before checking, running, or testing (:write)'
  endif
  let file = expand('%:p')
  if !filereadable(file)
    throw 'The current file is not readable: ' . file
  endif
  if index(['python', 'vim'], &filetype) >= 0
    return {'file': file, 'language': &filetype}
  endif
  if &filetype ==# 'bash' || &filetype ==# 'sh'
    if s:is_bash()
      return {'file': file, 'language': 'bash'}
    endif
    throw 'Shell dialect is not explicitly Bash. Use a Bash shebang, .bash extension, or let b:kickstart_shell = ''bash'''
  endif
  throw 'No built-in workflow for filetype: ' . &filetype
endfunction

function! s:clean(context) abort
  call delete(a:context.out)
  call delete(a:context.err)
endfunction

function! s:raw_items(context, lines) abort
  let items = []
  for line in a:lines
    if !empty(line)
      call add(items, {'filename': a:context.file, 'lnum': 1,
            \ 'text': line, 'type': 'E'})
    endif
  endfor
  return items
endfunction

function! s:diagnostics(context, stdout, stderr, status) abort
  if a:context.parser ==# 'python'
    let items = []
    for line in a:stdout
      try
        let result = json_decode(line)
        " Python reports character offsets; Vim location lists use byte columns.
        let source = get(getbufline(a:context.buf, result.lnum), 0, '')
        let column = strlen(strcharpart(source, 0, max([0, result.col - 1]))) + 1
        call add(items, {'filename': result.filename, 'lnum': result.lnum,
              \ 'col': column, 'text': result.message, 'type': 'E'})
      catch
        call extend(items, s:raw_items(a:context, [line]))
      endtry
    endfor
    call extend(items, s:raw_items(a:context, a:stderr))
    return items
  else
    let items = []
    for line in a:stderr + a:stdout
      " Greedy filename matching permits spaces and drive-letter colons.
      let match = matchlist(line, '^\(.*\): line \(\d\+\): \(.*\)$')
      if !empty(match)
        call add(items, {'filename': match[1], 'lnum': str2nr(match[2]),
              \ 'text': match[3], 'type': 'E'})
      else
        call extend(items, s:raw_items(a:context, [line]))
      endif
    endfor
    return items
  endif
endfunction

function! s:finished(context, job, status) abort
  try
    let stdout = filereadable(a:context.out) ? readfile(a:context.out) : []
    let stderr = filereadable(a:context.err) ? readfile(a:context.err) : []
    if a:context.cancelled
      return
    endif
    let key = string(a:context.buf)
    if has_key(s:checks, key) && s:checks[key] is a:context
      call remove(s:checks, key)
    endif
    if !bufexists(a:context.buf) || getbufvar(a:context.buf, 'changedtick') != a:context.tick
      call s:message('Check result discarded: the source buffer changed')
      return
    endif
    let win = a:context.win
    if winbufnr(win) != a:context.buf
      call s:message('Check completed; its original source window is no longer available')
      return
    endif
    let items = s:diagnostics(a:context, stdout, stderr, a:status)
    if a:status != 0 && empty(items)
      let items = [{'filename': a:context.file, 'lnum': 1, 'type': 'E',
            \ 'text': 'Checker failed with exit status ' . a:status . ' (no diagnostic output)'}]
    endif
    let title = 'Check: ' . fnamemodify(a:context.file, ':t') . ' (exit ' . a:status . ')'
    call setloclist(win, [], ' ', {'title': title, 'items': items})
    if has('signs')
      call sign_unplace('kickstart_check', {'buffer': a:context.buf})
      call sign_define('KickstartError', {'text': '!', 'texthl': 'ErrorMsg'})
      for item in items
        if get(item, 'lnum', 0) > 0 && (get(item, 'bufnr', 0) == a:context.buf ||
              \ get(item, 'filename', '') ==# a:context.file)
          call sign_place(0, 'kickstart_check', 'KickstartError', a:context.buf, {'lnum': item.lnum, 'priority': 20})
        endif
      endfor
    endif
    call setbufvar(a:context.buf, 'kickstart_last_check',
          \ {'status': a:status, 'items': items, 'title': title})
    if !empty(items)
      " Opening a result never steals focus from another window or tab.
      if win_getid() == a:context.win && get(g:, 'kickstart_open_diagnostics', 1)
        lopen
        call win_gotoid(a:context.win)
      endif
      call s:message('Check failed: ' . title . '; use :lopen')
    else
      echomsg 'kickstart: syntax OK: ' . a:context.file
    endif
  catch
    call s:message('Could not publish check result: ' . v:exception)
  finally
    call s:clean(a:context)
  endtry
endfunction

function! s:start_check(target, argv, parser) abort
  call s:stop()
  let context = {'buf': bufnr('%'), 'win': win_getid(), 'tick': b:changedtick,
        \ 'file': a:target.file, 'parser': a:parser, 'out': tempname(),
        \ 'err': tempname(), 'cancelled': 0}
  " Mark a previous result as pending so scripts cannot mistake it for this run.
  unlet! b:kickstart_last_check
  let options = {'in_io': 'null', 'out_io': 'file', 'out_name': context.out,
        \ 'err_io': 'file', 'err_name': context.err, 'cwd': getcwd(),
        \ 'exit_cb': function('s:finished', [context])}
  if a:parser ==# 'bash'
    let options.env = {'LC_ALL': 'C', 'BASH_ENV': '', 'ENV': ''}
  endif
  let context.job = job_start(a:argv, options)
  if job_status(context.job) ==# 'fail'
    call s:clean(context)
    throw 'Could not start checker: ' . string(a:argv)
  endif
  let s:checks[string(context.buf)] = context
  echomsg 'kickstart: checking ' . context.file . ' from ' . getcwd()
  return context.job
endfunction

function! s:check() abort
  try
    let target = s:target()
    if target.language ==# 'vim'
      throw ':Check supports Bash and Python. Vimscript :Run executes the saved file; use :messages to inspect errors.'
    endif
    let interpreter = s:interpreter(target.language, target.language ==# 'python')
    let argv = target.language ==# 'bash'
          \ ? interpreter.argv + ['--noprofile', '--norc', '-n', '--', target.file]
          \ : interpreter.argv + ['-I', '-S', '-c', s:python_check, target.file]
    return s:start_check(target, argv, target.language)
  catch
    return s:message(v:exception)
  endtry
endfunction

function! s:stop() abort
  let key = string(bufnr('%'))
  if has_key(s:checks, key)
    let context = remove(s:checks, key)
    let context.cancelled = 1
    call job_stop(context.job, 'kill')
    echomsg 'kickstart: check cancelled'
  endif
endfunction

function! s:shutdown() abort
  for context in values(s:checks)
    let context.cancelled = 1
    call job_stop(context.job, 'kill')
    call s:clean(context)
  endfor
  let s:checks = {}
endfunction

function! s:terminal_exit(argv, job, status) abort
  echomsg 'kickstart: ' . string(a:argv) . ' exited with status ' . a:status
endfunction

function! s:terminal(argv) abort
  if !has('terminal')
    throw 'Vim needs +terminal for :Run and :Test; syntax checking still works with +job'
  endif
  echomsg 'kickstart: running ' . string(a:argv) . ' from ' . getcwd()
  let buf = term_start(a:argv, {'cwd': getcwd(), 'term_finish': 'open',
        \ 'exit_cb': function('s:terminal_exit', [copy(a:argv)])})
  if buf <= 0
    throw 'Could not open terminal'
  endif
  return buf
endfunction

function! s:run() abort
  try
    let target = s:target()
    if target.language ==# 'vim'
      " This is explicit execution in this Vim session. Open and save never source it.
      execute 'source ' . fnameescape(target.file)
      echomsg 'kickstart: sourced ' . target.file . '; see :messages'
      return
    endif
    let interpreter = s:interpreter(target.language, 1)
    let args = []
    if target.language ==# 'bash'
      let first = getline(1)
      if s:bash_shebang(first)
        let flags = substitute(first, '^#!\s*\%(\S*/\)\?\%(env\s\+\%(-S\s\+\)\?\)\?bash\s*', '', '')
        if !empty(flags)
          if flags !~# '^-[efuvx]\+$'
            throw 'Unsupported Bash shebang arguments; run this script from a terminal'
          endif
          call add(args, flags)
        endif
      endif
      call add(args, '--')
    endif
    return s:terminal(interpreter.argv + args + [target.file])
  catch
    return s:message(v:exception)
  endtry
endfunction

function! s:test() abort
  try
    let target = s:target()
    if target.language !=# 'python'
      throw ':Test supports Python unittest; run Bash project tests explicitly'
    endif
    let interpreter = s:interpreter('python', 1)
    let argv = interpreter.argv + ['-m', 'unittest', 'discover', '-v',
          \ '-s', get(g:, 'kickstart_test_start', '.'),
          \ '-p', get(g:, 'kickstart_test_pattern', 'test*.py')]
    if exists('g:kickstart_test_top')
      call extend(argv, ['-t', g:kickstart_test_top])
    endif
    return s:terminal(argv)
  catch
    return s:message(v:exception)
  endtry
endfunction

function! s:health() abort
  let missing = filter(copy(s:plugins), '!isdirectory(s:vendor . "/" . v:val)')
  let lines = ['kickstart.vim archive-based starter', 'Vim: ' . v:versionlong,
        \ 'Configuration: ' . s:vimrc, 'Working directory: ' . getcwd(),
        \ 'Standard Vim runtime: ' . $VIMRUNTIME,
        \ 'Plugin directory: ' . s:vendor,
        \ 'Bundled runtimes: ' . (empty(missing) ? 'all ten installed' : 'missing ' . join(missing, ', ')),
        \ 'Fuzzbox: ' . (exists(':FuzzyFiles') == 2 ? 'loaded from ' . s:vendor . '/fuzzbox'
        \ : 'unavailable (see README installation instructions)'),
        \ 'Required for checks: +job=' . has('job'),
        \ 'Optional: +terminal=' . has('terminal') . ' +clipboard=' . has('clipboard'),
        \ 'Embedded +python3 is not required.']
  for language in ['bash', 'python']
    try
      let interpreter = s:interpreter(language, 1)
      call add(lines, language . ': ' . string(interpreter.argv) . ' — ' . interpreter.version)
    catch
      call add(lines, language . ': unavailable — ' . v:exception)
    endtry
  endfor
  for line in lines
    echomsg line
  endfor
  return lines
endfunction

command! -bar Check call <SID>check()
command! -bar CheckStop call <SID>stop()
command! -bar Run call <SID>run()
command! -bar Test call <SID>test()
command! -bar KickstartHealth call <SID>health()
nnoremap ]d <Cmd>lnext<CR>
nnoremap [d <Cmd>lprevious<CR>
if has('terminal')
  tnoremap <Esc><Esc> <C-W>N
endif

augroup kickstart_checker
  autocmd!
  autocmd VimLeavePre * call <SID>shutdown()
augroup END

" === Optional language servers ===
" Enable the switch at the top and install the client and a server yourself.
" The optional package search path is available only while loading that client.
let s:lsp_servers = get(s:, 'lsp_servers', [])
let s:lsp_reported = get(s:, 'lsp_reported', {})
let s:lsp_error = get(s:, 'lsp_error', '')
let s:lsp_post_startup = get(s:, 'lsp_post_startup', 0)

function! s:LspSetup() abort
  let s:lsp_servers = []
  for [tool, types, args] in [['pyright-langserver', ['python'], ['--stdio']],
        \ ['bash-language-server', ['sh', 'bash'], ['start']]]
    if executable(tool)
      call add(s:lsp_servers, {'name': tool, 'path': exepath(tool), 'filetype': types, 'args': args})
    endif
  endfor
  call LspOptionsSet({'autoComplete': v:false, 'autoHighlightDiags': v:false,
        \ 'showDiagWithVirtualText': v:false, 'showSignature': v:false})
  if !empty(s:lsp_servers)
    call LspAddServer(s:lsp_servers)
  endif
endfunction

function! s:LspPrerequisite() abort
  if !s:lsp_post_startup
    return
  endif
  if !empty(s:lsp_error)
    if !has_key(s:lsp_reported, 'client')
      let s:lsp_reported.client = 1
      call s:message(s:lsp_error)
    endif
    return
  endif
  if !empty(filter(copy(s:lsp_servers), 'index(v:val.filetype, &l:filetype) >= 0'))
    return
  endif
  let tool = &l:filetype ==# 'python' ? 'pyright-langserver' : 'bash-language-server'
  if !has_key(s:lsp_reported, tool)
    let s:lsp_reported[tool] = 1
    call s:message('Optional LSP needs ' . tool . '; see README.md')
  endif
endfunction

function! s:LspCheckInitialFile() abort
  let s:lsp_post_startup = 1
  if index(['sh', 'bash', 'python'], &l:filetype) >= 0
    call s:LspPrerequisite()
  endif
endfunction

augroup kickstart_optional_lsp
  autocmd!
  if get(g:, 'kickstart_lsp', 0)
    autocmd User LspSetup call <SID>LspSetup()
    autocmd FileType sh,bash,python call <SID>LspPrerequisite()
  endif
augroup END

if get(g:, 'kickstart_lsp', 0) && !exists('s:lsp_attempted')
  let s:lsp_attempted = 1
  let s:user_packages = expand(has('win32') ? '~/vimfiles' : '~/.vim')
  if !has('vim9script') || !has('job') || !has('channel')
    let s:lsp_error = 'Optional LSP needs Vim9 script, +job and +channel; see README.md'
  elseif empty(globpath(escape(s:user_packages, ','), 'pack/*/opt/lsp/plugin/lsp.vim', 1, 1))
    let s:lsp_error = 'Optional LSP needs yegappan/lsp in pack/*/opt/lsp; see README.md'
  else
    let s:stock_packpath = &packpath
    try
      let &packpath = escape(s:user_packages, ',')
      packadd lsp
    catch
      let s:lsp_error = 'Optional LSP could not load: ' . v:exception
    finally
      let &packpath = s:stock_packpath
    endtry
  endif
endif
if get(g:, 'kickstart_lsp', 0)
  " The client registers its own VimEnter handler during packadd.
  autocmd kickstart_optional_lsp VimEnter * call <SID>LspCheckInitialFile()
endif
if get(g:, 'kickstart_lsp', 0) && exists(':LspGotoDefinition')
  call add(s:shortcuts, ['gd', 'LSP definition', 'LspGotoDefinition'])
  call add(s:shortcuts, ['gh', 'LSP hover', 'LspHover'])
  let s:groups.g = 'Optional language server'
endif

" === Git ===
" The starter’s snapshot and restore commands pass filenames as separate arguments.
function! s:GitCommand(file) abort
  return ['git', '--no-pager', '--literal-pathspecs', '-C', fnamemodify(a:file, ':h')]
endfunction

function! s:GitFile(saved) abort
  if !has('job') || !executable('git')
    throw 'Git actions need git on PATH and Vim with +job'
  endif
  let file = expand('%:p')
  if &l:buftype !=# '' || getftype(file) !=# 'file' || !filereadable(file)
    throw 'Open a readable, regular file for Git actions'
  endif
  if a:saved && &l:modified
    throw 'Save the buffer before changing its Git snapshot'
  endif
  return file
endfunction

function! s:GitRead(file, args) abort
  let result = s:probe(s:GitCommand(a:file) + a:args)
  if !result.ok
    throw 'Git: ' . (empty(result.error) ? 'command failed' : result.error)
  endif
  return result.lines
endfunction

function! s:GitSnapshot(file, revision) abort
  let object = a:revision . ':./' . fnamemodify(a:file, ':t')
  let size = s:GitRead(a:file, ['cat-file', '-s', object])[0]
  if size !~# '^\d\+$' || str2nr(size) > 8388608
    throw 'Git snapshots are limited to 8 MiB'
  endif
  let lines = s:GitRead(a:file, ['cat-file', 'blob', object])
  if !empty(filter(copy(lines), 'stridx(v:val, "\n") >= 0'))
    throw 'Git snapshot contains binary data'
  endif
  return empty(lines) ? [''] : lines
endfunction

function! s:GitScratch(lines, label) abort
  setlocal buftype=nofile bufhidden=wipe nobuflisted noswapfile
  execute 'file ' . fnameescape(a:label . ' #' . bufnr('%'))
  call setline(1, a:lines)
  setlocal readonly nomodifiable nomodified
  call cursor(1, 1)
endfunction

let s:diff_sources = get(s:, 'diff_sources', {})

function! s:GitDiff(revision) abort
  try
    let file = s:GitFile(0)
    if &l:diff
      throw 'Close the current diff before opening another'
    endif
    let lines = s:GitSnapshot(file, a:revision)
    let source = win_getid()
    let filetype = &l:filetype
    let label = empty(a:revision) ? 'index' : a:revision
    leftabove vertical new
    call s:GitScratch(lines, '[' . label . '] ' . fnamemodify(file, ':t'))
    let &l:filetype = filetype
    let s:diff_sources[string(bufnr('%'))] = source
    diffthis
    call win_execute(source, 'diffthis')
    call win_gotoid(source)
  catch
    call s:message(v:exception)
  endtry
endfunction

function! s:GitDiffClosed(buf) abort
  if has_key(s:diff_sources, a:buf)
    let source = remove(s:diff_sources, a:buf)
    if winbufnr(source) != -1
      call win_execute(source, 'diffoff')
    endif
  endif
endfunction

function! s:GitCloseDiff() abort
  let win = win_getid()
  for [buf, source] in items(s:diff_sources)
    if source == win || str2nr(buf) == bufnr('%')
      execute 'bwipeout ' . buf
      return
    endif
  endfor
endfunction

" GitGutter owns buffer signs, hunk previews, staging and navigation.

function! s:GitConfirm(prompt, key) abort
  echo a:prompt . ' Press ' . a:key . ' to continue, Esc to cancel.'
  let key = getcharstr()
  echo ''
  return key ==# a:key
endfunction

function! s:GitStage(patch) abort
  try
    let file = s:GitFile(1)
    let argv = s:GitCommand(file) + ['add'] + (a:patch ? ['-p'] : []) + ['--', fnamemodify(file, ':t')]
    if a:patch
      if !has('terminal')
        throw 'Staging file patches needs Vim with +terminal'
      endif
      call term_start(argv, {'term_finish': 'open'})
    elseif s:GitConfirm('Stage all saved changes to ' . fnamemodify(file, ':t') . '?', 's')
      call s:GitRead(file, ['add', '--', fnamemodify(file, ':t')])
      if exists(':GitGutter') | GitGutter | endif
    endif
  catch
    call s:message(v:exception)
  endtry
endfunction

" Restore the editor buffer from the index. Review the result, undo it with u,
" or explicitly write it to disk. The index and working file are untouched.
function! s:GitRestoreBuffer() abort
  try
    let file = s:GitFile(1)
    if !&l:modifiable || &l:readonly || (!empty(&l:fileencoding) && &l:fileencoding !=# &encoding)
      throw 'Restore needs an editable buffer using the editor encoding'
    endif
    let contents = s:GitSnapshot(file, '')
    if contents ==# getline(1, '$')
      echomsg 'kickstart: buffer already matches the Git index'
      return
    endif
    let tick = b:changedtick
    let buf = bufnr('%')
    if !s:GitConfirm('Replace buffer from the index? Save separately to write it to disk.', 'r')
      return
    endif
    if bufnr('%') != buf || b:changedtick != tick || s:GitSnapshot(file, '') !=# contents
      throw 'The buffer or Git index changed; review the current diff and retry'
    endif
    let view = winsaveview()
    call setline(1, contents)
    if line('$') > len(contents)
      undojoin
      call deletebufline(buf, len(contents) + 1, '$')
    endif
    call winrestview(view)
  catch
    call s:message(v:exception)
  endtry
endfunction

function! s:GitBlame() abort
  try
    let file = s:GitFile(1)
    let n = line('.')
    echomsg join(s:GitRead(file, ['blame', '-L', n . ',' . n, '--', fnamemodify(file, ':t')]), "\n")
  catch
    call s:message(v:exception)
  endtry
endfunction

" Virtual text shows the index lines above the edited lines without changing
" the file or its undo history. Toggle again, edit, or leave to clear it.
function! s:ClearInline() abort
  if get(b:, 'kickstart_inline', 0)
    call prop_remove({'types': ['KickstartRemoved', 'KickstartAdded'], 'all': 1}, 1, line('$'))
    let b:kickstart_inline = 0
  endif
endfunction

function! s:InlineHunk() abort
  if get(b:, 'kickstart_inline', 0)
    return s:ClearInline()
  endif
  if !has('textprop') || !has('patch-9.0.0067') || !exists('*GitGutterGetHunks')
    return s:message('Inline preview needs GitGutter and Vim virtual text; use Space h p for a popup')
  endif
  try
    let file = s:GitFile(0)
    for [old, removed, new, added] in GitGutterGetHunks()
      if !gitgutter#hunk#cursor_in_hunk([old, removed, new, added])
        continue
      endif
      let before = removed ? s:GitSnapshot(file, '')[old-1 : old+removed-2] : []
      for [name, group] in [['KickstartRemoved', 'DiffDelete'], ['KickstartAdded', 'DiffAdd']]
        if empty(prop_type_get(name))
          call prop_type_add(name, {'highlight': group})
        endif
      endfor
      let b:kickstart_inline = 1
      let anchor = max([1, new])
      let align = !added && new > 0 ? 'below' : 'above'
      for text in before
        call prop_add(anchor, 0, {'type': 'KickstartRemoved', 'text': '- ' . text, 'text_align': align})
      endfor
      for n in range(new, new + added - 1)
        call prop_add(n, 1, {'type': 'KickstartAdded', 'length': strlen(getline(n))})
      endfor
      return
    endfor
    call s:message('No hunk under the cursor')
  catch
    call s:ClearInline()
    call s:message(v:exception)
  endtry
endfunction

command! GitIndexDiff call <SID>GitDiff('')
command! GitHeadDiff call <SID>GitDiff('HEAD')
command! GitCloseDiff call <SID>GitCloseDiff()
command! GitHunk GitGutterPreviewHunk
command! GitStagePatches call <SID>GitStage(1)
command! GitStageFile call <SID>GitStage(0)
command! GitRestoreBuffer call <SID>GitRestoreBuffer()
if g:gitgutter_enabled
  nmap ]c <Plug>(GitGutterNextHunk)
  nmap [c <Plug>(GitGutterPrevHunk)
  omap ih <Plug>(GitGutterTextObjectInnerPending)
  omap ah <Plug>(GitGutterTextObjectOuterPending)
  xmap ih <Plug>(GitGutterTextObjectInnerVisual)
  xmap ah <Plug>(GitGutterTextObjectOuterVisual)
  xmap <leader>hs <Plug>(GitGutterStageHunk)
endif

augroup kickstart_git
  autocmd!
  autocmd BufLeave,TextChanged,TextChangedI,BufWritePost * call <SID>ClearInline()
  autocmd BufWipeout * call <SID>GitDiffClosed(expand('<abuf>'))
augroup END

call extend(s:shortcuts, [
      \ ['hd', 'Diff against the Git index', 'GitIndexDiff'],
      \ ['hD', 'Diff against Git HEAD', 'GitHeadDiff'],
      \ ['hx', 'Close Git diff', 'GitCloseDiff'],
      \ ['hp', 'Preview hunk', 'GitHunk'],
      \ ['hi', 'Toggle inline hunk preview', 'call <SID>InlineHunk()'],
      \ ['hb', 'Blame saved line', 'call <SID>GitBlame()'],
      \ ['hq', 'List saved hunks in this file', 'GitGutterQuickFixCurrentFile | copen'],
      \ ['hQ', 'List saved hunks in the repository', 'GitGutterQuickFix | copen'],
      \ ['hs', 'Stage current hunk', 'GitGutterStageHunk'],
      \ ['hr', 'Undo current hunk', 'GitGutterUndoHunk'],
      \ ['hS', 'Stage all saved changes in this file', 'GitStageFile'],
      \ ['hR', 'Restore buffer from index (confirm)', 'GitRestoreBuffer'],
      \ ])

call s:MapShortcuts()
