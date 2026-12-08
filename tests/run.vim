set nomore
let g:kickstart_open_diagnostics = 0
let s:root = fnamemodify(expand('<sfile>:p'), ':h:h')
let s:temp = $KICKSTART_TEST_TMP

function! s:open(name, lines, ft) abort
  let file = s:temp . '/' . a:name
  call mkdir(fnamemodify(file, ':h'), 'p')
  call writefile(a:lines, file)
  execute 'edit! ' . fnameescape(file)
  execute 'setfiletype ' . a:ft
  return file
endfunction

function! s:wait() abort
  let started = reltime()
  while !exists('b:kickstart_last_check') && reltimefloat(reltime(started)) < 8.0
    sleep 10m
  endwhile
  call assert_true(exists('b:kickstart_last_check'), 'check must finish')
  return get(b:, 'kickstart_last_check', {'status': -999, 'items': []})
endfunction

function! s:check() abort
  let job = kickstart#check()
  call assert_equal(v:t_job, type(job), 'checker starts a Vim job')
  if type(job) != v:t_job
    return {'status': -999, 'items': []}
  endif
  return s:wait()
endfunction

function! s:wait_terminal(buf, expected) abort
  call assert_true(a:buf > 0, 'terminal opens')
  if a:buf <= 0
    return
  endif
  let job = term_getjob(a:buf)
  let started = reltime()
  while job_status(job) ==# 'run' && reltimefloat(reltime(started)) < 8.0
    sleep 10m
  endwhile
  call assert_equal('dead', job_status(job))
  call assert_equal(a:expected, job_info(job).exitval)
  execute 'bwipeout! ' . a:buf
endfunction

function! s:wait_job(job) abort
  let started = reltime()
  while job_status(a:job) ==# 'run' && reltimefloat(reltime(started)) < 8.0
    sleep 10m
  endwhile
  call assert_equal('dead', job_status(a:job))
  call assert_equal(0, job_info(a:job).exitval)
endfunction

try
  call assert_false(has('nvim'))
  call assert_true(v:version >= 900)
  call assert_equal(2, exists(':Check'))
  call assert_equal(2, exists(':Explore'), 'bundled netrw is available')
  call assert_equal(0, &modeline)
  let rtp_before = &runtimepath
  execute 'source ' . fnameescape(s:root . '/vimrc')
  call assert_equal(rtp_before, &runtimepath, 'sourcing again must not duplicate paths')

  " Startup itself must not require either interpreter, including file editing.
  let startup_source = s:temp . '/startup.py'
  call writefile(['pass'], startup_source)
  let startup_script = s:temp . '/startup.vim'
  call writefile([
        \ 'execute ''edit '' . fnameescape(' . string(startup_source) . ')',
        \ 'call assert_equal(4, &l:shiftwidth)',
        \ 'call assert_equal(2, exists('':Check''))',
        \ 'call kickstart#health()',
        \ 'if !empty(v:errors) | cquit | endif',
        \ 'qa!'], startup_script)
  call s:wait_job(job_start([v:progpath, '-Nu', s:root . '/vimrc', '-i', 'NONE',
        \ '-n', '-es', '-S', startup_script], {'env': {'PATH': '', 'VIRTUAL_ENV': ''},
        \ 'in_io': 'null', 'out_io': 'null', 'err_io': 'null'}))

  " Runtime discovery must also work when the project itself has a tricky path.
  let copied = s:temp . '/runtime spaces,comma'
  for directory in ['autoload', 'after/ftplugin', 'tools']
    call mkdir(copied . '/' . directory, 'p')
  endfor
  for file in ['vimrc', 'autoload/kickstart.vim', 'autoload/ksgit.vim',
        \ 'autoload/surround.vim', 'autoload/picker.vim', 'autoload/kslanguage.vim', 'after/ftplugin/python.vim',
        \ 'after/ftplugin/sh.vim', 'tools/check_python.py']
    call writefile(readfile(s:root . '/' . file), copied . '/' . file)
  endfor
  let copied_script = s:temp . '/runtime-test.vim'
  call writefile([
        \ 'let g:kickstart_open_diagnostics = 0',
        \ 'execute ''edit '' . fnameescape(' . string(startup_source) . ')',
        \ 'call assert_equal(4, &l:shiftwidth)',
        \ 'let job = kickstart#check()',
        \ 'let started = reltime()',
        \ 'while !exists(''b:kickstart_last_check'') && reltimefloat(reltime(started)) < 5.0',
        \ '  sleep 10m',
        \ 'endwhile',
        \ 'call assert_equal(0, get(get(b:, ''kickstart_last_check'', {}), ''status'', -999))',
        \ 'if !empty(v:errors) | cquit | endif',
        \ 'qa!'], copied_script)
  call s:wait_job(job_start([v:progpath, '-Nu', copied . '/vimrc', '-i', 'NONE',
        \ '-n', '-es', '-S', copied_script],
        \ {'in_io': 'null', 'out_io': 'null', 'err_io': 'null'}))

  let file = s:open("code spaces ' ; $() [x].py", ['value = 1', 'if True', '    pass'], 'python')
  call assert_equal(4, &l:shiftwidth)
  call assert_true(&l:expandtab)
  call setqflist([], ' ', {'title': 'preserve search', 'items': [{'filename': file, 'lnum': 1, 'text': 'existing'}]})
  let result = s:check()
  call assert_equal(1, result.status)
  call assert_equal(2, get(get(result.items, 0, {}), 'lnum', -1))
  call assert_equal(file, bufname(get(get(result.items, 0, {}), 'bufnr', 0)))
  call assert_equal('preserve search', getqflist({'title': 0}).title)

  " Exercise the normal UI path as well as the non-opening test mode.
  let g:kickstart_open_diagnostics = 1
  let source_window = win_getid()
  call s:check()
  call assert_equal(source_window, win_getid(), 'diagnostics preserve source focus')
  call assert_true(getloclist(0, {'winid': 0}).winid > 0, 'failed check opens its location list')
  lclose
  let g:kickstart_open_diagnostics = 0

  call setline(2, 'if True:')
  write
  let result = s:check()
  call assert_equal(0, result.status)
  call assert_equal([], getloclist(0), 'success clears previous errors')
  call assert_false(isdirectory(s:temp . '/__pycache__'))

  call setline(1, 'value = 2')
  call assert_equal(0, kickstart#check(), 'modified source rejected')
  write

  " Embedded Python support is irrelevant to this external workflow.
  let g:kickstart_python = ['does-not-exist-kickstart-python']
  call assert_equal(0, kickstart#check(), 'missing explicit interpreter rejected')
  unlet g:kickstart_python
  let original_path = $PATH
  let original_venv = $VIRTUAL_ENV
  let $PATH = ''
  let $VIRTUAL_ENV = ''
  let health = kickstart#health()
  call assert_match('python: unavailable', join(health, '\n'))
  call assert_match('bash: unavailable', join(health, '\n'))
  let $PATH = original_path
  let $VIRTUAL_ENV = original_venv

  " Select an activated virtual environment without requiring pip or packages.
  let py = exepath('python3')
  let venv = s:temp . '/venv space'
  call s:wait_job(job_start([py, '-m', 'venv', '--without-pip', venv],
        \ {'in_io': 'null', 'out_io': 'null', 'err_io': 'null'}))
  let $VIRTUAL_ENV = venv
  call assert_match(escape(venv, '\'), join(kickstart#health(), '\n'))
  call assert_equal(0, s:check().status)
  let $VIRTUAL_ENV = original_venv

  call s:open('unicode.py', ['éé = )'], 'python')
  let result = s:check()
  call assert_equal(8, get(get(result.items, 0, {}), 'col', 0), 'Unicode diagnostic byte column')

  call s:open('warning.py', ['if 3 is 4: pass'], 'python')
  let result = s:check()
  call assert_equal(0, result.status)
  call assert_equal([], result.items, 'syntax warnings are outside the syntax-only contract')

  " This wrapper accepts the real checker invocation but refuses version probes.
  let wrapper = s:temp . '/check-only-python'
  call writefile(['#!/bin/sh', 'case "$3" in -c) exit 23;; esac', 'exec python3 "$@"'], wrapper)
  call setfperm(wrapper, 'rwx------')
  let b:kickstart_python = [wrapper]
  call assert_equal(0, s:check().status, 'check launches directly without a blocking probe')
  unlet b:kickstart_python

  let missing = s:open('deleted.py', ['pass'], 'python')
  call delete(missing)
  call assert_equal(0, kickstart#check(), 'deleted source rejected')
  enew!
  call assert_equal(0, kickstart#check(), 'unnamed buffer rejected')

  let shell = s:open('broken shell.sh', ['#!/usr/bin/env bash', 'if true; then'], 'sh')
  call assert_equal(2, &l:shiftwidth)
  let result = s:check()
  call assert_notequal(0, result.status)
  call assert_true(!empty(result.items))
  call assert_equal(3, get(get(result.items, 0, {}), 'lnum', 0))
  call setline(2, 'printf "%s\n" "ok"')
  write
  let bash_env = s:temp . '/bash_env'
  let marker = s:temp . '/must-not-execute'
  call writefile(['touch "' . marker . '"'], bash_env)
  let previous_bash_env = $BASH_ENV
  let $BASH_ENV = bash_env
  call assert_equal(0, s:check().status)
  call assert_false(filereadable(marker), 'checks do not source BASH_ENV')
  let $BASH_ENV = previous_bash_env

  call s:open('ambiguous.sh', ['echo ok'], 'sh')
  call assert_equal(0, kickstart#check(), 'plain .sh is not necessarily Bash')
  let b:kickstart_shell = 'bash'
  call assert_equal(0, s:check().status)
  call s:open('posix.bash', ['#!/bin/sh', 'echo ok'], 'sh')
  call assert_equal(0, kickstart#check(), 'explicit non-Bash shebang wins over extension')
  call s:open('misleading.sh', ['#!/bin/sh # bash', 'echo ok'], 'sh')
  call assert_equal(0, kickstart#check(), 'bash in an argument/comment is not a Bash interpreter')
  call s:open('env-split.sh', ['#!/usr/bin/env -S bash -e', 'echo ok'], 'sh')
  call assert_equal(0, s:check().status)
  call s:open('explicit.bash', ['echo ok'], 'sh')
  call assert_equal(0, s:check().status)

  " Filetype-specific options must undo cleanly on a filetype change.
  setfiletype python
  setlocal filetype=python
  call assert_equal(4, &l:shiftwidth)
  setlocal filetype=text
  call assert_false(exists('b:did_kickstart_python'))
  call assert_equal(&g:shiftwidth, &l:shiftwidth)

  " Use a slow external checker to exercise cancellation and stale results.
  let slow = s:temp . '/slow.py'
  call writefile(['import time', 'time.sleep(0.3)', 'print("obsolete")'], slow)
  let py = exepath('python3')
  call s:open('stale.py', ['value = 1'], 'python')
  let job = kickstart#check_with([py, '-I', slow], '%m')
  call setline(1, 'value = 2')
  sleep 500m
  call assert_false(exists('b:kickstart_last_check'), 'changed buffer must not receive old diagnostics')
  write
  let job = kickstart#check_with([py, '-I', slow], '%m')
  call kickstart#stop()
  sleep 100m
  call assert_false(exists('b:kickstart_last_check'), 'cancelled job must not publish diagnostics')
  let source_window = win_getid()
  let source_buffer = bufnr('%')
  let g:kickstart_open_diagnostics = 1
  let job = kickstart#check_with([py, '-I', slow], '%m')
  vnew
  let other_window = win_getid()
  sleep 500m
  call assert_equal(other_window, win_getid(), 'background check cannot steal another window focus')
  call assert_true(!empty(getbufvar(source_buffer, 'kickstart_last_check', {})))
  close
  call assert_equal(source_window, win_getid())
  let g:kickstart_open_diagnostics = 0
  let job = kickstart#check_with([py, '-I', slow], '%m')
  let result = s:check()
  sleep 400m
  call assert_equal(0, b:kickstart_last_check.status, 'replaced checker must not overwrite newer results')

  let crash = s:temp . '/crash.py'
  call writefile(['import sys', 'sys.exit(7)'], crash)
  call kickstart#check_with([py, '-I', crash], '%m')
  let result = s:wait()
  call assert_equal(7, result.status)
  call assert_match('no diagnostic output', get(get(result.items, 0, {}), 'text', ''))

  " Search is literal, bounded, excludes environments, and skips symlinks.
  let searchroot = s:temp . '/search'
  call mkdir(searchroot . '/.venv', 'p')
  call writefile(['needle.* twice needle.*', 'other'], searchroot . '/one.txt')
  call writefile(['needle.*'], searchroot . '/.venv/ignored.txt')
  call writefile(['needle.*'], searchroot . '/two.txt')
  call writefile(["needle.*\n"], searchroot . '/binary')
  if !has('win32')
    call s:wait_job(job_start(['ln', '-s', searchroot . '/one.txt', searchroot . '/link.txt'],
          \ {'in_io': 'null', 'out_io': 'null', 'err_io': 'null'}))
    call s:wait_job(job_start(['ln', '-s', searchroot, searchroot . '/loop'],
          \ {'in_io': 'null', 'out_io': 'null', 'err_io': 'null'}))
  endif
  let cwd = getcwd()
  execute 'lcd ' . fnameescape(searchroot)
  " Drive the real popup filter, including selection, cancellation and resume.
  call assert_match('picker#open', maparg(' sf', 'n'))
  let popup = picker#open('Files')
  let Filter = popup_getoptions(popup).filter
  call Filter(popup, 't')
  call Filter(popup, 'w')
  call assert_equal(['two.txt'], getbufline(winbufnr(popup), 1, '$'))
  call Filter(popup, "\<CR>")
  call assert_equal('two.txt', expand('%:t'))
  let popup = picker#resume()
  call assert_equal(['two.txt'], getbufline(winbufnr(popup), 1, '$'))
  call popup_close(popup, -1)
  for kind in ['Commands', 'Help', 'Config', 'Recent', 'Keymaps', 'Pickers',
        \ 'Lines', 'Open lines', 'Buffers', 'Diagnostics', 'Symbols']
    call popup_close(picker#open(kind), -1)
  endfor
  let popup = picker#open('Grep', 'needle.*')
  call assert_equal(2, len(getbufline(winbufnr(popup), 1, '$')))
  call popup_close(popup, -1)
  let found = kickstart#search('needle.*')
  call assert_equal(2, len(found.items))
  call assert_equal(0, found.limited)
  call assert_equal(searchroot, getcwd())
  let g:kickstart_open_diagnostics = 1
  let source_window = win_getid()
  call kickstart#search('needle.*')
  call assert_equal(source_window, win_getid(), 'search preserves source focus')
  call assert_true(getqflist({'winid': 0}).winid > 0)
  cclose
  let g:kickstart_open_diagnostics = 0
  let g:kickstart_search_max_results = 1
  let found = kickstart#search('needle.*')
  call assert_equal(1, len(found.items))
  call assert_equal(1, found.limited)
  unlet g:kickstart_search_max_results
  call assert_equal([], kickstart#search('no matches here').items)
  let g:kickstart_search_max_files = 1
  call assert_true(kickstart#search('needle.*').limited)
  unlet g:kickstart_search_max_files
  call mkdir(searchroot . '/deep', 'p')
  call writefile(['needle.*'], searchroot . '/deep/hidden.txt')
  let g:kickstart_search_max_depth = 0
  call assert_true(kickstart#search('needle.*').limited)
  unlet g:kickstart_search_max_depth
  let wide = s:temp . '/wide'
  for n in range(20)
    call mkdir(wide . '/' . n, 'p')
    call writefile(['needle'], wide . '/' . n . '/item')
  endfor
  execute 'lcd ' . fnameescape(wide)
  let g:kickstart_search_max_entries = 5
  let found = kickstart#search('needle')
  call assert_true(found.limited, 'wide root hits enumeration budget')
  call assert_equal(0, found.scanned, 'wide root exhausts budget before descent')
  unlet g:kickstart_search_max_entries
  execute 'lcd ' . fnameescape(cwd)

  call s:open('snippet.py', [''], 'python')
  Snippet function
  call assert_equal(['def function_name():', '    pass'], getline(1, '$'))
  doautocmd User LspAttached
  call assert_match('LspRename', maparg('grn', 'n'))
  doautocmd User LspDetached
  call assert_equal('', maparg('grn', 'n'))
  let popup = picker#open('Shortcuts')
  call assert_true(len(getbufline(winbufnr(popup), 1, '$')) > 3)
  call popup_close(popup, -1)
  call s:open('edit.py', ['alpha'], 'python')
  call cursor(1, 1)
  call feedkeys("saiw)", 'xt')
  call assert_equal('(alpha)', getline(1), 'surround motion')
  call cursor(1, 3)
  call feedkeys("sr)[", 'xt')
  call assert_equal('[alpha]', getline(1), 'replace surround')
  call feedkeys("sd[", 'xt')
  call assert_equal('alpha', getline(1), 'delete surround')
  if executable('ruff')
    call setline(1, 'x=[1,2]')
    Format
    call assert_equal('x = [1, 2]', getline(1))
    call setline(1, 'if :')
    Format
    call assert_equal('if :', getline(1), 'failed formatting preserves source')
  endif
  if executable('shfmt')
    call s:open('edit.bash', ['#!/usr/bin/env bash', 'if true;then echo ok;fi'], 'sh')
    Format
    call assert_equal(['#!/usr/bin/env bash', 'if true; then echo ok; fi'], getline(1, '$'))
  endif
  if executable('git')
    let repo = s:temp . '/git space'
    call mkdir(repo, 'p')
    call s:wait_job(job_start(['git', 'init', '-q', repo]))
    let gitfile = s:open('git space/file [x].txt', ['a', 'b'], 'text')
    call s:wait_job(job_start(['git', '-C', repo, 'add', '--', 'file [x].txt']))
    call setline(2, 'changed')
    write
    let deadline = reltime()
    while empty(get(b:, 'ksgit_hunks', [])) && reltimefloat(reltime(deadline)) < 3
      sleep 10m
    endwhile
    call assert_equal([2], map(copy(get(b:, 'ksgit_hunks', [])), 'v:val.lnum'))
    call cursor(1, 1)
    call ksgit#jump(1)
    call assert_equal(2, line('.'))
  endif

  " Real terminal execution and unittest discovery, not just argv inspection.
  if has('terminal')
    call s:open("run ' ; $() [x].py", ['raise SystemExit(3)'], 'python')
    call s:wait_terminal(kickstart#run(), 3)
    for shebang in ['#!/bin/bash -e', '#!/usr/bin/env -S bash -eu']
      call s:open('errexit.bash', [shebang, 'false', 'exit 42'], 'sh')
      call s:wait_terminal(kickstart#run(), 1)
    endfor
    call s:open('unsupported.bash', ['#!/bin/bash -O extglob', 'exit 42'], 'sh')
    call assert_equal(0, kickstart#run(), 'unsupported shebang options refuse execution')
    call s:open("run ' ; $() [x].bash", ['exit 4'], 'sh')
    call s:wait_terminal(kickstart#run(), 4)
    call s:open('test_sample.py', ['import unittest', 'class Example(unittest.TestCase):', '    def test_ok(self):', '        self.assertEqual(2 + 2, 4)'], 'python')
    let g:kickstart_test_start = s:temp
    let g:kickstart_test_pattern = 'test_sample.py'
    call s:wait_terminal(kickstart#test(), 0)
    " Different size invalidates Python's timestamp/size bytecode cache even
    " when these two test runs happen in the same filesystem timestamp tick.
    call setline(4, '        self.assertEqual(2 + 2, 999)')
    write
    call s:wait_terminal(kickstart#test(), 1)
  endif
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
endtry

if !empty(v:errors)
  call writefile(v:errors, s:temp . '/errors')
  cquit
endif
qa!
