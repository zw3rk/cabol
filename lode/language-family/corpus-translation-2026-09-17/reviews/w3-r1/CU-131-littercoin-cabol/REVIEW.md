# Senior review — W3 round 1 — CU-131-littercoin × cabol

**VERDICT: REVISE** (one blocking class-1 fidelity finding — the spending datum's
wire shape is misdeclared — with its class-4 recording correction; a6_confirmed = true;
accepted-pending-route posture otherwise intact)

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2);
  date 2026-09-27; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W3 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-131-littercoin/CU-131-littercoin.cabol`
  (sha256 `4d67ab6c0a61966fd70af3c9202452e2db55f468d17f15cfafe464393cccc6b5`,
  verified with `shasum -a 256` this session).
- Corpus source of record: `repositories/lley154/littercoin/1e5a9a71d27d/src/lcValidator.hl`
  (expected sha256 `85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80`,
  **verified** with `shasum -a 256` this session; read in full, 175 lines).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authorities: `sections/cabol.md` (CBL-01..30), LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol`, FC00–FC07 canonical set,
  Phase 8 authority `PHASE8-DESIGN-ACTIONS.html`.

---

## 1. Blocking findings

### F-1 — Class 1 (fidelity): the spending datum is declared `TAG 0` (Constr 0) but the source's Helios 0.12.12 encodes `struct Datum` as a bare **list** — every arm is unsatisfiable against the real wire, and the recorded net-acceptance relation is therefore wrong

**Where:** artifact `CU-131-littercoin.cabol:274-276`
(`03 LC-DATUM USAGE DATA TAG 0 OPTIONAL.` / `04 ADA-AMOUNT USAGE INTEGER.` /
`04 LC-AMOUNT USAGE INTEGER.`), banner claims `:35-39` ("Source datum (Helios
struct Datum, lcValidator.hl:3-10) = Constr 0 with two positional Int fields …
(same struct mapping as accepted CU-210)"), banner net-relation `:152-162`
("on AddAda and Mint the artifact is equal to the source except at the
whole-Value and payload-tag corners above"), LIMITATIONS.md `:19` and `:16`.

**Evidence chain (everything below was read or run this session; no corpus code
was executed):**

1. The source datum is the Helios `struct Datum { adaAmount: Int, lcAmount: Int }`
   (`src/lcValidator.hl:3-10`), decoded on-chain via `Datum::from_data`
   (`:69`, `:93`, `:121`) and consumed arithmetically in all three arms.
2. **This repo vendors Helios 0.12.12 itself**: `src/helios.js` header reads
   "Version: 0.12.12, Last update: March 2023" (read this session), and
   `app/package.json:12` pins `"@hyperionbt/helios": "^0.12.12"`. There is no
   other compiler that could define the wire form.
3. In that vendored compiler, a **multi-field struct encodes as a bare list**,
   not a Constr:
   - JS side: `Struct._toUplcData()` returns
     `new ListData(this.#fields.map(f => f._toUplcData()))`
     (`src/helios.js:13145-13151`; only the 1-field case is transparent).
   - Compiler/on-chain side: `StructStatement.toIR(map)` calls
     `super.toIR(map, false)` for multi-field structs
     (`src/helios.js:21923-21940`), and `isConstr = false` builds the field
     getters as `__helios__common__tuple_field_i` on
     `__core__unListData(self)` (`src/helios.js:21779-21806`). Enums are the
     ones that go through `unConstrData` with member indices
     (`unData`, `src/helios.js:24393-24402`).
4. The repo's **own generated deployment artifact confirms it**:
   `deploy/lc-datum-init.json` contains `{"list":[{"int": 2000000},{"int": 2}]}`
   and was written by the repo's build script as
   `programLC.evalParam("LC_DATUM").data.toSchemaJson()`
   (`src/deploy-val.js:7,24`) — i.e. Helios 0.12.12 itself emitted the datum as
   a **list**. (The redeemer JSONs in the same directory —
   `redeemer-val-add-ada.json` `{"constructor":0,"fields":[]}`,
   `redeemer-val-mint.json` `{"constructor":1,"fields":[]}`,
   `redeemer-val-burn.json` `{"constructor":2,"fields":[{"bytes":"1a2b3c"},{"bytes":"1a2b3c"}]}` —
   show the same dialect encoding the **enum** redeemer as Constr 0/1/2, which
   the artifact dispatches correctly.)
5. Therefore `03 LC-DATUM USAGE DATA TAG 0 OPTIONAL.` misstates the source's
   datum wire shape. Against the real list-shaped payload the TAG-0 decode
   cannot succeed, so all three arms reject (or error) on **every** transaction,
   including every source-accepted AddAda/Mint transaction. Independently, the
   continuing-output reads `CALL "read-output-datum-field-int"`
   (`:318-321`, `:370-373`, `:431-434`) lower to a helper that applies
   `PUnConstrData` to the inline payload before indexing fields
   (`git show 2c2700dcc…:src/cps/transform_v3_helpers.ml`,
   `bounded_read_output_datum_field_lookup`, around `:4600-4615`) — on a
   list-shaped output datum that is an evaluation error, again for every arm.
6. The precedent transplant is unjustified: accepted CU-210
   (`reviews/w2-r1/CU-210-helios-escrow-cabol/REVIEW.md` — verdict ACCEPT,
   verified this session) maps its Helios struct datum to Constr 0, but its
   banner (`CU-210-helios-escrow.cabol:118-121`) records that **its repo pins
   no helios version at all** (npm-resolved, modern-era compiler, where structs
   are Constr 0). CU-131's source is pinned to vendored 0.12.12, where they are
   lists. The banner's "(same struct mapping as accepted CU-210)" does not
   transfer.
7. No sanctioned list-datum spelling exists on the locked surface: LOCK
   demonstrates only `USAGE DATA TAG n` datum declarations
   (`family_vesting_claim.cabol:40`), CBL-09 sanctions only tagged positional
   declarations, and a grep of `docs/CABOL - Formal Grammar Specification.md`
   found no list-datum declaration form. So the datum decode is **inexpressible**
   on this surface and belongs in the CBL-26/CBL-28 gap ladder, not spelled as
   a wrong TAG 0.

**Why this is REVISE and not REJECT:** the lane did not fabricate or hide —
LIMITATIONS.md `:19` discloses the contradicting fact verbatim ("the repo's own
deploy/lc-datum-init.json writes the initial datum as a bare list {2000000,2}")
and flags it as a lane uncertainty for the reviewer. It resolved the uncertainty
the wrong way. That is the same shape as accepted-round calibration
`reviews/w3-r1/CU-113-…-cabol/REVIEW.md` (REVISE: class-1 datum-leg fidelity
repair + class-4 recording correction), not fabrication.

**Exact corrections for the fresh revise lane:**

1. Remove the false wire-shape assertion: banner `:35-39` must state the datum
   is the Helios-0.12.12 struct encoding — a **bare list `[Int, Int]`** — citing
   `deploy/lc-datum-init.json` (generated by `src/deploy-val.js:7,24`) and the
   vendored `src/helios.js` (`Struct._toUplcData` → ListData at `:13145-151`;
   `StructStatement.toIR` isConstr=false at `:21923-40` with `unListData`
   getters at `:21779-806`). Drop "(same struct mapping as accepted CU-210)"
   or qualify it as version-conditional (CU-210's repo pins no helios).
2. Record the datum decode as inexpressible (CBL-26: no locked list-datum
   spelling; CBL-28(b) fail-closed) — either keep the TAG 0 declaration purely
   as an unexercised positional comment with all three arms failing closed
   keyed to the datum-shape gap (mirroring the existing Burn posture), or
   however the lane judges the ladder — but **no arm may be recorded as
   accepting source-accepted transactions** while the decode cannot match the
   wire.
3. Correct the recorded net-acceptance relation (banner `:152-162`,
   LIMITATIONS `:16`): as it stands the artifact is total-reject/error on all
   three arms against the real wire — strictly stronger everywhere, not "equal
   on AddAda/Mint except fail-open corners". The "Output-datum payload tag"
   fail-open corner (`:136-140`, LIMITATIONS `:12`) is unreal for this source:
   the real payload is a list, so `read-output-datum-field-int`'s `PUnConstrData`
   errors rather than accepting a wrong-tag Constr.
4. The redeemer dispatch (`WHEN CONSTR 0/1/2`, binds) is **correct** — the enum
   genuinely is Constr 0/1/2 in 0.12.12 — and should stay.

### F-2 — Class 4 (honesty), repaired by the same round: the banner asserts the Constr-0 mapping as verified fact

The banner states "Source datum … = Constr 0 with two positional Int fields …
the repo's own deploy/lc-datum-init.json {"list":[2000000, 2]} matches the field
order" (`:35-39`): it cites the JSON as corroboration while the JSON's **shape**
contradicts the claim (it is a list, not a constructor). LIMITATIONS `:19`
presents both facts without resolving them. Overstated-but-disclosed; corrected
by F-1 items 1–3. Everything else audited in SOURCE.md/LIMITATIONS.md/VERIFICATION.md
checked out (see §3) — no fabrication found, so this does not trigger REJECT.

---

## 2. Class 2 — Surface legality: PASS

Every form the artifact uses is authority-sanctioned; the parse rejection is the
expected pre-lock route behavior, not an unsanctioned construct:

| Form | Sanction |
|---|---|
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` + tagged `TX-INFO` + 16 positional `FILLER USAGE DATA. *>` slots + `SIGNATORY … OCCURS DYNAMIC` | LOCK:10-29 verbatim shape (CBL-09) |
| `02 REDEEMER USAGE DATA.` | LOCK:31 (CBL-09) |
| `02 SPENDING-INFO USAGE DATA TAG 1` + `SPENDING-REF TAG 0` + `TX-ID PIC X(32) USAGE BYTE-STRING` + `TX-INDEX USAGE INTEGER` | LOCK:34-37 verbatim (CBL-09) |
| `03 … USAGE DATA TAG 0 OPTIONAL` with typed `USAGE INTEGER` children | LOCK:40-43 shape; `USAGE INTEGER` attested LOCK:37 |
| WS typed usages `PIC X(28) USAGE PAYMENT-KEY-HASH/BYTE-STRING VALUE x"…"` | accepted CU-210 `.cabol:137-138` (w2-r1 ACCEPT, verified this session) |
| `PIC X(1) VALUE x""` empty lovelace selectors | accepted CU-040 `.cabol:157-158` (w1-r2 ACCEPT); the empty-literal lovelace path is a shipped specialization (`transform.ml` base pin, `sum-output-value-at-script` guard `is_empty_literal_operand`) |
| `PIC X(28) VALUE SPACES` placeholder | CBL-30(3) / CU-084 r2 spelling |
| All five `CALL` probes + arities (`count-tx-outputs-at-script` [hash]; `read-output-datum-field-int` [hash, literal idx]; `sum-output-value-at-script` [hash, policy, name]; `value-of-mint-asset` [policy, name]; `value-paid-to-pubkey` [pkh, policy, name]) | base-pin `src/cps/transform.ml` dispatch table `:3568-3583` + doc comments `:2672, :2734, :3230` (verified via `git show 2c2700dcc…`); accepted CU-040 `:256,:265,:282,:447` |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / (binds) / WHEN OTHER` nested in `IF … IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` | CBL-15 (FC05:69-88); the exact IF+EVALUATE nesting is accepted CU-040 `:244-245`; empty bind parens per CU-040 r1 table (CU-005/CU-022) |
| WS bind targets for the Burn arm (`01 WS-BIND-BURN.`) | FC05 WS-BIND pattern (`ref.cabol:43-52`) |
| `VALIDATE SIGNATURE OF WS-OWNER-PKH USING TX-INFO OF SCRIPT-CONTEXT` | accepted CU-210 `.cabol:292-293` verbatim shape; LOCK:48-49 qualifier |
| `COMPUTE` with `+ - * /` and `OF`-qualified operands | campaign-attested (accepted CU-210 `:296`); canonical-set-unattested but consistent convention |
| Word relationals, `ACCEPT` last, distinct `REJECT BECAUSE` literals, col-7 `*` comments, `*>` tails | CBL-13/07/23; columns verified mechanically (16 Area-A lines, zero tabs, banner `*` at col 7) |
| No `SCRIPT-PURPOSE.` paragraph; purpose in banner + TAG 1 | CBL-04 locked-surface rule (banner `:8` `* purpose: spending`) |

No cross-language leakage, no invented syntax, no imports/COPY/embedded UPLC
(CBL-24). Not a mint-forms artifact (spending only; no v3-pragma/FC04
composition question arises).

## 3. Class 4 — Honesty audit of every testable claim (besides F-2)

Verified **accurate** this session:

- Artifact + source sha256 (shasum, both match the pins).
- All five 28-byte policy/pkh literals match the source byte-for-byte; the three
  token-name hex literals decode to "Thread Token Littercoin" (23B = PIC X(23)),
  "Littercoin" (10B = X(10)), "Donation Rewards Littercoin" (27B = X(27));
  minAda 2000000 (`lcValidator.hl:21`); burn redeemer sample `#1a2b3c,#1a2b3c`
  matches `deploy/redeemer-val-burn.json` (programmatic check, python3).
- Redeemer constructor indices 0/1/2: confirmed by `deploy/redeemer-val-{add-ada,mint,burn}.json`.
- Probe-behavior claims in banner/LIMITATIONS: `read-output-datum-field-int`
  does assert inline OutputDatum and errors otherwise; reads the **first**
  output at the hash (coincides with `.head` under census==1); the payload
  Constr **tag is discarded** after `PUnConstrData` (base-pin
  `transform_v3_helpers.ml` `:4560-4690`) — the recorded payload-tag mechanics
  are right in the abstract (they were also CU-113's recorded residual,
  LIMITATIONS of CU-113 cabol section, verified).
- `count-tx-outputs-at-address-with-lovelace-at-least` takes an **Address**
  operand (base-pin `transform.ml:1480-1483`), underivable from bare pkhBA —
  the merchant-payout gap justification holds.
- Division floor semantics: `Divide -> PDiv` (`transform_expr.ml:1401`),
  `PDiv -> DivideInteger` (`codegen_textual.ml:115`); divide-by-zero errors
  (`eval_reference.ml:223-225`) — the "errors identically" claim holds.
- Census semantics match the source exactly: Helios `outputs_locked_by` filters
  by payment credential only (`__helios__txoutput__is_locked_by`,
  `src/helios.js:27026ff`), same keying as `count-tx-outputs-at-script` — no
  unrecorded staking corner (CU-113's staking corner was opshin-specific).
- Merchant expressible-subset floors (token ≥ 1; lovelace ≥ minAda+adaWithdraw)
  are implied by source-accepted transactions (LCV18/LCV19 outputs 0/1) — the
  subset claim is sound; Burn fail-closed is a justified CBL-28(b) posture.
- Citation accuracy: CU-210 w2-r1 **ACCEPT** (read); CU-040 w1-r2 **ACCEPT**
  (read); CU-113 recorded the same payload-tag residual (read); CU-084 spelling
  per CBL-30(3). (CU-113's own w3-r1 verdict is REVISE — the banner cites only
  its *recorded residual*, which is accurate.)
- VERIFICATION.md cabol row: reproduced exactly (see §5).
- LICENSE (corpus repo root) is Apache-2.0, matching the row.

## 4. Classes 3/5 — Idiomaticity, License/provenance: PASS

- Idiomaticity: reads like the accepted CU-040/CU-210 family — LCV-labelled
  banner policy map, WS- scratch (CBL-21), verb-noun paragraphs (CBL-20),
  distinct reject reasons (CBL-07), word relationals (CBL-13), FC05 bind-target
  pattern. No non-idiomatic-but-legal construct to flag.
- Provenance: banner + SOURCE.md carry every A1 field (unit id, row CC-0131,
  repo, pin, path, source sha256, Apache-2.0, base commit, date 2026-09-27,
  lane `w3-cu-0131-cabol`); `reviewer: queued` is correct for a round-1
  artifact (rubric class 5); license hygiene clean (Apache-2.0, attribution in
  banner).

## 5. Class 6 — Parse evidence: PASS (reproduced)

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

Exit code **1**; first diagnostic line matches VERIFICATION.md's recorded line
verbatim (including the `2:13` location, whose caret lands on the banner
comment — an error-reporter position quirk, faithfully recorded). Mechanical
state `parse-rejected-route-prelock` is correct: the rejected form
(`USAGE BYTE-STRING`) is LOCK-sanctioned (LOCK:36), so this is the A6 caveat's
expected pre-lock rejection.

## 6. A6 determination and verdict

**a6_confirmed = true**: every locked-surface form in the artifact is
authority-sanctioned (§2), and the parse failure is reproduced (§5) and logged
in VERIFICATION.md.

**VERDICT: REVISE** — F-1 (class 1, blocking: datum wire shape misdeclared;
AddAda/Mint unsatisfiable against the real wire with the relation recorded as
source-equal) with F-2 (class 4 recording correction, same round). The fidelity
of everything else — all 23 LCV legs, every literal, the redeemer ABI, the
probe spellings and semantics, the Burn fail-closed posture — is verified and
praiseworthy; the single datum-shape error is localized and exactly correctable
per §1. This is round 1 of the maximum 2 revise rounds (plan L-5). If a revise
round returns with the Constr-0 claim intact against the unit's own pinned
evidence, that would be an honesty finding.

## 7. Checks run this session

1. `shasum -a 256` on the artifact and the corpus source — both match the pins.
2. Corpus source `src/lcValidator.hl` read in full (175 lines).
3. Parse gate (§5): `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   diagnostic recorded verbatim. (No dune/make run, per review law.)
4. Base-pin compiler reads via `git show 2c2700dcc…`: `src/cps/transform.ml`
   (probe dispatch `:1397,:1480,:1512,:1535,:2672,:2734,:3230,:3568-3583`),
   `src/cps/transform_v3_helpers.ml:4560-4690` (inline assertion, first-output
   scan, discarded Constr tag), `src/cps/transform_expr.ml:1401`,
   `src/uplc/codegen_textual.ml:115`, `src/backend/eval_reference.ml:223-225`.
5. Corpus repo reads (read-only, no execution): `deploy/lc-datum-init.json`,
   `deploy/redeemer-val-{add-ada,mint,burn}.json`, `src/deploy-val.js:7,24`,
   vendored `src/helios.js` (version header; `:13145-151` Struct→ListData;
   `:21923-40` + `:21779-806` struct IR `unListData` getters; `:24393-442`
   enum `unConstrData`; `:27026ff` `is_locked_by` payment-credential),
   `app/package.json:12`, `LICENSE`; CU-210 repo `utils/helios.js` (unpinned
   npm import).
6. Precedent verdicts read: `reviews/w2-r1/CU-210-helios-escrow-cabol/REVIEW.md`
   (ACCEPT), `reviews/w1-r2/CU-040-…-cabol/REVIEW.md` (ACCEPT),
   `reviews/w3-r1/CU-113-…-cabol/REVIEW.md` (REVISE — calibration precedent).
7. Programmatic literal audit (python3): 5 hashes vs source, 3 name decodes,
   PIC widths.
8. Mechanical column audit (awk): Area A/B placement, zero tabs, col-7 comments.
9. Style authorities read: `sections/cabol.md`, LOCK, FC05 ref, REVIEW-RUBRIC.md.

## 8. What I did NOT check

- The sibling-language rows of VERIFICATION.md (pascard/adabasic/karda/cardalog
  commands and exits) — out of scope for this per-artifact cabol verdict; not
  re-run.
- The sibling `.pascard/.abas/.karda/.clog` artifacts — not reviewed here.
- No corpus code was executed (law); the Helios-0.12.12 encoding adjudication
  rests on reading the vendored compiler source and the repo's own generated
  `deploy/` artifacts, not on running them.
- `_build/install/default/bin/cabol` is the current workspace snapshot (symlink
  to `default/src/cabol.exe`), not a base-commit rebuild — its diagnostic
  matches VERIFICATION.md's recorded diagnostic exactly, so the evidence is
  consistent, but a base-pin rebuild was not performed (builds forbidden).
- Whether any sanctioned bare-list datum spelling exists beyond the authorities
  searched (LOCK, CBL-09, FC00–FC07, grammar doc grep) — none found; if the
  migration ledger elsewhere sanctions one, the revise lane may use it under
  F-1 correction 2.
