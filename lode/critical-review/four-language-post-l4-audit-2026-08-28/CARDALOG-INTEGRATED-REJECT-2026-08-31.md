# CardaLog integrated candidate — cleared review rejection

**Reviewed:** 2026-08-31  
**Reviewer:** cleared GPT-5.6-sol xhigh  
**Verdict:** REJECT

## Findings

1. **Critical — the installed CardaLog L4 compile profile is absent.**

   The required command uses `--source`, `--out`, `--compact-out`, `--map`,
   `--fingerprint`, and `--blueprint`
   (`scripts/test/family/test_l4_public_compile_profiles.sh:143`). CardaLog
   accepts only positional `FILE`, `-o`, and `--source-map`
   (`src/cardalog/cardalog_tooling.ml:537`).

   After the AdaBasic repair exposed the CardaLog leg:

   ```text
   timeout 1200 nix develop -c make test-family-l4-public-compile
   exit 2
   cardalog compile: unknown flag "--source"
   L4-PUBLIC-COMPILE: cardalog exact positive argv failed
   ```

   This is broader than an option alias:

   - The CLI publishes only UPLC and an optional map
     (`src/cardalog/cardalog_main.ml:209`).
   - It prints a success stamp, while L4 requires empty success streams.
   - It does not publish compact UPLC, fingerprint, or blueprint.
   - Legacy positional compilation of the enrolled FC00 `always_accept.`
     source also exits 1 with `CLOG-LC2-E-PARSE` and writes no artifact. It
     never reaches the owning Surface route.

   The current two-artifact atomic transaction passes its 2/2 regression, but
   the required five-artifact installed transaction does not exist.

2. **Medium — the lane head is not strictly OX-H11-ACL-clean.**

   `5c02e6762..1fa8fd2d8` changes 26 paths. Twenty-five are under the OX-H11
   ACL `src/cardalog/**` or `test/cardalog/**`;
   `examples/cardalog/shared_signer.clog` is outside that work order. Its
   semantics are correct.

   Controller resolution: this file has separate authority under
   `work-orders/WO-FC03-FC04-CARDALOG-EXACT-BINDINGS.md`. The work order is
   cleared for conditional dispatch and explicitly includes
   `examples/cardalog/**`. The user has now also approved all outstanding
   protected changes. This finding does not require a source rollback.

## Verdict

**REJECT** the completed integrated CardaLog candidate because its required
installed public route fails.

The OX-H11 semantic implementation itself is acceptable. The reviewer found
no further blocker in its cumulative six-review checklist.

## Reviewed identity

- Merge base: `5c02e6762f944010d420377ef50529bba91a3714`
- Lane head: `1fa8fd2d8d87f442fb2bbb2dc2271f9bd814d317`
- Integration merge: `2e612af4bbaa4e150d1eff184cc3e67f9fcd2170`
- Integration parents: `1fa8fd2d8...` and `cc75804b5...`
- Ancestry and merge-base checks passed.

## Accepted evidence

- Focused H11: exit 0; 60 map/semantic cases, 6 precedence cases, 2
  publication cases.
- Full CardaLog: exit 0; 641 displayed OUnit cases and all five examples.
- Fresh `@install` plus external installed client: exit 0; 1/1.
- CL-01 correctly uses signed-VLQ sign-and-magnitude `-magnitude`.
- CL-02 pins exact identifier spans `7:1-11`, `9:1-7`, and `10:1-13`.
- AB-03 decodes the 56-hex beneficiary into exactly 28 bytes. Exact bytes
  accept; `mallory` and teaching atom `ben` reject.
- The sole merge conflict correctly retains the L-C3D property suite and the
  AB-03 hex regression.
- Maps use one coherent compile, exact source provenance, in-bounds
  coordinates, and identifier spans. The old map-grafting implementation is
  absent.
- Typed diagnostic ownership, strict closed family JSON, inventory guards,
  recursion precedence, and no-artifact failures pass.
- Installed Plan/CPS interfaces match source MLIs. The original three-field
  public error remains compatible.
- All scoped `git diff --check` commands exit 0.
- Prohibited trailer scan finds none.

## External blockers observed by the review

- Portfolio: exit 2, 26/27; Karda disagrees on
  `shared_signer/signed-late-paid`. CardaLog is not that failing leg. The
  controller later fixed Karda in `8268df20f`; current portfolio is 27/27.
- Exact `2e612af4b` native gate had the known stale Karda FC05 datum vector.
  Controller commit `d300124f8` repairs it; current native identity is 4/4.
- AdaBasic was the first `--source` blocker at the integration merge. Its
  later repair exposes the CardaLog blocker above.

## Required remediation

Add the exact installed CardaLog five-artifact public compile profile, silent
success, native structured invalid-source diagnostic, and atomic rollback.
Preserve the legacy route. Rerun the complete CardaLog work order and obtain a
new cleared review; this rejection remains immutable review history.
