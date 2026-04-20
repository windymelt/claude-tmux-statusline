#!/usr/bin/env bash
# Fetches active-block cost/token data via the `ccusage` CLI and caches it.

set -u

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$DIR/helpers.sh"

CACHE_DIR="$(cache_dir)"
CACHE="$CACHE_DIR/ccusage.json"
mkdir -p "$CACHE_DIR"

CMD="${CLAUDE_TMUX_CCUSAGE_CMD:-pnpm dlx ccusage@latest}"

tmp=$(mktemp "${CACHE}.XXXXXX")
if $CMD blocks --active --json --offline >"$tmp" 2>/dev/null; then
  mv "$tmp" "$CACHE"
else
  rm -f "$tmp"
fi
