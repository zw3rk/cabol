verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Independent review, round 1, 2026-10-15. Reviewer identity assigned by the user
on 2026-10-13; author: grok-4.7. Scope: exactly
`git diff f29679a4a..9429192fc` on `family/guard-flags`, including the eight
commits specified in the request. Read the work order first, then rulings
17–20 in `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`, the changed
lowerers, policy/CLI seams, parsers, route selectors, tests, guard harness,
USAGE, and author evidence. No implementation edits, builds, dune, lake, or
commits were made.

Probe directory P:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/guard-flags-probes/`.
Author evidence directory A:
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/guard-flags/`.
Used the supplied frozen new binaries in `takeover/bin-guard-flags/`, base
binaries in `A/bin-base/`, and only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`.
`P/provenance.json` records compiler SHA-256 values. Compiles and evaluations
were bounded subprocesses. Evidence below refers to actual compiler output
evaluated with actual Data arguments, not reconstructed output.

F1 — High: Karda drops a kind check on a datum field that is never decoded.
`src/karda/locked_emit.ml:986` and `src/karda/locked_emit.ml:989` drop
`Shape_int` checks on user records when fault-guards is off. The `proven`
continuation for this shape contains no `unIData`; it only continues the
record walk. A later read is neither immediate nor guaranteed.

Probe: `P/karda-unused-deadline.karda` copies the locked fixture and removes
only the time REQUIRE. It still casts the complete VestingDatum and checks
the beneficiary's signature. With the deadline replaced by bytes, both
the supplied base and new checked builds reject/check, while
`--unchecked=fault-guards` accepts. The valid signature makes this an
accepting path on which no deadline decoder runs. The same reject-to-accept
change occurs at every `-O LEVEL`, 0 through 3. Evidence:
`P/findings-reproduced.json` entry F1, `P/F1.context.txt`,
`P/karda-unused-deadline-levels.json`, and the recorded compile commands.
The base and new checked UPLC are byte-identical for this sample.

Required change: keep these scalar kind checks unless a matching failing
builtin executes on every continuation path. Do not classify a possible
later read as a fault guard. Add evaluator regressions for an unused field
and a field read on only some accepting paths.

F2 — High: CardaLog fault-guards changes clause selection into a terminal fault.
`src/cardalog/locked_lower_common.ml:340`, scalar decoding at
`src/cardalog/locked_lower_common.ml:569`, and constructor classification at
`src/cardalog/locked_lower_common.ml:610` remove kind tests whose failure
returns Bool false. False can select another clause; a builtin fault cannot.
An immediate unwrap does not make such a test a fault guard.

Probe: `P/cardalog-clause-selection.clog` has the fixture's datum-dependent
claim and an alternative that checks the validity start without consuming
the datum. Its ordering makes the datum-dependent arm execute first under
the existing entry assembly. A bytes deadline, integer datum, or integer
Maybe wrapper accepts in the checked build through the alternative, but
rejects/evaluator with fault-guards off and with all classes off. The
supplied base also accepts, and its UPLC is byte-identical to new checked
UPLC. Evidence: `P/cardalog-clause-selection.json`, F2 in
`P/findings-reproduced.json`, and `P/F2.context.txt`.

Required change: preserve kind and shape tests wherever failure can select
another clause or alternative. Carry that failure behavior into the guard
classification; `~fault:true` and an immediate unwrap alone are insufficient.
Add two-clause evaluator regressions for wrong-kind datum, Maybe, and scalar
inputs with each class off and all classes off. Keep the existing clause
order; this finding requires no change to its historical assembly.

F3 — High: ledger-context also disables purpose in PasCard and AdaBasic.
`src/pascard/ep_decode.ml:331` ignores the ScriptInfo tag whenever ledger is
off, even when purpose is on. `src/adabasic/basic_ctx_decode.ml:249` takes
`project_context_unchecked`, which also projects ScriptInfo without checking
the named purpose.

Probe: change only the accepting fixture context's ScriptInfo tag from 1
to 2, retaining its two spending payload fields. Base checked rejects in
all five languages. With only `--unchecked=ledger-context`, PasCard and
AdaBasic accept; CABOL, Karda, and CardaLog reject. Tags 0, 3, 4, 5, and 99
show the same leakage in the two affected languages. With purpose off,
the tag-2 spending-payload probe accepts in all five, as intended. Evidence:
`P/core-results.json` rows `scriptinfo_retag_*`, F3-pascard/F3-adabasic in
`P/findings-reproduced.json`, and their saved context arguments.

Required change: make the ScriptInfo purpose tag test conditional only on
the purpose class. Keep it in both ledger-on and ledger-off paths. Add
regressions for ledger-only suppression with a wrong tag and a readable
payload; a one-field rewarding payload alone masks this defect.

F4 — High: Karda removes a user's REQUIRE by matching its message text.
`src/karda/locked_emit.ml:100` recognizes purpose checks by their diagnostic
string, and `src/karda/locked_emit.ml:1675` skips any CRequire with that
string when purpose is off, including a user statement.

Probe: `P/karda-user-require.karda` contains the user statement
`require["Not a spending script";0b];` in claimLogic. The valid spending
context rejects in base and new checked builds, but accepts with only
`--unchecked=purpose`. All four optimization levels reproduce this change.
Evidence: F4 in `P/findings-reproduced.json`, `P/F4.context.txt`, and
`P/karda-user-require-levels.json`; base/checked UPLC are byte-identical.

Required change: identify the declared-purpose check by its trusted
lowering/library origin or a dedicated node, not by a human-readable
message. Preserve every user REQUIRE regardless of its message. Test all
six reserved-looking purpose messages in user code.

F5 — High: Karda treats user datum types as ledger/purpose decoders by basename.
`src/karda/locked_emit.ml:85` and `src/karda/locked_emit.ml:93` discard the
module qualifier and classify the remaining name. The former bypasses
casts at `src/karda/locked_emit.ml:1199`; the latter bypasses tag checks in
`emit_shaped_cast`.

Probes: the files in `P/user-type-TxInfo/` define `UserData.TxInfo` as the
same two-field user datum as VestingDatum. A datum tag of 99 rejects in
base/new checked builds, but accepts with only ledger-context off. The
files in `P/user-type-SpendingScript/` define `UserData.SpendingScript` in
the same way; tag 99 accepts with only purpose off. Both valid tag-0 inputs
accept checked and unchecked. Evidence: F5-ledger/F5-purpose in
`P/findings-reproduced.json`, their context files, and
`P/karda-user-type-{TxInfo,SpendingScript}.json`. Base/checked UPLC match.

Required change: restrict suppression by resolved decoder/value origin
and ledger-built position. A user datum cast stays checked regardless of
its type name or qualifier. Merely adding a module-name comparison is not
enough to establish that the cast's value came from the ledger. Add these
two user-module regressions.

F6 — Medium: Karda accepts an unchecked header but silently leaves checks on.
`src/karda/locked_parse.ml:871` scans only the exact substring `unchecked:`.
The real parser separately accepts whitespace before the colon and stores
`punchecked`, but policy resolution uses the narrower scan.

Probe: `P/karda-spaced.karda`, starting with
``unchecked : `faultGuards;``, compiles successfully, warns about no class,
and emits byte-identical UPLC to the all-checked fixture. The unspaced form
does suppress the class. Evidence: `P/karda-spaced.command.json` and the
`spaced` result in `P/seam-results.json`.

Required change: derive locked-route directives from parsed tokens/AST, or
make scanning obey the same grammar. An accepted unchecked declaration must
affect policy and metadata. Add whitespace/line-layout regressions; do not
silently accept a declaration that the policy resolver ignores.

F7 — Low: PasCard accepts an unknown switch name when its state is ON.
`src/pascard/ep_lex.ml:292` returns success before calling `switch_class`.

Probe: prepend `{$NOPE ON}` to the fixture. Compilation exits 0. The OFF
version correctly reports the unknown class and known names. Evidence:
`P/pascard-unknown-on.pascard`, `P/pascard-unknown-on.command.json`, and
`P/seam-results.json`. This is a parser probe, not a runtime claim.

Required change: validate the switch name for both ON and OFF before
handling the state. Keep ON's existing no-suppression semantics. Add a
located unknown-name-ON regression.

F8 — Medium: CardaLog has no usable blueprint emission path for an off class.
`src/cardalog/cardalog_tooling.ml:2204` refuses every public profile with an
off class, including the locked fixture. Blueprint annotation in
`src/cardalog/cardalog_main.ml` is on that public path. The product locked
path admits flags and emits its map, but offers no blueprint option.

Probes: the documented five-artifact command with the locked fixture and
`--unchecked=purpose` exits 2 with CLOG-E2840; no blueprint is emitted.
The product command with `--blueprint` exits 1, unknown flag. Evidence:
`P/cardalog-public.command.json` and
`P/cardalog-legacy-blueprint.command.json`. The purpose-suppressed product
map does contain `["purpose"]`.

Required change: provide blueprint emission from the supported locked main
route and record the effective policy there. Preserve refusal for other
lowerers. Test the emitted JSON at the actual CLI seam. Until fixed,
`USAGE.md:113`'s five-language visibility claim is not true.

F9 — Low: three CLI route refusals are not located for command-line flags.
`src/cabol.ml:478`, `src/pascard/pascard_main.ml:203`, and
`src/karda/karda_main.ml:605` print the plain refusal string. With a CLI-only
suppression, that string has only `(command line)` and no source span.
PasCard also loses its established PASC-CHECK-ROUTE diagnostic on this path.

Probes: the admitted scalar-ledger Midnight input for CABOL, FC01 canonical
claim for PasCard, and FC01 canonical claim for Karda, each with a single
class off, all refuse and name their route, but give no file/line location
on the error. AdaBasic and CardaLog do give source locations. Evidence:
`P/midnight-real-*.command.json`, `P/pascard-route-*.command.json`,
`P/karda-route-*.command.json`, and `P/seam-results.json`. Source-origin
refusals do include the directive location in the message.

Required change: emit the language's located refusal diagnostic, using the
source directive span or an input-file point for CLI-only suppression.
Keep the route name, class list, and one warning per off class. Test both
source and CLI origins through the public command.

F10 — Medium: the shipped unchecked fixtures fail the required user-Data equality.
`src/cps/transform_v3_helpers.ml:47` and its user-record call sites replace
short-list checks with faulting walks. Other frontends retain explicit
user-record arity failure. `scripts/cost/guard.py:1049` and
`scripts/test/cost/test_unchecked.py:223` deliberately require the compared
user-Data rows to match, including kind.

Probe: a real five-language matrix with all classes off, followed by
`equal --profile unchecked --reference locked-fc01-pascard`, exits 1.
`malformed.datum_missing_field` and
`mutate.vesting_claim.root.2.1.0:missing_field` are reject/evaluator in
CABOL and reject/check in the other four. With only fault-guards off, the
same two user rows differ; additional ledger rejection-kind differences
also make that equality command fail. These are kind differences, not
accept/reject changes. Evidence: `P/equal-all.command.json`,
`P/equal-fault-guards.command.json`, and their real matrix JSON files.

Required change: preserve the explicit short-list failure for user-datum
exact arity in CABOL so those user rows match the other four. Keep the
independent equality assertions and user-Data comparisons; do not waive
these rows as ledger data or silently report a failed equality as green.
Add an integrated unchecked user-Data matrix regression. The broader
fault-only matrix's ledger kind differences are recorded separately and
do not establish a verdict defect.

The required change list is F1–F10 above, plus value-level regressions for
each consequential change. Preserve default byte identity, the source
forms selected by the user, and the supplied locked fixtures. Re-run the
affected checks and integrated guard profile after the repairs. No
assertion weakening or public-language redesign is needed for these fixes.

Checked against the requested list:

1. Default identity: independently compiled the locked fixture and a second
   existing source per language against base and new binaries. All ten
   comparisons are byte-identical. Second sources: CABOL FC01 `ref.cabol`,
   PasCard FC01 `claim.pascard`, AdaBasic `examples/adabasic/always_accept.abas`,
   Karda FC01 `claim.karda`, and CardaLog
   `examples/cardalog/line_always_accept.clog`. Evidence: default/base and
   `identity-second-*` artifacts/command JSON in P. Two CABOL stderr pairs
   differ only by the output path after path normalization. A's identity
   inventory is internally consistent: 1,032 sources, 658 emitted identical
   UPLC pairs, 373 matching failing exit statuses, one inconclusive timeout.
   Its 239 successful CABOL stderr differences agree with the two spot
   checks. The timeout is not byte-identity evidence; neither are two
   failing exit statuses evidence of identical diagnostics.

2. Fault guards: `P/review_probes.py` generated 184 contexts per language,
   replacing every visited Data node with each other Data kind, testing
   every shorter constructor field list, and emptying the populated signer
   list. This includes every nested datum, Maybe, spent reference, context,
   TxInfo, validity, closure, and signer position in the accepting fixture.
   Base checked versus new fault-guards-off has zero verdict flips on those
   920 pairs and no evaluator/compile experiment errors. F1 and F2 show why
   that fixture-only result does not establish the every-path claim.
   Inspection confirms CABOL's faulting scalar replacement executes an
   unwrap even for discarded values; PasCard/AdaBasic kind removals wrap
   immediate decoders; terminal list tests and tag tests generally remain.
   Karda's lazy shaped integer cast and CardaLog's Bool-failure continuations
   are the consequential exceptions found.

3. Ledger-context: 23 user datum/Maybe/redeemer mutation rows per language
   in the core probes retain the base verdict and kind with this class
   alone off. Malformed datum/deadline examples reject/check in all five.
   The fixture ignores the redeemer, so bytes/constructor/list/map
   redeemers accept in both builds; this is baseline behavior, not proof
   of a redeemer decoder. F3 and F5 invalidate the broader class-boundary
   claim. No deployment-parameter decoder was exercised by this
   parameter-free fixture.

4. Purpose: an authentic one-field rewarding ScriptInfo rejects/check in
   all five with only purpose off. The spending ScriptInfo arity-two check
   remains: CABOL's `bind_fields`, PasCard's `check_list_len`, AdaBasic's
   `exact`, Karda's shaped SpendingScript cast, and CardaLog's constructor
   pattern all require a second field. Thus the rewarding example does
   not successfully reach claim logic. The tag-only, two-field probes
   accept with purpose off in all five, proving that the tag test was
   removed. F3 explains why a rewarding fault under ledger-context alone
   is insufficient evidence that purpose stayed on.

5. CardaLog: closure `Constr 2 []` remains reject/check with ledger-context
   off and all classes off. Its closure tag alternatives remain. The
   discriminating two-clause test in F2 proves that not all clause-selection
   tests remain, and verdicts are not preserved.

6. CLI/seam: all five accept the comma-list equals form. All-source-off
   builds produce the same UPLC as CLI-all-off builds; adding
   `--checked=all` produces default UPLC and no class warning;
   `--checked=ledger-context` leaves exactly two class warnings. Source plus
   duplicate CLI suppression warns once per class, with source locations.
   CLI-only warnings say command line. Unknown CLI classes list all three
   names. Maps in all five and available blueprints in CABOL, PasCard,
   AdaBasic, and Karda record `["purpose"]`; F8 covers CardaLog. All-three-off
   UPLC contains no unchecked marker or class-name marker. Correctly formed
   `-O LEVEL` commands at levels 0–3 retain the measured flag effects and
   accepting fixture verdicts; F1/F4 also reproduce at every level.

7. Source forms: compiled the exact CABOL CHECKING clauses, PasCard switches,
   AdaBasic pragmas after TARGET, Karda symbol vector, and CardaLog directives
   after module. All three classes work via those exact forms and source
   warnings have locations. Unknown OFF forms give located errors and known
   names. The ordinary PasCard `{LEDGERCHECKS OFF}` comment leaves default
   UPLC unchanged. F6/F7 are the additional parser conformance defects.

8. Routes: ran one other route per language with each CLI class off and with
   a source purpose directive: Midnight, PasCard canonical, AdaBasic pure,
   Karda canonical, and CardaLog surface. All refuse and name the route.
   Static inspection covered the changed route-dispatch refusal branches;
   no exhaustive value-level execution of every named alternative route was
   performed. F9 covers missing CLI locations. Used an actual admitted
   Midnight source; a preliminary retargeted Cardano fixture that failed
   semantic validation is not route evidence.

9. Guard profile: ran
   `PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_unchecked.py -v`:
   12 tests pass, exit 0. Also ran real five-case `guard.py matrix`, `compare`,
   and `equal` commands with the frozen binaries and fixed evaluator for
   default, each class alone, and all three. Each matrix generation exits 0.
   The results below are the actual CLI statuses; command JSON includes
   stdout, stderr, and complete argv.

   | Flags off | Checked-versus-off compare profile | Cross-language equal profile |
   | --- | --- | --- |
   | None | Not applicable | 0 |
   | fault-guards | 0, no verdict flips; allowed check-to-fault changes | 1, rejection-kind differences |
   | ledger-context | 1, eight unwaived purpose-row changes | 1, purpose differences |
   | purpose | 0, five purpose tag rows reported | 0 |
   | All three | 0, permitted ledger/purpose reports and kind changes | 1, two CABOL user-datum kind differences |

   Ledger and purpose rows are reported only when their respective class is
   off; user rows remain compared. The ledger-only failures expose F3;
   F10 records the user equality failure. No failing result was normalized
   into a pass or hidden by weakening the harness.

10. Values/fees: reproduced all 100 accepting/deadline-bytes/closure-2/rewarding
    verdict-and-kind cells across five languages and five profiles with no
    mismatch against `A/values.json`. Independently recomputed two fees,
    including raw metrics and witness size:

    | Cell | CPU | Memory | Witness bytes | Fee lovelace |
    | --- | ---: | ---: | ---: | ---: |
    | CABOL fault-guards | 34522281 | 129164 | 1158 | 60893.8192601 |
    | PasCard ledger-context | 21529732 | 85343 | 835 | 43216.5847772 |

    Both exactly match the author's cells. Parameter digest:
    `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`.
    Evidence: `P/fee-recomputed.json`, `P/core-results.json`, and compiler
    command JSON. These are local cost scores using the pinned parameter
    snapshot, not a current-network fee quotation.

11. USAGE/register proposal: ran each language's specified DO/DON'T value
    examples with the supplied compilers and evaluator. The fixture-specific
    accepts, malformed datum rejects, closure behavior, and rewarding
    rejections reproduce. Exact source grammars and precedence reproduce.
    Broader assertions that fault-guards keeps every verdict, all user
    REQUIREs/clauses remain, and user Data always stays checked are false
    for F1/F2/F4/F5. The blueprint visibility claim fails F8. Update those
    claims only after fixing their implementations and rerunning the new
    regressions; fixture-only examples cannot establish them.

Reproduction commands, with the repeated path factored for readability
(run from the repository root):

```sh
review_probe_dir='/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/guard-flags-probes'
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$review_probe_dir/review_probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 600 python3 -B "$review_probe_dir/finish_probes.py"
PYTHONDONTWRITEBYTECODE=1 timeout 900 python3 -B "$review_probe_dir/guard_matrix.py"
PYTHONDONTWRITEBYTECODE=1 timeout 180 python3 -B "$review_probe_dir/repro_findings.py"
```

These four commands completed with outer status 0. Guard subcommand failures
are preserved in their command JSON and the table above. The earlier
`seam_probes.py` run completed all five seam inventories but exited 1 at an
unsupported experimental CardaLog literal head; the valid two-clause probe
in `finish_probes.py` replaced it. Initial `-O0` spellings and a Karda public
command missing `--family-diagnostic` were setup refusals, corrected using
the documented forms. They are not counted as evaluated verdicts. Source,
raw UPLC, context arguments, compiler commands, evaluator commands for
F1–F5, and raw evaluator diagnostics remain in P.

Not checked: no dune/lake/build or full-suite rerun; the controller owns the
running full suite. No final controller suite result is claimed here. Read
the author's matrix/rewarding/sweep logs (default fixture equality, declared
rewarding accepts, and 775 HOLD); did not rerun the 775-cell route sweep or
the complete 1,032-source inventory. The timeout source remains
inconclusive. Did not formally prove all possible programs/paths, exercise
parameter deployments, or run a dedicated redeemer-reading program in each
language. Review findings are within the requested diff; historical clause
assembly order and unrelated defects are not proposed changes. Only this
dossier and probe files were written. No commit or push was made.
