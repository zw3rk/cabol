# REVIEW — CU-021-cardano-foundation-template-htlc-aiken x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.cabol`
- Artifact sha256: `a9af3d4c914428672542b482bc2e9c837d385376969160f2df595235167d7bb7` — matches the ask's pin; verified this session with `shasum -a 256`
- Corpus row: CC-0021 (Cardano Foundation template — HTLC (Aiken)), category HTLC / atomic swap, license MIT (row data per the ask; campaign ledgers not read this session — see "Not checked")
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in repo history and is an ancestor of HEAD (`git merge-base --is-ancestor` → true); `git log 2c2700dcc..HEAD -- src/` is **empty**, so the parse route's sources are unchanged between the baseline pin and this working tree

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-5 at the end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is").

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-021 x cabol` (W1 review round 1, campaign plan T-14/T-21). Reviewer is not the author lane (`w1-cc-0021-cabol`, artifact header line 11). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims, audited against reality, and credited as nothing else (bias control, plan §9).

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source read IN FULL this session (43 lines): `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/onchain/aiken/validators/htlc.ak`, sha256 `5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca` — matches the corpus record of the ask and artifact header line 6 via my own `shasum -a 256`. `LIMITATIONS.md` = the unit's LIMITATIONS.md, cabol section.

| Source (htlc.ak) | Disposition | Evidence |
|---|---|---|
| `validator htlc(secret: ByteArray, expiration: Int, owner: VerificationKeyHash)` (17); hash-as-parameter trust model (8-10) | Relocated to the spending datum in source order per CBL-30(3) (locked surface has no validator-parameter construct) | artifact 95-99: `HTLC-DATUM` fields SECRET-DIGEST `PIC X(32) USAGE BYTE-STRING`, EXPIRATION `USAGE POSIX-TIME`, OWNER-PKH `PIC X(28) USAGE PAYMENT-KEY-HASH`; instance/trust-model change disclosed banner 34-41 and LIMITATIONS:25 |
| `_datum: Option<Data>` ignored (19) | Tightened fail-closed: datum required | artifact 113 `IF HTLC-DATUM IS NOT OMITTED` / 132-133 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"`; disclosed LIMITATIONS:26 and in-art comment 104-106 |
| `pub type Htlc { GUESS { answer: ByteArray }; WITHDRAW }` (12-15) → Constr 0 / Constr 1 | Correct declaration-order tags; banner documents the wire shape | banner 22-27 ("Constr 0 GUESS (field 0 answer…)", "Constr 1 WITHDRAW (no fields)"); arms `WHEN CONSTR 0 (RL-ANSWER)` (115), `WHEN CONSTR 1 ()` (122) |
| GUESS: `sha2_256(answer) == secret` (29), no signature/time constraint (26-28) | **Expressed**, polarity-equivalent (reject-on-inequality ⇔ accept-on-equality); no signer or time gate added | artifact 116 `CALL "sha256" USING RL-ANSWER RETURNING WS-HASH`, 117-120 `IF WS-HASH IS NOT EQUAL TO SECRET-DIGEST OF HTLC-DATUM REJECT BECAUSE "PREIMAGE DOES NOT HASH TO COMMITMENT"` |
| GUESS answer width: source accepts arbitrary-length ByteArray | Recorded limitation: bind target is `PIC X(32)` (FC05/FC06 bind convention; no variable-length byte-array leaf on the locked surface) | artifact 62 `05 RL-ANSWER PIC X(32).`; banner 43-49; LIMITATIONS:27 (non-32-byte preimages reject here, source would accept) |
| WITHDRAW: `and { valid_after(validity_range, expiration), key_signed(extra_signatories, owner) }` (33-36) | **Expressed** as the same conjunction, both legs | artifact 123-124 `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER EXPIRATION OF HTLC-DATUM`; 125-126 `VALIDATE SIGNATURE OF OWNER-PKH OF HTLC-DATUM USING TX-INFO OF SCRIPT-CONTEXT` |
| `valid_after` strictness (30-32 comment: "pins the tx strictly after") | STRICT reading correct and pinned by CBL-27, not re-judged per cell | `IS AFTER` = the CBL-27 DO spelling for vodka `valid_after` (sidan-lab/vodka **0.1.23** — pin verified this session in corpus `htlc/onchain/aiken/aiken.lock`: `name = "sidan-lab/vodka"` / `version = "0.1.23"`); `docs/TIME_VALIDATION_GUIDE.md:67-68` documents `IS AFTER` as RANGE-START > operand; identical spelling in CU-005 `.cabol:142-143` (r1 ACCEPT) and CU-041 `.cabol:84-85` (T-17 F-1 re-spell), both read this session; banner 26-32 cites all of this |
| `key_signed(extra_signatories, owner)` (35); `owner: VerificationKeyHash` | `VALIDATE SIGNATURE OF` locked qualified form; 28-byte `PAYMENT-KEY-HASH` is the surface's sanctioned spelling for a signer hash (LOCK:41-42 does the same for vesting's `beneficiary`) | artifact 76-78 `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` (binds `extra_signatories` position 8 as LOCK:20-22), 125-126; CBL-17/CBL-22 |
| `else(_) { fail }` (40-42) | Represented at the tagged LINKAGE boundary (non-spending purposes cannot decode `SPENDING-INFO TAG 1`); `SCRIPT-PURPOSE.` correctly NOT emitted (CBL-04: TAG 1 is the one purpose declaration) | artifact 88 `02 SPENDING-INFO USAGE DATA TAG 1.`; header line 8 `* purpose: spending`; banner 49-51; LIMITATIONS:30 |
| `valid_before` imported (4) but unused in the body | No policy content; recorded, correctly not translated | grep over htlc.ak this session: `valid_before` appears only at line 4; LIMITATIONS:29 |
| `_utxo: OutputReference` unused (21) | Declared positionally (position is the encoding, CBL-09), unused | artifact 89-91 SPENDING-REF/TX-ID/TX-INDEX, exactly LOCK:35-37 |
| `let Transaction { extra_signatories, validity_range, .. } = tx` (24) | Fields bound via the positional TX-INFO declaration | artifact 75 TIME-RANGE `USAGE POSIX-TIME-RANGE` (position 8 of TxInfo per LOCK:19), 76-78 SIGNATORY |
| Net acceptance relation (CBL-28 mandatory sentence) | Present and **verified accurate** this session | LIMITATIONS:28: "neither weaker nor stronger on well-formed spending instances with 32-byte commitment and 32-byte preimage (predicates coincide, including the STRICT valid_after); stronger (rejects) on datum-absent/malformed attempts and on non-32-byte preimages" — matches my arm-by-arm comparison above |
| Purpose (A9) | Preserved: spending in, spending out; no swap | header line 8; TAG 1 boundary; source is a `spendingValidator`-shape Aiken validator |

No policy-bearing literal, branch, operator, or state transition of the source is missing, altered, or inverted without a limitations entry. The two deviations that change acceptance (datum-required tightening; X(32) preimage width) both move in the reject direction and are disclosed with the net relation sentence — honest tightening, not silent simplification.

## Class 2 — Surface legality: PASS (blocking class, no finding)

Every construct traces to LOCK / FC05 / FC06 / the style guide / Phase 8 LD-C3 / accepted pilot precedent:

| Artifact form (lines) | Sanction |
|---|---|
| Leading A1 provenance block as col-7 `*` comments (1-12), then IDENTIFICATION with `CONTRACT-ID.` / `AUTHOR. "<lit>".` / `DATE-WRITTEN. "<date>".` (13-16) | CU-005 `.cabol:1-16` and CU-041 `.cabol:1-16` (both accepted with this exact layout); CBL-03 |
| No `SCRIPT-PURPOSE.` (tagged LINKAGE) | CBL-04 (Phase 8 LD-C3 unconditional); LOCK carries none |
| `ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` / `COMPILER-TARGET. CARDANO-UPLC-V3.` (53-55) | CBL-05; FC01:10-12; LOCK:3-5 |
| `01 WS-HASH PIC X(32) VALUE SPACES.` (59) | FC06:17 verbatim |
| `01 WS-BIND-GUESS.` / `05 RL-ANSWER PIC X(32).` per-arm bind group in WORKING-STORAGE (61-62) | FC05:43-53 pattern (WS-BIND-TL / TL-OWNER-PK …) |
| Locked tagged positional LINKAGE: `USAGE DATA TAG 0/1`, 13× `FILLER USAGE DATA. *>` slots, `USAGE POSIX-TIME-RANGE`, `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, `02 REDEEMER USAGE DATA.`, `TAG 0 OPTIONAL` datum (66-99) | LOCK:10-43 line-for-line (only the datum payload differs); CBL-09; Phase 8 LD-C3 (read this session in `PHASE8-DESIGN-ACTIONS.html`: "Use TAG for a Plutus Data constructor alternative… FILLER consumes one unused position") |
| Datum field typings `PIC X(32) USAGE BYTE-STRING` / `USAGE POSIX-TIME` / `PIC X(28) USAGE PAYMENT-KEY-HASH` (96-99) | LOCK:36,41-43; CU-005:103-108 (`EXPIRATION USAGE POSIX-TIME.` verbatim); CU-041:62-64 (`OWNER-PKH PIC X(28) USAGE PAYMENT-KEY-HASH` verbatim); CBL-22 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (101) | LOCK:45; CBL-06 |
| `IF HTLC-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE … END-IF.` (113, 132-134) | LOCK:47-55; CBL-13 |
| `EVALUATE MATCHING REDEEMER` + `WHEN CONSTR n (binds)` + empty-binds `WHEN CONSTR 1 ()` + `WHEN OTHER` + `END-EVALUATE` (114-130) | FC05:68-88 (CBL-15); `EVALUATE MATCHING REDEEMER` and `WHEN CONSTR n ()` verbatim from CU-005:118-146 (r1 ACCEPT) |
| `CALL "sha256" USING RL-ANSWER RETURNING WS-HASH` (116) | FC06:48 verbatim pattern; CBL-25 documented builtin spelling (LD-C4) |
| `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER EXPIRATION OF HTLC-DATUM` (123-124) | CBL-27 DO (CU-005:142-143; CU-041:84-85); range field named `TIME-RANGE` per CBL-18 |
| `VALIDATE SIGNATURE OF OWNER-PKH OF HTLC-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (125-126) | LOCK:48-49 verbatim pattern; CBL-17; qualified `OF` access per CBL-12 |
| `REJECT BECAUSE "<distinct literal>"` per failing branch (119-120, 128-129, 133) | CBL-07; three distinct reason literals |
| `ACCEPT` inside the guarded arm, sentence period after `END-IF.` (131, 134); `END CONTRACT CU-021-HTLC.` matching CONTRACT-ID (135) | LOCK:52-56; CU-005:147-151; CBL-01/CBL-07 |

Mechanical surface checks run this session on the artifact: no tabs (`grep -n "$(printf '\t')"` → no match); every full-line comment has `*` exactly in column 7 and no line violates the Area A/B margins (awk scans → empty); single self-contained file, no `COPY`, no pseudo-import, no embedded UPLC, no host-language spelling in code lines (`awk` strips col-7 comments; grep for `==`, `&&`, `||`, `txInfo`, `tx_info`, `fn`, `when … is {`, `import`, `COPY` → no match). Comment mentions of "Constr 0 [TxInfo, Redeemer, ScriptInfo]" (65, 87, 92) mirror LOCK's own comments (LOCK:9, 33, 39) — documentation of the wire shape, which CBL-15 requires in the banner, not leakage.

Route behavior was NOT used as the legality test (ask §2): the artifact is judged by sanction, and it uses only sanctioned locked-surface forms.

## Class 3 — Idiomaticity: PASS (quality class, no finding)

The artifact reads as LOCK composed with FC05/FC06: the byte-identical locked LINKAGE skeleton, FC06's hash-check idiom (`WS-HASH` scratch + `CALL "sha256"` + `IS NOT EQUAL TO` + `REJECT BECAUSE`), FC05's per-arm bind groups (`WS-BIND-GUESS`/`RL-ANSWER` mirrors `WS-BIND-TL`/`TL-OWNER-PK`), CU-005's redeemer dispatch shape including its all-caps reason literals. Verb-noun paragraph `VALIDATE-HTLC` and contract-derived `CONTRACT-ID. CU-021-HTLC.` follow CBL-20 and the CU-005 abbreviation precedent (`CU-005-AUCTION`); datum group named after the contract per CBL-08; numbered policy-step comments in the PROCEDURE (104-111) follow the FC04/CBL-23 pattern; banner documents Constr tags and datum shape as CBL-15 requires. No non-idiomatic-but-legal construct found; no rewrite suggestions needed.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim in SOURCE.md, the cabol section of LIMITATIONS.md, and the cabol entry of VERIFICATION.md was audited against reality this session (source file read in full and re-hashed; artifact read in full and re-hashed; helpers grepped; aiken.lock, LICENSE, vesting.ak, auction.ak read):

- SOURCE.md CC-0021 block: repo/pin/path/sha256/MIT all verify (`shasum -a 256` on htlc.ak → `5068f8f7…74ca` matches; corpus `LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation"); artifact path exists and hashes to the ask's pin; base commit matches the campaign pin.
- LIMITATIONS cabol entries 25-31: each verified against artifact and source (see Class 1 table); the net acceptance relation sentence (28) is accurate; "valid_before imported but unused" (29) confirmed by grep; "Parser not run (ask forbids)" (31) is consistent with the controller-run VERIFICATION.md entry, which I reproduced independently.
- Lane uncertainties (33): locked forms listed match the artifact exactly; datum field typings do follow LOCK/CU-041 conventions (verified verbatim above); "Aiken constructor tags assumed to follow declaration order (GUESS=0, WITHDRAW=1)" is the correct Aiken semantics and matches htlc.ak:12-15; "This is the first cabol parameter relocation in this repo family" — **verified plausible**: the two prior locked-cabol artifacts come from paramless sources (`vesting.ak:22 validator vesting {`, `auction.ak:38 validator auction {`, both read this session), and LOCK's VESTING-DATUM mirrors vesting.ak's own `VestingDatum` type, not parameters; "relocation … chosen because the policy predicate is fully expressible over the datum" — confirmed, and it is the CBL-30(3) default regardless.
- VERIFICATION.md cabol entry: no fake data — exit code, mechanical state, and first diagnostic line all reproduce (Class 6).

No overstated fidelity claim, no missing limitation, no fabricated verification data. Nothing rises to a class-4 finding.

## Class 5 — License/provenance: PASS (blocking class, no finding)

Artifact header (lines 1-12) carries every A1 field: unit-id (1), corpus-row CC-0021 (2), source-repo (3), source-commit pin (4), source-path (5), source-sha256 (6, matches my own hash of the corpus file), license MIT (7, matches corpus LICENSE; MIT is not GPL/AGPL — A8 clean), purpose spending (8), base-commit (9, matches the campaign pin), date 2026-09-22 (10), lane `w1-cc-0021-cabol` (11), reviewer `queued (a senior review is pending)` (12). This is review round 1, so `queued` is the correct token (the reviewer-id-bearing form appears only on already-reviewed artifacts — cf. CU-041 `.cabol:12`, filled by the controller after its smoke review). SOURCE.md carries the same provenance set. See O-2/O-3/O-4 for three non-blocking companion/header observations.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md (cabol section, lines 17-21) records: command `dune exec cabol -- parse <artifact>` (executed via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line `…CU-021….cabol:66:36: …CU-021….cabol:66:36: Syntax error |   66 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0. …`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.cabol
examples/…/CU-021-cardano-foundation-template-htlc-aiken.cabol:66:36: examples/…/CU-021-cardano-foundation-template-htlc-aiken.cabol:66:36: Syntax error

  66 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

exit=1
```

Exit 1, same position (66:36), same first diagnostic line, same root error (`Unknown keyword '0'`) as the recorded LOCK baseline failure (HARNESS.md: cabol `:10:36` rejects `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`; style-guide A6 caveat: LOCK exit 1, `Unknown keyword '0'`) — the artifact's line 66 is LOCK's line 10 displaced by the provenance banner. The rejection stems exclusively from the locked tagged-LINKAGE form, which is authority-sanctioned (Class 2), never from an unsanctioned construct.

Binary-freshness due diligence (no build run — forbidden): `_build/default/src/cabol.exe` mtime Sep 14 08:54; `find` over all `.ml/.mli/.mly/.mll` outside `_build` shows **no compiler source newer than the binary** (only unrelated lode evidence fixtures); `git log 2c2700dcc..HEAD -- src/` is empty (last src commits 2026-09-14, pre-dating the base pin). The exe therefore reflects the base-pin parse route.

## A6 determination: **true**

(a) Every locked-surface form the artifact uses is sanctioned by LOCK / Phase 8 LD-C3 / CBL-09,12,13,14,15,17,18,25,27 / the r1-ACCEPTED CU-005 and CU-041 precedents (Class 2 table, form by form); and (b) the parse failure is reproduced by me this session and logged in VERIFICATION.md with matching exit code, state, and first diagnostic line. Per rubric §5 the artifact qualifies for `accepted-pending-route`; per the style guide it must NOT be weakened to satisfy the pre-lock route.

## Non-blocking observations (no artifact change required)

- **O-1** Reviewer token reads `queued (a senior review is pending)` (header 12) where the work-order template says "the lane always writes the literal `reviewer: queued`". The token leads with `queued`, asserts no reviewer identity, and the gloss is wave-wide (CU-022, CU-017, CU-029 headers read this session share it). Compliant in substance; controller may normalize the gloss at integration.
- **O-2** SOURCE.md records "Translation date: 2026-09-23" while the artifact header/date-written say 2026-09-22 (the work-order-pinned date, shared by the sibling W1 headers). Companion-level inconsistency; the artifact follows the pin. Controller may reconcile SOURCE.md.
- **O-3** Lane id `w1-cc-0021-cabol` is CC-row-based, while CBL-30(2) prescribes unit-based `wave-<unit-slug>-cabol`. The sibling lanes report the id was dictated verbatim by the work order and flag coverage.jsonl reconciliation to the controller (LIMITATIONS adabasic/cardalog/pascard uncertainty notes). Header carries a lane field; format reconciliation is the controller's per CBL-30(2) ("matching coverage.jsonl").
- **O-4** The `WHEN OTHER REJECT BECAUSE "HTLC REDEEMER NOT RECOGNISED"` arm (127-129) has no source counterpart (Aiken `when` is statically exhaustive) but is mandatory on this surface (CBL-14) and matches CU-005:144-145. The adabasic LIMITATIONS section itemizes its analogous arm (line 17); the cabol section does not. No action needed — a style-mandated form is not a deviation.
- **O-5** `cabol.exe` was built (Sep 14 08:54) before the author timestamps of the last src commits (Sep 14 09:59-10:01), but no source file is newer than the binary and the working tree is what dune would consider current — recorded for completeness; the parse evidence stands.

## Checks run this session (all from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` on corpus `htlc.ak` → `5068f8f7…74ca` (matches pin); on the artifact → `a9af3d4c…7bb7` (matches ask pin).
2. Read in full: artifact (135 lines), htlc.ak (43 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md (STYLE-GUIDE v1.1), LOCK `test/family/locked_fc01/family_vesting_claim.cabol`, FC05 and FC06 `ref.cabol`, CU-005 and CU-041 `.cabol`, HARNESS.md (parse-route/baseline sections), WORK-ORDER-TEMPLATE.md (header/reviewer rules), vesting.ak, aiken.lock (htlc), LICENSE (head), TIME_VALIDATION_GUIDE.md (`IS AFTER` entry), Phase 8 HTML (LD-C3 extracts).
3. Parse gate: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-021-cardano-foundation-template-htlc-aiken/CU-021-cardano-foundation-template-htlc-aiken.cabol` → exit 1, `66:36 Syntax error`, `Error: Unknown keyword '0'` (full output in Class 6).
4. `git merge-base --is-ancestor 2c2700dcc HEAD` → true; `git log --oneline 2c2700dcc..HEAD -- src/` → empty; `git log -3 -- src/` → last touched 2026-09-14.
5. Binary freshness: `ls -la _build/default/src/cabol.exe` (Sep 14 08:54) + `find` for newer `.ml/.mli/.mly/.mll` outside `_build` → none under `src/`.
6. `grep` over htlc.ak for `valid_before|valid_after|sha2_256|key_signed` → `valid_before` only at import line 4; helper uses at 29/34/35 as translated.
7. Layout/leakage scans on the artifact: tab grep (none), awk col-7/margin scans (clean), awk comment-strip + foreign-syntax grep (clean), `wc -l` → 135.
8. `shasum -a 256` on LOCK (`e04afa5e…`, matches style-guide pin) and PHASE8 HTML (`454ed2ab…f9bf4`, matches style-guide pin).
9. Header-field comparison across sibling W1 artifacts (CU-022/CU-017/CU-029 `.cabol` heads) for lane/date/reviewer conventions.

## Not checked (out of scope or forbidden this ask)

- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — not read or written, per lane law; row data taken from the ask; lane-id ↔ coverage.jsonl reconciliation (O-3) left to the controller.
- No `dune build`/`make` run (forbidden); the pre-existing binary was used as-is, with the freshness due diligence above.
- No compile/execute of the artifact beyond `parse` — the pre-lock route rejects the locked forms, so no semantic run exists at base; no UPLC output was inspected.
- Sibling-language artifacts (adabasic/cardalog/karda/pascard) were not reviewed (single-artifact ask); they were read only where the cabol companions cross-reference them.
- The vodka 0.1.23 `valid_after` implementation source itself is not in the pinned corpus snapshot (no `cocktail/` package tree); the STRICT reading rests on CBL-27's pinned mapping, the source's own comment (htlc.ak:30-32), the aiken.lock version pin, and the CU-005/CU-041 accepted spellings — the same ground the pilot reviews used.
- The filled W1 work order for this lane is not in the repo (only WORK-ORDER-TEMPLATE.md); "lane id and date dictated by the work order" rests on the sibling lanes' controller-assembled notes and the wave-wide header consistency.
- The translator's self-report was neither requested nor reconstructed (bias control).

## Writes this session

Only this file and `SHA256SUMS` inside `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-021-cardano-foundation-template-htlc-aiken-cabol/` (directory created with `mkdir -p`). No artifact, companion, ledger, src, test, example, or migration-dossier file was modified.
