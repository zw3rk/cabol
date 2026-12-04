verdict: ACCEPT
# Independent review of CABOL declared script-info group strictness
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## scope

Reviewed branch `family/eq-cabol`, base `2f17eba11`, and all three commits:
`f1066b8b2` (decoder), `88f6c12eb` (tests), `fa7317e5b` (test contexts).
Fresh review context; I did not author the change. This accepts the bounded
declaration-derived arity change and the fixture's rejection of all 13 named
shapes. It does not certify complete Plutus V3 type validation.

Read the supplied lane work order `scratchpad/takeover/eq/cabol-prompt.txt`,
the fixed harness's USAGE, manifest, contexts, guard, evaluation classifier and
fee code, and the user rulings at
`lode/language-family/cost-autoresearch-2026-10-13/PLAN.md:196`.
No build, dune, lake, Lean, commit, push, or compiler-source edit was performed.

Evidence paths used below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-eq-cabol
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cabol-probes
A=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq/cabol
H=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap/scripts/cost
B=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
```

`$S` contains freshly generated independent programs, UPLC, exact compiler/
evaluator argv, raw stdout/stderr, matrices and measurements. Author artifacts
were used only for subsequent comparisons and the explicitly identified
cheaper-variant probe.

Commands inspected:

```sh
git log --oneline 2f17eba11..HEAD
git diff 2f17eba11..HEAD
git diff --name-only 2f17eba11..HEAD
git diff --check 2f17eba11..HEAD
git status --porcelain=v1
```

The initial worktree was clean; `git diff --check` exited 0. The entire author
diff names exactly these seven files:

```text
src/cps/transform_si_walker.ml
src/cps/transform_v3_helpers.ml
src/cps/transform_v3_helpers.mli
test/dune
test/test_call_cps.ml
test/test_linkage_group_arity.ml
test/test_qr_route_landing.ml
```

Thus the author changed no locked fixture, PasCard or other language source,
`lode/`, example, or corpus source. I independently hashed the base Git blobs,
current files and harness snapshot files. All three match for all five locked
fixtures, their manifest and all eight CABOL FC00–FC07 manifest sources.
Full evidence: `$S/sources-sha256.tsv`. Locked fixture SHA-256 values:

| Extension | Base = current = snapshot SHA-256 |
| --- | --- |
| `.abas` | `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` |
| `.cabol` | `8d249a7e6ba3f89254539fdb643c9450851fdf458ae34a1efb48cd357ce84af5` |
| `.clog` | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` |
| `.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` |
| `.pascard` | `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` |

## the rule

### What PasCard checks

`src/pascard/lib/PlutusV3.pasunit:4` declares TxOutRef as `Constr 0`
with two fields: Bytes id and Integer idx. Neither the unit nor its lowering
requires 32 bytes for that id or a nonnegative index.
`PlutusV3.pasunit:8` declares Nothing = `Constr 1 []` and
Just = `Constr 0 [Data]`; `PlutusV3.pasunit:49` declares SpendingScript =
`Constr 1 [TxOutRef; DatumOption]`.

`src/pascard/ep_check.ml:1053` resolves the program's datum layout/tag and the
unit's option and other payload checks. `src/pascard/ep_lower.ml:258` applies
these checks at entry, including expect_record for the spent reference
at lines 311–327, even if the policy never reads the reference.

`src/pascard/ep_decode.ml:237` discriminates Data with ChooseData before
UnConstrData, checks the constructor tag, then checks exact field count.
`ep_decode.ml:210` checks NullList before every TailList; short and long
constructors both run the explicit reject. `ep_decode.ml:305` also checks
the reference fields' byte/integer kinds. `ep_decode.ml:330` checks the Maybe
kind, tags and exact 0/1 counts. `ep_decode.ml:361` checks the declared datum
constructor and count. For the locked fixture's consumed datum fields,
`ep_lower.ml:88` checks an integer deadline and `ep_lower.ml:116` checks a
28-byte beneficiary through `ep_decode.ml:262`. The signature leg also checks
all signatories' 28-byte hashes (`ep_decode.ml:365`). These scalar/length
checks are distinct from record arity.

### What CABOL checks

The change is in the common declaration-driven script-info walker, not a
fixture-specific route. No fixture name, fixed datum count or vesting constant
appears in the added decoder code.

`src/cps/transform_si_walker.ml:79` computes the immediate declared field count
from Linkage_role.groups (which excludes 88-level condition names at
`src/common/linkage_role.ml:47`) and filters out REDEFINES overlays. FILLER
children inside a checked group count. No remaining children means no asserted
arity, rather than an asserted zero arity.

For each **named, immediate child of a tagged script-info group**, a numeric
`TAG n` checks tag n and, if children are declared, their exact count:
non-OPTIONAL at `transform_si_walker.ml:126`, and OPTIONAL's Just payload at
`transform_si_walker.ml:177`. exact_fields is at line 103.
`src/cps/transform_v3_helpers.ml:46` implements a bounded, unrolled list walk:
NullList precedes every TailList and a final NullList rejects surplus fields.
Wrong tags and wrong counts end in the script's own error term.
The count does not depend on which fields the body reads.

This matches PasCard's record-shape count for the corresponding declarations
(two fields in both reference and vesting datum of the locked fixture).
CABOL does **not** now implement all PasCard validation:
`src/cps/transform.ml:5791` still invokes UnConstrData without ChooseData,
and the walker does not validate field kinds or byte lengths. These are the
expressly deferred differences, not hidden successes. A declaration-derived
three-field record is not proof that three fields form a valid ledger TxOutRef.

### Routes covered and exclusions

The public compiler uses Transform.transform_program_with_locations
(`src/cabol.ml:336`), then compile_from_cps (`src/cabol.ml:386`).
That transform installs the preamble at `src/cps/transform.ml:6935`;
in-process tests through this CPS/backend seam see the same rule.

| CABOL route | New rule? | Evidence |
| --- | --- | --- |
| Named SPENDING, tagged script-info | Yes: named immediate TAG groups and OPTIONAL's present payload | `transform.ml:5837`; unread reference/datum and bound-name value probes |
| Named REWARDING, tagged script-info | Yes: e.g. declared Credential group | `transform.ml:5933`; independent value probes |
| Named CERTIFYING, tagged script-info | Yes: e.g. certificate group | `transform.ml:5909`; authentic accept, empty/short/long explicit rejects |
| Named VOTING, tagged script-info | Yes: Voter group | `transform.ml:5952`; authentic accept, empty/short/long explicit rejects |
| Named PROPOSING, tagged script-info | Yes: ProposalProcedure group | `transform.ml:5984`; authentic accept, empty/short/long explicit rejects |
| Named MINTING, tagged script-info | Same walker installed; authentic CurrencySymbol is scalar Bytes with no constructor-child arity | `transform.ml:5872`; authentic minting context accepts |
| Named purpose with untagged legacy script-info, or no child declarations | No new child-count check | `transform.ml:5806`, `5841`; independent legacy probes |
| SCRIPT-PURPOSE ANY, raw script-info | No child decoder or new child-count check | `transform.ml:6004`; independent raw-value probe |
| No paragraph and no context, R1 | No context boundary; argument ignored | `transform.ml:6054`; List argument accepts |
| Context but no SCRIPT-PURPOSE, public CLI | Compile refusal; no accepting bypass | `src/validation/validator.ml:607`, PURP001 |
| Numeric TAG on script-info, public CLI | Compile refusal; historical direct-transform positioning is not a public alternate route | `validator.ml:662`; independent PURP002 refusal |

Further scope limits: the walker skips a child **named FILLER** at
`transform_si_walker.ml:118`, even if that FILLER itself carries TAG and children.
FILLER fields *inside* a named decoded group still count. The walker does not
recurse into grandchildren: a declared nested Credential inside Voter is not
independently checked. A TAG group with no children gets the tag check only.
Redeemer groups, TxInfo subrecords, SELECT reference-input records, body-level
matching/destructuring and arbitrary Data assigned later do not gain the rule.
Calling this a rule for “every declared TAG group” without these decoder
qualifications would be inaccurate.

Within the covered decoder, no bypass was found from an unused named value,
OPTIONAL payload binding, use of the bound name, or optimization levels 0–3.
The exclusions above retain old behavior and are reported as scope limits.

## matrix comparison

Reproduction command (snapshot guard before/after for every CABOL manifest case,
compare, measurements, PasCard locked case, and sweep):

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 1800 python3 -u "$S/reproduce.py"
```

Exact absolute argv are recorded by the script. Matrix case arguments:

```sh
--case fc00-cabol-ref --case fc01-cabol-ref --case fc02-cabol-ref --case fc03-cabol-ref --case fc04-cabol-ref --case fc05-cabol-ref --case fc06-cabol-ref --case fc07-cabol-ref --case locked-fc01-cabol
```

Each matrix used `python3 "$H/guard.py" matrix --bindir ... --out ...`,
default mutation depth 8, pluc 0.2.0 and identical pinned parameters.
Before bindir = `$B`; after = `$R/_build/install/default/bin`.
Snapshot sources were SHA-verified against current/base files.
Both commands exited 0; no excluded cases or experiment errors.

| Case | Rows | Before accept / reject | After accept / reject |
| --- | ---: | ---: | ---: |
| `fc00-cabol-ref` | 95 | 73 / 22 | 73 / 22 |
| `fc01-cabol-ref` | 106 | 66 / 40 | 66 / 40 |
| `fc02-cabol-ref` | 106 | 72 / 34 | 72 / 34 |
| `fc03-cabol-ref` | 117 | 79 / 38 | 79 / 38 |
| `fc04-cabol-ref` | 140 | 98 / 42 | 98 / 42 |
| `fc05-cabol-ref` | 202 | 128 / 74 | 128 / 74 |
| `fc06-cabol-ref` | 223 | 149 / 74 | 149 / 74 |
| `fc07-cabol-ref` | 102 | 72 / 30 | 72 / 30 |
| `locked-fc01-cabol` | 118 | 64 / 54 | 59 / 59 |

Totals: **1,209 rows**. Before: 801 accept, 226 reject/check, 182
reject/evaluator. After: 796 accept, 233 reject/check, 180 reject/evaluator.
All **11 designated accepting contexts** still accept. The five removed
acceptances are the malformed rows listed below.

Compare command and exact summary output:

```sh
python3 "$H/guard.py" compare "$S/matrix-before.json" "$S/matrix-after.json"   --out "$S/compare.json"
```

```text
7 flip(s)
EXIT compare: 1
```

Exit 1 is expected for equalization. All seven rows are `locked-fc01-cabol`:

| Context | Before | After | Class |
| --- | --- | --- | --- |
| `malformed.datum_extra_field` | accept | reject (check) | accept → reject |
| `malformed.datum_missing_field` | reject (evaluator) | reject (check) | evaluator → check |
| `malformed.reference_extra_field` | accept | reject (check) | accept → reject |
| `mutate.vesting_claim.root.2.0:extra_field` | accept | reject (check) | accept → reject |
| `mutate.vesting_claim.root.2.0:missing_field` | accept | reject (check) | accept → reject |
| `mutate.vesting_claim.root.2.1.0:extra_field` | accept | reject (check) | accept → reject |
| `mutate.vesting_claim.root.2.1.0:missing_field` | reject (evaluator) | reject (check) | evaluator → check |

Reference mutations change `Constr 0 [B id; I index]` from two fields to one
or three; datum mutations change declared two-field VestingDatum to one or
three. These are exactly the records the rule checks. Named shapes duplicate
some mutated values under different names; no change has an unrelated cause.

**Forbidden changes: none.** No reject-to-accept, check-to-evaluator,
well-formed declared-record change, or designated accepting-context failure.
Other 1,202 rows agree in verdict and kind. All eight family-case UPLC digests
and costs are unchanged. All seven case/name/before/after tuples exactly match
`$A/changed-rows.tsv`; verified full states as well as names.

Corpus command:

```sh
python3 scripts/test/family/route_sweep.py --langs cabol --out "$S/sweep.jsonl"
```

Exact output, exit 0:

```text
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  cabol     HOLD 155  IMPROVE   0  REGRESS   0
```

This sweep checks parse-route stability, not runtime value behavior.

## the 13 shapes

`check` = script's normal UPLC error term; `evaluator` = builtin fault.
Independent locked-fixture matrices:

| Shape | CABOL before | CABOL after | PasCard |
| --- | --- | --- | --- |
| `datum_extra_field` | accept | reject (check) | reject (check) |
| `datum_integer` | reject (evaluator) | reject (evaluator) | reject (check) |
| `datum_missing_field` | reject (evaluator) | reject (check) | reject (check) |
| `datum_tag_1` | reject (check) | reject (check) | reject (check) |
| `maybe_integer` | reject (evaluator) | reject (evaluator) | reject (check) |
| `maybe_just_empty` | reject (evaluator) | reject (evaluator) | reject (check) |
| `maybe_just_extra` | reject (check) | reject (check) | reject (check) |
| `maybe_nothing` | reject (check) | reject (check) | reject (check) |
| `maybe_nothing_extra` | reject (check) | reject (check) | reject (check) |
| `maybe_tag_2` | reject (check) | reject (check) | reject (check) |
| `reference_extra_field` | accept | reject (check) | reject (check) |
| `reference_integer` | reject (evaluator) | reject (evaluator) | reject (check) |
| `reference_tag_1` | reject (check) | reject (check) | reject (check) |

CABOL rejects **13/13: nine explicit checks, four evaluator faults**.
PasCard rejects 13/13 by checks. `maybe_nothing` is a well-formed absent Maybe;
the fixture's policy requires presence. Its harness “malformed” name is not
a claim that Nothing violates the Plutus Maybe type. That row never changed.

## remaining differences to PasCard

Snapshot guard command used `--case locked-fc01-pascard --bindir "$B"`.
Exact output, exit 0:

```text
locked-fc01-pascard: 118 rows {'accept': 48, 'reject': 70}
```

Compared all 118 names and context SHA-256 values; every input matches.
Cross-language comparison used actual rows directly because guard compare
also requires identical source digests. Full data:
`$S/pascard-differences.json`. **11 verdict differences** and **23 kind
differences**, agreeing with `$A/pascard-diff.txt`. As instructed, these await
a later ruling and do not cause REVISE.

Every verdict difference is CABOL accept versus PasCard reject/check:

| Full context name |
| --- |
| `mutate.vesting_claim.root.0.7.0.0:extra_field` |
| `mutate.vesting_claim.root.0.7.0.1:extra_field` |
| `mutate.vesting_claim.root.0.7.0.1:wrong_tag` |
| `mutate.vesting_claim.root.0.7.0:extra_field` |
| `mutate.vesting_claim.root.0.7.0:wrong_tag` |
| `mutate.vesting_claim.root.0.7:extra_field` |
| `mutate.vesting_claim.root.0.7:missing_field` |
| `mutate.vesting_claim.root.0.7:wrong_tag` |
| `mutate.vesting_claim.root.0.8:extra_field` |
| `mutate.vesting_claim.root.2.0.0:wrong_kind` |
| `mutate.vesting_claim.root.2.0.1:wrong_kind` |

These concern validity-range/bound shapes and signatory validation outside the
new decoder, plus the reference's two scalar field kinds.

Every kind difference is CABOL reject/evaluator versus PasCard reject/check:

- `malformed.datum_integer`
- `malformed.maybe_integer`
- `malformed.maybe_just_empty`
- `malformed.reference_integer`
- `mutate.vesting_claim.root.0.7.0.0.0:wrong_kind`
- `mutate.vesting_claim.root.0.7.0.0:missing_field`
- `mutate.vesting_claim.root.0.7.0.0:wrong_kind`
- `mutate.vesting_claim.root.0.7.0.1:wrong_kind`
- `mutate.vesting_claim.root.0.7.0:missing_field`
- `mutate.vesting_claim.root.0.7.0:wrong_kind`
- `mutate.vesting_claim.root.0.7:wrong_kind`
- `mutate.vesting_claim.root.0.8:wrong_kind`
- `mutate.vesting_claim.root.0:missing_field`
- `mutate.vesting_claim.root.0:wrong_kind`
- `mutate.vesting_claim.root.2.0:wrong_kind`
- `mutate.vesting_claim.root.2.1.0.1:wrong_kind`
- `mutate.vesting_claim.root.2.1.0:wrong_kind`
- `mutate.vesting_claim.root.2.1:missing_field`
- `mutate.vesting_claim.root.2.1:wrong_kind`
- `mutate.vesting_claim.root.2:missing_field`
- `mutate.vesting_claim.root.2:wrong_kind`
- `mutate.vesting_claim.root:missing_field`
- `mutate.vesting_claim.root:wrong_kind`

No CABOL-reject/PasCard-accept verdict differences occur.

## adversarial probes

Commands:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 -u "$S/adversarial.py"
PYTHONDONTWRITEBYTECODE=1 timeout 300 python3 -u "$S/routes.py"
```

The first compiles six independent sources with both binaries and calls pluc
on **37 cases per binary**. Exit 0, exact summary:

```text
after unexpected results: 0
```

The main two programs are `$S/spending-unused.cabol` and
`$S/rewarding-unused.cabol`. Neither comes from the locked fixture.
Both bodies accept unconditionally; rejection cannot come from a policy read.
Contexts use the snapshot's full concrete transaction/purpose builders; probes
change actual Data passed to `pluc --costs-stdout FILE.uplc --arg ...`.

The spending program declares a two-field reference with an 88-level condition
and REDEFINES overlay, and OPTIONAL three-field datum with FILLER.
Exact two/three-field values accept, showing overlays/conditions do not count
and FILLER does. Empty/short/long reference/datum constructors reject/check;
before, these unread constructors accepted. A separate bound-name program
uses DATA-ARG IS NOT OMITTED; its long datum still rejects/check.

| Actual value probe | After result | Meaning |
| --- | --- | --- |
| Empty `Constr 0 []` at reference, datum, Credential | reject/check | Explicit empty/short rejection |
| List at those positions; Map/Bytes at reference | reject/evaluator | Constructor-kind discrimination deferred |
| Tag `1208925819614629174706189` with right count | reject/check | No integer-tag truncation bypass |
| Reference `Constr 0 [I 1; I 0]` or `[B #; B #]` | accept | Both scalar kinds remain unchecked when unread |
| Deep Constr/List/Map in each of three datum positions and reference/Credential fields | accept | Count is not recursive/scalar validation |
| Reference `Constr 0 [B #; I 0]` or `[B #; I -1]` | accept | Empty bytes and zero/negative integer boundaries preserved |
| Datum `Constr 0 [B #; I 0; I -1]` | accept | Empty bytes, opaque FILLER, negative integer accepted |
| Unused OPTIONAL Nothing | accept | No present payload to check |
| Tagged FILLER group with extra field | accept, unchanged | FILLER group skipped |
| TAG group without declared children, extra fields | accept, unchanged | No asserted arity |
| Untagged legacy script-info with long reference/datum | accept, unchanged | Scope exclusion |

Empty bytes/wrong kinds are declaration-boundary probes, not claims that empty
ledger TxIds or Credential hashes are ledger-canonical. Negative indices are
Plutus Integer Data; no extra ledger range-validation claim is made.

Routes command adds CERTIFYING, VOTING, PROPOSING and MINTING programs.
Authentic contexts accept in all four. Empty/short/long tagged payloads in
CERTIFYING/VOTING/PROPOSING reject/check. Voter with correct outer count and
an empty declared nested Credential accepts, demonstrating non-recursive scope.
ANY accepts raw malformed child groups; R1 accepts a List argument.
Numeric script-info TAG refuses at compile time:

```text
error: [PURP002] The tag on the script-info group INFO-ARG must be a purpose word, not TAG 1: write TAG SPENDING.
```

The unread spending program also ran at each `-O 0`, `-O 1`, `-O 2`,
`-O 3`: empty reference/long datum reject/check and valid boundary datum
accepts at every level. Routes exit 0:

```text
unexpected verdicts: 0
```

Exact arguments, raw outputs, codes and classifications:
`$S/adversarial-results.json` and `$S/routes-results.json`.
Representative raw after-compiler pluc evidence (saved JSON has absolute
`$S` path prefix):

```text
ref.empty-constructor: exit 1
spending-unused-after.uplc:88:69: Evaluation error: Encountered error term

ref.list: exit 1
Type mismatch: unConstrData() failed: empty Data

ref.large-tag: exit 1
spending-unused-after.uplc:300:69: Evaluation error: Encountered error term
```

No compile/setup failure was treated as a script rejection.

## cost

Fresh measure.py runs over all nine CABOL cases exited 0. CPU/memory are
on-chain execution units, not compiler latency. Evaluator: pluc version 0.2.0.
Pinned parameters SHA-256:

```text
66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7
```

Fee = witness-size fee + execution fee, without txFeeFixed; witness bytes
are flat encoding wrapped twice in CBOR. Prices: 44 lovelace/byte,
0.0577/memory unit, 0.0000721/CPU unit. Reference-script score uses
15 lovelace/byte. Every independent measurement row matches the author's.

| Case / accepting context | CPU before → after | Memory before → after | Witness before → after | Fee lovelace before → after |
| --- | ---: | ---: | ---: | ---: |
| `fc00-cabol-ref` / `fc00_byte` | 10596942 (unchanged) | 38720 (unchanged) | 311 (unchanged) | 16682.1835182 (unchanged) |
| `fc01-cabol-ref` / `vesting_claim` | 21011628 (unchanged) | 73736 (unchanged) | 641 (unchanged) | 33973.5055788 (unchanged) |
| `fc02-cabol-ref` / `hello_constr` | 16341244 (unchanged) | 56198 (unchanged) | 483 (unchanged) | 25672.8282924 (unchanged) |
| `fc03-cabol-ref` / `cabol_multisig` | 88371695 (unchanged) | 323401 (unchanged) | 665 (unchanged) | 54291.8369095 (unchanged) |
| `fc04-cabol-ref` / `mint_cabol_auth` | 25605380 (unchanged) | 88815 (unchanged) | 736 (unchanged) | 39354.773398 (unchanged) |
| `fc05-cabol-ref` / `vesting_at_deadline` | 21841230 (unchanged) | 77134 (unchanged) | 981 (unchanged) | 49189.384483 (unchanged) |
| `fc05-cabol-ref` / `vesting_claim` | 21841230 (unchanged) | 77134 (unchanged) | 981 (unchanged) | 49189.384483 (unchanged) |
| `fc06-cabol-ref` / `htlc_cabol_claim` | 18582549 (unchanged) | 63524 (unchanged) | 1042 (unchanged) | 50853.1365829 (unchanged) |
| `fc06-cabol-ref` / `htlc_cabol_refund` | 23077868 (unchanged) | 81260 (unchanged) | 1042 (unchanged) | 52200.6162828 (unchanged) |
| `fc07-cabol-ref` / `gift_locked` | 15485749 (unchanged) | 53068 (unchanged) | 443 (unchanged) | 23670.5461029 (unchanged) |
| `locked-fc01-cabol` / `vesting_claim` | 25030723 → 28592251 | 89504 → 102694 | 769 → 870 | 40805.0959283 → 46266.9450971 |

Locked fixture delta: +3,561,528 CPU (+14.23%), +13,190 memory (+14.74%),
+101 witness bytes (+13.13%), +5,461.8491688 lovelace (+13.39%).
Flat bytes: 763 → 864. Reference-script fee:
18,504.0959283 → 21,036.9450971 lovelace.

Before binary SHA-256:
`3270ba6387d4985c6f744ddf135b772af8341d6b13bd53fb514bd099f0ddb234`.
After binary, `_build/default/src/cabol.exe` (installed symlink target),
SHA-256:
`6f19df1c0aba3e5ebe109b050a3e01a029a368a4bfa3cc0188b4e55012f7eedd`.

Work is bounded by declared count, not an attacker-controlled tail.
For two two-field records the added walk proves nonempty before stepping
and empty at the end. This is reasonable measured cost for explicit short/
long rejection; no plainly defective redundant check was found.

The author's scratch has a cheaper variant (CPU 27,030,323, memory 96,562,
witness 823). I evaluated its actual saved UPLC on datum_missing_field.
Exit 1, exact output:

```text
Evaluation error: tailList: empty list
```

It is reject/evaluator and fails the explicit-reject requirement. Its lower
cost does not establish a cheaper correct form.
Exact argv/output: `$S/author-cheaper-variant-probe.json`.
No replacement or unmeasured performance superiority is claimed.
Reusing validation/projection tails could be explored with measurements and
equivalent rejection evidence; it is not a required change.

## tests and pins

`test/test_linkage_group_arity.ml:31` parses, validates, lowers, analyzes fields
and calls compile_from_cps, then evaluates actual context values through the
reference evaluator. Acceptance fails on rejection/Unsupported (lines 69–72);
malformed values must produce exactly `"error term"` (lines 79–83).
A builtin fault/evaluator gap cannot pass that assertion.

Locked-fixture test at line 118 covers accept and extra/missing reference and
datum fields. Second program at lines 134/174 accepts unconditionally and has
three declared reference items, including FILLER: accepts exactly three and
explicitly rejects two/four. This discriminates declaration-derived arity and
unread-value enforcement. Its intentionally noncanonical three-field reference
does not establish general ledger TxOutRef validity.

Existing built tests were executed directly, with worktree cache/log outputs
disabled. No build:

```sh
timeout 120 _build/default/test/test_linkage_group_arity.exe   -runner sequential -no-cache-filename -no-output-file
```

Exit 0, exact result:

```text
Ran: 2 tests in: 0.01 seconds.
OK
```

Ran test_qr_route_landing.exe with those options and
`-only-test 'qr-route-landing:8:OMITTED condition concrete-datum semantics'`.
Exit 0:

```text
Ran: 26 tests in: 0.02 seconds.
OK: Cases: 26 Skip: 25
```

Ran test_call_cps.exe with those options and fourteen -only-test arguments
for SP cases 266–279. Exit 0:

```text
Ran: 286 tests in: 0.04 seconds.
OK: Cases: 286 Skip: 272
```

Thus 14 SP cases ran, not 286. Complete selected names/argv and raw stdout/
stderr: `$S/focused-tests.json`; logs under `$S`.

**The context edits are legitimate; assertions are unchanged.**

- `test/test_call_cps.ml:10848`: old xr_spending_ctx encodes
  `Just (Constr 0 [I 0; I 0])`. Each SP program declares exactly one datum
  child BENEFICIARY (`test_call_cps.ml:13271`, `13320`, `13373`).
  The old datum therefore has a surplus field against its own declaration.
  New sp_spending_ctx at line 13512 has one field. Five call-site changes:
  lines 13527, 13531, 13627, 13649, 13653. Fee 42/43, declaration order,
  floor 100/99 and their accept/reject assertions remain unchanged.
  Unread fields still have opaque synthetic values (FILLER reference and
  integer beneficiary); this repairs arity, not complete ledger/type validity.

- `test/test_qr_route_landing.ml:419` declares BENEFICIARY and CLAIM-WINDOW.
  The old shared root-probe datum contained only BENEFICIARY. OPTIONAL still
  requires an encoded Maybe field; absence is Nothing rather than omission
  from the parent constructor. Adding qr_nothing at line 499 supplies that
  second field. Root acceptance/Nothing rejection (lines 588–591) and all
  four nested truth-table assertions (lines 550–573) remain unchanged.

**Pins changed: none.** Full diff has no cost, size, digest, golden or numeric
ceiling update. No behavioral assertion weakened and no ceiling raised.
Known-red golden checker was not run.

## findings with severity and exact required changes

**Blocking findings: none. Required changes: none.**

- **INFO — Remaining type/rejection differences.** Four named evaluator faults
  and the 11 verdict / 23 kind differences to PasCard are listed above for
  the later ruling. No further kind/length work is required for this lane.

- **INFO — Qualify the decoder scope.** Applies to named immediate TAG children
  decoded by tagged script-info, not all tagged records throughout CABOL.
  FILLER groups, nested groups, ANY, legacy and no-child declarations have
  the evidenced exclusions. FILLER fields inside checked groups still count.
  A future register sentence should preserve those qualifications.

- **INFO — Register proposal unavailable.** No report/final-answer file or
  register proposal is present in `$A`; supplied `eq/cabol-run.log` path does
  not exist. Searched all textual working files for “register”, “DO:” and
  “DON'T:”. Cannot certify sentences or run the exact DO/DON'T of absent text.
  Independent positive/negative probes establish the law, but are not a
  substitute for an unseen proposal. No register file was changed.

## what you did not check

- No dune/build, full test directories, lake/Lean or Blaster, as instructed.
  CPS lowering changed; postponed proof alignment remains unqualified.
- No complete Plutus V3 type conformance, ledger submission, all-language
  equalization gate or release qualification.
- No rebuild connecting source bytes to binary bytes; used supplied built
  binaries and recorded their digests.
- No exhaustive source-map audit or live run/batch/watch. Inspected their
  common compiler seam; exercised compile, in-process CPS/backend tests
  and optimization levels 0–3.
- No newly implemented cheaper correct decoder.
- No exact register DO/DON'T execution because proposed text was absent.
