#!/usr/bin/env bash
# Prints the CLI builds the plugin is tested against, one per line: the lowest
# and the highest release whose manifest supports one of the given protocol
# majors, then `checkout`, the build of the checkout itself. With no qualifying
# release it prints only `checkout`.
#
# Usage: select-cli-releases.sh MAJORS RELEASES_DIR
#   MAJORS        comma-separated protocol majors the plugin speaks, e.g. "1" or "1,2"
#   RELEASES_DIR  one directory per release tag, each holding its manifest.json
#
# A malformed manifest is an error, not a release that is skipped.
set -euo pipefail

if [ $# -ne 2 ] || [ -z "$1" ]; then
  echo "usage: select-cli-releases.sh MAJORS RELEASES_DIR" >&2
  exit 2
fi

majors_json=$(printf '%s' "$1" | jq -Rc 'split(",")')
releases_dir=$2

matching=""
for dir in "$releases_dir"/*/; do
  [ -d "$dir" ] || continue
  tag=$(basename "$dir")
  supported=$(jq -r --argjson majors "$majors_json" \
    '[.protocols | keys[] | IN($majors[])] | any' "$dir/manifest.json")
  if [ "$supported" = "true" ]; then
    matching="$matching$tag"$'\n'
  fi
done

printf '%s' "$matching" | sort -V | sed -n '1p;$p' | uniq
echo checkout
