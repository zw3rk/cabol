# ML REPORT — the minting purpose boundary (reserved relation family)

Lane: **ML** (cardalog minting) · Worktree `../cabol-ml-res01` · Branch
`family/ml-res01` (base = controller HEAD at dispatch `b23ed9314`, ≥ the
R2-exit `5fde2b05d`, includes WO-R3-ML) · Work order
`lode/language-family/residual-closure-2026-10-05/work-orders/WO-R3-ML.md` ·
Common laws `work-orders/COMMON-LAWS.md` · Implementing worker:
GLM-5.3-Flash · 2026-10-08.

## 1. Summary

Cardalog now has a sanctioned **minting** boundary on the X-R pattern
(CLG-22's rewarding idiom is the template): the reserved relation family
for the MINTING script purpose head, shipped into the checked
`cardano_plutus_v3` registry (`src/cardalog/cardano_relations.ml`) with
**zero grammar changes** — every new form is an ordinary exact `pred`
declaration plus ordinary goals on the pre-lock checkable surface:

| Relation | Exact declaration | Reads |
|---|---|---|
| `mint_policy_id/1` | `(currency_symbol::out) is semidet` | the PolicyId the MINTING ScriptInfo carries (the purpose head; identity-from-context only, FAM-2) |
| `tx_mint_asset/3` | `(currency_symbol::in, token_name::out, integer::out) is nondet` | the keyed mint view: the assets minted under a ground policy (names and quantities; a negative quantity is a burn) |
| `mint_asset_count/1` | `(integer::out) is semidet` | the transaction-level count of distinct minted assets (the mint map size) |

WO mission coverage:

1. **Minting-head skeleton** — the module declares the minting purpose
   through the exact reserved `mint_policy_id/1` declaration, and the
   checked route validates it (registry signature enforcement at the
   declaring span, exactly as CLG-22's rewarding views landed).
   Wrong-purpose clauses reject: a minting policy under a spending-shaped
   context (no minting fixtures) materializes zero rows for every family
   view — the clause fails, the validator rejects (tested value-level on
   concrete fixtures and on the GEN-10 residual route); malformed uses of
   the family (wrong arity/type/mode/determinism/multiplicity, malformed
   fixture shapes, unground In keys) are **located** diagnostics at exact
   spans (tested).
2. **The policy leg** — mint views: the asset name (`token_name`) and
   quantity views ride the keyed `tx_mint_asset/3`; the count probe
   (`mint_asset_count/1`) is the CLG-11-natural transaction-level count
   over minted assets (the X-R `withdrawal_count/1` twin); the V-L
   unkeyed `tx_mint/3` enumeration is untouched and shares the same mint
   map (tested together). Identity from context only (FAM-2): a source
   fact defining any family relation is the located `CLOG-E2508`
   reserved-definition refusal (tested). Fail-closed on malformed
   ScriptInfo shapes: fixture-level (a policy id fixture that is not
   exactly 56 hex is the located `CLOG-E2513`) and chain-level (a
   Minting ScriptInfo with a wrong field count rejects fail-closed on
   the residual route — tested).
3. **Compile stays CLOG-LOCKED-ROUTE** — compile is untouched; the
   locked surface (`src/cardalog/locked_surface.ml`) is untouched; a
   `minting_script(...)` locked-head constructor remains the QR-banked
   located refusal (CLG-21's non-spending-purpose class, unchanged), and
   `cardalog compile` still refuses locked modules (CLG-25). The lane's
   terminal state for lowering is the **recorded posture, already
   banked** — this report records it, no compile code changed.

The unkeyed mint enumeration `tx_mint/3` already existed (V-L, CLG-15
amendment); the new family is the minting-purpose-shaped half: the head
identity, the policy-keyed view, and the count.

Files touched (ACL `src/cardalog/`, `test/cardalog/`, + this report):

| File | Change |
|---|---|
| `src/cardalog/cardano_relations.ml` / `.mli` | the three relation kinds, exact signatures, validation/duplicate codes (`CLOG-E2961..E2978`), the `CLOG-E2979` minting-policy fixture pairing guard, the mint-map fixture pairing widened to the family (banked `CLOG-E2512` code kept), materialization (head row; keyed view sharing the mint fixture; distinct-key count), `typed_tuple_matches` arms, table re-verification, the `minting_boundary_fixture_row_identity` limitation + explain line, `analyze_source ?minting_policy` |
| `src/cardalog/reference_runtime.ml` | three `table_for_name` arms (match-only addition) |
| `test/cardalog/test_minting_boundary.ml` + dune stanza | new — 22 value-level tests (see §3) |
| `test/cardalog/test_ox_h11_installed_client.ml` | `cardano_relations.mli` digest re-pinned through the test's own pipeline (`dune build @install`, md5 of the installed mli; verified `installed == source`), the I-L/D-L/T-L/XR procedure; assertion strength unchanged |

Commits (on `family/ml-res01`):

1. `13e984adf` — residual-closure(ML): cardalog minting purpose boundary relations
2. `fe0add137` — residual-closure(ML): minting boundary value-level tests (22 cases) + mli digest re-pin
3. (this commit) — lane report

## 2. Semantics table

| Form (surface spelling) | Arguments / types | Return | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `mint_policy_id(P)` | `currency_symbol::out` | the PolicyId the MINTING ScriptInfo carries | the `~minting_policy` fixture materializes exactly one typed Set row, canonicalized to the decoded payload (the same value a quoted `currency_symbol` literal decodes to); goals bind it like any semidet context view (`own_script_hash`/`reward_*_credential` precedent) | absent fixture (non-minting/absent context) → zero rows → the clause fails (fail-closed, never a fabricated policy id); wrong-shape declarations `CLOG-E2961..E2965`; duplicate `CLOG-E2966`; fixture without the exact declaration `CLOG-E2979`; malformed fixture width `CLOG-E2513` |
| `tx_mint_asset(P, T, Q)` | policy `currency_symbol::in` (ground literal or the `mint_policy_id` head variable), `token_name::out`, `integer::out` | the assets minted under that policy: names and quantities (a negative quantity is a burn — the V-L mint law) | shares the `~mint` mint-map fixture with `tx_mint` (same rows, validated by the shared `CLOG-E2513` width law); the ground In key selects by bytewise decoded-payload equality | unground key blocks the schedule (`CLOG-E2301`); a policy with no minted assets → no row (the presence probe fails); wrong-shape declarations `CLOG-E2967..E2971`, duplicate `CLOG-E2972` |
| `mint_asset_count(N)` | `integer::out` | the number of distinct minted assets in the transaction | one row `[Integer count]` materialized from the supplied `~mint` fixture — the distinct decoded (currency symbol, token name) key count, computed from the fixture itself (independent of which views are declared), so a repeated spelling never inflates it | absent fixture → zero rows (no default count, the `withdrawal_count`/`tx_validity_end` law); an explicitly empty map counts zero; when `tx_mint` is declared, a repeated key still refuses at table validation (`CLOG-E2588`) before execution; wrong-shape declarations `CLOG-E2973..E2977`, duplicate `CLOG-E2978` |

Fixture law (analyze-time, located): a `~minting_policy` fixture is
exactly 56 hex (28 bytes) or `CLOG-E2513`; a `~minting_policy` fixture
without the exact `mint_policy_id` declaration is `CLOG-E2979` (located
at the program's declaration span, the XR `CLOG-E2690` analog); the
`~mint` fixture (V-L's existing mint map) is admissible when ANY of
`tx_mint` / `tx_mint_asset` / `mint_asset_count` is declared, and the
none-of-three rejection keeps the banked `CLOG-E2512` code and span, with
the message naming the family (disclosed in §7.3). All fifteen
signature-block codes (`E2961..E2978`) plus `E2979` were verified unused
repo-wide, including `lode/`, before assignment (scan for
`CLOG-E2961..E2999`: zero hits).

**Design-constraint compliance.**

- *Carrier ("a reserved relation family for the minting purpose head" on
  the X-R pattern)*: the checked registry — the exact CLG-22 idiom. The
  locked route is untouched (§7.4).
- *FAM-2*: the policy id comes from the context fixture only; a source
  fact defining any of the three relations is the located `CLOG-E2508`
  reserved-definition refusal (tested at 2:1).
- *Fail-closed wrong-purpose*: a spending-shaped context (no minting
  fixtures) leaves every family view at zero rows — the same policy
  module accepts under a minting fixture set and rejects without (tested
  value-level and on the residual route).
- *Additive-only*: zero grammar/lexer changes; locked surface untouched;
  the cardalog corpus sweep is exit-identical per row to the base run AND
  to `sweep-r2-final.jsonl` (§5); the full-tree failure set is exactly
  the recorded 17-signature base (§3). A corpus grep found zero
  occurrences of the three new reserved names in
  `examples/corpus-idiomatic/` (and none in any `.clog` under
  `examples/family/`, `test/`, `src/` outside the new test), so no corpus
  row could regress by reserved-name takeover — and none did.

## 3. Test evidence

All commands serialized (`-j 1`, shared dune cache, `DUNE_CACHE=enabled`,
`direnv exec .`), run in this lane at the lane HEAD.

- **Build**: `dune build -j 1` → **exit 0**. (`dune build @install -j 1`
  → exit 0, for the digest re-pin.)
- **New suite**: `dune exec test/cardalog/test_minting_boundary.exe` →
  `Ran: 22 tests in: 0.12 seconds. OK`. Coverage: (a) check-positive
  minimal modules for all three relations; (b) value-level
  accept/reject — the mint head binds the policy id (asserted
  `External_typed` provenance), the keyed view yields the head policy's
  assets and only those (another policy's assets reject), a ground
  policy literal keys the view, burn quantities materialize, the count
  is the map size with decoded-key dedup (an uppercase-spelling repeat
  of the same key counts once), an explicitly empty map counts zero,
  absent fixtures leave every view at zero rows, the wrong-purpose case
  (the same module under a spending-shaped context) rejects, the policy
  id joins a quoted `currency_symbol` constant bytewise (uppercase
  spelling, lowercase fixture payload) and a mismatch rejects, `tx_mint`
  and the keyed view share one mint map, FAM-2 refuses a source
  `mint_policy_id/1.` fact at 2:1; (c) located diagnostics — the full
  five-code signature matrix for `mint_policy_id` at exact spans
  (`CLOG-E2961`@2:6, `E2962`@2:21, `E2963`@2:38, `E2964`@2:46,
  `E2965`@2:54), arity pins for the other two (`E2967`/`E2973`@2:6),
  keyed-mode `E2969`@2:37, determinism `E2976`@2:40,
  fixture-without-declaration `E2979`/`E2512`@1:1 (the E2512 message
  names `tx_mint_asset`), malformed fixture width `CLOG-E2513`
  (message: "must be exactly 56 hexadecimal characters"), cross-nominal
  variable `CLOG-E2004`, unground In key `CLOG-E2301`@4:29; (d) the
  residual route on concrete V3 ScriptContext data:
  `purpose(minting).` compiles to a residual artifact (`Backend
  artifacts residual_mode = Residual`); the Minting ScriptContext
  (`ScriptInfo = Constr 0 [policy bytes]`, with a real nested-Map mint
  value) **accepts**; the Spending ScriptContext **rejects** (the
  wrong-purpose case); a malformed Minting ScriptInfo (zero fields)
  **rejects** fail-closed.
- **Whole directory, forced** (the QR round-2 ruling's gate):
  `dune test -j 1 --force test/cardalog/` → **exit 0**, zero
  `FAILED`/`Error` lines, 60 per-runner `OK` blocks — including
  `test_ox_h11_installed_client` (`Ran: 2 tests … OK`) with the
  re-pinned digest, the new minting suite (`Ran: 22 tests … OK`), and
  the sibling rewarding suite (`test_rewarding_boundary`, `Ran: 23
  tests … OK` — the XR boundary is unaffected).
- **Full tree**: `dune test -j 1` → exit 1 with **exactly the recorded
  17-signature base set**
  (`lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`):
  `a4g-fc05-residual:12`, `adabasic-installed-api:0/1/8`,
  `constant provenance:6/7`, `CPS producer seams:0/1/10/11/12/13`,
  `flagship-envelope:5`, `lsp_compile_helper:5`,
  `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`,
  `threshold-v2:15`. Machine diff of the observed signature set against
  the record: **IDENTICAL, 0 NEW** (extracted with
  `sed -E 's/^Error: (.+):([0-9]+):.*/\1:\2/' | sort -u` over the run
  log, `diff` against the record's first 17 lines → empty). The rerun
  discriminator was not triggered: there is no out-of-record signature
  to classify as flake-vs-real. Every failing suite lives outside this
  lane's ACL; the cardalog ACL is fully green under `--force` above.

## 4. Fixture pin check

`shasum -a 256` before (lane start) and after (lane HEAD) — **identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route behavior at this lane's base (the post-Q-R record, as amended by
COMMON-LAWS' campaign-base note): the five locked fixtures PASS their
routes. Route exits and stdout, before → after — **identical at every
row** (real CLIs, the built executables run by `_build/default/…` path;
in this nix shell `dune exec cabol` resolves to a PATH banner tool, the
XR report's recorded pitfall):

| Command | Before | After |
|---|---|---|
| `cabol.exe parse …cabol` | 0 — `Successfully parsed … Contract: FAMILY-VESTING-CLAIM` | 0 — byte-identical stdout |
| `pascard_main.exe parse …pascard` | 0 — `name: FamilyVestingClaim …` | 0 — byte-identical |
| `adabasic_main.exe parse …abas` | 0 — `contract: FamilyVestingClaim …` | 0 — byte-identical |
| `karda_main.exe check …karda` | 0 — `ok: …` | 0 — byte-identical |
| `cardalog_main.exe check …clog` | 0 — `cardalog.locked.manifest.v1` manifest | 0 — byte-identical manifest |

## 5. Sweep delta check (WO constraint: 154 rows hold)

`python3 scripts/test/family/route_sweep.py --langs cardalog`:

- At the lane base (before any edit), out to `/tmp/ml-base-sweep.jsonl`:
  `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0 / cardalog HOLD 154
  IMPROVE 0 REGRESS 0`.
- At the lane HEAD, out to `/tmp/ml-post-sweep.jsonl`: **`sweep: 154
  rows HOLD 154 IMPROVE 0 REGRESS 0`** — 0 REGRESS, the WO gate.
- Per-row `current_exit` comparison (scripted): post vs base run —
  **zero diffs**; post vs the WO-named reference
  `sweep-r2-final.jsonl` (154 cardalog rows) — **zero diffs** (the
  reference's recorded exits are reproduced exactly at this HEAD). This
  also pins L1's strict-`<` rows: every recorded exit-1 refusal row
  refused identically after the lane's changes.

## 6. Purpose-boundary retirement claim

- Census class **"Non-spending purposes"** (gap-closure GAP-ANALYSIS
  cross-cutting gap; R3 wave 1's target): **the minting half is closed
  for cardalog at the checked-relation level** — the purpose-head
  identity read (FAM-2), the policy-keyed minted-asset view (names,
  quantities, burns), and the transaction-level count. Combined with
  X-R's rewarding half (CLG-22), two of the four remaining purposes now
  have sanctioned cardalog vocabulary.
- What remains open: (a) the public CLI lowering route — the family
  checks and reference-executes; residual UPLC lowering for locked
  modules stays the CLG-25 recorded-with-design posture (untouched by
  law); (b) the locked-surface in-head spelling (`minting_script(...)`
  beside `spending_script(...)`) — still the QR-banked located refusal,
  pending-route, unchanged; (c) the certifying/voting/proposing halves
  (the residual surface's purpose gate itself wires spending/minting
  only, `src/cardalog/residual_sc_surface.ml:902-907`).

## 7. Uncertainties / findings

1. **`mint_asset_count/1` is `semidet`, not `det`** — the X-R finding 1
   applies verbatim: a `det` count would turn an absent fixture into the
   `CLOG-E2616` error class instead of a fail-closed clause failure; the
   shipped relation is `semidet` (absent fixture → zero rows; supplied
   fixture → exactly one row). An explicitly empty map counts zero.
2. **The count reads the fixture, not the keyed table.** First draft
   computed the count from the `tx_mint_asset` table; the tests caught
   it (count declared without the keyed view → 0). Shipped: the count
   derives from the mint fixture's distinct decoded (currency symbol,
   token name) keys, independent of which views are declared — the map
   reading. When `tx_mint` is also declared, the V-L duplicate-key law
   (`CLOG-E2588`) still refuses a repeated key at table validation
   before execution; when it is not, the dedup keeps the count honest by
   construction.
3. **The banked `CLOG-E2512` mint pairing message widened.** The
   `~mint` fixture pairing guard now admits the whole family (any of
   `tx_mint` / `tx_mint_asset` / `mint_asset_count`); the
   none-of-three case keeps the banked code and span, and the message
   changed from "provided tx_mint fixture has no exact declaration" to
   "provided tx_mint fixture has no exact tx_mint / tx_mint_asset /
   mint_asset_count declaration". Same code, same span, same
   accept/reject verdicts for every previously-checkable program (the
   newly-admitted shapes did not exist before this lane); no test pins
   the old message (forced ACL run green). Disclosed for the reviewer.
4. **The residual purpose gate validates tag + exact field count; the
   payload bytestring decode is the policy-binding legs' demand.** The
   group-(d) malformed-ScriptInfo pin is the zero-field case (rejected
   fail-closed). A purpose-only always-accept skeleton accepts a
   Minting ScriptInfo whose single field is not a bytestring — the
   bytestring decode (`PUnBData`, `src/cps/transform.ml:5467-5477` for
   the CPS preamble) fires when a leg binds the policy (the A4G
   `with_minting_policy` guard, `src/backend/residual_sc_fragment.ml:3206`).
   Recorded as the gate's scope, not pursued: extending the purpose-only
   skeleton to decode the payload would change banked residual-route
   behavior outside this lane's mission.
5. **Locked surface unchanged.** A `minting_script(...)` locked-head
   constructor remains the QR-banked located refusal (CLG-21's
   non-spending-purpose class); the WO's carrier is the registry family
   and WO design constraint 3 forbids touching compile. The locked
   route's existing `tx_mint/3` (V-L) is untouched.
6. **Quoted-literal atoms canonicalize to the decoded payload** on the
   typed route: the tests pin that quoted `currency_symbol`/`token_name`
   constants and fixture rows join bytewise (uppercase spellings join
   lowercase payloads). No source change — evidence only.
7. **No codegen impact.** The relations are reference-model semantics
   with no public-CLI lowering change, so the `make test-golden-uplc` /
   `make compile-examples` gates are not triggered (the WO flags no
   codegen impact); the forced full-ACL run includes the golden/CLI
   suites unchanged and green.
8. **Design alternatives rejected.** (a) A new `~minted` fixture for the
   keyed view — would fork the mint map into two truths; the family
   rides V-L's one `~mint` fixture (the XR withdrawals pattern: one
   fixture, keyed + count views). (b) Widening V-L `tx_mint`'s policy
   column to dual-mode — pinned declarations (`CLOG-E2568..E2572`) and
   the additive law forbid it; the In-keyed probe is the policy shape
   (the I-L/XR finding). (c) A `det` count — finding 1. (d) Extending
   `locked_surface.ml`'s `imported_relations` with the family — X-R
   deliberately did not extend the locked surface for rewarding; the
   locked route's non-spending refusal is the recorded posture (finding
   5), and adding minting-head relations there would soften the CLG-21
   bank.

## 8. REGISTER PROPOSAL

Verbatim-ready for
`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md`
(controller applies; this lane does not edit register files).

Amendment to the **CLG-15** gap row (the cardalog bullet in the
per-language gap list):

> **CLG-15 amendment (M-L, 2026-10-08) — minting purpose boundary
> (pending-route, checked in the reference model).** The "no non-spending
> purpose constructors" gap no longer holds for the MINTING half at the
> checked relation level: the imported `cardano_plutus_v3` set carries
> the reserved minting family `mint_policy_id/1`, `tx_mint_asset/3`, and
> `mint_asset_count/1` (rule CLG-26 below). The locked-surface in-head
> spelling (`minting_script(...)` beside `spending_script(...)` in a
> `script_context` head) is still the QR-banked located refusal —
> pending-route, unchanged.

New rule (numbering continues the register's CLG-25; **CLG-26 verified
free at this lane's fork** — the register carries CLG-01..CLG-25 plus
the recorded CLG-20 collision; the controller owns final numbers if
same-stage siblings race):

````markdown
### CLG-26 — The minting purpose boundary: the policy id and the keyed
mint view (checked relations, pending-route)

**DO** state a MINTING policy with the reserved minting family — each
relation is an exact registry-enforced declaration, and the policy id
comes from the transaction context only (FAM-2), never a literal:

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred mint_policy_id(currency_symbol::out) is semidet.
pred tx_mint_asset(currency_symbol::in, token_name::out, integer::out) is nondet.
pred authority(currency_symbol::in) is semidet.
authority("abab…(56 hex)").                          % the deployment's own policy id
pred one_shot() is semidet.
one_shot :- mint_policy_id(P), authority(P),
            tx_mint_asset(P, Token, Q), Q >= 0.
```

- The purpose head is **the policy id**:
  `mint_policy_id(P)` binds the PolicyId the MINTING ScriptInfo carries
  (`currency_symbol::out`, semidet — one row for a minting context, zero
  rows for a non-minting or absent context: the policy fails closed, it
  never fabricates an identity). Equality against a deployment-declared
  policy id is the CLG-10 fact join over a quoted typed constant;
  the join is **bytewise** on the decoded payload (uppercase and
  lowercase hex spellings are the same policy; a `currency_symbol` and a
  `payment_key_hash` never span one variable, CLOG-E2004).
- The mint view is **keyed, not enumerated**: `tx_mint_asset(P, T, Q)`
  (In policy, Out token name + integer quantity, nondet — a mint map may
  carry many token names under one policy) gives the presence probe, the
  asset name, and the quantity in one goal; a negative quantity is a
  burn. It reads the same mint map `tx_mint/3` (V-L) enumerates; the
  In-keyed policy column is what lets the head's policy state the join
  (an Out column would demand a fresh variable and could not). Call it
  only with a bound key — the head variable or a quoted constant
  (otherwise the `CLOG-E2301` scheduling refusal).
- `mint_asset_count(N)` (`integer::out`, semidet) is the
  transaction-level count of distinct minted assets. An absent mint
  fixture materializes zero rows for every view — no default policy id,
  asset, or count; an explicitly empty map counts zero.

**DON'T** define any of the three relations in source (facts or rule
heads are the located `CLOG-E2508` reserved-definition refusal — the
policy identity is never fabricated), DON'T expect a
`minting_script(...)` head constructor on the locked route (still the
located non-spending-purpose refusal there; the family is the checked
route's spelling), DON'T demand a `det` count — `mint_asset_count/1` is
semidet and an absent context fails the clause, it never reports a
default 0 — and DON'T use a bare `_` in a typed-route goal (the located
`CLOG-E2011`; name the ignored token column `_Tn`, CLG-05's convention).
Status: checked and reference-executed; **not yet lowered by a public
CLI route** — artifacts using the family are `accepted-pending-route`
(A6).
````

Minimal DO example (verified in this lane through the library check
surface `Cardano_relations.analyze_source` — the CLG-22 evidence shape:
checks clean, and under a minting-policy + mint-map fixture the reference
executor yields exactly one `issued` solution):

```prolog
pred tx_signatory(payment_key_hash::out) is nondet.
pred mint_policy_id(currency_symbol::out) is semidet.
pred tx_mint_asset(currency_symbol::in, token_name::out, integer::out) is nondet.
pred mint_asset_count(integer::out) is semidet.
pred issued() is semidet.
issued :- mint_policy_id(P), tx_mint_asset(P, _T, Q), Q >= 0,
          mint_asset_count(N), N >= 1.
```

DON'T counter-example:

```prolog
% DON'T: fabricate the policy identity (FAM-2), key the view unbound,
% or cross the policy nominal with a signer nominal.
mint_policy_id("3c3c…").                              % reserved — CLOG-E2508
any_asset(T, Q) :- tx_mint_asset(Unbound, T, Q).      % unground In key — CLOG-E2301
clash :- mint_policy_id(P), tx_signatory(P).          % currency_symbol ≠ payment_key_hash — CLOG-E2004
```

— ML lane worker (GLM-5.3-Flash), 2026-10-08.
