# Building python from the CPython GitHub repository.
# Sourced by bin/venvman, which provides die and confirm.


# ensure_cpython_repo: make sure VENVMAN_CPYTHON_REPO_DIR is a clone of
# VENVMAN_CPYTHON_REMOTE_URL, offering to (re-)clone it if not.
ensure_cpython_repo() {
    local repo="$VENVMAN_CPYTHON_REPO_DIR" url="$VENVMAN_CPYTHON_REMOTE_URL"

    if [ -d "${repo}/.git" ] && [ "$(git -C "$repo" remote get-url origin 2> /dev/null)" = "$url" ]; then
        return 0
    fi

    if [ -e "$repo" ]; then
        echo "${repo} exists but is not a clone of ${url}." >&2
        confirm "Remove ${repo} and clone ${url} there?" || return 1
        rm -rf -- "$repo"
    else
        echo "Building python needs a clone of ${url} at ${repo}." >&2
        confirm "Clone it now?" || return 1
    fi

    # A blobless clone is much smaller; blobs are fetched per checkout.
    git clone --filter=blob:none "$url" "$repo"
}


# cpython_ref_for_version <version>: print the git ref to build.
#   MAJOR.MINOR.PATCH -> the tag vMAJOR.MINOR.PATCH
#   MAJOR.MINOR       -> the newest vMAJOR.MINOR.N release tag, falling back
#                        to the origin/MAJOR.MINOR branch if there is none.
cpython_ref_for_version() {
    local version="$1" repo="$VENVMAN_CPYTHON_REPO_DIR" tag

    if [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
        if git -C "$repo" rev-parse -q --verify "refs/tags/v${version}" > /dev/null; then
            echo "v${version}"
            return 0
        fi
    elif [[ "$version" =~ ^[0-9]+\.[0-9]+$ ]]; then
        tag=$(git -C "$repo" tag -l "v${version}.*" |
            grep -E "^v${version//./\\.}\.[0-9]+$" |
            sort -V | tail -n 1)
        if [ -n "$tag" ]; then
            echo "$tag"
            return 0
        fi
        if git -C "$repo" rev-parse -q --verify "refs/remotes/origin/${version}" > /dev/null; then
            echo "origin/${version}"
            return 0
        fi
    fi
    return 1
}


cpu_count() {
    getconf _NPROCESSORS_ONLN 2> /dev/null || sysctl -n hw.ncpu 2> /dev/null || echo 1
}


# build_python <version>: build and install python <version> from source into
# VENVMAN_PYTHON_BUILDS_DIR/<version>, after asking for confirmation.
build_python() {
    local version="$1" repo="$VENVMAN_CPYTHON_REPO_DIR" ref prefix jobs

    if ! [[ "$version" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
        echo "Only MAJOR.MINOR or MAJOR.MINOR.PATCH versions can be built from source." >&2
        return 1
    fi

    ensure_cpython_repo || return 1

    if ! ref=$(cpython_ref_for_version "$version"); then
        echo "No tag or branch for python ${version} was found in ${repo}." >&2
        confirm "Run 'git fetch --tags origin' and look again?" || return 1
        git -C "$repo" fetch --tags origin || return 1
        ref=$(cpython_ref_for_version "$version") || {
            echo "Python ${version} could not be found in ${VENVMAN_CPYTHON_REMOTE_URL}." >&2
            return 1
        }
    fi

    prefix="${VENVMAN_PYTHON_BUILDS_DIR}/${version}"
    jobs=$(cpu_count)

    cat >&2 << EOF
Python ${version} can be built from ${VENVMAN_CPYTHON_REMOTE_URL} at '${ref}'
and installed to ${prefix} by running:

  cd ${repo}
  git checkout --force --detach ${ref}
  git clean -fdxq
  ./configure --prefix=${prefix}
  make -j${jobs}
  make install

EOF
    confirm "Build it now?" || return 1

    (
        cd "$repo" &&
            git checkout --force --detach "$ref" &&
            git clean -fdxq &&
            ./configure --prefix="$prefix" &&
            make -j"$jobs" &&
            make install
    ) || {
        echo "ERROR: Building python ${version} failed." >&2
        return 1
    }
}
