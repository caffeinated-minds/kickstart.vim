# Kickstart workflow parity tracker

Baseline assessed on 2026-12-02 against the Vim runtime saved in NixOS commit `7f6ab09`. The target is the default upstream user experience for everyday editing, with Bash and Python as the two supported language workflows. Personal cortadOS theme changes are a separate comparison. [Upstream configuration](https://github.com/nvim-lua/kickstart.nvim/blob/master/init.lua) · [Design decisions](DESIGN.md) · [Implementation checklist](implementation.md)

## Current archive-based build

The [five-minute walkthrough](README.md#make-it-yours-in-five-minutes) teaches
a persistent option change and a shortcut rebind. Search discovery uses
Fuzzbox for commands, mappings, picker selection and literal Visual grep.
Git shortcuts include saved-line blame, inline hunk preview and file/repository
quickfix lists. Surround supports adding a pair around a word and changing or
deleting an enclosing pair with dot-repeat. See the [current keys](README.md#first-workflow).

## Historical Stage 3 comparison

The archive comparison is based on reading `vim/vimrc` and its bundled help
and picker bindings. Live observations from the archive are pending. The
upstream comparison uses revision `626c660f54054953e630bef85fdf65e159c7516a`.
Its defaults include a Space leader, 300 ms mapping timeout, Ctrl-H/J/K/L
window movement and a 10-line scroll margin. The candidate keeps the archive's
eight-line margin and enabled relative numbers. [Pinned kickstart.nvim config](https://raw.githubusercontent.com/nvim-lua/kickstart.nvim/626c660f54054953e630bef85fdf65e159c7516a/init.lua)

| Interaction | Archive reference | Stage 3 candidate |
|---|---|---|
| Space, then a group key | A pause can open the floating which-key menu. Search and Git have their own groups. Escape is a configured menu exit. | The starter's mapping table drives the popup menu. Fast typing goes straight to the action. |
| Space s f and Space s g | Open the file and grep pickers. Enter selects the result. Escape dismisses the picker. | Vim ranks filenames and runs bounded literal grep. Enter opens the exact path or line. Grep also publishes quickfix results. |
| Space h d and Space h D | Compare with the index or HEAD in a left-hand split. The diff function returns focus to the original window. | Both comparisons open read-only snapshots and return focus to the source. Stage patches through Git's file-wide prompt. Restore affects the buffer until an explicit write. |
| Edit and reopen | Relative numbers, a mode label in the active split, and a saved cursor line. The archive uses Catppuccin Frappé. | Relative numbers, an active mode label, and restoration of a valid saved line and column. The colors come from Vim's bundled Habamax theme. |
| Edit, move and press dot | Native dot and the bundled vim-repeat interface for cooperating mappings. | Native dot plus Space a to wrap an inner word. Repeat reuses the accepted pair. Escape preserves the previous successful change. |
| Check, run, and test | Most language shortcuts lead to LSP diagnostics and formatting. | Explicit Bash and Python syntax checks, saved-file execution, and Python unittest discovery. Vimscript can be executed explicitly. LSP is opt-in and has separate keys. |

## Earlier runtime assessment

The following sections describe the pre-migration `vimrc` and its adjacent
runtime files. The default entry point for the archive-based build is
[the standalone .vimrc](.vimrc).

### Which version was tested?

At assessment time, plain `vk` and the active Home Manager link loaded the earlier runtime. In that version Space sf was unmapped. Run the saved version from the directory you want to search:

```bash
vk -u "$HOME/nixos-config/home-files/config/kickstart.vim/vimrc"
```

Inside Vim, `:verbose nmap <Space>sf` shows the mapping and where it was defined. `:pwd` shows the search root. A local source commit, a successful Nix build, and an activated system generation are three distinct states.

## Evidence and status

The original Linux comparison in the NixOS checkout returned 174 files from the Vim scanner and 170 from Telescope's preferred backend on that machine, `rg --files`. Vim reached no limit. Its four extra entries were the root `.gitignore` and the starter's `.gitattributes`, `.github/workflows/test.yml`, and `.gitignore`. These counts describe that checkout on that day. A small fixture with known expected paths will be a better release test.

The saved launcher was exercised in a terminal with Space sf, typing a partial filename and opening a nested path containing a space. Six Python tests and the Linux Vim integration suite passed at baseline. The suite exercised picker selection/resume, Git navigation, surround editing, formatting when tools were available, and LSP mapping attachment/detachment. Live language-server operation, macOS, native Windows and the minimum Vim version still need separate evidence. [Existing acceptance record](doc/acceptance.md)

“Partial” means the workflow exists with a user-visible difference. “Open” identifies missing behavior. “Retain” records an intentional feature or constraint. The identifiers link each finding to work in the implementation checklist.

| ID | Baseline | Observed difference and impact |
|---|---|---|
| S1 | Partial | Space sf includes dotfiles and traverses hidden directories. Fixed exclusions skip names such as build at every level, even if tracked. Nested ignore rules, negations and user Git excludes are absent. Both tools return file paths. Telescope's ignore behavior depends on its file-list backend. |
| S2 | Partial | Our project scan uses defaults of 2,000 files, 10,000 entries, 1,000 directories and depth eight. Content search also caps matches at 500 and skips files over 1 MiB, over its 20,000-line limit, or containing NUL. Symlinks are skipped. The popup's separate 500-row display limit allows further filtering of collected filenames. Typing cannot recover files the scanner never examined. |
| S3 | Partial | Space sg rescans synchronously after a short debounce. Matching is literal and case-sensitive. Telescope live grep runs an external job with regex and smart case. The existing literal quickfix command, :Search, is independently useful. |
| S4 | Partial | Space sw seeds another project grep. Upstream captures a word or selection, then refines the results. Visual sw in Vim overwrites the unnamed register and rejects multiline input. |
| S5 | Partial | Space s/ fuzzy-searches loaded, listed buffers, including unsaved and unnamed buffers. Telescope greps open file paths on disk. Space / searches the current buffer in both editors, but Vim scores the line-number label and generally jumps to column one. |
| S6 | Partial | Space sn searches the loaded runtime and skips symlinks. Upstream searches the user's config directory and enables following symlinks. The Nix-built Vim runtime is read-only. |
| P1 | Partial | Ctrl-L gives up to nine lines of temporary preview. Telescope commonly previews on selection. Native fuzzy ranking differs. Enter opens one item. Split/tab actions, multi-select and sending selected results to quickfix are missing. |
| P2 | Partial | Space sr retains kind/query and rebuilds in the current context. Selection and original scope can be lost. Space ss lists our providers, sk displays raw mappings, sc prepares an Ex command. Recent files come from Vim history and are filtered by readability. |
| P3 | Partial | Pausing after Space opens a searchable list of Normal mappings and their implementation. Which-key shows descriptions and valid continuations at each prefix. |
| G1 | Partial | Signs mark the start of each saved, unstaged hunk. Unsaved changes, ordinary untracked files and external index updates can be absent or stale. [c and ]c navigate that snapshot. |
| G2 | Partial | Space hs/hr open git add -p or git restore -p for the file. Git chooses the first prompt. Upstream targets the cursor hunk or the selected lines. Space hS stages a saved file and hR confirms file restore. |
| G3 | Partial | hp and hd show the same file-wide diff, hi a file-wide word diff. Upstream has hunk preview, inline preview and a diff view. hD compares with HEAD here and with its parent upstream. A clean file changed in HEAD exposes the difference. |
| G4 | Open | hb gives terminal blame for one line and hq lists current-file hunks. Repo-wide hQ, blame and word-diff toggles tb/tw, and the ih hunk text object are absent. |
| L1 | Partial | Without a server, grr is text search, grd/grD use Vim declaration search, gO uses line patterns and gW uses an existing tags file. Selecting a duplicate tag name can open the wrong definition. With an optional client and server, mappings change on attachment. Visual code actions, the hint toggle and a verified live session are outstanding. |
| L2 | Partial | :Check parses saved Bash/Python source. Space sd reads the current window's location list, which can contain unrelated results. Upstream diagnostics can include semantic errors, severity, inline messages and a float on jump. |
| L3 | Partial | Space f runs a synchronous whole-buffer formatter. Ruff isolated mode ignores project settings. shfmt uses the buffer indent width. Upstream Conform offers Normal/Visual formatting, async execution and LSP fallback. Save formatting is off by default in both baselines. |
| E1 | Partial | Vim has word/path completion and three static templates per language. Blink and LuaSnip combine completion sources, documentation and navigable snippet fields. |
| E2 | Partial | Vim uses runtime syntax and indent scripts, with indentation sampled from up to 200 lines. Tree-sitter uses parsers and indent queries. Common surround operations work in Vim. mini.ai and mini.surround offer additional objects, searches and surround types. |
| E3 | Partial | Measured Vim mapping timeout/update interval/scroll margin were 1,000 ms/4,000 ms/4 lines. Upstream sets 300 ms/250 ms/10 lines. Whitespace display and permanent sign column are enabled upstream. Vim lacks the configured live substitution split. |
| E4 | Retain/partial | Vim uses its default dark scheme and a lightweight statusline. Upstream uses Tokyo Night, mini.statusline, TODO annotations and LSP progress. Personal Neovim uses cortadOS theme selection. Bundled commenting and yank highlighting vary by Vim build. |
| R1 | Retain | Offline base, Bash/Python syntax checks, explicit run and unittest commands, optional Git and optional formatters. No default language-server, parser, font or plugin installation. Upstream's active language tooling emphasizes Lua. Bash/Python semantic servers are not an upstream default to reproduce. |
| R2 | Open | Linux runtime exercised. macOS with current Bash, intended Vim 9.0 minimum, and native Windows/Git Bash still have distinct validation needs. |

## Updating the tracker

When a behavior changes, update its row with the resulting behavior, the source revision, the platform and the passing test or manual reproduction. Keep intentional differences visible after release. Record the active generation separately from the tested source revision.

Implementation evidence lives in the [Vim mappings](vimrc), [scanner and checks](autoload/kickstart.vim), [picker](autoload/picker.vim), [Git integration](autoload/ksgit.vim), [language integration](autoload/kslanguage.vim) and [surround implementation](autoload/surround.vim). Upstream search details live in [Telescope file discovery](https://github.com/nvim-telescope/telescope.nvim/blob/master/lua/telescope/builtin/__files.lua) and [Telescope grep defaults](https://github.com/nvim-telescope/telescope.nvim/blob/master/lua/telescope/config.lua).
