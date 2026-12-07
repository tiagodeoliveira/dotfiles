#!/bin/bash
# Checks clip2ssh with stub pngpaste, ssh and pbcopy: it prints the remote path of the
# uploaded image, copies that path to the clipboard, and fails loudly without a host
# or without an image. It must not need tmux.
cd "$(dirname "$0")/.." || exit 1
failed=0
fail() { echo "FAIL: $*"; failed=1; }

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin"
printf '#!/bin/sh\n[ -n "$STUB_NO_IMAGE" ] && exit 1\necho png > "$1"\n' > "$tmp/bin/pngpaste"
printf '#!/bin/sh\necho "$@" > "$STUB_DIR/ssh.args"\ncat > /dev/null\nprintf %%s /remote/.cache/clip/clip-test.png\n' > "$tmp/bin/ssh"
printf '#!/bin/sh\ncat > "$STUB_DIR/pbcopy.in"\n' > "$tmp/bin/pbcopy"
chmod +x "$tmp/bin/"*

run() { env PATH="$tmp/bin:$PATH" STUB_DIR="$tmp" "$@"; }

out=$(run sh clip2ssh myhost 2>"$tmp/err"); rc=$?
[[ $rc -eq 0 ]] || fail "clip2ssh myhost exits $rc: $(cat "$tmp/err")"
[[ $out == /remote/.cache/clip/clip-test.png ]] || fail "clip2ssh prints '$out', not the remote path"
[[ $(cat "$tmp/pbcopy.in" 2>/dev/null) == /remote/.cache/clip/clip-test.png ]] || fail "clip2ssh does not copy the remote path to the clipboard"
grep -q myhost "$tmp/ssh.args" 2>/dev/null || fail "clip2ssh does not upload to the given host"

out=$(run sh clip2ssh 2>"$tmp/err"); rc=$?
[[ $rc -eq 1 && -z $out ]] || fail "clip2ssh without a host exits $rc and prints '$out'"
grep -q '^clip2ssh:' "$tmp/err" || fail "clip2ssh without a host prints no message on stderr"

out=$(run STUB_NO_IMAGE=1 sh clip2ssh myhost 2>"$tmp/err"); rc=$?
[[ $rc -eq 1 && -z $out ]] || fail "clip2ssh without an image exits $rc and prints '$out'"
grep -q 'no image' "$tmp/err" || fail "clip2ssh without an image does not say so"

if grep -n tmux clip2ssh; then fail "clip2ssh still uses tmux"; fi

[[ $failed -eq 0 ]] && echo "check-clip2ssh: OK"
exit $failed
