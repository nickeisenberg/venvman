#!/usr/bin/env bash
#
# Install venvman:
#   bash install.sh [--prefix <dir>] [--repo <url or path>]
#
#   --prefix  Where venvman lives (VENVMAN_ROOT_DIR). Default: ~/.venvman
#   --repo    What to clone venvman from. Default: the GitHub repo.

VENVMAN_URL="https://github.com/nickeisenberg/venvman.git"


die() {
    echo "ERROR: $*" >&2
    exit 1
}


detect_profile() {
    case "${SHELL-}" in
        *zsh)
            echo "${ZDOTDIR:-$HOME}/.zshrc"
            ;;
        *bash)
            if [ -f "${HOME}/.bash_profile" ]; then
                echo "${HOME}/.bash_profile"
            else
                echo "${HOME}/.bashrc"
            fi
            ;;
        *)
            return 1
            ;;
    esac
}


main() {
    local root="${HOME}/.venvman" repo="$VENVMAN_URL" profile line

    while [ "$#" -gt 0 ]; do
        case "$1" in
            --prefix)
                [ -n "${2-}" ] || die "--prefix needs a directory."
                root="$2"
                shift 2
                ;;
            --repo)
                [ -n "${2-}" ] || die "--repo needs a URL or path."
                repo="$2"
                shift 2
                ;;
            -h | --help)
                sed -n '3,7p' "$0" | sed 's/^# \{0,1\}//'
                exit 0
                ;;
            *)
                die "Invalid option '$1'. See 'bash install.sh --help'."
                ;;
        esac
    done

    root="$(mkdir -p "$root" && cd "$root" && pwd)" || die "Could not create ${root}."
    [ -e "${root}/venvman" ] && die "${root}/venvman already exists. Use 'venvman update' instead."

    echo "Cloning ${repo} to ${root}/venvman"
    git clone "$repo" "${root}/venvman" || die "git clone failed."
    mkdir -p "${root}/envs" "${root}/builds" || die "Could not create ${root}/envs and ${root}/builds."

    line="export VENVMAN_ROOT_DIR=\"${root}\" && . \"\${VENVMAN_ROOT_DIR}/venvman/src/main.sh\""

    if ! profile=$(detect_profile); then
        echo
        echo "Could not detect your shell's rc file. Add this line to it:"
        echo "  ${line}"
        exit 0
    fi

    if grep -qF "$line" "$profile" 2> /dev/null; then
        echo "${profile} already sources venvman."
    else
        printf "\n# venvman\n%s\n" "$line" >> "$profile" || die "Could not write to ${profile}."
        echo "Added to ${profile}:"
        echo "  ${line}"
    fi

    echo
    echo "Installation complete. Open a new shell to use venvman."
}


main "$@"
