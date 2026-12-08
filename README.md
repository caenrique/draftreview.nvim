# draftreview.nvim

A Neovim plugin for reviewing code, or any other text, and sending the review to GitHub or to AI agents.

The core is `draftreview`, a Rust CLI in `cli/` that stores the reviews and submits them. Neovim is one interface to it: agents and other programs can use the CLI directly.

## Prerequisites

`just check` needs these on `PATH`:

- `just`
- `rustup`, which installs the Rust toolchain pinned in `rust-toolchain.toml` with `rustfmt` and `clippy`
- `stylua`
- `lua-language-server`
- `jq`
- Neovim 0.12 or later

## Recipes

Run `just` to list them.

- `just check`: every read-only check: formatting, `clippy`, `cargo test`, `test-lua`, `test-scripts`, `check-lua` and the build. Never rewrites a file.
- `just fmt`: rewrite the Rust and Lua sources in place.
- `just build`: build the CLI to `cli/target/release/draftreview`.
- `just install`: build and copy the CLI to `$DRAFTREVIEW_BIN_PREFIX/bin/draftreview`. The prefix defaults to `~/.local`.
- `just test`: run the CLI tests.
- `just test-lua`: run the Lua tests with mini.test, headless. The pinned mini.nvim is cloned into the gitignored `deps/` on first run.
- `just test-scripts`: run the shell tests of the scripts in `scripts/`.
- `just check-lua`: type-check the Lua code with LuaLS.
- `just lint`: run `clippy` with warnings as errors.

## CI

`.github/workflows/ci.yml` runs on every push and pull request, on macOS arm64:

- `check` runs `just check`.
- `test-lua` runs `just test-lua` on Neovim 0.12 and on nightly.
- `compat` runs `just test-lua` against each published `cli-v*` release that supports the plugin's protocol majors. With no such release, it runs against the checkout's build.

To block merges on these jobs, mark `check`, `test-lua (0.12)`, `test-lua (nightly)` and `compat` as required status checks in the branch protection settings.
