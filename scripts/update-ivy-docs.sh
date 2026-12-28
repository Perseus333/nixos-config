#!/usr/bin/env bash
# Regenerate docs/ivy-options.md; --check exits 1 if it is stale.

set -euo pipefail

repo="$HOME/nixos"
target="$repo/docs/ivy-options.md"
check=false

case "${1:-}" in
  --check) check=true ;;
  "") ;;
  *) echo "usage: update-ivy-docs [--check]" >&2; exit 2 ;;
esac

doc="$(nix build "$repo#ivy-docs" --no-link --print-out-paths)"
tmp="$(mktemp "$repo/docs/.ivy-options.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

sed -E \
  -e 's|\[/nix/store/[^/]+/([^]]+)\]\([^)]+\)|\1|g' \
  -e 's/^[[:space:]]+$//' \
  "$doc" | cat -s > "$tmp"
chmod 644 "$tmp"

if $check; then
  cmp -s "$tmp" "$target"
  exit
fi

mv "$tmp" "$target"
