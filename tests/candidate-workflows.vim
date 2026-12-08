scriptencoding utf-8
set nomore
let s:root = $KICKSTART_FIXTURE
let s:temp = $KICKSTART_TEST_TEMP
let s:python = exepath('python3')
let s:bash = exepath('bash')
let g:kickstart_open_diagnostics = 0

function! s:Open(path) abort
  execute 'edit ' . fnameescape(a:path)
endfunction

function! s:Fixture(name, lines) abort
  let path = s:root . '/' . a:name
  call writefile(a:lines, path)
  call s:Open(path)
  return path
endfunction

function! s:Check(keys) abort
  call feedkeys(a:keys, 'xt')
  let start = reltime()
  while !exists('b:kickstart_last_check') && reltimefloat(reltime(start)) < 5
    sleep 10m
  endwhile
  call assert_true(exists('b:kickstart_last_check'), 'check finishes')
  return get(b:, 'kickstart_last_check', {'status': -1, 'items': []})
endfunction

function! s:Terminal(expected) abort
  let buf = bufnr('%')
  call assert_equal('terminal', &buftype)
  if &buftype !=# 'terminal'
    return
  endif
  let job = term_getjob(buf)
  let start = reltime()
  while job_status(job) ==# 'run' && reltimefloat(reltime(start)) < 5
    sleep 20m
  endwhile
  call assert_equal('dead', job_status(job))
  call assert_equal(a:expected, job_info(job).exitval)
  execute 'bwipeout! ' . buf
endfunction

function! s:ThemePickerAndTables() abort
  call assert_equal('catppuccin_frappe', g:colors_name)
  call assert_equal('#303446', synIDattr(hlID('Normal'), 'bg#', 'gui'))
  call s:Fixture('preview-alpha.txt', ['preview alpha content'])
  call s:Fixture('preview-beta.txt', ['preview beta content'])
  set lines=40
  set columns=120
  Files
  call assert_true(len(popup_list()) >= 3, 'Fuzzbox shows prompt, results and preview')
  call feedkeys('preview-alpha', 'xt')
  sleep 350m
  let contents = map(popup_list(), 'join(getbufline(winbufnr(v:val), 1, "$"), "\n")')
  call assert_true(!empty(filter(contents, 'v:val =~# "preview alpha content"')), 'preview follows query')
  call feedkeys("\<Esc>", 'xt')
  call assert_equal([], popup_list(), 'Escape closes finder and preview')
  call s:Fixture('table.md', ['| x | description |', '| :---: | :---: |', '| x | wider text |'])
  call cursor(3, 1)
  call assert_true(tablemode#IsActive(), 'Markdown enables Table Mode')
  call setline(3, '| x | wider text')
  call feedkeys("A|\<Esc>", 'xt')
  let aligned = getline(1, 3)
  call assert_equal(stridx(aligned[0], '|', 1), stridx(aligned[2], '|', 1))
  call assert_equal(strlen(aligned[0]), strlen(aligned[2]), 'closing pipe aligns columns')
  call assert_match('bullets-demote', maparg('<Tab>', 'i'))
  call setline(1, ['- one'])
  call cursor(1, 1)
  call feedkeys("A\<CR>two\<Esc>", 'xt')
  call assert_equal('- two', getline(2), 'continued list')
  edit!
endfunction

function! s:LanguageCommands() abort
  let marker = s:temp . '/python ran'
  call delete(marker)
  let path = s:Fixture("code spaces ' ; \$() [x].py", ['from pathlib import Path',
        \ 'Path(' . json_encode(marker) . ').touch()', 'if True', '    pass'])
  call assert_equal(4, &l:shiftwidth)
  call assert_equal(8, &l:tabstop)
  call setqflist([], ' ', {'title': 'preserved project search', 'items': []})
  let g:kickstart_open_diagnostics = 1
  let win = win_getid()
  let result = s:Check(' c')
  call assert_equal(1, result.status)
  call assert_equal(3, get(get(result.items, 0, {}), 'lnum', 0))
  call assert_equal(win, win_getid(), 'background check preserves source focus')
  call assert_true(getloclist(0, {'winid': 0}).winid > 0)
  call assert_false(filereadable(marker), 'Python check never executes the source')
  lclose
  call feedkeys(' q', 'xt')
  call assert_true(getwininfo(win_getid())[0].loclist)
  lclose
  call win_gotoid(win)
  let g:kickstart_open_diagnostics = 0
  call setline(3, 'if True:')
  write
  call assert_equal(0, s:Check(' c').status)
  call assert_equal([], getloclist(0), 'corrected file clears errors')
  call assert_equal('preserved project search', getqflist({'title': 1}).title)
  call assert_false(filereadable(marker))
  call assert_false(isdirectory(s:root . '/__pycache__'))
  call feedkeys(' r', 'xt')
  call s:Terminal(0)
  call assert_true(filereadable(marker), 'Run explicitly executes saved Python')

  call s:Fixture('test_candidate.py', ['import unittest', 'class Smoke(unittest.TestCase):',
        \ '    def test_pass(self):', '        self.assertTrue(True)'])
  call feedkeys(' t', 'xt')
  call s:Terminal(0)
  call setline(4, '        self.assertTrue(False)')
  write
  call feedkeys(' t', 'xt')
  call s:Terminal(1)
endfunction

function! s:LanguageDetails() abort
  let marker = s:temp . '/bash ran'
  let file = s:Fixture('Bash script with spaces.sh', ['#!/bin/bash',
        \ 'printf ok > ' . shellescape(marker), 'if true; then'])
  call assert_equal(2, &l:shiftwidth)
  call assert_notequal(0, s:Check(' c').status)
  call assert_false(filereadable(marker))
  call setline(3, ':')
  write
  let bash_env = s:temp . '/bash startup'
  let startup_marker = bash_env . '.ran'
  call writefile(['printf bad > ' . shellescape(startup_marker)], bash_env)
  let previous = $BASH_ENV
  let $BASH_ENV = bash_env
  call assert_equal(0, s:Check(' c').status)
  let $BASH_ENV = previous
  call assert_false(filereadable(startup_marker))
  call assert_false(filereadable(marker))
  call feedkeys(' r', 'xt')
  call s:Terminal(0)
  call assert_true(filereadable(marker))

  call s:Open(s:root . '/.bashrc')
  call assert_equal('sh', &l:filetype)
  call assert_equal(0, s:Check(' c').status)
  call s:Open(s:root . '/posix.sh')
  call feedkeys(' c', 'xt')
  call assert_false(exists('b:kickstart_last_check'))
  call assert_match('dialect is not explicitly Bash', execute('messages'))

  let slow = s:temp . '/slow checker'
  call writefile(['#!' . s:bash, 'sleep .35', 'echo obsolete >&2', 'exit 1'], slow)
  call setfperm(slow, 'rwx------')
  call s:Open(file)
  let b:kickstart_bash = [slow]
  call feedkeys(' c', 'xt')
  call setline(2, ':')
  sleep 500m
  call assert_false(exists('b:kickstart_last_check'), 'edited source drops the stale result')
  write
  call feedkeys(' c', 'xt')
  CheckStop
  sleep 100m
  call assert_false(exists('b:kickstart_last_check'), 'cancelled result stays absent')
  call feedkeys(' c', 'xt')
  unlet b:kickstart_bash
  call assert_equal(0, s:Check(' c').status)
  sleep 400m
  call assert_equal(0, b:kickstart_last_check.status, 'replaced result stays discarded')

  call s:Fixture('Unicode.py', ['éé = )'])
  let result = s:Check(' c')
  call assert_equal(8, get(get(result.items, 0, {}), 'col', 0))
  call s:Fixture('encoding.py', ['# coding: not-a-real-encoding'])
  call assert_notequal(0, s:Check(' c').status)
  call s:Fixture('indent.py', ['if True:', 'pass'])
  call assert_equal(2, get(get(s:Check(' c').items, 0, {}), 'lnum', 0))
  let encoding = s:root . '/Latin and CRLF.py'
  call writefile(0z2320636f64696e673a206c6174696e2d310d0a73203d2022636166e9220d0a, encoding)
  call s:Open(encoding)
  call assert_equal(0, s:Check(' c').status)
  call s:Fixture('bom.py', ["\ufeffword = '日本語'"])
  call assert_equal(0, s:Check(' c').status)
  let path = s:Fixture('missing.py', ['pass'])
  call delete(path)
  call feedkeys(' c', 'xt')
  call assert_match('current file is not readable', execute('messages'))
  call assert_false(exists('b:kickstart_last_check'))
  call s:Open(s:root . '/hello.py')
  let b:kickstart_python = ['missing-kickstart-python']
  call feedkeys(' c', 'xt')
  call assert_match('No working Python 3', execute('messages'))
  unlet b:kickstart_python
  setlocal filetype=text
  call assert_equal('text', b:sleuth.filetype, 'Sleuth reevaluated the filetype')
  setlocal filetype=vim
  call assert_equal('vim', b:sleuth.filetype)
  call assert_equal(4, &l:shiftwidth, 'existing four-space file takes precedence over default')

  let marker = s:temp . '/vimscript ran'
  call s:Fixture('trusted example.vim', ['call writefile(["ok"], ' . string(marker) . ')'])
  write
  call assert_false(filereadable(marker))
  call feedkeys(' c', 'xt')
  call assert_match(':Check supports Bash and Python', execute('messages'))
  call assert_false(filereadable(marker))
  call feedkeys(' r', 'xt')
  call assert_true(filereadable(marker))
endfunction

function! s:MenuText() abort
  for id in popup_list()
    if getbufvar(winbufnr(id), '&filetype') ==# 'fuzzbox_menu'
      return join(getbufline(winbufnr(id), 1, '$'), "\n")
    endif
  endfor
  return ''
endfunction

function! s:Navigation() abort
  call s:Open(s:root . '/hello.py')
  let win = win_getid()
  let view = winsaveview()
  call assert_match('WhichKey', maparg(' ', 'n'))
  call assert_equal('Find files', g:which_key_map.s.f)
  call feedkeys(":WhichKey '<Space>'\<CR>s\<Esc>", 'xt')
  call assert_equal([], popup_list())
  call assert_equal(win, win_getid())
  call assert_equal(view, winsaveview())
  call feedkeys(' sfsecondfolder', 'xt')
  sleep 350m
  call assert_match('second folder/same.txt', s:MenuText())
  call feedkeys("\<CR>", 'xt')
  call assert_equal(s:root . '/second folder/same.txt', expand('%:p'))
  call setloclist(0, [], ' ', {'title': 'preserved file checks', 'items': []})
  call feedkeys(' sgsecond needle with spaces', 'xt')
  sleep 240m
  call assert_match('same.txt:2', s:MenuText())
  call feedkeys("\<CR>", 'xt')
  call assert_equal(2, line('.'))
  call assert_equal('preserved file checks', getloclist(0, {'title': 1}).title)
  call cursor(2, 1)
  call setreg('0', 'keep zero')
  call setreg('z', 'keep scratch')
  call setreg('a', 'keep unnamed')
  call setreg('"', {'points_to': 'a'})
  call feedkeys('vewe sw', 'xt')
  sleep 250m
  call assert_match('same.txt:2', s:MenuText(), 'grep selected phrase')
  call feedkeys("\<Esc>", 'xt')
  call assert_equal('keep unnamed', getreg('"'))
  call assert_equal('keep zero', getreg('0'))
  call assert_equal('keep scratch', getreg('z'))
  call assert_equal('a', getreginfo('"').points_to)
  call feedkeys('Vk sw', 'xt')
  call assert_equal([], popup_list(), 'multiline grep gives guidance')
  call feedkeys(' skGitIndexDiff', 'xt')
  sleep 200m
  call assert_match('GitIndexDiff', s:MenuText())
  call feedkeys("\<Esc>", 'xt')
  call feedkeys(' scGitHeadDiff', 'xt')
  sleep 200m
  call assert_match('GitHeadDiff', s:MenuText())
  call feedkeys("\<Esc>", 'xt')
  call feedkeys(' ssfiles', 'xt')
  sleep 200m
  call feedkeys("\<CR>", 'xt')
  sleep 250m
  call assert_match('hello.py', s:MenuText(), 'picker chooser opens files')
  call feedkeys("\<Esc>", 'xt')
  call cursor(2, 1)
  call feedkeys(' sgno-such-result', 'xt')
  sleep 240m
  call assert_notmatch('same.txt', s:MenuText())
  call feedkeys("\<Esc>", 'xt')
  call assert_equal(2, line('.'))
  call s:Open(s:root . '/hello.vim')
  call feedkeys('gOGreeting', 'xt')
  sleep 200m
  call assert_match('function! Greeting', s:MenuText())
  call feedkeys("\<CR>", 'xt')
  call assert_equal(1, line('.'), 'legacy function! symbol')
  call s:Open(s:root . '/vim9-example.vim')
  call feedkeys('gOGreeting', 'xt')
  sleep 200m
  call assert_match('export def Greeting', s:MenuText())
  call feedkeys("\<CR>", 'xt')
  call assert_equal(2, line('.'), 'Vim9 export def symbol')
  call feedkeys(' sn', 'xt')
  call assert_equal($KICKSTART_CANDIDATE, expand('%:p'), 'installed configuration opens')
  call assert_equal('vim', &filetype)
  let g:kickstart_popups = 0
  call feedkeys(" sf\<Esc>", 'xt')
  call assert_equal($KICKSTART_CANDIDATE, expand('%:p'))
  unlet g:kickstart_popups
endfunction

function! s:Git() abort
  let file = s:root . '/notes.txt'
  call s:Open(file)
  let source = win_getid()
  let original = getline(1, '$')
  call feedkeys(' hd', 'xt')
  call assert_equal(source, win_getid(), 'diff leaves focus on source')
  call assert_true(&l:diff)
  let other = winbufnr(winnr('#'))
  call assert_match('\[index\]', bufname(other))
  call assert_false(getbufvar(other, '&modifiable'))
  call assert_equal('second hunk: original', getbufline(other, 14)[0])
  call feedkeys(' hx', 'xt')
  call assert_false(&l:diff)
  call assert_equal(original, getline(1, '$'))
  call assert_equal(original, readfile(file))

  GitGutter
  let start = reltime()
  while len(GitGutterGetHunks()) < 2 && reltimefloat(reltime(start)) < 3
    sleep 20m
  endwhile
  call assert_equal([2, 14], map(copy(GitGutterGetHunks()), 'v:val[2]'))
  call cursor(2, 1)
  call feedkeys(']c', 'xt')
  call assert_equal(14, line('.'))
  call feedkeys(' hi', 'xt')
  call assert_true(index(map(prop_list(14), 'v:val.type'), 'KickstartRemoved') >= 0, 'index text shown inline')
  call assert_equal(original, getline(1, '$'))
  call feedkeys(' hi', 'xt')
  call assert_false(get(b:, 'kickstart_inline', 0))
  call assert_equal([], filter(prop_list(14), 'v:val.type =~# "^Kickstart"'))
  call cursor(3, 1)
  call feedkeys(' hb', 'xt')
  call assert_match('Fixture.*line 03', execute('messages'))
  call feedkeys(' hq', 'xt')
  call assert_equal([2, 14], map(getqflist(), 'v:val.lnum'))
  cclose
  let spaced = s:root . '/second folder/same.txt'
  let saved = readfile(spaced)
  try
    call writefile(saved + ['quickfix change'], spaced)
    call s:Open(spaced)
    execute 'lcd ' . fnameescape(s:temp)
    call feedkeys(' hq', 'xt')
    call assert_equal([spaced], map(getqflist(), 'fnamemodify(bufname(v:val.bufnr), ":p")'))
    cclose
    call feedkeys(' hQ', 'xt')
    call assert_equal(sort([file, file, spaced]),
          \ sort(map(getqflist(), 'fnamemodify(bufname(v:val.bufnr), ":p")')))
    cclose
  finally
    call writefile(saved, spaced)
    execute 'lcd ' . fnameescape(s:root)
    call s:Open(file)
  endtry
  call cursor(14, 1)
  call feedkeys(' hp', 'xt')
  sleep 150m
  let pop = get(popup_list(), 0, 0)
  call assert_match('second hunk: edited', join(getbufline(winbufnr(pop), 1, '$'), "\n"))
  call feedkeys("\<Esc>", 'xt')
  call feedkeys(' hs', 'xt')
  let start = reltime()
  while len(GitGutterGetHunks()) == 2 && reltimefloat(reltime(start)) < 3
    sleep 20m
  endwhile
  call win_gotoid(source)
  call feedkeys(' hd', 'xt')
  let other = winbufnr(winnr('#'))
  call assert_equal('first hunk: original', getbufline(other, 2)[0])
  call assert_equal('second hunk: edited', getbufline(other, 14)[0])
  call feedkeys(' hx hD', 'xt')
  call assert_match('\[HEAD\]', bufname(winbufnr(winnr('#'))))
  call assert_equal('second hunk: original', getbufline(winbufnr(winnr('#')), 14)[0])
  call feedkeys(' hx', 'xt')
  call feedkeys(" hR\<Esc>", 'xt')
  call assert_equal(original, getline(1, '$'), 'cancelled restore leaves the buffer intact')
  call feedkeys(' hRr', 'xt')
  call assert_equal('first hunk: original', getline(2))
  call assert_equal('second hunk: edited', getline(14))
  call assert_equal(original, readfile(file), 'restoring from index leaves the disk untouched')
  call feedkeys('u', 'xt')
  call assert_equal(original, getline(1, '$'), 'restore is one undo step')
  call setline(1, 'unsaved')
  call feedkeys(' hR', 'xt')
  call assert_equal('unsaved', getline(1))
  edit!

  call s:Open($KICKSTART_LINKED . '/second folder/same.txt')
  call feedkeys(' hD', 'xt')
  call assert_true(&l:diff, 'linked worktree and path with spaces')
  call feedkeys(' hx', 'xt')
  let outside = s:temp . '/outside.txt'
  call writefile(['outside'], outside)
  call s:Open(outside)
  let count_before = winnr('$')
  call feedkeys(' hd', 'xt')
  call assert_equal(count_before, winnr('$'))
  call assert_false(&l:diff)
endfunction

function! s:OptionalLsp() abort
  let mode = $KICKSTART_CASE
  " Vim runs -S before VimEnter. Run the installed startup hooks before using
  " the editor while keeping the mapped-input checks outside the autocmd.
  if !v:vim_did_enter
    doautocmd <nomodeline> VimEnter
  endif
  call s:Open(s:root . '/hello.py')
  if mode =~# '^lsp-disabled' || mode ==# 'lsp-missing-client'
    call assert_false(exists(':LspGotoDefinition'))
    if mode ==# 'lsp-missing-client'
      call assert_match('needs yegappan/lsp', execute('messages'))
    endif
  else
    call assert_equal(2, exists(':LspGotoDefinition'))
    if mode ==# 'lsp-missing-server'
      call assert_match('needs pyright-langserver', execute('messages'))
    else
      call s:Fixture('definition.py', ['def helper():', '    return 42', '', 'helper()'])
      let start = reltime()
      while !LspServerReady() && reltimefloat(reltime(start)) < 7
        sleep 50m
      endwhile
      call assert_true(LspServerReady(), 'Python server initialized')
      call cursor(4, 1)
      call feedkeys(' gd', 'xt')
      let start = reltime()
      while line('.') != 1 && reltimefloat(reltime(start)) < 4
        sleep 50m
      endwhile
      call assert_equal(1, line('.'), 'live definition jumps to the symbol')
    endif
  endif
  call s:LanguageCommands()
endfunction

try
  execute 'cd ' . fnameescape(s:root)
  if $KICKSTART_CASE =~# '^lsp-'
    call s:OptionalLsp()
  else
    call s:ThemePickerAndTables()
    call s:Navigation()
    call s:LanguageCommands()
    call s:LanguageDetails()
    call s:Git()
  endif
catch
  call add(v:errors, v:throwpoint . ': ' . v:exception)
endtry

if !empty(v:errors)
  call writefile(v:errors, $KICKSTART_ERRORS)
  cquit
endif
qall!
