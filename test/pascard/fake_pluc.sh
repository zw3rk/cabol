#!/bin/sh

input_path=
case "$1" in
  --echo) input_path=$4 ;;
  --costs-stdout) input_path=$4 ;;
esac
mode=empty
pid_file=
if [ -n "$input_path" ] && [ -f "$input_path" ]; then
  mode=$(sed -n '1p' "$input_path")
  pid_file=$(sed -n '2p' "$input_path")
fi

if [ -n "$pid_file" ]; then
  printf '%s\n' "$$" > "$pid_file"
fi

case "$1" in
  --echo)
    case "$mode" in
      flat) printf 'flat-output' ;;
      flood)
        i=0
        while [ "$i" -lt 1100 ]; do
          printf '%01024d' 0
          i=$((i + 1))
        done
        ;;
      flood-stderr)
        i=0
        while [ "$i" -lt 1100 ]; do
          printf '%01024d' 0 >&2
          i=$((i + 1))
        done
        ;;
      timeout-kill)
        trap '' TERM
        while :; do :; done
        ;;
      timeout-term)
        while :; do :; done
        ;;
      *) ;;
    esac
    ;;
  --costs-stdout)
    case "$mode" in
      cost-nonzero)
        printf '({cpu: 7 | mem: 8})\n'
        printf '({cpu: 99 | mem: 100})\n' >&2
        exit 1
        ;;
      cost-flood)
        i=0
        while [ "$i" -lt 1100 ]; do
          printf '%01024d' 0
          i=$((i + 1))
        done
        ;;
      cost-bad) printf '({cpu: 7junk | mem: 8})\n' ;;
      *) printf '({cpu: 7 | mem: 8})\n' ;;
    esac
    ;;
  --version) printf 'pluc version 0.2.0\n' ;;
  *) exit 2 ;;
esac
