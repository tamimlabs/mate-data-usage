# User Guide

This guide covers the panel widget, the Preferences dialog, the command-line
tools and the exact behavior of the daily limit.

## Top panel widget

The widget normally looks like this:

```text
Today 1.07 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB
```

| Part | Meaning |
| --- | --- |
| `Today 1.07 GB` | Total data used today (download + upload) |
| `↓ 951.4 MB` | Download (receive) today |
| `↑ 148.4 MB` | Upload (transmit) today |

After a limit is enabled:

```text
Today 1.07 GB/2.00 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB
```

When the limit is reached:

```text
Today 2.01 GB/2.00 GB  ·  ↓ 1.80 GB   ↑ 210.4 MB   BLOCKED
```

`BLOCKED` means the cutoff command succeeded and networking is disabled. If
the cutoff command failed (for example because NetworkManager is not running),
the widget shows `LIMIT!` instead. See [Troubleshooting](TROUBLESHOOTING.md).

Hovering the widget shows a tooltip with:

- Used today
- Daily limit (if enabled)
- Remaining allowance
- A note when networking is blocked

The widget refreshes every 2 seconds.

## Preferences dialog (GUI)

Open it by **right-clicking the widget → Preferences...**

![Preferences dialog](assets/preferences.png)

Controls:

- **Enable daily data limit** — checkbox to turn the limit on or off.
- **Amount / unit** — numeric value plus `MB` or `GB`. The value is applied
  when you click **Save**.
- **Save** — writes the limit to `~/.config/data-usage/config.json` and applies
  it immediately.
- **Cancel** — closes the dialog without changing anything.

Behavior when saving:

1. **Limit disabled** (`Enable daily data limit` unchecked): limit is removed.
   If networking had been blocked by the limit, it is re-enabled immediately.
2. **Limit set above current usage**: limit is saved and shown as
   `Today used/limit`.
3. **Limit set equal to or below current usage**: networking is disabled
   immediately and the widget shows `BLOCKED`, because today's usage already
   meets or exceeds the new limit.
4. **Limit raised while blocked**: as soon as the new limit is above current
   usage (or the limit is disabled), networking is restored automatically.

The dialog also displays **Used today** at the top so you know how much data
has already been consumed while choosing a quota.

## Daily reset

- The counter resets at **local midnight** (based on the system clock).
- If the limit blocked networking, the block is lifted automatically the next
  day when the limit check runs (the applet refreshes every 2 seconds while you
  are logged in).
- If your computer was turned off at midnight, the reset and unblock happen on
  the first run after you log in / the applet starts.

## Limit enforcement

When usage reaches the limit (`total >= limit`):

1. `data-usage-today` runs `nmcli networking off`.
2. It creates the marker file `~/.local/share/data-usage/blocked`.
3. It logs the event in `~/.local/share/data-usage/enforce.log`.
4. While the marker exists, any attempt to re-enable networking is reverted on
   the next refresh until the limit is raised/disabled or the day resets.

Notes:

- `nmcli networking off` disables **all NetworkManager-managed networking**
  (Wi-Fi, Ethernet, USB tethering, etc.). Loopback (`lo`) remains available.
- The cutoff requires NetworkManager and a local active user session. On most
  desktop MATE systems, the active user is allowed to run `nmcli networking`
  without a password. Check with:

  ```bash
  nmcli general permissions | grep network-control
  ```

  It should print `org.freedesktop.NetworkManager.network-control  yes`.
- Raising or disabling the limit runs `nmcli networking on` only if the applet
  itself had blocked networking (the marker file exists). If you disabled
  networking manually, Data Usage will not turn it back on for you.

## Command line tools

Both commands are installed to `~/.local/bin`, which the installer adds to
`PATH` in `~/.bashrc`. Open a new terminal after installing.

### `data-limit`

```text
data-limit set 2GB      Set a 2 GB daily limit
data-limit set 500MB    Set a 500 MB daily limit
data-limit set 1.5GB    Decimal values are supported
data-limit set 2        Plain number means GB
data-limit show         Show limit, used today and remaining
data-limit off          Disable the limit and restore networking
data-limit --help       Show help
```

Examples:

```console
$ data-limit set 5GB
Daily data limit set to 5.00 GB (resets at midnight).
Today 1.04 GB/5.00 GB  ·  ↓ 924.5 MB   ↑ 135.6 MB

$ data-limit show
Daily data limit: 5.00 GB (resets at midnight)
Used today: 1.04 GB
Remaining today: 3.96 GB

$ data-limit off
Daily data limit disabled.
Today 1.04 GB  ·  ↓ 926.0 MB   ↑ 136.7 MB
```

Accepted units: `B`, `KB`, `MB`, `GB`, `TB` (case-insensitive) and shorthand
`K`, `M`, `G`, `T`. Values are binary units (1 GB = 1024 MB = 1024³ bytes).

### `data-usage-today`

Updates the daily counters, enforces the limit and prints the current status.

```bash
data-usage-today
```

Output:

```text
Today 1.07 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB
```

JSON output for scripts:

```bash
data-usage-today --json
```

```json
{
  "date": "2026-12-30",
  "rx": 997652069,
  "tx": 155606372,
  "total": 1153258441,
  "limit": 0,
  "blocked": false,
  "over": false,
  "rx_h": "951.4 MB",
  "tx_h": "148.4 MB",
  "total_h": "1.07 GB",
  "limit_h": null,
  "line": "Today 1.07 GB  ·  ↓ 951.4 MB   ↑ 148.4 MB"
}
```

Field meanings:

| Field | Meaning |
| --- | --- |
| `date` | Local date the counters belong to (`YYYY-MM-DD`) |
| `rx`, `tx`, `total` | Bytes downloaded, uploaded and combined today |
| `limit` | Daily limit in bytes (`0` means no limit) |
| `blocked` | `true` while the limit has disabled networking |
| `over` | `true` when a limit exists and `total >= limit` |
| `*_h` | Human-readable strings |
| `line` | The plain-text widget line |

## What is counted

Data Usage reads byte counters from `/proc/net/dev` for **every network
interface except `lo`** (loopback) and sums them on each refresh.

- Includes Wi-Fi, Ethernet, USB tethering, mobile broadband interfaces.
- Includes both received and transmitted bytes toward the limit.
- Interface counter resets (reboot, interface restart, hotplug) are handled by
  adding the new counter value and updating the stored baseline.
- A newly appearing interface is added from its current counter value.
- Counters are stored in `~/.local/share/data-usage/state.json`.
- If the state file is deleted, tracking restarts with the current counters.

### First-day note

There is no historical data before installation, so:

- If the computer booted earlier the same day, the first reading includes all
  traffic since boot on that day.
- If the computer had been booted on a previous day, the first reading starts
  from the moment Data Usage first runs; earlier traffic today is not counted.
- Traffic is counted only while the applet/script runs. With the panel applet
  installed, it runs every 2 seconds while you are logged in.

### Known limitations

- **VPN / tunnels / bridges / containers:** all non-loopback interfaces are
  included. Traffic through a VPN or container may cross two interfaces
  (e.g. `wlan0` and `tun0`) and be counted twice.
- **Limit enforcement depends on NetworkManager.** If your network is managed
  by another tool (e.g. `systemd-networkd`, `dhcpcd`, manual `ip` commands),
  `nmcli networking off` may not stop it.
- **Other local users / services** without NetworkManager permissions are not
  blocked by this user-level tool; the cutoff disables NetworkManager-managed
  networking at the system level via `nmcli` as permitted by PolicyKit.
- The panel widget is MATE-specific. On non-MATE desktops, use the CLI tools
  (for example from a cron job or terminal) if you want tracking/enforcement.

## File locations

| Path | Purpose |
| --- | --- |
| `~/.config/data-usage/config.json` | Saved daily limit (`daily_limit_bytes`) |
| `~/.local/share/data-usage/state.json` | Today's usage counters and interface baseline |
| `~/.local/share/data-usage/blocked` | Marker present while networking is blocked |
| `~/.local/share/data-usage/enforce.log` | Limit block/restore history |
| `~/.local/share/data-usage/applet.log` | Applet Python errors (if any) |
| `~/.local/share/mate-panel/applets/org.tamim.DataUsageApplet.mate-panel-applet` | Applet metadata |
| `~/.local/share/dbus-1/services/org.mate.panel.applet.DataUsageAppletFactory.service` | D-Bus activation file |
| `~/.xsessionrc` | `MATE_PANEL_APPLETS_DIR` setting for MATE Panel |
