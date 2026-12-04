verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)
author: muse (worker of scripts/cost/loop.py run 2)
experiment: C — cardalog-fc06-context-once, round 1
comparison: a50423328 -> 57f885803; integrated review HEAD 6efc544cc
review date: 2026-10-18

F1 — Baseline order and every explicit test are preserved.
Locations: `src/cardalog/fc06_dispatch_family.ml:554`, `:573`, `:587`, `:610`, `:618`, `:649`.

The actual baseline already calls `with_spending_datum_checked_in_context`
(`a50423328:src/cardalog/fc06_dispatch_family.ml:551`). C keeps that outer
construction. Both emit purpose gate -> Maybe/datum envelope -> ScriptContext /
TxInfo decode -> redeemer dispatch -> selected datum fields -> signer -> hash or
strict validity. This does not repeat the sibling FC01 envelope-order defect.
Claim reads buyer/hashlock/preimage before signer and hash comparison. Refund
reads seller/deadline before signer and strict validity.

The unchanged outer decoder checks ScriptContext tag 0 / exact arity 3 and TxInfo
tag 0 / exact arity 16 before dispatch and every removed wrapper. Each removed
standalone signer or validity wrapper retested those same immutable records.
The earlier identical/equal-value tests dominate every former use, satisfying
strict ruling 28. Every removed explicit predicate and its branch is accounted for:

| Removed wrapper | equalsInteger | nullList | ifThenElse |
|---|---:|---:|---:|
| Claim signer | 2 | 2 | 4 |
| Refund signer | 2 | 2 | 4 |
| Refund validity | 2 | 2 | 4 |
| Claim total | 2 (9 -> 7) | 2 (9 -> 7) | 4 (20 -> 16) |
| Refund total | 4 (17 -> 13) | 4 (13 -> 9) | 8 (33 -> 25) |

| Predicate | Baseline trace indices | Retained candidate indices |
|---|---|---|
| Claim signer: SC tag / TxInfo tag | 108 / 119 | 47 / 59 |
| Claim signer: SC exact3 / TxInfo exact16 | 114 / 139 | 55 / 81 |
| Refund signer: SC tag / TxInfo tag | 101 / 112 | 47 / 59 |
| Refund signer: SC exact3 / TxInfo exact16 | 107 / 132 | 55 / 81 |
| Refund validity: SC tag / TxInfo tag | 143 / 154 | 47 / 59 |
| Refund validity: SC exact3 / TxInfo exact16 | 149 / 173 | 55 / 81 |

Indices are zero-based builtin-call indices; each immediate `ifThenElse` is at
index +1. Predicate arguments and branch keys match. The unchanged prefix retains
purpose tag1/exact2 (indices 7/12), Just (25), the explicit Nothing test (27),
Maybe exact1 (31), datum tag0 (36), datum exact4 (43). Claim retains redeemer
constructor equality/exact1 (86/89); refund retains equalities 86/88 and exact0
(90). No Maybe, datum, dispatch or business test disappears.
Evidence: [check-accounting.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/c-review/check-accounting.json), accepting full traces, and exact source diff.

F2 — No new payload work, replaced explicit rejection, or lost unread-data check.
Locations: `src/cardalog/fc06_dispatch_family.ml:563`, `:568`, `:573`, `:587`, `:599`, `:604`, `:610`, `:618`.

The baseline outer decoder already captured raw signatories, validity and redeemer
before dispatch. In-context calls reuse them without decoding new payloads on
another arm. Claim still ignores seller/deadline kinds and the validity payload;
refund still ignores buyer/hashlock kinds. Both retain the complete datum envelope.
The redeemer replacement removes only repeated ScriptContext extraction; it keeps
the redeemer decode, field projection and bytes unwrap behind the same dispatch.
The signer list/membership core is unchanged; both enrolled wrappers ignore their
legacy bound. A 65-element list and malformed trailing element preserve baseline
behavior. Range closure decoding and the strict deadline comparison remain in order.

Both public compilers refuse `--unchecked=ledger-context` on this route with
`CLOG-E2840`, exit 1, without an artifact. There is no reachable unchecked C variant.
The accepted strict backend helper and `~strict` implementation were taken from
staging as directed, not independently re-reviewed.
Evidence: [compile.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/c-review/compile.json), [probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/c-review/probes.json), [trace-audit.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/c-review/trace-audit.json).

F3 — Exact traces explain the entire saving.
Locations: `src/cardalog/fc06_dispatch_family.ml:573`, `:587`, `:610`, `:618`.

| Removed work | Claim | Refund |
|---|---:|---:|
| unConstrData / sndPair / fstPair | 3 / 3 / 2 | 4 / 4 / 4 |
| tailList / headList | 20 / 3 | 45 / 4 |
| equalsInteger / nullList / ifThenElse | 2 / 2 / 4 | 4 / 4 / 8 |
| Builtin CPU | 3,223,968 | 6,356,791 |
| CEK steps / CPU | 121 / 1,936,000 | 237 / 3,792,000 |
| Total CPU | 5,159,968 | 10,148,791 |

Claim removes the signer context wrapper (two constructor decodes, two projections
of each kind, 3+16 tails, two heads) and repeated redeemer context extraction
(one decode/sndPair, one tail, one head). Refund removes signer and validity context
wrappers (four decodes/fstPair/sndPair, four heads, 19+(3+16+7)=45 tails).
Selected field unwraps and business operations remain.

| Context | Baseline CPU / memory | Candidate CPU / memory |
|---|---:|---:|
| htlc_family_claim | 21,480,978 / 61,543 | 16,321,010 / 48,381 |
| htlc_family_refund | 31,738,478 / 92,261 | 21,589,687 / 66,469 |

Tracer totals match the specified full-path pluc exactly for CPU and memory.
This independently reproduces the controller's changed-row attribution.
The -4.18% language fee aggregate is the supplied loop measurement; this review
does not claim a fresh aggregate fee campaign. Evidence: [traces.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/c-review/traces.json).

F4 — Scope and locked-fixture invariants hold.
Locations: `src/cardalog/fc06_dispatch_family.ml:554`; `test/family/locked_fc01/manifest.json:1`.

The fresh public compile covered all 71 manifest entries: 66 emitted programs and
five declared gaps (no verdict invented for a gap). Compared byte-for-byte with
`baseline-r2/measure.work` and both kept experiment artifact sets, within this
manifest C changes only `fc06-cardalog-dispatch`; D changes eight CABOL text artifacts. The review
build matches the kept C artifact for its target and all ten kept D CABOL artifacts.
The three additional review-versus-baseline differences are accepted staging work:
`fc05-cardalog-dispatch`, `fc05-pascard-vault`, `fc06-pascard-port`.
The review checkout differs from staging `744f3654c` only in the five source files
specified by the user. No other manifest effect is attributed to C or D.
Complete per-program SHA256 values and compiler argv are in [scope.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review/scope.json).

All five checked locked fixtures were freshly evaluated against baseline and review
UPLC: each has the same 118 rows, 48 accepts and 70 explicit-check rejections.
`guard.py equal` against PasCard exits 0 on both. The C diff changes no locked source.
Unchecked locked controls also preserve each language's baseline rows and pass the
existing unchecked equality profile; that profile reports 24 pre-existing ledger-data
differences across languages rather than asserting raw cross-language identity.

Probe table

A = accept; C = reject/check; E = reject/evaluator fault. Counts are baseline and
candidate results separately. All 429 paired probes (858 pluc executions) completed
without a verdict/kind difference or experiment error.

| Program / accepting seed | Pairs | Baseline A / C / E | Changed A / C / E | Kind differences |
|---|---:|---:|---:|---:|
| fc06-cardalog-dispatch / htlc_family_claim | 216 | 78 / 60 / 78 | 78 / 60 / 78 | 0 |
| fc06-cardalog-dispatch / htlc_family_refund | 213 | 61 / 69 / 83 | 61 / 69 / 83 | 0 |

| Probe family | Pairs | Baseline A / C / E | Changed A / C / E | Kind differences |
|---|---:|---:|---:|---:|
| Original accepting contexts | 2 | 2 / 0 / 0 | 2 / 0 / 0 | 0 |
| Manifest declared rejecting contexts | 4 | 0 / 4 / 0 | 0 / 4 / 0 | 0 |
| All five other purposes | 10 | 0 / 10 / 0 | 0 / 10 / 0 | 0 |
| ScriptContext record | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| TxInfo record | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| Other unread TxInfo payloads | 56 | 56 / 0 / 0 | 56 / 0 / 0 | 0 |
| Outputs / address / credential / value | 4 | 4 / 0 / 0 | 4 / 0 / 0 | 0 |
| Validity range, bound, endpoint, closure and unread upper bound | 54 | 40 / 7 / 7 | 40 / 7 / 7 | 0 |
| Signatories | 10 | 2 / 4 / 4 | 2 / 4 / 4 | 0 |
| Redeemer | 9 | 0 / 5 / 4 | 0 / 5 / 4 | 0 |
| ScriptInfo | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| Unread spending output reference | 16 | 16 / 0 / 0 | 16 / 0 / 0 | 0 |
| Maybe wrapper | 8 | 0 / 4 / 4 | 0 / 4 / 4 | 0 |
| Datum / every datum field | 24 | 8 / 8 / 8 | 8 / 8 / 8 | 0 |
| Dual-invalid datum / TxInfo | 32 | 0 / 16 / 16 | 0 / 16 / 16 | 0 |
| Dual-invalid datum / ScriptContext | 16 | 0 / 8 / 8 | 0 / 8 / 8 | 0 |
| Dual-invalid Maybe / TxInfo | 40 | 0 / 24 / 16 | 0 / 24 / 16 | 0 |
| All five other purposes plus invalid TxInfo | 10 | 0 / 10 / 0 | 0 / 10 / 0 | 0 |
| Wrong purpose plus invalid TxInfo | 2 | 0 / 2 / 0 | 0 / 2 / 0 | 0 |
| Every short record length | 50 | 0 / 0 / 50 | 0 / 0 / 50 | 0 |
| All four non-constructor kinds: datum / Maybe / redeemer | 24 | 0 / 0 / 24 | 0 / 0 / 24 | 0 |
| Nothing [], Maybe tag 2 and tag 99 | 6 | 0 / 6 / 0 | 0 / 6 / 0 | 0 |
| Unknown redeemer constructor | 2 | 0 / 2 / 0 | 0 / 2 / 0 | 0 |
| Signatory kinds / trailing element / long-list controls | 14 | 2 / 4 / 8 | 2 / 4 / 8 | 0 |
| Closed/open lower bound around deadline | 12 | 9 / 3 / 0 | 9 / 3 / 0 | 0 |

What was checked

- Exact diff: `git diff a50423328 57f885803 -- src/cardalog/fc06_dispatch_family.ml`;
  actual baseline order and current source. Sibling FC01 REVISE and FC05 ACCEPT were
  read for method; their verdicts were not substituted for this review.
- Fresh baseline/review public compile: baseline dispatch SHA256
  `320bd5870eb9a198860e329e14acd0e1519300685b40449770e8c8596b6850ef`;
  candidate `624dc273ccba02a4229047f354dacfea1446f7ce91a560e1e4d83a7e5a9f3434`.
  They exactly match their supplied measurement artifacts.
- Both accepting seeds, depth-8 node mutations, all short record lengths, extra
  fields, every datum field, four non-constructor kinds for datum/Maybe/redeemer,
  all purposes, signer/range/closure mutations, strict boundaries, and dual-invalid
  datum/TxInfo, Maybe/TxInfo and datum/context products.
- All 429 probe pairs also ran through the supplied baseline tracer. Each candidate
  builtin sequence is an ordered subsequence of baseline by builtin, argument sizes
  and structural hashes; outcomes agree. Removed calls are confined to structural
  decodes/projections/walks and the precisely accounted duplicate predicates.
  Empty-list hash equality alone was not treated as a proof of record-check identity;
  source dominance and per-site predicate mapping establish that.
- Complete arguments, raw pluc streams, per-probe outcomes and compressed traces are
  under [c-review](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/c-review). Global scope and locked comparisons are under [d-review](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r2-fc06-cabol-probes/d-review).

Reproduction (set `P` to the absolute probe root printed above):

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/c-review/review.py" compile_all
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/c-review/review.py" probes
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/c-review/review.py" traces
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/c-review/trace_audit.py"
python3 -B "$P/c-review/check_accounting.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/review_driver.py" scope
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/d-review/review_driver.py" matrices
```

All listed runs exited 0. Only the fixed evaluator
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` and supplied baseline tracer were used; subprocesses are bounded.
Direnv attempted cache maintenance outside the permitted roots; the sandbox denied
those writes and its cached shell ran successfully. No build, source edit or commit
was performed. Changes are limited to requested dossiers and permitted probe files.
Finite probes support this bounded review, not whole-compiler release qualification.
