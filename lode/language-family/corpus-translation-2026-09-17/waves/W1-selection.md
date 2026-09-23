# W1 wave selection (T-19)

Campaign: `CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17`

Date: 2026-09-23. Branch context: controller main worktree
`/Users/angerman/Projects/zw3rk/cabol`; selection-only ask — no git commands,
no builds; the sole write is this file.

Selected from `corpus-idiomatic/cardano-2026-08-29/units.jsonl` (158 selected
units). Every pick was cross-checked against `catalogue-map.jsonl`: each of the
24 contract_ids below maps to exactly one `selected` catalogue row (row numbers
1, 21, 22, 25, 26, 30, 31, 37, 38, 39, 40, 42, 61, 86, 89, 111, 117, 144, 154,
164, 204, 207, 208, 211).

Law applied:

- Plan §4 selection gates (complete-source; license recorded; on-chain;
  expressible) + plan §4.5 wave ladder: **W1 = authorization (signer/role
  gates), timelocks (validity windows, deadlines), native-policy-era
  (multisig/timelock semantics)**; Stage 2 T-19 records the wave in
  `waves/W1-selection.md` (this file).
- Pilot exclusion: the 10 W0 units `CU-005-`, `CU-017-`, `CU-019-`, `CU-029-`,
  `CU-032-`, `CU-041-`, `CU-084-`, `CU-112-`, `CU-148-`, `CU-201-` are
  already translated and are excluded.
- Wave-field preference: rows tagged `W1` or `W1-candidate`. On 2026-09-23 a
  user license decision ("all" on the reported ruling list) promoted 24
  formerly license-blocked rows; the promotion is recorded in each row's
  `reason` field. Four of those promoted rows are ladder-W1 and hard-bias
  clean and are included here (CU-061, CU-117, CU-164, CU-208); the other 20
  promoted rows are not ladder-W1 or fail the hard bias — itemized under
  "Excluded notables".
- Hard bias: non-empty `source_sha256` (24/24 hold; the three promoted rows
  lacking hashes — CC-0081, CC-0165, CC-0237 — are excluded, see notables);
  `completeness: complete-source` (24/24); license recorded (MIT /
  Apache-2.0 / BSD-3-Clause / CC0), with two exceptions carried by the
  2026-09-23 promotion itself (CU-117, CU-208 — `license` field still
  `unknown`, unblocked by the explicit user license decision recorded in the
  row; flagged per-unit below).
- Spread floors: ≥6 pure signer/authorization units (6 primary, see ladder
  table); ≥6 timelock-bearing units (10); ≥2 native-policy/multisig-semantics
  units (3). Preference for short/simple sources (fast wave): complexity
  tally simple 11 / medium 12 / hard 1. Eight picks are non-W1-tagged
  (`W0-candidate`) rows — each is category-clear ladder-W1 and justified
  per-unit below.

## Selected units

Source paths are `repo :: path` at the pinned commits in `units.jsonl`
(`cardano-foundation/cardano-templates` rows are all @ `cbc86fc5…`;
`Anastasia-Labs/aiken-design-patterns` rows @ `dab05940…`;
`Anastasia-Labs/aiken-upgradable-multisig` @ `7cfc472d…`). Work orders must pin
`repo@commit + path + source_sha256` per `units.jsonl`.

| # | unit_id | title | category | wave | license | source | rationale | complexity |
|---|---------|-------|----------|------|---------|--------|-----------|------------|
| 1 | `CU-030-cardano-foundation-template-simple-trans` | Cardano Foundation template — Simple transfer (Scalus) | Transfer / payment | W0-candidate | MIT | cardano-foundation/cardano-templates :: simple-transfer/fullstack/scalus/SimpleTransferValidator.scala | Pure signer gate, twin of pilot CU-029 from the second source language (owner/recipient datum + Deposit/Release) — controlled same-policy probe anchoring the wave floor. Non-W1 tag justified: category is the ladder-W1 signer rung in its minimal form. | simple |
| 2 | `CU-039-cardano-foundation-template-vault-aiken` | Cardano Foundation template — Vault (Aiken) | Wallet / custody | W1 | MIT | cardano-foundation/cardano-templates :: vault/onchain/aiken/validators/vault.ak | 104-line custody vault, signature-gated spend — the simplest W1-tagged signer/authorization row. | simple |
| 3 | `CU-040-cardano-foundation-template-vault-scalus` | Cardano Foundation template — Vault (Scalus) | Wallet / custody | W1 | MIT | cardano-foundation/cardano-templates :: vault/fullstack/VaultValidator.scala | Scalus twin of #2 — deliberate same-policy/cross-language pair (W0 precedent: CU-029 vs CU-148). | simple |
| 4 | `CU-207-gimbalabs-helios-faucet` | Gimbalabs Helios faucet | Faucet / controlled distribution | W1 | MIT | gimbalabs/ppbl-2024-helios-examples :: contracts/faucet.hl | Token-gated withdrawal, authorization-shaped per its row note (W1, not W3, despite token involvement); watch the inline-datum continuation capability it flags. | medium |
| 5 | `CU-001-cardano-foundation-template-anonymous-da` | Cardano Foundation template — Anonymous data (Aiken) | Data commitment / storage | W1 | MIT | cardano-foundation/cardano-templates :: anonymous-data/onchain/aiken/validators/anonymous-data.ak | Signer+hash-gated authorization: mint marker named `blake2b_256(pkh \|\| nonce)`, reveal requires the signer to reconstruct the hash; mint-token adjacency to W3 recorded in fidelity notes. | medium |
| 6 | `CU-086-parameter-validation` | Parameter validation | Parameterized validator | W1 | MIT | Anastasia-Labs/aiken-design-patterns :: lib/aiken-design-patterns/parameter-validation.ak | Authorization hygiene for parameterized script instances — CBOR bytearray prefix/postfix checks map to exposed UPLC byte builtins; off-chain codegen not translated. | medium |
| 7 | `CU-021-cardano-foundation-template-htlc-aiken` | Cardano Foundation template — HTLC (Aiken) | HTLC / atomic swap | W0-candidate | MIT | cardano-foundation/cardano-templates :: htlc/onchain/aiken/validators/htlc.ak | The canonical timelock rung: `sha2_256` preimage claim OR refund after expiry (hash is a validator parameter). Non-W1 tag justified: HTLC expiry is a validity-window deadline, ladder-W1. | simple |
| 8 | `CU-022-cardano-foundation-template-htlc-scalus` | Cardano Foundation template — HTLC (Scalus) | HTLC / atomic swap | W0-candidate | MIT | cardano-foundation/cardano-templates :: htlc/fullstack/scalus/HtlcValidator.scala | HTLC datum variant (`sha3_256`, committer/receiver/timeout) — genuinely different hash builtin, not a content twin; per-language hash-builtin fidelity contrast with #7. Same W1 justification as #7. | simple |
| 9 | `CU-042-cardano-foundation-template-vesting-scal` | Cardano Foundation template — Vesting (Scalus) | Time-locked payment | W0-candidate | MIT | cardano-foundation/cardano-templates :: vesting/fullstack/scalus/VestingValidator.scala | Scalus twin of pilot SMOKE CU-041 — same owner-clawback / beneficiary-after-`lock_until` shape from a second independent source; the twin W0 deliberately left "for later waves". Non-W1 tag justified: time-locked payment is the W1 timelock rung. | simple |
| 10 | `CU-089-validity-range-handling` | Validity-range handling | Validity interval | W0-candidate | MIT | Anastasia-Labs/aiken-design-patterns :: lib/aiken-design-patterns/validity-range-normalization.ak | 77-line pure interval datatype + normalizer — timelock semantics with zero validator boilerplate; row note "pilot-suitable". Non-W1 tag justified: validity-interval handling is the W1 timelock rung's primitive. | simple |
| 11 | `CU-154-plutus-apps-use-case-vesting` | plutus-apps use case — Vesting | Vesting / timelock | W0-candidate | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/Vesting.hs | Haskell-source deadline vesting — third independent source shape for the same policy family as #9/#12. Non-W1 tag justified: vesting/timelock category, ladder-W1. | medium |
| 12 | `CU-164-plinth-plutarch-comparison-vesting-spend` | Plinth–Plutarch comparison — Vesting / spending | Vesting / timelock | W1 | BSD-3-Clause | seungheonoh/plinth-plutarch-comparison :: src/Vesting/Contracts/Vesting.hs | W1-tagged vesting/spending pair from the comparison corpus, unblocked by the 2026-09-23 promotion; pick the Plutarch main source, record the Plinth twin as variant. | medium |
| 13 | `CU-204-vesting` | Vesting | Vesting / timelock | W0-candidate | MIT | lley154/helios-examples :: vesting/contracts/vesting.hl | Helios-source vesting — fourth source language for the deadline policy. Non-W1 tag justified as #11. | simple |
| 14 | `CU-208-helios-time-lock` | Helios time lock | Vesting / timelock | W1 | unknown (user-authorized 2026-09-23) | wowica/helios-time-lock :: validator.hl | 30-line two-path time-lock (owner before deadline / beneficiary after) — the W1 anchor shape at minimum size; promoted row, license unblocked by explicit user decision. | simple |
| 15 | `CU-211-pebble-linear-vesting` | Pebble linear vesting | Vesting / timelock | W0-candidate | Apache-2.0 | HarmonicLabs/pebble :: examples/linear-vesting/src/index.pebble | Pebble-source linear vesting — fifth source dialect; linear-vesting arithmetic over a validity window. Non-W1 tag justified as #11. | medium |
| 16 | `CU-117-vesting-permissioned-oracle` | Vesting + permissioned oracle | Vesting / oracle | W1-candidate | unknown (user-authorized 2026-09-23) | cardano-apexpool/opshin-smart-contract-examples :: vesting_oracle_fee/vesting/contract.py | Promoted row; the vesting-claim-with-fee core is the W1 timelock unit — the oracle publish path is recorded as W5-adjacent and is not what earns the pick; gives an OpShin-source timelock row. | medium |
| 17 | `CU-111-opshin-example-simple-script` | OpShin example — Simple script | Basic validation / tutorial | W1 | MIT | OpShin/opshin :: examples/smart_contracts/simple_script.py | Despite the name, a RequireSignature / RequireAllOf / RequireAnyOf / RequireMOf primitive set (3.4KB) — native-multisig semantics in OpShin source; native-policy rung, Python source. | simple |
| 18 | `CU-144-plutus-apps-use-case-multisig` | plutus-apps use case — MultiSig | Multisig wallet | W1 | Apache-2.0 | IntersectMBO/plutus-apps :: plutus-use-cases/src/Plutus/Contracts/MultiSig.hs | Count of `txSignedBy` hits ≥ `minNumSignatures` — pure m-of-n authorization, no datum/timelock; the simplest multisig row in the inventory. | simple |
| 19 | `CU-061-aiken-upgradable-multisig` | Aiken upgradable multisig | Upgradeable multisig | W1-candidate | Apache-2.0 | Anastasia-Labs/aiken-upgradable-multisig :: validators/multisig.ak | Promoted 2026-09-23 (its row note: "Intended wave if license clears: W1"): NFT-authenticated multisig Init/Sign/Update/Remove mint+spend state machine — multisig semantics plus role transitions. | medium |
| 20 | `CU-025-cardano-foundation-template-payment-spli` | Cardano Foundation template — Payment splitter (Aiken) | Payment splitting / royalties | W1 | MIT | cardano-foundation/cardano-templates :: payment-splitter/onchain/aiken/validators/payment-splitter.ak | Static payout authorization: payees are script parameters, any payee may trigger settlement, per-payee net-output equality must hold. | medium |
| 21 | `CU-026-cardano-foundation-template-payment-spli` | Cardano Foundation template — Payment splitter (Scalus) | Payment splitting / royalties | W1 | MIT | cardano-foundation/cardano-templates :: payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala | Scalus counterpart; per its row note translate the optimized variant and record the naive O(N²) one as variant. | medium |
| 22 | `CU-037-cardano-foundation-template-upgradable-p` | Cardano Foundation template — Upgradable proxy (Aiken) | Architecture pattern | W1 | MIT | cardano-foundation/cardano-templates :: upgradable-proxy/onchain/aiken/validators/proxy.ak | Delegation/authorization: proxy.ak + two script-logic delegate versions; row note assigns W1 (no proxy rung in the ladder — judgment call recorded). | medium |
| 23 | `CU-038-cardano-foundation-template-upgradable-p` | Cardano Foundation template — Upgradable proxy (Scalus) | Architecture pattern | W1 | MIT | cardano-foundation/cardano-templates :: upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala | Scalus twin of #22 — same-policy/cross-language pair. | medium |
| 24 | `CU-031-cardano-foundation-template-simple-walle` | Cardano Foundation template — Simple wallet (Aiken) | Wallet / authorization | W1 | MIT | cardano-foundation/cardano-templates :: simple-wallet/onchain/aiken/validators/funds.ak | Wallet authorization bundle as one unit (funds.ak spend vault + wallet.ak INTENT_MARKER policy + intent.ak registry) — the wave's one deliberately hard multi-script authorization unit; Plutus twin of pilot CU-032. | hard |

## Ladder coverage (W1 = authorization / timelocks / native-policy)

| W1 rung | Floor | Satisfied by (primary) | Also touched by |
|---|---|---|---|
| Pure signer/authorization | ≥6 | **CU-030** (pure signer gate), **CU-039**, **CU-040** (custody signature gates), **CU-207** (token-gated withdrawal), **CU-001** (signer+hash gate), **CU-086** (instance authorization hygiene) | CU-031 (wallet authorization), CU-111/CU-144/CU-061 (multisig signer checks), CU-037/CU-038 (delegation) |
| Timelock-bearing | ≥6 | **CU-021**, **CU-022** (HTLC expiry), **CU-042**, **CU-154**, **CU-164**, **CU-204**, **CU-208**, **CU-211** (deadline/linear vesting), **CU-089** (validity-interval primitive), **CU-117** (vesting-claim deadline) | CU-039/CU-040 vault note mentions signature+timelock custody |
| Native-policy-era (multisig/timelock semantics) | ≥2 | **CU-111** (RequireMOf/AllOf/AnyOf primitive set), **CU-144** (m-of-n signer count), **CU-061** (upgradable multisig state machine) | every timelock row carries native-era semantics; see caveat below |
| Static payout / role authorization (remainder) | judgment | CU-025, CU-026 (payee-set payout), CU-037, CU-038 (proxy delegation), CU-031 (multi-script wallet) | — |

Native-era caveat, recorded explicitly: the inventory's only true
native-script-era row (no Plutus validator — off-chain `Timelock.MOf` multisig)
is CU-032, which is a W0 pilot unit and therefore excluded. The rung is covered
instead by the three multisig-semantics units above, per the W1 rung
definition ("multisig/timelock semantics").

## Calibration candidate (SMOKE-like, first dispatched lane set)

**`CU-208-helios-time-lock`** — Helios time lock.

Why: the simplest unit of the 24 — a clean, complete 30-line single spending
validator with the two canonical W1 authorization paths (owner before deadline
/ beneficiary after), i.e. the same policy family as the W0 SMOKE unit
(CU-041 vesting, 139 lines) at minimum size. It is `complete-source`, carries a
non-empty `source_sha256`, is a 2026-09-23 promoted row (so calibration also
exercises the new license directive end-to-end), and its Helios source is a
light fifth-language probe without heavy machinery. Runner-ups rejected:
CU-030 adds a datum and a two-redeemer switch (no time element);
CU-089 is a pure library module, not a spend validator, so it exercises less of
the pipeline.

## Excluded notables

- **Pilot units (law exclusion, 10):** CU-005-, CU-017-, CU-019-, CU-029-,
  CU-032-, CU-041-, CU-084-, CU-112-, CU-148-, CU-201-. CU-032 is called out
  because it is also the sole true native-script-era row (see caveat above).
- **Promoted 2026-09-23 but not picked (16):**
  - CU-081 (CC-0081): GPL-3.0 (outside the MIT/Apache/BSD/CC0 bias), empty
    path and `source_sha256`, and a 223-file challenge collection with no
    single main source — fails three biases at once.
  - CU-165 (CC-0165): `fragment` completeness, no path/hash recorded ("no
    in-snapshot file matches the catalogue's named unit").
  - CU-237 (CC-0237): `fragment`, no path/hash, and a compiler/intermediate
    library, not a contract example set.
  - CU-062: payment-subscription; its own row note says "Intended wave if
    license clears: W2" (subscription lifecycle is stateful spending) — W2,
    not ladder-W1.
  - CU-133: MathBounty main path; row note maps the collection majority to W2
    and Oracle/ to W5 — not ladder-W1.
  - CU-114, CU-115, CU-116: promoted, but row notes land them W5 / W3 / W3.
  - CU-160, CU-161: programmable tokens → W3 (and CU-160's main source is a
    106KB linked-list token — far from a fast wave).
  - CU-162, CU-166, CU-167: governance/certifying/voting → W5.
  - CU-163: crowdfund → W2 per its row note.
  - CU-213: collaborative NFT multi-validator app → likely W3.
  - CU-226: bridge protocol state machine → W4, very large bundle.
  - CU-227: scalus-starter minimal minting policy — a minting policy is the
    ladder-W3 rung, not W1, despite the W1-candidate tag; strongest W0-grade
    row here, keep for the minting wave.
  - CU-235, CU-236: W6 experimental-track prototypes per their row notes.
- **W1-tagged rows not picked (3):** CU-049 Seedelf (hand-rolled
  discrete-log Schnorr NIZK with gas-heavy modexp — the one hard
  crypto-authorization row; deferred from a deliberately fast wave);
  CU-156 Plutarch design-pattern collection (multi-script split needed; main
  path MerkelizedValidator duplicates the CU-085 mechanism in a second
  language — better in W4 alongside its Aiken sibling); CU-112 pilot-excluded.
- **Timelock-adjacent W0-candidate rows not picked:** none remain unconsidered
  — the eight W0-candidate picks above are every complete-source, hashed,
  permissively-licensed non-pilot row whose category is ladder-W1.

## Selection properties

- Units: 24 exactly. `complete-source`: 24/24. Non-empty `source_sha256`:
  24/24 (all three promoted no-hash rows — CC-0081, CC-0165, CC-0237 —
  excluded).
- Licenses: MIT ×17, Apache-2.0 ×4, BSD-3-Clause ×1, user-authorized-promotion
  ×2 (CU-117, CU-208 — `license` field `unknown`, unblocked by the recorded
  2026-09-23 user license decision; work orders must cite that promotion
  record in their provenance headers).
- Wave field: `W1` ×14, `W1-candidate` ×2 (CU-061, CU-117 — both promoted),
  `W0-candidate` ×8 (each category-clear ladder-W1: HTLC/timelock,
  vesting, validity interval, signer transfer). Pilot-excluded rows: 0.
- Promotion uptake: 4 of the 24 promoted rows included (CU-061, CU-117,
  CU-164, CU-208); the other 20 are itemized above (not ladder-W1 or fail the
  hard bias).
- Complexity guess: simple ×11, medium ×12, hard ×1 (CU-031, kept as the
  wave's single multi-script authorization bundle).
- Origin spread: 11 pinned repos / 6 source languages —
  `cardano-foundation/cardano-templates` ×12 (Aiken ×6, Scalus ×6 — the W1
  rows concentrate there; the twins are deliberate same-policy
  cross-language pairs, W0 precedent CU-029 vs CU-148),
  `Anastasia-Labs/aiken-design-patterns` ×2,
  `Anastasia-Labs/aiken-upgradable-multisig` ×1, `OpShin/opshin` ×1,
  `cardano-apexpool/opshin-smart-contract-examples` ×1,
  `IntersectMBO/plutus-apps` ×2, `seungheonoh/plinth-plutarch-comparison` ×1,
  `lley154/helios-examples` ×1, `gimbalabs/ppbl-2024-helios-examples` ×1,
  `wowica/helios-time-lock` ×1, `HarmonicLabs/pebble` ×1. Source languages:
  Aiken ×9, Scalus ×6, Helios ×3, Haskell/Plinth ×3, Python/OpShin ×2,
  Pebble ×1. Every unit is translated into all five family languages
  regardless of origin.
- Provenance caveat (as W0): unit facts are taken from `units.jsonl` /
  `catalogue-map.jsonl` as recorded at T-07 and the 2026-09-23 promotion;
  source bytes were not re-hashed in this ask. Artifact work orders must pin
  `repo@commit + path + source_sha256` per `units.jsonl`.
