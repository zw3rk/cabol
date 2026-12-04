# REVIEW — CU-050-projected-nft-whirlpool x cabol (W3 round 1, campaign plan T-21)

**VERDICT: REVISE** — one blocking finding (F-1, fidelity: an undisclosed
weakening of the full-withdraw address leg, plus a banner "exact" claim that
overstates it). **a6_confirmed: true** — every locked-surface form in the
artifact is authority-sanctioned, and the pre-lock parse rejection is
reproduced by me and logged in VERIFICATION.md (§4). With F-1's correction
applied (a disclosure-only edit; the surface cannot check the missing leg),
the artifact is acceptable as **accepted-pending-route**. Non-blocking
observations O-1..O-3 carry no revise-round cost beyond the same edit.

Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
packet section 2). Date 2026-09-27 (campaign record date; session ran
2026-09-28). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
W3 review round 1. Independence: the translator's self-report was not in the
repo and was not requested; SOURCE.md/LIMITATIONS.md claims were audited
against reality and credited as proof only where I re-verified them.

## 0. Objects under review (hashes verified this session)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol`
  — `shasum -a 256` → `e4a3368aa26a6d1db770e148c3937aa05ef5482a55e688c7528089be4113eddf`
  (= the ask's pin). Read in full (590 lines).
- Source of record:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/PaimaStudios/projected-nft-whirlpool/53f8840c2535/cardano/validators/hololocker.ak`
  — `shasum -a 256` → `b0189eed56c95664b8a3d73e78a7dc93076cc620fc71b560ba7dc64d6546b813`
  (= expected). Read IN FULL (436 lines). Never executed; corpus tree untouched.
- Companions audited (not credited as proof): unit `SOURCE.md`,
  `LIMITATIONS.md`, `VERIFICATION.md`.
- Corpus row re-verified: `…/catalogue/tables/contract_catalogue.csv:51`
  (CC-0050, Aiken, Projected NFT Whirlpool, Script purpose "Minting +
  spending", category NFT / interoperability, PaimaStudios repo). License
  verified at the pin: `…/53f8840c2535/LICENSE` lines 1-3 = "MIT License /
  Copyright (c) 2023-Present dcSpark" (A8 clean).
- Authorities: style guide `sections/cabol.md` (read in full, rules CBL-01..30);
  LOCK `test/family/locked_fc01/family_vesting_claim.cabol` read + sha256
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (= guide
  pin); FC03/FC05 `ref.cabol` read; Phase 8 HTML sha256
  `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (= pin);
  `phase8-action-ledger.json` present. Probe semantics verified **at the base
  pin** via `git show 2c2700dcc:<file>` (the artifact's claims are pinned
  there). Two post-base commits touch these files (`d173a3d92` DEF-B-09,
  `2e3f0ecd8` DEF-B-03) — noted, not audited at HEAD; irrelevant to the pin.

## 1. Fidelity (class 1) — one blocking finding

Traced every policy-bearing literal/branch/operator of `hololocker.ak` spend
(mint arm 203-247 dropped, honestly recorded — see class 4):

- `minimum_lock_time = 300000` (source :75) → `WS-MIN-LOCK … VALUE 300000`
  (artifact :221), `ADD WS-MIN-LOCK TO WS-EXPECTED-FHL` (:495-496) ✓.
- `ada_policy`/`ada_token_name` = "" (:77-79) → `WS-ADA-POL/NAME PIC X(1)
  VALUE x""` (:210-211) — accepted W2 precedent `CU-007…cabol:127-128`,
  `CU-008…cabol:146-147` ✓.
- PKH owner (:113-116) → `VALIDATE SIGNATURE OF WS-OWNER-PKH USING TX-INFO OF
  SCRIPT-CONTEXT` (:386-387; LOCK:48-49 form; WS-operand precedent
  `CU-007…cabol:231`) ✓.
- NFT owner (:119-131) → redeemer field-1 Some (tag 0) check (:398-403) +
  `value-spent-of-asset == 1` (:404-409); the per-input→total proxy is
  disclosed (LIMITATIONS cabol line 15; banner :156-159) — verified against
  the base-pin helper (no credential filter, folds all inputs:
  `transform_v3_helpers.ml` `value_spent_of_asset_lookup` doc) ✓.
- Receipt owner (:134-157) → burn `== -1` via `WS-NEG-ONE` (:415-424);
  Locked rotation: `new_receipt_owner` Some + mint `== +1` + next owner
  (:425-445); Unlocking keeps owner, other status tags rejected (:446-453);
  `ScriptCredential(policy)=payc` (:137) restated as the `WS-OWN-HASH`
  disclosed placeholder + census (LIMITATIONS line 23; CBL-30(3), CU-084 r2
  spelling — style guide sanctions it verbatim) ✓.
- Locked branch (:163-187) → `tx-valid-to` (:494), FHL = upper + 300000
  (:495-496), partial flag fail-closed (:501-504, disclosed LIMITATIONS line
  11), Unlocking-output datum pins: status tag 1 (:515-519), owner preserved /
  new receipt (:524-546), out_ref == SPENDING-INFO (:551-566), FHL
  (:569-574) ✓ — all match the source's constructed datum (:169-176).
- Full-withdraw ADA `in <= out` (:352-353) → `WS-IN-ADA > WS-OUT-ADA` reject
  (:580-588); pooling over script outputs disclosed weaker (LIMITATIONS line
  18) ✓; native-token conservation (:355) recorded gap (line 12) ✓;
  dict-shape ADA-present patterns (:288-306/:336-348) recorded gap (line 13) ✓.
- Unlocking claim (:189-196) → `data-constr-field-int(WS-STATUS,1) <=
  tx-valid-from` (:480-485) ✓; infinite-bound probe error = expect Finite,
  disclosed (line 19) ✓ — verified: base-pin `transform.ml:2690-2715` doc
  "Errors at runtime if the bound is NegInf / PosInf".
- Redeem decode (:59-64) → tag 0 + fields 0/1/2, Bool/Option encodings
  documented and checked (:344-359, :351-355) ✓. Datum presence: typed State
  decode ≡ `IS NOT OMITTED` else REJECT (:315-324; LOCK:47-54 shape) ✓.
- Purpose: dual-purpose source; spending rendered, minting arm dropped with
  the boundary-decode consequence recorded (banner :43-62; LIMITATIONS lines
  9-10) — the honest-recording case the rubric accepts ✓. Header purpose
  token `spending+minting` (artifact :8, SOURCE.md line 20) ✓.

**F-1 (blocking — REVISE).** The full-withdraw address leg — source
`out_address == input_address` (`hololocker.ak:357`; the partial twin :324
sits inside the fail-closed arm) — is restated as the read probe's
payment-credential match only. The base-pin probe
(`transform_v3_helpers.ml:4560+`, `bounded_read_output_datum_field_lookup`,
cited by the banner itself) reads the output address's **payment credential**
and compares the script hash; it never reads a stake credential. Consequence:
an unlocking output at this script's payment credential carrying a different
(or absent) stake credential than the locked input's address passes the
artifact where the source's whole-`Address` equality rejects — an undisclosed
fail-open corner. It is **not** in LIMITATIONS (the address-adjacent entries,
lines 17-18, cover only the first-position and ADA-pooling corners), and the
banner affirmatively over-claims it: "exact on … the full-withdraw address and
ADA legs" (artifact :184-185). The campaign's own accepted precedent discloses
this exact corner class (CU-040 cabol LIMITATIONS line 27: "…needs a full
Address; the datum holds a bare credential"). Rubric class 1: a weakened
policy leg without a limitations entry → REVISE. Exact corrections for the
revise lane:
  1. Add a cabol entry to `LIMITATIONS.md`: the full-withdraw address leg
     (source :357) is payment-credential-only on this surface (the read probe
     matches the script hash; no stake-credential probe exists — CBL-25), so
     outputs at this script with a stake credential differing from the input
     address's pass where the source rejects (fail-open on that component).
  2. Correct the banner's net-relation sentence (:173-191): move the
     full-withdraw address leg from the "exact on" list to the weaker list
     (stake-credential half), e.g. "exact on the payment-credential half of
     the full-withdraw address leg".
  3. Same edit, same disclosure family: the whole-datum-equality entry
     (LIMITATIONS line 14; banner :147-149) should name the **output** datum's
     root Constr tag (State = Constr 0) as unpinned — the probe extracts
     fields without a root-tag check (verified at
     `transform_v3_helpers.ml:4560+`: only the OutputDatum inline wrapper's
     tag is tested), so the tag-0 pin exists only on the input-side boundary
     decode (`WHIRLPOOL-DATUM … TAG 0`, artifact :299).

## 2. Surface legality (class 2) — PASS

- Locked LINKAGE is LOCK-identical where LOCK speaks: `01 SCRIPT-CONTEXT
  USAGE DATA TAG 0.` (:266), `02 TX-INFO … TAG 0` (:267), the 7+7 FILLER /
  `TIME-RANGE USAGE POSIX-TIME-RANGE` / `SIGNATORY PIC X(28) USAGE
  PAYMENT-KEY-HASH OCCURS DYNAMIC` layout (:268-285) = LOCK:10-29 verbatim;
  `02 REDEEMER USAGE DATA.` (:288) = LOCK:31; `02 SPENDING-INFO … TAG 1`,
  `SPENDING-REF … TAG 0`, `TX-ID PIC X(32) USAGE BYTE-STRING`,
  `TX-INDEX USAGE INTEGER` (:290-293) = LOCK:34-37; `WHIRLPOOL-DATUM USAGE
  DATA TAG 0 OPTIONAL` (:299) = LOCK:40. Named `USAGE DATA` leaves (:243-244,
  :252-254, :258-260, :300-301) — accepted W1 precedent
  `CU-040…cabol:172,205,222`.
- No `SCRIPT-PURPOSE.` on the tagged LINKAGE — correct per CBL-04/LD-C3;
  purpose stated in the banner (:8) ✓.
- All 13 CALL probe names exist in the base-pin dispatch table (`git show
  2c2700dcc:src/cps/transform.ml`, table :3568-3601): `count-tx-inputs-at-script`,
  `data-constr-tag`, `data-constr-field-{data,bytes,int}`, `data-equals`,
  `read-output-datum-field-data`, `sum-{input,output}-value-at-script`,
  `tx-valid-{from,to}`, `value-{of-mint,spent-of}-asset`. Field indices are
  integer literals as the probes require (`transform.ml:2939-2944`,
  `:3358-3364`) ✓.
- `FUNCTION EQUALS-BYTES` is in the grammar catalogue (base-pin grammar
  `<function-name>` list, `docs/CABOL - Formal Grammar Specification.md:210`)
  and `IF NOT FUNCTION EQUALS-BYTES(…)` is the accepted-campaign spelling
  (CU-007:236, CU-008:271, CU-013:230, CU-023:276, CU-040:308, CU-106:259,
  CU-123:322 — all W1/W2 accepted) ✓.
- `VALUE -1` on `S9(18) COMP-5` (:219): the base-pin lexer has an explicit
  signed-integer-literal rule (`src/parser/lexer.mll:35-41,157-166`), and my
  parse run consumed line 219 without diagnostic before failing at 266 ✓.
- `ADD <identifier> TO` (:496): accepted precedent `CU-040…cabol:389`
  (`ADD WS-TO TO WS-DEADLINE`) ✓. `CALL … USING <ident> <literal>`:
  `CU-007…cabol:230,235,241` ✓.
- W3 mint-shell concern: N/A — no FC04 mint forms, no v3-pragma composition;
  the mint policy is only textually recorded (banner), which is the sanctioned
  disposition.
- No invented syntax, no host-language paths in code (A7), single
  self-contained file (CBL-24) ✓. Column discipline = LOCK-exact (01 at
  col 8, 02 at col 11, 03 at col 14, 04 at col 17; awk-verified); the two
  comment lines past col 72 (max 87) equal the accepted CU-040/CU-021/CU-007
  convention (also exactly 2 lines, max 87).

## 3. Idiomaticity (class 3) — PASS

Reads like the accepted locked-surface family (CU-040/CU-007): verb-shaped
paragraph names (CBL-20), `WS-` scratch (CBL-21), PIC conventions X(28)/X(32)/
S9(18) COMP-5 (CBL-22), distinct REJECT reasons (CBL-07), Constr tags
documented in the banner per CBL-15, `PERFORM` sub-check structure per FC03.
Probe-dispatch via `data-constr-tag` + nested IF instead of `EVALUATE` matches
the accepted CU-040 shape (its banner: "dispatched in the procedure via CALL
"data-constr-tag"") — no unjustified deviation from accepted precedent found.

## 4. Parse evidence (class 6) — PASS, a6 confirmed

Reproduced exactly as the ask names it, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-050-projected-nft-whirlpool/CU-050-projected-nft-whirlpool.cabol
examples/…/CU-050-projected-nft-whirlpool.cabol:266:36: examples/…/CU-050-projected-nft-whirlpool.cabol:266:36: Syntax error
 266 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Line 266 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the identical
form and diagnostic the style guide's A6 baseline records for LOCK at the base
pin ("exit 1, `Error: Unknown keyword '0'`"). VERIFICATION.md's cabol entry
(exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic first
line `…cabol:266:36: examples/corpus-idiomatic/cardano-2026-`) matches my
reproduction byte-for-byte through its truncation point. Binary used as found
(no build run). **a6_confirmed: true** — sanction (§2) + reproduced-and-logged
rejection (this section) both hold.

## 5. Honesty (class 4) — one overstatement, folded into F-1; no REJECT

I audited every testable SOURCE.md/LIMITATIONS/banner claim:

- Verified TRUE at the base pin: effective-bound adjustment "closed t -> t,
  open t -> t-1 / t+1" (`transform_v3_helpers.ml:2120-2160`,
  `bound_effective_endpoint`: strict lower `+1`, strict upper `-1`);
  infinite-bound probe error (`transform.ml:2690-2715`); read probe
  first-match/inline-asserted/fail-closed (`transform.ml:3349-3374` +
  `transform_v3_helpers.ml:4560+`, `mk_error "no output found at expected
  script-hash"`); `data-equals` returns 1/0 (`transform.ml:2968-2984`);
  mint-quantity "or 0 when absent" (`transform.ml:2672-2690`); census counts
  inputs whose payment credential matches (`transform.ml:2756-2771`); an
  unresolved `VALUE SPACES` hash yields census 0 → reject (fail closed, as
  claimed).
- Source line citations spot-checked against my full read: :75, :195, :142,
  :150, :259, :355, :357, :66-69, :288-306, :313-322 — all accurate.
- One overstatement: the "exact on … the full-withdraw address … legs" claim
  (artifact :184-185) — this is the F-1 correction; it is an analytical error
  on one sub-leg inside an otherwise verifiable and accurate disclosure
  record, not fabricated evidence, a fake verification record, or a
  direction-flip on a whole arm. Campaign precedent treats that class as
  REVISE (CU-017 r1's false "fail-closed" claim was round-1 REVISE; CU-041's
  one-tick fail-open was F-1 REVISE — CBL-27/28 record both). REJECT would be
  inconsistent with precedent for a strictly milder defect.
- **O-1 (non-blocking)**: banner :117 / LIMITATIONS line 19 say the claim
  "accepts one tick **late**" on open bounds. Direction word inverted: with an
  open upper bound the probe returns t-1, the stored wait is one tick short,
  so claims pass one tick **early** (fail-open). The operative disclosures
  ("a one-tick fail-open", "weaker … by one tick on open validity bounds")
  are correct; fix the word in the same revise edit.
- **O-2 (non-blocking, controller carry — not a cabol finding)**: the
  **pascard** section of the unit LIMITATIONS (lines 38, 41) claims the
  pinned source "appears not to compile as-is" because spend's Receipt arm
  "reads `policy` with no binding" (:137,:142,:150). False: `expect
  ScriptCredential(policy) = payc` (`hololocker.ak:137`) is an Aiken
  pattern-match that **binds** `policy`; there is no unbound variable. The
  cabol section makes no such claim; the false source-side statement should
  not survive into the unit record — route to the pascard reviewer.
- **O-3 (non-blocking)**: LIMITATIONS line 25 cites "CU-016's **accepted**
  artifact" for the col-72 comment convention — CU-016 is a W3 round-1
  sibling, not accepted. The convention itself is independently backed by
  accepted W1/W2 artifacts (CU-040/CU-021/CU-007, measured this session), so
  nothing material rests on the mis-citation; correct the label if touched.

## 6. License / provenance (class 5) — PASS

Artifact header (:1-12) and SOURCE.md carry every A1 field: unit id, row
CC-0050, repo, pin `53f8840c…`, path, source sha256 (verified), license MIT
(verified at the pin), base commit `2c2700dcc…`, date 2026-09-27, lane
`w3-cu-0050-cabol` (matches the accepted `w1-cu-0001-cabol` / `w2-cu-007-cabol`
convention), reviewer `queued` — correct for a round-1 artifact (CBL-30(1);
the parenthetical is not a self-fill). A8 clean (MIT; no GPL/AGPL exposure).

## 7. Checks run this session

1. `shasum -a 256` artifact + source (both match pins; §0).
2. Full reads: artifact (590 ln), source (436 ln), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, style guide cabol.md, LOCK, FC03/FC05 refs.
3. Parse gate reproduction (§4): exact ask command, exit 1, diagnostic
   recorded.
4. `git show 2c2700dcc:src/{cps/transform.ml,cps/transform_v3_helpers.ml,
   parser/lexer.mll,"docs/CABOL - Formal Grammar Specification.md"}` — probe
   table, helper semantics, signed-literal rule, function catalogue.
5. Corpus catalogue row + LICENSE-at-pin verification (§0).
6. Authority sha256: LOCK `e04afa5e…`, Phase 8 HTML `454ed2ab…` (both = pins).
7. Precedent greps across accepted W1/W2 artifacts: EQUALS-BYTES, `VALUE x""`,
   `ADD ident TO`, `VALIDATE SIGNATURE OF WS-`, `USING ident literal`,
   named `USAGE DATA` leaves, lane-id spellings.
8. Column/length awk checks vs LOCK and accepted artifacts (§2).
9. `git merge-base --is-ancestor 2c2700dcc HEAD` (yes) and post-pin commits
   touching probe/parser sources (2: `d173a3d92`, `2e3f0ecd8`) — recorded.

## 8. Not checked

- The unit's four sibling-language artifacts and their VERIFICATION.md entries
  (per-artifact verdicts; other reviewers own them).
- SOURCE.md's campaign-wide "120/120 provenance_ok" sentence — no per-lane
  records available to me; only this unit's provenance chain was verified.
- No compile/execution of the artifact or corpus code; no dune/make (ask
  law); the probe-semantics audit is at the base pin (what the artifact
  cites), not at HEAD's post-pin DEF-B-03/B-09 state.
- Locked-surface runtime behavior of the procedure division (the pre-lock
  route rejects at the LINKAGE line before reaching it); those forms are
  judged by sanction + accepted precedent, per A6.
