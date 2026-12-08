# Bundled Vim runtimes

These ten plugins come from the archive lockfile. Runtime code, help and upstream license notices ship locally. The Fuzzbox integration records its local changes in [SOURCE.md](fuzzbox/SOURCE.md). The bundled vim-which-key parser reads mapping output with verbosity disabled and skips empty entries so that Vim’s verbose mode also supports shortcut discovery.

| Directory | Upstream | Revision |
|---|---|---|
| bullets.vim | [dkarter/bullets.vim](https://github.com/dkarter/bullets.vim) | `81570b98ca44b4100b3ddcf8d9ca74b9a9b0c884` |
| catppuccin | [catppuccin/vim](https://github.com/catppuccin/vim) | `5c988d5acb4759e020eef04b036f6eab8fbb3e3a` |
| fuzzbox | [Donaldttt/fuzzyy](https://github.com/Donaldttt/fuzzyy) | `d757bb71d33e9a754edc9588b315cee173584b07` |
| targets.vim | [wellle/targets.vim](https://github.com/wellle/targets.vim) | `6325416da8f89992b005db3e4517aaef0242602e` |
| vim-gitgutter | [airblade/vim-gitgutter](https://github.com/airblade/vim-gitgutter) | `90b75207bd9b55d8ac4af15f72b4e935462014d0` |
| vim-repeat | [tpope/vim-repeat](https://github.com/tpope/vim-repeat) | `65846025c15494983dafe5e3b46c8f88ab2e9635` |
| vim-sleuth | [tpope/vim-sleuth](https://github.com/tpope/vim-sleuth) | `be69bff86754b1aa5adcbb527d7fcd1635a84080` |
| vim-table-mode | [dhruvasagar/vim-table-mode](https://github.com/dhruvasagar/vim-table-mode) | `bb025308a45c67c7c8f0763ba37bc2ee3f534df0` |
| vim-unimpaired | [tpope/vim-unimpaired](https://github.com/tpope/vim-unimpaired) | `db65482581a28e4ccf355be297f1864a4e66985c` |
| vim-which-key | [liuchengxu/vim-which-key](https://github.com/liuchengxu/vim-which-key) | `72a4267b46a76f541b3e9500a7503575575d4f57` |

The bundled GitGutter quickfix commands scope the diff to the active file’s repository, pass its path literally, and read paths from patch headers so filenames containing spaces are preserved.
