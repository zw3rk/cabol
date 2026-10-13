verdict: REVISE
# Independent review of the RC N-1 and H-3 maintenance tools
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13)

## Scope

Reviewed branch `family/rc-tools`, HEAD `077761a6f`, against `8a40d44ae`. Read both tools and both test files completely, the complete changes to them, and the imported route table/runner conventions. No implementation was authored or changed by this reviewer. No sub-agents were used.

`git log --oneline 8a40d44ae..HEAD` returned:

```text
077761a6f residual-closure(RC): convention_normalize.py — H-3 apply path: ledger digest update, provenance notes, catalogue-map rows, route guard (dry run default)
8fee69545 residual-closure(RC): verification_rebaseline.py — re-baseline the mechanical VERIFICATION.md blocks from the route result (check mode default)
```

The real ledger contains 770 unique artifact paths: 717 `accepted`, 53 `recorded-gap`; 717 `parsed-clean`, 53 `parse-rejected-route-prelock`. Its artifact paths are relative, have no `..` components, and are not symlinks. The safety findings below distinguish defects reproducible on current corpus contents from failure/boundary conditions exercised only in scratch copies.

**Decision:** do not apply these versions to the real corpus. The normal apply path is narrow and idempotent on the independently selected sample, but failure handling can leave partially changed notes or artifacts/ledgers without provenance. Header selection and diagnostic truncation also have defects on the current corpus. Passing unit tests and reproducing the author's census do not resolve those defects.

## Findings with severity

All source references below are relative to this worktree at HEAD `077761a6f`. Each numbered finding includes the required change.

### R1 — HIGH: failures leave a partially applied batch

`scripts/test/family/verification_rebaseline.py:346` plans one unit at a time, and `:361` writes its note immediately. A later missing artifact or timeout returns an operational error after earlier writes; there is no batch rollback. My real-binary scratch run deleted an artifact of the last ledger-ordered unit before invoking apply:

```text
N1_LATE_FAILURE 2 earlier notes left changed 7
OPERATIONAL-ERROR missing artifact examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.cabol
```

`scripts/test/family/convention_normalize.py:298` catches artifact-write/route-guard failures, but its rollback ends at `:310`. Ledger, catalogue, and note writes at `:313`–`:318` are outside that protection. Precomputing their contents at `:282` does not prevent filesystem writes from failing. I created a directory at the relevant fixed `.tmp` pathname before apply, using real binaries:

```text
H3_WRITE_FAILURE ledger exit 1 changed artifacts 14 ledger changed False notes changed 0
H3_WRITE_FAILURE provenance exit 1 changed artifacts 14 ledger changed True notes changed 0
```

Both failures ended with `IsADirectoryError: [Errno 21] Is a directory`. In the provenance failure, catalogue updates also survived. The latter outcome violates the rule that every touched unit gets provenance; the former leaves new artifact bytes with old ledger pins. Per-file `os.replace` does not provide batch atomicity.

**Required:** plan and validate the full requested batch before any persistent write; stage all artifact/ledger/catalogue/note outputs; cover the entire installation and route guard with rollback of every installed file. An operational or installation failure must restore original bytes, clean temporary files, and return a controlled nonzero status. Add failure tests after an earlier N-1 unit, during the H-3 ledger/catalogue/note phases, and during installation. Preserve the documented reporting of per-block mismatches/skips; do not let those reporting choices conceal operational partial writes.

### R2 — HIGH: predictable `.tmp` paths can overwrite locked fixtures

`scripts/test/family/verification_rebaseline.py:312` and `scripts/test/family/convention_normalize.py:268` write to `<filename>.tmp` without exclusive creation. `write_text`/`write_bytes` follows an existing symlink. `os.replace` then installs that symlink as the output pathname.

In each tool's separate scratch copy I pointed the first relevant `.tmp` path at the copied `test/family/locked_fc01/family_vesting_claim.cabol`. No fixture mutation was part of setup. Both authentic apply runs overwrote the fixture and returned success:

```text
TEMP_SYMLINK_PROTECTED_OVERWRITE verification_rebaseline exit 0 locked fixture changed; output became symlink
TEMP_SYMLINK_PROTECTED_OVERWRITE convention_normalize exit 0 locked fixture changed; output became symlink
```

**Required:** use uniquely named, exclusively created regular temporary files in the destination directory, with cleanup on failure; never follow or overwrite an existing temp symlink. Validate output targets against the allowed corpus/ledger paths and protect locked fixtures. Add CLI tests with an existing temp symlink and prove both its target and all corpus bytes remain unchanged on refusal/failure. Existing `.tmp` files/directories must not be overwritten or reused.

### R3 — HIGH: unchecked ledger paths break root confinement and H-3 dry-run safety

Both planners join `root / row['artifact']` without validating the artifact path (`verification_rebaseline.py:275`, `:291`, `:297`; `convention_normalize.py:229`). Absolute paths discard the root. More seriously, H-3's temporary-copy guard joins `Path(td) / rel` at `convention_normalize.py:259` and writes there at `:261`; an absolute path discards the temporary directory too. Its default dry run therefore overwrites the actual named artifact before reporting success.

I changed only a scratch ledger row to name an absolute path to a separate scratch copy of CU-001's cabol artifact. Results:

```text
N1_PATH_ESCAPE exit 0 absolute ledger artifact caused write outside --root
H3_ABSOLUTE_DRYRUN_WRITE exit 0 outside-root artifact changed in DEFAULT DRY RUN
```

The current real ledger has no such path, so these runs did not establish a mutation of the normal real-tree dry run. They establish a missing safety boundary on ledger-controlled inputs. `..` paths and directory/file symlinks need the same validation.

**Required:** before routing or staging anything, require normalized relative artifact paths within `examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/`, verify the resolved paths stay in that root and cannot target locked fixtures, and reject absolute paths, traversal, and escaping symlinks. Derive notes from validated unit directories. Apply the same confinement to H-3 staging paths. Default check/dry-run must remain byte-preserving even for invalid input. Add absolute/traversal/symlink rejection tests.

There is a separate location issue at `verification_rebaseline.py:85`: a relative `--bindir` is checked against the caller's cwd but executed after changing cwd to the selected root or H-3 temporary root. From scratch cwd, a valid `route-bin-relative` symlink to the supplied binary directory produced:

```text
RELATIVE_BINDIR_FAILURE verification_rebaseline exit 1 FileNotFoundError: [Errno 2] No such file or directory: 'route-bin-relative/adabasic'
RELATIVE_BINDIR_FAILURE convention_normalize exit 1 FileNotFoundError: [Errno 2] No such file or directory: 'route-bin-relative/adabasic'
```

**Required also:** resolve an explicitly supplied bindir against the invocation cwd before creating route closures, and convert executable launch failures into controlled operational errors. The absolute bindir used for all primary proofs works across relocated roots.

### R4 — HIGH: header matching skips real PasCard fields and can edit body comments

`convention_normalize.py:75` scans only the first 25 lines. `:76`–`:82` require PasCard field lines themselves to begin with `(*` or `*`, although actual PasCard fields are normally unprefixed text inside the leading block comment. The branch structure additionally applies the `(**` prefix test to lines starting with `*`. There is no detection of the end of the provenance comment or of the start of code.

My independent first-comment/header census found **28 genuine PasCard lane-padding mismatches and one genuine PasCard purpose-token separator mismatch that this tool misses**. The broader “any plus anywhere” candidate count is 30 fields in 30 artifacts; its extra field is prose in CU-060 and must not be normalized (R5). Examples:

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.pascard:12`: `pilot-cu-0005-pascard`, ledger `pilot-cu-005-pascard`.
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.pascard:30`: header lies beyond the 25-line window.
- `examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.pascard:9`: `minting+rewarding+spending (...)` remains unnormalized.

A real-binary scratch apply inserted a cabol body comment immediately after `IDENTIFICATION DIVISION.` (within the first 25 lines). H-3 rewrote that comment and returned success:

```text
H3_BODY_COMMENT_REWRITTEN exit 0 purpose outside provenance header changed x+y -> x/y
H3_PASCARD_HEADER_SKIPPED unprefixed fields inside valid block comment return zero changes
```

**Required:** identify the actual leading provenance-header boundary for each language; for PasCard, parse field lines inside the leading comment through its closing delimiter, including unprefixed and `*` continuation forms. Do not use an arbitrary 25-line limit or match fields after code begins. Reject/report ambiguous header shapes. Add current-corpus tests for the omitted PasCard forms and a negative test for a header-shaped body comment. Recompute the plan/counts after the repair; 185 is the reproduced current tool output, not a complete convention census.

### R5 — MEDIUM: purpose normalization changes explanatory prose

`convention_normalize.py:126`–`:127` replaces every `+` in the entire header value, rather than just purpose-token separators. This changes existing explanations, including ones whose purpose token already has canonical separators.

Authentic apply on a separate CU-134 copy returned exit 0 and changed its adabasic header at `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.abas:8`:

```text
' purpose: mixed (spending x2 + minting x2; built as spending)
->
' purpose: mixed (spending x2 / minting x2; built as spending)
```

The same issue exists in CU-159's `spending x3 + minting x3`, and CU-043's `spend+mint` explanation at its adabasic line 8. CU-060 PasCard line 110 contains `certifying publish + rewarding withdraw` that would become vulnerable if R4 were fixed without fixing this rule.

**Required:** normalize only separators in the recognized purpose-token expression; preserve the remaining descriptive text byte-for-byte. Leave `mixed (...)` arithmetic/additive descriptions intact. Test all four existing prose cases and genuine dual/tri-purpose token lists. Unknown purpose forms should be reported rather than globally replacing characters.

### R6 — MEDIUM: CLI reads normalize CRLF outside authorized fields

The pure rewrite helpers preserve endings, but `verification_rebaseline.py:305` reads with universal-newline conversion. H-3 does the same for ledgers/catalogue/notes at `convention_normalize.py:283`, `:285`, `:293`. Once those files are written, CRLF becomes LF throughout, including untouched narrative lines and untouched ledger rows. The CRLF unit tests (`test_verification_rebaseline.py:122`, `test_convention_normalize.py:42`) do not cover these full CLI paths.

My CLI probes returned success:

```text
N1_CRLF_LOSS narrative/title old b'# Verification \xe2\x80\x94 CU-045-minswap-stableswap\r\n' new b'# Verification \xe2\x80\x94 CU-045-minswap-stableswap\n'
H3_CRLF_LOSS untouched ledger rows with changed line endings 26 ledger CRLF remaining 0 artifact CRLF preserved 123
```

There are no CRLF or missing-final-newline files among the current 770 artifacts and their 154 verification notes. This is nevertheless a direct violation of the byte-preservation contract for supported alternate line endings.

**Required:** read byte-sensitive inputs without newline translation (bytes plus UTF-8 decoding, or `newline=''`); preserve original existing endings and choose matching endings for appended provenance. Add on-disk CLI tests for CRLF notes, ledgers, and catalogue rows, including untouched rows. Keep the already-working handling of missing EOF newlines: N-1 cleanly separates appended provenance, and H-3 preserves absent final newlines in artifacts and the ledger.

### R7 — MEDIUM: a new 400-character cap still loses actionable diagnostics and weakens the guard

`verification_rebaseline.py:64`, `:102`–`:103`, `:121` impose a 400-character cap. This is not the old 200-character cap, but it is not an uncapped diagnostic convention either. My own 770 direct route runs found **17** current diagnostics longer than 400 characters. They are 551-character Karda diagnostics identifying the missing purpose combinator.

A real CU-084 apply records 400 characters instead of the 551 returned by the binary:

```text
ACTUAL_N1_CAP CU-084 karda 551 -> 400 chars
WRITTEN_TAIL 'ingValidator[Module.Type; policy]; or name:PlutusV3.votingValidator[Module.Type; policy]; or name:P…'
LOST_TAIL 'lutusV3.proposingValidator[Module.Type; policy]; or name:PlutusV3.validator[policy]; or name:PlutusV3.anyValidator[policy]; — this artifact applies none'
```

H-3 compares this capped representation through `convention_normalize.py:246`. A controlled route probe with identical first 500 characters but different success-output suffixes allowed an in-place apply:

```text
H3_CAP_GUARD_BYPASS apply exit 0 changed success output suffix after character 400 not detected
```

**Required:** remove the arbitrary diagnostic cap from note generation and from route comparison. Preserve the full chosen first rejection line or joined success diagnostic; retain the existing explicit manifest summary convention for reader-facing notes if desired. The route guard must compare uncapped evidence, not a presentation truncation. Add a real long Karda diagnostic regression and a guard test differing beyond character 400. If comparing full Cardalog manifests, exclude only the source-byte count/fingerprint fields that necessarily change for a header rewrite, and compare all remaining fields.

### R8 — MEDIUM: H-3 silently omits missing artifacts and succeeds after input errors

`convention_normalize.py:230` and `:356` silently continue when a ledger artifact is missing. Invalid UTF-8 is listed as `SKIP` at `:425`, but the error entries were removed from the plan at `:409`–`:410` and do not affect the return status at `:450` or `:460`.

```text
H3_MISSING_SILENT exit 0 missing artifact never reported
H3_UTF8_SKIP_SUCCESS exit 0 SKIP reported but other writes committed
```

Both were CLI apply runs over independent scratch copies. N-1 does report missing artifacts, but its late error has R1's partial-write problem. Missing notes in N-1 are explicitly reported as skips rather than silently ignored.

**Required:** report every missing/unreadable/invalid-UTF-8 ledger-listed artifact as an operational input failure; return nonzero in check/dry-run and abort apply before any write. Do not report a successful complete apply after dropping invalid inputs. Add missing-file and invalid-encoding CLI tests with byte-preservation assertions for the entire batch.

### R9 — LOW: N-1 heading selection does not exclude fenced examples

`verification_rebaseline.py:156` searches exact heading text anywhere in the document. An otherwise valid four-bullet language example inside a fenced Markdown block, with a blank line after its diagnostic, is rewritten as if it were the actual section:

```text
N1_FENCED_EXAMPLE_REWRITTEN heading inside fenced Markdown treated as a real language section
```

The current corpus passed shape checks, and this finding was reproduced only on synthetic text. Duplicate exact headings are already rejected.

**Required:** restrict language headings to real document sections outside code fences; treat a missing actual section as an explicit skip. Add a fenced-example negative test. Preserve the existing order/continuation checks and locked-block exception.

## Your runs: commands and results

All commands ran without builds. The supplied executables were used directly. For compact command notation below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-rc-tools
B=/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/install/default/bin
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-probes
export PYTHONDONTWRITEBYTECODE=1
```

From `$R`:

```sh
git log --oneline 8a40d44ae..HEAD
git diff 8a40d44ae..HEAD
python3 -m unittest scripts/test/family/test_verification_rebaseline.py scripts/test/family/test_convention_normalize.py
python3 scripts/test/family/verification_rebaseline.py --bindir "$B"
python3 scripts/test/family/convention_normalize.py --bindir "$B"
```

Unit-test result: exit 0, `Ran 23 tests in 0.049s`, `OK`; complete output is `$P/unit-tests-final.txt`. An initial shell wrapper used zsh's read-only `status` variable after the tests had passed; I corrected that wrapper and obtained the clean exit above.

N-1 check: exit 1, as documented for pending changes. Exact summary:

```text
units checked: 154
blocks that would change: 707 in 154 units
  command      479
  exit         561
  state        561
  diagnostic   696
kept (accepted-locked-check, route exit 0): 4
skipped (unexpected shape): 0
ledger mismatches (not rewritten): 0
```

Its stdout is byte-identical to the author's `n1-check.txt` after separating my captured progress stderr. Complete combined output: `$P/n1-check.txt`.

H-3 dry run: exit 0. Exact summary:

```text
artifacts scanned: 770
lane-id zero-padding mismatches (header vs coverage): 118
lane-id form drift (pilot-/wave-/wN- or worse):        0
purpose-token '+' separators (canonical '/'):          76
date headers older than revision date:                 607
stale catalogue-map rows (vs dispositions.jsonl):      3
  header rewrites: 185 artifacts in 67 units
  coverage.jsonl: 185 artifact_sha256 values updated (no other field); 65 of them replace a pin that already lagged the artifact bytes
  VERIFICATION.md: '## RC H-3 provenance' bullet added to 67 units
  route check (before vs after, temp copies): 185 unchanged, 0 differ
```

The full dry-run output is byte-identical to the author's `h3-dryrun.txt`. Complete output: `$P/h3-dryrun.txt`. CC-0165 and CC-0181 are planned as wave-only updates to `W7`; CC-0237 has no dispositions wave and is explicitly left alone. Date drift is census-only. This evidence does not claim that other stale catalogue fields are repaired.

Independent probe drivers and results:

```sh
python3 "$P/apply_proof.py"
python3 "$P/apply_proof.py" --resume-h3
python3 "$P/boundary_probes.py"
python3 "$P/corpus_census.py"
python3 "$P/extra_probes.py"
python3 "$P/extra_probes.py" --absolute-only
```

These write only under `$P`. Outputs are `apply-proof.txt`, `apply-proof-h3.txt`, `boundary-probes.txt`, `corpus-census.txt`, `extra-probes.txt`, and `absolute-dryrun-proof.txt`; individual tool invocations have separate logs there. `apply_proof.py` never imports either reviewed tool. The boundary drivers use real CLI binaries for filesystem/input failures; only the intentionally controlled cap-guard and pure Markdown/header-shape probes use injected outcomes/helper calls.

The first apply-proof run passed N-1, then my additional raw-output H-3 assertion failed because Cardalog includes `source_bytes` and `source_fingerprint` in its successful manifest. Those fields necessarily change when headers change. I retained that run/log as `h3-first-run`, corrected the independent oracle to check source byte counts against actual bytes and compare every remaining manifest field, and reran H-3 on a fresh clone. This was an oracle correction, not a change to either reviewed tool.

## The apply proof

Created `$P/before` from eight independently chosen full unit directories, with all five language artifacts, SOURCE.md, LIMITATIONS.md, and VERIFICATION.md; selected original ledger lines and matching catalogue/disposition rows; included the three named catalogue rows and copied `test/family/locked_fc01` as protected controls. The units are:

```text
CU-001-cardano-foundation-template-anonymous-da
CU-019-cardano-foundation-template-factory-aike
CU-032-cardano-foundation-template-simple-walle
CU-045-minswap-stableswap
CU-057-fluidswaps
CU-165-plinth-plutarch-comparison-sundaeswap-nf
CU-181-marlowe-example
CU-214-reward-governance-votes
```

There are 40 ledger rows: 36 accepted, four recorded-gap. CU-001 cabol needs both lane and purpose normalization. CU-032 and CU-214 contain the two sampled accepted-locked-check blocks. Both required CU-045/CU-057 units are present. Each tool ran on its own fresh clone, `$P/n1-root` or `$P/h3-root`:

```sh
python3 "$R/scripts/test/family/verification_rebaseline.py" --root "$P/n1-root" --bindir "$B" --date 2026-10-13 --apply --yes
python3 "$R/scripts/test/family/convention_normalize.py" --root "$P/h3-root" --bindir "$B" --date 2026-10-13 --apply --yes
```

The independent oracle compared complete maps of relative filenames to raw bytes before/after. For N-1, it removed only the newly appended provenance section/separating blank line, located the original real language headings, and allowed differing line indices only for the four owned bullets. It verified every other byte, filename, artifact, source/limitation note, ledger, and locked fixture remained identical. It then invoked the binary itself for every rewritten block, independently selected the subcommand and interpreted the diagnostic, and compared the written command/exit/state/diagnostic with that route result and the original ledger parse_state/parse_exit. Exact output:

```text
N1_SCOPE_PASS 8 units 34 rewritten blocks; all other bytes unchanged
N1_ROUTE_AGREEMENT 34 exits/states; uncapped diagnostic mismatches []
N1_IDEMPOTENCE_PASS; locked fixtures and accepted-locked-check blocks byte-identical
```

N-1 first apply: exit 0, 34 blocks changed in eight units, two kept locked blocks, zero skips/mismatches. Second apply: exit 0, zero changed blocks; the entire filename/byte snapshot matched the first apply. Direct route outputs/commands/cwd are retained in `$P/n1-independent-routes.jsonl`. The sample has no >400-character diagnostic; R7 separately exercises a real longer diagnostic.

For H-3, the oracle compared equal-length line arrays and checked that differences were only lane/purpose **value spans in the actual initial header**, preserving prefixes/whitespace/endings. It checked the lane change was only zero padding and purpose changes only replaced separators in this sample's simple values. It compared ledger lines and parsed dictionaries, allowing only the touched row's `artifact_sha256`; each new digest was independently recomputed from the output file. Untouched rows were byte-identical, and every state—including all 36 accepted states—was identical. Each touched unit's note retained its full original byte prefix followed by provenance. Only CC-0165/CC-0181 wave values changed in the catalogue; CC-0237 was byte-identical. SOURCE.md, LIMITATIONS.md, dispositions, and locked controls were unchanged.

```text
H3_SCOPE_PASS 14 artifacts in 4 units; 14 digest-only ledger updates; 36 accepted states preserved; catalogue 2 wave-only updates
H3_INDEPENDENT_FULL_ROUTE_PASS 14 pairs; raw exits/stderr/stdout unchanged except cardalog source_bytes/source_fingerprint; every other manifest field identical
H3_IDEMPOTENCE_PASS; locked fixtures unchanged
```

H-3 first apply: exit 0, 14 unchanged route pairs, 14 headers/digests, four provenance notes, two catalogue rows. Second apply: exit 0, zero headers/digests/provenance/catalogue changes, and a byte-identical complete snapshot. Independent before/after route evidence is `$P/h3-independent-routes.jsonl`.

**Convention assessment:** the command template already appears in the files and accurately identifies the logical parse/check route, with repo-relative artifact notation; it is not a record of the concrete external bindir/compiler revision. The mechanical values `parsed-clean` and `parse-rejected-route-prelock` match the ledger taxonomy and keep corpus acceptance separate from route acceptance. Keeping matching dated suffixes, removing suffixes describing a superseded base result, and preserving accepted-locked-check/manifest blocks are reasonable; the byte-level proof checked these preservation boundaries. Repo-relative diagnostics improve portability. The explicit Cardalog schema/route/entry/clause summary is recognizable and reproducible, but does not retain the full manifest; the proof retained and compared the full manifests separately. The arbitrary 400-character cap does lose information a reader needs and is R7, rather than an approved “no 200-character cap” resolution.

## The 179-digest check

Independently loaded all 770 current ledger rows and used `hashlib.sha256((root / artifact).read_bytes()).hexdigest()` against each pinned digest. No reviewed helper or cached author artifact was used. `python3 "$P/apply_proof.py" --resume-h3` reported:

```text
DIGEST_CHECK 770 rows; 179 mismatches; {'cabol': 154, 'karda': 15, 'cardalog': 7, 'adabasic': 3}
```

This confirms all 154 cabol rows and 25 others already lag their artifact bytes; pascard has zero mismatches. The complete mismatching original rows are `$P/digest-mismatches.jsonl`. The count was measured on the untouched real tree; neither tool caused it. H-3's deliberate policy of replacing an already-stale pin only when that artifact's header is touched is accurately disclosed in its plan. It does not repair the remaining unrelated stale pins.

## What you did not check

- No dune, lake, Nix build, compiler build, UPLC execution, proof job, publication, push, or commit. No tool apply ran on the real tree. Compiler provenance/correctness beyond the user-supplied executables was not qualified.
- Did not apply all 154 real units or use the author's scratch roots as apply evidence. The independent positive proof covers eight full units; the real-tree checks cover all rows, and the independent diagnostic/header census runs all 770 routes. Failure probes are explicitly scratch-only and some involve malformed inputs not present in the current real ledger.
- Did not simulate process kill/power failure, exhausted disk space, concurrent writers, or every rollback failure. Ordinary deterministic filesystem failures already demonstrate the transaction defect. These tools cannot claim crash-safe multi-file transactions from the current evidence.
- Did not regenerate catalogue dispositions or decide a wave for CC-0237; did not expand the permitted ledger fields. On valid LF sample inputs, no route from the H-3 digest updater to changing a row's state or another parsed ledger field was found; the independent dictionary and raw-line checks confirm this. R6 concerns bytes outside those values, not a state flip.
- The initial real worktree was clean. After all probes and before writing this dossier, `git status --short` remained empty, and all six files in real `test/family/locked_fc01` matched their HEAD bytes. Only this dossier is an authorized worktree change.
