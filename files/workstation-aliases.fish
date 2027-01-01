# Managed by WorkstationSetup: a run replaces this file.
# Shortcuts for typing only. Scripts still get the standard commands, and
# `command ls` runs the original.
if status is-interactive
    command -q eza; and alias ls eza
    command -q bat; and alias cat 'bat --paging=never'
    command -q dust; and alias du dust
    command -q duf; and alias df duf
    command -q btop; and alias top btop
end
