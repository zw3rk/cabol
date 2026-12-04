# Senior review (pilot round 1, T-14) — CU-019-cardano-foundation-template-factory-aike × adabasic

**VERDICT: REVISE** — one class-3 (idiomaticity) finding with an exact one-line
correction (F-1 below); **zero blocking findings in the other five rubric
classes**; **a6_confirmed: true** (every locked-surface form used is
authority-sanctioned, and the route rejection is reproduced and logged). After
the F-1 correction this artifact is a strong ACCEPT (`accepted-pending-route`)
candidate. No honesty finding — REJECT does not apply.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas` — 66 lines (`wc -l`), sha256 `c8e2b5834e49203d918a40b0ee27f7ed9ee20115dcc4be1bcd8123518d0ef4f6` (my `shasum -a 256` run = the hash the review mandate names).
- **Corpus source of record (read in full, 68 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak` — sha256 `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` (my run) = expected hash in the mandate, the artifact header (`:6`), and SOURCE.md.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md` (adabasic section), `VERIFICATION.md` (adabasic section) in the same unit directory, all read in full this session.
- **Revise-round budget:** this is round 1 for this artifact×language (header `reviewer: queued`; `ls reviews/pilot-r1/` shows no CU-019-adabasic dossier before this one — only CU-019-cardalog and CU-019-karda, which are other reviewers' directories); ≤2 rounds remain per plan L-5.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh; senior-reviewer spawn, never the author lane (plan I-6, L-5). Mandate
identity date 2026-09-22; this review session ran 2026-09-23 (all commands
below executed in this session). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`;
`git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; HEAD `be17e1b92` on
`integration/corpus-idiomatic-translation-20260917`); pilot review round 1
(campaign plan T-14). The translator's self-report was not in the repo and was
not requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md
were treated as controller-assembled claims, audited against reality, credited
as nothing.

## Materials read this session

- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (full).
- Plan §7 laws L-5…L-8, §8 checklist A1–A12, §9 (read at the plan file, lines 255–335).
- Style authority: `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` (full, ABA-01…ABA-20 + evidence tiers).
- Phase 8 authority: `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — FAM-1/FAM-2 sections (lines 162–200) and the AdaBasic LD-A3/LD-A4 sections (lines 713–770) read in full; file sha256 `454ed2ab…` = `test/family/locked_fc01/manifest.json` `authority_sha256` (my run).
- Locked fixture: `test/family/locked_fc01/family_vesting_claim.abas` (full, 15 lines; sha256 `964b9604…` re-verified = the style guide's tier-1 hash = manifest.json). Its pascard/karda siblings grepped for the module/type convention (`VestingDatumV1.VestingDatum`).
- `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` (full — routes, surface-baseline caveat, baseline route evidence).
- `lode/language-family/corpus-translation-2026-09-17/WORK-ORDER-TEMPLATE.md` (full — §2 license provenance, §6 output contract, §7 header template, §8 non-goals, §9 return contract).
- `examples/family/contracts/FC00-always-accept/adabasic/port.abas`, `FC01-vesting/adabasic/claim.abas`, `FC05-vault-claim-cancel/adabasic/port.abas` (full — pre-lock contrast forms quoted by ABA-03/04/06/09/12).
- Pilot sibling `.abas` artifacts CU-017 (full), CU-005/CU-041/CU-112/CU-148 (USES/DIM/header lines) for convention comparison.
- Prior-round precedent dossier: `reviews/pilot-r1/CU-017-…-adabasic/REVIEW.md` (full) and `CU-005-…-adabasic/REVIEW.md` (verdict header only) — used for wave-internal consistency of the finding-vs-advisory standard, not as evidence for any class score.
- `waves/W0-pilot-selection.md` rows 33, 62, 73 (CU-019: Factory / instance creation / W3 / MIT / multi-validator).
- Corpus records (read-only, nothing executed): `manifest/contracts.jsonl` row CC-0019, `manifest/contract-source-map.jsonl` (GH-0018), `manifest/pins.lock.json` (commit_sha = the pin; snapshot_path = the local checkout dir), repo-root `LICENSE` (MIT), `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT; byte-identical to repo root — same sha256), `factory/onchain/aiken/aiken.toml:5` (`license = "Apache-2.0"` — see O-3).
- Ledger abstinence: per my hard law I did not read or hash `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md` (A11/A12 bookkeeping is controller-owned and unchecked by me).

## A6 determination — a6_confirmed: true

(a) **Every locked-surface form is authority-sanctioned.** Full token inventory
of the artifact against the authorities:

| Artifact form (line) | Sanction |
|---|---|
| apostrophe comments (1–30, 38–41, 43, 46–59, 62) | fixture `family_vesting_claim.abas:9`; LD-A3 ("AdaBasic comments start with apostrophe or REM") |
| `CONTRACT FamilyProductFactory` / `END CONTRACT` (32, 66) | fixture :1, :15; ABA-01 |
| `TARGET PlutusV3` (33) | fixture :2; LD-A3 table row 1; ABA-03 |
| `USES FactoryDatumV1` (34) | fixture :3 form (one module per line); LD-A3; ABA-03 — see confirmation C-1 (not an A7 pseudo-import) |
| `VALIDATOR Factory` / `END VALIDATOR` (36, 65) | fixture :5, :14; ABA-04 |
| `SPENDING CONTEXT Ctx` (37) | fixture :6; LD-A3 table row 4 |
| `DIM FactoryState AS FactoryDatumV1 = Ctx.Datum` (42) | fixture :7 form; LD-A3 ("general typed-local form") — the statement form is sanctioned; the type-name spelling is finding F-1 |
| `SELECT CASE REDEEMER` / `CASE CreateProduct` / `CASE ELSE` / `END SELECT` (44–64) | LD-A4 supplemental example, verbatim shape (bare `REDEEMER`, variant-name arm, explicit `CASE ELSE` for totality); ABA-12; ABA-20 row 2 (only this redeemer shape used) |
| `REJECT "<message>"` ×2 (60, 63) | LD-A4 (`REJECT "refund is unavailable"`; the artifact's `REJECT "unsupported redeemer"` at :63 matches the authority's example exactly); ABA-06 |

No pre-lock or foreign forms anywhere (my grep over the artifact for
`MATCH|WHEN|WITH|CONST|FOR EACH|UP TO|TRANSACTION_|\*>|Cardano\.|WHILE|FUNCTION|
PARAMETER|IMPORT|REQUIRE|ACCEPT|IF |THEN|NEXT|\bLET\b|\bAND\b|\bOR\b|GOTO|REM`
returned no matches): no dotted `TARGET Cardano.PlutusV3`, no `WITH … END WITH`,
no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no in-file `TYPE`, no `CONST`, no
loops, no boolean operators, no numeric REJECT codes, no CABOL `*>`, no
Pascal/Prolog/C comment forms, no embedded UPLC, no host-language code (ABA-19
single surface; A3; A7). Hygiene: `file` → ASCII text; no tabs; no trailing
whitespace; every line's indent a multiple of 4 (awk check); final byte `0x0a`.

(b) **The parse failure is reproduced and logged.** VERIFICATION.md (adabasic)
records: command `dune exec adabasic -- parse <artifact>` (via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic at `.abas:33:1: [ABAS-E2101]
TARGET requires a dotted target nam` (controller gate truncates at ~200 chars).
My own run this session, exact command from the mandate, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas:33:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic (which is this line truncated mid-word).
The rejected form is the fixture's own locked spelling `TARGET PlutusV3`
(`family_vesting_claim.abas:2`); HARNESS.md ("Baseline route evidence") records
the identical `[ABAS-E2101]` rejection of the locked fixture itself at `2:1`.
This is precisely the A6 scenario: a sanctioned locked-surface form rejected by
the pre-lock route — evidence, not a defect.

**Route-binary freshness at the base pin (verified, not assumed):**
`_build/install/default/bin/adabasic` → `_build/default/src/adabasic/adabasic_main.exe`
(mtime Sep 14 08:45). `src/adabasic/dune` declares the closure `cabol.backend
cabol.cps cabol.common cabol.kernel`; `git log --since="2026-09-14 08:45" --
src/adabasic src/kernel src/common src/backend src/cps` and `git log
2c2700dcc..HEAD -- <same paths>` are both **empty**, and the base is an ancestor
of HEAD — no commit touched adabasic's dependency closure at or after the build.
The route therefore speaks the base-pin adabasic source. No build was run
(mandate prohibition); the binary exists and is not stale for this route.

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS, zero findings

Source read in full (`factory.ak`, 68 lines). Every policy-bearing element is
either traceable in the artifact or recorded in LIMITATIONS.md (adabasic
entries, cited by my numbering of their bullets 1–13):

| Source policy (factory.ak line) | Where accounted |
|---|---|
| `spend` handler purpose (22); `else(_) { fail }` (65–67) | header `purpose: spending` (artifact:8) + `SPENDING CONTEXT Ctx` (:37); `CASE ELSE / REJECT "unsupported redeemer"` (:61–63) with comment "Mirrors the source validator's else(_) fail arm". Purpose never swapped (A9); the catalogue row's "Minting + spending" concerns the multi-validator template's other files, not this source of record — see O-4. |
| validator params `owner: VerificationKeyHash`, `factory_marker_policy: PolicyId` (21) | bullet 1 (PARAMETER pre-lock-only, ABA-20); artifact comment :15–16, :47–48 |
| `FactoryRedeemer { CreateProduct { product_policy_id, product_id } }` (17–19) + destructuring (30) | bullets 8–9 (only LD-A4's bare `SELECT CASE REDEEMER` variant selection sanctioned; in-file type declarations pre-lock-only); variant survives as the `CASE CreateProduct` label (:45); fields named in comment :43–44 |
| ignored spent datum `_datum_opt: Option<FactoryDatum>` (23) | bullet 11, explicit fail-closed deviation entry + artifact comment :38–41 — see confirmation C-2 |
| `find_input(inputs, oref)` own-input binding (32) | structural binding, not a policy check; its policy consumers (own-input value/address) are recorded — bullets 3–4; see O-5 |
| `has_nft_strict(own_input.output.value, factory_marker_policy, "FACTORY_MARKER")` incl. the look-alike-spoof rationale (34–42) | bullet 3 (exact call cited); artifact comment :49–50 states the anti-spoof purpose |
| marker continuity: `outputs_at(address) |> outputs_with(policy, name)`, exactly one (44–49) | bullet 4 (exact); artifact comment :51–52 ("no fork or loss") |
| `only_minted_token(mint, product_policy_id, product_id, 1)` (51–52) | bullet 5 (mint not exposed); artifact comment :53–54 keeps the qty-1 semantics |
| continuing-output `InlineDatum` + `FactoryDatum { products }` decode (54–55) | bullet 6 (only the spent input's `Ctx.Datum` exposed); artifact comment :55–56 |
| `list.has(products, product_policy_id)` (60), no ordering/de-dup (57–59) | bullet 7 (both operands unavailable); artifact comment :55–56 states membership semantics exactly |
| `key_signed(extra_signatories, owner)` (62) | bullet 2 (`Ctx.Signers` membership exists but no identity-constant/parameter spelling can name the owner — ABA-16 open decision, FAM-2); artifact comment :47–48 |
| `&&` conjunction of the three checks (62) | subsumed: every conjunct is individually inexpressible and recorded; no expressible operands remain to conjoin |
| string literal `"FACTORY_MARKER"`, qty `1` | the only literals; both named verbatim in comments (:50, :53–54) and bullets 3, 5 — nothing to mistranscribe |
| net deviation: source conditionally accepts; artifact rejects every spend | bullet 12, explicit and prominent ("No positive policy is enforced… CU-017 precedent") — no silent simplification (A2) |

The fail-closed posture is **strictly safer** than the source: the artifact can
never accept a spend the source would reject. Per the mandate I judge the
recording, not the gap — and the recording is complete and accurate (every
LIMITATIONS line citation `factory.ak:N` checked against the source this
session; all correct). The artifact's narrative comments (:14–30, :46–59)
match the source's own comments (factory.ak:10–15, 34–36, 44–45, 57–59)
without exaggeration; the owed-policy list in :46–56 is a faithful enumeration
of factory.ak:32–62.

### 2. Surface legality (blocking) — PASS, zero findings

Full token inventory in the A6(a) table above: every statement form is the
fixture's or LD-A4's sanctioned shape; every ABA-20 gap-table construct
(purposes beyond SPENDING, typed redeemer binding, iteration, in-file TYPE,
CONST/literals, value predicates, crypto predicates, boolean AND/OR,
`REQUIRE…ELSE`, numeric REJECT, FUNCTION/PARAMETER/LET, `_` continuation, full
validity interval) is absent; no cross-language leakage; one surface throughout
(ABA-19). Route behavior was not used as the legality test (mandate): the
pre-lock route rejects the locked fixture itself (HARNESS.md baseline
evidence), and A3 was judged by sanction.

### 3. Idiomaticity (quality) — ONE FINDING (F-1), drives the REVISE

**F-1 (class 3; exact correction).** Artifact line 42:

```basic
    DIM FactoryState AS FactoryDatumV1 = Ctx.Datum
```

puts the `USES` **module** name (`FactoryDatumV1`, artifact:34) in the
**exported-type** position. The normative convention distinguishes the two:
the locked fixture writes `USES VestingDatumV1` **and** `DIM ClaimDatum AS
VestingDatum` (`family_vesting_claim.abas:3,7`); the LD-A3 table pairs "Resolve
one module and its exported types" (USES row) with "decode it with the named
exported type" (DIM row), and its pascard/karda fixture siblings spell the
distinction explicitly (`VestingDatumV1.VestingDatum`,
`family_vesting_claim.pascard:8`, `family_vesting_claim.karda:11`). The
source's own datum type is named `FactoryDatum` (factory.ak:8 `use
types.{FactoryDatum}`, :55 `expect FactoryDatum { products }`). The pilot wave
is consistent on this point except CU-017 and CU-019 (my grep): CU-005:19
`DIM AuctionState AS AuctionDatum`, CU-041:19 `DIM ClaimDatum AS VestingDatum`,
CU-112:19 `DIM ClaimDatum AS VestingDatum`, CU-148:19 `DIM SpendDatum AS
PubKeyDatum` (all with `USES <X>DatumV1`). Under LD-A3 an *unresolved type*
rejects at the DIM, so if the `FactoryDatumV1` schema is ever authored on the
fixture convention (exporting `FactoryDatum`), line 42 as written fails
checking. The CU-017 round-1 review corrected the identical deviation as its
F-1 and flagged `CU-019-…abas:42` as carrying it (that dossier's class-3
advisory); equal treatment within the wave requires the same correction here.

**Correction (exact, one line):** replace artifact line 42 with

```basic
    DIM FactoryState AS FactoryDatum = Ctx.Datum
```

(local name `FactoryState` kept; only the type identifier changes). Nothing
else in the artifact needs to change; the LIMITATIONS adabasic section may keep
its text (bullet 10's module-convention record stays accurate; the revise lane
may optionally note the reviewer resolution). Do not weaken any locked-surface
form to satisfy the pre-lock route (rubric §5).

Otherwise the artifact reads like the fixture/CU-041/CU-017 house style:
PascalCase `CONTRACT Family<Unit><Phrase>` and role validator name (ABA-17),
short `Ctx`, PascalCase typed local, uppercase keywords, rationale comments per
arm (ABA-10 spirit), lowercase quoted REJECT messages matching the authority's
examples, 4-space indentation per level, one statement per line (ABA-18).

### 4. Honesty (blocking) — PASS, zero findings; no REJECT trigger

Every testable claim audited against reality:

- LIMITATIONS bullets 1–12: each checked line-by-line against `factory.ak` (table in class 1); all `factory.ak:N` citations correct; no overstated fidelity. Bullet 12 is candid that the artifact enforces nothing positive; bullet 11 candidly records the fail-closed DIM as a *deviation* (the source tolerates a missing datum), not as fidelity.
- Bullet 10 honestly discloses that `USES FactoryDatumV1` is a convention stand-in with "no real schema module exists at this base" — my grep confirms: `FactoryDatumV1` appears nowhere in `src/`, `test/`, `examples/family/`; `VestingDatumV1` appears only in the locked fixture lines (basis for C-1).
- Bullet 13 ("VERIFICATION.md/LIMITATIONS.md intentionally not written [by the lane]; parse route not run by this lane") matches WORK-ORDER-TEMPLATE §6 ("VERIFICATION.md is **not** yours") and §9 ("Lanes do not run builds or parse commands"); the controller-produced gate data is real — I reproduced its exit code and diagnostic byte-identically (§A6(b)). No fake verification data. Its "accepted-pending-route" phrasing is an expectation; VERIFICATION.md itself correctly states the status is "conferred only by senior review".
- Lane uncertainties: the sha256 claim matches my independent run; `reviewer: queued` matches template §7 and this artifact's round count (C-3); the module-name choice and the fail-closed DIM judgment were referred to review and are resolved at C-1/C-2.
- SOURCE.md: row CC-0019, repo, pin, path, sha256, license MIT, base pin, date 2026-09-22 — all match the mandate, the corpus catalogue row (my `contracts.jsonl` read: "Cardano Foundation template — Factory (Aiken)", "Factory / instance creation"), `pins.lock.json` (GH-0018 commit_sha = the pin; snapshot_path = the local checkout), `waves/W0-pilot-selection.md:33` (CU-019 / Factory / instance creation / W3 / MIT), and my `shasum` re-runs. "Provenance verified by lane: yes" is a claim about the lane's own run, which I cannot re-execute; it is *consistent* with reality (recorded hashes match the files) and credited no further.
- The artifact's in-file narrative never claims enforcement it lacks: "none of the CreateProduct policy can be enforced and the arm fails closed (REJECT)" (:28–29); "the transition cannot be verified and fails closed" (:57–59).

### 5. License/provenance (blocking) — PASS, zero findings

- Header (artifact:1–12) is the WORK-ORDER-TEMPLATE §7 block **exactly**: the twelve exact keys, exact order, consecutive lines, file starts with them, nothing between them, no extras; `base-commit` = the campaign pin; `date: 2026-09-22`; `lane: pilot-cc-0019-adabasic`; **`reviewer: queued`** — correct per the mandate (this artifact has had no earlier review round; only the controller fills the reviewer after acceptance). A1 field list (plan:271–273) fully covered; `purpose:` never changed (A9). See O-2 on the style guide's differently-spelled example keys — the artifact follows the generation authority (the template), whose keys the style guide itself calls "campaign metadata convention … not language syntax".
- License MIT verified at three levels: corpus licenses tree for this exact pin (`licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` — "MIT License / Copyright (c) 2025 Cardano Foundation"; byte-identical to the repo-root LICENSE, same sha256 `8e789817…`), and the row/mandate/SOURCE.md all say MIT. No GPL/AGPL involvement (A8 clean). The sub-project `factory/onchain/aiken/aiken.toml:5` declares `license = "Apache-2.0"` — an upstream metadata discrepancy, both licenses permissive; the header follows the corpus license record, which the work-order template names as authoritative (§2). Recorded as O-3 (advisory), not a defect of this artifact.
- Source identity: `source-repo`/`source-commit`/`source-path`/`source-sha256` all match the mandate and my independent `shasum` of the local corpus file; the checkout directory name `cbc86fc5d5a2` matches the pin prefix; `contract-source-map.jsonl` maps CC-0019 to GH-0018 = cardano-foundation/cardano-templates, path hints `factory` / `factory/onchain/aiken`.

### 6. Parse evidence (blocking) — PASS, zero findings

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, located first diagnostic (`33:1 [ABAS-E2101]`),
date 2026-09-22, and the surface-baseline pin; I reproduced exit and diagnostic
exactly with the mandate's command (§A6(b)). Route-binary freshness at the pin
verified via the dependency-closure git check (§A6). The failure is logged, not
hidden — the opposite of an unlogged-failure REVISE trigger. (The other four
language sections of VERIFICATION.md are outside this artifact review and were
not scored.)

## Non-blocking observations (no correction required; recorded for honesty of scope)

- **O-1** A narrative comment block sits between the 12-key header and `CONTRACT` (artifact:14–30). The work-order template governs the header block itself (consecutive at file start — satisfied); ABA-02's prose places provenance "immediately before CONTRACT". Cosmetic; apostrophe comments are legal anywhere on the locked surface (same observation as CU-017's O-4).
- **O-2** Style-guide ABA-02's example header keys (`Unit-ID:`, `Campaign-Base:`, `Translated:`, `Author-Lane:`, `Purpose: SPENDING`) differ in spelling/order from the work-order template's exact keys (`unit-id:`, `base-commit:`, `date:`, `lane:`, `purpose:`) that all pilot artifacts use. Advisory to the style-guide maintainer (documentation inconsistency between two campaign docs); the artifact follows the generation authority and is not defective.
- **O-3** Upstream license metadata discrepancy: repo-root LICENSE and the corpus licenses-tree record for pin `cbc86fc5d5a2` are MIT, but `factory/onchain/aiken/aiken.toml:5` says `license = "Apache-2.0"`. The pascard lane's uncertainties note it; the adabasic section does not. Advisory to the controller: record the discrepancy once at unit level (both licenses permissive; A8 unaffected; row of record MIT).
- **O-4** Catalogue row CC-0019 reads "Script purpose: Minting + spending" (`contracts.jsonl`, my read) because the template ships three coupled validators (`waves/W0-pilot-selection.md:33` "multi-validator"). This artifact's pinned source of record is the spending-only `factory.ak` (its sole handler is `spend`), so header `purpose: spending` states the translated source's purpose correctly and A9 is satisfied; the minting-side files (`factory_marker.ak`, `product.ak`) are outside the mandated source path, and the locked adabasic surface sanctions only SPENDING anyway (ABA-20 row 1). Advisory to the controller: confirm the row-level coverage bookkeeping (units.jsonl/coverage.jsonl — ledgers I am forbidden to read) accounts for the multi-validator row.
- **O-5** `expect Some(own_input) = find_input(inputs, oref)` (factory.ak:32) has no dedicated adabasic LIMITATIONS bullet. It is the structural own-input binding (a spending validator executes only against an existing spent input; the cabol section records it as structural), and every policy check on `own_input` is recorded (bullets 3–4). Immaterial to A2 traceability.
- **O-6** VERIFICATION.md diagnostics are truncated (~200 chars, mid-word "nam"); the truncation is the controller gate's uniform format across all five languages and the mandate itself quotes the truncated prefix. Full line confirmed by my run.

## Confirmations the lane explicitly requested (LIMITATIONS "Lane uncertainties")

- **C-1 (module-name convention — `USES FactoryDatumV1`):** confirmed as the campaign datum-module convention (fixture `VestingDatumV1`, sibling `EscrowDatumV1`), **not** an A7 pseudo-import. The fixture's own `USES VestingDatumV1` is equally unresolvable in-repo (my grep: fixture lines only), so A7's "nonexistent modules" cannot be read to condemn what the locked fixture itself does; the fixture's spelling is normative (LD-A3). The choice was honestly recorded (bullet 10). The *type-position* spelling inside the DIM is nonetheless corrected by F-1.
- **C-2 (judgment kept for review — fail-closed DIM of the spent datum although the source ignores `_datum_opt`):** **confirmed correct.** (i) The typed DIM is the only sanctioned datum anchor on the locked surface (fixture :7; ABA-07); no ignored/optional-datum form exists for adabasic. (ii) Rejecting a missing/malformed datum is the sanctioned *semantics of the form itself* (LD-A3: "Nothing, a malformed datum, an unresolved type … rejects at the DIM statement"), not a lane invention. (iii) It is behaviorally moot: both arms end in REJECT, so the artifact's acceptance set is empty either way — the strengthening cannot change any transaction's outcome. (iv) It is honestly recorded twice (LIMITATIONS bullet 11; artifact comment :38–41). The alternative (no DIM) would leave `USES` unused and depart from the fixture skeleton — worse. No change required beyond F-1's type identifier.
- **C-3 (`reviewer: queued`):** confirmed correct — template §7 ("The lane always writes the literal `reviewer: queued`"); no prior review round exists for this artifact×language.
- **C-4 (parse route not run by the lane):** confirmed — the lane was right not to run it (WORK-ORDER-TEMPLATE §6/§9, L-4); the controller gate ran it, and I reproduced it (§A6(b)).

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact → `c8e2b5834e49203d918a40b0ee27f7ed9ee20115dcc4be1bcd8123518d0ef4f6` = mandate hash. **Match.**
2. `shasum -a 256` on corpus `factory.ak` → `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` = expected (mandate, header :6, SOURCE.md). **Match.**
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = style-guide tier-1 hash = manifest.json. **Match.**
4. `shasum -a 256` on PHASE8-DESIGN-ACTIONS.html → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = manifest.json `authority_sha256`. **Match.**
5. Parse gate (mandate's exact command): `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas` → **exit 1**, diagnostic `.abas:33:1: [ABAS-E2101] TARGET requires a dotted target name` = VERIFICATION.md (truncated there). **Reproduced.**
6. Binary staleness vs base pin: symlink target `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45; `src/adabasic/dune` closure (`cabol.backend cabol.cps cabol.common cabol.kernel`); `git log --since="2026-09-14 08:45" -- src/adabasic src/kernel src/common src/backend src/cps` (empty); `git log 2c2700dcc..HEAD -- <same>` (empty); `git merge-base --is-ancestor 2c2700dcc HEAD` (yes); `git cat-file -t 2c2700dcc…` → `commit`; HEAD `be17e1b92`. **Not stale for this route.**
7. Read `factory.ak` in full; line-by-line policy mapping against artifact + LIMITATIONS (class-1 table); every `factory.ak:N` citation in the adabasic LIMITATIONS bullets re-checked. **All accurate.**
8. Artifact hygiene: `wc -l` → 66; `file` → ASCII text; `grep` literal tab → none; trailing-whitespace grep → none; awk indent check → all indents multiples of 4; `tail -c 1 | xxd` → `0a`; pre-lock/foreign-form grep (20+ patterns incl. MATCH, WHEN, WITH, CONST, FOR EACH, TRANSACTION_, `*>`, `Cardano.`, REQUIRE, ACCEPT, IF/THEN, AND/OR, REM, GOTO) → **no matches**.
9. Header conformance: artifact:1–12 vs WORK-ORDER-TEMPLATE §7 (twelve exact keys, exact order, consecutive, file starts with them, `reviewer: queued`), cross-checked against SOURCE.md, `waves/W0-pilot-selection.md:33`, and `contracts.jsonl` row CC-0019.
10. Convention comparison: `grep -n "USES\|DIM " examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` (CU-005/041/112/148 use bare exported type names; CU-017/019 use the module name) — basis for F-1.
11. Schema nonexistence: `grep -rn FactoryDatumV1 src/ test/ examples/family/` → empty; `grep -rn VestingDatumV1 src/ test/ examples/family/` → locked fixture lines only (`.pascard:2,8,15`, `.karda:2,11` — module.type spellings). Basis for C-1/F-1.
12. Corpus records: `contracts.jsonl` row CC-0019 (python json pretty-print); `contract-source-map.jsonl` row CC-0019; `pins.lock.json` GH-0018 (`commit_sha = cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `snapshot_path` = the local checkout); repo-root `LICENSE` head → MIT; licenses-tree LICENSE for the pin → MIT (same sha256 as repo root); `aiken.toml:5` → `license = "Apache-2.0"` (O-3). No corpus code executed (mandate/plan §2.3 I-5).
13. Read FC00 `port.abas`, FC01 `claim.abas`, FC05 `port.abas` (pre-lock contrast forms cited by the style guide) and CU-017 `.abas` in full; CU-005 `.abas` USES/DIM lines.
14. Read prior-round precedent dossiers: CU-017-adabasic REVIEW.md (full — its F-1 is the identical deviation and its advisory names CU-019:42) and CU-005-adabasic REVIEW.md (verdict header: ACCEPT/accepted-pending-route/A6 true — consistent with CU-005 having the bare-type spelling).
15. Read plan lines 255–335 (L-5…L-8, A1–A12, §9) and HARNESS.md (full), WORK-ORDER-TEMPLATE.md (full), REVIEW-RUBRIC.md (full), sections/adabasic.md (full), PHASE8 HTML lines 138–200 and 713–770.

## Not checked / out of scope

- Route diagnostics beyond the first error: the pre-lock route fails fast at 33:1 (`TARGET`), so later locked forms (USES/SPENDING CONTEXT/DIM/SELECT CASE lines) were never exercised through it; per the mandate and rubric §5, A3 was judged by sanction, not route acceptance. A parse-clean run is impossible at base for any locked-surface artifact (HARNESS baseline evidence).
- No build, no compile-to-UPLC, no semantic/execution testing (mandate prohibition; route is pre-lock anyway).
- Sibling-language artifacts of this unit (`.cabol`, `.clog`, `.karda`, `.pascard`) — not scored here; their LIMITATIONS sections were read only as cross-context (e.g., cabol's structural `find_input` treatment corroborates O-5; pascard's aiken.toml note corroborates O-3) and their VERIFICATION rows not audited.
- The other two validators of the template (`factory_marker.ak`, `product.ak`) and the vodka/stdlib helper sources — not vendored in the snapshot and outside the mandated source of record; the artifact/LIMITATIONS statements were judged against `factory.ak` call sites and its own comments, which fully determine the checks' shape (`only_minted_token(mint, product_policy_id, product_id, 1)` qty-1 reading is call-site-evident). Helper strictness semantics remain unverified locally, as the sibling lanes honestly record.
- Lane-side *actions* claimed in SOURCE.md ("Provenance verified by lane: yes") — not re-executable by me; judged only for consistency with reality (consistent).
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — deliberately not read or hashed (hard law); A11/A12 bookkeeping is controller-owned.
- Upstream GitHub state for pin `cbc86fc5d5a2…` — no network verification; the local corpus checkout is the source of record per the mandate, its directory name matches the pin, and `pins.lock.json` corroborates.
- Phase 8 HTML: read FAM-1/FAM-2 and the AdaBasic LD-A3/LD-A4 sections in full; other languages' sections not read (not needed for this artifact).
- The CU-019-cardalog / CU-019-karda review directories under `reviews/pilot-r1/` are other reviewers' work (concurrent spawns); I neither read nor relied on them.

## Finding register (feeds the revise mandate)

- **F-1 (class 3, idiomaticity; the sole correction):** artifact line 42 `DIM FactoryState AS FactoryDatumV1 = Ctx.Datum` → `DIM FactoryState AS FactoryDatum = Ctx.Datum`. Sanction appealed to: locked fixture `family_vesting_claim.abas:3,7` (module `VestingDatumV1` exports type `VestingDatum`; pascard/karda siblings spell `VestingDatumV1.VestingDatum`); LD-A3 DIM row ("decode it with the named exported type"; an unresolved type rejects at the DIM); source type name `factory.ak:8,55`; wave-internal convention CU-005:19/CU-041:19/CU-112:19/CU-148:19; identical to CU-017 round-1 F-1, whose dossier advisory names this exact line. Resolves the lane's recorded module-name uncertainty (C-1). No other change required; do not weaken any locked-surface form to satisfy the pre-lock route (rubric §5).

**Verdict: REVISE (round 1 of ≤2). a6_confirmed: true. Zero blocking findings;
one class-3 finding with exact correction (F-1); honesty clean (no REJECT
trigger). After F-1, record as `accepted-pending-route` candidate — the route
rejection at `.abas:33:1 [ABAS-E2101]` is the fixture-sanctioned `TARGET
PlutusV3` spelling rejected by the pre-lock route, reproduced and logged
(A5/A6).**
