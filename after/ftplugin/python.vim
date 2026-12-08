if exists('b:did_kickstart_python')
  finish
endif
let b:did_kickstart_python = 1
setlocal expandtab shiftwidth=4 softtabstop=4 tabstop=8
" Buffer words and filenames need neither +python3 nor an LSP.
setlocal complete=.,w,b,u
call kslanguage#indent()
let b:undo_ftplugin = get(b:, 'undo_ftplugin', '')
      \ . ' | setlocal expandtab< shiftwidth< softtabstop< tabstop< complete<'
      \ . ' | unlet! b:did_kickstart_python'
