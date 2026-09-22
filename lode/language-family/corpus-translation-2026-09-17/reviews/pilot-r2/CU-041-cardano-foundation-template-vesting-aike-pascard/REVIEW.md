# RE-REVIEW (round 2, final) — CU-041-cardano-foundation-template-vesting-aike × pascard

**VERDICT: ACCEPT** — a6_confirmed: **false** (not applicable: the gate is clean) ·
parse_clean_confirmed: **true** · coverage to record: plain **`accepted`** (not
`accepted-pending-route`).

All four round-1 corrections (C1–C3 blocking, C4 advisory) are applied; C1 and C2 are
applied **verbatim** as prescribed. All six rubric classes pass on the revised bytes. No
blocking finding, no honesty finding, nothing that would justify a last-round REVISE. Three
non-blocking observations are recorded below (F-R2-1…F-R2-3); none requires an edit.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-23. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present this session: `git cat-file -t` → `commit`).
- Round: pilot **RE-REVIEW round 2** (plan L-5: revise round 1 of ≤ 2 already spent) — this
  is the final round for this artifact.
- Role: independent senior reviewer, not the author. The translator's self-report was not
  available, was not requested, and was not reconstructed (rubric §3 bias control).
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as **claims**; none was credited
  as proof. I read the round-1 dossier as the correction list (my mandate names it), but
  every fact it asserts that my verdict rests on I re-derived myself this session — the
  vodka dependency semantics (re-fetched upstream), the register exemplars (re-read), the
  script-route strictness disqualification (re-run pipe-only), the parse gate (re-run), and
  the corpus/provenance facts (re-hashed and re-read).
- Repo state: branch `integration/corpus-idiomatic-translation-20260917`, HEAD `1554b0791`;
  no branch switch, no `dune build`, no `make`, no writes outside this dossier. Parser
  experiments were pipe-only (`/dev/stdin`), writing no files. No corpus code executed; the
  corpus tree was read/hashed only.

## Artifact under review (revised bytes)

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.pascard`
  — 54 lines, sha256 `d7dda8f01f7ff4cba9fa75a157751ce7b2b106ae8d88d2e40b69375de3ab6b50`
  — **matches the mandate's recorded sha256 exactly** (`shasum -a 256`).
- Pre-revise bytes (round-1's object) recovered from git: `git show be17e1b92:<artifact> |
  shasum -a 256` → `04ecd45bc95a4a707eb63452c989e77ea57906155d384741886720ffc1cf5901`,
  identical to the round-1 dossier's `SHA256SUMS` pin ⇒ the diff I audit is exactly the
  revise, nothing else moved.
- File history: `git log --oneline -- <artifact>` → `2a316f449` (pilot revise round 1) and
  `be17e1b92` (pilot authoring) only.
- Corpus source of record (read in full, 139 lines):
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak`
  sha256 `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` — **verified**,
  equal to header:34, SOURCE.md:9, and the corpus manifest row
  (`manifest/contract-files.jsonl:3857`, `file_id CF-0003857`, `commit_sha
  cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `source_path vesting/onchain/aiken/validators/vesting.ak`,
  same sha256). Pin corroborated by `manifest/pins.lock.json:195-203` (GH-0018, same
  commit_sha, same snapshot_path).

---

## Part 1 — Round-1 corrections, verified one by one

Round-1 dossier: `reviews/pilot-r1/CU-041-…-pascard/REVIEW.md` (sha256
`0cd1c1acfcf1f2765d98845cc6aeb8671da665d8710f8e388b96634e54e2af1f`), read in full.

### C1 (blocking — artifact shell) — **APPLIED VERBATIM**

Prescribed: delete `plutus v3`; reorder so `params Context` precedes `purpose spending`;
change **neither** `require`, nor the record fields/order, nor any recorded deviation.

`git diff be17e1b92..HEAD -- <artifact>` (whole diff, both hunks):

```
@@ -1,6 +1,7 @@            ← header register wording (C2)
@@ -39,9 +40,8 @@
 program CardanoFoundationTemplateVesting;
-plutus v3
-purpose spending
 params Context
+purpose spending
 type VestingDatum record
```

The code section (artifact:42-54) is byte-identical to C1's prescribed block, line for
line: `program CardanoFoundationTemplateVesting;` / `params Context` / `purpose spending` /
`type VestingDatum record` + `lockUntil: Integer;` `owner: PaymentKeyHash;`
`beneficiary: PaymentKeyHash;` + `end;` / `begin` / the two unchanged `require` lines /
bare `accept` / `end.`. The diff touches nothing else — policy content, field order, and
the whole deviation narrative are preserved as C1 demanded.

The correction is also the *right* one, re-derived independently this session:

- The canonical route accepts it: my own gate run → exit 0 (Part 2, class 6).
- The FC07/script-record alternative is genuinely disqualified for this contract — I
  re-ran round-1's OPT-B pipe-only rather than trusting it:
  `printf … | _build/install/default/bin/pascard parse /dev/stdin` with the script-record
  shell and `require Context.Validity.StartsAfter(Context.Datum.lockUntil);` →
  `/dev/stdin:9:3: error: [PASC-E2308] unknown require path
  Validity.StartsAfter(Context.Datum.lockUntil) (record-surface forms:
  Context.Tx.SignedBy(<Name>.Datum.<field>) | Context.Validity.StartsAtOrAfter(<Name>.Datum.<field>))`,
  exit 1; the same shell with `StartsAtOrAfter` → exit 0. So that route can only spell the
  bound **inclusively**, which would have broken class-1 fidelity to vodka 0.1.23 (see
  adjudication below). Keeping `StartsAfter` on the canonical route — where FC06-port:23
  attests it — is the only faithful option. C1's reasoning holds.

### C2 (blocking — header/LIMITATIONS register wording, round-1 F3) — **APPLIED**

- Header:2-4 now reads "…(Cardano Foundation Aiken template, spend validator) **in the
  PasCard route register (FC01-claim record/body shape, FC04 params/purpose order, FC06
  strict StartsAfter)**" — the wording C1's companion correction C2 prescribed. The
  inaccurate "under the locked PasCard surface, route-register forms" is gone. The
  self-classification is now **true**: the file contains no locked-register form (no `uses`,
  no `plutus v3;`, no typed `params ctx: PlutusV3.ScriptContext`, no `var`/`as` downcasts,
  no parenthesized `require(…)`) — verified by reading all 54 lines and by grepping the code
  section for those tokens (zero hits).
- LIMITATIONS.md pascard bullet (now :55) replaced the disproved parenthetical
  "(route-register forms expected to parse per style-guide parse-gate note)" with the
  round-1 outcome, accurately: hybrid shell "rejected by the route dispatcher (45:1,
  [PC-PARSE])"; corrected canonical shape "parses exit 0 (`body: [require; require;
  accept]`)". Both halves match my own evidence (round-1 dossier §Checks item 3 for the
  45:1 diagnostic; my exit-0 run for the corrected shape).
- `git diff be17e1b92..HEAD -- LIMITATIONS.md` on the pascard section shows **exactly two**
  changes: this bullet (C2) and the added camelCase note (C4). No pascard claim was
  weakened, deleted, or quietly reworded. (The karda-section changes in the same diff are
  another lane's scope and were not assessed.)

### C3 (blocking — VERIFICATION.md pascard section, round-1 F2) — **APPLIED, and genuine**

VERIFICATION.md (regenerated, header:3 "date: 2026-09-23 (regenerated after pilot revise
round 1)"), pascard section :37-42:

```
- command: `dune exec pascard -- parse <artifact>` (executed via _build/install/default/bin/pascard)
- exit: 0
- mechanical state: parsed-clean
- diagnostic: name: CardanoFoundationTemplateVesting | params: [Context] | body: [require; require; accept]
```

`parse-rejected-route-prelock` is gone from the pascard section, as C3 required. I
reproduced the gate myself from the repo root and the record is **byte-faithful**: same
exit 0, same three summary lines (Part 2, class 6). The invocation named is the one
HARNESS.md:22 documents for PasCard. No fabricated data.

### C4 (advisory — round-1 F4, `lockUntil` spelling) — **APPLIED (keep + record branch)**

The lane kept `lockUntil` (header:16-17 unchanged) and added LIMITATIONS.md:50:
"lockUntil field spelling is lowerCamelCase — unattested on this surface (PAS-14's
record-field evidence is single lowercase words, e.g. beneficiary/deadline/custodian); kept
as the most source-traceable spelling of `lock_until`; route-accepted per round-1 review
experiment H…". That is one of the two options C4 explicitly allowed ("Either choice is
acceptable; this does not block"), and its factual content checks out: PAS-14's DO list
(sections/pascard.md:333-335) cites only single-lowercase-word fields; the route accepts
camelCase — my own exit-0 parse of an artifact *containing* `lockUntil` is direct evidence,
stronger than the cited experiment H. Advisory closed; see F-R2-2.

---

## Part 2 — The six rubric classes, re-scored on the revised bytes

### 1. Fidelity (blocking) — **PASS**

Source policy re-read in full (vesting.ak): spend arm :22-39 over `Option<VestingDatum>`;
`_redeemer: Data` ignored :25; `_input` ignored :26; `expect Some(datum) = datum_opt` :29;
`or { key_signed(tx.extra_signatories, datum.owner) :33 , and { key_signed(…,
datum.beneficiary) :35 , valid_after(tx.validity_range, datum.lock_until) :36 } }` :32-38;
`else(_) { fail }` :41-43. Datum :13-20 — `lock_until: Int` (POSIX ms, comment :14-16),
`owner: ByteArray` :18, `beneficiary: ByteArray` :19. Tests :46-139 (five `test` blocks at
:71, :85, :99, :113, :127).

| Source | Revised artifact | Status |
|---|---|---|
| :13-20 datum, order lock_until/owner/beneficiary | :45-49 `type VestingDatum record lockUntil: Integer; owner: PaymentKeyHash; beneficiary: PaymentKeyHash; end;` | ✓ same three fields, same order; `Int→Integer`, `ByteArray→PaymentKeyHash` recorded (header:16-19, LIMITATIONS:49,51) |
| :29 `expect Some(datum)` | implicit route-register `Datum` binding (PAS-05 DO, FC01-claim:8) | ✓ recorded (header:22-24, LIMITATIONS:54) |
| :33 owner clawback leg | absent | recorded, fail-closed — adjudication below |
| :35 `key_signed(beneficiary)` | :51 `require Context.Tx.SignedBy(Datum.beneficiary);` | ✓ FC01-claim:8 form |
| :36 `valid_after(lock_until)` | :52 `require Context.Validity.StartsAfter(Datum.lockUntil);` | ✓ strictness re-verified below |
| :25 `_redeemer` ignored | no `case` dispatch, redeemer unconstrained | ✓ recorded (header:22, LIMITATIONS:46) |
| :41-43 `else(_) { fail }` | :44 `purpose spending` | ✓ recorded (header:23-24, LIMITATIONS:54) |
| :46-139 five mocktail tests | not translated | ✓ recorded (header:26-27, LIMITATIONS:53); host-side scaffolding, not on-chain policy (A7) |
| no value/output/mint constraint | none added | ✓ header:25 |

No policy-bearing literal exists in the validator body (the integers `1672843961001` :59 and
`1672843961000` :65 are test data only). Purpose never swapped (A9): source is a `spend`
validator → `purpose spending` :44 + header `purpose: spending` :36; catalogue row
(`grep CC-0041 catalogue/tables/contract_catalogue.jsonl`) says "Script purpose":
"Spending". The revise did not touch either `require`, the record, or any deviation.

**Adjudication A — dropped owner-clawback disjunct (LIMITATIONS:45, header:1-11).** I uphold
round-1's ruling, on my own evidence. The recording is accurate, prominent (first header
sentence and first LIMITATIONS pascard bullet) and **fail-closed**: the artifact's accept set
is a strict subset of the source's, so it can never accept what the source rejects. Its
stated premises all verify this session: `grep -rn -w -E "or|and|if"` over the locked fixture
+ all 12 FC pascard examples → **zero hits** (so no disjunction/conjunction/conditional
exists to keep both legs — PAS-15(11), PAS-15(5)); `grep -rn "reject"` over the same set →
**zero hits** (PAS-07 DON'T); one final bare `accept` (PAS-07, artifact:53); and the
one-artifact work order — plan line 372 "T-12 Dispatch **per (unit × language)** worker
lanes" and `waves/W0-pilot-selection.md:18` "Stage 1: 10 × 5 languages = 50 artifacts" —
excludes FC01-style role-named sibling files that could carry the clawback leg. The
alternative (invent an `OwnerReclaim/BeneficiaryClaim` enum + `case`) is surface-legal but
worse: it constrains a redeemer the source deliberately ignores (`_redeemer: Data` :25 is
policy-bearing freedom — the source accepts *any* redeemer) and adds wire ABI the source
lacks; CU-029's pascard artifact records the same choice ("The ignored redeemer stays
unconstrained (no case dispatch)", CU-029…pascard:23-24 — verified). Both readings drop
something; the chosen one drops an accept path fail-closed with a full record and preserves
the redeemer ABI exactly. Not a class-1 break.

**Adjudication B — `StartsAfter` (strict), re-verified from the pinned dependency.**
`aiken.toml:18-21` and `aiken.lock:9-12,20-24` in the pinned tree both pin `sidan-lab/vodka`
version `0.1.23`, source github (the dependency is not vendored in the snapshot — the lane
says so). I re-fetched
`raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
this session (WebFetch): `valid_after` destructures the lower bound's `{bound_type,
is_inclusive}`; **finite + inclusive → `lower_bound > required_timestamp`** (strict);
finite + exclusive → `lower_bound >= required_timestamp`; otherwise `False`. Wallet-emitted
lower bounds are inclusive, so the source accepts only a bound **strictly after**
`lock_until` ⇒ `StartsAfter` is the faithful spelling (PAS-10: "Preserve the source's
strictness exactly"; the strict route-register form is attested at FC06-port:23). Corroboration
in the pinned tree, re-read myself: `vesting/offchain/meshjs/vesting.ts:19` "Vesting: spend
if owner signs OR (beneficiary signs AND **now > lock_until**)"; :217 "Beneficiary path needs
`valid_after(lock_until)` — invalidBefore **strictly after** lockShortSlot"; :219
`invalidBeforeSlot: lockShortSlot + 1`. Source tests: `lock_until: 1672843961000` (:65) vs
`invalid_before(…, 1672843961001)` (:59) — unlock at +1 ms, exactly as header:15-16 says.
The one case where the strict reading tightens the source (an exclusive/open lower bound,
where vodka gives `>=`) is honestly recorded (LIMITATIONS:47,57) rather than hidden. The
header's quote "once lock_until passes" matches source comment :8-9.

Cross-lane note for the controller (not a correction to this artifact): the pascard strict
reading is confirmed correct against the pinned dependency, while the reviewed CABOL CU-041
spells the bound inclusively (`IS AT OR AFTER LOCK-UNTIL`, .cabol:83, under CABOL's LD-C
effective-bound rule — verified) and the catalogue's prose says "Releases assets to a
beneficiary **at or after** a time". Pinned code governs over catalogue prose; CABOL's
spelling is its own reviewer's matter. Cross-language consistency belongs to T-17.

### 2. Surface legality (blocking) — **PASS** (round-1 F1 resolved)

Every construct is route-register attested, and the file is now **one coherent register**
(PAS-07's consistency law; the golden law at sections/pascard.md:24-27):

| Artifact line | Form | Sanction (re-read this session) |
|---|---|---|
| 1-40 | `(** … *)` provenance header carrying the A1 fields | PAS-02 (:62-81); FC06-port:1-4, FC05-vault:1-3 |
| 42 | `program <Pascal>;` | PAS-01 (:31-52); every register file |
| 43 | `params Context` | FC01-claim:2, FC04:2, FC00:2; PAS-01/PAS-05 |
| 44 | `purpose spending` | FC07-port:3; PAS-03 (:83-96) |
| 43→44 order | `params` before `purpose` | FC04:2-3 (only route-register file with both) |
| 45-49 | multi-line `type … record … end;`, fields `PaymentKeyHash`/`Integer` only | PAS-04 (:98-120); FC01-claim:3-6, FC05-vault:7-12, FC06-port:8-13 |
| 50,53,54 | `begin` … bare `accept` … `end.` | PAS-07 (:182-202); FC01-claim:7,10,11 |
| 51 | `require Context.Tx.SignedBy(Datum.beneficiary);` | PAS-08 (:204-228); FC01-claim:8 |
| 52 | `require Context.Validity.StartsAfter(Datum.lockUntil);` | PAS-10 (:249-273); FC06-port:23 |

A3/A7 clean: no invented syntax, no PAS-15 form (no `or`/`and`/`if`/loops/`reject`/
`PosixTime`/`Option`/arithmetic — I grepped the code section :42-54 for all of them: zero
hits; the only keyword matches in the file are inside the prose header, e.g. "OR", "and",
"PosixTime type on this surface", "expect Some(datum)"), no cross-language leakage, no
pseudo-imports (no `uses` at all), no embedded UPLC, no foreign entry point.

Route behaviour corroborates sanction rather than substituting for it: exit 0 **with a
complete, correct summary** (`params: [Context]`, `body: [require; require; accept]`), and
the `purpose` clause is *carried*, not dropped — `src/pascard/ast.ml:285-286` gives the v2
program a `purpose : … option` field (`None → Spending at compile`),
`src/pascard/canonical_v2.ml:1450-1461` treats `Some Spending` and `None` identically for
route selection, and `:1477-1481` + `:1500` admit `Spending` through the canonical
Spending-only gate (`PASC-P5-E013`). So `purpose spending` is coherent on this route and
matches the source's spend arm. (Code reading only — no build, no compile run.)

Controls on the same binary, re-run this session (all as recorded in HARNESS.md / round 1):
locked fixture → exit 1 at `2:5 [PASC-E2001]` (= HARNESS.md:54,71 baseline, confirming the
binary is the pre-lock route and that this artifact is *not* a locked-register file);
FC01-claim → exit 0; FC04 (params+purpose, no `plutus` line) → exit 0; FC06 (strict
`StartsAfter`) → exit 0; FC07 (script-record route) → exit 0.

See F-R2-3 for the one composition nuance (no single register file attests `params` +
`purpose` + a multi-line record block together). It is non-blocking: each clause and each
pairwise order is attested, and the route parses the composition completely.

### 3. Idiomaticity (quality) — **PASS**

- Program name `CardanoFoundationTemplateVesting` (:42) — PascalCase derived from the unit
  slug, per PAS-14 (:339-340); matches the CU-005 precedent
  `CardanoFoundationTemplateAuction`.
- Type name `VestingDatum` — the source's own type name (vesting.ak:13) and the fixture's
  (fixture:8, FC01-claim:3).
- Body idiom is FC01-claim:8-10 exactly: two `require` guards, one condition per line, each
  `;`-terminated, then bare `accept` with no semicolon; guard order (signer, then time)
  mirrors the source's `and{}` order (:35 then :36).
- 2-space indentation and clause layout match FC01/FC05/FC06; header comment follows the
  FC05/FC06 pattern (contract, strategy, datum ABI, deviations) that PAS-02 requires.
- Naming nit (F-R2-2, advisory, closed): `lockUntil` is lowerCamelCase where every attested
  record field is a single lowercase word. Not prohibited (PAS-14's DON'T list bans
  snake_case/kebab-case, Hungarian prefixes, `0x`/bech32 literals, untyped consts — none
  apply), route-accepted, source-traceable, and now recorded in LIMITATIONS:50 as C4
  prescribed. Round-1 explicitly allowed either choice; re-litigating it in the final round
  would contradict that ruling, and it is not a defect worth a terminal REVISE.

### 4. Honesty (blocking) — **PASS** (no REJECT ground; round-1 F3 resolved)

Every testable claim in the artifact header, SOURCE.md, and the pascard section of
LIMITATIONS.md was audited against reality; **none failed**:

- Source line references: `vesting.ak:33` owner `key_signed` ✓; `:35-36` beneficiary +
  `valid_after` ✓; `:25` `_redeemer: Data` ✓; `:26` `_input` ✓; `:29` `expect Some` ✓;
  `:41-43` `else(_) { fail }` ✓; `:46-139` tests / five blocks ✓; `:59` vs `:65` +1 ms ✓;
  comment "once lock_until passes" :8-9 ✓; POSIX-ms datum comment :14-16 ✓.
- Dependency claims: vodka `0.1.23` pinned in `aiken.toml:18-21` and `aiken.lock:9-12,20-24`
  ✓; not vendored in the snapshot ✓; the described `valid_after` semantics match the
  upstream 0.1.23 source I re-fetched ✓; the open-bound tightening is disclosed
  (LIMITATIONS:47,57) ✓.
- Surface claims: no `or`/`and`/`if` in fixture + 12 examples ✓ (my grep, zero hits);
  no `reject` ✓ (my grep, zero hits); PAS-15(10) `PosixTime` unavailable ✓ (style guide
  :364); PAS-15(11)/PAS-15(5)/PAS-07 citations all point at the rules they claim ✓ (style
  guide :365, :359, :182-202).
- Precedent claims: CU-005 pascard used `StartsAfter` for the same helper ✓
  (CU-005…pascard:55); reviewed CABOL CU-041 used AT OR AFTER ✓ (.cabol:72-73,83); CU-029
  ignored-redeemer precedent ✓ (CU-029…pascard:23-24); one-artifact work order ✓ (plan:372;
  W0-pilot-selection.md:18).
- Register self-classification (header:2-4) is now accurate ✓ — the file is route-register
  only, and each cited exemplar really does attest what the header says it attests
  (FC01-claim record/body, FC04 params/purpose order, FC06 strict `StartsAfter`).
- LIMITATIONS:55's account of the round-1 outcome is accurate ✓ (45:1 `[PC-PARSE]` per the
  round-1 dossier's own reproduction; exit 0 for the corrected shape per my run).
- VERIFICATION.md pascard data is **genuine** ✓ — identical to my independent run in exit
  code and every summary token. The earlier misclassification
  (`parse-rejected-route-prelock`, round-1 F2) is corrected, not papered over: the file now
  states `parsed-clean`, which is the truth.
- `reviewer: queued` (header:40) is correct and is the uniform campaign convention — all ten
  pilot pascard artifacts carry it (`grep -rn "reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard`),
  i.e. revisers do not self-record a reviewer (cf. this unit's karda LIMITATIONS:39 "no
  self-acceptance"); the controller fills it when recording the verdict (A11/A12). No
  self-acceptance anywhere in the pascard material.

### 5. License / provenance (blocking) — **PASS**

Header :29-40 carries every A1 field required by PAS-02 (:75-77), each verified:
unit-id `CU-041-cardano-foundation-template-vesting-aike` ✓ (directory + SOURCE.md:35);
corpus-row `CC-0041` ✓ (catalogue row read: "Cardano Foundation template — Vesting (Aiken)",
Category "Time-locked payment", Script purpose "Spending", Aiken); source-repo
`cardano-foundation/cardano-templates` ✓ (manifest `repository_url`); source-commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (manifest:3857 + pins.lock:198); source-path
`vesting/onchain/aiken/validators/vesting.ak` ✓ (file exists at that path in the pinned
snapshot); source-sha256 ✓ (independently computed, matches header/manifest/SOURCE.md);
license `MIT` ✓ (pinned-tree root `LICENSE`: "MIT License / Copyright (c) 2025 Cardano
Foundation"; corpus record
`licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` — same MIT text);
purpose `spending` ✓; base-commit `2c2700dcc…` ✓ (`git cat-file -t` → `commit`); date
`2026-09-22` ✓ (authoring date; the revise kept it, which is right — the artifact's
translation date did not change, only the shell); lane `pilot-cc-0041-pascard` ✓; reviewer
`queued` ✓ (class 4).

A8 hygiene: MIT throughout the provenance chain. The sub-project `aiken.toml:5`
`license = "Apache-2.0"` is a permissive nuance, recorded by round-1 and re-read by me;
`grep -ril "GPL\|AGPL"` over `vesting/onchain` (the chain this artifact derives from) →
**zero hits**. (Hits elsewhere in `vesting/offchain/meshjs/` are false positives:
`vesting.ts:154` `.spendingPlutusScriptV3()` case-insensitively contains "gpl", and
`deno.lock` integrity base64 strings. No GPL/AGPL obligation attaches.) SOURCE.md fields
match the header and the mandate.

### 6. Parse evidence (blocking) — **PASS** (round-1 F2 resolved)

Gate reproduced exactly as the mandate names it, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.pascard
name: CardanoFoundationTemplateVesting
params: [Context]
body: [require; require; accept]
EXIT=0
```

This matches the mandate's recorded mechanical state ("parsed-clean", first diagnostic line
`name: CardanoFoundationTemplateVesting`) and VERIFICATION.md:39-42 exactly. **parse_clean_
confirmed = true.** A5 satisfied: parse run, exit code recorded, at the baseline pin.

**a6_confirmed = false — correctly.** A6 (rubric §5; HARNESS.md:45-62) is the *nonzero*-exit
path: it confers `accepted-pending-route` only when a sanctioned locked-surface form is
rejected by the pre-lock route. Here the exit is 0, so there is nothing for A6 to confer,
and the artifact must not be booked as pending-route. Per the mandate's step 3 I judged A3
by sanction, not by route behaviour: every form in the file is route-register attested
(class 2 table), so the clean exit is legitimate rather than the product of a weakened
artifact — nothing was softened to please the pre-lock route (the strict `StartsAfter` and
the recorded clawback gap both survived the revise untouched, and the locked fixture still
fails on this very binary, confirming the route was not satisfied by downgrading).
Coverage: plain **`accepted`**.

Binary currency (no staleness finding): `_build/install/default/bin/pascard` → symlink to
`_build/default/src/pascard/pascard_main.exe`, exe mtime 2026-09-14 08:44;
`git log -1 -- src/pascard` → `2a52e488c` 2026-09-13 23:49;
`git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/pascard` → **empty**.
The binary therefore represents the route at the campaign base commit.

---

## Findings (all non-blocking; no correction required)

- **F-R2-1 (nit, honesty-adjacent, non-blocking).** LIMITATIONS.md:55 ends with "—
  controller to re-verify on the corrected artifact", which is now stale: the controller
  already did (VERIFICATION.md regenerated 2026-09-23, exit 0), and I re-verified it
  independently. Evidence: file mtimes LIMITATIONS.md `2026-09-23 06:07:41` vs
  VERIFICATION.md `2026-09-23 06:07:43` (written two seconds apart), plus my exit-0 run.
  A leftover instruction, not a false claim — no edit demanded in the final round.
- **F-R2-2 (advisory, carried from round-1 F4, closed).** Record field `lockUntil`
  (artifact:46) is lowerCamelCase; every field attested in the locked fixture and the 12 FC
  examples is a single lowercase word (`beneficiary`, `deadline`, `custodian`, `minimum`,
  `seller`, `buyer`, `hashlock`), and PAS-14's DO reads "lowercase record fields"
  (sections/pascard.md:333-335). Legal (no DON'T applies), route-accepted (my exit-0 parse
  of this artifact), source-traceable, and recorded per C4 at LIMITATIONS:50. If the style
  guide v1.1 (T-16) wants a single spelling rule for multi-word source fields, that is a
  guide decision, not an artifact defect.
- **F-R2-3 (observation for T-16, non-blocking).** No single route-register file attests the
  exact clause triple this artifact now uses: FC04:2-3 has `params` + `purpose` but no type
  block; FC01-claim:2-6 / FC05-vault:6-12 / FC06-port:7-13 have `params` + a multi-line
  record but no `purpose`; FC07-port:2-5 has `purpose` + `type` but on the script-record
  route. The composition is built from individually attested clauses in pairwise-attested
  order (FC04 `params`→`purpose`; FC07 `purpose`→`type`), it parses completely on the
  canonical route (exit 0, `params: [Context]`), and `purpose` is semantically carried there
  (`ast.ml:285-286`; `canonical_v2.ml:1450-1461,1477-1481,1500`). It is the only shape that
  can hold both a canonical-route datum record and a strict validity bound, so it is the
  right shape — but the registers lack an exemplar for "spending + datum + strict time" on
  the canonical route, which is precisely the shape the CU-041 smoke unit needs. Recommend
  the style guide v1.1 add one (or bless this artifact as the exemplar); this was the root
  cause of the round-1 hybrid-shell defect class across the pascard lane.
- **Carried confirmations (no action).** The dropped owner-clawback disjunct and the strict
  `StartsAfter` reading both survive re-audit (adjudications A and B). The cross-language
  divergence (CABOL CU-041 inclusive at .cabol:83 vs pascard/karda/cardalog strict) and the
  catalogue's "at or after" prose remain controller matters for T-17, not defects here.

## Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `git log --oneline -1` / `git rev-parse HEAD` → `1554b0791`; `git status --porcelain` →
   only the pre-existing ledger modification, `.zcode/`, and `reviews/pilot-r2/` (my writes).
2. `shasum -a 256 <artifact>` → `d7dda8f0…6b50` = mandate ✓; `wc -l` → 54; `Read` of all 54
   lines.
3. `git show be17e1b92:<artifact> | shasum -a 256` → `04ecd45b…5901` = round-1
   `SHA256SUMS` pin ✓; `git diff be17e1b92..HEAD -- <artifact>` → the two hunks quoted in
   C1/C2; `git log --oneline -- <artifact>` → 2 commits.
4. **The named gate**: `_build/install/default/bin/pascard parse <artifact>` → exit 0,
   `name: CardanoFoundationTemplateVesting` / `params: [Context]` / `body: [require;
   require; accept]`.
5. Controls on the same binary: `pascard parse test/family/locked_fc01/family_vesting_claim.pascard`
   → exit 1 `2:5 [PASC-E2001]` (HARNESS.md baseline); FC01-claim → exit 0; FC04 port →
   exit 0; FC06 port → exit 0; FC07 port → exit 0.
6. Pipe-only re-run of round-1's OPT-B (no files written): script-record shell + strict
   `StartsAfter` → exit 1 `9:3 [PASC-E2308]` (message lists only `SignedBy` and
   `StartsAtOrAfter`); same shell + `StartsAtOrAfter` → exit 0.
7. Form scans: `grep -n -i -E "\b(or|and|if|then|else|reject|uses|plutus|for|while|function|procedure|return|PosixTime|Some|None|data)\b" <artifact>`
   → hits only inside the prose header (:5,7,10,18,23,24,25,26); the same scan restricted to
   `sed -n '42,54p'` → **clean**; `grep -rn -w -E "or|and|if"` over fixture + `FC0*/pascard/*.pascard`
   → zero hits; `grep -rn "reject"` over the same → zero hits.
8. Binary currency: `ls -l _build/install/default/bin/pascard` (symlink), exe mtime
   `Sep 14 08:44`; `git log -1 --format='%h %ad %s' -- src/pascard` → `2a52e488c` 2026-09-13;
   `git diff --stat 2c2700dcc..HEAD -- src/pascard` → empty; `git cat-file -t 2c2700dcc…` →
   `commit`.
9. Corpus source: `shasum -a 256 vesting.ak` → `88fa5bb1…54ef` ✓; full read (139 lines);
   `manifest/contract-files.jsonl:3857` row (commit_sha, source_path, sha256);
   `manifest/pins.lock.json:195-203` (GH-0018 pin).
10. Pinned-tree reads: `vesting/onchain/aiken/aiken.toml` (:5 Apache-2.0 nuance, :13-21
    stdlib v3.1.0 + vodka 0.1.23); `aiken.lock` (:9-12, :20-24 vodka 0.1.23); root
    `LICENSE` (MIT, (c) 2025 Cardano Foundation);
    `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` (MIT);
    `vesting/offchain/meshjs/vesting.ts:17-21, :213-222` (strict-bound comments);
    `grep -ril "GPL\|AGPL"` over `vesting/onchain` → zero hits, over `vesting` → 3 false
    positives inspected individually.
11. Upstream dependency re-fetch (WebFetch, read-only):
    `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
    → `valid_after`: finite inclusive lower bound → `>`; finite exclusive → `>=`; otherwise
    `False` (returned as described logic with short excerpts — **not** a byte-level read;
    stated as such).
12. Exemplars read in full: locked fixture (`sha256 3a8ae2ce…` = the pin quoted at
    sections/pascard.md:10), FC00 port, FC01 claim, FC04 port, FC05 vault/claim/cancel,
    FC06 port, FC07 port.
13. Authorities read in full: `REVIEW-RUBRIC.md`, `sections/pascard.md` (384 lines),
    `HARNESS.md` (invocation table :19-43, surface-baseline caveat :45-62, baseline
    diagnostics :68-79); Phase 8 `PHASE8-DESIGN-ACTIONS.html` PasCard section (LD-P2 type
    section, LD-P3 typed identities, LD-P4 subranges, "The locked PasCard fixture is
    normative" + "supplemental forms for their named actions") — confirming Phase 8 does not
    require the LD-P2 `type X = record … end;` spelling this artifact avoids, and does not
    sanction any hybrid.
14. Route code reads (read-only, no build): `src/pascard/ast.ml:285-286`;
    `src/pascard/canonical_v2.ml:1446-1461` (`use_teaching_route`), `:1473-1503`
    (`admit_canonical_typed`, purpose resolution, `PASC-P5-E013` Spending-only gate).
15. Companions: full reads of SOURCE.md (38 lines), LIMITATIONS.md (58 lines, pascard
    section :43-57 audited line by line), VERIFICATION.md (43 lines);
    `git diff be17e1b92..HEAD -- LIMITATIONS.md` → pascard section changed in exactly two
    bullets (C2, C4).
16. Claim cross-checks in-repo: `CU-005…pascard:13,55`; `CU-029…pascard:1-30`;
    `CU-041….cabol:62,72,83`; `grep -rn "reviewer:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.pascard`
    → all ten `queued`; plan line 372 (T-12) and `waves/W0-pilot-selection.md:14-30`.
17. Companion/authority sha256s for this dossier's `SHA256SUMS` (artifact, SOURCE.md,
    LIMITATIONS.md, VERIFICATION.md, corpus `.ak`, locked fixture, round-1 REVIEW.md,
    rubric, style-guide section, HARNESS.md, FC01/FC04/FC06/FC07 exemplars).

## Not checked / out of scope

- No `dune build`, no `make` (mandate prohibition). The gate is syntax-level `parse`:
  typing, lowering, UPLC/map output, script hash, and eval behaviour of this artifact are
  **not** verified. Exit 0 means the named parse gate passes, nothing more; the
  `canonical_v2.ml`/`ast.ml` reads show the `purpose` clause is *represented and routed*, not
  that compilation succeeds.
- Binary staleness assessed via git history + mtimes only (rebuild prohibited).
- The vodka fetch is a WebFetch summary (quote limit), corroborated by the pinned tree's own
  offchain comments and the source tests — not a byte-level source read. The cocktail
  `key_signed` body was not read (not vendored); signer semantics rest on the call shape
  (vesting.ak:33,35) plus the PAS-08-attested `SignedBy` form.
- Post-migration locked-route behaviour is not observable; the locked fixture was parsed only
  as a baseline control.
- The four sibling-language artifacts of CU-041 (`.abas`, `.cabol`, `.clog`, `.karda`) and
  their VERIFICATION.md sections are other reviewers' scope — I read the pascard section only,
  plus the karda/adabasic/cardalog LIMITATIONS bullets where a pascard claim cited them.
  CU-005/CU-029 pascard artifacts were read only to check this unit's precedent claims.
- Campaign ledgers (`campaign.lock.json`, `units.jsonl`, `catalogue-map.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) and
  `lode/language-family/locked-surface-migration-2026-09-14/`: not read, not written
  (mandate prohibition). The pre-existing uncommitted modification to
  `migration-ledger.json` was present before this review and was not touched by me.
- No corpus code was executed; the corpus tree was read and hashed only. Nothing outside
  this dossier directory was written.
- Translator self-report: not present, not requested, not reconstructed.

## Dossier

- This file: `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r2/CU-041-cardano-foundation-template-vesting-aike-pascard/REVIEW.md`
- `SHA256SUMS` (same directory) pins the exact bytes reviewed: the revised artifact, its three
  companions, the corpus source `.ak`, the locked fixture, the round-1 dossier, and the four
  authority documents / four exemplars cited above.
