# How It Works

TamimLabs Data Usage is deliberately small: three Python scripts, one MATE
panel applet metadata file and one D-Bus activation file. Everything runs as
the logged-in user.

## Architecture

```text
┌─────────────────────────────────────────────────────────────────────┐
│ MATE top panel                                                      │
│                                                                     │
│  ┌──────────────────────────────┐       ┌────────────────────────┐  │
│  │ data-usage-applet            │       │ Preferences dialog     │  │
│  │ (GTK 3 / MatePanelApplet)    │──────▶│ edits config.json      │  │
│  │ - label + tooltip            │       │ then calls refresh()   │  │
│  │ - refresh every 2 s          │       └───────────┬────────────┘  │
│  └──────────────┬───────────────┘                   │               │
└─────────────────┼───────────────────────────────────┼───────────────┘
                  │ subprocess: data-usage-today --json
                  ▼                                   ▼
       ┌──────────────────────────────────────────────────────┐
       │ data-usage-today                                     │
       │ 1. read /proc/net/dev                                │
       │ 2. update state.json (daily reset / per-iface delta) │
       │ 3. read config.json (daily limit)                    │
       │ 4. enforce limit with `nmcli networking off/on`      │
       │ 5. print plain line or JSON                          │
       └──────────────────────────┬───────────────────────────┘
                                  │
                                  ▼
       ┌──────────────────────────────────────────────────────┐
       │ ~/.local/share/data-usage/                           │
       │   state.json   enforce.log   blocked                 │
       └──────────────────────────────────────────────────────┘

       ┌──────────────────────────────────────────────────────┐
       │ data-limit (CLI)                                     │
       │ set/show/off → edits config.json, calls usage script │
       └──────────────────────────────────────────────────────┘
```

## Components

### `src/data-usage-today`

The core tracker, enforcer and formatter.

1. **Read counters** from `/proc/net/dev` for all interfaces except `lo`.
   Each interface yields `(rx_bytes, tx_bytes)`.
2. **Load today's state** from `state.json`:
   ```json
   {
     "date": "2026-12-30",
     "rx": 1043298089,
     "tx": 193078172,
     "ifaces": {
       "wlp0s20f3": [573348, 832902],
       "enx025604006334": [1042724741, 192245270]
     }
   }
   ```
3. **Day rollover**:
   - If the stored date differs from today, totals reset to zero.
   - If the machine booted today (`btime >= local midnight`), the current
     interface counters already represent today's traffic, so they are used as
     the initial totals.
   - Otherwise the current counters are stored as a baseline and counting
     starts from zero.
4. **Accumulate deltas** per interface:
   - Existing interface, counter did not decrease: add `current - previous`.
   - Existing interface, counter decreased (interface reset/reboot): add
     `current`.
   - New interface: add `current`.
5. **Save state atomically** (write to `state.json.tmp`, then rename).
6. **Enforce limit**:
   - Read `daily_limit_bytes` from `config.json` (`0` = disabled).
   - If `limit > 0 and total >= limit`:
     - If not already marked blocked, ensure networking is off:
       `nmcli networking off`; create `blocked` marker and log the event.
     - If already blocked but networking was re-enabled, disable it again.
   - Else if blocked marker exists (limit raised/disabled or new day):
     - Run `nmcli networking on`, remove `blocked`, log the event.
7. **Output**:
   - Default: plain-text line for the panel/terminal.
   - `--json`: structured output consumed by the applet and scripts.

### `src/data-usage-applet`

A MATE Panel applet written with PyGObject and the `MatePanelApplet-4.0`
typelib.

- Registers a factory with `MatePanelApplet.Applet.factory_main(...)` using
  factory id `DataUsageAppletFactory` and applet id `DataUsageApplet`
  (full applet IID: `DataUsageAppletFactory::DataUsageApplet`).
- Adds a `Gtk.Label` with Pango markup for colors:
  - grey label `Today`
  - bold total value (and `/limit` when a limit exists)
  - green download (`↓`)
  - orange upload (`↑`)
  - red `BLOCKED` / `LIMIT!` when applicable
- Every 2 seconds runs `data-usage-today --json` (from the same directory as the
  applet script), parses the JSON and updates the label and tooltip.
- Registers a right-click menu using `applet.setup_menu()` with two
  `Gtk.Action` entries:
  - **Preferences...** — opens a `Gtk.Dialog` with an enable checkbox, numeric
    spin button, MB/GB combo box and Save/Cancel buttons. Saving writes the
    limit to `config.json` and triggers an immediate refresh, so blocking or
    unblocking happens instantly.
  - **About** — shows project information.
- On unexpected errors, appends the traceback to
  `~/.local/share/data-usage/applet.log`.

### `src/data-limit`

Terminal front-end for the same configuration file:

- Parses amounts with units (`B`, `KB`, `MB`, `GB`, `TB`, shorthand `K/M/G/T`;
  a plain number defaults to GB; binary units 1024-based).
- Writes `daily_limit_bytes` to `config.json` atomically.
- Runs `data-usage-today` after `set` and `off` so enforcement/recovery happens
  immediately and the current status is shown.
- `show` reads `config.json` and `state.json` and prints limit, used and
  remaining.

## MATE panel integration

MATE Panel discovers applet metadata files from the directories listed in the
`MATE_PANEL_APPLETS_DIR` environment variable (colon-separated), falling back
to `/usr/share/mate-panel/applets`. Because the installer performs a per-user
installation without root, it:

1. Installs the metadata file to
   `~/.local/share/mate-panel/applets/org.tamim.DataUsageApplet.mate-panel-applet`
   with `Location=` pointing to the installed executable.
2. Exports
   `MATE_PANEL_APPLETS_DIR="$HOME/.local/share/mate-panel/applets:/usr/share/mate-panel/applets"`
   from `~/.xsessionrc`, which is sourced by the X session before the MATE
   session and panel start.
3. Installs a D-Bus activation service at
   `~/.local/share/dbus-1/services/org.mate.panel.applet.DataUsageAppletFactory.service`
   so that `org.mate.panel.applet.DataUsageAppletFactory` can be started on
   demand.
4. Optionally writes the applet object into the panel dconf configuration
   (`/org/mate/panel/objects/data-usage`) and appends `data-usage` to
   `/org/mate/panel/general/object-id-list`.

Metadata file format:

```ini
[Applet Factory]
Id=DataUsageAppletFactory
Location=/home/USER/.local/bin/data-usage-applet
Name=Data Usage
Description=Shows today's data usage and enforces a daily limit

[DataUsageApplet]
Name=Data Usage
Description=Shows today's data usage and enforces a daily limit
Icon=utilities-system-monitor
```

## Daily limit state machine

```text
              limit enabled, total < limit
   ┌────────────────────────────────────────────────────┐
   │                                                    ▼
   │                                             ┌────────────┐
   │                                             │  NORMAL    │
   │                                             └─────┬──────┘
   │                                                   │ total >= limit
   │ limit raised / disabled / new day                 │ → nmcli networking off
   │ → nmcli networking on                             │ → create blocked marker
   │ → remove blocked marker                           ▼
   │                                             ┌────────────┐
   └─────────────────────────────────────────────│  BLOCKED   │
                                                 └─────┬──────┘
                                                       │ total >= limit still
                                                       │ & networking got enabled
                                                       │ → nmcli networking off again
                                                       ▼
                                                 remains BLOCKED
```

The `blocked` marker is important: it prevents the applet from fighting a user
who manually runs `nmcli networking on` while still over the limit, and it
ensures networking is restored only when Data Usage itself blocked it.

## Security and permissions

- Scripts are user-level executables; no setuid, no root services, no world
  files.
- `nmcli networking off/on` is authorized by PolicyKit. On a normal local MATE
  session the active user has `network-control` permission without a password.
- The limit is advisory against cooperative users/processes on the same
  account; a user with shell access can always run `data-limit off` or
  `nmcli networking on`. It is not a tamper-proof parental-control mechanism.
