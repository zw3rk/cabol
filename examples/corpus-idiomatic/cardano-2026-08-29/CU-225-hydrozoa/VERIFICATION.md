# Verification — CU-225-hydrozoa

- date: 2026-09-28
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol _build/default/src/cabol.exe --unit CU-225-hydrozoa` (compile default and -O1, pinned pluc per row, rc 0 = ACCEPT / rc 6 = REJECT)
- exit: 0, failures: 0
- rows: 3 per level (0 ACCEPT, 3 REJECT), expect_cabol == expect_original on every row
- uplc sha256 default: 03b93e90bcbe7a009ee8fd5ebe5c2d1c376c66a9735044b9a9bfc7f990728baa
- uplc sha256 -O1: 2a7be9f4fd52169deb602a8dfd92c2e5089d210ec52f060d79fe565cb77baf87
- artifact byte-identical (RECORDED GAP as recorded; no .cabol change this wave)

## pascard

- command: `pascard parse <artifact>`, `pascard check <artifact>`, `pascard compile <artifact>` and `pascard compile -O 1 <artifact>` (executed via _build/default/src/pascard/pascard_main.exe, lane w4c)
- exit: 0 (parse), 0 (check), 0 (compile default), 0 (compile -O1)
- mechanical state: parsed-clean, artifacts shipped at both levels
- diagnostic: name: HydrozoaDisputeResolution
- lane w4c (2026-12-11): FAITHFUL. Value battery r37-batteries/CU.json: 51 rows (9 accepts, 42 rejects) match the pinned source verdicts at default and -O1 through the pinned pluc (rows acc-vote-awaiting-signed, acc-vote-ratchet-from-voted, acc-vote-ratchet-from-abstain, acc-vote-coil-stops-at-quorum, acc-tally-continuing, acc-tally-removed, acc-tally-other-input-first, acc-resolve-treasury-spent, acc-abstain-peer-signed, rej-vote-unsigned-awaiting, rej-vote-ratchet-not-monotonic, rej-vote-abstain-zero-minor, rej-vote-cospent-box, rej-vote-no-treasury-ref, rej-vote-treasury-two-tokens, rej-vote-headid-mismatch, rej-vote-treasury-resolved, rej-vote-treasury-headmp-mismatch, rej-vote-regime-dispute-mismatch, rej-vote-validity-above-deadline, rej-vote-validity-posinf, rej-vote-head-length-mismatch, rej-vote-bad-head-sig, rej-vote-coil-quorum-short, rej-vote-coil-invalid-sig, rej-vote-major-mismatch, rej-vote-output-missing, rej-vote-output-duplicated, rej-vote-output-wrong-address, rej-vote-output-refscript, rej-vote-output-status-awaiting, rej-vote-output-minor-mismatch, rej-vote-output-commitment-mismatch, rej-vote-output-key-mismatch, rej-tally-key-link-mismatch, rej-tally-token-mismatch, rej-tally-third-input, rej-tally-validity-before-deadline, rej-tally-validity-neginf, rej-tally-output-ada-short, rej-tally-output-wrong-maxvote, rej-tally-output-link-wrong, rej-tally-no-other-input, rej-tally-output-refscript, rej-resolve-treasury-not-spent, rej-resolve-headmp-mismatch, rej-resolve-treasury-resolved, rej-abstain-not-awaiting, rej-abstain-unsigned, rej-abstain-output-status-voted, rej-abstain-cospent-box); runner reports RESULT: CLAIM-VERIFIED FAITHFUL.
- superseded: the retired locked-surface refusal record is history; the live claim rests on r37-batteries/CU.json above.

## adabasic

- command: `_build/install/default/bin/adabasic compile <artifact>` (default and -O1)
- exit: 1
- mechanical state: refused (RECORDED-GAP, no artifact)
- diagnostic: CU-225-hydrozoa.abas:20:11: error: [ABAS-E2103]

## karda

- command: `karda check <artifact>` and `karda compile <artifact>` (default and `-O 1`), executed via `_build/install/default/bin/karda` (lane 90 r38, verified this session)
- exit: 1 (check), 1 (compile default), 1 (compile -O1)
- mechanical state: refused-located-gap
- diagnostic: KARD-E2905 line 223, column 5-line 223, column 40: unknown function `AbstainPeerSignedAndOutputPreserved`: calls apply a lambda defined in this artifact (KRD-06: no fallback to a global name)

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: dispute_resolution_spend/1 | clauses: 14

## R1 C1 provenance

- The two negated comparisons `IF WS-SEC-MINOR NOT GREATER THAN ...` gain the missing IS word: `IF WS-SEC-MINOR IS NOT GREATER THAN ...` (the IS-word forms, CBL-13/CBL-33) — ratchet-guard semantics unchanged; `dune exec cabol -- parse` exits 0 (R1 C1, 2026-10-07).

## R4-P2 R4P2C provenance

- 2026-10-13 (lane R4P2C, residual-closure R4-P2): cabol LIMITATIONS bullet sharpened ("Deployment placeholders (CBL-30(3)): WS-OWN-HASH, WS-HEAD-POLICY, WS-T...") — appended the R4-P2 terminal note naming the new parameter form (CBL-41 SCRIPT-PARAMETERS SECTION + compile-time sidecar) and/or the named residual (own-identity FAM-2 / placeholder-in-literal shape); artifact bytes untouched (accepted row, goal §0.7); LIMITATIONS.md is the only file changed in this unit.

## R4BS fix round 2 provenance

- 2026-10-13 (lane R4BS fix round 2, branch family/r4bs-res01): LIMITATIONS bullet(s) corrected or sharpened — blocker statements added by R4BS rounds 1-2 were re-probed against the built compilers; sentences naming a minting host, a dyadic-or blocker or a missing certifying combinator were wrong and are corrected, and the byte-prefix/length/take fragments of CU-014/CU-024/CU-225 karda are named as landed (KRD-34 proposal). Artifact bytes untouched (goal §0.7); LIMITATIONS.md and VERIFICATION.md are the only files changed in this unit.

## R4 R4RI provenance

Docs-only record (lane R4RI, 2026-10-13): LIMITATIONS.md gained the
`## R4RI reference-input census record` section (the unit's class
bullets + the per-language ship-or-record terminal). No artifact
bytes touched — accepted rows stay byte-frozen; recorded rows stay
refused (the shipped census forms do not re-express frozen
artifacts this wave).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the cabol, pascard, adabasic, karda, cardalog blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## R4 register numbering provenance

- 2026-10-13: draft register ids of the R4 census wave replaced by the final ids (lane of each line decided by git blame): KRD-30 → KRD-34, CBL-42 → CBL-44, KRD-30 → KRD-31.
