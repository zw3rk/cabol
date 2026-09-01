# D1→D2→D3 live composition R1 cleared review

**Review date:** 2026-09-01  
**Reviewer:** cleared GPT-5.6-sol xhigh context  
**Base:** `6f9d791bf376a8e8c1132f38be6608132a03c7a3`  
**Head:** `5646594793c4a5ccbb9f59977d0bc0b52ef01572`  
**Verdict:** **REQUEST CHANGES**

The response below is preserved verbatim.

---

REQUEST CHANGES

Base: `6f9d791bf376a8e8c1132f38be6608132a03c7a3`  
Head: `5646594793c4a5ccbb9f59977d0bc0b52ef01572`

Findings:

1. **High — Executed compiler binaries are not bound to the checked integration commit.**  
   [test_live_d123_composition.ml:44](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:44), [test_live_d123_composition.ml:1157](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:1157), and [test_live_d123_composition.ml:1317](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:1317) check only sibling-worktree HEAD,
   ancestry, and `git status`. The test then executes ignored
   `_build/install` files. It never runs `dune build @install` in the
   integration worktree or hashes the executables against a fixed build
   receipt. The candidate Make target builds the candidate’s own install tree,
   not the integration tree.

   Current evidence proves the gap:

   - Checked integration HEAD:
     `b2ef07206c58a6502f8a5af3e7de6a3ab31196fe`, committed at 16:30.
   - Executable mtimes: PasCard/Karda 12:53, CardaLog 13:20, AdaBasic 15:34.
   - `_build/` is ignored by Git.
   - The integration HEAD includes later FE and source-map changes.

   A stale or modified ignored binary therefore passes the “clean integration”
   provenance gate.

2. **High — The candidate deliberately bypasses the census source-byte authority.**  
   [test_live_d123_composition.ml:244](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:244) loads the sibling census with
   `refresh_source_identity:true`. [l4_public_route_runner.ml:183](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/l4_public_route_runner.ml:183) then skips
   the declared length and SHA-256 checks at lines 217–223.

   A direct comparison found 7 mismatches among the 153 source rows. All seven
   migrated AdaBasic sources differ from the census:

   - `source-041`, FC01 claim
   - `source-042`, FC01 port
   - `source-043`, FC01 refund
   - `source-054`, FC02
   - `source-059`, FC03
   - `source-064`, FC04
   - `source-092`, FC07

   The provenance check pins only old ancestor `d17cb55fd`, while the bytes
   come from mutable descendant HEAD `f79f5785c`. Thus these are not the exact
   census-owned source bytes.

3. **High — There is no clean-checkout/archive identity proof.**  
   [test_live_d123_composition.ml:489](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:489) runs two temporary workspaces on one
   machine using the same in-memory source table and the same sibling binaries.
   Generation A uses `jobs=1`; generation B uses `jobs=8`. This proves a useful
   same-environment serial/parallel comparison, but no code creates or executes
   from a clean archive or checkout. The hard-coded absolute sibling paths
   make the test non-self-contained. No changed file contains an
   archive/checkout gate.

4. **High — Exact vector-byte authority is not enforced by the live composition seam.**  
   [family_frozen_data.ml:84](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/family_frozen_data.ml:84) parses `input_sha256` but never checks it against
   the retained input. [test_live_d123_composition.ml:205](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:205) selects cases by ID
   without checking their policy, variant, or digest. R3 then seals
   caller-supplied input/context bytes.

   The existing mutant explicitly accepts a changed retained input and only
   checks that the root changes ([test_live_d123_composition.ml:821](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:821)). There is
   no context-byte mutant. This does not meet FL-W-1-03’s requirement that
   changed retained bytes fail the canonical R3/R5 join. It allows two
   same-verdict vector payloads to be relabeled while still sealing.

5. **Medium — The live D3 route accepts the wrong invalid-process exit.**  
   [live_d123_composition_seam.ml:712](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/live_d123_composition_seam.ml:712) accepts any nonzero exit classified as
   `Evidence_error`, although the enrolled protocol requires exact exit `2`.
   The focused canonical diagnostic sample checks exit 2, but the all-40
   composition does not.

6. **Medium — The all-40 R5 result is discarded rather than retained as fixed evidence.**  
   At [test_live_d123_composition.ml:568](/Users/angerman/Projects/zw3rk/cabol-postl4-d123-r1/test/family/test_live_d123_composition.ml:568), `R5.seal` success becomes
   `Ok _ -> ()`. All publication directories are temporary and deleted. The
   handoff therefore records only counts, not the 40 publication and
   reproducibility roots required for later audit.

Positive findings:

- The focused route executes real PluC and derives `actual` independently
  before joining expected outcomes.
- It observed 568 unique-per-route vectors in each generation and rejected an
  outcome mutant.
- R2/R3/R4 and D3 publication are genuinely composed for each temporary run.
- The candidate changes only controller-owned private test files.
- No public `.mli`, installed package, or source API changes exist between base
  and head.
- Worktree status is clean.
- `git diff --check` passes.
- No new attribution trailers exist.
- No remote branch contains the candidate head; no push is visible.

Gates run:

- `nix develop -c timeout 1200 make test-live-d123-composition` — PASS, 22/22
  in 31.70 seconds; `40/40`, `80` cases per generation, `568` vectors per
  generation, zero reported mismatches.
- `make test-family-frozen-data` — PASS, 3/3.
- `make test-family-l4-route-runner` — PASS, 12/12.
- Receipt R3 — PASS, 17/17.
- Receipt R4 — PASS, 13/13.
- Receipt R5 — PASS, 6/6.
- D3-input executable — PASS, 10/10.
- The installed receipt API boundary then failed because
  `dllcabol_common_stubs.so` was unavailable in the one-shot Nix shell.
  Candidate production sources did not change, so this is not a
  candidate-specific API regression.

Base comparison: the base target was intentionally RED and ended with
unconditional `unexpected full pass; keep this RED`. The candidate makes it
green by switching to external sibling sources and binaries, but the
provenance, archive, and retained-byte gaps above prevent accepting that green
result as fixed exact-route evidence.
