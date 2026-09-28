# Senior review — W3 round 2 (FINAL) — CU-113-opshin-example-wrapped-token × cabol

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the pre-lock
route rejects the locked forms — reproduced below; FINAL at this round per L-5)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md); date 2026-09-28; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 2 (campaign plan
  T-21/L-5). Reviewer is not the author; round-1 verdict does not carry.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.cabol`
  (sha256 `1dce23c3d64d42a0728255d6e5c4ea9bbb2551b754618a292f2e3d762c8ad86c`,
  verified by me this session — matches the ask).
- Corpus source: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/wrapped_token.py`
  (sha256 `e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268`,
  verified by me — matches the pin), read in full.

---

## 0. Round-1 corrections — verification on the current bytes

- **F-1 (class 1, fidelity): applied-exactly.** The exact correction was:
  remove the datum probe leg and `WS-DATUM-CHECK`, record the inline-datum
  enforcement as an inexpressible fail-open gap, update the net-acceptance
  relation; everything else may stand. On the current bytes: no
  `read-output-datum-field` CALL and no datum comparison code remain (grep for
  `datum|WS-DATUM|read-output` hits only gap-recording comments at :27-28,
  :64-67, :94-111, :135, :181, :243-245); WORKING-STORAGE carries only
  WS-WRAP-PARAMS/WS-WRAPPED/WS-CENSUS (:150-165, no WS-DATUM-CHECK); step 5 is
  now the gap-recording comment (:243-245) with `ACCEPT.` directly after
  (:247); the banner gap bullet (:94-111) carries the corrected raw-bytes
  payload analysis; LIMITATIONS.md:11 records the gap with the round-1
  citation. The preserved remainder (census legs, invariant arithmetic,
  wrapped-name derivation, zero-factor guard, provenance block) is structurally
  what round-1 passed.
- **F-2 (class 4, honesty): applied-exactly.** The three cited passages are
  rewritten to match the corrected artifact: banner gap bullet (:94-111, now
  "fail-open — the datum is not enforced at all" with the correct
  Constr-payload analysis), banner net-relation (:130-139, now "weaker … on
  the inline-datum enforcement, which is absent here (it accepts some
  transactions the source rejects)"), and LIMITATIONS.md:11 and :17 (the latter
  marked "corrected review round 1, F-2").
- **O-1 (non-blocking): applied.** The unresolved policy-id/name placeholder
  corner is now stated (banner :119-126; LIMITATIONS.md:12) — the lane chose
  the "state the corner" option round-1 offered.
- **O-2 (non-blocking): applied.** Dead `Empty` dataclass recorded
  (LIMITATIONS.md:15, citing round-1 O-2).
- **O-3 (non-blocking): applied.** Sibling-acceptance wording corrected
  (LIMITATIONS.md:18: CU-112 pilot-accepted; CU-020/CU-107 controller-owned).

## 1. Fidelity (blocking) — PASS

Every policy-bearing element of `wrapped_token.py` traces to the artifact or
to a recorded gap; the revision introduced no new fidelity defect (the whole
artifact was re-walked, not just the diff):

- Purpose dispatch (:73-84): minting arm is the declared subject;
  `CURRENT-POLICY-ID` is compiler-bound from the MintingScript payload
  (mirroring `purpose.policy_id`, :74-77). The spending arm is the recorded
  dropped alternative with total-reject semantics via the boundary decode
  (banner :43-60; LIMITATIONS.md:9), and the else-assert-False arm (:83-84)
  is subsumed by the boundary-decode totality. Dual-purpose → expressible
  purpose with the other honestly recorded: acceptable per the rubric.
- `own_addr` full-address matching (:42-43, :17, :51): the probes census by
  script payment credential only — recorded as the fail-open
  staking-credential corner (banner :87-93; LIMITATIONS.md:10). Verified the
  probe semantics at the base pin: `sum-output-value-at-script` doc
  "aggregates … across every output whose payment credential is a
  ScriptCredential matching [script-hash]"
  (`git show 2c2700dcc…:src/cps/transform.ml`, :3190-3195).
- Census legs (:86-91, :11-21, :46-57): `sum-output-value-at-script` /
  `sum-input-value-at-script` with operand order (hash, policy, name)
  verified at the base pin (:3196-3199 pattern match `[hash_op; policy_op;
  name_op]` at :3198; the input twin's arity arm at :1503-1505).
- `all_minted` (:92): `value-of-mint-asset (policy, name)`, "negative for
  burns" (base pin :2672-2687), over `CURRENT-POLICY-ID` + `WS-WRAPPED-NAME`;
  the wrapped name `b"w" + token_name` is built by
  `CALL "cons-bytestring" USING 119 WS-TOKEN-NAME` (:210-211) — 119 is ASCII
  'w'; dispatch entry `("cons-bytestring", binary_primop PConsByteString
  "cons_bs")` at base pin :3561, UPLC `ConsByteString` takes head byte first.
- Invariant (:96-98): `COMPUTE WS-NET-LOCKED = WS-LOCKED - WS-UNLOCKED`,
  `COMPUTE WS-EXPECTED-MINT = WS-NET-LOCKED * WS-WRAPPING-FACTOR`,
  `IF WS-EXPECTED-MINT IS NOT EQUAL TO WS-MINTED → REJECT` (:236-241) —
  exact, both mint and burn directions (negative expected mint).
- Inline-datum assert (:54-56): removed per round-1 F-1; recorded as
  inexpressible fail-open gap. I independently re-verified F-1's basis at the
  pinned corpus: `opshin/ledger/api_v3.py` — `Datum = BuiltinData` (:249) and
  `class SomeOutputDatum(PlutusData): CONSTR_ID = 2; datum: Datum` (:272-277),
  so the expected datum is `Constr 2 [B ""]` with a raw-bytes payload; and the
  shipped probe `read_output_datum_field_*` applies `PUnConstrData` to the
  payload (working tree `src/cps/transform_v3_helpers.ml:4644-4657`, the
  `bind_primop PUnConstrData [TVar inline_d] …` chain inside the tag==2
  inline branch) — on `B ""` it evaluation-errors. The gap recording is the
  correct disposition (CBL-25 last bullet / CBL-26 / CBL-28(a)).
- Zero-factor guard (:204-206): fail-closed strengthening recorded as such
  (banner :112-119; LIMITATIONS.md:13 — source compiled with factor 0 would
  accept any tx with minted == 0).
- Compile-time parameters (:60-72): disclosed placeholders `PIC X(28)/X(32)
  VALUE SPACES` + `VALUE 0` (CBL-30(3)), datum relocation correctly ruled out
  (the source forces the script outputs' datum to b"").
- `print()` diagnostics (:93-95) and dead `Empty` dataclass (:5-8): dropped,
  both recorded (LIMITATIONS.md:15-16).

## 2. Surface legality (blocking) — PASS (judged by sanction per A3)

- Tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` with TX-INFO TAG 0 and
  the 16 positional FILLER slots with `*>` tails — LOCK:10-29 shape;
  `02 REDEEMER USAGE DATA.` — LOCK:31; `02 MINTING-INFO USAGE DATA TAG 0. /
  03 POLICY-SYMBOL USAGE DATA.` — LOCK's SPENDING-INFO TAG 1 shape transposed
  to the Minting constructor, with same-wave precedent CU-020 `.cabol:212-213`
  and pilot-wave precedent CU-201 `.cabol:89` using the identical form.
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE — correct per CBL-04's locked
  exception; `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` at
  IDENTIFICATION (:17) — FC04 `ref.cabol:5` placement. The artifact does not
  use the canonical-shell minting teaching forms
  (MintsExactlyOne/AuthoritySpent), so that restriction is not engaged.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:197) — LOCK:45 / CBL-06.
- Word relationals (`IS EQUAL TO ZERO`, `IS NOT EQUAL TO`) — CBL-13;
  `COMPUTE` — GRAMMAR §5; two distinct `REJECT BECAUSE` literals (:205,
  :240) — CBL-07; `ACCEPT.` last (:247); `END CONTRACT CU-113-WRAPPED-TOKEN.`
  (:249) — CBL-01. Literal integer CALL operand `USING 119` has same-wave
  precedent (CU-020 `.cabol:301,303` `USING WS-PRODUCT-HASH 0` / `… 1`).
- Columns: divisions/sections start at col 8; 181 full-line comments at
  col 7; the only >72-col lines are 6 (87) and 12 (76) — the verbatim
  source-sha256 and reviewer tokens, matching the sibling convention
  (LIMITATIONS.md:18's claim, measured true).
- Route behavior: the gate rejects at the first locked form — evidence, not a
  defect (see §5).

## 3. Idiomaticity (quality) — PASS

CBL-01..CBL-30 respected throughout: numbered policy steps as col-7 comments
(CBL-23); `WS-` scratch naming and PIC conventions (CBL-21/22,
`PIC S9(18) USAGE COMP-5` amounts, `PIC X(28)`/`X(32)` byte fields,
`WS-WRAPPED-NAME PIC X(33)` correctly sized for `b"w"+token_name`);
disclosed-placeholder spelling with the CU-084 VALUE-SPACES note (CBL-30(3));
net-acceptance relation sentence present (CBL-28). No
non-idiomatic-but-legal construct worth citing.

## 4. Honesty (blocking) — PASS

Audited every testable SOURCE.md/LIMITATIONS.md/VERIFICATION.md claim (none
credited as proof; all re-derived):

- Provenance: both sha256 pins re-verified by me (commands in §5); all
  header/banner/field values match reality; `lane: w3-cu-0113-cabol` matches
  the W3 sibling convention (`w3-cu-0020-cabol` measured; CU-112 pilot uses
  `pilot-cu-0112-cabal`-style prefix per its wave).
- Net-acceptance relation (banner :130-139, LIMITATIONS.md:17): accurate for
  the corrected artifact — the "exact" claim is correctly scoped to the
  invariant/name/identity legs for same-credential no-staking censuses, with
  the datum absence and staking corner listed as weaker, the zero-factor
  corner as stronger, spending as total-reject.
- Expressibility claims: all five CALL spellings verified in the base-pin
  dispatch table (`git show 2c2700dcc…:src/cps/transform.ml`: cons-bytestring
  :3561, value-of-mint-asset :3568, sum-input :3574, sum-output :3582,
  read-output-datum-field-* :3583-3585); operand orders verified (§1).
- Parse record: reproduced exactly (§5).
- No fabricated verification data found; the records remain candid
  (uncertainties explicitly flagged as not-executed).

## 5. Parse evidence (blocking) — PASS, reproduced

Command (from `/Users/angerman/Projects/zw3rk/cabol`, as the ask names):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.cabol
```

My run: **exit 1**, first diagnostic
`…CU-113-opshin-example-wrapped-token.cabol:169:36: … Syntax error /
Error: Unknown keyword '0'` with the caret on `01 SCRIPT-CONTEXT USAGE DATA
TAG 0.` (line 169, col 36). This reproduces VERIFICATION.md's record exactly
(exit 1; mechanical state `parse-rejected-route-prelock`, marked re-gated
post w3-r1-revise 2026-09-28; diagnostic `:169:36`). Note: the ask's prose
quotes `159:36` — that is the same locked form's position in the round-1
bytes (round-1 REVIEW.md §3 check 2); the banner grew by ten lines in the
revision, and the current VERIFICATION.md's `169:36` is the record that
reproduces. Evidence is consistent; no defect.

## 6. License / provenance (blocking) — PASS

Header banner carries row id CC-0113 (:2), repo OpShin/opshin (:3), pin
870817746fec… (:4), path (:5), source sha256 (:6, verified), license MIT
(:7), base commit 2c2700dcc… (:9), date 2026-09-27 (:10), lane
w3-cu-0113-cabol (:11), reviewer `queued` + never-self-accept prose (:12) —
correct for an unaccepted artifact at this round; SOURCE.md carries the same
fields. Ledger recording is controller-owned and untouched by me.

## 7. A6 determination

**a6_confirmed = true.** Every locked-surface form in the artifact is
authority-sanctioned: the tagged LINKAGE and its FILLER/`*>` conventions
(LOCK + CBL-09), the one-purpose MINTING-INFO TAG 0 declaration with no
SCRIPT-PURPOSE (CBL-04/LD-C3; CU-020/CU-201 precedent), the
`MINTING-POLICY-OF` header clause (FC04:5), `PROCEDURE DIVISION USING
SCRIPT-CONTEXT` (LOCK:45), and the four CALL spellings used
(cons-bytestring, sum-output/input-value-at-script, value-of-mint-asset) in
the base-pin dispatch table with the operand orders the artifact uses. The
parse failure is reproduced by me and logged (§5).

## 8. Non-blocking observations (for the controller; none blocks acceptance)

- **N-1** LIMITATIONS.md:20 cites "transform.ml:4823-4841 working tree" for
  the pre-lock CURRENT-POLICY-ID binding; the exact `TLet ("CURRENT-POLICY-ID",
  …)` sits at working-tree :4875 (base pin :4830) in the Minting branch of
  `with_scriptinfo`, whose head the cited range covers. Substance of the
  claim true at both pins; range imprecise by ~34 lines.
- **N-2** LIMITATIONS.md:20's "PIC X RETURNING truncation … is moot" is true
  as scoped (WS-FIRST-DATUM and its comparison are gone), but the general
  alphanumeric-operand lifting question survives on WS-TOKEN-NAME /
  WS-WRAPPED-NAME inside the census and mint CALLs. It is subsumed by the
  artifact's global not-executed / accepted-pending-route posture and the
  explicitly flagged "cons-bytestring … not executed" note — wording
  precision only.
- **N-3** Header `purpose: minting+spending` (:8) names the source's purpose
  family while the artifact's subject is minting-only; the banner's
  subject-choice block (:43-60) discloses this immediately and thoroughly,
  and per-unit cross-language subject reconciliation is controller-owned
  (CBL-29). Sibling lanes chose differently (pascard/adabasic spending,
  cardalog minting+spending) — controller reconciliation item, not a cell
  defect.

## 9. Checks run (this session; commands as executed)

1. `shasum -a 256` on the artifact and the corpus source → `1dce23c3…` and
   `e65a8864…`, matching the ask and the header (:6).
2. Parse gate (§5, exact command, exit 1, diagnostic `:169:36` — matches
   VERIFICATION.md).
3. `grep -n -i "datum|WS-DATUM|read-output"` on the artifact — only
   gap-recording comments remain (F-1 removal verified).
4. `shasum -a 256` on LOCK (`e04afa5e…`, style-guide pin) and the Phase 8
   AUTH HTML (`454ed2ab…f9bf4`, pin) — both match; LOCK and the style guide
   `sections/cabol.md` read in full.
5. `git show 2c2700dcc…:src/cps/transform.ml` / `…transform_v3_helpers.ml`
   extracted and grepped: all five CALL spellings in the dispatch table
   (:3561, :3568, :3574, :3582, :3583-3585); operand orders (value-of-mint
   :2672-2687, sum-output :3190-3199, sum-input arity :1503-1505);
   CURRENT-POLICY-ID TLet :4830. Working tree re-checked at the LIMITATIONS'
   cited ranges (datum-payload `PUnConstrData` chain
   `transform_v3_helpers.ml:4644-4657`; `with_scriptinfo` head :4823-4841;
   TLet :4875). `git diff --stat base..HEAD` on both files: +73/+98 lines —
   hence pin-vs-working-tree citation care (N-1).
6. Pinned opshin ledger API read: `api_v3.py:245-285` — `Datum =
   BuiltinData`, `SomeOutputDatum CONSTR_ID = 2` (F-1 basis re-verified
   independently).
7. Column/length mechanics (awk): only lines 6 (87 cols) and 12 (76 cols)
   exceed 72; divisions/sections at col 8; 181 col-7 `*` comments.
8. Precedent: CU-201 `.cabol:63-64,88-89,102,117,127` and CU-020
   `.cabol:186-212,276-277,301-303` read for the MINTING-INFO TAG 0 /
   CURRENT-POLICY-ID / value-of-mint-asset / literal-integer-USING idiom;
   CU-020/CU-112 lane-id spellings measured; FC04 `ref.cabol:1-5` read for
   the minting shell.
9. Round-1 dossier
   (`reviews/w3-r1/CU-113-opshin-example-wrapped-token-cabol/REVIEW.md`) read
   in full; each finding re-verified on the current bytes (§0).

## 10. What I did NOT check

- `dune build` / `make` were not run (per the ask); the prebuilt
  `_build/install/default/bin/cabol` existed and ran.
- No corpus code was executed (corpus root read-only); the opshin ledger API
  and wrapped_token.py were only read.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) were neither read nor touched;
  acceptance statuses of CU-020/CU-107/CU-201 are taken from the round-1
  dossier's records, not re-derived from the ledgers.
- The four sibling language artifacts of the unit were not reviewed (out of
  scope for this cell); cross-language subject reconciliation is
  controller-owned per CBL-29.
- Executed codegen behavior (route-independent): PIC X operand/RETURNING
  lifting semantics remain unexecuted at this pin — the artifact's global
  accepted-pending-route posture covers this (N-2); I did not execute the
  artifact.
- The acceptance recording itself (ledger write) — controller-owned.

## 11. Verdict

**ACCEPT — accepted-pending-route** (a6_confirmed = true; the pre-lock route
rejects the locked forms, reproduced and logged). The round-1 corrections
were applied exactly, the fresh six-class walk found no blocking defect, and
the revision introduced no new fidelity or honesty defect. FINAL at this
round per L-5.
