# Cleared bounds substrate review — provisional

- Review range: `a83b82a0c8ed652d276b38a2b5e7610e73da551c..fd5a022aa20eb0d6b8431f7ba6dffc3faa216309`.
- Candidate worktree was clean at review start; `HEAD` matched the requested candidate.
- Scope is nine paths under the approved ACL; two commits (`1e5004139` RED, `fd5a022aa` GREEN).
- Provisional finding: `git diff --check a83b82a0c fd5a022aa` is not clean. It reports a new blank line at EOF in both `src/backend/enrolled_sc_fragment.ml:60` and `.mli:188`. This contradicts the handoff and misses an explicit acceptance item. Final severity/verdict follows after code and focused runtime review.
- Review in progress: strict UPLC walks, mutation controls, private profile, installed API inventory, purpose catalogue, canonical payloads, and isolated RED/GREEN reproduction.

## Final findings

1. **Medium — required canonical-purpose evidence is absent.** `test/backend/test_enrolled_route_bounds.ml:247` constructs every field of every ScriptInfo as `Constr 0 []`. These are not the WO's six canonical ScriptInfo values: Minting requires CurrencySymbol bytes; Spending requires TxOutRef and Maybe Datum; Certifying and Proposing start with an integer; the remaining fields must use their ledger Data encodings. The emitted UPLC matrix proves only outer tag/arity discrimination against opaque or malformed inner payloads.
2. **Medium — the requested RED boundary does not prove all enumerated gaps.** At `1e5004139`, `src/backend/enrolled_sc_fragment.ml` already installs the S8/O8/I64/P64 value and `purpose_shapes`. The profile and catalogue tests pass at RED; all 15 reproduced failures concern only weakened/unbounded walks. Thus RED does not prove WO RED items 1 and 4, and it provides no failing catalogue mutation control.
3. **Low — exact diff check fails.** `git diff --check a83b82a0c..fd5a022aa` exits 2 for new blank lines at EOF in `src/backend/enrolled_sc_fragment.ml:60` and `.mli:188`. This contradicts the handoff and misses an explicit acceptance item.
4. **Low — boundary cases are not run through one compiled artifact per walk.** `test/backend/test_enrolled_route_bounds.ml:142-147` recompiles inside each OUnit case. Inputs are not baked into compilation and all runs do execute UPLC, but the WO explicitly requests N, N+1-late, and over-bound-tail against the same emitted artifact.

## Verified evidence

- Focused head gate in detached disposable clone: direct `timeout --kill-after=20s 600s make test-enrolled-route-bounds-substrate` exited 0; 62/62 UPLC cases passed; installed bytecode/native clients and both private-profile negatives passed. The equivalent Nix wrapper was blocked before build by the sandbox's Nix fetcher-lock permissions.
- Exact RED in a separate detached clone: the same bounded Make target at `1e5004139` exited 2 as expected, with 34 cases, 15 failures, 0 errors.
- Independent `dune build @install` at base and head exited 0. Backend CMI/MLI inventory was 39 at base and 41 at head; the exact delta is `cabol_backend__Enrolled_sc_fragment.cmi` plus `enrolled_sc_fragment.mli`.
- The only source-interface changes are the new explicit `enrolled_sc_fragment.mli` and the additive `Residual_sc_fragment.signer_present_with_max`; no changed implementation has an inferred public interface. The focused installed source clients confirm old and new APIs in bytecode and native modes.
- Code inspection plus executable controls confirms complete-list preflight/continuation for signer and threshold, full output/input/policy walks, strict profile threading across all twelve facade overloads, FC05 signer-only noninterference, and genuine old-unbounded mutants that accept the same over-bound contexts.
- Catalogue values are correct: kernel `script_info_tag` yields 0,1,2,3,4,5 for Minting, Spending, Rewarding, Certifying, Voting, Proposing; `Ledger_v3.script_info` arities are 1,2,1,2,1,2 and share the same `Plutus_v3`/Layout tags.
- ACL scope is exact and the candidate worktree remained clean.

## Verdict

**REQUEST CHANGES** for exact head `fd5a022aa20eb0d6b8431f7ba6dffc3faa216309`.
