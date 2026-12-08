let s:pairs = {'(': '()', ')': '()', '[': '[]', ']': '[]', '{': '{}', '}': '{}',
      \ '<': '<>', '>': '<>', '"': '""', "'": "''", '`': '``'}

function! s:pair() abort
  echo 'Delimiter: ( [ { < " '' or backtick'
  let key = getcharstr()
  return get(s:pairs, key, '')
endfunction

function! s:wrap(start, end, pair, remove) abort
  let [first, left] = a:start[1:2]
  let [last, right] = a:end[1:2]
  if first < 1 || last < first
    return
  endif
  let lines = getline(first, last)
  let left = min([left - 1, strlen(lines[0])])
  let right = min([right - 1, strlen(lines[-1])])
  let width = strlen(matchstr(strpart(lines[-1], right), '^.'))
  let lines[-1] = strpart(lines[-1], 0, right + (a:remove ? 0 : width))
        \ . strpart(a:pair, 1) . strpart(lines[-1], right + width)
  let lines[0] = strpart(lines[0], 0, left) . strpart(a:pair, 0, 1)
        \ . strpart(lines[0], left + a:remove)
  call setline(first, lines)
endfunction

function! surround#add(type, ...) abort
  if a:type ==# 'block' || a:type ==# "\<C-V>"
    echo 'Choose a character or line selection'
    return
  endif
  let pair = s:pair()
  if !empty(pair)
    call s:wrap(getpos(a:0 ? "'<" : "'["), getpos(a:0 ? "'>" : "']"), pair, 0)
  endif
endfunction

function! surround#change(replace) abort
  let old = s:pair()
  if empty(old)
    return
  endif
  let new = a:replace ? s:pair() : ''
  if a:replace && empty(new)
    return
  endif
  let view = winsaveview()
  call setpos("'<", [0, 0, 0, 0])
  execute "normal! va" . old[0] . "\<Esc>"
  if line("'<") > 0
    let start = getpos("'<")
    let end = getpos("'>")
    " Vim's quote objects can include whitespace beside the quotes.
    while start[2] < strlen(getline(start[1])) && getline(start[1])[start[2]-1] =~# '\s'
      let start[2] += 1
    endwhile
    while end[2] > 1 && getline(end[1])[end[2]-1] =~# '\s'
      let end[2] -= 1
    endwhile
    if getline(start[1])[start[2]-1] ==# old[0] && getline(end[1])[end[2]-1] ==# old[1]
      call s:wrap(start, end, new, 1)
    endif
  endif
  call winrestview(view)
endfunction
