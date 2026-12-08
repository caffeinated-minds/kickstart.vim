#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
mode=${1:---test}
case $mode in
  --test|--trial) ;;
  *) printf 'Usage: %s [--test|--trial]\n' "$0" >&2; exit 2 ;;
esac

vim_bin=$(command -v "${VIM_BIN:-vim}") || {
  printf '%s\n' 'Set VIM_BIN to the path of genuine Vim 9.0+.' >&2
  exit 1
}
case $vim_bin in
  /*|[a-zA-Z]:/*) ;;
  *) vim_bin="$PWD/$vim_bin" ;;
esac
version=$("$vim_bin" --version)
if [[ $version != 'VIM - Vi IMproved '* ]]; then
  printf '%s\n' 'Set VIM_BIN to genuine Vim 9.0+.' >&2
  exit 1
fi

temp_root=$(mktemp -d "${TMPDIR:-/tmp}/kickstart-candidate.XXXXXXXX")
trap 'rm -rf -- "$temp_root"' EXIT
unset VIM VIMRUNTIME MYVIMRC EXINIT VIMINIT GVIMINIT CDPATH
unset GIT_DIR GIT_WORK_TREE GIT_COMMON_DIR GIT_INDEX_FILE GIT_OBJECT_DIRECTORY
unset GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_CONFIG_COUNT GIT_CONFIG_PARAMETERS
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_OPTIONAL_LOCKS=0

timeout_bin=$(command -v timeout || command -v gtimeout || true)
if [[ $mode == --test && -z $timeout_bin ]]; then
  printf '%s\n' 'The test runner needs GNU timeout (gtimeout on macOS).' >&2
  exit 1
fi

isolate_home() {
  export HOME="$temp_root/$1/home"
  export USERPROFILE="$HOME"
  export XDG_CONFIG_HOME="$temp_root/$1/config"
  export XDG_DATA_HOME="$temp_root/$1/data"
  export XDG_CACHE_HOME="$temp_root/$1/cache"
  export XDG_STATE_HOME="$temp_root/$1/state with spaces,comma"
  export LOCALAPPDATA="$XDG_STATE_HOME"
  export APPDATA="$XDG_CONFIG_HOME"
  export KICKSTART_VENDOR="$root/vendor"
  mkdir -p "$XDG_CONFIG_HOME/kickstart.vim/vendor"
  cp -R "$KICKSTART_VENDOR/." "$XDG_CONFIG_HOME/kickstart.vim/vendor/"
  export TMPDIR="$temp_root/$1/tmp"
  export TEMP="$TMPDIR" TMP="$TMPDIR"
  mkdir -p -- "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME" "$XDG_STATE_HOME" "$TMPDIR"
}

fixture="$temp_root/example project"
mkdir -- "$fixture" "$temp_root/empty" "$temp_root/no-tools"
cd -- "$fixture"

cat > hello.sh <<'EOF'
#!/bin/bash
name=${1:-world}
printf 'Hello, %s!\n' "$name"
EOF
cat > hello.py <<'EOF'
def greeting(name="world"):
    return f"Hello, {name}!"


if __name__ == "__main__":
    print(greeting())
EOF
cat > hello.vim <<'EOF'
function! Greeting(name) abort
  return 'Hello, ' . a:name . '!'
endfunction
EOF
cat > vim9-example.vim <<'EOF'
vim9script
export def Greeting(): string
  return 'hello'
enddef
EOF
mkdir -p 'first folder' 'second folder'
printf 'navigation fixture first\n' > 'first folder/same.txt'
printf 'navigation fixture second\nsecond needle with spaces\n' > 'second folder/same.txt'
printf '#!/bin/bash\nif true; then\n  :\nfi\n' > .bashrc
printf '#!/bin/sh\nprintf "POSIX\\n"\n' > posix.sh
cat > notes.txt <<'EOF'
red green blue
first hunk: original
line 03
line 04
line 05
line 06
line 07
line 08
line 09
line 10
line 11
line 12
line 13
second hunk: original
line 15
EOF
sed 's/first hunk: original/first hunk: edited/; s/second hunk: original/second hunk: edited/' notes.txt > "$temp_root/edited"
sed 's/second hunk: original/second hunk: edited/' notes.txt > "$temp_root/second-only"

isolate_home fixture
fixture_git() {
  env -i PATH="$PATH" HOME="$HOME" XDG_CONFIG_HOME="$XDG_CONFIG_HOME" LC_ALL=C \
    GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null \
    git -C "$fixture" -c core.hooksPath=/dev/null -c core.autocrlf=false "$@"
}
fixture_git init --quiet --template=
fixture_git add -- hello.sh hello.py hello.vim notes.txt 'second folder/same.txt'
fixture_git -c user.name=Fixture -c user.email=fixture@example.invalid commit --quiet -m 'Fixture baseline'
fixture_git show HEAD:notes.txt > "$temp_root/original"
cp -- "$temp_root/edited" notes.txt

if [[ $mode == --trial ]]; then
  printf '%s\n' 'Disposable trial. Pause after Space for shortcuts. Space s f finds a file.' \
    'Try Space s g for text or Space h d to compare notes.txt with the index.'
  "$vim_bin" -u "$root/.vimrc" -i NONE -n -O notes.txt hello.py
  exit
fi

# Prove the fixture has two independently stageable hunks, then reset the fixture.
printf 'n\ny\n' | fixture_git -c diff.context=3 add -p -- notes.txt > "$temp_root/patch.log"
fixture_git show :notes.txt | cmp - "$temp_root/second-only"
fixture_git show HEAD:notes.txt | cmp - "$temp_root/original"
cmp notes.txt "$temp_root/edited"
fixture_git restore --staged -- notes.txt
fixture_git restore -- notes.txt
cmp notes.txt "$temp_root/original"
fixture_git show :notes.txt | cmp - "$temp_root/original"
printf '%s\n' 'Fixture Git partial stage and restore passed.'

export KICKSTART_FIXTURE="$fixture"
export KICKSTART_LINKED="$temp_root/linked worktree"
fixture_git worktree add --quiet --detach "$KICKSTART_LINKED" HEAD
export KICKSTART_TEST_TEMP="$temp_root"
cd -- "$temp_root/empty"

# Discover the binary's bundled runtime in an isolated bootstrap. An empty
# $VIM then bypasses distro startup files while retaining that bundled runtime.
isolate_home bootstrap
export KICKSTART_RUNTIME_PROBE="$temp_root/bundled-runtime"
"$timeout_bin" -k 2s 20s "$vim_bin" -Nu NONE -i NONE -n -es \
  -c 'call writefile([$VIMRUNTIME], $KICKSTART_RUNTIME_PROBE)' -c 'qall!'
IFS= read -r VIMRUNTIME < "$KICKSTART_RUNTIME_PROBE"
export VIMRUNTIME
export VIM="$temp_root/vim-system"
mkdir -- "$VIM"

run_vim() {
  local label=$1 test_path=$2
  shift 2
  local script_args=(-S "$root/tests/archive-candidate.vim")
  case $KICKSTART_CASE in
    workflows|lsp-*) script_args=(-S "$root/tests/candidate-workflows.vim") ;;
  esac
  export KICKSTART_ERRORS="$temp_root/$label.errors"
  # timeout stays on the runner's PATH even for the empty-PATH Vim subprocess.
  # Ex mode with redirected input skips ordinary vimrc discovery.
  if ! "$timeout_bin" -k 2s 35s env COLUMNS=140 LINES=40 PATH="$test_path" "$vim_bin" -X -n -T xterm \
      -V1"$temp_root/$label.log" "$@" "${script_args[@]}" \
      < /dev/null > "$temp_root/$label.console" 2>&1; then
    printf 'Candidate check failed: %s\n' "$label" >&2
    if [[ -f $KICKSTART_ERRORS ]]; then cat "$KICKSTART_ERRORS" >&2; fi
    tail -80 "$temp_root/$label.log" >&2
    exit 1
  fi
  printf 'Candidate check passed: %s\n' "$label"
}

for path_mode in available absent; do
  test_path=$PATH
  if [[ $path_mode == absent ]]; then test_path="$temp_root/no-tools"; fi
  isolate_home "installed-$path_mode"
  export KICKSTART_CANDIDATE="$HOME/.vimrc"
  export KICKSTART_CASE="startup-$path_mode"
  cp -- "$root/.vimrc" "$KICKSTART_CANDIDATE"
  run_vim "installed-$path_mode" "$test_path" -i NONE

  isolate_home "explicit-$path_mode"
  export KICKSTART_CANDIDATE="$root/.vimrc"
  run_vim "explicit-$path_mode" "$test_path" -i NONE -u "$KICKSTART_CANDIDATE"
done

isolate_home workflows
export KICKSTART_CANDIDATE="$HOME/.vimrc"
export KICKSTART_CASE=workflows
cp -- "$root/.vimrc" "$KICKSTART_CANDIDATE"
cp -- "$temp_root/edited" "$fixture/notes.txt"
run_vim installed-workflows "$PATH" -i NONE
fixture_git show :notes.txt | cmp - "$temp_root/second-only"
fixture_git show HEAD:notes.txt | cmp - "$temp_root/original"
cmp "$fixture/notes.txt" "$temp_root/edited"
fixture_git restore --staged -- notes.txt
fixture_git restore -- notes.txt
printf '%s\n' 'Candidate Git staging, buffer-only restore, and disk/index checks passed.'

if [[ -n ${KICKSTART_LSP_PLUGIN:-} ]]; then
  [[ -f $KICKSTART_LSP_PLUGIN/plugin/lsp.vim ]]
  command -v pyright-langserver > /dev/null
  mkdir -- "$temp_root/no-servers"
  for tool in bash python3 git; do
    ln -s "$(command -v "$tool")" "$temp_root/no-servers/$tool"
  done
  for lsp_case in disabled missing-client missing-server live disabled-again; do
    lsp_home=$lsp_case
    if [[ $lsp_case == disabled-again ]]; then lsp_home=live; fi
    isolate_home "lsp-$lsp_home"
    export KICKSTART_FIXTURE="$temp_root/lsp-$lsp_case/project"
    mkdir -p -- "$KICKSTART_FIXTURE"
    cp -- "$fixture/hello.py" "$KICKSTART_FIXTURE/"
    export KICKSTART_CASE="lsp-$lsp_case"
    export KICKSTART_CANDIDATE="$HOME/.vimrc"
    cp -- "$root/.vimrc" "$KICKSTART_CANDIDATE"
    if [[ $lsp_case != missing-client && $lsp_case != disabled-again ]]; then
      lsp_pkg="$HOME/.vim/pack/kickstart/opt/lsp"
      mkdir -p -- "$lsp_pkg"
      if [[ -e $KICKSTART_LSP_PLUGIN/.git ]]; then
        # Use the committed package bytes. The reference checkout has CRLF.
        git -C "$KICKSTART_LSP_PLUGIN" archive HEAD -- autoload ftplugin plugin syntax |
          tar -x -C "$lsp_pkg"
      else
        cp -R -- "$KICKSTART_LSP_PLUGIN"/{autoload,ftplugin,plugin,syntax} "$lsp_pkg/"
      fi
    fi
    lsp_flags=()
    if [[ $lsp_case != disabled* ]]; then
      lsp_flags=(--cmd 'let g:kickstart_lsp = 1')
    fi
    test_path=$PATH
    if [[ $lsp_case == missing-server ]]; then test_path="$temp_root/no-servers"; fi
    run_vim "lsp-$lsp_case" "$test_path" -i NONE "${lsp_flags[@]}"
  done
fi

isolate_home persistence
export KICKSTART_FIXTURE="$fixture"
export KICKSTART_CASE=persistence-save
export KICKSTART_CANDIDATE="$root/.vimrc"
run_vim persistence-save "$PATH" -u "$KICKSTART_CANDIDATE" "$fixture/notes.txt"
export KICKSTART_CASE=persistence-reopen
run_vim persistence-reopen "$PATH" -u "$KICKSTART_CANDIDATE" "$fixture/notes.txt"
