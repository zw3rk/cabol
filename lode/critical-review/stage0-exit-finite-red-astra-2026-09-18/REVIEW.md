# Stage 0 exit finite red — independent Astra review

**ACCEPT** exact candidate `a57d97140483521548a7b16696d2404a63ec10ad`, whose
sole parent is `caa84da9093edd1ffbfffd49c20704b1cf8b72c0`.
This accepts the frozen red contract only. It does not accept a production
Stage 0 exit gate, complete the migration ledger, or close the broader goal.
No broken leaf or additional leaf is proposed.

Authority reviewed: CURRENT STEERING at the parent; the finite-red protocol;
architecture design `76f34094e5504171f1f6693b7882acc7b74529ae`; and the measured
design integrated as `ba4f350ab6233026eff753aa6bb05aac5bc1fa06`.
PasCard S1 and CABOL R19 remain frozen. The held-test packet remains unapplied.

## Independent scope and findings

The reviewer made a fresh local clone, with separate copied Git objects:

```sh
timeout 300 git clone --no-hardlinks --no-checkout /private/tmp/cabol-stage0-exit-red-astra /private/tmp/cabol-stage0-exit-red-review-astra-20260918
timeout 300 git checkout --detach a57d97140483521548a7b16696d2404a63ec10ad
```

The checkout command ran in that clone. Both the original candidate and the
review clone remained clean at the exact candidate commit. The candidate was
not edited.

The actual parent-to-candidate diff is exactly two paths: four added Makefile
lines for the documented target, `.PHONY` declaration and bounded checker
selection; and the new 571-line
`scripts/test/family/test_locked_surface_stage0_exit.py`. No production code,
existing test, ledger, frontend, source fixture or authority changed.

The test imports the real, unchanged
`check_locked_surface_migration_ledger.audit_document` and calls it once per
leaf. It neither patches the checker nor filters its diagnostic list. Output
capture retains the complete returned diagnostics; unexpected emitted output
is a setup error. The checker bytes equal the parent exactly.

The literal registry is L01–L14 in the committed order. Independent comparison
against the committed Markdown table and authenticated design evidence found
identical assertions, polarities, measured argv, exits, output hashes and all
14 input byte strings. Each input has real rows and physical census members.
All eight physical source pins match immutable Git bytes. Each negative differs
from its paired input only by the specified mutation. No placeholder, inferred
form list, empty oracle mapping or substituted source bytes occur.

The test reproduces inputs from the pinned repository history. Temporary paths
in `measured_argv` and `CLOSURE_IDENTITY` are retained provenance strings; the
runtime does not execute those argv or open the external evidence bundle.
`prepare_inputs` reads pinned Git objects and repository files. No temporary
adapter or closure manifest is needed to execute the focused test.

All 14 calls reached the production seam. Their complete observations match
the original measurements, including every per-leaf exit/stdout/stderr hash:

| Leaves | Verified result |
|---|---|
| L01, L03, L05, L07, L11 | Positive controls accept. |
| L06 | Negative control rejects only the invalid disposition. |
| L08 | Negative control rejects only the unbound open dependency. |
| L02, L04, L10, L12, L14 | Intended red: the old checker falsely accepts the named missing row, missing owner or changed source identity. |
| L09 | Intended red: the real Midnight AST interface is rejected for six premature baseline demands despite its exact open impact obligation. |
| L13 | Intended red: the real occurrence host is rejected for seven premature baseline demands despite its exact open reconciliation obligation. |

Thus the defect set is exactly **L02, L04, L09, L10, L12, L13, L14** and the
other seven controls pass. No result comes from setup, import, tool, timeout,
empty-input or unrelated authority failure. These are census/ownership inputs;
this review makes no language-compilation or runtime-qualification claim.

## Independent commands and outcomes

All commands below ran sequentially in the clean review clone with
`PYTHONDONTWRITEBYTECODE=1`. The 300-second outer caps allow the measured unit
suite and closure verification to finish. The focused Make recipe retains its
own committed 60-second cap. Full argv, elapsed times and stream hashes are in
the review evidence; no heavyweight build ran.

| Exact command | Exit and outcome | Wall time |
|---|---|---:|
| `timeout 300 python3 scripts/test/family/test_locked_surface_stage0_exit.py --checker scripts/test/family/check_locked_surface_migration_ledger.py --receipt /private/tmp/stage0-exit-red-review-astra-20260918/receipt.json` | 1; exact seven semantic defects, seven passing controls, empty stderr | 1.827 s |
| `timeout 300 make test-locked-surface-stage0-exit` | 2; identical receipt; Make reports the expected child exit 1 | 2.327 s |
| `timeout 300 make test-locked-fc01-sources` | 0; three unit tests and all five exact fixture comparisons pass | 1.659 s |
| `timeout 300 python3 -m unittest -q scripts/test/family/test_locked_surface_migration_ledger.py` | 0; all 61 tests pass | 58.406 s |
| `timeout 300 make audit-locked-surface-migration-stage0` | 2; retained broad authority failure, exact previous stderr hash | 0.843 s |
| `timeout 300 make audit-locked-surface-migration-ledger` | 2; retained broad authority failure, exact previous stderr hash | 0.769 s |
| `timeout 300 python3 -u /private/tmp/stage0-exit-red-review-astra-20260918/verify_contract.py` | 0; independent byte, table, provenance and full physical closure verification | 25.908 s |
| `git diff --check caa84da9093edd1ffbfffd49c20704b1cf8b72c0 HEAD` | 0; clean | 0.041 s |
| `git status --porcelain=v1` | 0; empty before and after gates | — |

Earlier author timeout attempts remain retained as unsuccessful preflight
attempts. The completed author preflight and these fresh results establish the
review; no timeout is counted as semantic red.

## Full frozen physical closure

The independent verifier rebuilt the fixed selection from the immutable base
Git tree: all nine specified physical roots, the eleven root inputs, the real
`LIVE_LODE_PATHS`, and every historical ledger path. It checked exact set
equality, not only totals. It checked every current identity and historical
identity against actual Git blob bytes, all exclusions, control-input hashes,
source reference lines, paired interfaces and Dune evidence. It also rebuilt
the old scanner's 2,283-row census from those source bytes.

The authenticated manifest contains exactly **3,294 unique paths and IDs**:
2,282 historical paths plus **1,012 additions**, including **47 Dune files**,
**1,083 OCaml source/interface/lexer/parser files**, and **703 standalone
language inputs**. All 44 independently identified AST omissions are included.
Verification covered 10,613 source-line witnesses, 363 paired-interface checks
and 315 stanza hashes. All **866 unchanged occurrence records across 76 host
rows** retain their exact host edges and IDs.

This is the frozen base census. The new authorized test and later dedicated
gate need actual committed identities and ownership in the green package, as
the measured design requires. This red does not claim they already have ledger
rows or that its small fixture envelopes establish full production CLI closure.

## Evidence and open status

Author evidence:
`/private/tmp/stage0-exit-red-author-20260918/`.
Design evidence:
`/private/tmp/stage0-exit-finite-red-design-20260918/`.
Independent review evidence:
`/private/tmp/stage0-exit-red-review-astra-20260918/`.
The verifier authenticated both supplied evidence indices and every file they
list. The review index binds the independent verifier, command records,
transcripts, receipt, snapshots and results.

| Artifact | SHA-256 |
|---|---|
| Author `after-commit/receipt.json` | `77c1211bf632c2472c8cb335de275861fa031a4e2e83f247e67538d641b5888e` |
| Author `evidence-index.json` | `d0c74b400e813a24a0bf6d8210f92fc62a7c7cedee76043ddba78729ea2889a8` |
| Design `evidence-index.json` | `bed48a2622a4bec8a09cde4862b2f3535a8f108ac8fc40c282f0cf951bb8e378` |
| Design `closure-manifest.json` | `4ad95f1ff51fd937d1a516b7a2b76750025c8c7c9c2c766626e71080fc5a9c23` |
| Review `receipt.json` | `0ff008d01fd440f2b75682ee3d98625b47bb3edd6f9bfbfa86159689733f4233` |
| Review `verification.json` | `5f4839b5a712376418dd7dd06a8039a11ae58f952ad966e01631b89d00b216f8` |
| Review `verify_contract.py` | `7623a79f90d83384ecebb948abb0be344a5ac5f2753d411474447b5dce36dc12` |
| Review `commands.json` | `2fe1b4801a50784c7373c91e6309550dfc7d54854d62b2dd03ef903f9d2f96bf` |
| Review `evidence-index.json` | `f892e10f27f202e468b2c894338d9e05df259cd6e1d60ffc9bf0ed196530588c` |

The review receipt differs from the author receipt only in the absolute checker
path of the independent clone. All remaining fields, including all leaf
receipts, are equal.

Broad audits remain separate open failures. Their stderr hashes are unchanged:
Stage 0 `e333cd61a8bef88d0fd821fbfe1278ed2c0e2d37874a9a8b38722f79c285aad2`;
final `578da459ef2c7e2ef4cff5fb23b08ec2d8c09df0b7246e1c71982a46f28b3262`.
The pinned legacy authority and its 186 loader defects remain unrepaired.
The design's retained 3,535 row diagnostics and the 406 dependency-normalization
obligations remain open. No production or ledger fix is included in this red.

The controller branch was
`integration/four-language-completion-20260908` at
`ba4f350ab6233026eff753aa6bb05aac5bc1fa06` before this review-only commit.
The reviewer writes and stages only this `REVIEW.md`. The dirty controller
ledger and both untracked Cardano corpus files retain their original bytes:

| Preserved controller file | Bytes | SHA-256 |
|---|---:|---|
| `locked-surface-migration-2026-09-14/migration-ledger.json` | 11628007 | `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185` |
| `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.goal` | 5534 | `3c3d39c1e7a68a06379724448702465e1c0df153455bf28d29eb64014cc1a169` |
| `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan` | 27287 | `db1f7131522e5bed506d6d5d9f50784423cb6b16b917fd47d5142bb83d84eb51` |

These paths are relative to `lode/language-family/`. Before/after preservation
records have the same SHA-256:
`72617771d3a6893d02aa14766ffa244774ac654dfe0406a127987ee08355f08c`.
No frontend was touched, no held packet was applied, and nothing was pushed.
