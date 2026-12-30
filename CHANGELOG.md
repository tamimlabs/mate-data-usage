# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [1.0.0] - 2026-12-30

### Added

- MATE top-panel applet showing today's total, download and upload data usage.
- Color-coded top-bar display with a tooltip showing limit and remaining data.
- Daily data limit with automatic network cutoff via NetworkManager (`nmcli`).
- Preferences GUI (right-click applet -> Preferences) to enable, change or
  disable the daily limit in MB or GB.
- Command-line tools:
  - `data-usage-today` with plain-text and `--json` output modes.
  - `data-limit` with `set`, `show` and `off` commands.
- Automatic daily reset at local midnight and automatic reconnection when the
  limit is raised or disabled.
- Persistent per-interface byte-counter tracking across reboots.
- User-level installer and uninstaller (no root required).
- Full documentation: installation, usage, architecture, troubleshooting and
  development guide.
