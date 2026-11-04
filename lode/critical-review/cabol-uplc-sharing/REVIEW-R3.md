# REVISE — Reviewer: gpt-6.1-sol — lane 43, review round 3

Reviewed HEAD `895881096` against `d74a24b2d`, including merge `680a34e74`, follow-up `979582f52`, and both final re-pins. Repository unchanged. All probes and scratch builds are in `T/codex/eq/uplcshare-probes/r3g/` (`P` below); `T` is the takeover directory specified in the request. Frozen cabol MD5s verified: HEAD `3adcfdd7d9247eadc5a6c974a29d1751`, MAIN `3908ff024e8b76fffb83ebc5c48c58a2`. Only the specified `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` evaluated terms.

**BLOCKING B1 — Located parameter-mode occurrences are rewritten twice and abort.** `src/uplc/share_post_factor.ml:1194–1196,1236–1237`, assertion at `:1173`.

`replace_under` rewrites the child of `TLocated`, then tests the same original summary again at the wrapper. The second `call_at` reads slots from the already-rewritten call, which now contains the fresh helper as an additional free variable. Its slot-count assertion fails.

Concrete AST: `add ((lam a (TLocated(loc,B(a)))) 5) ((lam b (TLocated(loc,B(b)))) 7)`, with globally distinct binder uniques. Here and below, `B(x) = 10*(100*(x-2)+quotientInteger(7*x-6,2))+quotientInteger(x,2)+(x-2)*(x-2)`. Arithmetic denotes fully applied integer builtins; `drv.ml` contains the exact constructors. `loc` is a normal source span. The printed, location-erased UPLC is `P/loc/loc.before.uplc`.

Command: `DRV_OUT="$P/loc" "$P/drv.exe" loc`. Output:

```text
loc structural_errors=0
loc: EXCEPTION File "share_post_factor.ml", line 1173, characters 6-12: Assertion failed
```

Fixed pluc evaluates the original to `(program 1.1.0 (con integer 8389))`, exit 0. The pass selects `mode=params`, then produces no rewritten artifact. This is a valid located AST, not the duplicate-name input discussed in B3. Make location wrappers transparent to replacement as well as census; match each original occurrence once. My frozen-CLI C43 source-map probe compiles successfully, so I am not claiming every source-map compilation triggers this defect.

**BLOCKING B2 — Unknown saturation is inferred from branch arities; the step charge is not an upper bound.** `src/uplc/share_post_factor.ml:791–795,893–895`.

For an unknown scrutinee, `(one branch, lambda arity 2)` is treated as a two-field dispatch without establishing the scrutinee's runtime kind. A Bool False scrutinee instead returns branch 0 without applying any fields. The two lambdas escape and can be called repeatedly by an unknown consumer.

Concrete term, expanded in `P/unique32/unknown_small.before.uplc`:

```text
[(lam sc
   [(lam g LOOP32([(g 7)]))
    (case sc (lam p (lam y E(y))))])
 (con bool False)]
```

`E(y)=1000*(y+6)+(y+6)`; each `y+6` is six nested `addInteger 1` calls. `LOOP32(h)` is the canonical Z loop summing `h(i)` for `i=0..31`. The driver alpha-renames all binders and uses the production `Optimize.is_z_combinator` recognizer. Both evaluations return integer `688688`, exit 0:

| fixed-pluc measurement | before | after |
|---|---:|---:|
| Flat bytes | 129 | 108 |
| CPU | 104678623 | 109286623 |
| memory | 308590 | 337390 |
| fee, lovelace | 31028.97172 | 32098.96852 |

Stats report `bits=228 count=2 saving=160 total=2 mult=1 mode=agreed`, followed by `verify-shrinks bytes=125->104`. The charge is 9 steps; the actual additional execution is 288 steps. Saving 21 bytes covers 924 lovelace, while execution adds 1993.9968: fee rises **1069.9968**, within 32 loop iterations. This is not the documented exposure above the transaction-size policy. Refuse unknown saturation or establish the scrutinee kind through sound environment analysis. No CABOL-source reproduction was found; this is a direct pass-boundary counterexample to the requested N1 bound.

**BLOCKING B3 — Standalone pass accepts prelude shadowing that changes outcomes and moves a builtin failure across a branch.** `src/uplc/share_post_factor.ml:314–330,1042–1072,1416–1430`.

The bottom-up key leaves prelude references as `SKPrelude` even when an inner lambda binds that complete name. Thus `(lam q B(p)) 5` and `(lam p B(p)) 5` receive the same key although their meanings differ. Their free-name sets differ, selecting parameter mode, but their slot lists are empty. `apply_take_full` then builds a strict definition with **zero lambdas**, contrary to its value-binding argument.

Concrete UPLC, using the explicit `B` expansion above:

```text
(program 1.1.0
 [(lam p
    (case (con bool True)
      [(lam q B(p)) (con integer 5)]
      [(lam p B(p)) (con integer 5)]))
  (force (builtin ifThenElse))])
```

Full terms: `P/unique32/moved_error.{before,after}.uplc`. Fixed pluc: before **exit 0, integer 3151**; after **exit 6, `Type mismatch: Expected integer constant`**. The rewritten strict binding evaluates the originally unselected false branch. Flat size still shrinks, 153→85. The companion `prelude_shadow` probe changes the opposite outcome: error→integer `3154151`.

Scope qualification: this input reuses a complete binder unique. The compiler's earlier `Structural_validator` rejects such duplication (`structural_validator.ml:38–67,301,316`), so this is not evidence of a production CABOL-source regression. It is an accepted shape at the exported standalone pass, whose interface states no such precondition and whose documentation explicitly claims shadowing protection. Classified BLOCKING under the request's rule that a demonstrated semantic difference/moved error is blocking. Enforce the validated-input precondition at this boundary, or repair scope-aware prelude keys and the always-lambda definition invariant.

Reproduce all three findings with `python3 "$P/probes.py"`; exact inputs, outputs, fees and stats are retained in `probe-results.json`, `unique32/`, and `loc/`. `build.sh` compiles local copies of the HEAD pass/model/encoder, verified byte-identical to repository sources. No repository build or edit was needed.

**Rewrite and evaluation assessment.** O3 invokes postshare after factoring; O0/O1/O2 do not. It rejects a core containing de Bruijn names. Candidates are repeated, nontrivial, strict-headed terms with estimated width at least 64 bits. Scope, ancestor and full occurrence-path checks must pass; agreed mode additionally requires equal ordered slot lists. A greedy take must clear the 128-bit estimated saving margin, the estimated fee check, strict measured shrink, and the measured-saving fee check. There are at most 64 attempts.

The walk admits root/straight-line lambdas and beta-redex bodies, recognized Z step lambdas with 33 contacts per level, and case-branch prefixes when `case_branch_fields` returns `n` and leading arity `k <= n`. Known Bool/nullary branches reject lambdas; known pair branches reject `k>2`. Unknown shapes generally refuse, **except the shape-based templates in B2**. Direct argument-position lambdas refuse except recognized Z steps. Delay bodies refuse except immediate force and the single-force builtin/prelude-thunk path; that permission is consumed. Other unknown consumers refuse conservatively.

For correctly grouped, hygienic occurrences with at least one helper parameter, CBV evaluates the inserted binding as a lambda value. Calls pass only existing variable values or dummy unit, then evaluate the original body at its original site. This preserves value, failure kind, and branch selection for ordinary strict paths, exactly dispatched branch prefixes, and permitted forced thunks. Neither an unselected branch nor a delayed body becomes evaluated by binding that lambda. B3 breaks the premises; B1 prevents completion. Independent controls confirmed an exactly saturated pair case, parameterized branch-local division, and untaken explicit-error/builtin-failure branches retain their outcomes while shrinking.

**Cost and merged artifact gates.** `:1384–1406` commits a take only for `after_len < before_len` and `44*(before_len-after_len) >= 6.9236*steps`; otherwise it keeps the previous term. Therefore no completed take increases Flat size. `encode_term` omits the version and final filler, but whole V1.1.0 program length is exactly its returned length +4, so the byte delta is exact. The Constr overflow fix keeps comparisons in `Z` until tags are below 128; the independent **216/216 encoder battery passes**. The extracted cost-model definitions preserve main's calculations. The nominal charge `3*mult(A)+3*k*sum(mult(occurrence))` is conservative only when those multiplicities are valid, within the documented loop policy; B2 disproves that premise here.

Lane 42's backend/direct-CLI gate code and `optimize.mli` are unchanged against `d74a24b2d`; `979582f52` restores the required `factor_flat_bits` export and removes only the duplicate battery stanza. Postshare is inside both complete pipelines. The gate keeps swept only when both complete encodings succeed and swept is strictly smaller; ties and in-process failures keep plain. With the gate enabled, completed outputs cannot exceed main's corresponding plain output: upstream behavior is unchanged and postshare only shrinks each candidate. The inherited `CABOL_DEBUG_NO_GATE=1` explicitly bypasses this guarantee.

**Independent values and re-pins.** `spotcheck.py`, run through `T/bin/heavy.sh l43-review-r3-spotcheck`, checked **30 distinct reported shrinks at both levels**: six complex contracts, eleven test/fixture contracts, and thirteen corpus programs. All 30 O1 texts are identical; all 30 default programs strictly shrink. CU-006 at O1 is unencodable by pluc on both sides but text-identical. **618 applied-input pairs match**: 78 successful results and 540 failures, comparing exit status, full result and failure text after removing file/line prefixes. This includes 198 curated integration-fixture pairs, with all expected accepts/rejects confirmed. Selection and individual sizes are in `samples.json` and `spotcheck-normalized.json`.

The exact pre-`ba4a7e88c` VAA goldens versus HEAD goldens match on **26 applied-input pairs**, including genuine valid signatures, invalid signatures, duplicate indices and missing nullifier mint. Sizes are 4291→1937 and 4301→1952. The PC-03 assertions remain intact; `ocamlobjinfo` confirms Pascard's new CRC `4ffdc7a8fec59f7e3732f4de8c7a0696`, with Lower/bridge pins unchanged and no public-signature delta. Scratch-compiled CBL43 tests pass **12/12**, using frozen HEAD/L42R5 and fixed pluc. The supplied judge JSON independently reconciles across 204 rows: no verdict/rejection-kind flips or fee rises; only the two reported vesting fees improve, and main matches baseline-r15 on relevant measurements. I inspected that saved judge evidence; I did not rerun the full judge/family gates.

**NONBLOCKING evidence/scope corrections.** The survey summaries total **50,368 executions**, not 25,683×2 (=51,366). The small-probe lists contain 1,018 paths, not the reported 1,518; a separate CU-229 recheck is included in the summary total. Logs show 1,235 `SHRUNK-OPEN`, ten `BOTH-UNENCODABLE-OPEN`, one `FLAT-FAIL` later rechecked, and one timeout RC difference. `SHRUNK-OPEN` compares unapplied lambda results, so it does not establish applied value equivalence. Correct the coverage/value wording; the independent applied checks above supply narrower, authentic evidence.

No existing executable assertion was weakened: the encoder battery grows, the duplicate stanza is retained once, and the CMI check remains exact. Midnight, Compact and locked_fc01 paths are unchanged. The **literal** protected glob `test/golden/sourcemaps/evaluate_range_test/*.uplc*` is not unchanged: four `.golden` files changed in the earlier source-map re-pin. The raw `evaluate_range_test.uplc` and `.uplc.map` are unchanged. Distinguish that narrower protection from the glob in this request.

All spawned commands completed; no background processes remain. No push, repository mutation, auth-file access or environment dump occurred.
