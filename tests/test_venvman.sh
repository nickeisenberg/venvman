#!/usr/bin/env bash
#
# Tests for venvman. Runs against the code in this checkout, inside a
# throwaway VENVMAN_ROOT_DIR and HOME, so nothing real is touched.
#
#   bash tests/test_venvman.sh
#
# Needs a python<VENVMAN_TEST_VERSION> on PATH (default 3.10). The install.sh
# test clones this repo, so it tests the last commit, not uncommitted changes.

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_VERSION="${VENVMAN_TEST_VERSION:-3.10}"
FAILURES=0


#--------------------------------------------------
# Helpers
#--------------------------------------------------
pass() { echo "  ok: $*"; }
fail() { echo "  FAIL: $*"; FAILURES=$((FAILURES + 1)); }
check() {  # check <description> <command...>
    local description="$1"
    shift
    if "$@"; then pass "$description"; else fail "$description"; fi
}


setup() {
    TEST_DIR="$(mktemp -d)"
    export HOME="${TEST_DIR}/home"
    export VENVMAN_ROOT_DIR="${TEST_DIR}/root"
    mkdir -p "$HOME" "${VENVMAN_ROOT_DIR}/envs"
    cp -R "$REPO_DIR" "${VENVMAN_ROOT_DIR}/venvman"
    # shellcheck disable=SC1091
    . "${VENVMAN_ROOT_DIR}/venvman/src/main.sh"
}


teardown() {
    declare -F deactivate > /dev/null && deactivate
    cd "$REPO_DIR" || exit 1
    rm -rf "$TEST_DIR"
}


venv_path() { echo "${VENVMAN_ENVS_DIR}/${TEST_VERSION}/$1"; }


#--------------------------------------------------
# Tests
#--------------------------------------------------
test_make() {
    echo "make"
    venvman make -n env -v "$TEST_VERSION" > /dev/null
    check "creates the environment" [ -f "$(venv_path env)/bin/activate" ]

    ! venvman make -n env -v "$TEST_VERSION" 2> /dev/null
    check "refuses to overwrite an existing environment" [ "$?" -eq 0 ]

    ! venvman make -n env2 2> /dev/null
    check "requires --version" [ "$?" -eq 0 ]

    ! venvman make -n ../escape -v "$TEST_VERSION" 2> /dev/null
    check "rejects names containing '/'" [ ! -e "${VENVMAN_ENVS_DIR}/escape" ]

    venvman make -n custom -v "$TEST_VERSION" -p "${TEST_DIR}/elsewhere" > /dev/null
    check "--path creates <path>/<name>" [ -f "${TEST_DIR}/elsewhere/custom/bin/activate" ]
}


test_activate() {
    echo "activate"
    venvman make -n env -v "$TEST_VERSION" > /dev/null

    venvman activate -n env -v "$TEST_VERSION"
    check "activates by --name and --version" [ "${VIRTUAL_ENV-}" = "$(venv_path env)" ]
    deactivate

    venvman activate -p "$(venv_path env)"
    check "activates by --path" [ "${VIRTUAL_ENV-}" = "$(venv_path env)" ]
    deactivate

    # A failed call must not leave state behind for the next one.
    venvman activate -n env -v 2> /dev/null
    venvman activate -p "$(venv_path env)"
    check "a failed call does not break the next one" [ "${VIRTUAL_ENV-}" = "$(venv_path env)" ]
    deactivate

    check "leaves no variables behind" [ -z "${venv_name-}${py_version-}${venv_path-}${_NAME-}" ]

    ! venvman activate -n missing -v "$TEST_VERSION" 2> /dev/null
    check "fails for a missing environment" [ "$?" -eq 0 ]
}


test_site_packages() {
    echo "site-packages"
    venvman make -n env -v "$TEST_VERSION" > /dev/null
    venvman activate -n env -v "$TEST_VERSION"
    local expected
    expected="$(venv_path env)/lib/python${TEST_VERSION}/site-packages"

    venvman site-packages
    check "cds into site-packages" [ "$PWD" = "$expected" ]

    cd "$REPO_DIR" || return 1
    venvman site-packages --package pip
    check "cds into a package" [ "$PWD" = "${expected}/pip" ]
    deactivate
}


test_clone() {
    echo "clone"
    venvman make -n parent -v "$TEST_VERSION" > /dev/null
    local parent clone
    parent="$(venv_path parent)"
    clone="$(venv_path child)"
    mkdir "${parent}/lib/python${TEST_VERSION}/site-packages/fakepkg"
    printf '#!%s/bin/python\nimport sys; print(sys.prefix)\n' "$parent" > "${parent}/bin/mytool"
    chmod +x "${parent}/bin/mytool"

    venvman clone -v "$TEST_VERSION" -p parent -to child > /dev/null
    check "copies site-packages" [ -d "${clone}/lib/python${TEST_VERSION}/site-packages/fakepkg" ]
    check "copies console scripts pointing at the clone" \
        [ "$("${clone}/bin/mytool")" = "$clone" ]

    ! venvman clone -v "$TEST_VERSION" -p missing -to other 2> /dev/null
    check "fails for a missing parent" [ ! -e "$(venv_path other)" ]
}


test_list() {
    echo "list"
    venvman make -n env_a -v "$TEST_VERSION" > /dev/null
    venvman make -n env_b -v "$TEST_VERSION" > /dev/null
    local output
    output="$(venvman list)"

    check "shows the version" grep -q "^Python ${TEST_VERSION}:$" <<< "$output"
    check "shows each environment" grep -q "^  env_b$" <<< "$output"
    check "shows the local python" grep -q "^${TEST_VERSION} .*python${TEST_VERSION}$" <<< "$output"
}


test_delete() {
    echo "delete"
    venvman make -n env -v "$TEST_VERSION" > /dev/null
    venvman make -n keep -v "$TEST_VERSION" > /dev/null

    yes | venvman delete 2> /dev/null
    yes | venvman delete -v "$TEST_VERSION" 2> /dev/null
    check "refuses to run without --name and --version" [ -d "$(venv_path keep)" ]

    echo n | venvman delete -n env -v "$TEST_VERSION" > /dev/null 2>&1
    check "does nothing when not confirmed" [ -d "$(venv_path env)" ]

    echo y | venvman delete -n env -v "$TEST_VERSION" > /dev/null 2>&1
    check "deletes when confirmed" [ ! -e "$(venv_path env)" ]
    check "keeps the other environments" [ -d "$(venv_path keep)" ]
}


test_help() {
    echo "help"
    local cmd
    check "venvman --help lists delete" grep -q "delete" <<< "$(venvman --help)"
    for cmd in make clone activate list delete site-packages update; do
        check "venvman ${cmd} --help" venvman "$cmd" --help > /dev/null
    done
    ! venvman bogus 2> /dev/null
    check "unknown commands fail" [ "$?" -eq 0 ]
}


test_completion() {
    echo "completion"
    venvman make -n env -v "$TEST_VERSION" > /dev/null
    COMP_WORDS=(venvman act)
    COMP_CWORD=1
    _venvman_shell_completion
    check "completes commands" [ "${COMPREPLY[*]}" = "activate" ]

    COMP_WORDS=(venvman activate -v "$TEST_VERSION" --name "")
    COMP_CWORD=5
    _venvman_shell_completion
    check "completes environment names" [ "${COMPREPLY[*]}" = "env" ]

    COMP_WORDS=(venvman activate -v "$TEST_VERSION" "")
    COMP_CWORD=4
    _venvman_shell_completion
    check "does not re-offer a used option" [ "${COMPREPLY[*]}" = "--name --path" ]
}


test_install() {
    echo "install.sh"
    local prefix="${TEST_DIR}/custom prefix"
    SHELL=/bin/bash bash "${REPO_DIR}/install.sh" --prefix "$prefix" --repo "$REPO_DIR" > /dev/null 2>&1
    check "clones into the prefix" [ -f "${prefix}/venvman/src/main.sh" ]
    check "adds the prefix to the profile" grep -qF "VENVMAN_ROOT_DIR=\"${prefix}\"" "${HOME}/.bashrc"

    local output
    # shellcheck disable=SC2016  # $HOME expands in the child shell
    output="$(env -i HOME="$HOME" PATH="$PATH" bash -c '. "$HOME/.bashrc"; venvman --help')"
    check "the installed venvman runs from the prefix" grep -q "Commands:" <<< "$output"

    ! SHELL=/bin/bash bash "${REPO_DIR}/install.sh" --prefix "$prefix" --repo "$REPO_DIR" > /dev/null 2>&1
    check "refuses to install over an existing install" [ "$?" -eq 0 ]
}


#--------------------------------------------------
for test in test_make test_activate test_site_packages test_clone test_list \
    test_delete test_help test_completion test_install; do
    setup
    "$test"
    teardown
done

echo
if [ "$FAILURES" -eq 0 ]; then
    echo "All tests passed."
else
    echo "${FAILURES} check(s) failed."
    exit 1
fi
