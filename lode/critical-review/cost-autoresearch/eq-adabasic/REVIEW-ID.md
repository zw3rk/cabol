verdict: REVISE
# AdaBasic identical-matrix strictness review
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: Claude Sonnet 5.5

## scope

Reviewed exactly `git diff 75d6b397e..HEAD` on `family/eq-adabasic`: 86718274f (laws), 8eda92fdc (tests), 36ecae7e9 (corrected contexts/assertion). The required locked matrix passes. REVISE concerns new overvalidation of unread datum key hashes, remaining duplicate unwrapping required by the work order, and inaccurate reporting. Older semantic differences are separately submitted for a ruling.

Read the lane order `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq/adabasic-id-order.txt`, the proposal `/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq/adabasic/register-proposal-id.md`, and ruling 5 with `git show integration/residual-closure-staging-20261013:lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`. This is a bounded independent assurance review. No build, dune, lake, commit, push, or fixture edit was performed. Read-only source/test subchecks ran in parallel; all compiler/evaluator evidence used existing executables.

The six changed paths are only `src/adabasic/basic_ctx_decode.ml`, `src/adabasic/basic_general_cps.ml`, and four AdaBasic test/build-description files. `git diff --name-only 75d6b397e..HEAD` shows no PasCard, other-language, shared-backend, lode, example, or corpus change. The only review worktree write is this dossier.

For commands below, these variables denote these exact absolute paths:

```sh
ROOT=/Users/angerman/Projects/zw3rk/cabol-eq-adabasic
SNAP=/Users/angerman/Projects/zw3rk/cabol-cost-harness-snap
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes
EQ=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/eq
BASE=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/bin3
R1="$EQ/adabasic/id/bin-r1"
```

`$P/bin/adabasic` points to `$ROOT/_build/default/src/adabasic/adabasic_main.exe`. New compiler SHA256: `be4082d24eac9981bf4359e9064b944600ffa45594f32b5ddb212701802e3578`; round-1 compiler: `68f18338a245b49361f13d3bcf367d1acffc36afa62fc994dfcbdbae920548da`; reference PasCard: `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867`. The evaluator is the existing Nix-store `pluc` on PATH; matrices record its version and pinned protocol-parameter identity.

`python3 "$P/run_checks.py" integrity` verified all five locked source SHA256s against 75d6b397e and the tool snapshot, byte for byte. AdaBasic: `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`; PasCard: `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`. All five full hash pairs are in [integrity.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/integrity.json). Snapshot manifest sources were used for guard/measure; independent custom probes compiled this worktree's locked sources. No protected source changed.

## acceptance test

`python3 "$P/run_checks.py" matrix` ran the fixed snapshot guard over every AdaBasic manifest case with the new compiler and the supplied round-1 compiler, and freshly generated PasCard's locked matrix. All three commands exited 0; full expanded argv and output are in [matrix-new.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/matrix-new.log), [matrix-r1.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/matrix-r1.log), and [matrix-pas.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/matrix-pas.log).

The locked invocation, selected within that batch, is:

```sh
python3 "$SNAP/scripts/cost/guard.py" matrix --bindir "$P/bin" --case locked-fc01-adabasic --out "$P/matrix-new.json"
python3 "$SNAP/scripts/cost/guard.py" matrix --bindir "$BASE" --case locked-fc01-pascard --out "$P/matrix-pas.json"
python3 "$P/compare_results.py" compare
```

The first displayed command is the locked selection of the actual all-case command, whose exact argv is logged. The comparator checks the union of names and both verdict and rejection kind; it does not equate errors with rejections. Exact output:

```text
acceptance: 118 rows; {'accept': 48, 'reject': 70} ; 0 differences; fresh PasCard vs supplied target: True
never-looser: 1613 rows; 28 changed; {"(('reject', 'evaluator'), ('reject', 'check'))": 27, "(('accept', None), ('reject', 'check'))": 1}
```

All 70 new locked rejections have `reject_kind=check`; none has `evaluator`. [acceptance-differences.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/acceptance-differences.json) is `[]`. Fresh PasCard also equals the supplied `target-pascard-matrix.json`, case `locked-fc01-pascard`.

Both explicit `guard.py matrix` commands with `--depth 9`, their respective bindirs/case IDs, and `--out "$P/matrix-ada-depth9.json"` / `matrix-pas-depth9.json` exited 0. Each still has 118 rows, 48 accept/70 reject; name/verdict/kind differences: 0. Depth 9 adds no contexts to this fixture.

## the laws value by value (PasCard, AdaBasic, same or different)

All file references here are worktree source lines. PasCard schema comes from `src/pascard/lib/PlutusV3.pasunit:2` onward, and declared datum scalar resolution from `src/pascard/ep_check.ml:197` and `ep_types.ml:30`. AdaBasic's new checks dispatch on `Core` field types and `Plutus_v3` positions/tags, without fixture names, beneficiary bytes, or deadline constants.

| Value | PasCard | AdaBasic | Same or different |
|---|---|---|---|
| Data kind / record count | `ep_decode.ml:203,210,237`: kind before unwrap, null before list tail, exact arity before projection. | `basic_ctx_decode.ml:41,55,126`: `when_data_kind`, `with_unwrapped`, `exact`. | Same total failure behavior for decoded shapes. Later projections rely on the proven length; a null test is not repeated before every projection. |
| ScriptContext | `ep_decode.ml:286`: Constr, declared tag 0, exactly 3. | `basic_ctx_decode.ml:201`: Constr, tag 0, exactly 3. | Same. Redeemer opaque unless program reads its constructor tag. |
| TxInfo | `ep_decode.ml:294`; `ep_lower.ml:232`: Constr, tag 0, exactly 16. | `basic_ctx_decode.ml:176`: same. | Same envelope. The other 14 payload fields are unchecked on the fixture; this is genuinely also PasCard's behavior. |
| ValidityRange | `ep_decode.ml:425`: Constr 0, exactly 2, project lower only. | `basic_ctx_decode.ml:368`: same. | Same for fixture. Upper bound, including a malformed upper value, is ignored. General programs reading validity end call `with_validity_upper` at `basic_general_cps.ml:342`; 'upper never checked' is not a universal law. |
| Lower Bound | `ep_decode.ml:429`: Constr 0, exactly 2. | `basic_ctx_decode.ml:336`: same. | Same shape checks. |
| Extended lower / finite time | `ep_decode.ml:437`: finite Constr 1, exactly 1 integer; infinite/unknown reject. | `basic_ctx_decode.ml:355`: same. | Same. Open finite becomes t+1, closed finite t. |
| Closure | `ep_decode.ml:460`: Constr kind, zero fields, compare only tag 1. | `basic_ctx_decode.ml:345,446`: Constr kind, zero fields, tags only 0/1. | Older difference. PasCard actually accepts tested tags -1/3; AdaBasic rejects. Runtime rejects 2/9 in both despite PasCard source's broader apparent dispatch; cause not established. |
| Signatory list / elements | `ep_decode.ml:279,365`: List kind, entire list walked, every element bytes28 even after match, no cap. | `basic_ctx_decode.ml:254`: List kind, entire list walked, every element bytes28; MAX 8 at 289–298. | Same up to 8. Older cap differs at 9 and beyond. New kind/length checks do not introduce or relocate the cap. |
| Spending ScriptInfo | `ep_decode.ml:299`; `ep_lower.ml:258`: Constr 1, exactly 2. | `basic_ctx_decode.ml:227`: same then spent-ref guard. | Same fixture; see no-datum program difference below. |
| TxOutRef | `ep_decode.ml:305`; `ep_lower.ml:294`: Constr 0, exactly 2, bytes ID, integer index. | `basic_spent_ref.ml:90`: same kind/tag/count. | Same fixture. ID length and index sign unrestricted in both; empty ID, long ID, negative index remain accepted. AdaBasic ABA-40 additionally applies without a datum cast; PasCard's named cast alone skips record payload validation. |
| Maybe wrapper | `ep_decode.ml:330`: Just 0/exactly 1; Nothing 1/exactly 0 then reject. | `basic_ctx_decode.ml:697`: Just 0/exactly 1; Nothing rejects immediately. | Same verdict/kind when datum required. AdaBasic does not prove Nothing's zero arity before its unconditional rejection; do not describe that branch as performing the same checks. |
| Datum record | `ep_decode.ml:361`; `ep_lower.ml:281`: declared tag/count. | `basic_ctx_decode.ml:715`: tag 0 and declared field count. | Same for admitted corresponding records tested. |
| Datum fields | `ep_lower.ml:88,116`: check int or bytes28 when field is read by policy. | `basic_ctx_decode.ml:766`: eagerly unwrap/check **every declared field**, including unread ones. | Different beyond fixture: unread wrong kinds already differed; unread PKH 27/29-byte rejection is new. |
| Primitive datum types | PasCard's policy field vocabulary admits PaymentKeyHash/PosixTime/subranges (`ep_check.ml:197`); internal TxOutRef uses Bytes/Integer. | `basic_ctx_decode.ml:771`: Integer/PosixTime/Lovelace integer; PaymentKeyHash bytes28; ByteString/TxId bytes kind only. | AdaBasic type rules verified separately. No unsupported PasCard primitive datum program was counted as an equal verdict. |
| Other purpose / ANY | Named Minting cast checks policy Bytes (`ep_lower.ml:331`, `PlutusV3.pasunit:48`). | General `with_context` checks named tag/arity, not nonspending payload (`basic_ctx_decode.ml:152,239`). ANY skips purpose check at 219. | Older Minting discrepancy, reported for ruling. New total helpers also run on ANY/named general fallback; proposal's affected scope is too narrow. |

The context, transaction, and spending ScriptInfo are now each unwrapped once by the general boundary, with their field lists passed to readers (`basic_general_cps.ml:321,333,340`). This claim is narrower than 'one walk and one unwrap of every decoded value'; the latter remains false.

## probes beyond the 118 rows

Independent commands:

```sh
python3 "$P/probe_values.py" fixtures
python3 "$P/probe_values.py" general
python3 "$P/extra_probes.py" extras
```

Each source is compiled by the actual CLI and each exact Data argument evaluated by `pluc` through the fixed snapshot evaluator. Compiler subprocesses have a 180-second bound; individual evaluations have its timeout. Results contain no experiment errors.

- 289 independently constructed fixture contexts, run through new AdaBasic, PasCard, and round 1: **10 differences** (2 closure tags, 8 long-list cases).
- 158 contexts on six new pairs of general-route programs: **24 differences**, catalogued below.
- 16 ledger-shaped signatory contexts, including unique sorted hashes, a 32-byte spent reference present in inputs with matching inline datum, and a closed/open finite interval: **8 differences**, all older MAX 8.
- 25 AdaBasic-only declared primitive-type contexts: bytes lengths unrestricted for ByteString/TxId; all wrong kinds reject explicitly; negative integer Lovelace also reaches the program. No equivalent PasCard policy datum vocabulary was assumed.

Fixture probes cover all 36 combinations of lower/upper extended kinds (negative infinity, finite, positive infinity) and both closures; malformed kind/tag/count at range, both bounds, extended points, closure and finite time; signatory counts 0,1,3,8,9,10,16,100; malformed elements at front/middle/end, including lengths 27 and 29; each fixture datum field of wrong kind, key lengths 0,1,27,28,29,32,40, and a bytes deadline at each tested length; extra/missing fields at every record level including upper; list where Constr belongs, Constr where List belongs; reference IDs of lengths 0,1,31,32,33,40 with indices -1,0,1,2^80; all other purpose tags; and unread transaction payloads set to integer.

Full exact contexts and outcomes: [fixture-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/fixture-probes.json), [general-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/general-probes.json), [ledger-probes.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/ledger-probes.json), [extra-types.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/extra-types.json). Every discrepancy has a separate full `--arg` file, catalogued below. This avoids requiring reconstruction from a mutation path. No difference is omitted.

The author's 4,668-row set is a different finite set (6 ranges × 4 signatory sets × 2 references, with mutations). Independently repeated its unchanged generator using new AdaBasic and baseline PasCard, with a 1,200-second overall timeout:

```sh
timeout 1200 python3 "$EQ/adabasic/id/wide.py" "$P" "$P/bin" "$BASE" independently-repeated
```

Exact output: `independently-repeated rows 4668 differing 0`; exit 0. [wide-independently-repeated.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/wide-independently-repeated.json) records `{"n":4668,"diff":[]}`. The broader equality claim is true **of this set**, not of every well-formed signatory list or every program.

### exact discrepancy catalog

`accept` means unit success; `check` means the script's error term; `fault` means a builtin/evaluator rejection. Each context link is the exact whole applied Data constant. Rows are independently generated probes, so some contexts are intentionally repeated across programs or ledger/reference shapes.

**fixture (10 differences)**

| Context/program | New AdaBasic | PasCard | Round 1 | Exact context |
|---|---|---|---|---|
| `lower.closure.tag-1` | check | accept | check | [arg 1](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/01.arg) |
| `lower.closure.tag3` | check | accept | check | [arg 2](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/02.arg) |
| `signers.length9` | check | accept | check | [arg 3](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/03.arg) |
| `signers.length9.beneficiary-last` | check | accept | check | [arg 4](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/04.arg) |
| `signers.length10` | check | accept | check | [arg 5](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/05.arg) |
| `signers.length10.beneficiary-last` | check | accept | check | [arg 6](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/06.arg) |
| `signers.length16` | check | accept | check | [arg 7](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/07.arg) |
| `signers.length16.beneficiary-last` | check | accept | check | [arg 8](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/08.arg) |
| `signers.length100` | check | accept | check | [arg 9](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/09.arg) |
| `signers.length100.beneficiary-last` | check | accept | check | [arg 10](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/fixture/10.arg) |

**general (24 differences)**

| Context/program | New AdaBasic | PasCard | Round 1 | Exact context |
|---|---|---|---|---|
| `BoxQuota.datum.owner.I 1` | check | accept | fault | [arg 1](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/01.arg) |
| `BoxQuota.datum.owner.B #787878787878787878787878787878787878787878787878787878` | check | accept | accept | [arg 2](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/02.arg) |
| `BoxQuota.datum.owner.B #7878787878787878787878787878787878787878787878787878787878` | check | accept | accept | [arg 3](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/03.arg) |
| `BoxQuota.datum.owner.List []` | check | accept | fault | [arg 4](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/04.arg) |
| `BoxQuota.datum.owner.Constr 0 []` | check | accept | fault | [arg 5](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/05.arg) |
| `BoundUnused.datum.owner.I 1` | check | accept | fault | [arg 6](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/06.arg) |
| `BoundUnused.datum.owner.B #787878787878787878787878787878787878787878787878787878` | check | accept | accept | [arg 7](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/07.arg) |
| `BoundUnused.datum.owner.B #7878787878787878787878787878787878787878787878787878787878` | check | accept | accept | [arg 8](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/08.arg) |
| `BoundUnused.datum.owner.List []` | check | accept | fault | [arg 9](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/09.arg) |
| `BoundUnused.datum.owner.Constr 0 []` | check | accept | fault | [arg 10](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/10.arg) |
| `BoundUnused.datum.quota.B #787878787878787878787878787878787878787878787878787878` | check | accept | fault | [arg 11](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/11.arg) |
| `BoundUnused.datum.quota.B #78787878787878787878787878787878787878787878787878787878` | check | accept | fault | [arg 12](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/12.arg) |
| `BoundUnused.datum.quota.B #7878787878787878787878787878787878787878787878787878787878` | check | accept | fault | [arg 13](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/13.arg) |
| `BoundUnused.datum.quota.List []` | check | accept | fault | [arg 14](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/14.arg) |
| `BoundUnused.datum.quota.Constr 0 []` | check | accept | fault | [arg 15](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/15.arg) |
| `Minimal.wrong.[2, 0].I 7` | check | accept | check | [arg 16](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/16.arg) |
| `Minimal.wrong.[2, 0].List []` | check | accept | check | [arg 17](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/17.arg) |
| `Minimal.wrong.[2, 0].Constr 0 []` | check | accept | check | [arg 18](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/18.arg) |
| `TimeOnly.wrong.[2, 0].I 7` | check | accept | check | [arg 19](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/19.arg) |
| `TimeOnly.wrong.[2, 0].List []` | check | accept | check | [arg 20](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/20.arg) |
| `TimeOnly.wrong.[2, 0].Constr 0 []` | check | accept | check | [arg 21](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/21.arg) |
| `MintMinimal.wrong.[2, 0].I 7` | accept | check | accept | [arg 22](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/22.arg) |
| `MintMinimal.wrong.[2, 0].List []` | accept | check | accept | [arg 23](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/23.arg) |
| `MintMinimal.wrong.[2, 0].Constr 0 []` | accept | check | accept | [arg 24](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/general/24.arg) |

**ledger (8 differences)**

| Context/program | New AdaBasic | PasCard | Round 1 | Exact context |
|---|---|---|---|---|
| `ledger-signers.9.first` | check | accept | check | [arg 1](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/01.arg) |
| `ledger-signers.9.last` | check | accept | check | [arg 2](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/02.arg) |
| `ledger-signers.10.first` | check | accept | check | [arg 3](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/03.arg) |
| `ledger-signers.10.last` | check | accept | check | [arg 4](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/04.arg) |
| `ledger-signers.16.first` | check | accept | check | [arg 5](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/05.arg) |
| `ledger-signers.16.last` | check | accept | check | [arg 6](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/06.arg) |
| `ledger-signers.100.first` | check | accept | check | [arg 7](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/07.arg) |
| `ledger-signers.100.last` | check | accept | check | [arg 8](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/difference-contexts/ledger/08.arg) |


## generality

All six paired artifacts have the new `ep_pure_kind_ok_*` binders, exclusive to `Basic_ctx_decode.when_data_kind`. Their normal scalar comparisons/initialized datum casts reach the general route, rather than an older recognizer (`basic_core_residual.ml:210,244`; `basic_general_cps.ml:215`). Programs and generated artifacts are in `$P`.

| Program | Different declaration / reads | Required checks and observed behavior |
|---|---|---|
| BoxQuota | Module record `owner: PaymentKeyHash`, `quota: Integer`; requires quota >= 1. PasCard uses PosixTime for the same integer Data scalar because bare Integer is outside its policy declaration vocabulary. | Record envelope and read quota must check. Signers/range are unread and ignored by both. AdaBasic additionally validates unread owner, newly rejecting 27/29 bytes that old AdaBasic and PasCard accept. |
| Meter | Different record `amount: PosixTime`, `limit: PosixTime`; reads both in amount <= limit. | Envelope and both integer fields check. All tested corresponding malformed fields reject by check in both; unread range/signers ignored. |
| BoundUnused | Box record bound to `B`, then ACCEPT without reading B's fields. | Both check cast envelope and record arity. PasCard skips every field kind/length; AdaBasic eagerly checks all, including new owner length. A binding alone does not make PasCard carry all field checks. |
| Minimal | Spending context, ACCEPT, no datum cast. | Both pin context/TxInfo/purpose envelopes and ignore range/signers/Maybe. AdaBasic additionally enforces ABA-40; PasCard accepts three malformed references tested. |
| TimeOnly | Spending, reads only validity lower, no datum cast. | Both explicitly reject malformed consumed lower shapes; both ignore signers/datum. Same older ABA-40 difference without datum cast. |
| MintMinimal | Minting plus a lower-bound predicate, to force general fallback. | Both check context/TxInfo/validity/purpose envelopes. PasCard checks unused policy bytes; AdaBasic accepts integer/list/Constr policy payloads. Older difference. |

Thus the changes are type-directed and general, but the proposal's assertion 'PasCard's laws, applied to the values the program reads' is not true for all datum declarations. Source declaration, binding, and runtime policy read are distinct. Full source pairs are `BoxQuota.*`, `Meter.*`, `BoundUnused.*`, `Minimal.*`, `TimeOnly.*`, `MintMinimal.*`; new modules are sibling `*Types.abas` files, with no worktree fixture/name special case.

## never-looser comparison

The guard compared **1,613 runtime rows across 11 covered cases**, plus **3 explicitly excluded manifest cases**. Changed rows: 28, all on locked-fc01-adabasic. Exactly 27 builtin faults become explicit checks; one lower-closure extra-field acceptance becomes an explicit check. No reject becomes accept. All **15 named accepting contexts** remain accept. [changed-rows.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/changed-rows.json) lists every changed row; [case-summary.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/case-summary.json) records the complete manifest coverage.

| Case | Runtime rows | Changed | Generated UPLC |
|---|---:|---:|---|
| fc00-adabasic-port | 92 | 0 | byte-identical |
| fc01-adabasic-claim | 202 | 0 | byte-identical |
| fc01-adabasic-port | 202 | 0 | byte-identical |
| fc01-adabasic-refund | 95 | 0 | byte-identical |
| fc02-adabasic-port | 103 | 0 | byte-identical |
| fc03-adabasic-port | 97 | 0 | byte-identical; custom Boolean CPS, not shared Fragment |
| fc04-adabasic-port | 140 | 0 | byte-identical |
| fc05-adabasic-port | 247 | 0 | byte-identical |
| fc06-adabasic-port | 215 | 0 | byte-identical |
| fc07-adabasic-port | 102 | 0 | byte-identical |
| locked-fc01-adabasic | 118 | 28 | changed; general route |
| fc05-adabasic-cancel, fc05-adabasic-claim, fc06-adabasic-refund | excluded | — | separately compiled unapplied artifacts byte-identical |

`python3 "$P/tests-audit/family_bytes.py"` independently compiled all 13 family sources with old/new compilers, without `--params`; all 13 equal byte for byte ([tests-audit/family-byte-identity.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/tests-audit/family-byte-identity.json)). The three excluded rows are not proof of fully applied validator behavior. None of the family cases uses the changed general boundary.

`python3 "$ROOT/scripts/test/family/route_sweep.py" --langs adabasic --out "$P/sweep-id.jsonl"` exited 0 with exact output:

```text
sweep: 155 rows  HOLD 155  IMPROVE 0  REGRESS 0
  adabasic  HOLD 155  IMPROVE   0  REGRESS   0
```

## well-formed contexts

The author's positive suite passes. Independent cases confirm closed lower at deadline, open lower one unit earlier, finite upper open/closed and either infinity upper, one/several signers, beneficiary first/last at 8, and 32-byte references at index 0 reach unit success. Empty/long reference IDs and negative/very large indices still reach unit success in both where policy allows them. These last values establish reference-compatible permissiveness, not ledger validity.

Well-formed empty/unsigned signatory lists and finite lower before deadline reach explicit contract rejection; changing closures from closed to open produces the expected t versus t+1 behavior. Infinite lower bounds reject as the reference predicate requires. Upper malformed shapes are ignored by the fixture in both, because neither reads them; this does not establish full ledger validation.

Ledger-shaped unique-hash lists of lengths 9,10,16,100 are rejected by new, round-1, and pre-strictness AdaBasic while PasCard accepts. At 8, both beneficiary-first and beneficiary-last contexts accept in all four compilers. This is an older language limit, **not introduced or moved by this diff**. It needs a ruling and is not itself a reason for REVISE.

No new well-formed context rejection was demonstrated. Newly rejected unread 27/29-byte datum PaymentKeyHash values are malformed relative to their declaration, but violate the requested 'no more than PasCard' comparison for those programs; do not describe them as ledger-shaped successes or as fixture exceptions.

## tests and pins

Direct built executable commands, with `OUNIT_RUNNER=sequential`, timeout 240, and output/cache files outside the worktree:

```sh
OUNIT_RUNNER=sequential timeout 240 "$ROOT/_build/default/test/adabasic/test_eq_total_decode.exe"
OUNIT_RUNNER=sequential timeout 240 "$ROOT/_build/default/test/adabasic/test_ep_m2_general.exe"
OUNIT_RUNNER=sequential timeout 240 "$ROOT/_build/default/test/adabasic/test_ep_m3_modules.exe"
```

All pass. OUnit logs in `$P/tests-audit` record `Ran: 3 tests in: 0.14 seconds.`, `Ran: 13 tests in: 0.46 seconds.`, and `Ran: 7 tests in: 0.18 seconds.`, each `Errors: 0.` / `Failures: 0.`. These are existing built suites; no test build was run.

Every changed assertion/context was judged separately:

| Change | Classification and judgment |
|---|---|
| M2 `beneficiary = "ben"` → 28-byte `b` hash (`test_ep_m2_general.ml:155`) | Corrected malformed test data against declared PaymentKeyHash. Existing accept/reject and parity assertions unchanged. Legitimate consequence of the new rule. |
| M3 same correction (`test_ep_m3_modules.ml:69`) | Same legitimate context-only correction; assertions unchanged. |
| M2 short signer after beneficiary removed from parity list, replaced by fixture-reject + older-port-unit-accept (`test_ep_m2_general.ml:540`) | A reversed parity assertion, judged individually: justified by the ruling's bytes28 rule, not a weakening. Old parity is now wrong because the fixture validates the entire list and old port still does not. Both obligations are explicitly asserted. It should additionally pin check kind; the new EQ suite and independent probes already establish it. |
| New EQ malformed suite (`test_eq_total_decode.ml:86,126`) | Actual compiler + value evaluator; distinguishes explicit error from fault. Integer root/TxInfo and short-list contexts fail on previous compiler because it faults. |
| New second-program suite (`test_eq_total_decode.ml:145`) | Actual validity-only general program; checks consumed shapes, affirmatively accepts malformed unread values. Integer root distinguishes old fault from new check. |
| New fixture-vs-PasCard positive/negative suite (`test_eq_total_decode.ml:190`) | Value-level verdict/kind parity, not textual or cost-only evidence. Closure with extra field distinguishes old acceptance from new check. |
| Individual x27 signer/datum cases (`test_eq_total_decode.ml:111,119`) | Alone they do not discriminate the length check: without a matching beneficiary old policy already rejects. Whole suite discriminates other changes; M2 after-match signer pins the signer length change. Add a matching short beneficiary/signer case to pin datum length itself, rather than claiming these two rows prove it. |
| Numeric/byte-generation pins | None changed in this diff. No ceiling was raised, byte pin replaced, or timeout/rejection assertion weakened. |

Own old/new probes ([tests-audit/discrimination-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/tests-audit/discrimination-results.json)) show fixture and second integer root fault→check, closure-with-field accept→check, beneficiary followed by x27 signer accept→check, and matching short datum/signer accept→check. Tests remain truthful about the old port in the new explanatory block; older comments at M2 474–477 and 527 still incorrectly say there is only one difference.

## cost

`python3 "$P/run_checks.py" cost` executed fixed `measure.py --bindir <new/r1/base/PasCard> --case <locked case> --out <cost JSON>` four times; every command exited 0. Exact argv/table output: [cost-new.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/cost-new.log), [cost-r1.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/cost-r1.log), [cost-base.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/cost-base.log), [cost-pas.log](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/cost-pas.log).

| Compiler | CPU | Memory | Witness bytes | Fee score (lovelace) |
|---|---:|---:|---:|---:|
| Before this diff: round 1 | 35,854,574 | 137,545 | 1,240 | 65,081.4612854 |
| After: current worktree | 55,101,632 | 219,693 | 1,931 | 101,613.1137672 |
| PasCard reference | 55,800,042 | 222,339 | 2,033 | 106,304.1433282 |
| Historical before all strictness: bin3 AdaBasic | 30,938,223 | 117,689 | 1,074 | 56,277.3011783 |

The author's integer-rounded figures reproduce. Round 1 is the correct before-this-diff baseline, not bin3. These are on-chain evaluator units and the pinned fee score; no compiler latency inference is made. Unchanged family UPLC means no changed family artifact needs a new cost comparison under the same evaluator/context/parameters.

Two concrete redundant unwrappings remain:

1. `basic_ctx_decode.ml:303` unwraps every signatory to bytes for validation but passes the original Data list to the body (`:329`). Membership unwraps the same elements again (`basic_pure_cps.ml:218`). Whole-list validation cannot be replaced with early-exit membership, since an invalid trailing signer must still reject.
2. Upper finite `Extended` unwraps at `basic_ctx_decode.ml:499`, then `with_finite` at `:528` unwraps that same value again at `:356`.

Both existed before this diff. The change correctly removes repeated outer context/TxInfo/ScriptInfo unwrapping, but it does not satisfy the work order's explicit 'no value unwrapped twice' requirement. Reuse checked values/fields. This is a concrete structural defect against that order, not an unmeasured claim about CPU savings. Repeated `exact`/`nth` list projections or possible traversal fusion are INFO until measured; no savings are asserted here.

## findings with severity and exact required changes

1. **P1 — New extra rejection on unread declared datum key hashes.** `basic_ctx_decode.ml:794` applies the new length check to all fields produced by `bind_datum_fields`, even when policy never reads them. BoxQuota and BoundUnused, unread owner x27/x29: old AdaBasic **accept**, PasCard **accept**, new AdaBasic **reject/check**. Exact contexts are in the catalog. The order explicitly says 'check no more and no less than PasCard' for every program on the fixture's route. **Required:** make newly introduced datum length validation follow the corresponding PasCard field-read policy; preserve full signatory validation and length checks for datum fields actually decoded/read by policy. Add value-level BoxQuota and BoundUnused old/reference-compatible regressions, plus a matching malformed key used by policy that still rejects by check. Do not silently remove older wrong-kind or ABA-40 behavior while making this fix; those are ruling items below. If eager checking of unused types is desired, it requires a new user ruling before claiming reference parity.

2. **P2 — Duplicate unwrapping remains despite the explicit lane cost requirement.** Sites and reason are in the cost section. **Required:** carry checked signer bytes into membership (or fuse its work while retaining full-list validation), and reuse the upper Extended tag/fields in the finite branch instead of unwrapping it again. Keep the 118-row matrix, trailing malformed signer rejection, and finite/open/closed behavior unchanged; measure the integrated fixture once afterward. Do not invent a performance improvement before measuring it.

3. **P2 — Register proposal overclaims parity and omits live excluded routes.** Proposal lines 16–28,30–38 are not all true. **Required:** distinguish fixture equality from general-program equality; describe actual eager/read-triggered checks after the fix; qualify upper-unchecked to programs that do not read it; disclose older closure, unused-kind and no-datum ABA-40 differences as well as the cap; describe helpers' ANY/other-purpose reach without claiming full payload strictness; name parameterized CONTEXT, custom Boolean, value, continuation-datum, validity-end, and nonspending WITH PAYLOAD routes as lacking these laws. Correct 'FC00 to FC07 compile [in shared Fragment]': FC03 uses custom Boolean CPS. State that ABA-40 is a spending rule, rather than saying nonspending routes keep it. Do not extend any excluded route merely to fix this report.

4. **P3 — Stale parity comments and a nondiscriminating datum-length row.** **Required:** update `test_ep_m2_general.ml:474` and `:527` to acknowledge both committed fixture-vs-old-port differences. Add the matching malformed datum key regression described in finding 1 (or replace a redundant x27-only row with it). Preserve the legitimate context corrections and reversed short-signer expectation. No pin update is required by this diff.

Register execution itself passed. `python3 "$P/tests-audit/audit_examples.py"` ran DO and all four DON'T examples. DO output was exactly:

```text
(program 1.1.0 (con unit ()))
({cpu: 55101632 | mem: 219693})
```

Each DON'T (27-byte datum beneficiary, integer signer, integer TxInfo, closure with a field) had `reject_kind=check` and stderr containing `Evaluation error: Encountered error term`. Full raw stdout/stderr and exact contexts: [tests-audit/examples-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/tests-audit/examples-results.json). The last proposal sentence 'a 27-byte key hash was accepted' needs its matching-signer/policy context qualified: a mismatched 27-byte beneficiary was already rejected by the old policy.

The excluded-surface probe list is broader than the proposal. Custom Boolean, continuation datum, value predicates and validity-end programs produced builtin faults on consumed malformed values ([tests-audit/examples-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/tests-audit/examples-results.json)). All five nonspending WITH PAYLOAD programs faulted on integer ScriptContext ([tests-audit/excluded-payload-results.json](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/adabasic-id-probes/tests-audit/excluded-payload-results.json)). Dispatch is `adabasic_canonical_cli.ml:1666` (parameters), `:1731` (core), `:1743,:1755,:1770` (value/datum/end), `:1784` onward (other purposes); direct CPS emitters bypass `Basic_ctx_decode`. Narrowing (`residual_sc_narrowing.ml`) and PURPOSE SPENDING record (`residual_sc_record.ml`) remain unchanged with ABA-40 only. Pure no-purpose programs do not decode context; retired PROGRAM/library legs are not asserted to be a live canonical CLI surface.

## points for a ruling

These older semantic differences do **not by themselves cause REVISE**. Their exact contexts and classifications are recorded so the user can select behavior without an author silently changing the public contract.

1. **LD-A3 MAX 8.** Cap is `basic_ctx_decode.ml:296` (`8 < bumped`) before entering body; line 291 emits explicit error. It already exists in 75d6b397e and both round-1/bin3 executables. With 8 signers, beneficiary first or last, AdaBasic and PasCard accept. With 9,10,16,100 unique ledger-shaped signers, AdaBasic new/r1/bin3 reject by check while PasCard accepts. Validation runs before membership, so moving beneficiary to the front cannot bypass the cap. This diff adds kind/length guards around the same loop, but neither introduces nor moves the limit. Ruling needed whether to retain LD-A3 or remove it for general PasCard equivalence.

2. **Unknown closure tags.** Old/new AdaBasic accept only 0/1; concrete PasCard accepts -1 and 3 (zero fields, finite lower). Those malformed closures cannot be ledger Bool values. PasCard source `ep_decode.ml:466` says any nonclosed tag yields t+1, conflicting with the stated 'every record tag' rule. Author should not silently loosen AdaBasic on malformed Bool tags or change the reference. Decide strict Bool tags versus literal reference acceptance. PasCard tags 2/9 empirically reject in this fixture; their source/runtime explanation remains unverified.

3. **Older eager checks on unread datum kinds / unused binding.** BoxQuota unread owner integer/list/Constr, and BoundUnused unread owner/quota wrong kind: old AdaBasic faulted, new AdaBasic explicitly rejects, PasCard accepts. Totalization preserves the older rejection but does not create PasCard's read-triggered behavior. Decide whether the declared-boundary wording requires eager field checks or reference equivalence requires lazy checks. This is separate from finding 1's new unread length restriction; the latter can be repaired without changing the older wrong-kind verdicts.

4. **ABA-40 versus a PasCard spending cast without datum.** Minimal/TimeOnly malformed references are explicitly rejected by AdaBasic old/new but accepted by PasCard. PasCard checks TxOutRef when the datum-opening stage requests its record checks (`ep_lower.ml:294`), not merely at a named SpendingScript cast (`ep_schema.ml:177`, `ep_lower.ml:331`). ABA-40 was separately accepted before this diff and mandates the stronger boundary. Decide whether this remains a named exception or reference behavior/law changes.

5. **General named Minting payload.** AdaBasic MintMinimal old/new accepts malformed policy integer/list/Constr; PasCard explicitly rejects. The helpers now also totalize general named-purpose envelopes, but the lane order specifically requires SPENDING and reserves other surfaces. Decide whether extending payload laws to nonspending general programs belongs to a subsequent task. Do not claim all general purposes already match.

## what you did not check

No clean rebuild or broad Dune/backend test suite; the instruction expressly forbids builds. Existing built EQ/M2/M3 suites and independent CLI probes are the evidence. Compiler source-to-binary reproduction was not re-established by rebuilding the supplied old/reference executables. No Lean/proof campaign, deployment, O-level/default migration, source-map fidelity qualification, live-ledger transaction submission, or optimization cost split was performed.

The 4,668-row repetition reuses the author's context generator and is labeled as such; the 289/158/16/25-row probes were independently written. Finite tests cannot prove universal equivalence. PasCard's differing runtime outcomes for some unknown closure tags were repeated, but their cause was not diagnosed. PasCard primitive policy datum types absent from its admitted surface were not forced through a synthetic substitute. Excluded older surfaces were sampled at value level and read for dispatch; they were not upgraded or exhaustively qualified.
