if exists('g:loaded_fern_symlink')
  finish
endif
let g:loaded_fern_symlink = 1

if !get(g:, 'fern_symlink_disable_startup')
  augroup fern-symlink-internal
    autocmd!
    autocmd VimEnter * ++once call fern_symlink#init()
  augroup END
endif
