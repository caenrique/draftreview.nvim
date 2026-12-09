#!/usr/bin/env bash
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)
script="$root/scripts/changelog-section.sh"
fixture="$root/tests/fixtures/changelog/CHANGELOG.md"
failures=0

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

expect "first section" 0 "- Newest release note." 0.3.0 "$fixture"
expect "section with a subheading" 0 \
  $'- First release note.\n\n### Fixed\n\n- A fix under the first release.' 0.1.0 "$fixture"
expect "empty section in the middle" 1 "" 0.2.0 "$fixture"
expect "missing version" 1 "" 9.9.9 "$fixture"
expect "prefix of a version" 1 "" 0.1 "$fixture"
expect "final section" 0 "- Oldest release note." 0.0.1 "$fixture"
expect "no arguments" 2 ""

if [ "$failures" -ne 0 ]; then
  echo "changelog-section: $failures failed" >&2
  exit 1
fi
echo "changelog-section: all tests passed"
