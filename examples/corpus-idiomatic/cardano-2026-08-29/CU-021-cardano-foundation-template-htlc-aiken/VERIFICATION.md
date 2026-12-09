# Verification — CU-021-cardano-foundation-template-htlc-aiken

- date: 2026-09-23 (regenerated after W1 revise round 1)
- surface-baseline pin: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- mechanical parse state law: nonzero exit on locked-surface forms is recorded evidence (A5/A6);
  accepted-pending-route is conferred only by senior review; parsed-clean artifacts are recorded
  parsed-clean and their A3 sanction is the reviewer's call

## adabasic

- command: `_build/install/default/bin/adabasic check <artifact>` and `adabasic compile [-O1] <artifact> --params <sidecar>` (battery CU-021, default and -O1)
- exit: 0
- mechanical state: compiled clean at default and -O1; 27-row wire battery PASS with the approved pluc (13 accept/accept, 14 reject/reject, 0 disclosed)

## cabol

- command: `python3 scripts/run_cabol_corpus_batteries.py --cabol <exe> --unit CU-021-cardano-foundation-template-htlc-aiken --levels default,O1` (compiles with `--params` from the unit sidecar; approved pluc)
- exit: 0
- mechanical state: 28-row wire battery PASS (13 accept/accept, 15 reject/reject, 0 disclosed) at default and -O1 with dflt/O1 agreement
- diagnostic: contract CU-021-HTLC compiles clean at default and -O1 with the params sidecar applied

## cardalog

- command: `dune exec cardalog -- check <artifact>` (executed via _build/install/default/bin/cardalog)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: cardalog.locked.manifest.v1 | route: locked-surface | entry: htlc_redeem/1 | clauses: 4

## karda

- Wave 3d-2 (open-world re-expression): `PlutusV3.spending[Htlc; htlc]` with the sha256 preimage check against a 32-byte instance literal (htlc.ak:29) and the strict fence plus owner membership fold (htlc.ak:33-36), dispatched on the Htlc variant tag. The datum-unread spending form states no datum codec, exactly like the source which ignores its Option<Data> datum (htlc.ak:19).
- Net acceptance relation: the decision is the source's own, arm by arm. 26-row original-shaped battery, 12 original accepts, 14 original rejects, 26 MATCH + 0 disclosed DIFFs, 0 wrong-accepts at default and -O1. Claim: FAITHFUL.
- `karda compile` exit 0 at default and -O1; `karda check` exit 0.
- command: `karda check <artifact>` (built exe _build/install/default/bin/karda)
- exit: 0
- Wave 3d-2 battery: 26-row, 12 original accepts, 14 original rejects, 26 MATCH + 0 disclosed DIFFs, default and -O1 agree under the pinned pluc (r36-batteries/CU-021-cardano-foundation-template-htlc-aiken.log).

## pascard

- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean (re-baselined 2026-11-14 for the locked-surface rewrite — see r2 capability-7 provenance below)
- diagnostic: name: CardanoFoundationTemplateHtlc | params: [ctx, expiration, owner] | body: [case]
- compile: `dune exec pascard -- compile <artifact>` exit 0 (default and -O1); pinned-pluc twin battery (test_ep_int_datum, enrolled rewrite vs verbatim original on Guess/Withdraw redeemers across the closed/open battery, default and -O1) all agree
- (retired form, superseded r31) lane l88 r27 (PARTIAL, ADDENDUM 13(3)): r27 battery CU-021.json verifies the Withdraw subset on the fetched pinned original (htlc.ak:25-37): 6/6 rows match at default and -O1 (1 accept + 5 rejects; strict after-expiry fence incl. boundary tick, owner gate, dead-Guess and purpose rejections). Disclosed differences, outside the battery: Guess arm dead as instantiated (placeholder secret), datum carrier required though the source ignores it (header + LIMITATIONS.md).
- lane l88 r31 (PARTIAL, ADDENDUM 16, review r30 B1): r31 battery r31-batteries/CU-021.json verifies 14/14 rows at default and -O1 (4 accepts + 10 rejects), every row built in the original's wire shape (datum Constr 0 [] or no datum — the datum stays unread, like the source) with instance expiration 1000 and owner from the deployment sidecar (r31-batteries/CU-021.params.json). Disclosure: Withdraw leg exact; Guess leg dead as instantiated (32-byte secret has no live form; row reject-guess-correct-disclosed). See unit header + LIMITATIONS.md pascard section (lane l88 r31).
- lane l88 r32 (FAITHFUL, ADDENDUM 16, review r31 B2(c)): Guess leg live — answer binds from the redeemer payload, digest literal is the instance secret (corrected to the true sha256("open-sesame") 64-hex; the review probe's literal was 63 chars); r32 battery r32-batteries/CU-021.json verifies 8/8 original-shaped rows at default and -O1 with the pinned pluc (3 accepts + 5 rejects: correct guess with/without datum, owner withdraw after expiry; wrong guess, payload-less guess, at-expiry/unsigned withdraws, mint). `pascard parse` and `pascard check` exit 0 (params [ctx, expiration, owner]). No dropped or narrowed leg; the r31 dead-Guess history stays recorded above (superseded).

## R4-P2 R4P2K provenance

- 2026-10-13 (lane R4P2K, branch family/r4p2k-res01): LIMITATIONS.md karda section only — 1 parameterization census bullet(s) sharpened in place (KRD-29 channel named; residual reason per bullet: identity values unsanctioned in source AND sidecar / non-integer Data awaiting a parameter-consuming form / integer class now served). Accepted-row protection (goal SS0.7): artifact bytes, coverage state, and all other sections untouched; route was not relied on (no artifact change).

## RC N-1 provenance

- 2026-10-13 (lane RC, residual-closure RC N-1): re-baselined the mechanical command/exit/mechanical state/diagnostic bullets of the adabasic, cabol, cardalog, karda blocks from the route result (scripts/test/family/verification_rebaseline.py; ledger parse_state/parse_exit agree); artifact bytes and all other sections untouched.

## RC H-3 provenance

- 2026-10-13 (lane RC, residual-closure RC H-3): artifact header convention rewrite (CU-021-cardano-foundation-template-htlc-aiken.abas: lane `w1-cu-0021-adabasic` -> `w1-cu-021-adabasic`; CU-021-cardano-foundation-template-htlc-aiken.cabol: lane `w1-cu-0021-cabol` -> `w1-cu-021-cabol`; CU-021-cardano-foundation-template-htlc-aiken.clog: lane `w1-cu-0021-cardalog` -> `w1-cu-021-cardalog`; CU-021-cardano-foundation-template-htlc-aiken.karda: lane `w1-cu-0021-karda` -> `w1-cu-021-karda`; CU-021-cardano-foundation-template-htlc-aiken.pascard: lane `w1-cu-0021-pascard` -> `w1-cu-021-pascard`); coverage.jsonl artifact_sha256 updated for the touched artifacts; route result (exit, diagnostic) checked unchanged; only the named header lines changed (scripts/test/family/convention_normalize.py).

## r2 capability-7 provenance

- (retired form, superseded r32) 2026-11-14 (lane r2-88, branch family/pascard-fam1-20261113): artifact rewritten to the locked surface (redeemer case dispatch, placeholder-const Sha256, strict StartsAfter over the Integer expiration, SignedBy) with the same verdicts as the canonical original (Guess arm dead fail-closed as instantiated on both; Withdraw arm follows the strict bound over the Integer expiration and the owner signature on both; unmatched/non-Constr redeemers reject on both). LIMITATIONS.md pascard section extended with the r2 provenance note; the remaining gaps (placeholder instantiation, parameter relocation, GUESS payload binding) persist. Mechanical bullets above re-baselined from the route result.
- 2026-11-14 (lane r2-88, branch family/pascard-fam1-20261113): artifact rewritten to the locked surface (redeemer case dispatch, placeholder-const Sha256, strict StartsAfter over the Integer expiration, SignedBy) with the same verdicts as the canonical original (Guess arm dead fail-closed as instantiated on both; Withdraw arm follows the strict bound over the Integer expiration and the owner signature on both; unmatched/non-Constr redeemers reject on both). LIMITATIONS.md pascard section extended with the r2 provenance note; the remaining gaps (placeholder instantiation, parameter relocation, GUESS payload binding) persist. Mechanical bullets above re-baselined from the route result.

## lane 90 r37 provenance

- lane 90 r37 (review r36 B4): r37 battery carries the ORIGINAL's verdict in `expect`: 14 rows, 8 original accepts, 6 original rejects, all MATCH except disclosed DIFFs (GUESS/WITHDRAW exact; 4 disclosed DIFFs (no-datum x2, Int datum, tag-1 datum, source ignores datum, fail-closed)), 0 wrong-accepts at both levels.

## lane 90 r36 provenance

- 2026-11-24 (lane 90 r36, batch W-A): artifact rewritten from the withdraw-only
  spendingValidator form to the anyValidator + on[redeemer] dispatch form (GUESS Constr 0
  [answer] with sha256 preimage check; WITHDRAW Constr 1 [] with strict fence + owner signature;
  other arm rejects; secret pinned as instance constant; expiration/owner relocate to HtlcDatum).
  Gates run by this lane: `karda compile` exit 0 at default and -O1; 12-row original-shaped
  battery via pluc (reviewer args, default and -O1): 10 MATCH, 0 wrong-accepts, 2
  datum-absence source-accepts rejected (disclosed PARTIAL deviation). LIMITATIONS.md karda
  section updated (GUESS/withdraw-dispatch/secret-pin/net-relation bullets); header banner
  rewritten.
