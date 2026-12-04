# CardaLog H12 — cleared GPT-5.6-sol xhigh review

**Reviewer:** fresh `gpt-5.6-sol`, reasoning `xhigh`  
**Mode:** read-only; full host gate access  
**Base:** `79de5230df76b049e699f4a0d5d8141f73c76829`  
**Head:** `46c894cb1d86dff3667525c5ce82761bd04d22a6`  
**Raw response:** `/var/tmp/cabol-sol-review-cardalog-h12-r2/response.md`

The response below is preserved verbatim.

# REQUEST CHANGES

One blocking API-scope issue remains.

[P1] `Relcore` uses an inferred public interface. The head therefore exports `H12L` and nine new `h12_*` implementation helpers from [relcore.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h12-r1/src/cardalog/relcore.ml:1756). It also removes `residual_sc_outputs_list` and `residual_txout_lovelace`, and changes `residual_sc_outputs_sum_body`.

CL-H12-01 approved only adding `?max_outputs:int` to the two exact exported functions. It did not approve these additional exports or API removals. The H11 test currently masks the excess delta by replacing the complete `relcore.ml` interface digest at [test_ox_h11_installed_client.ml](/Users/angerman/Projects/zw3rk/cabol-cardalog-ox-h12-r1/test/cardalog/test_ox_h11_installed_client.ml:202).

Exact handoff:

- Move the H12-only module, constants, and CPS builders into a private module.
- Keep the old inferred helper signatures as fail-closed compatibility stubs, without restoring teaching or unbounded behavior, or obtain explicit approval for their removal.
- Change the API guard to compare against the base interface after normalizing only the two approved `?max_outputs` additions. Do not bless the whole new digest.
- Add an installed-interface assertion that no `H12L` or `h12_*` values are public.

Everything else passed:

- Focused H12 mutants: 7/7.
- Full CardaLog suite: pass.
- Five CardaLog examples: pass.
- `dune build @install`: pass.
- H11 client/API: 2/2; H12 client: 2/2.
- Native identity: 4/4.
- CardaLog L4: 10/10; L4 route runner: 12/12; four installed L4 profiles: pass.
- Portfolio: 27/27.
- Canonical nested Map, empty ADA keys, bag sums, skip/fail policy, exact `3/16/4/2` shapes, Spending/five wrong purposes, full preflight, `N/N+1`, sufficient-prefix tail, no-artifact bounds, and O(1) artifact structure: verified.
- `git diff --check`, ACL, and trailer scan: pass.
- Worktree remains clean at exact head `46c894cb1d86dff3667525c5ce82761bd04d22a6`. No edits, commits, or push were made.
