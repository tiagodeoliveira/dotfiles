#!/bin/bash
# Checks zshrc: it parses, it has no tmux code, and the ssh marker of the prompt
# shows over ssh and in a Rex pane on Linux, but not in a Rex pane on macOS.
cd "$(dirname "$0")/.." || exit 1
failed=0
fail() { echo "FAIL: $*"; failed=1; }

zsh -n zshrc || fail "zshrc does not parse"
if grep -in tmux zshrc; then fail "zshrc still mentions tmux"; fi

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
sed -n '/^prompt_context()/,/^}/p' zshrc > "$tmp/prompt_context.zsh"
[[ -s "$tmp/prompt_context.zsh" ]] || fail "zshrc has no prompt_context function"

# marker VAR=value ...: the text prompt_context draws, with ssh and Rex variables cleared first
marker() {
  env -u SSH_CONNECTION -u REX_SESSION -u REX_BLOCK -u TEST_OSTYPE "$@" zsh -f -c '
    prompt_segment() { print -r -- "$*" }
    DEFAULT_USER=$USERNAME
    source "$1"
    [[ -n $TEST_OSTYPE ]] && OSTYPE=$TEST_OSTYPE
    prompt_context' zsh "$tmp/prompt_context.zsh"
}

[[ $(marker SSH_CONNECTION="1 2 3 4") == *🌐* ]] || fail "no ssh marker when SSH_CONNECTION is set"
[[ $(marker REX_BLOCK=block:x TEST_OSTYPE=linux-gnu) == *🌐* ]] || fail "no ssh marker in a Rex pane on Linux"
[[ $(marker REX_BLOCK=block:x TEST_OSTYPE=darwin25) != *🌐* ]] || fail "ssh marker in a Rex pane on macOS"
[[ $(marker TEST_OSTYPE=linux-gnu) != *🌐* ]] || fail "ssh marker on Linux outside ssh and outside Rex"

[[ $failed -eq 0 ]] && echo "check-zshrc: OK"
exit $failed
