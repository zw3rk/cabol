# Lane T-A round-2 review — gap-closure W2 (fix round verified)

Verdict: **ACCEPT** — both round-1 findings are fixed correctly with their
demanded tests, the demanded probes pass byte-identically against base, the
gates are green at the demanded scale, and no new out-of-ACL or weakening
changes landed. One new MINOR report-accuracy finding (N1: two unreproducible
sha256 prefixes in the report's §1a probe table — the underlying byte-identity
claims are true and are re-derived below with the correct digests); it does
not gate the merge, but the controller should correct the two digests when
landing the report (or treat this dossier's values as the record).

- reviewer: GLM-5.3 (gap-closure w2 round-2, fresh context)
- Range: whole lane `ac04a625e..HEAD`; fix round = `fae2b259d..HEAD`
  (4 commits: `fb57531ac` F1, `dfb1cc4c0` F2, `07f64e7e8` pins/report-tests,
  `182136288` report), branch `family/ta-gap01`, worktree
  `/Users/angerman/Projects/zw3rk/cabol-ta-gap01`.
- Controller ruling applied (w2-revise.dwf.ts, T-A entry): F1 fence-leg
  recognition + pin tests for both probe shapes; F2 exact 16-field TxInfo
  shape check.

## Per-finding dispositions

### F1 (round-1 blocking, additive-only breach) — VERIFIED FIXED

Code. `try_compile` now requires at least one fence leg:
`src/adabasic/basic_validity_end_residual.ml:837`
(`when legs <> [] && List.exists is_fence_expression legs`, with
`is_fence_expression` at :782-785 matching only `Validity_ends_before` /
`Validity_ends_at_or_before`). `is_leg_expression` (:772-776) is used only
inside `validity_legs` (:793) — I grepped every caller; `try_compile` is the
single route-adoption site, so there is no other path that can adopt a
signer-only body. `datum_narrow_body` (:801-813) still recognizes both datum
shapes, but only behind the fence requirement — exactly the ruling's fix.

Demanded probe, run by me (not trusted from the report). Scratch checkouts
via `git archive | tar -x` of base `ac04a625e` and HEAD into separate dirs,
identical relative probe filenames, `dune exec adabasic -- compile <p>.abas
-o …` on both sides:

- `signer_only_bare.abas` (bare `WITH DATUM` + signer-only): base **exit 1**
  ↔ HEAD **exit 1**; diagnostic byte-identical on both sides:
  `signer_only_bare.abas:1:1: error: [ABAS-LOWER] [ABAS-CTX-CORE] CONTEXT
  validator body must be WITH … SCRIPT, WITH DATUM, MATCH REDEEMER`
  (the only stderr difference is the direnv banner naming the scratch dir).
- `signer_only.abas` (wrapped, the FC07 shape): base **exit 0** ↔ HEAD
  **exit 0**; artifacts **byte-identical** (`cmp` clean): 82658 bytes,
  sha256 `cec3f032c39182f9ef52fab17b2f6979089aa9638b8302955cc321542d767d68`
  on BOTH sides.
- FC07 `examples/family/contracts/FC07-gift-simple/adabasic/port.abas`:
  base **exit 0** ↔ HEAD **exit 0**; artifacts **byte-identical** (`cmp`
  clean): 63973 bytes, sha256
  `82d5f0f2206cc0deef37f106715f7231e9e3f7ee5d98b31d05a602bb242e12cf` on
  BOTH sides.

Determinism cross-check: the fix worker's surviving base artifact
`/tmp/ta-probe/signer_only.base.uplc` hashes to the same `cec3f032…` as my
fresh base run; artifacts embed no filename/path (grep of the artifacts for
probe names/paths: zero hits), so the byte-identity is a property of the
compilers, not the invocation. The round-1 column of the report's §1a table
(bare → 28637-byte artifact via the over-capturing route) is corroborated by
the surviving round-1-side artifact (`d80d711d…`, 28637 bytes).

Demanded tests, run by me. The suite pins all four shapes
(`test/adabasic/test_ta_validity_end.ml`):
`test_bare_datum_signer_only_rejects_as_base` (ABAS-LOWER envelope + the
CONTEXT parse_nest needle), `test_wrapped_signer_only_keeps_base_route`
(canonical dispatch artifact asserted byte-equal to
`Basic_context_residual.compile_source_for_output`'s own compilation of the
same checked contract, plus accept/reject behavior),
`test_wrapped_keyhash_signer_only_rejects_as_base` (the
`lower_require` non-Name refusal), and
`test_bare_datum_with_fence_is_lane_routed` (the legal base-reject→accept
flip, end-to-end on real Interval Data). All ran green in my forced run
below. The round-1 dossier's demanded relocation of
`test_signer_list_bound_before_membership` to a signer+fence body is done
(:477-482). The two entries removed from `test_check_positive_and_route`
(:257-260) asserted lane-routing of signer-only bodies — the exact
over-capture F1 removes — and are replaced by strictly stronger pins
(byte-identity against the base route's own compilation vs the old
"non-empty artifact" check); this is a mandated correction, not a weakened
assertion.

### F2 (round-1 minor, TxInfo exact shape) — VERIFIED FIXED

`decode_txinfo` now walks the exact 16-field list:
`src/adabasic/basic_validity_end_residual.ml:206-211`
(`exact_list … ~expected:(Layout.TxInfo.treasury_donation + 1)`; kernel
`src/kernel/script_context.ml:110` → `src/common/plutus_v3.ml:36`
`treasury_donation = 15`, so expected = 16 — the ruling's
`exact_list ~expected:16`, sourced the same way as the sibling route's
`validate_exact_list_with_field ~expected:(P.TxInfo.treasury_donation + 1)`).
`exact_list` (:129-145) is a genuine exact-count check: `expected` TailList
steps then a NullList demand, so surplus fields error ("TxInfo has the wrong
field count") and short lists error at the TailList builtin. Pinned by
`test_txinfo_exact_field_count` (17-field and 15-field TxInfo both reject,
16-field sanity accepts) — ran green in my forced run.

### Waived items

None — the T-A ruling demanded fixes for both findings; neither was waived,
neither was silently dropped. Report §6.0 records both dispositions.

## New findings (this round)

### N1 (minor, report accuracy — not merge-gating) — §1a's quoted sha256 prefixes are wrong as quoted

Report §1a (TA-REPORT.md:112-113) quotes the round-2 artifacts as
"`6c6f8ce1…`" (wrapped signer-only) and "`3c105432…`" (FC07). Neither
digest is reproducible by any derivation I ran: the `-o` artifacts are
`cec3f032…` / `82d5f0f2…` (base AND HEAD, byte-identical); the no-trailing-
newline `uplc_text` (82657 chars per the CLI's own summary line) hashes
`7ac31fff…` / `6d16e6aa…`; the 61-byte stdout summary hashes
`bf3b091e…` / `53510cd4…`; the round-1 re-routed artifacts hash
`d80d711d…`; a `--source-map` run leaves the artifact bytes identical;
host mode is N/A for the shape (exit 1); nothing in the fix worker's
surviving `/tmp/ta-probe/` hashes to either prefix. The operative claims in
those table cells — exit codes, **byte-identity to base**, stderr identity —
are TRUE and independently re-derived above, so this is a faulty citation,
not a false behavioral claim, and there is no hidden defect behind it (the
round-1 REJECT-clause target). The controller should correct the two
digests when landing the report, or treat this dossier's verified values as
the record.

## Fix-round diff audit (checklist item 2)

- Paths: `git diff --name-only fae2b259d..HEAD` → exactly
  `lanes/TA-REPORT.md`, `src/adabasic/adabasic_canonical_cli.ml` (comment
  only), `src/adabasic/basic_validity_end_residual.ml`,
  `test/adabasic/test_ta_validity_end.ml` — all inside the WO-T-A ACL
  (`src/adabasic/`, `test/adabasic/`, the report); the round-1 dossier file
  was NOT touched. Whole-lane diff `ac04a625e..HEAD` = 18 files, all
  `src/adabasic/` (15), `test/adabasic/` (2), the report, and the round-1
  dossier commit itself.
- No weakened assertions: test diff is +188/−7; the only removals are the
  two now-invalid `test_check_positive_and_route` entries and the
  signer-only source of the MAX-8 pin (see F1 above) — both mandated by the
  ruling and replaced by stronger pins.
- No attribution trailers: `git log --format=%B fae2b259d..HEAD | grep -iE
  'co-authored-by|generated-by|assisted-by'` → grep exit 1 (no matches).
- Not pushed: `git branch -r --contains HEAD` → empty. `git status --short`
  → clean before my dossier.
- Scope creep: none — every fix-round hunk traces to F1/F2, their pins, or
  the report correction.

## Checks run (commands and output tails)

- Build (COMMON-LAWS scale): `DUNE_CACHE=enabled direnv exec . dune build
  -j 1` → **exit 0**.
- Lane suite, forced: `DUNE_CACHE=enabled direnv exec . dune test --force
  -j 1 test/adabasic` → **exit 0**, tail:
  `Ran: 24 tests in: 0.67 seconds.` / `OK` / `Ran: 12 tests in: 0.25
  seconds.` `OK` / `Ran: 10 tests in: 0.53 seconds.` `OK` — matches report
  §3's "24 cases" exactly (19 round-1 + 5 round-2 test functions).
- Full workspace (report §3's five-suite claim, re-derived):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1` → **exit 1**, exactly
  **5** `FAILED` suites with the same case sets as the report's table:
  `constant_provenance` cases 6,7 (array equal-value / producer-continuation
  controls); `cps_producer_seams` cases 0,1,10,11,12,13;
  `blaster_theorem_keywords` case 2 (`ordinary_names_emit_byte_identically`);
  `threshold-v2` case 15 (v2 size and cost envelopes); `flagship-envelope`
  case 5 (native artifact and sizes — the FC01 re-pin row). No adabasic
  failure anywhere in the log. All five are the pre-existing
  controller-substrate/pascard suites, outside this lane's ACL.
- Fixture pin check (COMMON-LAWS, run and quoted):
  `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,
  pascard,abas,karda,clog}` →
  `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c
  family_vesting_claim.cabol` /
  `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196
  family_vesting_claim.pascard` /
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9
  family_vesting_claim.abas` /
  `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
  family_vesting_claim.karda` /
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5
  family_vesting_claim.clog` — byte-identical to report §4 and to the
  round-1 dossier's recorded digests. The five route commands
  (`cabol parse` / `pascard parse` / `adabasic parse` / `karda check` /
  `cardalog check`) → exits **1, 1, 1, 1, 1** with the recorded baseline
  diagnostics (`PASC-E2001 :2:5`, `ABAS-E2101 :2:1`, karda `line 1, column
  1 … unexpected character`, `CLOG-LC2-E-PARSE :1:33 invalid character '['`,
  cabol columnar `CABOL-SYNTAX-ERROR`), matching report §4's table.
- Ruling-demanded probe (T-A): base-vs-HEAD scratch checkouts — see F1
  above; bare/wrapped signer-only match base **byte-identically** (diagnostic
  bytes; artifact `cmp` clean both probes), FC07 likewise.
- Not run (reported as such): `make test-golden-uplc` / `make
  compile-examples` (the report's "insurance" claim of the single
  pre-existing `always_accept` golden failure is recorded, not re-verified —
  same posture as round 1); per-unit corpus VERIFICATION re-runs (round 1
  did five; no fix-round change touches the parse paths they exercise).

## Report accuracy after the honesty corrections

The round-2 report delivers the honesty correction the ruling demanded:
§1/§1a state the body-shape recognition law and document the round-1
overreach, the fix, and the probe table; §6.0 records both findings as
fixed; §2/§3 carry the F2 exact-shape law and the 24-case suite. Three
quantitative claims re-derived: (1) suite counts 24/12/10 — exact;
(2) the five-suite full-workspace failure table — exact, same five suites
and case sets; (3) §1a probe table — exits and byte-identity TRUE, quoted
sha256 digests wrong (N1). Fixture pins exact. One accuracy blemish (N1),
zero behavioral discrepancies found.
