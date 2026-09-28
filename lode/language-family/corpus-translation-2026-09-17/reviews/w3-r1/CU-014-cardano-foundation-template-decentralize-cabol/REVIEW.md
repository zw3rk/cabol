# REVIEW — CU-014-cardano-foundation-template-decentralize × cabol (W3 review round 1)

**Verdict: ACCEPT** (coverage: **accepted-pending-route** — a6_confirmed; the pre-lock parse route
rejects the sanctioned locked-surface forms exactly as the A6 caveat describes). Zero findings in
all six rubric classes.

- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-27.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; campaign plan T-21, W3 review
  round 1 (no prior review round for this artifact).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.cabol`
  sha256 `97d826df708e777d7a8bb2d25b35ac1371d9717b12c5b7e0df034bc2981685dd` — **verified this
  session (`shasum -a 256`), matches the value the ask pins**.
- Corpus source of record read IN FULL this session:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/decentralized-identity/fullstack/DecentralizedIdentityValidator.scala`
  sha256 `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` — verified, matches the
  artifact header and SOURCE.md.

Bias control: the translator self-report was not consulted (it is not in the repo and was not
requested). `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were audited as claims; every
claim I could test is listed under "Checks run" with its outcome. None was credited as proof.

---

## Class 1 — Fidelity (blocking): PASS

The source is a dual-purpose `DataParameterizedValidator` (mint :84-253 + spend :257-346 of the
Scalus file, read in full). The artifact expresses the spending validator on the locked
single-purpose LINKAGE (`02 SPENDING-INFO USAGE DATA TAG 1.`, artifact :176) and records the mint
half as a boundary gap (banner :58-77; LIMITATIONS.md cabol §1). Per the review ask, a dual-purpose
source translated to its expressible purpose is acceptable when honestly recorded — judged here on
the recording, which is accurate (every citation below re-verified against the source this session).

Expressed-vs-recorded trace (source line numbers from my own read):

| Artifact | Source | Verdict |
|---|---|---|
| `IF SPEND-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (:192, :231) | `d.getOrFail("Datum required")` in all three arms (:273, :312, :329) | faithful; required up front for every arm, matching the source's per-arm requirement |
| `EVALUATE MATCHING REDEEMER WHEN CONSTR 0` = TRANSFER-OWNERSHIP (:193-194) | `SpendAction.TransferOwnership` is enum case 0 (:45-46) | faithful tag mapping |
| `WHEN CONSTR 1` / `WHEN CONSTR 2` = REVOKE-DELEGATE / REVOKE-ATTRIBUTE (:210, :219) | enum cases 1/2 (:47-48) | faithful |
| `WHEN OTHER REJECT "UNRECOGNISED SPEND ACTION"` (:226-227) | `redeemer.to[SpendAction]` fails on other data (:270) | faithful |
| Transfer: `VALIDATE SIGNATURE OF WS-CURRENT-OWNER` + `OF WS-NEW-OWNER` (:204-205) | `signatories.exists(_ === datum.ownerPkh)` (:280-283) and `exists(_ === newOwnerPkh)` (:285-289) | faithful — the authorization core, both gates kept |
| Transfer dropped legs: 'i'-token input scan, return-to-script quantity-1, new inline datum owner (:195-201 comments) | :276-277, :292-301, :303-307 | all recorded (LIMITATIONS.md §4-5), line citations verified accurate |
| REVOKE arms fail-closed `REJECT BECAUSE` (:217-218, :224-225) | source accepts owner-authorized revocations with ref-input owner scan + burn -1 (:309-344) | intentional rung-(b) posture per CBL-28, recorded as **stronger** with the net-relation sentence (banner :111-116; LIMITATIONS.md §6-7) |
| Mint arms not restated; minting rejects at boundary decode (banner :58-62) | mint handler :84-253 | recorded (LIMITATIONS.md §1); LD-C3's one-ScriptInfo rule makes the recording true |
| Seed `TxOutRef` parameter dropped (banner :106-108) | `param.to[TxOutRef]` used only in CreateIdentity (:88-91) | verified this session: `param` never referenced in the spend body (:264-345 grep → none) — "unused by the spending arm" is accurate |
| blake2b_224 token-name derivation dropped as mint-side-only (banner :109) | helpers :68-80; call sites :158, :192, :231 | verified: all three call sites are inside mint arms — "mint-side only" is accurate |
| Self-delegation intentionally allowed (banner :74-77) | source comment :152-155 | faithful record of policy intent |
| Datum shapes: all Constr 0; 1/5/3 fields (banner :36-42) | IdentityDatum :15-16, DelegationDatum :19-25 (5 fields), AttributeDatum :29-33 (3 fields) | accurate |
| Time-fence reading pinned for the record only; no VALIDATE TIME-RANGE written (banner :118-129) | fences :204-211 ride the dropped PublishAttribute mint arm | honest: nothing expressed, nothing claimed; CBL-27-style pinned readings with citations |

One faithfulness nuance, disclosed rather than hidden: all three datums are Constr 0, so the inner
`EVALUATE MATCHING SPEND-DATUM WHEN CONSTR 0 (WS-CURRENT-OWNER)` (:202-203) cannot distinguish a
5-field DelegationDatum from a 1-field IdentityDatum by tag. The source's `.to[IdentityDatum]`
rejects a wrong-field-count Constr 0 at decode. The lane flagged exactly this as uncertainty #1
(LIMITATIONS.md :21). I read the compiler lowering this session
(`src/midnight/midnight_ir.ml:12855-12870` — dispatch is a pure `data-constr-tag == n` comparison,
no arity check; `12800-12816` — binds extract fields positionally by index): a 5-field datum binds
field 0 (the 29-byte identityTokenName) into `WS-CURRENT-OWNER PIC X(28)` and proceeds to the
signature gate, where a 29-byte "owner" cannot match a 28-byte signatory entry — practically
fail-closed, same direction as the source's decode failure. Recorded, not silent; direction
preserving. No finding.

No policy-bearing literal, branch, or operator is missing without a limitations entry. Purpose is
not swapped (spending expressed; the header `purpose: minting+spending` records the source's
purpose, as accepted precedent CU-006 does).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact traced to an authority this session:

- Tagged positional LINKAGE — `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `TAG 1` SPENDING-INFO /
  `SPENDING-REF TAG 0` with `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` /
  sixteen TxInfo positions (7 FILLER, TIME-RANGE, SIGNATORY, 7 FILLER) — field-for-field the LOCK
  shape (LOCK:10-43) and LD-C3's normative projection.
- `03 SPEND-DATUM USAGE DATA OPTIONAL.` (artifact :183) — OPTIONAL on plain USAGE DATA, no TAG.
  The lane flagged it as not attested verbatim; I verified the sanction in the Phase 8 authority
  itself (`PHASE8-DESIGN-ACTIONS.html`, anchor `#ld-c3`, read this session): "**OPTIONAL is an
  independent CABOL data clause; it does not replace USAGE or TAG**" — the tagless form composes
  OPTIONAL with USAGE alone and leaves the Just payload opaque, which is exactly the artifact's
  three-way datum situation (LOCK needs TAG 0 because it declares VestingDatum sub-fields; this
  artifact declares none). Sanctioned.
- `IF SPEND-DATUM IS NOT OMITTED` dominating payload use — LOCK:47 pattern; LD-C3 dominance rule
  ("Payload fields are available only on paths dominated by IS NOT OMITTED") respected.
- `EVALUATE MATCHING <opaque USAGE DATA item> WHEN CONSTR n (binds) … WHEN OTHER END-EVALUATE` —
  FC05:68-88 + CBL-15 sanction the construct; CU-006 (W2 r2 ACCEPT, dossier read this session) is
  accepted precedent for matching on opaque `USAGE DATA` items (REDEEMER :166; HIGHEST-BIDDER :195)
  and for empty bind lists on multi-field constrs. The artifact's 1-of-2 subset bind
  (`WHEN CONSTR 0 (WS-NEW-OWNER)` on a 2-field redeemer) lies between FC05's full binds and
  CU-006's empty binds; the lowering (`midnight_ir.ml:12800-12816`) extracts by bind index, so the
  composition is legal and behaves as documented. Flagged in the banner (:131-136) per CBL-14.
- Bare `VALIDATE SIGNATURE OF <WS bind target>` (:204-205) — the FC05 canonical spelling
  (FC05:75,77,84 binds into WS then validates), explicitly a CBL-17 DO. Lane uncertainty #3
  resolved by the style guide itself: no OF-chain from a WORKING-STORAGE name to a LINKAGE field
  exists, and inventing one would be the illegal move.
- `REJECT BECAUSE "<literal>"` × 4 distinct literals + `ACCEPT` last + ELSE-datum guard — CBL-07,
  LOCK:52-55 shape.
- No `SCRIPT-PURPOSE.` on the tagged linkage — required by CBL-04 / LD-C3 ("SCRIPT-PURPOSE cannot
  accompany this linkage description", verified verbatim in the HTML authority); purpose carried in
  the banner (:8).
- grep sweep this session: no `PROGRAM-ID`/`REMARKS`/`COPY`/`FIELD-INDEX` misuse/`GO TO`/host-language
  paths (`txInfo.`, `datum.`, `ctx.`) — none present. No imports, no embedded UPLC (CBL-24, A7).

## Class 3 — Idiomaticity (quality): PASS

- Fixed COBOL columns verified byte-level this session: no tabs; every non-comment line starts at
  col 8+; division headers Area A; sentences Area B; `*` in col 7 for banner/comment lines (CBL-02,
  CBL-23).
- `CONTRACT-ID. CU-014-DECENTRALIZED-IDENTITY.` derived from the unit id; `END CONTRACT` matches
  (CBL-20). Verb-shaped paragraph `VALIDATE-IDENTITY-SPEND.` (CBL-20). `AUTHOR.`/`DATE-WRITTEN.`
  present (CBL-03).
- Banner documents datum/redeemer constr shapes with source line citations (FC05 long-form style,
  CBL-03); FILLER positions carry `*>` gap notes (LOCK:12-13 style, CBL-23).
- `WS-`-prefixed bind targets grouped per arm under 01/05 (CBL-21, FC05:46-53 pattern); signer
  hashes `PIC X(28)` (CBL-22); tx-id `PIC X(32)` (CBL-22).
- Conventions consistent with accepted precedents CU-005 (pilot r1) and CU-006 (W2 r2), both read
  this session: leading A1 comment block before IDENTIFICATION DIVISION, `purpose:` recording the
  source purpose, lane id shape `w3-cu-0014-cabol` (cf. accepted `w2-cu-006-cabol`,
  `pilot-cu-0005-cabol` — CBL-30(2) unit-based form).
- TIME-RANGE declared though unused — required for the sixteen-position projection (LD-C3);
  the banner explains why no `VALIDATE TIME-RANGE` appears (:118-120). Not a deviation.

No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited, none failed:

- Artifact sha256 `97d826df…85dd` ✓ (ask pin). Source sha256 `8f13588e…6e57` ✓ (header :6,
  SOURCE.md :9, ask pin).
- `param` unused in spend body — grep of :264-345 → no occurrence ✓ (LIMITATIONS.md §2).
- blake2b_224 helpers called only from mint arms (:158/:192/:231, all within :118-244) ✓
  (LIMITATIONS.md §8).
- Source line anchors: mint `inline def mint` opens :84, spend opens :257, helpers at :353/:370 ✓.
- Datum field counts 1/5/3 ✓; redeemer enum order Transfer=0/RevokeDeleg=1/RevokeAttr=2 ✓.
- Net acceptance relations stated for every arm (weaker on transfer, stronger on revokes, mint
  unreachable) — CBL-28 satisfied; the statements are true against the source I read.
- Five lane uncertainties disclosed candidly (LIMITATIONS.md :21), including the two compositions
  a less honest lane could have silently claimed as attested. Both resolve in the artifact's favor
  (class 2 above) — disclosure was the correct move and is credited.
- VERIFICATION.md cabol record (exit 1, parse-rejected-route-prelock, first diagnostic line
  `…cabol:153:36: examples/corpus-idiomatic/…`) reproduced byte-for-byte this session — the
  recorded line is a faithful prefix-truncation of the real first diagnostic line.
- SOURCE.md "Provenance verified by lane: yes" — independently re-verified by me (sha256 match).
  The campaign-level "120/120 provenance_ok" claim is outside my ability to test from this cell and
  is noted as not verified (nothing contradicts it).

No overstated fidelity, no missing limitations, no fake verification data.

## Class 5 — License/provenance (blocking): PASS

Header block (:1-12) carries all A1 fields: unit-id, corpus-row CC-0014, source-repo
cardano-foundation/cardano-templates, pinned commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`
(matches the ask), source-path (matches), source-sha256 (verified), license MIT, purpose,
base-commit `2c2700dcc…` (matches campaign pin), date 2026-09-27, lane w3-cu-0014-cabol,
`reviewer: queued` — correct for a first review round (CBL-30(1); never self-filled).
License independently confirmed: corpus repo `LICENSE` head reads "MIT License / Copyright (c)
2025 Cardano Foundation" ✓; W3-selection.md :86 lists the row MIT ✓.

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

Reproduced this session, the exact command the ask names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.cabol
examples/…/CU-014-…cabol:153:36: examples/…/CU-014-…cabol:153:36: Syntax error
 153 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

Exit 1, diagnostic at 153:36 on the first locked-surface line (`01 SCRIPT-CONTEXT USAGE DATA TAG
0.` — the same line shape that makes LOCK itself fail at 10:36, the A6 caveat in
`sections/cabol.md` :21-37). Matches VERIFICATION.md :11-14 (command, exit, mechanical state
`parse-rejected-route-prelock`, recorded diagnostic prefix).

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned (class-2
enumeration, each item verified against LOCK, the Phase 8 `#ld-c3` authority read this session,
FC05, and the accepted CU-006 precedent — no route-acceptance was credited as sanction); (b) the
parse failure is reproduced and logged. **a6_confirmed = true.** Coverage:
**accepted-pending-route**.

---

## Checks run (this review)

1. `shasum -a 256` on the artifact → `97d826df…85dd` ✓ matches the ask pin.
2. `shasum -a 256` on the corpus source `…/cbc86fc5d5a2/decentralized-identity/fullstack/DecentralizedIdentityValidator.scala`
   → `8f13588e…6e57` ✓ matches header/SOURCE.md/ask; source then read IN FULL (385 lines).
3. `_build/install/default/bin/cabol parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol`
   → exit 1, `Unknown keyword '0'` at 153:36 on the `USAGE DATA TAG 0.` line (verbatim above).
   No build run; the installed binary reproduced the recorded diagnostic exactly.
4. Read `REVIEW-RUBRIC.md`, `sections/cabol.md` (CBL-01…CBL-30), and the locked exemplar
   `test/family/locked_fc01/family_vesting_claim.cabol` in full.
5. Read FC05 `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` (EVALUATE
   MATCHING bind precedent, bare VALIDATE SIGNATURE on WS bind targets).
6. Read accepted precedents CU-006 (`…/CU-006-…-scal.cabol`, W2 r2 ACCEPT — same repo, same
   dual-purpose DataParameterizedValidator shape) and CU-005 header (pilot r1 ACCEPT) for
   convention consistency.
7. Extracted LD-C3 from `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
   (read-only) AND from the Phase 8 authority `…/PHASE8-DESIGN-ACTIONS.html` anchor `#ld-c3`
   (verbatim: "OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG";
   "SCRIPT-PURPOSE cannot accompany this linkage description").
8. Read the EVALUATE MATCHING lowering: `src/common/ast.ml:182-198,265-271` (construct
   documentation) and `src/midnight/midnight_ir.ml:12800-12816` (binds extract fields positionally
   by index), `:12855-12870` (arm dispatch is a pure `data-constr-tag` comparison, no arity check).
9. grep/sed audits on the source: `param` unused in spend body ✓; token-name helper call sites all
   inside mint arms ✓; line anchors :84/:253/:257/:346/:353/:367/:370/:384 ✓.
10. Byte-level column audit of the artifact (python): no tabs; all non-comment lines begin at
    col 8+; comment lines carry `*` in col 7 ✓.
11. grep sweep of the artifact for banned/host-language forms (SCRIPT-PURPOSE, PROGRAM-ID,
    REMARKS, COPY, FIELD-INDEX, GO TO, STOP RUN, `txInfo.`/`datum.`/`ctx.`) → none ✓.
12. Read SOURCE.md, LIMITATIONS.md (all five language sections), VERIFICATION.md in full;
    audited the cabol claims (classes 4-6 above).
13. Corpus repo `LICENSE` head → "MIT License / Copyright (c) 2025 Cardano Foundation" ✓;
    W3-selection.md :86 row (CC-0014, MIT, repo, path) matches the header ✓.

## What I did NOT check

- I did not execute the artifact or the source (corpus execution forbidden; no builds run — the
  parse used the pre-built `_build/install/default/bin/cabol` snapshot, which existed and ran).
- I did not verify the vendored scalus snapshot internals the banner cites for the time-fence
  readings (Contexts.scala) — no time fence is expressed in the artifact, so nothing semantically
  depends on those citations; they are for-the-record pins.
- I did not audit the sibling-language artifacts (.abas/.clog/.karda/.pascard) or their
  LIMITATIONS/VERIFICATION sections beyond noting their presence — other reviews' subjects.
- The campaign-level "120/120 provenance_ok" claim in SOURCE.md :15 is a wave-level assertion I
  could not test from this cell; the unit-level provenance (the part that matters here) was
  independently verified.

## Verdict

**ACCEPT** — accepted-pending-route. Zero findings in all six rubric classes; a6_confirmed = true
(all locked-surface forms authority-sanctioned; parse failure reproduced and logged).
