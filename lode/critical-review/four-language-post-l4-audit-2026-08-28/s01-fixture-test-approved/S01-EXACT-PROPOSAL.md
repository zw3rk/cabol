# S-01 exact fixture and evaluated-Unit proposal — unaccepted

Source/install: f7c6e047e6c42c86daef2795158a3109ce7a8f8e.
Unapplied one-file patch: PROPOSED-S01-FIXTURE-AND-UNIT-CONTROLS.patch, SHA-256
83960583b5cbb9952033dff18d09d4f24e35f8560fd977b7e3becddda4a22106.
No production, FE, frozen vector, published map, golden or tracked test changed.

The original test fails AdaBasic FC01 because Interval fields are bare Integer
values. The current shared fixture and compiler use the real V3 shape:
Interval [Bound [Finite [Integer]; Closure]; Bound [Finite [Integer]; Closure]].
The proposal obtains those same two bound values from the existing canonical
fixture and forms the exact-two positive plus empty/one/three negatives.
All existing rejection, Evaluation-error, positive-cost and Flat-parse
assertions remain; early-validity 999 rejection remains for all five sources.

After that input correction, AdaBasic FC05 returned exit 0 on malformed input
because its current source declares Beneficiary, Deadline, MinimumPaid before
context. The old helper applied only context, leaving three lambdas. Source
contract is documented in src/adabasic/adabasic_canonical_cli.ml:342 and its
parameterized Claim builder:663. Proposal explicitly applies bytestring frozen
beneficiary, Integer1000, Integer40, then context in declared order.
The positive now checks the actual V3 Unit result line, not a substring that
can occur inside a returned lambda body. An actual omitted-parameter control
retains exit0 but requires it NOT be accepted as Unit. Diagnostic run4 captures
its result beginning `(program 1.1.0 (lam adabasic_parameter_1_1 ...` and
64100 CPU / 500 memory. This is partial application, not validator acceptance.

The PasCard FC05 source is the separately retained raw teaching program with
SignedBy(ben) and ValuePaidToAtLeast(ben,40). Its existing V2 teaching owner
constructs Bytes.of_string for that literal (v2_teaching_core.ml:262–280).
The source's raw three-byte ben differs from the frozen canonical28-byte
credential. Proposal uses raw ben ONLY for this explicit checked-in sample.
A paired control proves raw ben yields Unit and frozen credential rejects
with Evaluation error. No source rename or canonical route enrollment changes.
The other four samples retain the frozen credential, including datum-bound
FC01 cases. This five-source sample test is not the40-route D123 qualification.

Commands/results are in proposed-build.json and proposed-run.json with exact
streams and hashes. Copied native client compiled against the unchanged final
installed libraries using bounded120s ocamlfind; no Dune or install rebuild.
Exact proposed source passed3/3 in1.91s: five source cases each assert Unit,
positive measured cost, malformed arities0/1/3 rejection, early rejection and
Flat parse; actual under-application cannot count as acceptance; raw credential
positive and wrong canonical credential negative both pass. No skip.

Diagnostic probe4 separately passed2/2 and retains26 evaluator artifacts,
argument command strings, input contexts, stdout/stderr and statuses under
individual/. Probe stdout prefixes are diagnostic-only and absent from the
proposal. Earlier failed probes and build errors are retained, not overwritten.
Full proposal proof is the final proposed-run, not the diagnostic variant.

Independent scoped source/test review and delegated exact acceptance are
pending. The proposal changes fixture construction and strengthens Unit
classification; it does not weaken arity/early-validity requirements or
alter product timeout policies, public APIs or semantic verdicts.
