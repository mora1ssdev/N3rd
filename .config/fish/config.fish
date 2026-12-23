set fish_greeting ""

# Only load the starship prompt if it is installed.
if type -q starship
    starship init fish | source
end

if status is-interactive
    # Commands to run in interactive sessions can go here
end
