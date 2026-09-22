# Senior re-review (pilot round 2, post-L-5 revise) — CU-017-cardano-foundation-template-escrow-aiken × adabasic

**VERDICT: ACCEPT** — coverage **`accepted-pending-route`**. The sole round-1
correction (F-1) is applied **exactly** as prescribed and is the only change to
the artifact bytes; all six rubric classes pass on independent re-scoring;
**a6_confirmed: true** (every locked-surface form is authority-sanctioned, the
route rejection is reproduced by me and logged in the regenerated
VERIFICATION.md); **parse_clean_confirmed: false** (the route exits 1 — the
expected A6 state at base, not a defect). This is the final round for this
artifact (plan L-5); no honesty finding, so no REJECT trigger and no escalation
needed.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas` — 68 lines (`wc -l`), sha256 `b3b68e17a14db70141eff6511c283f01370eedcb55910febe407c0bf5fab5296` (my `shasum -a 256` run) = the hash the round-2 mandate names. Worktree clean for the unit directory (`git status --porcelain` empty).
- **Corpus source of record (read in full this session, 169 lines):** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/escrow/onchain/aiken/validators/escrow.ak` — sha256 `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` (my run) = the hash in the mandate, the artifact header (line 6), and SOURCE.md.
- **Companions audited as claims (none credited as proof):** `SOURCE.md` (unchanged since round 1 — its hash equals the round-1 pin `7b1e0ca8…`), `LIMITATIONS.md` (adabasic section unchanged by the revise — verified by `git diff be17e1b92 HEAD`; the changes are confined to the cabol/cardalog/pascard sections, which round 1 explicitly permitted: "the LIMITATIONS adabasic section may keep its text"), `VERIFICATION.md` (adabasic section regenerated 2026-09-23).
- **Round-1 dossier read in full:** `reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-adabasic/REVIEW.md` (REVISE, one class-3 finding F-1 with an exact one-line correction, zero blocking findings in the other five classes, a6_confirmed true). Its SHA256SUMS pin the as-then-reviewed artifact bytes `4883194604b960cc5e938642737f2c8966d8efeb1e329112dacda79e06ab70ac`.

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh; date 2026-09-23; senior-reviewer spawn, never the author or revise lane
(plan I-6, L-5: the revise went to a new worker lane, and this re-review is a
different agent instance again). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot RE-REVIEW round 2 after the
L-5 revise round 1 — the final round for this artifact. The translator's
self-report was not available and was not requested (bias control, plan §9);
SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as controller-assembled
claims against reality and credited as nothing. All commands below were executed
in this session from `/Users/angerman/Projects/zw3rk/cabol` at HEAD
`1554b0791` (base pin confirmed ancestor via `git merge-base --is-ancestor`).

## Materials read this session

- Round-1 dossier `reviews/pilot-r1/CU-017-…-adabasic/REVIEW.md` (full) + its `SHA256SUMS` (full).
- Rubric `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (full — six classes, verdict rules, revise-round law §4, surface-baseline caveat §5).
- Style authority `sections/adabasic.md` (full — evidence tiers, ABA-01…ABA-20, verification protocol).
- Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — LD-A3 table and LD-A4 read in full this session (extracted text lines 960–1050); FAM-2 located and read ("the compiler never hashes a label to invent an identity").
- Locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (full, 15 lines; sha256 re-verified = tier-1 hash `964b9604…`).
- `HARNESS.md` "Baseline route evidence" section (read this session: the adabasic route rejects the locked fixture itself at `2:1 [ABAS-E2101]`).
- `WORK-ORDER-TEMPLATE.md` §1–§7 (header template with the twelve exact keys, output contract, §6 "VERIFICATION.md is **not** yours").
- Corpus source `escrow.ak` (full, independently re-mapped — see class 1).
- `waves/W0-pilot-selection.md` row for CU-017 (line 29: Escrow / W0-candidate / MIT).
- Corpus checkout `LICENSE` (head: "MIT License / Copyright (c) 2025 Cardano Foundation").
- Sibling pilot artifacts for the convention check: CU-005, CU-019, CU-041, CU-112, CU-148 (`USES`/`DIM` lines).
- Ledger abstinence (hard law): I did not read or hash `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, or `STATUS.md`; A11/A12 bookkeeping is controller-owned and unchecked by me.

## Round-1 correction verification (procedure step 1)

Round 1 registered exactly one finding:

**F-1 (class 3, idiomaticity):** artifact line 35 `DIM EscrowState AS
EscrowDatumV1 = Ctx.Datum` → prescribed correction `DIM EscrowState AS
EscrowDatum = Ctx.Datum` (local name kept; only the type identifier changes;
"Nothing else in the artifact needs to change").

**Verified applied exactly:**

- Revised artifact line 35 reads `    DIM EscrowState AS EscrowDatum = Ctx.Datum` — character-for-character the prescribed line (4-space indent preserved).
- `git diff be17e1b92 HEAD -- <artifact>` shows a single hunk, one removed line / one added line: precisely the F-1 substitution. No other artifact change.
- The pre-revise bytes hash to `4883194604b960cc5e938642737f2c8966d8efeb1e329112dacda79e06ab70ac` (`git show be17e1b92:<artifact> | shasum -a 256`) = the round-1 dossier's pin. The reviewed-then bytes and the revised-now bytes therefore differ **only** by the F-1 correction — nothing was silently touched alongside it.
- The correction's sanction basis re-verified independently: fixture `family_vesting_claim.abas:3,7` (`USES VestingDatumV1` + `DIM ClaimDatum AS VestingDatum`); LD-A3 USES row ("Resolve one module and its exported types") vs DIM row ("decode it with the named exported type"; "an unresolved type … rejects at the DIM"); source type name `EscrowDatum` (`escrow.ak:19`); wave convention (my grep): CU-005:19 `DIM AuctionState AS AuctionDatum`, CU-041:19 and CU-112:19 `DIM ClaimDatum AS VestingDatum`, CU-148:19 `DIM SpendDatum AS PubKeyDatum` — and, corroborating wave-wide consistency, CU-019:42 now reads `DIM FactoryState AS FactoryDatum` (the round-1 advisory for CU-019 was taken up in the same revise; outside this artifact's scope).
- Post-correction token state: `EscrowDatumV1` occurs in the artifact only at line 29 (`USES`), `EscrowDatum` only at line 35 (DIM type position) — exactly the fixture's module/exported-type split.
- Companion handling per round 1's instruction: the adabasic LIMITATIONS section was kept as-is (explicitly permitted). Its bullet "USES EscrowDatumV1 presumes a schema module by the fixture's VestingDatumV1 convention (no in-repo schema exists)" and uncertainty 1 remain **accurate** after the correction: my grep re-confirms `EscrowDatumV1` appears nowhere in `src/`/`test/`, so the recorded presumption (a schema module exporting `EscrowDatum` must eventually exist) is still open and still honestly disclosed. No staleness finding.

**Result: the one round-1 correction is applied exactly; zero unapplied or
differently-applied corrections.**

## A6 determination — a6_confirmed: true

(a) **Every locked-surface form is authority-sanctioned** (full statement-line
inventory extracted this session; authorities read this session):

| Artifact form (line) | Sanction |
|---|---|
| apostrophe comments (1–25, 33–34, 39–47, 50–56, 59–62); no `REM` used | fixture `family_vesting_claim.abas:9`; LD-A3 ("AdaBasic comments start with apostrophe or REM"); ABA-02/ABA-18 |
| `CONTRACT FamilyEscrowSwap` / `END CONTRACT` (27, 68) | fixture :1, :15; ABA-01; ABA-17 (`Family<Unit><Phrase>` PascalCase) |
| `TARGET PlutusV3` (28) | fixture :2; LD-A3 table row 1; ABA-03 |
| `USES EscrowDatumV1` (29) | fixture :3 form (one module per line, LD-A3); ABA-03; round-1 confirmation C-1 stands (fixture's own `USES VestingDatumV1` is equally unresolvable in-repo — my grep: only the three locked fixture files — so this is the campaign datum-module convention, not an A7 pseudo-import) |
| `VALIDATOR Escrow` / `END VALIDATOR` (31, 67) | fixture :5, :14; ABA-04; single PascalCase name (ABA-17; LD-A3: name has no purpose/ABI effect) |
| `SPENDING CONTEXT Ctx` (32) | fixture :6; LD-A3 table row 4; ABA-04 |
| `DIM EscrowState AS EscrowDatum = Ctx.Datum` (35) | fixture :7 form; LD-A3 DIM row ("general typed-local form … decode it with the named exported type"); ABA-07/ABA-17 — **as corrected by F-1** |
| `SELECT CASE REDEEMER` / `CASE RecipientDeposit|CancelTrade|CompleteTrade` / `CASE ELSE` / `END SELECT` (37–66) | LD-A4 supplemental example, verbatim shape (bare `REDEEMER`, variant-name arms, explicit `CASE ELSE` — "SELECT CASE keeps an explicit CASE ELSE when totality requires it"); ABA-12; variant names match the source's `EscrowRedeemer` constructors (`escrow.ak:29–33`) |
| `REJECT "<message>"` ×4 (48, 57, 63, 65) | LD-A4 (`REJECT "refund is unavailable"`; line 65 `REJECT "unsupported redeemer"` matches the authority's example verbatim); ABA-06; pre-lock corroboration FC05 `port.abas:25` |
| every path terminates explicitly (all arms end in REJECT; no fall-off) | ABA-05; LD-A4 ("The compiler never manufactures a branch") |

Absent (my greps this session, all empty): dotted `TARGET Cardano.PlutusV3`,
`WITH … END WITH`, `MATCH`/`WHEN`, `TRANSACTION_*` builtins, `FOR EACH`/`UP
TO`/`NEXT`, in-file `TYPE`, `CONST`, boolean `AND`/`OR` operators, `REQUIRE …
ELSE`, numeric `REJECT` codes, CABOL `*>`, C/Pascal/Prolog comment forms,
`IMPORT` (ABA-19 single surface; ABA-20 gap table; A3; A7). Mechanical hygiene
re-run: no tabs, no trailing whitespace (perl check), ASCII (`file`), final
newline `0a` (`tail -c 1 | xxd`), every non-comment line's indent a multiple of
4 (awk check), one statement per line (ABA-18).

(b) **The parse failure is reproduced and logged.** My own run this session,
the mandate's exact command, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas:28:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical to (i) the recorded mechanical state in the mandate and (ii) the
regenerated VERIFICATION.md adabasic section (command, exit 1, state
`parse-rejected-route-prelock`, same located diagnostic, date 2026-09-23,
surface-baseline pin `2c2700dcc…`). The rejected form is the fixture's own
locked spelling `TARGET PlutusV3` (`family_vesting_claim.abas:2`); HARNESS.md
"Baseline route evidence" records the identical `[ABAS-E2101]` rejection of the
locked fixture itself at `2:1`. This is precisely the rubric §5 A6 scenario: a
sanctioned locked-surface form rejected by the pre-lock route — evidence, not a
defect. Per the mandate, A3 was judged by sanction, not by route behavior; a
clean exit 0 is impossible at base for any locked-surface artifact and was not
demanded.

**Route-binary freshness at the base pin (re-verified, not assumed):**
`_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45 (unchanged
since round 1); `git log --oneline 2c2700dcc..HEAD -- src/adabasic src/kernel
src/common src/backend src/cps` (adabasic's dependency closure; HEAD advanced
to `1554b0791` since round 1) is **empty** — the two post-round-1 commits
(revise `2a316f449`, normalization `1554b0791`) touched no file in the closure.
No build was run (mandate prohibition). The route speaks the base-pin adabasic
source.

## Class-by-class re-scoring on the revised artifact (procedure step 2)

### 1. Fidelity (blocking) — PASS, zero findings

I re-read `escrow.ak` in full and re-mapped every policy-bearing element
independently (not deferring to round 1's table, though the result agrees with
it). LIMITATIONS adabasic bullets are cited by their file lines (9–18):

| Source policy (escrow.ak line) | Where accounted |
|---|---|
| `spend` purpose; `else(_) { fail }` (35–41, 166–168) | header `purpose: spending` (artifact:8) + `SPENDING CONTEXT Ctx` (artifact:32); LD-A3: wrong purpose rejects at SPENDING CONTEXT; A9 — purpose never swapped |
| `find_input`/own-address derivation (43–44) | LIMITATIONS:9 (no tx input/output access) |
| RecipientDeposit: exactly one input + one output at own address (51–52) | LIMITATIONS:9 |
| RecipientDeposit: InlineDatum decode of input and output UTxOs (53–54) | LIMITATIONS:10 |
| RecipientDeposit: input datum `Initiation`, output datum `ActiveEscrow`, initiator/recipient/bundle continuity (55–75) | LIMITATIONS:10,16; artifact comment 39–47 |
| RecipientDeposit: `value_geq(output.value, input.value ⊕ recipient_assets)`, extra ada allowed (77–86) | LIMITATIONS:11 (exact, incl. the `PolicyId x AssetName x Int` = `MValue` structure of escrow.ak:16–17); artifact comment 43–47 states ≥-with-extra-ada correctly |
| RecipientDeposit: no signature check, anyone may deposit (source comment 46–49) | subsumed by LIMITATIONS:17 net deviation (artifact rejects what source conditionally accepts — strictly fail-closed, never fail-open) |
| CancelTrade: `[input],[]` isolation (96–97) | LIMITATIONS:9 (general) + :14 ("the whole arm rejects") |
| CancelTrade/Initiation: `address_pub_key` + initiator-only `key_signed` (101–104) | LIMITATIONS:12 (exact; FAM-2 re-verified this session: no invented identity, no Address→PaymentKeyHash spelling exists) |
| CancelTrade/ActiveEscrow: repay both original deposits `get_all_value_to`+`value_geq` (112–123) | LIMITATIONS:14 |
| CancelTrade/ActiveEscrow: `one_of_keys_signed` either-party (124–131) | LIMITATIONS:13 (boolean OR unattested — ABA-20 gap table row) |
| CompleteTrade: ActiveEscrow datum required (142–147) | LIMITATIONS:15 ("datum-variant discrimination") |
| CompleteTrade: crossed bundles initiator←recipient_assets, recipient←initiator_assets (148–153) | LIMITATIONS:15 + artifact comment 59–62 (crossing stated correctly) |
| CompleteTrade: `all_key_signed` both parties (154–161) | LIMITATIONS:15 + artifact comment 59–61 |
| `EscrowRedeemer` variants + RecipientDeposit payload (29–33) | LIMITATIONS:16 (payload binding unattested beyond LD-A4's bare REDEEMER selection; arms select on variant name only); artifact CASE names match the constructors |
| `Option<EscrowDatum>` typed decode (37, per-arm expects) | LIMITATIONS:18 (missing/malformed datum rejects at the DIM — matches LD-A3 DIM semantics); artifact comment 33–34 + line 35 |
| Net deviation: artifact rejects all three arms where source conditionally accepts | LIMITATIONS:17, explicit and prominent — no silent simplification (A2) |

The source contains no numeric literals, hashes, or deadlines (all policy data
is datum-carried), so there is no literal to mistranscribe; the only comparison
semantics (≥ with extra ada) is recorded exactly. The fail-closed posture is
strictly safer than the source (round-1 confirmations C-2/C-3 stand; nothing in
the revise disturbed them — F-1 changed a type identifier only). Round-1
comment-precision observations O-1…O-3 (artifact:42–43 "both asset bundles
unchanged" phrasing; artifact:61–62 omission list; per-arm InlineDatum not
repeated for Cancel/Complete) persist verbatim in the revised bytes and remain
**non-blocking observations, not findings**: each concerns narrative comment
phrasing while the LIMITATIONS entries state the same policy precisely, every
arm rejects, and round 1 required no correction for them ("no correction
required"). No new fidelity issue arises from the one-line change: the
corrected type spelling `EscrowDatum` is the source's own name for the datum
type (`escrow.ak:19`), which *improves* traceability.

### 2. Surface legality (blocking) — PASS, zero findings

Full token inventory in the A6(a) table: every statement form is the fixture's
or LD-A4's sanctioned shape; every ABA-20 unsanctioned construct is absent
(grep-verified this session); no cross-language leakage; one surface throughout
(ABA-19). The corrected line 35 is now *more* firmly sanctioned than before:
LD-A3's DIM row requires "the named exported type" of the USES module, and
under the fixture convention the module `EscrowDatumV1` exports `EscrowDatum`.
Route behavior was not used as the legality test (mandate; rubric §5): the
pre-lock route rejects the locked fixture itself, and the artifact was judged by
sanction.

### 3. Idiomaticity (quality) — PASS, zero findings (round-1 F-1 resolved)

With line 35 corrected, the artifact reads exactly like the fixture/CU-041
house style: PascalCase `CONTRACT Family<Unit><Phrase>` (ABA-17), short `Ctx`,
uppercase keywords, one typed DIM decode (ABA-07), rationale comment per arm
(ABA-10 spirit), lowercase quoted REJECT messages matching the authority's
examples, explicit `CASE ELSE` for totality (ABA-12), 4-space indentation, one
statement per line (ABA-18), and wave-wide consistency with CU-005/CU-041/
CU-112/CU-148/CU-019 (all now `<X>State|<Role>Datum AS <X>Datum`). No residual
class-3 finding; nothing in the revised bytes introduces one.

### 4. Honesty (blocking) — PASS, zero findings; no REJECT trigger

- LIMITATIONS adabasic bullets 9–18 re-audited line-by-line against `escrow.ak` this session (table in class 1) — accurate, no overstated fidelity; bullet 17 is candid about the net deviation; bullet 18's schema-nonexistence disclosure re-confirmed by my own grep (`EscrowDatumV1` in `src/`/`test/`: no match).
- The revise changed no adabasic-side claim (git diff: adabasic LIMITATIONS section untouched); the surviving presumption wording remains true after F-1 (see correction verification above) — not a stale or misleading claim.
- VERIFICATION.md adabasic section: command, exit 1, state, located diagnostic — I reproduced exit and diagnostic byte-identically (A6(b)). Real gate data, regenerated after the revise (date 2026-09-23); no fake verification data. The uncertainty-4 claim ("parse route not run by the lane; controller verifies") is consistent with WORK-ORDER-TEMPLATE §6 ("VERIFICATION.md is **not** yours"), which I re-read this session.
- SOURCE.md (unchanged, hash = round-1 pin): row CC-0017, repo, pin `cbc86fc5d5a2…`, path, sha256, license MIT, base pin, translation date — all match the mandate, my independent `shasum` of the corpus file, `waves/W0-pilot-selection.md:29`, and the corpus `LICENSE` head (MIT, Copyright (c) 2025 Cardano Foundation). "Provenance verified by lane: yes" is a claim about the lane's own run, not re-executable by me; it is consistent with reality (recorded hash matches the file) and is credited no further.
- Artifact narrative (14–25, 33–34, 39–63) matches the source's own comments (escrow.ak:10–14, 46–49, 77–79, 88–94, 135–137) without exaggeration; "cannot be verified … fails closed" language never claims enforcement the artifact lacks.

### 5. License/provenance (blocking) — PASS, zero findings

- Header (artifact:1–12) is the WORK-ORDER-TEMPLATE §7 block exactly: the twelve exact keys, exact order, consecutive lines, file begins with them, nothing between them; `base-commit` = the campaign pin; `date: 2026-09-22`; `lane: pilot-cc-0017-adabasic`; `reviewer: queued` — still correct at this stage (only the controller fills the reviewer at acceptance; the revise lane rightly did not self-fill it, and this round-2 ACCEPT is what now authorizes the controller to do so). A1 covered; A9 (`purpose: spending` = source `spend`) preserved.
- License MIT verified at the source this session (corpus `LICENSE` head); no GPL/AGPL involvement (A8 clean).
- Source identity: `source-repo`/`source-commit`/`source-path`/`source-sha256` all match the mandate and my independent hash run; the checkout directory name `cbc86fc5d5a2` matches the pin prefix.
- The revise did not touch the header (single-line diff), so round 1's pass carries forward on re-verified bytes.
- Round-1 observation O-5 (style-guide ABA-02's example key spellings vs the template's exact keys) remains an advisory to the style-guide maintainer, not an artifact defect; the artifact follows the generation authority.

### 6. Parse evidence (blocking) — PASS, zero findings

VERIFICATION.md (regenerated 2026-09-23, post-revise) records for adabasic:
command `dune exec adabasic -- parse <artifact>` (via
`_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, the located first diagnostic, and the
surface-baseline pin; I reproduced exit and diagnostic exactly with the
mandate's command (A6(b)). Route-binary freshness at the pin re-verified via
the dependency-closure git log (empty `2c2700dcc..HEAD`). The failure is
logged, not hidden — the opposite of the class-6 REVISE trigger. A5 satisfied
at the baseline pin. (The other four language sections of VERIFICATION.md are
outside this artifact review and were not scored; I note only that the pascard
row's `parsed-clean` state is that route's business, not this artifact's.)

## Verdict-law application (final round)

Rubric §2: ACCEPT = zero findings in all six classes. Round-1's sole correction
is applied exactly and verified byte-level; independent re-scoring finds zero
findings in all six classes; a6_confirmed is true and the route rejects, so per
the mandate the coverage is recorded as **`accepted-pending-route`** (not plain
"accepted" — the parse is not clean, and per rubric §5 that is the correct,
non-defective state for a locked-surface artifact at base). No REVISE trigger
(no unapplied or misapplied correction, no new finding), no REJECT trigger (no
dishonesty; the artifact can pass and does pass). No escalation needed.

## Non-blocking observations carried forward (no action required)

- **O-1/O-2/O-3 (round 1, unchanged):** narrative-comment precision items at artifact:42–43, 61–62, and the per-arm InlineDatum coverage — all judged non-findings by round 1 with the same bytes; the LIMITATIONS entries state each policy precisely and every arm rejects, so no enforcement impact. Recorded here for scope honesty.
- **O-4 (round 1, unchanged):** the narrative comment block between the 12-key header and `CONTRACT` (artifact:14–25) — template governs the header block itself (satisfied); apostrophe comments are legal anywhere on the locked surface.
- **O-5 (round 1, unchanged):** ABA-02 example-key spelling vs WORK-ORDER-TEMPLATE §7 keys — documentation inconsistency between two campaign docs; advisory to the style-guide maintainer.
- **O-6-new:** the adabasic LIMITATIONS uncertainty-1 sentence ("the exported type/variant spellings are presumed resolvable") predates the correction and now reads slightly broader than needed (the DIM spelling is resolved; only the module's eventual existence remains presumed). Round 1 explicitly permitted keeping the text and treated the note as optional; the sentence remains truthful. Observation only.

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` revised artifact → `b3b68e17a14db70141eff6511c283f01370eedcb55910febe407c0bf5fab5296` = mandate-recorded hash. **Match.** `wc -l` → 68.
2. `git show be17e1b92:<artifact> | shasum -a 256` → `4883194604b960cc5e938642737f2c8966d8efeb1e329112dacda79e06ab70ac` = round-1 dossier pin. **Pre-revise bytes identified; diff is exactly F-1** (`git diff be17e1b92 HEAD -- <artifact>`: single hunk, line 35 only). `git status --porcelain <unit dir>`: clean.
3. Parse gate (mandate's exact command): `_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.abas` → **exit 1**, diagnostic `.abas:28:1: [ABAS-E2101] TARGET requires a dotted target name` = VERIFICATION.md adabasic row byte-identically. **Reproduced.**
4. `shasum -a 256` corpus `escrow.ak` → `b18ccbec…` = expected (mandate, header, SOURCE.md). **Match.** Read in full (169 lines).
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` = style-guide tier-1 hash. **Match.** Read in full.
6. Binary staleness vs base pin: `ls -la` (exe mtime Sep 14 08:45) + `git log --oneline 2c2700dcc..HEAD -- src/adabasic src/kernel src/common src/backend src/cps` → **empty** at HEAD `1554b0791`. **Not stale for this route.** `git merge-base --is-ancestor 2c2700dcc HEAD` → true.
7. License: `head -3` corpus `LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation". **Match** with header/SOURCE.md/W0 row.
8. Header conformance: artifact:1–12 vs WORK-ORDER-TEMPLATE §7 (read this session): twelve exact keys, exact order, consecutive, file starts with them, `reviewer: queued`. **Conformant.**
9. Surface inventory: full statement-line extraction (`grep -vn "^'"` + blank filter); greps for pre-lock/foreign forms (`TARGET Cardano.`, `WITH`, `MATCH`, `WHEN`, `TRANSACTION_`, `FOR EACH`, `UP TO`, `NEXT`, `TYPE`, `CONST`, `REQUIRE … ELSE`, numeric REJECT, `*>`, `//`, `/*`, `IMPORT`, boolean `AND`/`OR`, `REM `) → **all empty**. **Clean.**
10. Mechanical hygiene: perl tab/trailing-whitespace scan (clean; BSD `grep -P` unavailable — first attempt errored rc=2 and was redone with perl), `file` → ASCII text, `tail -c 1 | xxd` → `0a`, awk indent-multiple-of-4 check on non-comment lines → no violations.
11. Convention comparison: `grep -n 'DIM \|USES '` CU-005/CU-041/CU-112/CU-148/CU-019 → revised line 35 matches the wave-wide convention (CU-019 also corrected in the revise, corroborating consistency).
12. Schema nonexistence: `grep -rn EscrowDatumV1 src/ test/` → no match; `grep -rln VestingDatumV1 src/ test/ examples/family` → only the three locked fixture files. Basis for C-1 carry-forward and bullet-18 accuracy.
13. Authority reads: REVIEW-RUBRIC.md (full), sections/adabasic.md (full), PHASE8 HTML extracted text (LD-A3 table + LD-A4 in full; FAM-2 located and read), HARNESS.md baseline-evidence section, WORK-ORDER-TEMPLATE.md §1–§7, W0-pilot-selection.md CU-017 row (line 29), FC05 `port.abas` (hashed; REJECT-form precedent).
14. Round-1 dossier + its SHA256SUMS read in full; every authority/companion hash in it re-run against current bytes (results: authorities and SOURCE.md unchanged; LIMITATIONS.md/VERIFICATION.md changed by the revise as recorded; CU-019/CU-112 sibling hashes changed by their own revises — outside this scope).

## Not checked / out of scope

- Route diagnostics beyond the first error: the pre-lock route fails fast at 28:1 (`TARGET`), so later locked forms (USES/SPENDING CONTEXT/DIM/SELECT CASE lines) were never exercised through it; per mandate and rubric §5, A3 was judged by sanction. A parse-clean run is impossible at base for any locked-surface artifact (HARNESS baseline evidence).
- No build, no compile-to-UPLC, no semantic/execution testing (mandate prohibition; route is pre-lock anyway). Corpus code never executed (hard law).
- Sibling-language artifacts of this unit (`.cabol`, `.clog`, `.karda`, `.pascard`) — not scored; the revise's changes to them and to their LIMITATIONS sections were observed only to confirm the adabasic section was untouched.
- Lane-side actions claimed in SOURCE.md ("Provenance verified by lane: yes") — not re-executable; judged only for consistency (consistent).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — deliberately not read or hashed (hard law); A11/A12 are controller-owned.
- Upstream GitHub state for pin `cbc86fc5d5a2…` — no network verification; the local corpus checkout is the source of record per the mandate and its directory name matches the pin prefix.
- Phase 8 HTML: LD-A3/LD-A4/FAM-2 read this session; other languages' sections not read (not needed for this artifact).

## Finding register

- **None.** Zero blocking findings, zero quality findings. Round-1 F-1: applied exactly (verified byte-level). Observations O-1…O-6 (above) require no action.

**Verdict: ACCEPT (round 2, final). Coverage: `accepted-pending-route`.
a6_confirmed: true. parse_clean_confirmed: false (route exit 1 on the
fixture-sanctioned `TARGET PlutusV3` spelling — recorded A6 evidence, not a
defect). Honesty clean; no escalation.**
