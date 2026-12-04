# WO GEN-10 PasCard

ACL: `src/pascard` `test/pascard` `examples/pascard`

## Do now

Characterization. GEN-7 remaining-purpose accept, GEN-5 minting, and
GEN-6 hashlock must still compose on `Pascard.compile_source`. No new
catalog. No `--flagship`.

1. `purpose certifying;` + empty `accept` still compiles and
   purpose-gates (GEN-7). One more remaining purpose (proposing or
   voting) still gates.
2. Minting + `MintsExactlyOne` still compiles (GEN-5).
3. Sha256-only still compiles (GEN-6).
4. Default spending + mint primitive still fail-closes (GEN-5/7).
5. Do not add FC00/FC04/FC06 names.

If you can compose minting + hashlock in **one** program honestly, do
it; otherwise fail-close that mix (shape error, not a vault name) and
keep the three shapes as separate + cases.

## Tests

`test_gen10_context_purpose` (dedicated stanza or the grouped
`(tests names)` stanza — no CLI setenv required).

- − certifying accept still compiles; matching Certifying accepts;
  Spending rejects.
- + minting + MintsExactlyOne still compiles.
- + sha256-only still compiles.
- − spending + mint primitive fail-closes; extra ghost fail-closes.

Focused dune tests + commit.
