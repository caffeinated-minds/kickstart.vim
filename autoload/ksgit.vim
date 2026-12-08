" Git accepts separate argv elements, including a literal pathspec for the file.
function! s:command(file) abort
  return ['git', '--no-pager', '--literal-pathspecs', '-C', fnamemodify(a:file, ':h')]
endfunction

function! ksgit#action(action) abort
  let file = expand('%:p')
  if empty(file) || &buftype !=# '' || &modified || !executable('git')
    echo 'Git needs a saved file and git on PATH'
    return
  endif
  let name = fnamemodify(file, ':t')
  let actions = {
        \ 'stage': ['add', '-p'], 'unstage-or-reset': ['restore', '-p'],
        \ 'stage-file': ['add'], 'restore-file': ['restore'],
        \ 'preview': ['diff', '--no-ext-diff'], 'words': ['diff', '--no-ext-diff', '--word-diff'],
        \ 'head': ['diff', '--no-ext-diff', 'HEAD'],
        \ 'blame': ['blame', '-L', line('.') . ',+1']}
  if a:action ==# 'restore-file' && confirm('Discard unstaged changes to ' . name . '?', "&Discard\n&Cancel", 2) != 1
    return
  endif
  call term_start(s:command(file) + actions[a:action] + ['--', name],
        \ {'term_finish': 'open', 'exit_cb': function('s:after', [bufnr(), file])})
endfunction

function! s:after(buf, file, job, status) abort
  if bufexists(a:buf) && a:status == 0
    execute 'checktime ' . a:buf
    call ksgit#refresh(a:buf, a:file)
  endif
endfunction

function! ksgit#refresh(buf, file) abort
  if !executable('git') || empty(a:file) || !filereadable(a:file)
        \ || getbufvar(a:buf, '&buftype') !=# ''
    return
  endif
  let serial = getbufvar(a:buf, 'ksgit_serial', 0) + 1
  call setbufvar(a:buf, 'ksgit_serial', serial)
  let state = {'buf': a:buf, 'serial': serial, 'hunks': []}
  let argv = s:command(a:file) + ['diff', '--no-ext-diff', '--no-textconv', '--no-color',
        \ '--unified=0', '--', fnamemodify(a:file, ':t')]
  call job_start(argv, {'out_cb': function('s:hunk', [state]),
        \ 'close_cb': function('s:publish', [state]), 'err_io': 'null'})
endfunction

function! s:hunk(state, channel, line) abort
  let m = matchlist(a:line, '^@@ -\d\+\%(,\(\d\+\)\)\? +\(\d\+\)\%(,\(\d\+\)\)\? @@')
  if !empty(m)
    let kind = m[1] ==# '0' ? 'Add' : m[3] ==# '0' ? 'Delete' : 'Change'
    call add(a:state.hunks, {'bufnr': a:state.buf, 'lnum': max([1, str2nr(m[2])]),
          \ 'text': kind . ' ' . a:line, 'kind': kind})
  endif
endfunction

function! s:publish(state, channel) abort
  let buf = a:state.buf
  if !bufexists(buf) || getbufvar(buf, 'ksgit_serial', 0) != a:state.serial
    return
  endif
  call sign_unplace('kickstart_git', {'buffer': buf})
  for hunk in a:state.hunks
    call sign_place(0, 'kickstart_git', 'Kickstart' . hunk.kind, buf, {'lnum': hunk.lnum})
  endfor
  call setbufvar(buf, 'ksgit_hunks', a:state.hunks)
endfunction

function! ksgit#jump(direction) abort
  if &diff
    execute 'normal! ' . (a:direction > 0 ? ']c' : '[c')
    return
  endif
  let hunks = copy(get(b:, 'ksgit_hunks', []))
  for hunk in a:direction > 0 ? hunks : reverse(hunks)
    if (hunk.lnum - line('.')) * a:direction > 0
      call cursor(hunk.lnum, 1)
      return
    endif
  endfor
  echo 'No further saved Git hunks'
endfunction
