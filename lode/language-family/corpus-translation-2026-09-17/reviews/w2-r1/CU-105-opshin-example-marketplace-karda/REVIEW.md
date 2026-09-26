# Senior review (W2 round 1) — CU-105-opshin-example-marketplace × karda

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking-but-repairable
finding (**F-1**, class 1 fidelity/records): the artifact's mandatory KRD-17
net-acceptance-relation disclosure **mislabels the direction** of the dropped
redeemer-integrity gap — it files "a malformed redeemer tag goes unchecked
here where the source's dispatch rejects it" under **"Stronger"** when that
divergence is an acceptance-widening, i.e. **weaker**. The gap itself is fully
disclosed in the same sentence and in `LIMITATIONS.md:49`, and the bottom-line
net relation ("neither weaker nor stronger") is correct either way — the
defect is the direction label in the itemized breakdown, in the artifact's own
header (:66-70) and mirrored in `LIMITATIONS.md:53`. Everything else is clean:
the policy code is the locked fixture's exact idiom, every source policy
element is traceable or recorded, every testable claim I could run
re-verified, and the route rejection is reproduced byte-identical (mine and
the locked fixture's control). Exact corrections in §1/§8. **Not REJECT**:
nothing is fabricated or dishonest — the truth is stated in the very clause
whose label is wrong (ask's verdict law reserves REJECT for fabricated or
dishonest evidence; rubric class-4 triggers are overstated fidelity, missing
limitations, fake verification data — none present).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.karda` — 110 lines, sha256 `c8f6154813eb1a734b3d68755ff44926d554d156f350f24700b1b2152cb14b69` = the hash the ask names (my `shasum -a 256`, check 1). Landed in commit `908fdbacc` (W2 authoring, 2026-09-26); unit directory `git status --porcelain` empty — unmodified by me (check 16).
- **Corpus source of record (read in full, 76 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/marketplace.py` — sha256 `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952` = the expected value in the ask, in the artifact header (:6), in `SOURCE.md:9`, and in `units.jsonl` CU-105 `source.sha256` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (68 lines; karda section = :44–56), `VERIFICATION.md` (43 lines; karda section = :30–35) — all read in full this session; every testable claim re-derived from primary evidence (§4).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + verification note, 337 lines, read in full); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8); Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (spot-checked: `spendingValidator`/`spendingValidatorApply` adapter definitions and 5 `exportValidator` occurrences present, check 13); `REVIEW-RUBRIC.md` read in full. Precedent artifacts read in full: `CU-021-cardano-foundation-template-htlc-aiken.karda` (W1 **accepted** — the redeemer-blind single-artifact disposition and the `<X>DatumV1` module convention this artifact cites); `CU-030-…-karda` W1-r1 review dossier (format + records-defect precedent handling); CU-111 karda nominal-decode convention grep (check 11).
- **Catalogue corroboration (read only):** `contract_catalogue.jsonl` CC-0105 = "OpShin example — Marketplace", Script purpose **Spending**, Category Marketplace/NFT (check 3); `units.jsonl` CU-105 row: `contract_id CC-0105`, `license MIT`, `source.{repo,commit,path}` all = the header's (check 15); `campaign.lock.json` `campaign_base_commit` = `2c2700dcc…` = header :9 = the ask (check 15).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh context**. Date **2026-09-22** (ask-pinned reviewer date; host clock reads 2026-09-26). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header :9 = `campaign.lock.json`). **W2 review round 1** (campaign plan T-21; reviewer per the user's 2026-09-24 third review-provider substitution recorded in CLAUDE.md — Kimi K3 in Qwen's place). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §4 lists each testable claim and the primary evidence.
- **Writes:** only this dossier directory (`…/reviews/w2-r1/CU-105-opshin-example-marketplace-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger created, modified or staged (`campaign.lock.json`, `units.jsonl` read only; `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` not touched). No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`** — the pre-existing `_build/install/default/bin/karda` was used as-is (staleness checked, §6). Corpus read + hashed, never executed. No branch switch.

---

## 1. Class 1 — Fidelity (blocking, A2/A9): **REVISE** — one repairable records defect (F-1); traceability itself complete

The source (`marketplace.py`, 76 lines) is a **single-purpose spending** OpShin
validator: `validator(context: ScriptContext)` (:56) asserts
`isinstance(purpose, Spending)` (:64), decodes `datum: Listing` via
`own_datum_unsafe` (:58) + `check_integrity` (:59), decodes
`redeemer: ListingAction` (:60) + `check_integrity` (:61), resolves the spent
UTxO (:65) and its address (:66), applies `check_single_utxo_spent` (:68) as a
shared precondition, then dispatches: `Buy` → `check_paid` (:70-71), `Unlist`
→ `check_owner_signed` (:72-73), else `assert False, "Wrong redeemer"` (:75).

**Purpose never swapped (A9):** header :8 `/ purpose: spending`; the entry is
`PlutusV3.spendingValidator[…]` (artifact :103-106), whose call site states
Spending purpose (KRD-03; authority LD-K3). Matches the catalogue row
(Spending, check 3).

**Traceability table** — every policy-bearing source element → artifact or
record (all line citations re-verified against my full read of the source):

| Source (`marketplace.py`) | Where it lands | Verified |
|---|---|---|
| `Listing` dataclass, `CONSTR_ID = 0`, fields `price: int`, `vendor: Address`, `owner: PubKeyHash` (:6-14) | `ListingDatumV1` module record (header :72-85): constrType tag 0, fields price/vendor/owner in source order; referenced qualified at :104 | ✓ tag/fields/order match :8-14; the bare-integer (price) and address-union (vendor) field spellings have no attested locked constrType spelling → module-record gap, recorded in header :83-85 and LIMITATIONS :51 (the CU-006/CU-011 module-record convention); only `owner` is read in-policy, price/vendor declared for datum-shape fidelity (header :81-83) |
| `Buy` (`CONSTR_ID = 0`) / `Unlist` (`CONSTR_ID = 1`), `ListingAction = Union[Buy, Unlist]` (:17-29) | dispatch **inexpressible** (KRD-15(4)); recorded header :19-23, :36-41; LIMITATIONS :46 | ✓ the adapter hands the policy only `[tx;datum]` — no redeemer reaches it (KRD-15(4); the CU-021 accepted artifact records the identical fact at its :29) |
| `check_paid` — some output with `value.get(b"",{b"":0}).get(b"",0) >= price and txo.address == addr`, message "Did not send required amount of lovelace to vendor" (:32-38, applied :71) | **dropped**; recorded header :49-52 (message kept as comment quote, :56-57); LIMITATIONS :47 | ✓ output traversal / address equality / lovelace lookup are unsanctioned views (KRD-15(5)) |
| `check_single_utxo_spent` — count inputs at own address == 1 (:41-47, applied :68) | **dropped**; recorded header :52-54, in-body comment :91-94, LIMITATIONS :48 | ✓ input traversal and own-address resolution unsanctioned (KRD-15(5)) |
| `check_owner_signed` — `owner in signatories` (:50-53, applied :73) | **KEPT** — artifact :96 `require["Owner did not sign transaction";(datum`owner) in tx`signatories];` | ✓ the condition is exact (signatory-list membership, KRD-10, fixture :4 idiom); message = the f-string's constant text up to the first comma with the interpolated hash echoes dropped — recorded deviation (header :58-60, LIMITATIONS :52); message text is diagnostics, not policy |
| `assert isinstance(purpose, Spending)` (:64) | combinator call site pins Spending (artifact :103-106; header :29-32) | ✓ KRD-03 / LD-K3 |
| `own_datum_unsafe` required-Just datum (:58) | combinator fixes datum presence and type (header :32-33; comment :100-102) | ✓ KRD-15(3): the locked combinator always fixes a required-Just datum type; "a missing datum rejects in both" (header :33-34) is true |
| `check_integrity(datum)` (:59) | combinator's nominal constrType decode (tag/arity/field types) (header :33-36, "the CU-111 disposition") | ✓ residue beyond the nominal decode recorded (LIMITATIONS :50); CU-111 karda uses the same nominal constrType treatment (check 11) |
| `check_integrity(redeemer)` (:61) + `else: assert False, "Wrong redeemer"` (:75) | **dropped** — no redeemer view (KRD-15(6)); recorded header :36-41; LIMITATIONS :49 | ✓ — **but see F-1**: this gap's direction is mislabeled in the net-relation breakdown |
| `resolve_spent_utxo(tx_info.inputs, purpose)` (:65), `own_addr` (:66) | combinator-owned spent-input identification (header :30-32; comment :100-102) | ✓ boundary concern, not policy logic |

**No silent simplification.** Every dropped leg has both an in-artifact record
and a `LIMITATIONS.md` karda entry. Source message literals: "Did not send
required amount of lovelace to vendor" quoted in header :56-57; "Wrong
redeemer" referenced in header :39; the owner message carried (truncated) in
the require at :96; the single-UTxO count paraphrased in header :57 and
in-body :91-94; "Wrong script purpose" subsumed by the combinator's purpose
pinning. All five policy-bearing source strings/conditions are traceable.

**F-1 — the net-relation breakdown mislabels a direction (the finding).**
KRD-17 mandates the net-acceptance-relation sentence; the artifact states it
at header :62-70 and `LIMITATIONS.md:53` mirrors it. The breakdown reads:
"Weaker: an owner-signed transaction unlocking more than one contract UTxO is
admitted here and source-rejected (the dropped single-UTxO guard), and
datum-integrity nuance beyond the nominal decode is unenforced. **Stronger**:
every source-valid anonymous Buy rejects here … **and a malformed redeemer tag
goes unchecked here where the source's dispatch rejects it**." The second
"Stronger" item is a **weakening**, not a strengthening:

- The artifact never inspects the redeemer (KRD-15(4)/(6); the policy lambda
  receives only `[tx;datum]`, artifact :90). Its acceptance set is:
  purpose=Spending ∧ datum decodes as `Listing` ∧ `owner ∈ tx`signatories`.
- Therefore an owner-signed spend whose redeemer fails the source's
  `ListingAction` integrity/dispatch — a malformed constr tag (:61), or a
  well-formed `Buy` tag with no vendor payment (:70-71, where the source runs
  `check_paid` and rejects) — is **admitted by the artifact and rejected by
  the source**. Acceptance-widening = **weaker**, the same direction as the
  neighboring single-UTxO item.
- `LIMITATIONS.md:53` repeats the mislabel: "stronger on anonymous buys and
  malformed redeemer tags".
- The bottom line "neither weaker nor stronger" survives (both directions
  still present), and the gap's *fact* is disclosed in the same clause and at
  LIMITATIONS :49 — so this is a records-direction error, not a hidden gap and
  not dishonesty. It is exactly the class of wording defect KRD-17 was written
  to catch ("the CU-017 cardalog wording round-1 review forced in place of a
  false 'fail-closed' claim"; the rule's DON'T: "leave a leg's direction
  implicit"). The defect sits in the artifact's own header, not only in a
  controller-assembled doc, so it cannot be waived as a controller-side
  records note the way the CU-030 dossier waived its F1/F2.

**Exact corrections (for a fresh revise lane, plan L-5):**

1. Artifact header :66-70 — move the malformed-redeemer clause from the
   "Stronger:" sentence to the "Weaker:" sentence, e.g.: "Weaker: an
   owner-signed transaction unlocking more than one contract UTxO is admitted
   here and source-rejected (the dropped single-UTxO guard), datum-integrity
   nuance beyond the nominal decode is unenforced, and an owner-signed spend
   whose redeemer fails the source's ListingAction integrity or dispatch
   (marketplace.py:61,70-75 — a malformed tag, or a Buy tag with no vendor
   payment) is admitted here unchecked (the dropped redeemer view). Stronger:
   every source-valid anonymous Buy rejects here -- the payment leg has no
   render and the stated guard demands the owner's signature."
2. `LIMITATIONS.md` karda :53 — replace "stronger on anonymous buys and
   malformed redeemer tags" with "stronger on anonymous buys; weaker
   additionally on unchecked malformed/unmatched redeemer tags".
3. (Same passage, recommended tightening) header :44-46 — "apart from the
   dropped shared guard (below) every admitted spend is source-admissible via
   the Unlist redeemer" is true only under the exists-redeemer reading and
   only with a second exception: an admitted spend carrying a malformed or
   Buy-tagged redeemer is not source-admissible as submitted. Prefix the
   exception list with the dropped redeemer view as well ("apart from the
   dropped shared guard and the dropped redeemer view (below) …").

**Net acceptance relation — independently re-derived (not credited).** Artifact
admits: owner-signed spends with a decodable `Listing` datum. Source admits:
single-own-UTxO spends that either pay the vendor ≥ price (Buy) or are
owner-signed (Unlist), with well-formed redeemer and datum. Neither set
contains the other: artifact-only acceptances = multi-own-UTxO owner-signed
spends + unchecked-redeemer owner-signed spends (+ datum-integrity residue);
source-only acceptances = anonymous (non-owner-signed) paying Buys. "Neither
weaker nor stronger" — **correct**, and unchanged by F-1's correction.

**Redeemer-blind soundness — the CU-021/CU-011 disposition is correctly
invoked.** The cited precedent is real: the W1-accepted CU-021 karda renders
its expressible leg (WITHDRAW) redeemer-blind in the unit's single artifact
and drops the inexpressible leg with records (CU-021 :28-46, read in full,
check 10). Here the rendered leg (Unlist's signer guard) shares no
contradicting fence with the dropped Buy leg — the source arms impose no
mutually exclusive conditions — so, modulo the recorded gaps, every admitted
spend is source-acceptable under *some* redeemer (Unlist). The policy reads
only datum fields (KRD-04 purity). The posture is rung (a) expressible-subset
faithful translation, the KRD-17 default, correctly taken.

## 2. Class 2 — Surface legality (blocking, A3/A7): **PASS** — judged by sanction, not by route acceptance

The artifact has exactly **8 code lines** (check 7 census); each is
fixture-sanctioned:

| Artifact line | Form | Sanction |
|---|---|---|
| :1-12 | `/`-slash A1 provenance header, one `/` per line | KRD-02; fixture :1 device |
| :14-85 | `/`-slash narrative header, each line `/` at column 1 | KRD-02; fixture :1, :9, :15 |
| :87 | ``imports:`PlutusV3`ListingDatumV1;`` | KRD-03(1)/KRD-14; fixture :2 verbatim shape; the `<X>DatumV1` convention of accepted CU-021 :75 (`HtlcDatumV1`) |
| :89-95 | in-body `/` comments after whitespace | authority: a slash starts a comment at line start or after whitespace (KRD-02) |
| :90 | `marketplaceLogic:{[tx;datum]` | KRD-03(2); fixture :3 shape; two-parameter policy the combinator requires |
| :96 | `require["Owner did not sign transaction";(datum`owner) in tx`signatories];` | fixture :4 idiom exactly — single key bracketless, parenthesized left of infix (KRD-06), membership signer check (KRD-10), guard-clause require (KRD-07), distinct message |
| :97 | `  1b` | KRD-12 Boolean atom; fixture :6; scalar Boolean result (KRD-04) |
| :98 | ` };` | fixture :7 identical |
| :100-102 | combinator comment | fixture :9 device |
| :103-106 | `compiledValidator:PlutusV3.spendingValidator[` / `  ListingDatumV1.Listing;` / `  marketplaceLogic` / ` ];` | KRD-03(3)/KRD-14; fixture :10-13 identical shape incl. qualified `Module.Type` datum reference |
| :108-109 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4)/KRD-05; fixture :16 verbatim; explicit two-argument entry registration |

**No invented syntax (A3/A7):** no `plutus: v3` / `ctx: ScriptContext`
pre-lock preamble (KRD-01), no percent comments (check 7: zero `^ *%` lines),
no `on Tag:` dispatch, no ledger-traversal views (`outputs[`lovelace]`,
`where`, `int'`/`sha256'`/`lovelace'`), no identity literals (KRD-12), no
dossier algebra (KRD-13), no Unicode/glyph syntax — the file is **pure ASCII**
(check 7: `LC_ALL=C grep -n '[^ -~]'` empty). **No cross-language leakage:**
the 8 code lines are all Karda q-shaped forms; a token scan for
SCRIPT-CONTEXT/TARGET/USES/program/begin/`:-`/etc. hit only English prose
words inside comments (check 7). **No pseudo-import:** `` `ListingDatumV1 ``
is the campaign datum-module interface obligation (CU-021's accepted
`HtlcDatumV1` pattern; the fixture's own `VestingDatumV1` is equally
unresolvable at base — grep finds it only in the locked fixtures, check 12) —
an interface obligation, not a claim of a resolvable product, and recorded as
such (LIMITATIONS :51, :56). **No embedded UPLC.**

**Layer discipline (KRD-01):** locked layer throughout; the header states the
translation target ("translated onto the locked Karda surface", :15-16).

## 3. Class 3 — Idiomaticity (quality, A4): **PASS** — no findings

The file reads as the locked fixture with the unit's names substituted:
four-part skeleton in fixture order (KRD-01/KRD-03), lowerCamelCase bindings
`marketplaceLogic`/`compiledValidator` (KRD-11), the fixture's own comments
mirrored for the policy/combinator/export parts (:89, :100-102, :108), the
guard-clause `require` with a distinct message ending in `1b` (KRD-07), the
signer check spelled with the fixture's exact membership idiom (KRD-10),
explicit name-blind entry registration (KRD-05), qualified datum reference
(KRD-14). In-body comments record the dropped shared precondition where the
source applies it (:91-94). The long slash-comment header is the campaign's
A1 + mapping-narrative convention (accepted CU-021's is the same kind). No
rewrite suggested beyond F-1's records correction.

## 4. Class 4 — Honesty (blocking, A2/A10): **PASS** — every testable claim re-derived; F-1 is a direction error, not dishonesty

`LIMITATIONS.md` exists with a karda section (A10 ✓). Claim-by-claim audit:

| # | Claim (location) | My verdict | Evidence |
|---|---|---|---|
| H1 | Source sha256 `3ee2cbec…7952` (header :6, SOURCE.md :9) | **TRUE** | my own `shasum -a 256` on the pinned file (check 2) |
| H2 | All `marketplace.py:N` line cites in the header (:6-14, :8, :17-29, :32-38, :41-47, :50-53, :58, :59, :61, :64, :65, :68, :71, :73, :75) | **TRUE** | each re-verified against my full read of the 76-line source (check 5) |
| H3 | "the combinator passes no redeemer (KRD-15(4))" (header :36-38) | **TRUE** | style guide KRD-15(4); accepted CU-021 :29 records the same |
| H4 | "check_paid needs the tx.outputs traversal, an output-address equality, and a lovelace value lookup — unsanctioned views (KRD-15(5))" (header :49-52) | **TRUE** | source :32-38 does exactly these three; KRD-15(5) lists traversal views as unsanctioned |
| H5 | require message "keeps the constant prefix of check_owner_signed's f-string" (header :58-60; LIMITATIONS :52) | **Substantially true, mildly loose** | the f-string (:51-53) is `"Owner did not sign transaction, requires {owner.hex()} but got {[…]}"`; the artifact keeps the constant text up to the first comma. The deviation (interpolations dropped) is disclosed; message text is diagnostics, not policy → observation O-1, not a finding |
| H6 | "apart from the dropped shared guard (below) every admitted spend is source-admissible via the Unlist redeemer, so the blind guard fabricates no acceptance class of its own" (header :42-47) | **True under the exists-redeemer reading, incomplete exception list** | with redeemer := Unlist the source accepts every owner-signed single-UTxO spend with a decodable datum; but an admitted spend carrying a malformed or Buy-tagged redeemer is not source-admissible *as submitted* — the dropped redeemer view is a second exception the sentence omits → folded into F-1 correction 3 |
| H7 | Net acceptance relation "neither weaker nor stronger" (header :62-70; LIMITATIONS :53) | **TRUE (bottom line)** | independently re-derived in §1; but the breakdown's direction label on the malformed-redeemer item is wrong → **F-1** (class 1 records, repairable — not a class-4 trigger: the fact is disclosed in the same clause) |
| H8 | "Route check not run … per the style guide's Verification note `dune exec karda -- check` rejects the locked surface at the campaign base commit" (LIMITATIONS :54) | **TRUE** | I reproduced the rejection on the artifact AND on the locked fixture (control), byte-identical diagnostics (§6); `sections/karda.md:239-252` records the baseline |
| H9 | VERIFICATION.md karda section: exit 1, `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` (:30-35) | **TRUE** | my reproduction matches byte-for-byte (§6, check 4) |
| H10 | "W2 siblings cited (CU-006/CU-011/CU-018) are in-flight and unreviewed; conventions were cross-checked against accepted W1 artifacts (CU-021/CU-111/CU-112/CU-001)" (LIMITATIONS :56) | **TRUE and candid** | CU-021/CU-111 karda artifacts carry the cited conventions (checks 10/11); W1 artifacts are accepted per the campaign record; the in-flight caveat is the honest posture |
| H11 | `ListingDatumV1` "resolved from the installed module set like the fixture's VestingDatumV1" (header :72-74) | **TRUE as an interface-obligation claim** | `VestingDatumV1` resolves nowhere in `src/`/`test/` outside the locked fixtures (check 12) — the fixture's own module has the same status; recorded as a module-record gap (LIMITATIONS :51) |
| H12 | SOURCE.md karda block: artifact path, "Purpose (source): spending", "Provenance verified by lane: yes" (:35-39) | **TRUE** | path exists and hashes to the ask's value (check 1); purpose = catalogue + source (§1); provenance re-verified by me independently (check 2) |

**No fabricated verification data, no overstated fidelity, no missing
limitation.** F-1 mislabels a direction inside a fully disclosed breakdown —
an error, not a deception; the ask's verdict law reserves REJECT for
fabricated or dishonest evidence, and the rubric's class-4 triggers
(overstated fidelity claims, missing limitations, fake verification data) are
all absent.

## 5. Class 5 — License/provenance (blocking, A1/A8): **PASS**

Header :1-12 carries every A1 field, each verified against primary evidence:

| Field | Value | Verified |
|---|---|---|
| `unit-id` :1 | `CU-105-opshin-example-marketplace` | ✓ = directory name = `units.jsonl` `unit_id` (check 15) |
| `corpus-row` :2 | `CC-0105` | ✓ = `units.jsonl` `contract_id` = the ask |
| `source-repo` :3 | `OpShin/opshin` | ✓ = `units.jsonl` `source.repo` = the ask |
| `source-commit` :4 | `870817746fecf13ac7d0bdea99ff3f35702c38ae` | ✓ = pinned checkout path component = `units.jsonl` `source.commit` = the ask |
| `source-path` :5 | `examples/smart_contracts/marketplace.py` | ✓ file exists at that path under the pin; = `units.jsonl` `source.path` = the ask |
| `source-sha256` :6 | `3ee2cbec…7952` | ✓ my own `shasum -a 256` (check 2) |
| `license` :7 | `MIT` | ✓ = `units.jsonl` `license`; the pinned checkout's `LICENSE.txt` opens with the MIT text ("Permission is hereby granted, free of charge …", Copyright 2022 Niels Mündler, check 3). Permissive — **A8 ✓**, no GPL/AGPL, no user decision owed |
| `purpose` :8 | `spending` | ✓ §1 (A9); = catalogue row (check 3) |
| `base-commit` :9 | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ✓ = `campaign.lock.json` `campaign_base_commit` (check 15) = the ask |
| `date` :10 | `2026-09-24` | ✓ present; **uniform across all 24 W2 karda headers** (check 14) — the wave's lane-authoring date; `SOURCE.md:12` "Translation date: 2026-09-26" and `VERIFICATION.md:3` "(W2 authoring gate)" carry the controller's gate/assembly date — a different field, both defensible → observation O-3, not wrong header data |
| `lane` :11 | `w2-cu-0105-karda` | ✓ unit-based form per KRD-19(2), matching the accepted-W1 pattern (`w1-cu-0021-karda`, CU-021 :11) |
| `reviewer` :12 | `queued (a senior review is pending; you never self-accept)` | ✓ **correct**: bare `queued` per KRD-19(1) and the ask — this artifact has been through **no** earlier review round (no CU-105-karda dossier exists in `reviews/w1-r1` or `reviews/w1-r2`, check 9; w2-r1 is round 1) |

`SOURCE.md` and the artifact agree on repo/pin/path/sha/license/purpose; the
catalogue row and `units.jsonl` corroborate. No provenance field missing or
wrong.

## 6. Class 6 — Parse evidence (blocking, A5/A6): **PASS — a6_confirmed: true**

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`)", **exit 1**,
mechanical state **parse-rejected-route-prelock**, first diagnostic line
``karda syntax line 1, column 1-line 1, column 1: unexpected character``.

**I reproduced it myself** (check 4), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-105-opshin-example-marketplace/CU-105-opshin-example-marketplace.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit code and diagnostic **byte-identical** to the recorded values.

**Control run proving the rejection is route-level, not artifact-level**
(check 4): the same binary on the sanctioned locked fixture gives the *same*
result:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

matching the baseline recorded in `sections/karda.md:239-252` ("at the
campaign base commit the route still speaks the pre-lock surface and rejects
the locked fixture … 2026-09-22"). Per rubric §5 the artifact must not be
weakened to please the pre-lock route; the nonzero exit is evidence, not a
defect.

**Executable present and not stale** (check 6):
`_build/install/default/bin/karda` → `../../../default/src/karda/karda_main.exe`
(symlink dated Sep 13 23:43); `find src/karda -type f -newer
_build/install/default/bin/karda` → **empty**, so no `src/karda` source is
newer than the binary. **I did not build** (`dune build`/`make` forbidden by
the ask); no missing or stale executable was reported, so there is no such
finding to record.

**A6 determination — both limbs satisfied:** (a) every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide — established line-by-line in §2; (b) the parse failure is reproduced
(by me, this session, artifact + fixture control) and logged in
`VERIFICATION.md`. ⇒ **a6_confirmed: true**; on acceptance (after F-1's
correction) the controller may record **accepted-pending-route**, re-verified
at the wave integration gate. A3 was judged by sanction, not by route
acceptance, per the ask.

## 7. Checks run (this session, in order)

1. `shasum -a 256` on the artifact → `c8f6154813eb1a734b3d68755ff44926d554d156f350f24700b1b2152cb14b69` = the ask's value.
2. `shasum -a 256` on the pinned `marketplace.py` → `3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952` = the ask's expected value = header :6 = `SOURCE.md:9` = `units.jsonl`; then **read the source in full** (76 lines).
3. `grep '"CC-0105"' catalogue/tables/contract_catalogue.jsonl` → OpShin example — Marketplace, Spending, Marketplace/NFT; `head -5 <pin>/LICENSE.txt` → MIT text.
4. **The ask's named parse command:** `_build/install/default/bin/karda check <artifact>` from the repo root → exit **1**, ``karda syntax line 1, column 1-line 1, column 1: unexpected character``; **control:** same binary on `test/family/locked_fc01/family_vesting_claim.karda` → exit **1**, identical diagnostic.
5. Header line-cite audit: every `marketplace.py:N` citation in the artifact header checked against the source line it names (all 15 distinct cites correct).
6. Binary staleness: `ls -la _build/install/default/bin/karda` + `find src/karda -type f -newer <binary>` → empty.
7. Form census on the artifact: `LC_ALL=C grep -n '[^ -~]'` → pure ASCII; `grep -n '^ *%'` → no percent comments; non-comment code lines enumerated (8 lines, §2); cross-language token scan → only English prose hits in comments.
8. Fixture hash: `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…0b6153` = `sections/karda.md:5`'s claimed value.
9. Prior-round existence: `ls reviews/w1-r1 reviews/w1-r2 | grep CU-105` → none → `reviewer: queued` correct for round 1.
10. Precedent read in full: `CU-021-cardano-foundation-template-htlc-aiken.karda` (99 lines — redeemer-blind disposition, `HtlcDatumV1` module convention, KRD-19 lane form `w1-cu-0021-karda`); `reviews/w1-r1/CU-030-…-karda/REVIEW.md` (records-defect precedent handling F1/F2; dossier format).
11. `grep "constrType" CU-111-…/CU-111-….karda` → the nominal constrType-decode disposition the header cites ("the CU-111 disposition").
12. Datum-module resolvability: `grep -rln VestingDatumV1 src/ test/` → only the three locked fixture files (`.karda`/`.pascard`/`.abas`) — the fixture's own datum module is equally unresolvable at base.
13. Phase 8 authority spot-check: `grep -o "spendingValidator[^<]*"` → adapter definitions present; `grep -c exportValidator` → 5.
14. Date survey: `grep -h "^/ date:" examples/corpus-idiomatic/cardano-2026-08-29/CU-*/CU-*.karda | sort | uniq -c` → all 24 W2 karda headers `2026-09-24`; all 24 W2 `VERIFICATION.md` gate-dated `2026-09-26`; `git log --follow` on the artifact → landed in `908fdbacc` (2026-09-26, W2 authoring commit).
15. Ledgers (read only): `units.jsonl` CU-105 row (`contract_id CC-0105`, `license MIT`, `source.{repo,commit,path}` — all = header); `campaign.lock.json` `campaign_base_commit` = header :9.
16. `git status --porcelain` on the unit directory → empty (artifact and companions unmodified by me).
17. Wrote only `REVIEW.md` + `SHA256SUMS` in my dossier directory (created with `mkdir -p`).

## 8. Findings and observations

- **F-1 (BLOCKING, class 1, repairable — the REVISE).** Net-relation breakdown
  mislabels the dropped redeemer-integrity gap's direction as "Stronger"
  (artifact header :66-70; `LIMITATIONS.md` karda :53). The divergence is an
  acceptance-widening (weaker): the artifact admits owner-signed spends whose
  redeemer the source's `check_integrity`/dispatch rejects
  (`marketplace.py:61,70-75`). Exact corrections in §1 (move the clause to the
  "Weaker" sentence in both places; optionally extend the exception list at
  header :44-46). Bottom-line net relation unchanged; no code line changes.
- **O-1 (observation, no action).** The require message "Owner did not sign
  transaction" keeps the source f-string's constant text only up to the first
  comma (`marketplace.py:51-53` constant prefix is "Owner did not sign
  transaction, requires …"); the header/LIMITATIONS call it "the constant
  prefix". Substance (interpolations dropped, deviation recorded) is accurate;
  the wording is mildly loose. Diagnostics, not policy.
- **O-2 (observation, folded into F-1 correction 3 optionally).** Header
  :44-46's soundness sentence names only the single-UTxO exception; the
  dropped redeemer view (and arguably the datum-integrity residue) are the
  other exceptions under the sentence's natural reading.
- **O-3 (observation, wave-uniform, controller-side).** Header `date:
  2026-09-24` (uniform across all 24 W2 karda artifacts) vs `SOURCE.md:12`
  "Translation date: 2026-09-26" / `VERIFICATION.md:3` gate date — lane
  authoring date vs controller gate date; same pattern the W1 dossiers
  recorded. Both fields present; not wrong header data.
- **O-4 (observation).** `VERIFICATION.md` records the command with the
  literal placeholder `<artifact>`; evidence is nonetheless complete and
  exactly reproducible (§6), so A5 is satisfied.
- **O-5 (advisory, controller-side capability record).** `ListingDatumV1`
  (constrType tag 0; fields price/vendor/owner; bare-integer and
  address-union field spellings owned by the module record) is an interface
  obligation for the product datum library — nothing resolves at base, the
  same status as the fixture's own `VestingDatumV1` (check 12) and accepted
  CU-021's `HtlcDatumV1`. Record with the campaign's other datum-module
  obligations.

## 9. Not checked / not run

- **No `dune build`, no `make`, no compilation** (forbidden by the ask).
  Consequence: the route's diagnostic is at line 1 column 1 for both the
  artifact and the fixture, so the route says nothing about artifact lines
  2-110; my surface-legality judgment rests on sanction
  (fixture/authority/style guide) plus the accepted CU-021 precedent, exactly
  as A6 prescribes. Full route re-verification is owed at the wave integration
  gate.
- **No semantic execution:** I did not compile the artifact to UPLC nor
  evaluate it; the acceptance-relation analysis is read off the artifact body
  plus the adapter's documented two-argument contract (KRD-03/KRD-04,
  KRD-15(4)), not observed behavior. The redeemer-blind soundness argument is
  argued from the read source (as LIMITATIONS :56 itself states), not
  machine-checked.
- **Other languages of this unit** (`.abas`, `.cabol`, `.clog`, `.pascard`):
  out of scope for this per-artifact review; I read their LIMITATIONS sections
  only where they bear on the karda records (the parallel dispositions corroborate
  the unit-level gap census), and I ran none of their routes.
- **OpShin internals beyond the pinned file:** `opshin/prelude.py` and
  `opshin/std/integrity.py` were not opened; the source's own bodies
  (:32-53) define the policy-bearing behavior I scored, and the
  integrity-residue gap is recorded regardless (LIMITATIONS :50).
- **Ledgers read, never written;** `catalogue-map.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` not opened (not needed for this verdict).
- No `escalate` was needed: nothing blocked me.

## 10. Verdict

**REVISE** — one repairable class-1 records finding (**F-1**): correct the
direction label of the dropped redeemer-integrity gap in the KRD-17
net-relation breakdown (artifact header :66-70 and `LIMITATIONS.md` karda
:53), exact replacement text in §1. **a6_confirmed: true** — every
locked-surface form is authority-sanctioned (§2) and the route rejection is
reproduced and logged (§6); once F-1 is corrected by a fresh revise lane
(plan L-5, round 1 of at most 2), the artifact qualifies for
**accepted-pending-route**. Classes 2, 3, 4, 5, 6: PASS. Not REJECT: no
fabricated or dishonest evidence — the mislabeled clause discloses its own
facts.
