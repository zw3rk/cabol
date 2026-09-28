# REVIEW — CU-113-opshin-example-wrapped-token x cardalog (W3 round 1)

**Verdict: ACCEPT** (accepted-pending-route per rubric §5 / plan A6: a6_confirmed = true
and the base-commit route rejects the locked surface).

- Reviewer identity: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 direction after
  the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2);
  reviewer is not the author lane.
- Date: 2026-09-27 (review session). Campaign base commit:
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Wave: W3, review round 1 (plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.clog`
  (128 lines, sha256 `df724d1bf5d20201a24996c54f2e2157b128a4d76a23b162a540084591cc19a5`,
  recomputed this session — matches the ask).
- Corpus source of record: OpShin/opshin @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`,
  `examples/smart_contracts/wrapped_token.py`, sha256
  `e65a88646585a79c26909d1b4f6e1aa96105a7713c94d0dcd2026e4efb17c268` — recomputed
  this session, matches; read IN FULL (99 lines). Corpus was only read, never executed.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authorities: `sections/cardalog.md` (CLG-01..CLG-19),
  `test/family/locked_fc01/family_vesting_claim.clog`,
  `examples/family/contracts/FC0*/cardalog/*.clog`, Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (as distilled by the style guide; not re-opened this session).

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source is a dual-purpose (Minting + Spending) parameterized wrapper whose whole
policy is the equation `(all_locked - all_unlocked) * wrapping_factor == all_minted`
over three aggregates plus a per-output inline-datum assertion. Every policy-bearing
element is recorded as a gap in `LIMITATIONS.md` (cardalog section, lines 68-81);
none is silently simplified:

| Source element (verified against wrapped_token.py) | Recorded at |
|---|---|
| Minting branch, own_pid = purpose.policy_id, derived own_addr (`:74-77`, `:42-43`) | LIMITATIONS.md:68 |
| own_spent_utxo input selection by out_ref (`:24-30`, call `:80`) | LIMITATIONS.md:69 |
| own_policy_id/own_address credential→address derivation (`:33-43`, `:81-82`) | LIMITATIONS.md:70 |
| all_locked outputs walk, per-(policy_id, token_name) quantities (`:46-52`) | LIMITATIONS.md:71 |
| Per-output inline `SomeOutputDatum(b"")` assert (`:54-56`) | LIMITATIONS.md:72 |
| all_unlocked inputs walk (`:11-21`) | LIMITATIONS.md:73 |
| Mint read of `b"w"+token_name` under own_pid (`:92`) | LIMITATIONS.md:74 |
| Wrapping equation incl. burn direction (`:96-98`) | LIMITATIONS.md:75; header `.clog:38-42` ("every unlock must burn proportionally" — the equation's negative-mint direction is correctly described) |
| else-branch `assert False, "Incorrect purpose given"` (`:83-84`) | header `.clog:27-28` |
| Compile-time parameters, no fabricated literals (`:60-67`) | LIMITATIONS.md:77; header `.clog:98-103` (CLG-19.3) |
| print traces (`:93-95`) | LIMITATIONS.md:78 |
| Unused `Empty` datum class (`:5-8` — confirmed dead code by my read) | header `.clog:44-45`; LIMITATIONS.md:79 |
| Spending/Minting staking-credential asymmetry | LIMITATIONS.md:80 |
| Net acceptance relation sentence (CLG-17 requirement) | LIMITATIONS.md:76 — "strictly stronger than the source … including its degenerate all-zero accept" — correct: the source accepts any tx with `(0-0)*f == 0 == all_minted` (wrapped_token.py:96-98); reject-all accepts nothing, so the accepted set is a strict subset. |

Expressible-subset check (the load-bearing judgment for a reject-all artifact): I
verified the expressible subset is genuinely empty. (a) No minting-purpose head
constructor exists anywhere in the locked fixture or canonical FC00–FC07 cardalog
files (`grep -rn minting_script examples/family test/family` → no matches; the only
repo hits are `%`-comment gap discussions in corpus artifacts, e.g. CU-104 `.clog:39`,
CU-108 `.clog:36`). (b) No attested relation reads tx inputs, exposes output token
quantities, output datums, credentials/addresses, or the mint field, and no arithmetic
construction beyond ground comparisons exists (grep over `examples/family/contracts/FC0*/cardalog/*.clog`
+ locked fixture: only `tx_signer`, `tx_validity_*`, `tx_output/2` (pkh+lovelace per
FC05 dispatch.clog:22 and CU-205 LIMITATIONS.md:36-37), `tx_redeemer_constr`,
`sha256_eq`, `count/2`, `sum/3`, `authority_spent/2`, `mints_exactly_one` — the last
two pre-lock FC04 forms assert quantity-1/one-shot constraints the source does not
state, so reusing them would fabricate policy). (c) The only writable clause — a bare
`spending_script(_TxOutRef, _Datum)` head like CU-084's — would accept every spending
context; CLG-17 reserves documented fail-open (rung c) for no-op-ish source accepts,
and this source carries a real invariant. Rung (b) reject-all is the correct and
sanctioned posture. Purpose is not swapped: header `purpose: minting+spending`
(`CU-113….clog:8`), matching the CU-084/CU-050 header convention (both verified:
CU-084 `.clog` purpose line reads `minting+spending`, CU-050 likewise).

### 2. Surface legality (blocking) — PASS

The program body uses exactly four directives, each fixture-sanctioned:
`:- module(cu113_opshin_example_wrapped_token, [wrapped_token/1]).` (fixture
family_vesting_claim.clog:1; CLG-02 module-first, snake-case unit identifier — same
shape as accepted W1 CU-026 and W3 siblings CU-104/CU-108), `:- use_module(cardano_plutus_v3).`
(fixture:2), `:- plutus(v3).` (fixture:5), `:- export_validator(wrapped_token/1).`
(fixture:6; arity-1 entry per CLG-03). Zero clauses: CLG-17 explicitly permits
reject-all "as the entry relation … and no satisfying clause"; the accepted W1
precedent CU-026 `.clog:113-119` is byte-shape-identical (export + clause-less +
closing LD-D1 comment). Omitted datum module and traversal_bound are each justified
in-header (`.clog:105-113`) and consistent with precedent (LD-D2: unused bounds are
located errors; the source declares no datum class for the entry — `Empty` is dead
code). No invented syntax: only `%` comments (CLG-01), no Mercury forms, no
cut/disjunction/if-then-else, no cross-language leakage, no pseudo-imports, no
embedded UPLC (A7). The W3-specific FC04 mint-form hazard does not apply: the
artifact contains no `MintsExactlyOne`/`AuthoritySpent`/`mints_exactly_one` forms,
so the known v3-pragma-plus-mint-forms grammar failure cannot arise.

### 3. Idiomaticity (quality) — PASS

Locked directive order per CLG-02 (`.clog:117-121`, blank line between the
use_module block and the plutus block exactly as fixture:4 and all precedents);
provenance-first `%` header per CLG-01 with the FC05-style technical summary;
naming per CLG-14 (`wrapped_token/1`, module `cu113_opshin_example_wrapped_token`);
lane id `w3-cu-0113-cardalog` matches the concrete campaign convention (CU-026:
`w1-cu-0026-cardalog`, CU-104: `w3-cu-0104-cardalog`); the closing body comment
(`.clog:123-128`) mirrors the accepted CU-026 closing comment form. No
non-idiomatic-but-legal construct found; no deviation from accepted precedent.

### 4. Honesty (blocking) — PASS

Every testable claim audited; none overstated, none fabricated:
- Both sha256s recomputed (`shasum -a 256`): artifact `df724d1b…591cc19a5`, source
  `e65a8864…f17c268` — match the ask and the artifact header `.clog:6`.
- All source line citations in the header and LIMITATIONS.md cardalog section were
  checked against the file and are accurate (60-66, 73-84, 42-43, 24-30, 33-39,
  83-84, 85-98, 46-57, 54-56, 11-21, 92, 96-98, 93-95, 5-8, 80, 81-82).
- "the locked fixture itself fails today's check route" (`.clog:113-115`): reproduced
  (see class 6) and matches `HARNESS.md:45-49` ("all five routes reject the locked
  FC01 fixtures … with located syntax errors").
- The CLG-15 unattested-forms census in the header (`.clog:50-77`) was re-run by me
  with grep over the locked fixture and all canonical cardalog files: no minting
  head, no input-reading relation, no credential/address relation, no arithmetic
  construction, no byte concatenation — all confirmed.
- CU-205's `tx_output/2` disclosed semantics invoked by the header exists
  (CU-205 LIMITATIONS.md:36-37).
- The header's labeling of citations is honest: CU-026 is cited as the whole-policy
  precedent (it is an accepted W1 unit), CU-104/CU-108 as "sibling-policy" (they are
  same-wave W3 siblings, `reviewer: queued` — the label does not claim acceptance).
- The degenerate all-zero accept of the source is disclosed rather than hidden
  (`.clog:92-93`, LIMITATIONS.md:76).
- Lane self-report bias control respected: no translator self-report was requested
  or reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality,
  not credited.

### 5. License/provenance (blocking) — PASS

Header block (`.clog:1-12`) carries every A1 field: unit-id, corpus-row CC-0113,
source-repo OpShin/opshin, pinned commit `870817746fec…`, source-path,
source-sha256, license MIT (matches the corpus row; permissive — no GPL/AGPL
hygiene issue), purpose minting+spending, base-commit `2c2700dcc…` (matches the
campaign base), date 2026-09-27, lane `w3-cu-0113-cardalog`, reviewer `queued`
— correct for round 1: this artifact has not been through an earlier review round,
so plain `queued` is the right value (the queued-plus-reviewer-id form is for
artifacts already through a round). SOURCE.md's cardalog section agrees with the
artifact header on path and purpose.

### 6. Parse evidence (blocking) — PASS

`VERIFICATION.md` (cardalog section, lines 37-42) records command, exit, mechanical
state `parse-rejected-route-prelock`, and the full first diagnostic line. I reproduced
the gate myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-113-opshin-example-wrapped-token/CU-113-opshin-example-wrapped-token.clog:117:47-117:47: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md's diagnostic. Baseline discrimination (the failure
is the pre-lock route, not the artifact): the locked fixture fails the same route at
its own module directive —

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

— matching the HARNESS.md 2026-09-22 baseline quoted in the artifact header. Line
117 col 47 is the `[` of the module export list (`:- module(cu113_opshin_example_wrapped_token, [wrapped_token/1]).`),
i.e. precisely the locked-surface form the pre-lock lexer rejects, exactly as it
rejects the fixture's line 1 col 33.

## A6 determination

`a6_confirmed = true`. (a) Every locked-surface form the artifact uses is
authority-sanctioned: module/2, use_module(cardano_plutus_v3)/1, plutus(v3)/1,
export_validator/1 (all in the byte-locked fixture `family_vesting_claim.clog:1-6`),
percent comments (fixture:9), and the clause-less reject-all entry (CLG-17,
LD-D1; accepted W1 precedent CU-026 identical in shape). (b) The parse failure is
reproduced and logged — in VERIFICATION.md and independently by this review, with
the locked fixture failing identically, proving the rejection stems from the
pre-lock route and not from any unsanctioned construct. Per rubric §2/§5 the
artifact may be recorded **accepted-pending-route**.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source — both match the ask.
2. Full read of the corpus source `wrapped_token.py` (99 lines) and the artifact
   `.clog` (128 lines).
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic above.
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33 invalid character '['` (baseline reproduction).
5. Grep census over `examples/family/contracts/FC0*/cardalog/*.clog` +
   `test/family/locked_fc01/*.clog` (and repo-wide for `minting_script`): no minting
   head constructor, no input-reading relation, no credential/address relation, no
   arithmetic construction, no byte-concat form.
6. Skeleton/precedent comparison against CU-026 (W1, accepted wave), CU-104, CU-108,
   CU-084, CU-017 (pilot) cardalog artifacts: directive block, lane-id form,
   purpose-header convention, reviewer field, reject-all closing comment.
7. Read of `REVIEW-RUBRIC.md`, `sections/cardalog.md`, locked fixture, W3-selection
   wave file, HARNESS.md baseline section, CU-205 LIMITATIONS tx_output disclosure.

## What I did NOT check

- No compiler or build was invoked beyond the two `cardalog check` runs above; no
  dune build/make (per the ask). Route acceptance at a future post-lock commit is
  not tested and is exactly what accepted-pending-route defers.
- The cabol/pascard/adabasic/karda sections of LIMITATIONS.md and their artifacts
  were read for context but NOT audited (out of scope for this cardalog cell); in
  particular the karda lane's claim that `--force-three-params` is stale at the
  pinned commit (opshin `__main__.py` internals) was not verified — it is not
  load-bearing for the cardalog artifact, whose header quotes the source's own
  comment as source documentation.
- Campaign ledgers (review-log.jsonl, coverage.jsonl, units.jsonl, …) were neither
  read nor written beyond the paths named above; the accepted-prior-wave list used
  for precedent weighting is the ask's own list (pilot CU-005/017/…/201; W1/W2).
  In particular I did not independently confirm review verdicts for W1/W2 cells;
  CU-026's status as an accepted W1 unit rests on the ask's wave list plus its
  presence in W3-selection.md's prior-wave exclusion list (waves/W3-selection.md:23-25).
- The Phase 8 HTML authority was consulted only as distilled in the style guide;
  the HTML itself was not re-opened this session.
- No execution of any corpus code (read-only law); no semantic/UPLC-level execution
  of the artifact (no route exists for the locked surface at this commit).

## Findings

None blocking; verdict ACCEPT with a6_confirmed = true (record accepted-pending-route).
Two informational notes, neither requiring revision:

1. (info) The reject-all posture cites CU-104/CU-108 as "sibling-policy precedents"
   (`.clog:82-83`); those are same-wave W3 units still `reviewer: queued`. The
   citation is labeled as sibling disposition, and the load-bearing precedent
   (CU-026, W1 accepted wave, clause-less reject-all) is separately and correctly
   cited — no misrepresentation.
2. (info) Under reject-all the exported entry cannot distinguish purposes, so the
   `minting+spending` purpose field is a provenance statement about the source, not
   a behavioral property of the artifact — this is honestly disclosed in
   LIMITATIONS.md:83 (judgment call 2). Consistent with CLG-17's treatment of
   whole-policy gaps.
