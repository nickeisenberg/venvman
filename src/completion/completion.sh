# shellcheck disable=SC1091
if [ -n "${ZSH_VERSION-}" ]; then
    . "${VENVMAN_SRC_DIR}/completion/zsh_completion.zsh"
elif [ -n "${BASH_VERSION-}" ]; then
    . "${VENVMAN_SRC_DIR}/completion/bash_completion.sh"
fi
