<div align="center">

# TamimLabs Data Usage

**A daily internet data usage meter and hard daily limit for the MATE desktop.**

Show today's upload/download usage right in the MATE top panel, set a daily
quota from a graphical Preferences window, and automatically cut networking
when the quota is reached.

[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20MATE-blue.svg)](#requirements)
[![Maintainer](https://img.shields.io/badge/Maintainer-Tamim%20Hasan%20%7C%20TamimLabs-0a66c2.svg)](https://tamimlabs.com)

[Features](#features) · [Screenshots](#screenshots) · [Install](#quick-start) ·
[Usage](#usage) · [Documentation](#documentation) · [Uninstall](#uninstall)

</div>

---

## Features

- **Top-panel live meter** — shows today's total usage plus download (`↓`) and
  upload (`↑`) in a compact, color-coded MATE panel widget.
- **Graphical preferences** — right-click the widget and open **Preferences**
  to enable, change or disable the daily limit in MB or GB.
- **Hard daily cutoff** — when the limit is reached, networking is disabled
  through NetworkManager (`nmcli networking off`) so no more data is used.
- **Automatic recovery** — networking is restored when you raise/disable the
  limit, or automatically after the daily reset at local midnight.
- **Daily reset** — usage counters and the limit start fresh every day.
- **Persistent tracking** — usage survives reboots and logs out; interface
  counters are accumulated per day.
- **CLI tools** — `data-limit` and `data-usage-today` for scripting, status
  checks and terminal-only setups.
- **No root required** — everything installs into your home directory.
- **Zero extra dependencies** — Python 3 standard library, PyGObject/GTK 3,
  MATE Panel Applet bindings and NetworkManager.

## Screenshots

Top panel widget (total / download / upload):

![Top panel widget](docs/assets/topbar.png)

Preferences window (right-click the widget → Preferences):

![Data Usage Preferences](docs/assets/preferences.png)

## Requirements

| Requirement | Notes |
| --- | --- |
| MATE desktop | MATE Panel 1.26 or newer (tested on Parrot Security 6.4 / Debian 12, MATE 1.27) |
| Python 3 | 3.8 or newer |
| GTK 3 + PyGObject | `python3-gi`, `gir1.2-gtk-3.0` |
| MATE Panel Applet GI | `gir1.2-matepanelapplet-4.0` |
| NetworkManager | `network-manager` (`nmcli`) — required for the hard cutoff |
| `dconf` | `dconf-cli` — used by the installer to add the applet to the panel |

On Debian / Ubuntu / Parrot:

```bash
sudo apt install python3 python3-gi gir1.2-gtk-3.0 gir1.2-matepanelapplet-4.0 \
                 network-manager dconf-cli mate-panel
```

Most MATE installations already have all of these packages.

## Quick start

```bash
git clone https://github.com/tamimlabs/mate-data-usage.git
cd mate-data-usage
./install.sh --add-to-panel
```

If you downloaded a ZIP instead, extract it and run the same commands inside
the extracted folder.

That is it. The installer:

1. Copies the three executables into `~/.local/bin`.
2. Installs the MATE applet metadata and its D-Bus activation service.
3. Adds the applet directory to `~/.xsessionrc` so MATE finds it on every login.
4. Optionally adds the widget to the top panel (`--add-to-panel`).
5. Restarts `mate-panel` so the widget appears immediately.

> **Already logged in before installing?** Log out and log back in so
> `~/.xsessionrc` is loaded, or rely on the installer's panel restart and
> re-login later. If you did not use `--add-to-panel`, right-click the panel →
> **Add to Panel...** → **Data Usage**.

Full step-by-step instructions, including manual installation and updates:
[docs/INSTALL.md](docs/INSTALL.md).

## Usage

### Set a daily data limit (GUI)

1. Right-click the **Today ...** widget on the top panel.
2. Choose **Preferences...**
3. Tick **Enable daily data limit**.
4. Enter an amount and choose **MB** or **GB**.
5. Click **Save**.

The top bar immediately changes from:

```text
Today 1.07 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB
```

to:

```text
Today 1.07 GB/2.00 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB
```

When the limit is crossed, networking is disabled and the widget shows
`BLOCKED`. To reconnect, open Preferences and raise the limit (above current
usage) or untick **Enable daily data limit** / click **Save**. Networking also
returns automatically at midnight.

### Set a limit from the terminal

```bash
data-limit set 5GB      # set a 5 GB daily limit
data-limit set 500MB    # MB and GB are supported; plain number = GB
data-limit show         # show limit, used today and remaining
data-limit off          # disable the limit and restore networking
```

### Read current usage from the terminal

```bash
data-usage-today        # plain text line
data-usage-today --json # machine-readable JSON
```

Example output:

```text
Today 1.07 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB
```

### What is counted?

- All network traffic (received **and** transmitted) reported by the kernel on
  every interface except loopback (`lo`), for example Wi-Fi, Ethernet and USB
  tethering.
- Usage resets at local midnight.
- On the first day of installation, usage started from boot (if the machine
  booted that day) or from the moment the installer first ran; complete history
  before installation is not available.
- VPN, tunnel, bridge or container interfaces are included in the sum and can
  therefore cause traffic to be counted more than once.

Detailed behavior, CLI reference and edge cases: [docs/USAGE.md](docs/USAGE.md).

## How it works

```text
MATE top panel
└── Data Usage applet (GTK 3 / PyGObject)
    ├── runs data-usage-today --json every 2 seconds
    │   ├── reads /proc/net/dev counters
    │   ├── accumulates today's usage in ~/.local/share/data-usage/state.json
    │   └── enforces the daily limit via `nmcli networking off/on`
    └── Preferences dialog edits ~/.config/data-usage/config.json
```

- `data-usage-today` is the single source of truth for counting and limit
  enforcement.
- `data-limit` edits the same configuration file and triggers enforcement
  immediately.
- The applet only renders the result and provides the GUI.

More detail: [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md).

## Files installed

| Path | Purpose |
| --- | --- |
| `~/.local/bin/data-usage-applet` | MATE panel applet with Preferences GUI |
| `~/.local/bin/data-usage-today` | Usage tracker, reset logic and limit enforcement |
| `~/.local/bin/data-limit` | CLI to set/show/disable the daily limit |
| `~/.local/share/mate-panel/applets/org.tamim.DataUsageApplet.mate-panel-applet` | Applet metadata |
| `~/.local/share/dbus-1/services/org.mate.panel.applet.DataUsageAppletFactory.service` | D-Bus activation service for the applet |
| `~/.xsessionrc` | Adds the custom applet directory to `MATE_PANEL_APPLETS_DIR` |
| `~/.config/data-usage/config.json` | Daily limit configuration |
| `~/.local/share/data-usage/state.json` | Today's accumulated counters |
| `~/.local/share/data-usage/blocked` | Present while networking is blocked by the limit |
| `~/.local/share/data-usage/enforce.log` | Limit cutoff / restore log |
| `~/.local/share/data-usage/applet.log` | Applet error log (created on errors) |

## Documentation

- **[Installation guide](docs/INSTALL.md)** — requirements, step-by-step
  install, panel setup, login persistence, updating and uninstalling.
- **[User guide](docs/USAGE.md)** — GUI guide, CLI reference, limit behavior,
  what is counted and limitations.
- **[How it works](docs/HOW_IT_WORKS.md)** — architecture, tracking algorithm,
  enforcement flow, panel integration and file formats.
- **[Troubleshooting](docs/TROUBLESHOOTING.md)** — widget missing, dialog not
  opening, limit not blocking, network not returning, wrong usage values.
- **[Development guide](docs/DEVELOPMENT.md)** — project layout, local testing,
  coding and packaging notes.
- [Contributing](CONTRIBUTING.md) · [Changelog](CHANGELOG.md)

## Uninstall

```bash
cd mate-data-usage
./uninstall.sh           # remove the applet and tools, keep saved settings/history
./uninstall.sh --purge   # also delete saved settings and usage history
```

The uninstaller removes the panel entry, scripts, applet metadata, D-Bus
service and session configuration, then restarts the panel.

## Project layout

```text
mate-data-usage/
├── README.md
├── LICENSE
├── CHANGELOG.md
├── CONTRIBUTING.md
├── Makefile
├── install.sh
├── uninstall.sh
├── src/
│   ├── data-usage-today
│   ├── data-limit
│   └── data-usage-applet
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

## Author & License

- **Owner / Maintainer:** Tamim Hasan
- **Organization:** [TamimLabs](https://tamimlabs.com)
- **Website:** [tamimlabs.com](https://tamimlabs.com)
- **Repository:** [github.com/tamimlabs/mate-data-usage](https://github.com/tamimlabs/mate-data-usage)
- **License:** [MIT](LICENSE) © 2026 Tamim Hasan (TamimLabs)

If you find this project useful, consider starring the repository and sharing
it with other MATE users.
