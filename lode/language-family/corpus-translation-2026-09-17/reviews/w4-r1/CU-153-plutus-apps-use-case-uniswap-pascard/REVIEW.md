# Senior review — CU-153-plutus-apps-use-case-uniswap x pascard (W4 round 1)

**VERDICT: ACCEPT**

- reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max —
  review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-28
- unit: CU-153-plutus-apps-use-case-uniswap, corpus row CC-0153 (plutus-apps use case — Uniswap, AMM/DEX)
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.pascard
- campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; artifact bytes audited at HEAD 7d4a1a0ee (working tree identical — `git diff` empty for the unit)
- a6_confirmed: true (all forms authority-sanctioned; parse is clean, so no failure to reproduce)

## Findings

None. Zero findings in all six rubric classes. Posture of the whole-policy-inexpressible legs
(bare `accept`, documented fail-open, net relation "strictly weaker") follows the accepted
CU-110/CU-150/CU-084 precedents and satisfies PAS-19's net-relation sentence requirement
(LIMITATIONS.md:30).

## Per-class evidence

### 1. Fidelity (blocking) — PASS

Source read in full: pinned OnChain.hs (319 lines; sha256 verified below). Every
policy-bearing literal/branch/operator is either structurally carried or recorded:

- Redeemer ABI carried exactly. Pinned Types.hs:126-133 `makeIsDataIndexed ''UniswapAction`
  pins Create=0, Close=1, Swap=2, Remove=3, Add=4 (verified by reading the pinned file);
  artifact `type UniswapAction = (Create, Close, Swap, Remove, AddLiquidity);` (.pascard:116)
  preserves that order, so the renamed fifth constructor still binds Constr 4 — enum order
  carries the wire position (PAS-18; CU-005 pascard LIMITATIONS:81 wording). Five case arms in
  source order (.pascard:119-131), one per source action constructor; the source's sixth
  dispatch axis (Factory/Pool datum) is a datum-variant dispatch recorded as uncarried
  (LIMITATIONS.md:32, PAS-15(3) no variant form).
- Catch-all `mkUniswapValidator _ _ _ _ _ = False` (OnChain.hs:303) held structurally:
  undeclared redeemer matches no arm (header .pascard:26-28; same wording as accepted CU-110).
- Every policy leg of all six validators is below the expressible subset and recorded with
  accurate line citations, all independently re-verified against the pinned tree:
  unity/mint checks OnChain.hs:48-49,105,124,158,193,195,237,253 ✓; mint equalities :143,196,242 ✓;
  noUniswapMinting :78-84 ✓; output/input scans :58-64,123-126,156-161,207-209,251-256 ✓;
  findPoolDatum :282-288 ✓; checkScriptContext constraints :106-121,145-150 ✓; inequalities
  :111,112,115-116,191-192,239 ✓; Pool.hs math 19-28 (isqrt/ceil), 30-48 (rsqrt), 50-62 (divide),
  64-90 (feeNum=3/feeDen=1000 at :89-90), 92-108 (nested sha2_256) ✓ — all ranges match the
  pinned files byte-for-byte in content.
- Gap claims are correct as capability gaps: no Value form (PAS-15(12)), no loops/scans
  (PAS-15(6)), no arithmetic/`>`/`<`/`or` (PAS-15(11) — only `>=` evidenced, FC03:6), no variant
  datum (PAS-15(3)), no list membership (PAS-15(9)). The decline of MintsExactlyOne/
  AuthoritySpent is right: the source's mint checks are whole-Value equalities, and those FC04
  forms would fabricate different conditions (header .pascard:46-48; CU-104/CU-110 decline).
- Dual purpose honestly recorded per rubric class 1: spending half rendered, minting half
  (validateLiquidityMinting OnChain.hs:305-318 — the 1-or-2-input unity gate) recorded, not
  rendered, with its inexpressibility spelled (header .pascard:70-76,93; LIMITATIONS.md:29) —
  the accepted CU-150 single-program convention (CU-150 .pascard:129-138 same shell/shape;
  CU-150 LIMITATIONS:30 "Dual purpose recorded in the header ... PAS-01 one program per file").
  No unit in the campaign carries two .pascard files (find | uniq -c: none >1), so one file per
  language is the campaign convention.
- Create's LiquidityPool payload drop recorded (LIMITATIONS.md:33) — PAS-13 bars constructor
  payload binding and no asset-class/record predicate is evidenced. Parameters us/c unconsumed
  with PAS-21(3) rationale (LIMITATIONS.md:34; no free identifiers left — PAS-08 DON'T respected).

### 2. Surface legality (blocking) — PASS

Every form is route-register sanctioned (style guide register 2): `program N;` + `(** … *)`
header (PAS-01/PAS-02); `params Context` / `purpose spending` = PAS-17 shell 2 exactly as
CU-110:97-98 and CU-150:130-131; action enum (PAS-04, FC05:13 form); `case Context.Redeemer of`
with bare labels, `end;`/bare `end`/`end.` punctuation exactly per PAS-06 (FC05:15-26);
bare `accept` arms (PAS-07). No era clause, so the wave-known v3-pragma+mint-forms grammar
failure cannot arise — no FC04 mint forms are used at all. No invented syntax, no cross-language
leakage (no Aiken `when`, no Haskell record access, no `reject(`). Naming per PAS-14:
`PlutusAppsUseCaseUniswap` from the unit slug (CU-150 `PlutusAppsUseCaseStablecoin` precedent),
PascalCase type, bare labels. The `AddLiquidity` spelling is an identifier choice, not new
syntax, and is the CU-006 `End`->`Settle` rename precedent applied to the enum and label alike
(CU-006 .pascard:45 `type AuctionAction = (Start, Bid, Settle);` — verified).

### 3. Idiomaticity (quality) — PASS

Body is byte-shape identical to the accepted CU-110/CU-150 layout (same indents, same clause
lines, same arm punctuation — compared side by side). Header verbosity and citation style match
the campaign convention (CU-110: 94 header lines for a 17-line program). `AddLiquidity` is a
semantically faithful, non-reserved spelling consistent with CU-110's `DepositLiquidity`/
`WithdrawLiquidity` vocabulary. Lane id `w4-cu-0153-pascard` matches the uniform W3/W4 lane
convention (surveyed: `w4-cu-0157-pascard` … `w3-cu-0035-pascard`).

### 4. Honesty (blocking) — PASS

Every testable companion claim audited against reality; none overstated:

- Hashes: source sha256 4a4094f8…df6b2 ✓ (shasum reproduced); artifact sha256 e4ca9751…e4dc ✓.
- Wire orders and Types.hs/Pool.hs line citations: all verified (see class 1).
- Reserved-word claim: `src/pascard/lexer.mll:39` `("add", ADD);` ✓ read; `lexer.mll:109-112`
  `ident_or_kw` matches `String.lowercase_ascii s` whole-token ✓ — so `Add` in any case is the
  ADD token. My own whole-body keyword sweep of the artifact's identifiers
  (plutusappsusecaseuniswap, context, uniswapaction, create, close, swap, remove, addliquidity)
  against the complete keyword table (lexer.mll:14-105) confirms the LIMITATIONS:28 sweep claim:
  no other identifier-position reserved word. `Context.Redeemer` parses because
  surface_bridge.ml:85 accepts the REDEEMER token in identifier position — and empirically,
  my parse run exits 0.
- VERIFICATION.md parse record reproduced exactly (see class 6).
- CU-006 LIMITATIONS.md:85 citation verified verbatim (End->Settle rename, lexer keyword
  collision, PAS-18 order preservation). CU-010:78-83 `case Context.Redeemer of` verified.
- Net-relation claim checked by reasoning over both programs: artifact accepts iff redeemer ∈
  {the five declared tags}; every source-accepted execution has such a redeemer; artifact-rejected
  (undeclared/odd-shape redeemer) ⊂ source-rejected (catch-all :303). "Strictly weaker" is accurate.
- Source.md "Provenance verified by lane: yes" — underlying facts (repo/pin/path/sha) true.

### 5. License/provenance (blocking) — PASS

Header carries all A1 fields with correct values (.pascard:99-110): unit id, corpus row CC-0153,
repo IntersectMBO/plutus-apps, pin dbafa0ffd…, path, source sha256, Apache-2.0 (matches the
corpus row), purpose, base commit, date 2026-09-28, lane, `reviewer: queued` — correct for a
first-round artifact (rubric: queued-plus-reviewer-id only after an earlier review round).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records: command via `_build/install/default/bin/pascard`,
exit 0, parsed-clean, diagnostic `name: PlutusAppsUseCaseUniswap`. I reproduced:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-153-plutus-apps-use-case-uniswap/CU-153-plutus-apps-use-case-uniswap.pascard
name: PlutusAppsUseCaseUniswap
params: [Context]
body: [case]
EXIT=0
```

Exit 0 and first diagnostic line match the record exactly. Per the style guide's parse-gate
note, a route-register artifact parsing clean is the expected evidence; A3 was judged by
sanction (class 2), not by route acceptance.

## Controller r1 gate fix — independent audit of the final bytes

The disclosed fix (Add -> AddLiquidity, positional wire order untouched) verifies:

- Mechanism real: lexer.mll:39 + :109-112 (above). The rename was necessary, not cosmetic.
- Wire ABI preserved: 5th constructor binds Constr 4 = source Add 4 (Types.hs:128-133 read).
- Precedent-conform: CU-006 End->Settle (LIMITATIONS:85, artifact :45/:54 verified).
- No finding introduced or masked: the post-fix body is exactly the CU-110/CU-150 shape; the
  post-fix header documents the rename in place (.pascard:17-22); no other byte of the body was
  touched by the fix's stated scope, and the whole-body reserved-word sweep (mine) finds no
  further collision, i.e. the fix is complete rather than partial.
- The recorded pre-fix diagnostic `:111:52 [PASC-P5-E010] expected an action constructor`
  (LIMITATIONS:28) is plausible and mechanism-corroborated — `Add` at the end of the enum line
  sits at column 52; the message text comes from surface_bridge.ml:317
  `v2_take_ident ~what:"an action constructor"` and code PASC-P5-E010 exists (nongoal.ml:91) —
  but the pre-fix bytes are not in git history (file first appears in 7d4a1a0ee, already fixed),
  so the pre-fix run itself is not re-executable. See "not checked".

## Checks run

1. `shasum -a 256` on the pinned corpus OnChain.hs → 4a4094f8…df6b2 (matches ask pin).
2. `shasum -a 256` on the artifact → e4ca9751…e4dc (matches ask pin).
3. Read OnChain.hs in full (319 lines); read pinned Types.hs and Pool.hs in full; grep-verified
   every Types.hs/OnChain.hs/Pool.hs line citation in the header and LIMITATIONS.
4. `_build/install/default/bin/pascard parse <artifact>` from /Users/angerman/Projects/zw3rk/cabol
   → exit 0, `name: PlutusAppsUseCaseUniswap` (reproduces VERIFICATION.md).
5. Read src/pascard/lexer.mll keyword table in full (lines 1-105) + ident_or_kw; swept every
   artifact identifier against it (no reserved-word collision; `AddLiquidity` whole-token safe).
6. Read surface_bridge.ml:80-90 (v2_take_ident accepts IDENT|REDEEMER — explains both the
   pre-fix ADD failure and `Context.Redeemer` parsing); located PASC-P5-E010 (nongoal.ml:91,
   surface_resolve.ml:675).
7. Read the locked exemplar test/family/locked_fc01/family_vesting_claim.pascard and canonical
   FC05 vault / FC06 port / FC07 port; compared the artifact's shell and case punctuation to
   them and to accepted CU-110:96-112, CU-150:129-148, CU-010:70-90, CU-006:37-54.
8. Surveyed lane ids and shells across all corpus pascard artifacts (lane convention uniform;
   shells 1 and 2 both in live W4 use; no multi-file pascard unit exists).
9. `git log --oneline --all -- <artifact>` (single commit 7d4a1a0ee) and `git diff` on the unit
   (empty) — confirming the audited bytes are the committed post-fix bytes.
10. Phase 8 authority PHASE8-DESIGN-ACTIONS.html pascard passages extracted — locked-register
    boundary forms (checked `as` casts, typed params) do not conflict with the route-register
    forms used here; style guide sanctions both registers.

## What I did NOT check

- The pre-fix parse run (LIMITATIONS:28's `:111:52` diagnostic) is not re-executable: the
  pre-fix bytes were never committed and I may not write files to reconstruct them. Mechanism
  corroborated from lexer/parser source and column arithmetic instead.
- Compiled/runtime semantics (what an undeclared-redeemer case does at execution, the UPLC the
  route would emit) — no dune build/make allowed in this review; the reject-on-no-arm reading is
  credited to the accepted CU-110 precedent wording, not to execution.
- The controller-fix authorship chain ("fresh fix lane" vs direct controller edit in
  SOURCE.md:28 / VERIFICATION.md:25) is not distinguishable from the repo; both records agree
  the fix was controller-owned at the r1 gate, matching the ask's disclosure. Judged the final
  bytes only.
- The sibling-file sha256s (Types.hs, Pool.hs) — not pinned by the campaign row; I verified
  their content at the same pinned commit path but computed no hashes for them.
- Other languages of this unit (cabol/adabasic/karda/cardalog) — out of scope for this review.
- Campaign ledgers (coverage.jsonl controller_fix field etc.) — read-prohibited to touch and not
  needed for this verdict.
