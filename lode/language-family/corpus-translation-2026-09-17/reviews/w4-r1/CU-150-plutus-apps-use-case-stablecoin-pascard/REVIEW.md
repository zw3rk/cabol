# REVIEW (W4 round 1) — CU-150-plutus-apps-use-case-stablecoin x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero findings in
all six rubric classes. The artifact is a route-register PAS-17 shell-2 translation
(`program / params Context / purpose spending / type BankState record / type SCAction
enum / begin`) of the plutus-apps Stablecoin bank: the dual-purpose source (spending
state-machine validator + forwarding minting policy, corpus row CC-0150 "Script
purpose: Minting + spending") is rendered as its transition-policy half in the
spending validator with the forwarding-mint half disclosed as adding no policy of its
own, both SCAction branches as documented fail-open bare accepts (PAS-19(c), the
accepted CU-084 precedent and the same-round CU-010 shape), redeemer constructor order
preserved (PAS-18), and the net acceptance relation (strictly weaker, updated for the
controller fix) stated accurately. The mechanical gate reproduces exactly: exit 0,
first diagnostic line `name: PlutusAppsUseCaseStablecoin`, matching VERIFICATION.md.
The artifact parses clean because shell 2 is a route-register shell (no era clause) —
A3 was judged by the evidence registers, not by route acceptance; this is a plain
accept, not accepted-pending-route.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.pascard`
- Artifact sha256: `426415f5ba6947b6893178f701847432853c3b16d6dc1ca70c23aca77e199c32` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0150 — re-verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout: "plutus-apps use case — Stablecoin", Canonical use case "Stablecoin", Category "DeFi / stablecoin", Script purpose **"Minting + spending"** (the dual-purpose reading the header's compound `purpose: spending/minting` field records)
- Corpus source of record: `…/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs`, sha256 `3569f4eb7b4d023dba310f7cf44bd61fca82522f274b9d87ce0d89f89481273c` — re-verified this session with `shasum -a 256`, matches the header/SOURCE.md pin; **read in full (445 lines)**
- License: Apache-2.0 — verified this session at the pinned repo (`…/dbafa0ffdc1b/LICENSE` line 1 "Apache License", line 3 "Version 2.0")
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; `git log --oneline 2c2700dcc..HEAD -- src/pascard` is empty (ran this session) — the working-tree pascard parser is the baseline parser, so my parse run exercises the base-commit grammar

## Reviewer identity

Model `GLM-5.3` (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution after the Kimi
allowance was exhausted (CLAUDE.md); date 2026-09-28; W4 review round 1 (campaign plan
T-21). Reviewer is not the author lane; the translator's self-report was never seen or
requested (bias control, plan §9). SOURCE.md / LIMITATIONS.md / VERIFICATION.md were
treated as controller-assembled claims and audited against reality; none were credited
as proof.

## Controller r1 gate-fix audit (disclosed in the ask — verified, not trusted)

The ask discloses that the controller removed six invented bare
`require Datum.x >= 0` requirement statements (the three checkValidState nonneg legs
spelled twice, once per branch). I audited the final bytes and the mechanical claim:

1. **The removed form is genuinely unsanctioned and mechanically rejected.** I read the
   route's requirement grammar at `src/pascard/surface_bridge.ml:185-292`
   (`v2_context_requirement` accepts exactly: `tx.signedby`, `validity.startsatorafter`,
   `validity.startsafter`, `tx.valuepaidtoatleast`, `redeemer.message`,
   `redeemer.sha256`, `tx.authorityspent`, `tx.mintsexactlyone`; `v2_requirement`
   additionally the full `countunique … >= threshold` form; anything else falls through
   to `[PASC-P5-E010] unknown v2 requirement`). This matches the closed verb set listed
   in the artifact header (:48-51) and LIMITATIONS pascard (:25) verbatim. `Datum.<field>`
   appears in the grammar only as an operand atom (`S.Datum_field_ref`,
   surface_bridge.ml:160-172) — "Datum.field rides them only as an operand" is
   literally true of the parser.
2. **Live reproduction on the cited precedent.** CU-012's on-disk pascard still carries
   `require Datum.totalSum >= Datum.goal;` at its line 123; I ran
   `_build/install/default/bin/pascard parse <CU-012.pascard>` this session:
   `123:13: error: [PASC-P5-E010] unknown v2 requirement "Datum"`, exit 1 — the exact
   error class CU-150's LIMITATIONS (:25) quotes for its own first revision
   (`130:13 [PASC-P5-E010] unknown v2 requirement "Datum"`; the pre-fix bytes are gone,
   so the line number is controller-claimed, but the code/message/position-class are
   reproduced exactly).
3. **Policy effect of the normalization.** The removed guards were spelled over the
   CONSUMED state datum; the source checks nonneg on the NEW state
   (`step` :313 → `isValidState` :329-330 → `checkValidState` :336-338). On any
   source-valid chain every recorded state is nonneg (enforced at each step from
   `initialState` 0), so the guards rejected no source-valid traffic — the LIMITATIONS
   uncertainty 2 says the same, and I checked it against the source myself. Removing
   them leaves the CU-010/CU-084-convention bare accept; the net relation was updated
   to "strictly weaker", which is now accurate (with the guards it would have been
   spuriously "neither"). The dropped legs remain recorded as fail-open gaps in both
   the artifact header (:44-60) and LIMITATIONS (:25-27) — nothing was silenced.
4. **Nothing introduced or masked by the edit.** The final artifact contains zero
   `require` statements (grep-verified) and parses clean; the disclosure trail exists
   in three places (artifact header "W4 r1 correction" :54-60; LIMITATIONS :25-26;
   VERIFICATION.md pascard controller-fix note). I found no form in the final bytes
   that post-dates or contradicts the lane's recorded policy.

## Class 1 — Fidelity (blocking): PASS

Source policy inventory (Stablecoin.hs, read in full this session) against the
artifact and the pascard section of LIMITATIONS.md — every line citation below was
checked against the source file:

| Source element (Stablecoin.hs lines) | Disposition | Evidence |
|---|---|---|
| Dual on-chain components: spending state-machine validator (`typedValidator` :367-372 over `stablecoinStateMachine` :361-365) + forwarding minting policy (`bsMintingPolicyScript = V2.forwardingMintingPolicyHash` :149, :161) | spending transition policy rendered; forwarding-mint half disclosed as adding no policy of its own (true: the forwarder delegates to the validator) — judged per the recording, not the gap | artifact :122 purpose field; LIMITATIONS pascard :30; A9 |
| `SCAction` constructor order MintStablecoin/MintReserveCoin (:246-249), carried via `Input.inpSCAction` (:263-268) | **preserved** — `type SCAction = (MintStablecoin, MintReserveCoin);` binds Constr 0/1 in source order, exhaustive 2-branch case, no constructor dropped or reordered | artifact :138, :140-147; PAS-18 |
| `Input` wrapper + both payload channels (mint amount; oracle `SignedMessage (Observation ConversionRate)` with rate and obsTime) | dropped — no redeemer-payload form (PAS-13); the header states where the Constr 0/1 tags live in the source ("via Input's SCAction payload") and the net relation is computed explicitly "on the artifact's redeemer ABI"; policy-immaterial since both branches accept | artifact :33-38, :103-111; LIMITATIONS pascard :28 |
| Oracle leg `verifySignedMessageConstraints scOracle inpConversionRate` (:290, :312) | dropped fail-open, symmetric — no signed-message form (only tx-level `SignedBy`); `scOracle` parameter has no form (PAS-21(3)) and no datum field; datum relocation rejected as a different policy | LIMITATIONS pascard :27 gap (1) |
| Mint leg `Constraints.mustMintCurrency mph <token> (±qty)` (:298, :304) | dropped — no quantity form (`MintsExactlyOne()` declined as a fabricated quantity-1 condition — I verified CU-137's recorded decline of its mint leg in CU-137's LIMITATIONS :24), no token-identity form (PAS-11, PAS-15(12)) | LIMITATIONS pascard :27 gap (2) |
| Time fence `mustValidateInTimeRange (Interval.from obsTime)` (:305) | dropped — obsTime rides the signed message, no operand channel; header correctly records the source's INCLUSIVE lower bound (an `Interval.from` is a closed lower bound), so no strictness was silently flipped | LIMITATIONS pascard :27 gap (3) |
| Post-state validity `checkValidState` (:332-349): nonneg legs :336-338, liabilities≥0 :339, equity≥0 :340, min/max reserve band :342-348 via `minReserve`/`maxReserve` :210-225 | dropped — binds the NEW state (unreachable, PAS-12) and needs Rational arithmetic (`convert` :167-169, `R.recip` :231, min, round — PAS-15(11)) over Rational parameters (:196-198, PAS-21(3)); the three nonneg legs carry the full controller-fix disclosure | LIMITATIONS pascard :25, :27 gap (4) |
| Pricing/fee layer `stablecoinNominalPrice` :237-243, `reservecoinNominalPrice` :229-232, `calcFees` :252-260, reserve updates :297/:303 | dropped — rational arithmetic throughout | LIMITATIONS pascard :27 gap (5) |
| State updates `bsStablecoins + sc'` :296, `bsReservecoins + rc` :302 | subsumed by the new-state unreachability (PAS-12) and the net-relation sentence "into any post-state, including states the source could never have produced (unbacked issuance and redemption pass)" — recorded at family granularity rather than per-line; see non-blocking note 1 | LIMITATIONS pascard :32 |
| State-machine frame `initialState` :155-162, `isFinal _ = False` :361-365, machine client :374-380 | dropped — no terminal-state or input-accessor form | LIMITATIONS pascard :27 gap (6) |
| Off-chain half `contract` :401-409, `checkTransition` :411-429, schema/error :382-399 | not translated — wallet/PAB host effects (PAS-15(14)) | LIMITATIONS pascard :31 |
| No signatory / payment-output / message-independent deadline constraint in the source | none added — verified against the full source read; the artifact adds no `require` at all and fabricates no literal (no const section, no hashes, no integers) | artifact :139-148 (A7) |
| `BankState` field order/arity :144-150 | **preserved as ABI** — reserves/stablecoins/reservecoins as Integer (BC/SC/RC newtypes carry no policy; Integer is an evidenced field type, PAS-04), `mintingPolicyScript` as PaymentKeyHash per the CU-012 `donationPolicyId` nominal byte-hash coarsening (CU-012's artifact and LIMITATIONS cardalog cell :78 verified this session); never dereferenced | artifact :132-137; LIMITATIONS pascard :29 |

Net acceptance relation: LIMITATIONS pascard :32 states **strictly weaker**, "acceptance
is redeemer-label-shaped only", enumerating exactly what additionally passes (no oracle
rate, arbitrary/zero quantities of either name, any validity interval, any post-state
including unbacked issuance/redemption) and "rejects nothing the source accepts" —
checked against the source: every source-accepted input is `Input` Constr 0, which
lands in the accept-only dispatch. Accurate.

## Class 2 — Surface legality (blocking): PASS

Every form in the final bytes measured against the two registers + Phase 8 authority +
style guide (the artifact parses clean, which per the ask is NOT the legality test):

- `(** … *)` provenance header — PAS-02 (FC05/FC06 form), all A1 fields present.
- `program PlutusAppsUseCaseStablecoin;` / `params Context` / `purpose spending` /
  `type` declarations / `begin … end.` — **shell 2** per PAS-17(2), clause order exact;
  accepted precedents CU-019 (verified this session: `program`/`params Context`/
  `purpose spending`/`const`/`begin`), CU-117 and CU-137 (both verified this session,
  shell 2), CU-012 (shell 2, its own record).
- `type BankState record … end;` with field types `Integer` and `PaymentKeyHash` only —
  PAS-04 (evidenced field types exactly); multi-field layout identical to FC01
  `claim.pascard:3-6` and CU-012/CU-117 shapes.
- `type SCAction = (MintStablecoin, MintReserveCoin);` — PAS-04 action enum (FC05:13,
  FC06:14).
- `case Context.Redeemer of` with bare constructor labels, `begin … end` per branch,
  non-final branch `end;`, final branch bare `end`, case bare `end`, program `end.` —
  PAS-06, byte-shape identical to `FC05 …/vault.pascard:15-26` (read this session).
- Bare `accept` per branch — PAS-07/PAS-19(c); the accepted CU-084 precedent and the
  CU-005 dead-branch `Withdraw: begin accept end` form.
- No era clause, no `uses`, no typed params, no `var`/`as` locked-register forms, no
  `require`, no `reject`, no mint forms (so the FC04 v3-pragma-plus-mint-forms hazard
  named in the ask cannot arise), no cross-language leakage, no fabricated literals
  (grep-verified: zero `require`, zero hex strings, zero numerals in the body).

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical family for this source class: the same-round CU-010
pascard artifact (dual-purpose Scalus AMM → spending leg, record+enum typing the wire
ABI, all branches bare accept) and the accepted CU-012/CU-117 shell-2 shapes.
PascalCase program name derived from the unit slug (PAS-14), lowercase record fields
(`reserves`, `stablecoins`, `reservecoins`; `mintingPolicyScript` follows CU-012's
accepted `donationPolicyId` camelCase), enum constructors in source declaration order
(PAS-18), compound `purpose: spending/minting` header field per the accepted
CU-020/CU-037/CU-061 precedent recorded in CU-010's own LIMITATIONS. No
non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md was audited; none
overstates fidelity, none hides a limitation, no fake verification data:

- Source sha256 pin — re-verified (`shasum -a 256`, matches).
- Parse-gate record (exit 0, parsed-clean, first diagnostic
  `name: PlutusAppsUseCaseStablecoin`) — **reproduced exactly this session** (command
  and output below).
- "The requirement verbs are a closed set (…)" — verified against
  `src/pascard/surface_bridge.ml:185-292`.
- "Datum.field is evidenced only as an operand inside them (accepted CU-050)" —
  verified: CU-050's pascard :109-110 uses `Datum.owner`/`Datum.for_how_long` only
  inside `SignedBy`/`StartsAtOrAfter`; the grammar agrees (surface_bridge.ml:160-172).
- "CU-012's own record notes its parse gate was never lane-run" — verified: CU-012's
  LIMITATIONS pascard cell :20 "Parse gate not run — controller-owned per ask", and its
  uncertainty :22 records that W2 r1 sanctioned the composition "at review level"; the
  live gate now rejects that form (reproduced above). CU-150's account of this is
  accurate and its disposition is properly deferred to the controller.
- "the CU-137/CU-095 decline" of `MintsExactlyOne` — CU-137's LIMITATIONS :24 verified
  (mint leg declined as inexpressible).
- "the CU-117/CU-137 shape" for shell 2 — both artifacts verified this session.
- Controller-fix disclosure — present in artifact header, LIMITATIONS and
  VERIFICATION.md; the mechanical claim independently confirmed (gate-fix audit above).
- Net-relation sentence — independently recomputed against the full source read;
  accurate, and honestly updated for the fix.

Two non-blocking observations (neither is a rubric finding; neither triggers a revise):

1. The circulation-delta state updates (:296, :302) are recorded at family granularity
   (new-state unreachability + "into any post-state") rather than by line citation, the
   way :297/:303 are. The recording is complete in substance — no silent
   simplification — but per-line symmetry would have been cleaner.
2. LIMITATIONS uncertainty 3 says "CU-010's pascard LIMITATIONS cell was not found on
   disk (no LIMITATIONS.md in its unit directory…)". That was true at lane time but is
   stale now: CU-010's unit directory carries a LIMITATIONS.md with a `## pascard`
   cell (assembled Sep 29 00:14:34; CU-150's fix landed 00:11:17, its LIMITATIONS
   00:16:34 — mtimes read this session). A timing artifact of concurrent sibling
   assembly; the claim is about a precedent search, not about CU-150's own fidelity.

Also noted, not a finding: LIMITATIONS :28 cites PAS-15(3) for "no numeric, rational or
signed-message predicate is evidenced"; the substance is right (no such predicate
exists in either register — grep-verified via the style guide's own evidence tables)
and PAS-13/PAS-15(11) are the tighter cites.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:115-126) and SOURCE.md both carry: unit id, corpus row CC-0150,
repo `IntersectMBO/plutus-apps`, pin `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`,
path `plutus-use-cases/src/Plutus/Contracts/Stablecoin.hs`, source sha256, license
Apache-2.0 (verified at the pinned repo's LICENSE), base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`, date 2026-09-28, lane
`w4-cu-0150-pascard` (unit-based per PAS-21(2)). Reviewer field reads `queued` —
correct: this artifact has not been through an earlier senior review round (the
controller gate fix is a gate action, not a review round), so `queued` is the right
token per the ask. License hygiene: Apache-2.0, no GPL/AGPL concern (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the gate for all five lanes; the pascard record claims
exit 0 / parsed-clean / first diagnostic `name: PlutusAppsUseCaseStablecoin`.
Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-150-plutus-apps-use-case-stablecoin/CU-150-plutus-apps-use-case-stablecoin.pascard
name: PlutusAppsUseCaseStablecoin
params: [Context]
body: [case]
EXIT=0
```

Matches VERIFICATION.md's record exactly. The route accepts because the artifact is a
route-register shell — per VERIFICATION.md's own law, parsed-clean is recorded
parsed-clean and A3 sanction is the reviewer's call (made in Class 2). The controller
gate-fix note in VERIFICATION.md is disclosed and its re-gate claim is consistent with
my independent run.

## A6 determination

**a6_confirmed: true.** (a) Every form the artifact uses is authority-sanctioned —
verified form-by-form against the locked fixture (`test/family/locked_fc01/
family_vesting_claim.pascard`, sha256 `3a8ae2ce…` re-hashed this session, matching the
style-guide pin), the route register (FC01-claim and FC05-vault read in full this
session; FC00/FC02/FC03/FC04/FC06/FC07 forms via the style guide's pinned line
citations), the style guide (PAS-01..PAS-21) and the Phase 8 authority. (b) The parse
run is reproduced and logged above — it exits 0 (parsed-clean), so there is no failure
to log; VERIFICATION.md's record matches my run. Since the route accepts, this is a
plain ACCEPT, not accepted-pending-route.

## Checks run (all this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` artifact + pinned source → both match the ask's pins.
2. `_build/install/default/bin/pascard parse <artifact>` → exit 0, first diagnostic
   `name: PlutusAppsUseCaseStablecoin` (above).
3. `git log --oneline 2c2700dcc..HEAD -- src/pascard` → empty (baseline parser).
4. Read `src/pascard/surface_bridge.ml:150-295` (v2 requirement grammar; closed verb
   set; Datum-field operand position).
5. `_build/install/default/bin/pascard parse <CU-012 pascard>` → exit 1,
   `123:13 [PASC-P5-E010] unknown v2 requirement "Datum"` (live reproduction of the
   rejected form class CU-150's first revision used).
6. Read in full: corpus source Stablecoin.hs (445 lines), artifact, SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/pascard.md, locked
   fixture, FC01-claim, FC05-vault, CU-010/CU-012/CU-019/CU-050/CU-112/CU-117/CU-137
   pascard artifacts and CU-012/CU-010/CU-137 LIMITATIONS cells.
7. `grep 'CC-0150' …/catalogue/tables/contract_catalogue.jsonl` → row matches
   (category, dual purpose, repo).
8. Pinned-repo LICENSE read → Apache-2.0.
9. `ls -lT` mtimes of CU-010 vs CU-150 companion files (timing of observation 2).
10. Grep of the final artifact for `require`/hex literals/numerals → none in the body.

## What I did NOT check

- The other four language gates (cabol/adabasic/karda/cardalog) recorded in
  VERIFICATION.md — out of scope for this pascard-only review; not reproduced.
- The first revision's exact bytes and its `130:13` diagnostic position — the pre-fix
  bytes are no longer on disk; the error class/message were reproduced via CU-012, and
  the removal itself is disclosed; the position remains a controller claim I could not
  independently confirm.
- FC02/FC03/FC04/FC06/FC07 example files directly — their forms were taken from the
  style guide's pinned line-cited quotations; none of those forms appear in this
  artifact, so nothing hinges on them here.
- CU-012's ultimate disposition (its on-disk pascard still carries the form today's
  gate rejects) — controller-owned per CU-150's own record; explicitly out of this
  review's scope.
- The campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not present under the corpus-translation
  tree I searched; not needed for this verdict, and read-only in any case.
- The corpus source's transitive imports (Oracle.hs, StateMachine, Plutus.Script.Utils)
  — not part of the pinned source of record for this row; the artifact's claims that
  rest on them (forwarding-policy semantics, `verifySignedMessageConstraints` shape)
  were checked against Stablecoin.hs's own usage and types only.
- No build was run (`dune`/`make` barred by the ask); the prebuilt
  `_build/install/default/bin/pascard` binary was used as instructed.
