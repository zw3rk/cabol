# REVIEW — CU-020-cardano-foundation-template-factory-scal x cabol (W3 review round 1, campaign plan T-21)

**VERDICT: REVISE** (**a6_confirmed: true**; mechanical state parse-rejected-route-prelock
reproduced and logged; two blocking findings, both repairable with exact corrections —
F-1 class 1 fidelity/A2, F-2 class 4-adjacent honesty recording/CBL-28). This is round 1
of the ≤2 revise-round law (plan L-5); the corrections below go to a fresh revise lane.

Reviewer identity: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
Review date 2026-09-27; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(verified ancestor of HEAD: `git merge-base --is-ancestor 2c2700dcc… HEAD` → true).
Reviewer is not the author lane (`w3-cu-0020-cabol`). No translator self-report was
requested, reconstructed, or consulted (bias control, plan §9); the unit companions were
audited as claims, never credited as proof.

Artifact reviewed (sha256 `c5cd5e7a7196a49604e274fafe6bb2707773edec94ba417e01528475c19bd8cd`
— re-verified this session with `shasum -a 256`, matches the ask's pin; 276 lines):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.cabol`.

Source of record read IN FULL and hash-verified this session (sha256
`610261602ee2859b0abaf770b2515c2dc3f4e41be63733ffed845a4bed1fe846`, matches the corpus
expectation): `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/factory/fullstack/scalus/Factory.scala`
(205 lines). All line citations "Factory.scala:N" below are from that read.

---

## Checks run (this session, exact commands)

1. `shasum -a 256 <Factory.scala> <artifact>` → source
   `61026160…1fe846` ✓ (matches SOURCE.md:9 and the ask); artifact `c5cd5e7a…1bd8cd` ✓.
2. **Parse gate (A5/A6), run as the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:**
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.cabol`
   → **exit 1**; first diagnostic line:
   `examples/corpus-idiomatic/cardano-2026-08-29/CU-020-cardano-foundation-template-factory-scal/CU-020-cardano-foundation-template-factory-scal.cabol:163:36: examples/corpus-idiomatic/cardano-2026-08-29/…:163:36: Syntax error` … `Error: Unknown keyword '0'` at the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line (artifact:163).
   This **exactly reproduces** VERIFICATION.md:12-14 (exit 1,
   parse-rejected-route-prelock, diagnostic at 163:36) and mirrors the byte-locked
   fixture's own `10:36 Unknown keyword '0'` (style guide A6 caveat, sections/cabol.md:21-37).
3. `git show 2c2700dcc…:src/cps/transform.ml | grep …` → CALL dispatch table at the base
   pin ships `blake2b` (:3516), `count-tx-outputs-at-script` (:3575),
   `read-output-datum-field-bytes` (:3584), `read-output-datum-field-data` (:3585),
   `value-of-output-asset` (:3566), `value-of-mint-asset` (:3568), `data-equals` (:3601);
   **no `serialise` entry in the CALL table** (banner's literal claim true — and
   incomplete; see F-1).
4. `git show 2c2700dcc…:src/cps/transform_validate.ml | grep …` → `project_input_ref =
   List.mem id ctx.select_utxo_names` (:1184): INSPECT TALLYING FOR <utxo> projects input
   outRefs only for SELECT UTXO-REFERENCE-bound names — banner gap 1 (seed is
   redeemer-supplied) **verified true**.
5. `git show 2c2700dcc…:src/cps/transform_v3_helpers.ml` (:4560-4668) →
   `bounded_read_output_datum_field_lookup` ends unmatched scans in
   `mk_error "no output found at expected script-hash"` and non-inline datums in
   `mk_error "matched output lacks inline datum"`; credential match is `cred_tag == 1`
   (ScriptCredential) + `PEqualsData(actual_hash, hash_var)` — banner claims "read probes
   fail closed on a missing output and on a non-inline datum" and "the probe keys on the
   payment credential" **verified true** (MissingInlineDatum, Factory.scala:126, is
   genuinely restated).
6. `git show 2c2700dcc…:src/parser/parser.mly` (:1625, :1633-1641) →
   `EVALUATE MATCHING scrutinee = IDENTIFIER`, `WHEN CONSTR tag = INTEGER_LITERAL LPAREN
   binds = separated_list(COMMA_DELIM, constr_bind) RPAREN` — empty binds `()` are
   grammar-legal (lane citation accurate; precedent CU-023:326 `WHEN CONSTR 2 ()`).
7. `git show 2c2700dcc…:src/cps/transform_expr.ml` (:1061-1070) → **FUNCTION
   SERIALISE-DATA is implemented at the base pin** (`"SERIALISE-DATA" | "SERIALISE_DATA"
   | "SERIALIZE-DATA" | "SERIALIZE_DATA"` → `PSerialiseData`, one data arg); GRAMMAR
   `<function-name>` lists `SERIALISE-DATA` ("docs/CABOL - Formal Grammar
   Specification.md":216); `git show 2c2700dcc…:test/contracts/serialise_data_function_test.cabol`
   exercises `MOVE FUNCTION SERIALISE-DATA(WS-AMOUNT) TO WS-MESSAGE-A.` — the spelling is
   shipped, grammar-listed, and tested surface syntax. **This falsifies the operative
   premise of banner gap 2 — see F-1.**
8. Fixed-column scan (awk): no tabs; every non-blank line is Area A/B (7-space prefix) or
   a column-7 `*` comment — CBL-02 ✓.
9. W3 sibling lane ids (`grep '* lane:' CU-137/CU-203/CU-051/CU-227 cabol headers`) →
   `w3-cu-0137-cabol`, `w3-cu-0203-cabol`, `w3-cu-0051-cabol`, `w3-cu-0227-cabol` — the
   artifact's `w3-cu-0020-cabol` matches the wave convention (CBL-30(2)) ✓.
10. Dual-purpose cabol header convention (`grep '* purpose:' CU-006/008/012/018/024/042
    cabol`) → CU-006 used `minting+spending`; the artifact's `purpose: minting+spending`
    has direct precedent ✓.
11. Phase 8 authority text extraction (PHASE8-DESIGN-ACTIONS.html, sha256 `454ed2ab…`
    re-verified): LD-C3 "One inline, tagged LINKAGE record with ordered positional
    fields", "TAG 1 on SPENDING-INFO is the one purpose declaration",
    "**SCRIPT-PURPOSE cannot accompany this linkage description**" — the artifact's
    no-SCRIPT-PURPOSE + `MINTING-INFO USAGE DATA TAG 0` boundary is authority-sanctioned ✓.

---

## Class scores

### 1. Fidelity (blocking) — **FAILS (F-1)**; otherwise complete trace

Leg-by-leg trace (Factory.scala → artifact):

| Source leg | Disposition | Evidence |
|---|---|---|
| Seed consumed, one-shot (:96) | gapped, recorded | banner:70-76; LIMITATIONS:9; verified true (check 4) |
| `computeTokenName` = blake2b_256(serialiseData(seed)) (:62-63) | gapped on a **false premise** | **F-1** |
| NoTokensMinted get-or-fail (:102, :150) | restated: census `< 1` → REJECT | artifact:232-234, 269-271; CU-201:115-117 form |
| Single-pair match (:103-105, :151-153) | restated: census `> 1` → REJECT | artifact:235-237, 272-274 |
| WrongTokenName (:106) | gapped on a **false premise** | **F-1** |
| quantity === 1 (:107) | gapped on a **false premise** | **F-1** |
| Product output at script credential (:110-116) | restated: `count-tx-outputs-at-script ≥ 1` | artifact:239-243; probe semantics verified (check 5; transform.ml:3039-3042 doc) |
| NFT-in-output qty === 1 (:114) | gapped on a **false premise** (in part) | **F-1** |
| Inline datum required (:121-122, :126) | restated via probe fail-closed | verified (check 5) |
| Datum tag match (:124) | restated: `data-equals(WS-OUT-TAG, CR-TAG)` | artifact:253-257; CU-023:260-266 idiom |
| Creator sign, order-independent (:125, :118-120) | restated: `VALIDATE SIGNATURE OF WS-OUT-CREATOR` | artifact:259; CBL-17 bare form (FC07:37) |
| Destroy qty === -1 (:154) | gapped, recorded | banner:85-92; LIMITATIONS:12; premise sound for Destroy (no seed in Constr 1) |
| validateSpend (:172-191) | dropped subject, disclosed | banner:34-41; LIMITATIONS:14; LD-C3 boundary note; honest recording per rubric §1 (judge the recording — it is accurate and complete) |
| Redeemer enum decode (:33-35) | restated: EVALUATE MATCHING + WHEN OTHER | artifact:199-206; arity caveat recorded (:97-101, LIMITATIONS:16) — accurate |
| policyId param (:81, :91) | CURRENT-POLICY-ID, compiler-bound | banner:51-53; CU-201:85-90 mechanism |
| spendingScriptHash param (:82, :92) | WS-PRODUCT-HASH disclosed placeholder | CBL-30(3); CU-084:50/CU-023:156 idiom — but its corner claim is wrong, **F-2** |
| Error strings (:193-204) | mapped to distinct reason literals | CBL-07 ✓ (source reuses NoTokensMinted in Destroy; artifact mirrors) |

No silent simplification was found anywhere: every dropped leg carries a banner gap and a
LIMITATIONS bullet. The failure is that three recorded gaps rest on a capability claim
that is false at the base pin (F-1), so the artifact is weaker than the locked surface
requires on the factory template's core mechanism (the token-name binding is the point of
the pattern — docstring :43-45).

### 2. Surface legality (blocking) — PASSES (a6_confirmed: true)

Every form the artifact uses is authority-sanctioned:

- Tagged positional LINKAGE with typed USAGEs (`USAGE DATA TAG 0`, `FILLER USAGE DATA.`,
  `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, `USAGE DATA MAP-OF BYTESTRING TO
  DATA`): LOCK:10-43 (CBL-09) + CU-201:63-90 (identical minting boundary,
  `MINTING-INFO USAGE DATA TAG 0` / `POLICY-SYMBOL USAGE DATA`).
- No `SCRIPT-PURPOSE.` on the tagged linkage; `MINTING-POLICY-OF
  "TO_BE_FILLED_BY_COMPILER".` present: CBL-04 + Phase 8 LD-C3 ("SCRIPT-PURPOSE cannot
  accompany this linkage description") + FC04:5. ✓
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45), `EVALUATE MATCHING … WHEN CONSTR n
  (binds) … WHEN OTHER REJECT BECAUSE` (FC05:68-88; CU-019:108-116; empty binds legal,
  check 6), `INSPECT … TALLYING … FOR ANY ASSET OF CURRENT-POLICY-ID` (CU-201:115-117),
  probe CALLs all in the base-pin dispatch table (check 3), `VALIDATE SIGNATURE OF` bare
  form (CBL-17/FC07:37), word relationals (CBL-13), distinct reason literals (CBL-07),
  `ACCEPT.` last (CBL-07), four divisions fixed order + `END CONTRACT CU-020-FACTORY.`
  (CBL-01), fixed columns (check 8).
- No invented syntax, no pseudo-imports, no embedded UPLC, no host-language leakage
  (A7/CBL-24): full read; none present. No CBL-25 banned forms (`PROGRAM-ID`, `REMARKS.`,
  `TRANSACTION SECTION`, `FILE SECTION`, user-defined FUNCTIONs, `GO TO`).
- The W3-specific minting-shell note in the ask concerns pascard's FC04 forms; this cabol
  artifact uses the LOCK-shaped locked surface, the same shape as accepted minting
  precedent CU-201 — no v3-pragma/mint-form composition issue arises here.

The exit-1 rejection at 163:36 is the expected pre-lock route behavior for the locked
`TAG 0` form (mirrors LOCK's own 10:36; style guide A6 caveat), reproduced and logged
(check 2). Per rubric §5, this is accepted-pending-route evidence, not a defect: every
rejected form is sanctioned.

### 3. Idiomaticity (quality) — PASSES

Reads like the canonical set and the accepted campaign minting artifacts: verb-noun
paragraphs `VALIDATE-FACTORY/VALIDATE-CREATE/VALIDATE-DESTROY` (CBL-20); `WS-` scratch
prefix (CBL-21); PIC conventions X(28) hashes / S9(18) COMP-5 counts / PIC 9(2) census
per CU-201 (CBL-22); column-7 banners documenting datum/redeemer shapes per the FC05
long form (CBL-03/CBL-23); per-arm bind targets in WS (FC05 idiom, CU-019:64-68 —
including keeping the gap-orphaned CR-SEED for shape, disclosed at :153-156 exactly as
CU-019 does); numbered policy steps as comments (FC04:49-70 style, :210-227). The
fail-closed placeholder reading of WS-PRODUCT-HASH follows CU-023:147-156/CU-084:46-50
(CBL-30(3)). No deviation from accepted precedent without recorded justification.

### 4. Honesty (blocking) — **FAILS (F-1 premise, F-2 claim)**; all other audited claims verified true

Audited claims (companions + banner) against reality:

- TRUE: seed-gap rationale (check 4); probe fail-closed/credential semantics (check 5);
  blake2b shipped / absent from the **CALL** table (check 3 — literally true, materially
  incomplete, F-1); all Factory.scala line citations spot-checked (:62-63, :96, :99,
  :102-107, :110-116, :118-126, :145-155, :172-191, :193-204 — all accurate);
  MINTING-INFO boundary-decode note (LD-C3 authority, check 11); CURRENT-POLICY-ID
  binding mechanism (CU-201:85-90); parser.mly:1625/1633-1641 citation (check 6);
  "five create checks plus the burn-shape check, vs the spend side's two legs" (matches
  docstring :67-73 and validateSpend's two requires); provenance fields (check 1).
- FALSE (operative conclusion): "the expected name is not computable" (banner:77-84;
  LIMITATIONS:10) — F-1.
- FALSE (corner claim): "unresolved, the census and read probes find nothing and every
  arm rejects (fail closed)" (banner:56-60), "Stronger only on the placeholder-unresolved
  corner (every arm rejects)" (banner:118-119), "unresolved placeholder rejects every arm
  (fail-closed deployment corner, counted as the artifact's only strengthening)"
  (LIMITATIONS:15) — F-2. VALIDATE-DESTROY (artifact:261-274) consults only the mint
  census keyed on the compiler-bound CURRENT-POLICY-ID; it never touches WS-PRODUCT-HASH,
  so with the placeholder unresolved a Destroy-labelled single-name burn **or mint**
  still passes. The strengthening exists only on the Create arm.

Neither falsehood is fabricated verification data, an overstated fidelity claim, or a
hidden weakness: the parse record is genuine (reproduced, check 2) and every dropped leg
is disclosed. Both are inaccurate recordings in the banner/LIMITATIONS prose, repairable
with exact corrections — the same species as the pilot's CU-017 cardalog false
"fail-closed" claim, which round-1 review corrected via REVISE (pilot-t17 §5; the origin
of CBL-28's net-relation sentence rule, sections/cabol.md:341-345). Scored REVISE, not
REJECT, on that precedent and on rubric §2's letter.

### 5. License/provenance (blocking) — PASSES

A1 header complete (artifact:1-12): unit-id, corpus-row CC-0020, source-repo, pinned
commit, source path, source sha256 (verified, check 1), license MIT (matches the corpus
row; no GPL/AGPL issue, A8), purpose, base-commit, date, lane `w3-cu-0020-cabol`
(convention-verified, check 9), `reviewer: queued (a senior review is pending; you never
self-accept)` — correct for a first review round (CBL-30(1)); SOURCE.md carries the same
fields and matches the artifact header on every value I could test.

### 6. Parse evidence (blocking) — PASSES

VERIFICATION.md:11-14 records command (`dune exec cabol -- parse <artifact>`, executed
via the `_build/install/default/bin/cabol` snapshot copy — disclosed), exit 1, mechanical
state parse-rejected-route-prelock, and the 163:36 diagnostic. Reproduced byte-for-byte
this session (check 2). A6 determination: **a6_confirmed = true** — every locked-surface
form used is authority-sanctioned (class 2) AND the parse failure is reproduced and
logged.

---

## Findings for the revise lane (exact corrections)

### F-1 (class 1 fidelity / A2; blocking) — token-name gap rests on a false capability premise; restate legs :106/:107 and re-derive the :114 entry

**Evidence.** Banner:77-84 ("the serialiseData leg has no shipped CALL spelling (GRAMMAR
section 6 lists SERIALISE-DATA; the base-pin dispatch table has no serialise-data entry —
a CBL-25 gap), so the expected name is not computable and WrongTokenName (106) is not
restated") and the dependent gaps at banner:85-92 (:107 quantities), banner:93-96 (:114
NFT leg, "needs the uncomputable token name"), LIMITATIONS:10-13. The lane checked only
the CALL dispatch table. At the base pin the **FUNCTION** dispatch ships the spelling:
`src/cps/transform_expr.ml:1061-1070` lowers `FUNCTION SERIALISE-DATA(x)` to
`PSerialiseData`; GRAMMAR lists it ("docs/CABOL - Formal Grammar Specification.md":216);
`test/contracts/serialise_data_function_test.cabol` at base exercises `MOVE FUNCTION
SERIALISE-DATA(WS-AMOUNT) TO WS-MESSAGE-A.` over both native WS and Data-backed linkage
fields. `CALL "blake2b"` (transform.ml:3516, `PBlake2b_256`) and `CALL
"value-of-mint-asset"` (transform.ml:3568; (policy, name) operands, CU-023:436-438 usage)
are shipped. CR-SEED is a USAGE DATA bind of the redeemer's TxOutRef field
(artifact:159, :200), so `FUNCTION SERIALISE-DATA(CR-SEED)` is exactly
`serialiseData(seedUtxo.toData)` (Factory.scala:63).

**Correction.** (a) In VALIDATE-CREATE, compute the expected name (e.g. `MOVE FUNCTION
SERIALISE-DATA(CR-SEED) TO <ws-bytes>` then `CALL "blake2b" … RETURNING WS-EXPECT-NAME`,
PIC X(32) per CBL-22) and restate Factory.scala:106-107 exactly: with the census already
pinning exactly one minted name (artifact:229-237),
`CALL "value-of-mint-asset" USING CURRENT-POLICY-ID WS-EXPECT-NAME RETURNING <qty>` must
equal 1 — that conjunction is precisely "the single minted (name, qty) pair is
(expectedTokenName, 1)" (no enumeration needed; the banner's :86-90 "name cannot be
enumerated" rationale is moot once the name is computed). Use distinct reason literals
per CBL-07 ("TOKEN NAME DOES NOT MATCH EXPECTED HASH" / "MUST MINT EXACTLY ONE TOKEN" —
the source distinguishes WrongTokenName from MustMintExactlyOneToken at :106-107).
(b) Re-derive the :114 NFT-leg entry: the "uncomputable token name" premise is dead; if
an exact per-output restatement is still impossible (note `value-of-output-asset` is
per-output-**index**: transform.ml:451 `indexed_asset_value_lookup …
output_asset_value_at_index_lookup ctx n ~policy_data_term ~name_data_term`), record the
real residual reason, not the false one. (c) Shrink LIMITATIONS cabol bullets at :10-13
and banner gaps 2-4 (:77-96) to the genuine remainder: Destroy's -1 leg (:154) stays
gapped (Constr 1 carries no seed — premise sound), seed-consumed :96 stays gapped
(verified, check 4), and the net acceptance relation sentence (banner:103-121) must be
rewritten for the restored legs. (d) Keep the genuine gap entries' wording honest about
which table was checked.

### F-2 (class 4-adjacent honesty recording / CBL-28; blocking) — placeholder-corner claim false for the Destroy arm

**Evidence.** Artifact:261-274 (VALIDATE-DESTROY) contains only the mint census keyed on
CURRENT-POLICY-ID (compiler-bound from MINTING-INFO, :189-190; CU-201:85-90 mechanism) —
WS-PRODUCT-HASH is never referenced, so the placeholder's resolution state cannot affect
the Destroy arm. The claims at banner:56-60, banner:118-119, and LIMITATIONS:15 ("every
arm rejects (fail closed)"; "the artifact's only strengthening") are therefore false for
Destroy; the true corner is: **placeholder unresolved ⇒ Create rejects everything
(strengthening); Destroy is unaffected and remains weaker than the source on the :154
quantity leg.**

**Correction.** Amend the three spots to the per-arm statement above (banner:56-60,
banner:118-119's "Stronger only on …" clause, LIMITATIONS:15). No behavioral change to
the artifact body is required; this is a recording fix — but note F-1's rewrite of the
net-acceptance sentence subsumes the banner:118-119 edit; coordinate the two in one
revise pass.

## Non-blocking observations (for the controller; not scored against this cell)

- **CBL-29 cross-language subject divergence:** cabol and pascard render the minting
  subject; adabasic, karda, and cardalog render spending (capability-forced, each
  disclosed in the unit LIMITATIONS). LIMITATIONS:19 already flags controller
  reconciliation per CBL-29; the CU-032 near-miss pattern (pilot-t17 §4b) applies at the
  unit level, not to this cell's disclosure, which is complete.
- PIC 9(2) census (>99-name mints unhandled) follows accepted CU-201:56 precedent and is
  disclosed in the lane uncertainties — convention-consistent, no action.
- LIMITATIONS:17's "Parse gate not run by this lane … controller must run it" is
  consistent with VERIFICATION.md's controller-run record — process followed as designed.

## What I did NOT check

- No corpus code executed (read-only law); no `dune build`/`make` run (ask law) — the
  parse gate used the prebuilt `_build/install/default/bin/cabol` exactly as the ask
  names; it ran (exit 1), so no stale/missing-executable condition arose.
- The locked route does not exist at the base pin, so boundary-decode behavior (LD-C3)
  is taken from the Phase 8 authority text and the CU-023:136-137 accepted mirror claim,
  not executed.
- The compiler's VALUE-literal width rejection cited as "CU-084 round-1 #151"
  (banner:133-135) was not re-run; the VALUE SPACES idiom's sanction is CBL-30(3) +
  CU-084:50, which I verified by reading.
- F-1's restatement was not compiled end-to-end (my writes are confined to this dossier,
  so no scratch artifact could be authored); the capability is evidenced by the shipped
  implementation (transform_expr.ml:1061-1070), the grammar listing (:216), and the
  base-pin test contract — the revise lane must verify the exact spelling compiles.
- The unit's other four language artifacts were read only in their LIMITATIONS sections
  for cross-language context; their cells are other dossiers' scope.
- `git log`/ledger state (campaign.lock.json, review-log.jsonl) not touched per hard law.

---

*Reviewer: moonshot-kimi/k3 (fresh context, reasoning max). Verdict, findings, and
corrections are solely this reviewer's, formed from the artifact, the corpus source, the
style authorities, and the base-pin tree as cited above.*
