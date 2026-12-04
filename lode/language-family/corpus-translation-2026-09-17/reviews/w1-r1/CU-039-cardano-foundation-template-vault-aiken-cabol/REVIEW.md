# REVIEW — CU-039-cardano-foundation-template-vault-aiken x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.cabol`
- Artifact sha256: `aefef6aaf37958308cbd76781fbc2c45f6a55ea865177c1d80318a9b55feb6df` — matches the ask's pin; verified this session with `shasum -a 256`
- Corpus row: CC-0039 (Cardano Foundation template — Vault (Aiken)), category Wallet / custody, license MIT. Row independently confirmed against the corpus catalogue (`catalogue/tables/contract_catalogue.jsonl`, ID `CC-0039`, "Vault / custody", "Wallet / custody", purpose "Spending") and the corpus license file (`licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE:1` = "MIT License")
- Source of record: repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path `vault/onchain/aiken/validators/vault.ak`; my own `shasum -a 256` of the local corpus file gives `7b3968ac1ce84a3a7eeb66e195a78d3aba7d2492a6169373b41980dbcdfb32ba` — matches the ask's expected hash, the artifact header (line 6), and SOURCE.md
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present, an ancestor of HEAD (`git merge-base --is-ancestor` → true), and `git diff --stat 2c2700dcc..HEAD -- src/` is **empty** (the parse route's sources are unchanged between the baseline pin and this working tree; last `src/` change at both points is `b8b2ee569`)

Zero blocking findings in all six rubric classes. Non-blocking observations O-1..O-6 at the end; none requires an artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is").

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; reviewer lane `reviewer cu-039 x cabol` (W1 review round 1, campaign plan T-14/T-21). Reviewer is not the author lane (`w1-cc-0039-cabol`, artifact header line 11). The translator's self-report was not in the repo and was not requested or reconstructed; SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as controller-assembled claims, audited against reality, and credited as nothing else (bias control, plan §9).

## 1. Fidelity (blocking) — PASS

Source read in full (`vault.ak`, 104 lines). Every policy-bearing element is traced, expressed, or recorded:

| Source element (vault.ak) | Artifact treatment | Evidence |
|---|---|---|
| `Action { WITHDRAW, FINALIZE, CANCEL }` (20-24), Aiken enum → Constr 0/1/2 declaration order | `EVALUATE MATCHING REDEEMER` with `WHEN CONSTR 0/1/2` arms | artifact 132-163; banner 27-28 |
| WITHDRAW owner signature `key_signed(extra_signatories, owner)` (67) | expressed: `VALIDATE SIGNATURE OF OWNER-PKH OF VAULT-DATUM USING TX-INFO OF SCRIPT-CONTEXT` | artifact 139-140 |
| WITHDRAW conservation leg: lovelace back to script address == spent lovelace (47-51, 66) | inexpressible (no output scan / address type / value arithmetic), recorded, not restated | LIMITATIONS cabol §4; banner 56-65 |
| WITHDRAW per-continuing-output reschedule discipline: inline `WithdrawDatum`, `valid_after(range, lock_time)` (52-64) | inexpressible, recorded ("a reschedule may backdate or omit the lock_time stamp") | LIMITATIONS cabol §5; banner 59-65 |
| FINALIZE datum presence `expect Some(withdraw_datum) = datum` (75) | `IF VAULT-DATUM IS NOT OMITTED` | artifact 131; LOCK:47 pattern |
| FINALIZE `key_signed` (77) | `VALIDATE SIGNATURE OF OWNER-PKH …` | artifact 152-153 |
| FINALIZE `valid_after(self.validity_range, waitTime + withdraw_datum.lock_time)` (78) — vodka 0.1.23, STRICT | `COMPUTE WS-READY-AT = WAIT-TIME OF VAULT-DATUM + LOCK-TIME OF VAULT-DATUM` then `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER WS-READY-AT` | artifact 147-151; CBL-27 pins vodka `valid_after` → `IS AFTER`; banner 49-54 |
| CANCEL owner signature (95) | `VALIDATE SIGNATURE OF OWNER-PKH …` | artifact 159-160 |
| CANCEL conservation leg (88-92, 94) | inexpressible, recorded | LIMITATIONS cabol §6; banner 56-59 |
| `else(_) { fail }` (101-103) | non-spending purposes reject at the tagged LINKAGE boundary (`SPENDING-INFO USAGE DATA TAG 1`) | artifact 113; banner 75-78; Phase 8 LD-C3 ("TAG 1 on SPENDING-INFO is the one purpose declaration") |
| validator params `owner: VerificationKeyHash, waitTime: Int` (30) | relocated to the spending datum in source order ahead of `lock_time` (CBL-30(3) default), instance/trust-model change disclosed | artifact 118-121; banner 30-47; LIMITATIONS cabol §1-2 |
| WITHDRAW/CANCEL read no input datum in the source (46, 86 — verified: neither arm binds `datum`) | artifact requires the datum on all arms (relocated owner must be known); datum-less paths reject `"SPENDING DATUM IS REQUIRED"` — narrowing recorded | artifact 131, 165-167; banner 43-47; LIMITATIONS cabol §3 |
| Purpose: spending (source `spend` validator, 31) | never swapped; `* purpose: spending` in banner (line 8), TAG 1 linkage; no `SCRIPT-PURPOSE.` (correct on the locked tagged linkage, CBL-04 / LD-C3) | artifact 8, 113; grep for `SCRIPT-PURPOSE` → no hit |

Every vault.ak line citation in the banner and the cabol LIMITATIONS section (17-18, 46, 47-51, 53-64, 66, 67, 75, 77, 78, 86, 88-92, 94, 95, 101-103) was checked against the source as read; all accurate (one immaterial boundary nit: the continuing-output block's `outputs` pipe starts at line 52, cited as 53-64 — see O-4). The strict-time reading is corroborated by the pinned corpus's own off-chain driver: `vault/offchain/pycardano/vault.py` — "validity_start must be strictly greater than that boundary" and `validity_start = max(finalize_after_slot + 1, tip - 5)` (read this session). `WHEN OTHER → REJECT BECAUSE "VAULT REDEEMER NOT RECOGNISED"` (artifact 161-162) is the sanctioned fail-closed for unknown Constr tags (CBL-14/CBL-15: "Unknown redeemer/datum shapes are policy failures"), matching pilot-accepted CU-005 (`UNRECOGNISED AUCTION ACTION`, CU-005 `.cabol:144-145`).

The CBL-28 posture choice is recorded with the required net acceptance relation sentence (LIMITATIONS cabol §7: "weaker than source on conservation/reschedule legs, narrower on datum-less paths; FINALIZE matches the source"; same in banner 70-75), and the artifact/LIMITATIONS honestly call the WITHDRAW/CANCEL posture "fail-open under owner signature" — no overstated fidelity anywhere.

## 2. Surface legality (blocking) — PASS

Judged by sanction, not by route acceptance (ask, class 2; rubric §5).

- **LINKAGE block is the locked fixture's, positionally exact.** Byte-compare (python, this session) of artifact 91-110 vs LOCK 10-29: 19/20 lines byte-identical; the only difference is the FILLER tail comment `*> outputs (scan; gap)` (artifact 95) annotating the recorded output-scan gap — exactly the CBL-09 `*>` annotation practice. Artifact 111-121 continues LOCK 31-43's shape (`02 REDEEMER USAGE DATA.`; `02 SPENDING-INFO USAGE DATA TAG 1.`; `03 SPENDING-REF USAGE DATA TAG 0.` with `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`; `03 VAULT-DATUM USAGE DATA TAG 0 OPTIONAL.` with typed `PAYMENT-KEY-HASH` / `POSIX-TIME` fields) — LOCK's blank separator lines are dropped, a cosmetic delta only. No positional field renumbered or dropped (CBL-09 DON'T satisfied).
- **Locked forms used** — `USAGE DATA TAG n`, `FILLER USAGE DATA.`, `USAGE POSIX-TIME-RANGE`, `PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, `USAGE DATA TAG 0 OPTIONAL`, `USAGE POSIX-TIME`, `USAGE BYTE-STRING`, `USAGE INTEGER`, `IF … IS NOT OMITTED`, `PROCEDURE DIVISION USING SCRIPT-CONTEXT`, qualified `VALIDATE SIGNATURE OF … OF … USING TX-INFO OF SCRIPT-CONTEXT`, qualified `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS …` — all sanctioned by LOCK:10-55 / CBL-09/12/13/17/18 and Phase 8 LD-C3/FAM-2 (verified in the AUTH HTML this session: "One inline, tagged LINKAGE record with ordered positional fields. Locked replacement"; "TAG 1 on SPENDING-INFO is the one purpose declaration. OPTIONAL … accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]"; "SCRIPT-PURPOSE cannot accompany this linkage description").
- **`IS AFTER`** for the vodka `valid_after` fence: pinned by CBL-27 (STRICT → `IS AFTER`), attested in pilot-accepted CU-005 `.cabol:142-143` and CU-041 `.cabol:84-85` (both read this session) and W1 sibling CU-021 `.cabol:124` (ACCEPT this round). The banner's "matching CU-005/CU-021/CU-041" claim (line 54) verified.
- **`EVALUATE MATCHING REDEEMER` / `WHEN CONSTR n ()` / `WHEN OTHER` / `END-EVALUATE`**: CBL-15 + FC05:68-88 pattern; the empty bind list `()` for nullary enum constructors is attested in pilot-accepted CU-005 `.cabol:119/129/133` and widespread across the corpus set (CU-017, CU-021, CU-022, CU-031, CU-037, CU-038, CU-040, CU-117, CU-204 — grep this session). `EVALUATE MATCHING REDEEMER` on the LOCK-shaped `02 REDEEMER USAGE DATA.` item matches CU-005:118 / CU-017:118 / CU-021:114.
- **`COMPUTE WS-READY-AT = WAIT-TIME OF VAULT-DATUM + LOCK-TIME OF VAULT-DATUM`** (artifact 147-149): grammar-attested — `docs/CABOL - Formal Grammar Specification.md:143` `<compute-statement> ::= COMPUTE <identifier> = <arithmetic-expression>` (line number verified; GRAMMAR is a floor per the style guide's A6 caveat). Pre-lock exemplars: `examples/complex/token_faucet.cabol:53-54` (break after `=`), `examples/defi-staking-example.cabol:71` (single-line COMPUTE). The trailing-operator continuation break (artifact 148 ends `+`) is unattested with `+` specifically — the lane disclosed this (LIMITATIONS uncertainty 2) — but the identical continuation shape after trailing `-`/`*` appears in corpus sibling CU-211 `.cabol:167-172, 181-183, 190-192`, and multi-line sentence continuation is LOCK/FC05/CU-017 practice (LOCK:20-22, 48-51; FC05:72-74 `REJECT BECAUSE` continuation; CU-017:157 bind-list continuation). Sanctioned in combination; see O-6.
- **WS fence as `VALIDATE TIME-RANGE` target** (artifact 150-151): grammar `<validate-statement> ::= VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>` (unrestricted identifier); WS-target attested pre-lock at `token_faucet.cabol:55` (`VALIDATE TIME-RANGE IS AFTER WS-NEXT-CLAIM-TIME.`) and `defi-staking-example.cabol:72` — both verified this session; the qualified locked frame is LOCK:50-51's. The combination (qualified frame + WS target) is new but every component is sanctioned, and it is the only way to fence a computed `waitTime + lock_time` sum; the lane disclosed it (LIMITATIONS uncertainty 3).
- **WORKING-STORAGE**: `01 WS-VAULT-CLOCK.` / `05 WS-READY-AT PIC S9(18) USAGE COMP-5 VALUE 0.` — CBL-21 (`WS-` prefix, FC03:25-27 pattern verified) and CBL-22 (times/amounts `PIC S9(18) USAGE COMP-5`, FC03:45 spelling verified `15 THRESHOLD        PIC S9(18) USAGE COMP-5.`). Signed, not unsigned (CBL-18 DON'T satisfied).
- **No invented syntax / no leakage** (A7): grep for `SCRIPT-PURPOSE`, `COPY `, `PROGRAM-ID`, `REMARKS.`, `FILE SECTION`, `TRANSACTION SECTION`, `GO TO`, `GOBACK`, `STOP RUN`, `NEXT SENTENCE` → no hits; grep for foreign tokens (`fn(`, `expect `, `let `, `when … is {`, `||`, `&&`, `==`, `!=`, `txInfo.`, `ctx.`, `datum.`, `import `, `use `, `#…`) → no hits; no embedded UPLC (`Constr` appears only in col-7 comments documenting the encoding, exactly as LOCK:9/33/39 do). Single self-contained file (CBL-24).
- **Columns** (CBL-02/LD-C1, script-audited): all comment lines have `*` in col 7; division names / `CONTRACT-ID.` / `AUTHOR.` / `DATE-WRITTEN.` / section headers / paragraph name in Area A col 8 (matching FC01:1-12 `cat -A` layout); PROCEDURE sentences at col 12+ (LOCK:47-55 layout); DATA record entries at LOCK/FC03 columns (`01` col 8, `02`-`05` col 11); no tabs; no CR; file ends with a newline.

## 3. Idiomaticity (quality) — PASS (no rewrite suggestions required)

Reads as LOCK composed with FC05: paragraph `VALIDATE-VAULT.` is literally FC05's paragraph name (FC05:67) and is verb-noun (CBL-20); `CONTRACT-ID. CU-039-VAULT.` derives from the unit id (CBL-20 example pattern); `AUTHOR. "W1-CC-0039-CABOL".` / `DATE-WRITTEN. "2026-09-22".` match the W1 sibling convention (CU-021:15-16); the datum-guard-wrapping-EVALUATE single sentence (`IF … IS NOT OMITTED … ACCEPT / ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.`) is the CU-005/CU-021 pilot-accepted shape with LOCK's exact reason literal; per-arm col-7 comments cite the source lines they render and the recorded gaps they drop (FC04's numbered-policy-step idiom, CBL-23); each rejection carries a distinct reason literal (CBL-07); the banner documents the datum shape and redeemer tags (CBL-03 long-form FC05:6-32 practice, CBL-15 banner requirement). No CBL rule violations found to cite.

## 4. Honesty (blocking) — PASS

Every testable claim in the cabol sections of SOURCE.md / LIMITATIONS.md was audited; none is overstated, none is missing, no verification data is fake:

- LIMITATIONS §1-§8: each checked against artifact and source line-by-line (see §1 table above) — all accurate, including the self-critical "fail-open under owner signature" (§4) and the S9(18) range-restriction disclosure (§8, artifact line 87).
- LIMITATIONS uncertainty 1 (no parse run by the lane; locked forms expected to be rejected; accepted-pending-route): consistent with VERIFICATION.md, which records the controller-run gate — and my own reproduction matches it byte-for-byte (class 6 below).
- Uncertainty 2 (COMPUTE continuation attestation): verified accurate — `token_faucet.cabol:53-54` does attest the `=` break; grammar line 143 is exactly the cited production; a trailing-`+` break is indeed unattested (corpus-wide grep found artifact line 148 as the only code line ending `+`).
- Uncertainty 3 (WS fence attested only pre-lock): verified accurate — `defi-staking-example.cabol:72`, `token_faucet.cabol:55`; no locked fixture uses a WS target.
- Uncertainty 4 (Aiken Int → `USAGE POSIX-TIME` per CU-041 `lock_until` precedent): CU-041 verified to use the POSIX-TIME datum-field + `IS AFTER LOCK-UNTIL` pattern; LOCK:43 uses `USAGE POSIX-TIME` for its deadline.
- Uncertainty 5 (lane token dictated by the ask, matches CU-021): CU-021 header line 11 verified `w1-cc-0021-cabol`.
- The vodka 0.1.23 pin claim (banner 51): verified in the corpus at `vault/onchain/aiken/aiken.lock:10-11` (`name = "sidan-lab/vodka"`, `version = "0.1.23"`).
- SOURCE.md provenance fields all match reality (my own hashes, catalogue row, LICENSE file). "Provenance verified by lane: yes" is a process claim I cannot audit directly; its result (correct pin/hash in the header) is confirmed.

No class-4 finding. REJECT not implicated.

## 5. License / provenance (blocking) — PASS

Artifact header (lines 1-12) carries every A1 field: unit-id (1), corpus-row CC-0039 (2), source-repo (3), source-commit pin (4), source-path (5), source-sha256 (6, matches my own hash of the corpus file), license MIT (7, matches the corpus LICENSE file; MIT is not GPL/AGPL — A8 clean), purpose spending (8, banner-stated per CBL-04 on the locked tagged linkage), base-commit (9, matches the campaign pin), date 2026-09-22 (10), lane `w1-cc-0039-cabol` (11), reviewer `queued (a senior review is pending)` (12). This is review round 1, so bare `queued` (+ non-identity gloss) is the correct token — the reviewer-id-bearing form appears only on artifacts already through an earlier round (CBL-30(1): lanes write `queued`, controller fills after ACCEPT; never self-fill). SOURCE.md carries the same provenance set (row id, repo, pin, path, sha256, license, base commit, date, wave). See O-2/O-3 for two non-blocking companion/header observations.

## 6. Parse evidence (blocking) — PASS, reproduced

VERIFICATION.md cabol row: command `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic at `…cabol:91:36`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-039-cardano-foundation-template-vault-aiken/CU-039-cardano-foundation-template-vault-aiken.cabol
examples/…/CU-039-cardano-foundation-template-vault-aiken.cabol:91:36: examples/…/CU-039-cardano-foundation-template-vault-aiken.cabol:91:36: Syntax error

  91 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'
EXIT=1
```

Matches VERIFICATION.md's recorded diagnostic (including the doubled location prefix) and the ask's quoted first diagnostic line. Line 91 is the artifact's **first locked-surface form**; the rejection is identical in shape, message, and relative column (36) to the locked fixture's own rejection — reproduced: `cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `10:36`, `Unknown keyword '0'` — and to the style guide's 2026-09-22 baseline record (cabol.md "Surface-baseline caveat"). Route sanity in the same session: all eight `examples/family/contracts/FC0*/cabol/ref.cabol` → exit 0. The failure is therefore route-register evidence (A5/A6), not an artifact defect.

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the artifact uses is authority-sanctioned (class 2, with LOCK/Phase 8/CBL citations per form), and (b) the parse failure is reproduced by me and logged in VERIFICATION.md. Recommended row state: `accepted-pending-route`.

Executable-provenance note (O-5): `_build/default/src/cabol.exe` has mtime Sep 14 08:54 (KST), ~1h before the day's last `src/` commits (M8-M10, 09:59-10:01 +0900, `b8b2ee569`). `src/` is identical between baseline pin `2c2700dcc` and HEAD, and the exe's observable behavior matches both the style guide's 2026-09-22 baseline record and VERIFICATION.md's 2026-09-23 gate exactly (LOCK diagnostic identical; FC 8×exit 0), so the reproduction stands; the commit-time-vs-build-time skew cannot be resolved without a rebuild, which this review's law forbids.

## Non-blocking observations (no artifact change required)

- **O-1** Reviewer token reads `queued (a senior review is pending)` (header 12). The token leads with `queued`, asserts no reviewer identity, and the gloss is wave-wide (CU-021's accepted artifact shares it; that review's O-1 treats it as compliant in substance). Controller may normalize the gloss at integration.
- **O-2** SOURCE.md says "Translation date: 2026-09-23" (controller assembly date; file mtime Sep 23 13:02) while the artifact header/`DATE-WRITTEN.` say 2026-09-22 (lane date). Cosmetic; the artifact header is self-consistent.
- **O-3** Lane id `w1-cc-0039-cabol` is CC-row-based while CBL-30(2) prescribes unit-based `wave-<unit-slug>-cabol`. The lane disclosed the conflict (LIMITATIONS uncertainty 5: dictated by the work order, matches W1 sibling CU-021); CU-021's ACCEPT review (O-3) leaves coverage.jsonl reconciliation to the controller. Same treatment here.
- **O-4** Banner 62 / LIMITATIONS §5 cite the continuing-output block as "vault.ak 53-64"; the `outputs` pipe begins at line 52 (the cardalog sibling cites 52-64). Immaterial boundary nit — the whole block is recorded as a gap either way.
- **O-5** Parse-exe build-vs-commit skew (see class 6); behavior matches all recorded baselines, so evidence stands.
- **O-6** The trailing-`+` continuation break (artifact 148) is the corpus's only `+` instance, but CU-211:167-172 attests the identical shape after trailing `-` on the locked surface, and LOCK/FC05/CU-017 attest multi-line sentence continuation generally; sanctioned in combination, disclosed by the lane.

## Checks run (this session, all commands from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256` on the artifact → `aefef6aa…` (matches ask pin); on the corpus `vault.ak` → `7b3968ac…` (matches ask/expected).
2. Read artifact in full (168 lines); read `vault.ak` in full (104 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
3. Read REVIEW-RUBRIC.md and `sections/cabol.md` in full; read LOCK in full; `shasum -a 256` on LOCK (`e04afa5e…`) and PHASE8-DESIGN-ACTIONS.html (`454ed2ab…f9bf4`) — both match the style-guide pins.
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic at 91:36 (`Unknown keyword '0'`) — reproduced VERIFICATION.md and the ask's quoted first line.
5. `cabol parse test/family/locked_fc01/family_vesting_claim.cabol` → exit 1 at 10:36, same message (route-baseline parity).
6. `cabol parse examples/family/contracts/FC0*/cabol/ref.cabol` → exit 0 ×8 (exe sanity vs the recorded baseline).
7. Python byte-diff of artifact 91-116 against LOCK 10-37 (LINKAGE positional fidelity); python column/tab/CRLF audit of the whole artifact.
8. Greps: `WHEN CONSTR` across canonical+locked+corpus; `EVALUATE MATCHING` in CU-005/017/021/041+LOCK; `IS AFTER` lines in CU-005/021/041; banned constructs and foreign tokens in the artifact; `COMPUTE ` across corpus artifacts; code lines ending `+` corpus-wide.
9. Read FC01 head (`cat -A`), FC03:20-50, FC05:60-90, FC06:50-60; `token_faucet.cabol:45-60`; `defi-staking-example.cabol:60-80`; grammar spec 130-160 (COMPUTE at :143, VALIDATE TIME-RANGE production).
10. Corpus (read-only): `vault/onchain/aiken/aiken.lock` vodka 0.1.23 pin (lines 10-11, 21-22); `catalogue/tables/contract_catalogue.jsonl` row CC-0039; `licenses/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE:1` MIT; `vault/offchain/pycardano/vault.py` strictness lines (~385-400, ~425-432, ~460-470).
11. Git (read-only): `git log -1 2c2700dcc…`; `git merge-base --is-ancestor` → true; `git diff --stat 2c2700dcc..HEAD -- src/` → empty; `git status --porcelain src/` → clean; `src/` commit timeline around the exe mtime.
12. Phase 8 AUTH HTML text-extracted grep for LD-C3, FAM-2, TAG 1, SCRIPT-PURPOSE, OPTIONAL, OCCURS DYNAMIC, POSIX-TIME-RANGE rulings (all consistent with the forms used).
13. Sibling precedent: CU-021 cabol REVIEW.md verdict line + O-1/O-3 (lane-id and reviewer-token treatment); CU-021 header/relocation greps.

## What I did NOT check

- No `dune build` / `make` (forbidden by the ask); the exe staleness question (O-5) is resolved only by behavioral parity with the recorded baselines, not by a rebuild.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) — not read or written, per lane law; row data taken from the ask and the corpus-side catalogue. Lane-id ↔ coverage.jsonl reconciliation (O-3) left to the controller.
- The vodka 0.1.23 `valid_after` helper source (not vendored in the corpus snapshot): the STRICT reading rests on CBL-27's pinned per-helper ruling plus the vault's own pycardano driver lines read this session — not on the helper source itself.
- No compiled Aiken blueprint (plutus.json) for the vault template exists in the corpus snapshot, so Constr tags 0/1/2 rest on standard Aiken enum declaration-order semantics and cross-language unit consistency, not on an inspected blueprint.
- Corpus code was never executed; the corpus tree was never written to.
- Sibling-language artifacts (.abas/.clog/.karda/.pascard) — out of scope for this cabol review; their LIMITATIONS sections were read only where they corroborate unit-level facts (tag order, driver citations).
- The filled W1 work order for this lane is not in the repo (only WORK-ORDER-TEMPLATE.md); "lane id dictated by the work order" rests on the lane's controller-assembled note and the CU-021 precedent.
- The translator's self-report: not requested, not reconstructed (bias control).
