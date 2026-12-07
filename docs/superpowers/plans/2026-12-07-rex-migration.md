# Rex Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace Ghostty and tmux in the dotfiles with Rex, keep the tmux shortcuts, and install Rex on macOS and Linux with `setup.sh`.

**Architecture:** One `rex/init.lua` holds the key bindings. `setup.sh` installs the Rex app or package, copies the config to `~/.config/rex/init.lua`, and drops all tmux and Ghostty code. Shell scripts under `test/` check the config, the prompt, and `clip2ssh`.

**Tech Stack:** Lua (Rex config), bash 3.2-compatible shell, zsh, Docker (existing Linux test), `jq`.

**Spec:** `docs/superpowers/specs/2026-12-07-rex-migration-design.md`

## Global Constraints

- Never commit or push unless the owner asks (CLAUDE.md rule 13). Each task ends with a commit step. Run it only when the owner has asked for commits. Otherwise leave the files uncommitted and report.
- `setup.sh` runs on macOS bash 3.2 and on Linux. No associative arrays, no `${var,,}`.
- Config path on both systems: `~/.config/rex/init.lua`. Repo source: `rex/init.lua`.
- Mac app: `brew install --cask rex-app`, only when no `Rex*.app` exists in `/Applications`. The cask needs macOS 15 or later.
- Mac `rex` binary when not on PATH: `~/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex`.
- Linux install: `curl -fsSL https://pkgs.superlogical.com/rex/install.sh | $SUDO sh`, default (stable) channel, only when `rex` is not on PATH. A re-run never upgrades Rex.
- Server on Linux: only when `/run/systemd/system` exists. Run `rex server install` (as the user, no sudo) and `loginctl enable-linger "$USER"`.
- Never bind a key that has `ctrl` together with `alt`, `opt` or `option`. ChainYourMac owns them.
- Never set shortcuts in the Rex app dialog. Only `rex/init.lua` sets them.
- `setup.sh` never deletes files outside the repo. Old `~/.tmux*` and Ghostty files stay.
- Do not run `setup.sh` on the owner's Mac. Check it with `bash -n` and with the Docker test.
- Linux test host: `ssh sandbox` (Amazon Linux 2023, x86_64, systemd, passwordless sudo, glibc 2.34, user `ec2-user`). The owner allows its use for tests. Reach its Rex server from the Mac with `rex -S ssh://sandbox ...`. Never run `rex hosts add`: it changes the owner's host list.
- The owner wants no deep CI checks. Do not add CI jobs.
- Ship the fallback for any "verify" item that the CLI cannot check. Mark that item "unverified" in the commit message. Print the owner checklist at the end (Task 6).

## Review Focus

- `setup.sh` runs twice on Linux (the CI does this). The second run skips the install, runs the idempotent `rex server install` again, and exits 0.
- `setup.sh` runs on a Mac where Rex has never run, so `rex` is not on PATH. It warns and exits 0.
- A Linux host without systemd (a container). The server steps are skipped, with no error.
- A wrong action name in `rex/init.lua`. `rex config check` passes, but the key does nothing. Task 1 checks the names against the client's action list. With no client connected, it prints `SKIP` loudly and does not pass silently.
- `REX_BLOCK` is set in a macOS pane. The prompt must not show the ssh marker there.

---

### Task 1: `rex/init.lua` and its check

**Files:**
- Create: `rex/init.lua`
- Create: `test/check-rex-config.sh`

**Interfaces:**
- Produces: `rex/init.lua` (copied by Task 2). `test/check-rex-config.sh`: exit 0 when every assertion passes. It prints `FAIL: <reason>` and exits 1 otherwise. It prints `SKIP: <reason>` for an assertion that needs a connected Rex client.

- [ ] **Step 1: Read the real shapes.** Run `rex keymap --json` and `rex actions -C <client> --json` (get the client from `rex client ls`). Note how `jq` reaches the key string and the action name of a binding.
- [ ] **Step 2: Write `test/check-rex-config.sh`.** It finds `rex` (on PATH, or at the Mac path), sets `REX_CONFIG` to the repo `rex/init.lua`, and asserts:
  - `rex config check` exits 0.
  - `rex keymap --json` lists every key and action pair in the "Shortcuts" table of the spec, including `ctrl+b>c`, `ctrl+b>[`, `ctrl+b>P`, `ctrl+shift+left`, and `ctrl+cmd+shift+left`. Add `shift+enter` only if Step 5 needs it.
  - No bound key has `ctrl` together with `alt`, `opt` or `option`.
  - Every action name in the keymap exists in `rex -C <client> actions`. With no client, print `SKIP: no Rex client connected` and continue.
- [ ] **Step 3: Run it and see it fail.** Run `bash test/check-rex-config.sh`. Expected: `FAIL` because `rex/init.lua` does not exist.
- [ ] **Step 4: Write `rex/init.lua`.** Use `rex.bind(key, action, args)` for every row of the "Shortcuts" table. Digits `ctrl+b>1` to `ctrl+b>9` use `client.tab.goto` with the index (find the index base in Step 1). Group the bindings with short comments: direct keys, prefix keys.
- [ ] **Step 5: Settle the three "verify" items that the CLI can settle.** Check the key syntax of `|` and `_` (fallback `shift+\` and `shift+-`), and that the "last tab" action exists (candidate `client.navigate.back`; if no action fits, drop the `ctrl+b>b` row). Check what `shift+enter` sends: run `rex send-key` or `cat -v` in a pane if the CLI allows it. If it sends a newline already, add no binding. Otherwise bind `shift+enter` to `pane.send_key` with `ctrl+j`. Keep the spec table and the Verification list in sync with what you find.
- [ ] **Step 6: Run the check and see it pass.** Run `bash test/check-rex-config.sh`. Expected: no `FAIL`. A `SKIP` is acceptable only when no client is connected.
- [ ] **Step 7: Commit** `rex: add init.lua with tmux-style shortcuts`.

### Task 2: Install Rex and its config in `setup.sh`

**Files:**
- Modify: `setup.sh` (new `# --- rex` section before the `# --- tmux` section)
- Modify: `test/verify-tools.sh`

**Interfaces:**
- Consumes: `rex/init.lua` from Task 1; the existing `$OS`, `$SUDO` variables of `setup.sh`.
- Produces: `find_rex()` in `setup.sh`. It prints the path of the `rex` binary and returns 0, or returns 1 when none exists.

- [ ] **Step 1: Write the failing check in `test/verify-tools.sh`.** After the existing tool checks, assert: `~/.config/rex/init.lua` exists and equals the repo `rex/init.lua` (use `diff -q`; find the repo path the way the file already finds its inputs). On Linux, also assert: `rex` is on PATH, `rex version` runs, and `rex config check` exits 0. Use the existing `fail` and `require` helpers.
- [ ] **Step 2: Run it and see it fail.** Run `bash test/verify-tools.sh` on the Mac. Expected: `FAIL` for the missing `~/.config/rex/init.lua`.
- [ ] **Step 3: Add the `# --- rex` section to `setup.sh`.** Implement `find_rex()`. Then follow the "Changes to the repo" list of the spec, in this order:
  - macOS: `brew install --cask rex-app` only when `ls -d /Applications/Rex*.app` finds nothing.
  - Linux: run the vendor script with `$SUDO`, only when `rex` is not on PATH.
  - Linux with `/run/systemd/system`: run `rex server install` (no guard: it is idempotent, and `rex server status` starts a server), then `loginctl enable-linger "$USER"`. A failed `enable-linger` warns.
  - Both: `mkdir -p ~/.config/rex` and `cp rex/init.lua ~/.config/rex/init.lua` (plain copy, like `tmux.conf`).
  - Both: if `find_rex` succeeds, run `rex terminfo setup` and `rex config check`. A failed check stops the script on Linux and warns on macOS. If `find_rex` fails on macOS, warn that the owner must open Rex once and run `rex config check`.
  - Do not add `rex` to the Linux required-tools gate: that loop runs before the Rex install. The Rex section exits 1 itself when `rex` is missing.
- [ ] **Step 4: Check the syntax.** Run `bash -n setup.sh` and `/bin/bash -n setup.sh`. Expected: no output.
- [ ] **Step 5: Run the Linux Docker test on both distros.** Read `test/docker-test.sh` for the command. Expected: Ubuntu 24.04 and Amazon Linux 2023 both end with `verify-tools: OK`. If the vendor script fails on a distro, use its `--tarball` option for that distro and note it in the commit message (Verification item 8).
- [ ] **Step 6: Run `setup.sh` twice on `sandbox`.** Copy the repo to the host (for example `rsync -a --exclude .git ./ sandbox:dotfiles/`) and run `./setup.sh` there two times. Expected: both runs exit 0, the second run skips the Rex install and runs `rex server install` again without a change, `rex server status` shows a running server, `loginctl show-user ec2-user -p Linger` prints `Linger=yes`, and `rex -S ssh://sandbox ls` works from the Mac. This is the only real systemd test.
- [ ] **Step 7: Commit** `setup: install Rex and its config on macOS and Linux`.

### Task 3: `zshrc` without tmux

**Files:**
- Modify: `zshrc`
- Create: `test/check-zshrc.sh`

**Interfaces:**
- Produces: `prompt_context()` in `zshrc` shows the ssh segment when `SSH_CONNECTION` is set, or when `REX_BLOCK` is set and `$OSTYPE` does not match `darwin*`.

- [ ] **Step 1: Write `test/check-zshrc.sh`.** It asserts:
  - `zsh -n zshrc` exits 0.
  - `grep -in tmux zshrc` finds nothing.
  - `prompt_context` output, with `prompt_segment` stubbed to print its arguments: contains `🌐` when `SSH_CONNECTION` is set; contains `🌐` when `REX_BLOCK` is set and `OSTYPE=linux-gnu`; contains no `🌐` when only `REX_BLOCK` is set and `OSTYPE=darwin25`. Load the function with `sed -n '/^prompt_context()/,/^}/p' zshrc`.
- [ ] **Step 2: Run it and see it fail.** Run `bash test/check-zshrc.sh`. Expected: `FAIL` on the tmux grep.
- [ ] **Step 3: Edit `zshrc`.** Remove the comment and the three `ZSH_TMUX_*` lines (lines 10-18), `tmux` from `plugins=(...)`, and the `ssh()` wrapper with its comment. Change the `prompt_context` condition and the comment above it as the Interfaces block says.
- [ ] **Step 4: Run it and see it pass.** Run `bash test/check-zshrc.sh`. Expected: no `FAIL`.
- [ ] **Step 5: Commit** `zshrc: drop the tmux plugin and ssh wrapper, mark Rex panes on Linux`.

### Task 4: `clip2ssh` without tmux

**Files:**
- Modify: `clip2ssh`
- Modify: `setup.sh` (move the `clip2ssh` install line into the macOS part of the `# --- rex` section)
- Create: `test/check-clip2ssh.sh`

**Interfaces:**
- Produces: `clip2ssh <host>`. It uploads the clipboard image to `<host>`, prints the remote path on stdout, and copies the path with `pbcopy`. It exits 1 and prints `clip2ssh: <reason>` on stderr when the host is missing, `pngpaste` is missing, the clipboard has no image, or the upload fails.

- [ ] **Step 1: Write `test/check-clip2ssh.sh`.** Put stub `pngpaste`, `ssh` and `pbcopy` scripts first on `PATH`. The `ssh` stub prints a fixed path and the `pbcopy` stub saves stdin to a file. Assert: stdout equals the fixed path; the saved `pbcopy` input equals the path; `clip2ssh` with no argument exits 1 with a message on stderr; the `clip2ssh` file contains no `tmux`.
- [ ] **Step 2: Run it and see it fail.** Run `sh test/check-clip2ssh.sh`. Expected: `FAIL` (the script still uses tmux).
- [ ] **Step 3: Edit `clip2ssh`.** Remove the pane argument and every `tmux` call. Keep `fail()` printing to stderr. Update the header comment. This is the "unverified" fallback of Verification item 4. If the CLI cannot show that Rex pastes a clipboard image to a remote pane, the script stays.
- [ ] **Step 4: Move the install line** (`install -m 0755 clip2ssh "$HOME/.local/bin/clip2ssh"`, macOS only) from the tmux section into the `# --- rex` section.
- [ ] **Step 5: Run it and see it pass.** Run `sh test/check-clip2ssh.sh`. Expected: no `FAIL`.
- [ ] **Step 6: Commit** `clip2ssh: take the host as an argument and copy the path, no tmux`.

### Task 5: Remove tmux and Ghostty

**Files:**
- Delete: `tmux.conf`, `tmux-status`, `ghostty_config`
- Modify: `setup.sh`, `test/verify-tools.sh`, `.github/workflows/setup-linux.yml`

**Interfaces:**
- Consumes: Tasks 2 to 4 are done, so the Rex section and the moved `clip2ssh` line exist.

- [ ] **Step 1: Run the guard and see it fail.** Run `git grep -n -i -E 'tmux|ghostty' -- . ':!docs' ':!init.lua' ':!.claude'`. Expected: many matches.
- [ ] **Step 2: Delete the three files** with `git rm`.
- [ ] **Step 3: Edit `setup.sh`.** Remove: `tmux` from `BREW_PACKAGES`, from both `LINUX_PACKAGES` arrays, from the `[missing]` case list (line 109), and from the Linux gate loop; `terminal-notifier` from `BREW_PACKAGES` (first `git grep terminal-notifier` to confirm that nothing else uses it); the `tmux` dependency check (`command -v tmux`, line 453); the `# --- tmux` section; the `# --- ghostty` section. Reword the Claude Code notification comment (line 565) so it no longer mentions tmux. Keep `pngpaste`.
- [ ] **Step 4: Edit `test/verify-tools.sh`.** Remove `tmux` from both tool lists, the `tmux) "$1" -V ;;` case, the `tmux-status` block, and the `tmux config parses` block.
- [ ] **Step 5: Edit `.github/workflows/setup-linux.yml`.** In both path-filter lists, replace `tmux.conf` with `rex/**`. This is the only change to that file.
- [ ] **Step 6: Run the guard and see it pass.** Run the command of Step 1 again. Expected: no output. Then run `bash -n setup.sh`, the Linux Docker test on both distros, and `setup.sh` once more on `sandbox`. Expected: all pass. Do not run `verify-tools.sh` on the Mac: it needs `setup.sh` to have installed `~/.config/rex/init.lua`, and the owner runs that.
- [ ] **Step 7: Commit** `remove tmux and Ghostty`.

### Task 6: Hand over

**Files:** none.

- [ ] **Step 0: Run the remote checks that the CLI can do on `sandbox`.** Use `rex -S ssh://sandbox run`, `send` and `capture`. Check OSC 52 from a remote pane (print an OSC 52 sequence, then read `pbpaste` on the Mac; item 6), the `REX_BLOCK` and `SSH_CONNECTION` values in a remote pane and the prompt marker (item 10), and `rex terminfo status` on the host. Report each result.
- [ ] **Step 1: Print the owner checklist** in the final message. List the items that the CLI could not check, with the fallback that shipped: the mouse wheel in a shell and in Neovim (item 5), OSC 52 from Neovim over ssh (item 6), image paste to a remote pane and `ctrl+b>P` (items 4 and 11), `shift+enter` in Claude Code (item 7), the bell notification (item 9), the ssh marker in a remote pane (item 10), and `ctrl+b>c` in the current directory (item 1).
- [ ] **Step 2: Print the manual steps** of the spec: the Rex app settings (old Ghostty values), "Copy on Selection", `rex hosts add` for each Linux host, opening Rex once on a new Mac, the notification settings, and deleting the old `~/.tmux*` and Ghostty files by hand.
- [ ] **Step 3: Report** which tasks are committed and which items are "unverified".
