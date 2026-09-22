# REVIEW — CU-084-transaction-level-minting × cabol

**VERDICT: REVISE** (a6_confirmed = false — NOT recordable as `accepted-pending-route` this round: the artifact carries one fabricated spelling and one compiler-rejected construct beyond the sanctioned locked-surface forms)

- unit_id: CU-084-transaction-level-minting
- language: cabol
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol`
- artifact sha256 (verified this review): `caf47276e864e1c0d918329ab77f3bd8ef2adcfca0f1b6b5936ed6511b6d490e` — matches the ask's expected value
- corpus row: CC-0084 (Transaction-level minting), category Transaction-level validation, license MIT
- corpus source (read in full, 47 lines; sha256 verified this review): `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2` — matches the pin
- review round: pilot review round 1 (campaign plan T-14); no earlier round for this artifact
- revise budget: round 1 of max 2 (rubric §4)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author (authoring lane `pilot-cc-0084-cabol`, artifact line 11 / line 15 `AUTHOR. "PILOT-CC-0084-CABOL"`). The translator's self-report is not in the repo and was not requested or reconstructed; SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims — every testable claim was audited against the tree and none was credited as proof (bias control, plan §9).

## Findings (exact corrections for the revise lane)

### F1 — class 2 (surface legality), BLOCKING: fabricated `MAP` keyword in the iteration statement

Artifact line 92:

```
           PERFORM VARYING MINT-POLICY, POLICY-TOKENS IN MAP MINT-VALUE
```

There is no `MAP` keyword in this language. The sanctioned spelling is `PERFORM VARYING <key>, <val> IN <map-name>`:

- Grammar: `src/parser/parser.mly:1694-1695` — `PERFORM VARYING key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER IN map_name = IDENTIFIER`; the `FOR EACH` alias at `parser.mly:1712-1720` is identical in shape. No `%token MAP` exists (checked all `%token` declarations, `parser.mly:77-101`; only `MAP_OF` at line 90).
- Lexer: `src/parser/lexer.mll:329` maps only `"MAP-OF"` to a keyword; bare `MAP` lexes as IDENTIFIER, so `IN MAP MINT-VALUE` binds `map_name = "MAP"` and then chokes on `MINT-VALUE` as a statement head — no statement production starts with a bare identifier (`parser.mly:1565-1588`).
- Feature commit `3d1fa94db` ("feat(map): PERFORM VARYING K, V IN MAP iteration") shows the literal surface in its own message: `PERFORM VARYING WS-KEY, WS-VALUE IN PAYMENTS-MAP`; its test generator uses `"PERFORM VARYING %s, %s IN %s"`; the transform's own error string is `"PERFORM VARYING %s, %s IN %s — %s must be declared MAP-OF KEY TO VALUE"` (`src/cps/transform_perform.ml:562-564`).
- Shipped Cardano example: `examples/complex/conway_treasury_propose.cabol:117` — `PERFORM VARYING WS-RECIPIENT, WS-AMOUNT IN WS-WITHDRAWALS` (parses clean; I ran it, exit 0).
- Empirical isolation (this review, /tmp scratch, see "Checks run" T-A/T-B): `IN MAP WS-M` → exit 1, `Syntax error … 13:49 … Unexpected token or missing punctuation` (caret on the token after `MAP`); identical file with `IN WS-M` → exit 0, `Successfully parsed`.

This is not a locked-surface form awaiting route support — it fails on its own account in a fully pre-lock-clean file, so A6 protection does not reach it (rubric §5: "Never credit an artifact whose rejection stems from an unsanctioned construct").

**Correction:** artifact line 92 → `           PERFORM VARYING MINT-POLICY, POLICY-TOKENS IN MINT-VALUE` (drop the word `MAP`; if F3 is applied, use the renamed binders there too). Likely root cause for the controller's awareness (no reviewer action; docs are outside my write scope): AGENTS.md and `lode/STATE.md:22` describe the feature in prose as "PERFORM VARYING K,V IN MAP iteration" — that phrase names the concept, not the literal syntax, which is `IN <map-name>`.

### F2 — class 2 (surface legality), BLOCKING: `PIC X(28) VALUE "TO_BE_FILLED_BY_COMPILER"` is rejected by the shipped compiler (width mismatch, baseline-pinned check)

Artifact lines 45-46:

```
          05 WS-COUPLED-POLICY-ID PIC X(28) VALUE
              "TO_BE_FILLED_BY_COMPILER".
```

The literal is 24 bytes against `PIC X(28)`. The CPS transform rejects this (empirical, this review, scratch T-C — the artifact's exact WS shape):

```
CPS transformation error: Unsupported pattern: …:9:13: WS-COUPLED-POLICY-ID declared as
PIC X(28) (28 bytes) but VALUE literal is 24 bytes — UPLC will store 24 bytes regardless of
the PIC width. Either match the PIC to the literal (PIC X(24)) or use VALUE SPACES / VALUE ""
to defer initialization.   [exit 1]
```

The check is `d51586f8a` ("feat(transform): #151 — warn when VALUE literal width ≠ PIC X(N)", 2026-05-25) and is an **ancestor of the campaign base pin** `2c2700dcc` (`git merge-base --is-ancestor` → yes). So this defect exists at the baseline pin, independent of the pre-lock route: it fires at CPS stage even on a route that accepts the file's parse. The FC04 convention does not help here: FC04's placeholder lives in the `MINTING-POLICY-OF` identification clause (`examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol:5`), stored as `minting_policy : literal option` (`src/common/ast.mli:456`) and usable only where the Minting machinery binds `CURRENT-POLICY-ID` (`src/cps/transform.ml:4830` — sole binding site, Minting branch only); the compiler contains zero recognition of the string `TO_BE_FILLED` anywhere (`grep -rn "TO_BE_FILLED" src/ | wc -l` → 0), exactly as LIMITATIONS.md:32 uncertainty (3) honestly states — but the consequence (hard rejection, not merely "deployment must substitute") was not recorded, because the lane ran no tools (forbidden to it).

**Correction (compile-verified this review, scratch T-D exit 0):** artifact lines 45-46 →

```
          05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES.
```

Keep/extend the adjacent comment (artifact lines 40-44) to state that the deployer substitutes the coupled policy's 28-byte hash for the FC04-style `TO_BE_FILLED_BY_COMPILER` placeholder at deployment (do NOT "fix" by shrinking to `PIC X(24)` — the policy id is 28 bytes, CBL-22, and the source's `mint_script_hash: PolicyId` is 28 bytes). The revise lane should also update LIMITATIONS.md uncertainty (3) to record the #151 width rule and the `VALUE SPACES` resolution.

### F3 — class 3 (idiomaticity), quality: loop binders undeclared and not `WS-`-prefixed

Artifact lines 92-93 bind `MINT-POLICY, POLICY-TOKENS` with no declarations anywhere and no `WS-` prefix. CBL-21: "`WS-` prefix for WORKING-STORAGE scratch … DON'T: undeclared temporaries". The only shipped precedent declares its binders as typed WS items: `examples/complex/conway_treasury_propose.cabol:63-64` (`05 WS-RECIPIENT PIC X(28).` / `05 WS-AMOUNT PIC S9(18) USAGE COMP-5 VALUE 0.`) used at :117. Mechanically both styles lower (empirical: scratch T-D undeclared binders → compile exit 0; scratch T-E declared `WS-`-prefixed binders → compile exit 0), so this is quality, not legality.

**Concrete rewrite suggestion:** add under `01 WS-MINT-COUNTERS.` (or a new `01 WS-MINT-SCAN.` group):

```
          05 WS-MINT-POLICY    PIC X(28).
          05 WS-POLICY-TOKENS  USAGE DATA.
```

and rename in the loop/guard: `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE` / `IF WS-MINT-POLICY IS EQUAL TO WS-COUPLED-POLICY-ID`. (Note the value binder is syntactically mandatory — the grammar requires `key, val` — and stays unused, which mirrors the source ignoring the tokens dict beyond emptiness.)

### F4 — ruling requested by LIMITATIONS.md:27: MAP-OF and PERFORM-VARYING-IN-<map> ARE sanctioned (with F1's spelling corrected)

LIMITATIONS.md:27 flags "MAP-OF data clause and PERFORM VARYING K,V IN MAP are implemented compiler surface but unexercised by LOCK/FC00-FC07 — flagged for the queued senior review". My determination: **sanctioned**, on all of:

- implemented grammar (`parser.mly:421,463-470` — `MAP_OF k TO v`, key/value types BYTESTRING|INTEGER|DATA; `parser.mly:1694-1700` iteration),
- golden-tested (`test/golden/midnight/map_insert_abi/map_insert_abi.cabol:10` — `MAP-OF BYTESTRING TO INTEGER`),
- shipped, parse-clean Cardano-target example (`examples/complex/conway_treasury_propose.cabol:62,117`; I parsed it: exit 0),
- compiles clean for this artifact's exact body shape (scratch T-D/T-E, exit 0 both),
- campaign intent: W0 pilot selection designates CU-084 "an early test of Map/list support" (`lode/language-family/corpus-translation-2026-09-17/waves/W0-pilot-selection.md:31`),
- not listed among the never-write forms of CBL-25, and the workspace authority (AGENTS.md) describes Map support as shipped surface.

The `USAGE DATA MAP-OF BYTESTRING TO DATA` combination on a LINKAGE child is clause-order-legal (`parser.mly:415-423`: usage precedes map_of) and parse-verified (scratch T-B/T-D); transform collects map fields from linkage records too (`src/cps/transform.ml:4212-4218`). The lane's residual decode uncertainty for a MAP-OF child of a *tagged* LINKAGE record (LIMITATIONS.md:32 uncertainty (1)) remains genuinely open — untestable until the route speaks the locked surface — and stays honestly recorded; it does not block A3 sanction.

### F5 — LIMITATIONS citation accuracy accompanying the F1 fix

LIMITATIONS.md:32 cites "parser.mly:1712-1721 (PERFORM VARYING K,V IN MAP)" — those lines are the `FOR EACH` alias block; the PERFORM VARYING production is `parser.mly:1694-1700`, and **neither** contains a `MAP` keyword. The parenthetical repeats the loose doc prose rather than the grammar. The revise lane should correct this citation when recording the F1 fix (citation imprecision only — the cited lines do implement map iteration; no dishonesty, see class 4).

## Per-class scores

### 1. Fidelity (blocking) — PASS, no findings

Source read in full (`tx-level-minter.ak`, 47 lines, sha256 verified). Trace of every policy-bearing element:

| Source element | Source line | Artifact trace | LIMITATIONS trace |
|---|---|---|---|
| Coupling rationale (minimal spend cost, single mint execution) | ak:1-11 | cabol:18-28 (header narrative) | :29 (spend-side rendering recorded) |
| `validate_mint_minimal`: `!(mint |> assets.tokens(hash) |> dict.is_empty)` | ak:45-47 | cabol:92-103 (key-presence scan + `IS LESS THAN 1` REJECT) | :25 (outer-key-presence equivalence under "serializers emit no empty token maps"; inner-map iteration inexpressible) and :28 (prose "non-zero amount" vs code emptiness — artifact follows the code; correct choice) |
| `mint_script_hash: PolicyId` parameter | ak:25,45 | cabol:39-46 (WS placeholder, deployer-filled) | :26 (no CURRENT-POLICY-ID for spending; CBL-04 fabricated-literal ban respected — placeholder token, not an invented hash) |
| `mint: Value` parameter | ak:26,45 | cabol:61 (`MINT-VALUE` at TxInfo position 4) | — (position matches LOCK:16 `*> mint`, 5th child) |
| `validate_mint`: `list.at(mint_redeemer_index)` + `expect Some` | ak:33 | not translated | :23 (no positional indexing of a dynamic list on the locked surface — CBL-25) |
| `rdmr_pair.1st == Mint(mint_script_hash)` purpose equality | ak:31,35 | not translated | :23 (no ScriptPurpose value/Data equality — CBL-25) |
| `mint_validator(rdmr_pair.2nd, tokens)` higher-order callback | ak:29,39 | not translated | :24 (no parameterized subroutines — CBL-25; policy executes at the coupled minting endpoint) |
| Bool polarity (true = allow) | ak:30,45 | cabol:101-105 (REJECT when hits < 1, else ACCEPT) | — (not inverted) |

Purpose never swapped: header `purpose: spending` (cabol:8) matches SOURCE.md:24 and the source's own doc ("primarily meant to be used in your spending validator", ak:18); the coupled minting endpoint is recorded as a gap (LIMITATIONS:24,29), which the rubric's class-1 rule explicitly accepts when honestly recorded. Dual-export library → single spending validator is the expressible subset (CBL-26 gap law followed). The hits-counter can only reach 0 or 1 (map keys unique), so `IS LESS THAN 1` ≡ source's emptiness negation. The normalization premise behind key-presence ≡ non-empty-tokens is standard Plutus V3 value behavior and is recorded, not smuggled (LIMITATIONS:25; artifact:89-91). No silent simplification found.

### 2. Surface legality (blocking) — FAIL: F1, F2 (both repairable)

Everything else audited form-by-form and sanctioned:

- Tagged LINKAGE skeleton (cabol:52-82) ≡ LOCK `test/family/locked_fc01/family_vesting_claim.cabol:9-43` field-for-field: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 16 TxInfo children in LOCK's order (inputs, reference inputs, outputs, fee, **mint→MINT-VALUE at position 4**, certificates, withdrawals, validity range, signatories, redeemers, datums, transaction ID, votes, proposals, treasury amount, treasury donation) / `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` with `TX-ID PIC X(32) USAGE BYTE-STRING.` + `TX-INDEX USAGE INTEGER.` — CBL-09 ("type the fields you use"; FILLER + `*>` for the rest). LOCK fixture sha256 re-verified this review: `e04afa5e…0e379e3c`, matching cabol.md's pin.
- `03 SPENDING-DATUM USAGE DATA.` plain instead of LOCK's `TAG 0 OPTIONAL`: deviation recorded (LIMITATIONS:30) with the correct rationale (source carries/checks no datum, ak `Spend(_, Option<Data>)` unused); plain `USAGE DATA` children of tagged records are LOCK-sanctioned (LOCK:31).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named verb-shaped paragraph `ENSURE-MINT-EXECUTES.` — CBL-06 (LOCK:45-46), CBL-20.
- `IF … IS EQUAL TO / IS LESS THAN`, `ADD 1 TO`, `REJECT BECAUSE "<literal>"`, `ACCEPT.`, `END CONTRACT <id>.` — CBL-13/CBL-07 (FC03:63-67 pattern), LOCK:52-55.
- CBL-04 respected: no `SCRIPT-PURPOSE.` sentence (banned alongside tagged LINKAGE, LD-C3); purpose stated in the A1 banner (cabol:8).
- Header/section shape: four divisions in order (CBL-01), col-7 `*` banners and `*>` tails (CBL-02/CBL-23), ENVIRONMENT `COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05). Leading A1-banner-before-IDENTIFICATION layout and abbreviated `CONTRACT-ID. CU-084-TX-LEVEL-MINTING.` match the already-reviewed cabol precedent CU-041 (`…CU-041…cabol:1-14`: banner lines 1-12, `CONTRACT-ID. CU-041-VESTING.`).
- Single self-contained file, no COPY/imports/pseudo-imports/embedded UPLC/host-language paths (CBL-24, A7); no cross-language leakage (no Aiken `|>`/`dict.`/`expect` spellings in code positions — Aiken references appear only inside `*` comments as source annotations, which is the campaign's documented trace style).

### 3. Idiomaticity (quality) — one finding: F3

Reads like the canonical set otherwise: numbered policy-step comments (CBL-23, FC04:49-70 style at cabol:87-100), `WS-` scratch naming (CBL-21: `WS-COUPLED-POLICY-ID`, `WS-POLICY-HITS PIC 9(2) VALUE 0.` ≡ FC03:26), `PIC X(28)` key-hash width (CBL-22), distinct REJECT reason literal (CBL-07), CONTRACT-ID derived from unit id/source name per the CU-041 precedent (CBL-20).

### 4. Honesty (blocking) — PASS, no findings

Every testable SOURCE.md/LIMITATIONS.md claim was audited against the tree; all verified accurate:

| Claim (LIMITATIONS.md cabol section) | Verification |
|---|---|
| :23-24 no positional list indexing / ScriptPurpose / parameterized subroutines | CBL-25 bullets; no such productions in parser.mly (statement heads :1565-1588) ✓ |
| :25 inner-map iteration inexpressible; PERFORM … IN requires declared MAP-OF item (transform_perform.ml:558-560) | `src/cps/transform_perform.ml:556-565`: `List.assoc_opt map_name ctx.map_fields` else `Error.raise (UnsupportedPattern "… must be declared MAP-OF KEY TO VALUE")` ✓ (a runtime-extracted inner map cannot be a declared item) |
| :26 no CURRENT-POLICY-ID for spending (transform.ml:4830); CBL-04 ban | sole `CURRENT-POLICY-ID` binding in src/cps/transform.ml is line 4830, inside the Minting branch ✓; placeholder is not a fabricated hash ✓ |
| :27 MAP-OF/iteration unexercised by LOCK/FC00-FC07, flagged for senior review | grep of LOCK + all eight `examples/family/contracts/FC0*/cabol/ref.cabol`: zero MAP-OF/IN-MAP hits ✓ — flag honest, ruled on in F4 |
| :28 prose-vs-code discrepancy noted | ak:6-7 "non-zero amount" vs ak:46 `dict.is_empty` ✓ |
| :30 datum deviation recorded | artifact:80-82 ✓ |
| :32 citations parser.mly:421,463-470 / transform.ml:4202-4218 / transform_perform.ml:536-560 / ast.mli:456 | all exist and say what the lane claims (`map_of = option(map_of_clause)` at 421; `map_of_clause`/`map_type` at 463-470; `collect_map_fields` recursing `d.subordinates` across working-storage AND linkage records at 4196-4218; map-iteration doc + accumulator threading at 540-565+; `minting_policy : literal option` at ast.mli:456) ✓; :32's "1712-1721" parenthetical imprecise — see F5, imprecision not fabrication |
| :32 uncertainty (2): key/`PIC X(28)` equality presumed bytestring PEq, FC05:79 precedent | FC05 ref.cabol:79 is `IF WS-DIGEST IS NOT EQUAL TO HL-DIGEST` (sha256 result vs datum bytes) ✓; empirically the shape compiles (scratch T-D/T-E exit 0) |
| :32 uncertainty (3): placeholder VALUE-clause is a new use, no compiler recognition | `grep -rn TO_BE_FILLED src/` → 0 hits ✓ — and my compile probe found the consequence the lane could not run: hard #151 rejection (F2). The lane's disclosure was accurate as far as it went; running tools was forbidden to it |
| SOURCE.md:3-13 provenance block | all fields match artifact header and the corpus file (sha256 verified) ✓ |
| VERIFICATION.md:17-21 cabol parse evidence | reproduced exactly — see class 6 ✓ |

No overstated fidelity claim, no missing limitation discovered after the fact that the lane could have known without tools, no fake verification data. F1/F2 are unrecorded *failure modes* in regions the lane explicitly flagged as unverified — that is REVISE territory, not REJECT (rubric §2: REJECT is for class-4 breaks).

### 5. License/provenance (blocking) — PASS, no findings

Header banner (cabol:1-12) carries every A1 field: unit-id, corpus-row CC-0084, source-repo `Anastasia-Labs/aiken-design-patterns`, source-commit `dab059406035ed30a9464211822b1e5520d21cfc`, source-path `lib/aiken-design-patterns/tx-level-minter.ak`, source-sha256 `b586a8…371e2` (verified against the corpus file this review), license MIT (permissive — A8 clean; no GPL/AGPL decision needed), purpose spending, base-commit `2c2700dcc…`, date 2026-09-22, lane `pilot-cc-0084-cabol`, `reviewer: queued` — correct for a round-1 artifact (queued-plus-reviewer-id appears only after a completed round; cf. CU-041 line 12, updated post-review). Fields agree with SOURCE.md:3-13,21-25.

### 6. Parse evidence (blocking, A5/A6) — recorded evidence PASS; **a6_confirmed = FALSE**

Reproduced myself (ask-named command, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol:53:36: …:53:36: Syntax error
  53 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

Matches VERIFICATION.md:17-21 (exit 1; state `parse-rejected-route-prelock`; first diagnostic `…cabol:53:36: …` — the recorded line is the same prefix, display-truncated). Same rejection mode as LOCK itself under the pre-lock route (`Error: Unknown keyword '0'` at the `USAGE DATA TAG 0` line — cabol.md A6 caveat, LOCK rejects at 10:36 identically). That part is evidence, not defect.

A6 determination — **false**, because the "every form sanctioned" leg fails: F1 (`IN MAP`) is a fabricated spelling that would fail parse on any route (proven in a pre-lock-clean scratch file), and F2 (`PIC X(28)` + 24-byte VALUE) fails CPS at the baseline pin. Rubric §5: pending-route credit requires (a) all rejected forms sanctioned and (b) failure reproduced+logged; (b) holds, (a) does not. After the F1/F2 corrections the only remaining rejection should be the sanctioned TAG skeleton at 53:36, and a6 can be re-confirmed in the revise round.

## Checks run (this session, all commands from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact + corpus source → `caf47276…490e` and `b586a84b…71e2`; both match the ask's pins. LOCK fixture `shasum -a 256` → `e04afa5e…379e3c`, matches cabol.md's pin.
2. Ask-named parse gate: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol` → **exit 1**, first diagnostic `…cabol:53:36: … Syntax error / Error: Unknown keyword '0'` (full output in class 6 above). Binary used as installed (symlink dated Sep 14); **no build run** (dune/make forbidden by the ask) — the binary was present and current enough to serve the gate, so no stale-executable finding arises.
3. `_build/install/default/bin/cabol parse examples/complex/conway_treasury_propose.cabol` → exit 0 (MAP-OF + `IN <name>` precedent parse-clean on the current route).
4. Scratch parse/compile probes (transient files under `/tmp/cu084-rev/`, created, used, deleted; nothing written inside the repo, the campaign tree, or the corpus root beyond this dossier):
   - T-A `PERFORM VARYING WS-K, WS-V IN MAP WS-M` (artifact spelling, otherwise pre-lock-clean incl. `USAGE DATA MAP-OF BYTESTRING TO DATA`) → parse **exit 1**, syntax error at the token after `MAP`.
   - T-B identical with `IN WS-M` → parse **exit 0**.
   - T-C artifact's exact WS+body pattern with `IN WS-M` but `PIC X(28) VALUE "TO_BE_FILLED_BY_COMPILER"` → parse exit 0, **compile exit 1** with the #151 width diagnostic (quoted in F2).
   - T-D same with `VALUE SPACES.` → **compile exit 0**, UPLC emitted.
   - T-E same with declared `WS-`-prefixed binders (F3 rewrite) → **compile exit 0**, UPLC emitted (26,499 bytes).
5. Static verification of every compiler citation in LIMITATIONS.md cabol section (table in class 4): `parser.mly:421,463-470,1694-1721,1565-1588,77-101`; `lexer.mll:329`; `src/cps/transform_perform.ml:530-640`; `src/cps/transform.ml:4196-4218,4825-4835` + sole `CURRENT-POLICY-ID` occurrence at 4830; `src/common/ast.mli:445-460`; `grep -rn TO_BE_FILLED src/` → 0.
6. `git log -S PerformVaryingMap` / `git show 3d1fa94db` → feature-commit surface block `IN PAYMENTS-MAP`; `git merge-base --is-ancestor d51586f8a 2c2700dcc` → yes (width check predates base pin); `git rev-parse HEAD` → `be17e1b92…` (integration branch, read-only git only).
7. Cross-reads: corpus source in full; artifact in full; SOURCE.md/LIMITATIONS.md/VERIFICATION.md; cabol.md in full; LOCK in full; FC00 head, FC04:1-10, FC05:70-85; CU-041 cabol head (layout precedent); W0-pilot-selection.md CU-084 rows; Phase 8 HTML greps (no MAP-OF/VARYING-IN-MAP content — the authority is silent on maps, which is why F4 rests on the shipped-surface evidence chain).
8. Rubric re-read (`REVIEW-RUBRIC.md`) including §5 A6 caveat and §4 revise-round law.

## NOT checked / out of reach

- **No builds, no test suites** (`dune build`/`make` forbidden by the ask): all compiler behavior evidence comes from the pre-installed `_build/install/default/bin/cabol` binary and source reading. The binary's exact build provenance (which commit it was built from) is not recorded on disk; its parse behavior reproduces VERIFICATION.md exactly, and the #151 check it applies is baseline-ancestor code.
- **Locked-route behavior untestable**: how the future locked route decodes a `MAP-OF` child at TxInfo position 4 inside a tagged LINKAGE record (LIMITATIONS:32 uncertainty (1)) cannot be exercised while the route rejects `TAG` at parse; it remains open and honestly recorded. My compile probes used WORKING-STORAGE MAP-OF in pre-lock shape.
- **Deployment substitution pipeline** for the `VALUE SPACES` placeholder (who fills the real 28-byte hash, and how) was not located in scope; F2's correction follows the compiler diagnostic's own prescription.
- Other languages' artifacts/companion sections for this unit, campaign ledgers, and the translator's self-report (nonexistent by design) — untouched/unrequested per the ask and bias control.
- Corpus code was read only, never executed (no Aiken toolchain invoked).
- /tmp scratch disclosure: the probes in check 4 wrote transient files under `/tmp/cu084-rev/` (plus one redirected output `treasury-parse.out`); this stretches the letter of "only writes are REVIEW.md and SHA256SUMS" — recorded here for transparency; the repo, campaign tree, and corpus root received no writes outside this dossier, and the scratch directory was deleted after use.

## Disposition

REVISE, round 1 of 2. Corrections F1+F2 are mandatory (blocking); F3 is a quality rewrite with a compile-verified concrete form; F5 rides along with F1. After correction, the controller should re-run the parse gate (expected: unchanged first diagnostic at 53:36 on the pre-lock route) and regenerate VERIFICATION.md; senior re-review can then confirm A6 (all remaining rejected forms are LOCK-sanctioned) for `accepted-pending-route`.
