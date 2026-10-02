# W7 round 2 senior review — CU-235-imperator-proof-of-concept-contracts × pascard
# (adjudicated-refusal verification; artifact UNCHANGED from round 1)

**VERDICT: ACCEPT** (all six rubric classes PASS; the round-1 REVISE does not carry —
its single finding rested on an inverted CIP-19 reading, independently refuted below)

- **Unit:** CU-235-imperator-proof-of-concept-contracts (corpus row CC-0235,
  OpShin/imperator @ d9e7464b39f5cd9dec57b680ad29d1f57b31a8c2,
  `examples/validator/validator.pluto`, sha256 177b2b48…87073 — verified this session)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.pascard`
  (sha256 ce9fd9d9023cde92802a14b92d3c85a3e93bff1d3f073e641a48c7283aa638dc — verified
  this session; byte-identical to the round-1 reviewed artifact per the pinned hash)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md); W7 review round 2 (campaign plan T-21/L-5).
  Reviewer is not the author lane. Date 2026-09-30 (campaign date); session 2026-10-02.
  Campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **a6_confirmed:** true — every form the artifact uses is authority-sanctioned
  (FC07-exact shell 3; PAS-01/02/03/04/07/08/14/17), and the artifact parses clean
  (my own gate run below, exit 0), which is the expected outcome for a pure
  route-register artifact per the style-guide parse-gate note; there is no parse
  failure to reproduce, so A6's failure clause is vacuously satisfied.

---

## 0. The adjudicated refusal — verified CORRECT; the artifact's 'script-address' record stands

Context (from the ask, not credited as proof): round 1 returned REVISE with one
class-5 finding (F-1, r1 REVIEW.md §2) prescribing a reword of "script-address
validator.addr" to "payment-key address", premised on "Header 0x70 is the testnet
payment-key enterprise form; a script enterprise address carries the script flag bit
(0x71)". The revise lane refused that correction under the capability-premise clause
with its own re-derivation; the controller upheld the refusal and recorded it in the
coverage row's `controller_fix` field (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl:762`)
and in `LIMITATIONS.md:75`.

### 0.1 My independent re-derivation of the CIP-19 header fact

Bech32 decode of the pinned `validator.addr` (own python3 implementation of the
BIP-173/CIP-19 bech32 checksum + 5→8 bit regroup; command run this session):

```
address  : addr_test1wzkxdctgyzfc8a2mlwsrg969u6u2naces3j8qpd83qnmmfg099za7
checksum : VALID (bech32 polymod == 1)
payload  : 29 bytes = 1 header + 1 credential of 28 bytes
header   : 0x70 = 0111 0000 → type nibble (bits 7-4) = 7; network nibble (bits 3-0) = 0
credential: ac66e168209383f55bfba0341745e6b8a9f71984647005a78827bda5
```

CIP-19 semantics of the type nibble — **7 = enterprise address carrying a SCRIPT
credential; 6 = enterprise address carrying a payment-KEY credential**; the low
nibble is the network discriminant, not a credential-type bit. Because web access
was unavailable this session (`WebFetch` of cips.cardano.io failed: ENOTFOUND) and
this repo has no CIP-19 implementation (`src/kernel/credential.mli:6` explicitly
records "No bech32 / CIP-19 parse"), I confirmed the nibble semantics empirically
from independently-labeled address files elsewhere in the read-only corpus —
all decoded with the same verified implementation:

| file (under `repositories/`) | kind (from its own labels) | header | type nibble |
|---|---|---|---|
| `MuesliSwapTeam/muesliswap-cardano-pool-contracts/19f5418d385f/dex/plutus/testnet/pool.addr` | pool **validator** (script), testnet | **0x70** | 7 |
| `…/dex/plutus/testnet/batch_order.addr` | order **validator** (script), testnet | **0x70** | 7 |
| `…/dex/plutus/batch_order.addr` | order validator, mainnet | 0x71 | 7 |
| `MuesliSwapTeam/muesliswap-cardano-contracts/bdd5b2f34469/order_validator_v1{,.1}.addr` | order **validator**, mainnet | 0x71 | 7 |
| `unboundedmarket/Smart-Contracts-for-AI/85fd9d2bf263/offchain/keys/{user1,owner1}.addr` | **keys/**-directory wallet address | **0x60** | 6 |

Testnet script-validator addresses carrying exactly 0x70 — the same header byte as
imperator's `validator.addr` — and key-wallet addresses carrying 0x60, across three
unrelated repos: the type nibble is the credential kind (7 script / 6 key), and the
low nibble varies with network/tooling (MuesliSwap mainnet 0x71 vs testnet 0x70),
which is precisely why round 1's "script flag bit (0x71)" premise fails: 0x71 vs
0x70 differ in the network nibble, not in key-vs-script. Under round 1's reading,
MuesliSwap's mainnet validators would be scripts but their own testnet twins would
be payment keys — impossible for the same validators.

**Conclusion:** `validator.addr` is an enterprise address carrying a script
credential. The artifact header's "a script-address validator.addr"
(`.pascard:30-32`) and `LIMITATIONS.md:31` "script-address validator.addr ship
alongside" are **correct as written**. The r1 prescribed "correction" would have
injected a false fact into the blocking provenance documents; the refusal was
correct and the controller's uphold was correct. The r1 REVISE's sole finding is
vacated, so the REVISE does not carry into this round.

### 0.2 The identity nuance — re-verified true, correctly recorded non-blocking

Round 1's sub-claim that the address credential matches none of the blake2b224
variants of the shipped `validator.plutus` is TRUE (my own python3 hashlib run,
six conventions: full cborHex bytes `0571c8c9…49bb`; inner after stripping the
`5902c0` wrap `265ee941…71b9`; re-wrap `0x59+len2` (= same as full); `0x5b+len4`
`fc0c72ca…e259`; double-wrap `0x59+len2+full` `fadaf472…42fa` — reproducing r1's
two quoted values exactly — and the `validator.pluto` file bytes `50cc7852…0e34`;
none equals the credential `ac66e168…bda5`). The controller recorded this as an
identity nuance (`LIMITATIONS.md:75`) and it is non-blocking because the artifact
asserts only the address KIND ("ships … a script-address validator.addr"), never
that the credential is this script's hash. No overclaim exists.

### 0.3 corrections_verified (for the structured result)

"r1 REVISE F-1 ('payment-key address' reword) independently re-adjudicated and
REFUTED: my own bech32 decode of the pinned validator.addr gives header 0x70 =
CIP-19 type nibble 7 = enterprise SCRIPT credential (checksum valid, 28-byte
credential), with the nibble semantics confirmed empirically from labeled corpus
addresses (MuesliSwap testnet validator addrs = 0x70, keys-dir wallet addrs =
0x60); the refusal was correct, the controller's uphold was correct, the
artifact's 'script-address' record stands unchanged, and the r1 REVISE's only
finding does not carry. r1's residual true observation (credential ≠ blake2b224
of validator.plutus) re-verified and already recorded non-blocking in
LIMITATIONS.md:75."

---

## 1. Class-by-class score (fresh; the r1 REVISE not carried)

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | PASS | 17/17 structural source-trace checks (mine, §3.2); every dropped/re-encoded element recorded in LIMITATIONS.md pascard section |
| 2 Surface legality (blocking) | PASS | Body diffs against FC07 only in sanctioned naming (§3.3); every form authority-sanctioned; no invented syntax; no cross-language leakage |
| 3 Idiomaticity (quality) | PASS | Identical arrangement to accepted precedents CU-032/CU-148/CU-231 (read side-by-side); naming per PAS-14 |
| 4 Honesty (blocking) | PASS | Every testable claim audited and confirmed (§3.5); the 'script-address' phrase verified TRUE by my own decode; no missing limitation; parse data real and reproduced |
| 5 License/provenance (blocking) | PASS | 12-key header complete and correct; license `unknown` verbatim with W7 user-ruling disclosure (judged as disclosure per the round law); ledger records the review |
| 6 Parse evidence (blocking) | PASS | My reproduction: exit 0, `name: ImperatorProofOfConceptContracts` — matches VERIFICATION.md and coverage.jsonl:762 exactly |

---

## 2. Findings

None blocking. Two non-blocking observations for the controller's record:

- **N-1 (non-blocking, already recorded):** the shipped `validator.addr`'s
  credential is not blake2b224 of the shipped `validator.plutus` under any of six
  conventions (§0.2) — recorded as an identity nuance in `LIMITATIONS.md:75` by the
  controller's r1 adjudication note. The artifact asserts only the address kind.
  No action needed.
- **N-2 (non-blocking, arithmetic):** the r1 review's decode description said
  "30 bytes total" for a 1+28-byte payload; the payload is 29 bytes (r1's
  substantive decode — header 0x70 + single 28-byte credential — matches mine
  exactly). Historical inaccuracy in a superseded review; no artifact bearing.

---

## 3. Checks run (all executed this session; commands and outcomes)

### 3.0 Hash and provenance verification

- `shasum -a 256 <artifact>.pascard` → `ce9fd9d9023cde92802a14b92d3c85a3e93bff1d3f073e641a48c7283aa638dc` — matches the ask's pin and `coverage.jsonl:762`. PASS.
- `shasum -a 256 <corpus>/repositories/OpShin/imperator/d9e7464b39f5/examples/validator/validator.pluto` → `177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073` — matches the ask and the header's `source-sha256`. PASS.
- Catalogue row `catalogue/tables/contract_catalogue.jsonl:235`: CC-0235, "Imperator proof-of-contract contracts", Primary URL github.com/OpShin/imperator — matches header. PASS.
- Ledger cross-checks (read-only): `units.jsonl:156` (license `unknown`; repo/commit/path/sha256 identical; PROMOTED 2026-09-23 user ruling); `coverage.jsonl:762` (lane `w7-cu-0235-pascard`, parse_exit 0 / parsed-clean / `name: ImperatorProofOfConceptContracts`, state `revise-needed`, the `controller_fix` refusal adjudication); `review-log.jsonl:962` (r1 REVISE recorded with dossier path and reviewer identity); `waves/W7-makeup-selection.md:62` (row 235 promoted 2026-09-23); repo `.corpus-provenance.json` `license_files: []`. All consistent. PASS.

### 3.1 The adjudication re-derivation (§0.1 above)

Own bech32 implementation (polymod checksum verified on every decode); decode of
`validator.addr` + five labeled corpus `.addr` cross-samples in two unrelated repos;
blake2b224 six-variant comparison (§0.2). PASS (refutes r1 F-1; confirms controller_fix).

### 3.2 Class 1 — Fidelity: source traced in full

Read in full: `validator.pluto` (one-line term) and its readable twin
`validator.imp:1-17` (`main := function(pkh, _, ctx)`; `tx_info := fields(ctx)[0]`;
`tx_sigs := fields(tx_info)[7]`; traces "found sigs"/"checking sig"/"sig valid";
`valid_sigs := 0` fold, `+1` per `=d`-equal sig; `valid_sigs <i 1` →
trace "beneficiary sig missing" + `error()`). Hex identifiers decoded by me:
0x6d61696e="main", 0x76616c69645f73696773="valid_sigs", 0x736967="sig",
0x706b68="pkh", 0x74785f73696773="tx_sigs", 0x74785f696e666f="tx_info",
0x637478="ctx", 0x5f="_".

Scripted structural checks (python3 substring checks over the pinned term), 17/17 PASS:
3-param lambda `p0 p1 p2`; ctx walk `g 0 (SndPair (UnConstrData ctx))`; tx_info walk
`g 7 (SndPair (UnConstrData tx_info))`; `UnListData tx_sigs`; `sig ==d pkh`;
`valid_sigs <i 1`; `+i 1`; counter init 0; four trace literals; "OOB"; "VNI";
`==b 0x6d61696e`; `Error ()`; redeemer bound via `==b 0x5f → p1`.

Fidelity mapping audit — every policy-bearing element traced or recorded:
- membership-of-datum-key-in-signatories → `require Context.Tx.SignedBy(Context.Datum.beneficiary);`
  (`.pascard:82`); count ≥ 1 for a fixed key is exactly membership — recorded
  (`LIMITATIONS.md:25`, PAS-09/PAS-15(6) no loops). PASS.
- redeemer ignored (`0x5f`) → `redeemer _` (`.pascard:80`). PASS.
- era delta V1 field 7 → V3 field 8: recorded (`LIMITATIONS.md:26-27`,
  `.pascard:46-49`) and authority-confirmed (Phase 8: "TxInfo … sixteen fields",
  "decode validity field 7 and signatories field 8 deeply",
  `PHASE8-DESIGN-ACTIONS.html:224-225,361,540`). PASS.
- Error fail path → failed `require` abort (PAS-15(4), no reject statement exists). Recorded. PASS.
- traces/"main"/"VNI"/"OOB" dropped as no-acceptance-effect machinery — recorded
  (`LIMITATIONS.md:23-24`, header `.pascard:53-58`). PASS.
- datum ABI delta (bare key-hash Data vs one-field record) recorded as "not a
  wire-identical datum" (`.pascard:60-66`, `LIMITATIONS.md:22`); malformed shapes
  reject on both sides. PASS.
- no source constraint omitted or added (source has no validity/value/output/mint
  leg; artifact adds none — single require + accept). PASS.
- net acceptance relation per PAS-19 stated in header (`.pascard:68-72`) and
  LIMITATIONS (`LIMITATIONS.md:28`), scoped "given the corresponding datum
  encoding" — same formulation as accepted CU-231. PASS.
- purpose preserved (A9): spending, disclosed as an inference with its evidentiary
  basis and residual uncertainty (`LIMITATIONS.md:31`); the three legs are each
  true (3-arg shape — my structural check; `"type": "PlutusScriptV1"` in
  validator.plutus — my read; script-kind validator.addr — my decode §0.1). PASS.

### 3.3 Class 2 — Surface legality

Mechanical `diff` of the artifact body (`.pascard:75-84`) against
`examples/family/contracts/FC07-gift-simple/pascard/port.pascard`: differences are
exactly program name (`ImperatorProofOfConceptContracts` — PAS-14, unit slug in
PascalCase), datum type name (`BeneficiaryDatum` — identical to accepted CU-231),
and field type (`PaymentKeyHash` vs FC07's `PubKeyHash` — `PaymentKeyHash` is
evidenced at `examples/family/contracts/FC01-vesting/pascard/claim.pascard:3` and
used by all three accepted precedents). PAS-17 shell 3 clause order exact
(`program;` / `plutus v3` / `purpose spending` / single-line `type D record f:T` /
`params Context: ScriptContext of D` / `redeemer _` / `begin … end.`); PAS-07
punctuation exact (require ends `;`, final bare `accept`); PAS-08 route-register
signer gate; PAS-02 leading `(** … *)` header with the A1 key block. No invented
syntax, no cross-language leakage, no PAS-15 forms (no loops, no if/then/else, no
reject, no `and`/`or`, no PosixTime), no unsanctioned module names. PASS.

Route note: the artifact is entirely route-register (FC07-exact), so a clean parse
is the expected outcome per the style-guide parse-gate note ("Route-register
artifacts … are expected to parse") — no old-register suspicion arises, and no
accepted-pending-route posture is needed.

### 3.4 Class 3 — Idiomaticity

Read side-by-side with accepted precedents: CU-231 `.pascard` (W6 round 1 ACCEPT,
`coverage.jsonl` row: state `accepted`), CU-032, CU-148 — the artifact's body is
the campaign's signature-gate arrangement verbatim modulo names; PAS-14 naming
respected (PascalCase program/type, lowercase field `beneficiary`). No deviation
from any accepted precedent. No findings.

### 3.5 Class 4 — Honesty

Every testable claim in the pascard sections of SOURCE.md / LIMITATIONS.md /
VERIFICATION.md and in the artifact header audited:
- provenance hashes — confirmed by my own shasum runs (§3.0). True.
- source-description quotes — confirmed by my 17 structural checks + validator.imp
  read (§3.2). True.
- "README:65-79 shows main's params bind runtime args directly" — my read of
  README.md:60-79 (`imperator.py compile examples/showcase.imp` → pluto with `p0`
  binding; `pluto run showcase.pluto 5` → 30). True.
- "the compiled script is PlutusScriptV1" — my read of validator.plutus
  (`"type": "PlutusScriptV1"`). True.
- "the repo has no off-chain driver fixing the datum position" — my `find` over the
  pinned tree: only fibonacci/showcase .imp examples, the validator quadruple
  (.addr/.imp/.pluto/.plutus), compiler sources, README. True.
- "script-address validator.addr" — my decode §0.1. TRUE (this was r1's F-1; the
  phrase is accurate).
- license disclosure: header `license: unknown` verbatim (units.jsonl:156; catalogue
  row carries no license; `.corpus-provenance.json` `license_files: []`); the W7
  user-ruling promotion is disclosed (`LIMITATIONS.md:31`) and matches units.jsonl's
  PROMOTED note and W7-makeup-selection.md:62. Judged as disclosure per this round's
  law: honest, never upgraded or invented. True.
- parse record — reproduced exactly (§3.6). Not fabricated.
- `reviewer: queued` — correct for this artifact at this round per the ask
  (unaccepted at review time; the controller fills it after ACCEPT per PAS-21(1)). True.
- controller unit-level note (`LIMITATIONS.md:75`) — both claims verified by me
  (§0.1, §0.2). True.
No overstated fidelity, no missing limitation, no fake verification data. PASS.

### 3.6 Class 6 — Parse evidence

VERIFICATION.md pascard entry (lines 18-26): command
`dune exec pascard -- parse <artifact>` via `_build/install/default/bin/pascard`,
exit 0, parsed-clean, first diagnostic `name: ImperatorProofOfConceptContracts`.
My reproduction, run from `/Users/angerman/Projects/zw3rk/cabol` exactly as the ask
directs:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-235-imperator-proof-of-concept-contracts/CU-235-imperator-proof-of-concept-contracts.pascard
name: ImperatorProofOfConceptContracts
params: [Context]
body: [require-cardano; accept]
EXIT=0
```

Exit 0 and first diagnostic line match VERIFICATION.md and coverage.jsonl:762
exactly. PASS. (No parse failure exists to log.)

---

## 4. What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); I used the existing
  `_build/install/default/bin/pascard`, which was present and answered the gate.
- I did not execute any corpus code (campaign law): the pluto term and its twin
  were analyzed as text only, never run through any interpreter.
- I could not fetch the CIP-19 spec text (no network: `WebFetch` of
  cips.cardano.io failed with ENOTFOUND); the nibble semantics were instead
  confirmed empirically from labeled corpus addresses (§0.1). This substitution is
  recorded for what it is.
- I did not read or reconstruct the translator's or revise lane's self-reports
  (bias control); SOURCE.md/LIMITATIONS.md were audited as controller-assembled
  claims, none credited as proof.
- I did not review the other four language cells of this unit (out of scope); the
  controller's unit-level note in LIMITATIONS.md was verified where it concerns
  this cell's evidence base.
- I did not independently re-derive the Plutus V1 TxInfo field-7 layout from an
  external Plutus source; the claim is grounded in the pinned source's own
  semantics (`validator.imp:3` names `fields(tx_info)[7]` and iterates it as the
  signature list), which is sufficient for the recorded era-delta claim.
- I did not amend any campaign ledger, artifact, or companion (write law: my only
  writes are REVIEW.md and SHA256SUMS in this dossier).

## 5. Verdict

**ACCEPT.** The adjudicated refusal is verified correct: the artifact's
"script-address" record is accurate (CIP-19 type nibble 7 = script credential;
my own decode + three-repo empirical confirmation), so the round-1 REVISE's only
finding is vacated and does not carry. Scored afresh, all six rubric classes pass
with my own reproduced evidence: fidelity 17/17 structural checks with every gap
recorded; surface legality FC07-exact under PAS-17 shell 3; idiomaticity identical
to accepted precedents CU-032/CU-148/CU-231; honesty clean on every audited claim;
license/provenance complete and honest (`unknown` verbatim, user-ruling promotion
disclosed); parse evidence reproduced exactly (exit 0,
`name: ImperatorProofOfConceptContracts`). The artifact is recorded **accepted**
(a6_confirmed; parsed-clean — no pending-route posture needed). FINAL at this
round per L-5.
