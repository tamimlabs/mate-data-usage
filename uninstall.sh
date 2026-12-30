#!/usr/bin/env bash
set -euo pipefail

BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
APPLET_DIR="$DATA_HOME/mate-panel/applets"
DBUS_DIR="$DATA_HOME/dbus-1/services"
XSESSRC="$HOME/.xsessionrc"
BASHRC="$HOME/.bashrc"

PURGE=0
RESTART=1

usage() {
    cat <<'EOF'
TamimLabs Data Usage - uninstaller

Usage: ./uninstall.sh [OPTIONS]

Options:
  --purge        Also delete saved usage history and limit configuration
  --no-restart   Do not restart mate-panel after uninstallation
  -h, --help     Show this help

By default, configuration and usage history are kept so a reinstall can
continue where it left off. Use --purge to remove them as well.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --purge) PURGE=1 ;;
        --no-restart) RESTART=0 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; usage; exit 2 ;;
    esac
done

# ---------------------------------------------------------------------------
# 1. Remove the applet from the MATE panel configuration
# ---------------------------------------------------------------------------
if command -v dconf >/dev/null 2>&1; then
    python3 - <<'PY'
import ast
import subprocess

def d_read(key):
    r = subprocess.run(["dconf", "read", key], capture_output=True, text=True)
    return r.stdout.strip()

cur = d_read("/org/mate/panel/general/object-id-list")
if cur:
    try:
        items = ast.literal_eval(cur)
        if isinstance(items, list) and "data-usage" in items:
            items = [i for i in items if i != "data-usage"]
            new = "[" + ", ".join(repr(i) for i in items) + "]"
            subprocess.run(
                ["dconf", "write", "/org/mate/panel/general/object-id-list", new],
                check=True,
            )
    except Exception as exc:
        print(f"Warning: could not update MATE panel object list: {exc}")

subprocess.run(
    ["dconf", "reset", "-f", "/org/mate/panel/objects/data-usage"],
    capture_output=True,
)
PY
fi

# ---------------------------------------------------------------------------
# 2. Remove login/session integration
# ---------------------------------------------------------------------------
if [ -f "$XSESSRC" ]; then
    python3 - "$XSESSRC" "$APPLET_DIR:/usr/share/mate-panel/applets" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
expected = f'export MATE_PANEL_APPLETS_DIR="{sys.argv[2]}"'
start = "# >>> tamimlabs-data-usage >>>"
end = "# <<< tamimlabs-data-usage <<<"

out = []
skip = False
for line in path.read_text().splitlines():
    stripped = line.strip()
    if stripped == start:
        skip = True
        continue
    if stripped == end:
        skip = False
        continue
    if skip:
        continue
    if stripped == expected:
        continue
    out.append(line)

text = "\n".join(out).strip()
path.write_text((text + "\n") if text else "")
PY
fi

if [ -f "$BASHRC" ]; then
    python3 - "$BASHRC" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
start = "# >>> tamimlabs-data-usage >>>"
end = "# <<< tamimlabs-data-usage <<<"

out = []
skip = False
for line in path.read_text().splitlines():
    stripped = line.strip()
    if stripped == start:
        skip = True
        continue
    if stripped == end:
        skip = False
        continue
    if skip:
        continue
    out.append(line)

path.write_text("\n".join(out).rstrip() + "\n")
PY
fi

# ---------------------------------------------------------------------------
# 3. Remove installed files
# ---------------------------------------------------------------------------
rm -f "$BIN_DIR/data-usage-today" \
      "$BIN_DIR/data-limit" \
      "$BIN_DIR/data-usage-applet" \
      "$APPLET_DIR/org.tamim.DataUsageApplet.mate-panel-applet" \
      "$DBUS_DIR/org.mate.panel.applet.DataUsageAppletFactory.service"

if [ "$PURGE" -eq 1 ]; then
    rm -rf "$DATA_HOME/data-usage" "$CONFIG_HOME/data-usage"
    echo "Removed saved usage history and configuration."
fi

# ---------------------------------------------------------------------------
# 4. Restart the panel
# ---------------------------------------------------------------------------
if [ "$RESTART" -eq 1 ] && [ -n "${DISPLAY:-}" ] && pgrep -x mate-panel >/dev/null 2>&1; then
    pkill -x mate-panel 2>/dev/null || true
    sleep 1
    nohup mate-panel --replace >/dev/null 2>&1 &
    echo "Restarted mate-panel."
fi

echo "Uninstalled TamimLabs Data Usage."
