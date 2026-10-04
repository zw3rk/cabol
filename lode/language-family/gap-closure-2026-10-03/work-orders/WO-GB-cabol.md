# WORK ORDER — Lane G-B/cabol (bitwise builtins — CC-0100 unlock)

Stage W3 (P3, the goal §9 backlog's bitwise item; goal §2 G-B: "Bitwise
builtins exposure (CC-0100 unlock; cabol FUNCTION carrier first)").
Worktree `/Users/angerman/Projects/zw3rk/cabol-gb-cabol-gap01`, branch
`family/gb-cabol-gap01`; branch point = the post-Q-R HEAD.
Common laws: `work-orders/COMMON-LAWS.md` (binding).

## Mission

Expose the UPLC bitwise builtins in cabol via the existing `FUNCTION`
carrier, unlocking the one CC-0100 corpus row (a policy that IS
`bytes_big_from_unsigned_int` + XOR/AND/OR over two 256-bit words).
This is a **substrate lane**: the FUNCTION catalogue is the surface; no
parser work beyond what the catalogue needs.

## Ground truth

1. The catalogue: `src/cps/transform.ml`'s builtin registry (~:3970s —
   the `("sha3_256", unary_primop ...)` / `("verify-ed25519-signature",
   ternary_primop ...)` shapes) is where each FUNCTION spelling maps to
   a primop. The FUNCTION CALL surface is already sanctioned (CBL-25's
   documented spellings; test/contracts/bank_11_cheques uses
   `FUNCTION VERIFY-ED25519-SIGNATURE(...)`).
2. The primops: check `src/kernel`/`src/uplc` for the bitwise primops
   (UPLC has `byteStringXor/And/Or`, `integerToByteString`,
   `byteStringToInteger` (big-endian/signed flags) — grep
   `PXor\|PByteStringAnd\|PIntegerToByteString` in src/; if the kernel
   lacks them, ADD the primop + codegen (that is this lane's substrate
   work; the WO's ACL covers kernel/uplc for exactly this).
3. CC-0100's shape (GAP-ANALYSIS §4.1): the policy computes
   `bytes_big_from_unsigned_int(256, x)` and applies XOR/AND/OR — your
   spellings must express that computation end-to-end.

## Design constraints (controller-set)

1. **Spellings** follow the catalogue's hyphenated convention:
   `FUNCTION BYTESTRING-XOR(a, b)`, `FUNCTION BYTESTRING-AND`,
   `FUNCTION BYTESTRING-OR`, `FUNCTION INTEGER-TO-BYTESTRING`,
   `FUNCTION BYTESTRING-TO-INTEGER` — exact arity/typing per the UPLC
   semantics (integerToByteString takes width+endian+signed+int in
   UPLC; choose the honest cabol arity and document it).
2. **Fail-closed**: XOR/AND/OR over mismatched-length bytestrings
   reject located (never truncate); width overflow on
   INTEGER-TO-BYTESTRING rejects (document UPLC's own failure mode
   honestly if it returns empty — if so, surface it as a diagnostic, do
   not paper over).
3. **CC-0100 demonstration**: a test program expressing the actual
   CC-0100 computation shape (two 32-byte words, XOR/AND/OR pipeline,
   integer conversion) with concrete expected bytes asserted.
4. **Additive-only** (standard law): sweep HOLD for cabol's 154 rows
   (130 banked IMPROVEs must not regress).

## ACL (write only)

- `src/cps/`, `src/kernel/`, `src/uplc/`, `test/test_call_cps.ml`,
  `test/test_call_statement.ml`, `test/test_features.ml` (extend
  additively; a new `test/test_gb_bitwise.ml` preferred + `test/dune`
  additively per the V-C ratification), and your report
  `lode/language-family/gap-closure-2026-10-03/lanes/GBcabol-REPORT.md`

## Definition of done

Per COMMON-LAWS plus: each new FUNCTION has (a) a value-level test with
concrete bytes/integers asserted through the full pipeline, (b) a
located diagnostic test (length mismatch, width overflow), (c) the
CC-0100-shape demonstration test. REGISTER PROPOSAL amends CBL-25's
catalogue sentence. Do NOT edit register files.
