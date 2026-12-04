# CardaLog optimization-request repair — ready for independent review

Candidate: `0a8b39e6533b1a1da828a837de15951a0609be6f` (clean).
Base: `27eb489efc1b4ab1161e503e24325eb141403032`.
Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`.
Branch: `family/cardalog-astra-completion-20260908`.

The explicit no-map narrowing route previously discarded the caller optimization and sent O1 to the backend. The backend correctly forced this unmapped Residual artifact to O3, but consequently reported “requested O1” for O0/O2 and emitted a spurious force notice for O3. The fix preserves the actual request while retaining the shared O3 minimum and all artifacts.

## Commits and scope

- `6d7bea55e`: test-only RED; four additive O0/O1/O2/O3 cases in the existing B05 suite. No original assertion changed.
- `0a8b39e65`: source-only fix in three CardaLog files. The existing private `Cardalog_public_private` module holds an optimization-only domain-local context with exception-safe save/restore. `Surface.compile` enters it only for explicit false-map configuration; `Residual_sc_narrowing.compile` reads it when no mapped output context exists, with the same O1 absent-config default. Mapped construction and other config fields are untouched.
- No `.mli`, Dune, CLI, shared backend, example, map, golden, or other-lane edit. No new public helper/module/type. No push or integration.

The private context is needed because the installed narrowing compile signature cannot acquire a config argument. It does not create an output context, so it cannot enable origins or source maps. The mapped optimization still takes precedence. Fun.protect restores the previous per-domain value on return or exception; tests cover sequential interleaving, not a new parallel stress test.

## Paired verification

Both runs used exactly:

```sh
nix develop -c bash -lc 'timeout 180 dune exec -j1 test/cardalog/test_b05_origins.exe -- -runner sequential'
```

An outer Python subprocess limit of 190 seconds bounded shell entry too.

RED: exit 1, 11 cases, exactly 3 failures (O0/O2 wrong request text, O3 spurious force). O1 positive and seven existing B05 tests passed. 18.93 seconds including shell/build; OUnit 2.93 seconds.

GREEN: exit 0, 11/11, 23.14 seconds including incremental build; OUnit 3.41 seconds. This is the Dune-built native executable, not the previously invalid bytecode probe.

The new cases assert exact force diagnostic severity/origin/message; no O3 force notice; effective O3 and absent source map for every unmapped request; entire artifacts equal to absent-config/raw artifacts; mapped effective requested level and present map; deterministic complete mapped and unmapped outcomes under interleaving; absent-config outcome unchanged after explicit calls. The unchanged existing B05 tests also cover raw parse/compile equality, exact parsed occurrence ownership, mapped O0–O3, same-line ownership, retained UPLC within layouts, and the public tooling route. No protected oracle was changed.

All source/test diff checks passed. The checked native binary and source SHA256 values are in `cardalog-config-request/attestation.json`.

## Public interface evidence and binary limits

Forty existing public build CMIs were copied before the source repair. Thirty-seven remain byte-identical; `Residual_sc_narrowing`, `Residual_sc_surface`, and `Surface` differ. Metadata confirms changes to their own CRCs and imported private/transitive CRCs. This is not a claim of raw CMI binary identity or old compiled-client reuse.

Full `ocamlfind ocamlc -i` output for all three changed-CMI public units was checked against the existing protected H11 inferred-interface hashes, using the candidate sources and available candidate package dependencies:

| Unit | Existing protected hash | Candidate |
|---|---|---|
| residual_sc_narrowing | b37d938cc41caf0ec241b9849ee12bdd | exact match |
| residual_sc_surface | 24f4fc9bd1f602a29cb837ab2cd25403 | exact match |
| surface | eac066ee214c0af817f2b765c47d0f82 | exact match |

All three inference commands exited 0; complete outputs and commands are retained. No guard or expected hash changed. This establishes unchanged inferred source interfaces for these units, not a full install/archive/client gate. The first `nix develop -c ocamlobjinfo` attempt timed out at 60 seconds for an undetermined reason; preserved as `cmi-objinfo-nix-timeout.txt`. Direct metadata reads with the existing Nix-provided OCaml 5.3.0 tool succeeded within individual 10-second limits. No compiler/build test failed after the source fix.

## Evidence and remaining gates

Evidence directory: `/private/tmp/cabol-completion-20260908/cardalog-config-request/`.
`red.{json,stdout,stderr}`, `green.{json,stdout,stderr}` retain exact commands, exits and diagnostics; `inferred-interface-comparison.json` and full inferred `.mli` outputs preserve interface checks; `public-cmi-comparison.json`, before CMIs and metadata files preserve exact binary differences.

No full install, full lane, installed byte/native-client, external CLI artifact corpus, or frozen-map gate was run: the controller reserved those heavyweight slots for PasCard then RP40. CLI source and mapped branch are unchanged and the existing public tooling B05 checks pass; do not inflate that into a full retained CLI-byte corpus comparison. No expectation refresh is authorized or proposed. The independent reviewer should review only `27eb489ef..0a8b39e65`; the existing R2 approval remains attached to its immutable base. Follow with the already scheduled full install/API/lane gates when the controller grants a slot.
