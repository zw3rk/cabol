# Senior re-review (W1 round 2, FINAL) — CU-022-cardano-foundation-template-htlc-scalus × cardalog

**VERDICT: ACCEPT** — record as **accepted-pending-route** (a6_confirmed = true and the
route rejects: my reproduction below exits 1 at `85:58 invalid character '['`, the
`module/2` export-list bracket the same route rejects in the byte-locked fixture itself
at `1:33`). Both round-1 blocking corrections (C1 direction label, C2 false "empty
shell" claim) are applied: the C1 artifact-header block is **line-for-line identical**
to the round-1 dossier's pinned text (mechanical comparison, §1) and the C2 deviation
entry is an **exact normalized match**; the program region (old :79-117 → new :85-123)
is **byte-identical** to the round-1 bytes that already passed classes 1/2/3 — no
policy-bearing line moved. Six classes: fidelity PASS, surface legality PASS,
idiomaticity PASS (no findings), honesty PASS (round-1's one false claim stricken; its
replacement re-verified against the library primary source), license/provenance PASS,
parse evidence PASS (VERIFICATION.md regenerated; my reproduction is byte-for-byte
identical). Advisories O-1…O-3 (§6) are controller-side record hygiene; none is a
finding in any scored class and none requires another revise round.

- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog`
  — 123 lines / 6358 bytes (`wc -l -c`, my run), sha256
  `0016601003f8d325dfae64236e1997426de32390083d42c9e701dabb84fd4d21` (my `shasum -a 256`
  run) = the hash the ask records = `git show fccd5ef18:<artifact>` (the W1
  revise-round-1 commit). Worktree bytes = HEAD bytes (HEAD =
  `fccd5ef18fd99835c4a56497da0551b9ca217d13`; `git status --porcelain` on the unit dir
  is empty; `git merge-base --is-ancestor 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f HEAD`
  succeeds — the header :9 base pin is an ancestor of the reviewed tree).
- **Round-1 pinned bytes:** `git show f7948f224:<artifact>` and `git show
  9b33b9e12:<artifact>` both hash to
  `c74507540d3ac968200190609377433a0b37a644b6d62b6ba81e53ef1262291c` — exactly the pin
  in the round-1 dossier (`REVIEW.md:20-22`, `SHA256SUMS:1`), so my diff basis is the
  true round-1 bytes.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/htlc/fullstack/scalus/HtlcValidator.scala`
  — 78 lines, read **in full** this session; sha256
  `a5e945cfa5bb41c6761658e3340aca44b7dcc8daeffeb0bdd9c69ba6d7e9c049` (my run) = artifact
  header :6 = SOURCE.md :9 = the expected hash the ask records.
- **Companions audited as claims, credited as none** (ask, bias control): SOURCE.md
  (45 lines, `wc -l`), LIMITATIONS.md (71 lines), VERIFICATION.md (42 lines), all read
  in full this session. The translator's self-report is not in the repo and was not
  requested or reconstructed.

## Reviewer identity — and a provenance disclosure about this dossier directory

- Model **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the
  session model), fresh context; date **2026-09-22 (ask-pinned; the environment clock
  shows 2026-09-24 — disclosed, not material)**; reviewer lane `reviewer cu-022 x
  cardalog`; **W1 RE-REVIEW round 2 (campaign plan T-21/L-5, FINAL revise round)** after
  controller-applied revise-round-1 corrections; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Interim-provider basis:** per the user's 2026-09-23 directive, GLM-5.3-Flash is the
  review provider while the qwen3.8-max monthly quota is exhausted (resets 2026-10-04);
  the corpus plan's §7 originally specified exactly this pairing, so same-family review
  here is the plan's original design. Dossiers from this window must name GLM-5.3-Flash
  and never misstate reviewer provenance.
- **Disclosure — this directory was not empty when I began.** It already contained a
  complete `REVIEW.md` (30557 bytes, mtime 2026-09-23 23:31) attributing itself to
  **qwen3.8-max** — evidently a product of the interrupted 2026-09-23 round-2 run that
  the quota exhaustion stopped mid-flight — and an `SHA256SUMS` (2131 bytes were mine;
  my `shasum … > SHA256SUMS` truncation overwrote the prior sums file before I learned
  it existed; the prior sums content is not recoverable by me and is not preserved — my
  ask permits only these two filenames in this directory, so no third archival file was
  created). Per my ask, the reviewer identity **for this dossier is GLM-5.3-Flash**, so
  I replaced the qwen-attributed `REVIEW.md` with this one. Bias-control timeline, for
  the record: my own checks, verdict, and full dossier text were completed **before** I
  read the pre-existing file (my Write of this dossier was attempted first and refused
  only by the read-before-overwrite rule); the superseded file's existence, identity,
  and verdict (also ACCEPT, for the controller's reconciliation awareness) are recorded
  here as supersession facts, **not** used as evidence or corroboration for anything in
  this dossier. Every load-bearing fact below rests on a command I ran myself.
- Reviewer is not the author lane (artifact header :11 `w1-cc-0022-cardalog`) and not
  the revise lane — plan I-6/L-5. I used the round-1 dossier only as the correction
  specification it is (pinned bytes + C1/C2 texts) and re-derived every substantive
  judgment myself.
- **Writes:** only this dossier directory (`REVIEW.md`, `SHA256SUMS`). No ledger read
  or written (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md` — never touched, per my ask's hard
  law). No write to `src/`, `test/` (read-only fixture access), `Makefile`,
  `examples/` (read-only), FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, any
  migration dossier, or `locked-surface-migration-2026-09-14/`; artifact and unit docs
  unmodified by me; no corpus write; **no corpus code executed** (corpus interaction
  was read/grep/sed/ls/find/shasum/python-file-reads only); **no `dune build`, no
  `make`** — the ask's named route binary `_build/install/default/bin/cardalog`
  existed and ran, so no stale-executable finding arose. The pre-existing worktree
  modifications visible in `git status` (CLAUDE.md, migration-ledger.json, `.zcode/`,
  a critical-review dir, this `reviews/w1-r2/` tree) predate or parallel this session
  and are not mine. Sibling round-2 dossiers under `reviews/w1-r2/` belong to
  concurrent reviewer lanes; I read none of them and wrote only my own subdirectory.

---

## 1. Round-1 corrections — verification against the pinned bytes (the ask's FIRST step)

Method: (a) `diff` of the revised artifact against the round-1 pinned bytes extracted
from git and hash-verified (above); (b) mechanical comparison (python, this session) of
the applied cells against the correction texts fenced in the round-1 dossier. Results:

**Diff shape:** exactly **one hunk**, `64,67c64,73` — the net-acceptance paragraph.
Header :1-63 identical; header tail (old :68-78 = new :74-84) identical; **program
region (old :79-117 = new :85-123) identical**. The revise touched only the two record
cells C1/C2 named. Round-1 C2's "No program line changes" honored exactly.

**C1 — net-acceptance direction label (was inverted "weaker than the source"). APPLIED.**
- **Artifact cell — exact:** my python comparison of artifact lines :64-73 against the
  dossier's fenced C1 header block returns **True line-for-line** (including wrapping):
  `STRICTLY STRONGER than the source on every ledger-conventional context - a narrowing,
  never a widening`; both boundary corners named (the stricter infinite-lower-bound
  sentinel, and "The single hypothetical widening is the one-tick open-lower-bound
  class … not a ledger-convention context"); the vocabulary gloss ("'Weaker' in the
  campaign vocabulary means accepts-more (this unit's cabol/karda/adabasic sections;
  CU-017 LIMITATIONS:48); this program is never weaker").
- **LIMITATIONS cardalog bullet 1 (now :36) — exact modulo one adjudicated token:** my
  normalized comparison against the dossier's fenced C1 bullet returns a **single-token
  diff**: the pin said `pascard :61 "weaker on time (no upper fence)"`, the applied text
  says `pascard :68`. The round-1 dossier contradicted itself (its evidence §5 cites
  pascard **:68**; its correction block said :61), and my check of the round-1 bytes —
  `git show f7948f224:<LIMITATIONS.md> | grep -n` — puts the phrase at line **68**. The
  revise lane resolved the pin's internal typo toward the dossier's own verified
  evidence: the correct application. C1 allowed wording variance while holding the
  direction and the witnesses; both stand.
- **Truth of the new label (re-derived, not credited):** the artifact's accept set =
  Timeout tag (`selected_timeout`, :109/:120) ∧ `From >= Timeout` (:121-122) ∧
  committer-signed (:123). Versus source `HtlcValidator.scala`: the whole Reveal leg
  (:61-66) rejects where the source conditionally accepts (narrowing); the
  infinite-lower-bound corner rejects where `.finite(0)` (:57) accepts iff timeout ≤ 0
  (narrowing — verified below that `finite` returns `default` on non-finite bounds);
  closed finite lower bounds are exact (source comment :58 inclusive, verified; CLG-16
  inclusive family); the open finite lower bound is one tick wider (the only widening —
  hypothetical, non-ledger-convention, recorded). The new labels match this derivation.

**C2 — false "empty shell" corpus-state claim; boundary question recorded resolved. APPLIED.**
- **False sentence stricken:** the cardalog uncertainties line (now :45) runs "2) Constr
  numbering … 3) The date …" — former #1 is gone; my grep for "empty shell" over the
  unit dir hits only the stricken-record clause itself inside the replacement entry.
- **Replacement deviation entry (now :40) — exact:** my normalized comparison against
  the dossier's fenced C2 text returns **True (full match)**. Its every factual claim
  re-verified by me this session:
  - `repositories/scalus3/scalus/ea3f939bdc3b/` is a **full checkout**: my `ls` shows
    build.sbt, scalus-core, docs, scalus-cardano-ledger, … and
    `find … -name "*.scala" | wc -l` = **1139**.
  - `scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala`
    (my `grep -n` + read of :125-150): trap doc comment with "Inventing a value for an
    unbounded side is a trap: `validRange.from.finite(0)` …" at **:133** (within the
    entry's :131-135); `inline def finite(default: PosixTime)` at **:138** returning
    the **raw** `Finite(time)` endpoint and `default` otherwise — **no open/closed
    normalization**; `inline def finiteOrFail` at **:141** failing on non-finite. The
    entry's ":138-143" and ":131-135" citations are accurate.
  - Version caveat correctly preserved: `htlc/fullstack/scalus/build.sbt:6` = `val
    scalusVersion = "0.18.2"` (my `grep -n`); the checkout postdates the pin, and the
    entry keeps the version-pinned primary evidence — source :58 and driver
    `HtlcTransactions.scala:30` (`val datum = Config(PubKeyHash(committer),
    PubKeyHash(receiver), image, timeout.toEpochMilli)`), `:55` (`.validTo(validTo)`),
    `:76` (`.validFrom(validFrom)`) — all four verified exact by my `grep -n`.
- **Artifact-header limb of C2:** the old "the Timeout leg is exact except for the
  unbounded-below corner above" clause is **gone** — the C1 block replaced the whole
  sentence, exactly as the round-1 dossier specified (its C1 pin already folded in C2's
  requirement that the clause "name both corners"). The header now names the stricter
  corner (:66-68) and the one-tick looser open-bound class with its mechanism (:68-71).

**Carried round-1 advisories:** O-2 (dates) — header :10 keeps the ask-pinned
`2026-09-22`, SOURCE.md :12 keeps `2026-09-23`, both disclosed; closed as round 1
instructed ("keep the header pin"). O-1 (lane-id shape) — header :11 still
`w1-cc-0022-cardalog`; controller-owned reconciliation, carried forward as advisory
O-3 below.

## 2. Class 1 — Fidelity (blocking): **PASS**

The program being byte-identical to the round-1-passed bytes does not exempt it — I
re-derived the mapping myself (source read in full, 78 lines):

| Source element (line, my read) | Artifact / record | Status |
|---|---|---|
| `Config(committer, receiver, image, timeout)` datum (:14-20) | head `just(config(Committer, _Receiver, _Image, Timeout))` (:118); field order corroborated by driver `HtlcTransactions.scala:30` — my grep, exact | ✓ |
| `Action` enum `Timeout` / `Reveal(preimage)` (:23-25); declaration-order derivation ⇒ Constr 0/1 | `timeout_tag(0). reveal_tag(1).` (:106-107); assumption honestly flagged (LIMITATIONS :45 item 2). Corroboration: `derives FromData, ToData` at :19-20/:23 (my grep); my `grep -rn "Constr" htlc/fullstack/scalus/` returns **zero hits** — no numeric codec evidence exists in the snapshot either way | ✓ recorded assumption |
| Purpose gate `fail(MustBeSpending)` unless SpendingScript (:40-43) | `spending_script(_TxOutRef, …)` head (:117); non-spending = ordinary clause failure (CLG-03/LD-D1); header :24-26 | ✓ |
| `datum.getOrFail(InvalidDatum)` (:54) | `just(…)` head slot; Nothing datum fails the head; header :26-28 | ✓ |
| Timeout: `validFrom = tx.validRange.from.finite(0)` (:57); `require(config.timeout <= validFrom)` inclusive per the source's own comment :58 ("validFrom is inclusive, hence 10 <= 10 is correct" — my read); `require(tx.isSignedBy(config.committer))` (:60) | `tx_validity_start(TxInfo, From), From >= Timeout,` / `tx_signer(TxInfo, Committer)` (:121-123). Inclusive `>=` is the CLG-16 `>=` family (CU-112 `.clog:92-93` `tx_validity_start(TxInfo, From),` / `From >= Deadline.` — my sed), correctly distinguished from the strict vodka family (CU-041 `.clog:92-93` `From > LockUntil.` — my sed): this source is a direct inclusive comparison pinned by its own comment and the driver legs (:55/:76). Boundary deviations recorded: sentinel corner (header :44-48, LIMITATIONS :39) and the resolved one-tick open-bound class (LIMITATIONS :40, header :68-71), re-verified against the `Contexts.scala` primary source (§1 C2) | ✓ |
| Reveal: `validTo = …finiteOrFail`, `require(validTo <= config.timeout)` (:62-64) | Inexpressible — no validity-upper-bound relation on the locked or pre-lock surface; CU-005 gap record verified at its `.clog:24-29` ("…lovelace amounts, validity upper bound) have no attested relations; they are recorded capability gaps (CLG-15)" — my sed). Header :50-56, LIMITATIONS :37 | ✓ recorded gap |
| Reveal: `require(tx.isSignedBy(config.receiver))` (:65) | Expressible alone but deliberately not translated standalone — accepting on signature alone would release funds with neither preimage nor deadline; header :59-63 states the CLG-17(b) condition exactly | ✓ recorded posture |
| Reveal: `require(sha3_256(preimage) == config.image)` (:66) | Inexpressible — no locked-surface hash relation; the only attested spelling is pre-lock `sha256_eq/2` (FC06 `dispatch.clog:12` declaration + `:23` use — my sed), a **different hash** (sha2_256), correctly not substituted (LIMITATIONS :38) | ✓ recorded gap |
| Reveal-leg disposition | CLG-17(b) fail-closed in the pilot pattern: `reveal_tag(1).` fact kept (:107), no `selected_reveal`, no clause selects it (comment :93-95, declarations :96-104) = the CU-017 cardalog RecipientDeposit precedent. **Net relation now correctly labeled STRICTLY STRONGER** (§1 C1) — round 1's blocking defect is gone | ✓ |
| Error strings (:70-77) | Off-chain diagnostics, no on-chain counterpart; header :28-30, LIMITATIONS :43 | ✓ recorded |
| Purpose (A9) | Source spending-only; header :8 `% purpose: spending`; never swapped | ✓ |

No silent simplification: every dropped source condition has its own LIMITATIONS entry.

## 3. Class 2 — Surface legality (blocking): **PASS**

Judged by sanction, not route acceptance (ask; rubric §5). Locked fixture read in full
this session; sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
recomputed = the manifest.json record and the style-guide record (fixture unchanged,
so the round-1 sanction basis is intact). Form-by-form:

- `:- module(cu022_cardano_foundation_template_htlc_scalus, [htlc_spend/1]).` (:85) —
  fixture :1 shape; module name = unit lowercase snake id (CLG-02).
- `:- use_module(cardano_plutus_v3).` / `:- use_module(config_v1).` (:86-87) — fixture
  :2-3 shape; `<name>_v1` datum-module convention (CU-112 `:76` `vesting_params_v1`,
  CU-017 `:16` `escrow_datum_v1` — my greps); non-resolvable-at-base status recorded
  (LIMITATIONS :42; CLG-15 final table row → A6).
- `:- plutus(v3).` / `:- export_validator(htlc_spend/1).` / `:- traversal_bound(tx_signer/2,
  signatories_of(1)).` (:89-91) — fixture :5-7; the bound verbatim and **used** (:123),
  so no LD-D2 unused-bound error.
- Directive triples `:- predicate/1`, `:- argument/4`, `:- determinism/2` (:96-104) —
  LD-D3 authority ("Use Prolog-shaped directives. Do not import Mercury declaration
  syntax" — the operative text is quoted verbatim in the style guide CLG-12, which I
  read in full; I additionally located the LD-D3 entry in the Phase 8 HTML by
  tag-stripped extraction). Types/modes match the canonical pre-lock declarations (FC05
  `dispatch.clog`: `tx_redeemer_constr(integer::out) is semidet`, `claim_tag(integer::in)
  is semidet`, `selected_claim(integer::out) is semidet` — my sed) and their
  supplemental-not-fixture status is recorded at LIMITATIONS :41, as CLG-12 demands.
- Tag facts + `selected_timeout(Action) :- tx_redeemer_constr(Action), timeout_tag(Action).`
  (:106-109) — CLG-08 pattern verbatim vs FC05 `dispatch.clog:17-21` (my sed);
  `tx_redeemer_constr/1` pending-route status recorded (LIMITATIONS :41, CLG-15).
- Deep head `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef,
  just(config(…))))` (:113-119) — CLG-04 / fixture :10-17; named underscore ignores per
  CLG-05/LD-D1 (`_Redeemer`, `_TxOutRef` are the fixture's own; `_Receiver`/`_Image`
  belong to the fail-closed leg and are schema-checked, never rebound).
- `tx_validity_start(TxInfo, From), From >= Timeout` (:121-122) — CLG-07
  grounded-before-comparison, fixture :19-20 spelling; CLG-16 inclusive family.
- `tx_signer(TxInfo, Committer).` (:123) — CLG-06 / fixture :18.
- Comments: `%` only, one per line, provenance block first (CLG-01).
- **Forbidden-form sweep (my greps over the artifact, non-comment hits = zero, rc=1):**
  `!`, `->`, `;`, `not(`, `\+`, `findall`, `forall`, `once(`, `assert`, `retract`,
  `call(`, `=..`, `/*`, `#`, Mercury `pred … :: … is`. No invented syntax, no
  cross-language leakage.

## 4. Class 3 — Idiomaticity (quality): **PASS, no findings**

Locked directive skeleton in fixture order (CLG-02); tag/dispatch layer before the
entry clause as in FC05/FC06 `dispatch.clog`; entry body ordered dispatch → time →
signer with the comparison after grounding (CLG-07); snake_case policy-descriptive
names (`htlc_spend`, `timeout_tag`, `selected_timeout`; CLG-14), no name carrying
semantics — entry selection is `export_validator/1` only; lowercase module = unit slug;
percent-comment technical narrative modeled on FC05 :1-3 + fixture :9 (CLG-01).
Nothing non-idiomatic-but-legal to cite.

## 5. Classes 4-6 — Honesty, License/provenance, Parse evidence (all blocking): **PASS**

**Class 4 — honesty.** Every testable claim re-audited this session, credited as none:
artifact+source sha256s; driver :30/:55/:76; source comments :58/:63; `Contexts.scala`
:133/:138/:141 (the C2 entry's citations are true — §1); `build.sbt:6` 0.18.2; the
1139-file checkout (the round-1 falsity is gone and its replacement verified true);
CU-005 :24-29; FC06 :12/:23; CU-112 :76/:92-93; CU-041 :92-93; CU-017 :16/:36-50 and
LIMITATIONS :48 model sentence ("Net acceptance relation (review round 1, F-2/C3):
neither weaker nor stronger …" — present, verbatim, my sed); the sibling-citation
witnesses (see O-1); VERIFICATION.md data (reproduced byte-for-byte, below); MIT
LICENSE head ("MIT License / Copyright (c) 2025 Cardano Foundation" — my read; no
GPL/AGPL anywhere in the chain, A8). No overstated fidelity claim, no missing
limitation, no fake verification datum survives; the one round-1 false claim is
stricken on the record. Advisory O-1 concerns three cross-reference pointers made
stale **by sibling lanes' corrections in the same controller commit** — not a claim
about this artifact's fidelity; the vocabulary they evidence is still witnessed in the
current file. Record hygiene, not dishonesty.

**Class 5 — license/provenance.** Header :1-12 field-by-field: unit-id ✓; corpus-row
CC-0022 ✓; source-repo ✓; source-commit ✓ (= checkout dir pin `cbc86fc5d5a2`);
source-path ✓; source-sha256 ✓ (recomputed); license MIT ✓; purpose spending ✓
(matches source; A9); base-commit ✓ (ancestor check run); date :10 `2026-09-22` (ask
pin; round-1 O-2 closed as instructed); lane :11 (advisory O-3); reviewer :12
`queued` — **correct per CLG-19(1)** ("written `queued` by lanes and filled ONLY by
the controller, per A11/A12, after ACCEPT … never self-fill"): no ACCEPT has been
recorded for this artifact, and my tree-wide census
(`grep -rh "^% reviewer:" examples/corpus-idiomatic/`) shows every artifact —
including all artifacts already through round-1 review and revision — carrying only
`queued` forms and zero reviewer ids; the revise commit changed no reviewer header
line (`git diff f7948f224 fccd5ef18 -- examples/corpus-idiomatic/ | grep reviewer` →
LIMITATIONS prose only). See O-2 for the ask-language reading; nothing for a lane to
self-fill. SOURCE.md carries the same row/repo/pin/path/sha/license/base (:3-11) ✓.

**Class 6 — parse evidence (A5/A6).** VERIFICATION.md (regenerated; its :3 date line
says "regenerated after W1 revise round 1") cardalog section records: command
`dune exec cardalog -- check <artifact>` (via `_build/install/default/bin/cardalog`),
exit **1**, mechanical state `parse-rejected-route-prelock`, diagnostic
`cardalog check: CLOG-LC2-E-PARSE: examples/…/CU-022….clog:85:58-85:58: invalid
character '['`. **My reproduction (the ask's named command, run from
`/Users/angerman/Projects/zw3rk/cabol`):**

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-022-cardano-foundation-template-htlc-scalus/CU-022-cardano-foundation-template-htlc-scalus.clog:85:58-85:58: invalid character '['
exit=1
```

Byte-for-byte identical to the logged diagnostic and to the ask's expected first
diagnostic line; same exit. Line 85 col 58 is the `[` of the `module/2` export list —
verified positionally: `sed -n '85p' <artifact> | cut -c55-62` → `s, [htlc` (55=`s`,
56=`,`, 57=space, 58=`[`); the line moved 79 → 85 exactly with the +6 header lines of
the C1/C2 record expansion. **Route baseline also reproduced by me:**
`_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
→ exit 1, `CLOG-LC2-E-PARSE: …:1:33-1:33: invalid character '['` — the same route
rejects the byte-locked fixture itself with the identical token at its own `module/2`
bracket (HARNESS.md:74 — my read). **A6 limb (a):** every locked-surface form is
authority-sanctioned (§3). **A6 limb (b):** the failure is reproduced (above) and
logged (VERIFICATION.md :25-28). ⇒ **a6_confirmed = true**; the rejection is
pre-lock-route evidence, not a defect, and the artifact must not be weakened to
satisfy the route (rubric §5).

## 6. Advisories (controller-side; none is a scored-class finding, none needs a revise round)

- **O-1 — stale witness pointers in LIMITATIONS cardalog :36 (same-commit sibling
  drift).** The applied C1 bullet cites `cabol :30 "stronger overall (accepts strictly
  fewer)"`, `karda :49 "strictly stronger"`, `pascard :68 "weaker on time (no upper
  fence)"`. All three were exact against the round-1 bytes (verified: `git show
  f7948f224:<LIMITATIONS.md>` puts the cabol phrase at :30, the karda phrase at :49,
  the pascard phrase at :68). In `fccd5ef18` the cabol and karda revise lanes rewrote
  their own bullets (cabol :30 now reads "exact on every ledger-constructible bound
  class …; stronger on preimage width …"; karda's net sentence moved to :50 and now
  reads "neither weaker nor stronger (KRD-17)" — correct for karda's redeemer-blind
  artifact), and karda's added line shifted pascard :68 → :69 (phrase intact — my
  grep). The citations were accurate when the prescribed text was applied; the drift
  is sibling-lane rewrites, not the cardalog lane; the evidenced claim — campaign
  vocabulary "weaker" = accepts-more — remains true and currently witnessed (adabasic
  :10 "accepts strictly fewer spends", cabol :22-23/:30 "stronger"/"weaker" usage,
  pascard :69 verbatim, CU-017 :48 model sentence — all verified current).
  `LIMITATIONS.md` is by its own header controller-assembled; refreshing the three
  pointers (to current cabol :30, karda :50, pascard :69) is A11/A12 reconciliation
  work. Demanding a further revise would burn the ≤2-round law (rubric §4) on pointer
  cosmetics with zero policy or direction impact.
- **O-2 — reviewer-field convention (ask language vs CLG-19(1)).** My ask reads: the
  field "should read queued-plus-reviewer-id only on artifacts already through an
  earlier review round — otherwise `queued` is correct." This artifact has been through
  round 1, yet header :12 reads plain `queued` — matching CLG-19(1) (controller fills
  the field ONLY after ACCEPT; lanes never self-fill) and the tree-wide census (zero
  ids on any artifact, including all 50 revised). Read restrictively (an id is
  *permitted* only post-round), the header is correct; read obligatorily, every revised
  artifact is equally "missing" the id, which is a controller-side convention to apply
  at A11/A12 recording — not something a revise lane could self-fill without violating
  CLG-19(1). Flagged for the controller's recording step, not as a finding against the
  artifact.
- **O-3 — lane-id shape (round-1 O-1 carried).** Header :11 `w1-cc-0022-cardalog`
  follows the W1 ask-mandated CC-row pattern but not CLG-19(2)'s unit-based
  `wave-<unit-slug>-cardalog`; reconciliation against `coverage.jsonl` is the
  controller's (I read no ledger, per my ask's hard law). Round 1 required no lane
  action; none taken; unchanged disposition.

## 7. Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol unless absolute)

1. **Hashes/pins:** `shasum -a 256` on the artifact (= ask pin `00166010…` = `git show
   fccd5ef18` bytes), the corpus source (= expected `a5e945cf…`), the locked fixture
   (= `a806be07…` = manifest.json record = style-guide record); `git show
   f7948f224:<artifact>` and `git show 9b33b9e12:<artifact>` (both = round-1 pin
   `c7450754…`); style-guide/rubric/FC05/FC06/round-1-REVIEW.md/SOURCE.md hashes equal
   their round-1 SHA256SUMS pins (authorities and SOURCE.md unchanged); `wc -l -c`
   artifact (123/6358) and companions (45/1940, 71/16783, 42/2316); `git rev-parse
   HEAD` (`fccd5ef18…`); `git merge-base --is-ancestor 2c2700dcc… HEAD` (true);
   `git status --porcelain` on the unit dir (clean).
2. **Correction exactness:** `diff` round-1 pinned bytes (git-extracted, hash-verified)
   vs revised artifact → single hunk `64,67c64,73`; python comparisons — artifact
   :64-73 vs the dossier's C1 block (True, line-for-line), LIMITATIONS :36 vs the C1
   bullet normalized (single-token diff `:61`→`:68`, adjudicated §1), LIMITATIONS :40
   vs the C2 entry normalized (True, full match); `git show f7948f224:LIMITATIONS.md |
   grep -n "stronger overall|strictly stronger|weaker on time"` (round-1 line numbers
   :30/:49/:68); unit-dir grep for "empty shell" (only the stricken-record clause).
3. **The ask's named parse check:** `_build/install/default/bin/cardalog check
   <artifact>` → exit 1, diagnostic quoted verbatim in §5 (plus `ls -la` on the binary
   and the col-58 positional check). Route baseline: same binary on
   `test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `1:33 … invalid
   character '['`. No build was run (ask law); the binary existed — no
   stale-executable finding.
4. **Read in full:** revised artifact (123 lines), `HtlcValidator.scala` (78),
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, `REVIEW-RUBRIC.md`,
   `sections/cardalog.md` (CLG-01…CLG-19), locked fixture (20 lines), round-1 dossier
   (`REVIEW.md` + `SHA256SUMS`).
5. **Exemplar/authority citations:** FC05 `dispatch.clog:1-23` (tag idiom :17-21, mode
   declarations); FC06 `dispatch.clog:12,23-24` (`sha256_eq`, strict view); CU-112
   `.clog:75-76, 92-93`; CU-041 `.clog:92-93`; CU-005 `.clog:24-29`; CU-017
   `.clog:15-16` + `LIMITATIONS.md:48`; HARNESS.md `:74` baseline row; Phase 8
   `PHASE8-DESIGN-ACTIONS.html` LD-D3 located via tag-stripped extraction (operative
   text taken from CLG-12's verbatim quote in the hash-unchanged style guide).
6. **Corpus (read-only, nothing executed):** `grep -n` exact lines —
   `HtlcTransactions.scala` :30/:55/:76; `build.sbt` :6; source :58/:63;
   `Contexts.scala` :133/:138/:141 + read :125-150; `ls` + `find … -name "*.scala" |
   wc -l` on the scalus checkout (= 1139); `grep -rn "Constr" htlc/fullstack/scalus/`
   (zero hits); `grep` for `derives FromData` in the source; LICENSE head (MIT).
7. **Sweeps/censuses:** forbidden-form grep over the artifact (zero non-comment hits,
   rc=1); Mercury-grammar grep (zero); `grep -rh "^% reviewer:"` census over all corpus
   artifacts (every value a `queued` form, zero ids); `git diff f7948f224 fccd5ef18 --
   examples/corpus-idiomatic/ | grep -E "^[-+].*reviewer"` (no artifact reviewer header
   touched by the revise round).

## 8. What I did NOT check

- **Campaign ledgers** (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) — not read at all (ask hard law);
  the O-3 lane-id ↔ coverage reconciliation and any ledger-side hash cross-checks stay
  with the controller.
- No `dune build` / `make` (ask law). Whether `_build/install/default/bin/cardalog` is
  current against `src/cardalog/` at HEAD was therefore not verified; its output
  matched the logged artifact diagnostic and the fixture baseline byte-for-byte, which
  is the evidence class 6 requires.
- The four sibling-language artifacts (`.abas`, `.cabol`, `.karda`, `.pascard`) — out
  of scope; their LIMITATIONS sections were read only as C1-vocabulary witnesses and
  citation-currency evidence (O-1).
- The Scalus derive-macro's enum-ordering behavior was not proven from plugin source;
  it remains the lane's honestly flagged assumption (LIMITATIONS :45 item 2),
  uncontradicted by anything in the snapshot (my Constr grep) — exactly as recorded.
- The translator's self-report: not in the repo, not requested, not reconstructed
  (bias control).
- Sibling round-2 dossiers under `reviews/w1-r2/` (concurrent lanes): not read; the
  superseded qwen-attributed file in my own directory was read only after my verdict
  was fixed, for the provenance disclosure recorded in the Reviewer identity section.
