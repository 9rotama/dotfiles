#!/usr/bin/env bash
# Register Claude Code MCP servers at user scope.
# Re-runs on `chezmoi apply` whenever the content of this file changes.

set -euo pipefail

if ! command -v claude >/dev/null 2>&1; then
  echo "[register-claude-mcp] claude CLI not found; skipping" >&2
  exit 0
fi

register() {
  local name="$1"
  shift
  claude mcp remove "$name" -s user >/dev/null 2>&1 || true
  claude mcp add "$name" -s user -- "$@"
}

register chrome-devtools npx chrome-devtools-mcp@latest --autoConnect
