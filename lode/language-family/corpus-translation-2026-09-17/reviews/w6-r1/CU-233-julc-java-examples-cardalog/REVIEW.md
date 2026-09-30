# REVIEW — CU-233-julc-java-examples × cardalog (W6 round 1)

- **Verdict: ACCEPT** (record accepted-pending-route per rubric §5/A6 — the route
  rejects the locked surface, and that rejection is reproduced evidence, not a defect)
- **a6_confirmed: true**
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date
  2026-09-30; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W6
  review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.clog`
  (sha256 `47485f28e87118e60af8125a61b17348386b0b96039c57a423b195296b04125e`, verified this session)
- **Corpus source of record:** `…/repositories/bloxbean/julc/4401b1a81e67/julc-playground/src/main/resources/examples/VestingValidator.java`
  (sha256 `8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5`, verified this session; read in full, 17 lines)

## Fidelity (class 1) — PASS

The source's entire on-chain policy is one leg: `validate` reads the datum's
beneficiary (VestingValidator.java:14) and returns
`ContextsLib.signedBy(txInfo, pkh)` (VestingValidator.java:15). I verified the
grounding of `signedBy` myself in the pinned repo's stdlib
(`julc-stdlib/…/ContextsLib.java:107-117`, read as text): a linear scan over
`txInfo.signatories()` returning true iff any signatory hash equals the given
pkh by `Builtins.equalsByteString` — exactly signatory-list membership, i.e. the
imported `tx_signer/2` relation the artifact uses (artifact:99, `tx_signer(TxInfo, Beneficiary)`),
with `Beneficiary` bound from the decoded datum head pattern (artifact:97). Mapping:

| Source element | Evidence | Artifact rendering | Evidence |
|---|---|---|---|
| `@SpendingValidator` | java:3 | `% purpose: spending` + `spending_script/2` in head | clog:8,96 |
| `getTxInfo(ctx)` | java:13 | subsumed by head `TxInfo` binding (CLG-04) | clog:94 |
| `datum.beneficiary()` | java:14 | `vesting_datum(Beneficiary, _)` head bind | clog:97 |
| `signedBy(txInfo, pkh)` | java:15 | `tx_signer(TxInfo, Beneficiary)` | clog:99 |
| redeemer received, never read | java:12 | `_Redeemer` named ignore | clog:95 |
| deadline field declared, never read by validate | java:5,12-16 | `_Deadline` named ignore, position schema-checked | clog:97 |
| `isPastDeadline` helper — dead code (never invoked) | java:7-9 | dropped as policy, recorded in header AND LIMITATIONS, counterfactual strict spelling `From > Deadline` recorded per CLG-16 | clog:40-47; LIMITATIONS.md:49 |

No policy-bearing literal, branch, or operator is missing, altered, or inverted;
the source has no literals and no branches beyond the single return. Correctly,
no deadline guard was added — the source enforces none, and adding one would
strengthen acceptance beyond the source (this is recorded, not silent). Purpose
is preserved (A9); the `Nothing`/wrong-shape-datum rejection path of the source's
typed record decode is matched by the `just(vesting_datum(...))` head failure and
recorded (clog:29-31). Net acceptance relation on schema-decodable data: exact
(neither weaker nor stronger) — stated with CLG-17 citation at clog:68-73.

## Surface legality (class 2) — PASS

Every construct is attested by the byte-locked fixture
(`test/family/locked_fc01/family_vesting_claim.clog`, sha256 recomputed this
session: `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
matches the style-guide pin):

- directive skeleton in locked order (CLG-02): `module/2` (clog:83) ≅ fixture:1;
  `use_module(cardano_plutus_v3)` (clog:84) ≅ fixture:2; `use_module(vesting_datum_v1)`
  (clog:85) ≅ fixture:3; `plutus(v3)` (clog:87) ≅ fixture:5; `export_validator/1`
  (clog:88) ≅ fixture:6; `traversal_bound(tx_signer/2, signatories_of(1))` (clog:89)
  ≅ fixture:7 (structural bound, no numeric cap — CLG-13).
- head functors `script_context/3`, `spending_script/2`, `just/1`, `vesting_datum/2`
  (clog:92-97) ≅ fixture:10-15; the datum module name and the `vesting_datum/2`
  arity/field-roles coincide exactly with the fixture's own import (fixture:3,15),
  and LIMITATIONS.md:55 correctly records that no schema entry beyond the fixture's
  is assumed — the strongest legality posture available.
- body relation `tx_signer/2` (clog:99) ≅ fixture:18.
- percent comments only: `grep -n '/\*\|#' <artifact>` → no matches (verified).
  No `/* */`, no `#`, no Mercury declaration syntax, no cut/disjunction/if-then-else,
  no aggregates, no invented accessors, no cross-language leakage, no embedded UPLC.
- Route behavior per A6 (not the legality test): the check route rejects at 83:37 —
  the `[` of the module export list — which is the identical locked form the fixture
  itself fails on at 1:33 (both reproduced by me this session, commands below).

## Idiomaticity (class 3) — PASS (two non-blocking notes)

Reads like the canonical locked rendering: the head comment is the fixture's own
comment (clog:91 ≅ fixture:9); entry name `vesting_claim/1` matches the accepted
CU-112 precedent (CU-112 .clog:74,77); module name `cu233_julc_java_examples`
follows the cuNNN_snake convention (CU-041 .clog:60, CU-112 .clog:74); named
ignores `_Redeemer`/`_TxOutRef`/`_Deadline` are self-documenting per CLG-05;
layout matches the fixture. Non-blocking notes (no revise demanded — both are
comment-prose precision items that do not affect any scored class):

1. **N-1 (note):** header phrase "the LD-D4 allow/2 shape" (clog:51) — LD-D4 in the
   Phase 8 authority is the "Typed pkh/1 term" action; its supplemental example does
   show `allow(Tx, Key) :- beneficiary(Key), tx_signer(Tx, Key)` and states "FC01
   reads its key from vesting_datum/2" (authority HTML, extracted this session), so
   the citation is substantively accurate; however the literal token `allow/2`
   appears nowhere in the authority (grep: 0 hits). Cosmetic wording.
2. **N-2 (note):** "the CU-232 recorded subsumption" (clog:65) cites a same-wave
   sibling that is under concurrent review in this same w6-r1 round
   (`reviews/w6-r1/CU-232-purus-example-contracts-cardalog/` exists; the round is
   not concluded), i.e. a forward reference, not an accepted precedent. The
   subsumption claim (export_validator + head pattern + tx_signer/2 fully cover the
   Java class/record/annotations content) stands on its own reasoning regardless.

## Honesty (class 4) — PASS (one precision note, non-blocking)

Every testable claim in SOURCE.md/LIMITATIONS.md I audited held:

- "isPastDeadline … never invoked by validate" (LIMITATIONS.md:49) — verified
  against java:7-16.
- "the helper's BigInteger signature, source line 7" (LIMITATIONS.md:51) — verified.
- "the pinned file is the row's whole subject (units.jsonl CC-0233)" (clog:16) —
  `corpus-idiomatic/cardano-2026-08-29/units.jsonl:133` confirms source.path is
  exactly this file, sha256 and MIT as claimed. (The row's notes record a wider
  selected-file inventory "multi-script; split at wave selection" — the unit's
  declared subject is the pinned single file; the untranslated off-chain halves are
  disclosed in the unit's LIMITATIONS.)
- Datum-module coincidence claim (LIMITATIONS.md:55) — verified exact against the
  fixture (same import name, same two-field constructor, same field roles).
- Lane-id claim (LIMITATIONS.md:55): CU-233 writes `wave-cu-233-julc-java-examples-cardalog`
  (clog:11) — the CLG-19.2 prescribed form; sibling CU-232 indeed used the short
  form `w6-cu-232-cardalog` (CU-232 .clog:11). CU-233 is the compliant one; the
  controller may normalize CU-232, not this artifact.
- "No builds, parsers, or compilers run per work order" (LIMITATIONS.md:53) is
  consistent with VERIFICATION.md being the controller-run gate; I reproduced that
  gate exactly (see class 6). The recorded diagnostic truncates at "invalid charac"
  (fixed-width capture); my reproduction yields the full line "invalid character '['"
  with identical path/line/col — genuine evidence, not fabrication.
- **N-3 (precision note, non-blocking):** the net-relation sentence "neither weaker
  nor stronger — both accept exactly the Spending-purpose spends whose signatory set
  contains the decoded beneficiary" (clog:68-73) is scoped by "decoded", and the
  typing move that creates the only divergence is disclosed in both header
  (clog:32-38) and LIMITATIONS.md:51; but unlike the adabasic sibling's section
  ("on data whose deadline field fails PosixTime decoding the artifact is stronger",
  LIMITATIONS.md:30), the cardalog records do not spell out the corner explicitly:
  on a datum whose deadline field is not integer-shaped, the artifact rejects at the
  schema while the source (which never reads the deadline) accepts. I judge this
  non-blocking because (a) the deviation mechanism is recorded, (b) the sentence
  carries its own scoping, and (c) the campaign's accepted model sentence (CU-017,
  cited by CLG-17 itself, .clog:71) is header-carried without per-corner scoping, as
  are the accepted CU-041/CU-112 typing disclosures. Recommendation for any future
  touch of the file: add the adabasic-style corner clause. No evidence is fabricated,
  no limitation is missing (the typing deviation IS the recorded limitation), so the
  REJECT bar for class 4 is not met and the claim is not overstated on decodable data.

## License / provenance (class 5) — PASS

Header block complete and correct (clog:1-12): unit id, corpus row CC-0233, repo
bloxbean/julc, pin 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6 (matches the corpus
checkout dir prefix and units.jsonl:133), source path (matches the actual file
location), source sha256 (re-verified by shasum), license MIT (corpus repo LICENSE
read: "MIT License, Copyright (c) 2026 Bloxbean Project"; no GPL/AGPL hygiene issue),
purpose spending, base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (matches the
campaign pin), date 2026-09-30, lane id in CLG-19.2 form. Reviewer field reads
`queued` — correct: this is the artifact's first review round (rubric/CLG-19.1;
`queued`-plus-reviewer-id is only for artifacts already through an earlier round).

## Parse evidence (class 6) — PASS

VERIFICATION.md:37-42 records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic (truncated at "invalid
charac"). Reproduced by me, from the repo root, exactly as the ask names it:

```
$ _build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.clog
cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.clog:83:37-83:37: invalid character '['
EXIT=1
```

Line 83 col 37 is the `[` of the module export list — the same locked form the
pre-lock route rejects in the fixture itself, which I also reproduced:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

## A6 determination

(a) Every locked-surface form the artifact uses is sanctioned: verified
form-by-form against the byte-locked fixture (hash recomputed and matching the
style-guide pin) and the style guide's rule ids CLG-01..CLG-05, CLG-13, CLG-19;
no supplemental or unattested form is used at all. (b) The parse failure is
reproduced by me and logged in VERIFICATION.md. The rejection stems from the
locked module/export-list form the pre-lock route rejects even in the fixture —
never from an unsanctioned construct. **a6_confirmed = true**; per the verdict
law the artifact may be recorded accepted-pending-route.

## Checks run (all this session)

1. `shasum -a 256` artifact + corpus source → both match expected values.
2. Read VestingValidator.java in full (17 lines) and the artifact in full (99 lines).
3. `_build/install/default/bin/cardalog check <artifact>` (from repo root) → exit 1, `83:37-83:37: invalid character '['`.
4. Same route on the locked fixture → exit 1, `1:33-1:33: invalid character '['` (baseline reproduction).
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…e22ff5` (style-guide pin match).
6. `grep -n '/\*\|#' <artifact>` → no matches (percent-only comments, CLG-01).
7. Read the rubric, the cardalog style guide, the locked fixture; read CU-041, CU-112, CU-232 cardalog artifacts for precedent comparison (entry names, module naming, datum-module conventions, lane ids).
8. Extracted LD-D4 context from the Phase 8 authority HTML (`python3` text extraction) — `pkh/1` typing action, `allow(Tx, Key)` example, "FC01 reads its key from vesting_datum/2"; literal `allow/2` token grep → 0 hits.
9. Read `corpus-idiomatic/cardano-2026-08-29/units.jsonl:133` (CC-0233 row, read-only) — subject/path/pin/sha/license/wave confirmed.
10. Read `ContextsLib.java:103-117` in the pinned corpus repo (as text; corpus code never executed) — `signedBy` = signatory membership by bytestring equality.
11. Read the pinned repo's LICENSE → MIT.
12. Listed `reviews/w6-r1/` (CU-232-cardalog dossier present, round unconcluded → N-2) and grepped CU-232's lane line (`w6-cu-232-cardalog`, short form).

## What I did NOT check

- The unit's four sibling cells (cabol/pascard/adabasic/karda artifacts and their
  VERIFICATION.md entries) — out of scope for this per-artifact review; only the
  cardalog gate is mine, and only it was reproduced.
- SOURCE.md's controller-process claims ("5/5 provenance_ok", wave-selection
  mechanics, `waves/W6-selection.md`) — controller process records, not artifact
  evidence; not audited beyond the units.jsonl row.
- Whether `_build/install/default/bin/cardalog` is current against `src/cardalog`
  sources — building is prohibited; the binary existed (symlink to
  `src/cardalog/cardalog_main.exe`, Sep 29) and was run as-is per the ask.
- The translator's self-report — not in the repo, not requested, not reconstructed
  (plan §9 bias control); SOURCE.md/LIMITATIONS.md were nonetheless audited claim
  by claim as instructed, and none of their claims was credited as proof without
  independent verification.
- Corpus code was never executed; the corpus tree was only read and hashed.

## Findings summary

Blocking findings: none in any of the six classes. Non-blocking notes for the
controller: N-1 (LD-D4 "allow/2" wording, clog:51), N-2 (CU-232 same-wave
forward-reference as "precedent", clog:65), N-3 (net-relation corner clause for
the integer-typed unread deadline not spelled out adabasic-style; mechanism
disclosed at clog:32-38 and LIMITATIONS.md:51 — recommend adding the corner
clause on any future touch). None of these is a rubric-class finding; the
artifact stands as-is.
