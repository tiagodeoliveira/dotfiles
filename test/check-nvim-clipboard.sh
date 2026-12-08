#!/bin/bash
# Checks when init.lua sends yanks to the terminal with OSC 52: over ssh (SSH_TTY), and in a
# Rex pane on Linux (REX_BLOCK), which starts from the Rex server and has no SSH_TTY. On the
# Mac a Rex pane keeps the system clipboard.
cd "$(dirname "$0")/.." || exit 1
failed=0
fail() { echo "FAIL: $*"; failed=1; }

command -v nvim >/dev/null 2>&1 || { echo "SKIP: nvim is not installed here"; exit 0; }

out="$(mktemp)"
trap 'rm -f "$out"' EXIT

# provider VAR=value...: the name of vim.g.clipboard after init.lua loads, or "none"
provider() {
  env -u SSH_TTY -u REX_BLOCK OUT="$out" "$@" nvim --headless -u init.lua \
    -c 'lua vim.fn.writefile({ vim.g.clipboard and vim.g.clipboard.name or "none" }, os.getenv("OUT"))' \
    -c 'qa!' >/dev/null 2>&1
  /bin/cat "$out"
}

[[ $(provider SSH_TTY=/dev/pts/1) == "OSC 52" ]] || fail "init.lua does not use OSC 52 when SSH_TTY is set"
[[ $(provider X=1) == none ]] || fail "init.lua uses OSC 52 with neither SSH_TTY nor REX_BLOCK"
if [[ $(uname -s) == Darwin ]]; then
  [[ $(provider REX_BLOCK=block:test) == none ]] || fail "init.lua uses OSC 52 in a Rex pane on the Mac, which has a system clipboard"
else
  [[ $(provider REX_BLOCK=block:test) == "OSC 52" ]] || fail "init.lua does not use OSC 52 in a Rex pane on Linux"
fi

[[ $failed -eq 0 ]] && echo "check-nvim-clipboard: OK"
exit $failed
