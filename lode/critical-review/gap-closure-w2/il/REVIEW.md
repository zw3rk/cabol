# I-L lane review — cardalog own-script identity + credential equality (gap-closure W2)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-il-gap01`, branch
`family/il-gap01`, diff range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD`
(three commits: `38fb847b6` implementation, `c98499d6d` digest re-pin,
`943b1bd16` lane report). Reviewed against
`work-orders/COMMON-LAWS.md` and `work-orders/WO-I-L.md`.

## Verdict: ACCEPT

The lane does what the work order asks, additively, inside the ACL, with
real semantic tests and an honest report. Every check I ran independently
reproduced a claim the report makes. Three minor findings below are
recorded for the controller; none is blocking and none indicates hidden
limitations.

## A. Law compliance — PASS

- **ACL**: `git diff --name-only ac04a625e..HEAD` lists exactly
  `src/cardalog/{cardano_relations.ml,cardano_relations.mli,checked.ml,reference_runtime.ml}`,
  `test/cardalog/{dune,test_own_script_identity.ml,test_ox_h11_installed_client.ml}`,
  and `lanes/IL-REPORT.md` — all inside WO-ACL ∪ the report path. No
  ACL-amendments entry exists in the report and none is needed; the
  worktree's WO copy is byte-identical to the integration-branch copy
  (`git show integration/corpus-idiomatic-translation-20260917:...WO-I-L.md | diff -`
  → identical), so there are no mid-lane controller amendments to verify.
- **Locked fixtures** (run myself at lane HEAD): sha256
  `e04afa5e…379e3c` (.cabol), `3a8ae2ce…36196` (.pascard),
  `964b9604…49d9` (.abas), `ad279f33…6153` (.karda), `a806be07…2ff5`
  (.clog) — all five identical to the branch-base blobs (`git show
  ac04a625e:<path> | shasum -a 256`) and to the report's record.
- **Route rejections** (run myself): `cabol parse` → exit 1
  (CABOL-SYNTAX-ERROR 10:36, "Unknown keyword '0'"); `pascard parse` → 1
  (PASC-E2001); `adabasic parse` → 1 (ABAS-E2101); `karda check` → 1
  (unexpected character at 1:1); `cardalog check` → 1
  (CLOG-LC2-E-PARSE 1:33-1:33 invalid character '['). All five match the
  campaign baseline the report records.
- **Untouched surfaces**: empty diff on
  `migration-ledger.json`, `corpus-idiomatic/`, `examples/corpus-idiomatic/`,
  `test/family/locked_fc01/`, `flake.nix`.
- **Commits/push**: three plain commit messages, no attribution trailers
  of any kind (`git log --format='%h %s%n%b'` inspected); branch has no
  upstream tracking (not pushed).

## B. Additive-only — PASS

- Zero grammar/parser changes: the diff touches no syntax or parser
  module; every new form is an exact `pred` declaration plus ordinary
  atoms/goals (the V-L precedent). The one checked-surface change is
  `checked.ml:374-383` adding `"script_hash"` to
  `nominal_accepts_hex_literal` — and `git grep '"script_hash"' ac04a625e
  -- src/` shows the string nominal existed nowhere in `src/` at base, so
  nothing pre-existing could depend on it. Existing signatures are
  unchanged (`expected_signature` at base vs HEAD: only new constructor
  cases added; no positional renumbering).
- **Corpus spot-check** (run myself, worktree copies verified
  sha256-identical to the controller repo): `cardalog check` on
  CU-111 (exit 1, CLOG-LC2-E-PARSE 99:47), CU-108 (1, 83:52), CU-146 (1,
  149:49), CU-116 (1, 121:57), CU-008 (1, 122:57) — each matches its
  unit's VERIFICATION.md recorded exit and diagnostic position exactly.
- Full `test/cardalog` scope green at HEAD (below), i.e. every
  pre-existing cardalog test still passes with the extension in place.

## C. Implementation correctness — PASS

Read the full diff (~1.8k lines). Key verifications:

- **Registry enforcement**: exact signatures/modes/determinism per
  relation (`src/cardalog/cardano_relations.ml:380,381-415`), duplicate
  codes, and the sum-requires-enumeration guards
  `CLOG-E2650`/`CLOG-E2657` at `cardano_relations.ml:622,630` mirroring
  V-L's E2586/E2587 pattern. Double-guarded in the runtime
  (`src/cardalog/reference_runtime.ml:286-289` — the `when reserved`
  guard is redundant with the registry guard, fail-closed in both).
- **Fail-closed**: fixture-without-declaration is a located error
  (CLOG-E2596 at `cardano_relations.ml:1047`, CLOG-E2512); malformed
  fixture payloads reject via the 56-hex width law
  (`script_hash_fixture_value`, `cardano_relations.ml:800-808`); a source
  fact defining the reserved identity rejects (CLOG-E2508, tested at
  `test_own_script_identity.ml:549-563` with span 2:1); declared-but-absent
  context identity yields an empty table and clause failure
  (`test_own_script_identity.ml:535-547`).
- **Bytewise equality**: script-party fixture values canonicalize to the
  decoded 28-byte payload (`script_party_fixture_tuple`,
  `cardano_relations.ml:810-820`; documented
  `cardano_relations.mli:19-21`); `checked.ml:345` `is_hex_digit` accepts
  A-F, so an uppercase-hex quoted literal joins a lowercase fixture —
  tested (`test_own_script_identity.ml:286-300`). Cross-credential type
  clash rejects (CLOG-E2004 test at `:713-730`).
- **No silent fallbacks**: the undeclared-relation planner stubs copy the
  V-L None-case shape byte-for-byte (base `mint_plan` at old :897-906);
  `registry.signatory.declaration.span` is safe because
  `validate_registry` makes `tx_signatory` mandatory (error path at
  current :583-586). Fixture-level CLOG-E2513 errors use the synthetic
  `default_span` — the pre-existing V-L convention (base :724-766) for
  non-source data (finding 2).
- **Computed sums**: det, one solution per ground key, absent assets total
  zero, other scripts' rows excluded — asserted on concrete values
  (2+5=7 vs excluded 9; `test_own_script_identity.ml:451-489`).

## D. Test quality — PASS (run myself)

- `DUNE_CACHE=enabled direnv exec . dune runtest test/cardalog -j 1` →
  **exit 0, zero FAILED/Error lines** (whole language scope, 52 suites
  per the report's count; I verified green, not the count).
- `DUNE_CACHE=enabled direnv exec . dune exec
  test/cardalog/test_own_script_identity.exe` → `Ran: 24 tests in: 0.12
  seconds. / OK`.
- `… dune exec test/cardalog/test_ox_h11_installed_client.exe` → `Ran: 2
  tests in: 2.23 seconds. / OK` — the re-pinned digest
  `1934deea8db46d1dc714bbb40f3077eb`
  (`test/cardalog/test_ox_h11_installed_client.ml:204`) verified
  end-to-end through the test's own install pipeline, and independently:
  `md5 -q src/cardalog/cardano_relations.mli` =
  `1934deea8db46d1dc714bbb40f3077eb`; `checked.mli` md5
  `74ed10e59e8de16679f554f5d0567b4d` equals its untouched pin.
- The 24 tests are concrete-case semantic assertions (values, row counts,
  exclusion, provenance, explain strings), not structural smoke; the
  located-diagnostic tests pin line:col via `assert_span_is`. This meets
  the WO's (a)/(b)/(c) definition of done for every new form.
- I did **not** run the whole-repo suite (out of review scope; the
  controller runs the serialized full suite at merge). The report's five
  pre-existing out-of-ACL failures: I verified the claimed dependency
  isolation for `test/backend`, `test/pascard` (no `cabol.cardalog` in
  their dune libraries) and `blaster_theorem_keywords`
  (`test/dune:471-474` links `cabol_parser cabol.blaster` only); I did
  not re-run those suites.

## Report honesty — PASS

Every report claim I tested reproduced: fixture digests and route exits
(§4), test tails (§3/§8), census numbers (census-stage0.json:
`credential-identity-equality` cardalog=74, TOTAL=391 — exactly §1/§5),
register targets (CLG-15 exists, CLG-19 is the max row so CLG-20 is the
next number), digest re-pin legitimacy (§6.4), and the V-L precedent
claims. The limitations it admits (route lowering still Deferred;
pkh-vs-script-hash canonicalization asymmetry; full-tree pre-existing
failures) are real, scoped, and match what the diff shows. No hidden
limitations found.

## Findings

1. **minor** — The at-script enumerated probes key the script column
   `in` (`cardano_relations.ml:381-415`), so unlike the V-L pubkey probes
   (`payment_key_hash::out`) they cannot enumerate across *all* scripts'
   outputs without a ground credential. This is a deliberate, documented
   design decision (report §2 mode note, §6.2; the Out-freshness law
   CLOG-E2009 forbids the join shape on an Out column, and the WO's
   mission forms are join-shaped). Expressiveness note for the
   controller, not a defect.
2. **minor** — Malformed-fixture diagnostics carry the synthetic
   `<cardano-relations>` 1:1 span (`default_span`,
   `cardano_relations.ml:205-209,800-808`) rather than a source
   position. This is the pre-existing V-L convention for fixture data
   (which has no source span); source-level malformed uses get exact
   positions (CLOG-E2013@4:13 tested). Consistent, not a defect.
3. **minor (observation)** — The only existing-test modification is the
   OX-H11 digest re-pin
   (`test/cardalog/test_ox_h11_installed_client.ml:197-204`): a pinned
   baseline value recomputed because the interface legitimately grew.
   Assertion strength is identical (exact digest equality), the new
   digest matches the actual installed interface (verified above), and it
   is documented in a dedicated commit. Equivalent to mechanical golden
   regeneration; not a weakening.

## Checks run (commands and outcomes)

- `git diff --name-only ac04a625e..HEAD`; `git diff ac04a625e..HEAD --
  <ledger/corpus/locked/flake paths>` → empty.
- `git log --format='--- %h %s%n%b' ac04a625e..HEAD`; `git status -sb`;
  `git branch -vv` → no trailers, no upstream.
- `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
  → five digests, all equal to base blobs and the report record.
- `dune exec {cabol,pascard,adabasic,karda,cardalog} -- {parse,parse,parse,check,check}
  test/family/locked_fc01/…` → exits 1/1/1/1/1 with the recorded
  diagnostics (see §A).
- `dune runtest test/cardalog -j 1` → exit 0, zero failures.
- `dune exec test/cardalog/test_own_script_identity.exe` → 24 tests, OK.
- `dune exec test/cardalog/test_ox_h11_installed_client.exe` → 2 tests, OK.
- `md5 -q src/cardalog/cardano_relations.mli src/cardalog/checked.mli` →
  match the pinned / unchanged digests.
- `cardalog check` on five corpus units (CU-111/108/146/116/008) → exits
  and CLOG-LC2-E-PARSE positions match each VERIFICATION.md.
- `git grep '"script_hash"' ac04a625e -- src/` → no hits (nominal is new).
- `git show integration/…:WO-I-L.md | diff - <worktree WO-I-L.md>` →
  identical (no amendments).
- census-stage0.json parsed: cardalog 74 / TOTAL 391 for
  `credential-identity-equality`.
