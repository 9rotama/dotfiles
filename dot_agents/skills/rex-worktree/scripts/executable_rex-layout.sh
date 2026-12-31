#!/usr/bin/env bash
# rex-worktree のタブを 1 回の呼び出しで作る。
# 各 pane はコマンドなしの対話シェルで開き、プロンプトが出てからコマンドを入力する。
#
# 使い方:
#   rex-layout.sh -s SESSION -w WORKTREE -n NAME [--storybook] [--no-focus]
#                 [--chat CMD] [--nvim CMD] [--dev CMD] [--storybook-cmd CMD]
#                 [--wait-url SEC]
#
# --chat / --dev / --storybook-cmd を省いた pane は、シェルのまま残す。
# あとから rex-send.sh で同じ pane にコマンドを送れる。
# --wait-url を付けると、--dev / --storybook-cmd の待ち受け URL も待つ。
# 標準出力に window と block の ID、URL を JSON で出す。
# コマンドの送信に失敗したら終了コード 1、URL が時間内に出なければ 3（どちらも JSON は出す）。
# pane の分割に失敗したら、作りかけのタブを閉じて終了コード 1（JSON は出さない）。
set -euo pipefail

SESSION="" WT="" NAME="" STORYBOOK=0 FOCUS=true
CHAT="" NVIM="nvim ." DEV="" SB_CMD="" URL_TIMEOUT=""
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
    --wait-url) URL_TIMEOUT=$2; shift 2 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
[ -n "$SESSION" ] && [ -n "$WT" ] && [ -n "$NAME" ] || { echo "-s, -w, -n are required" >&2; exit 2; }
[ -d "$WT" ] || { echo "worktree not found: $WT" >&2; exit 2; }

HERE=$(cd "$(dirname "$0")" && pwd)

first_block() { jq -er '.block_ids[0] // .blocks[0].id // .block_id // .id'; }

win_json=$(rex window new -s "$SESSION" "$NAME" -c "$WT" --focus="$FOCUS" --json)
WIN=$(printf %s "$win_json" | jq -er '.window_id // .id')

# この時点の pane はまだシェルだけなので、残さずに閉じてやり直せるようにする
rollback() {
  trap - EXIT
  if rex window close -s "$SESSION" "$WIN" >&2; then
    echo "layout failed; closed $WIN" >&2
  else
    echo "layout failed; could not close $WIN" >&2
  fi
  exit 1
}
trap rollback EXIT

CHAT_B=$(printf %s "$win_json" | first_block)

split() { rex split -s "$SESSION" -b "$1" --split="$2" -c "$WT" --focus=false --json | first_block; }
NVIM_B=$(split "$CHAT_B" right)
DEV_B=$(split "$NVIM_B" below)
SB_B=""
if [ "$STORYBOOK" = 1 ]; then SB_B=$(split "$DEV_B" right); fi
trap - EXIT

# シェルの起動は並行して進むので、送信も pane ごとに並行させる
OUT=$(mktemp -d "${TMPDIR:-/tmp}/rex-layout.XXXXXX")
pids=()
send() { # 名前 block コマンド [rex-send.sh の追加オプション...]
  local name=$1 block=$2 cmd=$3; shift 3
  [ -n "$cmd" ] || return 0
  "$HERE/rex-send.sh" -s "$SESSION" -b "$block" "$@" -- "$cmd" > "$OUT/$name" &
  pids+=($!)
}
send chat "$CHAT_B" "$CHAT"
send nvim "$NVIM_B" "$NVIM"
send dev "$DEV_B" "$DEV" ${URL_TIMEOUT:+--wait-url "$URL_TIMEOUT"}
[ -z "$SB_B" ] || send storybook "$SB_B" "$SB_CMD" ${URL_TIMEOUT:+--wait-url "$URL_TIMEOUT"}
status=0
for p in ${pids[@]+"${pids[@]}"}; do
  rc=0; wait "$p" || rc=$?
  case $rc in
    0) ;;
    3) [ $status = 0 ] && status=3 ;;
    *) status=1 ;;
  esac
done

url() { [ -f "$OUT/$1" ] && cat "$OUT/$1" || true; }
jq -n --arg window "$WIN" --arg chat "$CHAT_B" --arg nvim "$NVIM_B" --arg dev "$DEV_B" --arg storybook "$SB_B" \
  --arg dev_url "$(url dev)" --arg storybook_url "$(url storybook)" \
  'def opt: if . == "" then null else . end;
   {window:$window, chat:$chat, nvim:$nvim, dev:$dev, storybook:($storybook|opt),
    dev_url:($dev_url|opt), storybook_url:($storybook_url|opt)}'
exit $status
