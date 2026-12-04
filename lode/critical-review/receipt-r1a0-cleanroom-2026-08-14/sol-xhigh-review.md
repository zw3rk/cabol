## Verdict

Use a materially smaller R1-A design. Reject the unfinished v3 candidate.

The receipt layer should authorize an identity against one closed registry. It should not own or validate argv templates, slots, case classes, publication shapes, exit policies, or capabilities. Those are driver-route descriptor concerns and belong in D1.

This split removes the repeated source of false-green mutations and avoids the synthetic second registry.

The lane can proceed independently of the C32 census and Karda work. It is controller-owned. Only additive `Makefile` and `test/family/dune` edits can overlap concurrent controller lanes, so dispatch from the then-current HEAD after checking those two paths.

Current observed controller HEAD was `c236c8d6aaf0fb8eeec31a10f20854e5797b826b`.

## Exact current boundary

The accepted findlib prerequisite is already present:

- `cabol.common` requires `digestif.ocaml`.
- Its fresh-prefix bytecode and native consumer test is accepted.
- There is no remaining `cabol.common` packaging blocker.

The unfinished v3 lane is not acceptable:

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-receipt-r1a-v3-cleanroom-20260814`
- Base: `694da471647e32df49be18118da75ede66be7917`
- No product commit.
- Internal focused suite: 9/9 PASS.
- Installed package exists with CMI, CMA, CMXA, archive, and correct META.
- The installed test fails because it sets `OCAMLPATH` to the project install root alone. That necessarily removes Nix’s `yojson` and `digestif.ocaml` locations. The exact observed failure is:
  `ocamlfind: Package yojson not found - required by cabol.family_evidence`.

That is a boundary-test defect, not a missing package or dependency defect.

The v3 candidate also has independent product/evidence blockers:

- Its boundary script is only 44 lines and omits the required nominal and sealing attacks.
- `duplicate_route_id_rejected` does not call registry validation. It only proves that deduplicating two equal strings produces one string.
- Its missing-output mutation changes slots, argv, output roles, and publication together.
- Its map-only, wrong-role, and wrong-direction probes also conflate multiple inconsistencies.
- It retains a synthetic six-profile registry beside the empty production registry.
- The report exposes counts for these conflated probes and treats them as structural proof.

Do not repair or integrate it.

## Why the earlier candidates failed

The failures were not all the same:

1. `fe347bda` interleaved field typing with nominal checks, admitted `.` and `..` executable literals, and had incomplete future-entry invariants.

2. `febbba2f` used Dune private modules, but the pinned Dune installed authority-bearing CMIs under `.private`. It also rejected valid artifact-plus-map profiles and accepted capability overclaims.

3. `cb0e4e162` hid the private core by manually installing a facade, but thereby removed the standard `cabol.family_evidence` findlib package and native archive. It also accepted JSON comments and made a coherent invalid-source profile impossible.

4. R1-A v2 initially had ambiguous delimiter-based profile hashes, incomplete internal nominal validation, an authorization shortcut, ignored mutation results, noncanonical sets, and an overexposed `Accepted` API.

5. V2 repair 1 fixed most product logic but still used missing or conflated structural probes and self-derived profile digest expectations.

6. V2 repair 2 closed almost everything, but its undeclared-slot and duplicate-slot-ID probes each changed two properties. Rejection depended on validation precedence.

7. V3 recreated the same broad profile audit. Its installed test then over-sanitized dependency lookup, while its structural probes remained partly theatrical.

The repeated architectural error is that R1 attempts to validate an entire command-execution profile even though its actual trust job is only to bind typed identity to a sealed authority entry.

## Smallest sound authority

Use one installed root compilation unit:

```lisp
(library
 (name cabol_family_evidence)
 (public_name cabol.family_evidence)
 (wrapped true)
 (modules cabol_family_evidence)
 (libraries cabol.common yojson))
```

No private modules, secondary core library, functor, manual install stanza, or test authority.

The public API should be equivalent to:

```ocaml
module type NOMINAL = sig
  type t
  val of_string : string -> t option
  val to_string : t -> string
  val equal : t -> t -> bool
end

module Language_id : NOMINAL
module Language_version : NOMINAL
module Route_profile_id : NOMINAL
module Cell_id : NOMINAL
module Purpose : NOMINAL
module Operation : NOMINAL
module Specialization_id : NOMINAL
module Sha256_hex : NOMINAL

module Identity : sig
  type t
  val equal : t -> t -> bool
  val language_id : t -> Language_id.t
  val language_version : t -> Language_version.t
  val route_profile_id : t -> Route_profile_id.t
  val cell_id : t -> Cell_id.t
  val purpose : t -> Purpose.t
  val operation : t -> Operation.t
  val specialization_id : t -> Specialization_id.t option
  val route_profile_sha256 : t -> Sha256_hex.t
end

module Route_authority : sig
  type t
  val lookup : Route_profile_id.t -> t option
  val count : unit -> int
  val identity : t -> Identity.t
  val profile_payload : t -> bytes
end

module Receipt_r1 : sig
  type error
  type error_code

  module Parsed : sig
    type t
    val identity : t -> Identity.t
    val raw_bytes : t -> bytes
    val raw_sha256 : t -> Sha256_hex.t
    val identity_transcript : t -> bytes
    val identity_sha256 : t -> Sha256_hex.t
  end

  module Accepted : sig
    type t
    val identity : t -> Identity.t
    val authority : t -> Route_authority.t
    val raw_sha256 : t -> Sha256_hex.t
    val identity_sha256 : t -> Sha256_hex.t
  end

  val parse_raw : bytes -> (Parsed.t, error) result
  val authorize : Parsed.t -> (Accepted.t, error) result
  val parse_accepted : bytes -> (Accepted.t, error) result
end
```

Internally there is exactly one registry:

```ocaml
module Production_authority = struct
  let registry : authority array = [||]
end
```

Each future entry will contain:

- its exact typed identity;
- immutable canonical D1 route-descriptor bytes;
- the fixed digest bound by that identity.

Both lookup and authorization use this same array. `profile_payload` returns a defensive copy.

At this stage the registry remains empty. Therefore:

- no receipt can become `Accepted`;
- there is no fake positive authorization;
- no synthetic profile appears in production;
- the PASS claim is an installed strict identity parser plus a sealed empty authority.

Test all eight identity mutations with two parsed `Identity.t` values and `Identity.equal`. Do not invent a synthetic authority merely to reach the positive `authorize` branch. The first real route-enrollment change must add the first positive authorization test and all entry mutations.

## Correct ownership split

R1 owns:

- strict receipt bytes;
- nominal types;
- opaque identity;
- one sealed registry;
- identity matching;
- accepted authority tokens.

D1 owns:

- route-descriptor schema;
- source suffix;
- case classes;
- argv tokens;
- slot IDs, direction, roles, cardinality, and path policy;
- executable resolution policy;
- publication, provenance, capability, and exit policies;
- typed binding and argv instantiation.

D1 must obtain descriptor bytes only from `Route_authority.profile_payload`. Its public preparation path must not accept caller profile bytes or `Receipt_r1.Parsed.t`.

A D1-private untrusted descriptor parser may support synthetic parser/binder tests. Such values must never construct the public `Plan.t`. This keeps structural controls at the layer that consumes those structures.

This changes the dependency graph to:

```text
R1-A identity + empty authority
        │
        ▼
D1-A descriptor/path/argv engine with empty public registry
        │
        ▼
first reviewed route enrollment in the sole R1 registry
        │
        ▼
D2 + R2–R5 + D3
        │
        ▼
L4 cells
```

## Installed-package boundary

Do not set `OCAMLPATH` to the install prefix alone. That makes any package with external dependencies fail.

Use this procedure:

1. Enter the Nix shell.
2. Capture `ocamlfind printconf path` with `OCAMLPATH` unset.
3. Retain only absolute `/nix/store/.../site-lib` paths.
4. Install the candidate into a fresh private prefix.
5. Set:
   `OCAMLPATH="$prefix/lib:$nix_store_paths"`.
6. Assert `cabol.family_evidence` and `cabol.common` resolve under the fresh prefix.
7. Assert `yojson` and `digestif.ocaml` resolve under `/nix/store`.
8. Compile and run bytecode and native consumers naming only:
   `-package cabol.family_evidence -linkpkg`.
9. Add a fake earlier ambient CABOL package and prove the boundary detects the wrong resolution.
10. Mutate the fresh META dependency and prove the consumer fails.
11. Scan the real and symlinked package trees with `find -L`.

For nominal separation, run all 28 unordered pairs among the eight nominal types plus eight same-type positives. Pairwise type inequality is symmetric; 56 directed probes add no safety property. Each negative must fail with an OCaml type error naming both nominal modules. Package, syntax, or link failures do not count.

## PASS-ready Luna work order

```markdown
# WORK ORDER — R1-A0 minimal typed receipt authority

Create a fresh isolated controller worktree from the then-current
audit/2026-06-17-findings HEAD. Record BASE, branch, status, worktrees, active
processes, and overlap. Never inspect or copy rejected receipt product source.
Use only preserved reviews and counterexamples. Never push or add attribution
trailers.

ROLE

Use gpt-5.6-luna as implementation workhorse. One initial attempt and at most
one materially different evidence-directed repair, each under 1,800 seconds.
The manager independently inspects all output, diff, source, tests, install
surface, and commits. A worker does not accept its own work. Final acceptance
requires fresh Sol-xhigh review.

CLAIM

Implement only strict typed receipt identity plus one sealed empty authority.
Do not implement the D1 route descriptor, command profiles, artifacts, runtime,
publication, cost, Flat, receipt bundle, or cell promotion.

R1-A0 PASS does not close S-03 or any L4 cell. It supplies the minimal installed
authority API needed by revised D1-A and later route enrollment.

ACL

- src/family_evidence/dune
- src/family_evidence/cabol_family_evidence.ml
- src/family_evidence/cabol_family_evidence.mli
- test/family/test_receipt_r1.ml
- scripts/test/family/test_receipt_r1_api_boundary.sh
- additive-only test/family/dune
- additive phony targets only in Makefile

No frontend, backend, example, parity authority, census, docs, Nix, package
dependency, driver, process, or Blaster changes.

ARCHITECTURE

Install one normal wrapped root module named cabol.family_evidence. No
private_modules, subordinate core CMI, functor, manual install, For_test API,
registry injection, profile constructor, generic digest API, or synthetic
registry.

Expose exactly:
- eight distinct abstract nominal modules;
- opaque Identity.t with accessors/equality;
- opaque Route_authority.t with lookup/count/identity/defensive profile payload;
- opaque Parsed.t and Accepted.t;
- parse_raw, authorize, and parse_accepted;
- stable typed errors and defensive receipt evidence accessors.

The only authority is one internal literal empty array. Both lookup and
authorize use it. No invariant-report API. No neutral/synthetic route profiles.

Keep the frozen ten-field JSON schema, 355-byte golden, raw digest, identity
domain/transcript, and identity digest. Cell_id accepts fc00–fc07 and
native-showcase.

STRICT PARSER

- maximum raw input 16,384 bytes;
- maximum JSON depth 32;
- maximum 256 lexical values/tokens;
- copy caller bytes;
- reject BOM, raw NUL, invalid UTF-8, non-JSON whitespace, comments, tuples,
  variants, trailing commas, unquoted keys, NaN/infinity, and second values;
- preserve comment markers inside strings;
- root exactly one object;
- decoded duplicate keys, then unknown keys, then missing keys;
- type-check all ten fields before any schema/format/nominal check;
- validate schema/format, then eight nominals in fixed order;
- format_version is exact JSON Integer 1, never bool/float/exponent/string;
- stable code and $.field locations;
- defensive returned bytes.

Use Cabol_common.Sha256 only. Do not hand-roll cryptography.

TDD S0 — preflight and RED

- Run accepted common findlib gate.
- Freeze parity-authority hashes.
- Add tests/API script first.
- Meaningful RED must reach the absent cabol.family_evidence package/API.
  Missing dune-project or missing Nix dependencies does not count.

TDD S1 — installed nominal authority skeleton

- Add the single-root standard Dune package.
- Implement all nominal parsers and opaque identity/authority types.
- Keep registry exactly empty.
- Prove lookup none and every parsed receipt authorization rejects
  unknown-accepted-profile.
- Test Identity.equal with each of the eight fields mutated alone.

TDD S2 — strict receipt parser

- Add the full strict syntax, field, phase-order, nominal, cap, golden, and
  defensive-copy matrix.
- Every missing-field test removes one complete pair from an otherwise valid
  object.
- Every precedence test changes only the named properties.

TDD S3 — real installed boundary

Create a fresh private install prefix. Capture Nix findlib paths before setting
OCAMLPATH. Consumer path is fresh-prefix lib plus Nix-store site-lib paths only.

Prove:
- family_evidence and common resolve inside the fresh prefix;
- yojson and digestif.ocaml resolve in /nix/store;
- CMI/CMA/CMXA/archive and META byte/native entries exist;
- bytecode/native external consumers name only cabol.family_evidence;
- 28 pairwise nominal compile negatives fail for the exact type reason;
- eight same-type controls compile;
- public profile/authority constructors, registry injection, functors, mutable
  authority, representations, and generic digests are inaccessible;
- only the root family-evidence CMI is installed for this package;
- real and symlinked scans agree;
- fake ambient CABOL resolution and broken META are detected.

TDD S4 — manager gates

Run sequentially:

timeout 1200 nix develop -c make test-common-findlib-link
timeout 1200 nix develop -c dune build @install test/family/test_receipt_r1.exe
timeout 1200 nix develop -c dune exec test/family/test_receipt_r1.exe -- -runner sequential
timeout 1200 nix develop -c make test-receipt-r1
timeout 1200 nix develop -c make test-receipt-r1-api-boundary
timeout 1200 nix develop -c make test-sha256
timeout 1200 nix develop -c dune build @install
timeout 1200 nix develop -c make test-backend
timeout 1200 nix develop -c make test-language-sample-parity-self-test
timeout 1200 nix develop -c make test-language-sample-parity-audit
timeout 1200 nix develop -c make check-language-sample-parity-generated
timeout 1200 nix develop -c make test-language-sample-parity

The final legacy completeness command must retain its existing expected RED
boundary. If current accepted C32 audit targets exist at BASE, run their audit,
self-test, and generated-identity targets too; do not run or alter an
intentionally RED completeness target as a green gate.

Also run:
- bash -n;
- git diff --check;
- exact ACL including untracked files;
- parity/census authority byte identity;
- pure-R1 import scan;
- installed package/CMI scan;
- attribution scan.

STOP

Reject on:
- any nonempty authority entry;
- any synthetic/neutral second registry;
- argv, slot, publication, capability, provenance, exit-policy, filesystem, or
  process model in R1;
- caller-created authority or profile bytes accepted by the public path;
- Parsed.t treated as authority;
- strict JSON extension accepted;
- type and nominal phases interleaved;
- installed consumers requiring explicit yojson/digestif package flags;
- CABOL packages resolving outside the fresh prefix;
- authority-bearing subordinate CMI;
- parity/census drift;
- timeout, out-of-ACL edit, exhausted attempts, or non-PASS review.

COMMIT AND REPORT

Make one focused commit only after every required gate passes. Report BASE/tip,
changed paths, RED evidence, raw and identity goldens, exact test counts,
installed query paths, byte/native exits, 28+8 nominal results, registry count
zero, expected completeness result, residual dirt, fresh review verdict, and
no-push confirmation.
```

## Scope classification

This lane is independently actionable now.

It does not depend on:

- Karda TABLE removal;
- Karda generic array lowering;
- C32 semantic census acceptance;
- S-02;
- CardaLog L-C3;
- Karda K2.

It must serialize around concurrent edits to `Makefile` and `test/family/dune`.

After R1-A0 passes, revise D1 so its route descriptor engine owns the structural profile checks. The first real route-enrollment lane must then add the sole registry entry, exact descriptor bytes/digest, positive public authorization, exact source route, and isolated entry mutations.
