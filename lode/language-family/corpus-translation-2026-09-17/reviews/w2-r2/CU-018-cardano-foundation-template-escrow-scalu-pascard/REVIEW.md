# Senior re-review (W2 round 2, final) — CU-018-cardano-foundation-template-escrow-scalu × pascard

**VERDICT: ACCEPT** — coverage `accepted` (parse clean). **a6_confirmed:
true** (every form authority-sanctioned; the route accepts, exit 0
reproduced — no failure to log). **parse_clean_confirmed: true.**

The single round-1 blocking finding (F-1, class 1 fidelity: Pay arm's
`sellerOutputs.nonEmpty` leg, `EscrowValidator.scala:127-130`, dropped
without a limitations entry) is corrected **exactly as prescribed**, in
both places, documentation-only, with the policy body byte-preserved. All
six rubric classes pass on the revised artifact. This is the final round
(campaign plan L-5: revise round 1 of ≤ 2); nothing remains to revise.

**Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md). Review date: 2026-09-26. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Round: W2-r2 (plan L-5, final
round for this artifact). Reviewer is not the author lane
(`w2-cu-0018-pascard`) and is not the round-1 reviewer spawn (fresh
context; the round-1 dossier was read as evidence, its claims
independently re-verified where cited below).

Reviewed bytes are pinned in `SHA256SUMS` (artifact
`b8d2fa94…22c4a7` — recomputed this session and matching the dispatch
ask's recorded value; revised companions `LIMITATIONS.md`
`52908c44…c290`, `VERIFICATION.md` `4b46ee9c…0cb5`; `SOURCE.md`
`a8a692fb…308d` unchanged from round 1).

---

## Round-1 finding verification

### F-1 (class 1, fidelity, blocking) — CORRECTED, both prescriptions applied exactly

Round-1 prescribed (dossier `reviews/w2-r1/…/REVIEW.md:71-85`) a
documentation-only correction in two places, with the policy body
explicitly frozen ("artifact lines 56–82 … must not change").

**Correction 1 — artifact header dropped-legs sentence.** Prescribed:
extend the Pay clause to read "…; Pay's contractBalance === escrowAmount +
initializationAmount fully-funded precondition, **its
seller-outputs-nonEmpty leg (EscrowValidator.scala:127-130)**, its
buyer-outputs-nonEmpty leg, and its seller payout of exactly escrowAmount
+ initializationAmount; …". **Applied verbatim** — revised
`.pascard:25-29` reads exactly that. The git diff of the revise commit
confirms the only artifact change is the inserted clause:

```
$ git diff 908fdbacc HEAD -- <artifact>
@@ -24,6 +24,7 @@
     === escrowAmount + initializationAmount fully-funded precondition, its
+    seller-outputs-nonEmpty leg (EscrowValidator.scala:127-130), its
     buyer-outputs-nonEmpty leg, and its seller payout of exactly
```

The source citation is accurate: `sed -n '105,150p'` of the pinned source
(`…/cbc86fc5d5a2/escrow/fullstack/scalus/EscrowValidator.scala`) shows
`require( sellerOutputs.nonEmpty, "Seller outputs must not be empty" )`
at precisely :127-130 inside `handlePay` (:112-148).

**Correction 2 — LIMITATIONS.md pascard entry.** Prescribed: extend the
existing entry to record Pay's seller-outputs-nonEmpty (:127-130), no
output-existence predicate on this surface, noting explicitly it is NOT
subsumed (the artifact's Pay arm keeps no seller-payout leg), weakening
the Pay arm beyond the zero-amount corner. **Applied exactly** —
`LIMITATIONS.md:72` now reads: "Pay seller-outputs-nonEmpty (source
:127-130), Pay buyer-outputs-nonEmpty, and Refund seller-outputs-nonEmpty
dropped: no output-existence predicate (Refund's paid-buyer nonEmpty
subsumed by AtLeast except at escrowAmount = 0; **Pay's
seller-outputs-nonEmpty is NOT subsumed - the artifact's Pay arm keeps no
seller-payout leg, so this drop weakens the Pay arm beyond the
zero-amount corner**)". Every prescribed element is present; the factual
claim checks against the artifact (Pay arm `.pascard:73-76` keeps only
`require Context.Tx.SignedBy(Datum.buyer);` — no seller-payout leg).

**Body frozen as required.** The revise diff (above) touches only the
header comment; the policy body (revised `.pascard:57-83`) is content-
identical to the round-1-reviewed body (shifted one line by the header
addition). Working tree is clean for the unit (`git status --porcelain`
on the unit directory: empty). The round-1-reviewed bytes
(`7c26d478…53fad98` per the round-1 `SHA256SUMS`) reproduce exactly from
`git show 908fdbacc:<artifact>` — recomputed this session — so the
review chain authored → round-1-reviewed → revised is continuous.

### Non-blocking observations from round 1

- **O-1** (SOURCE.md:12 "Translation date: 2026-09-26" vs header
  `date: 2026-09-24`): unchanged; SOURCE.md is byte-identical to round 1
  (hash matches the round-1 pin). Still a controller-side nit, still
  non-blocking.
- **O-2** (ValuePaidToAtLeast aggregation uncertainty disclosed in
  LIMITATIONS.md "Lane uncertainties" #2): unchanged, still honestly
  disclosed. No action.

## Re-score of the six rubric classes on the revised artifact

### 1. Fidelity (blocking) — PASS

The F-1 gap is closed: every dropped policy-bearing leg of the source is
now recorded in both the artifact header and `LIMITATIONS.md`. The
round-1 leg-by-leg trace (boundary :45-57, Deposit :69-110, Pay :112-148,
Refund :150-184, datum/redeemer ABI, purpose, 18 error strings, no
validity interval, net relation strictly weaker) stands unmodified
because the body is byte-preserved; this session re-verified the F-1
area directly against the source (Pay arm legs :117-120, :127-130,
:132-135, :137-140, :142-147 — all four drops now recorded, the kept
buyer-signature leg present at `.pascard:74`). Purpose spending
preserved (`.pascard:59`, A9).

### 2. Surface legality (blocking) — PASS (A3 by sanction)

Body unchanged; every form remains as enumerated in round 1: PAS-17
shell 2 (`program`/`params Context`/`purpose spending`, no era clause),
PAS-04 record and enum types, PAS-06 `case` dispatch punctuation, PAS-08
`require Context.Tx.SignedBy(…)`, PAS-12
`require Context.Tx.ValuePaidToAtLeast(…)`, PAS-07 bare `accept`, PAS-02
provenance header; no invented syntax, no cross-language leakage (A7).
Style authorities re-hashed this session and identical to the round-1
pins (`sections/pascard.md` `4f06c16d…c979`, FC01 locked fixture
`3a8ae2ce…6196`, FC05 vault `3e1a3032…962d`) — the sanction basis is
unchanged.

### 3. Idiomaticity (quality) — PASS

Unchanged FC05-register shape: one `case` over the redeemer enum in
source constructor order, one `require` per line, datum-field operands.
Nothing non-idiomatic introduced by the revise (header prose only).

### 4. Honesty (blocking) — PASS

Bias control kept: no translator self-report consulted; companions
audited as claims. The new LIMITATIONS.md sentence is factually true
(verified against `.pascard:73-76`). VERIFICATION.md was regenerated
2026-09-26 and its pascard record (:39-42) matches this session's
reproduction exactly (command, exit 0, `parsed-clean`, diagnostic) — no
fake verification data. The header's provenance fields re-verify: source
sha256 recomputed `0f01f2ac…f66ca1a` = header `.pascard:49` = SOURCE.md
:9. The net-relation claim ("strictly weaker") remains true and is now
supported by a complete drop record. No overstatement.

### 5. License/provenance (blocking) — PASS

Header A1 block unchanged (unit-id, corpus-row CC-0018, repo, commit
pin, path, sha256, license MIT, purpose, base-commit, date, lane,
reviewer: queued per PAS-21(1)). MIT license re-verified this session:
pinned repo `LICENSE` sha256 `8e789817…678f`, identical to the round-1
pin.

### 6. Parse evidence (blocking) — PASS (A5 reproduced this session)

VERIFICATION.md pascard record (:39-42): `dune exec pascard -- parse
<artifact>` (via `_build/install/default/bin/pascard`), exit 0,
`parsed-clean`, diagnostic `name: CardanoFoundationTemplateEscrowScalu |
params: [Context] | body: [case]`. Reproduced this session from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.pascard
name: CardanoFoundationTemplateEscrowScalu
params: [Context]
body: [case]
EXIT=0
```

Identical exit and diagnostic; first diagnostic line `name:
CardanoFoundationTemplateEscrowScalu` matches the recorded mechanical
state. **A6 determination: confirmed** — every form is authority-
sanctioned (class 2) and the route accepts; there is no failure to log.
The artifact is **parsed-clean**; coverage `accepted`.

## Checks run (this session)

1. `shasum -a 256` on the revised artifact → `b8d2fa94…22c4a7` — matches
   the dispatch ask's recorded value.
2. `shasum -a 256` on the four unit companions → artifact above, SOURCE.md
   `a8a692fb…308d` (unchanged from round 1), LIMITATIONS.md
   `52908c44…c290`, VERIFICATION.md `4b46ee9c…0cb5` (both revised).
3. `git diff 908fdbacc HEAD -- <artifact>` → exactly one header-comment
   line added; body untouched. `git status --porcelain` on the unit
   directory → clean. `git show 908fdbacc:<artifact> | shasum -a 256` →
   `7c26d478…53fad98`, matching the round-1 dossier's pin (review chain
   continuous).
4. `sed -n '105,150p'` on the pinned corpus source → Pay arm legs
   confirmed, `sellerOutputs.nonEmpty` require at exactly :127-130.
5. `shasum -a 256` on the pinned source → `0f01f2ac…f66ca1a` (matches
   header :49 / SOURCE.md :9 / round-1 pin); on the pinned repo `LICENSE`
   → `8e789817…678f` (round-1 pin); on the style authorities
   (REVIEW-RUBRIC.md `cf881b7a…cc45`, sections/pascard.md
   `4f06c16d…c979`, FC01 `3a8ae2ce…6196`, FC05 `3e1a3032…962d`) → all
   identical to the round-1 pins.
6. Parse gate reproduction (command and output above) → exit 0,
   diagnostic identical to VERIFICATION.md :39-42.
7. Read in full: round-1 dossier (REVIEW.md + SHA256SUMS); the revised
   artifact (83 lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md;
   REVIEW-RUBRIC.md §1-2 (six classes + verdict rules).

## Not checked

- The sibling four languages' CU-018 artifacts (out of scope —
  per-artifact review).
- The full leg-by-leg re-trace of arms other than Pay (the body is
  byte-preserved from the round-1-reviewed artifact whose trace passed;
  re-running it would re-litigate an unchanged artifact).
- The locked-fixture route rejection baseline (not needed: this artifact
  is route-register and parses clean).
- Execution semantics of `ValuePaidToAtLeast` in the compiler backend
  (route behavior is not the legality test; O-2 disclosure stands).
- `dune build` / `make` — forbidden by the ask and not needed (the
  installed `_build/install/default/bin/pascard` existed and ran).

## Verdict

**ACCEPT** — all round-1 corrections applied exactly; all six classes
pass. Coverage: `accepted` (parse clean, every form sanctioned).
