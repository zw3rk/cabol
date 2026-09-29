# REVIEW — CU-064-cardano-ambassador-tool-validators × pascard (W5 round 1)

**VERDICT: ACCEPT** (a6_confirmed: true; route parses the artifact clean, so this is a
plain ACCEPT, not accepted-pending-route)

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md), date 2026-09-29.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W5 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.pascard`
- Source of record: `on-chain/validators/proposal/spend.ak` @
  cardano-foundation/cardano-ambassador-tool 77297436704b93ba53887a0284203a4b264e64ad.

## Summary judgment

A whole-policy-inexpressible translation rendered as the PAS-17 shell-4 spending
program with bare `accept`, following the accepted CU-084/CU-086/CU-087 precedent
posture. Every source policy leg is recorded as a gap with the blocking rule id in
both the header and LIMITATIONS.md; the net acceptance relation is stated in the
downward-honest direction ("strictly weaker — the artifact accepts a strict
superset"); every corpus claim I could test verified exactly. Zero blocking
findings; one non-blocking observation (H-OBS-1).

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing leg of `spend.ak` is traced or recorded:

| Source leg | Evidence | Recording |
|---|---|---|
| `validator proposal(oracle_nft: PolicyId)` (spend.ak:7) | read in full, line 7 | header lines 25-31 + LIMITATIONS.md:24 (PAS-21(3), A7; no relocation, no fabricated placeholder) |
| oracle reference-input lookup + inline-datum decode + `proposal_token` read (spend.ak:14-18; utils.ak:13-33, types.ak:33) | utils.ak:13-33 and types.ak:33 read; `quantity_of(..., "") == 1` is at utils.ak:21 exactly as cited | header lines 10-15, LIMITATIONS.md:20 (PAS-15(6), (8), (12)) |
| `find_input(inputs, utxo)` own-input lookup (spend.ak:19) | read, line 19 | LIMITATIONS.md:21 (PAS-15(6), (8)) |
| `value_policy_info` token-identity recovery (spend.ak:21-22) | read, lines 21-22 | LIMITATIONS.md:22 (PAS-15(12)) |
| `policy_only_minted_token(mint, policy_id, asset_name, -1)` burn + policy confinement (spend.ak:23) | read, line 23 | LIMITATIONS.md:23 (PAS-11; PAS-15(11), (12); FC04 forms correctly not reused under spending) |
| `else(_) { fail }` (spend.ak:26-28) | read, lines 26-28 | header lines 20-21 cite it; net-relation sentence scopes the artifact to "every spending transaction", which is the shell's inherent purpose boundary (CU-084 precedent) |

- Purpose preserved: `purpose spending` (artifact line 92, header line 84). The corpus
  row is dual-purpose ("Script purpose": "Minting + spending",
  `manifest/contracts.jsonl` CC-0064); the header discloses the sibling mint policies
  as outside the pinned path (lines 22-23). Not swapped (A9).
- No silent simplification: every dropped leg has a LIMITATIONS entry with the
  blocking rule id. No datum/redeemer fabrication: the source reads neither its
  `Option<ProposalDatum>` datum nor its redeemer (spend.ak:9-12), and the artifact
  correctly adds no typed-datum shell (which would add a rejection the source does
  not make) — header lines 33-42, LIMITATIONS.md:25-26.
- **Posture confirmation** (explicitly requested of the reviewer in LIMITATIONS.md:30,
  item 2): bare-accept fail-open (PAS-19 rung (c)) is **confirmed** as the correct
  rung. Rung (b) fail-closed is not spellable on this surface: no `reject` statement
  exists (PAS-15(4)) and an unmatchable-guard workaround would require inventing a
  key hash, barred by PAS-21(3) DON'T. Same-language precedents: CU-084
  `.pascard:48-54`, CU-086 `.pascard:51-57`, CU-087 `.pascard:73-79` — all
  bare-accept shell 4, all with the same "recorded deviation, not a silence" wording.
- Net acceptance relation stated and correct: source fails closed on every `expect`
  (spend.ak:19, 21) and on the burn check (:23); the artifact accepts every spending
  transaction — strictly weaker, no leg stronger. Verified against my own reading of
  the source; matches the header's claim (lines 66-75).

## Class 2 — Surface legality (blocking): PASS

The artifact body (lines 90-96) is exactly PAS-17 shell 4, clause order exact:

```
program CardanoAmbassadorToolValidators;
plutus v3
purpose spending
params Context
begin
  accept
end.
```

- Shell 4 precedent: CU-084 `.pascard:48-54` (purpose spending) and CU-201
  `.pascard:31-39` (purpose minting) — byte-for-byte the same clause sequence.
- `plutus v3` without semicolon: FC07 route register
  (`examples/family/contracts/FC07-gift-simple/pascard/port.pascard:2`). The locked
  fixture's `plutus v3;` (fixture:3) is the locked-register variant with `uses`; the
  artifact consistently uses the route register throughout (no `uses`, no typed
  params) — no hybridization (PAS-17's systematic round-1 failure mode is absent).
- `params Context` untyped: FC00:2 and CU-084:51 precedent.
- Bare `accept` with no semicolon, `end.`: FC00:3-5, PAS-07.
- No invented syntax, no cross-language leakage, no FC04 mint forms under spending
  (header lines 53-57 records the decline; the ask's known v3-pragma-plus-mint-forms
  grammar-failure composition is avoided). No `reject`, no `if`, no loops, no
  operators — grep of the body confirms only the shell keywords.
- Header is `(** … *)` (lines 1-88), no foreign comment forms
  (`grep -n -- '--\|#\|///\|/\*\*'` on the artifact: no hits outside the `(**` opener).
- One `program` per file (`grep -c '^program'` → 1), PAS-01.

## Class 3 — Idiomaticity (quality): PASS

- Program name `CardanoAmbassadorToolValidators` = unit slug in PascalCase (PAS-14).
- File name = `<unit-id>.pascard`, matching every prior-wave unit.
- Lane id `w5-cu-064-pascard` follows the W1-W4 accepted convention — verified by
  survey: `grep -rh '^ *lane:' …/*/*.pascard` shows `w2-cu-…`, `w3-cu-…`,
  `w4-cu-…`, `w5-cu-…` throughout (no `wave-<unit-slug>-pascard` spelling in any
  accepted artifact; the style guide PAS-21(2) wording and the campaign practice
  diverge, and the artifact follows campaign practice — consistent with precedent,
  no finding).
- Header disclosure depth matches the CU-086/CU-087 family (long, source-line-cited
  banners); reads like the canonical shell-4 corpus artifacts.
- No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS (one non-blocking observation)

Every claim I could test, tested:

- Artifact sha256 `9fc91c947c253be0eeb94b0efe33f32148891d6d71dcf9a0d05cd1bd0a8ea416`
  — reproduced (`shasum -a 256`, matches the ask).
- Source sha256 `ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668`
  — reproduced against the pinned snapshot file.
- "aiken.lock lists only aiken-lang/stdlib v2.2.0 and sidan-lab/vodka 0.1.13" —
  TRUE: `on-chain/aiken.lock` read; requirements and packages list exactly those two.
- cocktail not vendored — TRUE: `find …/repositories -maxdepth 4 -iname '*cocktail*'`
  → 0 hits anywhere in the corpus.
- spec citation — TRUE: `on-chain/spec/5_proposal/spend.md:16-18` reads "1. Approve
  Sign-off Proposal / - `Proposal` token in own input is burnt", matching the
  header's quote (lines 8-9).
- utils.ak:13-33 (`get_oracle_nft_datum`; `""` asset-name `quantity_of … == 1` at
  line 21; InlineDatum required, NoDatum/DatumHash fail) — TRUE, read.
- types.ak:33 (`proposal_token: PolicyId`) and types.ak:102-107 (ProposalDatum =
  fund_requested/receiver/member/metadata with exactly the claimed types) — TRUE, read.
- Repo tests `validators/tests/proposal/spend.ak:19-123` — TRUE (123 lines; :19
  opens `fn mock_approve_sign_off_tx`, :123 closes).
- "eight validator pairs" — TRUE: 8 validator dirs (counter, member,
  membership_intent, oracle, proposal, propose_intent, sign_off_approval, treasury),
  each a mint.ak+spend.ak pair (treasury: spend.ak + w_sign_off.ak).
- Parse gate — reproduced exactly (see Class 6). No fake verification data.
- SOURCE.md artifact listings — TRUE: all five language files exist in the unit dir
  (`ls`), and the pascard header purpose is `spending` as SOURCE.md states.

**H-OBS-1 (non-blocking):** header line 60-61 says "the corpus row records the same
non-vendoring". I found no cocktail/dependency note on CC-0064 in the corpus
manifest (`manifest/contracts.jsonl` Notes: null; `manifest/contract-source-map.jsonl`
notes: null; no string `cocktail` anywhere in `manifest/*.jsonl`). If "corpus row"
refers to the campaign's `units.jsonl` row (which LIMITATIONS.md:30 elsewhere quotes
as discussing these very helpers), I could not check it — campaign ledgers are
barred to me. The material fact the clause supports (cocktail not vendored; helper
semantics grounded at use sites only) is independently verified TRUE from
`on-chain/aiken.lock` and the repository tree, and the header elsewhere states the
grounding precisely ("use-site grounding, not cocktail source", LIMITATIONS.md:30).
No fidelity or legality consequence; recorded for the controller to mirror-check.

## Class 5 — License/provenance (blocking): PASS

All A1/PAS-02 fields present in the `(** … *)` header (artifact lines 77-88):
unit-id, corpus-row CC-0064, source-repo, source-commit, source-path, source-sha256
(verified), license MIT (verified against the pinned repo's LICENSE file: "MIT
License / Copyright (c) 2025 SIDAN Lab"), purpose spending, base-commit
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-29, lane w5-cu-064-pascard,
reviewer `queued (a senior review is pending; you never self-accept)` — correct for
a first-round artifact per PAS-21(1) and the review ask (never self-accept; the
controller fills it after ACCEPT).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records: command
`dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`),
exit 0, mechanical state parsed-clean, diagnostic `name: CardanoAmbassadorToolValidators`.

My reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`, no dune/make
invoked — the pre-built binary was present and current):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.pascard
name: CardanoAmbassadorToolValidators
params: [Context]
body: [accept]
exit=0
```

Exit 0 and the first diagnostic line match VERIFICATION.md exactly. Per the review
ask, route behavior is not the legality test: this artifact parses clean because
every form it uses is route-register sanctioned (Class 2), and its A3 sanction was
judged by authority, not by route acceptance.

## A6 determination

`a6_confirmed = true`: every form in the artifact is authority-sanctioned
(PAS-17 shell 4; FC00/FC07 route register; CU-084/CU-201 precedent), and the parse
outcome — clean, exit 0, no failure — was reproduced and logged above. Since the
route accepts the artifact, the verdict is plain ACCEPT (accepted-pending-route is
not needed).

## Checks run

1. `shasum -a 256` on the artifact — matches ask (9fc91c94…a8ea416).
2. `shasum -a 256` on the pinned corpus source — matches ask (ca4d7a99…1d22668).
3. Full read of `spend.ak` (29 lines) and of the artifact (97 lines).
4. Full read of SOURCE.md, LIMITATIONS.md, VERIFICATION.md; rubric; pascard style
   guide; locked fixture; FC07 canonical; CU-084/CU-086/CU-087/CU-201 precedent
   artifacts.
5. Parse gate: `_build/install/default/bin/pascard parse <artifact>` → exit 0,
   `name: CardanoAmbassadorToolValidators` (reproduced; VERIFICATION.md matches).
6. Corpus repo audits: aiken.lock contents; cocktail-vendoring find (0 hits);
   spec/5_proposal/spend.md:14-20; lib/utils.ak:13-33; lib/types.ak:30-36, 100-108;
   validators/tests/proposal/spend.ak line count + :19/:123; validator-dir listing
   (8 pairs); LICENSE head.
7. Corpus manifest: CC-0064 row (contract name, canonical use case "Credential /
   role management", dual purpose, repo GH-0017); cocktail-string grep over
   `manifest/*.jsonl` (0 hits — basis of H-OBS-1).
8. Convention surveys: lane ids across all accepted pascard artifacts; shell clauses
   of CU-084/CU-086/CU-087/CU-201; unit-dir listing (5 language artifacts present).
9. Artifact hygiene greps: foreign comment forms (none), `^program` count (1).

## What I did NOT check

- `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `catalogue-map.jsonl`,
  `campaign.lock.json`, STATUS.md — barred (campaign ledgers); this is why H-OBS-1's
  "corpus row records" cross-reference could not be fully resolved.
- The translator's self-report — not in the repo, not requested, not reconstructed
  (bias control, plan §9). SOURCE.md/LIMITATIONS.md controller-assembled claims were
  audited, not credited as proof.
- The other four language artifacts of the unit (cabol/abas/karda/clog) — outside
  this per-artifact review; only their existence and SOURCE.md's listing of them
  were verified.
- Whether the parse binary is current w.r.t. HEAD — forbidden to build; the binary
  existed at `_build/install/default/bin/pascard` (symlink to
  `src/pascard/pascard_main.exe`, dated Sep 29 04:25) and ran successfully.
- Deployability/execution semantics of the generated UPLC for this artifact (no
  build/execute permitted; out of scope for the rubric).
