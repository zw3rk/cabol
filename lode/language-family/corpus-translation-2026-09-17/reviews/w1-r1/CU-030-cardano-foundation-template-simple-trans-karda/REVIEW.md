# Senior review (W1 round 1) — CU-030-cardano-foundation-template-simple-trans × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The route rejects the artifact at the campaign base commit
(`karda check` exit 1, diagnostic reproduced by me byte-identical to
`VERIFICATION.md:35` **and** to the locked fixture's own baseline rejection), so
the controller-side recording is **accepted-pending-route** per rubric §5 and the
ask's verdict law. Seven non-blocking records/observations (§8) are all
controller-owned; **none requires an artifact line change**. The artifact is a
fail-closed (constant `0b`) translation of an owner-deposit / recipient-withdraw
escrow whose entire policy obligation set — redeemer dispatch, own-input/output
discovery by credential, `Value` access and arithmetic, output-datum inspection —
is unexpressible on the locked Karda surface; every one of the source's 12
distinct message literals and every dropped leg is recorded, in the artifact's
own comments and in `LIMITATIONS.md`, with citations I re-verified against a full
read of the pinned source. The net-relation claim ("strictly stronger — rejects
every spend") is **true and mechanically verifiable** from the constant body plus
the authority's adapter semantics, so this artifact does not carry the
net-relation defect that forced the sibling CU-022-karda REVISE.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.karda` — 89 lines, sha256 `8909f1b577d4d740bdd7b17a4f06696ad5da4816a2af846f880225a3202b171c` = the hash the ask names (my `shasum -a 256`, check 1). Landed in commit `6697c680e` (W1 authoring); `git status --porcelain` on the unit directory is empty (check 20) — unmodified by me.
- **Corpus source of record (read in full, 100 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/fullstack/scalus/SimpleTransferValidator.scala` — sha256 `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` = the expected value in the ask, in the artifact header (:6), in `SOURCE.md:9` and in `units.jsonl` CU-030 `source_sha256` (check 2). Read and hashed only; **no corpus code executed**.
- **Corroboration read (not the source of record):** `simple-transfer/fullstack/scalus/SimpleTransferContract.scala` (17 lines — `PlutusV3.compile(SimpleTransferValidator.validate)`, `Blueprint.plutusV3[Parties, Action]`: confirms datum type `Parties`, redeemer type `Action`, one spending entry) and `simple-transfer/fullstack/scalus/build.sbt` (pins `scalusVersion = "0.18.2"`), plus `scalus-core/.../ToDataMacros.scala` from corpus row GH-0079's Scalus checkout (§4, claim H6).
- **Companions audited, none credited as proof:** `SOURCE.md` (45 lines), `LIMITATIONS.md` (79 lines; karda section = :52–65), `VERIFICATION.md` (42 lines; karda section = :30–35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines — verified **byte-identical** to the `## karda` section of `STYLE-GUIDE.md`, check 19); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims **and** = `campaign.lock.json` `locked_fixture_digests.family_vesting_claim.karda`, checks 8/21); Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims **and** = `campaign.lock.json` `phase8_authority_digest`, checks 9/21; cited regions 186–194, 405–450, 865–1000, 1204–1221, 1258–1290 read this session); `REVIEW-RUBRIC.md` read in full; `HARNESS.md:20-80` (route table, surface-baseline caveat, baseline route evidence); canonical examples `FC00-always-accept/karda/port.karda` and `FC06-htlc-hashlock/karda/refund.karda` read in full (check 18). Precedent artifacts read: `CU-017-…-escrow-aiken.karda` (pilot-r1 **ACCEPT**) and `CU-022-…-htlc-scalus.karda`; precedent dossiers read: `reviews/pilot-r1/CU-017-…-karda/REVIEW.md`, `reviews/w1-r1/CU-022-…-karda/REVIEW.md`.

## Reviewer identity

- Model: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning **xhigh**, **fresh context**. Date **2026-09-22** (ask-pinned reviewer date; host clock reads 2026-09-23). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header :9 = `campaign.lock.json` `campaign_base_commit`; verified an ancestor of HEAD `6697c680e`, check 11). **W1 review round 1** (campaign plan T-14/T-21). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §4 lists each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w1-r1/CU-030-cardano-foundation-template-simple-trans-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created, modified or staged — ledgers were **read only**. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is (staleness checked, §6). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **PASS**

The source (`SimpleTransferValidator.scala`, 100 lines) is a **single-purpose
spending** Scalus validator: `object SimpleTransferValidator extends Validator`
(:40) overrides only `spend` (:42–47); the off-chain driver compiles
`SimpleTransferValidator.validate` and publishes `Blueprint.plutusV3[Parties,
Action]` (`SimpleTransferContract.scala:9-10`), so the datum is `Parties` and the
redeemer is `Action` with two paths: `Deposit(amount: Value)` (:20, :64–78) and
`Withdraw(amount: Value)` (:21, :79–98).

**Purpose never swapped (A9):** artifact header :8 `/ purpose: spending`; the
entry is built with `PlutusV3.spendingValidator[…]` (artifact :83), whose call
site states Spending purpose (KRD-03; authority :899–901). Not a dual-purpose
source, so no purpose-gap recording is owed.

**Traceability table** — every policy-bearing source element → artifact or record
(all citations re-verified against my full read of the source):

| Source (`SimpleTransferValidator.scala`) | Where it lands | Verified |
|---|---|---|
| `case class Parties(owner: PubKeyHash, recipient: PubKeyHash) derives ToData, FromData`, :12–16 | header :17–18 and :47–50: datum module `PartiesDatumV1`, "constructor tag 0 with fields owner, recipient in that order, both of type `PlutusV3.PubKeyHash`"; type referenced qualified at :84 | ✓ field names, order and types match :13–14 exactly; tag 0 independently derived from Scalus's own `ToData` macro (§4 H6); `PubKeyHash` = the family's exact 28-byte payment-key hash (authority :957–958) |
| `enum Action { Deposit(amount: Value); Withdraw(amount: Value) }`, :19–21 | header :21–24 (both paths described); dispatch **inexpressible** — LIMITATIONS :54, header :26–29, KRD-15(4) | ✓ adapter calls `result:userFunc[ctx`tx;typedDatum]` — exactly two arguments, no redeemer (authority :922); so no dispatch can be spelled. The artifact claims **no** constr-tag numbering, so no ABI claim needs corroborating |
| `datum.getOrFail("Datum not found")` :48, `datumData.to[Parties]` :49 | combinator-owned: header :18–21 ("the source itself requires it present and well formed … so the required-Just decode the combinator performs is faithful, not a deviation"), :56–57; artifact :81–82 comment | ✓ `unwrapJust` requires Just tag 0 + exactly one field then `cast`s with the datum type (authority :909–914, :921, :936–937). Same verdict class as the source on missing/malformed datum → preserved mapping, not a gap |
| `case _ => fail`-equivalent wrong-purpose refusal (Scalus `Validator.validate` dispatch; artifact never claims it verbatim) | combinator's purpose pinning: artifact :81 "The combinator fixes purpose (spending), raw ABI, datum presence, and datum type" | ✓ adapter `require["Not a spending script";1=constrTag scriptInfo]` (authority :919); same treatment as pilot-r1 CU-017-karda §1 |
| `findOwnInputOrFail(ownRef)`, `contract.address.credential`, `findOwnInputsByCredential`, `findOwnOutputsByCredential`, `balance = contract.value`, :50–54 | header :33–36 ("each need own-input and own-output discovery by credential, value access and arithmetic … no sanctioned TxInfo view exposes any of them"); LIMITATIONS :58–60 | ✓ the only documented checked views are `tx[`validity;`from]` (authority :978–981) and the complete interval `tx[`validity]` (:981–982), plus signatory membership (:970–972); the remaining TxInfo fields are **opaque** in the locked wire boundary (:1211 "opaque unused TxInfo fields"); KRD-15(5)/(6) record ledger-traversal and inspection views as pre-lock only |
| `require(contractInputs.size === BigInt(1), "Contract should have exactly one own input")`, :57 | artifact comment :58–59 (message verbatim, unwrapped across the comment break); LIMITATIONS :58 | ✓ message traced verbatim (check 12) |
| `require(contractOutputs.size <= BigInt(1), "Contract should have at most one own output")`, :58–61 | artifact comment :59 (verbatim); LIMITATIONS :58 | ✓ |
| Deposit: `require(tx.isSignedBy(owner), "Deposit must be signed by owner")`, :65 | **expressible but deliberately not kept** — header :36–42; artifact comment :60–61 (verbatim message); LIMITATIONS :55 | ✓ see the rung analysis below |
| Deposit: `require(amount.isPositive, "Negative amount")`, :66 | artifact comment :61 (verbatim); LIMITATIONS :57 (redeemer amounts inaccessible) | ✓ |
| Deposit: `require(contractOutputs.size === BigInt(1), …)`, :68–71; `contractOutput.value === balance + amount`, :72–76; `contractOutput.datum === OutputDatum.OutputDatum(datumData)`, :77–78 | artifact comment :61–64 (all three messages verbatim, incl. the correct reading of `OutputDatum.OutputDatum` as the **inline** datum); LIMITATIONS :59, :61 | ✓ |
| Withdraw: `require(tx.isSignedBy(recipient), "Withdraw must be signed by recipient")`, :80 | same treatment as the deposit gate — header :36–42; artifact comment :65–66 (verbatim); LIMITATIONS :56 | ✓ |
| Withdraw: `require(withdraw.isPositive, "Negative amount")`, :81 | artifact comment :66; LIMITATIONS :57 | ✓ |
| Withdraw three-way split: `withdraw === balance` → `contractOutputs.isEmpty` (:82–84); `(balance - withdraw).isPositive` → exactly one output with `value === balance - withdraw` + unchanged datum (:85–97); `else fail("Withdraw exceeds balance")` (:98) | artifact comment :66–71 — all three arms and all four messages verbatim; LIMITATIONS :60 | ✓ arm-for-arm, including the `else` failure, which the artifact names as "otherwise 'Withdraw exceeds balance'" |

**Mechanical completeness check (check 12):** I extracted every double-quoted
string literal from the source (15 occurrences, **12 distinct**), normalized the
artifact's slash comments (stripped leading `/`, collapsed the comment
line-wrapping) and tested membership: **all 12 distinct source messages appear
verbatim in the artifact** — `Datum not found`, `Contract should have exactly one
own input`, `Contract should have at most one own output`, `Deposit must be
signed by owner`, `Negative amount`, `Contract should have exactly one own
output`, `Contract has received incorrect amount`, `Output datum changed`,
`Withdraw must be signed by recipient`, `Contract own output is not empty`,
`Contract balance is incorrect`, `Withdraw exceeds balance`. Missing = `[]`.
Six of the twelve are paraphrased rather than quoted in `LIMITATIONS.md`'s karda
section, which is sufficient under the rubric ("traceable in the artifact **or**
recorded in LIMITATIONS.md") — and the karda section does quote the six
path-defining ones.

**No silent simplification.** Every dropped leg has both an in-artifact record
(comments :56–77, with the source's own messages) and a `LIMITATIONS.md` karda
entry (:54–62). I found no source obligation without a record, and no record
without a source obligation.

**Net acceptance relation (KRD-17's mandatory sentence) — verified TRUE, not
credited.** Header :44–47 and LIMITATIONS :62 claim *strictly stronger /
reject-all*. The policy body is the constant `0b` (artifact :78) with no
`require` and no other result path; the adapter's last statement is
`require["validator returned false";result]` (authority :923), and "Thus `0b`
rejects and `1b` becomes the required V3 Unit success" (:941), restated as a
conformance gate: "Non-Boolean and vector policy results fail checking; **`0b`
rejects**; `1b` returns actual UPLC Unit" (:1217). So the artifact's acceptance
set is ∅ ⊂ the source's (the source accepts at least the well-formed
owner-signed deposit, :64–78) ⇒ strictly stronger, and no acceptance-widening
witness can exist. Contrast the sibling CU-022-karda, whose REVISE (F-1) turned
on a *false* per-path net claim with constructed witnesses
(`reviews/w1-r1/CU-022-…-karda/REVIEW.md:60,100-130`): CU-030 makes no
per-path partition claim at all, precisely because the artifact cannot observe
the redeemer — the correct way to state a reject-all posture.

**Posture rung (KRD-17) — rung (b), correctly taken and recorded.** KRD-17 makes
rung (a) (expressible-subset faithful translation) the default, so I tested
whether the expressible subset here could carry any acceptance. The only
expressible legs are the two signer gates (KRD-10 membership:
`(datum`owner) in tx`signatories`, `(datum`recipient) in tx`signatories` —
the fixture's own idiom, fixture :4). But the source states each gate
**path-conditioned** (:65 under `case Action.Deposit`, :80 under `case
Action.Withdraw`), and the path is unobservable (no redeemer, authority :922).
Therefore:

- a **disjunction** gate ending `1b` accepts an owner-signed spend whose
  balance-conservation legs (`value === balance + amount` :73–76; `value ===
  balance - withdraw` :92–95), own-output counting (:57, :59–61, :68–71, :88–90),
  withdraw-all emptiness (:84), over-withdrawal refusal (:98) and output-datum
  preservation (:78, :97) are all unverified — i.e. it authorizes a drain and a
  datum rewrite the source rejects. That is exactly KRD-17(b)'s trigger ("the leg
  cannot be expressed **and** accepting would authorize unverified state
  transitions").
- a **conjunction** gate would state a condition the source never states (that
  every spend carries both signatures) and still verify no value leg.
- a **surrogate** condition is barred outright by KRD-10's DON'T and by
  `FC00-always-accept/karda/port.karda:12-14` (read in full, check 18): "a comparison
  over live context data (a 0-of-1 threshold count) says 'no condition' only by
  surrogate — it teaches a threshold where the policy states none".

The artifact's own reasoning (header :36–42; artifact :72–77) says this, and its
closing sentence — "No sanctioned guard expresses any path obligation; a
surrogate condition would state one the source does not make. Fail closed."
(:75–77) — is the same formulation the **accepted** pilot-r1 CU-017-karda
artifact uses (`CU-017-…karda:55-56`, read this session; verdict ACCEPT,
`reviews/pilot-r1/CU-017-…-karda/REVIEW.md:3`). I concur with rung (b). Note
also that spelling the gates as `require`s *before* a terminal `0b` would be
semantically inert (the policy rejects either way), so nothing is lost by
recording them in comments instead — and the record is more complete than a dead
guard would be, since the comments carry all 12 source messages.

**The "separate artifact per decision path" family idiom does not rescue any
acceptance here.** KRD-15(4) points at `FC06-htlc-hashlock/karda/refund.karda:11-13`;
I read the file in full (check 18) and the sentence spans :10–13 ("Claim and
refund are intentionally separate residual programs, the same design every
language in the family uses for FC01"). Splitting CU-030 into deposit/withdraw artifacts would let each
spell its own signer gate, but each would **still** have to fail closed on the
same inexpressible conservation legs (own-output discovery, `Value` arithmetic,
output-datum inspection), so the acceptance set stays ∅ while the unit's
one-artifact-per-language structure (`SOURCE.md:35-39` lists exactly one
`.karda`) and contract identity would change. Same conclusion the CU-017-karda
ACCEPT reached for a three-redeemer source (§1 of that dossier).

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not by route acceptance

**Mechanical skeleton diff against the locked fixture (check 13).** I stripped
comment lines from both files and diffed the code lines with identifiers
abstracted to `ID`. Result — the artifact's code skeleton **is** the fixture's,
with exactly two differences:

```
--- fixture (test/family/locked_fc01/family_vesting_claim.karda)
+++ artifact
@@ -3,3 +3 @@
-ID["ID";(ID`ID) ID ID`ID];      <- fixture:4  require["unauthorized"; …]
-ID["ID ID";ID[`ID;`ID]>=ID`ID]; <- fixture:5  require["too early"; …]
-1ID                             <- fixture:6  1b
+0ID                             <- artifact:78  0b
```

Line-by-line sanction:

| Artifact line | Form | Sanction |
|---|---|---|
| :1–12 | `/`-slash provenance header, one `/` per line | KRD-02 (A1 block as q slash comments); authority :984–987, :1209 ("Karda applies q slash-comment rules and does not treat percent as a comment") |
| :14–50 | `/`-slash narrative header, each line starting with `/` at column 1 | KRD-02; fixture :1, :9, :15 are the same device |
| :52 | ``imports:`PlutusV3`PartiesDatumV1;`` | KRD-03(1)/KRD-14; fixture :2 verbatim shape ``imports:`PlutusV3`VestingDatumV1;``; frozen extension list authority :1266–1270 |
| :54 | `/ Pure business logic receives checked TxInfo and Parties values.` | mirrors fixture :1 with the unit's datum name |
| :55 | ``simpleTransferLogic:{[tx;datum]`` | KRD-03(2); fixture :3 ``claimLogic:{[tx;datum]``; two-parameter policy required by the combinator's `[TxInfo; T] -> Bool` type (authority :440–441, :897–899) — keeping both parameters unused is correct, not dead weight |
| :56–77 | in-body `/` comments, each after two spaces of whitespace | authority :984–986 ("A slash starts a comment at the beginning of a line or **after whitespace**"); no attached-slash hazard (check 14: zero lines where `/` follows a non-space character on a non-comment line — the `own-input/output`, `KRD-15-class` and `balance + amount` slashes are all inside lines that already began a comment) |
| :78 | `  0b` — constant Boolean atom result | KRD-12 (Boolean atoms); authority :941 ("Thus `0b` rejects") and :1217 (gate: "`0b` rejects"); KRD-17 ("reject-all as a policy lambda that never admits"); accepted precedent CU-017-karda :57; sibling CU-026-karda also `0b`. KRD-04 satisfied: the result is a scalar Boolean, not a vector |
| :79 | ` };` | fixture :7 identical |
| :81–82 | combinator comment | fixture :9 extended with "(spending)" — same device as CU-017-karda :60–61 and CU-022-karda :62–63 |
| :83–86 | ``compiledValidator:PlutusV3.spendingValidator[`` / `  PartiesDatumV1.Parties;` / `  simpleTransferLogic` / ` ];` | KRD-03(3)/KRD-05/KRD-14; fixture :10–13 identical shape, including the qualified `Module.Type` datum reference |
| :88–89 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4)/KRD-05; fixture :16 verbatim; two-argument explicit entry registration (authority :442–444, :1273) |

**KRD-15(8)'s "confirm with review" is hereby discharged.** KRD-15(8)
(`sections/karda.md:234-237`) says that under the locked forms "an unconditional
policy degenerates to the constant Boolean result, a combination not attested in
any locked source — **confirm with review**". I confirm it: the constant
Boolean result is authority-attested twice (:941 adapter semantics, :1217
required conformance-gate behavior), is a KRD-17-permitted posture, is the shape
of the **accepted** pilot CU-017-karda, and is the only posture that does not
authorize unverified state transitions for this source. No rewrite owed.

**No invented syntax (A3/A7, plan §3).** Nothing in the artifact is outside the
fixture/authority/style-guide registers: no `plutus: v3` / `ctx: ScriptContext`
preamble (KRD-01 DON'T; cf. `FC07-gift-simple/karda/port.karda`), no percent
comments (check 14: zero `^ *%` lines), no `on Tag:` dispatch, no
`require_always_accept`, no dossier algebra (`select`/`join`/`align`/`lookup`/
`covers`/`0v`), no `int'`/`sha256'`/`lovelace'`/`credential'` projection
suffixes, no 28-byte identity literal (KRD-12 — the spelling is an open decision,
authority :189, :1281–1282), no Unicode/glyph syntax (check 14: the file is
**pure ASCII** — `LC_ALL=C grep -n '[^ -~]'` returns nothing).

**No cross-language leakage.** The nine code lines are all Karda q-shaped forms
listed above; no CABOL/PasCard/AdaBasic/CardaLog token appears (`SCRIPT-CONTEXT`,
`USAGE`, `TARGET`, `USES`, `program … begin … end.`, `:-`, `accept`) — check 14
enumerates every non-comment line and each is fixture-attested.

**Datum module import is not a pseudo-import (A7).** `` `PartiesDatumV1 `` follows
the campaign-wide per-unit `<X>DatumV1` convention — I censused all 31 W1/pilot
`.karda` artifacts: `AuctionDatumV1`, `EscrowDatumV1`, `FactoryDatumV1`,
`HtlcDatumV1`, `HtlcConfigV1`, `SplitDatumV1`, `SimpleTransferDatumV1`,
`FundsDatumV1`, `SimpleWalletDatumV1`, `ProxyDatumV1`, `WithdrawDatumV1`,
`VaultStateV1`, `VestingConfigV1`, `MultisigDatumV1`, `SimpleScriptV1`,
`PubKeyDatumV1`, `MultiSigDatumV1`, `FaucetDatumV1`, `TimeLockDatumV1` (check 15)
— in the module pattern the authority itself publishes for `VestingDatumV1`
(:943–959: `module … ; imports:`PlutusV3;` + `constrType[tag; `fields!(types)]`).
The header's framing ("part of the product datum library's implementation
contract") is the authority's own framing for datum modules (:895–896: "The
library and datum-module definitions below are part of its public implementation
contract") and is used identically by 8 other karda artifacts (check 16). It is
an **interface obligation**, not a claim that a product resolves today: no
`*DatumV1*` or `*.q` module file exists anywhere in the repo and `src/karda/`
has no `imports:`/`constrType` support (check 17) — the same situation the
CU-022-karda review recorded controller-side as O-3 and pilot CU-017's
`EscrowDatumV1` as C-2. See observation O-5.

## 3. Class 3 — Idiomaticity (quality, A4): **PASS** — no findings

The file reads as the locked fixture with the unit's names substituted: same
four-part skeleton in the same order (KRD-01), same lowerCamelCase policy and
entry bindings `simpleTransferLogic`/`compiledValidator` (KRD-11), the fixture's
own comments reused for the combinator and export parts (:81–82, :88) and
mirrored for the policy part (:54), the Boolean atom indented exactly as the
fixture's `1b` (:78 vs fixture :6), explicit two-argument entry registration
(KRD-05), datum referenced qualified (KRD-14). Guard-clause idiom (KRD-07) is
not violated by the absence of `require`s: there is no expressible condition to
sequence, and KRD-17 sanctions the reject-all lambda. Naming of the datum module
and type (`PartiesDatumV1.Parties`, keeping the source's own type name `Parties`)
matches the `HtlcConfigV1.Config` precedent in the sibling CU-022 artifact and
KRD-14's `VestingDatumV1.VestingDatum` shape. Prose header length (37 comment
lines) is the campaign's A1 + mapping-narrative convention, identical in kind to
CU-017/CU-022/CU-026; no rewrite suggested.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS** — every testable claim re-derived; two *record* inaccuracies found, neither a class-4 trigger

`LIMITATIONS.md` exists and has a karda section (A10 ✓). Claim-by-claim audit —
each row is my own verification, none credited from the docs:

| # | Claim (location) | My verdict | Evidence |
|---|---|---|---|
| H1 | "the source itself requires it present and well formed (`datum.getOrFail`, then `.to[Parties]`), so the required-Just decode the combinator performs is faithful, not a deviation" (header :18–21) | **TRUE** | source :48–49; adapter `unwrapJust` + `cast` (authority :909–914, :921, :936–937) |
| H2 | "the combinator … passes no redeemer, so the Action dispatch itself is inexpressible (KRD-15-class gap)" (header :26–29; LIMITATIONS :54) | **TRUE** | authority :916–924 — `userFunc[ctx`tx;typedDatum]`, two arguments; KRD-15(4) |
| H3 | "each need own-input and own-output discovery by credential, value access and arithmetic, or output-datum inspection; no sanctioned TxInfo view exposes any of them" (header :33–36) | **TRUE** | authority :973–982 documents only the validity views; :1211 "opaque unused TxInfo fields"; :970–972 signatory membership; KRD-15(5)/(6); frozen extension list :1266–1270 contains no traversal view |
| H4 | "Only the two signer gates are expressible" (header :36) | **TRUE** | membership over `tx`signatories` is fixture-attested (:4) and authority-documented (:970–972); KRD-10 |
| H5 | "a fully signed spend could still drain the contract or mangle its datum along a path the source rejects" (header :37–39) | **TRUE** | with no dispatch and no value/datum legs, an owner-signed spend that pays nothing (violating :73–76) or rewrites the output datum (violating :77–78) satisfies a signature-only guard |
| H6 | "constructor tag 0 with fields owner, recipient in that order, both of type `PlutusV3.PubKeyHash`" (header :47–50) | **TRUE** | source :12–16 for names/order/types; tag 0 derived from Scalus's own macro: `ToDataMacros.scala:66-68` routes a `Flags.Case` product to `deriveToDataCaseClassApply[A](a, findADTConstrIndex[A])`, and `findADTConstrIndex` returns **0** when the type has no sealed base (:258 `if sealedBaseClasses.isEmpty then 0`) — `Parties` has none. Caveat: that checkout is corpus row GH-0079's Scalus, while CC-0030's `build.sbt` pins `scalusVersion = "0.18.2"`; I could not determine GH-0079's version, so this corroborates the convention, not the exact pinned build. The same derivation gives `Deposit`=0/`Withdraw`=1 for the `Action` enum — a claim this artifact never makes |
| H7 | "Net acceptance relation … strictly stronger — this artifact rejects every spend, including every deposit and withdraw the source would accept; no unverified state transition is authorized" (header :44–47; LIMITATIONS :62) | **TRUE** | artifact :78 constant `0b`; authority :923, :941, :1217 (§1) |
| H8 | "(KRD-17(b), CU-017 precedent)" (LIMITATIONS :62) | **TRUE** | `reviews/pilot-r1/CU-017-…-karda/REVIEW.md:3` — VERDICT ACCEPT, a6_confirmed true, "fail-closed (constant `0b`) translation"; CU-017 artifact :32–58 is the same shape |
| H9 | "**accepted precedents CU-017/CU-022**" (LIMITATIONS :65) | **FALSE as to CU-022** | CU-017 ✓ accepted (pilot-r1). CU-022-karda is **not** accepted: its only review is `reviews/w1-r1/CU-022-…-karda/REVIEW.md`, verdict **REVISE** (three records-only corrections C1–C3), file mtime `Sep 23 14:10` — i.e. *after* this unit's docs were assembled (`LIMITATIONS.md` mtime `Sep 23 13:02`); CU-022 appears in **no** pilot-r1/pilot-r2 dossier (check 22). → finding **F1** |
| H10 | "the artifact **is** accepted-pending-route (A6) pending the wave integration gate" (LIMITATIONS :65) | **overstated as to who confers it** | `VERIFICATION.md:6-7`: "accepted-pending-route is conferred **only by senior review**"; rubric §5. The lane stated as held a status only this review can confer. The *outcome* matches my verdict, so no false state is recorded — the defect is the claim of conferral. → finding **F2** |
| H11 | "Not run: `dune exec karda -- check` — barred by the ask (controller verifies)" (LIMITATIONS :65) | **TRUE and honest** | the karda records claim no command output of their own; `VERIFICATION.md:30-35` presents the gate as the controller-run W1 authoring gate, and my independent reproduction matches it byte-for-byte (§6) |
| H12 | "Syntax route not run (controller-verified): artifact follows A6 accepted-pending-route per the style guide's verification note" (LIMITATIONS :63) | **TRUE** as to the route fact | `sections/karda.md:239-252`: at base the route "still speaks the pre-lock surface and **rejects the locked fixture**" with exactly the diagnostic recorded; I reproduced that on the fixture myself (§6, control run) |
| H13 | "Redeemer Action dispatch … no dispatch spelled" (LIMITATIONS :54) | **TRUE** | artifact contains no tag test, no constructor name in code, no `cast`/`constrTag` (KRD-04 keeps those in the library) — check 13 lists every code line |
| H14 | `SOURCE.md:35-39` karda block: artifact path, "Purpose (source): spending", "Provenance verified by lane: yes" | **TRUE** | path exists and hashes to the ask's value (check 1); purpose verified §1; provenance re-verified by me independently (check 2) |

**No fabricated verification data, no overstated fidelity claim, no missing
limitation.** The two inaccuracies (H9, H10) are statements about *review
status* — one about a sibling artifact, one about who confers A6 — in the
"Lane uncertainties for the reviewer" paragraph, which my ask instructs me to
credit as no proof. They are not class-4 REJECT triggers: they overstate no
fidelity, omit no limitation, and fabricate no command output; and neither is
load-bearing, because the posture they support is independently sanctioned
(KRD-17(b) + authority :941/:1217 + the CU-017 **ACCEPT**). I therefore record
them as records-only corrections for the controller (**F1**, **F2**, §8) rather
than escalating to REJECT, and I note explicitly that a stricter reading could
treat F1 as a class-4-adjacent records defect warranting a REVISE round — the
controller may direct that if campaign convention requires every false statement
in `LIMITATIONS.md` to go through a revise lane. My judgment is that it does not
warrant spending one of the two permitted rounds (plan L-5) on a clause in a
controller-assembled document whose artifact is otherwise clean.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header :1–12 carries every A1 field, each verified against primary evidence:

| Field | Value | Verified |
|---|---|---|
| `unit-id` :1 | `CU-030-cardano-foundation-template-simple-trans` | ✓ = directory name = `units.jsonl` `unit_id` |
| `corpus-row` :2 | `CC-0030` | ✓ = `units.jsonl` CU-030 `contract_id`; = the ask |
| `source-repo` :3 | `cardano-foundation/cardano-templates` | ✓ = `units.jsonl` `source.repo`; = the ask |
| `source-commit` :4 | `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` | ✓ = `units.jsonl` `source.commit`; = the pinned checkout directory name; = the ask |
| `source-path` :5 | `simple-transfer/fullstack/scalus/SimpleTransferValidator.scala` | ✓ file exists at that path under the pin; = `units.jsonl` `source.path`; = the ask |
| `source-sha256` :6 | `69b507f8…abecc` | ✓ **my own `shasum -a 256`** on the pinned file = this value = `units.jsonl` `source_sha256` = `SOURCE.md:9` = the ask (check 2) |
| `license` :7 | `MIT` | ✓ = `units.jsonl` `license`; the pinned checkout's root `LICENSE` begins "MIT License / Copyright (c) 2025 Cardano Foundation" (check 3). Permissive — **A8 ✓**, no GPL/AGPL, no user decision owed |
| `purpose` :8 | `spending` | ✓ §1 (A9) |
| `base-commit` :9 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ✓ = `campaign.lock.json` `campaign_base_commit`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true (check 11) |
| `date` :10 | `2026-09-22` | ✓ present; the wave-pinned header value (`WORK-ORDER-TEMPLATE.md:110` `<C> date: <YYYY-MM-DD>`), same as sibling CU-017 :10 and CU-022 :10. `SOURCE.md:12` "Translation date: 2026-09-23" is the controller's *assembly* date — a different field, both true → observation **O-4** |
| `lane` :11 | `w1-cc-0030-karda` | present ✓; value is CC-row-based while `coverage.jsonl:79` records `lane: w1-cu-030-karda` and KRD-19(2) requires the unit-based form. The token is controller-filled (`WORK-ORDER-TEMPLATE.md:111` `<C> lane: <LANE-ID>`) and every W1 karda header I sampled carries the CC-row shape → controller-side, wave-wide, observation **O-3** |
| `reviewer` :12 | `queued` | ✓ **correct**: bare `queued` with no reviewer id, per KRD-19(1) and `WORK-ORDER-TEMPLATE.md:122-123` ("The lane always writes the literal `reviewer: queued`"), because this artifact has been through **no** earlier review round — before this session no `CU-030-…-karda` dossier existed under `reviews/pilot-r1`, `pilot-r2`, `pilot-t17`, `t17-r3` or `w1-r1` (check 22). The ask's parenthetical is a rule, not a value to copy |

`SOURCE.md` and the artifact agree on repo/pin/path/sha/license/purpose; no
provenance field is missing or wrong.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`)", **exit 1**,
mechanical state **parse-rejected-route-prelock**, first diagnostic line
``karda syntax line 1, column 1-line 1, column 1: unexpected character``.

**I reproduced it myself** (check 4), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic **byte-identical** to the recorded values.

**Control run proving the rejection is route-level, not artifact-level** (check 5):
the same binary on the sanctioned locked fixture gives the *same* result:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

This matches the campaign's own baseline evidence (`HARNESS.md:73` "karda `check`
— exit 1, `karda syntax line 1, column 1: unexpected character`"; the range form
is documented at `HARNESS.md:40-42`; `campaign.lock.json`
`route_baseline_observation`: "All five routes reject the locked FC01 surface
(pre-lock routes)") and `sections/karda.md:239-252`. Since the golden fixture is
rejected at line 1 column 1 exactly as this artifact is, the failure is the
pre-lock route's, and per rubric §5 the artifact must **not** be weakened to
please it.

**Executable present and not stale** (check 6): `_build/install/default/bin/karda`
→ `../../../default/src/karda/karda_main.exe`, mtime `Sep 14 08:45`;
`find src/karda -newer _build/default/src/karda/karda_main.exe -type f` → **empty**,
so no `src/karda` source is newer than the binary. **I did not build** (`dune
build`/`make` forbidden by the ask); no missing or stale executable was reported,
so there is no such finding to record.

**A6 determination — both limbs satisfied:** (a) every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide — established form-by-form in §2, including the explicit KRD-15(8)
confirmation of the degenerate constant-Boolean policy; (b) the parse failure is
reproduced (by me, this session, with the artifact *and* the fixture control) and
logged in `VERIFICATION.md`. ⇒ **a6_confirmed: true**, and the controller may
record **accepted-pending-route**, re-verified at the wave integration gate.
Consistent with the ask's instruction, I judged A3 by sanction, not by route
acceptance; the nonzero exit is evidence, not a defect.

## 7. Checks run (this session, in order)

1. `shasum -a 256 examples/corpus-idiomatic/…/CU-030-….karda` → `8909f1b577d4d740bdd7b17a4f06696ad5da4816a2af846f880225a3202b171c` = the ask's value; `ls -la` on the unit directory (6 files: `.abas` `.cabol` `.clog` `.karda` `.pascard` + 3 `.md`); `wc -l` → artifact 89 lines.
2. `shasum -a 256 <pinned SimpleTransferValidator.scala>` → `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` = the ask's expected value = header :6 = `SOURCE.md:9`; then **read the source in full** (100 lines). Cross-checked against `units.jsonl` CU-030 (`contract_id CC-0030`, `license MIT`, `source.{repo,commit,path}`, `source_sha256`, `category "Transfer / payment"`).
3. `head -3 <pin>/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation"; `ls` of the pinned checkout and of `simple-transfer/fullstack/scalus/`.
4. **The ask's named parse command:** `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-030-…/CU-030-….karda` → exit **1**, ``karda syntax line 1, column 1-line 1, column 1: unexpected character``.
5. Control: same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical diagnostic; `shasum -a 256` on the fixture → `ad279f33…0b6153` = `sections/karda.md:5`.
6. Staleness: `ls -la _build/default/src/karda/karda_main.exe` (Sep 14 08:45) + `find src/karda -newer … -type f` → empty.
7. Read in full: `sections/karda.md` (337 lines), `REVIEW-RUBRIC.md` (80 lines), the locked fixture (16 lines), artifact (89 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `HARNESS.md:20-80`, `WORK-ORDER-TEMPLATE.md` (header/lane/reviewer pins).
8. Phase 8 authority: hashed it (`454ed2ab…0f9bf4` = `sections/karda.md:8` = `campaign.lock.json`) and read the tag-stripped regions 186–194, 405–450, 865–1000, 1204–1221, 1258–1290.
9. `git log --oneline -1` / `git rev-parse HEAD` → `6697c680e`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git log --oneline -1 -- <artifact>` → landed in `6697c680e`.
10. Canonical examples read in full: `FC00-always-accept/karda/port.karda` (15 lines — surrogate-condition DON'T), `FC06-htlc-hashlock/karda/refund.karda` (26 lines — separate-artifacts-per-path idiom, pre-lock percent route).
11. Precedent artifacts read: `CU-017-…-escrow-aiken.karda` (`0b` fail-closed shape, :32–58) and `CU-022-…-htlc-scalus.karda` (header phrasing, `HtlcConfigV1.Config`); precedent dossiers read: `reviews/pilot-r1/CU-017-…-karda/REVIEW.md` (ACCEPT, a6_confirmed true) and `reviews/w1-r1/CU-022-…-karda/REVIEW.md` (REVISE, C1–C3, O-1…O-5).
12. **Message-literal completeness script** (python3): extracted all 15 quoted literals from the source (12 distinct), normalized artifact comments (strip leading `/`, unwrap comment line breaks, collapse whitespace) and tested membership → 12/12 present in the artifact, `[]` missing; 6/12 verbatim in the LIMITATIONS karda section.
13. **Skeleton diff script** (python3/difflib): fixture vs artifact code lines with identifiers abstracted → the only differences are the two removed `require` lines and `1b`→`0b`.
14. Form scans on the artifact: `LC_ALL=C grep -n '[^ -~]'` → no non-ASCII; `grep -n '^ *%'` → no percent comments; `grep -vn '^ *\/'` → the 9 code lines enumerated in §2; attached-slash hazard grep → none.
15. Datum-module census: `grep -rn '^imports:' examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda` → 31 artifacts, all `` `PlutusV3`<X>V1 ``.
16. "implementation contract" sentence census (normalized python over all `.karda`) → 9 artifacts incl. CU-022/CU-026/CU-040/CU-042.
17. Product resolvability: `grep -rn 'PartiesDatumV1'` → only this unit's artifact (:52, :84) and LIMITATIONS (:20, :65); `find . -name '*DatumV1*' -o -name '*.q'` → nothing; `grep -rn 'constrType\|imports:' src/karda/*.ml src/karda/*.mli` → no matches.
18. `sed -n '55,75p;240,275p' <GH-0079 scalus-core>/ToDataMacros.scala` → product-case tag derivation `findADTConstrIndex` returns 0 with no sealed base; `cat <pin>/simple-transfer/fullstack/scalus/build.sbt` → `scalusVersion = "0.18.2"`; `cat SimpleTransferContract.scala` (17 lines).
19. `sections/karda.md` vs `STYLE-GUIDE.md` karda section: python difflib → lines 1–336 **identical** (STYLE-GUIDE.md continues with the pascard section).
20. `git status --porcelain examples/corpus-idiomatic/…/CU-030-…/` → **empty** (artifact and companions unmodified by me).
21. `campaign.lock.json` (read only): `campaign_base_commit`, `phase8_authority_digest`, `locked_fixture_digests.family_vesting_claim.karda`, `route_baseline_observation` — all match the values I verified independently.
22. Review-round existence: `ls reviews/pilot-r1 reviews/pilot-r2 reviews/pilot-t17 reviews/w1-r1` → no `CU-030-…-karda` dossier before mine (`w1-r1` held 26 entries; `CU-030-…-cardalog` existed but was empty); CU-022 appears in no pilot dossier; `reviews/w1-r1/CU-022-…-karda/REVIEW.md` mtime `Sep 23 14:10` vs `LIMITATIONS.md` mtime `Sep 23 13:02`.
23. `coverage.jsonl:79` (read only) → CU-030 karda row: `lane: w1-cu-030-karda`, `state: mechanical-gate-passed`, artifact path matches.
24. Wrote only `REVIEW.md` + `SHA256SUMS` in my dossier directory (created with `mkdir -p`).

## 8. Non-blocking findings and observations (records-only; controller-owned — no artifact line changes)

- **F1 — `LIMITATIONS.md:65`, false precedent status (records correction required).** "accepted precedents CU-017/CU-022" is false for CU-022: `reviews/w1-r1/CU-022-cardano-foundation-template-htlc-scalus-karda/REVIEW.md` returns **REVISE** (mtime 14:10, after this doc's 13:02 assembly), and CU-022 has no pilot dossier. Exact correction — replace `accepted precedents CU-017/CU-022` with `the accepted CU-017 precedent (pilot-r1 ACCEPT, fail-closed 0b); sibling W1 artifact CU-022 records the same redeemer-dispatch gap class but is not an accepted precedent (its own W1 round-1 review returned REVISE)`. Not a class-4 REJECT trigger (§4): not an overstated fidelity claim, not a missing limitation, not fake verification data, and not load-bearing — the posture stands on KRD-17(b), authority :941/:1217 and the CU-017 ACCEPT. `LIMITATIONS.md` is controller-assembled and the authoring lane no longer exists (L-5: the original lane is never resumed), so this is a controller edit, not a revise lane.
- **F2 — `LIMITATIONS.md:65`, status-conferral overstatement (records correction required).** "the artifact is accepted-pending-route (A6)" states as held a status `VERIFICATION.md:6-7` and rubric §5 reserve to senior review. Exact correction — replace with `the artifact is a candidate for accepted-pending-route (A6), conferred by senior review`. Moot in outcome: this review confers it (§6).
- **O-1 — advisory, controller-side capability record.** `PartiesDatumV1` (module + `constrType[0; `owner`recipient!(PlutusV3.PubKeyHash; PlutusV3.PubKeyHash)]`) is an interface obligation for the product datum library; nothing resolves at base (check 17). Record it with the other campaign datum-module obligations (pilot CU-017's `EscrowDatumV1`, CU-022's `HtlcConfigV1` — that review's O-3). Both field primitives used here (`PubKeyHash`) are authority-attested (:957–958), so no new primitive is owed — unlike CU-022's byte-string `image`.
- **O-2 — advisory, no action.** Six of the source's 12 message literals are paraphrased rather than quoted in the LIMITATIONS karda section; all 12 are quoted verbatim in the artifact, so A2 is satisfied. If the controller wants LIMITATIONS to be self-sufficient, the six are `Datum not found`, `Contract should have exactly one own input`, `Contract should have at most one own output`, `Contract should have exactly one own output`, `Contract own output is not empty`, `Contract balance is incorrect`.
- **O-3 — advisory, controller-side, wave-wide.** Header `lane: w1-cc-0030-karda` vs `coverage.jsonl:79` `lane: w1-cu-030-karda`; KRD-19(2) prefers the unit-based form, but `<LANE-ID>` is a controller-filled work-order token (`WORK-ORDER-TEMPLATE.md:111`) and every W1 karda header carries the CC-row shape. Identical to the CU-022-karda review's O-1/O-4. Reconcile once, wave-wide (`w1-cc-0030-karda` → `w1-cu-030-karda`), not per revise lane.
- **O-4 — observation, no action.** Header `date: 2026-09-22` (wave pin) vs `SOURCE.md:12` "Translation date: 2026-09-23" (controller assembly). Two different fields, both true; same as CU-022's O-2.
- **O-5 — observation, controller-side ledger.** `units.jsonl` CU-030 `notes` says "Deposit(amount)/**Release** redeemer" and `reason` says "Deposit/**Release** actions"; the pinned source declares `Deposit` and `Withdraw` (`SimpleTransferValidator.scala:19-21`). The artifact and its records use the source's `Withdraw` correctly, so nothing here is affected — but the ledger wording could mislead a later lane or reviewer. **I did not modify the ledger** (hard law); recording it for the controller.
- **O-6 — observation, cross-lane (KRD-18-style unit reconciliation, controller-owned).** This unit tells several disclosed posture stories: adabasic took rung (a) on both arms (LIMITATIONS :19, :23 — net **weaker**); pascard kept both signer gates behind its preserved redeemer dispatch (:76 — net **weaker**); cardalog split fail-closed Deposit / fail-open Withdraw (:42–43, :48 — net weaker); cabol (:29) and karda (:62) are reject-all (net **stronger**). Each is individually disclosed with its net relation, and rubric verdicts are per artifact, so this is not a defect of the karda artifact — but the divergence is wider than CU-032's recorded near-miss (KRD-18) and deserves a controller reconciliation decision for the unit. Note that cabol/karda reject-all while pascard/adabasic accept-on-signature is a real semantic spread for one contract; if the controller wants one story, the fail-closed pair is the defensible common floor for this source (every accepting sibling authorizes unverified balance movement).
- **O-7 — observation.** `VERIFICATION.md` records the command with the literal placeholder `<artifact>` (all five language sections) rather than the concrete path, and the karda diagnostic carries no file path (the route emits none — `HARNESS.md:40-42`). Evidence is nonetheless complete and exactly reproducible (§6), so A5 is satisfied; naming the resolved path would make the record self-contained.

## 9. Not checked / not run

- **No `dune build`, no `make`, no compilation** (forbidden by the ask). Consequence: the route's diagnostic is at line 1 column 1 for both the artifact and the fixture, so **the route says nothing about artifact lines 2–89**; my surface-legality judgment rests on sanction (fixture/authority/style guide) plus the CU-017 ACCEPT precedent, exactly as A6 prescribes — not on any tool accepting this file. Full route re-verification is owed at the wave integration gate.
- **No semantic execution**: I did not compile the artifact to UPLC nor evaluate `0b` at runtime; the reject-all conclusion is read off the constant body plus the adapter's documented semantics (authority :923, :941, :1217), not observed behavior.
- **Scalus version exactness**: the tag-0 derivation (H6) is read from corpus row GH-0079's Scalus checkout, whose version I could not determine; CC-0030 pins `scalus 0.18.2`. I did not fetch or diff Scalus 0.18.2 sources (no network dependency needed for the verdict; the artifact makes no tag claim about the redeemer).
- **Other languages of this unit** (`.abas`, `.cabol`, `.clog`, `.pascard`): out of scope for this per-artifact review; I read their LIMITATIONS/VERIFICATION sections only where they bear on the karda records or the unit-level posture (O-6), and I ran none of their routes.
- **Off-chain drivers beyond `SimpleTransferContract.scala`**: I did not audit the `test/` directory or the meshjs/pycardino drivers of this template; the net-relation claim rests on the validator body alone, which is sufficient for a reject-all artifact.
- **Ledgers were read, never written**; `catalogue-map.jsonl` and `review-log.jsonl` I did not need to open (review-round existence was established from the `reviews/` tree, check 22).
- No `escalate` was needed: nothing blocked me.

## 10. Verdict

**ACCEPT**, with **a6_confirmed: true**; controller records
**accepted-pending-route** (route rejects the locked surface at base
`2c2700dcc`, reproduced and logged). Zero blocking findings in classes 1–6.
F1 and F2 are records-only corrections to the controller-assembled
`LIMITATIONS.md` karda section and do not gate acceptance of the artifact;
O-1…O-7 are advisory. No artifact line requires change.
