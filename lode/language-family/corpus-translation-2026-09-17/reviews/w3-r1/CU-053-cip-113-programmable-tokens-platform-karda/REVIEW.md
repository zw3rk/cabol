# REVIEW — CU-053-cip-113-programmable-tokens-platform × karda (W3 round 1)

**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6 (a6_confirmed = true;
route rejects at the base commit with a reproduced, logged diagnostic). Zero blocking
findings in all six rubric classes; two advisory notes below (non-blocking,
non-verdict-changing).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.karda`
  sha256 `c08bfc20da903d45ce53bbc7a4b9c0c343e69b8cb48fbd32a9b89586bd2cbdf5` — verified by my
  own `shasum -a 256` run, matches the ask.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cip113-programmable-tokens-platform/e63fa0af433e/src/substandards/freeze-and-seize/validators/blacklist_mint.ak`
  sha256 `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327` — verified by my
  own `shasum -a 256` run, matches the ask, SOURCE.md, and the artifact header. Read in full
  (146 lines). The three imported library files the artifact cites for its contract prose were
  also read in full and audited line-by-line: `lib/linked_list.ak` (211 lines), `lib/types.ak`
  (117 lines), `lib/utils.ak` (131 lines).
- **a6_confirmed:** true. (1) Every locked-surface form the artifact uses — q slash comments
  only, one `/` per line at column 0, plus five bare `/` separator lines and one blank line;
  109 lines total, zero code — is sanctioned by KRD-02 and the locked fixture
  (`test/family/locked_fc01/family_vesting_claim.karda:1`). No invented syntax and no
  unsanctioned construct exists in the file for the route to reject. (2) The parse failure is
  reproduced by me and logged in VERIFICATION.md (both: exit 1, first diagnostic
  `karda vector: empty` — verbatim identical).
- **Shape of the artifact:** a code-free disposition record: A1 provenance header (lines 1–12)
  plus contract-prose comments (lines 14–109) keeping every policy leg of the source as its
  contract with capability-gap reasoning. This is the accepted CU-201 pilot shape
  (`examples/corpus-idiomatic/cardano-2026-08-29/CU-201-nft-mint/CU-201-nft-mint.karda`,
  pilot-r1 ACCEPT, same comments-only posture and the same recorded mechanical gate) and the
  KRD-17 DO disposition ("no minting combinator exists (KRD-15(2)), so the artifact records
  the gap and registers no entry").

## Reviewer identity

- Model: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max.
  Review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted
  (fallback law: CLAUDE.md review-provider substitutions; DEFECT-REMEDIATION-PACKET-2026-09-27
  §2 names GLM-5.3 as the fallback when Kimi is unavailable).
- Date: 2026-09-27. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified
  present via `git cat-file -t` (a commit: `2c2700dcc review(stage0): accept finite R4 exit
  correction`). W3 review round 1 (campaign plan T-21).
- Bias control honored: the translator's self-report was not requested or reconstructed.
  SOURCE.md and LIMITATIONS.md were treated as controller-assembled claims and audited against
  reality; none was credited as proof. The artifact, source, libraries, style guide, fixture,
  and rubric were read and the parse gate reproduced before I opened the CU-201 pilot-r1
  precedent dossier (which the ask itself names as accepted precedent context). No corpus code
  was executed. Writes were confined to this dossier directory (REVIEW.md, SHA256SUMS).

## Class 1 — Fidelity (blocking): PASS

Source (`blacklist_mint.ak`, all 146 lines read) vs artifact. The artifact spells no code; the
fidelity test is whether every policy-bearing literal, branch, operator, and state transition is
traceable in the artifact prose or LIMITATIONS.md (karda section), with nothing silenced. Every
element traces, and every line citation I checked is exact:

| Source element | blacklist_mint.ak line(s) | Where traceable (verified) |
|---|---|---|
| `validator blacklist_mint(utxo_ref, manager_pkh)` parameters | 21 | artifact lines 30–36 (no locked home: KRD-12, KRD-19(3)); LIMITATIONS karda line 66 |
| `mint(redeemer: BlacklistRedeemer, policy_id, self)` only live endpoint | 22 | artifact lines 17–20 (`purpose: minting` header line 8) |
| `else(_) { fail }` every other purpose | 143–145 | artifact lines 19–20 |
| `collect_node_ios(self, policy_id)` prelude | 24 | artifact lines 38–44 (token-ownership filtering + same-address rule, verified against `linked_list.ak:77-108`); LIMITATIONS line 59 |
| Init: `list.any(self.inputs, …== utxo_ref)` one-shot guard, at-least-one | 28–32 | artifact lines 49–52 (the any≠exactly-once distinction is explicit); LIMITATIONS line 57 |
| Init: `validate_blacklist_init` — zero node inputs, one node output, empty key, 0xff sentinel next, `has_nft` origin mint | 34; `linked_list.ak:136-155` | artifact lines 52–60, verified against the library: `expect [node_output]` (143), `list.is_empty` (148), `node.key == #""` (150), `node.next == #"ff…ff"` (151), `assets.has_nft(mint, node_cs, origin_node_tn)` (153) with `origin_node_tn = #""` (`types.ak:8`) |
| Insert: manager signature `list.any(self.extra_signatories, …== manager_pkh)` | 39–43 | artifact lines 61–63, 103–106 (KRD-10 attested form named); LIMITATIONS line 58 |
| Insert: `expect [covering_input] = node_inputs`, inline datum → `BlacklistNode` | 46–48; `types.ak:36-41` | artifact lines 63–65; `types.ak:36-41` is exactly the two-field `BlacklistNode {key, next}` |
| Insert: `has_nft(self.mint, policy_id, key)` single mint | 51 | artifact lines 65–66; LIMITATIONS line 63 |
| Insert: `is_updated_blacklist_node` (key unchanged, next→key) / `is_inserted_blacklist_node` (key, old next) | 62–66, 68–74; `linked_list.ak:204-210`, `195-201` | artifact lines 66–72, verified against both helper bodies (`node.key == original_key && node.next == insert_key`; `node.key == insert_key && node.next == next_key`) |
| Insert: 28-byte key check `length_of_bytearray(key) == 28` | 77 | artifact lines 72–73; LIMITATIONS line 62 |
| Insert: `bytearray_lt(covering.key, key)`, `bytearray_lt(key, covering.next)` strict-between | 81–82; `utils.ak:103-105` (`builtin.less_than_bytearray`) | artifact lines 73–77; LIMITATIONS line 61 |
| Insert: `list.length(output_nodes) == 2` | 84 | artifact line 67 |
| Node output shape: 2 unique tokens, 1 policy token, inline BlacklistNode datum, `key < next`, qty 1, name = key or origin | `linked_list.ak:47-74`; `utils.ak:45-49` (`count_unique_tokens`), `utils.ak:12-15` (`expect_inline_datum`) | artifact lines 90–97 — all five sub-checks present, all four library citations exact |
| Remove: manager signature | 92–96 | artifact line 78 |
| Remove: two node inputs decoded, one validated output | 98–108, 111–113 | artifact lines 79–81 |
| Remove: burn exactly one `quantity_of(self.mint, policy_id, key) == -1` | 116–117 | artifact lines 81–82; LIMITATIONS line 63 |
| Remove: three-way merge dispatch (node_a / node_b / else-fail) incl. label `"Neither input matches the key to remove"` | 120–130 | artifact lines 82–89 — both mirrored legs and the else-fail label verbatim; LIMITATIONS line 65 |
| Remove: `list.length(node_inputs) == 2` | 136 | artifact line 79 (exactly-two node inputs) |

No silent simplification (nothing was spelled, and every leg is recorded); nothing altered or
inverted. **Purpose never swapped:** the source's only live endpoint is `mint` (line 22); the
artifact states `purpose: minting`, registers no `spendingValidator` and exports nothing —
registering the only sanctioned combinator would fix a spending purpose the source does not
declare (Phase 8: purpose is fixed by the combinator call site; KRD-03/LD-K3). The net
acceptance relation is stated as required by KRD-17: "the artifact admits no transaction,
strictly stronger than the source" (artifact lines 26–28; LIMITATIONS karda line 55) — correct
direction (a no-export artifact accepts nothing; the source conditionally accepts Init/Insert/
Remove mints).

**Expressible subset is genuinely empty — verified, not taken on faith.** The locked surface
sanctions only q bindings/lambdas/application, symbol-key lookup, membership, comparisons,
`+/`/`&/` reductions, `require`, Boolean atoms, the six frozen extensions, and the documented
TxInfo checked views (KRD-15 preamble; Phase 8 freeze verified at
`PHASE8-DESIGN-ACTIONS.html` §"Karda actions": "Freeze module, top-level imports:, namespace
resolution, constrType, cast, spendingValidator, and exportValidator" — no minting combinator).
Every leg of this policy turns on byte-array comparison/equality (no attested byte-comparison
or byte-equality form — the guide's attested comparisons are integer/PosixTime), ledger
traversal (KRD-15(5)), mint/value inspection (KRD-15(6)), inline-datum extraction, or
constructor dispatch (KRD-15(4)) — so no `require`-guard translation of any leg is reachable,
exactly as the artifact argues (lines 99–102). See advisory note A-N1 for the one marginal
case (the manager-membership leg) and why it does not block.

## Class 2 — Surface legality (blocking): PASS

The file contains only q slash comments: 103 lines matching `^/ ` at column 0 plus five bare
`/` separator lines and one blank line (grep `-v '^/ '` → lines 13, 29, 37, 45, 48, 98; the
bare `/` is the same separator convention as the accepted CU-201 artifact). Slash-at-line-start
is the comment form of the locked fixture (`family_vesting_claim.karda:1`) and KRD-02 ("Slash
starts a comment at line start or after whitespace"). KRD-01 layer citation present (artifact
lines 14–16: "translated onto the locked Karda surface"). No percent comments, no pre-lock
vocabulary, no code at all — hence no invented syntax and no cross-language leakage (the single
grep hit for "Aiken" at line 17 is provenance prose describing the source; the words "bytearray"
/ "list.any" appear only inside quoted source-mapping documentation). A7 clean: no host-language
code, no pseudo-imports (no `imports:` line — nothing is imported or compiled), no embedded
UPLC, no expected-answer tables. **W3 minting-shell trap: N/A** — the artifact uses no
`Context.Tx.MintsExactlyOne` / `Context.Tx.AuthoritySpent` forms and no `plutus v3` pragma
(grep verified), so the known v3-pragma-plus-mint-forms grammar failure cannot arise. Route
behavior is not the legality test: the base-commit route rejects even the locked fixture
(reproduced below), and the artifact's own nonzero exit is evidence under A6, not a defect.

## Class 3 — Idiomaticity (quality): PASS

The artifact reads exactly like the campaign's sanctioned disposition-record shape: A1 header
block in the KRD-02 order and spelling (identical field sequence to CU-201/CU-052), unit-based
lane id `w3-cu-0053-karda` matching the campaign-wide convention (`w1-`/`w2-`/`w3-cu-NNNN-karda`
— verified by grepping `^/ lane:` across all 84 karda artifacts in the corpus-idiomatic tree;
no deviation), reviewer `queued` (correct for a round-1 artifact — KRD-19(1)), and a
contract-prose block that names the style-rule ids it leans on (KRD-15 items, KRD-17, KRD-12,
KRD-19(3), KRD-10). The no-export choice for whole-body minting-endpoint logic is the KRD-17 DO
disposition and the accepted CU-201 precedent; the deviation risk the W3 ask flags (diverging
from accepted precedent without recorded justification) does not arise — the disposition cites
its precedent explicitly (artifact lines 23–28).

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md and the karda section of LIMITATIONS.md was audited; none
overstates:

- **Hash claims:** re-ran `shasum -a 256` myself on source and artifact — both match exactly
  what SOURCE.md, LIMITATIONS, and the header state.
- **Line citations:** all checked citations are exact (table in Class 1): `linked_list.ak`
  47-74 / 77-108 / 136-155 / 151 / 195-201 / 204-210, `types.ak` 8 / 36-41, `utils.ak`
  12-15 / 45-49 / 103-105, source lines 21-146 / 22 / 24 / 28-32 / 34 / 39-43 / 46-48 / 51 /
  62-66 / 68-74 / 77 / 81-82 / 84 / 92-96 / 98-108 / 111-113 / 116-117 / 120-130 / 136 /
  143-145.
- **Sentinel width:** counted the literal at `linked_list.ak:151` by command — 60 hex chars =
  30 bytes, as LIMITATIONS records (and correctly does not "correct" to 28).
- **`has_nft` nuance:** LIMITATIONS records the check as "quantity 1 of the named asset" while
  noting the source comment (linked_list.ak:130/152) claims the stronger "and no other tokens
  from this policy" — verified: the code calls `assets.has_nft`, the stronger claim is only in
  the comment. Recording the check, not the comment, is the honest direction, and the artifact
  prose (lines 56–58) matches it.
- **any vs exactly-once:** the one-shot guard is recorded as at-least-one (source uses
  `list.any`), matching the source exactly rather than the stronger folklore reading.
- **Sibling-status honesty:** LIMITATIONS discloses that CU-052 is itself `reviewer: queued`
  (verified — CU-052 `.karda` header line 12), so the disposition rests on CU-201 + KRD-17, not
  on an unreviewed sibling's example. Correct provenance discipline.
- **Route disclosure:** the karda LIMITATIONS states the lane ran no parser (the ask forbade
  it) and that verification is controller-owned A6 — consistent with VERIFICATION.md recording
  the controller-run gate, which I then reproduced independently.
- **Net-relation sentence:** present and directionally correct (strictly stronger / admits no
  transaction), as KRD-17 requires.

## Class 5 — License / provenance (blocking): PASS

Header block complete at artifact lines 1–12: unit id, corpus row CC-0053, repo
`cardano-foundation/cip113-programmable-tokens-platform`, pin `e63fa0af433…`, path
`src/substandards/freeze-and-seize/validators/blacklist_mint.ak`, source sha256 (verified),
license Apache-2.0 (verified against the pinned repo's LICENSE file — "Apache License"),
base commit `2c2700dcc…` (verified present in git), date 2026-09-27, lane `w3-cu-0053-karda`,
reviewer `queued` (correct: W3 round 1, not yet through an earlier review round), purpose
minting. SOURCE.md carries the same data plus the five sibling artifact paths, all of which
exist in the unit directory (verified by ls). A8 clean: Apache-2.0 is permissive; no GPL/AGPL
source involved.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md's karda section records: command
`_build/install/default/bin/karda check <artifact>`, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `karda vector: empty` — the exact gate the
W3 ask specifies for this artifact. I reproduced it verbatim (command and output below). This
matches the accepted CU-201 precedent's recorded gate for the same comments-only shape
(CU-201 VERIFICATION.md karda: exit 1, `karda vector: empty`), and differs from the
code-bearing CU-052 sibling's `unexpected character` rejection exactly as expected for a
code-free file: the comments parse; the checker then refuses the empty program vector.

## Checks run (all by me, this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the corpus source → `77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327` (matches ask/SOURCE.md/header).
2. `shasum -a 256` on the artifact → `c08bfc20da903d45ce53bbc7a4b9c0c343e69b8cb48fbd32a9b89586bd2cbdf5` (matches ask).
3. Full reads: `blacklist_mint.ak` (146 lines), `linked_list.ak` (211), `types.ak` (117), `utils.ak` (131), artifact (109), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, rubric, `sections/karda.md`, locked fixture, CU-201/CU-052/CU-084 karda artifacts, CU-201 pilot-r1 REVIEW.md.
4. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-053-cip-113-programmable-tokens-platform/CU-053-cip-113-programmable-tokens-platform.karda` → output `karda vector: empty`, **exit 1** (A6 reproduction; matches VERIFICATION.md).
5. Same command on `test/family/locked_fc01/family_vesting_claim.karda` → `karda syntax line 1, column 1-line 1, column 1: unexpected character`, exit 1 (baseline; matches the style guide's verification note verbatim).
6. `grep -v '^/ '` on the artifact → only the blank line 13 and bare `/` separators 29/37/45/48/98; `wc -l` → 109.
7. Leakage scan (`plutus|Context\.|AuthoritySpent|MintsExactlyOne|%|pragma|helios|aiken|scalus|opshin|plinth`, case-insensitive) → single hit, provenance prose at line 17.
8. Sentinel width: `awk 'NR==151' … linked_list.ak | grep -o 'ff*'` → 60 hex chars = 30 bytes.
9. Lane-id survey: `grep -h '^/ lane:' examples/corpus-idiomatic/cardano-2026-08-29/*/*.karda | sort | uniq -c` → uniform `w{1,2,3}-cu-NNNN-karda` / `pilot-cu-NNNN-karda` convention; `w3-cu-0053-karda` consistent.
10. Phase 8 freeze list: extracted §"Karda actions" text from `PHASE8-DESIGN-ACTIONS.html` (lines ~1266–1272) — frozen extensions are exactly module/imports:/namespace resolution/constrType/cast/spendingValidator/exportValidator; no minting combinator.
11. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit correction`.
12. LICENSE presence: pinned repo `LICENSE` head → "Apache License" (Apache-2.0 per corpus row).

## Advisory notes (non-blocking)

- **A-N1 — the manager-membership leg could in principle have been spelled as a floating pure
  lambda.** The source's `list.any(self.extra_signatories, … == manager_pkh)` maps exactly to
  the KRD-10 attested membership form, so a CU-084-style unregistered kernel
  (`managerSigned:{[signatories;managerPkh] managerPkh in signatories}`) would have been legal
  locked surface and semantically exact. The artifact declines with a recorded justification
  (lines 103–109: the leg "is reachable only inside a combinator-verified policy, and no
  minting combinator exists to host it"). I judge the decline acceptable: both postures carry
  accepted precedent (CU-201 zero-code ACCEPT; CU-084/CU-052 kernel-keeping ACCEPT — in both of
  those the spelled kernel was the source's own distilled helper over parameters, whereas here
  the leg is inline in the mint arm), the choice is recorded rather than silent, and a bare
  membership lambda states no rule of the source (the source's rule is each arm's full
  conjunction, which is inexpressible). No revision required; a future surface that gains a
  minting combinator should revisit.
- **A-N2 — unit-level SOURCE.md claim "each lane re-verified independently (120/120
  provenance_ok)"** is a controller census figure I could not verify from the bundle (see
  below). The per-artifact provenance facts it rests on were independently re-verified here for
  the karda cell.

## What I did NOT check

- The other four languages' artifacts and their VERIFICATION.md entries (out of scope: karda
  cell only). Their existence was verified by `ls` only.
- The controller's "120/120 provenance_ok" census and any campaign ledger state
  (campaign.lock.json / units.jsonl / coverage.jsonl / review-log.jsonl were not in the
  translation dossier tree I was given and are controller-owned; I did not search further).
- The aiken-lang/stdlib v3.0.0 `assets.has_nft` implementation (not vendored in the corpus
  checkout). The honesty audit did not need it: the check-vs-comment distinction is visible in
  the corpus files themselves, and the lane recorded the conservative reading.
- Whether `_build/install/default/bin/karda` is current versus stale relative to `src/karda`
  (building is forbidden to me). The binary exists, is executable, and produced the recorded
  diagnostics for both the artifact and the locked fixture, which is the reproduction A6 needs.
- Semantic execution of the artifact or any corpus code (forbidden; also meaningless for a
  code-free artifact).
- Freshness of the W1/W2 convention survey beyond header greps (full sibling artifacts were not
  read; CU-052 and CU-084/CU-201 were).
