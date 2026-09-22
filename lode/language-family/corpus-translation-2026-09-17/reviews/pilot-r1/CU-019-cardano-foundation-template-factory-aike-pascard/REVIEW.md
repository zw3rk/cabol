# Senior review — CU-019-cardano-foundation-template-factory-aike × pascard (pilot round 1)

**VERDICT: REVISE** (round 1 of ≤2, rubric §4) — **a6_confirmed: false**.
Blocking class-2 findings F-1/F-2: the artifact mixes two sanctioned registers into a
combination no current route can parse (`plutus v3` header + canonical-v2 declarations)
and uses a single-constructor action enum + single-branch `case` that the canonical
resolver mechanically rejects (PASC-P5-E016). The recorded parse failure is **not** a
pre-lock-route rejection of a locked-surface form — the corrected route-register file
parses exit 0 on today's route (§4 T3), so `accepted-pending-route` is unavailable
(rubric §5: "Never credit an artifact whose rejection stems from an unsanctioned
construct"). Classes 1, 4, 5 pass; class 6 data is genuine but its state label
mischaracterizes the failure (F-3, controller-side). Corrections are small and exact
(§6). Nothing here is dishonest or fabricated — no REJECT trigger fires.

## 1. Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh,
  fresh context; date 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified this session against
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`).
- Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6/L-5).
- Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims and
  audited against reality; none was credited as proof.
- Repo state during review: HEAD `be17e1b922700e86446c72d18dab1e38dbaa5990`;
  `git status --porcelain examples/corpus-idiomatic src/pascard` → empty (clean).
- Writes: only this dossier directory. No ledger, `src/`, `test/`, `examples/`,
  `Makefile`, migration-dossier, or corpus file was created, modified, or staged.
  Corpus read and hashed only, never executed. No `dune build`, no `make`.
  Variant parse tests (§4 T1–T4) ran through zsh process substitution (pipes,
  `/dev/fd/*`) — no file written anywhere outside this dossier.

## 2. Inputs (all hashed in SHA256SUMS)

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.pascard`
  — 48 lines; my `shasum -a 256` = `3aeb209a44483b661a3d7d3d866d18772b0ffce57610be880db8e262abaa65db` = the ask's value.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak`
  — read in full (68 lines); my `shasum -a 256` = `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` = expected value.
- **Companions audited:** unit `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (pascard sections in scope).
- **Authorities:** `sections/pascard.md` (PAS-01…PAS-15 + parse-gate note), locked exemplar
  `test/family/locked_fc01/family_vesting_claim.pascard` (read in full; my parse: exit 1 at
  `2:5 [PASC-E2001]` = HARNESS.md baseline), FC00–FC07 canonical examples (9 files read; all
  9 parse exit 0 on the installed binary), Phase 8 authority
  `PHASE8-DESIGN-ACTIONS.html` (text-extracted; FAM-1/FAM-2/LD-P2/LD-P3 read), `REVIEW-RUBRIC.md`,
  `HARNESS.md`, `WORK-ORDER-TEMPLATE.md`, `waves/W0-pilot-selection.md`, and the concluded
  CU-041 CABOL smoke r2 dossier (published review precedent, read in full).
- **Route code read (read-only, for root-cause):** `src/pascard/product_compile.ml`,
  `parser.mly`, `surface_bridge.ml`, `surface_resolve.ml`, `canonical_v2.ml`.

## 3. Per-class scoring

### Class 1 — Fidelity: PASS (with completeness note F-5)

Full trace of `factory.ak` against artifact + LIMITATIONS pascard section:

| Source (factory.ak) | Disposition | Evidence |
|---|---|---|
| `validator factory(owner, factory_marker_policy)` params (:21) | owner → disclosed 56-zero placeholder `const` (artifact:39); marker policy → not representable | LIMITATIONS:78-79; header:14-17; placeholder hex count = 56 (verified) |
| `FactoryRedeemer { CreateProduct { product_policy_id, product_id } }` (:17-19) | variant survives as enum label (artifact:38); ByteArray payload fields not representable | LIMITATIONS:81 — but see F-2: the single-label case itself is mechanically rejected |
| `expect Some(own_input) = find_input(inputs, oref)` (:32) | not restated; anti-spoof consequence recorded ("accepts a look-alike UTxO the source rejects", LIMITATIONS:74) | F-5: `find_input` not named explicitly in the pascard section (cabol section records it as structural, LIMITATIONS:36) |
| `has_nft_strict(own_input.output.value, factory_marker_policy, "FACTORY_MARKER")` (:37-42) | dropped, recorded | LIMITATIONS:74 (citation verified against source lines) |
| `outputs_at |> outputs_with` + `expect [continuing_output]` singleton (:46-49) | dropped, recorded (PAS-12: no manual scans) | LIMITATIONS:75 (citation verified) |
| `only_minted_token(mint, product_policy_id, product_id, 1)` (:51-52) | reduced to `Context.Tx.MintsExactlyOne()` (artifact:44), reduction recorded | LIMITATIONS:76; FC04:6 attests the predicate; identity-pin loss honestly stated |
| `InlineDatum` decode + `FactoryDatum { products }` (:54-55) | dropped, recorded | LIMITATIONS:77 (PAS-15(9)/(10) citations match the style guide) |
| `list.has(products, product_policy_id)` (:60) | dropped, recorded | LIMITATIONS:77 |
| `key_signed(extra_signatories, owner)` (:62) | → `require Context.Tx.SignedBy(owner)` (artifact:43), FC02:6 form | LIMITATIONS:78 |
| `else(_) { fail }` (:65-67) | purpose pinning; `purpose spending` (artifact:36, header:28) | header:18-19; purpose never swapped (A9 ✓ — source is spend+else-fail) |

No policy-bearing literal, branch, operator, or transition is missing without a
limitations entry. No strengthening: nothing in the artifact rejects what the source
accepts beyond the disclosed placeholder gate (F-4 wording note). The expressible-subset
law is honored. The header claim "what remains is the single-action CreateProduct
dispatch" (artifact:12-13) is, however, mechanically false on this surface (F-2) — the
lane disclosed this as unverified (LIMITATIONS:83 uncertainty 2), so it is a correction
item, not a fidelity break or a dishonesty trigger.

### Class 2 — Surface legality: FAIL → REVISE (F-1, F-2)

Every individual line form is register-attested (`program …;` PAS-01; `plutus v3` FC07:2;
`purpose spending` FC07:3/FC04:3; `params Context` FC01–FC06; `type X = (A);` FC05:13/FC06:14;
`const owner: PaymentKeyHash = "56hex";` FC02:3/FC01-refund:3; case punctuation exactly
FC05/FC06 per PAS-06; `require Context.Tx.SignedBy(...)` FC02:6; `require
Context.Tx.MintsExactlyOne();` FC04:6; no `reject`, no if/else, no loops, no foreign
forms, no invented `uses`, no embedded UPLC — A7 clean). But the **combination** is
sanctioned by no fixture, example, or authority and is unparseable on both current
routes; and the single-constructor case dispatch is affirmatively rejected by the
canonical resolver. Detail and root cause in §4; corrections in §6. This is the class
the verdict turns on.

Phase 8 cross-check: FAM-2's PasCard identity-literal *design* is
`PaymentKeyHash('56 hex')`, but that spelling appears in neither register (no
fixture/example uses it), so the style guide's PAS-08 typed-`const` form governs and the
artifact's const spelling is the sanctioned one (LD-P3's intent — explicit typing, no
undeclared identifiers — is met). FAM-1/LD-P2 ("the compiler does not select a route by
scanning tokens"; "declarations never select a route") describe the *target* design; at
the base commit the shipped selector does token-scan (`has_plutus`), and the artifact
trips it (F-1). That selector is a src/-side migration item, not an artifact defect —
but it is base-commit mechanical reality the artifact must survive, and the corrected
form does.

### Class 3 — Idiomaticity: PASS (post-correction shape is the FC04/FC02 idiom)

As-shipped: PascalCase program/type names, lowercase const name `owner`, lowercase
keywords, FC05-exact case punctuation (non-final `end;` absent because single branch,
final bare `end`, case bare `end`, `end.`), one condition per `require` line, final bare
`accept` — PAS-06/07/14 conformant. The non-idiomatic elements are precisely the
blocking F-1/F-2 constructs; the §6 correction lands on the attested FC04 idiom
(`params Context` / `purpose` / optional `const` / direct `require` guards). Advisory
F-8: program-name derivation from the unit slug is inconsistent across siblings
(CU-019 drops `-aike`, CU-017 keeps `Aiken`); PAS-14 leaves this latitude absent a
pinned work-order name — controller may want to pin one convention.

### Class 4 — Honesty: PASS (no REJECT trigger)

Every testable companion claim verified true this session:

- Source sha256, path, commit, repo, row, license, base commit, date — all match (§2, §5 checks 1/9/11).
- LIMITATIONS pascard line citations (factory.ak:37-42, :46-49, :51-52, :54-60, :21, :62) — each verified against the source text.
- "vodka helpers not vendored" — verified: `find factory -type f` shows `factory/onchain/aiken/lib/types.ak` as the only lib file; `aiken.toml:19` names `sidan-lab/vodka` as an external dep.
- Test-evidence claim (LIMITATIONS:83) — file verified at `factory/onchain/aiken/validators/tests/factory_test.ak`, 154 lines; `factory_spend_valid` (:114, mints 1) and `factory_spend_without_mint_fails` (:136) exist as described; minor citation imprecision on the quantity-2 path (F-6, advisory).
- License disclosure (LIMITATIONS:83 uncertainty 4) — repo-root `LICENSE` is MIT ("MIT License / Copyright (c) 2025 Cardano Foundation"); `factory/onchain/aiken/aiken.toml:5` says `license = "Apache-2.0"` — the lane's disclosure is accurate (F-7, advisory).
- The lane's flagged uncertainties (single-label case unverified; placeholder convention its own choice; parse not run per lane law) are honest and, in the case of uncertainty 2, exactly anticipated the real defect. No overstated fidelity claim, no missing limitation of substance, no fake verification data.

### Class 5 — License/provenance: PASS (advisories F-7, F-8)

Artifact header block: all twelve A1 keys present, consecutive, in the work-order
template's exact order (artifact:21-32): unit-id, corpus-row CC-0019, source-repo,
source-commit `cbc86fc5…`, source-path, source-sha256 (= my independent hash), license
MIT, purpose spending (= source purpose, A9), base-commit `2c2700dc…` (= campaign.lock.json),
date 2026-09-22, lane `pilot-cc-0019-pascard`, `reviewer: queued` — **correct** for a
first-round artifact (no earlier review round exists for this artifact). Header is in the
sanctioned `(** … *)` form (PAS-02). MIT is permissive; no GPL/AGPL anywhere in this
unit's provenance (A8 ✓). SOURCE.md pascard section entries all check out.

### Class 6 — Parse evidence: data genuine, label wrong (F-3) → correction required

VERIFICATION.md records command (`dune exec pascard -- parse` via
`_build/install/default/bin/pascard`), exit 1, and the diagnostic
`…pascard:39:6: error: [PASC-E2001] syntax error near unexpec…` — I reproduced it
byte-for-byte on the same installed binary (§4 check 3). Nothing unlogged, nothing
fabricated. But the recorded mechanical state `parse-rejected-route-prelock`
mischaracterizes the cause: this is not the pre-lock route rejecting a locked-surface
form (the locked fixture's own baseline rejection is at `2:5` on `uses`, reproduced §4
check 5); it is the current route rejecting an unsanctioned register combination, and
the corrected route-register file parses exit 0 today (§4 T3). A6 credit is therefore
unavailable and the state must be re-recorded truthfully after the revise round.

## 4. Root cause of the 39:6 rejection + reproduction transcript

Route facts established by reading the shipped parser sources (all at clean HEAD):

1. `Product_compile.select_current_route` → `looks_like_script_argument_surface`
   (`src/pascard/product_compile.ml:499-543`): **any** `plutus v1|v2|v3` token anywhere in
   the file (`has_plutus`) routes it to `Route_script_record` = the Menhir parser
   (`Parse_checked.menhir_of_string_detailed`), final — no fallback (`:646-658`).
2. The Menhir grammar has **no typed-`const` header**: `CONST` appears in
   `src/pascard/parser.mly` only at `:1763` (token) and `:2371`
   (`semi_body_item: CONST id = IDENT EQ e = wirth_expr` — an *untyped* const allowed
   only inside a Wirth `begin…end` compound). Header productions cover
   PARAMS/PLUTUS/PURPOSE/REDEEMER/TYPE — never CONST. Hence the artifact's line 39
   (`const owner: PaymentKeyHash = …`) is unparseable once `plutus v3` (line 35) has
   routed the file to Menhir → `[PASC-E2001]` at 39:6.
3. The canonical-v2 parser that *does* accept typed consts
   (`src/pascard/surface_bridge.ml:738-752`, `v2_parse_const:438+`) requires `params`
   **immediately** after `program <name>;` (`:701-703`), then optional `purpose`
   (`:716-729`), then only TYPE/CONST/FUNCTION/BEGIN headers (`:734-782`) — it never
   accepts a `plutus` line. So no ordering of this artifact's clauses satisfies it while
   `plutus v3` is present.
4. The canonical resolver requires case-dispatch action types to declare **≥2
   constructors**: `src/pascard/surface_resolve.ml:975-980` (`PASC-P5-E016` "case action
   type must declare at least two constructors"; cf. `canonical_v2.ml:455-500` FC05
   identity rules). All sanctioned case examples declare two (FC05:13 `Claim, Cancel`;
   FC06:14 `Claim, Refund`); a one-constructor `FactoryAction` is unattested and
   mechanically refused.
5. Attested shapes: FC07 is the **only** route example with `plutus v3` and it pairs it
   with the script-record surface (`params Context: ScriptContext of GiftDatum`,
   `redeemer _`). FC01–FC06 (canonical bodies with consts/type-enum/case) carry **no**
   plutus line. Style-guide parse-gate note: "Route-register artifacts … are expected to
   parse."

Transcript (exact commands; binary `_build/install/default/bin/pascard`, pre-existing, no build run):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.pascard:39:6: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; check if/case/function closers, require-*/when patterns, and subrange bounds
EXIT=1        # = VERIFICATION.md's recorded exit + first diagnostic line (recorded copy truncated at "unexpec")

$ _build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard
…:2:5: error: [PASC-E2001] …   EXIT=1        # = HARNESS.md baseline (fixture rejects at `uses`, a different line/cause than the artifact)

$ for f in FC00…FC07 (9 canonical pascard examples): pascard parse  → all EXIT=0
  (FC01 refund+claim, FC02, FC03, FC04, FC05 vault, FC06, FC07, FC00 — route accepts every sanctioned example,
   including typed consts (FC02:3, FC03:4) and case dispatch (FC05, FC06))

# Process-substitution variants (pipes; no files written):
T1  artifact minus line 35 (`plutus v3`) only                 → EXIT=1  /dev/fd/11:35:1: [PASC-P5-E010] expected params
    (canonical route requires `params` right after the program name; `purpose` before `params` is rejected)
T2  T1 + swap to `params Context` / `purpose spending`        → EXIT=1
    /dev/fd/11:37:6: [PASC-P5-E016] case action type must declare at least two constructors
    /dev/fd/11:41:3: [PASC-P5-E017] unknown action constructor "CreateProduct"
T4  minimal program keeping only the single-ctor enum + case  → EXIT=1  same E016/E017 pair
T3  full correction (params/purpose order, const, direct requires, no enum/case, no plutus line) → EXIT=0
    name: CardanoFoundationTemplateFactory / params: [Context] / body: [require; require; accept]
```

T3 proves the corrected route-register artifact parses clean on today's route — the
rejection is not route-prelock evidence, it is an artifact defect. Systemic context
(controller advisory, §7): all 10 pilot pascard artifacts were parsed; 9 exit 1 for the
same routing reason (each pairs `plutus v3` with canonical-v2 declarations), CU-084
exits 0 (its body declares nothing).

## 5. Checks run (this session, in order)

1. `shasum -a 256` on artifact and on the pinned corpus `factory.ak` — both match the ask's values exactly.
2. Read in full: `factory.ak` (68 lines), artifact (48), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md, locked fixture, HARNESS.md, WORK-ORDER-TEMPLATE.md, W0-pilot-selection.md; FC00–FC07 pascard examples (9 files); Phase 8 HTML via tag-stripped text extraction (FAM-1/FAM-2/LD-P2/LD-P3/locked-boundary sections); CU-041 CABOL smoke-r2 REVIEW.md (precedent).
3. Reproduced the mechanical gate: `_build/install/default/bin/pascard parse <artifact>` → exit 1, `39:6 [PASC-E2001]` — identical to VERIFICATION.md's recorded exit + diagnostic line.
4. Parsed all 9 FC canonical examples with the same binary → all exit 0.
5. Parsed the locked fixture → exit 1 at `2:5 [PASC-E2001]`, matching HARNESS.md's baseline record.
6. Grammar/route root-cause trace through `src/pascard/{product_compile.ml,parser.mly,surface_bridge.ml,surface_resolve.ml,canonical_v2.ml}` (read-only; citations in §4).
7. Process-substitution parse experiments T1–T4 (§4) validating the defect decomposition and the corrected form (T3 exit 0).
8. Parsed all 10 sibling corpus pascard artifacts (systemic note §7): exits 1,1,1,1,1,1,0,1,1,1 in directory order CU-005, CU-017, CU-019, CU-029, CU-032, CU-041, CU-084, CU-112, CU-148, CU-201.
9. Corpus-snapshot verification: repo-root `LICENSE` (MIT), `factory/onchain/aiken/aiken.toml:5` (Apache-2.0) and `:14,:19` (stdlib, vodka deps), `find factory -type f` (vodka not vendored; `lib/types.ak` only lib file), `factory_test.ak` read at :100-154 and test inventory grepped (:42,:66,:90,:114,:136; 154 lines total).
10. Counted the placeholder literal: exactly 56 hex zeros (PAS-08/PAS-14 56-hex key-hash form).
11. `campaign.lock.json` base commit = `2c2700dcc…` ✓; `git rev-parse HEAD` = `be17e1b92…`; `git status --porcelain` on `examples/corpus-idiomatic` and `src/pascard` → clean.
12. Line-citation audit of LIMITATIONS pascard entries against `factory.ak` (:21, :37-42, :46-49, :51-52, :54-60, :62, :65-67) — all accurate.

## 6. Findings and exact corrections (for a fresh revise lane)

**F-1 (class 2, BLOCKING) — register-mixed header makes the file unparseable on both current routes.**
Evidence: artifact:35 `plutus v3` routes the file to the Menhir script-record parser
(`product_compile.ml:499-543`), which has no typed-`const` header (`parser.mly` CONST
only at :2371, untyped, inside `begin…end`); the canonical-v2 parser that accepts typed
consts never accepts a `plutus` line and requires `params` immediately after the program
name (`surface_bridge.ml:701-782`). Reproduced: exit 1 at 39:6 (as shipped) and T1 exit 1
`[PASC-P5-E010] expected params` (plutus line removed but `purpose` still before
`params`). No sanctioned example pairs `plutus v3` with a canonical-v2 body: FC07 (the
only example with the era line) uses the script-record surface; FC01–FC06 have no era line.
**Correction:** delete artifact line 35 (`plutus v3`) and reorder lines 36-37 so
`params Context` precedes `purpose spending` (the attested FC04:2-3 order). The Plutus V3
era may be stated in the provenance comment prose instead (PAS-02 allows description
there); it must not remain a code clause, because as a code clause it deterministically
selects the parser that cannot read the file's declarations.

**F-2 (class 2, BLOCKING) — single-constructor action enum + single-branch case is mechanically rejected.**
Evidence: `type FactoryAction = (CreateProduct);` (artifact:38) + case (:41-47) →
`[PASC-P5-E016] case action type must declare at least two constructors` +
`[PASC-P5-E017] unknown action constructor "CreateProduct"` (reproduced T2/T4; rule at
`surface_resolve.ml:975-980`). Attested case examples all declare ≥2 constructors
(FC05:13, FC06:14); no fixture/example/authority sanctions a one-constructor dispatch,
and adding an invented second action would fabricate policy (forbidden). Consequence:
the source's redeemer-tag discipline (factory.ak:17-19, :30 — redeemer must decode as
CreateProduct/Constr 0) is **not expressible** on this surface; the header's claim
"what remains is the single-action CreateProduct dispatch" (artifact:12-13) is
mechanically false and must be corrected.
**Correction:** remove the `type FactoryAction` line and the `case`/arm wrapper; state the
policy as direct `require` guards (the attested FC02/FC04 shape). Record a new
LIMITATIONS pascard entry: single-constructor redeemer dispatch is a capability gap —
canonical case dispatch requires ≥2 constructors (PASC-P5-E016), no sanctioned
tag-predicate form exists (PAS-13 attests only `Sha256`/`Message` payload predicates), so
the CreateProduct tag check is dropped; the artifact discriminates no redeemer shape.

**T3-verified corrected program text** (parses exit 0 on the base-commit binary; the
provenance comment stays above it, amended per F-2 and F-4):

```pascard
program CardanoFoundationTemplateFactory;
params Context
purpose spending
const owner: PaymentKeyHash = "00000000000000000000000000000000000000000000000000000000";
begin
  require Context.Tx.SignedBy(owner);
  require Context.Tx.MintsExactlyOne();
  accept
end.
```

Policy content is unchanged by this correction (same signer gate, same mint guard);
nothing is weakened to satisfy a pre-lock route — the corrected file targets the current
canonical route that already accepts every FC example, exactly as the style-guide
parse-gate note expects of route-register artifacts. The locked register is not a viable
alternative for this unit: the fixture's surface has no const form, and the only
datum-carried-identity shapes would force inventing a spent-datum schema the source
does not have (its datum is `FactoryDatum{products}` on the *continuing* output; the
spent datum is ignored, factory.ak:23) — a worse fidelity deviation than the disclosed
placeholder const.

**F-3 (class 6, correction required — controller-side) — mechanical-state label is wrong.**
VERIFICATION.md pascard entry records real data (command, exit 1, `39:6` diagnostic —
reproduced exactly), but the state `parse-rejected-route-prelock` asserts a pre-lock-route
rejection of locked-surface forms. This artifact contains no locked-fixture form (no
`uses`, no typed `params ctx: PlutusV3.ScriptContext`, no `var`/`as` downcasts, no
`require(…)` fixture punctuation); its failure is an unsanctioned-combination rejection,
and the corrected form parses today (T3). **Correction:** after the revise round, re-run
the gate and record the true state (expected: exit 0 — a clean route-register parse, not
accepted-pending-route); A6 credit must not be applied to this artifact's pre-revision
failure.

**F-4 (class 4-adjacent wording, non-blocking — fold into the revise touch) — "Net effect fail-open" imprecise as shipped.**
LIMITATIONS:80 describes fail-open semantics that hold only **after** the 56-zero
placeholder owner is substituted; as shipped, `SignedBy("00…0")` is unsatisfiable by any
real signature, so the artifact is fail-closed until instantiation. The placeholder is
properly disclosed (artifact:14-17; LIMITATIONS:78), so this is a wording correction, not
dishonesty: state both readings (fail-closed as shipped; fail-open relative to the source
once instantiated with the real owner).

**F-5 (class 1 completeness, non-blocking — fold into the revise touch) — `find_input` not named.**
The pascard LIMITATIONS section records the anti-spoof *consequence* (:74 "accepts a
look-alike UTxO the source rejects") but never names `expect Some(own_input) =
find_input(inputs, oref)` (factory.ak:32). Add one explicit entry (the cabol section's
"structural binding" framing, LIMITATIONS:36, is the accurate one for a spending entry).

**F-6 (advisory, citation precision) — LIMITATIONS:83 test citation partly inaccurate.**
"tests/factory_test.ak:114-154 (valid path mints exactly one product token; without-mint
and quantity-2 paths fail)": verified the file is 154 lines; within :114-154 are
`factory_spend_valid` (:114, `mint(True, 1, …)` :122) and `factory_spend_without_mint_fails`
(:136) ✓ — but the quantity-2 path is `factory_create_product_wrong_quantity` (:90-112,
`mint(True, 2, …)` :94) and it exercises the **product** policy (`product.product.mint`),
not the factory spend. Substance (exact-qty-1 mint semantics of `only_minted_token`) is
supported; correct the range/attribution when touching the file.

**F-7 (class 5 advisory) — license duality.**
Header/SOURCE.md say MIT per corpus row CC-0019 and the repo-root LICENSE (verified MIT,
"Copyright (c) 2025 Cardano Foundation"); `factory/onchain/aiken/aiken.toml:5` says
Apache-2.0 — the lane disclosed this (LIMITATIONS:83 uncertainty 4). Both permissive; no
GPL/AGPL (A8 ✓). Controller hygiene: reconcile the row-level license record as it did for
the CU-041 smoke F-4 carry.

**F-8 (advisory) — program-name convention.**
`CardanoFoundationTemplateFactory` drops the slug's truncated `-aike` suffix while
CU-017 keeps `Aiken` and CU-005/CU-041 drop theirs; no work-order pin found (waves/ holds
only W0). Within PAS-14 latitude; suggest the controller pin one convention before W1.

**F-9 (systemic, controller advisory — outside this verdict) — the pascard lane convention fails the gate fleet-wide.**
9 of 10 pilot pascard artifacts share the `plutus v3` + canonical-v2-body header and all
exit 1 at base for the same routing reason (§4 check 8; CU-017 fails at its multiline
record type, `36:1 [PC-PARSE]`); only CU-084 (declaration-free body) exits 0. Their
VERIFICATION rows carry the same `parse-rejected-route-prelock` label, which — per F-3's
analysis — mischaracterizes pascard failures (route-register bodies are not locked-surface
forms, and the locked-surface migration will not rescue canonical-v2 declarations). The
F-1/F-2 corrections likely generalize to the other eight failing artifacts; deciding
whether to fix them per-unit via revise mandates or via one campaign-level convention
correction is the controller's call. This review's verdict covers CU-019 pascard only.

## 7. A6 determination — a6_confirmed: **false**

Rubric §5 requires (a) the rejected form be sanctioned by locked fixture / Phase 8
authority / style guide, and (b) the failure be reproduced and logged. (b) holds
(§4 check 3; VERIFICATION.md matches byte-for-byte on exit and diagnostic line). (a)
fails: the rejected constructs are not locked-surface forms at all — the artifact uses
route-register forms in an unattested combination (F-1) plus a single-constructor case
dispatch that no authority sanctions and the canonical resolver affirmatively rejects
(F-2) — and the same route parses every sanctioned example (exit 0 ×9) and the corrected
artifact (T3 exit 0). Per rubric §5, an artifact "whose rejection stems from an
unsanctioned construct" is never credited; `accepted-pending-route` is unavailable.

## 8. What I did NOT check

- No `dune build` / `make` (prohibited); all parse runs used the pre-existing
  `_build/install/default/bin/pascard` binary (hashed in SHA256SUMS). No compile-to-UPLC
  or execution of the artifact; no execution of corpus code (read/hash only).
- The T1–T4 correction experiments ran via process substitution (pipes) because my write
  scope is this dossier only — they prove parse behavior of the corrected *shape*, not of
  a landed file; the revise lane must re-run the gate on the actual corrected artifact.
- `sidan-lab/vodka` helper sources (`only_minted_token`, `has_nft_strict`, `outputs_at/with`,
  `key_signed`) — not vendored in the snapshot (verified absent); their semantics rest on
  source comments + tests, as the lane disclosed. I did not fetch upstream.
- Campaign ledgers (`units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `catalogue-map.jsonl`,
  `STATUS.md`) — deliberately not opened (independence/bias control); the single exception is
  `campaign.lock.json`'s base-commit/route-baseline fields, read to verify the header pin.
- The other four CU-019 language artifacts (out of scope) and the concurrent pilot-r1
  sibling dossiers (independence); precedent consulted: the concluded CU-041 CABOL smoke-r2
  dossier only. Sibling pascard artifacts were parsed and header/body-inspected solely for
  the F-9 systemic note.
- Future post-migration route behavior — unverifiable at base commit; the A6 determination
  is made against base-commit mechanical reality and base-commit sanction registers.
- Phase 8 HTML read as extracted text, not rendered; no JS-driven content assumed.

## 9. Verdict

**REVISE** (round 1 of ≤2). Blocking: F-1, F-2 (class 2) with the exact corrections and
T3-verified target text above; F-3 (class 6, controller-side re-recording). Fold F-4/F-5
wording fixes and optionally F-6 into the same revise touch; F-7/F-8/F-9 are controller
advisories with no verdict impact. Classes 1 (as-shipped recording discipline), 3
(post-correction), 4, 5 pass. a6_confirmed: false. On a clean revise round the corrected
artifact should gate exit 0 and can be recorded **accepted** (route-clean, not
pending-route).
