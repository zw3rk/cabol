# PasCard scoped test-fix review

**APPROVE — only commits `729d4f2d26f2dfa719c52fe2b68b50eb8965730c` and `d36bdcfaac4898a518832c685c95e38366bac48f`, relative to `ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2`.**

No blocking finding in these two test fixes. This approval is not a full PasCard gate result, an approval of other test oracles, or an artifact qualification.

Review date: 2026-09-08. Review began at 03:04:18 UTC and completed within the requested 600-second bound. Repository: `/Users/angerman/Projects/zw3rk/cabol-pascard-astra-completion-20260908`.

## Scope and method

Read immutable Git objects for the candidate, base, approval record, and supporting source. Confirmed the direct chain `ce2abd646 -> 729d4f2d2 -> d36bdcfaa`. Read current controller `CLAUDE.md` at immutable controller head `e5680baa5701361a766e47cb6a9c75f3cdd2eb64`, including the Astra-only provider rule and serialized heavyweight-build/resource rules. No `CONTEXT.md` exists in the candidate tree. The candidate `AGENTS.md` points to `CLAUDE.md`.

The complete delta is exactly two files, 26 insertions and four deletions:

- `test/pascard/test_pascard.ml`: Git blob `f08e1686365d9435bb6ce439adfb11a144360a09`.
- `test/pascard/test_pc03_installed_api.ml`: Git blob `b7ec12a5fc94a1d0af1444f00deb8a60c8b98a6b`.

No product source, client fixture, Dune rule, inventory test, generated artifact, or other oracle changes in this range. No repository edits, build, full gate, nested agent, provider dispatch, push, or process signalling occurred. The only file written by this review is this requested external report. External evidence was read and hashed; installed files were not executed or changed.

## `729d4f2d2`: located CPS evidence walkers

At candidate lines 4428 and 4448, `cps_has_primop` and `cps_has_value_builtin` each add only `TLocated (_, t)` to the existing recursive arm for `TSelect`/`THalt`. Each recurses into the child with the original target. Neither returns unconditional success, suppresses an exception, changes another constructor arm, or modifies a prior assertion.

This matches the immutable CPS definition at `src/cps/cps_ast.ml:144`: `TLocated` carries a source location and a term and is explicitly semantically transparent. Its existing `strip_locations` implementation also descends through the child. Ignoring the location while continuing the evidence walk is correct.

The new test at line 4451 uses `TPrimApp (PAdd, [], "k")` and `TValue (VBuiltin "fix")`. For each of zero, one, and two location wrappers, it checks all four cases: present primop, absent primop, present builtin, and absent builtin. That is 12 assertions, six positive and six negative. The zero-wrapper case preserves ordinary behavior; the wrapped cases catch both missing traversal and a false-positive implementation. The new test is registered once in the existing suite at line 10993.

An independent exact-inverse byte check removed only the two new arms, the new test function, and its suite registration. The result was byte-identical to the base file. Thus all pre-existing test bodies, expected values, and suite entries remain intact. Existing callers gain transparent location traversal without an oracle change.

The preserved `ce2` full-lane log contains warning-8 build failures for both original walkers and names `TLocated (_, _)` as the missing case. The supplied new focused log reports `OK: Cases: 408 Skip: 407`, in 0.49 seconds: one selected regression passed. This is not 408 executed passing tests.

## `d36bdcfaa`: exact PC-UP01-CMI decision

Read `lode/critical-review/four-language-post-l4-audit-2026-08-28/APPROVAL-PACKET.md`, lines 1587–1616, from approval commit `229e60aa4fa75d6b73cc2d361c697702513bdeb3`. The current immutable controller packet retains that decision. It records a supervisor decision under user delegation, before application, covering precisely two constants and an accurate dependency comment at installed candidate `ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2`.

| Constant | Base | Candidate / approved |
|---|---|---|
| `lower_cmi_digest` | `9d920dda7db20ea0e21f211deb8771a2` | `b77c16ebed4391b52a2b7e254b2893ee` |
| `pascard_cmi_digest` | `0649482300059d2b94f4bef6123b79a2` | `374cc50e0d31225fd8e8cfbef6d318ef` |
| `surface_bridge_cmi_digest` | `cccb474bea8a15b423e51365169cf088` | unchanged |

The new comment accurately attributes the Lower/Pascard CRC movement to the approved located CPS/UPLC dependency rebuild and states the consumer rebuild requirement. These are the units' self CRCs, obtained from their imported-interface tables; dependency changes account for their movement. The comment does not authorize a new PasCard source signature or module inventory.

An independent exact-inverse byte check removed only the three added comment lines and restored the two old constants. The result was byte-identical to the base PC03 file. All three tests, digest assertions, bridge recovery-symbol rejection, installed source-client compile/run checks, warning-as-error handling, and the negative old exhaustive matcher remain unchanged. All other files, including client sources and inventory checks, are outside the delta and identical to base.

## Installed evidence and provenance

`FINAL-CMI-DECISION-EVIDENCE.json` has the exact requested SHA256:

`8d4331ba0bbb50727aac8fb4bdd863b60e1bef83577b64dd4efd00703d7be81c`

The external file is byte-identical to `PASCARD-FINAL-CMI-DECISION-EVIDENCE.json` archived in `229e60aa4`. Its head is exact `ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2`, source status is clean, and its inventory records 21 public plus 11 private units, with no extra or missing units. Its Lower/Pascard self CRCs equal the approved constants; Surface_bridge has no recorded import delta.

The recorded Lower import movement includes the CPS AST CRC and newly imported common/Ast dependencies. Pascard's recorded movement includes CPS AST, field analysis, backend input, and UPLC AST dependencies. This supports the dependency-rebuild explanation.

Independent read-only hash checks of all 32 currently installed CMI files matched the immutable archived `ce2` measurements. An independent filesystem inventory comparison found exactly those 32 names, with no extra or missing CMI. The three protected CMI SHA256 values are:

- Lower: `dc678f389bdc437d46b7500432165882d35f3aa81cddf63aeb06bdf99925cb5b`.
- Pascard: `1c610cb3f582b019c229d799e2a3b7fbe4023c18ae7b80245bc0f635561b1486`.
- Surface_bridge: `7fb15478e7cca86c1b5e96de7bf099b5e4ca853cc35bc9dc3c7ca87168bb78e3`.

Verified all 16 public MLI paths in the archived source-interface evidence, and `ast.ml`, byte-identical from D04 `c7a82976c` to the final candidate. The only MLI differences over that wider supporting interval are the already recorded private `parse_checked.mli` and `parse_type_meta.mli`. PasCard product source is identical from `05aa1b31b` to `ce2`, and from `ce2` to this review candidate.

Verified the Dune library `modules` and `private_modules` declarations against the archived inventory at D04, `ce2`, and the candidate. The 31 explicit modules plus wrapper yield 32 installed units, with 11 private. A first, overly broad check for whole-file Dune equality failed: the earlier product work added `script_record.ml` preprocessing for `product_compile`. Inspection showed this does not change the module declarations. The corrected inventory-specific check passed. Whole-file Dune equality to D04 is not claimed, and that earlier implementation was not re-reviewed here.

The immutable decision packet records `timeout 900 dune build -j 1 @install` as GREEN, exit 0, at `ce2`. This review corroborates the measured installed outputs; it did not rerun that build. The archived focused results and original PC03 log show the old pin failed while both client controls passed. The supplied new `final-approved-cmi-green.log` reports all three PC03 tests passing in 4.62 seconds, with no skips.

## Commands, outcomes, and limits

Executed read-only Git inspections including `git show` for each named immutable object, `git diff --stat ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2 d36bdcfaa`, and `git diff --check ce2abd6464e05cd323ea4ed2dad70ff5b766c5f2 d36bdcfaa`. The whitespace check exited 0. Inline `python3 - <<'PY'` checks used `git show` output for exact-inverse source comparisons, parent/path assertions, archived JSON equality, public-interface equality, module declaration comparisons, and SHA256/inventory checks. Those final scoped checks passed. Each Git subprocess in those checks had a 30-second timeout; no long-running check was started.

Read the four supplied logs under `/private/tmp/pascard-astra-completion-20260908/`:

| Log | Observed content | SHA256 |
|---|---|---|
| `final-walker-focused-build.log` | empty | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `final-walker-paired-green.log` | one pass; 407 skipped | `f1123b3201212691145080031007aca2c72d89d0c85dd310f93ca70342bf981e` |
| `final-approved-cmi-build.log` | empty | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `final-approved-cmi-green.log` | PC03 3/3, OK | `8e3c0943cc0f479c60f9011870a94f553e38f03b54d3d50462eb5c41cec5bfb8` |

Empty build logs do not independently establish an exit code. The new runner logs also do not embed a source commit or binary attestation; they are supplied execution evidence, not independently reproduced final-candidate runs. The immutable source diff, archived decision, measured installed hashes, and source-interface checks establish the scoped change identity. No stronger runtime provenance is claimed.

Per the explicit review limits, no build, `make test-pascard`, full 408-test run, or copied executable check was run. The full 408-test suite and whole-lane gate remain pending at the final candidate. The preserved prior `ce2` full-lane log ends in failure and includes the separate size, fingerprint, bound, and P3 failures identified in the request. Those oracles were not changed, approved, or diagnosed by this review. The next required validation belongs to controller scheduling: the final 408-test suite and full lane after this scoped review.

**Final disposition: APPROVE these two scoped test fixes only.** All existing approval boundaries, resource limits, no-push restriction, Wave 6 freeze, and PREP_CEK qualification limits remain in force.
