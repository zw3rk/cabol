# REVIEW — CU-088-linked-list × cardalog (W4 round 1)

**Verdict: ACCEPT** (accepted-pending-route: a6_confirmed = true and the base-commit
route rejects the locked surface, reproduced below)

- Unit: CU-088-linked-list / CC-0088 (Linked list / ordered set, MIT)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.clog`
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md); date 2026-09-28; W4 r1 (campaign plan T-21).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law §2; A6 caveat §5)
- Bias control: translator self-report neither read nor reconstructed; SOURCE.md /
  LIMITATIONS.md audited as controller-assembled claims, none credited as proof.

## A6 determination

**a6_confirmed = true.**

(a) *Every form the artifact uses is authority-sanctioned.* The executable region
(artifact lines 146–162, dumped below) is exactly the locked fixture's form set
(`test/family/locked_fc01/family_vesting_claim.clog:1-7,10-17`, sha256 recomputed
this session = `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
matching sections/cardalog.md):

```
146: :- module(cu088_linked_list, [linked_list/1]).
147: :- use_module(cardano_plutus_v3).
149: :- plutus(v3).
150: :- export_validator(linked_list/1).
158: linked_list(
159:     script_context(_TxInfo,
160:                    _Redeemer,
161:                    spending_script(_TxOutRef, _Datum))
162: ).
```

- `module/2` with export list, `use_module(cardano_plutus_v3)`, `plutus(v3)`,
  `export_validator/1`, nested schema-checked head, named underscore ignores,
  final period, percent comments — all locked-fixture forms (CLG-02/03/04/05).
- Two skeleton deviations from the fixture, both justified: no datum module import
  (the library is datum-agnostic over raw Data, source lines 186–195; CLG-15 bars
  inventing datum modules) and no `traversal_bound` (no clause enumerates
  anything; unused bounds are located errors, LD-D2/CLG-13). Both match the
  accepted pilot precedent CU-084 cardalog exactly
  (`CU-084-transaction-level-minting.clog:50-60,73-77`).
- Non-ASCII (em-dashes) appears only inside `%` comment lines (15, 21, 31) —
  prose, sanctioned by CLG-01. No `/* */`, `#`, `;`, `!`, `->`, Mercury
  declarations, or other family-language forms in the executable region (swept).
- The ask's FC04 v3-pragma-plus-mint-forms hazard does not apply: this artifact
  composes the v3 pragma with a spending head only and uses no minting forms.

(b) *Parse failure reproduced and logged.* Run this session from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.clog:146:30-146:30: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md's cardalog entry (exit 1, state
parse-rejected-route-prelock, same diagnostic). The failure point (line 146 col 30
= the `[` of the module export list, verified with `cut -c30`) is the same
locked-surface form at which the locked fixture itself fails per HARNESS.md:74
(`1:33 invalid character '['`), so the rejection stems from the locked surface,
not an unsanctioned construct.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

The source (`linked-list.ak`, 2022 lines, read in full, sha256 recomputed and
matching: `987a6811...1f095`) is a design-pattern library with no validator: two
spend gates, eight mint helpers, three readers, three finalizers, two scanners,
one output-authentication helper, one internal decode helper. The artifact
enumerates all of them with source line ranges and records every body construct
as gapped in LIMITATIONS.md (cardalog section). I verified a ~30-citation sample
across every gap category against the source — all accurate, e.g.:

- `spend_for_adding_or_removing_an_element` 1193–1198, body at 1197
  `!(assets.tokens(tx_mint, list_nft_policy_id) |> dict.is_empty)` ✓
- `spend_for_updating_elements_data` 1216–1314 ✓; mint ±1 equalities at
  548–554, 594–600, 978–984, 1129–1135, 1989–1995 ✓
- mint helpers init 519–565, deinit 575–614, insert_* 648–691,
  append 720–804, prepend 829–884, remove 913–1038, fold 1067–1165 ✓
- scanners 1552–1605 / 1627–1806 ✓; `authenticate_element_utxo_and_get_info`
  1473–1489 with `expect None = utxo_ref_script` at 1484 ✓
- link equalities 557, 606, 755, 758, 987, 990, 1142, 1145, 1998, 2001 ✓
  (each checked: `== None` / `== Some(key)` legs)
- callbacks at 523, 578, 653, 725, 834, 918, 1072, 1223, 1345, 1398, 1429 ✓
- "NODE"/"🔗" are indeed docstring illustrations at 160–163 and 365–371 — no
  concrete constant exists in the source to translate ✓

Purpose: dual (minting+spending) per the source's own spend/mint split
(guideline items 3–4, source lines 33–40 — verified). The expressible half
(spending) is the entry; the minting half is recorded as a gap citing the
CU-201/CU-084/CU-095/CU-108 would-be-`minting_script/1` disposition — all four
cited artifacts exist and carry exactly that disposition (grep this session:
CU-201 `.clog:27`, CU-095 `.clog:45`, CU-108 matched, CU-084 `.clog:32-33`).
Judged per the ask's rule ("judge the recording, not the gap"): the recording is
thorough, accurate, and never approximates the minting half. No silent
simplification found.

Minor citation looseness, not a finding: "address / payment-credential
equalities (source lines 944, 1098, 1940-1972)" — 944/1098 are the address
destructurings feeding the equalities at 970/1138; the equalities themselves sit
in the cited range (1969, 1972). Substance accurate.

### 2. Surface legality (blocking) — PASS

See A6(a): every executable form is fixture-attested; the two skeleton
deviations are justified and match accepted precedent CU-084. The datum-position
named ignore `_Datum` (option position, matching both `just(...)` and `nothing`)
is the same sanctioned ignore form as the fixture's `_TxOutRef`/`_Redeemer`
(CLG-05, LD-D1) and is the accepted CU-084 spelling for datum-agnostic
libraries. No invented syntax, no cross-language leakage.

### 3. Idiomaticity (quality) — PASS

Structurally reads like the locked fixture (directive groups, one explanatory
comment before the clause, nested head layout). Naming per CLG-14: module
`cu088_linked_list` is the unit's snake identifier; entry `linked_list/1` is
named for the module's own policy with a recorded rationale (two equal-rank
spend gates per source guideline item 3, neither individually exported) — the
same one-entry shell posture as accepted CU-084 (pilot) and same-wave CU-087.
Provenance block complete per CLG-01/A1. No non-idiomatic-but-legal constructs
found; no deviation from accepted precedent without recorded justification.

### 4. Honesty (blocking) — PASS

- Provenance: source sha256 recomputed, matches header and SOURCE.md ✓; W4
  selection confirmed (waves/W4-selection.md:70 lists CU-088-linked-list /
  CC-0088 / MIT) ✓; all five sibling-language artifacts exist in the unit
  directory ✓.
- Reviewer field reads `queued (a senior review is pending; you never
  self-accept)` — round 1, so `queued` is correct per CLG-19.1 and the ask's
  rule; the parenthetical correctly states a review is pending (no
  self-acceptance claim). Same spelling as same-wave CU-087. Non-blocking.
- LIMITATIONS.md cardalog: net-acceptance sentence present per CLG-17 ("the
  entry is strictly weaker than the source spend gates (accepts every
  well-formed spending-purpose context); against the library itself there is no
  acceptance relation to compare") — matches what the clause actually does
  (an all-accept spending fact). No fail-closed claim, no overstated fidelity.
- Parameters-not-relocated disclosure verified against the source: the source
  genuinely pins no concrete policy id / root key / node prefix (all parameters;
  the only literals are docstring examples), so CLG-19.3 datum relocation has no
  landing place and no constant was fabricated ✓.
- VERIFICATION.md cardalog data is genuine: reproduced byte-identically by my
  own run (above). LIMITATIONS' "route not exercised in-lane — the controller
  verifies" is consistent with VERIFICATION.md recording a controller-side run
  (the parenthetical "(snapshot copy)" in VERIFICATION.md), not a lane run.

### 5. License/provenance (blocking) — PASS

Artifact header carries all required fields (unit-id, corpus-row, source-repo,
source-commit, source-path, source-sha256, license MIT, base-commit, date
2026-09-28, lane w4-cu-0088-cardalog, reviewer queued, purpose). SOURCE.md
mirrors them. MIT license — no GPL/AGPL hygiene issue, no user decision needed.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records command, exit, mechanical state, and first diagnostic
line; I reproduced the exact command's effect via the installed binary
(`_build/install/default/bin/cardalog check <artifact>`): exit 1, identical
diagnostic. The recorded mechanical state `parse-rejected-route-prelock` matches
the route behavior at the base commit.

## Checks run this session

1. `shasum -a 256` on the artifact → `1550635844f2c6c0b35f1febe1ae052da4135890b594e25d57a3702ad4920417` (matches ask).
2. `shasum -a 256` on corpus source `linked-list.ak` → `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` (matches ask; 2022 lines, read in full).
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.clog` → exit 1, `CLOG-LC2-E-PARSE: ...:146:30-146:30: invalid character '['` (matches VERIFICATION.md byte-for-byte).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07...e22ff5` (matches sections/cardalog.md:6-8).
5. Read in full: REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture, artifact, corpus source, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, CU-084 cardalog, CU-087 cardalog, FC00-always-accept/cardalog/port.clog.
6. Source-citation audit: ~30 of the artifact's cited source line ranges/lines checked against `linked-list.ak` (all accurate; see class 1).
7. `grep` cross-unit dispositions: would-be `minting_script/1` present in CU-095/CU-108/CU-201 `.clog`; `validator_function` disposition present in CU-086 `.clog`; HARNESS.md:74 records the locked-fixture baseline failure.
8. W4-selection.md:70 confirms the unit (CC-0088, MIT).
9. Character/form sweep of the artifact: non-ASCII only in comment prose; executable region (146–162) contains only fixture forms; banned-form grep clean.
10. `cut -c30` on artifact line 146 → `[` (confirms the diagnostic position).

## What I did NOT check

- The other four language artifacts of CU-088 (cabol/pascard/adabasic/karda) —
  out of scope for this per-language review; only their existence was verified.
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — out of bounds for a reviewer.
- Corpus catalogue metadata beyond W4-selection.md and the ask's own row data.
- No build or make was run (per the ask); the pre-existing
  `_build/install/default/bin/cardalog` binary was used as-is. Fresh compilation
  behavior is therefore unverified.
- Not every one of the ~60 header source citations was individually checked; a
  ~30-citation sample covering every gap category was verified and all were
  accurate.
- Route acceptance of the locked surface on any post-base-commit build (the A6
  accepted-pending-route status is conferred by this review per the rubric §5;
  the controller owns the eventual route flip).

## Disposition

ACCEPT — record as accepted-pending-route (a6_confirmed, route rejects the
locked surface, reproduced and logged). No revise round needed.
