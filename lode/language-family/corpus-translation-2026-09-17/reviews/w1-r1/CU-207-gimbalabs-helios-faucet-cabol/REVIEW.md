# REVIEW — CU-207-gimbalabs-helios-faucet x cabol

**VERDICT: REVISE** (2 findings: F-1 class-2 surface legality — blocking; F-2 class-5 provenance — blocking per rubric §2. Both repairable with the exact corrections below. No honesty finding → not REJECT. **a6_confirmed: false** — the parse failure was reproduced and logged, but not every form the artifact uses is authority-sanctioned: the empty `WHEN CONSTR 0` arm fails prong (a) of A6.)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol`
- Artifact sha256: `828daf7083108c3ef5a9214023249fba8206a0f7a555737fd90545e870454027` — matches the ask's pin and the coverage.jsonl row; verified this session with `shasum -a 256`
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl`, sha256 `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03` — verified this session, matches the pin. Read in full (61 lines); never executed.
- Corpus row: CC-0207, Gimbalabs Helios faucet, category "Faucet / controlled distribution", license MIT (units.jsonl row read this session; matches SOURCE.md and the ask)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (exists in repo history: `git cat-file -t` → `commit`, 2026-09-18 "review(stage0): accept finite R4 exit correction"); worktree HEAD at review time `6697c680e`

## Reviewer identity

Model qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh; review date 2026-09-22 (campaign identity per the ask; this session ran 2026-09-23 host-local). Reviewer is not the author. No translator self-report was requested, read, or reconstructed; SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims and audited, not credited (bias control, plan §9). Every finding below cites what I read or ran this session.

## Findings (blocking, with exact corrections)

### F-1 (class 2, surface legality) — empty `WHEN CONSTR 0` arm is not sanctioned by any authority

Artifact lines 133–147: the `EVALUATE MATCHING REDEEMER` arm
`WHEN CONSTR 0 (WS-SENDER-PKH, WS-ACCESS-TOKEN-NAME)` (line 134) has **zero
statements** — only column-7 comment lines 135–144 — before `WHEN OTHER`
(line 145).

Evidence (all gathered this session):

- GRAMMAR floor, `docs/CABOL - Formal Grammar Specification.md` §5:
  `<evaluate-statement> ::= EVALUATE ( <identifier> | TRUE ) { WHEN <value-or-condition> <statement> { <statement> } } [ WHEN OTHER <statement> { <statement> } ] END-EVALUATE` — every arm requires ≥1 `<statement>`.
- Shipped implementation, `src/parser/parser.mly:1638-1642`:
  `when_constr_arm: | WHEN CONSTR tag = INTEGER_LITERAL LPAREN binds = separated_list(COMMA_DELIM, constr_bind) RPAREN stmts = nonempty_list(statement)` — `nonempty_list` mechanically enforces the same law for the CONSTR form the artifact uses.
- Mechanical demonstration on the pre-lock route (`_build/install/default/bin/cabol parse`, probes fed via `/dev/stdin` heredocs so nothing was written into the repo or corpus):
  - Probe A — FC05 `examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol` verbatim → **exit 0** (clean baseline; re-confirms the style guide's exit-0 claim for the canonical set).
  - Probe B — FC05 with the single statement of its `WHEN CONSTR 2 (RV-ADMIN-PK)` arm deleted → **exit 1**, `Syntax error … Unexpected end of input`. Emptying one arm of a parse-clean canonical file breaks it.
  - Probe D2 — artifact's exact PROCEDURE shape (empty `WHEN CONSTR 0` arm, two binds, `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.`), with FC05's pre-lock divisions as shell and a pre-lock-parseable guard (`IF WS-NOW IS NOT EQUAL TO 0`) substituted for the LOCK-only `IS NOT OMITTED` → **exit 1**, `Syntax error` (`/tmp/probeD2.log`).
  - Probe D — identical to D2 except `ACCEPT` as the arm's statement → **exit 0**, `Successfully parsed` (`/tmp/probeD.log`). This also route-demonstrates `EVALUATE MATCHING REDEEMER` on a bare identifier, the two-bind list, and `05 WS-ACCESS-TOKEN-NAME USAGE DATA.` in WORKING-STORAGE.
- No sanctioning authority exists for an empty arm: LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`, sha `e04afa5e…3c` re-verified) contains no EVALUATE; FC05:68-88 arms all carry statements; the pilot-accepted structural precedent CU-005 (`.cabol:118-160`, pilot-r1 verdict ACCEPT with a6_confirmed true — `reviews/pilot-r1/CU-005-…-cabol/REVIEW.md` read this session) gives every arm ≥1 statement.

Note: this is **not** the A6-evidence rejection. The route's recorded first
diagnostic (96:36, `Unknown keyword '0'`) comes from LOCK-sanctioned `USAGE
DATA TAG 0` (LOCK:10, identical line), and the artifact's other route-rejected
forms are equally sanctioned (`PROCEDURE DIVISION USING SCRIPT-CONTEXT.` —
LOCK:45/CBL-06, Probe E exit 1; `IS NOT OMITTED` — LOCK:47/CBL-13, absent from
the shipped lexer: `grep -n OMITTED src/parser/lexer.mll src/parser/parser.mly`
→ no matches). The empty arm is a distinct, unsanctioned form the pre-lock
route never even reaches — A6 says never credit an artifact carrying
unsanctioned constructs, so a6_confirmed is false.

**Exact correction** (single change, keeps everything else byte-identical):

1. Insert `ACCEPT` as the `WHEN CONSTR 0` arm's statement — after comment line
   144, before `WHEN OTHER` (line 145), at the same Area-B column as the
   arm's sibling statement (21 leading spaces, matching line 146's `REJECT`):

   ```
                  WHEN CONSTR 0 (WS-SENDER-PKH, WS-ACCESS-TOKEN-NAME)
      *    … (comment lines 135–144 unchanged — they are the CBL-26 gap record; keep them)
                     ACCEPT
                  WHEN OTHER
                     REJECT BECAUSE "WRONG REDEEMER"
               END-EVALUATE
   ```

2. Delete the now-dead `               ACCEPT` on line 148 (between
   `END-EVALUATE` and `ELSE`).

Sanction for the corrected shape: `ACCEPT` is a statement in the shipped
parser (`accept_statement` in `statement:`, `src/parser/parser.mly`; token at
line 96) and Probe D parses it in-arm at exit 0; LOCK:52 sanctions `ACCEPT`
inside a conditional branch; CBL-07 ("every path ends in ACCEPT; failures
REJECT BECAUSE") is satisfied per path — CONSTR 0 → ACCEPT, WHEN OTHER →
REJECT, omitted datum → REJECT. Post-correction the only route-rejected forms
left are the three LOCK-sanctioned locked-surface forms above (A6 evidence
class), and a6_confirmed becomes attainable on re-review.

### F-2 (class 5, license/provenance) — header lane token does not match coverage.jsonl (CBL-30(2))

Artifact line 11 reads `* lane: w1-cc-0207-cabol` (and line 15
`AUTHOR. "W1-CC-0207-CABOL".` mirrors it). Style guide CBL-30(2)
(`sections/cabol.md`, v1.1): "Lane ids are unit-based … **matching
coverage.jsonl**; the pilot's CC-row-based `pilot-cc-NNNN-cabol` header ids
are retired (S-9)." The ledger row read this session
(`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, CU-207 cabol entry)
carries `"lane": "w1-cu-207-cabol"` — unit-based. The header's `cc-0207`
token is row-based, i.e. the retired class, and does not match the ledger.

Mitigating evidence: the lane proactively disclosed the deviation in
LIMITATIONS.md ("lane token written verbatim as the ask pins it
(w1-cc-0207-cabol, row-based) rather than CBL-30(2)'s wave-<unit-slug> form —
the work order's explicit value wins"), so this is not a honesty finding. The
work order itself is not in the repo; I could not verify its pin. The mismatch
is wave-wide: sibling headers sampled this session (CU-001 `w1-cc-0001-cabol`,
CU-039 `w1-cc-0039-cabol`, CU-164 `w1-cc-0164-cabol`) all use the row-based
form while the ledger uses `w1-cu-NNN-<lang>` throughout.

**Exact correction** (per current authorities): line 11 → `* lane: w1-cu-207-cabol`;
line 15 → `AUTHOR. "W1-CU-207-CABOL".` (CU-005 precedent: AUTHOR mirrors the
lane token). Alternatively the controller may rule a wave-wide exemption
reconciling CBL-30(2) with the dispatched work orders and record it in the
style guide — that is a controller decision above this artifact, but the
artifact as it stands fails CBL-30(2)'s ledger-match requirement, so I record
it as a finding rather than silently crediting the WO claim.

## The six rubric classes

### 1. Fidelity — PASS (blocking class satisfied)

Full trace of every policy-bearing element of `faucet.hl` (read in full this
session) against the artifact and LIMITATIONS.md:

| Source (faucet.hl) | Disposition | Evidence |
|---|---|---|
| `spending faucet` (l.1) | purpose preserved: spending | artifact l.8 `* purpose: spending`; SPENDING-INFO `TAG 1` l.116 (= `ScriptInfo.spending_tag = 1`, `src/common/plutus_v3.ml:63`); no SCRIPT-PURPOSE per CBL-04/LD-C3; no purpose swap |
| `struct Datum { withdrawalAmount: Int; faucetTokenName: ByteArray }` (l.3-6) | declared | LINKAGE l.121-124: `FAUCET-DATUM USAGE DATA TAG 0 OPTIONAL` with `WITHDRAWAL-AMOUNT USAGE INTEGER`, `FAUCET-TOKEN-NAME USAGE DATA`; banner l.26-30 documents both fields; Constr 0 correct for a Helios struct |
| typed `datumIn: Datum` (l.18) — datum required | kept | l.132 `IF FAUCET-DATUM IS NOT OMITTED` / l.149-150 `ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47-55 shape verbatim) |
| `enum Redeemer { Withdraw { senderPkh: PubKeyHash; accessTokenName: ByteArray } }` (l.8-13) | dispatch kept | l.133-134 `EVALUATE MATCHING REDEEMER / WHEN CONSTR 0 (WS-SENDER-PKH, WS-ACCESS-TOKEN-NAME)`; Withdraw = Constr 0 correct (single variant, declaration order); bind targets l.91-92 (PIC X(28) for PubKeyHash per CBL-22; USAGE DATA for the variable ByteArray, see O-2); banner l.32-35 |
| SPV6 `else => false.trace("SPV6: ")` (l.59) | kept | l.145-146 `WHEN OTHER / REJECT BECAUSE "WRONG REDEEMER"`; banner l.45 |
| `const ACCESS_TOKEN_SYMBOL / FAUCET_TOKEN_SYMBOL = #` (l.15-16) | disclosed placeholders, no fabricated value | l.84-85 `PIC X(28) VALUE SPACES`; banner l.47-52; CBL-30(3) disclosed-placeholder alternative; datum relocation rejected with reason (trust-model change) in LIMITATIONS lane note — consistent with CBL-30(3)'s "where datum relocation would change the policy" clause |
| `ctx.get_current_validator_hash()` (l.20) | gap, recorded | no spelling exists anywhere on the sanctioned surface: grep for validator-hash/current_validator in GRAMMAR §6 + `src/parser/lexer.mll` → no matches; LIMITATIONS l.24 |
| `tx.outputs_locked_by(vHash)` (l.21), `.length == 1` (l.38) | gap, recorded | outputs is `03 FILLER USAGE DATA. *> outputs` (l.100); no output-address introspection, no list-length intrinsic (CBL-25); LIMITATIONS l.24 |
| `ctx.get_current_input().value` (l.22) | gap, recorded | LIMITATIONS l.26 |
| `outputs_sent_to(red.senderPkh)`, `.length >= 1` (l.37, 39), else `false.trace("SPV5: ")` (l.55-57) | gap, recorded | LIMITATIONS l.25; banner l.38-40, 60-62 |
| asset-class construction `MintingPolicyHash::new`/`AssetClass::new` (l.26-36) | gap, recorded | LIMITATIONS l.27-29 (per consuming leg) |
| SPV1 `faucetAssetValIn - faucetAssetValOut == withdrawalAmount` (l.40-41, 44) | gap, recorded | LIMITATIONS l.27; banner l.40-41 describes it accurately (spent minus continuing == withdrawal_amount) |
| SPV2 `txOutputsPkh.head` carries exactly `withdrawalAmount` (l.42, 45) | gap, recorded | LIMITATIONS l.28; banner l.41-43 says "first output to the sender" — faithful to `.head` |
| SPV3 `accessTokenPkhOut == 1` (l.43, 46) | gap, recorded, literal 1 preserved in the record | LIMITATIONS l.29; banner l.43-44 |
| SPV4 continuing output datum `Inline` + `Datum::from_data` + `datumOut == datumIn` (l.47-53) | gap, recorded | output inline-datum read + whole-record structural equality — both CBL-25 bullets; LIMITATIONS l.30; banner l.44-45 |
| `&&` conjunction of SPV1-4 (l.44-47) | subsumed | all four conjuncts individually recorded as not restated; no residual obligation |
| `.trace("SPVn")` labels | documented, not policy | banner l.37-45 preserves the labels as documentation; LIMITATIONS l.33 — "no CABOL counterpart" verified against the sanctioned surface: DISPLAY appears in no FC file or LOCK (grep this session) and is absent from the GRAMMAR floor |
| no signature, no time fence in source | correctly nothing restated | banner l.65-67; faucet.hl l.18-60 contains no sig/time check — verified by full read |

Net acceptance relation (CBL-28): LIMITATIONS l.31 states "strictly weaker
than the source — every source-accepted transaction is accepted, plus any
spend … whose datum decodes and whose redeemer is Withdraw, regardless of
SPV1-SPV5"; banner l.67-71 agrees. I verified the ⊆ direction analytically:
the source's preconditions (Constr-0 datum with Int+ByteArray fields; Constr-0
redeemer with 28-byte PubKeyHash + ByteArray; SPV1-5) are strictly stronger
than the artifact's (boundary-decodable datum of the declared shape; redeemer
Constr 0 with two fields binding to PIC X(28)/USAGE DATA). Posture rung (a)
expressible-subset faithful translation is the CBL-28 default and is correctly
claimed. No silent simplification found: every dropped leg has a LIMITATIONS
entry citing the CBL-25 class, and the cited "CU-005 gap precedent" is real
(CU-005 LIMITATIONS cabol section, read this session: "BID's
continuing-output checks inexpressible (output/value introspection, CBL-25)").

Gap genuineness stress-test (I tried to falsify "not expressible"): GRAMMAR §6
does list Data intrinsics (HEAD-LIST/TAIL-LIST/NULL-LIST/UN-CONSTR-DATA/
UN-MAP-DATA/SERIALISE-DATA…), and `FIELD-INDEX OUTPUTS` resolves
(`src/common/plutus_v3.ml:44`). But (i) no FC example and no corpus artifact
uses any of them (grep `HEAD-LIST|UN-CONSTR-DATA|FIELD-INDEX OUTPUTS` over
`examples/family/contracts/` + `examples/corpus-idiomatic/` → no matches),
(ii) CBL-25 explicitly makes "arbitrary Data introspection beyond the shipped
intrinsic catalogue and documented CALL spellings" a gap and "not a place to
improvise", (iii) there is no list-length intrinsic (CBL-25), (iv) there is no
current-validator-hash spelling at all — SPV5/SPV4/SPV1 cannot even identify
the continuing output, and (v) the locked surface has no typed TxOut/Value
shape (LOCK declares outputs `FILLER USAGE DATA`). The gap record stands.

### 2. Surface legality — FAIL (F-1); all other forms sanctioned

Per-form inventory judged by sanction (not route behavior, per the ask):

| Form (artifact lines) | Sanction |
|---|---|
| column-7 provenance banner ahead of IDENTIFICATION (l.1-12), A1 fields complete (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer) | CBL-02/CBL-03; identical placement in pilot-accepted CU-005 (l.1-12) |
| `CONTRACT-ID.` / `AUTHOR. "…"` / `DATE-WRITTEN. "…"` (l.13-16) | CBL-03 (FC01:2-4) |
| no `SCRIPT-PURPOSE.` with tagged LINKAGE; purpose in banner | CBL-04 + Phase 8 LD-C3 (HTML re-hashed `454ed2ab…f9bf4`, matches the style-guide pin; LD-C3 text extracted this session: "One inline, tagged LINKAGE record with ordered positional fields … Use TAG for a Plutus Data constructor alternative") |
| `ENVIRONMENT DIVISION. / CONFIGURATION SECTION. / COMPILER-TARGET. CARDANO-UPLC-V3.` (l.73-75) | CBL-05 (LOCK:3-5) |
| four divisions in fixed order, `END CONTRACT CU-207-HELIOS-FAUCET.` matching CONTRACT-ID (l.152) | CBL-01 |
| WS groups `01`/`05`, `WS-` prefix (l.79-92) | CBL-21 (FC03/FC05 shape) |
| `PIC X(28) VALUE SPACES` placeholder parameters (l.84-85) | CBL-30(3) DO — CU-084:50 precedent verified verbatim this session, incl. the `#151 VALUE-width check` banner note (CU-084:46-49 identical) |
| `05 WS-ACCESS-TOKEN-NAME USAGE DATA.` bind target (l.92) | no FC/LOCK letter, but CU-084 (r2-verified) `05 WS-POLICY-TOKENS USAGE DATA.` precedent + Probe D exit 0; see O-2 |
| tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` … `02 TX-INFO USAGE DATA TAG 0.` … 16 positional slots … `02 REDEEMER USAGE DATA.` … `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` / `03 FAUCET-DATUM USAGE DATA TAG 0 OPTIONAL.` (l.96-124) | CBL-09 + LOCK:10-43 — line-for-line the LOCK skeleton; TxInfo's 16 positions match LOCK's slot list exactly (validity-range/signatories left FILLER with `*>` comments since the source reads neither — "type the fields you use", CBL-09; CU-084:70-71 precedent verified); `USAGE INTEGER`/`USAGE DATA` datum leaves follow pilot-accepted CU-005 (HIGHEST-BID / ASSET-NAME) |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-named paragraph `VALIDATE-FAUCET.` (l.126-127) | CBL-06 (LOCK:45-46); CBL-20 |
| `IF FAUCET-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE "SPENDING DATUM IS REQUIRED" END-IF.` (l.132-151) | CBL-13 (LOCK:47-55; reason literal verbatim LOCK:54) |
| `EVALUATE MATCHING REDEEMER … WHEN CONSTR 0 (binds) … WHEN OTHER … END-EVALUATE` skeleton | CBL-14/CBL-15 + FC05:68-88 + pilot-accepted CU-005 (`EVALUATE MATCHING REDEEMER`, r1 ACCEPT) — **but the empty CONSTR-0 arm is F-1** |
| distinct `REJECT BECAUSE` literals; no C-family operators; no host-language paths in code; no COPY/imports/UPLC | CBL-07, CBL-12, CBL-24 (A7) — verified by full read |
| fixed-form columns: no tabs; every full-line `*` at col 7; divisions at col 8 | CBL-02 — verified mechanically (awk scan: zero violations) |

### 3. Idiomaticity — good, one defect (fixed by F-1)

Reads as the LOCK/CU-005/FC05 lineage the campaign established: banner
documents datum/redeemer shapes in the FC05:6-32 long form with positional
field lists; SPV labels preserved as documentation; gap comments inside the
arm explain exactly what the source additionally requires (the CBL-26 record,
in place). Paragraph verb-shaped, reason literals distinct and uppercase per
LOCK. The only non-idiomatic element is the empty arm (F-1) — with `ACCEPT`
in-arm the file is indistinguishable in register from CU-005's accepted shape.
No class-3 rewrite suggestions beyond F-1's correction.

### 4. Honesty — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md was audited, none credited a
priori: source-hash claim matches my independent `shasum` run; the CU-005 gap
precedent exists and says what is claimed; CU-084 precedents (VALUE SPACES
placeholder, FILLER validity-range/signatories) verified verbatim; CBL-25/26/
28/30 citations all real and correctly applied; the net-acceptance sentence is
present, directionally correct, and analytically verified; the "no CABOL
counterpart" trace claim survives the DISPLAY grep; placeholder symbols carry
no fabricated hex. LIMITATIONS discloses the lane's own judgment calls
(lane-token deviation, unreferenced symbol declarations, FILLER slots) — the
one deviation from the style guide (F-2) was self-reported, which is the
opposite of dishonesty. VERIFICATION.md's cabol entry is not fabricated: I
reproduced its exit code and first diagnostic byte-identically (class 6
below). No REJECT trigger.

### 5. License/provenance — FAIL on one header field (F-2); rest complete

Header carries all A1 fields; source-repo/commit/path/sha256 match the ask's
pin and my independent hash of the local pinned checkout; license MIT matches
units.jsonl and SOURCE.md (no GPL/AGPL concern, A8); base-commit matches the
pin and exists in history; `reviewer: queued` is correct for a round-1
artifact (CBL-30(1): filled only by the controller after ACCEPT). The lane
token is the one wrong field (F-2). Date discrepancy between SOURCE.md and the
header is observation O-1, not a finding.

### 6. Parse evidence — PASS

VERIFICATION.md records command (`dune exec cabol -- parse <artifact>` via
`_build/install/default/bin/cabol`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic. Reproduced this
session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol:96:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.cabol:96:36: Syntax error
  96 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
(exit 1)
```

First diagnostic line identical to VERIFICATION.md's and to the coverage.jsonl
row; same failure class as LOCK's documented pre-lock rejection
(`Unknown keyword '0'` at its TAG line — style guide A6 note). Line 96 is the
artifact's first locked-surface form; everything before it (VALUE SPACES,
USAGE DATA leaves) is pre-lock-parseable, consistent with LOCK failing at its
line 10. The rejection is sanctioned-form evidence, not a defect — but see
F-1 for why a6_confirmed is nevertheless false.

## Observations (non-blocking, no artifact change required)

- **O-1** SOURCE.md says "Translation date: 2026-09-23"; the header says `date: 2026-09-22` / `DATE-WRITTEN. "2026-09-22"`. The lane notes state the work order pinned 2026-09-22 (the ask's own reviewer identity also carries that date), and pilot-accepted CU-005 used the same pinned date. Controller may wish to harmonize SOURCE.md's wording wave-wide; the artifact follows its instruction.
- **O-2** `USAGE DATA` for the variable-length ByteArray leaf (l.123-124) and bind target (l.92) has no FC/LOCK letter but follows pilot-accepted CU-005 (ASSET-NAME "opaque USAGE DATA … no variable-length byte-string PIC on the locked surface"), r2-verified CU-084 (`WS-POLICY-TOKENS USAGE DATA`), and is route-legal (Probe D). It is also the fidelity-safe choice: a fixed-width PIC could reject source-valid token names. Decode behavior of USAGE DATA binds under the future locked compiler is untestable at base (recorded under "not checked").
- **O-3** Banner l.58-59 "no attested construct" is accurate as "none attested on the sanctioned surface" — GRAMMAR §6 lists Data intrinsics that no canonical example, LOCK, or corpus artifact uses, and CBL-25 forbids improvising with them (full analysis under class 1). No change needed; the phrase survives audit.
- **O-4** Withdraw = Constr 0 and Datum = Constr 0 follow Helios declaration-order encoding (single-variant enum; struct) — correct, and consistent with the cardalog lane's independent reasoning in the same LIMITATIONS file.
- **O-5** FILLER-ing TxInfo validity-range/signatories (l.105-106) is correct: the source reads neither (no time fence, no signature check — verified by full read of faucet.hl).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on artifact + local pinned `faucet.hl` → both match pins (`828daf70…`, `aff230e8…`).
2. Full read: artifact (152 lines), faucet.hl (61 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md (style guide incl. v1.1 CBL-27..30), LOCK fixture, FC05 ref.cabol, GRAMMAR §5/§6, CU-005 cabol artifact + its LIMITATIONS cabol section + its pilot-r1 REVIEW verdict header, CU-084 VALUE-SPACES and FILLER passages, Phase 8 LD-C3 extract.
3. `shasum -a 256` on LOCK (`e04afa5e…` ✓), PHASE8-DESIGN-ACTIONS.html (`454ed2ab…f9bf4` ✓ matches style-guide pin); `git cat-file -t 2c2700dcc…` → `commit`.
4. Parse gate reproduction: `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic as quoted in class 6 (log `/tmp/cu207-parse-out.txt`).
5. Route probes via `/dev/stdin` heredocs (no repo/corpus writes): A (FC05 verbatim → 0), B (FC05 emptied arm → 1), C (artifact PROCEDURE in FC05 shell → 1, error at the LOCK-only `OMITTED`), D2 (artifact arm shape, pre-lock guard → 1), D (ACCEPT-in-arm correction → 0), E (`PROCEDURE DIVISION USING SCRIPT-CONTEXT.` → 1, LOCK-only form). Logs `/tmp/probe{B,C,D,D2,E}.log`.
6. Source greps: `OMITTED` absent from shipped lexer/parser; `nonempty_list(statement)` in `when_constr_arm`/`when_other_clause` (parser.mly:1638-1668); `accept_statement` in `statement:`; FIELD-INDEX name map (plutus_v3.ml:41-58, spending_tag=1 at :63); validator-hash spellings → none; DISPLAY/HEAD-LIST/UN-CONSTR-DATA/FIELD-INDEX-OUTPUTS in canonical+corpus sets → none.
7. Column/tab discipline scan of the artifact (awk) → clean.
8. Ledger read (read-only): coverage.jsonl CU-207 rows (artifact sha, lane `w1-cu-207-cabol`, exit 1, diagnostic, state, review "queued (W1 round 1)"); units.jsonl CC-0207 row (category, MIT, disposition).
9. Sibling header lane tokens sampled (CU-001/CU-039/CU-164) → all `w1-cc-NNNN-cabol` (F-2 is wave-wide).

Disclosure: probe scratch logs and the parse-capture were written under /tmp
only; the sole repo writes are this dossier's REVIEW.md and SHA256SUMS. No
ledger, artifact, example, source, or corpus file was created, modified, or
executed.

## Not checked

- No compile/UPLC output or semantic run of the artifact: the base-commit route cannot parse the locked surface, and `dune build`/`make` are prohibited by the ask. Parse-level only.
- Future locked-compiler semantics for `TAG 0 OPTIONAL` boundary decode strictness and `USAGE DATA` bind targets — untestable at base; the net-acceptance "strictly weaker" verdict rests on the documented decode conventions (LOCK/CU-005) plus analysis, not execution.
- The dispatched work order's text (not in the repo): the lane's claims that it pinned `w1-cc-0207-cabol` and the 2026-09-22 header date could not be verified first-hand (F-2, O-1).
- Upstream GitHub state of gimbalabs/ppbl-2024-helios-examples@5903741: offline review; provenance rests on the hash-matched local pinned checkout (corpus protocol).
- Helios compiler behavior on faucet.hl (corpus code is never executed); Helios encoding facts (struct → Constr 0, enum order → tags, Option/SpendingScript layout) were reasoned from the pinned source and cross-checked against LOCK's documented `SpendingScript = Constr 1 [TxOutRef, Maybe Datum]` comment and plutus_v3.ml, not executed.
- The other four languages' artifacts in the unit directory and their VERIFICATION entries (per-artifact ask scope; only the cabol gate was re-run).
