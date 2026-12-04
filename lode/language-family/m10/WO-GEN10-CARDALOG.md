# WO GEN-10 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

GEN-7 user-head `go.` is Spending always-accept. Typed Horn has no
purpose fact. Narrowing `:- purpose(spending).` / `:- purpose(minting).`
is not the typed product path.

1. **Typed purpose atom** (Cardano primitive, not an FC* name):

   ```
   pred go() is semidet.
   purpose(certifying).
   go.
   ```

   or `script_purpose(certifying).` — **not** `purpose("fc00")` /
   `purpose(fc00)`. Compiles as purpose-gated always-accept: matching
   Certifying accepts; Spending rejects. One more remaining purpose
   (proposing or voting) too.

   Keep GEN-7 `go.` without a purpose fact as Spending always-accept.

   If the typed surface cannot state purpose without a catalog, a source
   that **attempts** a non-Spending purpose must fail closed with a
   located `purpose unstated` (or equivalent) error rather than silently
   Spending. Do not break `go.`.

2. **User-named Constr dispatch without `fc05_claim` as the only
   path.** GEN-2 already did vault layout with `claim_tag` /
   `selected_claim`. GEN-10: user heads `take` / `drop` (or similar)
   with source tags, no `fc05_claim` / `try_fc05_claim_exact` required.
   Named `try_fc05_*` / `try_fc06_*` matchers stay as fallbacks; do
   **not** delete them. Prove a user-named two-arm program still
   compiles via the generic port.

3. GEN-5 mint-only still compiles. Extra ghost still fail-closes.

## Tests

Dedicated stanza `test_gen10_context_purpose`.

- − `purpose(certifying).` + `go.` compiles and purpose-gates
  **or** a located purpose-unstated error for a non-Spending attempt
  (must not silently Spending).
- + GEN-7 `go.` without purpose fact still Spending always-accept.
- − user-named two-arm Constr dispatch (`take`/`drop`, tags from
  source) compiles; eval Constr tags; must not require `fc05_claim`.
- + GEN-5 mint-only still compiles.
- − extra ghost fail-closes; `purpose("fc00")` fail-closes.

Focused dune tests + commit.
