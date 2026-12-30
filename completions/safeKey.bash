_safeKey() {
    local current=${COMP_WORDS[COMP_CWORD]} previous=${COMP_WORDS[COMP_CWORD-1]}
    if (( COMP_CWORD == 1 )); then
        COMPREPLY=($(compgen -W "show delete has list run skill" -- "$current"))
        return
    fi
    case ${COMP_WORDS[1]} in
        run)
            local index
            for (( index = 2; index < COMP_CWORD; index++ )); do
                if [[ ${COMP_WORDS[index]} == -- ]]; then
                    COMPREPLY=($(compgen -c -f -- "$current"))
                    return
                fi
            done
            if [[ $previous == --env-file ]]; then
                COMPREPLY=($(compgen -f -- "$current"))
            else
                COMPREPLY=($(compgen -W "--env-file --" -- "$current"))
            fi
            ;;
        skill)
            if (( COMP_CWORD == 2 )); then
                COMPREPLY=($(compgen -W "install show" -- "$current"))
            elif [[ ${COMP_WORDS[2]} == install ]]; then
                COMPREPLY=($(compgen -W "--claude --codex --pi --gemini" -- "$current"))
            fi
            ;;
        show|delete|has|list) ;;
        *) (( COMP_CWORD >= 3 )) && COMPREPLY=($(compgen -W "--prefix --allow-spaces" -- "$current")) ;;
    esac
}
complete -o filenames -F _safeKey safeKey
