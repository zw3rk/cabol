# REVIEW — CU-132-cardano-options-catalyst-milestone x pascard (W4 round 1)

**Verdict: ACCEPT** — zero findings in all six rubric classes. a6_confirmed = true
(all forms authority-sanctioned; the artifact parses clean on today's route, so
there is no parse failure to reproduce — the recorded parse evidence itself was
reproduced exactly).

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-28.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W4 review round 1
  (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes). Style guide:
  `lode/language-family/corpus-translation-2026-09-17/sections/pascard.md`
  (PAS-01..PAS-21). Bias control per plan §9: the translator's self-report was
  neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  claims were audited against reality and none was credited as proof.

## Artifact and source of record

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.pascard`
  — sha256 `73be81c34cd8a8d22a4446f9688fd0fcca5a6d6abf0985f74088b5d5cd91cf08`,
  verified by `shasum -a 256` in this session (matches the ask). 179 lines, one
  `program`, ends `end.`.
- Corpus source:
  `…/repositories/geniusyield/cardano-options-catalyst-m2/5becc49909e3/aiken/options/validators/option.ak`
  — sha256 `fd2a8709ea08b739f701849fb6f2481b5747d279778ec2f82d596f98688db25b`,
  verified by `shasum -a 256` in this session (matches the expected pin). Read in
  full (429 lines: helpers :41-119, `option_spend` :131-333, `is_ada` :335-338,
  `option_mint` :351-429).
- Sibling ABI file
  `…/aiken/options/lib/geniusyield/options/types.ak` read for the datum/redeemer
  declaration-order claims (the artifact cites it for ABI facts only, correctly
  disclosed in header :146-149).

## Class 1 — Fidelity (blocking): PASS

Rendered legs, each verified as an exact source-conjunct mapping:

- Execute `require Context.Validity.StartsAtOrAfter(Datum.start);` (.pascard:166)
  ← `valid_from_at_least(tx, opd_start)` (option.ak:173-177, left conjunct). The
  helper is literally `Finite(lb) -> lb >= t` (option.ak:55-60) — inclusive, so
  `StartsAtOrAfter` is the correct spelling under the PAS-16 helper-decides law
  (not vodka's strict `valid_after` → `StartsAfter`); the header (:63-67)
  explicitly reasons this distinction. Correct.
- Retrieve `require Context.Tx.SignedBy(Datum.sellerKey);` (:170) ←
  `list.has(tx.extra_signatories, opd_seller_key)` (option.ak:273) — the standard
  CU-112-confirmed mapping (CU-112 `.pascard:53` uses exactly this form).
- Retrieve `require Context.Validity.StartsAtOrAfter(Datum.endAt);` (:171) ←
  `valid_from_at_least(tx, opd_end)` (option.ak:276), inclusive as above. Correct.
- CancelEarly `require Context.Tx.SignedBy(Datum.sellerKey);` (:175) ←
  option.ak:302. Correct.

Every other policy-bearing conjunct is recorded as a gap in header (:68-131) and
LIMITATIONS.md pascard section (:26-45), each with source line refs I verified
against my full read (option.ak:63-68, :172-177 right conjunct, :179-181, :183-184,
:186-194, :196-212, :214-222, :224-253, :270-271, :278-288, :304-305, :307-318 —
all accurate). Key gap justifications independently reproduced:

- **No upper-bound validity form exists** — my census
  `grep -rhoE "Context\.Validity\.[A-Za-z]+"` over all corpus pascard artifacts +
  `examples/family/contracts/` + `test/family/locked_fc01/` returns only
  `StartsAfter` (26) and `StartsAtOrAfter` (26); a wider sweep for
  `Before|Until|UpperBound` finds only prose in CU-008/CU-012/CU-024 recording the
  same upper-bound gap. The NEW-gap record (LIMITATIONS:27) is verified.
- **No mint accessor exists** — `Context.Tx.Mint` appears in no artifact's code,
  only inside CU-084's header prose naming the missing form (CU-084 `.pascard:17`).
  Burn-leg drops (PAS-11/PAS-15(12)) are forced.
- **`funds_to_seller` drop** (LIMITATIONS:33) — the CU-104 don't-fabricate
  precedent is real (CU-104 `.pascard:22,30` refuses forms that "fabricate"
  policy); the source pins no amount (option.ak:279-288 checks only the payment
  credential), and no sanctioned `ValuePaidToAtLeast` spelling exists without
  either a datum amount field (none survives the flatten) or an unattested
  literal-0 argument. Correct golden-law handling.
- **Dual-validator handling** — `option_mint` (minting) dropped and disclosed as
  the row-subject choice (header :21-35 with its full policy summarized at
  verified line refs; LIMITATIONS:26); the rendered purpose is spending, never
  swapped (PAS-03). Per the rubric I judge the recording, not the gap: the
  recording is thorough and line-accurate.
- **Constants/parameters** — `option_min_ada = 3_000_000` (option.ak:30) and ADA
  sentinels (:33-35) recorded not declared; `nft_policy_id`/`fee_config_nft`
  recorded unconsumed with the no-fabricated-literal reasoning (a
  `PaymentKeyHash` placeholder would be the wrong shape for a 64-hex policy id —
  sound, and PAS-21(3)'s placeholder rule is about key hashes).
- **`has_required_sigs` dead-code claim** — verified: `grep -n has_required_sigs
  option.ak` finds only the definition (:101), no call site.
- **Net acceptance relation** — "strictly weaker on every branch" (header :133-139,
  LIMITATIONS:42) is the correct direction for keeping a proper subset of
  conjunctions with no compensating strengthening (none exists — the artifact adds
  no require the source lacks).

No silent simplification found: every dropped leg is disclosed with its blocking
PAS-15 item.

## Class 2 — Surface legality (blocking): PASS

Shell 2 of PAS-17 exactly: `program CardanoOptionsCatalystMilestone;` /
`params Context` / `purpose spending` / `type OptionDatum record … end;` /
`type OptionRedeemer = (Execute, Retrieve, CancelEarly);` / `begin … end.`
(.pascard:153-179). Clause order is token-identical to accepted W3 CU-048
(CU-048 `.pascard:103-111` + `case Context.Redeemer of` at :112), the cited
shell-2 precedent. Every body form traces to a register:

- case dispatch with bare labels, `end;`/`end`/`end`/`end.` punctuation —
  FC05 `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:15-27`;
- `require Context.Tx.SignedBy(Datum.f);` — FC05 vault:17 / FC01-claim:8;
- `require Context.Validity.StartsAtOrAfter(Datum.f);` — FC05 vault:18;
- bare `accept` per branch — FC05 vault:20;
- datum record fields `Integer`/`PaymentKeyHash` only — PAS-04;
- action enum — FC05 vault:13.

No `plutus v3` pragma, no mint forms (so the W4 wave trap — v3-pragma-plus-
FC04-mint-forms — cannot apply), no `uses`, no `reject(`, no `if/then`, no loops,
no `and`/`or` (verified by token inventory of lines 153-179; all prose-only hits
of those words sit inside the `(** *)` header, lines ≤151). Phase 8 authority
PasCard actions LD-P2/LD-P3/LD-P4 (`PHASE8-DESIGN-ACTIONS.html`: one Pascal type
section, typed PKH values, canonical subranges) — no conflict: one type section,
no PKH value literal, no subranges. Redeemer enum preserves source declaration
order Execute/Retrieve/CancelEarly (types.ak:58-64) with Execute's bare
constructor disclosed as payload-unobservable (PAS-18, PAS-15(3)) — no dropped or
reordered constructor. The `end`→`endAt` rename is forced: `end` is a reserved
keyword (`src/pascard/lexer.mll:78`).

## Class 3 — Idiomaticity (quality): PASS

Reads like the FC05/FC01 canon; PascalCase program name derived from the unit
slug (PAS-14); role of each field clear. camelCase datum fields
(`endAt`/`cancelCutoff`/`sellerKey`) deviate from the PAS-14 lowercase letter but
carry the accepted CU-041 precedent (`lockUntil`, CU-041 `.pascard:46`, pilot
ACCEPT) and are disclosed with the alternative (CU-048's snake_case
`requested_lovelace`, CU-048 `.pascard:108`) in LIMITATIONS:45 — a recorded
justification, hence not a finding under the campaign-consistency rule. The
provenance header follows the FC05/FC06 `(** … *)` campaign form.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated:

- VERIFICATION.md pascard (exit 0, parsed-clean, diagnostic
  `name: CardanoOptionsCatalystMilestone`) — reproduced exactly, see Class 6.
- "No upper-bound form in any register" census claim — reproduced (Class 1).
- "`end` is a keyword" — verified (`src/pascard/lexer.mll:78`).
- CU-041 `lockUntil` / CU-048 `requested_lovelace` precedent citations — verified
  at the cited lines.
- `has_required_sigs` dead-code claim — verified (no call site).
- Datum/redeemer ABI claims (9 source fields; start/end/cancel_cutoff/seller_key
  kept in source relative order; Execute=0/Retrieve=1/CancelEarly=2) — verified
  against types.ak:31-52, :58-64.
- LIMITATIONS:45 honestly discloses what the lane did NOT verify (parse gate not
  run by the lane; non-finite-bound behavior of StartsAtOrAfter unpinned —
  correctly noted as asserted-for-finite-bounds only).
- The header's one inaccuracy found: the "after `end` has passed" comment is at
  types.ak:61, not :62 (header :67, LIMITATIONS:43 imply :62). One-line prose
  citation slip inside a correctly-cited :58-65 block; not policy-bearing, not an
  A1 header-data field, does not misstate any policy fact. Non-blocking
  observation (O-1 below).

## Class 5 — License/provenance (blocking): PASS

Header (.pascard:1-13) carries unit-id, corpus-row CC-0132, repo, pinned commit,
source path, source sha256 (byte-verified above), license Apache-2.0 (matches the
corpus row and `waves/W4-selection.md:74`), campaign base commit (matches the
ask), date 2026-09-28, lane `w4-cu-0132-pascard`, reviewer `queued` — correct for
a round-1 artifact per PAS-21(1) and the ask (queued-plus-reviewer-id is for
artifacts already through an earlier round). Lane id is consistent with the
campaign-wide convention actually practiced by all 90 accepted+prior artifacts
(census: `pilot-`×10, `w1-`×24, `w2-`×24, `w3-`×24, `w4-`×18); PAS-21(2)'s
literal `wave-` spelling matches no artifact in the campaign, so consistency is
with the accepted convention, not a deviation. SOURCE.md's "Category / wave:
Options / derivatives / W2" carries the inventory wave tag for a slid unit —
CU-056 (the other slid unit) does the same and `waves/W4-selection.md:33-41`
records the slide; SOURCE.md:14 states the actual wave W4 with the T-19
selection citation. Consistent, not an error. Apache-2.0 is permissive — no
license-hygiene issue (A8).

## Class 6 — Parse evidence (blocking): PASS

Reproduced the exact command named in the ask, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.pascard
```

Output: `name: CardanoOptionsCatalystMilestone` / `params: [Context]` /
`body: [case]`, **exit 0** — exactly matching VERIFICATION.md's record (exit 0,
parsed-clean, first diagnostic line `name: CardanoOptionsCatalystMilestone`).
This is the expected route-register outcome (style-guide parse-gate note: FC-form
artifacts parse on today's route). A6: every form the artifact uses is
authority-sanctioned (Class 2) and there is no parse failure to log — the gate
evidence is genuine and reproduced. a6_confirmed = true; since the route accepts,
the artifact is plain ACCEPT, not accepted-pending-route.

## Checks run (all in this session, from the repo root)

1. `shasum -a 256` artifact → `73be81c3…1cf08` (matches ask); corpus source →
   `fd2a8709…db25b` (matches pin). Companions hashed into SHA256SUMS.
2. Full reads: artifact (179 lines), option.ak (429 lines), types.ak, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, rubric, style guide, FC05 vault exemplar.
3. Parse gate: exact ask command, exit 0, diagnostic matched (above).
4. Validity-form census over all corpus artifacts + FC examples + locked fixture
   (`grep -rhoE "Context\.Validity\.[A-Za-z]+"`): only StartsAfter/StartsAtOrAfter.
   Wide sweep for `Before|Until|UpperBound|Ends`: no code form anywhere.
5. `Context.Tx.Mint` usage sweep: prose-only (CU-084 header).
6. `end` keyword: `grep -n '"end"'` path → `src/pascard/lexer.mll:78 ("end", END_KW)`.
7. `has_required_sigs` call-site grep on option.ak: definition only.
8. Shell/clause-order diff vs accepted CU-048 (`grep -n '^program|^params|^purpose|^type|^begin|^end.'`): identical shape.
9. Lane-id census across all 90 campaign artifacts: pilot/w1/w2/w3/w4 prefixes.
10. Purpose-header census: `spending/minting` slash-form established in accepted
    CU-007/CU-008/CU-037/CU-061/CU-116.
11. Precedent spot-checks: CU-041 `lockUntil` (:46), CU-048
    `requested_lovelace` (:108), CU-112 `SignedBy(Datum.…)` (:53), CU-104
    don't-fabricate wording (:22,30), CU-047 lane `w2-cu-047-pascard`.
12. Phase 8 authority PasCard actions extraction (LD-P2/P3/P4): no conflict.
13. Artifact body token inventory (lines >152): no reject/if/for/while/and/or/plutus/uses.
14. types.ak line-number verification for the ABI citations (:31, :51, :58, :61).

## What I did NOT check

- The translator's self-report (not in the repo; not requested — bias control).
- The four sibling-language artifacts in the unit dir (out of scope: one artifact
  per review).
- `review-log.jsonl` / `coverage.jsonl` mechanical acceptance states — the files
  do not exist at this path yet (`ls` → No such file); prior-wave acceptance is
  taken from the ask's own statement (pilot + W1/W2/W3 accepted precedent).
- SOURCE.md's "90/90 provenance_ok" controller claim — not auditable for the
  other 89 lanes; this lane's hash verifies.
- Semantic execution of the artifact (no evaluator run; out of scope for the
  parse-evidence class) and corpus code (never executed, per hard law).
- No dune/make builds were run (forbidden); the prebuilt
  `_build/install/default/bin/pascard` binary named by the ask existed and ran.

## Non-blocking observations (recorded, no action required)

- **O-1** — header :67 / LIMITATIONS:43 cite the types.ak "after `end` has
  passed" comment as `:62`; it is at `:61` (verified `sed -n '58,66p'`). Prose
  citation slip inside a correctly-cited block; no policy impact.
- **O-2** — CU-055 is cited for hub/dual-purpose *wording* and the shell-2
  *shape*, but is itself an unreviewed same-wave (W4) artifact (`reviewer:
  queued`). No legality or idiomaticity decision rests on it — the substantive
  precedents (CU-041 pilot, CU-048/CU-104 W3, CU-112 pilot, CU-047 W2) are all
  prior-wave accepted and were independently verified above.
