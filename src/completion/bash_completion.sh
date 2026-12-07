# bash completion for venvman. Candidates come from `bin/venvman __complete`.
_venvman_shell_completion() {
    local cur="${COMP_WORDS[COMP_CWORD]}" candidates
    local IFS=$'\n'  # split candidates on newlines (no mapfile in macOS's bash 3.2)

    candidates=$("${VENVMAN_SRC_DIR}/bin/venvman" __complete "${COMP_WORDS[@]:1:COMP_CWORD-1}")

    if [ "$candidates" = "__dirs__" ]; then
        compopt -o filenames 2> /dev/null
        # shellcheck disable=SC2207
        COMPREPLY=($(compgen -d -- "$cur"))
    else
        # shellcheck disable=SC2207
        COMPREPLY=($(compgen -W "$candidates" -- "$cur"))
    fi
}

complete -F _venvman_shell_completion venvman
