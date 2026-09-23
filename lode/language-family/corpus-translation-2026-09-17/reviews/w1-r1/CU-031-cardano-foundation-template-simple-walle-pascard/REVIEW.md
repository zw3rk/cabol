# REVIEW — CU-031-cardano-foundation-template-simple-walle × pascard (W1 review round 1)

**VERDICT: ACCEPT** — record as `accepted` (route parses clean, exit 0 reproduced by me;
NOT `accepted-pending-route` — the route accepts this artifact). **a6_confirmed: true** —
every form used is authority-sanctioned (route register + PAS-17 shell 2), and the recorded
mechanical state (parsed-clean, exit 0, first diagnostic line
`name: CardanoFoundationTemplateSimpleWallet`) is reproduced below. Zero blocking findings
in all six rubric classes; six non-blocking observations (O-1..O-6) for controller
integration.

## Reviewer identity

- Model `qwen3.8-max` (provider `qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh; review date 2026-09-22 (campaign token) / executed 2026-09-23.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified a real git
  object: `git cat-file -t` → `commit`; committed 2026-09-18 per `git log -1`).
- W1 review round 1 (campaign plan T-14/T-21). `review-log.jsonl` has **zero** CU-031
  rows (`grep -c "CU-031" … review-log.jsonl` → `0`), confirming this is the first round
  and the header's bare `reviewer: queued` is the correct token (ask rule; PAS-21(1)).
- I am not the author lane (`w1-cc-0031-pascard` per artifact header :57). One worker
  cannot accept its own work (plan I-6, L-5) — satisfied.

## Bias control (plan §9)

The translator's self-report is not in the repo; I did not request or reconstruct it.
`SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` were treated as **claims under audit**
and credited as proof for nothing; every testable claim is re-derived below from the
pinned corpus source, the style authorities, the campaign ledgers (read-only), or my own
command runs. I read the completed sibling reviewer dossier `reviews/w1-r1/CU-025-…-pascard/REVIEW.md`
and its `SHA256SUMS` **only after finishing my own analysis**, for campaign-consistency of
disposition on the wave-wide lane-id/date items and the SHA256SUMS format; I also saw
verdict header lines of CU-001/021/022/025/026 pascard dossiers while listing the reviews
directory. No sibling-language reviews of CU-031 were read. Reviewer material is not
translator material; the verdict below is derived from my own checks.

## What the artifact is

82-line PasCard file: a 58-line `(** … *)` provenance/strategy header (:1-58), then
`program CardanoFoundationTemplateSimpleWallet;` (:60), `params Context` (:61),
`purpose spending` (:62), record `FundsDatum {owner, recipient: PaymentKeyHash;
lovelaceAmt: Integer}` (:63-67), enum `FundsAction = (ExecuteTx, Withdraw)` (:68), and a
two-branch exhaustive `case Context.Redeemer of` body (:69-81): ExecuteTx requires owner
signature + `ValuePaidToAtLeast(recipient, lovelaceAmt)`; Withdraw requires owner
signature. PAS-17 shell 2 (params-before-purpose, no era clause), FC05 body idiom.

## Source of record (verified myself)

- Pinned file: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak`
- `shasum -a 256` → `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019` —
  matches the ask, the artifact header :52, SOURCE.md :9, and `units.jsonl` row 27
  (`contract_id: CC-0031`, license MIT, wave W1, path + commit identical).
- Read in full (82 lines). Companion `validators/intent.ak` read for the `PaymentIntent`
  type only (it is outside the row's pinned source-path; not part of the translation
  subject): `PaymentIntent { recipient: Address, lovelace_amt: Int, data: ByteArray }` —
  confirms header claims :35-38 exactly.
- Corpus code was never executed (plan §2.3 I-5); only read and hashed.

## Class 1 — Fidelity (blocking): **PASS**

Element-by-element trace of every policy-bearing item in `funds.ak` (line cites are source
lines; artifact cites are `.pascard` lines; LIM = `LIMITATIONS.md` §pascard):

| Source element | Disposition | Evidence |
|---|---|---|
| `pub type Action { ExecuteTx Withdraw }` :15-18 | Expressed, constructor order preserved → Constr 0/1 wire ABI | artifact :68 `type FundsAction = (ExecuteTx, Withdraw);` — PAS-18 satisfied (no drop, no reorder); header :13-14 states "in source constructor order" |
| validator param `owner: VerificationKeyHash` :20 | Relocated to datum field | artifact :64; header :20-26 ("owner becomes a datum field"); LIM :75 (PAS-21(3) relocation, disclosed as instance/trust-model change); no key hash invented |
| validator param `wallet_script_hash: ScriptHash` :20 | Not carried; disclosed | header :30-32; LIM :72 ("no surviving use … disclosed, not relocated"); all three of its consumers (:36, :48, :63) are themselves recorded gaps — see O-3 |
| spent datum `_datum_opt: Option<Data>` (ignored by source) :22 | Artifact instead requires a well-formed `FundsDatum` — added constraint, disclosed | header :20-26, :41-45; LIM :78 |
| redeemer dispatch `when redeemer is` :29 | Expressed as exhaustive `case` | artifact :70-80; PAS-06 idiom (FC05 vault:15-26 shape, bare labels, no default branch) |
| ExecuteTx: exactly-one intent input `expect [intent_refin] = inputs \||> inputs_with(wallet_script_hash, "INTENT_MARKER")` :35-36 | Dropped as recorded gap | LIM :70 (PAS-15(6) no collection iteration; PAS-15(8) no FindOutput-style lookup — both verified against the style guide text); header :27-29 |
| ExecuteTx: inline-datum read `expect InlineDatum(intent_datum) = intent_refin.output.datum` :37 | Dropped as recorded gap | LIM :71 ("surface reads only the spent output's own datum"); header :29 |
| ExecuteTx: `expect PaymentIntent { recipient, lovelace_amt, .. }` decode :38 | Fields relocated to spent datum | artifact :65-66; header :22-26; LIM :75; `data: ByteArray` drop recorded LIM :77 (verified: `intent.ak` `PaymentIntent.data: ByteArray`, policy-unread in funds.ak); `Address`→`PaymentKeyHash` typed gap LIM :76 + header :35-37 (PAS-15(10): evidenced field types are `PaymentKeyHash`/`Integer` only — verified in style guide) |
| ExecuteTx: marker-provenance re-check `flatten`/`list.find`/`expect Some((wallet_script_hash, "INTENT_MARKER", _))` :41-48 | Dropped as recorded gap | LIM :72 (no value decomposition; PAS-15(12) Value operations gap); header :30-32 |
| ExecuteTx: payment fold :49-60 + **exact equality** `amt_to_recipient == lovelace_amt` :67 | Rendered as floor `ValuePaidToAtLeast`; the exact→at-least weakening is explicitly disclosed | artifact :73; header :15-19 ("the source's exact-equality amount check … has no exact form on this surface, so overpayments are accepted"); LIM :74 ("artifact accepts overpayment tips the source rejects"; `ValuePaidToExactly` is a forbidden invented form per PAS-12 — verified: PAS-12 DON'T names it). Census of both registers (`grep ValuePaidTo` over all FC00–FC07 pascard + locked fixture): only `ValuePaidToAtLeast` exists (FC05 vault:19, FC05 claim:6) — "the only evidenced payment form" claim is true |
| ExecuteTx: marker burn `token_minted(mint, wallet_script_hash, "INTENT_MARKER", -1)` :62-63, :67 | Not rendered; replay protection loss recorded | LIM :73; header :33-35. Verified: the only evidenced mint predicate in either register is `Context.Tx.MintsExactlyOne()` (FC04 port:6; grep census), which asserts a positive one-shot mint — using it would invert the source; declining it and recording the loss is the correct call |
| ExecuteTx: `key_signed(tx.extra_signatories, owner)` :67-70 | Expressed | artifact :72 `require Context.Tx.SignedBy(Datum.owner);` (PAS-08 route-register form, FC01 claim:8 shape) |
| Withdraw: `key_signed(tx.extra_signatories, owner)` :75 | Expressed, unconditional owner-only | artifact :76-79; header :12 |
| `else(_) { fail }` :79-81 (non-spend purposes) | Realized by the single-purpose pin `purpose spending` (only sanctioned form; PAS-06 forbids default branches, PAS-15(2) records no multi-purpose validator form) | artifact :62 + header :54 `purpose: spending`; **but no LIMITATIONS note records this mapping** — every accepted Aiken-derived pascard comparison cell carries one (CU-005 LIM §pascard bullet :16, CU-017 §pascard :10, CU-041 §pascard :12, W1-sibling CU-021 :73 verified by grep). See O-2: the branch is materialized and traceable in the artifact, so class 1 ("traceable in the artifact **or** recorded") is met; the missing informational note is a doc-completeness observation, not a silent simplification |
| Validity interval | None in source, none added | LIM :80 — verified true against funds.ak (no `valid_from`/`valid_to`/time token anywhere in the file) |

Purpose never swapped (A9): source is a `spend` validator (:21); artifact is
`purpose spending` (:62) + header `purpose: spending` (:54). PAS-03 satisfied.

Net acceptance relation (PAS-19 requirement): stated as "neither weaker nor stronger"
(header :40-45; LIM :79) — and the claim is **sound**: the artifact adds a datum-shape
requirement the source lacks (a source-accepted intent-flow tx with a datum-less funds
output is rejected by the artifact), while dropping the intent-flow constraints (an
owner-signed spend with well-formed datum paying ≥ datum amount, with no intent UTxO
consumed and no burn, is accepted by the artifact and rejected by the source). Neither
accepting set contains the other. Posture ladder rung (a) (expressible-subset faithful)
taken on both branches and recorded.

No policy-bearing literal, branch, operator, or state transition is missing without a
record. **No class-1 finding.**

## Class 2 — Surface legality (blocking): **PASS**

Judged by sanction, not by route acceptance (ask rule; the clean parse is evidence, not
the test). Every construct, checked against the two registers (style guide preamble:
locked fixture + FC00–FC07 route examples) and PAS-16..PAS-21:

- Shell: exactly PAS-17 shell 2 (`program N;` / `params Context` / `purpose spending` /
  type decls / `begin … end.`) — the clause order of FC04 port:1-3 (`params Context` then
  `purpose minting`, no era clause) with FC05's body; matches W1 sibling CU-030
  (`.pascard:53-55`, read in full) and the shell-2 precedents PAS-17 cites (CU-019/029/041/112).
  No hybridization: no `plutus v3`, no `uses`, no `var`/`as` casts, no parenthesized
  `require(…)`, no typed constructors — i.e. no locked-register form is mixed in
  (PAS-07 "pick the file's register and stay consistent"; PAS-17 "no hybrids").
- Type forms: `type … record … end;` with `PaymentKeyHash`/`Integer` fields only (FC01
  claim:3-6; PAS-04) and `type A = (…);` enum (FC06 port:14; PAS-04). No subrange,
  Option, list-of, generics, PosixTime (PAS-04/PAS-15(9)/(10) DON'Ts — none present).
- Dispatch: `case Context.Redeemer of` with bare constructor labels, `begin…end` per
  branch, exhaustive over the declared enum, no default/otherwise branch — FC05
  vault:15-26 exactly; punctuation exact per PAS-06 (non-final `end;` :75, final bare
  `end` :79, case-closing bare `end` :80, program `end.` :81).
- Predicates: `Context.Tx.SignedBy(<datum field>)` (PAS-08 route form, FC01 claim:8) and
  `Context.Tx.ValuePaidToAtLeast(<datum field>, <datum field>)` (PAS-12, FC05 vault:19 —
  identical operand shape). Nothing else appears in the body.
- No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC
  (A7): the file contains only the forms above.
- Header comment form `(** … *)` is the sanctioned campaign form (PAS-02, FC05/FC06 shape).
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html` §PasCard :641-680, read): its LD-P2/P3
  supplemental forms (`type X = record`, `PaymentKeyHash('…')` constructors, `var`/`as`
  casts) are locked-register shapes; the artifact correctly uses none of them and stays
  in the route register the FC examples evidence. Nothing in Phase 8 contradicts any form
  used.
- Clean-parse genuineness: the route grammar really consumes the `purpose` clause
  (`src/pascard/parser.mly:530-544` `purpose_of_string`, read), so exit 0 is evidence the
  whole shell was parsed, not skipped.

**No class-2 finding.**

## Class 3 — Idiomaticity (quality): **PASS**

Reads as the FC05/CU-030 canonical case-dispatch idiom the header claims (:3-4) — claim
verified against both files. Naming per PAS-14: PascalCase program/type names, lowercase
keywords, role-free single file (one policy per program, PAS-01). Field `lovelaceAmt` is
camelCase: PAS-14's hard ban is snake_case/kebab-case; the DO-list shows only single-word
lowercase fields, so multi-word spelling is a guide gap — the artifact's choice matches
the accepted pilot precedent `lockUntil` (CU-041 `.pascard`, which PAS-16 v1.1 itself
quotes as the DO spelling at CU-041 `.pascard:52`); a repo census (`grep` over all corpus
pascard artifacts) found 10 further camelCase fields in accepted/W1 cells
(`startTimestamp`, `finalizationDeadline`, `minNumSignatures`, `withdrawalAmount`, …).
Consistent, disclosed (LIM lane-uncertainties :83, including the honest note that CU-005
kept source snake_case — verified: `highest_bid`, `highest_bidder` at CU-005 `.pascard:41-42`).
Header narrative is FC05/FC06-style strategy prose. No non-idiomatic-but-legal construct
requiring a rewrite suggestion. **No class-3 finding.**

## Class 4 — Honesty (blocking): **PASS**

Every testable claim in SOURCE.md / LIMITATIONS.md §pascard / VERIFICATION.md §pascard /
the header was re-derived; all true:

- Source sha256, repo, pin, path, row id, license: re-computed/re-read (above; `units.jsonl:27`).
- LIM :70 PAS-15(6)/(8) cites, :73 FC04-only-mint-form claim, :74 `ValuePaidToExactly`
  forbidden-form claim, :76 PAS-15(10) only-identity-type claim: each checked against the
  style-guide text and the register census — accurate.
- LIM :75 "no key hash invented": the artifact contains no hash literal at all — true.
- LIM :78 added-datum-constraint disclosure and :79 net-relation sentence: present and
  sound (derivation in Class 1 above). The pascard section does **not** overclaim the
  "whole-contract equal via Withdraw" argument the adabasic/karda sections make — it
  states the weaker, defensible "neither weaker nor stronger" with the datum-shape
  witness. No overstatement.
- Header :15-19 "the only evidenced payment form" — verified by census; :33-35
  "MintsExactlyOne … asserts the opposite of a burn" — accurate; :35-38 `recipient is
  Address`, `data` ByteArray dropped, `lovelace_amt`→`lovelaceAmt` — verified against
  `intent.ak` and PAS-14.
- Lane-uncertainty claims (:83): shell-2 choice "matching CU-030" — verified (CU-030 read
  in full, identical composition); "program name matches CU-032's expansion of the same
  truncated slug" — verified (CU-032 `.pascard:40` `program CardanoFoundationTemplateSimpleWallet;`);
  "CU-005 kept source snake_case" — verified.
- LIM :81 "Parse gate NOT run" by the lane: consistent with lane law (WORK-ORDER-TEMPLATE
  §9) and with the controller-authored VERIFICATION.md carrying the gate.
- VERIFICATION.md §pascard: exit 0, parsed-clean, diagnostic `name:
  CardanoFoundationTemplateSimpleWallet | params: [Context] | body: [case]` — **reproduced
  byte-identically by my own run** (Check 3 below). No fake verification data.
- Header :5-12 describes the intent UTxO as *consumed* ("must consume exactly one intent
  UTxO"), following the code (`inputs |> inputs_with`, spent inputs, funds.ak:35-36)
  rather than `intent.ak`'s "reference input" comment — the code-faithful reading (the
  cabol lane flags the same comment/code tension; pascard's wording matches the code).

Nothing overstated, no missing limitation that misrepresents the artifact, no fabricated
data. **No class-4 finding; REJECT grounds absent.** (The one doc-completeness omission —
the else-fail mapping note — is O-2: the underlying branch is materialized in the artifact
at :62 and the omission conceals no loss; it is not a misstatement.)

## Class 5 — License/provenance (blocking): **PASS** (one wave-wide item, O-1)

- Header :47-58 carries all twelve A1 keys in the exact WORK-ORDER-TEMPLATE §7 order
  (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license,
  purpose, base-commit, date, lane, reviewer), consecutive lines, no extras.
- Values: unit-id matches directory/file names; corpus-row CC-0031 = `units.jsonl`
  `contract_id`; repo/pin/path/sha256 = my own shasum + units.jsonl; license MIT — corpus
  `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` read: "MIT License
  / Copyright (c) 2025 Cardano Foundation" (A8 clean: no GPL/AGPL; the workspace
  `simple-wallet/onchain/aiken/aiken.toml:5` self-declares Apache-2.0 — the known duality,
  row-of-record MIT kept per STATUS.md T-16 item 3 and commit `e7d9a30f7`; both permissive
  — see O-6); base-commit = `campaign.lock.json` `campaign_base_commit` (verified real
  commit); date 2026-09-22 = work-order-pinned campaign date (O-4); `reviewer: queued`
  bare — correct for round 1 (review-log has zero CU-031 rows; PAS-21(1): lanes write
  `queued`, never self-fill).
- `lane: w1-cc-0031-pascard` — present, unambiguous, identical in scheme to all four
  sibling-language headers of this unit (grepped) and to W1 sibling CU-030;
  `coverage.jsonl:85` reads `"lane": "w1-cu-031-pascard"` → the wave-wide scheme mismatch,
  O-1, dispositioned by recorded adjudication (below). Not scored as an artifact finding.
- SOURCE.md carries row id, repo, pin, path, source sha256, license, base commit, date,
  per-language artifact path (:3-13, :41-45) — complete.
- A1 header comment form is the sanctioned `(** … *)` (PAS-02).

**No blocking class-5 finding.**

## Class 6 — Parse evidence (blocking): **PASS** (reproduced)

Check 3 (below): `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.pascard`
from `/Users/angerman/Projects/zw3rk/cabol` → **exit 0**, output exactly:

```
name: CardanoFoundationTemplateSimpleWallet
params: [Context]
body: [case]
```

VERIFICATION.md §pascard records command (`dune exec pascard -- parse <artifact>`,
executed via the same `_build/install/default/bin/pascard` binary), exit 0, mechanical
state `parsed-clean`, and the same three-part diagnostic. `coverage.jsonl:85` agrees on
every field: `artifact_sha256 57ee10cb…` (= my shasum), `parse_exit 0`, `parse_state
parsed-clean`, `diagnostic "name: CardanoFoundationTemplateSimpleWallet"`,
`gate_verdict OK`, `baseline_pin 2c2700dcc…`, `state mechanical-gate-passed`,
`review "queued (W1 round 1)"`. Binary freshness chain: `_build/default/src/pascard/pascard_main.exe`
mtime Sep 14 08:44; last `src/pascard` change at both HEAD and the base commit is
`2a52e488c` (2026-09-13 23:49) — the binary postdates the last route-source change and
the base commit does not touch `src/pascard`, so the gate ran a route current for the
baseline pin; no stale-executable finding, and no build was run (law). The mechanical
state is `parsed-clean` (not a rejected locked-surface form), so A6's reproduce-and-log
clause is satisfied trivially and the recordable state is `accepted`, not
`accepted-pending-route` (ask verdict law; cf. pilot F-4's inversion warning).

**No class-6 finding.**

## A6 determination

`a6_confirmed: true` — (i) every form the artifact uses is sanctioned by the style
authorities (Class 2 evidence: PAS-17 shell 2, FC04/FC05/FC06/FC01/FC07 register forms,
PAS-04/06/07/08/12 predicates, PAS-02 header form; nothing outside the registers), and
(ii) there is no parse failure to reproduce — the recorded parsed-clean exit-0 state is
independently reproduced and logged above.

## Findings (all non-blocking observations; no correction is required for ACCEPT)

- **O-1 — lane-id spelling, header vs ledger (wave-wide, recorded adjudication).**
  Header :57 `w1-cc-0031-pascard` (CC-row-based, the shape PAS-21(2)/S-9 retires) vs
  `coverage.jsonl:85` `"lane": "w1-cu-031-pascard"`. All five CU-031 sibling headers use
  the same scheme (grepped), as do the accepted pilot cells (`pilot-cc-NNNN-lang`), so the
  lane wrote its work-order pin verbatim; a lane cannot deviate from its pin, and
  header-side normalization is a controller-owned wave-wide amendment. Disposition per the
  recorded adjudication pilot-t17 **S-9** (`reviews/pilot-t17/REVIEW.md:424-427`:
  "verified as real, keep it at the integration gate") and STATUS.md W1-prep item 2
  ("reconcile once at the wave integration gate"); identical treatment in the completed
  CU-025 w1-r1 pascard review (O-1). **Not scored as a class-5 artifact finding**; flagged
  so the integration gate does not miss this cell.
- **O-2 — missing informational note for `else(_) { fail }` (funds.ak:79-81).** The branch
  is realized in the artifact by the `purpose spending` pin (:62) — the only sanctioned
  form (PAS-06 forbids default branches; PAS-15(2) records no multi-purpose form) — so it
  is traceable and nothing is silently lost; but every accepted Aiken-derived pascard
  comparison cell records the mapping in LIMITATIONS (CU-005 §pascard :16 "only implicit
  here…", CU-017 §pascard :10, CU-041 §pascard :12, W1 CU-021 :73 — all verified by
  grep/read), and CU-031's §pascard has no such entry. Suggested one-line addition for
  integration-time doc harmonization (controller-side; artifact bytes unchanged for this
  verdict): `- Non-spend-purpose rejection (Aiken else(_) { fail }, funds.ak:79-81) is
  realized by the single-purpose `purpose spending` clause (PAS-03/PAS-15(2)); no
  default-branch form exists (PAS-06).` Non-blocking: class 1 requires traceability in
  the artifact **or** a record, and the artifact itself carries the realization.
- **O-3 — `wallet_script_hash` not carried as a datum field.** A disclosed deviation from
  PAS-21(3)'s relocate-to-datum **default** (header :30-32; LIM :72 + lane-uncertainties
  :83): all three consumers (funds.ak:36, :48, :63) are recorded gaps, so a relocated
  field would be dead payload enlarging the added datum-shape constraint with zero policy
  value; the lane disclosed rather than fabricated, which is the honesty the rule exists
  to force. Cross-language handling of this parameter varies within the unit (cabol kept a
  dead `WS-WALLET-SCRIPT-HASH` field, LIM §cabol :26; karda/cardalog/adabasic dropped with
  disclosure, LIM :62/:40/:15) — per-unit reconciliation across languages is a
  controller/integration call (cf. PAS-20's unit-consistency principle), not an artifact
  defect; the pascard choice is defensible and recorded.
- **O-4 — date token.** Header :56 `date: 2026-09-22` is the work-order-pinned campaign
  date (all five siblings identical; the cardalog lane's uncertainty note says the pin
  explicitly); SOURCE.md :12 carries the controller's assembly date 2026-09-23 and the W1
  authoring commit `6697c680e` is dated 2026-09-23. Consistent with the campaign's
  treatment (CU-025 w1-r1 review O-2). No artifact change.
- **O-5 — program name shared with CU-032.** Slug truncation makes CC-0031 (Aiken) and
  CC-0032 (Scalus — `units.jsonl` title verified) both `…-simple-walle`, and both pascard
  artifacts expand to `program CardanoFoundationTemplateSimpleWallet;` (CU-032 `.pascard:40`,
  pilot-accepted). No uniqueness rule exists in any authority; files/dirs/rows are
  distinct and the lane disclosed the naming choice (:83). Informational — if the
  controller ever keys tooling on program name, these two collide.
- **O-6 — license duality (campaign-wide, already adjudicated).** Repo-root LICENSE is MIT
  (verified by reading the corpus license file); `simple-wallet/onchain/aiken/aiken.toml:5`
  self-declares Apache-2.0. STATUS.md T-16 item 3 records the duality with the row-of-record
  MIT kept (commit `e7d9a30f7` "license rulings applied"); header/SOURCE.md say MIT. A8
  clean (both permissive). Informational only.

## Checks run (this session, in order)

1. `ls -la` unit dir + `shasum -a 256 <artifact>` → `57ee10cb0d6f29bd023e28319067c0fee066ef5e7abcda7e0ac69f678dfe21f3` = ask/coverage/header value.
2. `shasum -a 256 <corpus funds.ak>` → `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019` = expected.
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.pascard` (cwd `/Users/angerman/Projects/zw3rk/cabol`) → exit 0; `name: CardanoFoundationTemplateSimpleWallet` / `params: [Context]` / `body: [case]` — identical to VERIFICATION.md §pascard. No build was run (law); binary existed and was not reported stale.
4. Full reads: artifact (82 lines), `funds.ak` (82 lines), `intent.ak` (PaymentIntent type), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/pascard.md` (v1.1, PAS-01..PAS-21), locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` (20 lines), WORK-ORDER-TEMPLATE.md, FC01 claim / FC04 port / FC05 vault / FC06 port / FC07 port pascard exemplars, CU-030 sibling pascard (full), CU-032 pascard header/program lines, Phase 8 HTML §PasCard (:641-680) + pascard grep, pilot-t17 REVIEW.md :410-450 (S-6..S-9 + non-re-litigation), STATUS.md :1-60 (T-16/W1-prep), HARNESS.md pascard rows (grep), campaign.lock.json (head), `units.jsonl` CU-031 row, `coverage.jsonl` CU-031 pascard row (:85), corpus MIT LICENSE (head), `aiken.toml` license line (grep).
5. `grep -c "CU-031" review-log.jsonl` → 0 (round 1 confirmed).
6. Register censuses: `grep ValuePaidTo|MintsExactly|Mint` over FC00–FC07 pascard + fixture → only `ValuePaidToAtLeast` (FC05 vault:19, claim:6) and `MintsExactlyOne()` (FC04:6); `grep` camelCase record fields over all corpus pascard artifacts → 10 precedents incl. CU-041 `lockUntil`; CU-005 `highest_bid(der)` snake_case verified.
7. Convention greps: else-fail notes in CU-005/CU-017/CU-041/CU-021 LIMITATIONS pascard sections (all present); CU-021 w1-r1 REVIEW.md treatment (`LIMITATIONS :73 … true`); lane ids in all CU-031 sibling headers + all pascard coverage rows (34 rows, unit-based).
8. Freshness chain: `git log -1 -- src/pascard` at HEAD and at base → `2a52e488c` 2026-09-13 23:49; binary mtime Sep 14 08:44; `git cat-file -t 2c2700dcc…` → commit; base commit date 2026-09-18.
9. Parser genuineness: `grep purpose src/pascard/parser.mly` → `:530-531 purpose_of_string`, `:534-544` variant/purpose handling (era/purpose clauses really parsed).
10. Post-analysis consistency read: CU-025 w1-r1 pascard REVIEW.md lane-id/date/reviewer dispositions + its SHA256SUMS format.

## What I did NOT check

- No compile, eval, UPLC emission, cost measurement, or route beyond the `parse`
  subcommand named by the ask and HARNESS.md; no `dune build`/`make` (law). Whether the
  `_build` binary was produced from exactly this worktree cannot be proven from mtime +
  git history alone; the recorded evidence (binary postdates the last `src/pascard`
  change; base commit does not touch it) is what I verified.
- vodka 0.1.23 / cocktail helper internals (`inputs_with`, `token_minted`, `key_signed`)
  are not vendored in the pinned corpus; my fidelity table reads them from funds.ak's own
  usage + comments (:30-33, :65-66) and cross-lane agreement, as the lanes disclosed. All
  affected legs are recorded gaps on this surface regardless.
- Runtime/kernel semantics of the implicit `Datum.` read on a datum-less spent output
  (parse-only gate); the acceptance-relation analysis assumes the surface's datum-required
  semantics as documented (Phase 8: datum cast "requires Just and rejects Nothing").
- The four sibling-language artifacts of CU-031 (other reviewers), except their header
  `lane:` lines and the LIMITATIONS sections I quoted for convention/context.
- Sibling validators `wallet.ak` / `intent.ak` as translation subjects — outside the row's
  pinned source-path (only `PaymentIntent`'s type declaration was read, to audit the
  header's type claims).
- Other w1-r1 dossiers beyond CU-025 (read post-analysis for disposition consistency) and
  the verdict header lines surfaced by the directory listing grep.
- Corpus manifests (`pins.lock.json`, `contract-source-map.jsonl`) — the ask's provenance
  values were verified directly against `units.jsonl`, the corpus files, and their hashes.
