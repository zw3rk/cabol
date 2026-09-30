#!/usr/bin/env bash
# Record the sealed matrix environment without compiling a project.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

[ "$#" -eq 1 ] || exit 64
record=$1

case ${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES-unset}:${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY-unset} in
  unset:unset) profile=plain ;;
  1:unset) profile=legacy-list ;;
  1:1) profile=legacy-list-data-only ;;
  *) profile=invalid ;;
esac

printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' \
  "${BLASTER_CTF_CASES-unset}" \
  "$profile" \
  "${BLASTER_LAKE_TIMEOUT_SECONDS-unset}" \
  "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES-unset}" \
  "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY-unset}" \
  "${BLASTER_LAKE_REUSE-unset}" \
  "${BLASTER_LAKE_PREP_CEK-unset}" \
  "${CABOL-unset}" \
  "${BLASTER_MANIFEST_RUNNER-unset}" \
  "${BLASTER_CTF_TARGETS-unset}" \
  "${BLASTER_CTF_OPTIMIZATION_LEVEL-unset}" \
  "${BLASTER_CTF_PREP_FUEL-unset}" \
  "${BLASTER_CTF_SOLVER_TIMEOUT-unset}" \
  "${BLASTER_LAKE_PREP_CEK_PATCH-unset}" \
  "${BLASTER_NIX_PROOF_TOOLS-unset}" \
  "${LAKE-unset}" \
  "${BLASTER_CTF_WORKDIR-unset}" \
  "${BLASTER_CTF_MATRIX_DRIVER-unset}" >> "$record"
