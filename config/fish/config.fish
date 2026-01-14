if status is-interactive # Commands to run in interactive sessions can go here

    # No greeting
    set fish_greeting

    # Fastfetch with custom logo
    fastfetch --logo ~/Pictures/gexz.png --logo-height 12 --logo-padding-right 2 --logo-type kitty

    # Use Oh My Posh
    if command -v oh-my-posh >/dev/null
        oh-my-posh init fish --config ~/.cache/oh-my-posh/themes/sonicboom_dark.omp.json | source
    end
    if test -f ~/.local/state/quickshell/user/generated/terminal/sequences.txt
        cat ~/.local/state/quickshell/user/generated/terminal/sequences.txt
    end

    # Aliases
    alias pamcan pacman
    alias ls 'eza --icons'
    alias clear "printf '\033[2J\033[3J\033[1;1H'"
    alias q 'qs -c ii'
    
end
