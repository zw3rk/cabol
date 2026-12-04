# REVIEW — CU-097-mesh-swap x pascard

**VERDICT: ACCEPT** (a6_confirmed = true; artifact parses clean on today's route AND every form it
uses is authority-sanctioned — A3 judged by sanction, not by route acceptance; plain accepted, not
accepted-pending-route, since the route accepts)

- Campaign: corpus-idiomatic-translation-2026-09-17, W2 review round 1 (campaign plan T-21).
- Reviewer identity: model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). The ask
  carries "date 2026-09-22"; actual review execution date is 2026-09-26 (the 2026-09-22 token is a
  template carry-over from the qwen substitution window; identity recorded here exactly as briefed).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified present:
  `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format=%ci %s` →
  `2026-09-18 20:58:26 +0900 review(stage0): accept finite R4 exit correction`. Repo HEAD at review
  time: branch `integration/corpus-idiomatic-translation-20260917` (not switched; git read-only).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.pascard`
  (81 lines, read in full), sha256 `b75c696ce75dd140ca2a6da4e69ac4afe88f3a981a0323e6927223d17979bb40`
  — **verified with `shasum -a 256` this session, matches the ask**.
- Source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak`
  (185 lines, read IN FULL), sha256 `054d752c4b38eff556f0e2ee360f8f5c1e023377d3ba03815fd1eb9ab825a3fa`
  — **verified with `shasum -a 256` this session, matches the ask, the artifact header (:7), and
  SOURCE.md (:9)**. Corpus never executed (read + hash only).
- Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md/LIMITATIONS.md were treated as controller-assembled claims; every
  testable claim was independently audited (§4) and none was credited as proof.
- Six classes: fidelity PASS, surface legality PASS, idiomaticity PASS (no findings), honesty PASS,
  license/provenance PASS, parse evidence PASS (A6 confirmed, parsed clean). Zero blocking findings.
  Two non-blocking observations recorded (O-1, O-2), both wave-wide conventions already adjudicated
  in this round's sibling reviews.

---

## 1. Fidelity (blocking) — PASS

Method: element-by-element trace of `swap.ak` (read in full) against the artifact, the artifact
header, and the pascard section of LIMITATIONS.md. Every source line citation in the unit's records
was checked against the source at the cited lines.

| Source element (swap.ak) | Artifact treatment | Evidence |
|---|---|---|
| `pub type MValue = Pairs<PolicyId, Pairs<AssetName, Int>>` :17-18 | No surface type: datum value fields spelled `Integer` (lovelace-only), recorded capability gap (PAS-15(9) list/pair field types, PAS-15(12) Value ops) | artifact :66-67; header :43-46; LIMITATIONS pascard :66. Cited range :17-18 **verified exact** |
| `pub type SwapDatum { initiator: Address, to_provide: MValue, to_receive: MValue }` :20-22 | `type SwapDatum record initiator: PaymentKeyHash; to_provide: Integer; to_receive: Integer; end;` — all three fields kept in source order (Constr field positions 0/1/2 preserved); Address→PaymentKeyHash and MValue→Integer narrowings recorded | artifact :64-68; header :45-48; LIMITATIONS pascard :66, :70. Cited range :20-22 **verified exact** |
| `pub type SwapRedeemer { Cancel, Swap }` :24-27 (Cancel=Constr 0, Swap=Constr 1 by declaration order) | `type SwapAction = (Cancel, Swap);` — source order preserved, no constructor dropped or reordered (PAS-18) | artifact :69; header :57-58. Cited range :24-27 **verified exact** |
| `expect Some(datum) = datum_opt` :36 — missing datum rejects | Implicit-datum idiom (`Datum.initiator`); header claims rejection at binding | artifact :73, :77; header :54-56. Consistent with the FC01/FC05 implicit-datum idiom's documented reading; runtime behavior **not independently executed** (see "What I did NOT check") |
| Swap leg `expect Some(own_input) = find_input(tx.inputs, input)` :39 + `inputs_at(tx.inputs, own_address)` :41 + one-element match `[_]` :42-46 (double-satisfaction guard) | Dropped, recorded as capability gap (input enumeration and counting have no surface form) | header :19-21, :40-41; LIMITATIONS pascard :67. Cited range :41-46 **verified exact** |
| Swap leg proceeds `get_all_value_to(tx.outputs, datum.initiator) \|> value_geq(datum.to_receive \|> from_asset_list())` :48-50 | `require Context.Tx.ValuePaidToAtLeast(Datum.initiator, Datum.to_receive);` — strongest expressible leg (PAS-19 rung a); multi-asset coverage reduced to a lovelace floor, recorded as WEAKER with net direction | artifact :77; header :34-36, :51-53; LIMITATIONS pascard :69. Cited range :48-50 **verified exact** |
| Swap leg tokens `get_all_value_from(inputs_from_script, own_address) \|> value_geq(datum.to_provide \|> from_asset_list())` :51-53 | Dropped, recorded as capability gap (find_input + get_all_value_from, FindOutput family, PAS-15(8)); `to_provide` kept in datum but unconsumed, with the reason stated | header :41-47; LIMITATIONS pascard :68. Cited range :51-53 **verified exact**. Claim "its only source use is the inexpressible token-unlocked leg" **verified true** on full read: `to_provide` appears only in the type decl (:21), the dropped check (:53), and test data (:115) |
| Swap conjunction `is_only_one_input_from_script && is_token_unlocked && is_proceed_paid` :54 | Only the expressible conjunct survives; both dropped conjuncts individually recorded; net relation stated | header :50-53; LIMITATIONS pascard :67-69, :71 |
| Cancel leg `expect Some(pub_key) = address_pub_key(datum.initiator)` :57 + `key_signed(tx.extra_signatories, pub_key)` :58 | `require Context.Tx.SignedBy(Datum.initiator);` with `initiator: PaymentKeyHash` — exact on expressible datums; the Address→PaymentKeyHash spelling makes the source's expect-Some pubkey restriction structural; recorded | artifact :73; header :28-32; LIMITATIONS pascard :70. Cited range :56-59 **verified exact** |
| `else(_) { fail }` :63-65 — non-spend purposes reject | Purpose pinning: artifact is the spending purpose; stated in header | header :9, :25-26; source :63-65 **verified** |
| No validity-interval constraint anywhere in source | None added; PAS-16 pinned-helper mapping correctly marked N/A (no time fence in source) | header :56-57; LIMITATIONS pascard :73; full read confirms no time/interval helper appears in swap.ak |
| `use` imports :1-15, mocktail/vodka test harness `SwapTestCase`/`get_swap_test_tx`/`swap_datum`/5 tests :68-184 | Not translated — off-chain scaffolding, no PasCard test form; recorded | header :58-59; LIMITATIONS pascard :72. Cited range :68-184 **verified exact** |

Purpose never swapped (A9): catalogue row CC-0097 lists Script purpose "Spending"
(`catalogue/tables/contract_catalogue.jsonl:97`, verified this session) and the pinned file
implements only `spend` plus `else(_) { fail }` (:29-65) — `purpose: spending` (header :9, SOURCE.md
:44) is accurate; no dual-purpose gap exists to record.

Case textual order: artifact orders branches Cancel/Swap (enum declaration order = source type
declaration order :24-27) while the source `when` block lists Swap first (:37-38). Exhaustive
dispatch makes textual order behavior-neutral; the lane disclosed this (LIMITATIONS pascard :76).
PAS-18 pins the enum order, which is correct. No finding.

## 2. Surface legality (blocking) — PASS

Every form in the artifact traced to the route register (the artifact uses **no** locked-register
forms, so the locked fixture/Phase 8 authority is not needed for sanction — see "What I did NOT
check"):

| Artifact form | Sanction |
|---|---|
| `(** … *)` provenance header with A1 fields (:1-60) | PAS-02; FC05/FC06 header form |
| `program MeshSwap;` (:62) | PAS-01; PAS-14 PascalCase from unit slug |
| `params Context` (:63), no era clause, no `purpose` clause | PAS-17 shell 1 exactly (clauseless route register; purpose lives in header :9 — `purpose: spending`) |
| `type SwapDatum record … end;` multi-line, fields `PaymentKeyHash`/`Integer` only (:64-68) | PAS-04; FC01-claim:3-6, FC05:7-12 |
| `type SwapAction = (Cancel, Swap);` (:69) | PAS-04; FC05:13, FC06:14 |
| `case Context.Redeemer of` with bare labels, `begin…end;` / `begin…end` branches, case closed by bare `end`, program `end.` (:71-81) | PAS-06 punctuation **exact** (verified against FC05 vault.pascard:15-27 — same shape line for line); exhaustive over the declared enum, no `otherwise` |
| `require Context.Tx.SignedBy(Datum.initiator);` (:73) | PAS-08 route form; FC01-claim:8 |
| `require Context.Tx.ValuePaidToAtLeast(Datum.initiator, Datum.to_receive);` (:77) | PAS-12; FC05 vault.pascard:19 verbatim shape |
| Final bare `accept` (no semicolon) per branch (:74, :78) | PAS-07; FC01-claim:10 |

No invented syntax, no PAS-15 forms, no cross-language leakage (no Aiken/Haskell plumbing, no
foreign comments, no `0x`/bech32 literals, no `reject`, no `if`/`then`/`else`, no loops, no
arithmetic operators). The inexpressible policy lives in LIMITATIONS.md per the golden law, not in
pseudo-syntax.

## 3. Idiomaticity (quality) — PASS (no findings)

The artifact reads as the FC05 vault exemplar re-instantiated for this unit: same shell, same
dispatch idiom, same guard style. Naming per PAS-14 (PascalCase program/types, lowercase record
fields `initiator`/`to_provide`/`to_receive`, lowercase keywords). Keeping the unconsumed
`to_provide` field is the ABI-preserving choice (datum Constr field order initiator/to_provide/
to_receive = source :21) and is disclosed with its reason (header :46-47) — the CU-094 sibling made
the opposite choice (drop with disclosure) for fields the source never reads; here the field IS read
by a source leg that is merely inexpressible, so retention with disclosure is the better call.
Case-branch order follows the enum (PAS-18-relevant order) rather than the source `when` order —
disclosed, behavior-neutral. Nothing non-idiomatic-but-legal to cite.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md, LIMITATIONS.md (pascard section + lane uncertainties),
VERIFICATION.md, and the artifact header was audited:

- Source sha256 claim (`054d752c…a3fa`, SOURCE.md :9, header :7) — **re-verified this session**:
  `shasum -a 256` on the pinned corpus file returns exactly that digest (see Checks run).
- Artifact sha256 (`b75c696c…bb40`) — re-verified, matches the ask and coverage.jsonl.
- All eleven source line citations in the unit records (:17-18, :20-22, :24-27, :36, :41-46,
  :48-50, :51-53, :56-59, :63-65, :68-184) — **each checked against the full source read; all
  exact** (§1 table).
- "to_provide is carried in the datum but unconsumed here — its only source use is the
  inexpressible token-unlocked leg" (header :46-47) — **verified true** by full read (uses only at
  swap.ak:53 plus test data :115).
- "Cancel matches the source leg exactly on expressible datums" (header :50) — accurate with its
  qualifier: source Cancel reduces initiator via `address_pub_key` expect-Some (:57), so the source
  itself restricts Cancel to payment-pubkey initiators; the `PaymentKeyHash` field spelling makes
  that restriction structural. Over the source's full datum domain the PaymentKeyHash typing also
  fail-closes Swap legs whose initiator carries a script credential (the source's Swap path never
  reduces initiator) — i.e. Swap is weaker on payment legs but stronger on credential decode over
  the full domain. The header frames its net-relation sentence over "expressible datums" (:50) and
  records the narrowing itself (:47-48, LIMITATIONS pascard :70), so this is the same precision-nit
  shape sibling CU-094's reviewer judged non-blocking (their O-1); here the scoping phrase "on
  expressible datums" IS present on the Cancel sentence and the frame is established, so no finding
  at all — recorded for completeness only.
- "parse precedent is CU-094 (identical shell and forms)" (LIMITATIONS pascard :74) — **verified**:
  read `CU-094-mesh-marketplace.pascard` in full; identical PAS-17 shell 1, identical form set
  (datum record, action enum, case dispatch, SignedBy, ValuePaidToAtLeast).
- "Parse gate NOT run by this lane (lane law L-4, ask non-goals): controller verifies" (LIMITATIONS
  pascard :74) — consistent with VERIFICATION.md being controller-owned wave-gate data; the
  controller's recorded result reproduces exactly (§6).
- Lane uncertainties (LIMITATIONS pascard :76) are honest hedges: ValuePaidToAtLeast's compiled
  semantics (lovelace-only vs multi-asset; aggregate-vs-single-output) flagged as unverified rather
  than asserted — the correct posture; the FC05 evidence types `minimum` as `Integer`
  (FC05 vault.pascard:11), so the lovelace reading is the evidenced reading.
- Net acceptance relation present and correctly directional per PAS-19 (header :50-58;
  LIMITATIONS pascard :71): Cancel exact on expressible datums; Swap **strictly WEAKER**; missing
  datum still rejects at binding. Not overstated.
- SOURCE.md pascard block (:41-45): artifact path exists, purpose spending accurate; "Provenance
  verified by lane: yes" is a lane claim I could not independently confirm or refute (the lane's
  session is not in the repo) — the underlying provenance data itself all verifies (above).

No overstated fidelity, no missing limitations, no fake verification data. LIMITATIONS.md exists
with substantive entries (A10).

## 5. License/provenance (blocking) — PASS (observations O-1, O-2)

- Header carries all A1 fields: unit-id (:2), corpus-row CC-0097 (:3), source-repo MeshJS/mesh (:4),
  pinned commit (:5), source path (:6), source sha256 (:7, verified), license Apache-2.0 (:8),
  purpose spending (:9), base commit (:10, verified present in repo), date (:11), lane (:12),
  reviewer (:13).
- License Apache-2.0 **verified at the pinned snapshot**:
  `repositories/MeshJS/mesh/bb18f6138413/LICENSE.md:1-3` is Apache License 2.0. Corpus row CC-0097
  confirmed at `catalogue/tables/contract_catalogue.jsonl:97` ("Mesh swap", Peer-to-peer swap,
  Spending) and W2-selection.md:77 (row 12, Apache-2.0). No GPL/AGPL issue (A8).
- `reviewer: queued` (:13) is correct for a round-1 artifact (PAS-21(1); the ask's rule).

- **O-1 — lane-id padding (non-blocking).** Header :12 reads `w2-cu-0097-pascard` (4-digit), while
  coverage.jsonl records `w2-cu-097-pascard` (3-digit) for this artifact (`grep` this session). The
  4-digit form is the wave-wide W2 ask-pinned convention: all 24 W2 pascard headers use 4-digit ids
  (`grep -h "^   lane:" …/CU-*/CU-*.pascard`), all five CU-097 sibling headers likewise
  (`w2-cu-0097-{abas,cabol,clog,karda,pascard}`), and the CU-094 unit's lane notes record "Header
  date (2026-09-24) and lane id (w2-cu-0094-cardalog) taken verbatim from the ask"
  (CU-094 LIMITATIONS.md cardalog lane note :41) and "lane id follows the ask (w2-cu-0094-adabasic)"
  (:18). PAS-21(2) requires unit-based lane ids; `w2-cu-0097-pascard` is unit-based and identifies
  the same lane the ledger names. This round's sibling reviews adjudicated the identical pattern
  non-blocking (CU-094 REVIEW.md :82; CU-006 REVIEW.md :211-212). Recorded for controller
  reconciliation (ledger padding vs ask-pinned header padding); no per-artifact defect.
- **O-2 — header/gate date split (non-blocking).** Header :11 `2026-09-24` (ask-pinned lane
  authoring date, per the CU-094 lane notes above) vs SOURCE.md :12 / VERIFICATION.md :3
  `2026-09-26` (controller gate date, matching the W2 authoring commit `908fdbacc` timestamp
  `2026-09-26 13:48:55 +0900`, `git log` this session). Both dates explained; not a fabrication.
  Same adjudication as CU-094 REVIEW.md O-2.

## 6. Parse evidence (blocking) — PASS, A6 confirmed

VERIFICATION.md pascard section (:39-42) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`), exit 0, mechanical state `parsed-clean`,
diagnostic `name: MeshSwap | params: [Context] | body: [case]`.

**Reproduced this session** from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.pascard
name: MeshSwap
params: [Context]
body: [case]
exit=0
```

Exit 0 and the diagnostic match VERIFICATION.md exactly (first diagnostic line `name: MeshSwap` as
the ask requires). The prebuilt binary was present; no build was run (per the ask's law).

**A6 determination: a6_confirmed = true.** Every form the artifact uses is authority-sanctioned
(§2 — route register throughout, judged by sanction per the ask's A3 rule, not by route acceptance),
and the parse result is reproduced and logged (VERIFICATION.md :39-42 + this dossier). There is no
parse failure, so the accepted-pending-route caveat does not engage: the artifact is plainly
accepted on today's route. (A locked-surface rejection was never expected here — this is a PAS-17
shell 1 route-register artifact, the class the style guide's parse-gate note expects to parse.)

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-097-mesh-swap/CU-097-mesh-swap.pascard` → `b75c696c…bb40` (matches ask).
2. `shasum -a 256 <corpus>/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/swap/aiken-workspace-v2/validators/swap.ak` → `054d752c…a3fa` (matches ask/header/SOURCE.md).
3. Full read of `swap.ak` (185 lines) — never executed.
4. Full read of the artifact (81 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
5. `_build/install/default/bin/pascard parse <artifact>` → exit 0, diagnostic `name: MeshSwap | params: [Context] | body: [case]` (§6).
6. Read of style authorities: `sections/pascard.md` (PAS-01..PAS-21), `test/family/locked_fc01/family_vesting_claim.pascard`, `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard` (route-register template for this artifact), `REVIEW-RUBRIC.md`.
7. Read of precedent artifact `CU-094-mesh-marketplace.pascard` in full (lane's cited parse/shell precedent — claim verified).
8. `head -5 <corpus>/repositories/MeshJS/mesh/bb18f6138413/LICENSE.md` → Apache License 2.0.
9. `grep CC-0097 <corpus>/catalogue/tables/contract_catalogue.jsonl` → row 97, "Mesh swap", Peer-to-peer swap, Spending.
10. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1` → 2026-09-18 stage-0 R4 exit correction commit. `git log -1 --format=%ci 908fdbacc` → 2026-09-26 (W2 authoring commit, date-split evidence).
11. `grep`/`find` (read-only) over `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` and `units.jsonl`: CU-097 pascard row (`lane: w2-cu-097-pascard`, `parse_exit: 0`, `state: mechanical-gate-passed`, sha256 matches); cohort lane-id comparison (all 24 W2 pascard ledger lanes 3-digit vs all 24 headers 4-digit); all five CU-097 sibling headers 4-digit. Ledgers not modified.
12. `grep` of CU-094/CU-006 W2-r1 sibling REVIEW.md dossiers for the lane-id/date adjudications cited in O-1/O-2.

## What I did NOT check

- `ValuePaidToAtLeast`'s compiled/runtime semantics (lovelace-only vs multi-asset; aggregate vs
  single-output) — parse-only verification is possible under this ask's laws (no dune build/make);
  the lane flagged exactly this as unverified (LIMITATIONS pascard :76) and the evidenced FC05 type
  (`minimum: Integer`) supports the recorded lovelace reading. No semantic-equivalence proof is
  claimed by the unit and none is asserted here.
- Runtime behavior of the implicit-datum binding on a missing datum (header :54-56 claim) — not
  executed; consistent with the FC01/FC05 idiom's documented reading.
- vodka helper internals (`get_all_value_from/to`, `value_geq`, `from_asset_list`, `inputs_at`,
  `key_signed`, `address_pub_key`) — not vendored in the corpus snapshot (units.jsonl CU-097 notes
  "vodka/mocktail libs absent from snapshot", verified); semantics read from call sites, as the unit
  records disclose.
- The Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`)
  was hashed for the dossier but not deep-read: the artifact uses no locked-register forms, so
  locked-surface sanction authority is not engaged; route-register sanction (FC00–FC07 + style
  guide) suffices and was applied.
- The translator's self-report — not in the repo; not requested; not reconstructed (bias control).
- Sibling-language artifacts of CU-097 (abas/cabol/clog/karda) beyond their header lane lines —
  each has its own reviewer this round.

## Reviewer identity

Model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max; review
provider per the user's 2026-09-24 third substitution (CLAUDE.md). Not the author lane
(`w2-cu-0097-pascard`). Review executed 2026-09-26; the ask's "date 2026-09-22" token recorded as
briefed.
