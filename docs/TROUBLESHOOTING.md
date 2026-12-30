# Troubleshooting

## Widget is not on the panel

1. Confirm installation:

   ```bash
   ls -l ~/.local/bin/data-usage-applet \
         ~/.local/share/mate-panel/applets/org.tamim.DataUsageApplet.mate-panel-applet \
         ~/.local/share/dbus-1/services/org.mate.panel.applet.DataUsageAppletFactory.service
   ```

2. Log out and log back in, then check `~/.xsessionrc`:

   ```bash
   cat ~/.xsessionrc
   ```

   It must contain:

   ```bash
   export MATE_PANEL_APPLETS_DIR="$HOME/.local/share/mate-panel/applets:/usr/share/mate-panel/applets"
   ```

3. Restart the panel manually:

   ```bash
   mate-panel --replace &
   ```

4. If you installed without `--add-to-panel`, add it manually:
   right-click top panel → **Add to Panel...** → **Data Usage**.

5. Check whether a stale entry was dropped from the panel configuration:

   ```bash
   dconf read /org/mate/panel/general/object-id-list
   ```

   If `data-usage` is missing, run `./install.sh --add-to-panel` again from the
   project folder.

## The applet shows nothing or disappears after login

Look at the logs:

```bash
cat ~/.local/share/data-usage/applet.log
journalctl --user -b --no-pager | grep -i data-usage
```

Make sure the Python GI bindings are installed:

```bash
python3 -c "import gi; gi.require_version('Gtk','3.0'); gi.require_version('MatePanelApplet','4.0'); print('OK')"
```

If this fails, install `python3-gi`, `gir1.2-gtk-3.0` and
`gir1.2-matepanelapplet-4.0` (package names on Debian/Ubuntu/Parrot).

You can also launch the applet from a terminal to see errors directly:

```bash
~/.local/bin/data-usage-applet
```

## Right-click → Preferences does not open

- Check `~/.local/share/data-usage/applet.log` for a Python traceback.
- Try running `data-usage-today --json` manually; the dialog and label both
  depend on it:

  ```bash
  ~/.local/bin/data-usage-today --json
  ```

- Restart the panel: `mate-panel --replace &`.

## The daily limit does not block networking

1. Confirm the limit is enabled and lower than current usage:

   ```bash
   data-limit show
   ```

2. Check your PolicyKit permissions:

   ```bash
   nmcli general permissions | grep network-control
   ```

   `org.freedesktop.NetworkManager.network-control` must be `yes`. It is
   normally `yes` for a local active desktop session. Over SSH or in a remote
   session it may be denied.

3. Verify NetworkManager is running and managing the connection:

   ```bash
   nmcli general status
   nmcli device status
   ```

4. Test the cutoff manually (this disconnects networking until you re-enable
   it):

   ```bash
   nmcli networking off
   nmcli networking on
   ```

5. Read the enforcement log:

   ```bash
   cat ~/.local/share/data-usage/enforce.log
   ```

   A failed `nmcli` call or a permission error is recorded there.

6. The widget shows `LIMIT!` (not `BLOCKED`) when usage is over the limit but
   the cutoff command failed. Fix the `nmcli` problem above.

## Network did not come back after raising/disabling the limit

- Run:

  ```bash
  data-limit off
  ```

  or

  ```bash
  nmcli networking on
  ```

- Check for a stale marker file:

  ```bash
  ls -l ~/.local/share/data-usage/blocked
  ```

  If networking is already enabled and you want to clear the marker manually:

  ```bash
  rm -f ~/.local/share/data-usage/blocked
  ```

- Ensure the applet is running or run `data-usage-today` once after changing
  the limit.

- At midnight the limit resets automatically; if the computer was asleep or off,
  the reset happens on the next refresh after login.

## Usage numbers look wrong or too high

- **First day:** on the day you install, the total can include traffic since
  boot. There is no data from before the first run.
- **VPN / containers:** all non-loopback interfaces are summed, so traffic may
  cross two interfaces (e.g. Wi-Fi + `tun0`) and be counted twice. Use
  `ip -br link` and `cat /proc/net/dev` to inspect interfaces.
- **Multiple networks simultaneously:** e.g. Wi-Fi + USB tether are both
  counted; that is usually expected.
- **Reset counters:** delete the state file to restart counting from the
  current kernel counters:

  ```bash
  rm -f ~/.local/share/data-usage/state.json
  data-usage-today
  ```

## The limit blocks too early

Check that you entered the intended unit in Preferences (`MB` vs `GB`) or via
CLI:

```bash
data-limit set 2GB    # 2 gibibytes
data-limit set 2048MB # same amount
data-limit show
```

The displayed `Today x/y` line shows the exact human-readable limit currently in
effect.

## Widget text is cut off or overlapping other applets

- Right-click → **Move** and drag the widget to a free area of the panel.
- It is designed to sit just left of the system graphs on the right side of a
  1920 px panel. On narrow screens, move it to the left side or reduce other
  panel items.
- Right-click → **Lock to Panel** after positioning.

## Deprecation warnings in the journal

Messages such as:

```text
DeprecationWarning: Gtk.ActionGroup.new is deprecated
```

are harmless GTK 3 deprecation notices from the legacy menu API used by MATE
Panel applets. They do not affect functionality.

## Reset everything

Remove the applet from the panel, then remove files:

```bash
cd mate-data-usage
./uninstall.sh --purge
./install.sh --add-to-panel
```

Or delete the state/configuration manually:

```bash
rm -rf ~/.local/share/data-usage ~/.config/data-usage
```
