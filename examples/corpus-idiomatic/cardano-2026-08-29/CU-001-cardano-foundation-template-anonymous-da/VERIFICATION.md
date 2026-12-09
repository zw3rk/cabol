# Verification — CU-001-cardano-foundation-template-anonymous-da

- date: 2026-09-23 (W1 authoring gate)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-001, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 25-row wire battery PASS with the approved pluc (7 accept/accept, 18 reject/reject, 0 disclosed: the commit mint arm, anonymous-data.ak:17-37, is a CASE MINTING arm)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-001-cardano-foundation-template-anonymous-da --levels default,O1` (approved pluc)
- exit: 0
- mechanical state: 31-row wire battery PASS (11 accept/accept, 20 reject/reject, 0 gap) at default and -O1, `failures: 0`
- diagnostic: contract CU-001-ANONYMOUS-DATA compiles clean at default and -O1 (no sidecar: the source carries no validator parameters)

## cardalog

- command: `cardalog check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: checked-clean
- diagnostic: CU-001-cardano-foundation-template-anonymous-da.clog: ok (Minting, 1 predicate(s))
- command: `cardalog compile <artifact> [-O 1]` (default and -O1, no sidecar)
- exit: 0 (both levels)
- mechanical state: compiled-clean
- battery: test/cardalog/corpus_batteries/CU-001-cardano-foundation-template-anonymous-da_battery.py, 11 rows (2 accept/accept, 8 reject/reject, 1 disclosed fail-closed), approved pluc, default and -O1 agree

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via the frozen karda_main.exe (no build)
- exit: 0 (check), 0 (compile default), 0 (compile -O1)
- Wave 3d-3 battery: 33-row, 11 original accepts, 22 original rejects, 33 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-001-cardano-foundation-template-anonymous-da.log). Rows: 33 tested. Example accept row reveal-valid; example reject row reveal-wrong-nonce.

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateAnonymousData | params: [Context] | body: [accept]
- lane l88 port (2026-11-13): `pascard check` exit 0 on the rewritten artifact.
- verdict battery pairs-2.json CU-001-cardano-foundation-template-anonymous-da: BASE-vs-HEAD VERDICTS-AGREE at default and -O1 with the pinned pluc (9 contexts; verdict-2-20261113.txt).
- lane l88 r27 (RECORDED GAP, ADDENDUM 13(3)): r27 battery CU-001.prefail value-proves the r22 fail-open (2 accept-of-reject rows at default and -O1, pinned pluc); the unit now refuses — `pascard parse` exit 0 (`name: CardanoFoundationTemplateAnonymousData | params: [ctx] | body: [require-cardano; accept]`), `pascard check` and `pascard compile` (default, -O1) exit 1 with the located `[PASC-EP-E008] unknown predicate 'Blake2bOf'` (87:11), no artifact. R27 battery CU-001.json: CLAIM-VERIFIED RECORDED-GAP.

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): karda route re-run on this unit's artifact — exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection)); refusal confirmed as the row's terminal state (recorded-gap; artifact bytes unchanged). LIMITATIONS.md gained the 'karda — R4-P2 R4P2K residual disposition' section (note refreshed with the R4-P2 parameterization finding: why the landed KRD-29 params channel does not flip this row). No artifact, ledger, or sibling-language file was touched.

## R4BS provenance

- 2026-10-13 (lane R4BS, residual-closure R4 census-class wave, branch family/r4bs-res01): karda LIMITATIONS bullet(s) sharpened — appended the R4BS terminal note naming the landed karda byte views (bytes[`len/at/slice/concat/int], KRD-34 proposal) and/or the stale cabol FUNCTION-catalogue citations (SLICE-BYTES/APPEND-BYTES landed 2026-06-15, cd0eadb06), each bullet keeping its remaining blocking classes; artifact bytes untouched (accepted rows byte-frozen, recorded-gap rows stay refused at their hosts, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-001-cardano-foundation-template-anonymous-da.abas: lane `w1-cu-0001-adabasic` -> `w1-cu-001-adabasic`; CU-001-cardano-foundation-template-anonymous-da.cabol: purpose `minting+spending` -> `minting/spending`, lane `w1-cu-0001-cabol` -> `w1-cu-001-cabol`; CU-001-cardano-foundation-template-anonymous-da.clog: purpose `minting+spending` -> `minting/spending`, lane `w1-cu-0001-cardalog` -> `w1-cu-001-cardalog`; CU-001-cardano-foundation-template-anonymous-da.karda: lane `w1-cu-0001-karda` -> `w1-cu-001-karda`; CU-001-cardano-foundation-template-anonymous-da.pascard: lane `w1-cu-0001-pascard` -> `w1-cu-001-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34.

## Lane 90 r18 provenance

- 2026-11-22 (lane l90-r18-cu-001-karda): locked rewrite — anyValidator with the Minting purpose cast. Route: `dune exec karda -- check` exit 1 with the located `KARD-E2827 line 90 ... unknown TxInfo view `tx`mint`` (was exit 1, `karda vector: empty`). COMMIT C1 as code up to the whole-mint read; C2-C3 and the REVEAL half are contract prose. State stays recorded-gap.
