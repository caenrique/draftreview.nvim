#!/usr/bin/env bash
# Prints the notes under one "## VERSION" heading of a changelog.
set -euo pipefail

if [ $# -ne 2 ] || [ -z "$1" ]; then
  echo "usage: changelog-section.sh VERSION FILE" >&2
  exit 2
fi
version=$1
file=$2

# The heading must match exactly, so 0.1 never selects the 0.1.0 section.
if ! notes=$(awk -v heading="## $version" '
  $0 == heading { found = 1; next }
  found && /^## / { exit }
  found { print }
  END { exit !found }
' "$file" | sed '/[^[:space:]]/,$!d'); then
  echo "no ## $version section in $file" >&2
  exit 1
fi
if [ -z "$notes" ]; then
  echo "## $version section in $file is empty" >&2
  exit 1
fi
printf '%s\n' "$notes"
