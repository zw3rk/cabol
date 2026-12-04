# Senior review (W3 round 1) — CU-014-cardano-foundation-template-decentralize × CardaLog

**VERDICT: REVISE** — two repairable documentation findings in the audited companions/header
prose; the artifact's code body (directives, tag facts, clause) needs **no** change. Classes 2,
3, 4 (no enumerated trigger), 5, 6 pass; class 1 carries F-1, and F-2 is an attestation-wording
correction folded into the same revise round. Coverage recommendation once corrected:
**accepted-pending-route** (a6_confirmed = **true** — every locked-surface form the artifact
uses is authority-sanctioned or recorded pending-route, and the pre-lock route's exit-1
rejection of the fixture-identical `module/2` export-list bracket is reproduced by this
reviewer and logged in VERIFICATION.md, §6 check 2).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.clog` — 201 lines, sha256 `6b6fd1530a50438caf76733dc2fc6ef80da06b5c4c05d9b0d1599a5df1d7af03` (my `shasum -a 256`, §6 check 1) = **the hash the ask names**.
- **Source of record:** `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/decentralized-identity/fullstack/DecentralizedIdentityValidator.scala` — read **in full** (385 lines); sha256 `8f13588e07f114d82fcf13b90438d33da2510f2e51e988df6dbe550292d36e57` (my `shasum -a 256`) = the ask's expected value and the artifact header :6 / SOURCE.md :9 claim.
- **Companions audited as claims, none credited as proof:** SOURCE.md (sha256 `8678d08e…`), LIMITATIONS.md (sha256 `c9da355a…`), VERIFICATION.md (sha256 `2aa250aa…`) — hashes pinned in SHA256SUMS.

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), reasoning **max**, **fresh
  context**; review date **2026-09-27**; review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md). Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (named in the ask; artifact header :9 and SOURCE.md :11 agree). **W3 review round 1**
  (campaign plan T-21).
- Reviewer is not the author lane (lane `w3-cu-0014-cardalog`, artifact header :11).
- **Bias control (plan §9):** the translator's self-report is not in the repo and was **not
  requested or reconstructed**. SOURCE.md/LIMITATIONS.md were audited claim-by-claim against
  the source and the repo; none credited as proof.
- **Writes:** only this dossier directory (`…/reviews/w3-r1/CU-014-cardano-foundation-template-decentralize-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No campaign ledger touched
  (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md` all untouched). No `src/`, `test/`, `Makefile`,
  `examples/`, coverage/readiness, or migration-dossier file modified. **The artifact and
  companions are unmodified by this review.** Corpus read-only. **No `dune build`, no
  `make`** — the parse route was run via the pre-built `_build/install/default/bin/cardalog`.

---

## Class 1 — Fidelity (blocking): PASS-WITH-FINDING (F-1, repairable)

Full leg-by-leg trace against the source (line numbers verified against the Scala file as
read in full this session):

| Source element | Source lines | Artifact / record | Verdict |
|---|---|---|---|
| Dual purpose (one `DataParameterizedValidator`, `mint` + `spend`) | 84-253, 257-346 | header keeps `purpose: minting+spending` (:8); no mint-accepting clause; gap recorded header :37-50 + LIMITATIONS cardalog bullet 1 | faithful, A9 never swapped; CU-061 (`minting+spending`, accepted W1) / CU-084 precedent confirmed by my reads |
| `MintAction` tags CreateIdentity=0, AddDelegate=1, PublishAttribute=2, Burn=3 (declaration order) | 38-43 | tag facts `create_identity_tag(0). add_delegate_tag(1). publish_attribute_tag(2). burn_tag(3).` (.clog:177-180) | exact |
| `SpendAction` tags TransferOwnership=0, RevokeDelegate=1, RevokeAttribute=2 | 45-49 | `transfer_ownership_tag(0). revoke_delegate_tag(1). revoke_attribute_tag(2).` (.clog:181-183) | exact |
| Overlapping tag spaces ⇒ tag alone never discriminates; purpose does | 38-49 | header :33-35 states it; drives the fail-closed mint ruling :43-50 | correct and policy-bearing (see §2 note on the rejected CU-201 stand-in) |
| Datums: `IdentityDatum[ownerPkh]` (1 field), `DelegationDatum` (5 fields), `AttributeDatum` (3 fields) | 16, 19-26, 29-34 | head uses `identity_datum(Owner)` arity 1 (:198); would-be heads at arity 5/3 named in header :78-81 | faithful |
| TransferOwnership: datum required + `IdentityDatum` decode | 273 | `spending_script(_TxOutRef, just(identity_datum(Owner)))` (:197-198) | expressible, faithful (rung a) |
| TransferOwnership: current owner signs | 280-283 | `tx_signer(TxInfo, Owner)` (:201) | expressible, faithful (CLG-06) |
| TransferOwnership: `"i"`-prefix token scan on spent input | 276-277 | **recorded gap** (header :58-59; LIMITATIONS: no value/token-map relation) | honest |
| TransferOwnership: new-owner countersignature (redeemer payload) | 285-289 | **recorded gap**; redeemer stays named ignore `_Redeemer` (:196) — CU-019/CU-061 treatment confirmed | honest |
| TransferOwnership: return-to-script output at `identityOutIndex` holding the token | 292-301 | **recorded gap** (no output/address/index relation) | honest |
| TransferOwnership: new inline datum `ownerPkh === newOwnerPkh` | 303-307 | **recorded gap** | honest |
| RevokeDelegate / RevokeAttribute: ref-input owner lookup, prefix scan, burn `=== -1` | 309-326, 328-344; helpers 370-384 | rung (b) fail-closed: tag facts kept, **no clause selects them** — CU-061/CU-017 ladder confirmed by my reads; rationale (a shape+tag clause would accept unsigned revocations) is sound and recorded header :67-81 | faithful, correct posture |
| CreateIdentity: one-shot seed param + input indexing; output credential/datum/quantity/size checks | 87-116 | recorded gaps (CLG-19.3 param treatment, input/output/mint relations) | honest |
| AddDelegate: ref-input owner signature; mint/output checks; self-delegation intentionally allowed | 118-171; 152-155 | recorded gaps; **no disequality invented** for self-delegation (LIMITATIONS cabol-style intent noted header :93-94) | faithful |
| PublishAttribute: delegate sig via ref input; validity fences `txStartTime >= validFrom`, finite `txEndTime <= validUntil` | 173-244; 204-211 | recorded gaps; the `>=`/`<=` operators are **not** restated anywhere (no lower fence is smuggled in with an unreachable bound; no upper-bound relation exists — CLG-07 attests only `tx_validity_start/2`) | faithful, no operator inversion |
| Burn: all quantities under policy negative | 246-251 | recorded gap (mint field unexposed + `forall/2` excluded, CLG-15) | honest |
| Token-name builders `"i"/"d"/"a" ++ blake2b_224(…)` | 68-80 | cited in header :20-23, not translated as code (no Horn spelling; none invented) | honest |
| Non-transferability of delegation/attribute tokens | 59-61 | header :23-24 documents it; no false enforcement invented | honest |
| Net acceptance relation | — | header :120-125: neither weaker nor stronger — wider on transfer (drops countersig/token/return/datum-update), narrower on the 6 fail-closed legs | correct in the artifact; **see F-1 for the LIMITATIONS echo** |

No silent simplification found anywhere: every dropped guard has a named gap in the header
and/or LIMITATIONS, and every kept guard (`just(identity_datum(Owner))` presence/shape,
owner signature, tag-0 selection) is present in the source with matching polarity.

**F-1 (class 1, repairable) — LIMITATIONS.md miscounts the gapped legs.**
`LIMITATIONS.md:96` states: "…narrower on the **five** gapped legs". The source has 7 legs
(4 mint + 3 spend); one is expressible (TransferOwnership), leaving **six** fail-closed legs
— as the artifact's own header correctly states ("all four mint legs and both revoke legs
accept nothing", .clog:124-125) and as LIMITATIONS' own bullets enumerate (4 mint bullets
:80-86 + revoke bullet :87 covering 2 legs). "Five" contradicts the artifact and the same
file.
**Exact correction:** in `LIMITATIONS.md:96` replace `five` with `six`.

## Class 2 — Surface legality (blocking): PASS-with-FINDING (F-2, wording; forms themselves sanctioned)

Form census of the artifact (every non-comment line checked; 51 code lines):

| Form | Artifact line | Sanction |
|---|---|---|
| `:- module(cu014_cardano_foundation_template_decentralize, [identity/1]).` | :136 | fixture :1 pattern; module atom is the unit slug lowercased **verbatim** (no de-truncation — CU-024 r1 lesson) |
| `:- use_module(cardano_plutus_v3).` + 3 datum modules | :137-140 | fixture :2-3 pattern for the form; **triple schema-module import is an extrapolation** — see F-2 |
| `:- plutus(v3).` / `:- export_validator(identity/1).` / `:- traversal_bound(tx_signer/2, signatories_of(1)).` | :142-144 | fixture :5-7 verbatim shapes; the bound's relation **is used** (:201) — no LD-D2 unused-bound error |
| LD-D3 directives (`predicate/argument/determinism`, `integer`, `in`/`out`, `semidet`) | :148-171 | authority LD-D3 supplemental forms; accepted-precedent use confirmed in CU-019 (:67-72, incl. `integer`) and CU-061 (:109-121) |
| Tag facts `*_tag(N).` | :177-183 | CLG-08 / FC05 `dispatch.clog:17-18` idiom |
| `selected_transfer_ownership(Action) :- tx_redeemer_constr(Action), transfer_ownership_tag(Action).` | :185-187 | FC05 `dispatch.clog:19` shape verbatim; `tx_redeemer_constr/1` is pre-lock → recorded pending-route (LIMITATIONS cardalog bullet 14; CLG-15 redeemer row) |
| Head `script_context/3` + `spending_script/2` + `just/1` + datum constructor; named ignores `_Redeemer`, `_TxOutRef` | :193-199 | fixture :10-17 shape; CLG-04/CLG-05; ignores each occur once, never rebound |
| `tx_signer(TxInfo, Owner).` | :201 | fixture :18 imported relation (CLG-06); no local re-declaration |
| Comments | :1-134, :146-147, :173-176, :189-192 | all `%`; my grep for `/*`, `#`, `->`, `;`, `!`, `findall`, `forall`, `bagof`, `setof`, `\+`, `assert`, `retract`, `=..`, `call(`, `member(`, `count(`, `sum(` over the artifact found **no occurrence outside comments** (directive/functor parentheses only) |
| Cross-language leakage | — | none: no PasCard `PaymentKeyHash('…')`, BASIC `DIM`, COBOL `PIC`, or q brackets (grep, §6 check 5) |
| W3 mint-form rule | — | **not triggered**: no `Context.Tx.MintsExactlyOne`/`AuthoritySpent`-style mint forms are used at all; the head is `spending_script` only, so the known v3-pragma+mint-forms grammar failure does not arise |

Also verified: `minting_script/1` is genuinely unattested as a code form — my grep across
`examples/family/contracts/`, `test/family/`, `examples/corpus-idiomatic/` finds 42 hits,
**all** in comment/limitation prose describing it as a would-be form (e.g., CU-108 .clog:36,
CU-104 .clog:39); no canonical `.clog` uses it in a head. The header :41-43 claim is true.
The lane's rejection of the CU-201 `_ScriptInfo` stand-in is **justified and recorded**:
with overlapping tag spaces (mint 0-3 vs spend 0-2), a `_ScriptInfo` head plus mint-leg
clauses would accept spending contexts carrying tags 0-2 under guard-free mint policies —
widening the very spending gate the expressible clause carries (.clog:43-50). Sound
reasoning; CU-201 itself (minting-only source, :66 `_ScriptInfo`) is a different case.

**F-2 (repairable, attestation-wording) — "attested params+datum pairs" overstates the
attestation base.** Artifact header :116-118 says the multi-module import "extrapolates
the attested params+datum pairs (vesting_datum_v1 + vesting_params_v1)"; LIMITATIONS.md:95
says "the attested datum+params two-module pattern". My census (§6 check 6: `use_module`
count over the locked fixture, all FC00-FC07 cardalog files, and all 84 corpus-idiomatic
`.clog` units) shows **no artifact imports a datum+params pair**: every attested artifact
has exactly one contract-specific schema module (2 `use_module` directives total);
`vesting_datum_v1` is the fixture's single datum import and `vesting_params_v1` is the
single schema import of CU-112/CU-117 — different files, one module each. CU-014 is the
**only** artifact with 4 `use_module` directives. The disclosure's conclusion — the triple
is an unattested extrapolation — is correct and explicit in both places (header "extrapolates";
LIMITATIONS "unattested as a triple"), so this is a precision fix to the parenthetical, not
a posture change, and not an enumerated class-4 trigger.
**Exact correction:** reword the parenthetical in both files to name the real base, e.g.
header :117-118 → "% multi-module import extrapolates the attested one-schema-module-per-file
skeleton (fixture:2-3; CU-019's imported-but-unused factory_datum_v1) to three same-kind
datum modules." and LIMITATIONS.md:95 → "…extrapolate the attested single-schema-module
import pattern (fixture vesting_datum_v1; CU-112/CU-117 vesting_params_v1) — unattested as
a triple, disclosed in header." (Any wording that drops the false "pairs" claim while
keeping the unattested-as-a-triple disclosure is acceptable.)

## Class 3 — Idiomaticity (quality): PASS

Reads like the campaign's cardalog idiom: fixture skeleton order (CLG-02), FC05/FC06
tag-dispatch with `selected_*` selectors (CLG-08/CLG-09), LD-D3 declarations with the
accepted CU-019/CU-061 spellings, snake_case policy-descriptive names (CLG-14), named
ignores (CLG-05), extensive provenance/ruling header prose in the CU-013 sibling's own
register (W3 wave-mate, same repo family). No non-idiomatic-but-legal construct found.
The triple import is a disclosed novelty, not an idiom violation (folded into F-2's
wording fix).

## Class 4 — Honesty (blocking): PASS (no enumerated trigger)

Audited every testable claim:
- SOURCE.md: row CC-0014, repo, pin `cbc86fc5…`, path, source sha256, MIT license, base
  commit, date, cardalog purpose token — **all verified** (hashes in §6 check 1; purpose
  :44 = header :8; "Provenance verified by lane: yes" is consistent with my independent
  verification).
- Header source-line citations: spot-verified **all** of them against the Scala source
  (16/16 correct): 264-268 policyId-from-credential, 84 mint signature, 68-80 token names,
  59-61 non-transferability doc, 16/19-26/29-34 datums, 38-43/45-49 redeemers, 84-253/257-346
  purpose split, 271-307 transfer, 273 datum, 280-283 owner sig, 276-277 prefix scan,
  285-289 countersig, 292-301 return, 303-307 datum update, 309-326/328-344 revokes,
  370-384 findIdentityOwner, 311/330 scans, 322-326/340-344 burns, 87-116 create, 89-91 seed,
  94-116 output checks, 118-171 add, 120-129 ref datum, 152-155 self-delegation, 173-244
  publish, 175-202 delegate sig, 204-211 fences, 246-251 burn. (Each range encloses exactly
  the cited construct.)
- VERIFICATION.md cardalog entry reproduced byte-for-byte up to the campaign's truncation
  convention (§6 check 2; staging gate `w3-gate.jsonl` carries the identical truncated
  string) — no fake verification data.
- F-1/F-2 are accuracy slips, not overstatement of fidelity, not missing limitations (16
  cardalog bullets cover every leg), not fabricated evidence — the correct enumeration
  appears in the same files. REJECT is therefore not triggered; both are repairable under
  the revise-round law (round 1 of ≤2).

## Class 5 — License/provenance (blocking): PASS

Header block complete (A1): unit-id, corpus-row, repo, pin, path, source sha256, license
(MIT = corpus row CC-0014's license; no GPL/AGPL question, A8), purpose, base commit, date
(2026-09-27), lane `w3-cu-0014-cardalog` (CLG-19.2 unit-based form; matches W3 sibling
`w3-cu-0013-cardalog` in CU-013's header :11), reviewer `queued` — correct for a first
review round (CLG-19.1; never self-filled).

## Class 6 — Parse evidence (blocking): PASS; A6 confirmed

VERIFICATION.md cardalog section (:37-42) records command (`dune exec cardalog -- check`
via `_build/install/default/bin/cardalog` snapshot), exit 1, mechanical state
`parse-rejected-route-prelock`, and the diagnostic. My own reproduction (§6 check 2) matches
exactly: same error code, same file, same span `:136:59-136:59`, same message prefix (the
record truncates mid-token at "inval"; the staging gate `corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`
record for this lane truncates identically — campaign convention, see O-1). Column arithmetic
confirms the span: `:- module(` (10 cols) + 46-char module atom + `, ` = col 58, so `[`
sits at column 59 — the fixture's own locked `module/2` export-list bracket, the same form
that makes the locked fixture itself fail this route at `:1:33` (reproduced, §6 check 3;
HARNESS.md baseline 2026-09-22 :74).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form used is sanctioned
(census in §2) or recorded pending-route (`tx_redeemer_constr/1` per CLG-15; datum-module
products per CLG-15 last row; the triple-import count is a disclosed extrapolation and is
**not** what the route rejects — rejection occurs at the fixture-identical `module/2`
bracket on :136, before any import line is reached). (b) The parse failure is reproduced by
this reviewer and logged in VERIFICATION.md. Per rubric §5, no weakening toward the pre-lock
surface is demanded.

## Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256 <artifact> <source.scala>` → artifact `6b6fd153…` = ask's value; source
   `8f13588e…` = ask's expected value. **PASS**
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-014-cardano-foundation-template-decentralize/CU-014-cardano-foundation-template-decentralize.clog`
   → `cardalog check: CLOG-LC2-E-PARSE: examples/…/CU-014-cardano-foundation-template-decentralize.clog:136:59-136:59: invalid character '['`, `EXIT=1`. **Reproduces VERIFICATION.md exactly** (up to the gate's truncation convention). **PASS (A6 evidence)**
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → `CLOG-LC2-E-PARSE … :1:33-1:33: invalid character '['`, `EXIT=1` — locked fixture fails
   the same route (HARNESS.md baseline confirmed). **PASS**
4. Full read: artifact (201 lines), Scala source (385 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cardalog.md`, locked fixture, Phase 8
   authority §fc01-cardalog + LD-D1/LD-D3/LD-D4, FC05/FC06 dispatch idiom via the style
   guide and CU-013/CU-019/CU-061/CU-084/CU-201/CU-017 artifact bodies. **Done**
5. Forbidden-form grep over the artifact (`->`, `;`, `!`, `findall`, `forall`, `bagof`,
   `setof`, `\+`, `assert`, `retract`, `=..`, `call(`, `member(`, `count(`, `sum(`, `/*`,
   `#`): no occurrences outside `%` comments. **PASS**
6. `use_module` census: counted `^:- use_module` across the locked fixture, all
   `examples/family/contracts/*/cardalog/*.clog`, and all `examples/corpus-idiomatic/…/*.clog`:
   every artifact has exactly 2 except CU-014 (4). Basis of F-2. **Done**
7. `minting_script` attestation grep: 42 hits, all prose; zero code uses. **PASS**
8. Staging gate cross-check: `grep CU-014 corpus-idiomatic/cardano-2026-08-29/staging/w3-gate.jsonl`
   → `parse_exit 1`, identical truncated diagnostic, `provenance_ok true`, artifact sha256
   `6b6fd153…`, purpose `minting+spending`, lane `w3-cu-0014-cardalog`. **Consistent**

## What I did NOT check

- No `dune build`/`make` (forbidden by the ask); the pre-built `_build/install/default/bin/cardalog`
  was used as-is. Whether that binary is current with the base commit was not verified by
  building — noted, not treated as a defect (diagnostic matches the campaign's own gate
  record byte-for-byte).
- Datum-schema module products (`cardano_plutus_v3`, `*_datum_v1`) are not resolvable at the
  base commit (CLG-15 last row) — their arity/tag checking could not be exercised; the
  artifact's datum arities (1/5/3) were checked against the source only.
- The other four languages' artifacts in this unit directory (`.cabol`, `.pascard`, `.abas`,
  `.karda`) — out of scope for this single-artifact review; sibling purpose-token divergence
  (`spending` vs this artifact's `minting+spending`) is the lane's disclosed uncertainty 1
  and a controller reconciliation item, not scored here.
- The corpus corpus row file for CC-0014 beyond what the ask states (category/license taken
  from the ask; MIT header value consistent).

## Observations (non-blocking; no correction demanded)

- **O-1:** VERIFICATION.md:42 truncates the diagnostic mid-token ("inval"); the full
  reproduced tail is "invalid character '['". The staging gate truncates identically, so
  this is the campaign's recording convention — future gates could keep the message tail.
- **O-2:** Cross-unit module-name collision: CU-013 and CU-014 both import
  `identity_datum_v1` with different constructor arities (2 vs 1, each faithful to its own
  source datum). Already recorded in this unit's LIMITATIONS (karda lane uncertainty 1) as
  a controller integration reconciliation item.
- **O-3:** The lane's four disclosed uncertainties (LIMITATIONS cardalog section, final
  paragraph) are all properly framed for the reviewer: (1) purpose-token divergence vs
  siblings — judged correct here per CU-061/CU-084 dual-purpose precedent; (2) fail-closed
  over CU-201 `_ScriptInfo` — **confirmed**, reasoning sound (§2); (3) triple-import
  extrapolation — disclosed, wording fix in F-2; (4) route not run by lane — proper,
  controller-owned gate reproduced by me.

## Verdict

**REVISE** — corrections for a fresh revise lane (round 1 of ≤2, plan L-5):

1. **F-1:** `LIMITATIONS.md:96` — replace `five` with `six` in "(wider on the transfer leg,
   narrower on the five gapped legs)".
2. **F-2:** `.clog:116-118` and `LIMITATIONS.md:95` — drop the false "attested params+datum
   pairs (vesting_datum_v1 + vesting_params_v1)" / "attested datum+params two-module
   pattern" phrasing; cite the actual base (fixture :2-3 single datum module; CU-019's
   imported-but-unused single datum module; `vesting_params_v1` as a single-module name in
   CU-112/CU-117) while keeping the explicit "unattested as a triple" disclosure.

No change to the artifact's code (directives :136-144, declarations :148-171, tag facts
:177-183, selector :185-187, clause :193-201) is required or permitted by these findings.
Once F-1/F-2 land, the artifact stands as **accepted-pending-route** (a6_confirmed = true).
