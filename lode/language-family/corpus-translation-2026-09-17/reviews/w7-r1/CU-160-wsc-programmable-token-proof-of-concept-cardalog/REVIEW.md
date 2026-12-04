# W7 round-1 senior review — CU-160-wsc-programmable-token-proof-of-concept × cardalog

**VERDICT: ACCEPT (accepted-pending-route per A6 — the check route rejects the locked surface; a6_confirmed = true)**

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution direction (after the
  Kimi allowance was exhausted), recorded in CLAUDE.md. Date of review: 2026-09-30 campaign
  date / session 2026-10-02.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. W7 review round 1
  (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-160-wsc-programmable-token-proof-of-concept/CU-160-wsc-programmable-token-proof-of-concept.clog`
  — sha256 `016870097976a9c6935a0be626533d63a325ed2018e7aa06f761eebb0db67638`, verified this
  session (matches the ask's expected hash).
- Corpus source of record:
  `repositories/input-output-hk/wsc-poc/2e815a1c034b/src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs`
  — sha256 `99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e`, verified this
  session, read IN FULL (1948 lines).

Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
Bias control honored: the translator's self-report was not requested, not reconstructed, and
is not credited; every SOURCE.md/LIMITATIONS.md claim audited below was tested against the
artifact, the source file, the authorities, or a command I ran.

---

## Class 1 — Fidelity (blocking): PASS

The pinned module hosts three validators; the artifact renders the namesake base spend and
carries the two rewarding validators unrendered. Every policy-bearing element of the
rendered endpoint and every disclosure about the unrendered halves was traced to source
lines:

1. **Redeemer constructor tags exact.** Source `:791`
   `PlutusTx.makeIsDataIndexed ''BaseSpendRedeemer [('SpendViaGlobal, 0), ('SpendViaSeize, 1)]`
   → artifact `spend_via_global_tag(0).` / `spend_via_seize_tag(1).` (`.clog:193-194`), with
   the artifact comment `.clog:181-182` citing `:791` correctly.
2. **The four gapped legs are the whole body of the rendered endpoint — verified true.**
   The base spend `mkProgrammableLogicBase` (`:793-821`) body is exactly: parse context
   (`:802-803`), read redeemer witness (`:804`), read TxInfo withdrawals field 6 (`:810`,
   with the source comment "Field 6 of the Plutus V3 'TxInfo' constructor is 'wdrl'"),
   select claimed credential by redeemer tag with error on tags outside 0..1 (`:811-818`),
   look up the withdrawal entry at the witnessed index via `pdropList`+`phead` (`:819`), and
   require `witnessed #== claimed` (`:820-821`). The header's gaps 1–4 (`.clog:105-118`)
   map one-to-one onto the redeemer Integer payload, the withdrawals-field read, the
   positional indexing, and the credential equality — with matching source line refs, all
   of which I checked against the file.
3. **No surrogate invented.** The header (`.clog:110-113`) records that no surrogate
   relation (e.g. `tx_output/2`) was substituted for the withdrawals read; the artifact's
   code indeed contains no clause at all, only the two tag facts — no rule the source does
   not state is asserted.
4. **The two rewarding validators are disclosed, not dropped.** Header `.clog:38-85` and
   `.clog:118-125` carry both at call-site granularity; I verified ~25 of the cited line
   ranges against the source, all exact, including: `pisRewardingScript` at `:1374`/`:1436`
   (both validators self-check the rewarding purpose — they cannot be honestly re-headed
   as spending); SeizeAct routed to the global errors at `:1388-1389`; TransferAct routed
   to seize errors at `:1413`; positive/negative transfer proofs at `:994-995`/`:1009-1017`;
   Member/NonMember mint classification at `:1093-1094`/`:1109-1111`; the mint-delta union
   at `:1327-1366`; output lower-bound containment at `:597-752`; the seize pairing walk
   `:1573-1611` with address/datum/reference-script preservation at `:1598-1601`;
   `pvalueEqualsDeltaCurrencySymbol :1832-1947` with the ada-top-up-only-as-non-positive-
   delta carve-out at `:1873-1888`; `ptokenPairsContain :1505-1537`; issuer-logic witness
   `:1441-1443`; state-token check `:1444`.
5. **Remaining bindings carry no policy.** `pjustData` (`:115-117`) is dead in the source
   (defined, never called — verified by grep: only the definition matches).
   `pisScriptInvokedEntries` (`:346-358`) is dead per the source's own note at `:339`
   ("no validator calls this any more... retained as the benchmark's scan baseline").
   Host-side builders `absoluteToRelativeInputIdxs :1186-1196` and `mkSeizeAct* :1208-1237`
   are off-chain witness constructors. The only unrendered literal is the trace string at
   `:821` ("programmable global/seize not invoked at the witnessed index") — a diagnostic,
   not policy, and no surface form exists for traces.
6. **Purpose never swapped.** Spending renders as spending (`export_validator` entry named
   after the spending base); the two Rewarding endpoints are recorded unrendered with the
   would-be `withdraw_script/1` gap — the dual-purpose disclosure the rubric's fidelity
   clause accepts when honestly recorded. It is.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is sanctioned; nothing invented; no cross-language leakage:

- `:- module/2`, `:- use_module(cardano_plutus_v3).`, `:- plutus(v3).`,
  `:- export_validator/1` — the locked fixture's directive skeleton
  (`test/family/locked_fc01/family_vesting_claim.clog:1-7`).
- `:- predicate/1`, `:- argument/4`, `:- determinism/2` — LD-D3 authority-sanctioned
  supplemental declarations (PHASE8-DESIGN-ACTIONS.html, LD-D3 section: "Use Prolog-shaped
  directives... in and out describe argument instantiation. det, semidet, multi, and nondet
  describe result count"). `integer`/`in`/`semidet` is the campaign-standard shape: my repo
  sweep found 111 corpus `.clog` artifacts using `:- predicate(`, 489 `integer` argument
  declarations, 662 `semidet` determinisms.
- Integer tag facts — the CLG-08 tag-fact pattern (FC05 `dispatch.clog:17-21`), identical
  in shape to the ACCEPTED W3 precedent CU-052 (`.clog:94-102`: same three directives per
  tag predicate, same bare integer facts, no entry clause).
- Reject-all with `export_validator` + tag facts and NO entry clause — CLG-17's whole-policy
  rung ("reject-all as the entry relation with a tag-fact ladder and no satisfying clause"),
  exactly the accepted CU-052 disposition (coverage.jsonl: CU-052 cardalog, review "ACCEPT
  (W3 round 1)", state accepted-pending-route).
- No datum module and no `traversal_bound`: both reasoned in the header (`.clog:150-160`)
  and both match CU-052/CU-083; unused bounds are located errors (LD-D2), and no clause
  enumerates signatories here.
- Comments are `%`-only; zero tabs; zero non-ASCII characters (verified by
  `LC_ALL=C grep -c` on both classes: 0/0). No `/* */`, no Mercury syntax, no foreign
  family-language spellings, no pseudo-imports, no embedded UPLC.
- Route behavior is not the legality test (per the ask): the artifact fails today's
  `check` route precisely on the locked-surface export-list `[` — the same construct the
  byte-locked fixture itself fails on (see Class 6). A3 is judged by sanction, and every
  form used is sanctioned.

## Class 3 — Idiomaticity (quality): PASS (two non-blocking observations)

- Module name = the unit's lowercase snake identifier (`cu160_wsc_programmable_token_...`),
  entry `mk_programmable_logic_base/1` mirrors the source namesake validator, tag
  predicates `spend_via_global_tag/1`/`spend_via_seize_tag/1` mirror the source
  constructors with the FC05/CU-052 `_tag` suffix, header is the campaign A1 block in
  canonical 12-key order followed by the FC05-model technical prose — all per CLG-01/-02/
  -14 and indistinguishable in convention from the accepted CU-052/CU-083 artifacts.
- LIMITATIONS cardalog section carries the CLG-17-mandated net-acceptance-relation
  sentence, correctly stated in direction (reject-all = strictly stronger than the source,
  which conditionally accepts a delegation-witnessed spend).
- Observation O-1 (non-blocking, no correction required): header `.clog:88-89` labels the
  range `:207-358` "the sorted-merge value walks"; that range also contains the dead
  `pisScriptInvokedEntries` (`:346-358`), which is a benchmark scan baseline, not a
  sorted-merge walk. The enclosing sentence ("measured cost-optimization helpers... with no
  policy of their own") remains true for every binding in the range; this is a prose-range
  imprecision in a comment, not a policy or surface issue, and the karda section of
  LIMITATIONS.md names the dead binding correctly.
- Observation O-2 (non-blocking): the header cites "the CU-083 practice" — CU-083 is a W7
  sibling still `authored-pending-review` (coverage.jsonl), so it is convention context
  rather than accepted precedent. The legality of the shapes CU-083 is cited for does not
  rest on it: they rest on the accepted CU-052 (W3 ACCEPT) and CU-085 (W4 ACCEPT) records
  and on the authorities, which I verified directly.

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md was audited; none
overstated; nothing fabricated:

- "Provenance verified by lane: yes" — I re-verified both sha256 sums myself (artifact and
  source match the header and the ask's expected values).
- The relation-sweep claim (header `.clog:110-112`: only signer/validity/output/redeemer-
  tag relations attested in use across corpus `.clog` artifacts) — reproduced by my own
  sweep: `tx_signer/2` ×237, `tx_validity_start/2` ×109, `tx_redeemer_constr/1` ×68,
  `tx_output/2` ×54, plus the smaller strict-after/lower variants; NO withdrawal relation
  anywhere in code use.
- The no-rewarding-constructor claim — verified: every `rewarding_script|withdraw_script|
  minting_script|certifying_script` match across the corpus is inside `%` prose; zero
  code-position occurrences (CU-043/CU-044 headers record the same sweep).
- The lane honestly states the check route was NOT run by the lane ("accepted-pending-route
  per A6 is claimed, not route-verified" — LIMITATIONS cardalog uncertainties); the
  controller-run gate data in VERIFICATION.md is real: I reproduced it exactly (Class 6).
- Posture disclosure is direction-correct (artifact accepts nothing; source conditionally
  accepts) and flags non-deployability ("not deployable in the source's place").
- LIMITATIONS.md exists and is exhaustive per language (A10); the cardalog section lists
  every gap with source line refs.
- Subject selection (base spend as the rendered endpoint) is disclosed in header,
  LIMITATIONS, and SOURCE.md, and is consistent across the unit's five languages per
  SOURCE.md (all selected the base spend; the two rewarding validators recorded unrendered
  everywhere). Unit-level posture divergence (pascard's documented fail-open vs this cell's
  reject-all) is a controller reconciliation item per the ask, not a per-cell defect; this
  cell's own posture is the strongest ladder rung.

## Class 5 — License/provenance (blocking): PASS

- The 12-key header block is complete and in the campaign's canonical order (matches
  CU-052/CU-083 key-for-key): unit-id, corpus-row CC-0160, repo, commit, path, source
  sha256, license, purpose, base-commit 2c2700dcc4b…, date 2026-09-30, lane
  `w7-cu-0160-cardalog`, reviewer `queued`.
- Lane id matches coverage.jsonl (`w7-cu-0160-<lang>` naming for this unit's rows).
- Reviewer field `queued` is correct for round 1 (no earlier review round; the queued-plus-
  reviewer-id form is only for artifacts already through a round).
- License: the corpus catalogue row CC-0160 (catalogue/tables/contract_catalogue.jsonl)
  carries no license field; the header's `% license: unknown` records that verbatim, and
  the W7 user-ruling-promotion context is disclosed in the header (`.clog:166-168`),
  LIMITATIONS, and SOURCE.md. Per the ask, the disclosure is judged — it is honest and
  verbatim; nothing invented or upgraded.

## Class 6 — Parse evidence (blocking): PASS

- VERIFICATION.md records the gate: command, exit 1, mechanical state
  `parse-rejected-route-prelock`, first diagnostic line
  `cardalog check: CLOG-LC2-E-PARSE: /Users/angerman/Projects/zw3rk/cabol/examples/…/
  CU-160-wsc-programmable-token-proof-o` (truncated as recorded; matches the expected
  first-line form).
- I reproduced it independently from the repo root:
  `_build/install/default/bin/cardalog check <artifact>` →
  `cardalog check: CLOG-LC2-E-PARSE: …/CU-160-…-concept.clog:175:11-175:11: invalid character '['`
  — exit 1. Line 175 column 11 is the `[` of the export list `[mk_programmable_logic_base/1]`,
  i.e. the identical locked-surface module form the byte-locked fixture uses.
- A6 baseline cross-check, run by me: the locked fixture itself fails the same route with
  the same diagnostic class — `family_vesting_claim.clog:1:33-1:33: invalid character '['`,
  exit 1. The artifact's rejection is therefore the pre-lock route rejecting the locked
  surface, not an unsanctioned construct.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is sanctioned
(byte-locked fixture skeleton + LD-D3 supplemental declarations + CLG-08 tag-fact pattern,
each verified above), and (b) the parse failure is reproduced (by me, this session) and
logged (VERIFICATION.md). The artifact may be recorded **accepted-pending-route**.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the corpus source — both match expected values
   (`01687009…` artifact; `99b225e3…` source).
2. `_build/install/default/bin/cardalog check <artifact>` from repo root — exit 1,
   `CLOG-LC2-E-PARSE: …:175:11-175:11: invalid character '['` (reproduction of the
   recorded gate).
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `…:1:33-1:33: invalid character '['` (A6 baseline: same rejection class).
4. Full read of the 1948-line source `ProgrammableLogicBase.hs`; ~25 header line-citations
   cross-checked (all exact).
5. Repo-wide relation sweep over all corpus `.clog` artifacts (`grep -rhoE 'tx_[a-z_]+/[0-9]+'`):
   only signer/validity/output/redeemer-tag relations in use.
6. Repo-wide code-position sweep for purpose constructors (`rewarding_script|withdraw_script|
   minting_script|certifying_script|tx_withdraw`): all matches in `%` prose, none in code.
7. LD-D3 directive-usage sweep: 111 artifacts use `:- predicate(`; `integer` ×489,
   `semidet` ×662 — the artifact's declarations are the campaign-standard shape.
8. Precedent state checks in coverage.jsonl (read-only): CU-052 cardalog ACCEPT (W3 r1,
   accepted-pending-route); CU-084 pilot ACCEPT; CU-085 W4 ACCEPT; CU-083 W7 sibling
   authored-pending-review; CU-160 cardalog row: lane w7-cu-0160-cardalog, reviewer queued.
9. Catalogue row CC-0160 read: no license field (the "unknown" record is verbatim).
10. Character audit of the artifact: 0 tab lines, 0 non-ASCII lines (`LC_ALL=C grep -c`).
11. `grep -n 'pjustData'` on the source: definition only — dead helper, no policy.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the
  `_build/install/default/bin/cardalog` binary was used as found for the check route.
- I did not execute, compile, or interpret any corpus code (forbidden); the two stake
  validators' policies were verified at the narrative/call-site granularity the header
  claims — no term-level UPLC equivalence was attempted (no route exists at this pin).
- I did not audit the sibling-language artifacts of the unit (.cabol/.pascard/.abas/.karda)
  or the W7 makeup-selection record; unit-level posture reconciliation is controller-owned.
- I did not verify the user's 2026-09-30 license ruling itself (settled by the user; the
  disclosure — not the ruling — was judged, per the ask).
- I did not credit, request, or reconstruct the translator's self-report; the in-session
  self-checks the lane reports (grep form checks) are not independently verifiable from the
  repo and were not credited as proof.
- CU-083 (cited as "practice" by the artifact) is itself unreviewed; I grounded every shape
  it is cited for on the accepted CU-052/CU-084/CU-085 records and the authorities instead.
