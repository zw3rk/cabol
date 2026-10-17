# D-K lane report — karda output-datum / continuation reads

Stage W2 (P1) · worktree `/Users/angerman/Projects/zw3rk/cabol-dk-gap01` ·
branch `family/dk-gap01` · branch point `ac04a625e` (controller HEAD at W2
dispatch). Common laws: `work-orders/COMMON-LAWS.md`; work order
`work-orders/WO-D-K.md`.

## 1. Summary

Closed the karda half of the **output-datum / continuation reads** gap class
(`GAP-ANALYSIS-2026-10-02.md` §1 class 4): state-machine contracts can now
verify their own next state by reading a continuation output's datum.

**New forms** (checked `tx[...]` views on the `outputs` domain, per the WO's
style constraint — the KRD-15(5) row's datum-at-script views):

```
tx[`outputs;`datum_tag_at("cred56")]
tx[`outputs;`datum_field_at("cred56"; tag; index; `int)]
```

with `>=` / `>` (policy bound) and — new — `=` (exact next state) against
integer literals as the attested consumption, composed with `&` / `|`.

**Files touched**

| File | Change |
|---|---|
| `src/karda/syntax.ml` / `syntax.mli` | `view_arg` gains `View_int_arg` / `View_type_arg`; the shared view-argument parser accepts integers and backtick symbols for every key (unknown-key refusals stay at the key's own span, KARD-E2700); `validate_view` + serializer extended |
| `src/karda/typed.ml` / `typed.mli` | `resolved_view` gains `View_datum_tag` / `View_datum_field`; `datum_field_type = Datum_field_int` (the D-S hook); `check_value_view` arms with located refusals (new codes KARD-E2707 / KARD-E2708); view-equality admission over a unit literal; unknown-key messages name the new keys |
| `src/karda/value_view.ml` | atom comparison generalised to `Cmp_ge / Cmp_gt / Cmp_eq`; `I.Equality` fuses; the continuation-datum read: presence count → exactly-one law → first-datum walk (inline datum, or DatumHash resolved through `TxInfo.datums` via `bind_pair_lookup`) → declared-tag check → static field chain → `unIData`; round 2 (F2): the wrapper-dispatch comment corrected to the skipped-as-absent semantics (code unchanged) |
| `src/karda/audit_plan.ml` | datum-view renderings for audit rows |
| `test/karda/test_k1a_serializer_core.ml` | local mirror made exhaustive over the two new argument forms (additive; no assertion touched) |
| `test/karda/test_datum_views.ml` | new value-level suite (12 cases); round 2 (F2): + the unknown-ledger-shapes pin (13 cases) |
| `test/karda/dune` | suite registered |
| `test/karda/installed_api_baseline.json` | round 2 (F1): the conscious public-API manifest delta — `digests.syntax.mli` / `digests.typed.mli` re-pinned to `Digest.to_hex` of the current bytes (gate `test_fl_w2_installed_client`) |

**Commits**

1. `9a38db798` — karda(D-K): checked datum views — continuation output datum reads
2. `6f24c9b35` — karda(D-K): value-level tests for the continuation datum views
3. `168dd6f9f` — gap-closure(D-K): lane report — karda continuation datum views
4. `4ab8789e6` — karda(D-K): reconcile the installed-API manifest digests (review F1)
5. `4def713dd` — karda(D-K): unknown ledger shapes are skipped as absent — comment corrected to the code, behavior pinned (review F2)
6. *(this commit)* — the round-2 report corrections (F2 wording, F3 attribution, F4 note, forced-run evidence)

## 2. Semantics table

| Form | Surface | Arguments | Result | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|---|
| Datum tag read | ``tx[`outputs;`datum_tag_at("cred56")]`` | one party: 56-hex payment credential (script or pubkey shape) | `Scalar Integer` — the Constr tag of the continuation datum | count datum-carrying outputs at the party (fold from 0, no cap), require exactly one, walk to it, `unConstrData` + `fstPair` binds the tag | 0 carriers = missing datum, ≥2 = ambiguous continuation, unresolvable datum hash, non-Constr datum: the read fails closed at evaluation (located CEK failure → reject); malformed spelling refuses at typing |
| Datum field read | ``tx[`outputs;`datum_field_at("cred56"; tag; index; `int)]`` | party; declared Constr tag ≥ 0 (host-int bound); field index 0..1024 (static-chain bound); declared field type `` `int `` | `Scalar Integer` — the declared-typed field | as above, then the resolved datum's tag is checked against the declared tag (`PEq`, mismatch = TError) and field `index` is read by a static head/tail chain + `unIData` | wrong declared tag, index beyond the datum's arity, or a non-integer field: fail closed at evaluation; negative/huge tag or index, non-`` `int `` type: located KARD-E2707 / KARD-E2708 at typing |
| Exact next state | `view = literal` (literal either side; a name bound to an integer literal works, GEN-3) | — | `Scalar Boolean` | fused atom lowers `PEq [amount; literal]` | view `=` view, computed bound, or string bound: located KARD-E2704 (was refused before the lane — purely additive admission) |

Datum-carrying = OutputDatum tag 2 (inline `Datum [d]`) or tag 1
(`DatumHash [B h]`, resolved against `TxInfo` field 10 via `bind_pair_lookup`;
absent resolution = missing datum). OutputDatum tag 0 (`NoDatum`) is not a
carrier — the ordinary change-output shape is skipped. Script (tag 1) and
pubkey (tag 0) payment credentials both match (the hash is the credential's
first field in both shapes): the validator's own continuation output — own
script's outputs first — and a datum-carrying pubkey output read identically.
Unrecognised shapes (an OutputDatum wrapper tag beyond 0/1/2, a
payment-credential tag beyond pubkey/script) are treated as
non-carriers/non-parties — never matched — so the read then fails closed
through the exactly-one carrier law, not at the dispatch point; an ignored
shape can only drive the count toward zero and can never make the read
accept a datum it does not carry. (Round 1's text claimed a TError at the
dispatch point; the code and the design comment on
`when_credential_is_party` both say skipped-as-absent, so the text was
corrected and the behavior pinned — `test_datum_views.ml` "unknown ledger
shapes fail closed": wrapper tag 3 and credential tag 2 reject; an unknown
wrapper shape at the party alongside the honest carrier accepts.)

**Datum-module dependency (WO constraint 2):** `src/family_datums/` (lane
D-S) had **not** landed at dispatch — verified (`ls src/` shows no
`family_datums/`). Per the WO the lane ships raw Constr field reads with
inline declared field types (`` `int ``); `Typed.datum_field_type` is the
variant the module shapes plug into. Recorded as a finding, not a blocker.

## 3. Test evidence

All builds/tests serialized with `DUNE_CACHE=enabled … -j 1`.

- Baseline build at the branch point: `dune build -j 1` → **exit 0**.
- `dune build -j 1` with the lane: **exit 0** (clean; only the route's
  pre-existing structural size warnings on the walker shapes).
- New suite: `./_build/default/test/karda/test_datum_views.exe` →
  **`Ran: 13 tests in: 0.95 seconds. OK`** (round 2 adds the
  unknown-ledger-shapes pin, 13 cases) —
  (a) check-positive per form (field/tag reads, `>=`/`>`/`=`, GEN-3 named
  bound, literal-on-the-left `=`); (b) semantic CEK cases: exact next state
  (stale stage 1 and over-advanced stage 3 both reject), deadline bound
  (`>=` and strict `>`), datum-tag leg, DatumHash resolution
  (resolved / unresolvable / wrong entry), datum-carrying pubkey output,
  fail-closed missing datum (NoDatum output at the credential, absent
  party, empty outputs), fail-closed ambiguity (two inline carriers,
  inline+hash mix; one carrier + change output still accepts), fail-closed
  wrong shape (declared-tag mismatch, index beyond arity, bytestring field,
  non-Constr datum), composition short-circuit (unreached walk cannot
  reject), lowered residual structure (`unConstrData`, `unIData`,
  `equalsInteger`, `unMapData`, `equalsData`); (c) located diagnostics with
  exact codes and spans (KARD-E2700 outputs+inputs domains, E2701 arity,
  E2702 party width, E2704 view-equality bounds, E2705 `script` party,
  E2707 negative tag / party-where-integer / index bound, E2708 field type,
  E2206 bare view).
- Regression: `test_value_views.exe` → **`Ran: 12 tests … OK`**;
  `test_k1a_serializer_core.exe` → **`Ran: 12 tests … OK`**.
- Full repo: `DUNE_CACHE=enabled direnv exec . dune test -j 1` ran to
  completion; the log records **71 of 76 test blocks OK**. Five test
  executables fail — `test/backend/test_constant_provenance.exe`,
  `test/backend/test_cps_producer_seams.exe`,
  `test/pascard/test_threshold_v2.exe`,
  `test/pascard/test_flagship_envelope.exe`,
  `test/blaster_theorem_keywords.exe` — all OUTSIDE this lane's ACL and all
  demonstrated pre-existing: the same five executables were rebuilt and run
  at the branch base `ac04a625e` in a throwaway clone
  (`git clone . /tmp/dk_base_check && git checkout ac04a625e`) where each
  also FAILS (constant-provenance 4 errors, cps-producer-seams 11 errors,
  threshold-v2 4 failures, flagship-envelope 1 failure, blaster-keywords 1
  failure — the run-to-run counts of these suite-blocks vary; every one of
  the five fails both with and without the lane). Because five executables
  fail, `dune test` as a whole exits non-zero. **Round-2 correction of the
  round-1 claim "zero karda failures anywhere in the full-suite log":** the
  unforced full-suite run did NOT exercise
  `test_fl_w2_installed_client` — the test `skip_if (not (install_ready ()))`
  when the `@install` output is absent, and dune's action cache keys the
  action on its declared dependencies (clients, manifest, baseline glob —
  not `src/karda/*.mli`), so the run replayed a stale pass/skip. The
  reviewer's forced run (`dune runtest -j 1 --force test/karda`) exposed the
  real lane-head state: the gate was RED because this lane changed
  `src/karda/syntax.mli` and `src/karda/typed.mli` without the conscious
  manifest delta. That was this lane's miss (an evidence blind spot the
  report failed to disclose); it is fixed by the round-2 manifest
  reconciliation below, and the forced-run evidence replaces the old claim.
- **Round 2 — F1 fix and forced-run evidence** (all commands run at the
  fixed head, serialized `-j 1`):
  - `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
  - `DUNE_CACHE=enabled direnv exec . dune build @install` → **exit 0**
    (the installed-client gate's precondition).
  - `DUNE_CACHE=enabled direnv exec . dune runtest -j 1 --force
    --display=short test/karda` → **exit 0** — all **69** test executables
    run forced; the decisive blocks:
    ```
    test_fl_w2_installed_client alias test/karda/runtest
    ..........
    Ran: 10 tests in: 10.15 seconds.
    OK
    ```
    ```
    test_audit_plan alias test/karda/runtest
    ......
    Ran: 6 tests in: 1.10 seconds.
    OK
    ```
    ```
    test_datum_views alias test/karda/runtest
    .............
    Ran: 13 tests in: 1.02 seconds.
    OK
    ```
    final tail: `test_l4_public_compile_gate … Ran: 1 tests in: 5.19
    seconds. OK`; log `/tmp/dk2_forced_runtest.log`.
  - Manifest delta (the same conscious mechanism as the W1-vk lane's
    `cdafa229d`): `test/karda/installed_api_baseline.json`
    `digests.syntax.mli` `1a101bc6ca09f2ec41afe8afbd70442a` →
    `ca0ce3acd24f7e381391a9e66380ebd4`, `digests.typed.mli`
    `a1bb300bf801d46067fb74224e667e33` →
    `d29c43be5da4a3beb84e693b070cdcf9` — `Digest.to_hex` (MD5) of the
    current `src/karda/syntax.mli` / `typed.mli` bytes; every other entry
    (incl. `audit_plan.mli`, `value_view.mli`) verified unchanged.
- CLI route at the lane head:
  `dune exec karda -- check /tmp/dk_cli.karda` → **exit 0** (`ok:`) on a
  two-view escrow program; `dune exec karda -- compile … -o …uplc` →
  **exit 0** with the residual carrying 73 `unIData`/`unConstrData`/
  `equalsInteger` occurrences.

**Round-2 correction (F3) — the round-1 `test_audit_plan` paragraph was
mis-attributed.** The 3/6 "JSON golden fc01/fc03/fc05 not equal" failures
reproduce ONLY when the executable is invoked directly
(`./_build/default/test/karda/test_audit_plan.exe`, incl. from
`_build/default/test/karda`); under the actual dune gate the same
executable **passes 6/6** ("Ran: 6 tests … OK" — see the forced-run tail
above). It is an execution-environment artifact of direct runs, NOT a
pre-existing suite failure and not a karda gate failure; the merge
bookkeeping should carry no phantom pre-existing karda failure. (Round 1
demonstrated the direct-exec failures at the branch base via `git stash` —
the demonstration was real, the attribution was wrong.)

## 4. Fixture pin check

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`

| File | Before | After |
|---|---|---|
| `family_vesting_claim.cabol` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` | `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c` (identical) |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` (identical) |
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (identical) |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` (identical; matches the style-guide's recorded digest) |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (identical) |

Route exits **before** (all exit 1, the recorded pre-lock baseline):

- `cabol -- parse …cabol` → 1
- `pascard -- parse …pascard` → 1 (`PASC-E2001`)
- `adabasic -- parse …abas` → 1 (`ABAS-E2101`)
- `karda -- check …karda` → 1 (`karda syntax line 1, column 1-line 1,
  column 1: unexpected character` — matches HARNESS.md §Baseline route
  evidence)
- `cardalog -- check …clog` → 1 (`CLOG-LC2-E-PARSE`)

Route exits **after** (re-run at the lane head, after both commits): cabol 1,
pascard 1, adabasic 1, **karda 1 with the identical diagnostic** (`karda
syntax line 1, column 1-line 1, column 1: unexpected character`), cardalog 1
— the locked-surface rejection baseline is unchanged by the lane.

## 5. GAP-class retirement claim

- **Retires (karda half): `GAP-ANALYSIS-2026-10-02.md` §1 class 4 —
  "Output-datum / continuation reads (354) + state threading (344)"** — the
  census's karda hits can now spell the escrow-ladder vesting pattern: the
  advancing arm reads its own continuation output's datum (own script's
  credential first, pubkey outputs where conventions allow) and compares the
  declared-typed field against a policy bound (`>=` / `>`) or verifies the
  exact next state (`=`).
- **Unblocks the LIMITATIONS bullet shape "value reads on outputs"**: the
  datum-read half of that bullet becomes expressible; the bullet narrows to
  the value-sum legs already shipped by WO-VK plus whatever datum shapes the
  `int`-field read cannot cover (bytes/PKH fields — see §6).
- **KRD-15 register rows narrowed** (not closed by this lane alone): row 5
  ("Ledger traversal views … attested only on the pre-lock route") gains a
  sanctioned checked-view datum read; the amendment is proposed in §7.

## 6. Uncertainties / findings

1. **D-S not landed** — inline declared field types shipped as directed;
   `datum_field_type` is the hook. Byte/PKH datum fields are NOT readable in
   this lane (no bytes-equality surface exists; integer fields are the only
   policy-bound comparable). Recorded as the remaining datum-read gap; the
   D-S module shapes plus a future bytes-equality consumption can add it
   without touching this lane's forms.
2. **Exactly-one-carrier law** — the WO fixes missing-datum and
   wrong-tag/arity semantics but not the multi-carrier question. I chose the
   fail-closed reading (0 = missing, ≥2 = ambiguous continuation; both
   reject): the smallest acceptance relation for a state machine (KRD-17's
   posture ladder), and the anti-spoofing shape (an attacker adding a second
   self-authored output at the script credential cannot re-order the read).
   An alternative "first carrier wins" reading is weaker and was rejected.
   Flagged for the reviewer's confirmation.
3. **`test_audit_plan` direct-exec artifact (round-2 re-attribution)** —
   the 3/6 "JSON golden fc01/fc03/fc05 not equal" failures reproduce only
   when the executable is invoked directly
   (`./_build/default/test/karda/test_audit_plan.exe`); under the dune gate
   it passes 6/6 (forced-run tail in §3). An execution-environment artifact
   of direct runs — NOT a pre-existing suite failure, as round 1's finding 3
   wrongly said. Not fixed (no dune-gate failure exists to fix; the golden
   comparison's cwd sensitivity is a pre-existing test-harness property
   outside this lane's findings).
4. **Single-require law** — the checked-view route (pre-existing,
   `KARD-E2204` "array program requires exactly one require statement")
   admits one require per program; the KRD-07 guard-clause idiom composes as
   `(leg1 …) & (leg2 …)` on this route. Pre-existing shape, unchanged here.
5. **Field index bound 0..1024** — the lowering spells the read as a static
   head/tail chain; a larger declared index is a located KARD-E2707 refusal
   (compile-time bound on term size, not a runtime cap; datum arities in the
   wild are far smaller). The datum-tag is host-int bounded for the same
   reason (`Z.fits_int`), also located.
6. **Cost** — the read walks the outputs list twice (presence count, then
   the first-datum walk) plus the datums-map lookup on hash carriers.
   Correctness-first under the campaign's performance law (pluc not ready);
   a single-pass variant is possible later without changing semantics.
7. **Diagnostic-shape change on one rejected spelling** — before this lane,
   an unknown key with integer arguments was refused at PARSE ("a view
   argument is `script or a quoted hex string", at the argument); now the
   shared argument parser admits integers/symbols for every key and typing
   refuses unknown keys at the KEY's span (KARD-E2700) with the argument
   kinds checked per key. Every previously-rejected spelling stays
   rejected; every previously-parsed spelling parses identically. No test
   pinned the old parse text (grepped).
8. **Not done / out of scope**: (a) golden `.uplc` corpus files — the karda
   route has no golden-uplc corpus; it pins residual structure by substring
   assertions in the test suites (the WO-VK exemplar's pattern, followed
   here); `make test-golden-uplc` / `make compile-examples` are conditional
   on the work order flagging codegen impact (COMMON-LAWS), which WO-D-K
   does not, and they exercise the CABOL frontend, untouched by this lane —
   existing programs compile identically (full suite + byte-identical
   locked-fixture pins). (b) register files — controller-owned; proposal in
   §7. (c) bytes/PKH datum fields — see finding 1.
9. **Round-2 hygiene (review F4)** — the round-1 session left an untracked
   `script(1)` capture (`typescript`, 900 bytes) at the worktree root;
   deleted in round 2 (it was never committed, so no diff-range violation).
   The same transcript is embedded mid-message in round-1 commit `6f24c9b35`
   (between "party width (E2702)," and "party (E2705),"); history was NOT
   rewritten — recorded here per the review's directive. No attribution
   trailers in any commit (round-1 review verified; round-2 commits follow
   the same law).

## 7. REGISTER PROPOSAL

*(controller applies; numbering continues KRD-01..KRD-19)*

---

**KRD-40 — Continuation datum reads are checked `tx[...]` views, fail-closed
and exactly-one.** DO: read the unique datum-carrying output at a party
credential as a checked view — ``tx[`outputs;`datum_tag_at("cred56")]`` for
the datum's Constr tag, ``tx[`outputs;`datum_field_at("cred56"; tag; index;
`int)]`` for a declared-typed integer field — and consume it in `require` as
a policy bound (`>=`, or the attested strict `>` of KRD-16) or as the exact
next state (`=` against an integer literal):
```
/ Escrow ladder: the continuation output declares the next state and deadline.
next: tx[`outputs;`datum_field_at("cred56"; 1; 0; `int)]
require["wrong next state"] next = 2
```
The party is the validator's own script credential (own script's outputs
first); a datum-carrying pubkey output at the same spelling reads
identically. The read consumes EXACTLY ONE datum-carrying output at the
party: zero is a missing datum and two or more an ambiguous continuation —
both reject fail-closed at the read, never a silent default; a DatumHash
resolves through `tx.datums` and an unresolvable hash is missing. DON'T:
spell a field read without its declared type
(``datum_field_at(…; 1; 0)`` — arity refusal), compare a datum view with a
second view or a computed bound, or accept on an ambiguous continuation —
a wrong declared tag, an index beyond the datum's arity, and a non-`` `int ``
field all fail the read fail-closed.

**KRD-15(5) amendment** — append to row 5: *"Datum reads on outputs are no
longer in this row: the checked datum views (`datum_tag_at` /
`datum_field_at`, KRD-40) are sanctioned on the current route
(2026-10-03 gap-closure, lane D-K). The row keeps the remaining pre-lock
traversal views (`where` masks, `credential'`, `int'`, `sha256'` beyond the
checked-view set)."*

---

### Gate-run transcript pointers

All gates were executed in this session, after the two implementation
commits and before this report's commit: the full serialized suite (log
`/tmp/dk_full_test.log`), the after-pin `shasum -a 256` (five digests above,
byte-identical to the before-pins), the five after-pin route exits (all 1,
karda's diagnostic verbatim-identical to the baseline), and the two CLI
routes on an escrow-ladder program (both exit 0). The base-commit
demonstration for the five pre-existing failures ran in a throwaway clone at
`ac04a625e` (deleted afterwards; no controller-repo write).

**Round 2** (at the fixed head, before this commit): `dune build -j 1`
→ exit 0; `dune build @install` → exit 0; `dune runtest -j 1 --force
--display=short test/karda` → exit 0 (69 executables; log
`/tmp/dk2_forced_runtest.log`, decisive blocks quoted in §3);
`test_datum_views.exe` direct → `Ran: 13 tests in: 0.95 seconds. OK`;
`test_audit_plan.exe` direct → exit 1, `FAILED: Cases: 6 Tried: 6 …
Failures: 3` (both from the worktree root and from
`_build/default/test/karda` — the F3 artifact, reproduced this round);
after-pin `shasum -a 256` → five digests byte-identical to the table above;
the five after-pin route exits → all 1 (cabol `CABOL-SYNTAX-ERROR` 10:36,
pascard `PASC-E2001`, adabasic `ABAS-E2101`, karda `karda syntax line 1,
column 1-line 1, column 1: unexpected character` verbatim, cardalog
`CLOG-LC2-E-PARSE`). The stray `typescript` worktree-root file was deleted
(F4); the transcript paste inside round-1 commit `6f24c9b35` is recorded in
§6 finding 9, history not rewritten.
