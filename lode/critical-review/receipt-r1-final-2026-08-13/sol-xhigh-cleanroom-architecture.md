## Clean-room R1 retry architecture

**Verdict: PASS-to-dispatch as two stacked, independently reviewed lanes.**

Review base was controller HEAD `909e15f38f2f113ce25386c72c1572e9a88cf1c0`. The rejected `fe347bda` candidate remains forensic evidence only. Do not repair, copy, or cherry-pick it.

### Split decision

Split the work:

1. **R1-A: receipt core and complete sealed profile model**
2. **R1-B: narrow read-only R1→D1 profile/binding API**

R1-A must freeze every field that contributes to the complete profile digest, including the later D1 fields. R1-B then exposes a thin checked view and instantiator without changing profile identity or digest semantics.

Integrate R1-A only after its own Sol PASS. Stack R1-B on the accepted R1-A commit. D1 cannot start until R1-B also passes.

This split preserves useful parser progress if the D1 adapter fails and keeps filesystem/driver concerns out of R1.

## Internal producer/checker architecture

Use a workspace-private, non-public core library:

```text
cabol_family_profile_core        # no public_name; not caller authority
  Route_profile_core
  Receipt_r1_core

cabol.family_evidence            # installed wrapped facade
  Route_profile
  Receipt_r1
  Route_profile_d1               # added only in R1-B
```

`Receipt_r1_core.Make(Authority)` may support non-vacuous tests, but the functor, authority signature, profile constructors, registry injection, and synthetic profiles must be unavailable through the installed `cabol.family_evidence` API.

Production fixes the functor to a literal empty compiled registry. Tests use a neutral, private authority linked only into the test executable.

Stop if the pinned Dune toolchain cannot prove that the private constructor/functor surface is inaccessible through the installed package. Do not compensate with a public `For_test`, `accept_with_registry`, or profile constructor.

## R1-A exact behavior

### Two-phase parser

Use these phases without interleaving:

1. Copy input bytes.
2. Enforce 16 KiB maximum.
3. Reject BOM, raw NUL, and invalid UTF-8.
4. Parse exactly one JSON value and require an object.
5. Reject decoded duplicate keys, then unknown keys, then missing keys.
6. Type-check all ten fields in fixed order. Perform no value or nominal validation in this phase.
7. Validate fixed schema and format values.
8. Validate nominals in fixed order.
9. Build the identity transcript and hashes.
10. On `accept`, look up the route ID, then compare every identity field in fixed order.

A malformed earlier nominal must never hide a later field-type error.

Retain the existing exact raw schema, 355-byte golden, raw SHA-256, identity domain, transcript order, and identity SHA-256.

### Complete private profile model

Freeze these fields before computing the profile digest:

- all receipt identity fields;
- source suffix;
- supported case classes;
- complete argv template;
- unique typed slot IDs;
- slot direction, role, cardinality, and path policy;
- explicit executable token and executable resolution policy;
- input and output roles;
- publication contract;
- operation-specific exit policy;
- provenance policy;
- capability set;
- route-provenance ID;
- specialization;
- complete profile SHA-256.

Fixed literals must reject:

- empty values and NUL/control bytes;
- `/`, `\`, leading `~`, and path-like placeholders;
- `"."` and `".."`;
- cwd, absolute, and temporary-path material.

The first token must be a checked executable literal. Dynamic paths must be typed slots, never fixed literals.

The private profile digest remains:

- domain-separated;
- fixed-order;
- unsigned-u64 big-endian length-prefixed;
- computed with `Cabol_common.Sha256.hex_bytes`;
- inclusive of every profile field except the stored digest itself.

### Executable registry invariant

Use one shared internal function for production and synthetic test registries:

```ocaml
validate_registry : profile list -> (unit, registry_error) result
```

It must enforce:

- unique route-profile IDs;
- complete structural validity of every profile;
- exact stored profile digest;
- exact generated identity authorizes to that profile;
- mutations of language, version, route ID, cell, purpose, operation,
  specialization, and profile digest all reject;
- lookup remains deterministic.

The production registry must remain literally `[]`.

The test suite must run the same validator and authorization pipeline over a sealed nonempty registry containing neutral profiles for all five operation-policy shapes. A comment or `List.for_all []` is not sufficient.

## Public R1-A API

Keep the authority surface small:

```ocaml
module Language_id : NOMINAL
module Language_version : NOMINAL
module Route_profile_id : NOMINAL
module Cell_id : NOMINAL
module Purpose : NOMINAL
module Operation : NOMINAL
module Specialization_id : NOMINAL
module Sha256_hex : NOMINAL

module Route_profile : sig
  type t
  val accepted_lookup : Route_profile_id.t -> t option
  val accepted_profile_count : unit -> int
  val accepted_registry_invariants_hold : unit -> bool
end

module Receipt_r1 : sig
  type error
  module Parsed : sig
    type t
    (* defensive raw/transcript copies and typed identity accessors *)
  end
  module Accepted : sig
    type t
    (* defensive evidence accessors only *)
  end

  val parse_raw : bytes -> (Parsed.t, error) result
  val accept : Parsed.t -> (Accepted.t, error) result
  val parse_accepted : bytes -> (Accepted.t, error) result
end
```

Do not expose the internal matcher, registry enumeration, profile construction, test authority, or generic digest API.

## R1-B exact D1 API

Add a separate `Route_profile_d1` module. It accepts only opaque `Route_profile.t`, never `Receipt_r1.Parsed.t`.

```ocaml
module Source_suffix : NOMINAL
module Slot_id : NOMINAL

type case_class = Positive | Negative | Invalid

type input_role =
  | Source
  | Invalid_source
  | Artifact_input
  | Map_input
  | Runtime_unit
  | Runtime_arguments

type output_role =
  | Artifact_output
  | Map_output
  | Receipt_output

type slot_path_policy =
  | Case_source
  | Root_relative_input
  | Whole_token
  | Private_route_output

type executable_policy =
  | Search_captured_path

type exit_policy =
  | Compile_exit of { success : int; failure : int }
  | Check_exit of { success : int; failure : int }
  | Eval_exit of { success : int; failure : int }
  | Cost_exit of { success : int; failure : int }
  | Version_exit of { success : int }

module Slot : sig
  type t
  val id : t -> Slot_id.t
  val direction : t -> [ `Input | `Output ]
  val input_role : t -> input_role option
  val output_role : t -> output_role option
  val cardinality : t -> int
  val path_policy : t -> slot_path_policy
end

module Bindings : sig
  type t
  type error

  val empty : t
  val bind_input_file :
    t -> slot:Slot.t -> path:string -> (t, error) result
  val bind_argument :
    t -> slot:Slot.t -> ordinal:int -> value:string -> (t, error) result
  val bind_output :
    t -> slot:Slot.t -> path:string -> (t, error) result
end

val route_profile_id : Route_profile.t -> Route_profile_id.t
val source_suffix : Route_profile.t -> Source_suffix.t
val case_classes : Route_profile.t -> case_class list
val supports_case_class : Route_profile.t -> case_class -> bool
val slots : Route_profile.t -> Slot.t list
val find_slot : Route_profile.t -> Slot_id.t -> Slot.t option
val output_roles : Route_profile.t -> output_role list
val executable_token : Route_profile.t -> string
val executable_policy : Route_profile.t -> executable_policy
val exit_policy : Route_profile.t -> exit_policy
val complete_sha256 : Route_profile.t -> Sha256_hex.t
val instantiate_argv :
  Route_profile.t -> Bindings.t -> (string array, binding_error) result
```

Also expose closed read-only publication, provenance, and capability views if D1 needs them. Return immutable values or defensive copies.

`instantiate_argv` must:

- require every slot exactly once at the correct cardinality;
- reject missing, duplicate, extra, wrong-direction, and unknown bindings;
- require canonical ordinals `0 .. cardinality-1`;
- reject NUL in every bound token;
- replace only whole typed slots;
- preserve all fixed tokens and their order exactly;
- return a fresh array.

It does not inspect files, resolve paths, execute commands, or create authority.

D1’s private generic core should consume an abstract authority-provider signature. Its production adapter uses `Route_profile_d1`; its sealed test provider uses D1-local synthetic profiles. Synthetic profiles must never create public `Driver_d1.Plan.t`.

## Frozen ACLs

R1-A only:

- `src/family_evidence/dune`
- `src/family_evidence/route_profile_core.{ml,mli}`
- `src/family_evidence/receipt_r1_core.{ml,mli}`
- `src/family_evidence/route_profile.{ml,mli}`
- `src/family_evidence/receipt_r1.{ml,mli}`
- `test/family/receipt_r1_test_profiles.ml`
- `test/family/test_receipt_r1.ml`
- additive `test/family/dune`
- new `scripts/test/family/test_receipt_r1_api_boundary.sh`
- additive `Makefile` targets only

R1-B only:

- new `src/family_evidence/route_profile_d1.{ml,mli}`
- additive `src/family_evidence/dune`
- new `test/family/test_route_profile_d1.ml`
- additive `test/family/dune`
- additive API-boundary script and Makefile wiring

No frontend, backend, parity, example, package, Nix, documentation, Blaster, filesystem-driver, or process code.

## TDD and bounded gates

Each lane gets one initial Luna attempt and at most two materially different repairs. Attempts do not transfer between R1-A and R1-B.

R1-A red tests must include:

- exact 16,384-byte valid input and 16,385-byte rejection;
- complete malformed/duplicate/unknown/missing/type/nominal matrix;
- combined errors proving every field type is checked before any nominal;
- escaped duplicate names;
- exact golden hashes and transcript;
- caller-input and returned-byte mutation;
- compile-negative nominal-slot interchange probes;
- production registry count zero;
- nonempty sealed test registry;
- duplicate registry IDs;
- exact authorization and every identity/digest mutation;
- `"."`, `".."`, absolute, temporary, placeholder, duplicate-slot, role,
  capability, provenance, publication, exit-policy, and digest profile defects.

R1-B red tests must include:

- the three nested argv shapes from the D1 work order;
- fixed selectors at different positions;
- complete source/invalid/file/argument/output bindings;
- missing, duplicate, extra, wrong-direction, and unknown slots;
- wrong argument ordinals and cardinality;
- NUL values;
- source suffix and case capability views;
- path, output, publication, capability, exit, and digest views;
- defensive argv copies;
- installed API cannot construct profiles, inject registries, or reach the
  private functor/core.

Required commands:

```sh
timeout 1200 nix develop -c dune build test/family/test_receipt_r1.exe
timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
timeout 1200 nix develop -c make test-receipt-r1
timeout 1200 nix develop -c make test-receipt-r1-api-boundary
timeout 1200 nix develop -c make test-sha256
timeout 1200 nix develop -c dune build @install
```

R1-B adds:

```sh
timeout 1200 nix develop -c dune build test/family/test_route_profile_d1.exe
timeout 1200 nix develop -c dune exec test/family/test_route_profile_d1.exe -- -runner sequential
timeout 1200 nix develop -c make test-route-profile-d1
timeout 1200 nix develop -c make test-receipt-r1
```

Both lanes also run the parity audit, self-test, generated check, expected completeness exit 2, exact ACL scan including untracked files, prohibited-API scan, installed-surface scan, attribution scan, and `git diff --check`.

A fresh cleared-context Sol xhigh review is mandatory after R1-A and again after R1-B. R1-B must not change R1 receipt golden bytes, identity digest, registry population, or complete-profile digest semantics.

## Stop conditions

Reject the lane on:

- any copied/cherry-picked rejected product code;
- interleaved type and nominal validation;
- `"."` or `".."` fixed literals;
- a nonempty production registry;
- a vacuous-only profile validator;
- duplicate accepted IDs;
- public constructors, registry injection, private-functor reachability, or
  generic digest APIs;
- `Parsed.t` entering the D1 adapter;
- D1 API requiring filesystem or process behavior;
- R1-B changing R1-A identity or digest semantics;
- any out-of-ACL change or non-PASS review.

The rejected lane remains **DEFERRED**, not integrated. The clean-room retry can independently establish R1-A and R1-B, but neither enrolls a route, closes S-03/S-04, or changes any parity cell.
