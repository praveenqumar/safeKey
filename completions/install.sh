#!/bin/sh
completions_folder=$(cd "$(dirname "$0")" && pwd)
shell_name=$(basename "${SHELL:-}")

install_file() {
    mkdir -p "$(dirname "$2")" && rm -f "$2" && cp "$1" "$2" && echo "completion for $shell_name: $2"
}

writable_zsh_completion_folders() {
    zsh -ic 'print -l $fpath' 2>/dev/null | while read -r folder; do
        case "$folder" in
            */cache/*) continue ;;
            "$HOME"/*completions | "$HOME"/*site-functions) ;;
            *) continue ;;
        esac
        if [ -d "$folder" ] && [ -w "$folder" ]; then echo "$folder"; fi
    done
}

first_writable_zsh_completion_folder() {
    folders=$(writable_zsh_completion_folders)
    { echo "$folders" | grep /custom/; echo "$folders"; } | grep . | head -1
}

case "$shell_name" in
    zsh)
        folder=$(first_writable_zsh_completion_folder)
        if [ -z "$folder" ]; then
            folder="$HOME/.zsh/completions"
            echo "add this line to ~/.zshrc before compinit: fpath=($folder \$fpath)"
        fi
        install_file "$completions_folder/_safeKey" "$folder/_safeKey"
        ;;
    bash)
        install_file "$completions_folder/safeKey.bash" "${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions/safeKey"
        echo "bash loads it only if the bash-completion package is installed"
        ;;
    fish)
        install_file "$completions_folder/safeKey.fish" "${XDG_CONFIG_HOME:-$HOME/.config}/fish/completions/safeKey.fish"
        ;;
    *)
        echo "no tab completion for the shell '$shell_name'. Files for zsh, bash and fish are in $completions_folder"
        ;;
esac
