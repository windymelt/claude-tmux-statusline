#!/usr/bin/env bash
# tpm entry point. Replaces #{claude_*} placeholders in status-left/right
# with command interpolations that run scripts/render.sh.

DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

placeholders=(
  "#{claude_rate_limits}"
  "#{claude_cost}"
  "#{claude_tokens}"
  "#{claude_elapsed}"
  "#{claude_status}"
)
commands=(
  "#($DIR/scripts/render.sh rate_limits)"
  "#($DIR/scripts/render.sh cost)"
  "#($DIR/scripts/render.sh tokens)"
  "#($DIR/scripts/render.sh elapsed)"
  "#($DIR/scripts/render.sh all)"
)

update_option() {
  local option="$1"
  local current
  current=$(tmux show-option -gqv "$option")
  [[ -z "$current" ]] && return
  local new="$current"
  local i
  for (( i=0; i<${#placeholders[@]}; i++ )); do
    new="${new//${placeholders[$i]}/${commands[$i]}}"
  done
  [[ "$new" != "$current" ]] && tmux set-option -gq "$option" "$new"
}

update_option status-right
update_option status-left
