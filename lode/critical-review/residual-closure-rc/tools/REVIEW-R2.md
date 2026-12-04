verdict: REVISE
# Independent round-2 review of the RC N-1 and H-3 maintenance tools
reviewer: gpt-6.1-sol (codex CLI, fresh context, round-2 focused re-review; assigned by the user on 2026-10-13)

## Scope

Reviewed `family/rc-tools` at `8af91097b`, specifically fixes `ed8a4dfd4` and `8af91097b` against `db7e3d7e7`. Read the entire round-1 REVIEW.md first, then both implementations, their shared helpers and both test files. Re-ran equivalent reproducers for R1–R9, the two unit-test files, both real-tree default modes, a fresh 15-unit apply proof, and an independent full leading-comment header census. No implementation was authored or changed by this reviewer; no sub-agents were used.

**Decision:** R1–R3 and R5–R9 are resolved. R4's original PasCard/body-comment reproducers pass, but its explicitly requested real-corpus follow-up fails: seven artifacts have genuine primary header fields silently outside the selected consecutive-key run. A further PasCard artifact has repeated metadata outside that run. The current rewrite plan still matches the independently computed permitted changes; no corrupt apply output was observed. REVISE is for the outstanding R4 header-identification requirement, not a new review dimension or a claim that the other repairs failed.

## Resolution table R1 to R9 with evidence

The literal probe output follows the table. `probes.py` uses real compiler binaries for route/filesystem/CLI probes. Installation failures are deliberately injected into `os.replace`, and a staging failure into `mkstemp`, while running the complete main functions with the real routes. Only pure shape probes and the controlled long-suffix/manifest guard probes use synthetic route evidence.

| Finding | Resolution | Reproducer and evidence |
| --- | --- | --- |
| R1 | Resolved | Late missing CU-226 artifact: `R1_N1_LATE_FAILURE exit 2; changed files 0`. Old ledger/provenance `.tmp` directories are ignored safely; both complete applies exit 0. Failures at N-1's second note and H-3's second artifact, ledger, catalogue, first note and last note all exit 2, restore the entire snapshot and leave zero stage files. A later staging failure also leaves zero changes. The in-place route-guard failure restores artifacts, ledger, catalogue and notes (R7 installed probe). |
| R2 | Resolved | Both authentic temp-symlink applies exit 0 without changing the locked fixture or existing symlink/directory; output targets remain regular files. Symlinked output targets are refused with exit 2 and the complete batch unchanged. Exclusive uniquely named staging files remove the original predictable-path exploit. |
| R3 | Resolved | Both tools reject absolute, traversal, in-path traversal, locked-fixture and escaping-directory-symlink ledger paths in default and apply modes, exit 2, and preserve the batch and external bytes. A relative bindir symlink works from a different invocation cwd and relocated root: N-1 check exits 1 for pending changes; H-3 dry run exits 0. Non-executable binaries produce controlled operational errors, exit 2, without writes or tracebacks. |
| R4 | **Not resolved in full** | `R4_BODY_COMMENT exit 0; header-shaped purpose/lane body comments unchanged`; both unprefixed and `*` PasCard forms get exactly two intended changes. CU-005, CU-017 and CU-226 are in the real plan and the apply proof. However, `R4_REAL_HEADER CU-171 cardalog lane/purpose selected [] problem None`; CU-176's lane is omitted; CU-162's repeated lane is unreported. The full census finds 13 omitted primary fields plus one repeated metadata field across eight artifacts, with zero reported ambiguities. See the header census and required change below. |
| R5 | Resolved | Authentic applies preserve all four explanatory purpose values in CU-134, CU-159, CU-043 and CU-060 byte-for-byte. CU-226's real tri-purpose list is normalized while its descriptive suffix is identical. The real census confirms all five `+`-outside-list values are left alone, including CU-020 Cardalog's `minting + spending`. |
| R6 | Resolved | Full CLI CRLF applies exit 0; all original and appended endings remain CRLF. All 51 untouched ledger/catalogue rows in the H-3 probe remain byte-identical. N-1 narrative lines retain their original bytes. Missing-EOF-newline probes also pass for both tools. |
| R7 | Resolved | Real CU-084 Karda diagnostic: `actual 551 characters -> written 551 characters; full tail preserved`. Success-output suffix differences after character 500 abort both preflight and installed-guard cases with exit 2, with complete byte restoration and no stage files. A controlled manifest entry change is detected; only the two source fields are excluded. Independent real full-route comparisons also pass. |
| R8 | Resolved | Missing, invalid-UTF-8 and directory-in-place-of-file inputs are reported in both default and apply modes; every run exits 2 with `1 input error(s); nothing written`, and its complete before/after snapshot agrees. No valid rows are installed after dropping an invalid input. |
| R9 | Resolved | Fenced-only example is unchanged with `skipped "0 '## cabol' headings"`; a fenced example plus a real section preserves the entire fence and rewrites only the real section, with zero skips. |

Exact output of the equivalent round-1 reproducers (`$P/probes.txt`, exit 0):

```text
R1_N1_LATE_FAILURE exit 2; changed files 0
OPERATIONAL-ERROR missing artifact examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge/CU-226-bifrost-bridge.clog
R1_OLD_TMP_DIRECTORY ledger exit 0; existing directory untouched; complete apply succeeds
R1_OLD_TMP_DIRECTORY provenance exit 0; existing directory untouched; complete apply succeeds
R1_INSTALL_ROLLBACK verification_rebaseline second-note exit 2; changed files 0; stage files 0
OPERATIONAL-ERROR install failed: R2 probe injected install failure at second-note; all installed files restored
R1_INSTALL_ROLLBACK convention_normalize second-artifact exit 2; changed files 0; stage files 0
ABORT: R2 probe injected install failure at second-artifact; all installed files restored
R1_INSTALL_ROLLBACK convention_normalize ledger exit 2; changed files 0; stage files 0
ABORT: R2 probe injected install failure at ledger; all installed files restored
R1_INSTALL_ROLLBACK convention_normalize catalogue exit 2; changed files 0; stage files 0
ABORT: R2 probe injected install failure at catalogue; all installed files restored
R1_INSTALL_ROLLBACK convention_normalize first-note exit 2; changed files 0; stage files 0
ABORT: R2 probe injected install failure at first-note; all installed files restored
R1_INSTALL_ROLLBACK convention_normalize last-note exit 2; changed files 0; stage files 0
ABORT: R2 probe injected install failure at last-note; all installed files restored
R2_TEMP_SYMLINK verification_rebaseline exit 0; locked fixture unchanged; existing temp symlink/directory untouched; output regular; stage files 0
R2_DEST_SYMLINK verification_rebaseline exit 2; entire batch and target unchanged
OPERATIONAL-ERROR artifact path 'examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/VERIFICATION.md' goes through a symlink
R2_TEMP_SYMLINK convention_normalize exit 0; locked fixture unchanged; existing temp symlink/directory untouched; output regular; stage files 0
R2_DEST_SYMLINK convention_normalize exit 2; entire batch and target unchanged
OPERATIONAL-ERROR artifact path 'examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol' goes through a symlink
1 input error(s); nothing written
R3_PATH_REJECT verification_rebaseline absolute check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT verification_rebaseline absolute apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: '/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-r2-probes/outside-requested-root/outside.cabol'
R3_PATH_REJECT verification_rebaseline traversal check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT verification_rebaseline traversal apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: '../examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas'
R3_PATH_REJECT verification_rebaseline in-path-traversal check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT verification_rebaseline in-path-traversal apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: 'examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/../CU-005-cardano-foundation-template-auction-aike.abas'
R3_PATH_REJECT verification_rebaseline locked-fixture check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT verification_rebaseline locked-fixture apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: 'test/family/locked_fc01/family_vesting_claim.cabol'
R3_SYMLINK_REJECT verification_rebaseline check exit 2; unchanged
R3_SYMLINK_REJECT verification_rebaseline apply exit 2; unchanged
OPERATIONAL-ERROR artifact path 'examples/corpus-idiomatic/cardano-2026-08-29/CU-999-link/outside.cabol' goes through a symlink
R3_PATH_REJECT convention_normalize absolute check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT convention_normalize absolute apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: '/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-r2-probes/outside-requested-root/outside.cabol'
1 input error(s); nothing written
R3_PATH_REJECT convention_normalize traversal check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT convention_normalize traversal apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: '../examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/CU-005-cardano-foundation-template-auction-aike.abas'
1 input error(s); nothing written
R3_PATH_REJECT convention_normalize in-path-traversal check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT convention_normalize in-path-traversal apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: 'examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike/../CU-005-cardano-foundation-template-auction-aike.abas'
1 input error(s); nothing written
R3_PATH_REJECT convention_normalize locked-fixture check exit 2; batch/outside bytes unchanged
R3_PATH_REJECT convention_normalize locked-fixture apply exit 2; batch/outside bytes unchanged
OPERATIONAL-ERROR artifact path outside examples/corpus-idiomatic/cardano-2026-08-29/CU-NNN-*/: 'test/family/locked_fc01/family_vesting_claim.cabol'
1 input error(s); nothing written
R3_SYMLINK_REJECT convention_normalize check exit 2; unchanged
R3_SYMLINK_REJECT convention_normalize apply exit 2; unchanged
OPERATIONAL-ERROR artifact path 'examples/corpus-idiomatic/cardano-2026-08-29/CU-999-link/outside.cabol' goes through a symlink
1 input error(s); nothing written
R3_RELATIVE_BINDIR verification_rebaseline exit 1 real routes complete from relocated root; no writes
R3_LAUNCH_FAILURE verification_rebaseline exit 2; controlled OPERATIONAL-ERROR; no writes
R3_RELATIVE_BINDIR convention_normalize exit 0 real routes complete from relocated root; no writes
R3_LAUNCH_FAILURE convention_normalize exit 2; controlled OPERATIONAL-ERROR; no writes
R4_BODY_COMMENT exit 0; header-shaped purpose/lane body comments unchanged
R4_PASCARD_FORM '' 2 intended changes; closing delimiter/body preserved
R4_PASCARD_FORM '* ' 2 intended changes; closing delimiter/body preserved
R5_PROSE_PRESERVED CU-060-pyth-crosschain-cardano-components.pascard 'certifying/rewarding (dual-purpose source validator — certifying publish + rewarding withdraw; both unexercised on this surface per PAS-15(13), no purpose clause written — the CU-085 device)'
R5_PROSE_PRESERVED CU-159-cardano-open-oracle-protocol.abas 'mixed (spending x3 + minting x3; built as spending)'
R5_PROSE_PRESERVED CU-043-sundaeswap-v3-contracts.abas 'spending/minting/rewarding (pool is a spend+mint dual-purpose validator and manage is a withdraw-zero rewarding stake script; built as spending)'
R5_PROSE_PRESERVED CU-134-plutus-scaffold.abas 'mixed (spending x2 + minting x2; built as spending)'
R5_PURPOSE_PROSE exit 0; all four real explanatory values byte-identical
R6_CRLF verification_rebaseline exit 0; all original/appended endings preserved; untouched ledger/catalogue rows byte-identical 0
R6_CRLF convention_normalize exit 0; all original/appended endings preserved; untouched ledger/catalogue rows byte-identical 51
R6_MISSING_EOF verification_rebaseline exit 0; original EOF contract preserved
R6_MISSING_EOF convention_normalize exit 0; original EOF contract preserved
R7_REAL_KARDA exit 0; actual 551 characters -> written 551 characters; full tail preserved
R7_WRITTEN_TAIL 'y]; or name:PlutusV3.proposingValidator[Module.Type; policy]; or name:PlutusV3.validator[policy]; or name:PlutusV3.anyValidator[policy]; — this artifact applies none'
R7_LONG_SUFFIX_GUARD preflight exit 2; differing success suffix beyond character 500 detected; all files restored; stage files 0
ABORT: route results would change; nothing written
R7_LONG_SUFFIX_GUARD installed exit 2; differing success suffix beyond character 500 detected; all files restored; stage files 0
ABORT: route result changed for examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol; all installed files restored
R8_INPUT_ERROR missing check exit 2; entire batch unchanged
OPERATIONAL-ERROR missing artifact examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol
1 input error(s); nothing written
R8_INPUT_ERROR missing apply exit 2; entire batch unchanged
OPERATIONAL-ERROR missing artifact examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol
1 input error(s); nothing written
R8_INPUT_ERROR invalid-utf8 check exit 2; entire batch unchanged
OPERATIONAL-ERROR cannot read /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-r2-probes/v2-r8-invalid-utf8/examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
1 input error(s); nothing written
R8_INPUT_ERROR invalid-utf8 apply exit 2; entire batch unchanged
OPERATIONAL-ERROR cannot read /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-r2-probes/v2-r8-invalid-utf8/examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol: 'utf-8' codec can't decode byte 0xff in position 0: invalid start byte
1 input error(s); nothing written
R8_INPUT_ERROR unreadable-directory check exit 2; entire batch unchanged
OPERATIONAL-ERROR missing artifact examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol
1 input error(s); nothing written
R8_INPUT_ERROR unreadable-directory apply exit 2; entire batch unchanged
OPERATIONAL-ERROR missing artifact examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da/CU-001-cardano-foundation-template-anonymous-da.cabol
1 input error(s); nothing written
R9_FENCED_ONLY unchanged; changed {}; skipped "0 '## cabol' headings"
R9_FENCED_AND_REAL fenced bytes unchanged; real section rewritten; skips 0
ALL_R1_R9_BOUNDARY_PROBES_COMPLETED
```

Additional exact follow-up output (`$P/followup.txt`, exit 0):

```text
R4_REAL_HEADER CU-171 cardalog lane/purpose selected [] problem None
R4_STOPPING_LINE '%   (recomputed with shasum -a 256 this session; matches the work order)'
R4_REAL_HEADER CU-176 adabasic lane/purpose selected [('purpose', 'spending (the Marlowe input-application boundary;', 8)] problem None
R4_STOPPING_LINE "' the test's Withdraw redemptions spend a second PlutusV2"
R4_REAL_HEADER CU-162 pascard lane/purpose selected [('purpose', 'proposing (the source matches PProposingScript and fails every other ScriptInfo; this surface has no proposing purpose clause - gap 13 - so the clauseless shell carries the purpose in this header only, never swapped to spending)', 9), ('lane', 'w5-cu-0162-pascard', 12)] problem None
R4_UNREPORTED_REPEAT '   lane: w5-cu-0162-pascard'
R1_STAGE_FAILURE exit 2; changed files 0; stage files 0
OPERATIONAL-ERROR install failed: R2 probe injected staging failure; all installed files restored
R7_MANIFEST_GUARD source_bytes/source_fingerprint changes ignored; entry change detected; nested fields retained
```

## Your runs

All route runs used the supplied installed binaries; no build was invoked. Paths used below:

```sh
R=/Users/angerman/Projects/zw3rk/cabol-rc-tools
B=/Users/angerman/Projects/zw3rk/cabol-r4ri-res01/_build/install/default/bin
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/rc-tools-r2-probes
A=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/rc-tools
export PYTHONDONTWRITEBYTECODE=1
```

From `$R`:

```sh
git diff db7e3d7e7..HEAD
python3 -m unittest scripts/test/family/test_verification_rebaseline.py scripts/test/family/test_convention_normalize.py
python3 scripts/test/family/verification_rebaseline.py --bindir "$B"
python3 scripts/test/family/convention_normalize.py --bindir "$B"
```

Unit tests: exit 0. Exact result:

```text
Ran 45 tests in 0.143s
OK
```

Complete output is `$P/unittest.txt`; the author's `$A/unittest2.txt` also reports 45 passing tests.

N-1 check: exit 1, the documented pending-change status. Exact summary:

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

`$P/n1-check.txt` is byte-identical to `$A/n1-check2.txt`: both are 101975 bytes. Progress stderr is separate in `$P/n1-check.err`.

H-3 dry run: exit 0. Exact census and plan summary:

```text
artifacts scanned: 770
lane-id zero-padding mismatches (header vs coverage): 146
lane-id form drift (pilot-/wave-/wN- or worse):        0
purpose-token '+' separators (canonical '/'):          73
date headers older than revision date:                 630
stale catalogue-map rows (vs dispositions.jsonl):      3
  header rewrites: 210 artifacts in 67 units
  ambiguous header shapes (skipped, reported): 0
  purpose values with '+' outside the token list (left alone): 5
  coverage.jsonl: 210 artifact_sha256 values updated (no other field); 65 of them replace a pin that already lagged the artifact bytes
  VERIFICATION.md: '## RC H-3 provenance' bullet added to 67 units
  route check (before vs after, temp copies): 210 unchanged, 0 differ
```

`$P/h3-dryrun.txt` is byte-identical to `$A/h3-dryrun2.txt`: both are 47962 bytes. Stderr is empty. The two catalogue repairs remain CC-0165/CC-0181 to `W7`; CC-0237 is explicitly left alone because dispositions has no different wave. Date drift remains census-only. Matching these numbers does not establish that all headers were found; the independent comparison below exposes the missing fields.

Independent scripts and exact outcomes:

```sh
python3 "$P/common.py"                 # prepares fresh sample; no reviewed imports
python3 "$P/census.py"                 # exit 0; independent scan vs tool selection/plan
python3 -u "$P/apply_proof.py"          # exit 0; byte/value oracle with no reviewed imports
python3 -u "$P/probes.py"               # exit 0; R1–R9 equivalent reproducers
python3 "$P/followup.py"                # exit 0; real-header and staging/manifest probes
```

Individual CLI stdout/stderr/command vectors are retained in `$P/*.stdout`, `$P/*.stderr` and `$P/*.command.json`. Scripts and positive-route evidence are retained there for reproduction. The author's proof tree `p2/` was not used as independent apply evidence.

## The apply proof

Fresh copies were made from the real tree under `$P/before`, with complete unit directories, all 75 matching ledger rows, matching catalogue/disposition rows, CC-0237 as an unchanged control, and copied locked fixtures. All ten requested units are present. The full 15-unit selection is:

```text
examples/corpus-idiomatic/cardano-2026-08-29/CU-001-cardano-foundation-template-anonymous-da
examples/corpus-idiomatic/cardano-2026-08-29/CU-005-cardano-foundation-template-auction-aike
examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken
examples/corpus-idiomatic/cardano-2026-08-29/CU-032-cardano-foundation-template-simple-walle
examples/corpus-idiomatic/cardano-2026-08-29/CU-043-sundaeswap-v3-contracts
examples/corpus-idiomatic/cardano-2026-08-29/CU-045-minswap-stableswap
examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps
examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components
examples/corpus-idiomatic/cardano-2026-08-29/CU-084-transaction-level-minting
examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold
examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol
examples/corpus-idiomatic/cardano-2026-08-29/CU-165-plinth-plutarch-comparison-sundaeswap-nf
examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example
examples/corpus-idiomatic/cardano-2026-08-29/CU-214-reward-governance-votes
examples/corpus-idiomatic/cardano-2026-08-29/CU-226-bifrost-bridge
```

The sample ledger contains 68 `accepted` and seven `recorded-gap` rows. Each tool was applied on its own fresh copy, `$P/n1-root-v2` and `$P/h3-root-v2`, and H-3 was also applied after N-1 on the N-1 copy to check the intended combined sequence:

```sh
python3 "$R/scripts/test/family/verification_rebaseline.py" --root "$P/n1-root-v2" --bindir "$B" --date 2026-10-13 --apply --yes
python3 "$R/scripts/test/family/convention_normalize.py" --root "$P/h3-root-v2" --bindir "$B" --date 2026-10-13 --apply --yes
python3 "$R/scripts/test/family/convention_normalize.py" --root "$P/n1-root-v2" --bindir "$B" --date 2026-10-13 --apply --yes
```

Each first and second apply exits 0. `apply_proof.py` imports neither reviewed implementation. Its oracle compares complete filename/type/raw-byte snapshots. For N-1, only the four owned bullet lines and appended provenance may differ; every other note byte and every other file must be identical. It independently invokes all 75 direct routes, verifies the ledger exit/state agreement, verifies every ordinary block's command/exit/state/full diagnostic, and preserves the two locked blocks. The 551-character CU-084 diagnostic is included.

For H-3, the oracle independently constructs expected artifact bytes from actual header value spans: only lane padding to a nonempty ledger value and recognized purpose-list separators may differ. Prefixes, spacing, explanatory suffixes, endings and code are compared exactly. Every touched ledger digest is independently recomputed with `hashlib.sha256` over the output artifact. Both parsed dictionaries and raw ledger lines must differ only in that digest; untouched rows and all 75 corpus state fields remain identical. Notes keep their complete original byte prefix plus provenance. Catalogue differences are limited to the two named `wave` values; CC-0237, dispositions, SOURCE.md, LIMITATIONS.md and locked fixtures remain identical.

The independent route oracle compares complete raw exits/stdout/stderr before and after each touched artifact. For successful Cardalog manifests it excludes only `source_bytes` and `source_fingerprint` and compares every remaining field plus exit/stderr. The repeated applies compare the entire snapshot and change no byte. Exact output:

```text
N1_SCOPE_PASS 15 units; 67 rewritten blocks; 2 locked blocks preserved; all other bytes unchanged
N1_ROUTE_AGREEMENT 73 blocks; longest diagnostic 551 characters; all commands/exits/states/full diagnostics agree
N1_IDEMPOTENCE_PASS exit 0; second apply changes zero bytes
H3_SCOPE_PASS h3 38 artifacts in 11 units; 38 digest-only ledger updates; 2 wave-only catalogue updates; all other bytes unchanged
H3_FULL_ROUTE_PASS h3 38 before/after pairs; all evidence identical except the two Cardalog source fields
H3_IDEMPOTENCE_PASS h3 exit 0; second apply changes zero bytes
H3_SCOPE_PASS integrated 38 artifacts in 11 units; 38 digest-only ledger updates; 2 wave-only catalogue updates; all other bytes unchanged
H3_FULL_ROUTE_PASS integrated 38 before/after pairs; all evidence identical except the two Cardalog source fields
H3_IDEMPOTENCE_PASS integrated exit 0; second apply changes zero bytes
INTEGRATED_IDEMPOTENCE_PASS N1 then H3; repeated applies change zero bytes
```

Full independent route evidence is `$P/n1-independent-routes.jsonl`, `$P/h3-independent-routes.jsonl` and `$P/integrated-independent-routes.jsonl`.

**Reviewer fixture correction:** my first sample selector used three-digit catalogue IDs instead of the actual four-digit IDs, omitting the matching catalogue/disposition rows. I corrected the scratch selector and repeated the complete apply proof and boundary suite on fresh copies. Only the final `*-v2`/`v2-*` copies and final logs above establish the catalogue/whole-batch results. Initial `apply-proof-provisional.txt` and `probes-provisional.txt` remain retained; their catalogue-phase evidence is superseded. Neither tool changed for this correction.

## The header census comparison

`common.header_candidates` scans the complete actual leading comment independently of `unit-id:` and independently of any consecutive key-run assumption. It scans every lane/purpose-shaped line case-insensitively, records its original line and value span, and stops at the actual comment/code boundary. I examined every extra candidate with surrounding source text. There are 1569 candidates: 1540 primary metadata fields (one lane and purpose for each of 770 artifacts), one additional repeated metadata lane in CU-162, 13 lowercase explanatory purpose paragraphs, and 15 capitalized explanatory purpose paragraphs. The explanatory paragraphs are not metadata and must stay untouched.

The tool finds both primary fields in **763 of 770 artifacts**. It silently omits 13 primary fields in seven artifacts and overlooks CU-162's additional repeated metadata field. This is not a missing-header artifact in the independent scanner: the scanner's `missing 0` means it found every primary header; `different spans/values 13` counts disagreements with the tool. Exact key comparison output:

```text
HEADER_CENSUS 770 artifacts; 1540 real lane/purpose fields; {'cabol': 154, 'pascard': 154, 'adabasic': 154, 'karda': 154, 'cardalog': 154}
HEADER_COMPARISON missing 0 omitted 14 different spans/values 13 ambiguous 0
CASE_INSENSITIVE_NARRATIVE_FIELDS 15
INDEPENDENT_PLAN 210 artifacts in 67 units; lane 146 purpose 73 matches tool True
PURPOSE_PROSE_LEFT_ALONE 5 matches tool True
```

The omissions are:

| Artifact | Real field lines missed by the tool | Why |
| --- | --- | --- |
| CU-171-marlowe-example-contract-for-difference.clog | purpose 9; lane 12 | A `source-sha256` continuation comment at line 7 ends the key run. |
| CU-172-marlowe-example-atomic-swap.clog | purpose 9; lane 12 | Same continuation shape. |
| CU-174-marlowe-example-escrow-with-collateral.clog | purpose 9; lane 12 | Same continuation shape. |
| CU-175-marlowe-example-guaranteed-coupon-bond.clog | purpose 9; lane 12 | Same continuation shape. |
| CU-182-marlowe-example-financial-swap.clog | purpose 9; lane 12 | Same continuation shape. |
| CU-234-hebi-example-contracts.clog | purpose 9; lane 12 | Same continuation shape. |
| CU-176-marlowe-example-cfd-with-oracle.abas | lane 14 | A multiline `purpose` description at lines 9–11 ends the key run. |
| CU-162-plinth-plutarch-comparison-guardrail-pro.pascard | repeated lane 81 | The first lane at line 12 is found; a repeated date/lane/reviewer stanza at the end of the same leading comment is silently ignored. |

Every listed file is in `examples/corpus-idiomatic/cardano-2026-08-29/<same unit directory>/`. `find_header` at `scripts/test/family/convention_normalize.py:135–143` breaks at the first non-key line and checks duplicate fields only within the surviving run. Its `problem` is `None` for all these files. This establishes a continuing R4 defect on real current inputs, rather than a synthetic header format.

The six omitted Cardalog purposes are already `spending` and their lanes already match the ledger. CU-176's lane also already matches. CU-162 has an empty ledger lane; neither repeated field is currently eligible for normalization. Therefore the independently computed **permitted rewrite plan is still exactly 210 artifacts, 146 lane fixes and 73 purpose fixes**, identical to the tool. I do not claim these omissions currently produce an incorrect digest or an extra/missing authorized header rewrite. They do invalidate the requested claim that the new parser finds the genuine header fields of every artifact, and prevent it from reporting the repeated metadata shape.

The five purpose values preserved outside token-list normalization are:

```text
CU-020-cardano-foundation-template-factory-scal.clog 'minting + spending'
CU-043-sundaeswap-v3-contracts.abas 'spending/minting/rewarding (pool is a spend+mint dual-purpose validator and manage is a withdraw-zero rewarding stake script; built as spending)'
CU-060-pyth-crosschain-cardano-components.pascard 'certifying/rewarding (dual-purpose source validator — certifying publish + rewarding withdraw; both unexercised on this surface per PAS-15(13), no purpose clause written — the CU-085 device)'
CU-134-plutus-scaffold.abas 'mixed (spending x2 + minting x2; built as spending)'
CU-159-cardano-open-oracle-protocol.abas 'mixed (spending x3 + minting x3; built as spending)'
```

Complete independent candidates, line/value spans, omissions and plans are `$P/header-census.json`; complete printed results are `$P/census.txt`.

**Required change, R4 only (remaining severity: MEDIUM):** recognize the real metadata fields across the current `source-sha256` and `purpose` continuation lines without sweeping explanatory paragraphs or body comments into the header. Account explicitly for CU-162's repeated metadata lane, through consistent identification or an explicit duplicate/ambiguity report. Add regressions using the real CU-171 Cardalog, CU-176 AdaBASIC and CU-162 PasCard shapes, and repeat the full independent census so every primary lane/purpose field is identified and no additional metadata field is silently excluded. Preserve all passing byte-preservation, prose-preservation, route and transaction tests. This does not require changing any field without a ledger-authorized rewrite rule or changing the currently justified 210-artifact plan.

## New findings with severity

None. The remaining MEDIUM issue above is the explicitly requested R4 follow-up. No new review dimensions were opened and no corruption of the current apply plan was observed.

## What you did not check

- No dune, lake, Nix/compiler build, UPLC evaluation, theorem/proof job, release qualification, push, publication or commit. The supplied binaries' underlying compiler correctness/provenance was not independently qualified.
- No apply ran on the real worktree. Positive apply evidence covers 15 complete units and 75 ledger rows; real-tree checks cover all 154 units/770 rows, and the header census covers all 770 artifacts. The remaining artifacts were not applied in a scratch full-corpus batch.
- Did not simulate power loss, process kill, disk exhaustion, concurrent writers or failure of rollback itself. Deterministic staging/installation/route failures were tested; this is not a crash-safe multi-file transaction claim.
- Did not audit unrelated schema, language semantics, catalogue dispositions, existing stale pins or future malformed-header formats. Missing-note skips and ledger-mismatch reporting retain their documented behavior; this review did not authorize broader changes to those contracts.
- The real worktree was clean at entry and remained clean after all probes, before this dossier was written. A byte-hash comparison over 1264 real corpus/ledger/locked-fixture files reported `REAL_TREE_BYTE_CHECK 1264 files; changed 0`. Only REVIEW-R2.md is an authorized worktree change; all probe scripts, inputs and logs are under `$P`.
