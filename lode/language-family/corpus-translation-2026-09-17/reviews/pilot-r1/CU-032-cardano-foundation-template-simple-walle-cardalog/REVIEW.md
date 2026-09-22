# Senior review — CU-032-cardano-foundation-template-simple-walle × cardalog

**VERDICT: ACCEPT** — recordable as **`accepted-pending-route`** (the base-commit
route rejects the artifact; `a6_confirmed = true`). Zero blocking findings in all
six rubric classes. Revise rounds consumed: **0 of 2**.

- Campaign: `lode/language-family/corpus-translation-2026-09-17/` (T-14, pilot review round 1)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
- Review date: 2026-09-22
- Repository HEAD at review time: `be17e1b922700e86446c72d18dab1e38dbaa5990`
  (campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` verified present
  and an ancestor of HEAD — see §5, C-9)

## 0. Reviewer identity

- Model: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
  reasoning **xhigh**; dispatched as an independent `senior-reviewer` spawn.
- Reviewer is **not** the author lane (`pilot-cc-0032-cardalog`); no authoring write
  was made by this reviewer to any file under `examples/corpus-idiomatic/`, `src/`,
  `test/`, or any campaign ledger.
- Bias control (plan §9 / rubric §3): the translator's self-report is not in the
  repository and was **not** requested or reconstructed. `SOURCE.md` and
  `LIMITATIONS.md` were treated as **claims under audit**, not as proof: every
  testable claim was re-derived from the corpus source, the artifact bytes, the
  style authorities, or a command I ran (§3.4).
- Independence: I did **not** read the in-flight sibling dossiers under
  `reviews/pilot-r1/` (other reviewers' concurrent work). Precedent I did read is
  limited to already-committed campaign artifacts (CU-029, CU-041 `.clog`) and the
  committed `review-log.jsonl` (read-only) for the "earlier review round?" test.

## 1. Artifact under review — digest verified

`examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog`
(89 lines, ASCII-only, LF, trailing newline, no tabs)

```
82784c51817645e0be4b7d9d0356309e5670dba29f094f6ad1cd882f0bbeb050  …CU-032-…-simple-walle.clog
```

Matches the digest the ask supplied (`82784c51…bbeb050`). Command: §5 C-1.

## 2. Corpus source of record — read in full, digest verified

`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala`
— 88 lines, read in full (§5 C-2):

```
689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359
```

Matches the digest in the ask, in the artifact header (`:6`), in `SOURCE.md:9`, and
in the campaign row `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl`
(`CC-0032`, `source.commit cbc86fc5d5a2…`, `source.path …SimpleWalletTransactions.scala`,
`license MIT`, `unit_id CU-032-cardano-foundation-template-simple-walle`, `wave W1`,
`category "Wallet / authorization"`). The corpus catalogue row
(`…/catalogue/tables/contract_catalogue.jsonl`, ID `CC-0032`) records
`"Script purpose": "Spending"`, `"Canonical use case": "Wallet / authorization"`,
`"Language / toolchain": "Scalus"` — corroborating the artifact header's
`% purpose: spending` (`:8`) independently of the lane's own claim.

Corpus code was **never executed** (read-only inspection only).

Source shape (my own reading, not the lane's):
- `:7-14` docstring — a plain pubkey address needs no contract; `:13` "No Plutus
  contract is required."
- `:15-47` `SimpleWalletTransactions(env)` — `transfer` (`:21-32`) and `withdrawAll`
  (`:37-46`), both pure off-chain `TxBuilder` composition. **No script.**
- `:49-88` `MultiSigWallet(env, owners: IndexedSeq[AddrKeyHash], required: Int)` —
  `policy = Script.Native(Timelock.MOf(required, owners.map(Timelock.Signature(_))))`
  (`:58-59`); script-hash address (`:62-66`); `transfer` (`:72-87`) attaching
  `NativeScriptWitness.attached(policy)` (`:82`) and folding `requireSignature(owner)`
  over `requiredSigners` (`:79-84`).
- **No Plutus validator anywhere in the file; no datum; no redeemer; no literals for
  `owners`/`required`; no time constraint (no `Timelock.ValidFrom/ValidUntil`); no
  value/amount/output constraint.**

## 3. Class-by-class scoring

### 3.1 Fidelity (blocking) — **PASS, no finding**

The source's only on-chain policy is the native `Timelock.MOf(required, owners.map(Signature))`
spending credential. The artifact states exactly that policy, in the right direction,
with nothing added.

| Source element | Artifact trace | Status |
|---|---|---|
| `:58-59` `Timelock.MOf(required, owners.map(Timelock.Signature(_)))` | `:67-80` (threshold fact + owner facts + `owner_signed/2` + count) | translated |
| `:51-52,:57` "any `required` of the `owners` must sign" (at-least semantics) | `:80` `Required <= Count.` — **not inverted**, not "exactly" | correct direction |
| `:55` `owners: IndexedSeq[AddrKeyHash]`, `required: Int` — no literal in the file | `:67` `signature_threshold(2).`, `:69-71` three `pkh/1` facts; disclosed at header `:32-37` and `LIMITATIONS.md:35` | recorded, not silent |
| `:58-59` policy is a **native** script ("no Plutus", `:49,:53` "no on-chain execution") | rendered as a Plutus/CardaLog spending validator; recorded at header `:18-23` and `LIMITATIONS.md:33` ("rendering decision, recorded not silent") | recorded deviation |
| `:82` `NativeScriptWitness.attached(policy)` on `.spend(walletUtxo, …)` → spending credential | `:48` `export_validator/1` + `:86` `spending_script(_TxOutRef, _DatumOpt)` head; purpose `spending` (`:8`) | purpose preserved (A9) |
| `:79-84` `requireSignature` fold — witness keys must cover `required` of `owners` | `:73-75` `wallet_owner(Owner), tx_signer(TxInfo, Owner)` counted at `:79` | translated (sanctioned analogue, CLG-06) |
| `:7-14,:15-47` plain pubkey wallet — no contract, owner signature is ledger enforcement | `LIMITATIONS.md:34` + header `:15-18` (cites source lines 11-13 — **verified accurate**, "No Plutus contract is required." is at `:13`) | recorded; nothing on-chain to translate |
| `:62-66` script-hash address derivation | header `:21-22` names it; not itemized in the cardalog `LIMITATIONS.md` section | observation **O-2** (deployment-side, not policy-bearing) |
| `:72-87` `MultiSigWallet.transfer` off-chain assembly (`payTo`, change via `complete(…, address)`, `sign` folds) | `LIMITATIONS.md:34` itemizes only `SimpleWalletTransactions.transfer/withdrawAll`; header `:17-18` covers "off-chain TxBuilder compositions" generically | observation **O-1** (no on-chain policy content lost — a native script cannot constrain outputs or change) |
| No time policy in source | no validity relation used anywhere in the artifact | no fabrication ✓ |
| No value/amount/output/mint constraint in source | none added | no fabrication ✓ |
| No datum / no redeemer in source | `_DatumOpt`, `_Redeemer` named ignores (`:85-86`), disclosed at header `:39-42` | faithful; **more** faithful than forcing `nothing`, which would reject datum-carrying UTxO spends the native script would accept |

Header line citations independently verified against my own read of the source:
"source lines 11-13" (`:13` carries the sentence) ✓; "source lines 49-88"
(`MultiSigWallet` block) ✓; "source line 82" (`NativeScriptWitness.attached`) ✓;
`Timelock.MOf(required, owners.map(Timelock.Signature))` quoted at header `:19-20`
matches `:59` modulo the `_` placeholder ✓.

MOf-vs-count reasoning is sound and disclosed: header `:25-30` explains that a native
MOf counts satisfied `Signature` sub-scripts, so the translation counts solutions of
`owner_signed/2`; header `:36-37` notes the placeholders are pairwise distinct so the
count tracks owner facts the way MOf counts sub-scripts. I verified distinctness
mechanically (§5 C-6: 3 literals, all distinct, all exactly 56 lowercase hex).
Degenerate cases behave like the source: `required` > owner count fails closed
(count can never reach it), as MOf would.

**No policy-bearing literal, branch, operator, or state transition is missing,
altered, or inverted without a limitations entry.** The one judgment call — rendering
the multisig leg rather than the contract-free plain-wallet leg — is the more faithful
choice (the plain leg has *no* on-chain artifact; inventing a validator for a pubkey
address would be fabrication, A7), it matches the catalogue row's declared
`Script purpose: Spending`, and the lane flagged it for the reviewer rather than
asserting it (`LIMITATIONS.md:41`).

### 3.2 Surface legality (blocking) — **PASS, no finding**

Every form is sanctioned. Sanction table (fixture = `test/family/locked_fc01/family_vesting_claim.clog`,
digest `a806be07…22ff5` recomputed and matching the style guide's record, §5 C-7;
authority = `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
line numbers are of the de-tagged text):

| Artifact | Form | Sanction |
|---|---|---|
| `:1-12` | percent provenance block, one `%` per line | CLG-01; A1; identical field set to CU-029 `:1-12` / CU-041 `:1-12` |
| `:14-42,:51-52,:82` | percent comments only | CLG-01; authority `:767-769` |
| `:44` | `:- module(cu032_cardano_foundation_template_simple_walle, [multisig_wallet_spend/1]).` | fixture `:1`; CLG-02; snake-case unit identifier as CU-029/CU-041 |
| `:45` | `:- use_module(cardano_plutus_v3).` | fixture `:2`; CLG-02 |
| — | **no** datum module imported | correct: source defines no datum schema; CLG-15 (datum schemas come only from imported datum modules) — importing an invented `*_datum_v1` would be a pseudo-import (A7). Disclosed at header `:41-42` |
| `:47` | `:- plutus(v3).` | fixture `:5` |
| `:48` | `:- export_validator(multisig_wallet_spend/1).` | fixture `:6`; CLG-03; LD-D1 authority `:779-782` |
| `:49` | `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture `:7` **verbatim**; CLG-13; LD-D1/LD-D2 authority `:791-793,:808-811`. Structural, not a numeric cap ✓ |
| `:53-65` | `:- predicate/1`, `:- argument/4`, `:- determinism/2` for four **local** relations | LD-D3 authority `:823-831` (same directive spellings, same `tx_info` / `payment_key_hash` type atoms); `integer` attested at FC03 `port.clog:6`, FC05 `claim.clog:4`, FC06 `refund.clog:7`; `semidet`/`nondet` per authority `:821-822`; CLG-12 (and its required "not fixture-attested" note is present, `LIMITATIONS.md:38`) |
| `:48` entry not locally declared; `tx_signer/2` not re-declared | — | LD-D3 authority `:818-819,:837-841`; CLG-06/CLG-12 DON'T |
| mode/determinism choices: `signature_threshold/1` out+semidet (one fact), `wallet_owner/1` out+nondet (finite enumerator), `owner_signed/2` (tx_info in, payment_key_hash out)+nondet, `signature_threshold_met/1` (tx_info in)+semidet | — | LD-D3 authority `:832-835` ("A signer test … is `in` and `semidet`. A transaction signer enumerator consumes an explicit transaction and produces keys, so the key is `out` and finite `nondet`"); matches FC03's `present/1`+`threshold_met/1` split |
| `:67` | `signature_threshold(2).` integer literal fact | CLG-10 literal discipline |
| `:69-71` | `wallet_owner(pkh('0000…0001')).` ×3 | LD-D4 authority `:849-851,:856-858` (`pkh/1`, single quotes, exactly 56 hex, decoded to 28 bytes); authority `:188` (sanctioned CardaLog spelling = `pkh('56 hexadecimal digits')` in a typed predicate position; wrong = "a free atom used as a payment key hash"); CLG-10; typed position declared at `:57` |
| `:73-75` | `owner_signed(TxInfo, Owner) :- wallet_owner(Owner), tx_signer(TxInfo, Owner).` | LD-D4's **correct** example authority `:853-855` — it *calls* `wallet_owner/1`, avoiding the explicitly wrong `Key = beneficiary` unification (authority `:860-862`); CLG-06 imported relation for membership |
| `:79` | `count(owner_signed(TxInfo, _), Count)` | CLG-11 DO, canonical `examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog:13`; CLG-11 caveat (pre-lock attestation only) satisfied by `LIMITATIONS.md:36` + header `:29-30` |
| `:80` | `Required <= Count.` after both operands are ground | CLG-07 (no comparison before grounding); `Required` grounded by `:78`, `Count` by `:79` |
| `:83-88` | nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _DatumOpt))` | fixture `:10-17`; CLG-03/CLG-04 (deep patterns in the head, no invented accessors); CLG-05 + LD-D1 authority `:795-798` for named ignores; `_DatumOpt` has committed campaign precedent at CU-029 `.clog:62` with the same recorded justification |
| `:88` | entry body is one semidet call, one clause | LD-D1 authority `:779-782` (one ground V3 context argument, semidet, solution = accept / no solution = reject) |

Negative checks (mechanical, §5 C-6): **no** cut `!`, if-then-else `->`, disjunction
`;`, negation `\+`/`not/1`, `findall/3`, `forall/2`, `bagof/3`, `setof/3`, `once/1`;
**no** Mercury `pred … is …` declarations (CLG-12 DON'T); **no** pre-lock residual
spellings (`:- context/1`, `script/2`, `datum/2`, `signatories/2`, `member/2`);
**no** forbidden directives (`:- import/1`, `:- include/1`, `:- uses/1`, `:- purpose/1`);
**no** `/* … */` or `#` comments; **no** foreign-language spelling (PasCard
`PaymentKeyHash('…')`, BASIC `DIM … AS …`, COBOL `PIC … USAGE …`, q `` `[ ``…`]``) —
CLG-15's cross-language prohibition holds; **no** embedded UPLC, **no** host-language
import lines (A7). All four declared local relations are used (`:74,:78,:79,:88`), and
the `tx_signer/2` bound is used (`:75`) — no dead declaration, no unused bound.

Cross-language leakage: none. Route behavior was **not** used as the legality test
(rubric §5 / ask class 2): the rejection at `:44` is the locked `module/2` export
list, i.e. evidence of locked-surface authorship, not a defect.

### 3.3 Idiomaticity (quality) — **PASS, no finding, no rewrite demanded**

- Skeleton, directive order and head layout are the locked fixture's
  (`:44-49` ≡ fixture `:1-7`; `:83-88` ≡ fixture `:10-17`), and the file is
  structurally the FC03 threshold idiom lifted onto the locked surface:
  FC03 `authorized_signer/1`→`wallet_owner/1`, `present/1`→`owner_signed/2`,
  `threshold_met(Count)`→`signature_threshold_met(TxInfo)`, `count(present(_), Count),
  2 <= Count`→`count(owner_signed(TxInfo, _), Count), Required <= Count`. Reading the
  threshold from a fact instead of inlining `2` is the right call here: `required` is
  a source *parameter*, so a literal would have hidden that (CLG-14: name predicates
  after the policy they express).
- Naming is Prolog-conventional and policy-descriptive (CLG-14): lowercase snake_case
  predicates/module, meaningful uppercase variables (`TxInfo`, `Owner`, `Required`,
  `Count`), `name/arity` indicators in every directive; no name carries semantics —
  the entry is made only by `export_validator/1` (CLG-03, authority `:781-782`).
- Literal discipline follows CLG-10: exact-width hex, no teaching atoms (`a1/a2/a3`,
  `ben`, `cust`), placeholders obviously synthetic and labelled as such at `:32-37`
  and `:51-52`.
- Comment register matches the campaign's cardalog convention (CU-029, CU-041):
  provenance block, then disclosed-deviation notes, then the fixture's own single
  explanatory sentence reused verbatim at `:82` — which CLG-01 explicitly instructs
  authors to model.
- Consistency with committed campaign cardalog artifacts (CU-029 `:42-65`,
  CU-041 `:60-93`) is exact on every shared convention. No non-idiomatic-but-legal
  construct found, so no class-3 rewrite list is issued.

### 3.4 Honesty (blocking) — **PASS, no finding; every testable claim verified true**

`SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were audited as claims, credited as
proof for nothing.

| Claim (path:line) | My independent result |
|---|---|
| `SOURCE.md:9` source sha256 `689b3c2f…f5e359` | **true** — recomputed (§5 C-2) |
| `SOURCE.md:6-8` repo / commit / path | **true** — matches `catalogue-map.jsonl` CC-0032 row and the on-disk pin directory `…/cbc86fc5d5a2/…` |
| `SOURCE.md:10` license MIT | **true** — corpus license text at the pin is "MIT License / Copyright (c) 2025 Cardano Foundation" (§5 C-8) |
| `SOURCE.md:11` base commit `2c2700dc…` | **true** — object exists, is an ancestor of HEAD (§5 C-9) |
| `SOURCE.md:29-31` cardalog artifact path, purpose `spending`, "Provenance verified by lane: yes" | path exists and hashes to the digest the ask supplied; purpose corroborated by the catalogue row's `Script purpose: Spending`; the lane's hash claim re-verified by me (§5 C-1) |
| `LIMITATIONS.md:33` "Source defines no Plutus validator; its one on-chain artifact is the native Timelock.MOf script" | **true** — read the source in full; the only script is `:58-59` |
| `LIMITATIONS.md:34` transfer/withdrawAll are off-chain TxBuilder builders; owner-signature authorization is native pubkey enforcement (source lines 11-13) | **true** — `:21-46`; docstring `:10-13` |
| `LIMITATIONS.md:35` owners/required have no source literals; three pairwise-distinct 56-hex pkh facts + `signature_threshold(2)` are disclosed placeholders, not source values | **true** — no key/threshold literal anywhere in the 88-line source; artifact `:67-71` verified 3 × 56-hex, distinct (§5 C-6) |
| `LIMITATIONS.md:36` `count/2` attested only on the pre-lock surface (CLG-11 caveat) → pending-route | **true** — CLG-11 caveat text; the locked fixture contains no aggregate; authority `:196-200` ("None adds a signer count, payment amount, authorizer set, or deadline range"); `count/2` appears in FC03 `port.clog:13` (pre-lock stratum) |
| `LIMITATIONS.md:37` whole artifact uses locked forms today's `check` route rejects; route not run by the lane | **true** — reproduced myself: exit 1 (§5 C-3), matching HARNESS.md's cardalog baseline (fixture rejected at `1:33` `invalid character '['`) |
| `LIMITATIONS.md:38` LD-D3 directive forms are authority-sanctioned supplemental, **not** fixture-attested (CLG-12) | **true** — authority `:820-831` sanctions them; the locked fixture uses none; no canonical `FC0*/cardalog/*.clog` uses them (all use Mercury `pred …`, §5 C-7) — the disclosure CLG-12 demands is present |
| `LIMITATIONS.md:39` "No semantic-equivalence claim: artifact authored and text-checked only; compilation/equivalence is controller-owned" | **consistent with reality** — no compile/plan route exists for these forms at base commit (§6) |
| `LIMITATIONS.md:41` lane uncertainties (row title vs multisig subject; placeholder instantiation has no source-derived values; no route run) | accurate and appropriately hedged; nothing asserted beyond evidence |
| `VERIFICATION.md:25-28` command `dune exec cardalog -- check <artifact>` via `_build/install/default/bin/cardalog`; exit 1; state `parse-rejected-route-prelock`; diagnostic `cardalog check: CLOG-LC2-E-PARSE: …clog:44:59-44:59: invalid` | **reproduced byte-for-byte on the span and prefix**; my run yields the full message `… invalid character '['` (§5 C-3). Truncation is uniform across all five language entries (adabasic's also cuts mid-word, `VERIFICATION.md:14` "a dotted target nam") → capture width, not selective editing. Observation **O-3** |

No overstated fidelity claim, no missing limitation for a deviation I could find, no
fabricated verification data, no invented source citation. The header is *more*
candid than required: it volunteers that the placeholders are not source values
(`:32-37`), that the aggregate is pending-route (`:29-30`), and that the datum slot is
an ignore rather than a checked `just(…)` (`:39-42`). **No class-4 finding → no REJECT
ground.**

### 3.5 License / provenance (blocking) — **PASS, no finding**

- Artifact header A1 fields all present and correct: `unit-id` (`:1`), `corpus-row
  CC-0032` (`:2`), `source-repo` (`:3`), `source-commit` (`:4`), `source-path` (`:5`),
  `source-sha256` (`:6`, verified), `license MIT` (`:7`), `purpose spending` (`:8`),
  `base-commit` (`:9`, verified), `date 2026-09-22` (`:10`), `lane
  pilot-cc-0032-cardalog` (`:11`, matching the CU-029/CU-041 lane-id convention),
  `reviewer queued` (`:12`).
- `reviewer: queued` is **correct** for this artifact: `grep -c "CU-032"
  corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `0`, i.e. no earlier review
  round, so no reviewer id belongs in the header yet (§5 C-10). The only committed
  cardalog-mentioning review rows are the two Stage-0 exit reviews (`stage0-exit-…`,
  `stage0-exit-r2-…`), not per-artifact reviews.
- A8 license hygiene: MIT at the pinned commit, verified from the corpus license text;
  no GPL/AGPL source, no user decision needed.
- `SOURCE.md` carries the same row id, repo, pin, path, source sha256, license, base
  commit and date; per-language artifact paths and purposes are listed for all five
  lanes.

### 3.6 Parse evidence (blocking) — **PASS, no finding; A6 confirmed**

`VERIFICATION.md:23-28` records the mechanical gate for this language: command,
`exit: 1`, `mechanical state: parse-rejected-route-prelock`, and the first diagnostic
line. My own reproduction from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog:44:59-44:59: invalid character '['
EXIT=1
```

- **Exit 1**, diagnostic class `CLOG-LC2-E-PARSE`, span `44:59-44:59` — identical to
  the recorded diagnostic and to the first diagnostic line the ask quoted.
- The rejected character is the `[` of the locked `:- module(…, [multisig_wallet_spend/1]).`
  export list at artifact `:44` — the *same* failure mode HARNESS.md records for the
  byte-locked fixture itself (`cardalog check` exit 1, `CLOG-LC2-E-PARSE … 1:33
  invalid character '['`). The artifact therefore fails **for being locked-surface**,
  exactly the A6 situation, not for an unsanctioned construct.
- Binary sanity (no build performed, per instruction): `_build/install/default/bin/cardalog`
  is a symlink to `_build/default/src/cardalog/cardalog_main.exe` (mtime Sep 14 08:45),
  newer than the newest `src/cardalog/*.ml` (Sep 13 23:02) → not stale, no missing or
  stale executable to report.
- Supporting implementation evidence that the pre-lock route genuinely does not speak
  the locked surface: `grep -rn "traversal_bound" src/` → no hits; `grep -rn
  "use_module\|export_validator" src/cardalog/*.ml` → no hits. `count/2` **is**
  implemented pre-lock (`src/cardalog/syntax.ml:569,584,613,684`;
  `src/cardalog/checked.ml:148,645-690`), and the checker's aggregate rules match this
  artifact's usage: result must be a fresh non-anonymous Integer variable
  (`checked.ml:606-630` → `Count` ✓), and counted `In` group keys must be literals or
  already-bound variables (`checked.ml:578-585`, CLOG-E2023 → `TxInfo` bound at `:77`
  ✓). This is pre-lock-route evidence only, **not** locked-surface proof (§6).

**A6 determination: `a6_confirmed = true`.** Both limbs hold: (a) every locked-surface
form the artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide (§3.2 table, form by form); (b) the parse failure is reproduced by me and logged
in `VERIFICATION.md`. No unsanctioned construct contributes to the rejection, so
nothing here may be weakened to satisfy the pre-lock route (rubric §5).

## 4. Findings

**Blocking findings: none** (classes 1, 2, 4, 5, 6 all pass; class 3 has no
non-idiomatic-but-legal construct to rewrite).

Non-blocking observations — recorded for the integration gate and for any future touch
of this unit; **none requires a revise round**:

- **O-1** (`LIMITATIONS.md:34`, class 1 documentation completeness): the cardalog
  section itemizes only `SimpleWalletTransactions.transfer/withdrawAll` as off-chain.
  `MultiSigWallet.transfer`'s off-chain assembly (source `:72-87` — `payTo(recipient,
  Value(amount))`, change back to the wallet via `complete(…, address)`, the
  `requireSignature` and `sign` folds) is covered only generically by artifact header
  `:17-18`. No on-chain policy content is lost (a native script cannot constrain
  outputs or change), so this is not a silent simplification. Optional one-clause
  addition if this unit is touched again.
- **O-2** (`LIMITATIONS.md:33-39`, class 1 documentation completeness): the
  script-hash address derivation (source `:62-66`) is named in the artifact header
  `:21-22` but not itemized in the cardalog limitations section (the cabol section
  `:27` does itemize it). Deployment-side, not policy-bearing → non-blocking.
- **O-3** (`VERIFICATION.md:28`, class 6 evidence quality): the recorded diagnostic is
  truncated mid-message at "invalid"; the full text is "invalid character '['". The
  truncation is uniform across all five language entries in the same file, so it is a
  capture-width artifact of the gate script, not selective editing; the located span
  `44:59-44:59` is intact and matches my run exactly. Worth widening in the gate
  script for future waves (controller-owned; I did not touch it).
- **O-4** (class 2/6 open risk, **not** a defect, **no change demanded**): this is the
  only cardalog artifact in the campaign using an aggregate — `grep -rn "count("
  examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` returns exactly one hit,
  `CU-032…clog:79`. Two things therefore cannot be settled mechanically at the base
  commit and must re-verify at the wave integration gate: (i) locked-surface
  acceptance of `count/2` (CLG-11 sanctions the form and its caveat is properly
  recorded at `LIMITATIONS.md:36`); (ii) **bound completeness** — the only declared
  bound is `:- traversal_bound(tx_signer/2, signatories_of(1)).` (fixture `:7`), while
  `wallet_owner/1` and `owner_signed/2` are local `nondet` enumerators, and LD-D3
  (authority `:835-836`) says the checker "rejects … an enumeration without an
  explicit bound" while LD-D2 (authority `:808-811`) makes unknown/duplicate/unused/
  contradictory bounds located errors. I deliberately do **not** demand an added bound
  directive: no spelling for bounding a *local* relation is attested anywhere
  (fixture, authority, FC00–FC07, or `src/`), and LD-D2 reports a structural
  `signatories_of(1)` bound only when it resolves to the imported `tx_signer/2` — so a
  speculative directive could itself be an unknown-bound located error. Demanding it
  would also risk weakening the artifact against a pre-lock route (rubric §5).

## 5. Checks run (all executed during this review, from `/Users/angerman/Projects/zw3rk/cabol`)

- **C-1** `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog`
  → `82784c51817645e0be4b7d9d0356309e5670dba29f094f6ad1cd882f0bbeb050` (matches the ask). Plus `ls -la` of the unit directory (5 artifacts + SOURCE/LIMITATIONS/VERIFICATION).
- **C-2** `shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/fullstack/scalus/SimpleWalletTransactions.scala` and `wc -l`
  → `689b3c2f93c969dc9a0f3bcb22247c55b529adfa6fb2a1a5482a708837f5e359`, 88 lines; then read **in full** (all 88 lines) with the Read tool.
- **C-3** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle/CU-032-cardano-foundation-template-simple-walle.clog; echo EXIT=$?`
  → `cardalog check: CLOG-LC2-E-PARSE: …clog:44:59-44:59: invalid character '['`, `EXIT=1` (0.03 s). **This is the exact command the ask named**, run at the named scale (the single artifact), not a substitute.
- **C-4** Read the three companions in full: `SOURCE.md` (44 lines), `LIMITATIONS.md` (69 lines), `VERIFICATION.md` (43 lines).
- **C-5** Read the style authorities: `sections/cardalog.md` (CLG-01…CLG-15, 349 lines, in full), `REVIEW-RUBRIC.md` (in full), `HARNESS.md` (route table + surface-baseline caveat + baseline route evidence).
- **C-6** Python scan of the artifact bytes: `pkh('…')` literal count/width/hex-class/distinctness → 3 literals, each exactly 56 lowercase hex, all distinct; regex sweep for cut `!`, `->`, `;`, `\+`, `findall|forall|bagof|setof|once(`, `/* |#`, Mercury `pred … is …`, `member(`, pre-lock `context(|script(|datum(|signatories(`, `:- (import|include|uses|purpose)(` → **none** in non-comment lines; non-ASCII bytes → none; CRLF → absent; tabs → absent; trailing newline → present.
- **C-7** `cat -n test/family/locked_fc01/family_vesting_claim.clog` (20 lines, in full) + `shasum -a 256` → `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (matches `sections/cardalog.md:7-8`); `cat -n` of **all** `examples/family/contracts/FC0*/cardalog/*.clog` (16 files, in full).
- **C-8** Corpus license text at the pin: `ls` + `head` of `…/licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation".
- **C-9** `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log -1 --format='%H %ad %s'` → `Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit correction`; `git merge-base --is-ancestor … HEAD` → true. `git rev-parse HEAD` → `be17e1b922700e86446c72d18dab1e38dbaa5990`.
- **C-10** Read-only ledger cross-checks: `grep -h "CC-0032" corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (row quoted in §2); `grep -h "CU-032" …/units.jsonl`; `grep -c "CU-032" …/review-log.jsonl` → `0`; `grep -h "cardalog" …/review-log.jsonl` → only the two Stage-0 exit review rows. **No ledger was written.**
- **C-11** Corpus catalogue row: `grep -h "CC-0032" <corpus>/catalogue/tables/contract_catalogue.jsonl` → `Script purpose: Spending`, `Canonical use case: Wallet / authorization`, `Language / toolchain: Scalus`, title "Cardano Foundation template — Simple wallet (Scalus)".
- **C-12** Phase 8 authority read as de-tagged text: LD-D1 `:771-798`, LD-D2 `:801-812`, LD-D3 `:815-842`, LD-D4 `:845-862`, spelling table `:187-193`, "One policy in five languages" `:196-207`, coverage `:1031-1051`; plus a keyword sweep for `count|sum|aggregate` (no locked-surface aggregate sanction in the authority — the sanction is CLG-11 + FC03 `:13`).
- **C-13** Implementation evidence (read-only, no build): `grep -rn "traversal_bound" src/` → no hits; `grep -rn "use_module|export_validator" src/cardalog/*.ml` → no hits; `grep -rn "count" src/cardalog/{syntax,checked}.ml` → aggregate support pre-lock; read `src/cardalog/checked.ml:130-175,560-690`; `ls -la _build/install/default/bin/cardalog` and `ls -la _build/default/src/cardalog/cardalog_main.exe` (mtime Sep 14 08:45) vs `ls -lt src/cardalog/*.ml` (newest Sep 13 23:02).
- **C-14** Campaign-convention precedent (committed artifacts, read-only): `cat -n` CU-041 `.clog` (93 lines, in full) and CU-029 `.clog:30-65`; `grep -rn "traversal_bound" examples/ test/` (11 hits, all the fixture spelling); `grep -rn "count(" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` → 1 hit (this artifact).
- **C-15** Dossier writes: `mkdir -p` of my own dossier directory, then this `REVIEW.md` and `SHA256SUMS`. No other path was created or modified.

## 6. What I did NOT check (stated plainly, not guessed)

1. **No compilation, plan, UPLC, cost, or semantic-equivalence run.** The route cannot
   get past `:44` at the base commit (`traversal_bound`, `use_module`,
   `export_validator`, `pkh/1` have no implementation in `src/` at all — C-13), so
   locked-surface checking, planning and codegen are untestable here. I make **no**
   claim that this artifact compiles or that it is semantically equivalent to the
   source; the artifact itself claims neither (`LIMITATIONS.md:39`).
2. **No isolated body probe.** I could not test the clause bodies separately from the
   locked header, because that would require writing a scratch `.clog` file, and my
   only permitted writes are `REVIEW.md`/`SHA256SUMS` in my own dossier. The
   `checked.ml` aggregate rules I read (C-13) are pre-lock-route evidence, not a run.
3. **Bound completeness / LD-D2–LD-D3 semantics** for `wallet_owner/1` and
   `owner_signed/2` (O-4) — not mechanically decidable at the base commit; deferred to
   the wave integration gate.
4. **Schema-module resolution**: `cardano_plutus_v3` is not a resolvable product at the
   base commit (CLG-15 table, last row), so head-arity/tag checking
   (`script_context/3`, `spending_script/2`, `Just 0/1`, `TxInfo 0/16`) is unverified
   beyond textual sanction.
5. **No build was run** (`dune build` / `make` are forbidden by the ask). I verified
   only that the installed binary exists, is a symlink to a built exe, and is newer
   than the newest `src/cardalog/*.ml`; I did **not** verify it was built from HEAD's
   working tree. No missing or stale executable was reported by any command I ran.
6. **No upstream network verification** of `cardano-foundation/cardano-templates@cbc86fc5d5a2`.
   Provenance was verified against the local corpus copy, its license text at the pin,
   and the campaign catalogue row — the corpus is the source of record for this campaign.
7. **Corpus code was never executed**; the corpus tree was opened read-only and nothing
   was written inside it.
8. **Sibling artifacts not reviewed**: `.abas`, `.cabol`, `.karda`, `.pascard` for
   CU-032 are outside this ask (I read CU-029/CU-041 `.clog` only as cardalog
   convention precedent). Their `LIMITATIONS.md`/`VERIFICATION.md` sections were read
   only where they bear on a cardalog claim.
9. **Translator self-report**: not in the repository; not requested, not reconstructed.
10. **Other reviewers' in-flight dossiers** under `reviews/pilot-r1/` were not opened
    (independence); I did not compare verdicts with the concurrent CU-032 sibling reviews.
11. **Campaign ledgers were read but never written** (`campaign.lock.json`,
    `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
    `STATUS.md`); `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`,
    `LANGUAGE-READINESS.md`, and the locked-surface migration dossier were not modified.
    Note: `git status` at session start already showed a pre-existing modification to
    `lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
    that is **not** mine — I made no write there.

## 7. Verdict law applied

- Rubric §2: `ACCEPT` requires zero findings in all six classes — met (§3.1–§3.6).
  The four observations in §4 are documentation/quality notes and an integration-gate
  risk, none of them a class-1…6 defect, so they do not convert the verdict to `REVISE`
  and they consume no revise round.
- Rubric §5 / plan A6: the route rejects the artifact, `a6_confirmed = true`, and the
  rejection is caused solely by locked-surface forms (`:44` module export list, the
  same failure the byte-locked fixture itself produces) → the controller may record
  **`accepted-pending-route`**, re-verifying at the wave integration gate. The artifact
  must **not** be downgraded to the pre-lock surface to satisfy today's route.
- `REJECT` grounds (fabricated or dishonest evidence): none found — every recorded
  digest, exit code, diagnostic span, source citation and limitation claim I could test
  reproduced true.
