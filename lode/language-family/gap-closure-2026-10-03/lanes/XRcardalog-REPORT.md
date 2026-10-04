# XR-cardalog REPORT — the rewarding purpose boundary (reserved relation family)

Lane: **XR-cardalog** · Worktree `../cabol-xr-cardalog-gap01` · Branch
`family/xr-cardalog-gap01` (base = post-Q-R HEAD `2dd36f6f8`) · Work order
`work-orders/WO-XR-cardalog.md` (read from the controller repo) · Common laws
`work-orders/COMMON-LAWS.md` · Implementing worker: GLM-5.3-Flash · 2026-10-05.

## 1. Summary

Cardalog now has a sanctioned **rewarding** boundary: the reserved relation
family for the REWARDING script purpose head, shipped into the checked
`cardano_plutus_v3` registry (`src/cardalog/cardano_relations.ml`) by the
lane-I-L/V-L/D-L idiom — **zero grammar changes**, every new form is an
ordinary exact `pred` declaration plus ordinary goals on the pre-lock
checkable surface:

| Relation | Exact declaration | Reads |
|---|---|---|
| `reward_pubkey_credential/1` | `(payment_key_hash::out) is semidet` | the REWARDING ScriptInfo's stake credential, pubkey view |
| `reward_script_credential/1` | `(script_hash::out) is semidet` | the same credential, script view |
| `tx_pubkey_withdrawal/2` | `(payment_key_hash::in, integer::out) is semidet` | the withdrawals view keyed by a pubkey stake credential (the claimed lovelace) |
| `tx_script_withdrawal/2` | `(script_hash::in, integer::out) is semidet` | the same, script view |
| `withdrawal_count/1` | `(integer::out) is semidet` | the transaction-level withdrawals count |

The minimum surface of WO design constraint 2 is covered exactly: the reward
credential is read **typed** (per-kind views — a V3 stake credential is a
pubkey or a script credential, and the wrong-kind view has zero rows);
equality against a datum-declared credential is the CLG-10/CLG-20 quoted
typed constant fact join, bytewise on the decoded 28-byte payload; the
pubkey/stake-key predicate is the per-kind purpose head itself; the
withdrawals side is the presence probe (the keyed join through the reward
head), the lovelace quantity (the probe's Out amount — withdrawals are
lovelace-only, so no separate value probe is needed), and the count probe.
FAM-2 holds everywhere: the credential comes from the context fixture only;
a source fact defining any of the five relations is the located
`CLOG-E2508` reserved-definition refusal (tested).

Files touched (ACL `src/cardalog/`, `test/cardalog/`, + this report):

| File | Change |
|---|---|
| `src/cardalog/cardano_relations.ml` / `.mli` | the five relation kinds, signatures, validation/duplicate codes (`CLOG-E2660..E2689`), the `stake_credential` fixture type (`Pubkey_stake | Script_stake`), fixture laws (`CLOG-E2690..E2693`), materialization, table validation, explain lines, the `rewarding_boundary_fixture_row_identity` limitations field, `analyze_source ?reward_credential ?withdrawals` |
| `src/cardalog/reference_runtime.ml` | five `table_for_name` arms (match-only addition) |
| `test/cardalog/test_rewarding_boundary.ml` + dune stanza | new — 23 value-level tests (see §3) |
| `test/cardalog/test_ox_h11_installed_client.ml` | `cardano_relations.mli` digest re-pinned through the test's own pipeline (install + `Digest.string`), the I-L/D-L/T-L procedure; assertion strength unchanged |

Commits (on `family/xr-cardalog-gap01`):

1. `0808d666f` — gap-closure(xr): cardalog rewarding purpose boundary relations
2. `7df9a6c5d` — gap-closure(xr): rewarding boundary value-level tests (23 cases) + mli re-pin
3. (this commit) — lane report

## 2. Semantics table

| Form (surface spelling) | Arguments / types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `reward_pubkey_credential(P)` | `payment_key_hash::out` | the stake credential the REWARDING ScriptInfo pays, pubkey view | the `~reward_credential` fixture materializes exactly one typed Set row when it is `Pubkey_stake`, canonicalized to the decoded 28-byte payload; goals bind it like any semidet context view (`own_script_hash` precedent) | wrong kind or non-rewarding/absent context → zero rows → the clause fails (fail-closed, never a fabricated identity); wrong-shape declarations `CLOG-E2660..E2664`; duplicate `CLOG-E2665`; fixture without the exact declaration `CLOG-E2690`; malformed fixture payload `CLOG-E2513` |
| `reward_script_credential(S)` | `script_hash::out` | the same credential, script view | as above for `Script_stake` | codes `CLOG-E2666..E2670`, duplicate `CLOG-E2671`; otherwise as above |
| `tx_pubkey_withdrawal(P, A)` | key `payment_key_hash::in` (ground literal or the reward-head variable), `integer::out` | the lovelace the tx withdraws to that stake key | the validated `~withdrawals` fixture rows split by kind; the ground In key selects by bytewise payload equality (at most one row per credential — a map) | unground key blocks the schedule (`CLOG-E2301`); absent withdrawal → no row (the presence probe fails); codes `CLOG-E2672..E2676`, duplicate `CLOG-E2677` |
| `tx_script_withdrawal(S, A)` | key `script_hash::in`, `integer::out` | the script-credential twin | as above | codes `CLOG-E2678..E2682`, duplicate `CLOG-E2683` |
| `withdrawal_count(N)` | `integer::out` | the number of withdrawals in the transaction | one row `[Integer count]` materialized from the supplied fixture (pubkey + script rows counted together; duplicates rejected at analyze so count = map size) | absent fixture → zero rows (no default count, the `tx_validity_end` law); an explicitly empty map counts zero; codes `CLOG-E2684..E2688`, duplicate `CLOG-E2689` |

Fixture law (analyze-time, located at the declaring family relation's
statement): a withdrawal amount must be non-negative (`CLOG-E2692`); the
withdrawals map carries each stake credential at most once (`CLOG-E2693`;
equal payloads under different kinds are distinct stake credentials and stay
legal); a `~reward_credential` fixture without the exact
`reward_pubkey_credential`/`reward_script_credential` declaration is
`CLOG-E2690`; a `~withdrawals` fixture without at least one of
`tx_pubkey_withdrawal`/`tx_script_withdrawal`/`withdrawal_count` declared is
`CLOG-E2691`. All five codes' blocks (`E2660..E2693`) were verified unused
repo-wide before assignment.

**Design-constraint compliance.**

- *Carrier ("a reserved relation family for the rewarding purpose head")*:
  the checked registry — the exact idiom the WO names, matching I-L/V-L/D-L.
  The locked route is untouched: a `rewarding_script(...)` head constructor
  there is still the QR-banked located refusal (`test_locked_route.ml` pins
  the non-spending purpose class; flipping banked tests is forbidden), so
  the locked-surface in-head spelling stays a recorded CLG-15 pending-route
  row (see §7).
- *Fail-closed*: wrong-purpose (a spending context has no reward fixture —
  zero rows, the policy fails) and wrong-kind (a pubkey fixture against the
  script view) are both tested value-level; malformed fixtures reject
  located at analyze.
- *Additive-only*: zero grammar/lexer changes; the corpus sweep is
  exit-identical per row to the qr-final reference (§5); the full-tree
  failure set is exactly the recorded base set (§3).

## 3. Test evidence

All commands serialized (`-j 1`, shared dune cache, `DUNE_CACHE=enabled`),
run in this lane at the lane HEAD.

- **Build**: `DUNE_CACHE=enabled direnv exec . dune build -j 1` → **exit 0**.
  (`dune build @install -j 1` → exit 0, for the digest re-pin.)
- **New suite**: `DUNE_CACHE=enabled direnv exec . dune exec
  test/cardalog/test_rewarding_boundary.exe` → `Ran: 23 tests in: 0.12
  seconds. OK`. Coverage: (a) check-positive minimal modules for all five
  relations; (b) value-level accept/reject — the reward head binds the
  pubkey/script stake credential (asserted `External_typed` provenance), the
  wrong kind has zero rows, the same policy accepts under a rewarding
  fixture set and rejects under a spending-shaped context, the
  datum-declared credential join is bytewise (uppercase spelling joins a
  lowercase payload) and a mismatch rejects, keyed withdrawal probes bind
  the claimed lovelace and fail when the credential is not withdrawn,
  `withdrawal_count` counts mixed rows, counts an explicitly empty map as
  zero, and materializes zero rows for an absent fixture; (c) located
  diagnostics — the full five-code signature matrix for
  `reward_pubkey_credential` at exact spans (`CLOG-E2660`@2:6,
  `E2661`@2:31, `E2662`@2:49, `E2663`@2:57, `E2664`@2:65), arity pins for
  the other four (`E2666`/`E2672`/`E2678`/`E2684`@2:6), keyed-mode
  `E2674`@2:45, determinism `E2687`@2:40, fixture-without-declaration
  `E2690`/`E2691`@1:1, negative amount `E2692`, duplicate credential
  `E2693`, malformed fixture width `CLOG-E2513`, cross-kind variable
  `CLOG-E2004` ("previously used as payment_key_hash"), unground In key
  `CLOG-E2301`@4:33; (d) the residual route on concrete V3 ScriptContext
  data: `purpose(rewarding).` compiles to a residual artifact (`Backend
  artifacts residual_mode = Residual`); the Rewarding ScriptContext
  (`ScriptInfo = Constr 2 [pubkey credential]`) **accepts**; the Spending
  ScriptContext **rejects** (the wrong-purpose case); a malformed Rewarding
  ScriptInfo (wrong field count) **rejects** fail-closed.
- **Whole directory, forced** (the QR round-2 ruling's gate):
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force test/cardalog/`
  → **exit 0**, zero `FAILED`/`Error` lines, 58 per-runner `OK` blocks —
  including `ox-h11-installed-client` (`Ran: 2 tests … OK`) with the
  re-pinned digest and the new rewarding suite (`Ran: 23 tests … OK`).
- **Full tree**: `DUNE_CACHE=enabled direnv exec . dune test -j 1` → exit 1
  with **exactly the recorded 13-signature base set**
  (`lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`):
  `a4g-fc05-residual:12`, `constant provenance:6`, `constant provenance:7`,
  `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15` — **no new failing signature**. Every failing suite
  lives outside this lane's ACL (`test/backend`, `test/pascard`,
  `test/adabasic`, the Blaster tree); the cardalog ACL is fully green under
  `--force` above.

## 4. Fixture pin check

`shasum -a 256` before (lane start) and after (lane HEAD) — **identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, before → after — **identical at every row** (real CLIs, direct
`dune exec` of the built executables; `dune exec cabol` resolves to a PATH
banner tool in this nix shell, so the executables were run by path):

| Command | Before | After |
|---|---|---|
| `cabol.exe parse …cabol` | 0 — `Successfully parsed … Contract: FAMILY-VESTING-CLAIM` | 0 — identical |
| `pascard_main.exe parse …pascard` | 0 — `validators: 1 … purpose: SPENDING` | 0 — identical |
| `adabasic_main.exe parse …abas` | 0 — `adabasic parse exit: 0` | 0 — identical |
| `karda_main.exe check …karda` | 0 — `ok: …` | 0 — identical |
| `cardalog_main.exe check …clog` | 0 — `cardalog.locked.manifest.v1` manifest | 0 — identical manifest |

**Honest baseline note.** COMMON-LAWS' "exit 1 expected" route table is the
campaign's *pre-Q-R* baseline; this lane's branch point is the post-Q-R HEAD
(`2dd36f6f8`), where all five QR lanes have merged and every locked fixture
is accepted by its own route (each QR lane flipped exactly its own language:
QRcabol §0, QRkarda §4, QRcardalog §4). The pin this lane preserves is the
post-Q-R behavior above — recorded before any edit and re-verified identical
after.

## 5. Sweep delta check (WO constraint 4c)

`python3 scripts/test/family/route_sweep.py --langs cardalog --out
/tmp/xr-sweep.jsonl` → **exit 0**:

```
sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0
  cardalog  HOLD 154  IMPROVE   0  REGRESS   0
```

Compared per row against the WO-named reference
`sweep-qr-final-reverification.jsonl` (154 cardalog rows):

- **Per-row `current_exit`: zero diffs** — the reference's 134 × exit 0 and
  20 × exit 1 are reproduced exactly at this HEAD. Zero REGRESS.
- The *verdict labels* differ (reference IMPROVE 134/HOLD 20 vs this run
  HOLD 154) because the qr-final stage recorded the 134 flips **into
  `coverage.jsonl`** (commit `2dd36f6f8`, "516 flip to accepted"), so the
  sweep now classifies those rows HOLD (recorded state = accepted = current
  exit 0). Bookkeeping, not behavior: the exits are the evidence.

A proactive corpus grep found zero occurrences of the five new reserved
names in `examples/corpus-idiomatic/` (withdrawals appear only inside `%`
comments), so no corpus row could regress by reserved-name takeover — and
none did.

## 6. GAP-class retirement claim

- Census class **`withdrawals/rewarding views`** (GAP-ANALYSIS-2026-10-02
  §1 item 7: 224 limitation-bullet hits; §2 cross-cutting gap 1
  "Non-spending purposes": "rewarding/certifying/voting/proposing have no
  boundary in any language — every oracle-reward, governance, and staking
  row records these legs as untranslatable purpose gaps"; §9 backlog P1
  "Non-spending purposes (rewarding first)"): **the rewarding half is
  narrowed for cardalog** — the lane ships the class's vocabulary: the
  reward-recipient read (both credential kinds, typed), bytewise credential
  equality against a datum-declared constant, the withdrawals presence
  probe, the claimed-lovelace quantity, and the transaction-level count.
  What remains open: (a) the public CLI lowering route (the relations check
  and execute in the reference model; residual UPLC lowering stays the
  module's recorded `Deferred` — the same A6 boundary every W1/W2 lane
  recorded); (b) the locked-surface in-head spelling
  (`rewarding_script(...)` as a schema constructor) — still the QR-banked
  rejection; (c) the certifying/voting/proposing halves (other lanes).
- Register row narrowed: CLG-15's "no non-spending purpose constructors"
  (cardalog) no longer holds for rewarding at the checked-relation level
  (§7 amendment).
- **LIMITATIONS-bullet shape unblocked**: "the withdrawals VIEW" bullets
  (reward recipient + claimed amount + presence/count) can now record the
  sanctioned spellings as `accepted-pending-route` (A6) instead of
  "untranslatable purpose gap", exactly as V-L/I-L/D-L did for their
  classes.

## 7. Uncertainties / findings

1. **`withdrawal_count` is `semidet`, not `det` (design decision,
   discovered by test).** The first draft declared it `det`; the executor's
   det-row-count law then turned an absent withdrawals fixture into
   `CLOG-E2616` ("det matched 0 rows … requires exactly 1") at execution —
   an error class, not a clause failure. Every other absent-fixture view in
   the registry fails closed silently (`tx_validity_end`'s zero-rows law,
   T-L), so the shipped relation is `semidet`: absent fixture → zero rows →
   the clause fails; a supplied fixture yields exactly one row. Recorded
   here because the WO's "count probe" reads naturally as det; the det
   spelling remains available to policies through `count/2`-style goals
   only where a bound enumeration exists (CLG-11), which the keyed
   withdrawals probes are not.
2. **The residual purpose gate predates this lane.** `purpose(rewarding).`
   already gated always-accept residuals on the GEN-10 surface
   (`family_ports.ml` `guard_of_kernel_purpose` → `Guard_rewarding`;
   `cardano_purpose_of_term` accepts the atom). Test group (d) is **new
   evidence**, not new surface: it pins rewarding-accepts /
   spending-rejects / malformed-ScriptInfo-rejects on concrete V3
   ScriptContext data, which no prior test did for Rewarding specifically
   (GEN-10 tested certifying/proposing; GEN-7 recorded the typed-route skip
   this lane's registry relations now close).
3. **Credential canonicalization follows the I-L contract, not V-L's.**
   Reward-head and withdrawal-row credential values canonicalize to the
   decoded 28-byte payload, so quoted typed constants join bytewise
   (tested: uppercase spelling joins a lowercase fixture). The V-L
   `payment_key_hash` party columns keep the raw-string contract (I-L
   finding 3's recorded asymmetry); this lane did not touch V-L's tables.
4. **Locked surface unchanged.** A `rewarding_script(...)` locked-head
   constructor remains the QR-banked located refusal
   (`test_locked_route.ml`, `CLOG-E3007` class); the WO's carrier is the
   registry family, and flipping banked locked-route pins is outside this
   lane's mandate. A future route-landing lane can extend the locked schema
   on top of this family (§7 proposal records the boundary).
5. **Baseline route exits are the post-Q-R acceptance** (§4 note) — the
   COMMON-LAWS exit-1 table predates the QR merges; recorded with evidence
   so the reviewer does not misread the all-zero exits as a pin break.
6. **`dune exec cabol` pitfall (environment finding).** In this nix dev
   shell `dune exec cabol …` resolves to a PATH banner tool ("CABOL
   Development Environment", exit 0), not the compiler CLI; the pin runs
   `dune exec ./src/cabol.exe …` (and the sibling `*_main.exe` paths)
   instead. No repo change needed; noted for future lanes writing route
   pins.
7. **No codegen impact.** The relations are reference-model semantics with
   no public-CLI lowering change (the module's residual lowering stays
   `Deferred`), so per COMMON-LAWS the `make test-golden-uplc` /
   `make compile-examples` gates are not triggered (the WO flags no
   codegen impact); the forced full-ACL run includes the golden/CLI suites
   unchanged and green.
8. **Design alternatives rejected.** (a) A union-typed
   `reward_credential/1` — the registry has no union nominal; per-kind
   views are the typed reading and make the wrong-kind case a plain
   failure. (b) Out-keyed withdrawal enumerations
   (`tx_pubkey_withdrawal(pkh::out, …)`) — the Out-freshness law
   (`CLOG-E2009`) makes them unable to state the reward join (the exact
   I-L finding); In-keyed probes are the policy shape. (c) Extending the
   residual narrowing surface's `purpose()` wiring — that surface records
   spending/minting only and is not the WO-named carrier.

## 8. REGISTER PROPOSAL

Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files).

Amendment to the **CLG-15** gap row (the cardalog bullet in the per-language
gap list):

> **CLG-15 amendment (X-R, 2026-10-05) — rewarding purpose boundary
> (pending-route, checked in the reference model).** The "no non-spending
> purpose constructors" gap no longer holds for the REWARDING half at the
> checked relation level: the imported `cardano_plutus_v3` set carries the
> reserved rewarding family `reward_pubkey_credential/1`,
> `reward_script_credential/1`, `tx_pubkey_withdrawal/2`,
> `tx_script_withdrawal/2`, and `withdrawal_count/1` (rule CLG-22 below).
> The locked-surface in-head spelling (`rewarding_script(...)` beside
> `spending_script(...)` in a `script_context` head) is still the QR-banked
> located refusal — pending-route, unchanged.

New rule (numbering continues the register's CLG-21):

````markdown
### CLG-22 — The rewarding purpose boundary: the stake credential and the
withdrawals view (checked relations, pending-route)

**DO** state a REWARDING policy with the reserved rewarding family — each
relation is an exact registry-enforced declaration, and the reward
credential comes from the transaction context only (FAM-2), never a
literal:

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred reward_pubkey_credential(payment_key_hash::out) is semidet.
pred tx_pubkey_withdrawal(payment_key_hash::in, integer::out) is semidet.
pred beneficiary(payment_key_hash::in) is semidet.
beneficiary("3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c").
pred claim(integer::out) is semidet.
claim(A) :- reward_pubkey_credential(P), beneficiary(P),
            tx_pubkey_withdrawal(P, A), A >= 2000.
```

- The purpose head is **per credential kind**:
  `reward_pubkey_credential(P)` binds the stake credential the REWARDING
  ScriptInfo pays when it is a pubkey credential;
  `reward_script_credential(S)` (`script_hash::out`, semidet) is the
  script twin. The wrong kind has **no row** — the policy fails closed, it
  never re-types a credential.
- Equality against a datum-declared credential is the CLG-10 fact join
  over a quoted typed constant; the join is **bytewise** on the decoded
  28-byte payload (uppercase and lowercase hex spellings are the same
  credential; `payment_key_hash` and `script_hash` never span one
  variable, CLOG-E2004).
- The withdrawals view is keyed, not enumerated:
  `tx_pubkey_withdrawal(P, A)` / `tx_script_withdrawal(S, A)` (In
  credential, Out integer lovelace, semidet — the withdrawals map holds at
  most one entry per stake credential) give the presence probe and the
  claimed lovelace in one goal; `withdrawal_count(N)` (`integer::out`,
  semidet) is the transaction-level count. An absent fixture (a
  non-rewarding context, or no withdrawals in the context model)
  materializes zero rows for every view — no default credential, amount,
  or count.

**DON'T** define any of the five relations in source (facts or rule heads
are the located `CLOG-E2508` reserved-definition refusal — the reward
identity is never fabricated), DON'T call a keyed withdrawal probe with an
unbound In credential (the `CLOG-E2301` scheduling refusal — bind it from
the reward head or a quoted constant first), DON'T expect a
`rewarding_script(...)` head constructor on the locked route (still the
located non-spending-purpose refusal there; the family is the checked
route's spelling), and DON'T demand a `det` count over the withdrawals
view — `withdrawal_count/1` is semidet and an absent context fails the
clause, it never reports a default 0. Status: checked and
reference-executed; **not yet lowered by a public CLI route** — artifacts
using the family are `accepted-pending-route` (A6).
````

— XR-cardalog lane worker (GLM-5.3-Flash), 2026-10-05.
