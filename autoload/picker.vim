" A popup holds display labels. Selection always uses the original item.
let s:kinds = ['Files', 'Grep', 'Buffers', 'Lines', 'Open lines', 'Diagnostics',
      \ 'Recent', 'Help', 'Commands', 'Keymaps', 'Config', 'Symbols', 'Tags']
let s:root = fnamemodify(resolve(expand('<sfile>:p')), ':h:h')
let s:last = {}

function! s:labels(strings) abort
  return map(a:strings, {_, value -> {'text': value}})
endfunction

function! s:source(state) abort
  let kind = a:state.kind
  if index(['Files', 'Config', 'Grep'], kind) >= 0
    if kind ==# 'Grep' && empty(a:state.query)
      return []
    endif
    let scan = kickstart#scan(kind ==# 'Config' ? s:root : getcwd(),
          \ kind ==# 'Grep' ? a:state.query : '')
    let a:state.limited = scan.limited
    if kind ==# 'Grep'
      for item in scan.items
        let item.text = printf('%s:%d  %s', fnamemodify(item.filename, ':.'), item.lnum, item.text)
      endfor
    endif
    return scan.items
  elseif kind ==# 'Tags'
    return map(taglist('.'), {_, tag -> {'tag': tag.name, 'text': tag.name . '  ' . tag.filename}})
  elseif kind ==# 'Buffers'
    return map(getbufinfo({'buflisted': 1}), {_, b -> {'bufnr': b.bufnr,
          \ 'text': printf('%d  %s', b.bufnr, empty(b.name) ? '[No Name]' : fnamemodify(b.name, ':.'))}})
  elseif kind ==# 'Recent'
    return map(filter(copy(v:oldfiles), 'filereadable(v:val)'), {_, f -> {'filename': f, 'text': f}})
  elseif kind ==# 'Help' || kind ==# 'Commands'
    return s:labels(getcompletion('', kind ==# 'Help' ? 'help' : 'command'))
  elseif kind ==# 'Shortcuts'
    let shortcuts = []
    for binding in maplist()
      let lhs = get(binding, 'lhsraw', '')
      if binding.mode ==# 'n' && stridx(lhs, g:mapleader) == 0 && lhs !=# g:mapleader
        call add(shortcuts, {'keys': lhs, 'text': strpart(lhs, strlen(g:mapleader)) . '   ' . binding.rhs})
      endif
    endfor
    return shortcuts
  elseif kind ==# 'Keymaps'
    return s:labels(split(execute('map'), "\n"))
  elseif kind ==# 'Pickers'
    return s:labels(copy(s:kinds))
  elseif kind ==# 'Diagnostics'
    let results = filter(getloclist(0), 'v:val.valid && v:val.bufnr > 0')
    for item in results
      let item.text = printf('%s:%d  %s', bufname(item.bufnr), item.lnum, item.text)
    endfor
    return results
  endif
  let results = []
  let buffers = kind ==# 'Open lines' ? getbufinfo({'buflisted': 1}) : getbufinfo(bufnr())
  for buf in buffers
    if !buf.loaded
      continue
    endif
    let lnum = 0
    for line in getbufline(buf.bufnr, 1, '$')
      let lnum += 1
      if kind ==# 'Symbols' && line !~# '^\s*\(\%(async \)\?def \|class \|function \|\h\w*\s*()\)'
        continue
      endif
      call add(results, {'text': printf('%s%d  %s', kind ==# 'Open lines' ?
            \ fnamemodify(buf.name, ':.') . ':' : '', lnum, line), 'bufnr': buf.bufnr, 'lnum': lnum})
    endfor
  endfor
  return results
endfunction

function! s:refresh(state, id) abort
  if a:state.kind ==# 'Grep'
    let matches = s:source(a:state)
  elseif empty(a:state.query)
    let matches = a:state.source
  else
    let matches = matchfuzzy(a:state.source, a:state.query, {'key': 'text'})
  endif
  let a:state.visible = matches[:499]
  call popup_settext(a:id, empty(matches) ? ['(no matches)'] : map(copy(a:state.visible), 'v:val.text'))
  call popup_setoptions(a:id, {'title': printf(' %s > %s  [%d%s]%s ', a:state.kind,
        \ a:state.query, len(matches), len(matches) > 500 ? ', showing 500' : '',
        \ a:state.limited ? ' search limit' : '')})
  call win_execute(a:id, 'normal! gg')
endfunction

function! s:pending(state, id, ...) abort
  if has_key(a:state, 'timer')
    call timer_stop(remove(a:state, 'timer'))
    call s:refresh(a:state, a:id)
  endif
endfunction

function! s:preview(state, id) abort
  let row = getcurpos(a:id)[1] - 1
  if row < 0 || row >= len(a:state.visible)
    return
  endif
  let item = a:state.visible[row]
  let first = max([1, get(item, 'lnum', 1) - 3])
  if has_key(item, 'bufnr') && bufloaded(item.bufnr)
    let lines = getbufline(item.bufnr, first, first + 8)
  elseif has_key(item, 'filename') && filereadable(item.filename) && getfsize(item.filename) <= 1048576
    let lines = readfile(item.filename, '', first + 8)[first - 1 :]
  else
    let lines = [item.text]
  endif
  call popup_notification(empty(lines) ? ['(empty)'] : lines,
        \ {'time': 3500, 'maxwidth': max([1, &columns - 6]), 'wrap': 0, 'zindex': 220})
endfunction

function! s:filter(state, id, key) abort
  if index(["\<Esc>", "\<C-C>"], a:key) >= 0
    call popup_close(a:id, -1)
  elseif index(["\<Down>", "\<C-N>", "\<Up>", "\<C-P>", "\<CR>"], a:key) >= 0
    call s:pending(a:state, a:id)
    return popup_filter_menu(a:id, a:key ==# "\<C-N>" ? "\<Down>" :
          \ a:key ==# "\<C-P>" ? "\<Up>" : a:key)
  elseif a:key ==# "\<C-L>"
    call s:pending(a:state, a:id)
    call s:preview(a:state, a:id)
  else
    if index(["\<BS>", "\<C-H>", "\<Del>"], a:key) >= 0
      let a:state.query = substitute(a:state.query, '.$', '', '')
    elseif a:key ==# "\<C-U>"
      let a:state.query = ''
    elseif strchars(a:key) == 1 && a:key =~# '[[:print:]]'
      let a:state.query .= a:key
    else
      return 1
    endif
    if a:state.kind ==# 'Grep'
      call timer_stop(get(a:state, 'timer', -1))
      let a:state.timer = timer_start(180, function('s:pending', [a:state, a:id]))
      call popup_setoptions(a:id, {'title': ' Grep > ' . a:state.query . ' '})
    else
      call s:refresh(a:state, a:id)
    endif
  endif
  return 1
endfunction

function! s:select(state, id, choice) abort
  call timer_stop(get(a:state, 'timer', -1))
  let s:last = {'kind': a:state.kind, 'query': a:state.query}
  if a:choice < 1 || a:choice > len(a:state.visible)
    return
  endif
  let item = a:state.visible[a:choice - 1]
  if has_key(item, 'filename')
    execute 'edit ' . fnameescape(item.filename)
  elseif has_key(item, 'bufnr')
    execute 'buffer ' . item.bufnr
  elseif has_key(item, 'keys')
    call feedkeys(item.keys, 'm')
  elseif has_key(item, 'tag')
    execute 'tag ' . fnameescape(item.tag)
  elseif a:state.kind ==# 'Pickers'
    call picker#open(item.text)
  elseif a:state.kind ==# 'Help'
    execute 'help ' . escape(item.text, ' |')
  elseif a:state.kind ==# 'Commands'
    call feedkeys(':' . item.text . ' ', 'n')
  else
    echo item.text
  endif
  if get(item, 'lnum', 0) > 0
    call cursor(item.lnum, max([1, get(item, 'col', 1)]))
    normal! zv
  endif
endfunction

function! picker#open(kind, ...) abort
  let state = {'kind': a:kind, 'query': get(a:, 1, ''), 'limited': 0}
  if state.query =~# '[\r\n]'
    echo 'Select text on one line to search'
    return
  endif
  let state.source = a:kind ==# 'Grep' ? [] : s:source(state)
  let id = popup_menu([''], {'filter': function('s:filter', [state]),
        \ 'callback': function('s:select', [state]), 'mapping': 0,
        \ 'minwidth': min([60, &columns - 4]), 'maxwidth': max([1, &columns - 4]),
        \ 'maxheight': max([3, &lines / 2]), 'wrap': 0})
  call s:refresh(state, id)
  return id
endfunction

function! picker#resume() abort
  return picker#open(get(s:last, 'kind', 'Files'), get(s:last, 'query', ''))
endfunction
