# REVIEW — CU-210-helios-escrow × adabasic (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route; mechanical state parse-rejected-route-prelock)
**a6_confirmed: true**

- Unit: CU-210-helios-escrow (corpus row CC-0210, Helios escrow, category Escrow)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.abas` (sha256 `c9137267…cdc1a0c`, verified this session — see SHA256SUMS)
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed 2026-09-26; the review ask's identity block stated "date 2026-09-22" (template value; actual run date recorded here honestly).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Source of record read IN FULL: `repositories/PiotrNap/escrow-smart-contract/e037ac7ea854/src/Escrow/helios/EscrowContract.hl` (135 lines), sha256 `446be0e8…ca01f65` verified this session against the artifact header (:6), SOURCE.md (:9), and the corpus manifest record CF-0013492 (`manifest/contract-files.jsonl:13492`) — all four agree.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `EscrowContract.hl` is either traceable in the artifact or recorded in LIMITATIONS.md; nothing is silently simplified; the single spending purpose is preserved (`spending escrow_contract` :1 → `SPENDING CONTEXT Ctx` artifact :80).

Kept (expressible) elements, verified against the source bytes:

- Typed datum decode — source `struct Datum` :5-14, typed `main(datum: Datum, …)` :67 → `DIM EscrowState AS EscrowDatum = Ctx.Datum` (artifact :81); missing/malformed datum rejects at the DIM, mirroring the source's typed decode (LD-A3). All 8 source fields accounted for in the EscrowDatumV1 schema; PascalCase re-spelling disclosed (LIMITATIONS :20); `PaymentTokens` carried-but-unread exactly as the source never reads `paymentTokens` in main (:67-134).
- Redeemer totality — source enum Cancel/Complete/Recycle :21-30 → `SELECT CASE REDEEMER` with `CASE Cancel` / `CASE Complete` / `CASE Recycle` in source order plus `CASE ELSE REJECT "unsupported redeemer"` (artifact :83-105); LD-A4 totality. Payload unbindability recorded (LIMITATIONS :14; ABA-20 table).
- Trace "1" fence — source `(datum.cancelWindowEnd > now).trace("1")` :84 → `REQUIRE EscrowState.CancelWindowEnd > Ctx.ValidityStart` (artifact :87); the source's own strict `>` transferred verbatim, `now = tx.time_range.start` (:70) mapped per LD-A3 (artifact :31-34, LIMITATIONS :19).
- Trace "7"/"8" fences — source `tx.is_signed_by(beneficiaryPkh)` :118 and `now > datum.releaseDate` :120 → `REQUIRE EscrowState.BeneficiaryPkh IN Ctx.Signers` (:94) and `REQUIRE Ctx.ValidityStart > EscrowState.ReleaseDate` (:95), in source conjunct order, strict `>` preserved.

Recorded (inexpressible) elements — each has a LIMITATIONS entry, each source line cite verified accurate:

- Value/repayment legs: traces "2"-"6" :91,:94,:96,:99,:104; payout :122; fee equality :125 (LIMITATIONS :10).
- Iteration: `inputs.any` :71, `inputs.find` :79-82, `filter`+`fold` :108-115, `txOutIds.any` :109-112 (LIMITATIONS :11).
- Functions/arithmetic/constants: `getServiceFeeAmnt` :41-49, `minServiceFeePercent=3`/`minServiceFeeLovelace=3000000` :38-39, 2 000 000 floor :93 (LIMITATIONS :12).
- Cancel-window containment `TimeRange::new`/`contains` :78,:86 (LIMITATIONS :13).
- Treasury signer :129 with hard-coded `TREASURY_PKH` :32 — gap per ABA-16/FAM-2/ABA-24(3), datum relocation correctly rejected as a trust-model change (LIMITATIONS :15).
- Recycle one-year fence :131 (`Duration::new(1000*60*60*24*365)` :72) (LIMITATIONS :16).
- Beta-tester detection :35,:51-53,:71 — correctly characterized as feeding only the inexpressible fee legs (:116) (LIMITATIONS :17).
- Cancel party-signer dispatch :87,:98,:100 disclosed as comments, not dead IF/ELSE (LIMITATIONS :18; artifact :49-50).

Net acceptance relation stated in artifact :69-73 and LIMITATIONS :9 — accepts nothing, strictly stronger than source — and it is TRUE at the bytes: every CASE arm ends in `REJECT`, no `ACCEPT` exists. The kept-fence claims also check out: where the source rejects on the fence conjuncts (Cancel :84, Complete :118/:120), the artifact rejects at the same fences; the REJECTs tighten only the source's value-dependent accepts.

## Class 2 — Surface legality (blocking): PASS

Every form used is sanctioned; no invented syntax; no cross-language leakage; no pre-lock/locked mixing (ABA-19).

- `CONTRACT FamilyHeliosEscrow` (:75) — fixture :1 form; ABA-01/ABA-17.
- `TARGET PlutusV3` (:76) — fixture :2; LD-A3; ABA-03. This is the exact form the pre-lock route rejects (see class 6); sanctioned, never to be weakened (rubric §5).
- `USES EscrowDatumV1` (:77) — fixture :3 form (one module per line, ABA-03). Module unresolvable at base on exact parity with the fixture's own `VestingDatumV1`; the convention is pilot-confirmed (pilot-r1 CU-017-adabasic C-1; r2-ACCEPTed CU-017 `.abas:29` uses this exact module name; CU-207/CU-164/CU-117 ditto). Not an A7 pseudo-import.
- `VALIDATOR Escrow` / `SPENDING CONTEXT Ctx` (:79-80) — fixture :5-6; ABA-04.
- `DIM EscrowState AS EscrowDatum = Ctx.Datum` (:81) — fixture :7; LD-A3; type-position `EscrowDatum` (not the module name) matches the pilot-r1 F-1 correction and r2-accepted CU-017 `.abas:35` byte-for-byte in shape.
- `SELECT CASE REDEEMER … CASE … CASE ELSE … END SELECT` (:83-105) — LD-A4 supplemental form (PHASE8-DESIGN-ACTIONS.html `id="ld-a4"`, verified verbatim); ABA-12.
- `REQUIRE EscrowState.BeneficiaryPkh IN Ctx.Signers` (:94) — fixture :10 exact shape; ABA-15.
- `REQUIRE … > …` fences (:87, :95) — fixture :11 comparison family; strict `>` expressly sanctioned by ABA-21's DO spelling (`REQUIRE Ctx.ValidityStart > …`, r1-ACCEPTed CU-005:43); operand order preserves the source's own order (:84, :120). Datum field access via the decoded local per ABA-09.
- `REJECT "<message>"` (:90, :98, :102, :104) — ABA-06; LD-A4 (`REJECT "unsupported redeemer"` verbatim at :104).
- Apostrophe comments only; no REM, no `*>`, no `//`, no `{…}` — ABA-02/ABA-18, LD-A3.
- Reject-all posture with kept fences — ABA-22 rungs (a)+(b): expressible prefix translated faithfully, inexpressible accept paths fail-closed; reject-all ladder precedent CU-017 (r2-ACCEPTed; ABA-22 DO exemplar). Kept REQUIREs before REJECT tighten nothing and reject where the source's own conjuncts reject — disclosed at artifact :71-73.
- No loops (ABA-13), no CONST/literal identities (ABA-16/FAM-2), no value predicates, no IF/ELSE, no functions — nothing from the ABA-20 gap table is spelled.

## Class 3 — Idiomaticity (quality): PASS

Reads like the campaign's accepted locked-surface exemplars: fixture-shaped skeleton, four-space indent, uppercase keywords, one statement per line, apostrophe rationale comments, `Family<Phrase>` contract name, `Ctx` context name, PascalCase locals/fields (ABA-17/ABA-18). Structure is byte-conformant with the r2-ACCEPTed CU-017 reject-ladder idiom (same validator name `Escrow`, same DIM shape, same `CASE ELSE` message). Header key casing (lowercase `' unit-id:` etc.) matches the accepted pilot/W1/W2 normalized convention (CU-017 header identical), which supersedes ABA-02's illustrative title-case block. No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim was audited against reality:

- SOURCE.md row id CC-0210, contract, category Escrow/W2 — match catalogue row (`catalogue/tables/contract_catalogue.jsonl` CC-0210: "Helios escrow", Escrow, Spending) and `waves/W2-selection.md:88` (CU-210, BSD-3-Clause).
- SOURCE.md repo/pin/path/sha256 — match corpus manifest (`manifest/repositories.jsonl:87` GH-0087 commit `e037ac7e…`; `manifest/contract-files.jsonl:13492` path + sha256 `446be0e8…`) and my own shasum runs.
- SOURCE.md "Provenance verified by lane: yes" (adabasic) — underlying provenance data independently re-verified by me; claim stands.
- LIMITATIONS adabasic line cites (:41-49, :38-39, :93, :78, :86, :79-82, :108-115, :109-112, :71, :35, :51-53, :129, :131, :72, :32, :87, :98, :100, :70, :91-105, :122, :125) — each checked against the source bytes; all accurate.
- "datum window bounds readable but unused" (LIMITATIONS :13) — true: CancelWindowStart is never referenced by the artifact; CancelWindowEnd only in the kept fence.
- "no CONST spelling exists (FAM-2 open decision)" / "only bare REDEEMER selection is sanctioned (ABA-20)" — match the style guide.
- The disclosed getServiceFeeAmnt third-arm quirk (`lovelacePayout * (3 / 100)` :47 → 0 under truncating integer division, "likely upstream bug", LIMITATIONS :22) — the reading is correct as stated and is flagged as a lane uncertainty, not asserted as policy; the artifact's "3 percent arm" label (:60) names the arm without claiming its computed value. Honest handling.
- "USES EscrowDatumV1 module naming follows the CU-017/CU-208 sibling convention" (LIMITATIONS :22) — CU-017 `.abas:29` uses the exact module; CU-208 `.abas:15` uses the same `<X>DatumV1` pattern (`VestingDatumV1`). Claim accurate.
- Net-relation sentence present and true (class 1). No overstated fidelity, no missing limitations, no fake verification data.

Two non-blocking observations (record accuracy, controller-owned companion docs; neither meets a class-4 trigger — not overstated fidelity, not a missing limitation, not fake verification — and neither affects any acceptance-relevant artifact content):

- **O-1.** LIMITATIONS :22 states "no Helios compiler exists in the corpus". False: the corpus pins `repositories/HeliosLang/compiler/35440c890c12` (manifest `repositories.jsonl` GH-0048, HeliosLang/compiler), and this unit's pascard lane grounded `TimeRange` semantics in its `makeRawFuncs.js`. The sentence under-claims verifiability; its substance (this lane did not pin the helper semantics; only the LD-A3 mapping is load-bearing) is true, and no spelled form depends on the ungrounded reading — containment is folded into the Cancel REJECT and the kept fences transfer the source's own strict `>`. Recommended one-sentence record correction at the next controller touch; not a revise-round trigger (record-looseness-as-observation precedent: W1-r1 CU-164-adabasic O-3).
- **O-2.** Date labels: artifact header `' date: 2026-09-24` (lane authoring date; wave-wide pattern 2026-09-22..24 across W1/W2 headers) vs SOURCE.md "Translation date: 2026-09-26" and VERIFICATION.md "date: 2026-09-26 (W2 authoring gate)" (controller assembly/gate date; authoring commit 908fdbacc is dated 2026-09-26). Immaterial terminological looseness in the controller-assembled companion.

## Class 5 — License/provenance (blocking): PASS

- Artifact header (:1-12) carries: unit-id, corpus-row, source-repo, source-commit (pin), source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer — the full A1 set.
- Header values verified: row CC-0210 ✓ (catalogue), repo/pin/path/sha256 ✓ (manifest + own shasum), license BSD-3-Clause ✓ (LICENSE file at `licenses/PiotrNap/escrow-smart-contract/e037ac7ea854/LICENSE` is verbatim BSD-3-Clause: three numbered conditions including the clause-3 "Neither the name…" non-endorsement clause + disclaimer), base commit ✓, lane `w2-cu-0210-adabasic` ✓ (matches the campaign convention `w{1,2}-cu-0NNN-adabasic` seen across accepted artifacts, ABA-24(2)), `reviewer: queued` ✓ correct for a first review round (ABA-24(1)).
- SOURCE.md carries the same provenance fields plus per-language artifact rows; all five sibling artifacts exist in the unit directory as listed.
- No GPL/AGPL; no license-hygiene escalation needed (A8).

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md (:11-14) records command (`dune exec adabasic -- parse <artifact>`, executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state parse-rejected-route-prelock, and the first diagnostic line.
- I reproduced the gate this session with the exact command named in the ask, from `/Users/angerman/Projects/zw3rk/cabol`:
  ```
  $ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.abas
  examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.abas:76:1: [ABAS-E2101] TARGET requires a dotted target name
  EXIT=1
  ```
  Byte-identical to VERIFICATION.md :14. (Run against the pre-installed binary in the current worktree; no build performed, per instructions.)
- **A6 determination — confirmed (true):** (a) every locked-surface form the artifact uses is fixture/authority/style-guide sanctioned (class 2 itemization; the rejecting form `TARGET PlutusV3` is the fixture's own spelling, and the style guide records that the pre-lock route rejects the locked fixture itself at base `2c2700dcc`); (b) the parse failure is reproduced and logged. Per rubric §5 the artifact stands accepted-pending-route; nothing may be weakened to satisfy the pre-lock route.

## Checks run (this session)

1. `shasum -a 256` artifact → `c9137267…cdc1a0c` — matches the ask's expected value.
2. `shasum -a 256` corpus source `EscrowContract.hl` → `446be0e8…ca01f65` — matches header/SOURCE.md/manifest CF-0013492.
3. `shasum -a 256` locked fixture `test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…f649d9` — matches style guide.
4. Read in full: artifact (107 lines), corpus source (135 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/adabasic.md`, locked fixture, LD-A3/LD-A4 sections of `PHASE8-DESIGN-ACTIONS.html`, CU-017 adabasic artifact (r2-ACCEPTed precedent).
5. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic reproduced byte-identical (above).
6. `grep -rn "EscrowDatumV1" lode/ examples/ test/` → campaign convention confirmed across pilot-r1/r2 CU-017, CU-207, CU-117, CU-164, CU-022, CU-039, CU-040, CU-042 reviews.
7. Catalogue/manifest cross-checks: `contract_catalogue.jsonl` CC-0210; `manifest/repositories.jsonl:87` (GH-0087 pin); `manifest/contract-files.jsonl:13492` (path+sha256); `licenses/PiotrNap/…/LICENSE` read in full (BSD-3-Clause verbatim).
8. `waves/W2-selection.md:88` → CU-210 row 23, license BSD-3-Clause.
9. `git log --format='%h %ad %s' --date=short -3 -- <artifact>` → authored in 908fdbacc (2026-09-26).
10. Header/lane convention census: `grep -h "' lane:" examples/corpus-idiomatic/cardano-2026-08-29/CU-2*/CU-2*.abas | sort -u` and `' date:` census — `w2-cu-0210-adabasic` and 2026-09-22..24 date spread match the accepted wave convention.
11. `ls` corpus `repositories/` → `HeliosLang/compiler/35440c890c12` present (GH-0048) — grounds observation O-1.
12. Unit directory listing → all five sibling artifacts + companions present as SOURCE.md claims.

## Not checked

- The sibling artifacts (.cabol/.clog/.karda/.pascard) — separate reviews; only their existence and SOURCE.md's listing of them was verified.
- Helios helper semantics (`TimeRange::new/contains`, `tx.time_range.start` on infinite bounds) by reading the corpus's HeliosLang/compiler pin — not load-bearing for this artifact (containment is reject-folded; kept fences transfer the source's own operators); flagged via O-1 instead.
- The route's behavior at a fresh build of base commit `2c2700dcc` — instructions forbid builds; the pre-installed binary at the current worktree reproduced VERIFICATION.md's recorded gate byte-identically, and the style guide pins the route's locked-fixture rejection at base.
- The translator's self-report — not in the repo, never requested or reconstructed (bias control, plan §9).

## Verdict

**ACCEPT** — zero blocking findings in all six classes; a6_confirmed **true** (accepted-pending-route). Observations O-1/O-2 are controller-owned record nits, recommended for correction at the next touch of the companion docs; they do not trigger a revise round.
