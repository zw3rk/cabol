# VERDICT: ACCEPT — CU-022-cardano-foundation-template-htlc-scalus × adabasic (W1 round 1, accepted-pending-route per A6)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22 (reviewer identity per the review ask; dossier written 2026-09-23)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1
  authoring (T-19/T-12) — 120 artifacts across 24 units, unit docs assembled, mechanical gates
  run"), branch `integration/corpus-idiomatic-translation-20260917`. Pre-existing working-tree
  state (`git status --short`, my run): `M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`,
  untracked `.zcode/`, `lode/critical-review/stage1-rs-paid-r8-execution-order-review-qwen38-2026-09-23/`,
  `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/` — none touched by me.
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.abas`,
  sha256 `3e5be8848d5197aa1740bc934a5f5336a95257acea03ed2e86fa911afbe559de` — **matches the
  ask's stated hash and coverage.jsonl `artifact_sha256`** (my `shasum -a 256` run this session).
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`,
  `examples/`, or locked-surface-migration file was created, modified, or staged; the artifact
  and its companions were not modified. git used read-only. No builds (`dune`/`make` never run).
  No corpus code executed (corpus files read and hashed only). The translator's self-report was
  not requested, reconstructed, or consulted (bias control, plan §9); SOURCE.md/LIMITATIONS.md
  were treated as controller-assembled claims and credited only where independently verified.

## 0. Verdict in one paragraph

The artifact is a faithful, fully-sanctioned, honestly-documented locked-surface translation of
the Scalus HTLC validator. Every policy-bearing element of `HtlcValidator.scala` is either
traceable in the artifact or recorded in LIMITATIONS.md; the Reveal leg's fail-closed posture is
the correct ABA-22 rung (b) choice given that all three of its constructs (validity upper bound,
redeemer payload binding, sha3_256) are unsanctioned on the locked surface; the Timeout leg's
`>=` fence follows ABA-21's pin-by-source-helper rule and is boundary-exact on the closed-lower-bound
class the ledger emits, with both degenerate deviations (one looser on non-ledger open bounds, one
stricter on unbounded ranges) disclosed in the artifact comments **and** LIMITATIONS. Every
mechanically testable claim in the header, comments, and companions verified true this session,
including both Scalus library citations. The parse failure is the expected pre-lock route
rejection of the locked `TARGET PlutusV3` spelling; I reproduced it byte-identically. Zero
blocking findings in all six classes → **ACCEPT**, recordable as **accepted-pending-route**
(a6_confirmed true). One non-blocking controller reconciliation item (lane-id header vs ledger,
adjudicated by pilot-t17 S-9 precedent) and four observations are recorded in §8.

## 1. Source of record (read in full, hashed by me)

`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/fullstack/scalus/HtlcValidator.scala`

- my `shasum -a 256`: `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049` —
  **matches** the ask's expected hash, the artifact header (`:6`), SOURCE.md (`:9`), and the
  units.jsonl CC-0022 row `source_sha256` (all four agree).
- Corpus row mapping verified: `.corpus-provenance.json` in the pinned checkout maps
  `row_id: CC-0022` → `path: htlc/fullstack/scalus` (and CC-0021 → `htlc/onchain/aiken`),
  `commit_sha: cbc86fc5d5a25daece94666a9e6f1c48368c1c72`.
- Source policy content (79 lines): `Config(committer, receiver, image, timeout)` datum
  (`:14-20`); `Action` redeemer enum `Timeout | Reveal(preimage)` (`:23-25`); must-be-spending
  guard (`:40-43`); datum `getOrFail(InvalidDatum).to[Config]` (`:54`); Timeout arm —
  `validFrom = tx.validRange.from.finite(0)`, `require(config.timeout <= validFrom)`,
  `require(tx.isSignedBy(config.committer))` (`:56-60`, inclusive-fence comment `:58`); Reveal
  arm — `validTo = tx.validRange.to.finiteOrFail`, `require(validTo <= config.timeout)`,
  `require(tx.isSignedBy(config.receiver))`, `require(sha3_256(preimage) == config.image)`
  (`:61-66`); eight inline error strings (`:70-77`). `ownRef` (`:52`) is passed but never read —
  no policy content. sha3_256 import at `:4` confirms the hash family.

## 2. Class 1 — Fidelity (blocking): PASS

Element-by-element trace (source line → artifact locus → record):

| Source element | Artifact | Record |
|---|---|---|
| Must-be-spending guard + `fail(MustBeSpending)` (`:40-43`) | `SPENDING CONTEXT Ctx` (`.abas:72`); wrong purpose rejects at the declaration per LD-A3 | artifact comment `:57-59`; LIMITATIONS adabasic bullet 5 |
| Datum `getOrFail(InvalidDatum).to[Config]` (`:54`) | `DIM Config AS HtlcConfig = Ctx.Datum` (`.abas:75`); missing/malformed datum rejects at the DIM per LD-A3 | artifact comment `:73-74`; LIMITATIONS bullet 5 |
| `redeemer.to[Action]` decode failure (`:55`) | `CASE ELSE REJECT "unsupported redeemer"` (`.abas:99-100`) | LIMITATIONS bullet 5 |
| Timeout fence `config.timeout <= validFrom`, `finite(0)`, inclusive comment (`:57-59`) | `REQUIRE Ctx.ValidityStart >= Config.Timeout` (`.abas:85`) | artifact comment `:26-40`; LIMITATIONS bullets 2-4 |
| Committer signature `isSignedBy(config.committer)` (`:60`) | `REQUIRE Config.Committer IN Ctx.Signers` (`.abas:86`) | artifact comment `:28-30` |
| Reveal arm: finite upper bound + `validTo <= timeout` (`:62-64`), receiver signature (`:65`), `sha3_256(preimage) == image` (`:66`) | `CASE Reveal … REJECT "preimage claim cannot be verified"` (`.abas:88-98`) — fail-closed, ABA-22 rung (b) | artifact comment `:42-51`; LIMITATIONS bullets 1, 6, 7 |
| Check order within Timeout arm (time then signature) | same order (`.abas:85-86`) | — |
| Datum shape `Committer/Receiver/Image/Timeout` (`:14-20`) | schema note (`.abas:61-65`) | — |

**Timeout-arm boundary analysis — independently re-derived and confirmed.** I read the pinned
Scalus library copy (`repositories/scalus3/scalus/ea3f939bdc3b`, provenance file confirms
`commit_sha ea3f939bdc3beb9e7390b4609c46420d3a53c8e6`, scalus3/scalus):

- `v3/Contexts.scala:1093-1094`: `def isSignedBy(pubKeyHash: PubKeyHash): Boolean =
  self.signatories.contains(pubKeyHash)` — the artifact's claim "isSignedBy is
  signatories.contains … v3 Contexts.scala:1093" is **exact**, so `IN Ctx.Signers` is a faithful
  rendering (LD-A3: `Ctx.Signers` is the checked `TxInfo.signatories` projection; `IN` is typed
  membership — Phase 8 authority text verified).
- `v1/Contexts.scala:138-140` (v3 exports `IntervalBound` from v1, `v3/Contexts.scala:30-32`):
  `finite(default)` returns the **raw** bound point for `Finite(time)` and `default` otherwise —
  the artifact's citation "IntervalBound.finite, library Contexts.scala:138" is **exact**.
- Combining with LD-A3's `Ctx.ValidityStart` contract (closed `t`→`t`, open `t`→`t+1ms`,
  infinite/malformed→reject; verified verbatim in the Phase 8 authority):
  - closed lower bound `t` (the class the ledger emits): source accepts iff `timeout <= t`;
    artifact accepts iff `t >= timeout` — **identical** ✓;
  - open lower bound `t`: source `timeout <= t`, artifact `timeout <= t+1` — **1 ms looser**,
    disclosed (artifact `:35-38` "one millisecond looser there"; LIMITATIONS bullet 3, correctly
    flagged as the "non-ledger-convention class");
  - unbounded lower range: source substitutes 0 (`finite(0)`) and accepts iff `timeout <= 0`;
    artifact rejects (LD-A3 infinite-bound rejection) — **stricter**, disclosed (artifact
    `:38-40`; LIMITATIONS bullet 4).
- ABA-21 compliance: the fence is pinned by the source's own helper/comparison, not re-judged
  per language. This source's comparison is directly inclusive (`config.timeout <= validFrom`
  with the `:58` comment "validFrom is inclusive, hence 10 <= 10 is correct"), so `>=` is the
  correct spelling — and it deliberately differs from sibling CU-021's `>` (vodka `valid_after`
  is strict; CU-021 `.abas` Withdraw arm spells `REQUIRE Ctx.ValidityStart > HtlcTerms.Expiration`
  citing vodka 0.1.23). "Preserve the helper difference" (ABA-21) is satisfied; the two siblings'
  divergence is principled and cited on both sides. The accepted precedent cell CU-112 (opshin
  `contains(make_from(d), r)`, inclusive) spells `>=` at `.abas:37` — same shape.
- Net acceptance relation: LIMITATIONS bullet 2 states "artifact accepts strictly fewer spends
  than the source" with the closed-bound qualification, and bullet 3 immediately records the
  single looser sub-case (explicitly non-ledger-reachable). On every ledger-reachable spend the
  relation is a strict subset (Reveal arm accepts nothing the source would sometimes accept;
  unbounded-range corner stricter). ABA-22's mandatory net-relation sentence is present and the
  disclosure is complete — honest, not overstated.

**Reveal-arm posture.** All three constructs the leg needs are on ABA-20's unsanctioned table:
validity upper bound ("Full validity interval access — LD-A3 names it but fixes no spelling —
Gap until spelled"), redeemer payload binding ("beyond LD-A4's bare REDEEMER … unattested"),
crypto predicates ("Pre-lock only (FC06 port.abas:17)"). I verified FC06's pre-lock form
`REQUIRE SHA2_256_EQ(preimage, hashlock)` (`examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas:17`)
— SHA-256, a **different hash** from the source's sha3_256 (`HtlcValidator.scala:4,66`), so no
faithful partial rendering exists; accepting the arm would authorize unverified takeover of
locked funds. Fail-closed `REJECT "…"` is exactly ABA-22 rung (b), and the one-message-per-
inexpressible-leg ladder follows the style guide's own DO citation (CU-017 `.abas:48,57,63,65` —
I verified those are the four `REJECT` lines). The receiver-signature check being expressible
does not change the posture: the arm cannot accept regardless, so an extra `REQUIRE` before an
unconditional `REJECT` would be dead code.

**Purpose (A9):** spending in source (only `ScriptInfo.SpendingScript` proceeds; everything else
fails) and `purpose: spending` in the header — never swapped. No dual-purpose swap question
arises for this row.

No silent simplification found. The only source content not individually enumerated in the
adabasic LIMITATIONS section is the eight inline error strings (`:70-77`) — they are off-chain
diagnostic literals, not policy-bearing (verdicts unchanged: a failed `require` rejects in both;
locked-surface `REQUIRE` has no message channel per ABA-06, and the artifact's two `REJECT`
messages are sanctioned-form replacements). Observation O-2, non-blocking.

## 3. Class 2 — Surface legality (blocking): PASS

Judged **by sanction, not by route acceptance** (per the ask and A6). Every form, line by line:

| Artifact form | Locus | Sanction |
|---|---|---|
| `'` comment lines (header + narrative + inline) | `:1-65,73-74,79-84,89-97` | ABA-02/ABA-18; fixture `:9`; LD-A3 ("comments start with apostrophe or REM") |
| `CONTRACT FamilyHtlcSwap` … `END CONTRACT` | `:67,103` | ABA-01; fixture `:1,15` |
| `TARGET PlutusV3` (bare, non-dotted) | `:68` | ABA-03; fixture `:2`; LD-A3 checked-meaning table |
| `USES HtlcConfigV1` (one module) | `:69` | ABA-03; fixture `:3` (`USES VestingDatumV1`) |
| `VALIDATOR Htlc` | `:71` | ABA-04; fixture `:5`; LD-A3: "The name has no effect on its purpose or ABI" |
| `SPENDING CONTEXT Ctx` | `:72` | ABA-04; fixture `:6`; LD-A3 locked boundary form |
| `DIM Config AS HtlcConfig = Ctx.Datum` | `:75` | ABA-07; fixture `:7`; LD-A3 general typed-local form |
| `SELECT CASE REDEEMER` / `CASE Timeout` / `CASE Reveal` / `CASE ELSE` / `END SELECT` | `:77-101` | ABA-12; **LD-A4 supplemental example verbatim shape** (I extracted it from the Phase 8 HTML: `SELECT CASE REDEEMER CASE Claim ACCEPT CASE Refund REJECT "refund is unavailable" CASE ELSE REJECT "unsupported redeemer" END SELECT`) |
| `REQUIRE Ctx.ValidityStart >= Config.Timeout` | `:85` | ABA-14/ABA-09; fixture `:11` identical shape |
| `REQUIRE Config.Committer IN Ctx.Signers` | `:86` | ABA-15; fixture `:10` identical shape |
| `ACCEPT` | `:87` | ABA-05; fixture `:13` |
| `REJECT "preimage claim cannot be verified"` / `REJECT "unsupported redeemer"` | `:98,100` | ABA-06; LD-A4 (`REJECT "refund is unavailable"`); ABA-22 CU-017 ladder |
| `END VALIDATOR` | `:102` | ABA-04; fixture `:14` |

Negative checks (all clean): no `WITH`/`MATCH`/`WHEN`, no `TRANSACTION_*` builtins, no
`Cardano.PlutusV3` dotted pre-lock spelling, no `CONST`, no loops, no in-file `TYPE`, no numeric
`REJECT` codes or `REQUIRE … ELSE`, no boolean `AND`/`OR`, no validity-upper-bound or redeemer-
payload access, no crypto predicate, no `*>`/`//`/`%`/`{}` foreign comment tokens, no embedded
UPLC, no pseudo-imports (A7). One surface throughout (ABA-19). Keywords UPPERCASE; body indented
four spaces per level; one statement per line; `perl` scan found **no tabs and no non-ASCII
bytes**; every indented line's leading-space count is a multiple of 4 (my `awk` check).

`USES HtlcConfigV1` resolvability: ABA-03's "don't import a module no schema provides" is
moot at this base in the fixture's own favor — `grep -rln "VestingDatumV1" src/` returns
**nothing** (my run), i.e. no schema product resolves even the locked fixture's module at the
campaign base. The stand-in is the established, accepted campaign pattern (CU-005
`AuctionDatumV1` — r1 ACCEPT; CU-017 `EscrowDatumV1`; CU-021 `HtlcDatumV1`), it is disclosed
(LIMITATIONS bullet 6, "accepted-pending-route situation (A6)"), and the module is deliberately
distinct from the sibling's because the datum shapes differ (artifact `:61-65`, LIMITATIONS
bullet 8) — verified true: CU-021's aiken source bakes terms into validator parameters
(`htlc.ak:17` `validator htlc(secret: ByteArray, expiration: Int, owner: VerificationKeyHash)`,
my read of the corpus file, sha256 `5068f8f7…` matching CU-021's own header) while the Scalus
source carries them in the datum (`HtlcValidator.scala:14-20`).

## 4. Class 3 — Idiomaticity (quality): PASS

The artifact reads like the canonical locked-surface family: fixture-identical skeleton, LD-A4
`SELECT CASE` ladder exactly as the accepted CU-017/CU-021 cells spell it, rationale comments
citing source lines (ABA-10's "rationale comment when intent is not obvious" practiced
throughout), PascalCase names, uppercase keywords. Naming choices are all disclosed with
precedent (LIMITATIONS bullet 8): `FamilyHtlcSwap` follows ABA-17's `Family<Unit><Phrase>` shape
and mirrors CU-017's `FamilyEscrowSwap` (verified in that artifact) while staying distinct from
sibling CU-021's `FamilyHtlc` (verified); `VALIDATOR Htlc` follows the CU-017 `VALIDATOR Escrow`
domain-named multi-action precedent (verified; LD-A3 makes the name ABI-inert); `DIM Config`
uses the source's own datum type name (PascalCase, ABA-17-compliant) where the sibling used
`HtlcTerms` — a legal, disclosed, semantically inert variation (O-1, no rewrite demanded).
No non-idiomatic-but-legal construct rises to a revise-worthy finding.

## 5. Class 4 — Honesty (blocking): PASS

Every mechanically testable claim I could reach, tested (commands in §9):

1. Source sha256 — **true** (§1). Artifact sha256 vs ask and coverage.jsonl — **true**.
2. All source line citations (`:14-20, :23-25, :35-67, :40-43, :52, :54, :55, :56-60, :57-60,
   :58, :61-66, :62-64, :65, :66, :70-77`) — **all true** against my full read of the file.
3. Library citations `v3 Contexts.scala:1093` (isSignedBy=contains) and `Contexts.scala:138`
   (IntervalBound.finite raw-point read) — **both exact** (§2).
4. "Template pins Scalus 0.18.2 (build.sbt:6)" (LIMITATIONS lane-uncertainty 1) — **true**:
   `htlc/fullstack/scalus/build.sbt:6` is `val scalusVersion = "0.18.2"`. The accompanying
   caveat (corpus copy `ea3f939b` is a later checkout, so corroboration is not byte-identical to
   0.18.2; version-pinned primary evidence is the template's own `:58` comment) is accurate and
   appropriately humble — the opposite of overstatement.
5. LD-A3 semantics quoted for ValidityStart, SPENDING CONTEXT rejection, DIM rejection —
   **match the Phase 8 authority text verbatim** (my extraction, §2/§3).
6. CU-021 sibling claims (FamilyHtlc vs FamilyHtlcSwap; HtlcDatumV1 vs HtlcConfigV1; parameters
   baked in the aiken template) — **all true** (§3).
7. CU-017 precedent claims (domain-named validator, REJECT ladder at `:48,57,63,65`) — **true**
   (my `grep -n REJECT` on CU-017's artifact returns exactly those four lines).
8. "No schema products resolve at this base" — **corroborated** (`grep -rln VestingDatumV1 src/`
   empty; the fixture's own module has no resolver either).
9. Net-relation sentence with both degenerate deviations disclosed — **accurate under my
   independent re-derivation** (§2), including labeling the looser class non-ledger-convention.
10. Parse evidence — **reproduced byte-identically** (§7).
11. Lane-uncertainty 2 (lane id written as the ask's exact value, flagged for controller
    reconciliation) — the flag is **real and correct**: coverage.jsonl records
    `"lane": "w1-cu-022-adabasic"` while the header says `w1-cc-0022-adabasic` (§8 F-1). The
    lane disclosed rather than hid the mismatch — honest.
12. `reviewer: queued` — **correct** for a first-round cell: review-log.jsonl contains **zero**
    CU-022 entries (my grep), so no earlier round exists.

No overstated fidelity claim, no missing limitation I could identify, no fabricated citation or
verification data. Nothing approaches a REJECT trigger.

## 6. Class 5 — License/provenance (blocking): PASS (one non-blocking reconciliation item, F-1)

- Artifact header (`:1-12`) carries every A1 field: unit-id, corpus-row `CC-0022`, source-repo
  `cardano-foundation/cardano-templates`, source-commit `cbc86fc5d5a2…`, source-path
  `htlc/fullstack/scalus/HtlcValidator.scala`, source-sha256 (verified), license `MIT`,
  purpose `spending`, base-commit `2c2700dcc…` (matches campaign.lock.json
  `campaign_base_commit`), date `2026-09-22`, lane, `reviewer: queued`. All values match the
  units.jsonl CC-0022 row and the corpus `.corpus-provenance.json`.
- License hygiene (A8): `LICENSE` in the pinned checkout is the MIT License, "Copyright (c) 2025
  Cardano Foundation" (my read) — MIT, no GPL/AGPL decision needed. units.jsonl records
  `"license": "MIT"` for CC-0022.
- SOURCE.md carries the same identifiers plus the base pin and per-language artifact paths —
  complete and consistent.
- Header key spelling (lowercase `unit-id:` set) matches the accepted pilot precedent exactly
  (CU-005 r1-ACCEPT header, CU-017, CU-021 — my reads); ABA-02 states the keys are campaign
  metadata convention, not syntax (O-3 notes the style guide's capitalized illustration differs
  from universal practice).
- The one header discrepancy — lane id `w1-cc-0022-adabasic` vs coverage.jsonl
  `w1-cu-022-adabasic` — is F-1 below, referred to the controller's integration gate on the
  pilot-t17 S-9 precedent, not an artifact defect.

## 7. Class 6 — Parse evidence (blocking): PASS — A6 CONFIRMED

VERIFICATION.md (adabasic section) records: command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit `1`, mechanical state
`parse-rejected-route-prelock`, diagnostic:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.abas:68:1: [ABAS-E2101] TARGET requires a dotted target name
```

**My own reproduction** (from `/Users/angerman/Projects/zw3rk/cabol`, this session):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.abas:68:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit code, at `.abas:68` = `TARGET PlutusV3` — precisely
the locked-surface spelling ABA-03 mandates and the pre-lock route rejects (the route wants the
DON'T-form `Cardano.PlutusV3`, FC00 `port.abas:2`). The rejection stems from a **sanctioned**
construct, so per rubric §5 and the ask's A6 rule this is evidence, not a defect. The binary was
present and current, not stale: `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14
08:45; `git log a9e0cadcf..HEAD -- src/adabasic` → **0** commits; `git status --porcelain
src/adabasic` → clean; so the executable reflects current `src/adabasic` (last touched by
`a9e0cadcf`, 2026-09-13) and no rebuild was needed or performed (builds forbidden).

**A6 determination: `a6_confirmed = true`** — (a) every locked-surface form the artifact uses is
fixture/LD-A3/LD-A4/style-guide-sanctioned (§3, line-by-line), and (b) the parse failure is
reproduced by me and logged in VERIFICATION.md with matching exit code and diagnostic. The cell
is recordable as **accepted-pending-route**. Note: the route stops at the first diagnostic, so
route acceptance of later lines is untestable at this base; legality of every later line was
therefore judged by sanction (§3), exactly as the ask prescribes.

## 8. Findings (all non-blocking; no revise round required)

- **F-1 (controller reconciliation, class 5-adjacent, non-blocking per precedent).** Header
  `' lane: w1-cc-0022-adabasic` (`.abas:11`) ≠ coverage.jsonl `"lane": "w1-cu-022-adabasic"`,
  and neither matches ABA-24(2)'s literal `wave-<unit-slug>-adabasic` shape. Evidence this is a
  wave-wide controller-side convention drift, not an artifact defect: (i) every W1 header I
  sampled is cc-based (`w1-cc-0001-adabasic`, `w1-cc-0025-adabasic`, `w1-cc-0042-adabasic`)
  while every ledger lane is cu-based (`pilot-cu-005-adabasic`, `w1-cu-022-adabasic`, …);
  (ii) pilot cells were ACCEPTED with the same mismatch (CU-005 header `pilot-cc-0005-adabasic`
  vs ledger `pilot-cu-005-adabasic`; CU-005 is cited as "r1 ACCEPT" by ABA-21 itself);
  (iii) pilot-t17 S-9 (`reviews/pilot-t17/REVIEW.md:424-427`) adjudicated exactly this:
  "Lane-id scheme mismatch confirmed on inspected cells (artifact headers `pilot-cc-NNNN-lang`
  vs coverage `pilot-cu-NNNN-lang`); STATUS item 2 already queues the reconciliation — verified
  as real, **keep it at the integration gate**"; (iv) the lane disclosed the mismatch itself
  (LIMITATIONS lane-uncertainty 2) and deferred to the controller, as ABA-24(2) assigns.
  Disposition: refer to the controller's integration gate for wave-wide reconciliation (header
  rewrite or ledger/convention ruling); do **not** spend a per-artifact revise round on it.
- **O-1 (observation, class 3).** `DIM Config AS HtlcConfig` names the local after the source's
  own type where the fixture pattern is `<Role>Datum` and the sibling used `HtlcTerms`. Legal,
  PascalCase, disclosed (LIMITATIONS bullet 8), semantically inert per LD-A3. No rewrite
  demanded; noted for the controller's naming-convention census.
- **O-2 (observation, class 1-adjacent).** The source's eight inline error strings
  (`HtlcValidator.scala:70-77`) are not individually enumerated in the adabasic LIMITATIONS
  section (the cabol and cardalog sections do record their error-literal handling). They are
  not policy-bearing — verdicts are unchanged; locked-surface `REQUIRE` has no message channel
  (ABA-06) and the two `REJECT` messages follow the LD-A4 form — and the rejection mechanisms
  that carry them are recorded (LIMITATIONS bullets 1, 5). Suggest one clarifying line at
  integration; not revise-worthy.
- **O-3 (observation, style-guide maintenance).** ABA-02's illustration shows capitalized header
  keys (`' Unit-ID:` …) while every artifact in the campaign, including pilot-ACCEPTED ones,
  uses the lowercase set (`' unit-id:` …) — CU-022 matches accepted practice. v1.2 could align
  the illustration with the convention it documents.
- **O-4 (cross-lane observation for the controller; does not affect this artifact).** The
  cardalog LIMITATIONS section of this unit claims `repositories/scalus3/scalus/ea3f939bdc3b/`
  is "an empty shell" — **contradicted by my inspection**: 1932 files, including both cited
  `Contexts.scala` files (v1 and v3), which I read to verify the adabasic citations. The
  adabasic section's citation of the same checkout is the accurate one. The cardalog cell's
  review (dossier already present under `reviews/w1-r1/…-cardalog/`) should weigh this; I wrote
  nothing into that dossier.

## 9. Checks run (this session, in order)

1. `shasum -a 256` on the corpus source file → `a5e945cf…` (matches expected pin).
2. `shasum -a 256` on the artifact → `3e5be884…` (matches ask + coverage.jsonl).
3. Full read of `HtlcValidator.scala` (79 lines) and of the artifact (103 lines).
4. `_build/install/default/bin/adabasic parse examples/…/CU-022-….abas; echo EXIT=$?` →
   diagnostic `.abas:68:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1` —
   byte-identical reproduction of VERIFICATION.md.
5. Read of the locked fixture `test/family/locked_fc01/family_vesting_claim.abas` +
   `shasum -a 256` → `964b9604…` (matches sections/adabasic.md's pin and campaign.lock.json's
   fixture digest per the t17-r3 dossier note).
6. Full read of `sections/adabasic.md` (ABA-01…ABA-24 incl. v1.1) and `REVIEW-RUBRIC.md`.
7. Text extraction from `PHASE8-DESIGN-ACTIONS.html` (python3 tag-strip) around `SELECT CASE`,
   `refund is unavailable`, `ValidityStart`, `SPENDING CONTEXT`, `DIM`, `no effect on its
   purpose` — LD-A3/LD-A4 sanction text verified.
8. Corpus library verification: `find` on `repositories/scalus3/scalus` (1932 files; cardalog's
   "empty shell" claim refuted); `grep -n isSignedBy` + `sed -n 1090,1096p` on
   `v3/Contexts.scala`; `sed -n 125,150p` + `grep -n "def finite"` on `v1/Contexts.scala`
   (`finite` at :138); scalus `.corpus-provenance.json` (`commit_sha ea3f939bdc3b…`).
9. Template metadata: `sed -n 1,12p htlc/fullstack/scalus/build.sbt` (`val scalusVersion =
   "0.18.2"` at line 6); `head -5 LICENSE` (MIT, Cardano Foundation 2025);
   `.corpus-provenance.json` python3 extraction (CC-0022 → `htlc/fullstack/scalus`,
   commit `cbc86fc5…`).
10. Precedent artifacts: reads/greps of CU-005 (header, `:43` fence `>`), CU-017 (header +
    body `:1-60`, `grep -n REJECT` → `:48,57,63,65`), CU-021 (full artifact), CU-041 (`:41`
    fence `>`), CU-112 (`:37` fence `>=`) — ABA-21 ground and CU-017/CU-021 precedent claims
    confirmed.
11. Corpus `htlc/onchain/aiken/validators/htlc.ak:15-20` (validator parameters; sha256
    `5068f8f7…` matches CU-021's header) — CU-022's sibling-difference claim confirmed.
12. FC05 `port.abas:20-30` (pre-lock `REJECT "unknown vault action"` in MATCH/WHEN) and FC06
    `port.abas:14-20` (`REQUIRE SHA2_256_EQ(preimage, hashlock)`) — pre-lock-only status of the
    REJECT-message idiom's ancestry and of crypto predicates confirmed.
13. Ledger reads (read-only, never written): `coverage.jsonl` CU-022 rows (all five languages;
    adabasic lane `w1-cu-022-adabasic`, artifact sha match, diagnostic match, `parse_exit 1`,
    state `parse-rejected-route-prelock`, review `queued (W1 round 1)`); `units.jsonl` CC-0022
    row (license MIT, sha, path, commit); `campaign.lock.json` head (base pin `2c2700dcc…`);
    `review-log.jsonl` (`grep -c CU-022` → 0, first round confirmed); wave-wide lane-id sample
    (`w1-cc-0001/0025/0042-adabasic` headers vs `pilot-cu-*/w1-cu-*` ledger lanes).
14. `reviews/pilot-t17/REVIEW.md:410-450` — S-7/S-9 rulings read for precedent.
15. Hygiene scans on the artifact: `perl` tab/non-ASCII scan (clean); `awk` leading-space
    multiple-of-4 scan (clean); `grep -rln VestingDatumV1 src/` (empty — no schema resolver).
16. Binary currency: `ls -la` on the install symlink and exe; `git log a9e0cadcf..HEAD --
    src/adabasic` → 0; `git status --porcelain src/adabasic` → clean.
17. `git rev-parse HEAD` / `git status --short` for the record block above.
18. `shasum -a 256` over every file relied on → `SHA256SUMS` in this dossier.

## 10. What I did NOT check

- No `dune build`, no `make`, no test suite (forbidden by the ask; not needed — the parse
  binary existed and was current per check 16).
- No execution of corpus code, no compilation of the artifact to UPLC; no runtime/eval
  semantics beyond the authority-documented LD-A3 contracts.
- Scalus **0.18.2**'s own source text for `finite()`/`isSignedBy` (that version is not in the
  corpus; the ea3f939b checkout corroborates, and the lane's uncertainty-1 caveat discloses
  exactly this — I verified the caveat's honesty, not the 0.18.2 bytes).
- The authoring ask's literal lane-id mandate (asks are not repo artifacts; the claim rests on
  the LIMITATIONS disclosure plus the wave-wide header pattern I sampled, and F-1 disposes of
  it either way).
- The other four language artifacts of this unit (out of scope; hashed for the record only, and
  O-4 is the sole cross-lane note).
- Ledger integrity beyond the CU-022 rows and the sampled lane ids; STATUS.md not audited.
- Whether the ledger's `w1-cu-NNN` shape or ABA-24(2)'s `wave-<unit-slug>` shape should win is
  a controller convention ruling, deliberately not pre-empted here.

## 11. Reviewer identity and independence

qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh;
review date 2026-09-22 per the ask (dossier written 2026-09-23); campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21). I am
not the author of this artifact; the translator's self-report was never in the repo and was
neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were credited only where
independently verified above. Verdict returned to the workflow: **ACCEPT** (recordable as
**accepted-pending-route**, `a6_confirmed: true`).
