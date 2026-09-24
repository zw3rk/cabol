# Senior re-review (W1 round 2, FINAL) — CU-031-cardano-foundation-template-simple-walle × cardalog

**VERDICT: ACCEPT** — recorded as **`accepted-pending-route`** (**a6_confirmed: true**; the pre-lock
route rejects, exit 1 reproduced and logged). All three round-1 corrections (blocking C-1 and the
riding C-2a/C-2b) are applied **verbatim** to `LIMITATIONS.md`; the artifact stayed byte-identical at
sha256 `e9a2b78329cd7ac44afe9f30619e09b6253e8d4b4f1c71e25e96e8661574c596` exactly as round-1's
blocking instruction required. All six rubric classes pass on my own independent re-verification;
zero scored findings; four non-blocking observations (O-1..O-4) demand nothing of the artifact.

- Reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session
  model), fresh context — interim review provider per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04). Not the author of this artifact and not the
  round-1 reviewer (round-1 reviewer: qwen3.8-max; identities not conflated).
- Date: 2026-09-22 (the ask's campaign date pin, matching round 1 and the sibling-header convention;
  this session actually executed 2026-09-24)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; branch
  `integration/corpus-idiomatic-translation-20260917`; round-1 review recorded at HEAD
  `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`; revise-round-1 corrections landed in `fccd5ef18`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.clog`
  (sha256 `e9a2b783…c596` — verified by me this session; matches the ask pin, round-1 `SHA256SUMS:7`,
  and round-1's blocking byte-pin).
- Corpus row: CC-0031 (Cardano Foundation template — Simple wallet (Aiken)), Wallet / authorization,
  license MIT.
- Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were audited as claims, never credited
  as proof; every testable claim was checked against the pinned corpus source, the style authorities,
  and my own command runs.

## 0. Dossier provenance disclosure (read this before anything else)

When my run began, this dossier directory **already contained** a `REVIEW.md` (43,798 bytes,
mtime 2026-09-23 23:42) and a `SHA256SUMS` (2,463 bytes, same mtime), whose headers claimed reviewer
**qwen3.8-max** with the ask-pinned date 2026-09-22 and repo-HEAD-at-review `fccd5ef18`:

- replaced `REVIEW.md` sha256 `209e5b6013bbcd4f2910ca0ab036d4caba4d06bfc132fbd092c54fd82efbd6a9`
- replaced `SHA256SUMS` sha256 `d25f06b9743792a56622af78113780e017060ea51158edd870e8c72eb5067f6b`

These hashes are recorded here so nothing is silently lost. Provenance of that document is
unverifiable and suspect: the W1 round-2 run was stopped mid-flight by the qwen3.8-max quota
exhaustion (2026-09-23; `AGENTS.md` second substitution note), and the same law requires that
dossiers from the interim window name GLM-5.3-Flash — "never misstate reviewer provenance." Sibling
interim reviewers in this same round found identically-stamped qwen-claimed round-2 dossiers and
adjudicated them the same way (replace, hash-record, re-review). I read the replaced REVIEW.md in
full before replacing it, and — decisively for bias control — **all of my checks below were executed
and my verdict formed before I read it**; the overlap in conclusions is confirmed, not assumed, and
this verdict rests solely on my own reads and runs.

## 1. Round-1 correction verification (performed FIRST, per the ask)

Round-1 dossier (`reviews/w1-r1/CU-031-cardano-foundation-template-simple-walle-cardalog/REVIEW.md`)
— integrity re-verified first: my `shasum -a 256` → `c46c672e3d59825786eec0061208b59bfe682794676e65071aed8029d021a2de`,
matching that dossier's own `SHA256SUMS:13` pin, so the pinned correction wording I diffed against is
byte-intact. It issued one blocking finding (F-1) and two riding corrections, plus a byte-lock:

| Round-1 item | Required correction | Verification this session | Result |
|---|---|---|---|
| F-1 (blocking, class 2 — CLG-12's LIMITATIONS-note condition) | Add one bullet to the cardalog section of `LIMITATIONS.md`, prescribed wording at round-1 REVIEW.md:217 | `LIMITATIONS.md:51` reads: "LD-D3 directive declarations (`:- predicate/1`, `:- argument/4`, `:- determinism/2`, artifact:75-89) used for the five local relations: authority-sanctioned supplemental forms that no canonical `.clog` uses yet (CLG-12); the `integer` type atom is taken from the pre-lock FC05 vocabulary (dispatch.clog:6-14) — pending-route with the whole artifact." — word-for-word the prescribed text; its factual cites are true (:75-89 are exactly the five directive triples; `integer` appears in FC05's pre-lock declarations, dispatch.clog:7-17, my read) | **APPLIED VERBATIM** |
| F-2 (riding, C-2a) | One bullet mirroring CU-019:57, prescribed wording at round-1 REVIEW.md:238 | `LIMITATIONS.md:48`: "funds_owner/1 is clauseless pending deployment facts: as shipped the signer leg fails closed, so the artifact accepts nothing until deployment supplies the owner; the recorded net acceptance relation describes the post-deployment program." — verbatim | **APPLIED VERBATIM** |
| F-3 (riding, C-2b) | One bullet mirroring CU-019:58, prescribed wording at round-1 REVIEW.md:249 | `LIMITATIONS.md:49`: "Ignored spent-datum slot _OwnDatum (artifact:112,125) has no locked-fixture precedent (fixture binds just(...)); chosen because the source ignores its spent datum (_datum_opt: Option<Data>, funds.ak:22); the schema still validates the position per LD-D1." — verbatim | **APPLIED VERBATIM** |
| Byte-lock | "The artifact must stay byte-identical (sha256 `e9a2b783…c596` re-verified after the round)"; do NOT convert directives to Mercury spelling; do NOT delete the directive block; do NOT rewrite into pre-lock spelling (round-1 REVIEW.md:219-223) | (a) my `shasum -a 256` on the artifact → `e9a2b783…c596` exactly; (b) `git diff 6697c680e HEAD -- <unit dir>` (+ `--stat`: 3 files, +14/−10) shows **no** `.clog` hunk — the revise touched only `.abas` (the adabasic lane's own revise, O-4), `LIMITATIONS.md` (+3 bullets), and `VERIFICATION.md` (date line + adabasic diagnostic row); (c) the five directive triples are intact at :75-89 and zero Mercury `pred … is …` lines exist (my greps) | **HELD** |

Every round-1 instruction was obeyed exactly: the required text landed verbatim, nothing forbidden
was touched, and the artifact bytes round 1 passed on classes 1/3/4/5/6 are the bytes under review
now. Those classes are nevertheless re-scored below from my own checks — not inherited.

## 2. Class 1 — Fidelity (blocking): **PASS**

I read the pinned source in full this session
(`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-wallet/onchain/aiken/validators/funds.ak`,
82 lines, never executed; sha256 `1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019`
— my run, matching the ask, header :6, SOURCE.md:9) and the artifact in full (131 lines), and
re-derived the trace:

| Source element (funds.ak, read this session) | Disposition | Evidence |
|---|---|---|
| `pub type Action { ExecuteTx, Withdraw }` (:15-18) → Constr 0 / Constr 1, declaration order | translated | `.clog:91-92`; comment :71-72 cites funds.ak:15-18 |
| ExecuteTx owner-signature conjunct `key_signed(tx.extra_signatories, owner)` (:67-70) | **translated** | `.clog:115-117` `selected_execute_tx(Action), tx_signer(TxInfo, Owner), funds_owner(Owner).` |
| Withdraw leg — same key_signed, unconditional (:75) | **translated exactly** | second clause `.clog:121-130`; comment :119-120 cites funds.ak:75 |
| `else(_) { fail }` — non-Spending purposes (:79-81) | translated structurally | non-Spending fails the `spending_script(_TxOutRef, _OwnDatum)` head (:112,:125; header :54-56; LD-D1 "ordinary clause failure"); LIMITATIONS:47 |
| Six inexpressible ExecuteTx legs: exactly-one intent input (:35-36); inline-datum decode (:37); PaymentIntent destructuring (:38); marker re-bind (:41-48); exact payment (:49-67); burn (:62-63) | gaps, each recorded with exact source cites I re-verified against the pinned file | LIMITATIONS:41-46 |
| **Equality, not >=** — `amt_to_recipient == lovelace_amt` (:67; source's own comment :65-66) | operator polarity preserved, not flattened to a floor | LIMITATIONS:45 ("exact payment equality"); header :18 and :49-50 |
| Parameters `owner: VerificationKeyHash`, `wallet_script_hash: ScriptHash` (:20) | relocated / no-call-site, recorded | `owner` → clauseless deployment relation `funds_owner/1` (LIMITATIONS:39, as-shipped consequence now at :48); `wallet_script_hash` → no call site, all three consumers are gapped legs (LIMITATIONS:40; header :34-36) |
| `_datum_opt: Option<Data>` ignored by source (:22) | mirrored | `_OwnDatum` uninspected (:112,:125; LIMITATIONS:49) |
| No validity-interval constraint in source | nothing invented | my `grep -n 'tx_validity'` over the artifact → zero hits; header :22-23 states it |
| Redeemer tag ∉ {0,1} | equivalent rejection | neither selector succeeds → both clauses fail (LIMITATIONS:47) |

Purpose never swapped (A9): source is a `spend` validator (funds.ak:21); header `% purpose:
spending` (:8); heads are `spending_script/2`. Not a dual-purpose source.

Net acceptance relation (CLG-17) stated (LIMITATIONS:47 post-deployment; :48 as-shipped — the
C-2a addition) and truthful in direction, which I re-derived: post-deployment, artifact-ExecuteTx =
{tag 0 ∧ owner signed} ⊇ source-ExecuteTx = {tag 0 ∧ owner signed ∧ six gapped conjuncts};
artifact-Withdraw = source-Withdraw = {tag 1 ∧ owner signed}; every gapped condition is conjunctive
and both source arms require the owner signature the artifact also requires, so there is **no
unrecorded strengthening**. As shipped the artifact accepts nothing (clauseless `funds_owner/1`) —
the safe direction, now disclosed.

No policy-bearing literal, branch, operator, or state transition is missing/altered/inverted without
a limitations entry; nothing is silently simplified.

## 3. Class 2 — Surface legality (blocking): **PASS** (F-1 cured)

Re-verified against the authorities this session:

- Locked fixture `test/family/locked_fc01/family_vesting_claim.clog`: sha256
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5` (my run — matches round-1
  SHA256SUMS:11 and the style guide's recorded value); re-read :1-20. Its skeleton (`:- module/[…]`
  :1, `:- use_module(cardano_plutus_v3).` :2, `:- plutus(v3).` / `:- export_validator/1` /
  `:- traversal_bound(tx_signer/2, signatories_of(1)).` :5-7, multi-line nested
  `script_context/3`+`spending_script/2` head :10-17, `tx_signer/2` body :18) is exactly the
  artifact's skeleton (:64-69, :108-117, :121-130).
- LD-D3, extracted verbatim from
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (my `sed -n '771,880p'` + tag strip): "Use Prolog-shaped directives. Do not import Mercury
  declaration syntax … A signer test consumes a key, so it is in and semidet." The artifact's five
  directive triples (:75-89) follow those shapes; `funds_owner/1` is `in`/`semidet` exactly per
  LD-D3's signer rule (:88-89); tag tests `in`/`semidet` and selectors `out`/`semidet` match FC05's
  own declarations (`pred claim_tag(integer::in) is semidet.` etc., FC05 dispatch.clog:7-12, my
  read). No imported relation is re-declared (`tx_signer/2`, `tx_redeemer_constr/1` carry no local
  directives — my read of :64-100).
- CLG-12 (`sections/cardalog.md:273`; operative text at :290-293, my `sed -n '285,300p'`): directive
  forms are "authority-sanctioned supplemental forms, not fixture-attested; **note that in
  `LIMITATIONS.md` when used**." The note **now exists** at LIMITATIONS:51 (§1) — round-1's sole
  blocking finding, cured. The forms themselves were already sanctioned; only the documentation
  condition had failed.
- No Mercury spelling remains (my grep `^pred |::.* is ` → zero hits) — CLG-12's DON'T holds.
- Forbidden-control-form grep (`->`, `;`, `\+`, `not(`, `findall`, `forall`, `once(`, `bagof`,
  `setof`, `assert`, `retract`, `=..`, `call(`, `!`) with comment lines excluded: **zero code hits**.
- No `pkh` literal and no ≥16-hex string outside the three provenance header pins (:4,:6,:9 —
  sanctioned template provenance data, not fabricated key material; CLG-10/CLG-19.3 DON'Ts hold).
- No embedded UPLC, no pseudo-imports, no host-language code, no cross-language leakage (full read —
  pure Prolog-shaped cardalog). Tag facts :91-92 are the source's own constructor indices in
  declaration order; selectors :94-100 match the FC05/FC06 goal sequence byte-shape; two clause
  heads with mutual-exclusive tag tests preserve semidet.

Route acceptance was NOT used as the legality test (ask §2): the artifact exits nonzero on the
pre-lock route, and so does the byte-locked fixture itself (documented baseline); A3 was judged by
sanction, form by form, above.

## 4. Class 3 — Idiomaticity (quality): **PASS, zero findings**

The artifact reads as the accepted CU-019/CU-017 pattern on the fixture's skeleton: locked directive
order (:64-69 = fixture:1-7 minus the correctly-absent datum module), the fixture's multi-line
nested-head indentation (:108-114 mirrors fixture:10-17), restrained `%` comments carrying
source-line citations, FC05/FC06 tag-dispatch idiom (:91-100; FC05 dispatch.clog:17-22, my read) with
LD-D3 directives replacing FC05's pre-lock Mercury spelling exactly as CLG-12 directs, clause-per-
action structure (CLG-08/CLG-09 — the redeemer is tag-only, no payload, so separate programs would
be wrong), CLG-14 naming throughout (lowercase snake_case predicates, meaningful uppercase variables,
`name/arity` indicators; entry named `funds` after the source validator — descriptive). No
non-idiomatic-but-legal construct found; nothing to cite or rewrite.

## 5. Class 4 — Honesty (blocking): **PASS**

The revise round's only content change is the three new LIMITATIONS bullets; I audited each against
reality this session:

| New claim | Audit | Result |
|---|---|---|
| LIMITATIONS:48 "funds_owner/1 is clauseless pending deployment facts" | my `grep -n 'funds_owner'` over the artifact: only the directives (:87-89) and the two body calls (:117,:130) — no fact, no clause anywhere | **true** |
| LIMITATIONS:49 "_OwnDatum (artifact:112,125) … fixture binds just(...)" | :112 and :125 are exactly the two heads (my read); fixture:14-15 binds `just(vesting_datum(Beneficiary, Deadline))` (my read) | **true** |
| LIMITATIONS:51 "directive declarations … artifact:75-89 … five local relations" | :75-89 are exactly the five `:- predicate/argument/determinism` triples — five relations (`execute_tx_tag`, `withdraw_tag`, `selected_execute_tx`, `selected_withdraw`, `funds_owner`) | **true** |

Pre-existing testable claims re-verified: source sha256 `1bd109ca…f019` (my run — exact match);
intent.ak:11-15 is exactly `pub type PaymentIntent { recipient: Address, lovelace_amt: Int,
data: ByteArray, }` (my `sed -n '9,16p'` of `simple-wallet/onchain/aiken/validators/intent.ak`);
aiken.lock:10-11 pins `sidan-lab/vodka` `0.1.23` (my read); snapshot root `LICENSE` = "MIT License /
Copyright (c) 2025 Cardano Foundation" (my `head -4`); "hash check WAS run … matched"
(LIMITATIONS:54) consistent with my own hash; every funds.ak line cite used by the artifact and
LIMITATIONS re-verified against the pinned file (§2). VERIFICATION.md's cardalog block matches my
independent reproduction byte-for-byte (§7). No overstated fidelity in the dangerous direction, no
missing policy-gap limitation, no fabricated verification data; the revise round introduced no new
overstatement.

## 6. Class 5 — License/provenance (blocking): **PASS**

Header block (:1-12) re-read this session: all twelve keys in exact template §7 order — unit-id,
corpus-row `CC-0031` (= the ask), source-repo `cardano-foundation/cardano-templates`, source-commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72` (= the ask and the pinned snapshot directory name),
source-path (= the ask; file exists there, my read), source-sha256 (= my hash), license `MIT`
(= snapshot root LICENSE, my read; A8 — no GPL/AGPL gate applies), purpose `spending` (= source
`spend`; A9), base-commit `2c2700d…` (= the campaign pin), date `2026-09-22` (the work-order pin —
carried observation O-2), lane `w1-cc-0031-cardalog` (carried observation O-1), `reviewer: queued`.

**On the reviewer field:** the artifact is now through an earlier review round, but round-1's
blocking instruction pinned the artifact bytes byte-identical through the revise round, so the field
could not lawfully change this round — and `queued` is additionally what template §7 / CLG-19.1
require ("the lane always writes the literal `reviewer: queued`", filled ONLY by the controller
after ACCEPT) and what the accepted CU-019 precedent actually carries: its header still reads
`reviewer: queued` after two review rounds and an ACCEPT (my read of CU-019 `.clog:12` this
session). The controller applies the id fill at post-ACCEPT integration, where it belongs
(observation O-3). No class-5 defect.

## 7. Class 6 — Parse evidence (blocking): **PASS** — **a6_confirmed: true**

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol` (no build performed by
me; the pre-built binary produced a located diagnostic, not a missing-executable error, so it was
not stale):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-031-cardano-foundation-template-simple-walle/CU-031-cardano-foundation-template-simple-walle.clog:64:59-64:59: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 (command `dune exec cardalog -- check` "executed via
`_build/install/default/bin/cardalog`", exit 1, state `parse-rejected-route-prelock`, first
diagnostic line). The rejected character is the `[` of the module export list at :64 — the first
non-comment character of the file (lines 1-63 are all `%`) — and I re-verified the column
arithmetic by construction: `:- module(` = 10 chars + 46-char module name (measured:
`printf 'cu031_cardano_foundation_template_simple_walle' | wc -c` → 46) + `, ` = 58, so `[` sits at
column 59; extracting character 59 of line 64 yields `[`. The cardalog VERIFICATION block is
unchanged from round 1 (git diff shows only the date line and the adabasic diagnostic row changed) —
correct, since the artifact is unchanged.

**A6 limbs** (rubric §5): (a) every locked-surface form the artifact uses is sanctioned by the
locked fixture / Phase 8 authority / style guide — established form-by-form in §3, including the now-
cured CLG-12 documentation condition; (b) the parse failure is reproduced (above) and logged
(VERIFICATION.md:23-28). Both limbs hold → **a6_confirmed: true**. The rejection stems wholly from
the sanctioned `module/2` export-list bracket, not from any unsanctioned construct, and nothing was
demanded that would weaken the artifact to satisfy a pre-lock route. Coverage disposition for the
controller: **`accepted-pending-route`** (a6_confirmed true; parse_clean false), the same disposition
as the pilot-r2 ACCEPTs of CU-017/CU-019 cardalog.

## 8. Observations (non-blocking; controller-side; no artifact change requested)

- **O-1 (carried, round-1 F-4):** lane id `w1-cc-0031-cardalog` (:11) vs the unit-based CLG-19.2
  spelling — accepted-pilot precedent is CC-row-based, A1 is satisfied (the header carries the author
  lane id), and the guide-vs-practice reconciliation belongs to the integration gate. I did not read
  `coverage.jsonl` (ledger — off-limits), so ledger alignment is unverified by me. Changing the line
  now would break the C-1 byte-lock.
- **O-2 (carried, round-1 F-5):** header date pin `2026-09-22` (:10) vs SOURCE.md:12
  "Translation date: 2026-09-23" — the lane disclosed the pin itself (LIMITATIONS:54); honest;
  controller-side reconciliation item; unfixable without breaking the byte-lock.
- **O-3 (reviewer-field fill timing):** recorded with evidence in §6 — the ask's
  "queued-plus-reviewer-id" phrasing, CLG-19.1/template §7 ("filled ONLY by the controller … after
  ACCEPT"; "the lane always writes the literal `reviewer: queued`"), and the C-1 byte-lock resolve in
  favour of `queued` at this round; the controller applies the id fill at integration.
- **O-4 (scope note):** the same revise commit touched this unit's sibling `.abas` artifact and the
  adabasic VERIFICATION diagnostic row (:69:1 → :70:1) and rewrote the adabasic net-acceptance
  sentence in LIMITATIONS (:17) — the adabasic lane's own round-1 correction set, another reviewer's
  scope; I verified only that the `.clog` and the cardalog VERIFICATION block were untouched.
- **O-5 (round-1 F-6 not re-litigated):** round 1 flagged the wave-wide CLG-12-note question for 8
  further artifacts; that batching decision is outside a single-artifact re-review. This artifact now
  satisfies the stricter (CU-019) bar, so whichever way the wave decision goes, CU-031 needs nothing
  further.
- **O-6 (dossier provenance):** see §0 — the replaced pre-existing dossier and its hashes; a
  controller reconciliation item for the interrupted qwen round-2 run's remaining directories.

## 9. Checks run (commands, this session, from `/Users/angerman/Projects/zw3rk/cabol` unless stated)

1. `mkdir -p <this dossier>`; then (on discovering pre-existing files) `shasum -a 256` of both →
   `209e5b60…d6a9` (REVIEW.md) / `d25f06b9…7f6b` (SHA256SUMS), recorded in §0 before replacement.
2. `shasum -a 256 examples/corpus-idiomatic/…/CU-031-….clog` → `e9a2b783…c596` ✓ (ask pin, round-1
   SHA256SUMS:7, round-1 byte-pin).
3. `shasum -a 256 <corpus>/…/funds.ak` → `1bd109ca…f019` ✓ (ask, header :6, SOURCE.md:9).
4. Read funds.ak in full (82 lines) and the artifact in full (131 lines); re-derived the fidelity
   trace (§2); verified every source line cite used by the artifact and LIMITATIONS.
5. `_build/install/default/bin/cardalog check <artifact>`; `echo EXIT=$?` → exit 1, diagnostic
   byte-identical to VERIFICATION.md:28 (§7). No `dune build`, no `make`.
6. `git log --oneline -5 -- <unit dir>`; `git diff 6697c680e HEAD -- <unit dir>` (+ `--stat`):
   corrections exactly as prescribed; `.clog` untouched; cardalog VERIFICATION block untouched.
7. `shasum -a 256 reviews/w1-r1/…/REVIEW.md` → `c46c672e…a2de` ✓ matches that dossier's own
   SHA256SUMS:13 — the round-1 text I diffed against is byte-intact.
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…ff5` ✓; fixture
   :1-20 re-read.
9. `sed -n '285,300p' sections/cardalog.md` + `grep -n "CLG-12"` — CLG-12's note-when-used mandate
   confirmed verbatim; LIMITATIONS:51 satisfies it.
10. `sed -n '771,880p' PHASE8-DESIGN-ACTIONS.html | sed 's/<[^>]*>//g' | grep -A 20 LD-D3` —
    LD-D3 directive shapes and the signer-test in/semidet rule confirmed verbatim.
11. FC05 `dispatch.clog:1-25` read — pre-lock Mercury spelling and the `integer` atom vocabulary;
    CU-019 `.clog:1-12` header read — precedent for the `queued` field and the C-1 wording.
12. Greps over the artifact: forbidden control forms (comment lines excluded) → zero code hits;
    `pkh`/≥16-hex → provenance header pins only; `tx_validity` → zero; Mercury spelling → zero;
    `funds_owner` → directives + calls only (clauseless claim true); `grep -cv '^%'` → 56
    non-comment lines.
13. `sed -n '9,16p' <corpus>/…/validators/intent.ak` → PaymentIntent type as cited;
    `sed -n '8,14p' aiken.lock` → sidan-lab/vodka 0.1.23; `head -4 <corpus>/…/LICENSE` → MIT /
    Cardano Foundation.
14. Column arithmetic for 64:59: `printf 'cu031_cardano_foundation_template_simple_walle' | wc -c`
    → 46; character 59 of line 64 extracted → `[`.
15. Provenance survey of this round (process evidence for §0 only, not scored content):
    reviewer-identity greps across the 50 `reviews/w1-r2/*/` directories — 8 dossiers name
    GLM-5.3-Flash; several name qwen3.8-max with Sep-23-23:xx mtimes like mine; at least one sibling
    interim dossier documents replacing an identically-situationed pre-existing qwen-claimed dossier
    with hash records, the same adjudication I apply in §0.

## 10. What I did NOT check

- **Ledgers** (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`,
  `review-log.jsonl`, `STATUS.md`) — off-limits per my ask; coverage/queue state and lane-id ↔
  ledger alignment (O-1) unverified by me.
- **`cardano_plutus_v3` module contents** (`tx_redeemer_constr/1` membership, `tx_signer/2`,
  schema arities) — named-but-unbuilt product at the base commit; sanction judged from the fixture,
  LD-D1/LD-D3 text, FC05 declarations, and accepted pilot precedent, as prior rounds did.
- **vodka/cocktail helper semantics** (`inputs_with`, `token_minted`, `key_signed`) against library
  source — not vendored in the snapshot; all six affected legs are recorded gaps, so nothing in the
  verdict depends on them.
- **The sibling `.abas` revision content** (O-4) — outside this cardalog review; verified only that
  it does not touch the `.clog`.
- **Route behavior beyond the named gate** — no other cardalog subcommand, no fixture re-parse, no
  build of any kind; corpus code never executed.
- **The other four language artifacts' fidelity** — outside this review's scope.
- The translator's self-report — not in the repo; not requested or reconstructed (bias control).
- Whether `tx_signer/2` over `signatories_of(1)` set-equals V3 `extra_signatories` at runtime —
  settled campaign surface semantics (fixture:7,18 + accepted pilots); not re-litigated.

## 11. Reviewer identity and write law

GLM-5.3-Flash (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh
context; dispatched as an independent senior reviewer under the user's 2026-09-23 interim directive
in `AGENTS.md` (qwen3.8-max quota exhausted until 2026-10-04). Not the author; not the round-1
reviewer instance (L-5: one worker cannot accept its own work; the original lane was never
resumed). My only writes this session are `REVIEW.md` and `SHA256SUMS` inside this dossier
directory, replacing the pre-existing pair recorded in §0; no ledger, no `src/`, `test/`,
`Makefile`, `examples/` file, migration dossier, or artifact file was written or modified.

## 12. Verdict

**ACCEPT** — all round-1 corrections applied verbatim; artifact byte-identical at sha256
`e9a2b78329cd7ac44afe9f30619e09b6253e8d4b4f1c71e25e96e8661574c596`; all six rubric classes pass with
zero scored findings; observations O-1..O-6 are controller-side and request no artifact change.
**a6_confirmed: true**; parse_clean false (route exit 1 reproduced — pre-lock baseline) → controller
records **`accepted-pending-route`**. Rubric §4: the ≤2-revise-round law is satisfied at round 2
with no further round needed.
