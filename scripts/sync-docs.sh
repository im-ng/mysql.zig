#!/usr/bin/env bash
# Keep the repository's timeline docs and the VitePress site showing the same
# history. The root files are what the repository shows; docs/ is the canonical
# published site, so each copy is rewritten for its destination before build.
set -eu

# Resolve from the script location so this works no matter where it is called.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"

# Fail before copying anything if the site tree or a source file is missing.
for f in docs/README.md; do
  if [ ! -f "$ROOT/$f" ]; then
    echo "sync-docs: missing $ROOT/$f" >&2
    exit 1
  fi
done

# docs/README.md is excluded from the VitePress build; start.md is its
# published copy, so links to the hub in the timelines must point there.
cp "$ROOT/docs/README.md" "$ROOT/docs/start.md"
