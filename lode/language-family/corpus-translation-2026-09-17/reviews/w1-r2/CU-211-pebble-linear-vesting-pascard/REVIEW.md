# REVIEW — CU-211-pebble-linear-vesting x pascard — W1 round 2 (FINAL)

**Verdict: ACCEPT** (all round-1 corrections applied exactly; zero findings in all six
classes; a6_confirmed = true; artifact parses clean → controller records `accepted`)

- **Reviewer identity:** model GLM-5.3-Flash (Z.AI individual coding plan, the session
  model), fresh context; interim reviewer per the user's 2026-09-23 directive while the
  qwen3.8-max quota is exhausted (resets 2026-10-04); date 2026-09-24; campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 RE-REVIEW round 2 (campaign plan
  T-21/L-5, FINAL revise round) after controller-applied revise-round-1 corrections.
  Reviewer is not the author; the translator's self-report is not in the repo, was not
  requested, and was not reconstructed (bias control, plan §9). SOURCE.md and
  LIMITATIONS.md were audited as controller-assembled claims, credited as proof of nothing.
- **Artifact:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.pascard`
- **Artifact sha256 (verified by me):** `1470492a12262db4103b2f89279c09c26656e57788e075833d7c945a906d11fb`
  — matches the ask's expected value, the coverage.jsonl row (line 150, `artifact_sha256`),
  and the fccd5ef18 git blob (`53f803ff03d26ae801890638c2a8d401342f7102`). Worktree clean
  for the unit (`git status --porcelain` empty), so the reviewed bytes are exactly the
  round-1-revise commit's bytes.
- **Corpus source of record (read in full, 105 lines):**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble`
- **Source sha256 (verified by me):** `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5`
  — matches SOURCE.md, the artifact header, and catalogue-map.jsonl row 211 (CC-0211).

---

## 1. Round-1 correction verification (done FIRST, byte-level)

Round-1 dossier (`reviews/w1-r1/CU-211-pebble-linear-vesting-pascard/REVIEW.md`, verdict
REVISE, findings F-1 + F-2) pins the round-1 artifact bytes at sha256
`171026cd85c4f072488472dfbbf345db60f7fddb75d54b219cea36c4c39ef7f4`. I recovered those
exact bytes from git and diffed:

- `git cat-file blob 6697c680e:examples/corpus-idiomatic/…/CU-211-pebble-linear-vesting.pascard | shasum -a 256`
  → `171026cd85c4f072488472dfbbf345db60f7fddb75d54b219cea36c4c39ef7f4` — the authoring
  commit's blob IS the round-1-reviewed bytes.
- `git diff 6697c680e fccd5ef18 -- <artifact>` → exactly two hunks, 15 changed lines
  total, nothing else:

**F-1 header half — APPLIED VERBATIM.** The net-relation sentence (now .pascard:38-48)
was replaced with the exact text the round-1 dossier proposed: "strictly weaker than the
source **under the disclosed deployment assumption claimed >= 0** - the source's own
drivers deploy claimed: 0n (**offchain/e2e.ts:58, offchain/preprod.ts:50**) … For a
hand-built datum with claimed < 0 the source can accept claims at lower bounds <= start
(vested = 0, amount <= -claimed) that StartsAfter(Datum.start) rejects: on that
degenerate class, unproduced by the source's own drivers, **the artifact is stronger than
the source** (CU-042 surplus-corner analogue)." Both demanded elements present:
(a) conditioning on `claimed >= 0` with the driver citations, (b) the named flip class
with its direction. I re-derived the semantics myself from the source
(index.pebble:46,55-61): `amount > 0` ∧ `amount <= vested - claimed` forces
`vested > 0` ⇒ `elapsed > 0` ⇒ raw `n > start` under `claimed >= 0`; with `claimed < 0`
the source admits `vested = 0` claims with `amount <= -claimed` at any bound. Both
corrected statements are TRUE, not merely present.

**F-1 LIMITATIONS half — APPLIED (the offered option 2).** LIMITATIONS.md pascard bullet 6
(LIMITATIONS.md:72) now reads "strictly weaker than the source **under the disclosed
deployment assumption claimed >= 0** (the source's own drivers deploy claimed: 0n —
offchain/e2e.ts:58, offchain/preprod.ts:50) … **Stronger than source on the
negative-claimed deployment-datum class**: for a hand-built datum with claimed < 0 …
the artifact rejects every t <= start on that degenerate class, unproduced by the
source's own drivers (CU-042 surplus-corner analogue)" — conditioned relation plus named
stronger class, mirroring the cardalog sibling bullet (:43) exactly as instructed.

**F-2 — APPLIED via path (a).** Header line 60 changed `lane: w1-cc-0211-pascard` →
`lane: w1-cu-211-pascard`, now matching coverage.jsonl line 150 (`"lane":
"w1-cu-211-pascard"`) per PAS-21.2.

**Nothing else changed.** The two policy guards, the record, and the shell are
byte-identical to round 1 — as the round-1 dossier demanded ("the policy code … must not
be weakened or altered"). Companions changed only where instructed: LIMITATIONS.md
(pascard bullet 6 + an unrelated cardalog bullet correction) and VERIFICATION.md
(regenerated post-revise; cardalog diagnostic line 120→127). `reviewer:` stayed `queued`
— correct, see class 5.

## 2. Checks run (all executed from `/Users/angerman/Projects/zw3rk/cabol` this session)

| # | Command / action | Result |
|---|---|---|
| C1 | `shasum -a 256` on artifact + corpus `index.pebble` | `1470492a…` and `8e1eee76…` — both match expected |
| C2 | `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.pascard` | **exit 0**; stdout `name: PebbleLinearVesting` / `params: [Context]` / `body: [require; require; accept]` — reproduces VERIFICATION.md pascard block verbatim (parsed-clean, first diagnostic line `name: PebbleLinearVesting`). Binary present and current; no build run (forbidden; none needed) |
| C3 | Full read of `index.pebble` (105 lines) | every policy leg re-traced (§3) |
| C4 | `git cat-file blob 6697c680e:<artifact> \| shasum -a 256`; `git diff 6697c680e fccd5ef18 -- <artifact>` | round-1 bytes = `171026cd…` (matches round-1 pin); diff = exactly the two corrections, 15 lines |
| C5 | `git status --porcelain -- <unit dir>` | empty — reviewed file = fccd5ef18 blob |
| C6 | `sed -n '215,235p' <pebble>/packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts` | `ExtendedInteger { NegInf {} / Finite { n: int } / PosInf {} }`, `IntervalBoundary { boundary, isInclusive }` — substantiates the header's raw-Finite-n / ignores-isInclusive claim; `grep -n isInclusive index.pebble` → no match (source never reads it) |
| C7 | `sed -n '55,60p' e2e.ts; sed -n '48,52p' preprod.ts` | `claimed: 0n` at e2e.ts:58 and preprod.ts:50 — the header's deployment-assumption citations are exact |
| C8 | `head -3 <pebble>/LICENSE` | `Apache License Version 2.0` — license verified at the pinned snapshot |
| C9 | `sed -n '76,80p' src/pascard/lexer.mll` | line 78 `("end", END_KW);` — the `end`→`finish` rename citation is exact |
| C10 | `sed -n '230,240p' lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` (tags stripped) | "A closed lower bound t yields t; an open lower bound yields t + 1 millisecond. Infinite or malformed lower bounds reject when that checked view is evaluated." — substantiates the header's effective-bound and infinite-rejection claims (header cites lines 234-239; text sits in my window) |
| C11 | Full reads: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, `FC01-vesting/pascard/claim.pascard`, `FC06-htlc-hashlock/pascard/port.pascard:15-25` | every artifact body form attested verbatim (FC01-claim:3-8 datum+SignedBy; FC06:23 strict `StartsAfter`); locked-register forms correctly NOT used (shell 2 has no era clause) |
| C12 | `grep -rhn "Context\.Redeemer\." examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/*.pascard` | only `Redeemer.Sha256(…)` (FC06:18) and `Redeemer.Message(…)` (FC02:5) — corroborates "no integer redeemer predicate / no payload carrier" (LIMITATIONS bullet 1) |
| C13 | `sed -n '1,12p' <pebble>/examples/linear-vesting/offchain/vesting.ts` | datum `Constr(0, [beneficiary, start, end, total, claimed])`, redeemer `Constr(0, [amount])` — field-order and single-constructor corroboration |
| C14 | Ledger reads (read-only): coverage.jsonl:150 (CU-211 pascard), review-log.jsonl:180, catalogue-map.jsonl:211 | coverage: revised sha, lane `w1-cu-211-pascard`, `parse_exit 0`, `parsed-clean`, `gate_verdict OK`, review "REVISE (W1 round 1) — corrections applied; round-2 re-review queued"; review-log: round-1 REVISE recorded with reviewer `qwen3.8-max (xhigh, fresh context)`, a6 true, dossier path (L-6 satisfied); catalogue: repo/pin/path/sha/license/category all match SOURCE.md + header |
| C15 | Style authorities read in full: `sections/pascard.md` (PAS-01..PAS-21), `REVIEW-RUBRIC.md`; round-1 dossier read in full | sanction basis + correction targets |
| C16 | Reviewer-field census: `grep -rn "reviewer:" …*.pascard` (CU-211, CU-042, CU-112, CU-204, CU-017 + all-artifact scan) | every artifact carries `queued` (or CU-204's longer queued parenthetical) — even pilot-accepted ones; PAS-21.1: lanes write `queued`, filled ONLY by the controller after ACCEPT, never self-filled |

Ledger files were read only; nothing outside this dossier was written. No corpus code
executed; no `dune build`/`make` run.

## 3. Class 1 — Fidelity (blocking): PASS (F-1 correction verified true)

Source re-traced in full this session (C3). Every policy-bearing leg is translated or
recorded, unchanged from round 1's accepted trace:

- `assert tx.requiredSigners.includes(beneficiary)` (:45) → `require Context.Tx.SignedBy(Datum.beneficiary)` (.pascard:74) ✓
- `assert amount > 0` (:46) → unguarded; LIMITATIONS bullet 1 (no payload carrier, C12) ✓
- `const Finite{ n: txEarliest } = tx.validityInterval.from.boundary` (:52; rejects open/-inf bounds per the source's own comment :49-51; reads raw n — C6, no `isInclusive` reference in source) → `require Context.Validity.StartsAfter(Datum.start)` (.pascard:75); infinite/malformed reject when the checked view evaluates (C10); one-tick fail-open subclass on open bounds at exactly n=start disclosed in header :16-20 and LIMITATIONS bullet 6 ✓
- vested schedule (:55-59) → inexpressible (no arithmetic, PAS-15(11)); bullet 2 ✓
- `assert amount <= vested - claimed` (:61) → unguarded; bullets 1-2 ✓
- own-input find/lovelaces (:64-66), `remaining` (:75) → bullet 3 ✓
- double-satisfaction filter/length==1 (:68-73) → bullet 4 ✓
- continuation branch (:81-101: own-address output :82, lovelaces>=remaining :83, InlineDatum :85, five equalities :94-98 incl. `c2 == claimed + amount`, exactly-one :101) → bullet 5, including the correct ValuePaidToAtLeast refusal (source pays the script's own address, not a datum beneficiary — repurposing would swap the policy) ✓
- purpose `spend claim` = Spending → `purpose spending`, never swapped (A9) ✓
- datum `Vesting{beneficiary,start,end,total,claimed}` (:34-39; Constr 0 order per vesting.ts, C13) → record positions preserved; `end`→`finish` rename forced (C9) and disclosed ✓
- redeemer single `claim(amount)` → no enum declared (FC01-claim precedent); no PAS-18 exposure ✓

The round-1 F-1 defect (unqualified net-relation sentence) is repaired in both required
places with text whose semantics I independently re-derived as true (§1). No silent
simplification remains; no new fidelity defect introduced by the revision (diff contains
no policy change).

## 4. Class 2 — Surface legality (blocking): PASS

Judged by sanction (not route acceptance — though the route here accepts, exit 0, C2):

- Shell = PAS-17.2 (params-before-purpose, no era clause): `program …;` / `params Context` / `purpose spending` / `type … record … end;` / `begin … end.` — exact CU-112 `.pascard:45-52` shape; single register, no hybridization.
- Header `(** … *)` block per PAS-02 carrying all A1 fields.
- Record with `PaymentKeyHash`/`Integer` only: PAS-04 (FC01-claim:3-6); no `PosixTime`.
- `require Context.Tx.SignedBy(Datum.beneficiary);` = FC01-claim:8 verbatim (PAS-05/08).
- `require Context.Validity.StartsAfter(Datum.start);` = FC06-port:23 verbatim (PAS-10 strict); the helper mapping for this source is the strict reading per the source's own raw-n arithmetic, consistent with PAS-16's pin-by-helper law (round-1 adjudicated; not re-opened).
- Guard sequence + final bare `accept`, no semicolon, `end.`: PAS-07.
- No `case`/enum needed for the single-constructor redeemer (FC01-claim precedent; PAS-18 not triggered). No `uses`/pseudo-imports, no foreign comment forms, no `reject`, no if/then, no loops, no arithmetic, no cross-language leakage (full read).

## 5. Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical family: FC01-claim shell/datum idiom with FC06's strict
fence; PascalCase program/type (`PebbleLinearVesting`/`VestingDatum` from the unit slug,
PAS-14), lowercase fields, two-space record indentation, one condition per `require`, no
compound conditions, PAS-02 header. No non-idiomatic construct found. Carry-over
non-blocking wording observation from round 1 (explicitly waived there, not a round-1
finding, so not re-opened under final-round law): LIMITATIONS uncertainties calls strict
`StartsAfter` "the conservative-for-the-beneficiary choice" — it is conservative for the
*contract*; the sense is clear from context.

## 6. Class 4 — Honesty (blocking): PASS

Audited every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md / header:

- VERIFICATION.md pascard block — **reproduced exactly** (C2: exit 0, parsed-clean,
  diagnostic byte-identical). Not fake. Regenerated post-revise and dated as such.
- Header/LIMITATIONS citations all re-verified this session: preludeTypesSrc struct
  region (C6), e2e.ts:58 + preprod.ts:50 `claimed: 0n` (C7), lexer.mll:78 (C9), Phase 8
  narrative 234-239 (C10), Apache-2.0 (C8), PAS-15(5),(6),(8),(11),(12) and PAS-13 gap
  numbering against the style guide.
- The corrected net-relation claims are true under my own re-derivation (§1) — the F-1
  repair is a real precision fix, not wording cosmetics.
- LIMITATIONS bullet 9 + uncertainties honestly say the LANE did not run the parse gate
  ("controller to verify"); the recorded gate is the controller's, and I reproduced it —
  coherent division of labor, no overstated claim.
- SOURCE.md provenance fields all match catalogue row 211 and the header (C14); its
  date 2026-09-23 is the actual authoring date vs the header's wave-pinned 2026-09-22 —
  both honest (round-1 observation, unchanged).
- No missing limitation, no overstated fidelity, no fake verification data anywhere.

## 7. Class 5 — License/provenance (blocking): PASS

Header (.pascard:50-61) carries all A1 fields: unit-id, corpus-row CC-0211, source-repo,
source-commit `9f1ee2edb7d8…`, source-path, source-sha256 (C1), license Apache-2.0 (C8),
purpose, base-commit `2c2700dcc…` (matches ask + coverage baseline_pin), date, lane
`w1-cu-211-pascard` (F-2 corrected; matches coverage.jsonl per PAS-21.2), `reviewer:
queued`. On the reviewer field: PAS-21.1 — lanes write `queued`; it is filled ONLY by the
controller after ACCEPT and never self-filled. Round 1 ended REVISE, no ACCEPT has
occurred, and the round-1 reviewer identity is properly recorded where it belongs
(review-log.jsonl:180 + the round-1 dossier), so `queued` is the correct in-header value
at review time; the census (C16) shows this is the uniform campaign state, including
pilot-accepted artifacts. SOURCE.md carries the same provenance set. License is
Apache-2.0 (not GPL/AGPL — A8 clean).

## 8. Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md pascard block records command (`dune exec pascard -- parse`, executed via
the `_build/install/default/bin/pascard` binary), exit 0, mechanical state `parsed-clean`,
diagnostic `name: PebbleLinearVesting | params: [Context] | body: [require; require;
accept]`. I reproduced it independently with the named command form (C2): identical exit
and output. Coverage row agrees (parse_exit 0, parsed-clean, gate_verdict OK,
mechanical-gate-passed, artifact_sha256 = the revised bytes). Route-register artifacts
are expected to parse (style-guide parse-gate note); this one does, and every form is
also sanction-attested in route-register exemplars — the "parses clean but
old-register" trap does not apply.

## 9. A6 determination — **a6_confirmed = true**

(a) Every form the artifact uses is authority-sanctioned (§4: PAS-17.2 shell with CU-112
precedent; guards verbatim FC01-claim:8 / FC06-port:23; record per PAS-04; header PAS-02).
(b) There is no parse failure to reproduce: the mechanical gate exits 0 and the clean
result is reproduced (C2) and logged (VERIFICATION.md + coverage.jsonl:150) — the
reproduction-and-logging clause is satisfied vacuously. The artifact is route-clean and
sanction-clean simultaneously; no accepted-pending-route concession is needed.

## 10. Findings summary

None. Round-1 F-1 and F-2 are verified applied exactly (byte-level diff, §1); all six
classes pass with zero findings. Non-blocking observations (no correction demanded,
neither was a round-1 finding): the "conservative-for-the-beneficiary" wording (§5) and
the honest 09-22/09-23 date duality (§6). Per the verdict law, the controller records
**accepted** (parse clean).

**Verdict: ACCEPT** — final round (L-5: at most 2 revise rounds; round 1 of 1 used, all
corrections landed).

## 11. What I did NOT check

- No build (`dune build`/`make` forbidden); the prebuilt pascard binary was present and
  reproduced VERIFICATION.md exactly, so no staleness finding arises.
- The translator's self-report: absent from the repo by design; not requested or
  reconstructed (bias control).
- The other four language artifacts of CU-211 (out of scope; sibling LIMITATIONS sections
  read only as in-repo corroboration, and the cardalog bullet correction in the revise
  diff was noted but not re-adjudicated — that cell has its own round-2 reviewer).
- The W1 work-order text (not in the repo) — lane-id/date pinning provenance unverifiable
  by me; F-2 was judged on repo state (header vs coverage.jsonl), and now passes on the
  same basis.
- No compile/UPLC/execution behavior beyond the named parse gate; no pebble runtime
  semantics beyond the pinned prelude type source and the source's own comments (corpus
  read-only, never executed).
- Whether pre-lock route internals would enforce FC01 datum-shape rejections (route
  implementation behavior, not artifact sanction; and the route accepts here anyway).
- Concurrent w1-r2 reviewer dossiers for other cells were deliberately not read.

## 12. Evidence file hashes

See `SHA256SUMS` in this dossier (artifact, companions, corpus source + license + prelude
+ offchain evidence, lexer, style authorities, register exemplars, ledgers read, round-1
dossier).
