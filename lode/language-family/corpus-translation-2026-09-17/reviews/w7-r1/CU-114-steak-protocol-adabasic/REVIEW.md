# W7 round-1 senior review — CU-114-steak-protocol x adabasic

**Verdict: REVISE** (one finding, class 4 honesty-precision; exact correction below)
**a6_confirmed: true** (every locked-surface form authority-sanctioned; parse failure reproduced and logged)
**Reviewer:** GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth-substitution direction (CLAUDE.md). Date 2026-09-30. Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1 (campaign plan T-21); no earlier review round exists for this cell (verified: review-log.jsonl has no CU-114-adabasic entry before this one).

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.abas`
(sha256 `40348ab95333acd44b254228deadf54c3edc3c88ec0a95df2bdd8a4c8c3bef71`, re-verified this session).
Corpus source of record: `steak_protocol/onchain/stakechain/stakechain_v1.py` @ STEAKProtocol/STEAKProtocol
aee5976e2fd2 (sha256 `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5`, re-verified this
session, read in full, 731 lines).

---

## Finding

### F-1 (class 4 — honesty: net-acceptance claim overstated; REVISE)

The adabasic records claim the artifact's acceptance set is **strictly stronger** than the source's:

- `LIMITATIONS.md:57` — "…script-credential approvals reject at the DIM; net acceptance relation
  **strictly stronger than the source**."
- `CU-114-steak-protocol.abas:129-133` — "' Net acceptance relation: **strictly stronger**. The artifact
  accepts a transaction only under the UpgradeProtocol arm when the state datum's upgrade approval is a
  pubkey credential whose hash signed — **the source's exact condition for that class** (:538-541;
  util.py:144-145)".

That is not the source's exact condition, and the relation is not strictly stronger. The accept path
(`.abas:177-181`: `CASE UpgradeProtocol / REQUIRE ChainState.UpgradeApproval IN Ctx.Signers / ACCEPT`)
evaluates over the **flattened stand-in datum** (`.abas:141,148`; disclosed at `.abas:106-127` and
`LIMITATIONS.md:58`): `UpgradeApproval` is a *top-level* field of the stand-in, whereas in the source it is
`params.upgrade_approval`, nested two levels inside `StakeChainV1State` (types.py:140-150; the nested
`upgrade_approval: Owner` sits at types.py:54 inside `StakeChainV1Params` at :35). Consequently there is a
transaction class the artifact **accepts** and the source **rejects**: a spend whose datum decodes as the
flattened stand-in naming the attacker's own key in `UpgradeApproval`, signed by the attacker, under the
UpgradeProtocol redeemer — the artifact accepts it; the source rejects it because its typed state argument
fails to decode as the nested `StakeChainV1State`. Byte-level, the relation is therefore **neither weaker
nor stronger** (strictly stronger on the four transition arms and the script-credential approval class;
strictly weaker on the upgrade leg's forged flattened-datum class).

The unit's own records prove the lane/controller knew this frame and applied it to the identical design
decision in the sibling language: `CU-114-steak-protocol.pascard:128-139` — "Net acceptance relation
against the source … **neither weaker nor stronger** overall, each direction disclosed. Strictly stronger:
… **Strictly weaker: a transaction whose spent output carries a forged flattened datum whose
upgrade_approval field names the attacker's own key is accepted by the UpgradeProtocol branch while the
source rejects it**"; the pascard section of the same `LIMITATIONS.md` (:31) carries the same concession.
The accepted adabasic precedent that keeps an accept path, CU-105 (W2 r1 ACCEPT,
`CU-105-…-marketplace.abas:50-57`), likewise states "neither weaker nor stronger overall" with each
direction disclosed. The reject-all precedents whose "strictly stronger" claims were correct (CU-103
`.abas:84-89`, CU-214 `.abas:75-82`) have no accept path, so no such corner can exist for them; CU-114
adabasic is the first adabasic artifact combining an accept path with a flattened (not shape-mirroring)
stand-in datum, and it claimed strict strength without the caveat.

Not REJECT: the verification data is genuine and reproduces (parse gate below), the flattening driver is
disclosed in the same section, and the accept condition itself is described precisely — the defect is the
direction of the mandated net-relation sentence (ABA-22 requires a true weaker/stronger/neither
statement; the pilot-t17 CU-017-cardalog false "fail-closed" claim was corrected the same way, by
rewording, in a REVISE round).

**Exact correction** (records-only; no policy text change is required — the artifact's code, posture, and
per-leg disclosures are otherwise accurate):

1. `LIMITATIONS.md` adabasic section, the UpgradeProtocol bullet (line 57): replace "net acceptance
   relation strictly stronger than the source" with the pascard-mirroring wording — "net acceptance
   relation neither weaker nor stronger: strictly stronger on the four state-transition arms and the
   script-credential approval class (both reject here); strictly weaker on the upgrade leg for forged
   flattened datums whose UpgradeApproval names the attacker's key, which the artifact accepts and the
   source rejects (the source pins the datum to the nested StakeChainV1State shape, types.py:140-150,
   which this surface cannot spell)".
2. `CU-114-steak-protocol.abas` header paragraph (lines 129-137): change the opening to "Net acceptance
   relation: neither weaker nor stronger, each direction disclosed." and replace "the source's exact
   condition for that class" with "the source's condition for the pubkey-credential class of *genuine
   state-shaped datums*; a forged flattened datum naming the attacker's key is accepted here and rejected
   by the source (nested params.upgrade_approval, types.py:54)". Keep the existing correct content about
   the four transitions and the script-credential class.

Unit-level note for the controller (reconciliation, per the W7 ask): after the correction, all languages
of CU-114 that keep the upgrade arm expressible state the same two-direction relation; the pascard cell
already does. This is not a posture divergence (both lanes kept the pubkey upgrade arm expressible) — it
is a claim-accuracy divergence, resolved by the correction above.

---

## Six rubric classes

### 1. Fidelity (blocking) — PASS, one recording imprecision carried as F-1 (class 4)

Source walked in full (731 lines). Every policy-bearing element is either mapped or recorded:

- Purpose: spending — source's only purpose fetch is `get_spending_purpose` (stakechain_v1.py:543);
  mapped to `SPENDING CONTEXT Ctx` (.abas:144), the LD-A3 mapping used by every accepted precedent
  (CU-105 `.abas:26-27`, CU-112 `.abas:21-26`).
- Typed state decode → `DIM ChainState AS StakeChainState = Ctx.Datum` (.abas:148), CU-112's mapping.
- All five redeemer constructors present by name (.abas:151,159,165,170,177; source CONSTR_IDs 2-6 at
  :14-58); `CASE ELSE` REJECT "unsupported redeemer" mirrors the source's own else-arm
  `assert False, "Invalid redeemer"` (:729-730).
- UpgradeProtocol arm (source :538-541, the only check being `check_owner_signed_tx`) →
  `REQUIRE ChainState.UpgradeApproval IN Ctx.Signers` (.abas:180), ABA-15 typed membership. Audited
  against util.py: owner_signed_tx (util.py:143-149) is exactly `owner.credential_hash in
  tx_info.signatories` for the PubKeyCredential class — read and verified this session; the
  ScriptCredential class (`StakingHash(owner) in tx_info.wdrl.keys()`, util.py:147) is honestly recorded
  as rejecting at the DIM (LIMITATIONS.md:57, .abas:120-127). Net-relation wording defect → F-1.
- The four state-transition arms (RegisterStake :560-603, DeregisterStake :604-631, UpdateStake :632-669,
  MineBlockUpdateStake :670-728) fail closed, one keyed REJECT each (.abas:158,164,169,176) — ABA-22
  rung (b), the CU-017/CU-103 ladder shape. I verified each arm's owed sub-policies against the source
  and the gap inventory in LIMITATIONS.md:48-61 covers them all: index-based input/output/ref-input
  resolution and continuation-datum decode (:545-558 incl. the 15000-byte output bound :558); value
  arithmetic (register fee :287-302, reward :266-284, preservation :305-311); auth-NFT mint/burn/no-mint
  (:506-530); holder-list surgery + skip_holders (:314-421, incl. the len(id)<=5 bound at :329);
  sha2_256 block hash (:176-180) and commit-reveal (:255-263, util.py:181-186 — read and verified:
  sha2_256(secret)==commited, sha2_256(message+secret)==signature); weighted-sample election
  (utils/random.py:29-44 — read and verified); whole-range validity containment (make_ex_range :70-80,
  check_slot_of_tx :83-108); numeric bounds (:570-573, :589-595, :718-720, :455-456, :251-253); redeemer
  payload unreadability (ABA-12). check_valid_stake_holder (:111-132) is unreachable because the stake
  holder datum is input/output-indexed — covered by the resolution gap and spelled out in the header
  comments (.abas:32-41).
- `check_integrity` imported but never called (:6) — my own grep: single hit, line 6, import only; the
  LIMITATIONS claim (:61) is true, and the contrast with CU-105/CU-103 (whose sources *did* call it) is
  accurate per those artifacts' headers (CU-105 `.abas:28-29`).
- Every cross-file citation in the header audited: types.py:4 (Owner union), :35-61 (V1Params, all 12
  fields listed match), :64-69, :72-85, :88-101, :140-150 (class at :140 exactly, fields match);
  util.py:143-149/:166-168/:181-186; utils/random.py:29-44. All accurate.
- All ~30 source line-range citations in the header comments spot-checked against the file read; none
  misquoted.

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned: `CONTRACT FamilySteakChain` / `TARGET PlutusV3` /
`USES StakeChainStateV1` / `VALIDATOR StakeChain` / `SPENDING CONTEXT Ctx` / apostrophe comments /
`DIM … AS … = …` / `SELECT CASE REDEEMER` + `CASE <Name>` + `CASE ELSE` + `END SELECT` /
`REQUIRE … IN …` / `ACCEPT` / `REJECT "…"` / `END VALIDATOR` / `END CONTRACT`. Verified against the
locked fixture (read; sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
matches the style-guide pin) and against the Phase 8 authority HTML itself (my grep found
`SELECT CASE REDEEMER`, `REJECT "unsupported redeemer"`, `REJECT "refund is unavailable"`, and
`SPENDING CONTEXT Ctx` in PHASE8-DESIGN-ACTIONS.html). No pre-lock forms (no `WITH`, no `MATCH`,
no `TRANSACTION_*` builtins, no loops, no `*>` comments), no cross-language leakage. The
`USES StakeChainStateV1` datum-module stand-in and the `USES X…V1 / AS X` DIM spelling are the accepted
campaign convention (CU-103 `.abas:74,93,100`; CU-038 `.abas:64-71,75,82`, whose header states the
pattern explicitly; CU-105 `.abas:43-48,61,68`; CU-214 `.abas:36-42,86,94`). The parse rejection at
`TARGET PlutusV3` is the expected pre-lock route behavior (style guide ABA-03: pre-lock wants the dotted
`Cardano.PlutusV3`), reproduced below — evidence, not a defect.

### 3. Idiomaticity (quality) — PASS

Reads like the canonical family: shape is CU-103/CU-017's fail-closed ladder plus CU-105's expressible
arm, which is exactly the right composition for this source. Naming per ABA-17
(`FamilySteakChain`, `StakeChain`, `Ctx`, `ChainState`/`StakeChainState`, `UpgradeApproval`); one
statement per line, four-space indents per level, apostrophe rationale comments inside each arm
(ABA-18); REJECT messages lowercase and one-per-leg, matching CU-017's accepted messages
(".abas:48,57,63" vs CU-114 ".abas:158,164,169,176"); `REQUIRE` plain, `REJECT` quoted (ABA-06). No
non-idiomatic-but-legal constructs found.

### 4. Honesty (blocking) — one finding (F-1), otherwise PASS

Every testable SOURCE.md/LIMITATIONS.md claim audited (see checks); none fabricated. The lane
uncertainties section is candid (parse not run in-lane, work-order interlock, stand-in posture "not a
tested property"). The single honesty defect is the direction of the mandated net-acceptance sentence
(F-1) — an overstatement contradicted by the same unit's pascard records. Not fabrication; campaign
precedent (pilot-t17's CU-017-cardalog false fail-closed claim) corrects this class by REVISE.

### 5. License/provenance (blocking) — PASS

Header (.abas:1-12) carries all A1 fields: unit id, corpus row CC-0114, repo, commit, path, source
sha256 (verified), license, purpose, base commit, date, lane, reviewer. Key spelling and ordering match
the accepted campaign convention (CU-017/105/112/214 headers use the same lowercase keys; 125 of 154
adabasic artifacts write bare `' reviewer: queued` and 29 the glossed form — both established).
`reviewer: queued` is correct for a first-round artifact (no earlier CU-114-adabasic review exists in
review-log.jsonl). License `unknown` records the corpus record verbatim (units.jsonl CC-0114:
`"license": "unknown"`, PROMOTED 2026-09-23 by explicit user decision with the ruling text in the
`reason` field) — the disclosure is correct and no license was invented or upgraded; per the ask, the
underlying license question was settled by the user on 2026-09-30 and is not judged here. SOURCE.md row
data matches the ask and units.jsonl.

### 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md records the adabasic gate: exit 1, mechanical state parse-rejected-route-prelock,
diagnostic `…CU-114-steak-protocol.abas:140:1: [ABAS-E2101] TARGET requires a dotted target name`.
I reproduced it myself this session (command and output under "checks run", item 4): identical exit,
identical first diagnostic line, at the locked `TARGET PlutusV3` (.abas:140) — the A6 evidence pattern.

### A6 determination

a6_confirmed = **true**: (a) every locked-surface form used is sanctioned (fixture + Phase 8 authority +
style guide — verified, class 2 above); (b) the parse failure is reproduced by me and logged in
VERIFICATION.md. The artifact qualifies for accepted-pending-route upon acceptance; the REVISE verdict
sends it back first for the F-1 records correction.

---

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `40348ab95333acd44b254228deadf54c3edc3c88ec0a95df2bdd8a4c8c3bef71`
   (matches the ask's pin).
2. `shasum -a 256` on
   `…/repositories/STEAKProtocol/STEAKProtocol/aee5976e2fd2/steak_protocol/onchain/stakechain/stakechain_v1.py`
   → `31b9aaabf08d4847dad92a9e94d1a389c4f81ade488e70c0b9a7bb7cc998fdd5` (matches the ask's pin; file
   read in full).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches the style-guide pin).
4. `_build/install/default/bin/adabasic parse
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-114-steak-protocol/CU-114-steak-protocol.abas`
   → exit 1; output: `…CU-114-steak-protocol.abas:140:1: [ABAS-E2101] TARGET requires a dotted target
   name` — identical to VERIFICATION.md's recorded gate.
5. `grep -n "check_integrity" <pinned stakechain_v1.py>` → single hit, line 6 (import only).
6. Read (not executed) corpus cross-files to audit header claims: `types.py` (1-160), `util.py`
   (140-190), `utils/random.py` (1-50); line-range re-verification greps on types.py.
7. `review-log.jsonl` query for CU-017/038/103/105/112/214/114 × adabasic → precedents' verdicts
   (CU-017 pilot-r2 ACCEPT; CU-038 w1-r2 ACCEPT; CU-105 w2-r1 ACCEPT; CU-103 w4-r1 ACCEPT; CU-112
   pilot-r2 ACCEPT; CU-214 w5-r1 ACCEPT); no pre-existing CU-114-adabasic entry.
8. Grep of `PHASE8-DESIGN-ACTIONS.html` for `SELECT CASE REDEEMER`, `REJECT "…"`, `SPENDING CONTEXT`.
9. Campaign reviewer-line survey: `grep -h "^' reviewer:" examples/corpus-idiomatic/…/*/*.abas` →
   125 bare `queued`, 29 glossed.
10. `units.jsonl` CC-0114 row read (license record, promotion ruling, pin) — matches SOURCE.md/header.
11. Read precedent artifacts in full or shape: CU-017, CU-038, CU-103, CU-105, CU-112, CU-214 `.abas`;
    read the CU-114 pascard artifact's net-relation paragraph (`.pascard:126-139`).
12. `ls` of the corpus stakechain directory → `stakechain_auth_nft.py` exists (SOURCE.md's karda note).

## Not checked

- The other four languages' routes/artifacts of this unit (cabol/pascard/karda/cardalog) — out of scope
  for this cell; their VERIFICATION.md entries were read but not re-executed and are not credited as
  proof of anything about the adabasic artifact.
- The translator self-report (not in the repo; not requested or reconstructed, per plan §9 bias
  control). SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims, credited only where
  independently verified above.
- `waves/W7-makeup-selection.md` and the controller's "5/5 provenance_ok" claim (SOURCE.md:16) — not
  needed for this cell's verdict; the adabasic-relevant provenance was independently re-verified
  (checks 1, 2, 10).
- No dune build / make was run (per the ask); the `_build/install/default/bin/adabasic` binary ran as
  found and produced the expected diagnostic, so no staleness finding arises.
- No corpus code was executed (read-only law); corpus files were only read and hashed.
- The dossier REVIEW.md files of the precedent reviews (I relied on review-log.jsonl entries plus the
  on-disk artifacts, whose current bytes I read myself).
