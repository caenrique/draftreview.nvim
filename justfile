# Build, install and check draftreview. Override variables per call
# (`just prefix=/usr/local install`) or through the environment.

prefix := env_var_or_default('DRAFTREVIEW_BIN_PREFIX', env_var('HOME') / '.local')

# Where `build` leaves the CLI binary, relative to the repository root.
binary := 'cli/target/release/draftreview'

# List the available recipes.
[private]
default:
    @{{ just_executable() }} --justfile '{{ justfile() }}' --list

# Build the CLI in release mode.
[working-directory: 'cli']
build:
    cargo build --release

# Build the CLI and copy it to $DRAFTREVIEW_BIN_PREFIX/bin/draftreview.
install: build
    @mkdir -p '{{ prefix }}/bin'
    cp '{{ binary }}' '{{ prefix }}/bin/draftreview'

# Run the CLI tests.
[working-directory: 'cli']
test:
    cargo test

# A run that stops before mini.test exits (a load error, a missing mini.nvim) must fail.
# Run the Lua plugin tests (mini.test) headlessly. DRAFTREVIEW_TEST_BINARY, when set,
# is the CLI build the plugin is tested against, e.g. a released one.
test-lua:
    nvim --headless --noplugin -i NONE -u scripts/minimal_init.lua \
      -c "lua MiniTest.run()" -c "cquit 1"

# Run the shell tests of the scripts in scripts/.
test-scripts:
    scripts/test-select-cli-releases.sh
    scripts/test-changelog-section.sh
    scripts/test-cli-manifest.sh
    scripts/test-check-release.sh

# Needs lua-language-server and jq; tests/ is excluded, see .luarc.json.
# Type-check the Lua code with LuaLS; exits non-zero on findings.
check-lua:
    #!/usr/bin/env bash
    set -euo pipefail
    log="$(mktemp -d)"
    trap 'rm -rf "$log"' EXIT
    # .luarc.json reads the Neovim runtime (the types of `vim`) from $VIMRUNTIME.
    VIMRUNTIME="$(nvim --clean --headless +'lua io.stdout:write(vim.env.VIMRUNTIME)' +q)"
    export VIMRUNTIME
    root='{{ justfile_directory() }}'
    lua-language-server --check "$root" --checklevel=Warning --logpath "$log" >"$log/out" || { cat "$log/out"; exit 1; }
    if [ -f "$log/check.json" ]; then
      jq -r --arg root "file://$root/" '
        to_entries[] | .key as $file | .value[]
        | "\($file | ltrimstr($root)):\(.range.start.line + 1):\(.range.start.character + 1): \(.code): \(.message)"
      ' "$log/check.json"
      exit 1
    fi
    echo "LuaLS: no problems found"

# Rewrite the Rust and Lua sources in place.
fmt:
    cd cli && cargo fmt
    stylua lua plugin tests scripts

# Run clippy on the CLI with warnings as errors.
[working-directory: 'cli']
lint:
    cargo clippy --all-targets -- -D warnings

# Fail when a Rust or Lua source is not formatted. Only reads the files.
[private]
check-format:
    cd cli && cargo fmt --check
    stylua --check lua plugin tests scripts

# Run every read-only check: formatting, lint, tests, script tests, LuaLS and the
# build. Never rewrites a file.
check: check-format lint test test-lua test-scripts check-lua build
