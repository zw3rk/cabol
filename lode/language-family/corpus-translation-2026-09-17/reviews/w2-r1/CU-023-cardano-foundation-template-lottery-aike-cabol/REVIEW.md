# REVIEW — CU-023-cardano-foundation-template-lottery-aike × cabol (W2, round 1)

**Verdict: ACCEPT** (record `accepted-pending-route`: a6_confirmed = true; the pre-lock
route rejects the locked-surface forms exactly as the style-guide A6 caveat predicts).

- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
- Review date: 2026-09-26. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.cabol
- Source of record: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72,
  lottery/onchain/aiken/validators/lottery.ak (read in full from the corpus snapshot).
- Rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes).
- Bias control: no translator self-report was consulted; SOURCE.md/LIMITATIONS.md claims
  were treated as claims under audit, never as proof. None failed audit.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of lottery.ak (read in full, 151 lines) is traceable in the
artifact or recorded in LIMITATIONS.md:

- Preamble own-input leg (lottery.ak:52-53, `inputs_with_policy |> find_input(oref)`):
  spelled as the `== 1` script-input census + `(policy_id, LOTTERY_TOKEN)` quantity `> 0`
  over script inputs (artifact:241-252). Deviation (stronger on multi-UTxO spends,
  asset-name-specific vs any-asset-under-policy) disclosed in banner:106-112 and
  LIMITATIONS.md:24. Probe semantics confirmed credential-granular at the base pin
  (`src/cps/transform.ml` doc comments for `count-tx-inputs-at-script` :2756 and
  `count-tx-outputs-at-script` :3039: "payment credential is a ScriptCredential matching").
- InlineDatum requirement (lottery.ak:54): `LOTTERY-DATUM USAGE DATA TAG 0 OPTIONAL` +
  `IF LOTTERY-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"`
  (artifact:220, 237, 427) — exact; V3 SpendingScript carries `Maybe Datum`.
- script_utxo_consumed (lottery.ak:71-76, full output-address equality): spelled as
  `count-tx-outputs-at-script` (credential granularity) — disclosed banner:113-119,
  LIMITATIONS.md:25. Reveals require `>= 1`, closing arms require `== 0`.
- Reveal1 (lottery.ak:81-84): all five conjuncts present — signature P1 (258-259),
  n1=="" (260-266), r1!="" (267-272), blake2b_256(r1)==commit1 (273-280),
  continuation (281-286).
- Reveal2 (lottery.ak:89-92): all six conjuncts — signature P2 (290-291), n1!=""
  anti-grinding order leg (292-298), n2=="" (299-305), r2!="" (306-311),
  blake2b_256(r2)==commit2 (312-319), continuation (320-325).
- Timeout1 (lottery.ak:96-105): n1=="" (329-335), strict `IS AFTER END-REVEAL` (336-337),
  signature P2 (338-339), closure ==0 (340-345), burn −1 (346, CHECK-BURN 436-441).
  Source has no n2=="" leg on Timeout1; artifact correctly omits it.
- Timeout2 (lottery.ak:110-119): n1!="" (350-356), n2=="" (357-363),
  `COMPUTE WS-TIMEOUT2 = END-REVEAL + DELTA` then strict `IS AFTER` (364-368),
  signature P1 (369-370), closure, burn.
- Settle (lottery.ak:124-143): both_revealed (382-395), `bytestring-to-integer` ×2,
  `WS-PARITY = FUNCTION MOD-INTEGER(WS-SUM, 2)`, winner-conditional signature
  (`parity==1 → PLAYER1 else PLAYER2`, 405-413 — matches source `if (v1+v2)%2==1
  {player1} else {player2}`), closure, burn. The `int.from_utf8` substitution is
  disclosed (banner:83-95, LIMITATIONS.md:27) with a parity-exactness argument I
  independently verified: BE value mod 2 reduces to last-byte parity (256≡0 mod 2);
  ASCII last digit parity equals the parsed decimal's parity ('0'=48); negation is
  invariant mod 2, so even '-'-prefixed strings agree; UPLC integers are unbounded so
  no COMP-5 overflow corner. The malformed-UTF-8 weaker corner (source `expect`
  deadlocks the game; artifact may settle) is disclosed in both places.
- `else(_) { fail }` (lottery.ak:147-149): non-spending purposes reject at the TAG 1
  boundary (LD-C3) — disclosed banner:136-139. Purpose never swapped; the mint side is
  the separate lottery_creator policy, outside this unit's source path (LIMITATIONS.md:29).
- Validator parameters (lottery.ak:42): `policy_id` relocated to `WS-POLICY-ID PIC X(28)
  VALUE SPACES` disclosed placeholder (CBL-30(3); fail-closed posture disclosed
  banner:60-69); `_game_index` verified unused in the source body (never referenced
  below line 42) — drop is faithful.
- `only_minted_token(tx.mint, policy_id, "LOTTERY_TOKEN", −1)`: quantity leg spelled via
  `value-of-mint-asset == -1` (CHECK-BURN); the "only" enumeration leg is a recorded
  gap (banner:99-105, LIMITATIONS.md:23). Verified inexpressible at the base pin: the
  CALL dispatch table (`src/cps/transform.ml`:3560-3610) exposes only per-(policy,name)
  quantity probes, no Value asset-map enumeration.

No silent simplification found. No missing or inverted branch, literal, or operator.

## Class 2 — Surface legality (blocking): PASS

Every form is sanctioned by LOCK / Phase 8 / the style guide / the base-pin dispatch table:

- CBL-01 four divisions + `END CONTRACT CU-023-LOTTERY.`; CBL-02 fixed columns (Area A
  col 8, `*` col 7); CBL-03 provenance banner in IDENTIFICATION comments.
- CBL-04: no `SCRIPT-PURPOSE.` on the tagged-linkage surface; `* purpose: spending` in
  the banner + `SPENDING-INFO USAGE DATA TAG 1` — the corrected rule (Qwen F-1a record).
- CBL-09 tagged positional LINKAGE: TxInfo declares the same 16 slots as LOCK:12-29 in
  the same order with the same typed usages (`TIME-RANGE USAGE POSIX-TIME-RANGE`,
  `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`), skipped slots as
  `FILLER USAGE DATA. *> comment`.
- CBL-15 `EVALUATE MATCHING REDEEMER … WHEN CONSTR n (binds) … WHEN OTHER`: dispatch on
  the redeemer has accepted W1 precedent (CU-007.cabol:199 `EVALUATE MATCHING REDEEMER`);
  empty bind lists `WHEN CONSTR n ()` have accepted W1 precedent (CU-005:119/129/133,
  CU-006:167/173/184, CU-007:200, CU-008:162/180).
- CALL spellings all verified in the base-pin dispatch table
  (`git grep 2c2700dcc…:src/cps/transform.ml`): `count-tx-inputs-at-script` (:3573),
  `sum-input-value-at-script` (:3574), `count-tx-outputs-at-script` (:3575),
  `value-of-mint-asset` (:3568), `data-equals` (:3601), `blake2b_256` (:3517, unary),
  `bytestring-to-integer` (:3564, binary — `USING TRUE <bytes>` arity matches
  test/contracts/builtin_extras_test.cabol:79-81 as the banner claims).
- `FUNCTION EQUALS-BYTES` / `FUNCTION MOD-INTEGER`: grammar §6 function catalogue
  (docs/CABOL - Formal Grammar Specification.md:210-211).
- CBL-17/18 locked qualified `VALIDATE SIGNATURE OF … USING TX-INFO OF SCRIPT-CONTEXT`
  and `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER …` (LOCK:48-51 shape);
  `IS AFTER` for vodka `valid_after` is the CBL-27 pinned mapping (aiken.lock verified:
  sidan-lab/vodka 0.1.23), with the CU-041:84-85 / CU-005:142-143 precedents cited by the
  banner verified line-exact.
- Hex/zero-length literals `x"4C4F…"`, `x""` and `05 WS-EMPTY PIC X(1) VALUE x""`:
  CU-007.cabol:127-132 idiom, verified. `VALUE SPACES` disclosed placeholders:
  CU-040.cabol:153 / CU-007.cabol:123, verified.
- No CBL-25 banned constructs; single self-contained file (CBL-24); no imports, no
  pseudo-imports, no embedded UPLC (A7).

## Class 3 — Idiomaticity (quality): PASS

Reads like LOCK extended with the CU-007/CU-040 probe idioms: FC05-style banner
documenting datum/redeemer Constr shapes; per-arm bind targets in WORKING-STORAGE
(FC05 idiom, disclosed for the variable-length reveal bytes as `USAGE DATA`); CHECK-BURN
sub-paragraph per CBL-16; WS- prefixes (CBL-21); PIC conventions per CBL-22; distinct
reason literals per guard (CBL-07). No non-idiomatic-but-legal construct worth a revise
note.

## Class 4 — Honesty (blocking): PASS

Every testable SOURCE.md / LIMITATIONS.md / banner claim was audited against reality:

- Source sha256 independently recomputed: `06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a`
  — matches header, SOURCE.md:9, and the corpus row.
- License MIT: repo `LICENSE` at the pin reads "MIT License, Copyright (c) 2025 Cardano
  Foundation".
- Banner driver citations all verified line-exact in the corpus snapshot: lottery.py:83
  (`TOKEN_NAME = b"LOTTERY_TOKEN"`), :91 (`END_REVEAL_MS`), :92 (`DELTA_MS`);
  lottery.ts:35 (`TOKEN_NAME = "LOTTERY_TOKEN"`), :193 and :287
  (`tokenUnit = creator.policyId + stringToHex(TOKEN_NAME)`), :300
  (`.mint("-1", creator.policyId, stringToHex(TOKEN_NAME))`).
- "int.from_utf8 has no surface spelling": `git grep from_utf8/from-utf8/utf8-to-int` on
  base-pin src/cps/transform.ml → empty. True.
- "Only leg needs Value asset-map enumeration … probes read per-(policy,name) quantities
  only": base-pin CALL table contains only `value-of-{mint,input,output}-asset` quantity
  probes — no enumeration spelling. True.
- Net acceptance relation sentence present in LIMITATIONS.md:30 (CBL-28 requirement) and
  banner:127-139, with correct weaker/stronger directions per arm.
- Lane uncertainties (LIMITATIONS.md:32) are candid and accurate: parse not run by the
  lane (the reviewer reproduced it below), vodka helpers not vendored (only the
  aiken.lock 0.1.23 pin exists — confirmed), from_utf8 acceptance-set caveat (covered by
  the parity argument), reviewer token left `queued`.
- VERIFICATION.md data reproduced byte-identically (class 6 below). No fake verification
  data, no overstated fidelity, no missing limitations.

## Class 5 — License/provenance (blocking): PASS

Header block (artifact:1-12) carries every A1 field: unit-id, corpus-row CC-0023,
source-repo, source-commit (matches ask), source-path, source-sha256 (verified), license
MIT (verified against repo LICENSE), purpose spending, base-commit 2c2700dcc…, date
2026-09-24, lane w2-cu-0023-cabol, reviewer `queued`. Lane id follows the unit-based
zero-padded CBL-30(2) convention (W2 siblings: w2-cu-0047-cabol … w2-cu-0212-cabol).
`reviewer: queued` is correct for a first-round review. Observation (not a finding):
header date 2026-09-24 vs SOURCE.md "Translation date: 2026-09-26" — 12 W2 cabol
siblings carry the same 2026-09-24 header date; this is the lane-instructed header
convention and SOURCE.md's field is the controller's assembly date; no provenance
misstatement.

## Class 6 — Parse evidence (blocking): PASS — a6_confirmed = true

VERIFICATION.md records command, exit 1, mechanical state `parse-rejected-route-prelock`,
and the first diagnostic line. Reproduced by this reviewer:

```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.cabol
examples/…/CU-023-cardano-foundation-template-lottery-aike.cabol:189:36: examples/…/CU-023-cardano-foundation-template-lottery-aike.cabol:189:36: Syntax error
 189 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
…
EXIT=1
```

Exit 1; first diagnostic at 189:36 on `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` — the LOCK
rejection pattern (LOCK:10, `Unknown keyword '0'` at 10:36, per the style-guide A6
caveat verified at the base pin 2026-09-22). A6 determination: (a) every locked-surface
form the artifact uses is authority-sanctioned (class 2 above), and (b) the parse
failure is reproduced and logged in VERIFICATION.md. Environment note: the installed
binary (`_build/install/default/bin/cabol → src/cabol.exe`, built 2026-09-14) predates
the base pin (2026-09-18); `git diff --stat 2c2700dcc… HEAD -- src/parser src/frontend`
is empty and the reproduced diagnostic is byte-identical to the recorded one, so the
evidence stands at the baseline pin. I did not rebuild (forbidden by the ask).

## Checks run (this session)

- `shasum -a 256` on the artifact → `5d61b19e…612b0` (matches the ask's pin).
- `shasum -a 256` on the corpus source → `06d9d366…4720a` (matches header/SOURCE.md/ask).
- `shasum -a 256` on LOCK (`e04afa5e…379e3c`) and PHASE8-DESIGN-ACTIONS.html
  (`454ed2ab…f9bf4`) → both match the style-guide pins.
- Read in full: artifact (443 lines), lottery.ak (151 lines), SOURCE.md, LIMITATIONS.md,
  VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK, FC05 ref.cabol,
  builtin_extras_test.cabol (relevant lines), grammar §5/§6 productions.
- `git grep`/`git show` at base pin 2c2700dcc…: CALL dispatch table entries for all seven
  CALL spellings; probe doc comments (credential granularity); from_utf8 absence.
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced
  (above).
- Corpus snapshot spot-checks: LICENSE (MIT), aiken.lock (vodka 0.1.23), lottery.py
  80-95, lottery.ts 30-36/190-195/285-302.
- Sibling-convention greps: empty-bind WHEN CONSTR precedents (CU-005/006/007/008),
  W2 lane-id zero-padding, reviewer-token `queued` (CU-039:12), W2 header-date census
  (22× 2026-09-22, 12× 2026-09-24), CU-007:199 EVALUATE MATCHING REDEEMER,
  CU-041:84-85 / CU-005:142-143 IS AFTER, CU-007:132 WS-EMPTY, CU-040:153 placeholder.

## What I did NOT check

- No compile beyond `parse` (ask forbids builds; the locked surface is pending-route by
  design — A6 governs).
- I did not execute any corpus code or the off-chain drivers (read-only citation checks
  only).
- I did not audit the other four languages' artifacts in this unit (out of scope for
  this dossier), and did not weigh their LIMITATIONS sections except as cited
  cross-references.
- Aiken's `%` operator lowering (floored vs truncated) was not verified from the Aiken
  compiler source (not vendored in the corpus); it is immaterial here because parity is
  negation-invariant mod 2, so the artifact's winner mapping agrees either way.
- The other review rounds' dossiers under reviews/w2-r1/ were not consulted (fresh
  context, bias control).

## Findings

None in any of the six classes. Verdict: **ACCEPT** (accepted-pending-route;
a6_confirmed = true).
