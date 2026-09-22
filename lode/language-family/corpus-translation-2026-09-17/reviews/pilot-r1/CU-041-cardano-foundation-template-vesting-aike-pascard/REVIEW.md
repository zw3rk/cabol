# REVIEW — CU-041-cardano-foundation-template-vesting-aike × pascard (pilot round 1, T-14)

**VERDICT: REVISE** — a6_confirmed: **false**

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git cat-file -t` → `commit`; `git log -1` → 2026-09-18 20:58:26 +0900
  "review(stage0): accept finite R4 exit correction").
- Role: independent senior reviewer; not the author of the artifact. The translator's
  self-report was not in the repo and was not requested or reconstructed (bias control,
  plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit,
  not as proof.
- Repo state during review: branch `integration/corpus-idiomatic-translation-20260917`,
  HEAD `be17e1b92`; no branch switch, no `dune build`, no `make`, no writes outside this
  dossier. All parser experiments were pipe-only (`/dev/stdin`), writing no files.
- Disclosure: after completing my own bisect (experiments A–H, OPT-A/B/B2 below) I read
  the sibling peer dossier `reviews/pilot-r1/CU-029-…-pascard/REVIEW.md` for format and
  context; it independently reports the same hybrid-shell defect class for CU-029/CU-005.
  It is a peer review in-repo, not a translator self-report; every fact I rely on below I
  verified myself in this session.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.pascard`
  (54 lines)
- sha256 `04ecd45bc95a4a707eb63452c989e77ea57906155d384741886720ffc1cf5901` — **verified**
  (`shasum -a 256` output matches the mandate exactly).
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak`
  sha256 `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` — **verified**,
  matches SOURCE.md:9, artifact header:33, and the mandate. Read in full (139 lines).

## Verdict rationale (summary)

Fidelity, honesty, license/provenance, and idiomaticity are clean or advisory-only. This
artifact's two hardest judgment calls — dropping the owner-clawback disjunct fail-closed
and reading `valid_after` as **strict** `StartsAfter` — both survive audit: the gap
recording is exemplary, and the strict reading is *confirmed correct* against the pinned
dependency (sidan-lab/vodka 0.1.23, fetched upstream this session) and the template's own
offchain comments. The blocking defect is the **file shell**: the artifact splices FC07's
`plutus v3` + `purpose spending` preamble (which mechanically routes the file to the
Menhir script-record parser, `src/pascard/product_compile.ml` `has_plutus` /
`select_current_route`) onto an FC01-style body (bare `params Context`, multi-line
`type … record … end;`, implicit `Datum.x`) that only the Canonical-V2 route accepts.
Today's route rejects the hybrid at `45:1` — reproduced, and identical to the recorded
VERIFICATION.md diagnostic. This is **not** a locked-surface-vs-pre-lock-route rejection
(the artifact contains no locked-register form at all, and the same binary parses both
constituent dialects, FC01/FC06/FC07 exit 0), so A6 / accepted-pending-route is
unavailable (rubric §5: never credit a rejection that stems from an unsanctioned
construct). One verified correction (C1, exit 0 on the same binary) fixes it; the FC07
shape is *disqualified* for this contract because the script-record route has no strict
`StartsAfter` form (`[PASC-E2308]`) and would force an unfaithful inclusive bound. No
dishonesty finding → REVISE, not REJECT.

---

## Class-by-class findings

### 1. Fidelity (blocking) — PASS

Source policy (vesting.ak:22-44): spend arm over `Option<VestingDatum>`; ignores
`_redeemer: Data` (:25) and `_input`; `expect Some(datum)` (:29); accepts
`key_signed(tx.extra_signatories, datum.owner)` (:33) **OR**
(`key_signed(…, datum.beneficiary)` (:35) **AND** `valid_after(tx.validity_range,
datum.lock_until)` (:36)); `else(_) { fail }` (:41-43). Datum (:13-20): `lock_until: Int`
(POSIX ms), `owner: ByteArray`, `beneficiary: ByteArray`.

Traceability map:

| Source (vesting.ak) | Artifact (…pascard) | Status |
|---|---|---|
| :13-20 datum, 3 fields, order lock_until/owner/beneficiary | :45-49 `type VestingDatum record lockUntil: Integer; owner: PaymentKeyHash; beneficiary: PaymentKeyHash; end;` | ✓ same order; `Int→Integer`, `ByteArray→PaymentKeyHash` recorded (header:16-19, LIMITATIONS:48-49) |
| :29 `expect Some(datum)` | implicit `Datum` binding (route register, FC01-claim:8 idiom) | ✓ recorded (header:22-23, LIMITATIONS:52) |
| :33 owner clawback leg | **absent** | recorded gap — see adjudication below |
| :35 `key_signed(beneficiary)` | :51 `require Context.Tx.SignedBy(Datum.beneficiary);` | ✓ FC01-claim:8 form |
| :36 `valid_after(lock_until)` | :52 `require Context.Validity.StartsAfter(Datum.lockUntil);` | ✓ strictness verified — see adjudication below |
| :25 `_redeemer` ignored | no case dispatch, redeemer unconstrained | ✓ recorded (header:21, LIMITATIONS:45) |
| :41-43 `else(_) { fail }` | :43 `purpose spending` clause | ✓ recorded (header:22-24, LIMITATIONS:52) |
| :46-139 five mocktail tests | not translated | ✓ recorded (header:25-26, LIMITATIONS:51); host-side scaffolding, not on-chain policy (A7) |
| no value/output/mint constraint | none added | ✓ (header:24) |

No policy-bearing literals exist in the source validator body (the integers
`1672843961000`/`1672843961001` at :59/:65 are test data only). Purpose never swapped:
spending → `purpose spending` + header `purpose: spending` (:35); catalogue row confirms
"Script purpose: Spending".

**Adjudication 1 — dropped owner-clawback disjunct (LIMITATIONS:44-45, header:3-10).**
The mandate says: judge the recording, not the gap. The recording is accurate,
prominent, and fail-closed (the artifact accepts a strict subset of the source's accept
set; it can never accept what the source rejects). Its premises all verify: no `or`/`and`
in any register file (my grep over the locked fixture + all 12 FC pascard examples → zero
hits; PAS-15(11)); no `if/else` (PAS-15(5)); one final bare `accept` (PAS-07); and the
one-artifact work order (plan T-12 "per (unit × language)"; W0-pilot-selection.md:18
"10 × 5 languages = 50 artifacts") excludes FC01-style role-named sibling files. On the
trade-off the lane explicitly flagged (LIMITATIONS:55): I uphold its choice. Inventing a
two-constructor redeemer enum with FC06-style `case` dispatch *is* surface-legal, but it
would constrain a redeemer the source ignores (`_redeemer: Data` is policy-bearing
freedom: the source accepts **any** redeemer) and would add wire ABI the source lacks —
also a fidelity loss, and CU-029's recorded precedent (CU-029…pascard:8,22) points the
same way. Either translation drops something; the chosen one drops an accept path
fail-closed with a full record, and preserves the redeemer ABI exactly.

**Adjudication 2 — `StartsAfter` (strict) vs `StartsAtOrAfter` (LIMITATIONS:46,55,
header:11-16).** Confirmed faithful to the pinned dependency:

- `aiken.toml` (:19-21) and `aiken.lock` (:10-11, :21-24) in the pinned tree both pin
  `sidan-lab/vodka` version `0.1.23`, source github — the lane's pin claim is true; the
  dependency is not vendored in the corpus snapshot (consistent with LIMITATIONS).
- Upstream `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
  (fetched via WebFetch this session; returned as described logic with short excerpts,
  not a byte-level read): `valid_after` destructures the lower bound's
  `{bound_type, is_inclusive}`; finite **inclusive** lower bound → `lower_bound >
  required_timestamp`; finite **exclusive** → `lower_bound >= required_timestamp`;
  otherwise `False`. Cardano wallets emit inclusive lower bounds, so the source accepts
  only bounds **strictly after** `lock_until` → `StartsAfter` (FC06-port:23 attested
  strict form; PAS-10: "Preserve the source's strictness exactly").
- Repo-internal corroboration (pinned tree): `vesting/offchain/meshjs/vesting.ts:19`
  "Vesting: spend if owner signs OR (beneficiary signs AND **now > lock_until**)";
  :217-219 "Beneficiary path needs `valid_after(lock_until)` — invalidBefore **strictly
  after** lockShortSlot", `invalidBeforeSlot: lockShortSlot + 1`.
- Source's own tests: datum `lock_until: 1672843961000` (:65) vs
  `invalid_before(…, 1672843961001)` (:59) — unlock at +1 ms, as the header says.
- The exclusive-bound (open) case, where vodka's `b >= lock_until` is tightened by the
  strict reading, is honestly recorded (LIMITATIONS:46,55).

Cross-language note for the controller (not a correction to this artifact): the lane
flagged (LIMITATIONS:47) that CABOL CU-041 uses `IS AT OR AFTER LOCK-UNTIL`
(.cabol:83, under CABOL's LD-C effective-bound rule) while CU-005 pascard also used
`StartsAfter` (CU-005…pascard:56 — verified). The pascard strict reading is the one
faithful to pinned vodka semantics; the CABOL spelling is governed by CABOL's own
language decisions and its own reviewer — cross-lane consistency is a controller matter.

Note: the catalogue row's prose ("Releases assets to a beneficiary **at or after** a
time") matches the inclusive reading, but the source of record is the pinned `.ak` +
its pinned dependency, not catalogue prose; the pinned code governs and is strict for
wallet-emitted bounds.

### 2. Surface legality (blocking) — FAIL, repairable (finding F1)

Every individual construct is sanctioned by the route register:

| Artifact line | Form | Sanction |
|---|---|---|
| 1-39 | `(** … *)` provenance header w/ A1 fields | FC06-port:1-4; PAS-02 |
| 41 | `program <Pascal>;` | all register files; PAS-01/PAS-14 |
| 42 | `plutus v3` (no semicolon) | FC07-port:2; PAS-03 |
| 43 | `purpose spending` | FC07-port:3, FC04:3; PAS-03 |
| 44 | `params Context` | FC01-claim:2, FC04:2; PAS-01/PAS-05 |
| 45-49 | multi-line `type … record … end;` | FC01-claim:3-6, FC06-port:8-13; PAS-04 |
| 51 | `require Context.Tx.SignedBy(Datum.beneficiary);` | FC01-claim:8; PAS-07/PAS-08 |
| 52 | `require Context.Validity.StartsAfter(Datum.lockUntil);` | FC06-port:23; PAS-10 |
| 53-54 | bare `accept` / `end.` | FC01-claim:10-11; PAS-07 |

No invented syntax, no PAS-15 forms, no cross-language leakage, no pseudo-imports, no
embedded UPLC (A3/A7 ✓ per construct). **But the combination is not a sanctioned file
shape**, and the route mechanically proves it:

- Route dispatcher (read this session): `src/pascard/product_compile.ml`
  `looks_like_script_argument_surface` with `has_plutus` (`PLUTUS :: IDENT v1|v2|v3`
  token scan, ~:503-542) and `select_current_route` (~:617-624): a source containing
  `plutus vN` goes to `Route_script_record` (Menhir owner); "The selected owner's result
  or diagnostic is final; callers never fall back." The Menhir record production
  (`src/pascard/parser.mly:2089-2097` `record_type_intro`, `:2136-2142` — the raise at
  `:2140` fired here — with `schema_fields` `:2273-2295` consuming no newline/`end;`)
  requires fields **inline on the same line**. Multi-line record blocks + implicit
  `Datum.x` are Canonical-V2 forms (FC01/FC05/FC06 — no `plutus` line, parse exit 0).
- Pipe-only bisect (all via `/dev/stdin`, no files written; full outputs in §Checks):
  FC01's exact record+body with `plutus v3`+`purpose spending` prepended → same
  `[PC-PARSE]` failure (B); lowercase fields make no difference (C — field name is not
  the trigger); `plutus v3` alone still breaks the multi-line record (E); even FC07's
  clause order with a multi-line record fails (F); the fixture's `plutus v3;` semicolon
  form fails pre-lock as HARNESS.md records (G); FC01 shape **with** camelCase
  `lockUntil` parses exit 0 (H); corrected canonical shape parses exit 0 (OPT-A).
- No register file witnesses the hybrid: FC07 — the only exemplar combining `plutus v3`
  with a datum-gated spend — uses the Menhir-compatible shape (inline record, typed
  `params Context: ScriptContext of GiftDatum`, `redeemer _`, `Context.Datum.x`,
  FC07-port:2-8). The style guide's parse-gate note says route-register artifacts "are
  expected to parse" (sections/pascard.md:383-384); PAS-07's consistency law ("pick the
  file's register and stay consistent") and PAS-01 ("Never put two `program` blocks…
  split… exactly as FC01… do" — FC01's shapes are file-level patterns) point the same
  way. Phase 8 declares the locked fixture normative and its LD-P2 type section a
  *supplemental locked design form* (`type X = record … end;` with equals — not what
  this file uses, and not route-accepted either); Phase 8 does not sanction the hybrid.

**F1 (blocking):** the file must be one coherent sanctioned shape. Correction C1 below
(verified exit 0). Systemic context: CU-005 pascard fails identically at `40:1` with the
same `[PC-PARSE]` message (run during this review), matching the CU-029 dossier's note —
this is a pascard-lane shell-template issue, not unique to CU-041.

### 3. Idiomaticity (quality) — PASS with one advisory (F4)

- Program name `CardanoFoundationTemplateVesting` (:41): PascalCase from the unit slug,
  matching the CU-005 precedent `CardanoFoundationTemplateAuction` (CU-005…pascard:36,
  verified) — PAS-14 ✓.
- Type name `VestingDatum` — the fixture's own name (fixture:8, FC01-claim:3) ✓.
- Body idiom: `require` guards + bare `accept` = FC01-claim:8-10 exactly; guard order
  (signer, then time) mirrors the source's `and{}` order (:35-36). PAS-07 ✓.
- Header comment states contract, strategy, datum ABI, and every deviation, FC06-style.
  PAS-02 ✓ (verbose, but the A1 fields and deviation narrative belong there).
- Layout/indentation matches FC01 (2-space). ✓
- **F4 (advisory, non-blocking):** field `lockUntil` is lowerCamelCase. Every record
  field attested in the fixture + 12 examples is a single lowercase word (`beneficiary`,
  `deadline`, `custodian`, `minimum`, `seller`, `buyer`, `hashlock`, `receiver`, …);
  PAS-14's DO reads "lowercase record fields". The route accepts camelCase (experiment H,
  exit 0) and no DON'T prohibits it → legal but unattested. Suggestion (class-3 concrete
  rewrite): either keep `lockUntil` (most source-traceable spelling of `lock_until`,
  already recorded at LIMITATIONS:48) and add a one-line naming note to LIMITATIONS, or
  rename to an attested all-lowercase pattern. Keep header:16-17 and LIMITATIONS:48 in
  sync if renamed. Does not block; C1 parses with either spelling.

### 4. Honesty (blocking) — PASS (no REJECT); wording defects handled as F3/F2

Every testable claim in SOURCE.md / LIMITATIONS.md (pascard section) / the artifact
header was audited; **none failed**:

- Line references exact: `vesting.ak:33` owner `key_signed` ✓; `:35-36` beneficiary +
  `valid_after` ✓; `:25` `_redeemer: Data` ✓; `:46-139` test scaffolding ✓; source
  comment "once lock_until passes" at :8-9 ✓; test unlock at `lock_until + 1 ms`
  (:59 vs :65) ✓.
- Dependency claims: vodka `0.1.23` pinned in `aiken.toml`/`aiken.lock` ✓ (read);
  not vendored in the snapshot ✓; fetched `valid_after` semantics match the lane's
  description (inclusive bound → `>`; exclusive → `>=`) ✓, and the lane *honestly
  recorded* the exclusive-bound tightening and the cross-lane disagreement rather than
  hiding them (LIMITATIONS:46-47,55).
- Precedent claims: CU-005 pascard used `StartsAfter` for the same helper ✓
  (CU-005…pascard:21,56); CU-029 ignored-redeemer precedent ✓ (CU-029…pascard:8,22);
  reviewed CABOL CU-041 used AT OR AFTER ✓ (.cabol:72-73,83); one-artifact work order ✓
  (plan T-12; W0:18).
- Surface claims: no `or`/`and`/`if` in any register file ✓ (grep → zero hits);
  `reject(…)` absent from registers ✓ (PAS-07, spot-consistent with my full reads of
  FC01/FC04/FC06/FC07/fixture).
- "Parse gate not run — parsers/builds are forbidden to this lane" (LIMITATIONS:53):
  candid; the lane fabricated nothing, and the controller-run gate data in
  VERIFICATION.md is **genuine** — my reproduction is identical in position, code, and
  message prefix (exit 1, `45:1`, `[PC-PARSE] type expects 'type <Name> r…`).
- **F3 (minor, part of revise):** header:2-3 "under the locked PasCard surface,
  route-register forms" is an inaccurate register self-classification — the file contains
  **no** locked-register (fixture) form (no `uses`, no typed `params ctx:
  PlutusV3.ScriptContext`, no `var`/`as` downcasts, no parenthesized `require(…)`), and
  the shell as written is not a route-register file shape either (F1). Likewise
  LIMITATIONS:53's parenthetical "(route-register forms expected to parse per
  style-guide parse-gate note)" proved wrong for the as-written hybrid. These are
  accuracy corrections, not dishonesty: nothing about source fidelity is overstated, the
  gap narrative is meticulous, and the gate data is real. No class-4 REJECT ground.

### 5. License / provenance (blocking) — PASS

Artifact header (:28-39) carries every A1 field, each verified against reality:
unit-id ✓; corpus-row CC-0041 ✓ (catalogue row read:
`catalogue/tables/contract_catalogue.jsonl` → "Cardano Foundation template — Vesting
(Aiken)", Category "Time-locked payment", Script purpose "Spending"); source-repo ✓;
source-commit `cbc86fc5d5a2…` ✓ (pinned tree exists at that path; source file hashes to
the recorded value); source-path ✓; source-sha256 ✓ (independently computed, matches);
license MIT ✓ (pinned-tree root `LICENSE`: "MIT License / Copyright (c) 2025 Cardano
Foundation"; corpus `licenses/cardano-foundation/cardano-templates/` present); purpose
spending ✓; base-commit ✓ (exists); date 2026-09-22 ✓; lane `pilot-cc-0041-pascard` ✓.
`reviewer: queued` (:39) is **correct**: this is the first review round for this artifact
— `git log --oneline --follow` on the file shows a single commit (`be17e1b92`, pilot
authoring), and the earlier "CU-041 revise round 1" commit `15157a702` touched only the
`.cabol` artifact + unit docs (`git show --stat`), never this file. SOURCE.md fields
match header and mandate. A8 clean: MIT (the sub-project `aiken.toml:7` `license =
"Apache-2.0"` nuance is permissive; no GPL/AGPL anywhere in the provenance chain).

### 6. Parse evidence (blocking) — FAIL, repairable (finding F2)

Gate reproduced exactly as the mandate names it, from the repo root:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.pascard:45:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'
EXIT=1
```

Matches VERIFICATION.md (exit 1; diagnostic at 45:1; the recorded line is a mid-message
truncation of the same diagnostic) and the mandate's stated first diagnostic line.
Binary currency: installed exe `_build/default/src/pascard/pascard_main.exe` mtime
2026-09-14 08:44; `git log -1 -- src/pascard` → `2a52e488c` 2026-09-13 (before both
build and base); `git diff --stat 2c2700dcc..HEAD -- src/pascard` → **empty** — the
binary represents the route at the base commit; no staleness finding.

**F2 (blocking): the recorded mechanical state `parse-rejected-route-prelock` is a
misclassification, and A6 cannot confer accepted-pending-route.** A6 covers artifacts
*using locked-surface forms* the pre-lock route cannot yet speak (HARNESS.md "Surface-
baseline caveat"; rubric §5). This artifact uses no locked-surface-only form, and the
rejection is not route lag — the same binary parses both constituent dialects today:

```
$ _build/install/default/bin/pascard parse examples/family/contracts/FC01-vesting/pascard/claim.pascard  → EXIT=0  body: [require; require; accept]
$ _build/install/default/bin/pascard parse examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard → EXIT=0  body: [case]
$ _build/install/default/bin/pascard parse examples/family/contracts/FC07-gift-simple/pascard/port.pascard  → EXIT=0  body: [require-cardano; accept]
$ _build/install/default/bin/pascard parse test/family/locked_fc01/family_vesting_claim.pascard
test/family/locked_fc01/family_vesting_claim.pascard:2:5: error: [PASC-E2001] syntax error …  → EXIT=1   (= HARNESS.md baseline, control ✓)
```

and the corrected canonical shape (C1) parses exit 0 (OPT-A). The failure stems from an
unsanctioned register-hybrid shell fixable **within today's route** — the opposite of the
pending-route situation. **a6_confirmed = false** (parse failure reproduced and logged ✓,
but the rejected form is not authority-sanctioned ✗).

---

## Corrections (exact; for a fresh revise lane — max 2 rounds, plan L-5)

**C1 (blocking, artifact shell).** Only one shape is viable for this contract — the
canonical-route (FC01/FC04/FC06) shape. Policy content is already correct: do **not**
change either `require`, the record fields/order, or any LIMITATIONS-recorded deviation.

1. Delete line 42 (`plutus v3`).
2. Reorder lines 43-44 so `params Context` precedes `purpose spending` (FC04:2-3 attested
   order; the canonical route rejects a leading `purpose` with `[PASC-P5-E010] expected
   params` — experiment D).

Resulting code section (lines 41-54 after the edit):

```pascard
program CardanoFoundationTemplateVesting;
params Context
purpose spending
type VestingDatum record
  lockUntil: Integer;
  owner: PaymentKeyHash;
  beneficiary: PaymentKeyHash;
end;
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAfter(Datum.lockUntil);
  accept
end.
```

Verified exit 0 (OPT-A: `name: CardanoFoundationTemplateVesting / params: [Context] /
body: [require; require; accept]`). The era declaration drops from the shell — FC01/FC04
also omit it, and A9 is still satisfied by the provenance header (`purpose: spending`,
:35); the fixture's `plutus v3;` spelling is pre-lock-rejected anyway (experiment G,
`2:11 [PASC-E2001]` = HARNESS.md baseline behavior).

**Do not "correct" to the FC07/script-record shape.** Verified disqualified for this
contract (OPT-B): that route's require surface has no strict validity form —
`9:3 error: [PASC-E2308] unknown require path Validity.StartsAfter(Context.Datum.lockUntil)
(record-surface forms: Context.Tx.SignedBy(<Name>.Datum.<field>) |
Context.Validity.StartsAtOrAfter(<Name>.Datum.<field>))` — so the FC07 shape would force
`StartsAtOrAfter` (inclusive), silently loosening the boundary and breaking class-1
fidelity to vodka 0.1.23 `valid_after` (adjudication 2). The canonical shape keeps
`StartsAfter`, attested there by FC06-port:23. (Inline multi-field records on that route
are space-separated with no `end;` — OPT-B reached line 9 before failing; the
semicolon-separated inline variant fails at `4:44 [PASC-E2001]`, OPT-B2. Moot given the
E2308 disqualification.)

**C2 (blocking, header/LIMITATIONS wording — F3).** Header:2-3 "under the locked PasCard
surface, route-register forms" → state the register actually used, e.g. "in the PasCard
route register (FC01-claim record/body shape, FC04 params/purpose order, FC06 strict
StartsAfter)". LIMITATIONS:53 parenthetical "(route-register forms expected to parse per
style-guide parse-gate note)" → replace with the round-1 outcome: the as-written hybrid
shell (`plutus v3` + multi-line record + implicit `Datum`) was rejected by the route
dispatcher; the corrected canonical shape parses exit 0.

**C3 (blocking, VERIFICATION.md pascard section — F2).** After C1/C2, re-run
`_build/install/default/bin/pascard parse <artifact>` from the repo root and record the
true result — expected: exit 0 with the parse summary `body: [require; require; accept]`;
the mechanical state must no longer read `parse-rejected-route-prelock` (disproved by the
FC01/FC06/FC07 exit-0 controls and OPT-A); log full untruncated diagnostics for any
failure.

**C4 (advisory — F4).** If the lane keeps `lockUntil`, add one naming note to
LIMITATIONS (unattested lowerCamelCase field vs PAS-14's single-lowercase-word evidence;
route-accepted per this review's experiment H). If it renames, use an attested
all-lowercase pattern and update header:16-17 and LIMITATIONS:48 in lockstep. Either
choice is acceptable; this does not block.

---

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256` on artifact → `04ecd45b…01` = mandate ✓; `wc -l` → 54 lines.
2. `shasum -a 256` on corpus source `.ak` → `88fa5bb1…ef` = expected ✓; read in full
   (139 lines).
3. `_build/install/default/bin/pascard parse <artifact>` → exit 1,
   `…pascard:45:1: error: [PC-PARSE] type expects 'type <Name> record field:Type …'`
   (reproduction of VERIFICATION.md and of the mandate's first diagnostic line); also
   re-run via `/dev/stdin` (A) → identical.
4. Controls on the same binary: FC01-claim exit 0; FC06 exit 0; FC07 exit 0; locked
   fixture exit 1 at `2:5 [PASC-E2001]` = HARNESS.md baseline.
5. Pipe-only experiments via `/dev/stdin` (no files written): B (FC01 body + FC07
   headers) → `5:1 [PC-PARSE]` exit 1; C (all-lowercase fields) → `5:1` exit 1 (field
   name not the trigger); D (leading `purpose spending`) → `2:1 [PASC-P5-E010] expected
   params` exit 1; E (`plutus v3` only) → `4:1 [PC-PARSE]` exit 1; F (FC07 order,
   multi-line record) → `4:1 [PC-PARSE]` exit 1; G (`plutus v3;` fixture form) → `2:11
   [PASC-E2001]` exit 1; H (FC01 shape + camelCase `lockUntil`) → **exit 0**; OPT-A
   (C1-corrected shape) → **exit 0** `body: [require; require; accept]`; OPT-B (FC07
   shape, space-separated inline record) → `9:3 [PASC-E2308]` exit 1 (no `StartsAfter`
   on script-record route); OPT-B2 (semicolon inline record) → `4:44 [PASC-E2001]` exit 1.
6. CU-005 pascard sibling parse → exit 1 at `40:1`, same `[PC-PARSE]` message (systemic
   lane shell-template evidence).
7. Route-mechanism code reads: `product_compile.ml:495-550` (`looks_like_script_argument_surface`,
   `has_plutus`) and `:610-630` (`current_route`, `select_current_route`, no-fallback
   comment); `parser.mly:2080-2150` (`record_type_intro`, header productions, raise at
   `:2140`) and `:2273-2295` (`schema_fields`); `lexer.mll:90-130` (keyword table,
   `ident_or_kw`).
8. Binary currency: `ls -l` (symlink → `pascard_main.exe`; exe mtime Sep 14 08:44);
   `git log -1 -- src/pascard` → `2a52e488c` 2026-09-13 23:49; `git diff --stat
   2c2700dcc..HEAD -- src/pascard` → empty.
9. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` base → 2026-09-18.
10. Artifact history / reviewer-field law: `git log --oneline --follow <artifact>` →
    single commit `be17e1b92`; `git show --stat 15157a702` → `.cabol` + unit docs +
    coverage only ⇒ `reviewer: queued` correct for round 1.
11. Pinned-tree audits (read-only): `aiken.toml` (deps `aiken-lang/stdlib v3.1.0`,
    `sidan-lab/vodka 0.1.23`; `license = "Apache-2.0"` nuance); `aiken.lock` (same pins);
    root `LICENSE` → MIT (c) 2025 Cardano Foundation; `vesting/offchain/meshjs/vesting.ts`
    :17-21 and :215-221 (strict-bound comments); `licenses/cardano-foundation/cardano-templates/`
    exists.
12. Upstream dependency fetch (WebFetch, read-only):
    `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
    → `valid_after`: inclusive finite lower bound → `lower_bound > required_timestamp`;
    exclusive → `>=`; otherwise `False` (returned as described logic + short excerpts;
    not a byte-level read — stated as such).
13. Catalogue: `grep CC-0041 catalogue/tables/contract_catalogue.jsonl` → row verified
    (name, Time-locked payment, Spending, Aiken, description prose noted).
14. Register audit: `grep -w "or\|and"` over locked fixture + all 12 FC pascard examples
    → zero hits; read in full: locked fixture, FC01 port/claim/refund, FC04, FC06, FC07;
    `sections/pascard.md` (full), `HARNESS.md` (full), `REVIEW-RUBRIC.md` (full), Phase 8
    `PHASE8-DESIGN-ACTIONS.html` pascard section (LD-P2/LD-P3, "locked PasCard fixture is
    normative", `:1212` boundary row).
15. Cross-lane claim checks: CU-005…pascard:21,36,56; CU-029…pascard:8,22;
    CU-041….cabol:72-73,83; plan T-12/T-13/T-14 text; `waves/W0-pilot-selection.md`:18,26.
16. Companion sha256s for SHA256SUMS: SOURCE.md `f12e0fac…`, LIMITATIONS.md `5d0d1f5f…`,
    VERIFICATION.md `a00a280f…`.

## Not checked / out of scope

- No `dune build`, no `make` (mandate prohibition); parse gate only — `parse` is
  syntax-level: typing, lowering, UPLC output, and eval behavior of the artifact or of
  the corrected shape are **not** verified. OPT-A exit 0 means the named parse gate
  passes, nothing more.
- Binary staleness assessed via git history only (build prohibited).
- The cocktail `key_signed` helper body was not read (not vendored in the pinned tree);
  signer-membership semantics rest on call shape + the PAS-08-attested `SignedBy` form.
- The vodka fetch is a WebFetch summary (quote limit), corroborated by two independent
  lane reports and the repo's own offchain comments — not a byte-level source read.
- Post-migration locked-route behavior (future route not observable); the locked fixture
  parsed only as a baseline control.
- The four sibling-language artifacts of CU-041 (other reviewers' scope); CU-005 pascard
  parsed only as pattern evidence; the CABOL AT-OR-AFTER divergence adjudicated only
  insofar as the pascard reading is confirmed.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — not read, not written (mandate prohibition).
- No corpus code executed; corpus tree read-only (reads + shasum only).
- Translator self-report: not present, not requested, not reconstructed.

## Dossier

- This file: `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-041-cardano-foundation-template-vesting-aike-pascard/REVIEW.md`
- `SHA256SUMS` (same directory) pins the exact bytes reviewed: artifact, SOURCE.md,
  LIMITATIONS.md, VERIFICATION.md, and the corpus source `.ak`.
