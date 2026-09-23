# Senior review (W1 round 1) — CU-026-cardano-foundation-template-payment-spli × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; six non-blocking observations (§8), none requiring an artifact
change. The pre-lock route rejects the artifact at the base commit
(`_build/install/default/bin/karda check` → exit 1, diagnostic reproduced
byte-identical to `VERIFICATION.md:35`, and the **same** diagnostic fires on the
byte-locked FC01 fixture itself), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law. The artifact
is the fail-closed constant-`0b` (reject-all) translation of the naive Scalus
payment splitter, whose entire validation body — own-input resolution, the
inputs fold, the outputs fold, the payee classification, the all-paid census and
the remainder bound — is inexpressible on the locked Karda surface; every leg is
recorded with source-line citations in the artifact comments and
`LIMITATIONS.md:49-55`, and I re-derived **every** citation against my own full
read of the source. The expressible subset is genuinely empty (the source states
no signature, no deadline, no datum/redeemer condition), the constant-reject
posture is authority-sanctioned ("Thus `0b` rejects", authority region 934-941;
KRD-17 reject-all), the net acceptance relation ("strictly STRONGER") is
mathematically correct for an empty acceptance set, and the artifact stands
as-is at sha256
`4b25f32826f1339aff89c1e2c38189a339c5d010e75a75f8a229696ad1bc5b4a`.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.karda`
  — 82 lines / 4532 bytes (`wc -l -c`), sha256 `4b25f328…1bc5b4a` (my
  `shasum -a 256`, check 1) = the hash the ask names = `coverage.jsonl:74`
  `artifact_sha256` = `git show HEAD:<artifact> | shasum -a 256` (committed
  bytes identical to the worktree; unit landed in `6697c680e`;
  `git status --porcelain` on the unit directory empty — check 18).
- **Corpus source of record (read in full, 129 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala`
  — sha256 `78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f`
  (my run, check 1) = the ask's expected value = artifact header :6 =
  `SOURCE.md:9` = `units.jsonl:22` / `catalogue-map.jsonl:26` `source_sha256`.
  The file contains exactly one validator, `object NaivePaymentSplitterValidator
  extends DataParameterizedValidator` (:37), spend-only. Read and hashed only;
  **no corpus code executed**.
- **Companions audited as claims, credited as none:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (73 lines; karda section = :47-57), `VERIFICATION.md`
  (43 lines; karda section = :30-35) — all read in full this session; every
  testable claim re-derived from primary evidence (§4). Bias control (plan §9):
  the translator's self-report is not in the repo and was not requested or
  reconstructed.
- **Style authorities read:** `REVIEW-RUBRIC.md` (full), `sections/karda.md`
  (338 lines, full: KRD-01…KRD-19 + Verification note + v1.1 additions), locked
  exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, full;
  sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` =
  the value `sections/karda.md:5` claims, check 5), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` =
  the `454ed2ab…f9bf4` value `sections/karda.md:8` claims = `locked_fc01/manifest.json`
  `authority_sha256`, checks 5/12; cited regions 893-902, 919-924, 934-964,
  977-985, 1038-1043, 1265-1273 read), `FC00-always-accept/karda/port.karda`
  (full — surrogate-condition warning), `HARNESS.md` §Baseline route evidence
  (region 46-79), `WORK-ORDER-TEMPLATE.md:105-126` (header fields + reviewer-token law).
- **Precedent dossiers read (wave-convention adjudication only, never as proof
  of this artifact's content):** `reviews/w1-r1/CU-022-…-karda/REVIEW.md` (full;
  REVISE + a6:true; its O-1/O-2 lane-id and date rulings), `reviews/w1-r1/CU-025-…-karda/REVIEW.md`
  (full; ACCEPT + a6:true for the Aiken twin of this same template with the
  identical constant-`0b` posture and the identical `SplitDatumV1` import — its
  CU-017/CU-029 pilot-precedent chain). My substantive analysis (source read,
  authority regions, gates, ledgers, encodings) was completed independently
  before these were opened. Sibling artifacts read: CU-025 `.karda` (full),
  CU-084 `.karda` / CU-201 `.karda` (tails — the KRD-17 DO precedents).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning **xhigh**; date **2026-09-22**; reviewer lane `reviewer cu-026 x
  karda`; W1 review **round 1** (campaign plan T-14/T-21); campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `campaign.lock.json`
  `campaign_base_commit`, read this session; = artifact header :9; verified an
  ancestor of HEAD, check 17).
- Reviewer is not the author lane (`w1-cc-0026-karda`, artifact header :11) —
  plan I-6/L-5.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-026-cardano-foundation-template-payment-spli-karda/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No ledger written
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl` inspected **read-only** — disclosure: I read them because
  KRD-19(2) ties lane ids to `coverage.jsonl` and the rubric ties claim-audits
  to reality; `STATUS.md` not read; a sibling reviewer chose not to read any —
  both readings of "never touch" are recorded here for the controller). No
  write to `src/`, `test/`, `Makefile`, `examples/`,
  `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface
  migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`.
  Artifact and everything under `examples/corpus-idiomatic/` unmodified. No
  corpus write; no corpus code executed. **No `dune build`, no `make`, no branch
  switch.** No scratch files outside this dossier.

---

## 1. Class 1 — Fidelity (blocking): **PASS**

The source (`PaymentSplitterValidator.scala`, 129 lines) is a single-purpose
**spending** Scalus validator: `object NaivePaymentSplitterValidator extends
DataParameterizedValidator` (:37) with one `inline override def spend`
(:39-128). Its policy, and where each element lands:

**Traceability table** (every policy-bearing source element → artifact/record;
all citations re-verified against my full reads of source and artifact):

| Source (PaymentSplitterValidator.scala) | Where it lands | Citation check (my full read) |
|---|---|---|
| `payeesData: Data` parameter (:40) decoded to `List[ByteString]` → `PubKeyCredential` payees (:47-49) | header :45-51 + LIMITATIONS :50: no locked-surface home; KRD-19(3) relocation **declined with reason** (list-typed `constrType` field unattested; trust-model change); "recorded as a capability gap, never fabricated" | ✓ :40 is the parameter, :47-49 the decode+map. Decline verified compliant: the authority's `constrType` attests only scalar `PubKeyHash`/`POSIXTime` field types (region 947-958 read), no list-typed field constructor in the frozen extension list (region 1265-1273 read); KRD-19(3) itself routes to gap-recording where relocation would change the policy and forbids fabricated key hashes and unresolved symbols — the artifact embeds no payee hashes and leaves no dangling symbol |
| `myTxInputCredential` via `tx.findOwnInputOrFail(ownRef).resolved.address.credential` (:51-52) | header :28-31 ("the combinator deliberately ignores the SpendingScript output reference"); LIMITATIONS :52 | ✓ authority region 934-935 verbatim: "`cast[SpendingScript;...]` checks tag 1, exact arity 2, and **the ignored output reference**"; the adapter passes exactly `userFunc[ctx`tx;typedDatum]` — two arguments, no own-ref (:922) |
| Inputs fold (:56-73): payee-credential input → fee payer, at most one (:59-61, second → `fail("Already found a fee payer")` :62); contract-input branch → ADA-only `require(withoutLovelace.isZero)` (:67-70) + lovelace accumulation (:71); anything else → `fail("Input not from the contract or payer")` (:72) | header :31-33 ("the inputs fold with its all-inputs-belong rule, exactly-one-fee-payer rule, ADA-only contract inputs, and lovelace sum (56-77)"); LIMITATIONS :53 enumerates second fee payer (62), non-ADA contract inputs (63-71), foreign input (72) | ✓ every leg and line cite accurate |
| Fee-payer presence `getOrFail("Fee payer not found in inputs")` (:75-77) | header :31-33 range (56-77); LIMITATIONS :53 "missing fee payer (75-77)" | ✓ |
| Outputs fold (:79-92): per-output lovelace (:84), `PubKeyCredential` match with `fail("Output to script is not allowed")` (:85-87), per-payee `AssocMap` sums (:88-91), total `sumOutput` (:89,91) | header :33-34 ("the outputs fold with per-payee lovelace sums and the script-output rejection (79-92)"); LIMITATIONS :53 "script outputs (85-87)" | ✓ |
| Classification fold (:94-107): `require(payees.contains(payee))` (:98), fee-payer change detection (:99-100), first-split pinning (:102-103), `require(split === value, "Payee must receive exact split")` (:105), `nPayed` counting (:100,103,106) | header :34-35 ("the per-payee classification over the closed payee set with the equal-split rule (94-107)"); LIMITATIONS :53 "non-payee outputs (98), unequal split (102-106)" | ✓ |
| All-paid census `require(payees.length === nPayed)` (:109) | header :35 ("the all-paid requirement (109)"); LIMITATIONS :53 "unpaid payees (109)" | ✓ |
| Remainder arm (:110-126): `None` → single-payee no-op (:110-111); `Some(split)` → change unwrap `getOrFail("No change output")` (:113), `eqSumValue` (:114), `reminder` (:115), `require(reminder >= 0 && reminder < nPayed)` (:116-119), rationale comments (:120-126) | header :35-36 cites the whole match "(110-126)" and spells the bound "0 <= sumContractInputs - eqSumValue < nPayed"; LIMITATIONS :53 "remainder bound (116-119)"; collapse entry :53 covers all failure legs | ✓ bound spelling matches :117 exactly; see O-6 on the unenumerated `None` arm (immaterial under constant reject; the cited range 110-126 includes it) |
| `datum: Option[Data]` (:41) and `redeemer: Data` (:42) **never consulted** in the body | header :37-38; LIMITATIONS :51 | ✓ verified by full read — neither identifier appears after the signature |
| **No signature requirement anywhere** (fee payer authorized only by ledger-level spending of its own payee-address input) | header :38-40: "the source deliberately requires no signature, so no expressible surrogate guard may be fabricated" | ✓ no `isSignedBy`/signatory check in the source; the artifact fabricates no `tx`signatories` guard — correct under KRD-10 DON'T and the FC00 warning I read verbatim ("a comparison over live context data … says 'no condition' only by surrogate — it teaches a threshold where the policy states none", `FC00-always-accept/karda/port.karda:12-14`) |
| Spend-only object; non-spending purposes | header :43-45: "Non-spending purposes reject at the combinator's script-info boundary; the source defines only a spend handler" | ✓ source defines only `spend` (:39); the adapter's `require["Not a spending script";1=constrTag scriptInfo]` (authority :919) realizes the boundary |
| ScalaDoc: naive-vs-optimized design note (:16-23) + meshjs reference (:33-34) | LIMITATIONS :54: "documentation only; OptimizedPaymentSplitterValidator was not translated (not this row's source)" | ✓ the optimized sibling exists as a separate file (`OptimizedPaymentSplitterValidator.scala`, 9159 bytes, sha256 `17ac4f6c…3dc2`, my `ls`+`shasum`, check 14) and is a different validator (stake-validator pattern); the pinned source of record is the naive file — see **O-3** for the campaign-record conflict between the row's prose note and its mechanical pin |
| Source `fail(...)`/`require(...)` diagnostic strings (:62,69,72,76,87,98,105,109,118) | LIMITATIONS :53: "their distinct failure messages are not spelled" | ✓ honest — `0b` carries no message; the collapse is recorded, not silenced |

**Purpose never swapped (A9):** header :8 `/ purpose: spending`; the entry is
built with `PlutusV3.spendingValidator[…]` (artifact :76-79), whose call site
states Spending purpose (KRD-03; authority :895-897 "The imported combinator
states Spending purpose at the call site"); `SOURCE.md:38` "Purpose (source):
spending" = the source's spend-only shape. ✓

**The inexpressibility claim is verified, not credited.** Header :26-29 and
LIMITATIONS :49 claim "no sanctioned TxInfo view exposes transaction inputs,
outputs, values, fee, or the spent output reference (KRD-15(5)/(6))". Checked
against the authorities myself: the locked surface's documented checked views
are `tx`signatories` (fixture :4) and the validity views (`tx[`validity;`from]`
/ `tx[`validity]`, authority :977-982); KRD-15(5) rules output/value sums,
`where` masks, `credential'`, `lovelace'`, `int'` "attested only on the pre-lock
route; not in the locked contract"; KRD-15(6): "TxInfo views beyond the
documented ones … are unsanctioned guesses"; the frozen extension list is
exactly `module`/`imports:`/namespace resolution/`constrType`/`cast`/
`spendingValidator`/`exportValidator` (authority :1266-1270 read). No input,
output, value, fee, or own-ref view exists. Every source leg needs at least one
of them.

**The expressible subset is genuinely empty.** The source states no signer
condition, no deadline, and no datum/redeemer condition (all verified by full
read), so no `require`-able guard over the two sanctioned views exists that
would not be a fabricated surrogate (KRD-10 DON'T; FC00 warning above).
KRD-17's ladder then applies: rung (a) expressible-subset is empty; accepting
would authorize unverified state transitions (payouts to non-payees, unequal
splits, token skimming via the dropped ADA-only rule), so rung (b) fail-closed
is mandatory over rung (c) (the source's legs are substantive, not no-op-ish
accepts); "When the whole policy is inexpressible, reject-all and no-export are
permitted postures: reject-all as a policy lambda that never admits" (KRD-17) —
the artifact's constant-`0b` `splitLogic` (:56-72) is exactly that, with export
retained (correct: the spending combinator exists; the no-export DO precedent,
CU-084/CU-201 karda — both read — is minting-specific, where no combinator
exists per KRD-15(2)). Matches the reviewed pilot CU-017 karda ACCEPT precedent
(constant `0b`, via the CU-025 review's C-1 chain) and the sibling CU-025 karda
artifact (read in full; identical posture for the Aiken twin of this template).

**Net acceptance relation stated and correct (KRD-17 sentence law):**
LIMITATIONS :49 and header :40-43 — "strictly STRONGER than the source — it
accepts nothing where the source conditionally accepts compliant equal-split
payouts, and it accepts no transaction the source would reject." Artifact
acceptance set = ∅ (constant `0b`; the combinator adds only decode/purpose
prerequisites, which narrow further), a **proper** subset of the source's
acceptance set, which is non-empty (a payout with N ADA-only contract inputs,
outputs to every payee in equal shares, and remainder in [0, nPayed) passes
:98/:105/:109/:116-119 — the source's own ScalaDoc :28-31 describes exactly
these successful payouts). "Strictly stronger" is mathematically correct here
— unlike the CU-022 karda F-1 case, there is no redeemer-blind or partial
acceptance to widen the set. ✓

**Datum deviation recorded:** the source accepts any `Option[Data]` (ignored);
the locked combinator "requires Just tag 0 with exactly one field and casts
that payload with the supplied datum type" (authority :935-937; KRD-15(3) "a
no-datum spending validator is unattested"). Disclosed at artifact :65-70 and
LIMITATIONS :51, with the module-shape non-commitment ("The imported datum
module is part of the product datum library's implementation contract; the
source pins no concrete datum shape") — accurate: `SplitDatumV1` has no
definition file anywhere in the repo (repo-wide grep, check 10), exactly like
the fixture's own `VestingDatumV1` (which exists only inside the locked
fixtures). Under constant `0b` the deviation is net-invariant (every spend
rejects either way). Same treatment as the accepted CU-029 pilot precedent.

No policy-bearing literal, branch, operator, or state transition is missing,
altered, or inverted without a limitations entry. Class 1 passes.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not route acceptance

Form-by-form against the locked fixture (16 lines, read in full, hash-verified)
and the Phase 8 authority (hash-verified; cited regions read):

| Artifact form (line) | Sanction |
|---|---|
| `/`-comment lines at line start, one `/` per line (header :1-12; narrative :14-23; mapping :25-51; :55; :74-75; :81) and after leading whitespace inside the lambda (:57-70) | KRD-02; authority :983-985: "A slash starts a comment at the beginning of a line or after whitespace"; fixture :1/:9/:15 precedent; no attached-slash iterator conflicts (no `+/`-style tokens anywhere) |
| A1 provenance block, all twelve fields (:1-12: unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer) | KRD-02 DO; WORK-ORDER-TEMPLATE.md:105-113 field list |
| Layer cited in header: "translated onto / the locked Karda surface" (:15-16) | KRD-01 ("Cite the chosen layer in the artifact header") |
| ``imports:`PlutusV3`SplitDatumV1;`` (:53) | KRD-03(1)/KRD-14; fixture :2 ``imports:`PlutusV3`VestingDatumV1;`` — identical shape, module name swapped. Unauthored module = fixture convention, **not** an A7 pseudo-import: `VestingDatumV1` likewise has no definition file outside the fixtures (repo-wide grep, check 10), and the authority calls the library/datum-module definitions "part of its public implementation contract" (:893-895 read); pilot CU-017-karda C-2 and the CU-022/CU-025 reviews confirm the convention |
| ``splitLogic:{[tx;datum] … 0b\n };`` (:56-72) incl. the fixture's leading-space `` };`` | KRD-03(2); fixture :3-7 structurally verbatim; lowerCamelCase per KRD-11 |
| ``0b`` Boolean atom as the whole policy body (:71) | KRD-12 ("`1b`/`0b` Boolean atoms"); authority :940-941 read: "The adapter statically rejects a policy function with a non-Boolean result. Thus **`0b` rejects** and `1b` becomes the required V3 Unit success"; KRD-17 reject-all posture |
| ``compiledValidator:PlutusV3.spendingValidator[\n  SplitDatumV1.SplitDatum;\n  splitLogic\n ];`` (:76-79) — dot-qualified namespace refs, leading-space `` ];`` | KRD-03(3); fixture :10-13 structurally verbatim (incl. fixture :11's `VestingDatumV1.VestingDatum` dot form); KRD-06 forbids dots only as field access on local values — none here |
| ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (:82) | KRD-05; fixture :16 **verbatim**; explicit two-argument, name-blind entry selection |

Nothing else appears: no percent comments (KRD-02 DON'T; authority :1208 per
style guide), no `plutus: v3`/`ctx:` pre-lock preamble (KRD-01 DON'T), no
`on Tag:` dispatch or `validator … { … }` block (KRD-07/KRD-13/KRD-15(4)), no
`cast`/`constrTag`/`unwrapJust` hand-decoding in artifact code (KRD-04 DON'T —
adapter library code, authority :919-924), no identity literals (KRD-12 DON'T —
the open decision; none embedded), no pre-lock traversal views (`outputs`,
`lovelace'`, `int'`, `where` masks — KRD-15(5)), no mint/redeemer inspection
(KRD-15(6)), no retired dossier algebra or Unicode glyph syntax (KRD-13), no
inline datum declaration (KRD-14 DON'T), no embedded UPLC. No cross-language
leakage: the file is pure q/K-shaped locked-layer karda. Encoding hygiene
(check 8): 82 lines / 4532 bytes, pure ASCII (non-printable/non-ASCII grep →
0), 0 tabs (`tr -d '\11'` byte count unchanged: 4532 = 4532), 0 lines > 100
columns (`awk`), 0 trailing spaces, tail bytes `72 5d 3b 0a` (`r];` + single
LF) — no lexical hazards beyond what the pre-lock route rejects on the fixture
too. A7: no fabrication, no pseudo-imports beyond the fixture-convention datum
module, no embedded UPLC. Frozen extension list respected — only `imports:`,
`spendingValidator`, `exportValidator` used (authority :1266-1270).

**A3 is judged by sanction, not route:** the route rejects this artifact at
line 1 column 1 because it speaks the pre-lock surface — it rejects the locked
fixture identically (§6) while parsing the pre-lock FC00 example clean; per
`sections/karda.md:20-22` the artifact must NOT be weakened into pre-lock
spelling to please the route. **A6(a) holds.**

## 3. Class 3 — Idiomaticity (quality): **PASS**

The artifact reads as the locked fixture with the guards replaced by
documentation: identical skeleton order (provenance/narrative comments →
`imports:` → policy lambda → combinator comment + application → export comment
+ registration), identical layout quirks (leading-space `` };`` and `` ];``,
two-space continuation indents), and it carries the fixture's own comment
sentences in the sanctioned places — :55 "Pure business logic receives checked
TxInfo and SplitDatum values." ↔ fixture :1; :74-75 "The combinator fixes
purpose (spending), raw ABI, datum presence, / and datum type." ↔ fixture :9
(purpose inserted per LD-K3 call-site rule); :81 "Entry selection is explicit;
the binding name has no special meaning." ↔ fixture :15 verbatim.
`splitLogic`/`compiledValidator` lowerCamelCase mirrors
`claimLogic`/`compiledValidator` (KRD-11). The long leg-documentation comments
(:25-51, :57-70) with per-leg source-line citations are the in-campaign idiom
for a recorded gap (accepted CU-017 karda and CU-025 karda use the same house
style; a silent `0b` would violate A2's no-silent-simplification law). Pre-lock
FC00-FC07 karda spellings (percent comments, `require_always_accept`, `on
Tag:`) are the older layer per `sections/karda.md:13-22` and authority
:1041-1042 ("Current Karda examples use the older plan-shaped route and
percent comments" — read) — correctly NOT imitated. No non-idiomatic-but-legal
construct found; no rewrite suggestions owed.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md/header claim audited
against primary evidence; none credited as proof:

- **LIMITATIONS :49** (no inputs/outputs/values/fee/own-ref view; KRD-15(5)/(6);
  "strictly STRONGER" + full net-relation sentence) — verified against
  `sections/karda.md` texts, the authority's documented-view regions, and my own
  ∅-subset analysis (§1). ✓
- **LIMITATIONS :50** (payeesData gap; KRD-19(3) decline: unattested list-typed
  `constrType` field; trust-model change; "never fabricated") — verified: the
  authority's only `constrType` exemplar has scalar `PubKeyHash`/`POSIXTime`
  fields (:947-958); no list type in the frozen extension list; the artifact
  embeds no key hash and leaves no unresolved parameter symbol. ✓
- **LIMITATIONS :51** (required-Just datum deviation; KRD-15(3); module pins no
  source-derived shape) — verified: authority :935-937; source :41 `datum:
  Option[Data]` never consulted; `SplitDatumV1` unauthored (check 10). ✓
- **LIMITATIONS :52** (own-input resolution inexpressible; "the locked
  combinator deliberately ignores the SpendingScript output reference") —
  verified verbatim: authority :934-935 "the ignored output reference". ✓
- **LIMITATIONS :53** (nine failure legs enumerated with line cites; messages
  not spelled) — every cite re-derived against my full source read (§1 table):
  62 ✓, 63-71 ✓, 72 ✓, 75-77 ✓, 85-87 ✓, 98 ✓, 102-106 ✓, 109 ✓, 116-119 ✓.
  The artifact indeed spells no messages (body is `0b`). ✓
- **LIMITATIONS :54** (naive-vs-optimized note + meshjs reference are
  documentation only; optimized not translated, "not this row's source") —
  verified: ScalaDoc :16-35; the optimized sibling is a separate file (check
  14) and the mechanical pin is the naive file. The claim "not this row's
  source" is true of the row's `source.path`/`source_sha256` pin; the
  conflicting prose note is a controller-record issue (O-3), not a lane
  falsehood — the lane disclosed its reading. ✓
- **LIMITATIONS :55** (no syntax-route check executed by the lane; accepted-
  pending-route per A6; controller verifies) — a negative claim about another
  session; not independently provable; consistent with VERIFICATION.md being
  the controller's gate record (dated 2026-09-23, after the lane's 2026-09-22
  header). Recorded under "not checked" (§9). ✓
- **LIMITATIONS :57** (lane uncertainties) — candid and corroborated: the
  lane-id conflict with KRD-19(2) is **disclosed, not hidden** ("I used the
  ask's exact value"); `SplitDatumV1` named by sibling convention with the
  field layout explicitly owned by the product library; route-not-run restated.
  ✓
- **Header narrative claims** (:14-51) — each cross-checked in §1: the policy
  summary (equal shares, one fee payer + change, ADA-only contract inputs,
  outputs-to-payees, all-paid, equal splits, remainder bound "< one lovelace
  per payee") is an accurate rendering of :56-119; the header nowhere claims
  enforcement — it says the legs "**cannot** be verified in-policy" (:28), the
  policy "fails closed … rejects every spend" (:40-41), and the gap is
  "recorded … never fabricated" (:50-51). No overstated fidelity anywhere. ✓
- **SOURCE.md** — row id/title/category/wave = `units.jsonl:22` and
  `catalogue-map.jsonl:26` (check 13); repo/commit/path/sha = my hash runs;
  license MIT = ledger + the pinned checkout's own `LICENSE` ("MIT License /
  Copyright (c) 2025 Cardano Foundation", check 15); base pin =
  `campaign.lock.json`; karda artifact path exists; "Provenance verified by
  lane: yes" is self-report-derived — not creditable, but the underlying facts
  verify. "Translation date: 2026-09-23" is the controller's assembly date (O-4). ✓
- **VERIFICATION.md karda block (:30-35)** — command via
  `_build/install/default/bin/karda`, exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character` — **reproduced byte-identical** by
  my own run (check 6), matching `coverage.jsonl:74` (sha256, exit, diagnostic,
  state) and `HARNESS.md:73` baseline evidence. Binary is source-current for
  the pin (check 17). Not fake data. ✓

No overstatement, no missing limitation, no fabricated verification found.
REJECT grounds absent; REVISE grounds absent.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS** (observations O-1/O-2/O-4/O-5 are controller-side)

Header (:1-12) carries every A1 field, each verified: unit-id ✓ (= directory
name = `units.jsonl:22` `unit_id`); corpus-row `CC-0026` ✓ (= ledger
`contract_id`); source-repo `cardano-foundation/cardano-templates` ✓ (= ledger
`source.repo`); source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (=
ledger; = the pinned directory name `cbc86fc5d5a2`); source-path
`payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala` ✓ (exists at
the pin; hashes to the recorded value); source-sha256 ✓ (check 1); license
`MIT` ✓ (ledger + LICENSE file, check 15) — permissive, no GPL/AGPL concern
(A8 ✓); purpose `spending` ✓ (spend-only source; never changed, A9);
base-commit `2c2700dcc…` ✓ (= `campaign.lock.json`; ancestor of HEAD, check
17); date `2026-09-22` ✓ present (work-order pin; O-4); lane `w1-cc-0026-karda`
✓ present (scheme conflict O-2); reviewer `queued (a senior review is pending;
you never self-accept)` — reads `queued`, **correct** for a first-round
artifact per the ask's rule and KRD-19(1): `review-log.jsonl` contains **zero**
CU-026 rows (check 16), so no earlier round exists; no reviewer id self-filled
(token variant O-5). SOURCE.md's unit/lane fields match the ledgers ✓.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

VERIFICATION.md :30-35 records the mechanical gate at the baseline pin. My
independent reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

— exit and diagnostic byte-identical to the recorded ones and to
`coverage.jsonl:74` (A6(b): reproduced **and** logged; the state label
`parse-rejected-route-prelock` is accurate, and matches the ask's expected
first diagnostic line). Two controls, both run by me:

- **Baseline control:** the same command on the locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, **identical**
  diagnostic — the rejection is the pre-lock route's (it speaks percent
  comments; slash is not a comment there), not this artifact's. Matches
  `HARNESS.md:73` ("karda `check` — exit 1, `karda syntax line 1, column 1:
  unexpected character`") and `sections/karda.md:239-252` verification note.
- **Positive control:** the same command on the pre-lock example
  `examples/family/contracts/FC00-always-accept/karda/port.karda` → exit 0,
  `ok: …` — the binary works and the route accepts the pre-lock register, so
  the artifact's rejection is register-specific, not a broken executable. No
  missing/stale-executable condition arose (nothing to record under the ask's
  build-interdiction clause).

Binary provenance: `_build/install/default/bin/karda` →
`_build/default/src/karda/karda_main.exe` (mtime Sep 14 08:45);
`git log --oneline 2c2700dcc..HEAD -- src/karda` → **0 commits** and
`git status --porcelain src/karda` → empty (check 17) — the installed binary
reflects the karda frontend at the baseline pin; not stale. No build was run
(law); none was needed.

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned
— §2 table, form by form. **A6(b):** the parse failure is reproduced and
logged. Per rubric §5 the artifact qualifies as `accepted-pending-route`; per
the ask's A6 rule, `a6_confirmed = true`.

## 7. Checks run (this session, in order)

1. `mkdir -p` dossier; `shasum -a 256` artifact → `4b25f328…1bc5b4a` (= ask)
   and corpus `PaymentSplitterValidator.scala` → `78df1e82…0bbe5f` (= ask =
   header :6 = SOURCE.md :9).
2. Full read: corpus source (129 lines).
3. Full read: artifact (82 lines).
4. Full reads: `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
5. Full read: `REVIEW-RUBRIC.md`; full read `sections/karda.md`;
   `shasum -a 256` locked fixture → `ad279f33…6153` (= `sections/karda.md:5`)
   + full read (16 lines).
6. `_build/install/default/bin/karda check <artifact>` → exit 1, byte-identical
   diagnostic (§6); same on the fixture → exit 1, same diagnostic; same on
   `FC00-always-accept/karda/port.karda` → exit 0 `ok:`.
7. Full read: FC00 `port.karda` (surrogate warning :12-14); tails of CU-084
   and CU-201 `.karda` (KRD-17 DO precedents); full read CU-025 `.karda`
   (sibling posture/import/lane/date consistency).
8. Encoding scan: non-ASCII/non-printable grep → 0; `tr -d '\11'` byte count
   4532 = `wc -c` 4532 (0 tabs); `awk length>100` → 0; trailing-space grep →
   0; `xxd` tail → `725d 3b0a` (`r];`+LF); `wc -l -c` → 82 / 4532.
9. `shasum -a 256` PHASE8-DESIGN-ACTIONS.html → `454ed2ab…370f9bf4` (=
   `sections/karda.md:8` claim; = `locked_fc01/manifest.json`
   `authority_sha256`, read); `sed` regions 893-902, 919-924, 934-964, 977-985,
   1038-1043, 1265-1273 (adapter listing incl. "Not a spending script" and
   "ignored output reference"; "0b rejects and 1b becomes the required V3 Unit
   success"; `constrType` scalar field primitives; checked validity views;
   slash-comment rule; pre-lock-examples statement; frozen extension list).
10. Repo-wide searches: `VestingDatumV1` → only locked fixtures + docs/reviews;
    `SplitDatumV1` → only CU-025/CU-026 artifacts + LIMITATIONS; `find
    -name "*DatumV1*"` → no module file anywhere (datum modules unauthored at
    base — fixture convention confirmed).
11. Ledgers (read-only): `units.jsonl:22` + `catalogue-map.jsonl:26` CC-0026
    rows (title, category, MIT, repo/commit/path, sha256, wave W1, variant
    note); `coverage.jsonl:74` CU-026 karda row (sha256/exit/diagnostic/state/
    lane `w1-cu-026-karda`/review queued); W1 karda lane-value census (all
    `w1-cu-NNN-karda`); `review-log.jsonl` CU-026 count → 0;
    `campaign.lock.json` → `campaign_base_commit 2c2700dcc…`.
12. `locked_fc01/manifest.json` read (authority sha + fixture registry).
13. `W1-selection.md:76` CU-026 row (source column pins the naive path; note
    column says "translate the optimized variant" — conflict recorded as O-3);
    `:88` ladder-coverage row.
14. Variant files: `ls -la` + `shasum -a 256` of the pinned scalus directory →
    `OptimizedPaymentSplitterValidator.scala` exists separately (9159 bytes,
    `17ac4f6c…559f4e3dc2`… full value `17ac4f6cef54afe25c2d023bc404d52c4c1327c35842e0ec80eeb3559f4e3dc2`);
    pinned file = `78df1e82…` (naive object only, per my full read).
15. `head -3` pinned-checkout `LICENSE` → "MIT License / Copyright (c) 2025
    Cardano Foundation".
16. `grep -c CU-026 review-log.jsonl` → 0 (round 1; `queued` correct).
17. Binary freshness + base pin: `git log --oneline 2c2700dcc..HEAD -- src/karda
    | wc -l` → 0; `git merge-base --is-ancestor 2c2700dcc HEAD` → true;
    symlink → `karda_main.exe` (Sep 14 08:45); `git status --porcelain src/karda`
    → empty.
18. Git state: `git show HEAD:<artifact> | shasum -a 256` → `4b25f328…`
    (worktree = committed bytes); `git log --oneline -2 -- <unit dir>` →
    `6697c680e`; `git status --porcelain <unit dir>` → empty; repo-wide
    `git status --porcelain` shows no modification by me outside this dossier.
19. `WORK-ORDER-TEMPLATE.md:105-126` read (header field list; "The lane always
    writes the literal `reviewer: queued`").
20. `HARNESS.md` baseline-route-evidence region read (:46-79).
21. Precedent reads (conventions only): w1-r1 CU-022-karda REVIEW.md (full),
    w1-r1 CU-025-karda REVIEW.md (full) + its SHA256SUMS (dossier convention).
22. LIMITATIONS/header line-citation mapping re-derived one-by-one against my
    full source read (§1 table).

## 8. Observations (non-blocking; no artifact change required)

- **O-1 (informational):** the single-payee no-op arm (source :110-111,
  `case None => // one payee, no split` — remainder check skipped when no split
  exists) is not individually enumerated in the karda records; it falls inside
  the cited whole-match range "(110-126)" (header :35-36) and the whole-body
  collapse entry (LIMITATIONS :53), and is immaterial under constant `0b` (the
  adabasic section enumerates it explicitly). Completeness nit only.
- **O-2 (controller-side, systematic S-9):** header `lane: w1-cc-0026-karda`
  vs `coverage.jsonl:74` `lane: w1-cu-026-karda` vs KRD-19(2)'s
  `wave-<unit-slug>-karda`. Wave-wide work-order pattern (every W1 karda header
  uses the `w1-cc-NNNN-karda` shape; every coverage row the `w1-cu-NNN-karda`
  shape — my census, check 11), **disclosed by the lane** (LIMITATIONS :57),
  already adjudicated controller-side reconciliation by the concurrent
  CU-021/CU-022/CU-025 karda reviews. Not a cell defect; if reconciled, the
  one-token header edit is `w1-cc-0026-karda` → `w1-cu-026-karda`, done once
  wave-wide.
- **O-3 (controller-side, campaign-record conflict — surfaced prominently):**
  `units.jsonl:22` `notes` ("translation should pick one (optimized) and record
  the other as variant") and `W1-selection.md:76` note column ("translate the
  optimized variant and record the naive O(N²) one as variant") direct the
  **optimized** validator, while the same rows' mechanical pin
  (`source.path`/`source_sha256`), W1-selection's own source column,
  `SOURCE.md:8-9`, the artifact header :5-6, and this review's ask all pin the
  **naive** `PaymentSplitterValidator.scala`. The artifact follows the
  hash-verified pin and discloses the optimized sibling (LIMITATIONS :54); all
  five language lanes of this unit did the same (each section references the
  same pinned path), so the pin — not the prose note — governed authoring.
  Fidelity is scored against the corpus source of record, which the ask defines
  as the naive file; the artifact is fully faithful to it. Reconciliation is
  controller-owned: either amend the row note/selection prose to match the pin,
  or re-pin the unit to the optimized variant (which would be a new source of
  record and a fresh authoring round for all five languages — **not** a revise
  of this artifact).
- **O-4 (observation):** header `date: 2026-09-22` (work-order pin per lane
  testimony) vs SOURCE.md "Translation date: 2026-09-23" and VERIFICATION.md
  "date: 2026-09-23" — two different fields (lane header vs controller
  assembly/gate), both true; identical to the sibling reviews' ruling. No
  action.
- **O-5 (observation):** reviewer token carries the parenthetical "(a senior
  review is pending; you never self-accept)" vs WORK-ORDER-TEMPLATE.md:122-123's
  literal `reviewer: queued` — the accepted CU-029/CU-021/CU-025 variant; the
  field reads `queued` with no self-filled reviewer id, correct for round 1
  (KRD-19(1)). Controller reconciliation item, no cell action.
- **O-6 (controller-side capability record):** `SplitDatumV1` is now imported
  by **both** CU-025 and CU-026 karda artifacts although the two units' source
  datum situations differ (CU-025: typed-but-ignored Aiken `Datum { owner }`;
  CU-026: shapeless ignored `Option[Data]`), and the CU-026 adabasic sibling
  deliberately chose a **different** module name (`PaymentSplitterPayeesV1`)
  "because the datum shapes differ" (LIMITATIONS :15). Neither karda artifact
  pins any field, and under constant `0b` the datum type is net-invariant, so
  nothing turns on it on-chain; but the product datum library's obligation list
  should carry `SplitDatumV1` once for the pair (or reconcile per unit), and the
  cross-language naming divergence is controller-owned. Same treatment as
  CU-022's O-3 (`HtlcConfigV1`).

## 9. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none needed — the
  installed binary ran and is source-current for the pin (check 17). No
  missing/stale-executable condition arose.
- **No execution of corpus code** (law): the corpus was read, listed, and
  hashed only — including the optimized-variant file (hashed, not read line by
  line; it is not this unit's pinned source of record).
- **No semantic/UPLC evaluation** of the artifact: no route exists at the
  baseline pin (the pre-lock route rejects the locked fixture itself) and the
  PlutusV3 adapter and `SplitDatumV1` module are unauthored, so the checker's
  static Boolean-result verification could not be executed — sanction is by the
  authority's published type contract ("The adapter statically rejects a policy
  function with a non-Boolean result"; a constant Boolean atom passes), stated
  as such.
- **Scalus library internals** (`foldLeft`, `AssocMap`, `getOrFail`,
  `withoutLovelace`) were not verified against `scalus-core` sources: the
  artifact's records depend only on the plain reading of the pinned source
  text, which I read in full; no boundary-semantics subtlety (cf. CU-022's
  `.finite` question) is load-bearing for a constant-reject translation.
- **Upstream GitHub comparison** of `PaymentSplitterValidator.scala` at
  `cbc86fc5…`: not performed; the pinned corpus checkout is the source of
  record and its hash matches the campaign-expected value (check 1).
- **The W1 work-order bytes** are not persisted in the repo; that the ask pinned
  `lane: w1-cc-0026-karda`, `date: 2026-09-22`, and the reviewer token is
  inferred from the lane's disclosure (LIMITATIONS :57), sibling-header
  uniformity (check 11), and the concurrent wave reviews' censuses — not from
  work-order bytes.
- **"The lane ran no parser"** (LIMITATIONS :55) is a negative claim about
  another session; not independently provable — accepted only as consistent
  with VERIFICATION.md's controller attribution.
- **The other four language artifacts of CU-026** are out of scope (their
  LIMITATIONS sections were read as audit material for unit-level claims only);
  the sibling w1-r1 reviews of CU-026 in other languages were not read.
- **Ledgers:** read-only inspection only (disclosed in Reviewer identity);
  nothing written; `STATUS.md` not read; `git status` confirms no modification
  outside this dossier.
- `sections/karda.md` was not diffed against the `## karda` section of
  `STYLE-GUIDE.md` (the ask names `sections/karda.md` as the authority).

## 10. Verdict

**ACCEPT** (controller recording: **accepted-pending-route**, since
`a6_confirmed: true` and the pre-lock route rejects — rubric §5). Zero blocking
findings in classes 1-6; observations O-1…O-6 are non-blocking and require no
revise round (O-2/O-3/O-6 are controller-side reconciliations; O-3 is the one
the controller should rule on explicitly, wave-wide, before integration). The
artifact stands as-is at sha256
`4b25f32826f1339aff89c1e2c38189a339c5d010e75a75f8a229696ad1bc5b4a`.
