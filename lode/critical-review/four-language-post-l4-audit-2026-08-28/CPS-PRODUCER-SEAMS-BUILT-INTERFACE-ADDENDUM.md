# Actual built Optimize interface — bounded addendum

**PASS:** a copied-CMI client can access `Cabol_cps.Optimize.optimize_term`; a paired client cannot access the new private `scalar_substitution_uses` helper. This measures the actual built Optimize interface. It is not a claim that every final CMI or any publication artifact has been accepted.

Source remains clean at `677b2bef329a8f2aa61aca252620e363000d6804`. The matching tracked `src/cps/optimize.mli` exists, is 3,763 bytes, declares `optimize_term`, and does not declare `scalar_substitution_uses`. Its bytes match the exact Git commit. No API exception or source edit was needed.

The actual input was copied from:

```text
/Users/angerman/Projects/zw3rk/cabol-constant-origin-repair-20260908/_build/default/src/cps/.cabol_cps.objs/byte/cabol_cps__Optimize.cmi
```

It is **11,896 bytes**, SHA256 **`86cc94d9064d2b175a72cc663fac806239f0669eb73a0ca805ec6380b91666ca`**. `ocamlobjinfo` reports unit `Cabol_cps__Optimize`, interface CRC `6c802d9620e42c7843e565bce06a1e78`, and its exact imports. That complete output is retained; objinfo metadata alone is not treated as a list of exported values.

The probe copied 34 actual CPS/common CMIs, with original paths, byte lengths and SHA256 values recorded. Clients compiled in an owned scratch directory with only `-I inputs`, containing those copies. The compiler had no source-worktree include path and did not read or compile the implementation. All copied and actual CMI bytes were rechecked unchanged after the probe.

Positive client, exit **0**, with `.cmi` and `.cmo` produced:

```ocaml
let supported = Cabol_cps.Optimize.optimize_term
```

Negative client, exit **2**, without a `.cmo`:

```ocaml
let hidden = Cabol_cps.Optimize.scalar_substitution_uses
```

Exact negative diagnostic:

```text
File "negative.ml", line 1, characters 13-56:
1 | let hidden = Cabol_cps.Optimize.scalar_substitution_uses
                 ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
Error: Unbound value "Cabol_cps.Optimize.scalar_substitution_uses"
```

The three commands ran sequentially after the controller released the qualification slot. Each had `timeout --kill-after=30s 120s`. The actual Nix OCaml 5.3.0 tool paths and executable hashes are retained in `toolchain.json`.

```text
ocamlobjinfo inputs/cabol_cps__Optimize.cmi
ocamlc -I inputs -c positive.ml
ocamlc -I inputs -c negative.ml
```

`probe-results.json` contains the complete timeout/tool argv, cwd, exits, elapsed times and stdout/stderr. `verified-boundary.json` checks the successful public client, exact rejected private name, absent negative output and unchanged CMI inputs.

The initial Python post-check expected the unbound-value diagnostic without OCaml's quotation marks. It failed after all three native commands had produced the correct results. That harness failure is preserved separately. The corrected read-only verifier checks the exact quoted diagnostic from retained bytes; no client, CMI or expected visibility changed, and no native rerun was needed.

No Dune build, source mutation, interface update, helper relocation, evaluator run or artifact acceptance occurred in this addendum. The native slot was released after the three bounded commands. The prior source report and its 1,117-file evidence manifest remain unchanged:

- Report SHA256: `1fadb5bf49156601574a1348d9dd92c4f849837ac9974e6016eef02c9edbb5c4`.
- Manifest SHA256: `908c77aaf70f9b2d3b04bd91a788f95d7e505f3f32f06621666ee65bb37321d7`.

New evidence: `/private/tmp/cabol-completion-20260908/cps-producer-seams-interface-evidence`. This standalone addendum is separate from the final response and from the initial report. The independent source review and later publication decisions remain pending.
