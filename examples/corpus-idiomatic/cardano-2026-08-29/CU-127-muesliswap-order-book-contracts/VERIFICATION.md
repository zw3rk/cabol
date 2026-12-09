# Verification — CU-127-muesliswap-order-book-contracts

- date: 2026-09-30
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-127-muesliswap-order-book-contracts`
- exit: 0 (rows: 136 failures: 0 = 68 battery rows x default -O3 and -O1, approved pluc)
- mechanical state: compiled clean; 68 rows (24 ACCEPT / 43 REJECT wire rows, 1 purpose row), expect_cabol == expect_original on every row, 0 gap rows

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (controller re-gate 2026-09-30)
- diagnostic: name: MuesliswapOrderBookContracts | params: [ctx] | body: [require-cardano; case]

- controller r1 gate note: the lane's provenance key block sat after the prose banner inside the
  leading (** ... *) comment (PAS-02 leading-block law); the 12-key block was moved to the file top in
  canonical order and the comment terminator relocated to the prose end — comment-position edit only,
  values verified against units.jsonl (coverage controller_fix).
- lane w3d3: `pascard check` exit 0, compile exit 0 at default and -O1; value battery r37-batteries/CU-127.json CLAIM-VERIFIED FAITHFUL (68/68 rows: 24 accepts, 44 rejects, 0 disclosed; pinned pluc, default and -O1; source-derived oracle over the Plutus V1 original, not executed on this wire). The shipped artifact renders CancelOrder and the full FullMatch (leg 1, leg 2 and twoParties) on the original nested wire shape, for example acc-cancel-creator-signs, acc-match-canonical-pair and rej-match-three-own-script-inputs.

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O 1] <artifact>` (battery CU-127, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 68-row original-shaped wire battery PASS with the approved pluc (24 accept/accept, 44 reject/reject, 0 disclosed); every row is cited to OrderValidator.hs lines and carries the source-derived verdict of the Plutus V1 original (the V1 script was not executed on this V3 wire; FAITHFUL, Wave 3d-3).

## karda

- command: `karda check` and `karda compile` of the artifact at default and `-O 1` (built karda, pinned pluc `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`), driven by `KARDA_BIN=<karda> python3 scripts/test/family/regen_karda_battery_logs.py CU-127-muesliswap-order-book-contracts`.
- exit: 0 at both levels; `ok`.
- mechanical state: compiled-and-evaluated. Live battery r36-batteries/CU-127-muesliswap-order-book-contracts.json: 77 rows, every artifact verdict equals the original verdict and the pluc verdict at default and -O1 (77 MATCH + 0 DIFFs: 28 original accepts, 49 original rejects), claim FAITHFUL. The 3 former extra-field DIFF rows now match.
- checker: `scripts/test/family/check_karda_corpus_records.py` (original-sha, wire cite OrderValidator.hs:72-76, cites, counts) via the unit verifier.

## cardalog

- command: `cardalog check <artifact>`; `cardalog compile <artifact> [-O 1]` (battery CU-127, default and -O1)
- exit: 0
- mechanical state: compiled at default and -O1; 70-row wire battery PASS with the approved pluc (27 accept/accept, 43 reject/reject, 0 disclosed)

## R1 C2 provenance

- 2026-10-07 (residual-closure R1 lane C2): re-leveled the SCRIPT-CONTEXT LINKAGE record from the mixed integer level family 01/02/03/04(+05/06) to the canonical identity family 01/05/10/15/20/25 — CBL-33 one-consistent-family law (the mixed spelling refused with PARSE-041: a 05/06 child desugars back onto the 02/03 levels and would re-nest the tree); tree shape, names, usages, tags, PICs all unchanged; depth-5/6 entries re-indented (cols 17/19) so every level number lexes before column 20; route after: `dune exec cabol -- parse <artifact>` exit 0.

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("WS-OWN-HASH is the CBL-30(3) disclosed deployment placeholder (VALUE S...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4PI provenance

- 2026-10-13 (lane R4PI, branch family/r4pi-res01, residual-closure R4 positional-io census class): cabol LIMITATIONS bullet sharpened in place (1): 'Leg 2 (OrderValidator.hs:145-146)' — the stale 'no runtime input index on this surface' claim updated to name the landed runtime-index carrier (CALL "value-of-nth-input-asset", CBL-31/32); the accepted artifact's fail-open sum restatement stands as history (byte-frozen, goal §0.7). Artifact bytes untouched.

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.
