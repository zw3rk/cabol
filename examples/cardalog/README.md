# CardaLog examples

Authentic Edinburgh / ISO Prolog fixtures for the **CardaLog** frontend
(`cabol.cardalog` / `src/cardalog/`).

> **Lineage (Wave 0):** CardaLog is Prolog — declarative Horn clauses
> (`head(...) :- body.`), facts, user-defined functors / compound terms for
> datums and redeemers, unification (`=`), arithmetic (`is`, `>=`, `=<`,
> `=:=`, `=\=`), disjunction (`;`), and statically stratified negation
> (`\+`). UTXO list multiplicity is preserved (index-tagged
> `tx_output/3`, so identical outputs are never silently deduplicated).
> Aggregates (`sum_all` / `count_all`) lower to single-pass UPLC folds.
> The closed-world compile locks are lifted as direction (Wave 2c):
> checked modules lower end-to-end over the shared substrate. Cut (`!`),
> dynamic `assertz` / `retract`, uppercase legacy line-DSL keywords
> (`FACT`, `RULE`, `THRESHOLD`), and unbounded `while` loops stay
> permanently refused with located diagnostics. `test/cardalog/` pins
> every refusal row.

## Product surface (lane 94 r25 retirement)

Only the **locked surface** ships: locked modules (`:- module …`)
through the `cardalog` **executable** (`check`, `compile`, `cost`,
`map`). Every older route (line, Surface, public/typed, narrowing,
canonical, flagship-lowered, family-diagnostic-lowered, and
`format`/`plan`/`explain`/`eval` on any source) refuses with one located
code, `CLOG-SURFACE-RETIRED`, naming the locked forward form
(`examples/cardalog/shared_signer.clog`), and writes no artifact. The
OCaml library (`src/cardalog/`) is internal: builders such as
`Surface.compile`, `prepare_bounded_auth`, and the family-port helpers
stay as test helpers only (ADDENDUM 15) — the CLI never reaches them
and no library guarantee is offered.

Legacy line `.clog` (`FACT`, `THRESHOLD`, `:- residual_sc`, …) is archived
under `legacy/` and refuses like every other non-locked source.

The exact refusal (exit 1, empty stdout, no artifact; `FILE:LINE` varies)
is:

```text
cardalog compile: CLOG-SURFACE-RETIRED: FILE:1:1-1:1: this source is not the locked module form. CardaLog's one forward surface is the locked module form: a `:- module(name, [entry/1]).` header as the first statement, checked by the locked reader and lowered by the locked route (`cardalog check`, `cardalog compile`, `cardalog cost`, `cardalog map`). The model program is examples/cardalog/shared_signer.clog. Rewrite the policy on the locked surface, keeping the accept/reject verdicts; a payment key spells pkh('<56 hex characters>'). The bounded-auth/typed, family-port, Surface, narrowing and residual-line routes no longer compile.
```

## Examples

All tracked examples are locked modules and compile at default and
`-O 1` (attached `-O1` is byte-identical since lane 94 r26):

| File | Policy | Notes |
|------|--------|-------|
| `bounded_auth.clog` | allow − deny authorization | lane-94 r25 locked rewrite; `cost` with `--tx-signer 'alice_______________________'` accepts |
| `shared_paid_to.clog` | sum-threshold (Paid ≥ 40) | lane-94 r25 locked rewrite of the retired family port |
| `shared_signer_count.clog` | 2-of-3 count threshold | lane-94 r25 locked rewrite of the retired family port (mirrors the FC03 port) |
| `shared_signer.clog` | enrolled member signature | the locked forward form named by `CLOG-SURFACE-RETIRED`; model program |
| `shared_valid_from.clog` | validity lower bound clears 1000 | cross-language shared example |
| `line_always_accept.clog` | FC00 always-accept | L45: rewritten to a locked module; foreign purposes still refuse at the purpose gate |

## Per-purpose evidence (ADDENDUM 12(4), lane 94 r26)

One tracked program per claimed purpose tests a REAL condition of
that purpose (not only the tag) on authentic Plutus V3 encodings.
Each row compiles with the release CLI at default and `-O1` and
evaluates with the pinned pluc: the accept context accepts, the
wrong-condition context rejects (pluc exit 6); always-accept and
always-reject mutants of every row fail. Pinned by
`test/cardalog/test_purpose_evidence.ml`
(`make test-cardalog-purpose-evidence`).

| Purpose | Program | Real condition | Accept | Reject (exit 6) |
|---------|---------|----------------|--------|-----------------|
| spending | `spending_paid_to.clog` | outputs paying ben total ≥ 40 | 50 lovelace to ben | 10 lovelace to ben |
| minting | `minting_one_shot.clog` | own policy mints exactly one token | qty 1 of one name | qty 2 |
| rewarding | `rewarding_credential.clog` | ScriptInfo credential is enrolled | script credential 28×`w` | script credential 28×`x` |
| certifying | `certifying_kind.clog` | TxCert tag is 2 (delegation) | `TxCertDelegStaking` at index 0 | `TxCertRegStaking` at index 7 |
| voting | `voting_role.clog` | Voter tag is 1 (DRep) | `DRepVoter` | `CommitteeVoter` |
| proposing | `proposing_deposit.clog` | `ProposalProcedure` deposit ≥ 5 | index 0, deposit 10¹¹ | index 7, deposit 0 |
| R1 | `r1_always_accept.clog` | none (accepts everything) + `CLOG-W3105` | spending and minting contexts | n/a (mutants fail instead) |

## Locked route library (FAM-1)

Locked modules (`:- module …`, checked by the locked reader, lowered by
`Locked_lower`) import relations from `src/cardalog/lib/cardano_plutus_v3.clog`.
CardaLog on this surface is a bounded typed policy Horn subset of Prolog
(LD-D1): schema-scoped compound-term heads, separate `:- argument/4` modes
(`in`/`out`) and `:- determinism/2` (`det`/`semidet`/`multi`/`nondet`)
directives (no Mercury `pred … is …` declarations), `:- traversal_bound/2`
bounded traversals, fail-closed rejection. Plan and compile share one checked
canonical plan (LD-D2): `cardalog plan FILE` shares compile ownership, so on
a locked module it refuses with CLOG-LOCKED-ROUTE (the locked route is
`check`, `compile`, `cost`, `map`); the rendered plan carries only artifact
metadata and never atoms.

Deployment parameters (`:- param(p/n)`, CLG-28): a called relation with no
clauses is the located `CLOG-E3013` error, which names this sanctioned form.
Declare each deployment value as `:- param(name/1).` with its `:- argument/4`
mode and supply the value only from the deployment sidecar
(`cardalog compile FILE --params deployment.json`, SUB-PARAM-1). Without a
sidecar the compile serves the curried audit form with a `BE-PARAM-AUDIT`
warning (not deployable); with one, the applied instance is the deployable
artifact. Every artifact at default and `-O 1` loads in the pinned evaluator.
Lane 91 extends it per capability; G5 adds the FC06 hashlock test:

- `sha256_eq(Preimage, Hashlock)` — both sides bound `string` (bytes),
  `semidet`, library primitive `sha256`: hashes the preimage with SHA-256
  and compares the digest equal. A mismatch fails the goal fail-closed.
  Cells: `test/cardalog/test_locked_sha256.ml` (accept/reject at default
  and `-O1` through pinned pluc, older-route GEN-6 twin, E3009/E3010/E3017
  check refusals, E3103 lower refusal).

- `redeemer_as_bytes(Redeemer, Bytes)` — G1: unwraps a raw-bytes redeemer
  (`redeemer` in, `string` out), `semidet`, library primitive
  `redeemer_as_bytes`. A Constr redeemer faults in the unwrap builtin (the
  same fault the older route raises). Compose with `context_redeemer/2`
  and test the bytes with a literal Out unification. Cells:
  `test/cardalog/test_locked_redeemer.ml`.

- Head-spelled redeemer literal — G2: a locked `script_context` head
  takes a string literal in the redeemer position
  (`go(script_context(Tx, "Hello, World!", spending_script(_, _)))`),
  lowered through the generic literal-pattern path (bytes tag, width,
  equality). Every other opaque head position keeps the E3007 refusal.
  Cells: `test/cardalog/test_locked_head_redeemer.ml`.

- 64-hex `tx_out_id` literal — G3: `tx_out_id` joins the hex scalars
  (exactly 64 hexadecimal characters, decoded to 32 bytes; anything
  else is CLOG-E3014 since lane 94 r28). Check-time cells in
  `test/cardalog/test_locked_txid.ml`; the decoded bytes reach the
  chain with G4.

- `input_authority_spent(Ins, TxId, Idx)` / `authority_spent(TxId, Idx)`
  — G4: the FC04 one-shot mint on the locked route. The primitive walks
  the inputs list and counts the inputs spent at the authority outref
  (`list(tx_in_info)` in, `tx_out_id` in, `integer` in), `semidet`,
  library primitive `input_authority_spent`; the goal succeeds iff
  exactly one matches — the same exactly-once property the older
  route's `minting_authority_input_spent` core enforces (a second
  occurrence rejects, a mismatch fails fail-closed, a malformed input
  faults in the unwrap builtin). `authority_spent/2` mirrors the older
  `authority_spent("64-hex", idx)` spelling over the context via
  `own_tx_info/1` + `tx_info_inputs/2`. Cells:
  `test/cardalog/test_locked_authority.ml` (26/26: locked
  accept/reject/fault at default and `-O1` through pinned pluc,
  enrolled FC04 port as the older-route twin with identical verdicts,
  E3009/E3010/E3017 check refusals, E3014 bad-hex and atoms at check
  time since lane 94 r28).

- `Left = Right` — G6: equality goals over one nominal type (bytes,
  integers) plus Data-carried bytes tested against a bytes side. One
  side may be an unbound variable, which the goal binds; two unbound
  sides are E3009. The Data side unwraps with unBData first and faults
  fail-closed on non-bytes Data (the same fault the older route
  raises). Cross-nominal bytes are E3010 (a quoted string is not a key
  literal — nominal casts are program-level primitives, G7); two
  opaque Data sides are E3010. Cells:
  `test/cardalog/test_locked_equal.ml` (34/34: locked bytes/bind/
  mixed/int tests at default and `-O1` through pinned pluc, the
  pre-rewrite FC02 port (byte-identical inline since the Item-4
  rewrite) as the bytes/mixed twin, the pre-rewrite FC06 dispatch
  (byte-identical inline since the Item-4 rewrite) as the integer
  twin, all with identical verdicts, E3009/E3010/E3103 plus
  parse refusals). No library change, so the fingerprint stands.

- `:- primitive(name/arity, builtin).` — G7: program-level wirings of
  a locally declared relation to a UPLC builtin, so user programs can
  name their own nominal casts and readers (e.g. `bytes_identity`)
  instead of waiting on the library. The wiring needs complete
  predicate/argument/determinism declarations, no source clauses (a
  relation has clauses or a primitive, never both — the library schema
  invariant), a known builtin (E3015) and a matching arity (E3017).
  Wired calls check like imports against the user signature and lower
  through the same builtin path as library primitives. Cells:
  `test/cardalog/test_locked_user_primitive.ml` (15/15: a user
  `copy_bytes/2` wired to `bytes_identity` threads redeemer bytes
  through the cast into a `=` test, accept/reject at default and
  `-O1` through pinned pluc, the pre-rewrite FC02 port
  (byte-identical inline since the Item-4 rewrite) as the twin with
  identical verdicts, E3006/E3010/E3015/E3017 refusals). No library
  change, so the fingerprint stands.

- `mints_exactly_one(Policy, Mint)` — G8: the
  FC04 one-shot mint's mint leg on the locked route. The primitive
  walks the mint Value (`currency_symbol` in, `map(currency_symbol,
  map(token_name, integer))` in), `semidet`, library primitive
  `mints_exactly_one`; the goal succeeds iff the policy's own entry
  holds exactly one token name with quantity one — the same property
  the older route's `minting_exactly_one_token` core enforces (other
  policies' entries skipped, absent own entry fails, second own
  entry/second token name/non-one quantity are the mode's ordinary
  failure, malformed mint faults in the unwrap builtin). Entries are
  pairs, not constructors: the key is the first projection, the token
  map the second. There is no nullary clause (import resolution is
  by name, so it would be shadowed by the primitive): callers pass
  the policy (from the minting head or `mint_policy_id/1`) and the
  mint (from `tx_info_mint/2`) explicitly. Cells:
  `test/cardalog/test_locked_mint_once.ml` (37/37: locked
  accept/reject/fault at default and `-O1` through pinned pluc,
  direct `mints_exactly_one/2` calls, enrolled FC04 port as the
  older-route twin with identical verdicts, E3009/E3010/E3017
  check refusals, E3014 bad-hex and atoms at check time since lane
  94 r28). Library fingerprint re-pinned
  (dcf500e76c4ac07b669e4624141319c4, independently md5-verified).

- Unified width analysis — lane 94 r28 (ADDENDUM 12(8)/12(1)): every
  fixed-width ledger slot (txid 32, 28-byte hashes, token names
  0-32 bytes) accepts only a valid spelling (decoded identically on
  facts, heads, joins, `=`, library relations, helper chains,
  aggregates, negation), a same-class const/param, or a ledger value;
  anything else is `CLOG-E3014` (payment keys keep `CLOG-E3011`/
  `CLOG-E3012`). Cells:
  `test/cardalog/test_locked_width_slots.ml` (54/54: per-class route
  cells with artifact byte-identity plus the pluc value battery).

- `htlc_datum(Seller, Buyer, Hashlock, Deadline)` via
  `:- use_module(htlc_datum_v1).` — G9: the FC06 HTLC datum on the
  locked route. The schema constructor takes exactly four fields at
  Constr 0 (seller/buyer `payment_key_hash`, hashlock `string` bytes,
  deadline `integer`); a wrong tag or field count fails the match
  fail-closed (datum-shape strictness, ADDENDUM 2). FAM-2: the key
  fields take validated keys. Cells:
  `test/cardalog/test_locked_htlc_datum.ml` (14/14: locked
  accept/reject at default and `-O1` through pinned pluc, the
  pre-rewrite FC06 dispatch (byte-identical inline since the Item-4
  rewrite) as the older-route twin with identical verdicts on
  the same contexts, E3010 field conflict, E3103 wrong-arity
  refusal). No library change, so the fingerprint stands.

- `redeemer_field_bytes(Redeemer, Idx, Bytes)` — G9b: the FC06
  claim-leg preimage read on the locked route (`redeemer` in,
  `integer` in, `string` out, `semidet`, library primitive
  `data_constr_field`, the same builtin path as
  `datum_field_bytes/3`; the wrong kind is the goal's ordinary
  failure, as on the older route's `Datum_bytes` redeemer-field
  read). A tag-1 refund redeemer or a field-less Constr 0 fails the
  leg fail-closed. Cells:
  `test/cardalog/test_locked_claim_preimage.ml` (19/19: locked
  claim accept/reject at default and `-O1` through pinned pluc,
  the pre-rewrite FC06 dispatch claim leg (byte-identical inline
  since the Item-4 rewrite) as the older-route twin with
  identical verdicts on the same contexts). Library fingerprint
  re-pinned (a4251e1e5fed00c20ae3ed9bd35f4361, independently
  md5-verified).

- `FC06-htlc-hashlock/cardalog/dispatch.clog` — Item-4 rewrite: the
  enrolled combined dispatch as a locked module (entry `htlc/1`
  destructures the script context and `htlc_datum_v1` Just-datum
  once, reads the redeemer tag explicitly, and selects a semidet
  `dispatch/7` leg over disjoint literal tag heads: 0 claim leg
  G9b+G5+buyer signature, 1 refund leg seller signature + strict
  deadline; FAM-2 keys from the datum, no baked keys). Verdicts
  preserved against the pre-rewrite program (family vectors +
  frozen contract-context vectors + G9/G9b twins + 25 honesty pins:
  7 located refusals, 14 verdict flips, 4 reorder agreements).
  Cost table (claim accept, cpu/mem/bytes/fee), r7 with exact-arity
  gates (claim exactly one redeemer field, refund none; lane 91 r7)
  re-measured r8 after the ITEM 1(a) size patch (identical verdicts;
  r2 N4):
  default old 18165512/69281/808B/40859.2471152, twin-on
  20209891/83320/1451B/70108.6971411, twin-off
  12722388/49510/682B/33782.0111748; -O1 old
  47814032/182240/1893B/97254.6397072, twin-on
  70045986/281980/3881B/192084.5615906, twin-off
  32591719/132032/1780B/88288.1093399 (refund accept: default old
  41522.98093 / on 70925.8022521 / off 33829.8632998; -O1 old
  99176.6881189 / on 194274.7717887 / off 88366.232452; all four
  reject rows reject with kind check on every build). The parity
  fee condition (twin-off <= old) holds at both levels on both
  legs (default margins 126B, ~7.1k/7.7k lovelace; -O1 margins
  113B, ~9.0k/10.8k lovelace), so the FC06 fee leg is closed;
  retirement stays OFF on the FC04 residue and the lane-94
  identical-row fold.

Model program: `examples/cardalog/shared_signer.clog`.

## CLI (locked commands only: `check`, `compile`, `cost`, `map`)

```bash
make cardalog

dune exec -- cardalog check examples/cardalog/bounded_auth.clog
dune exec -- cardalog compile examples/cardalog/bounded_auth.clog -o /tmp/bounded.uplc
dune exec -- cardalog compile examples/cardalog/bounded_auth.clog --source-map -o /tmp/bounded.uplc
dune exec -- cardalog cost examples/cardalog/bounded_auth.clog --tx-signer 'alice_______________________'
dune exec -- cardalog map examples/cardalog/bounded_auth.clog

dune exec -- cardalog compile examples/family/contracts/FC01-vesting/cardalog/claim.clog --flagship fc01 -o /tmp/fc01.uplc
dune exec -- cardalog version
```

`format`, `plan`, `explain`, and `eval` are not locked commands: on a
locked module they refuse with `CLOG-LOCKED-ROUTE`, on any older source
with `CLOG-SURFACE-RETIRED` — never an artifact.

### Source maps

The default bounded-auth compile route writes Source Map v3 sidecars when
`--source-map` is requested. Map `sources` name the **actual input file path**
(the file you passed on the command line), not an internal template alias.

### R1 always-accept warning (ADDENDUM 13(6))

A locked module whose artifact accepts every transaction (no purpose
declared, no context read — e.g. `go(_Ctx).`) keeps compiling with exit
0 and an unchanged artifact, and prints one located warning on stderr
from `compile` (every `-O` level, `--flagship`, and the public
`--source` route share the locked lowering) and from `check`:

```text
cardalog compile: warning: CLOG-W3105: test/cardalog/boundary_id/unused_ctx_after.clog:6:1: this script accepts every transaction (no purpose declared)
cardalog check: warning: CLOG-W3105: test/cardalog/boundary_id/unused_ctx_after.clog:6:1: this script accepts every transaction (no purpose declared)
```

The warning above is the real output on
`test/cardalog/boundary_id/unused_ctx_after.clog` (and
`unused_ctx_before.clog`), the only two tracked R1 sources; pinned pluc
accepts unit, a spending context, and a minting context on their
artifact. Reject-all programs (`main(_) :- 3 <= 2.` → `(lam ctx
(error))`), R2 variable-head programs that read the context, and
purposeful scripts compile silently. Cells:
`test/cardalog/test_r1_warning.ml`.

### Compile all examples

```bash
make examples-cardalog
```

Builds the CLI and compiles every `examples/cardalog/*.clog` (top level only;
`legacy/` is excluded).

## Tests

```bash
make test-cardalog
```

## Related docs

- `examples/cardalog/legacy/README.md` — retired line surface archive
- `lode/language-family/SURFACE-RETIREMENT-POLICY.md` — retirement policy
- `test/cardalog/AUDIT-PREVIEW.md` — open audit items
