" vim:tabstop=2:shiftwidth=2:expandtab:textwidth=99
" Vimwiki support for having your wiki directory as a git repo.

" We add to the vimwiki group
augroup vimwiki
  " Make sure this window's working dir is the wiki repo dir whenever home.md is opened
  au! BufRead ~/vimwiki/index.md lcd ~/vimwiki
  " Also do a git pull whenever home.md is opened
  au BufRead ~/vimwiki/index.md :silent !git pull
  " After writing to any file in the wiki dir, add all files in the repo, commit and push
  au! BufWritePost ~/vimwiki/* call s:GitSync()
augroup END

" Async add/commit/push. Saves made while a sync is running are queued; since each sync does
" `git add .`, any number of queued saves collapse into one follow-up run.
let s:running = 0
let s:pending = 0
let s:output = []

function! s:GitSync() abort
  if s:running
    let s:pending = 1
    return
  endif
  let s:running = 1
  let s:pending = 0
  let s:output = []
  let l:cmd = 'git add . && (git diff --cached --quiet || git commit -m "Autocommit and push") && git push'
  call job_start(['sh', '-c', l:cmd], {
        \ 'cwd': expand('~/vimwiki'),
        \ 'out_cb': function('s:OnOutput'),
        \ 'err_cb': function('s:OnOutput'),
        \ 'exit_cb': function('s:OnExit'),
        \ })
endfunction

function! s:OnOutput(channel, msg) abort
  call add(s:output, a:msg)
endfunction

function! s:OnExit(job, status) abort
  let s:running = 0
  if a:status != 0
    echohl ErrorMsg
    echomsg 'vimwiki-git: sync failed (exit ' . a:status . ')'
    for l:line in s:output
      echomsg '  ' . l:line
    endfor
    echohl None
  endif
  if s:pending
    call s:GitSync()
  endif
endfunction

