verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)
author: muse
experiment: cabol-context-once, round 3 (narrow)
reviewed HEAD: cfc25aae677319bce4ff0d5986adcbdd430c1f89
fix/test comparison: 1e6e4faa2 -> cfc25aae6 (f929365bc, cfc25aae6)
whole-experiment comparison: a50423328 -> cfc25aae6 -- src
review date: 2026-10-19

F1a — Blocking: substitution changes a different CPS variable.
Locations: `src/cps/transform_v3_helpers.ml:640`, `:718`, `:795`;
`src/uplc/codegen_textual.ml:50`.

The new lowered-CPS walk fixes the previous surface-write omissions, but its
substitution uses case-insensitive source-name equality on CPS variables. CPS
bindings and code generation use exact string identity (`Env.lookup_var` uses
`List.assoc_opt`). Consequently, `TXFIELDS_28` and the generated `txfields_28`
are distinct bindings. Replacing the latter must not replace the former.

This accepted public source has no TxInfo writes or branch ambiguity:

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. REBOUND-TXINFO.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       WORKING-STORAGE SECTION.
       77 TXFIELDS_28 PIC S9(18) USAGE COMP-5 VALUE 3000.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
          05 TX-INFO USAGE DATA.
          05 REDEEMER USAGE DATA.
          05 SCRIPT-INFO USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       MAIN.
           VALIDATE TIME-RANGE IS BEFORE TXFIELDS_28.
           ACCEPT.
       END CONTRACT REBOUND-TXINFO.
```

With a valid entry TxInfo range [1000,2000), the baseline accepts. The candidate
compiles successfully but rejects with an evaluator fault in all four configurations:
checked / `--unchecked=ledger-context` x O0 / O3. Direct pinned-pluc output is
`Type mismatch: Expected integer constant` (exit 6).

For this source the reader's generated field-list variable is `txfields_28`.
`subst_var` also rewrites the free reference to the WS integer `TXFIELDS_28`.
The public `cabol cps` output independently exposes the resulting comparison:

```text
baseline: <(time_ub_eff, 3000)
candidate: <(time_ub_eff, v3_txinfo_fields)
```

Thus the pass changes an expiry integer into a native list, beyond replacing an
equal decode. The `binds_name` checks do not prevent this: the WS binder is outside
the rewritten middle, and the middle contains its reference, not another binder.
An additional control rebinds `v3_txinfo_fields` before the read, disabling
promotion; the uppercase source then accepts on both compilers in all four modes.
This isolates the erroneous substitution from the decode itself.

F1b — Blocking: the newly emitted legacy decode can itself capture a source name.
Locations: `src/cps/transform_validate.ml:432`;
`src/cps/transform_v3_helpers.ml:624`; `src/cps/transform_utils.ml:53`.

Changing the expiry declaration and reference to lowercase `txfields_28` also
changes baseline accept to candidate reject/evaluator in all four configurations.
Here the new helper's generated `txfields_28` binder shadows the WS integer before
the post-pass runs. `fresh_var` increments a counter without excluding source
names. The baseline VALIDATE path used `time_ctx_fields`, whereas the experiment
routes it through `extract_txinfo_field`, which generates this colliding binder.
The lowercase failure remains when the pre-read shared-name rebinding disables
promotion. Correcting only the case-insensitive substitution will leave this
second regression.

| Expiry name | Pre-read shared-name write | Baseline | Candidate | Pairs |
|---|---|---|---|---:|
| TXFIELDS_28 | none | accept | reject/evaluator | 4 |
| txfields_28 | none | accept | reject/evaluator | 4 |
| TXFIELDS_28 | MOVE 0 TO v3_txinfo_fields | accept | accept | 4 |
| txfields_28 | MOVE 0 TO v3_txinfo_fields | accept | reject/evaluator | 4 |

The disabled-sharing controls declare the shared name as a WS integer. All source
compiles succeed; these are runtime observations, not setup or compiler failures.
The ordinary `EXPIRY`, `TXFIELDS_280`, `PAIR_44`, and `TIME_CTX_FIELDS` controls
also accept on both compilers in all four configurations (16 matching pairs).

Required revision: preserve exact CPS binding identity in matching/substitution,
and prevent new decode temporaries from capturing accepted source identifiers.
A correct rewrite must replace only references owned by the decoded-field binder.
Add both case-distinct and exact-spelling collision regressions, including the
promotion-disabled controls, at checked/unchecked x O0/O3. Preserve these accepted
source programs; refusing their names would change the public contract. The
binder-scope design can be retained, but it is not sound-by-construction with
these name operations.

Evidence: [capture-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r3-review-probes/capture-results.json),
[capture-disabled-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r3-review-probes/capture-disabled-results.json).
These preserve full compiler argv, UPLC hashes, evaluator arguments, raw diagnostics
and exits. `capture-TXFIELDS_28.cabol` is the complete reproducer;
`capture-uppercase-expiry.{baseline,review}.cps` preserves the displayed CPS.

Previous rebinding findings — resolved in the exercised cells.

The scan and context flags are removed. Every read emits a legacy decode first;
`resolve_txinfo_sharing` runs on CABOL's completed preamble, after paragraph pasting
and before outer SELECT/WS wrappers. The walk handles TLet bodies, continuation
parameters in their definition bodies, lambda parameters, and TLocated. It keeps
independent counts for each branch and does not carry a branch's promotion into
its sibling. The preamble's actual root/field-list bindings anchor the two counts.
These structural properties address the previous scan's omissions; F1 prevents
certifying the overall transformation as sound.

Fresh replay of every round-1/round-2 source cell found no remaining old difference:
12 original raw-Data rebound pairs; 20 SEARCH / SEARCH ALL / MOVE CORRESPONDING /
REDEFINES / preamble-shadow pairs; eight valid-datum-shadow pairs; 96 mutation
sweep pairs; and the ten Karda route/control pairs. Verdict AND rejection kind
match baseline. The original 16 unit-source/control cells also meet their asserted
outcomes. Standard and additional context matrices were replayed as described below.

Independent sources beyond the author's were exercised through the public binaries.
They cover conditional writes in pasted PERFORM paragraphs and PERFORM THRU,
VARYING/UNTIL bodies, EVALUATE arms with reads inside and after the arms, nested IF,
CALL results, SET of 88-level parents, and reads after a branch whose other arm
alone writes. Runtime CHOICE values select both paths. Replacement values include
Integer 0, a late valid TxInfo, and a valid TxInfo. Shared-list-name writes cover
TLet, branch, and loop/lambda scopes. The main set has 408 matching pairs;
paragraph-in-loop controls add 64, and further loop/root-counter controls add 72.
No mismatch or tool/compile error occurs in these sets.

The dynamic branch and paragraph cells distinguish accept, explicit expiry reject,
and evaluator fault on the written path while the clean path retains the entry
value. Direct raw-TxInfo loop-accumulator cases fault identically during baseline
initialization; they alone do not prove a later read. Pasted paragraph writes in
both loop forms reach the read: malformed replacements fault, late replacements
explicitly reject, and the valid-entry/valid-replacement controls accept (16 pairs).
A taken VARYING whose counter is the root itself also preserves the baseline fault.

Scope, costs, locked behavior, and tests — preserved within these checks.

- Freshly compiled all 71 manifest entries on both supplied compiler sets:
  66 emitted programs and five declared gaps. All 56 emitted non-CABOL programs,
  including all 15 Karda entries, are byte-identical to baseline. The four formerly
  affected Karda helper routes plus native-walker control also remain byte-identical
  and accept at O0/O3 (ten pairs). No capability is claimed for a declared gap.
- Fresh fixed-pluc CPU and memory measurements on all 12 CABOL accepting manifest
  rows are no worse than baseline and equal the earlier published numbers. For
  example, fc03 CPU is 67,453,801 -> 66,300,901, memory 205,101 -> 202,781;
  fc06 refund CPU is 29,516,986 -> 29,055,826, memory 93,320 -> 92,392.
  Locked CABOL and rewarding are unchanged in CPU/memory.
- All ten current CABOL manifest Flat encodings equal the round-1 kept artifact
  encodings. Textual generated suffixes differ, so the old text-identity assertion
  in `cost_dominance.py` fails at fc01; no text-identity claim is made. The adapted
  `cost_dominance_flat.py` first proves exact Flat equality with pinned pluc, then
  reuses the existing instrumentation traces and recomputes attribution. All 12
  rows agree exactly with fresh pluc totals. Only duplicate unConstrData/sndPair
  calls disappear, each dominated by an earlier equal-argument call; all other
  builtin calls remain in order. No tracer/other evaluator was executed. These
  manifest findings do not override the source-level counterexamples above.
- Checked and unchecked standard matrices each contain 1,776 baseline/candidate
  pairs, with zero verdict or rejection-kind differences. The additional context
  probes contain 1,508 matching pairs. Both strict `guard.py compare` calls exit 0.
  The five checked locked fixtures remain one 118-row matrix: 48 accepts and 70
  check rejections. Baseline and candidate `guard.py equal` exit 0, both checked
  and under the existing unchecked profile. Raw unchecked cross-language equality
  remains false on baseline and candidate, as in the previous rounds; it is not
  claimed as a new full equality result.
- Extracted all 11 scenarios in `test_txinfo_indirect_sharing.ml` and replayed
  their exact sources and contexts through public baseline/current binaries and
  pinned pluc at all four configurations: 44/44 meet the assertions. Confirmed
  whitespace-normalized source identity with preserved round-2 source files and
  replayed their 49017fbcb UPLC artifacts on those same inputs: 28/44 fail the
  assertions, precisely the seven original round-2 scenarios x four configurations.
  The 16 branch cells pass on both versions. This establishes discrimination
  against 49017fbcb using preserved artifacts, without rebuilding that commit.
  No OUnit/reference-CEK executable was run. The new tests omit F1a/F1b.

What was checked

Read exactly `git diff 1e6e4faa2 cfc25aae6` and
`git diff a50423328 cfc25aae6 -- src`, both prior dossiers, the author report,
the affected preamble/read/sequence/paragraph/loop lowerers, the CPS term type,
lambda representation, name generator, and backend binding lookup.
`git diff --check 1e6e4faa2 cfc25aae6` exits 0.

All new files are in the authorized [round-3 reviewer probe directory](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-cabol-r3-review-probes).
The author/prior directories were only read; fresh outputs were written separately.
`environment-r3-review.json` records compiler/evaluator hashes and HEAD.
`scope-all-manifest.json`, `r3-manifest.json`, `cost-dominance.json`,
`matrix-summary.json`, `unchecked-summary.json`, `extra-probes.json`,
`guard-commands.json`, `indirect-test-replay.json`, `own-mutations.json`,
`own-loop-pasted.json`, and `own-loop-halt.json` retain the passing evidence.
`review-summary.json` records the independent capture failures and matrix totals.

Reproduction: set P to that absolute reviewer probe directory. Commands run:

```sh
python3 -B "$P/indirect_writes.py"
python3 -B "$P/payload_valid_values.py"
python3 -B "$P/rebound_probe.py"
python3 -B "$P/mutation_scan.py"
python3 -B "$P/karda-scope-probe.py"
python3 -B "$P/r3_manifest.py"
python3 -B "$P/test_discrimination.py"
python3 -B "$P/scope_manifest.py"
python3 -B "$P/review_driver.py" matrices
python3 -B "$P/review_driver.py" extras
python3 -B "$P/guard_replay.py"
python3 -B "$P/indirect_test_replay.py"
python3 -B "$P/own_mutations.py"
python3 -B "$P/own_loop_pasted.py"
python3 -B "$P/own_loop_halt.py"
python3 -B "$P/capture_probe.py"
python3 -B "$P/capture_disabled.py"
python3 -B "$P/cost_dominance_flat.py"
```

These commands exit 0; observation drivers record failures rather than asserting
universal conformance. The obsolete text-identity `cost_dominance.py` check exits 1
as explained above. Exact compiler and evaluator argv are in the JSON records.
All compiler/evaluator subprocesses are bounded. Runtime evaluations use only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` by full path.
No dune, lake, build, source/test edit, commit, push, or publication was performed.
Only this dossier and authorized reviewer probe files were written.
