# Senior review — W3 round 2 (FINAL) — CU-131-littercoin × cabol

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the
pre-lock route rejects; zero blocking findings in all six rubric classes —
FINAL at this round per L-5)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fourth substitution,
  CLAUDE.md); date 2026-09-28; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 2 (campaign
  plan T-21/L-5).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.cabol`
  (sha256 `35f8e0fc28a7fcaf1fbc8cecff86451ffd1850cf79ed0f7c36a797c7b5bf858c`,
  verified with `shasum -a 256` this session — the bytes changed since round 1's
  `4d67ab6c…`, i.e. a revision happened).
- Corpus source of record: `repositories/lley154/littercoin/1e5a9a71d27d/src/lcValidator.hl`
  (expected sha256 `85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80`,
  **verified** with `shasum -a 256` this session; read in full, 175 lines).
- Round-1 dossier (REVISE): `reviews/w3-r1/CU-131-littercoin-cabol/REVIEW.md` —
  read in full; its exact corrections re-audited against the current bytes below.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authorities: `sections/cabol.md` (CBL-01..30), LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol` (read in full), FC05
  `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` (read),
  Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (via the style guide's
  AUTH/LEDGER distillation).

---

## 1. Round-1 corrections — verification on the current bytes

Round-1 findings: F-1 (class 1, blocking — datum wire shape misdeclared as
Constr 0) with four exact corrections, and F-2 (class 4 — banner asserted the
Constr-0 mapping as verified fact), repaired by F-1 items 1–3.

1. **F-1 correction 1 (state the Helios-0.12.12 bare-list encoding; drop or
   qualify the CU-210 transplant): applied-exactly.** Banner `:35-48` now
   reads "the pinned Helios 0.12.12 compiler encodes a multi-field struct as
   a bare list [Int, Int], adaAmount then lcAmount", citing
   `deploy/lc-datum-init.json`, `src/deploy-val.js:7,24` and the vendored
   `src/helios.js` (`Struct._toUplcData` → ListData `13145-151`;
   `StructStatement.toIR` isConstr=false `21923-40` with `unListData`
   tuple-field getters `21779-806`). `grep -n "CU-210"` over the artifact
   returns **zero** matches — the precedent claim is gone from the artifact;
   LIMITATIONS.md `:9` keeps it only as the version-conditional qualification
   ("the CU-210 precedent does not transfer - that repo pins no helios
   version"), which is one of the two dispositions round 1 explicitly allowed.
   I re-verified every citation myself this session (§3, checks 4–5).
2. **F-1 correction 2 (record the datum decode as inexpressible; no arm may
   be recorded as accepting): applied-exactly.** The LINKAGE comment
   `:310-319` states "No locked list-datum spelling exists (CBL-26), so this
   TAG 0 declaration is kept purely as an unexercised positional comment of
   the source field order (adaAmount, lcAmount) - it is never decoded; every
   arm fails closed keyed to this gap (CBL-28(b))"; the declaration at `:320`
   is exactly the LOCK:40-43 shape. All three arms terminate in
   `REJECT BECAUSE "SPENDING DATUM SHAPE NOT EXPRESSIBLE".` (`:380`, `:412`,
   `:463`), and the banner records that no arm accepts any transaction.
3. **F-1 correction 3 (correct the net-acceptance relation; retract the unreal
   payload-tag fail-open corner): applied-exactly.** Banner `:179-198`:
   "against the source's real wire the artifact is total (reject) on all
   three arms - strictly stronger than the source everywhere … so no arm
   accepts any transaction, source-accepted included. There are no fail-open
   corners … (the round-1 artifact's payload-tag 'fail-open corner' was
   unreal - a list payload errors the decode probe rather than passing a
   wrong-tag read)." LIMITATIONS.md `:16` carries the same corrected relation.
   The retraction is technically right: the base-pin decode helper applies
   `PUnConstrData` to the payload (verified, §3 check 6), which errors on a
   list rather than mis-reading a wrong tag.
4. **F-1 correction 4 (redeemer dispatch stays): applied-exactly.**
   `:335-339` `WHEN CONSTR 0 () / WHEN CONSTR 1 () / WHEN CONSTR 2 (BURN-PKH,
   BURN-TN)` with `WHEN OTHER` `:341-343` — unchanged, and re-verified against
   the repo's own `deploy/redeemer-val-{add-ada,mint,burn}.json` (constructor
   0/1/2; Burn carries two bytes fields `1a2b3c`,`1a2b3c`).
5. **F-2 (honesty, same-round repair): applied.** The banner no longer asserts
   the Constr-0 mapping as fact; it asserts the list encoding and cites the
   primary evidence — and that evidence is accurate (verified below).

The revision also removed the round-1 `CALL "read-output-datum-field-int"`
and `CALL "value-of-mint-asset"` sites: the artifact's seven CALLs are now
three census/thread-token/merchant spellings only (`:355,:363,:385,:393,:417,
:427,:436`), matching the recorded "decode legs recorded, not spelled"
posture. No new defect was introduced by the revision (audited afresh, §4).

## 2. Afresh scoring — six rubric classes

### Class 1 — Fidelity: PASS

- **All 23 LCV legs accounted for.** Spelled decode-independent legs: census
  == 1 (LCV5/12/23 else-arms, `:355-359,:385-389,:417-421`), thread-token
  continuation as the per-asset expressible subset of LCV1/LCV7/LCV20
  (`:363-368,:393-398,:436-441`), owner signature LCV9/LCV21
  (`:401-402,:444-445`), Burn merchant-token floor ≥ 1 as the expressible
  subset of LCV18 (`:427-432`). Every decode-dependent leg is recorded with
  its source line in the arm comments (`:370-380,:404-412,:447-463`) and in
  LIMITATIONS.md `:10` — nothing silently dropped.
- **Every policy literal verified byte-for-byte.** All five 28-byte hashes
  (TT_MPH/LC_MPH/REWARDS_MPH/MERCHANT_MPH/OWNER_PKH) match the source
  `:25/:34/:42/:50/:54` (programmatic check, python3); the three token names
  hex-decode to exactly "Thread Token Littercoin"/"Littercoin"/"Donation
  Rewards Littercoin" at the source's `:29/:38/:46` spellings, with PIC
  widths 23/10/27 matching the byte lengths; minAda 2000000 = source `:21`;
  the Burn sample `#1a2b3c,#1a2b3c` matches both source `:174` and
  `deploy/redeemer-val-burn.json`.
- **The corrected wire-shape claim is itself true.** Verified against the
  corpus repo this session: `deploy/lc-datum-init.json` is exactly
  `{"list":[{"int": 2000000}, {"int": 2}]}`; it was written by
  `src/deploy-val.js` from `programLC.evalParam("LC_DATUM").data.toSchemaJson()`
  (`:7-8`, write at `:24`), with `helios` imported from the **vendored**
  `./helios.js` (`:1`) whose header reads "Version: 0.12.12" (line 10);
  `app/package.json:12` pins `@hyperionbt/helios ^0.12.12`. In that compiler,
  `Struct._toUplcData()` returns `ListData(fields)` for multi-field structs
  (`src/helios.js:13144-13151`), `StructStatement.toIR` calls
  `super.toIR(map, false)` for multi-field structs (`:21923-21940`), the
  isConstr=false getters index `__core__unListData(self)` (`:21775-21806`),
  and enums dispatch via `unConstrData` + constructor-index equality
  (`unData`, `:24393-24402`) — so the struct Datum **is** a bare list on the
  wire and the enum redeemer **is** Constr 0/1/2, exactly as the banner now
  records.
- **Purpose preserved**: spending (source `spending validator`, `:1`;
  artifact TAG 1 SPENDING-INFO `:306` + banner `* purpose: spending` `:8`);
  non-spending purposes reject at the TAG 1 boundary (LD-C3), recorded at
  banner `:196-198`.
- **Net acceptance relation verified as stated**: every arm's terminal
  sentence is a REJECT; no accepting path exists in the PROCEDURE DIVISION
  (the `ACCEPT` at `:345` closes the IF branch but is unreachable since each
  PERFORMed arm terminates in REJECT — consistent with the recorded
  "no arm accepts any transaction"). Total-reject is the CBL-28(b) fail-closed
  rung, disclosed — the strongest honest posture available on a surface with
  no list-datum spelling.

### Class 2 — Surface legality: PASS

Every form is authority-sanctioned; the parse rejection is the expected
pre-lock route behavior, not an unsanctioned construct:

| Form | Sanction (re-verified this session) |
|---|---|
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` + `TX-INFO TAG 0` + 16 positional `FILLER USAGE DATA. *>` + `SIGNATORY … OCCURS DYNAMIC` | LOCK:10-29 read in full, verbatim shape (CBL-09) |
| `02 REDEEMER USAGE DATA.` | LOCK:31 |
| `SPENDING-INFO TAG 1` + `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` | LOCK:34-37 verbatim |
| `03 LC-DATUM USAGE DATA TAG 0 OPTIONAL` + typed `USAGE INTEGER` children | LOCK:40-43 shape (the LOCK attested datum-declaration form; the payload mismatch is a recorded CBL-26 gap, not an invented form) |
| `IF … IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` | LOCK:47-54 verbatim shape (CBL-13) |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR n (binds) / WHEN OTHER` | CBL-15; FC05:69-88 read (WS-BIND targets `:43-54`) |
| WS typed usages `PIC X(28) USAGE PAYMENT-KEY-HASH/BYTE-STRING VALUE x"…"` | accepted CU-210 `.cabol:137,:176` (w2-r1 **ACCEPT** re-confirmed this session); BYTE-STRING-on-WS disclosed as lane uncertainty, LIMITATIONS `:19` |
| `PIC X(1) VALUE x""` empty lovelace selectors | accepted CU-040 `.cabol:157-158` (w1-r2 **ACCEPT**, a6_confirmed true — re-confirmed) |
| `PIC X(28) VALUE SPACES` placeholder | CBL-30(3) |
| All three CALL spellings + arities: `count-tx-outputs-at-script` [hash]; `sum-output-value-at-script` [hash, policy, name]; `value-paid-to-pubkey` [pkh, policy, name] | base-pin `git show 2c2700dcc…:src/cps/transform.ml` dispatch `:1397,:1512,:2734,:3575,:3582` + doc comments `:3039,:3190,:2734` — grep this session |
| `VALIDATE SIGNATURE OF WS-OWNER-PKH USING TX-INFO OF SCRIPT-CONTEXT` | LOCK:48-49 qualifier + CU-210 `:292` WS operand |
| Word relationals, distinct REJECT literals, col-7 `*` comments, `*>` tails, `ACCEPT` in branch | CBL-13/07/23; mechanical audit: **0 tabs**, 315 col-7 comment lines, 0 non-comment lines violating the 7-space margin |

No cross-language leakage, no invented syntax, no imports/COPY/embedded UPLC
(CBL-24). Not a minting artifact; the minting-shell teaching forms are not in
play.

### Class 3 — Idiomaticity: PASS

Reads like the accepted CU-040/CU-210 family: LCV-labelled banner policy map
with per-leg source lines, WS- scratch groups (CBL-21), verb-noun paragraphs
`VALIDATE-LITTERCOIN/-ADD-ADA/-MINT-LC/-BURN-LC` (CBL-20), distinct reject
reasons per guard (CBL-07), word relationals (CBL-13), FC05 bind-target
pattern, banner-carried datum documentation (CBL-03/FC05:6-32 precedent). One
non-blocking observation (O-1 below), explicitly disclosed inside the
artifact — no CBL rule violated, no rewrite demanded.

### Class 4 — Honesty: PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited:

- Provenance fields: all verified (shasum ×2, LICENSE Apache-2.0 at the repo
  root, pin `1e5a9a71d27d…`, path, base commit).
- LIMITATIONS `:9` wire-shape claims: every citation re-verified this session
  (§2 class 1) — accurate, including the line numbers.
- LIMITATIONS `:10-11` leg inventory: matches the artifact's arm comments and
  the spelled CALLs (I mapped all 23 legs; see §2).
- LIMITATIONS `:12` merchant-payout inexpressibility:
  `count-tx-outputs-at-address-with-lovelace-at-least` takes an Address
  operand (base-pin doc `transform.ml:3057` "[… address min]") — underivable
  from a bare pkhBA; justification holds.
- LIMITATIONS `:13-15` placeholder / 32-byte bind bound / scaffolding
  non-translation: match the artifact (`:223-224`, `:255`, banner `:200-204`).
- LIMITATIONS `:16` net relation: matches the artifact's actual structure.
- LIMITATIONS `:19` uncertainties: the read-output-datum-field-int
  first-output claim verified at the base pin
  (`bounded_read_output_datum_field_lookup`, "find the FIRST output at
  [hash_data_term]" doc + scan code); the WS BYTE-STRING uncertainty is
  honestly stated; the round-1 uncertainty resolution is recounted accurately
  (it matches the round-1 REVIEW.md I read).
- VERIFICATION.md cabol row: reproduced exactly (§5). The
  "(re-gated post w3-r1-revise 2026-09-28)" note is consistent with
  LIMITATIONS `:17` (lane ran no parser; the controller gates) — and the
  recorded diagnostic is real regardless of who ran it, since I reproduced it.
- The divideInteger banner claim (`:121-125`): verified at the base pin —
  `Divide -> PDiv` (`transform_expr.ml:1401`), `PDiv -> DivideInteger`
  (`codegen_textual.ml:115`).

The round-1 overstatement was corrected, not repeated. No fabricated or
overstated claim found.

### Class 5 — License/provenance: PASS

Banner `:1-12` + SOURCE.md carry every A1 field: unit id, row CC-0131, repo
`lley154/littercoin`, pin, path, source sha256, Apache-2.0 (verified in the
corpus repo LICENSE), base commit, date 2026-09-27, lane `w3-cu-0131-cabol`;
`reviewer: queued` + prose — correct for an unaccepted artifact at this
round; the controller's ledger records the review. Observation (O-2 below):
DATE-WRITTEN keeps the original authoring date while the revise landed
2026-09-28 (recorded only in VERIFICATION.md's re-gate note) — the class-5
field list is fully carried and truthful; not a breach.

### Class 6 — Parse evidence: PASS (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.cabol
```

Output (verbatim):

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.cabol:2:13: Unknown usage type: BYTE-STRING

   2 |       * corpus-row: CC-0131
     |             ^
```

Exit code **1**; first diagnostic line matches VERIFICATION.md `:14`
byte-for-byte. Mechanical state `parse-rejected-route-prelock` is correct:
the rejected form (`USAGE BYTE-STRING`) is LOCK-sanctioned (LOCK:36), so this
is the A6 caveat's expected pre-lock rejection.

## 3. Non-blocking observations (no correction required for acceptance)

- **O-1 (cleanliness, disclosed):** after the revision removed the datum-decode
  legs, the WS-ADA empty lovelace selectors (`:247-249`) and most of
  WS-DECODE/WS-VALUE/WS-ARITH (`:263-278`) are declared but unexercised. The
  artifact discloses this at `:257-260` ("unexercised until a list-datum
  spelling ships on this surface") — a defensible documentation choice that
  keeps the recorded-leg inventory visible in DATA DIVISION; surface-legal per
  the CU-040 spelling. Not a rubric violation.
- **O-2 (provenance nuance):** DATE-WRITTEN `:209` remains 2026-09-27 (the
  authoring date); the revise date appears only in VERIFICATION.md `:13`.
  Truthful either way; noting for the controller's ledger hygiene.

## 4. A6 determination and verdict

**a6_confirmed = true**: (a) every locked-surface form in the artifact is
authority-sanctioned (§2, each re-verified against LOCK/FC05/style
guide/precedent-verdicts/base-pin compiler this session); (b) the parse
failure is reproduced (§2 class 6) and logged in VERIFICATION.md.

**VERDICT: ACCEPT — FINAL** (recorded accepted-pending-route per the rubric
§5: a6_confirmed and the route rejects). All four round-1 corrections were
applied exactly; the revision introduced no new defect; the artifact is
honest, faithful within its disclosed expressibility boundary, and legal on
the locked surface. The single round-1 blocking error (datum wire shape) is
now corrected **and its corrected claim independently re-verified against the
unit's own pinned primary evidence** (vendored compiler source + generated
deploy artifact) rather than taken on trust.

## 5. Checks run this session

1. `shasum -a 256` on the artifact (`35f8e0fc…`) and the corpus source
   (`85592aaf…`) — both match the pins.
2. Corpus source `src/lcValidator.hl` read in full (175 lines); artifact read
   in full (465 lines); round-1 REVIEW.md read in full.
3. Parse gate (§2 class 6): exit 1, diagnostic recorded verbatim; matches
   VERIFICATION.md. (No dune/make run, per review law.)
4. Corpus repo reads (read-only, no execution): `deploy/lc-datum-init.json`,
   `deploy/redeemer-val-{add-ada,mint,burn}.json`, `src/deploy-val.js` (full
   head + write sites `:21-27`), `app/package.json:12`, `LICENSE`, vendored
   `src/helios.js` at `:10` (version), `:13140-13155`, `:21775-21810`,
   `:21920-21942`, `:24390-24405`.
5. Base-pin compiler reads via `git show 2c2700dcc…`: `src/cps/transform.ml`
   (probe dispatch grep `:1397,:1480,:1512,:1535,:1639,:2672,:2734,:3039,
   :3057,:3190,:3230,:3568-3583`), `src/cps/transform_v3_helpers.ml`
   `:4550-4620` (first-output scan, inline assertion, `PUnConstrData` on the
   payload), `src/cps/transform_expr.ml:1398-1401`,
   `src/uplc/codegen_textual.ml:113-117`.
6. Style authorities read: `sections/cabol.md` (full), LOCK (full), FC05
   `ref.cabol:40-90`; grammar doc grepped for any list/untagged datum
   declaration form — none exists (confirms the CBL-26 claim).
7. Precedent verdicts re-confirmed: `reviews/w2-r1/CU-210-helios-escrow-cabol/REVIEW.md`
   (**ACCEPT**, accepted-pending-route); `reviews/w1-r2/CU-040-…-vault-scalus-cabol/REVIEW.md`
   (**ACCEPT**, a6_confirmed true). CU-210/CU-040 artifact shapes spot-checked
   (`:137/:176/:275/:292`; `:157-158`).
8. Programmatic literal audit (python3): 5 hashes vs source, 3 name hex
   decodes, PIC widths — all pass.
9. Mechanical column audit: `grep -c` tabs = 0; 315 col-7 comment lines; 0
   non-comment nonblank lines outside the 7-space margin; 16 Area-A lines.
10. `grep -n "CU-210"` over the artifact: zero matches; CALL-site inventory:
    7 calls, 3 spellings (no read-output-datum-field-int / value-of-mint-asset
    remain).

## 6. What I did NOT check

- The sibling-language rows of VERIFICATION.md (pascard/adabasic/karda/
  cardalog commands and exits) and the sibling artifacts — out of scope for
  this per-artifact cabol verdict; not re-run.
- No corpus code was executed (law); the Helios-0.12.12 encoding adjudication
  rests on reading the vendored compiler source and the repo's own generated
  `deploy/` artifacts, not on running them.
- `_build/install/default/bin/cabol` is the current workspace snapshot, not a
  base-commit rebuild (builds forbidden); its diagnostic matches
  VERIFICATION.md's recorded diagnostic exactly, so the evidence is
  consistent.
- Whether any sanctioned bare-list datum spelling exists in campaign
  documents beyond the authorities searched (LOCK, CBL-09, FC00–FC07, grammar
  doc, accepted corpus precedents) — none found; if a future migration ledger
  entry sanctions one, the artifact's recorded-not-spelled legs are the
  intended upgrade point (banner `:121-125` already says so).
- The `toSchemaJson` whitespace difference (`{"int": 2000000}` vs the
  banner's `{"int":2000000}`) — content-equal JSON; not a claim discrepancy.
