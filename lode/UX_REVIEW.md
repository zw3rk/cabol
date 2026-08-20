# CABOL Syntax / Contract UX Review

> Created: 2026-06-05. Scope: current `examples/complex/` and
> `test/contracts/` contracts plus the live parser surface in
> `src/parser/parser.mly`.
>
> Status update: the additive UX items in commits `112ba2b`,
> `2b6d921`, `97f0197`, and `298bc7e` shipped numeric separators,
> `USAGE DATA`, `USAGE BPS`, optional dummy context records,
> helper `FUNCTION` aliases, `ASSERT ... BECAUSE`, continuing-output
> assertions, threshold signature validation, and ignored
> `EVALUATE MATCHING` binders. The named-datum assertion and
> reference-input filter ideas remain deferred by design.

## Summary

CABOL is now capable enough that most awkwardness is no longer
about missing Plutus V3 reach. The rough spots are concentrated in
the daily authoring loop:

- continuing-output checks are repeated as 5-10 low-level steps;
- domain helper calls are still stringly typed `CALL "..."`
  invocations;
- raw `Data` / `Constr` handling leaks compiler internals into
  contract source;
- output datum assertions depend on fragile positional field lists;
- reference-input selection is too broad for multi-UTxO protocols.

The best next UX work is additive sugar over proven lowerings, not a
new semantic core. Keep the existing forms as the escape hatch and
add clearer first-class syntax for patterns that already appear
throughout the corpus.

## Evidence

Surveyed 155 `.cabol` files under `examples/complex/` and
`test/contracts/`.

Most common quoted `CALL` helpers:

| Count | Helper |
|---:|---|
| 38 | `value-paid-to-pubkey` |
| 30 | `value-of-mint-asset` |
| 24 | `count-tx-outputs-at-script` |
| 18 | `sum-output-value-at-script` |
| 13 | `value-of-output-asset` |
| 12 | `tx-valid-from` |
| 12 | `count-tx-inputs-at-script` |

Most common `FUNCTION` families:

| Count | Function |
|---:|---|
| 19 | `APPEND-BYTESTRING` |
| 18 | `VERIFY-ED25519-SIGNATURE` |
| 18 | `SHA-256` |
| 15 | `BLS12-381-G1-UNCOMPRESS` |
| 12 | `BLS12-381-MILLERLOOP` |

Representative friction:

- `examples/complex/amm_pool.cabol:151` to `:195` repeats the
  standard "one continuing output, right script hash, right datum,
  right value, right mint delta" shape.
- `examples/complex/lido_oracle.cabol:121` to `:135` has the same
  continuing-output gate in a simpler state-machine validator.
- `test/contracts/cdp_vault.cabol:143` to `:197` repeats the same
  output datum assertion in multiple action branches, each with a
  positional `WITH ...` field list.
- `examples/complex/conway_dao_propose.cabol:43` to `:50` declares
  a fake `PIC X(1)` variable only so a raw `Data` value can be
  named.
- `examples/complex/conway_dao_propose.cabol:68` to `:94` expresses
  simple `Constr` inspection through three generic helper calls.
- `examples/complex/lido_oracle.cabol:143` to `:150` shows nested
  BLS calls are expressible but visually dense.
- `test/contracts/marketplace_listing_cip68.cabol:31` to `:37`
  documents the current "first reference input at this script"
  limitation in real contract prose.

## Recommendations

### 1. Add a first-class continuing-output assertion

Status: shipped in `97f0197`.

Today, the common state-machine check is assembled by hand:

```cobol
CALL "count-tx-outputs-at-script" USING POOL-SCRIPT
   RETURNING WS-POOL-OUT-COUNT.
IF WS-POOL-OUT-COUNT IS NOT EQUAL TO 1
   REJECT BECAUSE "must produce exactly one pool output"
END-IF.
ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT.
ASSERT OUTPUT 0 HAS-DATUM FROM POOL-DATUM
   REPLACING RESERVE-A BY WS-NEW-RESERVE-A
             RESERVE-B BY WS-NEW-RESERVE-B.
CALL "sum-output-value-at-script" USING POOL-SCRIPT POLICY NAME
   RETURNING WS-ACTUAL.
IF WS-ACTUAL IS NOT EQUAL TO EXPECTED
   REJECT BECAUSE "..."
END-IF.
```

Proposed additive surface:

```cobol
ASSERT CONTINUING OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
   COUNT 1
   HAS-DATUM FROM POOL-DATUM
      REPLACING RESERVE-A BY WS-NEW-RESERVE-A
                RESERVE-B BY WS-NEW-RESERVE-B
   HAS-VALUE TOKEN-A-POLICY TOKEN-A-NAME IS WS-NEW-RESERVE-A
   HAS-VALUE TOKEN-B-POLICY TOKEN-B-NAME IS WS-NEW-RESERVE-B.
```

Lowering can reuse the existing helper calls and assertions. The
value is mostly error prevention: authors should not need to
remember that count, address, datum, and aggregate value checks are
separate.

Priority: high. Blast radius: medium parser/AST addition, low
compiler risk if lowered to existing statements.

### 2. Promote stable helper `CALL`s into typed intrinsics

Status: shipped in `2b6d921` for the common ScriptContext query
helpers, while retaining string-literal `CALL` as the escape hatch.

String-literal calls are a good escape hatch but a poor primary
surface. The corpus already treats helpers like builtins. They
should parse like builtins too:

```cobol
MOVE FUNCTION VALUE-PAID-TO-PUBKEY(SELLER-PKH, PAY-POLICY, PAY-NAME)
   TO WS-PAID.
MOVE FUNCTION VALUE-OF-MINT-ASSET(LP-POLICY, LP-NAME)
   TO WS-ACTUAL-MINT.
MOVE FUNCTION TX-VALID-FROM() TO WS-NOW.
```

Keep `CALL "..." USING ... RETURNING ...` for compatibility and
foreign hooks, but document `FUNCTION ...` as preferred for
compiler-owned helpers. This gives:

- one expression syntax for all pure-ish queries;
- earlier arity/name diagnostics;
- easier nesting when useful;
- less visual noise in contracts with many small checks.

Priority: high. Start with the top seven helpers from the count
table, because they cover most of the benefit.

### 3. Add a real Plutus `Data` storage type

Status: shipped in `112ba2b` as `USAGE DATA`.

The current raw-Data convention is difficult to explain and easy to
misread:

```cobol
01 WS-DATA-BOUND.
   05 WS-GOV-ACTION PIC X(1).
```

The comment has to explain that the runtime value is not a
bytestring. Add an explicit type:

```cobol
05 WS-GOV-ACTION USAGE DATA.
05 WS-WITHDRAWALS MAP-OF DATA TO INTEGER.
```

or, if we want to keep COBOL-ish PIC clauses:

```cobol
05 WS-GOV-ACTION PIC DATA.
```

This should connect to the existing `data_bound_names` machinery
instead of requiring helper calls to mark names out of band.

Priority: high. This is the clearest mismatch between the language
surface and actual runtime value.

### 4. Make `Constr` destructuring declarative

Status: `EVALUATE MATCHING` already existed; `298bc7e` added
ignored binders (`_`) and the shipped `USAGE DATA` surface covers
raw Data bind declarations without fake PICs.

Generic helpers are useful, but contracts should not have to spell
tag/field plumbing for common checks:

```cobol
CALL "data-constr-tag" USING CURRENT-PROPOSAL RETURNING TAG.
CALL "data-constr-field-int" USING CURRENT-PROPOSAL 0 RETURNING DEPOSIT.
CALL "data-constr-field-data" USING CURRENT-PROPOSAL 2 RETURNING ACTION.
```

Possible additive syntax:

```cobol
EVALUATE MATCHING CURRENT-PROPOSAL
   WHEN CONSTR 0 (PROPOSAL-DEPOSIT, _, WS-GOV-ACTION)
      ...
   WHEN OTHER
      REJECT BECAUSE "malformed ProposalProcedure"
END-EVALUATE.
```

`EVALUATE MATCHING` already exists; the next UX step is allowing
ignored binders (`_`), raw `DATA` binders without fake PICs, and
possibly inline field type hints for cases where declarations are
not enough.

Priority: high for governance / CIP-68 / generic Data-heavy
contracts.

### 5. Add named output datum construction / matching

Status: shipped. `ASSERT OUTPUT ... HAS-DATUM FROM ... REPLACING ...`
is now the preferred surface, and the old positional
`HAS-DATUM-CONSTR` spelling has been removed from the parser surface.

The old positional form was compact, but order-sensitive and opaque
once records had many fields. The repeated CDP assertions were the
best example.

Preferred syntax:

```cobol
ASSERT OUTPUT 0 HAS-DATUM FROM VAULT-DATUM
   REPLACING COLLATERAL BY WS-NEW-COLL
             DEBT       BY WS-CUR-DEBT.
```

By default, omitted fields pass through unchanged from the source
record/datum. Decision recorded 2026-06-14: when an author
intentionally lists an identity replacement, `REPLACING OPENED-AT`
is accepted as shorthand for `REPLACING OPENED-AT BY OPENED-AT` and
the pretty-printer/generator canonicalizes it to the explicit form.
Only changed or intentionally asserted fields should appear in
`REPLACING`.

The same `HAS-DATUM FROM ... REPLACING ...` subclause is also
available inside `ASSERT CONTINUING OUTPUT ...`, and Blaster theorem
`... WITH DATUM FROM ...` predicates use the same replacement syntax.

### 6. Improve reference-input selectors

Status: shipped. SQL-flavored `SELECT ... HAVING VALUE ...` and
`WHERE DATUM-FIELD ...` were avoided in favor of COBOL-style
post-selector clauses. Decision recorded 2026-06-05: do not reopen
the core spelling. The settled surface is
`ASSERT OUTPUT ... HAS-DATUM FROM ... REPLACING ... BY ...` and
`SELECT ... CONTAINING ASSET ... WITH DATUM-FIELD ...`; reference
input selectors should prefer named `SELECT ... ASSIGN TO SCRIPT-HASH`
bindings over inline script-hash literals when the hash is reused.

An unfiltered selector still finds the first reference input at a
script hash. Filtered selectors keep walking until all supplied
predicates match.

Preferred asset-filter syntax:

```cobol
SELECT METADATA ASSIGN TO REFERENCE-INPUT
   AT SCRIPT-HASH META-SCRIPT
   CONTAINING ASSET REF-POLICY REF-NAME.
```

Preferred datum-predicate syntax:

```cobol
SELECT ORACLE-SCRIPT ASSIGN TO
   SCRIPT-HASH
   "abababababababababababababababababababababababababababab".

SELECT PRICE-FEED ASSIGN TO REFERENCE-INPUT
   AT SCRIPT-HASH ORACLE-SCRIPT
   WITH DATUM-FIELD 0 EQUAL TO ROUND-ID.
```

Lowering extends the existing reference-input walker with value and
datum predicates.

### 7. Reduce numeric and unit boilerplate

Status: shipped in `112ba2b` for numeric separators and `USAGE BPS`
(`LOVELACE`, `SLOT`, and `TOKEN-AMOUNT` already existed).

`PIC S9(18) USAGE COMP-5 VALUE 1000000` is accurate but noisy, and
large constants are hard to scan.

Add:

- numeric separators: `1_000_000`, `10_000`;
- documented unit usages that codegen treats as integer aliases:
  `USAGE LOVELACE`, `USAGE BPS`, `USAGE SLOT`, `USAGE TOKEN-AMOUNT`;
- optional constants copybooks for common denominators.

The parser already recognizes several blockchain usage names, but
the contract corpus mostly uses raw `COMP-5`; that means the feature
is either under-documented or not ergonomic enough.

Priority: medium. Good beginner UX, low semantic risk.

### 8. Remove mandatory dummy context records where possible

Status: shipped in `112ba2b`.

Many contracts still carry:

```cobol
01 SOME-TRANSACTION.
   05 FILLER PIC X(1).
```

The compiler binds purpose-specific `CURRENT-*` values from the V3
context internally, so users should not need to model a context
record when they never read it. Consider allowing two-record
spending linkage (`datum`, `redeemer`) and one-record minting /
voting / proposing linkage (`redeemer` or empty as appropriate),
with explicit context records still accepted for compatibility.

Priority: medium. This is a small cleanup but visible in nearly
every example.

### 9. Add threshold-signature syntax over signer groups

Status: shipped in `97f0197` for both
`VALIDATE SIGNATURES OF ... AT LEAST ...` and the present-flag
`WHERE ... AT LEAST ...` form.

`CALL "count-signatures-in"` is a useful helper, but its fixed pair
list is not a pleasant final form:

```cobol
CALL "count-signatures-in"
   USING PRESENT-0 SIGNER-0 PRESENT-1 SIGNER-1 PRESENT-2 SIGNER-2
   RETURNING WS-VOTES.
```

Longer-term surface:

```cobol
VALIDATE SIGNATURES OF SIGNER-0, SIGNER-1, SIGNER-2
   WHERE PRESENT-0, PRESENT-1, PRESENT-2
   AT LEAST THRESHOLD.
```

or an OCCURS-based form once arrays-of-records are comfortable:

```cobol
VALIDATE SIGNATURES OF SIGNERS
   USING PRESENT-FLAGS
   AT LEAST THRESHOLD.
```

Priority: medium. Useful, but the current helper is acceptable for
the 3-signer examples.

### 10. Allow `ASSERT ... BECAUSE`

Status: shipped in `2b6d921`.

`REJECT BECAUSE` gives good local diagnostics. Assertions currently
encode intent but not always the domain-specific failure message.
Add optional reasons:

```cobol
ASSERT OUTPUT 0 AT SCRIPT-HASH POOL-SCRIPT
   BECAUSE "continuing pool output missing".
```

Priority: low-medium. This improves diagnostics without changing
contract logic.

## Suggested Order

1. Shipped: intrinsic aliases for stable helper calls.
2. Shipped: `USAGE DATA` / real raw-Data variables.
3. Shipped: continuing-output assertion sugar.
4. Shipped: `EVALUATE MATCHING` binder improvements.
5. Deferred: named datum update/assertion syntax.
6. Deferred: reference-input filters.
7. Shipped: numeric separators and unit aliases.
8. Shipped: optional context records.
9. Shipped: threshold-signature group syntax.
10. Shipped: `ASSERT ... BECAUSE`.

This order front-loads small additive parser/compiler changes that
can be tested against the existing corpus. The bigger design items
come after the language has a cleaner way to name Data and to call
domain helpers.

## Compatibility Notes

- CABOL is not released yet. Prefer the cleanest coherent language
  surface over long-term compatibility with every provisional spelling.
- Breaking simplifications are acceptable during this design phase
  after explicit review.
- Every UX feature should land with at least one real contract
  converted to the new spelling plus positive, negative, and behavioral
  regression tests. Regression tests should protect semantics; they do
  not have to preserve obsolete syntax.
