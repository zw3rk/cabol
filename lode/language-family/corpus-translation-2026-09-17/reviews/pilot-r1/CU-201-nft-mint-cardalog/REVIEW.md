# REVIEW — CU-201-nft-mint × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (A6; the route rejects the
locked-surface forms the artifact is required to use; `a6_confirmed: true`).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh.
- Date: 2026-09-22; pilot review round 1 (campaign plan T-14).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin;
  verified to exist this session: `git cat-file -t 2c2700dcc…` → `commit`, "review(stage0):
  accept finite R4 exit correction"). Review run from worktree HEAD `be17e1b92`, branch
  `integration/corpus-idiomatic-translation-20260917`.
- Reviewer ≠ author (author lane `pilot-cc-0201-cardalog`; this review is an independent
  spawn). The translator's self-report was not in the repo and was not requested or
  reconstructed. SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims:
  every testable claim was audited against the source, the authorities, and the machine,
  and none was credited as proof.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.clog`
- sha256 recomputed this session: `ffcc44d9d29d19592bbc1501c9623b729ff39531322df9e5b9c622230a1732fc`
  — matches the value given in the review ask and the controller's `coverage.jsonl` row.
  (Command: `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.clog`.)

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/lley154/helios-examples/186166e1a8df/nft/contracts/nft.hl`,
  read IN FULL (28 lines; `wc -l` reports 27 because the final line `}` carries no trailing
  newline — `tail -c 20 | xxd` ends `29 0a 7d`, so the header's "source lines 1-28" is accurate).
- sha256 recomputed this session: `aeb154b9982fb039278f2771b615adf38d2352deb5840d0f85385769ffa110e3`
  — matches SOURCE.md:9, artifact header line 6, the ask, and corpus manifest
  `manifest/contract-files.jsonl` row `CF-0011113` (path `nft/contracts/nft.hl`, commit
  `186166e1a8dff66b1ddc6a064bc28f322e57150d`, size 700 bytes).
- Corpus catalogue row (read-only): `catalogue/tables/contract_catalogue.jsonl` ID `CC-0201`,
  "NFT mint", canonical use case "NFT minting", **Script purpose: Minting**, language Helios,
  primary URL `https://github.com/lley154/helios-examples`. Matches the ask and SOURCE.md.
- License: `LICENSE` at the pinned checkout begins "MIT License / Copyright (c) 2023 Context
  Solutions Inc." — MIT confirmed against the repository itself, not only the paper trail.
  No GPL/AGPL involvement (A8 clean).

## Source semantics (my own reading of nft.hl, 28 lines)

`minting nft` (line 1). `enum Redeemer { Init }` (3-5), ignored by `func main(_, ctx)` (13).
Constants: `TX_ID = #abc123` (7, a 3-byte ByteArray), `TX_IDX = 0` (9), `outputId =
TxOutputId(TxId(TX_ID), 0)` (8,10), `TN = ""` (11). The policy accepts iff
`tx.minted == Value(AssetClass(ctx.get_current_minting_policy_hash(), TN.encode_utf8()), 1)`
(15-23, trace "NFT1: ") **&&** some `tx.inputs` element has `output_id == outputId`
(24-27, trace "NFT2: "). No signer, deadline, datum, or other TxInfo field is read.
The artifact header (lines 14-22) restates exactly this, with correct line citations
(1-28, 15-23, 7-10, 24-27, 13) — each checked against the file.

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS

Every source element is either traceable in the artifact or recorded as a gap; nothing is
silently dropped and the purpose is never swapped:

- **Purpose (A9).** Source is minting-only. The locked head schema attests only
  `spending_script/2` — verified by repo-wide grep: `spending_script` is the only purpose
  constructor occurring in any `.clog` code position; `minting_script` occurs nowhere except
  in CU-084's and CU-201's own comments. The Phase 8 authority confirms the wire fact
  `ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]`, `MintingScript = Constr 0
  [CurrencySymbol]`, `SpendingScript = Constr 1 [TxOutRef, Maybe Datum]` (extracted verbatim
  from PHASE8-DESIGN-ACTIONS.html this session). Writing `spending_script(...)` would have
  inverted the gate (Constr 1 vs Constr 0). The artifact instead leaves position 3 as the
  named ignore `_ScriptInfo` (clog:63-66) and records the widening as strictly wider than
  the source (header 24-31; LIMITATIONS cardalog bullet 1). Correct disposition.
- **Minted-value equality (nft.hl:15-23).** No locked-surface relation exposes the mint
  field or Value/AssetClass construction/equality. Verified: the Phase 8 authority attests
  only `tx_signer/2` and `tx_validity_start/2` as `cardano_plutus_v3` relations (full-text
  extraction: the only `tx_*` tokens in the authority are `tx_info`, `tx_signer(/2)`,
  `tx_signer_candidate/2`, `tx_validity_start(/2)`); a relation inventory over all canonical
  and locked `.clog` files (examples/family, test/family) yields only signer, validity,
  redeemer-tag/message, output, `member`, `count/sum`, `sha256_eq`, and the pre-lock FC04
  residual facts — nothing touching minted value. The substrate's V3 field table
  (`src/common/plutus_v3.ml:18-24`: `TxInfo = Constr 0 [inputs, referenceInputs, outputs,
  fee, mint, ...]`, `inputs = 0 … fee = 3`) confirms the header's field indices (mint = 4,
  inputs = 0). Recorded in header 32-35 and LIMITATIONS bullet 2, with the constants
  (empty token name, quantity 1, own policy hash) preserved in header documentation.
- **Input membership (nft.hl:7-10, 24-27).** Same verification: no locked relation exposes
  inputs or TxOutputId equality; the pre-lock FC04 residual fact `authority_spent/2`
  (`examples/family/contracts/FC04-nft-mint-one-shot/cardalog/port.clog:3`) exists only in
  the pre-lock narrowing set (`src/cardalog/checked.ml`, `narrowing_relation_signatures`:
  `("authority_spent", [(String, In); (Integer, In)])`, alongside `mints_exactly_one`), and
  the style guide bans downgrading a locked artifact to that surface ("never downgrade it to
  the old surface to satisfy today's route", cardalog.md §Read-first item 1). The artifact
  fabricates no dead fact and preserves TX_ID/TX_IDX in the header (header 35-39;
  LIMITATIONS bullet 3). Note the pre-lock residuals could not have carried the source
  faithfully anyway: `authority_spent` expects a 64-hex TxId while the source pins the
  3-byte `#abc123`, and padding it would be fabrication.
- **Redeemer.** Source ignores it (`main(_, ctx)`, nft.hl:13); artifact rides it as
  `_Redeemer` (clog:65) — a faithful mirror, recorded in header 20-22.
- **&& conjunction.** Both conjuncts are separately inexpressible and individually recorded;
  the conjunction's absence is entailed, and the header states the source semantics as the
  AND of the two (header 15-19). Not a silent drop.
- **Trace labels "NFT1: "/"NFT2: " (nft.hl:23,25).** See non-blocking observation OBS-1.

The exported entry carries exactly the expressible subset (the well-formed V3 context head,
succeeding unconditionally), with the widening recorded — the same disposition as the
sibling pilot artifacts CU-084 (`.clog` head-only fact, read this session) and CU-005
(minting leg recorded unattested, read this session), which the header claims to mirror
(header 24-25); the mirroring claim checks out.

### 2. Surface legality (blocking; A3/A7) — PASS

Every form in the artifact is sanctioned; judged by sanction, not by route acceptance:

- `:- module(cu201_nft_mint, [nft_mint/1]).` (clog:52) — fixture:1 form (`:-
  module(family_vesting_claim, [claim/1]).`); the authority's locked-form list includes
  `module/2`, predicate indicators, and the final period (extracted verbatim).
- `:- use_module(cardano_plutus_v3).` (clog:53) — fixture:2. No datum module: the source
  declares no datum and a minting policy reads none; omission justified in header 44-45.
- `:- plutus(v3).` / `:- export_validator(nft_mint/1).` (clog:55-56) — fixture:5-6 forms;
  directive order matches fixture:1-6 (CLG-02). No `traversal_bound`: no clause enumerates
  signatories and unused bounds are located errors (LD-D2, quoted verbatim from the
  authority: "Unknown, duplicate, unused, or contradictory bounds are located errors") —
  omission is the legal choice, recorded in header 45-47 and LIMITATIONS bullet 5.
- Head fact `nft_mint(script_context(_TxInfo, _Redeemer, _ScriptInfo)).` (clog:63-66) —
  `script_context/3` is the fixture's schema constructor (fixture:11, arity per CLG-04
  "context 0/3"); named underscore ignores are fixture forms (`_Redeemer` fixture:13,
  `_TxOutRef` fixture:14) under LD-D1 ("named variables whose singleton warnings are
  suppressed … None of these forms bypasses validation of its enclosing schema" — extracted
  verbatim). An empty-body fact is ordinary Prolog ("a clause … and the final period",
  authority form list) with canonical precedent `always_accept.`
  (`examples/family/contracts/FC00-always-accept/cardalog/port.clog:2`). The `_ScriptInfo`
  ignore at the ScriptInfo field position is structurally identical to the fixture's
  `_Redeemer` ignore at the Redeemer field position of the same `script_context/3` term —
  sanctioned (resolves LIMITATIONS lane-uncertainty 1; no fallback to bare `_` needed).
- Comments: percent-only, one `%` line each, provenance block first (CLG-01). No `/*…*/`,
  `#`, or foreign markers. No Mercury declarations (CLG-12). No cross-language leakage, no
  invented relations or accessors, no embedded UPLC, no pseudo-imports (A7).

### 3. Idiomaticity (quality; A4) — PASS, no findings

Layout, naming, and comment idiom follow the locked fixture and the pilot precedent
(CU-084's `.clog`, which this artifact matches line-for-line in skeleton): module name is
the unit's lowercase snake identifier (CLG-02/CLG-14), entry `nft_mint/1` is
policy-descriptive and carries no semantics (CLG-03), the pre-clause comment echoes
fixture:9 ("The head exposes the complete outer V3 path…"), and the technical header follows
the FC05 dispatch-header model. No non-idiomatic-but-legal constructs to cite.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (cardalog section), VERIFICATION.md
(cardalog section), and the artifact header was checked and found accurate:

- SOURCE.md: row id, contract name, repo, commit, path, source sha256, license, base commit,
  date, artifact path, "Purpose (source): minting" — all match the corpus catalogue/manifest,
  the pinned checkout's LICENSE, and the file on disk (evidence above).
- LIMITATIONS cardalog bullets 1-5: each independently verified (see classes 1, 2, 6).
  No overstatement found; the section is if anything conservative (it flags the
  `_ScriptInfo` position as undemonstrated-by-fixture when the fixture's `_Redeemer`
  precedent covers it).
- VERIFICATION.md cardalog section: reproduced byte-identically this session (class 6).
- Header citations spot-checked and correct: fixture:14 is indeed the `spending_script`
  line; HARNESS.md:74 is indeed the cardalog baseline line ("cardalog `check` — exit 1,
  `CLOG-LC2-E-PARSE ... 1:33 invalid character '['`", grep -n confirmed); the locked
  fixture does fail today's route (I ran it, below).
- No fake verification data: the lane claims no run it did not make (L-4 recorded in
  LIMITATIONS bullet 4), and the controller-run diagnostic matches my independent run.

### 5. License/provenance (blocking; A1/A8) — PASS

Header lines 1-12 carry every A1 key with correct values: unit-id `CU-201-nft-mint`,
corpus-row `CC-0201`, source-repo/commit/path/sha256 (all verified above), license MIT
(verified against the checkout's LICENSE), purpose `minting` (matches catalogue "Script
purpose: Minting"), base-commit `2c2700dcc…` (exists in history), date 2026-09-22, lane
`pilot-cc-0201-cardalog`, reviewer `queued`. `queued` is correct: this is the artifact's
first review round — `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only) has
5 entries and none for CU-201, and no `reviews/pilot-r1/CU-201-nft-mint-cardalog/` dossier
existed before this one. See OBS-2 for a ledger lane-label mismatch (controller-side, not an
artifact defect).

### 6. Parse evidence (blocking; A5/A6) — PASS

VERIFICATION.md (cardalog) records: command `dune exec cardalog -- check <artifact>` (via
`_build/install/default/bin/cardalog`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `cardalog check: CLOG-LC2-E-PARSE: …CU-201-nft-mint.clog:52:27-52:27: invalid
character '['`. I reproduced it exactly:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.clog:52:27-52:27: invalid character '['
EXIT=1
```

Column 52:27 is the `[` of the `module/2` export list — the same locked form at the same
kind of position that makes the route reject the locked fixture itself, which I also ran:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

matching HARNESS.md:74. **A6 determination: both prongs satisfied** — (a) every locked form
the artifact uses is authority/fixture/style-guide sanctioned (class 2), and the rejection
stems from a sanctioned form, not an unsanctioned one; (b) the parse failure is reproduced
(by me, independently) and logged in VERIFICATION.md with matching exit code and diagnostic.
`a6_confirmed: true`; disposition **accepted-pending-route**. The executable was used as
found (no build run, per the ask); its output matching the controller's recorded diagnostic
byte-for-byte is the freshness evidence. No stale/missing-executable signal.

## Findings

No blocking finding in any of the six classes. Two non-blocking observations (neither is a
rubric-class finding; both are recorded for the controller, and neither concerns a
policy-bearing element or an artifact defect):

- **OBS-1 (documentation completeness, controller-assembled file).** The cardalog section of
  LIMITATIONS.md does not mention the dropped Helios diagnostics `.trace("NFT1: ")` /
  `.trace("NFT2: ")` (nft.hl:23,25), while the other four language sections of the same file
  do. Non-blocking because: trace labels are diagnostics with no acceptance-behavior effect;
  the rubric's class-1 trigger is scoped to *policy-bearing* literals/branches/operators; no
  trace facility exists in any canonical `.clog` (repo grep: the only message-like relation
  is pre-lock FC02 `tx_redeemer_message`, a redeemer payload reader, not a trace); the
  element is recorded at unit-file level (4/5 sections), so the drop is not silent in the
  unit's record; and the CLG-15 gap table does not list a trace facility. Suggested
  controller action (not a revise item): add one cardalog-section line mirroring adabasic
  bullet 7 at the next integration touch of the file.
- **OBS-2 (ledger label mismatch, controller-side).** Artifact header lane is
  `pilot-cc-0201-cardalog` (consistent with CU-005 `pilot-cc-0005-cardalog` and CU-084
  `pilot-cc-0084-cardalog`), while `coverage.jsonl`'s CU-201 clog row records lane
  `pilot-cu-201-cardalog`. The header follows the sibling header convention and is internally
  correct; the discrepancy is in the controller-owned ledger, which this review must not
  touch. Recorded for the controller to reconcile (ledger naming, not artifact fidelity).

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `ffcc44d9…` = ask/coverage value.
2. `shasum -a 256` + `wc -l` + `tail -c 20 | xxd` on the corpus source → `aeb154b9…` =
   expected; 28 lines, no trailing newline.
3. Read IN FULL: artifact (67 lines), nft.hl (28 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01..15),
   `test/family/locked_fc01/family_vesting_claim.clog`, FC00/FC04 cardalog ports,
   CU-005 and CU-084 `.clog` artifacts, HARNESS.md baseline section.
4. `_build/install/default/bin/cardalog check <artifact>` → exit 1, `CLOG-LC2-E-PARSE …
   52:27-52:27 invalid character '['` (byte-identical to VERIFICATION.md).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `CLOG-LC2-E-PARSE … 1:33` (matches HARNESS.md:74).
6. Repo-wide greps: purpose constructors across all `.clog` (only `spending_script` in code);
   relation inventory across examples/family + test/family `.clog`; `minting_script` absent
   from code; trace/message facility absent from canonical `.clog`.
7. Phase 8 authority full-text extraction (python, tags stripped): locked-form list, LD-D1
   named-ignore passage, LD-D2 located-bounds passage, LD-D3 imported-relations passage,
   coverage sentence "No current CardaLog fixture uses the complete locked module and
   nested-head form", and the ScriptInfo/MintingScript wire facts — all verbatim as cited.
8. `src/cardalog/checked.ml` narrowing-relation set and `src/common/plutus_v3.ml:18-24`
   TxInfo field order (inputs=0, fee=3 ⇒ mint=4).
9. Corpus catalogue `catalogue/tables/contract_catalogue.jsonl` (CC-0201 row) and
   `manifest/contract-files.jsonl` (CF-0011113: path/commit/sha256/size).
10. `LICENSE` at the pinned checkout → MIT (Context Solutions Inc., 2023).
11. `git cat-file -t 2c2700dcc…` → commit exists; `git log -1` shown.
12. `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` (read-only): 5 entries, none for
    CU-201 → first review round → `reviewer: queued` correct. `coverage.jsonl` CU-201 clog
    row: sha256/exit/diagnostic match my reproduction; lane mismatch noted (OBS-2).
13. `grep -n` HARNESS.md → cardalog baseline is line 74 (LIMITATIONS cites "HARNESS.md:74").
14. Fixture sha256 recomputed in passing: `a806be07…` = value recorded in cardalog.md:7-8.

## What I did NOT check

- No build was run (`dune build`/`make` forbidden by the ask); the route binary was used
  as-installed. No corpus code was executed; the corpus root was read-only throughout.
- The locked `cardano_plutus_v3` product library does not exist at the base commit
  (CLG-15 last row), so the semantic behavior of `script_context/3` on the future locked
  route (whether `_ScriptInfo` passes its schema check as predicted) cannot be machine-tested
  today; my sanction judgment rests on the fixture forms, the authority's LD-D1 passage, and
  CLG-04/CLG-05. This is exactly the pending-route condition A6 describes.
- Helios compiler semantics (e.g., whether `Value ==` is whole-Value or per-asset-class
  equality) were not machine-verified — executing Helios is out of scope; the artifact's
  gap record holds under either reading (LIMITATIONS lane-uncertainty 3, which I confirm).
- The four sibling-language artifacts in the unit directory (.abas/.cabol/.karda/.pascard)
  are outside this review's scope and were not scored.
- Campaign ledgers were read but not modified; no file outside this dossier was written.

## Disposition

**ACCEPT**, to be recorded by the controller as **accepted-pending-route** (A6,
`a6_confirmed: true`) in `review-log.jsonl`/`coverage.jsonl`. No revise round required.
OBS-1/OBS-2 are handed to the controller as non-blocking notes.
