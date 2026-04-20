" fern-symlink: decorate symbolic-link entries in vim-fern with
" a "-> target" suffix and a dedicated highlight group.
"
" Config:
"   g:fern_symlink#show_target      " 1: append " -> <target>" (default 1)
"   g:fern_symlink#arrow            " arrow text (default ' -> ')
"   g:fern_symlink#target_modifier  " fnamemodify() modifier (default ':~')

let g:fern_symlink#show_target     = get(g:, 'fern_symlink#show_target', 1)
let g:fern_symlink#arrow           = get(g:, 'fern_symlink#arrow', ' -> ')
let g:fern_symlink#target_modifier = get(g:, 'fern_symlink#target_modifier', ':~')

let s:PROCESSING_VARNAME = 'fern_symlink_processing'

function! fern_symlink#init() abort
  if exists('s:ready')
    return
  endif
  let s:ready = 1
  call fern#hook#add('viewer:highlight', function('s:on_highlight'))
  call fern#hook#add('viewer:syntax',    function('s:on_syntax'))
  call fern#hook#add('viewer:redraw',    function('s:on_redraw'))
endfunction

function! s:on_highlight(...) abort
  highlight default link FernSymlinkArrow  Comment
  highlight default link FernSymlinkTarget Comment
endfunction

function! s:on_syntax(...) abort
  execute printf(
        \ 'syntax match FernSymlinkArrow /%s/ contained containedin=FernLeafText,FernBranchText nextgroup=FernSymlinkTarget',
        \ escape(g:fern_symlink#arrow, '/\^$.*~[]')
        \)
  " 排除 U+001F: fern 以它作为 label/badge 分隔符并 conceal 隐藏,
  " 若我们把它一起吃掉, FernBadgeSep 就匹配不到, 终端上会露出一个控制字符.
  syntax match FernSymlinkTarget /[^\x1f]\+/ contained
endfunction

function! s:on_redraw(helper) abort
  if a:helper.fern.scheme !=# 'file' || !g:fern_symlink#show_target
    return
  endif
  let bufnr = a:helper.bufnr
  if getbufvar(bufnr, s:PROCESSING_VARNAME, 0)
    return
  endif
  let changed = 0
  for node in a:helper.fern.visible_nodes
    if !has_key(node, '_path') || empty(node._path) || get(node, '_fern_symlink_done', 0)
      continue
    endif
    if getftype(node._path) ==# 'link'
      let target = resolve(node._path)
      let node.label = node.label
            \ . g:fern_symlink#arrow
            \ . fnamemodify(target, g:fern_symlink#target_modifier)
      let node._fern_symlink_done = 1
      let changed = 1
    endif
  endfor
  if !changed
    return
  endif
  call setbufvar(bufnr, s:PROCESSING_VARNAME, 1)
  call a:helper.async.redraw()
        \.finally({ -> setbufvar(bufnr, s:PROCESSING_VARNAME, 0) })
endfunction
