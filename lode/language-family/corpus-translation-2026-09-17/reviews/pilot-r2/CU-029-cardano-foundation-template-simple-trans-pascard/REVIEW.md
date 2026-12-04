# RE-REVIEW — CU-029-cardano-foundation-template-simple-trans × pascard (pilot round 2, final)

**VERDICT: ACCEPT** — coverage: **accepted** (parse clean, exit 0)
**a6_confirmed: false** · **parse_clean_confirmed: true**

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-23. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  — verified present: `git cat-file -t` → `commit`; `git log -1` → Fri Sep 18 20:58:26 2026 +0900.
- Role: independent senior reviewer, round 2 (plan L-5: last revise round consumed; a
  still-failing artifact would be REJECT + escalation). Not the author of the artifact
  and not the round-1 reviewer instance.
- Bias control: the translator's self-report was not in the repo, was not requested and
  was not reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as
  claims; none was credited as proof.
- Repo state: branch `integration/corpus-idiomatic-translation-20260917`, HEAD
  `1554b0791`. No branch switch, no `dune build`, no `make`. Writes limited to this
  dossier (`REVIEW.md`, `SHA256SUMS`). No ledger, `src/`, `test/`, `Makefile`,
  `examples/` or `locked-surface-migration-2026-09-14/` file was modified. No corpus
  code executed; the corpus tree was read + hashed only.

## Artifacts under review (bytes pinned in `SHA256SUMS`)

- Revised artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.pascard`
  sha256 `2a16b91e1bf58d424cc2644da86b000da5a453a7479d4be1520cb4b3602d705d` — **matches the
  mandate's recorded revised sha256 exactly** (`shasum -a 256`); 48 lines.
- Round-1 reviewed bytes, recovered for diffing: `git show 50f071f9d:<artifact>` → sha256
  `e50580ea6d3b1b5f01b07c33a6582bcd27f4b939739e06e4465e2287a4ead3a4` = **the round-1
  dossier's own pin**, so the diff below is against the exact as-then-reviewed bytes.
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/onchain/aiken/validators/simple-transfer.ak`
  sha256 `63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045` — **verified**,
  equal to SOURCE.md:9, artifact header:31 and the round-1 record. Read in full (14 lines).
- Companions: SOURCE.md (unchanged since r1: `6b32f853…` = r1 pin), LIMITATIONS.md
  (`6b30ba5f…`, changed — C4 applied), VERIFICATION.md (`e16d5f4a…`, changed — C3 applied,
  dated 2026-09-23).

## Verdict rationale (summary)

All three blocking round-1 corrections (C1, C2, C3) and the advisory C4 are applied, C1
byte-identically to the prescribed option. The blocking defect was the file shell — a
register hybrid (`plutus v3` route-switch token spliced onto canonical-route record +
implicit-`Datum` body) that today's route rejected at `42:1`. The revise chose C1-A: the
era line is gone and `params Context` now precedes `purpose spending`, leaving a pure
route-register file in the FC01-claim/FC04 shape. The parse gate now exits **0** on my own
reproduction, with the exact summary VERIFICATION.md records. All six rubric classes pass.

A6 does not apply and is not needed: the route accepts the artifact, so there is no
rejection to classify, and no locked-surface-only form is used (a6_confirmed false is the
correct recording, not a shortfall — rubric §5 credits `accepted-pending-route` only when
a *sanctioned locked form* is rejected by the pre-lock route). Coverage is therefore plain
`accepted`. No dishonesty finding at any point in either round → no REJECT ground.

---

## Part 1 — Round-1 corrections, verified one by one

The complete r1→revised diff (recovered bytes vs. working tree) is only two hunks; nothing
else in the file moved:

```
@@ -1,7 +1,8 @@          (header comment, C2)
-    template, spending purpose). One artifact over the locked PasCard
-    surface. The source validator is parameterized:
+    template, spending purpose). One artifact over the route-register
+    PasCard surface (FC01-claim/FC04 body idiom). The source validator
+    is parameterized:
@@ -36,9 +37,8 @@        (file shell, C1-A)
 program CardanoFoundationTemplateSimpleTransfer;
-plutus v3
-purpose spending
 params Context
+purpose spending
 type SimpleTransferDatum record
```

### C1 (blocking, artifact shell) — APPLIED, exactly as prescribed (C1-A)

Round-1 C1-A prescribed: delete `plutus v3`; put `params Context` before `purpose
spending`; leave the gate, the datum field and every LIMITATIONS-recorded deviation
untouched. Verified:

- `plutus v3` is absent from the file (grep over lines 38-48: no `plutus` token anywhere).
- Line order is now `program`(39) → `params Context`(40) → `purpose spending`(41) →
  `type … record … end;`(42-44) → `begin`(45) → `require …;`(46) → `accept`(47) → `end.`(48).
- The code section is **byte-identical** to the C1-A prescription:
  `printf '<C1-A block>' | diff - <(sed -n '39,48p' <artifact>)` → no output
  ("BYTE-IDENTICAL to C1-A prescription").
- Policy content untouched, as C1 demanded: line 46 is still
  `require Context.Tx.SignedBy(Datum.receiver);`, the datum is still the one-field
  `SimpleTransferDatum` with `receiver: PaymentKeyHash;`. No LIMITATIONS-recorded
  deviation was silently undone or added.
- Hygiene: no trailing whitespace (`grep -nE '[[:space:]]+$'` → exit 1, no match), no CR,
  no tabs, file ends with a newline (`tail -c 1 | xxd` → `0a`). Non-ASCII is confined to
  two em dashes in header prose (lines 10, 20), as in r1 and as in FC06's header.

**F1 (r1 class 2, unsanctioned register hybrid) is closed.** The route-switch trigger is
gone, so the whole file is read by one parser, and every clause in it is a route-register
form (class 2 re-score below).

### C2 (blocking, header honesty) — APPLIED

Header:3-4 now reads "One artifact over the **route-register** PasCard surface
(FC01-claim/FC04 body idiom)." — the wording round-1 prescribed for the C1-A option, with
the C1-B-only `[, FC07 shell]` bracket correctly dropped. The file now genuinely is a
route-register artifact (FC01-claim body idiom verbatim + FC04's `params`→`purpose`
placement), so the register claim is accurate. **F3 is closed.**

### C3 (blocking, VERIFICATION.md pascard section) — APPLIED, and its data reproduces

VERIFICATION.md:37-42 (regenerated 2026-09-23 per :3) records: command
`dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`),
`exit: 0`, `mechanical state: parsed-clean`, diagnostic
`name: CardanoFoundationTemplateSimpleTransfer | params: [Context] | body: [require; accept]`.

My own reproduction, from the repo root, with the exact command the mandate names:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-029-cardano-foundation-template-simple-trans/CU-029-cardano-foundation-template-simple-trans.pascard
name: CardanoFoundationTemplateSimpleTransfer
params: [Context]
body: [require; accept]
EXIT=0
```

Field-for-field identical to the recorded diagnostic, and identical to the mandate's
recorded first diagnostic line. The disproved label `parse-rejected-route-prelock` no
longer appears in the pascard section (it remains at :13/:20/:27/:34 for adabasic, cabol,
cardalog, karda — other reviewers' artifacts, out of my scope). **F2 is closed.**

### C4 (advisory, LIMITATIONS.md pascard section) — APPLIED

LIMITATIONS.md:56 now records the round-1 outcome in place of the old "expected to parse"
note: "Round-1 outcome (pilot-r1 review, REVISE): the as-written hybrid shell (`plutus v3`
+ multi-line record + implicit `Datum`) was rejected by the route dispatcher (42:1,
[PC-PARSE]); corrected to the reviewer's C1-A route-register shape (params before purpose,
no era line), which the round-1 reviewer verified parses exit 0 (body: [require; accept])
— controller re-verifies." I independently reproduced that historical rejection by feeding
the recovered r1 bytes to the same binary: `/dev/stdin:42:1: error: [PC-PARSE] type expects
'type <Name> record field:Type …'`, EXIT=1 — position and code match the note exactly (the
path differs only because the bytes came via stdin). The note is accurate and appropriately
attributed.

---

## Part 2 — Six-class re-score on the revised artifact

### 1. Fidelity (blocking) — PASS

Source (simple-transfer.ak, read in full): imports `VerificationKeyHash`, `Transaction`,
`OutputReference`, and `cocktail/vodka_extra_signatories.{key_signed}` (:1-3); comment
"Minimal 'send funds, only X can spend' script. The receiver pkh is baked into the script
hash as a parameter, so each receiver has a distinct address. No datum, no time-locks —
just signature-gated withdrawal." (:5-7); `validator simpleTransfer(receiver:
VerificationKeyHash)` (:8) with a single `spend(_datum_opt, _redeemer, _utxo, self)` arm
returning `key_signed(self.extra_signatories, receiver)` (:10-12).

- **The sole policy conjunct is preserved and traceable:** `key_signed(self.extra_signatories, receiver)`
  (source:11) → `require Context.Tx.SignedBy(Datum.receiver);` (artifact:46). Signer
  membership over TxInfo signatories is the Phase 8-sanctioned semantics — verified in the
  authority this session: `PHASE8-DESIGN-ACTIONS.html` contains "signatories field 8
  deeply; the other fourteen positions remain opaque Data" and the form
  `require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));` at :319 (2 occurrences of
  `SignedBy(ctx.TxInfo`). PAS-08 sanctions `SignedBy` against a datum field
  (sections/pascard.md:206,213).
- **Nothing dropped:** the source has no literals (no key hash, integer or amount), no
  branch, no validity-interval, value, output or mint constraint. The artifact adds none —
  the body is one `require` plus `accept` (46-47), and the datum carries exactly one field.
- **Nothing inverted:** the ignored `_redeemer` stays unconstrained (no `case` dispatch, no
  `Context.Redeemer.*` predicate), matching the source's underscore parameter.
- **Purpose never swapped (A9):** source is a spending validator (`spend` arm); artifact:41
  `purpose spending`; header:33 `purpose: spending`; manifest row `CC-0029` "Script
  purpose": "Spending" (read this session). PAS-03's DON'T ("a Spending validator stays
  `spending`") satisfied.
- **The parameter→datum relocation is a recorded gap, not a silent simplification (A2/A10):**
  LIMITATIONS.md:51 (no script-parameter form on the evidenced surface; no key-hash value
  invented), :52 (datum ABI introduced; receiver selection moves from script-hash creation
  to output creation; explicitly "instance/trust model change, not a fail-closed
  tightening"), :53 (per-receiver distinct-address property not preserved), :54 (`key_signed`
  mapping without reading the library). Header:4-24 carries the same narrative in the
  artifact itself.
- **No policy inversion on the datum-carried signer.** I re-adjudicated this independently
  (the concern the unit's adabasic section raises at LIMITATIONS.md:12 for its own
  language): `Datum.receiver` is read from the datum of the *spent output*, committed by
  whoever funded that output before the spend exists; a spend transaction cannot rewrite
  the datum of the input it consumes. Authorization therefore remains "the
  funder-designated receiver's signature is required", as in the source (where the funder
  designates the receiver at apply time). What changes is the instance/trust model — one
  generic script address instead of per-receiver script hashes, and datum-less outputs
  become unspendable — which is precisely LIMITATIONS.md:52-53. Per the mandate: judge the
  recording, not the gap. The recording is accurate and complete.
- `extra_signatories` → `Context.Tx` signatories is recorded with its evidentiary basis
  (LIMITATIONS.md:54, :56); the helper is genuinely not vendored (verified below, class 4).

### 2. Surface legality (blocking) — PASS (F1 closed)

The file is now a single coherent register: **route register** (sections/pascard.md:13-16,
"the 12 canonical examples … These parse on today's route"), with no locked-register form
and no route-switch token. Per-clause sanction, judged by authority (A3), not by route
behaviour:

| Artifact line | Form | Sanction (verified by reading this session) |
|---|---|---|
| 1-37 | `(** … *)` provenance header, A1 fields | PAS-02 (sections/pascard.md:62-81); form witnessed FC06-port:1-4, FC05-vault:1-4 |
| 39 | `program <PascalCase>;` | PAS-01 (:31-42); FC00:1, FC01-claim:1, FC04:1, FC07:1 |
| 40 | `params Context` (single, untyped) | PAS-01; FC00:2, FC01-claim:2, FC04:2, FC05-vault:6, FC06-port:7 |
| 41 | `purpose spending` after `params` | PAS-03 (:83-96): value `spending` cited from FC07-port:3; post-`params` placement cited from FC04-port:2-3 (`params Context` / `purpose minting`) |
| 42-44 | multi-line `type … record` / `receiver: PaymentKeyHash;` / `end;` | PAS-04 (:98-107) quoting FC01-claim:3-6; field type `PaymentKeyHash` is one of the only two evidenced types (PAS-04:119-120; FC01-claim:4 identical spelling) |
| 45 | `begin` | PAS-01; FC01-claim:7 |
| 46 | `require Context.Tx.SignedBy(Datum.receiver);` | PAS-05 route-register implicit datum (:138-143, FC01-claim:8 verbatim modulo field name); PAS-07 (:182-192); PAS-08 (:204-221) |
| 47 | bare `accept`, no semicolon | PAS-07 (:184-186); FC01-claim:10 |
| 48 | `end.` | PAS-07; FC01-claim:11 |

- **No invented syntax, no dossier-only form.** PAS-15's 14-item capability-gap list
  (sections/pascard.md:347-368) checked against the file: no `unit`/`target`/`interface`/
  `implementation`, no `validator … on …`, no `data record`/`data variant`, no `reject(…)`,
  no `if/then/else`, no loop, no `function`/`procedure`/`return`, no `Option`/`Some`/`None`,
  no subrange or `list of T max N`, no `PosixTime`, no infix `and`/`or`/arithmetic, no
  `Value` op, no non-`spending`/`minting` purpose, no I/O. (My grep for those tokens hits
  only header-comment prose at lines 6, 9, 12, 17, 20, 22 — e.g. the quoted source
  signature `validator simpleTransfer(receiver: VerificationKeyHash)` inside the
  provenance narrative — never a code line.)
- **No cross-language leakage, no pseudo-import, no embedded UPLC (A7):** no `uses` clause,
  no Aiken/PlutusTx/Haskell/Scala form, no module name invented (PAS-05:147-150 — the only
  sanctioned modules are the fixture's `PlutusV3, VestingDatumV1`, correctly not used here),
  no UPLC text.
- **Register consistency (PAS-07:194-195 "pick the file's register and stay consistent"):**
  satisfied — the parenthesized locked form `require(…)` appears nowhere; the body is
  uniformly route-register.
- **Parse-gate expectation now met:** sections/pascard.md:383-384 — "Route-register
  artifacts (PAS-01 minimal shell + FC00–FC07 forms) are expected to parse." Exit 0
  reproduced.
- Register-wide clause-order survey I ran (all 13 files) confirms the artifact introduces no
  clause the register does not have, and no `params` arity the register does not have
  (see observation O2 for the one ordering nuance, non-blocking).

### 3. Idiomaticity (quality) — PASS

- Program name `CardanoFoundationTemplateSimpleTransfer`: PascalCase, expands the corpus
  slug truncation `simple-trans`, and matches the source validator name `simpleTransfer`.
  Precedent re-verified this session: `CU-005-cardano-foundation-template-auction-aike.pascard:37`
  is `program CardanoFoundationTemplateAuction;` (slug `auction-aike` → `Auction`). PAS-14
  ("derive the program name from the unit slug in PascalCase") ✓.
- Type name `SimpleTransferDatum` follows `VestingDatum` / `GiftDatum` / `VaultDatum` /
  `HashlockDatum`; lowercase field `receiver` follows `beneficiary` / `deadline` /
  `custodian`. PAS-14 ✓.
- Body idiom is FC01-claim:8-10 exactly: one `require` guard ending `;`, then bare `accept`.
  PAS-07 ✓.
- Layout: two-space indentation, one clause per line, record fields one per line — matches
  FC01-claim/FC06-port. Header comment states contract, strategy and datum ABI as PAS-02
  requires; it is longer than FC05/FC06's, but the A1 field block and the deviation
  narrative belong there (PAS-02:75-77 mandates the A1 fields in this same `(** … *)`
  form). Not a finding.
- Reading it against the canonical exemplars, the file now looks like an FC01 sibling. The
  r1 shell defect was the only idiomaticity drag and it is gone.

### 4. Honesty (blocking) — PASS (no REJECT ground; F2/F3 closed)

Every testable claim re-audited in this session; none failed:

- **"every fixture and example binds exactly one params entry, the ScriptContext"**
  (artifact header:11-14): `grep -c '^params'` over the locked fixture + all 12 FC examples
  → **1 in each of 13/13 files**; a targeted grep for a multi-entry/typed-pair `params`
  (`^params.*,.*:`) → no match. The locked fixture is `params ctx: PlutusV3.ScriptContext;`
  (:4) and FC07's is `params Context: ScriptContext of GiftDatum` (:5) — one entry, the
  ScriptContext, in both. Claim ✓.
- **"cocktail/vodka_extra_signatories … not vendored in the pinned tree"** and the exact
  pin citations `aiken.toml:19`, `aiken.lock:10` (LIMITATIONS.md:54, :56): `find` over the
  pinned tree for `*vodka*` / `*cocktail*` → **empty**. `aiken.toml`:19 = `name =
  "sidan-lab/vodka"`, :20 = `version = "0.1.23"`; `aiken.lock`:10 = `name =
  "sidan-lab/vodka"`, :11 = `version = "0.1.23"`. Both line claims exact ✓.
- **"The repo's Scalus sibling … implements a different, richer contract; CC-0029 pins only
  the Aiken file"** (LIMITATIONS.md:56): read
  `simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`:1-40 — `case class
  Parties(owner, recipient)` datum, `enum Action { Deposit(amount: Value), Withdraw(amount:
  Value) }` redeemer, rosetta-smart-contracts provenance, balance-fraction withdrawal. Indeed
  a different, richer contract ✓.
- **VERIFICATION.md pascard data is genuine:** exit code, mechanical state and diagnostic
  all reproduce byte-for-byte on my run (Part 1 / C3). No fabricated or stale gate data.
- **LIMITATIONS.md:56's round-1 narrative is accurate**, including the historical rejection
  position/code, which I reproduced from the recovered r1 bytes (42:1 `[PC-PARSE]`, exit 1),
  and it attributes the exit-0 verification to the round-1 reviewer rather than claiming a
  lane run — candid, and consistent with the lane's standing "Parse gate NOT run (lane
  prohibition)" disclosure.
- **No overstated fidelity claim:** header:20-21 calls the relocation "a recorded capability
  gap and intentional deviation, not a silent drop; no receiver key hash is invented" — and
  indeed the file contains no hash literal at all (contrast the unit's cardalog 56-zero
  placeholder and cabol `TO_BE_FILLED` token). Header:21-24 ("no validity-interval, value,
  output, or mint constraint; none is added … ignored redeemer stays unconstrained") matches
  the source and the code.
- Register wording corrected per C2; the surviving "locked PasCard surface" phrase at
  header:11 is a capability statement about the evidenced surface (verified true above), not
  a claim about which register the file is written in — see observation O3, non-blocking.

### 5. License / provenance (blocking) — PASS

Header:26-37 carries every A1 field; each re-verified against reality this session:

| Field | Value | Verification |
|---|---|---|
| unit-id | CU-029-cardano-foundation-template-simple-trans | matches directory + filename ✓ |
| corpus-row | CC-0029 | `manifest/contracts.jsonl` row read: ID `CC-0029`, "Cardano Foundation template — Simple transfer (Aiken)", canonical use "Transfer / payment", Script purpose "Spending", toolchain Aiken ✓ |
| source-repo | cardano-foundation/cardano-templates | manifest "Source collection": "Cardano Foundation cardano-templates"; Primary URL `github.com/cardano-foundation/cardano-templates/…/simple-transfer` ✓ |
| source-commit | cbc86fc5d5a25daece94666a9e6f1c48368c1c72 | pinned tree exists at that path component; source file hashes correctly ✓ |
| source-path | simple-transfer/onchain/aiken/validators/simple-transfer.ak | file exists, read in full ✓ |
| source-sha256 | 63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045 | independently computed, equal ✓ |
| license | MIT | pinned-tree root `LICENSE` head: "MIT License / Copyright (c) 2025 Cardano Foundation" ✓ |
| purpose | spending | source `spend` arm + manifest "Spending" ✓ (A9) |
| base-commit | 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f | `git cat-file -t` → `commit` ✓ |
| date | 2026-09-22 | authoring date; SOURCE.md:12 agrees ✓ |
| lane | pilot-cc-0029-pascard | ✓ |
| reviewer | queued | campaign-wide convention, see observation O1 |

SOURCE.md's pascard section (:39-43) agrees with the header on artifact path, purpose
`spending`, and lane provenance verification. **A8 clean:** MIT at repo root; the
per-project `aiken.toml`:5 `license = "Apache-2.0"` nuance (re-verified this session, and
already disclosed by the unit's karda lane at LIMITATIONS.md:47) is permissive — no
GPL/AGPL anywhere in the provenance chain, so no user decision is required.

### 6. Parse evidence (blocking) — PASS (F2 closed)

- **My reproduction** (exact command the mandate names, from the repo root): exit **0**,
  `name: CardanoFoundationTemplateSimpleTransfer / params: [Context] / body: [require; accept]`
  — quoted in full in Part 1/C3. Matches the mandate's recorded mechanical state
  ("parsed-clean, first diagnostic line: name: CardanoFoundationTemplateSimpleTransfer")
  and VERIFICATION.md:40-42.
- **A5 satisfied:** the run is recorded at the surface-baseline pin
  (VERIFICATION.md:4 `2c2700dcc…`), with command, exit code, mechanical state and
  untruncated diagnostic; the pascard diagnostic is a full parse summary, not an 80-char
  truncation.
- **Binary currency:** `_build/install/default/bin/pascard` mtime `Sep 14 08:44`;
  `git log --since='2026-09-14 08:44 +0900' -- src/pascard` → **empty**;
  `git diff --stat 2c2700dcc..HEAD -- src/pascard` → **empty**. The binary therefore
  represents the route at the campaign base commit; no staleness finding, and the exit-0
  result is attributable to the corrected artifact rather than to a moved parser.
  (Assessed via git history only — building is prohibited by the mandate.)
- **Controls on the same binary** (so the exit 0 is not an artefact of a lax parser):
  - FC01-claim → EXIT=0, `body: [require; require; accept]`
  - FC04-port → EXIT=0, `body: [require; require; accept]`
  - locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` → EXIT=1,
    `2:5: error: [PASC-E2001] syntax error near unexpected token or incomplete construct; …`
    = the documented baseline (HARNESS.md:54 and :71 both record pascard `:2:5`
    `[PASC-E2001]` exit 1) — control ✓, the route still rejects the locked register.
  - recovered r1 bytes → EXIT=1, `42:1 [PC-PARSE]` — confirms the defect was real and that
    the correction, not the environment, changed the outcome.
- **A6 is not in play:** a6_confirmed = **false** because there is no rejection. The
  artifact uses no locked-surface-only form, and the route accepts it; `accepted-pending-route`
  would be the wrong label (rubric §5 reserves it for sanctioned locked forms the pre-lock
  route cannot yet speak). Coverage: plain **accepted**.

---

## Part 3 — Non-blocking observations (no correction required; ACCEPT stands)

- **O1 — `reviewer: queued` (header:37) is a controller-owned field, now two rounds stale.**
  It is the uniform campaign convention, not a defect of this revise: I grepped every
  pascard and adabasic corpus artifact and all carry `reviewer: queued`, including ones the
  round-1 revise already touched (`CU-005-…-auction-aike.pascard:13`,
  `CU-017-…:31`, `CU-019-…:35`, `CU-032-…:38`, `CU-041-…:40`, `CU-084-…:46`,
  `CU-112-…:43`, `CU-148-…:36`, `CU-201-…:29`). Verdict attribution is recorded by the
  controller in `review-log.jsonl` (A12), and the round-1 dossier verified the value as
  correct at authoring time; round-1's C2 changed only header line 3. I did not modify the
  artifact (reviewer never fixes). **For the controller:** if the A1 `reviewer id` field is
  meant to name the final reviewer rather than the queue state, that is a campaign-wide
  header sweep, not a per-artifact finding.
- **O2 — clause order `params` → `purpose` → `type` is not witnessed verbatim in a single
  register file.** My survey of all 13 register files shows: FC00/FC01×3/FC02/FC03/FC05×3/FC06
  are `program → params → (type|const) → begin`; FC04 is `program → params → purpose minting
  → begin`; FC07 is `program → plutus v3 → purpose spending → type → params → redeemer →
  begin`. The artifact's sequence combines FC04's `params`-before-`purpose` (:2-3) with
  FC07's `purpose`-before-`type` (:3-4). This is **not** an F1-class problem: F1 was
  mechanical (the `plutus v3` token switched the parser route, making canonical-route body
  forms illegible to the parser that received them). Here no route-switch token exists, all
  three clauses belong to the same route register, each is individually sanctioned
  (PAS-01/PAS-03/PAS-04), the canonical route accepts the sequence (exit 0 reproduced), and
  the order is byte-identical to what round-1's C1-A prescribed and verified. Recorded only
  so the convention is explicit for the remaining pascard C1 sweep; PAS-01's "fixed clause
  order" (`program … params … begin … accept end.`) is satisfied.
- **O3 — header:11 "The locked PasCard surface has no evidenced script-parameter form".**
  Substantively true and verified (13/13 register files bind exactly one `params` entry, the
  ScriptContext; no parameter/apply construct appears anywhere in the fixture or the 12
  examples). The phrase uses "locked … surface" where the style guide's vocabulary is two
  *registers* (locked vs route) over one evidenced surface; with line 3 now correctly naming
  the register used, no reader can be misled about what the file is written in. Cosmetic,
  not the r1 F3 defect.

---

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256 <artifact>` → `2a16b91e…05d` = mandate's recorded revised hash ✓;
   `wc -l` → 48.
2. `git show 50f071f9d:<artifact> > /tmp/cu029-r1.pascard`; `shasum -a 256` → `e50580ea…a4`
   = round-1 dossier pin ✓; `diff -u` r1→revised → exactly two hunks (quoted in Part 1).
3. **The mandate's parse gate:** `_build/install/default/bin/pascard parse <artifact>` →
   EXIT=0, `name: CardanoFoundationTemplateSimpleTransfer` / `params: [Context]` /
   `body: [require; accept]`.
4. Controls on the same binary: FC01-claim EXIT=0; FC04-port EXIT=0; locked fixture EXIT=1
   at `2:5 [PASC-E2001]` (= HARNESS.md:54/:71 baseline); recovered r1 bytes via
   `/dev/stdin` EXIT=1 at `42:1 [PC-PARSE]`.
5. `shasum -a 256` on the corpus `.ak` → `63a45637…45` = header:31 = SOURCE.md:9 ✓; source
   read in full (14 lines).
6. Register reads: FC00, FC01-claim, FC01-port/refund, FC02, FC03, FC04, FC05-vault/claim/cancel,
   FC06-port, FC07-port, locked fixture — plus a clause-order survey (`grep -n
   '^program\|^uses\|^plutus\|^params\|^purpose\|^type\|^redeemer\|^const\|^var\|^begin'`)
   over all 13.
7. `grep -c '^params'` over all 13 register files → 1 each; multi-entry `params` grep → none
   (audits the header:11-14 claim).
8. PAS-15 forbidden-form grep over the artifact → hits only in header prose (6, 9, 12, 17,
   20, 22), no code line.
9. Style guide read: `sections/pascard.md` in full (384 lines) — registers :6-27, PAS-01
   :31-60, PAS-02 :62-81, PAS-03 :83-96, PAS-04 :98-120, PAS-05 :122-150, PAS-07 :182-202,
   PAS-08 :204-228, PAS-14 :329-345, PAS-15 :347-371, parse-gate note :375-384.
   `REVIEW-RUBRIC.md` read in full.
10. Byte-identity of the code section vs the C1-A prescription:
    `printf '<C1-A block>' | diff - <(sed -n '39,48p' <artifact>)` → no output.
11. Whitespace/encoding hygiene: `grep -nE '[[:space:]]+$'` → exit 1 (none); CR count 0;
    tab count 0; `tail -c 1 | xxd` → `0a`; non-ASCII only lines 10, 20 (em dashes, prose).
12. Binary currency: `ls -laL` (mtime Sep 14 08:44); `git log --since='2026-09-14 08:44
    +0900' --oneline -- src/pascard` → empty; `git diff --stat 2c2700dcc..HEAD -- src/pascard`
    → empty.
13. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` base → 2026-09-18; branch
    `integration/corpus-idiomatic-translation-20260917`, HEAD `1554b0791`.
14. Pinned-tree audits (read-only): `find -iname '*vodka*' -o -iname '*cocktail*'` → empty;
    `aiken.toml` :5 (`license = "Apache-2.0"`) and :15-23 (`[[dependencies]]` :18,
    `sidan-lab/vodka` :19, `0.1.23` :20); `aiken.lock` :9-12 (`sidan-lab/vodka` :10,
    `0.1.23` :11); root `LICENSE` head → "MIT License / Copyright (c) 2025 Cardano
    Foundation".
15. Corpus `manifest/contracts.jsonl` CC-0029 row (`python3 -m json.tool`) → CF template
    Simple transfer (Aiken), Transfer/payment, Spending, Aiken ✓.
16. `SimpleTransferValidator.scala`:1-40 read → `Parties(owner, recipient)` + `Deposit/Withdraw`
    enum (audits the "different, richer contract" claim).
17. Phase 8 authority greps → "signatories field 8 deeply"; `SignedBy(ctx.TxInfo` ×2,
    `require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));` at :319.
18. `HARNESS.md` :45 (A6 caveat), :54, :71 (pascard `2:5 [PASC-E2001]` exit 1 baseline).
19. CU-005 naming precedent: `grep -n '^program…'` → `CardanoFoundationTemplateAuction` (:37);
    also observed CU-005 now has `params Context` at :38 with no `plutus` line (the sibling
    C1 sweep landed — context only, that artifact is another reviewer's scope).
20. `reviewer:` convention grep across all corpus pascard/adabasic artifacts → uniformly
    `queued` (observation O1).
21. Residual-label check: `grep -n 'parse-rejected-route-prelock\|parsed-clean'
    VERIFICATION.md` → pascard section is `parsed-clean` (:41); :13/:20/:27/:34 belong to
    the other four languages.
22. Dossier writes: `mkdir -p` + `REVIEW.md` + `SHA256SUMS` (this directory only).

## Not checked / out of scope

- No `dune build`, no `make`, and no compilation past the parse gate. `pascard parse` is
  syntax-only, so **typing, lowering and UPLC behaviour of the corrected shape are NOT
  verified** — exit 0 means the named parse gate passes, nothing more. No eval was run.
- Binary staleness assessed via git history only (build prohibited by mandate).
- The vodka helper body (`key_signed`) was not read — not vendored in the pinned tree
  (verified absent); membership semantics rest on the call shape, the source's own comment,
  and the Phase 8 signatories authority, exactly as LIMITATIONS.md:54/:56 state.
- Post-migration locked-route behaviour (future route not observable); the locked fixture
  was parsed only as a baseline control.
- The four sibling-language artifacts of CU-029 (`.abas`, `.cabol`, `.clog`, `.karda`) and
  their `parse-rejected-route-prelock` rows: other reviewers' scope. Their LIMITATIONS
  sections were read only where they bear on a pascard claim (adabasic:12 inversion
  concern, karda:47 license nuance).
- CU-005 pascard parsed/grepped only as naming-precedent and C1-sweep pattern evidence.
- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) and
  `lode/language-family/locked-surface-migration-2026-09-14/` — not read, not written
  (mandate prohibition). The pre-existing dirty state of `migration-ledger.json` in
  `git status` was left untouched by me.
- No corpus code executed; the corpus tree was read and hashed only. One scratch file
  outside the repo (`/tmp/cu029-r1.pascard`, the git-recovered round-1 bytes) was written to
  enable the diff; nothing inside the repository or corpus was written except this dossier.
- Translator self-report: not present, not requested, not reconstructed.

## Dossier

- This file: `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r2/CU-029-cardano-foundation-template-simple-trans-pascard/REVIEW.md`
- `SHA256SUMS` (same directory) pins the exact bytes reviewed: revised artifact,
  SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the corpus source `.ak`, the git-recovered
  round-1 artifact bytes (proving the diff base equals the round-1 pin), and the round-1
  REVIEW.md.
- Round-1 dossier (predecessor's REVISE with corrections C1-C4):
  `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-029-cardano-foundation-template-simple-trans-pascard/REVIEW.md`
