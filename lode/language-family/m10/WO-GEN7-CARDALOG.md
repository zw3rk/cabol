# WO GEN-7 CardaLog

ACL: `src/cardalog` `test/cardalog` `examples/cardalog`

## Do now

1. Purpose-gated always-accept with a **user** head, not `fc00_*`:

   ```
   pred go() is semidet.
   go.
   ```

   or `go :- always_accept` / the typed equivalent already used for
   FC00. If a nullary fact `go.` is enough, compile it as Spending
   always-accept (same residual as `always_accept.`). Prefer not
   requiring the English name `always_accept`.

2. If the typed surface can state purpose, also prove one non-Spending
   purpose-gated accept (certifying/rewarding/voting/proposing). If it
   cannot, document that in the test and prove user-head spending
   always-accept plus GEN-5 mint-only.

3. Extra ghost still fail-closes. GEN-6 hashlock still compiles if
   landed; else GEN-5 mint-only.

## Tests

- − user-head always-accept compiles; eval spending accept.
- + GEN-5 mint-only still compiles.
- + (if possible) one non-spending purpose accept.
- − extra ghost fail-closes.

Focused dune tests + commit.
