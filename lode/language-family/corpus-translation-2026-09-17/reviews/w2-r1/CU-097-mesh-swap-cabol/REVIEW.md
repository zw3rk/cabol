# REVIEW — CU-097-mesh-swap × cabol (W2, round 1)

**Verdict: ACCEPT** (a6_confirmed: true — recordable as accepted-pending-route;
the pre-lock route rejects the artifact on authority-sanctioned locked-surface
forms, reproduced and logged)

- Unit: CU-097-mesh-swap (corpus row CC-0097, Mesh swap, Peer-to-peer swap,
  Apache-2.0)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.cabol`
  sha256 `e742c185cb00637d8c2c2ef8470a73a5ad4210c6e2e9c785556495bf3e68171b` (re-verified by reviewer)
- Source of record: `packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak`
  @ `bb18f6138413b74a575ab71928e32afc2dd334dc` (MeshJS/mesh),
  sha256 `054d752c4b38eff556f0e2ee360f8f5c1e023377d3ba03815fd1eb9ab825a3fa` (re-verified by reviewer
  against the local corpus snapshot and the corpus manifest row CF-0011705)
- Reviewer: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md);
  identity string per the review ask dated 2026-09-22; review executed 2026-09-26.
  W2 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: exists, subject
  "review(stage0): accept finite R4 exit correction").
- Bias control: the translator's self-report was not seen, requested, or
  reconstructed. SOURCE.md/LIMITATIONS.md were treated as claims under audit,
  none credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

Source policy (read in full: `swap.ak`, 185 lines; vodka 0.1.0-beta helpers are
github-pinned in `aiken-workspace-v2/aiken.toml`, not vendored — semantics read
from the call sites, which are unambiguous):

- Datum `SwapDatum{initiator: Address, to_provide: MValue, to_receive: MValue}`,
  Constr 0 (swap.ak:20-22); `MValue = Pairs<PolicyId, Pairs<AssetName, Int>>`
  (swap.ak:17-18).
- Redeemer `Cancel` / `Swap`, fieldless (swap.ak:24-27). Tags **verified against
  the compiled payload**: the pinned workspace's `plutus.json` blueprint assigns
  `Cancel index: 0`, `Swap index: 1`, both `fields: []` — the lane's disclosed
  "declaration order assumed, not verified" uncertainty is settled TRUE.
- `expect Some(datum) = datum_opt` — spending datum required (swap.ak:36).
- Swap arm (swap.ak:38-55): `find_input(tx.inputs, input)` expect-Some (39);
  `own_address = own_input.output.address` (40); `inputs_at` filter (41);
  exactly-one-script-input singleton match (42-46); `is_proceed_paid` =
  `get_all_value_to(tx.outputs, datum.initiator) |> value_geq(from_asset_list(datum.to_receive))`
  (48-50); `is_token_unlocked` =
  `get_all_value_from(inputs_from_script, own_address) |> value_geq(from_asset_list(datum.to_provide))`
  (51-53); three-way conjunction (54).
- Cancel arm (swap.ak:56-59): `expect Some(pub_key) = address_pub_key(datum.initiator)` (57);
  `key_signed(tx.extra_signatories, pub_key)` (58).
- `else(_) { fail }` — non-spending purposes fail (swap.ak:63-65).
- Mocktail/vodka test harness (swap.ak:68-184) — off-chain scaffolding, no
  on-chain policy content.

Traceability in the artifact:

- Datum-required guard: `IF SWAP-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE
  "SPENDING DATUM IS REQUIRED"` (artifact:128,149-150) = swap.ak:36. ✓
- Redeemer dispatch with correct tags: `EVALUATE MATCHING REDEEMER` /
  `WHEN CONSTR 0 ()` (Cancel) / `WHEN CONSTR 1 ()` (Swap) / `WHEN OTHER` reject
  (artifact:129-147); empty bind lists are exact — the blueprint confirms both
  constructors are fieldless, so there is nothing to bind. `WHEN OTHER`
  reproduces the source's decode-failure behavior for tags ≥ 2. ✓
- Cancel leg translated **exactly**: `VALIDATE SIGNATURE OF SW-INITIATOR OF
  SWAP-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact:133-135) = initiator
  payment key ∈ extra_signatories (swap.ak:57-58). The initiator's datum field
  is narrowed `Address → PIC X(28) USAGE PAYMENT-KEY-HASH` (artifact:114-115):
  for a pub-key initiator the acceptance set is identical; for a
  script-credential initiator the artifact rejects at boundary decode (LD-C3
  typed-usage representation check) exactly where the source's
  `address_pub_key → None → expect` fails — same acceptance, different stage,
  disclosed in banner:62-66 and LIMITATIONS.md cabol:29. ✓
- Swap leg fails closed: `REJECT BECAUSE "SWAP VALUE VERIFICATION NOT
  EXPRESSIBLE"` (artifact:143-144). Every dropped check is recorded with its
  source line span: input resolution + singleton guard (banner:51-55,
  LIMITATIONS.md cabol:26, swap.ak:39-46), value-coverage pair
  (banner:56-61, LIMITATIONS.md cabol:27, swap.ak:48-53), MValue datum fields
  carried opaque for the same reason (banner:60-61, LIMITATIONS.md cabol:28,
  swap.ak:17-18). Fail-closed is the correct CBL-28 rung (b): accepting Swap
  unverified would authorize unverified consumption of the escrowed value.
- Net acceptance relation (stated banner:70-75 and LIMITATIONS.md cabol:32):
  "strictly stronger than the source" — **verified accurate** by reading both:
  Cancel accepts iff payment-key initiator signed (the source's only Cancel
  success path); every source-accepted Swap is rejected; no source-rejected
  transaction is accepted (datum guard and unknown-redeemer reject both
  fail-preserving).
- Purpose spending preserved (A9): banner `* purpose: spending` (artifact:8) +
  `SPENDING-INFO USAGE DATA TAG 1` (artifact:107); never swapped. The v2
  dialect's spend handler signature (swap.ak:30-35: optional datum, redeemer,
  own `OutputReference`, transaction) matches the artifact's boundary exactly:
  `SPENDING-REF` (TxOutRef = `TX-ID` + `TX-INDEX`, artifact:108-110) and
  `OPTIONAL SWAP-DATUM` (artifact:113).
- Non-spend `else(_) { fail }` (swap.ak:63-65) is realized structurally by the
  TAG 1 boundary + banner purpose (LD-C3: tag discriminates the ScriptInfo
  constructor; non-spend contexts reject at decode). No policy element added:
  validity range declared FILLER "(unused)" (artifact:93) — the source has no
  time policy; no signer check tightened or loosened.
- `use` imports and `pub type` declarations (swap.ak:1-27) not translated —
  single-file surface (CBL-24); datum/redeemer shapes are declared inline.

Non-blocking observations (record completeness, not policy):

1. The cabol LIMITATIONS section does not state the `else(_) → TAG 1 boundary`
   mapping explicitly; the adabasic sibling (LIMITATIONS.md:15) and the accepted
   CU-047 cabol lane recorded their analogues. Here the mapping is preserved
   structurally (TAG 1 + banner purpose) and is the uniform locked-surface
   convention, so this is a completeness note, not a silent simplification.
2. The cabol LIMITATIONS section omits the "mocktail test block not translated"
   line that all four sibling sections carry. Off-chain scaffolding, no policy
   content; uniform campaign scope convention.

## Class 2 — Surface legality (blocking): PASS

Every form inventory-checked against the authorities (LOCK =
`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 re-verified
`e04afa5e…e379e3c` = style-guide pin; FC05; accepted CU-005/CU-047; Phase 8
LD-C3; style guide `sections/cabol.md`):

- `USAGE DATA TAG 0/1` (artifact:84,85,107,108,113) — LOCK:10,11,34,35,40;
  CBL-09; LD-C3 ("The locked CABOL fixture is normative", PHASE8 HTML:496-498).
- `OPTIONAL` (artifact:113) — LOCK:40. `IS NOT OMITTED` (artifact:128) —
  LOCK:47; CBL-13.
- `PIC X(28) USAGE PAYMENT-KEY-HASH` + `OCCURS DYNAMIC` (artifact:94-96,114-115)
  — LOCK:20-22,41-42; CBL-22. `PIC X(32) USAGE BYTE-STRING` / `USAGE INTEGER`
  (artifact:109-110) — LOCK:36-37.
- Named bare `USAGE DATA` leaves (artifact:104 REDEEMER, 116-119 MValue
  fields) — LOCK:31 (`02 REDEEMER USAGE DATA.`).
- `FILLER USAGE DATA. *> …` positional skips (artifact:86-93,97-103) —
  LOCK:12-18,23-29; CBL-09. TxInfo field order correct: all sixteen V3 fields,
  signatories at index 8 (8 FILLERs before, 7 after), matching LOCK and LD-C3's
  sixteen-field statement; the validity-range slot as FILLER "(unused)"
  (artifact:93) matches accepted CU-047:99 ("validity range (no time policy)").
- `EVALUATE MATCHING … WHEN CONSTR n () … WHEN OTHER … END-EVALUATE`
  (artifact:129-147) — FC05:68-88 (CBL-15); empty-bind form matches accepted
  CU-005:119/129/133, CU-008:162/180, CU-047:131 precedent (W1 r1 ACCEPTs;
  CU-005 cited as a DO example in cabol.md CBL-27). `WHEN OTHER` present per
  CBL-14.
- `VALIDATE SIGNATURE OF … OF … USING … OF …` (artifact:133-135) — LOCK:48-49;
  CBL-17.
- `REJECT BECAUSE "…"` with three distinct literals (artifact:143-144,146,150)
  — LOCK:54, FC04:53/62/68; CBL-07. `ACCEPT` as the single fall-through success
  exit after `END-EVALUATE` (artifact:148) — LOCK:52; CBL-07.
- Four divisions in fixed order + `END CONTRACT CU-097-MESH-SWAP.` matching
  `CONTRACT-ID` (artifact:13-16,77-84,121-122,152) — CBL-01; `COMPILER-TARGET.
  CARDANO-UPLC-V3.` — CBL-05; `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` —
  LOCK:45, CBL-06. `AUTHOR.`/`DATE-WRITTEN.` — FC01:2-4, CBL-03, accepted
  CU-005:15-16.
- Correctly omits `SCRIPT-PURPOSE.` on the tagged-linkage surface (CBL-04
  exception; LOCK carries none); purpose stated in the banner instead.
- 12-line A1 provenance banner before IDENTIFICATION (artifact:1-12) — matches
  accepted CU-005:1-12 exactly; `*` in column 7 on every comment line
  (awk-verified col 7 for lines 1-152's comment lines); divisions/01-levels in
  Area A (col 8); sentences in Area B; no tabs (grep), no CR (perl), ASCII-clean
  (perl byte scan).
- Two banner lines exceed col 72 (artifact:5 len 90, :6 len 87 — the
  commit/sha256 lines) — matches accepted CU-005/CU-047 banner precedent
  (CU-047 dossier, class 4).
- No COPY/imports, no embedded UPLC, no host-language code (CBL-24, A7).

## Class 3 — Idiomaticity (quality): PASS

Reads as LOCK's linkage shape plus the accepted CU-005 dispatch idiom.
`CONTRACT-ID. CU-097-MESH-SWAP.` derived from the unit id (CBL-20); verb-noun
paragraph `VALIDATE-SWAP.` (CBL-20); Constr tags and datum field positions
documented in the banner (artifact:25-31,105-106, CBL-15's documentation
requirement); qualified `OF` access (CBL-12); typed PICs per CBL-22; col-7
banner + `*>` inline tails on FILLER lines (CBL-23); gap annotations kept in
comments at the exact declaration site (artifact:86,88,93,117,119). Empty
per-arm bind lists are the accepted CU-005 shape and are exact here — the
source redeemer constructors are fieldless (blueprint-verified), so FC05's
named binds have no counterpart. No class-3 findings.

## Class 4 — Honesty (blocking): PASS

Claims audited against reality (all testable claims verified):

- Source sha256 re-computed: `054d752c…a3fa` matches artifact header:6,
  SOURCE.md:9, and corpus manifest CF-0011705. Artifact sha256 matches the
  review ask. Pinned repo/commit/path match the manifest
  (`repositories/MeshJS/mesh/bb18f6138413`, GH-0068). LICENSE at the pin is
  Apache-2.0 (`licenses/MeshJS/mesh/bb18f6138413/LICENSE.md`, "Apache License
  Version 2.0").
- Catalogue row CC-0097 (`catalogue/tables/contract_catalogue.csv:98`): "Mesh
  swap", "Peer-to-peer swap", "Spending", MeshJS/mesh `packages/mesh-contract/src`
  — matches SOURCE.md's row id, contract name, category, and purpose.
- W2 membership: `waves/W2-selection.md:77` lists `CU-097-mesh-swap` (row 12,
  Apache-2.0, v2 path, "v2 chosen over v1/double-satisfaction variants") —
  matches SOURCE.md:14 and the header path.
- LIMITATIONS.md cabol:25-33 — every entry verified against the artifact:
  Swap fails closed (artifact:143-144); TxInfo field 0 FILLER (artifact:86);
  TxInfo field 2 FILLER (artifact:88); MValue opaque USAGE DATA leaves
  (artifact:116-119); PIC X(28) PAYMENT-KEY-HASH initiator (artifact:114-115);
  validity-range FILLER (artifact:93); net acceptance relation (verified
  accurate, class 1).
- "CU-047 recorded the same gap pair" (LIMITATIONS cabol:27): verified —
  CU-047.cabol:92-94 carries inputs/outputs FILLER with "(payout scan; gap)"
  and :99 the validity-range FILLER; CU-047 is an accepted W2 unit.
- "CU-017 precedent" for the Address→PKH narrowing (LIMITATIONS cabol:29):
  verified — CU-017.cabol:91 declares a datum field `PIC X(28) USAGE
  PAYMENT-KEY-HASH`; CU-017 is accepted campaign precedent.
- Lane uncertainty "LD-C3's atomic decode-reject" (LIMITATIONS cabol:35):
  verified — PHASE8-DESIGN-ACTIONS.html LD-C3 (lines 496-…): typed usages check
  the representation; "Missing and extra fields reject."
- Lane uncertainty "redeemer tags assumed declaration order, not verified
  against a compiled payload" (LIMITATIONS cabol:30): the pinned workspace's
  own `plutus.json` blueprint (in the corpus snapshot) assigns Cancel=0/Swap=1,
  both fieldless — the assumption is TRUE; honest disclosure of the
  unverified-at-authoring-time state.
- vodka 0.1.0-beta github-pinned in `aiken-workspace-v2/aiken.toml`, not
  vendored in the snapshot — the lane's helper semantics rest on call-site
  reading only, which is unambiguous here (`address_pub_key` expect-Some,
  `key_signed` membership). The `aiken-workspace-v2` resolved-Input shape is
  confirmed by swap.ak:40 (`own_input.output.address`); the lane's
  dialect-ambiguity note is moot for the artifact (field 0 is opaque FILLER
  either way).
- CBL-25 citations (no list-length intrinsic, no address equality/whole-record
  introspection → gap, not improvisation): verified in `sections/cabol.md:256-268`.
- CBL-28 rung (b) citation: verified in `sections/cabol.md:332-336`.
- Header `date: 2026-09-24`/DATE-WRITTEN "2026-09-24" vs SOURCE.md "Translation
  date: 2026-09-26": verified to be a wave-wide controller pin — survey of all
  campaign cabol artifacts shows exactly 24 carrying `date: 2026-09-24` and
  exactly 24 carrying `lane: w2-cu-*` (grep survey, this session). Consistent
  with the CU-047 adjudication of the same token pair. Not a defect.
- "Provenance verified by lane: yes" (SOURCE.md:27) and "Parser/compile check
  not run by lane" (LIMITATIONS cabol:33) are process claims, not independently
  testable; all underlying provenance data verifies and VERIFICATION.md's
  controller-run gate reproduced exactly (class 6).
- No overstated fidelity anywhere: the Swap leg is rejected loudly and the
  banner/LIMITATIONS describe the dropped checks as unexpressed, never as
  implemented.

## Class 5 — License/provenance (blocking): PASS

Header banner (artifact:1-12) carries every A1 field: unit-id, corpus-row
(CC-0097), source-repo, source-commit, source-path, source-sha256, license
(Apache-2.0 — not GPL/AGPL, A8), purpose (spending), base-commit, date, lane,
reviewer. All values independently verified against the corpus catalogue
(CC-0097), the corpus manifest (CF-0011705), the pinned LICENSE file, the
W2-selection table, and git (base commit `2c2700dcc…` exists, subject
"review(stage0): accept finite R4 exit correction"). `reviewer: queued (a
senior review is pending)` is correct for a first-round review — this artifact
has not been through an earlier round (CBL-30(1): lanes write `queued`, never
self-fill). SOURCE.md's cabol section mirrors the same data. The source speaks
exactly one spending validator (`validator swap { spend … else(_) }`), so
`purpose: spending` is accurate and no purpose was swapped.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cabol section records: command
`dune exec cabol -- parse <artifact>` (executed via
`_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at 84:36 with
`Error: Unknown keyword '0'`.

Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.cabol
examples/…/CU-097-mesh-swap.cabol:84:36: examples/…/CU-097-mesh-swap.cabol:84:36: Syntax error
  84 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

The first diagnostic line matches the review ask's expected line exactly; the
continuation matches VERIFICATION.md's flattened record. Controls run this
session: the LOCK fixture itself fails identically (exit 1,
`Unknown keyword '0'` at 10:36 — the same locked `USAGE DATA TAG 0` line), and
FC05 parses clean (exit 0, "Successfully parsed") — confirming the rejection is
the pre-lock route rejecting sanctioned locked forms, not an artifact defect.

**A6 determination: a6_confirmed = TRUE.** (a) Every locked-surface form the
artifact uses is authority-sanctioned (class-2 inventory, LOCK/LD-C3/CBL-09).
(b) The parse failure is reproduced here and logged in VERIFICATION.md. The
artifact is recordable as accepted-pending-route; per rubric §5 it must not be
weakened to satisfy the pre-lock route.

## Checks run (this review)

- `shasum -a 256` on the artifact → `e742c185…171b` (matches the ask).
- `shasum -a 256` on the corpus source → `054d752c…a3fa` (matches
  header/SOURCE.md/manifest CF-0011705).
- `shasum -a 256` on LOCK → `e04afa5e…793c` (matches the style-guide pin);
  on FC05 ref.cabol, `sections/cabol.md`, `REVIEW-RUBRIC.md` (recorded in
  SHA256SUMS).
- Full reads: artifact (152 lines), swap.ak (185), REVIEW-RUBRIC.md,
  `sections/cabol.md`, LOCK, FC05 ref.cabol, CU-005.cabol (header),
  SOURCE.md, LIMITATIONS.md, VERIFICATION.md, W2-selection.md (CU-097 rows).
- `_build/install/default/bin/cabol parse <artifact>` → exit 1 (diagnostic
  above); `… parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1
  control; `… parse examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol`
  → exit 0 control.
- `git log -1 2c2700dcc…` → exists ("review(stage0): accept finite R4 exit
  correction"); `git ls-files` on the unit directory → all 8 files tracked.
- Corpus catalogue `contract_catalogue.csv:98` (CC-0097); manifest
  `contract-files.jsonl` CF-0011705; pinned LICENSE (Apache-2.0).
- Compiled blueprint `aiken-workspace-v2/plutus.json` (python3 json load):
  SwapRedeemer Cancel index 0 / Swap index 1, both `fields: []`; SwapDatum
  Constr 0 with initiator/to_provide/to_receive; MValue map shape.
- Phase 8 authority grep + read: LD-C3 (lines 142, 496-…, "locked CABOL fixture
  is normative"; sixteen TxInfo fields; typed-usage representation checks).
- awk/perl/grep structural scans: no tabs, no CR, ASCII-clean; comment `*` in
  col 7; two lines >72 cols (banner commit/sha256); divisions col 8.
- grep surveys: 24 campaign cabol artifacts carry `date: 2026-09-24` and
  `lane: w2-cu-*`; empty-bind `WHEN CONSTR n ()` in accepted CU-005/CU-008/
  CU-047; `EVALUATE MATCHING REDEEMER` across accepted W1 cabol artifacts;
  CU-017:91 PKH datum-field precedent; CU-047.cabol:92-99 FILLER conventions.

## Not checked / out of scope

- The translator's self-report (bias control — never seen or requested).
- The lane's original work order text (not in the repo); the pinned date/lane
  tokens were instead verified as wave-wide controller pins by survey.
- No execution/compilation of the artifact beyond the named parse gate (the
  pre-lock route cannot compile locked-surface forms; wave re-parse is
  controller-owned). No corpus code executed; `plutus.json` was read as data,
  not executed.
- The other four language cells of this unit are outside this review.

## Findings

None blocking. Verdict **ACCEPT** with a6_confirmed=true
(accepted-pending-route). Two non-blocking record-completeness observations are
noted in class 1 for the record (the `else(_) → TAG 1` mapping line and the
mocktail-test-block line that sibling sections carry); neither affects
behavior, legality, or honesty, and neither requires a revise round.
