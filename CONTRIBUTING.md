# Contributing

Thanks for your interest in TamimLabs Data Usage.

## Reporting bugs

Open an issue with:

- Your Linux distribution and version
- MATE Panel version (`mate-panel --version`)
- Python version (`python3 --version`)
- Steps to reproduce
- Relevant lines from:
  - `~/.local/share/data-usage/enforce.log`
  - `~/.local/share/data-usage/applet.log`
  - Output of `data-limit show`

## Making changes

1. Fork the repository and create a branch.
2. Keep scripts compatible with Python 3.8+ and GTK 3 / MATE Panel 1.26+.
3. Run `make check` before opening a pull request.
4. Test installation in a throwaway home directory:

   ```bash
   HOME=/tmp/testhome ./install.sh --no-restart
   HOME=/tmp/testhome ./uninstall.sh --no-restart --purge
   ```

   Use a temporary `HOME` without `--no-restart` only if you do not mind
   restarting your real panel.

5. Keep pull requests focused and describe the user-visible change.

## Code style

- No external dependencies beyond Python 3 standard library, PyGObject
  (GTK 3), MATE Panel Applet GI bindings and NetworkManager (`nmcli`).
- Keep user-facing text in English.
- Preserve the existing no-root, per-user installation model.
