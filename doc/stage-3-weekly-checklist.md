# Stage 3 daily-driver checklist

Use the candidate for a week of ordinary editing. The goal is to find out
which parts of the editing setup earn their place and where you reach for your
old setup. A single example of recurring friction is enough to report.

## Before day 1

- [ ] Record the dates, terminal, and Vim version.
- [ ] Create a temporary trial directory once. Reuse the same directory for the
  week so Vim can reopen files at their saved position and load persistent undo.

```bash
trial_dir=$(mktemp -d /tmp/kickstart-vim-week.XXXXXXXX) &&
  mkdir -p "$trial_dir"/{home,config,data,cache,state,tmp} &&
  printf 'Trial directory: %s\n' "$trial_dir"
```

Keep the printed path for new shells. Set `trial_dir` to that path and define
this function again in each new Bash shell. Run it from the project you want to
edit. The genuine Vim binary is explicit because `vim` on this machine resolved
to Neovim during the stage 3 checks.

```bash
stage3() {
  if [[ ! -d "${trial_dir:-}/home" || -z ${trial_dir:-} ]]; then
    printf '%s\n' 'Set trial_dir to your existing trial directory.' >&2
    return 1
  fi
  env -u VIM -u VIMRUNTIME -u MYVIMRC -u VIMINIT -u EXINIT \
    HOME="$trial_dir/home" \
    XDG_CONFIG_HOME="$trial_dir/config" \
    XDG_DATA_HOME="$trial_dir/data" \
    XDG_CACHE_HOME="$trial_dir/cache" \
    XDG_STATE_HOME="$trial_dir/state" \
    TMPDIR="$trial_dir/tmp" \
    /nix/store/xkalksmgzgzfic8np09z028rmzdb7dfk-vim-full-9.2.0541/bin/vim \
    -u /home/cm/Code/kickstart.vim/.vimrc "$@"
}

stage3 -- path/to/a/file.py
```

File saves write to the actual paths you open. Swap is disabled in stage 3, so
save regularly and use a scratch file for experiments. To switch back, save
your work, quit, and use your usual launcher.

## Day 1 · Establish a baseline

- [ ] In the candidate, run `:scriptnames` and `:set viminfofile? undodir?`.
  Confirm the loaded vimrc is `/home/cm/Code/kickstart.vim/.vimrc` and the
  history and undo paths are under your trial directory.
- [ ] Open two splits. Enter Insert mode and press Escape. Try
  `Ctrl-H/J/K/L`. Check mode labels, active and inactive contrast, focus, and
  whether Escape feels immediate in your terminal.
- [ ] In a scratch file containing `red green blue`, type
  `gg0ciwX<Esc>w.`. Expect `X X blue`. Press `u` and expect
  `X green blue`.
- [ ] On a word, press `Space a [`. Search for another word, then press `.`.
  Expect the same brackets without a new prompt. Start `Space a` again and
  press Escape. Check that the buffer stays unchanged.
- [ ] Save an edit in a scratch file using `Space w`. Put the cursor partway
  down the file, quit Vim, then reopen it with `stage3`. Check the position
  and try `u` to confirm undo from the previous session. Quit the scratch
  buffer with `:q!` to discard the undo experiment.

## Throughout the week

- [ ] Edit Bash, Python, and Vimscript files as they come up. Record any
  indentation, highlighting, or `Ctrl-N` completion issue with the filetype
  and the keys that reproduce it. Mark a language as untried if it never comes up.
- [ ] Use dot after moving or searching during real work. Capture an edit where
  the repeat or undo behaves differently from what you expected.
- [ ] Notice whether relative numbers, cursor highlighting, the scroll margin,
  and the Habamax colors help or interrupt your work, especially in small splits.
- [ ] Note the first two navigation actions you reach for most often. For
  example, finding a file by name, finding text across a project, or switching
  back to an open buffer. These examples will guide stage 4.
- [ ] When you leave Vim to check, run, or test code, record what you wanted to
  run and where you needed the result. The Space menu and search belong to
  stage 4. The language commands belong to stage 5.
- [ ] If you switch back to your usual editor, jot down what triggered it.
  Include the filetype, key sequence, what you expected, and what happened.

## End of week · Report back

```text
Dates and terminal
Languages actually edited
What felt good enough to keep
Biggest friction and how to reproduce it
Two navigation actions I missed most
One check, run, or test workflow I want to keep simple
Would I keep using stage 3? Why?
```
