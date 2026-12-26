if status is-interactive
    # Commands to run in interactive sessions can go here
    starship init fish | source
end

# Pi
fish_add_path "/home/ratanshreshtha/.pi/agent/bin"

# Pi
fish_add_path "$HOME/.local/bin"
