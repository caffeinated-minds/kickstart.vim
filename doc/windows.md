# Windows and Git Bash follow-up

Windows support is prepared but not validated. The primary implementation targets
are Linux and macOS. This guide deliberately separates implemented mechanisms
from the work needed to claim Windows support.

## Implemented mechanisms

- Native Windows Vim detection using `has('win32')` / `has('win64')`.
- Python discovery considers activated environments under `Scripts/python.exe`
  and commands `python`, `py -3`, and `python3`.
- Per-buffer and global executable argument-list overrides.
- Direct process launches instead of shell-built commands.
- No global change to Vim's `'shell'`, avoiding a forced cmd/Bash mixture.
- Parser handling for spaces and drive-letter colons in Bash diagnostic paths.
- A follow-up smoke script at `tests/windows-smoke.vim`.

## Prepare a native Vim session

Use full native Windows Vim 9.0+ with its runtime, `+job`, and `+terminal`. Git
Bash may itself include a different Vim build; inspect the executable you intend
to use. Git Bash and native Vim are separate processes with different path
conventions.

From Git Bash, convert the configuration path before handing it to native Vim:

```bash
vim.exe -u "$(cygpath -m "$PWD/vimrc")"
```

This is a Windows follow-up recipe, not a locally verified command. If needed,
use the absolute path to the installed native `vim.exe`.

Inside native Vim, configure explicit interpreter paths using forward slashes:

```vim
let g:kickstart_bash = ['C:/Program Files/Git/bin/bash.exe']
let g:kickstart_python = ['py', '-3']
" Or a project interpreter:
" let g:kickstart_python = ['C:/work/project/.venv/Scripts/python.exe']
:KickstartHealth
```

The Git installation path is an example. Use the actual path on the machine.
Windows application-execution aliases can make a `python` command appear
available without launching a usable interpreter; `:Check` launches the first executable candidate directly.
`:KickstartHealth` probes candidates with a timeout. An explicit interpreter path avoids that ambiguity.

Vim passes its native absolute filenames as separate arguments. Whether Git for
Windows Bash accepts each native path spelling must be checked with real files;
do not assume Git Bash's interactive path rewriting applies to processes
launched directly by native Vim. If conversion is needed, add it at the Bash
process boundary, not by globally changing filenames or shell settings.

## Smoke test

Start native Vim with this configuration, set any required overrides, then run:

```vim
:source C:/path/to/kickstart.vim/tests/windows-smoke.vim
```

The script uses a temporary directory with spaces, checks invalid/valid Python
and Bash files, verifies diagnostic navigation data, and checks interpreter
health. It reports PASS/FAIL through `:messages`. It cleans its temporary files
on completion and does not modify your installed configuration. It does not
prove interactive terminal or complete path compatibility.

## Required follow-up before claiming support

- [ ] Record Windows version, native Vim version/features, Git for Windows Bash
  version, and Python installation/launcher.
- [ ] Run the smoke script using native Vim launched from Git Bash.
- [ ] Verify global and buffer-local executable overrides with spaces.
- [ ] Verify `py -3` and a native Windows virtual environment.
- [ ] Check paths with spaces, single quotes, Unicode, and drive letters.
- [ ] Check Bash shebang detection and rejection of POSIX shell scripts.
- [ ] Verify both LF and CRLF fixtures. Decide whether CRLF shell diagnostics
  need documentation; do not silently rewrite source files.
- [ ] Verify direct Bash launch accepts native Vim filenames; add and test
  narrowly scoped path conversion only if evidence requires it.
- [ ] Run interactive `:Run` for both languages, checking input, output, exit
  status, and returning to Normal mode.
- [ ] Run passing/failing `:Test` projects from directories containing spaces.
- [ ] Check cancellation, search, symlink behaviour where permitted, and missing
  interpreters without application-alias prompts.
- [ ] Test the wrapper installation and removal instructions.
- [ ] Adapt the Unix integration harness for native paths, then add a dedicated
  Windows CI job after the manual boundary checks pass.

Record results and any fixes in `acceptance.md` and the changelog. Windows CI is
not enabled prematurely; an unrun or ignored job would not establish support.
