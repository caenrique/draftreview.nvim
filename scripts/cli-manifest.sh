#!/usr/bin/env bash
# Prints the CLI's manifest.json: the version from Cargo.toml plus the protocol and store numbers from compat.json.
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "usage: cli-manifest.sh CARGO_TOML COMPAT_JSON" >&2
  exit 2
fi
cargo_toml=$1
compat=$2

# Only the [package] table's version counts; dependency versions are ignored.
version=$(awk '
  /^\[/ { in_package = ($0 ~ /^\[package\][[:space:]]*$/); next }
  in_package && /^version[[:space:]]*=/ {
    sub(/^version[[:space:]]*=[[:space:]]*"/, "")
    sub(/".*$/, "")
    print
    exit
  }
' "$cargo_toml")
semver='^[0-9]+\.[0-9]+\.[0-9]+$'
if ! [[ $version =~ $semver ]]; then
  echo "no [package] version in $cargo_toml" >&2
  exit 1
fi

manifest=$(jq -n --arg cli "$version" --slurpfile compat "$compat" '
  $compat[0] as $c
  | if ($c.protocols | type) != "object" or ($c.store | type) != "string"
    then error("compat file needs protocols (an object) and store (a string)")
    else {cli: $cli, protocols: $c.protocols, store: $c.store} end
') || exit 1
printf '%s\n' "$manifest"
