# Senior re-review (pilot round 2, final for this artifact) — CU-019-cardano-foundation-template-factory-aike × adabasic

**VERDICT: ACCEPT** — coverage `accepted-pending-route`. The single round-1
correction (F-1) is applied **exactly** as prescribed and is the only change to
the artifact bytes; all six rubric classes pass on the revised artifact;
**a6_confirmed: true** (every locked-surface form is authority-sanctioned and
the route rejection is reproduced and logged); **parse_clean_confirmed: false**
(exit 1, `parse-rejected-route-prelock` — A6 evidence, not a defect). No
honesty finding; no escalation needed.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas` — 66 lines (`wc -l`), sha256 `94d7a27bb0aacf008e2cbaab4986dd4c536eebb5ab5790a1fe8a1f69dac1c2ce` (my `shasum -a 256` run = the hash the round-2 mandate records).
- **Corpus source of record (read in full this session, 68 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/onchain/aiken/validators/factory.ak` — sha256 `da24a7a4e1d048a877dfd3113ae598259b80f22b44931ff225202c312d497b9d` (my run) = artifact header `:6` = SOURCE.md = the round-1 dossier pin. No corpus code executed (mandate/plan §2.3 I-5).
- **Companions audited as claims (none credited as proof):** `SOURCE.md` (unchanged since round 1 — my hash `ae50eb28…` = the round-1 SHA256SUMS pin), `LIMITATIONS.md` (adabasic section unchanged; cabol/cardalog/pascard sections extended by the revise — outside this review), `VERIFICATION.md` (regenerated 2026-09-23; adabasic row re-audited below).
- **Round-1 dossier (read in full):** `reviews/pilot-r1/CU-019-cardano-foundation-template-factory-aike-adabasic/REVIEW.md` (my hash `e9710065…`), verdict REVISE with exactly one class-3 finding F-1 and its exact one-line correction; zero blocking findings in the other five classes; a6_confirmed true.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh; senior-reviewer spawn, never the author or revise lane (plan I-6, L-5);
identity date 2026-09-23; pilot RE-REVIEW round 2 (plan L-5: revise round 1 of
≤2 consumed — this is the final round for this artifact). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`;
`git merge-base --is-ancestor … HEAD` → yes; HEAD `1554b07912d4543483148e340ef2c6b3c948974e`
on `integration/corpus-idiomatic-translation-20260917`). The translator's
self-report was not available and was not requested (bias control, plan §9);
SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims against
reality. All commands below were executed in this session from
`/Users/angerman/Projects/zw3rk/cabol`.

## Materials read this session

- Rubric `REVIEW-RUBRIC.md` (full — six classes, verdict rules, §5 surface-baseline caveat); my hash `cf881b7a…` = the round-1 pin (authority unchanged).
- Plan laws: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` L-5 tail…L-8 and checklist A1–A11 (read at the plan file, lines 255–300); my hash `db1f7131…` = the round-1 pin.
- Style authority `sections/adabasic.md` (full, ABA-01…ABA-20 + evidence tiers); hash `61676010…` = the round-1 pin.
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`: FAM-1/FAM-2 (lines 160–201) and LD-A3/LD-A4 (lines 705–764) read in full; hash `454ed2ab…` = the round-1 pin = `test/family/locked_fc01/manifest.json` `authority_sha256` per the round-1 dossier (manifest hash `697ee0c9…` = the round-1 pin).
- Locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (full, 15 lines; hash `964b9604…` re-verified = the style guide's tier-1 hash); its pascard/karda siblings grepped (`VestingDatumV1.VestingDatum` at `.pascard:2,8,15`, `.karda:2,11`).
- `HARNESS.md` (full; hash `2bed4901…` = round-1 pin) — routes, surface-baseline caveat, and the baseline evidence line `adabasic parse — exit 1, 2:1 [ABAS-E2101] TARGET requires a dotted target name` against the locked fixture itself.
- `WORK-ORDER-TEMPLATE.md` (full; hash `eb51c94d…` = round-1 pin) — §6 output contract, §7 exact header keys, §9 return contract.
- `waves/W0-pilot-selection.md` CU-019 row (line 33; hash `38f81c9e…` = round-1 pin).
- Corpus records (read-only): `manifest/contracts.jsonl` row CC-0019, `manifest/contract-source-map.jsonl` row CC-0019, `manifest/pins.lock.json` GH-0018, repo-root `LICENSE`, `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE`, `factory/onchain/aiken/aiken.toml:5` — all five hashes match the round-1 pins.
- Round-1 dossier REVIEW.md + SHA256SUMS (full).
- Ledger abstinence: per my hard law I did not read or hash `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md` (A11/A12 are controller-owned). I also did not touch `src/`, `test/`, `Makefile`, or the locked-surface-migration ledger (reads only where cited above); no `dune build`/`make` was run.

## Round-1 correction verification (procedure step 1)

Round 1 prescribed exactly one correction:

> **F-1 (class 3, idiomaticity; the sole correction):** artifact line 42
> `DIM FactoryState AS FactoryDatumV1 = Ctx.Datum` → `DIM FactoryState AS
> FactoryDatum = Ctx.Datum` … (local name `FactoryState` kept; only the type
> identifier changes). Nothing else in the artifact needs to change.

**Verified applied exactly.** Provenance chain established by my own git runs
(read-only):

1. `git show be17e1b92:<artifact> | shasum -a 256` → `c8e2b5834e49203d918a40b0ee27f7ed9ee20115dcc4be1bcd8123518d0ef4f6` = the round-1 dossier's SHA256SUMS pin (the as-then-reviewed bytes).
2. `git show 2a316f449:<artifact> | shasum -a 256` → `94d7a27b…` = the worktree file = the mandate's recorded hash; `git log --follow` shows only these two commits for the file, and the worktree is clean for it — the bytes I review are the revise-commit bytes.
3. `diff <(git show be17e1b92:<artifact>) <worktree artifact>` → **exactly one changed line**:

```
42c42
<     DIM FactoryState AS FactoryDatumV1 = Ctx.Datum
---
>     DIM FactoryState AS FactoryDatum = Ctx.Datum
```

The new line 42 is character-for-character the prescribed replacement
(4-space indent kept, local name `FactoryState` kept, only the type identifier
changed). Not "differently-but-equivalently" — *identically*. No other line
touched, so every round-1 class finding of "zero" carries onto unchanged bytes
and was re-verified anyway (§ below).

**Sanction re-confirmed independently (not taken from round 1):** the locked
fixture writes `USES VestingDatumV1` (`family_vesting_claim.abas:3`) **and**
`DIM ClaimDatum AS VestingDatum = Ctx.Datum` (`:7`); LD-A3
(`PHASE8-DESIGN-ACTIONS.html:719,722,725-727`) defines the USES row as
"Resolve one module and its exported types" and the DIM row as "decode it with
the **named exported type**", with "an unresolved type … rejects at the `DIM`
statement"; the fixture siblings spell the module/type distinction explicitly
(`VestingDatumV1.VestingDatum`, `.pascard:8,15`, `.karda:11`). The source's own
datum type is `FactoryDatum` (`factory.ak:8` `use types.{FactoryDatum}`, `:55`
`expect FactoryDatum { products }`). My wave grep
(`grep -n "USES \|DIM " examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas`)
now shows **all six** pilot artifacts consistent: CU-005 `AuctionDatumV1`/`AuctionDatum`,
CU-017 `EscrowDatumV1`/`EscrowDatum` (same F-1 corrected there), CU-019
`FactoryDatumV1`/`FactoryDatum`, CU-029 `SimpleTransferDatumV1`/`SimpleTransferDatum`,
CU-041 & CU-112 `VestingDatumV1`/`VestingDatum`, CU-148 `PubKeyDatumV1`/`PubKeyDatum`.
The corrected spelling is the fixture-isomorphic, wave-consistent form.

**Companion handling matches the round-1 instruction.** Round 1 said the
LIMITATIONS adabasic section "may keep its text (bullet 10's module-convention
record stays accurate; the revise lane may optionally note the reviewer
resolution)". My `git diff be17e1b92 1554b0791 -- …/LIMITATIONS.md` shows the
adabasic section (bullets 1–13 and the lane-uncertainties paragraph) is
unchanged; the additions are in the cabol/cardalog/pascard sections (other
reviewers' artifacts). Bullet 10 remains accurate post-correction — the USES
module name is still `FactoryDatumV1` and its parenthetical "(source imports
types.{FactoryDatum}, factory.ak:8)" now matches the artifact's DIM spelling
exactly. No locked-surface form was weakened anywhere in the file (diff is the
one line; rubric §5 honored).

## A6 determination — a6_confirmed: true

**(a) Every locked-surface form is authority-sanctioned.** Full token inventory
of the revised artifact against the authorities (re-derived this session):

| Artifact form (line) | Sanction |
|---|---|
| apostrophe comments (1–30, 38–41, 43, 46–59, 62) | fixture `:9`; LD-A3 ("AdaBasic comments start with apostrophe or REM", HTML:743-744) |
| `CONTRACT FamilyProductFactory` / `END CONTRACT` (32, 66) | fixture `:1,:15`; ABA-01 |
| `TARGET PlutusV3` (33) | fixture `:2`; LD-A3 table row 1 (HTML:718); ABA-03 |
| `USES FactoryDatumV1` (34) | fixture `:3` form (one module per line); LD-A3 (HTML:719,742-743); ABA-03 — round-1 C-1 stands: the fixture's own `USES VestingDatumV1` is equally unresolvable in-repo (my grep: `VestingDatumV1` appears only in the locked fixture lines; `FactoryDatum` appears nowhere in `src/ test/ examples/family/`), so A7's "pseudo-import of nonexistent modules" cannot condemn what the locked fixture itself does |
| `VALIDATOR Factory` / `END VALIDATOR` (36, 65) | fixture `:5,:14`; ABA-04 |
| `SPENDING CONTEXT Ctx` (37) | fixture `:6`; LD-A3 table row 4 (HTML:721) |
| `DIM FactoryState AS FactoryDatum = Ctx.Datum` (42, **corrected**) | fixture `:7` form — now with the exported-type identifier exactly as the fixture and LD-A3 DIM row require; ABA-07 |
| `SELECT CASE REDEEMER` / `CASE CreateProduct` / `CASE ELSE` / `END SELECT` (44–64) | LD-A4 supplemental example verbatim shape (HTML:753-760: bare `REDEEMER`, variant-name arm, explicit `CASE ELSE` for totality, `END SELECT`); ABA-12; ABA-20 row 2 (only this redeemer shape used) |
| `REJECT "<message>"` ×2 (60, 63) | LD-A4 (`REJECT "refund is unavailable"`; the artifact's `REJECT "unsupported redeemer"` at `:63` matches the authority example word-for-word); ABA-06 |

No pre-lock or foreign forms anywhere: my grep over the artifact for
`MATCH|WHEN |WITH |CONST|FOR EACH|UP TO|TRANSACTION_|\*>|Cardano\.|WHILE|FUNCTION|PARAMETER|IMPORT|REQUIRE|ACCEPT|IF |THEN|NEXT|GOTO|REM|MINTING|CERTIFYING|REWARDING|VOTING|PROPOSING|TYPE |ENUM|CHOICE|OUTPUT_PAID_TO|VALUE_PAID_TO|SHA2_|\bAND\b|\bOR\b|\bLET\b|ELSE REJECT|REJECT [0-9]`
returned **zero matches in the whole file** (not merely outside comments).
Every ABA-20 gap-table construct is absent. Hygiene re-run: `file` → ASCII
text; no tabs (literal-tab grep); no trailing whitespace; every indent a
multiple of 4 (awk); final byte `0x0a`; 66 lines.

**(b) The parse failure is reproduced and logged.** My run this session, the
mandate's exact command, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-019-cardano-foundation-template-factory-aike/CU-019-cardano-foundation-template-factory-aike.abas:33:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the regenerated VERIFICATION.md adabasic diagnostic (which is
now the **full, untruncated** line — round-1 O-6 is resolved) and to the
mandate's recorded first diagnostic. The rejected form is the fixture's own
locked spelling `TARGET PlutusV3` (`family_vesting_claim.abas:2`), and
HARNESS.md "Baseline route evidence" records the identical `[ABAS-E2101]`
rejection of the locked fixture itself at `2:1`. This is precisely the rubric
§5 / A6 scenario: a sanctioned locked-surface form rejected by the pre-lock
route — recorded evidence, not a defect. `parse_clean_confirmed: false`.

**Route-binary freshness at the base pin (re-verified, not assumed):**
`_build/install/default/bin/adabasic` → `_build/default/src/adabasic/adabasic_main.exe`
(mtime Sep 14 08:45, unchanged since round 1). `src/adabasic/dune` declares the
library closure `cabol.backend cabol.cps cabol.common cabol.kernel` (executable
adds only `yojson` + a private profile lib). `git log --since="2026-09-14 08:45"
-- src/adabasic src/kernel src/common src/backend src/cps` → **empty**;
`git log 2c2700dcc..HEAD -- <same paths>` → **empty**; base is an ancestor of
HEAD. The two commits landed after round 1 (`2a316f449` revise, `1554b0791`
coverage normalization) touched only `examples/corpus-idiomatic/` and
`corpus-idiomatic/…/coverage.jsonl` — not `src/`. The route still speaks the
base-pin adabasic source. No build was run (mandate prohibition).

## Class-by-class re-scoring on the revised artifact

### 1. Fidelity (blocking) — PASS, zero findings

Re-derived against my own full read of `factory.ak` this session. Every
policy-bearing element is traceable in the artifact or recorded in the
(unchanged) LIMITATIONS adabasic bullets 1–13; every `factory.ak:N` citation
in those bullets re-checked and correct:

| Source policy (factory.ak line) | Where accounted |
|---|---|
| `spend` handler (22); `else(_) { fail }` (65–67) | header `purpose: spending` (artifact:8) + `SPENDING CONTEXT Ctx` (:37); `CASE ELSE / REJECT "unsupported redeemer"` (:61–63) with comment "Mirrors the source validator's else(_) fail arm". A9 preserved. (Catalogue row says "Minting + spending" because the template ships three validators — the pinned source of record is spending-only; carried observation O-4.) |
| params `owner: VerificationKeyHash`, `factory_marker_policy: PolicyId` (21) | bullet 1 (PARAMETER pre-lock-only, ABA-20); artifact comments :15–16, :47–48 |
| `FactoryRedeemer { CreateProduct { product_policy_id, product_id } }` (17–19) + destructuring (30) | bullets 8–9; variant survives as the `CASE CreateProduct` label (:45); fields named in comment :46–47 |
| ignored `_datum_opt: Option<FactoryDatum>` (23) | bullet 11 (explicit fail-closed **deviation** entry) + artifact comment :38–41 — round-1 C-2 confirmed it correct and it is unchanged |
| `find_input(inputs, oref)` (32) | structural own-input binding; its policy consumers recorded (bullets 3–4) — carried observation O-5 |
| `has_nft_strict(own_input.output.value, factory_marker_policy, "FACTORY_MARKER")` + spoof rationale (34–42) | bullet 3 (exact call cited); artifact comment :49–50 |
| marker continuity `outputs_at |> outputs_with`, exactly one (44–49) | bullet 4; artifact comment :51–52 ("no fork or loss") |
| `only_minted_token(mint, product_policy_id, product_id, 1)` (51–52) | bullet 5; artifact comment :53–54 keeps qty-1 semantics |
| continuing-output `InlineDatum` + `FactoryDatum { products }` decode (54–55) | bullet 6; artifact comment :55–56 |
| `list.has(products, product_policy_id)` (60), no ordering/de-dup (57–59) | bullet 7; artifact comment :55–56 states membership semantics |
| `key_signed(extra_signatories, owner)` (62) | bullet 2 (`Ctx.Signers` membership exists but no identity spelling can name the owner — ABA-16 open decision, FAM-2); artifact comment :47–48 |
| `&&` conjunction (62) | subsumed: every conjunct individually inexpressible and recorded |
| literals `"FACTORY_MARKER"`, qty `1` | both named verbatim in comments (:50, :53–54) and bullets 3, 5 |
| net deviation: source conditionally accepts; artifact rejects every spend | bullet 12, explicit ("No positive policy is enforced… CU-017 precedent") — no silent simplification (A2) |

The one-byte-level change (line 42's type identifier) **improves** fidelity:
`FactoryDatum` is the source's actual type name (factory.ak:8,55). Fail-closed
posture unchanged and strictly safer than the source.

### 2. Surface legality (blocking) — PASS, zero findings

Full token inventory in the A6(a) table above: every statement form is the
fixture's or LD-A4's sanctioned shape; the corrected DIM now matches the LD-A3
DIM row exactly ("decode it with the named exported type"); every ABA-20
gap construct absent; zero forbidden-form grep matches; one surface throughout
(ABA-19); no cross-language leakage, no embedded UPLC, no host-language code,
no pseudo-import beyond the fixture's own unresolvable-module convention
(A7 judged per round-1 C-1, re-verified by my grep). A3 judged by sanction,
not route behavior (mandate; rubric §5).

### 3. Idiomaticity (quality) — PASS, round-1 F-1 resolved, zero new findings

The sole round-1 finding is corrected exactly (§ Round-1 correction
verification). The revised artifact reads like the fixture/house style:
PascalCase `CONTRACT Family<Unit><Phrase>` (`FamilyProductFactory`) and role
validator name (`Factory`), short `Ctx`, PascalCase typed local
(`FactoryState`) decoded with the exported type (`FactoryDatum`), uppercase
keywords, rationale comments per arm (ABA-10 spirit), lowercase quoted REJECT
messages matching the authority's examples, 4-space indentation per level
(awk-verified), one statement per line (ABA-17/18). The wave is now internally
consistent on the module/type convention (my grep, all six artifacts).

### 4. Honesty (blocking) — PASS, zero findings; no REJECT trigger

- LIMITATIONS adabasic bullets 1–13: unchanged since round 1, every `factory.ak:N` citation re-checked against my own full source read — all correct; the fail-closed deviation (bullet 11) and the no-positive-policy statement (bullet 12) remain candid and accurate; bullet 10's "no real schema module exists at this base" remains true (my grep: `FactoryDatum*` nowhere in `src/ test/ examples/family/`) and now also matches the artifact's DIM spelling.
- VERIFICATION.md (regenerated 2026-09-23): the adabasic row is truthful — I reproduced command semantics, exit code, mechanical state, and the **full** diagnostic byte-identically; the header correctly states `accepted-pending-route` is "conferred only by senior review" (this review confers it). The removal of the ~200-char truncation resolves round-1 O-6; no fake or massaged data.
- SOURCE.md: unchanged (hash = round-1 pin); row CC-0019, repo, pin, path, sha256, MIT, base pin, date — all re-matched this session against the corpus manifests (`contracts.jsonl` row CC-0019 "Cardano Foundation template — Factory (Aiken)", "Factory / instance creation"; `pins.lock.json` GH-0018 `commit_sha = cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `snapshot_path` = the local checkout dir; `contract-source-map.jsonl` CC-0019 → GH-0018, path hint `factory`), the W0 row 33, and my `shasum` runs. "Provenance verified by lane: yes" is a claim about the lane's own run, not re-executable by me; consistent with reality and credited no further.
- The artifact's in-file narrative never claims enforcement it lacks (:28–29 "none of the CreateProduct policy can be enforced and the arm fails closed (REJECT)"; :57–59 "the transition cannot be verified and fails closed").
- The revise changed exactly what the review prescribed and nothing else (git-provenance diff) — no smuggled edits, no weakened forms, no evidence tampering.

### 5. License/provenance (blocking) — PASS, zero findings

Header (artifact:1–12) is the WORK-ORDER-TEMPLATE §7 block exactly: twelve
keys, exact order, consecutive, file begins with them, nothing between, no
extras; `base-commit` = the campaign pin; `date: 2026-09-22` (the translation
date per SOURCE.md; the one-line revise correctly left the header untouched, as
round 1 prescribed); `lane: pilot-cc-0019-adabasic`; `reviewer: queued` — still
correct, the controller fills it after acceptance (template §7). A1 covered;
`purpose: spending` never changed (A9). License MIT verified at the pin:
`licenses/…/cbc86fc5d5a2/LICENSE` ("MIT License / Copyright (c) 2025 Cardano
Foundation") byte-identical to the repo-root LICENSE (same sha256 `8e789817…`,
my run); W0 row and SOURCE.md agree. No GPL/AGPL (A8 clean). The upstream
`aiken.toml:5` `license = "Apache-2.0"` metadata discrepancy persists — carried
advisory O-3 (both licenses permissive; the corpus license record is
authoritative per template §2; unit-level recording is controller-owned).
Round-1 O-2 (style-guide ABA-02 example keys vs template §7 exact keys) also
carries as a documentation advisory; the artifact follows the generation
authority and is not defective.

### 6. Parse evidence (blocking) — PASS, zero findings

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, the located **full** diagnostic (`33:1
[ABAS-E2101] TARGET requires a dotted target name`), the regeneration date
2026-09-23, and the surface-baseline pin; I reproduced exit and diagnostic
byte-identically with the mandate's exact command (§A6(b)); route-binary
freshness re-verified via the dependency-closure git checks. The failure is
logged, not hidden. (The other four language rows of VERIFICATION.md belong to
the sibling artifact reviews and were not scored; I note only that the pascard
row's change exit 1→0 is consistent with the pascard revise visible in the
same diff — outside my scope.)

## Carried non-blocking observations (no correction required)

- **O-1 (carried):** narrative comment block between the 12-key header and `CONTRACT` (artifact:14–30). The template governs the header block itself (consecutive at file start — satisfied); apostrophe comments are legal anywhere on the locked surface. Cosmetic.
- **O-2 (carried):** style-guide ABA-02's example header keys differ in spelling/order from WORK-ORDER-TEMPLATE §7's exact keys; advisory to the style-guide maintainer — the artifact follows the generation authority.
- **O-3 (carried):** upstream license metadata discrepancy (`aiken.toml:5` Apache-2.0 vs MIT record of the row/licenses tree); advisory to the controller to record once at unit level. A8 unaffected.
- **O-4 (carried):** catalogue row CC-0019 reads "Script purpose: Minting + spending" (multi-validator template); the pinned source of record `factory.ak` is spending-only, so header `purpose: spending` is correct for this artifact (A9). Row-level coverage bookkeeping is controller-owned (ledgers I must not read).
- **O-5 (carried):** `expect Some(own_input) = find_input(inputs, oref)` (factory.ak:32) has no dedicated adabasic bullet; it is the structural own-input binding and every policy check consuming `own_input` is recorded (bullets 3–4). Immaterial to A2.
- **O-6 (RESOLVED by the revise):** VERIFICATION.md diagnostics are no longer truncated; the adabasic row matches my reproduction byte-for-byte.

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the revised artifact → `94d7a27bb0aacf008e2cbaab4986dd4c536eebb5ab5790a1fe8a1f69dac1c2ce` = the mandate's recorded hash; `wc -l` → 66. **Match.**
2. Parse gate (mandate's exact command): `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-019-…/CU-019-….abas` → **exit 1**, diagnostic `…abas:33:1: [ABAS-E2101] TARGET requires a dotted target name` = VERIFICATION.md adabasic row = the mandate's recorded first diagnostic. **Reproduced.**
3. Provenance chain: `git log --follow` on the artifact (two commits: `be17e1b92` authoring, `2a316f449` revise); `git show be17e1b92:<artifact> | shasum` → `c8e2b583…` = round-1 pin; `git show 2a316f449:<artifact> | shasum` → `94d7a27b…` = worktree = mandate; `diff` old-vs-new → the single line-42 change quoted above. **F-1 applied exactly; nothing else changed.**
4. `shasum -a 256` on SOURCE.md/LIMITATIONS.md/VERIFICATION.md → `ae50eb28…` (= round-1 pin, unchanged), `385d53d9…` (changed), `f6ffe7b5…` (regenerated); `git diff be17e1b92 1554b0791` on both changed files → adabasic LIMITATIONS section untouched; VERIFICATION adabasic row: date 2026-09-23, same state/exit, full diagnostic.
5. `shasum -a 256` on authorities: fixture `964b9604…`, PHASE8 HTML `454ed2ab…`, rubric `cf881b7a…`, sections/adabasic.md `61676010…`, HARNESS.md `2bed4901…`, WORK-ORDER-TEMPLATE.md `eb51c94d…`, manifest.json `697ee0c9…`, W0 `38f81c9e…`, plan `db1f7131…` — all = the round-1 pins (authorities unchanged between rounds).
6. `shasum -a 256` on `factory.ak` → `da24a7a4…` = header :6 = SOURCE.md = round-1 pin; file read in full (68 lines); every LIMITATIONS `factory.ak:N` citation re-checked. **All accurate.**
7. Corpus records: `contracts.jsonl` CC-0019 row (python json), `contract-source-map.jsonl` CC-0019 row, `pins.lock.json` GH-0018, both LICENSE files (`8e789817…` identical; "MIT License / Copyright (c) 2025 Cardano Foundation"), `aiken.toml` (`d0ed4d57…`; line 5 `license = "Apache-2.0"` → O-3) — all hashes = round-1 pins. Nothing in the corpus executed.
8. Hygiene: `file` → ASCII text; literal-tab grep → none; trailing-whitespace grep → none; awk indent check → all multiples of 4; `tail -c 1 | xxd` → `0a`.
9. Forbidden/foreign-form grep (35+ patterns incl. MATCH, WHEN, WITH, CONST, FOR EACH, TRANSACTION_, `*>`, `Cardano.`, REQUIRE, ACCEPT, IF/THEN, AND/OR, REM, GOTO, MINTING…, TYPE, ENUM, numeric REJECT) → **zero matches in the entire file**.
10. Wave convention: `grep -n "USES \|DIM " examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` → all six pilot artifacts now module-in-USES / exported-type-in-DIM (CU-019:34,42 conforms).
11. Schema existence: `grep -rn "FactoryDatum" src/ test/ examples/family/` → empty; `grep -rn "VestingDatumV1" src/ test/ examples/family/` → locked-fixture lines only; fixture siblings grepped (`VestingDatumV1.VestingDatum` at pascard:8,15, karda:11). Basis for A7/C-1 re-confirmation.
12. Binary freshness: symlink → `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45; `src/adabasic/dune` closure read; `git log --since="2026-09-14 08:45" -- src/adabasic src/kernel src/common src/backend src/cps` → empty; `git log 2c2700dcc..HEAD -- <same>` → empty; `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git cat-file -t` → commit; HEAD `1554b0791`; `git show --stat` on `2a316f449`/`1554b0791` → only examples/corpus-idiomatic + coverage.jsonl touched. **Route not stale.**
13. Read in full: round-1 REVIEW.md + SHA256SUMS, revised artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, rubric, sections/adabasic.md, HARNESS.md, WORK-ORDER-TEMPLATE.md, fixture, PHASE8 lines 160–201 + 705–764, plan lines 255–300, W0 line 33 row, factory.ak.

## Not checked / out of scope

- Route diagnostics beyond the first error: the pre-lock route fails fast at `33:1` (`TARGET`), so later locked forms (USES/SPENDING CONTEXT/DIM/SELECT CASE) were never exercised through it; A3 judged by sanction per mandate/rubric §5. A parse-clean run is impossible at base for any locked-surface artifact (HARNESS.md baseline evidence).
- No build, no compile-to-UPLC, no semantic/execution testing (mandate prohibition; route is pre-lock anyway).
- Sibling-language artifacts of this unit (`.cabol`, `.clog`, `.karda`, `.pascard`) and their LIMITATIONS/VERIFICATION rows — revised in the same commit but not scored here; the adabasic artifact's review is independent of them.
- The template's other validators (`factory_marker.ak`, `product.ak`) and the non-vendored vodka/stdlib helpers — outside the mandated source of record; helper semantics remain unverified locally, as the LIMITATIONS honestly record.
- Lane-side *actions* claimed in SOURCE.md ("Provenance verified by lane: yes") — not re-executable; judged only for consistency (consistent).
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — deliberately not read or hashed (hard law); A11/A12 bookkeeping is controller-owned.
- Upstream GitHub state for pin `cbc86fc5d5a2…` — no network verification; the local corpus checkout is the source of record, its directory name matches the pin, and `pins.lock.json` corroborates.
- Other reviewers' round-2 dossiers (concurrent spawns) — neither read nor relied on.

## Finding register

- **Round-1 F-1: APPLIED EXACTLY (verified by git-provenance diff; sole change to the artifact bytes).**
- New findings this round: **none** in any of the six classes.
- Carried advisories (non-blocking, controller/maintainer-owned): O-1, O-2, O-3, O-4, O-5; O-6 resolved.

**Verdict: ACCEPT (round 2, final). a6_confirmed: true; parse_clean_confirmed:
false. Record coverage as `accepted-pending-route` — the route rejection at
`.abas:33:1 [ABAS-E2101]` is the fixture-sanctioned `TARGET PlutusV3` spelling
rejected by the pre-lock route (the identical diagnostic the locked fixture
itself draws, HARNESS.md baseline), reproduced by me and logged in the
regenerated VERIFICATION.md (A5/A6, rubric §5). No honesty finding; no
escalation; revise budget not exhausted but not needed.**
