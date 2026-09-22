# Senior review (pilot round 1) — CU-041-cardano-foundation-template-vesting-aike × karda

**VERDICT: REVISE** (round 1 of at most 2 for this artifact; `coverage.jsonl` reads
`"queued (pilot round 1)"` and `review-log.jsonl` carries no prior entry for the karda
artifact — its only CU-041 rows are the CABOL smoke rounds).
**a6_confirmed: false** — the parse failure is reproduced and logged (A6(b) ✓), but the
artifact uses locked-surface forms that are **not** authority-sanctioned (A6(a) ✗):
bracketed vector literals of computed Boolean legs, `+/` over a Boolean vector, and a
lone-`/` comment line that under the cited q slash-comment rules opens an unterminated
block comment. Per rubric §5 the artifact cannot be credited `accepted-pending-route` on
this review.

Four blocking findings (F1–F4, two class-1 fidelity, two class-2 surface legality), all
repairable in one revise round with exact corrections below. No class-4 (honesty)
violation: nothing is fabricated, the recorded verification data is byte-accurate (I
reproduced it), and the lane's limitation record is candid — the two overstated
"preserved" claims are consequences of F1/F2 and are folded into their corrections.
Classes 5 (license/provenance) and 6 (parse evidence) PASS. Class 3 has one cosmetic
suggestion (non-blocking).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), reasoning xhigh,
  fresh context; date 2026-09-22; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present: `git cat-file -t` →
  `commit`, `git log --oneline -1` → `2c2700dcc review(stage0): accept finite R4 exit
  correction`; equals `campaign.lock.json:campaign_base_commit`).
- Pilot review round 1 (campaign plan T-14). Reviewer is not the author (plan I-6/L-5).
- Bias control: the translator's self-report is not in the repo and was not requested or
  reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims under
  audit, not proof; every testable claim was checked against reality (§Honesty below).
- Writes this session: only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No
  campaign ledger, `src/`, `test/`, `Makefile`, `examples/`, FAMILY-CONTRACT-COVERAGE.md,
  LANGUAGE-READINESS.md, or locked-surface-migration file was created, modified, or
  staged (ledgers read-only). Corpus read and hashed only, never executed. No `dune
  build`, no `make`; the parse gate ran the pre-existing installed binary
  `_build/install/default/bin/karda`.

## Materials (all read in full this session; hashes are my own `shasum -a 256` runs)

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.karda`
  — 66 lines (`wc -l`), sha256 `68736d0e7b9cf1e4c6c17ebd125ef6d6166d02257b178440afbb15b2de7594f3` = the hash the ask names ✓.
- **Corpus source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vesting/onchain/aiken/validators/vesting.ak`
  — 139 lines, sha256 `88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef` = expected ✓.
- **Companions:** SOURCE.md, LIMITATIONS.md, VERIFICATION.md in the unit directory.
- **Style authorities:** `lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
  (KRD-01…KRD-15 + verification note); locked exemplar `test/family/locked_fc01/family_vesting_claim.karda`
  (sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = `campaign.lock.json:locked_fixture_digests`
  and the value recorded in karda.md ✓); FC00–FC07 `karda/` examples (FC03 `port.karda`,
  FC06 `port.karda`/`refund.karda`, FC01 `claim.karda` read); Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = `campaign.lock.json:phase8_authority_digest` ✓;
  lines 180–200, 425–445, 860–990 read verbatim); `REVIEW-RUBRIC.md`.
- **Pinned dependency (external):** `vesting/onchain/aiken/aiken.lock` in the corpus
  snapshot pins `sidan-lab/vodka` version `0.1.23` (read ✓). The dependency is **not
  vendored** in the snapshot (`find` for `*vodka*`/`*mocktail*`/`*cocktail*` dirs and
  `*validity_range*` files: no hits) — the lane's claim, verified. `valid_after` was
  read from `https://raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak`
  (WebFetch this session; quoted in F1).

## Source policy (what fidelity is measured against)

`vesting.ak:22-44`: `validator vesting { spend(datum_opt: Option<VestingDatum>, _redeemer: Data,
_input: OutputReference, tx: Transaction) { expect Some(datum) = datum_opt; or {
key_signed(tx.extra_signatories, datum.owner), and { key_signed(tx.extra_signatories,
datum.beneficiary), valid_after(tx.validity_range, datum.lock_until) } } } else(_) { fail } }`.
Datum (`vesting.ak:13-20`): `lock_until: Int` (POSIX ms), `owner: ByteArray`,
`beneficiary: ByteArray`. Lines 46–139 are five mocktail host-side tests (verified:
exactly 5 `test` blocks at lines 71, 85, 99, 113, 127).

---

## Class 1 — Fidelity: **FAIL (two blocking findings, both repairable)**

### F1 (blocking, repairable) — boundary operator `>=` misreads the pinned `valid_after`; the mapping comment asserts the wrong equivalence

- **Artifact:** line 46 `lockPassed:tx[`validity;`from]>=datum`lock_until;`; comment
  lines 42–44 claim "the effective validity start is **at or after** the datum
  lock_until in POSIX milliseconds (Aiken `valid_after(tx.validity_range, datum.lock_until)`)".
- **Source:** `vesting.ak:6` imports `valid_after` from `cocktail/vodka_validity_range`;
  `vesting.ak:36` uses it. `aiken.lock` pins `sidan-lab/vodka` `0.1.23`. Fetched at that
  tag, `valid_after(validity_range, required_timestamp)` destructures
  `validity_range.lower_bound` and matches:
  `(Finite(lower_bound), True) -> lower_bound > required_timestamp`;
  `(Finite(lower_bound), False) -> lower_bound >= required_timestamp`; `_ -> False`.
- **Analysis:** the locked view `tx[`validity;`from]` returns the *effective finite lower
  bound* F: "closed `t` becomes `t`, open `t` becomes `t + 1` millisecond" (authority
  ~977–981; karda.md KRD-09). Restating vodka in terms of F: closed b → `b > t` ⟺ `F > t`;
  open b → `b >= t` ⟺ `b+1 > t` ⟺ `F > t`. So the source's beneficiary time leg is
  **strictly** `F > lock_until`. The artifact's `F >= lock_until` accepts one extra
  millisecond (F exactly = lock_until: source rejects the beneficiary leg, artifact
  accepts). A policy-bearing operator altered with **no LIMITATIONS entry** — the karda
  section is silent on the boundary (contrast: cardalog entry 4 chose strict `>` on the
  same vodka text; pascard entry 3 chose `StartsAfter`; adabasic entry 2 disclosed the
  inclusivity question explicitly and chose `>=` under its own LD-A3 normalization rule).
  KRD-09 is explicit: "**keep the source's comparison direction** (`>` strictly after:
  `ctx`tx`validity`from > d`deadline` …pre-lock route)" — and the locked spelling keeps
  the fixture's shape with the source's operator: `tx[`validity;`from]>datum`lock_until`.
  The source's own tests do not discriminate the boundary (`invalid_before(True,
  1672843961001)` = lock_until+1, `vesting.ak:59,65`), which is why this needs the
  dependency text, not the tests.
- **Exact corrections:**
  1. Artifact line 46: `>=` → `>` (`lockPassed:tx[`validity;`from]>datum`lock_until;`).
  2. Artifact comment lines 42–44: "at or after" → "strictly after", keeping the vodka
     citation.
  3. LIMITATIONS.md karda: add an entry recording the boundary reading — grounded in
     `sidan-lab/vodka` 0.1.23 (pinned in `vesting/onchain/aiken/aiken.lock`, not vendored
     in the corpus snapshot; fetched externally at review/revise time), strict `>` over
     the effective finite bound, source tests non-discriminating at the boundary; note
     the deliberate divergence from the FC01 fixture's `>=` (whose own source was
     inclusive — fixture:5 is direction-faithful for FC01, `>=` is not for CC-0041).

### F2 (blocking, repairable-by-recording) — owner-clawback divergence on unbounded transactions, unrecorded

- **Source behavior:** for a tx with **no** finite validity lower bound (the ordinary
  shape of an owner clawback — no validity interval needed), vodka `valid_after` hits the
  `_ -> False` arm (no abort); `or{key_signed(owner), …}` accepts on the owner leg alone.
  The source's clawback is *unconditional* (`vesting.ak:30-33` comment: "Owner has an
  unconditional clawback path").
- **Artifact behavior:** `tx[`validity;`from]` "rejects when accessed" on "an infinite or
  malformed bound" (authority ~977–981; karda.md KRD-09). Line 46 binds `lockPassed` in
  the policy body; under the q-shaped eager statement semantics the authority assumes
  (bindings evaluate in order; `require` "preserves statement order", authority ~936–940),
  and in any case by the time `pathsMet:+/ claimPaths` (line 53) reduces, both legs —
  hence `lockPassed` — are forced **before** the `require`. So *every* tx, including an
  owner-signed unbounded clawback, accesses the view and rejects. Accept-set strictly
  narrower than the source on the clawback path.
- **Not recorded:** LIMITATIONS karda has no entry for this; worse, artifact comment
  lines 32–34 assert the truth table "(owner alone accepts; beneficiary with time passed
  accepts; otherwise reject) is preserved in-policy" **unconditionally**, and LIMITATIONS
  karda entry 1 asserts "disjunctive semantics preserved". Both overstate (class-1
  consequence, corrected here rather than charged as class-4 dishonesty — see Honesty).
- **No sanctioned avoidance exists:** the locked surface has no branching (KRD-07), no
  dyadic Boolean operators or lazy-or (KRD-15; zero `|` in any `.karda` file — verified),
  and reading `tx[`validity]` sub-fields beyond the documented views is unsanctioned
  guessing (KRD-15(6)). The gap is a locked-surface capability limit → KRD-15's
  prescription is *record it*.
- **Exact corrections:** add a LIMITATIONS.md karda entry: "owner-clawback on a tx
  without a finite validity lower bound rejects under the locked surface
  (`tx[`validity;`from]` rejects infinite bounds on access; policy evaluation forces the
  view on every tx), where the source accepts via the unconditional clawback leg
  (vodka `valid_after` `_ -> False`); no sanctioned conditional/lazy spelling exists
  (KRD-07/15)." Qualify artifact comment lines 32–34 ("owner alone accepts **on a tx with
  a finite validity lower bound**; unbounded clawback txs reject — recorded gap") and the
  LIMITATIONS entry-1 phrase "disjunctive semantics preserved". If the F3 correction takes
  option (a) below (clawback dropped), this finding folds into the dropped-clawback entry
  instead (owner-path rejection then covers the unbounded case), and the beneficiary-leg
  note remains: unbounded + beneficiary-signed rejects in both source and artifact (same
  outcome, different stage).

Everything else in class 1 traces cleanly: datum presence (`expect Some`) → combinator
required-Just datum (authority `unwrapJust`/`spendingValidatorApply`); `_redeemer`
unused → no redeemer parameter in the locked combinator (`userFunc[ctx`tx;typedDatum]`);
`_input` → "checks the spent output reference" is accurate per authority ("`cast[SpendingScript;...]`
checks tag 1, exact arity 2, and the ignored output reference"; wire-boundary row:
"complete TxOutRef"); `else(_){fail}` → non-Spending ScriptInfo rejects at the boundary
(`require["Not a spending script";1=constrTag scriptInfo]`); `key_signed(tx.extra_signatories, …)`
→ `(datum`owner) in tx`signatories` / `(datum`beneficiary) in tx`signatories`
(fixture:4 pattern; membership traverses the complete decoded signatory list per
authority); `lock_until` read from datum, never hardcoded (no numeric deadline literal
anywhere in the artifact's code lines — verified by grep); purpose never swapped
(spending source → `spendingValidator` call site, KRD-03/LD-K3); the five mocktail tests
(vesting.ak:46–139) untranslated with the reason recorded (host-side code, no locked
test combinator) — LIMITATIONS karda entry 3, verified accurate; `ByteArray`→`PubKeyHash`
datum typing recorded (LIMITATIONS karda uncertainty 4) — acceptable as recorded
(fail-closed narrowing at decode; source semantics only ever compare them as signatory
hashes).

## Class 2 — Surface legality: **FAIL (two blocking findings)**

Form-by-form inventory against fixture / authority / karda.md: line 36 `imports:` ✓
(fixture:2 verbatim); lines 39–56 policy lambda `{[tx;datum] … 1b };` ✓ (fixture:3–7);
lines 41/45 parenthesized single-key lookup left of `in` ✓ (fixture:4; authority ~430
"parentheses disambiguate a bracketless lookup on the left of an infix operator");
line 46 index-at-depth `tx[`validity;`from]` ✓ (fixture:5; operator per F1); line 54
`require["msg";scalar]` ✓ (KRD-07); line 55 `1b` ✓ (KRD-12); line 48 `&/` reduction ✓
(authority LD-K1 fragment `allPositive:&/0<amounts`); lines 60–63 combinator application
✓ (fixture:10–13 verbatim shape); line 66 export ✓ (fixture:16 verbatim); slash-comment
header with all A1 tokens ✓ (KRD-02); layer cited ("translated onto the locked Karda
surface", line 15) ✓ (KRD-01); qualified `VestingDatumV1.VestingDatum` ✓ (fixture:11;
module-name collision is a recorded pending-route gap, LIMITATIONS karda entry 4 +
uncertainty 2 — real: the authority's `VestingDatumV1` declares two fields
`` `beneficiary`deadline ``, this artifact reads three: `` `lock_until`owner`beneficiary ``;
advisory to controller below). Not sanctioned:

### F3 (blocking) — bracketed vector literals of computed Boolean legs, and `+/` over a Boolean vector

- **Artifact:** line 47 `unlockLegs:[beneficiarySigned;lockPassed];`, line 52
  `claimPaths:[ownerSigned;unlocked];`, line 53 `pathsMet:+/ claimPaths;`.
- **Sanction analysis:** KRD-15's sanction list is exhaustive ("The locked fixture +
  authority sanction **only**: q bindings/lambdas/application, symbol-key lookup and
  index-at-depth, membership, comparisons, `+/`/`&/` reductions, `require`, Boolean
  atoms, the module/`imports:`/`constrType`/`cast`/`spendingValidator`/`exportValidator`
  extensions, and the documented TxInfo checked views"). A vector-literal *construction*
  is not in it. The locked fixture contains no vector literal (its brackets are only the
  lambda parameter list, application, and depth paths). The authority's policy-operation
  sentence is likewise closed: "q lambdas, bracket application, symbol-key dictionary
  indexing, membership, comparison, semicolon sequencing, and the Boolean atom `1b`"
  (~line 430); its reduction fragment's vectors come from projections/comparisons
  (`outputs[`lovelace]`, `0<amounts`), and the FC03 threshold idiom it endorses converts
  with `int'` first — which KRD-15(5) itself excludes from the locked surface. The only
  bracket-literal attestation anywhere is pre-lock: FC03 `port.karda:28` (string
  literals) and e.g. FC06 `refund.karda:19` `authorized: ["seller"]`. The lane recorded
  exactly this: "extends FC03's attested literal-of-strings spelling … expression
  elements unattested" (LIMITATIONS karda entry 2 + uncertainty 1) and no other corpus
  karda artifact uses the form (verified: the `[expr;expr]` binding pattern appears only
  at CU-041.karda:47,52 across `examples/corpus-idiomatic`). `+/ claimPaths` over
  Booleans (line 53) compounds it: the sanctioned fragment shows `+/` over integer
  amounts and `&/` over Boolean masks; counting Booleans with `+/` without `int'`
  conversion is unattested on any surface. Route acceptance is irrelevant (A3 judged by
  sanction): the pre-lock route dies at line 1 before reaching these forms.
- **Consequence:** A6(a) fails → `a6_confirmed: false`; rubric §5 forbids crediting
  `accepted-pending-route` for forms lacking sanction, and recording a deviation in
  LIMITATIONS does not itself sanction a construct (KRD-15's prescription is *record the
  gap and translate the expressible subset* — not invent the subset's spelling; plan §3
  "no invented syntax").
- **Exact corrections (the revise lane takes whichever authority state is recorded at its
  dispatch; option (a) is the compliant default):**
  - **(a) Re-spell in fully sanctioned forms.** `or{A, and{B,C}}` has no sanctioned
    locked-surface spelling: no dyadic Boolean operators (zero `|` in any `.karda` file —
    verified; dyadic `&` is pre-lock-attested only, e.g. FC01 `claim.karda:18`, and is
    absent from the KRD-15 list), and no sanctioned Boolean-vector construction. Record
    "source disjunction inexpressible on the locked surface (KRD-15-class gap: no dyadic
    or, no Boolean-vector construction)" and translate the expressible subset faithfully —
    the fixture-shaped beneficiary claim path:
    `require["unauthorized";(datum`beneficiary) in tx`signatories];`
    `require["too early";tx[`validity;`from]>datum`lock_until]; 1b`
    (operator per F1), recording the dropped owner-clawback path fail-closed (plan §3
    expressible-subset law; the CU-041 **pascard** sibling set exactly this precedent,
    LIMITATIONS.md pascard entry 1; F2 folds into that entry). The mapping comment
    (lines 21–34) is rewritten accordingly. This yields an artifact whose every form is
    fixture/authority-sanctioned → A6 confirmable at the revise re-review.
  - **(b) Surface extension first.** If the controller/user adjudicates Boolean-vector
    literals (+ Boolean `+/`) as a frozen locked-surface extension — amending karda.md
    with a correction record — the threshold-count spelling may stand (with F1's `>` and
    F2's recorded entry). That adjudication is outside the revise lane's and this
    reviewer's authority; until it is recorded in the style authority, A6 remains false.

### F4 (blocking) — lone `/` comment line opens an unterminated q block comment under the cited rules

- **Artifact:** line 20 is exactly `/` + newline (byte-verified: `od -c` of lines 19–21
  shows `passed.\n/\n/ Mapping:`); the file contains **no** `\` line (`grep -c "\\\\"` → 0).
- **Rule:** authority ~983–985: "Canonical comments follow **q slash-comment rules**",
  citing `code.kx.com/q/basics/syntax/#comments`. Under those very rules, `/` *alone on a
  line* begins a **multi-line** comment terminated only by `\` alone on a line; `/ text`
  at line start is a line comment. A strict locked lexer therefore swallows lines 21–66 —
  the rest of the mapping comment, `imports:`, the policy, the combinator, and the export
  — leaving a file with no validator. The authority's one-sentence gloss ("A slash starts
  a comment at the beginning of a line or after whitespace") does not address the block
  form, and no repo text resolves the ambiguity; the **normative fixture avoids the form
  entirely** (separators are blank lines, fixture:8,14; zero lone-`/` lines — verified).
- **Exact correction:** replace the lone `/` at line 20 with a blank separator line
  (fixture layout practice). Zero semantic cost under either lexer reading.
- **Campaign note (advisory):** 9 of the 10 sibling corpus karda artifacts contain 1–4
  lone-`/` lines (counted per file; CU-005 has none). The controller should adjudicate
  once — either a recorded lexer ruling that a lone `/` is an empty line comment, or a
  sweep of the artifacts — instead of 10 per-artifact findings.

## Class 3 — Idiomaticity: **minor, non-blocking** (quality notes with concrete suggestions)

- The artifact otherwise reads like the locked fixture: same four-part skeleton, same
  comment placements (including fixture:1's policy-purity sentence at line 38), same
  multi-line combinator application, lowerCamelCase legs (KRD-11), deadline read from the
  datum (KRD-09 DO), single-`require` + `1b` shape (KRD-07).
- Suggestion: attach the iterator spellings as in the authority fragment —
  `unlocked:&/unlockLegs;` (line 48) and `pathsMet:+/claimPaths;` (line 53) instead of
  `&/ unlockLegs` / `+/ claimPaths`. The spaced forms are lexically safe (the slash is
  attached to `&`/`+`, and the authority's comment rule fires only for a slash at line
  start or after whitespace; FC03:31 attests the spacing pre-lock), so this is cosmetic —
  but the authority fragment (`total:+/amounts;`) is the canonical locked spelling. Only
  relevant if F3 option (b) is taken; under option (a) these lines disappear.

## Class 4 — Honesty: **PASS** (no REJECT trigger; overstatements folded into F1/F2)

Audited every testable companion claim; none credited as proof:

| Claim (source) | Audit result |
|---|---|
| "no `\|` or `\|/` attested in any .karda file" (LIMITATIONS karda 1) | **True** — `grep -c "\|"` over all `.karda` in `examples/` + `test/`: zero matches in every file |
| FC03:28 literal-of-strings attestation (LIMITATIONS karda 2) | **True** — `authorized: ["070aaa…"; …]` at `examples/family/contracts/FC03-multisig-threshold/karda/port.karda:28` |
| five mocktail tests at vesting.ak:46–139 (LIMITATIONS karda 3) | **True** — test blocks at source lines 71, 85, 99, 113, 127; scaffolding 46–139 |
| KRD-14 forbids inline datum declarations (LIMITATIONS karda 4) | **True** — karda.md KRD-14 DON'T |
| base-commit route rejects the locked surface; check not run by lane (LIMITATIONS karda 5) | **True** — my fixture control run: exit 1, identical diagnostic; VERIFICATION.md attributes the run to the controller |
| `reviewer` left `queued`, no self-acceptance (LIMITATIONS karda 6; artifact line 12) | **True** — coverage row `queued (pilot round 1)`; review-log has no karda-CU-041 entry; `git log -- <artifact>` shows a single commit `be17e1b92`; the earlier "CU-041 revise round 1" (`15157a702`, `git show --stat`) touched only `.cabol` + docs |
| uncertainty 3: dyadic `&` attested FC01–FC07 pre-lock | **True** — FC01 `claim.karda:18`, FC02 `port.karda:17`, FC04 `port.karda:15,22,24`, FC05 `claim.karda:20`, FC06 `port.karda:16,21`, `refund.karda:25` |
| uncertainty 2: `VestingDatumV1` collides with the fixture module's two-field datum | **True** — authority's module declares `` `beneficiary`deadline `` (2 fields); artifact reads 3 fields |
| VERIFICATION.md karda block (command/exit/state/diagnostic) | **True** — reproduced byte-identically (§Class 6) |
| SOURCE.md karda block (row CC-0041, repo, pin, path, sha256, license MIT, purpose spending) | **True** — matches the ask's corpus row and my own hash/git verifications |
| Artifact comment "combinator … checks the spent output reference" (lines 21–24) | **True** — authority: cast "checks tag 1, exact arity 2, and the ignored output reference"; wire-boundary row "complete TxOutRef" |
| Artifact comment "at or after … (Aiken valid_after)" (42–44); "truth table … preserved" (32–34); LIMITATIONS "disjunctive semantics preserved" | **False as stated** — consequences of F1/F2; corrected via those findings. Judged honest-but-wrong (fixture-default spelling + unverified dependency parenthetical; sibling lanes disclosed the same question), not fabricated → class-1 repair, not class-4 REJECT. The campaign's own precedent treated the CABOL smoke's identical residual as a carried minor item (smoke r1 F-5, review-log line 2) |

No fake verification data, no invented provenance, no unrecorded silent simplification
beyond F1/F2 (which are recorded by these corrections). REJECT not warranted.

## Class 5 — License/provenance: **PASS**

Artifact header lines 1–12 carry all twelve A1 tokens in order with correct values, each
verified independently: `unit-id` ✓; `corpus-row: CC-0041` ✓ (ask); `source-repo:
cardano-foundation/cardano-templates` ✓; `source-commit: cbc86fc5d5a2…` ✓ (corpus path +
SOURCE.md); `source-path: vesting/onchain/aiken/validators/vesting.ak` ✓ (file exists at
that path under the pinned commit dir); `source-sha256: 88fa5bb1…` ✓ (my `shasum`);
`license: MIT` ✓ (corpus row per ask); `purpose: spending` ✓ (source `spend` handler +
`else{fail}`; A9 preserved — `spendingValidator` call site, no purpose swap);
`base-commit: 2c2700dcc…` ✓ (exists; = `campaign.lock.json:campaign_base_commit`);
`date: 2026-09-22` ✓; `lane: pilot-cc-0041-karda` ✓; `reviewer: queued` ✓ — correct for
a first-round artifact per the ask's rule (no earlier karda review round exists:
review-log lines 2/4 are the CABOL smoke rounds; lines 1/3 mention karda only inside the
T-11 Stage 0 reviews). License hygiene: MIT row, no GPL/AGPL question (A8 ✓).

## Class 6 — Parse evidence: **PASS** (reproduced; this is the A6(b) limb)

- The check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-041-cardano-foundation-template-vesting-aike/CU-041-cardano-foundation-template-vesting-aike.karda`
  → **exit 1**, stderr: `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
- VERIFICATION.md karda block records: command `dune exec karda -- check <artifact>`
  (executed via `_build/install/default/bin/karda`), exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1,
  column 1: unexpected character` — **byte-identical to my run**. No build was performed
  by me (binary pre-existing; `ls _build/install/default/bin/karda` ✓).
- Control: `karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1,
  same diagnostic at 1:1 — the rejection is the documented pre-lock route behavior
  (karda.md verification note), not artifact-specific. The diagnostic at line 1 column 1
  is the leading `/` of the slash-comment header, i.e. the route rejects the locked
  surface's first character.

## A6 determination — **a6_confirmed: false**

Per the ask and rubric §5, both limbs must hold. **(b) holds:** parse failure reproduced
by me and logged in VERIFICATION.md, matching byte-for-byte; the failure stems from the
pre-lock route rejecting the locked surface at 1:1 (fixture control identical) — not from
the unsanctioned forms, which the route never reaches. **(a) fails:** F3 (bracketed
vector literals of computed legs; Boolean `+/`) and F4 (lone-`/` line ambiguous under the
cited q comment rules) are not sanctioned by the locked fixture, the Phase 8 authority,
or the style guide. Therefore no `accepted-pending-route` may be recorded on this review;
after a revise round implementing F1–F4 (option (a) under F3 yields an every-form-sanctioned
artifact), a re-review can confirm A6.

## Checks run (this session; commands and results)

1. `shasum -a 256 <artifact>` → `68736d0e…94f3` = ask's value ✓
2. `shasum -a 256 <corpus vesting.ak>` → `88fa5bb1…54ef` = ask's/SOURCE.md's value ✓
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (= VERIFICATION.md) ✓
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route-prelock control) ✓
5. `shasum -a 256` fixture → `ad279f33…6153` = campaign.lock + karda.md ✓; Phase 8 HTML → `454ed2ab…9bf4` = campaign.lock ✓
6. `git cat-file -t 2c2700dcc…` → `commit`; `git log --oneline -1` → `2c2700dcc review(stage0)…` ✓
7. `git log --oneline -- <artifact>` → only `be17e1b92` (first round) ✓; `git show --stat 15157a702` → `.cabol`+docs only ✓
8. `grep -c "\|" $(find examples test -name "*.karda")` → all zero (no dyadic or anywhere) ✓
9. `grep -n ":\s*\[" examples/corpus-idiomatic/*/*.karda | grep -v imports:` → only CU-041:47,52 ✓
10. `grep -n " & " examples/family/contracts/*/karda/*.karda` → FC01:18, FC02:17, FC04:15/22/24, FC05:20/22, FC06:16/21, refund:25 (pre-lock dyadic & attestation) ✓
11. `find <corpus> -type d -name "*vodka*"/"*mocktail*"/"*cocktail*"; -name "*validity_range*"` → no hits (not vendored) ✓; `cat vesting/onchain/aiken/aiken.lock` → pins sidan-lab/vodka 0.1.23, stdlib v3.1.0 ✓
12. WebFetch `raw.githubusercontent.com/sidan-lab/vodka/0.1.23/lib/cocktail/vodka_validity_range.ak` → `valid_after` arms quoted in F1 (corroborated by two independent in-repo lane citations: LIMITATIONS cardalog "inclusive lower_bound -> lower_bound > required_timestamp", pascard "only b > lock_until passes")
13. `od -c` artifact lines 19–21 → line 20 = `/\n` (lone slash); `grep -c "\\\\" <artifact>` → 0; lone-slash counts across sibling corpus karda artifacts → 4/4/3/2/1/1/1/1/1/0 (CU-201, CU-032, CU-148, CU-029, CU-112, CU-084, CU-041, CU-019, CU-017, CU-005); fixture → 0 lone-slash lines, blank separators at 8,14 ✓
14. `grep -rn "validity\`from >" …` → strict spelling lives at `FC06-htlc-hashlock/karda/port.karda:19` (karda.md KRD-09 miscites it as `refund.karda:19` — advisory below)
15. `grep "CU-041" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` + coverage row → karda `queued (pilot round 1)`; the two review-log lines matching "karda" are the T-11 Stage 0 reviews, not this artifact (read-only; nothing written) ✓
16. Full reads: artifact (66 lines), `vesting.ak` (139 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture, FC03 port.karda, FC06 refund.karda, authority lines 180–200/425–445/860–990, smoke-cu041-r2 REVIEW.md (first 80 lines, precedent handling), campaign.lock.json digest fields.

## Not checked / not run

- No `dune build`, no `make` (ask law); no route other than `karda check` on the two files
  above; sibling-language artifacts (.abas/.clog/.pascard/.cabol) not reviewed (out of
  scope — other reviewers), though their LIMITATIONS sections were read for cross-reference.
- vodka 0.1.23 `valid_after` was verified via one WebFetch of the pinned tag's raw file,
  not via an aiken toolchain run (dependency not vendored in the read-only corpus); two
  independent in-repo lane citations corroborate the quoted arms. `mocktail` helpers
  (`invalid_before` semantics) not fetched — not needed: the tests' non-discrimination at
  the boundary is visible from the constants (`1672843961001` = lock_until+1, source:59,65).
- Aiken `or{}` short-circuit behavior not verified — F2 does not depend on it (vodka's
  `_ -> False` arm means the source never aborts on an unbounded tx either way).
- The locked karda lexer does not exist at the base commit (route is pre-lock); all
  locked-surface judgments are sanction-based per A3, as the ask directs.
- Whether the authoring lane actually ran or skipped its own checks is unverifiable from
  the repo; its "syntax check not run" statement is consistent with the controller-run
  VERIFICATION.md and was treated as a claim, not proof.
- Sibling pilot-r1 review dossiers were not read (anchoring avoidance); two lines of the
  CU-005-karda REVIEW.md surfaced incidentally inside a repo-wide grep for the strict-`>`
  spelling and were not used as authority.
- Ledger files (review-log/coverage/campaign.lock/units/catalogue/STATUS) were read only;
  no campaign file was written. Corpus never executed.

## Advisory items for the controller (not artifact defects, no revise-round cost)

1. **karda.md KRD-09 citation error:** the strict-after example ``ctx`tx`validity`from >
   d`deadline`` is at `examples/family/contracts/FC06-htlc-hashlock/karda/port.karda:19`,
   not `refund.karda:19` (refund.karda:19 is `authorized: ["seller"]`; its line 24 uses
   `>=`). Verified by grep this session.
2. **Lone-`/` pattern is campaign-wide** (9 of 10 sibling karda artifacts): adjudicate
   once — recorded lexer ruling or artifact sweep (see F4).
3. **`VestingDatumV1` module collision:** the locked fixture's module declares two fields
   (`` `beneficiary`deadline ``); CU-041 needs three (`` `lock_until`owner`beneficiary ``,
   source order). The `<SourceTypeName>V1` convention guarantees this collision for every
   vesting-shaped corpus row; the schema registry needs a naming decision before routes
   resolve modules (lane flagged it; cardalog recorded the same pattern).
4. **Cross-lane boundary split on `valid_after`:** adabasic `>=` (LD-A3 normalization,
   disclosed), cardalog `>` (vodka-fetched), pascard `StartsAfter` (vodka-fetched), CABOL
   smoke `AT OR AFTER` (accepted r2 with F-5 carried: "vodka >= mapping not readable in
   snapshot; re-verify at wave gate"). My adjudication on the pinned text: strict `>` over
   the effective finite lower bound (F1). The wave gate should reconcile the family — the
   pascard lane explicitly requested this confirmation (LIMITATIONS pascard uncertainties).

## Compliance

Only this dossier directory was written (`REVIEW.md`, `SHA256SUMS`). No campaign ledger,
artifact, companion, `src/`, `test/`, `Makefile`, `examples/`, migration dossier, or
corpus file was created, modified, or staged; corpus read-only, never executed; no builds;
no branch changes. Findings are evidence-cited per L-5; verdict returned to the workflow
script for controller recording (A11/A12 are controller actions, not mine).
