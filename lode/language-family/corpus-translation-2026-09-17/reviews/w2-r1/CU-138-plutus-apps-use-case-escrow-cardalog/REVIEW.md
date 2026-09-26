# VERDICT: REVISE — CU-138-plutus-apps-use-case-escrow × cardalog (W2 round 1)

- reviewer: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review executed
  2026-09-26 (host date; the dispatch's identity block carried the boilerplate date 2026-09-22 —
  recorded here so provenance is not misstated). This is the first review round for this cell: no
  `CU-138-…-cardalog` dossier existed in `reviews/w2-r1/` before this one (my `ls` of the reviews
  tree), so the artifact's `reviewer: queued` token is correct per CLG-19(1).
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `908fdbacc72c54f25a4438a6d71754546eabaf98` (my `git rev-parse HEAD`), branch
  `integration/corpus-idiomatic-translation-20260917`. The unit directory is clean at HEAD
  (`git status --porcelain -- examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/`
  → empty, my run).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog`
  sha256 `c996ae9c7670bad8bbb25c987c49f383f8670c6c9d8524965cf76982b52476cb` — **verified by my own
  `shasum -a 256` this session**; equals the dispatch value.
- source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Escrow.hs`
  sha256 `90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371` — verified by my own
  `shasum -a 256`; equals the dispatch value and the artifact header/SOURCE.md claim. Read **in
  full** (382 lines).
- verdict: **REVISE** — one blocking class-2 finding (F-1, `escrow_deadline/1` declared mode `in`
  but both call sites use it as a producer — the identical defect same-wave reviewer F-1 at
  CU-135-cardalog) and one minor class-5 record inconsistency (F-2, translation-date fields
  disagree across the unit's records). Zero findings in classes 1 (fidelity), 4 (honesty), 6
  (parse evidence). Exact corrections in §7.
- a6_confirmed: **true** — the route rejection stems from the sanctioned locked `module/2`
  export-list form (reproduced byte-identical, §6), not from any unsanctioned construct; the F-1
  correction is independent of the parse route (today's route fails at `:119`'s `[` before any
  mode checking exists; the LD-D3 directive *form* itself is authority-sanctioned per CLG-12).

Bias control: I never saw any translator self-report (none is in the repo and none was requested).
SOURCE.md/LIMITATIONS.md were controller-assembled from lane self-reports; every testable claim in
them was audited against the source and the repository (§4); none was credited as proof.

---

## 1. Fidelity (blocking) — PASS

Source on-chain policy (my full read of Escrow.hs at the pinned commit): one **spending**
validator — `validate :: EscrowParams DatumHash -> PaymentPubKeyHash -> Action -> ScriptContext ->
Bool` (:207-215) compiled into `typedValidator` via `V2.mkTypedValidatorParam @Escrow` over the
applied `EscrowParams` mapped to `DatumHash` (:217-222); datum = contributor `PaymentPubKeyHash`
(:180, `ValidatorTypes` instance :178-180); redeemer `Action = Redeem | Refund` (:175,
`unstableMakeIsData` :182 → Redeem = Constr 0, Refund = Constr 1 by declaration order). No other
script purpose exists in the file — no purpose-swap question arises (A9).

Trace of every policy-bearing element (all source line refs verified against my own read):

| Source element | Artifact disposition | Evidence |
|---|---|---|
| Datum = contributor `PaymentPubKeyHash` (:180) | **EXPRESSED**: head pattern `just(escrow_contributor_datum(Contributor))` (refund leg) / named ignore `_Contributor` (redeem leg), one-field datum constructor from imported `escrow_contributor_datum_v1` (datum schemas come only from imported modules — CLG-15 row; fixture:3 pattern; CU-136 `campaign_contributor_datum_v1` convention) | `.clog:121,180-185,199-204`; LIMITATIONS.md:39 |
| Redeemer `Redeem | Refund` dispatch (:175, :182) | **EXPRESSED**: tag facts `redeem_tag(0).` / `refund_tag(1).` + `selected_redeem/selected_refund` over `tx_redeemer_constr/1` — FC05/FC06 idiom; declaration-order tag assignment matches the Plutus IsData convention | `.clog:160-169`; FC05 `dispatch.clog:17-21`, FC06 `dispatch.clog:6,21-22` (my reads); pending-route disclosed LIMITATIONS.md:40 |
| Redeem fence `escrowDeadline `after` txInfoValidRange` (:211) | **INEXPRESSIBLE, carriered**: plutus `after` is an UPPER-bound read — verified `after h (Interval _ t) = upperBound h > t` at the corpus-pinned `IntersectMBO/plutus c3077e3665ff …/PlutusLedgerApi/V1/Interval.hs:430-431` (my grep; exact line match with the header's citation); the locked surface attests only `tx_validity_start/2` (CLG-07, sections/cardalog.md:172-173) → declared **clauseless** carrier `redeem_window_before_deadline_honoured/2` | `.clog:152-155,189`; LIMITATIONS.md:35 |
| Redeem target checks `all (meetsTarget txInfo) escrowTargets` (:212; `valuePaidTo … `geq` vl` :198; singleton `scriptOutputsAt` + `OutputDatumHash` equality + `vl' `geq` vl` :200-204) | **INEXPRESSIBLE, carriered**: output/value relations with no attested locked spelling (CLG-15) → declared **clauseless** carrier `escrow_targets_met/1`. A partial spelling would not carry the per-target `>=` semantics — correct call | `.clog:156-158,190`; LIMITATIONS.md:36; source :195-204 |
| Redeem-leg posture | **fail-closed (CLG-17 b), correctly chosen**: both conjuncts inexpressible; head+tag-only acceptance would authorize spending the whole escrow with neither fence nor target checks (a drain). Mechanically: the clause's entire body after dispatch is clauseless carriers → ordinary clause failure (LD-D1) — my grep confirms no defining clauses exist for any of the three carriers | `.clog:180-190`; header `.clog:33-56`; CLG-17 |
| Refund fence `(escrowDeadline - 1) `before` txInfoValidRange` (:214) | **EXPRESSED, exact on this surface**: verified `before h (Interval f _) = lowerBound h < f` (Interval.hs:425-426, my grep) with `lowerBound a = LowerBound (Finite a) True` closed (:298-299). My own independent re-derivation for integer POSIXTime: (i) closed lower bound `t`: `d-1 < t` ⟺ `t >= d` ⟺ `From >= d` with `From = t` (LD-D1); (ii) open lower bound `t`: `LowerBound (d-1) closed < LowerBound t open` ⟺ `t >= d-1` (closed sorts below open at equal values) ⟺ `From >= d` with `From = t+1` normalization. Both finite polarities reduce exactly to `From >= Deadline` — the CLG-16 inclusive family — cross-checked against the refund client's own `mustValidateInTimeRange (Interval.from $ escrowDeadline escrow)` (:345, closed lower bound) | `.clog:208-210`; source :214, :345; Interval.hs:298-305, 425-426 |
| Refund signer `txSignedBy (unPaymentPubKeyHash contributor)` (:215) | **EXPRESSED**: `tx_signer(TxInfo, Contributor)` with `Contributor` bound from the datum in the head | `.clog:204,207`; fixture:18 relation |
| `EscrowParams` validator parameter (record :143-151, `makeLift` :153; applied via `mkTypedValidatorParam` :217-222) | No validator-parameter construct on the locked surface → clauseless deployment relation `escrow_deadline/1` (CLG-19(3) disclosed-placeholder alternative; no fabricated literal — the source fixes no value, params are function arguments throughout, verified by my full read). Datum relocation correctly **rejected**: the depositor chooses the datum (`mustPayToTheScriptWithDatumInTx pk` :265), so relocation would hand the deadline to the depositor — a policy change. The target list feeds only the gapped carrier (no call site) | `.clog:149-151` (directives only — my grep for `^escrow_deadline(` fact lines: none); LIMITATIONS.md:37; source :263-269 |
| Refund-leg completeness | The source branch has exactly two conjuncts (:214, :215) and no output constraint — both expressed; no signer in the Redeem branch (:210-212) and none added. Nothing silently dropped, nothing invented | `.clog:199-210`; source :207-215 |
| Off-chain bodies — `escrowContract` (:224-236), `payEp/pay` (:240-270), `redeemEp/redeem` (:276-315), `refundEp/refund` (:322-353, incl. the contributor-datum-hash UTxO filter :341-343), `payRedeemRefund` (:358-378), `covIdx` (:380-381) | Untranslated — off-chain PAB/client logic with no on-chain locked-surface counterpart; recorded (CU-148 convention) with accurate line ranges | LIMITATIONS.md:41; header `.clog:95-100`; source ranges verified line-by-line |
| `targetTotal` (:157-158), `targetValue` (:161-164), `mkTx` (:167-173), endpoint schema (:81-84), error types (:86-100) | Off-chain/client-side helpers — no on-chain policy content; correctly outside the translation scope | my full read |

Net acceptance relation (CLG-17 requires the sentence): stated in the header (`.clog:87-93`) and
LIMITATIONS.md:38 — as written the artifact is **stronger than the source** (reject-all: both legs
consume fact-less relations, so no clause yields a solution and every admissible context is
rejected, including every context the source accepts); per leg, once deployment values are filled,
Refund is neither weaker nor stronger (complete leg), Redeem stays fail-closed. This matches the
artifact's actual structure (my grep: no `escrow_deadline/1`, `redeem_window_before_deadline_honoured/2`,
or `escrow_targets_met/1` clauses exist — only LD-D3 declarations).

No silent simplification found; every inexpressible element has a LIMITATIONS entry.

## 2. Surface legality (blocking) — **FINDING F-1**

Form inventory of the artifact (full read, `.clog:1-210`) against sanction:

| Form | Sanction |
|---|---|
| `:- module(cu138_plutus_apps_use_case_escrow, [escrow_spend/1]).` (:119) | fixture:1 shape (CLG-02); lowercase snake name (CLG-14); export list matches `export_validator` |
| `:- use_module(cardano_plutus_v3).` / `:- use_module(escrow_contributor_datum_v1).` (:120-121) | fixture:2-3; per-contract datum module = CLG-15 pending-route row, disclosed LIMITATIONS.md:39; no invented `import/include/uses` |
| `:- plutus(v3).` / `:- export_validator(escrow_spend/1).` (:123-124) | fixture:5-6 (CLG-03) |
| `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:125) | fixture:7 verbatim shape (CLG-13); bound is used — `tx_signer/2` at :207 (LD-D2 unused-bound error avoided) |
| `:- predicate/1`, `:- argument/4`, `:- determinism/2` directive block (:137-158) | Phase 8 LD-D3 Prolog-shaped directives verbatim (my extraction of the authority's LD-D3 section); CLG-12: authority-sanctioned supplemental, disclosed LIMITATIONS.md:40 as not fixture-attested |
| Tag facts + `selected_redeem/selected_refund` dispatch over `tx_redeemer_constr/1` (:160-169) | CLG-08/CLG-09; FC05 `dispatch.clog:17-21` / FC06 `dispatch.clog:6,21-22` (my reads); pre-lock attested → pending-route, disclosed |
| Nested head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(escrow_contributor_datum(...))))` (:180-185, :199-204) | fixture:10-17 (CLG-03/CLG-04); purpose lives structurally in the head |
| Named ignores `_Redeemer`, `_TxOutRef`, `_Contributor` | CLG-05 / LD-D1; `_Contributor` correctly binds-but-ignores the datum on Redeem (source :210-212 never reads the datum — my read); the schema still checks the position |
| `tx_signer/2`, `tx_validity_start/2` imported relations; no local redeclaration | CLG-06/CLG-07; LD-D3 "a contract does not repeat them" |
| `From >= Deadline.` after grounding (:208-210) | fixture:19-20 shape (CLG-07 grounding order) |
| Clauseless deployment relation and carriers (directives only) | CLG-19(3) DO-pattern / CLG-17(b) — verified clauseless by my grep |
| Percent comments only; one `%` per line | CLG-01; my full-file scans found no `/* */`, `#`, cut `!`, disjunction `;`, `->`, `findall/bagof/setof/once/assert/retract/call`, Mercury `pred … :: … is …`, `pkh/1`, or hex literals; the only `[` in the file is the sanctioned `module/2` export list (:119) |

**F-1 (blocking, class 2): `escrow_deadline/1` is declared mode `in` but both call sites use it
as a producer (mode `out`).**

- Artifact `:150`: `:- argument(escrow_deadline/1, 1, integer, in).`
- Artifact `:188` (Redeem clause): `escrow_deadline(Deadline),` — `Deadline` is **unbound** at
  this point (the only earlier goal, `selected_redeem(Action)` at :187, binds `Action`; `TxInfo`
  is head-bound), and the next goal `redeem_window_before_deadline_honoured(TxInfo, Deadline)`
  (:189) declares that argument `in` (:154) — the clause relies on `escrow_deadline/1` to
  instantiate `Deadline`.
- Artifact `:209` (Refund clause): `escrow_deadline(Deadline),` — again `Deadline` unbound
  (`tx_signer` tests the head-bound `Contributor`; `tx_validity_start` binds `From`), and
  `:210` `From >= Deadline` requires both operands ground ("arithmetic before variables are
  ground" is a tested located checker error — authority CardaLog boundary gate, quoted in
  CLG-07, sections/cardalog.md:169-171).
- Phase 8 authority, LD-D3 (my extraction from PHASE8-DESIGN-ACTIONS.html): "**in and out
  describe argument instantiation.** … The checker validates both declarations. It rejects
  unbound input, unsafe negation, false determinism, or an enumeration without an explicit
  bound." An argument declared `in` that is called unbound is precisely the rejected case: as
  written the program is a located mode/groundness error under the LD-D3 checked-mode regime.
- The artifact's own header `:129-130` describes the relation as "a deployment-parameter test
  consuming the time value: in and semidet" — the comment describes a *test*; both clauses use
  a *producer*; the declaration contradicts the use it documents.
- Convention evidence (my own greps this session, not credited from any other review):
  producer deployment relations are declared `out` — same-wave CU-149 carries the byte-identical
  relation shape `:- argument(auction_end_time/1, 1, integer, out).` (CU-149 `.clog:206`) used
  in the byte-identical clause shape `auction_end_time(EndTime), From >= EndTime,` (CU-149
  `.clog:250-251`). The `in` mode is correct only for genuine tests of an already-ground value —
  e.g. CU-019 `.clog:71,92-95`, where `tx_signer(TxInfo, Owner)` binds `Owner` and
  `factory_owner(Owner)` then tests it (my read of both files).
- Root cause is transparent: the lane followed "the CU-136 campaign_deadline/1 shape" (header
  `:130`) — CU-136 `.clog:147` declares `campaign_deadline/1` `integer, in` and uses it as a
  producer at `.clog:206` (my read); same-wave CU-123 `.clog:130` carries the identical defect.
  CU-136's W2-r1 review (ACCEPT, reviews/w2-r1/CU-136-…-cardalog/REVIEW.md) did not flag it;
  CU-135's W2-r1 review (reviews/w2-r1/CU-135-…-cardalog/REVIEW.md, F-1) flagged the identical
  pattern as blocking class-2: "Non-conforming precedent does not sanction the construct." I
  adopt that reading: the authority's text, not sibling tally, decides — and LD-D3's text is
  unambiguous about instantiation. The controller may want the same correction applied to
  CU-136 and CU-123 for campaign consistency.
- Why class 2 and not merely class 3: the directive *form* is sanctioned, but the locked
  surface includes LD-D3's checked modes/groundness discipline; a declaration that contradicts
  its every call site is not a legal locked-surface program under the authority (the minimal
  alternative reading is class-3 non-idiomatic against the CU-149 convention — REVISE under
  either). Why not worse: behavior today is unchanged (the relation is clauseless, so `in` and
  `out` alike yield no solutions; the reject-all net relation in §1 stands), nothing is
  concealed, and the fix is one word plus a comment phrase — repairable in one revise round.

## 3. Idiomaticity (quality) — PASS apart from the F-1 mode choice

Reads like the locked fixture scaled to a two-branch policy: identical directive skeleton order
(CLG-02), deep head patterns binding the datum field directly (CLG-04), dispatch named exactly on
the FC05 pattern (`selected_claim/selected_cancel` → `selected_redeem/selected_refund`, CLG-08),
grounding before comparison (CLG-07), named ignores with semantic names (CLG-05), policy-descriptive
snake_case predicates (`escrow_spend`, `redeem_window_before_deadline_honoured`, `escrow_targets_met`)
with uppercase variables (CLG-14), the traversal bound declared for the `tx_signer/2` enumeration
(CLG-13), and the mandatory CLG-17 net-relation sentence in header and LIMITATIONS. The header
comment block documents source-line provenance per policy element in the manner of the family's
accepted corpus artifacts. The `in`-mode choice is also the idiomaticity deviation (vs. CU-149's
identical-shape `out` producer) — counted once, at F-1.

## 4. Honesty (blocking) — PASS

Audited every testable claim in the controller-assembled companions (none credited as proof):

- **SOURCE.md**: row `CC-0138` ✓ (corpus catalogue
  `catalogue/tables/contract_catalogue.jsonl` — my grep: `"ID": "CC-0138"`, "plutus-apps use
  case — Escrow", `"Script purpose": "Spending"`, repo IntersectMBO/plutus-apps); repo/pin/path ✓;
  source sha256 ✓ (my `shasum -a 256` = `90e45685…ff371`); license Apache-2.0 ✓ (pinned
  checkout's `LICENSE` reads "Apache License / Version 2.0, January 2004" — my read); base
  commit ✓ (ancestor of HEAD, my `git merge-base`). "Provenance verified by lane: yes" is
  consistent with the matching hashes. "Category / wave: Escrow / W2" ✓ (catalogue canonical
  use case "Escrow"; W2-selection.md row 18 — my grep).
- **LIMITATIONS.md (cardalog section)**: (i) upper-bound fence gap claim true — verified
  `after` = upper-bound read at Interval.hs:430-431 and CLG-07's "Only `tx_validity_start/2` is
  attested on the locked surface"; (ii) meetsTarget gap true — no output/value relations on the
  locked surface (CLG-15); (iii) parameter-relocation rationale true — the depositor chooses
  the datum (source :265), so datum relocation would be a policy change; (iv) "no fabricated
  literal — the source fixes no value" true — my full read: `EscrowParams` is a function
  argument everywhere, no concrete instance is constructed in Escrow.hs; (v) carriers clauseless
  — my grep confirms; (vi) FC05/FC06 `tx_redeemer_constr/1` attestation true — both dispatch
  files verified; (vii) schema modules not resolvable products at base — consistent with
  CLG-15's product-schema row and with the route rejecting the locked fixture itself (my run,
  §6); (viii) off-chain line ranges (:224-236, :240-270, :276-315, :322-353, :358-378,
  :380-381) all verified against my full read.
- **Lane uncertainties** (LIMITATIONS.md:44): the `From >= Deadline` derivation from
  `before (deadline-1)` I re-derived independently for both finite bound polarities — exact
  (§1); the declaration-order Constr-tag assumption is the standard Plutus `unstableMakeIsData`
  convention, used identically by the wave's other artifacts; `escrow_deadline/1` clauseless —
  verified; `tx_redeemer_constr/1` unresolved-as-product — accurate (pending-route).
  Observation (not a finding): the note says "the accepted CU-135/CU-136 artifacts" — at review
  time CU-136 cardalog stands ACCEPTED (its W2-r1 dossier) while CU-135 cardalog received
  REVISE (F-1/F-2; its tag-dispatch convention itself passed). The self-report predates those
  verdicts (parallel wave review); the cited conventions are sanctioned by CLG-08/CLG-19(3)
  regardless of either sibling's verdict, so this is staleness, not overstatement.
- **Header provenance block (`.clog:1-117`)**: every source line citation I checked is
  accurate against my full read: docstring :17 and :103-114 ✓; `EscrowTarget` :126-129 ✓;
  `EscrowParams` :143-153 ✓; `Action` :175 / IsData :182 ✓; `ValidatorTypes` :178-180 ✓;
  datum :180 ✓; `meetsTarget` :195-204 with the `geq`/singleton/`OutputDatumHash` structure ✓;
  `validate` :206-215 with Redeem :210-212 and Refund :213-215 ✓; `typedValidator` :217-222
  (`mkTypedValidatorParam`, `DatumHash` via `Haskell.fmap datumHash` :218) ✓; pay datum
  :265 ✓; refund filter :341-343 ✓; `Interval.from` :345 ✓; Interval.hs :425-426/:430-431
  exact ✓ (my grep of the pinned c3077e3665ff file).
- **Net-relation claims** match the artifact's structure (clauseless carriers ⇒ reject-all as
  written ⇒ stronger-than-source; honest per-leg directions — no fail-closed overclaim of the
  kind pilot-t17 F-2/C3 forced correction on).
- **VERIFICATION.md**: cardalog entry reproduced byte-identical by me (§6). No fake data. The
  lane's own statement that it ran no parsers (LIMITATIONS.md:42) is consistent with the
  campaign structure (mechanical gates are controller-run; the W2 authoring commit message
  records "mechanical gates run").
- **reviewer token**: `queued` — correct for this first round (CLG-19(1)).

No overstated fidelity, no missing limitation I could identify, no fabricated verification.

## 5. License/provenance (blocking) — **FINDING F-2 (minor)**

Header carries the A1 block (`.clog:1-12`): unit-id, corpus-row CC-0138, source-repo,
source-commit (pin), source-path, source-sha256 (verified), license Apache-2.0 (verified against
the pinned checkout's LICENSE), purpose spending (verified: the file defines only a spending
validator), base-commit (verified ancestor), date 2026-09-24, lane `w2-cu-0138-cardalog`,
reviewer `queued`. Lane id matches the unit-wide sibling convention (`w2-cu-0135-cardalog`,
`w2-cu-0136-cardalog`, `w2-cu-0139-cardalog`, `w2-cu-0149-cardalog` — my grep of wave headers) —
consistent with CLG-19(2)'s `wave-<unit-slug>-cardalog`. (The campaign `coverage.jsonl` named by
CLG-19(2) does not exist anywhere under `lode/` — my `find` — so the ledger match itself is not
checkable in this repo; the sibling-convention check stands in.)

- **F-2 (minor): the translation-date records disagree.** Artifact header `:10` says
  `2026-09-24`; SOURCE.md:12 says "Translation date: 2026-09-26"; VERIFICATION.md:3 is dated
  2026-09-26; the W2 authoring commit (my `git log`, 908fdbacc) landed 2026-09-26. The
  2026-09-24 value is wave-conventional (5 of 7 sampled W2 `.clog` headers carry it — my grep),
  consistent with a lane-authoring vs controller-assembly distinction, so the header field is
  not shown to be *wrong*; but the unit's records state two different values under the same
  label. Sibling treatment diverged: CU-135's W2-r1 review made the identical pattern a minor
  class-5 finding (F-2); CU-136's W2-r1 review recorded it as a non-finding observation. I
  follow the stricter reading so the records get reconciled in one pass; wave-uniform handling
  is controller territory (correction C-2).

## 6. Parse evidence (blocking) — PASS (reproduced)

VERIFICATION.md cardalog entry records: command `dune exec cardalog -- check <artifact>` (noted
as executed via `_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `cardalog check: CLOG-LC2-E-PARSE: …clog:119:46-119:46:
invalid character '['`.

My reproduction (the dispatch-named check, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.clog:119:46-119:46: invalid character '['
EXIT: 1
```

Byte-identical to VERIFICATION.md:28 and to the dispatch's expected first diagnostic line.
`.clog:119` is the `:- module(cu138_plutus_apps_use_case_escrow, [escrow_spend/1]).` line; my
`awk` confirms the `[` sits at column 46 — the locked-surface export list. Baseline confirmation:
the same route rejects the byte-locked fixture itself —

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT: 1
```

— matching HARNESS.md:74's recorded 2026-09-22 baseline, so the artifact's rejection stems from
locked-surface forms, not from an unsanctioned construct.

A6 determination: **both limbs hold** — (a) the rejected form is the sanctioned locked `module/2`
export list (fixture:1; every other form in the inventory is fixture/Phase-8/style-guide
sanctioned, §2); (b) the parse failure is reproduced and logged. The F-1 mode defect is invisible
to today's route (parse fails at `:119` long before any mode checking exists) and does not
undermine the parse evidence: **a6_confirmed = true**; the recording on ACCEPT-after-revise would
be **accepted-pending-route**. No builds run (per instruction, a missing/stale executable would
have been a finding — the installed binary was present and ran).

## 7. Exact corrections for the revise lane (round 1 of ≤2)

- **C-1 (F-1, class 2).** In `CU-138-plutus-apps-use-case-escrow.clog:150` change
  `:- argument(escrow_deadline/1, 1, integer, in).` to
  `:- argument(escrow_deadline/1, 1, integer, out).` — both clauses use the relation to
  instantiate `Deadline` (:188-189 feeding the declared-`in` carrier argument; :209-210 feeding
  the comparison, which CLG-07 requires ground). Model: CU-149 `.clog:205-207` with the
  identical clause shape at `:250-251`. Update the header comment at `:129-130` accordingly
  (the relation *produces* the deployment-fixed deadline: `out` and `semidet`, not "a
  deployment-parameter test consuming the time value: in and semidet"). No other declaration
  changes: `redeem_tag/refund_tag` are genuine `in` tests (arguments bound by
  `tx_redeemer_constr` first, :164-169 — the FC05 shape), `selected_redeem/selected_refund`
  are correctly `out`, and both carriers are genuine `in` tests once `Deadline` has a
  producer. Do NOT add a fact clause for `escrow_deadline/1` — the no-fabricated-literal
  posture (CLG-19(3)) is correct and must stay.
- **C-2 (F-2, class 5, minor).** Reconcile the translation date: artifact header `:10`
  (`2026-09-24`) vs SOURCE.md:12 (`2026-09-26`) — set one correct date or annotate the
  lane-authoring vs assembly distinction; coordinate with the controller for wave-uniform
  handling (CU-135's revise lane carries the identical correction; CU-136's dossier records
  the divergent non-finding reading).

Do NOT weaken any locked-surface form to satisfy the pre-lock route (A6); do not alter the
fail-closed Redeem posture, the carriers, the tag facts, or the net-relation records — all
verified faithful. The same mode correction likely applies campaign-wide to CU-136
(`.clog:147`, accepted unflagged) and CU-123 (`.clog:130`) — controller consistency item, not
part of this artifact's revise scope.

## 8. Checks run (all by me, this session)

1. `shasum -a 256` on the artifact → `c996ae9c…76cb` (= dispatch value).
2. `shasum -a 256` on the corpus source Escrow.hs → `90e45685…f371` (= dispatch/pin value);
   source then **read in full** (382 lines).
3. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md / locked fixture /
   sections/cardalog.md / REVIEW-RUBRIC.md / PHASE8-DESIGN-ACTIONS.html / FC05+FC06 dispatch →
   recorded in SHA256SUMS. Fixture hash `a806be07…` equals the style guide's pinned value
   (sections/cardalog.md:7-8).
4. `_build/install/default/bin/cardalog check <artifact>` from repo root → exit 1, diagnostic
   byte-identical to VERIFICATION.md:28 (§6).
5. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `invalid character '['` at 1:33 — pre-lock route baseline confirmed (HARNESS.md:74).
6. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git rev-parse HEAD` → `908fdbacc…`;
   `git status --porcelain -- <unit dir>` → empty.
7. `grep` of corpus catalogue `catalogue/tables/contract_catalogue.jsonl` for CC-0138 →
   "plutus-apps use case — Escrow" / Spending / IntersectMBO/plutus-apps confirmed; pinned
   checkout `LICENSE` read → Apache-2.0.
8. `grep -n "^before\|^after\|^lowerBound\|^upperBound"` on the corpus-pinned
   `IntersectMBO/plutus c3077e3665ff …/V1/Interval.hs` → `before` 425-426, `after` 430-431,
   `lowerBound` 298-299, `upperBound` 304-305 — the header's citations exact; definitions match
   the claimed readings.
9. Reads: locked fixture `family_vesting_claim.clog` (full); FC05 `dispatch.clog` and FC06
   `dispatch.clog` (targeted — dispatch idiom and `tx_redeemer_constr` modes verified); Phase 8
   authority LD-D1–LD-D4 sections (extracted text); style guide `sections/cardalog.md` (full);
   rubric (full); sibling artifacts CU-135/CU-136/CU-019/CU-123/CU-149 `.clog` (targeted reads +
   greps — mode conventions and carrier precedents verified); sibling W2-r1 dossiers
   CU-135-cardalog (REVISE, F-1/F-2 read in full) and CU-136-cardalog (ACCEPT, read in full).
10. Artifact legality sweeps (my greps): no defining clauses for `escrow_deadline/1`,
    `redeem_window_before_deadline_honoured/2`, `escrow_targets_met/1`; no `->`, `;`, `!`,
    `findall/bagof/setof/once/assert/retract/call`, Mercury `pred`/`::`, `pkh(`, block comments,
    or hex literals; the only `[` is `:119`; exactly two `escrow_spend/1` clauses;
    `export_validator` at `:124`; `awk` confirms `[` at line 119 column 46.

## What I did NOT check

- I did not run `dune exec cardalog -- check …` (the label form in VERIFICATION.md); I ran the
  dispatch-named underlying binary `_build/install/default/bin/cardalog check …` directly.
  VERIFICATION.md itself records the dune label was executed via the installed binary. No
  `dune build` / `make` of any kind, per instruction.
- The imported modules `cardano_plutus_v3` / `escrow_contributor_datum_v1` are not resolvable
  products at the base commit (CLG-15 records this campaign-wide; A6 pending-route covers it) —
  I did not attempt module resolution or any plan/compile route beyond the named `check`.
- The header's cross-unit gap citations to CU-005's BID and CU-123's NewBid legs were not
  individually re-read; the underlying capability gap itself (no upper-bound validity view) was
  verified directly from CLG-07/CLG-15, which is what the fidelity judgment rests on.
- The campaign ledgers (`coverage.jsonl`, `review-log.jsonl`, `units.jsonl`) do not exist
  anywhere under `lode/` (my `find`) — the CLG-19(2) lane-id/ledger match is not checkable in
  this repo; the sibling-header convention check was used instead.
- The other four language artifacts in this unit are out of scope (per-artifact review).
- The non-finite lower-bound behaviour of `tx_validity_start/2` (a transaction with no
  invalid-before) is not spelled by LD-D1/CLG-16; both the source (`before` on a NegInf lower
  bound is False — verified against the pinned Interval.hs ordering) and the artifact's
  relation-failure reading reject that class, so no acceptance divergence arises; noted for the
  record, consistent with the accepted sibling treatment of the same construction.
- No corpus code executed; the corpus tree was read-only throughout.

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider
per the user's 2026-09-24 third substitution (CLAUDE.md); review executed 2026-09-26; W2 review
round 1 (campaign plan T-21). Reviewer is not the author lane; no self-report seen.
