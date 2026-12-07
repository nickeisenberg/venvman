# Paths used by venvman. Sourced by main.sh (your shell) and by bin/venvman.
# Only VENVMAN_ROOT_DIR is configurable; everything else lives under it.

export VENVMAN_ROOT_DIR="${VENVMAN_ROOT_DIR:-${HOME}/.venvman}"

export VENVMAN_SRC_DIR="${VENVMAN_ROOT_DIR}/venvman/src"
export VENVMAN_ENVS_DIR="${VENVMAN_ROOT_DIR}/envs"
export VENVMAN_PYTHON_BUILDS_DIR="${VENVMAN_ROOT_DIR}/builds"
export VENVMAN_CPYTHON_REPO_DIR="${VENVMAN_ROOT_DIR}/cpython"
export VENVMAN_CPYTHON_REMOTE_URL="https://github.com/python/cpython.git"
