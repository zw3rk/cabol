# VERDICT: REVISE — CU-041-cardano-foundation-template-vesting-aike × adabasic (T-17 round-3 focused re-review)

- reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- date: 2026-09-23
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `612ea66c2` ("corpus-idiomatic: integrate T-17 whole-pilot review
  (F-1..F-5 applied; strict validity re-spell queued for focused re-review)"), branch
  `integration/corpus-idiomatic-translation-20260917`; working tree carries only the
  pre-existing `M lode/language-family/locked-surface-migration-2026-09-14/migration-ledger.json`
  and untracked `.zcode/` (`git status --short`, my run) — neither touched by me.
- mandate: narrow focused re-review of the F-2 re-spell (T-17 dossier
  `reviews/pilot-t17/REVIEW.md:87-104`) and of the artifact's honesty; re-issue the cell verdict.
  Not a full re-review: classes are re-scored on the changed region plus its records.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/t17-r3/CU-041-cardano-foundation-template-vesting-aike-adabasic/`, created
  with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` or
  locked-surface-migration file was created, modified or staged; the artifact was not modified.
  git used read-only (`show`, `log`, `diff`, `status`); no builds; no corpus code executed
  (corpus files read and hashed only). Two ephemeral copies of already-committed bytes were
  materialized **outside** the repo for the prescribed diff/parse comparison
  (`/tmp/cu041-pre.abas`, `/tmp/cu041-lim-pre.md`); no repo path outside this dossier was written.

## 0. Verdict in one paragraph

The prescribed F-2 change was applied **exactly and minimally**: one byte on one line
(`.abas:41`, `>=` → `>`), nothing else in the artifact (§2). The strict spelling is the
**faithful** rendering of the source fence `vesting.ak:35-36` under the pinned helper's verified
semantics (§3), it is surface-legal and locked-attested for this language (§3.4, §5 class 2), and
the route rejection is reproduced byte-identically with the same diagnostic class as the locked
fixture, so **a6_confirmed = true** (§4). One blocking finding remains and it is
**documentation-only**: the unit's honesty record for this cell,
`LIMITATIONS.md:10` and `:17`, still states that the artifact "used fixture-normative
`Ctx.ValidityStart >= ClaimDatum.LockUntil`" and still rests the choice on "valid_after inclusivity
not locally verifiable" — a statement that is now false about the artifact's own bytes and is
precisely the justification T-17 F-2 said "must not stand as the record of final disposition"
(`pilot-t17/REVIEW.md:102-104`). The cabol twin's restored section got an explicit supersession
note (`LIMITATIONS.md:129-134`); the adabasic section got none (§6, exact replacement text given).
The artifact itself needs **no** change and its recorded hash/parse evidence stand.

This is **not** a dishonesty finding and not REJECT-grade: the stale text *under*-claims the
artifact (it describes a weaker fence than the artifact now has), it accurately describes the
pre-T-17 bytes, and no verification data is fabricated — VERIFICATION.md and coverage.jsonl
parse evidence for this cell reproduce byte-identically (§4). T-17 graded the same pattern
("honestly disclosed uncertainty, but the recorded justification is contradicted by evidence
inside the same file: stale record", `pilot-t17/REVIEW.md:206-207`) as REVISE, and rubric §2
reserves REJECT for the class-4 triggers named in §1.4 (overstated fidelity claims, missing
limitations, fake verification data) — none of which is present.

## 1. Scope and materials

| Material | Path | How used |
|---|---|---|
| Artifact (post-change) | `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas` | read in full (45 lines); sha256 `6984daa0f5f867578a4749594d8db18f2f7ebf90218025a636acf58faf6e6b20` (my `shasum -a 256`) |
| Pre-change bytes | `git show 27ccab319:…CU-041….abas` | diff base; sha256 `27af14d39ccf0e972eeca20011c936a6dbb22476ede134a460bef9cb210f5e35` — equals the hash pinned by `reviews/pilot-r1/CU-041-…-adabasic/SHA256SUMS:1` and `reviews/pilot-t17/SHA256SUMS:37` (my greps) |
| Unit companions | `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (same dir) | read in full; audited as claims, never credited as proof |
| Source of record | corpus `repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak` | read in full (139 lines); sha256 verified (§3.1) |
| Helper pin | same tree `vesting/onchain/aiken/aiken.toml`, `aiken.lock` | read; vodka 0.1.23 pin (§3.2) |
| Helper semantics | `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak` | one WebFetch this session (§3.3) |
| Language authority | `lode/language-family/corpus-translation-2026-09-17/sections/adabasic.md` (ABA-11 :179-185, ABA-14 :219-227, ABA-15 :229-236, ABA-20 :280+), `locked-surface-migration-2026-09-14/phase8-action-ledger.json` LD-A3 entry (:201) | read |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` (15 lines) | read; sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` = the `locked_fixture_digests` pin in `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` (my hash + read) ⇒ fixture unmodified |
| Precedents / siblings | CU-005 `.abas`/`.cabol`; CU-041 `.cabol`/`.clog`/`.karda`/`.pascard` | grepped for the time fence (§3.5) |
| Prior dossiers | `reviews/pilot-t17/REVIEW.md` (full), `reviews/pilot-r1/CU-041-…-adabasic/REVIEW.md` (:1-260 read) | context; every load-bearing claim re-derived independently |
| Registries (read-only) | `corpus-idiomatic/cardano-2026-08-29/{coverage.jsonl,review-log.jsonl,STATUS.md,campaign.lock.json}` | CU-041 rows read (§4.3) |
| Route implementation (read-only) | `src/adabasic/{syntax_ast.ml,syntax_expression_parser.ml,basic_check.ml,basic_eval.ml}` | operator sanction (§3.4) |

Not run (law): any build (`dune`/`make`), any corpus code, any other lane's parser. I ran only the
prebuilt `_build/install/default/bin/adabasic parse` binary named by the ask (§4).

## 2. Check 1 — the change is exactly the prescribed re-spell (PASS)

Command (from `/Users/angerman/Projects/zw3rk/cabol`):

```
git show 27ccab319:examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas > /tmp/cu041-pre.abas
diff -u /tmp/cu041-pre.abas examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas
```

Output — a single hunk, a single changed line, no additions/deletions elsewhere:

```
@@ -38,7 +38,7 @@
         ' Beneficiary branch: signature plus lock_until elapsed
         ' (Aiken: valid_after on the tx validity range).
         REQUIRE ClaimDatum.Beneficiary IN Ctx.Signers
-        REQUIRE Ctx.ValidityStart >= ClaimDatum.LockUntil
+        REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil
         ACCEPT
     END IF
 END VALIDATOR
```

Mechanical minimality (my python byte check on the current artifact): 1847 → 1846 bytes
(exactly one `=` removed), 45 lines before and after (`wc -l`), ASCII-only, no CR, no tab, no
trailing whitespace on any line, ends with a newline; `line41` =
`'        REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil'`. Layout invariants ABA-18 relies on
are untouched.

**No other artifact change is present** — the header comment block (`:1-12`), the body comments
(`:21-34`, `:38-39`), the owner branch (`:35-36`), `USES`/`DIM`/`VALIDATOR`/`SPENDING CONTEXT`
lines and the `reviewer: queued` token (`:12`) are byte-identical to the r1-accepted state. Unlike
the cabol twin (whose comment had asserted the inclusive mapping and therefore needed correcting,
now `.cabol:72-74`), the adabasic comment never asserted inclusivity — `:38-39` says only
"lock_until elapsed (Aiken: valid_after on the tx validity range)", which is accurate under the
strict spelling. So the one-line diff is the complete and correct artifact-side application of F-2.

## 3. Check 2 — the strict reading is the faithful one (PASS)

### 3.1 Source of record verified

`shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak`
→ `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` — equals the hash named in the
ask, in the artifact header (`.abas:6`) and in `SOURCE.md:9`. The bundle directory name
`cbc86fc5d5a2` matches the pinned commit prefix (`.abas:4`, `SOURCE.md:7`). File read in full
(139 lines); never executed.

The fence, verbatim (`vesting.ak:32-38`):

```aiken
    or {
      key_signed(tx.extra_signatories, datum.owner),
      and {
        key_signed(tx.extra_signatories, datum.beneficiary),
        valid_after(tx.validity_range, datum.lock_until),
      },
    }
```

`valid_after(tx.validity_range, datum.lock_until)` is at **vesting.ak:36** inside the `and` at
`:34-37` — i.e. the ask's "vesting.ak:35-36" beneficiary fence. Import at `:6`
(`use cocktail/vodka_validity_range.{valid_after}`). Prose intent at `:8-9` ("beneficiary can only
collect once lock_until passes") and `:30-31` ("beneficiary is gated by time").

### 3.2 Helper pin verified locally

`vesting/onchain/aiken/aiken.toml:19-21` → `name = "sidan-lab/vodka"`, `version = "0.1.23"`,
`source = "github"`; `aiken.lock:10-12` (requirements) and `:21-23` (packages) pin the same
`sidan-lab/vodka 0.1.23`. The helper is **not vendored** in the corpus snapshot: my
`find <corpus_root> -iname "*vodka*"` and `find <corpus_root> -name "vodka_validity_range.ak"`
both returned nothing, and `repositories/` has no `sidan-lab` entry. So `LIMITATIONS.md:10`'s
premise ("pinned in aiken.lock but not vendored in the corpus snapshot") is true as far as the
*helper's implementation* goes.

### 3.3 Helper semantics — independently re-derived this session

One WebFetch of `https://raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
(tag `0.1.23` = the pin in §3.2). Returned semantics of `valid_after`, which pattern-matches
`(bound_type, is_inclusive)` of the range's lower `IntervalBound`:

- inclusive lower bound (`True`): `lower_bound > required_timestamp`
- exclusive lower bound (`False`): `lower_bound >= required_timestamp`
- otherwise (non-finite): `False`

(`valid_before` is the mirror image on the upper bound: inclusive `<`, exclusive `<=`, else `False`.)
This is the same text the pilot-r1 reviewer captured by `curl` (`pilot-r1/CU-041-…-adabasic/REVIEW.md:52-64`,
N-1, quote block at `:58-64`)
and the same text T-17 and the cardalog/karda lanes recorded — four independent reads, one meaning.

Combination with the AdaBasic projection rule. LD-A3 (`phase8-action-ledger.json`, LD-A3
`acceptance_rule`, read this session) fixes `Ctx.ValidityStart` as the **effective** lower bound:
"A finite closed lower bound `t` returns `t`; a finite open lower bound returns `t + 1 millisecond`.
Infinite and malformed lower bounds reject when the property is evaluated." (identical text at
`sections/adabasic.md:221-223`). Let `F` = `Ctx.ValidityStart`, `t` = `LockUntil`:

| range lower bound | vodka `valid_after` | F (LD-A3) | artifact `F > t` | match |
|---|---|---|---|---|
| closed at `b` | `b > t` | `F = b` | `b > t` | ✓ identical |
| open at `b` | `b >= t` ⇔ `b+1 > t` | `F = b + 1ms` | `b+1 > t` | ✓ identical |
| non-finite | `False` | rejects on evaluation | rejects | ✓ both fail-closed |

So `REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil` is **exactly** equivalent to
`valid_after(tx.validity_range, datum.lock_until)` on every branch, and the pre-change `>=` was one
millisecond fail-open on the closed-bound class — the only class ledgers emit. The re-spell is the
faithful rendering; the pre-change spelling was not.

### 3.4 Surface legality of the strict spelling

- `>` is a first-class comparison operator of the locked expression grammar, not an invention:
  `src/adabasic/syntax_ast.ml:27` (`| Greater`), `src/adabasic/syntax_expression_parser.ml:44`
  (`Operator Greater -> Some Greater`) and `:55` (`comparison_operator` accepts
  `Greater`), evaluated at `src/adabasic/basic_eval.ml:506,522`.
- It typechecks for this operand pair: `src/adabasic/basic_check.ml:438-449` accepts
  `Less | Less_equal | Greater | Greater_equal` when both sides are the same type and that type is
  `Integer`, `PosixTime` or `Lovelace` ("ordering operands must both be Integer, Lovelace, or
  PosixTime"). `Ctx.ValidityStart` is "a checked PosixTime property of the target interface"
  (LD-A3) and `LockUntil` is recorded as PosixTime (`LIMITATIONS.md:12`).
- ABA-14 (`sections/adabasic.md:219-227`) mandates *what to compare against*
  (`Ctx.ValidityStart`, never the pre-lock `TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER` builtin, never
  wall-clock `NOW`, never sentinels) — the artifact keeps that and changes only the relational
  operator. Its `>=` DO-example is the FC01 fixture's own deadline, whose source policy was
  inclusive; it is not a rule that every fence be inclusive, and the same section's semantics
  sentence (LD-A3 normalization) is exactly what makes `>` the correct operator for a strict helper.
- Locked-surface attestation for the strict form in this language: CU-005
  `.abas:43` `REQUIRE Ctx.ValidityStart > AuctionState.Expiration` (r1 ACCEPT) — my `grep -n`.
- No pre-lock or foreign form is introduced by the change (the rest of the file is byte-identical
  to the state whose full form inventory pilot-r1 §2 audited form-by-form against fixture/ABA/LD-A3,
  including the `IF` ∘ `IN` composition the lane had flagged: LD-A3 "`IN` is the ordinary typed
  membership operator **and is not recognized only for this statement shape**"; ABA-11 `:179-185`
  for `IF … THEN … ELSE … END IF`; ABA-20's table confirms boolean `AND`/`OR` is a recorded gap, so
  IF/ELSE is the correct treatment of the source `or`, as `LIMITATIONS.md:9` records).

### 3.5 Cross-language / cross-unit consistency restored

My `grep -n` over the five CU-041 artifacts (all now strict) and the CU-005 precedents:

| cell | fence | line |
|---|---|---|
| CU-041 adabasic (this cell) | `REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil` | `.abas:41` |
| CU-041 cabol | `VALIDATE TIME-RANGE … IS AFTER LOCK-UNTIL OF VESTING-DATUM` (comment `:72-74` cites vodka 0.1.23 strict) | `.cabol:84-85` |
| CU-041 cardalog | `From > LockUntil.` | `.clog:93` |
| CU-041 karda | `require["too early";tx[`validity;`from]>datum`lock_until];` | `.karda:44` |
| CU-041 pascard | `require Context.Validity.StartsAfter(Datum.lockUntil);` | `.pascard:52` |
| CU-005 adabasic (precedent) | `REQUIRE Ctx.ValidityStart > AuctionState.Expiration` | `.abas:43` |
| CU-005 cabol (precedent) | `IS AFTER EXPIRATION OF AUCTION-DATUM` | `.cabol:143` |

The T-17 §7 "NOT consistent at the boundary tick" contradiction for CU-041 is gone: five of five
cells now read the same helper strictly, matching the two CU-005 precedents.

### 3.6 In-corpus corroboration (new evidence, not in the T-17 record)

The pinned tree's own off-chain drivers state the strict requirement in terms, so the disposition
did not have to rest on uncertainty even without the helper's source:

- `vesting/offchain/meshjs/vesting.ts:217` — "Beneficiary path needs `valid_after(lock_until)` —
  invalidBefore strictly after lockShortSlot."; `:219` — `invalidBeforeSlot: lockShortSlot + 1`.
- `vesting/offchain/pycardano/vesting.py:452` — "Requires validity_start > lock_until slot and
  beneficiary's signature."; `:474` — "# validity_start must be strictly after lock_until_slot
  (valid_after check)".

Also verified for the record's other boundary claims: the source's own tests do **not** discriminate
the boundary tick — `vesting.ak:65` sets `lock_until: 1672843961000` and `:59` sets the lower bound
via `invalid_before(is_lock_time_passed, 1672843961001)`, i.e. `lock_until + 1`, which passes under
both `>` and `>=`; the failing tests leave the bound unset. So `LIMITATIONS.md:10`'s clause "source
tests pass under either inclusive or strict reading" is true — it is simply no longer a reason to
pick the inclusive one, and it must not be left standing as the record of the final choice.

## 4. Check 3 — parse reproduction and A6 (PASS; a6_confirmed = true)

### 4.1 My runs (from `/Users/angerman/Projects/zw3rk/cabol`)

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
ARTIFACT_EXIT=1

$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
FIXTURE_EXIT=1

$ _build/install/default/bin/adabasic parse /tmp/cu041-pre.abas        # pre-change bytes, sha 27af14d3…
/tmp/cu041-pre.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
PRECHANGE_EXIT=1
```

Findings from these three runs:

1. The artifact rejects, exit 1, at `.abas:14:1` — `TARGET PlutusV3`, the locked fixture's own
   normative spelling (`family_vesting_claim.abas:2`; ABA-03 DO; LD-A3 table row 1 "Select the
   versioned V3 ABI"). The pre-lock route demands the dotted pre-lock form, so this is the A6 case,
   not an artifact defect.
2. **Same rejection class as the locked fixture**: identical diagnostic code `ABAS-E2101` and
   identical message at the fixture's own `TARGET` line (`:2:1`), exit 1. The fixture I parsed is
   unmodified (sha256 `964b9604…49d9` = the `campaign.lock.json` `locked_fixture_digests` pin).
3. **The re-spell changed nothing about route behavior**: the pre-change bytes (sha `27af14d3…`,
   the r1/T-17-pinned state) reject with the same diagnostic at the same line and the same exit.
   The failure sits at line 14, 27 lines before the changed line 41, so no re-gate of the parse
   evidence was needed — and none was claimed: the recorded diagnostic is unchanged and still true.

### 4.2 Binary currency (so the reproduction means what it says)

`git diff --stat 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/adabasic` → **empty**;
`git status --short src/adabasic` → clean; `git log -1 -- src/adabasic` → `a9e0cadcf` 2026-09-13
14:35; `_build/default/src/adabasic/adabasic_main.exe` mtime Sep 14 08:45 (after that commit).
The binary I ran therefore reflects base-pin `src/adabasic`. I did not build anything.

### 4.3 Recorded parse evidence is honest

`VERIFICATION.md:9-14` (adabasic section) records command `dune exec adabasic -- parse <artifact>`
(executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `….abas:14:1: [ABAS-E2101] TARGET requires a dotted
target name` — **byte-identical to my run** (and now untruncated, unlike the copy pilot-r1 read).
`coverage.jsonl` CU-041-adabasic row (read via python json): `artifact_sha256`
`6984daa0f5f867578a4749594d8db18f2f7ebf90218025a636acf58faf6e6b20` = my hash of the current bytes;
`parse_exit: 1`; same diagnostic string; `state: "accepted-pending-route"`;
`revision: "t17-f1f2-respell (2026-09-23)"`; `review: "ACCEPT (pilot r1) — T-17 F-1/F-2 re-spell
applied; focused re-review queued"`. All accurate. `STATUS.md:29-33` likewise records F-1/F-2 as
applied with the round-3 re-review queued — accurate.

### 4.4 A6 determination (rubric §5)

**a6_confirmed = true.** (a) The rejected form is sanctioned: `TARGET PlutusV3` is the locked
fixture's spelling (`family_vesting_claim.abas:2`), ABA-03's DO case and LD-A3's first table row;
the route's demand for a dotted name is the pre-lock form (FC00 `port.abas:2`), which the artifact
must not adopt. Every other form in the artifact is fixture-/ABA-/LD-A3-sanctioned (§3.4; full
  inventory at `pilot-r1/CU-041-…-adabasic/REVIEW.md:110-128`, whose entries I spot-verified against
the fixture, `sections/adabasic.md` and LD-A3 for the changed region and its operands). (b) The
failure is reproduced (§4.1) and logged (§4.3). Per rubric §5 the cell qualifies for
`accepted-pending-route`, and per the same §5 it must not be weakened (e.g. dotted `TARGET`) to
satisfy the pre-lock route. The documentation finding in §6 does not affect this determination.

## 5. Check 4 — narrow six-class re-score (changed region + its records)

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md:17-42` (classes),
`:44-56` (verdict rules), `:72-80` (A6 caveat).

| # | Class | Score | Basis |
|---|---|---|---|
| 1 | **Fidelity** (blocking) | **PASS — improved** | `.abas:41` `>` is exactly equivalent to `valid_after(tx.validity_range, datum.lock_until)` (`vesting.ak:36`) on all three bound classes (§3.3 table). The one-tick fail-open of the pre-change spelling is gone. Nothing else in the policy body changed (§2): owner clawback `:35-36` ↔ `vesting.ak:33`; beneficiary signature `:40` ↔ `:35`; typed datum `DIM` `:19` ↔ `expect Some(datum)` `:29`; redeemer ignored ↔ `:25`; non-spend purposes covered by `SPENDING CONTEXT` ↔ `else(_) { fail }` `:41-43` (LD-A3 "A wrong purpose rejects at SPENDING CONTEXT"), recorded at `LIMITATIONS.md:11`; tests `:46-139` not translated, recorded `:13` (count and span verified). No unrecorded alteration remains. |
| 2 | **Surface legality** (blocking) | **PASS** | `>` is grammar-attested (`syntax_ast.ml:27`, `syntax_expression_parser.ml:44,55`), typechecks over PosixTime (`basic_check.ml:438-449`), keeps ABA-14's mandated operand, and is locked-attested for this language by CU-005 `.abas:43` (§3.4). No pre-lock/foreign form introduced; the rest of the file is unchanged from the state whose inventory pilot-r1 §2 audited. A3 judged by sanction, not by route (route rejects even the locked fixture — §4.1). |
| 3 | **Idiomaticity** (quality) | **PASS** | Unchanged skeleton and voice: `REQUIRE <projection> <cmp> <datum field>` one condition per line in policy order with a rationale comment above it (ABA-10/ABA-15/fixture `:10-11`); the strict operator matches the sibling CU-005 cell's idiom, so the unit set now reads consistently. pilot-r1's advisory N-3 (`VALIDATOR Vesting` mirrors the source name rather than a role name, ABA-17) is untouched by this change and remains advisory. |
| 4 | **Honesty** (blocking) | **FAIL — one stale record (B-1, §6)** | The artifact's own honesty record contradicts the artifact: `LIMITATIONS.md:10` and `:17` both state the artifact uses `Ctx.ValidityStart >= ClaimDatum.LockUntil` and justify it by "valid_after inclusivity not locally verifiable" — the first claim is false of the current bytes, and the second is the exact justification T-17 F-2 said must not stand as the record of final disposition (`pilot-t17/REVIEW.md:102-104`), contradicted inside the same file by the cardalog (`:29`) and karda (`:35`) entries and by the pinned tree's own off-chain drivers (§3.6). The cabol twin got an explicit supersession note (`:129-134`); adabasic got none. Everything else in the adabasic record audited true this session: source sha/commit/path/license MIT ✓ (`SOURCE.md:6-10` vs my hash of the corpus file); vodka pinned 0.1.23 and not vendored ✓ (§3.2); "5 tests, vesting.ak:46-139" ✓; IF/ELSE "same accept/reject set" ✓ (`or(A, and(B,C))` ≡ IF A THEN accept ELSE B∧C); "source tests pass under either reading" ✓ (§3.6); `USES`/datum-field-type convention ✓ (`:12`); "parse route not run per lane law — controller verifies" ✓ (VERIFICATION.md carries the controller run, which I reproduced). No fabricated verification data anywhere in the cell ⇒ not a REJECT trigger (rubric §2 lists overstated fidelity claims / missing limitations / fake verification data; this is a superseded-but-true-when-written entry that now misdescribes the artifact, and it *under*-claims fidelity). |
| 5 | **License/provenance** (blocking) | **PASS** | Header `:1-12` complete and correct, and unchanged by the fix: unit-id, corpus-row CC-0041, source-repo/commit/path, `source-sha256: 88fa5bb1…` (= my hash of the corpus file), `license: MIT`, `purpose: spending` (A9 preserved; source `spend` only), `base-commit: 2c2700dcc…`, date, lane, `reviewer: queued` (batch convention; pilot-t17 S-7). `SOURCE.md:3-13` header block matches; `SOURCE.md` now carries all five `##` language sections including `## cabol` (`:33-38`) — F-3 applied, verified by my read. |
| 6 | **Parse evidence** (blocking) | **PASS** | A5: exit code + diagnostic recorded at the baseline pin and reproduced byte-identically by me (§4.1/§4.3); binary currency established (§4.2); coverage row hash = current bytes. A6: confirmed (§4.4). |

## 6. Blocking finding B-1 — exact correction (documentation only; no artifact change)

**Cell:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/LIMITATIONS.md`,
adabasic section (`## adabasic` at `:7`), entries `:10` and the first sentence of the
`Lane uncertainties for the reviewer:` paragraph at `:17`.

**Defect:** both entries still record the pre-T-17 inclusive spelling as what this artifact does,
and still rest the choice on an uncertainty the campaign resolved (vodka 0.1.23 strict — verified by
four independent reads including mine this session, §3.3, and stated in the pinned tree's own
off-chain drivers, §3.6). Left as-is, the W0-candidate unit's honesty record tells a W1 lane that
the fixture-normative spelling for this helper is `>=` — the exact "known fail-open exemplar"
hazard T-17 §4a warned about (`pilot-t17/REVIEW.md:221-223`).

**Exact correction.** Replace `LIMITATIONS.md:10` with:

```
- Boundary reading is STRICT: `REQUIRE Ctx.ValidityStart > ClaimDatum.LockUntil` (artifact :41), re-spelled from the pre-T-17 `>=` on 2026-09-23 per T-17 F-2. Ground: sidan-lab/vodka 0.1.23 (pinned in vesting/onchain/aiken/aiken.toml:19-21 and aiken.lock:10-12,21-23; not vendored in the corpus snapshot) `cocktail/vodka_validity_range.valid_after` — inclusive lower bound `b -> b > t`, exclusive `b -> b >= t`, non-finite `-> False`; over LD-A3's effective lower bound F (closed t->t, open t->t+1 ms) every finite arm reduces to `F > t`, which is exactly this REQUIRE. The pinned tree's own off-chain drivers say the same in terms (vesting/offchain/meshjs/vesting.ts:217,219 "invalidBefore strictly after lockShortSlot", `lockShortSlot + 1`; vesting/offchain/pycardano/vesting.py:452,474 "validity_start must be strictly after lock_until_slot (valid_after check)"). Deliberate divergence from the locked FC01 fixture's `>=` (family_vesting_claim.abas:11), whose own source policy was inclusive; the strict form is locked-surface attested for this language (CU-005 .abas:43, r1 ACCEPT) and typechecks as an ordering over PosixTime (src/adabasic/basic_check.ml:438-449). The source's five tests do not discriminate the boundary tick (lower bound exercised at lock_until+1 ms, vesting.ak:59 with lock_until at :65), so they pass under either reading — that fact is no longer the basis of the choice.
```

Replace the first sentence of `LIMITATIONS.md:17` (up to and including "…which satisfies the
source tests (lower bound set to lock_until+1).") with:

```
Lane uncertainties for the reviewer: The vodka dependency (sidan-lab/vodka 0.1.23, cocktail/vodka_validity_range.valid_after) is pinned only in vesting/onchain/aiken/aiken.lock and is not vendored in the corpus snapshot, so the helper's implementation was not locally readable at authoring time; this lane therefore chose the fixture-normative `Ctx.ValidityStart >=` spelling, and T-17 F-2 superseded that choice — the artifact now spells `>` (strict), grounded in the fetched vodka 0.1.23 text and LD-A3's effective-bound normalization, so no inclusivity uncertainty remains and the earlier "not locally verifiable" wording describes the pre-T-17 state only.
```

The remainder of `:17` (the `IF` ∘ `IN` composition flag and the datum-field-type/ABA-16 note) may
stand; optionally mark the composition flag resolved, since pilot-r1 §2 confirmed it sanctioned
against LD-A3/LD-A4 (`pilot-r1/CU-041-…-adabasic/REVIEW.md:124`; its own A6 determination at `:249`).

**Scope of the correction:** `LIMITATIONS.md` only. The artifact bytes, its sha256
(`6984daa0…6b20`), the coverage row's `artifact_sha256`/`parse_exit`/`diagnostic`, and
`VERIFICATION.md` all remain correct and need no re-gate (§4.1 run 3 shows the parse is
insensitive to this change). Recommended companion edit at integration: add
`revision: "t17-f2-doc (2026-09-23)"`-style provenance for the doc change in the row `note` if the
controller tracks doc revisions there (the cabol row carries a `note`; the adabasic row has none —
not a defect, an available slot).

**After this correction lands, the cell is ACCEPT-equivalent**: classes 1, 2, 3, 5, 6 pass now
(§5), and class 4's only defect is the two entries above. The coverage state should remain
`accepted-pending-route` (a6_confirmed true, §4.4) — the finding is not grounds to downgrade it.

## 7. Cross-cell observations (NOT this cell; recorded so the controller does not lose them)

These sit in other cells' sections of the same unit file and are outside my mandate; I did not
score them and they do not affect this verdict.

- **O-1 (cabol cell, being re-reviewed in parallel):** `LIMITATIONS.md:102-104` still maps
  `valid_after` ↔ `IS AT OR AFTER … ("AT OR AFTER" = ≥)` — the pre-fix mapping — with the
  supersession note placed at the end of the section (`:129-134`) rather than inline. The artifact
  is already strict (`.cabol:84-85`), so the note does the work; an inline marker at `:102-104`
  would prevent a reader taking the mapping table at face value.
- **O-2 (pascard cell, r2 ACCEPT):** `LIMITATIONS.md:141` and `:150` still assert a live
  cross-language discrepancy — "the reviewed CABOL CU-041 pilot used AT OR AFTER (CABOL LD-C
  effective-bound rule) — cross-language readings differ". After F-1 that discrepancy no longer
  exists (five of five cells strict, §3.5). Stale in the same way as B-1, one section over; T-17
  quoted `:141`-class text at `pilot-t17/REVIEW.md:115-117`.
- **O-3 (registry, informational):** the adabasic coverage row has no `note` field while the cabol
  row carries one recording the A6/A11 rationale. Harmless asymmetry; noted because F-4 in T-17 was
  a coverage-row mapping error and uniform row shape makes such errors easier to spot.

## 8. What I could not verify

- **No build, no other lane's route, no corpus execution** (law). The only executable I ran is the
  prebuilt `_build/install/default/bin/adabasic parse` named by the ask, plus `shasum`, `git`
  (read-only), `grep`/`sed`/`wc`/`diff` and python for JSON/hash reading.
- **The route stops at line 14**, so no checker verdict on the changed line 41 is obtainable from
  the route at this base; my class-2 sanction for `>` rests on the grammar/typecheck/eval sources
  (`syntax_ast.ml:27`, `syntax_expression_parser.ml:44,55`, `basic_check.ml:438-449`,
  `basic_eval.ml:506,522`), on ABA-14's operand rule, and on the CU-005 locked-attested precedent —
  not on an executed check of this artifact. That is the same evidence class pilot-r1 used, and the
  reason the cell is `accepted-pending-route` rather than `accepted`.
- **`VestingDatumV1` cannot be resolved at base**: my repo-wide grep for the name returns only the
  locked fixture (`test/family/locked_fc01/family_vesting_claim.abas:3`); the real product exports a
  two-field `VestingDatum`, so this artifact needs a three-field variant. That is pilot-r1's
  advisory N-2 (schema-product backlog), unchanged by this fix, and I did not re-audit it beyond
  confirming the grep result. `LockUntil`'s PosixTime typing is therefore a *recorded convention*
  (`LIMITATIONS.md:12`), not something I verified against a resolvable module — the class-2
  typecheck argument in §3.4 is conditional on that convention holding.
- **vodka semantics are an external fetch** (one WebFetch, tag `0.1.23`, this session): I did not
  vendor, build or execute the dependency; the quoted arm structure is what the fetch returned, and
  it agrees with three prior independent reads in the campaign record.
- **No re-derivation of pilot-r1's full 45-line form inventory**: I re-verified the changed region
  and its operands myself and relied on the r1 dossier (cited by line) for the untouched forms, per
  this ask's narrow mandate ("re-score … narrowly on the changed region plus its records").
- **Other cells' verdicts** are not re-litigated here; O-1/O-2 are observations, not findings.

## 9. Result summary

- verdict: **REVISE** (one blocking finding, B-1 — documentation-only exact correction in
  `LIMITATIONS.md:10` and `:17`; the artifact needs no change and must not be re-spelled further)
- a6_confirmed: **true** (route failure reproduced; same diagnostic class as the locked fixture;
  every form sanctioned; unchanged by the re-spell)
- prescribed F-2 change: **applied exactly and minimally** (1 byte, 1 line, §2)
- strict reading: **faithful** (vodka 0.1.23 arms × LD-A3 normalization ⇒ `F > t` on every branch,
  §3.3), **surface-legal** (§3.4), **cross-language consistent** (5/5 CU-041 cells + CU-005
  precedents, §3.5)
- coverage disposition after B-1 lands: **`accepted-pending-route`** (unchanged; not downgraded)
