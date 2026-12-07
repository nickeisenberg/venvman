# zsh completion for venvman. Candidates come from `bin/venvman __complete`.
_venvman_shell_completion() {
    local -a candidates
    candidates=("${(@f)$("${VENVMAN_SRC_DIR}/bin/venvman" __complete "${(@)words[2,CURRENT-1]}")}")
    candidates=(${candidates:#})  # drop empty lines

    if [[ "${candidates[1]}" == "__dirs__" ]]; then
        _files -/
    elif (( ${#candidates} )); then
        compadd -a candidates
    fi
}

compdef _venvman_shell_completion venvman
