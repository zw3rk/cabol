# REVIEW (W7 round 1) — CU-081-cardano-ctf-aiken-challenges x pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. The artifact may be recorded accepted (plain ACCEPT, not
accepted-pending-route: the pascard route accepts it — the parse gate was
reproduced clean this session, exit 0, matching the recorded gate exactly).
Every policy-bearing element of the pinned source is either traced or recorded
in `LIMITATIONS.md` with source-line citations I verified line-by-line against
the corpus checkout; every surface form is sanctioned (PAS-17 shell 4,
byte-shape identical to the accepted CU-084 precedent); every testable
header/SOURCE/LIMITATIONS/VERIFICATION claim I could check verified against
reality. Per PAS-19 (whole policy inexpressible ⇒ "review sets the posture"):
as reviewer I **set/confirm the posture as documented fail-open bare accept** —
the only spellable rung on a surface with no `reject` and no not-exported
posture, exactly the accepted CU-084 precedent for a wholly inexpressible
spend policy — with the standing law that the artifact must never be deployed
in the source's place (the artifact correctly makes no semantic-equivalence
claim). Two non-blocking items are recorded below: a controller-note wording
observation (§ Controller-fix audit) and a unit-level posture-divergence
reconciliation item for the controller (per the review ask, a reconciliation
item, not a per-cell defect).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.pascard`
- Artifact sha256: `b971e47f66733852fa54be55b010d21e85a9e8034512e5ad1aa3286ec5c80648` — verified this session with `shasum -a 256`; matches the ask's pin and the `coverage.jsonl` row (line 677)
- Corpus row: CC-0081 (Cardano CTF Aiken challenges, category "Security challenge collection", license GPL-3.0)
- Corpus source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/Invariant-0/cardano-ctf/43de1e418667/bank_10_transfer/validators/bank.ak`, sha256 `682a8305b27be887940bf44fc5f36f1623ffb4f92858f0d4af433ac0938dea76` — re-verified this session with `shasum -a 256`, matches the ask / header / SOURCE.md / units.jsonl; **read in full (167 lines)**; the header-cited companions `lib/utils.ak` (27 lines) and `lib/types.ak` (26 lines) were also read in full and hash-pinned below
- License: GPL-3.0 — W7 user-ruling promotion row; the corpus ledger records the user decisions (units.jsonl "PROMOTED 2026-09-23 … directive 'all'"; dispositions.jsonl t28_resolution "2026-09-30 user decision (AskUserQuestion): makeup wave"); judged as disclosure per the ask — the header carries `license: GPL-3.0` verbatim
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin)
- Units-of-record rows: `corpus-idiomatic/cardano-2026-08-29/units.jsonl` line 137 (unit id, CC-0081, repo/pin/path/sha256, GPL-3.0, split note) and `coverage.jsonl` line 677 (artifact sha, lane `w7-cu-0081-pascard`, parse_exit 0 / parsed-clean / diagnostic `name: CardanoCtfBank`, reviewer `queued`, review `queued (W7 r1)`) — both read this session; every header value cross-checks (§ Class 5)

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction after the
Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date 2026-09-30;
campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W7 review round
1 (campaign plan T-21). Reviewer is not the author lane; the translator's
self-report was never seen, requested, or reconstructed (bias control, plan
§9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md are controller-assembled
companions and were audited claim-by-claim against reality; none of their
claims was credited as proof — every check below is my own run or my own read.

---

## Class 1 — Fidelity (blocking): PASS

The source (`bank.ak`, read in full) is the bank_10_transfer spending
validator: parameterized by `config_policy_id` (bank.ak:14), its `spend` leg
ignores its own datum and redeemer (`_datum: Option<Data>`, `_redeemer: Void`,
bank.ak:16-17 — verified: both underscore-bound, never used) and enforces:
config lookup on a reference input (bank.ak:23-24 → utils.ak:12-26), own-input
find and `Script(own_credential)` unwrap (bank.ak:25-27), exactly-one bank
script input and output (bank.ak:30-35), lovelace reads and
`fund_difference` subtraction (bank.ak:37-38, 63), account input/output
filtering by the config credential (bank.ak:40-58), account-output datum reads
(utils.ak:6-10), minted-account-token inspection (bank.ak:65-66), a three-arm
shape dispatch over 0/1/2 account inputs (transfer bank.ak:72-110 /
deposit-withdraw :111-133 / account-open :134-153) with the >2 guard fail
(:154), and the final `balance >= 0` (:160); `else(_) { fail }` (:164-166)
fails every other purpose. **Every one of these elements is recorded as
inexpressible in `LIMITATIONS.md` §pascard (lines 22-33) with source-line
citations, and I verified each citation against the corpus checkout** — all
line numbers are accurate (bank.ak:14, 15-18, 23-24, 27-35, 37-38, 40-58, 63,
65-66, 71-155, 72-110, 111-133, 134-153, 154, 160, 164-166; utils.ak:6-10,
12-26; types.ak:22, 25 — the constants `account_token_name = "A"` and
`config_token_name = "CONFIG"` are at exactly types.ak:22 and :25).

Nothing expressible was silently dropped, because **nothing is expressible**:
I independently enumerated the surface's evidenced guards (SignedBy, validity
StartsAfter/StartsAtOrAfter, ValuePaidToAtLeast, MintsExactlyOne,
AuthoritySpent, Redeemer.Message/Sha256, CountUnique multisig — style guide
PAS-07..PAS-13) and each fails fidelity here: the source has no signers and no
deadlines (verified — no signatory or time-validity check anywhere in
bank.ak), payees are script addresses not pkh hashes, amounts are computed
from `fund_difference` (no arithmetic, PAS-15(11)), and
`Context.Tx.MintsExactlyOne()` would **reject the source-legal mint-free
deposit/withdraw/transfer flows** (bank.ak:82 and :117 require
`list.is_empty(minted_account_tokens)`) — the header's recorded non-reuse
reasoning (artifact lines 28-32) is sound and matches the accepted CU-084
non-reuse precedent. The validator parameter `config_policy_id` is dropped,
not fabricated and not datum-relocated, with the recorded impossibility (no
consuming form under spending; no byte-string datum field type, PAS-15(10)) —
this follows the accepted CU-152 precedent verbatim (I read CU-152's pascard
header + LIMITATIONS: same PAS-21(3)+PAS-15(10) reasoning, same "not
fabricated as a hex literal" discipline). Declaring a datum record or a
redeemer action enum would fabricate an ABI the source does not have (its
redeemer is `Void`, its own datum ignored) — correctly none is declared. The
net acceptance relation is stated and is true: the artifact's acceptance set
strictly contains the source-accepted spending set (e.g. a spend with no bank
script output is source-rejected, artifact-accepted). Purpose preserved (A9):
source is `spend(…)` with `else(_)` fail ⇒ spending-pinned; artifact header
`purpose: spending`, body `purpose spending`.

## Class 2 — Surface legality (blocking): PASS

The file is exactly **PAS-17 shell 4** ("Bare era+purpose minimal"):
`program CardanoCtfBank;` / `plutus v3` / `purpose spending` / `params
Context` / `begin` / `accept` / `end.` (artifact lines 60-66) — clause order,
semicolon placement (none after the shell-4 clause lines), bare final
`accept` with no semicolon, and `end.` terminator are **byte-shape identical
to the accepted CU-084 artifact** (`CU-084-transaction-level-minting.pascard:48-54`,
read this session), which the style guide itself pins as the shell-4 DO, and
to CU-201 `.pascard:31-35`. Era/purpose clauses are sanctioned by FC07
(`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:2-3`, read
this session — `plutus v3` and `purpose spending` with no semicolons, exactly
as here); the leading `(** … *)` provenance comment is sanctioned by PAS-02
(FC05/FC06 set the form). No invented syntax, no dossier-only forms, no
cross-language leakage, no pseudo-imports, no embedded UPLC (A7). The Phase 8
authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`,
grepped this session) declares the locked fixture normative and PasCard
Pascal-shaped — the artifact's clause vocabulary (program/plutus v3/params/
begin/accept/end.) is a subset of both the locked fixture
(`test/family/locked_fc01/family_vesting_claim.pascard`, read this session)
and the FC07 route register, contradicting nothing in the authority. The
artifact parses clean on today's route, and per the ask I judged A3 **by
sanction, not route acceptance**: every form is sanctioned, so the clean
parse is legitimate, not an old-register tell.

## Class 3 — Idiomaticity (quality): PASS

Program name `CardanoCtfBank` is a subject-refined slug derivation (family
prefix CardanoCtf + subject Bank, from validator `bank` /
`bank_10_transfer`), disclosed with reasoning in LIMITATIONS.md:35. I surveyed
all 127 accepted pascard artifacts' program names this session: the
slug-PascalCase convention dominates and subject-refined names have accepted
precedent (CU-053 `Cip113BlacklistMint`, CU-225 `HydrozoaDisputeResolution`,
CU-029 `CardanoFoundationTemplateSimpleTransfer` completing a truncated
slug), so this is a convention-consistent choice, not a deviation needing
justification. The 12-key provenance block is in the canonical order
(unit-id, corpus-row, source-repo, source-commit, source-path,
source-sha256, license, purpose, base-commit, date, lane, reviewer) exactly
as CU-084/CU-201. Register consistency inside the file is exact (shell-4
route register throughout; no locked-register `require(…)` parenthesization
mixed in, no `uses` clause). No idiomaticity findings.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited; none overstated, none fabricated:

- Hashes: `shasum -a 256` on bank.ak → `682a8305…dea76` (matches ask, header,
  SOURCE.md, units.jsonl); on the artifact → `b971e47f…0648` (matches ask,
  coverage.jsonl).
- Parse gate: reproduced myself (§ Class 6) — exit 0, first diagnostic line
  `name: CardanoCtfBank`, exactly as VERIFICATION.md records.
- All 12 header values cross-check against units.jsonl line 137 and
  coverage.jsonl line 677 (repo, commit, path, sha256, license GPL-3.0,
  base commit, date 2026-09-30, lane `w7-cu-0081-pascard`, reviewer
  `queued`).
- Every source-line citation in header and LIMITATIONS verified against the
  corpus checkout (§ Class 1).
- The net-relation sentence required by PAS-19 is present and true
  (LIMITATIONS:22, header:40-42: weaker / fail-open / strictly-contains).
- The LIMITATIONS honestly disclose what the lane did NOT do (parse gate not
  run in-lane, license not independently verified, program-name judgment
  call, posture left to review) — the correct direction of honesty.
- "5/5 provenance_ok" (SOURCE.md:16): the underlying facts all verify; the
  lanes' self-verification act itself is not independently checkable and is
  not credited as proof.

### Controller-fix audit (non-blocking observation)

VERIFICATION.md's "controller r1 gate note" says the lane's 12-key block "sat
after the prose banner" and "was moved to the file top in canonical order".
The committed file has the keys **after** the prose banner (lines 47-58,
terminator at :58) — i.e. the arrangement of the accepted CU-084/CU-201 pilot
precedents, not a keys-first arrangement (which other W7 units do carry:
CU-083/105/106 keys at line 2, CU-085/104 prose-first). Read literally,
"moved to the file top" does not match the committed state; read as "moved
into the leading comment at the top of the file, in canonical key order" it
does. I could not diff the pre-fix state (the artifact has exactly one commit,
`0851e64b7`, which folded the fix in before commit — `git log --follow` run
this session). Every substantive claim of the note is independently true
(12 keys, canonical order, values verified against units.jsonl — I verified
all 12; comment-position-only edit; parse exit 0 reproduced), so this is a
wording-precision defect in a controller process note, not fabricated
verification data. Recorded for the controller; not a scored finding.

## Class 5 — License / provenance (blocking): PASS

Header block complete: unit-id, corpus-row CC-0081, repo
`https://github.com/Invariant-0/cardano-ctf`, commit
`43de1e4186674f10563f30b29cc2bc1f743cf30d`, path
`bank_10_transfer/validators/bank.ak`, source-sha256 (verified mine), license
`GPL-3.0`, purpose `spending`, base commit, date 2026-09-30, lane
`w7-cu-0081-pascard`, reviewer `queued`. All values match units.jsonl and
coverage.jsonl. `reviewer: queued` is correct — coverage.jsonl records review
`queued (W7 r1)`, i.e. no earlier review round for this artifact, and the ask
permits `queued`-plus-reviewer-id only for artifacts already through a round.
Lane id matches coverage.jsonl exactly (PAS-21(2)). GPL hygiene (A8): the
user decision is recorded in the ledgers — units.jsonl "PROMOTED 2026-09-23:
explicit user license decision (directive 'all')", dispositions.jsonl row 34
`t28_resolution` "2026-09-30 user decision (AskUserQuestion): makeup wave",
and the W7 selection record (`waves/W7-makeup-selection.md:22-23,45`) pins the
unit split to `bank_10_transfer/validators/bank.ak` with the 26-project
remainder explicitly unselected. The subject selection was controller-pinned
at selection time (not a lane judgment call), is disclosed in the header's
first line, and the per-language subject-disclosure duty is satisfied.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md §pascard records command (`dune exec pascard -- parse` via
`_build/install/default/bin/pascard` snapshot), exit 0, mechanical state
`parsed-clean (controller re-gate 2026-09-30)`, diagnostic `name:
CardanoCtfBank`. I reproduced the gate myself with the exact command the ask
names, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-081-cardano-ctf-aiken-challenges/CU-081-cardano-ctf-aiken-challenges.pascard
name: CardanoCtfBank
params: [Context]
body: [accept]
$ echo $?
0
```

Exit 0; first diagnostic line `name: CardanoCtfBank` — matches VERIFICATION.md
and coverage.jsonl exactly. No unlogged failures. **A6 determination:
a6_confirmed = true** — every form the artifact uses is authority-sanctioned
(§ Class 2) and there is no parse failure to reproduce; the clean parse is
reproduced and logged here. (The binary is a symlink to
`src/pascard/pascard_main.exe` dated Sep 29 04:25; it ran without error; I did
not build anything, per the ask.)

---

## Posture ruling (PAS-19, reviewer duty) and unit-level reconciliation item

The whole bank accounting policy is inexpressible on the locked PasCard
surface; LIMITATIONS.md says so explicitly; the surface has no `reject`
statement (PAS-15(4)) and no not-exported posture, so the bare `accept` is
the only spellable rung and is precisely the CU-084-accepted precedent for a
wholly inexpressible spend policy. **I set the posture: documented fail-open,
accepted.** The fail-open direction is recorded in both header and
LIMITATIONS with the true net relation, and no semantic-equivalence claim is
made anywhere — deployment in the source's place remains barred by campaign
law. Cross-language note for the controller (a reconciliation item per the
ask, **not** a per-cell defect): the adabasic/karda/cardalog siblings of this
unit are fail-closed (REJECT / reject-all / refused shell) while this pascard
cell is fail-open — each at its own surface's highest available rung, each
self-disclosed by its lane; the controller may wish to record the
unit-level mixed-posture story once, as the adabasic and cardalog lanes
already suggested.

## Checks run (all this session)

1. `shasum -a 256` on corpus source `bank.ak` and on the artifact — both match
   the ask / header / SOURCE.md / units.jsonl / coverage.jsonl.
2. Full read of `bank.ak` (167 lines), `lib/utils.ak` (27), `lib/types.ak`
   (26); every line citation in header/LIMITATIONS verified.
3. Parse gate: `_build/install/default/bin/pascard parse <artifact>` from the
   repo root — exit 0, `name: CardanoCtfBank` (reproduces VERIFICATION.md).
4. `units.jsonl` line 137, `coverage.jsonl` line 677, `dispositions.jsonl`
   line 34, `waves/W7-makeup-selection.md:22-23,45` — provenance, license
   ruling, split pin, lane id, reviewer token all cross-checked.
5. Style-authority reads: locked fixture `family_vesting_claim.pascard`, FC07
   `port.pascard`, accepted precedents CU-084 / CU-201 / CU-152 (header +
   LIMITATIONS) — shell-4 shape and parameter-drop precedent confirmed.
6. Program-name convention survey across all 127 accepted pascard artifacts
   (script over coverage.jsonl + artifact files).
7. Header-arrangement survey across W7 pascard artifacts (CU-083, CU-085,
   CU-103, CU-104, CU-105, CU-106).
8. `git log --oneline --follow` on the artifact (single commit `0851e64b7`).
9. Phase 8 authority grep (`PHASE8-DESIGN-ACTIONS.html`) for the PasCard
   sections (locked fixture normative; Pascal shape).

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the pascard
  binary's staleness against HEAD `src/` was not assessed — it executed fine.
- I did not verify the lanes' "5/5 provenance_ok" self-verification acts
  beyond the underlying facts (all of which I did verify independently).
- I did not review the sibling artifacts (.cabol/.abas/.karda/.clog) or their
  claims — out of scope for this per-artifact review; sibling-posture remarks
  above rely on the sibling lanes' own LIMITATIONS disclosures, cited as
  controller-reconciliation input, not as proof.
- I did not execute any corpus code (campaign law) and wrote nothing outside
  this dossier.
