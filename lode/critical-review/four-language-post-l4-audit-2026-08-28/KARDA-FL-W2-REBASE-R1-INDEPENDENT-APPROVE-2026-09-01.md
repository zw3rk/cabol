# Karda FL-W2 rebase R1 independent review — APPROVE

**Date:** 2026-09-01  
**Reviewer:** independent GPT-5.6-sol xhigh reviewer  
**Verdict:** **APPROVE**  
**Blocking findings:** none

The collaboration service's thread limit prevented a new child context. An
independent completed CardaLog reviewer therefore performed this as a new,
read-only Karda task from the exact brief and repository evidence. The
reviewer did not implement or change the candidate.

## Reviewed identity

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-diag-w2-rebase-r1`
- Branch: `integration/karda-diag-w2-rebase-r1`
- Base: `45579c69dfd55d7f504d8ff3b4ce0fff7da538c8`
- Head: `49c2c8c101e376db6eafd3cf20408cd3bb18e3cd`
- Tree: `9b0e6c5ac78c8456e53ff8c0dc2caad2ced823a3`
- Status: clean
- Base is an ancestor of head.
- `git diff --check`: pass.
- Attribution trailers: none.

The reviewer stated that exact head
`49c2c8c101e376db6eafd3cf20408cd3bb18e3cd` is safe to integrate.

## Scope and API result

The base-to-head delta is exactly seven Karda test files: `test/karda/dune`,
`test/karda/test_fl_w2_installed_client.ml`, and five files below
`test/karda/fl_w2_api_baseline/`. It adds 499 lines and removes one. No
production, example, or public-interface file changed. Every direct
`src/karda/*.mli` is object-identical to the base, and the 29-file installed
public inventory is unchanged.

The existing R4 `installed_api_baseline.json` blob is unchanged at
`b68c2758463d747a60b4b9c6d7b3297fefa1de63`.

## Historical snapshot provenance

Each snapshot exactly matches commit
`334beefb26adf0ecdd7dce84663ba39075993e06`:

| Snapshot | Historical and snapshot blob | Current R4 |
|---|---|---|
| `array_live.mli` | `022221887748399fa163cc81d1bf74572629602e` | identical |
| `family_policy.mli` | `1bf7ccd29cab51488e4b7ddf7335450f98966703` | identical |
| `narrowing.mli` | `4d2bf0343335350525d3a3e475d36403cc1281ed` | identical |
| `script_argument.mli` | `845ed469e8a5c424726585d30ab8eaaa6cd56b4d` | identical |
| `surface.mli` | `5001ff68510b6247de33900707888dee5bba224a` | `538b6c2f63c6c19cc1aec2331e81aeb5e2bd0c13` |

The historical Surface contains `compile_located` and not
`compile_located_for_output`. Current R4 retains `compile_located` and adds
`compile_located_for_output`, `expected_route`, and
`compile_expected_route`. The unchanged R4 JSON test still verifies the exact
source, installed, and manifest inventories; public-interface digests;
allowed Surface additions; both located compile entries; private-helper
absence; and publisher-interface absence.

## Commit quality

The first four replay commits are structurally empty because their substance
is already present in the approved base. Their trees equal the base tree. The
original meaningful W2 RED `9bb341f4e`, GREEN `9a8e5a277`, and hygiene
`f2f755add` are ancestors of that base. Reconciliation commit `261550286`
adds the historical snapshots; `49c2c8c10` wires them beside the stronger R4
JSON authority. The reviewer accepted this history for a test-only replay.

## Bounded verification

- `dune build @install`: pass.
- Focused FL-W2: 128/128.
- Installed client: 8/8, including invocation from `/tmp` with misleading
  root environment variables.
- Full Karda lane: 802/802 across 40 executables.
- Five Karda examples: pass.
- Public profile: 24/24.
- Publisher: 2/2.
- L4 public compile: 24/24.
- Named L4 gate: 1/1.
- Portfolio: 27/27.
- Native identity: 4/4.
- Route runner: 12/12.

An exact no-`.git` head archive passed `@install`, focused 128/128,
installed-client 8/8, and full Karda 802/802. An exact no-`.git` base archive
passed the same boundary at 128/128, 7/7, and 801/801. Base and head both have
zero failures; the sole count increase is the intended supplemental case.

## Non-blocking note

The supplemental test byte-compares four historical snapshots but checks the
historical `surface.mli` only for the expected entry presence and absence. The
review independently verified its exact Git blob. A pinned historical Surface
digest would make this supplemental evidence self-authenticating. The
unchanged, stronger R4 JSON authority already protects the current Surface
inventory, so this is Low severity and does not block integration.
