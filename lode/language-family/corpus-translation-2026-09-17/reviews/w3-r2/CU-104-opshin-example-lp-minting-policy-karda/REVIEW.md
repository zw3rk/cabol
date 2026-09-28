# Senior review — CU-104-opshin-example-lp-minting-policy x karda (W3 round 2, FINAL)

VERDICT: ACCEPT (accepted-pending-route; a6_confirmed TRUE — see the parse-gate
environment finding below for the exact evidentiary basis)

- unit: CU-104-opshin-example-lp-minting-policy (corpus row CC-0104, Liquidity token minting, MIT)
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.karda`
  (sha256 `d8c48f054479200af4b50b365e3edfc79a8c990743d088c8702f7836ec71a42e` — verified by my own
  `shasum -a 256` run this session, matches the commission; differs from the r1 sha `84e665a4…a7f2`,
  as expected after the revise round)
- reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was
  exhausted (fourth substitution, CLAUDE.md). Date 2026-09-28; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review round 2 (campaign plan T-21/L-5 — second and
  final revise round).
- round-1 dossier: `reviews/w3-r1/CU-104-opshin-example-lp-minting-policy-karda/REVIEW.md` (REVISE,
  one blocking fidelity finding F-1 + secondary F-2 + non-blocking N-1). Its verdict does not carry;
  the artifact was scored afresh under all six rubric classes.

## Corrections verification (r1 findings vs current bytes)

- F-1 site 1 (header vacuous-accept → pinned strict semantics): **applied-exactly.** Artifact
  `:23-27` now reads "The subscript is strict: an absent own_symbol in tx.mint raises KeyError
  (opshin dict subscript, pinned opshin/compiler.py:1083-1106), and the script is invoked only when
  its symbol appears in mint, so the vacuous accept holds only for a present-but-empty inner token
  map (ledger-non-canonical)." — the exact wording the r1 correction specified.
- F-1 site 2 (LP-POOL-NFT strictness after the existential): **applied-exactly.** Artifact `:59-64`
  adds "The probe is strict: an input whose value lacks the pool_nft_cs entry (or the name) raises
  KeyError when probed, so the scan is order-dependent -- the validator errors if an entry-less
  input precedes the first quantity==1 input, and inputs after the ==1 match are never probed."
  (the cabol-section wording reuse the correction permitted).
- F-1 site 3 (net relation restated with order/error strictness): **applied-exactly.** Artifact
  `:74-82` now reads "…backed by a quantity-exactly-1 pool NFT of the same name in some spent input,
  probed in input order under strict dict subscripts (an entry-less input errors when reached;
  inputs after the first ==1 match are never probed)…".
- F-1 LIMITATIONS.md karda section (two entries): **applied-exactly.** `LIMITATIONS.md:53` carries
  the vacuous-mint/absent-symbol KeyError correction; `:56` carries the scan-order strictness entry.
- F-2 (LP-MINTED-NAMES zero-entry qualification): **applied-exactly.** Artifact `:45-52` replaces
  the r1 "exactly the token names carrying a non-zero mint entry" overstatement with "keys()
  returns every key of the inner map, and whether a zero-quantity entry could appear in
  tx.mint[own_symbol].keys() is opshin-runtime-dependent (a zero entry, if present, is checked too)".
- N-1 (KRD-15 item citation, optional): **applied.** `LIMITATIONS.md:54` now cites KRD-15(5) for
  the tx.inputs traversal gap (the closer item; KRD-15(6) remains, correctly, on the tx.mint
  inspection entry at `:52`).

All r1 corrections verified on the current bytes; none applied with deviation, none missing.

## What the artifact is

A comments-only, no-export artifact: 82 lines, every line a q slash comment except one blank
separator (line 13); six bare `/` separator lines (28, 39, 44, 53, 67, 73); zero code surface
(verified mechanically, checks 4-5); pure ASCII. The header records provenance and states the
source's three policy legs — LP-PURPOSE, LP-MINTED-NAMES, LP-POOL-NFT — as contract prose,
registering no entry. This is the KRD-17 no-export posture for a whole-policy-inexpressible
minting source under KRD-15(2) (no minting combinator; the frozen extension list is exactly
module/imports:/constrType/cast/spendingValidator/exportValidator — PHASE8 "implementation
invariants" section, verified this session), byte-shape-identical in disposition to the accepted
CU-201 precedent and consistent with CU-084. The r1 review already approved this disposition; the
revise round changed only the recorded dict-semantics prose, and I re-audited that prose from
scratch against the pinned compiler snapshot (below).

## Fresh six-class scorecard

1. **Fidelity — PASS.** Every policy-bearing element of the source (read in full, 31 lines,
   sha verified) is traceable in the recorded contract: purpose discrimination with the exact
   "Invalid purpose" assert (source `:24-27` → artifact `:40-43`); own_symbol = purpose.policy_id
   (`:25`); the minted-names enumeration via `tx.mint[own_symbol].keys()` including burn entries
   with the zero-entry qualification (`:29` → `:45-52`); the existential at-least-one input scan
   (`:11-17` → `:54-56`); quantity exactness == 1 not >= 1 (`:8` → `:58`); same-name NFT backing
   (`:31` → `:22,58,77`); the parameter account Anything→PolicyId (`:20-21` → `:16-18,68-72`);
   and — the r1 defect — the pinned strict dict-subscript semantics, now recorded at all three
   sites. I re-verified those semantics independently in the read-only corpus snapshot:
   `opshin/prelude.py:1` re-exports `opshin/ledger/api_v3`, where `Value = Dict[PolicyId,
   Dict[TokenName, int]]` (`api_v3.py:208`, plain typing.Dict) and `TxInfo.mint: Value`
   (`api_v3.py:756-757`); the pinned lowering `opshin/compiler.py:1083-1106` compiles `dict[key]`
   to `plt.FindList(…, plt.TraceError("KeyError"))` — a missing key is a script error, not a
   default; opshin's own tests pin the parity (`tests/test_stdlib.py:34-56` `test_dict_subscript`,
   `tests/test_ops.py:922-938` `test_index_dict`, both mapping missing keys to KeyError/None
   parity). The corrected artifact prose matches this exactly. No silent simplification: the whole
   policy is recorded inexpressible, leg by leg, in LIMITATIONS.md karda (`:50-57`), and the net
   acceptance relation against the source is stated (`:58`, KRD-17). Purpose not swapped: the
   header declares minting (`:8`), no spendingValidator is registered, none is fabricated.
   One non-blocking wording nit, recorded as finding N-2 below (net-relation summary says
   "minted" where the precise mint-or-burn set is stated twice elsewhere in the same artifact).
2. **Surface legality — PASS.** Comments-only. Slash comments are the locked form (KRD-02;
   fixture `test/family/locked_fc01/family_vesting_claim.karda:1`; PHASE8 "preserve q slash
   comments"); the blank separator line matches the fixture's own blank lines (8, 14); the six
   bare `/` separators are empty slash comments with the accepted CU-201 as byte-shape precedent
   (`CU-201-nft-mint.karda:23,33,41,47`). No invented syntax (there is no syntax), no
   cross-language leakage, no pre-lock mixing (KRD-01: layer cited in the header `:14-15`
   "translated onto the locked Karda surface"; no percent comments, no `plutus: v3` preamble, no
   pre-lock mint forms — so the W3 v3-pragma-plus-teaching-mint-forms trap cannot arise on this
   lane).
3. **Idiomaticity — PASS.** Disposition, leg-naming convention (uppercase LP-* legs mirroring
   CU-201's NFT1/NFT2), header block order, mapping paragraph, and net-relation close all match
   the accepted CU-201/CU-084 precedents. Lane id `w3-cu-0104-karda` matches the uniform W-wave
   convention (verified by grep across every karda artifact in the corpus-idiomatic tree: all
   W-wave lanes are `wN-cu-NNNN-karda`; the only 10 deviations are pilot-era `pilot-cu-NNNN-karda`
   ids, a campaign-convention shift, not an artifact defect). No class-3 rewrite suggestions.
4. **Honesty — PASS.** Audited claims held: provenance sha256 independently re-verified; header
   fields cross-checked against corpus `manifest/contract-files.jsonl` row CF-0013366 (repo, full
   commit, path, sha256, CC-0104 in contract_ids — all match); "artifact contains zero code
   surface - comments only" verified mechanically; KRD-15(5)/(6) citations now map correctly;
   the frozen-extension-list and open-identity-literal claims verified in PHASE8; LIMITATIONS
   karda carries the KRD-17-required net acceptance relation. The lane's disclosed unexecuted
   semantic judgment remains in the controller-assembled "Lane uncertainties" paragraph
   (`LIMITATIONS.md:61`) alongside the corrected normative entries — its burn-inclusion half is
   correct and its "empty-mint passing vacuously" half corresponds to the present-but-empty
   inner-map case, which does pass vacuously; the normative entries (`:53`) now state the full
   pinned semantics. No overstated fidelity remains; no fabricated verification data — see class 6
   for the one evidentiary gap, which is environmental, not the artifact's.
5. **License/provenance — PASS.** Header carries all A1 fields: unit-id, corpus-row CC-0104,
   source-repo OpShin/opshin, full source-commit, source-path, source-sha256 (verified), license
   MIT (snapshot `LICENSE.txt` is the canonical MIT text, (c) 2022 Niels Mündler), purpose
   minting, base-commit, date 2026-09-27 (campaign date of record), lane, reviewer `queued` —
   correct per KRD-19(1) and the commission (controller fills the reviewer only after ACCEPT).
6. **Parse evidence — PASS, with one environment finding (E-1, non-blocking).** VERIFICATION.md
   karda records command (`dune exec karda -- check`, executed via
   `_build/install/default/bin/karda`, snapshot copy), exit 1, mechanical state
   `parse-rejected-route-prelock` with the post-revise re-gate note (2026-09-28), and first
   diagnostic `karda vector: empty` — matching the commission's stated gate law. My own
   reproduction attempt returned **exit 127** (missing executable — finding E-1); the
   route-rejection evidence is therefore r1's actual in-campaign reproduction on this artifact's
   comments-only class (r1 REVIEW.md check 3: exit 1, `karda vector: empty`), VERIFICATION.md's
   logged re-gate, and my own code-path determination that these bytes can only produce that
   outcome on this route (checks 3, 5, 6 below).

## Findings

- **E-1 (environment, non-blocking; the commission-anticipated missing-executable case).**
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.karda`
  → `zsh:2: no such file or directory: _build/install/default/bin/karda`, `EXIT=127`. The symlink
  exists but dangles: `_build/default/src/karda/karda_main.exe` is absent (that directory holds
  only `.ml`/`.mli` sources and `cabol_karda.a`); no karda executable exists anywhere under
  `_build`, on PATH, or in opam. Sibling frontends (`adabasic`, `cardalog`, `pascard`, `cabol`)
  are present and execute. Per commission law I did NOT run dune/make. Compensating verification,
  all run this session: (a) `grep` for retired tabular keywords (SUM/TABLE/ROW/SCHEMA/THRESHOLD/
  CONSTRAINT/ASSERT) in the artifact → no hits, so `Migration.detect` (`src/karda/migration.ml:40-66,
  113-183`) cannot fire on the prose; (b) `src/karda/surface.ml:152-160` drops blank, `%`/`#`-led
  and `/`-led lines from the significant-line list, so a comments-only file yields `lines = []`
  (`:371`), which hits the empty-vector refuse `KARD-E2400 "karda vector: empty"` (`:418-425`);
  (c) `cmd_check` maps a parse refuse to exit 1 (`src/karda/karda_main.ml:819-820`). The logged
  diagnostic and exit are therefore the determined behavior for these bytes; nothing in
  VERIFICATION.md is contradicted. Controller action suggested (not required for this verdict):
  rebuild the karda frontend so later waves' gates re-execute.
- **N-2 (non-blocking observation).** The net-relation summary (artifact `:76`) says "every token
  name minted under the policy's own symbol" where the precise mint-or-burn set is stated at
  `:21-22` ("minted or burnt") and `:45-47` ("positive minted or negative burnt"). A summary-level
  shorthand, not a misstatement — no action required for acceptance.
- **N-3 (non-blocking observation).** `LIMITATIONS.md:61` (karda "Lane uncertainties") retains the
  lane's original unexecuted-judgment sentence next to the corrected entries at `:53`/`:56`. As
  analyzed above the sentence is not false for the cases it actually describes, and it is marked
  "not executed"; the controller may prune it in any future re-assembly for clarity. No honesty
  violation.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `d8c48f054479200af4b50b365e3edfc79a8c990743d088c8702f7836ec71a42e`
   (matches the commission).
2. `shasum -a 256 <corpus source>` → `5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d`
   (matches pin and manifest); source read in full — 31 lines.
3. `_build/install/default/bin/karda check <artifact>` → exit 127, missing executable (E-1);
   binary hunt across `_build`, PATH, opam → none. Route behavior established instead by:
   r1's recorded reproduction (exit 1, `karda vector: empty`), VERIFICATION.md's re-gate record,
   and the source-reading chain in E-1(a)-(c).
4. Shape: `wc -l` = 82; lines not starting with `/` = exactly one (line 13, blank); bare `/`
   separators = 6 (lines 28, 39, 44, 53, 67, 73); non-ASCII = 0; trailing newline present.
5. Retired-keyword grep on the artifact (word-boundary SUM/TABLE/ROW/SCHEMA/THRESHOLD/CONSTRAINT/
   ASSERT) → no hits.
6. Karda checker sources read (read-only): `src/karda/migration.ml:1-183`,
   `src/karda/surface.ml:96-165, 371-460`, `src/karda/karda_main.ml:30-90, 798-838, 1304-1307`.
7. Style authorities read: `sections/karda.md` in full (KRD-01..KRD-19 incl. v1.1), locked fixture
   `test/family/locked_fc01/family_vesting_claim.karda` (16 lines), precedents
   `CU-201-nft-mint.karda` and `CU-084-transaction-level-minting.karda` in full, PHASE8
   `implementation invariants` + `Open decisions` sections (frozen extension list, q slash
   comments, identity-literal open decision).
8. opshin pinned snapshot (read-only, never executed): `prelude.py:1`,
   `ledger/api_v3.py:208, 295-320, 453-459, 738-760`, `compiler.py:1080-1110`,
   `tests/test_stdlib.py:34-56`, `tests/test_ops.py:922-938`, `LICENSE.txt`.
9. Corpus manifest: `manifest/contract-files.jsonl` row CF-0013366 — repo/commit/path/sha256
   match; CC-0104 in contract_ids.
10. Lane-id convention: `grep -h "^/ lane:" examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda`
    → all W-wave ids `wN-cu-NNNN-karda`; the only 10 non-matching are pilot-era
    `pilot-cu-NNNN-karda`; this unit's id occurs exactly once.
11. Companions audited: SOURCE.md, LIMITATIONS.md (all five language sections read; karda section
    claim-by-claim), VERIFICATION.md (all five records read; karda record is the one in scope).

## What I did NOT check

- I did not run dune or make (commission law); consequently the karda parse gate was NOT executed
  by me — see E-1 for exactly what was run instead and what the route-rejection evidence is.
- No corpus code was executed (law) — opshin semantics were established by reading the pinned
  compiler, ledger API and tests, never by running them.
- Sibling-language artifacts (.cabol/.pascard/.abas/.clog) were not reviewed; their LIMITATIONS
  sections were read only as cross-checks. This verdict covers the karda artifact only.
- SOURCE.md's wave-level "(120/120 provenance_ok)" counter is a controller claim not testable
  from this artifact; this unit's own provenance was independently re-verified (checks 1, 2, 9).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) were neither read nor touched; the translator's and reviser's
  self-reports were neither requested nor reconstructed (bias control, plan §9).
- The controller's VERIFICATION.md re-gate claim ("re-gated post w3-r1-revise 2026-09-28") could
  not be re-executed by me for the same E-1 reason; it is consistent with all determinable
  behavior (checks 3, 5, 6) and with r1's reproduction, and I found no indicator of fabrication.

## Verdict restated

ACCEPT — all six rubric classes pass on fresh scoring; every r1 correction was applied exactly;
the revision introduced no new blocking defect (the two new observations N-2/N-3 are wording-level
and require no action). Per the verdict law and a6_confirmed TRUE with a route that rejects, the
artifact is recorded **accepted-pending-route**; per L-5 this round is final. E-1 is reported to
the controller as an environment/tooling finding (stale karda executable in `_build`), not an
artifact defect, and does not block this acceptance.
