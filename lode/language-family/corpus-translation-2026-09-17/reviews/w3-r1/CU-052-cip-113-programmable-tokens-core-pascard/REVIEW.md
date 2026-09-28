# REVIEW — CU-052-cip-113-programmable-tokens-core x pascard (W3 round 1)

- **Verdict: ACCEPT** (a6_confirmed = true; route parses the artifact clean, so
  this is plain ACCEPT, not accepted-pending-route)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md,
  DEFECT-REMEDIATION-PACKET-2026-09-27.md §2). Date 2026-09-27. Campaign base
  commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W3 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.pascard`
  (sha256 18a02a0860f10a1e9539fcc8516daef8220447588106b99de82aaa328a5a3441 —
  verified, see checks).
- **Source of record:** `validators/issuance_mint.ak` @ cardano-foundation/cip113-programmable-tokens
  9db7e0629a1509cc9d41d069f0ef0ed251601173 (sha256
  eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b — verified
  against my own `shasum -a 256` of the snapshot file). Read in full (351
  lines). Apache-2.0, permissive — no A8 license issue.

## Six rubric classes

### 1. Fidelity — PASS (no finding)

Every policy-bearing element of the source is either present in the artifact or
recorded in `LIMITATIONS.md` (pascard section, lines 23–35) and the provenance
header (artifact lines 25–91). I traced each one against my full read of
`issuance_mint.ak`:

| Source element | Source lines (verified) | Disposition |
|---|---|---|
| Redeemer ABI `MintingRegistryProof { RefInput, OutputIndex }` | `lib/types.ak:115-118` (read myself: `RefInput` declared before `OutputIndex`) | Present: `type MintingRegistryProof = (RefInput, OutputIndex);` (artifact:97) in declaration order — Aiken Constr tags follow declaration order, so RefInput=0/OutputIndex=1 preserved (PAS-18). Constructor payloads `index: Int` dropped and recorded (LIMITATIONS:29, header:66-67, PAS-15(3)). |
| `minting_logic_invoked` withdrawal scan | ak:45-51, conjunction ak:128-135 | Dropped, recorded (LIMITATIONS:23; header:26-28) |
| `OutputIndex` proof leg (list.at outputs + expect Some + verify_registry_node + custody) | ak:88-105, 178-198 | Dropped, recorded (LIMITATIONS:24) |
| `no_escape` custody (payment-credential equality, inline stake credential, seizable shape, token-map emptiness) | ak:58-60, 157-176 (inline-stake + seizable at 166-170; `is_seizable_output_shape` confirmed at `lib/assets.ak:230`) | Dropped, recorded (LIMITATIONS:25) |
| `RefInput` proof leg (reference_inputs lookup + or{delegate, custody}) | ak:107-125 (or at 114-124) | Dropped, recorded (LIMITATIONS:26) |
| Delegation family (`delegate_covers_own_registry_node`, `find_tp_redeemer`, `find_transfer_redeemer`, `third_party_covers_own_registry_node`, `transfer_scope_covers`) | ak:222-265, 273-283, 288-329, 343-350 | Dropped, recorded (LIMITATIONS:27) |
| Params coordination UTxO facts | `validators/programmable_logic/params.ak:9` (`pub const protocol_params_token = "ProtocolParams"` — verified), `:131` (`transfer_cred_field`, field 2), `:138` (`third_party_cred_field`, field 3) — all verified by my own reads | Cited in header:44-48 for ABI facts only; the legs that would consume them are recorded gaps |
| Validator parameters (programmable_logic_base, registry_node_cs, minting_logic_cred, params_policy) | ak:20-38 | Recorded, not instantiated; no credential or policy-id literal fabricated (LIMITATIONS:28, header:69-73) — the CU-048 precedent shape |
| `else(_) { fail }` purpose pin | ak:138-140 | Expressed as `purpose minting` + header purpose-pinning wording (artifact:9, 20-23) — CU-019's accepted wording, verified against `CU-019...pascard` header |
| No mint-census / no signer / no deadline / no payment constraint in source | ak:143-156 (output-side custody by design), no signatories/time checks anywhere in the mint body | None added — verified; header:86-88 claim is true |

Net acceptance relation honestly stated in both records: "strictly weaker on
every path — both proof modes accept unconditionally; no compensating
strengthening exists on this surface" (LIMITATIONS:30, header:80-85). I
verified the artifact contains zero `require` guards, so the claim is exact.

**PAS-19 posture (review sets it — I confirm documented fail-open).** The whole
policy is below the expressive subset (every leg needs collection iteration,
partial lookups, credential/address introspection, or Value operations —
PAS-15(3)/(6)/(7)/(8)/(10)/(11)/(12), all correctly cited). This surface has no
reject statement (PAS-15(4)) and no not-exported posture, and every available
guard would fabricate or twist policy the source does not have: the source
mints and burns arbitrary quantities (ak:6; custody is output-side, ak:143-156),
so `MintsExactlyOne`/`AuthoritySpent` would twist (header:87-91, CU-084
accepted precedent, verified); there is no signer, deadline, or payment leg to
guard. Documented fail-open with the deviation recorded in header AND
LIMITATIONS is the maximal faithful posture. CU-084 (accepted r1, verified:
bare `accept`, "a recorded deviation, not a silence") and CU-005's dead
branches (verified: `Bid: begin accept end`) are on-point accepted precedents.

**Wire-order uncertainty resolved in the artifact's favor.** LIMITATIONS:35
records the open question (match-arm order at ak:88/107 is
OutputIndex-then-RefInput). I read `lib/types.ak:115-118` myself: the type
declaration lists `RefInput { index: Int }` before `OutputIndex { index: Int }`,
and Aiken assigns Constr tags by declaration order — the artifact's
`(RefInput, OutputIndex)` is the correct wire encoding. The case branch order
mirrors the enum order, matching the FC05 convention (enum order = branch
order); branch order is label-selective, not wire-bearing.

### 2. Surface legality — PASS (no finding)

Every construct is sanctioned; none invented; no cross-language leakage:

- Shell = PAS-17 shell 2 exactly: `program N;` / `params Context` / `purpose
  minting` / `type` declaration / `begin … end.` (artifact:94-98, 107). The
  `purpose minting` clause position matches the canonical FC04 minting shell
  (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-3`,
  read myself) and the accepted W3 minting shapes CU-020/CU-051/CU-227/CU-137/
  CU-203 (all read myself: `program / params Context / purpose minting / [const]
  / begin`, no era clause). The `type`-declaration slot after `purpose` is the
  accepted CU-048 shell-2 arrangement (CU-048 `...pascard`: `purpose spending` +
  `type TradeDatum record…` + `type TradeAction = (Sell, Buy, Cancel);` + case).
- Enum declaration = PAS-04 action-enum form (`type A = (C0, C1);`, FC05:14 /
  FC06:14).
- Case dispatch = PAS-06 exactly: bare constructor labels, `begin … end` per
  branch, exhaustive over both declared constructors, punctuation
  non-final-`end;` / final-bare-`end` / case-bare-`end` / program-`end.`
  (artifact:99-107) — identical to FC05:15-26 and CU-048/CU-005.
- Bare `accept` = PAS-07; no `reject`, no `if/then/else`, no loops, no
  compound conditions, no payload binding (PAS-13 DON'T respected).
- **W3 mint-forms trap avoided:** the artifact carries NO `plutus v3` pragma and
  NO FC04 forms (`MintsExactlyOne`/`AuthoritySpent` deliberately not reused,
  recorded at header:87-91 and LIMITATIONS:32 with the CU-084 precedent) — the
  known v3-pragma-plus-mint-forms grammar failure cannot arise, and the
  canonical minting shell composition is exactly the accepted shape.
- Route behavior cross-check (evidence, not the test): the parse exits 0 with
  `body: [case]` — the file carries no era clause, so the pre-lock route's
  `has_plutus` routing sends it down the clauseless/params path where these
  forms live. Legality judged by sanction per the ask; the clean parse is
  consistent with the all-route-register form set.

### 3. Idiomaticity — PASS (no finding)

Reads like the canonical examples: FC04's minting shell + FC05's dispatch
skeleton + the CU-005/CU-048 dead-branch idiom. Naming per PAS-14 (PascalCase
program `Cip113ProgrammableTokensCore` derived from the unit slug, parse-
confirmed; PascalCase type; source-derived constructor labels; no snake_case,
no Hungarian, no foreign literal forms). Provenance header in the `(** … *)`
PAS-02/FC06 form with the full A1 field block. No non-idiomatic-but-legal
constructs found.

### 4. Honesty — PASS (no finding)

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md (pascard
parts) was audited and held:

- Source sha256, path, commit, repo: verified by my own `shasum` + catalogue
  row (below).
- Every `issuance_mint.ak` line citation in header/LIMITATIONS checked against
  my full read: 39-136, 45-51, 58-60, 87-126 (88, 107), 114-124, 128-135,
  138-140, 157-176 (166-170), 194, 195-197, 222-265, 273-283, 343-350, 28-36 —
  all accurate.
- Sibling-file citations verified: `types.ak:115-118`, `params.ak:9,131,138`,
  `assets.ak:230` (`is_seizable_output_shape`) — all line-accurate in the pinned
  snapshot; used for ABI facts only, never as code.
- VERIFICATION.md pascard entry (exit 0 / parsed-clean / diagnostic `name:
  Cip113ProgrammableTokensCore`) reproduced exactly by my own run (below).
- LIMITATIONS:33 "Parse gate not run (lane law…) — reported as not run, not
  passed" is honest about the lane's non-run; the controller-run record matches
  my reproduction.
- "No compensating strengthening exists" and "none is added" — verified true
  (zero requires in the artifact; no fabricated constraints).
- The header's four-parameter record makes no instantiation claim; no free
  identifiers appear in code (PAS-21(3) DON'T respected).

### 5. License / provenance — PASS (no finding)

Header (artifact:1-13) and SOURCE.md both carry: unit-id CU-052-cip-113-
programmable-tokens-core, corpus-row CC-0052, repo cardano-foundation/
cip113-programmable-tokens, pin 9db7e0629a1509cc9d41d069f0ef0ed251601173, path
validators/issuance_mint.ak, source sha256 eb9a07…, license Apache-2.0, base
commit 2c2700dc…, date 2026-09-27, lane w3-cu-0052-pascard. Catalogue row
`corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (CC-0052) confirms
every field: unit_id, wave W3, title "CIP-113 programmable tokens — core",
category "Token / policy framework", Apache-2.0, same repo/commit/path/source_
sha256, and "main path picks issuance_mint.ak" — the artifact pins exactly the
main path the W3 selection names (waves/W3-selection.md:97). Purpose minting is
the row's expressible purpose (the source validator is mint + else-fail); never
swapped. Reviewer field reads `queued (a senior review is pending; you never
self-accept)` — leading token `queued`, correct for a first-round artifact per
the ask, and byte-identical to the W3 siblings CU-020/CU-048/CU-051/CU-227
(verified by grep), so it is the wave convention, not a self-accept.

### 6. Parse evidence — PASS (no finding)

VERIFICATION.md records the gate (command form per HARNESS.md:22 `dune exec
pascard -- parse <file>`, executed via `_build/install/default/bin/pascard`),
exit 0, mechanical state parsed-clean, first diagnostic `name:
Cip113ProgrammableTokensCore`. I reproduced it myself (below): exit 0, same
first line. The preamble's mechanical-state law matches the ask's A5/A6
framing. Parsed-clean is recorded as parsed-clean, not overclaimed.

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned
(PAS-01/02/03/04/06/07/14/17/18; FC04 + FC05 canonical examples; CU-048 shell-2
arrangement; CU-005/CU-084 dead-branch and fail-open precedents), and the parse
run is reproduced and logged (exit 0 — no failure to reproduce; VERIFICATION.md's
record matches my run exactly). Since the route accepts the artifact, this is a
plain ACCEPT (the accepted-pending-route branch does not apply).

## Non-blocking observations (recorded for the controller; NOT rubric findings)

1. **Lane-id spelling.** PAS-21(2) spells the lane id `wave-<unit-slug>-pascard`;
   the entire W3 wave (CU-020/048/051/227/052 — verified) uniformly writes
   `w3-cu-XXXX-pascard`, and the adabasic lane's LIMITATIONS notes the work
   order directs exactly this. CU-052 matches every sibling, so it deviates
   from no accepted precedent; the drift from the pilot-era literal spelling is
   wave-wide and controller-owned. No artifact-level correction warranted.
2. **Reviewer-field gloss.** The `queued (a senior review is pending; …)` gloss
   beyond bare `queued` is byte-identical across the W3 siblings checked; wave
   convention, leading token correct.
3. **Wire-order uncertainty** in LIMITATIONS:35 is resolved by evidence (my read
   of types.ak:115-118) in the artifact's favor — no action needed; future
   readers can cite this dossier.

## Checks run (all by me, this session)

1. `shasum -a 256` on the artifact and the corpus source —
   `18a02a08…a5a3441` and `eb9a07ba…b0e982b`, both matching the ask/headers.
2. Full read of `issuance_mint.ak` (351 lines) + targeted reads of
   `lib/types.ak:105-125`, `validators/programmable_logic/params.ak:1-20,125-145`,
   `lib/assets.ak:225-240`.
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-052-cip-113-programmable-tokens-core/CU-052-cip-113-programmable-tokens-core.pascard`
   (from `/Users/angerman/Projects/zw3rk/cabol`) → output
   `name: Cip113ProgrammableTokensCore / params: [Context] / body: [case]`,
   **EXIT=0** — identical to VERIFICATION.md's record.
4. Catalogue row: `grep '"CC-0052"' corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl`
   (read-only) — all fields match.
5. Read in full: rubric, `sections/pascard.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, FC04 + FC05 canonical
   examples, the four pilot precedents CU-005/CU-019/CU-084/CU-201 and the six
   W3 precedents CU-020/CU-048/CU-051/CU-137/CU-203/CU-227 (pascard artifacts).
6. `grep` of `waves/W3-selection.md` for the CU-052 entry; `grep` of
   `PHASE8-DESIGN-ACTIONS.html` for pascard/mint content (thin extraction; the
   shell law it feeds is codified in PAS-17, read in full).
7. Read companions SOURCE.md / LIMITATIONS.md / VERIFICATION.md; `ls` of the
   unit directory (5 language artifacts + 3 companions, as expected).

## What I did NOT check

- The sibling-language cells (.abas/.cabol/.clog/.karda) and the non-pascard
  sections of LIMITATIONS.md/SOURCE.md/VERIFICATION.md — out of scope for this
  pascard review (their citations in the cabol section, e.g. registry_node.ak:51,
  were not audited; assets.ak:230 and types.ak were verified only because the
  pascard record cites them).
- The controller's "120/120 provenance_ok" claim (no lane-verification data
  available to me); I verified this unit's provenance independently instead.
- Corpus code was never executed (hard law); no dune build/make was run (the
  pascard binary already existed at `_build/install/default/bin/pascard`).
- CU-013/014/016/035 and other W3 cells not named as precedents here; the
  pilot artifacts CU-017/029/032/041/112/148 were not re-read (the three
  precedents the artifact actually cites — CU-005, CU-019, CU-084 — were read
  in full and confirmed on-point).
- No semantic-equivalence execution (no evaluator exists for this surface at
  the base commit); fidelity was judged by construction-level tracing.
