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

`.github/workflows/ci.yml` runs on every push to a branch and on every pull request, on macOS arm64:

- `check` runs `just check`.
- `test-lua` runs `just test-lua` on Neovim 0.12 and on nightly.
- `compat` runs `just test-lua` against the oldest and the newest published `cli-v*` release in the protocol window, plus the checkout's own build.

To block merges on these jobs, mark `check`, `test-lua (0.12)`, `test-lua (nightly)` and `compat` as required status checks in the branch protection settings.

## Releases

A tag releases one of the two. `cli-vX.Y.Z` releases the CLI; `vX.Y.Z` releases the plugin. Before anything is published, the release workflow checks that the version matches, that the changelog has a `## X.Y.Z` section, and that `CI` passed on the tagged commit. A failed check publishes nothing.

A CLI release has these assets:

- `draftreview-aarch64-apple-darwin` and `draftreview-x86_64-apple-darwin`: the CLI executables, one per architecture. Each is named `draftreview-<Rust target triple>`.
- `manifest.json`: `{"cli", "protocols", "store"}`. The CLI version, the supported protocol majors with their highest minors, and the store schema. The numbers come from `cli/compat.json`.
- `SHA256SUMS`: checksums of the two binaries and the manifest. Check a download with `shasum -a 256 -c --ignore-missing SHA256SUMS` in the download directory. `--ignore-missing` skips the assets you did not download.

CLI releases are not marked Latest, so the plugin release keeps that badge.

To release the CLI:

1. Set the version in `cli/Cargo.toml` and `cli/Cargo.lock`, and add a `## X.Y.Z` section to `cli/CHANGELOG.md`.
2. Push the branch and wait for `CI` to pass on that commit: `gh run list --workflow ci.yml --commit <sha>` shows it.
3. `git tag cli-vX.Y.Z` and `git push origin cli-vX.Y.Z`.

To release the plugin, follow the same steps with the `vX.Y.Z` tag and a `## X.Y.Z` section in `CHANGELOG.md`. The plugin has no version file: its version is the tag and that changelog section.

Protocol and store numbers live in `cli/compat.json`. Edit them there, not in the manifest.
