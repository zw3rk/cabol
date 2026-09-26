# REVIEW — CU-106-opshin-example-micropayments × cabol (W2 round 1)

**VERDICT: ACCEPT** — coverage row: **`accepted-pending-route`** (**a6_confirmed: true**;
parse_clean_confirmed: false — the pre-lock route rejects the artifact at its first locked
tagged-LINKAGE line, the same sanctioned form on which the locked fixture itself rejects;
reproduced and logged, class 6 below). Zero findings in all six rubric classes.

- Reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22
  per work order; review executed 2026-09-26.
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; campaign plan T-21, W2 review round 1.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.cabol`,
  sha256 `f12b216501063b7df9525067cfc13157290ca1c3d37a14fd4065111120181943` (verified with
  `shasum -a 256`, matches the work order).
- Source of record: `examples/smart_contracts/micropayments.py` @
  `870817746fecf13ac7d0bdea99ff3f35702c38ae` (OpShin/opshin), sha256
  `907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3` — verified against the local
  corpus copy (`…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/micropayments.py`),
  read in full (177 lines). License MIT (corpus row CC-0106).

Bias control: the translator self-report was not consulted; `SOURCE.md`/`LIMITATIONS.md` were
treated as claims under audit, not proof. Every testable claim was checked against the source,
the locked fixture, the canonical set, the style guide, the compiler registry at the base pin,
and the prior review dossiers of the cited precedents.

---

## Class 1 — Fidelity (blocking): PASS

Source legs traced (source line numbers from `micropayments.py`, verified against the file):

| Artifact (line) | Source (micropayments.py) | Verdict |
|---|---|---|
| `02 SPENDING-INFO USAGE DATA TAG 1` (:197) — purpose at the boundary | `assert isinstance(purpose, Spending)` (:73) | faithful per LD-C3/CBL-04; the in-policy assert → boundary-decode relocation is recorded (LIMITATIONS cabol §:30) |
| `IF PAYMENT-CHANNEL IS NOT OMITTED … ELSE REJECT "SPENDING DATUM IS REQUIRED"` (:224, :310-312) | `resolve_datum_unsafe(own_utxo, …)` (:74-75) | faithful; typed LINKAGE decode also enforces the PaymentChannel shape, absorbing `check_integrity(datum)` (:76) — recorded in the artifact comment (:215-218) |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 () / WHEN CONSTR 1 () / WHEN OTHER REJECT "WRONG REDEEMER PASSED"` (:225-226, :272, :306-307) | redeemer dispatch `isinstance(redeemer, TearDown)` / `Micropayments` (:85, :108), `else: assert False, "Wrong redeemer passed!"` (:174-176) | faithful; tags match source `CONSTR_ID 0` Micropayments (:53), `CONSTR_ID 1` TearDown (:61) |
| TEARDOWN either-party signer: `SIGNATORY … CONTAINS PUBKEYHASH-ALICE … OR … CONTAINS PUBKEYHASH-BOB` (:275-280) | `assert (pubkeyhash_alice in …signatories or pubkeyhash_bob in …signatories)` (:87-90) | faithful — disjunction preserved, membership over the signatory list |
| TEARDOWN payouts: `CALL "value-paid-to-pubkey" USING PUBKEYHASH-ALICE WS-ADA-POL WS-ADA-NAME …; IF WS-PAID-ALICE IS LESS THAN BALANCE-ALICE … REJECT` (:284-292), Bob mirror (:293-301) | per-output `pkh == pubkeyhash_alice` (:97) summing `o.value.get(b"",{b"":0}).get(b"",0)` (:98, :100), `assert amount_alice >= balance_alice_datum` (:101-103), `assert amount_bob >= balance_bob_datum` (:104-106) | faithful — probe doc at the base pin (`src/cps/transform.ml:2734-2741` @ `2c2700dcc`: folds `txInfo.outputs`, sums `(policy,name)` where the payment credential is a `PubKeyCredential` matching `pkh`) matches the source loop; empty `(policy,name)` = lovelace exactly as `b""/b""`; direction `reject when paid < balance` = source `assert paid >= balance`. Stake-credential remark (:95) is source commentary, correctly not policy |
| MICROPAYMENTS census: `CALL "count-tx-outputs-at-script" …; IF WS-OUT-COUNT IS NOT EQUAL TO 1 REJECT` (:239-244) | `cont_tx_out = [o for o in …outputs if o.address == own_address][0]` (:149-151) | **recorded strengthening**: source takes the FIRST output and tolerates multiples; artifact requires exactly one. Recorded in banner (:71-73) and LIMITATIONS (:26); fail-closed direction |
| MICROPAYMENTS value: `sum-output-value-at-script` / `sum-input-value-at-script` lovelace pair, `IF WS-OUT-LOVELACE IS LESS THAN WS-IN-LOVELACE REJECT` (:245-255) | per-token `assert amount <= cont_tx_out.value[pid][tokenname]` (:153-157) | faithful for the lovelace portion, same direction (non-decrease); lovelace-only restriction and input-side over-approximation (all script inputs vs the spent UTxO) recorded (banner :75-77, :103-107; LIMITATIONS :27) |
| MICROPAYMENTS keys unchanged: `read-output-datum-field-bytes` field 1 / field 3 + `FUNCTION EQUALS-BYTES` vs `PUBKEYHASH-ALICE` / `PUBKEYHASH-BOB` (:256-269) | key conjuncts of `cont_datum_content == PaymentChannel(balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce)` (:167-173); inline-datum requirement (:158-161) via the probe's fail-closed no-inline-datum behavior | faithful subset; field indices 1/3 match the datum field order (:17-21: 0 balance_alice, 1 pubkeyhash_alice, 2 balance_bob, 3 pubkeyhash_bob, 4 nonce); the balance/nonce conjuncts depend on the untranslatable batch — recorded (banner :100-102, LIMITATIONS :25) |
| MICROPAYMENTS tail: `REJECT BECAUSE "PAYMENT BATCH CANNOT BE VERIFIED"` (:270-271) | the whole fold (:110-139) | CBL-28(b) fail-closed posture after spelling every payload-independent leg; recorded |

Dropped / not restated — every one recorded with citations I verified:

- Per-payment legs: strict nonce increase (:115-117), amount > 0 (:118-120), Alice/Bob
  constructor dispatch (:122, :130), balance accumulation (:128-129, :136-137),
  `assert False, "Invalid type of micropayment!"` (:138-139), `check_integrity(redeemer)`'s
  deep list shape check (:71) — all inside the `List[Micropayment]` traversal, for which this
  surface has no length/iteration construct (CBL-25; grammar §6 has `LENGTH-BYTES`, no list
  length — spot-checked the base-pin catalogue). LIMITATIONS :23, banner :84-92. ✓
- ed25519 note verification `verify_ed25519_signature(pkh, (str(amount)+str(nonce)).encode(), sig)`
  (:123-127, :131-135): the signed message is a **decimal string rendering**; the base-pin
  catalogue ships `append-string` (`transform.ml:3608`, `PAppendString`) and `encode-utf8`
  (`transform.ml:3610`, `PEncodeUtf8`) — string→string and string→bytes — but **no
  integer→decimal-string builder**, so the note cannot be reconstructed even for one payment.
  The limitation's parenthetical ("append-string / encode-utf8 operate on String Data only",
  LIMITATIONS :24) is accurate against the registry I read. ✓
- Empty-batch no-op: with `payments = []` the source fold is vacuous and the continuation legs
  accept a value- and datum-preserving spend; the artifact rejects every batch. Recorded
  (banner :91-92, LIMITATIONS :25). Honest strengthening, fail-closed. ✓
- 28-byte decode typing: `PUBKEYHASH-* PIC X(28) USAGE PAYMENT-KEY-HASH` (FAM-2: a
  payment-key-hash literal is exactly 28 bytes) rejects non-28-byte key bytes at decode where
  the source's batch path might accept (its TearDown rejects too); the source's own
  bytes-as-pkh (:96-100) vs bytes-as-ed25519-key (:124, :132) conflation is real and correctly
  described (banner :108-115, LIMITATIONS :28). ✓
- Datum field order/tags: `PAYMENT-CHANNEL USAGE DATA TAG 0 OPTIONAL` with fields in source
  order (:203-210) matches `CONSTR_ID = 0` (:16) and field order (:17-21). MicropaymentAlice
  `CONSTR_ID 0` / MicropaymentBob `CONSTR_ID 1` (:28, :39) correctly documented in the banner
  (:33-35) as part of the recorded payload gap. ✓
- Implicit setup (source comment :64) has no on-chain leg; banner (:18-20) records it. ✓
- No policy-bearing literals exist in the source (no hard-coded amounts, hashes or signers);
  nothing to trace literally. ✓

Net acceptance relation (CBL-28): the artifact states it — TearDown conjunct-equal modulo the
28-byte decode typing, Micropayments accepts nothing, non-Spending purposes reject at the
boundary, acceptance set a strict subset of the source's (banner :122-131; LIMITATIONS :31).
I independently confirm each clause against the code and the source. **Purpose preserved**
(spending; A9). No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned by LOCK, the Phase 8 authority, the style guide, or an accepted
precedent:

- Tagged positional LINKAGE with typed USAGEs (:170-210): LOCK:10-43 register verbatim —
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.`, all sixteen TxInfo
  positions in order (7 FILLER, `TIME-RANGE USAGE POSIX-TIME-RANGE.`, `SIGNATORY PIC X(28)
  USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, 7 FILLER — :174-191), `02 REDEEMER USAGE DATA.`,
  `02 SPENDING-INFO USAGE DATA TAG 1.` with `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX
  USAGE INTEGER`, datum `USAGE DATA TAG 0 OPTIONAL` with typed children. LD-C3
  (`phase8-action-ledger.json`, id LD-C3: "The locked CABOL fixture is normative", "TAG 1 on
  SPENDING-INFO is the one purpose declaration", "SCRIPT-PURPOSE cannot accompany this linkage
  description"), CBL-09. LOCK sha256 re-verified this session:
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (matches the style-guide pin).
- No `SCRIPT-PURPOSE.` on the tagged linkage; purpose in the banner (`* purpose: spending`, :8)
  per CBL-04's locked-surface clause.
- Four divisions in fixed order, `END CONTRACT CU-106-MICROPAYMENTS.` (:133-141, :313): CBL-01.
  `COMPILER-TARGET. CARDANO-UPLC-V3.` : CBL-05. `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` /
  named verb-noun paragraph `VALIDATE-CHANNEL.` (:212-213): CBL-06/CBL-20.
- `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` empty bind lists
  (:226, :272) and `WHEN OTHER` (:306): CBL-15 form (FC05:68-88) with empty binds — the exact
  spelling of the **accepted** CU-040 (`w1-r2/CU-040-…-cabol/REVIEW.md`: "VERDICT: ACCEPT …
  a6_confirmed: true"; CU-040 `.cabol` uses `WHEN CONSTR 0 ()` through `WHEN CONSTR 3 ()`).
- `IF … CONTAINS … OR … CONTAINS …` across wrapped lines with OF-qualification (:275-280):
  CONTAINS is the canonical membership primitive (FC03:54; CBL-17 aggregate exception); OR
  mid-condition with a line wrap is the spelling of **accepted** CU-017 `.cabol:159-160`
  (`pilot-r2` verdict "ACCEPT — accepted-pending-route, a6_confirmed: true": `IF SIGNATORY
  CONTAINS AC-INITIATOR OR SIGNATORY / CONTAINS AC-RECIPIENT`); OF-qualification is LOCK:48-51
  / CBL-12. Sanctioned by composition.
- Probe CALL spellings (:239, :245, :248, :256, :263, :284, :293) — all in the shipped registry
  **at the base pin** (`git show 2c2700dcc:src/cps/transform.ml`): `count-tx-outputs-at-script`
  (:3039 doc), `sum-output-value-at-script` (:3190), `sum-input-value-at-script` (:3194),
  `read-output-datum-field-bytes` (:3327), `value-paid-to-pubkey` (:2734); `FUNCTION
  EQUALS-BYTES` in `transform_expr.ml:877` at the same pin. The banner's expressibility basis
  (:46-51) is the CU-040 round-1 F-1 basis — confirmed an accepted precedent, not a novel claim.
- `PIC X(1) VALUE x""` empty-literal ADA operands (:156-157) and `PIC X(28) VALUE SPACES`
  placeholder (:152) with the CBL-30(3) deployment note (:144-150): CU-040's accepted spelling
  verbatim (`.cabol` WS-OWN-HASH / WS-ADA block), CBL-30(3) (CU-084 r2-verified form).
- Word relationals only (`IS NOT EQUAL TO`, `IS LESS THAN`, `IS NOT OMITTED`): CBL-13; no
  C-family operators anywhere.
- Every guarded path ends `REJECT BECAUSE "<distinct literal>"` (ten distinct literals) with
  fall-through `ACCEPT` (:309) before the closing `END-IF.` (:312): CBL-07, the LOCK/CU-040
  sentence shape.
- Fixed columns: Area A at col 8, col-7 `*` comments, `*>` inline tails (:174-191): CBL-02/CBL-23;
  `perl -ne 'print if /\t/'` → no tabs; indentation profile matches LOCK byte-for-byte on the
  shared LINKAGE lines (`cat -A` check).
- Single self-contained file; no COPY, no imports, no embedded UPLC, no host-language code:
  CBL-24/A7. No cross-language leakage.
- CBL-25 never-written constructs: none present (no `PROGRAM-ID`, `FILE SECTION`,
  `TRANSACTION SECTION`, `REMARKS.`, parameterized subroutines, `GO TO`, `STRING`/`UNSTRING`).

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked exemplar extended by the accepted CU-040 idiom: `WS-` scratch groups
(CBL-21); PIC conventions per the exemplars — `PIC X(28)` key hashes, `PIC X(32)` tx-id,
`PIC S9(18) USAGE COMP-5` amounts (CBL-22); unit-derived `CONTRACT-ID. CU-106-MICROPAYMENTS.`
with `AUTHOR.`/`DATE-WRITTEN.` (CBL-20, FC01:2-4 shape); column-7 banner documenting the datum
Constr layout and both redeemer arms with source line citations (CBL-03, CBL-15's
document-the-tags norm, FC05 long-form style); numbered policy steps in the procedure comments
(:215-222, CBL-23/FC04 style); the census-then-read continuation-datum pattern is CU-040's
accepted idiom applied unchanged. No legal-but-non-idiomatic constructs found; no rewrite
suggestions.

## Class 4 — Honesty (blocking): PASS

Audited claims, all verified true:

- Banner/LIMITATIONS source line citations: every citation in the table above was checked
  against the source file — all accurate (including the fine-grained ones: `:98/100` for the
  empty-bytestring lovelace selection, `:149-151` for the first-output selection, `:123/131`
  for the key conflation).
- "shipped V3 ScriptContext probes CALL table (compiler sources at the base pin)" (banner
  :46-51): verified — all five spellings plus `FUNCTION EQUALS-BYTES` exist at `2c2700dcc`
  (commands and line numbers in class 2). CU-040, the cited basis, is an ACCEPTED artifact
  (w1-r2 dossier), so the basis is precedent, not assertion.
- LIMITATIONS :33 lane uncertainties: "OR mid-condition attested in CU-017" — verified
  (CU-017 `.cabol:159-160`, pilot-r2 ACCEPT); "multi-line EQUALS-BYTES argument list (CU-040
  shape)" — verified (CU-040 `.cabol`, `IF NOT FUNCTION EQUALS-BYTES(` wrap); "CALL
  'value-paid-to-pubkey' semantics … from accepted CU-040 usage plus the compiler registry at
  src/cps/transform.ml" — verified both ends; "read-output-datum-field-* output selection
  assumed first-match per CU-040's census-then-read pattern; census == 1 makes the read
  unambiguous" — verified pattern; the == 1 census does make the read deterministic.
  One weak citation: "identifier/OF wraps in CU-006" — CU-006 cabol is at **REVISE** in this
  same round (a false net-relation sentence in its LIMITATIONS, not a surface-legality
  finding), so the citation points at a not-yet-accepted artifact; the wrap forms it attests
  are independently sanctioned by LOCK:48-49. Not a fidelity or honesty defect in *this*
  artifact; noted for the record.
- Net-acceptance-relation sentence present and accurate (CBL-28's mandatory sentence);
  strengthenings all disclosed with direction (census == 1, lovelace-only value leg,
  input-side over-approximation, 28-byte decode typing, empty-batch rejection).
- "TearDown is probe-free" (banner :120, LIMITATIONS :29) is loose wording — the TearDown arm
  does CALL `value-paid-to-pubkey` — but the sentence's claim is scope-correct: TearDown uses
  no WS-OWN-HASH-keyed probe and is unaffected by an unresolved placeholder. Clear in context;
  not an overstatement.
- VERIFICATION.md data: reproduced exactly (class 6); no fake verification data.
- W2-selection's "educational-only caveat carried to fidelity notes" remark: the source
  docstring's production caveat (:10) is not restated in the artifact or LIMITATIONS. It is a
  docstring remark, not a policy-bearing leg; the sibling ACCEPTED reviews for this unit
  (adabasic, cardalog, this round) likewise did not treat it as a finding. Non-blocking
  observation only.

No overstated fidelity, no missing limitations, no fabricated evidence. LIMITATIONS.md exists
and is per-language (A10).

## Class 5 — License/provenance (blocking): PASS

Header banner (:1-12) carries every A1 field: unit-id `CU-106-opshin-example-micropayments`,
corpus-row `CC-0106`, source-repo `OpShin/opshin`, source-commit
`870817746fecf13ac7d0bdea99ff3f35702c38ae`, source-path
`examples/smart_contracts/micropayments.py`, source-sha256 `907fc4ea…9983e3` (verified
byte-identical against the local corpus copy this session), license `MIT` (matches corpus row
CC-0106; no GPL/AGPL issue), purpose `spending`, base-commit `2c2700dcc…c36f`, date
`2026-09-24`, lane `w2-cu-0106-cabol`, reviewer `queued (a senior review is pending; you never
self-accept)`.

- Reviewer token `queued` is correct for a first review round (CBL-30(1); the parenthetical is
  the accepted CU-040 spelling).
- Lane id follows the unit-based `wave-<unit-slug>-cabol` convention (CBL-30(2)), consistent
  with the accepted W1 pattern (`w1-cu-0040-cabol`).
- `DATE-WRITTEN. "2026-09-24".` (:136) agrees with the banner date; the same `2026-09-24`
  header date is uniform across the W2 wave (verified: CU-094, CU-097, CU-105 cabol siblings).
  Observation (not a finding): the controller-assembled SOURCE.md says "Translation date:
  2026-09-26" while the artifact headers wave-wide carry the ask-pinned 2026-09-24; the header
  is internally consistent and conventional, so class 5 passes on the artifact.
- SOURCE.md cabol section (:23-27) is consistent with the artifact (path, purpose spending,
  provenance re-verified — which I independently re-did above).

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md (:16-21) records the mechanical gate: command `dune exec cabol -- parse
<artifact>` (executed via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic beginning
`…/CU-106-opshin-example-micropayments.cabol:172:36: …:172:36: Syntax error`.

Reproduced by me this session from `/Users/angerman/Projects/zw3rk/cabol`
(binary `_build/install/default/bin/cabol`, symlink to `../../../default/src/cabol.exe`,
present and executable; no build run, none reported stale or missing):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.cabol:172:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.cabol:172:36: Syntax error
 172 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
exit=1
```

- Exit code and first diagnostic line match VERIFICATION.md and the work order exactly. The
  rejection is at :172 — the artifact's first locked tagged-LINKAGE line — the same sanctioned
  form on which the locked fixture itself rejects (`_build/install/default/bin/cabol parse
  test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `10:36 … Syntax error`,
  `Error: Unknown keyword '0'`, reproduced this session), matching the style guide's A6
  baseline (`sections/cabol.md` surface-baseline caveat).
- VERIFICATION.md's recorded diagnostic tail is truncated (`Error: Unknown keyw`); the full
  text is `Unknown keyword '0'` plus a `Did you mean 'IF'?` hint. The mandated record — command,
  exit, mechanical state, first diagnostic line — is complete and accurate; the truncation is
  cosmetic. Not a finding.
- **A6 determination:** (a) every locked-surface form the artifact uses is authority-sanctioned
  (class 2 inventory: LOCK register, LD-C3, CBL-09/15, accepted CU-040/CU-017 spellings,
  base-pin CALL registry); (b) the parse failure is reproduced and logged. → **a6_confirmed:
  true**; the row may be recorded `accepted-pending-route`.

## What I did NOT check

- I did not build or run the compiler beyond the two read-only `parse` invocations above
  (forbidden by the work order); the binary's own build provenance (Sep 14 mtime) was recorded,
  not re-verified against the pin by rebuild.
- I did not execute the compiled UPLC or measure execution units (no pluc run exists for this
  campaign gate).
- I did not verify the corpus row CC-0106's catalogue metadata beyond the fields the work
  order itself pins (row id, category, license, repo/commit/path/sha256 — all cross-checked).
- I did not review the four sibling-language artifacts in this unit beyond confirming the two
  existing sibling dossiers' verdicts (adabasic, cardalog: ACCEPT) for consistency of the unit
  story.
- The translator self-report: not present in the repo, not requested, not reconstructed (plan §9).

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 <corpus micropayments.py> <artifact.cabol>` →
   `907fc4ea…9983e3` (matches expected source sha256) / `f12b2165…81943` (matches work order).
2. Read in full: the artifact (313 lines); the corpus source (177 lines); SOURCE.md;
   LIMITATIONS.md; VERIFICATION.md; `REVIEW-RUBRIC.md`; `sections/cabol.md`;
   `test/family/locked_fc01/family_vesting_claim.cabol`; the accepted CU-040 cabol artifact.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → `e04afa5e…e379e3c`
   (matches the style-guide pin).
4. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-106-opshin-example-micropayments/CU-106-opshin-example-micropayments.cabol`
   → exit 1, diagnostic as quoted in class 6 (absolute-path invocation also run; identical
   modulo path prefix).
5. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
   → exit 1, `10:36 … Error: Unknown keyword '0'` (A6 baseline reproduced).
6. `git show 2c2700dcc…:src/cps/transform.ml | grep …` → `count-tx-outputs-at-script` (:3039),
   `sum-input-value-at-script` (:3194), `sum-output-value-at-script` (:3190),
   `read-output-datum-field-bytes` (:3327), `value-paid-to-pubkey` (:2734, doc quoted in class
   1), `append-string` (:3608), `encode-utf8` (:3610) — all present at the base pin.
7. `git show 2c2700dcc…:src/cps/transform_expr.ml | grep …` → `EQUALS-BYTES` (:877) present at
   the base pin; no integer→decimal-string builtin found.
8. Precedent verdicts (read-only): `reviews/w1-r2/CU-040-…-cabol/REVIEW.md` → ACCEPT
   (a6_confirmed true); `reviews/pilot-r2/CU-017-…-cabol/REVIEW.md` → ACCEPT
   (accepted-pending-route); `reviews/w2-r1/CU-006-…-cabol/REVIEW.md` → REVISE (noted);
   sibling unit dossiers `w2-r1/CU-106-…-adabasic` and `-cardalog` → ACCEPT.
9. CONTAINS/OR attestation: `grep` over `FC03-multisig-threshold/cabol/ref.cabol` (:54
   `IF TX-SIGNATORY CONTAINS SIGNATORY(WS-IDX)`) and CU-017 `.cabol:159-160` (OR mid-condition).
10. Phase 8 ledger (`locked-surface-migration-2026-09-14/phase8-action-ledger.json`, read-only):
    LD-C3 (normative locked fixture; TAG 1 purpose declaration; SCRIPT-PURPOSE prohibition) and
    FAM-2 (28-byte payment-key-hash) extracted and quoted.
11. W2 wave membership and header-date convention: `waves/W2-selection.md:79` (CU-106 row,
    "educational-only caveat" remark); sibling cabol headers CU-094/CU-097/CU-105 all
    `date: 2026-09-24`.
12. Column discipline: `perl -ne 'print if /\t/'` on the artifact → no output (no tabs);
    `cat -A` spot-check of LINKAGE lines matches LOCK layout.
13. Companion hashes for SHA256SUMS: `shasum -a 256` on SOURCE.md / LIMITATIONS.md /
    VERIFICATION.md / artifact (values in SHA256SUMS; companion hashes agree with the sibling
    cardalog dossier's independent record).

## Independence statement

My review was conducted and my verdict formed from the artifact, the corpus source, the style
authorities, and the rubric only. No translator self-report was consulted (none exists in the
repo). I am not the authoring lane; this is a fresh-context review per plan §7/L-5.
