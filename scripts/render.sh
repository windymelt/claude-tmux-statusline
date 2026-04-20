#!/usr/bin/env bash
# Renders a status component for tmux's status-right/left.
# Usage: render.sh <rate_limits|cost|tokens|elapsed|all>

set -u

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$DIR/helpers.sh"

USAGE_CACHE="$(cache_dir)/usage.json"
CCUSAGE_CACHE="$(cache_dir)/ccusage.json"

USAGE_TTL="${CLAUDE_TMUX_USAGE_TTL:-60}"
CCUSAGE_TTL="${CLAUDE_TMUX_CCUSAGE_TTL:-30}"

colored_pct() {
  local raw="$1"
  [[ -z "$raw" || "$raw" == "null" ]] && return
  local pct="${raw%.*}"
  local color
  color=$(color_by_quota "$pct")
  if [[ "$color" == "default" ]]; then
    printf '%d%%' "$pct"
  else
    printf '#[fg=%s]%d%%#[default]' "$color" "$pct"
  fi
}

render_rate_limits() {
  maybe_refresh "$DIR/fetch_usage.sh" "$USAGE_CACHE" "$USAGE_TTL"
  [[ -f "$USAGE_CACHE" ]] || return

  local five seven sonnet
  five=$(jq -r '.five_hour.utilization // empty' "$USAGE_CACHE" 2>/dev/null)
  seven=$(jq -r '.seven_day.utilization // empty' "$USAGE_CACHE" 2>/dev/null)
  sonnet=$(jq -r '.seven_day_sonnet.utilization // empty' "$USAGE_CACHE" 2>/dev/null)

  local p5 p7 ps
  p5=$(colored_pct "$five")
  p7=$(colored_pct "$seven")
  ps=$(colored_pct "$sonnet")

  local joined
  joined=$(join_by '・' "$p5" "$p7" "$ps")
  [[ -z "$joined" ]] && return
  printf '⚡%s' "$joined"
}

render_cost() {
  maybe_refresh "$DIR/fetch_ccusage.sh" "$CCUSAGE_CACHE" "$CCUSAGE_TTL"
  [[ -f "$CCUSAGE_CACHE" ]] || return
  local cost
  cost=$(jq -r '.blocks[0].costUSD // empty' "$CCUSAGE_CACHE" 2>/dev/null)
  [[ -z "$cost" || "$cost" == "null" ]] && return
  printf '$%.2f' "$cost"
}

render_tokens() {
  maybe_refresh "$DIR/fetch_ccusage.sh" "$CCUSAGE_CACHE" "$CCUSAGE_TTL"
  [[ -f "$CCUSAGE_CACHE" ]] || return
  local in_tok out_tok
  in_tok=$(jq -r '.blocks[0].tokenCounts.inputTokens // 0' "$CCUSAGE_CACHE" 2>/dev/null)
  out_tok=$(jq -r '.blocks[0].tokenCounts.outputTokens // 0' "$CCUSAGE_CACHE" 2>/dev/null)
  [[ "$in_tok" == "0" && "$out_tok" == "0" ]] && return
  printf '↥ %s ↧ %s' "$(format_tokens "$in_tok")" "$(format_tokens "$out_tok")"
}

render_elapsed() {
  maybe_refresh "$DIR/fetch_ccusage.sh" "$CCUSAGE_CACHE" "$CCUSAGE_TTL"
  [[ -f "$CCUSAGE_CACHE" ]] || return
  local start_iso start_epoch now elapsed
  start_iso=$(jq -r '.blocks[0].startTime // empty' "$CCUSAGE_CACHE" 2>/dev/null)
  [[ -z "$start_iso" ]] && return
  start_epoch=$(iso_to_epoch "$start_iso")
  (( start_epoch > 0 )) || return
  now=$(date +%s)
  elapsed=$(( now - start_epoch ))
  (( elapsed < 0 )) && return
  printf '◷ %s' "$(format_duration "$elapsed")"
}

render_all() {
  local rl cost tokens elapsed
  rl=$(render_rate_limits)
  cost=$(render_cost)
  tokens=$(render_tokens)
  elapsed=$(render_elapsed)
  join_by '・' "$rl" "$cost" "$tokens" "$elapsed"
}

case "${1:-all}" in
  rate_limits) render_rate_limits ;;
  cost) render_cost ;;
  tokens) render_tokens ;;
  elapsed) render_elapsed ;;
  all) render_all ;;
  *) exit 1 ;;
esac
