# Verification — CU-041-cardano-foundation-template-vesting-aike (CABOL smoke)

- date: 2026-09-22 (regenerated after revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- canonical command: dune exec cabol -- parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol
- executed binary: _build/install/default/bin/cabol
- parse exit: 1
- mechanical parse state: parse-rejected-route-prelock
- header lint: OK — all 12 A1 tokens present (lint performed by controller script; no dedicated repo lint tool exists yet, planned for T-13)
- LIMITATIONS.md: present (revise round 1 added the else(_) fail mapping entry)
- revision: 1 — line 17 `SCRIPT-PURPOSE. SPENDING.` removed per senior review F-1; no other artifact change

## Route diagnostic

    
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:33:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.cabol:33:36: Syntax error
  33 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
  33 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Route baseline note: at the campaign base commit the public CABOL route
rejects locked-surface forms (pre-lock surface). A nonzero parse exit is
recorded evidence per plan checklist A5/A6; the accepted-pending-route
STATE is conferred only by the senior reviewer confirming the forms are
sanctioned by the locked fixture. The artifact is never weakened to
satisfy the current route.
