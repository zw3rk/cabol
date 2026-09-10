# WO GEN-7 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

Teaching `build_fragment_legs` special-cases empty legs + Spending as
FC00 decoded context. Non-Spending empty legs go through
`declare_purpose`. **Prove** (and fix if E013 wins):

```
program AnyCert;
params Context
purpose certifying;
begin
  accept
end.
```

Same for `rewarding`, `voting`, `proposing`. Residual purpose matches
the source. Eval: matching ScriptInfo purpose accepts; Spending context
rejects.

1. No `fc00` / `always` catalog names required.
2. GEN-5 minting + MintsExactlyOne still compiles.
3. Spending + MintsExactlyOne still fail-closes.

## Tests

- − purpose certifying + accept compiles; eval purpose gate.
- + rewarding / voting / proposing + accept (at least one more).
- + GEN-5 minting still compiles.
- − spending + MintsExactlyOne still fail-closes.

Focused dune tests + commit.
