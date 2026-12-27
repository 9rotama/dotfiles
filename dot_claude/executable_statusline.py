#!/usr/bin/env python3
import json
import os
import subprocess
import sys
import tempfile
from datetime import datetime, timezone
from pathlib import Path

OUT = Path(os.environ.get("RUNCAT_OUT_FILE", str(Path.home() / ".claude" / "runcat-usage.json")))

# ~/.claude/themes/catppuccin-{mocha,latte}.json と対応させる
PALETTES = {
    "mocha": {
        "MAUVE": (203, 166, 247),
        "BLUE": (137, 180, 250),
        "PINK": (245, 194, 231),
        "GREEN": (166, 227, 161),
        "YELLOW": (249, 226, 175),
        "PEACH": (250, 179, 135),
        "RED": (243, 139, 168),
        "OVERLAY": (127, 132, 156),
        "SURFACE": (69, 71, 90),
    },
    "latte": {
        "MAUVE": (136, 57, 239),
        "BLUE": (30, 102, 245),
        "PINK": (234, 118, 203),
        "GREEN": (64, 160, 43),
        "YELLOW": (223, 142, 29),
        "PEACH": (254, 100, 11),
        "RED": (210, 15, 57),
        "OVERLAY": (108, 111, 133),
        "SURFACE": (172, 176, 190),
    },
}


def current_flavor():
    try:
        theme = json.loads((Path.home() / ".claude" / "settings.json").read_text()).get("theme") or ""
    except Exception:
        theme = ""
    return "latte" if "latte" in theme or theme.startswith("light") else "mocha"


_palette = PALETTES[current_flavor()]
MAUVE = _palette["MAUVE"]
BLUE = _palette["BLUE"]
PINK = _palette["PINK"]
GREEN = _palette["GREEN"]
YELLOW = _palette["YELLOW"]
PEACH = _palette["PEACH"]
RED = _palette["RED"]
OVERLAY = _palette["OVERLAY"]
SURFACE = _palette["SURFACE"]

# NO_COLOR は https://no-color.org/ の慣習。パイプ先が TTY でない場合も装飾を落とす
NO_COLOR = bool(os.environ.get("NO_COLOR"))


def fg(rgb, text, bold=False):
    if NO_COLOR:
        return text
    r, g, b = rgb
    prefix = "\x1b[1m" if bold else ""
    return f"{prefix}\x1b[38;2;{r};{g};{b}m{text}\x1b[0m"


def level_color(value):
    if value >= 90:
        return RED
    if value >= 75:
        return PEACH
    if value >= 50:
        return YELLOW
    return GREEN


def gauge(label, value, width=8):
    if value is None:
        return None
    filled = min(width, max(0, round(value / 100 * width)))
    color = level_color(value)
    bar = fg(color, "█" * filled) + fg(SURFACE, "░" * (width - filled))
    return f"{fg(OVERLAY, label)} {bar} {fg(color, f'{value:.0f}%')}"


def pct(title, value):
    if value is None:
        return None
    return {"title": title, "formattedValue": f"{value:g}%", "normalizedValue": round(value / 100, 4)}


try:
    payload = json.load(sys.stdin)
    if not isinstance(payload, dict):
        payload = {}
except Exception:
    payload = {}

model = (payload.get("model") or {}).get("display_name") or "Claude Code"
cwd = (payload.get("workspace") or {}).get("current_dir") or ""
ctx = (payload.get("context_window") or {}).get("used_percentage")
rate_limits = payload.get("rate_limits") or {}
five = (rate_limits.get("five_hour") or {}).get("used_percentage")
seven = (rate_limits.get("seven_day") or {}).get("used_percentage")

snapshot = {
    "title": "Claude Code",
    "symbol": "staroflife",
    "metrics": [m for m in [
        {"title": "Model", "formattedValue": model},
        pct("Context", ctx),
        pct("5h", five),
        pct("7d", seven),
    ] if m is not None],
    "lastUpdatedDate": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
}
if ctx is not None:
    snapshot["metricsBarValue"] = f"{ctx:g}%"

OUT.parent.mkdir(parents=True, exist_ok=True)
fd, tmp = tempfile.mkstemp(prefix=".runcat-", dir=str(OUT.parent))
with os.fdopen(fd, "w", encoding="utf-8") as f:
    json.dump(snapshot, f, ensure_ascii=False)
os.replace(tmp, OUT)


def git(*args):
    try:
        return subprocess.run(
            ["git", "--no-optional-locks", "-C", cwd, *args],
            capture_output=True, text=True, timeout=2,
        ).stdout
    except Exception:
        return ""


branch = ""
dirty = False
if cwd:
    branch = git("rev-parse", "--abbrev-ref", "HEAD").strip()
    dirty = bool(git("status", "--porcelain").strip())

segments = [fg(MAUVE, model, bold=True)]

if cwd:
    segments.append(fg(BLUE, Path(cwd).name))

if branch:
    mark = fg(PEACH, "*") if dirty else ""
    segments.append(f"{fg(SURFACE, '⎇')} {fg(PINK, branch)}{mark}")

segments += [g for g in [
    gauge("ctx", ctx),
    gauge("5h", five, width=6),
    gauge("7d", seven, width=6),
] if g is not None]

print(f" {fg(SURFACE, '│')} ".join(segments), end="")
