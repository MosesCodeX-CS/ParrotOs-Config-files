# CopyQ (clipboard manager), Tokyo Night

Matches the polybar theme. One click copies an item; auto-paste is off.

| File | Install to |
|---|---|
| `copyq.conf` | `~/.config/copyq/copyq.conf` (settings + theme; edit with CopyQ stopped) |
| `tokyo-night.ini` | `~/.config/copyq/themes/` (load with `copyq loadTheme <file>`) |
| `net.local.copyq-toggle.desktop` | `~/.local/share/applications/`, then bind Meta+V to it in KDE Shortcuts |

Autostart: copy `/usr/share/applications/com.github.hluk.copyq.desktop` to
`~/.config/autostart/` and change `Exec` to `copyq --start-server` (no window at login).

Polybar: the clipboard icon next to the launcher runs `copyq toggle` (left) and `copyq menu` (right).

Clipboard history is never stored in this repo.
