# CardaLog independent cleared correctness review — REQUEST CHANGES

**Exact range:** `d5eb11e31c3c7e07d36e70b0f43202ac23e52605..3acfec7727f6ba821c959d8e251d206cc88b24f3`.

**Candidate:** `/Users/angerman/Projects/zw3rk/cabol-cardalog-astra-completion-20260908`, clean at the stated tip before and after review. Astra xhigh review, independent of the writer. Reviewed only the CardaLog diff and necessary compiler/test dependencies. No repository source/test edits, commits, provider dispatches, full builds, install jobs, or pushes. Only these external reports and small isolated probes were written.

Read the recovered full root-dossier `CARDALOG-ASTRA-COMPLETION-HANDOFF-2026-09-08.md`, root `CLAUDE.md` provider/resource rules, and the relevant RB-01, RP-01 and UP-01 approval boundaries. No applicable `CONTEXT.md` was found. The short overwritten writer-final file and large session log were not used as evidence.

**Blocking finding — P2: assign narrowing origins from parsed occurrences, not a whole-line/name retrofit.**

Location: `src/cardalog/cardalog_public_private.ml:95–107`, called from `src/cardalog/residual_sc_narrowing.ml:1753–1761`.

The new mapper finds `tx` only when it precedes the first `(` on a source line. It also selects the first matching context token on a line, then rewrites every matching CPS variable according to its enclosing line number. However, the narrowing parser explicitly accepts multiple goals on one line (`residual_sc_narrowing.ml:615–641`). With valid `datum(...), tx(Ctx, Tx),` on one line, the scan finds no transaction occurrence and silently assigns transaction reads to the script occurrence. Putting the whole conjunction on one line also loses the second `Ctx` token. These are valid public compiler inputs, not malformed-source tests.

An independent copy of the existing installed compiler reproduced both failures. All three compilations below exited 0. Coordinates are Source Map v3 zero-based `(line, column)`:

| Input | Actual named `Ctx` coordinates | Required additional coordinate |
|---|---|---|
| Original new-test layout | `(1,11), (3,7), (5,3)` | None; positive control passes |
| Join only datum and tx onto one line | `(1,11), (3,7)` | `(4,51)` for `tx` |
| Join all body goals onto one line | `(1,11), (3,7)` | `(3,89)` for `tx` |

The generated maps still have `file = "out.uplc"`; the failure is occurrence ownership. The newly committed origin tests use a layout with separate script/tx lines and compare a deduplicated coordinate set. They do not exercise same-line occurrences or establish the origin of each generated use. Thus four passing origin cases and O0–O3 coverage of that one layout do not close this defect.

**Required repair:** retain exact parsed occurrence spans privately and assign them at the corresponding lowering/projection sites. Remove this whole-program variable-name/line classification from narrowing. Preserve public signatures and explicit declaration fallback. Add paired original/same-line controls and verify the relevant generated uses through O0–O3, including sibling isolation, file/output identity, repeat determinism and no-map behavior. Do not repair the tests by removing the missing occurrence or requiring an otherwise unnecessary newline.

**Other reviewed boundaries.**

- The ten enrolled routes use the strict shared profile for their relevant walks: FC00 has no variable-length walk; FC01 claim/port/refund, FC02, FC03 and FC07 use S8; FC05 uses S8 in both branches and O8 in Claim only; FC06 uses S8 in both branches; FC04 uses I64 and P64. The shared profile is abstract to clients and fixes `8/8/64/64`. I traced the changed calls through membership/count, output-sum and mint/input walkers. Signer cardinality precedes success; count validates the whole list; output, authority and policy walks cannot accept before the tail is checked. The mint inner-map singleton and unique-authority rules remain. Cancel does not invoke the output walk. No bounds/operation-semantics defect was found in this diff.
- The retained tests exercise the same installed compact UPLC after mandatory printer round-trip and direct/installed comparisons. Canonical wrong-purpose payloads cover all five incompatible purposes for every route. Missing/necessary signers and valid opposite-purpose source under the original basename provide substantive negative/positive controls. The retained identity assertions compare pretty, compact, map and fingerprint; blueprint files are retained and hash-checked, but these assertions do not independently compare a direct blueprint.
- Clearing backend `use_locs` avoids name-ordered queue authority while retaining fragment evidence/declarations. FC03's live path explicitly anchors context reads to `signatory_goal`, and its positive location test passes in the supplied log. This does not rescue the separate narrowing retrofit above.
- No `.mli`, production Dune module inventory, existing API guard, published map/golden, example source or shared source changed. New top-level `Enrolled` aliases in public implementation files are hidden by their unchanged `.mli` files; the helper lives in the existing private module. H11/H12 retained logs pass their exact interface/inferred-interface inventories and installed-client checks. No copied `Span_merge` helper or new public helper was found. H12 canonical Value and D123 implementation are unchanged.
- Explicit mapped `Surface.compile` requests now pass optimization through; supplied O0–O3 origin tests cover that path. Source-free no-map behavior is covered. This is not general config compliance: with mapping disabled, the pre-existing narrowing path still uses its default O1, and other config fields are not forwarded. I did not classify that unchanged legacy behavior as a new regression.

**Evidence and exact checks.** All paths below are under `/private/tmp/cabol-completion-20260908/`.

Independent `astra-cardalog-cleared-probes/verify.py` exited 0 under:

```sh
/nix/store/d72z8b7fvvcin2p84x7h5s0abkggplzc-coreutils-9.7/bin/timeout --kill-after=5s 120 python3 /private/tmp/cabol-completion-20260908/astra-cardalog-cleared-probes/verify.py
```

Its `verify.log` confirms clean exact HEAD, `git diff --check` exit 0, all 16 changed files within CardaLog ACL, changed production build copies matching candidate source, and exact patch SHA-256 `5a9e65e3e30f41472fe1e3c8edd4bb4bc9b4f5c70f0b26d586ef3d3f2ca2640a`. The old dirty worktree remains at `4a16249e8faebebd7338001fd68accc71359e7cb`; its current diff equals the preserved patch with SHA-256 `8a926717c03b8c1e9518d0b21591ab2c5e6b893eaccb141a98f2c4bdf7c90f81`. All 50 files in `astra-cardalog-rb01-final-artifacts/manifest.json` match their saved lengths/hashes.

The small probe used the same timeout command with `astra-cardalog-cleared-probes/probe.py`, sequentially, with a 25-second per-child bound and no Dune invocation. It copied the installed binary, SHA-256 `763528f6816f2c4e4a7ae29760ecca0d50858c55e5fd781acb03afef74f5228c`. Exact argv, sources, outputs and decoded coordinates are retained beside `results.json` and `probe.log`. The driver exited 1 because a fourth exploratory redeemer fixture was refused by existing checked preflight (`CLOG-E2004`, compiler exit 2). That fixture did not reach lowering and supports no origin finding. The positive control and both same-line counterexamples all compiled successfully; `verify.py` separately validates those observations. No compiler/probe timeout occurred.

Writer-run evidence was reviewed, not rerun:

| Supplied log | Verified result |
|---|---|
| `astra-cardalog-full-retry.log` | 680 passing cases in 33 completed suites; aggregate alias exit 1 |
| `astra-cardalog-rb01-final.log` | 10/10, exit 0; 142 explicit retained-UPLC executions |
| `astra-cardalog-test_l4_public_compile.log` | 10/10, exit 0 |
| `astra-cardalog-test_public_compile_atomic.log` | 15/15, exit 0 |
| `astra-cardalog-api/` | H11 2/2 and H12 3/3; ABI/dispatch controls pass |
| `astra-cardalog-examples.log` | Five examples compile; exit 0 |
| `astra-cardalog-install.log` | Exit 1: AdaBasic `replace_success_halt` lacks `TLocated` case |

The 715-case total and 142-execution total are supported by the logs. They are not a passing aggregate alias/install gate. The isolated candidate does not contain the later root AdaBasic adaptation; this review neither merges it nor attributes that outside-ACL blocker to CardaLog.

**Decision and proof limit:** REQUEST CHANGES for the exact range above, due to the confirmed narrowing origin defect. No runtime slot is needed to establish this verdict. After repair, the controller should schedule the focused origin gate; full CardaLog alias/install checks belong on the composed reviewed tree with the AdaBasic adaptation, under the root testing schedule. This review grants no integration, artifact promotion, Wave 6, PREP_CEK or push authority.
