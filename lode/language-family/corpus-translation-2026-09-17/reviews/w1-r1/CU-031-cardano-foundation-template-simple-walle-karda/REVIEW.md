# Senior review (W1 round 1) — CU-031-cardano-foundation-template-simple-walle × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; five non-blocking observations (§7), none requiring an artifact
change. The pre-lock route rejects the artifact at the base commit
(`_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax
line 1, column 1-line 1, column 1: unexpected character` — reproduced by me
byte-identical to `VERIFICATION.md:35` and identical to the locked fixture's
own baseline rejection, which I also reproduced with the same binary), so the
controller-side recording is **accepted-pending-route** per rubric §5, plan A6,
and the ask's verdict law. Every syntactic form in the artifact is a verbatim
instance of a locked-fixture form (checked line-by-line against
`test/family/locked_fc01/family_vesting_claim.karda` and the Phase 8 authority
LD-K3 regions); the whole ExecuteTx intent machinery, the redeemer dispatch,
the exact-payment leg, and the burn leg are recorded gaps with correct source
line citations that I re-derived against my own full read of the pinned
source; the owner parameter relocation to the datum and the
`wallet_script_hash` drop are disclosed per KRD-19(3)/KRD-15/KRD-12 with no
fabricated literal anywhere in the file. The artifact stands as-is at sha256
`f17a34b0b0e93b9ef6326c20fa167deecb5d412061c25f19e60836b99de54857`.

- **Review id:** w1-r1-CU-031-cardano-foundation-template-simple-walle-karda
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.karda`
  — 104 lines (`wc -l`); sha256 `f17a34b0…4857` = the value the ask names =
  the `artifact_sha256` in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
  (my `shasum -a 256`, check 1; no post-gate drift). Landed in commit
  `6697c680e` (W1 authoring; `git log --oneline -1 -- <artifact>`, check 22);
  `git status --porcelain` on the unit directory is empty (check 22).
- **Corpus source of record (read IN FULL, 82 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak`
  — my `shasum -a 256` = `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019`
  = the ask's expected value = artifact header line 6 = `SOURCE.md:9` =
  `catalogue-map.jsonl` CC-0031 `source_sha256` (checks 1, 2, 18). Corpus read
  and hashed only; **no corpus code executed** (plan I-5).
- **Companions audited, none credited as proof:** `SOURCE.md` (46 lines),
  `LIMITATIONS.md` (84 lines; karda section = lines 53–66), `VERIFICATION.md`
  (43 lines; karda section = lines 30–35) — all read in full this session;
  every testable claim re-derived from primary evidence (§4, §5).
- **Style authorities read:** `REVIEW-RUBRIC.md` (full), `sections/karda.md`
  (KRD-01…KRD-19 + Verification note, full 338 lines), locked exemplar
  `test/family/locked_fc01/family_vesting_claim.karda` (full 16 lines; sha256
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the pin
  at `sections/karda.md:5`, check 8), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` =
  the `454ed2ab…f9bf4` pin at `sections/karda.md:8`, check 8; cited regions
  183–196, 425–451, 860–1004, 1035–1048, 1195–1291 read this session),
  `HARNESS.md` (full), `STYLE-GUIDE.md` karda-relevant regions, plan
  `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` §8 checklist A1–A11
  (lines 268–300) and interlock I-5/I-6 (lines 110–117), `waves/W1-selection.md`
  CU-031 row (line 79).
- **Precedent dossiers consulted solely for wave-wide convention adjudication
  (never as proof of this artifact's content):**
  `reviews/w1-r1/CU-025-…-karda/REVIEW.md` (ACCEPT; module-import confirmation
  C-2, lane-token observation pattern), `reviews/w1-r1/CU-001-…-karda/REVIEW.md`
  (ACCEPT; lane-token census O-observation, region reads only),
  `reviews/pilot-r1/CU-148-…-karda/REVIEW.md` (verdict line only: ACCEPT —
  datum module "named, not present as a repo file" precedent),
  `reviews/pilot-t17/REVIEW.md:424-427` (S-9: lane-id scheme mismatch is a
  known wave-wide item already queued for integration-gate reconciliation).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh
  context, reasoning xhigh. Date 2026-09-22. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (given by the ask; = artifact
  header line 9; `git cat-file -t` → `commit`, commit date 2026-09-18 20:58:26
  +0900, check 23). W1 review round 1 (campaign plan T-14/T-21). Reviewer is
  not the author lane (plan I-6, L-5).
- **Bias control honoured:** the translator's self-report is not in the repo; I
  did not request or reconstruct it. `SOURCE.md`/`LIMITATIONS.md` are
  controller-assembled from that self-report, so I treated every claim in them
  as an assertion to test, never as proof — §4/§5 list each testable claim and
  the primary evidence I checked it against.
- **Writes:** only this dossier directory
  (`…/reviews/w1-r1/CU-031-cardano-foundation-template-simple-walle-karda/`):
  `REVIEW.md` and `SHA256SUMS`. No campaign ledger created, modified, or
  staged; no write to `src/`, `test/`, `Makefile`, `examples/`,
  `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface
  migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`.
  The artifact and everything under `examples/corpus-idiomatic/` is unmodified.
  **No `dune build`, no `make`, no branch switch** (HEAD
  `6697c680e` on `integration/corpus-idiomatic-translation-20260917`, check 23).
  Ledger disclosure: unlike the CU-025 sibling reviewer I did READ (never
  write) `coverage.jsonl` CU-031 rows and the `catalogue-map.jsonl` CC-0031
  row, because KRD-19(2) makes "matching coverage.jsonl" the lane-id test and
  A8/license audit needs the catalogue row; see observation O-5.

---

## 1. Class 1 — Fidelity (blocking): **PASS**

The source (`funds.ak`) is a single **spending** validator (`spend` handler,
lines 21–77; `else(_) { fail }` lines 79–81) with a two-arm redeemer
(`pub type Action { ExecuteTx Withdraw }`, lines 15–18) and two parameters
(`owner: VerificationKeyHash, wallet_script_hash: ScriptHash`, line 20). The
artifact renders the one leg both arms share — the owner signature — and
records everything else. Element-by-element trace (all source line citations
re-derived against my own full read):

| Source element (funds.ak) | Source lines | Artifact / LIMITATIONS record | Verified |
|---|---|---|---|
| spending purpose; `else(_) fail` for other purposes | 21, 79–81 | header `purpose: spending` (:8); header :26–28 + combinator comment :96–97 ("the locked spendingValidator owns the raw ABI … and the spending purpose") — realized by the adapter's `require["Not a spending script";1=constrTag scriptInfo]` (authority :919) | ✓ |
| `owner: VerificationKeyHash` parameter | 20 | deviation 4 (artifact :58–68); LIM karda :61 — relocated to datum field ``owner`` per KRD-19(3), instance/trust-model change disclosed | ✓ |
| `wallet_script_hash: ScriptHash` parameter | 20 | deviation 5 (artifact :69–75); LIM :62 — dropped with reason: all consumers are in the untranslated machinery; no ScriptHash constrType field type attested (authority :948–953 attests PubKeyHash/POSIXTime only); no frozen identity-literal spelling (authority :189–193, :1280–1282); no placeholder embedded | ✓ |
| ignored spend datum `_datum_opt: Option<Data>` | 22 | deviation 4 (artifact :59–60, :66–68): datum now required — "an instance/trust-model change" | ✓ |
| redeemer dispatch `when redeemer is` | 23, 29 | deviation 1 (artifact :36–42); LIM :55 — KRD-15(4); locked policy ABI passes no redeemer (authority :922 `result:userFunc[ctx`tx;typedDatum]`) | ✓ |
| ExecuteTx: exactly-one intent input `inputs_with(wallet_script_hash, "INTENT_MARKER")` | 35–36 | deviation 2 (artifact :44–46); LIM :56 — input traversal pre-lock only (KRD-15(5)) | ✓ |
| ExecuteTx: inline-datum read of the intent input | 37 | deviation 2 (artifact :46–47); LIM :57 — foreign-output datum access unsanctioned (KRD-06) | ✓ |
| ExecuteTx: `PaymentIntent { recipient, lovelace_amt, .. }` decode | 38 | deviation 2 (artifact :47–48); LIM :57 | ✓ |
| ExecuteTx: marker-policy re-bind (flatten + list.find + `expect Some((wallet_script_hash, "INTENT_MARKER", _))`) | 41–48 | deviation 2 (artifact :48–50); LIM :58 — value flatten/find pre-lock only (KRD-15(5)) | ✓ |
| ExecuteTx: exact payment `amt_to_recipient == lovelace_amt` (foldl + lovelace_of; equality not `>=`, source comment :65–66) | 49–60, 67 | deviation 3 (artifact :52–55); LIM :59 — output/value sums pre-lock only (KRD-15(5)); "no weaker surrogate stated" | ✓ |
| ExecuteTx: burn `token_minted(mint, wallet_script_hash, "INTENT_MARKER", -1)` | 62–63, 67 | deviation 3 (artifact :55–57); LIM :60 — mint/policy inspection pre-lock only (KRD-15(6)); "no surrogate stated" | ✓ |
| ExecuteTx: `key_signed(tx.extra_signatories, owner)` conjunct | 67–70 | rendered: artifact :92 `require["unauthorized";(datum`owner) in tx`signatories];` — the fixture's membership idiom (fixture :4; authority :966–972) | ✓ |
| Withdraw: `key_signed(tx.extra_signatories, owner)` (whole arm) | 75 | same rendered require (artifact :92); header :22–23, :78–79 | ✓ |
| no time leg in source | — | header :23–24 ("no validity view is referenced here") — confirmed: no validity/time use anywhere in my full read | ✓ |

**No silent simplification.** The collapse of both arms to the owner-signature
leg is forced, not chosen convenience: the locked ABI gives the policy no
redeemer (authority :922), so no per-arm guard is even addressable, and every
non-signature leg of ExecuteTx needs a traversal/mint view that the locked
surface does not sanction (KRD-15(5)/(6); frozen extension list authority
:1266–1273). Posture is KRD-17 rung (a) (expressible-subset faithful), and
the artifact itself argues the net relation (header :77–86).

**Net acceptance relation — re-derived independently and found correct.**
Source accept set (existential over the attacker-chosen redeemer) = exactly
the owner-signed spends of the funds UTxO, because Withdraw (:75) accepts any
owner-signed spend and ExecuteTx (:67) implies the owner signature. Artifact
accept set = owner-signed spends carrying a well-formed `FundsDatum`. So
artifact = source ∩ datum-bearing — equal modulo the disclosed datum-presence
change (deviation 4), and the per-redeemer loss on ExecuteTx is vacuous
against the source's own Withdraw escape hatch. The LIMITATIONS sentence
("neither weaker nor stronger … modulo the datum-presence change", LIM :63)
is accurate as qualified; the qualifying deviations are stated in the same
section (LIM :55, :61) and the artifact header (:77–86). Purpose preserved
(A9): spending stays spending.

## 2. Class 2 — Surface legality (blocking): **PASS**

Every form in the artifact is a verbatim fixture instance (fixture line →
artifact line), cross-checked against the Phase 8 authority:

| Artifact form | Fixture/authority sanction |
|---|---|
| `/` slash-comment lines, one `/` per line, all 86 header/comment lines (:1–86, :90, :96–97, :103) | fixture :1, :9, :15; authority :982–987 (q slash rules); KRD-02 |
| ``imports:`PlutusV3`FundsDatumV1;`` (:88) | fixture :2 identical shape; authority :960–965 (frozen `imports:` extension); KRD-03(1), KRD-14 |
| ``fundsLogic:{[tx;datum] … 1b };`` (:91–94) | fixture :3–7; authority :897–899 (checker derives `[TxInfo; T] -> Bool`); KRD-03(2), KRD-04 |
| ``require["unauthorized";(datum`owner) in tx`signatories];`` (:92) | fixture :4 character-for-character modulo the field key; authority :938–941 (require), :966–968 (parenthesized bracketless lookup left of infix), :970–972 (membership traverses the complete signatory list); KRD-06, KRD-07, KRD-10 |
| ``1b`` terminal (:93) | fixture :6; authority :941 ("`1b` becomes the required V3 Unit success"); KRD-07, KRD-12 |
| ``compiledValidator:PlutusV3.spendingValidator[ FundsDatumV1.FundsDatum; fundsLogic ];`` (:98–101, same multi-line layout) | fixture :10–13; authority :916–928 (projection form), :899–900 (purpose at call site); KRD-03(3) |
| ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` (:104) | fixture :16 identical; authority :426–427, :442–444; KRD-03(4), KRD-05 |

- **No invented syntax:** the file contains nothing beyond the seven fixture
  forms above. No identity literals (only the `"unauthorized"` message string
  and `1b`) — KRD-12/KRD-15(1) respected; no percent comments (authority
  :1209 "Karda … does not treat percent as a comment"); no pre-lock layer
  mixing (no `plutus: v3`, no `on Tag:`, no boundary narrowing) — KRD-01; no
  dossier algebra or glyph syntax — KRD-13; no host-language code, no embedded
  UPLC, no expected-answer tables — A7.
- **Datum module import is the sanctioned convention, not an A7
  pseudo-import.** `FundsDatumV1` has no repo file (my grep: zero hits outside
  `examples/corpus-idiomatic/`), which is exactly the status of the fixture's
  own `VestingDatumV1` (my grep: hits only in the three locked fixture files;
  authority :894–896 makes the module definitions "part of its public
  implementation contract", :943–954 gives the module shape). The artifact
  states the module's shape in-comment (constrType tag 0, one ``owner`` field
  of PubKeyHash type, :62–66) and LIMITATIONS discloses the interlock ("the
  module is not written by this lane (interlock I-6) and must resolve from the
  installed module set like VestingDatumV1", LIM :66). Adjudicated precedents:
  CU-148 pilot-r1 ACCEPT ("PubKeyDatumV1 is named, not present as a repo file
  — same status as the fixture's VestingDatumV1"), CU-025 w1-r1 ACCEPT
  (confirmation C-2 "unauthored datum-module import"). The claimed analogy to
  CU-032's `SimpleWalletDatumV1` is true (CU-032 `.karda:67`). Integration
  owns providing or re-pinning the module — observation O-3.
- **Route behavior is not the legality test:** the artifact is judged A3 by
  sanction (table above), and its rejection by the pre-lock route is evidence,
  not a defect (§6).

## 3. Class 3 — Idiomaticity (quality): **PASS**

Reads as the locked fixture with the vesting policy swapped for this
contract's policy: same four-part skeleton in the same order with the
fixture's own explanatory comments adapted verbatim in voice (:90, :96–97,
:103 mirror fixture :1, :9, :15); lowerCamelCase `fundsLogic`/
`compiledValidator` (KRD-11); fixture-canonical `"unauthorized"` message
(KRD-07 — one require, so the distinct-messages rule is trivially satisfied);
single-key bracketless lookups and the parenthesized infix form exactly as
fixture :4 (KRD-06); no dead legs, no surrogate thresholds (KRD-10 DON'T
respected — the unconditional-sweep nature of the source's Withdraw arm is
stated in prose, not encoded as a fake condition); long-form mapping and
numbered-deviation header narrative matches the accepted W1 sibling karda
convention (CU-032 :47–, CU-061 :90, CU-148 :34, CU-204 :55–56, CU-208 :67).
No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Class 4 — Honesty (blocking): **PASS**

Every testable claim in SOURCE.md and the karda sections of LIMITATIONS.md,
re-derived from primary evidence (none credited as proof):

| # | Claim | Test | Result |
|---|---|---|---|
| H-1 | Source sha256 `1bd109…f019` (SOURCE.md:9, header :6) | my `shasum -a 256` on the pinned file | ✓ equal |
| H-2 | Repo/commit/path/license MIT (SOURCE.md:6–10) | `catalogue-map.jsonl` CC-0031 row (repo `cardano-foundation/cardano-templates`, commit `cbc86fc5…`, path `simple-wallet/onchain/aiken/validators/funds.ak`, `"license": "MIT"`); corpus `LICENSE` file read: "MIT License / Copyright (c) 2025 Cardano Foundation" | ✓ |
| H-3 | All karda LIMITATIONS source-line citations (:56–61 → funds.ak 35-36, 37-38, 41-48, 49-60+67, 62-63+67, 75, 20, 22) | line-by-line against my full read | ✓ all accurate |
| H-4 | "vodka helper internals are not vendored in the pinned corpus copy" (LIM :66, adabasic :21) | `find <corpus> -path "*vodka*" -name "*.ak"` → empty | ✓ |
| H-5 | "sidan-lab/vodka 0.1.23 pin" (LIM :66 context; adabasic :21) | `simple-wallet/onchain/aiken/aiken.lock:10-11` `name = "sidan-lab/vodka"`, `version = "0.1.23"` | ✓ |
| H-6 | PaymentIntent `{recipient, lovelace_amt}` shape behind the header's "pending PaymentIntent's lovelace amount to its recipient" (:20–21) | `intent.ak:11–15`: `recipient: Address, lovelace_amt: Int, data: ByteArray` | ✓ |
| H-7 | Header "ExecuteTx **consumes** the single intent-marker UTxO" (:18–19) — intent.ak's comment says "reference input" | funds.ak:35–36 filters `tx.inputs` (spent inputs) and :62–63 burns the marker — consumption is what the code does; the artifact followed the code | ✓ accurate |
| H-8 | "FundsDatumV1 … chosen by analogy to CU-032's SimpleWalletDatumV1; module not written by this lane" (LIM :66) | CU-032 `.karda:67` imports `` `PlutusV3`SimpleWalletDatumV1 ``; plan :114–116 I-6 "One worker owns exactly one output artifact at a time"; no module file in repo (grep) | ✓ |
| H-9 | "fixture module form attests PubKeyHash and POSIXTime" (artifact :72–73, LIM :62) | authority :948–953 | ✓ |
| H-10 | "no frozen identity-literal spelling (an open decision)" (artifact :61–62) | authority :191–193, :1280–1282 | ✓ |
| H-11 | "locked policy ABI passes no redeemer" (artifact :37–38) | authority :916–928 (userFunc gets `ctx`tx` + typedDatum only); conformance matrix :1211 "raw redeemer" opaque | ✓ |
| H-12 | "No syntax-route check run (lane law)" (LIM :64) | consistent with the campaign division of labor (VERIFICATION.md is controller-run: "W1 authoring gate"); untestable as a process claim, but the recorded gate output is real — I reproduced it byte-identical (§6), so nothing was faked | ✓ no counter-evidence |
| H-13 | Reviewer token never self-filled | header :12 `reviewer: queued (…)`; my census: all 34 `.karda` artifacts carry `queued` variants, none names a reviewer | ✓ |
| H-14 | SOURCE.md "Provenance verified by lane: yes" (karda, :39) | process claim about the lane, not independently testable; the header's provenance values are all correct (H-1/H-2), so nothing contradicts it | ~ untestable, values correct |

No overstated fidelity claim, no missing limitation, no fake verification data
found. The one place a weaker phrasing could have hidden a strengthening —
the required-datum change — is disclosed twice (artifact :66–68, LIM :61) and
fed correctly into the net-relation sentence.

## 5. Class 5 — License/provenance (blocking): **PASS**

A1 field-by-field against the header (plan :271–273):

| A1 field | Header line | Value | Cross-check |
|---|---|---|---|
| unit id | :1 | `CU-031-cardano-foundation-template-simple-walle` | = directory name, coverage.jsonl `unit_id` ✓ |
| corpus row | :2 | `CC-0031` | = catalogue-map.jsonl `contract_id`, ask ✓ |
| repo+commit+path | :3–5 | `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `simple-wallet/onchain/aiken/validators/funds.ak` | = catalogue row, = real corpus path (hashed file exists there) ✓ |
| source sha256 | :6 | `1bd109…f019` | = my hash (H-1) ✓ |
| license | :7 | `MIT` | = catalogue row; MIT LICENSE file read in corpus (A8: not GPL/AGPL, no user decision needed) ✓ |
| purpose | :8 | `spending` | = source `spend` handler (A9) ✓ |
| base commit | :9 | `2c2700dcc…` | = ask, = coverage `baseline_pin`; `git cat-file -t` → `commit` ✓ |
| date | :10 | `2026-09-22` | ask-pinned wave token — all 34 `.karda` headers carry `2026-09-22` (my grep census); SOURCE.md records actual translation date 2026-09-23 — observation O-2 |
| lane | :11 | `w1-cc-0031-karda` | coverage.jsonl records `w1-cu-031-karda` — wave-wide systematic scheme mismatch, observation O-1 |
| reviewer | :12 | `queued (a senior review is pending; you never self-accept)` | correct for round 1 per KRD-19(1) and the ask ("`queued` is correct" absent an earlier round) ✓ |

The two header/ledger mismatches (O-1, O-2) are wave-wide, work-order-mandated
tokens, not this artifact's deviation: all 24 W1 `.karda` headers carry
`w1-cc-NNNN-karda` and `2026-09-22` (my census: 24/24 and 34/34), while all
coverage rows carry `w1-cu-NNN-*`; pilot-t17 S-9 (:424–427) already adjudicated
the identical pilot pattern as real-but-controller-owned, "keep it at the
integration gate", and the w1-r1 CU-001/CU-025 karda reviews ruled the same
way for this wave. Not class-5 REVISE material for the artifact.

## 6. Class 6 — Parse evidence (blocking): **PASS** — A6 confirmed

- VERIFICATION.md karda section (:30–35) records: command `dune exec karda --
  check <artifact>` (via `_build/install/default/bin/karda`), exit 1, state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
  1-line 1, column 1: unexpected character`, under the baseline pin
  `2c2700dcc…` (:4) and the mechanical-state law (:5–7).
- **My reproduction (check 6), from `/Users/angerman/Projects/zw3rk/cabol`:**
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.karda`
  → stderr `karda syntax line 1, column 1-line 1, column 1: unexpected
  character`, `EXIT=1` — **byte-identical** to VERIFICATION.md:35 and to the
  ask's expected first diagnostic line. The rejection is the route's blanket
  first-character refusal of the locked surface (slash comment at 1:1),
  matching the fixture's own baseline rejection.
- **Baseline sanity of the binary (checks 6b, 24):** same command on
  `test/family/locked_fc01/family_vesting_claim.karda` → identical diagnostic,
  exit 1 — equal to the baseline recorded in HARNESS.md:73 and
  sections/karda.md:241–246 at the base commit. The binary
  `_build/default/src/karda/karda_main.exe` is dated Sep 14 08:45 and the last
  commit touching `src/karda` is `2a52e488c` (2026-09-13 23:49:28) — the
  executable post-dates every src/karda change at HEAD, so it is **not
  stale**; no build was run or needed (ask law respected).
- **A6 determination (rubric §5):** (a) every rejected locked-surface form the
  artifact uses is sanctioned — §2 table maps each to the fixture and the
  authority; (b) the parse failure is reproduced by me and logged in
  VERIFICATION.md. Both prongs hold → **a6_confirmed = true**; the controller
  may record `accepted-pending-route`, re-verifying at the wave integration
  gate (HARNESS.md:61–62).

## 7. Observations (non-blocking, controller-owned records)

- **O-1 (lane token).** Header :11 `lane: w1-cc-0031-karda` (CC-row scheme) vs
  coverage.jsonl `"lane": "w1-cu-031-karda"` (unit scheme, KRD-19(2)).
  Wave-wide: my census finds 24/24 W1 `.karda` headers `w1-cc-NNNN-karda`.
  Work-order-mandated token; adjudicated pattern: pilot-t17 S-9 →
  integration-gate reconciliation. No artifact change requested.
- **O-2 (date token).** Header :10 `date: 2026-09-22` is the ask-pinned wave
  token (34/34 `.karda` headers); SOURCE.md:12 records the actual translation
  date 2026-09-23 and coverage.jsonl rows carry `"date": "2026-09-23"`.
  Cosmetic record divergence; reconcile at integration if desired.
- **O-3 (module interlock).** `FundsDatumV1` must be provided (or the import
  re-pinned) at integration: constrType tag 0, single field ``owner`` of type
  `PlutusV3.PubKeyHash`, per the artifact header :62–66 — same controller-owned
  library-layer status as the accepted CU-148 `PubKeyDatumV1` and CU-025
  imports. Until then `datum`owner` checking is pending (authority :969–970
  "Unknown keys fail checking").
- **O-4 (karda LIMITATIONS silent on the lane token/date).** Sibling lanes
  (CU-026, CU-208) explicitly disclosed the ask-pinned token deviations; this
  lane's section does not mention them. Immaterial — the values are the wave's
  mandated tokens and the scheme mismatch is already an S-9 integration item —
  but noted for the controller's census.
- **O-5 (ledger reads by this reviewer).** I read (never wrote) the CU-031
  rows of `coverage.jsonl` and the CC-0031 row of `catalogue-map.jsonl` for
  the KRD-19(2) lane-match test and the A8 license test. The ask bars
  "touching" ledgers; I read that as a modification ban, and disclose the
  reads here because the CU-025 sibling reviewer adopted a stricter
  no-read interpretation.

## 8. Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on artifact + pinned corpus source → `f17a34b0…4857` / `1bd109…f019`; both equal every recorded value (ask, header, SOURCE.md, coverage.jsonl, catalogue-map.jsonl).
2. Full read: artifact (104 lines), funds.ak (82 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture, HARNESS.md, plan §8 A1–A11 + I-5/I-6 + §6 layout (:211–213), W1-selection.md CU-031 row.
3. Full read of Phase 8 authority regions 183–196, 425–451, 860–1004, 1035–1048, 1195–1291; every style-guide citation the artifact relies on located and quoted verbatim.
4. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html and family_vesting_claim.karda → equal the `sections/karda.md:5,8` pins.
5. Grep census: `VestingDatumV1` repo-wide (only the three locked fixture files; no module source), `FundsDatumV1` repo-wide (only this unit's artifact/LIMITATIONS + CU-032's `SimpleWalletDatumV1` analogy confirmed at CU-032 `.karda:67`).
6. **Mechanical gate (the ask's named check):** `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (byte-identical to VERIFICATION.md:35). 6b. Same binary on the locked fixture → identical diagnostic, exit 1 (= HARNESS.md baseline).
7. Binary staleness probe: `ls -la` on `_build/install/default/bin/karda` (symlink Sep 13 23:43) and `_build/default/src/karda/karda_main.exe` (Sep 14 08:45); `git log --since=2026-09-13 -- src/karda` → newest `2a52e488c` 2026-09-13 23:49 → binary post-dates all src/karda changes; no build run.
8. Corpus-side verification (read-only, nothing executed): `intent.ak:1–29` (PaymentIntent shape, "reference input" comment); `aiken.lock` vodka 0.1.23 pin; `find` for vodka `.ak` sources in the corpus (empty); repo `LICENSE` (MIT).
9. Ledger cross-checks (read-only): coverage.jsonl CU-031 rows (artifact_sha256 = my hash; lane `w1-cu-031-karda`; state `mechanical-gate-passed`; parse_exit 1; diagnostic = my reproduction); catalogue-map.jsonl CC-0031 (MIT, repo/commit/path/sha256, wave W1).
10. Header-token censuses across all 34 `.karda` artifacts: `/ lane:` → 24 `w1-cc-*` (W1) + 10 pilot tokens; `/ date:` → 34/34 `2026-09-22`; `/ reviewer:` → 34/34 `queued` variants, none self-filled.
11. `git cat-file -t 2c2700dcc…` → `commit` (date 2026-09-18 20:58:26 +0900); `git log -1 -- <artifact>` → `6697c680e`; `git status --porcelain <unit dir>` → empty; `git rev-parse --short HEAD` → `6697c680e`; `git branch --show-current` → `integration/corpus-idiomatic-translation-20260917` (no branch switch).
12. Precedent reads (convention adjudication only): pilot-t17 REVIEW.md :424–432 (S-9); w1-r1 CU-001-karda REVIEW.md (header + lane-token region); w1-r1 CU-025-karda REVIEW.md (header + fidelity-table head); pilot-r1 CU-148-karda REVIEW.md (verdict line).

## 9. What I did NOT check

- **No build, no make, no dune** (ask law): the gate ran through the existing
  `_build/install/default/bin/karda` binary only; its staleness was probed via
  git history (§8 check 7), not by rebuilding.
- **No compilation, no UPLC, no execution** of the artifact — the pre-lock
  route cannot compile locked-surface forms; semantic behavior of the
  combinator/adapter is taken from the authority's published contract
  (:905–941), not from a run.
- **No corpus code executed** (plan I-5); corpus files were read and hashed only.
- **vodka helper internals** (`key_signed`, `inputs_with`, `token_minted`) were
  not read from library source — they are not vendored in the pinned corpus
  (my find, §8 check 8); semantics were taken from their use in the pinned
  validators, same grounding the lane disclosed (LIM :66). Every affected leg
  is an untranslated recorded gap, so no verdict-relevant reading depends on
  the helper internals.
- **`FundsDatumV1` resolution** cannot be checked — no module and no
  locked-surface checker exist at base; pending integration (O-3).
- **The filled W1 work order for this lane is not persisted in the repo**; the
  claim that it pinned `lane: w1-cc-0031-karda` and `date: 2026-09-22` is
  inferred from the 24/24 and 34/34 census uniformity plus sibling lanes'
  notes (CU-026, CU-208), not from work-order bytes.
- **Sibling-language artifacts** of this unit (`.abas`, `.cabol`, `.clog`,
  `.pascard`) were not reviewed — they are other reviewers' cells; I read only
  grep-level excerpts where LIMITATIONS cross-referenced them.
- **SOURCE.md's "Provenance verified by lane: yes"** is a process claim about
  the authoring lane that cannot be independently tested (H-14).
