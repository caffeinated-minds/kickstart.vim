# Archive-based design

[The starter vimrc](.vimrc) loads Vim's bundled runtime. It uses the
archive's Space leader, window movement, and index versus HEAD comparisons.
The starter's working directory is the user's search and execution scope.
The checkout ships the archive’s ten startup plugins. [Build plan](ARCHIVE-BUILD-PLAN.md)

| Workflow | Source of truth | Where results live |
|---|---|---|
| File picker | Git file list or `find` under `:pwd` | Fuzzbox results and preview |
| Project grep | Literal matches in saved files under `:pwd` | Popup and quickfix list |
| Buffer lines and symbols | Current buffer, including unsaved text | Popup with buffer number and line metadata |
| Syntax check | Saved file and the buffer's change counter at launch | Origin window's location list |
| Git index/HEAD comparison | Read-only snapshots from Git and the current buffer | Vim diff splits |
| Git staging and buffer restore | GitGutter hunk staging, or fresh index contents and confirmation | Index for staging, editor buffer for restore |

## Choosing a plugin or an external program

Keep settings, mappings and workflow explanations in one commented vimrc. Use a
Vim plugin when it provides the archive interaction people want. Ship its
runtime offline with its source revision, license and any local changes. Give
each workflow one implementation. When adopting a plugin, remove the code
it replaces and test the same keystrokes, including dot and undo for edits.

Prefer standard shell utilities such as `find` and `grep` for external work.
Git provides repository semantics, Bash checks Bash, and Python 3 runs Python's
standard-library checks and tests. A new executable should solve a specific
problem those tools cannot reasonably handle. LSP is an explicit opt-in.

### Where the archive plugins went

All ten startup plugins ship in the checkout. LSP is a separate user-installed
extension, gated by an explicit switch. The [source inventory](vendor/SOURCES.md)
records each pinned revision and upstream project.

| Provider | Responsibility |
|---|---|
| Fuzzbox | File, text and buffer pickers with previews |
| Catppuccin | Frappé colorscheme |
| vim-table-mode | Markdown table alignment, editing and formulas |
| bullets.vim | Markdown lists, numbering, nesting and checkboxes |
| targets.vim | Additional argument, delimiter and other text objects |
| vim-unimpaired | Paired bracket mappings for navigation and editing |
| vim-which-key | Shortcut discovery using the actual mappings and starter labels |
| vim-gitgutter | Buffer signs, hunk text objects, navigation, preview, stage and undo |
| vim-sleuth | Indentation from project settings and file contents |
| vim-repeat | Repeat interface for plugin edits, alongside ordinary Vim dot |

The archive also requested `comment`, `hlyank`, `matchit` and `nohlsearch`
from Vim’s own runtime. Their availability depends on the Vim distribution.
The starter explicitly maps Escape to clear search highlighting.

## Editing and navigation

Vim owns Normal-mode repeat and undo. The surround action uses `g@` and adds
the chosen pair with one buffer change. Motion ranges are recomputed for dot.
The same leader table produces mappings and the labels you see on a pause.
Fuzzbox supplies the selector UI for every search shortcut.

The separate `:Search` scan limits discovered entries, folders, file sizes, read lines, and
result counts. Its quickfix title indicates when a cap was reached. Fuzzbox runs interactive grep in a Vim job.
A small scope keeps it responsive without requiring an external search tool.

## Process and state boundaries

The editor passes argument lists to Vim jobs or terminals. Bash checks unset
startup hooks for the child process. Python compiles decoded source inside an
isolated interpreter and returns JSON. Both workflows build editor diagnostics
without executing the source. A separate, explicit Run executes the file.
Tests use the project working directory. Vimscript executes only when you
explicitly source a saved file.

A check callback verifies its buffer revision and originating window before
publishing. Cancelling or replacing a job prevents obsolete results. The
window-scoped location list is independent of project quickfix results.

GitGutter compares the current buffer with the index. The two comparison keys deliberately match the
archive's index and HEAD meanings. Space h s stages the cursor’s hunk. The separate `:GitStagePatches` command opens Git's patch prompt across the saved file. The buffer restore reads the index again after confirmation and
supports normal undo. Writing the restored contents is a separate user action.

Optional LSP loads a user-installed package only after an explicit setting.
Server discovery sees programs already on PATH. Core checks keep ownership of
their shortcuts and location list.

## Delivery

Install `.vimrc` and the bundled plugins as described in the [README](README.md), or select the checkout’s `.vimrc` explicitly with `-u`. The state
folder is separate from the install and repository. The legacy runtime
directory remains available during the migration because the source checkout
in this workspace lacks Git history. Linux evidence and pending platform
checks are tracked in [acceptance](doc/acceptance.md).
