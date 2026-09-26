# REVIEW — CU-047-jpg-store-contracts-v3 × cabol (W2, round 1)

**Verdict: ACCEPT** (a6_confirmed: true — recordable as accepted-pending-route;
the pre-lock route rejects the artifact on authority-sanctioned locked-surface
forms, reproduced and logged)

- Unit: CU-047-jpg-store-contracts-v3 (corpus row CC-0047, JPG Store contracts v3,
  Marketplace / NFT, Apache-2.0)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.cabol`
  sha256 `7ebb5ceb92dc726f83a0e0a64bd1cae63896f5901f9d66aa91bfd7b0e427cdb8` (re-verified by reviewer)
- Source of record: `validators/ask.ak` @ `de7365cb3f06421002cb692b1f86631c9e6c1a9e`,
  sha256 `e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3` (re-verified by reviewer
  against the local corpus snapshot and the corpus manifest row CF-0011080)
- Reviewer: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md);
  identity string per the review ask dated 2026-09-22; review executed 2026-09-26.
  W2 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified: exists, subject
  "review(stage0): accept finite R4 exit correction", ancestor of HEAD).
- Bias control: the translator's self-report was not seen, requested, or
  reconstructed. SOURCE.md/LIMITATIONS.md were treated as claims under audit,
  none credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

Source policy (read in full: `validators/ask.ak` 97 lines; helpers
`lib/jpg/utils.ak`, `lib/jpg/constants.ak`, `lib/jpg/types.ak`):

- Datum `Constr 0 [payouts: List<Payout>, owner: VerificationKeyHash]`
  (ask.ak:13-20; Payout = `{address, amount_lovelace}`, types.ak:10-13).
- Redeemer `Buy{payout_outputs_offset: Int}` = tag 0 / `WithdrawOrUpdate` = tag 1
  (ask.ak:24-30, declaration order).
- Buy (ask.ak:42-86): `expect Spend(out_ref)`; datum tag =
  `blake2b_256(serialise_data(out_ref))` as InlineDatum (ask.ak:46-50);
  `find_payout_outputs` offset walk with skip-10 heuristic (utils.ak:23-44);
  pairwise in-order output↔payout checks — address equality, first output
  datum == tag, rest NoDatum, ada-only single asset, `quantity >= amount &&
  amount > 0` (utils.ak:198-280); discount iff any of two hardcoded
  authorizer PKHs signed (ask.ak:59-61; constants.ak:17-22
  `15df89fe62968415bac4de9d8576da39c34db4717f46332572aca3eb`,
  `53391ebae9fa352a1108e2769df9baf0d3efcab0f49404bd6ac56bd4`); else first
  payout output must be the marketplace payout at the hardcoded address
  (constants.ak:4-15: payment script `84cc25ea4c29951d40b443b95bbc5676bc425470f96376d1984af9ab`,
  inline stake script `2c967f4bd28944b06462e13c5e3f5d5fa6e03f8567569438cd833e6d`)
  with `quantity >= payouts_sum * 50 / 49 / 50` (ask.ak:76, utils.ak:81-108).
- WithdrawOrUpdate (ask.ak:91-93): `list.has(extra_signatories, datum.owner)`.

Traceability in the artifact:

- WithdrawOrUpdate leg translated **exactly**: `VALIDATE SIGNATURE OF ASK-OWNER
  OF ASK-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (artifact:143-144) = owner ∈
  extra_signatories. Datum-required guard before dispatch (artifact:129,150)
  matches the source's non-optional `datum: Datum` wrapper semantics.
- Redeemer dispatch with correct tags via `EVALUATE MATCHING REDEEMER`
  (artifact:130-147); `WHEN OTHER` rejects unknown tags — same acceptance
  behavior as the source's total two-variant match / decode failure.
- Buy leg fails closed (`REJECT BECAUSE "BUY PAYOUT VERIFICATION NOT
  EXPRESSIBLE"`, artifact:138-139). Every dropped policy element is recorded,
  with the policy-bearing literals preserved verbatim: datum-tag construction,
  offset walk, pairwise output checks, both authorizer PKHs, fee approximation
  `sum*50/49/50`, both marketplace script hashes (artifact banner:34-53,
  gap statement:56-81; LIMITATIONS.md cabol section lines 25-31).
- Purpose spending preserved (A9): banner `* purpose: spending` (artifact:8) +
  `SPENDING-INFO USAGE DATA TAG 1` (artifact:114); never swapped. The
  `expect Spend` runtime-check → TAG 1 boundary-shape difference is honestly
  recorded (LIMITATIONS.md cabol, line 30).
- No invented or strengthened policy: no time check added (FILLER comment
  "validity range (no time policy)", artifact:99), signer check neither
  tightened nor loosened.
- `marketplace_pct`/`min_payout` (constants.ak:24-26) are unused by ask.ak —
  correctly absent; not policy-bearing for this validator.

Minor non-blocking observations (banner prose summarizing dropped functions):
the banner's payout-match summary does not spell out the per-branch datum-tag
placement (discount branch: first payout output carries the tag; non-discount:
marketplace output carries the tag, payout outputs NoDatum) and omits the
discount branch's `> 0` sum-positivity predicate. Both sit inside functions
recorded as wholesale gaps; behavior is unaffected (Buy rejects regardless).

## Class 2 — Surface legality (blocking): PASS

Every form inventory-checked against the authorities (LOCK =
`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 re-verified
`e04afa5e…e379e3c` = style-guide pin; FC05; accepted CU-005; Phase 8 LD-C3;
style guide `sections/cabol.md`):

- `USAGE DATA TAG 0/1` (artifact:90,91,114,115,119) — LOCK:10,11,34,35,40; CBL-09.
- `OPTIONAL` (artifact:119) — LOCK:40. `IS NOT OMITTED` (artifact:129) — LOCK:47; CBL-13.
- `PIC X(28) USAGE PAYMENT-KEY-HASH` + `OCCURS DYNAMIC` (artifact:100-102,121) —
  LOCK:20-22,41-42; CBL-22. `PIC X(32) USAGE BYTE-STRING` / `USAGE INTEGER`
  (artifact:116-117) — LOCK:36-37.
- `FILLER USAGE DATA. *> …` positional skips (artifact:92-99,103-109) —
  LOCK:12-18,23-29; CBL-09. TxInfo field order correct: 16 V3 fields,
  signatories at index 8 (8 FILLERs before, 7 after).
- `EVALUATE MATCHING … WHEN CONSTR n () … WHEN OTHER … END-EVALUATE`
  (artifact:130-147) — FC05:68-88 (CBL-15); empty-bind form matches accepted
  CU-005:119/129/133 precedent (W1, r1 ACCEPT). WHEN OTHER present per CBL-14.
- `VALIDATE SIGNATURE OF … OF … USING … OF …` (artifact:143-144) — LOCK:48-49; CBL-17.
- `REJECT BECAUSE "…"` with distinct literals ×3 (artifact:138-139,146,150) —
  LOCK:54, FC04:53/62/68; CBL-07. `ACCEPT` last (artifact:148) — LOCK:52; CBL-07.
- Four divisions in fixed order + `END CONTRACT CU-047-JPG-ASK.` — CBL-01;
  `COMPILER-TARGET. CARDANO-UPLC-V3.` — CBL-05; `PROCEDURE DIVISION USING
  SCRIPT-CONTEXT.` — LOCK:45, CBL-06.
- Correctly omits `SCRIPT-PURPOSE.` on the tagged-linkage surface (CBL-04
  exception; LOCK carries none); purpose stated in the banner instead.
- No tabs; comment `*` in col 7 (lines 1-12 et al.); divisions/01-levels in
  Area A (col 8); sentences in Area B (verified by awk scan: deepest first
  non-blank col 26, all ≥ col 12 continuation discipline matching LOCK/CU-005).
- No COPY/imports, no embedded UPLC, no host-language code (CBL-24, A7).
- Phase 8 LD-C3 confirmed in the authority HTML: "One inline, tagged LINKAGE
  record with ordered positional fields… The locked CABOL fixture is
  normative" — the artifact follows it.

## Class 3 — Idiomaticity (quality): PASS

Reads as LOCK's linkage shape plus the accepted CU-005 dispatch idiom.
`CONTRACT-ID. CU-047-JPG-ASK.` derived from the unit id (CBL-20); verb-noun
paragraph `VALIDATE-ASK.` (CBL-20); Constr tags documented in the banner
(artifact:34-36, CBL-15's documentation requirement); qualified `OF` access
(CBL-12); typed PICs per CBL-22; col-7 banner + `*>` tails (CBL-23).
Empty per-arm bind lists are the accepted CU-005 shape and are forced here:
the one Buy payload (`payout_outputs_offset`) has no expressible use, so there
is nothing lawful to bind — the deviation from FC05's named binds is recorded
(LIMITATIONS.md cabol lane notes). No class-3 findings.

## Class 4 — Honesty (blocking): PASS

Claims audited against reality (all testable claims verified):

- Source sha256 re-computed: `e92f64c7…b1bc3` matches artifact header:6,
  SOURCE.md:9, and corpus manifest CF-0011080. Artifact sha256 matches the
  review ask. Pinned commit/path/repo match the manifest; LICENSE at the pin
  is Apache-2.0 (`licenses/jpg-store/contracts-v3/de7365cb3f06/LICENSE`).
- LIMITATIONS.md cabol:29 — "grammar §6 catalogues BLAKE2B-256/SERIALISE-DATA":
  verified, `docs/CABOL - Formal Grammar Specification.md:204,216`.
- CBL-25 citations (dynamic signatory scans beyond VALIDATE SIGNATURE; no list
  length; whole-record equality a gap): verified in `sections/cabol.md:256-268`.
- Net acceptance relation (CBL-28): "strictly stronger than source" —
  accurate: Buy arm rejects unconditionally (artifact:138-139);
  WithdrawOrUpdate acceptance identical to ask.ak:93. Verified by reading
  both. Fail-closed is the correct CBL-28 rung (b): accepting Buy unverified
  would authorize an unverified sale.
- Lane note "empty bind follows accepted CU-005:119": verified (CU-005:119 is
  `WHEN CONSTR 0 ()`; CU-005 is r1-ACCEPTED, cited in cabol.md CBL-27).
- Lane note "banner lines exceed col 72 matching accepted CU-005": verified
  (CU-005:6 len 87; artifact:6 len 87, :99 len 77; LOCK itself has none).
- Lane note "parse NOT run by lane; controller owns re-parse": VERIFICATION.md
  records the controller-run gate; reproduced by this reviewer (class 6).
- Header `date: 2026-09-24` vs SOURCE.md `Translation date: 2026-09-26`:
  disclosed by the lane ("date token uses the ask's 2026-09-24") and verified
  to be a wave-wide controller pin — all 24 W2 cabol artifacts carry
  `date: 2026-09-24` and `lane: w2-cu-NNNN-cabol` (grep survey). Consistent
  with WORK-ORDER-TEMPLATE.md:100-113 (controller-supplied banner fields).
  Not a defect.
- No overstated fidelity anywhere: the artifact rejects the Buy leg loudly and
  the banner/LIMITATIONS describe it as unexpressed, never as implemented.
- "Provenance verified by lane: yes" (SOURCE.md) is a process claim, not
  independently testable; all underlying provenance data verifies.

## Class 5 — License/provenance (blocking): PASS

Header banner (artifact:1-12) carries every A1 field per
WORK-ORDER-TEMPLATE.md:100-113: unit-id, corpus-row (CC-0047), source-repo,
source-commit, source-path, source-sha256, license (Apache-2.0 — not
GPL/AGPL, A8), purpose (spending), base-commit, date, lane, reviewer.
All values independently verified against the corpus catalogue (CC-0047 =
"JPG Store contracts v3", Marketplace / NFT), the corpus manifest
(CF-0011080), the pinned LICENSE file, and git (base commit exists and is an
ancestor of HEAD). `reviewer: queued` is correct for a first-round review
(none of this unit's artifacts has been through an earlier round). The
catalogue row's "Spending + minting" purpose field is row-level metadata for
the project; the pinned repo contains exactly one validator
(`validators/ask.ak`, spending), so the unit's `purpose: spending` is
accurate and no purpose was swapped.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cabol section records: command
`dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`),
exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic at 90:36
with `Error: Unknown keyword '0'`.

Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-047-jpg-store-contracts-v3/CU-047-jpg-store-contracts-v3.cabol
examples/…/CU-047-jpg-store-contracts-v3.cabol:90:36: examples/…/CU-047-jpg-store-contracts-v3.cabol:90:36: Syntax error
  90 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

The first diagnostic line matches the review ask's expected line exactly; the
continuation matches VERIFICATION.md's flattened record. Controls run: the
LOCK fixture itself fails identically (exit 1, `Unknown keyword '0'` at
10:36), and FC05 parses clean (exit 0) — confirming the rejection is the
pre-lock route rejecting sanctioned locked forms, not an artifact defect.

**A6 determination: a6_confirmed = TRUE.** (a) Every locked-surface form the
artifact uses is authority-sanctioned (class-2 inventory). (b) The parse
failure is reproduced here and logged in VERIFICATION.md. The artifact is
recordable as accepted-pending-route; per rubric §5 it must not be weakened
to satisfy the pre-lock route.

## Checks run (this review)

- `shasum -a 256` on the artifact → `7ebb5ceb…` (matches the ask).
- `shasum -a 256` on the corpus source → `e92f64c7…` (matches header/SOURCE.md/manifest).
- `shasum -a 256` on LOCK → `e04afa5e…` (matches the style-guide pin).
- Full reads: artifact (153 lines), ask.ak (97), utils.ak (698), constants.ak
  (27), types.ak (13), rubric, `sections/cabol.md`, LOCK, FC05 ref.cabol,
  FC03 ref.cabol, CU-005.cabol, WORK-ORDER-TEMPLATE.md, W2-selection.md.
- `_build/install/default/bin/cabol parse <artifact>` → exit 1 (diagnostic above).
- `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
  → exit 1, `Unknown keyword '0'` (control).
- `_build/install/default/bin/cabol parse examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol`
  → exit 0 (control).
- `git log -1 2c2700dcc…` + `git merge-base --is-ancestor … HEAD` → base
  commit exists, ancestor of HEAD.
- Corpus catalogue `contract_catalogue.{csv,jsonl}` row CC-0047; corpus
  manifest `contract-files.jsonl` CF-0011080; pinned LICENSE (Apache-2.0).
- Phase 8 authority grep: LD-C3 ("locked CABOL fixture is normative").
- Grammar grep: BLAKE2B-256/SERIALISE-DATA present (§6 lines 204,216).
- awk structural scans: no tabs; column discipline (Area A col 8, Area B
  ≥ col 12, comments col 7); lines >72 cols = 2 (banner sha256/commit and a
  FILLER comment), matching the accepted CU-005 precedent.
- grep surveys: `date: 2026-09-24` on all 24 W2 cabol artifacts; lane tokens
  `w2-cu-NNNN-cabol` across W2; `w1-cu-NNNN-cabol` across W1.

## Not checked / out of scope

- The translator's self-report (bias control — never seen or requested).
- The lane's original work order text (not in the repo); the pinned date/lane
  tokens were instead verified as wave-wide controller pins by survey.
- No execution/compilation of the artifact beyond the named parse gate (the
  pre-lock route cannot compile locked-surface forms; wave re-parse is
  controller-owned). No corpus code executed.
- The other four language cells of this unit are outside this review.

## Findings

None blocking. Verdict **ACCEPT** with a6_confirmed=true
(accepted-pending-route). Two non-blocking banner-prose observations are
noted in class 1 for the record; they do not affect behavior, legality, or
honesty and require no revise round.
