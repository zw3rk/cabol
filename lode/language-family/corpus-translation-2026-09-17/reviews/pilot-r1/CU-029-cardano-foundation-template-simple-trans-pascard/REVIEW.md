# REVIEW — CU-029-cardano-foundation-template-simple-trans × pascard (pilot round 1, T-14)

**VERDICT: REVISE** — a6_confirmed: **false**

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t` → `commit`; `git log -1` → Fri Sep 18 20:58:26 2026 +0900).
- Role: independent senior reviewer; not the author of the artifact. The translator's
  self-report was not in the repo and was not requested or reconstructed (bias control,
  plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit,
  not as proof.
- Repo state during review: branch `integration/corpus-idiomatic-translation-20260917`,
  HEAD `be17e1b92`; no branch switch, no build, no writes outside this dossier.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.pascard`
- sha256 `e50580ea6d3b1b5f01b07c33a6582bcd27f4b939739e06e4465e2287a4ead3a4` — **verified**
  (`shasum -a 256` output matches the review mandate exactly).
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/onchain/aiken/validators/simple-transfer.ak`
  sha256 `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` — **verified**,
  matches SOURCE.md, the artifact header, and the mandate. Read in full (14 lines).

## Verdict rationale (summary)

Fidelity, honesty, license/provenance, and idiomaticity are clean: the source's single
policy conjunct is preserved, every deviation is recorded, all provenance data verifies,
and no claim in the companions failed an audit. The blocking defect is the **file shell**:
the artifact splices FC07's `plutus v3` preamble (which mechanically routes the file to
the Menhir script-record parser) onto FC01-style multi-line record + implicit-`Datum`
body (which only the Canonical V2 parser accepts). Today's route rejects the hybrid at
`42:1`. This is **not** a locked-surface-vs-pre-lock-route rejection, so A6 /
accepted-pending-route is unavailable (rubric §5: never credit a rejection that does not
stem from a sanctioned locked form ahead of the route). Two fully sanctioned corrections
were verified to parse exit 0 on the same binary (pipe-only experiments, no files
written); the revise round is small and exact. No dishonesty finding → REVISE, not REJECT.

---

## Class-by-class findings

### 1. Fidelity (blocking) — PASS

Source policy (simple-transfer.ak:8-12): `validator simpleTransfer(receiver:
VerificationKeyHash)`; spend arm ignores `_datum_opt`, `_redeemer`, `_utxo` and returns
`key_signed(self.extra_signatories, receiver)`. Artifact policy
(CU-029…pascard:45-48): `require Context.Tx.SignedBy(Datum.receiver); accept`.

- The single policy conjunct (receiver ∈ transaction signatories) is traceable:
  `key_signed(self.extra_signatories, receiver)` (source:11) →
  `Context.Tx.SignedBy(Datum.receiver)` (artifact:46). Signer-membership on TxInfo
  field 8 is the Phase 8-sanctioned semantics
  (`PHASE8-DESIGN-ACTIONS.html:225` "signatories field 8 deeply", `:319`
  `require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));`).
- The source has **no** literals (no hashes, no integers, no amounts), no branches, no
  time/value/mint constraints — nothing to drop; the artifact adds none (header:20-23).
  Ignored redeemer stays unconstrained, no case dispatch (header:22-23) — matches source.
- Purpose never swapped: source is a spending validator; artifact:40 `purpose spending`;
  header:32 `purpose: spending` (A9 ✓).
- Parameter→datum relocation of `receiver` is a recorded capability gap, not a silent
  simplification: artifact header:4-20 and LIMITATIONS.md pascard section (lines 50-52)
  record the absent script-parameter form, the introduced datum ABI, and the loss of the
  per-receiver-distinct-address property. No receiver key hash value was invented
  (contrast: cardalog's 56-zero placeholder, cabol's TO_BE_FILLED token in the same unit —
  pascard introduces no literal at all).
- **No policy inversion.** I specifically adjudicated the concern the adabasic lane raised
  for its own language (LIMITATIONS.md:12): a datum-carried signer requirement would be an
  inversion only if the *spender* could choose the required signer. Here `Datum.receiver`
  is read from the datum of the *spent output*, committed by whoever funded that output
  before the spend exists; a spend transaction cannot alter the datum of the input it
  consumes. Authorization remains "funder-designated receiver's signature required", as
  in the source (where the funder designates the receiver at apply time). The instance /
  trust-model change (one generic script address vs per-receiver script hashes; datum-less
  outputs become unspendable) is exactly what LIMITATIONS.md:51-52 records. Per the
  mandate: judge the recording, not the gap — the recording is accurate and complete.
- `extra_signatories` → signatories mapping recorded with its evidentiary basis
  (LIMITATIONS.md:53; helper not vendored — verified, see class 4).

### 2. Surface legality (blocking) — FAIL, repairable (finding F1)

Every individual construct is sanctioned by the route register:

| Artifact line | Form | Sanction |
|---|---|---|
| 1-36 | `(** … *)` provenance header | FC05-vault:1-3 / FC06-port:1-4; PAS-02 |
| 38 | `program <Pascal>;` | all 13 register files; PAS-01 |
| 39 | `plutus v3` (no semicolon) | FC07-port:2; PAS-03 |
| 40 | `purpose spending` | FC07-port:3; PAS-03 |
| 41 | `params Context` | FC00:2, FC01-claim:2, FC04:2 …; PAS-01 |
| 42-44 | multi-line `type … record … end;` | FC01-claim:3-6, FC05-vault:7-12, FC06-port:8-13; PAS-04 |
| 46 | `require Context.Tx.SignedBy(Datum.receiver);` | FC01-claim:8; PAS-05/PAS-07/PAS-08 |
| 47-48 | bare `accept` / `end.` | FC01-claim:10-11; PAS-07 |

No invented syntax, no dossier-only forms (PAS-15 list clean), no cross-language leakage,
no pseudo-imports, no embedded UPLC (A3/A7 ✓ per-construct).

**But the combination is not a sanctioned file shape.** The route dispatcher
(`src/pascard/product_compile.ml:503-510` `has_plutus`, `:542`, `:617-624`
`select_current_route`) sends any source containing a `plutus vN` token to the Menhir
script-record parser. That parser's record production requires fields **inline on the
same line** after `record` (`src/pascard/parser.mly:2089-2097` `record_type_intro`,
`:2136-2142` — raise at `:2140` when `schema_fields` is empty; `:2273-2294`
`schema_fields` consumes no NEWLINE/`end;`), and it rejects implicit `Datum.x` access
under untyped `params Context` (`[PASC-E2203]`, reproduced in EXP2 below). Multi-line
record blocks + implicit `Datum.x` are Canonical-V2-route forms (FC01/FC05/FC06, which
have no `plutus` line and parse exit 0). FC07 — the only exemplar combining `plutus v3`
with a datum-gated spend — uses the Menhir-compatible shape: inline record, typed
`params Context: ScriptContext of GiftDatum`, `redeemer _`, `Context.Datum.x`
(FC07-port:4-8). The artifact splices FC07's preamble onto FC01's body; no register file
witnesses that hybrid, and the style guide's parse-gate note states route-register
artifacts "are expected to parse" (sections/pascard.md:383-384). PAS-07's consistency
law ("pick the file's register and stay consistent") points the same way.

**F1 (blocking):** the file must be one coherent sanctioned shape. Verified corrections
below (§Corrections). This finding is class 2 (unsanctioned combination) and drives the
class 6 misclassification (F2).

### 3. Idiomaticity (quality) — PASS

- Program name `CardanoFoundationTemplateSimpleTransfer`: PascalCase, expands the corpus
  slug truncation `simple-trans` per the CU-005 precedent — verified:
  `CU-005-…-auction-aike.pascard:36` is `program CardanoFoundationTemplateAuction;`
  (slug `auction-aike` → `Auction`). PAS-14 ✓.
- Type/field naming: `SimpleTransferDatum` (cf. `VestingDatum`, `GiftDatum`,
  `VaultDatum`), lowercase field `receiver` — PAS-14/PAS-04 ✓.
- Body idiom: single `require` guard + bare `accept` = FC01-claim:8-10 exactly. PAS-07 ✓.
- Header comment states contract, strategy, and datum ABI as PAS-02 requires (verbose
  relative to FC05/FC06, but the A1 fields and deviation narrative belong there; not a
  finding).
- The shell fix in F1 restores full idiomaticity (both correction options are verbatim
  exemplar shapes).

### 4. Honesty (blocking) — PASS (no REJECT); one misclassified label handled as F2/F3

Every testable claim audited; none failed:

- "every fixture and example binds exactly one params entry" (artifact header:10-13):
  `grep -c "^params…"` over the locked fixture + all 12 FC examples → 1 each; no
  multi-entry `params` found anywhere in the registers. ✓
- "cocktail/vodka_extra_signatories … not vendored in the pinned tree" and
  "aiken.toml:19, aiken.lock:10" (LIMITATIONS.md:53,55): `find` over the pinned tree for
  `*vodka*`/`*cocktail*` → empty; `aiken.toml:19` = `name = "sidan-lab/vodka"` with
  `version = "0.1.23"` at :20; `aiken.lock:10` = `name = "sidan-lab/vodka"` (0.1.23 at
  :11). Exact line claims verified. ✓
- "The repo's Scalus sibling … implements a different, richer contract; CC-0029 pins only
  the Aiken file" (LIMITATIONS.md:55): `simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`
  read (first 60 lines): `Parties(owner, recipient)` datum, `Deposit/Withdraw` redeemer
  enum, balance accounting — indeed a different, richer contract. ✓
- "Parse gate NOT run (lane prohibition)… the route-register shell is expected to parse"
  (LIMITATIONS.md:55): honest — the lane ran nothing and said so, and flagged controller
  verification. The expectation proved wrong for the as-written shell (F1), but the
  disclosure is candid, not an overstatement. ✓
- VERIFICATION.md pascard exit code (1) and diagnostic (42:1, `[PC-PARSE] type expects
  'type <Name> r…` — 80-char truncation) are **genuine**: my reproduction is byte-identical
  at the same position (full line: `…pascard:42:1: error: [PC-PARSE] type expects 'type
  <Name> record field:Type …'`). No fabricated data. ✓
- Lane uncertainties (helper semantics taken from call shape; naming precedent) all check
  out against the pinned tree and CU-005.

**F3 (minor, part of revise):** artifact header:3 says "One artifact over the locked
PasCard surface." The file contains no locked-register (fixture) form — no `uses`, no
typed `params ctx: PlutusV3.ScriptContext`, no `var`/`as` downcast, no parenthesized
`require(…)`. It is written in the route register. The wording overstates the register
and must be aligned (it also fed the wrong `parse-rejected-route-prelock` classification,
F2). This is an accuracy correction, not dishonesty: nothing about source fidelity is
overstated, and the gate data is real.

### 5. License / provenance (blocking) — PASS

Artifact header (…pascard:25-36) carries every A1 field, each verified against reality:
unit-id ✓; corpus-row CC-0029 ✓ (manifest row read:
`manifest/contracts.jsonl` → "Cardano Foundation template — Simple transfer (Aiken)",
"Transfer / payment", Script purpose "Spending", Aiken); source-repo ✓; source-commit
`cbc86fc5d5a2…` ✓ (pinned tree at that path exists and hashes correctly); source-path ✓;
source-sha256 ✓ (independently computed); license MIT ✓ (pinned-tree root `LICENSE` head:
"MIT License / Copyright (c) 2025 Cardano Foundation"); purpose spending ✓; base-commit
✓ (exists in repo); date 2026-09-22 ✓; lane `pilot-cc-0029-pascard` ✓.
`reviewer: queued` (header:36) is **correct**: this is the first review round for this
artifact (no earlier pascard review dossier exists under reviews/pilot-r1/).
SOURCE.md fields match the header and the mandate. A8 clean: MIT (and the per-project
`aiken.toml:5` `license = "Apache-2.0"` nuance — already flagged by the karda lane —
is permissive; no GPL/AGPL anywhere).

### 6. Parse evidence (blocking) — FAIL, repairable (finding F2)

Gate reproduced exactly as the mandate names it, from the repo root:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.pascard:42:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'
EXIT=1
```

Matches VERIFICATION.md (exit 1; diagnostic at 42:1; recorded line is the 80-char
truncation of the same message) and the mandate's stated first diagnostic line. Binary
currency check: installed exe built 2026-09-14 08:44 +0900; `git log
--since='2026-09-14 08:44 +0900' -- src/pascard` → empty; `git diff
2c2700dcc..HEAD -- src/pascard` → empty. The binary represents the route at the base
commit; no staleness finding.

**F2 (blocking): the recorded mechanical state `parse-rejected-route-prelock` is a
misclassification, and A6 cannot confer accepted-pending-route.** A6 covers artifacts
*using locked-surface forms* that the pre-lock route cannot yet speak (HARNESS.md:45-62;
rubric §5). This artifact uses **no** locked-surface-only form, and its rejection is not
route lag — the same binary parses both constituent dialects today:

```
$ _build/install/default/bin/pascard parse examples/family/contracts/FC01-vesting/pascard/claim.pascard   → EXIT=0 (canonical route: body [require; require; accept])
$ _build/install/default/bin/pascard parse examples/family/contracts/FC07-gift-simple/pascard/port.pascard → EXIT=0 (Menhir route: body [require-cardano; accept])
$ _build/install/default/bin/pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard → EXIT=0
$ _build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard
test/family/locked_fc01/family_vesting_claim.pascard:2:5: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; …  → EXIT=1  (= HARNESS.md:71 baseline, control ✓)
```

Root cause isolated (code + pipe-only experiments, no files written):

- `plutus v3` token → `Route_script_record` (product_compile.ml:503-510,542,617-624) →
  Menhir parser, whose record header requires inline fields (parser.mly:2089-2142;
  `schema_fields` :2273-2294 consumes no newline/`end;`) → empty-fields raise at the
  `type` token, 42:1.
- EXP1 (drop only line 39 `plutus v3`, keeping `purpose spending` before `params
  Context`): `39:1 [PASC-P5-E010] expected params`, exit 1 — canonical route requires the
  params header first (FC04:2-3 order).
- EXP2 (keep `plutus v3`, collapse record to one inline line): `44:31 [PASC-E2203]
  Datum.receiver needs a typed datum parameter: declare one with 'params Datum: <Record>;
  …'`, exit 1 — Menhir route also rejects the implicit-`Datum` body under untyped params.
- OPT-A (correction C1-A below, full original header comment included): **exit 0**,
  `name: CardanoFoundationTemplateSimpleTransfer / params: [Context] / body: [require; accept]`.
- OPT-B (correction C1-B below, full original header comment included): **exit 0**,
  `body: [require-cardano; accept]`.

So the failure stems from an unsanctioned register-hybrid shell that a 2-line (C1-A) or
10-line (C1-B) correction fixes **within today's route** — the opposite of the
pending-route situation, where the artifact is right and the route is behind.
a6_confirmed = **false**.

---

## Corrections (exact; for a fresh revise lane — max 2 rounds, plan L-5)

**C1 (blocking, artifact shell).** Put the file into one coherent sanctioned shape.
Policy content is already correct — do not change the gate, the datum field, or any
LIMITATIONS-recorded deviation. Choose ONE verified option:

- **C1-A (recommended, minimal diff; FC01-claim + FC04 shapes):**
  1. Delete line 39 (`plutus v3`).
  2. Swap lines 40-41 so `params Context` precedes `purpose spending` (FC04:2-3 order —
     the canonical route rejects a leading `purpose` with `[PASC-P5-E010] expected
     params`, EXP1 evidence).
  Resulting code section (lines 38-48):
  ```pascard
  program CardanoFoundationTemplateSimpleTransfer;
  params Context
  purpose spending
  type SimpleTransferDatum record
    receiver: PaymentKeyHash;
  end;
  begin
    require Context.Tx.SignedBy(Datum.receiver);
    accept
  end.
  ```
  Verified exit 0 (OPT-A above). Trade-off: drops the optional era declaration
  (FC01-claim/FC04 also omit it; PAS-03 witnesses both).
- **C1-B (alternative; FC07:2-9 shape verbatim, keeps the era header):** replace lines
  39-48 with:
  ```pascard
  plutus v3
  purpose spending
  type SimpleTransferDatum record receiver:PaymentKeyHash
  params Context: ScriptContext of SimpleTransferDatum
  redeemer _
  begin
    require Context.Tx.SignedBy(Context.Datum.receiver);
    accept
  end.
  ```
  (inline record, no `end;`; typed params; `redeemer _`; `Context.Datum.receiver` —
  each form exactly FC07:2-8, field type `PaymentKeyHash` per PAS-04.)
  Verified exit 0 (OPT-B above). If C1-B is chosen, also update header comment lines
  16-17: the gate citation `Context.Tx.SignedBy(Datum.receiver)` becomes
  `Context.Tx.SignedBy(Context.Datum.receiver)`.

**C2 (blocking, artifact header honesty):** header line 3 "One artifact over the locked
PasCard surface" → state the register actually used, e.g. "One artifact over the
route-register PasCard surface (FC01-claim/FC04 body idiom[, FC07 shell])" per the C1
option chosen. The locked (fixture) register appears nowhere in the file.

**C3 (blocking, VERIFICATION.md pascard section):** after C1/C2, re-run
`_build/install/default/bin/pascard parse <artifact>` from the repo root and record the
true result — expected: exit 0 with the parse summary (e.g. `body: [require; accept]` for
C1-A / `[require-cardano; accept]` for C1-B); mechanical state must no longer read
`parse-rejected-route-prelock` (that label is disproved by the FC01/FC07 exit-0 controls
and by OPT-A/OPT-B); log the full untruncated diagnostic line for any failure.

**C4 (advisory, LIMITATIONS.md pascard section):** replace the lane note "the
route-register shell is expected to parse per the style-guide parse-gate note" with the
round-1 outcome: the as-written hybrid shell (`plutus v3` + multi-line record + implicit
`Datum`) was rejected by the route dispatcher; corrected to the C1-A/C1-B shape, which
parses exit 0.

**Context note for the controller (not a correction to this artifact):** the sibling
`CU-005-cardano-foundation-template-auction-aike.pascard` fails identically
(`…CU-005…pascard:40:1: error: [PC-PARSE] type expects 'type <Name> record field:Type
…'`, exit 1 — run during this review). The hybrid shell is a pascard-lane template
issue; other pascard units using it will need the same C1 sweep.

---

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on artifact → `e50580ea…a4` = mandate ✓; `wc -l` → 48 lines.
2. `shasum -a 256` on corpus source `.ak` → `63a45637…45` = expected ✓; read in full.
3. `_build/install/default/bin/pascard parse <artifact>` → exit 1,
   `…pascard:42:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'`
   (reproduction of VERIFICATION.md and of the mandate's first diagnostic line).
4. Controls on the same binary: FC01-claim exit 0; FC07 exit 0; FC04 exit 0; locked
   fixture exit 1 at 2:5 `[PASC-E2001]` = HARNESS.md:71 baseline.
5. CU-005 pascard sibling parse → exit 1 at 40:1, same `[PC-PARSE]` message (context).
6. Pipe-only correction experiments via `/dev/stdin` (no file writes): EXP1 exit 1
   `[PASC-P5-E010]`; EXP2 exit 1 `[PASC-E2203]`; OPT-A exit 0; OPT-B exit 0 (outputs
   quoted in F2/§Corrections).
7. Binary currency: `ls -laL` (mtime 2026-09-14 08:44 +0900); `git log --since=<mtime> --
   src/pascard` → empty; `git diff 2c2700dcc..HEAD -- src/pascard` → empty.
8. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` base → 2026-09-18.
9. Register audit: `grep -c params` over fixture + 12 examples → 1 each; no multi-entry
   params; read FC00/FC01-claim/FC02/FC03/FC04/FC05-vault/FC06/FC07 in full; locked
   fixture in full.
10. Pinned-tree audits (read-only): vodka/cocktail `find` → empty; `aiken.toml` lines
    15-23 (`sidan-lab/vodka` `0.1.23` at :19-20; `license = "Apache-2.0"` at :5);
    `aiken.lock` :10-11; root `LICENSE` → MIT (c) 2025 Cardano Foundation;
    `SimpleTransferValidator.scala` first 60 lines (richer contract claim ✓).
11. Corpus manifest `contracts.jsonl` CC-0029 row (json.tool) → Transfer/payment,
    Spending, Aiken, CF template ✓.
12. Phase 8 authority greps → `:225` signatories field 8; `:319`/`:681` SignedBy forms.
13. Code reads for root cause: `product_compile.ml:495-624,626-782`; `parser.mly:1794-1885,
    1943-1962,2060-2170,2265-2294`; `lexer.mll:100-179`; `HARNESS.md` (full);
    `REVIEW-RUBRIC.md` (full); `sections/pascard.md` (full).
14. CU-005 naming precedent: `grep -n "^program"` → `CardanoFoundationTemplateAuction`
    (line 36), `plutus v3` (line 37).

## Not checked / out of scope

- No `dune build`, no `make`, no compilation past the parse gate: `parse_source` is
  syntax-only ("no typing, lowering, or backend compile runs here",
  product_compile.ml:763-766). Typing/lowering/UPLC behavior of the corrected shapes is
  NOT verified — OPT-A/OPT-B exit 0 means the named parse gate passes, nothing more. No
  eval was run.
- Binary staleness was assessed via git history only (build prohibited by mandate).
- The vodka helper body (`key_signed`) was not read — not vendored in the pinned tree
  (verified absent); membership semantics rest on call shape + source comment + Phase 8
  signatories authority, as LIMITATIONS.md:53 honestly states.
- Post-migration locked-route behavior (future route not observable); the locked fixture
  itself was parsed only as a baseline control.
- The four sibling-language artifacts of CU-029 (other reviewers' scope); CU-005 pascard
  parsed only as pattern evidence.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not read, not written (mandate prohibition).
- No corpus code executed; corpus tree read-only (reads + shasum only).
- Translator self-report: not present, not requested, not reconstructed.

## Dossier

- This file: `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-029-cardano-foundation-template-simple-trans-pascard/REVIEW.md`
- `SHA256SUMS` (same directory) pins the exact bytes reviewed: artifact, SOURCE.md,
  LIMITATIONS.md, VERIFICATION.md, and the corpus source `.ak`.
