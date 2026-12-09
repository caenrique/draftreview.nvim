#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
script="$root/scripts/check-release.sh"
failures=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# make_repo DIR CARGO_VERSION CLI_NOTES_VERSION PLUGIN_NOTES_VERSION
make_repo() {
  local dir=$1 cargo_version=$2 cli_notes=$3 plugin_notes=$4
  mkdir -p "$dir/cli"
  printf '[package]\nname = "draftreview"\nversion = "%s"\n' "$cargo_version" > "$dir/cli/Cargo.toml"
  cat > "$dir/cli/compat.json" <<'EOF'
{
  "protocols": {
    "1": 0
  },
  "store": "1.0"
}
EOF
  printf '[[package]]\nname = "anyhow"\nversion = "1.0.0"\n\n[[package]]\nname = "draftreview"\nversion = "%s"\n' "$cargo_version" > "$dir/cli/Cargo.lock"
  printf '# Changelog\n\n## %s\n\n- Notes.\n' "$cli_notes" > "$dir/cli/CHANGELOG.md"
  printf '# Changelog\n\n## %s\n\n- Notes.\n' "$plugin_notes" > "$dir/CHANGELOG.md"
}

# expect NAME WANT_STATUS TAG DIR
expect() {
  local name=$1 want=$2 tag=$3 dir=$4 status=0
  "$script" "$tag" "$dir" > /dev/null 2>&1 || status=$?
  if [ "$status" -ne "$want" ]; then
    echo "FAIL $name: $tag want status $want got $status" >&2
    failures=$((failures + 1))
  fi
}

make_repo "$tmp/ok" 0.1.0 0.1.0 0.1.0
expect "cli tag matches" 0 cli-v0.1.0 "$tmp/ok"
expect "plugin tag matches" 0 v0.1.0 "$tmp/ok"
expect "cli tag without patch" 1 cli-v0.1 "$tmp/ok"
expect "prerelease tag" 1 v0.1.0-rc1 "$tmp/ok"
expect "unknown tag family" 1 release-0.1.0 "$tmp/ok"

make_repo "$tmp/cargo-mismatch" 0.2.0 0.1.0 0.1.0
expect "cli tag disagrees with Cargo.toml" 1 cli-v0.1.0 "$tmp/cargo-mismatch"
expect "plugin tag ignores Cargo.toml" 0 v0.1.0 "$tmp/cargo-mismatch"

make_repo "$tmp/lock-mismatch" 0.1.0 0.1.0 0.1.0
printf '[[package]]\nname = "draftreview"\nversion = "0.2.0"\n' > "$tmp/lock-mismatch/cli/Cargo.lock"
expect "cli tag disagrees with Cargo.lock" 1 cli-v0.1.0 "$tmp/lock-mismatch"
expect "plugin tag ignores Cargo.lock" 0 v0.1.0 "$tmp/lock-mismatch"

make_repo "$tmp/no-cli-section" 0.1.0 0.0.9 0.1.0
expect "cli changelog lacks the version" 1 cli-v0.1.0 "$tmp/no-cli-section"
expect "plugin changelog still has it" 0 v0.1.0 "$tmp/no-cli-section"

make_repo "$tmp/no-plugin-section" 0.1.0 0.1.0 0.0.9
expect "plugin changelog lacks the version" 1 v0.1.0 "$tmp/no-plugin-section"
expect "cli changelog still has it" 0 cli-v0.1.0 "$tmp/no-plugin-section"

status=0
"$script" > /dev/null 2>&1 || status=$?
if [ "$status" -ne 2 ]; then
  echo "FAIL no arguments: want status 2 got $status" >&2
  failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then
  echo "check-release: $failures failed" >&2
  exit 1
fi
echo "check-release: all tests passed"
