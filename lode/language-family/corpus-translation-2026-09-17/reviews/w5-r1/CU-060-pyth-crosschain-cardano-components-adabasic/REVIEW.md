# Senior review — CU-060-pyth-crosschain-cardano-components × adabasic (W5 round 1)

**VERDICT: ACCEPT** (accepted-pending-route per A6 — a6_confirmed = true; the base-commit
route rejects the locked surface, reproduced below)

- Reviewer identity: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Wave W5, review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.abas`
  (105 lines), sha256 `151ced53ca555fa1ee30d009e116a4bd68ee25b3b3735cd6551fc41d44be47c4`.
- Source of record: `repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak`
  (214 lines), sha256 `e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9`.
  Both hashes re-verified by me with `shasum -a 256` (see checks).
- Source read in full: a dual-purpose Aiken validator `pyth_price(pyth_id: StateId)` —
  `publish` leg on the certifying purpose (redeemer `Never`, body gates the certificate
  shape to `RegisterCredential`, :17-20), `withdraw` leg on the rewarding purpose
  (state.find over reference inputs, `Script(hash)` credential, active-or-deprecated
  withdraw-script equality with `interval.includes`, per-message Wormhole
  framing/ed25519/trusted-signer verification, :22-39), `else(_) { fail }` (:42-44),
  helper `is_active_withdraw_script` (:47-58), and Aiken test scaffolding (:60-214).

## Six scored classes

### 1. Fidelity (blocking) — PASS

The artifact is a fail-closed record on the only sanctioned purpose shell: one
`REJECT "pyth price update cannot be verified on this surface"` under
`SPENDING CONTEXT Ctx`, with the owed policy documented in the banner. Every
policy-bearing element of the source is traced:

| Source element | Evidence in record |
|---|---|
| `publish` RegisterCredential shape gate (:17-20) | artifact banner :21-23; LIMITATIONS adabasic bullet 1 |
| `Never` redeemer type on the publish leg (:17) | artifact banner :22-23 |
| `state.find` strict-NFT / script-credential / inline-datum lookup (:23-24; `lib/state.ak:17-33`) | banner :27-34; LIMITATIONS bullet 2 |
| Script-credential discrimination + active/deprecated hash equality + `interval.includes` (:25-26, :47-58, :55) | banner :35-40; LIMITATIONS bullet 3 |
| Per-message framing (4-byte magic / 64-byte sig / 32-byte key / u16-le len), ed25519, trusted-signer window (:27-38; `message.ak:63-72, :49-54, :15-23`) | banner :41-50; LIMITATIONS bullets 4-5 |
| `else(_) { fail }` (:42-44) | subsumed by reject-all posture, artifact :100-102 |
| `pyth_id: StateId` parameter (:16) | recorded-not-relocated, banner :69-75; LIMITATIONS bullet 7 — matches the accepted CU-227 precedent exactly (`CU-227-….abas` banner: "relocating it into a spender-supplied datum would move baked-in configuration into transaction data, changing the policy (ABA-24), so it is not relocated and no USES/DIM appears") |
| Net acceptance relation | artifact :83-92 AND LIMITATIONS bullet 8, per ABA-22 |

No silent simplification: the surface can express none of this policy at either source
purpose (only `SPENDING CONTEXT` is sanctioned — Phase 8 authority: "a non-Spending
purpose or Nothing fails the head match"; style guide ABA-20 table row 1), and every gap
is recorded. The purpose is not silently swapped: the header discloses
`purpose: certifying/rewarding (source validator has no spending purpose; both legs
recorded fail-closed on the spending shell)` — the honest-recording case the rubric
instructs to judge. Test scaffolding (:60-214) is not on-chain policy and is not
translated (see non-blocking observations).

### 2. Surface legality (blocking) — PASS

Complete form inventory of the 105 lines: apostrophe comments, `CONTRACT FamilyPythPrice`,
`TARGET PlutusV3`, `VALIDATOR PriceFeed`, indented `SPENDING CONTEXT Ctx`, indented
`REJECT "…"`, `END VALIDATOR`, `END CONTRACT`, blank separators, four-space indent. Every
form is fixture-exact (`test/family/locked_fc01/family_vesting_claim.abas:1-15`;
`REJECT "…"` sanctioned by the Phase 8 authority's supplemental example
`REJECT "refund is unavailable"`, grep-confirmed in PHASE8-DESIGN-ACTIONS.html). No
pre-lock leakage: no `Cardano.PlutusV3` target, no `WITH` nesting, no `MATCH`/`WHEN`, no
loops, no `CONST`/`TYPE`, no `TRANSACTION_*` builtins, no `*>` comments, and no
non-spending context lines (the ABA-20 prohibition — respected). The wave-relevant
FC04 trap (v3 pragma + mint forms) does not apply: no mint forms are present.

### 3. Idiomaticity (quality) — PASS

Naming (`FamilyPythPrice`, `PriceFeed`, `Ctx`), layout (banner then shell, one statement
per line), the REJECT message idiom ("… cannot be verified on this surface"), and the
no-USES posture all match the accepted locked-surface lineage: CU-085 (W4,
`FamilyMerkelizedValidator`/`DelegatedValidation`, file-level banner + 3-line in-body
comment + single REJECT), CU-227 (W3), CU-017 (pilot, per ABA-22). Header key set, order,
and lowercase casing match accepted precedent (CU-017/CU-227/CU-085 headers compared).
The lane-id short form `w5-cu-0060-adabasic` follows the accepted `w4-cu-0085-adabasic`
precedent; the deviation from ABA-24(2)'s literal longer form is itself recorded in
LIMITATIONS (lane-uncertainties). Banner length (~79 lines) is proportionate to the
source's two-leg policy and comparable to CU-227/CU-085.

### 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated, none fabricated:

- All 12+ pyth_price.ak line citations verified against the source read in full
  (:16, :17-20, :22-39, :23-24, :25-26, :27-38, :42-44, :47-58, :52-57, :55).
- All dependency-file citations verified in the corpus snapshot, at the cited lines:
  `lib/state.ak:14-15` (`pub type StateId = PolicyId`), `validators/pyth_state.ak:16-17`
  (`state_nft: "Pyth State"`), `lib/state.ak:17-33` (the `find` fn:
  `assets.has_nft_strict` + `expect Script(_)` + `expect InlineDatum` — aborts on no
  match), `pyth-lazer-cardano/217b5917228b/lib/pyth.ak:31-36` (the four-field `Pyth`
  record), `lib/pyth/message.ak:63-72` (parser: bytes(4) vs `solana_format_magic_le`,
  bytes(64), bytes(32), `u16.from_le`), `:49-54` (`crypto.verify_ed25519_signature`),
  `:15-23` (`is_trusted` → `interval.includes(valid, current)`).
- Posture claims accurate: "Only SPENDING CONTEXT is sanctioned" (ABA-20 row 1 + Phase 8),
  "no iteration … (ABA-13)", "only Ctx.ValidityStart is exposed" (ABA-08; full interval
  is a named-but-unspelled gap), "crypto predicates are pre-lock" (ABA-20 crypto row).
- Precedent claims verified: CU-227's parameter treatment and CU-085's no-USES posture
  ("a stand-in would fabricate a construct with no source counterpart (ABA-03; CU-086
  posture)") are in the accepted artifacts' own bytes.
- Net-relation claim ("accepts nothing … strictly stronger than the source on any shared
  input") is logically correct for an empty acceptance set under either reading of the
  publish leg.
- The artifact's own fidelity is under-claimed, not over-claimed: "None of that is
  expressible on this surface … must not be deployed in the source's place" (:52-56).

### 5. License/provenance (blocking) — PASS

All 12 header keys present, consecutive (lines 1-12), and correct: unit-id, corpus-row
CC-0060, repo, pin 465e8dcb5592…, path, source-sha256 (matches my shasum), license
Apache-2.0 (permissive — no A8 concern), base-commit 2c2700dc…, date 2026-09-29, lane,
`reviewer: queued` — correct for a round-1 artifact that has not been through an earlier
review round. SOURCE.md carries the same provenance block for the unit.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced it exactly
(command and output below). The rejection is the sanctioned locked spelling
`TARGET PlutusV3` (fixture line 2) hitting the pre-lock route's dotted-name requirement
— the A6 caveat case, evidence not defect.

**A6 determination: confirmed.** (a) Every locked-surface form used is
fixture/authority/style-guide sanctioned (class 2 above); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md and coverage.jsonl row 513
(artifact_sha256, controller_fix, diagnostic, parse_exit 1 all match on-disk reality).

## Controller gate-fix audit (disclosed edit)

The controller disclosed a mechanical r1-gate fix: the wrapped purpose header value was
unwrapped onto one line (A1 12-consecutive-keys rule). Findings:

- The artifact is new in wave commit `c0069de32` ("controller r1 gate passed"; commit
  message discloses "wrapped purpose values joined … pins verified unchanged"), with no
  uncommitted delta (`git status` clean for the unit dir), so pre-fix bytes are not in
  history. I audited the final bytes, as instructed.
- Final bytes: lines 1-12 are twelve consecutive `' key: value` lines; line 13 is blank;
  line 8 carries the complete purpose value on one line. `cat -A` shows single spaces,
  no double-space or missing-space artifacts at the plausible join points, clean `)$`
  terminator — the join reads as authored prose.
- The recorded diagnostic's line number (95:1) matches the post-fix layout (line 95 is
  `TARGET PlutusV3`), and my own parse run on the final bytes returns the identical
  diagnostic — the parse evidence corresponds to the bytes on disk, not to a stale
  pre-fix run.
- The fix preserves the lane's expressed policy: the purpose value's content is the
  dual-purpose disclosure itself, and nothing in the edit touches the shell, the REJECT,
  the banner, or any pin. The coverage row's `controller_fix` field and VERIFICATION.md's
  note record the same edit text. Nothing was introduced or masked as far as the final
  bytes can show; the only unverifiable residue is the pre-fix wrap shape itself (not in
  git history).

## Checks run (all executed this session, from the repo root)

1. `shasum -a 256` on the artifact → `151ced53ca555fa1ee30d009e116a4bd68ee25b3b3735cd6551fc41d44be47c4` (matches the ask and coverage row).
2. `shasum -a 256` on the corpus source → `e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9` (matches the ask, header, SOURCE.md).
3. Read in full: source pyth_price.ak (214 lines), artifact (105 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md, locked fixture family_vesting_claim.abas, FC00/FC07 adabasic examples.
4. `_build/install/default/bin/adabasic parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.abas`
   → output: `…CU-060-pyth-crosschain-cardano-components.abas:95:1: [ABAS-E2101] TARGET requires a dotted target name`; exit code 1. Single diagnostic line; matches VERIFICATION.md and the ask's expected first line.
5. Line-citation verification: `sed -n` range reads of `lib/state.ak`, `validators/pyth_state.ak`, `pyth-lazer-cardano/…/lib/pyth.ak`, `…/lib/pyth/message.ak` in the corpus snapshot (all cited ranges verified at exact lines).
6. Precedent comparison: headers/bodies of accepted CU-017 (pilot), CU-227 (W3), CU-085 (W4) `.abas` artifacts; CU-041 LIMITATIONS test-block convention.
7. Git (read-only): `git log`/`git status`/`git diff HEAD`/`git show --stat c0069de32` for the unit directory.
8. Byte inspection: `sed -n '8p' | cat -A` and awk over header lines 1-13.
9. coverage.jsonl row 513 (CU-060 × adabasic) cross-check — read-only.
10. Phase 8 authority greps (SPENDING-only purpose statements; `REJECT "refund is unavailable"` sanction).

## What I did NOT check

- No `dune build` / `make` (forbidden; the existing `_build/install/default/bin/adabasic` binary was used as-is — it existed and ran).
- Pre-fix artifact bytes: not recoverable from git (file is new in the wave commit); the join-quality and pins-unchanged judgments rest on the final bytes and the recorded hashes.
- The sibling-language artifacts of this unit (cabol/pascard/karda/cardalog) — out of scope for this per-artifact review; their LIMITATIONS sections were read only as convention context.
- Corpus code was never executed; no writes outside this dossier.
- The lane's process claim "parse not run by the lane" is not independently verifiable from the repo; it is consistent with the campaign's lane law and with the controller-owned parse record.
- Aiken `Never` decode semantics: my remark on the publish leg's reachability (below) is reviewer reasoning from the source text, not a toolchain-verified fact.

## Non-blocking observations (no correction required for acceptance; recorded for the controller)

1. **Test-scaffolding disposition line absent from the adabasic LIMITATIONS section.**
   The source's test block (:60-214, ~155 of 214 lines) is non-policy scaffolding and is
   correctly not translated, but the adabasic section — unlike the unit's cabol, karda
   and cardalog sections, and unlike the accepted CU-041 adabasic precedent ("Aiken
   mocktail unit tests … off-chain test scaffolding, not on-chain policy — not
   translated") — carries no explicit disposition line. This cannot mislead about
   policy (the section's gap list and net-relation are complete as to policy, and tests
   are not policy under the rubric), so it is not a class-1/4 finding. Since
   LIMITATIONS.md is controller-assembled, the controller may add the one-line
   disposition when recording the verdict; no lane revise round is warranted for it.
2. **Publish-leg reachability nuance in the net-relation summary.** The banner discloses
   the redeemer fact ("the leg's redeemer type is Aiken's Never, an uninhabited type",
   artifact :22-23); the later net-relation sentence ("The source accepts a certificate
   invocation when it carries a stake-credential registration of this script",
   :86-87) describes the body-level gate without repeating that caveat. Under the
   stricter reading the publish leg is uninvokable (no Data inhabits Never), which would
   shrink the source's acceptance set — but the artifact-vs-source direction claim
   ("strictly stronger than the source on any shared input") is true under either
   reading, and the Never fact is disclosed in the same record. Recording precision
   note only.

## Verdict

ACCEPT — zero blocking findings across all six classes; two non-blocking observations
above. Per A6, record as **accepted-pending-route**: every form used is
fixture/authority-sanctioned and the route rejection (base-commit pre-lock route vs the
locked `TARGET PlutusV3` spelling) is reproduced and logged.
