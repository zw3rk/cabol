# Senior review — W3 round 1 — CU-116-muesliswap-on-chain-token-verification × adabasic

**VERDICT: ACCEPT** (recordable `accepted-pending-route` per rubric §5 / plan A5-A6 — the
pre-lock route rejects the locked surface; the rejection is the surface-baseline property,
reproduced below, and every form the artifact uses is authority-sanctioned)

**A6 confirmed: true** — (a) every locked-surface form the artifact uses is sanctioned by
the locked fixture / Phase 8 authority / style guide (§2 below); (b) the parse failure was
reproduced by this reviewer and matches the logged diagnostic exactly (§6 below).

**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28 direction after
the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2). Date 2026-09-27
recorded for the campaign; review performed 2026-09-28. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan T-21).
Reviewer is not the author lane. Reviewer never saw the translator self-report; SOURCE.md
and LIMITATIONS.md were audited as controller assemblies, none of their claims credited
as proof.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.abas`
  (70 lines; sha256 verified this session — §Checks)
- **Source of record:** MuesliSwapTeam/onchain-token-verification @
  `2714c9955eff7b6f08110949bbdf08b142bffeb7`,
  `onchain_token_verification/contracts/token_trust.py` (49 lines; read in full; sha256
  verified this session)
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authority: `…/sections/adabasic.md` (ABA-01…ABA-24), locked fixture
  `test/family/locked_fc01/family_vesting_claim.abas` (sha256 re-verified this session:
  `964b9604…` matches the guide's stated hash), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

## What the source is

`token_trust.py` (read in full): a dual-purpose opshin validator. It decodes a typed
`Registration` datum (`subject: Token`, `signer: PubKeyHash`, `metadata:
Union[CIP68Datum, Nothing]`, src:5-9) and dispatches on `ctx.purpose` (src:16): under
`Minting` it derives `own_addr = own_address(purpose.policy_id)` and `pid =
purpose.policy_id` (src:17-19); under `Spending` it first asserts
`datum.signer in ctx.tx_info.signatories` ("Designated signer is not present in
signatories", src:21-23), then takes `own_addr` from the spent UTxO's address and `pid =
policy_id_from_address(own_addr)` (src:24-25); any other purpose asserts "Wrong purpose"
(src:26-27). Both arms then scan every output (src:28): an output whose value carries a
positive quantity of the `TOKENNAME = b"trusted"` (src:12) token under `pid` must sit at
`own_addr` (src:32-33); an output at `own_addr` must carry a datum resolvable to a
`Registration` — inline, or by hash through `ctx.tx_info.data.get(hash, Nothing())`
(src:36-45) — whose `signer` is in `tx.signatories` **or** in `tx.mint.keys()`
(src:46-48). The redeemer is `NoRedeemer` (src:15); the datum's `subject`/`metadata`
fields are never read.

## Class 1 — Fidelity (blocking): PASS, no findings

Purpose: dual-purpose source rendered at its expressible purpose (spending) with the
minting arm recorded as a gap — the rubric's sanctioned treatment, honestly recorded:
header `purpose: spending/minting (dual-purpose; rendered as spending)` (`.abas:8`,
CU-113's accepted spelling form) + LIMITATIONS adabasic ¶1 ("the Minting arm … is
unrendered", ABA-20). Leg-by-leg trace:

| Source leg | Artifact / record | Verified |
|---|---|---|
| Typed Registration decode (src:5-9, 15) | `DIM Registration AS RegistrationDatum = Ctx.Datum` (`.abas:32`); LD-A3: missing/malformed datum rejects at the DIM | ✓ |
| Spending-arm signer assert (src:21-23) | `REQUIRE Registration.Signer IN Ctx.Signers` (`.abas:36`) — typed membership (ABA-15); `signer: PubKeyHash` vs `Ctx.Signers: LIST OF PaymentKeyHash` type-checks | ✓ |
| own_addr/pid derivation (src:18-19, 24-25) | Gap — LIMITATIONS ¶1/¶3 (ABA-08: no spent-UTxO address projection, no address→policy-id resolution) | ✓ recorded |
| "Wrong purpose" (src:26-27) | Gap — LIMITATIONS ¶2 (purpose pinned at the `SPENDING CONTEXT` entry) | ✓ recorded |
| Output loop (src:28) | Gap — LIMITATIONS ¶4 (ABA-13: no loop); fail-closed REJECT (`.abas:68`) | ✓ recorded |
| Trusted-token custody + `TOKENNAME = b"trusted"` (src:12, 29-33) | Gap — LIMITATIONS ¶5 (no value lookup, no address equality, no bytestring literal, ABA-16/FAM-2) | ✓ recorded |
| Output-datum requirement/resolution (src:36-45) | Gap — LIMITATIONS ¶6 (no output access, no datum discrimination, no hash-map lookup) | ✓ recorded |
| Signer-or-mint-keys disjunction (src:46-48) | Gap — LIMITATIONS ¶7 (OR unattested per ABA-20 table; no mint view) | ✓ recorded |
| `subject`/`metadata` never read by the source | "Faithfulness note (not a deviation)" LIMITATIONS ¶10 — matches src (only `signer` read, at src:22, 46) | ✓ accurate |
| `NoRedeemer` (src:15) | No redeemer reference — nothing policy-bearing; no locked access form needed | ✓ |

Posture (ABA-22): rung (a) for the expressible signer leg (`.abas:36`), rung (b)
fail-closed `REJECT "output token and registration policy cannot be verified on this
surface"` (`.abas:68`) for the unrenderable output scan, with the required net-relation
sentence — "net acceptance relation strictly stronger -- accepts nothing where the source
accepts compliant spends; must not be deployed in the source's place" (LIMITATIONS ¶9,
`.abas:63-67`) — and the fail-closed rationale spelled out (`.abas:56-61`). Verified
from the artifact's own structure: there is no `ACCEPT` statement, so the validator
accepts nothing. No silent simplification: every unrendered leg has a limitations entry.

Every source line-number citation in the artifact's comments was checked against the
source and is accurate: :5-9, :12, :17-19, :20-25, :26-27, :28, :32-33, :36-45, :46-48,
and the source's own burn comment read correctly at :29-31 (`.abas:19-31, 34-36, 40-54,
58-59`).

## Class 2 — Surface legality (blocking): PASS, no findings

Complete statement inventory of the artifact, each against its sanction:

- `CONTRACT FamilyMuesliSwapTokenTrust` (`.abas:13`) / `END CONTRACT` (`.abas:70`) —
  fixture:1,15; ABA-01.
- `TARGET PlutusV3` (`.abas:14`) — fixture:2; ABA-03; LD-A3 checked-meanings table
  ("TARGET PlutusV3 — Select the versioned V3 ABI…", extracted from the authority this
  session).
- `USES RegistrationDatumV1` (`.abas:15`) — fixture:3 pattern (`USES VestingDatumV1`,
  LD-A3: "Resolve one module and its exported types"). Disclosed as a campaign
  datum-module stand-in in LIMITATIONS ¶8 with the CU-105 precedent — verified: CU-105's
  accepted W2-r1 dossier (`reviews/w2-r1/CU-105-…-adabasic/REVIEW.md:3` VERDICT ACCEPT)
  accepted the identical `USES ListingDatumV1` stand-in with the same disclosure. The
  type name in the DIM follows the fixture's module-minus-V1 pattern
  (`VestingDatumV1`→`VestingDatum`; `RegistrationDatumV1`→`RegistrationDatum`).
- `VALIDATOR TokenTrust` + `    SPENDING CONTEXT Ctx` (`.abas:17-18`) — fixture:5-6;
  ABA-04.
- `    DIM Registration AS RegistrationDatum = Ctx.Datum` (`.abas:32`) — fixture:7
  form; ABA-07; LD-A3 "DIM … AS … = … is the general typed-local form".
- `    REQUIRE Registration.Signer IN Ctx.Signers` (`.abas:36`) — fixture:10 form;
  ABA-09/ABA-15; LD-A3: "IN is the ordinary typed membership operator".
- `    REJECT "output token and registration policy cannot be verified on this surface"`
  (`.abas:68`) — ABA-06; LD-A4's supplemental example sanctions `REJECT "refund is
  unavailable"` (extracted this session).
- Apostrophe comments throughout (`.abas:1-12, 19-66`) — LD-A3: "AdaBasic comments
  start with apostrophe or REM"; ABA-02/ABA-18.
- `END VALIDATOR` (`.abas:69`) — fixture:14; ABA-04.

Absent (confirmed by full read): no `WITH` nesting, no `MATCH`/`WHEN`, no loop forms, no
`MINTING CONTEXT` (the ABA-20 table pins purposes to `SPENDING CONTEXT`; the minting arm
is correctly a recorded gap, not an invented entry), no `CONST`/literal spellings, no
`TRANSACTION_*` builtins, no `*>`/Pascal/Prolog/C comments, no cross-language forms, no
FC04 mint-forms issue (the W3-specific `Context.Tx.MintsExactlyOne`/`AuthoritySpent`
composition hazard does not apply — the artifact contains no minting forms and no v3
pragma). Zero invented syntax; A3 clean.

## Class 3 — Idiomaticity (quality): PASS, no findings

- ABA-01/ABA-17: skeleton order and naming — `Family<Repo><Concept>` contract name,
  one-word PascalCase validator, `Ctx`, PascalCase local/field (`Registration`,
  `.Signer`), uppercase keywords; consistent with accepted siblings CU-105
  (`FamilyOpshinMarketplace`/`Marketplace`) and CU-113 (`FamilyOpshinWrappedToken`/`WrappedToken`).
- ABA-10: exactly one `REQUIRE` for the one expressible condition, with a rationale
  comment above it (`.abas:34-36`), in source policy order (the signer assert precedes
  the output scan in the source, src:21-23 before src:28).
- ABA-06/ABA-22: one quoted fail-closed `REJECT` with rationale comments; net-relation
  banner in the artifact body — the CU-017 ladder requirement (one message per
  inexpressible leg) is met in substance: both inexpressible output invariants live in
  the single unrenderable output loop on one terminal path, matching the accepted
  CU-113 single-REJECT shape.
- ABA-18: four-space indent, one statement per line, 0 tabs / 0 CRs (measured), blank
  lines grouping as in the fixture.
- Header-key spelling (lowercase `unit-id:` … `reviewer:`) and lane id
  (`w3-cu-0116-adabasic`) match the accepted campaign convention (CU-105 `.abas:1-12`,
  CU-113 `.abas:1-12`); the style guide itself marks the keys "campaign metadata
  convention, not language syntax" (ABA-02). No unrecorded deviation from precedent.

## Class 4 — Honesty (blocking): PASS, no findings

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; none
failed:

- Provenance: both sha256 claims (artifact header `:6` for the source, ask, SOURCE.md
  `:9`) verified by me this session (§Checks).
- SOURCE.md adabasic "Purpose (header): spending/minting (dual-purpose; rendered as
  spending)" — matches the artifact's actual header line 8 byte-for-byte in substance.
- "same disclosure as CU-105" (LIMITATIONS ¶8) — verified: CU-105 adabasic was ACCEPTed
  in W2-r1 carrying the identical stand-in disclosure.
- "mirrors CU-113's accepted form" (LIMITATIONS uncertainties) — verified: CU-113
  adabasic was ACCEPTed in W3-r1 (`reviews/w3-r1/CU-113-…-adabasic/REVIEW.md:3`) with
  the same dual-purpose header pattern.
- "This validator accepts nothing" (`.abas:63-65`, LIMITATIONS ¶9) — verified true from
  the artifact structure (no `ACCEPT`; the only terminal statements are the `REQUIRE`
  failure mode and the `REJECT`).
- "datum fields subject and metadata are carried in the schema shape but never read,
  matching the source" (LIMITATIONS ¶10) — verified: the source reads only `datum.signer`
  (src:22).
- "The note that an unresolvable datum hash defaults to Nothing() is read from source
  :39-41; that treating Nothing() as a Registration then fails is inferred from opshin
  typing, not executed" — accurate reading of src:39-41 (`ctx.tx_info.data.get(
  tx_out_attached.datum_hash, Nothing())`), and the inference is honestly flagged as an
  inference. Corpus code was never executed by this lane (nor by this reviewer).
- VERIFICATION.md adabasic entry (exit 1, state `parse-rejected-route-prelock`,
  diagnostic) — matches my own reproduction character-for-character (§6).
- No overstated fidelity anywhere: the record's dominant claim is that the entire output
  scan is inexpressible on this surface, which is true per the authority (ABA-08/ABA-13/
  ABA-20 tables; LD-A3's checked interface exposes only `Ctx.Signers`/`Ctx.ValidityStart`
  plus the datum). The banner explicitly refuses deployment standing (`.abas:66-67`).

## Class 5 — License/provenance (blocking): PASS, no findings

Header `.abas:1-12` carries all twelve checklist-A1 fields: unit id, corpus row CC-0116,
repo `MuesliSwapTeam/onchain-token-verification`, pin `2714c995…`, source path, source
sha256 (verified), license `unknown`, purpose, base commit `2c2700dcc…`, date 2026-09-27,
lane `w3-cu-0116-adabasic`, reviewer `queued`. `reviewer: queued` is correct — this is
the artifact's first review round. License `unknown` is the corpus row's honest value;
the W3 selection records the user-authorized 2026-09-23 promotion of this row
(`waves/W3-selection.md:38,44,94` — "unknown (user-authorized 2026-09-23)"), so no A8
GPL/AGPL hygiene issue arises and no license is fabricated. Row subject confirmed
(`W3-selection.md:94`: token trust/authority/mistrust registry mint+spend,
token_trust.py main — matches the reviewed source). SOURCE.md carries the same data
completely and matches the artifact.

## Class 6 — Parse evidence (blocking): PASS, no findings

VERIFICATION.md adabasic § records command (`dune exec adabasic -- parse <artifact>`,
executed via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. Reproduced by this reviewer with the
ask's exact command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Identical file:line:col, error id, and message to the logged diagnostic; the failing
form is `.abas:14` `TARGET PlutusV3`, the fixture's own locked spelling (fixture:2).
Control: the locked fixture itself fails the same way
(`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a
dotted target name`, EXIT=1) — the rejection is the pre-lock surface-baseline property
(style guide: "At the campaign base 2c2700dcc this route rejects the locked fixture"),
i.e. evidence for A6, not a defect.

## Non-blocking observations (recorded; no revise demanded)

1. The `REQUIRE` at `.abas:36` is outcome-redundant on this artifact (both its failure
   and the subsequent `REJECT` reject the transaction). The lane disclosed exactly this
   judgment call in LIMITATIONS uncertainties and I confirm its resolution: ABA-22's
   rung (a) default is to translate the expressible subset faithfully, and the signer
   leg IS expressible (typed PubKeyHash membership), so rendering it preserves the
   traceable source leg that a pure reject-all (CU-113 posture, where nothing was
   expressible) would have dropped. The comments state plainly that nothing is accepted
   (`.abas:63-65`). Keeping the REQUIRE is the more faithful choice; no change needed.
2. The single `REJECT` message names both output invariants ("output token and
   registration policy") rather than carrying one message per leg in the CU-017 ladder
   style. Justified: both inexpressible legs sit inside the one unrenderable output loop
   on a single terminal path (no redeemer dispatch in the source to split arms), and the
   accepted CU-113 single-REJECT shape is the on-point precedent. Non-blocking.
3. The source's assert message strings (e.g. "Designated signer is not present in
   signatories", src:22-23) are not carried into the artifact — correct per ABA-06
   (`REQUIRE` stays plain; only `REJECT` carries a message) and they are diagnostics,
   not policy-bearing literals, so no limitations entry is required. Noted for
   completeness because the unit's pascard section does record the analogous drop.
4. Lane-id ↔ coverage.jsonl cross-check not run (see below); convention verified
   against accepted siblings instead.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `590ecaabda1bee919d01debab4b13e0e83cb8b8de48ed276f5393515538a736d` (matches ask + header `:6` of the source it cites).
2. `shasum -a 256` corpus source → `cffda1c914fc000e259d15f2e2910aebe729268b51d77c6b8dd29d28f7ba1ecf` (matches ask + SOURCE.md `:9`).
3. Source read in full (49 lines); artifact read in full (70 lines); companions
   (SOURCE.md / LIMITATIONS.md / VERIFICATION.md) read in full.
4. Parse gate reproduced with the ask's exact command (output in §6; EXIT=1, diagnostic
   identical to VERIFICATION.md).
5. Locked-fixture control parse (EXIT=1, same E2101 at its own TARGET line 2:1).
6. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style
   guide evidence tier 1).
7. Phase 8 authority read at LD-A3/LD-A4/FAM-2 (PHASE8-DESIGN-ACTIONS.html; passages
   extracted via python3 re/html this session and quoted in §2): locked fixture
   verbatim, TARGET/USES/SPENDING CONTEXT/DIM/IN checked meanings, `REJECT "…"`
   supplemental, apostrophe comments, "never hashes a label", "never manufactures a
   branch".
8. Style guide `sections/adabasic.md` read in full; every rule citation in the artifact
   and LIMITATIONS (ABA-08, ABA-13, ABA-15, ABA-16, ABA-20, ABA-22(b)) cross-checked
   against it.
9. W3 selection row confirmed (`waves/W3-selection.md:94`; user-authorized unknown
   license at `:38,44,181`).
10. Precedent reads: CU-105 `.abas` full + its W2-r1 ACCEPT dossier header; CU-113
     `.abas` full + its W3-r1 ACCEPT dossier (format and precedent basis); CU-017
     `.abas` REJECT-ladder lines (48,57,63,65).
11. Whitespace/layout: tabs=0, CRs=0 (`grep -c` with literal `\t`/`\r`); key line
     numbers confirmed (`CONTRACT:13 TARGET:14 USES:15 VALIDATOR:17 DIM:32 REQUIRE:36
     REJECT:68 END VALIDATOR:69 END CONTRACT:70`, `wc -l` = 70).

## What I did NOT check

- Lane-id ↔ `coverage.jsonl` match: the campaign ledgers (coverage.jsonl, units.jsonl,
  campaign.lock.json, review-log.jsonl) are not present in the working tree (grep for
  CU-116 in `corpus-translation-2026-09-17/units.jsonl`/`campaign.lock.json` → files
  absent), so the ledger-side id could not be compared; convention established via
  accepted siblings (CU-105, CU-113) instead.
- Any route acceptance semantics beyond the parse gate (no build/run of the artifact —
  per instructions, and per the surface-baseline caveat not expected to pass; no dune
  build or make was run).
- The opshin compiler's typing/lowering of this source (the only codegen-sensitive
  claim, Nothing()-cast failure at src:38-43, is flagged in LIMITATIONS as inferred
  rather than executed — audited as an honest inference, not credited as proof).
- The other four language artifacts of this unit (out of scope for this review).
- `util.py` helpers (`own_address`, `resolve_spent_utxo`, `policy_id_from_address`):
  not read (outside the pinned source path); their semantics are recorded at face value
  from the use sites in LIMITATIONS, and no artifact claim turns on their internals —
  every leg that uses them is a recorded gap anyway.
