**ADJUST — add `compiler_predefined`, but preserve imported constructor declarations separately.** The proposed third origin is correct for actual compiler predefined identities. It is incorrect for the `::` selected by the existing `List.(head :: _)` fixture.

Reviewed clean commit `ece74bd584b77b3269a17a8bf2c52bbb0ea7ec40`, the active goal, accepted identity/support-unit reviews, and the H1 contract design. No repository edits or heavy builds.

1. **Verified compiler facts**

Fresh OCaml 5.3.0 observations establish:

| Declaration/use | Compiler identity | Actual origin |
|---|---|---|
| `int`, `bool`, `option` | `Path.Pident`; `Ident.is_predef=true`; `Uid.Predef` | Compiler predefined |
| Bare `Some`, `None` in `pattern_additions.ml` | `Uid.Predef "Some"` / `"None"` | Compiler predefined |
| Bare list constructors in `Env.initial` | `Uid.Predef "::"` / `"[]"` | Compiler predefined |
| `::` at `pattern_matrix.ml` bytes `[1084,1086)` | `Uid.Item {comp_unit="Stdlib__List"; id=2; from=Intf}` | Imported constructor |
| Its result type | `Stdlib.List.t` | Imported type |
| Its declaration location | `list.mli` bytes `[1965,1987)`, non-ghost | Compiler-reported installed location |
| Local `Some` in my shadowing control | `Uid.Item` belonging to `Shadow` | Source declaration |

Predefined identifiers are **global but not persistent**. Consequently, neither `Ident.global` nor `not (Ident.persistent id)` distinguishes predefined declarations from all alternatives. Use `Ident.is_predef`, actual `Path` structure, and the descriptor UID. The compiler exposes an explicit `Uid.Predef` variant. `Uid.for_actual_declaration` returns false for it; that API must not be used to discard predefined evidence. [OCaml identifier implementation](https://github.com/ocaml/ocaml/blob/5.3/typing/ident.ml), [UID implementation](https://github.com/ocaml/ocaml/blob/5.3/typing/shape.ml).

`Predef.build_initial_env` independently enumerated **19 types, seven ordinary variant constructors, and 13 exceptions**. Their declaration locations were exactly `_none_`, start/end `-1`, ghost `true`. `Env.initial` is built from this function. These are compiler declarations, not declarations read from `Stdlib.cmi`. [Predefined environment implementation](https://github.com/ocaml/ocaml/blob/5.3/typing/predef.ml), [environment initialization](https://github.com/ocaml/ocaml/blob/5.3/typing/env.ml#L2424).

The distinction also survives compilation without the standard library:

```ocaml
let f (x : int option) =
  match x with Some n -> n | None -> 0
```

`ocamlc -nopervasives -nostdlib -bin-annot -c no_stdlib.ml` succeeded. Both its CMI and CMT import inventories contained **only its own unit**.

2. **Required correction for imported constructors**

The present `stage2_probe.ml` import walker emits a `Sig_type` descriptor but does not enumerate constructors inside its `Type_variant`. This omission explains the apparent missing provenance for `List.(::)`.

Fresh traversal of the actual pinned List CMI found:

```text
/signature/0                type t   uid=[intf]Stdlib__List.0
/signature/0/constructor/0  []       uid=[intf]Stdlib__List.1
/signature/0/constructor/1  ::       uid=[intf]Stdlib__List.2
```

Extend that existing CMI inventory to cover nested constructor declarations, with exact parent/address, UID, and compiler descriptor location. Authenticate `List.(::)` through `imported_signature` and its appropriate lookup/view evidence. Do not replace it with the bare predefined constructor because the representations match.

The seven source imports and seven support units remain unchanged. The imported declaration inventory becomes more complete; no eighth import is needed.

3. **Minimal certificate contract**

Keep the existing 22 tables. Add tagged variants within the existing records, not a parallel certificate format.

For predefined declarations, require:

- `origin.kind = "compiler_predefined"`;
- the existing `toolchain_id`;
- a typed descriptor key, containing namespace and predefined name;
- a digest binding the declaration to the retained fresh predefined catalogue;
- the observed `Uid.Predef` identity;
- an explicit descriptor category: type, ordinary constructor, or exception constructor;
- exact compiler-unlocated location;
- `binding_group = NoSourceGroup`;
- a role consistent with its namespace;
- a dedicated `CompilerPredefinedDescriptor` declared-type variant, rather than a fabricated source annotation or imported-signature reference.

The descriptor must retain the facts needed to distinguish declarations: type arity/kind; constructor parent identity, arity and tag; and exception parent/extension identity. Any descriptor facts carried in the certificate must be checked against fresh observations. Raw compiler type-variable allocation numbers need not become durable IDs.

Use the existing declaration identity recipe: it already incorporates the complete origin and tagged declared-type record.

Add a terminal `CompilerPredefined` lookup-proof step containing:

```text
context_id
declaration_id
descriptor_key
```

Check that its context belongs to the selected source and the same authenticated toolchain/catalogue. It introduces **no** source event, binding occurrence, import, module view, CMI unit or source span.

The strict schema must distinguish all three origin cases explicitly. Its current “source, otherwise imported” handling must not index `import_id` for a predefined declaration.

For completeness, retain the full 39-entry fresh catalogue and require a one-to-one corresponding predefined declaration inventory. This is small and avoids candidate-selected catalogue omissions. Catalogue membership does not create extra source-reference obligations.

4. **Lookup rules must follow typed identity**

A name-first algorithm is unsafe here.

My valid shadowing control contains both local `Some`/`None` constructors and a later pattern explicitly constrained to `int option`. At that later use:

```text
Typedtree-selected constructor: Predef.Some
Env.lookup_constructor by name: Shadow.Some
```

The compiler uses type information to disambiguate constructors. Therefore:

- For explicit type references, use the actual `Ttyp_constr` path and `Env.find_type` in the restored use-site environment. Match the resulting UID/path against the catalogue.
- For constructor references, use the actual `Tpat_construct` or `Texp_construct` descriptor, especially `cstr_uid` and its result-type identity.
- When independently checking environment membership, use type-directed constructor enumeration and compare the actual descriptor identity. Plain `Env.lookup_constructor` is not a sufficient oracle.
- Match predefined constructor UIDs back to the catalogue’s real `cd_id` or extension identifier, checked with compiler identity operations.
- Never classify by spelling, location alone, parent type alone, runtime tag, or expanded type equivalence.

For example, local exception `Raised` has predefined parent `exn` but remains a local constructor. A local re-export of `option` constructors receives local declaration UIDs. `Effect.t` remains an imported declaration even where its underlying representation relates to compiler predefined effect types.

5. **Artifact authentication**

The existing exact toolchain pins are sufficient to identify the predefined implementation **provided the observation command actually uses them**:

- pinned OCaml 5.3.0 compiler;
- pinned `ocamlcommon.cma`, which contains the `Predef` implementation;
- pinned runtime;
- pinned probe source;
- retained probe build/run commands, executable and raw catalogue output.

I independently verified the current toolchain file hashes and byte lengths. The pinned compiler library is:

```text
ocamlcommon.cma
SHA-256 57f79f16ab4ed378d5ef571730ed11c7b8fbf53d7f40641da81acba0032ece53
```

Use the absolute pinned library path when linking and the pinned runtime when invoking the probe, or verify their exact resolved equivalents. The current basename `ocamlcommon.cma` must not silently resolve to another archive.

A new `predef.ml` or `predef.mli` source pin is **not required** to claim compiler-observed predefined identity. It would only support additional source/API claims. Do not invent an installed declaration anchor into either file. A version string or an unbound catalogue digest alone is insufficient.

This conclusion concerns predefined provenance under the existing compiler-control trust model. It does not claim a new general proof of the entire probe build’s dependency closure.

6. **Required tests and exclusions**

Add paired controls before implementation:

- Genuine predefined types and constructors, including the standard-library-free positive.
- Bare predefined `::` versus the existing imported `List.(::)`.
- Local constructors with the same names, including the type-directed shadowing case above.
- Ordinary local exceptions whose parent is predefined `exn`.
- Exact catalogue counts, identities and descriptors from fresh compiler observations.
- No change to source import/support-unit counts.
- Predefined declarations with no source groups, offsets, imports or views.

Require structurally valid coherent mutations to fail at their intended semantic fact:

- swap a predefined target for a real local/imported same-name target, and vice versa;
- replace imported `List.(::)` with predefined `::`, preserving compatible arity/tag;
- retain the correct name but change UID, namespace, parent, arity or tag;
- change the lookup context/proof while coherently updating dependent IDs;
- omit an unused required catalogue declaration or add an invented one;
- relabel predefined origin as a fabricated CMI/source origin;
- forge a catalogue digest/toolchain relationship;
- replace the real typed association with name-only resolution.

Use the same checker, authority and selected subject for each positive and mutant. Require exact structured semantic diagnostics, unchanged candidate bytes, and retained raw observations.

Explicitly exclude:

- treating integer/character literals as invented named type-reference occurrences;
- treating polymorphic variant tags as ordinary constructor declarations;
- deriving source binders from predefined catalogue entries;
- interpreting `Predef.builtin_values` as source value declarations;
- claiming general module-view resolution, H2/H3 implementation, or complete H1 qualification.

For an identity not supported by the current finite oracle, preserve an explicit limitation. Do not silently classify it as predefined or manufacture `NeedsContext` for an already compiler-resolved reference.

Evidence is retained at:

[Independent compiler probes](/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/h1-predef-review-o2ew1c2b)

`SHA256SUMS` SHA-256:

```text
7360ddaef40fcd3d441cd49b233d88f3ab63e0d82205a0e9d8da3e0a678e3a5b
```

All tiny compiler/probe commands used `subprocess.run(..., timeout=10)` and succeeded. The worktree remained clean at the reviewed commit.
