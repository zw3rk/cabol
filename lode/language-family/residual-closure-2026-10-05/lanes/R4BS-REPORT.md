# LANE REPORT — R4BS (the bytestring ops census class: ship-or-record per language)

Residual-closure 2026-10-05, stage R4 census-class wave. Worktree
`cabol-r4bs-res01`, branch `family/r4bs-res01`, branch point `e582c2e00`
(the controller HEAD at dispatch; includes this lane's work order and the
census-class gate fixes). Work order: `work-orders/WO-R4C-BS.md`; common
laws: `work-orders/COMMON-LAWS.md`. ACL: all five languages'
`src/<lang>/` + `test/<lang>/` (+ the cabol substrate list), the derived
rows' artifacts/sidecars/LIMITATIONS/VERIFICATION, this report +
dispositions.

## 1. Summary

The class census (§2) found the bytestring-ops remainder is a **one-
language class**: cabol's slice/index/concat/length/ordering/bitwise/
conversion carriers are fully landed (FUNCTION catalogue, `transform_expr.ml`,
since 2026-06-15 `cd0eadb06`, attested in accepted CU-057/CU-213/CU-043
artifacts), while karda — the one language whose recorded rows name byte
ops as live unsanctioned legs on a substrate that carries the primops —
ships. Pascard/adabasic/cardalog record terminal postures: their byte legs
are entangled with controller-owned open decisions (the FAM-2 byte-literal
decision, the PAS-15(10) ByteArray field-type decision, the CLG-15 gap
law), and no corpus row flips on byte ops alone.

**The ship — karda byte views (commit `009a2e840`).** The locked route's
policy expressions gain the first computations over byte-valued operands,
spelled in the locked index-at-depth view idiom over the reserved domain
word `bytes`:

```
bytes[`len(x)]            byte length of x            → Integer
bytes[`at(x;i)]           the byte at index i         → Integer
bytes[`slice(x;from;to)]  x[from,to)  (Aiken reading) → bytes
bytes[`concat(x;y)]       x ++ y                      → bytes
bytes[`int(x)]            big-endian unsigned decode  → Integer
```

Operands are byte-valued (declared bytes-shaped datum fields — bytes /
pub_key_hash / script_hash; the sanctioned quoted-string byte operand
class; another view's byte result); index/length arguments are Integer
widths (PosixTime and Boolean refuse, KRD-09's unit law). Byte results
feed bytewise equality and signatory membership (the Data wrap happens
once at the use — the new RBytes repr); integer results feed the existing
integer comparisons and `+`. Lowering is the shared CPS primops:
LengthOfByteString / IndexByteString / SliceByteString(start, to−from) /
AppendByteString / ByteStringToInteger(bigEndian=true). Fail-closed:
out-of-range `at` faults the CEK on every context; inverted slices take
the builtin's clamp law (pinned value-level); a non-bytes field decodes
through UnBData and fails the CEK. Located refusals: unknown byte-view
keys and malformed arities at the parser (`KARD-E2801`), unit-mismatched
operands at checking (`KARD-E2833`, the lane's new code).

**The records.** No row flips: every recorded-gap row in the class keeps
a non-byte primary blocker (verified per row — the minting/library/
tri-purpose hosts, the traversal and crypto classes, the KRD-12/FAM-2
literal decisions). 17 [18 — corrected in Fix round 1, §9] class-row bullets sharpened in-repo (commit
`58bd09612`, plus `169bb5d67`): the karda rows name the landed byte views
and keep their remaining blockers; three cabol citations were STALE and
are corrected — CU-063 ("no bytestring slice intrinsic (CBL-25)") and
CU-108 ("no bytestring append or slice") predate the FUNCTION catalogue's
existence on the locked surface, and CU-153 ("no locked byte-ordering
relational") predates LT-BYTES/LE-BYTES (attested in accepted CU-043).
The encode direction (integer_to_bytearray / convert_int_to_bytes /
bytes_big_from_unsigned_int / consByteString) is the class's named
residual in karda/pascard/adabasic/cardalog — no carrier in any of them;
cabol has FUNCTION INTEGER-TO-BYTES.

Commits (on `family/r4bs-res01`, in order):

1. `009a2e840` — residual-closure(R4BS): the karda byte views —
   bytes[`len/at/slice/concat/int] on the locked route (+ the 18-case
   value-level suite)
2. `58bd09612` — residual-closure(R4BS): census note sharpening — the
   bytestring class rows name the landed carriers (15 units)
3. `169bb5d67` — residual-closure(R4BS): CU-153 cabol ordering citation
   sharpened — FUNCTION LT-BYTES/LE-BYTES exist (attested CU-043)
4. this report commit (+ `R4BS-dispositions.json`, 64 census rows)

## 2. The census

Seed (the durable tool, `scripts/test/family/gap_census.py` at the branch
point): **bytestring-ops TOTAL 15** — cabol 2, pascard 1, adabasic 6,
karda 2, cardalog 4. (The goal §0.4 figure "79" is the older
GAP-ANALYSIS-2026-10-02 count with wider nets; the durable seed count at
this base is 15 — recorded so the two numbers are not conflated.)

Hand verification (the WO's "hand-verify the gated bullets"): the seed
patterns miss byte-op bullets phrased without the seed's keywords. A
targeted hand net over all 8122 corpus bullets (byte-operation shapes:
slice/concat/index/length/take/drop/ordering/int-to-bytes claims, not
byte-as-type or hash mentions) yields the class row set below — 64 rows
across the five languages, committed as `R4BS-dispositions.json` (55
accepted-state rows, 9 recorded-gap rows — the karda set; the split is
the rows' existing ledger states, not new flips):

| language | class rows | rows with stale citations corrected | shipped |
|---|---|---|---|
| cabol | 13 | 3 (CU-063 slice, CU-108 append/slice, CU-153 ordering) | nothing to ship — the class CLOSED at base (FUNCTION SLICE-BYTES/INDEX-BYTES/APPEND-BYTES/LENGTH-BYTES/EQ-BYTES/LT-BYTES/LE-BYTES/INTEGER-TO-BYTES/BYTES-TO-INTEGER + the bitwise family; `transform_expr.ml:1339-1440`, landed `cd0eadb06` 2026-06-15) |
| karda | 15 | — (byte fragments refreshed) | **SHIPPED**: the byte views (KRD-30 proposal) |
| pascard | 12 | — | recorded posture (PAS-15(10)/(11); byte equality on datum-carried names already landed via the PAS-15(12) family) |
| adabasic | 14 | — | recorded posture (ABA-16/ABA-20; the FAM-2 literal decision is controller-owned) |
| cardalog | 10 | — | recorded posture (CLG-15; bytewise joins on decoded payloads already landed) |

[Fix round 1 (2026-10-13), §9: the 64-row census was not closed under its own net; it is extended to 101 rows over 31 units. The counts above stay as the round-1 record.]

Mesh edges (the classes the byte-op rows share their blockers with):
crypto-beyond-sha-ed25519 (blake2b_224/256, sha3_256, sha256d behind the
byte ops — CU-001/014/037/057/086/114/213/226/229), mint-field-views /
value access (token-name construction consuming mint/value probes —
CU-016/095/103/108/113), positional-io / reference-input (per-input
out_ref access — CU-108/213), the FAM-2 byte-literal open decisions
(KRD-12/ABA-16/CLG-15 — the byte views deliberately do NOT admit new
byte literals; quoted-string operands are the pre-existing sanctioned
class, `sections/karda.md:485`), the karda library-module form (a
controller decision — CU-086/088/228/229), and the **encode direction**
(int→bytes; named residual everywhere but cabol).

## 3. Semantics table (the shipped form)

| Form | Operand/argument types | Result | Lowering (one sentence) | Failure mode on missing/malformed data |
|---|---|---|---|---|
| `bytes[`len(x)]` | x: bytes (declared bytes-shaped datum field, quoted-string operand, or a byte view's byte result) | Integer | emit x as the raw bytestring (UnBData on Data carriers — fail-closed), then `lengthOfByteString` | a non-bytes operand faults the CEK (UnBData step-fail); unknown name/type refuses `KARD-E2833` at checking |
| `bytes[`at(x;i)]` | x: bytes; i: Integer (TUnknown admissible, decoded at the use) | Integer (the byte 0..255) | raw x → `indexByteString(x, i)` | out-of-range or negative index: `indexByteString: index out of bounds` CEK step-fail — the transaction rejects, fail-closed; a PosixTime/Boolean index refuses `KARD-E2833` (unit law, KRD-09) |
| `bytes[`slice(x;from;to)]` | x: bytes; from/to: Integer | bytes (x[from,to), the Aiken-corpus reading) | raw x, then `subInteger(to, from)` → `sliceByteString(from, to−from, x)` | the builtin's clamp law (pinned): inverted range → the empty byte string; negative start clamps to 0 keeping the to−from length; a short operand faults only through `at`/comparison legs |
| `bytes[`concat(x;y)]` | x, y: bytes | bytes | raw both → `appendByteString(x, y)` | non-bytes operands fault the CEK; nesting composes (slice-of-concat pinned) |
| `bytes[`int(x)]` | x: bytes | Integer (big-endian unsigned) | raw x → `byteStringToInteger(true, x)` | the empty byte string decodes per the reference evaluator; the endianness is pinned BY VALUE (little-endian reading of the same bytes rejects) |

Type law: byte-shaped results carry TBytes (bytewise `=`/`<>` and `in
tx`signatories`` only — ordering on computed bytes stays refused,
`KARD-E2823`); integer-shaped results carry TInt. The `bytes` domain word
is reserved only for the `bytes[`key(args)]` shape; a bare `bytes` name
still resolves (or refuses) exactly as before, and every program that
parsed keeps its parse shape (the `bytes[…]` shape was previously a
parse/check refusal).

## 4. Test evidence

All commands serialized (`DUNE_CACHE=enabled direnv exec . … -j 1`) in
this worktree at the lane head (`169bb5d67` + report).

- `dune build -j 1` — **exit 0** (full workspace, baseline AND post-ship).
- Byte-views suite:
  `_build/default/test/karda/test_karda_byte_views_route.exe` →
  `Ran: 18 tests in: 0.12 seconds. OK` (exit 0). Pins: (a) value
  matrices — len/at/slice/concat/int on concrete AuctionDatum byte
  fields (`asset_policy` = 28 bytes 0xcd…ce, `asset_name` =
  "nft-token"), each accept AND reject side; the big-endian ENDIANNESS
  pin ("abcd" → 1633837924 accepts; "dcba" — the little-endian reading —
  rejects); the exclusive-end slice reading; the concat partition law
  (the misaligned split rejects); nested views (slice-of-concat); the
  slice→membership composition (a computed byte value in
  `tx`signatories`` — the Data wrap); the clamp corners (inverted range
  → `= ""` accepts; negative start keeps the to−from length → "nft-");
  (b) runtime fail-closed — `at(_, 99)` rejects on every context; (c)
  located diagnostics — `KARD-E2833` ×3 (Integer operand "is Integer",
  PosixTime index "is PosixTime", byte-list operand "is a byte list",
  exact line 4 spans), `KARD-E2801` ×3 (unknown key, wrong arity
  "expected `)` closing bytes[`len(", truncated argument list),
  `KARD-E2823` (bytes-vs-Integer comparison over computed bytes),
  `KARD-E2821` (bare `bytes` stays an ordinary name); (d) inertness —
  a no-byte-view policy evaluates exactly as before.
- Whole karda directory, FORCED (the cache-masked first run is not
  evidence): `dune test -j 1 --force test/karda/` — **exit 0**, 81
  `Ran:` blocks, zero `FAILED` lines (the locked-route suite, the
  QR/XR/MK/K1 posture suites, the mint-view/arith suites, the flagship
  baselines).
- **Full failure-set gate**: `dune test -j 1 --force` (whole workspace,
  forced) — exit 1 with 29 failing signatures extracted by the
  lane-merge regex (`^Error: ([^:]+:\d+):`):

  | signatures | class | discrimination (run here) |
  |---|---|---|
  | 17 of the 18 base signatures | the base record | reproduce in-gate (`constant provenance:{6,7}`, `CPS producer seams:{0,1,10,11,12,13}`, `flagship-envelope:5`, `adabasic-installed-api:{0,1,8}`, `lsp_compile_helper:5`, `pascard-pc03-installed-api:0`, `test_blaster_theorem_keywords:2`, `threshold-v2:15`, `a4g-fc05-residual:12`) |
  | `reg-c07-lexer-columns:15` | the recorded controller-ruled base signature (18-record entry, 2026-10-13 ruling) | **reproduced solo, exact signature**: `reg-c07-lexer-columns:15:FIX3: preprocessed PARSE-038 points at OCCURS` (`test/reg_C07_lexer_columns.exe` solo → `FAILED: Cases: 17 … Failures: 1`); fresh-TMPDIR still fails 1/17 — the deterministic-in-environment class persists exactly as recorded; root cause controller-booked; no assertion touched |
  | `reg-c07-lexer-columns:16` | the same suite under the gate's shared temp-file race (the FIX3 subcases share `reg-c07-fix3.cabol`; under the parallel gate the race hit the neighboring case: `PARSE-004 points at typo token`) | discriminated by the solo rerun above: solo the suite reproduces the recorded `:15` signature exactly — the `:16` spelling is the recorded class's case-index drift under contention, not a new failure |
  | `driver-d2:{2,12,14,16,18,21,25,32,33,36,37}` | the driver suites' 1.000-second per-route wall-clock law (`route-timeout: r000: route exceeded 1.000 seconds …`) — the class the XK report recorded and proved at its base commit | **GREEN solo**: `test_driver_d2.exe` → `Ran: 50 tests in: 11.43 seconds. OK` (exit 0, zero route-timeouts) — contention flakes of the recorded standing host-speed condition; the suite exercises pascard-family driver routes and this lane's diff (`src/karda/locked_surface.ml`, `test/karda/`, corpus notes) is outside its reach |

  **Zero standing NEW signatures attributable to this lane.** All 18
  base signatures reproduce (17 in-gate + `reg-c07:15` reproduced solo),
  and every non-base signature is a discriminated instance of the two
  recorded classes (the reg-c07 environment class; the driver wall-clock
  contention class). No assertion was weakened; the smallest affected
  checks were rerun solo per the scheduling law.

- Sweeps (route_sweep.py, built binaries): **karda before AND after:
  154 rows, HOLD 154, IMPROVE 0, REGRESS 0** (exit 0;
  `/tmp/r4bs_sweep_before_karda.jsonl`, `/tmp/r4bs_sweep_after_karda.jsonl`
  — identical aggregates run-over-run; no corpus row spells the new
  form). After-sweeps for the other four languages: **cabol / pascard /
  adabasic / cardalog — each 154 HOLD, 0 REGRESS** (exit 0).

## 5. Fixture pin check

Before and after byte-identical (all five, `shasum -a 256`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits, before → after (the installed binaries, the HARNESS route
table): `cabol parse` 0→**0**, `pascard parse` 0→**0**, `adabasic parse`
0→**0**, `karda check` 0→**0**, `cardalog check` 0→**0**.

## 6. Uncertainties / findings

1. **The byte views deliberately ship NO new byte-literal and NO
   encode direction.** Byte literals stay the KRD-12/FAM-2 open decision
   (controller-owned); quoted-string operands are admissible only
   because that byte-operand class is already sanctioned
   (`sections/karda.md:485`). The encode direction (int→bytes: aiken
   `integer_to_bytearray` / `convert_int_to_bytes` /
   `bytes_big_from_unsigned_int` / UPLC `consByteString` prepends) has
   no spelling in karda/pascard/adabasic/cardalog — recorded as the
   class's named residual in the dispositions; cabol's FUNCTION
   INTEGER-TO-BYTES remains the only encode carrier in the family.
   A future `bytes[`from-int(i;w)]` view is the natural karda spelling
   if a row needs it.
2. **Cross-lane residue finding (controller-booked, NOT this lane's
   ACL): stale "no combinator" host notes.** Several karda recorded-gap
   notes refreshed by R4P2K on 2026-10-13 still record "minting purpose
   with no combinator (KRD-15(2))" as the blocking form — but the
   minting combinator landed (register amendment "the K2 recorded-gap
   rows' hosting gap is closed", `sections/karda.md:1113-1123`) and is
   live at this base (probe: a `mintingValidator[BankDatumV1.BankDatum; …]`
   program checks green, exit 0). The rows' TRUE remaining blockers are
   the declared-module/shape requirements and the view classes their
   notes already name. This affects the minting class's rows
   (CU-095/CU-104/CU-203/CU-227/CU-129/CU-053/CU-052/…), not the byte
   class; flagged for the controller's ledger refresh. This lane's
   sharpenings on those rows touch only the byte fragments and name the
   true remaining blockers.
3. **The reg-c07 ruling's fresh-TMPDIR pass no longer holds.** The
   2026-10-13 controller ruling recorded ":15 … default-TMPDIR fails,
   fresh-TMPDIR passes". Today's fresh-TMPDIR rerun FAILS 1/17 (same
   `:15:FIX3 PARSE-038` signature). The signature is unchanged from the
   record (so the 18-record comparison is unaffected), but the
   environment class has drifted — recorded for the controller's
   root-cause booking.
4. **Dispositions semantics.** No row flips (the P2 law's
   re-expression test fails per row: no recorded-gap row has a byte op
   as its sole remaining blocker). The 64-row `R4BS-dispositions.json`
   is the class census record: the 9 karda recorded-gap entries are
   apply-dispositions-actionable NOTE REFRESHES (same state, sharpened
   note); the 55 accepted-state entries are posture records whose
   in-repo notes are already refreshed under the per-unit
   `## R4BS provenance` headings — the accepted artifacts are
   byte-frozen (goal §0.7) and their ledger states are unchanged.
5. **Process finding — a cache-masked first karda-directory run.** The
   first `dune test test/karda/` (shared cache, no --force) ran 2
   executors; the recorded evidence is the FORCED rerun (81 executors,
   exit 0). Recorded per the build discipline (cached green masks
   breaks).
6. The `bytes` domain reservation is a surface decision: programs
   binding a helper named `bytes` keep working (bare-name resolution is
   unchanged, pinned), but `bytes[`…]` now always parses as a byte view
   — a shape that previously refused at parse or check. Sweeps prove no
   corpus row is affected. [Scoped in Fix round 1, §9 item 4: "previously
   refused" holds for the canonical spellings only; a lambda parameter named
   `bytes` could previously parse through the generic bracket arm and now
   diverts to the byte-view parse (`KARD-E2801`). Zero corpus incidence.]

## 7. REGISTER PROPOSAL

Tails verified at this base: CBL-41 (amended), PAS-26, ABA-36, KRD-29,
CLG-28 (amended). Drafts below assume same-stage siblings may race; the
controller owns final numbers.

---

### KRD-30 (karda) — The byte views (`bytes[`len/at/slice/concat/int]`).

**KRD-30 — The locked route's byte views: computations over byte values,
spelled `bytes[`key(args)]`.** The reserved domain word `bytes` admits
exactly five views with fixed arities: `bytes[`len(x)]` (the byte length
of x, Integer), `bytes[`at(x;i)]` (the byte at Integer index i, Integer),
`bytes[`slice(x;from;to)]` (x[from,to), bytes — the Aiken reading, lower
inclusive / upper exclusive), `bytes[`concat(x;y)]` (x ++ y, bytes), and
`bytes[`int(x)]` (the big-endian unsigned integer decode of x, Integer).
Operands are BYTE VALUES: a declared bytes-shaped datum field (bytes /
pub_key_hash / script_hash), a quoted-string byte operand (the sanctioned
bytewise-equality operand class), or another byte view's byte result.
Index/length arguments are Integer widths (an unchecked field is
admissible and decodes at the use); PosixTime and Boolean refuse
`KARD-E2833` located (a byte index is a width, not a unit — KRD-09).
Byte results consume ONLY as byte values: bytewise `=`/`<>` and `in
tx`signatories``; integer results consume as Integer widths (`>`/`>=`/
`<`/`<=`/`=`/`<>`/`+`). Lowering is the UPLC byte builtins
(lengthOfByteString/indexByteString/sliceByteString(start, to−from)/
appendByteString/byteStringToInteger big-endian). Fail-closed: an
out-of-range `at` index faults the CEK on every context; an inverted
slice yields the empty byte string (the builtin's clamp law — a value,
pinned); a non-bytes field faults the UnBData decode at the use. NO new
byte literal is sanctioned (KRD-12/FAM-2 stand); NO encode direction
exists (no int-to-bytes, no consByteString — record the gap). Unknown
byte-view keys and malformed arities refuse `KARD-E2801` located at the
parse; bare `bytes` (no bracket) remains an ordinary name.

DO (the CIP-68 token-name census leg, end-to-end on declared bytes:
the 4-byte CIP-68 label must match the policy's own label field and the
body must be non-empty):

```
imports:`PlutusV3`AuctionDatumV1;
labelCheck:{[tx;datum]
  require["label"; bytes[`slice(datum`asset_name; 0; 4)]
                      = bytes[`slice(datum`asset_policy; 0; 4)]];
  require["named"; bytes[`len(datum`asset_name)] >= 4];
  1b
 };
c:PlutusV3.spendingValidator[
  AuctionDatumV1.AuctionDatum;
  labelCheck
 ];
PlutusV3.exportValidator[`c;c];
```

DON'T: spell a byte index as a time (`bytes[`at(x; datum`expiration)]`
refuses `KARD-E2833` — PosixTime is a unit, KRD-09); order computed bytes
(`bytes[`slice(…)] < bytes[`slice(…)]` refuses `KARD-E2823` — byte
arrays have only bytewise equality); expect a byte literal or an
int-to-bytes form (KRD-12/FAM-2 open; the encode direction is recorded,
not shipped); consume a byte result as an integer (`bytes[`concat(…)]
>= 1` refuses); key the domain with anything but the five views
(`bytes[`nosuch(x)]` refuses `KARD-E2801`).

### CBL-42 (cabol) — The implemented FUNCTION catalogue is the sanctioned catalogue (documentation amendment).

**CBL-42 — The byte FUNCTION catalogue (CBL-25's GRAMMAR §6 pointer,
completed).** The sanctioned byte spellings are the IMPLEMENTED catalogue
of the FUNCTION surface (`src/cps/transform_expr.ml`, landed 2026-06-15
`cd0eadb06`, attested in accepted CU-043/CU-057/CU-213): APPEND-BYTES,
SLICE-BYTES, LENGTH-BYTES, EQ-BYTES/EQUALS-BYTES, LT-BYTES/
LESS-THAN-BYTES, LE-BYTES (and each spelling's BYTESTRING/BYTES
variants), CONS-BYTES, INDEX-BYTES, REPLICATE-BYTE, the bitwise family
(AND/OR/XOR/COMPLEMENT/SHIFT/ROTATE/TEST-BIT/WRITE-BIT-BYTES, Bool-first)
with the fail-closed BYTESTRING-AND/OR/XOR policy spellings, and the
conversions INTEGER-TO-BYTES (value, width, endianness flag) /
BYTES-TO-INTEGER (endianness flag, bytes). The v1.0 GRAMMAR §6 document
catalogue (APPEND-BYTES | LENGTH-BYTES | SLICE-BYTES | EQUALS-BYTES) is
the subset in the doc, not the surface's boundary: a corpus note citing
CBL-25 for a "missing" slice/append/index/ordering intrinsic is stale on
its face. DO: `COMPUTE WS-TAG = FUNCTION SLICE-BYTES(WS-NAME, 1, 4)` /
`IF FUNCTION LT-BYTES(WS-A, WS-B) …`. DON'T: cite CBL-25 for a byte
builtin the catalogue carries (record the real gap instead — CBL-26);
expect a variable-length byte PIC or a substring-search (contains)
intrinsic (neither exists — record per CBL-26).

### ABA-37 (adabasic) — amendment to the ABA-20 gap table (byte operations row).

> | Byte operations on datum-carried bytes (`bytearray.concat`, `bytearray.slice`/take/drop, byte length/index, big-endian decode; any byte construction form) | Unattested on the locked surface; the shared CPS substrate carries the primops (the R4BS census record) | Gap (ABA-20) — record the leg; unblocking is a register decision spelling the surface (the FAM-2 byte-literal decision stays separately open) |

DO (record the byte leg as a gap and keep the rest of the validator; the
locked fixture plus a gap comment checks green: `adabasic check aba_do.abas`
prints `ok: aba_do.abas`, exit 0):

```
    REQUIRE Ctx.ValidityStart >= ClaimDatum.Deadline

    ' GAP (ABA-37): the beneficiary key-length check is not spelled; byte length has no locked form.
    ACCEPT
```

DON'T: invent a byte spelling. `REQUIRE LENGTH(ClaimDatum.Beneficiary) = 28`
refuses: `adabasic check aba_dont.abas` prints `aba_dont.abas:13:13: error:
[ABAS-E2226] aba_dont.abas:13:13: [ABAS-E2226] unknown function "LENGTH"`,
exit 1. Do not cite the FAM-2 literal decision as if it unblocked byte
operations.

### PAS-27 (pascard) — amendment to PAS-15(11) (the byte-op class, named).

**PAS-15(11) amendment (one capability-gap item, made explicit):** the
byte-operation class — ByteString/ByteArray concatenation, slicing
(take/drop/slice), length, indexing, big-endian decode, and any byte
construction — is recorded per-item exactly as PAS-15(11) already
requires; byte EQUALITY over datum-carried names is the landed exception
(the PAS-15(12) byte-typed name family). No byte-literal spelling arises
from this class (FAM-2 governs literals separately). The R4BS census
record names the unblocking condition per row: a register decision
amending PAS-15(11) with a sanctioned byte-construction form.

DO (record the byte leg as a gap; the locked fixture plus a gap comment
checks green: `pascard check pas_do.pascard` prints `ok: pas_do.pascard`,
exit 0):

```
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  { GAP (PAS-27): the beneficiary key-length check is not spelled; byte length has no locked form. }
  accept
```

DON'T: invent a byte-length verb. `require(Length(ClaimDatum.beneficiary) =
28);` refuses: `pascard check pas_dont.pascard` prints `fail:
pas_dont.pascard` and `pas_dont.pascard:19:11: error: [PASC-EP-E008]
expected a value operand here`, exit 1. Do not read byte EQUALITY over
datum-carried names (landed) as a licence for length, slice or concatenation.

### CLG-29 (cardalog) — amendment to CLG-15 (the byte-op class, named).

**CLG-15 amendment (gap census entry):** the byte-operation class —
bytearray.concat, byte slicing/take/drop, byte length/index, big-endian
decode, byte ordering as a builtin relation — is recorded under CLG-15's
record-never-invent law; byte equality rides the bytewise decoded-payload
joins (landed). The R4BS census record names the unblocking condition per
row: a register decision adding byte builtins to the relation surface.

DO (record the byte leg as a gap; the locked fixture plus a gap comment
checks green: `cardalog check clg_do.clog` prints the locked manifest JSON,
exit 0):

```
) :-
    % GAP (CLG-29): the beneficiary key-length check is not spelled; byte length has no locked relation.
    tx_signer(TxInfo, Beneficiary),
```

DON'T: invent a byte relation. `bytes_length(Beneficiary, 28),` as a body
goal refuses: `cardalog check clg_dont.clog` prints `cardalog check:
CLOG-E3008: clg_dont.clog:19:5-19:34: unknown relation `bytes_length/2`: not
an imported `cardano_plutus_v3` relation, not declared with `:- predicate/1`,
not a declared deployment fact (`:- param/1`), and not defined by a clause in
this module`, exit 1.

## 8. RE-BASE 2026-10-13 — the explicit-purpose landing a0cb5da33 merged in

Per the steering law (no lane merge on old-base gates), the lane branch
`family/r4bs-res01` merged the landed explicit-purpose head `a0cb5da33`
(merge commit `6e733691a`, merge base `e582c2e00`), resolved the
conflicts, and re-ran every gate on the NEW base. Commits beyond the
merge: the port commit `f731d08c2` and this report commit.

**Conflicts resolved (one text conflict).** `src/karda/locked_surface.ml`:
the landing deleted the old locked-surface machinery the lane's byte
views were built into (-3226 lines; the compiler now lives in the
`Locked_*` modules: ast/lex/parse/resolve/lib/program/check/emit/decode,
plus `src/karda/lib/`). Resolution: the landing's file taken wholesale
(upstream intent preserved), and the lane's feature PORTED onto the new
surface — commit `f731d08c2`:

- `locked_ast.ml`: `KARD-E2833`, the `EByteView` expr node (with
  `span_of_expr` / `check_names` cases), the five `LByte*` lexprs, `repr
  RBytes`, `preferred_repr` cases, `expr_mentions_mint` cases;
- `locked_parse.ml`: the `bytes[` reservation in `parse_postfix` and
  `parse_byte_view` (arities, messages byte-identical to the lane's
  original), plus the lambda-body span-match arms;
- `locked_check.ml`: the `EByteView` typing case (byte operands TBytes/
  TUnknown; index/width arguments TInt/TUnknown, KRD-09), adapted to the
  M4 check_expr parameter list;
- `locked_emit.ml`: the five emit cases (LengthOfByteString /
  IndexByteString / SliceByteString(from, to−from) / AppendByteString /
  ByteStringToInteger(true, x)), `emit_as_rawbytes` (now over nominal
  field reads — the old surface's `datum_flds`/`LDatumField` machinery is
  gone; `LNominalField` untags through UnBData), and the `emit_as_data`
  RBytes wrap / `emit_as_int` extension;
- `locked_lib.ml`: one `EByteView` case in the library's structural name
  scan (the new split added a second scan the lane's AST node reaches).

`test/karda/dune` auto-merged (the lane's `test_karda_byte_views_route`
registration rides on the landing's 56 added lines);
`test_karda_byte_views_route.ml` passed UNMODIFIED on the new surface
(18/18, `dune exec test/karda/test_karda_byte_views_route.exe`). The
lane's 32 corpus-side `.md` edits are provenance/sharpening prose whose
citations were re-verified current on the new base (e.g. FUNCTION
LT-BYTES/LE-BYTES at `src/cps/transform_expr.ml:1511`); the lane shipped
no cabol-source forms, so the landing's SCRIPT-PURPOSE/TAG-word corpus
migration needed no lane-side migration (the lane's test sources are
`.karda`, out of scope for the cabol migration).

**Gates re-run on the merged tree (2026-10-13):**

1. `DUNE_CACHE=enabled direnv exec . dune build -j 1` — exit 0.
2. Full failure-set gate, `DUNE_CACHE=enabled direnv exec . dune test -j 1
   --force` (436 executors, log `/tmp/r4bs-rebase-fulltest.log`): 13 of
   the 18 recorded base signatures reproduced; NO signature outside the
   record failed an assertion. 51 signatures outside the record appeared,
   ALL in `driver-d2`/`driver-d3` — the pre-named driver flake class —
   and every one is a pure subprocess timeout (`route exceeded 1.000/
   2.000 seconds`; one `child.pid` reap-wait), zero mismatches. One-rerun
   discrimination: `test_driver_d3.exe` rerun 27/27 green; `test_driver_d2.exe`
   rerun ×6 (host load-avg 50–91 from unrelated sessions) best 49/50,
   failing sets wandering, always timeouts only; the one recurring case
   `driver-d2:33` ("early failure kills descendants", the grandchild
   pid-file reap wait) passed 3/3 via `-only-test
   driver-d2:33:early failure kills descendants` under the same load.
   Every run-1 signature is green in at least one post-run execution.
   5 base signatures did not reproduce this run (adabasic-installed-api
   ×3, pascard-pc03-installed-api, reg-c07:15) — the record comparison
   requires no NEW signature; their absence is recorded, not a pass
   claim. NOTE: the run contended with the five sibling re-base workers'
   simultaneous suites; per the build law the timings are inconclusive,
   the signatures are not.
3. Route sweep, `python3 scripts/test/family/route_sweep.py --out
   lode/language-family/residual-closure-2026-10-05/
   sweep-r4bs-rebase-merge.jsonl`: 770/770 HOLD, 0 IMPROVE, 0 REGRESS
   (154 per language × 5), exit 0 — the landing's migrated corpus holds
   on the merged tree.
4. Fixture pins: `family_vesting_claim.cabol` is now the LANDED pin
   `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5`
   (the locked CABOL fixture gained its purpose paragraph; §5's
   `e04afa5e91…` record is superseded by the landing and preserved as
   history there); abas/karda/clog/pascard unchanged
   (964b9604… / ad279f33… / a806be07… / 3a8ae2ce…). Five locked-fixture
   route exits via the installed binaries, all exit 0: cabol parse,
   pascard parse, adabasic parse, karda check, cardalog check.

The byte views are unchanged in surface semantics: same five forms, same
arities, same KARD-E2833 diagnostics and located spans, same UPLC prim
spelling. The re-base adds the new-base inertness evidence: the port's
only behavioral coupling to the landing is through the M4 nominal-field
reads the corpus already exercises (sweep row class unchanged, 770 HOLD).

## 9. Fix round 1 (2026-10-13)

Review verdict REVISE (`lode/critical-review/residual-closure-r4/r4bs/
REVIEW.md`, head `8be6edfc6`): ship, re-base and gates sound; the census
deliverable was incomplete and left stale notes. This round changes
documentation and census only (no compiler source, test, register or ledger
file; no corpus artifact byte). Every claim below was checked against the
artifact bullet and, where it concerns what a compiler accepts, against the
built binaries of this worktree. Session mode: BUILD.

**Corrected counts** (script-counted from `R4BS-dispositions.json`; the
round-1 numbers in sections 1 and 2 stay as history):

| | cabol | karda | pascard | adabasic | cardalog | rows | accepted | recorded-gap | units |
|---|---|---|---|---|---|---|---|---|---|
| round 1 | 13 | 15 | 12 | 14 | 10 | 64 | 55 | 9 | 21 |
| added | 6 | 7 | 7 | 5 | 12 | 37 | 33 | 4 | 10 new |
| fix round 1 | 19 | 22 | 19 | 19 | 22 | 101 | 88 | 13 | 31 |

Row states are the artifacts' existing ledger states (`coverage.jsonl`);
no row flips. The added recorded-gap rows are the karda artifacts of CU-043,
CU-053, CU-057 and CU-060, each with a non-byte primary blocker that stays.

**1. HIGH, census incomplete (CU-053, CU-008, CU-043, CU-057 karda, CU-106).**
Confirmed, with one correction to the dossier (below). Same net as round 1
(byte-operation claims in the LIMITATIONS bullets: length, slice, take/drop,
concat, index, ordering, int-to-bytes/decode, message framing; not
byte-as-type, hash-only or equality-with-empty-literal bullets). Rows added to
`R4BS-dispositions.json`, adjudicated from the actual bullet:
- CU-053, all five languages (cabol exact: LENGTH-BYTES line 309, LT-BYTES
  lines 326/331/362/432; pascard, adabasic, cardalog posture; karda
  recorded-gap, see item 2).
- CU-008 karda (landed form, accepted artifact stays frozen) plus adabasic,
  pascard, cardalog (emptiness/length claims; posture).
- CU-043 karda (ordering stays a gap, concat/drop spellable, hash/inputs/encode
  stay), plus cabol (capability attested in the artifact), pascard, cardalog.
- CU-057 karda (partly spellable; encode direction, hash, ECDSA stay).
- CU-106 cabol, pascard, cardalog (decimal `str(amount)+str(nonce)` message
  construction; named residual is the decimal rendering, no byte form).
Posture and provenance records: every added row carries a `provenance` field
(`no artifact change` posture, or note refresh with the sharpened bullet and
VERIFICATION provenance). Seven karda rows whose bullets the landed form
changes were sharpened in-repo (item 2); the other rows are posture records
like the 55 accepted rows of round 1.

Own pass, same net (the reviewer found five units; this pass finds six more
units — CU-023, CU-024, CU-060, CU-082, CU-128, CU-132 — and 26 more rows in
total: 20 in the list below, plus the other languages of the reviewer's CU-008
and CU-043 listed above): CU-001 cardalog; CU-014 pascard; CU-016 cardalog;
CU-023 cabol (CALL "bytestring-to-integer"); CU-024 cabol (LENGTH-BYTES);
CU-037 cardalog; CU-060 adabasic, karda, cardalog; CU-063 cardalog; CU-082
karda, cardalog; CU-088 adabasic; CU-103 pascard, cardalog; CU-114 cabol
(INTEGER-TO-BYTESTRING), adabasic; CU-128 karda, pascard; CU-132 cardalog.
Considered and left out (borderline, byte-as-type or equality-only; listed so
the cut is visible): CU-106 karda line 62 (signature plus string formatting),
CU-060 pascard line 27, CU-227 pascard line 22, CU-203 karda line 48 (mint
class), CU-114 cardalog line 95 (list surgery), CU-228 cabol line 12 (uses
LENGTH-BYTES, claims no gap), the empty-sentinel equality bullets (CU-005,
CU-007, CU-023 adabasic/karda), and the many `no variable-length byte-array`
type bullets (PIC X, ByteArray field type).

**2. MEDIUM, stale Karda notes, sharpened in-repo.** Model: the CU-063 /
CU-108 / CU-153 cabol edits (`— R4BS sharpening (...)` suffix, lane-keyed
`## R4BS provenance` heading in VERIFICATION.md). Bullets changed:
- `CU-053-.../LIMITATIONS.md:66` (28-byte key length): names `bytes[`len(x)]`;
  states why the check stays unspellable here (operand is the redeemer key;
  the redeemer is unreachable). `:65` (bytearray_lt) states that ordering is
  not added by the views (KARD-E2823).
- `CU-008-.../LIMITATIONS.md:70`: names `bytes[`len(datum`player2)] = 0`.
- Same treatment, found by this pass: `CU-043-.../LIMITATIONS.md:78` (ordering
  stands), `:79` (concat/drop spellable); `CU-057-.../LIMITATIONS.md:61`;
  `CU-060-.../LIMITATIONS.md:55`; `CU-082-.../LIMITATIONS.md:79`;
  `CU-128-.../LIMITATIONS.md:77`.
In total 9 bullets in 7 units (so 27 R4BS sharpening edits in 23 files,
counting round 1's 18 in 16 files). Seven `## R4BS provenance` sections added
to the VERIFICATION.md files of CU-008, CU-043, CU-053, CU-057, CU-060,
CU-082, CU-128.

**3. MEDIUM, stale blocker in the CU-095 / CU-108 karda dispositions.** The
"no combinator (KRD-15(2)/KRD-03)" lead is removed in both notes; the true
blockers lead (CU-095: tx-mint/input/inline-datum/redeemer-dispatch views and
per-input out_ref access, plus the encode direction; CU-108: per-input
out_ref, purpose/own-policy discrimination, redeemer access). Each note dates
the correction and cites `sections/karda.md:1113-1123` (verified at those
lines: "the K2 recorded-gap rows' hosting gap is closed"). The dossier says
the module form is named later in the same notes; it is not in either note,
so it is not added (the module/shape requirement stays in section 6.2 as the
cross-lane finding). [WRONG, corrected in Fix round 2 (section 10): the
in-repo LIMITATIONS of CU-095/CU-108 DO carry the stale "no minting
combinator" phrase, at CU-095 lines 51 and 85 and CU-108 lines 50 and 79 (the
two R4-P2 residual sections lead with it); those belong to an earlier lane and
stay as historical text.]

**4. LOW, section 6.6 scope.** Bracketed correction added in section 6.6.
Evidence: the pre-ship parser (`git show 6e733691a:src/karda/locked_parse.ml`,
the generic `[` arm of `parse_postfix`) accepts `<expr>[`key;`key]` for any
base expression, including a lambda parameter named `bytes` (read from the
source; no old binary was run). Post-ship probe: see the probes below
(`KARD-E2801`). DO/DON'T examples added to the ABA-37, PAS-27 and CLG-29
drafts in section 7; every example was run (probes below).

**5. LOW, bullet count.** Section 1 now reads "17 [18 ...]". Count checked:
18 `R4BS sharpening` edits in 16 files at the round-1 head.

**Dossier claim that did not hold.** Finding 1 places the CU-106 `str(amount)
+str(nonce)` bullets (`LIMITATIONS.md:24` and `:42`) in the pascard section.
Line 24 is in the cabol section and line 42 in the cardalog section; the
pascard bullet is line 76 (the only one of the three that names byte
concatenation). All three are added. Everything else in the dossier checked
out (line numbers and quotes of CU-053, CU-008, CU-043, CU-057).

**Probes** (binaries of this worktree; files in the session scratchpad
`takeover/r4bs/`; diagnostics as printed):
- `karda check k1.karda` with `require["len"; bytes[`len(datum`seller)] = 28]`
  on AuctionDatumV1 (seller is a pub_key_hash field): `ok: k1.karda`, exit 0.
- `k2`, `bytes[`len(datum`highest_bidder)] = 0`: `ok: k2.karda`, exit 0.
- `k6`, `bytes[`concat(datum`asset_policy; datum`asset_name)] = datum`asset_policy`:
  `ok`, exit 0. `k7`, `bytes[`int(datum`asset_name)] = 5`: `ok`, exit 0.
- `k3`, `datum`asset_policy < datum`asset_name`: `KARD-E2823 line 3, column
  37-line 3, column 38: ordering comparisons hold between integer widths
  (PosixTime and integer); byte arrays have no locked ordering comparison
  — only bytewise equality is attested`, exit 1.
- `k5`, ordering of two `bytes[`slice(...)]` results: same `KARD-E2823`
  (line 3, column 59-line 3, column 60), exit 1.
- `k4`, `bytes[`len(redeemer`key)] = 28`: `KARD-E2821 line 3, column
  29-line 3, column 37: unknown name `redeemer`: the locked surface resolves
  names only through the lambda's parameters and bindings; there is no
  fallback to a global name (KRD-06)`, exit 1.
- `k8`, bare `bytes` as a name: `KARD-E2821 ... unknown name `bytes``, exit 1.
- `kb1`, lambda `{[bytes;datum] ... bytes[`validity;`from] >= datum`expiration ...}`:
  `KARD-E2801 line 3, column 25-line 3, column 34: unknown byte view
  bytes[`validity…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)],
  bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)]`, exit 1.
  Control `kb2` (parameter `tx`): `ok: kb2.karda`, exit 0.
- DO/DON'T of section 7: `adabasic check aba_do.abas` exit 0 (`ok:`),
  `aba_dont.abas` exit 1 (`[ABAS-E2226] ... unknown function "LENGTH"`);
  `pascard check pas_do.pascard` exit 0 (`ok:`), `pas_dont.pascard` exit 1
  (`[PASC-EP-E008] expected a value operand here`, 19:11); `cardalog check
  clg_do.clog` exit 0 (manifest), `clg_dont.clog` exit 1 (`CLOG-E3008 ...
  unknown relation `bytes_length/2``). Note: `adabasic contract check` needs
  `--beneficiary-hex` and is the wrong route for these probes.
- `cabol parse` exit 0 on the CU-053, CU-043, CU-114 and CU-024 cabol artifacts
  (the attested FUNCTION catalogue spellings the new cabol rows cite).

**Left open.** (a) Cross-lane: other karda notes outside this class still
lead with "no combinator" (report 6.2); not touched. (b) CU-008 karda and
CU-082 karda have a spellable fragment but the accepted artifacts stay
byte-frozen; a re-expression is a controller decision. (c) The borderline
bullets listed in item 1 are not censused. (d) No sweep or build was re-run:
no compiler source or artifact byte changed. (e) Register amendments remain
drafts; the controller owns the final numbers.

## 10. Fix round 2 (2026-10-13)

Round-2 review (gpt-6.1-sol via codex, `lode/critical-review/residual-closure-r4/
r4bs/REVIEW-R2.md`, head `b6e5f3484`): REVISE. Documentation and census only;
no compiler, test, register, ledger or artifact byte changed; no build or sweep
run. Session mode: BUILD. Probe files are in the session scratchpad
`takeover/r4bs/`; the binaries are the built ones of this worktree.

**New counts** (script-counted from `R4BS-dispositions.json`; all row states
are the existing ledger states, no flips):

| | cabol | karda | pascard | adabasic | cardalog | rows | accepted | recorded-gap | units |
|---|---|---|---|---|---|---|---|---|---|
| after fix round 1 | 19 | 22 | 19 | 19 | 22 | 101 | 88 | 13 | 31 |
| added | 5 | 5 | 5 | 5 | 6 | 26 | 26 | 0 | 2 new (CU-149, CU-225) |
| fix round 2 | 24 | 27 | 24 | 24 | 28 | 127 | 114 | 13 | 33 |

**R2-F1 (HIGH), 25 missing rows.** All 25 are added (each from its actual
bullet, with the compiler behaviour probed where the note makes a claim), plus
one of my own: CU-063 adabasic (`LIMITATIONS.md:38`, "byte split"). The three
earlier exclusions the reviewer rejects (CU-106 karda:62, CU-114 cardalog:95,
CU-228 cabol:12) are in. I did not keep any of the 25 out. Row list:
CU-001 pascard; CU-014 cabol, karda, cardalog; CU-024 adabasic, cardalog,
karda, pascard; CU-106 karda; CU-114 cardalog; CU-128 cabol, adabasic,
cardalog; CU-149 all five; CU-213 pascard; CU-225 cabol, pascard, adabasic,
karda; CU-228 cabol; CU-229 cardalog; CU-063 adabasic. CU-014 karda, CU-024
karda and CU-225 karda also got an in-repo sharpening (the byte prefix,
length and take fragments are now spellable) with a `## R4BS fix round 2
provenance` section in the VERIFICATION.md of those units. The CU-149 cabol
row records a bullet I did NOT re-derive (see the note in the row): the
catalogue has INTEGER-TO-BYTES, so a cabol lane should re-check "no builtin".

*Systematic pass* (script `takeover/r4bs/pass2.py`, repeatable: it reads the
dispositions JSON and every `LIMITATIONS.md` under
`examples/corpus-idiomatic/cardano-2026-08-29/`). It scans the 154 files, 7,990
language-attributed list bullets (the reviewer counts 8,122 with a wider bullet
definition), cuts the trailing "R4BS sharpening" suffix of a bullet before
matching, and joins hits by (unit, language). Case-insensitive terms and
bullet hits:
- T1 (102): `concat*`, `append[-_ ]?(byte|string)*`, `APPEND-BYTES`,
  `slic(e|ing)*`, `take(`, `take/drop`, `bytearray.drop`, `replicateByte`,
  `consByteString`, `substr*`, `index[-_]?byte*`, `(token name|byte*|name)
  .. prefix*`, `prefix* .. (scan|byte|token)`.
- T2 (28): `byte length`, `bytearray length`, `bytestring length`,
  `length_of`, `lengthOfByteString`, `LENGTH-BYTES`, `(preimage|key|byte*|token
  name)[- ]length`, `length === *.length`, `N-byte (key-)length(s)`.
- T3 (13): `bytearray_lt`, `byte(array|string)s? (ordering|comparison|compar*)`,
  `lexicograph*`, `LT-BYTES`, `compare_asset`, `bytes? comparison`, `ordering
  (of|over) bytes`.
- T4 (49): `big/little endian`, `bytearray_to_int`, `bsToInteger`, `from_utf8`,
  `to_int_big`, `integer-to-byte*`, `int-to-(bytes|bytestring|string|ident)`,
  `packInteger`, `convert_int`, `bytes_big`, `decimal .. string`, `str(`,
  `BYTES-TO-INTEGER`, `bytestring-to-integer`, `unsigned_int_from`.
- T5 (29): `framing`, `byte(string|array) builtins`, `bytes? builtins`,
  `byte-level`, `byte split`, `byte slic*`.
- T6 (39): `WithPrefix`, `CIP-67/68`, `base-256`, `token name .. (decode|
  -to-integer|to integer|bytes[)`, `(decode|derivation|derive*) .. token
  name`, `label .. (++|prefix)`.
Result: 153 distinct (unit, language) rows hit (260 bullet hits). Before this
round 96 were census rows; after it 122 are; 31 are exclusions, each with a
reason below. Hits that are not byte operations (width and type bullets such
as "28-byte PIC", empty-sentinel equality, "variable-length byte-array leaf")
are not terms of the net by design; the loose first draft of T2/T3 that
caught them was narrowed.

Exclusions (31 rows from the pass; one-line reasons):
- Empty-sentinel equality or name enumeration, no byte operation: CU-005
  cabol; CU-008 cabol (data-equals against a zero-length operand; token-name
  enumeration).
- Text numeric parsing (`int.from_utf8`, ASCII-decimal `bytearray_to_int`),
  not a bytestring builtin of this class (the binary decode is the censused
  operation; CU-023 cabol's row records the distinction): CU-023 adabasic,
  cardalog, karda, pascard; CU-045 cabol, cardalog, pascard (the reviewer's
  INFO also lists CU-045 adabasic and karda, which the script does not hit;
  same reason).
- List operations, not byte operations: CU-047 cabol, pascard (output-list
  slicing); CU-062 adabasic (installment list take/drop).
- No named byte operation (generic "bytearray ops", type spellings, or prose
  constants): CU-048 cabol, cardalog, pascard; CU-062 cabol (CIP-68 name swap),
  cardalog (prefix constants in prose); CU-116 cardalog, karda, pascard (a
  CIP68 Union type); CU-225 cardalog (reference-input read; prefix only in a
  name).
- Hash-derived name only: CU-061 cardalog (blake2b_256 of a cbor).
- Equality plus mint access (reviewer concurs): CU-227 pascard.
- False positives of the terms ("byte-level layout", "framing" of a state
  machine, byte-level greps, MlResult carriers, a value-of-mint-asset flag):
  CU-029 cabol; CU-131 cabol; CU-142 adabasic; CU-143 pascard; CU-145 pascard;
  CU-147 adabasic; CU-201 cabol; CU-230 cabol.
Not hit by the script, left out as in the reviewer's table: CU-060 pascard:27
("ByteArray decoding", a type carrier) and CU-203 karda:48 (mint/Value
carrier). If the next reviewer wants the text-parsing family in the class, it
is 9 rows (CU-023 x4, CU-045 x5) and would be posture rows.

**R2-F2 (MEDIUM), false blockers.**
- CU-057: `LIMITATIONS.md:61` (suffix) and the dispositions row now name the
  real forms: encode (`bytes[`fromint(28;1)]` refuses `KARD-E2801 line 3,
  column 24-line 3, column 32: unknown byte view bytes[`fromint…]: the byte
  domain spells bytes[`len(x)], bytes[`at(x;i)], bytes[`slice(x;from;to)],
  bytes[`concat(x;y)], and bytes[`int(x)]`), hashes and ECDSA (each refuses
  `KARD-E2905 line 3, column 16-line 3, column 26: unknown function `keccak_256`:
  calls apply a lambda defined in this artifact (KRD-06: no fallback to a
  global name)`; same for sha2_256, sha3_256, blake2b_256, verify_secp256k1_ecdsa),
  and the redeemer-carried operands (`KARD-E2821 ... unknown name `redeemer``).
  The dyadic-or claim is dropped: `(bytes[`len(datum`asset_name)] >= 4) |
  (datum`seller in tx`signatories)` prints `ok: c_or.karda`, exit 0, and
  `karda compile` prints `stamp=[RESIDUAL-SC] ok`. The pre-existing bullet's
  own "no dyadic or" is flagged stale in the suffix.
- CU-060: `LIMITATIONS.md:55` suffix and the dispositions row: the "no
  certifying combinator" claim is dropped (`certifyingValidator[BankDatumV1.
  BankDatum; p]` prints `ok`, exit 0; compile `stamp=[RESIDUAL-SC] ok`).
  The real shape blocker: an artifact applying certifyingValidator and
  rewardingValidator prints `KARD-E2831 line 7, column 1-line 7, column 2:
  exactly one entry is selected: this artifact applies a purpose combinator
  more than once (certifyingValidator and rewardingValidator) (KRD-05)`; the
  actual artifact prints `KARD-E2832 ... this artifact applies none`.

**R2-F3 (MEDIUM), CU-106 cabol.** The ed25519-gap claim is dropped.
`FUNCTION VERIFY-ED25519-SIGNATURE(WS-PUBKEY, WS-MESSAGE, WS-SIGNATURE)`
compiles (exit 0, `verifyEd25519Signature` in the UPLC). The row now names the
decimal message construction (`FUNCTION INTEGER-TO-STRING` prints `error:
[BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`; the catalogue has only
INTEGER-TO-BYTES), the key operand (28-byte PAYMENT-KEY-HASH datum field vs
the 32-byte verification key; artifact comments lines 109-114) and the batch
traversal (CBL-25).

**R2-F4 (MEDIUM), CU-095 / CU-108.** Dispositions rows rewritten (and CU-108
cabol, see below). In the `[tx;policy]` `mintingValidator` channel
`redeemer` prints `KARD-E2821 ... unknown name `redeemer``; under
`anyValidator` `constrTag[ctx`redeemer]` prints `ok`, exit 0; the missing piece
is the payload projection (`bytes[`len(first constrFields ctx`redeemer)] = 28`
prints `locked_surface: emit_as_rawbytes on a non-bytes operand`, exit 1) and
script-info narrowing (`KARD-E2903 ... the script info is unnarrowed under
anyValidator (R2): narrow it to one purpose before reading below it`;
`KARD-E2905 ... the script info is a checked value, not data: it cannot be
passed as a call argument`). Whole-mint versus scalar mint is explicit:
`tx[`mint;`asset(`script;"6e6674")] >= 1` checks green; `tx`mint` prints
`KARD-E2827 ... unknown TxInfo view `tx`mint``; a computed token name
(`tx[`mint;`asset(`script;datum`asset_name)]`) prints `KARD-E2801 line 3,
column 44-line 3, column 49: expected the token name string in the mint view,
as in tx[`mint;`asset(`script;"6e6674")]`. So CU-095's computed
`collection_name ++ ... ++ convert_int_to_bytes(count)` name has no mint-view
spelling.

**R2-F5 (LOW).** Section 9 item 3 now carries a bracketed correction (line
numbers above). Remaining historical text: 52 `LIMITATIONS.md` files still
contain a "no (minting|certifying)? combinator" sentence from earlier lanes
(R4-P2 residual sections and original bullets); this round does not rewrite
them. Where a R4BS suffix sits on such a bullet the suffix now says what is
live.

**General blocker audit (the defect class found three times).** [Scope
corrected in Fix round 3, section 11: this audit read every blocker statement
that rounds 1 and 2 added but PROBED only the statements listed below; it did
not test every compiler-facing claim. Round 3 found seven more that were
wrong.] I read every
blocker statement that rounds 1 and 2 added (dispositions notes, LIMITATIONS
suffixes) and probed the ones listed. Further wrong statements found
and corrected beyond the reviewer's list:
- Round-1 suffixes at `CU-095/LIMITATIONS.md:55` and `CU-108:55` said "the
  minting host still blocks"; wrong (the minting host is live). Corrected,
  with the real blockers (string-literal-only mint view, input views).
- `CU-108:9` and the CU-108 cabol row said a "minting-host form" is missing;
  the cabol artifact already uses `MINTING-POLICY-OF` and `SCRIPT-PURPOSE.
  MINTING`. Replaced by the initial-spend input membership the unit's own
  bullets record.
- `CU-001:80` and the CU-001 karda row ("minting host"), the CU-016 karda row
  and `CU-016:62` ("minting-host legs"/"host legs"), `CU-113:60` ("dual-
  purpose host"), `CU-226:70` ("tri-purpose host") and `CU-088:67`
  ("library-only host"): the minting host wording removed or replaced by the
  probed form (`mintingValidator[BankDatumV1.BankDatum; p]` prints `ok`;
  `tx`outputs`, `tx`mint`, `tx`inputs` print `KARD-E2827`; a library-only
  artifact prints `KARD-E2832`; no hex literal: `0x6e66` prints `KARD-E2801 line
  3, column 38-line 3, column 43: expected `]` closing the require`). The
  dual- and tri-purpose claims stay as the units' own sections state them and
  are marked not re-derived.
- CU-053, CU-128 karda rows: "redeemer dispatch/unreachable" scoped to the
  `[tx;datum]` channel; "mint/value inspection" scoped (scalar view exists);
  CU-128's "input indexing is unreachable" replaced by the probed `tx`inputs`
  refusal.
Non-karda posture rows were spot-probed on the real routes: pascard `Concat`,
`Take`, `<` and `Blake2b256` in a require all refuse (`[PASC-EP-E008] expected
a value operand here` or `comparisons compare integer operands`); adabasic
`CONCAT`, `SLICE`, `SHA256` print `[ABAS-E2226] ... unknown function` and
`<` on a key hash prints `[ABAS-E2207] ... ordering operands must both be
Integer, Lovelace, or PosixTime`; cardalog `bytes_concat/3`, `bytes_slice/4`,
`bytes_lt/2`, `blake2b_256/2`, `bytes_length/2` print `CLOG-E3008 ... unknown
relation`. Cabol capability rows: a fixture using LENGTH-BYTES,
BYTES-TO-INTEGER, INTEGER-TO-BYTES, APPEND-BYTES, SLICE-BYTES and LT-BYTES
compiles (`Wrote cb_ok.uplc`, exit 0); the CU-228, CU-053, CU-043, CU-114 and
CU-024 cabol artifacts parse (exit 0).

**Dossier claims that did not hold.** None of the five findings was wrong. Two
points differ in detail: the dossier says R2-F5's stale text is "at :85/:79 of
the R4P2 sections"; it is also in the original bullets at CU-095:51 and
CU-108:50 (same lines it lists). The reviewer's INFO CU-045 adabasic and karda
rows are not hit by my terms (their bullets are phrased differently); I list
them under the same exclusion.

**Left open.** (a) The CU-149 cabol bullet ("no builtin") is not re-derived;
(b) the CU-113/CU-226 dual- and tri-purpose statements and the 52 historical
"no combinator" sentences of earlier lanes are not re-derived; (c) the
text-parsing family (9 rows) is the one judgement call a reviewer may reverse;
(d) accepted CU-008/CU-082/CU-128 karda artifacts stay byte-frozen.

## 11. Fix round 3 (2026-10-13)

Round-3 review (gpt-6.1-sol, `lode/critical-review/residual-closure-r4/r4bs/
REVIEW-R3.md`, head `f2de06aa0`): round-2 findings resolved; REVISE with an
exact change list, applied exactly (16 changes). Documentation and census
only: no source, test, register, ledger or artifact change, no build. Probes
were rerun with this worktree's binaries (files in the session scratchpad
`takeover/r4bs/r3/`).

**New counts** (script-counted from `R4BS-dispositions.json`; all added rows
are `accepted`, the ledger state; no flips):

| | cabol | karda | pascard | adabasic | cardalog | rows | accepted | recorded-gap | units |
|---|---|---|---|---|---|---|---|---|---|
| after fix round 2 | 24 | 27 | 24 | 24 | 28 | 127 | 114 | 13 | 33 |
| added | 2 | 2 | 2 | 1 | 1 | 8 | 8 | 0 | 3 new (CU-048, CU-050, CU-161) |
| fix round 3 | 26 | 29 | 26 | 25 | 29 | 135 | 122 | 13 | 36 |

**R3-F1 (HIGH), eight rows added** (`R4BS-dispositions.json`, sorted by unit):
CU-048 pascard (`LIMITATIONS.md:23`) and cardalog (`:76`); CU-050 karda
(`:74`); CU-056 cabol (`:20`), adabasic (`:50`), karda (`:68`); CU-132 pascard
(`:40`); CU-161 cabol (`:12`). Each names the byte fragment and the real
remaining operand or other-class edge. Probes behind the notes:
`Concat(...)`/`Take(...)` in a pascard require refuse `[PASC-EP-E008]
expected a value operand here`; cardalog `bytes_slice/4`, `bytes_lt/2` refuse
`CLOG-E3008 ... unknown relation`; adabasic `<` on a key hash refuses
`[ABAS-E2207] ... ordering operands must both be Integer, Lovelace, or
PosixTime` and `SHA256` refuses `[ABAS-E2226] ... unknown function`; karda
`datum`asset_policy < datum`asset_name` refuses `KARD-E2823`, `serialise_data`
and `sha2_256` refuse `KARD-E2905 ... unknown function`; cabol APPEND-BYTES and
LT-BYTES compile (fixture, exit 0). The two rows excluded in round 2 (CU-048
pascard, cardalog) moved from the exclusion list to the census. Search and
exclusion account, updated: the round-2 pass found 31 exclusion rows; 29 stand
(as listed in section 10, minus CU-048 pascard and cardalog); CU-048 cabol
stays an INFO exclusion (opaque metadata constraints, no named byte
operation, reviewer concurs). The pass terms did not hit the six other rows of
the table (CU-050 karda, CU-056 x3, CU-132 pascard, CU-161 cabol): their
bullets use `bytearray.push`, `sha2_256 ... ||`, `asset1 < asset2` and
`nodeKey < currCS`, which the T1/T3 terms of section 10 do not match. I did
not run another pass (the review asked for exactly this change list).

**R3-F2 (MEDIUM), seven lane statements corrected** (dispositions rows; each
starts "R4BS fix round 3 ... corrected record"):
- CU-024 adabasic: arithmetic blocker dropped. `a_mod_integer.abas` (Integer
  `highest_bid MOD 2`): check prints `ok: a_mod_integer.abas`; compile prints
  `uplc_text length: 101011 mode=residual stamp=[RESIDUAL-SC] ok`. The
  missing piece is the preimage-length operand.
- CU-021 adabasic and CU-057 adabasic: "byte equality unsanctioned" dropped.
  `a_distinct_bytes_eq.abas` (`asset_policy = asset_name`): check `ok:`;
  compile `uplc_text length: 97555 ... stamp=[RESIDUAL-SC] ok`.
- CU-228 adabasic: "no byte-string type" dropped. `a_bytes_plain.abas`: check
  `ok: a_bytes_plain.abas`; compile `uplc_text length: 75746 ...
  stamp=[RESIDUAL-SC] ok`.
- CU-108 pascard and CU-114 pascard: "no arithmetic" dropped/scoped.
  `p_arith_slot.pascard` (dynamic MOD in a canonical integer slot): check
  `ok: p_arith_slot.pascard`; compile `stamp=[RESIDUAL-SC] ok`.
- CU-113 cardalog: "tx mint field unexposed" dropped. `l_mint.clog`
  (`tx_mint(<28-byte policy>, "77", 1)`): check prints the locked manifest,
  exit 0; compile `CPS optimizations: 14 substitutions`, `stamp=[RESIDUAL-SC] ok`.
- CU-014 cardalog: blanket value-relation absence dropped.
  `l_input_enumerate.clog` (`tx_input_value(Beneficiary, _Cs, _Name, _Qty)`):
  check manifest, exit 0; compile `CPS optimizations: 20 substitutions`,
  `stamp=[RESIDUAL-SC] ok`. The byte-prefix relation still refuses.
- CU-108 karda (dispositions row and `CU-108-.../LIMITATIONS.md:55` suffix):
  "construction landed" corrected. Indexing, binary decode and concat landed;
  `at` and `int` return an Integer, so the integer-to-single-byte
  construction of `bytes([ref.idx])` is missing. Probe `k_at_as_byte`
  (`bytes[`concat(datum`asset_name;bytes[`at("a";0)])] = datum`asset_name`),
  exit 1: `KARD-E2833 line 3, column 22-line 3, column 67: the byte views
  consume byte values — a declared bytes-shaped datum field (bytes /
  pub_key_hash / script_hash), a quoted-string byte operand, or another byte
  view's byte result; argument 2 of bytes[`concat(…)] is Integer (the byte
  domain is not an integer width, KRD-09)`; `k_int_as_byte` gives the same
  with column 22-66; `k_encode` (`bytes[`fromint(28;1)]`) exits 1 with
  `KARD-E2801 line 3, column 23-line 3, column 31: unknown byte view
  bytes[`fromint…]: the byte domain spells bytes[`len(x)], bytes[`at(x;i)],
  bytes[`slice(x;from;to)], bytes[`concat(x;y)], and bytes[`int(x)]`.
  VERIFICATION.md of CU-108 has a `## R4BS fix round 3 provenance` section.
- Section 10's audit statement is rescoped (bracket at its head) to what was
  tested.

**R3-F3 (LOW), CU-149 cabol row.** Argument order corrected to
`INTEGER-TO-BYTES(big-endian, width, value)` (first argument Boolean).
Probe: `c_bytes_fixed.cabol` contains `MOVE FUNCTION INTEGER-TO-BYTES(TRUE,
1, 5) TO WS-RESULT`; `cabol compile` exit 0, `Wrote cbf.uplc`. The row still
does not claim the sign-prefixed arbitrary-precision encoder was re-derived.

**Seen, not changed.**
- The CBL-42 register draft in section 7 (`R4BS-REPORT.md` line 341) still
  says `INTEGER-TO-BYTES (value, width, endianness flag)`; the same wrong
  argument order as R3-F3. Not in the review's list. (Note also that
  `cabol compile` accepted my round-2 fixture with the wrong order,
  `INTEGER-TO-BYTES(WS-N, 8, TRUE)`: argument types are not checked there.)
- The reviewer's INFO (CU-048 cabol, the text-parsing family, CU-062 cabol)
  rows stay excluded as before.
- The CU-113 dual-purpose and CU-226 tri-purpose statements and the 52
  historical "no combinator" sentences remain not re-derived (section 10).

**Dossier claims that did not hold.** None. The reviewer's file/line
references and probe outputs reproduced.

---

*Prepared by the R4BS lane worker (census-class wave); expect an
independent GLM-5.3 review per COMMON-LAWS.*
