# WO-H (PasCard frontend lane) — defect-remediation r1 per-WO review

**VERDICT: ACCEPT** (9/9 DEFs fixed and verified against citations at the audit
pin; findings below record commit-organization and edge-case gaps, none
lane-invalidating and none dishonest)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max. Review provider per the user's 2026-09-28 direction
  (fourth substitution, CLAUDE.md) after the Kimi allowance was exhausted;
  packet §2 rule 1 fallback names GLM-5.3 for the per-WO defect-remediation
  reviews. Date 2026-09-28.
- **Work order:** WO-H — PasCard frontend lane, DEF-H-01..H-09 (H-01 implements
  decision D-6; H-07 is the packet-rule-5 sanctioned breaking precedence
  change).
- **Audit pin:** `4bb9e39c4e750112415365345b379ce2a02b9e9f` (packet §1);
  confirmed an ancestor of the range base (`git merge-base --is-ancestor`).
- **Lane:** worktree `/Users/angerman/Projects/zw3rk/cabol-pascard-defect-r1`,
  branch `family/pascard-defect-r1` (worktree HEAD == range tip, clean tree,
  no untracked report files). Diff range `2c8ecd641..698686b0e` — 6 commits,
  all DEF-H-scoped (`git log --oneline` lists only the six pascard DEF commits;
  no foreign commits inside the range — checked, none found). Diff touches only
  `src/pascard/` and `test/pascard/` (within ACL; `git diff --stat` over
  `examples/` and `test/golden/` in the range is empty). All six commits carry
  the configured git identity only; no `Co-authored-by:`/attribution trailers
  (`git log --format='%B' | grep -i co-authored` → no matches).
- **Method:** read-only. Every packet citation re-read at the pin via
  `git show 4bb9e39c…:<path>`; every fix read in the per-commit diffs; every
  regression test read in full in its commit diff and its fail-before mechanism
  assessed by code reading. No builds/tests executed (review constraint; the
  ask forbids dune/make); see "Not checked".

## Per-DEF verification

### DEF-H-01 [HIGH] teaching datum shortcut hardcoded indices — verified-fix+test (implements D-6)
- **Citation at pin:** confirmed on all counts.
  - `v2_teaching_core.ml:704-707` (pin): `Datum_bound_core.compile …
    ~beneficiary:(Some ("beneficiary", 0)) ~deadline:(Some ("deadline", 1))` —
    indices hardcoded; no `records` argument exists at the pin.
  - `v2_teaching_core.ml:486-493` (pin): `exact_datum_shortcut_legs` matches
    legs by field **name** only via case-insensitive `datum_field_eq`.
  - `canonical_v2.ml` (pin): `use_teaching_route` route selection and the
    sibling `record_datum_index`/`record_field_index` (correct resolution used
    by FC05/FC06 routes) both present as cited.
  - `datum_bound_core.ml:168-176` (pin): `specs` built from `(name, index)`
    pairs → `F.with_datum_field ~index` — decode is positional, so a
    reordered/extended record misreads fields exactly as the packet describes.
  - `surface_resolve.ml:771-796` (pin): `find_record_field` checks the field
    exists by name (and unique-record E023) but never validates order/arity for
    the positional compile — name/type-only, as cited.
- **Fix (7b8ece50a):** `compile_legs`/`check_legs` take `?records`;
  `compile_typed`/`check_typed` pass `program.P.records`; new
  `shortcut_datum_indices` resolves both indices from the single declared
  record and returns `Error` otherwise; `Error` → `unsupported_at
  (datum_refusal_span legs)` — a span-carrying (located) refusal. Check and
  compile now consult the same resolution (acceptance criterion "check and
  compile agree" met). This implements the **decided D-6 text** (resolve
  indices from the declared record; refuse with a located diagnostic when no
  unique record matches). Mechanism note: the worker mirrored
  `Canonical_v2.record_field_index` in a local `record_field_index` +
  `shortcut_datum_indices` rather than literally calling
  `Canonical_v2.record_datum_index` (which is `~span`-typed and emits its own
  family-refusal diagnostics) — behaviorally equivalent (unique record + case-
  insensitive field lookup + refusal), recorded as finding 4, not a gap.
- **Honest disclosed exception:** `compile_public_legs` (the host-API bridge
  with no source surface to declare records) still passes no records and keeps
  the fixed (beneficiary,0)/(deadline,1) fixture contract — disclosed in the
  commit message with the reason. Justified: the defect's fail-open/fail-closed
  divergence was about *source-declared* records.
- **Regression test** (`test_purpose_leg_truth.ml` +158, wired into the suite;
  dune gains `zarith` which the test genuinely uses): value-level. Builds a
  spending ScriptContext whose datum Constr carries caller-chosen field layout
  and evaluates the compiled artifacts via the file's `assert_unit`/
  `assert_fail` helpers: swapped-order record accepts the intended shape and
  rejects wrong-beneficiary/before-deadline; 3-field record never reads
  `extra` (500) as the deadline (assert_fail at validity 500 — exactly the
  packet's fail-open trigger) and gates on the real deadline; check/compile
  agree; a `records = []` typed program is refused at both check and compile
  (the D-6 backstop, exercised at the typed layer since the surface E023 would
  fire first on real source — defense in depth, fine).
  **Fail-before:** with the pin's hardcode, the swapped layout reads `I 1000`
  as beneficiary bytes and the bytes field as the deadline, so the accept
  assertion fails; the extra-field accept flips to accept (fail-open) so its
  assert_fail fails. Genuine value-level fail-before.
- "No generated-UPLC change for already-(beneficiary;deadline) layouts" is
  consistent with the diff (identical indices for that layout; no golden files
  in the range).

### DEF-H-02 [MEDIUM] Case definite-assignment — verified-fix+test
- **Citation at pin:** confirmed. `assign.ml:114-151` (pin): `check_arm` folds
  each arm against the **previous arm's output** (`a0` from the accumulator),
  `arms_set` is the last arm's output, final `S.inter arms_set default_set`;
  the `If` case at :53-62 checks both branches from the same incoming
  `assigned` and intersects — the contrast holds. The pin's own comment
  ("result set is the intersection across arms + default") contradicts the
  code, as the packet title says.
- **Fix (b5d696bc7):** each arm checked from the incoming `assigned` (+ that
  arm's pattern binds) via `arm_result`; `fold_arms` folds `S.inter` across
  every arm output, then intersects with the default's — exactly the packet's
  fix, mirroring `If`.
- **Regression test** (`test_pascard.ml`, suite-wired "DEF-H-02 case arm DA
  intersection"): arm 1 assigns `x`, arm 2 requires `x`; asserts
  `Lower.to_cps` fails with a message containing `"definite-assignment"`.
  `lower.ml:815` runs `Assign.check_program` first, and the DA message at
  `assign.ml:41` is `"PasCard definite-assignment: unbound variable …"`.
  **Fail-before:** pre-fix DA passes (arm 2 checked against arm 1's output)
  and the lower backstop fires `"PasCard lower: unbound variable \"x\""`
  (`lower.ml:297,340`) — which does not contain `"definite-assignment"`, so
  the assertion fails before the fix. Discriminating.

### DEF-H-03 [LOW] duplicate-declaration walks stop after first hit — verified-fix+test
- **Citation at pin:** confirmed for all four walks — `duplicate_sets` /
  `duplicate_records` (`surface_resolve.ml:690-722`, pin: the `then add` branch
  falls through without recursing; only the `else` recurses) and
  `duplicate_action_constructors` (:883-892) / `duplicate_arm_labels`
  (:1569-1576) with the same shape.
- **Fix (b5d696bc7):** all four `add` branches now recurse (`duplicate_sets
  seen rest` etc.) — matches the packet fix ("recurse after add").
- **Regression test** (`test_pascard.ml`, "DEF-H-03 duplicate diagnostics
  recurse"): three same-name declarations of each kind (set, record, action
  constructor triple-Claim, case-arm triple-Claim) assert **2** Error
  diagnostics per kind. **Fail-before:** pre-fix each walk reports 1 and stops,
  so every count assertion fails. Discriminating.

### DEF-H-04 [LOW] resolve_tag_patterns misses Ne / left Var / nested scrutinees — verified-fix+test
- **Citation at pin:** confirmed. `parse_checked.ml:35-51` (pin): only
  `Eq (scrut, Var name)` (tag on the right) rewrites, returning `Eq (scrut,
  Int i)` with the scrutinee **un-rewritten**; the generic `Eq (a,b)`/`Ne (a,b)`
  branches recurse but no rule rewrites a bare `Var` tag operand, so
  `if x <> Claim` leaves `Claim` unbound. Exactly as cited.
- **Fix (b5d696bc7):** `Eq` and `Ne` each try a `tag_side` on either operand
  and rewrite the **other** operand recursively (`rw_expr other`), falling back
  to recursive rewrite of both. `Ne` now supported; left-side tag supported.
  Minor message-vs-code note (finding 2): the commit message says "right side
  first, preserving prior precedence" but the match `Some e, _ | None, Some e`
  tries the **left** side first; the difference only shows when *both* operands
  are tags (`Claim = Refund`), which is refused either way (different unbound
  name). Cosmetic.
- **Regression test** (`test_pascard.ml`, "DEF-H-04 tag patterns Ne/left-Var
  symmetric"): parses `if-ne tag Refund` and `if-ne Refund tag` variants via
  the pre-existing `Pascard_legacy_regression.Parse.menhir_of_string`, asserts
  compile artifacts AND host-eval outcomes (`Host_eval.is_reject` for tag=Claim
  vs Refund, `is_accept` for tag=Refund) — value-level, both operand orders.
  **Fail-before:** pre-fix both spellings die at parse/check with
  unbound-variable `Refund`, so the `assert_failure ("… should compile: " ^ m)`
  arms fire. Discriminating.

### DEF-H-05 [LOW] fixture codec Z.to_int without range check — verified-fix+test
- **Citation at pin:** confirmed. `host_codec.ml` (pin, KInt decode branch at
  ~:89): `| U.I z -> Ok (VInt (Z.to_int z))` — no range check.
- **Fix (28301ee82):** `if Z.fits_int z then Ok (VInt (Z.to_int z)) else Error
  "Integer Data is outside the host integer range"` — exactly the packet's fix
  shape.
- **Regression test** (`test_defect_r1_host_codec_int_range` in
  `test_pascard.ml`): `Host_codec.decode` of `U.I 2^64` → `Error`; in-range
  `U.I 1` → `VInt 1`. **Fail-before:** pre-fix `Z.to_int (2^64)` raises
  `Z.Overflow` — an uncaught exception fails the OUnit case. Discriminating.
  Placement caveat: this test body was committed in **b5d696bc7**, the
  H-02/03/04 commit, not in 28301ee82 (finding 1).

### DEF-H-06 [LOW] encode_value stale comment — verified-fix (comment-only; no test needed)
- **Citation at pin:** confirmed. `host_codec.ml:63-65` (pin): comment claims
  "packing small ints as single-byte" while the code packs the decimal-ASCII
  byte string (`Ok (b (string_of_int n))`).
- **Fix (28301ee82):** comment rewritten to state the actual decimal-ASCII
  packing and its decode symmetry. The packet's fix offers "correct the
  comment (or encode as documented)"; the comment route needs no regression
  test — absence honestly justified (no behavior change; the H-05 test in the
  same area pins the decode side).

### DEF-H-07 [LOW] effective_purpose precedence divergence — verified-fix+test (sanctioned breaking)
- **Citations at pin:** confirmed all three. `v2_teaching_core.ml:248-252`
  (pin): program-declared purpose wins. `canonical_v2.ml:1477-1481` (pin):
  `Some p, _ -> p` — program wins. `product_compile.ml:170-177` (pin):
  `match purpose with Some override -> override | None -> …` — the API override
  wins. Divergence real.
- **Fix (8f47195a9):** `product_compile.effective_purpose` now matches
  `prog.purpose` first (`Some declared -> Some declared`), override only when
  the program declares none — source-wins per the packet's fix. The double-
  optional is handled correctly: `?purpose:(purpose option)` means an explicit
  `~purpose:None` reaches the inner match as `Some None` → `None`, and an
  omitted `~purpose` on a purpose-less program still yields `Some Spending`;
  the mli doc change states this and matches the code. **Breaking change**
  recorded in the commit message ("Breaking: … flagged to the controller per
  packet rule 5") — packet rule 5 satisfied; the ask confirms it is sanctioned.
- **Regression test** (`test_defect_r1_effective_purpose_source_wins` in
  `test_pascard.ml`): declared Minting + override Spending → `Some Minting`
  (pre-fix: `Some Spending` → assertion fails); override Certifying on a
  purpose-less program → `Some Certifying`. Discriminating. Placement caveat as
  H-05: the test body lives in b5d696bc7, not in 8f47195a9 (finding 1).
- Blast radius checked: internal callers at `product_compile.ml`
  :339/:359/:407/:425/:836 (host-AST fixture path); no `examples/` or
  `test/golden/` files in the range need regeneration (empty diff there).

### DEF-H-08 [LOW] CLI quirks — verified-fix+test
- **Citations at pin:** confirmed. `pascard_main.ml:491-503` (pin):
  `let signers = ref ["ben"]` and `--tx-signer` appends
  (`signers:=!signers@[k]`) — ben is a permanent signatory. `:663-664` (pin):
  `if List.mem "--source" rest then` — token matched anywhere in argv.
- **Fix (01925a6da):** (1) `signers = ref None`; each `--tx-signer` appends to
  `Option.value !signers ~default:[]`, and the fixture uses
  `Option.value !signers ~default:["ben"]` — the default applies only when no
  `--tx-signer` was given, i.e. replace-on-first, exactly the packet's fix.
  (2) `occurs_at_flag_position "--source" rest` scans token positions with a
  `takes_value` set (`-o --source --out --compact-out --map --fingerprint
  --blueprint`) consuming the following token — routes by flag position.
  Edge note (finding 3): `--blueprint` is value-taking only in the public
  grammar; in the plain grammar (`parse_compile_args`, pascard_main.ml:562) it
  is boolean, so a literal `--source` token directly after a plain-grammar
  `--blueprint` is skipped as its "value" and then errors as an unknown flag on
  the plain route — both routes error, message differs; no miscompile.
- **Regression tests** (`test_threshold_v2.ml`, CLI value-level through the
  built `pascard_main.exe` via pre-existing `cli_result`): (a) `eval` on a
  `SignedBy(ben)` program: default (no flags) exits 0; `--tx-signer alice`
  exits **1** (pre-fix signers=[ben;alice] → exit 0 → assertion fails);
  `--tx-signer ben` exits 0. (b) `compile -o --source FILE` compiles on the
  plain route (exit 0 + output file literally named `--source`; pre-fix
  `List.mem` routed public → unknown-flag error → assertion fails); a full
  public-profile invocation still routes through `--source` (exit 0).
  Discriminating both halves. Minor hygiene (finding 5): the public-profile
  case's `finally` removes only `out`/`map`, leaving `.compact`/`.fp`/`.json`
  temp files behind.

### DEF-H-09 [LOW] Recovery_vault rejects hex PubKeyHash spellings — verified-fix+test
- **Citation at pin:** confirmed. `recovery_vault.ml:68-73` (pin):
  `valid_identifier` requires alpha/`_` first char; `:90-93` (pin):
  `canonical_source` errors unless both beneficiary and custodian pass it —
  digit-led hex (~62% of keyhashes) is refused, and (per the fix's discovery)
  letter-led 56-hex then trips the surface's unquoted-hex refusal
  (`surface_resolve.ml:1266` `refuse_hex_shaped_pkh`, PASC-P5-E005), so no hex
  spelling could build.
- **Fix (698686b0e):** `pkh_source_spelling` checks hex shape first (54-58 hex
  chars — verbatim mirror of the surface's `pkh_hex_shaped` at
  `surface_resolve.ml:615`) and quotes every hex-shaped spelling (the surface's
  canonical keyhash spelling via `decode_quoted_pkh`, `surface_resolve.ml:667`
  with `hex_len:56/byte_len:28` + `normalize_source_keyhash`); non-hex teaching
  labels stay raw; everything else keeps the identifier error. The build
  round-trip now compares via `normalize_pkh` (56-hex → decoded 28 bytes,
  mirroring `Residual_line_dsl.normalize_source_keyhash`, verified at
  `residual_line_dsl.ml:354`), so the re-extracted specialization agrees — this
  replaces the old structural `=` which would have failed on the quoted form.
  This is the packet's "quote/escape the hash in the generated source" option.
  Non-56 hex-shaped strings are quoted and then refused downstream by the
  56-exact quoted-literal decoder — a refusal either way, with a more precise
  message after the fix.
- **Regression test** (`test_ox_e01_e03_e09_route_consolidation.ml` +72,
  suite-wired): digit-led 56-hex beneficiary and letter-led 56-hex custodian;
  asserts the generated source contains `SignedBy("<hex>")`; compiles the
  specialization; evaluates the Claim arm: decoded keyhash signer+payment →
  unit success, the identifier spelling `"beneficiary"` → Failure, Cancel arm
  with decoded custodian → unit success. Value-level through
  `Vault.evaluate`. **Fail-before:** pre-fix `valid_identifier` rejects the
  digit-led beneficiary at `canonical_source`, so the test dies at
  "canonical hex source" immediately. Discriminating.

## not_reproduced / withdrawn items adjudicated

None. The WO report (commit messages; no separate lane-report file exists —
worktree is clean with no untracked files) claims 9/9 fixed with no
NOT-REPRODUCED or withdrawn entries, and I found no DEF whose citation failed
to reproduce at the pin — every citation I checked was real. Nothing to
adjudicate.

## Gate-claim consistency (worker claims vs diff)

- The commits claim regression tests "fail against the pre-fix behavior"
  (H-01, H-02/03/04, H-09) — each verified by reading the pre-fix pin code
  against the assertions (mechanisms above); consistent.
- "No generated-UPLC change" claims (H-01 for legacy layouts, H-02/03/04) are
  consistent with the diffs (diagnostic/rewrite-level changes; no golden or
  examples files touched in the range).
- H-07's breaking-change flag and H-01's public-bridge exception are both
  disclosed in commit messages, matching the diffs.
- **Inconsistency found (finding 1):** the H-05 and H-07 regression tests were
  committed in b5d696bc7 (whose message names only H-02/H-03/H-04), so that
  intermediate commit's tree cannot pass the lane gate (the H-05 test would
  raise `Z.Overflow` against the unfixed `host_codec`; the H-07 test asserts
  source-wins against the unfixed override-wins), and the 28301ee82 / 8f47195a9
  messages' "Regression test: … (test_pascard)" describes tests that live one
  commit earlier. True at lane HEAD, inaccurate at commit granularity; packet
  rule 4 ("one fix or one coherent cluster per commit") is bent. No commit
  message literally claims a per-commit green gate, and packet §4 requires the
  full gate "before handoff" (i.e. at HEAD), so this is a hygiene finding
  rather than a false gate claim — but a fresh lane should not repeat it.

## Findings

1. **Commit organization: H-05/H-07 tests shipped in the H-02/03/04 commit.**
   `git show b5d696bc7 | grep -n test_defect_r1` → lines 210
   (`test_defect_r1_effective_purpose_source_wins`), 227
   (`test_defect_r1_host_codec_int_range`), 411/413 (suite wiring); `git show
   --stat` of 28301ee82 and 8f47195a9 shows src-only diffs. Consequence:
   b5d696bc7's tree is red on its own suite (pre-fix Z.Overflow for H-05;
   override-wins for H-07), and the two fix commits' messages attribute tests
   their diffs do not contain. Tests exist, are genuine, and pass-shape at
   HEAD; record-only finding for the controller's bisect/gate hygiene.
2. **H-04 commit message vs code precedence.** Message says "(right side
   first, preserving prior precedence)"; `parse_checked.ml` (post-fix) tries
   `tag_side a b` — the **left** operand — first in
   `match (tag_side a b, tag_side b a) with Some e, _ | None, Some e -> e`.
   Only the degenerate both-operands-tags case differs and it is refused
   either way; cosmetic inaccuracy in the message, no behavioral gap found.
3. **`occurs_at_flag_position` `takes_value` is over-broad for the plain
   grammar's `--blueprint`** (`pascard_main.ml` post-fix `takes_value` lists
   `--blueprint`; plain-grammar `parse_compile_args` at :562 treats
   `--blueprint` as boolean). A literal `--source` token immediately after a
   plain-grammar `--blueprint` is consumed as its value and then errors as an
   unknown flag on the plain route instead of routing public — both outcomes
   are errors with different messages; the H-08 defect (silent misroute of a
   real `-o` value) remains fixed. Edge case, follow-up scale.
4. **D-6 implemented by mirror, not literal reuse.** `V2_teaching_core` gains
   a local `record_field_index` + `shortcut_datum_indices` mirroring
   `Canonical_v2.record_field_index`/`record_datum_index` instead of calling
   it (which is `~span`-typed and emits family-refusals). Behavior verified
   equivalent: unique record + case-insensitive field lookup + located refusal
   (`unsupported_at (datum_refusal_span legs)`). Decided text implemented in
   substance; noted for the record.
5. **Test hygiene (H-08):** `test_defect_r1_compile_source_flag_position`'s
   public-profile `finally` removes only `out` and `map`, leaving
   `out^.compact`, `out^.fp`, `out^.json` in the temp dir. Harmless leak.

## Checks run (all read-only)

- `git -C …/cabol-pascard-defect-r1 log --oneline 2c8ecd641..698686b0e` — 6
  commits, all DEF-H pascard fixes (no foreign commits in range).
- `git merge-base --is-ancestor 4bb9e39c… 2c8ecd641` — pin is ancestor of the
  range base (citations read at the pin are the audited code).
- `git show 4bb9e39c…:src/pascard/{v2_teaching_core,canonical_v2,datum_bound_core,
  surface_resolve,assign,parse_checked,host_codec,product_compile,pascard_main,
  recovery_vault}.ml` — every packet citation re-read at the pin (line windows
  above); all reproduced.
- `git show <fix-commit> -- <files>` for all six commits — fixes read in full.
- Regression tests read in their commit diffs (test_purpose_leg_truth.ml,
  test_pascard.ml, test_threshold_v2.ml,
  test_ox_e01_e03_e09_route_consolidation.ml, test/pascard/dune) and helper
  existence verified (`assert_unit`/`assert_fail` test_purpose_leg_truth.ml:66/72;
  `contains_substr` test_pascard.ml:23; `assert_artifacts_ok` :54;
  `purpose_printer` :441; `cli_result`/`result_exit_code`/`write_text`/
  `v2_project_root` test_threshold_v2.ml:991/996/969/977;
  `Pascard_legacy_regression` 232 pre-existing references;
  `Fx.Spending{deadline_posix_ms; datum_beneficiary; …}` kernel
  sc_fixture.ml:28/32).
- Mirror-claim verification: `surface_resolve.ml:615` (`pkh_hex_shaped` 54-58
  hex) and `:667` (`decode_quoted_pkh` hex_len 56/byte_len 28);
  `residual_line_dsl.ml:354` (`normalize_source_keyhash` 56-hex→28 bytes).
- DA-message discrimination: `assign.ml:41` ("PasCard definite-assignment: …")
  vs lower backstop `lower.ml:297,340` ("PasCard lower: unbound variable …");
  `lower.ml:815` runs `Assign.check_program` first.
- `git diff --stat 2c8ecd641..698686b0e -- examples/ test/golden/` — empty
  (no golden regeneration claims to check).
- `git log --format='%B' … | grep -i 'co-authored|generated-by|assisted-by'`
  — no attribution trailers; all commits under the configured git identity.
- `git status --short` in the worktree — clean (no untracked lane report; the
  commit messages are the worker's report).
- Blob hashes of all 14 changed files at `698686b0e` recorded in SHA256SUMS
  (`git show 698686b0e:<path> | shasum -a 256`).

## Not checked (review constraints — commands a fresh runner should use)

- **Lane gate execution:** `make test-pascard` and `dune build -j 1` (packet
  WO-H gate) were NOT run — the review constraint forbids dune/make. The
  worker's gate runs are not evidenced by any artifact in the tree I could
  read (no logs committed); I verified only that the tests exist, are wired
  into the suites, use existing helpers/libs (incl. the new `zarith` dep the
  H-01 test needs), and are consistent with the fixes. Exact commands:
  `cd /Users/angerman/Projects/zw3rk/cabol-pascard-defect-r1 && dune build -j 1
  && make test-pascard`.
- **Per-commit gate:** `dune build -j 1` at `b5d696bc7` specifically (finding
  1 predicts red there from the two early-committed tests).
- **Value-level fail-before by execution:** e.g.
  `git stash`-style checkout of the pin + new tests is not possible read-only;
  assessed by code reading only (mechanisms documented per DEF above).
- **pascard eval/compile CLI behavior by execution** (H-08): assessed by
  reading `cmd_eval`/`occurs_at_flag_position`/both arg grammars, not by
  invoking the binary.
