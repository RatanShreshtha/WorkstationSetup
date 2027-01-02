# Managed by WorkstationSetup: a run replaces this file.
# Shortcuts for typing only. Scripts still get the standard commands, and
# `command ls` runs the original.

# Exported, so git and other programs open Neovim too.
if command -q nvim
    set -gx EDITOR nvim
    set -gx VISUAL nvim
end

if status is-interactive
    command -q nvim; and alias vi nvim
    command -q nvim; and alias vim nvim
    command -q lsd; and alias ls lsd
    command -q lsd; and alias tree 'lsd --tree'
    command -q bat; and alias cat 'bat --paging=never'
    command -q dust; and alias du dust
    command -q duf; and alias df duf
    command -q btop; and alias top btop

    # git. Abbreviations expand as you type, so you see the real command
    # before running it. `abbr` lists them all.
    abbr -a g git
    command -q lazygit; and abbr -a lg lazygit
    abbr -a gst git status --short --branch
    abbr -a ga git add
    abbr -a gap git add --patch
    abbr -a gd git diff
    abbr -a gds git diff --staged
    abbr -a gc git commit
    abbr -a gcm git commit -m
    abbr -a gca git commit --amend
    abbr -a gsw git switch
    abbr -a gswc git switch --create
    abbr -a gb git branch
    abbr -a gf git fetch --prune
    abbr -a gpl git pull --ff-only
    abbr -a gp git push
    abbr -a gpu git push --set-upstream origin HEAD
    abbr -a gpf git push --force-with-lease
    abbr -a gl git log --oneline --graph --decorate
    abbr -a grb git rebase
    abbr -a grbc git rebase --continue
    abbr -a grba git rebase --abort
    abbr -a grs git restore
    abbr -a grst git restore --staged
    abbr -a gsta git stash push
    abbr -a gstp git stash pop
end
