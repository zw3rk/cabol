#!/usr/bin/env bash
# Run after Prepared and Obligations in a fresh generated project.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
cd "${1:?expected a generated Blaster project}"
case "$(awk '/^#import_uplc / {print $2; exit}' CabolBlaster/Prepared.lean)" in
  ctf_03_*)   name=Treasury ;;
  ctf_05_*)   name=PurchaseOffer ;;
  ctf_08_*)   name=LendingDomain ;;
  bank_05_*)  name=Misconfiguration ;;
  bank_06_*)  name=FreeMint ;;
  bank_07_*)  name=NoMint ;;
  bank_08_*)  name=SelfCollision ;;
  bank_09_*)  name=TwinBankDomain ;;
  bank_10_*)  name=Transfer ;;
  *) echo "No domain check for this project" >&2; exit 2 ;;
esac
cat "$here/Context.lean" "$here/$name.lean" |
  "$here/../../scripts/run_lake_timeout.sh" 300 -- lake env lean --stdin
