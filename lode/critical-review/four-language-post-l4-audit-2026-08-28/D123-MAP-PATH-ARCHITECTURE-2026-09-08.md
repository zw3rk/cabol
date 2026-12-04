## Narrow architecture proposal

Adopt the reviewed route-working-directory design. Do not add a map-only logical-output flag.

### Reason

D1 intentionally reserves a random, exclusive `cabol-family-<nonce>` root ([driver_d1_core.ml:684](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_driver/driver_d1_core.ml:684)). The work order requires unique roots and says physical roots are not R1 identity ([WO:313](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/lode/language-family/WO-DRIVER-D1-CLEANROOM-2026-08-13.md:313)).

Today, D1 passes absolute output paths into R1 ([driver_d1_core.ml:1234](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_driver/driver_d1_core.ml:1234)); R1 copies them into complete argv ([cabol_family_evidence.ml:778](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_evidence/cabol_family_evidence.ml:778)); D2 launches every route in the captured invocation directory ([driver_d2_core.ml:1252](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_driver/driver_d2_core.ml:1252)). Thus `--out` contains the nonce, and Karda correctly records that token in authoritative `map.file`.

A separate “logical map output” flag would create two names for one output and weaken `output_file` authority. It would also require compiler-wide semantics solely to repair harness execution context. Relative output tokens preserve current map semantics without normalizing R5 evidence or modifying maps.

### Minimal additive design

1. Replace the private-output binding payload’s undifferentiated `string array` representation ([cabol_family_evidence.ml:238](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_evidence/cabol_family_evidence.ml:238)) with a typed private-output value:

```ocaml
type private_output = {
  absolute_path : string;
  route_cwd : string;
  argv_token : string;
}
```

2. Extend the binding constructor:

```ocaml
Binding.private_output :
  Slot.t ->
  absolute_path:string ->
  route_cwd:string ->
  argv_token:string ->
  (Binding.t, Binding.error) result
```

Require canonical absolute `route_cwd`; require `argv_token` to be one canonical relative leaf equal to `Slot.output_leaf`; require `absolute_path = route_cwd / argv_token`. Keep duplicate-output checks keyed by `absolute_path`.

3. Extend accepted invocation:

```ocaml
Invocation.cwd : Invocation.t -> string
```

`instantiate` must require all private outputs to share one `route_cwd`, put only each `argv_token` into complete argv, and retain the accepted cwd. R1 still owns all argv; D1 still replaces only argv[0] ([driver_d1_core.ml:1250](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_driver/driver_d1_core.ml:1250)).

4. Add `Entry.cwd`. D1 sets it from `Invocation.cwd`, while `Entry.outputs` remains absolute and authoritative for ownership/snapshotting. D2 passes `Entry.cwd entry` to `spawn_session`, replacing its current plan-wide captured cwd ([driver_d2_core.ml:971](/Users/angerman/Projects/zw3rk/cabol-four-language-d123-20260908/src/family_driver/driver_d2_core.ml:971)).

### Paired tests

- Positive: two preparations with different roots produce `--out out.uplc`, execute in their respective absolute route directories, retain distinct absolute `Entry.outputs`, and yield byte-equal R5 with `map.file = "out.uplc"` at 1/1, 1/8, and 8/8 jobs.
- Negative: reject absolute, nested, `.`/`..`, wrong-leaf tokens; mismatched `absolute_path`/`route_cwd`; mixed output cwd values; and any D2 launch using the plan invocation cwd.

This is a breaking typed R1/D1/D2 API and execution-semantics change. It requires explicit approval before implementation. Changing profile digests, map comparison, map normalization, compiler flags, or deterministic root allocation requires separate approval.