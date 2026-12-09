#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
script="$root/scripts/cli-manifest.sh"
fixtures="$root/tests/fixtures/manifest"
failures=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

# expect NAME WANT_STATUS WANT_OUTPUT ARGS...
expect() {
  local name=$1 want_status=$2 want=$3 got status=0
  shift 3
  got=$("$script" "$@" 2>/dev/null) || status=$?
  if [ "$status" -ne "$want_status" ]; then
    echo "FAIL $name: want status $want_status got $status" >&2
    failures=$((failures + 1))
  elif [ "$got" != "$want" ]; then
    echo "FAIL $name: want [$want] got [$got]" >&2
    failures=$((failures + 1))
  fi
}

expect "manifest" 0 $'{\n  "cli": "0.1.0",\n  "protocols": {\n    "1": 0\n  },\n  "store": "1.0"\n}' \
  "$fixtures/Cargo.toml" "$fixtures/compat.json"
expect "compat without store" 1 "" "$fixtures/Cargo.toml" "$fixtures/bad-compat.json"

printf '[dependencies.x]\nversion = "1"\n' > "$tmp/Cargo.toml"
cp "$fixtures/compat.json" "$tmp/compat.json"
expect "dependency version is not the package version" 1 "" "$tmp/Cargo.toml" "$tmp/compat.json"
printf '%s\n' '[package]' "version = '0.1.0'" > "$tmp/single-quoted.toml"
expect "single-quoted version is rejected" 1 "" "$tmp/single-quoted.toml" "$fixtures/compat.json"

expect "one argument" 2 "" "$fixtures/Cargo.toml"

if [ "$failures" -ne 0 ]; then
  echo "cli-manifest: $failures failed" >&2
  exit 1
fi
echo "cli-manifest: all tests passed"
