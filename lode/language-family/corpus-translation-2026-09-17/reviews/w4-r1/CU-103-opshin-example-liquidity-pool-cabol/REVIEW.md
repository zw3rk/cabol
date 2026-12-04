# REVIEW — CU-103-opshin-example-liquidity-pool × cabol (W4 round 1)

- **Verdict: REVISE** (three documentation-level corrections, exact text below; the
  artifact's logic, posture and surface need no change). **a6_confirmed: true** —
  every locked-surface form used is authority-sanctioned, and the pre-lock parse
  rejection is reproduced by me and logged in VERIFICATION.md. If the three
  corrections are applied in round 2, this artifact is ACCEPT
  (accepted-pending-route per plan A6).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md). Date
  2026-09-28; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W4 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.cabol`
  (sha256 `09a7fb843ee7e64fa231a981846f2acdf9f6907bead24f12660fd7a34ee06146` —
  verified by me with `shasum -a 256`, matches the ask; 369 lines, read in full).
- **Corpus source of record:** `repositories/OpShin/opshin/870817746fec/examples/smart_contracts/liquidity_pool.py`
  (sha256 `5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9` —
  verified by me, matches the pin; read in full, 643 lines).
- Verdict formed from the artifact, the corpus source, the style authorities
  (style guide `sections/cabol.md`, LOCK `test/family/locked_fc01/family_vesting_claim.cabol`
  sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`
  re-verified by me, FC00–FC07 read in full, grammar spec, Phase 8 ledger) and my
  own runs — never from any translator self-report (bias control, plan §9).
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled
  claims, audited against reality, and credited as nothing else.

## Six rubric classes

### 1. Fidelity (blocking) — PASS

Source = `liquidity_pool.py` (read in full). Every policy-bearing element is traced
or recorded; the total-rejection posture is the recorded CBL-28(b) rung, not a
silent simplification:

- **Purpose: spending.** Source asserts `isinstance(purpose, Spending)`
  (`get_spending_purpose` :604-607, called :615). Artifact: `* purpose: spending`
  (header :8) + `02 SPENDING-INFO USAGE DATA TAG 1.` (:246) as the one purpose
  declaration (LD-C3); no `SCRIPT-PURPOSE.` emission — CBL-04's locked-surface rule
  (the only occurrence of the words is the explaining comment :29-30, same as
  accepted CU-104). The dead `get_minting_purpose` (:598-601, never called) is
  recorded as dead (:26-28).
- **Datum required.** `own_datum_unsafe` (:618) → `IF POOL-DATUM IS NOT OMITTED …
  ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:281, :334-335) — LOCK:47 form.
- **Redeemer dispatch.** PoolAction union (:287-323) with opshin CONSTR_IDs
  SwapAsset=1 / AddLiquidity=2 / RemoveLiquidity=3 / PoolUpgrade=4 →
  `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 2/3/1/4` in matching field
  arities (4/4/5/3 binds, :283-322) and `WHEN OTHER REJECT "UNKNOWN REDEEMER"`
  (:330-332) for the source's `assert False` (:642-643). FC05/CU-012 idiom.
- **Sign guards, correctly oriented.** Add `delta_token_a > 0` (:364) → `IF
  AD-DEPOSIT-A IS NOT GREATER THAN 0 REJECT` (:290-293); Remove
  `delta_liquidity_token < 0` (:383) → `IS NOT LESS THAN 0` (:301-304); Swap
  `delta_token > 0` (:454) → `IS NOT GREATER THAN 0` (:314-317).
- **License gate (:326-345) — recorded gap, verified genuinely inexpressible.**
  I audited each recorded step against the pinned compiler:
  - input at redeemer-driven index: `value-of-input-asset N` requires an integer
    literal N — verified at the base pin (`git show 2c2700dcc…:src/cps/transform.ml`,
    the `OpInteger` match with the "must be an integer literal" error at pin
    lines 2645-2648; same for outputs at 2611-2614);
  - first token name of the input's policy map: I enumerated the full probe
    dispatch table at the pin (lines ~3564-3600: value-of-{output,input,mint}-asset,
    value-spent-of-asset, value-paid-to-pubkey, tx-valid-{from,to}, count-/sum-*
    probes, read-{output,reference-input,input}-datum-field-*, count-signatures-in,
    data-constr-*) — no probe enumerates an input Value's asset names, and the
    datum-field probes additionally require a script-hash operand plus literal
    field index (pin 2792-2795 etc.);
  - byte slice [16:32]: the pinned byte-op table has and/or/xor/complement/shift/
    rotate/test-bit/write-bit/replicate/cons (pin ~3550-3563) — no take/drop/slice;
    shift/rotate preserve length and cannot truncate, so the slice truly has no
    spelling;
  - `bytestring-to-integer` EXISTS at the pin (line 3564, `PByteStringToInteger`)
    and the artifact honestly says "unreachable" (:114-116), not "absent";
  - `before_ext` "spellable (VALIDATE TIME-RANGE … IS BEFORE, CBL-27) but has no
    computable operand" (:116-117) — accurate: `tx-valid-to` exists (pin
    ~2694-2712) but the expiry operand is unreachable per the above.
- **x-y-k / fee math (:362-398, :462-489) — recorded gap; decisive ground TRUE,
  one supporting reason inaccurate (finding F1).** The reserves are the own
  input's token amounts (:156-160, :366-371) — unreachable per the literal-index
  limit above, and the cross-input `value-spent-of-asset` sum substitute is
  correctly refused per accepted CU-104's A2 refusal (a sum is neither necessary
  nor sufficient for the indexed read). Whole-Value add/subtract/compare
  (:24-134) has no surface form — accurate.
- **LP mint checks.** `check_mint_exactly_n_with_name` (:35-43): the `mint[policy]`
  KeyError absence-rejection is restated as the top-level presence census
  (CHECK-LP-MINT-PRESENT :338-353, the accepted CU-084/CU-104 form — CU-084 is a
  *spending* artifact with the identical `MINT-VALUE` view at .cabol:67 and census
  at :98); exact-n quantity and single-token arity (and the inner-map name lookup)
  are the recorded inner-map enumeration gap. `check_mint_exactly_nothing`
  (:46-55) → CHECK-LP-NOT-MINTED via `CALL "value-of-mint-asset" USING LP-POLICY
  LP-NAME RETURNING WS-LP-MINTED` (:362-367, accepted CU-012:277 form), with the
  zero-quantity-entry corner honestly disclosed as diagnostic-only (:155-160
  banner; LIMITATIONS line 16) — the analysis is correct: the source rejects
  name-presence-with-quantity-0, the probe reads 0 either way, and every affected
  leg still rejects.
- **Output restatement / upgrade (:427-437, :513-524, :527-595) — recorded gaps.**
  The tally is the source's own dummy (:203-221 returns an all-Nothing
  PoolUpgradeParams with `proposal_id = last_applied + 1`) and the banner records
  it as pinned, not repaired (:76-78). The value-non-decrease quirk is read
  correctly (:81-83): :593-595 is a tuple expression (missing `assert`) so the
  message is inert, but the call still executes and the helper's internal asserts
  (:24-32) enforce the check — I verified both halves against the source text.
- **check_integrity (:617, :619, :553).** Pinned `opshin/std/integrity.py:8-16`
  shows it checks constructor id, field presence and absence of extra fields —
  the artifact's recording ("structural self-checks … the tagged boundary decode
  enforces those shapes here", :52-54; LIMITATIONS line 18) is accurate and does
  not overclaim equivalence.
- **No signer gate / no parameters** in the source (:610 takes only the context) →
  artifact has no VALIDATE SIGNATURE and no CBL-30(3) placeholder (:55-57) —
  consistent.
- **Net acceptance relation.** "Accepts nothing — strictly stronger than the
  source" (:167-175; LIMITATIONS line 20): verified — every EVALUATE arm ends in
  REJECT, the file contains no ACCEPT, and the CBL-28(b) justification (accepting
  without the license gate would authorise unlicensed transitions; without the
  tally core, unverified governance) matches the source's structure. Rejection
  precedence deviation (expressible guards run before the fail-closed reject;
  the source licenses first) is disclosed as diagnostic-only (:161-165) — correct,
  acceptance is empty either way.

### 2. Surface legality (blocking) — PASS

Every form is attested by LOCK, an FC canonical file, the grammar, or an accepted
prior-wave artifact:

- LOCK-verbatim: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` (:219 = LOCK:10),
  `02 TX-INFO USAGE DATA TAG 0.`, `03 FILLER USAGE DATA. *> …` inline tails,
  `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`,
  `03 SPENDING-REF USAGE DATA TAG 0.`, `04 TX-ID PIC X(32) USAGE BYTE-STRING.`,
  `04 TX-INDEX USAGE INTEGER.`, `03 … USAGE DATA TAG 0 OPTIONAL.`,
  `IF … IS NOT OMITTED` (LOCK:10-47). TxInfo positional layout (16 slots, mint at
  slot 5, treasury amount/donation last) matches LOCK's comments exactly.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (:229) and the census
  `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE` (:346, exactly
  73 columns, byte-identical to CU-104:154) — accepted CU-104:120/154, and the
  spending-side combination is directly attested by accepted pilot CU-084
  (.cabol:8 purpose spending, :67 the same declaration, :98 the census). The
  lane's uncertainty (2) ("spending-side combination unexercised") is resolved by
  CU-084 — no change needed.
- `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER … END-EVALUATE` on the
  REDEEMER — FC05:68-88 (construct) + accepted CU-012:255 (matching on REDEEMER
  specifically). Per-arm WS-BIND groups — FC05:44-56. `USAGE DATA` bind leaves
  among COMP-5s — CU-012:184. `IS NOT GREATER THAN` — CU-012:273. `ADD 1 TO`,
  `PIC 9(2)` counters — FC03:52-61. `CALL "value-of-mint-asset" … RETURNING` with
  a bare datum-leaf operand — CU-012:277-279 (LD-C4 probe table confirmed at the
  pin). Bare references LP-POLICY/LP-NAME at level 06 follow CU-012's bare
  DONATION-POLICY (level 04) idiom; names are unique in the file, COBOL resolves
  by unique name, and the lane disclosed the depth as uncertainty (1) — legal,
  no counter-rule in LOCK/authority/style guide; the deeper 05/06 nesting under
  the OPTIONAL datum is a depth extension of LOCK's attested 04-level pattern
  with standard COBOL level numbers.
- Layout: no tabs (grep count 0); `*` comments at col 7; sentences at col 12+;
  the 87-column banner line (:6, the sha256 line) is the identical convention of
  accepted CU-012/CU-104 (both max 87 on the same line).
- No FC04 minting forms, no `MINTING-POLICY-OF`, no v3-pragma-plus-mint-forms
  composition issue (spending artifact); no invented syntax, no host-language
  paths, no imports, no embedded UPLC (A7 clean).
- **The parse rejection is the A6 evidence, not a defect:** my run (below) fails
  at :219:36 on the LOCK-attested `USAGE DATA TAG 0` form with
  `Error: Unknown keyword '0'` — the same text and column the style guide
  documents for LOCK itself at 10:36 (sections/cabol.md §"Surface-baseline
  caveat").

### 3. Idiomaticity (quality) — one finding (F3)

Reads like the canonical set: FC05-style long banner documenting datum/redeemer
shapes (:32-57), numbered policy steps (:272-280), CU-012 banner conventions,
verb-noun paragraphs (VALIDATE-POOL-ACTION, CHECK-LP-MINT-PRESENT,
CHECK-LP-NOT-MINTED), WS- scratch prefixes, distinct REJECT literals per branch
(CBL-07). One precedent-hygiene finding (F3 below).

### 4. Honesty (blocking) — one failed claim audit (F1), two citation defects (F2) → REVISE, not REJECT

No overstated fidelity (the artifact overstates nothing about itself; the net
acceptance sentence is exact), no missing limitation (every source leg I
inventoried has an entry), no fake verification data (VERIFICATION.md's parse
record matches my own reproduction byte-for-byte on exit code and diagnostic).
But the audit of LIMITATIONS/banner claims found one false capability claim
about the surface (F1) and two citation drifts (F2) — these are exactly
repairable documentation corrections, so the verdict is REVISE per the rubric
(REJECT is reserved for overstated fidelity / missing limitations / fake data).

### 5. License/provenance (blocking) — PASS

Header (:1-12) carries unit id, corpus row CC-0103, repo OpShin/opshin, pin
870817746fec…, path, source sha256 (re-verified by me), license MIT (permissive —
A8 clean), purpose, base commit 2c2700dcc…, date 2026-09-28, lane
w4-cu-0103-cabol, reviewer `queued` — correct for a round-1 artifact (the
queued-plus-reviewer-id form is only for artifacts already through an earlier
round). SOURCE.md's cabol section matches the artifact header; CONTRACT-ID
CU-103-LIQUIDITY-POOL derives from the unit id (CBL-20); AUTHOR/DATE-WRITTEN
present (CBL-03).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (cabol §) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced it:
`_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-103-opshin-example-liquidity-pool/CU-103-opshin-example-liquidity-pool.cabol`
from the repo root → **exit 1**, first line
`…CU-103-opshin-example-liquidity-pool.cabol:219:36: …CU-103-opshin-example-liquidity-pool.cabol:219:36: Syntax error`,
then `Error: Unknown keyword '0'` — matching the recorded diagnostic (its
truncated tail `examples/corpus-idiomatic/c` matches the doubled path of that
first line) and the ask's expected first diagnostic. Mechanical state agrees
with the pre-lock law (all five routes speak the pre-lock surface at the base).

## Findings (exact corrections for the round-2 lane)

**F1 — false surface-capability claim inside the math gap (class 4; banner
:121-125 and LIMITATIONS.md cabol § line 11).** The claim: "opshin Fraction
arithmetic and floor/ceil (137-149) have no locked spelling (CBL-25: integers
only)". Audited against the authorities: CBL-25's bullet bans "Floating point /
decimals" only (sections/cabol.md:264-265); the grammar sanctions integer
division — `<compute-statement> ::= COMPUTE <identifier> = <arithmetic-expression>`
(docs/CABOL - Formal Grammar Specification.md:143) with
`<term> ::= <factor> { ( * | / ) <factor> }` (:196) — and
`floor_fraction = a.numerator // a.denominator` (source :148-149) is therefore
spellable as `COMPUTE X = A * B / C` (the W4 sibling CU-010 exercises exactly
that shape at .cabol:355 — not precedent, but the grammar is an authority).
opshin Fraction arithmetic is integer cross-multiplication, likewise spellable.
The gap's decisive ground is separately true and verified by me (reserves are
the own input's asset amounts at a redeemer-driven index; `value-of-input-asset`
literal-index-only at the pin; the sum substitute correctly refused per accepted
CU-104 A2; whole-Value algebra absent), so the fail-closed posture and the net
acceptance relation are unaffected. **Correction:** in both the banner and
LIMITATIONS, re-ground the x-y-k/fee math gap solely in the unreachable operands
and the absent whole-Value algebra; delete the "Fraction arithmetic and
floor/ceil have no locked spelling (CBL-25: integers only)" clause or reword to
"decimals/floating point are banned (CBL-25); integer arithmetic incl. division
is grammatical but has no reachable operands here".

**F2 — citation drift against the declared pin (class 4; banner :104-111 and
:37-40).** The banner declares the expressibility basis "at the base pin" and
cites "transform.ml 2686-2691" for the input-asset literal-index requirement.
Verified: at base 2c2700dcc that requirement sits at transform.ml:2645-2648
(extracted via `git show`; the outputs twin at 2611-2614); 2686-2691 is the
current working tree's numbering (src/cps/transform.ml:2691 today) and at the
pin that range covers value-of-mint-asset/tx-valid-from. Same family: the
banner cites "std/fractions.py 22-25" for Fraction = Constr 1, but the pinned
definition is at opshin/std/fractions.py:31-34 (22-25 is the import block;
CONSTR_ID = 1 verified at :32). **Correction:** cite the pin's ranges
(transform.ml:2645-2648) or mark the current-tree numbering as such, and cite
fractions.py:31-34.

**F3 — precedent attributed to a same-wave sibling (class 3; banner :152-154 and
LIMITATIONS.md cabol § line 19).** "the CU-010 disclosure idiom" for the
S9(18) COMP-5 sign-guard bounding: CU-010 is a W4 sibling (its header:
`lane: w4-cu-0010-cabol`, dated 2026-09-28, its review is this same round),
outside the ask's precedent set (pilot + accepted W1–W3). The disclosure
substance stands independently on CBL-22. **Correction:** cite CBL-22 (and an
accepted W1–W3 artifact disclosing the same bounding, if one is wanted) instead
of CU-010.

**Resolved non-finding (recorded so the round-2 lane does not "fix" it):** lane
uncertainty (2) called the spending-side MINT-VALUE view "unexercised" — it is
directly attested by accepted pilot CU-084 (.cabol:8/67/98). No change required.

**Cross-language observation (not scored against this artifact; for the
controller / pascard reviewer):** the pascard section of the unit LIMITATIONS
(line 37) calls :593-595 "dead code … nothing added in its place", while the
cabol banner (:81-83) correctly notes the call still executes and only the
assert-message is inert. The cabol reading matches the source text; the pascard
wording appears to understate the check. Out of my language lane; flagged only.

## Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source → `09a7fb84…06146` and
   `5cb8cace…be8a9`, both matching the ask/pins.
2. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at
   219:36, `Error: Unknown keyword '0'` (full first lines quoted in §6).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol` → matches
   the style-guide pin `e04afa5e…79e3c`.
4. `git show 2c2700dcc…:src/cps/transform.ml` (read-only extraction, 5787
   lines): verified the literal-index requirements (2611-2614, 2645-2648),
   value-of-mint-asset (2675-2690), tx-valid-to (≈2694-2712),
   bytestring-to-integer (3564), the byte-op block (≈3550-3563, no slice), and
   the full probe dispatch table (≈3564-3600). Cross-checked current-tree line
   2691 for F2.
5. Read in full: the artifact, the corpus source, the style guide, the rubric,
   LOCK, all eight FC00–FC07 ref.cabol files, CU-104 and CU-012 artifacts;
   targeted reads/greps of CU-107, CU-040, CU-010, CU-084, and the pinned
   opshin std fractions.py / integrity.py.
6. Layout checks (grep/awk): zero tabs; col-7 comment discipline clean; Area B
   sentence starts; census line exactly 73 columns; 87-col banner line matches
   the CU-012/CU-104 convention.
7. Grammar check: COMPUTE and `<term> { ( * | / ) }` productions at
   docs/CABOL - Formal Grammar Specification.md:143,196-199.
8. Precedent verdicts (read from the dossiers' REVIEW.md headers): w2-r1
   CU-012-cabol ACCEPT; w3-r1 CU-104-cabol ACCEPT (accepted-pending-route,
   a6 true); w3-r1 CU-107-cabol ACCEPT. CU-010 and CU-153 headers show
   `w4-cu-…-cabol` lanes → not precedent.
9. Phase 8 ledger: LD-C3 and LD-C4 present
   (lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json,
   actions 4-5).

## What I did NOT check

- No dune build / make (forbidden by the ask). The parse used the prebuilt
  `_build/install/default/bin/cabol` symlink (→ src/cabol.exe); I did not verify
  which source commit that binary was built from — VERIFICATION.md calls it a
  "snapshot copy", my reproduction matches its record, and the failure mode
  matches the style guide's documented LOCK behaviour at the same base, so the
  A6 evidence stands with this binary-provenance caveat recorded.
- Did not execute any corpus code; the corpus tree was used read-only
  (sha256 + file reads).
- Did not review the unit's pascard/adabasic/karda/cardalog artifacts or score
  their LIMITATIONS sections (per-artifact review; cabol lane only). The
  pascard :593-595 wording discrepancy is flagged above, not scored.
- Did not verify SOURCE.md's controller-level "90/90 provenance_ok" sentence
  (no per-lane evidence in reach); the cabol row's provenance was re-verified
  directly instead.
- Did not check the committed-vs-working-tree state of the artifact beyond the
  sha256 match against the ask (git used read-only; no writes anywhere outside
  this dossier).
