#!/usr/bin/env bash
# Checks that a release tag names a version with a changelog section and, for a CLI tag, the version in cli/Cargo.toml.
set -euo pipefail

if [ $# -lt 1 ] || [ $# -gt 2 ]; then
  echo "usage: check-release.sh TAG [ROOT]" >&2
  exit 2
fi
tag=$1
script_dir=$(cd "$(dirname "$0")" && pwd)
root=${2:-$script_dir/..}
semver='^[0-9]+\.[0-9]+\.[0-9]+$'

case $tag in
  cli-v*) component=cli; version=${tag#cli-v} ;;
  v*) component=plugin; version=${tag#v} ;;
  *)
    echo "tag must be cli-vX.Y.Z or vX.Y.Z: $tag" >&2
    exit 1
    ;;
esac

if ! [[ $version =~ $semver ]]; then
  echo "tag $tag does not end in X.Y.Z" >&2
  exit 1
fi

if [ "$component" = cli ]; then
  changelog=$root/cli/CHANGELOG.md
  # Reading the version through the manifest script also validates compat.json.
  cargo_version=$("$script_dir/cli-manifest.sh" "$root/cli/Cargo.toml" "$root/cli/compat.json" | jq -r '.cli')
  if [ "$cargo_version" != "$version" ]; then
    echo "$tag: cli/Cargo.toml has version $cargo_version" >&2
    exit 1
  fi
  # A stale lock fails the --locked release build, which runs only after the tag is pushed.
  lock_version=$(awk '
    /^\[\[package\]\]/ { in_draftreview = 0 }
    /^name = "draftreview"$/ { in_draftreview = 1 }
    in_draftreview && /^version = / { gsub(/^version = "|"$/, ""); print; exit }
  ' "$root/cli/Cargo.lock")
  if [ "$lock_version" != "$version" ]; then
    echo "$tag: cli/Cargo.lock has draftreview version ${lock_version:-none}" >&2
    exit 1
  fi
else
  changelog=$root/CHANGELOG.md
fi

"$script_dir/changelog-section.sh" "$version" "$changelog" > /dev/null
echo "$tag: version $version and changelog section are ready"
