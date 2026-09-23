# Senior review (W1 round 1) — CU-040-cardano-foundation-template-vault-scalus × cardalog

**VERDICT: REVISE** — two blocking findings with exact corrections: **F-1** (class 2 surface
legality: the four tag-fact `:- argument/4` declarations say mode `out` where every sanctioned
model says `in`, and the actual call consults them with a bound argument) and **F-2** (class 1
recording / CLG-17: the net acceptance relation is labelled "weaker" while the artifact's own
text describes an incomparable relation, and the LIMITATIONS cardalog section carries no
section-level net-relation sentence). Non-blocking corrections ride with them: **F-3**
(undisclosed `vault_datum_v1` name coincidence with sibling CU-039), **F-4** (idiom/documentation
notes). Controller-side advisory, not for the revise lane: **F-5** (systemic header↔ledger
lane-token divergence). Classes 4 (honesty), 5 (license/provenance) and 6 (parse evidence)
**PASS**; class 1 passes on substance (every dropped source condition is specifically recorded;
no silent simplification) with F-2 as its recording defect. No class-4 REJECT trigger fires —
§6 records why that was considered deliberately.

**a6_confirmed: false.** Limb (b) passes fully: the route rejection is reproduced byte-identical
to VERIFICATION.md and is the pre-lock baseline (the rejected token `[` is the locked fixture's
own `module/2` export-list syntax, the same token that sinks the fixture at 1:33). Limb (a) fails
while F-1 stands: the ask certifies a6 "only if every locked-surface form the artifact uses is
authority-sanctioned", and the four tag-fact mode declarations contradict LD-D3's
declarations-describe-instantiation contract and the uniform sanctioned shape (30/30 sibling
declarations `in`). The defect is intrinsic to the locked-surface declaration block, not a route
gap; the fix is four one-word edits (§9). After F-1 lands, limb (a) can be certified on recheck.
Under this REVISE no `accepted` / `accepted-pending-route` row may be written in any case
(A11/A12 are the controller's, after a revise round).

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog`
  — 140 lines / 7230 bytes (my `wc -l -c`), sha256 `36f03a3642037e59c05060a81d9106c9e6079eab46e8b08ef091602ab9f5f8b9`
  (my `shasum -a 256` run, §10 check 2) = the hash the ask names = artifact-level hash in
  `coverage.jsonl:103` (CU-040/cardalog row).
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala`
  — 257 lines, read **in full** this session; sha256 `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc`
  (my run) = the ask's expected value = SOURCE.md:9 = artifact header line 6 = `units.jsonl:35`
  CC-0040 `source_sha256`.
- **Companions audited (none credited as proof):** `SOURCE.md` (46 lines), `LIMITATIONS.md`
  (92 lines), `VERIFICATION.md` (43 lines) — all read in full; every testable claim re-derived
  from the artifact, the pinned source, the pinned scalus library copy, the style authorities,
  the ledgers (read-only) and my own gate run (§6, §10).
- **Corroborating corpus material (read/hashed only, never executed):** pinned scalus
  `ea3f939bdc3b` — `v1/Contexts.scala` (`isEntirelyAfter` definition), `v3/Validator.scala`
  (purpose dispatch), `uplc/builtin/Data.scala` + `ToDataMacros.scala` (enum→Constr derivation),
  and the pinned repo's `LICENSE` (MIT).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning
  **xhigh**; review date **2026-09-22** per the ask (this dossier file was written 2026-09-23
  local KST; every command quoted ran in this same session). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (= `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json:campaign_base_commit`,
  re-read this session; `git cat-file -t` → `commit`). Campaign plan T-14/T-21, W1 review round 1.
- Reviewer is **not** the author (plan I-6/L-5). The translator's self-report is not in the repo
  and was **not** requested or reconstructed (bias control, plan §9); SOURCE.md/LIMITATIONS.md
  were treated as controller-assembled claims and audited, not credited.
- **Writes:** only this dossier directory (`…/reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`,
  `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was created, modified or
  staged — all were **read only**. No `src/`, `test/`, `examples/`, `Makefile`,
  `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, Stage-0/migration dossier or
  `locked-surface-migration-2026-09-14/` file was touched. **No `dune build`, no `make`**; the
  gate used the pre-existing installed binary. Nothing inside the corpus root was written; no
  corpus code was executed. Ephemeral captures went to `/tmp` (outside the repo):
  `/tmp/phase8.txt` (tag-stripped authority text), `/tmp/cu040-check.{out,err}`, `/tmp/fc01-check.{out,err}`.

## 1. Authorities used (read this session; digests verified)

| Authority | Digest I computed | Matches |
|---|---|---|
| `test/family/locked_fc01/family_vesting_claim.clog` (LOCK, 20 lines, read in full) | `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` | `campaign.lock.json:locked_fixture_digests` and `sections/cardalog.md:7` |
| `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | `campaign.lock.json:phase8_authority_digest` |
| `lode/language-family/corpus-translation-2026-09-17/sections/cardalog.md` (CLG-01…CLG-19, v1.1) | `f1a90c6ba75cfc1082bcd9b159b37f45e9715143d7c4fc3dbb587eb0686719a7` | — (read in full; rule ids cited below) |

Also read in full: `REVIEW-RUBRIC.md`; the canonical examples the artifact cites —
`FC05-vault-claim-cancel/cardalog/dispatch.clog` (:5-23), `FC03-multisig-threshold/cardalog/port.clog`
(:3-13), `FC06-htlc-hashlock/cardalog/dispatch.clog` (:5-24) and `refund.clog` (:1-12); the
pilot precedent dossier `reviews/pilot-r1/CU-017-cardano-foundation-template-escrow-aiken-cardalog/REVIEW.md`
(in full) and `reviews/pilot-t17/REVIEW.md` (targeted grep: F-2/C3 net-relation handling, :260-261);
accepted sibling artifacts CU-017 (post-revise, coverage: ACCEPT pilot r2), CU-041 (ACCEPT pilot r1),
CU-005 directives (ACCEPT pilot r2, targeted grep); W1 sibling CU-022 `.clog` (in full; round-1
concurrent — corroborating house style only, not authority) and CU-039 `.clog` (targeted grep:
datum-module name). `HARNESS.md:25,42,74` (cardalog route table + baseline). Product tree,
read-only greps: `src/cardalog/fc05_dispatch_family.ml`, `fc06_dispatch_family.ml`,
`cardano_relations.ml`, `cardalog_tooling.ml`.

## 2. License / provenance (class 5) — **PASS**, one controller advisory (F-5) + one note

**A1 header block: complete and correctly ordered.** Artifact lines 1-12 carry the twelve A1
tokens in the campaign's order, byte-shaped like the accepted CU-041/CU-017 headers:
`unit-id` (1), `corpus-row` (2), `source-repo` (3), `source-commit` (4), `source-path` (5),
`source-sha256` (6), `license` (7), `purpose` (8), `base-commit` (9), `date` (10), `lane` (11),
`reviewer` (12).

| Field | Artifact | Verified against | Result |
|---|---|---|---|
| unit-id | `CU-040-cardano-foundation-template-vault-scalus` | `units.jsonl:35` `unit_id`; directory name | ✓ |
| corpus-row | `CC-0040` | `units.jsonl:35` `contract_id`/`row_number: 40`; ask | ✓ |
| source-repo / -commit / -path | `cardano-foundation/cardano-templates` / `cbc86fc5d5a25daece94666a9e6f1c48368c1c72` / `vault/fullstack/VaultValidator.scala` | `units.jsonl:35` `source{repo,commit,path}`; file exists at that path under the pinned commit dir | ✓ |
| source-sha256 | `95e48a9f…94bc` | my `shasum -a 256`; `units.jsonl:35`; SOURCE.md:9; ask | ✓ |
| license | `MIT` | `units.jsonl:35` `license: "MIT"`; pinned repo `LICENSE` line 1 = `MIT License`, line 3 = `Copyright (c) 2025 Cardano Foundation` (my `head -3`) | ✓ — A8 not triggered (no GPL/AGPL) |
| purpose | `spending` | source is a Plutus V3 spending validator (`override def spend`, VaultValidator.scala:66-79; scalus `v3/Validator.scala:15-29` dispatches `SpendingScript → spend`) — **A9 preserved**, no purpose swap; the head matches only `spending_script/2` (§3) | ✓ |
| base-commit | `2c2700dcc…c36f` | `campaign.lock.json:campaign_base_commit`; `git cat-file -t` → `commit` | ✓ |
| date | `2026-09-22` | house-wide: all 34 corpus-idiomatic `.clog` headers carry `2026-09-22` (my grep census); SOURCE.md:12 says "Translation date: 2026-09-23" = the controller's assembly date (W1 authoring commit `6697c680e` landed 2026-09-23 13:03 +0900). Consistent campaign convention, not an artifact defect — noted for the controller only | ✓ / note |
| lane | `w1-cc-0040-cardalog` | `coverage.jsonl:103` says `"lane": "w1-cu-040-cardalog"` → **F-5**, systemic (below) | advisory |
| reviewer | `queued` | `review-log.jsonl` has 80 rows, **none** mentioning CU-040 (my grep); `coverage.jsonl:103` `"review": "queued (W1 round 1)"` → round 1, so `queued` is the correct value per the ask and CLG-19(1) (never self-fill) | ✓ |

**F-5 (class 5, controller advisory — do not spend a revise round on it).** Header
`w1-cc-0040-cardalog` vs ledger `w1-cu-040-cardalog`. The divergence is **systemic**: all 24 W1
`.clog` headers use `w1-cc-NNNN-cardalog` while every W1 coverage row uses `w1-cu-NNN-cardalog`
(my two grep censuses, §10 check 13) — the identical pattern the pilot review recorded as F-5
(headers `pilot-cc-NNNN`, ledger `pilot-cu-NNN`; pilot-r1 CU-017 dossier §9 F-5: "systemic …
pick one convention and reconcile ledger ↔ headers campaign-wide, not per artifact"). CLG-19(2)
retires CC-row-based header ids, yet the W1 asks evidently pinned row-based tokens (the karda
sibling's LIMITATIONS note records "follows this ask's w1-cc-0040-karda"). Reconciliation is a
campaign-wide controller action, not this artifact's.

**A7:** pure `.clog`; no host-language code, no embedded UPLC, no expected-answer tables; the
two `use_module/1` imports follow LOCK:2-3 exactly; `vault_datum_v1` is a CLG-15-sanctioned
per-contract datum-module name (last table row: "named as locked-surface imports but not yet
resolvable product libraries at the campaign base commit → A6 accepted-pending-route applies").
I confirmed non-resolution myself: `grep -rn "cardano_plutus_v3\|vault_datum_v1" src/cardalog/`
→ no match (§10 check 12). LIMITATIONS:44-45 and the header :29-33 disclose this.

## 3. Fidelity (class 1) — substance **PASS**; recording defect **F-2** (blocking, rides)

### 3.1 Trace, source → artifact (line numbers on both sides)

| `VaultValidator.scala` | Artifact / record | Status |
|---|---|---|
| 14-22 `State(owner, recoveryKey, status, amount, waitTime, finalizationDeadline)` | head `vault_datum(Owner, _RecoveryKey, status_pending, Amount, _WaitTime, FinalizationDeadline)` (:128-133) — six fields, source order; header :16-21 documents the module contract incl. pkh typing of the two ByteString key fields (source wraps them in `v1.PubKeyHash` at :113/:168 — my read ✓; "as CU-041 does" ✓ CU-041 header :47-50) | ✓ faithful |
| 25-29 `enum Action` (Deposit, InitiateWithdrawal, FinalizeWithdrawal, Cancel) | tag facts `deposit_tag(0). initiate_withdrawal_tag(1). finalize_withdrawal_tag(2). cancel_tag(3).` (:109-112), declaration order | ✓ — encoding **verified** against the pinned scalus derivation: `Data.scala:27` "Sum types use Constr with constructor index as tag"; `ToDataMacros.scala:202` `typeSymbol.children.zipWithIndex`, `:246-270` `findADTConstrIndex` = index in the sealed base's children list. The lane's uncertainty ("not verified against Scalus derive output") is hereby resolved: declaration-order ordinals are correct |
| 31-33 `enum Status` (Idle, Pending) | `status_pending` atom in the datum field position (:130); `status_idle` named in the module contract (header :31-32); same derivation → Idle=Constr 0, Pending=Constr 1 | ✓ (enum-typed datum field unattested → recorded A6, LIMITATIONS:44) |
| 64-79 `spend` dispatch; 72 `d.getOrFail(NoDatumExists)`; scalus `v3/Validator.scala:15-29` purpose gate (non-spending → trait defaults `fail("Empty Validator.…")`; only `spend` is overridden here) | `spending_script(_TxOutRef, just(…))` head (:127-133): non-spending purpose or `Nothing` datum = ordinary clause failure (CLG-03/LD-D1); header :26-28 | ✓ — **A9 purpose preserved** |
| 73-78 `redeemer.to[Action] match` (4 arms) | four tag facts; one dispatch clause `selected_finalize_withdrawal/1` (:116-118); Deposit/InitiateWithdrawal/Cancel keep tag facts with **no selecting clause** → those redeemers always reject (:114-115 comment; LIMITATIONS:38-40) | ✓ structure present; posture recorded (see 3.2) |
| 81-103 **Deposit** (11 checks: own-input :82; exactly-one vault output :84→:200; owner/recoveryKey preserved :85→:213-214; output-to-own-address :86→:195; ADA-only :89; ADA strictly added :91; entire-vault-spent :92→:191; newDatum amount/waitTime/deadline/status equalities :94-102) | fail-closed; LIMITATIONS:38 (+ :43 ADA-only subsumed); header :51 | ✓ recorded — every one of these checks reads outputs/values/continuation-datums; none has an attested locked or pre-lock relation (CLG-15 rows: no output-datum/value/negation constructs). Count "11" is a defensible tally (11-12 depending on double-counting the own-input lookup); the substantive claim — none expressible — holds per check |
| 105-144 **InitiateWithdrawal** (status Idle :106-109; owner signature :112-115; vault output census :117-124; value conservation :127-130; deadline = finite validity **upper** bound + waitTime :132-137; newDatum Pending + deadline equality :138-143) | fail-closed; LIMITATIONS:39; header :52, :46-49 | ✓ recorded — upper-bound read has no relation at all (CU-022's identical record: "no relation at all, locked or pre-lock"); deadline addition has no attested arithmetic; output-datums uncheckable |
| 146 **finalize**: `datum.status.isPending` | `status_pending` head pattern (:130) — non-Pending datum fails the head = reject | ✓ exact |
| 148 `tx.validRange.isEntirelyAfter(finalizationDeadline)` | `tx_validity_strict_after(FinalizationDeadline)` (:136) | ✓ — semantics **verified** against the pinned scalus: `v1/Contexts.scala:250-259` — finite inclusive lower arm `time < fromTime` (⇔ `fromTime > time`), exclusive arm `time <= fromTime` (⇔ effective `fromTime+1 > time`), non-finite → `false`. That is exactly the CLG-16 strict-family reduction; CLG-16 sanctions `tx_validity_strict_after/1` as a strict spelling (pre-lock attested FC06 `dispatch.clog:24` — my read: `fc06_refund(…) :- …, tx_validity_strict_after(Deadline).` ✓; product mode `(Integer, In) Semidet` at `src/cardalog/fc06_dispatch_family.ml:119` — the artifact's head-grounded argument satisfies `In`) |
| 149-150 `findOwnInputOrFail` + `requireEntireVaultIsSpent` (own-input lovelace == datum.amount, :188-192) | own-input existence absorbed by the `spending_script/2` head; the lovelace equality **omitted**; LIMITATIONS:41 ("under-drains accepted, net weaker"); header :69-70 | ✓ recorded — no own-input value relation is attested anywhere (LOCK, FC00-FC07, CLG-15 table) |
| 152-153 `findOwnOutputsByCredential(...).size == 0` (no return to vault) | **omitted**; LIMITATIONS:42 (no script-output enumeration, no negation — CLG-15 row 3: negation unattested); header :70-71 | ✓ recorded |
| 154-157 `ownerOutputs.size > BigInt(0)` | `count(tx_output(Owner, _), OwnerOutputCount), 1 <= OwnerOutputCount` (:137-138) — FC03 `port.clog:13` idiom (`count(present(_), Count), 2 <= Count`) | ✓ equivalent over integer counts; keeps the amount=0 corner faithful (a sum-only rendering would not) |
| 158-160 `totalToOwner = Σ getLovelace; totalToOwner >= datum.amount` | `sum(tx_output(Owner, Paid), Paid, TotalToOwner), TotalToOwner >= Amount` (:139-140) — FC05 `dispatch.clog:22` idiom, variable reuse included | ✓ (credential-vs-pkh nuance recorded, LIMITATIONS:50) |
| 163-184 **Cancel** (recoveryKey signature :167-170; Pending :172; vault preservation :174-183: same owner/recoveryKey, amount, output lovelace == amount, Idle, waitTime) | fail-closed; LIMITATIONS:40; header :53-55 | ✓ recorded |
| 219-256 ~30 inline error-string constants | no message channel on this surface; rejection = ordinary clause failure (header :27-28 maps the rejection path, CLG-03) — but the cardalog record never explicitly maps the error strings, unlike CU-022's header :28-30 and the unit's own adabasic/karda/pascard sections (LIMITATIONS:17, :66, :87) | ✓ behaviorally faithful; **F-4c** documentation note |

### 3.2 Posture ladder (CLG-17) — rungs correctly taken and justified

- Three legs fail-closed on the CLG-17(b) rung, in the exact sanctioned shape ("tag fact kept,
  no clause selects it" — CLG-17 names this as the CU-017 cardalog RecipientDeposit posture;
  CU-005's accepted WITHDRAW leg is the same shape). I independently verified the justification
  against the source: accepting **Deposit** with zero expressible checks lets anyone spend the
  vault arbitrarily (open drain); accepting **InitiateWithdrawal** on its expressible subset
  (owner signature + Idle — expressible, but the header's :44 "empty expressible subset" phrase
  is loose here; the operative justification :46-49 is correct) lets the writer choose any
  output datum, i.e. any `finalizationDeadline`, defeating the wait that the source's upper-bound
  derivation exists to enforce (source comment :132-135) **and** drain the vault at initiate
  (value conservation :127-130 unenforceable); accepting **Cancel** on its subset
  (recovery-signature + Pending) lets the recovery key drain instead of preserve (source
  :174-183 unenforceable). Each is an "unverified state transition" in CLG-17(b)'s sense. ✓
- **Finalize** takes the CLG-17(a) expressible-subset rung with both omissions recorded and
  justified (:150, :152-153). ✓
- Header :36-37 correctly cites CLG-08 for the tag-fact dispatch and CLG-15 for the pending-route
  module; :71-73 correctly justifies omitting the fixture's `traversal_bound(tx_signer/2, …)`
  line — no clause consults `tx_signer/2` (the source finalize leg signs nothing — my read of
  :146-161 confirms) and "Unknown, duplicate, **unused**, or contradictory bounds are located
  errors" (LD-D2, verbatim from the authority). ✓

### 3.3 F-2 — the net acceptance relation is mislabelled (BLOCKING, rides with F-1)

Set-theoretic fact from the trace above: the artifact accepts **only** finalize-shaped spends,
as a strict superset of the source's finalize leg (under-drains and return-to-vault txs are
accepted here, rejected by the source — LIMITATIONS:41-42 say so themselves), while every
source-accepted Deposit/InitiateWithdrawal/Cancel is rejected here. So the relation is
**incomparable** — "neither weaker nor stronger" in CLG-17's trichotomy (weaker would require
accepting everything the source accepts; stronger would require rejecting everything the source
rejects; neither holds).

- Artifact header :75-76 labels it "**weaker**" — and the very next sentence contradicts the
  label: "Every source-accepted Deposit, InitiateWithdrawal and Cancel is rejected here, and
  finalize accepts transactions the source would reject…". The description is accurate; the label
  is not.
- LIMITATIONS cardalog section (:38-48) carries **no section-level net-relation sentence**, which
  CLG-17 (v1.1) explicitly requires: "Every LIMITATIONS language section must state the net
  acceptance relation against the source — weaker / stronger / 'neither weaker nor stronger'".
  Its three leg entries end "— net weaker than source" / "— net weaker" (:38, :39, :40); read as
  describing the artifact those tags are direction-inverted (a fail-closed leg rejects what the
  source accepts = stronger on that leg); read as describing the *hypothetical* unverified
  acceptance they are correct but ambiguous. The finalize-omission tags (:41, :42) are correct.
- Sanctioned model: the accepted CU-017 cardalog artifact, post-revise (:71-75) — "Net
  acceptance is **neither weaker nor stronger** than the source: the RecipientDeposit leg rejects
  where the source conditionally accepts, while fully-signed spends that omit the inexpressible
  value and isolation conditions are accepted where the source rejects them…" — which CLG-17
  names as "the pilot's model sentence", forced in by round-1 review "after a false fail-closed
  claim" (pilot-t17 REVIEW.md:260-261, r1 F-2/C3). CU-040's shape is the same mixed shape.

**Why this is REVISE-class, not a class-4 REJECT** (deliberate classification, per the pilot
precedent): no limitation is missing (every dropped condition has a specific entry), no
verification data is fabricated (§7 reproduces it byte-identical), and fidelity is not overstated —
the label errs toward *under*-claiming the artifact's strictness while the adjacent prose
discloses the full picture. The pilot r1 review faced the identical defect class (a false
direction claim with disclosed facts) and recorded it as a blocking correction riding with the
revise, explicitly not a REJECT trigger (pilot-r1 CU-017 dossier §6: "What *is* blocking-class is
the mischaracterisation of the net effect (F-2) … I record F-2 as a correction that rides with
F-1 rather than as a REJECT trigger"). Exact corrections in §9.

### 3.4 F-3 — `vault_datum_v1` name coincidence with sibling CU-039, undisclosed (non-blocking, rides)

CU-039 (vault, aiken twin; W1 sibling) imports **the same module name** with a different
contract: `:- use_module(vault_datum_v1).` carrying `vault_datum/1` = `{lock_time: Int}`
(CU-039 `.clog`:73-74, :86, :170) — while CU-040's `vault_datum_v1` carries `vault_datum/6`
(header :29-33). Both are unresolvable placeholders at base (recorded), and distinct arities are
distinct predicates, so nothing breaks mechanically today; but when datum-module products land,
one shared `vault_datum_v1` cannot serve both contracts without reconciliation, and CU-040's
cardalog record never mentions the coincidence. The unit's own **adabasic** section shows the
risk was known in-unit: "USES StateV1 is a campaign datum-module stand-in … deliberately
distinct from sibling CU-039's WithdrawDatumV1" (LIMITATIONS:16). Accepted precedent for the
lawful handling is CU-041's header :50-53, which *discloses* its coincidence with the locked
fixture's `vesting_datum_v1` ("coincides with the locked FC01 fixture's import, whose own datum
is two-field"). Correction in §9.

## 4. Surface legality (class 2) — **FAIL on one item (F-1)**; everything else sanctioned

Mechanical scan (python, §10 check 11): 140 lines, no tabs, no trailing whitespace; every
comment is a `%` line (CLG-01); non-ASCII = 11 EM DASHes, all inside `%` header comments —
consistent with accepted siblings (CU-017: 1, CU-041: 6; fixture: 0) and no ASCII rule exists
in `sections/cardalog.md` → no finding. Functor inventory over non-comment lines:
`module/2, use_module/1, plutus/1, export_validator/1, predicate/1, argument/4, determinism/2,
script_context/3, spending_script/2, just/1, vault_datum/6, status_pending (atom), *_tag/1 ×4,
selected_finalize_withdrawal/1, tx_redeemer_constr/1, tx_validity_strict_after/1, tx_output/2,
count/2, sum/3, vault_spend/1` — **no invented syntax**, no Mercury `pred … is …` lines, no
`; ! -> \+ not/1 once/1 findall/3 forall/2 bagof/3 setof/3 assert/1 retract/1 call/1 =..`, no
foreign-language spelling, no dossier-draft forms (CLG-08/11/12/15 DON'Ts; python scan found
zero hits in code lines).

| Form (artifact line) | Sanction |
|---|---|
| `%` provenance block first (1-12), then the technical banner (14-83) modelled on FC05 `dispatch.clog:1-4` / LOCK:9 (it reuses the fixture sentence "The head exposes the complete outer V3 path used by this validator", :26) | CLG-01 ✓ |
| `:- module(cu040_cardano_foundation_template_vault_scalus, [vault_spend/1]).` (85) — unit-id snake_case, first directive, one module per file | LOCK:1, CLG-02/14 ✓ |
| `:- use_module(cardano_plutus_v3).` (86) then `:- use_module(vault_datum_v1).` (87) — relations module then contract datum module, LOCK's order; blank separator (88); `:- plutus(v3).` (89); `:- export_validator(vault_spend/1).` (90) | LOCK:2-6, CLG-02/03, CLG-15 last row ✓ |
| no `traversal_bound/2` line | LD-D2 unused-bound rule; justified at :71-73 and LIMITATIONS:46 ✓ (but see F-4b on the tx_output enumeration note) |
| LD-D3 directive block (92-106): `:- predicate/1`, `:- argument/4`, `:- determinism/2` for five local helpers; imported relations **not** re-declared; LIMITATIONS:47 notes "authority-sanctioned supplemental forms, not fixture-attested" as CLG-12 requires | CLG-12 ✓ form; **✗ mode value → F-1** |
| tag facts (109-112) + `selected_finalize_withdrawal(Action) :- tx_redeemer_constr(Action), finalize_withdrawal_tag(Action).` (116-118) | CLG-08, byte-shaped on FC05 `dispatch.clog:17-21` ✓ |
| nested head `vault_spend(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vault_datum(…)))))` (123-134) — indentation and argument order structurally identical to LOCK:10-17; arities context 0/3, Spending 1/2, Just 0/1 per LD-D1; `status_pending` constructor atom in a datum field position extends the sanctioned constructor-pattern idea one level (CU-017's accepted head matches datum *variants* `initiation/2`/`active_escrow/4` in the same position); unattested-ness recorded (LIMITATIONS:44, :50) | CLG-03/04/05, LD-D1, CU-017 precedent ✓ |
| named ignores `_Redeemer`, `_TxOutRef`, `_RecoveryKey`, `_WaitTime` — none reused, none policy-bearing (the policy-bearing fields Owner/Amount/FinalizationDeadline are bound); bare `_` only inside the count goal (:137), the FC03 `count(present(_), Count)` shape | CLG-05 ✓ |
| body: `tx_validity_strict_after(FinalizationDeadline)` — datum-bound (ground) argument before the check, CLG-07's grounding discipline, CLG-16 strict family; `count(…) , 1 <= OwnerOutputCount`; `sum(…), TotalToOwner >= Amount` — comparisons after grounding, literal-on-left as FC03:13 | CLG-07/11/16, FC06:24, FC03:13, FC05:22 ✓ |
| pre-lock pending-route relations `tx_redeemer_constr/1`, `tx_output/2`, `count/2`, `sum/3`, `tx_validity_strict_after/1` — each attested pre-lock (FC05:6,11,20-22; FC03:13; FC06:11,24), each present in the product's family ports (`fc05_dispatch_family.ml:244,421`, `fc06_dispatch_family.ml:114,119`), and the CLG-11-required pending-route note is in LIMITATIONS:45 | CLG-11 caveat, CLG-15 ✓ |

### F-1 — tag-fact argument modes declared `out`, must be `in` (class 2, BLOCKING — the REVISE driver)

Artifact :92-103 declares all four tag predicates as:

```prolog
:- argument(deposit_tag/1, 1, integer, out).              % :93
:- argument(initiate_withdrawal_tag/1, 1, integer, out).  % :96
:- argument(finalize_withdrawal_tag/1, 1, integer, out).  % :99
:- argument(cancel_tag/1, 1, integer, out).               % :102
```

Every sanction points the other way:

1. **Usage contradicts the declaration.** The only consulted tag fact is called with an
   *instantiated* argument: `selected_finalize_withdrawal(Action) :- tx_redeemer_constr(Action),
   finalize_withdrawal_tag(Action).` (:116-118) — `tx_redeemer_constr` has mode `(Integer, Out)`
   (pre-lock FC05 `dispatch.clog:6`; product `fc06_dispatch_family.ml:114`), so `Action` is bound
   before the tag call. LD-D3 (authority, verbatim): "`in` and `out` describe argument
   instantiation … The checker validates both declarations." A declaration that misdescribes the
   instantiation is exactly what that validation rejects; it is also false determinism under the
   generator reading (`deposit_tag(X)` has exactly one solution — det, not the declared semidet;
   the semidet reading is only true for `in`-mode test use).
2. **The pre-lock attestations of this very idiom declare `in`:** FC05 `dispatch.clog:7-8`
   `pred claim_tag(integer::in) is semidet.` / `pred cancel_tag(integer::in) is semidet.`; FC06
   `dispatch.clog:7-8` identical.
3. **Every accepted in-campaign model declares `in`:** CU-005 `.clog`:43/46/49 (ACCEPT pilot r2 —
   including `withdraw_tag`, a tag fact *never consulted*, exactly CU-040's deposit/initiate/cancel
   situation), CU-017 `.clog`:37/40/43 (ACCEPT pilot r2; this is the artifact CLG-17 holds up as
   the fail-closed model), CU-019 `.clog`:65 (ACCEPT pilot r1).
4. **The campaign-wide census is unanimous:** across all 34 corpus-idiomatic `.clog` files, the
   tag-fact declarations are `integer, in` in **30 of 30** declarations outside CU-040 (pilot and
   W1 siblings alike, e.g. CU-022:91/94, CU-039:98/101/104, CU-061:109-115); CU-040's four `out`
   declarations (:93/:96/:99/:102) are the sole deviation (§10 check 13). Meanwhile its
   `selected_finalize_withdrawal/1` `out` (:105) **matches** every sibling — the defect is
   confined to the tag facts.

This is not what today's route rejects (the route dies at the `[` on line 85, the fixture's own
export-list token), but it is a locked-surface declaration defect the post-lock checker would
reject on LD-D3 grounds — so it blocks class 2 and, per the ask's strict conjunction, blocks
a6_confirmed until fixed. Correction: four one-word edits (§9 C-1).

## 5. Idiomaticity (class 3) — strong; two notes (F-4)

The head block is a byte-structural copy of LOCK:10-17 with the six-field datum swapped in; the
dispatch layer is FC05's idiom verbatim; the aggregate layer is FC03/FC05's verbatim; naming is
CLG-14-clean (lowercase snake_case module/predicates, policy-descriptive `vault_spend`,
`selected_finalize_withdrawal`, meaningful uppercase variables, `name/arity` indicators); the
banner follows the accepted CU-041/CU-022 density and cites its rule ids. Notes, both
non-blocking:

- **F-4a.** `TxInfo` is bound in the head (:125) but consumed by no goal — the pending-route
  relations here take no TxInfo argument (`tx_validity_strict_after/1` per FC06:11/24;
  `count/sum` over `tx_output/2` per FC03/FC05). No accepted precedent binds an unconsumed
  `TxInfo` (CU-005/CU-017/CU-019/CU-022/CU-041 all feed it to `tx_signer/2` or
  `tx_validity_start/2`). Legal (the authority's rejection list covers "unbound input, unsafe
  negation, false determinism, or an enumeration without an explicit bound" — not unused named
  variables; LD-D1 only notes singleton *warnings* are suppressed for `_Foo`), but the CLG-05
  spelling for a semantically-named ignore is `_TxInfo`. Either rename, or keep `TxInfo` and add
  a one-line header note that the pending-route relation shapes take no TxInfo argument today
  and the locked product's shapes may consume it (§9 C-4a).
- **F-4b.** The count/sum enumerations walk `tx_output/2` with no contract-level
  `traversal_bound/2`. That omission is forced at base — LD-D2 sanctions a structural bound only
  for `signatories_of(1)` resolving to `tx_signer/2`, so any invented bound term would be an
  "unknown bound" located error and CLG-15 forbids inventing syntax; the product resolves
  `tx_output` bounds internally (`fc05_dispatch_family.ml:421`; `cardalog_tooling.ml:793`
  `plan.bounds.tx_output`). LIMITATIONS:45 covers the constructs as pending-route, but the
  bound question itself is not spelled out the way the `tx_signer/2` omission is (:46, header
  :71-73). Add one explicit LIMITATIONS sentence (§9 C-4b) so the record states why no bound
  line exists for the aggregate enumerations.

## 6. Honesty (class 4) — **PASS**; claim-audit table; why no REJECT trigger fires

Every testable claim in the three companions and the artifact header was re-derived (§3, §10):

| Claim | Test | Result |
|---|---|---|
| SOURCE.md:3-12 row id, title, category Wallet/custody, wave W1, repo, pin, path, source sha256, license MIT, base commit | `units.jsonl:35`; my `shasum`; `campaign.lock.json`; corpus `LICENSE`; `waves/W1-selection.md:58` | ✓ all correct |
| SOURCE.md:33 "Provenance verified by lane: yes" (cardalog) | the header values and both file hashes are correct, which is what the claim asserts | ✓ consistent with reality |
| VERIFICATION.md:25-28 command / exit 1 / `parse-rejected-route-prelock` / diagnostic | my run (§7): exit **1**, diagnostic **byte-identical** (python `==` → True); `coverage.jsonl:103` carries the same exit/state/diagnostic and `gate_verdict: "OK"`, `state: "mechanical-gate-passed"` | ✓ **no fabricated or altered data** (and unlike the pilot's truncated CU-017 row, this diagnostic is recorded whole, tail `"invalid character '['"` included) |
| Header :16-24 datum/redeemer encodings and every line citation (66-79, 14-22, 72, 113/168, 31-33, 25-29) | my full read of the source + the scalus derivation macros (§3.1) | ✓ all accurate |
| Header :51-57 leg line-ranges (81-103, 105-144, 163-184, 146-161) and :59-73 finalize mapping citations (148, 157, 158-160, 150, 152-153, 132-135) | my read of the source, line by line | ✓ all accurate |
| Header :36-37 "tx_redeemer_constr/1 is pre-lock attested (FC05 dispatch.clog)"; :62-63 "pre-lock FC06 dispatch.clog:24"; :67-68 "FC03/FC05 aggregate idiom … pre-lock attested" | my reads of FC05:6,20-22, FC06:11,24, FC03:13 | ✓ |
| Header :30-31 "(as CU-041 does)" pkh typing | CU-041 `.clog`:47-50 | ✓ |
| Header :38 "the CU-017 posture, CLG-17"; :71-73 LD-D2 unused-bound; :82-83 CLG-12 note | CLG-17 text; authority LD-D2 verbatim; CLG-12 "note that in LIMITATIONS.md when used" → LIMITATIONS:47 | ✓ |
| LIMITATIONS:38-48 (cardalog, 11 entries) | each traced in §3.1/§3.2 against the source and CLG-15's gap table | ✓ specific and accurate, incl. the two finalize omissions and the ADA-only subsumption |
| LIMITATIONS:50 lane uncertainties (enum encoding assumed-not-verified; module unresolvable; tx_output semantics from FC05; credential-vs-pkh; no route run) | enum encoding now **verified true** (§3.1); `grep src/cardalog` confirms both modules unresolvable; FC05:11 confirms `tx_output(payment_key_hash, integer)`; "No parser/check/build route was run" is consistent with the controller-produced VERIFICATION.md | ✓ honest, none overstated |
| Header :75-76 net relation "weaker" | §3.3 — **✗ mislabelled** (the adjacent prose is accurate) | **F-2** |

**Why no REJECT:** rubric §2 makes REJECT mandatory only for a class-4 finding — "overstated
fidelity claims, missing limitations, fake verification data". None is present: the verification
data is real and reproduced byte-for-byte; no limitation is missing (every dropped condition has
an entry, and the two security-relevant widenings — under-drain, return-to-vault — are named in
both the header and LIMITATIONS); no fidelity is overstated (the single mislabel *understates*
the artifact's strictness and is contradicted by accurate prose in the same sentence group). Per
the pilot-r1 precedent for this exact defect class (§3.3), F-2 is a blocking correction that
rides with F-1 in one revise round; I flag the classification as deliberate, not lenient.

## 7. Parse evidence (class 6) — **PASS**, reproduced

VERIFICATION.md:25-28 records command, exit, mechanical state and full diagnostic at the
baseline pin; the state law is stated at :5-7. My own run (§10 check 4, transcript below)
reproduces exit and diagnostic **byte-identically** (python comparison of the recorded string
against my captured stderr: `identical: True`), and the locked fixture reproduces the campaign
route baseline exactly — which is what makes the rejection route-prelock evidence rather than an
artifact defect:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog:85:59-85:59: invalid character '['
EXIT=1
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

The fixture line is identical to `HARNESS.md:74` and `campaign.lock.json:route_baseline_observation`
(cardalog `check` exits 1 on the locked fixture — pre-lock route). I attributed the failing span
mechanically: artifact line 85 is `:- module(cu040_cardano_foundation_template_vault_scalus,
[vault_spend/1]).` and its first `[` is at **column 59** (python check) — the same token (LOCK's
own `module/2` export list at 1:33) that sinks the locked fixture, so the route never reaches the
body and nothing in §4's inventory is implicated by the rejection. **Binary provenance:**
`_build/install/default/bin/cardalog` → `../../../default/src/cardalog/cardalog_main.exe`,
symlink dated Sep 13 23:07; the exe itself is dated **Sep 14 08:45** (local KST), *after* the
last commit touching `src/cardalog` (`c2303a46e`, 2026-09-13 23:46:38 +0900 — my `git log --
src/cardalog`), so the binary is not stale relative to committed source. **I did not build**
(ask law); the executable ran and reported no missing/stale condition, so no ask-law finding
arises — the freshness inference from mtimes is recorded as the caveat it is.

## 8. A6 determination — **a6_confirmed: false** (limb (b) passes; limb (a) fails on F-1 only)

- **Limb (b) — parse failure reproduced and logged:** PASS. Logged at VERIFICATION.md:25-28 with
  exit, state and *complete* diagnostic at the baseline pin; reproduced by me byte-identically
  (§7); identical in kind to the fixture/campaign baseline rejection (same `[` export-list token).
  The rejection stems wholly from sanctioned locked forms — rubric §5's "never credit an artifact
  whose rejection stems from an unsanctioned construct" is *not* triggered by the route evidence.
- **Limb (a) — every locked-surface form authority-sanctioned:** FAILS while F-1 stands. The ask
  certifies a6 "only if every locked-surface form the artifact uses is authority-sanctioned". The
  four `:- argument(…_tag/1, 1, integer, out)` declarations are locked-surface forms whose mode
  content contradicts LD-D3's validation contract and every sanctioned model (30/30 census; FC05/
  FC06 pre-lock `integer::in`; accepted CU-005/CU-017/CU-019 `in`), so they cannot be certified
  as written. This is an intrinsic declaration defect the post-lock checker would reject — not a
  pre-lock route gap — and certifying a6 over it would misrepresent the artifact as
  accepted-pending-route-clean.
- Consequence: after correction C-1 (four one-word edits), limb (a) is certifiable on recheck;
  the route rejection will remain (correctly) the pre-lock baseline, and the artifact would then
  be an `accepted-pending-route` candidate **once the REVISE verdict itself is cleared** (F-2
  rides). Under this REVISE, nothing may be recorded accepted now.

## 9. Findings and exact corrections (the revise mandate)

- **C-1 (F-1, class 2, BLOCKING).** In the artifact, change argument mode `out` → `in` on the
  four tag predicates, leaving everything else on those lines byte-identical:
  - :93 `:- argument(deposit_tag/1, 1, integer, in).`
  - :96 `:- argument(initiate_withdrawal_tag/1, 1, integer, in).`
  - :99 `:- argument(finalize_withdrawal_tag/1, 1, integer, in).`
  - :102 `:- argument(cancel_tag/1, 1, integer, in).`
  Keep `:- argument(selected_finalize_withdrawal/1, 1, integer, out).` (:105) unchanged — it
  matches every sibling. Authority: LD-D3 ("`in` and `out` describe argument instantiation …
  The checker validates both declarations"; "A signer test consumes a key, so it is `in` and
  `semidet`" — tag facts are the same test shape); models: FC05 `dispatch.clog:7-8`, FC06
  `dispatch.clog:7-8`, CU-005 `.clog`:43/46/49, CU-017 `.clog`:37/40/43, CU-019 `.clog`:65.
- **C-2 (F-2, class 1 recording / CLG-17, BLOCKING).**
  1. Artifact header :75-76 — replace "Net acceptance relation against the source (CLG-17):
     weaker." with the honest trichotomy, CU-017-model-shaped, e.g.: "Net acceptance relation
     against the source (CLG-17): **neither weaker nor stronger** — every source-accepted
     Deposit, InitiateWithdrawal and Cancel is rejected here, while finalize accepts
     transactions the source would reject (under-drains, returns to the vault)." The remainder
     of the sentence group (:77-81) is accurate and may stand.
  2. LIMITATIONS cardalog section — add the section-level net-relation sentence CLG-17 requires
     ("Every LIMITATIONS language section must state the net acceptance relation … weaker /
     stronger / 'neither weaker nor stronger'"), e.g. as a leading bullet: "Net acceptance
     relation: neither weaker nor stronger than the source — the three fail-closed legs reject
     what the source conditionally accepts (stronger on those legs); the finalize leg accepts
     under-drains and return-to-vault spends the source rejects (weaker on that leg)."
  3. Re-word the three leg-entry tails (:38 "— net weaker than source", :39 "— net weaker", :40
     "— net weaker") so the direction describes the hypothetical unguarded acceptance
     unambiguously (e.g. "— unverified acceptance would be net weaker than the source; the
     fail-closed leg itself rejects what the source accepts") or drop the tail in favour of the
     new section-level sentence. The finalize-omission tails (:41-42 "net weaker") are correct
     and may stand.
- **C-3 (F-3, non-blocking, rides).** Either (a) add one disclosure sentence to the header's
  datum-module paragraph (:29-33) and LIMITATIONS — "the module name coincides with sibling
  CU-039's `vault_datum_v1` (`vault_datum/1`, LockTime-only); the contracts differ in arity and
  content; controller reconciliation when schema products land" (CU-041 header :50-53 is the
  disclosure model) — or (b) rename CU-040's contract to a distinct module (e.g.
  `vault_state_v1`, mirroring the source's `State` type name and the adabasic lane's deliberate
  StateV1-vs-WithdrawDatumV1 distinction, LIMITATIONS:16), updating :87 and the record. Do not
  leave the coincidence unrecorded.
- **C-4 (F-4, non-blocking, rides).** (a) Either rename the head's unconsumed `TxInfo` (:125) to
  `_TxInfo` per CLG-05, or keep it and add one header note that no goal consumes it because the
  pending-route relation shapes (`tx_validity_strict_after/1`, `count/2`, `sum/3`, `tx_output/2`)
  take no TxInfo argument. (b) Add one LIMITATIONS sentence: the `count/2`/`sum/3` enumerations
  of `tx_output/2` carry no contract-level `traversal_bound/2` because LD-D2 sanctions a
  structural bound only for `signatories_of(1)` → `tx_signer/2` and no bound spelling for
  `tx_output/2` exists at base (the product resolves it internally); inventing one is forbidden
  (CLG-15). (c) Add one LIMITATIONS/header sentence mapping the source's error-string constants
  (:219-256) to ordinary clause failure (no message channel), as CU-022's header :28-30 and the
  unit's adabasic/karda/pascard sections do. (d) Optional wording tightening: header :44 "their
  empty expressible subset" is literal only for Deposit; for Initiate/Cancel the subset
  (signature/status atoms) is expressible but policy-insufficient without the output checks —
  :46-49 already argues this correctly, so aligning :44 removes the last ambiguity.
- **C-5 (F-5, controller-side, NOT a lane correction).** Reconcile the lane-token convention
  campaign-wide: 24/24 W1 headers use `w1-cc-NNNN-<lang>`, all W1 coverage rows use
  `w1-cu-NNN-<lang>`; CLG-19(2) retires row-based ids while the W1 asks pinned them. Pilot F-5
  precedent: fix the convention once, not per artifact.
- **Controller actions after the revise round (A11/A12):** fill artifact:12 `% reviewer:` with
  this review's identity, set the coverage row state/verdict, append to `review-log.jsonl`. Under
  this REVISE none of that may record acceptance yet. This artifact has used **0 of its 2** revise
  rounds (rubric §4); the revise goes to a **new** lane with §9 attached, never back to
  `w1-cc-0040-cardalog`.

## 10. Checks I ran (this session, in order)

1. `mkdir -p` this dossier; `ls` of the unit dir (8 files: 5 artifacts + 3 companions) and of
   `reviews/w1-r1/`; `ls -la _build/install/default/bin/cardalog` (present, symlink Sep 13 23:07).
2. `shasum -a 256 <artifact> <corpus VaultValidator.scala>` → `36f03a36…8b9` and `95e48a9f…4bc` —
   both match the ask, the header, SOURCE.md, `units.jsonl:35` and `coverage.jsonl:103`.
3. Read in full: `REVIEW-RUBRIC.md`; `VaultValidator.scala` (257 lines); the artifact (140 lines);
   `SOURCE.md`; `LIMITATIONS.md`; `VERIFICATION.md`; `sections/cardalog.md` (CLG-01…CLG-19 v1.1);
   `test/family/locked_fc01/family_vesting_claim.clog` (20 lines); FC05 `dispatch.clog`, FC03
   `port.clog`, FC06 `dispatch.clog` + `refund.clog`; CU-041 `.clog`, CU-017 `.clog`, CU-022
   `.clog`; pilot-r1 CU-017-cardalog `REVIEW.md`; scalus `v1/Contexts.scala:235-275`,
   `v3/Validator.scala:1-92`. Targeted greps: pilot-t17 `REVIEW.md` (F-2/C3 lines), CU-005
   directives, CU-039 datum module, HARNESS.md cardalog lines, W1-selection.md CU-040 row.
4. **The gate the ask names:** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.clog`
   from `/Users/angerman/Projects/zw3rk/cabol` → **exit 1**, diagnostic captured to
   `/tmp/cu040-check.err` (stdout empty), quoted in §7.
5. Baseline comparison: `… cardalog check test/family/locked_fc01/family_vesting_claim.clog` →
   exit 1, `1:33-1:33: invalid character '['` (= HARNESS.md:74, = `campaign.lock.json`
   `route_baseline_observation` cardalog row).
6. Diagnostic fidelity in python: recorded VERIFICATION.md string vs my captured line →
   `identical: True`; line 85 extracted, first `[` at column **59** (matches the recorded span
   85:59-85:59).
7. Authority text: python tag-strip of `PHASE8-DESIGN-ACTIONS.html` → `/tmp/phase8.txt`; read the
   CardaLog actions block (LD-D1…LD-D4) verbatim.
8. Digests: `shasum -a 256` of the locked fixture (`a806be07…` = campaign.lock =
   `sections/cardalog.md:7`), the Phase 8 HTML (`454ed2ab…` = campaign.lock),
   `sections/cardalog.md` (`f1a90c6b…`); `campaign.lock.json` read (base commit, fixture
   digests, phase8 digest, route baseline).
9. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log -2 --
   src/cardalog` (last: `c2303a46e` 2026-09-13 23:46 +0900); `git log -1 6697c680e` (W1
   authoring, 2026-09-23 13:03 +0900); `ls -la _build/default/src/cardalog/cardalog_main.exe`
   (Sep 14 08:45 > last src commit → not stale); `date` (KST).
10. Ledgers, **read-only**: `units.jsonl:35` (CC-0040 row); `coverage.jsonl:103` (CU-040 cardalog
    row: hash, exit, state, full diagnostic, lane `w1-cu-040-cardalog`, review `queued (W1 round
    1)`); `review-log.jsonl` (80 rows, zero CU-040 mentions → round 1, `reviewer: queued`
    correct); `waves/W1-selection.md:58`.
11. Mechanical artifact scan (python, BSD-grep-safe): 140 lines/7230 bytes; no tabs; no trailing
    whitespace; non-ASCII = 33 bytes = 11 EM DASHes on comment lines {18,28,38,39,42,47,53,60,
    61,66,73} (fixture 0; CU-017 3; CU-041 18; CU-022 0); forbidden-token scan over the 45 code
    lines → zero hits (`; ! -> \+ not( once( findall forall bagof setof assert( retract( call(
    =.. :: pred`); over-72-column lines listed (comments + header token line 6 + module line 85;
    no column rule exists for cardalog); directive inventory (`grep -n '^:-'`); functor and
    variable inventories (python regex, §4).
12. Product-tree greps (read-only): `src/cardalog/fc06_dispatch_family.ml:114` (`tx_redeemer_constr`
    `(Integer, Out) Semidet`), `:119` (`tx_validity_strict_after` `(Integer, In) Semidet`),
    `fc05_dispatch_family.ml:244,421`, `cardano_relations.ml:12,144`, `cardalog_tooling.ml:793`
    (`plan.bounds.tx_output`); `grep -rn "cardano_plutus_v3\|vault_datum_v1" src/cardalog/` → no
    match (modules unresolvable at base ✓).
13. Census greps: `:- argument(.*_tag/1` across all 34 `.clog` artifacts → 30× `integer, in`
    outside CU-040, 4× `integer, out` in CU-040 (F-1); `:- argument(selected` → all `out`
    (CU-040 consistent); `% lane:` across `.clog` → 24× `w1-cc-NNNN-cardalog` + 10×
    `pilot-cc-NNNN-cardalog` vs coverage lanes `w1-cu-NNN`/`pilot-cu-NNN` (F-5 systemic); `%
    date:` → 34× `2026-09-22`.
14. Corpus verification (read-only, never executed): pinned `LICENSE` head (MIT); scalus
    `v1/Contexts.scala` `isEntirelyAfter` (:250-259) and neighbours; `v3/Validator.scala`
    purpose dispatch + abstract/commented-fail defaults; `Data.scala:27-29` and
    `ToDataMacros.scala:202,246-270` (declaration-order Constr indices); `grep -rn
    isEntirelyAfter` over the pin (only the two hits cited).
15. `mkdir -p` this dossier; wrote `REVIEW.md` and `SHA256SUMS` (the only two files I created).

## 11. What I did NOT check

- **No build, no semantic evaluation.** No `dune build`/`make` (ask law); the binary's freshness
  is inferred from mtimes vs the last `src/cardalog` commit, not from a rebuild. No `cardalog
  plan/compile/eval` (they die on the same parse error); acceptance behaviour (under-drain
  witnesses, fail-closed legs) is derived by reading, never executed.
- **The locked product's future shapes are unknowable at base.** `cardano_plutus_v3` and
  `vault_datum_v1` do not resolve anywhere in `src/cardalog/`; the six-field `vault_datum/6`
  contract, the enum-typed `status_pending` field atom, and the locked-product signatures of the
  five pending-route relations are the lane's recorded presumption (LIMITATIONS:44-45, :50),
  which I judged *reasonable* (LOCK/CU-017/CU-041 patterns; FC05/FC06 pre-lock declarations;
  product family-port modes) but cannot checker-validate. Re-verification happens only when the
  schema modules become products.
- **Scalus macro behaviour not executed.** The declaration-order Constr encoding is read off the
  derivation macro source (`ToDataMacros.scala:202,246-270`, `Data.scala:27`), not off a compiled
  blueprint; no `sbt`/`scala` run (corpus code is never executed). The reading is unambiguous but
  is a source-read, not an execution.
- **Non-spending purpose rejection** rests on scalus `v3/Validator.scala`'s dispatch + the
  commented `fail("Empty Validator.…")` defaults + VaultValidator overriding only `spend`; the
  macro-generated default bodies were not inspected beyond that file.
- **The other four CU-040 artifacts** (`.abas`, `.cabol`, `.karda`, `.pascard`) were **not
  reviewed** — out of scope. I read their LIMITATIONS sections only where they bear on this
  artifact (the adabasic StateV1/CU-039 distinction, cross-language net-relation usage), and I
  read sibling `.clog` files only as precedent/census evidence. Those artifacts have their own
  reviewers; nothing here is a verdict on them. CU-022's `.clog` is a concurrent round-1 artifact —
  cited as house-style corroboration only, never as authority.
- **No ledger audit beyond the read-only rows quoted** (CU-040 coverage/units rows, review-log
  absence check, campaign.lock fields). I did not run any controller gate script, and did not
  audit `coverage.jsonl` fields for other units.
- **Not read:** `catalogue-map.jsonl` (units.jsonl carried the needed row data), `STATUS.md`,
  the campaign plan file itself (the rubric reproduces the scored classes; the style guide and
  ask carry the checklist hooks), `lode/language-family/locked-surface-migration-2026-09-14/`,
  `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, and the pre-existing working-tree
  modification to `migration-ledger.json` — untouched.
- **The translator's self-report** was not requested, reconstructed or read (bias control, plan §9).

## 12. Verdict

**REVISE**, `a6_confirmed: false` (limb (b) reproduced-and-logged passes; limb (a) fails solely on
F-1's four mode declarations — certifiable after C-1). Blocking: **F-1** (class 2 — tag-fact
argument modes `out` must be `in`: LD-D3 instantiation contract, FC05/FC06 pre-lock declarations,
accepted CU-005/CU-017/CU-019 models, 30/30 campaign census) and **F-2** (class 1 recording —
the net acceptance relation must be labelled "neither weaker nor stronger" per CLG-17 and the
CU-017 model sentence, in both the artifact header and the LIMITATIONS cardalog section).
Non-blocking, riding in the same revise: **F-3** (CU-039 `vault_datum_v1` coincidence: disclose
or rename) and **F-4** (TxInfo idiom note; tx_output enumeration-bound sentence; error-string
mapping sentence; optional :44 wording). Controller-side: **F-5** (lane-token reconciliation) and
the date-convention note. Classes 4, 5 and 6 pass; class 3 passes with notes; class 1 passes on
substance — the fail-closed ladder, the finalize subset, the enum encodings and the strict
deadline mapping are all faithfully derived and honestly recorded. The revise goes to a **new**
lane with §9 attached; round 1 of a maximum 2 (rubric §4).
