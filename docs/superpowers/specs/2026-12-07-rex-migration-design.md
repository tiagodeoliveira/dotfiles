# Move the dotfiles from Ghostty and tmux to Rex

## Intent

The owner now works in Rex (superlogical.com/rex). Rex is a terminal and multiplexer in one app. It does almost everything the tmux setup did. The dotfiles must support this way of working, and must stop carrying Ghostty and tmux.

Rex runs on the Mac and on the Linux hosts. The Mac app connects to a Rex server on each Linux host over ssh. This replaces tmux for session persistence.

Success has three parts:

1. A new Mac and a new Linux host reach a working Rex setup with `setup.sh` and no manual steps, except the ones listed under "Manual steps".
2. The owner presses the same keys as in tmux for the daily actions, with the same effect.
3. The repo has no Ghostty file, no tmux file, and no tmux dependency.

## Goals, non-goals, anti-goals

Goals:

- One `rex/init.lua` in the repo. `setup.sh` installs it to `~/.config/rex/init.lua` on both systems.
- Shortcuts follow the tmux layout (see "Shortcuts").
- Scrolling and copying work as in tmux (see "Scroll and copy").
- `setup.sh` installs Rex on both systems.

Non-goals:

- Version the Rex app settings (font, theme, cursor, padding). The docs show no file for them. See "Manual steps".
- Remove tmux, `~/.tmux`, or the Ghostty config from machines that already have them. `setup.sh` never deletes files outside the repo.
- Test the Rex server in CI. The owner asked for no deep CI checks.

Anti-goals:

- Do not set shortcuts with the Rex app dialog "Change Shortcut". A shortcut set there wins over `init.lua` and hides the file.
- Do not use a key that ChainYourMac owns. ChainYourMac owns Ctrl+Option and Ctrl+Option+Shift combinations.

## Constraints

- Rex shortcuts come in three layers. From low to high: app defaults, `init.lua`, shortcuts set in the app. The newest binding in the file wins.
- `rex.bind` supports key sequences with `>` (for example `ctrl+b>c`) and modes. The docs do not state a timeout for a sequence.
- Rex app settings are not in `init.lua`. `rex.set` covers resume rules only.
- The Mac cask `rex-app` installs `Rex.app` (stable channel, build 2275) and needs macOS 15 or later. The owner runs an app named `Rex Beta.app`. Its `RexReleaseChannel` is `stable` and its build is 2275. It is the same release under another name.
- The cask does not put `rex` on PATH. The binary is at `~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex`. That folder exists after Rex has run once. A Rex pane has it on PATH. A terminal outside Rex does not.
- The Linux install script `https://pkgs.superlogical.com/rex/install.sh` uses the package manager. It needs root. It supports deb and rpm, x86-64 and ARM64, glibc 2.26 or later.
- `rex server install` needs systemd. A Docker container has none.
- Session persistence after logout needs `loginctl enable-linger`.
- `setup.sh` runs on macOS bash 3.2 and on Linux. The Linux CI covers Ubuntu 24.04 and Amazon Linux 2023.

## Approaches for the shortcuts

- **A. Copy tmux exactly.** Every action sits behind `ctrl+b`. No relearning. The keys used all day get slower.
- **B. Keep the Rex defaults.** Least work. Does not meet the goal.
- **C. Hybrid.** Keep the direct keys from `tmux.conf` and put the other actions behind `ctrl+b`. Keep the Rex defaults, because none conflicts with `ctrl+b`.

The owner picked C. Rex has no nested prefix problem: the Mac app is the only client, also for remote hosts.

## Shortcuts

`rex/init.lua` binds these keys. "Verify" marks a binding that needs a check on a real Rex (see "Verification").

| Key | Action | tmux origin |
|---|---|---|
| `ctrl+shift+left` / `right` | `client.tab.previous` / `client.tab.next` | `C-S-Left` / `C-S-Right` |
| `ctrl+cmd+shift+arrows` | `pane.focus.left/right/up/down` | user keys `User0-3` |
| `alt+cmd+arrows` | `pane.resize` with `direction` (verify: the divider moves toward the arrow; 5% a step; a held key repeats) | tmux `C-arrows`; `rex.unbind` first removes the Rex default `pane.focus.*`, because the owner wants only `ctrl+cmd+shift+arrows` for focus |
| `ctrl+b>ctrl+b` | `pane.send_key` with `ctrl+b` | send prefix |
| `ctrl+b>c` | `client.tab.new` (verify: current directory, appended last) | `c` |
| `ctrl+b>b` | `client.navigate.back` (back to the previous pane, in any tab) | `b` |
| `ctrl+b>ctrl+p` / `ctrl+n` | `client.tab.previous` / `client.tab.next` | `C-p` / `C-n` |
| `ctrl+b>p` / `n` | `client.tab.move.backward` / `client.tab.move.forward` | `p` / `n` |
| `ctrl+b>z` | `pane.zoom` | `z` |
| `ctrl+b>[` | `pane.copy_mode.enter` | `[` |
| `ctrl+b>\|` / `_` | `pane.split.right` / `pane.split.down` (verify: key syntax) | ssh-split keys |
| `ctrl+b>x` | `pane.close` | `x` |
| `ctrl+b>1` to `9` | `client.tab.goto` (Rex counts tabs from 1) | digits |
| `ctrl+b>,` / `shift+4` | `client.tab.rename` / `session.rename` | `,` / `$` |
| `ctrl+b>w` | `session.switch` | `w` |
| `ctrl+b>arrows` | `pane.focus.*` | arrows |
| `ctrl+b>shift+r` | `client.config.reload` | `R` |
| `ctrl+b>shift+p` | `pane.insert_file` (verify: it uploads to a remote host; otherwise delete this row) | `P` (`clip2ssh`) |
| `shift+enter` | `pane.send_key` with `ctrl+j` (Rex sends `ESC[27;2;13~` by default, so the binding stays) | Ghostty `text:\n` |

Terms: a tmux window is a Rex tab. A tmux pane is a Rex pane. A tmux session is a Rex session. tmux detach has no equivalent, because Rex sessions persist.

## Scroll and copy

Rex copy mode is vi style with the same keys as the tmux `copy-mode-vi` table: `v` (char), `V` (line), `ctrl+v` (block), `y` and `Enter` (yank), `/` and `n` for search, `h j k l w b e` for motion. No rebinding is needed except the entry key (`ctrl+b>[`). Rex also has `shift+cmd+c` as a default entry key.

`y` copies to the system clipboard. The `pbcopy` pipe of tmux is not needed.

The owner sets "Copy on Selection" in the app, to copy after a mouse drag as tmux did.

Mouse wheel behaviour and the OSC 52 clipboard path are not in the Rex docs. They need a check (see "Verification").

## Changes to the repo

Add:

- `rex/init.lua`: the bindings above.

Remove:

- `tmux.conf`, `tmux-status`, `ghostty_config`.
- From `setup.sh`: `tmux` in the brew and Linux package lists, the tmux dependency check, the whole tmux section (tpm, plugins, `tmux-status` install), the ghostty section, and `terminal-notifier` if no other code uses it.
- From `zshrc`: the `tmux` plugin, the `ZSH_TMUX_*` block, and the `ssh()` wrapper that sets tmux pane titles. The prompt marker for ssh stays.
- From `test/verify-tools.sh`: the tmux tool entries, the `tmux-status` check, and the tmux config check.
- From `.github/workflows/setup-linux.yml`: the path filter `tmux.conf`. Add `rex/**` in its place.

Change:

- `setup.sh` installs Rex:
  - macOS: `brew install --cask rex-app`, only when no `Rex*.app` exists in `/Applications`.
  - Linux: run the vendor install script with `$SUDO`, on the default (stable) channel, only when `rex` is not on PATH. A re-run does not upgrade Rex. The package manager does that.
  - Linux with systemd (`/run/systemd/system` exists): run `rex server install` and `loginctl enable-linger "$USER"`. `rex server install` is idempotent and runs on every `setup.sh` run. Do not guard it with `rex server status`: that command shows a running server, not an installed one, and it starts a server.
  - Both: copy `rex/init.lua` to `~/.config/rex/init.lua`. This step needs no `rex` binary.
  - Both: find `rex` on PATH, or at the macOS path in "Constraints". If found, run `rex terminfo setup` and `rex config check`. A failed check on Linux stops the script. A failed check on macOS warns.
  - macOS with no `rex` found (Rex has never run): print a warning and skip both commands. The warning tells the owner to open Rex once and run `rex config check`.
- `test/verify-tools.sh` checks that `rex` runs on Linux and that `rex config check` passes.
- The comment in the Claude Code notification section of `setup.sh` no longer mentions tmux.
- `clip2ssh`: see "Verification" item 4. If the script stays, it loses its tmux code. It takes the host as an argument, prints the remote path, and copies the path to the clipboard with `pbcopy`. Its install line moves out of the tmux section into the macOS part of the Rex section.
- The prompt marker for ssh in `zshrc` shows when `SSH_CONNECTION` is set, or when the shell runs in a Rex pane on Linux (`REX_BLOCK` is set and the OS is not macOS). Under Rex, the panes on a remote host start from the Rex server, not from sshd, so `SSH_CONNECTION` is unset there. A pane on the `sandbox` host has `REX_BLOCK` and `TERM_PROGRAM=rex`, but not `REX_SESSION`.
- The Claude Code notification channel stays `terminal_bell`. The `alert-bell` hook and `terminal-notifier` go away. Rex has its own notification settings.

Leave unchanged: `init.lua` (Neovim) comments about tmux, `CLAUDE_CODE_DISABLE_ALTERNATE_SCREEN`, old design docs, `.claude/settings.local.json`.

Commit order: first the commit that adds Rex, then the commit that removes tmux and Ghostty. The repo then never has neither.

## Verification

The builder runs the items that the `rex` CLI can check. The owner runs the rest, from a short checklist that the builder prints at the end. The builder ships the fallback for an item that it cannot check, and marks that item "unverified" in the commit message.

The builder checks these with the CLI: action names (compare each name in `rex/init.lua` with `rex -C CLIENT actions`), and OSC 52 on the Mac (print an OSC 52 sequence in a Rex pane, then read `pbpaste`). `rex config check` does not validate action names.

Each item has a fallback.

1. `ctrl+b>c` opens the tab in the current directory and after the last tab. Fallback: bind a Lua function that sets the directory.
2. (Resolved) `client.navigate.back` exists. It goes back to the previous pane, in any tab. It is not the same as the tmux last window.
3. (Resolved) Rex has no key name for `|` and `_`. The file binds `shift+\` and `shift+-`. These match a US layout. Check them on the owner's keyboard.
4. Image paste to a remote host. Today `ctrl+b P` runs `clip2ssh`, which uploads the clipboard image and pastes the remote path through tmux. Test `pane.insert_file`, `pane.insert_photo` and a plain paste on a remote pane. If one of them works, delete `clip2ssh`. If none works, keep `clip2ssh` without its tmux code: it already prints the remote path when it has no pane.
5. The mouse wheel scrolls history in a shell pane, and still scrolls inside Neovim. Fallback: bind `client.scroll.lines` to the wheel if Rex allows it, or document the gap.
6. Text copied in Neovim over ssh reaches the Mac clipboard (OSC 52 through a remote Rex). Fallback: rely on copy mode yank.
7. `shift+enter` gives Claude Code a newline. Fallback: the `ctrl+j` binding in the table.
8. The Linux install script works on Ubuntu 24.04 and Amazon Linux 2023 in a container as root and as a sudo user. Fallback: the tarball option (`--tarball`).
9. A bell from Claude Code raises a Rex notification. Rex has the settings `client.setting.notifications.macos.terminal_notifications` and the activity settings. Fallback: tell the owner which Rex setting to turn on.
10. The ssh marker shows in a pane on a remote Rex host. Checked on `sandbox`: `SSH_CONNECTION` and `REX_SESSION` are unset in a pane, so the marker keys on `REX_BLOCK` on Linux.
11. `ctrl+b>P` pastes a remote path for a clipboard image. See item 4.

## Manual steps

The owner does these once on the Mac. They are not in the repo.

- Set the Rex app settings to the old Ghostty values: font Anka/Coder size 13, theme TokyoNight, block cursor with blink, padding 6 by 4, Display P3 colors, hide the mouse while typing, scroll multiplier 2, thicker font.
- Turn on "Copy on Selection".
- Add each Linux host with `rex hosts add NAME ssh://user@host`.
- Open Rex once on a new Mac. Then run `rex config check`.
- Turn on the Rex notification settings, so that a bell raises an alert.

Old files stay on machines that had them: `~/.tmux.conf`, `~/.tmux`, the Ghostty config. The owner deletes them by hand.

## Calls made without the owner

- The config lives in `rex/init.lua`, next to `yazi/`. The root `init.lua` is the Neovim config.
- The cask installs only when no Rex app exists, so it does not touch `Rex Beta.app`.
- Settings stay in the app. A later version of Rex may let `init.lua` set them.
- The CI keeps its Linux jobs. Rex installs there. The server step is skipped in a container.
- `setup.sh` leaves old tmux and Ghostty files alone.
- The `ssh()` wrapper goes away. Rex shows the host in its own UI. Verify this when the first remote tab opens.
- The Linux install uses the stable channel, because the owner's Mac app is stable.
- The builder may ship fallbacks and mark items "unverified". The owner runs the checklist at the end.
- A missing `rex` on a new Mac is a warning, not a failure, because `setup.sh` often runs outside Rex.
- `rex terminfo setup` runs on both systems when `rex` is found.

## Left to the builder

- Exact wording of messages in `setup.sh`.
- The order of the steps inside the new Rex section of `setup.sh`.
- How `rex/init.lua` groups its bindings.
