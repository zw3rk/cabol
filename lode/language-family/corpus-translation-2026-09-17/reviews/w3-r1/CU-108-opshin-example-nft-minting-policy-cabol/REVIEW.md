# REVIEW — CU-108-opshin-example-nft-minting-policy × cabol (W3 round 1)

**Verdict: ACCEPT** (accepted-pending-route per plan A6 — `a6_confirmed: true`)
Reviewer: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
allowance was exhausted (fallback law: CLAUDE.md "Fourth review-provider substitution
— 2026-09-28", DEFECT-REMEDIATION-PACKET §2). Review date 2026-09-27 (executed
2026-09-28); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
(verified to exist: `git log --oneline -1 2c2700dcc` → `2c2700dcc review(stage0):
accept finite R4 exit correction`). Rubric: `REVIEW-RUBRIC.md` six classes; style
authority `sections/cabol.md` (CBL-01..CBL-30), LOCK, FC00–FC07, Phase 8 ledger.

Zero blocking findings in all six classes; two non-blocking observations (§7).

---

## 1. Fidelity (blocking) — PASS

Source read in full (31 lines, sha256 verified, §5). Every policy-bearing leg:

| Source leg | Artifact | Status |
|---|---|---|
| purpose narrowing: `isinstance(purpose, Minting)` else `assert False` (nft_minting_policy.py:12-15) | `02 MINTING-INFO USAGE DATA TAG 0.` (.cabol:128) — LD-C3: the tag on the ScriptInfo group is the one purpose declaration; no SCRIPT-PURPOSE on the locked tagged LINKAGE (CBL-04). Non-mint invocation rejects at the boundary decode; recorded in banner lines 31-39 | traced |
| redeemer typed `TxOutRef` (source:17) | `02 REDEEMER USAGE DATA TAG 0.` + `03 INIT-TX-ID PIC X(32) USAGE BYTE-STRING.` + `03 INIT-TX-IDX USAGE INTEGER.` (.cabol:120-122) — the exact LOCK:34-37 TxOutRef shape (TAG 0, 32-byte bytestring leaf, integer leaf); malformed redeemer rejects at the LINKAGE decode (LD-C3 "Missing and extra fields reject") | traced |
| `assert ref.idx < 256` (source:6, via derivation) | `IF INIT-TX-IDX OF REDEEMER IS GREATER THAN 255 / REJECT BECAUSE "TXOUTREF IDX TOO LARGE"` (.cabol:136-138) — integer-exact: NOT(idx<256) ⇔ idx>255 | traced |
| `len(minted_names) == 1` (source:18-19) | `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID.` + `IF WS-ASSET-COUNT IS NOT EQUAL TO 1 REJECT` (.cabol:142-147) | traced |
| `minted_nft_amount == 1` (source:23) | not restated — recorded, LIMITATIONS.md:10 + banner 65-68 | recorded gap |
| `minted_nft_name == derive_nft_name(initial_spend)` (source:24-26) | not restated — recorded, LIMITATIONS.md:9 + banner 56-64 | recorded gap |
| `initial_spend == inp.out_ref` membership (source:28-30) | not restated — recorded, LIMITATIONS.md:11 + banner 69-74 | recorded gap |
| helper `derive_nft_name` (source:5-7) | not inlined; CBL-25 has no user-defined FUNCTION; its assert IS spelled as guard 1 — recorded, LIMITATIONS.md:12 | recorded gap |

No silent simplification: the three dropped legs plus the helper are all in
LIMITATIONS.md with a net acceptance relation sentence (LIMITATIONS.md:15 — the exact
CBL-28 requirement). No leg is strengthened anywhere. Purpose is preserved as minting
and narrowed identically (boundary decode). Guard-order deviation (idx guard before
the census; source evaluates it during derivation) disclosed at LIMITATIONS.md:13 —
both orders reject, only diagnostic order differs. Source typo `'Minted ore than one
NFT name'` disclosed at LIMITATIONS.md:14 with "message text is not policy"; the two
artifact literals are distinct (CBL-07).

**Posture adjudication (the judgment call the lane itself flagged, LIMITATIONS.md:17).**
CBL-28 rung (a) expressible-subset-faithful is the ladder's default and is what the
artifact takes. Rung (b) fail-closed would also be defensible (accepting authorizes
unverified minting), but it is not mandated, and the disclosed rung-(a) posture has
cross-wave precedent for this exact gap class: CU-040 (W1, `lane: w1-cu-0040-cabol`),
CU-023 (W2, `lane: w2-cu-023-cabol`, its LIMITATIONS quantity/only-leg gaps), CU-201
(pilot, r1-ACCEPT shape), CU-020 (same wave, banner cites the identical
`transform_validate.ml InspectIdentifier: project_input_ref` finding — verified at
CU-020 `.cabol` banner "Recorded gaps on the locked surface" bullet 1). Rung (a)
upheld; no finding.

## 2. Surface legality (blocking) — PASS (A3/A7)

Every syntactic form, with its sanction:

- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (.cabol:17) — FC04:5 verbatim; CU-201:17.
- Four divisions in order, `END CONTRACT CU-108-NFT-MINTING-POLICY.` (.cabol:13, 84, 88, 131, 157) — CBL-01; CONTRACT-ID derived from unit id (CBL-20).
- `COMPILER-TARGET. CARDANO-UPLC-V3.` (.cabol:86) — LOCK:5, FC04:17 (CBL-05).
- `01 WS-CENSUS. / 05 WS-ASSET-COUNT PIC 9(2) VALUE 0.` (.cabol:91-92) — CU-201:53-56 identical (CBL-21/22).
- Locked tagged LINKAGE (.cabol:97-129): `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` = LOCK:10; TX-INFO TAG 0 with all 16 TxInfo positions in LOCK/CU-201 order, mint at position 5 (.cabol:105) = LOCK:16 / CU-201:71 position; `MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` = CU-201:71 verbatim (accepted-pilot precedent); REDEEMER TAG 0 with LOCK:36-37 leaf spellings (`PIC X(32) USAGE BYTE-STRING` / `USAGE INTEGER`), same-wave CU-051:183 precedent for a tagged REDEEMER group; MINTING-INFO TAG 0 + POLICY-SYMBOL = CU-201:89-90 verbatim, LD-C3 ("TAG … is the one purpose declaration", "SCRIPT-PURPOSE cannot accompany this linkage description").
- `IF <qualified> IS GREATER THAN 255 … END-IF.` (.cabol:136-138) — CBL-12/CBL-13 word relational + qualified OF; precedents CU-012:299 (`IF TOTAL-SUM OF CAMPAIGN-DATUM IS LESS THAN`) and CU-210:227 (`IF CANCEL-WINDOW-END OF ESCROW-DATUM IS GREATER THAN`), both verified by read.
- `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF CURRENT-POLICY-ID.` (.cabol:142-144) — FC04:58-60 and CU-201:115-117 verbatim; INSPECT is tallying-only (CBL-25).
- `ACCEPT.` last (.cabol:155) — CBL-07.
- Column layout mechanically verified (§6 check 6): `*` only in col 7, nothing left of col 8, divisions/01-items/paragraph at Area A col 8, sentences at col 12 — CBL-02/LD-C1. No tabs.
- No invented syntax, no COPY/import/embedded UPLC/host-language code (CBL-24/A7). The W3 pascard-specific v3-pragma/mint-forms grammar hazard does not apply to cabol; the cabol composition here (MINTING-POLICY-OF + locked tagged LINKAGE, no SCRIPT-PURPOSE) is exactly the CU-201/CU-020/CU-104 shape.

A6 condition (a) satisfied: the one route-rejected form class is the locked
`USAGE DATA TAG 0` declaration (parse fails on line 97 = LOCK line 10's form).

## 3. Idiomaticity (quality) — PASS

Reads like FC04/CU-201: numbered policy-step comments (CBL-23, FC04:49-70 style),
verb-noun paragraph `VALIDATE-NFT-MINT.` (FC04:47's own name), WS- census counter
naming, distinct uppercase reason literals (CU-201 convention), banner documenting
datum/redeemer shapes (FC05 long-banner precedent). No non-idiomatic-but-legal
constructs found; no rewrite suggestions. Deviation check against accepted precedent:
none — header layout, lane id form (`w3-cu-0108-cabol`, uniform across the wave:
CU-020/023/040/051/104/107 etc.), reviewer token, and MINTING-INFO block all match
CU-201 (pilot) and the W3 siblings byte-for-byte in shape.

## 4. Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md/banner claim audited (bias control: none
credited as proof; all re-derived):

- `cons-bytestring` present / no bytestring append or slice CALL: `grep` on
  `src/cps/transform.ml` → `3604: ("cons-bytestring", binary_primop PConsByteString …)`;
  full dispatch-table region (lines 3595-3660) read — the only append entry is
  `append-string` (PAppendString, strings); `sliceByteString` occurs only as an
  internal helper in unstring lowering (2368+), never as a CALL spelling. Claim TRUE —
  the derivation `ref.id + bytes([ref.idx])` (append at tail) is genuinely uncomputable
  (and `integer-to-bytestring` alone cannot place the byte after the 32 id bytes).
- `value-of-mint-asset` takes a name operand: transform.ml:2715 comment
  `[value-of-mint-asset policy name]`, :2730 arity error. TRUE — the single minted
  name cannot be enumerated, so the quantity leg is genuinely unspelled.
- INSPECT input-outRef projection gated on SELECT UTXO-REFERENCE names:
  `src/cps/transform_validate.ml:1184 let project_input_ref = List.mem id
  ctx.select_utxo_names in` (under `1120 | InspectIdentifier id`). TRUE — a
  redeemer-supplied seed cannot be tallied against inputs.
- Spelling precedents quoted by the lane all verified by read: CU-201:115-117,
  LOCK:33-37, CU-012:299, CU-210:227 (§1/§2 above).
- "followed same-wave CU-020's CBL-28(a) treatment of the identical three gap
  classes (its banner cites the same project_input_ref finding)": CU-020 `.cabol`
  banner read — confirmed verbatim.
- Net acceptance relation sentence present and correct (LIMITATIONS.md:15); nothing
  overstates fidelity; no fabricated verification data (parse claim reproduced, §6).

## 5. License/provenance (blocking) — PASS (A1/A8)

Artifact banner (.cabol:1-12) carries: unit-id CU-108-opshin-example-nft-minting-policy,
corpus-row CC-0108, repo OpShin/opshin, commit 870817746fecf13ac7d0bdea99ff3f35702c38ae,
path examples/smart_contracts/nft_minting_policy.py, source-sha256
32b859…f2e7a3, license MIT, base-commit 2c2700dcc…, date 2026-09-27, lane
w3-cu-0108-cabol, reviewer `queued` — correct for a first-round artifact (the
parenthetical note is the uniform W3 wave spelling, identical in CU-020/CU-104).
SOURCE.md mirrors all fields. MIT license — no GPL/AGPL hygiene issue. Both sha256s
independently verified by me (§6 check 1): artifact
`5a8d0e01f635778966070fbcd03dfc2473daa38e952b371bddee392f09f3d979`, source
`32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3` — both equal to
the pins in the ask and the banner.

## 6. Parse evidence (blocking) — PASS, reproduced (A5/A6)

VERIFICATION.md cabol section records command (`dune exec cabol -- parse`, executed
via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic at `<artifact>.cabol:97:36`. I reproduced
it myself:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.cabol
… CU-108-…cabol:97:36: … CU-108-…cabol:97:36: Syntax error
  97 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
exit: 1
```

Exit 1, position 97:36, failing form `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the
identical form and failure mode the style guide records for LOCK itself
(`10:36 Error: Unknown keyword '0'`, sections/cabol.md §"Surface-baseline caveat").
This is locked-surface evidence, not a defect (A6). Condition (b) satisfied.

**a6_confirmed = true**: every locked-surface form used is authority-sanctioned
(§2) AND the parse failure is reproduced and logged (here and in VERIFICATION.md).

## 7. Non-blocking observations (no action required)

1. LIMITATIONS.md:15 says "a transaction minting any quantity of any single name
   … passes"; the accepting set also includes a single-name burn (negative
   quantity), which "any quantity" covers only implicitly. CU-020's net-relation
   sentence names its burn corner explicitly. Not an overstatement — the disclosed
   weakening is a correct superset description — so not a class-4 finding.
2. VERIFICATION.md's cabol diagnostic string is truncated mid-path
   (`…cabol:97:36: examples/corpus-idio`); the locating data (file:line:col, exit,
   state) is complete and reproduces exactly, so class 6 is satisfied; a future
   revision could log the full line.

## Checks run (all executed this session)

1. `shasum -a 256` on artifact + corpus source → both match pins (§5).
2. Full read: source (31 lines), artifact (158 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC04 ref.cabol,
   CU-201/CU-020/CU-104 `.cabol`, CU-023 LIMITATIONS excerpt, LD-C1/FAM-2/LD-C3
   ledger actions, CU-092 CURRENT-POLICY-ID lines.
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, 97:36,
   `Error: Unknown keyword '0'` (§6).
4. `grep -n "cons-bytestring|append|slice|value-of-mint-asset" src/cps/transform.ml`
   + full dispatch-table read (3595-3660).
5. `grep -n "project_input_ref|InspectIdentifier" src/cps/transform_validate.ml`.
6. Column-layout scan (python): 158 lines, zero violations (no tabs, col-7 `*`
   comments only, Area A/B correct).
7. `grep` surveys: tagged-REDEEMER precedents (CU-051:183), lane-id conventions
   (w1/w2/w3/pilot forms), CU-012:299 / CU-210:227 / CU-092 citations.
8. `git log --oneline -1 2c2700dcc…` → base commit exists.

## What I did NOT check

- Compile/exec behavior beyond `parse` (not requested; route compile is the
  controller's integration gate). No dune build or make was run.
- The sibling-language artifacts in the unit dir (.pascard/.abas/.karda/.clog) —
  out of scope for this per-artifact cabol review; the pascard controller r1 gate
  fix noted in VERIFICATION.md is for that lane's reviewer.
- opshin's own prelude/deeper semantics beyond the pinned source file (the source's
  typing is self-contained for the legs translated; `mint[own_symbol]` KeyError
  behavior on empty mint is irrelevant since the census `≠ 1` rejects the same
  transactions the source's decode would).
- Whether CU-020/CU-051 (same-wave siblings cited as posture precedents) are
  themselves ultimately accepted — their reviews are concurrent; the rung-(a)
  posture additionally rests on the prior-wave CU-040/CU-023 and pilot CU-201
  precedents, which are outside W3.
- Translator self-report: not in the repo, not requested, not reconstructed.
