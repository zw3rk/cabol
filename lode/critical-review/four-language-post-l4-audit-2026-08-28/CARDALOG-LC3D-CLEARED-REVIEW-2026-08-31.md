# CardaLog L-C3D — cleared GPT-5.6-sol xhigh reviews

## Candidate chain

- Base: `19ad430c7401cc8e687d1e3e3aa0a75d6f2ca409`
- Original RED: `67545500223e8bf063e5b819c5fcd8fa948c9d80`
- Original GREEN: `7f2af620a99f49ac048a6faa2fe368c89c704855`
- Review RED: `8f252af2812ecccc370360f4ad96bb8f9966c1fe`
- Final GREEN/head: `c0fbc12006d9ee26baceb2d86ae342005b15405e`
- Final tree: `d91d0bc470f749ed50d8a21d712275aa16a3236b`
- Integrated commits: `eb46aa784`, `6f053ef3c`, `ce04d4185`, `6750bacf8`

## First cleared review — verbatim

> 1. Blocking: lowering ignores the validated plan-owned signatory bound.
> `bounded_auth_cps.ml:66` passes `Plan.max_signatories`, not
> `plan.bounds.signatories`. Both are currently eight, so tests pass, but this
> violates the repair order's explicit source-of-truth requirement.
>
> 2. Blocking: the semantic oracle remains too weak.
>
>    - `test_bounded_auth.ml:555` accepts `Unsupported`, integer success,
>      Boolean success, and other non-Unit success as valid rejection outcomes.
>    - `test_bounded_auth.ml:665` does not prove the required mutation control.
>      Replacing `authorized_from_eval` with `E.is_unit_success` preserves every
>      assertion there.
>    - `test_bounded_auth.ml:503` maps every reference analysis/execution error
>      and missing relation to `false`. Thus the ninth-signer reference
>      assertion passes for unrelated failures too.
>
> 3. Blocking: RED does not independently expose both defects. Both boundaries
> are in one OUnit case. The nine-derived-row assertion at lines 801–803 fails
> first, so the ninth-runtime-signer assertion at lines 826–839 never runs.
> Exact RED reproduction ran 13 cases with one failure at
> `duplicate-bound-and-runtime-policy`. The order required two failing boundary
> tests.
>
> 4. The `CLOG-E2615` regression assertion checks only the code. It does not
> assert the structural rule-head span or stable message. An independent public
> `check` probe confirms the current product behavior is correct:
>
>    - RED: `CLOG-E2511`, `1:1-1:52`, signatory fixture index 8 exceeds bound 8.
>    - HEAD: `CLOG-E2615`, `14:1-14:20`, rule head, “exceeded at row 9 (bound
>      8)”.
>
> Other evidence:
>
> - Chain is exact: base `19ad430c7` → RED `675455002` → GREEN/head
>   `7f2af620a`.
> - Trees: `55ab785c…` → `1bc4f3a6…` → `b683b033…`.
> - ACL is exact: RED changes only `test/cardalog/test_bounded_auth.ml`; GREEN
>   changes only the two allowed production files.
> - Focused build and tests: 13/13 passed.
> - Full CardaLog: all 568 displayed cases passed.
> - Examples: 5/5 passed.
> - Native identity: 4/4 passed.
> - Portfolio: 27/27 passed.
> - `dune build @install`: passed.
> - Installed `cardalog` compiled `bounded_auth.clog`; output was 61,029 bytes.
> - Public API is unchanged: all 24 CardaLog `.mli` tree entries match base,
>   SHA-256
>   `ed3f6bd7890a628ff11b7df8c3ed401c06f834fb51702c3e3a424d13cddf03a4`.
> - The installed four-language public compile gate fails at the unchanged
>   PasCard `--source` baseline on both RED/base-production and HEAD.
> - `git diff --check`: passed.
> - Trailer scan: clean.
> - Worktree: clean.
>
> REJECT

## Final cleared review — verbatim

> Findings:
>
> - No blocking findings.
> - Evidence count correction: the final full CardaLog suite is 570/570, not
>   568. The two independently named boundary tests increased the prior total
>   by two.
>
> Verdict: **APPROVE**
>
> Evidence:
>
> - Final implementation validates the candidate before lowering, then uses
>   `Z.to_int plan.bounds.signatories`. Candidate validation rebuilds and
>   compares the complete plan.
> - All policy rejects in admitted matrices require exact
>   `Eval_reference.Failure`; `Unsupported` and non-Unit successes cannot pass.
>   The mutation control proves `is_unit_success` collapses distinct outcomes,
>   while the class assertions preserve the distinction.
> - Reference boundary errors fail every ordinary matrix. Only the named
>   ninth-signatory case accepts `CLOG-E2511`.
> - The derived-bound and runtime-bound tests are separate suite entries.
>   Against the exact base:
>   - nine eligible rows reach synthetic signatory validation and return
>     `CLOG-E2511`, not expected `CLOG-E2615`;
>   - retained lowering has `max_signatories=None`, so nine runtime signers can
>     return Unit instead of expected Failure.
>   Neither failure masks the other.
> - `CLOG-E2615` uses the stable reference-runtime message, exact row 9/bound 8
>   values, and the structurally obtained rule-head span.
> - Nine allow rows with one denied overlap produce exactly eight eligible rows
>   and remain admitted.
> - The complete alpha, layout, six-order, unsafe-negation, duplicate, overlap,
>   bound, determinism, reference/retained, parallel, and independent-mutant
>   matrices are present. No cross-source byte identity acts as a semantic
>   oracle.
> - ACL is exact: only `bounded_auth_plan.ml`, `bounded_auth_cps.ml`, and
>   `test_bounded_auth.ml`. No `.mli` differs from base.
> - Fresh gates:
>   - focused: 15/15;
>   - CardaLog: 570/570;
>   - examples: 5/5;
>   - native identity: 4/4;
>   - portfolio: 27/27;
>   - `dune build @install`: pass;
>   - installed `cardalog` client compile: pass.
> - `git diff --check`: pass. Trailer scan: zero matches. Candidate status:
>   clean.
> - Candidate head/tree: `c0fbc12006d9ee26baceb2d86ae342005b15405e` /
>   `d91d0bc470f749ed50d8a21d712275aa16a3236b`.
> - All four integration patch IDs match their candidate commits exactly. The
>   three resulting file blobs at controller head
>   `c07c7fbba68c5bfb200f55bd9bfc8520121012a5` are identical to candidate head.
> - Controller hygiene remains unchanged: exactly 43 protected source-map
>   modifications and four preserved `_build` directories.
> - The bounded post-merge `timeout 1800 nix develop -c make test` completed
>   with exit 2 only for the established baseline set: receipt R1 4, AdaBasic
>   A4h 1, Karda 17, and PasCard recovery-vault map pin 1. It had no CardaLog
>   failure.
