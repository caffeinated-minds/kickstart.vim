" Optional yegappan/lsp bridge. The base runtime needs no server or plugin.
function! kslanguage#servers() abort
  let servers = []
  for [tool, types, args] in [['pylsp', ['python'], []],
        \ ['bash-language-server', ['sh', 'bash'], ['start']]]
    if executable(tool)
      call add(servers, {'name': tool, 'path': exepath(tool), 'filetype': types, 'args': args})
    endif
  endfor
  if !empty(servers)
    call LspAddServer(servers)
  endif
endfunction

let s:bindings = {'grd': 'LspGotoDefinition', 'grD': 'LspGotoDeclaration',
      \ 'grr': 'LspShowReferences', 'gri': 'LspGotoImpl', 'grt': 'LspGotoTypeDef',
      \ 'grn': 'LspRename', 'gra': 'LspCodeAction', 'K': 'LspHover',
      \ 'gO': 'LspDocumentSymbol', 'gW': 'LspSymbolSearch', '[d': 'LspDiag prev',
      \ ']d': 'LspDiag next', '<leader>q': 'LspDiag show'}

function! kslanguage#bindings(attach) abort
  for [key, command] in items(s:bindings)
    if a:attach
      execute 'nnoremap <buffer> ' . key . ' <Cmd>' . command . '<CR>'
    elseif get(maparg(key, 'n', 0, 1), 'rhs', '') ==# '<Cmd>' . command . '<CR>'
      execute 'nunmap <buffer> ' . key
    endif
  endfor
endfunction

" Small editable templates. Each list is relative to the current indentation.
let s:templates = {
      \ 'python': {'main': ['def main():', '    pass', '', '', 'if __name__ == "__main__":', '    main()'],
      \            'function': ['def function_name():', '    pass'],
      \            'test': ['def test_example(self):', '    self.assertTrue(True)']},
      \ 'sh': {'main': ['main() {', '  :', '}', '', 'main "$@"'],
      \        'function': ['function_name() {', '  :', '}'],
      \        'loop': ['for item in "$@"; do', '  printf ''%s\n'' "$item"', 'done']}}
function! s:templates_for_buffer() abort
  return get(s:templates, &filetype ==# 'bash' ? 'sh' : &filetype, {})
endfunction

function! kslanguage#complete(prefix, line, pos) abort
  return filter(sort(keys(s:templates_for_buffer())), 'stridx(v:val, a:prefix) == 0')
endfunction

function! kslanguage#snippet(name) abort
  let template = get(s:templates_for_buffer(), a:name, [])
  if empty(template) || !&modifiable
    echo 'Use :Snippet followed by Tab in a Bash or Python buffer'
    return
  endif
  let prefix = matchstr(getline('.'), '^\s*')
  let lines = map(copy(template), 'empty(v:val) ? "" : prefix . v:val')
  if getline('.') =~# '^\s*$'
    call setline('.', lines[0])
    if len(lines) > 1
      undojoin
      call append('.', lines[1:])
    endif
  else
    call append('.', lines)
    normal! j
  endif
endfunction

function! kslanguage#indent() abort
  " Decide only when several lines agree. Ignore blank lines and unusual deltas.
  let votes = {}
  let tabs = 0
  let spaced = 0
  let previous = 0
  for line in getline(1, min([line('$'), 200]))
    if line =~# '^\s*$'
      continue
    endif
    let tabs += line =~# '^\t'
    let width = strlen(matchstr(line, '^ *'))
    let spaced += width > 0
    let delta = width - previous
    if index([2, 4, 8], delta) >= 0
      let votes[delta] = get(votes, delta, 0) + 1
    endif
    let previous = width
  endfor
  if tabs >= 2 && tabs > spaced
    setlocal noexpandtab shiftwidth=0 softtabstop=0
  elseif !empty(votes) && spaced > tabs
    let highest = max(values(votes))
    let winners = filter(keys(votes), 'votes[v:val] == highest')
    if highest >= 2 && len(winners) == 1
      let &l:shiftwidth = str2nr(winners[0])
      let &l:softtabstop = &l:shiftwidth
    endif
  endif
endfunction
