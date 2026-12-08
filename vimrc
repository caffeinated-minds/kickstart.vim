" kickstart.vim — read this file, then change it to suit your work.
" Try without installing: vim -u /absolute/path/to/kickstart.vim/vimrc
if v:version < 900 || has('nvim')
  echoerr 'kickstart.vim requires Vim 9.0 or newer (not Neovim)'
  finish
endif
set nocompatible

" Find the runtime beside this file, even when loaded through a symlink.
let s:root = fnamemodify(resolve(expand('<sfile>:p')), ':h')
let s:paths = split(&runtimepath, '\\\@<!,')
if index(s:paths, escape(s:root, ',')) < 0
  let &runtimepath = escape(s:root, ',') . ',' . &runtimepath
endif
if index(s:paths, escape(s:root . '/after', ',')) < 0
  let &runtimepath .= ',' . escape(s:root . '/after', ',')
endif
unlet s:paths

" :help filetype-plugin-on | :help indent-expression | :help syntax
filetype plugin indent on
syntax enable
set nomodeline
set number
set hidden
set splitbelow splitright
set incsearch hlsearch
set ignorecase smartcase
set wildmenu
set wildmode=longest:full,full
set wildignore+=*/.git/*,*/.venv/*,*/venv/*,*/__pycache__/*,*.pyc
set laststatus=2
set statusline=%f\ %h%m%r%=%y\ %l:%c\ %p%%
set listchars=tab:>-,trail:.,extends:>,precedes:<
set scrolloff=4
set backspace=indent,eol,start
" Store undo history privately, outside project trees.
if has('persistent_undo') && get(g:, 'kickstart_persistent_undo', 1)
  let s:state = empty($XDG_STATE_HOME) ? expand('~/.local/state') : $XDG_STATE_HOME
  let s:undo = s:state . '/kickstart-vim/undo'
  if !isdirectory(s:undo)
    silent! call mkdir(s:undo, 'p', 0700)
  endif
  if isdirectory(s:undo) && filewritable(s:undo) == 2
    let &undodir = escape(s:undo, ',') . '//'
    set undofile
  endif
endif
if has('unnamedplus') && get(g:, 'kickstart_clipboard', 1)
  set clipboard+=unnamedplus
endif
" No 'path=**': an unbounded recursive completion can freeze a large checkout.
set path=.,,
set background=dark
colorscheme default

" Leave Tab and the normal insert completion keys alone (:help ins-completion).
if !exists('mapleader')
  let mapleader = ' '
endif
nnoremap <leader> <Cmd>call picker#open('Shortcuts')<CR>
nnoremap <leader>w <Cmd>write<CR>
nnoremap <Esc> <Cmd>nohlsearch<CR>
tnoremap <Esc><Esc> <C-W>N
nnoremap <leader><space> <Cmd>call picker#open('Buffers')<CR>
nnoremap <leader>/ <Cmd>call picker#open('Lines')<CR>
nnoremap <leader>sw <Cmd>call picker#open('Grep', expand('<cword>'))<CR>
xnoremap <leader>sw y:<C-U>call picker#open('Grep', getreg('"'))<CR>
nnoremap <leader>sr <Cmd>call picker#resume()<CR>
for [s:key, s:kind] in items({'f':'Files', 'g':'Grep', 'h':'Help', 'k':'Keymaps',
      \ 's':'Pickers', 'd':'Diagnostics', '.':'Recent', 'c':'Commands',
      \ '/':'Open lines', 'n':'Config'})
  execute 'nnoremap <leader>s' . s:key . ' <Cmd>call picker#open(' . string(s:kind) . ')<CR>'
endfor
unlet s:key s:kind
nnoremap ]d <Cmd>lnext<CR>
nnoremap [d <Cmd>lprevious<CR>
command! -nargs=1 -complete=customlist,kslanguage#complete Snippet call kslanguage#snippet(<q-args>)
command! Format call kickstart#format()
nnoremap <leader>f <Cmd>Format<CR>
nnoremap gO <Cmd>call picker#open('Symbols')<CR>
nnoremap sa <Cmd>set operatorfunc=surround#add<CR>g@
xnoremap sa :<C-U>call surround#add(visualmode(), 1)<CR>
nnoremap sd <Cmd>call surround#change(0)<CR>
nnoremap sr <Cmd>call surround#change(1)<CR>
nnoremap grr <Cmd>call picker#open('Grep', expand('<cword>'))<CR>
nnoremap grd gd
nnoremap grD gD
nnoremap gW <Cmd>call picker#open('Tags')<CR>
set breakindent cursorline confirm mouse=a
set completeopt=menuone,noselect
nnoremap <leader>e <Cmd>Explore<CR>
nnoremap <leader>b <Cmd>ls<CR>:buffer<Space>
nnoremap <leader>c <Cmd>Check<CR>
nnoremap <leader>r <Cmd>Run<CR>
nnoremap <leader>t <Cmd>Test<CR>
nnoremap <leader>sq <Cmd>copen<CR>
nnoremap <leader>q <Cmd>lopen<CR>
nnoremap <leader>l <Cmd>lopen<CR>
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

command! -bar Check call kickstart#check()
command! -bar CheckStop call kickstart#stop()
command! -bar Run call kickstart#run()
command! -bar Test call kickstart#test()
command! -nargs=+ Search call kickstart#search(<q-args>)
command! -bar KickstartHealth call kickstart#health()

augroup kickstart_lifecycle
  autocmd!
  autocmd BufWritePre * if get(g:, 'kickstart_format_on_save', 0) && index(['sh','bash','python'], &filetype) >= 0 | call kickstart#format() | endif
  autocmd User LspSetup call kslanguage#servers()
  autocmd User LspAttached call kslanguage#bindings(1)
  autocmd User LspDetached call kslanguage#bindings(0)
  autocmd VimLeavePre * call kickstart#shutdown()
augroup END

" Bundled matchit extends % to matching language constructs when supported.
if !exists('g:loaded_matchit')
  silent! packadd matchit
endif

if has('job') && has('signs') && executable('git')
  sign define KickstartAdd text=+ texthl=DiffAdd
  sign define KickstartDelete text=_ texthl=DiffDelete
  sign define KickstartChange text=~ texthl=DiffChange
  augroup kickstart_git
    autocmd!
    autocmd BufReadPost,BufWritePost,FileChangedShellPost * call ksgit#refresh(str2nr(expand('<abuf>')), expand('<afile>:p'))
  augroup END
  nnoremap ]c <Cmd>call ksgit#jump(1)<CR>
  nnoremap [c <Cmd>call ksgit#jump(-1)<CR>
  nnoremap <leader>hq <Cmd>call setqflist(get(b:, 'ksgit_hunks', []))<Bar>copen<CR>
  for [s:key, s:action] in items({'s':'stage', 'r':'unstage-or-reset', 'S':'stage-file',
        \ 'R':'restore-file', 'p':'preview', 'i':'words', 'b':'blame', 'd':'preview', 'D':'head'})
    execute 'nnoremap <leader>h' . s:key . ' <Cmd>call ksgit#action(' . string(s:action) . ')<CR>'
  endfor
  unlet s:key s:action
endif

for s:package in ['hlyank', 'comment']
  if !empty(globpath(&packpath, 'pack/dist/opt/' . s:package))
    execute 'packadd ' . s:package
  endif
endfor
if exists('+autocomplete')
  set autocomplete
endif

" Optional personal overrides, evaluated last. Keep them outside this project.
if exists('g:kickstart_local_vimrc') && filereadable(g:kickstart_local_vimrc)
  execute 'source ' . fnameescape(g:kickstart_local_vimrc)
endif
