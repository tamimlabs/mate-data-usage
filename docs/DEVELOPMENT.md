# Development Guide

## Project layout

```text
.
├── README.md
├── LICENSE
├── CHANGELOG.md
├── CONTRIBUTING.md
├── Makefile
├── install.sh
├── uninstall.sh
├── src/
│   ├── data-usage-today     # core counters, state, limit enforcement, output
│   ├── data-limit           # CLI for limit configuration
│   └── data-usage-applet    # MATE panel applet + Preferences dialog
├── data/
│   ├── org.tamim.DataUsageApplet.mate-panel-applet
│   └── org.mate.panel.applet.DataUsageAppletFactory.service.in
└── docs/
    ├── INSTALL.md
    ├── USAGE.md
    ├── HOW_IT_WORKS.md
    ├── TROUBLESHOOTING.md
    ├── DEVELOPMENT.md
    └── assets/
        ├── topbar.png
        └── preferences.png
```

All three scripts are standalone Python 3 executables (`#!/usr/bin/env
python3`) with no local package structure.

## Runtime paths

Scripts honor standard XDG variables with sensible defaults:

| Variable | Default | Used for |
| --- | --- | --- |
| `XDG_DATA_HOME` | `~/.local/share` | state, logs, applet metadata, D-Bus service |
| `XDG_CONFIG_HOME` | `~/.config` | daily limit config |
| `XDG_BIN_HOME` | `~/.local/bin` | installer target for executables |

`data-limit` and `data-usage-applet` locate `data-usage-today` next to
themselves using `os.path.dirname(os.path.realpath(__file__))`, so the scripts
can also be executed directly from `src/` during development:

```bash
./src/data-usage-today --json
./src/data-limit show
```

## Running checks

```bash
make check
```

This runs:

- `bash -n` on the installer and uninstaller
- `python3 -m py_compile` on all three Python scripts

## Testing the installer in a sandbox home

Use a temporary `HOME` so your real installation and panel are untouched:

```bash
rm -rf /tmp/testhome
mkdir -p /tmp/testhome
HOME=/tmp/testhome ./install.sh --no-restart
HOME=/tmp/testhome ./uninstall.sh --no-restart --purge
```

Note: `--no-restart` avoids touching the running panel. `install.sh` still
detects `DISPLAY` and restarts the panel if `--no-restart` is omitted, so always
pass it when testing with a fake `HOME`.

To test the full installer including panel integration in a real session, run:

```bash
./install.sh --add-to-panel
```

and verify with the screenshot of the top bar or:

```bash
dconf dump /org/mate/panel/objects/data-usage/
ps -ef | grep data-usage-applet
```

## Manual applet development

Run the installed applet in the foreground to see stdout/stderr:

```bash
~/.local/bin/data-usage-applet
```

The panel normally starts it through the D-Bus service file. Error tracebacks
from inside the factory callback are appended to
`~/.local/share/data-usage/applet.log`.

To reload after editing the source in the repository:

```bash
install -m 755 src/data-usage-applet ~/.local/bin/data-usage-applet
pkill -x mate-panel
nohup env MATE_PANEL_APPLETS_DIR="$HOME/.local/share/mate-panel/applets:/usr/share/mate-panel/applets" \
    mate-panel --replace >/dev/null 2>&1 &
```

## Modifying the GUI

The dialog is built directly in `data-usage-applet` inside
`make_preferences_dialog()`:

- `Gtk.SpinButton` (0.1–100000, step 0.5, 2 decimals)
- `Gtk.ComboBoxText` with `MB` and `GB`
- `Gtk.CheckButton` to enable/disable the limit

Saving writes `~/.config/data-usage/config.json`:

```json
{ "daily_limit_bytes": 2147483648 }
```

and then triggers the applet's `refresh()` so `data-usage-today --json`
immediately applies enforcement/unblocking.

## Adding new features

- Keep all enforcement logic inside `data-usage-today` so CLI and applet stay
  consistent.
- Add new JSON fields to the `--json` output instead of changing existing ones.
- Update `docs/USAGE.md` and `CHANGELOG.md` for user-visible changes.
- Preserve the no-root installation model.

## Packaging notes

The project has no build step. A release archive is simply the repository
tree. To publish a new version:

1. Update `CHANGELOG.md`.
2. Tag the release in Git (for example `v1.0.0`).
3. Attach a ZIP or tarball of the repository.
