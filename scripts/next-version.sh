#!/bin/sh
# Prints the tag after the latest one: next-version.sh major|minor|patch
set -eu
latest=$(git tag --list 'v*' --sort=-v:refname | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | head -n 1 || true)
IFS=. read -r major minor patch <<EOF
$(echo "${latest:-v0.0.0}" | sed 's/^v//')
EOF
case "${1:-}" in
  major) echo "v$((major + 1)).0.0" ;;
  minor) echo "v$major.$((minor + 1)).0" ;;
  patch) echo "v$major.$minor.$((patch + 1))" ;;
  *) echo "usage: $0 major|minor|patch" >&2; exit 1 ;;
esac
