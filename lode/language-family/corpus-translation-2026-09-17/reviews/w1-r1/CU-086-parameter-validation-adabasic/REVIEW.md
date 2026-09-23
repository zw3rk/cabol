# REVIEW — CU-086-parameter-validation × adabasic

**VERDICT: ACCEPT** (recordable as `accepted-pending-route`: the pre-lock route rejects the locked-surface artifact; a6_confirmed = true)

- unit_id: CU-086-parameter-validation
- language: adabasic
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.abas`
- artifact sha256 (verified this review with `shasum -a 256`): `4000232d3f53e68d2436982c01771710732d494401cffd9fb4e068384e7a1134` — matches the ask's expected value
- corpus row: CC-0086 (Parameter validation), category Parameterized validator, license MIT
- review round: W1 review round 1 (campaign plan T-14/T-21); no earlier round for this artifact

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD at review time `6697c680e` (W1 authoring), branch `integration/corpus-idiomatic-translation-20260917`. Reviewer is not the author (authoring lane `w1-cc-0086-adabasic`, artifact line 11). The translator's self-report is not in the repo and was not requested or reconstructed; SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims and audited against reality, credited as nothing (bias control, plan §9).

## Per-class scores

### 1. Fidelity (blocking) — PASS, no findings

Source read in full (300 lines, `parameter-validation.ak`; sha256 `5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b` re-verified this review against the ask's expected value). Every top-level declaration was enumerated (`grep -n` over the source: 2 consts, 3 private helpers, 6 `apply_*` pub fns, 6 generic pub types, 6 `wrapper*` pub fns — no `validator` declaration anywhere; the only occurrences of the word are doc prose at :1 and the parameter name `validator_function`). Each policy-bearing element is traced in the artifact or recorded in LIMITATIONS.md (adabasic section); no silent simplification found:

| Source element | Source line | Artifact trace | LIMITATIONS trace |
|---|---|---|---|
| Pattern rationale; two function sets (apply for the dependent minting script, wrap for parameterized scripts) | ak:1–32 | abas:14–21 | :14–15 |
| `const param_header_28_bytes = #"004c011e581c"` | ak:38 | abas:38 ("the 0x004c011e581c header") | :11 |
| `const postfix: ByteArray = #"0001"` | ak:40 | abas:39 ("closed by the 0x0001 postfix") | :11 |
| `builtin.integer_to_bytearray(True, 1, version)` version byte | ak:47,62 | abas:36 ("a version byte") | :11 (integer_to_bytearray has no locked spelling) |
| `bytearray.concat` / `blake2b_224(param)` per-parameter digest layout | ak:48–49,53–54,106–110,140–146 | abas:36–39 | :10–11 |
| prehashed variants splice raw param bytes | ak:64,127,163,165 | abas:38 ("raw bytes for the prehashed variants") | :11 |
| `apply_*` family (6 fns) derives instance script hash, final `blake2b_224` | ak:73–168 | abas:35–39 | :11, :14 (dropped as off-chain codegen per row note — see finding F2) |
| Generic records `ParameterizedRedeemer{,2,3}`, `Parameter{,2,3}`; `Hash<Blake2b_224, p>` generics | ak:171–174,190–194,212–217,239–241,255–258,276–280 | abas:46–47 | :13 |
| Wrapper duty: destructure outer redeemer; one `expect blake2b_224(serialiser(param)) == hashed_parameter` per parameter; then run `validator_function` | ak:179–188,196–210,219–236,244–253,260–274,282–299 | abas:29–34 | :9–10, :12–13 |
| `expect`-based failure semantics (tx fails on hash mismatch) | ak:186,205–208,230–234,251,269–272,293–297 | abas:49–53 | :9 |
| Library declares no validator; datum-agnostic (no datum schema) | ak (whole file; lib/ path) | abas:15–16 | :15–16 |

Spot-checks of the comment prose against the source (all accurate): "one expect per parameter across wrapper, wrapper_2, wrapper_3 and the wrapper_no_redeemer variants (up to three)" matches ak:186, 205–208/230–234 (two/three conjuncts via `expect and {}`), 251, 269–272/293–297; "blake2b_224 over a version byte, the caller's CBOR prefix, one 28-byte blake2b_224 digest per parameter … separated by the 0x004c011e581c header and closed by the 0x0001 postfix" matches `apply_param_3` (ak:140–147: i2b(version) ‖ prefix ‖ b224(p0) ‖ header ‖ b224(p1) ‖ header ‖ b224(p2) ‖ postfix, then b224 of the whole).

Purpose never swapped. The corpus manifest labels CC-0086 `"Script purpose": "Mixed"` (`manifest/contracts.jsonl`, ID CC-0086 — read this review), i.e. a dual-purpose row: the wrapper family runs inside the parameterized **spending** validator (ak:4–6 "a minting script that needs to ensure the destination of its tokens can only be instances of a specific spending script"; ak:176–178 wrapper doc), while the apply family serves the dependent **minting** policy (ak:25–27). The locked surface sanctions only `SPENDING CONTEXT` (ABA-20 table row 1), so spending is the expressible purpose; the dropped minting-dependent alternative is recorded in the artifact (abas:18–21) and in LIMITATIONS.md:14–15, exactly the rubric's "dual-purpose … other recorded as a gap" case — and the recording is honest and complete. Header `purpose: spending` (abas:8) agrees with SOURCE.md's adabasic section and with all four sibling-language sections. Unit-consistent subject choice per ABA-23 (controller reconciles; see "not checked").

Posture: ABA-22's ladder was taken at the correct rung. Rung (a) expressible-subset is empty — the hash-equality check (no blake2b_224, no byte forms), the caller callbacks (no FUNCTION/higher-order), and the record destructuring (no generics, no typed redeemer access) are all ABA-20 gaps, so no policy leg survives. Accepting would authorize spends with unverified parameter bindings, which the source's own `expect` explicitly fails — rung (b) fail-closed applies, and "When the whole policy is inexpressible, reject-all is a permitted posture" (ABA-22; DO precedent CU-017, and the accepted CU-084 single-`REJECT` shape from the same repo). LIMITATIONS.md:9 states the required net acceptance relation with the correct direction: "strictly stronger (source accepts when the hash expects pass and the delegated validator returns true)" — the artifact's acceptance set (∅) is a strict subset of the source's. ABA-24(3) parameter relocation is inapplicable and the gap is recorded in substance: there is no datum schema to host a relocated `hashed_parameter` (source datum-agnostic, LIMITATIONS.md:16), in-file `TYPE` is pre-lock only (ABA-20), and ABA-03's DON'T forbids importing a module no schema provides — no CONST/placeholder spelling was invented, as ABA-24(3)/FAM-2 require.

### 2. Surface legality (blocking) — PASS, no findings

Every construct checked against the primary authorities this review (fixture sha re-verified: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matching the style guide's claim; Phase 8 texts grepped from the HTML itself; drift gate `python3 scripts/test/family/check_locked_fc01_sources.py` → `locked FC01 sources match the Phase 8 authority`, exit 0):

- Apostrophe comment blocks (abas:1–12, 14–21, 29–52): LD-A3, grepped from `PHASE8-DESIGN-ACTIONS.html`: "AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected." Fixture comment form at `family_vesting_claim.abas:9`.
- `CONTRACT FamilyParameterValidation` … `END CONTRACT` skeleton, order CONTRACT → TARGET → validator (ABA-01; fixture :1,15). One contract per file. No wrapper boilerplate.
- `TARGET PlutusV3` (abas:24): fixture :2; Phase 8 HTML contains the locked exemplar "AdaBasic LOCKED CONTRACT FamilyVestingClaim TARGET PlutusV3 …" (grepped). The pre-lock dotted spelling `Cardano.PlutusV3` is the ABA-03 DON'T (attested pre-lock at `examples/family/contracts/FC00-always-accept/adabasic/port.abas:2`, read this review). The route rejection is caused by exactly this sanctioned locked spelling (§6).
- `USES` omitted: permitted — ABA-01 marks `USES`* optional; the source carries no datum schema and is datum-agnostic; ABA-03's DON'T forbids importing a module no schema provides; CU-084 (same repo, accepted pilot-r1) has the identical omission.
- `VALIDATOR Wrapper` + `    SPENDING CONTEXT Ctx` (abas:26–27): fixture :5–6; LD-A3 text grepped: "SPENDING CONTEXT Ctx binds the one raw ScriptContext argument and requires ScriptInfo constructor 1." ABA-04 ✓; PascalCase role name per ABA-17 ✓. The pre-lock boundary forms (`VALIDATOR … SPENDING`, `CONTEXT … AS SCRIPTCONTEXT`, `WITH …`) are correctly absent.
- `    REJECT "parameter binding cannot be verified on this surface"` (abas:53): statement form sanctioned by the LD-A4 supplemental example — grep of the HTML returned `REJECT "refund is unavailable"` and `REJECT "unsupported redeemer"` verbatim; pre-lock corroboration `FC05-vault-claim-cancel/adabasic/port.abas:25` `REJECT "unknown vault action"` (read this review). Quoted-message form per ABA-06; no numeric code, no `REQUIRE … ELSE`. ABA-22 reject-all posture ✓.
- ABA-05 ✓: the single REJECT terminates the only path explicitly; no fall-off, no empty body. ABA-19 ✓: one surface throughout — no `WITH`, no `MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no `TYPE`/`CONST`/`FUNCTION`, no dotted TARGET, no sibling-language syntax.
- No invented syntax; no cross-language leakage. Aiken identifiers (`blake2b_224`, `wrapper_2`, `SELECT CASE REDEEMER` mentioned as the gap description, apply-family names) appear only as prose inside apostrophe comments describing the source and the gaps — the ABA-20 traceability idiom, sanctioned in the accepted CU-084 artifact (its pilot-r1 review, §2, read this review).
- No fabrication (A7): no hash literal, no identity, no datum, no pseudo-imports, no embedded UPLC, no redeemer CASE names invented (a `SELECT CASE` ladder would have required fabricating typed variants the generic source redeemer does not name — ABA-12's DON'T — so the bare unconditional REJECT is the legal shape).
- Mechanical hygiene (ran this review): no tabs, no trailing whitespace, ASCII/LF, statements at exactly four-space indent, keywords UPPERCASE, file ends `END CONTRACT` + newline. Only line 6 (the 64-hex `source-sha256` provenance line) exceeds 80 chars (81) — the style guide sets no column limit; same trivial observation as the CU-084 review (finding F4).

A3 judged by sanction, not by route acceptance, per the ask: the forms are fixture/authority-sanctioned, and the nonzero exit is the expected pre-lock evidence (A6), not a defect.

### 3. Idiomaticity (quality) — PASS, no findings

Reads like the locked fixture's skeleton and matches the campaign idiom already accepted for wholly-inexpressible policies: CU-084 `.abas:17–53` (same repo, same library shape: owed-policy prose → capability-gap prose → posture rationale → one REJECT) and CU-017 `.abas:41–65` (ABA-22's DO ladder); CU-029/CU-032 bare-REJECT precedent cited by the CU-084 review. Naming per ABA-17: `FamilyParameterValidation` (Family+Phrase PascalCase, fixture's `FamilyVestingClaim` shape), `Wrapper` (PascalCase role name taken from the source's own `wrapper` family), `Ctx`. Layout per ABA-18: apostrophe comments, four-space body indent, one statement per line. Rationale comments per ABA-10's spirit: the owed policy is stated before the posture, so the REJECT is explained, not bare. Bare `REJECT` without `SELECT CASE REDEEMER` is correct here: the source defines no nameable redeemer variants (the outer redeemer is a generic record consumed by an unrepresentable callback), so ABA-12's totality discipline has nothing to select over.

### 4. Honesty (blocking) — PASS, no findings

Every testable claim in SOURCE.md and LIMITATIONS.md (adabasic sections) and in the artifact comments was audited against reality; none credited as proof:

- SOURCE.md:19–21 (adabasic): artifact path ✓ (exists, sha matches); "The source is a library with no validator" ✓ (declaration grep, §1); "per ABA-23 the row subject rendered is the wrapper family's on-chain duty … as a fail-closed VALIDATOR Wrapper under SPENDING CONTEXT Ctx with full subject-choice disclosure" ✓ (abas:23–53); "the apply_* derivation family is dropped as off-chain codegen per the W1 row note" — the row note exists and says "off-chain codegen not translated" (`waves/W1-selection.md:61`, read this review); the reading that this classifies the whole apply family is loose (see F2) but the quotation itself is accurate and the drop is independently grounded in recorded inexpressibility (LIMITATIONS.md:11). "Provenance verified by lane: yes" — independently re-verified this review (both sha256s).
- LIMITATIONS.md:9–17 — each inexpressibility claim checked against the ABA-20 table and the authorities: no hash builtin/crypto predicates pre-lock ✓ (ABA-20 "Crypto predicates … Pre-lock only"); no byte-array literal/concat/integer_to_bytearray spelling ✓ (ABA-20 "Constants and any key-hash/bytestring literal spelling … Open decision, FAM-2"; FAM-2 text grepped from the Phase 8 HTML: "The exact AdaBasic and Karda constant-literal spellings remain open decisions"); no functions/higher-order callbacks ✓ (ABA-20 "Functions (FUNCTION … END FUNCTION), PARAMETER, LET … Gap"); no generics/record-typed redeemer access beyond bare `SELECT CASE REDEEMER` ✓ (ABA-20 rows "In-file type declarations … Pre-lock only" and "Redeemer binding beyond LD-A4's bare REDEEMER … unattested"); net relation "strictly stronger" ✓ (direction correct, §1); "No USES/DIM … CU-084 same-repo precedent" ✓ (CU-084 `.abas` read this review: no USES/DIM; its pilot-r1 review ACCEPTED that shape).
- LIMITATIONS.md:17,19: the lane discloses it ran no parser (work-order prohibition) and left the route to the controller — consistent with VERIFICATION.md being controller-run. Honest disclosure, not fake verification. The lane-uncertainty disclosures (purpose token as a disclosed decision; lane-id tension with ABA-24; sibling reconciliation left to the controller) are all accurate against what I verified.
- Artifact comments (abas:14–21, 29–52): every descriptive claim line-checked against the source (§1 table and spot-checks) — accurate, including the subtle ones: the version byte precedes the prefix (ak:47–48: `integer_to_bytearray(...) |> bytearray.concat(prefix)` = version ‖ prefix), the header separates parameters (ak:107,126,141,143), the final digest is blake2b_224 over the whole concatenation (ak:80,96,110,130,147,167), and the expect-based fail semantics (ak:186 etc.).
- No overstatement anywhere: artifact and LIMITATIONS both label the body fail-closed and state the net relation; no semantic-equivalence claim is made. VERIFICATION.md adabasic data matches my independent reproduction byte-for-byte (§6). No fake verification data.

### 5. License/provenance (blocking) — PASS, no findings

Header block (abas:1–12) carries every field the ask requires: row id (`corpus-row: CC-0086` — matches `manifest/contracts.jsonl` ID CC-0086, "Parameter validation", canonical use case "Parameterized validator"), repo `Anastasia-Labs/aiken-design-patterns`, pin `dab059406035ed30a9464211822b1e5520d21cfc` (full 40-hex; the local snapshot dir `dab059406035` matches the prefix; manifest `contract-source-map.jsonl` maps CC-0086 → GH-0004 = that repo, read this review), path `lib/aiken-design-patterns/parameter-validation.ak` (the actual file location), source sha256 (matches my `shasum` of the pinned file), license MIT, base commit `2c2700dcc…` (matches the campaign pin and SOURCE.md:11), date `2026-09-22`, lane `w1-cc-0086-adabasic`, unit-id. SOURCE.md rows 3–12 carry the same set. `reviewer: queued` (abas:12) is correct: first review round, and per ABA-24(1) lanes write `queued` and only the controller fills it after ACCEPT.

License: MIT verified against the pinned snapshot's own `LICENSE` and the corpus mirror (`licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE`): "MIT License / Copyright (c) 2024 Anastasia Labs" (both read this review). No GPL/AGPL concern (A8 ✓). W1-selection.md:61 records MIT for the row ✓.

Lowercase key spellings (`unit-id:`, `base-commit:`, `date:`, `lane:`) vs ABA-02's illustrative Title-Case list: not a finding — ABA-02 states the keys are "campaign metadata convention … not language syntax", the spelling is uniform across all 34 campaign .abas artifacts (surveyed this review: 10 pilot + 24 W1), and the CU-084 pilot-r1 ACCEPT review ruled the same way. Header `date: 2026-09-22` vs SOURCE.md "Translation date: 2026-09-23": uniform across all 34 artifacts (surveyed) — the header carries the lane work date, SOURCE.md the controller's assembly date (the W1 authoring commit `6697c680e` landed 2026-09-23 13:03 +0900, `git log` this review). Observation F3, not a defect. Lane id format: observation F1 below (controller reconciliation).

### 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (adabasic section, :9–14) records: command `dune exec adabasic -- parse <artifact>` (executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.abas:24:1: [ABAS-E2101] TARGET requires a dotted target name`; file header carries date 2026-09-23 and the surface-baseline pin (A5 ✓).

Reproduced this review, from `/Users/angerman/Projects/zw3rk/cabol`, exactly as the ask names it:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.abas:24:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic; abas:24 is `TARGET PlutusV3` — the locked spelling (fixture :2; Phase 8 HTML exemplar). Binary-freshness chain established (no build run, per the ask): `src/adabasic` last changed 2026-09-13 14:35 +0900 (`git log -3 -- src/adabasic`), binary mtime Sep 13 23:07, base pin `2c2700dcc` dated 2026-09-18 — no parser source change between build and pin, so the binary represents the base-commit route. The executable was present and did not report staleness (nothing to record under the ask's stale-binary rule).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned (§2, verified against fixture/Phase 8 HTML/style rules, not merely cited); (b) the parse failure is reproduced and logged, and it stems from the sanctioned `TARGET PlutusV3` spelling that the pre-lock route rejects in favor of the ABA-03-DON'T dotted form — never a reason to weaken the artifact. The artifact is recordable as `accepted-pending-route`.

## Findings (all non-blocking observations; none affects the verdict)

- **F1 — lane-id format vs ABA-24(2).** Header reads `lane: w1-cc-0086-adabasic` (abas:11); ABA-24(2) prescribes unit-based `wave-<unit-slug>-adabasic` "matching coverage.jsonl" and retires CC-row-based ids. Surveyed this review: all 24 W1 .abas artifacts carry `w1-cc-NNNN-adabasic` (uniform, controller work-order-provided per LIMITATIONS.md:19), as the 10 pilot artifacts carried `pilot-cc-NNNN-adabasic` (accepted). coverage.jsonl is a forbidden ledger for this review, so the matching clause is unverifiable here. Controller reconciliation item, not an artifact defect.
- **F2 — row-note reading.** abas:18–21 and LIMITATIONS.md:14 say the apply family is "classed as off-chain codegen by the campaign row note". W1-selection.md:61 does say "off-chain codegen not translated", but its first clause ("CBOR bytearray prefix/postfix checks map to exposed UPLC byte builtins") and the pascard/cabol sections of LIMITATIONS.md (:73, :27) read the exclusion narrowly (the doc :29–32 dummy-instance prefix generation), while the apply family's on-chain use is the dependent minting policy (ak:25–27). For adabasic the drop is over-determined — LIMITATIONS.md:11 independently records the byte-literal/concat/hash inexpressibility, and only `SPENDING CONTEXT` is sanctioned, so no minting-policy consumer could be written anyway. Flagged so the controller reconciles the unit's row-note story across languages; the disclosure here is honest (the sentence itself names the minting-policy use), not a class-4 defect.
- **F3 — header date.** `date: 2026-09-22` (abas:10) vs SOURCE.md "Translation date: 2026-09-23" and W1 commit 2026-09-23: uniform across all 34 artifacts (work-date vs assembly-date convention); noted for the record.
- **F4 — line length.** abas:6 is 81 chars (the 64-hex source-sha256 line cannot be shorter; no column limit in the style guide). Trivial; same observation as the CU-084 review.
- **F5 — single REJECT message.** One message covers the hash-check, callback, and destructuring mass; ABA-22's "one message per inexpressible leg" wording applies to the redeemer-ladder case (CU-017). With no typed variants to ladder over, the single unconditional REJECT matches the accepted CU-084 precedent for whole-policy inexpressibility. No action.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `4000232d…1134` (matches ask); on the pinned source `.ak` → `5bfa97d4…1d2b` (matches ask/record).
2. Full reads: source `.ak` (300 lines), artifact (55 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md` (ABA-01…ABA-24 incl. v1.1), locked fixture, CU-084/CU-017 `.abas` precedents, CU-084 pilot-r1 REVIEW.md, FC00/FC05 adabasic ports, W1-selection.md row 6.
3. Declaration inventory of the source via `grep -n` (no `validator` entry; full top-level list).
4. Locked fixture `shasum -a 256` → `964b9604…49d9` (matches the style guide's pin).
5. Phase 8 authority greps (`PHASE8-DESIGN-ACTIONS.html`, tag-stripped): `REJECT "refund is unavailable"` / `REJECT "unsupported redeemer"` / "comments start with apostrophe or REM" / "constant-literal spellings remain open" / "SPENDING CONTEXT Ctx binds" / "TARGET PlutusV3" / "SELECT CASE REDEEMER" / "never hashes a label to invent an identity" / "The compiler never manufactures a branch" — all FOUND with context.
6. Drift gate: `python3 scripts/test/family/check_locked_fc01_sources.py` → "locked FC01 sources match the Phase 8 authority", exit 0.
7. Parse gate (the ask's exact command): `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.abas` → exit 1, diagnostic byte-identical to VERIFICATION.md:14.
8. Binary-freshness chain: `git log` dates for `2c2700dcc` (2026-09-18), `src/adabasic` (last 2026-09-13 14:35), binary mtime (Sep 13 23:07), HEAD `6697c680e` (2026-09-23).
9. Corpus manifests (read-only): `manifest/contracts.jsonl` CC-0086 row (title/category/"Script purpose: Mixed"); `manifest/contract-source-map.jsonl` CC-0086 → GH-0004; `repositories.jsonl` GH-0004 row includes CC-0086; MIT LICENSE read in both the snapshot and the `licenses/` mirror.
10. Campaign-wide surveys: lane ids (24/24 `w1-cc-*`, 10/10 `pilot-cc-*`), header dates (34/34 `2026-09-22`).
11. Mechanical hygiene of the artifact: tab/trailing-space/CRLF/charset greps + `file`, indent survey, `xxd` tail (ends `END CONTRACT\n`).
12. No writes outside this dossier; no `dune build`/`make`; no corpus code executed; no ledger touched.

## Not checked (explicitly)

- Campaign ledgers (`units.jsonl`, `coverage.jsonl`, `catalogue-map.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `STATUS.md`) — forbidden by the ask; consequently the ABA-24(2) "matching coverage.jsonl" clause and the units.jsonl row data are unverified here (controller-side).
- No `dune build`/`make` (forbidden); the existing binary was used with the freshness chain in check 8.
- Upstream GitHub fetch of repo/commit not performed (no network); the pin is verified against the corpus snapshot, the ask's record, and the file hash.
- Sibling-language artifacts (cabol/cardalog/karda/pascard) not audited — out of scope for this per-artifact review; their LIMITATIONS text was used only as unit context for F2. ABA-23 cross-language subject consistency is controller-reconciled (SOURCE.md shows all five lanes on the wrapper/spending subject; postures differ per each language's own posture rules).
- `reviews/w1-r1/CU-086-parameter-validation-cabol/` contained no REVIEW.md at review time (empty directory) — no sibling verdict existed to read, and none was sought for this verdict.
- Translator self-report: not in the repo, not requested, not reconstructed (bias control).
