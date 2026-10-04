# GB-cabol lane report — bitwise FUNCTION carrier (CC-0100 unlock)

Worktree `/Users/angerman/Projects/zw3rk/cabol-gb-cabol-gap01`, branch
`family/gb-cabol-gap01`, branch point `2dd36f6f8` (post-Q-R HEAD).
Worker: GLM-5.3-Flash per COMMON-LAWS. Status: **done** (no blockers).

## 1. Summary

The UPLC bitwise builtins were already carried end-to-end by the substrate
(`PXorByteString`/`PAndByteString`/`POrByteString`/`PIntegerToByteString`/
`PByteStringToInteger` primops, `src/uplc` codegen, arity table
`src/uplc/validator.ml:64-84`), reachable through the legacy FUNCTION
spellings `AND/OR/XOR-BYTESTRING` and `INTEGER-TO-BYTESTRING`/
`BYTESTRING-TO-INTEGER` (`src/cps/transform_expr.ml`, the `fn_upper`
dispatch). This lane adds what the WO names and what fail-closed policy
use requires:

- **New spellings** `FUNCTION BYTESTRING-AND(flag, a, b)`,
  `FUNCTION BYTESTRING-OR(flag, a, b)`, `FUNCTION BYTESTRING-XOR(flag, a, b)`
  (hyphen + underscore variants, catalogue convention) lowering to the
  same primops **behind an equal-length guard**: compile-time located
  reject on literal operands of different lengths, runtime
  `lengthOfByteString ×2 → equalsInteger` branch that errors the script
  (UPLC `Error` term — fail-closed) instead of letting UPLC zero-pad the
  shorter operand.
- **Located arity diagnostics** for the three new spellings (was a bare
  unlocated `UnsupportedPattern` on the legacy path).
- **`FUNCTION INTEGER-TO-BYTESTRING` literal pre-checks**: located
  compile-time reject for literal negative width, literal negative value,
  and literal width overflow (`value ≥ 2^(8·width)`), documenting UPLC's
  own failure mode; accepted programs lower byte-identically.
- **Additive-only pin**: the legacy `AND/OR/XOR-BYTESTRING` (and
  `*-BYTES`) spellings keep their exact raw lowering (flag straight to
  UPLC, zero-extension semantics) because the blaster theorem corpus
  pins it byte-for-byte (`test/test_blaster_theorem.ml:17456`
  `test_generator_lowers_bitwise_bytestring_function_theorem_operands`
  asserts `andByteString true ((...append_bytestring__aa___beneficiary_pkh_ …))`
  on a 58-vs-56-byte mismatched AND). That test passed unchanged in the
  full suite.

Files touched: `src/cps/transform_expr.ml` (dispatch + two helpers),
`test/test_gb_bitwise.ml` (new, 9 cases), `test/dune` (additive stanza),
this report.

Commits:
- `1873c5a25` — gb-cabol: fail-closed BYTESTRING-AND/OR/XOR +
  INTEGER-TO-BYTESTRING literal checks
- `2c4d35524` — gb-cabol: test/test_gb_bitwise.ml — 9 value-level cases
- (this commit) — lane report

## 2. Semantics table

| Surface spelling | Arguments | Returns | Lowering (one sentence) | Failure mode |
|---|---|---|---|---|
| `FUNCTION BYTESTRING-AND(f, a, b)` (also `BYTESTRING_AND`) | `f` Bool (UPLC extend-to-left flag; irrelevant at equal length), `a`, `b` ByteString | ByteString | Length guard (`lengthOfByteString a`, `lengthOfByteString b`, `equalsInteger`) then `andByteString f a b` | Length mismatch: located compile-time `file:line:col` reject on two literals; runtime script `Error` (fail-closed) otherwise — never zero-padded |
| `FUNCTION BYTESTRING-OR(f, a, b)` (also `BYTESTRING_OR`) | same | ByteString | same guard, `orByteString` | same fail-closed |
| `FUNCTION BYTESTRING-XOR(f, a, b)` (also `BYTESTRING_XOR`) | same | ByteString | same guard, `xorByteString` | same fail-closed; also the located arity reject (≠3 args) |
| `FUNCTION INTEGER-TO-BYTESTRING(endian, width, value)` (pre-existing spelling, now checked) | `endian` Bool (TRUE = big-endian), `width` non-negative integer, `value` non-negative integer | width-byte ByteString | unchanged `integerToByteString` ternary primop application | Negative width/value or `value` not fitting `width` bytes: located compile-time reject when both are literals; on-chain UPLC fails the script (spec: CIP-121 — `integerToByteString` **errors**, it never returns an empty/padded stand-in; width 0 + value 0 is the one legal empty result) |
| `FUNCTION BYTESTRING-TO-INTEGER(endian, bytes)` (pre-existing) | `endian` Bool (TRUE = big-endian), `bytes` ByteString | Integer (unsigned decode) | unchanged `byteStringToInteger` binary primop application | Total — no failure mode; empty bytes decode to 0 |

Legacy `AND/OR/XOR-BYTESTRING` / `*-BYTES` spellings: unchanged raw
lowering; UPLC zero-extends the shorter operand per the flag. Kept for
theorem-corpus compatibility; the register proposal directs policy
translations to the new spellings.

The honest cabol arity for `INTEGER-TO-BYTESTRING` is **3**
`(endian, width, value)`: UPLC's `integerToByteString` is
`Bool → Integer → Integer → ByteString` (`src/uplc/validator.ml:83`).
The WO's parenthetical "width+endian+signed+int" names one argument UPLC
does not have — there is no signedness flag; negative values are a
failure, not an encoding. Recorded here rather than silently followed.

## 3. Test evidence

New `test/test_gb_bitwise.ml` (9 OUnit2 cases, all green) — value-level
through the FULL pipeline (parse → CPS →
`Backend.Compile.compile_from_cps` → emitted UPLC text), following the
V-C exemplars in `test/test_call_cps.ml`:

- `xor value-level full pipeline` — `BYTESTRING-XOR(FALSE, x"00ff", x"0ff0")`:
  emitted UPLC contains `#00ff`, `#0ff0`, `xorByteString`,
  `lengthOfByteString`, `equalsInteger`; CPS has exactly 1 user-level
  `PXorByteString`, ≥2 `PLengthOfByteString`, and the named
  length-mismatch `TError`.
- `and/or value-level full pipeline` — `andByteString`/`orByteString`
  plus concrete bytes and guard; 1 user-level primop each.
- `underscore aliases` — `BYTESTRING_XOR` dispatches to the same handler.
- `length mismatch located diagnostic` — exact message
  `FUNCTION BYTESTRING-XOR: operand length mismatch (2 vs 4 bytes) — …`
  at raw `gb_malformed.cabol:29:8` (0-based col; CLI prints 9), filename
  checked.
- `arity located diagnostic` — exact 3-argument message at `29:8`.
- `i2bs width overflow located diagnostic` — exact message
  `… value 300 does not fit in width 1 (1 byte(s)) — …` at `29:8`.
- `i2bs/bs2i value-level full pipeline` — width-32 big-endian encode of
  `1234567890123456789` + decode, consumed by an IF so DCE cannot erase
  the leg; UPLC contains `integerToByteString`, `byteStringToInteger`,
  `(con integer 32)`, `1234567890123456789`.
- `CC-0100 shape demonstration` — two 32-byte hex words + the full
  pipeline (`INTEGER-TO-BYTESTRING(TRUE, 32, n)` → XOR → AND → OR →
  decode); asserts the concrete 64-hex-digit byte constants of both
  words in the emitted UPLC and 1 user-level primop per leg.
- `legacy spellings lowering unchanged` — `XOR-BYTESTRING` keeps 1 raw
  `PXorByteString`, **zero** added `PLengthOfByteString`, no mismatch
  `TError` (additive-only pin).

Commands run and results (all serialized `DUNE_CACHE=enabled … -j 1`):

| Command | Result |
|---|---|
| `dune build -j 1` | exit 0, zero errors/warnings |
| `dune exec test/test_gb_bitwise.exe` | `Ran: 9 tests … OK` |
| `dune test -j 1` (full suite) | exit 1 with **exactly the 13 recorded base signatures** (`lode/language-family/gap-closure-2026-10-03/base-test-failures.txt`): `a4g-fc05-residual:12`, `constant provenance:6`, `constant provenance:7`, `CPS producer seams:0/1/10/11/12/13`, `flagship-envelope:5`, `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`, `threshold-v2:15` — **zero new failing signatures**; the `gb-bitwise` exe shows `Ran: 9 tests … OK` inside the run (log line 4035) |
| `make compile-examples` | exit 2, 153 `✗`; the ✗ list is **byte-identical** (`diff` empty) to a clean checkout of base `2dd36f6f8` built and run the same way (also 153) — zero lane-added failures. (First base attempt without a prior `dune build` produced 252 spurious ✗ because `dune exec --no-build` had no exe; discarded, rerun after building base.) |
| `make test-golden-uplc` | exit 2 at base AND at lane HEAD with **byte-identical logs** (differing only in worktree path/tmp timestamps): fail-on-first mismatch `always_accept` — pre-existing V3-preamble-shape golden drift, unrelated to bitwise (diff region: `v3_shape_tag_equal_*`); zero lane-added golden diffs |
| `dune exec cabol -- compile /tmp/gb_cc0100.cabol -O 1` (CLI end-to-end) | exit 0; emitted UPLC contains `#aaaa…` (64 hex digits), `#bbbb…`, `(con integer 32)`, `(con integer 1234567890123456789)`, and `xorByteString`/`andByteString`/`orByteString`/`integerToByteString`/`byteStringToInteger` |
| CLI diagnostic probes | literal mismatch → `CPS transformation error: /tmp/gb_mismatch.cabol:28:8: FUNCTION BYTESTRING-XOR: operand length mismatch (2 vs 4 bytes) …`, exit 1; arity → `…:28:8: FUNCTION BYTESTRING-XOR expects 3 arguments …`; overflow → `…:28:8: FUNCTION INTEGER-TO-BYTESTRING: value 300 does not fit in width 1 (1 byte(s)) …` |
| FC00–FC07 parse sweep | `dune exec cabol -- parse examples/family/contracts/FC0*/cabol/ref.cabol` → exit 0 ×8 |

## 4. Fixture pin check

`shasum -a 256` before and after — **identical** to each other and to
`fixture-pins-stage0.txt`:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits before = after = **exit 0 ×5 with byte-identical output**
(`diff` of each captured route output before vs after: empty). Note:
COMMON-LAWS' "exit 1 expected" is stale at this branch point — the Q-R
route-landing lanes flipped all five locked fixtures to accept at HEAD
(`QRcabol-REPORT.md` records cabol exit 0); the law's operative
requirement (byte-identical before/after) is what this lane verifies and
meets.

## 5. GAP-class retirement claim

Retires (narrows to a translation task) **GAP-ANALYSIS-2026-10-02 §4.1
class 1 "CC-0100 bitwise ops"** — the T-26/T-27/T-31 capability-gap
record (`reviews/t31-final/dispositions/REVIEW.md:195`: "`bitwise.py:20-23`
uses `bytes_big_from_unsigned_int` + `xor_byte_string`"; upheld at
`reviews/dispositions-t27/capability-gap/REVIEW.md:20`). The unit's
LIMITATIONS bullet shape this unblocks is the "bitwise ops not
expressible" class: `bytes_big_from_unsigned_int` now spells as
`FUNCTION INTEGER-TO-BYTESTRING(TRUE, 32, n)` and the XOR/AND/OR legs as
`FUNCTION BYTESTRING-XOR/AND/OR` over two 32-byte words — demonstrated
end-to-end with concrete bytes by `test_gb_cc0100_shape_demonstration`.
The actual row flip in `coverage.jsonl`/sweep is the controller's H-2
re-verification, not claimed here.

## 6. Uncertainties / findings

1. **UPLC failure-mode documentation is spec-derived, not executed.**
   CIP-121/Plutus semantics: `integerToByteString` errors on negative
   width/value and width overflow (never returns empty);
   `byteStringAnd/Or/Xor` zero-pad the shorter operand per the
   extend-to-left flag. `pluc` execution is not wired on this host
   (AGENTS.md: "pluc is not fully ready"), so the on-chain failure
   claims rest on the spec; the compile-time literal checks make the
   common cases fail at `file:line:col` before any on-chain reliance.
2. **`INTEGER-TO-BYTESTRING` literal pre-checks tighten one corner.** A
   program that literally wrote `INTEGER-TO-BYTESTRING(TRUE, 1, 300)`
   previously compiled (to a validator that could only fail on-chain);
   it is now a located compile-time reject. No existing test, contract,
   example, or golden exercises that shape — evidenced by the identical
   full-suite signature set, the byte-identical compile-examples ✗ list,
   and the byte-identical golden log vs base. Programs with in-range
   literals or variable operands lower byte-identically (the pre-check
   is a pure compile-time gate before the unchanged lowering).
3. **Legacy spellings deliberately keep UPLC zero-extension.** Making
   `AND/OR/XOR-BYTESTRING` fail-closed would have changed the blaster
   theorem corpus's pinned lowering (`test_blaster_theorem.ml:17456-17491`
   asserts the raw application on mismatched 58/56-byte operands) — an
   existing-test regression the additive-only law forbids. The new
   spellings carry the policy semantics; the register proposal directs
   translators accordingly.
4. **Negative literal operands are not spellable in FUNCTION args**
   (the operand grammar has no `MINUS INTEGER_LITERAL`,
   `src/parser/parser.mly:2738`), so the negative-width/value located
   rejects are defense in depth, reachable only via variables at runtime
   (where UPLC fails the script — fail-closed) or a future grammar
   change. The WO-named diagnostics (length mismatch, width overflow)
   are both tested at exact positions.
5. Dead-code elimination removes pure-primop legs whose result is
   unconsumed (observed while writing the tests: an unconsumed
   `BYTESTRING-TO-INTEGER` COMPUTE vanishes at -O 1; can-fail builtins
   like `integerToByteString` survive). The test programs consume every
   leg so the asserted builtins are load-bearing. Not a defect of this
   lane — recorded because it surprises value-level test authors.

## 7. REGISTER PROPOSAL

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.
Numbering: continues after CBL-30 as **CBL-33** (queued CBL-31/CBL-32
rows from other lanes are controller-owned; renumber as needed). Also
apply the two-line CBL-25 annotation below.

---

**CBL-33 — Bitwise word policies: `BYTESTRING-XOR/AND/OR` are
fail-closed and equal-length; `INTEGER-TO-BYTESTRING` is
`bytes_big_from_unsigned_int`.** Bitwise policy over fixed-width words
(256-bit masks, digests-as-words) is spelled with the FUNCTION carrier:
`FUNCTION INTEGER-TO-BYTESTRING(TRUE, <width>, <n>)` is
`bytes_big_from_unsigned_int` (TRUE = big-endian; width in bytes, 32 for
a 256-bit word), `FUNCTION BYTESTRING-TO-INTEGER(TRUE, <bytes>)` decodes
back (unsigned; total), and `FUNCTION BYTESTRING-XOR/AND/OR(flag, a, b)`
combine two words (the flag is UPLC's extend-to-left switch — irrelevant
once lengths are equal, and policy code must keep them equal). The
`BYTESTRING-*` spellings **fail closed on length mismatch**: two literal
operands of different lengths are a located compile-time reject; any
runtime mismatch errors the script — CABOL never zero-pads a policy
computation. The legacy `AND/OR/XOR-BYTESTRING` (and `*-BYTES`)
spellings keep UPLC's raw zero-extension semantics (theorem-corpus
compatibility) and MUST NOT be used for policy legs. Width honesty:
`INTEGER-TO-BYTESTRING` rejects literal negative width/value and literal
width overflow at compile time (UPLC itself errors the script on those —
it never returns a padded or empty stand-in; width 0 + value 0 is the
one legal empty result).

DO (the CC-0100 shape — two 32-byte words, XOR/AND/OR pipeline):

```cobol
       MOVE x"aaaaaaaa…32 bytes…" TO WS-WORD-A.
       MOVE x"bbbbbbbb…32 bytes…" TO WS-WORD-B.
       MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 32, WS-AMOUNT)
            TO WS-MASK.
       MOVE FUNCTION BYTESTRING-XOR(FALSE, WS-WORD-A, WS-WORD-B)
            TO WS-XOR-W.
       MOVE FUNCTION BYTESTRING-AND(FALSE, WS-XOR-W, WS-MASK)
            TO WS-AND-W.
       MOVE FUNCTION BYTESTRING-OR(FALSE, WS-AND-W, WS-WORD-A)
            TO WS-OR-W.
       COMPUTE WS-N = FUNCTION BYTESTRING-TO-INTEGER(TRUE, WS-OR-W).
```

DON'T: `FUNCTION XOR-BYTESTRING(FALSE, WS-PKH, "bb")` as a policy leg
(legacy spelling — silently zero-pads the 2-byte operand to 56 bytes);
mixing 32-byte and 28-byte operands under `BYTESTRING-XOR` and
expecting padding (located reject / script error — that mismatch IS the
bug the spelling exists to catch); `FUNCTION INTEGER-TO-BYTESTRING(TRUE,
1, 300)` (located compile-time reject — raise the width); a signed
reinterpretation of `BYTESTRING-TO-INTEGER` (it is unsigned; there is no
signedness flag in UPLC).

**CBL-25 annotation** (the CALL/FUNCTION catalogue bullet gains): the
bitwise catalogue is sanctioned per CBL-33 — `BYTESTRING-XOR/AND/OR` for
policy legs (fail-closed, equal-length), `INTEGER-TO-BYTESTRING` /
`BYTESTRING-TO-INTEGER` for word↔integer conversion; the legacy
`AND/OR/XOR-BYTESTRING` spellings remain theorem-corpus surface only.
The "whole-record structural equality" gap bullet is unchanged.

---

*Checks run for this section: see §3 — all commands executed 2026-10-05
in `cabol-gb-cabol-gap01` at HEAD `2c4d35524` (+ report commit), base
comparisons against a clean build of `2dd36f6f8`.*
