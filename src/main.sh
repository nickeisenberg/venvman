# Entry point: source this file from your shell's rc file (bash or zsh).

export VENVMAN_ROOT_DIR="${VENVMAN_ROOT_DIR:-${HOME}/.venvman}"

# shellcheck disable=SC1091
. "${VENVMAN_ROOT_DIR}/venvman/src/variables.sh"
# shellcheck disable=SC1091
. "${VENVMAN_SRC_DIR}/venvman.sh"
# shellcheck disable=SC1091
. "${VENVMAN_SRC_DIR}/completion/completion.sh"
