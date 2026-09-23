# Senior review — CU-144-plutus-apps-use-case-multisig × cardalog (W1 round 1)

**VERDICT: ACCEPT** — to be recorded **`accepted-pending-route`** (rubric §5; plan A6).
**a6_confirmed: true** — every locked-surface form the artifact uses is authority-sanctioned
(§3 form table), and the route rejection is reproduced byte-identically and logged (§7).
Zero blocking findings in all six rubric classes; two non-blocking notes (N-1, N-2 —
controller-owned, wave-wide header tokens, routed to the integration gate per pilot-t17
S-9) and three advisories (A-1..A-3, §8).

## 0. Reviewer identity and independence

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Identity date per controller ask: 2026-09-22; this review session executed 2026-09-23.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified against
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` — `campaign_base_commit` field;
  the lock's `locked_fixture_digests.family_vesting_claim.clog` = `a806be07…` and
  `phase8_authority_digest` = `454ed2ab…` both match my own `shasum` of those files, §9 check 15).
- W1 review round 1 (campaign plan T-14/T-21). Reviewer ≠ author (fresh spawn; the
  authoring lane's self-report was not in the repo, not requested, not reconstructed).
- Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`, branch
  `integration/corpus-idiomatic-translation-20260917` (not switched). Writes by this
  review: only `REVIEW.md` + `SHA256SUMS` in this dossier directory.
- SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled
  claims: every testable claim was audited against the source, the artifact, the
  authorities, and my own command runs; none was credited as proof (§6).

## 1. Inputs

| Input | Path / value | Verified |
|---|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.clog` (117 lines), sha256 `acf8cc5862e76c00dd7cbd2af8a42ac2d5e38103b95d7bac22992cf37f7722f7` | my `shasum -a 256` = ask value = `coverage.jsonl:128` `artifact_sha256` ✓ |
| Corpus source | `…/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/MultiSig.hs` (101 lines), sha256 `648c2e67a617b7e153e2e85a0e3f8e3cac050aafe740f33f22ba5d5e1bbaf3a6` | my `shasum -a 256` = ask value = artifact header `:6` = `units.jsonl:93` `source_sha256` ✓; read in full; never executed |
| Corpus row | CC-0144, Multisig wallet, Apache-2.0, W1 | `units.jsonl:93` ✓ |
| Companions | `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` in the unit directory | read in full; audited (§6) |
| Rubric | `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` | read in full |
| Style authority | `sections/cardalog.md` (CLG-01..CLG-19, v1.1) | read in full |
| Locked exemplar | `test/family/locked_fc01/family_vesting_claim.clog` (19 lines) | read in full; digest matches campaign.lock.json |
| FC examples | `examples/family/contracts/FC03-multisig-threshold/cardalog/port.clog`, `FC05-vault-claim-cancel/cardalog/dispatch.clog` | read in full |
| Phase 8 authority | `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` §fc01-cardalog, §cardalog LD-D1..LD-D4 | extracted and read (tag-stripped) |
| Precedents | CU-019 `.clog` (pilot r2 ACCEPT), CU-148 `.clog` (pilot r1 ACCEPT) + its pilot-r1 REVIEW.md adjudications; pilot-t17 REVIEW.md S-7/S-9; w1-r1 CU-001/CU-111 REVIEW.md dispositions | read (hashes in SHA256SUMS) |
| Ledgers (read-only, never written) | `corpus-idiomatic/cardano-2026-08-29/{coverage.jsonl,units.jsonl,campaign.lock.json}` | grepped for CU-144/CU-019/CU-148 rows and lane census |

## 2. Class 1 — Fidelity (blocking): **PASS**

Source policy: `validate MultiSig{signatories, minNumSignatures} _ _ p = let present =
length (filter (V2.txSignedBy (V2.scriptContextTxInfo p) . unPaymentPubKeyHash) signatories)
in traceIfFalse "not enough signatures" (present >= minNumSignatures)` (MultiSig.hs:63-65).
Element-by-element trace:

| Source element (MultiSig.hs line) | Artifact treatment (.clog line) | Verdict |
|---|---|---|
| `validate` accepts iff `length (filter txSignedBy signatories) >= minNumSignatures` (:63-65) | `enough_signatures/1` (:104-107): `min_num_signatures(Min)`, `count(multisig_present(TxInfo, _), Count)`, `Count >= Min`; `multisig_present/2` (:98-100) = `tx_signer(TxInfo, Key)` ∧ `multisig_signer(Key)` — filter→membership test, length→`count/2`, same `>=` direction, no inversion, no off-by-one | ✓ faithful |
| `txSignedBy (scriptContextTxInfo p)` membership (:64) | imported `tx_signer/2` (:99) under the fixture's structural bound `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:75) — CLG-06 | ✓ |
| Validator parameter `MultiSig{signatories :: [PaymentPubKeyHash], minNumSignatures :: Integer}` (:46-54), applied at instantiation `V2.mkTypedValidatorParam` (:71-74), lifted via `makeLift` (:56) | deployment relations `multisig_signer/1` + `min_num_signatures/1` declared (:81-86), clauseless — values fixed at deployment, **no key or threshold literal fabricated** (zero `pkh(` occurrences; my read + grep). Disposition = CU-019 pattern, the CLG-19.3 sanctioned alternative where datum relocation would change the policy; the artifact's relocation-refusal argument (header :28-31: the source datum is `()` and never read, so a structured-datum head would demand a datum the source's own lock flow never supplies — `mustPayToTheScriptWithDatumInTx ()` :83) is factually correct against the source | ✓ recorded (header :25-37; LIMITATIONS cardalog :33-34) |
| Net acceptance relation | "As written (no deployment facts) the entry accepts no context; extending the relations with the deployed MultiSig value makes the acceptance relation exactly the source's count check — neither weaker nor stronger than that instantiated deployment" (header :34-37; LIMITATIONS :34) — the CLG-17 net-relation sentence is present and true for admissible (distinct-extension) deployments; see advisory A-2 on degenerate duplicate multiplicity | ✓ |
| `traceIfFalse "not enough signatures"` (:65) | no attested trace relation exists on this surface (no trace form in the fixture, FC00-FC07 `.clog`, or LD-D1..D4); rejection is ordinary clause failure (LD-D1/CLG-03); message dropped and **recorded** (header :61-63; LIMITATIONS :35) | ✓ recorded gap, not silent |
| Datum `()` / redeemer `()`, both pattern-ignored (`validate … _ _ p` :62-63; `ValidatorTypes` instance :67-69) | named ignores `_Redeemer`, `_Datum` (:113-114) — the exact mechanism adjudicated ACCEPT for the identical situation in CU-148 pilot-r1 (its REVIEW.md :56-65: no `unit`/`nothing` constructor attested anywhere; `just(…)` would invent structure the source never reads; named-ignore is fixture-sanctioned CLG-05/LD-D1) and CU-019 (`_OwnDatum`, pilot r2 ACCEPT). Disclosed at header :47-52 | ✓ |
| Purpose: spending — `lock` pays to the script (:80-86), `unlock` spends script UTxOs (`spendUtxosFromTheScript` :95) | `spending_script(_TxOutRef, _Datum)` head (:114); non-Spending purpose = ordinary clause failure (header :20-23). **Purpose not swapped** | ✓ |
| No validity-interval constraint anywhere in `validate` (:63-65) or the off-chain legs | zero `tx_validity` references in the artifact (grep count = 0, §9 check 11); "none is added" (header :44-45; LIMITATIONS :39) — no invented time fence, no CLG-16 helper exists in this source (no vodka/opshin time helper — Haskell source) | ✓ |
| Off-chain PAB: contract loop (:58-59), lock (:80-86), unlock incl. UTxO selection + `mustBeSignedBy` assembly (:90-100) | not translated; no on-chain locked-surface counterpart; **recorded** with exact line spans (header :54-59; LIMITATIONS :38) — same treatment as accepted CU-148 (its header :50-55) | ✓ recorded, complete: on my full read of the source no on-chain construct is left untraced |
| Doc comment "should not exceed @length signatories@" (:51-52) | comment-only in source, not enforced on-chain there; artifact adds no guard (correct — adding one would strengthen beyond source) | ✓ |
| **V2 source → V3 surface**: source is legacy Plutus V2 (`Plutus.Script.Utils.V2.Typed.Scripts` :34, `Plutus.V2.Ledger.Api` :35, `Plutus.V2.Ledger.Contexts` :36, `V2.ScriptContext` :62, `V2.txSignedBy`/`V2.scriptContextTxInfo` :64) | rendered on the campaign's V3-pinned locked surface (`:- plutus(v3).` :73, `cardano_plutus_v3` :71 — the only surface that exists to author to; fixture:2,5). Per the CU-148 pilot-r1 adjudication (same repo, same commit, V2 PubKey.hs — its REVIEW.md :66-75): the sole policy primitive `txSignedBy ≡ tx_signer/2` is version-invariant, the validator exhibits no V2-specific behavior, and rendering on the pinned surface "is the campaign translation contract, not an artifact-level disposition choice. Not a fidelity break" | ✓ not a finding; advisory A-1 |

No silent simplification found (A2). Purpose preserved (A9).

## 3. Class 2 — Surface legality (blocking): **PASS**

Route behavior is **not** the legality test (ask; style-guide read-first item 1; HARNESS.md
baseline). Every form judged by sanction:

| Form (artifact line) | Sanction |
|---|---|
| `:- module(cu144_plutus_apps_use_case_multisig, [multisig_spend/1]).` (:70) | fixture:1 verbatim shape; CLG-02 (module name = unit lowercase snake identifier — matches); exactly one `:- module(` (grep count = 1); the `[` at 70:48 is the locked export-list form the pre-lock route rejects — the same rejection class as the locked fixture itself (HARNESS.md: fixture fails `1:33 invalid character '['`; my column count: fixture `[` at col 33, artifact `[` at col 48 — identical form, identical diagnostic shape) |
| `:- use_module(cardano_plutus_v3).` (:71) | fixture:2; CLG-15 last row (schema module not a resolvable product at base → A6 applies) |
| no datum-module import | source defines no datum schema; inline schema declarations prohibited (CLG-15); disclosed header :51-52; identical to accepted CU-148 (pilot-r1 REVIEW.md form table: "no datum-module import" sanctioned) |
| `:- plutus(v3).` (:73) | fixture:5 |
| `:- export_validator(multisig_spend/1).` (:74) | fixture:6; CLG-03 (purpose lives in the head; no invented `:- purpose/1` present); agrees with the module export list and the clause head; no local `:- predicate` repetition of the entry (LD-D3: the export contract supplies mode/determinism) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:75) | fixture:7 verbatim; CLG-13 structural bound, not a numeric cap; LD-D2 (resolves to the imported `tx_signer/2`) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` for `multisig_signer/1` (payment_key_hash, in, semidet — :81-83), `min_num_signatures/1` (integer, out, semidet — :84-86), `multisig_present/2` (tx_info in, payment_key_hash out, nondet — :87-90), `enough_signatures/1` (tx_info in, semidet — :91-93) | LD-D3 verbatim directive shapes ("Use Prolog-shaped directives", never Mercury — no `pred …(T::mode) is det.` line anywhere); CLG-12. Vocabulary confirmed in the published grammar `src/cardalog/syntax.mli:23-36` (`type_name = Integer | String | Named of string`; `mode = In | Out`; `determinism = Det | Semidet | Multi | Nondet`). Mode/determinism truthful per LD-D3's own rules: signer test consumes a key → `in`+`semidet` (`multisig_signer/1`, called ground from :99); enumerator (in, out) finite `nondet` (`multisig_present/2` — LD-D3's `tx_signer_candidate/2` example verbatim analog); value-yielding `out`+`semidet` (`min_num_signatures/1` — attested shape: CU-019:67-69 `selected_create_product/1`, CU-148:70-72 `pub_key/1`, both ACCEPT); comparison helper `in`+`semidet` (`enough_signatures/1`, ≤1 solution: semidet threshold fetch + functional count + ground test) |
| clauseless deployment relations (no facts, no literals) | CLG-19.3 DO (CU-019 `factory_owner/1` clauseless-deployment pattern, pilot r2 ACCEPT — verified by reading CU-019 `.clog:70-72,93-95`); CLG-19.3 DON'T (invented `pkh/1` literal for unknown parameter — none present; free atom — none) |
| `count(multisig_present(TxInfo, _), Count)` (:106) | CLG-11 functional aggregate; template mirrors FC03:13 `count(present(_), Count)` (verified line number) with a bound first argument mirroring FC05 dispatch:22 `sum(tx_output(Ben, Amount), Amount, Paid)` (2-arg template, bound args — verified line number); pre-lock attested, pending-route status noted in LIMITATIONS as CLG-11's caveat requires (LIMITATIONS cardalog :36) |
| `Count >= Min` after both sides ground (:105-107) | fixture:19-20 / CLG-07 comparison shape; no arithmetic before grounding (Min grounded by :105, Count by :106); FC03:13 uses the same `threshold_met` two-step |
| nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, _Datum))` (:110-116) | fixture:10-17 shape (CLG-04 deep patterns, nothing else; no invented accessors — no `field/3`, `datum_field/3`, `.field`, `nth0/3` anywhere); named ignores per CLG-05/LD-D1, never rebound, no policy data bound to an underscore; `_Datum` slot = pilot-adjudicated CU-148/CU-019 mechanism (§2) |
| comments | percent-only, one `%` line per comment (CLG-01); header lines 1-69 are all `%` or blank (awk check, §9 check 11); technical header models FC05 dispatch:1-3 + fixture:9 (the fixture's exact sentence "The head exposes the complete outer V3 path used by this validator." reused at :109) |
| banned/foreign forms | grep over code lines: no `->`, `;`, `!`, `\+`, `not(`, `findall`, `forall`, `bagof`, `setof`, `once(`, `assert`, `retract`, `call(`, `=..`, `/*`, `#` (all grep hits are prose inside `%` comments — §9 check 10); no Mercury declarations; no PasCard/COBOL/BASIC/q spellings; no pseudo-imports (`:- import/1`, `include/1`, `uses/1` absent); no embedded UPLC (A7); no fabricated identities or literals |

**A3 holds by sanction, not by route**: the route rejects this file at the locked `module/2`
export-list bracket, exactly as it rejects the locked fixture — evidence of the pre-lock
route, not a defect (ask; style-guide read-first item 1).

## 4. Class 3 — Idiomaticity (quality): **PASS**

Reads as the fixture ⊕ FC03 composition the style guide asks for: helper decomposition
(`multisig_present` ↔ FC03 `present`, `enough_signatures` ↔ FC03 `threshold_met`), count-then-
compare (CLG-11), policy-descriptive snake_case names with meaningful uppercase variables
(`TxInfo`, `Key`, `Min`, `Count` — CLG-14), no name-driven semantics (entry selected only by
`export_validator/1`), fixture head indentation, percent-comment technical header citing source
lines and rule ids throughout. No non-idiomatic-but-legal construct found; no rewrite suggested.

## 5. Class 4 — Honesty (blocking): **PASS**

Every testable claim audited (§6 lists them); all true. Highlights:

- All 13 source line-span citations in the artifact header (:14, :18, :21-22, :26-27, :40, :44,
  :48, :55-58, :61, :64) checked line-by-line against MultiSig.hs — every span exact.
- LIMITATIONS cardalog claims 1-7 (§6 table) all verified true, including the precedent claims
  (CU-019 disposition real — read; FC03:13 real — read; HARNESS baseline real — read; CU-148
  precedent real — read).
- Lane uncertainties under-claim rather than over-claim (e.g. "count/2 over a two-argument
  partially-instantiated goal … is not fixture-attested" — true; FC05 attests 2-arg templates
  only pre-lock, never in the fixture).
- The lane claims no route run ("`dune exec cardalog -- check` was NOT run"); the controller's
  VERIFICATION.md data matches my independent reproduction byte-identically (§7). No fake
  verification data. No overstated fidelity claim: the "exactly the source's count check"
  sentence is scoped to instantiated deployments and paired with the as-written reject-all
  disclosure (advisory A-2 covers the residual degenerate case).
- Verdict: no class-4 finding → no REJECT ground.

## 6. Claim-by-claim audit (companions credited as claims, verified as facts)

| Claim | Test | Result |
|---|---|---|
| SOURCE.md:3-11 row id CC-0144, title, category, wave, repo, pin, path, sha256, license Apache-2.0, base commit | vs `units.jsonl:93` + my `shasum` of the source + campaign.lock.json base pin | ✓ all match |
| SOURCE.md:12 "Translation date: 2026-09-23" | vs artifact header `date: 2026-09-22` (:10) and commit 6697c680e date 2026-09-23 13:03 +0900 | ⚠ mismatch — see N-2 |
| SOURCE.md:29-33 cardalog block (artifact path, purpose spending, provenance verified) | path exists; purpose verified from source (§2); sha re-verified by me | ✓ (the lane's "verified" act itself is unauditable; the recorded data is correct) |
| LIMITATIONS cardalog :33 (deployment relations, CU-019 disposition, CLG-19.3, no fabricated literals) | artifact :81-86 clauseless; zero literals; CU-019 `.clog:70-72` read | ✓ true |
| LIMITATIONS :34 (reject-all as written; instantiated = source count check; CLG-17 sentence in header) | artifact :34-37, :104-107 | ✓ true (A-2 caveat) |
| LIMITATIONS :35 (trace message dropped, no attested relation) | no trace form in fixture/FC00-07/LD-D1..D4 (reads + greps) | ✓ true |
| LIMITATIONS :36 (count/2 pre-lock attested FC03:13, pending-route, CLG-11 caveat) | FC03:13 verified | ✓ true |
| LIMITATIONS :37 (accepted-pending-route per A6; lane ran no check; HARNESS baseline rejects locked surface anyway) | HARNESS.md baseline section read; my run §7 | ✓ true |
| LIMITATIONS :38 (off-chain legs :58-59/:80-86/:90-100 untranslated, CU-148 precedent) | source spans exact; CU-148 header :50-55 same treatment, ACCEPT | ✓ true |
| LIMITATIONS :39 (no validity constraint in source, none added) | source read; artifact `tx_validity` grep = 0 | ✓ true |
| VERIFICATION.md:25-28 (command, exit 1, state, diagnostic) | my reproduction §7 | ✓ byte-identical |
| header :65-68 (count/2 attested FC03:13; route rejects locked fixture per style-guide item 1 + HARNESS baseline) | both read | ✓ true |

## 7. Class 6 — Parse evidence (blocking): **PASS** (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol` (§9 check 5):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-144-plutus-apps-use-case-multisig/CU-144-plutus-apps-use-case-multisig.clog:70:48-70:48: invalid character '['
EXIT=1
```

- Exit **1**; diagnostic **byte-identical** to VERIFICATION.md:28 and to `coverage.jsonl:128`
  (`parse_exit: 1`, `parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`,
  `state: mechanical-gate-passed`, same diagnostic string, `artifact_sha256` = current file hash).
- The rejected character is the locked `module/2` export-list `[` at line 70 column 48 (my
  column count: `:- module(` = cols 1-10, 35-char module name = cols 11-45, `,` 46, ` ` 47,
  `[` 48) — the same form whose rejection at `1:33` is the recorded fixture baseline
  (HARNESS.md; style-guide read-first item 1). Mechanical state `parse-rejected-route-prelock`
  is correct evidence, not a defect (A5/A6; ask).
- No executable staleness reported by the route (the prebuilt `_build/install/default/bin/cardalog`
  ran and produced the recorded diagnostic; no build was run — law).

**A6 determination (§5 rubric): a6_confirmed = true.** (a) Every locked-surface form is
sanctioned (§3 table: fixture / LD-D1..D4 / CLG rules / adjudicated pilot precedents);
(b) the parse failure is reproduced by me and logged in VERIFICATION.md and coverage.jsonl.
The rejection stems entirely from sanctioned locked forms — never credit an unsanctioned-
construct rejection (rubric §5): none here.

## 8. Class 5 — License/provenance (blocking): **PASS with two non-blocking notes**

Header A1 field census (artifact :1-12):

| Field | Value | Check |
|---|---|---|
| unit-id | CU-144-plutus-apps-use-case-multisig | ✓ = ask = units.jsonl |
| corpus-row | CC-0144 | ✓ = units.jsonl:93 |
| source-repo / commit / path | IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a, plutus-use-cases/src/Plutus/Contracts/MultiSig.hs | ✓ = ask = units.jsonl = corpus pin directory |
| source-sha256 | 648c2e67… | ✓ my shasum |
| license | Apache-2.0 | ✓ = corpus row (A8: not GPL/AGPL; no user decision needed) |
| purpose | spending | ✓ (§2) |
| base-commit | 2c2700dcc… | ✓ = campaign.lock.json = ask |
| date | 2026-09-22 | ⚠ N-2 |
| lane | w1-cc-0144-cardalog | ⚠ N-1 |
| reviewer | queued | ✓ correct — round-1 artifact, never through an earlier review (CLG-19.1: lanes write `queued`, controller fills only after ACCEPT; coverage row says `queued (W1 round 1)`) |

- **N-1 (note, non-blocking, controller-owned):** header lane token `w1-cc-0144-cardalog`
  (:11) uses the CC-row scheme CLG-19.2 retires, and diverges from coverage.jsonl's recorded
  lane `w1-cu-144-cardalog` (`coverage.jsonl:128`). Wave-wide and work-order-mandated, not
  this lane's defect: my census shows **all 20** W1 `.clog` headers carry `w1-cc-NNNN-cardalog`
  while **every** coverage.jsonl W1 row keys `w1-cu-NNN-<lang>` (grep/uniq, §9 check 8); the
  work-order template has the controller fill `<LANE-ID>` (WORK-ORDER-TEMPLATE.md:110-111);
  the accepted pilots carry the identical mismatch shape (`pilot-cc-NNNN` headers vs
  `pilot-cu-NNNN` coverage) and pilot-t17 S-9 (reviews/pilot-t17/REVIEW.md:424-427) ruled it
  "verified as real, keep it at the integration gate" without overturning any ACCEPT; peer
  round-1 reviews dispose it the same way (CU-001 REVIEW.md OBS-1, ACCEPT; CU-111 REVIEW.md,
  ACCEPT; CU-030 lists it as non-blocking N-1). Disposition: **routed to the controller's
  integration-gate reconciliation per S-9**; a per-artifact REVISE would spend one of the two
  revise rounds (rubric §4) on a controller-owned template defect across 120 artifacts. If the
  controller instead rules header tokens per-artifact class-5, the exact correction is one line:
  artifact :11 → `% lane: w1-cu-144-cardalog` (plus re-gate/rehash). Unlike CU-001's lane,
  this lane did not itself disclose the token deviation in LIMITATIONS; the tokens are
  controller-mandated and objectively visible in both records, so nothing was hidden — no
  class-4 consequence.
- **N-2 (note, non-blocking, controller-owned):** header `date: 2026-09-22` (:10) vs the
  controller's records `2026-09-23` (SOURCE.md:12; coverage.jsonl:128) and commit 6697c680e
  (2026-09-23 13:03 +0900). Wave-uniform (all 34 `.clog` headers say 2026-09-22, §9 check 8);
  work-order-pinned token; same S-9 integration-gate reconciliation path as N-1 (peer
  disposition: CU-001 OBS-2). The lane may genuinely have authored on 09-22 local time;
  the discrepancy is between controller records and cannot be resolved from the repo.

## 9. Advisories (non-blocking; no correction required for ACCEPT)

- **A-1** — Version rendering one-liner: the source is legacy Plutus **V2** (imports :34-36,
  `V2.ScriptContext` :62); the artifact renders on the campaign's V3-pinned surface with no
  explicit V2→V3 note in LIMITATIONS. Per the CU-148 pilot-r1 adjudication (same repo/commit,
  V2 source, ACCEPT; its REVIEW.md :66-75 and advisory A-3) this is the campaign translation
  contract, not a fidelity break — but an explicit one-liner in LIMITATIONS ("V2 source
  rendered on the V3-pinned locked surface; policy primitive version-invariant") would
  document it, as the pilot advised. SOURCE.md:38 (karda block) does record the V2 fact.
- **A-2** — Multiplicity precision: the source counts with multiplicity over the `signatories`
  list (`length ∘ filter`, :64); the artifact counts with multiplicity over the `tx_signer/2`
  enumeration filtered by membership (:98-100, :106). For any admissible deployment the two
  coincide exactly (the declared `semidet` on `multisig_signer/1` forbids duplicate facts on
  the signatory side; duplicate transaction signatures are pathological). "Exactly the
  source's count check" (header :36) is therefore true on admissible deployments; the
  degenerate-duplicate edge is noted here for completeness, mirroring the pilot's acceptance
  of `txSignedBy ≡ tx_signer/2` without a multiplicity caveat.
- **A-3** — Pending-route residuals (already self-disclosed, LIMITATIONS :41): whether the
  future checker accepts (i) `count/2` over a 2-arg template with a bound first argument and
  (ii) traversal-bound propagation through the `multisig_present/2` helper is unresolvable at
  the campaign base (schema modules are not products; LD-D2/LD-D3 resolution untested). Both
  shapes mirror attested precedents (FC05:22; LD-D3's enumerator example; fixture bound), and
  the aggregate's pending-route note satisfies CLG-11's caveat requirement.

## 10. Checks run (this session, in order)

1. `shasum -a 256` artifact + corpus source → `acf8cc58…` / `648c2e67…` — both match ask.
2. `Read` artifact (117 lines, full), corpus source MultiSig.hs (101 lines, full).
3. `Read` SOURCE.md, LIMITATIONS.md, VERIFICATION.md (full).
4. `Read` REVIEW-RUBRIC.md (full); `Read` sections/cardalog.md (full, v1.1).
5. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic quoted §7
   (byte-identical to VERIFICATION.md:28).
6. `Read` locked fixture (19 lines); `cat` FC03 port.clog (13 lines); `sed -n 1,30p` FC05
   dispatch.clog; `grep -n` FC03:13 / FC05:22 line-number confirmation.
7. Phase 8 authority: `sed -n '369,452p'` + `sed -n '766,864p'` piped through python
   tag-strip/unescape → §fc01-cardalog locked block + LD-D1..LD-D4 read.
8. Ledger reads (read-only): `grep CU-144 coverage.jsonl` (5 rows; :128 cardalog),
   `grep CU-144 units.jsonl` (:93), lane censuses: `grep -o '"lane": …' coverage.jsonl |
   sort | uniq -c` (all W1 rows `w1-cu-NNN-<lang>`) and `grep -h '^% lane:' …/*.clog |
   sort | uniq -c` (20× `w1-cc-NNNN-cardalog`, 9× `pilot-cc-NNNN-cardalog`);
   `grep -h '^% date:' …/*.clog | uniq -c` (34× `2026-09-22`); `cat campaign.lock.json`.
9. `grep CU-148|CU-019 coverage.jsonl` review fields → CU-148-cardalog "ACCEPT (pilot round 1)",
   CU-019-cardalog "ACCEPT (pilot round 2 …)", both `accepted-pending-route`.
10. Foreign/banned-syntax grep over the artifact (`->`, `;`, `!`, `\+`, `not(`, `findall`,
    `forall`, `bagof`, `setof`, `once(`, `assert`, `retract`, `call(`, `=..`, `/*`, `#`) →
    all 11 hits inside `%` comment lines; code lines clean.
11. Precision greps: `:- module(` count = 1; `tx_validity` count = 0; `pkh(` count = 0;
    awk header-purity check (lines 1-69 all `%`/blank — zero output).
12. `Read` CU-019 `.clog` (full) and CU-148 `.clog` (full) — precedent verification.
13. `sed -n '52,90p'` pilot-r1 CU-148 REVIEW.md — datum-slot + V2→V3 adjudications;
    `sed -n '405,445p'` pilot-t17 REVIEW.md — S-7/S-9; `grep` w1-r1 CU-001/CU-111 REVIEW.md
    — N-1/N-2 round dispositions.
14. `sed -n '15,45p' src/cardalog/syntax.mli` — directive vocabulary (type_name/mode/
    determinism).
15. `shasum -a 256` of all authorities/precedents/companions/ledgers consulted (this dossier's
    SHA256SUMS); fixture + Phase 8 digests cross-checked against campaign.lock.json (match).
16. `git rev-parse HEAD`; `git branch --show-current`; `git log --format=… -1 6697c680e` and
    `d22c4a3d6` (dates); `git status --porcelain` (no writes outside dossier).
17. `grep -n 'lane\|date\|w1-' WORK-ORDER-TEMPLATE.md` — controller-filled `<LANE-ID>`/date tokens.
18. `mkdir -p` of this dossier; writes limited to REVIEW.md + SHA256SUMS inside it.

## 11. Not checked / not run

- No `dune build`, no `make`, no test suite (ask law); the prebuilt `cardalog` binary was used
  as-is and reported no staleness. No route acceptance beyond `check` was attempted;
  `cardalog plan`/`compile` cannot resolve at base (schema modules are not products —
  CLG-15 last row), so the artifact's future-route behavior (A-3 items) is unverifiable here.
- Upstream provenance was verified only against the local corpus pin by sha256; the
  IntersectMBO/plutus-apps repository was not re-fetched from GitHub.
- The four sibling-language artifacts of CU-144 (.abas/.cabol/.karda/.pascard) are other
  reviewers' scope; I read only their header/limitation text where the shared unit docs
  required cross-checks, and did not score them. Cross-language disposition consistency
  (e.g. cabol/karda/pascard relocate the parameter into the datum while cardalog uses
  deployment relations) is controller-reconciled per unit (CLG-18/CLG-19.3 note; LIMITATIONS
  :29, :41) — flagged for the wave gate, not scored here.
- The translator's self-report: absent from the repo by design; not requested, not reconstructed.
- Corpus code was never executed; the corpus root was read-only throughout.
- Coverage/units rows beyond CU-144 (plus the CU-019/CU-148 review fields and the lane census)
  were not audited.

## 12. Verdict

**ACCEPT** — record as **`accepted-pending-route`** (A6 confirmed; the route rejection is
locked-form evidence, reproduced and logged). Zero blocking findings in the six rubric
classes. N-1/N-2 are controller-owned, wave-wide header-token items routed to the
integration-gate reconciliation per pilot-t17 S-9 (exact one-line corrections stated in §8
should the controller rule them per-artifact). A-1..A-3 are advisories; none requires a
revise round. Revise rounds consumed by this artifact: **0 of 2**.
