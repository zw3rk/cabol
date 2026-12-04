# VERDICT: REVISE — CU-038-cardano-foundation-template-upgradable-p × cardalog (W1 review round 1)

Two recording findings (F-1, F-2) against explicit style-guide "must state"/"note in
LIMITATIONS.md" clauses (CLG-17, CLG-12). **Both corrections land only in the unit's
`LIMITATIONS.md` cardalog section; the artifact `.clog` itself needs no change** — its
syntax, fidelity, honesty, provenance, and parse evidence are otherwise clean, and its
sha256 (`f6777ac4…`) stays valid through the revise. `a6_confirmed: true` (all locked-surface
forms authority-sanctioned; route rejection reproduced and logged). On completion of F-1/F-2
the artifact is recordable as **accepted-pending-route** (A6).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh.
- Review date: 2026-09-22 (ask-pinned reviewer identity date; session executed 2026-09-23 local).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 review round 1 (campaign plan T-14/T-21). No earlier review round exists for this
  unit: `grep -rl CU-038 reviews/pilot-r1/ reviews/pilot-r2/` → empty; `reviews/w1-r1/` contains
  only the current round's dossiers. Header `reviewer: queued` is therefore correct (CLG-19.1).
- Reviewer ≠ author; the translator self-report was not in the repo and was not requested or
  reconstructed (plan §9 bias control). SOURCE.md/LIMITATIONS.md treated as controller-assembled
  claims to audit, credited as proof only where independently verified below.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog`
- sha256 verified this session: `shasum -a 256 <artifact>` →
  `f6777ac416073f9cf6f050d19dfc06711aa23a58ed90817d7ccf5e16b2e6540a` — **matches** the ask and
  `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` line 93 (`artifact_sha256`).
- Corpus source read in full (105 lines) and hash-verified this session:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`
  → `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — **matches** the row of
  record (units.jsonl line 33: CC-0038, MIT, same repo/commit/path/sha256) and the artifact header.

## Findings (blocking — exact corrections for the revise lane)

### F-1 — CLG-17 net-acceptance-relation sentence missing from the LIMITATIONS cardalog section

- **Evidence:** CLG-17 (`lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md:398-411`):
  "Every LIMITATIONS language section **must state** the net acceptance relation against the
  source — weaker / stronger / 'neither weaker nor stronger'… DON'T: leave a leg's direction
  implicit, or claim fail-closed without the net relation sentence." Same requirement in the
  umbrella `STYLE-GUIDE.md:389` and `:764-768` (CU-017 model sentence).
  The unit's `LIMITATIONS.md` cardalog section (lines 40-48) claims "Call leg fail-closed
  (CLG-17(b))" (line 40) and "Upgrade leg strictly wider" (line 41) — both leg directions are
  accurate (independently re-derived, see class 1 below) — but the section contains **no
  consolidated net-relation sentence and no cross-reference** to the one the artifact header
  carries (`.clog:79-83`: "Net acceptance relation (CLG-17): neither weaker nor stronger than
  the source overall — strictly wider on the Upgrade leg…, strictly narrower on the Call leg…").
- **Sibling bar:** same-wave CU-037 cardalog section complies via explicit cross-reference
  (`CU-037-…/LIMITATIONS.md:43`: "net relation per CLG-17 stated in the artifact header:
  neither weaker nor stronger overall…"); pilot-accepted CU-017 carries the model sentence
  (`CU-017-…/LIMITATIONS.md:48`). CU-038's section is the only one of the three without a
  section-side statement. The rule was forced in by pilot round-1 review (F-2/C3) precisely for
  this failure mode, so it is enforced here.
- **Exact correction (revise lane — edit only the cardalog section of
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/LIMITATIONS.md`;
  do not touch the `.clog`):** append the bullet
  `- Net acceptance relation (CLG-17): neither weaker nor stronger than the source overall — strictly wider on the Upgrade leg (gapped shared and continuation guards), strictly narrower on the Call leg (fail-closed); as stated in the artifact header (.clog:79-83).`

### F-2 — CLG-12 supplemental-form note missing from the LIMITATIONS cardalog section

- **Evidence:** CLG-12 (`sections/cardalog.md:275-293`): the `:- predicate/argument/determinism`
  directive declarations are "authority-sanctioned supplemental forms, not fixture-attested;
  **note that in LIMITATIONS.md when used**." The artifact uses them (`.clog:104-112` for
  `call_tag/1`, `upgrade_tag/1`, `selected_upgrade/1`) and dispatches over `tx_redeemer_constr/1`
  (`.clog:118`), which CLG-15's table records as attested only on the pre-lock example surface.
  The LIMITATIONS cardalog section's only covering phrase is "the locked forms themselves are
  accepted-pending-route (A6)" (line 47) — it never names the directive forms or
  `tx_redeemer_constr/1` as supplemental/pre-lock-attested-not-fixture-attested; that disclosure
  lives only in the artifact header (`.clog:41-43`, "pending-route on the locked surface (CLG-15)").
- **Sibling bar:** CU-037 cardalog section has the explicit bullet
  (`CU-037-…/LIMITATIONS.md:44`: "Redeemer tag dispatch (tx_redeemer_constr + LD-D3
  predicate/argument/determinism directives) is pre-lock attested only — pending-route on the
  locked surface (CLG-15)"); CU-017's pilot-accepted section notes both
  (`CU-017-…/LIMITATIONS.md:37`).
- **Exact correction (same file, same section):** append the bullet
  `- Redeemer tag dispatch (tx_redeemer_constr/1 + the LD-D3 predicate/argument/determinism directive forms) is pre-lock-attested / authority-sanctioned supplemental only, not fixture-attested — pending-route on the locked surface (CLG-12, CLG-15).`

## Non-blocking notes (controller — integration gate, no revise action)

- **N-1 lane id and date skew (controller-pinned, wave-wide; S-9 precedent).** Header
  `lane: w1-cc-0038-cardalog` (`.clog:11`) vs `coverage.jsonl:93` `"lane": "w1-cu-038-cardalog"`;
  header `date: 2026-09-22` (`.clog:10`) vs SOURCE.md "Translation date: 2026-09-23" and
  coverage `"date": "2026-09-23"` (authoring commit `6697c680e` is dated 2026-09-23 13:03 +0900).
  CLG-19.2 prefers unit-based lane ids matching coverage.jsonl. Census this session: **34/34**
  W1 `.clog` headers carry `w1-cc-NNNN-cardalog` and `date: 2026-09-22` — a controller-pinned
  work-order field transcribed verbatim (CU-037's lane uncertainties state: "The header lane
  token w1-cc-0037-cardalog follows this ask verbatim; CLG-19.2 prefers unit-based wave- ids").
  Precedent: pilot-t17 **S-9** (`reviews/pilot-t17/REVIEW.md:424-427`) confirmed the identical
  header-vs-coverage skew and assigned it to the integration gate ("keep it at the integration
  gate"), and CU-041 was ACCEPTed r1/r2 carrying it. Recorded here for the same reconciliation;
  not charged to this artifact.
- **N-2 datum field-type convention not in the LIMITATIONS section (parity, optional).** The
  `ValidatorHash`→family-script-hash / `PubKeyHash`→payment-key-hash typing of `proxy_datum/2`
  is recorded in the header (`.clog:85-88`, "CU-037 sibling convention") but the section lacks
  CU-037's "an unattested surface type" nuance (`CU-037-…/LIMITATIONS.md:45`). May be folded
  into the F-2 bullet at the revise lane's discretion.
- **N-3 dispatch observation.** At review time `reviews/w1-r1/` holds CU-038 dossiers for
  adabasic, cardalog, karda, pascard — none for the cabol sibling artifact. Controller-side
  dispatch bookkeeping; outside this review's scope.

## Six-class scoring

### 1. Fidelity (blocking) — PASS

Full trace of the source (`UpgradeableProxyValidator.scala`, read in full this session); every
policy-bearing element is translated or recorded — no silent simplification found:

| Source element | Source line(s) | Disposition | Record |
|---|---|---|---|
| `ProxyDatum(logicHash, owner)` field order | :26 | `proxy_datum(_LogicHash, Owner)` head, source order | `.clog:132`, header :85-88 |
| `ProxyRedeemer` enum Call/Upgrade(newLogicHash) | :28-31 | `call_tag(0). upgrade_tag(1).` declaration-order derivation, disclosed as not executed | `.clog:114-115`, header :35-43 |
| `datum.getOrFail.to[ProxyDatum]` (MissingDatum) | :49 | `just(proxy_datum(…))` head; Nothing → ordinary clause failure | `.clog:132`, header :69-70 |
| `redeemer.to[ProxyRedeemer]` | :50 | tag-only dispatch; payload not decoded | `.clog:117-119`, LIMITATIONS:46 |
| `findOwnInputOrFail(ownRef)` | :51 | dropped, recorded | LIMITATIONS:45 |
| single-proxy-input count (double satisfaction) | :53-59 | dropped, recorded | LIMITATIONS:42, header :59-61 |
| continuation-output same-address filter | :61-65 | dropped, recorded | LIMITATIONS:43 |
| inline-datum requirement on continuation | :67-69 | dropped, recorded | LIMITATIONS:43 |
| value preservation | :71-74 | dropped, recorded | LIMITATIONS:44 |
| Call: withdrawal from `ScriptCredential(d.logicHash)` | :79-80 | fail-closed — no clause selects `call_tag` | `.clog:101-103,114`, LIMITATIONS:40 |
| Call: continuation-datum equalities | :83-84 | subsumed by fail-closed; recorded in header | header :48-50 |
| Upgrade: `tx.isSignedBy(d.owner)` | :88 | **kept exactly**: `tx_signer(TxInfo, Owner)`, Owner bound to datum field 2 | `.clog:135` |
| Upgrade: continuation-datum equalities | :91-92 | dropped, recorded | LIMITATIONS:41 |
| error-message strings | :95-104 | diagnostics, no on-chain counterpart; recorded | LIMITATIONS:48 |
| purpose | :41-48 (`spend` only) | `spending_script/2` head; `purpose: spending` | `.clog:131`, header :29-33 (A9) |

Posture judgments independently re-derived and confirmed accurate: on the Upgrade leg every
source acceptance (datum present + Constr 1 + owner signature + all structural guards) implies
artifact acceptance, and the artifact also accepts owner-signed spends lacking continuation/value
guards → **strictly wider**, as claimed (header :65-67). On the Call leg the artifact rejects
every Constr-0 spend where the source conditionally accepts → **strictly narrower**, as claimed.
Overall "neither weaker nor stronger" (header :79-83) is correct. The Call-leg fail-closed choice
is the CLG-17(b) rung (accepting the bare tag would let anyone spend the proxy UTxO — the leg's
only security is the inexpressible withdrawal check, header :50-52) and follows the
pilot-accepted CU-017 pattern (`deposit_tag(0).` fact at CU-017 `.clog:52`, no selecting clause —
verified this session); the Upgrade expressible-subset choice is the CLG-17(a) default and
matches same-template sibling CU-037's recorded posture (CU-037 `.clog:49-65` — verified).
Redeemer order claim cross-checked against the CU-022 precedent the header cites: CU-022
`.clog:19-20` records the identical Scalus declaration-order convention. Unknown-constr
redeemers (≥2) reject in both source (FromData failure) and artifact (no tag match) — equivalent.

### 2. Surface legality (blocking) — PASS on syntax; F-1/F-2 are the class-2 recording findings

Every construct is sanctioned; nothing invented; no cross-language leakage:

- Header: 12 consecutive `%` keys in exact template order (`.clog:1-12`;
  `WORK-ORDER-TEMPLATE.md:100-113`), percent-comments only (CLG-01).
- Directive skeleton verbatim from the locked fixture: `module/2` → `use_module(cardano_plutus_v3)`
  → `use_module(proxy_datum_v1)` → blank → `plutus(v3)` → `export_validator(proxy_spend/1)` →
  `traversal_bound(tx_signer/2, signatories_of(1))` (`.clog:93-99` vs
  `test/family/locked_fc01/family_vesting_claim.clog:1-7`; fixture sha256 recomputed this session
  = `a806be07…`, matching `sections/cardalog.md:7`) — CLG-02. No invented directives; single module.
- Entry head: `script_context/3` + `spending_script/2` + `just/1` + imported-datum functor
  `proxy_datum/2` — the fixture's exact schema pattern (fixture:10-17; LD-D1; CLG-03/CLG-04).
  Purpose stated structurally in the head, not by name or declaration.
- Named ignores `_Redeemer`, `_TxOutRef`, `_LogicHash` — each occurs once (no rebinding), schema
  positions still checked (CLG-05, LD-D1 at `PHASE8-DESIGN-ACTIONS.html:795-798`). `_LogicHash`
  is not policy-bearing in the translation: its only source uses (:79,:83,:91) are all
  untranslated and recorded (header :69-72).
- Local helper declarations use the LD-D3 Prolog-shaped directive triple
  (`:- predicate/argument/determinism`, `.clog:104-112`; authority
  `PHASE8-DESIGN-ACTIONS.html:815-842`), with modes matching the accepted CU-017 spelling
  (tag facts `integer, in, semidet`; selectors `integer, out, semidet` — CU-017 `.clog:36-50`).
  Imported `tx_signer/2` and the exported entry are correctly **not** re-declared (LD-D3).
- Tag-fact dispatch `selected_upgrade(Action) :- tx_redeemer_constr(Action), upgrade_tag(Action).`
  is the FC05 idiom verbatim in form (`examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog:20`;
  CLG-08). No cut, `->`, `;`, negation, `findall/3`, `forall/2`, aggregates, or dossier-draft
  forms anywhere (CLG-08/CLG-11/CLG-15) — full-file read confirms.
- No pseudo-imports, no host-language lines, no embedded UPLC (A7); `proxy_datum_v1` follows the
  fixture's `vesting_datum_v1` per-contract datum-module pattern (CLG-02; CLG-15 last row —
  unresolvable at base, disclosed pending-route, header :88-91).
- `traversal_bound` matches the relation actually used (`tx_signer/2` in `.clog:135`) — no unused
  bound (LD-D2).
- Route behavior was **not** used as the legality test (ask §2): the artifact exits nonzero on
  today's pre-lock route, which is expected locked-surface evidence (A6), not a defect.

### 3. Idiomaticity (quality) — PASS, no findings

Reads as the locked fixture extended by the accepted CU-017/CU-037 dispatch idiom: fixture
indentation of the head (`.clog:127-133` mirrors fixture:10-17), one `%` line per comment
(CLG-01), snake_case policy-descriptive names (`proxy_spend`, `call_tag`, `upgrade_tag`,
`selected_upgrade`, module `cu038_cardano_foundation_template_upgradable_p` — CLG-14, CLG-02),
uppercase meaningful variables, `name/arity` indicators throughout. Comments explain the
fail-closed Call leg at the dispatch site (`.clog:101-103`) as CU-017/CU-037 do.

### 4. Honesty (blocking) — PASS

Every testable claim audited against reality; none false, none overstated, no fake verification
data:

- VERIFICATION.md cardalog entry (command, exit 1, `parse-rejected-route-prelock`, diagnostic
  `…clog:93:59-93:59: invalid character '['`) — **reproduced byte-identically this session**
  (see class 6). Column 59 independently confirmed as the `[` of the module export list on
  `.clog:93`; no `[` occurs earlier in the file.
- Header claim "fixture family_vesting_claim.clog:14 attests spending_script" — fixture:14 read: ✓.
- Header claim "HARNESS.md baseline 2026-09-22, exit 1 CLOG-LC2-E-PARSE" — `HARNESS.md:74`: ✓.
- Header claims of CU-022 / CU-017 / CU-037 precedents — each verified in the cited files: ✓
  (class 1 evidence above).
- LIMITATIONS "check not run by this lane (controller verifies)" is consistent with lane law
  (WORK-ORDER-TEMPLATE L-4: "Lanes do not run builds or parse commands") and with the
  controller-run coverage row — no self-reported parse data to distrust.
- Constr numbering and datum-field typing are explicitly labelled as declaration-order
  derivations, not executed encoders (header :35-37; LIMITATIONS:50) — honest per the
  never-execute-corpus-code law.
- Leg-direction and net-relation claims re-derived independently (class 1): accurate.
- The two source-side date/lane skews found (N-1) are controller-pinned fields, uniform across
  34/34 W1 artifacts — transcription, not fabrication.

### 5. License/provenance (blocking) — PASS with note N-1

A1 header complete: all 12 keys, consecutive, exact template order, correct comment prefix `%`.
Values cross-checked against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` line 33:
unit-id ✓, corpus-row CC-0038 ✓, repo `cardano-foundation/cardano-templates` ✓, commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓, path ✓, source-sha256 ✓ (independently recomputed),
license **MIT** ✓ (no GPL/AGPL issue, A8), purpose `spending` = source's only purpose ✓ (A9),
base-commit `2c2700dc…` = campaign pin ✓, `reviewer: queued` ✓ (round 1; CLG-19.1 — correct, a
reviewer id here would have been wrong). Lane/date skew: see N-1 (S-9 precedent → integration
gate, not per-artifact REVISE).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the mechanical gate completely (command, exit, state, first diagnostic).
Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog:93:59-93:59: invalid character '['
EXIT=1
```

— identical to VERIFICATION.md:28 and coverage.jsonl:93 (`parse_exit: 1`,
`parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`). Matches the HARNESS baseline
failure class for the locked fixture itself (`1:33 invalid character '['`). No dune build or
make was run (barred); the pre-existing binary behaved exactly as the baseline documents.

## A6 determination — CONFIRMED (true)

(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture, the Phase 8
authority (fc01-cardalog LOCKED section; LD-D1/LD-D2/LD-D3), or the style guide (CLG-01..CLG-15),
as itemized in class 2 above; the rejection stems from the pre-lock route's inability to lex the
fixture-sanctioned `[` export list, not from any unsanctioned construct. (b) The parse failure is
reproduced this session and logged in VERIFICATION.md and coverage.jsonl. Both A6 conditions of
rubric §5 hold → on completion of F-1/F-2 the artifact qualifies as **accepted-pending-route**;
it must not be weakened to satisfy the pre-lock route.

## Checks run (this session)

1. `shasum -a 256` artifact + corpus source `.scala` → both match records of record.
2. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic reproduced verbatim.
3. Full read: source `.scala` (105 lines), artifact `.clog` (135 lines), SOURCE.md,
   LIMITATIONS.md (all five language sections), VERIFICATION.md.
4. Full read: `REVIEW-RUBRIC.md`, `sections/cardalog.md`, `HARNESS.md`, locked fixture
   (+ its sha256 recomputed = `a806be07…`, matching sections/cardalog.md:7),
   `FC05-vault-claim-cancel/cardalog/dispatch.clog`; PHASE8-DESIGN-ACTIONS.html sections
   `fc01-cardalog` (:369-409) and LD-D1..LD-D4 (:771-863).
5. Ledger cross-checks (read-only): `units.jsonl:33` (CC-0038 row), `coverage.jsonl:91-95`
   (CU-038 rows; lane ids, diagnostics, hashes).
6. Precedent verification: CU-017 `.clog:36-57` + LIMITATIONS cardalog section (directive forms,
   `deposit_tag(0).` with no selector, net-relation model sentence, CLG-12 note); CU-022
   `.clog:19-20` (Scalus declaration-order convention); CU-037 `.clog` header/body + LIMITATIONS
   cardalog section (UPDATE posture, withdrawal gap record, directive bullet, net-relation
   cross-reference, lane-token disclosure); CU-041 `.clog` header + body (accepted-r1/r2 pattern,
   same lane-id/date skew).
7. Census: `grep '^% lane:' / '^% date:'` over all `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`
   → 34/34 `w1-cc-NNNN-cardalog`, 34/34 `date: 2026-09-22`.
8. Prior-round check: `grep -rl CU-038` over `reviews/pilot-r1/`, `reviews/pilot-r2/` → empty.
9. `git log` on the unit directory (authoring commit `6697c680e`, 2026-09-23) — read-only.
10. pilot-t17 `REVIEW.md` S-9 (:424-427) and verdict/structure survey — precedent calibration.

## What I did NOT check

- No `dune build`, no `make`, no test suite (barred by the ask). The `cardalog` binary under
  `_build/install/default/bin/` was used as found; its build freshness vs the base commit was
  not independently verified (its behavior matches the HARNESS baseline exactly).
- Scalus `ToData` enum derivation was not verified against an executed encoder (corpus code is
  never executed); the declaration-order reading is standard Scala-enum/Plutus derivation and is
  disclosed as a derivation in the records.
- Whether `cardano_plutus_v3`/`proxy_datum_v1` will resolve as products post-base — out of scope;
  that is precisely the disclosed pending-route state (CLG-15 last row).
- The sibling `.abas`/`.cabol`/`.karda`/`.pascard` artifacts of this unit (other reviewers);
  cross-language posture reconciliation (PAS-20-style) is the controller's integration task.
- `campaign.lock.json`, `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md` were not read
  (ledger-avoidance); the S-9 precedent text was taken from the pilot-t17 review dossier.
- No corpus code was executed; no writes outside this dossier directory; no ledger, src/, test/,
  Makefile, examples/, or migration-dossier file was modified.
