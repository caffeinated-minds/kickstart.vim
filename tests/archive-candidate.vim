scriptencoding utf-8

function! s:Finish() abort
  if !empty(v:errors)
    call writefile(v:errors, $KICKSTART_ERRORS)
    cquit
  endif
  qall!
endfunction

if $KICKSTART_CASE ==# 'persistence-save'
  call assert_equal($XDG_STATE_HOME . '/kickstart-vim/viminfo', &viminfofile)
  call assert_true(&undofile)
  call feedkeys("ciwX\<Esc>", 'xt')
  write
  call assert_equal(0, stridx(undofile(expand('%:p')), $XDG_STATE_HOME . '/kickstart-vim/undo/'))
  call assert_true(filereadable(undofile(expand('%:p'))))
  call cursor(13, 5)
  call s:Finish()
elseif $KICKSTART_CASE ==# 'persistence-reopen'
  call assert_equal([13, 5], [line('.'), col('.')])
  call assert_equal('X green blue', getline(1))
  call feedkeys('u', 'xt')
  call assert_equal('red green blue', getline(1), 'undo loaded from previous session')
  call s:Finish()
endif

call assert_equal('NONE', &viminfofile)
call assert_false(&swapfile)
call assert_false(&exrc)
call assert_true(&number && &relativenumber && &cursorline)
call assert_true(&splitright && &splitbelow)
call assert_equal([8, 8, 300, 10], [&scrolloff, &sidescrolloff, &timeoutlen, &ttimeoutlen])
call assert_equal(' ', mapleader)
call assert_equal('', maparg('.', 'n'), 'native dot remains unmapped')
call assert_false(exists(':LspDiag'))
call assert_false(exists('*LspAddServer'))
if $KICKSTART_CASE ==# 'startup-absent'
  for s:program in ['git', 'bash', 'python3', 'node', 'rg']
    call assert_false(executable(s:program), s:program . ' absent')
  endfor
endif

for [s:name, s:filetype, s:width] in [['hello.sh', 'sh', 2], ['.bashrc', 'sh', 2],
      \ ['posix.sh', 'sh', 2], ['hello.py', 'python', 4], ['hello.vim', 'vim', 2],
      \ ['vim9-example.vim', 'vim', 2]]
  execute 'edit ' . fnameescape($KICKSTART_FIXTURE . '/' . s:name)
  call assert_equal(s:filetype, &filetype, s:name)
  call assert_true(exists('b:did_ftplugin'), s:name . ' filetype plugin')
  call assert_true(exists('b:did_indent'), s:name . ' indent script')
  call assert_true(exists('b:current_syntax'), s:name . ' syntax highlighting')
  call assert_equal([s:width, 8], [&l:shiftwidth, &l:tabstop], s:name . ' indent options')
endfor
for s:plugin in ['bullets_vim', 'targets', 'sleuth', 'unimpaired', 'vim_which_key', 'table_mode', 'gitgutter', 'fuzzbox']
  call assert_true(exists('g:loaded_' . s:plugin), s:plugin)
endfor
call assert_equal('catppuccin_frappe', g:colors_name)
call assert_false(exists('*Greeting'), 'opening Vimscript does not source it')

" The assertion script is the only harness file loaded by Vim.
let s:loaded = []
let s:runtime = resolve(fnamemodify($VIMRUNTIME, ':p'))
let s:candidate = resolve(fnamemodify($KICKSTART_CANDIDATE, ':p'))
let s:harness = resolve(expand('<sfile>:p'))
for s:entry in split(execute('scriptnames'), "\n")
  let s:filename = substitute(s:entry, '^\s*\d\+\%( \u\)\?:\s*', '', '')
  let s:path = resolve(fnamemodify(s:filename, ':p'))
  call add(s:loaded, s:path)
  let s:plugin_root = $KICKSTART_CANDIDATE ==# expand('~/.vimrc')
        \ ? $XDG_CONFIG_HOME . '/kickstart.vim/vendor' : $KICKSTART_VENDOR
  call assert_true(stridx(s:path, s:plugin_root . '/') == 0 || s:path ==# s:candidate || s:path ==# s:harness
        \ || stridx(s:path, s:runtime) == 0, 'unexpected startup script: ' . s:path)
endfor
call assert_equal(1, count(s:loaded, s:candidate), 'single candidate entry point')

" Re-sourcing should leave the autocmd and runtime setup identical.
let s:autocmds = execute('autocmd kickstart_restore_cursor')
let s:paths = [&runtimepath, &packpath]
execute 'source ' . fnameescape($KICKSTART_CANDIDATE)
call assert_equal(s:autocmds, execute('autocmd kickstart_restore_cursor'))
call assert_equal(s:paths, [&runtimepath, &packpath])

function! s:Scratch(lines) abort
  enew!
  setlocal buftype=nofile bufhidden=wipe
  call setline(1, a:lines)
  call cursor(1, 1)
endfunction

" Word completion works entirely inside Vim.
call s:Scratch(['blueberry', ''])
call feedkeys("jiblue\<C-n>\<C-y>\<Esc>", 'xt')
call assert_equal('blueberry', getline(2))

call s:Scratch(['red green blue'])
call feedkeys("ciwX\<Esc>w.", 'xt')
call assert_equal('X X blue', getline(1))
call feedkeys('u', 'xt')
call assert_equal('X green blue', getline(1))

call s:Scratch(['one', 'two'])
call feedkeys('] .', 'xt')
call assert_equal(['one', '', '', 'two'], getline(1, '$'), 'dot repeats Unimpaired blank-line mapping')
call assert_true(exists('g:loaded_repeat'))
call s:Scratch(['f(first, second)'])
call cursor(1, 4)
call feedkeys("ciaX\<Esc>", 'xt')
call assert_equal('f(X, second)', getline(1), 'Targets argument text object')

call s:Scratch(['abcdef'])
call feedkeys('x2.', 'xt')
call assert_equal('def', getline(1), 'counted dot')

call s:Scratch(['red green blue'])
call feedkeys("ciwX\<Esc>/blue\<CR>.", 'xt')
call assert_equal('X green X', getline(1), 'repeat after search')
call feedkeys(":let g:kickstart_test_count = 1\<CR>", 'xt')
call feedkeys(":let g:kickstart_test_count += 1\<CR>@:", 'xt')
call assert_equal(3, g:kickstart_test_count, 'repeat an Ex command')

call s:Scratch(['red green blue'])
call feedkeys(' a[', 'xt')
call assert_equal('[red] green blue', getline(1), 'prompted surround')
call feedkeys("/green\<CR>.", 'xt')
call assert_equal('[red] [green] blue', getline(1), 'repeat surround without a prompt')
call feedkeys('u', 'xt')
call assert_equal('[red] green blue', getline(1), 'undo only the repeated surround')
call feedkeys("/green\<CR>ciwZ\<Esc>/blue\<CR>.", 'xt')
call assert_equal('[red] Z Z', getline(1), 'ordinary edit takes precedence')

call s:Scratch(['red green blue'])
call feedkeys("ciwX\<Esc>w a\<Esc>", 'xt')
call assert_equal('X green blue', getline(1), 'cancel surround without changing text')
call feedkeys('.', 'xt')
call assert_equal('X X blue', getline(1), 'cancel preserves a native change')

call s:Scratch(['red green blue'])
call feedkeys(" a(/green\<CR> a\<Esc>.", 'xt')
call assert_equal('(red) (green) blue', getline(1), 'cancel preserves the last pair')

call s:Scratch(['été 测试'])
call feedkeys(" a'/测试\<CR>.", 'xt')
call assert_equal("'été' '测试'", getline(1), 'repeat surround preserves multibyte characters')

call s:Scratch(['red green', 'blue yellow'])
call feedkeys("2 a{/blue\<CR>.", 'xt')
call assert_equal(['{red }green', '{blue }yellow'], getline(1, '$'), 'counted surround')

call s:Scratch(['"été" "blue"'])
call feedkeys("lsr\"'/blue\<CR>.", 'xt')
call assert_equal("'été' 'blue'", getline(1), 'change and repeat quotes')
call feedkeys('u', 'xt')
call assert_equal("'été' \"blue\"", getline(1), 'one undo per pair')
call s:Scratch(['(outer [a]', ' [b])'])
call cursor(1, 9)
call feedkeys("sd[/b\<CR>.", 'xt')
call assert_equal(['(outer a', ' b)'], getline(1, '$'), 'delete and repeat nested pairs')
call feedkeys('sr({', 'xt')
call assert_equal(['{outer a', ' b}'], getline(1, '$'), 'multiline replacement')
call s:Scratch(['red "x"'])
call feedkeys("ciwZ\<Esc>wlsr\"\<Esc>.", 'xt')
call assert_equal('Z "Z"', getline(1), 'cancel retains native dot')
call s:Scratch(['"one" gap "two"'])
call cursor(1, 8)
call feedkeys('sd"', 'xt')
call assert_equal('"one" gap "two"', getline(1), 'outside quoted pair is a no-op')

execute 'edit ' . fnameescape($KICKSTART_FIXTURE . '/notes.txt')
call setpos("'\"", [0, 13, 5, 0])
call cursor(1, 1)
doautocmd kickstart_restore_cursor BufReadPost
call assert_equal([13, 5], [line('.'), col('.')])
call setpos("'\"", [0, 500, 1, 0])
call cursor(1, 1)
doautocmd kickstart_restore_cursor BufReadPost
call assert_equal([1, 1], [line('.'), col('.')], 'out-of-range mark ignored')
setlocal buftype=nofile
call setpos("'\"", [0, 13, 5, 0])
doautocmd kickstart_restore_cursor BufReadPost
call assert_equal([1, 1], [line('.'), col('.')], 'special buffer ignores saved mark')

call s:Finish()
