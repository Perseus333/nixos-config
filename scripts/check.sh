#!/usr/bin/env bash

set -euo pipefail

repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fail=0

hosts_raw="$(nix eval --raw "$repo#nixosConfigurations" \
  --apply 'n: builtins.concatStringsSep "\n" (builtins.attrNames n)')"
mapfile -t hosts <<< "$hosts_raw"

for host in "${hosts[@]}"; do
  echo "==> $host"
  if ! nix build "$repo#nixosConfigurations.$host.config.system.build.toplevel" --no-link; then
    fail=1
  fi
done

if ! "$repo/scripts/update-ivy-docs.sh" --check; then
  fail=1
fi

exit "$fail"
