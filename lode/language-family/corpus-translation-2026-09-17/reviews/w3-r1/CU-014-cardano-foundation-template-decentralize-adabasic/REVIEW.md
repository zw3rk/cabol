# VERDICT: ACCEPT (accepted-pending-route) — CU-014-cardano-foundation-template-decentralize × adabasic (W3 round 1)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-27
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified to
  exist this session: `git cat-file -e 2c2700dcc…` → exit 0, `BASE_OK`)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.abas`
  sha256 `a965ad73e3ca3b6af135a67d708c4bccc68f902b53244ea84f1580fb98f7665c` — **verified by my own
  `shasum -a 256` this session; matches the dispatch-recorded value and the w3-gate.jsonl row**
- corpus source of record read IN FULL:
  `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/decentralized-identity/fullstack/DecentralizedIdentityValidator.scala`
  (385 lines) — sha256 `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` verified
  by my own `shasum -a 256`; matches the expected value and the artifact header
- a6_confirmed: **true** — every locked-surface form the artifact uses is fixture- or
  LD-A4-sanctioned (§2), and the pre-lock route's parse failure is reproduced by me this session
  and logged in VERIFICATION.md (§6)
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (created with `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`,
  `examples/` file, or locked-surface-migration file was created, modified, or staged; the
  artifact was not modified; no corpus code executed (corpus source read only); git used
  read-only (`cat-file`, `grep`); no builds run — the pre-existing
  `_build/install/default/bin/adabasic` binary was invoked for the prescribed parse gate only.
- bias control: no translator self-report was requested, read, or reconstructed. The unit's
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit (§4), none
  credited as proof; every load-bearing claim was re-derived from the artifact, the corpus
  source, and my own command runs.

## 0. Verdict in one paragraph

The artifact renders the source's spending entry (`spend()`, source :257-346) as a three-arm
`SELECT CASE REDEEMER` ladder plus `CASE ELSE`, keeps the one expressible leg (current-owner
signature, source :280-283, spelled `REQUIRE IdentityRecord.OwnerPkh IN Ctx.Signers`), fails
every arm closed, and records the entire mint entry (source :84-253) plus every inexpressible
spend leg as disclosed capability gaps with accurate source-line citations. Every surface form
is fixture- or LD-A4-sanctioned; the recorded conventions (purpose token `spending` for a
dual-purpose Scalus `DataParameterizedValidator`, single typed `DIM` decode with the
multi-datum disclosure, datum-module stand-in, dead-REQUIRE-before-REJECT documentation
posture, net-acceptance sentence) are byte-for-byte the conventions of the accepted W2 CU-012
adabasic precedent for the same repo, same commit, same validator shape
(`reviews/w2-r2/CU-012-…-adabasic/REVIEW.md`: ACCEPT, accepted-pending-route). The parse gate
reproduces exactly (exit 1, `:80:1: [ABAS-E2101]`). Zero blocking findings in all six classes;
two non-blocking observations recorded in §7.

## 1. Fidelity (blocking) — PASS

Source inventory (my own read of the 385-line file, cross-checked with
`sed -n '257,346p' … | grep -n` for the spend entry):

- **Purpose handling (A9).** The source is one `DataParameterizedValidator` with a mint entry
  (`mint()`, :84-253, four `MintAction` arms :87-251) and a spending entry (`spend()`,
  :257-346, three `SpendAction` arms :271-344). The surface sanctions only `SPENDING CONTEXT`
  (ABA-20 table; LD-A3). The artifact renders the spending entry alone and records the whole
  mint entry as a capability gap (banner :27-38; LIMITATIONS adabasic §1-2) — the dual-purpose
  disposition the ask's class-1 law explicitly allows when honestly recorded. The recording is
  complete: all four mint arms named with correct line spans, including CreateIdentity's
  one-shot seed spend (:87-116), AddDelegate's owner-signed mint (:118-171),
  PublishAttribute's delegate-signed mint with the validity-window fences (:173-244, fences
  :204-211), and Burn's all-negative rule (:246-251).
- **Spend arms, source order, totality.** Source arms: TransferOwnership (:271),
  RevokeDelegate (:309), RevokeAttribute (:328). Artifact arms in the same order
  (.abas:93,110,118) plus `CASE ELSE` (:123) matching the source's `redeemer.to[SpendAction]`
  decode failure on any other redeemer (:270) — LD-A4 totality preserved; the source's
  dispatch has no manufactured success path either.
- **The one kept leg.** `tx.signatories.exists(_ === datum.ownerPkh)` (:280-283) →
  `REQUIRE IdentityRecord.OwnerPkh IN Ctx.Signers` (.abas:99) — exactly the ABA-15 spelling of
  list membership; the fixture's own form (`family_vesting_claim.abas:10`).
- **Every other spend leg recorded, none silently dropped.** findTokenWithPrefix on the input
  (:276-277), new-owner signature (:285-289, redeemer-payload binding), output-at-index
  (:292), own-address (:293-296), returned-token quantity (:298-301), inline new datum
  (:303-305), datum-reflects-new-owner (:307), delegation-token lookup (:311), reference-input
  owner scan (:315, helper :370-384), revoke owner signatures (:317-320, :335-338), exact -1
  burns (:323-326, :341-344), attribute lookup (:330, :333) — each is named with its source
  lines in the banner (:94-122) and LIMITATIONS (adabasic §5-8), with the enabling-missing
  capability cited (ABA-13 iteration, ABA-20 output/value/mint/reference-input/redeemer-payload
  access). I re-verified each citation against the source: all line spans are correct
  (immaterial nit: the banner cites the new-owner `exists` as :288; the expression sits on
  :287 with the require block spanning :285-289 as LIMITATIONS correctly states).
- **No silent strengthening/weakening.** The kept REQUIRE sits behind an unconditional REJECT;
  the arm accepts nothing with or without the signature, so the net acceptance relation is
  unaffected by the retention (it documents policy per the CU-012 precedent — that artifact's
  Withdraw/Reclaim arms kept regime REQUIREs before fail-closed REJECTs and were ACCEPTED).
  Net acceptance sentence present and correct: artifact accepts no spends, source accepts
  well-formed transfers/revocations → strictly stronger (banner :60-70; LIMITATIONS §11),
  satisfying ABA-22's net-relation law.
- **Multi-datum handling.** The source decodes three datum shapes at one script address
  (IdentityDatum :273, DelegationDatum :312, AttributeDatum :329). The surface's single typed
  decode (LD-A3) spells IdentityDatum; delegation-/attribute-datum runs reject at the DIM —
  disclosed in banner :40-49 and LIMITATIONS §9, the accepted CU-012 donation-run pattern.
  Since both revoke arms fail closed regardless, no acceptance behavior is altered.
- **Datum field.** Source `IdentityDatum(ownerPkh: PubKeyHash)` (:16) → `OwnerPkh` PascalCase
  per ABA-17 house convention (fixture `beneficiary`→`Beneficiary`); single field, wire
  position unchanged; schema stand-in disclosed (banner :72-77; LIMITATIONS §10).
- **ABA-21 non-arising verified.** The banner claims no time-fence mapping arises because the
  spend entry carries none. Confirmed: my grep of source :257-346 finds no validity-range
  comparison; the only fences ride the mint entry (:204-211), dropped with it and recorded.

No fidelity finding.

## 2. Surface legality (blocking) — PASS

Every statement form in the artifact, mapped to its sanction:

| Artifact line(s) | Form | Sanction |
|---|---|
| :79 | `CONTRACT FamilyDecentralizedIdentity` | fixture :1 (ABA-01) |
| :80 | `TARGET PlutusV3` | fixture :2 (ABA-03; LD-A3 normative spelling) |
| :81 | `USES IdentityDatumV1` | fixture :3 form; one module per line (LD-A3); stand-in disclosed per campaign pattern (CU-012 `USES CampaignDatumV1`, accepted) |
| :83-84 | `VALIDATOR Identity` + `SPENDING CONTEXT Ctx` | fixture :5-6 (ABA-04) |
| :90 | `DIM IdentityRecord AS IdentityDatum = Ctx.Datum` | fixture :7 (ABA-07, LD-A3) |
| :92-129 | `SELECT CASE REDEEMER … CASE … CASE ELSE … END SELECT` | LD-A4 supplemental form verbatim shape (ABA-12 DO) |
| :99 | `REQUIRE … IN Ctx.Signers` | fixture :10 (ABA-15) |
| :109,117,122,128 | `REJECT "<message>"` | ABA-06, LD-A4; one message per inexpressible leg (ABA-22, CU-017 pattern) |
| :130-131 | `END VALIDATOR` / `END CONTRACT` | fixture :14-15 (ABA-01) |
| :1-77, passim | apostrophe comments only | ABA-02/ABA-18; LD-A3 (no `*>`, no `REM` misuse, no foreign comment syntax) |

No invented syntax, no pre-lock/locked mixing (no `WITH`, `MATCH`/`WHEN`, `TRANSACTION_*`,
`FOR EACH`, `TYPE`, `CONST`, comma-`USES`, dotted `TARGET` — ABA-19 clean), no cross-language
leakage, no embedded UPLC, no pseudo-import beyond the disclosed campaign datum-module
stand-in (A7). No `ACCEPT` anywhere — every path terminates in `REJECT`, which ABA-05 permits
(failure termination) and the CU-017/CU-012 reject-all posture precedents; the compiler never
manufactures success (LD-A4). W3-specific note honored: no minting forms at all, so the
FC04-canonical-minting-shell question does not arise; no v3-pragma-plus-mint-forms
composition. No ABA-21 helper mapping needed (none claimed).

A6 leg: the route's rejection is on the sanctioned locked `TARGET PlutusV3` spelling
(:80, `[ABAS-E2101] TARGET requires a dotted target name`) — the pre-lock route demanding the
retired `TARGET Cardano.PlutusV3`; exactly the fixture-rejection behavior the style guide
documents for this base. Every rejected form is authority-sanctioned → rejection is evidence,
not defect.

No legality finding.

## 3. Idiomaticity (quality) — PASS

- Naming per ABA-17: `CONTRACT FamilyDecentralizedIdentity` (Family+Phrase, PascalCase;
  distinct from twin CU-013's `FamilyIdentityRegistry` — no collision), one-action validator
  `Identity`, short context `Ctx`, PascalCase typed local `IdentityRecord`, PascalCase field
  `OwnerPkh`, UPPERCASE keywords.
- Layout per ABA-18: four-space indent per level, one statement per line, apostrophe
  rationale comments preceding the statements they explain (fixture style).
- ABA-10: one REQUIRE per policy condition in policy (source) order, with rationale comments.
- ABA-22 ladder: rung b chosen and justified per arm ("authorizing would authorize unverified
  state transitions — token movement, output placement and burns need input, output, value,
  mint, reference-input or iteration access, none sanctioned"), net-relation sentence present;
  matches the accepted CU-012 phrasing pattern.
- Provenance banner is long (78 comment lines) but carries the A1 header keys plus the
  disclosures the rubric asks to be judged (purpose choice, DIM trust model, net relation,
  schema stand-in) — the CU-012 accepted artifact's banner is the same genre and length.
- Consistent with prior-wave accepted adabasic conventions (surveyed lane ids and headers
  across pilot/w1/w2/w3 `.abas` artifacts this session).

No idiomaticity finding.

## 4. Honesty (blocking) — PASS

Audited claims, all re-derived independently:

- SOURCE.md: row id CC-0014 ✓ (dispatch), repo `cardano-foundation/cardano-templates` ✓, pin
  `cbc86fc5…` ✓, path ✓, source sha256 ✓ (my own shasum), license MIT ✓ (dispatch), base
  commit ✓ (`git cat-file -e` OK), date 2026-09-27 ✓, adabasic "Purpose (header): spending" ✓
  (artifact :8), "Provenance verified by lane: yes" — independently re-verified by me.
- LIMITATIONS adabasic section: all twelve entries' source line citations re-checked against
  the source file — every span correct (§1). "Lane uncertainties" paragraph: purpose-token
  rationale cites the CU-012 precedent — verified accepted (w2-r2 ACCEPT); DIM disclosure
  pattern claim — verified (CU-012 .abas:39-48 same disclosure); parse-route-not-run claim —
  consistent with VERIFICATION.md being the controller gate, which I reproduced; "Reviewer is
  queued" ✓ (artifact :12).
- VERIFICATION.md adabasic section: command, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic `:80:1: [ABAS-E2101] TARGET requires a dotted
  target nam` — all reproduced byte-identically by me (§6); the recorded diagnostic is the
  same 80-column truncation the controller gate itself logged in
  `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` (CU-014 adabasic row:
  `parse_exit: 1`, identical truncated `parse_diag`, `a1_ok: true`, `provenance_ok: true`).
- Banner numeric claims: token names "all 29 bytes" matches the source doc comment (:55-57);
  non-transferability claim matches :59-60; helper line spans (:353-367, :370-384) correct.
- No fidelity overstatement found: the artifact claims no acceptance at all and delivers none;
  every "inexpressible" claim maps to a real surface absence per the ABA-20 table.

No honesty finding → REJECT not triggered.

## 5. License/provenance (blocking) — PASS

Header block (.abas:1-12) carries every A1 field: unit-id, corpus-row, source-repo,
source-commit, source-path, source-sha256, license (MIT — matches corpus row; no
GPL/AGPL decision needed), purpose, base-commit, date, lane, reviewer. `reviewer: queued` is
correct for a first review round (ABA-24(1): lanes write `queued`; the controller fills it
only after ACCEPT). Lane id `w3-cu-0014-adabasic` matches coverage.jsonl's CU-014 adabasic
row exactly (read-only grep this session) and the W3 wave's zero-padded convention
(`w3-cu-0013/0016/0020/…-adabasic` siblings). Key casing (lowercase `unit-id:` …) matches the
accepted CU-012/CU-005 header convention.

No provenance finding.

## 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate; I reproduced it myself:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.abas:80:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

(run from `/Users/angerman/Projects/zw3rk/cabol`; the pre-existing installed binary — no build
performed). Exit 1, first diagnostic line `:80:1: [ABAS-E2101] …` — byte-identical to
VERIFICATION.md's record (modulo its logged truncation) and to the ask's stated expectation
(`:80:1: [ABAS-E2…`), and identical to the w3-gate.jsonl row. Mechanical state
`parse-rejected-route-prelock` is accurate.

A6 determination: **confirmed** — (a) every locked-surface form the artifact uses is
fixture/LD-A4-sanctioned (§2 table), and (b) the parse failure is reproduced and logged. The
rejection stems from the sanctioned locked `TARGET PlutusV3` spelling, not from any
unsanctioned construct → accepted-pending-route per rubric §5; the artifact must not be
weakened to satisfy the pre-lock route.

## 7. Non-blocking observations (no action required)

1. The source's policyId derivation from the spent input's script credential
   (`tx.findOwnInputOrFail` + credential match, :264-268) is not line-cited in the adabasic
   banner/LIMITATIONS (the cabol sibling section does cite it). It is not policy-bearing — the
   `fail("Expected script credential")` branch is unreachable in a real spending run, and every
   consumer of `policyId` is a recorded inexpressible leg — and the general ABA-13/ABA-20
   capability citations cover it. Not a fidelity finding; an explicit citation would make the
   record marginally tighter.
2. Banner :126-127 says mint-entry redeemers land in `CASE ELSE` "as the mint policy is a
   separate script." For this `DataParameterizedValidator` the same script hash serves both
   purposes; "separate script *invocation/purpose registration*" would be the precise wording.
   The load-bearing claim is correct (any `MintAction`-shaped redeemer fails the source's
   `redeemer.to[SpendAction]` decode — constr-tag/field-shape mismatches on all four
   constructors — and rejects), and nothing about acceptance is overstated. Wording nit only.

## 8. Checks run (this session)

1. `shasum -a 256 <artifact>` → `a965ad73…7665c` — matches dispatch + w3-gate.jsonl.
2. `shasum -a 256 <corpus source>` → `8f13588e…36e57` — matches expected + artifact header.
3. Read in full: artifact (132 lines); corpus source (385 lines); SOURCE.md; LIMITATIONS.md;
   VERIFICATION.md; REVIEW-RUBRIC.md; sections/adabasic.md style guide; locked fixture
   `test/family/locked_fc01/family_vesting_claim.abas` (verified the style guide's verbatim
   quote matches the bytes).
4. `_build/install/default/bin/adabasic parse <artifact>` from repo root → exit 1,
   `:80:1: [ABAS-E2101] TARGET requires a dotted target name` (reproduced; §6).
5. `git cat-file -e 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → exit 0 (base commit exists).
6. `grep CU-014 corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl` → adabasic row
   `parse_exit: 1`, identical truncated diagnostic, `a1_ok: true`, `provenance_ok: true`,
   `lane: w3-cu-0014-adabasic`.
7. `grep CU-014 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only) → adabasic
   lane `w3-cu-0014-adabasic` — header matches ledger.
8. Lane-id convention survey: `grep -rh "' lane:" examples/corpus-idiomatic/…/CU-*.abas` →
   W3 zero-padding is the wave convention; header conforms.
9. Phase 8 authority spot extraction (`PHASE8-DESIGN-ACTIONS.html`, tags stripped): LD-A3
   fixture-normative table and LD-A4 supplemental `SELECT CASE REDEEMER … CASE ELSE …
   END SELECT` example confirmed verbatim as quoted by the style guide; FAM-2 identity-literal
   law confirmed (no identity literal embedded in the artifact).
10. Precedent audit: read CU-012 adabasic artifact in full
    (`…/CU-012-cardano-foundation-template-crowdfund-sc.abas`) and its w2-r2 dossier header →
    ACCEPT (accepted-pending-route); confirmed the conventions CU-014 cites (purpose token,
    DIM multi-datum disclosure, kept-REQUIRE-before-REJECT, schema stand-in, net-relation
    sentence) are the accepted precedent's.
11. `sed -n '257,346p' <source> | grep -n "signatories|validRange|…"` → spend-entry leg
    inventory; confirmed every leg is either translated (one) or recorded (all others), and no
    validity fence exists in the spend entry (ABA-21 non-arising verified).
12. Twin-name check: CU-013 `.abas` declares `CONTRACT FamilyIdentityRegistry` — distinct from
    this artifact's `FamilyDecentralizedIdentity`.

## 9. What I did NOT check

- The other four languages' artifacts in this unit (cabol/pascard/karda/cardalog) — outside
  this dispatch's scope; read only as cited precedent context where noted.
- The w3-self-reports.jsonl content (bias control: the translator's self-report must not
  inform the verdict; not read).
- Compilation/lowering of the artifact (no route compiles locked-surface artifacts at this
  base; no builds permitted to me).
- The corpus repository beyond the one pinned source file (no other file consulted; corpus
  code never executed).
- Off-chain/fullstack driver code in the source repo (the pinned file is the validator; the
  artifact's scope is that file only, matching the corpus row).
