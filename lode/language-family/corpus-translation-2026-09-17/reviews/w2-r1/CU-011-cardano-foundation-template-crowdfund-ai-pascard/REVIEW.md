# REVIEW — CU-011-cardano-foundation-template-crowdfund-ai x pascard — W2 round 1

**Verdict: ACCEPT** (zero blocking findings in all six classes; two non-blocking
wave-convention observations routed to the controller; a6_confirmed = true — the
artifact is route-clean and sanction-clean simultaneously, no accepted-pending-route
concession needed)

- **Reviewer identity:** model moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider),
  fresh context, reasoning max — review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md); date 2026-09-22 (review session 2026-09-26); campaign
  base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1
  (campaign plan T-21). Reviewer is not the author; the translator's self-report
  was not in the repo, was not requested, and was not reconstructed (bias control,
  plan §9). SOURCE.md and LIMITATIONS.md were treated as controller-assembled
  claims to audit, not as proof.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.pascard`
- **Artifact sha256 (verified by me):** `131a5bd640db90ae02574adb5bc84adc1f59b65e1aa6dc7b6aea8bbae0b2292a`
  — matches the ask's expected value and the coverage.jsonl row (`"artifact_sha256"`,
  CU-011 pascard line).
- **Corpus source of record (read in full, 129 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/crowdfund/onchain/aiken/validators/crowdfund.ak`
- **Source sha256 (verified by me):** `a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31`
  — matches the ask, SOURCE.md, the artifact header, and catalogue-map.jsonl row CC-0011.

---

## 1. Checks run (all executed from `/Users/angerman/Projects/zw3rk/cabol` this session)

| # | Command / action | Result |
|---|---|---|
| C1 | `shasum -a 256 <artifact .pascard> <corpus crowdfund.ak>` | `131a5bd6…` and `a2a83372…` — both match expected values exactly |
| C2 | `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-011-cardano-foundation-template-crowdfund-ai/CU-011-cardano-foundation-template-crowdfund-ai.pascard` | **exit 0**; stdout three lines: `name: CardanoFoundationTemplateCrowdfund` / `params: [Context]` / `body: [case]` — reproduces VERIFICATION.md pascard block verbatim (state `parsed-clean`, first diagnostic line `name: CardanoFoundationTemplateCrowdfund`). Binary present and current; no build was run (forbidden; none needed) |
| C3 | Full read of `crowdfund.ak` (129 lines) | every policy leg traced (§2); every source line citation in the header/LIMITATIONS spot-verified (:15, :18-20, :23-25, :27-31, :42, :46-50, :56-60, :62, :66-67, :73-92, :100-116, :121, :125-127) — all accurate |
| C4 | `head -3 <templates>/LICENSE`; `shasum -a 256` on it | `MIT License / Copyright (c) 2025 Cardano Foundation` — license claim verified at the pinned snapshot |
| C5 | `cat <templates>/crowdfund/onchain/aiken/aiken.lock` | `sidan-lab/vodka` version `0.1.23` (requirements + packages) — the header's vodka-pin claim is exact, grounding PAS-16's STRICT reading of `valid_after` |
| C6 | `head -12 <templates>/crowdfund/onchain/aiken/aiken.toml` | `license = "Apache-2.0"` self-declaration — the campaign-known MIT/Apache duality (STATUS.md W1-prep item 3: row-of-record MIT kept); observation O-3 |
| C7 | Full reads of register files: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, `FC01-vesting/pascard/claim.pascard`, `FC02-hello-owner/pascard/port.pascard`, `FC05-vault-claim-cancel/pascard/vault.pascard`, `FC06-htlc-hashlock/pascard/port.pascard` | artifact forms compared token-by-token (§3) |
| C8 | Full read of `sections/pascard.md` (PAS-01..PAS-21 + parse-gate note) and `REVIEW-RUBRIC.md` | sanction basis for §3/§4; scoring basis |
| C9 | Reads of cited precedents: `CU-019…pascard:37-46` (shell 2 + typed placeholder const), `CU-039…pascard:64-88` (shell 2 const + case, `StartsAfter(Datum.lock_time)` :79), `CU-041…pascard:42-58` (`StartsAfter(Datum.lockUntil)` :52), `CU-005…pascard:37-60` (two bare-accept case arms :48-52) | every precedent citation in the header/LIMITATIONS verified in place |
| C10 | `grep -rn "const.*:.*Integer" examples/corpus-idiomatic/ --include="*.pascard"` | only two hits: this artifact :80 and `CU-205-donation.pascard:77` — CU-205 is W2-queued (no review-log rows, no dossier), so LIMITATIONS bullet 10's "no direct precedent in the accepted set" is accurate (§3, legality ruling) |
| C11 | Ledger reads (read-only): `coverage.jsonl` CU-011 pascard row; `catalogue-map.jsonl` + `units.jsonl` CC-0011 rows; `grep -c "CU-011" review-log.jsonl` | coverage: sha match, `parse_exit 0`, `parsed-clean`, diagnostic `name: CardanoFoundationTemplateCrowdfund`, `gate_verdict OK`, lane `w2-cu-011-pascard`, review `queued (W2 round 1)`; catalogue/units: repo/commit/path/sha/license MIT/category Crowdfunding/purpose spending all match SOURCE.md + header; review-log has **no** prior CU-011 round (count 0) → `reviewer: queued` is correct per PAS-21(1) |
| C12 | Lane-id census: `grep -h "^   lane:"` over all W1/W2 pascard artifact headers vs `grep -o '"lane": …' coverage.jsonl`; CU-039 acceptance state read from its coverage row | **every** W2 pascard header is zero-padded (`w2-cu-0011`…`w2-cu-0212`); **every** coverage row is unpadded (`w2-cu-011`…); the identical padding state stands **accepted** at W1 (CU-039 header `w1-cu-0039-pascard` vs coverage `w1-cu-039-pascard`, coverage `"review": "ACCEPT (W1 round 1)"`, `"state": "accepted"`) — see O-1 |
| C13 | Artifact hygiene greps: non-ASCII (`LC_ALL=C grep '[^ -~]'`), tabs, trailing whitespace, final newline, max line length, header key order | 4 em-dash lines in the header comment (accepted precedent: CU-041 has 3, CU-039 has 6 — comment text, parser-accepted); 0 tabs; 0 trailing-whitespace lines; final byte `0a`; max line 95 chars at :79 (the sha256 header line); 12 header keys in campaign order (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer) |
| C14 | Phase 8 authority spot-check: `grep -n validity PHASE8-DESIGN-ACTIONS.html`, lines 234/367 region | validity-view paragraph (effective finite lower bound) corroborates PAS-16's strict/effective-bound mapping authority |
| C15 | W1 calibration read: `reviews/w1-r1/CU-211-pebble-linear-vesting-pascard/REVIEW.md` (F-2 lane-id finding, date observation, verdict form) and `reviews/w1-r2/…` (resolution path) | campaign precedent for treating header/ledger lane-token mismatch as wave-systemic with controller reconciliation (see O-1) |

## 2. Class 1 — Fidelity (blocking): PASS

Full leg-by-leg trace of the source against the artifact; every dropped leg has a
LIMITATIONS entry, and no leg is altered or inverted:

| Source leg (crowdfund.ak) | Artifact / disposition | Recorded |
|---|---|---|
| Validator params `beneficiary, goal, deadline` (:27-31), "fix the campaign at script-hash time" (:15) | `beneficiary` → typed 56-zero placeholder const (:79); `deadline` → typed Integer 0 placeholder const (:80); `goal` dropped outright; datum relocation declined with policy-change reasoning (donor-authored continuation datum would make params donor-settable) | header :34-47; LIMITATIONS bullets 2, 9 |
| WITHDRAW `valid_after(validity_range, deadline)` (:47) | `require Context.Validity.StartsAfter(deadline);` (:88) — STRICT spelling per PAS-16 (vodka 0.1.23 pin verified, C5) | expressed |
| WITHDRAW `lovelace_of(spent) >= goal` (:48) | dropped — no lovelace accessor/Value op (PAS-15(11)/(12)) | LIMITATIONS bullet 2 |
| WITHDRAW `key_signed(extra_signatories, beneficiary)` (:49) | `require Context.Tx.SignedBy(beneficiary);` (:89) | expressed |
| RECLAIM ledger sum `dict.filter/values/reduce` (:56-60), `donated == lovelace_in` split (:62) | collapsed to the common `valid_after` leg (:93); split unrecoverable | LIMITATIONS bullet 3 |
| RECLAIM True-arm `lovelace_in <= goal` (:67); False-arm continuing output + InlineDatum (:73-76), anti-replay `donors_removed` (:80-88), conservation (:89), `lovelace_in < goal` (:91), signer-must-be-donor filter (:58) | all dropped | LIMITATIONS bullets 4-6 |
| RECLAIM shared `valid_after(deadline)` (:66, :90) | expressed (:93) — header's "both source sub-arms carry it" verified | expressed |
| DONATE continuing output + inline decode (:101-105), ledger-sum == new balance (:106-114), pot growth (:111-113) | every leg inexpressible → documented fail-open bare accept (:84-86), CU-005 Bid/Withdraw precedent (C9: `CU-005…pascard:48-52`) | LIMITATIONS bullet 7; header :55-58 |
| `None -> True` datum-less unlock (:121) | survives only as side effect — artifact reads no datum, so datum-less and datumed spends accept alike; two-policy split unrecoverable | LIMITATIONS bullet 8; header :58-61 |
| `else(_) { fail }` non-spend purposes (:125-127) | implicit in the `purpose spending` pin; validator-declaration form is a PAS-15(2) gap | LIMITATIONS bullet 11; header :71-73 |
| Datum `CrowdfundDatum{ wallets: Pairs<VerificationKeyHash, Int> }` (:23-25) | no datum record declared — map-of-pairs field has no surface type (PAS-15(9)); evidenced field types are PaymentKeyHash/Integer only (PAS-04); every arm would leave it unread | LIMITATIONS bullet 1; header :44-47 |
| Redeemer constructors DONATE/WITHDRAW/RECLAIM (:18-20) | `type CrowdfundAction = (Donate, Withdraw, Reclaim);` (:81) — source order preserved, wire positions 0/1/2 keep their own policies (PAS-18) | header :21-23 |

Posture audit (PAS-19): this surface has no `reject` (PAS-15(4)), so per-arm
fail-closed is not directly spellable. The artifact takes rung (a)
(expressible-subset faithful translation) on every arm: Withdraw keeps its two
expressible legs, Reclaim keeps its one expressible leg, Donate's expressible
subset is empty (bare accept = the (a) outcome, documented with the CU-005
precedent). The placeholder consts make Withdraw fail-closed as written (no real
key equals 56 zeros — header :67-69) and the Reclaim time guard vacuous until
instantiation (LIMITATIONS uncertainty 2) — both stated, neither hidden. The net
acceptance relation is stated per-arm and in aggregate ("neither weaker nor
stronger", header :63-71; LIMITATIONS bullet 9) — PAS-19's mandatory net-relation
sentence is present and, on my own reading of the artifact's behavior as written,
accurate.

No silent simplification found. Every source line citation I tested is exact.

## 3. Class 2 — Surface legality (blocking): PASS

Sanction basis is the two registers (locked fixture + FC00-FC07) as extended by
PAS-16..PAS-21 and the accepted-artifact precedents; route acceptance was NOT
used as the legality test (rubric §2 caveat).

- **Shell:** the file is exactly PAS-17 shell 2 — `program N;` (:76) /
  `params Context` (:77) / `purpose spending` (:78) / const + type declarations
  (:79-81) / `begin … end.` (:82-97). No era clause, no hybrid. Attested by
  accepted CU-019 (`:37-44`), CU-039 (`:64-72`), CU-041 (`:42-50`) — all shell 2
  with `purpose spending`, all accepted (C9, C12).
- **`const beneficiary: PaymentKeyHash = "00…0";`** (:79) — PAS-08/PAS-21(3)
  disclosed-placeholder form, verbatim the accepted CU-019:40 shape; 56-hex bare
  lowercase literal per PAS-14.
- **`const deadline: Integer = 0;`** (:80) — the lane's flagged generalization
  (LIMITATIONS bullet 10, uncertainty 1). Ruling: **legal composition of
  sanctioned forms, confirmed.** The typed-const declaration form is sanctioned
  (FC02:3; PAS-14 forbids only *untyped* consts); `Integer` is a sanctioned
  scalar type (PAS-04; FC01-claim:5 `deadline: Integer`; PAS-15(10) names
  PaymentKeyHash and Integer the evidenced types); integer literals are
  evidenced (FC04:5 `AuthoritySpent("…", 0)`). Its use site
  `StartsAfter(deadline)` matches FC06:23's `StartsAfter(Datum.deadline)` in
  argument type; const-vs-datum-field provenance for scalars is sanctioned by
  FC02/CU-019. The honest alternative (datum relocation per PAS-21(3) default)
  was declined with correct policy-change reasoning. C10 confirms no accepted-set
  Integer const exists — the extension is novel but compositional, transparently
  recorded, and I confirm it rather than demand weakening.
- **`type CrowdfundAction = (Donate, Withdraw, Reclaim);`** (:81) — PAS-04 enum
  form (FC05:13, FC06:14).
- **`case Context.Redeemer of …`** (:83-96) — PAS-06 exact: bare constructor
  labels, `begin…end` per branch, non-final branches close `end;` (:86, :91),
  final branch closes bare `end` (:95), case closes bare `end` (:96), program
  closes `end.` (:97) — token-identical shape to FC05:15-27. Exhaustive over the
  declared enum; no `otherwise` (none exists in the register).
- **Guards:** `require Context.Validity.StartsAfter(deadline);` — FC06:23 form,
  STRICT per PAS-16 (vodka `valid_after` 0.1.23 pin verified, C5);
  `require Context.Tx.SignedBy(beneficiary);` — FC01-claim:8/FC02:6 form, const
  operand per PAS-08. One condition per line, `;`-terminated, final bare
  `accept` without semicolon — PAS-07 exact. No `and`/`or`, no `if`, no loops,
  no `reject` (PAS-15(4)/(5)/(6) respected).
- **Bare-accept arm** (`Donate: begin accept end`, :84-86) — accepted precedent
  CU-005:48-52 (pilot, r1 ACCEPT; PAS-18's DO example).
- No invented syntax, no pseudo-imports, no embedded UPLC, no cross-language
  leakage. No `uses` module invention (PAS-05 DON'T respected — shell 2 has no
  `uses`).

Parse-clean trap check (rubric §2 / ask A3): the artifact exits 0 on the pre-lock
route — but shell 2 is a PAS-17-sanctioned route-register shell attested by
accepted artifacts, so its sanction stands on authority, not on route acceptance.
No old-register form is present.

## 4. Class 3 — Idiomaticity (quality): PASS

- Naming (PAS-14): program `CardanoFoundationTemplateCrowdfund` — PascalCase from
  the unit slug, matching the accepted CU-019/039/041 naming pattern; type
  `CrowdfundAction` PascalCase; consts `beneficiary`/`deadline` lowercase;
  constructors case-normalized DONATE→Donate etc. exactly as accepted CU-005 did
  (BID/WITHDRAW→Bid/Withdraw, CU-005 LIMITATIONS :14); keywords lowercase
  throughout.
- Layout: FC05-style case layout; one require per line; source conjunct order
  preserved within Withdraw (time :47 before signer :49, the dropped :48 elided)
  — no rule pins guard order and the artifact's order mirrors the source.
- Provenance header: PAS-02 `(** … *)` form carrying all A1 fields, with the
  campaign's accepted long-form disclosure style (CU-039/CU-041 headers are
  similarly discursive; net-relation and posture prose matches the W1-accepted
  granularity).
- No non-idiomatic-but-legal construct spotted; no rewrite suggestion to make.

## 5. Class 4 — Honesty (blocking): PASS

Audited claims, all true:

- Provenance data (repo, pin, path, source sha256, license MIT) — independently
  recomputed and cross-checked against the corpus snapshot, catalogue-map.jsonl
  CC-0011, and units.jsonl (C1, C4, C11).
- Header vodka-pin claim ("pinned sidan-lab/vodka 0.1.23 … aiken.lock") —
  verified at the snapshot (C5).
- Every source line citation in the header and LIMITATIONS — spot-verified
  against my full read (C3); all exact.
- Precedent citations ("shell 2 (CU-019 typed const, CU-039 const + case
  shape)", "CU-005/CU-039/CU-041 precedent" for StartsAfter, "CU-005
  Bid/Withdraw precedent" for the bare accept, "CU-039 waitTime precedent" for
  dropping a value-only parameter) — each verified in place (C9). CU-039 does
  carry a 56-zero `const owner` + datum `lock_time` + case; CU-039's own
  LIMITATIONS records dropping its value-comparison parameter family.
- LIMITATIONS bullet 10 ("no direct precedent in the accepted set" for an
  Integer-typed const) — verified by grep (C10): accurate; the only other
  occurrence (CU-205) is itself W2-queued.
- VERIFICATION.md pascard block — reproduced byte-identical (C2); no fake
  verification data. Coverage row agrees (C11).
- Behavioral honesty: the header's per-arm posture statements (Withdraw
  fail-closed on the placeholder key :67-69; Reclaim/Donate fail-open :64-67;
  datum-less acceptance as side effect :58-61) match the artifact's actual text
  as written. The net-relation paragraph (:63-71) is precise, including the
  "once instantiated Withdraw is strictly weaker" conditioning.
- SOURCE.md "Provenance verified by lane: yes" is a lane-behavior claim I cannot
  audit directly; the underlying provenance data is independently verified
  correct, which is what counts (same treatment as W1-r1 CU-211).
- Lane uncertainties are disclosed candidly (four numbered items), including the
  two judgment calls a reviewer could contest (Integer const; relocation
  refusal). I ruled on both (§3, §2) in the artifact's favor.

No overstated fidelity, no missing limitation, no fabricated data. PASS.

## 6. Class 5 — License/provenance (blocking): PASS (two non-blocking observations)

- 12-key A1 header block complete, campaign key order (C13); every field value
  verified against the corpus/ledgers (C1, C4, C11).
- License MIT verified at the pinned snapshot (C4); MIT is not GPL/AGPL — no
  recorded user decision needed (A8).
- `reviewer: queued (a senior review is pending; you never self-accept)` — no
  prior CU-011 rows in review-log.jsonl (C11, count 0), so bare `queued` is
  correct per PAS-21(1) and the ask's rule.
- **O-1 (non-blocking observation; wave-systemic; controller-owned):** header
  :12 `lane: w2-cu-0011-pascard` is zero-padded while the coverage.jsonl row
  records `"lane": "w2-cu-011-pascard"` unpadded (C11/C12). PAS-21(2) asks for
  ledger-matching ids. Evidence this is not this lane's error: **every** W2
  pascard header is padded and **every** W2 coverage row is unpadded (C12); the
  sibling lane notes record the padded value was pinned verbatim by the (not in
  repo) work order. Decisively, the identical padding state stands **accepted**
  at W1 today — CU-039's header reads `w1-cu-0039-pascard` against coverage
  `w1-cu-039-pascard` with `"review": "ACCEPT (W1 round 1)"`, `"state":
  "accepted"` (C12) — and the T-22 gate normalized only the scheme token
  (cc→cu), not padding, re-stamping 170 rows (STATUS.md :46-51). The W1-r1
  CU-211 precedent routed the analogous mismatch to controller reconciliation at
  the integration gate rather than per-artifact weakening, and STATUS.md records
  lanes "correctly routed wave-systemic items (lane-id/date normalization) back
  to the controller". Consistency with the accepted CU-039 state forbids making
  this blocking here. Controller action (outside this artifact): one wave-wide
  token sweep or a recorded PAS-21(2) carve-out at the W2 integration gate.
- **O-2 (non-blocking observation):** header :11 `date: 2026-09-24` (work-order
  pin, per the sibling lane note; my own ask pins the reviewer date 2026-09-22 —
  the campaign pins dates consistently) vs SOURCE.md :12 `Translation date:
  2026-09-26` and VERIFICATION.md :3 (actual). W1-r1 CU-211 treated the identical
  split as a non-blocking observation ("Consistent wave convention, both dates
  honest"); the T-22 ruling stands: "date tokens stand as work-order pins per
  reviewer rulings" (STATUS.md :50-51).
- **O-3 (non-blocking observation; campaign-known):** the workspace
  `crowdfund/onchain/aiken/aiken.toml` self-declares `license = "Apache-2.0"`
  (C6) while the repo LICENSE is MIT (C4). STATUS.md W1-prep item 3 already
  records this duality with the ruling "row-of-record MIT kept"; the header and
  SOURCE.md correctly carry MIT.

## 7. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard block records command (`dune exec pascard -- parse
<artifact>`, executed via `_build/install/default/bin/pascard`), exit 0,
mechanical state `parsed-clean`, and the diagnostic `name:
CardanoFoundationTemplateCrowdfund | params: [Context] | body: [case]`.
Reproduced independently this session (C2): exit 0 with stdout
`name: CardanoFoundationTemplateCrowdfund` / `params: [Context]` / `body:
[case]` — byte-identical. Coverage.jsonl agrees (`parse_exit 0`, `parsed-clean`,
`gate_verdict OK`, `state mechanical-gate-passed`, sha match). Per the style-guide
parse-gate note, route-register artifacts are expected to parse — this one does,
and its clean parse is consistent with sanctioned shell-2 forms (§3), so the
"parses clean but uses old-register forms" trap does not apply.

## 8. A6 determination — **a6_confirmed = true**

(a) Every form the artifact uses is authority-sanctioned (§3: PAS-17 shell 2
attested by accepted CU-019/CU-039/CU-041; guards verbatim FC01-claim:8 /
FC06:23; enum PAS-04/FC05:13; placeholder consts PAS-21(3)/CU-019:40; the one
novelty — the Integer-typed const — is a composition of sanctioned forms,
transparently flagged, and confirmed by this review). (b) There is no parse
failure: the mechanical gate exits 0 and the clean result is reproduced and
logged (§7) — the reproduction-and-logging clause is satisfied vacuously and no
`accepted-pending-route` concession is needed. The artifact is route-clean and
sanction-clean simultaneously; on ACCEPT it may be recorded `accepted` outright.

## 9. Findings summary

| id | class | severity | summary | correction |
|---|---|---|---|---|
| — | — | — | no blocking findings in any of the six classes | — |
| O-1 | 5 (provenance) | non-blocking, wave-systemic, controller-owned | Header lane token `w2-cu-0011-pascard` (padded) vs coverage `w2-cu-011-pascard` (unpadded); identical state already stands accepted at W1 (CU-039); PAS-21(2) ledger-match is a wave-convention item | controller wave-wide token sweep or recorded carve-out at the W2 integration gate; no artifact change demanded by this review |
| O-2 | 5 (provenance) | non-blocking | header date 2026-09-24 (work-order pin) vs SOURCE.md/VERIFICATION.md 2026-09-26 (actual); both honest per the T-22 date-token ruling | none |
| O-3 | 5 (license hygiene) | non-blocking, campaign-known | crowdfund workspace aiken.toml self-declares Apache-2.0 vs repo MIT; STATUS W1-prep item 3 keeps row-of-record MIT | none (already recorded) |

**Verdict: ACCEPT** — the artifact may be recorded `accepted` (parse-clean; no
route concession required). Not REVISE: no repairable defect in any blocking
class — fidelity is fully traced with honest posture records, every form is
sanctioned, and the parse evidence reproduced exactly. Not REJECT: nothing is
fabricated or dishonest; every auditable claim in SOURCE.md, LIMITATIONS.md,
VERIFICATION.md, and the header checked out.

## 10. What I did NOT check

- The W2 work-order text for this lane (not in the repo) — the lane-id/date
  pinning provenance is unverifiable by me; O-1/O-2 rest on the sibling lane
  notes plus the ledger/artifact census (C12), which is sufficient for the
  systemicity conclusion.
- The other four language artifacts of this unit (adabasic/cabol/cardalog/karda)
  beyond reading their LIMITATIONS sections for cross-language posture context —
  each has its own reviewer. The cardalog section's cross-language posture
  divergence note (its fail-closed vs pascard's surface-forced fail-open) is a
  controller reconciliation item (its own CLG-18 note), not a defect of this
  artifact: this surface has no `reject` (PAS-15(4)), so the ladder outcomes
  legitimately differ per language.
- The vodka 0.1.23 library source itself (not vendored in the corpus snapshot) —
  the STRICT reading of `valid_after` rests on PAS-16's adjudicated pin
  (T-17 F-1/F-2, verified independently three times per STATUS.md :62-68), the
  aiken.lock pin (C5), and the Phase 8 validity-view authority (C14). Campaign
  law pins this mapping per helper; re-deriving it is outside this review.
- `src/pascard/` parser internals (whether a guard-free `begin accept end` branch
  or an Integer-typed const has semantic lowering) — surface legality here is
  judged by register sanction per the rubric, not by implementation behavior;
  the parse gate (C2) is the mechanical evidence the campaign requires.
- Positional Constr encoding of the enum (Constr 0/1/2 for
  Donate/Withdraw/Reclaim) — asserted by PAS-18 from Pascal enum positionality;
  not independently verified against a compiler source, same basis as the
  accepted CU-005.
- No corpus code was executed; no ledger files were modified (all ledger reads
  read-only); no builds run.
