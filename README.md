# omarchy-wayvnc

A bar widget for [Omarchy](https://omarchy.org/) that shows whether
[wayvnc](https://github.com/any1/wayvnc) is running and lets you start or stop
it with a click — no terminal required.

<img src="preview.png" alt="The WayVNC icon in the Omarchy bar, dimmed when stopped and highlighted when running" width="500">

## Features

- One icon in the bar: dimmed when wayvnc is stopped, highlighted in your
  theme's accent color when it's running.
- **Click** toggles it — starts `wayvnc` or gracefully stops it with
  `wayvncctl wayvnc-exit`.
- Hover tooltip shows connected client count and the next action
  ("stopped — click to start" / "running (N clients) — click to stop").
- Status is polled from wayvnc's own control socket every 5 seconds, so the
  icon stays correct even if wayvnc was started or stopped from a terminal,
  by `wayvncctl`, or crashed — not just from clicks on the widget.
- Desktop notification on start/stop.
- Scriptable over Omarchy's IPC:
  ```bash
  omarchy-shell YOUR_GITHUB_USERNAME.wayvnc status   # running | stopped
  omarchy-shell YOUR_GITHUB_USERNAME.wayvnc start
  omarchy-shell YOUR_GITHUB_USERNAME.wayvnc stop
  omarchy-shell YOUR_GITHUB_USERNAME.wayvnc toggle
  ```

## Requirements

- [`wayvnc`](https://github.com/any1/wayvnc) installed and on `PATH`
  (`wayvncctl` ships alongside it).
- A working `~/.config/wayvnc/config` (address, port, TLS certs, auth). This
  widget runs plain `wayvnc` with no arguments, so it always uses whatever
  config you already have — it does not manage or generate one for you.

## Install

```bash
omarchy plugin add https://github.com/YOUR_GITHUB_USERNAME/omarchy-wayvnc.git
omarchy plugin enable YOUR_GITHUB_USERNAME.wayvnc
```

Plugins land disabled so you can read the code before it runs — it runs
unsandboxed inside `omarchy-shell`, like every Omarchy plugin. **Setup ›
Plugins** does the same thing from the menu.

The icon appears at the right end of the bar by default. Move it with:

```bash
omarchy bar move YOUR_GITHUB_USERNAME.wayvnc --section right
```

## Uninstall

```bash
omarchy plugin remove YOUR_GITHUB_USERNAME.wayvnc
```

This only removes the bar widget. If wayvnc happens to be running at the
time, stop it first (click the icon or `wayvncctl wayvnc-exit`) — removing
the widget does not kill an already-running wayvnc process.

## Notes

- This is a manual toggle, not a service manager. wayvnc is launched detached
  from `omarchy-shell`, so it keeps running across `omarchy restart shell` —
  but it will **not** auto-start on login or auto-restart after a reboot or
  crash. Wire it into a systemd user service if you want that.
- Runs unsandboxed like any Omarchy plugin. It only ever calls `wayvnc` and
  `wayvncctl` — read `BarWidget.qml` before enabling if you want to verify
  that yourself.

## License

MIT — see [LICENSE](LICENSE).
