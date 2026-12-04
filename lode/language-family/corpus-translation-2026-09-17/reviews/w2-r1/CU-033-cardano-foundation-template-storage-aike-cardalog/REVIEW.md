# REVIEW — CU-033-cardano-foundation-template-storage-aike x cardalog (W2 round 1)

**Verdict: ACCEPT — record as `accepted-pending-route` (A6 confirmed: every locked-surface
form the artifact uses is authority-sanctioned, and the route's parse rejection was
reproduced by this review byte-identical to the VERIFICATION.md log).**

## 0. Reviewer identity and scope

- Reviewer: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max. Review identity date per dispatch: 2026-09-22; this review session
  executed 2026-09-26. Review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; repo HEAD
  at review time `908fdbacc72c54f25a4438a6d71754546eabaf98` on
  `integration/corpus-idiomatic-translation-20260917`. W2 review round 1 (campaign plan
  T-21); rubric `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Reviewer is not the author (authoring lane `w2-cu-0033-cardalog`). The translator's
  self-report was never requested or reconstructed (bias control, plan §9). SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, not as proof.
- Artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.clog`
  sha256 `c1a10f392d5148eaea9a46950dcd2b8de00e8746eab2fdbccce8d58a52b826a6` — recomputed
  this session, matches the ask. 71 lines: 56 lines of `%` header/provenance/mapping
  comments, then the directive skeleton (`:1-71` read in full).
- Corpus source of record read IN FULL this session:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/storage/onchain/aiken/validators/storage.ak`
  sha256 `b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3` — recomputed,
  matches the pinned value (ask + artifact header line 6 + SOURCE.md:9). 18 lines: design
  comment (1-4), `use storage/types.{RegistryDatum}` (6), `validator storage` with `spend`
  arm (11-13) and `else(_)` arm (15-17), both unconditional `fail`. Corpus code was read
  only, never executed.

## 1. Fidelity (blocking) — PASS, zero findings

The source is a designed reject-all validator:

- `spend(_datum: Option<RegistryDatum>, _redeemer: Data, _output_ref: Data, _tx: Data)`
  fails unconditionally with `@"Storage UTxOs are immutable and cannot be spent"`
  (storage.ak:11-13). Four parameters, none consulted (all `_`-prefixed; verified at
  storage.ak:11).
- `else(_)` fails every other purpose with `@"Invalid purpose for storage validator"`
  (storage.ak:15-17).

The artifact exports `storage/1` (`:- export_validator(storage/1).`, artifact:65) and
gives it **no clause** (artifact:67-71 states this explicitly). Under LD-D1
(Phase 8 authority: `export_validator/1` "maps a solution to acceptance and no solution
to rejection", semidet) a clauseless entry has no solution for any context, so every
invocation — spending or otherwise — rejects. Traceability:

| Source policy element | Artifact rendering | Assessment |
|---|---|---|
| spend arm: unconditional fail (storage.ak:11-13) | no solution for spending contexts (no clause) | identical behavior; message loss recorded in LIMITATIONS.md cardalog bullet 1 |
| else(_) arm: unconditional fail (storage.ak:15-17) | no solution for every non-spending context | identical behavior; recorded in LIMITATIONS.md cardalog bullets 1-2 and header :32-35 |
| `_datum` never read; no Nothing/Some distinction (storage.ak:11) | no datum decode, no head pattern (artifact:59-62) | faithful; no phantom constraint added |
| no signer/deadline/time fence in source | no `tx_signer/2` call, **no** `traversal_bound/2` declared | faithful and required — LD-D2 makes an unused bound a located error |
| fail-message strings (policy-inert diagnostics) | preserved verbatim in header comments (artifact:19-23) | presentation-only deviation, honestly recorded |

Net acceptance relation: **identical** to the source — both accept nothing and reject
everything, on every purpose. This is stronger-grounded than the CU-025 cardalog
precedent it cites (CU-025's clauseless entry was strictly *stronger* than its
conditionally-accepting source and took CLG-17(b); here the source itself is reject-all,
so the translation is expressible-faithful, not a posture). The artifact's own framing
(artifact:36-38) matches this judgment. No silent simplification; the mint.ak pairing
(storage.ak:1-3 comment) is outside the pinned path and is disclosed as untranslated
(LIMITATIONS.md cardalog bullet 4; mint.ak confirmed present at
`validators/mint.ak` beside the pinned file). Purpose never swapped: header
`% purpose: spending` (artifact:8) matches the catalogue row and the source's spend arm.

Minor observation (non-blocking): header :33-35 says a non-Spending purpose "would
additionally fail the spending-shaped head match" — this artifact has no head at all, so
that clause is a generic surface remark, not a description of this artifact's behavior;
the same sentence's actual claim ("every other purpose also finds no solution") is true.

## 2. Surface legality (blocking) — PASS, zero findings

Every non-comment line of the artifact (artifact:57-65) is fixture-sanctioned:

- `:- module(cu033_cardano_foundation_template_storage_aike, [storage/1]).` (:57) —
  module/2 with export list, fixture:1 form; lowercase snake_case name (CLG-14).
- `:- use_module(cardano_plutus_v3).` (:58) — fixture:2.
- `:- use_module(storage_datum_v1).` (:62) — per-contract datum module import,
  fixture:3 (`vesting_datum_v1`) pattern; naming follows the accepted-sibling convention
  (`payment_splitter_datum_v1` in W1-accepted CU-025, :85). Unused-import risk was
  disclosed by the lane (LIMITATIONS "Lane uncertainties"); LD-D2 names only unused
  *bounds* as located errors, and CU-025 kept the import under identical conditions
  (verified at CU-025.clog:79-96).
- `:- plutus(v3).` (:64) — fixture:5.
- `:- export_validator(storage/1).` (:65) — fixture:6.

Directive order follows the CLG-02 locked skeleton (module → schema import → datum import
→ plutus → export; traversal bound correctly absent). Comments are `%`-only (CLG-01). No
invented syntax, no dossier-draft forms, no cross-language leakage (no q brackets as
syntax — the `[storage/1]` export list is the fixture's own module/2 form, fixture:1),
no pseudo-imports, no embedded UPLC (A7). The zero-clause entry is ordinary Prolog
surface (a predicate indicator in an export with no clause), precedented by W1-accepted
CU-025 (`reviews/w1-r1/CU-025-...-cardalog/REVIEW.md` verdict header: ACCEPT,
accepted-pending-route, read this session). CLG-15's posture rows were checked: no
fail/false goal exists on the surface to spell rejection with — verified by grep of the
locked fixture and all FC00–FC07 `cardalog/*.clog` (command:
`grep -rn "fail\|false" test/family/locked_fc01/family_vesting_claim.clog examples/family/contracts/*/cardalog/*.clog | grep -v "%" | grep -vi "failure"` →
no matches, exit 1), so the clauseless spelling invents nothing.

Route behavior (not the legality test, per the ask): the base-commit route rejects the
artifact at the module line's `[` — the same rejection the byte-locked fixture itself
receives (reproduced, §6). Rejection stems from the route's pre-lock grammar, not from
any unsanctioned construct.

## 3. Idiomaticity (quality) — PASS, zero findings

- Naming: unit-prefixed snake_case module, policy-descriptive entry `storage/1`,
  `name/arity` indicators in module export and `export_validator/1` (CLG-14; matches
  CU-025's `cu025_..._payment_spli` convention).
- Layout: provenance block first (CLG-01/A1), mapping narrative, then the CLG-02
  skeleton, then a closing rationale comment — the accepted CU-025 layout.
- No non-idiomatic-but-legal constructs are present to cite; the file contains only
  directives and comments.

## 4. Honesty (blocking) — PASS, zero findings

Every testable SOURCE.md / LIMITATIONS.md / VERIFICATION.md claim re-verified:

1. "locked surface has no fail/false goal" (LIMITATIONS cardalog bullet 2) — TRUE (grep,
   §2 above).
2. CU-025 zero-clause precedent (bullet 2) — TRUE (CU-025.clog:79-96; W1 r1 ACCEPT read
   this session).
3. "storage_datum_v1 ... not a resolvable product at the base commit" (bullet 3) —
   consistent with CLG-15's schema-module row ("named as locked-surface imports but not
   yet resolvable product libraries at the campaign base commit").
4. "today's dune check route speaks the pre-lock surface" (bullet 3) — TRUE: reproduced
   on the locked fixture itself (§6).
5. mint.ak outside pinned path, untranslated (bullet 4) — TRUE (`validators/mint.ak`
   exists beside the pinned `storage.ak`; pinned path is the single file).
6. RegistryDatum shape in storage/types (bullet 5) — TRUE: `lib/storage/types.ak:21-26`
   defines `RegistryDatum { snapshot_id: ByteArray, snapshot_type: SnapshotType,
   commitment_hash: ByteArray, published_at: Int }` (read this session); no fields
   fabricated in-artifact.
7. No traversal_bound because `tx_signer/2` is never called (bullet 6) — TRUE of the
   source (storage.ak has no signer logic); LD-D2 citation accurate.
8. Header :40-49's enumeration of the four spend parameters — byte-accurate against
   storage.ak:11.
9. VERIFICATION.md cardalog gate row — reproduced byte-identical (§6). No fake
   verification data.

No overstated fidelity: the artifact claims net acceptance *identical* (not merely
fail-closed), which this review confirms; message loss, import-resolution status, and
the else-arm presentation gap are all recorded.

## 5. License/provenance (blocking) — PASS, zero findings

Artifact header (artifact:1-12) carries every A1 element, each verified:

- row id `CC-0033` — matches catalogue row ("Cardano Foundation template — Storage
  (Aiken)", category "Data / state", purpose Spending;
  `catalogue/tables/contract_catalogue.jsonl`, read this session).
- repo `cardano-foundation/cardano-templates`, pin
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
  `storage/onchain/aiken/validators/storage.ak` — all match the corpus tree
  (`repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/...`).
- source sha256 `b48a15ad...` — recomputed match (§0).
- license `MIT` — verified against the pinned repo's `LICENSE` ("MIT License, Copyright
  (c) 2025 Cardano Foundation"); no GPL/AGPL hygiene issue (A8).
- base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — matches the campaign pin.
- date `2026-09-24` — the W2 cardalog cohort norm (24 of 58 `.clog` artifacts carry it;
  survey command: `grep -h "% date:" examples/corpus-idiomatic/cardano-2026-08-29/CU-*/CU-*.clog | sort | uniq -c`).
- lane `w2-cu-0033-cardalog` — CLG-19.2 unit-based form, matches the W1 accepted
  sibling convention (`w1-cu-0025-cardalog`).
- reviewer `queued` — correct: this is the artifact's first review round (CLG-19.1;
  ask's provenance rule).

Non-blocking observation: SOURCE.md:12 stamps "Translation date: 2026-09-26" (controller
unit-assembly date) against the artifact header's 2026-09-24 (lane authoring date). The
A1 carrier — the header — is complete and cohort-consistent; the cross-document
difference is cosmetic.

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md cardalog row records command `dune exec cardalog -- check <artifact>`
(executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: .../CU-033-cardano-foundation-template-storage-aike.clog:57:59-57:59: invalid character '['`.

Reproduced by this review (command run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.clog:57:59-57:59: invalid character '['
EXIT=1
```

Byte-identical to the VERIFICATION.md log and to the ask's stated expectation. Span
57:59 is the `[` of the module/2 export list — a locked-fixture form (fixture:1).

Route-baseline control, also run this review:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

The byte-locked fixture is rejected by the same route with the same diagnostic class —
the route speaks the pre-lock surface (style guide §"two surface strata"; HARNESS.md
baseline), so the artifact's nonzero exit is A6 evidence, not a defect.

**A6 determination: confirmed.** (a) Every locked-surface form used — module/2 with
export list, `use_module(cardano_plutus_v3)`, datum-module `use_module/1`, `plutus(v3)`,
`export_validator/1`, percent comments — is fixture- or authority-sanctioned (§2); no
unsanctioned construct is present. (b) The parse failure is reproduced and logged
(VERIFICATION.md cardalog row + this section).

## 7. Checks run (all this session)

1. `shasum -a 256 <artifact> <source>` — artifact `c1a10f39…` matches ask; source
   `b48a15ad…` matches pinned value (artifact header :6, SOURCE.md:9, ask).
2. Read in full: artifact (71 lines); corpus source storage.ak (18 lines);
   `lib/storage/types.ak` (48 lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md;
   REVIEW-RUBRIC.md; sections/cardalog.md; locked fixture
   `test/family/locked_fc01/family_vesting_claim.clog`; CU-025 `.clog` precedent;
   CU-025 W1-r1 dossier verdict header.
3. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md (§6).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `1:33-1:33: invalid character '['` (pre-lock route baseline confirmed).
5. `grep -rn "fail\|false"` over locked fixture + FC00–FC07 `cardalog/*.clog` (comments
   excluded) → no matches: no fail/false goal is attested on the surface.
6. Corpus catalogue row CC-0033 read (`catalogue/tables/contract_catalogue.{csv,jsonl}`)
   — name, category, purpose match the header.
7. Pinned repo `LICENSE` read — MIT, Cardano Foundation.
8. Header-date cohort survey across all corpus `.clog` artifacts (§5).
9. Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` LD-D1–LD-D4 and fc01-cardalog sections
   extracted and read (semantics of `export_validator/1`, unused-bound located errors,
   sanctioned directive forms, `pkh/1`).

## 8. Not checked / out of scope

- Sibling-language artifacts (.abas/.cabol/.karda/.pascard) of this unit — separate
  reviews; their VERIFICATION.md rows were not re-run by this review.
- `mint.ak` policy content — outside the pinned path by design; only its existence and
  the disclosure were verified.
- Product resolution of `cardano_plutus_v3` / `storage_datum_v1` schema modules — known
  base-commit gap (CLG-15 schema-module row); A6 pending-route status covers it.
- No builds were run (`dune build`/`make` forbidden to this review; none needed — the
  installed `cardalog` binary was present and current enough to reproduce the gate).
- The translator's self-report — never requested, never seen (bias control, plan §9).

## 9. Verdict

**ACCEPT — record as `accepted-pending-route`** (a6_confirmed = true). Zero findings in
all six classes. No corrections requested. Per CLG-19.1/A11-A12, the controller fills the
reviewer field and records the verdict; this review does not touch any ledger.
