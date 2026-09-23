# Senior review (W1 round 1) — CU-025-cardano-foundation-template-payment-spli × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; six non-blocking observations (§7) recorded for the controller,
none requiring an artifact change. The pre-lock route rejects the artifact at
the base commit (`karda check` exit 1, diagnostic reproduced byte-identical to
`VERIFICATION.md:35` and identical to the locked fixture's own baseline
rejection), so the controller-side recording is **accepted-pending-route** per
rubric §5 and the ask's verdict law. The artifact is a fail-closed (constant
`0b`, reject-all) translation of a payment splitter whose two policy legs —
closed payee set and fee-corrected equal split — are both wholly inexpressible
on the locked Karda surface; every leg, the parameter-relocation decline, the
required-Just datum deviation, and the net acceptance relation ("strictly
STRONGER") are documented in the artifact's comments and in `LIMITATIONS.md`
with source line citations, and I re-derived every citation against a full read
of the source. The expressible subset is genuinely empty, the degenerate
constant-reject policy is authority-sanctioned (conformance matrix "`0b`
rejects"; KRD-17 reject-all; reviewed CU-017 precedent), and the artifact
stands as-is at sha256
`221a90367741eb80cf94e04583b2d61c13916ec14302f122c115fde73d4d3121`.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.karda` — 81 lines, sha256 `221a9036…d3121` = the hash the ask names (my `shasum -a 256`, check 1). Landed in commit `6697c680e` (W1 authoring); `git status --porcelain` on the unit directory is empty (check 21).
- **Corpus source of record (read in full, 355 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/onchain/aiken/validators/payment-splitter.ak` — sha256 `e6d3807780956d4efc491cf6961a0b1d12ef475d5cea5a487dd0752102dcf7d2` = the expected value in the ask, in the artifact header (line 6) and in `SOURCE.md:9` (check 2). Read and hashed only; **no corpus code executed**.
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines), `LIMITATIONS.md` (82 lines; karda section = lines 53–65), `VERIFICATION.md` (43 lines; karda section = lines 30–35) — all read in full this session; every testable claim re-derived from primary evidence (§4, §5).
- **Style authorities read:** `sections/karda.md` (KRD-01…KRD-19 + Verification note, 338 lines, read in full), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 8), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (1337 lines, sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 9; cited regions 183–196, 425–445, 860–1000, 1035–1045, 1195–1290 read), `FC00-always-accept/karda/port.karda` and `FC06-htlc-hashlock/karda/refund.karda` read in full (check 22), `REVIEW-RUBRIC.md` read in full, `HARNESS.md:55-80` (baseline route evidence), `WORK-ORDER-TEMPLATE.md:112,122-123` (reviewer-token law).
- **Precedent dossiers read:** `reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-karda/REVIEW.md` (ACCEPT, a6_confirmed; confirmations C-1 constant `0b`, C-2 unauthored datum-module import, C-3 unused lambda parameters — the identical zero-expressible-legs posture, cited by LIMITATIONS:55); `reviews/pilot-r1/CU-029-cardano-foundation-template-simple-trans-karda/REVIEW.md` (grep: ACCEPT, required-Just datum deviation recorded at row 10 of its fidelity table — the precedent LIMITATIONS:58 cites); `reviews/w1-r1/CU-021-cardano-foundation-template-htlc-aiken-karda/REVIEW.md` (regions only: its class-5 rulings on the identical reviewer token and lane-id pattern, A-2/A-3) — consulted solely for wave-wide header-convention adjudication, never as proof of this artifact's content.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Date 2026-09-22. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact header line 9; `git merge-base --is-ancestor` → ancestor of HEAD, check 12). W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are controller-assembled from that self-report, so I treated every claim in them as an assertion to test, never as proof — §4/§5 list each testable claim and the primary evidence I checked it against.
- **Writes:** only this dossier directory (`…/reviews/w1-r1/CU-025-cardano-foundation-template-payment-spli-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) read, created, modified or staged. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`, no branch switch.** Corpus read + hashed, never executed.

---

## 1. Class 1 — Fidelity: **PASS**

The source (`payment-splitter.ak`) is a single-purpose **spending** validator
(catalogue row CC-0025 "Script purpose: Spending", check 13; ask) with one
handler `spend` (24–100) and `else(_) { fail }` (102–104). Its policy:

| Source element (payment-splitter.ak) | Where traced | Citation check (my full read) |
|---|---|---|
| `script_hashes: List<VerificationKeyHash>` parameter (23); payees = parameter-mapped VerificationKeys (30–31) | artifact header 39–45; LIMITATIONS karda entry 3 — relocation **declined with reason** (see below) | ✓ line 23 is the parameter; 30–31 the `list.map` |
| Closed-set leg: `list.difference(list.unique(output_credentials), payees) == []` (38–41, with 35–36 credential projection) | artifact header 24–28 + lambda comments 53–57; LIMITATIONS entry 1 | ✓ 38–39 comments, 40–41 the difference test |
| Equal-split leg: per-payee output sums (47–62), input sums (64–75), fee-payer branch `payee_input_sum > 0` → `payee_output_sum - (payee_input_sum - fee)` (77–84) | artifact header 26–28 + lambda comments 58–63 ("output lovelace minus (input lovelace minus fee, when that payee funds the transaction)"); LIMITATIONS entry 1 citing 43–86 | ✓ mechanism described accurately, incl. the branch condition |
| Net-equality check `list.all(...)` vs `option.or_else(list.head(output_values), 0)` (87–94) | LIMITATIONS entry 1 citing 87–94; header 20–21 "every payee's fee-corrected net lovelace is equal" | ✓ |
| Conjunction `and { has_no_additional_payees, is_split_equally }` (96–99) | header 19–20 "accepts iff both legs hold" | ✓ |
| `else(_) { fail }` (102–104) | header 37–39 + LIMITATIONS entry 8: non-spending purposes reject at the combinator's script-info boundary | ✓ realized by the adapter's `require["Not a spending script";1=constrTag scriptInfo]` (authority LD-K3 listing, region 860–1000 read) — same verdict class, preserved mapping |
| `_datum: Option<Datum>` ignored, accepts None (15–17, 25) | header 29–31 + 69–74; LIMITATIONS entry 4 (required-Just deviation) | ✓ underscored at 25; `Datum { owner: VerificationKeyHash }` at 15–17 |
| `_redeemer: Redeemer { message: ByteArray }` ignored (19–21, 26) | header 29–31; LIMITATIONS entry 5 | ✓ combinator passes no redeemer: adapter calls `result:userFunc[ctx`tx;typedDatum]` — exactly two arguments (authority LD-K3, region read) |
| No signature requirement (any payee settles; source comments 10–13) | header 16–17, 31–33; LIMITATIONS entry 6 — no surrogate signer gate fabricated | ✓ no `check`/signature call anywhere in the validator body |
| Two Aiken tests (107–355) | LIMITATIONS entry 7: host-side test code, no locked-surface counterpart | ✓ test-only payee hashes (226–233, 335–342) NOT embedded in the artifact — A7 no fabrication |

**Purpose never swapped (A9):** header line 8 `/ purpose: spending`; the entry is
built with `PlutusV3.spendingValidator[…]` (artifact:75), whose call site states
Spending purpose (KRD-03; authority LD-K3: "The imported combinator states
Spending purpose at the call site").

**The inexpressibility claim is verified, not credited.** Header 23–28 and
LIMITATIONS entry 1 claim no sanctioned TxInfo view exposes inputs, outputs,
values, or fee. Checked against the authorities: the locked surface's documented
checked views are the validity views (`tx[`validity;`from]`, `tx[`validity]` —
authority region 977–981: "documented checked view, not raw V3 field 7") and
fixture-attested `tx`signatories` membership; KRD-15(5) rules output/value sums,
`where` masks, `credential'`, `lovelace'`, `int'` "attested only on the pre-lock
route; not in the locked contract" (the LD-K1 fragment `amounts:outputs[`lovelace]`
is expressly "supplemental" design material, authority region 878–882, and
KRD-08 cites it only for the reduction idiom); KRD-15(6): "TxInfo views beyond
the documented ones … are unsanctioned guesses"; the frozen extension list is
exactly `module`/`imports:`/namespace resolution/`constrType`/`cast`/
`spendingValidator`/`exportValidator` (authority invariant 5, region 1260–1290
read). No fee view, no output traversal, no credential projection exists.

**The expressible subset is genuinely empty.** The source states no signer
condition, no deadline, no datum/redeemer condition — so there is no
`require`-able guard over the two sanctioned views (`signatories`,
`validity`) that would not be a surrogate teaching a condition the source does
not state (KRD-10 DON'T; FC00 `port.karda:12-14` read: "a comparison over live
context data … says 'no condition' only by surrogate"). KRD-17's ladder then
applies: accepting would authorize unverified state transitions (skimming to
non-payees, unequal splits), so rung (b) fail-closed is mandatory over rung (c)
fail-open (the source's legs are substantive, not no-op-ish accepts); and
"When the whole policy is inexpressible, reject-all and no-export are permitted
postures: reject-all as a policy lambda that never admits" (KRD-17) — the
artifact's constant-`0b` `splitLogic` is exactly that, matching the reviewed
CU-017 karda ACCEPT precedent (read in full; its confirmation C-1 rules the
constant-`0b` posture sanctioned, citing the conformance matrix "`0b` rejects;
`1b` returns actual UPLC Unit", authority region 1195–1290 read).

**Net acceptance relation stated and correct (KRD-17 sentence law):**
LIMITATIONS entry 2 — "strictly STRONGER than the source - it accepts nothing
where the source conditionally accepts compliant equal-split spends; no input
is accepted that the source would reject." Artifact acceptance set = ∅, a
proper subset of the source's. Header 33–37 says the same. Correct.

**Parameter-relocation decline is compliant, not a silent simplification.**
KRD-19(3) makes datum relocation the default but routes to gap-recording where
relocation would change the policy, and forbids both fabricated key hashes and
unresolved parameter symbols. Here relocation is literally unspellable: the
authority's `constrType` attests only scalar `PubKeyHash`/`POSIXTime` field
types (region 947–958 read; KRD-14) — no list-typed field constructor exists in
the frozen extension list — and relocating payee selection into output datums
would move it from script instantiation (the source's per-group script hash,
source comments 12–13) to datum configuration, a trust-model change. The
artifact neither embeds the source's test key hashes nor leaves `script_hashes`
as an unresolved symbol; the gap is recorded twice (header 39–45, LIMITATIONS
entry 3) with the sibling divergence disclosed ("the cabol sibling could
relocate under its own law"). Judged against the rubric's law ("judge the
recording, not the gap"): the recording is complete and accurate.

**Required-Just datum deviation:** forced by the locked combinator
(`unwrapJust` → `require["Expected Just";0=constrTag maybeData]`, authority
LD-K3 listing; KRD-15(3) "a no-datum spending validator is unattested"),
disclosed at header 69–74 and LIMITATIONS entry 4, with the CU-029 precedent —
which I verified: the CU-029 karda pilot-r1 review (ACCEPT) records the same
deviation ("Nothing/malformed datum now rejects — a failure mode absent from
the source, recorded as such"). Under the constant-`0b` policy the deviation is
net-invariant (every spend rejects either way).

No policy-bearing literal, branch, operator, or state transition is missing
without a limitations entry. Class 1 passes.

## 2. Class 2 — Surface legality (A3/A7): **PASS** — judged by sanction, not route acceptance

Form-by-form against the locked fixture (read in full, hash-verified) and the
authority:

| Artifact form (line) | Sanction |
|---|---|
| `/`-comment lines at line start (1–47, 49-header block, 51, 69–74, 80) and after leading whitespace inside the lambda (53–65) | KRD-02; authority region 983–985: "A slash starts a comment at the beginning of a line or after whitespace"; fixture:1 precedent; in-lambda comment blocks precedent: accepted CU-017 karda (32–56) |
| `imports:`PlutusV3`SplitDatumV1;` (49) | KRD-03(1)/KRD-14; fixture:2 `imports:`PlutusV3`VestingDatumV1;` — identical shape. Unauthored module: `grep -rln SplitDatumV1 src/ test/` → no match (check 19), exactly like `VestingDatumV1`, which exists only inside the three locked fixtures (check 19) — fixture convention / "public implementation contract" pending authoring, confirmed as not an A7 pseudo-import by the CU-017 review C-2. Domain naming follows the accepted CU-029 `SimpleTransferDatumV1` precedent (check 17) |
| `splitLogic:{[tx;datum] … 0b\n };` (52–67), including the fixture's leading-space ` };` | KRD-03(2); fixture:3–7 (`claimLogic:{[tx;datum] … 1b\n };`); lowerCamelCase per KRD-11 |
| `0b` Boolean atom as the whole body (66) | KRD-12; authority LD-K3: "The adapter statically rejects a policy function with a non-Boolean result. Thus `0b` rejects"; conformance matrix "Karda composition": "`0b` rejects; `1b` returns actual UPLC Unit" (region 1195–1290 read); KRD-17 reject-all; CU-017 review C-1 |
| `compiledValidator:PlutusV3.spendingValidator[\n  SplitDatumV1.SplitDatum;\n  splitLogic\n ];` (75–78) — dot-qualified namespace refs, leading-space ` ];` | KRD-03(3); fixture:10–13 structurally verbatim. Dot paths are sanctioned for namespace references (fixture:11 `VestingDatumV1.VestingDatum`); KRD-06 forbids dots only as field access on local values — none here |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (81) | KRD-05; fixture:16 verbatim; two-argument explicit entry selection |
| No inline datum declaration anywhere | KRD-14 DO (datum types come from imported modules, never inline) |

Nothing else appears: no percent comments (KRD-02 DON'T; authority conformance
matrix "Karda applies q slash-comment rules and does not treat percent as a
comment"), no `plutus: v3`/`ctx:` preamble (KRD-01 DON'T), no `on Tag:`
dispatch or `validator … { … }` block (KRD-07/KRD-13/KRD-15(4)), no
`cast`/`constrTag`/`unwrapJust` hand-decoding in artifact code (KRD-04 DON'T —
those are adapter library code, authority LD-K3 listing), no identity literals
(KRD-12 DON'T; authority open decision region 183–196 read: "The exact AdaBasic
and Karda constant-literal spellings remain open decisions"), no pre-lock
traversal views (`int'`, `lovelace'`, `where` masks — KRD-15(5); contrast the
pre-lock FC06 `refund.karda`, read), no retired vector-leg/dossier
algebra/Unicode glyph syntax (KRD-13). No cross-language leakage: the file is
pure q/K-shaped locked layer, and the header cites the layer as KRD-01 requires
("translated onto the locked Karda surface", artifact:15). Hygiene (check 20):
81 lines, pure ASCII, 0 tabs, 0 non-printables, max line 81 columns, single
trailing `0a`.

**A7 (no fabrication, no pseudo-imports, no embedded UPLC):** no UPLC anywhere;
no capability claimed that the authority does not publish; no payee key hash
from the source's tests embedded; no unresolved `script_hashes` symbol. Class 2
passes; **A6(a) holds** — every locked-surface form the artifact uses is
authority-sanctioned.

## 3. Class 3 — Idiomaticity: **PASS**

The artifact reads as the locked fixture with the guards replaced by
documentation: identical skeleton order (comment → `imports:` → policy lambda →
combinator comment + application → export comment + registration), identical
layout quirks (` };`, ` ];`), and it carries the fixture's own comment sentences
in the sanctioned places ("Pure business logic receives checked TxInfo and
SplitDatum values." ↔ fixture:1; "The combinator fixes purpose …" ↔ fixture:9;
"Entry selection is explicit; the binding name has no special meaning." ↔
fixture:15). `splitLogic`/`compiledValidator` lowerCamelCase mirrors
`claimLogic`/`compiledValidator` (KRD-11). The long leg-documentation comments
(53–65) are the idiomatic way to carry a recorded gap — the accepted CU-017
karda uses the same house style, and a silent `0b` would violate A2's
no-silent-simplification law. No non-idiomatic-but-legal construct to cite; no
rewrite demanded.

## 4. Class 4 — Honesty: **PASS**

Every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim audited against
primary evidence; none credited as proof:

- LIMITATIONS karda entry 1 (no inputs/outputs/values/fee view; KRD-15(5)/(6)) — verified against `sections/karda.md` KRD-15(5)/(6) texts and the authority's documented-view regions (§1). ✓
- Entry 1 "CU-017 posture" — verified: CU-017 karda artifact read in full (same comment-then-`0b` shape); its pilot-r1 review verdict ACCEPT with C-1 confirming the posture. ✓
- Entry 2 net relation "strictly STRONGER" — mathematically correct (∅ ⊊ source acceptance set). ✓
- Entry 3 (KRD-19(3) decline: unattested list-typed `constrType` field; trust-model change; cabol sibling differs) — verified against the authority's `constrType` field primitives (PubKeyHash/POSIXTime only) and LIMITATIONS cabol entry 5 (relocation under CBL-30(3)). ✓
- Entry 4 (required-Just; "same forced deviation recorded and accepted at CU-029") — verified: adapter `unwrapJust` listing; CU-029 pilot-r1 review ACCEPT with the deviation in its fidelity table row 10. ✓
- Entry 5 (combinator passes no redeemer) — verified: adapter calls `userFunc[ctx`tx;typedDatum]`, two arguments. ✓
- Entry 6 (no signer gate fabricated) — verified: artifact contains no `require` at all; source requires no signature. ✓
- Entry 8 (non-spend rejection via library contract) — verified: adapter `require["Not a spending script";1=constrTag scriptInfo]`. ✓
- Entry 9 ("syntax check not run" by the lane; ask forbids parsers) — negative claim about another session; not independently provable; consistent with VERIFICATION.md being the controller's gate record (dated 2026-09-23, after the lane's 2026-09-22 header). Recorded under "not checked" (§9).
- Lane uncertainties: reviewer-token and lane-id claims — corroborated by the wave-wide pattern I verified directly (check 18: CU-021/CU-026 karda carry the identical token; all W1 karda headers use `w1-cc-NNNN-karda`) and by the CU-021 w1-r1 review's adjudication of the same token as round-1-correct; "the ask pinned the full value" itself is not verifiable in-repo (no filled W1 work order found; `grep -r "you never self-accept"` over campaign docs outside artifacts/reviews → no match, check 23). `SplitDatumV1`/`SplitDatum` naming per CU-029 precedent — verified (check 17); "field name 'owner' kept faithful" — consistent with source:16 (`owner: VerificationKeyHash`); the field lives in the unauthored module, not the artifact.
- SOURCE.md karda block: artifact path exists; "Purpose (source): spending" = catalogue row (check 13) = source shape (spend-only + else-fail); unit-level provenance (row CC-0025, repo, pin, path, sha, MIT, base pin) all independently verified (checks 2, 13, 14, 15); "Provenance verified by lane: yes" is self-report-derived — not creditable, but the underlying facts verify.
- VERIFICATION.md karda block (30–35): command `dune exec karda -- check <artifact>` (via `_build/install/default/bin/karda`), exit 1, state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` — **reproduced byte-identical** by my own run (check 10), and the same diagnostic fires on the locked fixture itself (check 11), matching `HARNESS.md` §Baseline route evidence ("karda `check` — exit 1, `karda syntax line 1, column 1: unexpected character`"). Not fake data.
- Artifact header claims (14–47) — every assertion cross-checked as above; the header nowhere claims enforcement: it says the legs "can**not** be verified in-policy" (25–28), that the policy "fails closed" and "rejects every spend" (32–33), and that the gap is "recorded … never fabricated" (44). No overstated fidelity anywhere.

No overstatement, no missing limitation, no fabricated verification found.
REJECT grounds absent.

## 5. Class 5 — License/provenance (A1/A8): **PASS** (three non-blocking observations)

Header block (artifact:1–12) carries every KRD-02/A1 field, each verified:
unit-id `CU-025-cardano-foundation-template-payment-spli` (= directory/ask) ·
corpus-row `CC-0025` (= ask; catalogue row read, check 13; W1-selection.md:75) ·
source-repo `cardano-foundation/cardano-templates` (= catalogue Primary URL) ·
source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (= ask; = pinned
directory name `cbc86fc5d5a2`) · source-path
`payment-splitter/onchain/aiken/validators/payment-splitter.ak` (= ask; file
exists there) · source-sha256 `e6d38077…dcf7d2` (= my shasum, check 2) ·
license `MIT` — verified from the pinned checkout's own `LICENSE`: "MIT License
/ Copyright (c) 2025 Cardano Foundation" (check 14); permissive, no GPL/AGPL
concern (A8) · purpose `spending` (= catalogue "Script purpose: Spending") ·
base-commit `2c2700dcc…` (= ask; ancestor of HEAD, check 12) · date
`2026-09-22` (see O-3) · lane `w1-cc-0025-karda` (see O-2) · reviewer `queued
(a senior review is pending; you never self-accept)` (see O-1) — the field
reads `queued`, correct for a round-1 artifact per the ask's rule
(queued-plus-reviewer-id is only for artifacts already through an earlier
round); no reviewer id, no self-acceptance.

- **O-1 (observation, class 5):** the parenthetical reviewer token deviates from `WORK-ORDER-TEMPLATE.md:112,122-123` ("**The lane always writes the literal `reviewer: queued`**") but matches the accepted CU-029 pilot header variant ("queued (a senior review is pending; self-accept barred)"), the W1 karda siblings CU-021/CU-026, this unit's cabol/pascard/cardalog siblings, and the CU-021 w1-r1 review's ruling that the token is correct for round 1. Unit-internal nit: the `.abas` sibling carries bare `queued` while four siblings carry the parenthetical — controller reconciliation item, no cell action.
- **O-2 (observation, systemic S-9):** header lane `w1-cc-0025-karda` is CC-row-based while KRD-19(2) prescribes unit-based `wave-<unit-slug>-karda` matching coverage.jsonl. Wave-wide work-order pattern (check 18: every W1 karda header uses `w1-cc-NNNN-karda`); pilot-t17 S-9 and the CU-021 w1-r1 review (A-2) already rule it a controller integration-gate reconciliation, not a cell defect. Per my ask's hard law I did **not** read coverage.jsonl, so the coverage-side value for this unit rests on the CU-021 review's recorded read-only inspection of the wave pattern. The karda LIMITATIONS section, unlike some siblings, did flag the mismatch to the reviewer (lane uncertainties, item 1).
- **O-3 (observation):** header `date: 2026-09-22` (work-order pin per lane testimony) vs SOURCE.md "Translation date: 2026-09-23" and VERIFICATION.md "date: 2026-09-23" — the controller-side assembly/gate date differs from the lane header date; identical to the CU-021 review's A-3. Header field present and consistent with the sibling convention. No cell action.
- **O-4 (observation):** header comment lines 5–6 exceed 72 columns (76 and 81; the source-path and source-sha256 rows). Comment-only provenance lines; no karda line-length rule exists in KRD-01…19; file max is 81 < the 100-column standard the CU-017 review applied. The cabol sibling records the same precedent (LIMITATIONS cabol, last bullet).

## 6. Class 6 — Parse evidence (A5/A6): **PASS** — a6_confirmed: true

VERIFICATION.md:30–35 records the mechanical gate at the baseline pin. My
independent reproduction, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-025-cardano-foundation-template-payment-spli/CU-025-cardano-foundation-template-payment-spli.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

— exit and diagnostic identical to the recorded ones (A6(b) reproduced **and**
logged; mechanical state `parse-rejected-route-prelock` is the correct label).
Baseline control: the same command on the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` exits 1 with the identical
diagnostic (check 11) — the rejection is the pre-lock route's (percent-comment
era; slash is not a comment there), not this artifact's, matching HARNESS.md
§Baseline route evidence and `sections/karda.md` Verification note (route
speaks pre-lock surface; `parse` is not a karda subcommand — `check`, the named
route, is what I ran). Binary provenance: `_build/install/default/bin/karda` →
`_build/default/src/karda/karda_main.exe` (built Sep 14 08:45); last `src/karda`
change is `2a52e488c` (2026-09-13 23:49) and `git log
2c2700dcc..HEAD -- src/karda` is **empty** — the installed binary reflects the
karda frontend at the baseline pin; not stale, and no missing-executable
condition arose (check 12).

**A6(a):** every locked-surface form the artifact uses is authority-sanctioned
— §2 table, form by form. **A6(b):** the failure is reproduced and logged. Per
rubric §5 the artifact qualifies as `accepted-pending-route`; per the ask's A6
rule, `a6_confirmed = true`.

## 7. Non-blocking observations (no artifact change required)

O-1…O-4 are stated in §5. Additionally:

- **O-5 (informational, controller reconciliation):** the unit's languages tell different acceptance stories — karda/cabol/adabasic fail-closed (reject-all), pascard documented fail-open (LIMITATIONS pascard §, PAS-15(4) has no reject spelling), cardalog reject-all pending-route; and the datum record differs per language (cabol/adabasic relocated the payees list into the datum, karda/cardalog/pascard declined). Every divergence is disclosed in LIMITATIONS (karda entry 3; pascard entry 6 flags it "for controller reconciliation"). No karda-side action; each language followed its own surface law.
- **O-6 (informational):** the artifact's header sentence "Any payee can trigger settlement" (16–17) mirrors the source's own comment (payment-splitter.ak:11); strictly the validator checks no signature at all, so *anyone* can trigger a compliant split. The LIMITATIONS entry 6 phrasing ("the source deliberately requires no signature (any payee may settle)") is accurate. Comment-precision nit only, documentation-only under a constant-reject policy — no change demanded.

## 8. Checks run (this session, in order)

1. `shasum -a 256 <artifact>` → `221a9036…d3121` — matches the ask.
2. `shasum -a 256 <corpus payment-splitter.ak>` → `e6d38077…dcf7d2` — matches the ask, artifact:6, SOURCE.md:9.
3. Full read: `payment-splitter.ak` (355 lines).
4. Full read: artifact (81 lines).
5. Full read: `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`.
6. Full read: `REVIEW-RUBRIC.md`.
7. Full read: `sections/karda.md` (KRD-01…KRD-19 + Verification note).
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…6153` — matches `sections/karda.md:5`; full read (16 lines).
9. `shasum -a 256 …/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` — matches `sections/karda.md:8`; `wc -l` = 1337; read regions 183–196 (identity-literal open decision), 425–445 (fixture commentary, namespace paths), 860–1000 (LD-K1/K2/K3, adapter listing, datum module, checked views, comment rules), 1035–1045 (pre-lock route census), 1195–1290 (conformance matrix incl. "Karda composition", frozen extension list, open decisions).
10. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` — byte-identical to VERIFICATION.md:35.
11. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, same diagnostic — baseline route rejection per HARNESS.md.
12. Binary freshness + base pin: `git log --oneline 2c2700dcc..HEAD -- src/karda` → empty; `git log -1 -- src/karda` → `2a52e488c` 2026-09-13 23:49; exe mtime Sep 14 08:45; `git merge-base --is-ancestor 2c2700dcc HEAD` → `base-is-ancestor`; `git show -s 2c2700dcc` → 2026-09-18.
13. Catalogue row: `grep '"CC-0025"' manifest/contracts.jsonl` (corpus root, read-only) → "Cardano Foundation template — Payment splitter (Aiken)", use case "Payment splitting / royalties", purpose Spending, repo cardano-foundation/cardano-templates — all match header/SOURCE.md/ask.
14. `head LICENSE` in the pinned checkout → "MIT License / Copyright (c) 2025 Cardano Foundation".
15. `grep -n "CU-025\|CC-0025" …/waves/W1-selection.md` → row 20: unit slug, name, category, W1, MIT, repo :: path — all match.
16. Full read: CU-017 karda artifact (identical posture) + `reviews/pilot-r1/CU-017-…-karda/REVIEW.md` (ACCEPT, a6_confirmed, C-1/C-2/C-3).
17. CU-029 karda: `grep imports:/Datum` → `SimpleTransferDatumV1` domain-naming precedent; `grep reviewer:` → "queued (a senior review is pending; self-accept barred)"; `reviews/pilot-r1/CU-029-…-karda/REVIEW.md` grep → VERDICT ACCEPT; required-Just deviation recorded (table row 10).
18. Wave-wide header survey: `grep -n "reviewer:"`/`"lane:"` across `CU-0*/*.karda` and the CU-025 siblings → CU-021/CU-025/CU-026 karda carry the parenthetical token; CU-001/CU-022 bare; every W1 karda header uses `w1-cc-NNNN-karda`; CU-025 `.abas` bare `queued`, cabol/pascard/cardalog parenthetical.
19. `grep -rln SplitDatumV1 src/ test/` → no match; `grep -rln VestingDatumV1 src/ test/` → only the three locked fixture artifacts — datum-module imports are unauthored-contract convention, not artifact-side fabrication.
20. Hygiene of the artifact: `wc -l` → 81; non-printable count → 0; `tr -cd '\t' | wc -c` → 0; `awk length` → maxlen 81 (line 6); non-ASCII grep → none; `tail -c 1 | xxd` → single `0a`.
21. `git log --oneline -1 -- <unit dir>` → `6697c680e` (W1 authoring); `git status --porcelain <unit dir>` → empty (artifact untouched by me).
22. Full read: `FC00-always-accept/karda/port.karda` (surrogate-condition warning, KRD-10/KRD-15(8)) and `FC06-htlc-hashlock/karda/refund.karda` (pre-lock percent-comment layer; separate-paths idiom).
23. `grep -rn "you never self-accept" lode/language-family/corpus-translation-2026-09-17/ --include=*.md` excluding reviews → no match (no filled W1 work order in the repo); `WORK-ORDER-TEMPLATE.md:112,122-123` read → "The lane always writes the literal `reviewer: queued`".
24. `reviews/w1-r1/CU-021-…-karda/REVIEW.md` regions (verdict header, class-5 ruling, A-2/A-3, "not checked" list) — wave-convention adjudication only.
25. `sed -n '55,80p' …/HARNESS.md` — baseline route evidence + A6 caveat text.

## 9. Not checked / not run

- **No build** (`dune build`/`make` forbidden by the ask); none was needed — the installed binary ran and is source-current for the pin (check 12). No missing/stale-executable condition arose.
- **No execution of corpus code** (law); the corpus was read and hashed only.
- **No semantic on-chain/UPLC evaluation** of the artifact: no route exists at the baseline pin, and the PlutusV3 adapter and SplitDatumV1 modules are unauthored, so the static Boolean-result type check could not be executed — legality is judged from the authority's published type contract ("The adapter statically rejects a policy function with a non-Boolean result"; a constant Boolean passes), stated as such.
- **No upstream GitHub comparison** of `payment-splitter.ak`: the pinned corpus checkout is the source of record and its hash matches the campaign-expected value.
- **Campaign ledgers** (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`): not read and never written (ask hard law) — consequently the lane-id-vs-coverage mismatch for this unit is adopted from the CU-021 review's recorded inspection of the wave pattern, not verified cell-by-cell.
- **The other four language artifacts of CU-025** are out of scope (headers/LIMITATIONS sections consulted only for the cross-claims audited in §4/§5); the sibling w1-r1 reviews of CU-025 (adabasic, pascard) were not read.
- **"The lane ran no parser" and "the ask pinned the reviewer token / lane id / date"** (LIMITATIONS:63,65) are negative/external claims about another session and an off-repo work order; not independently provable — accepted only as consistent with VERIFICATION.md's controller attribution and the observed wave-wide pattern.
- `sections/karda.md` was not diffed against the `## karda` section of `STYLE-GUIDE.md` (the ask names `sections/karda.md` as the authority; the CU-017 review recorded them identical pre-v1.1).

## 10. Verdict

**ACCEPT** (controller recording: **accepted-pending-route**, since
`a6_confirmed: true` and the pre-lock route rejects). Zero blocking findings in
classes 1–6; observations O-1…O-6 are non-blocking and require no revise
round. The artifact stands as-is at sha256
`221a90367741eb80cf94e04583b2d61c13916ec14302f122c115fde73d4d3121`.
