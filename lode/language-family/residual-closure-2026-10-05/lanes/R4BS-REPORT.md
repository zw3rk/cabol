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
literal decisions). 17 class-row bullets sharpened in-repo (commit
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
   corpus row is affected.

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

### CLG-29 (cardalog) — amendment to CLG-15 (the byte-op class, named).

**CLG-15 amendment (gap census entry):** the byte-operation class —
bytearray.concat, byte slicing/take/drop, byte length/index, big-endian
decode, byte ordering as a builtin relation — is recorded under CLG-15's
record-never-invent law; byte equality rides the bytewise decoded-payload
joins (landed). The R4BS census record names the unblocking condition per
row: a register decision adding byte builtins to the relation surface.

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

---

*Prepared by the R4BS lane worker (census-class wave); expect an
independent GLM-5.3 review per COMMON-LAWS.*
