# The `venvman` shell function. Sourced into your shell (bash or zsh).
#
# `activate` and `site-packages` have to change the state of your current
# shell, so they run here. Every other command runs in bin/venvman.
#
# Everything here uses `local` so nothing leaks into your shell. Avoid
# variable names that zsh treats as special (path, status, ...).

venvman() {
    case "${1-}" in
        a | activate)
            shift
            _venvman_activate "$@"
            ;;
        sp | site-packages)
            shift
            _venvman_site_packages "$@"
            ;;
        *)
            "${VENVMAN_SRC_DIR}/bin/venvman" "$@"
            ;;
    esac
}


_venvman_usage_error() {
    echo "ERROR: $2" >&2
    echo "See 'venvman $1 --help' for usage." >&2
}


_venvman_activate() {
    local venv_name="" py_version="" venv_path=""

    while [ "$#" -gt 0 ]; do
        case "$1" in
            -n | --name | -v | --version | -p | --path)
                case "${2-}" in
                    "" | -*)
                        _venvman_usage_error activate "Enter a value for $1."
                        return 1
                        ;;
                esac
                case "$1" in
                    -n | --name) venv_name="$2" ;;
                    -v | --version) py_version="$2" ;;
                    *) venv_path="$2" ;;
                esac
                shift 2
                ;;
            -h | --help)
                "${VENVMAN_SRC_DIR}/bin/venvman" help activate
                return 0
                ;;
            *)
                _venvman_usage_error activate "Invalid option '$1'."
                return 1
                ;;
        esac
    done

    if [ -n "$venv_path" ]; then
        if [ -n "$venv_name" ] || [ -n "$py_version" ]; then
            _venvman_usage_error activate "--path cannot be combined with --name or --version."
            return 1
        fi
    elif [ -z "$venv_name" ] || [ -z "$py_version" ]; then
        _venvman_usage_error activate "Enter both --name and --version, or --path."
        return 1
    else
        venv_path="${VENVMAN_ENVS_DIR}/${py_version}/${venv_name}"
    fi

    if [ ! -f "${venv_path}/bin/activate" ]; then
        echo "ERROR: No virtual environment found at ${venv_path}" >&2
        return 1
    fi

    # shellcheck disable=SC1091
    . "${venv_path}/bin/activate"
}


_venvman_site_packages() {
    local pkg="" site_packages=""

    while [ "$#" -gt 0 ]; do
        case "$1" in
            -pkg | --package)
                case "${2-}" in
                    "" | -*)
                        _venvman_usage_error site-packages "Enter a value for $1."
                        return 1
                        ;;
                esac
                pkg="$2"
                shift 2
                ;;
            -h | --help)
                "${VENVMAN_SRC_DIR}/bin/venvman" help site-packages
                return 0
                ;;
            *)
                _venvman_usage_error site-packages "Invalid option '$1'."
                return 1
                ;;
        esac
    done

    site_packages=$("${VENVMAN_SRC_DIR}/bin/venvman" __site-packages) || return 1
    cd "${site_packages}${pkg:+/$pkg}" || return 1
}
