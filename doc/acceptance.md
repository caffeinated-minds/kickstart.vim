# Acceptance and validation evidence

## Archive-based dogfood build

The current build ships all ten archived startup plugins under `vendor/`. Its workflow tests exercise Table Mode’s closing-pipe alignment, list continuation, Targets argument edits, repeated Unimpaired edits, and GitGutter staging the second of two hunks. The Space menu is provided by WhichKey. The LSP client is excluded from the bundle.

During the earlier Fuzzbox migration, the picker was tested as follows. On Linux with Vim
9.2.0541 the workflow suite exercised preview contents, selection and Escape.
A separate 140-column terminal trial outside Git used a PATH containing only
`sh`, `grep` and `find`. Space s f opened a file with a space in its name,
and Space s g selected a match on line two. Windows and macOS testing of
this picker integration is pending.

Before the Fuzzbox migration, the Catppuccin Frappe theme, side-by-side finder preview, and Markdown table
alignment were checked on Linux with full Vim 9.2.0541 and 9.2.0340 using
`VIM_BIN=/path/to/vim bash tests/archive-candidate.sh`. A separate 120-column
pseudo-terminal session exercised inserting the closing table pipe, saving,
opening the file finder, and closing it with Escape. The suite checks the
preview contents, popup cleanup, table alignment, and fenced code handling.
Visual review on the user's terminal and the other platforms remains pending.


The root `.vimrc` holds the starter configuration and loads the pinned plugin runtimes from `vendor/`.
The source workspace has an empty `.git` directory. The previously distributed
`vimrc` and its adjacent runtime remain available as a rollback option.
The archive directory and zip are ignored for future staging.

~~~bash
bash -n tests/archive-candidate.sh
VIM_BIN=/nix/store/xkalksmgzgzfic8np09z028rmzdb7dfk-vim-full-9.2.0541/bin/vim bash tests/archive-candidate.sh
VIM_BIN=/nix/store/d9w501pja4ib5xkrr1l6ggghd7z9ngdg-vim-full-9.2.0340/bin/vim bash tests/archive-candidate.sh
KICKSTART_LSP_PLUGIN="$PWD/vim/pack/plugins/opt/lsp" VIM_BIN=/home/cm/.local/bin/vim bash tests/archive-candidate.sh
~~~

The `~/.local/bin/vim` command resolved to the full Vim 9.2.0541 package.
The LSP fixture used the archived client's committed revision
`dbd22f8cb72634b2e1f8aafb4cfcfd66d95334ff` and Pyright 1.1.411.
The reference archive was read in place. Tests ran the client from a
temporary package directory.

| Area | Linux evidence |
|---|---|
| Distribution | Copied only the candidate into the home, also exercised explicit `-u`, and audited loaded scripts. Both startup paths passed with optional executables absent. |
| Navigation | Actual Space prefix input, fast file selection, duplicate basenames, exact grep jumps, an empty result, visible scan cap, installed vimrc lookup, Vimscript symbols, and the command-line fallback. |
| Languages | Bash/Python/Vimscript indentation, native completion, proper filetype undo, checks without execution, Bash startup sanitization, Python encoding and Unicode byte columns, stale and cancelled checks, source focus, terminal exit statuses, passing/failing unittest, and explicit Vimscript execution. |
| Optional LSP | Checked the off state with the package present, each missing prerequisite, a live Python definition jump, and the off state again after restart. The check/run/test mappings ran in each case. |
| Git | Index/HEAD snapshots, read-only diff lifetime, linked worktree, path with spaces, signs and hunk preview, actual Git patch staging of the second hunk, and confirmed/cancelled buffer restore. Verified index, disk, and buffer independently. |
| Terminal | An xterm-256color pseudo-terminal exercised slow and fast Space input, Escape focus, file and grep acceptance, compare/close for index and HEAD, and dot and undo. A second session started outside Git with PATH empty and opened a file picker and reported missing Python. Changing the index between the restore prompt and confirmation was rejected. |
| Recovery | Cloned a disposable snapshot into a path with spaces, ran the candidate there, installed into a temporary home without overwriting the previous config, started outside the clone, and restored the verified backup. The candidate suite passed from that clone. |

Pending release checks are full Vim 9.0, macOS, native Windows and Git Bash,
hosted CI, and a clone from the real project's Git history. Human feedback
on terminal feel and live comparison with the archive are also pending.
The Home Manager patch passed application and syntax checks. NixOS activation
requires the user's session.

## Historical 1.0 runtime and stage 3 baseline

The 1.0 implementation is prepared. This file distinguishes implemented behaviour,
executed checks, and follow-up platform/release work. No unexecuted platform is
claimed as verified.

## Implemented contract

- [x] Traditional Vimscript, intended Vim 9.0+ minimum, standard runtime required.
- [x] Core editing starts without Bash or Python installed.
- [x] No required downloaded plugins, plugin manager, LSP, pip packages, special
  fonts, or compiler toolchain. Editor operation does not use the network.
- [x] Built-in navigation, completion, indentation, highlighting, and bounded search.
- [x] Buffer-local Bash/Python settings with clean filetype undo hooks.
- [x] Bash checking requires an explicit Bash dialect signal.
- [x] Python checking respects source encoding and does not execute checked code
  or create bytecode caches.
- [x] Configurable interpreter argv, Python 3 probing, and virtual-env preference.
- [x] Asynchronous checks, cancellation, replacement, stale-result handling,
  window-local diagnostics, and capture-file cleanup.
- [x] Search and syntax checks retain separate result lists.
- [x] Script execution and unittest discovery are explicit terminal operations.
- [x] Health reporting, installation/removal/recovery documentation, local help,
  extension API, and maintenance policy.
- [x] Linux/macOS CI workflow and separate Windows follow-up materials.

## Executed locally

Environment: Linux x86-64, GNU Bash 5.3.9, Python 3.13.14, genuine full Vim.
Neovim was identified behind the default `vim` command and not used to validate
this implementation.

- [x] Full test suite on Vim 9.2.0541.
- [x] Full test suite on Vim 9.2.0340.
- [x] Six Python standard-library unit tests: no execution/bytecode, syntax
  location, source encodings/CRLF/BOM, indentation errors, invalid encoding,
  and missing input.
- [x] Vim subprocess startup with PATH empty and no virtual environment.
- [x] Runtime copied to an installation directory with spaces and a comma.
- [x] Repeated sourcing without duplicate runtime paths.
- [x] Valid/invalid Bash and Python diagnostics; successful checks clear errors.
- [x] Python Unicode diagnostic columns converted to Vim byte columns.
- [x] Filenames containing spaces, quotes and shell metacharacters passed through
  checks and real script execution as individual arguments.
- [x] Python virtual environment selected without pip or third-party packages.
- [x] Unnamed, unsaved, deleted-source, missing-interpreter and ambiguous-shell
  validation paths; misleading Bash text in a non-Bash shebang rejected.
- [x] Bash checks do not execute BASH_ENV.
- [x] Cancelled/replaced/edited-buffer checks cannot publish obsolete results.
- [x] Nonzero checker status without output receives a fallback diagnostic.
- [x] Default diagnostic/search list opening preserves source focus; a background
  check does not steal focus from a different window.
- [x] Search literal matching, exclusions, symlink/loop skipping, NUL-containing
  file skipping, empty results, and result/file/depth limits.
- [x] Real Vim terminal jobs for both languages, preserving nonzero exit statuses.
- [x] Real passing/failing unittest discovery.
- [x] Shell syntax validation of the test runner.
- [x] Help tags generated and `:help kickstart` resolved successfully.
- [x] Windows follow-up smoke script executed successfully on Linux to validate
  its logic. This is not evidence of native Windows compatibility.

The repeatable command is `VIM_BIN=/path/to/genuine/vim bash tests/run.sh`.
The second Vim build run and final verification cover the completed test suite.

## Follow-up validation

- [ ] Execute the prepared Linux CI job once hosted on GitHub.
- [ ] Execute the prepared macOS job with current Bash and genuine Vim.
- [ ] Validate the intended minimum Vim 9.0 build.
- [ ] Perform a fresh interactive install on macOS; inspect terminal input,
  bundled browsing, recovery behaviour and returning to Normal mode.
- [ ] Perform native Windows/Git Bash checks in `windows.md` if adding support.
- [ ] Complete human review and create a release commit/tag in a real repository.

No usable Git history or remote exists in the supplied workspace, so a Git tag,
push, or remote release has not been created.

## Archive-based candidate, stages 1–3

The visible `.git` directory was empty. `git rev-parse --show-toplevel HEAD`,
`git status --short --untracked-files=normal` and
`git ls-files -- vim vim.zip` failed. The source status, archive tracking,
build branch and rollback revision need a checkout with Git metadata.
Checksums matched the pre-change snapshots of both existing vimrcs, the
archive zip and installer, and the existing runtime and test entry points.

The executable on the default `vim` path reported Neovim. The commands below
use two genuine full Vim builds on Linux. The baseline ran with a temporary
home and XDG state. The candidate runner creates its own temporary homes and
Git fixture.

~~~bash
bash -n tests/archive-candidate.sh
VIM_BIN=/nix/store/xkalksmgzgzfic8np09z028rmzdb7dfk-vim-full-9.2.0541/bin/vim bash tests/run.sh
VIM_BIN=/nix/store/xkalksmgzgzfic8np09z028rmzdb7dfk-vim-full-9.2.0541/bin/vim bash tests/archive-candidate.sh
VIM_BIN=/nix/store/d9w501pja4ib5xkrr1l6ggghd7z9ngdg-vim-full-9.2.0340/bin/vim bash tests/archive-candidate.sh
~~~

| Check | Result |
|---|---|
| Existing runtime on Vim 9.2.0541 | Six Python unit tests and the Vim integration suite passed. |
| Single-file startup on both Vim versions | Ordinary startup and explicit `-u` passed from an empty working directory, with the normal PATH and with PATH pointing to an empty directory. The candidate, bundled runtime and the assertion script were the only loaded scripts. |
| Built-in language editing | Bash, Python and Vimscript loaded their filetype, syntax and indent scripts. Opening Vimscript left it unexecuted. Native word completion worked with an empty PATH. |
| Dot and mappings | Native edit, count and repeat after search, Ex repeat, surround replay and undo, cancellation, multibyte words, and replacement of the dot target by a later ordinary edit passed. |
| Cursor and undo state | The saved line and column and persistent undo survived two isolated processes. Invalid and special-buffer cursor marks were ignored. |
| Disposable Git fixture | Git staged only the second hunk. The test verified HEAD, the index and working file separately, then restored the index and working file in the fixture. |
| Two-window terminal smoke on Vim 9.2.0541 | A 106×25 xterm-256color pseudo-terminal showed active and inactive statuses with distinct colors. Insert and Normal labels redrew, Escape returned to Normal in about 36 ms on this run, Escape dismissed the surround prompt, and Ctrl-H/Ctrl-L moved focus. |

The candidate uses the archive's swap-off setting. Persistent undo and Vim
history are private to the starter state directory. The clean-start and
terminal trial use `-i NONE`. There is no starter-provided LSP setup at this
stage. Human assessment of the feel, live archive behaviour, minimum Vim 9.0,
macOS and Windows remain unverified. The next development stage starts with
leader discovery and navigation.

## Fresh-install walkthrough

1. Inspect `vim --version`; select genuine Vim 9.0+ with its runtime and features.
2. Start with `vim -u /absolute/path/vimrc` without replacing existing settings.
3. Run `:KickstartHealth`; confirm executable paths and current directory.
4. Open a Python fixture, save a syntax error, run `:Check`, and navigate `:lopen`.
5. Correct it and confirm a successful check clears the current diagnostic list.
6. Repeat for a Bash script with an explicit Bash shebang.
7. Run `:Search` and confirm search results survive subsequent syntax checks.
8. Exercise `:Run` with keyboard input and confirm terminal exit/status handling.
9. Exercise passing/failing unittest discovery from the intended project root.
10. Install a personal wrapper, restart Vim, then remove/restore it to prove the
    documented rollback is sufficient.

## Historical 1.0 limits

The current workflow and remaining differences are in the README.

No LSP, semantic refactoring, debugger, formatter, automatic tool installation,
automatic checks/tests on save, custom fuzzy picker, Git interface, or arbitrary
script-argument parser. Bash/Python interpreters provide syntax validation, not
comprehensive linting or proof of runtime correctness. Huge-tree search is bounded
and reports traversal/result limits rather than pretending to be exhaustive.
