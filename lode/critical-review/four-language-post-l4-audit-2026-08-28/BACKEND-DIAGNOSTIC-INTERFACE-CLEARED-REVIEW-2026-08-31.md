# Backend diagnostic interface — cleared GPT-5.6-sol xhigh review

## Candidate

- Base: `9929450fa3d56448c78d645b2acbf7178cbe4cba`
- Interface RED: `533dca15556326ce4d7ad01b1212e219752db8ba`
- Initial interface GREEN: `278023d30a7c54198fe0679b3fb83450bac7fbef`
- Selection RED: `d3df1b7f3`
- Final backend GREEN: `beaaf13c84e239b0b1f2ee14b7c51f0069e94e4c`
- Review-range hygiene repair: `10a4e2fe8076351fd37d4916c78e2f70770a70fa`

## Review round 1 — REJECT

Medium — the new public interface documented behavior that the implementation
did not provide.

- `family_diagnostic_emit.mli` said `stderr_line` selected the first error
  with a primary location, and that `emit_failure` returned false only when no
  located error existed.
- `family_diagnostic_emit.ml` first selected any `Error`, then inspected only
  that diagnostic. Thus an unlocated error before a located error returned
  `None`.
- A located error could also fail protocol code or span validation, but the
  interface did not document that case.
- The installed external probe called only `stderr_line []`, so it could not
  detect either mismatch.

The reviewer recommended a mixed unlocated/located test followed by either
first-protocol-valid selection or exact documentation of the narrower
behavior. All other evidence passed: the range was linear; the interface RED
failed at the missing `.mli` census; the census had 19 public backend modules
and 19 interfaces; installed bytecode/native consumers linked and ran; 209
backend tests and `@install` passed; and the range was trailer-clean.

## Repair

`d3df1b7f3` adds an installed external client with an unlocated Error, a
protocol-invalid located Error, and a valid located `KARD-E2001` Error. It
requires the exact LF-terminated family diagnostic line. At that RED commit,
the installed client fails at the assertion.

`beaaf13c8` uses `List.find_map` to select the first protocol-encodable located
Error. It skips non-errors, unlocated errors, and invalid protocol values. The
interface now states that exact contract.

## Review round 2 — REJECT

The backend finding was fully resolved. The reviewer rejected the full range
only because the intervening CardaLog work-order commit `4c58ae980` contained
five trailing-space lines. The diagnostic-only subrange passed
`git diff --check`.

`10a4e2fe8` removes only those five trailing spaces.

## Final review — APPROVE

Findings: none.

- `10a4e2fe8` changes only the five reported trailing-space lines.
- `git diff --check 9929450fa..10a4e2fe8`: PASS.
- Backend test, implementation, and interface blobs are identical between
  `beaaf13c8` and `10a4e2fe8`.
- Trailer scan: clean.
- Reviewed paths: clean.
- The 43 protected source maps and four `_build_*` directories remain
  unchanged.
- The independently reproduced RED and passed GREEN gates remain valid.

The exact GREEN gate was:

```sh
timeout 1200 nix develop -c bash -lc \
  'make test-common-findlib-link && make test-backend && dune build @install'
```

Both installed consumers returned
`d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73`;
all 209 backend tests passed.

## Verbatim review transcripts

### Round 1

> REJECT
>
> Medium — the new public interface documents behavior that the implementation
> does not provide.
>
> - `family_diagnostic_emit.mli:7` says `stderr_line` selects the first error
>   that has a primary location, and line 16 says `emit_failure` returns false
>   only when no located error exists.
> - `family_diagnostic_emit.ml:7` first selects any `Error`, then checks only
>   that diagnostic's `primary` at line 13. Thus
>   `[unlocated_error; located_error]` returns `None` and `emit_failure` returns
>   `false`.
> - A selected located error can also return `None` when
>   `Family_diagnostic_cli.stderr_line` rejects its code or span, but the
>   interface does not document this.
> - The external probe at `test_common_findlib_link.sh:134` calls only
>   `stderr_line []`; it cannot detect either mismatch.
>
> Recommended repair: test mixed unlocated/located errors, then either make the
> implementation search for the first protocol-valid located error or document
> the exact first-error and protocol-validation behavior.
>
> All other requested evidence passed:
>
> - Range is linear: `9929450fa → 533dca155 → 278023d30`.
> - Diff contains only two files and 23 insertions.
> - Isolated RED reproduction exited 1 exactly at the missing
>   `src/backend/family_diagnostic_emit.mli` census check.
> - Dune census is complete: 19 public backend modules and 19 matching `.mli`
>   files; no missing or extra interfaces.
> - Exact bounded command passed:
>   `timeout 1200 nix develop -c bash -lc 'make test-common-findlib-link && make test-backend && dune build @install'`
> - Fresh installed bytecode and native consumers both linked, ran, and
>   returned
>   `d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73`.
> - Backend tests: 209 passed.
> - Install manifest includes the module's `.cmi`, `.cmti`, `.cmx`, `.ml`, and
>   `.mli`.
> - `git diff --check`: pass. Trailer scan: clean.
> - Git status stayed unchanged. The 43 protected sourcemaps and four
>   `_build_*` directories remain present; reviewed source paths are clean.
> - No files were edited, staged, deleted, or signed.

### Round 2

> Findings
>
> - Low — the full exact range fails `git diff --check`. Intervening unrelated
>   commit `4c58ae980` adds a 113-line CardaLog work order with trailing
>   whitespace at lines 3–7 of
>   `WO-OX-CARDALOG-LC3D-BOUND-REPAIR.md`. The diagnostic-only subrange
>   `4c58ae980..beaaf13c` passes `git diff --check`.
>
> The prior diagnostic finding is fully resolved:
>
> - `List.find_map` now skips non-errors, unlocated errors, and
>   protocol-invalid located errors.
> - The `.mli` documents protocol-valid selection and fallback behavior.
> - Follow-up RED `d3df1b7f` reproduced independently: installed bytecode
>   consumer failed at the new assertion, exit 2.
> - Exact GREEN gate at immutable commit `beaaf13c` passed:
>   `timeout 1200 nix develop -c bash -lc 'make test-common-findlib-link && make test-backend && dune build @install'`
> - Bytecode and native installed consumers both returned
>   `d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73`.
> - All 209 backend tests passed.
> - Trailer scan is clean.
> - The isolated GREEN checkout stayed clean.
> - The controller tree still has exactly 43 protected sourcemaps and four
>   `_build_*` directories; reviewed paths remain clean.
>
> REJECT

### Final round

> Findings: None.
>
> - `10a4e2fe` changes only the five reported trailing-space lines.
> - Full-range `git diff --check 9929450fa..10a4e2fe`: pass.
> - Backend test, implementation, and interface blobs are identical between
>   `beaaf13c` and `10a4e2fe`.
> - Trailer scan: clean.
> - Reviewed paths: clean.
> - All 43 protected sourcemaps and four `_build_*` directories remain
>   unchanged.
> - The previously reproduced RED and independently passed GREEN gates remain
>   valid.
>
> APPROVE
