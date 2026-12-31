#!/usr/bin/env bash
# シェルのプロンプトが出るのを待ってから、pane にコマンドを入力して実行する。
#
# 使い方:
#   rex-send.sh -s SESSION -b BLOCK [--prompt-timeout SEC] [--wait-url SEC] -- CMD
#
# --wait-url を付けると、実行後に localhost の待ち受け URL が画面に出るまで待ち、
# 見つけた URL を標準出力に出す。時間内に出なければ画面の末尾を標準エラーに出して終了コード 3。
set -euo pipefail

SESSION="" BLOCK="" PROMPT_TIMEOUT=15 URL_TIMEOUT=""
while [ $# -gt 0 ]; do
  case "$1" in
    -s) SESSION=$2; shift 2 ;;
    -b) BLOCK=$2; shift 2 ;;
    --prompt-timeout) PROMPT_TIMEOUT=$2; shift 2 ;;
    --wait-url) URL_TIMEOUT=$2; shift 2 ;;
    --) shift; break ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac
done
CMD=${1:-}
[ -n "$SESSION" ] && [ -n "$BLOCK" ] && [ -n "$CMD" ] || { echo "-s, -b and CMD are required" >&2; exit 2; }

cap() { rex capture -s "$SESSION" -b "$BLOCK" --trim "$@" 2>/dev/null || true; }

# 固定の sleep ではなく、画面に何か出て約 0.45 秒変わらなくなったらプロンプトとみなす。
# 「Last login」だけの時点や、プラグインの遅延読み込みでプロンプトが描き直される途中で送らないため。
prev="" stable=0 deadline=$((SECONDS + PROMPT_TIMEOUT)) ready=0
while [ $SECONDS -lt $deadline ]; do
  cur=$(cap)
  if [ -n "$(printf %s "$cur" | tr -d '[:space:]')" ] && [ "$cur" = "$prev" ]; then
    stable=$((stable + 1))
    [ $stable -ge 3 ] && { ready=1; break; }
  else
    stable=0
  fi
  prev=$cur
  sleep 0.15
done
[ $ready = 1 ] || { echo "shell prompt did not appear in $BLOCK" >&2; cap | tail -5 >&2; exit 1; }

before=$(cap --unwrap)
rex send -s "$SESSION" -b "$BLOCK" "$CMD"
rex send-key -s "$SESSION" -b "$BLOCK" enter

[ -z "$URL_TIMEOUT" ] && exit 0

URL_RE="https?://(localhost|127\.0\.0\.1|0\.0\.0\.0|\[::1\]):[0-9]+(/[^[:space:])\"'>]*)?"
# 送信前の画面と食い違う最初の行から後ろだけを返す。
# 画面全体から探さないのは、capture がスクロールバックも含み、前回の起動時の URL を拾うため。
# 行数で区切らないのは、画面を消去する開発サーバだと行数が減り、新しい URL を見落とすため。
new_output() {
  awk 'NR == FNR { old[FNR] = $0; n = FNR; next }
       !changed && FNR <= n && $0 == old[FNR] { next }
       { changed = 1; print }' <(printf '%s\n' "$before") <(cap --unwrap)
}

deadline=$((SECONDS + URL_TIMEOUT))
while [ $SECONDS -lt $deadline ]; do
  url=$(new_output | grep -oE "$URL_RE" | head -1 || true)
  [ -n "$url" ] && { echo "$url"; exit 0; }
  sleep 0.5
done
echo "no listening URL in $BLOCK within ${URL_TIMEOUT}s" >&2
cap | tail -15 >&2
exit 3
