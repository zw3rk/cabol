# Lane M3 review — E4 testable scope (transcript_repr encoder + transcriptOps replay fields)

Reviewer: GLM-5.3, fresh context, 2026-10-05. Independent senior review per
the campaign review law (reviewer is not the author; verdicts require
evidence). Everything below was verified by reading code/diffs and running
read-only/build commands unless explicitly marked otherwise.

## Scope reviewed (git diff vs HEAD, uncommitted lane)

- `src/midnight/transcript_repr.{ml,mli}` (NEW, 420/123 lines), `src/midnight/dune` (+1 module)
- `src/midnight/replay_file.ml` (+481/0)
- `src/midnight/backend.ml` (+411/14 — the 14 deletions are the pure move of the
  `redacted_map_lookup_evidence_row_json` call into a `match` that appends
  `transcriptOpsStatus`; same arguments, no behavior removed)
- `test/test_midnight.ml` (+566/0 — additive; suites `:618` encoder ×5, `:619` replay ×3)
- `test/golden/midnight/map_read_js/replay.valid.json` (NEW)
- `lode/.../WO-MAP-EMISSION-E1-E6.md` (+41 controller rulings/booking — docs)

---

## 1. Encoder fidelity (the core claim) — CONFIRMED, independently re-derived

**Opcode table vs the normative quote (ANALYSIS.md §2.2).** `encode_op`
(`transcript_repr.ml:135-157`) realizes Popeq 0x0c/0x0d(cached), Push
0x10/0x11(storage), Member 0x18, Dup 0x30|n, Ins 0x90|n / 0xa0|n(cached),
Idx `(0x50 | 0x60cached | 0x70pushPath | 0x80both) | (len-1)`. The code's
decomposition `0x50 + cached*0x10 + pushPath*0x20` reproduces all four Idx
bases exactly (0x50/0x60/0x70/0x80); `Stack` path entries contribute
nothing, `Value` contributes its fields. Matches the §2.2 quote verbatim.

**Sub-multiset claims — re-derived from the ZKIR files myself** (not from
the reports). load_imm extraction:

- `C1 read.zkir`: `01,30,50,00,20,08,0C` (7) — matches the claim exactly.
- `C1 insert.zkir`: `01,70,00,10,20,11,08,91,A1` (9) — matches exactly.
- `C0-scalar-control read.zkir`: `01,30,50,00,08,0C` (6) — independent
  corroboration: these are precisely `scalar_read_program`'s constants with
  no CSE needed (single Idx), and the C0→C1 delta is exactly `{20}` (the
  key's Bytes<32> width tag) plus the one CSE'd second `{50}`.

My hand-derivation of the encoder output for the C1 read
(`[30;50;01;00;50;20;k_hi;k_lo;0C;08;42]`) yields constant multiset
`{30,50,01,00,50,20,0C,08}`; the IR multiset is contained in it with
residue exactly one duplicated 0x50 (the CSE explanation is consistent:
insert.zkir, which has no repeated constants, matches 9/9 with no residue).
Zero unexplained IR constants in either circuit. The read/insert test
expectations in `test_midnight.ml` (`:618:0`, `:618:1`) assert these exact
field lists and the sub-multiset property — I checked the expected values
against my own derivation before running them.

**Width-tag interpretation of 01/20/08 — confirmed.** 01/20/08 occur in
the IR exactly where the program's atoms are Bytes<1>/Bytes<32>/Bytes<8>;
1/32/8 are the three atom byte-widths; the magnitudes ride as public
inputs (`declare_pub_input` + `constrain_bits var0 8 / var1 248` in
read.zkir; `var0 8 / var1 248 / var2 64` in insert.zkir — the 8+248 split
corroborating `chunk_sizes 32 = [1;31]` and the Uint<64> value as one
8-byte chunk). No alternative reading of 01 exists: the ledger cell index
is 0 in all four contracts (op-tables.md), so the paired `00` is its
magnitude and `01` can only be the width tag.

**magnitude<<2 corroboration — re-verified at byte level.** I diffed and
hexdumped the check-body preimages myself:
`c1read` vs `c1read-lie` differ at exactly offsets 141 and 143:
`30 04 20 a8 04 a8 00` vs `30 04 20 ac 04 ac 00` (42↔43, =claim<<2).
`c0read.check-body` carries `30 04 20 1c 04 1c 00` (7<<2).
`c2guarded` vs `c2guarded-lie-member` differ at exactly offsets 143/197:
0x00↔0x04 (false/true<<2). All four empirical claims in the module header
are correct; the "plain magnitude, no width padding" reading follows.

**Both-Idx pin.** `test_midnight_transcript_repr_map_read_program` asserts
the exact 11-field list (a single-Idx encoder produces a shorter list →
`tr_assert_fields` exact-equality fails), *plus* `count(0x50)=2`, *plus*
the scalar control `count(0x50)=1` and `count(0x20)=0`. Three independent
assertions fail a single-Idx map-read encoder. Genuine pin, not a green lie.

**Builders vs gathered transcripts.** All five builders match the gathered
captures shape-for-shape (s2 read/insert, s3 member+insert tail, op-tables
initial-state push/empty-map/ins); `map_init_program`'s "empty map emits
only 0x11" is a documented inference (no initialState dump captured) —
flagged in the encoder report, acceptable.

## 2. Validation strictness (backend.ml) — strict on shipped paths; one real boundary-regime bypass

What I verified as genuinely checking (not trusting):

- Section shape: `transcriptOps` non-array → `...-not-array`; any program
  unparseable by `of_json` (unknown/ckpt ops, malformed shapes, unclaimed
  popeq) → `...-malformed`; program count ≠ evidence rows (both
  directions) → `...-lookup-count-mismatch`. All fail every row
  (`fail_all`), and failures are deduped downstream (`unique_strings`,
  backend.ml:11219) and force `replay_input_valid=false` (failures=[]
  gate at :11259).
- Encodability uses the REAL encoder: `try Transcript_repr.encode ops`
  with `Invalid_argument → ...-vocabulary-mismatch` — out-of-range Dup/Ins
  n, path length 17, leaf bytes >255 all rejected through the same table
  the emission will use.
- Shape classifier (`replay_transcript_program_shape`, :10179+) is an
  exact structural match on the 4-op read shape; member/insert/init/scalar
  and anything unrecognized → `vocabulary-mismatch`. No fuzzy acceptance.
- Key consistency compares against `entryArguments` **bytes**:
  `bytesHex` → byte list (`replay_transcript_hex_bytes`) → aligned value →
  encoded-field comparison (`replay_transcript_value_fields_equal`), which
  canonicalizes minimal-vs-padded leaves by encoding both sides. Not a
  string comparison.
- Claimed value compares the encoded popeq result vs the
  `ledgerSnapshots` matched-entry value under the evidence's
  selected-value boundary; the doctored test (claim 43 vs payload 10)
  fails with the new
  `official-proof-runner-replay-transcript-ops-claimed-value-mismatch`
  code and status `claimed-value-mismatch` — ran it, green, and the
  doctored input differs from the golden ONLY in the claim, so the new
  check is load-bearing (nothing standing would reject it).
- Skip-safety of the prerequisite gates: `expected_transcript_key=None`
  and `expected_transcript_claimed=None` are reachable without standing
  failures only through converter-`None` (finding 1 below) or through
  adapter-controlled data (evidence-row boundaries come from the ABI, not
  the replay input — a doctor cannot strip them). `transcriptOpsStatus`
  is write-only (:10700/:10757; no gate reads it); presence of a valid
  transcriptOps unlocks nothing; the promotion block
  `blocked-official-map-membership-proof-not-lowered` (:9917) is
  untouched and asserted by the absent test.
- Extra programs: count mismatch fails. Empty program list with ≥1
  evidence row fails. Zero evidence rows + garbage section is inert (no
  rows to fail) — acceptable.

### Finding 1 [major] — claimed-value check silently skipped for integers ≥ 2^62 (doctored input can validate with an arbitrary claim)

`backend.ml:10129`: the uint/field branch of
`replay_transcript_aligned_value` uses `int_of_string_opt` (OCaml 63-bit
int, max 2^62−1). The *standing* payload validation is string-based and
accepts the full domain (`decimal_string_fits_uint_bits`, :8751, applied
at :9317; Field via `decimal_string_in_scalar_field_range`). So a replay
input whose matched `ledgerSnapshots` entry value is a perfectly valid
Uint64 in [2^62, 2^64) (or a Field ≥ 2^62) passes standing validation,
makes the converter return `None`, and the claimed-value check is then
**skipped with zero failures** — status honestly reads
`map-read-key-checked-claim-unchecked`, but `replay_input_valid` stays
true while the transcriptOps popeq claims an arbitrary value. That is
exactly the s2 `c1read-lie` attack shape (claim ≠ ledger value) that this
lane exists to catch. I verified the reachability by reading both paths;
I did not run a forged input (would require code changes to inject;
reasoned through instead: 5e18 ≥ 2^62 ≈ 4.61e18, fits Uint64, fails
`int_of_string_opt`).

**Fix:** parse with `Z.of_string_opt` (arbitrary precision —
`replay_transcript_minimal_leaf` already takes `Z.t`), and make a
converter-`None` under clean standing checks a *failure* (e.g.
`...-transcript-ops-claimed-value-unconvertible`) rather than a skip.
Fail-closed, not skip-closed.

### Finding 2 [major] — builder/validator twins have already diverged on the integer path; the "in sync" comment is false

`replay_file.ml:1250`: `transcript_minimal_leaf [ value ]` treats the
integer as a single byte and strips leading *zero bytes*. Correct only for
values < 256. For `claimed_integer = "1000"` it produces leaf `[1000]` —
not a byte, not the gathered form ([3;232]) — which `of_json`'s leaf
parser would reject (json_leaf enforces 0..255) and `value_fields` would
raise on. The backend twin (`replay_transcript_minimal_leaf`, Z-based,
:10084) is correct. The comment at replay_file.ml:1163-1169 claims "the
two must stay in sync — the doctored-claim test in test_midnight.ml fails
if they drift apart": they **have** drifted, and no test catches it,
because every shipped value (golden 10, doctored 43) is single-byte. The
doctored test doctors the golden JSON, not the builder's integer path —
it structurally cannot catch this class of drift. Latent today (the only
caller uses the default "10"), but any future caller with a balance ≥ 256
gets a poisoned bundle that fails validation as "malformed".

**Fix:** mirror the backend: `Z.of_string` → big-endian byte leaf; add a
builder test with a multi-byte claimed value (e.g. 1000 → [3;232])
asserting round-trip through `of_json` and `validated-map-read`. Longer
term: hoist the shared converters (hex→bytes, minimal leaf, atom width,
payload→AlignedValue) into `Transcript_repr` so there is one copy.

## 3. Nibble-swap fix — byte-correct now, and pinned end-to-end by asymmetric data

Both helpers (`backend.ml:10055 replay_transcript_hex_bytes`,
`replay_file.ml:1171 transcript_hex_bytes`) walk pairs from the end with
the high nibble at `hex.[index-1]` and the low at `hex.[index]`,
prepending — I traced `"0d33"` → `[0x0d; 0x33]` by hand: correct. Direct
unit exports don't exist, but the shipped paths pin them with asymmetric
data end-to-end: the golden key `000102…1f` contains asymmetric nibble
pairs (…0d0e0f…), the builder's minimal leaf `[1..31]` is pinned to the
golden bytes by the sha256 digest leg (builder output ≡ golden file), and
`validated-map-read` requires the backend conversion of the golden's
`bytesHex` to equal the golden's claimed leaf. If either helper swapped
nibbles today, the positive-bundle test fails (key-mismatch) and the
digest leg fails. Verified by running `:619` green plus reading the
assertions. The replay cell's account of the original bug (first capture
showed `[241,225,…,16,0]`, caught by golden inspection) is consistent
with what these tests now pin.

## 4. Fail-closed semantics for absent transcriptOps — held

`replay_transcript_programs` returns `(None, [])` when the section is
absent; `claimed_program=None` → zero row failures, status `absent`. No
new failure codes (the absent test asserts no
`official-proof-runner-replay-transcript-ops-*` code appears), and the
standing suite `:288` (`official replay validates map ledger snapshots`)
still passes — I ran it. One honest caveat: the redacted evidence-row JSON
for map rows does gain a `transcriptOpsStatus:"absent"` field, so the
validation *output* is not byte-identical to HEAD for map inputs — the
*behavior* (valid/failure set) is. The "fails closed" interpretation
(absent = no change; promotion stays blocked at proof semantics) is the
replay cell's documented escalation (report deviation 3) and matches what
:288 pins; the promotion block is asserted verbatim in the absent test.

## 5. Tests and goldens — additive, pinned, no unrelated churn

- numstat: `test/test_midnight.ml` 566/0 (no deletions anywhere in the
  lane except the backend.ml pure move). Suites registered at the END of
  the master list (`:618`, `:619`); `-list-test` confirms existing suite
  indices (e.g. `:249` exec-IR goldens) unshifted.
- The 8 new tests assert what they claim (checked assertion-by-assertion
  above; the positive test's digest pin is bidirectional — golden edits
  and builder drift both fail it; the doctored test changes only the
  claim; the absent test strips only the section).
- Golden `replay.valid.json`: sha256
  `95fd00df896470a64763239373e88b517fbc1d9a3b6f35ca77aa73e6dc72ce54`
  matches the report's pin (I recomputed it). Only NEW goldens; `git
  status test/golden` shows no modified goldens.
- Inline fixture `map_read_js_source` is byte-exact `"\n" + golden
  map_read_js.cabol` (632 bytes; verified programmatically), and the ABI
  digest binding makes golden `.cabol` ↔ inline-fixture drift fail the
  `artifactDigests.midnightAbi` compare (deviation 5's claim holds).
- Builder-derives-claim-from-payload: `map_lookup_transcript_replay_input_for`
  extracts the claimed key/value from the *built* `mapEntries` JSON, never
  re-derives — claim/payload drift is structurally impossible in the
  builder (verified by reading; the digest leg pins it).

## 6. Checks run

```
direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe   # warm, OK
_build-mre/default/test/test_midnight.exe -only-test 'Midnight backend:618' -only-test 'Midnight backend:619'
  → Ran: 772, OK (8 cases: encoder ×5, replay ×3)
-only-test 'Midnight backend:249' | ':250' | ':251'   → OK each (exec-IR goldens/schema/cross-check)
-only-test 'Midnight backend:2:replay/verifier schema freeze (MZK-J-01):1:…digest binding completeness' → OK
-only-test 'Midnight backend:6:map membership replay policy (MZK-K):1:…rejects duplicate keys'          → OK
-only-test 'Midnight backend:288' (official replay validates map ledger snapshots)                        → OK
shasum -a 256 test/golden/midnight/map_read_js/replay.valid.json → 95fd00df…c72ce54 (matches report pin)
```

Tooling note for future verifiers: multiple `-only-test` flags do NOT
combine in this OUnit runner (only one applies) — I caught my own combined
run reporting 1 case instead of 3 and re-ran individually. The controller's
full-772 green run is controller-attested; my spot-check covers 15 cases
across the named targets.

## 7. What I could not verify

- **Size=0x04 / Eq=0x02 (finding 4):** not in the normative ANALYSIS §2.2
  quote; no upstream `ops.rs` exists on this host
  (`refs/FETCHED-REFERENCES.md` lists only two .compact files) and no
  network is permitted. The encoder report's "RESOLVED by the controller
  (read from upstream ops.rs)" lives only in a controller-RECONSTRUCTED
  report whose own header says code is the ground truth. Contained risk:
  no validation decision depends on these constants (any program
  containing Size/Eq fails the map-read shape classifier), but they must
  be pinned against upstream before any lane emits size/eq programs.
- The full 772-suite result (controller-ran; spot-checked here).
- The Rust proof-adapter extension — out of scope by the WO ruling (no
  Rust toolchain on this host), correctly deferred.

## Findings (numbered, with fixes)

1. **[major]** `backend.ml:10129` — `int_of_string_opt` in the uint/field
   branch caps at 2^62−1 while standing validation accepts full Uint64/
   Field decimals; values ≥ 2^62 make the claimed-value check SKIP (no
   failure) so a doctored input validates with an arbitrary popeq claim.
   Fix: `Z.of_string_opt` + fail-closed on unconvertible-under-clean-checks.
2. **[major]** `replay_file.ml:1250` — `transcript_minimal_leaf [value]`
   treats integers as single bytes; wrong (poisonous leaf) for values
   ≥ 256; the backend twin is Z-based and correct; the "in sync" comment
   (:1163-1169) is false and the doctored test cannot catch this drift
   class. Fix: Z-based leaf + a multi-byte builder round-trip test;
   prefer hoisting the shared converters into `Transcript_repr`.
3. **[minor]** Skip-not-fail semantics for `expected_* = None`
   (`replay_transcript_program_failures`): the invariant "None ⇒ standing
   failures already fail the input" holds for all adapter-controlled
   paths (verified) but is broken by finding 1; after fixing 1, add an
   explicit failure for converter-None under clean standing checks.
4. **[minor]** Size=0x04/Eq=0x02 provenance unverified here (§7); mli
   still says "flagged for controller confirmation". Contained; pin
   before emission lanes use them.
5. **[minor]** 32-byte chunk ORDER ([1;31], MSB chunk first) is
   unverifiable from captured data — every captured key is symmetric
   (0xab×32 / 0xcd×32), and the golden 00..1f is synthetic; the IR
   multisets are order-blind. Honestly flagged (encoder report deviation
   3). Needs an asymmetric-key capture before E5 makes it load-bearing.
6. **[minor]** The claimed ledger cell index is shape-checked (single
   Bytes<1> Value) but not value-bound — a program claiming the wrong
   cell still validates `validated-map-read`. Known, escalated (replay
   report deviation 4; cell index lives in `direct_zkir_emit.ml:13631+`,
   not the ABI). Controller decision needed (ABI field on the evidence
   row).
7. **[minor]** Numeric discrepancies in brief/reports: task brief says
   tests "+875 additive"; actual numstat is 566 (encoder report's "+309"
   doesn't match the landed diff); replay report says golden
   "byte-length 2208" but the file is 2314 bytes (digest matches, so the
   file is the pinned one and 2208 is stale). Also note the encoder
   REPORT is controller-reconstructed (its own header says so).
8. **[minor]** Workspace hygiene: untracked junk files `72---` and
   `72-count---` (stray redirects: "---CODEWIDTH"/"---COMMENTWIDTH") sit
   at the repo root — delete before any commit; they must not ride along.

## Verdict

**VERDICT: REVISE**

The headline encoder claim is independently confirmed at every level I
could reach (opcode table vs the normative quote; zero-residue sub-multisets
re-derived from the ZKIR files including the C0 control; width-tag and
chunk-split corroboration via constrain_bits; magnitude<<2 re-verified at
byte level in four preimages; both-Idx pin genuinely fails a single-Idx
encoder), and the validation path is strict, fail-closed for absent
sections, and properly digest-pinned on every shipped path — the positive,
doctored and absent tests all assert what they claim, and I ran them green
along with the named standing pins. But finding 1 is a real, reachable
bypass of the lane's own core guarantee (an s2-style lying claim validates
when the snapshot value merely sits in the upper Uint64 range), and
finding 2 is the exact twin-drift the code comments claim cannot happen.
Both are small, contained fixes (Z-based parsing + fail-closed skips) that
do not disturb any golden or the confirmed encoder; land them (with the
finding-2 round-trip test) and this is an ACCEPT.

Checks-run list: warm dune build (`test/test_midnight.exe`), suites :618
:619 :249 :250 :251 :288, MZK-J-01 digest binding, MZK-K duplicate keys
(full-path `-only-test` each), golden sha256 recomputation, byte-level
preimage diffs (s2 read/lie, s1 read, s3 guarded/lie-member), ZKIR
load_imm extraction across C0/C1, inline-fixture vs golden byte
comparison, `-list-test` index-stability check. Not run: the full 772
suite (controller-attested), any forged-input repro of finding 1
(reasoned from code; would require modifying the lane, which a reviewer
may not do).

---

# Fix round (2026-10-05, same reviewer, fresh pass over the fix diffs)

## F1 fix verification — CORRECT and CLOSED

`backend.ml` uint/field arm of `replay_transcript_aligned_value` now reads
`match (try Some (Z.of_string integer) with _ -> None) with Some value
when Z.sign value >= 0 -> ... replay_transcript_minimal_leaf value` with a
comment citing M3 review F1. Matches the controller's description exactly.

- **Totality argument verified:** every standing integer-validation path
  that must be clean before the converter runs (`uint` via
  `decimal_string_fits_uint_bits`, `field` scalar via
  `decimal_string_in_scalar_field_range`, `field` raw-data via
  `decimal_string_is_nonnegative`) routes through
  `Field_policy.normalized_decimal_string`, which (field_policy.ml:19-27)
  trims, rejects `-` and non-`'0'..'9'` characters outright. So a
  standing-clean integer string is pure non-negative decimal —
  `Z.of_string` always returns `Some` with sign ≥ 0. The None-skip of F1
  is **unreachable** under clean standing checks, for the claimed value
  and the selected key alike (same converter). No `Z.of_int` remains.
- No other arm changed; the bytes/boolean arms and the comparison logic
  are untouched.

## F2 fix verification — CORRECT; twin byte-identical

`replay_file.ml` gains `transcript_minimal_leaf_of_z` (:1207) and the
uint/field arm uses it with the same Z parse (:1263-1268); the old false
sync comment is gone. I diffed the two Z-based leaf twins line-by-line
(`replay_file.ml:1207-1217` vs `backend.ml:10080-10090`): **bodies
byte-identical** (only the binding names differ). The old byte-list
`transcript_minimal_leaf` (:1196) survives only in the bytes branch,
where its domain (stripping leading zero bytes from a real byte list) is
correct. Golden behavior unchanged: claimed "10" → Z 10 → leaf [10],
identical to the old output, so the builder≡golden digest pin still
holds (confirmed by the green positive-bundle case).

## New test verification — pins F1 hard; arithmetic checked

`M3/replay wide/multi-byte values round-trip (Lane M3)` (:619:2,
`test_midnight_map_read_transcript_wide_values`): rewrites the golden's
first mapEntry integer and the popeq claim leaf, then runs the real
validator.

- Case 2 (snapshot `"18446744073709551615"`−1 = 2^64−2, claim leaf
  `[255×8]`): asserts `not replay_input_valid` **and** the exact
  `...-transcript-ops-claimed-value-mismatch:input-adapter:mapLookupEvidence:balances`
  code. Discriminating power verified: 2^64−2 passes the standing
  string-based range check (digits=20 → `decimal_compare` vs 2^64 →
  fits), and on the OLD code (`int_of_string_opt`) the converter
  returned None → check skipped → valid=true → this assertion would
  FAIL. The test genuinely pins F1 (I verified by arithmetic +
  code-path reading, not mutation).
- Case 1 (2^64−1 ↔ `[255×8]` validates) and case 3 (171205 ↔
  `[2;156;197]` — arithmetic re-checked: 2·65536+156·256+197 = 171205 ✓)
  pin the multi-byte Z decomposition and the test's own leaf arithmetic
  (the controller's reported first-version slip would have failed case
  1/3 — the test discriminates).
- Suite now 4 cases, total 773, additive only.

## New issues introduced by the fixes

None blocking. Two residual observations:

- **[minor, residual F2]** The new comment at replay_file.ml:1209-1212
  ("the two twins must stay byte-identical and the round-trip test pins
  it") overstates: the round-trip test pins the **backend** twin (via
  the validator) but never invokes the **builder** with a ≥256
  `claimed_integer` — the builder leg still runs at the default "10", so
  a future regression of `transcript_minimal_leaf_of_z` to the old
  single-byte form would pass the whole suite. Recommend, before E5
  binds real balances: one builder-leg case (e.g. exact-replay at
  `claimed_integer:"171205"` asserting `validated-map-read`), or reword
  the comment. Non-blocking: the twins are byte-identical today and the
  builder's only in-tree caller uses "10".
- **[minor, carried from F3]** F1 was closed by totality (converter can
  no longer return None under clean checks) rather than by an explicit
  failure code. Verified sound today because the charset invariant lives
  in one place (`normalized_decimal_string`); if a future standing path
  ever accepts a string `Z.of_string` rejects, the skip semantics
  resurface silently. An explicit unconvertible→failure code remains
  cheap defense-in-depth; optional.

## Fix-round checks run

```
direnv exec . dune build -j 1 --build-dir _build-mre test/test_midnight.exe   # green, no warnings
-list-test: 773 suites, 9 "Lane M3" tests (5 encoder + 4 replay)
-only-test 'Midnight backend:619'  → OK: Cases: 773 Skip: 769  (4 ran)
-only-test 'Midnight backend:618'  → OK: Cases: 773 Skip: 768  (5 ran)
-only-test 'Midnight backend:288'  → OK: Cases: 773 Skip: 772  (1 ran)
twin diff (replay_file.ml:1207-1217 vs backend.ml:10080-10090) → bodies identical
```

Controller's :249/:251 gates and the full 773 run are controller-attested;
I re-ran :619/:618/:288 myself post-rebuild.

## Fix-round verdict

**VERDICT: ACCEPT**

Both majors are fixed exactly as described and verified: F1 by a
totality argument I checked end-to-end (charset invariant ⇒ Z-parse can
never skip under clean standing checks), hard-pinned by a
discriminating test that fails on the old code; F2 by a byte-identical
Z-based twin with the false comment removed. No new bypass introduced;
the shipped golden path is byte-unchanged. The two residual minors
(builder-twin regression pin, optional explicit unconvertible failure
code) are non-blocking follow-ups, recommended before E5 binds real
multi-byte balances. All minors from round 1 stand as recorded; none
block merge.
