verdict: REVISE
# CardaLog identical-matrix strictness review
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## scope

The locked fixture matches PasCard on **all 118 rows: 0 differences, 48 accept, 70 reject/check**. The manifest comparison and route sweep also pass. Revision is required for schema ownership on well-formed input, a literal-pattern bypass of declared scalar checks, repeated record decoding, and inaccurate register claims. Matching another program to PasCard is not an added acceptance requirement.

Reviewed exactly `git diff 939c89c57..HEAD` on `family/eq-cardalog`, HEAD `e3dcae744974200d28ac209a2f247946c3276f36`:

| Commit | Change |
|---|---|
| `53f3007f4` | Boundary laws |
| `137470abf` | Tests and ownership fixtures |
| `e3dcae744` | Library fingerprint pins |

Read the work order `takeover/eq/cardalog-id-order.txt`, the proposal `takeover/eq/cardalog/register-proposal-id.md`, both earlier CardaLog dossiers, and ruling 5 with `git show integration/residual-closure-staging-20261013:lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`. Applied the user's later clarification: outside the locked fixture, CardaLog may retain its own coherent, registered laws. Malformed-input differences alone do not require equalization.

For the commands below, these names expand to exact absolute paths:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cardalog
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/cardalog-id-probes"
N="$P/bin"
O="$T/eq/cardalog/id/bin"
```

`N/cardalog` resolves to the worktree's `_build/default/src/cardalog/cardalog_main.exe`; the other four names resolve to `T/bin3`. `O/cardalog` is the author's preserved round-1 compiler. The measured compiler SHA256s are:

```text
new:    06f6f139e2ce8c8dc05a3875b11daa4a0a38914fb3b4afbad1b2ad26c578f16a
round1: 125639062169317d0c8fc538f29e5e2f5b9ca2f3f347a5dc8efd0663340d9699
```

No build, Dune, Lake, commit, or compiler fix was performed. Two independent read-only review subtasks covered laws/tests and generality/import attacks. They used the session model without substituting another reviewer. All probes and instrumented UPLC are under `P`; this dossier is the only worktree modification.

The diff contains only five CardaLog compiler/library files and twelve CardaLog test/build-declaration files. PasCard, the other languages, shared backend, examples, corpus sources, and pre-existing `lode/` files are unchanged. SHA256 against `git show 939c89c57:PATH` proves all six locked-directory files unchanged:

| Locked file | SHA256 at base and HEAD |
|---|---|
| `family_vesting_claim.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `family_vesting_claim.cabol` | `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` |
| `family_vesting_claim.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |
| `family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `family_vesting_claim.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |
| `manifest.json` | `9e0dfd80c4f31e5cbc62c12080fd112e7fe43a5edefa4f2cf43966a991548757` |

The harness compiles its snapshot copies. Their recorded fixture source SHA256s equal these worktree hashes. Fresh compilation of the actual worktree fixture in the test/register subreview produces the same emitted script.

## acceptance test

Ran the fixed `guard.py matrix` twice over every CardaLog manifest case, with `--bindir "$N"` and `--bindir "$O"`, respectively, `--out "$P/matrix-new.json"` / `matrix-round1.json`, and separate `--work` directories. Each invocation was bounded with `timeout 600`. The repeated `--case` arguments are the sixteen case IDs in the never-looser table below. Both commands exited 0.

The candidate's exact fixture output is:

```text
locked-fc01-cardalog: 118 rows {'accept': 48, 'reject': 70}
```

`python3 "$P/compare.py"` compares row **name, verdict, reject_kind**, including missing-name detection, to the supplied `T/eq/target-pascard-matrix.json`, case `locked-fc01-pascard`. It exits 0 and prints:

```text
acceptance: rows 118 118 differing rows 0
```

The accepted fixture UPLC SHA256 is `f0a6c8a46d64ca52826576ba8083651c416a02a9ef13008aec1992cf7366aec3`. All 70 candidate rejections have `reject_kind: check`; none has `evaluator` or `non_unit`.

Also ran:

```sh
timeout 300 python3 "$H/guard.py" matrix --bindir "$N" \
  --case locked-fc01-cardalog --case locked-fc01-pascard --depth 9 \
  --out "$P/matrix-depth9.json" --work "$P/matrix-depth9-work"
```

Both compilers again produce 118 rows, 48 accepts and 70 explicit rejects. `compare.py` prints `depth 9: rows 118 118 differing rows 0`. Depth 9 creates no additional rows for this fixture, so it does not replace the independent probes below.

## the laws value by value (PasCard, CardaLog, same or different)

PasCard's type declarations are in `src/pascard/lib/PlutusV3.pasunit`; admitted datum scalars and boundary restrictions are checked in `src/pascard/ep_check.ml`. Its lowering uses `ep_decode.ml` through `ep_lower.ml`. CardaLog's shape declarations are library text, not vesting-name or deadline tests. New `bytes(28)` is declared at `src/cardalog/lib/cardano_plutus_v3.clog:19`.

| Value | PasCard | CardaLog | Comparison |
|---|---|---|---|
| Script context | Constructor Data, declared tag, exactly 3 fields: `ep_decode.ml:237`, `:286` | Matched `script_context` checks kind/tag/exact count through `locked_lower_common.ml:547` and `:611`; declaration at library `:26` | Same on fixture. A whole context left bound is not decoded by CardaLog; PasCard still checks context and transaction. |
| Transaction | Constructor Data, declared tag, exactly 16 fields: `ep_decode.ml:293`; `ep_lower.ml:232` | Same when the library's `tx_info` patterns match: library `:52`, `:221`, `:286`, generic checked constructor walk | Same on fixture. Unvisited transaction is not recursively validated by CardaLog. Unused transaction fields remain opaque in both fixture decodes. |
| Validity range | Constructor kind, tag, exactly 2 fields: `ep_decode.ml:425` | Declared `interval` at library `:273`, matched at `:295` and `:296` | Same for lower-endpoint reads. The fixture does not decode the upper bound. |
| Lower bound | Constructor kind, tag, exactly 2 fields; finite extended point tag with exactly one integer: `ep_decode.ml:432`, `:440` | Declared `bound`, `finite(integer)`, matched through generic record/scalar checks: library `:274`, `:276`, `:295` | Same for ordinary finite bounds. Both explicitly reject infinite lower endpoints. No sign/ordering restriction is added to integer time. |
| Closure | Constructor kind, zero fields. Closed tag returns `t`; any other constructor tag returns `t+1`: `ep_decode.ml:460` | Only declared `closed` tag 1 and `opened` tag 0 patterns: library `:278`, `:295` | Different on undeclared closure tags. This is historical CardaLog behavior. The proposal incorrectly claims PasCard's behavior. |
| Signatory list | List kind; every element bytes of length 28, including after a match: `ep_decode.ml:278`, `:365` | List kind before unwrap; one full `walk_width_list`, kind/width before each element unwrap: `locked_lower.ml:57`; owner lookup `locked_lower_common.ml:444` | Same on fixture. A malformed tail cannot be hidden by a successful match. Other element types retain their documented short-circuit walk. |
| Script info | Constructor kind, selected purpose tag, exact field count: `ep_decode.ml:298`; `ep_lower.ml:258` | Matched purpose constructor from library `:28`, generic checked record lowering | Same on fixture's spending head. An unmatched structural binding does not decode the record. |
| Spent reference | Constructor tag 0, exactly two fields, bytes then integer even if unused: `ep_decode.ml:303`; `ep_lower.ml:294` | Existing `expect_scalar_record`, owner-bound declaration: `locked_lower_common.ml:295`, `:633`; library `tx_out_ref` declaration | Same without colliding structural/scalar declarations. Bare transaction-id bytes have no width check; index has no sign check. Foreign structural-name scalar imports expose finding 1. |
| Maybe wrapper | Constructor kind; present tag 0/count 1, absent tag 1/count 0; absent explicitly rejects for this datum cast: `ep_decode.ml:330` | Matched `just` checks kind/tag/count; every other value explicitly fails this head: library `:44`; generic record lowering | Same fixture verdict/kind, including malformed `Nothing`, unknown tags, missing/extra fields. Bound but unmatched Maybe values are opaque. |
| Datum record | Declared tag/count; policy-read fields receive admitted scalar-kind/width checks: `ep_decode.ml:361`; `ep_lower.ml:88`, `:281` | Declared tag/count; **named** scalar head fields receive owner-resolved kind/width checks, including unused names: `locked_lower_common.ml:426`, `:581`, `:620` | Same fixture fields. CardaLog checks unused named scalars more eagerly than PasCard. `_` skips scalar checks. Literal fields incorrectly bypass the declared scalar override: finding 2. |

The boolean constructor walk tests `nullList` before each `headList`/`tailList` and tests the final empty tail, so missing and trailing fields end in the contract's error term. Kind tests precede constructor, bytes, integer, and width-list unwraps on these matched paths. These operations use declared constructors/types, not fixture constants.

The fold/count exception is real, and the author's stated reason is accurate **for the existing failure continuation**. `fail_term` returns the accumulator in those modes (`locked_lower_common.ml:124`); adding the current kind-test helper would skip a malformed row and could turn a fault into success. `decode_to` deliberately selects `decode_unchecked` at `:497`, and fold record walks retain the older unwrap at `:528`. A total fold decoder would need a distinct hard-error continuation. Retaining the documented exception preserves the old rejection. It is not evidence that a safe kind test is intrinsically impossible, and I do not require expanding this registered surface here.

## probes beyond the 118 rows

Ran `timeout 300 python3 "$P/beyond.py"`. This reviewer-created runner applies **216 exact Data contexts** to freshly compiled candidate, round-1, and reference PasCard UPLC. All evaluation subprocesses use the fixed harness's verdict classifier. It saves the complete applied argument and result for every row in `P/beyond-results.json`.

```text
PROBES 216 ERRORS 0 DIFFERENCES 2
cardalog: accept 64; reject/check 152
pascard:  accept 66; reject/check 150
round1:   accept 74; reject/check 63; reject/evaluator 79
```

Coverage includes all 36 combinations of lower/upper extended kinds (negative infinity, finite, positive infinity) and both closure flags; finite times before/at/after the deadline; malformed kinds at context, transaction, range, both bounds, extended points, closures, script info, reference, Maybe, datum and scalar depths; missing/trailing fields at every record level; signatory lengths 0, 1, 3, 5; malformed elements at positions 0, 1, 3 of a four-element list; 27- and 29-byte elements; datum field wrong kinds and byte lengths 0, 27, 28, 29; list/constructor substitutions; transaction-id lengths 0, 1, 32, 33 and indices -1, 0, 1. Wrong-kind probes include integer, bytes, list, map and constructor values as appropriate. Upper-bound malformations are intentionally accepted when this fixture never reads them.

The only two candidate/PasCard differences are `lower.unknown-closure.-1` and `lower.unknown-closure.3`. Each exact context is the following `C(k)`, for `k=-1` and `k=3`, respectively:

```text
Constr 0 [
  Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [],
    Constr 0 [Constr 0 [Constr 1 [I 2000], Constr k []],
              Constr 0 [Constr 2 [], Constr 1 []]],
    List [B #62626262626262626262626262626262626262626262626262626262],
    Map [], Map [],
    B #7474747474747474747474747474747474747474747474747474747474747474,
    Map [], List [], Constr 1 [], Constr 1 []],
  I 0,
  Constr 1 [Constr 0 [B #6330317478, I 0],
    Constr 0 [Constr 0 [
      B #62626262626262626262626262626262626262626262626262626262, I 1000]]]]
```

Both give candidate `reject/check`, PasCard `accept`, round-1 `reject/check`. Closure tag 3 is enough to establish the register error without relying on the negative tag. These malformed differences are a register/ruling point, not a demand to change CardaLog's declared closure law.

Evaluator limitation: a direct value probe shows this installed `pluc version 0.2.0` classifies `Constr 2 []` as **List** in `chooseData`, although `unConstrData` unwraps it as constructor 2. Tags 7–127 also have problems: tag 7's unwrap faults with `invalid tag 1280`. A minimal reproduction is:

```sh
printf '%s\n' '(program 1.1.0 (lam x [[[[[[(force (builtin chooseData)) x] (con integer 0)] (con integer 1)] (con integer 2)] (con integer 3)] (con integer 4)]))' \
  | pluc --arg '(con data (Constr 2 []))'
```

Output: `(program 1.1.0 (con integer 2))`, whereas the constructor branch is 0. `unConstrData` on that same value returns `(2, [])`. Consequently unknown closure tag 2 gives both compilers an explicit rejection through their kind guard; it does not prove that PasCard requires tag 0/1. Final custom datum probes use supported tag 0. Tags -1, 3–6, and 128 classified as constructors in the direct control. These are evaluator limits, not invented compiler root causes.

## generality

Seven reviewer-created equivalent program pairs, plus a second distinct datum/signature program, run through the authentic public compile route and `pluc`. Sources, commands, complete applied contexts and stdout/stderr are retained under `P/generality`. The seven finalized runners in `generality/REPORT.md` exited 0; subprocesses are bounded to 60 seconds. They provide 508 recorded value-level evaluations, including import controls and old-compiler comparisons. Setup refusals are separately recorded, never counted as runtime rejections.

The first new schema is `review_datum(integer, payment_key_hash, integer)`, with three fields. Its PasCard counterpart uses `PosixTime`, `PaymentKeyHash`, `PosixTime`, all admitted scalar types. The other new schema is `auth_datum(payment_key_hash, integer)`. Its field order, reads, and constructor name differ from vesting and from the three-field schema.

| New program | What its declared/matched boundary must check | Observed CardaLog / PasCard counts |
|---|---|---|
| `deadline_named` | Root, spending/reference, Maybe, three-field datum; all named scalars including unused `_Key`, `_Blob`; transaction and lower validity; no signer walk | 3 accept / 14 check; 7 accept / 10 check |
| `signer_ignored` | Root, spending/reference, Maybe, datum; only named key; transaction/signers including malformed tails; integer datum fields and unused validity skipped | 6 / 11; 6 / 11 |
| `auth_new` | Different two-field datum, named key and unused named count; signer list; no validity read | 1 / 3; 2 / 2 |
| `datum_named_only` | Root, spending/reference, Maybe/datum; all named scalar fields; no transaction/validity/signer decode | 7 / 10; 10 / 7 |
| `datum_ignored_only` | Same records/reference; all scalar datum fields `_`, so not decoded | 12 / 5; 10 / 7 |
| `bound_context`, `go(_Ctx).` | No matched record; own law leaves context opaque | 17 / 0; 14 / 3 |
| `bound_info` | Root matched; named but unmatched transaction and info remain opaque | 16 / 1; 14 / 3 |
| `mint_named` | Root and minting purpose record; named bare-bytes policy kind, no width | 2 / 1; 2 / 1 |

All ordinary positive controls agree with PasCard. Named-but-unused scalar fields cannot avoid their check. `_` can avoid it, and an unmatched named structural value can avoid recursive record validation. PasCard checks the root and transaction even for unused parameters, but datum scalar decoding follows its actual reads. The exact malformed differences are listed under points for a ruling; no extra cross-language equalization is required for them.

For another purpose, candidate and round 1 accept well-formed matching minting, certifying, voting and proposing heads. A rewarding head changes from round-1 acceptance to candidate explicit rejection; the equivalent PasCard rewarding cast also rejects. The direct `chooseData` reproduction above explains that evaluator limitation, so this result is not classified as a compiler defect or as evidence that rewarding is fully qualified.

Ownership attacks run **both import orders** independently of vesting names:

- An owner-local `payment_key_hash bytes(28)` plus a foreign `payment_key_hash integer`, and an intrinsic `integer` name shadow, preserve the owner. Both orders accept the positive control and reject all 42 malformed controls explicitly.
- Foreign additional constructors under every new record type head preserve the actual owner constructor. Both orders again accept the positive control and explicitly reject 42 controls. These four programs give 4 positive accepts and 168 discriminating rejections, exercising kind, tag, exact count and scalar width throughout the new path.
- A borrowed datum scalar declared by two imports is refused in both orders with `CLOG-E3103`, naming `review_datum`, both declaring modules, and unresolved ownership.
- A borrowed primitive-list element scalar declared by two imports is likewise refused with `CLOG-E3103` in both orders. The corrected list-datum programs exercise this lowering seam. A list relation with its own width declaration accepts its valid list in both orders and rejects an integer list, integer tail, and 27-byte tail explicitly: 2 accepts, 6 check rejects.
- A **foreign scalar with the name of an owner-local record** defeats the named binding path. This is finding 1. A scalar-kind collision and an extra-constructor collision do not cover this attack.

Initial custom-list probes on the opaque `redeemer` failed `CLOG-E3010` before lowering. The corrected `list_datum(list(payment_key_hash))` probes produced the discriminating ownership results above. No conclusion is drawn from those setup failures.

## never-looser comparison

`compare.py` and `P/never-looser-changes.json` compare all manifest cases, using the preserved round-1 compiler rather than substituting bin3 CardaLog. Both matrices have identical context coverage and case status. Across **1,897 runtime rows**, 27 changed:

```text
reject/evaluator -> reject/check: 26
accept           -> reject/check: 1
reject-to-accept: 0
```

The sole accept-to-reject row is `mutate.vesting_claim.root.0.8:extra_field`: an integer appended to the signatory list. It is malformed for the declared element type. Every designated accepting context still accepts. All other changed rows are the work order's 26 malformed context/Data decodes, now explicit checks. The exact names and before/after pairs are saved in `never-looser-changes.json`.

| Case | Runtime rows | Changed rows | Surface |
|---|---:|---:|---|
| `fc00-cardalog-port` | 92 | 0 | Older no-module surface |
| `fc01-cardalog-claim` | 202 | 0 | `compile --source` |
| `fc01-cardalog-port` | 202 | 0 | `compile --source` |
| `fc01-cardalog-refund` | 95 | 0 | Older no-module surface |
| `fc02-cardalog-port` | 103 | 0 | Older no-module surface |
| `fc03-cardalog-port` | 97 | 0 | Older no-module surface |
| `fc04-cardalog-port` | excluded | 0 | Existing recorded compile gap |
| `fc05-cardalog-cancel` | 95 | 0 | Older no-module surface |
| `fc05-cardalog-claim` | 130 | 0 | Older no-module surface |
| `fc05-cardalog-dispatch` | 247 | 0 | Older no-module surface |
| `fc06-cardalog-claim` | 95 | 0 | Older no-module surface |
| `fc06-cardalog-dispatch` | 215 | 0 | Older no-module surface |
| `fc06-cardalog-port` | excluded | 0 | Existing recorded compile gap |
| `fc06-cardalog-refund` | 104 | 0 | Older no-module surface |
| `fc07-cardalog-port` | 102 | 0 | `compile --source` |
| `locked-fc01-cardalog` | 118 | 27 | Changed locked route |

All thirteen measured family programs also have **identical emitted UPLC SHA256** before/after. No family cost changed, so no changed-family cost measurement was omitted. The two excluded cases are gaps, not rejecting runtime scripts.

Ran the requested sweep through the already installed compiler, with no fallback build:

```sh
timeout 300 python3 "$R/scripts/test/family/route_sweep.py" \
  --langs cardalog --out "$P/sweep-id.jsonl"
```

Exit 0, exact final output:

```text
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  cardalog  HOLD 155  IMPROVE   0  REGRESS   0
```

## well-formed contexts

The author's positives pass in the built test binaries and in independent CLI compilation/evaluation. Independent positives cover finite closed/open bounds and their threshold decisions, all upper-bound kinds/closures when unused, several distinct signers with beneficiary at different positions, a second beneficiary, bare reference-byte lengths, zero/negative indices, and nonempty transaction records.

For a stronger ledger-shaped positive, `P/ledger-shaped-positive.json` uses a 32-byte spent reference, index 0, matching input reference, a script-address spent output with inline vesting datum, 2,000,000 lovelace input, 1,800,000 output, 200,000 fee, half-open finite validity `[2000,3000)`, three 28-byte signers, and a 32-byte current transaction ID. Candidate, round 1, and PasCard all accept. This verifies the decoded shape through the evaluator; it is not a live-chain transaction submission.

The well-formed rejection finding is the structural-name import attack. Six full vesting-equivalent programs, three foreign scalar declarations times both import orders, reject the same ledger-shaped positive that PasCard accepts. They already rejected it by builtin fault in round 1; the candidate now rejects explicitly. The manifest's never-looser result does not cover these additional programs. Finding 1 records the historical origin rather than claiming a new accept-to-reject regression.

Empty transaction IDs and negative output indices in the positive examples are decoder-admitted boundary values, not a claim that those references are ledger-produced. They verify the ruling's explicit prohibition on adding length/sign checks that PasCard lacks.

## tests and pins

Executed the already-built `test_locked_fixture.exe`, `test_locked_library.exe`, and `test_locked_m4.exe` with `timeout 180`, sequential OUnit runner, cache disabled, and log output directed to `P/laws-tests`. No Dune command was used.

```text
fixture: 23 tests, OK
library: 39 tests, OK
m4:      17 tests, OK
```

Logs: `laws-tests/fixture-ounit.log`, `library-ounit.log`, `m4-ounit.log`.

Every changed existing assertion was judged separately:

| Existing changed test/assertion | Judgment |
|---|---|
| Accepting beneficiary context, `test_locked_fixture.ml:279` | Context changes from 27 bytes to a second 28-byte key; **Accept assertion unchanged**. Correct under declared `payment_key_hash bytes(28)`, agreeing with PasCard. Old accepting context was malformed under the new ruling. |
| Scalar schema assertion, `test_locked_library.ml:102` | Bare `Scalar_bytes` becomes exact `Scalar_bytes_width 28` for payment key hash only. Correct declaration consequence. Currency symbol, token name and script hash assertions remain bare bytes. |
| Library fingerprint, `test_locked_m4.ml:359` | Pin moves to independently measured framed-text MD5 `4b4912a4d84e2a072a61ac59da21f7b8`. No behavior assertion is weakened. |
| Manifest fingerprint occurrence, `test_locked_m4.ml:366` | Same exact measured pin; presence assertion remains. |

The fingerprint algorithm is `locked_schema.ml:75`: MD5 of `module_name + NUL + library_text`. Recalculation gives old `5a202f55a0cf32e8623aefc6ad17d6fc` and new `4b4912a4d84e2a072a61ac59da21f7b8`. There are no numerical cost/size ceilings moved in this diff.

New boundary assertions are value-level and exact about rejection kind: helper `test_locked_fixture.ml:317` asserts `Eval.Failure "error term"`; `:628` applies the contexts to CardaLog, PasCard and a second locked program. The zero-width schema refusal at `test_locked_library.ml:111` checks both `CLOG-E3100` and the positive-width diagnostic. New owner/list/refusal tests use values and located diagnostics, not source-text matches. The Dune declaration adds PasCard and actual fixture/probe dependencies; it does not relax a test gate.

Fresh old/new CLI compilation independently proves discrimination (`laws-tests/test-discrimination.json`):

| Context | Round 1 | Candidate |
|---|---|---|
| Datum integer | reject/evaluator | reject/check |
| Signatory list integer | reject/evaluator | reject/check |
| Integer after matching signer | accept | reject/check |
| 27-byte element after matching signer | accept | reject/check |

The tests do not cover the two findings below: structural-name scalar collisions, and generic width/type checks on literal patterns. The new “same route” test uses essentially the fixture's head, datum, and reads; the reviewer-created distinct programs supply the missing generality evidence.

Ran every proposal DO/DON'T example by fresh public compilation and evaluation (`laws-tests/register-run.json`): **29 evaluations PASS, 16 contexts**. Both reference-ID positives, all malformed reference examples, finite threshold examples, three-signatory example, short key/list/transaction/closure/infinity negatives give the stated output. Passing these examples does not make every proposal sentence true.

## cost

Measured unmodified scripts first, using the pinned harness and protocol parameters. Then added trace instrumentation only to scratch copies of emitted UPLC to measure executed operations. Instrumented-script costs are not reported as product costs.

```sh
timeout 300 python3 "$H/measure.py" --bindir "$O" \
  --case locked-fc01-cardalog --out "$P/cost-round1.json" \
  --work "$P/cost-round1-work"
timeout 300 python3 "$H/measure.py" --bindir "$N" \
  --case locked-fc01-cardalog --case locked-fc01-pascard \
  --case locked-fc01-adabasic --out "$P/cost-new.json" \
  --work "$P/cost-new-work"
```

Both exit 0. Evaluator reports `pluc version 0.2.0`; parameters SHA256 is `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

| Compiler / accepting fixture | CPU | Memory | Witness bytes | Fee lovelace |
|---|---:|---:|---:|---:|
| CardaLog round 1 | 46,006,943 | 172,497 | 1,487 | 78,698.1774903 |
| CardaLog candidate | 83,057,678 | 328,285 | 2,968 | 155,522.5030838 |
| PasCard bin3 reference | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |

Candidate growth: 37,050,735 CPU, 155,788 memory, 1,481 witness bytes, 76,824.3255935 lovelace. The fee increase decomposes exactly under the pinned model: **65,164** from witness bytes at 44/byte, **11,660.3255935** from execution. Flat bytes are 1,481 → 2,962; pretty-text bytes 118,881 → 331,241. Witness size nearly doubles; pretty-text indentation is not the on-chain size.

The user-provided equivalent strict AdaBasic round (55,101,632 CPU / 1,931 bytes) is not the older bin3 compiler. Our explicitly selected bin3 AdaBasic measures 30,938,223 CPU / 117,689 memory / 1,074 bytes / 56,277.3011783 fee. I do not mislabel that as the strictness-equivalent round or claim to have reproduced the newer AdaBasic number.

The exact emitted UPLC and dynamic probes answer the duplication questions:

- **Transaction decoded and fully walked twice.** Candidate emitted lines `601` and `516` call `unConstrData` on the identical `ll_r_16_60848`. One library match extracts signatories; another extracts validity. Each now repeats kind/tag/exact-count checks and its sixteen-field head/tail walk. Source causes: `cardano_plutus_v3.clog:221` and `:286`, inlined via `locked_lower_common.ml`.
- **Closed lower endpoint decodes the same prefix twice.** On the accepting fixture, the opened alternative is attempted before the closed alternative. Both decode the interval, lower bound, finite point, integer, and closure. Candidate emitted interval calls at lines `331` and `455` use the identical `ll_r_350_61088`; dynamic traces confirm both execute, not merely both being present in dead branches. Corresponding bound/finite/closure calls at `312/436`, `293/417`, `268/392` also both execute. Source alternatives: library `:295` and `:296`.
- **Signatory list walked once.** One `unListData`, one scalar decode per actual element, including the tail after success. Three signers cause three `unBData` and three element-width checks, not two list walks. The datum key has its separate necessary width check.
- **No repeated inlined error continuation.** The emitted script has one final `(error)` at line `740`. Intermediate failures propagate boolean false. Repeated false/branch scaffolding contributes code size, but it is not many copies of the contract error term.
- **The clause body runs once after success, not unconditionally once.** With three duplicate matching signers and a failing deadline, dynamic traces show the transaction/validity continuation runs three times; `walk_width_list` sets `sat` only after successful `rest` (`locked_lower.ml:77`). This preserves existential relational behavior. It is INFO, not a requested change to search semantics.

Commands `timeout 180 python3 "$P/profile_uplc.py"` and `timeout 180 python3 "$P/profile_all.py"` wrap original builtin call sites with trace and save raw logs plus `uplc-profile.json` / `uplc-profile-all.json`. Their accepting runs still return unit. Executed counts on the singleton, closed accepting fixture are:

| Operation | Round 1 | Candidate | PasCard |
|---|---:|---:|---:|
| `unConstrData` | 15 | 15 | 10 |
| `headList` | 53 | 53 | 16 |
| `tailList` | 53 | 53 | 53 |
| `chooseData` | 3 | 23 | 17 |
| `nullList` | 17 | 68 | 43 |
| `equalsInteger` | 18 | 40 | 29 |
| `ifThenElse` | 45 | 119 | 76 |
| `lengthOfByteString` | 0 | 2 | 2 |
| `unListData` | 1 | 1 | 1 |

Thus the extra execution work is measured guard/width/control work wrapped around an already repeated decomposition: 20 additional kind choices, 51 additional null tests, 22 additional integer comparisons and 74 additional branches. This is not a latency profile or a guessed cost from source call counts. The two redundant decompositions predate the change; the new law checks amplify them.

Unmodified emitted scripts on open versus closed accepting bounds also give a discriminating measurement (`cost-context-variants.json`): candidate open 70,394,951 CPU / 277,640 memory versus closed 83,057,678 / 328,285; round 1 open 39,210,411 / 147,187 versus closed 46,006,943 / 172,497. This comparison includes the different closure arithmetic; it is not asserted to be an exact phase charge or a measured future fix. No cost ceiling is invented. Sharing these proven duplicate record decodes is required by the work order; further boolean simplification or generic optimizer ideas are INFO.

## findings with severity and exact required changes

### 1. HIGH — Foreign scalars hijack schema-owned structural types on well-formed input

**Evidence:** `locked_lower_common.ml:392` looks for an owner-local scalar, then borrows a foreign scalar if absent, without first respecting an owner-local record declaration. `field_boundary` at `:426` feeds that scalar into named pattern decode at `:581`. Returning no scalar override alone is insufficient: `scalar_from_type` at `:468` can pick the foreign scalar again.

Reproducer: add ONE import declaring `:- scalar(tx_info, integer).`, `:- scalar(tx_out_ref, integer).`, or `:- scalar(validity_range, integer).` to a vesting-equivalent locked program. Test each before and after the standard imports. All six candidate programs compile exit 0 but reject the same ledger-shaped positive by `Evaluation error: Encountered error term`; PasCard's fixture accepts it. All six round-1 versions already rejected by `unIData ... expected I (integer), got major type 6 (tagged)`. Exact source, context, commands and raw outputs: `generality/ledger-shaped-results.json`, `structural-shadow-results.json`, `qualification-results.json`.

**Required change:** preserve the constructor schema's resolved structural declaration and `RData` representation through field and typed-binding resolution. An owner-declared record must win over a foreign same-name scalar. Carry an explicit structural resolution through `lower_pattern` so global scalar fallback cannot undo ownership. Retain the unique-borrowed-scalar refusal behavior. Add both-import-order regressions for the three full-program cases and named-unused context/info/reference controls; each well-formed positive must accept. This repairs the already claimed owner-wins contract, rather than selecting a new public language rule.

### 2. HIGH — Literal head patterns bypass declared scalar width and kind

**Evidence:** `locked_lower_common.ml:657` lowers `P_string` as unrestricted bytes and ignores the owning scalar override used by `P_var`. Other literal branches also use syntactic representations. `locked_heads.ml:128` checks a special payment-key-hash literal convention, not arbitrary scalar widths.

Reviewer schema:

```prolog
:- scalar(fixed_blob, bytes(5)).
:- constructor(fixed_datum, 0, fixed_datum(fixed_blob, integer)).
```

Program body `go(script_context(_, _, spending_script(_, just(fixed_datum("x", _))))).` compiles and **accepts** datum `Constr 0 [B #78, I 0]`, although the bytes field has length 1. The named counterpart `fixed_datum(_Value, _Number)` explicitly rejects that same value and accepts `Constr 0 [B #73686f7274, I 0]`. Independently, pattern `fixed_datum(_, "bad")` accepts `Constr 0 [B #73686f7274, B #626164]` at an integer-declared field. Full applied contexts and unit outputs: `generality/literals-list-results.json`.

Generic `bytes(N)` is new: round 1 refuses that schema with `CLOG-E3100`. The integer/string mismatch is historical, independently repeated with a round-1-supported bare-bytes schema. Special rejection of `payment_key_hash "short"` with `CLOG-E3011` does not close the generic declaration hole.

**Required change:** apply the resolved scalar kind and width to every scalar pattern, including literals, or refuse a statically incompatible literal with a located diagnostic. Preserve well-typed literals and correctly named scalar checks. Add generic `bytes(5)` literal and integer-declared string regressions, with a valid-width accepting control. Do not special-case payment-key-hash or fixture names.

### 3. MEDIUM — Checked records are decoded and walked redundantly

**Evidence:** measured dynamic UPLC traces in the cost section establish two transaction decompositions and, for a closed bound, two interval/bound/finite/closure decompositions. These are actual repeated unwraps and field walks, not speculative optimization opportunities. They were already present before this diff and now duplicate the added boundary guards.

**Required change:** reuse the checked transaction decomposition between signer and validity library matches on the same incoming value; factor or share the common checked interval/bound/finite decomposition across the opened/closed endpoint alternatives, branching on closure after that shared prefix. Do this through the library/lowering seam without editing the locked fixture. Retain exact tag/count/kind/width checks, explicit rejection, and existing relational search behavior. Demonstrate one executed decomposition per such record on both closure paths, rerun the fixture matrix and focused ownership/literal tests, and measure the resulting CPU/memory/bytes/fee. Move any resulting exact pins only to measured values. No required numerical saving is guessed here.

### 4. MEDIUM — The register proposal is not a truthful description yet

**Evidence:** proposal `register-proposal-id.md:23`–`:25` says any non-closed closure tag returns the next instant; CardaLog only admits the declared opened/closed tags. `:46` excludes `data_constr_field` but omits `data_constr_tag`, which also has a bare constructor unwrap at `locked_lower_common.ml:866`. The reviewer program `redeemer_tag` accepts a constructor redeemer but faults on `I 9` and `List []`; exact outputs are in `generality/qualification-results.json`. Its broad PasCard-equivalence wording omits the named-unused-scalar and unvisited-transaction differences, and its exception list omits a whole context left bound. The unqualified upper-bound sentence is only true for the fixture/lower read: `tx_validity_end` uses `upper_endpoint` at library `:300` and decodes upper bounds.

**Required change:** correct the closure sentence to CardaLog's actual law and explicitly name its PasCard difference; add `data_constr_tag` and whole unmatched context to the exception list; state named-unused scalar versus `_` behavior and PasCard's eager outer-transaction difference; qualify the upper-bound sentence to the fixture/lower-endpoint operation. Bound the “total decode” claim to the actual matched boolean constructor/scalar and width-list paths, with the existing fold/map/primitive exceptions named. After findings 1–2 are fixed, state the resulting ownership/literal laws truthfully and run the revised DO/DON'T examples. This finding asks for truthful registration, not automatic equalization of every other program.

## points for a ruling

No additional ruling is needed to fix the four findings. The following differences are reported because the proposal is presently silent or wrong, as requested. They do **not** independently cause REVISE or authorize changing CardaLog's own coherent law.

| Program/context | CardaLog | PasCard | Proposed law to record |
|---|---|---|---|
| Fixture `C(3)` and `C(-1)` closure contexts above | reject/check | accept | CardaLog admits only declared opened/closed tags; PasCard treats any other constructor closure as opened. Historical, malformed difference. |
| `deadline_named`: `owner_int`, `owner_27`, `owner_29`, `blob_bytes` | reject/check | accept | Named unused scalar fields are decoded by CardaLog; unread datum scalar fields are skipped by PasCard. |
| `datum_named_only`: `quota_bytes`, `owner_int`, `owner_27`, `owner_29`, `blob_bytes` | reject/check | accept | Same named-unused scalar law. |
| `auth_new`: unused count is bytes | reject/check | accept | Same law on the independent two-field datum. |
| `datum_named_only`, `datum_ignored_only`, `bound_context`, `bound_info`: `tx_int`, `tx_extra` | accept | reject/check | CardaLog leaves unmatched structural transaction values opaque; PasCard checks the outer transaction shape. |
| `bound_context`: `root_int` | accept | reject/check | Unmatched whole context remains opaque in CardaLog. |

Every exact full argument for these named contexts is in `generality/results.json` or `collisions-results.json`. `probes.py` defines their complete base and field replacements: quota at datum field 0, key at field 1, unused integer at field 2; `tx_int` is transaction `I 9`; `tx_extra` appends `I 9`; `root_int` is `I 9`. No ordinary well-formed positive in these eight non-collision program pairs differs. The historical well-formed import rejection is an actual owner-law defect, already listed as finding 1.

The rewarding/constructor-2 result is an evaluator-limit point for any future broader ledger qualification. Both current languages reject it under this evaluator, while round-1 CardaLog accepted it. I do not prescribe weakening kind tests to accommodate that bug, changing the fixed evaluator, or extending this round to other surfaces.

## what you did not check

No rebuild or whole-tree suite was run, by instruction. No Lake/Lean proof, live-chain validation, source-map qualification, cryptographic-builtin qualification, or release-readiness claim is made. The family compile gaps remain excluded. Older `compile --source`, no-module, narrowing and retired line-oriented surfaces were measured through the manifest/sweep and read for registration; they were not extended or comprehensively audited. Fold/map walks and raw Data primitive semantics were not redefined.

I did not reproduce the newer equivalent AdaBasic strictness compiler's quoted cost, implement the proposed record-sharing repair, or assert a future cost saving. Dynamic traces count operations and identify proven duplication; they do not assign exact CPU charges to compiler phases. Initial invalid-type probe setups and known evaluator tag failures are preserved as such, not counted as semantic evidence. The current evidence supports the fixture matrix and the precise required revisions above.
