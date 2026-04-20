#!/usr/bin/env bash
# Fetches rate-limit usage from Claude Code's undocumented OAuth endpoint
# and writes it to the cache. The endpoint is not public API and may change.

set -u

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$DIR/helpers.sh"

CACHE_DIR="$(cache_dir)"
CACHE="$CACHE_DIR/usage.json"
mkdir -p "$CACHE_DIR"

CREDS="${CLAUDE_CREDENTIALS_FILE:-$HOME/.claude/.credentials.json}"
[[ -f "$CREDS" ]] || exit 0

token=$(jq -r '.claudeAiOauth.accessToken // empty' "$CREDS" 2>/dev/null || true)
[[ -n "$token" ]] || exit 0

tmp=$(mktemp "${CACHE}.XXXXXX")
if curl -sf --max-time 3 \
  -H "Authorization: Bearer $token" \
  -H "anthropic-beta: oauth-2025-04-20" \
  -H "Content-Type: application/json" \
  "https://api.anthropic.com/api/oauth/usage" -o "$tmp"; then
  mv "$tmp" "$CACHE"
else
  rm -f "$tmp"
fi
