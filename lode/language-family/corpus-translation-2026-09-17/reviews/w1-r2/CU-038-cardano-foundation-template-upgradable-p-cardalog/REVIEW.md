# VERDICT: ACCEPT — CU-038-cardano-foundation-template-upgradable-p × cardalog (W1 RE-REVIEW round 2, FINAL)

All round-1 blocking corrections (F-1, F-2) are applied **exactly** as prescribed, byte-for-byte,
in the only file round-1 charged (the cardalog section of `LIMITATIONS.md`). The artifact `.clog`
is byte-identical to its round-1-pinned hash, exactly as round-1 directed. All six rubric classes
pass on independent re-inspection this session. **`a6_confirmed: true`.**
Controller recording: **accepted-pending-route** (A6) — the route rejects the fixture-sanctioned
`[` export list at `:93:59`, reproduced and logged. This is the final revise round; no further
correction is owed on this artifact.

Dossier note: this directory already held a `REVIEW.md`/`SHA256SUMS` pair timestamped
2026-09-23 23:53 from the interrupted round-2 run (self-named reviewer qwen3.8-max). Per the
current dispatch (interim reviewer window; reviewer provenance must name the actual model), this
review replaces it. It was written by an independent instance — this review re-derives every
finding from the artifact, the corpus source, the style authorities, the rubric, and the round-1
dossier's pinned corrections; no sibling round-2 dossier was read.

## Reviewer identity

- Model: GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model),
  fresh context — interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max
  quota is exhausted (resets 2026-10-04). Reviewer provenance is stated as GLM-5.3-Flash, not Qwen.
- Review date: 2026-09-22 (ask-pinned reviewer identity date; session executed 2026-09-24 local).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- Round: W1 RE-REVIEW round 2 (plan T-21/L-5, FINAL revise round) after controller-applied
  round-1 corrections (revise commit `fccd5ef18`, "W1 revise round 1 (L-5)").
- Prior round: `reviews/w1-r1/CU-038-cardano-foundation-template-upgradable-p-cardalog/REVIEW.md`
  (read in full this session) → VERDICT REVISE, findings F-1/F-2, both prescribed as exact bullet
  texts for `LIMITATIONS.md`, with the explicit instruction that the `.clog` needs no change and
  its `f6777ac4…` hash stays valid through the revise.
- Reviewer ≠ author; the translator self-report is not in the repo and was not requested or
  reconstructed (plan §9). SOURCE.md/LIMITATIONS.md treated as controller-assembled claims to
  audit; credited as proof only where independently verified below.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog` (135 lines).
- `shasum -a 256 <artifact>` → `f6777ac416073f9cf6f050d19dfc06711aa23a58ed90817d7ccf5e16b2e6540a`
  — matches the ask, the round-1 dossier `SHA256SUMS:1`, and `coverage.jsonl:93`
  `artifact_sha256`.
- Corpus source read in full (105 lines) and hash-verified this session:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/upgradable-proxy/fullstack/scalus/UpgradeableProxyValidator.scala`
  → `6ea102065058f814b6c1d53086a3bc4fd02d38556ac6d27cd707502175802f2f` — matches the ask's
  expected value, `units.jsonl:33`, `SOURCE.md:9`, and artifact header `.clog:6`.

## Part 1 — Round-1 corrections verified applied exactly

1. **Pinned-bytes check.** `git show f7948f224:<unit>/LIMITATIONS.md | shasum -a 256` →
   `8bef9f30d15c6788ccf97960bab592da8e039b1a9dd68e8083ec8d59db981d99` — identical under both
   pre-revise commits (`6697c680e`, `f7948f224`) and equal to the round-1 dossier's pin; the
   current file hashes `25ca34b21d24634f2272fe83a2d297b748b5280c874c48632a2978e63403f0e0`.
   `git diff f7948f224 -- <unit>/LIMITATIONS.md` shows the cardalog section gained exactly the two
   prescribed lines and nothing else in that section. `git diff --stat HEAD -- <unit>/` is empty,
   so the reviewed bytes are the committed revise state (worktree == HEAD for the unit).
2. **F-1 applied exactly** — `LIMITATIONS.md:49` carries, byte-identical to the round-1 prescribed
   text (verified with `grep -cF` → 1 occurrence):
   `- Net acceptance relation (CLG-17): neither weaker nor stronger than the source overall — strictly wider on the Upgrade leg (gapped shared and continuation guards), strictly narrower on the Call leg (fail-closed); as stated in the artifact header (.clog:79-83).`
   Satisfies CLG-17 (`sections/cardalog.md:404-411`): every LIMITATIONS language section "must
   state the net acceptance relation … DON'T: leave a leg's direction implicit, or claim
   fail-closed without the net relation sentence."
3. **F-2 applied exactly** — `LIMITATIONS.md:50` carries, byte-identical (`grep -cF` → 1):
   `- Redeemer tag dispatch (tx_redeemer_constr/1 + the LD-D3 predicate/argument/determinism directive forms) is pre-lock-attested / authority-sanctioned supplemental only, not fixture-attested — pending-route on the locked surface (CLG-12, CLG-15).`
   Satisfies CLG-12 (`sections/cardalog.md:292-293`): the directive forms are
   "authority-sanctioned supplemental forms, not fixture-attested; note that in LIMITATIONS.md
   when used" — the artifact uses them at `.clog:104-112` and dispatches over
   `tx_redeemer_constr/1` at `.clog:118`.
4. **The `.clog` was correctly not modified.** Recomputed sha256 `f6777ac4…` equals the ask pin,
   the round-1 pin, and the coverage row. SOURCE.md likewise unchanged (`4ed6fec4…` = round-1
   pin). The revise diff touches the sibling-language sections of the shared `LIMITATIONS.md` /
   `VERIFICATION.md` (pascard/karda edits — other reviewers' findings, e.g. the pascard gate
   moving to exit 0 / parsed-clean after its Invoke rename); the **cardalog** section of
   `LIMITATIONS.md` gained only F-1/F-2 and the **cardalog** entry of `VERIFICATION.md` is
   unchanged, which is correct because the `.clog` is byte-identical.

## Part 2 — Six-class scoring (independently re-derived)

### 1. Fidelity (blocking) — PASS

Corpus source re-read in full; every policy-bearing element traced; no silent simplification:

| Source element | Source line(s) | Disposition | Record |
|---|---|---|---|
| `ProxyDatum(logicHash, owner)` field order | :26 | `just(proxy_datum(_LogicHash, Owner))`, source order, owner bound | `.clog:132`, header :85-88 |
| `ProxyRedeemer` Call/Upgrade(newLogicHash) | :28-31 | `call_tag(0). upgrade_tag(1).` declaration-order derivation, disclosed as derivation | `.clog:114-115`, header :35-43, LIMITATIONS:52 |
| `datum.getOrFail(MissingDatum).to[ProxyDatum]` | :49 | Nothing/malformed datum fails the `just(proxy_datum(...))` head — ordinary clause failure | `.clog:132`, header :69-77 |
| `redeemer.to[ProxyRedeemer]` | :50 | tag-only dispatch; unknown Constr ≥2 rejects in both (FromData failure vs no tag match); payload `newLogicHash` undecoded, disclosed | `.clog:117-119`, LIMITATIONS:46 |
| `tx.findOwnInputOrFail(ownRef)` | :51 | dropped, recorded | LIMITATIONS:45 |
| single-proxy-input count (double satisfaction) | :53-59 | dropped, recorded | LIMITATIONS:42 |
| continuation-output same-address filter + inline datum | :61-69 | dropped, recorded | LIMITATIONS:43 |
| value preservation | :71-74 | dropped, recorded | LIMITATIONS:44 |
| Call: withdrawal from `ScriptCredential(d.logicHash)` | :79-80 | fail-closed — `call_tag(0).` kept, no clause selects it, leg always rejects (CLG-17(b)) | `.clog:101-103,114`, LIMITATIONS:40 |
| Call: continuation-datum equalities | :83-84 | subsumed by fail-closed; recorded in header | header :48-50 |
| Upgrade: `tx.isSignedBy(d.owner)` | :88 | **kept exactly**: `tx_signer(TxInfo, Owner)`, Owner bound to datum field 2 | `.clog:135` |
| Upgrade: continuation-datum equalities | :91-92 | dropped, recorded | LIMITATIONS:41 |
| error strings | :95-104 | diagnostics, no on-chain counterpart; recorded | LIMITATIONS:48 |
| purpose (`inline override def spend` — the only purpose defined) | :41-48 | `spending_script/2` head; `purpose: spending` — never swapped (A9) | `.clog:131`, header :8,29-33 |

Net-relation re-derivation (independent; confirms the now-stated sentence is accurate):
**Upgrade leg strictly wider** — every source accept (present valid datum + Constr 1 + owner
signature + structural guards) implies artifact accept, and owner-signed spends without the
continuation/value guards are also accepted (header :65-67). **Call leg strictly narrower** —
the artifact rejects every Constr-0 spend where the source conditionally accepts; fail-closed is
sound because the leg's only security is the inexpressible withdrawal proof (header :50-52: the
leg has no signer requirement). **Overall "neither weaker nor stronger"** (header :79-83,
LIMITATIONS:49) is correct. The rungs match verified precedent: fail-closed = pilot-accepted
CU-017 (`deposit_tag(0).` fact with no selecting clause — re-read at CU-017 `.clog:52-57`,
directive block :36-50); Upgrade expressible-subset = CLG-17(a) default and sibling CU-037's
recorded posture for the same template. Redeemer declaration-order claim cross-checked against
the cited CU-022 precedent (CU-022 `.clog:18-20`: "Scalus derives the Data encoding in
declaration order, so Timeout = Constr 0 and Reveal = Constr 1"). `_LogicHash` is genuinely
non-policy-bearing in the translation: its three source reads (:79, :83, :91) all sit on
untranslated guards (header :69-73); the enclosing schema still checks the position.

### 2. Surface legality (blocking) — PASS

Judged by sanction, not route acceptance (ask §2):

- Header: 12 consecutive `%` keys in template order (`.clog:1-12`); percent comments only
  (CLG-01). Values cross-checked against `units.jsonl:33` (repo, commit `cbc86fc5…`, path,
  source sha256, license MIT, base commit) — all match; source sha256 independently recomputed.
- Skeleton `.clog:93-99` verbatim against the locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog:1-7` (re-hashed this session: `a806be07…`,
  matching `sections/cardalog.md:7`): `module/2` → `use_module(cardano_plutus_v3)` →
  `use_module(proxy_datum_v1)` → `plutus(v3)` → `export_validator(proxy_spend/1)` →
  `traversal_bound(tx_signer/2, signatories_of(1))`. One module, no invented directives (CLG-02).
- Entry head `.clog:127-135` = the fixture:10-17 schema pattern: `script_context/3` +
  `spending_script(_TxOutRef, just(proxy_datum(_LogicHash, Owner)))` — purpose stated
  structurally (CLG-03/CLG-04); fixture:14 attests `spending_script` (re-read).
- Named ignores `_Redeemer` (:130), `_TxOutRef` (:131), `_LogicHash` (:132) each occur exactly
  once (no variable sharing); enclosing schemas still check them (CLG-05; authority LD-D1:
  "None of these forms bypasses validation of its enclosing schema").
- Directive triple `.clog:104-112` is the LD-D3 Prolog-shaped supplemental form (authority
  re-read: "Use Prolog-shaped directives. Do not import Mercury declaration syntax"), spelled as
  accepted CU-017 (tag facts `integer, in, semidet`; selector `integer, out, semidet` — CU-017
  `.clog:36-50`); imported `tx_signer/2`/`tx_redeemer_constr/1` and the exported entry are
  correctly not re-declared (LD-D3). Supplemental status now disclosed at LIMITATIONS:50 (F-2).
- Tag-fact dispatch `.clog:114-119` = FC05 idiom in form (`examples/family/contracts/
  FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`, re-read this session; CLG-08).
- Forbidden-form scan over the full file: no cut `!`, `->`, `;` outside `%` comment prose, no
  negation, `once/1`, `findall/3`, `forall/2`, `bagof/3`, `setof/3`, aggregates, dossier-draft
  headers, Mercury `pred … is` lines, or any CLG-15 construct. No pseudo-imports, no
  host-language lines, no embedded UPLC (A7). The only `[`/`]` in the file is the module export
  list at `:93` — the fixture's own locked spelling. `traversal_bound` matches the relation
  actually used (`tx_signer/2` called at `.clog:135`; no unused bound, LD-D2).

### 3. Idiomaticity (quality) — PASS, no findings

Reads as the locked fixture extended by the accepted CU-017/CU-037 dispatch idiom: head
indentation `.clog:127-133` mirrors fixture:10-17; one `%` line per comment (CLG-01);
snake_case policy-descriptive names (`proxy_spend`, `call_tag`, `upgrade_tag`,
`selected_upgrade`, module `cu038_cardano_foundation_template_upgradable_p` — CLG-14, CLG-02);
uppercase meaningful variables (`TxInfo`, `Owner`, `Action`); `name/arity` indicators throughout.
The fail-closed Call leg is explained at the dispatch site (`.clog:101-103`) and the head
exposure rationale at the entry (`.clog:121-126`), as fixture:9 and CU-017/CU-037 do.

### 4. Honesty (blocking) — PASS

- **The parse record is true.** VERIFICATION.md:25-28 (command, `exit: 1`,
  `parse-rejected-route-prelock`, diagnostic `…clog:93:59-93:59: invalid character '['`)
  reproduced byte-identically this session (class 6). Column check: `awk NR==93 | cut -c59` →
  `[`; `grep -n '\['` shows line 93 is the first `[` in the file — the diagnostic is precise.
  The revise regenerated VERIFICATION.md honestly (date line now "regenerated after W1 revise
  round 1", :3); the cardalog entry is unchanged, correct given the byte-identical `.clog`.
- **Source-line citations resolve.** Spot-checked against the source read in full: :26 datum ✓,
  :28-31 enum ✓, :43-48 spend ✓, :49/:50/:51 ✓, :53-59 ✓, :61-69 ✓, :71-74 ✓, :77-84 ✓,
  :79-80 ✓, :83-84 ✓, :86-92 ✓, :88 ✓, :91-92 ✓, :95-104 ✓. Header :31 "fixture
  family_vesting_claim.clog:14 attests spending_script" ✓ (fixture:14 re-read).
- **Precedent claims verified in the cited files**, not credited on citation (class 1).
- **Gaps recorded, not hidden.** LIMITATIONS:40-48 enumerates all six dropped guard families
  with source line refs, the undecoded redeemer payload, the unresolvable datum module, and the
  error-string disposition; :49-50 now carry the net relation and the supplemental-form note.
  Lane-uncertainties (:52) volunteers both judgment calls (rung-(a) Upgrade; Constr numbering as
  a derivation, not an executed encoder) — the opposite of overstatement.
- **SOURCE.md claims audited:** row CC-0038, repo, pin, path, source sha256, MIT, purpose
  spending — each independently verified against `units.jsonl:33` and the source file; all true.
- **`reviewer: queued` (`.clog:12`) is correct, not a finding.** CLG-19.1
  (`sections/cardalog.md:428-430`): the field "is written `queued` by lanes and filled ONLY by
  the controller … after ACCEPT … never self-fill". The artifact is not yet ACCEPTed, and round 1
  explicitly ordered the `.clog` bytes unchanged. Census this session: 0 of the 34
  `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog` files carry a stamped reviewer id (25
  bare `queued`, 9 `queued` with a pending-review parenthetical) — including units already
  accepted in earlier rounds. Review state lives in the ledger instead
  (`coverage.jsonl:93 "review": "REVISE (W1 round 1) — corrections applied; round-2 re-review
  queued"`).

### 5. License/provenance (blocking) — PASS

A1 header complete: 12 consecutive `%` keys, template order, `%` prefix, line 13 bare `%`.
License **MIT** ✓ (`units.jsonl:33`; A8 — no GPL/AGPL, no user decision needed). Purpose
`spending` = the source's only purpose ✓ (A9). Base commit `2c2700dc…` = campaign pin ✓. Source
sha256 independently recomputed ✓. Non-blocking carry-over (unchanged round-1 N-1; S-9 precedent
→ integration gate, not charged): header `lane: w1-cc-0038-cardalog` (`.clog:11`) vs
`coverage.jsonl:93 "lane": "w1-cu-038-cardalog"`, and header `date: 2026-09-22` (`.clog:10`) vs
SOURCE.md/coverage `2026-09-23`. My census corrects round-1's "34/34 W1" figure: of the 34
`.clog` files, 21 carry `w1-cc-NNNN-cardalog`, 3 already carry the CLG-19.2-conformant unit-based
`w1-cu-NNN-cardalog`, and 10 are pilot artifacts (`pilot-cc-NNNN-cardalog`); dates are 33 ×
`2026-09-22`, 1 × `2026-09-23`. Near-uniform controller-pinned skew, not absolute — recorded so
the controller can normalize W1 headers in one pass if it chooses (would change artifact hashes
and require a gate re-run; outside this final round).

### 6. Parse evidence (blocking) — PASS

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol` (binary used as found —
symlink to `../../../default/src/cardalog/cardalog_main.exe`; **no `dune build`, no `make`**,
barred by the ask):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-038-cardano-foundation-template-upgradable-p/CU-038-cardano-foundation-template-upgradable-p.clog:93:59-93:59: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 and `coverage.jsonl:93` (`parse_exit: 1`,
`parse_state: parse-rejected-route-prelock`, `gate_verdict: OK`), and the same failure class as
the locked fixture's own baseline (the fixture fails at its export list on line 1, this artifact
at its export list on line 93). The rejection is the pre-lock route's inability to lex the
locked `[`, not any property of this translation.

## A6 determination — CONFIRMED (true)

(a) **Every rejected form is sanctioned.** The route rejects at `.clog:93:59`, the `[` of
`:- module(cu038_cardano_foundation_template_upgradable_p, [proxy_spend/1]).` — the locked
fixture's own module spelling (fixture:1; CLG-02); the bracket inventory shows it is the only
`[`/`]` in the file. Every other form is itemized as sanctioned in class 2 against the fixture,
the Phase 8 authority (fc01-cardalog LOCKED; LD-D1/LD-D2/LD-D3 — re-read this session), and
CLG-01..CLG-19; the two authority-sanctioned-but-not-fixture-attested forms (LD-D3 directive
triple; pre-lock-attested `tx_redeemer_constr/1`) are exactly the ones disclosed at
LIMITATIONS:50. (b) **The parse failure is reproduced and logged** — this session (exit 1,
diagnostic verbatim) and in VERIFICATION.md:25-28 and `coverage.jsonl:93`. Both rubric §5
conditions hold → **accepted-pending-route**; the artifact must not be weakened to satisfy the
pre-lock route.

## Checks run (this session)

1. `shasum -a 256`: artifact → `f6777ac4…`; corpus source `.scala` (read in full, 105 lines) →
   `6ea10206…`; locked fixture → `a806be07…`; SOURCE.md → `4ed6fec4…` (round-1 pin, unchanged).
2. `_build/install/default/bin/cardalog check <artifact>` → exit 1, diagnostic reproduced
   byte-identically; `awk`/`cut` column-59 check; `grep -n '\['` first-occurrence check.
3. `git show f7948f224:<unit>/LIMITATIONS.md | shasum -a 256` (round-1 pinned bytes
   `8bef9f30…`); `git diff f7948f224` on LIMITATIONS.md and VERIFICATION.md (exact revise
   deltas); `grep -cF` of both round-1 prescribed bullet texts → 1 each; `git diff --stat HEAD`
   on the unit directory → empty; `git log --oneline -3` on the unit directory (revise commit
   `fccd5ef18`).
4. Full reads: corpus source `.scala`; artifact `.clog`; SOURCE.md; VERIFICATION.md;
   LIMITATIONS.md cardalog section (+ surrounding sections for the revise-diff audit);
   `REVIEW-RUBRIC.md`; `sections/cardalog.md` (CLG-01..CLG-19); locked fixture;
   `FC05-vault-claim-cancel/cardalog/dispatch.clog`; round-1 dossier `REVIEW.md` + `SHA256SUMS`;
   Phase 8 authority `fc01-cardalog` LOCKED section (:369-409) and LD-D1..LD-D3 (:771-842),
   tags stripped.
5. Precedent re-verification in the cited files: CU-017 `.clog:36-57` (directive spelling;
   clauseless fail-closed tag fact) and CU-017 LIMITATIONS cardalog section (CLG-12 note +
   net-relation model sentence); CU-022 `.clog:18-20` (Scalus declaration-order convention).
6. Read-only ledger cross-checks: `units.jsonl:33` (CC-0038 row) and `coverage.jsonl:93`
   (cardalog row: hash, lane, date, diagnostic, parse_exit, parse_state, review, revision
   fields). No ledger file was written.
7. Censuses (read-only grep): lane tokens and dates across all 34
   `examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog`; reviewer-field values (0 stamped
   ids).

## What I did NOT check

- No `dune build`, no `make`, no test suite (barred). The `cardalog` binary was used as found;
  build freshness vs the base commit not independently verified (behavior matches the HARNESS
  baseline failure class exactly; had it reported missing/stale I would have recorded that as a
  finding — it did not).
- Scalus `ToData` enum derivation not verified against an executed encoder (corpus code is never
  executed); disclosed as a derivation in the records.
- Whether `cardano_plutus_v3`/`proxy_datum_v1` resolve as products post-base — precisely the
  disclosed pending-route state (CLG-15 last row), out of scope.
- No semantic/UPLC equivalence check or on-chain evaluation — the route cannot compile
  locked-surface artifacts at this base commit.
- Sibling artifacts (`.abas`, `.cabol`, `.karda`, `.pascard`) and the other language sections of
  the shared LIMITATIONS.md/VERIFICATION.md — other reviewers' scope; cross-language posture
  reconciliation is the controller's integration task.
- Sibling `reviews/w1-r2/` dossiers — not read (verdict independence), other than discovering
  this dossier's own pre-existing pair (replaced; see the dossier note above).
- `campaign.lock.json`, `catalogue-map.jsonl`, `review-log.jsonl`, `STATUS.md` — not read
  (ledger-avoidance beyond the two read-only row cross-checks).
- Not modified: the artifact, any file under `examples/corpus-idiomatic/`, `src/`, `test/`,
  `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any locked-surface
  migration dossier, or any campaign ledger. No corpus code was executed. My only writes are
  `REVIEW.md` and `SHA256SUMS` inside this dossier directory.
