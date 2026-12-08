# Build kickstart.vim from the archive

Ship one readable `.vimrc` for genuine Vim. Bundle the ten archived startup plugins listed in [the source inventory](vendor/SOURCES.md). Keep the LSP client outside the bundle. Prefer standard Bash shell utilities for external commands, and use one provider per workflow. See the [plugin decisions](DESIGN.md#where-the-archive-plugins-went). Someone should be able to install the vimrc and bundled plugin runtimes, disconnect from the network, press Space to discover the controls, and start editing Bash, Vimscript or Python. Use the archive as the reference for how interaction feels. Use kickstart.nvim's everyday workflows as the parity target. Teach the explicit edit, save, check, run and test workflow first. LSP is a user-installed extension, disabled by default.

Work through the numbered steps in order. Each stage ends with something a reviewer can try. The existing [implementation checklist](implementation.md) describes the previous architecture and includes optional LSP work. This plan governs the archive-based build.

## 1. Capture the baseline

1. In a checkout with Git metadata, inspect `git status --short --untracked-files=normal` and `git ls-files -- vim vim.zip`. Create a build branch from the current revision and record its commit ID for rollback. Keep the archive as a local reference. Before staging anything, exclude the root reference directory and zip from Git. Inspect any already-tracked paths separately. The archive includes editor history, undo data, a backup vimrc and third-party code. Use disposable fixtures for screenshots and test data.
2. Identify the real Vim executable with `vim --version`. Its banner starts with `VIM - Vi IMproved`. Run `VIM_BIN=/absolute/path/to/vim bash tests/run.sh`, substituting that executable. Record the version and results in [acceptance evidence](doc/acceptance.md). The existing suite passes locally on Linux Vim 9.2.0541. Use that result as the regression baseline.
3. Make a small fixture with a Bash script, a Python module, a Vimscript file, and a tracked text file with two edits several lines apart. In the archive setup you already use, walk through the table below. Record keys, what appears, where focus ends up, and what Escape does. Record the upstream kickstart.nvim revision used for comparisons in [the parity tracker](PARITY.md). Give the archive precedence for deliberate interaction choices such as the meaning of the Git diff keys.

| Interaction to capture | Behaviour to reproduce |
|---|---|
| Press Space, pause, then type a group key | Human-readable descriptions, progressive discovery and a fast path for a known sequence |
| Type Space s f, then Space s g | Find a file or matching line, open it with Enter, dismiss with Escape |
| Type Space h d or Space h D | Inspect the current file against the Git index or HEAD respectively, in a split |
| Open a file, edit, then reopen | Relative line numbers, recognisable mode, last editing position and useful scroll context |
| Change text, move, press dot | Apply the same change at the new location, with normal Vim undo behaviour |

## 2. Start the single-file candidate

4. Add a root `.vimrc` alongside the existing `vimrc` for the migration. Start with the archive's section order, selected settings and key groups. Enable one working section at a time. Load only the selected plugin runtimes. Omit its automatic LSP setup, personal paths, clipboard launchers, Markdown automation and global save-time whitespace rewrite. Review provenance and preserve applicable notices before copying any third-party implementation.
5. At the top, document the trial command `vim -u "$PWD/.vimrc"`, the Space leader, `:help`, and recovery via `vim -Nu NONE`. Set the supported Vim version and enable its standard filetype plugins, indentation and syntax. Use true Vim capability checks for optional popup, job, terminal, clipboard and persistent-undo features. Put state outside the project tree. Use named autocommand groups that can be sourced twice.
6. Add the first distribution test. Create a temporary home and empty working directory, install the candidate and its declared bundled plugin runtimes in the temporary home, isolate user Vim state and package paths, and launch the absolute Vim executable from the empty directory. Use `-i NONE` to suppress viminfo and `-n` to suppress swap. Exercise ordinary startup with that home and the explicit `-u` trial path separately. Assert that `:scriptnames` contains only the expected harness, candidate, standard runtime and declared bundled plugin scripts. Repeat with optional programs absent from PATH. The old test runner explicitly loads the old `vimrc` and therefore cannot prove this property.

## 3. Establish editing feel and dot-repeat early

7. Bring over relative numbering, split direction, scroll margin, cursorline, window movement, leader timing and a compact mode-aware statusline. Restore the last cursor position only in ordinary files and only when the saved mark is valid. Use terminal-readable colours and a bundled colour scheme. Open two windows in a real terminal and check mode visibility, inactive-window readability and Escape latency.
8. Preserve Vim's Normal-mode `.` for **the last repeatable change**. Moving or searching between edits must preserve the change that dot will replay. Teach `@:` for repeating an Ex command and `n` for continuing a search. Let vim-repeat handle cooperating plugin edits and delegate ordinary changes to native dot. The archive includes `vim-repeat`, which offers an interface to cooperating plugins. Merely installing it does not make arbitrary mappings repeatable. See `:help single-repeat`, `:help g@` and `:help 'operatorfunc'`.
9. Implement custom repeatable editing actions individually. Prefer native operators with motions or text objects. For a custom operator, prototype `operatorfunc` with `g@`; use Vim's new motion range at each invocation. For a prompted surround action, retain the accepted delimiter for replay and test that dot reuses it without prompting. The existing surround helper asks for a delimiter inside its operator and also edits with `setline()`; copying it does not establish repeat behaviour. Make one invocation one undo step. Publish a custom editing shortcut only after its repeat test passes. Keep whole-buffer formatting and commands that launch programs explicit.
10. Add mapped-input tests to the clean-home harness. Use real keystrokes via `feedkeys(..., 'xt')` for user mappings; `:normal!` bypasses mappings and can hide regressions. Assert final buffer text and, for prompted operations, supply only the keys a user should actually need. Give subprocess tests a timeout.

| Repeat test | Passing result |
|---|---|
| Start with `red green blue`, cursor on the first word. Type `ciwX<Esc>w.` | The line reads `X X blue`. One `u` restores `X green blue`. |
| On `abcdef`, start at column one and type `x2.` | The line reads `def`. An explicit count still works. |
| Change a word, search for a different word, then press dot | The target word receives the prior edit. |
| Run each shipped custom operator on one target and press dot on another | The second target gets the same operation. A single undo reverts only that second change. A subsequent ordinary edit takes over as the dot target. |
| Begin a prompted operation and cancel it | Buffer text stays unchanged. Verify the previous successful edit is still repeatable. |

## 4. Restore discovery and navigation

11. Define the leader shortcuts and their plain-English labels together in the candidate. Register those descriptions with vim-which-key. Verify a pause after Space shows groups, a pause after Space s shows search actions, and fast typing of Space s f goes straight to files. Escape should return to the same window and cursor.
12. Use the bundled Fuzzbox plugin as the sole interactive picker. Keep the bounded scanner for the explicit quickfix command `:Search`. Start with files, project grep, buffers, recent files, help and search within the current buffer. Preserve path and line as data, independently of the label shown. Keep the current directory as the default search root, report scan limits in `:Search`, and document native Ex navigation for builds without popups. Make Space s n open the installed configuration even when the source checkout is absent.
13. Test search in a directory with spaces, duplicate basenames, an empty result and a deliberately low `:Search` scan limit. Verify Enter opens the exact match and Escape restores focus. Keep project search results in quickfix and file-specific checks in the location list. Teach `:copen` and `:lopen` next to their shortcuts. Compare keyboard flow against the stage 1 fixture before adding further pickers.

## 5. Deliver the three language workflows

14. Add buffer-local settings in one filetype section of the candidate. Retain the existing Bash and Python indentation behaviour, set an explicit Vimscript convention, and make re-detection or a filetype switch clear old settings. Open `.bashrc`, a Bash-shebang script, a POSIX shell script, `.vimrc`, a legacy `.vim` file, a Vim9 script and a `.py` file. Assert detection, indentation and native word completion without any interpreter on PATH.
15. Port the existing Bash and Python checks behind `:Check`. For Bash, preserve dialect detection and the existing `bash -n` invocation with startup environment sanitised. For Python, embed the small standard-library checker in the candidate and pass it to the selected Python 3 interpreter using an argument list and `-I -S -c`. Preserve encoding detection, syntax diagnostics, byte-column conversion and zero bytecode writes. Use named paths as individual arguments. Port the current checker tests to the installed entry point so they validate the shipped code.
16. Teach `:Check`, `:Run` and `:Test` in the first walkthrough. Save a Bash or Python script, use `:Check` and `:lopen` to find and fix a syntax error, then use `:Run` when ready to execute it. In a Python project, use `:Test` to run unittest discovery and inspect its exit status. Preserve job cancellation, stale-result rejection, missing-interpreter messages and source-window focus. For Vimscript, teach `:help`, `:messages`, and an explicit way to execute a trusted saved file with Vim. Explain that `:source` runs its contents. Make `:Check` on Vimscript report its supported scope honestly. Extend the symbol picker to recognise legacy `function!` and Vim9 `def` declarations. Test both with small fixtures.
17. Run a valid and an invalid Bash and Python file, a fixture whose top-level code would write a marker, and a path containing spaces. Syntax checking must leave the marker absent. A corrected file clears its old errors. A superseded check must never replace newer diagnostics. Opening or saving a Vimscript fixture must leave its top-level marker absent; explicit execution of that trusted fixture should create it.

### Normal-mode shortcuts for the first walkthrough

Use Space as the default leader and define mappings with `<leader>` so they follow the user's chosen leader. Have each mapping invoke the named command directly. Use these descriptions in the Space menu.

| Keys | Command | Menu label |
|---|---|---|
| Space c | `:Check` | Check syntax |
| Space q | `:lopen` | Open location list |
| Space r | `:Run` | Run current file |
| Space t | `:Test` | Run Python tests |

Keep the existing Space l alias for `:lopen`. In the clean-home fixture, use the actual keys to check a saved file with a syntax error, inspect the location list, run a valid script and start Python unittest discovery. Verify the same mappings after enabling optional LSP.

### Optional LSP after the first walkthrough

- Put one commented setting near the top of the candidate, `" let g:kickstart_lsp = 1`. Treat an absent setting or a value of zero as disabled. Gate all starter-provided LSP loading, server discovery, event hooks and mappings on this setting. Core editing and the three workflow commands must work with the starter alone.
- Give beginners one README recipe. Explain the two pieces they install themselves: a Vim client such as `yegappan/lsp` in Vim’s optional package directory and a language server for the language they want. Show the tested install paths and commands, how to uncomment the setting, restart Vim, open a supported file and verify a definition jump. To switch it off, comment the line again and restart. Startup must never download either component.
- With the switch enabled, load the optional client and register only installed servers. If a prerequisite is missing, give a specific message with the missing component and the README section. Reserve separate keys for optional server actions and preserve the checker’s location list and shortcuts.
- Test the installed candidate in three states. With the client and server installed but the switch off, verify that opening a supported file leaves the optional client unloaded and starts no server. With the switch on and a prerequisite missing, verify startup and the core workflow still succeed. With both installed and the switch on, verify a definition jump and rerun the same check, run and test fixture. Disable the switch, restart, and repeat the off-state check.

## 6. Add Git in the order users encounter risk

18. Start with read-only features. Gate them on available Git and Vim capabilities. Adapt the archive's index and HEAD split-diff interaction, use argument lists, label the compared revision, and open snapshots in read-only scratch buffers. Use vim-gitgutter for signs and hunk actions. Test staged and unstaged changes, a file outside Git, a linked worktree, and a path with spaces. Closing the diff must leave the original buffer and file intact.
19. Add hunk navigation and preview before staging or restore. If a shortcut says “stage this hunk”, test that selecting the second of two hunks changes only that hunk in the index. An interactive whole-file patch prompt needs its own label. For restore, specify whether it changes the buffer or disk, handle unsaved edits and stale diffs explicitly, and test cancellation. Inspect buffer contents, working tree and index independently after each operation.

## 7. Promote the candidate to the public entry point

20. Run the acceptance suite against the installed copy on Linux with the minimum supported full Vim and a current version. Run the same editing and installation fixture on macOS and Git Bash on Windows. Record the actual Vim executable in each result; Git Bash Vim and native Windows Vim are different builds. On Windows include CRLF, spaces, interpreter discovery and the actual terminal's Space/Escape timing. Report untested combinations as pending. Keep test tooling separate from end-user dependencies.
21. Do a real-terminal walkthrough of the five interactions in stage 1. Include fast and slow leader input, repeat after navigation, undo, a missing optional tool and a fresh launch outside Git. Record the observed behaviour and accepted parity differences. Headless tests can verify edits and state; a person needs to judge the menu timing and feel.
22. Switch CI, README and examples to the root `.vimrc`. Give users the trial command first, followed by non-overwriting installation, backup and restoration instructions for each verified platform. Explain what works with Vim alone and which commands use find, grep, Bash, Python or Git. Update design, parity and acceptance documents to match the actual build. Keep explanations of common edits, dot, help and core shortcuts inside the installed file.
23. Retire the old runtime layout only after the installed-config suite passes. Audit references to the old `autoload/`, `after/`, Python helper, plugin installer, LSP hooks and machine-specific paths. Preserve the earlier revision as the rollback point and document migration for users sourcing the old entry point. Review the public file list, license notices and working tree before release.
24. Make a fresh local clone of the release candidate into a path with spaces and repeat the README trial verbatim. Install its `.vimrc` and bundled plugins into a second temporary home, start outside the clone, and repeat the dot, discovery and three-language smoke tests. Verify recovery by restoring the temporary user's previous vimrc. Record the passing revision and platform evidence before tagging a release.
