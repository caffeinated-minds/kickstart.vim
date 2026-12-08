# kickstart.vim

A single, commented [`.vimrc`](.vimrc) for genuine Vim. Start with Space to
discover shortcuts, then edit, check, run, and test Bash, Python, and Vimscript
with one commented vimrc and ten bundled Vim plugins. The checkout starts offline.

Vim plugins are welcome when they improve the editing workflow. For shell work,
prefer the utilities already available in Bash environments, such as `find` and
`grep`. The [archive plugin inventory](DESIGN.md#where-the-archive-plugins-went)
lists each provider and the workflow it owns.

## Try it

From this checkout, choose an executable whose version banner starts with
`VIM - Vi IMproved`.

```bash
vim --version
vim -u "$PWD/.vimrc"
```

For an isolated terminal trial with sample files and a temporary Git repository,
use `VIM_BIN=/path/to/vim bash tests/archive-candidate.sh --trial`. Use the absolute
path reported by `command -v vim` if your shell provides genuine Vim.

Full Vim 9.0+ is the intended minimum. Fuzzbox uses Vim’s popup windows and jobs. You can use the command line to navigate on builds without it. Syntax
checks use `+job` and Bash or Python 3 on PATH. Script execution and Python tests
use `+terminal`. Git is optional for its signs, diffs, and staging.
See the [tested platform results](doc/acceptance.md).

## Install the vimrc and bundled plugins

The editor settings live in one vimrc. Install the bundled runtimes from the
checkout. The same directory is used for an installed vimrc on Linux, macOS,
and Git Bash:

```bash
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/kickstart.vim"
mkdir -p "$config_dir/vendor"
cp -R vendor/. "$config_dir/vendor/"
```

On Linux or macOS, copy `.vimrc` to your home using a non-overwriting creation:

```bash
(umask 077; set -o noclobber; cat .vimrc > "$HOME/.vimrc")
```

If the file already exists, back it up first. For a regular, manually maintained
vimrc, this creates a private backup directory and verifies the copy:

```bash
backup=$(mktemp -d "$HOME/.vimrc-backup.XXXXXXXX") &&
  cp -pL "$HOME/.vimrc" "$backup/vimrc" &&
  cmp "$HOME/.vimrc" "$backup/vimrc" &&
  printf 'Backup: %s\n' "$backup/vimrc"
```

With `backup` still set and the copy verified, move the previous file into
that private directory and install the candidate:

```bash
cmp "$HOME/.vimrc" "$backup/vimrc" &&
  mv -n "$HOME/.vimrc" "$backup/previous.vimrc" &&
  (umask 077; set -o noclobber; cat .vimrc > "$HOME/.vimrc")
```

To restore, move the candidate aside, then copy the saved original back:

```bash
mv -n "$HOME/.vimrc" "$backup/candidate.vimrc" &&
  (umask 077; set -o noclobber; cat "$backup/vimrc" > "$HOME/.vimrc")
```

If a settings error blocks startup, use `vim -Nu NONE`.

For a symlink or Home Manager setup, point the existing manager at the
candidate and include the complete `vendor/` directory in the managed `kickstart.vim` config directory. The
old `vimrc` entry point and its adjacent files remain available for existing
launchers. Migrate those launchers by selecting `.vimrc` with `-u` or copying
it into a clean home. See [Windows validation notes](doc/windows.md) for the
separate Git Bash and native Vim cases.

## Make it yours in five minutes

From the checkout, make a practice copy. Open it with the same genuine Vim
executable you used above. The example uses a temporary home and disables
viminfo, so your usual settings and history stay separate.

```bash
practice=$(mktemp -d)
mkdir "$practice/home"
cp -R .vimrc vendor "$practice/"
HOME="$practice/home" XDG_STATE_HOME="$practice/home/state" vim -Nu "$practice/.vimrc" -i NONE -n "$practice/notes.txt"
```

1. **Change one option.** Type a few lines, press Escape, and run
   `:set norelativenumber`. The gutter now shows absolute line numbers.
   Use `:help relativenumber` to see how the option works; `:q` closes help.
2. **Make it persistent.** Save with Space w, then press Space s n to open the
   practice vimrc. Search for `/^set number` and change `relativenumber` to
   `norelativenumber`. This sets the option for future sessions.
3. **Rebind one key.** In the same file, search for `Write current file`.
   Change its key from `'w'` to `'W'`, leaving its label and `'write'` action
   intact. Run `:wq`, then repeat the last shell command above to start fresh.
   Check the gutter, edit a line, and press **Space Shift-W** to save.
   **Space s k**, followed by `write`, lets you inspect the mapping.

For a managed installation, make permanent edits in the manager’s source
vimrc and activate it through your usual workflow.

## First workflow

In Normal mode, pause after **Space** or **Space s** to discover shortcuts.
Type a known sequence in one go to open it directly. In a picker, type to
filter, use the arrows or Ctrl-N/Ctrl-P to move, Enter to open, and Escape
to return to the source. At 120 columns or wider, Fuzzbox shows its archive layout with a preview
beside the results.

| Keys | Action |
|---|---|
| Space s f | Fuzzy-find a file under `:pwd` |
| Space s g | Search saved project files for literal text |
| Space s w | Search the word under the cursor or a single-line Visual selection |
| Space s s / Space s k / Space s c | Choose a picker / inspect key mappings / search commands |
| Space Space / Space s . | Find open buffers / recent files |
| Space s h / Space / | Search help / lines in this buffer |
| Space s n / `gO` | Open the loaded vimrc / find symbols in this buffer |
| Space m t | Format the Markdown table under the cursor |
| Space w / Space c | Save / check Bash or Python syntax |
| Space q or Space l | Open this window's location list with `:lopen` |
| Space r / Space t | Run the current file / run Python tests |
| Ctrl-H/J/K/L | Move between splits |

Markdown opens with Table Mode enabled. Type a closing pipe to align a row,
or press Space m t to realign an existing table. Bullets continues a list
with Enter and nests or promotes its items with Tab or Shift-Tab in Insert
mode. Catppuccin Frappé supplies the default colours.

### Edit, check, run, test

1. Open a Bash script with a Bash shebang or open a Python file. Save it with
   Space w, then press Space c. Inspect the location list with Space q.
2. Fix the reported line, save, and check again. A successful check clears
   the current diagnostics. Use `:CheckStop` to cancel an outstanding check.
3. Press Space r when ready to execute the saved file. Run Bash and Python
   test commands separately as needed. Space t uses Python's standard-library
   `unittest discover` from `:pwd`. Inspect terminal output and `:messages`
   for the exit status.
4. In Vimscript, use `:help`, `:messages`, and `gO` for declarations.
   Space r explicitly sources a trusted saved script in the current Vim
   session. Opening and saving it are editing operations.

The checker uses `bash -n` with sanitized startup variables and Python 3
compilation without executing the module. A POSIX `sh` shebang stays POSIX.
For a file you know is Bash, `:let b:kickstart_shell = 'bash'` opts it in.
`:KickstartHealth` reports the Fuzzbox runtime, interpreter availability and Vim capabilities. Override interpreter
selection with `let g:kickstart_python = ['/path/to/python3']` or
`let g:kickstart_bash = ['/path/to/bash']`.

### Repeat and undo

On `red green blue`, try `ciwX<Esc>w.`, then `u`. Dot repeats the last
repeatable change. Space a wraps the inner word in a delimiter you choose.
Move to another word and press dot to reuse the delimiter. Escape cancels
the prompt. Inside `"text"`, type `sr"'` to replace the double quotes with
single quotes, or `sd"` to remove the double quotes. For bracket pairs, enter
the opening character. For example, `sd[` removes the enclosing square
brackets. Brackets can span lines; quoted pairs stay on one line. Dot finds
the same kind of pair at the new cursor position, and one undo restores it.
Use `@:` to repeat an Ex command and `n` to continue a search.

History and persistent undo live in the starter's state directory, normally
`$XDG_STATE_HOME/kickstart-vim` or `~/.local/state/kickstart-vim`.
The starter follows the archive's swap-off choice. Save often and use scratch
files to experiment.

### Search scope

The file picker lists tracked and non-ignored untracked files with Git inside a
worktree, and uses `find` elsewhere. Fuzzbox filters them as you type.
Project grep uses `grep` for literal matches and searches
saved files under the current directory. For a non-popup workflow, use
`:edit` with Tab completion, `:buffer`, `:oldfiles`, `:help`, and
`:Search literal text`. Open project results with `:copen` or use Ctrl-Q
in the grep picker. File checks use their own location list.

The separate `:Search` command uses Vim’s bounded scanner. It skips symlinks, binary content, and common generated directories.
It bounds files, depth, entries, and result counts, and reports when it reaches
a limit. Narrow the root with `:cd` or `:lcd` on a large tree.

## Git

| Keys | Action |
|---|---|
| Space h d / Space h D | Compare the current buffer with the index / HEAD in a read-only split |
| Space h x | Close the comparison |
| `[c` / `]c` | Jump through buffer hunks, or through the current Vim diff |
| Space h p | Preview the hunk at the cursor |
| Space h i | Toggle inline preview of the cursor’s hunk |
| Space h b | Show Git blame for the saved line under the cursor |
| Space h q / Space h Q | Open saved, unstaged hunks for this file / the repository in quickfix |
| Space h s | Stage the cursor’s hunk (or the selected lines in Visual mode) |
| Space h r | Undo the cursor’s hunk in the buffer |
| Space h S | Stage all saved changes in the file after confirmation |
| Space h R | Replace the editor buffer from the index after confirmation |

For Git’s interactive patch prompt across the saved file, run `:GitStagePatches`. There, use `n` to skip a hunk and `y` to stage it.
The restore action runs on a saved buffer. It edits the buffer in one undo
step and leaves the index and working file alone until you explicitly save.

## Optional LSP

LSP is off by default. The base editor, check, run, and test commands work
independently of it. To opt in on Linux:

1. Install the Vim client in the optional package directory:

   ```bash
   git -c core.autocrlf=false clone https://github.com/yegappan/lsp.git "$HOME/.vim/pack/kickstart/opt/lsp"
   git -C "$HOME/.vim/pack/kickstart/opt/lsp" checkout --detach dbd22f8cb72634b2e1f8aafb4cfcfd66d95334ff
   ```

2. Install a language server using your usual package manager. Put
   `pyright-langserver` on PATH for Python or `bash-language-server` for Bash.
3. Uncomment `let g:kickstart_lsp = 1` near the top of your vimrc and restart.
   Open a Python file, place the cursor on a call to a local function, and
   press Space g d to jump to its definition. Space g h shows hover.
4. To disable it, comment the setting and restart. `:messages` identifies
   missing prerequisites if you enabled the switch.

The starter installs neither the package nor any servers. The client may have
its own Vim version requirements. See the [upstream client](https://github.com/yegappan/lsp).

## Development

Run `VIM_BIN=/path/to/vim bash tests/archive-candidate.sh` for isolated startup
and the workflow suite. The [build plan](ARCHIVE-BUILD-PLAN.md),
[acceptance evidence](doc/acceptance.md), and [parity tracker](PARITY.md)
record the remaining release checks and deliberate workflow choices.
