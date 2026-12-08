#!/usr/bin/env bash
set -euo pipefail
root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
vim_bin=${VIM_BIN:-vim}
python_bin=${PYTHON_BIN:-python3}
if ! "$vim_bin" --version | grep -q '^VIM - Vi IMproved'; then
  printf '%s\n' 'Tests require genuine Vim 9.0+, not a Neovim vim alias. Set VIM_BIN.' >&2
  exit 1
fi
KICKSTART_TEST_TMP=$(mktemp -d "${TMPDIR:-/tmp}/kickstart-vim.XXXXXXXX")
export KICKSTART_TEST_TMP
export XDG_STATE_HOME="$KICKSTART_TEST_TMP/state"
trap 'rm -rf -- "$KICKSTART_TEST_TMP"' EXIT
"$python_bin" -B "$root/tests/test_check_python.py"
if ! "$vim_bin" -Nu "$root/vimrc" -i NONE -n -es \
    -V1"$KICKSTART_TEST_TMP/vim.log" -S "$root/tests/run.vim" \
    >"$KICKSTART_TEST_TMP/console.log" 2>&1; then
  cat "$KICKSTART_TEST_TMP/vim.log" >&2
  if [[ -f "$KICKSTART_TEST_TMP/errors" ]]; then
    cat "$KICKSTART_TEST_TMP/errors" >&2
  fi
  exit 1
fi
printf '%s\n' 'Vim integration checks passed.'
