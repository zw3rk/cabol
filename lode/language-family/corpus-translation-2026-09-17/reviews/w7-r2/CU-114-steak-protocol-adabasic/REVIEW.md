# W7 round-2 FINAL re-review — CU-114-steak-protocol x adabasic

**Verdict: ACCEPT** (accepted-pending-route; a6_confirmed true — FINAL at this round per L-5)
**a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure reproduced by me this session and logged in VERIFICATION.md)
**Corrections verified: F-1 correction applied-exactly (both record edits; see corrections_verified)**
**Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution direction (CLAUDE.md). Date 2026-09-30. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 2 (campaign plan T-21/L-5); the only prior round is w7-r1 (REVISE — confirmed by my own review-log.jsonl query; exactly one CU-114-adabasic entry).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.abas`
(sha256 `8c8a84e84ca78080b31d09e96b97a034bb104a160e5b369651dab9eaf398c20b`, re-verified this session, matches the ask's pin).
Corpus source of record: `steak_protocol/onchain/stakechain/stakechain_v1.py` @ STEAKProtocol/STEAKProtocol
aee5976e2fd2 (sha256 `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`, re-verified this session, **read in full, 731 lines**).

---

## Corrections verification (round-1 F-1 — one finding, two record edits)

1. **F-1 correction 1 (LIMITATIONS.md adabasic section, UpgradeProtocol bullet, line 57): applied-exactly.**
   The prescribed replacement text appears word for word: "net acceptance relation neither weaker nor
   stronger: strictly stronger on the four state-transition arms and the script-credential approval class
   (both reject here); strictly weaker on the upgrade leg for forged flattened datums whose UpgradeApproval
   names the attacker's key, which the artifact accepts and the source rejects (the source pins the datum to
   the nested StakeChainV1State shape, types.py:140-150, which this surface cannot spell)" (`LIMITATIONS.md:57`,
   read this session). Every citation inside it verified exact by my own reads: types.py:140-150 is exactly
   `class StakeChainV1State` (my grep: `140:class StakeChainV1State(PlutusData):`, fields :142-150).
2. **F-1 correction 2 (artifact header paragraph, .abas:129-141): applied-exactly.**
   (a) Opening is "Net acceptance relation: neither weaker nor stronger, each direction disclosed."
   (`.abas:129-130`). (b) The mandated replacement is present verbatim: "the source's condition for the
   pubkey-credential class of genuine state-shaped datums (:538-541; util.py:144-145); a forged flattened
   datum naming the attacker's key is accepted here and rejected by the source (nested params.upgrade_approval,
   types.py:54)" (`.abas:132-136`; the review's asterisks were emphasis, the words are verbatim).
   (c) The kept correct content stands: "and accepts nothing else; the source additionally accepts the four
   verified state transitions and script-credential approvals authorized by a matching withdrawal
   (util.py:146-147), every one of which the artifact rejects" (`.abas:136-139`). Every citation in the
   revised text verified exact by my own reads: source :538-541 (read), util.py:144-145 (pubkey arm — my awk:
   `144: if isinstance(owner, PubKeyCredential):` / `145: return owner.credential_hash in tx_info.signatories`),
   util.py:146-147 (script arm — `147: return StakingHash(owner) in tx_info.wdrl.keys()`), types.py:54
   (`upgrade_approval: Owner` inside StakeChainV1Params, my grep).
3. Revision scope is exactly the correction — nothing else moved: of the unit's companions, only the `.abas`
   and `LIMITATIONS.md` hashes changed vs round-1's recorded SHA256SUMS (`.abas` 40348ab9… → 8c8a84e8…;
   `LIMITATIONS.md` 0f0041b8… → 8296dbe7…); `SOURCE.md` (1bb2f639…), `VERIFICATION.md` (af14d4f6…) and the
   pascard sibling (0203b5ce…) are byte-identical to round-1's pins. The code body (`.abas:143-192`) matches
   the shape round-1 reviewed, shifted by the four header lines the rewrite added.

The revised paragraph is itself accurate (scored afresh): the artifact's only ACCEPT is under
`CASE UpgradeProtocol` with `REQUIRE ChainState.UpgradeApproval IN Ctx.Signers` (`.abas:181-185`), which is
exactly the source's pubkey-arm condition (owner_signed_tx, util.py:144-145); the weaker corner (forged
flattened datum naming the attacker's key, accepted here, rejected by the source's typed decode) and both
stronger directions (four transitions, script-credential approvals) are each correctly enumerated. This now
mirrors the unit's accepted pascard wording (`.pascard:126-139`, read this session) — the round-1
reconciliation is complete.

---

## Findings

### F-1 (round-1, class 4) — corrected as prescribed; no residual defect. Not a finding of this round.

### F-2 (this round, NEW — records precision, NON-BLOCKING; verdict not affected)

`utils/random.py` line-range citation is wrong: the adabasic records cite `utils/random.py:29-44` for
`weighted_sample`, but the file is 32 lines and the function spans **21-32**.

- Evidence: `CU-114-steak-protocol.abas:63-64` — "the weighted-sample slot leader … (compute_slot_leader
  :185-211; weighted_sample / utils/random.py:29-44)"; same range in `LIMITATIONS.md:55`.
- My own commands (read-only, corpus root): `wc -l …/steak_protocol/onchain/utils/random.py` → **32**;
  `grep -n "def weighted_sample" …` → **21** (function body 21-32, `return -1` at :32);
  `find . -name "random.py" -type f` → exactly one file, `./steak_protocol/onchain/utils/random.py`.
  The cited range 29-44 starts inside the function's loop tail (:29-32) and runs 12 lines past EOF.
- What is NOT affected (verified this session): the function is correctly identified by name and file; the
  characterization is correct (seeded weighted sample over holder weights, rng = elected-leader number +
  previous block hash + slot number, source :202-211); the *other* citations grounding the same gap are
  exact — `compute_slot_leader :185-211` (my read: def :185, return :211) and "applied :242-246"
  (source :242-246 is the `compute_slot_leader(...)` call); the gap itself is real, present in both the
  header (`.abas:90-104`) and LIMITATIONS (`:55`), and correctly grounded (ABA-13 loops, ABA-20 arithmetic);
  the policy rendering (fail-closed REJECT on `MineBlockUpdateStake`, `.abas:174-180`) is unaffected. The
  same unit's sibling lanes cite the correct start (`CU-114…clog:110` "utils/random.py:21-38";
  `CU-114…karda:101-102` "utils/random.py:21-35"), so the correct range is already in the unit's records.
- Materiality: this is a stale/approximate line number attached to a correctly-identified thing — the same
  genus as the recorded-but-shifted diagnostic line number the ask explicitly directs me not to judge
  ("judge the state, not the stale line number"), except this range was never true for this file version.
  It is none of the rubric's class-4 REJECT triggers (no overstated fidelity — the net-relation direction
  is now correct; no missing limitation — the gap is recorded; no fake verification data — VERIFICATION.md
  does not cite random.py, and its gate reproduces). It does not meet the round-2 bar of "a defect serious
  enough to block acceptance" (L-5), so it does not drive a REVISE.
- Exact correction (for the controller's acceptance record; records-only, no policy text change):
  in `CU-114-steak-protocol.abas:64` and `LIMITATIONS.md:55`, change "utils/random.py:29-44" to
  "utils/random.py:21-32".

Note on provenance: round-1's review asserted "utils/random.py:29-44. All accurate" (r1 REVIEW.md:122) —
that cross-file audit item was wrong; this round's own re-audit of every other cross-file citation found
all the rest exact (see checks 8-10). The artifact, not the prior review, is what is scored here.

---

## Six rubric classes (scored afresh, fresh eyes)

### 1. Fidelity (blocking) — PASS

Source walked in full (731 lines, my own read). Every policy-bearing element is either mapped or recorded:

- Purpose: spending — the source's only purpose fetch is `get_spending_purpose` (stakechain_v1.py:543);
  mapped to `SPENDING CONTEXT Ctx` (`.abas:148`), the LD-A3 mapping used by accepted precedents (CU-105,
  CU-112, both read/verified this session). Purpose never swapped. Multi-script split recorded (SOURCE.md
  karda note; the auth-NFT mint policy is a sibling script, off this row's subject).
- Typed state decode → `DIM ChainState AS StakeChainState = Ctx.Datum` (`.abas:152`); the flattening
  stand-in and its single consumed field are fully disclosed (`.abas:106-127`, LIMITATIONS:58).
- All five redeemer constructors present by name (`.abas:155,163,169,174,181`; source CONSTR_IDs 2-6 at
  :14-58 — verified by my read); `CASE ELSE` REJECT "unsupported redeemer" mirrors the source's own
  else-arm `assert False, "Invalid redeemer"` (:729-730).
- UpgradeProtocol arm (source :538-541) → `REQUIRE ChainState.UpgradeApproval IN Ctx.Signers`
  (`.abas:184`), ABA-15 typed membership. Audited against util.py myself: `owner_signed_tx` (util.py:143-149)
  is exactly `owner.credential_hash in tx_info.signatories` for the PubKeyCredential class (:144-145) and
  `StakingHash(owner) in tx_info.wdrl.keys()` for ScriptCredential (:147); `check_owner_signed_tx`
  (util.py:166-168) wraps it. The script-credential arm's drop is honestly recorded (LIMITATIONS:57,
  `.abas:120-127`). Net-relation wording defect → corrected this round (see above).
- The four state-transition arms (RegisterStake :560-603, DeregisterStake :604-631, UpdateStake :632-669,
  MineBlockUpdateStake :670-728) fail closed, one keyed REJECT each (`.abas:162,168,173,180`) — ABA-22 rung
  (b), the CU-017/CU-103 ladder shape. I re-verified each arm's owed sub-policies against my own source
  read; the gap inventory in LIMITATIONS:50-61 covers them all: index-based resolution and continuation
  decode (:545-558 incl. the 15000-byte bound :558); value arithmetic (:266-311); auth-NFT mint/burn/no-mint
  (:506-530); holder-list surgery + skip_holders (:314-421, len(id)<=5 at :329); sha2_256 block hash
  (:176-180) and commit-reveal (verify_commited_signature util.py:181-186 — verified myself:
  `sha2_256(secret) == commited` at :184, `sha2_256(message + secret) == signature` at :185);
  weighted-sample election (utils/random.py:21-32 — function correct, range miscited → F-2); validity
  containment (make_ex_range :70-80, check_slot_of_tx :83-108); numeric bounds (:570-573, :589-595,
  :718-720, :455-456, :251-253); redeemer payload unreadability (ABA-12).
- `check_integrity` imported but never called (:6) — my own grep: single hit, line 6, import only. The
  LIMITATIONS claim (:61) is true.
- Every stakechain_v1.py line-range citation in the header audited against my own read; all ~30 exact
  (see checks 8-10). One auxiliary cross-file range wrong → F-2 (non-blocking, corrected value stated).

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned: `CONTRACT FamilySteakChain` / `TARGET PlutusV3` /
`USES StakeChainStateV1` / `VALIDATOR StakeChain` / `SPENDING CONTEXT Ctx` / apostrophe comments /
`DIM … AS … = …` / `SELECT CASE REDEEMER` + `CASE <Name>` + `CASE ELSE` + `END SELECT` / `REQUIRE … IN …` /
`ACCEPT` / `REJECT "…"` / `END VALIDATOR` / `END CONTRACT`. Verified against the locked fixture (read this
session; sha256 `964b9604…`, matches the style-guide pin) and against the Phase 8 authority HTML myself
(my grep found `SELECT CASE REDEEMER`, `REJECT "unsupported redeemer"`, `SPENDING CONTEXT` — 11 total
occurrences across the four probed forms). My own forbidden-vocabulary grep over the artifact found no
`WITH`, no `MATCH`, no `TRANSACTION_*`, no loops (`FOR EACH`/`WHILE`/`DO`), no `CONST`, no `*>`/`REM`,
no `TYPE`/`ENUM`/`CHOICE`, no `AND`/`OR` operators, no invented context fields — the only matches were the
sanctioned `Ctx.Datum`/`Ctx.Signers` spellings and a header comment naming the two sanctioned context
members. The `USES X…V1` datum-module stand-in and the `DIM … AS X` spelling are accepted campaign
convention — verified in the bytes myself: CU-103 `.abas:93` `USES PoolStateDatumV1` (w4-r1 ACCEPT),
CU-105 `USES ListingDatumV1` (w2-r1 ACCEPT, read this session), CU-214 (w5-r1 ACCEPT), CU-038
(w1-r2 ACCEPT) — verdicts confirmed from review-log.jsonl by my own query. The parse rejection at
`TARGET PlutusV3` is the expected pre-lock route behavior (ABA-03: pre-lock wants the dotted
`Cardano.PlutusV3`), reproduced below — evidence, not a defect.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical family: CU-103/CU-017's fail-closed ladder plus CU-105's expressible arm — the
right composition for this source. Naming per ABA-17 (`FamilySteakChain`, `StakeChain`, `Ctx`,
`ChainState`, `UpgradeApproval`); one statement per line, four-space indents per level, apostrophe rationale
comments inside each arm (ABA-18); REJECT messages lowercase, one per leg, matching CU-017's accepted
messages; `REQUIRE` plain, `REJECT` quoted (ABA-06); explicit totality via `CASE ELSE` (ABA-12). No
non-idiomatic-but-legal constructs found.

### 4. Honesty (blocking) — PASS, one non-blocking precision finding (F-2)

Every testable SOURCE.md/LIMITATIONS.md claim audited (see checks); none fabricated. The lane
uncertainties section is candid (parse not run in-lane, work-order interlock, stand-in posture "not a
tested property" — LIMITATIONS:63; the verification chain is coherent: lane did not run the parser →
controller ran and recorded it → I reproduced it). The round-1 honesty defect (net-relation direction) is
corrected exactly and accurately. The single NEW defect is F-2 (wrong auxiliary line range for a correctly
identified function) — not in the rubric's class-4 REJECT categories and not materially misleading; the
correct range is cited by two sibling lanes of the same unit. VERIFICATION.md's data is genuine and
reproduces (check 4). F-2 is recorded with its exact correction for the controller's acceptance record.

### 5. License/provenance (blocking) — PASS

Header (`.abas:1-12`) carries all A1 fields: unit id, corpus row CC-0114, repo, commit, path, source sha256
(verified by me), license `unknown`, purpose `spending`, base commit (matches the ask and units.jsonl),
date, lane, reviewer. Lane field `w7-cu-0114-adabasic` matches the W7 sibling convention exactly (my grep of
five siblings: `w7-cu-0043-adabasic` … `w7-cu-0057-adabasic`). Reviewer field is the glossed-queued form —
correct for an unaccepted artifact (round-1 was REVISE); my convention survey re-run: 125 bare
`' reviewer: queued` + 29 glossed — both established. License `unknown` records the corpus record verbatim
(units.jsonl CC-0114 `"license": "unknown"`, PROMOTED 2026-09-23 by explicit user decision with the ruling
text in the `reason` field — read by me this session): no invention, upgrade, or omission; the underlying
license question was settled by the user and is not judged here, per the ask. SOURCE.md row data matches the
ask and units.jsonl (commit/path/sha256/title/category/wave all agree with the ledger row I read).

### 6. Parse evidence (blocking) — PASS (reproduced by me this session)

VERIFICATION.md records the adabasic gate: command, exit 1, mechanical state parse-rejected-route-prelock,
diagnostic `[ABAS-E2101] TARGET requires a dotted target name`. Its recorded line number `:140:1` is the
pre-revision number (the header rewrite added four lines; `TARGET PlutusV3` now sits at `.abas:144`) —
exactly the comment-shift case the ask anticipates ("judge the state, not the stale line number"); the
state, error code, and failing form are identical. My own reproduction (checks run, item 4): exit 1,
`…CU-114-steak-protocol.abas:144:1: [ABAS-E2101] TARGET requires a dotted target name` — identical to the
ask's stated expectation for the current bytes. The A6 evidence pattern is complete.

### A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is sanctioned (fixture + Phase 8 authority
grep + style guide + accepted precedents — class 2); (b) the parse failure is reproduced by me this session
and logged in VERIFICATION.md (class 6). The artifact qualifies for **accepted-pending-route** upon
acceptance; the route will be re-gated when the pre-lock routes are replaced by the locked-surface routes.

### Verdict

**ACCEPT (accepted-pending-route, a6_confirmed true) — FINAL at this round.** The round-1 correction was
applied exactly and is itself accurate; the artifact scores afresh with zero blocking findings across the
six classes. One new non-blocking records-precision finding (F-2) is recorded above with its exact one-line
correction (change `utils/random.py:29-44` to `utils/random.py:21-32` at `.abas:64` and LIMITATIONS.md:55)
for the controller's acceptance record; proportionate treatment per the ask's own stale-line-number
principle, and far below the L-5 round-2 bar ("a defect serious enough to block acceptance").

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol; corpus files read-only)

1. `shasum -a 256` on the artifact → `8c8a84e84ca78080b31d09e96b97a034bb104a160e5b369651dab9eaf398c20b`
   (matches the ask's pin).
2. `shasum -a 256` on the pinned corpus source + fixture + all unit companions (current values recorded in
   this dossier's SHA256SUMS; the corpus source → `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`,
   matching the ask's pin and units.jsonl; the locked fixture → `964b9604…`, matching the style-guide pin;
   the pascard sibling/SOURCE.md/VERIFICATION.md → byte-identical to round-1's recorded pins, proving the
   revision was confined to the two files the correction named).
3. Full read of `stakechain_v1.py` (731 lines) + full read of `types.py:1-160`, `util.py:140-190`,
   `utils/random.py` (all 32 lines), all from the pinned corpus snapshot.
4. `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.abas`
   (run from /Users/angerman/Projects/zw3rk/cabol, binary as found — symlink resolved to
   `_build/default/src/adabasic/adabasic_main.exe`; no build run) → **exit 1**; first diagnostic:
   `/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.abas:144:1:
   [ABAS-E2101] TARGET requires a dotted target name`.
5. `grep -n "check_integrity" <pinned stakechain_v1.py>` → single hit, line 6 (import only).
6. `grep -c "SELECT CASE REDEEMER|REJECT \"unsupported redeemer\"|REJECT \"refund is unavailable\"|SPENDING CONTEXT"` +
   targeted greps on `PHASE8-DESIGN-ACTIONS.html` → 11 total; `SELECT CASE REDEEMER`,
   `REJECT "unsupported redeemer"`, `SPENDING CONTEXT` all present in the authority itself.
7. Forbidden-vocabulary grep on the artifact (`WITH|MATCH|TRANSACTION_|FOR EACH|WHILE|DO|CONST|REM |*>|TYPE|ENUM|CHOICE|AND|OR|Ctx.[A-Z][a-z]`)
   → no pre-lock forms; only sanctioned `Ctx.Datum`/`Ctx.Signers` and a comment naming them.
8. types.py exact-line greps: `Owner = Union…` :4; `class StakeChainV1Params` :35 (fields :38-60, the 12
   listed params match — `upgrade_approval: Owner` at :54); `StakeHolderRegistrations` :64;
   `CoreChainState` :73; `ProducerState` :89; `class StakeChainV1State` :140 (6 fields, :140-150).
9. util.py exact-line pins: `owner_signed_tx` :143-149 (pubkey :144-145, script :146-147, else :148-149);
   `check_owner_signed_tx` :166-168; `verify_commited_signature` :181-186 (asserts at :184/:185).
10. utils/random.py: `wc -l` → 32; `grep -n "def weighted_sample"` → :21; `find . -name "random.py"` →
    one file. Basis of F-2.
11. Ledger queries (read-only): `units.jsonl` CC-0114 row (license record, PROMOTION ruling text, pin —
    all match SOURCE.md/header); `review-log.jsonl` CU-114-adabasic → exactly one prior entry (w7-r1 REVISE,
    a6 true); precedent verdicts re-extracted by my own query: CU-017 pilot-r2 ACCEPT, CU-038 w1-r2 ACCEPT,
    CU-105 w2-r1 ACCEPT, CU-112 pilot-r2 ACCEPT, CU-103 w4-r1 ACCEPT, CU-214 w5-r1 ACCEPT.
12. Precedent artifact bytes read this session: CU-103 `USES PoolStateDatumV1` (`.abas:93`), CU-105
    `USES ListingDatumV1`; the CU-114 pascard sibling's net-relation paragraph (`.pascard:120-139`).
13. Convention surveys: reviewer line (`grep -h "^' reviewer:" …/*/*.abas` → 125 bare / 29 glossed);
    W7 lane fields (`w7-cu-NNNN-adabasic`).
14. `git log --oneline -3 -- <artifact>` (read-only) → revision applied via commit 0a6db8879
    "campaign(w7): revise r1 applied — 31/31 lanes".

## Not checked

- The other four languages' routes/artifacts of this unit (cabol/pascard/karda/cardalog) — out of scope for
  this cell; their sections of the shared records were read as claims only, credited where independently
  verified (e.g. F-2's sibling-range evidence, the pascard net-relation wording), never as proof about the
  adabasic artifact's bytes.
- The translator self-report (not in the repo; not reconstructed, per plan §9 bias control). SOURCE.md and
  LIMITATIONS.md were audited as controller-assembled claims, credited only where independently verified
  above.
- `waves/W7-makeup-selection.md` and the controller's "5/5 provenance_ok" claim (SOURCE.md:16) — not needed
  for this cell's verdict; the adabasic-relevant provenance was independently re-verified (checks 1, 2, 11).
- No `dune build` / `make` was run (per the ask); the `_build/install/default/bin/adabasic` binary ran as
  found and produced the expected diagnostic, so no staleness finding arises.
- No corpus code was executed (read-only law); corpus files were only read and hashed.
- The round-1 dossier's own reasoning was not credited as proof; its one auditable cross-file claim that
  failed re-verification (`utils/random.py:29-44`) is documented as F-2 and scored against the artifact,
  which carries the defect.
