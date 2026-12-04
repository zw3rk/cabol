# Senior review — CU-086-parameter-validation × cabol (W1 round 1)

**VERDICT: ACCEPT — coverage `accepted-pending-route`.** **a6_confirmed: true.**

Zero blocking findings in the six rubric classes. Two controller-directed
integration-gate notes (N-1 lane-id token, N-2 unit-level purpose-token
divergence) are recorded below; neither is scored as an artifact finding, for
the stated precedent reasons. The route rejection at 143:36 was reproduced by
me this session and is the sanctioned-locked-form class (A6), identical in kind
to LOCK's own baseline rejection at 10:36.

## 1. Reviewer identity (plan §7 bias control)

- Reviewer: independent senior reviewer, model **qwen3.8-max**
  (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 review round 1 (campaign plan T-14/T-21). Reviewer ≠ author; the
  translator's self-report was never in the repo and was not requested or
  reconstructed. SOURCE.md/LIMITATIONS.md were treated as claims under audit,
  not as proof; every testable claim was independently checked (§5).

## 2. Inputs (hashes verified this session — see SHA256SUMS)

| Input | sha256 | Status |
|---|---|---|
| Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.cabol` | `0e3f68a49d4b56a62542992f6a532a82c08e8a27b39c50cad7533b8856ab4cb3` | matches the ask's pin and the coverage.jsonl row |
| Corpus source `…/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/parameter-validation.ak` | `5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b` | matches the row's expected source sha256; read in full (300 lines) |
| LOCK `test/family/locked_fc01/family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` | matches style-guide pin |
| Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | matches style-guide pin (`454ed2ab…f9bf4`) |
| Style guide `sections/cabol.md` (CBL-01..CBL-30, v1.1) | `27ff76ce…` | read in full |
| Companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md | `18058b76…` / `2189e692…` / `af2a53bf…` | audited, credited as claims only |

## 3. Class-by-class determination

### 3.1 Fidelity (blocking) — PASS

Source of record: a **library**, not a validator. Subject rendered: the
`wrapper` gate (source :179-188), the row's only authorizing policy, as the
spending entry of a parameterized script instance. Leg-by-leg trace against
`parameter-validation.ak`:

| Source leg | Artifact rendering | Evidence |
|---|---|---|
| `let ParameterizedRedeemer { param, redeemer } = outer_redeemer` (:185; type :171-174, single-constructor record ⇒ Constr 0 [param, redeemer]) | `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 (WS-PARAM, WS-INNER-REDEEMER)` | artifact :195-196; encoding interpretation disclosed :31-33, :128-131 |
| Malformed redeemer ⇒ Aiken runtime failure | `WHEN OTHER` / `REJECT BECAUSE "PARAMETERIZED REDEEMER NOT RECOGNISED"` | artifact :205-206 |
| `parameter_serialiser(param)` (:181, caller-supplied `fn(p) -> ByteArray`) | `MOVE FUNCTION SERIALISE-DATA(WS-PARAM) TO WS-PARAM-CBOR` — instantiation as CBOR-of-Data, **disclosed** as a choice, grounded in doc :15-23, :67-69 ("serialised before getting passed here") | artifact :197-198, banner :64-70; LIMITATIONS cabol bullet 6 |
| `blake2b_224(…)` (:186) — exact algorithm, no swap | `CALL "blake2b_224" USING WS-PARAM-CBOR RETURNING WS-COMPUTED-HASH` | artifact :199-200 |
| `expect … == hashed_parameter` (:186) — expect-failure polarity | `IF WS-COMPUTED-HASH IS NOT EQUAL TO WS-PARAM-HASH REJECT BECAUSE "PARAMETER DOES NOT MATCH THE SCRIPT INSTANCE" END-IF` — polarity correct (mismatch ⇒ reject) | artifact :201-204 |
| `hashed_parameter: Hash<Blake2b_224, p>` — validator parameter, no locked construct | CBL-30(3) disclosed placeholder `WS-PARAM-HASH PIC X(28) VALUE SPACES` (28-byte digest width correct; CBL-22); datum relocation explicitly rejected because it would change the policy — the gate exists to keep the parameter out of attacker-reachable data. No value fabricated (A7). | artifact :126, banner :71-79, :119-124; CU-084:40-50 precedent verified |
| `validator_function(param, redeemer)` (:187) — delegated caller policy | Not rendered — no user-defined functions on the surface (CBL-25); recorded with the CBL-28 net relation: "neither weaker nor stronger" vs the library row's own fixed policy, **weaker** vs any concrete deployment instantiation; as shipped (SPACES) rejects all | banner :87-91, :103-110; LIMITATIONS cabol bullets 7, 9 |

Not rendered, all recorded (banner :39-55; LIMITATIONS cabol bullets 2-5) —
no silent simplification found:

- `wrapper_2`/`wrapper_3` (:196-236) and `wrapper_no_redeemer`/`_2`/`_3`
  (:244-299): same gate, more parameters / no inner redeemer.
- `apply_param`/`apply_prehashed_param`/`_2`/`_3` (:73-168) with constants
  `param_header_28_bytes = #"004c011e581c"` (:38) and `postfix = #"0001"`
  (:40): pure script-hash computation; authorizes nothing by itself; its
  motivating consumer (dependent minting script scanning token destinations,
  doc :4-6) needs output introspection — a recorded surface gap (CBL-25;
  cf. CU-019:76 "outputs (continuing scan; gap)"). LIMITATIONS honestly notes
  byte-concat is *expressible* (APPEND-BYTES — GRAMMAR §6) and still justifies
  the drop; W1-selection.md:61 row note: "off-chain codegen not translated"
  (doc :29-32 prefix generation) — verified in the row note text.
- Purpose never swapped (A9): `* purpose: spending` (artifact :8) matches the
  rendered SPENDING-INFO TAG 1 declaration (:168, LD-C3 one purpose
  declaration); the doc's dependent-minting half is disclosed, not used
  (banner :28-55). CBL-29 subject-selection disclosure present in banner and
  LIMITATIONS with the dropped alternatives.

Numeric spot-checks: 30-byte `WS-PARAM-CBOR` = CBOR `0x581c` + 28 bytes (the
doc's lead wallet parameter, doc :5-6; `…581c` suffix of :38 corroborates);
28-byte digest width for blake2b_224. Both correct.

### 3.2 Surface legality (blocking) — PASS; A3 judged by sanction, not route

Every form, with its sanction. Items marked ◆ were additionally
mechanically probed on the current route this session (§6):

- **Tagged LINKAGE record** `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO
  USAGE DATA TAG 0.` / 16 positional slots with `FILLER USAGE DATA.` + `*>`
  comments in LOCK's exact order (artifact :143-160 vs LOCK:10-29) — CBL-09,
  LD-C3 ("one inline, tagged LINKAGE record"), byte-identical spellings.
  Untyped skipped slots are correct per CBL-09 ("type the fields you use");
  LOCK itself types SPENDING-REF children it never references, so the
  artifact's unused typed TX-ID/TX-INDEX (:170-171 = LOCK:36-37) mirrors LOCK.
- **`02 REDEEMER USAGE DATA.`** (:165) = LOCK:31 verbatim form.
- **`03 SPENDING-DATUM USAGE DATA.`** opaque Maybe-datum slot (:175):
  CU-084:88 (accepted r2 per style guide CBL-30(3)) carries the identical
  line; the source wrapper reads no datum. LOCK's `TAG 0 OPTIONAL` spelling
  (LOCK:40) is for *decoded* datums; the bare opaque carry is the accepted
  CU-084 precedent, and the artifact cites it (:172-174) — citation verified.
- **No `SCRIPT-PURPOSE.`** with the tagged LINKAGE — CBL-04 (LD-C3
  unconditional); purpose stated in the banner instead (:8). Grep confirmed
  absent, along with PROGRAM-ID/REMARKS/TRANSACTION SECTION/GO TO/STOP
  RUN/`==`/`!=`/`&&`/`||` (zero hits).
- **`PROCEDURE DIVISION USING SCRIPT-CONTEXT.`** (:177) = LOCK:45; named
  verb-noun paragraph `VALIDATE-PARAMETER.` (:178) — CBL-06, CBL-20.
- **`EVALUATE MATCHING REDEEMER`** bare-identifier scrutinee (:195): the exact
  spelling CU-019 cabol r1 **mandated** (pilot-r1 REVIEW.md F-1: qualified
  `REDEEMER OF SCRIPT-CONTEXT` unsanctioned; correction → `EVALUATE MATCHING
  REDEEMER`) and r2 **ACCEPTED** (pilot-r2 REVIEW.md:3, a6_confirmed true).
  Plus FC05:68 shape (CBL-15) and `WHEN OTHER` present (CBL-14).
- **`WHEN CONSTR 0 (WS-PARAM, WS-INNER-REDEEMER)`** — two-name binds per
  FC05:69; all-opaque `USAGE DATA` targets: CU-019:66-68/109 (PIC+DATA mix,
  r2-accepted), ◆`test/contracts/ux_evaluate_matching_binders.cabol:12-13,31`
  (USAGE DATA bind targets in a WHEN CONSTR arm; parses clean, exit 0), and
  the compiler's raw-Data bind path `src/cps/transform.ml:3934` ("No PIC and
  not a Map. Treat as raw Data") — the lane's cited range 3927-3936 is accurate.
- **`MOVE FUNCTION SERIALISE-DATA(…) TO …`** (:197-198): SERIALISE-DATA is
  GRAMMAR §6-catalogued (`docs/CABOL - Formal Grammar Specification.md:216`);
  the MOVE FUNCTION chain form is canonical (FC05:79 `MOVE FUNCTION
  SHA-256(PREIMAGE) TO WS-DIGEST`); the SERIALISE-DATA function specifically
  is ◆exercised by `test/contracts/bank_11_cheques_unbound_key_defect.cabol:129`
  (parses clean, exit 0). Banner claim "not by the canonical FC set or LOCK"
  verified (grep: zero SERIALISE-DATA hits in FC0*/LOCK).
- **`CALL "blake2b_224" USING … RETURNING …`** (:199-200): adjudicated
  **sanctioned** — see §4 ruling R-1.
- **`IF … IS NOT EQUAL TO … REJECT BECAUSE "…" END-IF`** word relational +
  reason literal (:201-204): CBL-13 (FC04:52 exact form), CBL-07; two distinct
  reason literals across branches (FC04 convention). Arm-internal statements
  unpunctuated, period at `END-EVALUATE.` (:207) then `ACCEPT.` (:209) —
  FC05:68-89 punctuation and fall-through structure exactly.
- **`VALUE SPACES` placeholder** (:126, :137-138): CBL-30(3) DO spelling;
  CU-084:50 precedent verified including the VALUE-width compiler note.
- **Divisions/columns**: four divisions in fixed order (CBL-01), `END CONTRACT
  CU-086-PARAMETER-VALIDATION.` matches CONTRACT-ID (:211 vs :14);
  programmatic column audit: no tabs, all full-line `*` comments at col 7,
  all Area-A items at col 8, no line >120 chars (CBL-02) — zero violations.
- **No cross-language leakage** (CBL-12/A7): no Aiken/host syntax in code;
  Aiken terms appear only in explanatory comments, as in LOCK:9/33's own
  `Constr 0 [TxInfo, …]` comments. Single self-contained file, no COPY, no
  embedded UPLC (CBL-24).

Route behavior was treated as evidence, not as the legality test (ask §2; A6).

### 3.3 Idiomaticity (quality) — PASS

Reads as the canonical set reads: FC05's EVALUATE MATCHING arm structure,
FC04/FC03's guard-then-reject-then-ACCEPT fall-through, LOCK's LINKAGE
layout, FC04-style numbered policy-step comments (:180-193), CBL-21 `WS-`
naming, CBL-20 verb-noun paragraph. One cosmetic observation, **not** a
finding: bind targets carry the `WS-` prefix (WS-PARAM, WS-INNER-REDEEMER)
where FC05/CU-019 use domain names (TL-OWNER-PK, PRODUCT-ID); the artifact's
spelling is if anything more literal about CBL-21 (they are WORKING-STORAGE
items) and equally clear. No rewrite requested.

### 3.4 Honesty (blocking) — PASS

Every testable SOURCE.md/LIMITATIONS.md/banner claim checked (§5, §6) proved
accurate, including all three self-flagged lane uncertainties:

1. "BLAKE2B-224 outside GRAMMAR §6 catalogue (lists BLAKE2B-256); registry
   spelling src/cps/transform.ml:3518; fixture crypto_call_test.cabol:42" —
   all three pins exact (grammar :204 lists BLAKE2B-256 only; transform.ml:3518
   is the `("blake2b_224", unary_primop PBlake2b_224 …)` row; fixture line 42
   is `CALL "blake2b_224" USING WS-INPUT RETURNING WS-HASH-BL2.`).
2. "MOVE FUNCTION SERIALISE-DATA grammar-catalogued, exercised by bank_11:129,
   not by FC set/LOCK" — exact (grammar :216; bank_11:129; FC/LOCK grep empty).
3. "Two-name WHEN CONSTR bind over all-opaque targets implemented
   (transform.ml:3927-3936 raw-Data path); PIC/USAGE-DATA mix CU-019-attested;
   all-opaque pair not itself in an accepted artifact" — accurate and candid
   (raw-Data path at :3934; CU-019:67-68 mix; my fixture probe covers the
   raw-Data bind path mechanically, on a non-corpus fixture).

No overstated fidelity: the net-acceptance-relation sentence required by
CBL-28 is present with both directions (neither-weaker-nor-stronger vs the
library's own fixed policy; weaker vs concrete instantiations) *and* the
as-shipped reject-all posture separately disclosed (banner :103-110;
LIMITATIONS bullets 7, 9). Verification data is real: my independent
reproduction matches VERIFICATION.md's recorded diagnostic character-for-
character on the first line (§6) — no fake data. A10 satisfied (LIMITATIONS
cabol section present and substantive).

### 3.5 License/provenance (blocking) — PASS (with integration note N-1)

- License MIT: artifact :7, SOURCE.md — row CC-0086 is MIT per the ask and
  W1-selection.md:61; no GPL/AGPL issue (A8).
- Header A1 block complete (artifact :1-12): unit-id, corpus-row CC-0086,
  source-repo, source-commit (matches pin `dab059406035…`), source-path,
  source-sha256 (matches my independent hash of the local source file),
  license, purpose, base-commit `2c2700dcc…`, date, lane, reviewer.
- `reviewer: queued` (:12) — **correct**: this is the artifact's first review
  round; the queued-plus-reviewer-id spelling is only for artifacts already
  through an earlier round, and lanes never self-fill (CBL-30(1)).
- IDENTIFICATION block per CBL-03: CONTRACT-ID/AUTHOR/DATE-WRITTEN literals
  (:14-16) + col-7 banner. The route consumed lines 1-142 without diagnostic
  before dying at 143:36, mechanically corroborating the banner + IDENTIFICATION
  + ENVIRONMENT + WORKING-STORAGE (incl. USAGE DATA items) on today's parser.
- **N-1 (controller integration-gate item, not scored as a class-5 finding):**
  header `lane: w1-cc-0086-cabol` (:11) is CC-row-based, while coverage.jsonl
  records `w1-cu-086-cabol` and CBL-30(2) prescribes unit-based ids "matching
  coverage.jsonl" with CC-row-based header ids retired (S-9). Facts: (a) the
  mismatch is wave-systemic — all 24 W1 cabol headers carry `w1-cc-NNNN-cabol`
  (census, §6) while all coverage rows carry `w1-cu-NNN-cabol`; (b) three
  sibling lanes testify the id was written verbatim from the controller-issued
  work order and flag it "for reconciliation with the controller's coverage
  records" (LIMITATIONS adabasic/karda/cardalog uncertainty notes); (c) the
  review body's own disposition for this exact mismatch is pilot-t17 S-9:
  "verified as real, keep it at the integration gate" — and pilot artifacts
  were accepted carrying cc-based headers (ratified by pilot-t17 §9
  non-re-litigation). A revise lane could not repair the token without new
  controller direction (it would receive the same work-order id), so the
  S-9 route — controller normalization at integration, wave-wide — is the
  only effective fix. **Exact correction if the controller normalizes:**
  artifact :11 → `      * lane: w1-cu-086-cabol` (one token; nothing else).
  I flag my classification explicitly so the controller can overrule it into
  a REVISE if it wants per-artifact enforcement of CBL-30(2).
- Minor, noted not scored: header `date: 2026-09-22` (lane authoring date,
  same date the ask's reviewer identity carries) vs SOURCE.md
  "Translation date: 2026-09-23" / VERIFICATION.md "date: 2026-09-23 (W1
  authoring gate)" — controller assembly/gate date. Both genuine; no conflict
  in the A1 field itself.

### 3.6 Parse evidence (blocking) — PASS

VERIFICATION.md cabol section records: command `dune exec cabol -- parse
<artifact>` (via `_build/install/default/bin/cabol`), `exit: 1`, mechanical
state `parse-rejected-route-prelock`, and the diagnostic
`…cabol:143:36: …cabol:143:36: Syntax error` with the `Unknown keyword '0'`
detail. **Reproduced by me this session** (§6, command P1): same binary path,
exit 1, first diagnostic line character-identical, same `Unknown keyword '0'`
/ `Did you mean 'IF'?` detail on the same source line. The coverage.jsonl
cabol row agrees (parse_exit 1, parse_state parse-rejected-route-prelock, same
diagnostic, artifact_sha256 = my hash, baseline_pin = `2c2700dcc…`). Nothing
unlogged; no failure hidden.

## 4. Rulings on the forms the artifact itself flagged for review

**R-1 — `CALL "blake2b_224"` is sanctioned (LD-C4 chain).** The artifact
(:93-97) and LIMITATIONS flag that GRAMMAR §6's FUNCTION catalogue lists
BLAKE2B-256 only. Ruling: the CALL-string registry is *not* the GRAMMAR §6
FUNCTION catalogue — the canonical FC set itself uses a CALL string absent
from §6 (FC05:70 `CALL "tx-valid-from"`), and LD-C4's acceptance rule
(phase8-action-ledger.json, quoted in full this session) defines the sanction:
"One documented builtin spelling for each builtin in each COBOL invocation
form … CALL strings are exact values. Parser, checker, lowering, and manual
consume one registry; they do not normalize hyphens, underscores, or
abbreviations into hidden aliases." `"blake2b_224"` is an exact row of the
implemented CALL dispatch registry (`src/cps/transform.ml:3518`), attested by
repo fixture `test/contracts/crypto_call_test.cabol:42`, which ◆parses clean
on the current route (exit 0). The alternatives would both be worse: swapping
to blake2b_256 breaks fidelity (wrong digest width/algorithm vs source :186),
and dropping the gate would leave the row with no policy at all. The GRAMMAR
manual's omission of a 224 spelling is a documentation-lag item for the
controller (the style guide already says GRAMMAR is "a floor, not the
ceiling"), not an artifact defect.

**R-2 — `MOVE FUNCTION SERIALISE-DATA` chain is sanctioned.** Grammar-
catalogued function name (§6 :216), canonical MOVE FUNCTION chain form
(FC05:79), specific function exercised by bank_11:129 (◆parses clean, exit 0).
The banner's "not by the canonical FC set or LOCK" caveat is accurate and the
flag was honest; sanction stands.

**R-3 — all-opaque two-name CONSTR bind is sanctioned.** FC05 shape + CU-019
r2-accepted mixed binds + ◆ux_evaluate_matching_binders.cabol (USAGE DATA
bind targets in a WHEN CONSTR arm) parsing clean + transform.ml:3934 raw-Data
path. The exact pair-type combination rests on static evidence rather than an
accepted-artifact precedent — as the lane candidly stated — and I judge it
covered.

## 5. Companion-claim audit table (class 4 support)

| Claim (source) | Verification | Result |
|---|---|---|
| source sha256 `5bfa97d4…` (header :6, SOURCE.md :9) | my `shasum -a 256` of the local pinned file | match |
| "wrapper, lines 179-188 / expect at line 186 / validator_function line 187" (banner :57, :87-89) | read source in full | exact |
| "apply_param family lines 73-168; wrapper_2/3 196-236; no_redeemer 244-299" (banner :40-47) | source read | exact |
| "doc lines 4-6 spending-script example; 15-23 restrictions; 29-32 dummy-data prefix; 67-69 serialised-before-passed" (banner :37, :68-70, :54-55) | source doc comment lines | exact |
| "CU-084 convention: WS-… PIC X(28) VALUE SPACES" (banner :76-77) | CU-084:40-50 read | exact (incl. VALUE-width note) |
| "CU-019 spelling" for USAGE DATA binds (artifact :128-131) | CU-019:66-68, 108-109 read; pilot-r2 verdict ACCEPT | exact |
| "transform.ml:3518 registry; 3927-3936 raw-Data path" (LIMITATIONS lane uncertainties) | grep -n | :3518 and :3934 — exact |
| "GRAMMAR §6 lists BLAKE2B-256 only; SERIALISE-DATA catalogued" | grammar :204, :216 | exact |
| "off-chain prefix generation not translated, per W1 row" | W1-selection.md:61 ("off-chain codegen not translated") | exact |
| VERIFICATION.md cabol diagnostic/exit/state | my reproduction P1 | character-identical first line |
| coverage.jsonl cabol row | read (read-only) | agrees on hash, exit, state, diagnostic, lane (see N-1) |

**N-2 (controller unit-level item):** SOURCE.md shows cardalog recording
purpose `minting+spending` while cabol/adabasic/karda/pascard record
`spending`; the cardalog lane itself flagged the divergence for controller
reconciliation. CBL-29 makes cross-language subject consistency the
controller's per-unit job; for *this* artifact, `spending` is well-grounded
(the wrapper runs inside the parameterized spending validator, doc :5-6) and
correctly disclosed. No artifact-side action.

## 6. Checks run this session (exact commands, from `/Users/angerman/Projects/zw3rk/cabol`)

- **P1 (the ask's gate):** `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-086-parameter-validation/CU-086-parameter-validation.cabol` → **exit 1**; first diagnostic `…cabol:143:36: …cabol:143:36: Syntax error`; detail `Error: Unknown keyword '0'` / `Did you mean 'IF'?` on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — matches VERIFICATION.md.
- **P2:** `shasum -a 256` artifact + local corpus source → both match pins (§2).
- **P3 (LOCK baseline):** same parse on `test/family/locked_fc01/family_vesting_claim.cabol` → exit 1, `Unknown keyword '0'` at 10:36 — identical rejection class; reproduces the style guide's recorded baseline.
- **P4 (probes):** parse of `test/contracts/crypto_call_test.cabol` → exit 0; `test/contracts/bank_11_cheques_unbound_key_defect.cabol` → exit 0; `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` → exit 0; `test/contracts/ux_evaluate_matching_binders.cabol` → exit 0.
- **P5:** read in full: source `.ak` (300 lines), artifact (211 lines), LOCK, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md, FC05 :40-95, CU-084 :40-55 + form greps, CU-019 :60-130, grammar :195-235, W1-selection.md:61 row.
- **P6:** greps/pins: transform.ml :3518, :3934; grammar :204/:216; fixture lines crypto_call_test:42, bank_11:129; banned-form grep over the artifact (zero hits); SERIALISE-DATA absent from FC0*/LOCK (zero hits); column-discipline programmatic audit (zero violations); lane-header census (24/24 W1 cabol headers `w1-cc-NNNN-cabol`; coverage rows `w1-cu-NNN-cabol`); pilot-r1/pilot-r2 CU-019 cabol REVIEW.md verdict lines; pilot-t17 REVIEW.md S-9 (:424-427) and §9.
- **P7:** phase8-action-ledger.json LD-C4 entry quoted in full (python json read, read-only); PHASE8-DESIGN-ACTIONS.html text-extracted for LD-C3/C4/C5 one-line rulings; coverage.jsonl CU-086 rows read (read-only).
- **P8:** dossier writes only: this REVIEW.md + SHA256SUMS (mkdir -p first). No ledger, artifact, src/, test/, or examples/ file was modified; no git add/commit; no dune build/make; no corpus code executed (parse-only gates on repo files, per the ask).

## 7. What I did NOT check

- No build/test/compile was run (ask law: never dune build/make). The parse
  probes are syntax-level; I did not execute or lower any contract to UPLC,
  so runtime behavior of the SERIALISE-DATA→blake2b_224 chain and the
  all-opaque bind path is unverified beyond static code reading
  (transform.ml:3518, :3920-3945) and fixture parses.
- Everything after artifact line 143 is mechanically unvalidated by the route
  (it dies at 143:36); those forms were adjudicated by sanction only, per A6 —
  same situation as LOCK and every accepted locked-surface artifact.
- The VALUE-width compiler check (#151) behind the `VALUE SPACES` rationale
  was not executed; it rests on the CU-084 r2-verified precedent and the
  banner note.
- Upstream provenance (GitHub repo/commit) was not re-fetched; the local
  corpus copy is the source of record and its hash matches the pin.
- Sibling-language artifacts were not reviewed (out of scope); N-2 is from
  reading their SOURCE.md/LIMITATIONS entries only.
- The negative claim "the all-opaque pair is not itself in an accepted
  artifact" was not exhaustively re-established across all accepted corpus
  artifacts (spot-checks consistent with it).
- review-log.jsonl was not read; acceptance precedents were taken from the
  pilot-r1/pilot-r2/pilot-t17 REVIEW.md files directly.
- The filled W1 work order is not in the repo (searched both lane-id
  spellings across *.md — zero hits outside unit dirs), so the "verbatim from
  the work order" testimony for N-1 could not be checked against the order
  itself; it rests on three sibling lanes' concordant statements and the
  wave-wide census.

## 8. A6 determination and verdict

- **Prong (a) — sanction:** every locked-surface form the artifact uses is
  authority-sanctioned (§3.2, §4): tagged LINKAGE per LOCK/LD-C3/CBL-09,
  bare-scrutinee EVALUATE MATCHING per CU-019-r2/FC05/CBL-15, CALL registry
  string per LD-C4, MOVE FUNCTION per GRAMMAR §6/FC05 form, placeholder per
  CBL-30(3)/CU-084. No unsanctioned construct causes or contributes to the
  rejection — the route dies on the same `USAGE DATA TAG 0` line class that
  kills LOCK itself (P3).
- **Prong (b) — reproduction + logging:** failure reproduced this session
  (P1) and logged in VERIFICATION.md with matching exit code, mechanical
  state, and diagnostic; coverage.jsonl agrees.
- **a6_confirmed = true.** Parse is not clean and is not expected to be;
  coverage should record **`accepted-pending-route`**, not plain `accepted`.
  Lines 1-142 were consumed by the route without diagnostic (incidental
  mechanical corroboration of banner/IDENTIFICATION/ENVIRONMENT/WORKING-
  STORAGE); everything from 143 on is sanction-adjudicated.

**VERDICT: ACCEPT** (zero scored findings in classes 1-6; N-1/N-2 are
controller integration-gate items with exact corrections stated). Controller
to record the verdict in review-log.jsonl (A12), set the coverage row (A11) to
`accepted-pending-route`, and may write the reviewer id into the header per
its own convention. Reviewer never edits the artifact; the artifact is
unchanged by this review.

— reviewer: qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context,
reasoning xhigh, 2026-09-22, W1 r1 (T-14/T-21), base `2c2700dcc…`.
