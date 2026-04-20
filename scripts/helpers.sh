#!/usr/bin/env bash
# Shared helpers.

cache_dir() {
  printf '%s/claude-tmux-statusline' "${XDG_CACHE_HOME:-$HOME/.cache}"
}

file_age() {
  local file="$1"
  if [[ ! -f "$file" ]]; then
    printf '999999999'
    return
  fi
  local mtime
  if stat -c %Y "$file" >/dev/null 2>&1; then
    mtime=$(stat -c %Y "$file")
  else
    mtime=$(stat -f %m "$file")
  fi
  printf '%d' "$(( $(date +%s) - mtime ))"
}

color_by_quota() {
  local pct="$1"
  if (( pct >= 90 )); then
    printf 'red'
  elif (( pct >= 75 )); then
    printf 'yellow'
  else
    printf 'default'
  fi
}

format_tokens() {
  local n="$1"
  if (( n >= 1000000 )); then
    printf '%dM' $(( n / 1000000 ))
  elif (( n >= 1000 )); then
    printf '%dk' $(( n / 1000 ))
  else
    printf '%d' "$n"
  fi
}

format_duration() {
  local seconds="$1"
  local hours=$(( seconds / 3600 ))
  local minutes=$(( (seconds % 3600) / 60 ))
  local secs=$(( seconds % 60 ))
  if (( hours > 0 )); then
    printf '%dh%dm' "$hours" "$minutes"
  elif (( minutes > 0 )); then
    printf '%dm%ds' "$minutes" "$secs"
  else
    printf '%ds' "$secs"
  fi
}

iso_to_epoch() {
  local iso="$1"
  local epoch
  epoch=$(date -d "$iso" +%s 2>/dev/null) && { printf '%d' "$epoch"; return; }
  epoch=$(date -j -f "%Y-%m-%dT%H:%M:%SZ" "${iso%.*}Z" +%s 2>/dev/null) && { printf '%d' "$epoch"; return; }
  printf '0'
}

join_by() {
  local sep="$1"; shift
  local first=1 out=""
  local item
  for item in "$@"; do
    [[ -z "$item" ]] && continue
    if (( first )); then
      out="$item"
      first=0
    else
      out="$out$sep$item"
    fi
  done
  printf '%s' "$out"
}

maybe_refresh() {
  local fetcher="$1"
  local cache="$2"
  local ttl="$3"
  if (( $(file_age "$cache") >= ttl )); then
    ( "$fetcher" >/dev/null 2>&1 & )
  fi
}
