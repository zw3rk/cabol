# Senior review — CU-050-projected-nft-whirlpool × pascard (W3 round 1)

**Verdict: REVISE** — the `.pascard` artifact itself is clean in all six rubric
classes (surface-legal, canonical, faithful, correctly provenanced, parse gate
reproduced), but the unit's LIMITATIONS.md carries one **false claim about the
pinned corpus source** (asserted twice) plus one under-specified net-relation
caveat. Two exact corrections below, both companion-doc-only; the artifact
needs no change. a6_confirmed = true.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- **Date:** 2026-09-27 (review session 2026-09-28).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified in
  artifact header, line 10).
- **Reviewer never the author:** this agent instance authored nothing in
  CU-050-projected-nft-whirlpool; the translator's self-report is not in the repo
  and was neither requested nor reconstructed. SOURCE.md/LIMITATIONS.md were
  audited claim-by-claim against reality and none credited as proof.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard`
(113 lines), sha256
`8ce19d96093bc2fc0f6c04b5bb0a7f4430fc79d0d076ad2b2a0e0a0cb359a931` — matches the
ask's expected hash exactly (command and output below).

Corpus source of record:
`.../repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`
read IN FULL (436 lines), sha256
`b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813` — matches the
ask's expected hash. Every source-line citation in the artifact header and in the
pascard section of LIMITATIONS.md was audited against this file (class 1 below).

## Class 1 — Fidelity (blocking): PASS

The source is a dual-purpose Aiken multi-validator (`spend` at hololocker.ak:85-198,
`mint` at :203-247). The artifact translates the spending leg and records the mint
leg as unmapped — the recording is what the rubric judges, and it is thorough.
Audited element by element:

- **Expressed guards** (`.pascard:109-110`), both from the source's PKH-owner ×
  Unlocking-status cell:
  - `expect list.has(extra_signatories, signer)` (hololocker.ak:114, arm at
    :113-115 — header cite exact) → `require Context.Tx.SignedBy(Datum.owner);` —
    the sanctioned signer-membership idiom (PAS-08, FC01 `claim.pascard:8`).
  - `for_how_long <= lower` over `expect Finite(lower)` (hololocker.ak:189-196 —
    header cite exact) → `require Context.Validity.StartsAtOrAfter(Datum.for_how_long);`
    — `<=` on the lower bound is the inclusive reading, so `StartsAtOrAfter` per
    PAS-10's "preserve the source's strictness exactly" (FC01 `claim.pascard:9` is
    the verbatim idiom). The `Finite(lower)` fold is disclosed in the header
    (`.pascard:88-90`) and LIMITATIONS uncertainty 2. This source is neither the
    vodka nor the opshin helper of PAS-16, so the raw-`<=` inclusive reading
    governs; correct.
- **Dropped legs — every one recorded, every line cite verified:**
  - Owner NFT arm :119-132 ✓ (redeemer-indexed input scan + `quantity_of == 1`,
    recorded LIMITATIONS.md:30 with PAS-15(6)/(8)/(12)).
  - Owner Receipt arm :134-157 ✓ (payment-credential inspection, burn −1 / mint +1
    reads, recorded LIMITATIONS.md:31 with PAS-15(6)/(12), PAS-11).
  - Locked arm :163-187 ✓ including `for_how_long: upper + minimum_lock_time`
    (:174, arithmetic PAS-15(11)), `find_outputs_offset` recursion (:252-264,
    PAS-15(6)/(7)), and the partial/full-withdraw output-shape / ADA-conservation /
    address-equality checks (:266-325, :327-358, header says 252-358 ✓) — recorded
    LIMITATIONS.md:32.
  - Whole mint validator :203-247 with `MintTokens{total}`/`BurnTokens` (:66-69),
    `cbor.serialise(output_reference)` base (:231), `blake2b_256(bytearray.push(base,
    counter))` names (:428), mint-to-output-datum checks (:364-416), counter loop
    (:420-435) — recorded LIMITATIONS.md:29 with the CU-016 precedent, **verified
    real**: `CU-016-...pascard:38-42` carries the identical "a minting purpose
    would be a second program, which no fixture allows" wording for the identical
    dual-purpose situation (CU-016 source is also mint+spend; corpus row CC-0050
    itself lists Script purpose "Minting + spending").
- **Constants recorded, not instantiated — only-uses claim verified:**
  `minimum_lock_time = 300000` (hololocker.ak:75) is used only at :174 (dropped
  Locked arm) ✓; `ada_policy = ""` (:77) used only at :311,:353 (dropped) ✓;
  `ada_token_name = ""` (:79) used only at :293,:305,:306,:341,:348 (dropped) ✓.
  So "the dropped legs are their only uses" (header `.pascard:59-62`,
  LIMITATIONS.md:36) is true. The artifact contains no `const` at all — nothing
  fabricated (verified by full read).
- **Datum ABI flattening** — source `State { owner: Owner, status: Status }`
  (:18-24) with `Owner` a three-constructor variant (:44-53) and `Status`
  `Locked | Unlocking { out_ref, for_how_long }` (:28-40) flattens to
  `State record owner: PaymentKeyHash; for_how_long: Integer; end;`
  (`.pascard:104-107`): variant payloads are PAS-15(3); `owner` keeps the
  PKH(ByteArray)→PaymentKeyHash nominal coarsening per the accepted CU-041
  precedent (verified: `CU-041-...pascard:19` does exactly this for
  `key_signed` ByteArrays); `for_how_long` hoisted from the Unlocking payload
  (:33-39) ✓; `status`/`out_ref` dropped with reasons (no if/else to branch on
  status PAS-15(5); OutputReference has no form) ✓; the re-spelled-ABI framing
  ("Against the byte-exact source wire schema … no datum decodes, so the
  acceptance relation is stated on the artifact's re-spelled ABI",
  `.pascard:72-75`) matches the CU-048 wording ✓ (verified at
  `CU-048-nebula.pascard:73-75`).
- **Redeemer** — source `Redeem` is a record (:59-64), not an enum, so PAS-18
  constructor-order preservation genuinely does not apply ✓; its three fields'
  only uses sit in dropped arms (nft_input_owner :121, new_receipt_owner :145,
  partial_withdraw :181 — all verified) ✓; "unconstrained with no case dispatch
  (CU-041 precedent)" ✓ (verified: CU-041 `.pascard:22-23` "The ignored redeemer
  stays unconstrained (no case dispatch)").
- **Net acceptance relation** (`.pascard:86-98`, LIMITATIONS.md:37) — logically
  verified: on (PKH, Unlocking) both source and artifact demand signature ∧
  inclusive fence ⇒ match; on (PKH, Locked) the artifact adds the fence
  (stronger) and drops the output/conservation conjuncts (weaker) ⇒ "neither
  weaker nor stronger" in the PAS-19 sense ✓; NFT/Receipt owners unrepresentable
  in the flat ABI ⇒ "evidence neither demanded nor replaced" ✓; mint unmapped ✓;
  "no payment-amount or signer-set constraint beyond the owner checks; none is
  added" ✓ (verified by full source read — no other constraints exist).
- **No silent simplification found**: every source policy element is either in
  the artifact's two guards or in a LIMITATIONS entry with a verified line cite.

## Class 2 — Surface legality (blocking): PASS

Every construct is sanctioned; no invented syntax; no cross-language leakage.
Form-by-form:

- `(** … *)` provenance header — PAS-02 (FC05/FC06 form).
- Shell = PAS-17 **shell 2** exactly: `program ProjectedNftWhirlpool;` /
  `params Context` / `purpose spending` / `type … record … end;` / `begin … end.`
  (`.pascard:101-112`) — the pinned CU-019/CU-029/CU-041/CU-112 shape; verified
  clause-for-clause against accepted `CU-041-...pascard:42-54`. No era clause,
  no `uses`, no hybridization (the pre-lock route's `has_plutus` trap N/A).
- `type State record owner: PaymentKeyHash; for_how_long: Integer; end;` —
  PAS-04; the only evidenced field types (PaymentKeyHash, Integer); verbatim the
  FC01-claim record shape (`FC01-vesting/pascard/claim.pascard:3-6`).
- `require Context.Tx.SignedBy(Datum.owner);` — PAS-08 (FC01 `claim.pascard:8`
  verbatim idiom; signer named via a datum field, no free identifier).
- `require Context.Validity.StartsAtOrAfter(Datum.for_how_long);` — PAS-10
  (FC01 `claim.pascard:9` verbatim idiom).
- Bare `accept`, no semicolon, `end.` — PAS-07.
- Absence scans (by full read): no `reject(`, no `if/then/else`, no loops, no
  arithmetic, no compound `and`/`or`, no `Option`, no `data variant`, no Aiken
  `when … is`/`expect`, no embedded UPLC, no pseudo-imports, no `const`.
- **W3 minting-route trap N/A**: the artifact uses no
  `MintsExactlyOne`/`AuthoritySpent` form and composes no `plutus v3` pragma —
  the known v3-pragma-plus-mint-forms grammar failure cannot arise.
- The artifact parses clean on today's route (class 6) — consistent with
  route-register-only forms; A3 judged by sanction, and every form is sanctioned.
- Phase 8 authority consulted (`PHASE8-DESIGN-ACTIONS.html`: "PasCard stays
  Pascal-shaped. Types live in a Pascal type section. Records, …"): the
  artifact's Pascal type-section record is conformant.

## Class 3 — Idiomaticity (quality): PASS, no findings

The body is the exact FC01-claim canonical shape (datum record + two requires +
bare accept) under shell 2 — the same reading as the accepted CU-041. Program
name `ProjectedNftWhirlpool` derived from the unit slug in PascalCase (PAS-14);
PascalCase type name (`State`, the source's own type name — same
source-name-preserving convention as CU-041 `VestingDatum` / CU-048
`TradeDatum`); lowercase record fields. The snake_case field `for_how_long`
preserves the source spelling and matches accepted campaign precedent
(CU-024 `player_one_secret`, CU-039 `lock_time`, CU-061 `min_signatures`,
CU-048 `requested_lovelace` — survey run across all corpus pascard artifacts);
PAS-14's snake_case DON'T is aimed at program/type identifiers and has not been
read by any accepted artifact to bar source-preserving field names. No
non-idiomatic-but-legal constructs; no deviation from accepted precedent.

## Class 4 — Honesty (blocking): ONE FAILED CLAIM → drives REVISE

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was
audited. One claim fails the audit — stated twice:

**F-1 (blocking). LIMITATIONS.md:38 and LIMITATIONS.md:41 (uncertainty 1) assert
that the pinned source does not compile as-is because `policy` is unbound in
spend's Receipt arm. This is false.**

- LIMITATIONS.md:38: "Source-side observation: spend's Receipt arm references
  unbound `policy` (:137,:142,:150) - pinned source appears not to compile
  as-is; …"
- LIMITATIONS.md:41: "1) The pinned source appears not to compile as-is: spend's
  Receipt arm reads `policy` with no binding in spend's scope
  (hololocker.ak:137,142,150; only mint binds policy_id at :207)."

Reality: hololocker.ak:137 is `expect ScriptCredential(policy) = payc` — an
Aiken **pattern-binding** that destructures the own input's payment credential
and binds `policy` in the Receipt arm's scope. The identical mechanism binds
`own_out_ref` at :88 (`expect Spend(own_out_ref) = purpose`, used at :100),
`nft_input_owner` at :121 (`expect Some(nft_input_owner) = …`, used at :126),
`upper` at :166 and `lower` at :193 (`expect Finite(…)`). The uses at :142 and
`:150` are in scope. Evidence: full source read plus
`grep -n "policy" hololocker.ak` (all occurrences listed; :119 and :137 are the
two arm-local bindings, :130/:142/:150 their in-scope uses). The pinned source
has no unbound-`policy` defect.

Classification and verdict reasoning: the claim is not overstated fidelity, not
a missing limitation, and not fake verification data — the three rubric class-4
REJECT categories — and it confers no advantage on the artifact (if anything it
discounts the source; the entry itself says "this has no bearing on the
expressed subset"). It is an honest misreading of Aiken's `expect`-binding
recorded as fact in the unit's permanent companion record, i.e. a wrong-data
companion defect (rubric §2's REVISE class; analogous to class-5 "wrong header
data"), and it is exactly repairable. Hence REVISE, not REJECT. A false
assertion about the corpus source of record must not survive into the accepted
ledger — it would mislead every later reader of this unit.

Everything else audited true: VERIFICATION.md pascard data reproduced exactly
(class 6); all header/LIMITATIONS line citations resolve (class 1 list); the
constants' only-uses claim verified; the corpus-row flag claim verified
(manifest/contracts.jsonl CC-0050 "Evidence bucket": "Historical / superseded",
and W3-selection.md:90 carries the same "treated as model reference" note); the
CU-016/CU-041/CU-048 precedent citations all verified real and as described;
the PAS-18-does-not-apply reasoning verified (source redeemer is a record);
net-relation sentences present and logically correct (PAS-19).

**F-2 (minor, same record, bundled into the same revise round).** The header's
net-relation claim "on the Unlocking + PKH-owner reading the artifact matches
the source" (`.pascard:86-88`) omits the open-lower-bound caveat that this
unit's own cabol and cardalog siblings record. The source reads the **raw**
`lower` value from `IntervalBound.bound_type` only, ignoring `is_inclusive`
(hololocker.ak:191-195); if `StartsAtOrAfter` is given the effective-bound
reading (open b → b+1, the PAS-16 effective-bound convention), the artifact
accepts one tick earlier than the source on open finite lower bounds — exact on
closed bounds. The style guide does not pin the predicate's bound normalization
(this is genuinely under-specified — no mechanical oracle was run), and
LIMITATIONS.md:41 uncertainty 2 flags only the non-finite case, not the
open-finite tick. Compare the unit's siblings: cabol LIMITATIONS.md:19 ("the
claim fence accepts one tick late on OPEN bounds (one-tick fail-open)") and
cardalog LIMITATIONS.md:84 ("one-tick slack"). One disclosing sentence brings
the pascard record to the unit's own standard.

## Class 5 — License/provenance (blocking): PASS

Header (`.pascard:1-13`) carries every A1 field: unit-id CU-050-projected-nft-whirlpool,
corpus-row CC-0050, source-repo PaimaStudios/projected-nft-whirlpool, source-commit
53f8840c25350cbe7509e02e935e801d31ff762e, source-path
cardano/validators/hololocker.ak, source-sha256 (verified match), license MIT
(verified against the corpus repo's LICENSE: "MIT License, Copyright (c)
2023-Present dcSpark" — and the catalogue note "Older dcSpark repository exists
as historical source" is consistent), purpose spending, base-commit
2c2700dcc…, date 2026-09-27, lane w3-cu-0050-pascard, reviewer `queued`.
MIT is permissive — no GPL/AGPL hygiene issue (A8). This is a round-1 artifact,
so `queued` is the correct reviewer register and no reviewer id is filled
(PAS-21(1)); the parenthetical gloss is verbatim the sibling CU-048 form.
SOURCE.md's per-language block matches the artifact (purpose spending,
provenance verified). The `purpose: spending` single-purpose header on a
dual-purpose source is the CU-016 same-wave convention and the recording is
complete (header + LIMITATIONS.md:29).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for pascard: command
`dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`),
exit 0, mechanical state parsed-clean, first diagnostic line
`name: ProjectedNftWhirlpool`. I reproduced it myself:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard
name: ProjectedNftWhirlpool
params: [Context]
body: [require; require; accept]
EXIT=0
```

Run from `/Users/angerman/Projects/zw3rk/cabol`. Exit 0 and first diagnostic
line `name: ProjectedNftWhirlpool` — the recorded data is genuine and matches
exactly. The lane note "parse gate not run per ask (controller verifies)"
(LIMITATIONS.md:39) is consistent with VERIFICATION.md being the controller's
record, and the record reproduces.

**A6 determination: a6_confirmed = true.** Every form the artifact uses is
authority-sanctioned (route register: PAS-17 shell 2 + FC01 idioms, per class 2),
and there is no parse failure to reproduce — the artifact parses clean on
today's route, the expected behavior for route-register forms (style-guide
parse-gate note). The route accepts; accepted-pending-route does not arise.

## Exact corrections for the revise lane

1. **LIMITATIONS.md:38** — delete the compile-brokenness claim. `policy` IS
   bound in spend's Receipt arm, at hololocker.ak:137, by the pattern
   `expect ScriptCredential(policy) = payc` (same expect-binding mechanism as
   :88 `Spend(own_out_ref)`, :121 `Some(nft_input_owner)`, :166 `Finite(upper)`,
   :193 `Finite(lower)`); the uses at :142/:150 are in scope. The true part of
   the sentence may stand: the corpus row does flag the repo Historical/superseded
   (manifest/contracts.jsonl CC-0050, "Evidence bucket"), and that flag alone —
   not a compilation defect — is the reason it is treated as a model reference.
2. **LIMITATIONS.md:41 (uncertainty 1)** — delete/rewrite the same false claim
   ("The pinned source appears not to compile as-is: spend's Receipt arm reads
   `policy` with no binding in spend's scope"). Uncertainties 2-4 stand as
   written.
3. **LIMITATIONS.md:41 (uncertainty 2, extension)** — add one sentence naming
   the open-finite-lower-bound tick explicitly: the source compares against the
   raw `lower` bound value (hololocker.ak:191-195, `is_inclusive` unread); under
   the effective-bound reading of `StartsAtOrAfter` (open b → b+1, PAS-16
   convention) the artifact's fence is one tick weaker on open lower bounds and
   exact on closed bounds — aligning with this unit's cabol (LIMITATIONS.md:19)
   and cardalog (LIMITATIONS.md:84) records.

No change to `CU-050-projected-nft-whirlpool.pascard` itself. All three edits
are in the controller-assembled LIMITATIONS.md.

## Checks run (all executed in this session)

1. `shasum -a 256` on the artifact (`8ce19d96…a931`, matches ask) and the
   corpus source (`b0189eed…b813`, matches ask).
2. `_build/install/default/bin/pascard parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard`
   from `/Users/angerman/Projects/zw3rk/cabol` — exit 0,
   `name: ProjectedNftWhirlpool`.
3. Full read of hololocker.ak (436 lines) with line-level audit of every
   header/LIMITATIONS citation; `grep -n "policy" hololocker.ak` (F-1 evidence).
4. Full reads: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Style-authority reads: `sections/pascard.md` (PAS-01..PAS-21), locked
   exemplar `test/family/locked_fc01/family_vesting_claim.pascard` (sha256
   `3a8ae2ce…36196` matches the style-guide pin), canonical
   `FC01-vesting/pascard/claim.pascard`, and a PasCard-targeted grep of
   `PHASE8-DESIGN-ACTIONS.html`.
6. Precedent reads: `CU-041-...pascard` (shell 2, PKH coarsening, unconstrained
   redeemer), `CU-016-...pascard` (dual-purpose mint-unmapped precedent),
   `CU-048-nebula.pascard` (re-spelled-ABI wording); campaign-wide convention
   surveys (`grep` of lane ids and record-field spellings across all corpus
   pascard artifacts).
7. Corpus catalogue: `grep "CC-0050" manifest/contracts.jsonl` (category
   "NFT / interoperability", Script purpose "Minting + spending", Evidence
   bucket "Historical / superseded" — all as claimed); repo LICENSE head
   (MIT confirmed).
8. `grep -n "CU-050" waves/W3-selection.md` — row 15 verified (MIT, pinned
   path, model-reference note).
9. `shasum -a 256` of companions and authorities for SHA256SUMS (below).

## What I did NOT check

- The four sibling-language artifacts of CU-050 (cabol/abas/karda/clog) and
  their VERIFICATION.md parse entries (exit-1 diagnostics for cabol/adabasic/
  karda/cardalog) — outside this review's scope (one artifact per review); I
  reproduced only the pascard gate, which is the ask's named check.
- Anything beyond the parse gate on the mechanical route (no compile/execute;
  the ask names only `pascard parse`, and I ran exactly that).
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — deliberately not opened; the
  verdict rests on evidence, not recorded status.
- The controller's "120/120 provenance_ok" statistic in SOURCE.md — a campaign-
  ledger claim; only its consistency was checked (24 W3 unit directories × 5
  languages = 120, per the lane-id survey). This unit's own provenance was
  verified independently.
- The translator's self-report — not in the repo; not requested; not
  reconstructed.
- The mechanical (decode/codegen) semantics of `Datum`/`SignedBy`/
  `StartsAtOrAfter` beyond the authorities — no oracle exists on this surface;
  the readings are disclosed in LIMITATIONS uncertainties and consistent with
  accepted CU-041/CU-112 precedent (F-2 asks for one more disclosing sentence,
  not a semantic change).

## Non-blocking observations (explicitly not findings)

- **O-1 (reviewer field).** `.pascard:13` reads
  `queued (a senior review is pending; you never self-accept)` — leading token
  `queued`, parenthetical a non-self-acceptance gloss, verbatim the sibling
  CU-048 form. Round-1 artifact ⇒ `queued` is correct (PAS-21(1)); no reviewer
  id filled. No action.
- **O-2 (lane id).** `w3-cu-0050-pascard` vs PAS-21(2)'s literal
  `wave-<unit-slug>-pascard` spelling — matches the campaign-wide convention
  (`w1-…/w2-…/w3-cu-NNNN-pascard`, survey run) and the sibling artifacts. No
  action.
- **O-3 (slots vs POSIX time).** The header calls `for_how_long` "an absolute
  slot number" following the source's own comment (:37, :74); the cabol sibling
  notes that on V3 the validity range is POSIX time (its LIMITATIONS.md:21).
  Since no pascard form converts units (opaque Integer, bound-to-bound
  comparison), the artifact's behavior is unit-agnostic and the header prose
  faithfully quotes the source's self-description. No action required;
  optionally note the quirk alongside correction 3.

## Verdict

**REVISE** (2 revise rounds remain for this artifact). The `.pascard` artifact
stands as-is — clean on surface legality, idiomaticity, fidelity, provenance
and parse evidence, a6_confirmed = true. Acceptance is blocked only by the two
LIMITATIONS.md corrections F-1 (false "source does not compile / unbound
`policy`" claim, stated at LIMITATIONS.md:38 and :41) and F-2 (add the
open-lower-bound tick sentence). Once the companion record is corrected, this
artifact is an ACCEPT on the present evidence.
