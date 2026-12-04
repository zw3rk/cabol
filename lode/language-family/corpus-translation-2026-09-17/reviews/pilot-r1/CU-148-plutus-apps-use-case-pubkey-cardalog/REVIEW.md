# REVIEW — CU-148-plutus-apps-use-case-pubkey × CardaLog (pilot round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero scored findings in all six rubric
classes. Both A6 limbs of rubric §5 hold: (a) every locked-surface form the artifact
uses is sanctioned by the byte-locked fixture, the Phase 8 authority (LD-D1–LD-D4,
FAM-2), or the CardaLog style guide (CLG-01…CLG-15) — verified form-by-form in §2;
and (b) the route rejection is reproduced by me byte-for-byte and logged in
`VERIFICATION.md` (§6). The rejection stems from the *sanctioned* locked `module/2`
export-list form (the locked fixture rejects identically at `1:33`, HARNESS.md:74), so
per the verdict law the artifact is to be recorded **accepted-pending-route** (route
rejects; A6 confirmed; re-verify at the wave integration gate). Three advisory items
(A-1…A-3, §8) are controller-side companion-prose/ledger items; **none requires an
artifact change and none consumes a revise round**. No class-4 (honesty) trigger fires,
so REJECT is not in question; no class-1/2/3/5/6 finding exists, so no REVISE is
warranted.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.clog` — 86 lines (`wc -l`; file ends `).\n` per `od -c`), sha256 `699f82c70de184f24c73f55716222c9d340186345e4076269abcf499da68fa9b` (my `shasum -a 256`, §7 check 1) = the hash the ask names = `coverage.jsonl:43` `artifact_sha256`. Read in full. Unmodified since authoring: `git log --oneline -- <unit dir>` → only `be17e1b92`.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/PubKey.hs` — 133 lines (`wc -l` 132 + unterminated final line), sha256 `c16a63c3bf74d3ac33205456e7a37bc7b8a2ec4af7e1b7b4abb0c4fe35f08188` (my `shasum -a 256`, §7 check 1) = the expected hash in the ask = artifact header `source-sha256` (artifact:6) = `SOURCE.md:9` = `catalogue-map.jsonl:148` = `units.jsonl:97` = corpus manifest `contract-files.jsonl:11036` (CF-0011036, which also pins commit `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` and lists CC-0148 among the file's contract ids). **Read in full** (§1 trace). Corpus was read and hashed only, **never executed, never written**.
- **Companions audited, none credited as proof:** `SOURCE.md`, `LIMITATIONS.md` (cardalog section :28-38; sibling-language sections read as context only), `VERIFICATION.md` — all read in full this session; every testable claim re-verified independently (§4).
- **Style authorities read:** `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-15, in full), the byte-locked exemplar `test/family/locked_fc01/family_vesting_claim.clog` (20 lines read in full; sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` — my `shasum`, §7 check 5 — = `campaign.lock.json` `locked_fixture_digests.family_vesting_claim.clog` = `test/family/locked_fc01/manifest.json:21` = `sections/cardalog.md:8`), the Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (§`cardalog` LD-D1–LD-D4 detail and the FAM-2 CardaLog row extracted and read verbatim, §7 check 7), and the canonical FC00–FC07 CardaLog examples (all 15 `.clog` printed; FC03/FC04/FC05-dispatch line-relevant for literal discipline and header idiom).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`, read in full. Plan §8 checklist A1–A12 read (`sed -n '260,310p' …plan`).
- **Sibling/precedent material (context only, never authority):** CU-029 unit artifact + its `LIMITATIONS.md` cardalog section (to verify the artifact's "recorded CU-029 disposition" claim, §4) and the in-flight pilot-r1 `CU-029-…-cardalog/REVIEW.md` (round-consistency context; every fact I rely on I re-verified myself).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), **fresh context**, reasoning **xhigh**; date **2026-09-22** (per ask; session executed 2026-09-23 local). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present (`git cat-file -t` → `commit`) and equal to `campaign.lock.json:campaign_base_commit` and `coverage.jsonl:43` `baseline_pin`. Repo HEAD at review time `be17e1b922700e86446c72d18dab1e38dbaa5990`, branch `integration/corpus-idiomatic-translation-20260917` (not switched).
- **Pilot review round 1** (campaign plan T-14). Reviewer is not the author (plan I-6/L-5): `review-log.jsonl` (5 lines) contains **no CU-148 entry**, and `coverage.jsonl:43` reads `"review": "queued (pilot round 1)"`, so this is the artifact's first review round and its `reviewer: queued` header field is correct (ask class-5 rule; §5 below).
- **Bias control (plan §9):** the translator's self-report is not in the repo and was **not requested or reconstructed**. `SOURCE.md`/`LIMITATIONS.md` were assembled by the controller from that self-report; every testable claim in them was audited against the source file, the authorities, the ledgers, the corpus manifest, the sibling CU-029 record, and my own command runs, and **none was credited as proof** (§4).
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-148-plutus-apps-use-case-pubkey-cardalog/`: `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified, or staged — ledgers were **read only**. No `src/`, `test/`, `examples/`, `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, migration-dossier, or `locked-surface-migration-2026-09-14/` file was touched (the pre-existing ` M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`, `?? .zcode/`, `?? …/reviews/pilot-r1/` in the session-start `git status` predate this review and were not modified by me; re-checked after writing, §7 check 15). The artifact and every file under `examples/corpus-idiomatic/` are unmodified. **No `dune build`, no `make`** — the route binary was used as-found.

---

## 1. Class 1 — Fidelity (blocking): **PASS**

The source is 133 lines; I read it in full and traced every construct. Its **entire
on-chain content** is `mkValidator` (PubKey.hs:38-39), the validator type instances
(:43-45), and the compile-time `typedValidator` machinery (:47-52); everything else is
off-chain `Contract`-monad code. "Recorded" = an entry exists in the cardalog section of
`LIMITATIONS.md` (:28-38) and/or the artifact header (:14-59), which the controller-assembled LIMITATIONS mirrors.

| Source construct | Source line(s) | In artifact | Recorded |
|---|---|---|---|
| `mkValidator pk' _ _ p = V2.txSignedBy (V2.scriptContextTxInfo p) (unPaymentPubKeyHash pk')` — the **sole** policy conjunct | :38-39 | `pubkey_spend(…) :- pub_key(Key), tx_signer(TxInfo, Key).` (artifact:80-86) — exactly LD-D4's sanctioned `allow/2` shape (`beneficiary(Key), tx_signer(Tx, Key)`): the fact predicate is **called**, not unified (CLG-10's DON'T avoided). Succeeds iff the parameter key is among the transaction signatories — no weakening, strengthening, or inversion; the source has no other branch, literal, or operator | n/a — present |
| Parameter `pk' :: PaymentPubKeyHash`, applied at instantiation (`V2.mkTypedValidatorParam`) | :38, :47-52 | `pub_key/1` constant fact (artifact:70-76) + entry `pubkey_spend/1` (artifact:65). **No key literal exists anywhere in the source** (my full read: the off-chain driver receives `pk` as an argument, :68-75), so the all-zero `pkh/1` value is a **disclosed instantiation placeholder**, not a fabricated source value; per-deployment instantiation preserves the source's distinct-script-per-key property (header:27-33) | `LIMITATIONS.md:30` ✓ + header:27-33; the invoked "recorded CU-029 disposition" **exists**: CU-029 artifact:21-26 + CU-029 `LIMITATIONS.md` cardalog :29 (§7 check 6) |
| Datum and redeemer typed `()`, pattern-ignored (`_ _`) | :38-39, :44-45 | named ignores `_Redeemer`, `_Datum` (artifact:82-83); schema still validates the position (LD-D1: "None of these forms bypasses validation of its enclosing schema"); mirrors the source's own `_` patterns | `LIMITATIONS.md:35` ✓ + header:40-48 |
| Spending purpose (typed spending validator; lock via `mustPayToTheScriptWithDatumInTx ()`) | :43-52, :79 | head constructor `spending_script/2` (artifact:83) + header `purpose: spending` (:8); any other purpose = ordinary clause failure of the head (CLG-03, LD-D1), stated at header:22-25 | n/a — present; catalogue `contract_catalogue.jsonl` CC-0148 `"Script purpose": "Spending"` and `catalogue-map.jsonl:148` agree (**A9 preserved, never swapped**) |
| Off-chain PAB driver `pubKeyContract` (lock/submit/`awaitTxConfirmed`/ref discovery) | :66-116 | not translated | `LIMITATIONS.md:31` ✓ (verified pure off-chain `Contract` monad by my full read) |
| `awaitChainIndexSlot` chain-index sync polling + `Tip` handling + TODO block | :92-132 | not translated | `LIMITATIONS.md:32` ✓ |
| `PubKeyError`/`AsPubKeyError` client error taxonomy | :54-64 | not translated | `LIMITATIONS.md:33` ✓ |
| `mkUntypedValidator`/`mkTypedValidatorParam` compile-time wrapping | :47-52 | not translated | `LIMITATIONS.md:34` ✓ |

The header's claim "the clause below is the complete on-chain translation"
(artifact:54-55) is **true** on my full read: no on-chain construct is left untraced.
**No silent simplification found** (A2).

**Datum-slot variable adjudication (lane uncertainty 2).** The source's validator never
reads the datum, and the off-chain lock always attaches the unit datum (:79) — so a
`_Datum` variable admitting present-or-absent leaves the validator's acceptance
**unchanged** (header:40-48 says exactly this, correctly). The alternative spellings are
unavailable or unfaithful: no code-level `unit` or `nothing` constructor exists in the
fixture or any of the 15 canonical `.clog` (my grep — zero non-comment matches, §7 check
8), so `just(unit)` has no attested constructor (the lane's claim verified), and a
`just(…)` head would invent structure the source does not read. The named-ignore
mechanism is fixture-sanctioned (`_TxOutRef`, fixture:14; CLG-05; LD-D1).

**V2→V3 adjudication.** The source is a legacy **Plutus V2** validator (imports
:33-35; `V2.ScriptContext`/`V2.txSignedBy` :38-39; catalogue row: "Legacy Plutus
stack"). The campaign's locked target surface is V3-pinned (plan:54-55,
`plutus-v3-abi-pin.json`; fixture:2,5 — no V2 surface exists to author to). The sole
policy primitive, signatory membership (`txSignedBy` ≡ `tx_signer/2`), is version-
invariant, and the source validator exhibits no V2-specific behavior; rendering on the
pinned surface is the campaign translation contract, not an artifact-level disposition
choice. Not a fidelity break; see advisory A-3 (an explicit one-liner in LIMITATIONS
would document the version rendering).

## 2. Class 2 — Surface legality (blocking): **PASS**

Route behavior is **not** the legality test (ask; style-guide read-first item 1); every
form was judged by sanction. Form-by-form:

| Form (artifact line) | Sanction |
|---|---|
| `:- module(cu148_plutus_apps_use_case_pubkey, [pubkey_spend/1]).` (:61) | fixture:1 verbatim shape; CLG-02 (module name = the unit's lowercase snake identifier — matches); exactly one `:- module(` (grep count = 1) |
| `:- use_module(cardano_plutus_v3).` (:62) | fixture:2; CLG-15 last row (schema module not yet a resolvable product at base → A6); recorded at `LIMITATIONS.md:36` |
| no datum-module import | source defines no datum schema; inline schema declarations are prohibited (CLG-15); disclosed at header:46-47 ("No datum module is imported: the source defines no datum schema") |
| `:- plutus(v3).` (:64) | fixture:5 |
| `:- export_validator(pubkey_spend/1).` (:65) | fixture:6; CLG-03 (purpose lives in the head, not in an invented `:- purpose/1` — none present); agrees with the module export list; no local `:- predicate` repetition of the entry (LD-D3: the export contract supplies its mode/determinism) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:66) | fixture:7 verbatim; CLG-13; structural bound, not a numeric cap |
| `:- predicate(pub_key/1).` `:- argument(pub_key/1, 1, payment_key_hash, out).` `:- determinism(pub_key/1, semidet).` (:70-72) | LD-D3 verbatim shapes ("Use Prolog-shaped directives", never Mercury); vocabulary confirmed in the published grammar: `src/cardalog/syntax.mli:23-36` (`type_name = Integer | String | Named of string`, `mode = In | Out`, `determinism = Det | Semidet | Multi | Nondet`). Mode `out` matches the call pattern (called unbound at :85, grounds `Key`, which flows **ground** into `tx_signer/2` — no unbound input, no arithmetic at all). `semidet` is truthful for a single fact (under-promising; LD-D3's "false determinism" rejection targets over-promising). CLG-12 LIMITATIONS-note status: substance present, dedicated bullet absent → §4 adjudication + advisory A-1 |
| `pub_key(pkh('000…0')).` (:74-76) | LD-D4/FAM-2 typed constant (`pkh('56 hexadecimal digits')` in a typed predicate position; a free atom is the rejected form — not used). **Exactly 56 hex zeros** (my count, §7 check 6) = 28 bytes, matching the product decoder contract `src/cardalog/checked.mli:141-143` ("exact 56 hex characters → 28 bytes") and `pkh : Checked.typ` (`family_ports.mli:57`). Placeholder status disclosed (header:29-33, comment :68-69) |
| nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:80-84) | fixture:10-17 shape (CLG-04: deep patterns in the clause head, nothing else; no invented accessors anywhere); named ignores `_Redeemer`/`_TxOutRef`/`_Datum` per CLG-05/LD-D1, never rebound, no policy data bound to an underscore |
| body `pub_key(Key), tx_signer(TxInfo, Key).` (:85-86) | imported relation only (CLG-06 — `tx_signer/2` not re-declared locally, no manual TxInfo scan); conjunction-only clause — my grep found **no** `->`, `;`, `!`, `once/1`, `findall/3`, `forall/2`, `\+` outside percent comments (CLG-08; LD-D1's bounded ordinary-Prolog form list) |
| comments | percent-only (CLG-01): no `/* */`, `#`, `//`, no q-style brackets (grep, §7 check 8); em dashes inside `%` prose match canonical usage (FC05 dispatch.clog:1); non-ASCII scan found only those comment em dashes |
| whole file | A7: no host-language code, no embedded UPLC, no pseudo-imports, no expected-answer tables; A3: no cross-language leakage (no PasCard `PaymentKeyHash('…')`, BASIC `DIM … AS`, COBOL `PIC … USAGE`, q ``[ `…` ]`` — grep zero hits); directive inventory is exactly the 8 sanctioned lines (grep `':- '`, §7 check 8) |

**Rejection provenance.** The route diagnostic points at `61:46` = the `[` of the locked
`module/2` export list — the same form that makes the locked fixture itself reject at
`1:33` (HARNESS.md:74; style-guide read-first item 1). Since every form in the file is
independently authority-sanctioned (table above), the rejection cannot stem from an
unsanctioned construct.

## 3. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads like the locked fixture, which is the normative entry/boundary
spelling (style-guide read-first item 2 — the FC00–FC07 `.clog` files are pre-lock and
are cited for layout/literal discipline/naming only): same directive skeleton and order
(module → use_module → plutus → export_validator → traversal_bound), same nested-head
layout with aligned arguments, the fixture:9 sentence reused verbatim at header:37-38,
and the technical header modeled on FC05 dispatch.clog:1-3 per CLG-01. Naming is CLG-14
throughout: lowercase snake_case predicates (`pubkey_spend` describes the policy;
`pub_key` the parameter fact), meaningful uppercase variables (`TxInfo`, `Key`),
semantic named ignores, `name/arity` indicators in the export list and directives.
Literal discipline is FC03/FC04-conformant: an exact-length 56-hex typed constant, no
teaching atoms. Helper-fact-before-entry-clause layout matches FC01 refund.clog / FC03
port.clog. No non-idiomatic-but-legal construct found; zero class-3 findings.

## 4. Class 4 — Honesty (blocking): **PASS** — no REJECT trigger; every testable companion claim audited

| Claim (location) | Verification | Result |
|---|---|---|
| Header source-line citations: 13-16 (wallet-recognition comment), 38-39 (mkValidator), 47-52 (typedValidator), 54-64 (PubKeyError), 66-116 (pubKeyContract), 68-75 (pk as driver argument), 79 (unit-datum lock), 118-132 (awaitChainIndexSlot) | my full read of PubKey.hs | all accurate ✓ |
| "no key literal exists anywhere in the source" (header:29-30) | full read + scan: the file contains no hex/key literal; `pk` is a function argument (:68-75) | true ✓ |
| "the clause below is the complete on-chain translation" (header:54-55) | §1 trace: the only on-chain code is :38-52 | true ✓ |
| "the recorded CU-029 disposition" (header:33) | CU-029 artifact:21-26 + CU-029 LIMITATIONS cardalog :29 record the same 56-zero `pkh/1` placeholder disposition (which itself cites the CU-019 lane convention) | exists as claimed ✓ (note: CU-148 says *recorded*, not *reviewed* — accurate at the authoring commit) |
| "a just(unit) spelling has no attested constructor" (LIMITATIONS:38) | grep `unit`/`nothing` over fixture + all 15 canonical `.clog`: zero code-level matches | true ✓ |
| "56-zero" placeholder (header:31, LIMITATIONS:30) | my count: exactly 56 `0` hex chars | true ✓ |
| SOURCE.md provenance block (row, repo, commit, path, sha256, license, base commit, date) | = `catalogue-map.jsonl:148` = `units.jsonl:97` = corpus manifest CF-0011036 = pinned-snapshot LICENSE (Apache-2.0) = my `shasum` of both files = `campaign.lock.json` base | all true ✓ |
| "Provenance verified by lane: yes" (SOURCE.md:31) | **not auditable** — the lane self-report is not in the repo (bias control); the underlying provenance facts are independently true per the row above | facts true; process claim not auditable (§9) |
| VERIFICATION.md cardalog block (:23-28): command, exit 1, state `parse-rejected-route-prelock`, diagnostic `:61:46-61:46: invalid character '['` | **reproduced byte-for-byte** by my own run (§6) | true ✓ |
| LIMITATIONS cardalog items 1-7 | each traced to source lines and artifact lines as tabulated in §1/§2 | complete for the cardalog artifact; no undocumented deviation found ✓ |

**CLG-12 note adjudication (the one documentation judgment call of this review).**
CLG-12 requires that use of the `:- predicate/argument/determinism` supplemental
directive forms (not fixture-attested) be noted in `LIMITATIONS.md`. A dedicated bullet
naming the triple is **absent** — `grep 'LD-D3|CLG-12|directive'` over the artifact and
LIMITATIONS.md returns zero hits (§7 check 8). However the note's *substance* is present
in the same document set: the lane uncertainties state the disposition choices "rest on
sibling precedent rather than locked-fixture attestation" (LIMITATIONS:38), item 7
records the accepted-pending-route/A6 status (:36), the header cites the authority basis
(LD-D4, CLG-10, "LD-D4 allow/2 shape", :30-38), and the invoked CU-029 record itself
notes "LD-D3 directives on a constant fact … no route has parsed them yet
(pending-route)" (CU-029 LIMITATIONS:35). Nothing is concealed or overstated — no reader
could infer fixture attestation for the directives — so this is **not** a scored class-4
finding (the class-4 hooks A2/A10 are satisfied: no silent simplification, LIMITATIONS
exists and is complete on policy deviations). It is recorded as **advisory A-1**: the
controller may add the explicit bullet at integration. This matches the in-round
treatment of the weaker-worded note in the sibling CU-029-cardalog review (its A-4).

No overstated fidelity claim, no missing policy limitation, no fake verification data →
REJECT is not in question.

## 5. Class 5 — License/provenance (blocking): **PASS** (one ledger-spelling advisory, A-2)

- **License (A8):** Apache-2.0 in header:7, SOURCE.md:10, `catalogue-map.jsonl:148`; verified against the pinned snapshot's own `LICENSE` file ("Apache License Version 2.0" — my read). Not GPL/AGPL; no user-decision gate applies.
- **A1 header fields, all present and verified** (artifact:1-12): unit-id :1, corpus-row :2 (CC-0148 ✓ catalogue), source-repo :3, source-commit :4 (✓ manifest CF-0011036), source-path :5, source-sha256 :6 (✓ my hash), license :7, purpose :8 (A9 — ✓ catalogue "Spending"), base-commit :9 (✓ `git cat-file -t` = commit; = campaign.lock), date :10 (2026-09-22 ✓ = coverage row date), lane :11 (`pilot-cc-0148-cardalog`), reviewer :12 (`queued`).
- **`reviewer: queued` is correct.** This is pilot round 1: `review-log.jsonl` (5 lines) contains no CU-148 entry; `coverage.jsonl:43` reads `"review": "queued (pilot round 1)"`. Per the ask, `queued` without a reviewer id is right for an artifact not yet through an earlier review round; the controller fills the field when recording this verdict (A11/A12).
- **Lane spelling (advisory A-2):** the header's `pilot-cc-0148-cardalog` is the batch-wide artifact convention (my census: all ten pilot `.clog` headers read `pilot-cc-<row>-cardalog`), while `coverage.jsonl` writes `pilot-cu-148-cardalog` (its own consistent ledger-wide convention, all rows). Two internally consistent spellings of the same lane; A1 is satisfied (the header carries the author lane id). Controller-side harmonization/mapping item, not an artifact defect.

## 6. Class 6 — Parse evidence (blocking): **PASS**, and A6 determination

- **VERIFICATION.md records the mechanical gate** (:23-28): command `dune exec cardalog -- check <artifact>` (executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …CU-148-plutus-apps-use-case-pubkey.clog:61:46-61:46: invalid character '['`.
- **My reproduction** (§7 check 3), from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.clog`
  → stdout/stderr: `cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-148-plutus-apps-use-case-pubkey/CU-148-plutus-apps-use-case-pubkey.clog:61:46-61:46: invalid character '['`, `EXIT=1`. **Byte-for-byte identical** to the recorded diagnostic; matches the ask's quoted first line (the coverage.jsonl copy is the same string truncated at fixed width, `…:61:46-`).
- **Binary currency:** used as-found (symlink → `_build/default/src/cardalog/cardalog_main.exe`, mtime Sep 13 23:07); the command reported nothing missing or stale, and its behavior matches the HARNESS.md baseline recorded 2026-09-22 (the locked fixture rejects with the same `invalid character '['` class at 1:33). No `dune build`/`make` was run (ask prohibition); reproduction — not rebuilding — is what A5/A6 requires.
- **A6 limb (a):** every locked-surface form the artifact uses is authority-sanctioned — form-by-form table in §2 (fixture lines 1-17; LD-D1 named-ignore/semidet-entry rules; LD-D3 directive shapes + published-grammar vocabulary; LD-D4/FAM-2 `pkh/1`; CLG-02…CLG-14). **Holds.**
- **A6 limb (b):** the parse failure is reproduced (my run, above) **and** logged (VERIFICATION.md:23-28; coverage.jsonl:43 with `gate_verdict OK`, `parse_exit 1`, state `parse-rejected-route-prelock`). The rejection stems from the sanctioned locked `module/2` form, not from any unsanctioned construct (§2 rejection provenance). **Holds.**
- → **a6_confirmed: true**; the artifact is to be recorded **accepted-pending-route**, never weakened to satisfy the pre-lock route (rubric §5; style-guide read-first item 1), and re-verified at the wave integration gate (A6).

## 7. Checks run (every command executed in this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256` on the artifact and the corpus source file → `699f82c7…` and `c16a63c3…` — both equal the ask's expected values, the header, SOURCE.md, catalogue-map.jsonl:148, units.jsonl:97, coverage.jsonl:43 (artifact), corpus manifest CF-0011036 (source).
2. Full reads (Read tool): artifact (86 lines), `PubKey.hs` (133 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `sections/cardalog.md`, `REVIEW-RUBRIC.md`, locked fixture (20 lines), CU-029 `.clog` (65 lines) + its LIMITATIONS cardalog section, plan §8 (`sed -n '260,310p'`), W0-pilot-selection.md CU-148 row (:28), HARNESS.md cardalog route/baseline sections, `catalogue-map.jsonl:148`, `units.jsonl:97`, `coverage.jsonl:43`, corpus catalogue rows for CC-0148 (`contract_catalogue.csv:149`, `.jsonl:148`), corpus manifest `contract-files.jsonl:11036`, pinned-snapshot `LICENSE` head.
3. `_build/install/default/bin/cardalog check <artifact>; echo "EXIT=$?"` → exit 1, diagnostic reproduced verbatim (§6).
4. `ls -la _build/install/default/bin/cardalog` → symlink to `_build/default/src/cardalog/cardalog_main.exe` (mtime Sep 13 23:07); no build run.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…` = cardalog.md:8 = campaign.lock digest = `locked_fc01/manifest.json:21`.
6. Hex-length count of the placeholder: `grep -o "0\{10,\}" <artifact> | awk '{print length($0)}'` → **56**.
7. Phase 8 HTML extraction (`python3` + `re`/`html`): LD-D1–LD-D4 detail sections and the FAM-2 CardaLog row read verbatim ("Use Prolog-shaped directives…"; `allow/2` shape; "validates exactly 56 hexadecimal characters"; `pkh('56 hexadecimal digits') in a typed predicate position`).
8. Artifact probes: `grep -n ':- '` → exactly the 8 directive lines (61,62,64,65,66,70,71,72); `grep -c ':- module('` → 1; foreign-marker grep (`/*`, `#`, `//`, `DIM`, `PIC`, `PaymentKeyHash(`, q-brackets) → zero hits; non-ASCII scan → only em dashes in `%` comments; forbidden-operator + `just(`/`nothing`/`unit` grep over artifact, fixture, and all 15 canonical `.clog` → zero code-level hits; `grep 'LD-D3|CLG-12|directive'` over artifact + LIMITATIONS.md → zero hits (§4 adjudication); relation census: `pub_key` ×5, `tx_signer` ×3 (bound, fact, call).
9. Ledger reads (**read-only**): `campaign.lock.json` (base commit + fixture digests), `catalogue-map.jsonl:148`, `units.jsonl:97`, `coverage.jsonl:43`, `review-log.jsonl` (`grep -c ''` → 5; `grep 'CU-148'` → none), lane-spelling censuses (`grep -h '% lane:' examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog | sort | uniq -c`; same over coverage `"lane"` fields).
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git rev-parse HEAD` → `be17e1b9227…`; `git log --oneline -- <CU-148 unit dir>` → only `be17e1b92` (unmodified since authoring); branch not switched; `git log --oneline --all -- '*review-log.jsonl'` → the three integration commits (ledger history context).
11. Published-grammar vocabulary: `sed -n '15,50p' src/cardalog/syntax.mli` (type_name/mode/determinism), `grep` in `checked.mli` (:141-143 pkh 56-hex decoder) and `family_ports.mli` (:57 `val pkh : Checked.typ`) — read-only source inspection, no build.
12. Sibling context: `CU-029-…-cardalog/REVIEW.md` (in-flight pilot-r1 review; head + verdict/consistency greps) — used only for round-consistency context; every fact relied on was re-verified by my own runs.
13. `wc -l` artifact/source/fixture; `od -c` artifact tail (ends `).\n`); `mkdir -p` of this dossier directory (my only write besides these two files).
14. `shasum -a 256` over every file listed in this dossier's `SHA256SUMS`.
15. Post-write `git status --short` → only this dossier's two files added under the pre-existing untracked `reviews/pilot-r1/` directory; nothing else modified or staged.

## 8. Advisory items for the controller (no verdict impact, no revise round warranted, no artifact change)

- **A-1 — explicit CLG-12 bullet.** At integration, consider adding to the LIMITATIONS.md cardalog section: "the `:- predicate/:- argument/:- determinism` triple on `pub_key/1` is an LD-D3-sanctioned supplemental form, not fixture-attested (CLG-12); no route has parsed it (pending-route)." The substance is already disclosed via the uncertainties paragraph ("sibling precedent rather than locked-fixture attestation"), item 7 (A6 status), the header's LD-D4/CLG-10 citations, and the invoked CU-029 record (which notes the LD-D3 directives explicitly) — hence advisory, not a finding (§4).
- **A-2 — lane-id spelling.** Header `pilot-cc-0148-cardalog` (batch-wide artifact convention) vs `coverage.jsonl` `pilot-cu-148-cardalog` (ledger-wide convention): harmonize or record the mapping at integration so A11 cross-references are unambiguous.
- **A-3 — V2 source note.** The source is a Plutus **V2** validator (PubKey.hs:33-35) rendered on the campaign's pinned V3 surface; a one-line LIMITATIONS entry making that version rendering explicit would preempt future-reviewer questions (semantics unchanged: `txSignedBy` = signatory membership in both versions; §1 adjudication).

## 9. What I did NOT check

- **No `dune build`, no `make`, no test suite** (ask prohibition). The route binary was used as-found; whether the *locked* surface compiles or parses end-to-end is unverifiable at the base commit — that is precisely the A6 pending-route state, not something I could close.
- **Runtime/compiled semantics:** `cardano_plutus_v3` is not a resolvable product at the base commit, so `tx_signer/2`, `script_context/3`, `spending_script/2`, and `pkh/1` could not be exercised; their sanction was checked against the fixture, the Phase 8 authority, and the published grammar vocabulary instead. No UPLC/execution-unit behavior was evaluated.
- **Lane process claims:** "Provenance verified by lane: yes" and the assembly provenance of the lane-uncertainties paragraphs are not auditable — the translator's self-report is not in the repo and was not requested or reconstructed (bias control). Only their testable outputs were audited.
- **Sibling-language artifacts** of CU-148 (`.abas`, `.cabol`, `.karda`, `.pascard`) were not reviewed — they have their own reviewers; I read only the shared companion docs and the CU-029 cardalog precedent that the artifact itself invokes.
- **Corpus integrity beyond the pinned file:** I verified CF-0011036's hash/commit/path and the snapshot LICENSE, not the whole corpus snapshot's hash tree.
- **Ledger writes:** A11/A12 recording (coverage row, review-log entry) is the controller's step after this verdict; I did not and may not touch the ledgers.

## 10. Verdict

**ACCEPT** — zero scored findings in all six classes; **a6_confirmed: true**. The
controller should record this artifact as **accepted-pending-route** (A6: the route
rejects only sanctioned locked forms; the rejection is reproduced and logged), with the
review id in `coverage.jsonl`/`review-log.jsonl` (A11/A12), and re-verify at the wave's
integration gate. Advisories A-1…A-3 are controller-side and consume no revise round.
