# Senior review — CU-088-linked-list × pascard (W4 round 1)

**Verdict: ACCEPT** — zero findings in all six rubric classes; two non-blocking
observations recorded below. a6_confirmed = true. The artifact parses clean on
today's route (exit 0, reproduced below), so this is a plain ACCEPT, not even
accepted-pending-route. Per PAS-19 the posture is review-set: I confirm
**documented fail-open bare accept** as the correct posture for this artifact
(rationale in Part 1).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md). Date 2026-09-28. Reviewer never the author: this agent instance
  authored nothing in CU-088-linked-list; the translator's self-report is not in
  the repo and was neither requested nor reconstructed. SOURCE.md and
  LIMITATIONS.md are controller-assembled from that self-report; every claim in
  them I could test was audited against reality and none was credited as proof.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches
  the ask and the artifact header `:97`).
- **Round:** W4 review round 1 (campaign plan T-21). First review round for
  this artifact (no prior dossier under `reviews/w4-r1/CU-088-linked-list-pascard/`
  before this one; I created the directory).

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.pascard`
(107 lines), sha256
`20682fae647e992a13ebe1465a79ee1f380334a386c30e3671cbc3885944d47e` — matches
the ask's expected hash (verified by my own `shasum -a 256` this session).
Body is five lines (`.pascard:102-106`): `program LinkedList;` /
`params Context` / `begin` / `accept` / `end.` preceded by a 100-line
`(** … *)` provenance/limitations header.

Corpus source of record, read IN FULL (2023 lines):
`.../repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/linked-list.ak`,
sha256
`987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` — matches
the ask's expected hash (verified by my own `shasum -a 256` this session).

## Part 0 — What the source is, and what the artifact claims

The source is an Aiken **library module**, not a validator: 18 `pub fn`s (13
operation/reader helpers + 3 `run_*_with` finalizers + 2 low-level
`validate_*_authentic_input` scanners), generic datum types
(`Element<root_data, node_data>` `:460-463`, `ElementData` `:470-473`), a
`Link = Option<NodeKey>` successor pointer (`:197-203`), and higher-order
callback types (`:219-354`). Its policy content is entirely structural:
ledger-order input scans (`:1552-1806`), exact ±1 mint/burn quantity checks
(`is_only_mint_under_policy`, sites `:548-554, :594-600, :979-984,
:1130-1135, :1989-1995`), node-namespace bytearray membership (`bytearray.take/
drop`, e.g. `:783, :962-967, :1984-1986`), full-address/credential equalities
(`:970-972, :1969, :1972`), Root/Node constructor dispatch (`when … is`, e.g.
`:760-802`), link splice/terminality (`:557, :987-990, :1998-2001`), and the
spend-side non-empty-mint gate (`!(assets.tokens(tx_mint, policy) |>
dict.is_empty)`, `:1197`). The source declares no validator, no redeemer type,
and contains **no concrete literals** (no signers, deadlines, amounts, hashes,
policy ids, keys — all are parameters). The source's own usage guideline
(`:33-40`) splits the module across consumer purposes: spend scripts use the
`spend_for_*` helpers; the minting policy proves transitions via the matching
mint helpers — "This spend/mint split is a deliberate budget compromise".

The artifact renders this as the FC00-exact clauseless shell with a bare
`accept` and records, in header + LIMITATIONS, that every policy leg is below
the locked surface's expressive subset.

## Part 1 — Fidelity (class 1, blocking): PASS

I verified the central claim — *every* policy-bearing element of the source is
inexpressible on the pascard surface — against the complete evidenced-accessor
inventory, built this session by grepping all 12 canonical examples +
the locked fixture:

```
Context.Datum.*  Context.Redeemer(.Message/.Sha256)  Context.Tx.AuthoritySpent
Context.Tx.MintsExactlyOne  Context.Tx.Signatories  Context.Tx.SignedBy
Context.Tx.ValuePaidToAtLeast  Context.Validity.StartsAfter  Context.Validity.StartsAtOrAfter
```

- **No evidenced accessor exposes tx inputs, outputs, or the mint Value** —
  the header's claim (`.pascard:56-57`) is true; `AuthoritySpent`/
  `MintsExactlyOne` are boolean mint predicates, not value exposure, and are
  separately and correctly handled under PAS-15(12)/PAS-11 in LIMITATIONS
  `:32`. The input scanners (`:1552-1806`) therefore have no spelling.
- **Functions/higher-order callbacks** — PAS-15(7) bars `function`/`procedure`
  declarations; all 18 source `pub fn`s plus callbacks (`root_validator`,
  `additional_validations`, reader aliases) are uncovered. True per style guide.
- **Generic types / constructor payloads** — PAS-04 DON'T (generics),
  PAS-15(3) (`data record/variant` with payloads); `Element<a,b>` is
  undeclarable, and evidenced datum field types are `PaymentKeyHash`/`Integer`
  only (PAS-15(10)) — a generic `Data` payload and an `Option` link have no
  declarable field type. True.
- **Option links** — PAS-15(8). True.
- **Loops/folds/dict reads** — PAS-15(6); `list.foldr` walks have no spelling.
  True.
- **Operators** — PAS-15(11): only `>=` is evidenced; asset-name/address/data
  equality, bytearray ordering (`key_fits_between`), `bytearray.take/drop/
  length`, and negation are outside the surface. True per style guide (PAS-06
  DON'T additionally bars equality dispatch).
- **Mint inspection** — PAS-15(12) Value operations + PAS-11 bar invented mint
  accessors; `is_only_mint_under_policy(…, ±1)` and the `:1197` spend gate are
  inexpressible, and partially-spelling them with `MintsExactlyOne()` would
  fabricate a one-shot policy the parameterized library does not have (A7).
  Sound.
- **Address internals** — `Address { payment_credential }` destructuring and
  credential equality: no evidenced form reaches address internals (PAS-05
  evidences only datum downcasts). True.
- **builtin decoders** (`un_map_data/un_b_data/un_i_data/head_list/tail_list`,
  `:1498-1512`) — no byte-level surface. True.
- **No silent simplification**: nothing expressible was dropped — the source
  contains no signer check, deadline, payment amount, redeemer predicate, or
  hash preimage that the surface *could* have carried; the header states this
  (`.pascard:86-87`) and my full read confirms it. Nothing was fabricated
  (A7): no literal, no datum, no redeemer enum (the source has none — PAS-18
  correctly inapplicable, `.pascard:69-71`), and PAS-21(3) datum relocation
  correctly has "no landing place" (no expressible datum field).
- **Purpose not swapped**: the source serves both consumer purposes by its own
  design (`:33-40`); the artifact writes no single `purpose` clause (clauseless
  shell 1) and discloses the split in the header token `purpose: spending/minting`
  (`.pascard:96`). Writing `purpose spending` (CU-086 shape) would misrepresent
  this source — CU-086's wrapper family wraps *spending* validators
  (its source `:5-6`), whereas here the exports span both halves; the header
  records exactly this distinction (`.pascard:37-42`). Correct per rubric
  class 1 ("judge the recording, not the gap").
- **Line citations spot-checked against my full read, all correct**: init
  `:519`, deinit `:575`, insert_ascending/descending `:648/:676` (via
  insert_ordered `:1808`), append/prepend `:720/:829`, remove `:913`,
  fold_from_root `:1067`, spend gates `:1193/:1216`, readers `:1343/:1396/:1425`,
  scanners `:1552/:1627`, callbacks `:219-354`, `Element` `:460-488`, `Link`
  `:197-203`, split-quote `:36-40`, nonce `:495-497`, mint-policy framing
  `:386-402`, spend gate `:1197`, builtins `:1498-1512`, singular dep `:102`.
- **Posture adjudication (PAS-19 — "review sets the posture")**: I confirm the
  bare-accept documented-fail-open posture. With zero expressible legs there is
  no rung-(a) subset to spell; rung (b) fail-closed would require a sanctioned
  unsatisfiable guard, and none exists without fabricating a literal or mint
  accessor (A7/PAS-11) — fabricating a guard would be worse than the recorded
  deviation. The LIMITATIONS net-relation sentence PAS-19 demands is present
  (`LIMITATIONS.md:37`): strictly weaker (strict superset) against any consumer
  composition, neither stronger nor weaker against the module itself (which
  defines no acceptance relation), "a recorded deviation, not a silence". This
  matches the accepted same-repo precedent CU-086 (W1, shell-4 bare accept,
  identical disclosure language, `CU-086-parameter-validation.pascard:26-31`)
  and the accepted pilot CU-084 disposition cited by the style guide itself.

## Part 2 — Surface legality (class 2, blocking): PASS

The artifact uses exactly five sanctioned constructs, all in the route
register: `(** … *)` header comment (PAS-02), `program LinkedList;`, `params
Context`, `begin`/`accept`/`end.` — byte-for-byte the FC00 exemplar shape
(`examples/family/contracts/FC00-always-accept/pascard/port.pascard:1-5`). This
is PAS-17 shell 1 (clauseless route register: NO era clause, NO purpose clause,
purpose in the provenance header only) — one of the four pinned shells, with
accepted pilot DO examples CU-005/CU-017 (PAS-17(1), style guide `:436-441`).
No invented syntax, no dossier-only forms, no cross-language leakage, no
era-pragma + mint-forms composition (the wave's known grammar failure is
unreachable here: the file has no `plutus v3` and no FC04 mint forms).

## Part 3 — Idiomaticity (class 3, quality): PASS

- Reads exactly like the canonical FC00 always-accept program; program name
  `LinkedList` is the unit slug in PascalCase per PAS-14.
- Provenance header is the FC05/FC06 `(** … *)` campaign form with all A1
  fields (see Part 5).
- Lane id `w4-cu-0088-pascard` follows the established campaign convention
  (accepted W1 same-repo precedent `w1-cu-0086-pascard`,
  `CU-086-parameter-validation.pascard:48`; W4 siblings `w4-cu-0085/0087`), not
  the style guide's literal `wave-<unit-slug>-pascard` spelling — consistent
  with accepted practice since W1, so no deviation finding against this
  artifact (the wording drift is controller business, noted for the record).
- Purpose-token choice `spending/minting` (vs CU-085's `none`) is disclosed
  with named alternatives in LIMITATIONS (`:42`) and matches the source's own
  spend/mint split (`:33-40`); sibling karda took the same dual token.

## Part 4 — Honesty (class 4, blocking): PASS

Every testable claim in SOURCE.md and the pascard sections of LIMITATIONS.md /
VERIFICATION.md was audited; none failed:

- "library module, not a validator" — true (my full read; no `validator`
  keyword).
- "13 exported helpers plus internal scanners" — arithmetically correct:
  18 `pub fn`s = 13 operation/reader helpers + 3 `run_*_with` finalizers
  (covered by the PAS-15(7) entry `:28`) + 2 scanners (named `:31`).
- Every PAS-15 citation matches the style guide's actual numbered list
  (checked item by item, Part 1).
- The header's "no evidenced accessor exposes the transaction's inputs,
  outputs, or mint value (the CU-087 same-repo precedent)" — verified true
  against my accessor inventory; CU-087 provenance (same repo/pin) verified
  from its SOURCE.md.
- Same-repo claims for CU-084/085/086/087 verified from their SOURCE.md files
  (all `Anastasia-Labs/aiken-design-patterns`; CU-085/087 at the same pin).
- VERIFICATION.md pascard entry (exit 0 / parsed-clean / `name: LinkedList`)
  — reproduced exactly (Part 6).
- The one soft spot — the header calling CU-085/CU-087 "precedents" when they
  are same-wave siblings still reviewer-queued — is explicitly corrected
  inside LIMITATIONS (`:42`: "CU-085/CU-087 are same-wave W4 siblings
  (reviewer queued), not accepted prior-wave artifacts; where this artifact
  goes beyond accepted W1/pilot precedent (CU-084/086/061) it follows CU-085's
  written rationale"). The controlling record is honest; see Observation 1.
- No overstated fidelity anywhere: the artifact claims the *empty* expressible
  subset and states the strict-superset weakness three times (header `:77-87`,
  LIMITATIONS `:37`).

## Part 5 — License/provenance (class 5, blocking): PASS

Header carries all required fields, all verified: `unit-id: CU-088-linked-list`
(`:89`), `corpus-row: CC-0088` (`:90`, matches the corpus row), `source-repo/
source-commit/source-path/source-sha256` (`:91-94`, sha256 re-verified against
the pinned file this session), `license: MIT` (`:95`, matches the corpus row's
MIT — no GPL/AGPL hygiene issue), `base-commit: 2c2700dcc…` (`:97`, matches the
campaign pin), `date: 2026-09-28` (`:98`), `lane: w4-cu-0088-pascard` (`:99`),
`reviewer: queued` (`:100`). This is round 1, so `queued` is the correct
reviewer value per the rubric (queued-plus-reviewer-id is only for artifacts
already through an earlier round). SOURCE.md mirrors the same provenance
(`SOURCE.md:3-12`) and correctly quotes the artifact's purpose token.

## Part 6 — Parse evidence (class 6, blocking): PASS

Reproduced the ask's exact command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.pascard
name: LinkedList
params: [Context]
body: [accept]
EXIT=0
```

Exit 0, first diagnostic line `name: LinkedList` — exactly what VERIFICATION.md
records (`VERIFICATION.md:18-21`, mechanical state `parsed-clean`). VERIFICATION.md
also states the law correctly (`:5-7`): nonzero exits are recorded evidence,
parsed-clean artifacts get their A3 sanction from the reviewer.

**A6 determination:** a6_confirmed = **true** — every form the artifact uses is
authority-sanctioned (FC00/PAS-17 shell 1, Part 2), and there is no parse
failure to reproduce: the route accepts the artifact (exit 0). Plain ACCEPT;
accepted-pending-route is not needed.

## Observations (non-blocking, no action required)

1. **Header wording "the CU-085 same-repo precedent" / "CU-084/CU-086/CU-087
   took `purpose spending`"** (`.pascard:38-39`): CU-085 and CU-087 are W4
   siblings that were reviewer-queued when this was written, so "precedent" is
   anticipatory. The factual content is accurate (CU-085 is indeed clauseless
   shell 1 with a purpose-less library header; CU-087 indeed carries
   `purpose: spending` — both verified this session), and LIMITATIONS `:42`
   discloses the queued status explicitly. Recording only; if a future round
   touches the header anyway, "same-wave sibling" would be the precise word.
2. **`singular_utxo_indexer` attributed to "the separate CU-087 unit"**
   (`.pascard:74`): CU-087's pinned path is `multi-utxo-indexer.ak`;
   `singular-utxo-indexer.ak` is its base module in the same repo (both files
   verified present at the pin). The substantive point — the dependency is
   outside this row's pinned source path and is not translated here — is sound.
3. **Reviewer-field parenthetical** (`reviewer: queued (a senior review is
   pending; you never self-accept)`, `.pascard:100`): accepted artifacts
   (CU-086 `:49`, CU-084) carry the bare `queued`. The parenthetical does not
   fill or imply any reviewer identity, so the A11/A12 prohibition
   (never self-fill) is honored; W4 sibling CU-085 uses the same spelling.
   Cosmetic only.

## Checks run (all this session, from the repo root)

1. `shasum -a 256` on the artifact → `20682fae…d47e` (matches ask) and on the
   corpus source → `987a6811…f095` (matches ask).
2. Read the corpus source `linked-list.ak` IN FULL (2023 lines).
3. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md IN FULL.
4. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/…/
   CU-088-linked-list.pascard` → exit 0, `name: LinkedList` (above).
5. Grepped all 12 FC00–FC07 pascard examples + the locked fixture for every
   `Context.*` accessor (inventory in Part 1).
6. Read the style guide `sections/pascard.md` IN FULL; checked each cited
   PAS-nn rule (01–21) against the artifact.
7. Read the locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard`
   and `FC00-always-accept/pascard/port.pascard`; verified the locked
   fixture's sha256 matches the style-guide pin `3a8ae2ce…`.
8. Verified same-repo/pin claims via CU-085/086/087/088 SOURCE.md; verified
   CU-085's clauseless shell-1 shape and CU-087's `purpose: spending` by
   reading those sibling artifacts; verified CU-086 (accepted W1 precedent)
   shell-4 shape, purpose, lane id, and disclosure language.
9. `ls` of pinned repo lib: `linked-list.ak`, `multi-utxo-indexer.ak`,
   `singular-utxo-indexer.ak` all present.

## What I did NOT check

- The sibling-language artifacts (cabol/adabasic/karda/cardalog) of this unit
  beyond provenance and the purpose tokens quoted above — they have their own
  reviewers; per-language reconciliation is controller-owned (PAS-20).
- The campaign ledgers (coverage.jsonl / review-log.jsonl / units.jsonl /
  campaign.lock.json / STATUS.md) were not found at the campaign root during
  this session and were not searched further — nothing in this verdict depends
  on them; lane-id and reviewer-field conventions were established from the
  artifacts themselves.
- No corpus code was executed; no files outside this dossier were modified;
  no dune/make builds were run (the parse used the prebuilt
  `_build/install/default/bin/pascard`, which was present and current enough
  to reproduce VERIFICATION.md's record exactly).
