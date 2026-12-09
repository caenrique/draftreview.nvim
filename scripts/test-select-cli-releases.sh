#!/usr/bin/env bash
# Checks select-cli-releases.sh against the fixture releases and its edge cases.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
script="$root/scripts/select-cli-releases.sh"
window="$root/tests/fixtures/cli-releases/window"
failures=0

expect() {
  local name=$1 majors=$2 dir=$3 want=$4 got
  if ! got=$("$script" "$majors" "$dir"); then
    echo "FAIL $name: script exited non-zero" >&2
    failures=$((failures + 1))
  elif [ "$got" != "$want" ]; then
    echo "FAIL $name: want [$want] got [$got]" >&2
    failures=$((failures + 1))
  fi
}

# 0.11.0 is outside the window; 0.10.0 sorts after 0.9.0 only with a version sort.
expect "lowest and highest of protocol 1" 1 "$window" $'cli-v0.9.0\ncli-v0.10.0\ncheckout'
# A single qualifying release is printed once, so the job runs it once.
expect "single qualifying release" 2 "$window" $'cli-v0.11.0\ncheckout'
expect "no qualifying release" 3 "$window" "checkout"
expect "both protocols" 1,2 "$window" $'cli-v0.9.0\ncli-v0.11.0\ncheckout'
expect "missing releases directory" 1 "$window/does-not-exist" "checkout"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/cli-v0.1.0"
printf '{' > "$tmp/cli-v0.1.0/manifest.json"
if "$script" 1 "$tmp" >/dev/null 2>&1; then
  echo "FAIL malformed manifest: script exited zero" >&2
  failures=$((failures + 1))
fi

if [ "$failures" -ne 0 ]; then
  echo "select-cli-releases: $failures failed" >&2
  exit 1
fi
echo "select-cli-releases: all tests passed"
