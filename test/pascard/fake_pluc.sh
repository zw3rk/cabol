#!/bin/sh

input_path=
case "$1" in
  --echo) input_path=$4 ;;
  --costs-stdout) input_path=$4 ;;
  --input-format) input_path=$4 ;;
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
      invalid) printf 'invalid-output' ;;
      validator-timeout) printf 'validator-timeout' ;;
      validator-flood) printf 'validator-flood' ;;
      validator-flood-stderr) printf 'validator-flood-stderr' ;;
      sleep-flat)
        # adv0821 S7: finishes just past the retired 5.0s clamp. A caller
        # budget above the sleep must be respected now that the normalizer
        # only enforces a floor; under the old clamp this was killed at 5.0s.
        sleep 5.5
        printf 'flat-output'
        ;;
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
  --input-format)
    case "$mode" in
      flat-output) ;;
      invalid-output)
        printf 'Parse error: Extra data after program\n' >&2
        exit 1
        ;;
      validator-timeout)
        trap '' TERM
        while :; do :; done
        ;;
      validator-flood)
        i=0
        while [ "$i" -lt 1100 ]; do
          printf '%01024d' 0
          i=$((i + 1))
        done
        ;;
      validator-flood-stderr)
        i=0
        while [ "$i" -lt 1100 ]; do
          printf '%01024d' 0 >&2
          i=$((i + 1))
        done
        ;;
      *)
        printf 'unexpected flat candidate\n' >&2
        exit 1
        ;;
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
