#!/bin/bash
# Drives the power menu on the live bar over IPC and the keyboard (wtype), in
# dry run, so no row ever really locks, sleeps, logs out, restarts or shuts
# down. Each run is shown as a notification and checked here.
# Usage: tests/run-tests.sh      (needs the widget on the bar and wtype)
set -u
T=hornet.power-menu
pass=0; fail=0
ok() { echo "PASS $1"; pass=$((pass+1)); }
ko() { echo "FAIL $1 :: $2"; fail=$((fail+1)); }
st() { omarchy-shell "$T" state | jq -r "$1"; }
eq() { local got; got=$(st "$2"); [[ $got == "$3" ]] && ok "$1" || ko "$1" "got [$got] want [$3]"; }
key() { wtype "$@"; sleep 0.25; }

command -v wtype >/dev/null || { echo "needs wtype"; exit 2; }
omarchy-shell "$T" state >/dev/null 2>&1 || { echo "$T is not on the bar"; exit 2; }

omarchy-shell "$T" setDryRun true
trap 'omarchy-shell "$T" close; omarchy-shell "$T" setDryRun false' EXIT
eq "dry run on" .dryRun true
# Never press Enter on a row unless the menu is in dry run.
guard() { [[ $(st .dryRun) == true ]] || { echo "ABORT: dry run is off"; exit 3; }; }
guard

# Rows and the exact command each runs
eq "lock command"     '.rows[]|select(.id=="lock").command'     "omarchy-system-lock"
eq "logout command"   '.rows[]|select(.id=="logout").command'   "omarchy system logout"
eq "reboot command"   '.rows[]|select(.id=="reboot").command'   "omarchy system reboot"
eq "shutdown command" '.rows[]|select(.id=="shutdown").command' "omarchy system shutdown"
if omarchy-hibernation-available && ! omarchy-sleep-disabled; then
  eq "hibernate shown" '[.rows[].id]|index("hibernate")!=null' true
else
  eq "hibernate hidden" '[.rows[].id]|index("hibernate")' null
fi
if ! omarchy-toggle-enabled suspend-off && ! omarchy-sleep-disabled; then
  eq "sleep command" '.rows[]|select(.id=="sleep").command' "systemctl suspend"
fi
if [[ -d /sys/firmware/efi ]]; then
  eq "firmware command" '.rows[]|select(.id=="firmware").command' "omarchy system firmware"
fi
eq "only session-ending rows confirm" '[.rows[]|select(.confirm).id]|join(",")' \
  "$(st '[.rows[].id|select(.=="logout" or .=="reboot" or .=="firmware" or .=="shutdown")]|join(",")')"

# Keyboard
omarchy-shell "$T" open; sleep 0.8
eq "opens" .opened true
eq "no cursor until a key" .cursorActive false
key -k Down;  eq "first Down shows cursor on first row" .cursor lock
key k;        eq "k stops at the top" .cursor lock
for _ in $(seq 12); do key j; done
eq "j stops at the bottom" .cursor shutdown
guard; key -k Return; eq "Enter arms shut down" .armed shutdown
eq "armed label" '.rows[-1].label' "Click again to shut down"
key -k Escape; eq "Escape disarms first" .armed ""
eq "...and keeps it open" .opened true
guard; key -k Return; key -k Up; eq "moving disarms" .armed ""
key -k Down; guard; key -k Return; sleep 4.3; eq "arming times out" .armed ""
key -k Escape; eq "Escape closes" .opened false

# Every row, run in dry run
run_row() {  # id
  local id=$1 n confirm
  n=$(st "[.rows[].id]|index(\"$id\")")
  confirm=$(st ".rows[$n].confirm")
  omarchy-shell "$T" open; sleep 0.8
  key -k Down; for ((i = 0; i < n; i++)); do key -k Down; done
  local before; before=$(st .lastCommand)
  guard; key -k Return
  if [[ $confirm == true ]]; then
    eq "$id waits for confirmation" .lastCommand "$before"
    eq "$id armed" .armed "$id"
    guard; key -k Return
  fi
  eq "$id ran (dry)" .lastCommand "$(st ".rows[$n].command")"
  eq "$id closed the popup" .opened false
  sleep 0.3
}
for id in $(st '.rows[].id'); do run_row "$id"; done

echo "--- $pass passed, $fail failed"
(( fail == 0 ))
