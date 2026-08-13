# Cleared-context Sol xhigh review: S-02 dependent fixture architecture

## Verdict

**FAIL** — the backend source candidate remains sound, but the fixture
work-order stack does not fully close S-02.

## Findings

1. **Blocking: CardaLog FC05 lacks retained-artifact malformed `ScriptInfo`
   coverage.**

   - The goal requires FC01/FC03/FC05 coverage in
     `lode/language-family/GOAL-FOUR-LANGUAGE-PUBLIC-SAMPLE-PARITY-REMEDIATION-2026-08-13.md:216`.
   - The CardaLog work order limits strict controls to FC01, bounded-auth, and
     FC03 at `WO-CARDALOG-S02-CANONICAL-FIXTURES.md:106`.
   - FC05 already has a canonical positive builder at
     `test/cardalog/test_fc05_dispatch_live.ml:795`, but its mutation matrix at
     lines 809–936 does not mutate field 2.
   - Minimal correction: use the already-authorized `test_tooling_cli.ml`. Its
     direct FC05 retained artifact is built at lines 170–185 and its canonical
     context at lines 129–134. Add the five strict field-2 mutations there.
     This avoids expanding the ACL or touching the frozen FC05 baseline.

2. **Blocking for the “no business drift” claim: strict outcome
   classification is not clearly required for all migrated business
   matrices.**

   Current negative matrices can treat `Unsupported` or non-unit `Success` as
   ordinary rejection:

   - CardaLog FC01: `test/cardalog/test_fc01_live.ml:478`
   - CardaLog FC03: `test/cardalog/test_fc03_live.ml:502`
   - CardaLog tooling: `test/cardalog/test_tooling_cli.ml:152`
   - Karda FC01: `test/karda/test_fc01_live.ml:330`
   - Karda aggregate FC01/FC05: `test/karda/test_karda.ml:7082`, `:7319`
   - Karda CLI FC05: `test/karda/test_k1f_fc05_cli.ml:751`

   The strict-classification text in both work orders is under the
   malformed-control section, so an implementation could apply it only to the
   new five-shape table. Minimal correction: explicitly require `Success Unit`
   for every expected accept and actual `Failure` for every expected rejection
   in each edited S-02 business matrix and wrapper-agreement check. Karda FC03
   and FC05 already show the correct pattern.

3. **Gate defect in both work orders.**

   - CardaLog line 182 and Karda line 194 run plain `git diff --check`. After
     committing, that does not inspect the committed candidate.
   - Replace it with
     `git diff --check 9ca7a04bceafcc44958b984d5ae3274dd6ae82db..HEAD`.
   - Add `git status --short` and reject all tracked dirt. The manager-owned
     untracked `.glm-wo/` remains allowed.

4. **Final acceptance needs an explicit controller stop.** The work orders
   mention the combined green stack but do not enumerate its final
   four-language verification. Do not claim S-02 complete until the source
   candidate, both fixture migrations, controller family-native migration,
   and separate baseline migrations are stacked and the backend, all four FE
   suites/examples, family portfolio/native identity, PluC, and parity
   audit/self-test/generated-view gates pass. Completeness remains the
   expected 0/16 nonzero probe.

## What is already correct

- The stale-builder ACL census is otherwise exact and minimal: five CardaLog
  occurrences in four authorized files and eight Karda occurrences in six
  authorized files.
- Karda includes FC01/FC03/FC05 malformed coverage.
- Malformed controls do belong in FE retained-artifact tests. Backend coverage
  alone does not prove that each FE-produced artifact uses the shared gate.
- Semantic fixture migration and baseline migration are correctly separated.
- The staged backend gate is correctly ordered and fail-closed, and
  `git diff --check 95505dcf9..9ca7a04bc` is clean.

## Review boundary

The reviewer was read-only and made no candidate edits. This review accepts
neither fixture work order until the corrections above are applied and
rechecked. It does not revise the source candidate's prior
`PASS-SOURCE-CANDIDATE` verdict.
