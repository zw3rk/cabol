# REVIEW — CU-062-payment-subscription × adabasic (W7 r1)

- **Verdict: ACCEPT** — recorded **accepted-pending-route** per the verdict law (a6_confirmed
  is true and the route rejects).
- **a6_confirmed: true.**
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), review date 2026-09-30. Campaign base
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.abas`
  (sha256 `eeab9307aabb3576d1e11e80e8d6d1641241ca5ab53e1833ccc05e6f0e45349b`, verified
  this session — matches the ask's pin).
- Source of record: `Anastasia-Labs/payment-subscription @ b3bbba982d20610189c58cdddd39ef6e3554ee47`,
  `validators/payment-multi-validator.ak` (sha256
  `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15`, verified this session
  — matches the corpus row) — **read in full (149 lines)**, plus full reads of every sibling
  module the artifact's provenance notes cite: `lib/payment-subscription/payment-multi-validator/validation.ak`
  (686 lines), `lib/payment-subscription/payment-multi-validator/utils.ak` (103 lines),
  `lib/payment-subscription/common/utils.ak` (18 lines), `lib/payment-subscription/common/types.ak`
  (124 lines).

## Verdict header line

`unit_id=CU-062-payment-subscription, language=adabasic, verdict=ACCEPT (accepted-pending-route), a6_confirmed=true`

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source's on-chain policy is the dual-purpose dispatcher `validator payment(service_policy_id,
account_policy_id)` (`payment-multi-validator.ak:13-149`): mint arm (:14-46) serving
`InitSubscripton` (:25-42 — the source's own spelling, `types.ak:57`, preserved and marked
sic in the records) and `TerminateSubscription` (:44); spend arm (:48-144) decoding the inline
datum (:54) and serving `Extend` (:65-82), `MerchantWithdraw` (:83-104), `Unsubscribe`
(:105-125), `SubscriberWithdraw` (:126-142); catch-all `else(_) { fail }` (:146-148). Every
policy-bearing element traces to an artifact arm, a provenance-banner census entry, or a
LIMITATIONS entry — I verified the citations line-by-line against my own full reads:

- **Mint arm** (not rendered — SPENDING-only surface, ABA-20): `validate_initial_subscription`
  (`validation.ak:96-211`) censused in the banner with its sub-legs — subscriber account user
  token (:130-139 — banner cites :134-139), service reference NFT (:141-146), own-script-address
  output (:148-149), initial-datum-vs-service checks (`utils.ak:4-42`: start at/after the upper
  bound estimate :17, end span `num_intervals * interval_length` :19, original end equal :20,
  one-per-interval installment fold :21-35 — all verified), payment-value exactness incl. the
  ada-alongside rule (:167-197 — verified, the `== 2`/`== 3` check-count arms at :191-197),
  mint-exactly-one (:199-200), active service (:205). `validate_terminate_subscription`
  (:214-220, burn exactly one — verified `Pair(tkn, -1)` at :218). Recorded as a capability
  gap, not a rewrite, with the honest non-deployability warning (`.abas:49-52`,
  LIMITATIONS adabasic bullet 1). Purpose preserved, never swapped (A9): header
  `purpose: spending/minting (dual-purpose; built as spending)` (`.abas:8`) — the exact header
  string of accepted W4 adabasic artifacts CU-142/CU-150 (verified by direct read this session).
- **Spend legs**: the four `CASE` labels (`.abas:143,151,159,167`) are exactly the four
  `SpendPayment` constructors (`types.ak:65-90` — verified). Each arm's comment censuses the
  leg it owes with line cites I verified in `validation.ak`: Extend (:223-312: own-ref equality
  :241, own script credential :242-243, service NFT :253-258, active :305, pinned output
  credential :270-271, extension datum `utils.ak:44-103` with input-sane :51, identity fields
  :66-74, end growth :64-65, fee floor :76-77, added installments :79-95 — all verified;
  Penalty rejects :310); MerchantWithdraw (:315-480: owner token via CIP-68 conversion
  `common/utils.ak:4-18` at :378-385, own-ref :337-339, payment token :341-342, service NFT
  :371-376, active :441, positive count :413, take/drop datum :415-423, maturity at lower
  bound :424-434, value-delta cap :435-436, Penalty-variant owner-token-plus-burn :451-478);
  Unsubscribe (:483-604: account user token :511-514, own-ref :516-522, payment token
  :524-525, service NFT :535-540, post-end/inactive burn fork :551-567, penalty-output regime
  :569-590, Penalty rejects :602); SubscriberWithdraw (:607-686: tokennames from either datum
  variant :619-645, own-ref :647-653, payment token :655-656, service NFT :658-671, inactive
  :673, burn :675-676). All verified accurate.
- **Catch-all** `else(_) { fail }` → SPENDING boundary rejects non-spending execution (LD-A3)
  — banner `.abas:118-120`.
- **Parameters** (:13) do not relocate (no decoded datum position — no DIM exists; no
  constant-literal spelling per ABA-16/FAM-2 open decision; every consumer inexpressible) —
  banner `.abas:112-116`, LIMITATIONS bullet 8. Matches ABA-24(3)'s instruction ("where datum
  relocation would change the policy, record the gap") and the accepted CU-150 precedent.
- **No signer gate added because the source has none** — I verified by full reads of the
  dispatcher, `validation.ak`, and `utils.ak`: no `signers`/`extra_signatories` access anywhere.
  Banner `.abas:121-122`, LIMITATIONS bullet 10.
- **Time fences** (upper bound consumed at `validation.ak:150` via `tx_time_upperbound`
  defined :24-27; lower bounds :424, :551) recorded as gaps (`.abas:122-125`, LIMITATIONS
  bullet 9). No fabricated time gate in the artifact — verified: no `Ctx.ValidityStart` use.
- **Net acceptance relation** stated with correct direction — strictly stronger: accepts
  nothing (`.abas:127-134`, LIMITATIONS bullet 11). Verified: all five arms `REJECT`
  unconditionally. ABA-22 rung (b), the exact CU-017/CU-142/CU-150 accepted ladder, one
  distinct message per leg (`.abas:150,158,166,174,179`).

No silent simplification found: nothing on-chain in the source is dropped without a recorded
entry. The dual-purpose clause of the rubric is satisfied on its recording (judged, not
assumed): the minting half is disclosed in header, banner (with the full sub-leg census
above), and LIMITATIONS.

### 2. Surface legality (blocking) — PASS

Complete form inventory of the artifact against the authorities (fixture read and sha256-verified
`964b9604…`; Phase 8 authority LD-A3/LD-A4/FAM-2 read this session; style guide ABA-01..24):

- `CONTRACT FamilyPaymentSubscription` (`.abas:136`) — fixture :1 shape; ABA-01/ABA-17.
- `TARGET PlutusV3` (`.abas:137`) — the locked spelling (fixture :2; LD-A3 table: "TARGET
  PlutusV3 — Select the versioned V3 ABI"). This is the token the pre-lock route rejects
  (see class 6) — evidence, not a defect.
- No `USES`, no `DIM` — legal: ABA-01's skeleton marks `USES`* optional; ABA-03's DON'T is
  "importing a module no schema provides"; no schema module resolves for
  `PaymentValidatorDatum` at this base (corroborated: the identical no-USES/no-DIM posture
  and justification in accepted CU-142/CU-150; `USES` appears nowhere in `src/adabasic/`'s
  route — the locked surface is the forward design). Fabricating a stand-in module or an
  in-file type (pre-lock, ABA-20 row 5) would be the violation; the artifact does neither.
- `VALIDATOR Payment` + `SPENDING CONTEXT Ctx` (`.abas:139-140`) — fixture :5-6; LD-A3
  (SPENDING is the only sanctioned purpose; the name has no ABI effect).
- `SELECT CASE REDEEMER` / `CASE <Label>` / `CASE ELSE` / `END SELECT` (`.abas:142-180`) —
  the LD-A4 supplemental example verbatim in shape; bare labels only (ABA-20 row 2: selection
  sanctioned, payload access unattested — the artifact uses none).
- `REJECT "…"` with quoted messages (`.abas:150,158,166,174,179`) — ABA-06; LD-A4
  (`REJECT "refund is unavailable"`).
- Apostrophe comments only (`.abas:1-134` passim) — ABA-02/ABA-18; no `*>`, no `REM` misuse,
  no `{…}`, no `//`.
- `END VALIDATOR` / `END CONTRACT` (`.abas:181-182`) — fixture :14-15.
- No invented syntax, no cross-language leakage, no pseudo-imports, no embedded UPLC, no
  `WITH`/`MATCH`/`WHEN`, no builtins, no loops, no `CONST` literals (A7 clean — verified by
  full artifact read).

Route behavior was not used as the legality test (per the W7 instruction): the artifact
exits nonzero because it speaks the locked surface, reproduced below.

### 3. Idiomaticity (quality) — PASS

- Naming: `FamilyPaymentSubscription` fits `Family<Unit><Phrase>` (ABA-17; FC canonical
  survey this session: `FamilyAlwaysAccept`, `FamilyVestingClaim`, …). Validator name
  `Payment` is the source validator's own name — the campaign's source-faithful role-name
  convention (CU-142 `Game`, CU-017 `Escrow`).
- Layout: 4/8/12-space levels, one statement per line, per-arm policy-census comments —
  matches the accepted CU-017/CU-052/CU-113/CU-142/CU-150 layout exactly (verified by
  direct reads this session).
- The fail-closed `SELECT CASE` ladder with one distinct `REJECT` message per inexpressible
  leg plus `CASE ELSE "unsupported redeemer"` is the ABA-22 DO shape (CU-017). The `CASE
  ELSE` arm is disclosed as unreachable-in-source (total `when` over `SpendPayment`,
  `types.ak:65-90` — verified total: exactly the four rendered constructors) and kept for
  explicit totality (LD-A4/ABA-12) — the identical disclosed deviation in accepted CU-052
  (`.abas:117-120` of that artifact, same wording pattern) and CU-017.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that falls in this
cell's scope was tested; none failed:

- Hash claims: both sha256 values reproduced this session (commands in checks-run).
- The lane's uncertainty paragraph (LIMITATIONS adabasic :59) states the parse route was NOT
  run by the lane (forbidden to lanes) and that verification is controller-owned — honest
  process disclosure; the controller-owned VERIFICATION.md entry was then reproduced
  byte-identically by me (class 6).
- License disclosure (LIMITATIONS adabasic :59): ".corpus-provenance.json has license_files:
  [] … while the repo's own aiken.toml declares license = 'Apache-2.0' (corroborating, not
  the basis)" — all three facts verified by my own reads (`.corpus-provenance.json`
  `license_files: []`; `aiken.toml:5 license = "Apache-2.0"`; `W7-makeup-selection.md:44`
  "promoted 2026-09-23"; `units.jsonl` CC-0062 reason field records the same promotion).
  Per the W7 instruction I judge the disclosure, not the settled license question: the
  disclosure is accurate and complete, and never claims corpus verification.
- Date honesty: "date 2026-09-30 taken from the ask (today is 2026-10-02)" — the file mtimes
  are 2026-10-02 while the header date is 2026-09-30, and the record says exactly that.
- "InitSubscripton … the source's own spelling" — verified sic at `types.ak:57`.
- Net-relation sentence present and correct in direction (ABA-22 wording law).
- No overstated fidelity (the artifact nowhere claims to accept anything), no missing
  limitation found against my full source reads, no fabricated verification data.
- Controller-assembled claims ("5/5 provenance_ok", SOURCE.md:16) are not credited as proof
  per the bias-control law; my own hash checks stand in for this cell.

One citation-precision note (non-blocking, recorded for the registry): the banner's time-fence
sentence (`.abas:123`) cites the upper bound as bare `:150` while the dispatcher file has 149
lines; the precise citation `validation.ak:150` (the actual upper-bound consumption,
verified) is correctly spelled in LIMITATIONS.md:54. The fact recorded is accurate and fully
traceable via the companion record; no policy content is affected.

### 5. License/provenance (blocking) — PASS

Header (`.abas:1-12`) carries the full 12-key block — row id (CC-0062), repo, pin, path,
source sha256, license (Apache-2.0), base commit (`2c2700dcc…`), date (2026-09-30), lane
(`w7-cu-0062-adabasic`), reviewer — every value verified against the corpus row, the pinned
tree, and the campaign ledgers (read-only). Lowercase key spelling and key order match every
accepted post-pilot adabasic artifact (CU-017/052/113/142/150 verified this session).
`reviewer: queued (a senior review is pending; you never self-accept)` is the correct
round-1 value — the queued-plus-reviewer-id form belongs only on artifacts already through
an earlier round — and matches the accepted CU-142/CU-150 r1 form verbatim. Lane id is
unit-based (ABA-24(2) substance). License hygiene: Apache-2.0 with the user-ruling promotion
disclosed (class 4); no copyleft exposure.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section, :30-33) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. Reproduced this session, exact command
from the repo root:

```
$ _build/install/default/bin/adabasic parse \
    /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.abas
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.abas:137:1: [ABAS-E2101] TARGET requires a dotted target name
exit: 1
```

Byte-identical to the recorded diagnostic (including the `.abas:137:1` span — line 137 is
`TARGET PlutusV3`). Control experiment: the locked fixture itself through the same route →
`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, exit 1 — the pre-lock route rejects the normative fixture at its own
TARGET line, proving the artifact's rejection is the route, not the artifact. Root cause
confirmed in the route source: `src/adabasic/syntax_parser.ml:1008-1025` (`parse_target_line`
accepts only the four-token dotted form; three-token `TARGET PlutusV3` errors at :1022);
`ABAS-E2101` is the route's malformed code (`src/adabasic/syntax_expression_parser.ml:6`).

**A6 determination: confirmed.** (a) Every locked-surface form the artifact uses is
authority-sanctioned (class 2 inventory). (b) The parse failure is reproduced and logged
(above; VERIFICATION.md). The artifact is `accepted-pending-route`; per the rubric's A6
caveat it must not be weakened to satisfy the pre-lock route.

## Findings

1. **[non-blocking, citation precision]** Banner time-fence cite `.abas:123` reads "upper
   bound :150" without the `validation.ak` prefix, and the dispatcher file (`payment-multi-validator.ak`)
   has only 149 lines, so a dispatcher-scoped reading of ":150" is unresolvable. The intended
   and correct referent — `validation.ak:150`, `let current_time_estimate =
   tx_time_upperbound(validity_range)` — is precisely cited in LIMITATIONS.md:54 and verified
   this session. Substance accurate; no revision demanded.
2. **[non-blocking, controller reconciliation item per the W7 instruction]** Unit-level
   subject divergence: cabol renders the minting entry (SOURCE.md:21), adabasic and pascard
   the spend arm (SOURCE.md:27,33), karda/cardalog dual-ordered purpose fields. Each lane's
   choice is individually disclosed; per the W7 review law this is a reconciliation item for
   the controller (ABA-23/PAS-20), not a per-cell defect. This cell's own subject (spend arm
   of the row's pinned source) is the row's source of record translated to its only
   expressible purpose with the other half recorded — the rubric's sanctioned dual-purpose
   treatment.

No blocking findings in any of the six classes.

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256` artifact + source → `eeab9307…` / `af07f756…`, both matching the ask/corpus
   record.
2. Full read: `validators/payment-multi-validator.ak` (149 lines) — every dispatcher citation
   in header/banner verified (:13, :14-46, :25-42, :44, :48-144, :54, :65-82, :83-104,
   :105-125, :126-142, :146-148).
3. Full read: `lib/.../payment-multi-validator/validation.ak` (686 lines) — every citation
   verified (:22, :24-32, :96-211, :130-149, :150, :167-211, :214-220, :223-312, :315-480,
   :483-604, :607-686 and all sub-leg lines listed in class 1).
4. Full read: `lib/.../payment-multi-validator/utils.ak` (103 lines) — :4-42 and :44-103 with
   all sub-facts.
5. Full read: `lib/.../common/utils.ak` (18 lines) — :4-18.
6. Full read: `lib/.../common/types.ak` (124 lines) — :32-35, :37-44, :46-49, :51-54, :56-63
   (InitSubscripton sic :57), :65-90 (four constructors = four CASE labels), :94-104.
7. Signer-absence verification across dispatcher + validation.ak + utils.ak: no signer access
   anywhere — supports the artifact's "no signer gate added" claim.
8. Parse gate reproduction (exact command above): exit 1, diagnostic byte-identical to
   VERIFICATION.md.
9. Control: `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
   → exit 1, `:2:1: [ABAS-E2101]` — route rejects the normative fixture too.
10. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` matches
    the style-guide pin.
11. Phase 8 authority read (`PHASE8-DESIGN-ACTIONS.html`): LD-A3 boundary table, LD-A4
    supplemental `SELECT CASE`/`REJECT "…"`/`CASE ELSE` example, FAM-2 identity/constant rule.
12. Route-source confirmation: `src/adabasic/syntax_parser.ml:1008-1025`,
    `src/adabasic/syntax_expression_parser.ml:6`.
13. License disclosure verification: `.corpus-provenance.json` (`license_files: []`),
    `aiken.toml:5`, `waves/W7-makeup-selection.md:44`, `corpus-idiomatic/.../units.jsonl`
    CC-0062 row (read-only).
14. Precedent verification via `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
    (read-only): CU-017 adabasic pilot-r2 ACCEPT, CU-052/CU-113 w3-r1 ACCEPT, CU-142/CU-150
    w4-r1 ACCEPT, all `a6_confirmed: true`; convention match confirmed by direct artifact
    reads (headers, purpose strings, reviewer lines, layout, CASE ELSE wording).
15. `git log --oneline -2 -- <artifact>` → committed in `0851e64b7` (W7 campaign commit);
    `git status` clean for the unit directory.
16. FC canonical naming survey (`examples/family/contracts/FC0*/adabasic/*.abas` CONTRACT/
    VALIDATOR lines).

## What I did NOT check

- The unit's four sibling-language artifacts (cabol/pascard/karda/cardalog) cell-internal
  content — separate cells with their own reviewers; I read only SOURCE.md/LIMITATIONS.md
  disclosures for the reconciliation note (finding 2).
- No rebuild at the campaign base commit (forbidden by the ask); the parse gate ran the
  existing `_build/install/default/bin/adabasic` (symlink to a Sep-29 build). The reproduced
  diagnostic is byte-identical to the recorded one, so no staleness evidence exists; the
  executable's provenance is nonetheless HEAD-built, not base-pinned.
- The controller's process claims in SOURCE.md (:15-16, "5/5 provenance_ok") are not
  independently testable from this cell and were not credited as proof (bias-control law).
- Whether any schema module for `PaymentValidatorDatum` exists outside the locked universe:
  taken as established by ABA-20's table, the accepted CU-142/CU-150 precedent making the
  identical claim for their datums, and `USES` appearing nowhere in the route source — no
  positive registry exists to enumerate at this base.
- `coverage.jsonl`, `STATUS.md`, `campaign.lock.json`, `catalogue-map.jsonl` were not read
  and not modified (no-write law); `units.jsonl` and `review-log.jsonl` were read read-only
  for license and precedent verification.
- The corpus catalogue's own category string was cross-checked only via the units.jsonl row
  ("Subscription / recurring payment"), which agrees with the ask's row statement.

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max —
review provider per the user's 2026-09-28 fourth substitution direction after the Kimi
allowance was exhausted (CLAUDE.md); date 2026-09-30; W7 review round 1 (campaign plan T-21);
campaign base `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Reviewer is not the author lane;
this dossier is my only write inside the repository.
