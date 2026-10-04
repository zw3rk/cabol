# W7 round-1 senior review — CU-058-adasouls-cardano-evm-bridge × karda

**Verdict: ACCEPT** (record as accepted-pending-route; a6_confirmed = true)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.karda`
- Source of record: `validators/bridge.ak` @ AdaSouls/cardano-evm-bridge `ade81ee7a9215f7aa09b32a56c8e934ff16eed98`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-30 recorded for the review window per the ask; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git log --oncommit -1
  2c2700dcc…` → `2c2700dcc review(stage0): accept finite R4 exit correction`); review round
  W7 r1 (campaign plan T-21).
- Zero blocking findings across the six rubric classes; four non-blocking observations
  recorded below for the controller.

## Hash verification (run this session)

- `shasum -a 256` on the artifact → `3e907a2812953c44961069ea1d0992886897219c70113e6869a93d9a071c7810`
  — matches the ask's expected artifact hash exactly.
- `shasum -a 256` on
  `…/repositories/AdaSouls/cardano-evm-bridge/ade81ee7a921/validators/bridge.ak` →
  `866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80` — matches the pinned
  source sha256 in the ask, in the artifact header (`.karda:6`), and in SOURCE.md:10.

## Class 1 — Fidelity (blocking): PASS

Source read in full (30 lines) plus its imported datum module `lib/bridge/types.ak`
(11 lines, read for facts; the artifact discloses this read at `.karda:25-29`). Every
policy-bearing element of `bridge.ak` is traced:

| Source element | Artifact mapping | Recorded? |
|---|---|---|
| `expect Some(BridgeDatum { owner }) = datum` (bridge.ak:13) | combinator's required-Just decode (authority: "The wrapper then requires Just tag 0 with exactly one field and casts that payload with the supplied datum type") | `.karda:31-34`, LIMITATIONS.md:50 |
| `let SpendRedeemer { provided_owner_hash } = redeemer` (bridge.ak:14) + echo conjunct `provided_owner_hash == owner` (bridge.ak:20, left) | dropped — no redeemer reaches the locked policy (KRD-15(4)/(6)) | `.karda:42-52`, `.karda:84-87` (at its conjunct position), LIMITATIONS.md:45-47 |
| `must_be_signed_by(transaction, owner)` (bridge.ak:17) = `list.has(transaction.extra_signatories, vk)` (bridge.ak:28-30) | `require["unauthorized";(datum`owner) in tx`signatories];` (`.karda:90`) — the fixture's signer-membership idiom over the documented checked view | `.karda:35-40` |
| `else(_) { fail }` (bridge.ak:23-25) | purpose pinning by the `spendingValidator` call site | `.karda:22-23`, `.karda:96-98` |
| Datum shape `BridgeDatum { owner: VerificationKeyHash }` (types.ak:3-5) | `BridgeDatumV1` constrType tag 0, single field `owner: PubKeyHash`, source field order — Aiken single-constructor records serialize as Constr 0; PubKeyHash is the attested 28-byte key-hash field type (CU-021 accepted precedent, authority lines 956-958) | `.karda:62-67`, LIMITATIONS.md:49,51 |
| Validator parameters | source declares none (`validator bridge {`, bridge.ak:6 — verified); nothing relocated | `.karda:69-70`, LIMITATIONS.md:53 |
| Literals | source contains none; none fabricated (KRD-12 respected, `.karda:50-52`) | n/a |

Net acceptance relation honestly stated and verified by my own set analysis: the artifact
is strictly **weaker** than the source — every source acceptance (owner-signed spend with
echoing redeemer and decodable datum) is accepted here, plus owner-signed spends with any
other or malformed redeemer, which the source rejects. Stated at `.karda:54-60` and
LIMITATIONS.md:46 with the exact delta. The dropped leg's redundancy analysis (redeemer is
spender-supplied; any satisfying spender can echo the public datum owner) is sound under
the standard Cardano model, and LIMITATIONS.md:29 (pascard section) records the
out-of-band-driver caveat for the unit. Posture KRD-17(a) expressible-subset with a live
signer guard is the correct rung — consistent with the accepted CU-146/CU-011 redeemer-gap
postures (verified: coverage.jsonl shows CU-146 `ACCEPT (W4 round 1)`, CU-011
`ACCEPT (W2 round 1)`; CU-146 `.karda:68-69,79-81` records the same KRD-15(4)/(6) finding).
No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every executable form is a structural match to the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (read in full this session):

- `.karda:78` `imports:`PlutusV3`BridgeDatumV1;` ≅ fixture:2 (KRD-03(1), KRD-14). The
  `<Source>DatumV1` module-import convention is campaign-wide — 88 distinct
  `imports:`PlutusV3`…V1;` spellings across accepted corpus karda artifacts (grepped this
  session); `BridgeDatumV1` appears exactly once (this artifact), as a per-unit datum
  module should. No module file was written in the unit directory (verified by `ls`:
  only the five artifacts + three companions), matching the fixture convention (the
  fixture's own `VestingDatumV1` also has no on-disk `.q` file; no `*.q` files exist in
  the repo) and LIMITATIONS.md:51.
- `.karda:83-92` `bridgeLogic:{[tx;datum] … 1b };` ≅ fixture:3-7 (KRD-03(2), KRD-07).
- `.karda:90` `require["unauthorized";(datum`owner) in tx`signatories];` ≅ fixture:4
  verbatim modulo the field name — bracketless symbol-key lookup parenthesized left of
  the infix (KRD-06 DO example verbatim), single-signer membership (KRD-10 DO example
  verbatim).
- `.karda:99-102` `compiledValidator:PlutusV3.spendingValidator[BridgeDatumV1.BridgeDatum; bridgeLogic];` ≅ fixture:10-13 (KRD-03(3), KRD-05, qualified datum reference per KRD-14).
- `.karda:105` `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` ≅ fixture:16 (KRD-03(4), KRD-05).

Negative scans (run this session): no non-ASCII characters (perl byte scan over the whole
file — zero hits, KRD-13); no pre-lock vocabulary in code — a grep for `plutus:`, `% `,
`on Tag`, `select `, `join `, `lookup[`, `0v`, `fn `, `expect `, `constrTag`, `unwrapJust`,
`cast[` matched only `.karda:31,96`, both inside slash comments quoting the Aiken source
(KRD-01 one-layer law respected); no cross-language leakage into code.

Route behavior is not the legality test per the ask: at the base commit the route speaks
the pre-lock surface. See Class 6 for the reproduced rejection.

## Class 3 — Idiomaticity (quality): PASS, no findings

The artifact reads like the fixture: same five-part skeleton, one membership `require`
with the fixture's own `"unauthorized"` message for the same idiom, `1b` tail, explicit
name-blind export. Naming is lowerCamelCase (`bridgeLogic`, `compiledValidator`, KRD-11).
The single-use `must_be_signed_by` helper is inlined as membership — the fixture's own
idiom (fixture:4) and the accepted CU-021 posture (CU-021 `.karda:85` inlines `key_signed`
the same way); CU-226's named-helper spelling is for a multi-argument, multi-site helper
and is not the closer precedent. Header prose carries the mapping citations
campaign-style, as every accepted artifact does.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (karda sections) audited:

- "Provenance verified by lane: yes" (SOURCE.md:40) — true: both hashes re-verified by me.
- LIMITATIONS.md:55 "shasum -a 256 returned 866dd615…ea0d80" — the elided form is
  accurate against the full digest I obtained.
- types.ak citations (`.karda:26-29`): BridgeDatum at types.ak:3-5 single field
  `owner: VerificationKeyHash` — verified; SpendRedeemer at types.ak:8-10 single field
  `provided_owner_hash: VerificationKeyHash` — verified.
- Authority citation "lines 969-971" for membership traversal (`.karda:37`) — verified
  against PHASE8-DESIGN-ACTIONS.html (tag-stripped read of lines ~960-975: "Membership
  traverses the complete decoded signatory list with its runtime length and no numeric
  cap. Every element is validated before the membership result is used.").
- "This lane ran no route check … the controller verifies the route" (`.karda:74-76`,
  LIMITATIONS.md:52) — consistent with VERIFICATION.md:37 attributing the run to the
  controller-executed snapshot; the reviewer field stays `queued` (correct for a
  first-round artifact; KRD-19(1)).
- "no module file written (one-artifact interlock I-6)" (LIMITATIONS.md:51) — verified by
  directory listing.
- License recorded verbatim `unknown` in header and SOURCE.md:11 with the W7 user-ruling
  promotion disclosed (SOURCE.md:6, LIMITATIONS.md:55) — judged as disclosure per the
  ask; the underlying license question was settled by the user on 2026-09-30.
- Net-relation claim (weaker) — verified true (Class 1 above).
- Weaker-relation reasoning — the "every source acceptance is accepted here" direction
  holds: a source-accepted datum (Constr 0 [Constr 0 [28-byte pkh]]) decodes under the
  combinator's Just-unwrap + BridgeDatum cast; the signatory views coincide (Aiken
  `extra_signatories` ↔ documented `tx`signatories` checked view, the accepted
  CU-021/CU-063/CU-226 reading).

No overstated fidelity, no missing limitation bearing on policy, no fabricated
verification data.

## Class 5 — License/provenance (blocking): PASS

Header `.karda:1-12` carries all twelve A1 keys: unit-id, corpus-row (CC-0058), source-repo,
source-commit, source-path, source-sha256 (hash-verified), license (`unknown`, verbatim),
purpose (`spending` — matches the source's spend handler being the only live arm),
base-commit, date (2026-09-30), lane (`w7-cu-0058-karda`), reviewer (`queued (a senior
review is pending; you never self-accept)` — the `queued` spelling is correct for a
first-round artifact; the parenthetical is the campaign-wide accepted form, identical to
accepted CU-021 `.karda:12`). Lane id matches the campaign's dominant unit-based form
(`w<N>-cu-<NNNN>-karda`, 143/154 karda artifacts; KRD-19(2) satisfied in substance).
Cross-checked against SOURCE.md and the ask — no discrepancies.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md:35-40 records for karda: command
`_build/install/default/bin/karda check <artifact>` (controller snapshot run), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-058-adasouls-cardano-evm-bridge/CU-058-adasouls-cardano-evm-bridge.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Identical diagnostic and exit. A6 grounding also reproduced: the locked fixture itself
fails the same way (`karda check test/family/locked_fc01/family_vesting_claim.karda` →
same diagnostic, exit 1), matching the style-guide verification note (2026-09-22), so the
rejection is the pre-lock route rejecting locked-surface forms (line 1 col 1 is the `/`
comment opener), not an artifact-specific defect.

**A6 determination: a6_confirmed = true** — every locked-surface form the artifact uses is
authority-sanctioned (Class 2 fixture structural match) AND the parse failure is
reproduced (my run above) and logged (VERIFICATION.md:35-40).

## Non-blocking observations (for the controller; none affects the verdict)

1. **In-artifact "accepted-pending-route per A6" self-marking** (`.karda:72-76`,
   LIMITATIONS.md:52). All 14 karda artifacts carrying this phrase in-artifact are W7-r1
   queued siblings; the accepted precedents (CU-021/011/146) leave the marking to
   VERIFICATION.md/coverage only. Strictly, the state is conferred by this review
   (VERIFICATION.md:5-7 says so) — but the full sentence defers verification to the
   controller, the reviewer field stays `queued`, and the coverage row honestly reads
   `authored-pending-review`. A wave-template convention, not an honesty breach; with
   this ACCEPT the marking now stands. Noting for wave-consistency reconciliation only.
2. **Unit-level posture divergence**: the cabol cell translates both conjuncts (nothing
   dropped, LIMITATIONS.md:9) while pascard/adabasic/karda/cardalog drop the redeemer leg
   — a genuine per-surface expressibility difference (cabol has redeemer access; the
   others do not), each language's LIMITATIONS section stating its own net relation.
   Per the ask, a reconciliation item, not a per-cell defect.
3. The karda LIMITATIONS section does not restate the `else(_) { fail }` purpose-pinning
   mapping (the artifact header does, `.karda:22-23,96-98`). Nothing was dropped —
   non-spend purposes cannot invoke a spending-registered script — so no limitations
   entry is required.
4. The source's unused `_utxo: OutputReference` discard (bridge.ak:10) is not mentioned
   in the karda records (CU-021 mentioned its analogue). It is non-policy-bearing (the
   source ignores it; the authority has the combinator check-and-ignore the output
   reference), so there is nothing to translate and no fidelity impact.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `3e907a28…c7810` (matches ask).
2. `shasum -a 256` corpus `validators/bridge.ak` → `866dd615…a0d80` (matches pin).
3. Read in full: `bridge.ak` (30 lines), `lib/bridge/types.ak` (11 lines), the artifact
   (105 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the review rubric, the karda
   style guide, the locked fixture.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic identical to
   VERIFICATION.md (exact command and output above).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, same diagnostic (A6 grounding).
6. `git log --oneline -1 2c2700dcc…` (base commit exists) and `git rev-parse HEAD`
   (0851e64b7…).
7. Greps: `imports:` convention across all corpus karda artifacts (88 module spellings,
   `BridgeDatumV1` unique); lane-id convention (`w<N>-cu-` form 143/154);
   `accepted-pending-route` in-artifact marking (14 files, all W7-r1 queued);
   non-ASCII scan (perl, zero hits); pre-lock/retired-syntax scan (comment prose only).
8. coverage.jsonl reads (read-only): CU-021 `ACCEPT (W1 round 2, FINAL)`, CU-011
   `ACCEPT (W2 round 1)`, CU-146 `ACCEPT (W4 round 1)`, CU-058 `queued (W7 r1)`.
9. Phase 8 authority tag-stripped read of lines ~930-975 (combinator required-Just
   wrapper, `require` semantics, membership traversal, PubKeyHash naming).
10. Directory listing of the unit dir (no module file written — claim verified).

## What I did NOT check

- The translator's self-report — not in the repo; not requested or reconstructed (bias
  control, plan §9). SOURCE.md/LIMITATIONS.md claims were audited against reality, not
  credited.
- No `dune build` / `make` (per instructions). The `karda` binary existed and ran; no
  staleness or missing-executable condition was encountered.
- No remote verification of the GitHub repo or its commit (offline review; the pinned
  corpus snapshot file hash matched, which is the source of record).
- Corpus code never executed; corpus tree never written.
- The sibling `.cabol`/`.pascard`/`.abas`/`.clog` artifacts were not content-reviewed
  (out of scope for this per-artifact review); their LIMITATIONS/VERIFICATION entries
  were read only where they bear on the karda cell's claims.
- Semantic-equivalence of the route's rejection classes beyond the authority text (no
  compiler semantics executable under the lane laws); the A6 judgment rests on sanction
  + reproduced diagnostics, as the rubric directs.
