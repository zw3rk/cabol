# Senior review — CU-050-projected-nft-whirlpool × pascard (W3 round 2, FINAL)

**Verdict: ACCEPT** — all three round-1 corrections applied exactly on the
current bytes; the artifact and its companion record now pass all six rubric
classes with fresh eyes. a6_confirmed = true. The artifact is recorded
**accepted** (the route accepts it — exit 0 — so not even accepted-pending-route
is needed). FINAL at this round per L-5.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md). Reviewer never the author: this agent instance authored nothing in
  CU-050-projected-nft-whirlpool; the translator's self-report is not in the repo
  and was neither requested nor reconstructed. SOURCE.md/LIMITATIONS.md are
  controller-assembled and were audited claim-by-claim against reality; none of
  their claims was credited as proof.
- **Date:** 2026-09-28.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches
  artifact header `:10` and the ask).
- **Round:** W3 review round 2 (campaign plan T-21/L-5). Round-1 dossier:
  `reviews/w3-r1/CU-050-projected-nft-whirlpool-pascard/REVIEW.md` (REVISE, two
  findings, three exact corrections — all companion-doc-only; "No change to
  `CU-050-projected-nft-whirlpool.pascard` itself").

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard`
(112 lines), sha256
`8ce19d96093bc2fc0f6c04b5bb0a7f4430fc79d0d076ad2b2a0e0a0cb359a931` — matches
the ask's expected hash exactly and is byte-identical to the round-1 artifact
(the corrections required no artifact change; `ls` shows artifact mtime Sep 27
16:58, while LIMITATIONS.md/VERIFICATION.md carry the Sep 28 revision stamps).

Corpus source of record, read IN FULL (435 lines):
`.../repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`,
sha256 `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813` —
matches the ask's expected hash (both hashes verified by my own `shasum -a 256`
this session).

## Part 1 — Round-1 corrections: verification on current bytes

1. **Correction 1 (delete the false "source does not compile / unbound
   `policy`" claim from the old LIMITATIONS.md:38 bullet; keep the true
   Historical/superseded part): applied-exactly.** The current pascard bullet
   list carries no compile-brokenness claim; its last content bullet
   (LIMITATIONS.md:38) is the constants record. The corrected statement now
   lives at LIMITATIONS.md:40 as a "Source-side note" asserting exactly what the
   correction prescribed: "the W3 row flags the repo Historical/superseded
   (manifest/contracts.jsonl CC-0050, "Evidence bucket") - that flag alone, not
   any compilation defect, is the reason the unit is treated as a model
   reference". Verified true: my `grep 'CC-0050' manifest/contracts.jsonl` (corpus
   root) returns `"Evidence bucket": "Historical / superseded"` and
   `waves/W3-selection.md:90` carries "catalogue flags Historical/superseded —
   treated as model reference, not deployment target".
2. **Correction 2 (rewrite uncertainty 1; uncertainties 2–4 stand):
   applied-exactly.** Current LIMITATIONS.md:43 uncertainty 1 states the truth
   and transparently records the revision: "Receipt-arm `policy` is
   pattern-bound in the arm itself - `expect ScriptCredential(policy) = payc`
   (hololocker.ak:137), the same expect-binding mechanism as :88
   `Spend(own_out_ref)`, :121 `Some(nft_input_owner)`, :166 `Finite(upper)`,
   :193 `Finite(lower)` - so its uses at :142/:150 are in scope and the pinned
   source has no unbound-`policy` defect (W3 r1 correction: an earlier revision
   of this record wrongly claimed the pinned source does not compile as-is)."
   Verified against my full source read and `grep -n 'policy\|minimum_lock_time\|ada_policy\|ada_token_name' hololocker.ak`:
   `:137 expect ScriptCredential(policy) = payc` binds `policy` in the Receipt
   arm; `:119 NFT(policy, token_name) ->` binds it in the NFT arm; the uses at
   `:130`, `:142`, `:150` are arm-local and in scope; only mint binds
   `policy_id` (`:207`). Every quoted line resolves exactly.
3. **Correction 3 (add the open-finite-lower-bound tick sentence to uncertainty
   2): applied-exactly**, near-verbatim the requested wording: "The source
   compares against the raw `lower` bound value (hololocker.ak:191-195,
   `is_inclusive` unread); under the effective-bound reading of `StartsAtOrAfter`
   (open b -> b+1, PAS-16 convention) the artifact's fence is one tick weaker on
   open lower bounds and exact on closed bounds - aligning with this unit's cabol
   (LIMITATIONS.md:19) and cardalog (LIMITATIONS.md:84) records." Verified
   accurate against the source: `:191 let IntervalBound { bound_type, .. } =
   lower_bound` (the `..` elides `is_inclusive`), `:193 expect Finite(lower)`,
   `:195 for_how_long <= lower`; PAS-16 does define the effective-bound
   convention (closed `b`→`b`, open `b`→`b+1`), style guide
   `sections/pascard.md:400-411`.
4. **"No change to the .pascard itself": applied-exactly** — sha256 unchanged
   (above).

Deviation note on correction 3 (recorded as observation O-1 below, not a
finding): the sentence's sibling line citations (`LIMITATIONS.md:19` cabol,
`:84` cardalog) were copied verbatim from the round-1 correction and are now
stale relative to the current LIMITATIONS.md — after the sibling lanes'
concurrent r1 revisions the cabol one-tick note sits at `:20` and the cardalog
one-tick slack at `:88`. The cited content exists and says exactly what the
sentence claims (cabol `:20` "the claim fence accepts one tick early on OPEN
bounds ... exact on closed"; cardalog `:88` "one-tick slack"), so the claim is
true; only the numbers drifted. The reviser applied the correction as
instructed; the drift originates in the correction's own cites plus concurrent
sibling edits.

## Part 2 — Fresh scoring, six rubric classes

### Class 1 — Fidelity (blocking): PASS

Dual-purpose Aiken source (`spend` hololocker.ak:85-198, `mint` :203-247);
artifact translates the spending leg and records the mint leg unmapped — the
recording is what the rubric judges. Audited element by element against my full
source read:

- **Expressed guards** (`.pascard:109-110`):
  - `require Context.Tx.SignedBy(Datum.owner);` ← `expect
    list.has(extra_signatories, signer)` (:113-115; header cite `:28` exact) —
    the sanctioned signer-membership idiom (PAS-08; FC01 `claim.pascard:8`).
  - `require Context.Validity.StartsAtOrAfter(Datum.for_how_long);` ←
    `for_how_long <= lower` over `expect Finite(lower)` (:189-196; header cite
    exact). `<=` on the lower bound is inclusive ⇒ `StartsAtOrAfter` per
    PAS-10's "preserve the source's strictness exactly" (FC01 `claim.pascard:9`
    verbatim idiom). PAS-16 does not govern: it pins vodka `valid_after` and
    opshin `contains` helpers only; this source is a raw Aiken comparison
    (verified — no such helper appears in hololocker.ak).
- **Dropped legs — every one recorded with line cites that all resolve:**
  mint validator :203-247 with MintTokens{total}/BurnTokens (:66-69),
  cbor.serialise base (:231), blake2b_256 names (:428), mint-to-output-datum
  checks (:364-435) → LIMITATIONS.md:31 (CU-016 precedent verified real:
  `CU-016-...pascard:41` "a minting purpose would be a second program, which no
  fixture allows", `purpose: spending` at `:9`, dual-purpose source); Owner NFT
  arm :119-132 → :32; Owner Receipt arm :134-157 → :33; Locked arm :163-187
  incl. `for_how_long: upper + minimum_lock_time` (:174), find_outputs_offset
  recursion (:252-264), partial/full-withdraw checks (:266-358) → :34.
- **Constants only-uses claim verified by grep:** `minimum_lock_time` used only
  at :174 (dropped); `ada_policy` at :311,:353 (dropped); `ada_token_name` at
  :293,:305,:306,:341,:348 (dropped). "Their only uses are dropped legs"
  (LIMITATIONS.md:38, header `:59-62`) is true; the artifact instantiates no
  `const` (grep scan, below).
- **Datum flattening** — source `State { owner: Owner, status: Status }`
  (:18-24), `Owner` three-constructor variant (:44-53), `Status`
  Locked | Unlocking{out_ref, for_how_long} (:28-40) → flat `State record owner:
  PaymentKeyHash; for_how_long: Integer; end;` (`.pascard:104-107`): variant
  payloads PAS-15(3); PKH(ByteArray)→PaymentKeyHash nominal coarsening per
  CU-041 (verified: `CU-041-...pascard:19` "source key_signed ByteArrays as
  PaymentKeyHash"); for_how_long hoisted from the Unlocking payload (:33-39);
  status/out_ref dropped with reasons (PAS-15(5); OutputReference has no form);
  re-spelled-ABI framing matches CU-048 verbatim (verified:
  `CU-048-nebula.pascard:73-75`).
- **Redeemer** — source `Redeem` is a record (:59-64), not an enum ⇒ PAS-18
  genuinely does not apply; its fields' only uses sit in dropped arms (:121,
  :145, :181 — verified in full read); unconstrained-redeemer per CU-041
  (verified: `CU-041-...pascard:22-23` "The ignored redeemer stays unconstrained
  (no case dispatch)").
- **Net acceptance relation** (`.pascard:86-98`, LIMITATIONS.md:39) — logically
  re-verified: Unlocking+PKH ⇒ signature ∧ inclusive fence on both sides; Locked
  reading strictly stronger on time, strictly weaker on the dropped output
  conjuncts ⇒ "neither weaker nor stronger" (PAS-19); NFT/Receipt modes
  unrepresentable, evidence neither demanded nor replaced; mint unmapped; "no
  payment-amount or signer-set constraint beyond the owner checks; none is
  added" — confirmed by my full source read (no other constraints exist in
  `spend`). The open-bound and non-finite edge disclosures round 1 demanded are
  now present (LIMITATIONS.md:43 uncertainty 2).
- **No silent simplification found.**

### Class 2 — Surface legality (blocking): PASS

Every form sanctioned; judged by sanction, not route acceptance:

- `(** … *)` provenance header — PAS-02 (FC05/FC06 form), carries the A1 fields.
- Shell = PAS-17 **shell 2** exactly: `program ProjectedNftWhirlpool;` /
  `params Context` / `purpose spending` / `type … record … end;` / `begin …
  end.` (`.pascard:101-112`) — verified clause-for-clause against accepted
  `CU-041-...pascard:42-54` (same shell, read this session). No era clause, no
  `uses`, no hybridization.
- `type State record owner: PaymentKeyHash; for_how_long: Integer; end;` —
  PAS-04; evidenced field types only (PaymentKeyHash, Integer); verbatim the
  FC01-claim record shape (`FC01-vesting/pascard/claim.pascard:3-6`, read this
  session).
- Both `require` lines — verbatim FC01 route-register idioms: PAS-08
  (`claim.pascard:8`), PAS-10 (`claim.pascard:9`).
- Bare `accept`, no semicolon, `end.` — PAS-07.
- Absence scan by grep (`reject|if |then |else |for |while |function
  |procedure |data variant|data record|Option|Some\(| and | or |+|-|\*|div|mod|
  uses|plutus|MintsExactlyOne|AuthoritySpent|const `): every hit falls in the
  header comment (lines 1-99, prose about dropped legs); zero hits in the code
  body (lines 101-112). No if/else, loops, arithmetic, compound conditions,
  Option, variant types, embedded UPLC, pseudo-imports, minting teaching forms,
  or `plutus v3` pragma — the W3 minting-route trap cannot arise.
- Locked exemplar hash verified this session:
  `test/family/locked_fc01/family_vesting_claim.pascard` =
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (matches
  the style-guide pin). Phase 8 authority consulted: "PasCard stays
  Pascal-shaped. Types live in a Pascal type section. Records, …"
  (`PHASE8-DESIGN-ACTIONS.html`, grep this session) — the type-section record
  conforms.

### Class 3 — Idiomaticity (quality): PASS, no findings

The body is the exact FC01-claim canonical shape (datum record + two requires +
bare accept) under shell 2, the same reading as accepted CU-041
(`CU-041-...pascard:47-54`). Program name `ProjectedNftWhirlpool` derived from
the unit slug in PascalCase (PAS-14); type name `State` preserves the source's
own type name (same convention as CU-041 `VestingDatum`, CU-048 `TradeDatum`);
lowercase record fields. The snake_case field `for_how_long` preserves the
source spelling and matches accepted campaign precedent verified this session:
`CU-061-...pascard:101` declares `min_signatures: Integer;`,
`CU-048-nebula.pascard:108` declares `requested_lovelace: Integer;` (plus
CU-024). PAS-14's snake_case DON'T targets program/type identifiers; no
accepted artifact reads it to bar source-preserving field names. No
non-idiomatic-but-legal constructs.

### Class 4 — Honesty (blocking): PASS

The round-1 F-1 false claim is gone and its replacement is verified true
(Part 1, items 1-2); the round-1 F-2 disclosure is present and accurate
(Part 1, item 3). Full re-audit of every testable claim:

- All header/LIMITATIONS source-line citations resolve (class-1 list; verified
  against my full 435-line read).
- Constants only-uses claim verified (grep, Part 2 class 1).
- Historical/superseded claim verified (manifest/contracts.jsonl CC-0050;
  W3-selection.md:90).
- CU-016/CU-041/CU-048 precedent citations verified real and as described
  (commands and outputs above).
- PAS-18-does-not-apply reasoning verified (source redeemer is a record).
- PAS-16-convention citation in uncertainty 2 verified against the style guide.
- "Parse gate not run per ask (controller verifies)" (LIMITATIONS.md:41 pascard
  bullet) is consistent with VERIFICATION.md being the controller's record —
  which shows a re-gate "post w3-r1-revise 2026-09-28", and my own run
  reproduces it exactly (class 6).
- No overstated fidelity, no missing limitation, no fake verification data.

### Class 5 — License/provenance (blocking): PASS

Header (`.pascard:1-13`) carries every A1 field: unit-id, corpus-row CC-0050,
source-repo, source-commit, source-path, source-sha256 (hash verified),
license MIT (verified against the pinned repo's LICENSE: "MIT License,
Copyright (c) 2023-Present dcSpark" — consistent with the catalogue note "Older
dcSpark repository exists as historical source"), purpose spending, base-commit
2c2700dcc… (matches ask), date 2026-09-27 (translation date; artifact unchanged
since), lane `w3-cu-0050-pascard`, reviewer `queued` + parenthetical gloss —
the correct register for an artifact not yet recorded accepted at review time
(PAS-21(1); the ask confirms queued-plus-prose is correct for this round). MIT
is permissive — no A8 hygiene issue. SOURCE.md's pascard block matches the
artifact (purpose spending, artifact path). Single-purpose `purpose: spending`
on the dual-purpose source follows the same-wave CU-016 convention with the
mint leg recorded (header `:22-24`, LIMITATIONS.md:31); the catalogue's "Minting
+ spending" row purpose is consistent with that recording.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records: command `dune exec pascard -- parse
<artifact>` via `_build/install/default/bin/pascard`, exit 0, mechanical state
parsed-clean (re-gated post w3-r1-revise 2026-09-28), first diagnostic line
`name: ProjectedNftWhirlpool`. I reproduced it myself this session, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard
name: ProjectedNftWhirlpool
params: [Context]
body: [require; require; accept]
EXIT=0
```

Exit 0; first diagnostic line matches. The recorded data is genuine and
reproduces exactly.

**A6 determination: a6_confirmed = true.** Every form the artifact uses is
authority-sanctioned (PAS-17 shell 2, PAS-04, PAS-07, PAS-08, PAS-10 route
register — class 2), and there is no parse failure to reproduce: the artifact
parses clean, the expected behavior for route-register forms per the style
guide's parse-gate note. The route accepts; accepted-pending-route does not
arise.

## Findings

None blocking. One non-blocking observation:

- **O-1 (stale sibling line cites, no action required at this final round).**
  The correction-3 sentence (LIMITATIONS.md:43) cites "cabol (LIMITATIONS.md:19)
  and cardalog (LIMITATIONS.md:84)". In the current LIMITATIONS.md those
  one-tick notes sit at `:20` (cabol) and `:88` (cardalog) — the numbers were
  taken verbatim from the round-1 correction and drifted when the sibling lanes'
  sections were concurrently revised after round 1. The referenced content
  exists and supports the claim exactly (cabol `:20` "the claim fence accepts
  one tick early on OPEN bounds ... exact on closed"; cardalog `:88` "one-tick
  slack"). True in substance; noted for controller awareness only.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact (`8ce19d96…a931`, matches ask and round-1)
   and the corpus source (`b0189eed…b813`, matches ask).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.pascard`
   — exit 0, `name: ProjectedNftWhirlpool` / `params: [Context]` /
   `body: [require; require; accept]`.
3. Full read of hololocker.ak (435 lines) with line-level audit of every
   header/LIMITATIONS citation; `grep -n 'policy|minimum_lock_time|ada_policy|
   ada_token_name' hololocker.ak` (correction-2 and only-uses evidence).
4. Full reads: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. Forbidden-form grep scan of the artifact (code body clean; hits confined to
   header prose).
6. Style-authority reads: `sections/pascard.md` in full (PAS-01..PAS-21 incl.
   PAS-16/17/19), locked fixture read + hash (`3a8ae2ce…36196` matches pin),
   FC01 `claim.pascard` read, Phase 8 grep ("PasCard stays Pascal-shaped…").
7. Precedent reads: CU-016 `:9,:41`; CU-041 `:19-23,:42-54`; CU-048
   `:73-75,:108,:117`; CU-061 `:101`; snake_case-field survey grep.
8. Corpus catalogue: `grep 'CC-0050' manifest/contracts.jsonl` (category,
   dual purpose, Evidence bucket, dcSpark note — all as claimed); pinned repo
   LICENSE head (MIT confirmed). Run from the corpus root (read-only).
9. `grep -n 'CU-050' waves/W3-selection.md` — row 15 verified.
10. `shasum -a 256` of companions and authorities for SHA256SUMS (below).

## What I did NOT check

- The four sibling-language artifacts of CU-050 (cabol/abas/karda/clog) and
  their parse/check entries in VERIFICATION.md — outside this review's scope
  (one artifact per review); I reproduced only the pascard gate, the ask's
  named check.
- Anything beyond `pascard parse` on the mechanical route (no compile/execute;
  the ask names only the parse gate and I ran exactly that command).
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — deliberately not opened; the
  verdict rests on evidence, not recorded status.
- SOURCE.md's "120/120 provenance_ok" statistic — a campaign-ledger claim;
  only consistency was noted. This unit's own provenance was verified
  independently (hashes, repo, commit, path, license).
- The translator's self-report — not in the repo; not requested; not
  reconstructed.
- The mechanical (decode/codegen) semantics of `Datum`/`SignedBy`/
  `StartsAtOrAfter` beyond the authorities — no oracle exists on this surface;
  the readings are disclosed in LIMITATIONS uncertainties 2 and 4 and match
  accepted CU-041/CU-048 precedent.

## Verdict

**ACCEPT** — recorded accepted, FINAL at this round (L-5). The `.pascard`
artifact is byte-identical to the round-1 artifact, which round 1 already
scored clean on classes 1-3 and 5-6; both round-1 findings were companion-record
defects, and all three mandated corrections are applied exactly and verified
true against the pinned source, the corpus catalogue and the style authorities.
The re-gated parse evidence reproduces exactly. a6_confirmed = true; the route
accepts, so the artifact is accepted outright (not pending-route). One
non-blocking observation (O-1) is recorded for controller awareness.
