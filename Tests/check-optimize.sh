#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
src='.build.noindex/M1 OverClocking Lab.app/Contents/Resources/Optimize.command'
test -x "$src"
cmp "$src" Resources/Optimize.command
/bin/bash -n "$src"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
sed 's|/usr/bin/curl|stub_fetch|' "$src" > "$work/test.command"
stub_fetch(){
  [[ $1 == -qfsSL && $2 == https://raw.githubusercontent.com/Krrish2004/MacM1-Upgrade/eff6a60603b721b5faf2375a1cdd2b1cb9608615/install.sh ]] || return 50
  printf '%s\n' '[[ $M1AIR_REV == eff6a60603b721b5faf2375a1cdd2b1cb9608615 ]] || exit 51' 'echo ran-stub' 'exit "$STUB_RESULT"'
  return "$FETCH_RESULT"
}
for pair in '0 0' '22 0' '0 7'; do
 read -r FETCH_RESULT STUB_RESULT <<< "$pair"
 export FETCH_RESULT STUB_RESULT
 result=0
 (set +e;source "$work/test.command") >"$work/out" 2>&1 || result=$?
 [[ $result == $((FETCH_RESULT+STUB_RESULT)) ]]
 if [[ $FETCH_RESULT == 0 ]];then grep -q ran-stub "$work/out";else ! grep -q ran-stub "$work/out";fi
 echo "Passed fetch=$FETCH_RESULT installer=$STUB_RESULT"
done
