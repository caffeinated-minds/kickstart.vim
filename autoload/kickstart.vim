" Editor integration uses argv lists, never shell-built command strings.
let s:root = fnamemodify(resolve(expand('<sfile>:p')), ':h:h')
let s:checks = {}

function! s:message(text, ...) abort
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
      return {'ok': 0, 'output': 'probe timed out'}
    endif
    let lines = filereadable(out) ? readfile(out) : []
    return {'ok': job_status(job) !=# 'fail' && get(job_info(job), 'exitval', -1) == 0,
          \ 'output': get(lines, 0, '')}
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
          \ (first !~# '^#!' && expand('%:e') ==# 'bash')))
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
  if &filetype ==# 'python'
    return {'file': file, 'language': 'python'}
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
  elseif a:context.parser ==# 'bash'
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
  " External language extensions supply an errorformat, not executable Vim text.
  return getqflist({'lines': a:stdout + a:stderr,
        \ 'efm': a:context.parser}).items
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
    let win = win_id2win(a:context.win)
    if !win || winbufnr(win) != a:context.buf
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
        wincmd p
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
  call kickstart#stop()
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

function! kickstart#check() abort
  try
    let target = s:target()
    let interpreter = s:interpreter(target.language, 0)
    let argv = target.language ==# 'bash'
          \ ? interpreter.argv + ['--noprofile', '--norc', '-n', '--', target.file]
          \ : interpreter.argv + ['-I', '-S', s:root . '/tools/check_python.py', target.file]
    return s:start_check(target, argv, target.language)
  catch
    return s:message(v:exception)
  endtry
endfunction

" Small extension point: the caller provides a complete argv and errorformat.
" The same saved-file, cancellation, and location-list behaviour is reused.
function! kickstart#check_with(argv, errorformat) abort
  try
    if !has('job')
      throw 'Vim needs +job for language commands'
    endif
    if &buftype !=# '' || &modified || !filereadable(expand('%:p'))
      throw 'Open and save a readable source file first'
    endif
    return s:start_check({'file': expand('%:p')}, s:argv(a:argv), a:errorformat)
  catch
    return s:message(v:exception)
  endtry
endfunction

function! kickstart#stop() abort
  let key = string(bufnr('%'))
  if has_key(s:checks, key)
    let context = remove(s:checks, key)
    let context.cancelled = 1
    call job_stop(context.job, 'kill')
    echomsg 'kickstart: check cancelled'
  endif
endfunction

function! kickstart#shutdown() abort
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

function! kickstart#run() abort
  try
    let target = s:target()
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

function! kickstart#test() abort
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

function! kickstart#health() abort
  let lines = ['kickstart.vim 1.0.0', 'Vim: ' . v:versionlong,
        \ 'Runtime: ' . s:root, 'Working directory: ' . getcwd(),
        \ 'Standard Vim runtime: ' . $VIMRUNTIME,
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

" Bounded, literal search. No subprocess, recursive glob, or hidden cwd changes.
function! s:count_entry(budget, name) abort
  if a:budget.left == 0
    let a:budget.limited = 1
    return -1
  endif
  let a:budget.left -= 1
  return 1
endfunction

function! kickstart#search(text) abort
  if empty(a:text) || a:text =~# '[\r\n]'
    return s:message('Search needs a nonempty, single-line literal string')
  endif
  let root = getcwd()
  let result = kickstart#scan(root, a:text)
  let [items, limited, scanned, skipped] = [result.items, result.limited, result.scanned, result.skipped]
  let title = 'Search: ' . a:text . ' in ' . root . (limited ? ' [LIMIT REACHED]' : '')
  call setqflist([], ' ', {'title': title, 'items': items})
  echomsg printf('kickstart: %d matching lines; %d files examined; %d excluded/skipped%s',
        \ len(items), scanned, skipped, limited ? '; LIMIT REACHED — narrow the working directory' : '')
  if !empty(items) && get(g:, 'kickstart_open_diagnostics', 1)
    copen
    wincmd p
  endif
  return result
endfunction

" An empty needle requests filenames only and avoids reading file contents.
function! kickstart#scan(root, text) abort
  let root = a:root
  let queue = [[root, 0]]
  let excluded = get(g:, 'kickstart_search_exclude',
        \ ['.git', '.venv', 'venv', '__pycache__', 'node_modules', 'target',
        \ 'dist', 'build', '.tox', '.pytest_cache', '.mypy_cache', '.ruff_cache'])
  let maxfiles = max([1, get(g:, 'kickstart_search_max_files', 2000)])
  let maxresults = max([1, get(g:, 'kickstart_search_max_results', 500)])
  if empty(a:text)
    let maxresults = maxfiles
  endif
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
      let file = directory . '/' . name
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
      if empty(a:text)
        call add(items, {'filename': file, 'text': strpart(file, strlen(root) + 1)})
        continue
      endif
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

function! kickstart#format() abort
  if !&modifiable || &buftype !=# ''
    return s:message('Format needs an editable source buffer')
  endif
  if &filetype ==# 'python'
    let tool = 'ruff'
    let command = 'ruff format --isolated --stdin-filename source.py -'
  elseif index(['sh', 'bash'], &filetype) >= 0 && s:is_bash()
    let tool = 'shfmt'
    let command = 'shfmt -ln bash -i ' . (&expandtab ? shiftwidth() : 0)
  else
    return s:message('Format supports Python and Bash buffers')
  endif
  if !executable(tool)
    return s:message('Formatting requires optional ' . tool . '; use Vim = for indentation')
  endif
  " The command contains only fixed words and a numeric indentation width.
  let output = systemlist(command, getline(1, '$'))
  if v:shell_error
    return s:message('Formatter failed: ' . join(output[:2], ' '))
  endif
  if empty(output)
    let output = ['']
  endif
  if output ==# getline(1, '$')
    return
  endif
  let view = winsaveview()
  call setline(1, output)
  if line('$') > len(output)
    undojoin
    call deletebufline(bufnr(), len(output) + 1, '$')
  endif
  call winrestview(view)
endfunction
