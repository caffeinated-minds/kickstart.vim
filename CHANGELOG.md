# Changelog

## Unreleased

- Added Vim popup search, key discovery, buffer navigation and Git hunk workflows.
- Added surround editing, snippets, optional formatters and an optional Vim LSP bridge.
- Space Space selects buffers, Esc clears highlights and Space q opens diagnostics.

## 1.0.0 — implementation prepared

- Documented traditional Vimscript configuration and bundled editing features.
- Bash and Python syntax checks with no downloaded tooling.
- Direct argument-list launches, interpreter overrides and virtual-env discovery.
- Asynchronous checks, cancellation, stale-result handling and location lists.
- Explicit script execution and Python unittest discovery in terminal buffers.
- Bounded literal project search, separate from syntax diagnostics.
- Health reporting, local help, extension API and installation/recovery guides.
- Standard-library Python tests and real Vim integration coverage.
- Prepared Linux/macOS CI and native Windows/Git Bash follow-up smoke test.

Validated locally on Linux; see doc/acceptance.md for versions and coverage.
macOS, minimum Vim 9.0 and native Windows validation remain unexecuted here.
No remote release or Git tag has been created in this metadata-free workspace.

This is a new Vim implementation inspired by the kickstart.nvim teaching
approach. It does not promise Neovim plugin feature parity.
