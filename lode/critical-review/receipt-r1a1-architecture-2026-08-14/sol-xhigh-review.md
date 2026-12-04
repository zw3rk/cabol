Verdict: R1-A1 should be a small additive extension to accepted R1-A0. No accepted R1-A0 API or parser behavior needs correction.

The authoritative controller advanced during review to `cf764824e`. R1-A0 still has one literal-empty production authority, accepts no receipt, and exposes no usable typed route template. D1 is correctly blocked.

## Minimal architecture

Keep `Route_authority.t` as the opaque accepted-profile token. Add one nested public module:

```ocaml
module Route_profile_d1 : sig
  module Slot_id : NOMINAL

  module Source_suffix : sig
    type t
    val to_string : t -> string
    val equal : t -> t -> bool
  end

  type case_class = Positive | Negative | Invalid

  type artifact_kind =
    | Uplc
    | Compact_uplc
    | Source_map
    | Blueprint
    | Flat
    | Double_cbor

  type input_role =
    | Case_source
    | File_input of artifact_kind
    | Runtime_fixture
    | Runtime_arguments

  type output_role = Artifact_output of artifact_kind

  type direction =
    | Input of input_role
    | Output of output_role

  type path_policy =
    | Case_source_path
    | Root_relative_input
    | Whole_token
    | Private_route_output

  type capability =
    | Compile
    | Check
    | Eval
    | Cost
    | Version
    | Invalid_case
    | File_input_capability of artifact_kind
    | Runtime_fixture_capability
    | Runtime_arguments_capability
    | Artifact_output_capability of artifact_kind

  type publication =
    | No_publication
    | Atomic_outputs

  type exit_disposition =
    | Success
    | Controlled_reject
    | Evidence_error

  module Exit_policy : sig
    type t
    val entries : t -> (int * exit_disposition) array
    val classify : t -> int -> exit_disposition
  end

  module Slot : sig
    type t
    val id : t -> Slot_id.t
    val direction : t -> direction
    val path_policy : t -> path_policy
    val exact_cardinality : t -> int
    val output_leaf : t -> string option
  end

  type token =
    | Fixed of string
    | Slot of Slot.t

  module Template : sig
    type t
    val tokens : t -> token array
    val slots : t -> Slot.t array
    val find_slot : t -> Slot_id.t -> Slot.t option
    val executable_token : t -> string
  end

  module Binding : sig
    type t
    type error

    val case_source :
      Slot.t -> absolute_path:string -> (t, error) result

    val root_relative_file :
      Slot.t -> absolute_path:string -> (t, error) result

    val whole_tokens :
      Slot.t -> string array -> (t, error) result

    val private_output :
      Slot.t -> absolute_path:string -> (t, error) result
  end

  module Invocation : sig
    type t
    val argv : t -> string array
    val profile_sha256 : t -> Sha256_hex.t
  end

  type instantiate_error

  val source_suffix : Route_authority.t -> Source_suffix.t
  val case_classes : Route_authority.t -> case_class array
  val capabilities : Route_authority.t -> capability array
  val publication : Route_authority.t -> publication
  val exit_policy : Route_authority.t -> Exit_policy.t
  val template : Route_authority.t -> Template.t
  val profile_sha256 : Route_authority.t -> Sha256_hex.t

  val instantiate :
    Route_authority.t ->
    case_class:case_class ->
    Binding.t array ->
    (Invocation.t, instantiate_error) result
end
```

Important design points:

- `Route_authority.lookup` remains the only production source of a profile.
- `Receipt_r1.Parsed.t` never appears in this API.
- Slot and template constructors remain private.
- Binding constructors are not authority constructors. They require opaque slots obtained from an accepted profile.
- One `Case_source` slot serves positive, negative, and invalid sources. The selected `case_class` controls admission. This removes the old redundant `Invalid` ↔ invalid-source slot ↔ capability triangle.
- Input/output role lists and capabilities are derived from slots, cases, and operation. Callers cannot overclaim them.
- D1 resolves the bare executable separately. `argv.(0)` remains the exact fixed token; D2 can execute the resolved path while retaining the original `argv`.
- Arrays and bytes returned by all accessors are defensive copies.

Internally, change only the unobservable empty authority representation:

```ocaml
type authority = {
  authority_identity : identity;
  profile : route_profile;
}

let production_authority : authority array = [||]
```

`Route_authority.profile_payload` remains source-compatible and returns a defensive copy of the canonical profile transcript.

Use domain `cabol.family.route-profile/v2\000`. Hash every identity field except the stored digest, plus suffix, canonical cases, ordered template, canonical slot definitions, publication, exit map, and derived capabilities. Use tagged unsigned-u64 big-endian length framing. The computed digest must equal `Identity.route_profile_sha256`.

Bounds:

- profile transcript: 64 KiB;
- template: 128 tokens;
- slots: 32;
- each token: 4 KiB;
- exact slot cardinality: 1–64;
- expanded argv: 256 tokens and 256 KiB;
- exit entries: 16, codes 0–255;
- source suffix: 32 bytes;
- output leaf: 128 bytes.

## Test-only seam

Do not put a test registry, fixture profile, constructor, functor, or `For_test` API in the installed package.

Use a Dune test rule that:

1. copies the exact production `cabol_family_evidence.ml` into a generated test module under `_build`;
2. appends a tracked `.ml.inc` fragment;
3. compiles that generated module without the public `.mli`;
4. lets the appended fragment call the actual private validator, transcript builder, and instantiator.

This tests the exact implementation while keeping all synthetic profiles and constructors outside `@install`. The generated test module has distinct OCaml types and cannot feed public `Route_authority.t` or public D1 `Plan.t`.

Three fixed-digest synthetic profiles should cover:

- `tool contract compile --validator Vesting --source SOURCE --out OUT --map MAP`
- `tool compile --flagship fc03 SOURCE -o OUT`
- `tool --native bounded-auth eval SOURCE --fixture INPUT`
- one exact two-token argument slot.

The D1 private core should still use its own non-installed provider signature. Its production facade fixes that provider to `Route_profile_d1`; test providers cannot produce public `Plan.t`.

## Paste-ready Luna work order

```markdown
# WORK ORDER — R1-A1 typed route-profile binding API

Create a fresh isolated controller worktree from the current
audit/2026-06-17-findings HEAD. Record BASE, branch, status, worktrees,
processes, and overlap. The architecture review observed cf764824e, but use the
then-current HEAD.

Read accepted R1-A0 source, tests, complete review dossier, current S-03/S-04
ledger, D1 work order/review, and rejected R1-A v2/v3 reviews only as forensic
counterexamples. Do not open, copy, cherry-pick, or repair rejected product
source or worktrees.

Use gpt-5.6-luna as implementation workhorse. One initial attempt and at most
one materially different evidence-directed repair are authorized. Each
dispatcher call is capped at 1,800 seconds; total dispatcher wall time is
3,600 seconds. Dispatcher exit 0 is not acceptance. Never push or add
attribution trailers.

CLAIM

Add the smallest typed profile/template/binding API required to dispatch D1.
Production authority remains exactly empty. No route or receipt may be
accepted. Do not implement D1, D2, D3, R2–R5, publication, execution, parity
promotion, or frontend work.

ACL

- src/family_evidence/cabol_family_evidence.ml
- src/family_evidence/cabol_family_evidence.mli
- test/family/test_receipt_r1a1.ml
- test/family/receipt_r1a1_test_seam.ml.inc
- additive test/family/dune
- scripts/test/family/test_receipt_r1_api_boundary.sh
- additive Makefile phony target test-receipt-r1a1

Do not change src/family_evidence/dune unless a clean RED proves a necessary
standard-Dune wiring defect. No frontend, backend, examples, parity authority,
Nix, driver, docs, or Blaster edits.

FROZEN R1-A0

Preserve exactly:

- eight receipt nominal types and their accepted domains;
- ten-field JSON schema and phase order;
- 355-byte raw golden and both accepted digests;
- 16 KiB cap, UTF-8/JSON behavior, locations, copies, and allocation bound;
- Identity, Parsed, Accepted, and existing Route_authority public behavior;
- one literal production_authority array;
- Route_authority.count () = 0;
- every lookup = None;
- authorize/parse_accepted reject every valid identity;
- one installed wrapped root CMI and existing findlib behavior.

R1-A1 must be additive. Receipt_r1.Parsed.t must not occur in the new API.

PUBLIC API

Add Route_profile_d1 with:

- abstract Slot_id and Source_suffix;
- typed case class, artifact kind, input/output role, direction, path policy,
  capability, publication, and exit-disposition views;
- opaque Slot, Template, Binding, Exit_policy, and Invocation;
- profile accessors taking only Route_authority.t;
- checked role-specific binding constructors;
- complete instantiate taking Route_authority.t, one case class, and bindings;
- defensive arrays/bytes.

Expose no profile/template/slot constructor, profile parser, registry
enumeration, registry injection, mutable authority, functor, For_test surface,
generic digest, unchecked cast, or caller profile bytes.

PROFILE MODEL

Internally authority contains Identity plus one validated route_profile.
production_authority remains the exact literal [||].

Use canonical domain cabol.family.route-profile/v2\0. Encode identity fields
except stored digest, source suffix, canonical case set, ordered template,
canonical slot definitions, publication, sorted exit entries, and sorted
derived capabilities with typed tags and unsigned-u64 big-endian lengths.
Hash only with Cabol_common.Sha256. Identity.route_profile_sha256 must equal
the recomputed profile hash. profile_payload returns the transcript copy.

Derive input/output role inventories and capabilities. Do not store a second
caller-controlled copy. A profile has exactly one Case_source slot when its
operation consumes source. Invalid is a permitted case class, not a second
source slot.

Rules and caps:

- transcript <= 64 KiB;
- <= 128 template tokens and <= 32 slots;
- fixed/expanded token <= 4 KiB, no NUL/control byte;
- first token is one checked bare executable;
- no fixed path, placeholder, ".", "..", slash, backslash, leading "~", cwd,
  temp, or environment material;
- every dynamic value is one typed whole-token slot;
- each declared slot appears exactly once in the template;
- slot IDs unique; slot cardinality 1..64;
- expanded argv <= 256 tokens and 256 KiB;
- Case_source and file/output slots have cardinality 1;
- role and path policy must match;
- private output leaf is one canonical component <= 128 bytes;
- output leaves unique;
- publication is No_publication iff there are no outputs, otherwise
  Atomic_outputs;
- exit entries <= 16, status 0..255, unique, sorted canonically;
- status 0 is Success; unknown status is Evidence_error.

INSTANTIATION

Bindings retain the originating profile digest, slot identity, and values.
Reject cross-profile slots, missing/extra/duplicate bindings, wrong binding
constructor, wrong cardinality, unsupported case class, NUL/oversized values,
and duplicate output paths.

Traverse the sealed template once. Replace only slot tokens, at their exact
location, with their exact bound whole tokens. Preserve every fixed token byte
and order. argv.(0) remains the bare executable token. Return a defensive argv
copy and the exact profile digest.

TEST-ONLY SEAM

Do not compile synthetic profiles into the installed library.

Add a Dune rule which mechanically copies the exact production .ml into a
generated test module and appends receipt_r1a1_test_seam.ml.inc. Compile that
module only into test_receipt_r1a1.exe, without the public .mli. The appended
fragment may construct synthetic profiles and call private helpers.

Prove after @install:

- no generated testable module, inc fragment, fixture profile, registry,
  constructor, or test support CMI/archive is installed;
- only the normal root family-evidence CMI is installed;
- testable synthetic types cannot be passed to installed Route_authority or
  Route_profile_d1 APIs.

TDD

S0: freeze current API/goldens/registry/parity hashes and record the exact
current counts.

S1 RED: add public API compile probes and internal-seam tests first. RED must
reach missing Route_profile_d1 functionality, not a package/Nix/Dune failure.

S2: implement types, canonical profile model, views, bounds, and defensive
copies while keeping production_authority [||].

S3: implement typed bindings and exact instantiation.

S4: add three fixed-digest profiles covering nested selectors, source,
invalid case admission, artifact+map, file fixture, and exact argument
cardinality.

Required discriminating controls:

- fixed profile transcript byte length and literal SHA-256 goldens;
- fixed-token change changes digest;
- template order changes digest;
- length-framing collision stays distinct;
- case and exit reordering is digest invariant;
- case/exit duplicate rejects;
- slot-ID duplicate with distinct internal slot references rejects;
- undeclared template slot while every declared slot remains referenced rejects;
- missing and duplicate template references reject independently;
- wrong direction, role, path policy, cardinality, output leaf, publication,
  suffix, and digest each reject in isolated mutations;
- each identity-field mutation changes/rejects the profile digest;
- missing/extra/duplicate/cross-profile binding rejects;
- wrong binding constructor and wrong argument cardinality reject;
- output alias rejects;
- selectors at positions 1, 2, and later are preserved;
- binding input, token-array, slot-array, payload, and argv copies are
  defensive;
- caller cannot insert, delete, reorder, or replace fixed tokens.

Do not use one mutation count, ignored booleans, self-derived digest
expectations, source-string grep, or validation precedence as the oracle.

BOUNDED GATES

timeout 1200 nix develop -c dune build test/family/test_receipt_r1a1.exe
timeout 1200 nix develop -c dune exec test/family/test_receipt_r1a1.exe -- -runner sequential
timeout 1200 nix develop -c make test-receipt-r1a1
timeout 1200 nix develop -c make test-receipt-r1
timeout 1200 nix develop -c make test-receipt-r1-api-boundary
timeout 1200 nix develop -c make test-common-findlib-link
timeout 1200 nix develop -c make test-sha256
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c make test-family-native-identity
timeout 1200 make test-language-sample-parity-self-test
timeout 1200 make test-language-sample-parity-audit
timeout 1200 make check-language-sample-parity-generated
timeout 1200 make test-language-sample-parity

The final completeness command must retain the exact BASE state and expected
nonzero semantic boundary. It is not a green promotion gate.

Also run bash -n, git diff --check, exact ACL including untracked paths,
installed real/symlink scans, OCaml compile attacks, prohibited-import scans,
parity-byte identity, and attribution scans.

STOP

Reject on:

- any production authority entry or accepted receipt;
- any public profile/slot/template constructor or profile parser;
- any registry override or caller-provided authority;
- Parsed.t used by the route-profile API;
- test authority, generated test module, or fixture profile in @install;
- changed R1-A0 golden, parser result, phase order, error, or allocation cap;
- ambiguous/unframed transcript or self-derived digest oracle;
- fixed-token mutation, insertion, deletion, or reorder false-green;
- binding from another profile accepted;
- non-defensive mutable output;
- Unix/filesystem/process/environment/time/random/publication code in R1;
- parity drift, out-of-ACL edit, timeout, exhausted attempts, or non-PASS Sol
  review.

COMMIT AND REPORT

Make focused commits only after green. Report BASE/tip, changed paths, RED,
API delta, exact registry count, profile transcript bytes/hashes, mutation and
copy counts, installed CMI/archive inventory, all commands/exits, expected
completeness result, review verdict, residual dirt, and no-push confirmation.

PASS CLAIM

R1-A1 PASS means only that an accepted Route_authority value, once one exists,
has a typed immutable D1 profile view and exact template instantiator.

Production authority remains empty. No route, receipt, command execution,
artifact, public example, S-03, S-04, or parity cell is accepted. D1 becomes
dispatchable against the empty production authority and its own sealed,
non-installed test provider.
```

## Required final Sol-xhigh gates

A cleared-context reviewer must independently establish:

1. The exact accepted R1-A0 parser/API/goldens and empty authority did not regress.
2. The API is additive; `Parsed.t` is absent from `Route_profile_d1`.
3. No public profile, template, slot, authority, or registry constructor exists.
4. Production authority is still the sole literal `[||]`.
5. Public lookup, `authorize`, and `parse_accepted` accept nothing.
6. The profile transcript covers every structural field exactly once with unambiguous framing.
7. Fixed expected transcript hashes are independently recomputed.
8. Capabilities and role inventories are derived, not caller declarations.
9. Instantiation replaces only opaque slot tokens and preserves all fixed tokens.
10. All binding and structural mutations are isolated and discriminating.
11. Every mutable input/output is defensively copied.
12. The generated exact-source test seam is absent from `@install` and cannot type-cross into production.
13. Fresh-prefix bytecode/native consumers and all installed compile attacks pass for the intended reason.
14. No Unix, filesystem, process, environment, clock, random, publication, or parity dependency entered R1.
15. The API supplies every D1 prerequisite: profile lookup token, suffix, cases, roles, slots, paths, exit policy, capabilities, digest, template, and exact instantiation.
16. D1’s amended design keeps resolved executable path separate from the fixed `argv.(0)`.
17. Parity and all status counters remain unchanged.
18. Final verdict is explicit PASS with the narrow claim above.

No files were edited, no worker was dispatched, and nothing was pushed.
