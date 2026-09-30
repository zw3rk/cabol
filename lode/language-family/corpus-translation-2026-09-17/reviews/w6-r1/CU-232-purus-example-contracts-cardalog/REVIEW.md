# REVIEW — CU-232-purus-example-contracts × CardaLog (W6 round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero scored findings in all six rubric
classes. Both A6 limbs hold: (a) every locked-surface form the artifact uses is
sanctioned by the byte-locked fixture, the Phase 8 authority (LD-D1–LD-D4), or the
CardaLog style guide (CLG-01…CLG-19) — verified form-by-form in §2; and (b) the route
rejection is reproduced by me byte-for-byte (§6) and is logged in `VERIFICATION.md`.
The rejection stems from the sanctioned locked `module/2` export-list `[` — the same
rejection class the locked fixture itself suffers on today's pre-lock route (fixture
baseline `1:33: invalid character '['`, style guide read-first item 1) — so per the
verdict law the artifact is to be recorded **accepted-pending-route** (route rejects;
A6 confirmed). Two advisory items below (§7) are controller-side companion-prose
conventions; neither requires an artifact change and neither consumes a revise round.
No class-4 (honesty) trigger fires; no class-1/2/3/5/6 finding exists.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.clog` — 121 lines (`wc -l`; file ends `Key).\n` per `od -c` on the last 20 bytes, check 8), sha256 `60972973ac96c11190c7ce6ab50db698fad378f2997fdf5ca101899b4ca198fc` (my `shasum -a 256`, check 1) = the hash the ask names. Read in full. Unmodified since authoring: `git log --oneline -- <unit dir>` → only `7f29d5d56` ("campaign(w6): author 65 Marlowe/formal artifacts"); `git status --porcelain <unit dir>` clean (check 2).
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/mlabs-haskell/purus/f4d50126eccc/tests/purus/passing/CoreFn/Validator/Validator.purs` — 54 lines, sha256 `c11d93549ec4e9e8d35df314b1d9a4bbf4b228f703a44e1f4e35dea84ab80b7d` (my `shasum -a 256`, check 1) = the expected hash in the ask = artifact header `source-sha256` (artifact:6) = `SOURCE.md:9`. **Read in full** (§1 trace). Corpus read and hashed only — never executed, never written.
- **Companions audited, none credited as proof:** `SOURCE.md`, `LIMITATIONS.md`
  (cardalog section :52-60 audited; sibling-language sections read as context only),
  `VERIFICATION.md` (cardalog section :37-42) — all read in full; every testable
  claim re-verified independently (§4).
- **Style authorities read:** `sections/cardalog.md` (CLG-01…CLG-19, in full); the
  byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (20 lines,
  in full); the Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  at the LD-D3/LD-D4 sections (summary table :154-155; detail :815-880, extracted and
  read verbatim, checks 9-10); product grammar cross-checks `src/cardalog/syntax.mli`
  (type_name/mode/determinism vocabulary) and `src/cardalog/checked.mli:140-143`
  (pkh decoder contract) read directly (check 11). FC00–FC07 canonical cardalog
  examples were consulted through the style guide's verbatim quotations of the
  line-relevant forms (FC03 port.clog:8-10 literal discipline, FC05 dispatch header
  idiom).
- **Precedent verified:** `CU-148-plutus-apps-use-case-pubkey.clog` (pilot) read in
  full — the artifact the CU-232 header names as its placeholder shape — and its
  pilot-r1 review dossier
  `reviews/pilot-r1/CU-148-plutus-apps-use-case-pubkey-cardalog/REVIEW.md` read:
  verdict ACCEPT, a6_confirmed true, accepted-pending-route. CU-232's directive set,
  `pub_key/1` declarations, 56-zero placeholder, head shape and body are structurally
  identical to that accepted artifact.
- **Rubric:** `reviews/../REVIEW-RUBRIC.md` read in full (six classes, verdict law,
  A6 caveat §5).

## Reviewer identity

- Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), **fresh context**,
  reasoning **max**; date **2026-09-30**. Review provider per the user's 2026-09-28
  fourth substitution direction (after the Kimi allowance was exhausted), recorded in
  CLAUDE.md; W6 review round 1 (campaign plan T-21). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (per ask; = artifact header :9 =
  `SOURCE.md:11`). Reviewer is not the author (plan I-6/L-5).
- **Bias control (plan §9):** the translator's self-report is not in the repo and was
  neither requested nor reconstructed. `SOURCE.md`/`LIMITATIONS.md` were treated as
  controller-assembled claims under audit; none was credited as proof — every load-
  bearing one was re-verified against the source file, the authorities, the corpus
  snapshot, and my own command runs (§4).
- **Writes:** only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No campaign
  ledger, no `src/`, `test/`, `examples/`, `Makefile`, coverage/readiness/migration
  file was created, modified, or staged; git used read-only. The artifact and every
  file under `examples/corpus-idiomatic/` are unmodified. **No `dune build`, no
  `make`** — the route binary was used as-found; no corpus code executed.

## 1. Class 1 — Fidelity (blocking): **PASS**

`Validator.purs` read in full; its complete on-chain content is one signer leg. Every
policy-bearing element traced:

| Source element | Artifact trace | Recorded? |
|---|---|---|
| `equalsPKH (PubKeyHash bs1) (PubKeyHash bs2) = Builtin.equalsByteString bs1 bs2` (purs:39-40) | subsumed by typed key unification inside `tx_signer/2` membership | header :54-57 ("equalsByteString payload equality (purs:40) subsumed by typed key unification"); LIMITATIONS:55 |
| `validateIfSignedBy pkh _ _ cxtData = anyList (equalsPKH pkh) signatories` (purs:42-48): `Prim.deserializeScriptContext` (:45), `ScriptContext`/`TxInfo` destructuring (:46-47), `info.signatories` (:48) | `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` head pattern + `tx_signer(TxInfo, Key)` (artifact:115-121) | header :57-62, :69-71; LIMITATIONS:55 |
| `anyList` membership operator (purs:43) — accepts iff ≥1 signatory matches; empty set ⇒ False | `tx_signer/2` under `:- traversal_bound(tx_signer/2, signatories_of(1)).` (artifact:100,121) — no solution ⇒ clause failure | header :51-56; bound declared per CLG-13 |
| datum/redeemer positional ignores (`_ _`, purs:43 — `validate = validateIfSignedBy pkh` partially applied over datum, redeemer, context) | named ignores `_Redeemer`, `_Datum` (artifact:117-118); schema still checks both positions (LD-D1) | header :57-62 |
| the single policy literal `pkh = PubKeyHash (Builtin.encodeUtf8 "woop")` (purs:53) | `pub_key(pkh('000…0'))` 56-zero instantiation placeholder; the source's own bytes `776f6f70` recorded in header and comment, never rewritten into the artifact | header :32-49, :102-104; LIMITATIONS:54 — verified true (§4) |
| commented-out sketch block (purs:6-38: `not`, `foo`/`go`, `aTest`/`go`) | untranslated — every line of it is a `--` comment in the source (my read of purs:6-38); inactive, no on-chain counterpart | header :71-74; LIMITATIONS:56 |
| module/import scaffolding (purs:1-3) | language plumbing → `:- module/2` + `use_module(cardano_plutus_v3)` | non-policy; no limitation needed |

- **No silent simplification:** every deviation and gap above is recorded in the
  header and/or LIMITATIONS; nothing policy-bearing is dropped. The clause body
  `pub_key(Key), tx_signer(TxInfo, Key).` is exactly the source's accept condition
  modulo the disclosed key instantiation.
- **Purpose preserved (A9):** spending, inferred from the three-positional
  `BuiltinData` (datum, redeemer, context) validator shape — the source names no
  purpose; disclosed at header :27-30 and `SOURCE.md:44` (the CU-148 posture). A
  non-Spending purpose is ordinary clause failure of the `spending_script/2` head
  (CLG-03/LD-D1). No purpose swap.
- **Subject selection (CLG-18):** the row is an Example collection whose pinned file
  is `Validator.purs`; the artifact's claim "the pinned file is the row's whole
  subject … (directory holds only that file beside build output)" (header :16-17) is
  **true** — my `ls` of `tests/purus/passing/CoreFn/Validator/` shows exactly
  `Validator.purs` + `output/` (check 6). The source *is* an on-chain validator, so
  no contract-free-row subject choice arises; nothing dropped.
- **Net acceptance relation (CLG-17):** stated at header :77-85 — "neither weaker nor
  stronger modulo the disclosed placeholder key". Verified by reasoning over both
  accept sets: source accepts iff the signatory set contains the 4-byte value
  `776f6f70`; artifact accepts iff it contains the 28-byte zero key; the two accept
  sets are disjoint (neither contains the other), and both are empty over real-ledger
  inputs. Fail-closed on a missing signature in both (no `tx_signer` solution ⇒ no
  clause solution). The claim is honest.

## 2. Class 2 — Surface legality (blocking): **PASS**

Route behavior is not the legality test (ask; style guide read-first item 1); every
form judged by sanction:

| Form (artifact line) | Sanction |
|---|---|
| `:- module(cu232_purus_example_contracts, [signed_spend/1]).` (:95) | fixture:1 shape; module name = unit's lowercase snake identifier (CLG-02) |
| `:- use_module(cardano_plutus_v3).` (:96) | fixture:2; no datum module — justified: the source defines no datum schema (CU-148 accepted precedent, identical omission) |
| `:- plutus(v3).` `:- export_validator(signed_spend/1).` `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:98-100) | fixture:5-7 verbatim; bound is the one relation the clause walks (CLG-13) |
| `:- predicate(pub_key/1).` `:- argument(pub_key/1, 1, payment_key_hash, out).` `:- determinism(pub_key/1, semidet).` (:105-107) | LD-D3 sanctioned supplemental directives (authority :815-844 "Use Prolog-shaped directives", never Mercury); vocabulary confirmed in the product grammar `src/cardalog/syntax.mli` (`type_name = … Named of string`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet`, my read). Mode `out` matches the call site (`pub_key(Key)` with `Key` unbound, grounds `Key` before it flows into `tx_signer/2` — no unbound input); `semidet` is truthful for a single fact. CLG-12's LIMITATIONS note is present (LIMITATIONS:57) |
| `pub_key(pkh('000…0')).` (:109-111) | LD-D4 typed constant (authority :845+; the `beneficiary(pkh('…'))` DO shape); **exactly 56 hex digits** (my awk count, check 4) = the only well-formed shape per `src/cardalog/checked.mli:140-143` ("exact 56 hex characters → 28 bytes … Any other shape is Error"). Free-atom identities (the rejected form) not used |
| nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:115-119) | fixture:10-17 shape (CLG-04); named ignores per CLG-05/LD-D1, never rebound, no policy data bound to an underscore. The datum-slot ignore is CU-148:83 / CU-019:90 accepted precedent |
| body `pub_key(Key), tx_signer(TxInfo, Key).` (:120-121) | CLG-06 imported relation only (not re-declared locally, no manual TxInfo scan); LD-D4 DO shape — the fact is *called*, its value flows ground into the relation; conjunction-only clause |
| comments | percent-only (CLG-01): my grep outside `%` lines found **zero** `/* */`, `#`, `//`, `;`, `->`, `!`, `once(`, `findall(`, `forall(`, `\+`; zero non-ASCII bytes in the file (checks 7-8) |

A7: no host-language code, no embedded UPLC, no pseudo-imports, no expected-answer
tables. A3: no cross-language leakage (no PasCard `PaymentKeyHash('…')`, BASIC
`DIM … AS`, COBOL `PIC … USAGE`, q bracket application). Directive inventory is
exactly the 8 sanctioned lines (my `grep -n '^:- '`, check 8). The artifact does not
weaken locked forms to satisfy the pre-lock route.

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads like the locked fixture and the canonical examples: exact directive skeleton
order, one policy clause with the complete outer V3 path in the head, the constant-
fact idiom for the key, policy-descriptive snake_case names (`signed_spend`, `pub_key`),
meaningful uppercase variables (`TxInfo`, `Key`), one `%` comment per lead-in. It is
structurally line-for-line the CU-148 accepted-pending-route artifact — the
campaign's canonical signer-check CardaLog rendering — with the same 56-zero
placeholder discipline and the same explanatory header register. No non-idiomatic-
but-legal construct to rewrite; no CLG rule cited against any construct.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim audited:

1. **source sha256** `c11d…80b7d` — TRUE (my `shasum -a 256`, check 1).
2. **`encodeUtf8 "woop"` = 4 bytes `776f6f70`** — TRUE: `printf 'woop' \| xxd -p` →
   `776f6f70`; `printf 'woop' \| wc -c` → `4` (check 3). The header's "verified this
   session" note matches reality.
3. **"pkh/1 validates exactly 56 hexadecimal characters" (LD-D4)** — TRUE verbatim
   in the authority (:845+) and in the product decoder `src/cardalog/checked.mli:140-143`
   (check 11). Therefore "no faithful literal exists on this surface" is product-
   true: the 4-byte source key cannot occupy `pkh/1`, and the artifact neither pads
   nor fabricates an identity (CLG-19.3's concern) — it uses the disclosed all-zero
   instantiation placeholder and records the source bytes in prose.
4. **"the CU-148 cardalog instantiation-placeholder shape"** — TRUE: CU-148's
   artifact read in full; identical `pub_key/1` directive triple, identical 56-zero
   `pkh` fact, identical head/body; and CU-148's pilot-r1 review is ACCEPT with
   a6_confirmed true (dossier read, check 12). The precedent invoked exists and was
   accepted.
5. **"the pinned file is the row's whole subject … directory holds only that file
   beside build output"** — TRUE (my `ls`, check 6).
6. **"Wave W6 (T-19 selection: waves/W6-selection.md)"** — TRUE: `waves/W6-selection.md:43`
   rows `232 \| CU-232-purus-example-contracts \| CC-0232 Purus example contracts \|
   BSD-3-Clause` (check 13).
7. **License BSD-3-Clause** — TRUE: the pinned snapshot's `LICENSE` carries the
   standard 3-clause BSD "Redistribution and use…" text (check 14); matches ask,
   `SOURCE.md:10`, W6-selection. Permissive; no GPL/AGPL user-decision gate.
8. **VERIFICATION.md cardalog data** — TRUE: command/exit/diagnostic reproduced
   byte-for-byte (§6).
9. **Net acceptance relation** (header :77-85) — verified honest (§1).
10. **"the translation is complete"** (header :75) — scoped in context to the
    on-chain policy ("None of these is disqualifying" refers to the recorded gaps);
    true: the source's only on-chain content is the signer check, which is fully
    rendered modulo the disclosed key instantiation.

No overstated fidelity claim, no missing policy limitation, no fake verification
data. The cardalog section's uncertainty note (LIMITATIONS:60) candidly discloses the
sibling-lane posture split and the lane-id spelling choice.

## 5. Class 5 — License/provenance (blocking): **PASS**

A1 header fields all present and correct (artifact :1-12, verified against the ask,
the corpus snapshot, and `waves/W6-selection.md`): unit-id :1, corpus-row CC-0232 :2,
source-repo :3, source-commit :4, source-path :5, source-sha256 :6 (my hash),
license BSD-3-Clause :7, purpose spending :8, base-commit :9, date 2026-09-30 :10,
lane `w6-cu-232-cardalog` :11, reviewer `queued` :12. `SOURCE.md` mirrors every
field. `reviewer: queued` is **correct** — this is the artifact's first review round
(the ask states W6 r1; the field must read queued-plus-reviewer-id only on artifacts
already through an earlier round); the parenthetical gloss matches the W6 batch
convention (10 of 13 W6 cardalog headers spell it identically, my census, check 15).
Lane id matches the dominant accepted wave convention (`w<N>-cu-<unit>-cardalog`,
115 of 117 wave cardalog artifacts; the two `wave-<slug>-cardalog` spellings are the
outliers), disclosed at LIMITATIONS:60.

## 6. Class 6 — Parse evidence (blocking): **PASS** — A6 confirmed

`VERIFICATION.md:37-42` records command `dune exec cardalog -- check <artifact>`
(executed via `_build/install/default/bin/cardalog`, snapshot copy), exit 1,
mechanical state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: <path>:95:42-95:42: inva`.

**My reproduction** (check 5), run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-232-purus-example-contracts/CU-232-purus-example-contracts.clog:95:42-95:42: invalid character '['
exit=1
```

Identical location (95:42) and diagnostic; the recorded `inva` is a truncation of
`invalid character '['`. Column 42 of line 95 is the module export-list `[` (my
`cut -c40-45` → `, [sig`), i.e. the rejection fires on the **fixture-sanctioned**
`module/2` form itself — the same rejection class as the locked fixture's own
baseline (style guide read-first item 1: fixture rejected at `1:33` with
`invalid character '['`). Evidence, not a defect; the artifact is not weakened to
the pre-lock surface. Binary was present and runnable as-found; no build was needed
or run.

**A6 determination:** (a) every locked-surface form sanctioned (§2) **and** (b) the
parse failure reproduced and logged → **a6_confirmed = true**; per the verdict law
the artifact records **accepted-pending-route**.

## 7. Advisory items (non-blocking, no revise round)

- **A-1 (controller-side prose):** CLG-17's letter places the net-acceptance-relation
  sentence in the LIMITATIONS *language section*; CU-232 states it fully in the
  artifact header (:77-85) but the LIMITATIONS cardalog section (:52-60) does not
  repeat it. This is the accepted CU-148 precedent exactly (its LIMITATIONS cardalog
  section likewise lacks the sentence; its r1 ACCEPT treated the analogous
  companion-prose gap as advisory), and 18 units campaign-wide share the placement.
  The controller may add the one-line sentence to the LIMITATIONS cardalog section at
  integration; no artifact change.
- **A-2 (informational):** the header's long-form reviewer gloss
  `queued (a senior review is pending; you never self-accept)` is the W6 batch
  convention (10/13 W6 cardalog artifacts) though the pilot used bare `queued`; the
  field still correctly reads `queued` for round 1. No action.

## 8. Checks run (all executed this session, from the repo root)

1. `shasum -a 256 <artifact> <corpus Validator.purs>` → `60972973…98fc` / `c11d9354…80b7d` — both = the ask's expected hashes.
2. `git log --oneline -3 -- <unit dir>` → `7f29d5d56` only; `git status --porcelain <unit dir>` → empty.
3. `printf 'woop' \| xxd -p` → `776f6f70`; `printf 'woop' \| wc -c` → `4`.
4. `awk` hex-length of artifact :110 → 56.
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE … :95:42-95:42: invalid character '['` (§6).
6. `ls` of corpus `…/CoreFn/Validator/` and `…/CoreFn/` → Validator dir holds only `Validator.purs` + `output`.
7. non-ASCII scan of artifact → zero hits.
8. `wc -l` (121); `grep -n '^:- '` (exactly 8 sanctioned directives); foreign-form/control scan outside `%` comments → zero hits; `tail -c 20 \| od -c` → `…Key).\n`.
9. Phase 8 authority LD-D3 section extracted (:815-844) and read.
10. Phase 8 authority LD-D4 section extracted (:845+) and read.
11. `sed -n '20,40p' src/cardalog/syntax.mli`; `sed -n '136,148p' src/cardalog/checked.mli` — directive vocabulary and 56-hex decoder contract confirmed.
12. `CU-148-…clog` read in full; `reviews/pilot-r1/CU-148-…-cardalog/REVIEW.md` read (ACCEPT, a6_confirmed true); CU-019 `.clog` read (CLG-19.3 context).
13. `grep -n 'CC-0232\|CU-232' waves/W6-selection.md` → :26, :43.
14. purus snapshot `LICENSE` read — 3-clause BSD text.
15. Lane/reviewer-field censuses over all 127 cardalog artifacts (`grep -rh '^% lane:'`, `grep -m1 '^% reviewer:'` over the 2026-09-30 batch).

## 9. What I did NOT check

- No `dune build`, no `make`, no compiler other than the as-found
  `_build/install/default/bin/cardalog check` the ask names; no other route
  (`parse`, other languages) was run — the sibling-language artifacts of this unit
  are out of scope for this dossier and were read only as prose context.
- No corpus code executed (corpus read/hashed/listed only); no file under the corpus
  root written.
- The campaign ledgers (`campaign.lock.json`, `coverage.jsonl`, `units.jsonl`,
  `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md`) were neither located nor
  read — not needed for this verdict (the ask supplies the W6-r1/queued status); the
  CU-148 verdict cited as precedent comes from its review dossier, which I did read.
- The Phase 8 authority was read at the CardaLog-relevant sections, not end-to-end;
  FC00–FC07 cardalog sources were consulted via the style guide's verbatim quotations
  rather than re-printed in full.
- The translation's runtime behavior was not executed (no locked-route engine exists
  at the base commit — that is the accepted-pending-route posture itself); fidelity
  was judged by reading, as the rubric and A6 caveat direct.
