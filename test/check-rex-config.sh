#!/bin/bash
# Checks rex/init.lua against the shortcut table of the Rex migration spec:
# it loads, it binds the tmux-style keys, it avoids the key combinations that
# ChainYourMac owns, and it names only actions that a Rex client offers.
cd "$(dirname "$0")/.." || exit 1
cfg=rex/init.lua
failed=0
fail() { echo "FAIL: $*"; failed=1; }

[[ -f $cfg ]] || { fail "$cfg does not exist"; exit 1; }

# every key, action and argument table that the spec promises; keys are spelled as in init.lua,
# argument tables have no spaces
expected="
ctrl+shift+left client.tab.previous
ctrl+shift+right client.tab.next
ctrl+cmd+shift+left pane.focus.left
ctrl+cmd+shift+right pane.focus.right
ctrl+cmd+shift+up pane.focus.up
ctrl+cmd+shift+down pane.focus.down
shift+enter pane.send_key {key=\"ctrl+j\"}
ctrl+b>ctrl+b pane.send_key {key=\"ctrl+b\"}
ctrl+b>c client.tab.new
ctrl+b>b client.navigate.back
ctrl+b>ctrl+p client.tab.previous
ctrl+b>ctrl+n client.tab.next
ctrl+b>p client.tab.move.backward
ctrl+b>n client.tab.move.forward
ctrl+b>z pane.zoom
ctrl+b>[ pane.copy_mode.enter
ctrl+b>shift+\\\\ pane.split.right
ctrl+b>shift+- pane.split.down
ctrl+b>x pane.close
ctrl+b>, client.tab.rename
ctrl+b>shift+4 session.rename
ctrl+b>w session.switch
ctrl+b>left pane.focus.left
ctrl+b>right pane.focus.right
ctrl+b>up pane.focus.up
ctrl+b>down pane.focus.down
alt+cmd+left pane.resize {direction=\"left\"}
alt+cmd+right pane.resize {direction=\"right\"}
alt+cmd+up pane.resize {direction=\"up\"}
alt+cmd+down pane.resize {direction=\"down\"}
ctrl+b>shift+r client.config.reload
ctrl+b>shift+p pane.insert_file
"
for n in 1 2 3 4 5 6 7 8 9; do expected="$expected
ctrl+b>$n client.tab.goto {index=$n}"; done

# the key, action and argument table of every rex.bind call: lines of "KEY ACTION ARGS"
bound=$(sed -nE 's/^[[:space:]]*rex\.bind\("([^"]*)",[[:space:]]*"([^"]*)"(,[[:space:]]*(\{[^}]*\}))?\).*/\1 \2 \4/p' "$cfg" |
  awk '{ args = ""; for (i = 3; i <= NF; i++) args = args $i; print $1, $2 (args == "" ? "" : " " args) }')

while read -r key action args; do
  [[ -n $key ]] || continue
  printf '%s\n' "$bound" | grep -qxF -- "$key $action${args:+ $args}" || fail "$cfg does not bind $key to $action${args:+ with $args}"
done <<EOF
$expected
EOF

# a later binding of the same key wins in Rex, and a call that this check does not read could undo a binding
for key in $(printf '%s\n' "$bound" | awk '{ print $1 }' | sort | uniq -d); do
  fail "$cfg binds $key more than once; the later binding wins"
done
grep -E '^[[:space:]]*rex\.' "$cfg" | grep -vE '^[[:space:]]*rex\.(bind|unbind)\(' | grep -q . && fail "$cfg calls rex.* other than rex.bind and rex.unbind; this check does not read it"
[[ $(grep -cE 'rex\.bind\(' "$cfg") -eq $(printf '%s\n' "$bound" | grep -c .) ]] || fail "$cfg has a rex.bind call that this check cannot read; put each call on one line"

# keys that init.lua takes away from the Rex defaults: alt+cmd+arrow also moves pane focus, and only ctrl+cmd+shift+arrow should
unbound=$(sed -nE 's/^[[:space:]]*rex\.unbind\("([^"]*)"\)[[:space:]]*(--.*)?$/\1/p' "$cfg")
for key in alt+cmd+left alt+cmd+right alt+cmd+up alt+cmd+down; do
  printf '%s\n' "$unbound" | grep -qxF -- "$key" || fail "$cfg does not unbind $key, the Rex default for pane focus"
done
# an unbind removes the binds before it, so a key that is both bound and unbound needs its unbind first
for key in $unbound; do
  unbind_line=$(grep -nF "rex.unbind(\"$key\")" "$cfg" | head -1 | cut -d: -f1)
  bind_line=$(grep -nF "rex.bind(\"$key\"," "$cfg" | head -1 | cut -d: -f1)
  [[ -z $bind_line || $unbind_line -lt $bind_line ]] || fail "$cfg unbinds $key after it binds it; the unbind removes the bind"
done
[[ $(grep -cE 'rex\.unbind\(' "$cfg") -eq $(printf '%s\n' "$unbound" | grep -c .) ]] || fail "$cfg has a rex.unbind call that this check cannot read; use rex.unbind(\"key\") on one line"

# ChainYourMac owns ctrl+alt combinations; a bound chord with both modifiers would clash
while read -r key action _; do
  [[ -n $key ]] || continue
  for chord in $(printf '%s' "$key" | tr '>' ' '); do
    if printf '%s\n' "$chord" | grep -Eq '(^|\+)(ctrl|control)\+' &&
       printf '%s\n' "$chord" | grep -Eq '(^|\+)(alt|opt|option)\+'; then
      fail "$key uses ctrl with alt; ChainYourMac owns that"
    fi
  done
done <<EOF
$bound
EOF

# the rex binary: on PATH, or in the Mac app support folder (exists after Rex ran once)
rex=$(command -v rex)
if [[ -z $rex ]]; then
  mac="$HOME/Library/Application Support/com.superlogical.rex/RexServer/Versions/Current/Rex Server.app/Contents/MacOS/rex"
  [[ -x $mac ]] && rex=$mac
fi

if [[ -z $rex ]]; then
  echo "SKIP: rex is not installed here; the load check and the action check did not run"
else
  "$rex" config check "$cfg" >/dev/null 2>&1 || { fail "rex config check reports errors:"; "$rex" config check "$cfg" 2>&1 | grep '^error'; }

  # config check does not know action names; ask a connected app client for its list
  client=$("$rex" client ls --json 2>/dev/null | jq -r '[.clients[] | select(.info.kind == "app")][0].client_id // empty')
  if [[ -z $client ]]; then
    echo "SKIP: no Rex client connected; the action names were not checked"
  else
    offered=$("$rex" -C "$client" actions 2>/dev/null | awk 'NR > 1 {print $1}')
    while read -r key action _; do
      [[ -n $action ]] || continue
      printf '%s\n' "$offered" | grep -qxF -- "$action" || fail "$key names $action, which the Rex client does not offer"
    done <<EOF
$bound
EOF
  fi
fi

[[ $failed -eq 0 ]] && echo "check-rex-config: OK"
exit $failed
