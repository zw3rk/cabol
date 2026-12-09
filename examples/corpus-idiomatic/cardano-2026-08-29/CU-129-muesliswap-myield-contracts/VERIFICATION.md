# Verification — CU-129-muesliswap-myield-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-129-muesliswap-myield-contracts --workdir <workdir>` (default -O3 and -O1; approved pluc)
- exit: 0 (`rows: 42 failures: 0`)
- mechanical state: 21-row original-wire battery PASS (8 accept/accept, 13 reject/reject, 0 disclosed gap) at default and -O1, expect_cabol == expect_original on every row
- diagnostic: contract CU-129-MUESLISWAP-MYIELD-MINTING compiles clean at default and -O1

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MuesliswapMyieldContracts | params: [Context] | body: [require; accept]

- (superseded w3d2) controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- (superseded w3d2) lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- (superseded w3d2) verdict battery pairs-2.json CU-129-muesliswap-myield-contracts: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (11 contexts; verdict-2-20261113.txt).
- (superseded w3d2) lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-129.prefail value-proves the pre-r27 form fail-open (wrong-composition + post-deadline mints accept); composition/deadline legs inexpressible; located refusal, no artifact ships at default and -O1; the unit now refuses — `pascard parse` exit 0, `pascard check` and `pascard compile` (default, -O1) exit 1 with the located [PASC-EP-E008] (133:11), no artifact. R27 battery CU-129.json: CLAIM-VERIFIED RECORDED-GAP.
- lane w3d2: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-129.json CLAIM-VERIFIED FAITHFUL (26/26 rows: 11 accepts, 15 rejects; rows acc-mint-upper-deadline-open, rej-mint-upper-deadline-closed, acc-burn-owner-post-deadline and rej-mint-extra-name-under-own-policy pin the fence, the burn arm and the composition census, default and -O1 agree under the pinned pluc); the r27 refusal and prefail batteries are retired history.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact>` (battery CU-129, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 16-row original-shaped wire battery PASS with the approved pluc (5 accept/accept, 11 reject/reject, 0 disclosed); every row is cited to Minting.hs lines and carries the original's verdict.

## karda

- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3a battery: 21-row, 10 original accepts, 11 original rejects, 21 MATCH, default and -O1 agree under the pinned pluc (r36-batteries/CU-129-muesliswap-myield-contracts.log).

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: myield_mint/1 | clauses: 2

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4 R4MO provenance

Lane R4MO (map operations census class, 2026-10-13) appended a
`## R4-MO map-operations posture` section to this unit's LIMITATIONS.md
(no artifact bytes changed — accepted rows stay byte-frozen): the
per-bullet sharpening of the map-operations class posture against the
landed cabol keyed datum-map probes (`map-value-of-key`,
`map-contains-key`, `map-entry-count`, `data-as-integer`,
`data-as-bytestring`, src/cps/transform.ml) and the standing residuals
named per bullet (loop-bound map iteration; votes view). Value-level
evidence: the R4-MO block in test/test_call_cps.ml (13 tests, concrete V3
fixtures through the reference evaluator).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## compile-examples provenance

- 2026-10-15 (lane family/compile-examples): WS-OWNER-PKH usage re-spelled `USAGE BYTE-STRING` (was `USAGE PAYMENT-KEY-HASH`, which expands the picture to X(56) at parse and cannot carry the 28-byte owner-hash literal); literal bytes and consumers unchanged. LIMITATIONS.md cabol bullet added. Artifact now compiles at -O 1.

## Lane 59 C1 value-level cells (2026-11-04, branch family/cabol-corpus-backlog-20261104)

- Classification: (b) — valid ledger-shaped contexts faulted on main 859baa83d (wrong reject). Root cause in the shared backend, not the port: WORKING-STORAGE `USAGE BYTE-STRING` items parse to the shared `Data` usage and were declaration-marked Data-bound, but bind raw bytestrings at init; `value-of-mint-asset`'s token-name key then reached `equalsData` raw and faulted `Type mismatch: Expected data constant` on every policy-matching mint (src/cps/transform.ml `mark_data_usage`; fixed to leave WS leaf scalars unmarked so lifting wraps them). The port spelling is unchanged. No sibling arm uses this probe (pascard signer-only; adabasic reject-all; karda no-entry; cardalog signer clause), so no sibling port change.
- Route: branch `_build/default/src/cabol.exe` compile at -O 1 and default, applied with the fixed pluc (/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc). Ledger-shaped V3 contexts (Conway 16-field TxInfo: fee/lovelace integers, wdrl `Map []`, txId 32 bytes, treasury/donation `Constr 1 []`; Minting `Constr 0 [CS]`; opaque redeemer): owner `a3f48e41…2274`, MYIELD `4d5949454c44`, deadline 1661612400000.
- Captures: `.../scratchpad/takeover/corpback/r1/cells129/` (`<case>.arg`, `<case>.<O1|default>.out`, `unit.<O1|def>.uplc`). Accept stdout is `(program 1.1.0 (con unit ()))`; rc 6 is rejection. Pre-fix MAIN faults (`Type mismatch: Expected data constant`, rc 6) on every policy-matching row below are recorded in the lane report, not here.
- O1 and default agree on all 15 rows (sites below are O1; default sites sit at the same gates):

| case | exit | output |
| --- | --- | --- |
| burn/owner/before (qty -5, owner, range ends 1661612399999 closed) | 0 | `(program 1.1.0 (con unit ()))` |
| burn/owner/late-range (qty -5, owner, range ends at deadline closed) | 0 | `(program 1.1.0 (con unit ()))` |
| mint/owner/before (qty 7, owner, range ends before deadline) | 0 | `(program 1.1.0 (con unit ()))` |
| mint/owner/open-at-D (qty 7, owner, open upper = deadline) | 0 | `(program 1.1.0 (con unit ()))` |
| mint/other/before (non-owner signer) | 6 | `unit.O1.uplc:671:69: Evaluation error: Encountered error term` (signature gate) |
| mint/unsigned/before (no signatories) | 6 | `unit.O1.uplc:671:69: Evaluation error: Encountered error term` (signature gate) |
| mint/owner/closed-at-D (closed upper = deadline) | 6 | `unit.O1.uplc:541:69: Evaluation error: Encountered error term` (deadline gate) |
| mint/owner/posinf (PosInf upper) | 6 | `Evaluation error: headList: empty list` (disclosed non-finite corner: source rejects, artifact rejects via the decode fault — same verdict) |
| burn/owner/neginf-upper (NegInf upper; burn is time-exempt) | 0 | `(program 1.1.0 (con unit ()))` |
| mint/owner/neginf-upper (NegInf upper) | 6 | `Evaluation error: headList: empty list` (disclosed fail-closed corner: source accepts with signature, artifact rejects) |
| burn/owner/wrong-name (token `4f54484552`) | 6 | `unit.O1.uplc:419:69: Evaluation error: Encountered error term` (shape gate) |
| mint/owner/zero-qty (qty 0) | 6 | `unit.O1.uplc:419:69: Evaluation error: Encountered error term` (disclosed zero-quantity corner) |
| empty-mint/owner (mint `Map []`) | 6 | `unit.O1.uplc:865:69: Evaluation error: Encountered error term` (census gate) |
| foreign-singleton/owner (single non-MYIELD name) | 6 | `unit.O1.uplc:419:69: Evaluation error: Encountered error term` (shape gate) |
| wrong-purpose-spending (Spending ScriptInfo) | 6 | `unit.O1.uplc:1044:69: Evaluation error: Encountered error term` (boundary gate) |

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-129-karda): locked rewrite — anyValidator with the Minting purpose cast (R3 blocker retired; own policy id from the ScriptInfo; FAM-2 0x owner literal; validity upper-end fence). Route: `dune exec karda -- check` exit 0 (was exit 1, `karda vector: empty`). Pinned-pluc verdict table T/l90-karda/r18/verdict_cu129.py: 5 accepts + 9 business rejects + 1 disclosed degenerate corner + 5 purpose rejects + 6 ScriptInfo mutants + 6 envelope rows, default and -O1, FAILS = 0. Fees: def cpu 28866432 mem 103113, -O1 cpu 69743866 mem 268194.

- 2026-11-22 (lane l90-r20, review r18 B1): whole-mint census removed — the shape gate now reads only the own-policy map (`count_at(`script) = 1`, `n = own_total`), matching the source's Map.lookup; other-policy mints no longer affect the verdict. Review 40-row battery replay (T/l90-karda/r20/replay_cu129.py): all 39 source rows == source verdict at default and -O1 incl. the three SOURCE-ACCEPTS rows, FAILS = 0 (disclosed unreachable zero-qty corner accepts as before). Corrected probe T/l90-karda/r20/verdict_cu129.py FAILS = 0. Fees: def cpu 25669038 mem 89955, -O1 cpu 64946276 mem 246932.

## lane 90 r37 provenance

- lane 90 r37: battery schema migrated to ORIGINAL-verdict expects (no verdict change); r37 battery: 21 rows, 10/11, all MATCH, 0 wrong-accepts at both levels.
