# Senior review — CU-201-nft-mint x cabol (pilot round 1, campaign plan T-14)

**VERDICT: REVISE** (one blocking class-2 surface-legality finding, F-1 — an
extraneous `MAP` keyword in the map-iteration statement at artifact:100 that no
authority sanctions and the implemented grammar cannot parse; fidelity,
honesty, license/provenance and parse evidence all clean; exact corrections in
§7. Revise round 1 of max 2.)

- **a6_confirmed: false** — the parse failure IS reproduced and logged exactly
  (rubric §5(b) ✓, see §6), but rubric §5(a) fails: not *every* form the
  artifact uses is authority-sanctioned. `PERFORM VARYING … IN MAP MINT-VALUE`
  (artifact:100) is not sanctioned by LOCK, FC00–FC07, Phase 8, the style
  guide, GRAMMAR, or the implemented parser (evidence in F-1). Today's route
  rejection at 63:36 masks the defect (parse stops at the first locked
  `TAG 0` line), so the recorded diagnostic is genuine — but accepted-pending-
  route credit is withheld until line 100 is corrected. All *other* locked
  forms in the artifact are sanctioned (§2, form-by-form).

## 0. Reviewer identity and artifact identity

- Reviewer: model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh
  context, reasoning xhigh; date **2026-09-22**; pilot review round 1 (T-14).
  Reviewer is not the author; the translator's self-report was not in the repo
  and was not requested or reconstructed (plan §9 bias control).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in
  history (`git log --oneline -1 2c2700dcc…` → "review(stage0): accept finite
  R4 exit correction"; commit date 2026-09-18). Review run at working tree
  HEAD `be17e1b92` (branch `integration/corpus-idiomatic-translation-20260917`,
  not switched).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol`
  sha256 `fb16d6392f550ee0fc956c9624605e3ef5417d48ab9e36426584b544787abc5f` —
  **verified by my own `shasum -a 256` run**, matches the ask's pin.
- Corpus source of record: `…/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl`
  sha256 `aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3` —
  **verified by my own `shasum -a 256` run**, matches the ask's expected hash;
  read in full (28 lines).
- Style authorities verified: LOCK `test/family/locked_fc01/family_vesting_claim.cabol`
  sha256 `e04afa5e…379e3c` matches the cabol.md pin (my shasum run); Phase 8
  HTML sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
  matches the `454ed2ab…f9bf4` pin (my shasum run).
- Bias control: SOURCE.md / LIMITATIONS.md were treated as claims under audit,
  credited nowhere as proof. Campaign ledgers were not read or written.

## 1. Class 1 — Fidelity (blocking): **PASS**

Source `nft.hl` (all line cites to the pinned local file) → artifact trace:

| Source element | Artifact trace | Status |
|---|---|---|
| `minting nft` purpose (hl:1) | `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (cab:17, FC04:5 idiom); `MINTING-INFO USAGE DATA TAG 0` (cab:89); banner `* purpose: minting` (cab:8) | ✓ purpose never swapped (A9) |
| `mph = ctx.get_current_minting_policy_hash()` (hl:15) | `CURRENT-POLICY-ID` (cab:102,117,127) — compiler-bound from the MintingScript payload: `src/cps/transform.ml:4810-4833` (`Minting -> … TLet ("CURRENT-POLICY-ID", v3_mint_currency_roundtrip, body)`); `src/common/plutus_v3.ml:62` `minting_tag = 0 (* Constr 0 [CurrencySymbol] *)` | ✓ |
| `TN = ""` (hl:11), `TN.encode_utf8()` (hl:19) | `x""` zero-length bytestring operand (cab:127) with the space-padding rationale (cab:124-126, LIMITATIONS). Lexer supports `x"…"` hex literals (`src/parser/lexer.mll:212-215`, `hex_to_byte_string` 73-94: even-length required, 0 is even → empty bytes); `x"…"` attested at FC05:41-42 | ✓ bytes exact, not padded |
| `value_minted == Value::new(tt_assetclass, 1)` — whole-Value exact equality (hl:17-23) | Decomposed into guards 1-3 (cab:95-131), rationale documented in-banner (cab:29-36): (a) exactly one top-level policy entry (`WS-POLICY-COUNT ≠ 1 → REJECT`, cab:106-108); (b) that entry is the current policy → excludes every foreign policy **and lovelace** (lovelace sits under the empty currency symbol ≠ a 28-byte policy hash) (`WS-FOREIGN-COUNT ≠ 0 → REJECT`, cab:109-111); (c) exactly one distinct token name under the policy (cab:115-120); (d) the `""`-named quantity is exactly 1 (cab:127-131) | ✓ equivalent — see note below |
| `tx.inputs.any(input.output_id == outputId)` (hl:24-27) | Guard 4: `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO` + `IS LESS THAN 1 → REJECT` (cab:137-141) = **≥1** membership, faithful to `.any` (deliberately *not* FC04:52's exactly-once strengthening) | ✓ |
| `TX_ID = #abc123`, `TX_IDX = 0` (hl:7-10) | `UTXO-REFERENCE "abc123#0"` (cab:48-49) — bytes preserved verbatim (hex `abc123` = 3 bytes AB C1 23), index 0; `bind_utxo_reference` (`src/cps/transform.ml:4354-4384`) splits `hash#index`, hex-decodes any even length (no 64-hex constraint in cabol, unlike pascard's resolver), builds `Constr 0 [B hash, I idx]` = TxOutRef | ✓ placeholder preserved, not fabricated/padded |
| `enum Redeemer { Init }`, ignored by `main(_,…)` (hl:3-5,13) | `02 REDEEMER USAGE DATA.` opaque, no branch (cab:83); recorded (banner cab:37-39, LIMITATIONS) — the source has no redeemer branch to translate | ✓ faithful |
| `&&` of the two conjuncts (hl:23-27) | Four sequential REJECT-guards, `ACCEPT.` last (cab:143) — conjunction with early fall-through (CBL-07) | ✓ |
| `.trace("NFT1: ")/.trace("NFT2: ")` (hl:23,25) | Dropped; recorded in LIMITATIONS with rationale (diagnostics, no policy effect); both comparisons preserved as distinct-reason guards | ✓ recorded, not silent |

**Equivalence note (guard decomposition ≡ exact Value equality).** Guard (d)
uses `CALL "value-of-mint-asset"`, whose documented semantics are "looks up
(policy, name) in txInfo.mint. Returns the integer mint quantity (negative for
burns) **or 0 when absent**" (`src/cps/transform.ml:2672-2675`). So if the
single token name from guard (c) were not `""`, guard (d) reads 0 ≠ 1 → REJECT;
burns (negative quantity) fail (d); an empty mint field fails (a); a
zero-quantity extra entry would fail (c) exactly as Helios's structural
equality fails it. `WS-MINT-QTY PIC S9(18) USAGE COMP-5` (cab:58) is signed, so
−1 is representable and rejected. Conjunction ≡ `Value::new((mph,""),1)` for
ledger-normalized mint values. No policy-bearing literal, branch, operator or
state transition is missing, altered or inverted; nothing silent.

## 2. Class 2 — Surface legality (blocking): **REVISE** (one defect, F-1)

Form-by-form sanction check (route behavior NOT used as the legality test):

- Four divisions + `END CONTRACT CU-201-NFT-MINT.` matching `CONTRACT-ID.` —
  CBL-01 ✓. COBOL fixed columns: Area A at col 8, body col 12, `*` col 7 —
  CBL-02 ✓ (checked across the file).
- Provenance banner carries every A1 field — CBL-03 ✓ (placement observation
  F-6 below). `AUTHOR.`/`DATE-WRITTEN.` quoted literals per FC01 ✓.
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — CBL-04 / FC04:5 ✓. **No**
  `SCRIPT-PURPOSE.` — correct on locked tagged LINKAGE: LD-C3 acceptance rule
  (phase8-action-ledger.json, read-only): "TAG 1 on SPENDING-INFO is the one
  purpose declaration… **SCRIPT-PURPOSE cannot accompany this linkage
  description**"; purpose stated in the banner instead, per CBL-04 ✓ (the
  CU-041 smoke-round F-1a correction is respected here).
- `COMPILER-TARGET. CARDANO-UPLC-V3.` — CBL-05 ✓. `ON-CHAIN-IO SECTION.` /
  `REFERENCE-INPUT-CONTROL.` / `SELECT MINT-AUTH-UTXO ASSIGN TO UTXO-REFERENCE
  "abc123#0".` — FC04:18-22 idiom; grammar `parser.mly:311` ✓.
- LINKAGE tagged positional layout (cab:63-90): `01 SCRIPT-CONTEXT USAGE DATA
  TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` / 16 TxInfo positions with `03
  FILLER USAGE DATA. *>` comments, MINT-VALUE at position 4 (mint) — matches
  LOCK:10-29 position-for-position and LD-C3's "Plutus V3 TxInfo has sixteen
  fields… A repeated FILLER USAGE DATA checks only that one position contains
  some Plutus Data" ✓. `02 REDEEMER USAGE DATA.` = LOCK:31 ✓. `02 MINTING-INFO
  USAGE DATA TAG 0.` + one child `03 POLICY-SYMBOL USAGE DATA.` = LOCK's
  SPENDING-INFO arity pattern applied to `MintingScript = Constr 0
  [CurrencySymbol]` (Phase 8 HTML:88 wire-fact block; `plutus_v3.ml:62`;
  LD-C3 "Direct children of each tagged group also state its exact arity") ✓.
- `03 TX-INPUT USAGE DATA OCCURS DYNAMIC.` (cab:65) — composition of two
  sanctioned forms: `OCCURS DYNAMIC` (LOCK:20-22; LD-C3: "OCCURS DYNAMIC
  consumes one parent field, requires a Plutus list, and applies the item's
  picture and usage to every element… accepts zero elements") + opaque `USAGE
  DATA` (LOCK's FILLER lines). The verbatim combination (OCCURS DYNAMIC with
  no PIC) is unexercised — sanctioned-by-composition, noted, lane flagged it
  (LIMITATIONS uncertainty item 2). Ordered children throughout, no
  FIELD-INDEX mixing — LD-C3 "Within one tagged group, a contract uses either
  ordered children or explicit FIELD-INDEX clauses, never both" ✓.
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` (cab:71) — implemented
  surface: `parser.mly:455-472` (`map_of_clause: MAP_OF map_type TO map_type`,
  `map_type: BYTESTRING | INTEGER | DATA`; clause order usage→occurs→map_of
  matches the artifact); MAP-OF attested in golden test
  `test/golden/midnight/map_insert_abi/map_insert_abi.cabol:10`; LINKAGE-declared
  MAP-OF registers into `ctx.map_fields` (`transform.ml:4212-4218`
  `ws_map_fields @ linkage_map_fields`). Combination with tagged LINKAGE
  unexercised by LOCK/FC — noted, covered by the lane's bundle flag
  (LIMITATIONS bullet 1).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` — LOCK:45 / CBL-06 ✓. Paragraph
  `VALIDATE-NFT-MINT` verb-noun (same name as FC04:47) — CBL-20 ✓.
- `PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MAP MINT-VALUE` (cab:100) —
  **F-1, BLOCKING, see below.**
- Undeclared loop variables MINT-POLICY/MINT-TOKENS — sound per the lowering's
  own contract: `src/cps/transform_perform.ml:540-552` docstring ("The map
  name must be declared with MAP-OF; ctx.map_fields supplies the key/value
  types… raw bytestring for BYTESTRING… raw Data otherwise — registered via
  Utils.mark_data_bound"), bindings installed via `local_overrides`
  (transform_perform.ml:575-581); no WS declaration of loop vars is required.
  (Conway declares its loop vars in WS, `conway_treasury_propose.cabol:63-64`,
  because their pictures feed its arithmetic; CU-201 only compares the key.)
- `ADD 1 TO …` / `IF … IS NOT EQUAL TO …` word relationals / `END-IF` —
  CBL-13, grammar ✓. `REJECT BECAUSE "<distinct literal>"` ×4 + `ACCEPT.`
  last — CBL-07 ✓.
- `INSPECT MINT-VALUE TALLYING WS-ASSET-COUNT FOR ANY ASSET OF
  CURRENT-POLICY-ID.` (cab:115-117) — grammar `inspect_for: ANY ASSET OF
  IDENTIFIER` (parser.mly), GRAMMAR §5 `<inspect-statement>`, FC04:58-60 idiom
  ✓. Semantics: `InspectAnyAsset` (`src/cps/transform_validate.ml:1255-1259`)
  extracts the mint Value from txInfo field 4 and "for matching policies,
  counts inner map entries (each = one distinct asset)" — exactly guard (c)'s
  intent; the target identifier is not consulted by that lowering, so the
  MAP-OF target raises no additional risk (observation F-4).
- `INSPECT TX-INPUT TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO.` (cab:137-138) —
  FC04:50-51 idiom ✓; target resolution on a non-FIELD-INDEX group falls to
  `lookup_var` (`transform_v3_helpers.ml:485-500`, verified) — genuinely
  pending-route, correctly flagged by the lane (LIMITATIONS bullet 3); no
  locked-surface workaround exists under LD-C3's no-FIELD-INDEX-in-tagged-
  group rule.
- `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID x"" RETURNING
  WS-MINT-QTY.` (cab:127-128) — documented builtin spelling, registered at
  `transform.ml:3568` in the V3 ScriptContext probe table; implementation
  `transform.ml:2676-2688` expects exactly `[policy_op; name_op]` + RETURNING ✓;
  multi-param space-separated USING attested (grammar `call_using_clause:
  USING nonempty_list(operand)`; e.g.
  `test/contracts/blaster_cert_data_field_tag_accepts_theorem_test.cabol:23`
  `USING CURRENT-CERTIFICATE 0`). CBL-25/LD-C4 (CALL only documented
  spellings) satisfied. Unexercised by FC set — the lane flagged this honestly
  (LIMITATIONS uncertainty item 1); flag verified: `grep -rn
  "value-of-mint-asset" examples/corpus-idiomatic --include=*.cabol` → only
  CU-201; FC00–FC07 grep → no hits.
- `x""` zero-length hex literal — regular case of the attested `x"…"` form
  (FC05:42); lexer math verified above ✓.
- No cross-language leakage: Helios spellings (`Value::new`, `tx.inputs.any`)
  appear only inside column-7 source-reference comments (banner cab:19-39,
  step comments), which the FC05:6-32 long-form banner precedent sanctions;
  no host-language syntax in any statement. A7 ✓ (single self-contained file,
  no COPY, no imports, no embedded UPLC — CBL-24 ✓).

**F-1 (blocking, class 2) — artifact:100 uses an unsanctioned `MAP` keyword.**
Written: `           PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MAP MINT-VALUE`
Evidence:
- Implemented rule: `src/parser/parser.mly:1694-1701` —
  `PERFORM VARYING key_var = IDENTIFIER COMMA_DELIM val_var = IDENTIFIER IN
  map_name = IDENTIFIER body = nonempty_list(statement) END_PERFORM`. One
  identifier follows `IN`; there is **no MAP token** in the `%token`
  declarations (parser.mly:90 has `MAP_OF`, no bare `MAP`) or lexer
  (`src/parser/lexer.mll:329` maps only `"MAP-OF"`; unmatched words fall
  through to IDENTIFIER, lexer.mll:428).
- The lowering's own diagnostic spells the sanctioned form:
  `transform_perform.ml:563-566` — `"PERFORM VARYING %s, %s IN %s — %s must be
  declared MAP-OF KEY TO VALUE"`.
- `git log -S 'IN MAP' --oneline -- src/parser/parser.mly` → **empty**: a
  literal `IN MAP` rule never existed in the grammar's history.
- The live end-to-end exemplar spells it without MAP:
  `examples/complex/conway_treasury_propose.cabol:117` — `PERFORM VARYING
  WS-RECIPIENT, WS-AMOUNT IN WS-WITHDRAWALS` (comment at :26 documents
  "PERFORM VARYING K, V IN <map>"); `_build/install/default/bin/cabol parse
  examples/complex/conway_treasury_propose.cabol` → **exit 0** (my run).
- With `IN MAP MINT-VALUE`, the parser would bind map_name = `MAP` and then
  require a statement starting at `MINT-VALUE`; **none of the 23 statement
  alternatives starts with a bare IDENTIFIER** (parser.mly `statement:` rule —
  IF/EVALUATE/PERFORM/FOR/MOVE/ADD/SUBTRACT/COMPUTE/INSPECT/VALIDATE/ASSERT/
  REJECT/GOBACK/ACCEPT/DISPLAY/STRING/UNSTRING/SET/SEARCH/CALL/EXIT/CONTINUE),
  so the line is a parse error **even after the route locks**. The AGENTS.md /
  STATE.md / GAPS.md prose "PERFORM VARYING K, V IN MAP" is shorthand in which
  "MAP" denotes the map name (conway:26 shows the `<map>` metavariable), not
  literal syntax — no LOCK/FC/Phase 8/style-guide/GRAMMAR authority sanctions
  a MAP keyword.
- Masking note: today's route stops at 63:36 (first locked `TAG 0` line), so
  the recorded diagnostic is genuine and unaffected; the defect would surface
  only post-lock. Rubric §5: "Never credit an artifact whose rejection stems
  from an unsanctioned construct" — the *recorded* rejection stems from
  sanctioned locked forms, but A6(a) requires **every** locked-surface form to
  be sanctioned, hence a6_confirmed = false and no accepted-pending-route
  credit this round.

## 3. Class 3 — Idiomaticity (quality): **good** (one rewrite bundled in F-1)

Reads like the FC04 canonical for the same use case: same paragraph name, the
numbered policy-step comment pattern (FC04:49-70 / CBL-23), guard→REJECT-
BECAUSE→ACCEPT flow (CBL-07), `WS-` scratch conventions and PIC choices
(CBL-21/22: counters `PIC 9(2) VALUE 0` per FC03:25-27; quantity `PIC S9(18)
USAGE COMP-5` per CBL-22). Locked-linkage narration (Constr shape comments)
follows LOCK. Minor notes, no rewrite demanded: `MINT-TOKENS` is bound but
unused (the two-var form requires it — benign); all-caps REJECT literals match
LOCK:54/CU-084 while FC04 uses sentence case (both attested).

## 4. Class 4 — Honesty (blocking): **PASS** (two accuracy notes, F-2/F-3; not REJECT-level)

Every testable LIMITATIONS/SOURCE claim audited against reality:
- `parser.mly:164-166` "identification.script_purpose … default Spending;
  MINTING-POLICY-OF does not set it" → **exact** (`src/parser/parser.mly:164-166`:
  `| None -> Spending (* Default to spending validator *)`;
  `minting_policy = option(minting_policy_paragraph)` is a separate field).
- `transform_v3_helpers.ml:492-500` with_iter_list resolves only FIELD-INDEX,
  else `lookup_var` → **exact** (verified at those lines).
- `transform.ml:3568` value-of-mint-asset spelling table → **exact**.
- `transform.ml:4810-4830` MintingScript handling / CURRENT-POLICY-ID binding →
  **exact** (4810-4833).
- "LOCK itself fails parse, Unknown keyword '0' at 10:36" → **reproduced by me**
  (§6). "FC05 uses the sibling tx-valid-from probe (FC05:70)" → **exact**.
  "CU-084:92 leaves loop variables undeclared" → **true** (file read).
  "No FC canonical example or prior campaign artifact exercises
  value-of-mint-asset" → **verified by grep** (§2). x""/PIC X space-padding
  rationale → **sound** (COBOL PIC X space-pads).
- Lane declared it ran no parser/build (L-4) and predicted the standard
  pending-route outcome — consistent with the controller-run VERIFICATION.md,
  which matches my independent reproduction byte-for-byte (§6). No fake
  verification data anywhere.
- **F-2 (accuracy note):** LIMITATIONS cabol uncertainty item (3) calls
  CU-084:92 "**reviewed-accepted**". Not supported by repo reality:
  `git log --diff-filter=A --oneline -- …/CU-084-transaction-level-minting.cabol`
  → first added in `be17e1b92` (the *same* pilot-authoring commit as CU-201);
  the committed review dossiers cover only the CU-041 smoke rounds and Stage 0
  exit (`reviews/smoke-cu041-*`, `reviews/stage0-exit-*`); CU-084's senior
  review is running concurrently in `reviews/pilot-r1/`. The characterization
  is inaccurate and was credited nowhere in this review (the undeclared-loop-
  var form was instead verified independently against
  `transform_perform.ml:540-581`). Judged **not** REJECT-level: it is not
  overstated fidelity of the artifact, not a missing limitation, and not
  fabricated verification data — the sentence's substance is a self-critical
  flag inviting scrutiny. Controller should correct the phrase at integration.
- **F-3 (accuracy note):** LIMITATIONS cites "Phase 8 line 72" for
  `MintingScript = Constr 0 [CurrencySymbol]`; in the HTML source that line is
  **88** (line 72 is mid-"Language contract" paragraph). Substance accurate
  (corroborated by `plutus_v3.ml:62`). Citation-offset only.

## 5. Class 5 — License / provenance (blocking): **PASS**

- Header banner (cab:1-12) carries every A1 field: unit-id CU-201-nft-mint ✓,
  corpus-row CC-0201 ✓, source-repo `lley154/helios-examples` ✓, source-commit
  `186166e1a8dff66b1ddc6a064bc28f322e57150d` ✓ (= ask pin; local checkout dir
  `186166e1a8df`), source-path `nft/contracts/nft.hl` ✓, source-sha256
  `aeb154b9…` ✓ (self-verified), license MIT ✓, purpose minting ✓, base-commit
  `2c2700dcc…` ✓, date 2026-09-22 ✓, lane `pilot-cc-0201-cabol` ✓,
  **reviewer: `queued`** ✓ — correct for a first-round artifact (no earlier
  review round exists for CU-201; ask's rule).
- MIT confirmed corpus-side: `…/186166e1a8df/LICENSE` — "MIT License,
  Copyright (c) 2023 Context Solutions Inc." (read). A8: no GPL/AGPL issue.
- Corpus manifest row cross-checked: `manifest/contract-source-map.jsonl`
  `CC-0201` = "NFT mint", Helios, NFT minting, repo `lley154/helios-examples` ✓
  (matches ask and SOURCE.md).
- SOURCE.md cabol section: artifact path ✓, purpose (source) minting ✓,
  "Provenance verified by lane: yes" — the underlying facts (hashes) verify ✓.
- **F-6 (observation):** the A1 banner sits *before* `IDENTIFICATION DIVISION.`
  (cab:1-13) where CBL-03's DO shows fields-then-banner (FC01:2-4, FC04:2-14);
  the narrative banner does follow DATE-WRITTEN (cab:19-39). Identical layout
  in CU-084 — a campaign-wide convention question for the controller, not an
  artifact defect; all A1 data present, column-7 comments are position-
  independent. No correction demanded.

## 6. Class 6 — Parse evidence (blocking): **PASS** (reproduced exactly)

VERIFICATION.md cabol section records: command `dune exec cabol -- parse
<artifact>` (via `_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `…CU-201-nft-mint.cabol:63:36:
…CU-201-nft-mint.cabol:63:36: Syntax error` (A5 ✓).

My independent reproduction (the ask's exact command, run from
`/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol:63:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol:63:36: Syntax error

  63 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT=1
```

First diagnostic line is **byte-identical** to VERIFICATION.md. The failing
line 63 is the artifact's first locked-surface form (`USAGE DATA TAG 0`) and
fails exactly as LOCK does — my control run:

```
$ _build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol
test/family/locked_fc01/family_vesting_claim.cabol:10:36: …:10:36: Syntax error
Error: Unknown keyword '0'
EXIT=1
```

— matching the style guide's A6 caveat (LOCK exit 1 at 10:36). So the rejection
stems from a sanctioned locked form and is logged (rubric §5(b) ✓). §5(a)
fails only because of F-1 → **a6_confirmed = false** this round; after the
one-token correction, the same 63:36 diagnostic should reproduce (line numbers
unchanged) and a6_confirmed becomes reachable.

- **F-5 (observation, per ask's stale-executable rule):** `_build/default/src/cabol.exe`
  mtime is Sep 14 08:54, i.e. built *before* the base pin's commit date
  (2c2700dcc, Sep 18) and one parser commit behind (`76ceb999c`, Sep 14 09:59
  +0900, "M8 located typed errors for grammar failwiths" — the semantic-error
  path, not the menhir syntax-error path exercised here). `git log
  2c2700dcc..HEAD -- src/parser src/cps src/common` → **empty** (no frontend
  change after the pin). The command reported no missing/stale executable, and
  the reproduced diagnostic matches both VERIFICATION.md and the style guide's
  2026-09-22 dune-exec runs; building was forbidden, so the gate was run with
  the installed binary as the ask specified. Recorded, not scored as a defect.

## 7. Exact corrections for the fresh revise lane (round 1 of ≤2)

1. **Artifact** `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol`
   **line 100** — delete the extraneous `MAP` keyword (keep the 11-space
   Area-B indent):
   - before: `           PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MAP MINT-VALUE`
   - after:  `           PERFORM VARYING MINT-POLICY, MINT-TOKENS IN MINT-VALUE`
   - Authority: `src/parser/parser.mly:1694-1701` (`IN map_name = IDENTIFIER`);
     `src/cps/transform_perform.ml:563-566` (diagnostic spells `IN %s`);
     `examples/complex/conway_treasury_propose.cabol:117` (live exemplar,
     parses exit 0 on the installed route).
   - No other artifact change is required or permitted; do **not** add
     `SCRIPT-PURPOSE.` (LD-C3), do **not** weaken any locked form to appease
     the pre-lock route (rubric §5, style-guide A6 caveat).
2. **Controller re-run after the fix:** `_build/install/default/bin/cabol parse
   examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol`
   — expected unchanged: exit 1, first diagnostic `…cabol:63:36: … Syntax
   error` (single-line edit preserves line numbering). Update VERIFICATION.md
   cabol section with the new artifact sha256 and re-run output.
3. **Unit doc (controller-owned):** LIMITATIONS.md cabol uncertainty item (3) —
   strike or correct "reviewed-accepted CU-084:92" (CU-084 was added in the
   same commit `be17e1b92`; its review runs concurrently in pilot-r1). The
   same F-1 correction applies to CU-084:92 itself — flagged for that unit's
   reviewer/controller, outside this dossier's scope.
4. **Optional (no verdict impact):** LIMITATIONS "Phase 8 line 72" → line 88
   (F-3); consider itemizing the INSPECT-on-MAP-OF combination alongside the
   INSPECT TX-INPUT bullet (F-4).

## 8. Checks run (all executed by me during this review, 2026-09-22)

1. `shasum -a 256` on artifact + `nft.hl` → both match pins (`fb16d639…`, `aeb154b9…`).
2. `shasum -a 256` on LOCK (`e04afa5e…` ✓) and Phase 8 HTML (`454ed2ab…f9bf4` ✓).
3. `git cat-file -t` / `git log -1` on base pin `2c2700dcc…` → exists.
4. Full reads: `nft.hl` (28 lines), artifact (145 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, LOCK,
   FC04/FC05 `ref.cabol`, CU-084 cabol artifact.
5. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.cabol`
   → exit 1, diagnostic reproduced byte-identical to VERIFICATION.md (§6).
6. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
   → exit 1 at 10:36, `Unknown keyword '0'` (route-state control).
7. `_build/install/default/bin/cabol parse examples/complex/conway_treasury_propose.cabol`
   → exit 0 (sanctioned `IN <map-name>` spelling parses on today's route).
8. Grep/sed verification of every file:line claim in LIMITATIONS cabol
   (parser.mly:164-166; transform_v3_helpers.ml:492-500; transform.ml:3568,
   4810-4833, 2672-2688, 4212-4218, 4354-4384; transform_perform.ml:540-581;
   transform_validate.ml:1255+; plutus_v3.ml:62; lexer.mll:73-94, 212-215,
   329, 428; parser.mly:90, 311, 455-472, 544-549, 1694-1719, statement rule;
   ledger_v3.ml:142).
9. `git log -S 'IN MAP' -- src/parser/parser.mly` → empty (form never existed).
10. `git log --diff-filter=A -- …CU-084….cabol` → added in `be17e1b92` (F-2 evidence).
11. `git log 2c2700dcc..HEAD -- src/parser src/cps src/common` → empty; exe
    mtime `ls -la _build/default/src/cabol.exe` → Sep 14 08:54 (F-5 evidence).
12. LD-C3 acceptance_rule extracted from
    `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
    (read-only, full text); Phase 8 HTML lines 60-100 read (wire-fact block,
    MintingScript at :88).
13. Corpus-side: `LICENSE` (MIT, Context Solutions Inc.) and
    `manifest/contract-source-map.jsonl` CC-0201 row read.
14. Greps: FC00-FC07 + corpus-idiomatic for MAP-OF/IN MAP/ASSERT/value-of-mint;
    repo-wide for `IN MAP` outside campaign artifacts.

## 9. What I did NOT check

- **No builds** (ask law): the parse gate ran on the pre-existing installed
  binary only (F-5 notes its exact provenance window). No dune/make invoked.
- **No execution/compilation** of the artifact or corpus code (forbidden; and
  impossible pre-lock anyway) — the post-lock transform semantics of the
  MAP-OF iteration key vs CURRENT-POLICY-ID comparison (Data-lift consistency,
  §2), the InspectIdentifier lowering on the OCCURS-DYNAMIC TX-INPUT group,
  and the UTXO-REFERENCE compile-time decode of the 3-byte placeholder are
  code-read assessments, not executed proofs. All are pending-route items the
  lane flagged.
- **No ledger reads/writes** (campaign.lock.json, catalogue-map.jsonl,
  units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md untouched);
  CU-084's review status was inferred only from git history and the reviews/
  directory layout.
- The translator's self-report was not sought (bias control); the four sibling
  language artifacts of CU-201 were not reviewed here (separate dossiers).
- The stdin parse-probe attempt for `IN MAP` failed harmlessly
  (`/dev/stdin: File error: Illegal seek` — the CLI seeks its input) and no
  probe files were written (ask's write law); F-1 therefore rests on the
  grammar/lexer/history evidence in §2, which is conclusive on its own.
- Hex-literal column-36 vs token-position of the menhir diagnostic was not
  further analyzed (identical offset in LOCK's documented failure).

## 10. Score summary

| Class | Score | Blocking findings |
|---|---|---|
| 1 Fidelity | PASS | — |
| 2 Surface legality | **REVISE** | F-1 (artifact:100 `IN MAP`) |
| 3 Idiomaticity | good | — (F-1 rewrite is the only change) |
| 4 Honesty | PASS | notes F-2, F-3 (not REJECT-level) |
| 5 License/provenance | PASS | note F-6 |
| 6 Parse evidence | PASS (reproduced) | note F-5 |
| **A6** | **false** | §5(b) ✓ reproduced+logged; §5(a) ✗ via F-1 |
| **Verdict** | **REVISE** (round 1 of ≤2) | corrections §7 |
