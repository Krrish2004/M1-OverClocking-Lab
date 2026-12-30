#!/bin/bash
set -eu
[[ $EUID != 0 && -t 0 && -t 1 && -z ${SSH_CONNECTION:-} && -z ${SSH_TTY:-} ]] || exit 54
read -r group foreground < <(/bin/ps -o pgid=,tpgid= -p "$$")
printf "process group %s foreground %s\n" "$group" "$foreground"
[[ "$group" == "$foreground" ]] || exit 55
[[ -t 0 ]] </dev/tty || exit 57
echo "preflight passed"
exit 13
