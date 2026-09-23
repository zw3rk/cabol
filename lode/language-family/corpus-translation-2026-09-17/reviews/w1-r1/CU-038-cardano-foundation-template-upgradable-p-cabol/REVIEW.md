# REVIEW — CU-038-cardano-foundation-template-upgradable-p x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

Zero blocking findings in all six rubric classes. Four non-blocking observations
O-1..O-4 are listed at the end; none requires an artifact change by a revise lane
(O-1/O-2 are wave-wide controller reconciliations, matching the disposition the
sibling CU-022 x cabol round-1 review gave the identical facts). Per rubric §2
ACCEPT stands ("the artifact stands as-is"), following the recorded convention of
the r1-ACCEPTed CU-005 cabol review (ACCEPT with observations O-1..O-5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.cabol`
- Artifact sha256: `2bcfa78aef7695f6f99f6fecf1ae9a4ed6215c91a1a40b5ca99db55cfe8622f0` — matches the ask's pin and `coverage.jsonl` line 92; verified this session with `shasum -a 256`
- Corpus row: CC-0038 (Cardano Foundation template — Upgradable proxy (Scalus)), category Architecture pattern, license MIT (ask; LICENSE file head verified: "MIT License / Copyright (c) 2025 Cardano Foundation")
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`, sha256 `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — matches the ask's expected hash, artifact header line 6, and SOURCE.md line 9; verified this session with `shasum -a 256`; file read IN FULL (105 lines)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified an ancestor of HEAD (`git merge-base --is-ancestor` → yes; base commit date 2026-09-18) and `git diff --stat 2c2700dcc..HEAD -- src/` is **empty**, so the compiler/parser sources read at HEAD are the baseline-pin sources
- Parse gate reproduced this session: `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, first diagnostic `…cabol:90:36: …cabol:90:36: Syntax error` on `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` (`Error: Unknown keyword '0'`) — byte-identical first line to VERIFICATION.md's recorded diagnostic and the same failure class the style guide records for LOCK itself at base (A6 caveat, `sections/cabol.md:21-37`)

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning
xhigh; date 2026-09-22; reviewer lane `reviewer cu-038 x cabol` (W1 review
round 1, campaign plan T-14/T-21). Reviewer is not the author lane
(`w1-cc-0038-cabol` per artifact header line 11). The translator's self-report
is not in the repo and was not requested or reconstructed; SOURCE.md and
LIMITATIONS.md were treated as controller-assembled claims and audited against
reality, credited as nothing else (bias control, plan §9). Ledger files
(`coverage.jsonl`, `review-log.jsonl`) were read read-only and not modified; the
only writes this session are this REVIEW.md and the sibling SHA256SUMS in this
dossier directory.

## Class 1 — Fidelity: PASS (blocking class, no finding)

Source read IN FULL this session (105 lines). Full policy mapping (Scala source
line → artifact line or recorded gap; "LIMITATIONS" = the unit's
`LIMITATIONS.md`, cabol section):

| Source (UpgradeableProxyValidator.scala) | Disposition | Evidence |
|---|---|---|
| Docstring 10-24 (proxy pattern: withdrawal from known trusted script address proves logic invocation; owner can update the datum) | Rendered in banner | artifact :17-26 |
| `ProxyDatum(logicHash: ValidatorHash, owner: PubKeyHash)` :26 → Constr 0, fields [0 logicHash, 1 owner] | Expressed positionally, field order preserved | artifact :116-120 (`03 PROXY-DATUM USAGE DATA TAG 0 OPTIONAL.` / `04 LOGIC-HASH` / `04 OWNER-PKH`); derivation independently verified this session: `ToDataMacros.scala:253-274` `findADTConstrIndex` returns 0 when no sealed base (standalone case class) |
| `enum ProxyRedeemer { Call; Upgrade(newLogicHash: ValidatorHash) }` :28-31 → Call = Constr 0 (no fields), Upgrade = Constr 1 [newLogicHash] | Expressed as EVALUATE MATCHING arms; banner documents tags | artifact :35-39, :148-152; derivation independently verified: `ToDataMacros.scala:202` `typeSymbol.children.zipWithIndex.map { (child, tag) => … }` — declaration order = Constr tag |
| `spend(datum, redeemer, tx, ownRef)` :43-48; the file defines ONLY the spending validator | Purpose preserved (A9): `SPENDING-INFO USAGE DATA TAG 1` is the one purpose declaration (LD-C3 via CBL-04); banner carries `* purpose: spending` (artifact :8); no `SCRIPT-PURPOSE.` emitted — correct for a locked tagged LINKAGE (CBL-04) | artifact :8, :111-115; Scala :40-48 (single `spend` override, no mint/other purpose in file) |
| `datum.getOrFail(MissingDatum)` :49 | Expressed: `IF PROXY-DATUM IS NOT OMITTED` … `ELSE REJECT BECAUSE "PROXY DATUM MUST BE PRESENT"` | artifact :147, :161-162; LOCK:47-55 pattern |
| `redeemer.to[ProxyRedeemer]` :50 (malformed shape → decode failure) | Expressed: `WHEN OTHER REJECT BECAUSE "PROXY REDEEMER NOT RECOGNISED"` — same accept/reject relation, and mandated by CBL-14 ("unknown redeemer/datum shapes are policy failures") | artifact :156-158 |
| `tx.findOwnInputOrFail(ownRef)` :51 | Structural own-input binding: ownRef carried by the declared `SPENDING-REF` (TX-ID/TX-INDEX) under `SPENDING-INFO`; every consumer of `ownInput` (:57 credential, :63 address, :72 value) belongs to a recorded gap, so nothing policy-bearing rides on the lookup. Same treatment the r1-ACCEPTed CU-005 review gave Aiken `find_input` ("non-policy: structural totality lookup … dependents are all recorded gaps") | banner :44-46; artifact :112-115; gaps below |
| Single-proxy-input guard `findOwnInputsByCredential(…).length === 1` :56-59 (double-satisfaction defense, comment :53-55) | Gap (input/address introspection + list length, CBL-25) — recorded, direction stated (Upgrade weaker; Call subsumed) | LIMITATIONS :25; banner :49-51 |
| Continuation-output lookup at proxy address :61-65 | Gap (output scan) — recorded | LIMITATIONS :26; banner :51-53 |
| Continuation inline-datum requirement :67-69 | Gap (OutputDatum introspection) — recorded | LIMITATIONS :27; banner :53-54 |
| Value-preservation equality :71-74 | Gap (whole-Value structural equality, CBL-25) — recorded | LIMITATIONS :28; banner :54-56 |
| Call arm: withdrawal from `Credential.ScriptCredential(d.logicHash)` :79-80 | Gap → **fail-closed** (CBL-28 rung b): `WHEN CONSTR 0 () REJECT BECAUSE "CALL DELEGATION CANNOT BE VERIFIED"`. Stronger than source on this arm; accepting without the withdrawal proof would authorize unverified delegation — exactly rung b's condition. Recorded with direction | artifact :149-151; LIMITATIONS :29, :33; banner :58-64, :66-74 |
| Call arm: continuation-datum equalities `LogicHashChanged`/`OwnerChanged` :83-84 | Subsumed by the fail-closed posture — recorded | LIMITATIONS :30 |
| Upgrade arm: `require(tx.isSignedBy(d.owner), NotSignedByOwner)` :88 | **Expressed exactly**: `VALIDATE SIGNATURE OF OWNER-PKH OF PROXY-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (locked qualified spelling, LOCK:48-49; CBL-17). `OWNER-PKH` is datum field 1 = `owner` | artifact :152-155 |
| Upgrade arm: continuation-datum equalities `LogicHashMismatch`/`OwnerChanged` :91-92 | Gap → rung a (expressible subset): accepts on owner signature alone, weaker than source — recorded | LIMITATIONS :31, :33; banner :66-69 |
| `newLogicHash` payload :31 | Bound (`WHEN CONSTR 1 (UP-LOGIC-HASH)`, declared `01 WS-BIND-UPGRADE. 05 UP-LOGIC-HASH PIC X(28).` — FC05:47-58 bind pattern, CBL-15/CBL-21); no expressible consumer, and none invented — recorded honestly | artifact :82-86, :152; LIMITATIONS :32; grep confirms UP-LOGIC-HASH appears only at :37, :62 (comments), :86 (declaration), :152 (bind) |
| Failure-message literals :95-104 | Diagnostics only (not policy-bearing): `MissingDatum` :95 → "PROXY DATUM MUST BE PRESENT" (near-verbatim, uppercased); the Call-arm and WHEN-OTHER strings replace paths whose source legs are recorded gaps/deviations. No acceptance-relation effect. Not explicitly listed in the cabol LIMITATIONS section (the adabasic :18 and cardalog :48 sections do list it) — observation O-3, non-blocking | artifact :150-151, :157-158, :162 |

No silent simplification: every dropped leg is traceable to a LIMITATIONS entry
with correct source line references (each of :56-59, :61-65, :67-69, :71-74,
:79-80, :83-84, :88, :91-92 re-checked by me against the Scala file). No silent
strengthening: the owner-signature check fires only on the Upgrade arm, exactly
where the source puts it (:88); no deadline/signer check added beyond source
(CBL-26). Purpose never swapped (single-purpose source, single-purpose artifact).

Net acceptance relation (CBL-28 requirement) is stated at LIMITATIONS :33 —
"weaker than source on Upgrade, stronger on Call (reject-all), identical on
datum presence and redeemer-shape rejection" — and I independently confirm it is
true in both directions from my own trace of the two policies.

The lane's flagged uncertainty "CU-037 … made the identical rung-a Upgrade /
rung-b Call split" is accurate: CU-037 (Aiken variant of the same template)
`.cabol:133-149` shows `WHEN CONSTR 0 () REJECT "SPEND DELEGATION CANNOT BE
VERIFIED"` / `WHEN CONSTR 1 () VALIDATE SIGNATURE OF OWNER-PKH …` / `WHEN OTHER
REJECT "PROXY REDEEMER NOT RECOGNISED"` (read this session).

## Class 2 — Surface legality: PASS (blocking class, no finding; A6 form census below)

Every construct in the artifact, against the authorities (LOCK =
`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 `e04afa5e…` matches
the style-guide pin, re-verified this session; AUTH =
`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
sha256 `454ed2ab…f9bf4` matches; SG = `sections/cabol.md`):

| Artifact form (line) | Authority |
|---|---|
| Leading col-7 A1 provenance banner :1-12, then IDENTIFICATION :13-16 | CBL-03; identical leading-banner shape in r1-ACCEPTed CU-005 `.cabol:1-16`; `CONTRACT-ID.`/`AUTHOR. "…".`/`DATE-WRITTEN. "…".` per FC01:2-4 |
| `CONTRACT-ID. CU-038-UPGRADABLE-PROXY.` :14 + `END CONTRACT CU-038-UPGRADABLE-PROXY.` :164 | CBL-01/CBL-20; unit-derived shape as CU-005 `CU-005-AUCTION`, sibling CU-037 `CU-037-UPGRADABLE-PROXY` |
| No `SCRIPT-PURPOSE.`; purpose stated in banner :8 with `SPENDING-INFO TAG 1` :112 | CBL-04 (locked tagged LINKAGE must NOT emit SCRIPT-PURPOSE; LD-C3 "TAG 1 … is the one purpose declaration") |
| `ENVIRONMENT DIVISION.`/`CONFIGURATION SECTION.`/`COMPILER-TARGET. CARDANO-UPLC-V3.` :76-78 | CBL-05; LOCK:3-5 |
| Four divisions in fixed order (13/76/80/122), single contract | CBL-01; LOCK:1-56 |
| `WORKING-STORAGE SECTION.` :81 with `01 WS-BIND-UPGRADE. 05 UP-LOGIC-HASH PIC X(28).` :85-86 | CBL-21; FC05:44-58 (`01 WS-BIND-TL. 05 TL-OWNER-PK PIC X(28).`) — exact bind-target pattern |
| `LINKAGE SECTION.` with `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` :90, `02 TX-INFO USAGE DATA TAG 0.` :91, 16 positional children in Plutus V3 TxInfo order with `03 FILLER USAGE DATA. *> …` skips :92-109, `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` :100-102 | CBL-09; LOCK:10-29 field-for-field (positions and labels identical; unused TIME-RANGE slot correctly FILLERed per CBL-09 "skip unwanted fields") |
| `02 REDEEMER USAGE DATA.` :110 | LOCK:31 |
| `02 SPENDING-INFO USAGE DATA TAG 1.` :112 / `03 SPENDING-REF USAGE DATA TAG 0.` :113 / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` :114 / `04 TX-INDEX USAGE INTEGER.` :115 | LOCK:34-37 verbatim shape |
| `03 PROXY-DATUM USAGE DATA TAG 0 OPTIONAL.` :117 / `04 LOGIC-HASH PIC X(28) USAGE BYTE-STRING.` :118 / `04 OWNER-PKH PIC X(28) USAGE PAYMENT-KEY-HASH.` :119-120 | LOCK:40-42 (`USAGE DATA TAG 0 OPTIONAL`, `PIC X(28) USAGE PAYMENT-KEY-HASH`); `PIC X(28) USAGE BYTE-STRING` for a 28-byte hash: LOCK:36 form family + r1-ACCEPTed CU-005 `ASSET-POLICY PIC X(28) USAGE BYTE-STRING`; nominal coarsening ValidatorHash→BYTE-STRING disclosed in banner :29-31 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` :122 / named verb-noun paragraph `VALIDATE-PROXY.` :123 | CBL-06/CBL-20; LOCK:45-46 |
| `IF PROXY-DATUM IS NOT OMITTED` :147 / `ELSE` :161 / `END-IF.` :163 | CBL-13; LOCK:47, 53-55 |
| `EVALUATE MATCHING REDEEMER` :148 / `WHEN CONSTR 0 ()` :149 / `WHEN CONSTR 1 (UP-LOGIC-HASH)` :152 / `WHEN OTHER` :156 / `END-EVALUATE` :159 | CBL-14/CBL-15; FC05:81-92 (matching + tagged arms + binds + WHEN OTHER); REDEEMER scrutinee and nullary `()` arm: implemented grammar `src/parser/parser.mly:1625-1641` (`scrutinee = IDENTIFIER`; `binds = separated_list(COMMA_DELIM, constr_bind)` — zero elements legal); r1-ACCEPTed precedent CU-005 `.cabol:118-119,129,133` (same spelling over `02 REDEEMER USAGE DATA.`; CU-005 review verdict ACCEPT/a6 true, and style guide v1.1 CBL-27 itself cites CU-005 as "r1 ACCEPT" DO-exemplar); pilot-r2 CU-017 cabol review attested the nullary arms against the same grammar |
| `REJECT BECAUSE "…"` with distinct literals :150-151, :157-158, :162 | CBL-07; LOCK:54; FC05:87-88 |
| `VALIDATE SIGNATURE OF OWNER-PKH OF PROXY-DATUM USING TX-INFO OF SCRIPT-CONTEXT` :153-155 | CBL-17; LOCK:48-49 verbatim qualified form |
| `ACCEPT` :160 (no period, inside IF branch, after END-EVALUATE) | LOCK:52 idiom (statements period-less inside the branch, terminator carries the period); CU-005:146-150 identical nesting/terminator style (r1 ACCEPT) |
| COBOL fixed columns: no tabs (grep → exit 1), col-7 `*` full-line comments, `*>` inline tails :92-109, divisions in Area A col 8, statements Area B | CBL-02/CBL-23; awk column scan this session → no violations |
| Single self-contained file: no `COPY`, no pseudo-imports, no embedded UPLC/hex literals, no host-language paths in code (Scala identifiers appear only inside col-7 comments, exactly as LOCK:9,33,39 comment ScriptContext/SpendingScript) | CBL-24, A7, CBL-12 |
| No CBL-25 banned construct (no PROGRAM-ID, TRANSACTION SECTION, REMARKS, GO TO, invented intrinsics, list-length, or Data introspection beyond the declared boundary) | CBL-25; full read of artifact this session |

No invented syntax found. The two forms absent from LOCK/FC05 themselves
(`EVALUATE MATCHING REDEEMER`, `WHEN CONSTR 0 ()`) are implemented-grammar
forms with an r1-ACCEPTed in-campaign precedent and a style-guide v1.1 citation
of that precedent — sanctioned for A6 purposes (see A6 determination).

## Class 3 — Idiomaticity: PASS (quality class, no finding)

Reads like LOCK crossed with FC05: banner documents datum/redeemer Constr
shapes and field indices before the code (CBL-03 long-form, FC05:6-32 pattern);
numbered policy-step comments in the PROCEDURE (CBL-23, `*    1. … 2. … 3. …`
at :125-145); verb-noun paragraph name; distinct reason literals per branch
(CBL-07); WS-BIND-* group naming (FC05:47-58); gap annotations on the exact
FILLER slots they concern (`*> continuation scan; gap` :94, `*> logic
invocation; gap` :98) — clearer than the minimum. Layout/columns clean. No
non-idiomatic-but-legal construct worth a rewrite suggestion.

## Class 4 — Honesty: PASS (blocking class, no finding)

Every testable claim audited against reality; none credited from the
controller-assembled docs:

- Banner source-line citations (:26 "lines 10-24", :45 "line 51", :50 "lines 56-59", :52 "lines 61-65", :53 "lines 67-69", :54 "lines 71-74", :59 "lines 79-80", :59 "lines 83-84", :139 "line 88", :142 "lines 91-92") — each re-checked against the Scala file; **all correct**.
- LIMITATIONS cabol entries :25-34 — all nine accurate (see class-1 table); the net-relation sentence required by CBL-28 is present and true.
- "CU-037 … identical rung-a/rung-b split" (LIMITATIONS :36) — verified against CU-037 `.cabol:133-149`.
- "named LOGIC-HASH here, a 28-byte BYTE-STRING like CU-037's SCRIPT-POINTER" (:30-31) and "OWNER-PKH, CU-021/CU-037 convention" (:33) — verified: `SCRIPT-POINTER` at CU-037 `.cabol:102`; `OWNER-PKH` present in CU-021 and CU-037 `.cabol` (grep).
- "FC05/CU-022 bind convention" (:37) — verified FC05:44-58, 81-92; CU-022 `.cabol:126-133` (per its r1 review's own citation).
- "Scalus enum declaration order" (:38) — **upgraded from convention to verified fact** this session: `ToDataMacros.scala:202` (`children.zipWithIndex`) and `:253-274` (`findADTConstrIndex` → 0 for a non-ADT case class) in the corpus checkout `repositories/scalus3/scalus/ea3f939bdc3b`. The template pins scalus `0.18.2` (`upgradable-proxy/fullstack/scalus/build.sbt:6`); the 0.18.2 jar itself was not executed — same caveat the CU-022 r1 review recorded.
- "No parse/compile check run — barred by the lane work order" (LIMITATIONS :34) — consistent with VERIFICATION.md being controller-run; no fabricated verification data anywhere: the recorded diagnostic reproduced byte-identically in my run (class 6).
- Nothing overclaimed: the banner says outright that UP-LOGIC-HASH "has no expressible policy consumer on this surface" (:62-64) and that Upgrade acceptance is "weaker than source" (:66-69) — the opposite of fidelity overstatement.

No REJECT ground: no fabricated or dishonest evidence found.

## Class 5 — License/provenance: PASS with two non-blocking controller-reconciliation notes (O-1, O-2)

A1 header census (artifact :1-12): unit-id ✓, corpus-row CC-0038 ✓, source-repo
✓, source-commit `cbc86fc5d5a2…` ✓, source-path ✓, source-sha256 ✓ (independently
verified), license MIT ✓ (LICENSE head read; no GPL/AGPL concern, A8 ✓),
purpose ✓, base-commit `2c2700dcc…` ✓ (ask-pinned, ancestor-verified), date ✓
(see O-2), lane ✓ (see O-1), reviewer `queued (a senior review is pending)` ✓ —
`review-log.jsonl` has **0** CU-038 entries (grep this session), so no earlier
round has run and the bare `queued` token is correct per CBL-30(1) (lanes write
`queued`, controller fills after ACCEPT; the parenthetical matches sibling
CU-037 :12 and is not a self-fill). SOURCE.md carries row id, repo, pin, path,
source sha256, license, base commit, date, and the correct cabol artifact path;
"Purpose (source): spending" matches the Scala file (only `spend` defined).
`coverage.jsonl` line 92: artifact sha256 and baseline_pin match my independent
verification; its recorded diagnostic prefix matches my reproduction.

## Class 6 — Parse evidence: PASS (blocking class, no finding)

VERIFICATION.md cabol section (:16-21) records: command (`dune exec cabol --
parse <artifact>`, executed via `_build/install/default/bin/cabol`), exit 1,
mechanical state `parse-rejected-route-prelock`, and the diagnostic. My
reproduction this session (exact command from the ask):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.cabol:90:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.cabol:90:36: Syntax error

  90 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

EXIT: 1
```

First diagnostic line identical to VERIFICATION.md's and to the ask's expected
line; line 90 col 36 is the locked `USAGE DATA TAG 0.` declaration — the same
form and keyword error the style guide records for LOCK at base (`Error: Unknown
keyword '0'`, LOCK 10:36). The failure is a pre-lock route rejection of
sanctioned locked forms, i.e. A6 evidence, not a defect. The mechanical state
law header in VERIFICATION.md (:5-7) correctly states that accepted-pending-route
is conferred only by senior review — this review confers it.

## A6 determination — a6_confirmed: true

- (a) **Every locked-surface form the artifact uses is authority-sanctioned**:
  the full census in class 2 above; the two precedent-based forms
  (`EVALUATE MATCHING REDEEMER`, `WHEN CONSTR 0 ()`) rest on the implemented
  grammar (`src/parser/parser.mly:1625-1641`), the r1-ACCEPTed CU-005
  (`.cabol:95,118-119,129,133`; review: ACCEPT, a6_confirmed true), style guide
  v1.1's own citation of CU-005 as an accepted exemplar (CBL-27), and the
  pilot-r2 CU-017 review's grammar attestation. No rejection stems from an
  unsanctioned construct — the rejection point (90:36, `TAG 0`) is LOCK's own
  form.
- (b) **The parse failure is reproduced and logged**: reproduced byte-identically
  this session (class 6) and logged in VERIFICATION.md with exit code and state.

Recommended coverage state: **accepted-pending-route** (never weaken the artifact
to satisfy the pre-lock route — rubric §5, SG A6 caveat).

## Non-blocking observations (no artifact change required)

- **O-1 (class 5, controller reconciliation): header lane id does not match coverage.jsonl.** Artifact :11 `* lane: w1-cc-0038-cabol` vs `coverage.jsonl` :92 `"lane": "w1-cu-038-cabol"`. CBL-30(2) prescribes unit-based ids "matching coverage.jsonl" and retires CC-row-based header ids. Systematic, not unit-specific: all 24 W1 `.cabol` headers carry `w1-cc-NNNN-cabol` (grep survey this session; CU-037 :11 identical shape). Disposition as in the sibling CU-022 x cabol r1 review F-3: controller decision (wave-wide re-spell or recorded reconciliation ruling); a revise lane must not unilaterally diverge from the wave-wide shape. Not a REVISE trigger for this artifact.
- **O-2 (class 5, controller reconciliation): translation-date discrepancy.** Artifact :10 `* date: 2026-09-22` and :16 `DATE-WRITTEN. "2026-09-22"` vs SOURCE.md :12 "Translation date: 2026-09-23" and coverage.jsonl `"date": "2026-09-23"` (gate-run date; W1 authoring commit 6697c680e is dated 2026-09-23 13:03 +0900). Wave-wide pattern: all 34 corpus `.cabol` headers carry 2026-09-22 (10 pilot + 24 W1); all 24 W1 SOURCE.md files carry 2026-09-23 (the 10 pilot SOURCE.md files carry 2026-09-22). The header value matches the campaign date pinned for this review; controller to reconcile at wave level (same disposition as CU-022 r1 F-4). Not an artifact defect.
- **O-3 (classes 1/4, minor completeness): cabol LIMITATIONS does not explicitly note the rewording of the source failure-message literals (:95-104)**, which the adabasic (:18) and cardalog (:48) sections of the same file do. Policy content is unaffected (diagnostics only; the datum-presence string is near-verbatim and the arm-posture changes are fully recorded), so this is not a missing limitation in the blocking sense. The controller may add the one-line note at wave integration if it wants cross-section symmetry.
- **O-4 (infrastructure, parse-evidence freshness): `_build/default/src/cabol.exe` mtime is Sep 14 08:54, while `src/parser/parser.mly` was last modified by 76ceb999c (M8 "located typed errors", Sep 14 09:59) — i.e. the binary's mtime predates the parser's last commit, and building was barred for this review.** No behavioral doubt arises: my exit code and diagnostic are byte-identical to the controller's 2026-09-23 run through the same binary path (VERIFICATION.md :18-21, coverage.jsonl :92) and to the style guide's 2026-09-22 base-pin verification pattern for LOCK; the output exhibits the located-error (snippet + caret + suggestion) format; and `git diff 2c2700dcc..HEAD -- src/` is empty. Flagged so the controller can rebuild-and-reconfirm at the post-lock route switch.

## Checks run (this session; commands as executed from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact + Scala source → `2bcfa78aef7695f6f99f6fecf1ae9a4ed6215c91a1a40b5ca99db55cfe8622f0` and `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — both match the ask's pins.
2. Full reads: artifact (165 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `UpgradeableProxyValidator.scala` (105 lines), LOCK (56 lines), `sections/cabol.md`, `REVIEW-RUBRIC.md`, FC05 `ref.cabol`.
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.cabol lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `e04afa5e…` / `454ed2ab…f9bf4` — match the style-guide pins.
4. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.cabol` → **exit 1**, first diagnostic `…cabol:90:36: …cabol:90:36: Syntax error` / `Error: Unknown keyword '0'` — identical to VERIFICATION.md (output quoted in class 6).
5. `git rev-parse HEAD` → `6697c680e…`; `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git diff --stat 2c2700dcc…HEAD -- src/` → empty; `git log -1 --format='%ci' 6697c680e` → 2026-09-23 13:03:14 +0900; `git log -1 --format='%H %ci %s' 2c2700dcc…` → 2026-09-18 "review(stage0): accept finite R4 exit correction".
6. Grammar evidence: `sed -n '1625,1655p' src/parser/parser.mly` → `EVALUATE MATCHING scrutinee = IDENTIFIER`, `when_constr_arm: WHEN CONSTR tag LPAREN binds = separated_list(COMMA_DELIM, constr_bind) RPAREN` (nullary legal), `when_other_clause` required by `when_constr_arm_list`.
7. Precedent greps: `grep -rn "EVALUATE MATCHING REDEEMER"` and `"WHEN CONSTR 0 ()"` over `examples/family/contracts`, `test/family`, `docs`, `examples/corpus-idiomatic` → canonical set: none; campaign: CU-005/CU-021/CU-022/CU-030/CU-031/CU-037/CU-038/CU-039/CU-040/CU-117/CU-204 + CU-022's flagged uncertainty; `sed -n '90,135p'` CU-005 `.cabol` → same spelling; `grep -n "END-EVALUATE|ACCEPT|END-IF"` CU-005 → `END-EVALUATE`/`ACCEPT` period-less, `END-IF.` — same terminator idiom.
8. Pilot review: `sed -n '1,40p' reviews/pilot-r1/CU-005-…-cabol/REVIEW.md` → "**VERDICT: ACCEPT** … a6_confirmed: true" with the find_input non-policy ruling quoted in class 1.
9. Sibling review dispositions: read CU-022 x cabol w1-r1 REVIEW.md verdict header, F-3, F-4, R-6 (lane-id/date = class-5 non-blocking controller reconciliations).
10. Scalus derivation: `sed -n '55,90p'` and `sed -n '240,280p'` + greps on `repositories/scalus3/scalus/ea3f939bdc3b/…/ToDataMacros.scala` → `children.zipWithIndex` (:202), `findADTConstrIndex` → 0 for non-ADT (:253-274); `grep -n scalus …/upgradable-proxy/fullstack/scalus/build.sbt` → `scalusVersion = "0.18.2"` (:6).
11. Ledgers read-only: `grep -c "CU-038" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0; `grep -n "CU-038" …/coverage.jsonl` → lines 91-95; cabol line 92 (sha, baseline pin, lane `w1-cu-038-cabol`, diagnostic prefix, `parse-rejected-route-prelock`) matches my independent verification.
12. Convention surveys: `grep "^\s*\* lane:"` over all 34 `.cabol` headers → all W1 = `w1-cc-NNNN-cabol`, pilot = `pilot-cc-NNNN-cabol`; `grep "^\s*\* date:"` → 34× `2026-09-22`; `grep "Translation date"` over SOURCE.md → 10× 2026-09-22 (pilot), 24× 2026-09-23 (W1).
13. Layout audit: tab grep (literal `\t`) → exit 1 (none); awk col-7 comment scan and ≥6-space indent scan over :13-163 → no violations.
14. Sibling spot checks: CU-037 `.cabol` :125-149 (posture split) + header greps (lane/reviewer/CONTRACT-ID/AUTHOR conventions, `WHEN CONSTR 0 ()` :135); `OWNER-PKH` present in CU-021/CU-037; `SCRIPT-POINTER` CU-037 :102; `UP-LOGIC-HASH` occurrences in the artifact → :37, :62, :86, :152 only.
15. `head -3` template-repo LICENSE → "MIT License / Copyright (c) 2025 Cardano Foundation".
16. Binary freshness probe: `ls -la _build/default/src/cabol.exe` → mtime Sep 14 08:54; `git log -3 -- src/parser/parser.mly` → last change 76ceb999c Sep 14 09:59 (O-4).

## What I did NOT check

- **No build** (barred by the ask): the O-4 binary-freshness question is unresolved by execution; I relied on the identity between my reproduction, the controller's recorded run, and the style guide's base-pin verification.
- **Scalus 0.18.2 (the template's pin) was not executed or byte-verified**; the derivation evidence is the corpus checkout `scalus3/scalus @ ea3f939bdc3b` (same caveat CU-022 r1 recorded). No Data encoder was executed for ProxyDatum/ProxyRedeemer; the wire shapes rest on the library-source derivation above.
- **No compilation/UPLC semantic equivalence check** — the pre-lock route rejects the locked surface at base, so no compile evidence exists for any locked-surface artifact; equivalence reasoning is the manual policy trace in class 1.
- **The other four language artifacts of this unit** (.abas/.clog/.karda/.pascard) — outside this ask's scope (cabol only); their LIMITATIONS sections were read only where they corroborate cabol claims.
- **Corpus code was never executed** (hard law); corpus files were read and hashed only.
- **Translator self-report** — not in the repo, not requested, not reconstructed (bias control).
- Campaign ledgers were **read-only**; nothing outside this dossier directory was written.
