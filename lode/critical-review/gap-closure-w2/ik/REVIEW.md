# Lane review — I-K (karda own-script identity + credential equality)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)

Worktree `/Users/angerman/Projects/zw3rk/cabol-ik-gap01`, branch
`family/ik-gap01`, diff range `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD`
(4 commits: `5a852d850`, `ebc8f06de`, `86bb290c1`, `76c2974a8`).

## Verdict: ACCEPT

The lane lands the WO-I-K mission with no law violations found: the diff is
confined to the WO ACL (`src/karda/`, `test/karda/`, the report file), the
grammar is untouched (the `` `script `` argument already parsed; typing,
lowering and the refusal set changed additively), every non-`` `script ``
spelling keeps its exact VK semantics (substrate lookup preserved on the
hex-party outputs path, tag-0/`equalsData` walker preserved elsewhere), and
the new surface carries real value-level semantics (CEK-evaluated positive
and boundary cases, fail-closed derivation, typed credential equality),
verified by my own runs. The report is honest: every limitation I found in
the diff is admitted in it, with citations that check out. Findings below
are minor; none blocks merge. The one scope question (finding 1) is a
controller-owned design confirmation, not a defect.

## Findings

1. **Minor (controller confirm at merge).** The letter of WO-I-K design
   constraint 2 — "equality of a context-derived credential against a
   datum-declared credential" as a *standalone* predicate — is not landed;
   the constraint's own parenthetical use cases (role-token /
   "is this output at MY script" policies) are landed and tested
   (`tx[`outputs;`asset_at(`script;cs;tn)]`,
   `tx[`outputs;`asset(`script;tn)]`, party views with typed credential
   equality). Admitted and scoped in the report §6.1
   (`lanes/IK-REPORT.md:239-254`). I verified the grounding: no datum view
   exists anywhere in `src/karda/` (only datum-field signatories needles,
   `src/karda/typed.ml:598-605`, and validity comparisons — no
   credential-value operand surface), and datum-at-script views are lane
   D-K's designed surface (`work-orders/WO-D-K.md:13,15`). Building a
   parallel datum-read surface here would collide with D-K at merge. The
   composition path named by the report (own-credential read = datum
   credential view, post-D-K) needs both halves; note it also presupposes
   a standalone own-credential *read* view, which this lane likewise does
   not ship (the own identity is readable only as a view argument — the
   route has no consumption for a first-class credential value today,
   KRD-12 keeps identity literals unsanctioned). Not hidden: the report's
   §1 and semantics table describe exactly the party/policy-slot surface
   that shipped.
2. **Minor (test robustness).** The located-diagnostic test for the new
   form's error path asserts code + message but does not pin the exact span
   numbers (`test/karda/test_ik_own_script.ml:186-195,463-466`), unlike the
   VK suite's convention (e.g. `test/karda/test_value_views.ml:556-561`
   pins "line 2, column 22-line 2, column 27"). The diagnostic IS located —
   I ran it myself: `karda -- check` on a `` `script ``-in-token-name module
   exits 1 with `KARD-E2701 line 2, column 99-line 2, column 105: a token
   name is data, never the running script's identity…`. The span rides the
   diagnostic machinery by construction; only the pin strength is softer
   than the suite's best practice.
3. **Minor (stale doc).** `src/karda/value_view.mli:2-3` still says views
   type in `Typed` with refusals "KARD-E2700 through KARD-E2705 there" —
   KARD-E2705 is retired by this lane (`src/karda/typed.ml:96-100,156`).
   The .mli was deliberately kept byte-identical (digest baseline,
   report §1) but the sentence is now wrong; a one-line doc fix belongs in
   a later pass (or with the D-K composition that reopens this header).
4. **Minor (behavioral tightening, lawful).** `bind_context` now
   unconditionally destructures ScriptContext field 2
   (`src/karda/value_view.ml:703-713`: `script_info_idx` access wrapping
   the `txinfo_idx` access), so a malformed ScriptContext with fewer than
   three fields now fails closed at the CEK even for predicates with no
   own view, where the VK route only read field 0. Well-formed contexts
   are unaffected (3 fields per `src/common/plutus_v3.ml:10-15`), the VK
   fixtures are 3-field, and no test pinned the laxer behavior — this
   aligns with the fail-closed law, recorded here for completeness.
5. **Note (mission-required test flip, reviewed and justified).** The WO-VK
   pin `vk-script-party` (KARD-E2705 refusal) flipped to check-positive
   (`test/karda/test_value_views.ml:577-586`), and the E2705 diagnostic code
   no longer exists in `typed.ml`. This is a reduction of one assertion in
   an existing test file, so I reviewed it against the "never weaken"
   law: the old assertion pinned the *absence* of exactly the surface this
   WO orders landed; it could not survive the mission. The replacement is
   stronger, not weaker: the flip is cross-pinned in the new suite
   (`test_ik_own_script.ml:467-471` `ik-script-party-checks`), whose
   positive/fail-closed/typed-equality suites carry the semantics the old
   refusal could only approximate. Every other VK pin passes unchanged
   (12/12, run by me). All other test-file changes are pure extensions
   (new suite, dune registration, mechanical digest refresh — md5 of
   `src/karda/typed.mli` = `b6c51f4a12910bd100f7d24706d16df0`, matches the
   refreshed `test/karda/installed_api_baseline.json`).

## Checks run (all in the lane worktree, this session)

- **Diff scope / ACL.** `git diff --stat ac04a625..HEAD`: 9 files —
  `src/karda/{audit_plan.ml,typed.ml,typed.mli,value_view.ml}`,
  `test/karda/{dune,installed_api_baseline.json,test_ik_own_script.ml,test_value_views.ml}`,
  `lanes/IK-REPORT.md`. All inside the WO ACL; no other path touched.
  `git diff … --stat -- test/family/ examples/ corpus-idiomatic/
  lode/language-family/locked-surface-migration-2026-09-14/ flake.nix`
  → 0 lines (ledgers, corpus, locked fixtures, flake untouched).
- **ACL amendments.** Worktree WO copy byte-identical to the integration
  branch copy (`git show integration/corpus-idiomatic-translation-20260917:
  …/work-orders/WO-I-K.md` | diff → identical) — no mid-lane amendment
  exists or is needed; the report carries none and needs none.
- **Fixture pin check (COMMON-LAWS).** `shasum -a 256` of the five locked
  fixtures at HEAD: `e04afa5e…379e3c` (.cabol), `3a8ae2ce…36196` (.pascard),
  `964b9604…f69d9` (.abas), `ad279f33…6153` (.karda), `a806be07…2ff5`
  (.clog) — all five match the report's table and the base commit
  (`git show ac04a625e:…karda | shasum` → same). Route commands, exits and
  diagnostics: cabol parse → 1 `[CABOL-SYNTAX-ERROR] …:10:36`; pascard
  parse → 1 `PASC-E2001 …:2:5`; adabasic parse → 1 `ABAS-E2101 …:2:1`;
  karda check → 1 `karda syntax line 1, column 1-line 1, column 1:
  unexpected character`; cardalog check → 1 `CLOG-LC2-E-PARSE …:1:33-1:33:
  invalid character '['`. Baseline preserved exactly.
- **Additive-only corpus spot-check (5 units, karda).** CU-026, CU-116,
  CU-030, CU-010, CU-037 (`examples/corpus-idiomatic/cardano-2026-08-29/…`,
  read-only): each unit's VERIFICATION.md records `karda -- check` exit 1 /
  `parse-rejected-route-prelock`; re-running in the worktree produced exit
  1 with the identical `karda syntax line 1, column 1-line 1, column 1:
  unexpected character` on all five. No grammar file is in the diff; the
  previously-refused-only spellings are the sanctioned new forms.
- **Build + tests (serialized, per review instructions the language scope
  only — the controller runs the full suite at merge).**
  `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0.
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/karda/` → exit 0.
  `OUNIT_RUNNER=sequential … dune exec test/karda/test_ik_own_script.exe`
  → `Ran: 10 tests in: 0.63 seconds. / OK` (matches report §3).
  `… test/karda/test_value_views.exe` → `Ran: 12 tests in: 0.22 seconds.
  / OK`. The report's full-suite pre-existing-failure claim (10 failures /
  5 suites, pascard/substrate, identical at base) is author-reported; I
  did not re-run the whole-repo suite (out of my review scope) — the
  karda scope it could have hidden failures in is green under my own run.
- **CLI probes of the new forms.** Positive:
  `karda -- check` on `purpose: spending / mine:
  tx[`outputs;`count_at(`script)] / require["x"] mine >= 1` → `ok:`,
  exit 0. Malformed (`` `script `` in the token-name slot) → exit 1,
  `KARD-E2701 line 2, column 99-line 2, column 105: a token name is data,
  never the running script's identity…` (located, fail-closed).
- **Lowering substrate constants (read).** ScriptContext = Constr 0
  [TxInfo(0); Redeemer(1); ScriptInfo(2)] (`src/common/plutus_v3.ml:10-15`)
  matches `bind_context`; ScriptInfo minting_tag 0 / spending_tag 1,
  currency_symbol_idx 0 / tx_out_ref_idx 0 (`plutus_v3.ml:61-77`) match
  `derive_own_credential`; TxInInfo = Constr [ref; resolved@1] matches
  `find_own_input` and the pre-existing `txout_flds_of_head`
  (`value_view.ml:244-258`); the hex-party outputs path still lowers
  through `value_paid_to_pubkey_lookup`
  (`src/cps/transform_v3_helpers.ml:1014`, outside the ACL — referenced,
  not edited). Credential tags 0/1 match Plutus V3 Credential.
- **Commit law.** `git log` full bodies of all four commits: plain
  author identity (`Moritz Angermann <moritz.angermann@gmail.com>`), no
  `Co-authored-by:`/`Generated-by:`/attribution trailers. Branch
  `family/ik-gap01` has no upstream and the worktree has no remotes
  (`git remote -v` empty) — not pushed.
- **Register context.** The KRD-20 row on the integration branch
  (`sections/karda.md:353-383`) carries exactly the DON'T clause the
  proposal amends ("key a view at `` `script `` … unsanctioned until the
  I-* substrate lands"); KRD-15/KRD-12/KRD-16 rows cited by the proposal
  exist. (The worktree's register copy predates the W1-exit application —
  expected at this branch point.)
- **Report honesty.** Report §1 file list equals the diffstat; §4 digests
  and route exits equal my measured values; §3 test counts equal my runs;
  §6 admissions (datum-equality deferral, E2705 retirement, in-lane
  PBData regression fix, fail-closed on non-spending/minting purposes,
  audit-plan defensive arm, unwired eval CLI) each check out against the
  diff and the tree. No hidden limitation found.

## Semantics spot-confirmation (dimension C, read + run)

For each new form the lowering does what the report's table claims:
own-party walks match the payment credential TYPED (tag 1 for `` `script ``,
tag 0 for hex parties — `when_at_party`, `value_view.ml:265-311`) and
bytewise (`PEqualsData` on the payload), summing/counting via the
lane-owned no-cap walkers; the own hash is derived once per require
(`mentions_own` gate, `build_program`) — spending: ScriptInfo own TxOutRef
resolved against TxInfo.inputs with `PEqualsData`, resolved output's
credential must be tag 1 (`find_own_input`), else `TError`; minting: the
ScriptInfo currency symbol IS the own hash; any other ScriptInfo tag,
pubkey-at-own-address, or absent own reference → `TError` (CEK failure —
asserted rejecting by the fail-closed suite even when the predicate would
otherwise accept). Predicates without own views never derive
(`view-free failure behavior is unchanged`). The typed-equality suite
pins that a PubKey address carrying the own hash BYTES never matches and
a different script hash never matches. Consumption law unchanged
(`>=`/strict `>` per KRD-16, `&`/`|`; everything else KARD-E2704).
