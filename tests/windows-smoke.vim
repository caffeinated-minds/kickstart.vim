" Run inside native Windows Vim after loading the project vimrc and overrides.
" No terminal execution here: use doc/windows.md for the interactive follow-up.
let s:temp = tempname() . ' windows space'
let s:errors_before = len(v:errors)
let s:open_before = get(g:, 'kickstart_open_diagnostics', 1)
let g:kickstart_open_diagnostics = 0
call mkdir(s:temp, 'p')
tabnew
let s:tab = tabpagenr()

function! s:smoke_check(name, lines, ft, status) abort
  let file = s:temp . '/' . a:name
  call writefile(a:lines, file)
  execute 'edit! ' . fnameescape(file)
  execute 'setlocal filetype=' . a:ft
  let job = kickstart#check()
  call assert_equal(v:t_job, type(job), a:name . ': check should start')
  if type(job) != v:t_job
    return
  endif
  let started = reltime()
  while !exists('b:kickstart_last_check') && reltimefloat(reltime(started)) < 10.0
    sleep 10m
  endwhile
  let result = get(b:, 'kickstart_last_check', {'status': -999, 'items': []})
  call assert_equal(a:status, result.status, a:name)
  if a:status != 0
    call assert_true(!empty(result.items), a:name . ': expected diagnostic locations')
  endif
endfunction

try
  call kickstart#health()
  call s:smoke_check('sample.py', ['value = 1', 'if True', '    pass'], 'python', 1)
  call s:smoke_check('sample.py', ['value = 1', 'if True:', '    pass'], 'python', 0)
  call s:smoke_check('sample.bash', ['#!/usr/bin/env bash', 'if true; then'], 'sh', 2)
  call s:smoke_check('sample.bash', ['#!/usr/bin/env bash', 'echo ok'], 'sh', 0)
catch
  call add(v:errors, v:exception . ' at ' . v:throwpoint)
finally
  call kickstart#stop()
  tabclose!
  " The smoke test creates only its own source buffers, all in this directory.
  for info in getbufinfo()
    if stridx(info.name, s:temp) == 0
      execute 'bwipeout! ' . info.bufnr
    endif
  endfor
  call delete(s:temp, 'rf')
  let g:kickstart_open_diagnostics = s:open_before
endtry

let s:failures = v:errors[s:errors_before :]
if empty(s:failures)
  echomsg 'kickstart Windows smoke: PASS (interactive terminal checks still required)'
else
  echohl ErrorMsg
  echomsg 'kickstart Windows smoke: FAIL'
  for failure in s:failures
    echomsg failure
  endfor
  echohl None
endif
