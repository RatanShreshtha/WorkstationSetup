if status is-interactive
    # Commands to run in interactive sessions can go here
    starship init fish | source

    # z and zi for jumping between directories
    command -q zoxide; and zoxide init fish | source

    # Ctrl-R history, Ctrl-T files, Alt-C directories
    command -q fzf; and fzf --fish | source
end

# Pi
fish_add_path "$HOME/.pi/agent/bin"

# pipx and other per-user tools
fish_add_path "$HOME/.local/bin"
