# Senior re-review (round 2, final) — CU-112-opshin-example-vesting × pascard

**VERDICT: ACCEPT** — every round-1 correction is applied exactly as prescribed;
all six rubric classes pass on the revised artifact; the parse gate reproduces
clean (exit 0). Two **non-blocking errata** (E1, E2) and one citation nit (N1)
are recorded below for a controller-owned erratum pass; all three originate in
the verbatim application of round-1's own F3 prescribed text, sit in
comment/limitations rationale prose (not the policy-bearing translation), and
are conservative in direction (they understate, never overstate, the
translation's fidelity). `a6_confirmed = false` (no rejection — A6 is not
engaged). `parse_clean_confirmed = true`. Coverage should be recorded as plain
**`accepted`** (not `accepted-pending-route`): the parse is clean and every
form is authority-sanctioned (A3 judged by sanction, per the ask).

## Reviewer identity

- Model: `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), reasoning `xhigh`.
- Fresh context; reviewer is not the author lane and not the round-1 reviewer
  instance (plan I-6, L-5).
- Date: 2026-09-23. Pilot **re-review round 2** (campaign plan L-5: after
  revise round 1 of ≤2) — the final round for this artifact.
- Campaign surface-baseline pin: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Repository HEAD at review time: `1554b07912d4543483148e340ef2c6b3c948974e`
  (`git rev-parse HEAD`). Revise under review: commit `2a316f449`
  ("pilot revise round 1 (L-5)"); round-1-reviewed bytes are at `be17e1b92`.
- Bias control (plan §9): the translator's self-report was **not** requested,
  read, or reconstructed. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md`
  were treated as claims and every testable one was independently re-derived
  below (hashes, manifest row, license text, pinned-source citations, parse
  reproduction). None was credited as proof.

## Artifact under review

`examples/corpus-idiomatic/cardano-2026-08-29/CU-112-opshin-example-vesting/CU-112-opshin-example-vesting.pascard`

- sha256 `77ea4be071f842c509818f8d16d89bc5e241a0e79f4d8e5ffef8b868e11109bf`
  — **matches** the value the ask recorded for the revised artifact
  (`shasum -a 256`, C1). 56 lines: provenance header `(** … *)` :1-43,
  program shell :45-56.
- Round-1-reviewed blob confirmed: `git show be17e1b92:<artifact> | shasum -a 256`
  → `5ab140eb583eec39806277b9f508b000dc51ca4b84cf8c6f2c8aa7df8ca048fa`,
  matching the round-1 dossier's pin (C3). The revise diff (C4) is therefore
  byte-exact against what round 1 actually reviewed.

Corpus source of record (read-only, never executed):
`…/cardano-smart-contract-corpus-2026-08-29/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/vesting.py`

- sha256 `9bff7695d586b202fd1828810d35f957fbfc0c6b1f062bf8eb8dc5c0b33a2885`
  — **matches** SOURCE.md, the artifact header (:36), and the round-1 pin (C1).
  Read in full (39 lines, C12).

Authority files unchanged between rounds (all match round-1 SHA256SUMS pins,
C1/C17): locked fixture `3a8ae2ce…`, FC01-claim `56b4947c…`, FC04-port
`2a92352c…`, FC07-port `e4ee846c…`, style guide `56d9a6f0…`, HARNESS.md
`2bed4901…`, round-1 REVIEW.md `3a74bf63…`. Corpus `interval.py`
`977648532c…` and `LICENSE.txt` `85ab9e9e…` also match round-1 pins (C13).

## Checks run (every command executed in this session)

| # | Command | Result |
|---|---|---|
| C1 | `shasum -a 256` over artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, corpus `vesting.py`, locked fixture, FC01-claim, FC04-port, style guide | artifact `77ea4be0…` = ask's recorded value; SOURCE.md `9e8e7aac…` = round-1 pin (unchanged); LIMITATIONS.md `00c9610e…` and VERIFICATION.md `20129b3c…` changed by revise (expected); corpus source `9bff7695…`, fixture `3a8ae2ce…`, FC01 `56b4947c…`, FC04 `2a92352c…`, guide `56d9a6f0…` all = round-1 pins |
| C2 | `git rev-parse HEAD`; `git log --oneline -4 -- <unit dir>` | HEAD `1554b079…`; unit touched by `be17e1b92` (authoring) and `2a316f449` (revise r1) only |
| C3 | `git show be17e1b92:<artifact> \| shasum -a 256` | `5ab140eb…` = round-1 dossier pin — diff base confirmed |
| C4 | `git diff be17e1b92 -- <artifact> <VERIFICATION.md> <LIMITATIONS.md>` | full revise delta captured; analyzed finding-by-finding below |
| C5 | `_build/install/default/bin/pascard parse <artifact>` | **exit 0** — `name: OpshinExampleVesting` / `params: [Context]` / `body: [require; require; accept]` — reproduces VERIFICATION.md:39-42 exactly (pipe-joined form) and the ask's recorded first diagnostic line |
| C6 | `pascard parse examples/family/contracts/FC01-vesting/pascard/claim.pascard` | **exit 0** — `name: FamilyVestingClaim / params: [Context] / body: [require; require; accept]` (shell exemplar re-attested) |
| C7 | `pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard` | **exit 0** — `name: FamilyOneShotMint …` (the `params → purpose` ordering exemplar re-attested) |
| C8 | `pascard parse examples/corpus-idiomatic/…/CU-041-….pascard` (context only — not under review here) | **exit 0** — `name: CardanoFoundationTemplateVesting …`; the lane-wide repair round-1 F4 flagged to the controller has landed |
| C9 | Read revised artifact in full (56 lines) | shell :45-56 byte-matches round-1 F2 Option A's prescribed code block |
| C10 | Read LIMITATIONS.md, VERIFICATION.md, SOURCE.md in full | pascard sections audited as claims (below); sibling-lane sections touched by the same revise under their own round-1 reviews — out of scope here except where they corroborate pascard facts |
| C11 | Read FC01-claim (full), FC04-port (full), FC07-port (full), FC06-port (:1-12) | clause-order and form attestation (class 2/3 below) |
| C12 | Read corpus `vesting.py` in full (39 lines) | fidelity re-derivation (class 1 below) |
| C13 | `awk 'NR<=110 {print NR, $0}'` + `shasum -a 256` + `head -4` over pinned `interval.py` and `LICENSE.txt` | exact line numbers for all cited ranges; MIT text `Copyright (c) 2022 Niels Mündler`; hashes = round-1 pins |
| C14 | Foreign-form grep over artifact code body (:44-56): `--`, `#`, `///`, `/**`, `expect`, `when`, `match`, `switch`, `if…then`, `reject(`, `txInfoSignatories`, `signatories`, `validator`, `::`, `->`, `unit`, `interface`, `implementation`, `target`, `BEGIN`, `plutus`, `uses`, `require(` | **zero hits** (grep exit 1). Whole-file `grep -n plutus`: single hit at :39 — the header provenance field `plutus-era: v3`, not a code clause |
| C15 | `grep CC-0112 …/manifest/contracts.jsonl` | row confirms OpShin / "OpShin example — Vesting" / **Script purpose: Spending** / "Vesting / timelock" |
| C16 | Read `sections/pascard.md` in full (385 lines, hash = round-1 pin) | PAS-01…PAS-15 + parse-gate note re-audited against the revised artifact |
| C17 | `shasum -a 256` + `sed -n '1,75p'` of HARNESS.md; `shasum -a 256` of rubric + round-1 REVIEW.md | canonical gate command `dune exec pascard -- parse <file>` (installed-binary equivalent run at C5 per the ask); A6 law text confirmed |
| C18 | `mkdir -p` this dossier | created; only REVIEW.md + SHA256SUMS written here |

Binary: `_build/install/default/bin/pascard` (symlink →
`../../../default/src/pascard/pascard_main.exe`, present). Per the ask: **no**
`dune build`, **no** `make`, no branch change, no `git add`/`commit`, no corpus
execution, no writes outside this dossier.

## Round-1 corrections — verification against the byte diff (C4)

### F2 (blocking, class 2 + class 6 label) — APPLIED EXACTLY (Option A)

Round-1 prescribed (Option A): drop the `plutus v3` clause; place
`purpose spending` after `params Context` (the FC04:2-3 ordering); leave the
remainder untouched; record the Plutus era in the provenance header; add a
LIMITATIONS entry explaining the omission; correct the VERIFICATION.md state
label (clean parse expected under Option A).

Diff evidence, element by element:

1. **Shell** — the diff removes exactly `plutus v3` and moves `purpose spending`
   from before `params Context` to after it. Revised :45-56 is byte-identical
   to the code block in round-1 F2 Option A (C9), and is the FC01-claim shell
   (C6, exit 0) with the program/type names changed and the FC04-attested
   `purpose` line inserted:
   - record block, both `require` lines, `accept`, `end.` — byte-identical to
     FC01-claim:3-11 (C11);
   - `params Context` → `purpose spending` adjacency — byte-attested FC04:2-3
     (C11, C7);
   - `purpose spending` → `type … record` adjacency — byte-attested FC07:3-4
     (`purpose spending` / `type GiftDatum record …`, C11).
   Register mixing is gone: no `plutus` clause, no `uses`/`var`/`as`/`require(…)`
   locked forms (C14). One coherent register — route.
2. **Header era record** — `plutus-era: v3` added at :39, inside the A1 field
   block, between `purpose: spending` and `base-commit`. PAS-02 mandates the
   A1 fields' presence and forbids no additional provenance field; PAS-03
   directs that era and purpose be stated; round-1 Option A explicitly
   prescribed this recording ("PAS-02/PAS-03 permit this"). Sanctioned.
3. **LIMITATIONS entry** — line 54 carries the prescribed text verbatim,
   including the route mechanism (`product_compile.ml:499-548`), the grammar
   cause (`parser.mly:2273-2292`), and the FC01/FC04/FC05/FC06 omission fact,
   attributed to "(senior review pilot-r1 F2, Option A)".
4. **VERIFICATION.md label** — pascard section now: exit **0**, mechanical
   state **parsed-clean**, diagnostic `name: OpshinExampleVesting | params:
   [Context] | body: [require; require; accept]`; date regenerated 2026-09-23.
   This is exactly the Option-A state round-1 prescribed, and I reproduced it
   byte-for-byte with my own run (C5). The file's state-law header (:5-7) also
   now records that parsed-clean artifacts' A3 sanction is the reviewer's
   call — consistent with HARNESS.md's A6 law (C17).

Round-1's blocking class-2 failure is **resolved**. The style guide's
expectation (`sections/pascard.md:383-384`: "Route-register artifacts … are
expected to parse") is now met — demonstrated, not just claimed (C5).

### F3 (quality, class 1 precision) — APPLIED EXACTLY (both halves)

1. **LIMITATIONS open-lower-bound entry** — line 53 carries the prescribed
   mirror of the sibling wording verbatim (open ledger lower bound at `t`,
   `deadline = t+1` rejection, 1 ms boundary slack, "not machine-checked at
   this pin"), attributed to "(senior review pilot-r1 F3)".
2. **Header softening** — the diff replaces "passes, and because the
   constructed upper bound is +infinity the containment reduces to the
   lower-bound comparison" with the prescribed qualified text (revised :15-20),
   citing `compare_upper_bound (interval.py:54-63)`.

Both halves applied — but the prescribed text itself contains a direction
error, which I verified against the pinned code; recorded as **erratum E1**
below (non-blocking; see the verdict rationale).

### F4 (quality, class 3) — APPLIED EXACTLY

LIMITATIONS pascard lane-uncertainty 1 is rewritten: it now states the file is
**deliberately in the canonical route register** (FC01-claim shell + FC04
`purpose` ordering), names the choice as review Option A over Option B, states
the expected mechanical state as clean parse (exit 0) and explicitly **NOT**
`accepted-pending-route` and NOT the pre-lock `2:5 [PASC-E2001]` baseline, and
explicitly disavows CU-041 as precedent ("pilot-r1 review C9 found it fails
identically at 45:1 and it needs the same repair (flagged to the controller)").
The round-1 cross-references it cites (C5, C7, C9) match the round-1 dossier's
actual content — the reviser quoted the review accurately, an honesty signal.
Context check (C8): CU-041's pascard artifact now parses exit 0, so the
controller flag landed and the lane-wide repair happened (CU-041 has its own
reviewer; not my scope).

## Class scores on the revised artifact

### 1. Fidelity — PASS

Re-derived from the pinned source read in full (C12), not from round-1's
tables. Every policy-bearing element maps:

| Source (vesting.py) | Artifact | Status |
|---|---|---|
| `VestingParams{beneficiary: bytes, deadline: POSIXTime}` (:5-8) | `type VestingParams record beneficiary: PaymentKeyHash; deadline: Integer;` (:48-51) | traceable; recorded LIMITATIONS :49 (PAS-15(10)) and lane-uncertainty 3 (bytes → 28-byte vk-hash interpretation) |
| `assert isinstance(purpose, Spending)` (:33) | `purpose spending` (:47) | recorded LIMITATIONS :55; manifest row confirms Spending (C15) — A9 ✓, purpose not swapped (PAS-03) |
| `own_spent_utxo` + `resolve_datum_unsafe` (:34-35) | implicit `Datum.` binding (:53-54) | recorded LIMITATIONS :56 |
| `signed_by_beneficiary`: `beneficiary in context.transaction.signatories` (:11-12) | `require Context.Tx.SignedBy(Datum.beneficiary);` (:53) | exact (PAS-05 route-register form, FC01:8-attested) |
| `deadline_reached` → `contains(make_from(deadline), validity_range)` (:15-28) | `require Context.Validity.StartsAtOrAfter(Datum.deadline);` (:54) | strictness-exact inclusive — re-derived below |
| assert messages (:36-37) | dropped | recorded LIMITATIONS :51 (PAS-15(4)) |
| helper-function structure (:11-28) | inlined into the two guards | recorded LIMITATIONS :50 (PAS-15(7)) |
| `opshin.ledger.interval` / `opshin.prelude` imports (:1-2) | not translated | recorded LIMITATIONS :57 |
| redeemer unused in source | left unconstrained, no dispatch invented | recorded LIMITATIONS :58 |

**Guard order preserved**: signature (:36) then deadline (:37) → artifact :53
then :54. **No value/output/mint constraint invented** — the source states
none; the artifact adds none. **No arithmetic, no clock** (PAS-10 ✓).

**Strictness independently re-derived from the pinned `interval.py` (C13, exact
line numbers).** `make_from` (:99-104) builds `LowerBoundPOSIXTime(Finite(deadline),
TrueData())` — closed lower at the deadline — and `UpperBoundPOSIXTime(PosInfPOSIXTime(),
TrueData())` — closed +infinity upper. `contains` (:79-83) requires
`lower ∈ {1,0}` and `upper ∈ {0,-1}` under the inverted `compare` convention
(:8-18). Upper component, for any transaction upper bound: finite →
`compare_extended` (:32-44) gives `compare(1,0) = -1`; closed +inf → tie-break
`compare(1,1) = 0`; open +inf → tie-break `compare(a_val=1, b_val=0) = -1`
(:61-63). So the upper component is satisfied **unconditionally** and
containment reduces to the lower-bound comparison — the artifact's inclusive
`StartsAtOrAfter` (not FC06's strict `StartsAfter`) is the strictness-exact
choice (PAS-10), and header :13-15's claim that a validity lower bound exactly
at the deadline passes is correct for both closed (`compare(1,1)=0`) and open
(`compare(0,1)=1`) transaction lower bounds at the deadline. Header citations
`interval.py:99-104` and `:79-83` are line-exact.

**Erratum E2 (non-blocking)** against LIMITATIONS :53 — see the errata section.
The recorded *conclusion* (possible 1 ms slack, route-dependent, not
machine-checked) is correct; only the mechanism label is imprecise.

### 2. Surface legality — PASS (round-1 blocking finding resolved)

The file is now a coherent member of the route register, and every form is
individually authority-sanctioned:

- `program <Name>;` shell — PAS-01, FC01:1 (C11);
- `params Context` — FC01:2;
- `purpose spending` — PAS-03, FC07:3, FC04:3 (ordering after `params`
  byte-attested FC04:2-3);
- multi-line `type VestingParams record … end;` with `PaymentKeyHash`/`Integer`
  field types only — PAS-04, FC01:3-6 (record body byte-identical);
- `require Context.Tx.SignedBy(Datum.beneficiary);` — PAS-05/PAS-08, FC01:8;
- `require Context.Validity.StartsAtOrAfter(Datum.deadline);` — PAS-10, FC01:9;
- final bare `accept` + `end.` — PAS-07, FC01:10-11.

No invented syntax, no cross-language leakage, no foreign comment forms, no
`reject(…)`, no compound conditions, no pseudo-imports, no embedded UPLC
(A7 ✓; C14 zero-hit grep over the code body). No register mixing: the round-1
F1 mechanism (a `plutus` clause diverting the file to the Menhir script-record
route that cannot parse the multi-line record block) is eliminated at the root
— the whole-file `plutus` token exists only as the header provenance field
`plutus-era: v3` (:39), inside a `(** … *)` comment (C14).

A3 judged by sanction (per the ask), not by route behavior: all forms are
route-register-sanctioned by the style guide + FC00-FC07 exemplars, and the
mechanical gate confirms (C5, exit 0 — the parse-gate note :383-384 expectation
for route-register artifacts is met).

### 3. Idiomaticity — PASS

The shell reads exactly like the canonical exemplar it is built from:
FC01-claim with the FC04 `purpose` line inserted (C6/C7/C11). PAS-14 naming:
slug-derived PascalCase `OpshinExampleVesting` (unit slug
`CU-112-opshin-example-vesting`), PascalCase `VestingParams` (the source's own
type name, vesting.py:6), lowercase fields `beneficiary`/`deadline` (matching
FC01:4-5 and the source field names), lowercase keywords throughout. PAS-07:
one condition per `require`, each ending `;`, final bare `accept`. PAS-02
header form. The register decision is now explicit in LIMITATIONS (F4
correction), so a future reader does not have to reverse-engineer it. No
findings.

### 4. Honesty — PASS

No fabricated or invented evidence anywhere:

- VERIFICATION.md pascard row (command form, exit 0, `parsed-clean`, three-line
  diagnostic) reproduces byte-for-byte against my own run (C5 vs :39-42). A5 ✓.
- Source sha256 — my `shasum` (C1) matches SOURCE.md:9, artifact :36, and the
  round-1 pin.
- Pin `870817746fecf13ac7d0bdea99ff3f35702c38ae` — artifact :34 = SOURCE.md:7
  = snapshot directory name (round-1 C20 also tied it to
  `.corpus-provenance.json`).
- License MIT — re-verified from the pinned `LICENSE.txt` text itself (C13),
  not taken on trust. No GPL/AGPL → A8 needs no user decision.
- The LIMITATIONS cross-references to the round-1 review (C5/C7/C9, F2/F3/F4,
  Option A/B) all match the round-1 dossier's actual content (C10 vs the
  round-1 REVIEW.md I read in full).
- LIMITATIONS does not overstate: it records the 1 ms slack possibility as
  "not machine-checked at this pin" (:53), keeps lane-uncertainty 3 (bytes
  length not source-checked), and lane-uncertainty 4 honestly states the parse
  gate was not run by the authoring lane and that the repaired file stayed
  unverified until the controller re-ran the gate — which the regenerated
  VERIFICATION.md (2026-09-23, exit 0) shows the controller then did.
- `reviewer: queued` (:43) remains accurate: this round-2 verdict is not yet
  integrated; the controller fills the reviewer id at integration (round-1
  established the same convention).

**Erratum E1 (non-blocking)**: artifact header :17-20 contains a factually
wrong direction claim about the pinned source — see below. It is *not* a
class-4 finding: it is conservative (claims a corner where the source would be
stricter than it actually is — i.e., it understates the translation's
fidelity), it fabricates no verification datum, and no limitations entry is
missing. It was introduced by applying round-1 F3's prescribed sentence
verbatim. Recorded for a controller erratum pass.

### 5. License/provenance — PASS

All plan §8-A1 / PAS-02 fields present and correct (artifact :31-43):
`unit-id` ✓, `corpus-row: CC-0112` ✓ (manifest C15), `source-repo: OpShin/opshin`
✓ (C15), `source-commit` ✓, `source-path: examples/smart_contracts/vesting.py`
✓, `source-sha256` ✓ (C1), `license: MIT` ✓ (C13), `purpose: spending` ✓
(C15, A9), `plutus-era: v3` ✓ (prescribed addition, F2 Option A),
`base-commit: 2c2700dcc…` ✓ (= the ask's pin), `date: 2026-09-22` ✓
(translation date, = SOURCE.md:12), `lane: pilot-cc-0112-pascard` ✓,
`reviewer: queued` ✓ (see class 4).

### 6. Parse evidence — PASS

VERIFICATION.md pascard section (:37-43) records the canonical HARNESS.md
command (`dune exec pascard -- parse <artifact>`, executed via
`_build/install/default/bin/pascard` — the installed-binary form the ask
directed me to run, same binary), exit 0, state `parsed-clean`, and the
diagnostic. My reproduction (C5) matches all of it exactly, including the
first line `name: OpshinExampleVesting` the ask quoted. The round-1 mislabel
(`parse-rejected-route-prelock` over a `[PC-PARSE]` diagnostic) is corrected,
and the regenerated file's state-law preamble (:5-7) is consistent with
HARNESS.md's A6 text (C17). A5 ✓.

## A6 determination — `a6_confirmed = false`; coverage = plain `accepted`

A6 (rubric §5, HARNESS.md) applies only when the route **rejects** an artifact
using locked-surface forms. Here the artifact parses clean (C5) and uses no
locked-register form at all (C14: no `uses`, no `var`, no `as`, no
parenthesized `require(…)`). There is no rejection to excuse, so A6 is not
engaged and `a6_confirmed = false` is the honest recording. Per the ask, a
clean exit 0 is acceptable only when every form is sanctioned — that sanction
audit is class 2 above (each form traced to PAS-nn + a byte-attested FC
exemplar), so the coverage row should be recorded as plain **`accepted`**, not
`accepted-pending-route`. This also matches the artifact's own LIMITATIONS
expectation (lane-uncertainty 1: "Expected mechanical state after repair is a
clean parse (exit 0), NOT accepted-pending-route").

## Errata for the controller (non-blocking; outside this dossier's write scope)

### E1 — header :17-20 open-+infinity upper-bound clause has the sign backwards

The revised header says: "only an open +infinity transaction upper bound makes
compare_upper_bound (interval.py:54-63) yield 1, i.e. contains false". The
pinned code gives the opposite. With `a` = the constructed upper bound
`(PosInf, TrueData → closed)` (make_from :103) and `b` = an open +infinity
transaction upper bound `(PosInf, FalseData)`: `compare_extended` (:32-44) maps
both limits via `compare_extended_helper` (:21-29) to `1`, takes the
non-both-finite branch, `compare(1,1) = 0`; the closedness tie-break (:60-63)
then computes `a_val = 1`, `b_val = 0`, `compare(1, 0) = -1` (a > b under the
inverted convention :9-11). `-1 ∈ {0,-1}`, so the upper component of `contains`
(:83) is **satisfied** and containment still reduces to the lower-bound
comparison — semantically right, since a closed +∞ endpoint covers everything
an open +∞ endpoint does. The true statement is: `compare_upper_bound` yields
`-1` for every finite **and** open-+infinity transaction upper bound and `0`
for a closed +infinity one, so the reduction holds for **every** transaction
upper bound; the pre-revise "always-true" phrasing round-1 F3 asked to soften
was in fact correct, and the prescribed qualification inverted the corner.
Suggested erratum fix (controller-owned): replace :17-20 with "— for every
transaction upper bound: compare_upper_bound (interval.py:55-64) yields -1
(finite or open +infinity) or 0 (closed +infinity), so the containment reduces
to the lower-bound comparison unconditionally." Impact on the artifact's policy
content: none — the translated guards (:53-54) are unchanged and remain
strictness-exact; the error is confined to header rationale prose, is
conservative in direction, and the sentence's own "unreachable for a real
Cardano transaction" qualifier stays true. Not a class-1 finding (no
policy-bearing literal/branch/operator of the *translation* is missing,
altered, or inverted), not a class-4 finding (understates rather than
overstates fidelity; no fabricated datum), so it does not block ACCEPT — but
it should be corrected in an erratum pass so the header does not teach a wrong
fact about `interval.py`.

### E2 — LIMITATIONS :53 mechanism attribution is imprecise (conclusion correct)

The entry (prescribed verbatim by round-1 F3) says the source "compare_lower_bound
closedness tie-break (interval.py:65-76) rejects when deadline = t+1" for an
open ledger lower bound at `t`. In the pinned code the rejection fires earlier,
in the limit comparison: `compare_extended(Finite(t+1), Finite(t))` → both
finite → `compare(t+1, t) = -1` (:38-41), so the closedness tie-break (:72-75)
never runs (it executes only when limits compare equal). The recorded
conclusion is unaffected and correct: the source rejects while a
`StartsAtOrAfter` lowering that reads the open bound's effective start as
`t+1` accepts — a possible 1 ms slack, route-dependent, honestly flagged "not
machine-checked at this pin". Suggested erratum fix: "the source's
compare_lower_bound limit comparison (interval.py:67-76, via compare_extended
:32-44) rejects when deadline = t+1".

### N1 — two citations are off by their leading blank lines

`interval.py:54-63` (artifact :19) → `compare_upper_bound` actually spans
**:55-64**; `interval.py:65-76` (LIMITATIONS :53) → `compare_lower_bound`
actually spans **:67-76**. Both cited windows still land inside the intended
functions (including each tie-break line), and the other citations are exact
(`contains` :79-83 ✓, `make_from` :99-104 ✓, `compare` :8-18 ✓). Cosmetic;
fold into the same erratum pass. (The spans originate in round-1's own text.)

## Verdict rationale (final-round law)

- All round-1 corrections (F2 Option A + label fix, F3 both halves, F4) are
  applied **exactly** as prescribed — verified byte-wise against the
  round-1-reviewed blob (C3/C4), not merely against the findings' gist.
- All six rubric classes pass on the revised artifact (above).
- The ask's ACCEPT condition is met: "ACCEPT when all round-1 corrections are
  applied and the six classes pass — record coverage as plain 'accepted' if
  the parse is clean."
- E1/E2/N1 are documented as non-blocking errata rather than a final-round
  REVISE because: (i) none meets any rubric class's blocking definition — no
  policy-bearing element of the translation is affected, no claim is
  overstated, no verification datum is fabricated, no limitations entry is
  missing; (ii) all three were introduced by *verbatim compliance* with
  round-1's own prescribed correction text, so treating them as a failed
  correction would penalize the revise lane for following instructions and
  would contradict round-1's own classification of this prose as "a precision
  nit, not a fidelity break"; (iii) they are conservative in direction (they
  make the artifact look slightly worse than it is). Round-1's blocking
  finding, by contrast, was a real mechanical failure — and it is fixed and
  machine-demonstrated. Consuming the terminal revise round on comment-prose
  sign precision, with REJECT-plus-escalation as the failure mode, would be
  disproportionate under L-5. The controller should fold E1/E2/N1 into the
  post-acceptance erratum pass (artifact text changes are outside this
  reviewer's write scope).

**Coverage recording guidance for the controller:** plain `accepted` (parse
clean at C5; A3 sanction established by the class-2 audit; A6 not engaged).

## What I did NOT check

- **No build, no compile, no `make`, no `dune build`** — per the ask. Parse
  behavior verified only through the installed `pascard parse` binary (C5-C8).
  No UPLC emit, no cost report, no eval, no semantic-equivalence execution.
- **PasCard's lowering of `StartsAtOrAfter` on an open ledger lower bound**
  (the E2/1 ms-slack question) remains not machine-checked — it needs a
  compiler/eval run I am barred from making; LIMITATIONS :53 says exactly this.
- **The route-selector/grammar source files** (`product_compile.ml`,
  `parser.mly`, `canonical_v2.ml`) were **not** re-read this round: the F1
  mechanism they evidenced is moot for the revised artifact (no `plutus`
  clause remains, C14) and the clean parse (C5) supersedes the mechanism
  argument empirically. The LIMITATIONS :54 citations to them are quoted from
  round-1's prescribed text and are attributed as such.
- **The other four languages of CU-112** (`.abas`, `.cabol`, `.clog`,
  `.karda`) and their VERIFICATION rows — out of scope for this ask; their
  LIMITATIONS/VERIFICATION sections were touched by the same revise commit
  under their own round-1 reviews, and I audited only the pascard sections
  (plus sibling wordings where round-1 F3 cited them).
- **CU-041** — parsed for context only (C8, exit 0, confirming the lane-wide
  repair landed); its content, companions, and verdict belong to its own
  reviewer.
- **No campaign ledger was read or written** (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `STATUS.md`, the modified `migration-ledger.json` in git status), and no
  other round-2 reviewer's dossier was consulted, to keep the verdict
  independent. The corpus manifest was read read-only for the CC-0112 row
  (C15).
- **Corpus code was never executed**; the corpus root was read only.
- **Phase 8 authority** was not re-read this round: round-1 established it
  neither sanctions nor forbids the (now-removed) `plutus`-clause combination,
  and the revised artifact rests entirely on route-register forms whose
  sanction is the style guide + FC00-FC07 exemplars (C16, C11).

## Write discipline

Only two files were created, both inside this dossier: `REVIEW.md` (this file)
and `SHA256SUMS`. Nothing under `examples/`, `src/`, `test/`, `Makefile`, any
campaign ledger, or `lode/language-family/locked-surface-migration-2026-09-14/`
was modified. The artifact and its companions are unmodified (hashes in
`SHA256SUMS` were taken before writing and are re-verifiable after). No
`git add`, no `git commit`, no branch change, no `dune build`, no `make`.
