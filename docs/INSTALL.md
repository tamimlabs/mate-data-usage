# Installation Guide

This guide installs **TamimLabs Data Usage** for your user account. No root
access is needed for the installation itself, and no system files are changed.

- [1. Requirements](#1-requirements)
- [2. Download the project](#2-download-the-project)
- [3. Install](#3-install)
- [4. Add the widget to the panel](#4-add-the-widget-to-the-panel)
- [5. Persist across logins](#5-persist-across-logins)
- [6. Verify the installation](#6-verify-the-installation)
- [7. Set your daily limit](#7-set-your-daily-limit)
- [8. Update](#8-update)
- [9. Uninstall](#9-uninstall)
- [Manual installation](#manual-installation)

## 1. Requirements

Supported environment:

- Linux desktop running **MATE** (MATE Panel **1.26+**)
- NetworkManager managing your network connections (Wi-Fi, Ethernet, USB
  tethering, etc.) for the daily cutoff feature
- Python **3.8+**

Required packages on Debian / Ubuntu / Parrot OS:

```bash
sudo apt update
sudo apt install python3 python3-gi gir1.2-gtk-3.0 gir1.2-matepanelapplet-4.0 \
                 network-manager dconf-cli mate-panel
```

On other distributions install the equivalent packages for Python 3,
PyGObject, GTK 3, MATE Panel and its GI bindings, NetworkManager and
`dconf` (names may vary by distribution).

Quick check:

```bash
python3 -c "import gi; gi.require_version('Gtk','3.0'); gi.require_version('MatePanelApplet','4.0'); print('Python bindings OK')"
nmcli --version
dconf --version
mate-panel --version
```

All commands must succeed before continuing.

## 2. Download the project

Using Git (recommended):

```bash
git clone https://github.com/tamimlabs/mate-data-usage.git
cd mate-data-usage
```

Or download the repository as a ZIP from GitHub, extract it, and open a
terminal inside the extracted folder:

```bash
cd ~/Downloads/mate-data-usage-main
```

## 3. Install

Run the installer from the project folder:

```bash
chmod +x install.sh uninstall.sh
./install.sh
```

Recommended if you want the widget added to your panel automatically:

```bash
./install.sh --add-to-panel
```

Installer options:

| Option | Effect |
| --- | --- |
| `--add-to-panel` | Adds the Data Usage applet to the MATE top-panel configuration via `dconf` |
| `--no-restart` | Does not restart `mate-panel` after installation |
| `--help` | Shows the installer help |

What the installer copies (all inside your home directory):

```text
~/.local/bin/data-usage-today
~/.local/bin/data-limit
~/.local/bin/data-usage-applet
~/.local/share/mate-panel/applets/org.tamim.DataUsageApplet.mate-panel-applet
~/.local/share/dbus-1/services/org.mate.panel.applet.DataUsageAppletFactory.service
~/.xsessionrc      (adds MATE_PANEL_APPLETS_DIR)
```

It also adds `~/.local/bin` to your `PATH` in `~/.bashrc` if it is not already
there, and writes the applet configuration entry when `--add-to-panel` is used.

The existing panel layout is not overwritten; only a new applet object named
`data-usage` is added.

## 4. Add the widget to the panel

If you used `./install.sh --add-to-panel`, the widget is already configured and
the installer restarts `mate-panel` when a graphical session is available.

If you installed without `--add-to-panel`:

1. Log out and log back in (this loads `~/.xsessionrc` and the custom applet
   directory).
2. Right-click an empty area of the **top panel**.
3. Choose **Add to Panel...**
4. Select **Data Usage** and click **Add** (or double-click it).

If you do not see **Data Usage** in the list, make sure you logged out and back
in after installing, then try again.

### Where will the widget appear?

By default, the automatic `--add-to-panel` setup places it on the **top panel**
just to the left of the system graphs, near the clock. You can drag it or use
right-click → **Move** to reposition it. Right-click → **Lock to Panel** keeps it
in place.

## 5. Persist across logins

MATE discovers the custom applet through the `MATE_PANEL_APPLETS_DIR` variable
written to `~/.xsessionrc` by the installer. The D-Bus service file under
`~/.local/share/dbus-1/services` lets the panel launch the applet when needed.

For the environment variable to be active, **log out and log back in** at least
once after installation. The applet itself is saved in the panel layout, so it
starts automatically on future logins.

## 6. Verify the installation

Open a new terminal (so `~/.local/bin` is on `PATH`) and run:

```bash
data-limit show
data-usage-today
```

You should see output similar to:

```text
Daily data limit: off
Used today: 1.14 GB
Today 1.14 GB  ·  ↓ 992.3 MB   ↑ 179.4 MB
```

The top panel should now show the **Today ...** widget. Right-click it and
choose **Preferences...** to confirm the GUI opens.

## 7. Set your daily limit

Either:

- Right-click the widget → **Preferences...**, enable the limit, choose MB/GB,
  and click **Save**; or
- Run `data-limit set 2GB` in a terminal.

See [USAGE.md](USAGE.md) for full details.

## 8. Update

From the project folder:

```bash
git pull
./install.sh --add-to-panel
```

The installer is idempotent: scripts and metadata are replaced, the panel entry
is updated in place, and your saved limit and usage history are preserved.

## 9. Uninstall

```bash
./uninstall.sh           # removes applet/tools, keeps settings and history
./uninstall.sh --purge   # also removes saved settings and usage history
```

The uninstaller removes the panel entry, scripts, metadata, D-Bus service,
`~/.xsessionrc` entries and `~/.bashrc` PATH entry, then restarts the panel.

## Manual installation

If you prefer to copy the files by hand, perform the steps below. Replace
`/home/YOUR_USER` with your home directory.

1. Copy the executables:

   ```bash
   mkdir -p ~/.local/bin
   install -m 755 src/data-usage-today src/data-limit src/data-usage-applet ~/.local/bin/
   ```

2. Install the applet metadata, replacing `@EXEC_PATH@` with
   `$HOME/.local/bin/data-usage-applet`:

   ```bash
   mkdir -p ~/.local/share/mate-panel/applets
   sed "s|@EXEC_PATH@|$HOME/.local/bin/data-usage-applet|g" \
       data/org.tamim.DataUsageApplet.mate-panel-applet \
       > ~/.local/share/mate-panel/applets/org.tamim.DataUsageApplet.mate-panel-applet
   ```

3. Install the D-Bus activation service the same way:

   ```bash
   mkdir -p ~/.local/share/dbus-1/services
   sed "s|@EXEC_PATH@|$HOME/.local/bin/data-usage-applet|g" \
       data/org.mate.panel.applet.DataUsageAppletFactory.service.in \
       > ~/.local/share/dbus-1/services/org.mate.panel.applet.DataUsageAppletFactory.service
   ```

4. Add the applet directory to `~/.xsessionrc`:

   ```bash
   cat >> ~/.xsessionrc <<'EOF'

   # >>> tamimlabs-data-usage >>>
   export MATE_PANEL_APPLETS_DIR="$HOME/.local/share/mate-panel/applets:/usr/share/mate-panel/applets"
   # <<< tamimlabs-data-usage <<<
   EOF
   ```

5. Add the applet to the panel manually as described in
   [section 4](#4-add-the-widget-to-the-panel), or use `--add-to-panel` from the
   installer script.
