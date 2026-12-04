# REVIEW — W7 round 1 — CU-161-plinth-plutarch-comparison-smart-tokens- × cardalog

- **Verdict: ACCEPT** (accepted-pending-route per rubric §5/A6 — the artifact uses only
  authority-sanctioned locked-surface forms and the pre-lock route rejection is reproduced
  and logged below and in the unit's VERIFICATION.md)
- **a6_confirmed: true**
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md) after the Kimi allowance was exhausted. Date of
  review: 2026-09-30 (review executed 2026-10-02 session). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W7 round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.clog`
  — sha256 `13c59a58ba674a95556d2d924e10b8a437e2fd79d222de46bb81036f004dfe92`,
  verified by me this session (matches the ask's pinned value).
- **Corpus source of record:** repo `seungheonoh/plinth-plutarch-comparison`, commit
  `e21532661107f5d4feb380f9b1dcdf3ddb3b023f`, path
  `src/SmartTokens/Contracts/ProgrammableLogicBase.hs` — sha256
  `3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0`, recomputed by me
  this session (matches the ask's expected value). Read in full (1162 lines).

---

## 1. Fidelity (blocking) — PASS

The source is a Plutarch library module: two exported validators
(`mkProgrammableLogicBase` :1037-1058, `mkProgrammableLogicGlobal` :1064-1161) built
entirely from Plutarch-level machinery the locked cardalog surface has no relation for
(withdrawals scan, payload redeemer decode, reference-input lookup, positional
`dropFast`/`phead` indexing, redeemers-map walk, asset-level value algebra, script-info
constr inspection, mint reads, `pfix` recursion). The artifact renders the expressible
subset — the `export_validator(global_policy/1)` entry declaration plus the redeemer
constructor tag facts `transfer_act_tag(0).` / `seize_act_tag(1).` (artifact:161-180) —
and records every gapped leg with line citations I verified one-by-one against my full
read of the source:

- Header banner (artifact:14-46) source-line citations checked and correct: base gate
  1043-1058 with `validateConditions` 1058/64-65; redeemer decode 1078-1079;
  `findReferenceInputByCS` 650-667; first-withdrawal cached script 1090;
  `valueFromCred` 487-532 with pkh-signature leg 513-517 and script-invocation leg
  518-523; `checkTransferLogicAndGetProgrammableValue` 673-744 with ordering arms
  704-719 / 720-736; `checkMintLogicAndGetProgrammableValue` 750-811 applied 1107-1122;
  `isRewardingScriptInfo` 454-455 applied 1125; `outputsContainExpectedValueAtCred`
  562-644 applied 1126-1129; `processThirdPartyTransfer` 938-1011 with
  `checkCorresponding…` 882-935, `valueEqualsDeltaCurrencySymbol` 818-875, balance
  inclusion 949-958; issuer invocation 1156, first-non-Ada CS 1157,
  `enforceNSpendRedeemers` 1017-1031 applied 1158, length equality 1159.
- LIMITATIONS.md cardalog section (:81-94) gap list cross-checked against the source —
  every entry's line ranges are accurate; no policy-bearing literal, branch, operator or
  state transition is missing without a record. No silent simplification found (A2).
- Subject selection per CLG-18: the global validator is the rendered subject; the
  sibling `mkProgrammableLogicBase` drop is disclosed in the header (artifact:127-133)
  and LIMITATIONS (:91) with the reason (one export per module; its sole leg is the
  withdrawals gap). The unit's other four languages all select the global validator as
  subject (SOURCE.md:20-46, each language's LIMITATIONS) — no unit-level divergence to
  reconcile.
- Purpose (A9): corpus row CC-0161 is "Smart Tokens / rewarding" (verified in
  `catalogue/tables/contract_catalogue.jsonl`, Script purpose "Rewarding"); the artifact
  header records `% purpose: rewarding` and renders no purpose head at all — correct,
  given no rewarding head constructor is attested (see class 2). Nothing is swapped.
- Posture per CLG-17 rung (b): reject-all with the tag-fact ladder and no selecting
  clause — the exact shape CLG-17 sanctions for a wholly inexpressible policy and the
  exact shape of accepted precedent CU-052 (W3, `.clog:84-102`). The required net
  acceptance relation sentence is present in both header (artifact:116-125) and
  LIMITATIONS (:92): strictly stronger than the source, empty accept set, must not be
  deployed in the source's place.

Cross-file citation audit (all verified against the pinned read-only snapshot):

- Redeemer tag order: `src/SmartTokens/Types/ProgrammableLogicGlobal.hs:70-80` declares
  `PTransferAct` first, `PSeizeAct` second, `deriving (PlutarchType) via
  DeriveAsDataStruct` — declaration-order constr tags 0/1. The artifact's
  `transfer_act_tag(0).`/`seize_act_tag(1).` (artifact:179-180) and its header claim
  (artifact:168-171) are correct.
- Purpose drivers: `test/ProgrammableTokens/Test/ScriptContext/Builder.hs` —
  `withRewardingScript` at :429-438 sets `scbScriptInfo = RewardingScript cred` and
  redeemers key `Rewarding cred` (read directly). `test/ProgrammableTokens/Test/
  ProgrammableLogicGlobal.hs` — 646 lines; `withRewardingScript` used at :361, 394, 429,
  461, 485, 508, 531, 560, 593, 626 and no other `with*Script` builder appears (grep) —
  the header's ":361-626 uses it exclusively" is accurate. `test/Spec.hs:72-75`
  registers "CIP-143 ProgrammableLogicGlobal" (read directly).
- "No validity-range read": `grep -n "validRange\|ValidRange"` over the pinned source
  exits 1 (no match) — header claim artifact:66-68 verified.
- CU-052 precedent citations (`.clog:19-21, 68-73`) verified against
  `CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.clog`.
- CU-017 / CU-083 / CU-084 / CU-166 precedent units all exist in the campaign tree (ls).

## 2. Surface legality (blocking) — PASS

The artifact's entire code surface is 13 non-comment lines (grep `^[^%]`; verified —
everything else is `%` comment, the only sanctioned comment form, CLG-01):

- `:- module/2`, `:- use_module(cardano_plutus_v3)`, `:- plutus(v3)`,
  `:- export_validator/1` — byte-locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-6` spelling, same order (CLG-02).
- `:- predicate/1`, `:- argument/4` (type `integer`, mode `in`),
  `:- determinism/2` (`semidet`) — LD-D3-sanctioned supplemental declarations
  ("Use Prolog-shaped directives. Do not import Mercury declaration syntax" — authority
  HTML, LD-D3 section, extracted this session); identical shape to accepted CU-052
  `.clog:94-99`.
- Integer tag facts — CLG-08 (FC05 `dispatch.clog:17-18` `claim_tag(0).`/`cancel_tag(1).`).
- No cut, disjunction, if-then-else, negation, recursion, aggregates, invented
  accessors, foreign markers, or cross-language leakage (grep of non-comment lines).
- Datum-module and `traversal_bound` omissions are correct, not omissions of required
  form: no clause consumes a datum/redeemer schema, and no clause enumerates signatories
  (unused bounds are located errors, LD-D2) — justified in-header (artifact:144-150) per
  the CU-052/CU-084 precedent.
- Route behavior treated as evidence, not defect: the artifact fails `check` at
  `:162:11-162:11: invalid character '['` — the module export-list bracket, the same
  locked-form rejection class the locked fixture itself suffers
  (`family_vesting_claim.clog:1:33-1:33: invalid character '['`, reproduced by me this
  session, exit 1). No old-register forms are used to appease the route.

## 3. Idiomaticity (quality) — PASS

The artifact reads as the CU-052 accepted precedent's sibling: identical skeleton,
identical tag-fact-ladder-with-LD-D3-directives shape, identical reject-all posture and
net-relation wording, identical header discipline (provenance block → policy analysis →
purpose/expressibility/posture/subject/parameter/skeleton notes). Naming follows CLG-14
(`global_policy/1` is policy-descriptive; `transfer_act_tag`/`seize_act_tag` are the
source constructors TransferAct/SeizeAct in snake_case, matching CU-052's
`ref_input_tag`/`output_index_tag`). Module atom `cu161_…_smart_tokens` drops the unit
slug's trailing hyphen with an explicit in-file justification (artifact:149-150,
LIMITATIONS :93). No non-idiomatic-but-legal construct found. Cosmetic observation only
(not a finding): the `:- module/2` directive is wrapped over two lines where the fixture
and CU-052 keep one line; Prolog directives are whitespace-insensitive between tokens
and CLG-02 governs order, not wrapping.

## 4. Honesty (blocking) — PASS

Every SOURCE.md/LIMITATIONS.md claim I can test was tested and held (see class 1 audit):
source sha256, redeemer tag order, driver citations, validRange absence, CU-052
citations, license corroboration. Two precision notes, neither an overstatement:

- The cardalog LIMITATIONS sweep counts ("135 campaign .clog artifacts, 203
  spending_script( lines") are a session-time snapshot; at my review date the same sweep
  over the grown corpus gives 154 `.clog` files and 234 `spending_script(` lines. The
  claim's operative content — **zero** occurrences of
  `rewarding_script(`/`certifying_script(`/`minting_script(`/`proposing_script(`/`voting_script(`
  in code positions — reproduces exactly (my grep: 0 non-comment-line hits for each
  across all 154 files; the only occurrences are inside `%` banner discussions). The
  header itself hedges "reproduced at the current corpus size" (artifact:75-76).
- License: BSD-3-Clause is the user-ruled W7 value, disclosed as such in the cardalog
  lane uncertainties (LIMITATIONS :96). I independently corroborated it off-snapshot:
  `plinth-plutarch-paper-code.cabal:5: license: BSD-3-Clause`.

## 5. License / provenance (blocking) — PASS

The header carries all twelve keys (unit id, corpus row CC-0161, repo, pin, path, source
sha256, license, purpose, base commit `2c2700dcc…`, date 2026-09-30, lane
`w7-cu-0161-cardalog`, reviewer) — artifact:1-12. SOURCE.md matches and adds the W7
promotion disclosure ("License situation: per campaign law"). Lane id follows the
accepted wave convention (`w3-cu-0052-cardalog` in CU-052). Reviewer field reads
`queued (a senior review is pending; you never self-accept)` — correct for a round-1
artifact per the ask (queued-plus-reviewer-id is only for artifacts already through an
earlier round). Corpus row identity (repo/contract/purpose) verified against the corpus
catalogue (read-only).

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md cardalog section records command (`cardalog check` via
`_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic line — all present. I reproduced the
gate myself, exact command from the repo root:

```
$ /Users/angerman/Projects/zw3rk/cabol/_build/install/default/bin/cardalog check \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-161-plinth-plutarch-comparison-smart-tokens-/CU-161-plinth-plutarch-comparison-smart-tokens-.clog:162:11-162:11: invalid character '['
EXIT=1
```

Matches VERIFICATION.md's recorded diagnostic (same prefix, truncated at the same point
as the recorded line) and the ask's expected first diagnostic line. The locked fixture
baseline fails identically (`…family_vesting_claim.clog:1:33-1:33: invalid character '['`,
exit 1 — run by me this session), confirming the rejection is the pre-lock route's
known locked-form behavior, not an unsanctioned construct.

(Process note: one intermediate execution from a non-root working directory reported the
named executable missing; rerun with absolute paths from the repo root it exists and
runs. No build was performed at any point.)

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form in the artifact is sanctioned by
the locked fixture (module/use_module/plutus/export_validator skeleton, integer tag
facts) or the Phase 8 authority (LD-D3 predicate/argument/determinism directives); (b)
the parse failure is reproduced by me and logged in VERIFICATION.md. The artifact may be
recorded **accepted-pending-route**.

## Non-blocking observations (recorded, no action required)

1. Sweep-count staleness (135/203 → 154/234 today) — wave progress; invariant holds;
   header already hedges. If the controller re-prints the sweep anywhere, use current
   counts.
2. Upstream quirk, not this artifact's defect: the source's `isRewardingScriptInfo`
   tests constr index 2 (:455), which in the standard Plutus V3 ScriptInfo encoding
   order (Minting=0, Spending=1, Certifying=2, Rewarding=3) is the certifying envelope,
   while the repo's own drivers use `RewardingScript` envelopes. The cardalog artifact
   renders nothing from this leg (recorded gap), so no rendered fidelity rests on the
   tag value, and the `purpose: rewarding` field follows the corpus row and the pinned
   drivers. The adabasic sibling lane's LIMITATIONS flags the same discrepancy honestly.
3. Cosmetic: two-line wrap of the `:- module/2` directive (see class 3).

## What I did NOT check

- I did not run any dune/make build (forbidden by the ask); the `cardalog` binary I ran
  was the pre-existing `_build/install/default/bin/cardalog`.
- I did not execute any corpus code (corpus root read-only; only `grep`/`sed`/`wc`/
  `shasum`/`ls` reads of the snapshot).
- I did not adjudicate the underlying W7 license ruling (user-settled 2026-09-30; I
  judged the disclosure only, per the ask).
- I did not verify the sweep counts as of the lane's session time (127→135 mid-wave
  state is not reconstructible); I verified the invariant at today's corpus size.
- I did not review the unit's other four language artifacts (out of scope for this
  cell); unit-level subject consistency was checked via SOURCE.md/LIMITATIONS only.
- I did not check `review-log.jsonl`/`coverage.jsonl` state (write-forbidden campaign
  ledgers; not needed for this verdict).

## Checks run (this session)

1. `shasum -a 256` artifact + pinned source — both match pinned values.
2. Full read of `ProgrammableLogicBase.hs` (1162 lines) and of the artifact (180 lines).
3. Full read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md,
   sections/cardalog.md, locked fixture, FC05 dispatch.clog, CU-052 .clog.
4. Line-citation audit of every source range in the header/LIMITATIONS (see class 1).
5. Sibling type file read (`Types/ProgrammableLogicGlobal.hs`) — tag order verified.
6. `sed -n` reads + greps of Builder.hs / Spec.hs / test ProgrammableLogicGlobal.hs —
   driver citations verified.
7. `grep validRange` over pinned source — no match (claim verified).
8. Sweep reproduction: 154 `.clog` files, 234 `spending_script(` lines, 0 code-position
   hits for each of the five non-spending purpose constructors.
9. Parse gate reproduction (exact command above) — exit 1, `CLOG-LC2-E-PARSE … :162:11 …
   invalid character '['`; fixture baseline reproduction — exit 1, same class at 1:33.
10. License corroboration: `plinth-plutarch-paper-code.cabal:5`.
11. Phase 8 authority HTML extraction of LD-D1..LD-D4 texts.
12. Corpus catalogue row read for CC-0161.
