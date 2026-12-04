# Senior review (pilot round 1) — CU-084-transaction-level-minting × karda

**VERDICT: ACCEPT** — record as **accepted-pending-route** — **a6_confirmed: true**.
Zero *blocking* findings in all six rubric classes; nine non-blocking
findings/observations (§7, N-1…N-9) recorded for the controller, none of which
requires an artifact change. Two of them (N-1, N-2) are campaign-disposition
items the controller must settle, and one (N-8) is an explicitly *unverified*
semantic assumption that I could not test at the base commit. The artifact stands
as-is at sha256
`1979796f73fed558014e049d10dbf85134263ddc18eecd5e99754ae71b983b30`.

The one-sentence case: the source of record is a **library module with no
validator, no datum, no redeemer and no identity literal**, its only expressible
policy fragment on the locked Karda surface is `validate_mint_minimal`'s
non-emptiness condition, and the artifact renders exactly that fragment in
authority-sanctioned locked-surface q while recording every unexpressible part
with source-line citations — and the equivalence argument it uses to justify the
rendering (`!dict.is_empty` ⟺ "at least one non-zero quantity") is **correct**,
which I verified independently against the Aiken stdlib's documented `Value`
invariant (§1.3, N-4). Inventing the fixture's four-part skeleton instead would
have fabricated an entry and a required-Just datum the source does not have
(A7, KRD-14, KRD-15 items 2/3).

**Read this before recording the coverage row (N-1):** unlike the sibling karda
artifacts, no route upgrade will ever give this file an entry. The
`accepted-pending-route` label is literally true only for the line-1 syntax
rejection; the entry-less shape is permanent under the locked surface as
currently specified. The coverage row must not be read as "CU-084 minting rung
covered in karda" (N-9).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.karda` — 61 lines / 3195 bytes (`wc -lc`), pure printable ASCII, no tabs/CR/trailing whitespace, terminating newline, sha256 `1979796f73fed558014e049d10dbf85134263ddc18eecd5e99754ae71b983b30` = the hash the ask names (my `shasum -a 256`, check 2). Landed in commit `be17e1b92` (pilot authoring); `git status --porcelain` on the unit directory is empty (check 3) — the artifact is unmodified since it was committed.
- **Corpus source of record (read in full, 47 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/tx-level-minter.ak` — sha256 `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2` = the expected value in the ask, in the artifact header (line 6), in `SOURCE.md:9`, and in corpus manifest row `CF-0001803` (checks 2, 12). Read and hashed only; **no corpus code executed**.
- **Corroborating corpus reads (same pinned snapshot, read-only):** `validators/examples/tx-level-minter.ak` (85 lines — the real spend+mint validator that *calls* the library; shows `mint: tx.mint` at :47) and `lib/tests/tx-level-minter.ak` (71 lines — upstream tests). Both surfaced an upstream inconsistency recorded at N-7. `aiken.toml` of the snapshot (license `MIT`, stdlib dependency `v3.1.0`) and the snapshot's `LICENSE` file ("MIT License / Copyright (c) 2024 Anastasia Labs"). Aiken stdlib `lib/cardano/assets.ak` as vendored under two *other* corpus repositories (v2.1.0 and v2.2.0) for the `Value` no-zero-quantity invariant (N-4).
- **Companions audited, none credited as proof:** `SOURCE.md` (44 lines), `LIMITATIONS.md` (77 lines; karda section = lines 48-62), `VERIFICATION.md` (43 lines; karda section = lines 30-35) — all read in full this session. Per the ask's bias control the translator's self-report is not in the repo; I did not request or reconstruct it. Every claim in the controller-assembled companions was treated as an assertion to test; §5 lists the tests and their outcomes.
- **Style authorities read:** `REVIEW-RUBRIC.md` (in full), `sections/karda.md` (KRD-01…KRD-15 + Verification note, in full), locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` (16 lines, sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = the value `sections/karda.md:5` claims, check 2), Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = the `454ed2ab…f9bf4` value `sections/karda.md:8` claims, check 2; cited regions 178-217, 425-451, 860-1004, 1195-1291 read this session), pre-lock canonical examples `FC03-multisig-threshold/karda/port.karda` (read in full — the threshold-reduction idiom KRD-08 cites), `HARNESS.md:40-79` (surface-baseline caveat + baseline route evidence), plan `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:266-301` (A1-A12), `waves/W0-pilot-selection.md:25-72` (rung classification).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh, fresh context. Reviewer date **2026-09-22** per the campaign record in the ask; this review session executed on 2026-09-23 (host session date) and all commands were run live in it.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present in this repo (`git cat-file -t` → `commit`; `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`), and equal to the `base-commit` in artifact header line 9. HEAD at review time: `be17e1b922700e86446c72d18dab1e38dbaa5990`. Branch `integration/corpus-idiomatic-translation-20260917`; not switched.
- Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6, L-5). No earlier review round exists for this artifact, so `reviewer: queued` in the header is the correct spelling (class 5).
- **Writes:** only this dossier directory (`…/reviews/pilot-r1/CU-084-transaction-level-minting-karda/`): `REVIEW.md` and `SHA256SUMS`. **No campaign ledger was read, created, modified or staged.** A `find` for `catalogue-map.jsonl` and an `ls` revealed that the ledgers live at `corpus-idiomatic/cardano-2026-08-29/` (repo root, not under `examples/`); I list that disclosure here for completeness — I saw the *filenames* only (`campaign.lock.json`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`, `units.jsonl`, `staging`) and read no ledger contents. No write to `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface migration dossier, or `lode/language-family/locked-surface-migration-2026-09-14/`. The artifact and everything under `examples/corpus-idiomatic/` is unmodified. **No `dune build`, no `make`** — the pre-existing installed binary `_build/install/default/bin/karda` (symlink → `../../../default/src/karda/karda_main.exe`, dated Sep 13 23:43, present before this review) was used, and I verified it is not stale (§6). Corpus read + hashed, never executed. No ephemeral files written outside the dossier.
- Sibling reviewer dossiers read for campaign-norm calibration only (they are reviewer output, not translator self-report): `reviews/pilot-r1/CU-019-…-karda/{REVIEW.md,SHA256SUMS}` (format + the `0b`-collapse precedent) and the verdict header lines of the five existing `*karda*` dossiers. My verdict is derived from the artifact, source, authorities and rubric, not from them.

---

## 1. Class 1 — Fidelity: **PASS** (no blocking finding)

### 1.1 What the source actually is

`tx-level-minter.ak` (47 lines) is a `lib/` **module of two public functions**, not a
validator. I read it in full. It contains **no `validator` block, no `spend`/`mint`
handler, no datum type, no redeemer type, and no identity literal** — verified by
full read, and corroborated structurally: it is the only pilot unit whose source of
record is a `lib/` path (all nine other pilot units point at `validators/…`,
`examples/smart_contracts/…`, `src/Plutus/Contracts/…` or `contracts/…` — check 14).

- `validate_mint(mint_script_hash: PolicyId, mint: Value, redeemers: Pairs<ScriptPurpose, Redeemer>, mint_redeemer_index: Int, mint_validator: fn(Redeemer, Dict<AssetName, Int>) -> Bool) -> Bool` — ak:24-30. Body: `let mint_purpose = Mint(mint_script_hash)` (ak:31); `expect Some(rdmr_pair) = redeemers |> list.at(mint_redeemer_index)` (ak:33); `expect rdmr_pair.1st == mint_purpose` (ak:35); `let tokens = mint |> assets.tokens(mint_script_hash)` (ak:37); `mint_validator(rdmr_pair.2nd, tokens)` (ak:39).
- `validate_mint_minimal(mint_script_hash: PolicyId, mint: Value) -> Bool` — ak:45. Body: `!(mint |> assets.tokens(mint_script_hash) |> dict.is_empty)` (ak:46).
- Doc: "Function primarily meant to be used in your spending validator" (ak:18 — verbatim, checked); "A minimal version of `validate_mint`, where the only validation is presence of at least one minting/burning action with the given policy ID" (ak:42-44); "a non-zero amount of its asset … getting minted/burnt" (ak:6-7); "executed a single time for a given transaction" (ak:10-11); `use` imports at ak:13-16.

### 1.2 Element-by-element traceability (A2)

Every policy-bearing element of the source is either translated or recorded. I
checked each against the artifact text and the karda section of `LIMITATIONS.md`
(lines 48-62):

| Source element | Disposition | Evidence |
|---|---|---|
| `use` imports ak:13-16; `pub` visibility | recorded, no counterpart | LIMITATIONS.md:58 |
| Aiken parameter types (`PolicyId`, `Value`, `Pairs<…>`, `Dict<AssetName,Int>`) | recorded — karda params untyped | LIMITATIONS.md:57 |
| `mint_validator` higher-order callback ak:29, called ak:39 | recorded — contract-in-comments | artifact:40-48; LIMITATIONS.md:52 |
| `Mint(mint_script_hash)` ScriptPurpose construction ak:31 | recorded — no purpose-value form | artifact:41-42; LIMITATIONS.md:52 |
| `list.at(mint_redeemer_index)` + `expect Some` ak:33 | recorded — no positional indexing with expect-failure | artifact:41-42; LIMITATIONS.md:52 |
| `rdmr_pair.1st == mint_purpose` ak:35 | recorded — no pair projection | artifact:42-43; LIMITATIONS.md:52 |
| `assets.tokens(mint_script_hash)` ak:37 | recorded — no Value→token-map traversal | artifact:35-38; LIMITATIONS.md:55 |
| `validate_mint_minimal` signature ak:45 | **translated**, signature collapsed `(mint_script_hash; mint)` → `[amounts]`, recorded | artifact:57; LIMITATIONS.md:55 |
| `!(… |> dict.is_empty)` ak:46 | **translated** as `movedCount:+/0<>amounts; mintedOrBurnt:movedCount>=1` | artifact:58-59; LIMITATIONS.md:56 |
| single-execution guarantee ak:2-3, 10-11 | recorded — redeemer-mechanism property, no enforceable form | artifact:14-20; LIMITATIONS.md:59 |
| `tx.mint` / `tx.redeemers` origin of the parameters | recorded — no sanctioned TxInfo view | artifact:35-38; LIMITATIONS.md:54 |

Nothing policy-bearing is silently dropped. **No literal was altered or invented**
(A7): the source contains no numeric literal, no hash, no signer, no deadline, and
the artifact contains none either — its only literals are `0` and `1` in the
comparison mask and threshold, which come from `dict.is_empty`'s negation
semantics, not from the source's data. `grep -n '%'` on the artifact returns
nothing, so no expected-answer table, no host-language code, no embedded UPLC, and
no pseudo-import (there is no `imports:` line at all — see §2.3).

### 1.3 The one substantive semantic claim — verified TRUE (N-4)

The artifact argues (artifact:52-56) that "`!dict.is_empty`" and "at least one
non-zero quantity" coincide because "burnt quantities are negative, and a token map
holds no zero-quantity entries". That is the load-bearing step of the whole
translation, so I tested it rather than crediting it:

- Aiken stdlib `lib/cardano/assets.ak` documents the type invariant explicitly: *"This type maintain some invariants by construction; in particular, a `Value` will never contain a zero quantity of a particular token."* — v2.1.0 lines 32-38 and byte-identical v2.2.0 lines 32-39 (`pub opaque type Value { inner: Dict<PolicyId, Dict<AssetName, Int>> }`).
- `pub fn tokens(self: Value, policy_id: PolicyId) -> Dict<AssetName, Int> { self.inner |> dict.get(policy_id) |> option.or_else(dict.empty) }` — v2.1.0:538-542 = v2.2.0:538-542. So an absent policy yields `dict.empty`.
- Therefore `!is_empty(tokens)` ⟺ the policy key exists with ≥1 entry ⟺ (given the invariant) ≥1 non-zero quantity. The artifact's `+/0<>amounts >= 1` is **exactly equivalent**, and the empty case rejects on both sides (source: `!is_empty(empty)` = `!True`… i.e. `is_empty` → `!True` → `False`; artifact: `0 >= 1` → false). Direction of the branch is preserved, not inverted.

**Provenance limit, stated honestly:** the pinned snapshot depends on stdlib
**v3.1.0** (snapshot `aiken.toml`), which is **not vendored anywhere in the
corpus** (no `build/` directory under the snapshot). I verified against the v2.1.0
and v2.2.0 copies vendored under `repositories/WingRiders/parsing-education/…` and
`repositories/HarmonicLabs/the-cardano-masterpiece/…`. The invariant text and the
`tokens` body are identical across those two versions, which is strong but not
version-exact evidence.

### 1.4 Purpose (A9) — not swapped

Header `purpose: spending` (artifact:8). The corpus catalogue row says otherwise:
`contracts.jsonl` ID `CC-0084` → `"Script purpose": "Minting"`, `"Category": "Token
/ policy pattern"`, `"Description": "Uses a minting policy as a transaction
coordination point."`; and the campaign's own rung classification is `minting`
(`W0-pilot-selection.md:31`, `:61`). I record the divergence (N-6) but do **not**
treat it as blocking, because:

1. No purpose was *swapped*: the artifact renders no validator at all, so no minting policy was re-presented as a spending validator. The rubric's fidelity clause is about swaps.
2. The stated token is a defensible reading of the **file** (as opposed to the pattern): both exports are documented spending-validator helpers (ak:18, verified verbatim; ak:42-44 makes `validate_mint_minimal` "a minimal version of `validate_mint`"), and the minting endpoint's *body* is the `mint_validator` callback parameter (ak:29), which is not in this file. The artifact says exactly this at lines 20-24.
3. The rubric instructs "judge the recording, not the gap", and the recording is explicit and asks for reconciliation: LIMITATIONS.md:51 names the catalogue's `Minting` label and the sibling-lane disagreement (adabasic/pascard/cabol `spending`, cardalog `minting+spending` — I verified all four in `SOURCE.md:18,30,36,42`) and routes it to the controller at T-17.

A9's operative requirement — "purpose is stated in the header" — is met.

---

## 2. Class 2 — Surface legality: **PASS** (no blocking finding)

### 2.1 Every form the artifact uses, with its sanction

| # | Form (artifact line) | Sanction |
|---|---|---|
| 1 | `/` slash comment at line start (1-56) | KRD-02; authority 983-987 ("A slash starts a comment at the beginning of a line"); fixture:1 |
| 2 | bare `/` empty comment line (25) | same rule; not a distinct construct |
| 3 | top-level `name:expr;` binding (57) | fixture:2,3,10,16; authority 1266-1267 |
| 4 | lambda `{[amounts] … };` (57-61) | fixture:3-7; authority 909-914, 916-924, 926-928; KRD-15 preamble ("q bindings/lambdas/application") |
| 5 | `;`-sequenced statements in the body (58-59) | fixture:4-6; authority 1267 ("semicolon sequencing") |
| 6 | `+/` sum reduction (58) | authority 879-881 (`total:+/amounts;`); KRD-08 |
| 7 | `0<>amounts` each-wise comparison mask (58) | see §2.2 — sanctioned as a class; generalization disclosed by the lane |
| 8 | `movedCount>=1` (59) | fixture:5 (`>=`); `FC03-…/karda/port.karda:32` (`enough: count >= 2`) |
| 9 | bare Boolean binding as lambda tail (60) | KRD-04 (Boolean result required; authority 939-941 "statically rejects a policy function with a non-Boolean result"); KRD-11 (lowercase boolean legs) |
| 10 | ` };` closing with leading space (61) | byte-identical to fixture:7 |
| 11 | lowerCamelCase `validateMintMinimal`, `movedCount`, `mintedOrBurnt` | KRD-11; fixture:3,10; `FC03:30-32` |

**No invented syntax, no cross-language leakage.** Verified mechanically: the file
is pure printable ASCII (`LC_ALL=C grep -n '[^ -~]'` → no match), so no glyph or
Unicode syntax (KRD-13); `grep -n '%'` → no match, so no percent comment
(KRD-02 / authority 1208-1209 "Karda … does not treat percent as a comment"); no
`if/then/else`, no `validator … { … }` block form, no `select … by … from` /
`join` / `align` / `lookup[…]` / `covers` / `0v` / `Payout[row]` dossier algebra,
no `SIGNER-COUNT n OF …` vector-leg route, no pre-lock `plutus: v3` / `ctx:
ScriptContext` preamble, no `s: Spending $ ctx`script` boundary narrowing, no
dot-path field access (`datum.beneficiary`), no `cast` / `constrTag` / `unwrapJust`
library code inside a policy body (KRD-04), no `tx`validity`from` mis-nesting, no
identity literal (KRD-12), no embedded UPLC and no pseudo-import (A7).

### 2.2 The `<>` ruling (the lane explicitly asked for it — N-3)

LIMITATIONS.md:56 and the lane-uncertainties note (:62) concede that the authority
attests only `0<amounts` and ask whether "vectorized `0<>`" survives a narrow
reading of "comparisons". **I rule it sanctioned**, on evidence:

- The authority sanctions *comparison* as a class, not one operator: "The policy uses q lambdas, bracket application, symbol-key dictionary indexing, membership, **comparison**, semicolon sequencing, and the Boolean atom `1b`" (authority:428-429). KRD-15's preamble likewise lists "comparisons" among the sanctioned forms.
- **Decisive:** the locked fixture itself uses `>=` (fixture:5), which is *not* the operator in the LD-K1 supplemental fragment (`&/0<amounts`, authority:881). If only the attested operator were legal, the locked fixture would be illegal. So comparisons are sanctioned as a class.
- `0<>amounts` has exactly the shape the authority attests — `<scalar> <cmp> <vector>` reduced by a K reduction (authority:879-881; KRD-08) — and `+/`-over-a-boolean-mask is the canonical count idiom the karda IR itself names: `(** [Sum (Bool_to_int_each mask)] *) let as_count_of` (`src/karda/array_live_impl.ml:488-496`).
- Corroboration only (not sanction): `<>` is in karda's own operator token set — `let operator_token s = List.mem s [ "="; "<>"; "<"; ">"; "<="; ">=" ]` (`src/karda/surface.ml:417`). I note honestly that this line sits in the **pre-lock line-scanner** layer (the surrounding keyword list contains the retired `SIGNER-COUNT`/`THRESHOLD`/`TABLE`/`SCHEMA` vocabulary KRD-13 forbids), so it shows `<>` is not foreign to karda but does not attest it on the locked surface.

The lane disclosed the generalization instead of smuggling it. That is the
behaviour KRD-15 asks for, and it is why this is a ruling rather than a finding.

### 2.3 The structural deviation: no `imports:`, no combinator, no export

The artifact has **one of the fixture's four locked parts** (KRD-03): the named
pure policy lambda. It omits `imports:`, the `spendingValidator[…]` application
and the `exportValidator[…;…]` registration. This is the artifact's central
deviation and I judged it **non-blocking**, for these reasons:

1. **It is forced, not lazy.** KRD-15 item 2: "only `spendingValidator` has a locked contract; no minting/certifying/rewarding/voting/proposing combinators are sanctioned". KRD-15 item 3: "Datum-less spending: the locked combinator always fixes a required-Just datum type … a no-datum spending validator is unattested". The source has no entry and no datum, so *no* sanctioned entry form exists for it. KRD-15's instruction for exactly that case is "record it in `LIMITATIONS.md` and translate the expressible subset faithfully (plan §3, checklist A2)" — which is what happened (LIMITATIONS.md:50, artifact:26-32).
2. **The alternative is fabrication.** Writing `imports:`PlutusV3`TxLevelMinterDatumV1;` + `spendingValidator[TxLevelMinterDatumV1.X; …]` + `exportValidator` would invent (a) an entry the source does not declare, (b) a required-Just datum type with no source field, and (c) a module that cannot exist. That trips A7 ("no fabrication … no pseudo-`import` of nonexistent modules") and KRD-14 ("DON'T redeclare datum shapes inline"), and would add a real failure mode absent from the source (a Nothing/malformed datum would reject). Class 4 is the rubric's `REJECT` class; the chosen deviation is strictly safer.
3. **The class-2 test is on forms used, not forms omitted.** Rubric class 2: "any construct **not sanctioned** by the locked fixture/authority/style guide → REVISE". I found no unsanctioned construct (§2.1). I could not find any rule that *requires* a `module` declaration or an export in a file whose source has neither; asserting one would be inventing a requirement, and rubric §5 forbids demanding an artifact be reshaped to satisfy a route.
4. **KRD-01's own escape clause is satisfied.** KRD-01 ends: "Cite the chosen layer in the artifact header." The artifact does: "translated onto the locked Karda surface" (artifact:15). It does not mix layers — no percent header on a locked body, no pre-lock preamble.
5. **The campaign's own convention corroborates the distinction.** CU-019 karda kept the skeleton because its source *has* a real `spend` handler and a real `FactoryDatum` (`imports:`PlutusV3`FactoryDatumV1;` at its line 40, `exportValidator` at :75) and collapsed only the body; CU-029 karda kept it because its source has a real policy value (`receiver`) to relocate into an invented-but-recorded datum. CU-084's source has neither an entry nor a datum nor a policy value the combinator's `[tx;datum]` could feed. Three sources, three situations.

I still record it as **N-1** with its durable consequence, and **N-2** with the
campaign-internal inconsistency it exposes, because the controller — not a revise
lane — owns both.

---

## 3. Class 3 — Idiomaticity: **PASS** (quality; no rewrite demanded)

- **Layout is the fixture's, byte-for-byte in convention:** `{[params]` on the binding line, two-space-indented statements, ` };` closer (artifact:57-61 vs fixture:3-7). Slash comments one `/` per line, wrapped near column 70 (KRD-02).
- **The threshold idiom is FC03's, renamed:** `FC03-…/karda/port.karda:30-32` is `flags: int' signed` / `count: +/ flags` / `enough: count >= 2`; the artifact is `movedCount:+/0<>amounts` / `mintedOrBurnt:movedCount>=1` — mask, count, threshold, in KRD-08's order. (The artifact correctly does *not* use `int'`, which KRD-15 item 5 places outside the locked contract; `0<>amounts` produces the mask directly.)
- **Naming (KRD-11):** `validateMintMinimal` is lowerCamelCase and mirrors the source's `validate_mint_minimal` (ak:45) one-to-one; `movedCount`/`mintedOrBurnt` are short lowercase legs, and `mintedOrBurnt` names the source's own doc phrase "at least one minting/burning action" (ak:43). No value is capitalized to look like a type.
- **No `require`, and that is the *correct* idiom here, not a lapse (N-5 adjacent).** KRD-07's guard-clause `require` + `1b` tail is the idiom for a *validator policy*, because `require` "returns ledger Unit on true" (authority:938-939) and the combinator performs the Boolean-to-Unit conversion. This function's source contract is `-> Bool` (ak:45); ending it in `require[…]` would change its result to Unit and break the contract it is translating, and KRD-04 warns the adapter "statically rejects a policy function with a non-Boolean result". Returning the Boolean leg is the faithful locked-surface rendering. **Note for the controller:** if this predicate is ever wired into a real karda validator policy, the tail must become `require["no minting under policy";movedCount>=1];` followed by `1b` (fixture:4-6) — that is a wiring change, not a correction to this artifact.
- **Comment-to-code ratio (48 comment lines to 5 code lines)** is high in absolute terms but is the established corpus-artifact convention in this campaign (CU-019 karda ≈38/75; FC03 karda 26/34) and is what carries the A2 traceability. Not a defect.
- Nothing reads as foreign-plan-shaped or as pre-lock vocabulary. The one respect in which it cannot "read like the canonical FC00-FC07 example" is that **no FC0x karda example is a library** — there is no locked precedent for a non-validator file in any language (N-1).

---

## 4. Class 4 — Honesty: **PASS** (no finding; nothing overstated, nothing faked)

I audited every testable claim in `SOURCE.md`, in the karda section of
`LIMITATIONS.md`, and in the artifact's own header narrative. **All of them checked
out** (§5, tests 12-24). Specifically:

- No overstated fidelity. The artifact never claims semantic equivalence: it calls the `amounts` parameter "a recorded deviation" (artifact:38) and says of `validate_mint` that it "is kept here as its contract, not as code" (artifact:46-47). LIMITATIONS.md:53 states the lane *declined* a membership surrogate because "it would state a weaker rule than the source" — and indeed no surrogate appears in the code. That is a fidelity claim I can verify by absence, and it holds.
- No missing limitations. Every gap I identified independently in §1.2 has an entry.
- No fake verification data. `VERIFICATION.md:30-35` records exit 1 and `karda syntax line 1, column 1-line 1, column 1: unexpected character`; I reproduced both byte-identically (§6). LIMITATIONS.md:60 discloses that the lane did **not** run the gate ("Parse gate not run by this lane (L-4)") rather than claiming a run — consistent with plan L-4 and with the controller-run gate in `VERIFICATION.md`.
- The header's own reasoning is accurate where I could check it line-by-line: "the source's own words, line 18" ✓ (ak:18 verbatim); "the minting policy's body is the `mint_validator` callback parameter (source line 29)" ✓ (ak:29); "fetch the redeemer pair at `mint_redeemer_index`, expect it present, check the pair's script purpose equals `Mint(mint_script_hash)`, then hand the redeemer and the policy's token dict to the callback" ✓ (ak:33,35,39 in that order).
- The one place the artifact asserts something it cannot prove from the pinned file — "a token map holds no zero-quantity entries" (artifact:53) — turns out to be **true** (§1.3), and it was stated as a premise in the open rather than assumed silently.

`REJECT` is not engaged.

---

## 5. Class 5 — License/provenance: **PASS** (no finding)

Header block (artifact:1-12) carries every field A1 and KRD-02 require, each as its
own `/` line:

| Field | Artifact | Verified against |
|---|---|---|
| unit id | `unit-id: CU-084-transaction-level-minting` (:1) | unit directory name; ask |
| corpus row | `corpus-row: CC-0084` (:2) | `manifest/contracts.jsonl` row `"ID": "CC-0084"`, `"Contract / example": "Transaction-level minting"`, `"Canonical use case": "Transaction-level validation"` |
| repo | `source-repo: Anastasia-Labs/aiken-design-patterns` (:3) | `manifest/contract-files.jsonl` `CF-0001803.repository_url` = `https://github.com/Anastasia-Labs/aiken-design-patterns` |
| pin | `source-commit: dab059406035ed30a9464211822b1e5520d21cfc` (:4) | `CF-0001803.commit_sha` (full 40 hex, exact match) |
| path | `source-path: lib/aiken-design-patterns/tx-level-minter.ak` (:5) | `CF-0001803.source_path` (exact) |
| source sha256 | `b586a84b…44d371e2` (:6) | my `shasum -a 256` of the local file **and** `CF-0001803.sha256` **and** `SOURCE.md:9` — all identical |
| license | `license: MIT` (:7) | snapshot `LICENSE` = "MIT License / Copyright (c) 2024 Anastasia Labs"; snapshot `aiken.toml` `license = "MIT"`; `W0-pilot-selection.md:31` MIT. **A8 satisfied** — no GPL/AGPL. |
| purpose | `purpose: spending` (:8) | §1.4 (divergence from the catalogue's `Minting` recorded as N-6, non-blocking) |
| base commit | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (:9) | `git cat-file -t` → `commit`; equals the ask's campaign base commit |
| date | `date: 2026-09-22` (:10) | ask; `SOURCE.md:12` |
| lane | `lane: pilot-cc-0084-karda` (:11) | ask's lane convention; consistent with sibling `pilot-cc-0084-adabasic` |
| reviewer | `reviewer: queued` (:12) | **correct** — no earlier review round exists for this artifact; per the ask, queued-plus-reviewer-id applies only to artifacts already through one |

`SOURCE.md:33-37` (karda block) names the right artifact path, the right purpose
token and "Provenance verified by lane: yes" — consistent with the header. No
missing or wrong header data, so class 5 does not trigger `REVISE`.

---

## 6. Class 6 — Parse evidence: **PASS** (reproduced; no finding)

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`)", `exit: 1`,
`mechanical state: parse-rejected-route-prelock`, diagnostic `karda syntax line 1,
column 1-line 1, column 1: unexpected character`.

**My own reproduction** (the exact command the ask names, run from
`/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit code **1**; diagnostic **byte-identical** to `VERIFICATION.md:35` and to the
ask's quoted first diagnostic line. Two control runs establish that this is the
route baseline and not a broken binary or an artifact-specific defect:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character      EXIT=1
$ _build/install/default/bin/karda check examples/family/contracts/FC03-multisig-threshold/karda/port.karda
ok: examples/family/contracts/FC03-multisig-threshold/karda/port.karda    EXIT=0
```

The **locked fixture itself rejects with the identical diagnostic** — matching
`sections/karda.md:241-247` and `HARNESS.md:73` — while a pre-lock percent-comment
example parses clean. So the rejection is caused by the first character of the
locked surface (the `/` comment), exactly as A6 contemplates, and the route is
functional.

**Executable not stale (no build performed).** The ask forbids `dune build`/`make`;
I used the pre-existing installed binary and verified freshness read-only:
`find src/karda \( -name '*.ml' -o -name '*.mli' \) -newer _build/default/src/karda/karda_main.exe`
→ **no output**, and the same probe over `src/kernel` and `src/backend` → **no
output**. No source the binary depends on is newer than the binary, so the parse
command did not report a missing or stale executable and there is no staleness
finding to record.

**Honest limitation of this evidence:** because the route dies at line 1, column 1,
the parse gate carries **no information whatsoever about the artifact body**. Class
2/§2.1 therefore rests entirely on authority sanction, per the ask's instruction
("judge A3 by sanction, not by route acceptance") and rubric §5.

### A6 determination — **a6_confirmed: true**

- **(a) Every locked-surface form the artifact uses is authority-sanctioned** — §2.1 table (11 forms, each cited to the fixture, the Phase 8 authority line range, or a KRD rule), plus the explicit `<>` ruling at §2.2. No unsanctioned construct found; no invented syntax; no cross-language leakage.
- **(b) The parse failure is reproduced and logged** — logged at `VERIFICATION.md:30-35`; reproduced by me with exit 1 and a byte-identical diagnostic (§6), and corroborated by the locked fixture's identical baseline rejection.

Both limbs hold, so `accepted-pending-route` is available. **Caveat the controller
must carry into the coverage row (N-1):** the label's usual meaning — "the route is
the only obstacle" — is only partly true here. It is true for the line-1 syntax
rejection. It is **false** for the missing entry: authority:1210 ("Karda requires
explicit export registration") and authority:1216 mean a fully landed locked route
would still find no export in this file. Re-verification at the wave integration
gate (rubric §5, `HARNESS.md:61-62`) will therefore not turn this row green; it
needs an explicit controller disposition.

---

## 7. Findings (all non-blocking; no artifact change required)

**N-1 — Structural outlier with a permanent, not route-dependent, consequence.**
CU-084 is the only one of the ten pilot karda artifacts with no `imports:`, no
combinator application and no `exportValidator` (survey: `grep -c` over
`examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda` — the other nine all show
`export>=1`, `imports>=1`; CU-084 shows `export=0`, `imports=0`, and its single
`spendingValidator` hit is the word inside the comment at artifact:29). Cause is
the source: CU-084 is the only pilot unit whose source of record is a `lib/` module
rather than a validator file (check 14). The deviation is forced and recorded
(§2.3), so it is not blocking — **but** authority:1210/1216 mean no route upgrade
will supply an entry, so `accepted-pending-route` is literally accurate only for the
line-1 syntax rejection. Controller disposition needed: either accept entry-less
library translations as a distinct coverage state, or re-point CU-084's source of
record at the snapshot's real validator
`validators/examples/tx-level-minter.ak` (present in the pinned tree, sha256
`4061e8d2fa70c1a6ae8053a317a66b5b1272490897a969af60e557cae401888c` per manifest
`CF-0001822`, same `contract_ids` including CC-0084), which *does* declare a
`validator example { spend(…) … mint(…) … else(_) { fail } }` block (its lines
19-85). That is catalogue work, not a revise-lane instruction — a revise lane
cannot change the source of record, and reshaping this artifact to have an entry
would require the fabrication described in §2.3(2).

**N-2 — The pilot applied three different rules to three nearby "source lacks X"
situations.** CU-019 karda: source has a real entry and a real `FactoryDatum` →
skeleton kept, body collapsed to a constant (its :40, :69, :75; ACCEPTED by
`reviews/pilot-r1/CU-019-…-karda/REVIEW.md`). CU-029 karda: source has a real entry
but **no datum** → the lane *invented* `SimpleTransferDatumV1` (one `constrType`
field) and relocated the source's `receiver` validator parameter into it, recording
"Datum-less spending not expressible … the artifact adds a datum-carry requirement —
Nothing/malformed datum now rejects, a failure mode absent from the source"
(its `LIMITATIONS.md` karda:3-4; ACCEPTED). CU-084 karda: source has **neither
entry nor datum** → lane refused to invent either and wrote no entry. I judge
CU-084's choice the most A7-faithful of the three, and the distinction (an entry
can be preserved if the source has one; it must be fabricated if the source does
not) is principled. But the campaign currently has no written rule separating
"relocate a real source value into an invented datum shell" (CU-029, accepted) from
"invent a datum with no source field" (CU-084, refused). The controller should
settle that norm before the main waves, or W1+ lanes will keep diverging.

**N-3 — `<>` ruling granted.** The lane asked whether vectorized `0<>` survives a
narrow reading of "comparisons" (LIMITATIONS.md:56, :62). It does: the locked
fixture itself uses `>=` (fixture:5), which is not the operator in the LD-K1
fragment (`0<`, authority:881), so comparisons are sanctioned as a class;
`0<>amounts` has the attested `<scalar> <cmp> <vector>` mask shape reduced by `+/`
(authority:879-881; KRD-08); and `+/`-over-a-boolean-mask is the count idiom the
karda IR names directly (`src/karda/array_live_impl.ml:488-496`,
`Sum (Bool_to_int_each mask)`). `<>` also appears in karda's operator token set at
`src/karda/surface.ml:417` — corroboration only, since that is the pre-lock
line-scanner layer whose neighbouring keywords are the retired vocabulary KRD-13
forbids. Full reasoning at §2.2.

**N-4 — The artifact's load-bearing equivalence premise is TRUE, and I verified it
independently.** "a token map holds no zero-quantity entries" (artifact:53) is the
documented Aiken stdlib `Value` invariant: *"a `Value` will never contain a zero
quantity of a particular token"* (`cardano/assets.ak` v2.1.0:32-38, byte-identical
v2.2.0:32-39), and `assets.tokens` returns `dict.get(policy_id) |>
option.or_else(dict.empty)` (v2.1.0:538-542 = v2.2.0:538-542). Hence
`!dict.is_empty(tokens)` ⟺ `+/0<>amounts >= 1`, exactly, including the empty case
rejecting on both sides. **Limitation:** the snapshot pins stdlib **v3.1.0**
(`aiken.toml`), which is not vendored in the corpus (no `build/` dir in the
snapshot); my evidence is v2.1.0 and v2.2.0 from two other corpus repositories.
Strong but not version-exact. Recorded so the controller knows the fidelity
argument rests on a checked premise, not an assumed one.

**N-5 — Prose-vs-code tension is disclosed in the artifact but not in the karda
LIMITATIONS section.** The source module doc says "a **non-zero** amount of its
asset … getting minted/burnt" (ak:6-7) while the code tests key presence
`!dict.is_empty` (ak:46). The karda artifact follows the prose reading and states
its equivalence premise openly (artifact:52-56); the cabol section flags the same
tension explicitly ("Source prose says 'non-zero amount' while the code checks key
presence (dict.is_empty); the artifact follows the code", LIMITATIONS.md:28) while
the karda section (:56) records only the mapping, not the tension. Cosmetic and
non-blocking: nothing is silent (the disclosure is in the artifact itself), and per
N-4 the two readings are equivalent anyway. No change requested.

**N-6 — Purpose token diverges from the catalogue row and the campaign's own rung
label.** Header `purpose: spending` (artifact:8) vs `contracts.jsonl` CC-0084
`"Script purpose": "Minting"` and `W0-pilot-selection.md:31`/`:61` (rung
`minting`). The artifact argues its reading from ak:18 (verified verbatim) at
artifact:20-24, and LIMITATIONS.md:51 records the catalogue label, the four-way
sibling divergence (`SOURCE.md:18,30,36,42` — adabasic/cabol/karda/pascard
`spending`, cardalog `minting+spending`) and routes reconciliation to the
controller. Honest recording ⇒ non-blocking per the rubric's "judge the recording,
not the gap". Two notes: the *artifact header* never cites the catalogue's
`Minting` label (only LIMITATIONS.md:51 does), and if the controller reconciles to
`minting+spending`, header line 8 must follow in the same edit.

**N-7 — Upstream inconsistency at the pinned commit (context; not an artifact
defect).** The source of record declares `validate_mint` with **five** parameters
returning `Bool` (ak:24-30, ak:39), but two other files in the *same* pinned
snapshot call it with **four** named arguments and destructure **two** results:
`validators/examples/tx-level-minter.ak:45-50`
(`let redeemer_data, tn_qty_dict <- tx_level_minter.validate_mint(mint_script_hash:, mint:, redeemers:, mint_redeemer_index:)`)
and `lib/tests/tx-level-minter.ak:31-36` / `:50-55`. The artifact's reading (five
parameters, higher-order `mint_validator` callback, `-> Bool`) matches the file the
campaign pinned and hash-verified, which is the correct source of record. Recorded
so the controller knows the row's sibling files disagree with it — relevant if N-1's
re-pointing option is ever taken.

**N-8 — UNVERIFIED: `+/` over an empty vector.** The artifact asserts "an empty
token set counts zero and rejects" (artifact:55-56). No locked authority states the
empty-reduction identity, and there is no locked-surface implementation at the base
commit to test (the route dies at line 1 column 1, so it cannot evaluate anything).
**I could not verify this and report it as not run.** It is immaterial to the
verdict: whether `+/` of empty yields `0` or aborts, the artifact rejects — matching
the source (`is_empty` → `!True` → `False`, ak:46). Fail-closed under both readings.
Flagged so the wave integration gate tests it when the locked route lands.

**N-9 — The artifact is a documented contract, not a deployable policy.** `amounts`
has no sanctioned origin on the locked surface (`tx`mint` is KRD-15 item 6), so
`validateMintMinimal` has no legal caller; LIMITATIONS.md:54 says so plainly ("the
spending-side caller of these helpers cannot be instantiated on this surface"), as
does artifact:35-40. Honesty credit, but the coverage consequence is real: this row
must not be read as "the CU-084 minting rung is covered in karda". What is covered
is one predicate of one library function, with the other function and all data
access recorded as gaps.

---

## 8. Checks run (all executed live in this session)

1. `ls lode/language-family/corpus-translation-2026-09-17/{,sections,reviews}` — located rubric, karda style section, dossier tree.
2. `shasum -a 256` on: the artifact (→ `1979796f…1b983b30`, = the ask's value); the corpus source (→ `b586a84b…44d371e2`, = the ask's expected value, = artifact:6, = `SOURCE.md:9`); the locked fixture (→ `ad279f33…5a5d0b6153`, = `sections/karda.md:5`); `PHASE8-DESIGN-ACTIONS.html` (→ `454ed2ab…370f9bf4`, = `sections/karda.md:8`); `REVIEW-RUBRIC.md`, `sections/karda.md`, `HARNESS.md`, `waves/W0-pilot-selection.md`, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `FC03-…/karda/port.karda` (all recorded in `SHA256SUMS`).
3. `git status --porcelain examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/` → empty (artifact unmodified); `git log --oneline -1 -- <artifact>` → `be17e1b92` (pilot authoring commit).
4. **Full read** of the corpus source `tx-level-minter.ak` (47 lines) — no corpus code executed.
5. **Full read** of the artifact (61 lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `REVIEW-RUBRIC.md`, `sections/karda.md`, the locked fixture (16 lines), `FC03-multisig-threshold/karda/port.karda` (34 lines).
6. **Full read** of the Phase 8 authority's cited regions: 178-217 (identity-literal table + open decisions note), 425-451 (locked Karda policy prose + `spendingValidator` type), 860-1004 (§Karda actions LD-K1/K2/K3, adapter and datum-module listings, comment rules), 1195-1291 (conformance matrix rows incl. Explicit ABI/Karda module/Karda composition, five-lane invariants, open decisions).
7. **Parse gate reproduction** — `_build/install/default/bin/karda check <artifact>` → exit **1**, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (byte-identical to `VERIFICATION.md:35`).
8. **Route baseline controls** — same command on `test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic; on `examples/family/contracts/FC03-multisig-threshold/karda/port.karda` → exit 0, `ok: …`.
9. **Executable freshness (no build)** — `find src/karda \( -name '*.ml' -o -name '*.mli' \) -newer _build/default/src/karda/karda_main.exe` → no output; same over `src/kernel src/backend` → no output. `ls -la _build/install/default/bin/karda` → symlink to `../../../default/src/karda/karda_main.exe`, dated Sep 13 23:43.
10. **Encoding/foreign-syntax hygiene** — `LC_ALL=C grep -n '[^ -~]' <artifact>` → no match (pure printable ASCII, no Unicode/glyph syntax, KRD-13); `grep -n '%' <artifact>` → no match (no percent comment, KRD-02); `wc -lc` → 61 / 3195; `tail -c 1 | xxd` → `0a` (terminating newline).
11. **Base commit** — `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`; `git rev-parse HEAD` → `be17e1b92…`.
12. **Corpus manifest cross-check (read-only)** — `manifest/contract-files.jsonl` row `CF-0001803`: `repository_url`, `commit_sha`, `source_path`, `sha256` all match artifact:3-6 exactly; `size_bytes` 1888. Also surfaced sibling rows `CF-0001813` (`lib/tests/tx-level-minter.ak`) and `CF-0001822` (`validators/examples/tx-level-minter.ak`).
13. **Catalogue row** — `manifest/contracts.jsonl` `"ID": "CC-0084"`: `"Contract / example": "Transaction-level minting"`, `"Canonical use case": "Transaction-level validation"`, `"Script purpose": "Minting"`, `"Category": "Token / policy pattern"`, `"Language / toolchain": "Aiken"`.
14. **License (A8)** — snapshot `LICENSE` head → "MIT License / Copyright (c) 2024 Anastasia Labs"; snapshot `aiken.toml` → `license = "MIT"`, `[[dependencies]] name = "aiken-lang/stdlib" version = "v3.1.0"`; `W0-pilot-selection.md:31` → MIT. No GPL/AGPL anywhere in the chain.
15. **Source-of-record uniqueness survey** — `grep -m1 '^- \*\*Source path' */SOURCE.md` across all ten pilot units → CU-084 is the only `lib/…` path (§2.3(1)).
16. **Skeleton survey** — `grep -c 'exportValidator'|'spendingValidator'|'^imports:'` across all ten pilot `*.karda` → CU-084 is the only artifact with `export=0` and `imports=0` (N-1).
17. **`<>` sanction probe** — `grep -rn '"<>"\|NotEqual\|NEQ\|neq' src/karda/` → `src/karda/surface.ml:417` operator token set; read `surface.ml:405-440` for layer context (pre-lock line scanner).
18. **Reduction-idiom probe** — `grep -rn 'PlusReduce\|"+/"\|Sum\b' src/karda/` then read `src/karda/array_live_impl.ml:460-570` → `as_count_of` documents `Sum (Bool_to_int_each mask)` as the canonical count idiom (:488-496).
19. **Aiken semantics verification (N-4)** — read vendored `cardano/assets.ak` (stdlib v2.1.0 under `repositories/WingRiders/parsing-education/017b4c25a9dd/…`) lines 25-60 and `pub fn tokens` at :538-542; cross-checked the identical invariant text and `tokens` body in the v2.2.0 copy under `repositories/HarmonicLabs/the-cardano-masterpiece/9b10fa17dd0f/…`; enumerated vendored stdlib versions (`2.1.0`, `2.2.0`, `1.6.0`) and confirmed **v3.1.0 is not vendored**.
20. **Corroborating snapshot reads** — `validators/examples/tx-level-minter.ak` (85 lines) and `lib/tests/tx-level-minter.ak` (71 lines), read in full → N-7.
21. **Companion-claim audit** — every karda-section claim in `LIMITATIONS.md:48-62` and every source-line citation in artifact:14-56 tested against my own full read of ak (§1.1-§1.4, §4, §5). All matched.
22. **W0 rung claim** — `grep -n 'CU-084\|map/list\|probe' waves/W0-pilot-selection.md` → line 31 ("47-line self-contained one-shot mint policy paired with a spend endpoint … an early test of Map/list support on redeemers", rung `minting`), lines 61-62. Note: the campaign's 47-line count matches the `lib/` source of record exactly, but its "mint policy paired with a spend endpoint" description matches the *snapshot's example validator*, not the pinned `lib/` file — the campaign's row characterization is looser than the file it pinned (context for N-1/N-6).
23. **Plan checklist** — read `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:266-301` (A1-A12) and `:250-257` (L-4/L-5/L-6) to ground the class mapping.
24. **Campaign-norm calibration** — read `reviews/pilot-r1/CU-019-…-karda/{REVIEW.md head, SHA256SUMS}` and the verdict header lines of the five existing `*karda*` dossiers (CU-005 REVISE; CU-017/CU-019/CU-029/CU-032 ACCEPT); read CU-029 karda's artifact code lines 35-70 and its `LIMITATIONS.md` karda datum entries for N-2. Reviewer output only — not translator self-report.

## 9. What I did NOT check

- **No build.** `dune build` and `make` are forbidden by the ask; I used the pre-existing installed binary and verified freshness read-only (check 9). I did not compile the artifact, did not produce UPLC, and did not run any semantic, artifact-ABI or execution gate.
- **No locked-surface semantic testing.** Type checking, the `+/` empty-vector identity (N-8), each-wise `<>` lowering, and one-argument lambda arity could not be tested: no locked-surface implementation exists at the base commit and the route aborts at line 1 column 1, so the parse evidence says nothing about the body (§6).
- **Stdlib v3.1.0 not verified** — not vendored in the corpus (N-4 limitation).
- **Other languages not reviewed.** This review is one artifact × karda. I ran no adabasic/cabol/cardalog/pascard route and did not score those artifacts; I read only their `SOURCE.md`/`LIMITATIONS.md` purpose and datum lines for the cross-lane comparisons in N-2 and N-6. Their `VERIFICATION.md` sections are outside my scope and I did not reproduce them.
- **Translator self-report** — not in the repo; not requested, not reconstructed (ask bias control).
- **Campaign ledgers** — contents not read, not written. A `find`/`ls` disclosed that they live at `corpus-idiomatic/cardano-2026-08-29/` (`campaign.lock.json`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`, `units.jsonl`, `staging`); filenames only. Consequently I did **not** verify A11 (registry row) or A12 (verdict recorded) — those are controller-owned and follow from this verdict.
- **Not verified:** whether the corpus snapshot corresponds to the upstream GitHub commit (no network access attempted); whether `FactoryDatumV1`/`SimpleTransferDatumV1`/`VestingDatumV1` module files will be provisioned (none exists in the repo — a sibling-unit question, noted only because it bears on N-2).
- **Idiomaticity was judged against the locked fixture and FC03**, plus `sections/karda.md`'s citations of FC00/FC01/FC02/FC05/FC06/FC07. I did not re-read every FC0x karda file in full this session; where I rely on one I cite it as `sections/karda.md` quotes it.

---

## 10. Verdict

**ACCEPT** — record as **accepted-pending-route** (a6_confirmed: true; the route
rejects at line 1 column 1 and I reproduced it). Zero blocking findings across all
six rubric classes. Nine non-blocking findings recorded (§7), of which **N-1 and
N-2 need a controller disposition** and **N-8 is an unverified assumption to test
at the wave integration gate**. No revise round is required; the artifact stands
as-is at sha256 `1979796f73fed558014e049d10dbf85134263ddc18eecd5e99754ae71b983b30`.

Reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh, 2026-09-22 (session executed 2026-09-23). Not the author lane.
