if exists('b:did_kickstart_sh')
  finish
endif
let b:did_kickstart_sh = 1
setlocal expandtab shiftwidth=2 softtabstop=2 tabstop=8
setlocal complete=.,w,b,u
call kslanguage#indent()
let b:undo_ftplugin = get(b:, 'undo_ftplugin', '')
      \ . ' | setlocal expandtab< shiftwidth< softtabstop< tabstop< complete<'
      \ . ' | unlet! b:did_kickstart_sh'
