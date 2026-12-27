#!/usr/bin/env bash
# rex-worktree のタブを 1 回の呼び出しで作る。
# 各 pane はコマンドなしの対話シェルで開き、プロンプトが出てからコマンドを入力する。
#
# 使い方:
#   rex-layout.sh -s SESSION -w WORKTREE -n NAME [--storybook] [--no-focus]
#                 [--chat CMD] [--nvim CMD] [--dev CMD] [--storybook-cmd CMD]
#
# --chat / --dev / --storybook-cmd を省いた pane は、シェルのまま残す。
# あとから rex-send.sh で同じ pane にコマンドを送れる。
# 標準出力に block ID を JSON で出す。
set -euo pipefail

SESSION="" WT="" NAME="" STORYBOOK=0 FOCUS=true
CHAT="" NVIM="nvim ." DEV="" SB_CMD=""
while [ $# -gt 0 ]; do
  case "$1" in
    -s) SESSION=$2; shift 2 ;;
    -w) WT=$2; shift 2 ;;
    -n) NAME=$2; shift 2 ;;
    --storybook) STORYBOOK=1; shift ;;
    --no-focus) FOCUS=false; shift ;;
    --chat) CHAT=$2; shift 2 ;;
    --nvim) NVIM=$2; shift 2 ;;
    --dev) DEV=$2; shift 2 ;;
    --storybook-cmd) SB_CMD=$2; STORYBOOK=1; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
[ -n "$SESSION" ] && [ -n "$WT" ] && [ -n "$NAME" ] || { echo "-s, -w, -n are required" >&2; exit 2; }
[ -d "$WT" ] || { echo "worktree not found: $WT" >&2; exit 2; }

HERE=$(cd "$(dirname "$0")" && pwd)

first_block() { jq -r '.block_ids[0] // .blocks[0].id // .block_id // .id'; }

win_json=$(rex window new -s "$SESSION" "$NAME" -c "$WT" --focus="$FOCUS" --json)
CHAT_B=$(printf %s "$win_json" | first_block)
WIN=$(printf %s "$win_json" | jq -r '.window_id // .id')

split() { rex split -s "$SESSION" -b "$1" --split="$2" -c "$WT" --focus=false --json | first_block; }
NVIM_B=$(split "$CHAT_B" right)
DEV_B=$(split "$NVIM_B" below)
SB_B=""
[ "$STORYBOOK" = 1 ] && SB_B=$(split "$DEV_B" right)

# シェルの起動は並行して進むので、送信も pane ごとに並行させる
pids=()
[ -n "$CHAT" ] && { "$HERE/rex-send.sh" -s "$SESSION" -b "$CHAT_B" -- "$CHAT" >/dev/null & pids+=($!); }
[ -n "$NVIM" ] && { "$HERE/rex-send.sh" -s "$SESSION" -b "$NVIM_B" -- "$NVIM" >/dev/null & pids+=($!); }
[ -n "$DEV" ] && { "$HERE/rex-send.sh" -s "$SESSION" -b "$DEV_B" -- "$DEV" >/dev/null & pids+=($!); }
[ -n "$SB_CMD" ] && [ -n "$SB_B" ] && { "$HERE/rex-send.sh" -s "$SESSION" -b "$SB_B" -- "$SB_CMD" >/dev/null & pids+=($!); }
status=0
for p in ${pids[@]+"${pids[@]}"}; do wait "$p" || status=1; done

jq -n --arg window "$WIN" --arg chat "$CHAT_B" --arg nvim "$NVIM_B" --arg dev "$DEV_B" --arg storybook "$SB_B" \
  '{window:$window, chat:$chat, nvim:$nvim, dev:$dev, storybook:(if $storybook=="" then null else $storybook end)}'
exit $status
