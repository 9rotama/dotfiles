#!/usr/bin/env python3
# PreToolUse hook: .env* ファイルの読み書きを拒否し、.env.example だけ通す。
#
# permissions.deny のパターンでは「.env.example だけ除外」が書けない
# （deny は allow より優先され、[!x] / [^x] も否定として扱われない）ので hook で判定する。
import json
import os
import sys

ALLOWED = {".env.example"}

payload = json.load(sys.stdin)
tool_input = payload.get("tool_input") or {}
path = tool_input.get("file_path") or tool_input.get("notebook_path") or ""
name = os.path.basename(path)

if name.startswith(".env") and name not in ALLOWED:
    json.dump(
        {
            "hookSpecificOutput": {
                "hookEventName": "PreToolUse",
                "permissionDecision": "deny",
                "permissionDecisionReason": f"{name} may contain secrets; only .env.example is readable.",
            }
        },
        sys.stdout,
    )
