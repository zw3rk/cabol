#!/usr/bin/env bash
# S5 is manager-authorized only. This lane wrapper never launches it.
set -euo pipefail
echo "bank-09 prefix replay is not authorized by B-T0-R3 S1-S4" >&2
exit 2
