# REVIEW (pilot round 2, FINAL) — CU-084-transaction-level-minting × cabol

**VERDICT: ACCEPT** (a6_confirmed = true; parse_clean_confirmed = false → coverage row is
`accepted-pending-route`, not plain `accepted`: the route exits 1 on a line that is
byte-identical to LOCK:10, reproduced and logged)

- unit_id: CU-084-transaction-level-minting
- language: cabol
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol`
- artifact sha256 (verified this session): `47ee745e617adc83ba53925714539887a236ab1408d9da22894c47396aa3cdc9` — matches the ask's recorded post-revise pin
- round-1 bytes pinned via git: `git show 50f071f9d:<artifact> | shasum -a 256` → `caf47276e864e1c0d918329ab77f3bd8ef2adcfca0f1b6b5936ed6511b6d490e` — matches the round-1 dossier SHA256SUMS; `git diff 50f071f9d -- <artifact>` (revise landed in `2a316f449`) shows **exactly two hunks** and nothing else, so every unchanged byte is identical to what round 1 audited
- corpus source (read in full this session, 47 lines): `b586a84bf08958e6316f0e8b756d07d5ee4112c33bb65c8405f5b46544d371e2` — matches the pin
- corpus row: CC-0084 (Transaction-level minting / Transaction-level validation / Aiken) — re-verified against `manifest/contracts.jsonl` and `manifest/contract-source-map.jsonl` (repo Anastasia-Labs/aiken-design-patterns, GH-0004)
- review round: pilot RE-REVIEW round 2 (campaign plan L-5) — final round; a still-failing artifact would be REJECT + escalation
- round-1 dossier read in full: `lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r1/CU-084-transaction-level-minting-cabol/REVIEW.md` (REVISE; findings F1–F5)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date
2026-09-23; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; HEAD at review
time `1554b07912d4543483148e340ef2c6b3c948974e`. Reviewer is not the author (authoring lane
`pilot-cc-0084-cabol`, artifact line 15 `AUTHOR. "PILOT-CC-0084-CABOL"`). The translator's
self-report is not available and was not requested; SOURCE.md / LIMITATIONS.md /
VERIFICATION.md were audited as claims and none was credited as proof — every testable claim
was re-checked against the tree or reproduced this session (bias control, plan §9). This
session performed **no writes outside this dossier**: all parse runs were against shipped
repository files; no scratch probes were created (unlike round 1, which disclosed /tmp
probes); no `dune build` / `make`; corpus root read-only, corpus code never executed.

## Round-1 findings verification — all five APPLIED

### F1 (blocking, class 2 — fabricated `MAP` keyword) — APPLIED exactly

Round-1 line 92 `PERFORM VARYING MINT-POLICY, POLICY-TOKENS IN MAP MINT-VALUE` →
revised **line 98** `PERFORM VARYING WS-MINT-POLICY, WS-POLICY-TOKENS IN MINT-VALUE`
(git diff hunk 2). The word `MAP` is dropped; the renamed binders are the F3 names, which
F1's own correction text explicitly permitted ("if F3 is applied, use the renamed binders
there too"). Guard **line 99** renamed in the same hunk (`IF WS-MINT-POLICY IS EQUAL TO
WS-COUPLED-POLICY-ID`).

Sanction re-verified this session: `src/parser/parser.mly:1694-1700` —
`PERFORM VARYING key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER IN map_name =
IDENTIFIER … END_PERFORM` (no MAP token; `grep '"MAP"' src/parser/lexer.mll` → nothing,
only `"MAP-OF" -> MAP_OF` at :329); FOR EACH alias at :1712-1713. Empirical:
`_build/install/default/bin/cabol parse examples/complex/conway_treasury_propose.cabol`
(same iteration form at :117) → **exit 0** (my run).

### F2 (blocking, class 2 — `PIC X(28) VALUE "TO_BE_FILLED_BY_COMPILER"` hard-rejected by the #151 width check) — APPLIED exactly

Round-1 lines 45-46 → revised **line 50** `05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES.`
— the verbatim prescribed correction (git diff hunk 1). Not weakened to `PIC X(24)`: the
28-byte policy-id width is kept (CBL-22), as the correction demanded. The adjacent comment
was kept **and extended** exactly as prescribed: lines 43-45 state the deployer substitutes
the coupled policy's 28-byte hash for the FC04-style `TO_BE_FILLED_BY_COMPILER` placeholder
at deployment; lines 46-49 record the #151 VALUE-width rationale for `VALUE SPACES`.

LIMITATIONS.md was updated as F2 directed: :26 now records the full history (original 24-byte
placeholder hard-rejected at CPS by #151, `d51586f8a`, ancestor of base pin `2c2700dcc`;
`VALUE SPACES` defers initialization; "shrinking to PIC X(24) was explicitly rejected"), and
:32 uncertainty (3) is marked "resolved by pilot-r1 review (F2)" with the same facts.

All load-bearing claims re-verified this session:
- `src/cps/transform.ml:4096-4133` `check_pic_value_mismatch` fires only on
  `Some (OpLiteral bytes) when String.length bytes > 0` — an empty literal skips the check
  by construction; its own doc comment (:4083-4084, :4094-4095): "users can elect to leave
  an empty VALUE (or VALUE SPACES, which becomes the empty literal) to skip the check … or
  use VALUE SPACES / VALUE \"\" to defer initialization."
- `VALUE SPACES` is real surface: `src/parser/lexer.mll:295-296` (`"SPACE"/"SPACES" ->
  SPACES`), `src/parser/parser.mly:600,2196` (`SPACES { OpLiteral "" }`).
- `git merge-base --is-ancestor d51586f8a 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → yes.
- `grep -rn "TO_BE_FILLED" src/ | wc -l` → 0 (no compiler recognition, as LIMITATIONS:32 says).
- Shipped precedent for the **exact corrected form**:
  `examples/complex/plutonomy_treasury_execute.cabol:45`
  `05 WS-PROP-ID           PIC X(28) VALUE SPACES.`; my parse run → **exit 0**.
- FC04 convention source confirmed: `examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol:5`
  `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — the comment's "FC04-style … placeholder"
  phrasing is accurate.

### F3 (quality, class 3 — undeclared, non-`WS-` binders) — APPLIED exactly

Round-1's concrete rewrite was: declare under `01 WS-MINT-COUNTERS.`
`05 WS-MINT-POLICY PIC X(28).` / `05 WS-POLICY-TOKENS USAGE DATA.` and rename in loop/guard.
Revised **lines 52-53** declare exactly those two items under `WS-MINT-COUNTERS` (alignment
whitespace differs from the suggestion — immaterial); **lines 98-99** use the renamed
binders. CBL-21 ("DON'T: undeclared temporaries") now satisfied; matches the shipped
precedent `examples/complex/conway_treasury_propose.cabol:63-64` (declared `PIC X(28)` key
binder) used at :117.

Sanction of the `USAGE DATA` WS item and the `BYTESTRING TO DATA` map combination
re-verified statically this session: grammar allows pic/usage independently
(`parser.mly:415-425`); `map_type` includes `DATA` (`parser.mly:467-470`);
`src/cps/transform.ml:4220-4235` `mark_data_usage` walks **working_storage and
linkage_records** registering `usage = Some Data` names as raw Data "in the same table used
by data-constr-field-data and MAP-OF DATA iteration"; `src/cps/transform_perform.ml:587-590,
612-614` handles `MapData` key/value (bytestring keys PUnBData-unwrapped; Data values stay
raw, marked data-bound). The value binder stays unused, mirroring the source ignoring the
tokens dict beyond emptiness — round 1 F3 noted this is intended.

### F4 (ruling on LIMITATIONS flag) — RECORDED

LIMITATIONS.md:27 now records the sanction ruling with its evidence chain ("sanctioned
compiler surface — ruled by the pilot-r1 senior review (F4)"), including the corrected
citation (iteration production at 1694-1700 contains no MAP keyword; 1712-1721 is the FOR
EACH alias). Every link re-verified this session: `parser.mly:421,457` (`map_of =
option(map_of_clause)`), `:463-470` (`map_of_clause`/`map_type`); golden
`test/golden/midnight/map_insert_abi/map_insert_abi.cabol:10` (`01  BALANCES MAP-OF
BYTESTRING TO INTEGER.`); shipped parse-clean precedent conway:62,117 (my run, exit 0);
campaign intent `lode/language-family/corpus-translation-2026-09-17/waves/W0-pilot-selection.md:31`
(CU-084 = "an early test of Map/list support"); Phase 8 HTML contains zero MAP-OF /
VARYING-IN / VALUE-SPACES content (`grep -c` → 0; authority silent, so the chain rests on
LOCK-adjacent shipped surface, as round 1 reasoned). Clause order `USAGE DATA MAP-OF
BYTESTRING TO DATA` on a LINKAGE child is grammatical (usage precedes map_of in
`data_description_entry`, `parser.mly:415-423`) and collected by the transform
(`transform.ml:4196-4218`: `collect_map_fields` recurses subordinates across WS **and**
`linkage_map_fields`), so `IN MINT-VALUE` resolves. Residual decode uncertainty for a MAP-OF
child of a *tagged* LINKAGE record (LIMITATIONS:32 uncertainty (1)) remains genuinely open,
untestable until the route speaks the locked surface, and stays honestly recorded — it does
not block A3 sanction.

### F5 (LIMITATIONS citation accuracy) — APPLIED

LIMITATIONS.md:32 now reads "parser.mly:1694-1700 (PERFORM VARYING K,V IN <map-name>;
neither this production nor the FOR EACH alias at 1712-1721 contains a MAP keyword —
citation corrected per pilot-r1 F5; the earlier '1712-1721 (PERFORM VARYING K,V IN MAP)'
citation repeated loose doc prose)". Verified against the grammar: :1694 is the PERFORM
VARYING production; :1712-1713 is `for_each_statement`/`FOR EACH`; neither contains a MAP
keyword. The correction record is truthful about what the earlier citation got wrong.

## Parse evidence (my own reproduction — the ask-named command)

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol
examples/…/CU-084-transaction-level-minting.cabol:59:36: examples/…/CU-084-transaction-level-minting.cabol:59:36: Syntax error

  59 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

Matches VERIFICATION.md:18-21 (exit 1; state `parse-rejected-route-prelock`; first
diagnostic `…cabol:59:36: … Syntax error … Error: Unknown keyword '0' | Did` — the recorded
line is display-truncated). The round-1 diagnostic was at 53:36; the shift to 59:36 is
exactly accounted for by the revise diff (+4 comment lines, +2 binder declarations).

**A6 determination — TRUE.**
(a) *Sanction*: the rejected line is **byte-identical to LOCK:10** —
`diff <(sed -n '59p' <artifact>) <(sed -n '10p' test/family/locked_fc01/family_vesting_claim.cabol)`
→ identical; and LOCK itself is rejected identically by the pre-lock route (my run:
exit 1, `10:36`, `Error: Unknown keyword '0'` — the exact diagnostic cabol.md's A6 caveat
records at base `2c2700dcc`). Every other form in the artifact is authority-sanctioned:
tagged skeleton + typed mint field + FILLER/`*>` skips (CBL-09, LOCK:10-43),
`VALUE SPACES` / `MAP-OF BYTESTRING TO DATA` / `PERFORM VARYING … IN <name>` / `USAGE DATA`
binders (grammar + golden + shipped precedents parsed exit 0 by me this round + transform
code paths read), `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + named paragraph (CBL-06,
LOCK:45-46), `IS EQUAL TO` / `IS LESS THAN` / `ADD 1 TO` / `REJECT BECAUSE "<literal>"` /
`ACCEPT.` / `END CONTRACT` (CBL-13/CBL-07, FC03:63-67 pattern), plain `SPENDING-DATUM USAGE
DATA` (LOCK:31 precedent for plain USAGE DATA children of tagged records; deviation recorded
LIMITATIONS:30 with the source rationale — datum unused). No CBL-25 never-write form; single
self-contained file, no imports/embedded UPLC/host-language paths (CBL-24/A7).
(b) *Reproduced + logged*: my run above; VERIFICATION.md regenerated 2026-09-23 matches.
Round 1's two a6-poisoning defects (fabricated spelling F1; baseline-pinned CPS rejection
F2) are both removed, so no unsanctioned construct taints the rejection (rubric §5).

## Per-class re-scores on the revised bytes (47ee745e…)

### 1. Fidelity (blocking) — PASS

Corpus source read in full this session (47 lines; sha verified). Re-trace:
coupling rationale (ak:1-11) → banner cabol:18-31; `validate_mint_minimal`
`!(mint |> assets.tokens(mint_script_hash) |> dict.is_empty)` (ak:45-47) → key-presence scan
cabol:93-102 + `IS LESS THAN 1` REJECT :107-109 + `ACCEPT.` :111 (polarity preserved; map
keys unique so hits ∈ {0,1}; the "serializers emit no empty token maps" normalization premise
is stated at :95-97 and LIMITATIONS:25, not smuggled); `mint_script_hash: PolicyId`
(ak:25,45) → deployer-filled placeholder :39-50, no fabricated hash (CBL-04); `mint: Value`
(ak:26,45) → `MINT-VALUE` at TxInfo position 4 (:67, LOCK:16 order); `validate_mint`'s
`list.at` + `expect Some` (ak:33), purpose equality (ak:31,35) and `mint_validator` callback
(ak:29,39) → not translated, recorded LIMITATIONS:23-24 citing CBL-25 (no positional dynamic
list indexing, no ScriptPurpose value/Data equality, no parameterized subroutines — all three
confirmed absent from the grammar this session). The revise diff is semantically neutral:
`VALUE SPACES` and the placeholder literal are both deployer-substituted uninitialized
states; binder renames preserve meaning. Purpose never swapped: `* purpose: spending`
(:8) matches SOURCE.md:24 and the source's own doc ("primarily meant to be used in your
spending validator"); the coupled minting endpoint gap is recorded (LIMITATIONS:24,29).
Prose-vs-code discrepancy ("non-zero amount" vs `dict.is_empty`) still recorded
(LIMITATIONS:28) with the artifact following the code — correct.

### 2. Surface legality (blocking) — PASS

F1/F2 constructs removed; every remaining form sanctioned (enumerated under A6(a) above).
LINKAGE skeleton re-audited field-for-field against LOCK this session: 16 TxInfo children in
LOCK's order (FILLER×4 → MINT-VALUE at position 4 → FILLER×11 with `*>` names), `02 REDEEMER
USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`, `03 SPENDING-REF USAGE DATA TAG 0.` with
`TX-ID PIC X(32) USAGE BYTE-STRING.` + `TX-INDEX USAGE INTEGER.`; CBL-09 typed-fields-you-use
honored (only mint and spending-ref typed). CBL-01/02/05/06 hold (four divisions in order;
col-7 `*` banners, `*>` tails; Area A col 8; `COMPILER-TARGET. CARDANO-UPLC-V3.`;
`END CONTRACT CU-084-TX-LEVEL-MINTING.`).

### 3. Idiomaticity (quality) — PASS

F3 applied; declared `WS-` binders match the only shipped iteration precedent (conway:63-64,
117). Numbered policy-step comments (CBL-23, FC04:49-70 style) at :93-97, :104-106;
`WS-POLICY-HITS PIC 9(2) VALUE 0.` ≡ FC03:26 (CBL-21); `PIC X(28)` key-hash widths
(CBL-22); distinct REJECT reason literal (CBL-07); verb-shaped paragraph
`ENSURE-MINT-EXECUTES.` (CBL-06/CBL-20). No residual quality findings.

### 4. Honesty (blocking) — PASS

The updated cabol section of LIMITATIONS.md was re-audited claim-by-claim this session; every
citation verified accurate: `parser.mly:421,463-470` ✓ (exact lines grepped), `:1694-1700`
iteration ✓, `:1712-1721` FOR EACH alias ✓, `transform.ml:4202-4218` map_fields recursion
into subordinates across WS+LINKAGE ✓ (:4196-4218 read), `transform_perform.ml:536-560`
accumulator threading + declared-MAP-OF requirement ✓ (:550-566 read; the raise is at
:556-565, the cited 558-560 covers the lookup/raise), `transform.ml:4830` sole
`CURRENT-POLICY-ID` binding, inside the Minting branch ✓ (grep → single occurrence; context
read: S-02A minting-tag validation immediately before `| Certifying ->`), `ast.mli:456`
`minting_policy : literal option` ✓, `grep TO_BE_FILLED src/` → 0 ✓, `d51586f8a` ancestor of
base pin ✓, FC05:79 bytestring-equality precedent (`IF WS-DIGEST IS NOT EQUAL TO HL-DIGEST`)
✓, golden map_insert_abi:10 ✓, conway:62,117 ✓, W0 note ✓. The revise records (:26, :27,
:32) describe round 1's facts exactly as I verified them — no overstatement, no erasure of
the original defect, and uncertainties (1)/(2) remain marked open with the round-1 review
annotations. VERIFICATION.md matches my reproduction. SOURCE.md fields match the artifact
banner, the corpus manifest rows (CC-0084) and the corpus license capture. No fabricated
evidence found.

### 5. License/provenance (blocking) — PASS

Banner (:1-12) carries every A1 field: unit-id, corpus-row CC-0084, source-repo
`Anastasia-Labs/aiken-design-patterns`, source-commit `dab05940…`, source-path
`lib/aiken-design-patterns/tx-level-minter.ak`, source-sha256 `b586a84b…` (re-verified against
the corpus file this session), license MIT — re-verified from the corpus's own capture
`licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` → "MIT License"
(permissive; A8 clean, no GPL/AGPL decision needed), purpose spending, base-commit
`2c2700dcc…`, date 2026-09-22, lane `pilot-cc-0084-cabol`, `reviewer: queued`. The
still-`queued` reviewer line is the controller's post-review update, not a revise-lane
omission (precedent: CU-041 line 12 now reads `reviewer: qwen3.8-max/smoke-cu041-r2-review-
qwen38-2026-09-22 (ACCEPT, a6 confirmed)` after its review integrated). Observation only.

### 6. Parse evidence (blocking, A5/A6) — PASS with A6 confirmed

Recorded (VERIFICATION.md regenerated 2026-09-23, cabol section :16-21) and reproduced by me
(full output above): exit 1, first diagnostic 59:36, `Unknown keyword '0'` — the locked TAG
skeleton, byte-identical to LOCK:10 which the route rejects identically (my LOCK run).
a6_confirmed = **true**; parse_clean_confirmed = **false**; coverage: `accepted-pending-route`.

## Checks run (this session, all commands from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact (`47ee745e…` = ask pin ✓), SOURCE.md (`b038f31c…`, unchanged
   from r1), LIMITATIONS.md (`264f14a0…`, updated), VERIFICATION.md (`a94e6ada…`,
   regenerated), LOCK fixture (`e04afa5e…` = cabol.md pin ✓), corpus source (`b586a84b…` ✓).
2. `git log --oneline -3 -- <unit dir>` (revise `2a316f449`, authoring `be17e1b92`);
   `git show 50f071f9d:<artifact> | shasum -a 256` → `caf47276…` (= r1 pin ✓);
   `git diff 50f071f9d -- <artifact>` → the two hunks quoted throughout.
3. **Ask-named gate**: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting/CU-084-transaction-level-minting.cabol`
   → **exit 1**, first diagnostic `…:59:36: … Syntax error / Error: Unknown keyword '0'`
   (full text in "Parse evidence"). Binary used as installed; no build run (forbidden).
4. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
   → exit 1, `10:36`, same error (route pre-lock state; matches cabol.md A6 caveat).
5. `_build/install/default/bin/cabol parse examples/complex/conway_treasury_propose.cabol`
   → exit 0 (MAP-OF + declared binders + `IN <name>` precedent).
6. `_build/install/default/bin/cabol parse examples/complex/plutonomy_treasury_execute.cabol`
   → exit 0 (`PIC X(28) VALUE SPACES` precedent, :45).
7. `diff <(sed -n '59p' <artifact>) <(sed -n '10p' <LOCK>)` → byte-identical.
8. Static compiler verification (reads/greps only): `sed -n '410,475p;1690,1725p' src/parser/parser.mly`
   + `grep -n` for exact line numbers (421,457,463,467,1694,1712-1713); `grep -n SPACES
   src/parser/lexer.mll src/parser/parser.mly` (295-296; 600,2196); `grep -n '"MAP-OF"|"MAP"'
   src/parser/lexer.mll` (only MAP-OF at 329); `sed -n '4080,4135p;4196,4240p;4815,4840p'
   src/cps/transform.ml`; `grep -n CURRENT-POLICY-ID src/cps/transform.ml` → sole :4830;
   `sed -n '550,566p' src/cps/transform_perform.ml` + `grep -n MapData|PUnBData|PUnIData`
   (317,587,590,612-614,669); `sed -n '450,460p' src/common/ast.mli`; `grep -rn TO_BE_FILLED
   src/ | wc -l` → 0; `git merge-base --is-ancestor d51586f8a 2c2700dcc…` → yes.
9. Precedent reads/greps: `map_insert_abi.cabol:10`; conway:60-66,115-119;
   `FC05*/cabol/ref.cabol:77-81`; `FC04*/cabol/ref.cabol:1-8`; `grep -rn "VALUE SPACES"
   examples/` (plutonomy:45-49, privacy_bulletin_board:19).
10. Phase 8 authority: `grep -c "MAP-OF\|VARYING.*IN \|VALUE SPACES" lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → 0 (silent on these forms).
11. Full reads: corpus source (47 lines), revised artifact (113 lines), SOURCE.md,
    LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK fixture (56
    lines), round-1 dossier REVIEW.md + SHA256SUMS; W0-pilot-selection.md:31,61-62,72;
    CU-041 header :1-14; corpus `manifest/contracts.jsonl` + `manifest/contract-source-map.jsonl`
    CC-0084 rows; corpus `licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE`
    (head → "MIT License").
12. `git status --porcelain` + `git rev-parse HEAD` → `1554b0791…`; confirmed this session's
    only writes are this dossier's REVIEW.md + SHA256SUMS (the pre-existing
    `migration-ledger.json` modification and `.zcode/` predate this session per its start
    snapshot; untouched by me).

## NOT checked / out of reach

- **No builds, no test suites** (`dune build`/`make` forbidden by the ask). Parser behavior
  comes from the pre-installed `_build/install/default/bin/cabol`; its exact build provenance
  is not recorded on disk, but it reproduces VERIFICATION.md exactly and reproduces the
  LOCK diagnostic cabol.md recorded at the baseline pin on 2026-09-22.
- **No compile-stage probes this session** (they would require scratch writes; the hard law
  confines my writes to this dossier — I did not repeat round 1's /tmp stretch). Compile-stage
  acceptance of `VALUE SPACES` is established constructively instead: the #151 check skips
  empty literals by its own guard (`String.length bytes > 0`, transform.ml:4111-4113), and
  round 1's probes T-D/T-E (compile exit 0 on exactly these shapes, UPLC emitted) stand as
  labeled predecessor-run evidence, not re-run by me.
- **Locked-route decode** of a MAP-OF child inside a tagged LINKAGE record (LIMITATIONS:32
  uncertainty (1)) remains untestable until the route speaks the locked surface; honestly
  recorded as open.
- Other languages' artifacts/companion sections for this unit, campaign ledgers, and the
  translator's self-report (nonexistent by design) — untouched/unrequested per the ask and
  bias control.
- Corpus code was read only, never executed (no Aiken toolchain invoked).

## Disposition

**ACCEPT**, round 2 (final). All five round-1 findings applied exactly as prescribed (F1, F2,
F3, F5 on the artifact/companions; F4's ruling recorded); all six rubric classes pass on the
revised bytes `47ee745e…`. Coverage row: **accepted-pending-route** (a6_confirmed true;
parse exit 1 stems solely from the byte-identical-to-LOCK sanctioned TAG skeleton,
reproduced + logged). Controller actions at integration: record the verdict in
`review-log.jsonl` (A12), set the coverage row (A11), and update the artifact header's
`reviewer:` line per the CU-041 precedent (controller-owned).
