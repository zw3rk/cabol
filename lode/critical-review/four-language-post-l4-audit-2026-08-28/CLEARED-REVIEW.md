Verdict: the dossier correctly catches the L4 emitter trust failure, duplicate JSON keys, and the lack of measured cost evidence. It is still not ready to accept because it falsely closes L3 and omits frozen-policy failures.

## Critical contradictions and false closures

1. **“L3 closed for all 36 implementations” is false.**

   `WRITEUP.md` §1.1 says independent evidence through L3 is closed. The authoritative goal requires:

   - FC00: unconditional success, with no teaching threshold surrogate.
   - FC05: claim/cancel action dispatch; invalid action rejects.
   - FC06: claim and refund paths; invalid action rejects.
   - Per-conjunct, malformed ABI, boundary, duplicate, and wrong-purpose vectors.

   Current sources and gates do not meet this:

   - Karda FC00 is explicitly a `0-of-1` threshold surrogate: `examples/family/contracts/FC00-always-accept/karda/port.karda:6-24`.
   - All FC06 ports implement only hashlock claim. No refund or action dispatch exists. Example: `examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:1-18`.
   - FC05 is split into independent claim and cancel programs. There is no common action dispatch or executable unknown-action path. The authoritative goal permits separate programs only for FC01.
   - `CELL_EXPECTATIONS` tests FC06 only as claim and treats FC05 stems independently: `check_family_contract_coverage.py:984-996`.
   - The 76 semantic cases are a Python oracle tested against itself. Only the generic 12-vector suite is executed against FE artifacts. Thus “76 semantic cases” is not 76 implementation observations.

   The current honest boundary is below L3 for affected cells, not merely below L4.

2. **The checklist rebuilds L4 in the wrong order.**

   Current Wave -1 rebuilds D1→D3/R3→R5 before:

   - FC04 purpose identity is fixed in Wave 1.
   - Karda/CardaLog public diagnostic routes are fixed in Wave 2.
   - FC01 topology is resolved in Wave 4.
   - Frozen FC00/FC05/FC06 semantics are repaired nowhere.

   This would create roots that must immediately be invalidated. Route identity, policy semantics, topology, and public diagnostics must be correct before publication evidence is rebuilt.

3. **Wave 0 contradicts the required demotion.**

   `FL-W0-01` tells the generator to print `L4×32` while `FL-W-1-05` requires an honest demotion. It must print the derived live level and first missing gate, not force L4 wording.

4. **CardaLog’s public API also raises.**

   FL-H00 says PasCard/AdaBasic/CardaLog return outcomes and only Karda raises. `src/cardalog/surface.ml:1559-1626` contains several `invalid_arg` paths. Both evidence emitters catch these exceptions and invent `CLOG-CHECK` at `1:1`. Add CardaLog to the public API defect; do not treat this only as a Horn-span polish issue.

## L4 and JSON findings

The dossier’s FL-C00 is materially correct. `emit_l4_facts.ml`:

- Compiles libraries in-process, not enrolled argv profiles.
- Uses synthetic `"input:<id>"` and `"context:<id>"`.
- Sets expected equal to actual without evaluating retained vectors.
- Invents blueprint/source-map/tool facts.
- Seals both generations over the same compiled artifact.
- Uses Spending for all R3 vectors.
- Records R4 as uncosted and serialization unavailable.

The checker only shape-checks opaque roots. A synthetic object with arbitrary 64-hex roots and `route_enrolled=true` derived as `('L4', 'published')`.

FL-C01 is also correct, but the dossier misses the most harmful consequence:

- Twenty accepted objects have six `l4_facts` keys each.
- Five AdaBasic objects contain distinct duplicate values.
- Python’s last-wins decode retains old `ABAS-RESIDUAL-SC` values while the overlay contains `ABAS-E-UNSUPPORTED-CHAR`.
- Decoded ledger versus overlay mismatch: five entries.
- The coverage checker does not reject duplicate keys and does not bind the review ledger exactly to the overlay.

Also, the overlay has 44 facts but only 36 production authorities. The four undeclared FC01 `port` sources borrow the FC01 claim route identity and are marked enrolled.

## Cost-metric finding

The exact `artifact_bytes` table is correct, but the field is only:

```ocaml
String.length artifacts.Backend_artifacts.uplc_text
```

It measures pretty-printed UPLC text. R4 contains no CPU, memory, Flat, or double-CBOR measurement. Therefore it does not prove an on-chain “cost tax.”

The current writeup mostly adds this caveat correctly. Remaining terms such as “flagship cost,” “cost decision,” and “known cost” should become “pretty-UPLC artifact-size/shape” until Flat/CBOR and PluC ExUnits exist. No lowering optimization may start until the authoritative coverage boundary is accepted or the user accepts a reviewed exception.

A stale Karda FC03 source/test comment still cites `61,848 vs 5,722`; current evidence is `60,816 vs 6,416`.

## Missing and stale findings

- PasCard parity drift is much wider than `44→48`: live total is 59, public top-level is 7, and 37 paths moved under `legacy/`. There are 41 live paths absent from the manifest and 37 stale manifest paths. Probe and retained-evidence paths are also stale.
- `--check-generated` first fails on the manual hash for `examples/family/DEFECTS.md`. Regeneration cannot be the first action.
- Stale L3 narrative exists across the central coverage/readiness documents, generated blocks in all family SPEC/STATUS files, and manual PORTFOLIO/EXPOSE prose. FL-M03 understates the sweep.
- Diagnostic-origin debt is route-specific, not “all four”:
  - PasCard has Parser/Typing/Lowering distinctions.
  - AdaBasic checker errors are mislabeled Parser.
  - Karda maps some errors to Typing and others Parser.
  - CardaLog emitter wrappers invent Domain.
- FC04 purpose tests must cover every cell’s purpose, not only extend the existing partial `required_purpose` table.
- Verification command `dune exec test/family/test_receipt_r{3,5}.exe` is invalid as one command; brace expansion passes the second executable as an argument.
- HEAD’s commit message has a forbidden `Co-authored-by: Cursor ...` trailer. This violates the supplied project Git rule.

## Duplicate/stale catalogue entries

- FL-H00 duplicates L2-D003 and must be widened to CardaLog.
- FL-H02 duplicates L3-D001.
- FL-M01 duplicates L3-D002.
- FL-M06 duplicates the existing audit-residual defects.
- FL-H01, FL-M02, FL-M05, and FL-L02 are overlapping parts of one artifact-shape/idiom cluster.
- W0-06 and Wave 3 repeat the same interim size documentation.
- “W10-D001–D004 open” is overbroad; D002 is already closed.

## Exact checklist integration

Add or replace these blocking items:

1. **FL-W-1-00 — Immediate honest demotion**
   - Derive levels without accepting current `l4_facts`.
   - Demote every cell whose frozen policy/vector coverage is incomplete.
   - Verify a synthetic-root mutant cannot promote.

2. **FL-W-1-07 — Bind executed FE outcomes to the complete frozen vector set**
   - Execute each applicable one of the 76 semantic and 54 ABI cases against every enrolled implementation.
   - Remove expected-as-actual construction.
   - Require exact input bytes, purpose, artifact, and observed result.

3. **FL-W-1-08 — Repair FC00 qualification**
   - Replace Karda’s 0-of-1 surrogate with an accepted normal-route unconditional policy.
   - Test materially different Spending contexts and wrong-purpose rejection.

4. **FL-W-1-09 — Repair FC05 action semantics**
   - Implement real claim/cancel dispatch and an executed unknown-action rejection in all four languages.
   - Replace W4-02’s acceptance of separate source stems; separate-program treatment needs an explicit reviewed change to the frozen goal.

5. **FL-W-1-10 — Complete FC06**
   - Add refund, deadline/seller checks, action dispatch, and invalid-action/malformed-action tests in all four languages.
   - Update SPEC, sources, implementation topology, and executable evidence together.

6. **FL-W-1-11 — Canonical ledger/overlay/authority binding**
   - Reject duplicate keys.
   - Require exactly one ledger fact equal to the overlay fact.
   - Require one unique production authority per claimed implementation.
   - Do not map undeclared FC01 `port` facts to claim authority.

7. **Replace FL-W0-01**
   - Review/update the DEFECTS manual hash first.
   - Make generated qualification wording derive from live levels.
   - Regenerate all DOCS targets.
   - Do not require generated text to say L4 while demoted.

8. **Replace FL-W0-05**
   - Rebuild the complete PasCard inventory, discovery classes, moved paths, counts, probe paths, source digests, retained evidence paths, and generated Markdown—not only `44→48`.

9. **Move W1-01…W1-03, W2-01, and the widened CardaLog API item before real L4 emission.**

10. **Split Wave 3**
    - Measurement may proceed after exact retained contexts exist.
    - FE lowering changes remain frozen until full semantic/publication acceptance or an explicit reviewed user exception.

Recommended wave order:

1. Demote and canonicalize records.
2. Repair frozen FC00/FC05/FC06 semantics and complete executable vectors.
3. Resolve purpose, route topology, and public diagnostic APIs.
4. Execute real D1→D3 twice and seal R3→R5.
5. Obtain cleared review and re-promote.
6. Refresh all docs/parity manifests.
7. Measure Flat/CBOR/ExUnits.
8. Only then prioritize lowering work.

## Commands and outcomes

```text
python3 scripts/test/family/check_family_contract_coverage.py --audit
PASS; inventory=144, implementations=36, cells=32, declared L4 cells=32

python3 scripts/test/family/check_family_contract_coverage.py --completeness
PASS; EXPECTED-COMPLETE L4=36 — false-green under the authoritative goal

python3 scripts/test/family/check_family_contract_coverage.py --check-generated
exit 2; GENERATED-MANUAL; DEFECTS.md manual hash mismatch

python3 scripts/test/family/check_language_sample_parity.py --audit
exit 2; PasCard recursive count manifest=44, live=48

_build/default/test/family/test_portfolio.exe -runner sequential
27/27 OK

_build/default/test/family/test_receipt_r3.exe -runner sequential
13/13 OK

_build/default/test/family/test_receipt_r5.exe -runner sequential
6/6 OK
```

I made no edits. Final status still preserved all four untracked build directories and the untracked dossier. A concurrent/pre-existing modification to `lode/critical-review/ox-alpha-remediation-checklist-2026-08-23.md` was also present and untouched.
