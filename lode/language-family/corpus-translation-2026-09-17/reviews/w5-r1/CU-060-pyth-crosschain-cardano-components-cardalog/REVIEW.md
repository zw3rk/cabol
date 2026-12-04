# REVIEW — CU-060-pyth-crosschain-cardano-components × cardalog (W5 round 1)

**Verdict: REVISE** (one class-5 provenance finding; exact correction below)
**a6_confirmed: true** (every locked-surface form used is authority-sanctioned; the
pre-lock route's parse failure was reproduced and logged in this session)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-29. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified to exist: `git cat-file -t` → `commit`).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog`
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authority: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog`, Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.
- Corpus source of record read IN FULL (215 lines):
  `repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak`.

## Hash verification (run this session)

```
$ shasum -a 256 <corpus-root>/repositories/pyth-network/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/validators/pyth_price.ak \
             examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog
e5f18e6d42b6b22d5ab40fee9b71fb626f2f32a5fa7b9848779266e02b90dbf9  .../pyth_price.ak
6a57c93338aec6dafbc3a6a89d717d1b36775350edd7d918d542357be51b9a12  .../CU-060-pyth-crosschain-cardano-components.clog
```

Both match the pinned values (ask; artifact header lines 6 and the SOURCE.md line 9).

## Parse evidence — reproduced (class 6)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-060-pyth-crosschain-cardano-components/CU-060-pyth-crosschain-cardano-components.clog:168:53-168:53: invalid character '['
EXIT=1
```

Line 168 col 53 is the `[` of the locked `module/2` export list — the identical
locked-surface form on which the byte-locked fixture itself fails today's pre-lock
route (style guide stratum 1, HARNESS.md baseline 2026-09-22: fixture fails at
`1:33: invalid character '['`). This is A6 evidence, not a defect. VERIFICATION.md's
cardalog entry (exit 1, state `parse-rejected-route-prelock`, diagnostic at
`168:53-168:53: invalid character`) matches my reproduction; see finding F2 for the
one-token truncation in the recorded diagnostic string.

## A6 sanction analysis (class 2)

The artifact's entire code inventory is four directive lines (verified:
`grep -n '^[^%]'` → lines 168, 169, 171, 172 only):

1. `:- module(cu060_pyth_crosschain_cardano_components, [pyth_price/1]).` — fixture:1 form; snake_case unit identifier (CLG-02/CLG-14); long-slug module names are established accepted practice (e.g. accepted `cu145_plutus_apps_use_case_multisig_state_mach`).
2. `:- use_module(cardano_plutus_v3).` — fixture:2 form.
3. `:- plutus(v3).` — fixture:5 form.
4. `:- export_validator(pyth_price/1).` — fixture:6 form; entry named after the source validator.

Plus `%` comments only (CLG-01) and **no clause** for `pyth_price/1` — the CLG-17
whole-policy rung (b) reject-all posture, directly on the accepted CU-055 precedent
(`CU-055-cardano-options.clog:152-156` identical directive skeleton, tag facts kept,
no selecting clause; `:186-194` the same closing comment device). CU-060 keeps no
tag-fact ladder, correctly per the cited CU-085/CU-089 rule — verified at
`CU-085-merkleized-validator.clog:111-112` ("no redeemer tag ladder is kept because
both source record types have a single constructor each") — since neither source
redeemer is a multi-variant tag-only enum (publish's is Aiken `Never`,
pyth_price.ak:17; withdraw's is `List<ByteArray>`, pyth_price.ak:22). Skeleton
omissions are justified, not silent: no datum module (source declares no spending
datum; a stand-in would fabricate a construct, A7; CU-055's dead-import note at
:137-143 same practice) and no `traversal_bound` (no clause enumerates anything;
unused bounds are located errors, LD-D2/CLG-13). No invented syntax, no
cross-language leakage, no FC04 mint-form/v3-pragma composition (no mint forms at
all), no pseudo-imports. **Class 2: PASS.**

## Fidelity (class 1)

Source policy inventory vs records — every item traced:

- `validator pyth_price(pyth_id: StateId)` (pyth_price.ak:16-45): parameter recorded-not-relocated with CLG-19.3's clauseless-deployment alternative and a trust-model justification (header lines 128-135; LIMITATIONS cardalog bullet). No literal fabricated (verified: the artifact contains zero literals). A1-A9 clean.
- publish leg (pyth_price.ak:17-20): RegisterCredential-shape gate then accept — recorded at header lines 24-27 with the correct line cite; redeemer type `Never` correctly described as uninhabited.
- withdraw leg (pyth_price.ak:22-40), all three gates recorded with accurate detail: (1) state.find reference-input walk — verified against pinned `lib/state.ak:14-33` (StateId=PolicyId :14-15; `assets.has_nft_strict` :22; script payment credential :24; InlineDatum :25; `expect Some` abort :18-31) and `validators/pyth_state.ak:16-17` (`state_nft: "Pyth State"`); (2) self-credential check — verified against pyth_price.ak:25-26, 47-58 including the `||`/`list.any`/`interval.includes` disjunction structure; (3) per-message verification — verified against dependency `lib/pyth/message.ak` (magic `#"b9011a82"` :10; `is_trusted` :15-23; `parse_and_verify` :43-57; `verify_ed25519_signature` :49-54; framing parser 4+64+32+u16le+payload :63-72) and `lib/pyth.ak:24-36` (Governance/Pyth record).
- `else(_) { fail }` (pyth_price.ak:42-44): recorded (header lines 20-22) and correctly folded into the posture reasoning.
- Test scaffolding (pyth_price.ak:60-79, 81-119, 121-214): disposition recorded, nothing translated, no constants fabricated (CLG-10; CU-201 no-dead-fact record verified at CU-201 .clog:38).
- Purpose: dual-purpose certifying+rewarding; **never swapped** to spending_script. Both purposes recorded as gaps; Phase 8 wire facts quoted in the header verified verbatim against the authority (`RewardingScript = Constr 2 [Credential]`, `CertifyingScript = Constr 3 [CertificateIndex, TxCert]`).
- Posture: reject-all with the net acceptance relation stated in both header (lines 116-126, "strictly STRONGER", with the deployment warning) and LIMITATIONS ("acceptance set empty, strictly stronger than the source") — CLG-17's mandatory sentence present. The refusal of the CU-201 succeed-always `_ScriptInfo` shell is verified against the actual CU-201 clause (`CU-201 .clog:63-66`: `nft_mint(script_context(_TxInfo,_Redeemer,_ScriptInfo)).`) and is sound: that shell would accept spending contexts the source's else branch rejects.
- Expressibility claims audited against the canonical surface: repo grep over the fixture + all FC00-FC07 cardalog files shows only `spending_script` as an attested purpose constructor, no reference-input/credential/withdrawals vocabulary, and no crypto relation beyond pre-lock `sha256_eq/2` (FC06 dispatch.clog:12,23) — exactly the CU-117 census cited (CU-117 .clog:73-83, 78-81, verified).

**Class 1: PASS** — nothing missing, altered, or inverted without a limitations
entry; the whole-policy reject-all is CLG-17-sanctioned and honestly recorded.

## Honesty (class 4)

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md was audited (see
above and the checks list). The sha256 claim, all source line cites, all
dependency-file line cites, the expressibility census, the posture precedents, and
the parse evidence are all accurate and reproduced. One claim fails the audit —
the dependency-package attribution (finding F1). I judge it an inaccurate
provenance locator, not fabricated or dishonest evidence: the cited files exist,
every quoted fact and line number is genuine and resolvable (I resolved them all),
and the error is confined to *which snapshot/package* two of the cited modules
live in. It does not overstate fidelity, hide a limitation, or fake verification
data, so it is not REJECT material; it is wrong header data (class 5 → REVISE).
**Class 4: PASS (no dishonesty), with F1 carried under class 5.**

## Findings

### F1 (class 5, blocking → REVISE): header dependency-citation paragraph misattributes where `state` and `pyth_state` live

Artifact lines 152-160 state: "the pinned file imports pyth, pyth_state, and
state, whose sources live in the pyth-network/pyth-lazer-cardano dependency
(aiken.toml [[dependencies]]; aiken.lock pins version "main"); the corpus snapshot
carries that package at repositories/pyth-network/pyth-lazer-cardano/217b5917228b/.
Sibling files of the pinned snapshot are cited for facts only (lib/pyth.ak:24-36,
lib/pyth/message.ak:10-23,43-72, lib/state.ak:14-38, validators/pyth_state.ak:16-17)".

Reality (verified this session):

- Full `find` of the dependency snapshot `…/pyth-lazer-cardano/217b5917228b/` yields only `aiken.toml`, `aiken.lock`, `lib/parser.ak`, `lib/pyth.ak`, `lib/pyth/message.ak`, `lib/types/*.ak`, README, CI — **no `lib/state.ak`, no `validators/` directory**.
- `lib/state.ak` and `validators/pyth_state.ak` are local modules of the pinned pyth-crosschain contracts package itself: `…/pyth-crosschain/465e8dcb5592/lazer/contracts/cardano/lib/state.ak` and `…/validators/pyth_state.ak` (both read in full; all their cited line facts are accurate).
- So only `pyth` and `pyth/message` resolve into the GitHub dependency; `state` and `pyth_state` are pinned-package files, and the four-path citation list mixes two different snapshots under one heading. A reader following the header into `217b5917228b/` for `lib/state.ak:14-38` will not find the file.
- LIMITATIONS.md cardalog section repeats the error: "The pyth/pyth_state/state modules live in the pyth-lazer-cardano GitHub dependency (aiken.lock pins 'main'); the corpus snapshot carries it at …/217b5917228b/ and all dependency-file line cites (lib/pyth.ak, lib/pyth/message.ak) are from that snapshot" — the parenthetical about line cites is right, but the leading sentence is wrong for two of the three modules.

**Exact correction for the revise lane** (artifact lines 152-160; and the matching
sentence in LIMITATIONS.md's cardalog section): split the attribution —

> the pinned file imports pyth and pyth/message, whose sources live in the
> pyth-network/pyth-lazer-cardano GitHub dependency (aiken.toml [[dependencies]];
> aiken.lock pins version "main"; corpus snapshot at repositories/
> pyth-network/pyth-lazer-cardano/217b5917228b/ — cited: lib/pyth.ak:24-36,
> lib/pyth/message.ak:10-23,43-72), and state and pyth_state, which are local
> modules of the pinned contracts package itself (lib/state.ak:14-38,
> validators/pyth_state.ak:16-17, siblings of the pinned file inside
> 465e8dcb5592/lazer/contracts/cardano/), all cited for facts only, off-surface
> per the CU-055 sibling-citation practice (CU-055 .clog:142-148).

No other change is required; the in-body cites (pyth_state.ak:16-17,
lib/state.ak:18-31 etc.) are already correct once read against the pinned package.

### F2 (class 6, non-blocking observation): VERIFICATION.md diagnostic omits the final token

VERIFICATION.md's cardalog diagnostic records
`…clog:168:53-168:53: invalid character` — my reproduction yields
`…clog:168:53-168:53: invalid character '['`. The location and message match;
only the quoted offending character is dropped from the recorded string. Not a
missing-data failure (exit, state, and diagnostic are present and accurate as far
as they go); recommend recording the full line in any revise-round touch.

### F3 (observation, controller-owned file): LIMITATIONS.md typo

LIMITATIONS.md cardalog section: "the locked locked head schema" (doubled word).
Cosmetic; LIMITATIONS.md is controller-assembled, noted here for the integration
pass only.

## Idiomaticity (class 3)

No non-idiomatic-but-legal constructs found. Header provenance block first with
all A1 fields (CLG-01); directive order per CLG-02; `%`-only comments; entry named
after the source validator (CLG-14); lane id `w5-cu-060-cardalog` matches the
uniform `wN-cu-NNNN-cardalog` convention across all 110 `.clog` artifacts
(census run this session — the style guide CLG-19.2 literal `wave-<unit-slug>`
spelling is uniformly superseded by campaign practice, so no precedent is
deviated from); reviewer field correctly `queued` (first review round, CLG-19.1).
**Class 3: PASS.**

## Checks run (this session)

1. `shasum -a 256` — corpus source and artifact (both match; output above).
2. Full read of the corpus source `pyth_price.ak` (215 lines) and the artifact (181 lines).
3. Full read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
4. `_build/install/default/bin/cardalog check <artifact>` from the repo root — exit 1, `CLOG-LC2-E-PARSE: …:168:53-168:53: invalid character '['` (reproduces VERIFICATION.md and the ask's expected first diagnostic).
5. Full read of pinned-package siblings `lib/state.ak` (175 lines) and `validators/pyth_state.ak` (147 lines); dependency files `lib/pyth.ak` (517 lines) and `lib/pyth/message.ak` (142 lines); `aiken.toml`/`aiken.lock` of the pinned contracts package and `aiken.toml` of the dependency snapshot; full `find` of the dependency snapshot and the pinned contracts package.
6. Rubric, cardalog style guide (CLG-01..CLG-19), locked fixture read in full.
7. Phase 8 authority grep — RewardingScript/CertifyingScript Constr indices confirmed verbatim.
8. Canonical-surface grep (fixture + FC00-FC07 cardalog) — only `spending_script` attested; no reference-input/credential/withdrawals/ed25519 forms; crypto ends at pre-lock `sha256_eq/2`.
9. Precedent verification: CU-055 (:86-87, :93-95, :102-122, :124-130, :137-143, :142-148, :152-156, :186-194), CU-117 (:73-83, :78-81), CU-201 (:38, :63-66), CU-085 (:111-112, :117).
10. Conventions census: lane ids (all 110 `.clog`), module-name lengths, `git cat-file -t` on the base commit.

## What I did NOT check

- The campaign-wide "70/70 provenance_ok" and W5-selection claims in SOURCE.md (campaign-scope files; this unit's provenance was instead verified directly, hash and files).
- The four sibling artifacts of CU-060 (cabol/pascard/adabasic/karda) and the adabasic "controller r1 gate fix" — separate review cells.
- No `dune build`/`make` (prohibited by the ask); the cardalog check binary already existed and executed.
- No campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) was read or touched.
- The corpus-provenance JSON inside the dependency snapshot was not consulted (not needed for the finding; the file inventory is decisive).
