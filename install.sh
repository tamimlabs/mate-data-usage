#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

BIN_DIR="${XDG_BIN_HOME:-$HOME/.local/bin}"
DATA_HOME="${XDG_DATA_HOME:-$HOME/.local/share}"
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
APPLET_DIR="$DATA_HOME/mate-panel/applets"
DBUS_DIR="$DATA_HOME/dbus-1/services"
XSESSRC="$HOME/.xsessionrc"
BASHRC="$HOME/.bashrc"

ADD_PANEL=0
RESTART=1

usage() {
    cat <<'EOF'
TamimLabs Data Usage - installer

Usage: ./install.sh [OPTIONS]

Options:
  --add-to-panel   Add the Data Usage applet to the MATE top panel
                   (requires an existing MATE panel configuration)
  --no-restart     Do not restart mate-panel after installation
  -h, --help       Show this help

The installer copies files into your home directory only. It does not need root.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --add-to-panel) ADD_PANEL=1 ;;
        --no-restart) RESTART=0 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; usage; exit 2 ;;
    esac
done

# ---------------------------------------------------------------------------
# 1. Install executables
# ---------------------------------------------------------------------------
mkdir -p "$BIN_DIR" "$APPLET_DIR" "$DBUS_DIR"

install -m 755 "$SCRIPT_DIR/src/data-usage-today" "$BIN_DIR/data-usage-today"
install -m 755 "$SCRIPT_DIR/src/data-limit" "$BIN_DIR/data-limit"
install -m 755 "$SCRIPT_DIR/src/data-usage-applet" "$BIN_DIR/data-usage-applet"
EXEC_PATH="$BIN_DIR/data-usage-applet"

# ---------------------------------------------------------------------------
# 2. Install MATE applet metadata and D-Bus activation service
# ---------------------------------------------------------------------------
sed "s|@EXEC_PATH@|$EXEC_PATH|g" \
    "$SCRIPT_DIR/data/org.tamim.DataUsageApplet.mate-panel-applet" \
    > "$APPLET_DIR/org.tamim.DataUsageApplet.mate-panel-applet"
sed "s|@EXEC_PATH@|$EXEC_PATH|g" \
    "$SCRIPT_DIR/data/org.mate.panel.applet.DataUsageAppletFactory.service.in" \
    > "$DBUS_DIR/org.mate.panel.applet.DataUsageAppletFactory.service"
chmod 644 "$APPLET_DIR/org.tamim.DataUsageApplet.mate-panel-applet" \
           "$DBUS_DIR/org.mate.panel.applet.DataUsageAppletFactory.service"

# ---------------------------------------------------------------------------
# 3. Make the applet discoverable by MATE Panel at login
# ---------------------------------------------------------------------------
APPLETS_DIR_VALUE="$APPLET_DIR:/usr/share/mate-panel/applets"
python3 - "$XSESSRC" "$APPLETS_DIR_VALUE" <<'PY'
import pathlib
import sys

path = pathlib.Path(sys.argv[1])
value = sys.argv[2]
start = "# >>> tamimlabs-data-usage >>>"
end = "# <<< tamimlabs-data-usage <<<"
entry = f'export MATE_PANEL_APPLETS_DIR="{value}"'

try:
    text = path.read_text()
except FileNotFoundError:
    text = ""

out = []
skip = False
for line in text.splitlines():
    stripped = line.strip()
    if stripped == start:
        skip = True
        continue
    if stripped == end:
        skip = False
        continue
    if skip:
        continue
    if stripped.startswith("export MATE_PANEL_APPLETS_DIR="):
        continue
    out.append(line)

if out and out[-1].strip():
    out.append("")
out.extend([start, entry, end])
path.write_text("\n".join(out) + "\n")
PY

# ---------------------------------------------------------------------------
# 4. Put ~/.local/bin on PATH for bash users
# ---------------------------------------------------------------------------
if [ -f "$BASHRC" ] && ! grep -q '\.local/bin' "$BASHRC"; then
    cat >> "$BASHRC" <<'EOF'

# >>> tamimlabs-data-usage >>>
case ":$PATH:" in
  *":$HOME/.local/bin:"*) ;;
  *) export PATH="$HOME/.local/bin:$PATH" ;;
esac
# <<< tamimlabs-data-usage <<<
EOF
fi

# ---------------------------------------------------------------------------
# 5. Optional: add the applet to the MATE top panel via dconf
# ---------------------------------------------------------------------------
if [ "$ADD_PANEL" -eq 1 ]; then
    if ! command -v dconf >/dev/null 2>&1; then
        echo "Warning: dconf not found; skipping --add-to-panel." >&2
    else
        python3 - <<'PY'
import subprocess

def d_read(key):
    r = subprocess.run(["dconf", "read", key], capture_output=True, text=True)
    return r.stdout.strip()

def d_write(key, value):
    subprocess.run(["dconf", "write", key, value], check=True)

cur = d_read("/org/mate/panel/general/object-id-list")
if not cur:
    print("Warning: MATE panel layout not found in dconf; "
          "add the applet manually after logging in.")
else:
    if "data-usage" not in cur:
        if cur.strip() in ("", "[]"):
            new = "['data-usage']"
        else:
            new = cur[:-1] + ", 'data-usage']"
        d_write("/org/mate/panel/general/object-id-list", new)
    base = "/org/mate/panel/objects/data-usage"
    existing_iid = d_read(base + "/applet-iid")
    if existing_iid and "DataUsageAppletFactory::DataUsageApplet" not in existing_iid:
        d_write(base + "/applet-iid", "'DataUsageAppletFactory::DataUsageApplet'")
    if not existing_iid:
        d_write(base + "/applet-iid", "'DataUsageAppletFactory::DataUsageApplet'")
        d_write(base + "/object-type", "'applet'")
        d_write(base + "/locked", "false")
        d_write(base + "/panel-right-stick", "false")
        d_write(base + "/position", "445")
        d_write(base + "/relative-to-edge", "'end'")
        d_write(base + "/toplevel-id", "'top'")
    print("Added Data Usage applet to the top panel configuration.")
PY
    fi
fi

# ---------------------------------------------------------------------------
# 6. Restart the panel so the new applet is loaded immediately
# ---------------------------------------------------------------------------
if [ "$RESTART" -eq 1 ] && [ -n "${DISPLAY:-}" ] && pgrep -x mate-panel >/dev/null 2>&1; then
    pkill -x mate-panel 2>/dev/null || true
    sleep 1
    nohup env MATE_PANEL_APPLETS_DIR="$APPLETS_DIR_VALUE" \
        mate-panel --replace >/dev/null 2>&1 &
    echo "Restarted mate-panel."
fi

cat <<EOF

Installed TamimLabs Data Usage.

  Commands : $BIN_DIR/data-limit , $BIN_DIR/data-usage-today
  Applet   : $APPLET_DIR/org.tamim.DataUsageApplet.mate-panel-applet

Next steps:
  1. Log out and log back in (or restart mate-panel) if you did not use --add-to-panel.
  2. If the widget is not on the panel yet, right-click the panel and choose
     "Add to Panel..." -> "Data Usage".
  3. Open a new terminal and run: data-limit show

For full instructions see docs/INSTALL.md and README.md.
EOF
