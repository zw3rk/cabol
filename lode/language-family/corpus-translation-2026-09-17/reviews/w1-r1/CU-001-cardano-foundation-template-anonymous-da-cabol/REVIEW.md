# REVIEW — CU-001-cardano-foundation-template-anonymous-da x cabol

**VERDICT: ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true**)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol`
- Artifact sha256: `747eae0169ddc3d934f7e43dbc7012206560e3ad9437c5de35f44178bb78933f` — matches the ask's pin and `coverage.jsonl` `artifact_sha256`; re-verified this session with `shasum -a 256`
- Corpus row: CC-0001 (Cardano Foundation template — Anonymous data (Aiken)), category Data commitment / storage, wave W1, license MIT (`units.jsonl` row read this session; `row_number: 1`, `contract_id: "CC-0001"`)
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `anonymous-data/onchain/aiken/validators/anonymous-data.ak`, sha256 `289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09` — **verified this session** against the local corpus snapshot (read in full, 66 lines)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`, 2026-09-18 "review(stage0): accept finite R4 exit correction")

Zero blocking findings in all six rubric classes. Non-blocking observations OB-1..OB-3
(controller-side, dispositioned by recorded precedent) are listed at the end; none requires an
artifact change, and per rubric §2 ACCEPT stands ("the artifact stands as-is"). Standard applied
is the pilot-r1 CU-005-cabol precedent (`reviews/pilot-r1/CU-005-cardano-foundation-template-auction-aike-cabol/REVIEW.md`:
ACCEPT/accepted-pending-route/a6 true with non-blocking observations).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- Date: 2026-09-22 (per review dispatch pin; this session executed 2026-09-23 host-local)
- Role: independent senior reviewer; not the author of the artifact; no translator self-report
  was requested, received, or reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md
  were treated as controller-assembled claims under audit and credited as proof of nothing;
  every testable claim in them was independently re-derived this session.
- Only writes performed: this REVIEW.md and SHA256SUMS in this dossier directory. No ledger,
  src/, test/, examples/, or migration-dossier file was written. No build was run. Corpus root
  was read-only and no corpus code was executed.

## The artifact in one paragraph

The source is a dual-purpose Aiken validator: `mint` = commit (mint one marker token named
`blake2b_256(pkh || nonce)`, stored in an output carrying an InlineDatum; `.ak:17-37`) and
`spend` = reveal (recover `committed_id` from the spent UTxO's single non-ADA token entry and
require some extra signatory with `blake2b_256(pkh || nonce) == committed_id`; `.ak:43-60`),
plus `else(_) fail` (`.ak:62-64`). The cabol artifact declares the locked tagged LINKAGE
boundary (ScriptContext Constr 0; SpendingScript Constr 1 with typed TxOutRef; opaque nonce
redeemer; opaque ignored datum slot) and a single named paragraph `VERIFY-REVEAL` whose only
statement is `REJECT BECAUSE "REVEAL COMMITMENT CANNOT BE VERIFIED".` — a fail-closed
reject-all posture under CBL-28(b), with the minting purpose rejected at the boundary decode
per LD-C3's one-constructor rule. The banner and LIMITATIONS record every unrendered leg and
the net acceptance relation ("strictly stronger (accepts nothing); no source acceptance is
preserved").

## Class 1 — Fidelity (blocking): PASS, no findings

Every policy-bearing element of the source traces to the artifact banner or LIMITATIONS; all
source line citations were checked against the `.ak` file I read in full and are accurate:

| Source element | `.ak` line(s) | Recorded at |
|---|---|---|
| `token_minted(mint, policy_id, id, 1)` (mint qty 1) | 20 | banner 57-59; LIMITATIONS cabol M1 |
| output scan `quantity_of(output.value, policy_id, id) == 1` | 22-27 | banner 59-60; LIMITATIONS M2 |
| `expect InlineDatum(_raw_datum) = out.datum` | 30 | banner 59-60; LIMITATIONS M2 |
| `find_input(inputs, oref)` (own input by reference) | 51 | LIMITATIONS S2; banner 42-47 |
| `expect [(_policy_id, committed_id, 1)] = … value_tokens` | 53-54 | LIMITATIONS S2; banner 42-47 |
| `list.any(extra_signatories, blake2b_256(pkh‖nonce) == committed_id)` | 56-59 | LIMITATIONS S3; banner 48-52 |
| `nonce: ByteArray` spend redeemer | 45 | artifact 95-98 (opaque `USAGE DATA`); LIMITATIONS bullet 6 |
| ignored `_datum_opt: Option<Data>` | 44 | artifact 105-108 (`03 SPENDING-DATUM USAGE DATA.`) |
| `else(_) { fail }` | 62-64 | banner 36-37 |

**Purpose never swapped.** The dual-purpose source is rendered to its spending (reveal) entry
because one locked LINKAGE boundary declares exactly one ScriptInfo constructor — verified
verbatim in the Phase 8 authority: "TAG 1 on SPENDING-INFO is the one purpose declaration. …
SCRIPT-PURPOSE cannot accompany this linkage description." The minting-rejects-at-boundary
deviation is disclosed in the banner (31-37) and LIMITATIONS (bullet 1: "minting invocations
reject at the LINKAGE decode, whereas the source's mint handler accepts well-formed commits").
The rubric accepts this shape when honestly recorded; the recording is accurate. Same-repo
accepted precedent: CU-005 (pilot r1 ACCEPT, `purpose: minting+spending`, identical LD-C3
treatment, banner lines 51-56 of the CU-005 artifact).

**Expressibility adjudication (independent, this session).** The artifact's central fidelity
claim is that both reveal legs are inexpressible on the locked surface, forcing the CBL-28(b)
fail-closed posture. I adjudicated each leg against the authorities rather than crediting the
claim:

- *Own-input selection by oref:* the locked tagged LINKAGE admits only the FAM-2/LD-C3 typed
  usages (CBL-09: `PAYMENT-KEY-HASH`, `POSIX-TIME`, `POSIX-TIME-RANGE`, `OPTIONAL`,
  `OCCURS DYNAMIC`; LOCK adds `BYTE-STRING`/`INTEGER` at 36-37; accepted CU-084 adds
  `MAP-OF BYTESTRING TO DATA` for the *mint* slot, `CU-084…cabol:67`). No attested typed decode
  exists for `inputs` (List\<TxIn\>) or for a TxOut's Value. The pre-lock canonical
  `FIELD-INDEX INPUTS` shape (FC04 `ref.cabol:33-35`) binds only tx-hash + tx-idx in a fixed
  `OCCURS 20 TIMES` window — no value field — and the Phase 8 authority states that
  "positional/FIELD-INDEX mixing" on the locked tagged linkage "receive[s] located
  diagnostics". A fixed window would also be a fabricated bound (CBL-16/CBL-25: no
  list-length intrinsic). Gap real.
- *Value token decomposition (`value_tokens` single-entry expect):* CBL-25 — "arbitrary Data
  introspection beyond the shipped intrinsic catalogue and documented CALL spellings — treat
  as a gap". No attested construct counts token entries or binds a token name out of a value.
  CU-005 (accepted) records the same output/value-introspection gap (its banner 55-60). Gap real.
- *Existential computed-key signatory scan:* CBL-25 names it exactly — "Dynamic-count
  signatory scans beyond VALIDATE SIGNATURE are a gap." `FUNCTION BLAKE2B-256` and
  `APPEND-BYTES` do exist in the documented catalogue (`docs/CABOL - Formal Grammar
  Specification.md:204,209` — the LIMITATIONS claim that they were "left unused for lack of a
  comparison target" is accurate, not a capability denial), but there is no fixed pkh to feed
  `VALIDATE SIGNATURE OF` or `SIGNATORY CONTAINS` (the accepted CU-017 cabol CONTAINS pattern
  tests *datum-bound* pkh fields; this source's datum is ignored), `committed_id` is unbindable
  (previous bullet), and iterating the dynamic list needs a runtime count that does not exist.
  Any surrogate either weakens (bare signer existence — the cardalog lane's disclosed weaker
  posture — which for cabol would drop the hash preimage leg silently) or fabricates a pkh/datum
  constraint (A2 violation). Gap real.
- *Nonce binding:* variable-length bytes; no variable-length PIC exists — the identical
  reasoning and spelling appear in accepted CU-005 (`:63-64` "are variable-length bytes; no
  variable-length PIC exists, so both are opaque USAGE DATA", `:109` `04 ASSET-NAME USAGE
  DATA. *> variable-length bytes`).

With the expressible subset empty, CBL-28's ladder lands on (b) fail-closed, and "When the
whole policy is inexpressible, reject-all is a permitted posture". The required net-acceptance-
relation sentence is present and direction-correct in both the banner (61-64) and LIMITATIONS
(artifact accepts ∅ ⊂ source accepts ⇒ strictly stronger policy). No silent simplification:
the artifact claims to accept nothing and says so.

The `units.jsonl` T-07 selection reason ("signer/blake2b commitment logic expressible under
locked surface") is contradicted by this adjudication — see OB-3; that is a ledger-side
observation, not an artifact defect (the artifact must be faithful to the surface, not to
selection-time optimism; the pascard lane's LIMITATIONS flags the same contradiction).

## Class 2 — Surface legality (blocking): PASS, no findings; A3 judged by sanction

Byte-level diff of artifact 73-108 against LOCK (`test/family/locked_fc01/family_vesting_claim.cabol`,
sha256 `e04afa5e…379e3c` re-verified this session) lines 9-43 shows the locked boundary block is
byte-identical except four deviation families, each sanctioned:

1. Extended `*>` tail comments on otherwise-identical FILLER/REDEEMER lines (e.g. `*> inputs
   (own input; gap)`) — CBL-23 sanctions `*>` inline tails; accepted CU-005:109 precedent.
2. `03 FILLER USAGE DATA. *> validity range` at slot 8 where LOCK types `TIME-RANGE` — CBL-09:
   "skip unwanted fields with `FILLER USAGE DATA.` + `*>` comment, and type the fields you
   use"; the source has no time policy. All 16 TxInfo positional slots present, LOCK order,
   none renumbered or dropped (position *is* the encoding).
3. `03 SPENDING-DATUM USAGE DATA.` (opaque ignored datum) — byte-identical to accepted
   CU-084:88; the claim "carried opaque exactly as CU-084 carries its ignored datum slot"
   (artifact 105-107) verified true. Untagged opaque DATA matches LOCK:31's REDEEMER form;
   no OPTIONAL/TAG is fabricated for an ignored `Option<Data>` (fabricating required-Just would
   invent a constraint the source lacks).
4. Col-7 `*` banner comments interleaved in LINKAGE — LOCK:9,33,39 pattern.

Procedure division: `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (LOCK:45, CBL-06); named
verb-shaped paragraph `VERIFY-REVEAL` (CBL-20); single `REJECT BECAUSE "<literal>".`
statement — the REJECT BECAUSE form is LOCK:54/FC03/FC04-sanctioned, a one-statement named
paragraph is the FC00 canonical shape (`FC00…/ref.cabol`: `ALWAYS-ACCEPT.` / `ACCEPT.`), and
the reject-all posture is CBL-28-permitted; `END CONTRACT CU-001-ANONYMOUS-DATA.` closes and
matches CONTRACT-ID (CBL-01). No `SCRIPT-PURPOSE.` on the tagged linkage (CBL-04 — purpose is
stated in the A1 banner `* purpose: minting+spending`, matching accepted CU-005's spelling).
Negative grep over the artifact for `SCRIPT-PURPOSE|PROGRAM-ID|GO TO|GOBACK|STOP RUN|NEXT
SENTENCE|TRANSACTION SECTION|REMARKS|FIELD-INDEX|CALL |FUNCTION |FILE SECTION|COPY |STRING
|UNSTRING|INSPECT` → zero hits. No host-language paths or C-family operators in code; Aiken
spellings (`list.any(...)`, `==`, `||`) appear only inside col-7 banner prose quoting the
source — the accepted CU-005 banner practice ("lovelace_of, asset-policy membership", "bid >=
0"). No imports/COPY, no embedded UPLC, single self-contained file (CBL-24, A7). File hygiene:
no tabs (awk scan), every col-7 comment exactly at col 7 (awk scan), clean EOF after
`END CONTRACT …\n` (od).

Route behavior was **not** used as the legality test: at base `2c2700dcc` the cabol route
speaks the pre-lock surface and rejects the locked tagged boundary (HARNESS.md: LOCK itself
exits 1 at 10:36 `Unknown keyword '0'`). Every locked form above is authority-sanctioned, so
the rejection is A6 evidence, not a defect.

## Class 3 — Idiomaticity (quality): PASS, no findings

Reads like the accepted CU-005 sibling: identical header-block layout (provenance `*` block
before IDENTIFICATION DIVISION, then CONTRACT-ID/AUTHOR/DATE-WRITTEN — CU-005:1-17 shape),
long-form banner documenting datum/redeemer shapes and capability gaps with rule citations
(CBL-03's FC05:6-32 long-form practice), numbered policy-step comment (`*    1. The reveal
proof cannot be stated:` — CBL-23's FC04:49-70 pattern), verb-noun paragraph name, uppercase
distinct reason literal (LOCK:54/CU-017 style), fixed-column discipline matching LOCK
byte-for-byte on shared lines. CONTRACT-ID `CU-001-ANONYMOUS-DATA` derives from the unit id
(CBL-20). No non-idiomatic-but-legal constructs found; no rewrite suggestions owed.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in the unit documents was re-derived, not credited:

- Source sha256, repo, pin, path — verified (`shasum -a 256`; directory walk of the snapshot).
- All `.ak` line citations in banner and LIMITATIONS — accurate (checked against the file read
  in full this session), including 17-37, 43-60, 51, 53-54, 56-59, 20, 22-34, 30, 9-12, 39-42.
- "CU-005 precedent" claims (same-repo dual-handler → spending entry; opaque variable-length
  bytes) — verified at CU-005 artifact header/banner/:63-64/:95/:109.
- "CU-084 carries its ignored datum slot" — verified byte-identical at CU-084:88.
- "CALL `value-of-mint-asset` (CU-201 pattern)" (LIMITATIONS M1: mint-qty leg expressible in
  isolation) — verified at CU-201:127; the claim is *against* the artifact's own interest
  (it concedes expressibility of a leg it does not render) and correctly explains the leg is
  unreachable without a minting entry.
- CBL-25/26/28 and LD-C3 citations — all rule texts exist and say what the artifact claims
  (sections/cabol.md read in full; Phase 8 HTML quotes extracted verbatim).
- "vodka helpers not vendored in the pinned snapshot" — verified: `aiken.lock:10-11,21-22`
  pins sidan-lab/vodka 0.1.23; `find` over the corpus snapshot returns no vodka directory or
  `vodka_mints.ak`. The lane's disclosed epistemic basis (semantics read from the validator's
  own comments 9-12/39-42 and usage patterns) is honest and sufficient for the quoted readings
  (`token_minted` qty 1; single-element `value_tokens` list) — the source's own `expect [(…,
  1)]` pattern and comments ground them.
- "Parser check not run (interlock: controller verifies)" — honest; the lane did not fake a
  parse. The controller-run VERIFICATION.md entry matches my independent reproduction exactly
  (Class 6).
- No self-acceptance: `reviewer: queued` (CBL-30(1)); LIMITATIONS flags its own lane-id
  convention tension instead of hiding it.
- No overstated fidelity anywhere: the artifact's own banner says it "accepts no invocation of
  any purpose".

## Class 5 — License/provenance (blocking): PASS; two controller-side observations (OB-1, OB-2)

A1 header block complete and verified: unit-id (1), corpus-row CC-0001 (2), source-repo (3),
source-commit (4), source-path (5), source-sha256 (6 — matches my shasum), license MIT (7 —
row-of-record; `units.jsonl` notes the repo LICENSE MIT vs workspace aiken.toml Apache-2.0
duality, "both permissive", and STATUS T-16.3 keeps the MIT row-of-record; A8 satisfied — no
GPL/AGPL), base-commit 2c2700dcc… (9 — exists in history), date (10), lane (11), reviewer
`queued` (12 — correct for round 1 per the ask and CBL-30(1); not a re-reviewed artifact).
SOURCE.md carries the same row data and matches `units.jsonl`/`coverage.jsonl` on every field
I cross-checked.

**OB-1 (lane token; controller-side, non-scoring).** Artifact header reads `lane:
w1-cc-0001-cabol` (CC-row-based); `coverage.jsonl` records `"lane": "w1-cu-001-cabol"`
(unit-based) and CBL-30(2) retires row-based header ids in favor of unit-based ids matching
coverage.jsonl. Evidence that this is a work-order-pinned, wave-wide token rather than an
artifact-side error: all 24 W1 `.cabol` artifacts carry `w1-cc-NNNN-cabol` (grep); all four
CU-001 siblings carry `w1-cc-0001-<lang>` (grep); this lane's LIMITATIONS states "A1 lane id
uses the ask's w1-cc-0001-cabol verbatim; CBL-30(2) names a wave-<slug> convention —
controller reconciles against coverage.jsonl"; the cardalog lane says the same. The recorded
disposition for this exact mismatch class is controller-side reconciliation at the wave
integration gate, not per-artifact REVISE: pilot-t17 **S-9** ("Lane-id scheme mismatch
confirmed … artifact headers `pilot-cc-NNNN-lang` vs coverage `pilot-cu-NNNN-lang` … verified
as real, keep it at the integration gate") and STATUS.md **T-16.2** ("reconcile once at the
wave integration gate"); 49/50 pilot artifacts were accepted carrying the same mismatch.
Disposition: refer to the controller for the queued W1 integration-gate reconciliation
(normalize header lane tokens to the coverage.jsonl unit-based ids wave-wide, or amend the
convention record). Not scored as an artifact finding; a per-artifact REVISE here would burn
one of the two L-5 revise rounds on a controller-owned, already-queued normalization and
desynchronize this artifact from its four siblings.

**OB-2 (date token; controller-side, non-scoring).** Header `date: 2026-09-22` /
`DATE-WRITTEN. "2026-09-22"` is the work-order pin (cardalog LIMITATIONS: "The date: token is
pinned to 2026-09-22 by the work order (today is 2026-09-23) and used verbatim"), while the
actual W1 authoring date is 2026-09-23 (W1 authoring commit `6697c680e` dated 2026-09-23
13:03:14 +0900; SOURCE.md "Translation date: 2026-09-23"; artifact mtime Sep 23 09:48). All
34 `.cabol` artifacts carry `2026-09-22` (grep), so the token is uniformly pinned, including
for the pilot cells where it was accurate. Same disposition as OB-1: controller normalization
candidate at the integration gate; substantive provenance (row/repo/pin/path/sha256/license/
base-commit) is complete and verified, and the token discrepancy is disclosed in the unit's
LIMITATIONS rather than concealed.

## Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md (controller-run W1 authoring gate, dated 2026-09-23) records for cabol:
command `dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic line `…cabol:74:36: …cabol:74:36:
Syntax error …`.

**Reproduced this session** (exact command, from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol:74:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol:74:36: Syntax error

  74 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

  74 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

EXIT=1
```

Exit 1; first diagnostic line byte-identical to VERIFICATION.md, to the ask's quoted line, and
to the `coverage.jsonl` row (`parse_exit: 1`, `parse_state: "parse-rejected-route-prelock"`,
same truncated diagnostic, `gate_verdict: "OK"`). The rejection point (74:36, `Unknown keyword
'0'` at the `0` of `TAG 0`) is the *same diagnostic class and column* as the route's documented
rejection of LOCK itself at 10:36 (HARNESS.md "Baseline route evidence"; sections/cabol.md A6
caveat) — i.e. the route rejects precisely the locked tagged-LINKAGE boundary, not any
artifact-specific invention. The executable was present and current enough to reproduce the
recorded diagnostic exactly; no stale-binary finding arises, and no build was run (law).

**A6 determination: confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (Class 2: LOCK byte-identity, CU-084/CU-005/FC00 accepted shapes, Phase 8
LD-C3 verbatim quotes, CBL-04/06/07/09/20/23/24/28); (b) the parse failure is reproduced this
session and logged in VERIFICATION.md and coverage.jsonl. Recommended coverage state:
`accepted-pending-route`, re-verifying at the wave integration gate per HARNESS.md.

## Non-blocking observations (controller-side; not scored against the artifact)

- **OB-1** Lane-token scheme mismatch (`w1-cc-0001-cabol` header vs `w1-cu-001-cabol`
  coverage; CBL-30(2)) — wave-wide work-order pin; queued reconciliation per pilot-t17 S-9 and
  STATUS T-16.2. Full evidence in Class 5 above.
- **OB-2** Date token `2026-09-22` vs actual W1 authoring date 2026-09-23 — wave-wide
  work-order pin; same reconciliation vehicle. Full evidence in Class 5 above.
- **OB-3** `units.jsonl` CC-0001 `reason` field asserts the "signer/blake2b commitment logic
  [is] expressible under locked surface"; my independent adjudication (Class 1) finds the
  reveal conjunction inexpressible on the cabol locked surface (CBL-25 bullets; Phase 8
  positional/FIELD-INDEX mixing diagnostic), and the cabol/pascard/karda LIMITATIONS sections
  record the same. The artifact is right and the selection-time registry note is over-optimistic;
  the controller may wish to annotate the registry at the integration gate. Ledger-side only —
  I wrote nothing to it. (The pascard lane flagged this identically for its surface.)

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol unless absolute)

1. `shasum -a 256` on the artifact and on the corpus source `.ak` (absolute snapshot path) —
   both match the ask's pins (`747eae01…933f`, `289036d3…cd09`).
2. Read corpus source `anonymous-data.ak` in full (66 lines) via Read tool; never executed.
3. Read artifact `.cabol` in full (122 lines + EOF newline; `wc -l`, `od -c` tail) via Read tool.
4. Read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full; audited every testable claim; none
   credited as proof.
5. Read REVIEW-RUBRIC.md, sections/cabol.md (CBL-01..CBL-30), HARNESS.md in full.
6. Read LOCK `test/family/locked_fc01/family_vesting_claim.cabol` in full; `shasum -a 256` →
   `e04afa5e…379e3c` matches the sections/cabol.md pin.
7. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic reproduced
   byte-identical to VERIFICATION.md/coverage.jsonl/ask (full output in Class 6).
8. Byte diff (`diff` over `cat -A`, LOCK:9-43 vs artifact:73-108) — deviations enumerated and
   each matched to a sanction.
9. Phase 8 authority: `shasum -a 256` → `454ed2ab…370f9bf4` matches the `454ed2ab…f9bf4` pin;
   extracted LD-C3 row and the "TAG 1 … one purpose declaration / SCRIPT-PURPOSE cannot
   accompany / positional-FIELD-INDEX mixing receives located diagnostics" passages (python3
   HTML strip).
10. Precedent reads: CU-005 `.cabol` (header 1-60, redeemer/opaque greps :63-64/:95/:109,
    banner gap text :51-60), CU-084 `.cabol` (USAGE DATA greps: `:67` MINT-VALUE MAP-OF, `:88`
    SPENDING-DATUM), CU-201 `.cabol` (`:127` CALL "value-of-mint-asset"), CU-017 `.cabol`
    (full PROCEDURE division — CONTAINS/EVALUATE MATCHING patterns), FC00 `ref.cabol` (full —
    one-statement paragraph), FC04 `ref.cabol:25-45` (FIELD-INDEX INPUTS/MINT shape).
11. `docs/CABOL - Formal Grammar Specification.md:204,209` — BLAKE2B-256, APPEND-BYTES in the
    documented FUNCTION catalogue; `grep -rl blake2b src/` confirms implementation presence.
12. Negative grep on the artifact for banned/invented forms (list in Class 2) → zero hits.
    Tab scan (awk) → none. Col-7 comment column scan (awk) → all conform.
13. Ledger reads (read-only greps, no writes): `coverage.jsonl` CU-001 cabol row (sha, lane
    `w1-cu-001-cabol`, parse_exit 1, diagnostic, state); `units.jsonl` CU-001 row;
    `review-log.jsonl` (80 rows, zero W1 entries — first round for this artifact, `reviewer:
    queued` correct); STATUS.md T-16.2/T-16.3 text.
14. Wave-uniformity greps: `* lane:` over all 34 `.cabol` artifacts (all W1 cells row-based);
    `* date:` (all 34 = 2026-09-22); CU-001 sibling tokens (all `w1-cc-0001-<lang>`).
15. pilot-t17 REVIEW.md S-7/S-8/S-9 extraction (disposition precedent); pilot-r1
    CU-005-cabol REVIEW.md verdict header (ACCEPT/accepted-pending-route/a6 true; standard for
    non-blocking observations).
16. Corpus snapshot dependency check (read-only): `aiken.lock` vodka 0.1.23 pin at :10-11,21-22;
    `find` for vodka dirs / `vodka_mints.ak` in the snapshot → absent (non-vendored claim true).
17. `git cat-file -t 2c2700dcc…` → commit; `git log -1 6697c680e` → 2026-09-23 13:03:14 +0900
    (W1 authoring date evidence). Read-only git only; no branch switch; no add/commit.

## What I did NOT check

- No compile/eval/UPLC route was run — only the `parse` subcommand named by the ask. The
  semantic claim that a minting invocation "rejects at the boundary decode" rests on the Phase
  8 LD-C3 text, LOCK shape identity, and the CU-005 accepted precedent, not on execution (the
  locked surface has no compiling route at the base commit; the boundary cannot be exercised).
- vodka 0.1.23 helper sources (`token_minted`, `value_tokens`) were NOT fetched externally;
  their readings rest on the source's own comments/patterns as disclosed in LIMITATIONS. This
  does not affect any class score: the artifact renders none of those legs, and the disclosed
  readings are quoted faithfully.
- The W1 work-order text itself is not in the repo (`waves/` holds only selection docs); the
  work-order pinning of `lane`/`date` tokens is inferred from artifact uniformity across all
  W1 cells plus the cabol and cardalog LIMITATIONS disclosures, not read directly.
- Sibling artifacts (`.abas`, `.clog`, `.karda`, `.pascard`) were not reviewed — only grepped
  for token uniformity and read where CU-001's own LIMITATIONS cross-references them. Their
  verdicts belong to their own reviewers; in particular the cardalog (signer-existence,
  weaker) and pascard (bare-accept, fail-open) postures differ from this artifact's reject-all
  by language-surface capability and were not judged here.
- Other W1 cabol reject-only artifacts surfaced by the posture grep (CU-025/026/030/040/042/
  089/164) were not inspected beyond existence; they are other reviewers' cells.
- No campaign ledger was written; no build (`dune build`/`make`) was run; nothing under
  `examples/corpus-idiomatic/`, `src/`, `test/`, or the locked-surface migration dossier was
  modified. The artifact was not fixed — review only.

## Verdict

**ACCEPT** — zero blocking findings in all six classes; recommended coverage state
`accepted-pending-route` (a6_confirmed: true; pre-lock route rejection reproduced and logged,
every locked form authority-sanctioned). OB-1..OB-3 are referred to the controller for the
queued W1 integration-gate reconciliation and do not condition this verdict.
