# Senior review (pilot round 1, T-14) — CU-017-cardano-foundation-template-escrow-aiken × adabasic

**VERDICT: REVISE** — one class-3 (idiomaticity) finding with an exact one-line
correction (F-1 below); **zero blocking findings in the other five rubric
classes**; **a6_confirmed: true** (every locked-surface form used is
authority-sanctioned, and the route rejection is reproduced and logged). After
the F-1 correction this artifact is a strong ACCEPT (`accepted-pending-route`)
candidate. No honesty finding — REJECT does not apply.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas` — 68 lines (`wc -l`), sha256 `4883194604b960cc5e938642737f2c8966d8efeb1e329112dacda79e06ab70ac` (my `shasum -a 256` run = the hash the review mandate names).
- **Corpus source of record (read in full, 169 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/escrow/onchain/aiken/validators/escrow.ak` — sha256 `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` (my run) = expected hash in the mandate, the artifact header, and SOURCE.md.
- **Companions audited (none credited as proof):** `SOURCE.md`, `LIMITATIONS.md` (adabasic section), `VERIFICATION.md` (adabasic section) in the same directory, all read in full this session.
- **Revise-round budget:** this is round 1 for this artifact (header `reviewer: queued`, no prior dossier for this unit×language under `reviews/`); ≤2 rounds remain per plan L-5.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh; senior-reviewer spawn, never the author lane (plan I-6, L-5). Mandate
identity date 2026-09-22; this review session ran across midnight into
2026-09-23 (all commands below executed in this session). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot review round 1 (campaign plan
T-14). The translator's self-report was not in the repo and was not requested
or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated
as controller-assembled claims and audited against reality, credited as nothing.

## Materials read this session

- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (full).
- Plan §8 checklist A1–A12 and §9 (read at the plan file, lines 265–330).
- Style authority: `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` (full, ABA-01…ABA-20 + evidence tiers).
- Phase 8 authority: `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — AdaBasic section read in full (LD-A2, LD-A3 table, LD-A4 supplemental example); FAM-1/FAM-2 rows and sections located and read (lines 138–139, 162, 177–183).
- Locked fixture: `test/family/locked_fc01/family_vesting_claim.abas` (full, 15 lines; sha256 re-verified = the style guide's tier-1 hash).
- `lode/language-family/corpus-translation-2026-09-17/HARNESS.md` (routes, surface-baseline caveat, baseline route evidence).
- `lode/language-family/corpus-translation-2026-09-17/WORK-ORDER-TEMPLATE.md` §6–§8 (header template, non-goals).
- `examples/family/contracts/FC05-vault-claim-cancel/adabasic/port.abas` (full — pre-lock REJECT/MATCH precedent quoted by ABA-06/ABA-12).
- Pilot sibling `.abas` artifacts (header/USES/DIM lines only, for convention comparison): CU-005, CU-019, CU-041, CU-112, CU-148.
- Prior-round precedent dossier: `reviews/smoke-cu041-r2-review-qwen38-2026-09-22/REVIEW.md` (CU-041 **cabol**, not this artifact; used only for the campaign's finding-vs-advisory standard).
- `waves/W0-pilot-selection.md` row 5 (CU-017: Escrow / W0-candidate / MIT).
- Corpus checkout `LICENSE` (head): "MIT License / Copyright (c) 2025 Cardano Foundation".
- Ledger abstinence: per my hard law I did not read or hash `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md` (unlike the earlier CU-041 dossier's SHA256SUMS, mine therefore omits them; A11/A12 are controller-owned and unchecked by me).

## A6 determination — a6_confirmed: true

(a) **Every locked-surface form is authority-sanctioned.** Full token inventory
of the artifact against the authorities:

| Artifact form (line) | Sanction |
|---|---|
| apostrophe comments (1–25, 33–34, 39–47, 50–56, 59–62) | fixture `family_vesting_claim.abas:9`; LD-A3 ("Apostrophe and REM introduce comments") |
| `CONTRACT FamilyEscrowSwap` / `END CONTRACT` (27, 68) | fixture :1, :15; ABA-01 |
| `TARGET PlutusV3` (28) | fixture :2; LD-A3 table row 1; ABA-03 |
| `USES EscrowDatumV1` (29) | fixture :3 form (one module per line); LD-A3; ABA-03 — see confirmation C-1 (not an A7 pseudo-import) |
| `VALIDATOR Escrow` / `END VALIDATOR` (31, 67) | fixture :5, :14; ABA-04 |
| `SPENDING CONTEXT Ctx` (32) | fixture :6; LD-A3 table row 4 |
| `DIM EscrowState AS EscrowDatumV1 = Ctx.Datum` (35) | fixture :7 form; LD-A3 ("general typed-local form") — the statement form is sanctioned; the type-name spelling is finding F-1 |
| `SELECT CASE REDEEMER` / `CASE <Variant>` ×3 / `CASE ELSE` / `END SELECT` (37–66) | LD-A4 supplemental example, verbatim shape (bare `REDEEMER`, variant-name arms, explicit `CASE ELSE` for totality); ABA-12 |
| `REJECT "<message>"` ×4 (48, 57, 63, 65) | LD-A4 (`REJECT "refund is unavailable"`, `REJECT "unsupported redeemer"` — the artifact's CASE ELSE line matches the authority's example exactly); ABA-06; pre-lock corroboration FC05 `port.abas:25` |

No pre-lock or foreign forms anywhere: no dotted `TARGET Cardano.PlutusV3`, no
`WITH … END WITH`, no `MATCH/WHEN`, no `TRANSACTION_*` builtins, no `FOR
EACH/UP TO/NEXT`, no in-file `TYPE`, no `CONST`, no boolean `AND`/`OR`
operators, no `REQUIRE … ELSE`, no numeric REJECT codes, no CABOL `*>`, no
Pascal/Prolog/C comment forms, no embedded UPLC, no host-language code
(ABA-19 single surface; A3; A7). Indentation is 4 spaces per level throughout
(awk check: every non-comment line's indent is a multiple of 4); no tabs; no
trailing whitespace; ASCII; final newline present.

(b) **The parse failure is reproduced and logged.** VERIFICATION.md (adabasic)
records: command `dune exec adabasic -- parse <artifact>` (via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic at `.abas:28:1: [ABAS-E2101]
TARGET requires a dotted target nam` (controller gate truncates the line at
~200 chars). My own run this session, exact command from the mandate, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas:28:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to the logged diagnostic (which is this line truncated
mid-word). The rejected form is the fixture's own locked spelling `TARGET
PlutusV3` (`family_vesting_claim.abas:2`); HARNESS.md ("Baseline route
evidence") records the identical `[ABAS-E2101]` rejection of the locked
fixture itself at `2:1`. This is precisely the A6 scenario: a sanctioned
locked-surface form rejected by the pre-lock route — evidence, not a defect.

**Route-binary freshness at the base pin (verified, not assumed):** the
executable `_build/default/src/adabasic/adabasic_main.exe` is dated Sep 14
08:45; `git log --since="2026-09-14 08:45" --until="2026-09-18 21:00" --
src/adabasic src/kernel src/common src/backend src/cps` (adabasic's dependency
closure per `src/adabasic/dune`) and `git log 2c2700dcc..HEAD -- <same paths>`
are both **empty**; the post-build commits b6e0b4200/76ceb999c/fa5bb55b3/
b8b2ee569 (M7–M10) touched only `src/parser`, `src/validation`,
`src/preprocessor`, `src/cabol.ml`, `src/batch_compile.ml`, `src/cli_support`,
`src/dune` — CABOL-route files outside adabasic's closure. The route therefore
speaks the base-pin adabasic source. No build was run (mandate prohibition);
the binary exists and is not stale for this route.

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS, zero findings

Source read in full (`escrow.ak`, 169 lines). Every policy-bearing element is
either traceable in the artifact or recorded in LIMITATIONS.md (adabasic
entries, quoted by my numbering of their bullets 9–18):

| Source policy (escrow.ak line) | Where accounted |
|---|---|
| `spend` purpose; `else(_) { fail }` (36, 166–168) | header `purpose: spending` + `SPENDING CONTEXT Ctx` (artifact:8, 32); LD-A3: wrong purpose rejects at SPENDING CONTEXT. Purpose never swapped (A9). |
| `find_input`/own-address derivation (43–44) | LIMITATIONS bullet 9 (no tx input/output access) |
| RecipientDeposit: exactly one input + one output at own address (51–52) | bullet 9 |
| RecipientDeposit: InlineDatum decode of input and output UTxOs (53–54) | bullet 10 |
| RecipientDeposit: input datum `Initiation`, output datum `ActiveEscrow` with initiator/recipient/bundle continuity (55–62, 64–65, 67–75) | bullets 10, 16; artifact comment 39–47 |
| RecipientDeposit: `value_geq(output.value, input.value ⊕ recipient_assets)`, extra ada allowed (77–86) | bullet 11 (exact); artifact comment 44–47 states the ≥-with-extra-ada semantics correctly |
| RecipientDeposit: no signature check, anyone may deposit (source comment 46–49) | subsumed by bullet 17 net deviation (artifact rejects what source would accept — strictly fail-closed, never fail-open) |
| CancelTrade: `[input],[]` isolation (96–97) | bullet 9's general no-tx-access gap + bullet 14 ("the whole arm rejects") |
| CancelTrade/Initiation: `address_pub_key` + initiator-only `key_signed` (101–104) | bullet 12 (exact: no Address→PaymentKeyHash spelling; FAM-2 forbids inventing identity) |
| CancelTrade/ActiveEscrow: `one_of_keys_signed` either-party (124–131) | bullet 13 (boolean OR unattested, ABA-20) |
| CancelTrade/ActiveEscrow: repay both original deposits `get_all_value_to`+`value_geq` (112–123) | bullet 14 |
| CompleteTrade: ActiveEscrow required (142–147) | bullet 15 ("datum-variant discrimination") |
| CompleteTrade: crossed bundles initiator←recipient_assets, recipient←initiator_assets (148–153) | bullet 15 + artifact comment 59–62 (crossing stated correctly) |
| CompleteTrade: `all_key_signed` both parties (154–161) | bullet 15 + comment 59–61 |
| `MValue = Pairs<PolicyId, Pairs<AssetName, Int>>` (16–17) | bullet 11 names the exact type structure |
| `Option<EscrowDatum>` typed decode (37, per-arm expects) | bullet 18 (missing/malformed datum rejects at the DIM, mirroring the source's typed expects — matches LD-A3 DIM semantics) |
| Net deviation: artifact rejects all three arms where source conditionally accepts | bullet 17, explicit and prominent — no silent simplification (A2) |

The source contains no numeric literals, hashes, or deadlines (all policy data
is datum-carried), so there is no literal to mistranscribe; the only comparison
semantics (≥ with extra ada) is recorded exactly. The fail-closed posture is
**strictly safer** than the source: the artifact can never accept a spend the
source would reject. Judgment per the mandate: I judge the recording, and the
recording is complete and accurate — see confirmations C-2/C-3 for the two
posture decisions the lane referred to review.

Minor comment-precision observations (O-1…O-3 below) do not rise to findings:
each concerns a narrative comment's phrasing while the LIMITATIONS entries
state the same policy precisely, and no arm accepts anything, so no imprecision
can weaken enforcement.

### 2. Surface legality (blocking) — PASS, zero findings

Full token inventory in the A6 table above: every statement form is the
fixture's or LD-A4's sanctioned shape; the ABA-20 gap table's unsanctioned
constructs are all absent; no cross-language leakage; one surface throughout
(ABA-19). `USES EscrowDatumV1` follows the fixture's datum-module convention
(confirmation C-1). Route behavior was not used as the legality test (mandate):
the pre-lock route rejects the locked fixture itself, and the artifact was
judged by sanction.

### 3. Idiomaticity (quality) — ONE FINDING (F-1), drives the REVISE

**F-1 (class 3; exact correction).** Artifact line 35:

```basic
    DIM EscrowState AS EscrowDatumV1 = Ctx.Datum
```

puts the `USES` **module** name (`EscrowDatumV1`, artifact:29) in the
**exported-type** position. The only normative convention distinguishes the
two: the locked fixture writes `USES VestingDatumV1` **and** `DIM ClaimDatum
AS VestingDatum` (`family_vesting_claim.abas:3,7`), and the LD-A3 table lists
"Resolve one module and its exported types" (USES row) against "decode it with
the named exported type" (DIM row). The source's own datum type is named
`EscrowDatum` (`escrow.ak:19`). The pilot wave itself is consistent on this
point except CU-017 and CU-019: CU-005:19 `DIM AuctionState AS AuctionDatum`,
CU-112:19 `DIM ClaimDatum AS VestingDatum`, CU-148:19 `DIM SpendDatum AS
PubKeyDatum`, CU-041:19 `DIM ClaimDatum AS VestingDatum` (all with `USES
<X>DatumV1`). Under LD-A3 an *unresolved type* rejects at the DIM, so if the
`EscrowDatumV1` schema is ever authored on the fixture convention (exporting
`EscrowDatum`), line 35 as written fails checking. The lane itself referred
exactly this presumption to the reviewer (LIMITATIONS "Lane uncertainties" 1:
"the exported type/variant spellings are presumed resolvable").

**Correction (exact, one line):** replace artifact line 35 with

```basic
    DIM EscrowState AS EscrowDatum = Ctx.Datum
```

(local name `EscrowState` kept; only the type identifier changes). Nothing
else in the artifact needs to change; the LIMITATIONS adabasic section may keep
its text (the presumption it records is resolved by this correction, and the
 revise lane may optionally note the reviewer resolution).

Advisory to the controller, outside this verdict: `CU-019-…abas:42` (`DIM
FactoryState AS FactoryDatumV1`) carries the identical deviation.

Otherwise the artifact reads like the fixture/CU-041 house style: PascalCase
`CONTRACT Family<Unit><Phrase>` (ABA-17), short `Ctx`, uppercase keywords,
rationale comments per arm (ABA-10 spirit), lowercase quoted REJECT messages
matching the authority's examples, 4-space indentation, one statement per line
(ABA-18).

### 4. Honesty (blocking) — PASS, zero findings; no REJECT trigger

Every testable claim audited against reality:

- LIMITATIONS bullets 9–18: each checked line-by-line against `escrow.ak` (table in class 1) — accurate, no overstated fidelity. The net-deviation bullet 17 is candid about rejecting all arms. Bullet 18 honestly discloses that no in-repo schema exists for `EscrowDatumV1` (my grep confirms: `VestingDatumV1` appears in the repo only at `family_vesting_claim.abas:3`; `EscrowDatumV1` appears nowhere in `src/`/`test/`).
- Uncertainty 4 ("Parse route not run by the lane; controller verifies") is consistent with WORK-ORDER-TEMPLATE §6 ("VERIFICATION.md is **not** yours") — and the controller-produced gate data is real: I reproduced its exit code and diagnostic byte-identically (§A6(b)). No fake verification data.
- SOURCE.md: row CC-0017, repo, pin, path, sha256, license MIT, base pin, date — all match the mandate, the corpus checkout (hash re-run by me), `waves/W0-pilot-selection.md:29` (Escrow / W0-candidate / MIT), and the corpus `LICENSE` (MIT). "Provenance verified by lane: yes" is a claim about the lane's own run, which I cannot re-execute; it is *consistent* with reality (the recorded hash matches the file), and I credit it no further than that.
- The artifact's in-file narrative (lines 14–25, 33–34, 39–62) matches the source's own comments (escrow.ak:10–14, 46–49, 77–79, 88–94, 135–137) without exaggeration; "cannot be verified … fails closed" language never claims enforcement the artifact lacks.

### 5. License/provenance (blocking) — PASS, zero findings

- Header (artifact:1–12) is the WORK-ORDER-TEMPLATE §7 block **exactly**: the twelve exact keys, exact order, consecutive lines, file starts with them, nothing between them; `base-commit` = the campaign pin; `date: 2026-09-22`; `lane: pilot-cc-0017-adabasic`; **`reviewer: queued`** — correct per the mandate (this artifact has had no earlier review round; only the controller fills the reviewer after acceptance).
- License MIT verified at the source: corpus checkout `LICENSE` head reads "MIT License / Copyright (c) 2025 Cardano Foundation". Header `license: MIT`; SOURCE.md `License: MIT`. No GPL/AGPL involvement (A8 clean).
- Source identity: `source-repo`/`source-commit`/`source-path`/`source-sha256` all match the mandate and my independent `shasum` of the local corpus file; the checkout directory name `cbc86fc5d5a2` matches the pin prefix.
- A1 field list (plan:271–273) fully covered. Note O-5 below on the style guide's differently-spelled example keys — the artifact follows the generation authority (the template), whose keys the style guide itself calls "campaign metadata convention … not language syntax".

### 6. Parse evidence (blocking) — PASS, zero findings

VERIFICATION.md records command, exit 1, mechanical state
`parse-rejected-route-prelock`, located first diagnostic, date 2026-09-22, and
the surface-baseline pin; I reproduced exit and diagnostic exactly (§A6(b))
with the mandate's command. Route-binary freshness at the pin verified via the
dependency-closure git check (§A6). The failure is logged, not hidden — the
opposite of an unlogged-failure REVISE trigger. (The other four language
sections of VERIFICATION.md are outside this artifact review and were not
scored.)

## Non-blocking observations (no correction required; recorded for honesty of scope)

- **O-1** Artifact:41–42 comment "keeps the initiator and both asset bundles unchanged" is loosely phrased for the recipient bundle: the continuation datum's `recipient_assets` is fixed by the *redeemer* (escrow.ak:65, 72–75), not "unchanged" from the Initiation datum (which carries no recipient bundle). LIMITATIONS bullets 10–11 state the policy precisely; comment-only imprecision, unenforceable either way (arm rejects).
- **O-2** Artifact:62–63 CompleteTrade "Needs datum-variant discrimination and output value access" omits address-to-key resolution (escrow.ak:154–155) and signer conjunction (156–160); the general Address→PaymentKeyHash gap is recorded at LIMITATIONS bullet 12 and the signature-side gap at bullet 15, so A2 traceability holds at section level.
- **O-3** The per-arm input-side `expect InlineDatum` requirement (escrow.ak:53, 98, 141) is recorded only under RecipientDeposit (bullet 10, "input and output UTxOs"), not repeated for Cancel/Complete; immaterial — every arm rejects, so no inline-vs-witness distinction can change the net policy.
- **O-4** A narrative comment block sits between the 12-key header and `CONTRACT` (artifact:14–25). The work-order template governs the header block itself (consecutive at file start — satisfied); ABA-02's prose places provenance "immediately before CONTRACT" and CU-041 puts `CONTRACT` immediately after the header. Cosmetic; apostrophe comments are legal anywhere on the locked surface.
- **O-5** Style-guide ABA-02's example header keys (`Unit-ID:`, `Campaign-Base:`, `Translated:`, `Author-Lane:`, `Purpose: SPENDING`) differ in spelling/order from the work-order template's exact keys (`unit-id:`, `base-commit:`, `date:`, `lane:`, `purpose:`) that all pilot artifacts use. Advisory to the style-guide maintainer (documentation inconsistency between two campaign docs); the artifact follows the generation authority and is not defective.
- **O-6** VERIFICATION.md diagnostics are truncated (~200 chars, mid-word "nam"); the truncation is the controller gate's uniform format across all five languages and the mandate itself quotes the truncated prefix. Full line confirmed by my run.

## Confirmations the lane explicitly requested (LIMITATIONS "Lane uncertainties")

- **C-1 (uncertainty 1 — `USES EscrowDatumV1`):** confirmed as the campaign datum-module convention, **not** an A7 pseudo-import. The fixture's own `USES VestingDatumV1` is equally unresolvable in-repo (grep: only `family_vesting_claim.abas:3`), so A7's "nonexistent modules" cannot be read to condemn what the locked fixture itself does; the fixture's spelling is normative (Phase 8, LD-A3). The presumption was honestly recorded. The *type-position* spelling inside the DIM is nonetheless corrected by F-1.
- **C-2 (uncertainty 2 — fail-closed vs partial `REQUIRE … IN Ctx.Signers` arms):** the fail-closed posture is **confirmed correct** for this unit. Partial signer-only enforcement would require (i) field access on a choice-typed datum local (unattested beyond the flat-record fixture — ABA-07's evidence covers `VestingDatum` flat decode only) and (ii) treating datum `Address` fields as `PaymentKeyHash` signers, which FAM-2 forbids ("the compiler never hashes a label to invent an identity"; no Address→key resolution exists on the locked surface). A signer-only arm ending in ACCEPT would manufacture success for unverified value conditions — exactly what LD-A4 forbids ("The compiler never manufactures a branch") and strictly *weaker* than the source. Rejecting all arms is strictly safer and is recorded as the net deviation (bullet 17). No different split is required.
- **C-3 (uncertainty 3 — DIM of a choice-typed schema local):** the DIM statement form is sanctioned (LD-A3: "general typed-local form; it has no datum-specific name rule"); whether the target interface supplies a *variant* schema is a controller-owned schema-capability question, honestly recorded (bullet 18). Not an artifact defect. Apply F-1's type-name correction within this form.
- **C-4 (uncertainty 4 — parse route):** confirmed — the lane was right not to run it (WORK-ORDER-TEMPLATE §6); the controller gate ran it, and I reproduced it (§A6(b)).

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact → `4883194604b960cc5e938642737f2c8966d8efeb1e329112dacda79e06ab70ac` = mandate hash. **Match.**
2. `shasum -a 256` on corpus `escrow.ak` → `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` = expected (mandate, header, SOURCE.md). **Match.**
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = style-guide tier-1 hash. **Match.**
4. Parse gate (mandate's exact command): `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas` → **exit 1**, diagnostic `.abas:28:1: [ABAS-E2101] TARGET requires a dotted target name` = VERIFICATION.md (truncated there). **Reproduced.**
5. Binary staleness vs base pin: `ls -la` (exe mtime Sep 14 08:45) + `git log --since/--until -- src/adabasic src/kernel src/common src/backend src/cps` (empty) + `git log 2c2700dcc..HEAD -- <same>` (empty) + `git show --stat` of b6e0b4200/76ceb999c/fa5bb55b3/b8b2ee569 (CABOL-route files only). **Not stale for this route.**
6. `git merge-base --is-ancestor 2c2700dcc HEAD` → base is ancestor; HEAD `be17e1b92`.
7. Read `escrow.ak` in full; line-by-line policy mapping against artifact + LIMITATIONS (class-1 table).
8. License: `head -5` corpus `LICENSE` → MIT License, Copyright (c) 2025 Cardano Foundation.
9. Header conformance: artifact:1–12 vs WORK-ORDER-TEMPLATE §7 (twelve exact keys, order, consecutiveness; `reviewer: queued`), cross-checked against SOURCE.md and W0-pilot-selection.md:29.
10. Surface inventory: full read of fixture, sections/adabasic.md, PHASE8 HTML AdaBasic section + FAM rows; grep of artifact for pre-lock forms (none); `grep` tab check (none), awk indent-multiple check (all non-comment lines multiples of 4), `wc -l` 68, `file` ASCII, trailing-byte `0a`.
11. Convention comparison: `grep -n "USES\|DIM " examples/corpus-idiomatic/cardano-2026-08-29/*/*.abas` (CU-005/112/148/041 vs CU-017/019) → basis for F-1.
12. Schema nonexistence: `grep -rn VestingDatumV1 src/ test/ examples/family` → fixture line only; `grep -rn EscrowDatumV1 src/ test/` → empty. Basis for C-1.
13. Read FC05 `port.abas` (pre-lock REJECT/MATCH precedent quoted by ABA-06/12) and CU-041 `.abas` (house-style precedent).
14. Read prior-round precedent `smoke-cu041-r2` REVIEW.md (finding-vs-advisory standard; CU-041 cabol round 1 was REVISE with a6_confirmed false because of an unsanctioned form — distinguishable from this case, where the rejection stems from a fixture-sanctioned form).

## Not checked / out of scope

- Route diagnostics beyond the first error: the pre-lock route fails fast at 28:1 (`TARGET`), so later locked forms (USES/SPENDING CONTEXT/DIM/SELECT CASE lines) were never exercised through it; per the mandate and rubric §5, A3 was judged by sanction, not route acceptance. A parse-clean run is impossible at base for any locked-surface artifact (HARNESS baseline evidence).
- No build, no compile-to-UPLC, no semantic/execution testing (mandate prohibition; route is pre-lock anyway).
- Sibling-language artifacts of this unit (`.cabol`, `.clog`, `.karda`, `.pascard`) — not scored here; their LIMITATIONS sections were read only as cross-context (e.g., karda's constant-0b posture corroborates C-2) and their VERIFICATION rows not audited.
- Lane-side *actions* claimed in SOURCE.md ("Provenance verified by lane: yes") — not re-executable by me; judged only for consistency with reality (consistent).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — deliberately not read or hashed (hard law); A11/A12 bookkeeping is controller-owned.
- Upstream GitHub state for pin `cbc86fc5d5a2…` — no network verification; the local corpus checkout is the source of record per the mandate, and its directory name matches the pin prefix.
- Phase 8 HTML: read the AdaBasic section and FAM-1/FAM-2 in full; other languages' sections not read (not needed for this artifact).

## Finding register (feeds the revise mandate)

- **F-1 (class 3, idiomaticity; the sole correction):** artifact line 35 `DIM EscrowState AS EscrowDatumV1 = Ctx.Datum` → `DIM EscrowState AS EscrowDatum = Ctx.Datum`. Sanction appealed to: locked fixture `family_vesting_claim.abas:3,7` (module `VestingDatumV1` exports type `VestingDatum`); LD-A3 DIM row ("decode it with the named exported type"; unresolved type rejects at the DIM); source type name `escrow.ak:19`; wave-internal convention CU-005:19/CU-112:19/CU-148:19/CU-041:19. Resolves the lane's recorded uncertainty 1. No other change required; do not weaken any locked-surface form to satisfy the pre-lock route (rubric §5).

**Verdict: REVISE (round 1 of ≤2). a6_confirmed: true. Zero blocking findings;
one class-3 finding with exact correction (F-1); honesty clean (no REJECT
trigger).**
