#!/bin/bash -p
# Run with /bin/bash -p: privileged mode disables BASH_ENV/ENV startup hooks
# and imported functions/options before this public-only boundary is entered.
set -eu

if (( $# == 0 )); then
  printf '%s\n' 'usage: midnight_ocaml_env.sh command [argument ...]' >&2
  exit 64
fi

public_environment=(
  "PATH=${PATH-}"
  "OCAMLPATH=${OCAMLPATH-}"
  "CAML_LD_LIBRARY_PATH=${CAML_LD_LIBRARY_PATH-}"
  'OUNIT_RUNNER=sequential'
  "NIX_LDFLAGS=${NIX_LDFLAGS-}"
  "NIX_CFLAGS_COMPILE=${NIX_CFLAGS_COMPILE-}"
)

# Nix accumulateRoles needs these markers to use the unsuffixed flags.
# Enumerate names only; read values only after validating the exact role and
# underscore-mangled platform grammar. Never expand arbitrary NIX_* values.
role_pattern='^NIX_CC_WRAPPER_TARGET_(BUILD|HOST|TARGET)_[a-zA-Z0-9]+(_[a-zA-Z0-9]+)+$'
for role_name in "${!NIX_CC_WRAPPER_TARGET_@}"; do
  if [[ $role_name =~ $role_pattern ]] && [[ ${!role_name} == 1 ]]; then
    public_environment+=("$role_name=1")
  fi
done

exec env -i "${public_environment[@]}" "$@"
