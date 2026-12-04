# Enrolled bounds substrate handoff — 2026-09-08

Candidate: `fd5a022aa20eb0d6b8431f7ba6dffc3faa216309`.
Base: `a83b82a0c`. RED: `1e5004139`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-postl4-bounds-substrate-r1`.
Authority: `lode/language-family/m8/WO-POSTL4-ENROLLED-BOUNDS-PURPOSE-SUBSTRATE.md`, approved RB-01.
Status: implementation and required gates pass; independent cleared review pending.
Do not compose or dispatch frontend GREENs until that review approves the exact head.

## Change and boundary

Adds installed `Cabol_backend.Enrolled_sc_fragment` with a private immutable S8/O8/I64/P64 profile and twelve required-profile strict constructors. Existing compatibility constructors remain unchanged. Adds the constant-key `Residual_sc_fragment.signer_present_with_max`, delegating the existing complete-list bound generator. Purpose catalogue uses the existing kernel purpose/tag mapping (the same Plutus_v3 tags re-exported through Layout) and Ledger_v3 field descriptors for arities; no new decoder.

Nine changed paths: Makefile; scripts/test/family/test_enrolled_route_bounds_api.sh; src/backend/{dune,enrolled_sc_fragment.ml,enrolled_sc_fragment.mli,residual_sc_fragment.ml,residual_sc_fragment.mli}; test/backend/{dune,test_enrolled_route_bounds.ml}. No frontend, example, published artifact, canonical vector, or cell evidence changes. Worktree clean; git diff --check passes.

No changed inferred public interface: both changed/new implementation units have explicit interfaces. Exact interface delta is available with:
`git diff a83b82a0c..fd5a022aa -- src/backend/residual_sc_fragment.mli src/backend/enrolled_sc_fragment.mli`.
The sole existing interface change is additive `signer_present_with_max`; all existing signatures stay unchanged. Installed candidate inventory has 41 CMI/MLI files; expected base-to-head inventory delta is exactly `cabol_backend__Enrolled_sc_fragment.cmi` plus `enrolled_sc_fragment.mli`. The reviewer must independently verify the actual base inventory. Saved candidate inventory and exact interface diff are under `/private/tmp/cabol-completion-20260908/bounds-installed-inventory.txt` and `bounds-interface.diff`.

## Verification

RED command at 1e5004139:
`nix develop -c bash scripts/run_lake_timeout.sh 900 -- make test-enrolled-route-bounds-substrate`.
Result: 34 cases; 15 expected assertion failures and no errors (10 over-bound cases and 5 executable mutation controls). The initial facade deliberately called the old unbounded helpers. GREEN did not alter those assertions. The RED raw output was returned through the interactive tool; independent reproduction remains requested.

GREEN command:
`timeout --kill-after=30s 1200s nix develop /Users/angerman/Projects/zw3rk/cabol -c make test-enrolled-route-bounds-substrate test-backend test-kernel`.
Exit 0. Focused 62/62; installed unchanged-source/new-source bytecode and native clients pass; forged/update private-profile clients fail for the expected private-type reason. Backend and kernel pass.
Log: `/private/tmp/cabol-completion-20260908/bounds-green-gates.log`.

Compatibility command:
`timeout --kill-after=30s 1800s nix develop /Users/angerman/Projects/zw3rk/cabol -c make -k test-common-findlib-link test-family-l4-route-runner test-family-l4-public-compile test-family-portfolio test-family-native-identity`.
Exit 0. Clean-copy installed bytecode/native link and mutated-META negative pass; route runner 12/12; four installed public profiles pass; portfolio 27/27; native identity 4/4. All four portfolio gates are unchanged-artifact baseline checks.
Log: `/private/tmp/cabol-completion-20260908/bounds-compat-gates.log`.
Both commands run with cwd equal to the candidate worktree; the explicit controller flake supplies the same Nix shell.

Runtime assertions execute emitted UPLC and classify unsupported/non-unit evaluator results as errors, not validator rejection. Five walks each cover N-late success, N+1-late rejection, early success followed by an over-bound tail, and N no-match rejection. Executable controls show old unbounded artifacts accept the same over-bound contexts. Seven additional overload combinations cover bound source operands and decoded contexts. Signer-only Cancel with nine unread outputs accepts. Purpose tests cover all six tags/outer arities, the six-by-six wrong-purpose matrix, and short/long fields. Inner payloads in these purpose-only tests are opaque placeholders; they do not establish full typed governance-payload validation.

## R2 evidence repair

Candidate `4099a380d` supersedes R1 `fd5a022aa`. The R1 cleared review is preserved verbatim in `BOUNDS-SUBSTRATE-R1-CLEARED-REQUEST-CHANGES-2026-09-08.md`.

Production behavior is unchanged. Removed the two trailing EOF blank lines. Boundary tests now compile one artifact inside each walk/overload matrix and execute all four existing conditions against it. This groups the same assertions into 28 tests instead of 62 and adds two emitted-gate catalogue mutation controls.

Purpose fields now use canonical CurrencySymbol bytes, V3 TxOutRef/Nothing datum, PubKeyCredential, TxCertPoolRetire, StakePoolVoter, and an InfoAction ProposalProcedure, including integer index/deposit/epoch fields. Encodings were checked against the primary [Plutus V3 Contexts declarations and indexed instances](https://plutus.cardano.intersectmbo.org/haddock/master/plutus-ledger-api/src/PlutusLedgerApi.V3.Contexts.html).

`timeout --kill-after=10s 600s make test-enrolled-route-bounds-substrate` passes 28/28 plus installed bytecode/native clients and forged/update negatives. Log: `/private/tmp/cabol-completion-20260908/bounds-r2-focused.log`. This uses the already provisioned Nix OCaml 5.3.0/Dune 3.18.2 environment. Exact base-to-head `git diff --check a83b82a0c` passes.

Supplemental pre-change API RED:
`timeout --kill-after=10s 120s bash scripts/test/family/test_enrolled_route_bounds_api.sh /private/tmp/cabol-completion-20260908/bounds-base.ERupCr/repo/_build/install/default/lib`.
This same source-client gate exits 2 at the independently built exact `a83b82a0c` prefix because `Cabol_backend.Enrolled_sc_fragment` is absent. The head prefix passes. The explicit prefix is test-only and never changes the product profile. Log: `/private/tmp/cabol-completion-20260908/bounds-base-api-red.log`. The first historical RED commit did already contain the profile/catalogue scaffold; that sequencing error is not rewritten or concealed. The additional base run supplies the missing before-change API evidence, alongside the independently reproduced 15 dynamic RED failures.

All R1 broader gates remain valid for unchanged production code; R2 reran the modified focused suite and API checks. A new cleared exact-head review is pending.

