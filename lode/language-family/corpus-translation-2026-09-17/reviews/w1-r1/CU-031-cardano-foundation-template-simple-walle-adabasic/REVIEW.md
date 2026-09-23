# VERDICT: REVISE — CU-031-cardano-foundation-template-simple-walle × adabasic (W1 review round 1)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-22
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` ("corpus-idiomatic: W1
  authoring (T-19/T-12) …"), branch `integration/corpus-idiomatic-translation-20260917`;
  working tree carries only pre-existing modifications/untracked dirs (`git status --short`, my
  run) — none touched by me beyond creating this dossier directory.
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas`
  sha256 `8b8ad056afa17b5d38e092c6b48c9592e54a3654312278e904d998f8bd2ef275` (verified, §2.1)
- **a6_confirmed: true** — every locked-surface form in the artifact is
  fixture/Phase-8/style-guide sanctioned (§3.2) AND the route rejection is reproduced by me and
  logged in `VERIFICATION.md` (§2.4). The rejection diagnostic is the same `[ABAS-E2101] TARGET
  requires a dotted target name` the locked fixture itself produces at its line 2 (§2.5), i.e.
  the failure stems from the sanctioned locked spelling, not from any unsanctioned construct.
- **Verdict basis:** one blocking, repairable record defect (F-1, class 4 — net-acceptance
  relation misstated as "equal", contradicted by the file's own recorded datum-presence
  tightening and by the source's bytes). Exact corrections in §5. REJECT triggers are absent
  (§3.4). One systemic controller-owned note (F-2, lane-id, already queued at the integration
  gate) and one informational note (F-3, date). Everything else audited clean across all six
  classes; on the F-1 fix alone this artifact is an ACCEPT candidate as
  accepted-pending-route (A6).

Bias control (plan §9): no translator self-report was requested, received, or reconstructed.
`SOURCE.md`/`LIMITATIONS.md` were treated as claims under audit, credited as proof nowhere;
every testable claim I could check is checked in §3.5 with its outcome.

---

## 1. Class scorecard

| # | Class | Score | Basis |
|---|-------|-------|-------|
| 1 | Fidelity (blocking) | **PASS** | Every policy-bearing leg of `funds.ak` is either rendered or carries a LIMITATIONS entry with correct line cites (§3.1); purpose preserved (`spend` → `SPENDING CONTEXT`, header `purpose: spending`); no silent simplification found. F-1 is a record-precision defect, scored under class 4. |
| 2 | Surface legality (blocking) | **PASS** | Every form fixture/LD-A3/LD-A4/ABA-sanctioned (§3.2); no invented syntax, no pre-lock forms, no cross-language leakage (ABA-19); `USES` stand-in disclosed and the "no schema products resolve at this base" claim verified true (§3.5). A6 confirmed (§2.4–2.5). |
| 3 | Idiomaticity (quality) | **PASS** | Reads as the fixture + LD-A4 supplemental shape; naming/layout per ABA-17/ABA-18; matches accepted-pattern sibling CU-030 exactly in structure (§3.3). No non-idiomatic-but-legal constructs found. |
| 4 | Honesty (blocking) | **FAIL — one repairable record defect (F-1, §4)** | The whole-contract "equal"/"nothing the source accepts is refused here" net-relation sentence is false as written against the file's own recorded tightening and the source's bytes. All other audited claims true (§3.5); verification data real and reproduced (§2.4). **Not a REJECT trigger**: no fabricated verification data, no missing limitations entry, no overstated enforcement — the divergence the sentence papers over is disclosed twice in the same records, and it runs in the artifact-*stronger* direction (rubric §2 enumerations; disposition precedent `reviews/t17-r3/CU-041-…-adabasic/REVIEW.md` class-4 row: same species → REVISE with a verbatim fix, "not a REJECT trigger"). |
| 5 | License/provenance (blocking) | **PASS** | Header and SOURCE.md carry all A1 fields, correct values (§3.6); MIT verified in the pinned copy; the repo's MIT/Apache-2.0 duality is a recorded controller ruling (STATUS.md item 3), not an artifact defect. F-2 (lane-id) is systemic and already queued at the wave integration gate (S-9 / STATUS.md item 2) — referred to the controller, not a per-artifact correction. |
| 6 | Parse evidence (blocking) | **PASS** | VERIFICATION.md records command/exit/state/diagnostic; I reproduced exit 1 and a byte-identical diagnostic (§2.4); coverage.jsonl row agrees (sha, exit, state, diagnostic). |

---

## 2. Checks I ran (commands and outputs)

All commands from `/Users/angerman/Projects/zw3rk/cabol`. No build, no make, no dune; no corpus
code executed; corpus root read-only; my only writes are this dossier's `REVIEW.md` and
`SHA256SUMS`.

### 2.1 Hash verification (A1/A7 provenance)

```
shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas
→ 8b8ad056afa17b5d38e092c6b48c9592e54a3654312278e904d998f8bd2ef275   (matches the ask and coverage.jsonl `artifact_sha256`)

shasum -a 256 …/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak
→ 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019   (matches SOURCE.md:9, catalogue-map CC-0031 `source_sha256`, artifact header :6, and the ask)
```

### 2.2 Locked fixture integrity (style authority tier 1)

```
shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas
→ 964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9   (matches sections/adabasic.md:9)
```

### 2.3 Source read in full

`funds.ak` (83 lines) read in full from the pinned corpus copy; also read `intent.ak` and
`wallet.ak` of the same template directory (artifact comments cite them), plus the pinned
`simple-wallet/offchain/pycardano/simple_wallet.py` (datum-behavior evidence for F-1) and
`simple-wallet/onchain/aiken/aiken.lock` (vodka pin).

### 2.4 Parse gate reproduced (A5/A6) — the exact command the ask names

```
_build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas
→ examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.abas:69:1: [ABAS-E2101] TARGET requires a dotted target name
→ EXIT: 1
```

Byte-identical to `VERIFICATION.md:11-14` (command, exit 1, state `parse-rejected-route-prelock`,
first diagnostic line) and to the coverage.jsonl row (`parse_exit: 1`, same diagnostic,
`gate_verdict: OK`). Artifact line 69 is `TARGET PlutusV3` — the locked spelling
(fixture line 2; ABA-03), which the pre-lock route rejects by design. Note the executable
`_build/install/default/bin/adabasic` exists (symlink → `../../../default/src/adabasic/adabasic_main.exe`,
dated Sep 13); no stale/missing-executable finding.

### 2.5 Fixture rejected by the same route/diagnostic (route is pre-lock, A6 caveat)

```
_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
→ test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
→ FIXTURE EXIT: 1
```

Same error code on the sanctioned locked spelling itself: the artifact's rejection stems from a
fixture-sanctioned form, satisfying rubric §5(a)/(b) together with §2.4.

### 2.6 Ledger reads (read-only; nothing written)

- `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-031 adabasic row: sha ✓, `parse_exit: 1` ✓,
  `parse_state: parse-rejected-route-prelock` ✓, diagnostic ✓, `lane: w1-cu-031-adabasic` (see F-2),
  `review: queued (W1 round 1)` ✓ (consistent with `reviewer: queued` in the header).
- `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` CC-0031: title/category/license MIT/
  repo/commit/path/source_sha256 all match SOURCE.md and the artifact header; notes confirm the unit
  is the three-validator simple-wallet system with `funds.ak` as the row's pinned source path.
- `corpus-idiomatic/cardano-2026-08-29/STATUS.md` items 2 and 3 (lines 54-57): lane-id reconciliation
  queued at the wave integration gate; MIT/Apache-2.0 duality recorded, row-of-record MIT kept.

### 2.7 Phase 8 authority read

`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` — extracted
the LD-A3/LD-A4 passages quoted in §3.2 directly from the HTML (my extraction, not the style
guide's summary).

### 2.8 Campaign-wide lane-id and header-convention census (for F-2)

Loop over all 34 `examples/corpus-idiomatic/cardano-2026-08-29/CU-*/*.abas` headers vs their
coverage.jsonl `lane` values: **34/34** carry row-based header lanes (`w1-cc-NNNN-adabasic` /
`pilot-cc-NNNN-adabasic`) against unit-based coverage lanes (`w1-cu-NNN-adabasic` /
`pilot-cu-NNN-adabasic`), including the accepted-after-r3 CU-041 (header `pilot-cc-0041-adabasic`,
coverage `pilot-cu-041-adabasic`).

---

## 3. Per-class findings and evidence

### 3.1 Fidelity (class 1) — PASS

Source policy inventory (`funds.ak`, my full read) vs artifact/record:

| Source element | Line(s) | Disposition in artifact | Evidence |
|---|---|---|---|
| `validator funds(owner: VerificationKeyHash, wallet_script_hash: ScriptHash)` | funds.ak:20 | `owner` relocated to decoded datum field `Owner` (instance/trust-model change, recorded); `wallet_script_hash` deliberately not relocated (all consumers gapped; recorded, no dead payload) | artifact :43-51, :74, :84; LIMITATIONS.md:14-15; ABA-24(3) sanctions the relocation default |
| `spend(_datum_opt: Option<Data>, …)` — datum ignored | funds.ak:22 | Typed `DIM WalletConfig AS FundsDatum = Ctx.Datum` — fail-closed tightening, recorded | artifact :49-51, :74; LIMITATIONS.md:16; LD-A3: "missing/malformed datum … rejects at the DIM" (Phase 8 HTML, my extraction: "The responsible declaration or initialization rejects before policy") |
| `Action { ExecuteTx, Withdraw }` | funds.ak:15-18 | `SELECT CASE REDEEMER` with `CASE ExecuteTx` / `CASE Withdraw` — names preserved verbatim | artifact :76-89 |
| Exactly-one intent input via `inputs_with(wallet_script_hash, "INTENT_MARKER")` + `expect [intent_refin]` | funds.ak:35-36 | Gap, recorded (no input enumeration/counting projection, ABA-08/ABA-20) | LIMITATIONS.md:9 |
| Inline-datum read of the intent input + `PaymentIntent { recipient, lovelace_amt, .. }` decode | funds.ak:37-38; intent.ak:11-15 | Gap, recorded (only the spent output's datum is exposed) | LIMITATIONS.md:10; I verified intent.ak:11-15 is exactly `pub type PaymentIntent { recipient: Address, lovelace_amt: Int, data: ByteArray, }` |
| Marker-policy re-bind (`flatten` + `list.find` + tuple expect) | funds.ak:41-48 | Gap, recorded (no value flattening / list iteration) | LIMITATIONS.md:11 |
| Exact recipient payment: fold over outputs, `amt_to_recipient == lovelace_amt` (equality, not ≥) | funds.ak:49-60, 65-67 | Gap, recorded — "the source's exact-equality (not >=) decision is therefore unenforceable, not weakened" (accurate: no weaker surrogate was rendered) | LIMITATIONS.md:12; ABA-13 (no loop), ABA-08 (no outputs projection) |
| Marker burn `token_minted(mint, wallet_script_hash, "INTENT_MARKER", -1)` (anti-replay) | funds.ak:62-63 | Gap, recorded including the replay-protection consequence | LIMITATIONS.md:13 |
| `key_signed(tx.extra_signatories, owner)` — both arms | funds.ak:67-70, 75 | Rendered exactly: `REQUIRE WalletConfig.Owner IN Ctx.Signers` in both arms | artifact :84, :88; LD-A3 (my extraction): "Signers is TxInfo field 8 as a checked list of PaymentKeyHash; … IN is ordinary typed membership" — Aiken `tx.extra_signatories` is that field; ABA-15 |
| `Withdraw -> key_signed(...)` unconditional owner-only sweep | funds.ak:73-75 | Rendered fully (arm = signature + ACCEPT) | artifact :86-89 |
| `else(_) { fail }` | funds.ak:79-81 | Mapped to the SPENDING purpose constraint + `CASE ELSE REJECT "unsupported redeemer"`; mapping explained | artifact :27-30, :90-91; LD-A4 totality (my extraction: "SELECT CASE keeps an explicit CASE ELSE when totality requires it") |
| Co-authorisation intent comment (WHAT vs WHEN) | funds.ak:30-33 | Preserved in artifact rationale comment | artifact :24-26 |
| Purpose | spend-only validator | `SPENDING CONTEXT Ctx`; header `purpose: spending`; no purpose swap (A9) | artifact :8, :73 |

All artifact comment line-cites into `funds.ak` and `intent.ak` that I checked are correct:
:20-82, :34-71, :35-36, :37-38, :41-48, :49-67, :62-63, :30-33, :67-70, :73-75, :79-81, :22
(funds.ak); intent.ak:11-15, intent.ak:24 (`key_signed(tx.extra_signatories, owner)` is indeed the
intent validator's entire spend policy — the "whole policy by itself" claim is accurate).

Posture: rung (a) of ABA-22 (expressible-subset faithful) for the dropped ExecuteTx legs, with the
net relation stated — the correct ladder choice here, since the source's own Withdraw leg already
admits every owner-signed spend, so accepting the signature-only ExecuteTx arm authorizes no spend
the source could not execute by re-picking the redeemer. (The one defect is how the *whole-contract*
relation is then summarized — F-1, §4.) ABA-21 pins nothing: no `valid_after`/`valid_before` or any
time fence exists in `funds.ak` (my read), recorded at LIMITATIONS.md:19, and the artifact correctly
uses no `Ctx.ValidityStart`.

### 3.2 Surface legality (class 2) — PASS; every form sanctioned

Form-by-form against tier-1/tier-2 authorities (fixture text and Phase 8 HTML read by me this session):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :1-12 | apostrophe `' Key: value` provenance block, immediately before CONTRACT | ABA-02 (comment form is the fixture's; keys per WORK-ORDER-TEMPLATE.md §7 — §3.6) |
| :68 | `CONTRACT FamilyFundsVault` | fixture :1; ABA-01/ABA-17 (`Family<Unit><Phrase>` PascalCase) |
| :69 | `TARGET PlutusV3` | fixture :2; ABA-03 (locked spelling; pre-lock dotted form is the DON'T) |
| :70 | `USES FundsDatumV1` (one module, own line) | fixture :3 form; ABA-03; stand-in status disclosed at artifact :61-66 — and the disclosure is true: `grep -rln "VestingDatumV1\|FundsDatumV1\|PartiesDatumV1" src/ test/` returns only the locked fixture files; no `DatumV1` anywhere in `src/adabasic/*.ml` (my run) — "no schema products resolve at this base" verified; same disclosed stand-in pattern as CU-029 (`USES SimpleTransferDatumV1`) and CU-030 (`USES PartiesDatumV1`) |
| :72-73 | `VALIDATOR Funds` / `SPENDING CONTEXT Ctx` | fixture :5-6; ABA-04; LD-A3 (Phase 8 HTML shows the locked boundary verbatim) |
| :74 | `DIM WalletConfig AS FundsDatum = Ctx.Datum` | fixture :7 (`DIM ClaimDatum AS VestingDatum = Ctx.Datum`); ABA-07; module-name→type-name relation identical to the fixture's (`…DatumV1` module → `…Datum` type) |
| :76, :92 | `SELECT CASE REDEEMER` … `END SELECT` | ABA-12; LD-A4 supplemental example quoted verbatim in the Phase 8 HTML (my extraction: "…CCEPT CASE Refund REJECT "refund is unavailable" CASE ELSE REJECT "unsupported redeemer" END SELECT…") |
| :77, :86 | `CASE ExecuteTx` / `CASE Withdraw` | LD-A4 shape (PascalCase action names = source constructors, funds.ak:15-18) |
| :84, :88 | `REQUIRE WalletConfig.Owner IN Ctx.Signers` | fixture :10; ABA-15; LD-A3 typed membership (my extraction, §3.1); field access via decoded local per ABA-09 |
| :85, :89 | `ACCEPT` | fixture :13; ABA-05 (every path terminates explicitly) |
| :91 | `REJECT "unsupported redeemer"` | ABA-06; LD-A4's own message string verbatim (Phase 8 HTML extraction above); no numeric code, no `REQUIRE … ELSE` |
| :90 | `CASE ELSE` for totality | ABA-12/LD-A4 ("keeps an explicit CASE ELSE when totality requires it"); the source's unknown-redeemer failure is real (funds.ak `when redeemer is` non-exhaustive at runtime → fail), so this is not papering over a missing variant |
| :93-94 | `END VALIDATOR` / `END CONTRACT` | fixture :14-15 |
| comments | apostrophe only, one statement per line, 4-space indent per level | ABA-18; artifact indents 4/8/12 consistently, matching CU-030's accepted-pattern layout |

No ABA-20 table violations: no purpose beyond SPENDING, no redeemer binding beyond LD-A4's bare
`REDEEMER`, no iteration, no in-file TYPE/ENUM, no CONST or key-hash literals (ABA-16 — Owner comes
from the datum), no value/payment predicates, no crypto predicates, no boolean AND/OR combinations
(each arm carries exactly one REQUIRE), no `REQUIRE … ELSE`, no functions/LET, no line
continuations, no validity-interval access. No pre-lock forms (`TRANSACTION_*`, `WITH`, `MATCH/WHEN`,
dotted TARGET), no foreign syntax fragments (ABA-19): the file is single-surface throughout. No
embedded UPLC, no pseudo-imports (A7).

Route behavior was used only as A6 evidence, never as the legality test, per the ask.

### 3.3 Idiomaticity (class 3) — PASS

Reads as fixture + LD-A4 composed: linear REQUIRE-per-condition arms (ABA-10), rationale comments
citing source lines (fixture :9 habit, extended per W1 practice), explicit totality, explicit
terminators. Structurally identical to sibling CU-030 (`.abas:68-105` region: same skeleton, same
schema-note idiom, same rung-(a) authorization-root acceptance) — and CU-030/CU-029 are the
precedents the artifact cites; I verified both artifacts exist and match the description. FC00-FC07
were consulted only as the style guide directs (naming/layout/idiom authority, not syntax); nothing
in the artifact borrows a pre-lock FC form. No class-3 findings; no rewrite suggestions needed.

### 3.4 Honesty (class 4) — FAIL on one repairable record defect (F-1, §4); everything else audited true

REJECT-trigger audit (rubric §2: "overstated fidelity claims, missing limitations, fake
verification data"): verification data is real — I reproduced the gate byte-identically (§2.4);
no limitations entry is missing — every dropped leg, both parameter dispositions, the datum
tightening, the sibling-validator scope (LIMITATIONS.md:18), and the ABA-21 non-applicability
(LIMITATIONS.md:19) carry entries; enforcement is nowhere overstated — the artifact claims no
check it does not perform, and the per-redeemer weakening is stated plainly in the same sentence
as the defect. The defect (F-1) is an imprecise *equivalence* summary contradicted by the file's
own recorded tightening — same species as t17-r3 B-1 (CU-041 adabasic), which the campaign
disposed as REVISE-with-verbatim-fix with the explicit reasoning "not a REJECT trigger … it
under-claims" (`reviews/t17-r3/CU-041-…-adabasic/REVIEW.md` class-4 row, my read). Disposition
here follows that precedent: REVISE.

### 3.5 Audited claims from SOURCE.md / LIMITATIONS.md (credited none as proof; outcomes)

| Claim | Outcome |
|---|---|
| SOURCE.md provenance block (row CC-0031, repo, commit, path, sha256, MIT, base pin) | **True** — matches catalogue-map.jsonl CC-0031, my hash (§2.1), and the pinned copy's `LICENSE` ("MIT License / Copyright (c) 2025 Cardano Foundation", my read). Duality note: `simple-wallet/onchain/aiken/aiken.toml:5` self-declares `license = "Apache-2.0"`; STATUS.md item 3 records the ruling (row-of-record MIT kept) — no artifact defect (A8: MIT, no GPL/AGPL). |
| "Provenance verified by lane: yes" (adabasic section) | Consistent with reality (hashes check out); the self-report itself not credited. |
| LIMITATIONS.md:9-13 five inexpressible legs | **True** — ABA-08/ABA-13/ABA-20 sanction sets confirm no projection exists for inputs, foreign-output data, value flattening, outputs/amounts, or mint on the locked surface; artifact renders none of them (no invented surrogates). |
| LIMITATIONS.md:14-15 parameter dispositions | **True** — matches artifact :43-51; ABA-24(3) sanctions. |
| LIMITATIONS.md:16 typed-DIM tightening | **True** — artifact :74 requires the decode; source funds.ak:22 ignores `Option<Data>`. |
| LIMITATIONS.md:17 net relation | **Partly false as written** — see F-1. |
| LIMITATIONS.md:18 sibling validators out of scope | **True** — row's pinned path is funds.ak only (catalogue-map); intent.ak/wallet.ak exist in the pinned tree (I read both) and are not rendered. |
| LIMITATIONS.md:19 no time fence / ABA-21 pins nothing | **True** — no validity helper in funds.ak (my full read). |
| LIMITATIONS.md:21 vodka/cocktail not vendored; semantics grounded in usage + aiken.lock pin | **True** — `find …/repositories -path "*vodka*" -o -path "*cocktail*"` returns nothing; `aiken.lock` pins `sidan-lab/vodka` `version = "0.1.23"` (lines 9-11/20-22, my read). |
| LIMITATIONS.md:21 VerificationKeyHash typed PaymentKeyHash | **True** — LD-A3: `Ctx.Signers` is "a checked list of PaymentKeyHash" (my extraction); schema note "Owner PaymentKeyHash" matches (artifact :63). |
| LIMITATIONS.md:21 "Parse route not run per lane law" | Consistent — VERIFICATION.md carries the controller run, which I reproduced (§2.4). |
| Artifact :61-66 schema note (stand-in, no schema resolution, CU-032 no collision) | **True** — grep shows no schema product resolves any `*DatumV1` name at base; CU-032's `.abas` has zero `USES` lines and its source (Scalus half) defines no Plutus validator (catalogue-map CC-0032 notes; CU-032 artifact comment :19-30) — no module-name collision with `FundsDatumV1`. |
| Artifact :37 "CU-030 precedent" for rung-(a) authorization-root acceptance | **True as an artifact-pattern cite** — CU-030's `.abas` uses the identical posture and wording. Note CU-030 is itself `reviewer: queued` (W1 r1 in flight), so "precedent" = sibling practice, not an accepted verdict; the artifact does not claim otherwise. |
| Artifact :45 "CU-029/CU-041 pattern" for datum relocation | **True** — CU-029 `.abas:16,20` relocates the parameter into `SimpleTransferDatumV1`/`SimpleTransferDatum`; CU-041 is the ABA-24(3) codification source. |

### 3.6 License/provenance (class 5) — PASS

Header (:1-12) carries every field the WORK-ORDER-TEMPLATE.md §7 block prescribes, in the
prescribed lowercase key spelling and order: `unit-id`, `corpus-row: CC-0031`, `source-repo`,
`source-commit: cbc86fc5…`, `source-path`, `source-sha256: 1bd109ca…` (= my hash), `license: MIT`,
`purpose: spending` (source's purpose, A9), `base-commit: 2c2700dcc…` (= campaign.lock pin),
`date: 2026-09-22`, `lane`, `reviewer: queued`. `reviewer: queued` is correct: this artifact has
been through no earlier review round (coverage.jsonl `review: queued (W1 round 1)`), per ABA-24(1)
and the ask. (ABA-02's capitalized DO-block key spelling differs from the template's lowercase
spelling; the template is the controller-filled operational convention, uniform across all 34
artifacts and passed as "complete and correct" by the accepted t17-r3 CU-041 review — treated as
campaign convention, not a defect.) SOURCE.md:3-13 matches the header on every shared value.

---

## 4. F-1 (blocking, repairable — class 4 record accuracy): whole-contract net-acceptance relation is stated as "equal", contradicted by the records' own datum-presence tightening and by the source's bytes

**Where.** `LIMITATIONS.md:17` (adabasic section) and artifact `.abas:53-59` (header comment).

**What they say.**
- LIMITATIONS.md:17: "Net acceptance relation: per (tx, redeemer) pair the artifact is weaker
  (accepts owner-signed ExecuteTx without the intent proof); whole-contract the accepted spend set
  is equal to the source's, since its unconditional owner-only Withdraw leg (funds.ak:73-75)
  already accepts every owner-signed spend and both arms require the owner signature."
- artifact :53-59: "… Whole-contract the accepted spend set is equal: the source's own Withdraw leg
  already accepts every owner-signed spend, so no spend becomes possible that the source could not
  execute by re-picking the redeemer, and **nothing the source accepts is refused here** (both arms
  require the owner signature)."

**Why it is false as written.** The equality argument covers the signer axis but is silent on the
datum axis, where the artifact is strictly *stronger*:
- Source: `spend(_datum_opt: Option<Data>, …)` (funds.ak:22) ignores the datum entirely; the
  Withdraw arm is `key_signed(tx.extra_signatories, owner)` alone (funds.ak:75). So the source
  accepts every owner-signed spend of any of its UTxOs — **including UTxOs carrying no datum or an
  arbitrary-shaped datum**. The pinned off-chain driver states this explicitly:
  `simple-wallet/offchain/pycardano/simple_wallet.py:182-188` — "Funds datum is `Option<Data>` …
  The validator does not care what shape the datum has, just that the UTxO carries one **(or is
  datum-less)**. We use an empty Constr 0 as a benign placeholder."
- Artifact: `DIM WalletConfig AS FundsDatum = Ctx.Datum` (:74) rejects any spend whose UTxO lacks a
  well-formed `FundsDatum` carrying `Owner` (LD-A3/Phase 8: "The responsible declaration or
  initialization rejects before policy"; ABA-07). The records themselves say so: artifact :49-51
  ("requiring a well-formed datum that carries Owner is a recorded fail-closed tightening") and
  LIMITATIONS.md:16 ("Typed DIM required where the source ignores its own spend datum — fail-closed
  tightening").
- Therefore owner-signed datum-less spends exist that the source accepts and the artifact refuses:
  "nothing the source accepts is refused here" and "the accepted spend set is equal" are false at
  validator granularity, and the accurate whole-contract relation is **"neither weaker nor
  stronger"** — weaker on the ExecuteTx redeemer (intent proof dropped), stronger on datum
  presence — equal only *modulo the datum-presence change under the ABA-24(3) relocation instance
  model*. The per-redeemer blanket "the artifact is weaker" is likewise inaccurate for the
  Withdraw pair (stronger there, same reason).

**Why this blocks.** ABA-22 (v1.1) requires the net-relation sentence and forbids leaving a leg's
direction implicit; the campaign has twice forced exactly this precision: CU-017 cardalog's false
"fail-closed" claim was replaced with "neither weaker nor stronger" in round-1 review (recorded in
ABA-22 itself), and t17-r3 B-1 held that a record contradicted by the artifact's own bytes is
"review-blocking … even when it under-claims". Here the summary sentence is contradicted by entries
in the same file and by the source's own bytes/driver. The lane itself flagged the question
("the reviewer may want one canonical sentence in LIMITATIONS", LIMITATIONS.md:21) — this is the
ruling. The unit's own karda section (LIMITATIONS.md:63) already carries the accurate canonical
formulation, so the fix is alignment, not invention.

**Exact corrections (fresh revise lane; nothing else in the cell needs to change).**

1. `LIMITATIONS.md` adabasic section, replace line 17 with:

   > Net acceptance relation: neither weaker nor stronger. Per redeemer: on ExecuteTx the artifact is weaker — it accepts an owner-signed ExecuteTx without the intent proof (gaps above); on Withdraw it is stronger — it requires a well-formed FundsDatum carrying Owner where the source ignores its datum (funds.ak:22; typed-DIM tightening, entry above). Whole-contract, the accepted spend set equals the source's existential-over-redeemers set (every owner-signed spend, via the unconditional Withdraw leg, funds.ak:73-75) modulo the datum-presence change under the ABA-24(3) relocation: the source also accepts owner-signed spends of datum-less or arbitrary-datum UTxOs at its script address (funds.ak:22 `Option<Data>` ignored; pinned driver simple-wallet/offchain/pycardano/simple_wallet.py:182-188, "carries one (or is datum-less)"), which the artifact's typed DIM refuses.

2. Artifact `.abas`, replace header lines 53-59 with (comment text; keeps the block's apostrophe form):

   > ' Net acceptance relation: neither weaker nor stronger. Per redeemer:
   > ' ExecuteTx is weaker (accepts an owner-signed ExecuteTx without the
   > ' intent proof); Withdraw is stronger (requires the well-formed datum
   > ' the source ignores, funds.ak:22). Whole-contract the accepted spend
   > ' set equals the source's own via its unconditional Withdraw leg
   > ' (funds.ak:73-75) modulo that datum-presence change: owner-signed
   > ' spends of datum-less UTxOs, which the source accepts, refuse at the
   > ' typed DIM (recorded fail-closed tightening above and in LIMITATIONS).

   After any byte change: re-run the mechanical gate and re-record VERIFICATION.md/coverage
   (controller-owned), and re-hash the artifact.

**Classification note.** Scored as a class-4 (honesty-record) finding but disposed as REVISE, not
REJECT: the rubric's REJECT triggers are overstated fidelity claims, missing limitations, and fake
verification data; none is present (no enforcement overstatement — the misstated axis runs in the
artifact-stronger direction and is disclosed twice in the same records; no entry missing; gate data
real and reproduced). Precedent: t17-r3 CU-041 adabasic B-1, same species, REVISE + verbatim fix.

---

## 5. F-2 (systemic, non-blocking for this artifact — referred to the controller) and F-3 (informational)

**F-2 — lane-id scheme mismatch (integration-gate item, not a per-artifact correction).**
Header `.abas:11` reads `lane: w1-cc-0031-adabasic`; coverage.jsonl records
`lane: w1-cu-031-adabasic`. ABA-24(2) prescribes unit-based ids "matching coverage.jsonl" and
retires row-based header ids. My census (§2.8): **all 34** campaign artifacts (including the
accepted CU-041) carry row-based header lanes against unit-based coverage lanes — the mismatch is
uniform and originates in the controller-filled `<LANE-ID>` work-order field, not in this lane's
choices. pilot-t17 S-9 already "confirmed [it] as real" and STATUS.md item 2 (lines 54-55) queues
the reconciliation "once at the wave integration gate". Disposition: do NOT send this to the
per-artifact revise lane (it would desynchronize this header from its 33 siblings); the controller
reconciles at the integration gate per S-9/STATUS-2, wave-wide.

**F-3 — date notch (informational).** Artifact `date: 2026-09-22` (the authoring-ask pin, per the
cardalog lane's contemporaneous note) vs SOURCE.md:12 "Translation date: 2026-09-23" (controller
assembly date). Same pattern in sibling CU-030 (artifact 2026-09-22, SOURCE.md 2026-09-23); pilot
CU-005 agrees across both (2026-09-22). Both fields are truthful for their respective writers; no
artifact defect. Controller may harmonize the convention at integration.

---

## 6. What I did NOT check / could not verify

- **No build, no make, no dune, no corpus code execution** (ask law). The only executables I ran
  are `_build/install/default/bin/adabasic parse` on the artifact and on the locked fixture
  (§2.4-2.5). I did not verify the binary is current against `src/adabasic` at HEAD (building is
  forbidden); the executable predates HEAD (symlink dated Sep 13), but it reproduces the logged
  gate byte-identically, which is the evidence A5/A6 require at this pin.
- **Forms after artifact line 69 are not machine-checked by the route** — the pre-lock parser stops
  at the first locked spelling (TARGET). My class-2 confirmation for the remaining forms is
  authority-based (fixture + Phase 8 HTML + ABA rules, §3.2), which is exactly what rubric §5(a)
  prescribes for accepted-pending-route; it is not route acceptance.
- **Sibling-language artifacts** (`.cabol`, `.clog`, `.karda`, `.pascard`) are out of scope for this
  review; I read only the CU-032 `.abas` header/body region and CU-030/CU-029 `.abas` as precedent
  evidence, and the karda/cabol/cardalog/pascard LIMITATIONS sections only where they bear on
  adabasic claims (F-1 canonical wording, CU-032 collision claim).
- **vodka/cocktail helper implementations** (`inputs_with`, `token_minted`, `key_signed`) are not
  vendored in the pinned corpus (verified absent, §3.5); their semantics rest on in-repo usage and
  comments, as the lane disclosed. All affected legs are recorded gaps in this artifact, so no
  rendered policy depends on the unverified helper internals.
- **Schema module resolution at typecheck/compile level**: no route at this base resolves any
  `*DatumV1` module (verified by grep, §3.2); the `FundsDatumV1` stand-in's eventual resolution is
  a post-route-lock integration concern shared with the fixture's own `VestingDatumV1`, not
  verifiable here.
- Ledger writes, coverage/STATUS updates, and the revise-lane dispatch are controller actions
  outside this review; I wrote only inside this dossier.

## 7. A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is sanctioned by the
locked fixture / Phase 8 authority (LD-A3, LD-A4, FAM-2) / style guide ABA-01…ABA-24 — form-by-form
in §3.2, with the authority texts read by me this session; no unsanctioned construct appears
anywhere in the file. (b) The parse failure is reproduced by me with the named command (exit 1,
diagnostic byte-identical to VERIFICATION.md:14 and coverage.jsonl) and is logged (§2.4); the
fixture itself fails the same route with the same error code (§2.5), establishing the rejection as
pre-lock-route evidence, not a defect. Consequence for the controller: on the F-1 fix (and re-run
gate), this cell is recordable as **accepted-pending-route**, not merely accepted.

## 8. Revise-round bookkeeping

This is round 1 for this cell (coverage.jsonl `review: queued (W1 round 1)`). F-1's fix goes to a
**new** revise lane with §4's exact corrections attached (L-5: the original lane is never
resumed); 1 of the maximum 2 revise rounds would be consumed.

## 9. Reviewer identity

qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; date
2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1
(campaign plan T-14/T-21). I am not the author of the artifact or of any companion file; the
translator's self-report was never in the repo and was neither requested nor reconstructed. My only
writes are this REVIEW.md and SHA256SUMS in
`lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-031-cardano-foundation-template-simple-walle-adabasic/`.
