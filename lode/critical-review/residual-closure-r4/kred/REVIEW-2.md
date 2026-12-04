verdict: ACCEPT
# Karda membership-vector all-hold reduction — second fix
reviewer: gpt-6.1-sol (codex CLI, fresh context; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Independent review of `2336d13d6` on `family/karda-reduce-unknown-fix`: `src/karda/locked_emit.ml`, `test/karda/dune`, and `test/karda/test_karda_reduce_membership.ml`. Read the earlier ACCEPT dossier without reopening `f633e1d24`. Used the supplied before/after binaries; no build or commit.

## Findings

**Findings in changed code: none.** The repaired `LAllVec (LInVec ...)` paths emit the required Boolean all-hold fold; the forwarding limitation below prevents some other forms from compiling.

- `locked_emit.ml:491`, `:496`, `:498`, `:692`, `:711`: bare `LInVec` retains `~sum:true`; `+/` passes true and `&/` passes false through the shared helper. The checker fuses bound names and transitive aliases into `LInVec` (`src/karda/locked_check.ml:436`); vector bindings emit nothing (`locked_emit.ml:1017`). Direct, bound, aliased, and dual-use vectors therefore select the appropriate fold independently. Passing a literal membership expression to a reducing helper also works. Count and bare-expression UPLC files are byte-identical before/after. Vector comparisons remain refused (`locked_check.ml:363`); passing a vector to an ignoring helper also produces identical bytes.
- The all-hold accumulator starts as Boolean true, retains it for matches, and stays false after any miss (`locked_emit.ml:259`, `:277`, `:285`). It continues traversal. Empty needles return true. This agrees with the fold comment (`:232`), KRD-08/KRD-10 (`lode/language-family/corpus-translation-2026-09-17/sections/karda.md:106`, `:133`), and the checker's Boolean result for `&/` (`locked_check.ml:453`; representation `src/karda/locked_ast.ml:353`). Independent probes reject a malformed later signatory even after a match.
- Tests are value-level and discriminating: compile through `Surface.compile_auto`, apply real Data to emitted UPLC, require exact Unit success or exactly `Failure("error term")` (`test/karda/test_karda_reduce_membership.ml:87`, `:90`, `:92`, `:102`; `src/backend/eval_reference.ml:970`, `:974`). No vacuous assertions. Both-present/one-missing/none-present/empty cases and opposite count/hold expectations cover the bug (`:120`, `:131`, `:142`, `:160`). Mixed-program negative cases fail the count first; the two positive cases independently establish true and false hold results. The new Dune stanza runs sequentially (`test/karda/dune:562`).
- Fixture shape is correct for the exercised contract: TxInfo Constr 0 has 16 fields, with the real signatory list at zero-based field 8 (`test_karda_reduce_membership.ml:29`; `src/common/plutus_v3.ml:19`, `:29`). ScriptContext, spending ScriptInfo and Just match `plutus_v3.ml:11`, `:63`, `:136`; the five-field datum matches `src/family_datums/family_datums_data.ml:736`. Other test TxInfo fields are unread `I 0` placeholders, so the unit fixture is not recursively ledger-valid. My `pluc` contexts instead use typed fields and a matching spending input with the inline datum.

**Medium, pre-existing; non-blocking for this fix:** general forwarding of a *bound* vector remains broken. `allHold:{[mask] &/mask }; ... allHold[signed]` fails before and after with `locked_surface: unbound name mask`; an identity helper returning the vector followed by `&/forwarded` fails with `locked_surface: unbound name forwarded`. The helper's fresh check environment (`locked_check.ml:814`, `:837`) cannot resolve the caller's stored vector through `vector_of`; skipped vector bindings then leave the name unavailable (`locked_emit.ml:1018`, `:316`). These do not reach the repaired `LInVec` arm. Literal-vector helper arguments succeed. This ACCEPT does not claim arbitrary vector forwarding is fixed. Both `check` and `compile` return exit 1, empty stdout, and these exact respective stderr lines:

```text
locked_surface: unbound name mask
locked_surface: unbound name forwarded
```

## Your probes

[Reproducer](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes/review_probes.py), [all 147 commands with exact exits/stdout/stderr](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes/records.json), and [full exact harness output](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes/summary.txt). Final harness command `python3 "$P/review_probes.py" --resume` exited 0; resume reused unchanged completed invocations, so each built suite ran once. Paths:

```sh
W=/Users/angerman/Projects/zw3rk/cabol-kred-fix
P=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes
A="$W/_build/default/src/karda/karda_main.exe"
B=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/grok/kred2/karda-before2.exe
```

From `$W/_build/default/test/karda`, both commands exited 0:

```sh
OUNIT_RUNNER=sequential ./test_karda_reduce_membership.exe -no-cache-filename -no-output-file -no-output-html-dir -no-output-junit-file
OUNIT_RUNNER=sequential ./test_karda_reduce_unchecked.exe -no-cache-filename -no-output-file -no-output-html-dir -no-output-junit-file
```

Exact stdout, membership then unchecked (optimization stderr is preserved in the records):

```text
....
Ran: 4 tests in: 0.31 seconds.
OK
......
Ran: 6 tests in: 0.17 seconds.
OK
```

The harness runs `"$A" check "$P/NAME.karda"` and `"$A" compile "$P/NAME.karda" -o "$P/NAME.after.uplc"`, then the same commands with `$B` and `.before.uplc`. Required evaluation commands, for each `NAME=bound-all,direct-all` and `CASE=present,one-missing,empty-declared`:

```sh
pluc --timeout 10 --trace "$P/$NAME.after.uplc" --arg "$(cat "$P/$CASE.arg")"
```

Exact returned harness lines (raw evaluator output is represented with Python string escapes):

```text
bound-all/after/present: exit=0 stdout='(program 1.1.0 (con unit ()))\n' stderr='({cpu: 39808657 | mem: 135366})\n' expected=accept pass=True
bound-all/after/one-missing: exit=1 stdout='' stderr='/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes/bound-all.after.uplc:114:471: Evaluation error: Encountered error term\n' expected=reject pass=True
bound-all/after/empty-declared: exit=0 stdout='(program 1.1.0 (con unit ()))\n' stderr='({cpu: 20629809 | mem: 78518})\n' expected=accept pass=True
direct-all/after/present: exit=0 stdout='(program 1.1.0 (con unit ()))\n' stderr='({cpu: 39808657 | mem: 135366})\n' expected=accept pass=True
direct-all/after/one-missing: exit=1 stdout='' stderr='/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes/direct-all.after.uplc:114:471: Evaluation error: Encountered error term\n' expected=reject pass=True
direct-all/after/empty-declared: exit=0 stdout='(program 1.1.0 (con unit ()))\n' stderr='({cpu: 20629809 | mem: 78518})\n' expected=accept pass=True
```

Before-fix evaluation of these same six cases exits 1, empty stdout, and exactly `Type mismatch: Expected bool constant` plus newline. After-fix alias and literal-helper cases also pass; both operators on one binding give count=1/hold=false, count=2/hold=true, and empty count=0/hold=true. Extra probes cover no signers present, no signatories, reordered and duplicate needles, and malformed later signatories. The latter's exact stderr is:

```text
Type mismatch: unBData((I 0)) failed: expected B (bytestring), got major type 0 (integer)
```

Independent file-byte comparisons all report `identical=True` (each compiler exits 0). Exact hashes/sizes:

```text
bound-count: bytes=43916 sha256=d638817575a6e2ac7d6a8e877e29a49294cfaeba101c107ab2f70a6b1bcf1289
direct-count: bytes=43916 sha256=d638817575a6e2ac7d6a8e877e29a49294cfaeba101c107ab2f70a6b1bcf1289
bare-statement: bytes=42798 sha256=52f2a8d1fa821b9340172f71642656f2cf5a0620ae86ce00e1325e61de7d4a92
passed-unreduced: bytes=21384 sha256=2bd1d03a922c81bfd54fb6de0df94e8106c1e240de7e557410ec2d89671952dc
```

The unreduced comparison probe exits 1 in both binaries with empty stdout and exactly:

```text
KARD-E2823 line 5, column 27-line 5, column 28: a Boolean vector is not a scalar: reduce it first (KRD-08)
```

Ten fresh spot-checks use `"$B" compile "$W/FILE" -o "$P/spot-N.before.uplc"` and `$A`/`.after.uplc`, comparing files as bytes. Exact summary:

```text
pluc: 69/69 expected outcomes
spot test/family/locked_fc01/family_vesting_claim.karda: before=0 after=0 identical=True bytes=63184
spot examples/karda/shared_signer_count.karda: before=0 after=0 identical=True bytes=63209
spot examples/karda/shared_paid_to.karda: before=0 after=0 identical=True bytes=102154
spot examples/karda/shared_valid_from.karda: before=0 after=0 identical=True bytes=36038
spot examples/family/contracts/FC00-always-accept/karda/port.karda: before=0 after=0 identical=True bytes=6479
spot examples/family/contracts/FC03-multisig-threshold/karda/port.karda: before=0 after=0 identical=True bytes=63365
spot examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda: before=0 after=0 identical=True bytes=44338
spot examples/family/contracts/FC06-htlc-hashlock/karda/refund.karda: before=0 after=0 identical=True bytes=117497
spot examples/family/contracts/FC02-hello-owner/karda/port.karda: before=0 after=0 identical=True bytes=34247
spot examples/corpus-idiomatic/cardano-2026-08-29/CU-145-plutus-apps-use-case-multisig-state-mach/CU-145-plutus-apps-use-case-multisig-state-mach.karda: before=0 after=0 identical=True bytes=20873
spot-check: same=10 differ=0
```

## What you did not check

No dune/lake/build, full 178-file census, other-language suites, proof qualification, source-map comparison, performance qualification, or independent binary rebuild/provenance proof. Only ten existing `.karda` files were spot-checked against the author's `same=178 differ=0` claim. [Binary fingerprints](/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/kred2-probes/binaries.json) identify the supplied compilers. Modified only this dossier and files under the authorized `kred2-probes` directory; no commit.
