# R-P REPORT — pascard redeemer payload binding (gap-closure 2026-10-03)

Lane R-P, worktree `/Users/angerman/Projects/zw3rk/cabol-rp-gap01`, branch
`family/rp-gap01`, base `0de2afb39`. Work order
`work-orders/WO-RP.md` + `work-orders/COMMON-LAWS.md`.

## 1. Summary

The pascard half of the **redeemer payload binding** gap is closed for
typed Integer/ByteArray field reads on the canonical v2 route (the route
register where the evidenced `Context.Redeemer.Sha256`/`.Message` family
lives — FC05/FC06 and all corpus CU artifacts). Three new dotted
accessors extend the evidenced `Context.Redeemer.*` family, usable as
**predicate operands** (never as policies by themselves):

- `Context.Redeemer.Tag` — the redeemer Constr tag, read as an Integer;
- `Context.Redeemer.IntField(n)` — field `n` decoded as Integer;
- `Context.Redeemer.BytesField(n)` — field `n` decoded as bytes.

`n` is the zero-based **field** index within the redeemer Constr, never
the tag. `Context.Redeemer.Sha256`/`.Message` and every existing form are
byte-for-byte unchanged (spot-parse invariance below).

**ACL amendment (controller ruling `dwfq-a796225f-1`, 2026-10-03):** the
tag read cannot lower with any existing exported backend combinator
(`with_redeemer_value` decodes a bare-value redeemer, `with_redeemer_field`
walks the fields list, `dispatch_redeemer_constr` enforces exact arity and
exposes no tag variable — verified against
`src/backend/residual_sc_fragment.mli`). The controller authorized an
additive-only extension of **exactly** `src/backend/residual_sc_fragment.ml`
and `src/backend/residual_sc_fragment.mli` with a
`with_redeemer_tag` combinator (UnConstrData → FstPair → bind the tag as
an integer variable; distinct binder role so an arm reading both the tag
and field 0 reserves two names). It landed as its own commit
(`56ca3bacd`) per the ruling. No other file outside `src/pascard/`,
`test/pascard/`, and this report was written.

**Commits**

| Commit | Content |
|---|---|
| `56ca3bacd` | substrate — `with_redeemer_tag` combinator (ACL amendment dwfq-a796225f-1); additive-only, own commit |
| `172e0dae0` | pascard surface: parse (surface_bridge), typing (surface_resolve, pascore), lowering (canonical_v2), teaching-route refusals, 17-case value-level test suite |

**Round 2 (REVISE disposition, controller rulings F1–F3 on the round-1
review dossier `lode/critical-review/gap-closure-w1/rp/REVIEW.md`):**
F1 — §3.6 PC-03 note and the cwd-sensitivity explanation corrected
(report accuracy only; **PC-03 re-pinning is surfaced to the controller
for a deliberate re-pin at merge** — the controller re-pins after round
2); F2 — Tag-only-arm arity-0 pinning added to the §2 semantics table
and the §7 PAS-33 proposal; F3 — the mixed `ValuePaidToAtLeast` combo
assert test added (`PASC-P5-E022`, lane suite now 18 cases). No
substrate or lowering change: the implementation was judged sound.

Files touched: `src/backend/residual_sc_fragment.{ml,mli}` (ruling-scoped);
`src/pascard/{surface_ast,surface_ast.mli,surface_bridge,surface_resolve,
pascore,pascore.mli,canonical_v2,v2_teaching,v2_teaching_core}.ml*`;
`test/pascard/dune`; `test/pascard/test_rp_redeemer_fields.ml` (new).

## 2. Semantics table

| Form | Surface spelling | Argument types | Result type | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|---|
| Tag read | `Context.Redeemer.Tag` (no parens) | — | Integer | `with_redeemer_tag` walks ScriptContext → redeemer → `UnConstrData` and binds the FstPair (tag) half as the integer variable handed to the consuming `*_bound` predicate. | Non-Constr redeemer: runtime `UnConstrData` failure → **reject** (fail-closed). **A Tag-only arm pins its tag's Constr arity to exactly 0** (`arm_max_redeemer_index` counts field reads only, `Int_redeemer_tag` contributes none → `constr_arity = 0`, `canonical_v2.ml`), so a fielded redeemer for that tag rejects at the exact-arity gate before any read runs (fail-closed). |
| Integer field read | `Context.Redeemer.IntField(n)` | `n`: zero-based non-negative integer literal | Integer | `with_redeemer_field ~element:Datum_int ~index:n` walks to the redeemer's fields list, takes `n` tails + head, decodes with `UnIData`, binds for the consuming `*_bound` predicate. | Non-Constr: `UnConstrData` → reject. Field count ≠ declared-read count for that tag: exact-arity gate → reject (both directions; see below). Payload is bytes: `UnIData` → reject ("unIData: expected I Data" through the in-tree evaluator). |
| Bytes field read | `Context.Redeemer.BytesField(n)` | `n`: zero-based non-negative integer literal | ByteArray (PaymentKeyHash-compatible) | `with_redeemer_field ~element:Datum_bytes ~index:n`, same walk, decoded with `UnBData`. | Non-Constr: reject. Field-count mismatch: reject. Payload is an integer: `UnBData` → reject. |

**Index boundary (policy-visible):** an arm that reads fields declares its
tag's **exact** Constr arity = (highest index read) + 1 — the dispatch's
exact-list gate then rejects a shorter **and** a longer field list before
any read runs, so every read inside the arm is in-range by construction
and the residual runtime failure mode is the payload decode. An arm that
reads **only `Tag`** (no fields) pins the same gate at **arity 0** — a
fielded redeemer for that tag rejects. Extra fields
**reject** (fail-closed). Rationale: on this surface action constructors
are bare labels (PAS-04/PAS-15(3)) — no declared field ABI exists, so the
reads themselves are the arity declaration (and a Tag-only read declares
the bare-label ABI). A negative index is a
compile-time located reject (`PASC-P5-E010` at the accessor, parse time;
`PASC-P5-E025` defense-in-depth at resolve time for non-fitting Z
indices).

**Consumption matrix (what types may appear where):**

| Predicate (all pre-existing; no new operators) | Bytes slot accepts | Integer slot accepts |
|---|---|---|
| `Context.Tx.SignedBy(…)` | literal / `const` / `Datum.<field>` / **`Context.Redeemer.BytesField(n)`** | — |
| `Context.Tx.ValuePaidToAtLeast(…, …)` | beneficiary: literal / `Datum.<field>` / **`BytesField(n)`** | minimum: literal / `Datum.<field>` / **`IntField(n)`** / **`Tag`** |
| `Context.Validity.StartsAtOrAfter(…)` / `StartsAfter(…)` | — | literal / `Datum.<field>` / **`IntField(n)`** / **`Tag`** |
| `Context.Redeemer.Sha256(…)` | digest: literal / `Datum.<field>` only (unchanged; a redeemer read cannot be a digest — the preimage hashed IS the redeemer) | — |

- A field read feeding `require` **directly** is rejected with a located
  message: no Boolean-typed redeemer read exists on this surface, so a
  bare read is never a policy (`PASC-P5-E010`, "…is a typed read, not a
  policy by itself…"). `Tag` is sanctioned as an Integer operand; corpus
  DO usage for tag *comparison* remains the `case` dispatch — Tag exists
  for operand uniformity and the future V-P value predicates.
- Mixed operand combos for `ValuePaidToAtLeast` (e.g. literal beneficiary
  + field amount) remain unsupported with the located `PASC-P5-E022`,
  mirroring the existing datum path's datum-datum-only support.
- `Message` / `AuthoritySpent` / `MintsExactlyOne` / `CountUnique` are
  unchanged.

## 3. Test evidence

All commands serialized (`-j 1`, `DUNE_CACHE=enabled`, `OUNIT_RUNNER=sequential`).

1. **Lane suite, 18/18 green** (17 round-1 cases + the round-2
   mixed-combo case) —
   `OUNIT_RUNNER=sequential DUNE_CACHE=enabled direnv exec . dune exec test/pascard/test_rp_redeemer_fields.exe -j 1`:
   ```
   ..................
   Ran: 18 tests in: 1.17 seconds.
   OK
   ```
   Covers (a) PAS-17 shell-2 parse+compile per accessor; (b) value-level
   semantics on concrete Constr redeemers (Pay arm: SignedBy + 
   ValuePaidToAtLeast both fed from fields — accept, wrong-signer reject,
   below-minimum reject, unBData type-mismatch reject, short-list
   `tailList` reject, long-list reject; Close arm: StartsAtOrAfter from
   IntField accept/reject, unIData reject; non-Constr redeemer
   `unConstrData` reject; Tag dispatch + `StartsAtOrAfter(Tag)`
   accept/reject + Seed-arm BytesField signer accept); (c) located
   diagnostics with pinned `line:col` (bytes-in-int-slot `PASC-P5-E005`
   8:46, bare-require `PASC-P5-E010` 5:28, negative index `PASC-P5-E010`
   8:50, unknown context `PASC-P5-E002` 8:33, digest slot `PASC-P5-E010`
   8:37, round 2: mixed `ValuePaidToAtLeast` combo — literal beneficiary
   + `IntField` amount — `PASC-P5-E022` 8:5); (d) prior `Sha256`
   accept/reject pair unchanged.

2. **Full build** — `DUNE_CACHE=enabled direnv exec . dune build -j 1`:
   evidence in item 6 below.

3. **Full test suite** — `DUNE_CACHE=enabled direnv exec . dune test -j 1`:
   evidence in item 6 below, including the base-commit comparison the
   common laws require for pre-existing failures.

4. **Spot-parse invariance (WO-RP design constraint 4, ≥10 artifacts)** —
   the same 15 files run through `dune exec pascard -- parse` at the base
   commit (`0de2afb39`, clean `git archive` checkout) and at this tree.
   Exits identical on both sides: the 10 FC family examples (FC00 port;
   FC01 port/claim/refund; FC02–FC07 ports) and the 4 CU corpus artifacts
   (CU-057, CU-141, CU-024, CU-229) all **exit 0**; the locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard` still **exit 1**
   (the pre-lock route baseline). No artifact changed its parse outcome.

5. **Fixture pin check** — digests identical before/after (§4).

6. **Full-repo gates, serialized** (`DUNE_CACHE=enabled direnv exec . … -j 1`):

   **`dune build -j 1` — exit 0, clean.** Two rounds were needed: the
   additive `Bytes_redeemer_field` operand variant made two exhaustive
   matches in `test/pascard/test_scalar_pkh_const.ml` non-exhaustive
   (warning 8 as error on the full build); both joined the existing
   `Bytes_datum` refusal arm with their exact prior assertion text
   (commit `1799f9fb0`) — no assertion weakened.

   **Lane ACL gate — `dune build @test/pascard/default -j 1 --force`
   (runs every pascard test, forced) — exit 0, green.**

   **`dune test -j 1` (full repo) — ran to completion twice; exits 1**
   from a failure family this lane did not introduce. Every failing
   suite fails **identically at the lane's base commit `0de2afb39`**
   under the same `dune test` harness (demonstrated with a clean
   `git archive 0de2afb39` checkout in `/tmp/rp-base-check` built with
   the same shared dune cache; per COMMON-LAWS this is the recorded
   pre-existing breakage evidence — no suite that passes at base fails
   on this tree):

   | Failing suite (`dune test` harness) | base `0de2afb39` | this tree |
   |---|---|---|
   | `constant provenance:6,7` (test/backend) | FAIL | FAIL |
   | `CPS producer seams:0,1,10–13` (test/backend) | FAIL | FAIL |
   | `threshold-v2:15` (test/pascard) | FAIL (+16,17,18) | FAIL |
   | `flagship-envelope:5` (test/pascard) | FAIL | FAIL |
   | `pascard-pc03-installed-api:0` CMI digest | FAIL | FAIL |
   | `a4g-fc05-residual:12` (test/adabasic) | FAIL | FAIL |
   | `blaster_theorem_keywords:2` (test/) | FAIL | FAIL |
   | `driver-d2`/`driver-d3` route-timeout cases | pass | pass — one red window while another lane's `dune test --force` ran concurrently ("route exceeded 1.000 seconds" at load ≈ 200); green on immediate rerun at load ≈ 170 on this tree and green at base at load ≈ 204 |

   This tree's failure set is a **strict subset** of base's (base
   additionally fails `threshold-v2:16,17,18` and
   `adabasic-public-compile-profile:16`). No suite that passes at base
   fails on this tree: the lane introduces **no new failing suite**.
   Logs: `/tmp/rp-full-test.log`, `/tmp/rp-full-test2.log`,
   `/tmp/rp-base-rest.log`, `/tmp/rp-base-backend.log`,
   `/tmp/rp-head-driver2.log`, `/tmp/rp-base-driver2.log`.

   **Round-2 correction (review finding 1, controller ruling F1) — the
   round-1 PC-03 note is withdrawn.** Round 1 claimed the suite "exits 0
   on this tree" from the repo root and concluded "the lane's additive
   changes did not move any pinned CRC". Neither replicates. Verified
   this round, from the repo root:
   `DUNE_CACHE=enabled direnv exec . dune exec _build/default/test/pascard/test_pc03_installed_api.exe`
   **exits 1** on this tree — failure
   `Cabol_pascard__Pascard CMI digest must match PC-03`, actual digest
   `36b0dff901737f89c42335556bed8e1d` against pin
   `a8385346fa3c737060b969b63be266b9`
   (`test/pascard/test_pc03_installed_api.ml:36`); the suite also exits 1
   at base (actual `7114a270757872d3988eabebd0edaf1e`; clean base
   checkout `/tmp/rp-rev-base`, round-1 review dossier check 7) — the
   pin was **already red at base** (red→red: no new failing suite), but
   the lane's `.mli` growth (`pascore.mli`, `surface_ast.mli`) **did
   move** the `Cabol_pascard__Pascard` CMI CRC (`7114a270…` →
   `36b0dff9…`). The other two PC-03 cases (installed source-client
   compile; old exhaustive matcher non-exhaustive) pass on this tree.
   **PC-03 re-pinning is surfaced to the controller for a deliberate
   re-pin at merge** (the controller re-pins after round 2); this lane
   does not touch the pins.

   **Round-2 correction (same ruling) — the round-1 cwd-sensitivity
   explanation is withdrawn.** The parenthetical above claimed the
   failures "pass under `dune exec` from the repo root and fail under
   `dune test`'s suite cwd on BOTH trees". That mechanism does not
   replicate: all three pascard-scope failures **also exit 1 under
   `dune exec` from the repo root on this tree** (re-run this round —
   `threshold-v2:15` "FC03 FC03-v2: pretty finite envelope";
   `flagship-envelope:5` "FC01 pretty ceiling status changed … exceeded
   245323 > 30000"; `pc03:0` CMI digest mismatch — same assertion sites
   as the `dune test` runs). The FAIL/FAIL base comparison in the table
   stands; only the proposed cwd mechanism was wrong (§6.7 updated
   accordingly).

7. **Round-2 gate re-run** (same serialized invocations, after the
   round-2 commits — test + report only, no `src/` change, so no
   codegen-impact targets this round):
   - `DUNE_CACHE=enabled direnv exec . dune build -j 1` — **exit 0**.
   - `DUNE_CACHE=enabled direnv exec . dune test -j 1 test/pascard` —
     exit 1 with **exactly the three pre-existing failures**
     (`threshold-v2:15`, `flagship-envelope:5`,
     `pascard-pc03-installed-api:0`, same assertion sites as round 1);
     the lane suite re-ran green inside the scope (`Ran: 18 tests …
     OK`). Log `/tmp/rp-r2-pascard-scope.log`.
   - `DUNE_CACHE=enabled direnv exec . dune test -j 1` (full repo) —
     exit 1 with **exactly the round-1 seven-suite family** and no
     other failure: `constant provenance:6,7`, `CPS producer
     seams:0,1,10–13` (test/backend), `threshold-v2:15`,
     `flagship-envelope:5`, `pascard-pc03-installed-api:0`,
     `a4g-fc05-residual:12` (test/adabasic),
     `test_blaster_theorem_keywords:2`; `driver-d2`/`d3` green at load
     ≈ 60. Log `/tmp/rp-r2-full-test.log`.
   - PC-03 root-run evidence for the correction above:
     `DUNE_CACHE=enabled direnv exec . dune exec
     _build/default/test/pascard/test_pc03_installed_api.exe` → exit 1,
     `Cabol_pascard__Pascard CMI digest must match PC-03` (actual
     `36b0dff901737f89c42335556bed8e1d` vs pin
     `a8385346fa3c737060b969b63be266b9`).
   - Fixture pins re-verified (§4, `/tmp/rp-r2-pin-after.txt`).
   - Mixed-combo probe behind the new 18th case (reviewer's probe
     replicated before writing the test):
     `dune exec pascard -- check /tmp/rp-r2-probe/mixed.pascard` →
     `…mixed.pascard:8:5: error: [PASC-P5-E022] unsupported teaching
     lowering: this checked require combination has no correct residual
     lowerer`, exit 1.

## 4. Fixture pin check

Before (`/tmp/rp-pin-before.txt`) and after (`/tmp/rp-pin-after.txt`) —
`diff` empty, pins identical:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  test/family/locked_fc01/family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  test/family/locked_fc01/family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  test/family/locked_fc01/family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  test/family/locked_fc01/family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  test/family/locked_fc01/family_vesting_claim.clog
```

Route exits after the lane (expected exit-1 baseline on all five —
rejection of the locked surface is the recorded pre-lock route state):

```
exit=1 cabol
exit=1 pascard
exit=1 adabasic
exit=1 karda
exit=1 cardalog
```

Round 2 re-verification (`/tmp/rp-r2-pin-after.txt`): the five digests
are byte-identical again (empty `diff` against the round-1 before-file)
and all five route exits re-ran to `exit=1` — unchanged by the round-2
commits (test + report only).

## 5. GAP-class retirement claim

Census class **`redeemer-payload-binding`** (pascard 88 bullets —
pascard's largest single class, `census-stage0.json`). **Narrowed, not
retired.** The unblocked bullet shape is the corpus's dominant one, e.g.

- CU-006 pascard LIMITATIONS: "Redeemer payload binding unattested …:
  Action.Bid amount/bidder/indices (:77-83) unreadable, so the whole Bid
  leg fails closed";
- CU-006: "tag-only redeemer dispatch" — every payload check "not
  restated".

Legs whose operands are **Integer or ByteArray redeemer fields** consumed
through `SignedBy`, validity bounds, or `ValuePaidToAtLeast` are now
expressible (the "value reads on redeemer payload" shape, analogous to
the value-reads-on-outputs bullet family). Still open for this class on
pascard (recorded honestly):

- comparisons **between two reads** (e.g. `bidAmount > highestBid`) — no
  infix operators on this route (PAS-15(11)); needs the V-P value
  predicates;
- a **CountUnique `>=` threshold** read from the redeemer — the enrolled
  fragment exposes no threshold-from-bound-variable combinator
  (`bounded_authorized_signer_count_at_least_bound_in_context` does not
  exist; outside this lane's ACL, including the amendment's two files);
- **Boolean** redeemer fields (no Boolean-typed accessor sanctioned) and
  **nested-Constr** field projection (no existing predicate consumes an
  opaque Data value; shipping parse-only surface would be dead syntax —
  deferred to V-P by design, see §6).

## 6. Uncertainties / findings

1. **ACL amendment** — §1 above; ruling `dwfq-a796225f-1`; exactly two
   substrate files, additive-only, own commit. The reviewer should find
   the amendment recorded in WO-RP on the integration branch.
2. **In-tree evaluator message fidelity**: named reject strings
   ("pascard: …") are baked into the emitted term, but the in-tree
   reference evaluator renders policy rejects as the opaque `"error
   term"` and names only the failing primitive for decode failures
   (`unConstrData` / `unIData` / `unBData` / `tailList`). Tests assert
   bare rejection for named-reject cases and the primitive name where the
   evaluator provides it. A pluc run shows the named strings; this is
   pre-existing evaluator behavior (GEN-6 asserts bare rejection the same
   way), not introduced here.
3. **Short-field-list diagnostic is the raw primitive**
   (`tailList: empty list`): the arity gate's tail walk outruns a short
   list before the named null-check reject fires. Direction unchanged
   (reject, fail-closed); a distinct named message would need a backend
   tweak outside the amendment's scope. Long lists DO hit the named
   reject term.
4. **`PASC-P5-E025` (negative / non-fitting Z index) is
   defense-in-depth**: the bridge grammar only admits non-negative INT /
   V2_INT index literals, so the observable negative-index diagnostic is
   the bridge's located `PASC-P5-E010` ("expects a non-negative integer
   field index"). E025 guards the resolver against future callers.
5. **Exact per-arm arity is a design choice** (extra fields reject): the
   alternative — minimum-arity tolerance — needs a
   validate-at-least-list backend combinator (outside ACL). The exact
   form is coherent (reads declare the ABI) and strictly fail-closed; the
   semantics table documents it.
6. **Teaching-route refusals are located, never silent**: redeemer reads
   inside teaching-shape programs (e.g. declared non-Spending purposes)
   refuse with the read's span via the existing `Unsupported` /
   string-error paths (v2_teaching_core / v2_teaching extended
   additively for exhaustiveness).
7. **Pre-existing breakage (demonstrated, not fixed)**: the full-repo
   `dune test -j 1` failure family (§3.6) fails identically at base
   (clean base-checkout round-trip, replicated by the round-1 reviewer).
   The round-1 cwd-sensitivity explanation attached here ("they pass
   under `dune exec` from the repo root on both trees") was **wrong and
   is withdrawn** — the pascard-scope failures exit 1 from the repo root
   too (see the round-2 correction in §3.6). Per COMMON-LAWS this is
   recorded with the base-commit evidence and left untouched inside the
   lane. `driver-d2`/`d3` route 1-second timing assertions flaked only
   while another lane's forced full suite ran concurrently; both trees
   are green in the same load window otherwise.
8. **Design alternatives rejected**: (a) `Context.Redeemer.Tag(n)` as a
   predicate via `dispatch_redeemer_constr` — would enforce exact arity 0
   and reject fielded Constrs (wrong semantics); (b) parse-only nested
   Constr reads — dead surface, violates the golden law; (c) extending
   `V2_unique_count_at_least.threshold` to an operand — blocked by the
   missing backend `_bound` threshold combinator (finding 5/§5).

## 7. REGISTER PROPOSAL

(controller applies; pascard register currently ends at PAS-21)

---

### PAS-33 — Typed redeemer payload reads: `Context.Redeemer.Tag`, `IntField(n)`, `BytesField(n)`

**DO** — read a Constr redeemer's typed payload as **operands of existing
predicates** through the dotted accessor family (amends PAS-13's
"operands only through these predicate checks" — the checks now accept
typed redeemer reads alongside literals and `Datum.<field>`). Zero-based
**field** index within the redeemer Constr; the tag needs no index
(PAS-18's wire-position law is untouched: declared constructor order
still binds tags).

DO (canonical v2 route, PAS-17 shell 2) — redeemer-carried pay leg:

```pascard
program RedeemerVault;
params Context
purpose spending;
type Act = (Pay, Close);
begin
  case Context.Redeemer of
  Pay: begin
    require Context.Tx.SignedBy(Context.Redeemer.BytesField(0));
    require Context.Tx.ValuePaidToAtLeast(Context.Redeemer.BytesField(1), Context.Redeemer.IntField(2));
    accept
  end;
  Close: begin
    require Context.Validity.StartsAtOrAfter(Context.Redeemer.IntField(0));
    accept
  end
  end
end.
```

Sanctioned accessor list and slots (types must fit the slot):
`Context.Redeemer.BytesField(n)` → signer slots (`SignedBy`) and paid
beneficiary; `Context.Redeemer.IntField(n)` and `Context.Redeemer.Tag` →
validity deadlines (`StartsAtOrAfter`/`StartsAfter`) and the paid
minimum. Reading fields pins the tag's exact Constr arity to the highest
index read + 1; reading **only `Tag`** (no fields) pins the arity to
exactly 0 — a fielded Constr for such a tag rejects. Extra and missing
fields reject (fail-closed), as do a non-Constr redeemer and a payload
of the wrong type.

**DON'T** — a bare read as a policy (`require Context.Redeemer.Tag;` — no
Boolean-typed read exists; wrap it in a predicate), a read in a
wrong-typed slot (`SignedBy(Context.Redeemer.IntField(0))` — located
type error), a read as a `Sha256` digest (the preimage hashed IS the
redeemer), reading field `n` while shipping a Constr with a different
field count for that tag, or shipping a fielded Constr for a tag an arm
reads only through `Tag` (that arm declares arity 0). CountUnique `>=`
thresholds and comparisons between two reads remain inexpressible
(PAS-15(11)) — record them as capability gaps, never spell them.

---

### PAS-13 amendment text (for the register row)

Replace the DON'T sentence "constructor payload binding
(`Claim: begin … Redeemer.preimage … end`): the redeemer carries operands
only through these predicate checks" with: "…the redeemer carries operands
through these predicate checks and, since PAS-33, through typed
`Context.Redeemer.Tag` / `IntField(n)` / `BytesField(n)` operand reads;
free `Redeemer.<field>` bindings remain unattested." The hash-family
DON'T is unchanged.
