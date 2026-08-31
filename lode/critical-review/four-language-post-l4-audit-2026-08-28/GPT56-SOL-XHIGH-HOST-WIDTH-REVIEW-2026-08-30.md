# GPT-5.6-sol xhigh host-width and builtin-semantics review

**Date:** 2026-08-30  
**Verdict:** **REQUEST CHANGES** for the evaluator range through `c0670721d`;
kernel follow-ups through `c4f7e3f6c` approved.

## Blocking evaluator findings

1. `sliceByteString` does not implement Plutus V3 semantics. Both numeric
   arguments unlift to signed Int64, then use
   `BS.take length (BS.drop start bytes)`. Negative start keeps the original
   input for `drop`; negative length returns empty; a start beyond the end
   returns empty. `2^62` is a valid Int64 on the target even though it does not
   fit this OCaml host's `int`; `2^63` and values below `-2^63` fail unlifting.
   The test that accepts a `2^256` length is wrong and requires explicit
   approval to correct.

2. `replicateByte` and `integerToByteString` do not enforce the protocol
   maximum output length of 8192 bytes. Length or width 8193 must fail before
   allocation. `integerToByteString` width zero still uses the minimal
   representation, but must reject a value that needs 8193 bytes. At
   `c0670721d`, host `max_int` can reach an OCaml allocation and raise instead
   of returning a controlled evaluator failure.

3. `ConsByteString` and `ReplicateByte` take Word8 byte operands under the
   Plutus V3 semantics variant. Values outside `0..255` must fail unlifting;
   they must not wrap modulo 256. The existing `ConsByteString 511` success
   assertion and negative-replication success assertion are wrong and require
   explicit approval to correct.

Official evidence:

- [Slice denotation](https://github.com/IntersectMBO/plutus/blob/c3077e3665ffaea48bee5c7e177eb1cc0082dc75/plutus-core/plutus-core/src/PlutusCore/Default/Builtins.hs#L1307-L1321)
- [Int64 and Word8 unlifting](https://github.com/IntersectMBO/plutus/blob/c3077e3665ffaea48bee5c7e177eb1cc0082dc75/plutus-core/plutus-core/src/PlutusCore/Default/Universe.hs#L554-L586)
- [8192-byte conversion limit](https://github.com/IntersectMBO/plutus/blob/c3077e3665ffaea48bee5c7e177eb1cc0082dc75/plutus-core/plutus-core/src/PlutusCore/Bitwise.hs#L73-L141)
- [Replication limit](https://github.com/IntersectMBO/plutus/blob/c3077e3665ffaea48bee5c7e177eb1cc0082dc75/plutus-core/plutus-core/src/PlutusCore/Bitwise.hs#L573-L588)
- [Plutus V3 semantics variant](https://github.com/IntersectMBO/plutus/blob/c3077e3665ffaea48bee5c7e177eb1cc0082dc75/plutus-core/plutus-core/src/PlutusCore/Builtin/Meaning.hs#L117-L140)
- [Checked V3 `ConsByteString`](https://github.com/IntersectMBO/plutus/blob/c3077e3665ffaea48bee5c7e177eb1cc0082dc75/plutus-core/plutus-core/src/PlutusCore/Default/Builtins.hs#L1284-L1306)

The arbitrary-width shift and rotate changes are correct for the V3 variant:
large shifts zero the result, large rotates reduce modulo the bit length, and
empty inputs return empty.

## Approved kernel follow-ups

- `54fae71f0` / `a24ff4e3c`: the RED proves `max_int + 1` wrapped in
  `Sc_predicates.value_paid_to`; the GREEN accumulates in `Z` and converts only
  the final public host result. Independent RED was 71 cases with one failure;
  GREEN was 71/71.
- `bc6cb4c36` / `c4f7e3f6c`: the RED proves valid multi-asset Value projection
  failed and a negative TxOutRef index was accepted. The GREEN validates all
  nested map shapes, sums only ADA in `Z`, ignores valid non-ADA quantities,
  converts once at the host boundary, and rejects negative indices.
  Independent RED had exactly two failures; GREEN was 71/71.

## Separate compatibility finding

The CABOL builtin AST/text vocabulary calls the official `ReadBit` and
`WriteBits` builtins `testBitByteString` and `writeBitByteString`. More
importantly, CABOL models the write operation with one Integer while the
official builtin takes a list of Integer indices. The current huge-index test
therefore does not prove official `WriteBits` conformance. Treat the public
name/arity migration as a separate compatibility decision; do not hide it in
the host-width patch.

The final supported gate must use builtin-specific diagnostic assertions.
Accepting any nonempty error is too weak because a host-domain error can
masquerade as the required Plutus semantic failure.
