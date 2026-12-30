#!/bin/bash
# The installer requires a foreground terminal and an unprivileged console user.
printf '%s\n' 'M1 Air • Installing the pinned build and applying eligible Dock settings…'
rev=eff6a60603b721b5faf2375a1cdd2b1cb9608615; script=$(/usr/bin/curl -qfsSL "https://raw.githubusercontent.com/Krrish2004/MacM1-Upgrade/$rev/install.sh") && M1AIR_REV="$rev" /bin/bash -c "$script"
result=$?
if [ "$result" -ne 0 ]; then
  printf '\nM1 Air stopped with exit code %d. Check the output above.\n' "$result" >&2
else
  printf '\nM1 Air finished. To undo its settings, run\n"%s/Library/Application Support/M1Air/current/m1-air" undo\n' "$HOME"
fi
exit "$result"
