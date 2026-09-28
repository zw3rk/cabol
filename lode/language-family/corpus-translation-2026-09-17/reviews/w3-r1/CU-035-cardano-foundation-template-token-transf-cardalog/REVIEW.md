# REVIEW — CU-035-cardano-foundation-template-token-transf x cardalog (W3 round 1)

**Verdict: ACCEPT — record as `accepted-pending-route` (A6 confirmed: every locked-surface
form the artifact uses is authority-sanctioned, and the route's parse rejection was
reproduced by this review byte-identical to the VERIFICATION.md log).**

## 0. Reviewer identity and scope

- Reviewer: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review identity date per dispatch: 2026-09-27; this review session
  executed 2026-09-28. Review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD
  at review time `1422ac6e4be74cec0d4a350ad008c66ffe5004ae` on
  `integration/corpus-idiomatic-translation-20260917`. W3 review round 1 (campaign plan
  T-21); rubric `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Reviewer is not the author (authoring lane `w3-cu-0035-cardalog`). The translator's
  self-report was never requested or reconstructed (bias control, plan §9). SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, not as proof.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.clog`
  sha256 `733f7e0cee2c02923ab155856b0b2713b88d40c38e3cb8b8da2491dfa38e3d0b` — recomputed
  this session (`shasum -a 256`), matches the ask. 135 lines: 92 lines of `%`
  provenance/mapping header, then the directive skeleton and one Horn clause (`:93-134`
  read in full).
- Corpus source of record read IN FULL this session:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/token-transfer/onchain/aiken/validators/token-transfer.ak`
  sha256 `b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02` — recomputed,
  matches the pinned value (ask + artifact header line 6 + SOURCE.md:9). 219 lines:
  imports (1-13), design comment (15-19), `validator token_transfer(receiver, policy,
  assetName)` with a `spend` handler (25-75) and `else(_) { fail }` (77-79), then four
  mocktail/cocktail test definitions (82-218). Corpus code was read only, never executed.
  The project carries no second validator file — `validators/` contains exactly
  `token-transfer.ak` (verified by `ls` and `find -name "*.ak"` on the pinned tree).

## 1. Fidelity (blocking) — PASS, zero findings

Source policy (token-transfer.ak, read in full): a parameterized
(`receiver: VerificationKeyHash, policy: PolicyId, assetName: ByteArray`, :21-23)
single-asset receiver. The spend arm resolves the own input (`expect Some(spent_input)
= find_input(inputs, utxo)`, :32), scans the spent value's policies
(`assets.policies |> list.find(... == policy)`, :33-35), and on `Some` (:40-69) requires
the conjunction `unexpected_assets_sent == False` (the anti-batching sweep over outputs,
:42-62; outputs returning to the script address exempt, :58), `expected_policy == policy`
(:65), `dict.has_key(expected_tokens, assetName)` (:66), and
`key_signed(extra_signatories, receiver)` (:67). On `None` (:73) it returns `True` —
anyone may retrieve dust (:70-72 comment). Every other purpose fails (:77-79).

Traceability of every policy-bearing element:

| Source policy element | Artifact rendering | Assessment |
|---|---|---|
| `key_signed(extra_signatories, receiver)` (:67) | `tx_signer(TxInfo, Receiver), token_receiver(Receiver)` (artifact:133-134) | expressible conjunct, faithfully translated — `key_signed` is list membership (vodka `cocktail/vodka_extra_signatories`, imported at source:13; the dependency is pinned in the project's `aiken.toml:19`/`aiken.lock`, verified this session); CLG-06 mapping identical to accepted CU-041 (`.clog:34-36,78,91`) |
| anti-batching sweep (:42-62) | not expressed | recorded gap: LIMITATIONS.md cardalog bullet 1, header :40-48; needs per-output value decomposition, address/policy/name inequality, negated any-scan — all genuine CLG-15 absences (no output relations attested; negation/disjunction outside the locked form list; no bounded universal aggregate, CLG-11) |
| `dict.has_key(expected_tokens, assetName)` (:66) | not expressed | recorded gap: LIMITATIONS cardalog bullet 2, header :42-43 (no spent-value token reads) |
| `expected_policy == policy` (:65) | not expressed | recorded as tautological after `list.find`'s equality predicate (LIMITATIONS bullet 4, header :122-124) — judgment correct: the `find` predicate is `policy_id == policy` (:35), so the conjunct is semantically vacuous |
| `None -> True` escape hatch (:73) | no clause — fail-closed | recorded with reasoning: LIMITATIONS bullet 3, header :50-66. An unguarded clause would accept **every** spend, including asset-present spends the source's signature/anti-batching conjuncts forbid — rung (b) of CLG-17 correctly taken over (c); matches the accepted CU-017 RecipientDeposit posture |
| `else(_) { fail }` (:77-79) | `spending_script` head match fails non-Spending contexts (artifact:126-131 + header :109-112) | purpose preserved (A9); ordinary clause failure is the locked rejection path (CLG-03/LD-D1) |
| `find_input` + `expect Some` (:32) | `_TxOutRef` named ignore (artifact:130) | recorded (LIMITATIONS bullet 6): structural only; its value/address reads are the gapped checks. On-chain the spending reference always resolves, so no policy-bearing divergence |
| parameters `policy`, `assetName` | no call site | recorded (LIMITATIONS bullet 5): they feed only the gapped value-shape checks — the CU-019 marker-policy precedent |
| parameter `receiver` | clauseless `token_receiver/1` deployment relation (artifact:104-106) | CLG-19.3 disclosed-placeholder disposition, CU-019 `factory_owner/1` precedent (accepted); no datum type exists in the source to relocate into (`_datum_opt: Option<Data>`, source:26), so datum relocation would fabricate a schema — the alternative CLG-19.3 correctly excludes here |
| `_datum_opt` / `_redeemer` ignored by source (:26-27) | `_OwnDatum` / `_Redeemer` named ignores (artifact:129-130) | faithful; a `just(...)` pattern would demand a datum the source never demands (CU-019 precedent, accepted) |
| four Aiken tests (:82-218) | not translated | recorded (LIMITATIONS bullet 7, header :80-83): property-test scaffolding, not on-chain policy — CU-041 precedent |
| no validity-interval constraint in source | none added (header :83-84) | faithful |

Net acceptance relation: the header (:57-66) and LIMITATIONS (bullet 3) claim **neither
weaker nor stronger**. Verified by set argument: with the deployment relation populated,
acceptance A = {spends signed by a receiver key}. Source S = {asset-present spends with
receiver signature ∧ anti-batching ∧ target-token held} ∪ {asset-absent spends by
anyone}. A ⊄ S (receiver-signed spend batching a foreign token to another address —
the header's own example, :62-65) and S ⊄ A (unsigned dust retrieval, :59-61). Both
corners are recorded explicitly; the claim is accurate, not overstated. As shipped
(`token_receiver/1` clauseless) acceptance is ∅ — strictly stronger; this is disclosed in
the lane-uncertainty paragraph (LIMITATIONS cardalog section) exactly as accepted CU-019
disclosed it (CU-019 LIMITATIONS:56).

No silent simplification found. No unrecorded branch, literal, or operator found.

## 2. Surface legality (blocking) — PASS, zero findings

Every non-comment line (artifact:93-106, 126-134) is sanctioned:

- `:- module(cu035_cardano_foundation_template_token_transf, [token_withdraw/1]).` (:93)
  — module/2 with export list, fixture:1 form; lowercase snake_case unit-derived name
  (CLG-14; CU-019/CU-041 convention).
- `:- use_module(cardano_plutus_v3).` (:94) — fixture:2. No datum module import: the
  source declares no datum type, so there is nothing to import; importing a lane-invented
  `*_datum_v1` would fabricate a schema (CLG-15 inline-schema row: "datum schemas come
  only from imported datum modules"). Correctly distinguished from CU-019/CU-033, whose
  sources do declare datum types.
- `:- plutus(v3).` (:96) — fixture:5.
- `:- export_validator(token_withdraw/1).` (:97) — fixture:6.
- `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:98) — fixture:7 verbatim form;
  the bound is used (`tx_signer/2` called at :133), so LD-D2's unused-bound located error
  is not triggered.
- `:- predicate(token_receiver/1).` / `:- argument(token_receiver/1, 1, payment_key_hash,
  in).` / `:- determinism(token_receiver/1, semidet).` (:104-106) — LD-D3 Prolog-shaped
  directive forms, matching the authority's example shape (`argument`/indicator,
  position, type, mode; `determinism`/indicator, det-ness). Signer test declared
  `in`/`semidet` per CLG-12. The exported entry's contract is not re-declared — correct
  per LD-D3 ("imported relations and the exported entry need no local repetition").
- Clause head `token_withdraw(script_context(TxInfo, _Redeemer,
  spending_script(_TxOutRef, _OwnDatum)))` (:126-131) — the CU-019-accepted spending-head
  form for a source that ignores its datum option; schema-checked positions per
  CLG-04/LD-D1; named underscores per CLG-05 (no name repeated, no policy-bearing data
  bound to an underscore).
- Body `tx_signer(TxInfo, Receiver), token_receiver(Receiver)` (:133-134) — imported
  relation per CLG-06; comma conjunction, final period; no cut/if-then-else/disjunction/
  negation/aggregates (CLG-08/CLG-15 form list respected).
- Comments are `%`-only, one per line (CLG-01). No invented syntax, no dossier-draft
  forms, no pseudo-imports, no embedded UPLC, no cross-language leakage (A7): the only
  brackets are the fixture's own module/2 export list.
- W3-specific check (ask): the artifact uses **no** FC04 minting teaching forms
  (`Context.Tx.MintsExactlyOne`/`AuthoritySpent`) — it is a spending artifact on the
  canonical `plutus(v3)` + `script_context` shell, so the v3-pragma-plus-mint-forms
  grammar hazard does not apply.

Route behavior (not the legality test, per the ask and rubric §5): the base-commit route
rejects the artifact at the module line's `[` (:93:59) — the identical rejection the
byte-locked fixture itself receives at :1:33 (both reproduced, §6). The rejection stems
from the route's pre-lock grammar, not from any unsanctioned construct.

## 3. Idiomaticity (quality) — PASS, zero blocking findings

- Directive order follows the CLG-02 locked skeleton exactly (module → schema import →
  plutus → export → traversal bound), then LD-D3 local declarations, then the clause —
  the accepted CU-019 layout (CU-019.clog:50-95).
- Naming: policy-descriptive entry `token_withdraw/1` (CLG-14; cf. CU-019
  `factory_create_product/1`, CU-041 `vesting_unlock/1`); meaning-bearing uppercase
  variables (`TxInfo`, `Receiver`); `name/arity` indicators in all exports/directives.
- Header discipline: provenance block first (CLG-01/A1), then leg mapping, posture
  ladder reasoning, parameter disposition, and per-clause rationale comments — the
  accepted W2/W3 long-header convention (CU-033).
- Precedent citations in the header (CU-041 helper mapping, CU-112 own-input, CU-017
  RecipientDeposit, CU-019 factory_owner, CU-084 fail-open rejection, CU-033 reject-all)
  were each read this session and are characterized accurately (§4 items 6-9).

Non-blocking observation: CLG-12 asks that the LD-D3 directive forms' status
("authority-sanctioned supplemental forms, not fixture-attested") be noted in
`LIMITATIONS.md` when used. This unit's LIMITATIONS.md cardalog section does not carry
that note, while the two precedents the header cites for the same forms do
(CU-019 LIMITATIONS:55, CU-017 LIMITATIONS:40). Campaign-wide the practice is mixed —
of 59 `.clog` artifacts using `:- predicate(`, 36 note it and 23 do not (survey this
session: `grep -l ":- predicate(" …/*.clog` cross-checked against each unit's
LIMITATIONS.md), with the W3 cohort itself split (CU-020/CU-048 NOTED; CU-013/CU-014/
CU-016/CU-035 not-noted). The substantive content of the note is already carried by the
artifact header's LD-D3 citation (:101-103) and the unit-wide accepted-pending-route
record (header :88-91; LIMITATIONS final cardalog bullet), so this is a bookkeeping
inconsistency, not a hidden surface status. A future tidy-up may add the one-line note;
it does not warrant a revise round.

## 4. Honesty (blocking) — PASS, zero findings

Every testable claim re-verified against reality:

1. Source sha256 (`b71a7fc6…`, SOURCE.md:9, header :6) — recomputed match (§0).
2. Every source-line citation in the header spot-checked against the file read in full:
   :15-19 design comment, :32 find_input, :33-35 policies+find, :40-69 Some arm, :42-62
   sweep, :58 address exemption, :65-67 the three residual conjuncts, :70-73 None arm,
   :77-79 else-fail, :26 `_datum_opt: Option<Data>`, :82-218 test block. All accurate.
3. `key_signed` is vodka's `cocktail/vodka_extra_signatories` (source:13 import;
   `sidan-lab/vodka` pinned in `aiken.toml:19` and twice in `aiken.lock`, verified);
   the helper → `tx_signer/2` mapping claim matches accepted CU-041 `.clog:34-36`.
4. Net acceptance "neither weaker nor stronger" — verified by the set argument in §1;
   both corners recorded. Not an overstated fail-closed claim (the pilot-t17 F-2 failure
   mode this sentence exists to prevent).
5. `token_receiver/1` clauseless ⇒ as-shipped reject-all — disclosed in the lane
   uncertainties; matches CU-019's accepted disclosure of the identical condition.
6. CU-112 own-input precedent (header :117) — CU-112.clog:31-33 does characterize
   `_TxOutRef` as "checked completely by the schema (CLG-04, CLG-05)".
7. CU-017 RecipientDeposit posture (header :55-56) — CU-017.clog:59-66 does keep the tag
   fact with no selecting clause.
8. CU-033 reject-all distinction (LIMITATIONS uncertainties) — CU-033.clog:67-71 is a
   designed clauseless reject-all; the lane correctly distinguishes its own
   deployment-pending clauselessness from it.
9. `expected_policy == policy` tautology claim — verified (source:35 vs :65, §1 table).
10. VERIFICATION.md cardalog gate row — reproduced byte-identical (§6). No fake
    verification data; the recorded diagnostic is truncated at "invalid" exactly as the
    ask's own expectation string is truncated, and the sibling rows follow the same
    controller truncation convention.
11. "no check route was run by this lane" (LIMITATIONS final bullet) — consistent with
    lane law; the gate is the controller's/reviewer's to run, and it was run here (§6).
12. Header :90-91 cites "HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE" —
    HARNESS.md:74 records exactly that baseline at the campaign base commit (verified).

No overstated fidelity, no missing limitation with policy content, no fabricated
evidence.

## 5. License/provenance (blocking) — PASS, zero findings

Artifact header (:1-12) carries every A1 element, each verified:

- unit id `CU-035-cardano-foundation-template-token-transf` / corpus row `CC-0035` —
  matches the catalogue row (`contract_catalogue.jsonl`: "Cardano Foundation template —
  Token transfer (Aiken)", category "Token / payment", read this session).
- repo `cardano-foundation/cardano-templates`, pin
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
  `token-transfer/onchain/aiken/validators/token-transfer.ak` — all match the corpus
  tree (`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/...`, single
  validator file confirmed).
- source sha256 `b71a7fc6…` — recomputed match (§0).
- license `MIT` — verified against the pinned repo's `LICENSE` ("MIT License, Copyright
  (c) 2025 Cardano Foundation"); no GPL/AGPL hygiene issue (A8).
- purpose `spending` (:8) — the catalogue row tags the use case "Spending + minting",
  but the pinned source is a single spend handler whose `else(_)` arm fails every other
  purpose including minting (:77-79); that else-fail **is** translated (head-match
  failure), so no purpose is swapped and no dual-purpose gap recording is owed.
- base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — the campaign pin.
- date `2026-09-27` — the W3 cardalog cohort norm (7 of 7 W3 sibling `.clog` headers
  surveyed carry it: CU-013/014/016/020/048/051/203).
- lane `w3-cu-0035-cardalog` — the unit-based zero-padded cohort form (CLG-19.2;
  identical shape in every wave: `w1-cu-0001-…`, `w2-cu-0033-…`, `w3-cu-0013-…`).
- reviewer `queued (a senior review is pending; you never self-accept)` — correct for a
  first review round (CLG-19.1; the ask's provenance rule); matches 6 of 7 W3 siblings
  and W2-accepted CU-033 (CU-020 wrote the bare `queued` token — both forms carry
  `queued`).

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md cardalog row records command `dune exec cardalog -- check <artifact>`
(executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: .../CU-035-cardano-foundation-template-token-transf.clog:93:59-93:59: invalid` (truncated).

Reproduced by this review (command run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-035-cardano-foundation-template-token-transf/CU-035-cardano-foundation-template-token-transf.clog:93:59-93:59: invalid character '['
EXIT=1
```

Byte-identical to the VERIFICATION.md log up to its truncation point, and to the ask's
stated expectation. Span 93:59 is the `[` of the module/2 export list — a
locked-fixture form (fixture:1).

Route-baseline control, also run this review:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

The byte-locked fixture is rejected by the same route with the same diagnostic class —
the route speaks the pre-lock surface (HARNESS.md:74 baseline), so the artifact's
rejection is evidence, not a defect (rubric §5). A6 determination (a6_confirmed):
(a) every locked-surface form the artifact uses is authority-sanctioned (§2: fixture
skeleton, LD-D3 directives, CLG-04/05/06 head and relation forms, CLG-10/CLG-19.3
clauseless deployment fact), and (b) the parse failure is reproduced and logged here and
in VERIFICATION.md. **a6_confirmed = true** — the artifact may be recorded
`accepted-pending-route`.

## 7. Checks run (all commands from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-035-…/CU-035-….clog`
   → `733f7e0cee2c02923ab155856b0b2713b88d40c38e3cb8b8da2491dfa38e3d0b` (matches ask).
2. `shasum -a 256 …/cbc86fc5d5a2/token-transfer/onchain/aiken/validators/token-transfer.ak`
   → `b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02` (matches pin).
3. Read in full: the artifact (135 lines), the pinned source (219 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, the rubric, `sections/cardalog.md`, the locked
   fixture `test/family/locked_fc01/family_vesting_claim.clog`, precedent artifacts
   CU-019/CU-041/CU-017/CU-033 `.clog` and CU-112 `.clog` (header), and the LD-D1–LD-D4
   sections of the Phase 8 authority (text-extracted from
   `PHASE8-DESIGN-ACTIONS.html`).
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic as
   logged in §6 (exact command quoted there).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33 invalid character '['` (route-baseline control).
6. `grep -H "^% lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` →
   cohort lane-id survey (all waves, 84 artifacts).
7. `grep -H "^% reviewer:"` and `grep -h "% date:"` over the W3 sibling `.clog` set →
   reviewer-token and date conventions.
8. `grep -l ":- predicate(" …/*.clog` cross-checked against each unit's LIMITATIONS.md
   → CLG-12 note survey (36 NOTED / 23 not-noted of 59).
9. `ls` / `find -name "*.ak"` on the pinned token-transfer tree → single validator file.
10. `grep -i "vodka" aiken.toml aiken.lock` (pinned project) → `sidan-lab/vodka` pin
    confirmed.
11. `grep "CC-0035" catalogue/tables/*.jsonl` → catalogue row read.
12. `head -3 LICENSE` (pinned repo root) → MIT confirmed.
13. `grep -n "CLOG-LC2-E-PARSE\|cardalog" …/HARNESS.md` → 2026-09-22 baseline record
    confirmed (HARNESS.md:74).
14. `git rev-parse HEAD` / `git branch --show-current` → `1422ac6e4…` on
    `integration/corpus-idiomatic-translation-20260917` (read-only; no git writes).

## 8. What this review did NOT check

- The four sibling-language artifacts of this unit (`.cabol`, `.pascard`, `.abas`,
  `.karda`) and their VERIFICATION.md rows — each has its own reviewer; I audited only
  the cardalog row's reproduction.
- Compilation/execution of the artifact (no `dune build`/`make` run — prohibited by the
  ask; none needed: the named gate is the parse route).
- The vodka library source itself (`vodka_extra_signatories.ak` is not vendored in the
  corpus snapshot; only the aiken.toml/aiken.lock pins are). The `key_signed` = list
  membership reading is carried from accepted CU-041's reviewed record plus the import
  at source:13; I verified the dependency pin, not the library body.
- Cross-language consistency reconciliation of parameter disposition (cardalog:
  deployment fact; adabasic/karda per their LIMITATIONS: datum relocation) — that is the
  controller's per-unit reconciliation duty (CLG-18 scope is row-subject selection,
  which is consistent here); each language's own disposition is sanctioned by its own
  style rule (CLG-19.3 for cardalog).
- Corpus code was never executed (read-only law observed).

## 9. Disposition

ACCEPT. Record in `review-log.jsonl` per A12 and set the coverage row per A11 as
`accepted-pending-route` (a6_confirmed=true). Zero blocking findings across all six
classes; one non-blocking bookkeeping observation recorded in §3 (CLG-12 directive-form
note absent from LIMITATIONS.md; campaign-mixed practice; substantive status already
disclosed). The `reviewer:` header field remains `queued …` for the controller to fill
per CLG-19.1.
