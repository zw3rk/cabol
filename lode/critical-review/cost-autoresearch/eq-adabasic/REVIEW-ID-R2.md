verdict: REVISE
# AdaBasic identical-matrix lane: narrow second round
reviewer: gpt-6.1-sol (codex CLI; second round, narrow); author: Claude Sonnet 5.5

## Scope and rulings applied

Reviewed exactly `git diff 40f39c823..HEAD` on `family/eq-adabasic`, ending at
`c0ec170eb`: `26ce1eaba` and `c0ec170eb`. The five changed paths are the two
AdaBasic compiler files, two test files, and the test's Dune dependency declaration.
No other compiler, protected fixture, or older route was changed.

Applied rulings 9 and 10 from
`git show integration/residual-closure-staging-20261013:lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`.
Parity means the fixture's 118 rows. Beyond that fixture, AdaBasic keeps its own
declared law, with differences to PasCard recorded. Eager kind **and length**
checks on every declared field of an opened datum are the decided law, including
unread fields. The general lowering loses its signer count limit; older limits
are information, not findings. No accepted difference is reopened.

This bounded assurance review used existing compiler and test executables and
`pluc`. No build, dune, lake, commit, push, or production-source edit ran.
Read-only type/register checks were delegated to two same-session reviewer agents;
the verdict and integrated runtime checks are the named reviewer's judgment.
The only repository write is this dossier. Probes and compiler outputs are outside
the repository in the requested directory.

Commands below use these exact paths:

```sh
ROOT=/Users/angerman/Projects/zw3rk/cabol-eq-adabasic
SNAP=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id2-probes
EQ=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq
BASE=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
```

`$P/bin/adabasic` selects `$ROOT/_build/default/src/adabasic/adabasic_main.exe`.
SHA256s recorded in `$P/integrity.json`:

| Executable | SHA256 |
|---|---|
| Final AdaBasic | `b7d04c31e2ae879cc50656e4cc649f9ccb29069f3538bea646e8ba7165803415` |
| Lane round-1 AdaBasic, `$EQ/adabasic/id/bin-r1/adabasic` | `68f18338a245b49361f13d3bcf367d1acffc36afa62fc994dfcbdbae920548da` |
| Supplied previous identical-matrix AdaBasic, `$EQ/adabasic/id/bin-id/adabasic` | `214fc97ec593642098a16e950c20d4be3087b418de90df35b328d60ffa9c61a7` |
| Reference PasCard, `$BASE/pascard` | `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867` |

The previous identical-matrix binary's fixture UPLC is byte-identical to the
first independent review's saved fixture UPLC (186,906 bytes), and its entire
1,613-row matrix matches that review's saved matrix. This establishes the
relevant prior-artifact equivalence without claiming identical binary hashes.
`pluc` reports `pluc version 0.2.0`; pinned protocol parameters SHA256 is
`66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.

## Finding 1: eager declared fields

Satisfied as ruled. `test_eager_declared_fields` exercises the actual canonical
compiler and value evaluator. BoxQuota reads quota only; BoundUnused reads no
field after opening the record. Each accepts a well-formed unread owner and
rejects unread owners of 27 and 29 bytes, empty bytes, and wrong Data kinds by
the explicit error term. BoundUnused also rejects an unread integer field of
bytes kind. BoxOwner accepts the good read key and rejects the malformed read
key by check. The unread short-owner cases discriminate the added length law:
the supplied round-1 compiler and PasCard accept them.

`python3 "$P/replay.py"` freshly compiled the first review's BoxQuota and
BoundUnused sources and replayed their exact stored arguments: 66 rows. The
well-formed cases accept; unread owner lengths 27/29 and wrong kinds reject/check.
The old wrong-kind fault becomes an explicit rejection, as intended. PasCard's
lazy unread-field acceptance is recorded, not treated as a defect. Four further
BoxOwner rows give one acceptance and three explicit rejections.

All supported general-route datum types are eager. An opened, entirely unread
record containing PaymentKeyHash, Integer, PosixTime, Lovelace, ByteString and
TxId was probed at value level (49 rows): 13 allowed values accept and 36 malformed
values reject/check. PaymentKeyHash requires exactly 28 bytes; ByteString/TxId
check kind only; the integer types permit negative integer Data. Source
`basic_ctx_decode.ml:754–784` walks every declared field without a read-use filter.
Other field types decline this lowering; they are not silently accepted as lazy
fields on it. Evidence: `$P/eager-replay.json`, `$P/eager-read-owner.json`,
`$P/all-types-eager.json`.

## Finding 2: upper point reuse and signer bytes

The upper Finite branch now passes its already unwrapped `ext_pair` to
`with_finite_payload` (`basic_ctx_decode.ml:334–350,511–519`). That helper checks
one payload field and integer kind without repeating `unConstrData` or the
Finite-tag test. The lower path still uses `with_finite` where the point has not
already been unwrapped.

Fresh upper-reading programs using `<`, `<=`, and negated `<=` were evaluated
against the previous identical-matrix compiler and final compiler: 183 rows,
zero verdict/kind differences. These include finite boundary ticks 8999/9000/9001,
open/closed bounds, infinity cases, unknown tags, and malformed kinds/fields.
Finite/open/closed behavior is unchanged. Evidence: `$P/upper-reuse.json`.
The fixture does not read its upper bound, so its cost is not evidence of a saving
from this particular reuse.

The remaining signer-byte unwrap in membership is accepted for this round.
The author's `cost-item2.json` and `cost-item2b.json` record the same fixture,
evaluator, and parameter pin: wrapping the needle once with `bData` and using
`equalsData` costs CPU **56,179,403**, versus **55,101,632** with `unBData` plus
byte equality; memory and witness size are unchanged. The proposed replacement
is 1,077,771 CPU more expensive. It was correctly reverted.

The validator must still visit malformed trailing elements after a match.
Simply merging it with early-exit membership would drop that obligation.
General needles may depend on datum decode, body bindings, functions, and control
flow; `with_signers` currently precedes that work and receives no needle.
Carrying a rebuilt bytes list or reorganizing decode/membership is a later
measured hypothesis. I found no concrete cheaper correct form that this author
missed. No further unwrap change is required; the guarded cost loop may optimize
it later. The first round's structural requirement is narrowed accordingly by
this round's explicit instruction.

## The signer limit

Runtime removal is correct. `with_signers` (`basic_ctx_decode.ml:255–315`) has no
count parameter, count increment, bound comparison, or overflow rejection.
It tests list kind, walks to the end, and checks each element's bytes kind and
28-byte length before entering the body. Validation does not stop at a match.

Independent `pluc` probes ran both locked fixtures with **9, 10, 16, 100 and 300**
well-formed signers, beneficiary first, middle, last, and absent. Verdicts and
rejection kinds agree throughout: present accepts; absent rejects/check. Four
additional 40-signer cases also agree. Malformed elements were tried at every
position of a 12-element list and at positions 1,9,10,150,300 of a 300-element
list, including after a beneficiary match: integer, 27/29-byte bytes, constructor,
list and map. All 102 malformed contexts reject/check in both languages.
Total: 126 paired contexts, zero differences or operational errors.
Evidence: `$P/long-signers.json`.

**Static side: remaining bounded-list collision.** The view is now
`List ("Signers", PaymentKeyHash, 256)` (`basic_check.ml:399–402`), and `same_type`
compares the nominal name, element type and bound (`basic_check_type.ml:19`).
Consequently the following public source compiles on the final compiler:

```text
CONTRACT T
TARGET PlutusV3
TYPE Signers AS LIST OF PaymentKeyHash MAX 256
VALIDATOR V
    SPENDING CONTEXT Ctx
    DIM S AS Signers
    S = Ctx.Signers
    ACCEPT
END VALIDATOR
END CONTRACT
```

`COMPUTE S AS Signers = Ctx.Signers` also compiles. No assignment conversion or
length check is inserted (`basic_pure_cps.ml:403–418`). The assignment artifact
accepts a context with **300** well-formed signers through `pluc`.
Thus the public checker permits exactly the transfer into a declared bounded
list singled out in the review request. The new comment saying a declared list
does not type-match the view is false for a declaration named Signers MAX 256.

The limit of this finding matters: I did **not** demonstrate a program branching
on the assigned list's length. The unused binding is optimized away. List
equality, FOR EACH, membership through the alias, and a signer-count operation
do not provide a lowered observing path here; the first three tested forms
refuse with `ABAS-CTX-CORE`, and no count/length intrinsic was found. The finding
is the accepted bounded assignment/type promise, not a fabricated runtime count
result. Evidence: `$P/static/`, `$P/static-bound-value.json`.

Exact correction: make the context-signers view incompatible with **every**
source-declared bounded list, keeping unrestricted runtime decode and membership.
A minimal correction is replacing its nominal name `"Signers"` with the
compiler-private `"<context-signers>"`; AdaBasic identifiers cannot spell that
name (`syntax.ml:231–235`), and nominal equality then prevents the collision.
Describe 256 as an internal checker representation, not an enforced count.
Pin refusal of both assignment and COMPUTE to declared Signers MAX 256.
Do not impose a runtime limit of 256.

Compatibility: compiled **every one of 188 `.abas` sources under `examples/`
and `test/family/`**, using the supplied round-1 compiler, the prior
identical-matrix compiler, and the final compiler. Each has 65 exit-0 and 123
exit-1 sources; **zero per-source exit-code differences**. Full commands and
diagnostics are in `$P/compile-all.json` (`python3 "$P/run_checks.py" compile_all`).
The synthetic declaration literally named Signers MAX 8 previously compiled
an assignment from the view and now gets `ABAS-E2206`; none of the 188 shipped
sources exhibits that change. That MAX-8 incompatibility is the author's stated
consequence of ruling 10, not a request to restore the cap.

## Changed expectations

Both changed nine-signer assertions are exactly the consequence of ruling 10:
the fixture accepts, while the unchanged older port rejects. The built M2 suite
passes. Independent `pluc` execution confirms that the older rejection is a
**check**, not merely an arbitrary evaluator failure.

The updated numbered parity comment truthfully lists four committed difference
categories in this probe scope: full-list validation, signer bytes28, declared
datum key bytes28 (cross-referenced to the EQ suite), and the removed cap.
Independent old-port probes confirm the two after-match malformed signer
differences and the matching 27-byte datum/signer difference. No other
expectation was reversed in this diff. Evidence: `$P/expectations.json`.

## Results preserved

`python3 "$P/run_checks.py" matrix` ran the fixed snapshot guard on all AdaBasic
manifest cases with all three AdaBasic executables, and freshly regenerated
PasCard's fixture matrix. `python3 "$P/summarize.py"` checked the comparisons.

| Check | Result |
|---|---|
| Final fixture versus fresh PasCard and supplied target | 118 rows, **0 differences**; 48 accept, 70 reject/check |
| Lane round-1 versus final manifest matrix | 1,613 executed rows, **28 changes**, all in fixture: 27 fault→check, 1 accept→check |
| Previous identical-matrix versus final manifest matrix | **0 changes** |
| Other executed family artifacts versus round 1 | Verdicts/kinds unchanged; UPLC byte-identical |
| Declared manifest gaps | FC05 claim/cancel and FC06 refund still excluded; no capability inferred |
| Fixture cost | CPU **54,415,085**, memory **216,789**, witness **1,905 bytes**, fee **100,252.0529285** lovelace (rounded 100,252) |
| Route sweep | **155 HOLD**, 0 IMPROVE, 0 REGRESS |
| Existing EQ total-decode executable | **5 tests, OK** |
| Existing M2 general executable | **13 tests, OK** |

The manifest contains no >8-signer contexts. The paired long-list probes above
establish the separately authorized acceptance beyond eight; they do not disguise
an unlisted guard flip. All five locked sources remain byte-identical to
`40f39c823` and the snapshot (`python3 "$P/run_checks.py" integrity`).

Cost command: snapshot `scripts/cost/measure.py --bindir "$P/bin" --case
locked-fc01-adabasic --out "$P/cost-new.json"`. Sweep command, as requested:
`python3 scripts/test/family/route_sweep.py --langs adabasic --out "$P/sweep-id2.jsonl"`.
The sweep used the existing installed binary; no dune fallback ran.
Existing tests ran sequentially with outputs and temporary files under `$P`,
inside a 1,200-second subprocess timeout; compiler probes had 60-second timeouts.
Expanded commands, pin identities, results, and logs are in `$P`.

## Register text

The rewritten `$EQ/adabasic/register-proposal-id.md` correctly limits PasCard
parity to the 118 fixture rows, states all six supported datum scalar checks,
names eager unread kind/length differences, the finite-lower closure difference,
the no-datum spent-reference difference, and the named-minting payload difference.
It correctly makes ABA-40 a spending law. Its exclusions include every older
route found in the first review: parameterized CONTEXT, custom Boolean, value,
continuation datum, validity end, non-spending WITH PAYLOAD, narrowing, record,
and FC00–FC07, with FC03's custom Boolean dispatch distinguished.

Its executable examples pass. DO gives exactly `(program 1.1.0 (con unit ()))`
on the accepting fixture context and on 40 signers with beneficiary first.
All three DON'T examples—integer TxInfo, integer 13th signer after a match,
and unread declared owner of 27 bytes—stop with
`Evaluation error: Encountered error term`. Raw output and arguments:
`$P/register-examples.json`.

**Not every sentence is true yet.** Required text-only corrections:

1. Replace b.1's literal fresh test “before every head or tail step” with
   safety established by a null check **or an already proved exact length**.
   `nth` projects under earlier arity proofs. Similarly, kind proof can dominate
   a later reused unwrap; it need not be repeated immediately before it.
2. Qualify b.1/b.3's universal constructor-arity/closure assertion. Finite
   consumed bounds require closure tags 0/1, but upper infinity branches do not
   check Extended payload arity or the closure tag (`basic_ctx_decode.ml:636–641`).
   A general program `REQUIRE NOT (Ctx.ValidityEnd <= 9000)` accepts a NegInf
   upper `Constr 0 [I 7]` with closure `Constr 3 []`, also with closure -1.
   The prior compiler gives the same result. Preserve this existing behavior;
   state its exception rather than changing the law to repair prose.
   Evidence: `$P/upper-reuse.json`, `$P/register/results.json`.
3. Qualify b.2/b.5: signatory validation runs **when the program consumes
   Ctx.Signers**, then checks the entire list regardless of a match.
   BoxQuota and BoundUnused accept an integer signatories field they do not
   read (`$P/eager-replay.json`); `basic_general_cps.ml:330–332` explicitly gates
   this decoder on `needs.signers`. Eager checks apply to declared fields of
   the opened datum, not every unused context payload. Align the DON'T lead-in
   with that distinction and the DO lead-in with satisfying the fixture's
   beneficiary/deadline policy, not just having well-formed Data.
4. Replace d's “SPENDING with no CONTEXT clause decodes nothing” with:
   “Purpose-free validators on the pure route decode no context. Structural
   SPENDING validators without CONTEXT keep their older purpose-gated and
   consumed-field decoding, not these general-lowering laws.” Structural
   SPENDING ACCEPT uses `Fragment.with_decoded_context ~purpose:Guard_spending`
   (`adabasic_canonical_cli.ml:1162`); baseline accepts but integer context
   faults. Evidence: `$P/register/structural-results.json`.
5. In c, say the older routes keep eight **where they had that limit**.
   AdaBasic's narrowing and record membership helpers are unbounded
   (`residual_sc_narrowing.ml:1173`, `residual_sc_record.ml:860`,
   `residual_sc_fragment.ml:1167–1177`). Exclusion from these new laws is not
   proof of a count limit. After the static fix, replace the view's misleading
   largest-bound description with its private, nonassignable context-view law.

These are reporting corrections within finding 3's original scope, not a new
request to harmonize an accepted semantic difference.

## Findings and exact remaining changes

- **R2-1, P2 — Source-declared MAX 256 collides with the unbounded view.**
  Apply the private context-view nominal type correction and the two static
  refusal regressions described above. Keep all arbitrary-length runtime checks.
- **R2-2, P2 — Register still overstates the final compiler.** Apply the five
  precise text corrections above. Preserve the accepted compiler behavior and
  the successful DO/DON'T examples.

No remaining change is required for eager datum validation, upper-point reuse,
the second signer-byte unwrap, the two nine-signer expectations, fixture parity,
the measured cost, the route sweep, or shipped-source compile compatibility.

## Older routes that keep the signer limit: information

Confirmed from sources, not changed or independently qualified at runtime here.
This is a list of confirmed callers, not an exhaustive inventory of every older
surface or every possible per-program maximum. Shared
`src/backend/enrolled_sc_fragment.ml:13,25–41` fixes `max_signatories = 8` for
its enrolled signer/count wrappers.

| Language | Confirmed older capped routes and source evidence |
|---|---|
| AdaBasic | Parameterized CONTEXT/structural signer paths (`adabasic_canonical_cli.ml:693,729,802`); older CONTEXT (`basic_context_residual.ml:158`); core/custom Boolean (`basic_core_residual.ml:335,381,539–556`); validity-end signer paths (`basic_validity_end_residual.ml:80,447`); enrolled FC03/FC05/FC06 signer paths (`basic_fc03_residual.ml:325`, `basic_fc05_residual.ml:396,430`, `basic_fc06_residual.ml:246,284`); legacy FC03 leg (`residual_sc_legs.ml:1295`). |
| PasCard | Older script-record signer route (`script_record.ml:228–232`); canonical V2 enrolled signer/count paths (`canonical_v2.ml:793,804,1288,1301,1418,1894`); family residual signer paths (`family_fc_residual.ml:129,144,233,262`); V2 teaching core (`v2_teaching_core.ml:343`). The reference locked route is unbounded. |
| Karda | Older surface enrolled signer paths (`surface.ml:1164,1261,1338,1423,1690,1715,1860`); narrowing (`narrowing_impl.ml:2424,2439`); constructor dispatch (`constr_dispatch.ml:112`); FC03's default enrolled branch (`fc03_live_core.ml:235–237`), distinct from branches with explicit source maxima. |
| CardaLog | Older narrowing (`residual_sc_narrowing.ml:1631,1642`); bounded authorization (`bounded_auth_plan.ml:63`, `bounded_auth_cps.ml:72`); FC03 default eight (`fc03_live_plan.ml:76`, `fc03_live_cps.ml:129`); FC05 claim/cancel and dispatch (`fc05_claim_cps.ml:124`, `fc05_cancel_cps.ml:126`, `fc05_dispatch_cps.ml:1242,1266`); FC06 dispatch (`fc06_dispatch_family.ml:560,591`); enrolled family ports; public FC02 (`cardalog_public_private.ml:253–257`); older surface FC03 (`residual_sc_surface.ml:2021`). |

File basenames in the table are under the language's `src/<language>/` directory,
except the shared backend file. AdaBasic narrowing/record are excluded from the
new general law but are **not** on this confirmed-cap list. Ruling 10 leaves all
these older behaviors for a separate ruling; none causes REVISE here.

## What I did not check

No build freshness qualification beyond the supplied built executables and their
hashes/artifacts; no full AdaBasic/backend suite, Lean proof, whole-tree audit,
all-five-language matrix rerun, ledger realism audit, source-map qualification,
or release qualification. The required AdaBasic/PasCard fixture matrices were
freshly executed; other languages' parity is not newly claimed. No implementation
or benchmark of another signer-loop optimization was attempted. Older-route
caps were traced, not removed or exhaustively exercised. Finite probe sets do
not prove correctness for arbitrary Data, and three manifest exclusions remain
exclusions. No publishing or commit was performed.
