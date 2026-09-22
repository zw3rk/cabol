# Verification — CU-041-cardano-foundation-template-vesting-aike (CABOL smoke)

- date: 2026-09-22
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- canonical command: dune exec cabol -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol
- executed binary: /Users/angerman/Projects/zw3rk/cabol/_build/install/default/bin/cabol
- parse exit: 1
- mechanical parse state: parse-rejected-route-prelock
- header lint: OK
- LIMITATIONS.md: present

## Route diagnostic

    
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:34:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:34:36: Syntax error
  34 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
  34 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Route baseline note: at the campaign base commit the public CABOL route
rejects locked-surface forms (pre-lock surface). A nonzero parse exit is
recorded evidence per plan checklist A5/A6; the accepted-pending-route
STATE is conferred only by the senior reviewer confirming the forms are
sanctioned by the locked fixture. The artifact is never weakened to
satisfy the current route.
