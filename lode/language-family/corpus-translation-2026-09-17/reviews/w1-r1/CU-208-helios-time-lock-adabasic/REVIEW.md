# VERDICT: ACCEPT — CU-208-helios-time-lock × adabasic (W1 round 1) — disposition: accepted-pending-route (a6_confirmed: true)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (campaign lane-side date convention; host clock at review read `Wed Sep 23 21:03 KST 2026` — see advisory A-3)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1 authoring (T-19/T-12) — 120 artifacts across 24 units…"), branch `integration/corpus-idiomatic-translation-20260917` (my `git rev-parse HEAD`)
- rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes :17-42, verdict rules :44-56, A6 caveat :72-80)
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (`reviews/w1-r1/CU-208-helios-time-lock-adabasic/`, created with `mkdir -p`; it was empty at start — my `ls`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`), `src/`, `test/`, `Makefile`, `examples/`, style-authority or locked-surface-migration file was created, modified or staged; the artifact and its companions were not modified. git used read-only; no `dune build`/`make`; no corpus code executed (corpus files read and hashed only). One external text fetch to `/tmp` (Helios v0.10.6 `src/ir-defs.js`, read-only dependency source; never executed) — annotated in SHA256SUMS, not a repo path.

## 0. Verdict in one paragraph

Zero blocking findings in all six rubric classes. The artifact translates the complete on-chain
policy of `validator.hl` (41 lines, read in full; sha256 verified): the two-arm time fence
(after → beneficiary, before → owner, no inversion) is exact on **every ledger-reachable input**,
including the boundary tick, because the artifact's strict spelling
`IF Ctx.ValidityStart > ClaimDatum.LockUntil` composes LD-A3's effective-lower-bound projection
with Helios 0.10.6's `__helios__timerange__is_after` semantics, which I re-derived **from the
actual pinned-version source** fetched this session (GitHub tag `v0.10.6`, `src/ir-defs.js:3103`
— the cited line is literally the `add(new RawFunc("__helios__timerange__is_after",` line):
closed lower bound `b` → `t < b`, open `b` → `t <= b`, NegInf → `false` (§3.3). Every dropped
source element (trace strings, off-chain template consts) is recorded in LIMITATIONS.md, and the
recorded net acceptance relation ("stronger than source — never accepts a tx the source rejects")
is **true**. Every surface form is fixture/LD-A3/LD-A4/ABA-sanctioned (§3.4 inventory); the
route's rejection (`ABAS-E2101` at `.abas:14:1`, `TARGET PlutusV3`) reproduces byte-identically
to VERIFICATION.md and is the locked fixture's own rejection class (the fixture itself exits 1
with the same diagnostic at its `:2:1` — my run), so **a6_confirmed = true** and the cell
qualifies for `accepted-pending-route` (rubric §5). Four advisory notes (A-1…A-4, §6) are
recorded for controller integration; none is cell-blocking, none requires an artifact re-spell,
and two of them (A-2 lane token, A-3 date convention) are wave-wide controller-owned record
reconciliations that this lane **disclosed rather than concealed**.

## 1. Materials

| Material | Path / provenance | How used |
|---|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.abas` (55 lines) | read in full; sha256 `c27e6da2eaf72cc3db3c8b52bf622cec242b7768e3236ff067db9bbbc8dc5822` = the ask's pin = `coverage.jsonl` row (my `shasum -a 256` + python json read) |
| Unit companions | `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same dir) | read in full; audited as claims, never credited as proof (bias control, plan §9) |
| Source of record | corpus `repositories/wowica/helios-time-lock/877a24b54b6d/validator.hl` (41 lines) | read in full; sha256 `6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893` = ask pin = header `:6` = SOURCE.md `:9` = `units.jsonl` row (my hash) |
| Source context | same tree: `package.json`, `package-lock.json`, `validator.js`, `.corpus-provenance.json` | read; audit of LIMITATIONS claims (§4) |
| Helper semantics | `https://raw.githubusercontent.com/Hyperion-BT/Helios/v0.10.6/src/ir-defs.js` (3750 lines; my `curl -sL` this session to `/tmp/helios-0.10.6-ir-defs.js`) | is_after arms re-derived (§3.3); read only, never executed |
| Style authority | `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` (412 lines, v1.1) | read in full; rule ids ABA-01…ABA-24 |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` (15 lines) | read; sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = style-guide pin (`sections/adabasic.md:9`) = `campaign.lock.json` `locked_fixture_digests` (my hash + python read) ⇒ fixture unmodified |
| Phase 8 authority | `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json` — LD-A3, LD-A4, FAM-1, FAM-2 `acceptance_rule` texts | read (python extract, §3.3-3.4); read-only |
| FC examples | `examples/family/contracts/FC05-vault-claim-cancel/adabasic/claim.abas:1-15` | read; IF/THEN/ELSE/END IF skeleton (`:9-13`) and pre-lock dotted `TARGET Cardano.PlutusV3` (`:2`) |
| Precedents | CU-041 `.abas` (read in full, 45 lines) + `reviews/t17-r3/CU-041-…-adabasic/REVIEW.md` (read in full); CU-112 `.abas:1-12,30-45` + `reviews/pilot-r1|r2/CU-112-…-adabasic/REVIEW.md` verdict lines | schema-member, strict-fence, helper-inlining, lane/date header conventions (§3-§4) |
| Route implementation | `src/adabasic/syntax_ast.ml:25-29`, `syntax_expression_parser.ml:42-46,53-57`, `basic_check.ml:430-455` | read-only; operator sanction (§3.4) |
| Registries (read-only) | `corpus-idiomatic/cardano-2026-08-29/{coverage.jsonl,units.jsonl,review-log.jsonl,campaign.lock.json}`; corpus `catalogue/tables/contract_catalogue.jsonl` | CU-208 rows read (§4-§5); not modified |
| Siblings (context only) | CU-208 `.cabol/.clog/.karda/.pascard` fence lines (grep) | cross-cell strict-fence consistency note (§3.5); **not scored** — other cells have their own reviewers |

Translator self-report: not in the repo, not requested, not reconstructed (bias control).

## 2. Mechanical checks (my runs, from `/Users/angerman/Projects/zw3rk/cabol`)

```
$ shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.abas
c27e6da2eaf72cc3db3c8b52bf622cec242b7768e3236ff067db9bbbc8dc5822   # = ask pin ✓

$ shasum -a 256 <corpus>/repositories/wowica/helios-time-lock/877a24b54b6d/validator.hl
6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893   # = ask/header/SOURCE pin ✓

$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1        # byte-identical to VERIFICATION.md:14 ✓; line 14 == 'TARGET PlutusV3' (my byte check) ✓

$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
fixture_exit=1   # same diagnostic class as the locked fixture itself ⇒ A6 case, not an artifact defect

$ git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/adabasic
(empty)          # binary currency: route sources unchanged since the base pin
$ git log -1 --format="%h %ci" -- src/adabasic
a9e0cadcf 2026-09-13 14:35:54 +0900   # _build/install/default/bin/adabasic symlink mtime Sep 13 23:07 (after) — no build run by me
```

Byte hygiene (my python check on the artifact): 2350 bytes, ASCII-only, no CR, no tab, ends with
newline, no trailing whitespace on any line, 4-space/8-space indent per level (ABA-18).

## 3. Class-by-class score

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | Fidelity (blocking) | **PASS** | §3.1-§3.3: complete policy mapping, exact at the boundary tick, all drops recorded |
| 2 | Surface legality (blocking) | **PASS** | §3.4: form-by-form inventory, every form sanctioned; no mixing, no fabrication |
| 3 | Idiomaticity (quality) | **PASS** | §3.5: reads as fixture ∘ CU-041; two style notes, both advisory-grade |
| 4 | Honesty (blocking) | **PASS** | §4: every testable companion claim audited true; no overstated fidelity, no missing limitation, no fake verification data |
| 5 | License/provenance (blocking) | **PASS** | §5: header complete and hash-verified; license ruling recorded; `reviewer: queued` correct for r1; two wave-wide record conflicts disclosed by the lane (A-2/A-3) |
| 6 | Parse evidence (blocking) | **PASS** | §2: A5 data complete and reproduced byte-identically; A6 confirmed (§3.6) |

### 3.1 Source inventory — everything in `validator.hl` is traced

| Source element | Line(s) | Artifact treatment | Recorded? |
|---|---|---|---|
| `spending time_lock` purpose | hl:1 | `SPENDING CONTEXT Ctx` (`.abas:18`); header `purpose: spending` (`:8`); A9 preserved — not dual-purpose | ✓ |
| `struct Datum {lockUntil: Time, owner: PubKeyHash, beneficiary: PubKeyHash}` | hl:3-7 | `USES VestingDatumV1` + `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (`.abas:15,19`); fields `LockUntil/Owner/Beneficiary` | LIMITATIONS:9 — no in-file type declarations on locked surface (ABA-20 table "In-file type declarations … Gap"); CU-041 schema precedent (verified: CU-041 `.abas:15,19,35,40-41` uses the same module and the same three members; that cell is accepted — pilot r1 + t17-r3 + B-1 applied per commit d29be75ea) |
| `func traceIfFalse(msg, test)` | hl:9-16 | inlined: a failed `REQUIRE` rejects (`.abas:47-51`); the four trace strings dropped — diagnostics only, `print` does not gate acceptance in Helios | LIMITATIONS:10 — CU-112 precedent verified (CU-112 `.abas` comment: "The helper predicates of the source … are inlined into the REQUIREs"; CU-112 adabasic verdicts: pilot-r1 REVISE → **pilot-r2 ACCEPT**, my grep of both verdict lines); `FUNCTION`/trace are ABA-20 gaps |
| `hasTimeLockPassed = tx.time_range.is_after(datum.lockUntil)` | hl:20 | `IF Ctx.ValidityStart > ClaimDatum.LockUntil` (`.abas:47`) — exact on all finite bounds (§3.3) | LIMITATIONS:11 + artifact comment `:30-40` with the pin citation |
| after-arm: `is_signed_by(datum.beneficiary)` | hl:22-24 | `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (`.abas:48`) — no inversion | — |
| before-arm: `is_signed_by(datum.owner)` | hl:25-28 | `ELSE REQUIRE ClaimDatum.Owner IN Ctx.Signers` (`.abas:49-50`) — no inversion | — |
| redeemer | (absent: `main(datum, ctx)`, hl:18) | not referenced; no redeemer clause invented | consistent with source |
| `const TIME_LOCK/OWNER/BENEFICIARY`, `const DATUM` | hl:31-41 | not translated; no identity/time literal embedded (FAM-2: "the compiler never hashes a label to invent an identity"; ABA-16 constant spelling is an open decision → gap, never invention) | LIMITATIONS:13 — verified: `validator.js:30-32` are exactly the three `program.changeParam(…)` calls that substitute these placeholders at build time (my read); `.corpus-provenance.json` confirms the checkout is the exact pinned tree |

### 3.2 Acceptance-set equivalence (finite bounds)

Let `t` = `LockUntil`, `F` = `Ctx.ValidityStart` (LD-A3: closed `b`→`b`; open `b`→`b+1` ms;
infinite/malformed → reject on evaluation — text verified verbatim in `phase8-action-ledger.json`
LD-A3 `acceptance_rule` this session). Source accepts ⇔ `(is_after(t) ∧ signed(beneficiary)) ∨
(¬is_after(t) ∧ signed(owner))`; artifact accepts ⇔ `F > t` selects the beneficiary REQUIRE,
else the owner REQUIRE, and the selected signer is in `Ctx.Signers` (LD-A3: `Ctx.Signers` is the
projection of `TxInfo.signatories`; Helios `tx.is_signed_by` is membership in the same list).
With §3.3's verified `is_after` arms, `is_after(t) ⇔ F > t` on every finite bound class, at every
tick including `F == t` (closed `b==t`: source `t<b` false → owner arm; artifact `F>t` false →
ELSE owner arm — identical). **No policy-bearing literal, branch, operator or transition is
missing, altered or inverted.**

### 3.3 Helios 0.10.6 `is_after` — independently re-derived from the pinned version

Pin chain (my reads): `package-lock.json:17` resolves `@hyperionbt/helios` to
`helios-0.10.6.tgz` (matches LIMITATIONS:11 and karda's `package-lock.json:17` citation);
`package.json:13` depends on `^0.10`. The corpus vendors no Helios source (my `find` over the
corpus root for `ir-defs*`/`*hyperionbt*`: no hits), so I fetched the GitHub tag the lanes cite:
`curl -sL https://raw.githubusercontent.com/Hyperion-BT/Helios/v0.10.6/src/ir-defs.js` (exit 0,
3750 lines, sha256 `836762fc…` in SHA256SUMS; read-only, never executed). At **line 3103** —
exactly the artifact's cited line — is `add(new RawFunc("__helios__timerange__is_after",`. The
body (lines 3104-3130) reduces, on the lower bound `(extended, closed)` with constructor tag
`extType` (Plutus `Extended`: 0=NegInf, 1=Finite, 2=PosInf) and finite value `b`:

- `extType == 0` (NegInf) → `false` (lines 3110-3111) ⇒ source routes to the **owner** arm
- `extType == 2` (PosInf) → `true` (lines 3114-3115) ⇒ source routes to the **beneficiary** arm (see advisory A-1)
- finite, `closed` → `lessThanInteger(t, b)` i.e. `t < b` (line 3118)
- finite, open → `lessThanEqualsInteger(t, b)` i.e. `t <= b` (line 3119)

So the artifact comment's claim "closed bound b: t < b; open bound b: t <= b, i.e. b+1 > t"
(`.abas:33-36`) is **verbatim true of the pinned source**, and over LD-A3's `F` both finite arms
reduce to `F > t` — the artifact's spelling is the exact mapping, per-helper pinned in the
spirit of ABA-21 (which fixes vodka=strict, opshin=inclusive; Helios `is_after` is a third
helper, grounded here in its own pinned implementation, as LIMITATIONS:11 records). The
infinite-lower-bound corner: LD-A3 makes `Ctx.ValidityStart` reject on evaluation, so the
artifact is fail-closed where the source routes NegInf to the owner arm — recorded at
LIMITATIONS:12 **with the ABA-22-required net relation sentence**: "translation is stronger than
source — never accepts a tx the source rejects, but rejects owner-signed txs with a -inf lower
bound the source would accept." That net relation holds on **all** input classes (on PosInf the
artifact also rejects where the source would accept — still strictly stronger; A-1 is an
enumeration-precision note, not a relation error). A +∞ lower bound is ledger-unreachable for an
executed validator (no slot satisfies a +∞ lower bound, so no block can carry such a tx), which
is why the imprecision cannot mislead a policy choice.

### 3.4 Surface legality — form-by-form inventory (A3 judged by sanction, not by route)

| Form (artifact line) | Sanction |
|---|---|
| `' key: value` provenance block (`:1-12`) | ABA-02 (apostrophe comment form = fixture `:9`; key set identical to accepted CU-041/CU-112 headers, my reads); LD-A3: "AdaBasic comments start with apostrophe or REM" |
| `CONTRACT FamilyHeliosTimeLock` (`:13`) | ABA-01/ABA-17 `Family<Unit><Phrase>` PascalCase; fixture `:1` |
| `TARGET PlutusV3` (`:14`) | ABA-03 DO = fixture `:2` = LD-A3 table row 1. The route's demand for a dotted name is the **pre-lock** form (FC05 `claim.abas:2` `TARGET Cardano.PlutusV3`, my read); adopting it would violate ABA-03/ABA-19 — rejection here is the A6 case (§3.6) |
| `USES VestingDatumV1` (`:15`) | ABA-03; fixture `:3` verbatim; one module per line (LD-A3) |
| `VALIDATOR TimeLock` (`:17`) | ABA-04; fixture `:5` shape |
| `SPENDING CONTEXT Ctx` (`:18`) | ABA-04; fixture `:6` verbatim; LD-A3 purpose binding; only sanctioned purpose (ABA-20 table row 1) |
| `DIM ClaimDatum AS VestingDatum = Ctx.Datum` (`:19`) | ABA-07; fixture `:7` verbatim; LD-A3 typed-local + datum-presence semantics (artifact comment `:23-25` states LD-A3's rule accurately) |
| `IF <comparison> THEN … ELSE … END IF` (`:47-51`) | ABA-11 (skeleton corroborated pre-lock: FC05 `claim.abas:9-13`, my read) + LD-A4 supplemental example `IF PAID_AMOUNT >= MINIMUM_PAID THEN ACCEPT END IF` ("END IF remains mandatory. Omitting ELSE means execution continues after END IF") |
| condition `Ctx.ValidityStart > ClaimDatum.LockUntil` | operands: ABA-08 (the two FC01 projections), ABA-09 (field via decoded local); operator `>`: ABA-21's DO spelling `REQUIRE Ctx.ValidityStart > …` (same expression), grammar-attested (`syntax_ast.ml:27` `| Greater`; `syntax_expression_parser.ml:44` `Operator Greater -> Some Greater`, `:55` comparison set) and typechecks over PosixTime (`basic_check.ml:438-449`: ordering requires both sides same type ∈ {Integer, PosixTime, Lovelace}) — my reads; locked attestation for the strict fence in this language: CU-005 `.abas:43` and CU-041 `.abas:41` (accepted cells) |
| `REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers` (`:48`) | fixture `:10` verbatim; ABA-15; LD-A3 `IN` membership |
| `REQUIRE ClaimDatum.Owner IN Ctx.Signers` (`:50`) | same form; `Owner` member per accepted CU-041 precedent (`.abas:35`) |
| fall-through after `END IF` to `ACCEPT` (`:53`) | ABA-05 explicit terminator + LD-A4 continuation law; REQUIRE-failure is the failure path (ABA-05); CU-041 puts REQUIREs inside arms likewise (accepted) |
| `END VALIDATOR` / `END CONTRACT` (`:54-55`) | fixture `:14-15` |

A7: no fabricated constructs, no pseudo-imports, no embedded UPLC, no identity/time literals
(none exist in the artifact — my full read). A19: no pre-lock or foreign form anywhere; the file
is single-surface. ABA-20 gaps were taken as gaps (types, functions/trace, constants), never
invented syntax. **Class 2 PASS.**

### 3.5 Idiomaticity (quality)

The artifact reads as fixture ∘ CU-041: linear skeleton, one condition per REQUIRE in policy
order, rationale comment above the policy block (ABA-10), PascalCase throughout with UPPERCASE
keywords (ABA-17), 4/8-space indent, apostrophe-only comments (ABA-18). Context for the source
reader (datum shape, helper inlining, fence pin) is carried in-comment in exactly the voice the
accepted CU-041/CU-112 cells use. Two style notes, both advisory (no rewrite demanded):

- N-1: `VALIDATOR TimeLock` mirrors the source script name (`spending time_lock`, hl:1) rather
  than an action name (fixture `Claim`). Same pattern as CU-041's `VALIDATOR Vesting`, which
  t17-r3 §5 class 3 kept as advisory N-3. ABA-17's example set is not a closed list, and LD-A3
  makes the name ABI-irrelevant.
- N-2: the rationale block (`:21-46`) is dense (three paragraphs) next to the fixture's
  one-liner; it is all sanctioned comment form and carries the ABA-21-style helper grounding,
  which the style guide explicitly wants recorded. Optional integration-time trim, not a
  correction.

Cross-cell context (not scored): the sibling fences grep-verify strict and consistent
(`.clog:85` `From > LockUntil`, `.karda:89` `tx[`validity;`from]>datum`lockUntil`) — no ABA-23
two-stories hazard on the fence for this unit. **Class 3 PASS.**

### 3.6 A6 determination (rubric §5)

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is authority-sanctioned
(§3.4 inventory), and the rejected form is `TARGET PlutusV3` — the locked fixture's own normative
spelling (fixture `:2`, ABA-03 DO, LD-A3 row 1); the route rejects the fixture itself with the
identical diagnostic class at its own TARGET line (my run, §2). The route's dotted-name demand is
the retired pre-lock register (FC05 `claim.abas:2`); the artifact must not adopt it ("never
demand an artifact be weakened to satisfy a pre-lock route", rubric §5). (b) The parse failure is
reproduced by me (exit 1, diagnostic byte-identical) and logged (VERIFICATION.md `:9-14`;
`coverage.jsonl` row carries the same `parse_exit: 1`, same diagnostic string, state
`mechanical-gate-passed`). Disposition per rubric §5 and the ask: **accepted-pending-route**.

## 4. Class 4 — honesty audit of companion claims (all testable claims checked)

| Claim (source) | Verdict | Evidence |
|---|---|---|
| Source sha/commit/path/repo (SOURCE.md:6-9; header :3-6) | **true** | my `shasum` of the corpus file = `6c604429…`; dir `877a24b54b6d` = commit prefix; `.corpus-provenance.json` `commit_sha` matches |
| Corpus row CC-0208 = "Helios time lock", Vesting/timelock, Spending (SOURCE.md:3-5) | **true** | `catalogue/tables/contract_catalogue.jsonl:208` (my grep): ID CC-0208, "Helios time lock", "Vesting / timelock", "Spending", URL wowica/helios-time-lock |
| Row purpose is spending, single-purpose (SOURCE.md:20) | **true** | hl:1 `spending time_lock` — no minting/other validator in the file |
| "No in-file datum type declarations … CU-041 schema precedent" (LIMITATIONS:9) | **true** | ABA-20 table (type declarations = gap); CU-041 `.abas:15,19` same module, `:35,40-41` same three members; CU-041 accepted (pilot-r1 + t17-r3, B-1 applied per commit d29be75ea) |
| "traceIfFalse inlined (CU-112 precedent); FUNCTION and trace/print have no locked-surface spelling" (LIMITATIONS:10) | **true** | CU-112 `.abas` comment (helper predicates inlined into REQUIREs); CU-112 verdicts r1 REVISE → r2 ACCEPT; ABA-20 Functions row = gap; fixture/LD-A3/LD-A4 contain no trace or FUNCTION form |
| "strict fence pinned to Helios 0.10.6 __helios__timerange__is_after (src/ir-defs.js:3103); same helper-driven strict mapping as ABA-21's vodka rule" (LIMITATIONS:11) | **true — line-exact** | my fetch of tag v0.10.6: line 3103 is the is_after definition; arms as quoted in §3.3; package-lock `:17` pins 0.10.6 |
| "Infinite lower bound: source's is_after returns false and routes to owner; this surface rejects (LD-A3); net relation stronger" (LIMITATIONS:12) | **true for NegInf; enumeration incomplete for PosInf** (advisory A-1) | ir-defs.js:3110-3111 (NegInf→false) vs :3114-3115 (PosInf→**true**→beneficiary arm); LD-A3 infinite-bound rejection verbatim; net relation "stronger / never accepts what source rejects" holds on all classes (§3.3) |
| "consts are off-chain datum parameters (validator.js changeParam), no sanctioned CONST spelling (FAM-2 open, ABA-16/ABA-20)" (LIMITATIONS:13) | **true** | validator.js:30-32 = the three changeParam calls (my read); FAM-2 text verified: "The exact AdaBasic … constant-literal spellings remain open decisions"; ABA-16/ABA-20 concur |
| "Parse verification not performed in this lane" (LIMITATIONS:14) | **consistent** | VERIFICATION.md carries the controller-run gate; the diagnostic recorded there reproduces byte-identically in my run (§2) — no sign of fabrication |
| License observation "package.json:16 \"license\": \"ISC\"" (LIMITATIONS:16) | **substance true, line cite off** (advisory A-4) | `package.json:11` `"license": "ISC"` (my grep; line 16 is `}`); the ISC-vs-unknown tension was escalated to the controller, not self-applied — correct behavior |
| "VestingDatumV1 member set uncertain; checking will flag it if wrong" (LIMITATIONS:16) | **honest** | matches t17-r3 §8's independent finding that `VestingDatumV1` is unresolvable at base and the three-field member set is a recorded convention |
| "Helios is_after read from tag v0.10.6, never executed" (LIMITATIONS:16) | **corroborated** | my independent fetch of the same tag returns exactly the semantics the lane recorded |
| "Lane id taken verbatim from the work order, superseding ABA-24(2)'s wave- shape" (LIMITATIONS:16) | **not verifiable in-repo; corroborated** (advisory A-2) | no work-order file pins `w1-cc-0208-adabasic` anywhere in `lode/…corpus-translation…/` or `corpus-idiomatic/` (my grep); but all 24 W1 adabasic headers carry the same shape (my census) and four sibling-language sections of this unit's LIMITATIONS independently report their asks pinned the cc-based ids |
| VERIFICATION.md adabasic block (command, exit 1, state `parse-rejected-route-prelock`, diagnostic) | **true — reproduced byte-identically** | §2; coverage.jsonl row agrees on hash/exit/diagnostic |
| SOURCE.md "Provenance verified by lane: yes" (SOURCE.md:21) | **consistent with observable facts** | every provenance value the lane could have verified checks out against the corpus bytes |

No overstated fidelity claim, no missing limitation (every drop/deviation in §3.1 has an entry),
no fake verification data. **Class 4 PASS.**

## 5. Class 5 — license/provenance

- Header block (`.abas:1-12`) carries every field the ask's class-5 spec names, all verified:
  row id `CC-0208` ✓ (catalogue:208), repo ✓, pin ✓ (provenance json), path `validator.hl` ✓,
  source-sha256 ✓ (= my hash), license `unknown` ✓ (= `units.jsonl` `"license": "unknown"`),
  base-commit `2c2700dcc…` ✓ (= campaign pin), date ✓ (see A-3), lane ✓ (see A-2), plus
  `purpose: spending` (A9) ✓.
- `reviewer: queued` (`:12`) is **correct** for this artifact: round 1 — `review-log.jsonl` has
  zero CU-208 entries (my `grep -c` = 0); coverage row says `review: "queued (W1 round 1)"`.
  ABA-24(1): lanes write `queued`, controller fills after ACCEPT — not self-filled ✓.
- A8 license hygiene: the repo has **no** LICENSE file (`.corpus-provenance.json`
  `license_files: []`); not GPL/AGPL. `units.jsonl` records the required user decision:
  "PROMOTED 2026-09-23: explicit user license decision (directive 'all' on the reported ruling
  list) — translation proceeds with full provenance headers; corpus bytes untouched". The lane's
  ISC observation (npm manifest only) was reported to the controller instead of overriding the
  row — the correct division of authority. ✓
- Wave-wide record conflicts disclosed by the lane (advisories A-2 lane token, A-3 date) are
  analyzed in §6; neither is missing or false header data — the header states the lane that was
  dispatched and the lane-side date convention uniform across all 34 campaign `.abas` headers.

**Class 5 PASS.**

## 6. Advisory notes for controller integration (non-blocking; no revise round required)

- **A-1 (documentation precision, this cell).** LIMITATIONS:12 (and artifact comment `:37-40`)
  say the source's `is_after` "returns false" on infinite-lower-bound input and enumerate only
  the `-inf` divergence. Verified truth (my fetch, ir-defs.js:3110-3115): NegInf → `false`
  (owner arm); **PosInf → `true` (beneficiary arm)**. The recorded posture and net relation
  ("stronger; never accepts a tx the source rejects") remain true on all classes — on PosInf the
  artifact likewise rejects where the source would accept — and a PosInf lower bound is
  ledger-unreachable for an executed tx, so no policy content is affected. Optional exact
  refinement of LIMITATIONS:12 (artifact bytes need **no** change and must not be re-gated for
  this): replace "source's is_after returns false and routes to the owner branch" with
  "source's is_after returns false on a -inf lower bound (owner branch) and true on a +inf lower
  bound (beneficiary branch, ledger-unreachable); Helios 0.10.6 src/ir-defs.js:3110-3115", and
  extend the divergence enumeration with "and would reject beneficiary-signed +inf-lower-bound
  txs the source would accept (unreachable class)". The unit's cardalog section already carries
  the exact decomposition, so the file as a whole is not misleading.
- **A-2 (wave-wide, controller-owned): lane-token conflict.** Header `' lane: w1-cc-0208-adabasic`
  (`.abas:11`) vs `coverage.jsonl` `"lane": "w1-cu-208-adabasic"` vs ABA-24(2) ("Lane ids are
  unit-based … matching coverage.jsonl; the pilot's CC-row-based … header ids are retired"). My
  census: **24/24** W1 adabasic headers carry the cc-based shape while all 24 coverage rows carry
  the cu-based shape; this unit's four sibling-language sections each disclose that their work
  order pinned the cc-based id. The conflict is therefore between two controller-owned records
  (dispatch template vs coverage ledger/style rule), was disclosed not concealed, and cannot be
  fixed cell-locally without the header asserting a lane name that was never dispatched.
  Recommended integration reconciliation (controller choice, wave level): either record the W1
  work-order shape as an explicit ABA-24(2) exception for W1 headers, or normalize the 120 header
  tokens to the coverage values in one batch edit + re-gate; do **not** spend per-cell revise
  rounds on it. If the controller rules ABA-24(2) binding per cell, the exact correction for this
  cell is: `.abas:11` → `' lane: w1-cu-208-adabasic` (one token; would change the artifact sha
  and require a re-gate of the recorded parse evidence — diagnostic unaffected, failure sits at
  `:14`).
- **A-3 (wave-wide, controller-owned): date convention.** Header `' date: 2026-09-22` vs
  SOURCE.md:12 "Translation date: 2026-09-23" vs coverage `"date": "2026-09-23"`. All 34
  campaign `.abas` headers (pilot + W1) say 2026-09-22 (my census); the W1 authoring window is
  2026-09-23 09:36-13:03 +0900 by commit timestamps (d22c4a3d6, 6697c680e), which is 2026-09-22
  evening in US-Pacific — the ask's own reviewer-identity date is likewise 2026-09-22 while the
  host clock reads 2026-09-23 KST. A timezone-convention artifact, uniform and explainable, not
  a fabrication; the controller may want one recorded date convention (or an explicit TZ) for
  header-vs-ledger dates.
- **A-4 (trivial cite nit, this cell).** LIMITATIONS:16 cites "package.json:16" for
  `"license": "ISC"`; the actual line is `package.json:11` (line 16 is the closing brace).
  Substance true; no action needed beyond optional touch-up if A-1's edit lands anyway.

## 7. Checks run (exact commands, this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `mkdir -p …/reviews/w1-r1/CU-208-helios-time-lock-adabasic` + `ls` (dossier empty at start)
2. `shasum -a 256` on artifact, `validator.hl`, locked fixture (+ python read of `campaign.lock.json` `locked_fixture_digests`) — all pins match
3. Full reads: artifact (55 ln), `validator.hl` (41 ln), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, fixture (15 ln), `sections/adabasic.md` (412 ln), REVIEW-RUBRIC.md, CU-041 `.abas` (45 ln), t17-r3 CU-041 REVIEW.md, CU-112 `.abas` excerpt, FC05 `claim.abas:1-15`, LD-A3/LD-A4/FAM-1/FAM-2 ledger entries (python extract)
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic byte-identical to VERIFICATION.md:14 (the ask-named gate; run via the prebuilt binary path the ask specifies)
5. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas` → exit 1, `ABAS-E2101` at `:2:1` (fixture itself rejects — A6 evidence)
6. Binary currency: `git diff --stat 2c2700dcc..HEAD -- src/adabasic` (empty), `git log -1 -- src/adabasic` (a9e0cadcf 2026-09-13), binary symlink mtime Sep 13 23:07; no build run
7. `curl -sL …/Helios/v0.10.6/src/ir-defs.js -o /tmp/helios-0.10.6-ir-defs.js` (exit 0, 3750 ln); `grep -n __helios__timerange__is_after` → 3103; `sed -n '3095,3135p'` → arm semantics (§3.3); never executed
8. Corpus checkout reads/greps: `package.json` (license :11), `package-lock.json` (helios 0.10.6 :17), `validator.js` (changeParam :30-32), `.corpus-provenance.json` (commit, `license_files: []`); `find` for vendored Helios (none)
9. `grep CC-0208` in corpus `catalogue/tables/contract_catalogue.{csv,jsonl}` → row fields match SOURCE.md
10. python reads of `units.jsonl` (CU-208: license unknown + PROMOTED user decision + source_sha256 match), `coverage.jsonl` (CU-208 adabasic row: hash/exit/diagnostic/lane/state/review), `grep -c CU-208 review-log.jsonl` → 0
11. Header census (python over all 34 `.abas`): dates 34/34 = 2026-09-22; W1 lane prefixes 24/24 cc-based; header-vs-coverage lane mismatch list printed (24/24, incl. this cell)
12. `grep` for `w1-cc-0208` across `lode/…corpus-translation-2026-09-17/` and `corpus-idiomatic/` → no work-order file in repo pins it
13. `src/adabasic` reads: `syntax_ast.ml:25-29`, `syntax_expression_parser.ml:42-46,53-57`, `basic_check.ml:430-455` (Greater attested; PosixTime ordering rule)
14. Byte-hygiene python check on artifact (§2); `git log -1 --format` on 6697c680e/d22c4a3d6/e7d9a30f7; `date`; `git rev-parse HEAD`
15. CU-112 verdict lines (`grep -m1 -i verdict` pilot-r1 + pilot-r2): REVISE → ACCEPT
16. Sibling fence grep (`.cabol/.clog/.karda/.pascard`) — context only, not scored

## 8. What I did NOT check / could not verify

- **No build** (`dune`/`make` — law); the only executable run is the prebuilt
  `_build/install/default/bin/adabasic` named by the ask, plus shasum/curl/git-read/grep/python.
- **No corpus code executed**; `validator.js`/`validator.hl` and the fetched Helios compiler
  source were read and hashed only. The npm-tarball↔GitHub-tag equivalence for 0.10.6 was not
  diffed (the tag content matches the lane's line-exact citation, which is strong corroboration).
- **Route stops at `:14`**, so no executed checker verdict exists at this base for the IF/REQUIRE
  region; class-2 sanction there rests on grammar/checker sources, LD-A4's example, and the
  accepted CU-041/CU-005/CU-112 precedents — the same evidence class t17-r3 §8 used, and why
  the disposition is accepted-pending-route rather than accepted.
- **`VestingDatumV1` is unresolvable at base** (t17-r3 §8): the three-member set
  (`LockUntil/Owner/Beneficiary`) and `LockUntil`'s PosixTime typing are a recorded convention
  following the accepted CU-041 precedent, not verified against a real schema product; if the
  product schema differs, checking will flag it once the route accepts locked-surface artifacts
  (the lane disclosed exactly this).
- **The work order itself** (lane-id pin claim) is not in the repo — corroborated only by the
  24/24 wave census and the four sibling disclosures (A-2).
- **Sibling language cells** of CU-208 were not scored (out of mandate); other W1 cells not
  reviewed here; `STATUS.md`/ledgers read-only snapshots whose hashes will drift at integration
  (pinned in SHA256SUMS as READ).
- **Not run:** any test suite, any other lane's parser, the drift gate
  `scripts/test/family/check_locked_fc01_sources.py` (the style guide records its 2026-09-22
  pass; I verified the fixture hash directly instead).

## 9. Result summary

- verdict: **ACCEPT** — zero blocking findings in classes 1-6; four advisory notes (A-1…A-4), none requiring an artifact change
- a6_confirmed: **true** — every form sanctioned (§3.4); route rejection reproduced byte-identically and logged; fixture itself rejects in the same class (§2)
- recommended disposition: **accepted-pending-route** (rubric §5; coverage state to be set by the controller — A11/A12)
- controller actions at integration: reconcile A-2 (wave-level lane-token record conflict) and A-3 (date convention); optionally apply A-1/A-4 documentation touch-ups; the license ledger may want the ISC observation (LIMITATIONS:16) folded into the row's ruling record
