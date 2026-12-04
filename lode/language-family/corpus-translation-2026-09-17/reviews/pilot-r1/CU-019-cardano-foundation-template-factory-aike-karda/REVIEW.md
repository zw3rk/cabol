# Senior review (pilot round 1) — CU-019-cardano-foundation-template-factory-aike × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes; six non-blocking observations/confirmations (§7) recorded for the
controller, none requiring an artifact change. The pre-lock route rejects the
artifact at the base commit (`karda check` exit 1, diagnostic reproduced
byte-identical to `VERIFICATION.md:35` and to the locked fixture's own baseline
rejection, which I also reproduced), so the controller-side recording is
**accepted-pending-route** per rubric §5 and the ask's verdict law. The artifact
is a fail-closed (constant `0b`) translation of the Cardano Foundation factory
spending validator whose entire CreateProduct guard set is unexpressible on the
locked Karda surface; every guard is documented in the artifact's comments and in
`LIMITATIONS.md` with source-line citations, and I verified every one of those
citations against my own full read of the source. The expressible subset is
genuinely empty, the degenerate constant policy is authority-sanctioned (LD-K3:
"Thus `0b` rejects"; the static check rejects only *non-Boolean* results), and
the lane's requested confirmations are all granted (§7 C-1…C-3). The artifact
stands as-is at sha256
`74f5bdd03b736b4c44ead8dfbb31b6f101281dcb562286f06e62f04a8aeec4c7`.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.karda` — 75 lines / 3853 bytes (`wc -lc`), sha256 `74f5bdd03b736b4c44ead8dfbb31b6f101281dcb562286f06e62f04a8aeec4c7` = the hash the ask names (my `shasum -a 256`, check 2). Landed in commit `be17e1b92` (pilot authoring); `git status --porcelain` on the unit directory is empty (check 3).
- **Corpus source of record (read in full, 68 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak` — sha256 `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` = the expected value in the ask, in the artifact header (line 6), and in `SOURCE.md:9` (checks 2, 12). Read and hashed only; **no corpus code executed**. Corroborating reads: `factory/onchain/aiken/lib/types.ak` (FactoryDatum shape) and `validators/factory_marker.ak` (marker-mint provenance for artifact comment lines 16-17).
- **Companions audited, none credited as proof:** `SOURCE.md` (44 lines), `LIMITATIONS.md` (84 lines; karda section = lines 57-70), `VERIFICATION.md` (43 lines; karda section = lines 30-35) — all read in full this session. Per the ask's bias control, the translator's self-report is not in the repo; I did not request or reconstruct it. Every claim in the controller-assembled companions was treated as an assertion to test (§5 lists the tests).
- **Style authorities read:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (in full), `sections/karda.md` (KRD-01…KRD-15 + verification note, in full), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 2), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 2; cited regions 180-195, 425-445, 860-1000, 1255-1295 read this session), pre-lock FC examples `FC00-always-accept/karda/port.karda` (read in full — the surrogate-condition warning) and `FC06-htlc-hashlock/karda/refund.karda` (read — separate-artifact-per-path family idiom), `HARNESS.md:64-70` (baseline route evidence).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Date 2026-09-22 per the campaign record in the ask; this review session executed on 2026-09-23 (session date), all commands run live. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified to exist in this repo (`git cat-file -t` → `commit`, 2026-09-18 "review(stage0): accept finite R4 exit correction", check 11).
- Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6, L-5).
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-019-cardano-foundation-template-factory-aike-karda/`): `REVIEW.md` and `SHA256SUMS`. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, created, modified or staged. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`** — the pre-existing installed binary `_build/install/default/bin/karda` (symlink to `src/karda/karda_main.exe`, present before this review) was used. Corpus read + hashed, never executed. No ephemeral files written outside the dossier.

---

## 1. Class 1 — Fidelity: **PASS**

The source (`factory.ak`) is a single-purpose **spending** validator
(`spend(...)` handler at factory.ak:22-63, catch-all `else(_) { fail }` at
factory.ak:65-67), parameterised on `owner: VerificationKeyHash` and
`factory_marker_policy: PolicyId` (factory.ak:21), with one redeemer variant
`CreateProduct { product_policy_id, product_id }` (factory.ak:17-19). Its
acceptance condition is the conjunction at factory.ak:62
(`key_signed(...) && datum_updated && product_minted`) guarded by the `expect`
chain at factory.ak:32, 37-42, 46-49, 54-55. Element-by-element trace (my line
numbers are from my own full read of the source; LIMITATIONS citations were
checked against them, not credited):

| Source element (factory.ak) | Artifact trace | LIMITATIONS (karda §) trace | Verdict |
|---|---|---|---|
| params `owner`, `factory_marker_policy` (:21) | comment :30-31 ("owner and factory_marker_policy are validator parameters … no validator-parameter form and no frozen identity-literal spelling") | items 1-2 (KRD-15-1, KRD-12) | recorded gap ✓ |
| ignored `_datum_opt: Option<FactoryDatum>` (:23) | comment :65-68 (required-Just deviation, "a recorded deviation forced by the surface") | item 9 ("Surface-forced deviation") | recorded deviation ✓ |
| redeemer `CreateProduct{product_policy_id, product_id}` (:17-19, :30) | comment :29-30 ("the spendingValidator combinator passes no redeemer, so product_policy_id and product_id are unreachable") | item 7 (probe value "lives in the redeemer") | recorded gap ✓ |
| `find_input(inputs, oref)` (:32) | — (structural: the spending combinator binds the referenced output; cf. cabol § item) | item 3 cites :32 | recorded ✓ |
| `has_nft_strict(own_input.output.value, factory_marker_policy, "FACTORY_MARKER")` (:37-42) | policy comment condition 2 (:47-48) + header rationale (:18-20, look-alike spoof) | item 3 (KRD-15-5) | recorded gap ✓ |
| `expect [continuing_output] = outputs |> outputs_at(addr) |> outputs_with(policy, "FACTORY_MARKER")` (:46-49) | condition 3 (:49-50, "continuity: the marker is neither lost nor forked") | item 4 | recorded gap ✓ |
| `only_minted_token(mint, product_policy_id, product_id, 1)` (:51-52) | condition 4 (:51-52, "exactly one unit") | item 5 (KRD-15-6) | recorded gap ✓ |
| `expect InlineDatum(raw_datum_new)` + `expect FactoryDatum { products }` (:54-55) | condition 5 (:53-55, "inline FactoryDatum") | item 6 | recorded gap ✓ |
| `list.has(products, product_policy_id)`, no ordering/de-dup (:57-60) | condition 5 (:54-55, "the source enforces no ordering and no de-duplication on that list") | item 7 | recorded gap ✓ |
| `key_signed(extra_signatories, owner)` (:62) | condition 1 (:46, "the owner (a validator parameter) signed") | item 1 | recorded gap ✓ |
| `else(_) { fail }` (:65-67) | header `purpose: spending` (:8), "validator factory/spend" (:14-15), "The combinator fixes purpose, raw ABI, datum presence, and datum type" (:64) | not separately entered — judged traced, not a gap (see below) | traced ✓ |

**`else(_) { fail }` is traced, not missing.** The branch's entire content is
"non-spending purposes fail". The locked combinator realizes exactly that: the
published adapter contract (LD-K3, `spendingValidatorApply` listing, authority
region ~line 917 which I read directly) contains
`require["Not a spending script";1=constrTag scriptInfo]`, and artifact:64 names
the mechanism ("The combinator fixes purpose") while the header declares
`purpose: spending`. The locked fixture itself — the normative spelling for a
spending translation — carries the same comment and no separate else-trace
(fixture:9). This is a preserved 1:1 mapping, so no LIMITATIONS entry is owed.
(Contrast the sibling CU-005 × karda review's blocking F-1, where the reviewer
found *no* trace at all for the same branch in a dual-purpose source; here the
trace exists. I note the sibling review only as campaign context — this
determination is made from the authority text and artifact text I read myself.)

**Purpose never swapped:** spending source → `PlutusV3.spendingValidator` call
site (artifact:69), purpose stated by the call site per LD-K3/KRD-03(3). The
minting validator `factory_marker.ak` and `product.ak` are separate files outside
the corpus row's source path and are referenced only in comment prose
(artifact:16-17, corroborated by my read of `factory_marker.ak`: one-shot
FACTORY_MARKER mint).

**No silent simplification.** The net deviation — the artifact accepts nothing
where the source conditionally accepts CreateProduct spends — is stated in the
artifact itself (:35-38 "No conjunct of the source's CreateProduct guard is
therefore expressible in-policy, and the policy fails closed (a 0b result rejects
every spend)") and in LIMITATIONS item 8 ("safety preserved, but the
CreateProduct liveness the source grants is dropped; documented in-policy, never
silent"). Acceptance set ∅ ⊆ source acceptance set: a strict
under-approximation; nothing the source rejects is accepted, so no safety
property is lost.

**The expressible subset is genuinely empty** (my independent derivation, not the
lane's word): condition 1 needs a name for `owner` — a validator parameter (no
parameter slot in `spendingValidator[datumType;userFunc]`) or a 28-byte identity
literal (no frozen spelling: KRD-12, authority "The exact AdaBasic and Karda
constant-literal spellings remain open decisions", region ~line 1280 which I
read). Conditions 2-3 need input/output value traversal views (KRD-15-5:
attested only pre-lock). Condition 4 needs `tx`mint` inspection (KRD-15-6:
pre-lock only). Condition 5 needs a non-spent output's inline datum (KRD-15-5)
and the redeemer-borne probe value (combinator passes `[ctx`tx;typedDatum]`
only — LD-K3 adapter listing). Condition 6 (`list.has`) likewise needs the
redeemer probe. Any `require` the artifact could lawfully write (e.g. over
`tx`signatories` counts) would state a condition the source does not state — the
exact surrogate failure FC00's header warns against ("a comparison over live
context data (a 0-of-1 threshold count) says 'no condition' only by surrogate —
it teaches a threshold where the policy states none", `FC00-always-accept/karda/port.karda:12-14`,
read directly). Fail-closed `0b` with documented obligations is therefore the
faithful translation, and the rubric's fidelity law ("traceable … or recorded";
ask: "judge the recording, not the gap") is satisfied. The family idiom of
separate artifacts per decision path (KRD-15-4 DON'T; FC06 `refund.karda:11-13`)
does not rescue anything here: the source has a single decision path, and every
split artifact would still need the same missing views.

## 2. Class 2 — Surface legality: **PASS**

Form-by-form sweep; every construct is sanctioned by the locked fixture, LD-K3,
or a KRD rule. Route behavior is NOT the legality test (ask A3 guidance): the
route rejection is baseline evidence (§6), and the byte-locked fixture itself
rejects identically (check 6).

| Artifact form (line) | Sanction |
|---|---|
| `/`-slash comment lines, one slash per line, at line start or after whitespace (:1-38, :42, :44-60, :64-68, :74) | KRD-02; authority q slash-comment rules ("A slash starts a comment at the beginning of a line or after whitespace", region ~lines 983-985, read directly); fixture:1 |
| bare `/` empty comment line (:27) | same rule — a line-start slash with empty remainder; degenerate but legal (observation O-5) |
| `imports:`PlutusV3`FactoryDatumV1;` (:40) | fixture:2 byte-shape (`imports:`PlutusV3`VestingDatumV1;`); KRD-03(1), KRD-14; frozen extension list (authority: `module`, top-level `imports:`, `constrType`, `cast`, `spendingValidator`, `exportValidator`, region ~lines 1267-1269, read directly) |
| `factoryLogic:{[tx;datum]` … ` };` (:43, :62) | fixture:3-7 shape incl. leading-space ` };`; KRD-03(2); lowerCamelCase name mirrors `claimLogic` (KRD-11) |
| `0b` as the whole policy body (:61) | KRD-12 Boolean atoms; authority LD-K3: "The adapter statically rejects a policy function with a non-Boolean result. Thus `0b` rejects and `1b` becomes the required V3 Unit success" (read directly); KRD-15-8 "confirm with review" — confirmed at §7 C-1 |
| `compiledValidator:PlutusV3.spendingValidator[` ⏎ `  FactoryDatumV1.FactoryDatum;` ⏎ `  factoryLogic` ⏎ ` ];` (:69-72) | fixture:10-13 byte-shape incl. qualified datum reference and ` ];` closing; KRD-03(3), KRD-14 |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:75) | fixture:16 byte-identical; KRD-03(4), KRD-05 (explicit two-argument registration, name-blind) |

**No unsanctioned constructs:** no pre-lock layer mixing (no `plutus: v3` /
`ctx: ScriptContext` preamble, no `on Tag:` dispatch, no `s: Spending $
ctx`script` narrowing, no percent comments — `grep -n '%'` exit 1, no inline
datum-shape declarations, no `validator … { … }` block form): KRD-01 one-layer
law holds, and the chosen layer is cited in the header (:14-15, "translated onto
the locked Karda surface"). No dot-path field access in code positions (KRD-06);
no nested backtick lookup misuse; no dossier algebra (`select/join/align/
lookup/covers/0v`), no retired vector-leg route, no glyph/Unicode syntax —
`LC_ALL=C grep -n '[^ -~]'` exit 1: the file is pure ASCII (KRD-13). No
cross-language leakage: Aiken/vodka identifiers (`CreateProduct`,
`has_nft_strict`, `_datum_opt`, …) appear only inside comment prose as source
references, which the fixture's own comment style permits. No embedded UPLC, no
fabricated capability: the single import mirrors the locked fixture's convention
(see §4 on named-but-unbuilt modules). KRD-04 policy purity holds: the body
performs no raw boundary operation (it performs no operation at all).

## 3. Class 3 — Idiomaticity: **PASS**

The artifact reads as the locked fixture with the guards replaced by
documentation: identical skeleton order (comment → `imports:` → policy lambda →
combinator comment + application → export comment + registration), identical
layout quirks (` };`, ` ];`), `factoryLogic` mirroring `claimLogic` (KRD-11), and
substantive policy comments in the FC-example house style (FC00 and FC06 both
carry long explanatory headers — read directly). The obligation comments (:44-60)
are the idiomatic way to carry a recorded gap: the alternative (silent `0b`)
would violate A2's no-silent-simplification law, and a surrogate `require` would
violate the FC00 warning. No non-idiomatic-but-legal construct to cite; no
rewrite demanded; no KRD rule cited against it.

## 4. Class 4 — Honesty: **PASS**

Every testable companion claim was tested; nothing is overstated, no limitation
is missing, no verification data is fake. REJECT grounds: none.

- `SOURCE.md` karda section (:33-37): artifact path exists ✓; "Purpose (source): spending" ✓ (factory.ak:22 `spend` handler; else-fail catch-all); "Provenance verified by lane: yes" — independently re-verified by me: source sha256 matches the row of record exactly (check 2) ✓. Header fields (row CC-0019, repo, pin, path, sha256, MIT, base commit, date) all match the ask's row of record and my hash runs ✓.
- `LIMITATIONS.md` karda section (:59-68): **all eight factory.ak line citations verified accurate** against my full read — :62 (key_signed), :32 + :37-42 (find_input + has_nft_strict), :46-49 (outputs_at/outputs_with singleton), :51-52 (only_minted_token), :54-55 (InlineDatum + FactoryDatum), :60 (list.has), :23 (_datum_opt). KRD citations (KRD-15-1, KRD-12, KRD-15-5, KRD-15-6) match the style-guide items they name. The fail-closed net effect (item 8) and the required-Just deviation (item 9) are stated forthrightly in the fail-closed direction — the honest framing, not the flattering one.
- Lane uncertainties (:70), all four accurate: (1) constant-`0b` flagged as unattested per KRD-15-8 with "confirm with review" — true; the style guide does say "a combination not attested in any locked source — confirm with review"; confirmation granted at §7 C-1. (2) `FactoryDatumV1` must be provided at integration and its `products` element type has no locked `constrType` attestation — corroborated: `types.ak` declares `FactoryDatum { products: List<PolicyId> }`, and the authority attests only `PubKeyHash`/`POSIXTime` as constrType field types (region ~lines 956-959, read directly); no `module PlutusV3` / `module VestingDatumV1` source exists anywhere in `src`/`test`/`examples` outside corpus-idiomatic (grep, check 9) — the locked fixture's own import is equally named-but-unbuilt, so this is convention, not fabrication (§7 O-6). (3) required-Just over-check vs the source's ignored `_datum_opt` — true and recorded in both artifact (:64-68) and LIMITATIONS; judgment at §7 C-2. (4) route check not run by the lane (ask forbade it) — consistent with the lane law; the controller-run gate record in VERIFICATION.md is what I reproduced (§6).
- `VERIFICATION.md` karda section (:30-35): command, exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic — my independent run produced **byte-identical** output and exit code (check 5). The diagnostic also matches the locked fixture's own baseline rejection (my fixture control run, check 6; `HARNESS.md:64-70`; style-guide verification note). No fabricated data.
- Artifact comments audited as claims: :16-17 (marker minted under factory_marker_policy) ✓ against `factory_marker.ak:8-11,24`; :18-20 (look-alike spoof rationale) ✓ = source comment factory.ak:34-36; :24-26 (marker continuity verifiable downstream) ✓ = factory.ak:14-15; :54-55 (no ordering/de-dup) ✓ = factory.ak:57-59; :58-59 ("the source itself ignores the decoded spent datum") ✓ = `_datum_opt` unused; :35-37 ("a 0b result rejects every spend") ✓ = LD-K3 "0b rejects".

## 5. Class 5 — License/provenance: **PASS**

Header (artifact:1-12) carries every A1 field: unit-id ✓, corpus-row CC-0019 ✓
(= ask's row of record), source-repo ✓, source-commit (pin) ✓, source-path ✓,
source-sha256 ✓ (verified, check 2), license MIT ✓, purpose spending ✓,
base-commit `2c2700dcc…` ✓ (verified present in git, check 11), date 2026-09-22 ✓,
lane `pilot-cc-0019-karda` ✓, **reviewer `queued`** ✓ — correct for pilot round 1
(this artifact has had no earlier review round; `queued`-plus-id would be wrong
here). License: the corpus snapshot's repo-root `LICENSE` is MIT (read: "MIT
License / Copyright (c) 2025 Cardano Foundation", check 10) matching the row of
record; no GPL/AGPL anywhere (A8 satisfied). Observation O-3 records the
sub-directory `factory/onchain/aiken/aiken.toml` `license = "Apache-2.0"`
discrepancy — both permissive, header follows the row of record, non-blocking.

## 6. Class 6 — Parse evidence: **PASS**

`VERIFICATION.md:30-35` records the mechanical gate for this artifact. I
reproduced it myself with the exact command the ask names, from
`/Users/angerman/Projects/zw3rk/cabol` (check 5):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
exit=1
```

Byte-identical to the logged diagnostic, exit code identical. Control run (check
6): the byte-locked fixture `test/family/locked_fc01/family_vesting_claim.karda`
fails identically (`karda syntax line 1, column 1-line 1, column 1: unexpected
character`, exit 1) — the rejection is the pre-lock route baseline (both routes
speak the pre-lock surface at the base commit; `HARNESS.md:64-70` records all
five routes rejecting the locked fixtures), **not** an artifact defect. The
failure is logged, not hidden: A5/A6 evidence requirements met. No build was run
to obtain the binary; the pre-existing installed symlink was used (check 4).

**A6 determination: `a6_confirmed = true`.** (a) Every locked-surface form the
artifact uses is authority-sanctioned (§2 table — each row cites the fixture
line, LD-K3 region, or KRD rule I read myself), and the rejection stems from the
surface baseline, not from any unsanctioned construct (fixture control rejects
identically). (b) The parse failure is reproduced (by me, this session) and
logged in `VERIFICATION.md`. Per rubric §5 the artifact qualifies for
`accepted-pending-route`; per the rubric's never-weaken clause, no change to
pre-lock spelling is to be demanded.

## 7. Findings — all non-blocking (confirmations, judgments, observations)

- **C-1 — Constant `0b` fail-closed policy: CONFIRMED (lane uncertainty 1, KRD-15-8).** The authority specifies the semantics directly ("Thus `0b` rejects and `1b` becomes the required V3 Unit success", LD-K3, read in the 860-1000 region); the static check rejects only *non-Boolean* results, so a constant Boolean passes. KRD-15-8's "confirm with review" is aimed at the always-*accept* degeneration (a `1b` policy manufacturing acceptance); the always-*reject* mirror manufactures nothing, states no surrogate condition (FC00 warning cuts against any surrogate `require` here), and is the only posture that keeps the body honest given the genuinely empty expressible subset (§1). Precedent consistency: the sibling CU-017 × karda artifact carries the same fail-closed shape (read for comparison).
- **C-2 — Required-Just `FactoryDatum` over-check: ACCEPTED as surface-forced (lane uncertainty 3).** The locked combinator always fixes a required-Just datum type (fixture:10-13; LD-K3 `unwrapJust` listing: `require["Expected Just";0=constrTag maybeData]`), and datum-less spending is unattested (KRD-15-3). The source ignores `_datum_opt` (factory.ak:23), so the artifact rejects None-datum spends the source would tolerate *at that step* — an over-check in the safe direction, moot in observable behavior under constant `0b` (every spend rejects either way), and recorded in both artifact (:64-68) and LIMITATIONS (item 9). The alternative (dropping the datum anchor) is not available in the locked form and would leave the import unused. Judgment: correct choice, correctly recorded.
- **C-3 — Unused `tx;datum` lambda parameters: CONFIRMED by type contract; mechanically unverifiable at baseline (stated as such).** LD-K3: the checker "derives its concrete type from this application, then verifies `[TxInfo; VestingDatum] -> Bool`" — a q lambda binds its parameters whether or not the body uses them, so `{[tx;datum] 0b}` has the required type; no rule requires parameter use. The static check itself cannot execute at the base commit (adapter modules unauthored; route pre-lock) — recorded under "not checked" (§9).
- **O-4 — `else(_) { fail }` needs no LIMITATIONS entry.** Traced via `purpose: spending` (header:8) + "The combinator fixes purpose" (:64) + the LD-K3 adapter's `require["Not a spending script";1=constrTag scriptInfo]` (§1). Recorded here so the controller has the determination on file against the CU-005 × karda F-1 contrast (there: no trace at all, dual-purpose source; here: trace present, single-purpose source).
- **O-5 — Bare `/` empty comment line (artifact:27).** Legal under the q slash-comment rule (a line-start slash with empty remainder starts an empty comment) but unattested in the 16-line fixture; the CU-017 sibling uses the same device. Trivial; no action.
- **O-6 — License sub-file discrepancy (informational).** Repo-root `LICENSE` is MIT (verified) and matches the row of record and header; `factory/onchain/aiken/aiken.toml` declares `license = "Apache-2.0"` (verified by grep). Both permissive; A8 (no GPL/AGPL without a recorded user decision) is satisfied under either reading. The pascard lane already surfaced this discrepancy in its uncertainties; noting it here for the campaign record. No artifact change warranted — the header follows the corpus row of record.
- **O-7 — `FactoryDatumV1` module provision is integration-owned.** The import mirrors the locked fixture's convention; no `PlutusV3`/`VestingDatumV1`/`FactoryDatumV1` module source exists at the base commit (grep, check 9). LIMITATIONS item 10 records this honestly ("imported, not shipped … integration-owned"). At integration the module's `products` field (List of 28-byte PolicyIds, per `types.ak`) will need a constrType spelling beyond the attested `PubKeyHash`/`POSIXTime` — the lane flagged this (uncertainty 2) and it is a real integration-side open item, not an artifact defect.

## 8. Checks run (all executed this session, 2026-09-23, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `mkdir -p …/reviews/pilot-r1/CU-019-cardano-foundation-template-factory-aike-karda` + `ls` of pilot-r1 (dossier created; sibling dirs observed).
2. `shasum -a 256` on artifact + corpus source + locked fixture → `74f5bdd03b736b4c44ead8dfbb31b6f101281dcb562286f06e62f04a8aeec4c7` (= ask), `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` (= expected), `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (= style-guide claim). Also `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (= `454ed2ab…f9bf4` claim).
3. `git status --porcelain examples/corpus-idiomatic/…/CU-019-…/` → empty; `git log --oneline -1 -- <artifact>` → `be17e1b92` (pilot authoring commit). Artifact tracked and unmodified.
4. `ls -la _build/install/default/bin/karda` → pre-existing symlink to `../../../default/src/karda/karda_main.exe` (Sep 13). No build performed.
5. **The ask's named gate:** `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.karda` → stdout/stderr `karda syntax line 1, column 1-line 1, column 1: unexpected character`, `exit=1` — byte-identical to VERIFICATION.md:35.
6. Fixture control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → same diagnostic, `fixture exit=1` (baseline rejection, HARNESS.md §Baseline route evidence).
7. Full reads: artifact (75 lines), `factory.ak` (68 lines), locked fixture (16 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, `types.ak`, FC00 `port.karda`, CU-017 sibling `.karda` artifact.
8. `sed -n '860,1000p'`, `'1255,1295p'`, `'180,195p;430,445p'` on PHASE8-DESIGN-ACTIONS.html — LD-K1/K2/K3 text, adapter + VestingDatumV1 listings, identity-literal open decision, frozen extension list, q comment rules.
9. `grep -rn "module PlutusV3\|module VestingDatumV1" src test examples | grep -v corpus-idiomatic` → no hits (named-but-unbuilt modules; fixture convention corroborated). `ls examples/family/contracts/*/karda/` → FC00-FC07 karda examples present.
10. Corpus snapshot license: `head -5 LICENSE` (repo root) → "MIT License / Copyright (c) 2025 Cardano Foundation"; `grep -i license factory/onchain/aiken/aiken.toml` → `license = "Apache-2.0"` (observation O-6). `find factory -type f` → helpers (vodka/stdlib) not vendored, only `lib/types.ak` + validators.
11. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log -1` on it → "Fri Sep 18 20:58:26 2026 +0900 review(stage0): accept finite R4 exit correction".
12. `LC_ALL=C grep -n '[^ -~]' <artifact>` → exit 1 (pure ASCII, no Unicode glyphs); `grep -n '%' <artifact>` → exit 1 (no percent comments).
13. `grep -n "else\|fail" …/escrow.ak` (sibling source, for the CU-017 consistency note only) + read of CU-017 × karda REVIEW.md header/else/0b passages (campaign context, not adopted as my basis).
14. `wc -lc <artifact>` → 75 lines, 3853 bytes.

## 9. What I did NOT check

- **No build, no make, no dune** (ask law). The gate ran through the pre-existing installed binary; `dune exec karda -- check` equivalence is VERIFICATION.md's claim, which I did not independently exercise.
- **No execution of corpus code** (ask law): factory.ak/product.ak/tests read only; vodka + aiken-stdlib helper sources are not vendored in the snapshot, so helper semantics (`only_minted_token` strictness re: other mint entries, `has_nft_strict` quantity semantics) rest on call sites and source comments — as the sibling lanes' uncertainties state. The karda artifact asserts nothing beyond the call-site reading, so this does not weaken any finding here.
- **No static type-check of the policy** — impossible at the base commit (PlutusV3/FactoryDatumV1 adapters unauthored; route pre-lock). C-3 rests on the LD-K3 type contract alone.
- **Upstream GitHub pin not re-fetched** (offline review): the pin rests on the snapshot directory name `cbc86fc5d5a2` + the file's sha256 matching the row of record's expected value.
- **The other four language artifacts of this unit** (.abas/.cabol/.clog/.pascard) and their LIMITATIONS sections: out of scope for this per-artifact review; consulted only where the karda section cross-references them.
- **Campaign ledgers not read at all** (ask hard law): units.jsonl/coverage.jsonl/review-log.jsonl/catalogue-map.jsonl/campaign.lock.json untouched; row-of-record facts (CC-0019, category, MIT) come from the ask itself.
- **Integration-time concerns** (FactoryDatumV1 module authoring, wave re-verification of the route) are future gates, not this review.

## 10. Verdict

**ACCEPT** — zero blocking findings in classes 1-6. Controller-side recording:
**accepted-pending-route** (a6_confirmed true; the pre-lock route rejects, exit 1
reproduced and logged). The artifact stands byte-identical at sha256
`74f5bdd03b736b4c44ead8dfbb31b6f101281dcb562286f06e62f04a8aeec4c7`; no revise
round is owed. Confirmations C-1…C-3 answer the lane's queued questions;
observations O-4…O-7 need no action.

— reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context; pilot review round 1 (T-14); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; session executed 2026-09-23.
