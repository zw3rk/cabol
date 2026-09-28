# REVIEW — CU-116-muesliswap-on-chain-token-verification × karda (W3, round 1)

**Verdict: ACCEPT** — zero blocking findings in all six rubric classes. The artifact
stands **accepted-pending-route** (rubric §5 / plan A6): every locked-surface form it
uses is fixture/authority/style-guide-sanctioned, and the pre-lock route rejection is
reproduced byte-identically by this reviewer and logged in VERIFICATION.md.
**A6 determination: CONFIRMED.**

- Unit: CU-116-muesliswap-on-chain-token-verification (corpus row CC-0116,
  category Token verification registry, license unknown — carried per the recorded
  user-authorized promotion, `waves/W3-selection.md:38,44,94`)
- Language: karda
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.karda`
  (110 lines; sha256 `329fa6155be8ed4e20922fc155fe29dadf8c3eb6448ae9f8c183a97604e72543`
  — recomputed by me, matches the ask's recorded digest)
- Reviewer: model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction after the Kimi allowance was exhausted (fallback law:
  CLAUDE.md, packet §2; W3-r1 remainder); reviewer never the author; translator
  self-report not in the repo, never requested or reconstructed (bias control, plan
  §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited against reality;
  nothing in them was credited as proof.
- Review-date record: the dispatching ask pins the W3-r1 identity-block date to
  2026-09-27 (artifact/companion date); this reviewer's checks were executed in the
  session of 2026-09-28 (e.g. the `karda` route binary symlink is stamped Sep 28
  02:09). Both dates recorded; neither is misstated.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — object verified
  present (`git cat-file -t` → commit); W3 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes; verdict law ACCEPT | REVISE | REJECT; ≤2 revise rounds — this is
  round 1).
- Style authorities used: `sections/karda.md` (KRD-01..KRD-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.karda` (read in full), Phase 8
  authority `PHASE8-DESIGN-ACTIONS.html` §"Karda actions" (LD-K1/K2/K3, frozen
  extension list), FC canonical examples (FC07 read directly; the others via the
  style guide's citations), and prior-wave accepted karda precedent (CU-201 pilot
  read in full; CU-035 W3-r1 ACCEPT read in full).

## 1. Fidelity (blocking) — PASS

Source of record read in full: corpus
`repositories/MuesliSwapTeam/onchain-token-verification/2714c9955eff/onchain_token_verification/contracts/token_trust.py`
(48 lines), sha256 recomputed by me:
`cffda1c914fc000e259d15f2e2910aebe729268b51d77c6b8dd29d28f7ba1ecf` — matches the
expected pin in the ask, SOURCE.md:9, and the artifact header :6.

The source is one dual-purpose opshin validator: `validator(datum: Registration,
_r: NoRedeemer, ctx: ScriptContext)` (:15) dispatching on `ctx.purpose` (:16) —
Minting sets `own_addr = own_address(policy_id)`, `pid = policy_id` (:17-19);
Spending asserts the designated-signer gate, then derives `own_addr` from the spent
UTxO and `pid` from its payment credential (:20-25); anything else asserts False
"Wrong purpose" (:26-27). A shared per-output loop (:28) enforces: minted/existing
`b"trusted"` tokens (TOKENNAME :12) go to `own_addr` or are burned (:29-33); outputs
to `own_addr` carry a datum (:35-45, hash-resolved via `ctx.tx_info.data` :39-41);
and the successor registration's signer is in signatories **or** in
`ctx.tx_info.mint.keys()` (:46-48).

Dual-purpose handling follows the ask's law exactly: the expressible purpose
(spending) is rendered — its one expressible policy leg — and the minting leg is
recorded as the gap, not silenced. Per-leg audit:

- **Translated (exact):** the designated-signer gate :21-23 →
  `require["Designated signer is not present in signatories";(datum`signer) in tx`signatories];`
  (artifact :98). Message preserved verbatim; membership is the source's `in` over
  `tx_info.signatories`; `(datum`signer)` is the fixture's parenthesized
  bracketless-lookup-before-infix form (fixture :4, KRD-06/KRD-10).
- **Datum shape:** Registration (:5-9) → `RegistrationDatumV1.Registration`,
  constrType tag 0, three fields in source order subject/signer/metadata, only
  `signer` read (artifact :66-79). Source order verified against :7-9 — the field
  the policy reads (`signer`) is field 1 of 3 in both. Keeping all three fields (vs
  the pascard sibling's one-field narrowing) preserves source-shaped datum
  acceptance; the deviation between siblings is flagged by the lane itself in the
  karda uncertainties paragraph ("Flagged for controller per-unit reconciliation").
- **Recorded as dropped, each with source lines I verified exact** — artifact
  header :25-64 and LIMITATIONS karda bullets 1-8: minting arm :17-19 (KRD-15(2) —
  frozen extension list has no minting combinator; verified against authority lines
  1267-1270); own_addr/pid derivations :18/:24-25 with util.py:4-6
  (`policy_id_from_address` → `payment_credential.credential_hash`) and util.py:9-11
  (`own_address` → `Address(ScriptCredential(pid), NoStakingCredential())`) — I read
  util.py in full and both citations and their glosses are exact; output loop :28
  (KRD-15(5)); trusted-token-stays-home :32-33 with the burn comment :29-31
  (KRD-15(6)); TOKENNAME `b"trusted"` :12 recorded not instantiated (KRD-12,
  KRD-15(1)) — its only source use is :32 inside the dropped loop, so "its only
  uses are dropped legs" (artifact :62-64) is accurate; own-address datum inspection
  :35-45 incl. :39-41 and :44-45; successor gate :46-48 (no dyadic `or`, no mint
  view — KRD-15(6); the frozen sanctioned list in karda.md KRD-15 confirms neither
  exists).
- **Else arm :26-27 held structurally** (artifact :44-46): non-spending invocations
  never reach a spending entry. Same structural holding as the unit's pascard
  sibling and consistent campaign practice.
- **NoRedeemer :15** stated in the header (:43-44): the locked combinator passes
  only `[tx;datum]`, so no redeemer reaches the policy — true of the authority
  adapter (PHASE8 lines 916-927 touch only `ctx`/`scriptInfo`/`maybeDatum`).
- **Posture (KRD-17(a)) and net relation:** fail-closed signer guard ending `1b`;
  LIMITATIONS karda bullet 10 states "neither weaker nor stronger — weaker on the
  spending path (output-loop legs dropped), stronger on the minting path (nothing
  registered)". I verified both directions against the source: any artifact-accepted
  spend satisfies the source's signer gate but may fail the source's output loop
  (weaker); the source's minting arm can accept conforming mints while nothing is
  registered for minting here (stronger). Accurate and complete in direction.

**Non-blocking completeness observation (O-1):** the source's `_r: NoRedeemer`
(:15) is a typed constraint — a redeemer that does not decode as NoRedeemer
(Constr 0, no fields) rejects in the source — while the locked combinator ignores
the redeemer entirely, so the artifact accepts redeemers of any shape. This corner
carries no policy content (any spender can supply the canonical form at zero cost;
it distinguishes nothing), is directionally subsumed by the recorded "weaker on the
spending path", and the NoRedeemer fact itself is disclosed at artifact :43-44. The
CU-112 precedent recorded an analogous one-liner (LIMITATIONS "Source ignores the
redeemer; the artifact leaves it unconstrained"). Suggested (not required) one-line
LIMITATIONS addition for the controller; not a class-1 break because no
policy-bearing literal/branch/operator is missing and no recorded claim is false.

## 2. Surface legality (blocking) — PASS

The executable body (artifact :92-110) is fixture-identical, form by form:

- `imports:`PlutusV3`RegistrationDatumV1;` (:92) — fixture :2 shape; module naming
  follows the accepted `<Name>DatumV1` convention (VestingDatumV1 fixture,
  TokenTransferDatumV1 in W3-r1-accepted CU-035).
- `tokenTrustLogic:{[tx;datum] … 1b };` (:95-100) — fixture :3-7 lambda shape;
  lowerCamelCase (KRD-11); the one `require` carries a scalar Boolean and a distinct
  message, lambda ends `1b` (KRD-07).
- `(datum`signer) in tx`signatories` (:98) — fixture :4 exact form (KRD-06, KRD-10).
- `compiledValidator:PlutusV3.spendingValidator[RegistrationDatumV1.Registration;
  tokenTrustLogic];` (:104-107) — fixture :10-13 exact form; qualified datum-module
  reference (KRD-14).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:110) —
  fixture :16 verbatim (KRD-05).

No pre-lock layer mixing (KRD-01): I grepped the artifact for `%`, `plutus`,
`on Tag`, `ctx:`, `ScriptContext` and the dossier algebra tokens (`select`, `join`,
`align`, `lookup[`) — zero hits. I read `FC07-gift-simple/karda/port.karda:1-9`
directly to confirm the pre-lock layer it must not use (percent comments,
`plutus: v3`, `ctx: ScriptContext`, `s: Spending $ …`) — none present here. No W3
minting-shell composition issue arises: the artifact uses no pragma and no minting
form (KRD-15(2) respected by omission). No cross-language leakage (no CABOL verbs,
no PasCard route-register shell, no Prolog). The only datums touching the surface
are `tx`signatories` (sanctioned checked view) and `datum`signer` (module field).
`RegistrationDatumV1` module bytes are not in the repo — the campaign-consistent
open convention also carried by W3-r1-accepted CU-035 (`TokenTransferDatumV1`),
explicitly flagged in the karda uncertainties ("whether it can spell a Union field
at all is the module owner's gap to close"); integration-owned, not an artifact
defect (O-3 below).

## 3. Idiomaticity (quality) — PASS

Reads like the locked fixture applied to this source: comment → `imports:` → policy
lambda → combinator → export, with the guard-first style and `1b` tail. Naming
(`tokenTrustLogic`, `compiledValidator`) is fixture-idiomatic; the in-lambda comment
explaining the guard mirrors accepted CU-035. Two non-blocking notes:

- **(I-1)** Purpose header spells `purpose: spending/minting` (:8) without the
  parenthetical rendering note of the accepted CU-113 adabasic form
  ("spending/minting (dual-purpose; rendered as spending)"). The rendering choice is
  disclosed exhaustively in the same header block (:25-46), so this is a
  consistency nicety with sibling precedent, not a rubric violation.
- **(I-2)** The `require` message preserves the source's full assert string rather
  than a short token like the fixture's `"unauthorized"`. No rule requires
  shortening; keeping the source message is fidelity-positive. Recorded as
  deliberate, no change requested.

## 4. Honesty (blocking) — PASS

Every testable claim in the companions was audited; none failed:

- Hashes: artifact sha256 recomputed = ask's digest; source sha256 recomputed =
  expected pin = SOURCE.md:9 = artifact header :6.
- Every source line citation in the artifact header and LIMITATIONS karda section
  was checked against the 48-line source and is exact: :1, :5-9, :12, :15, :17-19,
  :20-25, :21-23, :24, :26-27, :28, :29-31, :32-33, :35-45, :39-41, :44-45, :46-48.
- util.py citations :4-6 and :9-11 with their semantic glosses — exact (file read in
  full). cip68 claim (CIP68Datum from the repo's cip68 module, token_trust.py:1) —
  exact (`cip68.py:12-13` defines `class CIP68Datum(PlutusData)`; token_trust.py:1
  star-imports it).
- KRD rule citations verified against `sections/karda.md` and the Phase 8 authority
  (frozen extension list lines 1267-1270; adapter behavior lines 916-927; checked
  views and membership lines 964-981).
- "W1-candidate" in SOURCE.md:5 is not an inconsistency: `waves/W3-selection.md:44`
  records CU-116 as a promoted `W1-candidate`, and line 94 carries the row with
  license "unknown (user-authorized 2026-09-23)".
- The karda LIMITATIONS honestly includes an uncertainties paragraph (no parser run
  — lane law; module bytes not shown; sibling datum-width reconciliation flag).
- No overstated fidelity: the section explicitly enumerates six dropped legs and
  states the mixed-direction net relation rather than claiming fail-closed
  (KRD-17's required net-relation sentence is present, bullet 10).

## 5. License/provenance (blocking) — PASS

Artifact header :1-12 carries all required fields, each verified: unit-id CU-116…
(:1), corpus-row CC-0116 (:2, matches ask), repo (:3), commit (:4, matches ask),
path (:5), source sha256 (:6, recomputed match), `license: unknown` (:7 — matches
the corpus row; the unknown-license promotion is user-authorized per
`waves/W3-selection.md:38,44,94`; not GPL/AGPL, so no recorded-decision hook is
missing), purpose (:8), base-commit (:9 — object exists in git), date 2026-09-27
(:10), lane `w3-cu-0116-karda` (:11 — unit-based per KRD-19(2), same spelling as
W3-r1-accepted CU-035), reviewer `queued` (:12 — correct: this artifact has not
been through an earlier review round, so queued-plus-reviewer-id would be wrong;
never self-accepted). SOURCE.md carries the same provenance block correctly for the
karda row (:37-39: path exists, purpose transcription "spending/minting" matches
artifact :8).

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md karda row (:30-35) records: command `dune exec karda -- check
<artifact>` (via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me, exactly as the ask prescribes (direct binary, repo root):
`_build/install/default/bin/karda check
examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.karda`
→ **exit 1**, stdout `karda syntax line 1, column 1-line 1, column 1: unexpected
character` — byte-identical to the logged diagnostic. Baseline reproduced: the same
command on `test/family/locked_fc01/family_vesting_claim.karda` → exit 1 with the
identical diagnostic, confirming the rejection is the pre-lock route rejecting the
locked surface itself (line 1 column 1 is the leading `/` comment character), not
any unsanctioned construct in this artifact. Fixture sha256 recomputed
`ad279f33…b6153` matches karda.md:5; Phase 8 authority sha256 recomputed
`454ed2ab…f9bf4` matches karda.md:8.

**A6: CONFIRMED** — (a) every locked-surface form used is sanctioned (fixture +
Phase 8 frozen extension list + KRD rules; §2 above), and (b) the parse failure is
reproduced by this reviewer and was already logged in VERIFICATION.md.

## Findings summary

Blocking findings: **none**. Non-blocking observations for the controller:

- **O-1 (honesty completeness nicety):** add a one-line LIMITATIONS note that the
  source's `NoRedeemer` (:15) constrains redeemer shape while the locked combinator
  ignores the redeemer (CU-112 precedent style). Direction already subsumed by the
  recorded net relation; no recorded claim is false.
- **O-2 (idiomaticity nicety):** consider the CU-113-style parenthetical purpose
  spelling on future dual-purpose headers; no change required here.
- **O-3 (integration-owned, disclosed):** `RegistrationDatumV1` module bytes are
  not in the repo (same open convention as accepted CU-035's
  `TokenTransferDatumV1`); the Union-typed `metadata` field spelling is flagged by
  the lane as the module owner's gap.
- **O-4 (controller companion nits, sibling-language rows — no effect on this
  verdict):** SOURCE.md:26 records the pascard "Purpose (header)" as "MuesliSwap
  on", a truncated extraction (that artifact's header is prose, no purpose field);
  VERIFICATION.md's cabol (:14) and cardalog (:42) diagnostic fields are
  character-truncated ("…/CU-1", "invalid c").

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` artifact → `329fa615…2543` (matches ask).
2. `shasum -a 256` corpus `token_trust.py` → `cffda1c9…a1ecf` (matches expected pin,
   SOURCE.md:9, artifact :6).
3. Read corpus source in full (48 lines).
4. Read artifact in full (110 lines).
5. `_build/install/default/bin/karda check <artifact>` from repo root → exit 1,
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
6. Same command on the locked fixture → exit 1, identical diagnostic (A6 baseline).
7. `shasum -a 256` fixture and Phase 8 authority → match karda.md records.
8. `grep` artifact for pre-lock/dossier syntax (`%`, `plutus`, `on Tag`, `ctx:`,
   `ScriptContext`, `select `/`join `/`align `/`lookup[`) → no hits.
9. Read corpus `util.py` in full; `cip68.py` CIP68Datum definition located.
10. Read `waves/W3-selection.md` CU-116 rows (:38, :44, :94, :106-107).
11. `git cat-file -t 2c2700dcc…` → commit (exists).
12. Precedent reads: CU-201 karda (pilot), CU-035 karda + its W3-r1 ACCEPT review,
    CU-112 LIMITATIONS redeemer line, FC07 karda pre-lock example; sibling SOURCE.md
    wave annotations (CU-035/048/050/020).
13. `grep -in purpose` on the unit's pascard artifact (O-4 evidence).

## Not checked (stated honestly)

- Sibling-language parse rows in VERIFICATION.md (cabol/pascard/adabasic/cardalog)
  were not reproduced — outside this karda dossier's scope; only the karda row was
  audited and re-run.
- SOURCE.md's wave-wide "120/120 provenance_ok" claim — no lane logs exist in the
  repo to test it; this unit's two hashes were verified independently instead.
- No corpus code was executed (forbidden); opshin decode-behavior statements
  (NoRedeemer shape, dataclass constructor order) are reasoned from the source text
  and standard opshin conventions, not run.
- `RegistrationDatumV1` module contents — no repo bytes exist to read (O-3).
- No dune build or make was run (per instructions); the route binary was used as
  found. The other seven FC karda examples were consulted through the style guide's
  citations rather than read in full — the operative idiomaticity authority for a
  locked-surface artifact is the fixture, which was read in full.
