# Senior re-review — CU-201-nft-mint x cabol (pilot round 2, campaign plan L-5 — FINAL round)

**VERDICT: ACCEPT** — coverage **accepted-pending-route**.

All round-1 corrections are applied (correction 1 exactly; corrections 2-4 as
prescribed, with one differently-but-equivalently detail noted as R2-O1), and
all six rubric classes pass on the revised bytes. The single round-1 blocking
finding (F-1, unsanctioned `MAP` keyword at artifact:100) is removed; the
corrected line matches the implemented grammar rule and the live parse-verified
exemplar exactly. The route still rejects the artifact at the first locked
`USAGE DATA TAG 0` line (63:36), reproduced by me byte-identical to the
regenerated VERIFICATION.md — genuine A6 pending-route rejection, now with
every form sanctioned.

- **a6_confirmed: true** — rubric §5(a): the rejected form (LOCK's own tagged
  LINKAGE line) is sanctioned by LOCK/LD-C3/Phase 8, and after the F-1 removal
  *every* form the artifact uses is authority-sanctioned (§2 form-by-form).
  §5(b): the failure is reproduced by my own run (§6) and logged in
  VERIFICATION.md (regenerated 2026-09-23).
- **parse_clean_confirmed: false** — the route exits 1 (expected pre-lock;
  a clean exit would be the anomaly here — LOCK itself fails identically).

## 0. Reviewer identity and artifact identity

- Reviewer: model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh
  context, reasoning xhigh; date **2026-09-23**; pilot RE-REVIEW round 2
  (L-5 revise round 1 of ≤2 completed — this is the final round for this
  artifact). Reviewer is not the author; the translator's self-report was not
  available, not requested, not reconstructed (bias control). Companion docs
  audited as claims; none credited as proof.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: exists
  (`git cat-file -t` → commit; `git log -1` → "review(stage0): accept finite
  R4 exit correction"). Review run at working-tree HEAD `1554b0791`, branch
  `integration/corpus-idiomatic-translation-20260917` (not switched).
- Revised artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol`
  sha256 **`5f00a715d9bd02e2653fc932b911d084e0c8f7721f1058464184946acbf4c6b0`**
  — verified by my own `shasum -a 256`, matches the ask's recorded pin.
  Working tree clean for the unit dir; artifact committed in `2a316f449`
  (revise round 1), authored in `be17e1b92`.
- **Diff anchored to round-1 bytes:** `git show be17e1b92:<artifact> | shasum`
  → `fb16d639…7abc5f` = the round-1 dossier's SHA256SUMS pin, so
  `git diff be17e1b92 2a316f449 -- <artifact>` is exactly the
  round-1-reviewed → revised delta: **one hunk, one line** —
  `-           PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MAP MINT-VALUE`
  `+           PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MINT-VALUE`
  (11-space Area-B indent preserved; file still 145 lines, `wc -l`).
  No other artifact change — as round-1 correction 1 required
  ("No other artifact change is required or permitted").
- Corpus source of record: `…/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl`
  sha256 `aeb154b9…ffa110e3` — my shasum, matches pin; read in full (28 lines).
- Authorities re-hashed by me, all matching round-1 pins: LOCK `e04afa5e…379e3c`;
  Phase 8 HTML `454ed2ab…70f9bf4`; `sections/cabol.md` `473e276f…68ec10`;
  REVIEW-RUBRIC.md `cf881b7a…096cc45`; corpus LICENSE `f596b93e…c3868a`.
- Companions: SOURCE.md **unchanged** (sha `05f885b6…2205` = round-1 pin);
  LIMITATIONS.md revised (`7df5861d…b259`, diff audited §4); VERIFICATION.md
  regenerated 2026-09-23 (`5bac27bb…410e`, audited §6).

## 1. Round-1 corrections — verification (procedure step 1)

| # | Round-1 prescription | Status on revised bytes |
|---|---|---|
| 1 | artifact:100 delete extraneous `MAP`, keep indent; nothing else | **APPLIED EXACTLY** — git diff single hunk (§0); `grep -n 'IN MAP' <artifact>` → empty; corrected line matches `parser.mly` rule `PERFORM VARYING key COMMA_DELIM val IN map_name = IDENTIFIER body END_PERFORM` (read at parser.mly:1694-1700) and live exemplar `examples/complex/conway_treasury_propose.cabol:117` (`PERFORM VARYING WS-RECIPIENT, WS-AMOUNT IN WS-WITHDRAWALS`), which parses **exit 0** on my run |
| 2 | controller re-run parse gate; update VERIFICATION.md cabol section with new sha256 + re-run output | **APPLIED (one detail equivalently, R2-O1)** — VERIFICATION.md regenerated 2026-09-23: exit 1, `parse-rejected-route-prelock`, diagnostic byte-identical to my reproduction (§6). The literal "new artifact sha256" is not a field in VERIFICATION.md's unit-wide format; the new sha256 is the campaign-side recorded pin, which the ask gave and my shasum confirmed. Weighed, not failed |
| 3 | LIMITATIONS cabol uncertainty (3): strike/correct "reviewed-accepted CU-084:92" | **APPLIED** — now "as in CU-084:92 — CU-084 was added in the same pilot-authoring commit (be17e1b92) and its senior review runs concurrently in reviews/pilot-r1, so no accepted verdict for it existed to cite; the undeclared-loop-variable form itself is verified against transform_perform.ml:540-581". Each sub-claim audited true (§4) |
| 4 (optional) | "Phase 8 line 72" → 88; itemize INSPECT-on-MAP-OF | **APPLIED** — item (4) now cites "Phase 8 line 88" (I verified HTML line 88 = `MintingScript    = Constr 0 [CurrencySymbol]`); new bullet itemizes the INSPECT-on-MAP-OF combination, content matching the lowering I read (§2) |

No correction was omitted; no dishonesty in any application.

## 2. Class 2 — Surface legality (blocking): **PASS** (F-1 resolved)

Form-by-form re-check on the revised bytes (route behavior NOT used as the
legality test; every authority re-read or re-hashed by me this round):

- **cab:100 (the corrected line)** — `PERFORM VARYING MINT-POLICY, MINT-TOKENS
  IN MINT-VALUE`: exact shape of the implemented rule (parser.mly:1694-1700,
  read); no bare `MAP` token exists (`grep -c '%token.* MAP ' parser.mly` → 0;
  lexer.mll:329 maps only `"MAP-OF"`; fall-through `_ -> IDENTIFIER`,
  lexer.mll:428); `git log -S 'IN MAP' -- src/parser/parser.mly` → empty (the
  literal form never existed); the lowering's own diagnostic spells `IN %s`
  (transform_perform.ml:563-566, read); conway:117 live exemplar exit 0 (my
  run). `END-PERFORM.` token sanctioned (parser.mly:90). **F-1 closed.**
- Undeclared loop variables MINT-POLICY/MINT-TOKENS — sound: bindings
  installed via `local_overrides` in `transform_perform_varying_map`
  (transform_perform.ml:540-585 read this round); map resolved through
  `ctx.map_fields`, which includes LINKAGE-declared MAP-OF fields
  (`map_fields = ws_map_fields @ linkage_map_fields`, transform.ml:4212-4218
  read). Authoring-time precedent verified: CU-084 at `be17e1b92`:92 left
  `MINT-POLICY, POLICY-TOKENS` undeclared (my `git show` + grep).
- Four divisions + `END CONTRACT CU-201-NFT-MINT.` matching `CONTRACT-ID.` —
  CBL-01 ✓. Fixed columns — CBL-02 ✓ by my mechanical check: awk scan found no
  non-comment content left of col 7, nothing in col 7 except `*`, no tabs
  (`grep -n "$(printf '\t')"` → empty).
- A1 banner (cab:1-12) complete — CBL-03 ✓ (§5). `AUTHOR.`/`DATE-WRITTEN.`
  quoted literals per FC01 ✓.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (cab:17) = FC04:5 ✓; **no**
  `SCRIPT-PURPOSE.` — correct: I extracted LD-C3's acceptance rule myself from
  phase8-action-ledger.json (read-only): "TAG 1 on SPENDING-INFO is the one
  purpose declaration… **SCRIPT-PURPOSE cannot accompany this linkage
  description**"; purpose stated in banner (cab:8) per CBL-04 ✓.
- `COMPILER-TARGET. CARDANO-UPLC-V3.` — CBL-05 ✓. `ON-CHAIN-IO SECTION.` /
  `REFERENCE-INPUT-CONTROL.` / `SELECT MINT-AUTH-UTXO ASSIGN TO UTXO-REFERENCE
  "abc123#0".` — FC04:18-22 idiom (read); grammar `select_utxo_statement:
  SELECT id ASSIGN TO UTXO_REFERENCE ref STRING_LITERAL DOT` (parser.mly:310-312,
  read) ✓.
- Tagged LINKAGE (cab:63-90): position-for-position match against LOCK:10-31
  (both read): 16 TxInfo positions, MINT-VALUE at the mint position,
  `02 REDEEMER USAGE DATA.` = LOCK:31, `02 MINTING-INFO USAGE DATA TAG 0.` +
  one `03 POLICY-SYMBOL USAGE DATA.` child = MintingScript arity per Phase 8
  HTML:88 (read: `MintingScript = Constr 0 [CurrencySymbol]`),
  `plutus_v3.ml:62` (`minting_tag = 0 (* Constr 0 [CurrencySymbol] *)`, read)
  and LD-C3's arity/ordered-children rules (extracted) ✓. Ordered children
  only, no FIELD-INDEX mixing ✓ (LD-C3: "either ordered children or explicit
  FIELD-INDEX clauses, never both").
- `03 TX-INPUT USAGE DATA OCCURS DYNAMIC.` (cab:65) — composition of LOCK-
  sanctioned OCCURS DYNAMIC (LOCK:20-22) and opaque USAGE DATA (LOCK FILLER
  lines); LD-C3: "On a LINKAGE item, OCCURS DYNAMIC consumes one parent field,
  requires a Plutus list, and applies the item's picture and usage to every
  element… accepts zero elements" (extracted). Verbatim combination
  unexercised — sanctioned-by-composition, flagged (LIMITATIONS uncertainty 2) ✓.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (cab:71) —
  `map_of_clause: MAP_OF map_type TO map_type`, `map_type: BYTESTRING |
  INTEGER | DATA` (parser.mly:463-470, read); data-description clause order
  (usage → occurs → map_of, parser.mly:450-459, read) matches the artifact ✓.
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (cab:92) = LOCK:45 / CBL-06 ✓;
  paragraph `VALIDATE-NFT-MINT` (cab:93) = FC04:47 name, verb-noun, CBL-20 ✓.
- `ADD 1 TO …`, `IF … IS NOT EQUAL TO …`, `IF … IS LESS THAN 1`, `END-IF` —
  CBL-13 word relationals ✓ (FC04:52,61,67 attest `IS NOT EQUAL TO 1`;
  CBL-13 DO attests `IS LESS THAN`). Four `REJECT BECAUSE "<literal>"` with
  distinct reasons + `ACCEPT.` last — CBL-07 ✓.
- `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF
  CURRENT-POLICY-ID.` (cab:115-117) — grammar `inspect_for: ANY ASSET OF
  id = IDENTIFIER` (parser.mly:1848, read); FC04:58-60 idiom (read) ✓.
  Lowering `InspectAnyAsset` (transform_validate.ml:1255-1259, read):
  "Extract mint Value from txInfo (field 4)… For matching policies, count
  inner map entries" — the MAP-OF target is not consulted, exactly as the new
  LIMITATIONS bullet states ✓.
- `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO.` (cab:137-138) —
  FC04:50-51 idiom ✓; `with_iter_list` (transform_v3_helpers.ml:486-500,
  read): FIELD-INDEX else `lookup_var` fallback — genuinely pending-route,
  honestly flagged (LIMITATIONS bullet 3); LD-C3's no-FIELD-INDEX-in-tagged-
  group rule leaves no locked-surface workaround ✓.
- `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID x"" RETURNING
  WS-MINT-QTY.` (cab:127-128) — spelling registered in the V3 ScriptContext
  probe table (transform.ml:3565-3568, read); implementation expects exactly
  `[policy_op; name_op]` + RETURNING (transform.ml:2676-2688, read);
  `call_using_clause: USING params = nonempty_list(operand)` (parser.mly:2058-2059,
  read); multi-param space-separated USING attested
  (`test/contracts/blaster_cert_data_field_tag_accepts_theorem_test.cabol:23`
  `USING CURRENT-CERTIFICATE 0`, read). CBL-25/LD-C4 ✓. Uniqueness flag
  verified: `grep -rn "value-of-mint-asset" examples/corpus-idiomatic
  examples/family/contracts --include='*.cabol' | grep -v CU-201` → empty.
- `x""` zero-length hex literal — lexer rule `['x' 'X'] '"'` listed before the
  identifier rule (lexer.mll:210-215, read); `hex_to_byte_string` requires even
  length, 0 is even → empty bytestring (lexer.mll:73-95, read); `x"…"` form
  attested FC05:41-42 (read) ✓.
- A7 ✓ — single self-contained file, no COPY/imports/embedded UPLC (CBL-24);
  Helios spellings only inside col-7 banner/step comments (FC05:6-32 long-form
  banner precedent).

## 3. Class 1 — Fidelity (blocking): **PASS**

Re-audited against the pinned source (read in full; hash verified). The revise
touched only line 100's spelling — iteration semantics unchanged — so the
round-1 trace holds on the revised bytes; every load-bearing claim re-verified
by me this round:

| Source (nft.hl) | Artifact | Verified evidence |
|---|---|---|
| `minting nft` (:1) | purpose minting: `MINTING-POLICY-OF` (cab:17), `MINTING-INFO … TAG 0` (cab:89), banner (cab:8); never swapped (A9) | FC04:5; LD-C3; plutus_v3.ml:62 |
| `mph = ctx.get_current_minting_policy_hash()` (:15) | `CURRENT-POLICY-ID` (cab:102,117,127) | transform.ml:4809-4833 read: Minting branch validates Constr `minting_tag`, binds `TLet ("CURRENT-POLICY-ID", v3_mint_currency_roundtrip, body)` |
| `TN = ""` / `TN.encode_utf8()` (:11,19) | `x""` operand (cab:127), exact empty bytes, not space-padded; rationale in-banner (cab:124-126) + LIMITATIONS | lexer.mll:73-95, 210-215 read |
| `value_minted == Value::new(tt_assetclass, 1)` (:17-23) | guards 1-4 (cab:95-131): one top-level entry; that entry = current policy (excludes foreign policies **and lovelace** — the empty currency symbol ≠ a 28-byte policy hash, so a lovelace entry increments WS-FOREIGN-COUNT → REJECT); one distinct token name; `""`-quantity exactly 1 | equivalence rests on `value_of_mint_asset` semantics read at transform.ml:2672-2688: "Returns the integer mint quantity (negative for burns) **or 0 when absent**" — a non-`""` single name reads 0 ≠ 1 → REJECT; burns negative; `WS-MINT-QTY PIC S9(18) USAGE COMP-5` (cab:58) signed, −1 representable/rejected; empty mint fails guard 1 |
| `tx.inputs.any(input.output_id == outputId)` (:24-27) | `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` + `IS LESS THAN 1 → REJECT` (cab:137-141) = ≥1, faithful to `.any`; deliberately not FC04:52's exactly-once strengthening | FC04 read; grammar read |
| `TX_ID = #abc123`, `TX_IDX = 0` (:7-10) | `UTXO-REFERENCE "abc123#0"` (cab:48-49), bytes verbatim (3 bytes AB C1 23), placeholder preserved not padded | `bind_utxo_reference` (transform.ml:4354-4384) + `hex_to_bytes` (4330-4348) read: splits `hash#index`, any even-length hex, builds `Constr 0 [B hash, I idx]` = TxOutRef |
| `enum Redeemer { Init }`, ignored by `main(_,…)` (:3-5,13) | opaque `02 REDEEMER USAGE DATA.` (cab:83), no branch — source has none; recorded banner (cab:37-39) + LIMITATIONS | source read |
| `&&` (:23-27) | four sequential REJECT guards, `ACCEPT.` last (cab:143) | CBL-07 |
| `.trace("NFT1: ")/.trace("NFT2: ")` (:23,25) | dropped — diagnostics, no policy effect; both comparisons preserved as distinct-reason guards; recorded | LIMITATIONS bullet 5 (read) |

No policy-bearing literal, branch, operator or state transition missing,
altered or inverted; nothing silent.

## 4. Class 4 — Honesty (blocking): **PASS**

Every re-testable LIMITATIONS (cabol) claim audited against reality this round:

- `parser.mly:164-166` default Spending, MINTING-POLICY-OF does not set
  purpose → **exact** (read: `| None -> Spending (* Default to spending
  validator *)`; `minting_policy` a separate field).
- `transform_v3_helpers.ml:492-500` FIELD-INDEX-else-lookup_var → **exact**
  (read).
- `transform.ml:3568` spelling table; `4810-4830` MintingScript/CURRENT-POLICY-ID;
  `transform_validate.ml:1255-1259` InspectAnyAsset "field 4 / counts inner
  map entries" → **all exact** (read).
- "LOCK itself fails parse, Unknown keyword '0' at 10:36" → **reproduced by me**
  (§6 control run).
- FC05 `tx-valid-from` sibling probe (FC05:70) → **exact** (read at FC05:70).
- "no FC canonical example or prior campaign artifact exercises
  value-of-mint-asset" → **verified by my grep** (§2).
- Uncertainty (2) OCCURS-DYNAMIC-combination and (5) no-parser-run claims →
  consistent with LOCK/LD-C3 text I extracted and with the controller-run
  VERIFICATION.md matching my reproduction.
- Corrected item (3): sub-claims all true — CU-084 first added in `be17e1b92`
  (`git log --diff-filter=A`, my run); at those bytes :92 left loop vars
  undeclared (`git show be17e1b92:… | grep`, my run — declarations absent);
  `transform_perform.ml:540-581` does install the bindings (read). The
  inaccurate "reviewed-accepted" phrase is gone.
- x""/PIC X space-padding rationale → sound (COBOL PIC X space-pads; the
  bytestring route avoids it).
- LIMITATIONS diff (be17e1b92→2a316f449, my run): cabol section only gained
  the F-4 bullet and the two prescribed corrections — **no limitation deleted
  or weakened**. (Pascard-section edits in the same file belong to the
  parallel pascard dossier — R2-O5.)
- Lane declared it ran no parser/build (L-4); no fake verification data
  anywhere; the regenerated VERIFICATION.md matches my independent run.

## 5. Class 5 — License / provenance (blocking): **PASS**

- Banner (cab:1-12) carries every A1 field, each re-checked: unit-id
  CU-201-nft-mint ✓; corpus-row CC-0201 ✓ (manifest row read: "NFT mint",
  Helios, "NFT minting", `lley154/helios-examples`); source-commit
  `186166e1a8dff66b1ddc6a064bc28f322e57150d` ✓ (pinned checkout dir
  `186166e1a8df`); source-path `nft/contracts/nft.hl` ✓; source-sha256
  `aeb154b9…` ✓ (my shasum of the pinned file); license MIT ✓ (LICENSE read:
  "MIT License / Copyright (c) 2023 Context Solutions Inc." — A8 clean);
  purpose minting ✓; base-commit `2c2700dcc…` ✓ (git cat-file); date
  2026-09-22 ✓; lane `pilot-cc-0201-cabol` ✓; reviewer `queued` — unchanged,
  correct under round-1 correction 1's "no other artifact change permitted";
  controller-owned at integration (R2-O2, with round-1's F-6 banner-placement
  observation still standing as a campaign-wide convention question).
- SOURCE.md byte-identical to round 1 (hash match) — provenance claims
  unchanged and true.

## 6. Class 6 — Parse evidence (blocking): **PASS** (reproduced exactly)

My reproduction of the ask's exact command, run from
`/Users/angerman/Projects/zw3rk/cabol` on 2026-09-23:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol:63:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol:63:36: Syntax error

  63 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

First diagnostic line **byte-identical** to the ask's recorded mechanical
state and to VERIFICATION.md's cabol entry (regenerated 2026-09-23: exit 1,
`parse-rejected-route-prelock`, same diagnostic plus flattened context) (A5 ✓).

Control runs (mine):

```
$ _build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol
…:10:36: …:10:36: Syntax error / Error: Unknown keyword '0'   EXIT=1
$ _build/install/default/bin/cabol parse examples/complex/conway_treasury_propose.cabol
Successfully parsed: …  EXIT=0
```

The rejection point (cab:63) is the artifact's first locked form and fails
exactly as LOCK's identical line does — sanctioned-form rejection (rubric
§5(a)+(b) both satisfied now that F-1 is gone). The conway exit 0 proves the
corrected `IN <map-name>` spelling passes today's route.

- **R2-O4 (stale-executable observation, not scored):** installed binary
  `_build/install/default/bin/cabol` → `_build/default/src/cabol.exe`, mtime
  Sep 14 08:54 — predates parser commit `76ceb999c` (Sep 14 09:59, semantic-
  error path, not the menhir syntax-error path exercised here) and the pin's
  commit date (Sep 18). `git log 2c2700dcc..HEAD -- src/parser src/cps
  src/common` → **empty** (my run): no frontend change after the pin. Building
  forbidden (ask law), so the gate ran on the installed binary exactly as the
  ask's command specifies; the diagnostic matches the style guide's
  2026-09-22 dune-exec runs, VERIFICATION.md, and round-1's reproduction.

## 7. Class 3 — Idiomaticity (quality): **good**

Unchanged from round 1's assessment except that the sole bundled rewrite is
now landed: cab:100 reads exactly like the live exemplar (conway:117) and the
`transform_perform.ml` diagnostic's sanctioned spelling. The artifact tracks
FC04 (same use case): same paragraph name, numbered policy-step comments
(CBL-23), guard→REJECT-BECAUSE→ACCEPT flow (CBL-07), `WS-` scratch naming
(CBL-21), counter PICs `9(2) VALUE 0` per FC03 pattern as quoted in CBL-21,
signed `S9(18) USAGE COMP-5` quantity per CBL-22. Locked-linkage Constr-shape
narration follows LOCK. Remaining round-1 minor notes stand as benign
(MINT-TOKENS bound-but-unused — the two-var form requires it; all-caps REJECT
literals attested at LOCK:54).

## 8. Non-blocking observations (no correction demanded — final round)

- **R2-O1:** correction 2's "new artifact sha256" is not literally a field in
  the regenerated VERIFICATION.md (unit-wide five-language format has no sha
  field; adding one cabol-only would break format parity). The sha256 is the
  campaign-side recorded pin (ask), verified by me against the working-tree
  bytes. Differently-but-equivalently applied; substance (post-fix re-run
  evidence) present and exact.
- **R2-O2:** banner `reviewer: queued` persists — round-1 correction 1 forbade
  any other artifact change; reviewer-id update is controller-owned at
  integration, alongside round-1's F-6 banner-placement convention question.
- **R2-O3:** LIMITATIONS cabol item (3) phrases CU-084's review as "runs
  concurrently in reviews/pilot-r1" and cites CU-084:92 — the wording is
  verbatim what round-1 correction 3 dictated; by the revise commit
  (`2a316f449`, after `50f071f9d`) the pilot-r1 verdicts were integrated, and
  CU-084's own revise moved its PERFORM VARYING to :98. Substance remains
  accurate (no accepted CU-084 verdict existed at authoring; the :92 cite is
  correct for the authoring bytes, which I verified). Currency nit only; no
  action required for this artifact.
- **R2-O4:** stale-executable window (§6) — recorded, not scored.
- **R2-O5:** LIMITATIONS pascard-section edits in the same diff (whole-mint-
  scope bullet; CU-084 precedent re-phrasing) belong to the parallel pascard
  re-review, outside this dossier's scope; cabol-section integrity verified
  independently (§4).

## 9. Checks run (all executed by me during this review, 2026-09-23)

1. `shasum -a 256` on: revised artifact (matches ask pin `5f00a715…`);
   `be17e1b92` artifact bytes via `git show | shasum` (matches round-1 pin
   `fb16d639…`); nft.hl, LICENSE, LOCK, Phase 8 HTML, sections/cabol.md,
   REVIEW-RUBRIC.md (all match round-1 pins); SOURCE/LIMITATIONS/VERIFICATION
   (SOURCE unchanged; other two recorded).
2. `git diff be17e1b92 2a316f449 -- <artifact>` → single-line F-1 correction;
   same for LIMITATIONS.md (cabol corrections exactly as prescribed) and
   VERIFICATION.md (regeneration diff).
3. Parse gate (ask's exact command) on revised artifact → exit 1, 63:36
   Syntax error, byte-identical first diagnostic (§6).
4. Control: parse LOCK → exit 1 at 10:36 `Unknown keyword '0'`; parse
   `examples/complex/conway_treasury_propose.cabol` → exit 0 (corrected
   spelling sanctioned by live route).
5. Full reads: nft.hl (28 lines), revised artifact (145 lines), LOCK, FC04
   ref.cabol, FC05 ref.cabol excerpts (:38-45, :68-72), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md,
   round-1 REVIEW.md + SHA256SUMS.
6. Code reads (sed/grep, exact lines): parser.mly:160-170, 305-315, 450-475,
   90, 91, 1690-1705, 1846-1848, 2044-2065, 2164; lexer.mll:70-95, 208-218,
   329, 425-432; transform_perform.ml:535-585; transform.ml:2665-2695,
   3560-3575, 4205-4220, 4325-4390, 4805-4835; transform_v3_helpers.ml:480-505;
   transform_validate.ml:1250-1265; plutus_v3.ml:55-70.
7. LD-C3 acceptance_rule extracted in full from
   `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
   (read-only, python json walk); Phase 8 HTML :80-100 read (MintingScript
   wire fact at :88).
8. Greps: `IN MAP` in artifact → empty; bare-MAP `%token` count → 0;
   `git log -S 'IN MAP' -- src/parser/parser.mly` → empty;
   `value-of-mint-asset` across corpus-idiomatic + FC set → only CU-201;
   `USING CURRENT-CERTIFICATE 0` attestation → blaster test :23.
9. CU-084 cross-checks: `git log --diff-filter=A` → added in `be17e1b92`;
   `git show be17e1b92:<CU-084> | sed -n '92p'` + grep → undeclared loop vars
   at :92 (authoring bytes); current :98 declared-variant noted.
10. Mechanical layout: awk column scans (Area A/B, col-7, tabs) → clean;
    `wc -l` → 145 (line numbering preserved).
11. Corpus-side: LICENSE head (MIT, Context Solutions Inc.);
    `manifest/contract-source-map.jsonl` CC-0201 row (grep, read).
12. Git state: `git cat-file -t` + `git log -1` on base pin;
    `git log 2c2700dcc..HEAD -- src/parser src/cps src/common` → empty;
    `git log --format=… -- src/parser` timeline vs exe mtime (`ls -la`);
    `git status --short` on unit dir → clean.

## 10. What I did NOT check

- **No builds** (ask law: never dune build/make) — the gate ran on the
  pre-existing installed binary (R2-O4 records its provenance window).
- **No execution/compilation** of the artifact or any corpus code (forbidden
  and impossible pre-lock): post-lock transform semantics (MAP-OF key vs
  CURRENT-POLICY-ID Data-lift comparison, InspectIdentifier lowering on the
  OCCURS-DYNAMIC TX-INPUT group, compile-time decode of the 3-byte UTXO
  placeholder) remain code-read assessments, honestly flagged as pending-route
  by the lane.
- **No campaign ledger reads/writes** (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl untouched); the recorded
  sha256/mechanical state came from the ask itself and was verified against
  the bytes/route. `phase8-action-ledger.json` was read read-only as a style
  authority (round-1 precedent), never written.
- No writes outside this dossier directory (REVIEW.md + SHA256SUMS only).
- The translator's self-report was not sought (bias control); sibling-language
  artifacts of CU-201 (.abas/.clog/.karda/.pascard) were not reviewed here —
  separate dossiers (their VERIFICATION.md entries were read only as unit-doc
  context; R2-O5).
- Stdin/probe parse experiments not attempted (round-1 showed the CLI rejects
  /dev/stdin; write law forbids probe files) — unnecessary: conway exit 0 plus
  the grammar rule are conclusive for the corrected form.

## 11. Score summary

| Class | Score | Blocking findings |
|---|---|---|
| 1 Fidelity | **PASS** | — |
| 2 Surface legality | **PASS** | — (round-1 F-1 verified removed) |
| 3 Idiomaticity | **good** | — |
| 4 Honesty | **PASS** | — (R2-O3 currency nit only) |
| 5 License/provenance | **PASS** | — (R2-O2 note) |
| 6 Parse evidence | **PASS** (reproduced byte-identical) | — (R2-O1, R2-O4 notes) |
| **A6** | **true** | §5(a) ✓ every form sanctioned (F-1 gone); §5(b) ✓ reproduced + logged |
| **Verdict** | **ACCEPT** — coverage **accepted-pending-route** | final round; nothing outstanding |
