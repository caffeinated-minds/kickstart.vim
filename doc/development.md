# Development and verification

The starter ships [one configuration file](../.vimrc) and the ten pinned Vim plugin runtimes under `vendor/`. Its sections cover editing,
navigation, language tools, optional LSP, and Git. Keep optional features
behind Vim capability and executable checks.

Run from the repository root:

```bash
VIM_BIN=/absolute/path/to/vim bash tests/archive-candidate.sh
```

The shell test harness needs Bash, Git, Python 3, and GNU `timeout` (called
`gtimeout` by Homebrew). Startup tests install the bundled plugins into temporary homes
and exercise ordinary startup and explicit `-u`, both with and without tools
on PATH. A temporary repository and linked worktree exercise Git. Mapped
input exercises popups, dot, checks, terminal jobs, and Git confirmations.

For tests of a user-installed optional LSP client, also set
`KICKSTART_LSP_PLUGIN=/path/to/yegappan-lsp` and put `pyright-langserver` on
PATH. The harness copies the client into temporary Vim package directories and
tests startup with LSP off, both missing-prerequisite cases, and a live
definition request. The dogfood config defaults to LSP off.

The original `tests/run.sh` remains the legacy regression suite for the
distributed `vimrc`, `autoload/`, `after/`, and `tools/` files. Public CI
runs the archive-based suite. Record every tested binary and any unexercised
platform in [acceptance](acceptance.md).
