verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)
author: muse (worker of scripts/cost/loop.py)
round: 1
experiment: karda-fc03-live-fused-walk-once
baseline: 587fdcaeb
candidate: f43c41789

Evidence root `P` is `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/costexp-r3-probes`; evidence paths below are relative to that root. Source locations refer to the merged review tree unless stated otherwise.

F1 — No explicit check is removed. `src/backend/residual_sc_fragment.ml:5254`
replaces the post-validation eight-tail projection with retention of TxInfo
field 8 during its existing exact-field walk. `wrap_context` at :704 still
checks ScriptContext tag 0 and exact arity 3, then TxInfo tag 0 and exact
arity 16. The custom validator still performs all sixteen tails and the
terminal `nullList`/`ifThenElse` (:619), including the shape of fields the
program does not use. This diff removes zero `equalsInteger`, zero
`ifThenElse`, and zero `nullList` tests on every entry path. There is no
duplicate-test exemption needed under ruling 28: only the second eight-tail
walk disappears. The core at :4788 is unchanged, including the full live
signer-list byte validation at :4973, self-equality control dependency,
membership loops, authorized-axis unique count, optional bound/overflow and
final threshold at :4847. AdaBasic's threshold-zero guard still validates
the whole list; malformed trailing elements still fail even after an
authorized signer has been found. Independent traces in `J/traces.json`
show only `tailList` count changes on the three accepting rows.

F2 — Explicit-test order and decode order are preserved, with one precise
projection-order nuance. `src/backend/residual_sc_fragment.ml:646` now
executes a raw `headList` at field 8 before validating the remaining field
spine and its terminal null check. It retains Data without decoding it;
`unListData` stays after exact TxInfo validation (:5006), and every signer
byte decode, bound, membership and threshold stays after that. All actual
tag/arity predicates keep their baseline order and values. On a TxInfo list
of exactly eight fields, the first builtin fault changes from `tailList []`
to `headList []`; both are evaluator rejection, and neither replaces an
explicit check. For lengths 0–7 the original tail fault remains; lengths
9–15 retain a later tail fault, and lengths >16 retain the explicit arity
rejection. No additional Data-kind check is introduced. The raw projection
does not traverse any extra list cell or decode a formerly unread payload.
All six purposes, short/long contexts, unread datum/Maybe/redeemer/range
payloads and dual-invalid shapes retain their verdict and rejection kind in
623 independently executed pairs. Wrong-purpose gates run before this
helper exactly as before; `term`/the recorded spending guard at :7763 is
unchanged. Neither ordinary Karda entry here unwraps a datum or redeemer.
AdaBasic retains its original bound-guard → message REQUIRE → signer
REQUIRE order in the J-only artifact.

F3 — Exactly the three reported manifest programs change; the shared helper
has a wider, equally safe API scope. `src/karda/fc03_live_core.ml:235` lowers
both canonical Karda programs through this standalone helper: FC03 uses
three authorized keys and threshold 2; FC05 Cancel uses one key and
threshold 1. `src/adabasic/basic_core_residual.ml:462` is the baseline
checked-core signatory-bound route used by FC02. Comparison of all 66 saved
candidate artifacts against baseline changes only `fc02-adabasic-port`,
`fc03-karda-port`, `fc05-karda-cancel` (`J/scope-saved.json`). The root review's
fresh installed-compiler manifest scope also confirms the merged union and
unchanged locked fixtures. The five locked FC01 matrices each have 118 rows,
48 accepts and 70 explicit-check rejections; all five vectors are equal and
unchanged from baseline (root `locked-summary.json`).

All other direct production callers were read:

| Caller | Why safe / unchanged in this manifest |
| --- | --- |
| `src/backend/enrolled_sc_fragment.ml:44` | Wrapper forwards to this helper with unbounded walk; no separate semantics. |
| `src/adabasic/basic_fc03_residual.ml:325` | Specialized public FC03 API uses the same helper with threshold 2. The proof in F1–F2 is independent of authorized keys/threshold; this API's artifact may also save eight tails. Manifest FC03 takes checked-core Boolean lowering instead, and is byte-identical under J. |
| `src/adabasic/residual_sc_legs.ml:1299` | Legacy count lowering uses the same constructor. It receives the same preserved checks/order for any valid authorized set/threshold; no other manifest artifact selects it. |
| `src/cardalog/residual_sc_surface.ml:2032` | Legacy signer-count lowering; same parameter-independent constructor proof. Its manifest FC03 selects the shared-context family route instead. |
| `src/cardalog/fc03_live_cps.ml:129` | Public live FC03 tooling API uses the same constructor, thus equally safe; the manifest family route is distinct. |
| `src/karda/surface.ml:1566` | Genuine N-of-M plus validity composes this helper before an unchanged validity leg. It receives the same validated signatories and executes validity after the same threshold. No manifest program selects this composition; the selection is at :2997. |

The separately implemented `_in_context` and `_bound` constructors are not
edited. Current family uses in `src/cardalog/family_ports.ml:738`,
`src/cardalog/bounded_auth_cps.ml:69`,
`src/pascard/canonical_v2.ml:1827`, and AdaBasic's new shared-context branch
(:447) therefore remain outside this change. This is a general local proof
for the other callers, not a claim that all specialized API artifacts were
regenerated.

F4 — Integration overlap is resolved by route selection.
`src/adabasic/basic_core_residual.ml:408` makes the merged FC02 choose I's
`with_decoded_context`/`_in_context` branch, so J's standalone helper no
longer runs there. The fresh merged FC02 is byte-identical to saved I-only
FC02 (`I/checked/fc02-adabasic-port.json`, including artifact hashes and public compile argv). I's review
executes the combined artifact against baseline. Thus the J-only FC02 cost
in this dossier is not an additive saving to I's merged FC02 cost. No other
program is touched by both experiments.

F5 — Source ownership remains, and emitted names are unique.
`src/backend/residual_sc_fragment.ml:5220` retains the existing loop,
membership, sum, threshold and overflow sites. `fresh` (:362) still records
each generated name exactly once and rejects duplicates. The newly used
shape builder replaces the default TxInfo shape builder, rather than
allocating both copies. Exact saved J artifacts contain no duplicate lambda
binders (`J/traces.json`). Fresh baseline/merged Karda map compiles are
byte-identical to the corresponding saved J UPLC. FC03's mapped occurrence
at source line 29 column 9 has 358→346 segments; Cancel line 13 column 9 has
346→334. No source position loses all map entries. Source-map name arrays
are unique (FC03 46→47 names; Cancel 45→46), in `J/maps.json`.

An exact J-only AdaBasic compiler/map was not supplied; merged FC02 uses I's
different frontend branch. The J-only FC02 ownership conclusion is static,
not a claim to have regenerated that map. `J/static-fc02-map.json` matches
the baseline map's names against actual saved J UPLC: source line 3 column
2 retains thirteen identical generated binder stems, and line 6 column 2
retains seven. Line 5 maps builtin/operator names rather than generated
binders; its entire redeemer success fragment is unchanged by J. Line 7's
ACCEPT/unit body is also unchanged. J only removes at8/projection binders
owned by the line-3 loop site, which retains many mapped operations. Thus
no source occurrence is inferred to lose all map ownership; exact numerical
J-only AdaBasic segment counts remain unverified. The merged FC02 map was
actually emitted and decoded by I's review, with no source position lost.

F6 — The measured saving matches the removed walk.
`src/backend/residual_sc_fragment.ml:5254` removes eight `tailList` calls
and their continuation/application overhead on every successful traversal.
Each row saves 861,304 CPU and 1,556 memory units: builtin tails contribute
653,304 CPU and 256 memory, and CEK overhead contributes 208,000 CPU and
1,300 memory. All other builtin counts/costs match. Independent cost-trace
totals exactly match pinned pluc CPU/memory on all six runs in
`J/traces.json`. The accepting check counts remain:

| Program | equalsInteger | ifThenElse | nullList | tailList baseline → J |
| --- | ---: | ---: | ---: | ---: |
| FC02 AdaBasic | 5→5 | 21→21 | 11→11 | 53→45 |
| FC03 Karda | 3→3 | 27→27 | 16→16 | 39→31 |
| FC05 Karda Cancel | 3→3 | 14→14 | 8→8 | 33→25 |

Probe table. A/C/E mean accept / explicit-check reject / evaluator reject.
Every row below has identical baseline and candidate verdict **and** kind;
there are no experiment/setup errors. Probes deliberately include accepted
malformed payloads that these programs do not read.

| Artifact / accepting seed | Pairs | Baseline A/C/E | J A/C/E | Differences |
| --- | ---: | ---: | ---: | ---: |
| FC02 AdaBasic / hello_ok | 217 | 114/40/63 | 114/40/63 | 0 |
| FC03 Karda / multisig_two | 204 | 114/36/54 | 114/36/54 | 0 |
| FC05 Karda Cancel / vault_literal_cancel | 202 | 114/35/53 | 114/35/53 | 0 |
| Total | 623 | 342/111/170 | 342/111/170 | 0 |

| Program | Six purposes | Declared accept/reject | Depth-8 mutations | Focused malformed | Dual-invalid | Early-reject variants |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| FC02 AdaBasic | 6 | 1/2 | 94 | 58 | 42 | 14 |
| FC03 Karda | 6 | 1/1 | 89 | 58 | 42 | 7 |
| FC05 Karda Cancel | 6 | 1/1 | 87 | 58 | 42 | 7 |

| Accepting row | CPU baseline → J | Memory baseline → J |
| --- | ---: | ---: |
| hello_ok | 19,353,210→18,491,906 | 60,529→58,973 |
| multisig_two | 20,990,031→20,128,727 | 73,846→72,290 |
| vault_literal_cancel | 12,834,885→11,973,581 | 41,902→40,346 |

`--unchecked=ledger-context` is unreachable for these public routes. All six
baseline/merged compile attempts refuse with exit 1: AdaBasic
`ABAS-CHECK-ROUTE` (route core) and Karda `KARD-E2840` (route canonical).
No failed compile is counted as a script rejection. Evidence: `J/unchecked.json`.

What was checked:

- Read the exact order and `git diff 587fdcaeb f43c41789 -- src/backend/residual_sc_fragment.ml`, context validators, the entire signer-count core, source mapping/name allocation and every direct production caller above. Read accepted earlier review methods only as context.
- Ran `direnv exec /Users/angerman/Projects/zw3rk/cabol python3 .../costexp-r3-probes/J/probe.py probe`: 623 baseline/candidate pairs, all equal. The JSON rows retain the full applied Data argument, digest, artifact hashes, pinned evaluator output and classification. Focused probes cover datum kind/tag/short/long, Maybe constructors, every TxInfo field kind, TxInfo lengths 0–17, redeemer kinds, wrong purposes, malformed/full/duplicate/long signatories, malformed validity, competing datum/Maybe/redeemer and TxInfo failures, and the declared rejecting paths.
- Ran the same driver's `unchecked` action: six equal public-route refusals, with no artifact execution.
- Ran `.../J/maps.py`: four installed Karda map compiles; exact artifact equality, decoded maps and unique map names. Ran `.../J/static_fc02_map.py` for the explicit static ownership evidence above.
- Ran `.../J/traces.py` with the supplied baseline tracer and the pinned full-path pluc evaluator: six independent trace/evaluator matches, only eight removed tails per accepting row. The evaluator is `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
- Reused the root review's fresh merged full-manifest scope and independently compared all 66 saved J/baseline artifacts. Reused I's exact merged FC02 provenance/probe/map evidence for the overlap, and root's five locked fixture matrices. No build, source edit, commit, publication or push was performed.

Limits: these finite probes do not prove all Data inputs. The local immutable
list/constructor argument in F1–F2 supplies the general check-preservation
reasoning. J-only AdaBasic map counts and specialized non-manifest API
outputs were not regenerated; their scope/ownership conclusions are the
explicit static arguments above.

The integrated review also pins merged HEAD
`a8b60beef49d5f52d03ff8d060bbe05203474ab1`, installed compiler digests and
the evaluator digest in `P/provenance.json`. Every public manifest compile
argv is in `P/scope.json`; `P/per-experiment-scope.json` covers all supplied
artifacts; `P/independent-result-validation.json` checks all persisted
experiment outcomes independently of their printed summaries.

Integrated reproduction commands:

```sh
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/integrated_scope.py"
direnv exec /Users/angerman/Projects/zw3rk/cabol python3 -B "$P/scope_and_locked.py"
python3 -B "$P/validate_evidence.py" --dossiers
```
