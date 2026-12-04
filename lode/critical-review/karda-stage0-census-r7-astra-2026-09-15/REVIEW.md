# Karda Stage 0 census R7 — Astra review

**REQUEST CHANGES.** R7 reproduces, but its census and provenance remain unsound.

All source spans below refer to pinned commit `e6827f7ef3aca40b685f08f7de10c36af280540e`.

1. **The census counts diagnostics, labels, patterns, and host code as programs.**

   - `test/karda/clients/ox_fl_w2_compile_located_client.ml:37–43`: `legacy_narrow` and `legacy_sa` are expected diagnostic messages. Both become concrete program definitions.
   - `test/karda/test_fc01_live.ml:578–591`: pattern wildcards become call instances consuming the later operation label `"require"`.
   - Of 1,353 instances, **700 have callee `_`, 269 `path`, and 135 `source`**.
   - `test_installed_source_truth_client.ml:70`’s 7,085-byte OCaml client is itself counted as a Karda program.
   - Generator `/tmp/build_karda_r7.py:184–185,249–271,309–348` uses marker text and broadly collected identifiers, without OCaml binding or argument semantics.

2. **Source bytes and consumer mappings are still wrong.**

   - `test_karda.ml:5330,5341`: the two MODE concatenations are both recorded as bare `legs`, omitting their distinct directives.
   - `test_karda.ml:5370` compiles local `src` from 5365–5368. R7 instead records the earlier `commented` source. Assertion-message references at 5371/5374 still contaminate provenance.
   - `compile_located_client.ml:47` consumes `""`; line 52 consumes `"TABLE t\n"`. Both are recorded as consuming the `legacy_narrow` diagnostic.
   - Its `Narrowing.split` and `Script_argument.split` inputs at 56 and 67 lack their actual consumer edges; no corresponding open dependencies are recorded.
   - Installed-client `narrowing_bad` and `script_argument_bad`, defined at outer lines 187–192 and 218–225, become **470-byte and 535-byte** programs containing subsequent diagnostics. Generator lines 419–424 concatenate every literal in an oversized binding body. Two `expected_prefix` diagnostics and the `includes` function also become programs.

3. **Classifications are not assertion-derived.**

   Generator lines 242–247 infer purpose and disposition from source substrings; line 377 derives outcomes from that disposition.

   - GEN3 `well_typed_unsupported` and `unknown_paid_rhs` remain `supported-positive` with `runtime-vectors-consumed`, although lines 193–216 require source refusal.
   - GEN5 mixed spending/mint, tautology, and cyclic helpers also receive positive runtime outcomes despite their refusal tests.
   - GEN10 tautology at 413 is similarly positive. The prefixed source at 421–422 remains unreconstructed.
   - Every assertion in a top-level lexical block is attached to each selected instance. For example, the MODE calls at 5330, 5341, and 5351 each inherit all three outcomes, rather than their own artifact assertion.
   - GEN5 wrapper instances at 183, 190, and 197 have **empty assertions**; the wrapper’s actual compiler and runtime assertions at 172–178 are not propagated.

4. **Dependencies and the 219 “exact opens” are not reliable.**

   - Karda `Surface.compile_auto` resolves to **`src/cardalog/surface.ml`**, including `compile_located_client.ml:23,47,52`.
   - Karda `Syntax.parse` likewise resolves to CardaLog. Generator lines 380–389 resolve modules through a global filename-stem map, ignoring library and alias scope.
   - Open source dependencies include **Dune comments** at `test/karda/dune:208,341,367` and unapplied API signature references such as `ox_fl_w2_api_compat_client.ml:53`.
   - Existing ledger rows still retain `embedded_inventory_status=not-applicable` for GEN3, GEN5, GEN10, and GEN11 alongside the new program links.

5. **Eleven coherent false-evidence mutations passed validation.**

   Each mutation had a correctly recomputed internal artifact hash. Accepted mutations were:

   - fabricated file-source bytes and matching hashes;
   - fabricated definition bytes with all associated programs updated;
   - an invented nested-client callee;
   - an invented assertion at unrelated valid line 1;
   - removal of every definition, replacing references with fabricated literal proofs;
   - false GEN11 purpose;
   - false positive-to-source-refusal classification;
   - removal of all consumers and assertion links;
   - removal of all instances and related links;
   - removal of every open dependency;
   - replacing all 206 ledger rows with copies of one row.

   A twelfth probe using a nonexistent dependency path was correctly rejected.

   Reproduction, bounded to 120 seconds:

   ```text
   python3 /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/karda-r7-acceptance.j5z2x5yu/validator-probes.py
   ```

   Exit **0**. Results and script are retained in that directory as `mutation-results.json`, `validator-probes.log`, and `validator-probes.py`.

Verified improvements and limits:

- GEN3 and GEN5 source definitions are now present. The three GEN10 unknown-purpose byte strings are present, though their instances incorrectly use callee `_`.
- GEN7 now contains the correct 64-character authority transaction ID. GEN11 `named_locked_source` now correctly has parameter `digest` and symbolic status. GEN11’s `Family_policy.recognise` dependencies are present.
- All **206 physical host files match pinned Git byte-for-byte**.
- A fresh `git archive` of the pinned commit, followed by the generator under a 120-second subprocess timeout, reproduced the candidate **exactly with the supplied ledger**.
- That ledger is not the pinned ledger: supplied SHA `8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`, versus pinned SHA `4d296068294f333e93eb7975d418cde8033c35766428648625732c405be003d7`. The pinned ledger has **127 Karda rows**, not 206. Thus reproduction still depends on separately supplied ledger state.
- `timeout 60 python3 /tmp/validate_karda_r7.py --source-root /tmp/karda-r7-src.SfL5f5` exited **0**.
- Candidate file SHA matches `fee769535d9c8f5eadc27ce18376512a50e9bb8692f0bf504f38808684e0ceaa`. Internal SHA matches `20064cb828a50a2d752a05c2058c6c2155709fba522b6aec0e7643d8f3eb5636`; it hashes canonical JSON with `artifact_sha256` replaced by `"pending"`, **not the final file bytes**.
- No repository or candidate files were edited. Existing migration-ledger dirt remains unchanged. No heavyweight builds ran.

The correction needs OCaml-aware expression and argument flow, scoped module resolution, assertion-specific outcomes, and validation against pinned source evidence. Additional mandatory-name checks cannot establish census closure.
