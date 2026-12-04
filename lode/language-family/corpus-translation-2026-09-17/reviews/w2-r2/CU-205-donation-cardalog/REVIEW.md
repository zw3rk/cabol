# VERDICT: ACCEPT — CU-205-donation × cardalog (W2 RE-REVIEW round 2, final)

**a6_confirmed: true.** Both round-1 blocking corrections are applied exactly
as prescribed, the six rubric classes pass on the revised bytes, and I
reproduced the recorded parse rejection byte-identically. Coverage to be
recorded **accepted-pending-route** (rubric §5, plan A6): every locked-surface
form is authority-sanctioned and the pre-lock route's rejection is reproduced
and logged. This is the final round (campaign plan L-5: <=2 revise rounds);
nothing remains outstanding — no third round needed, no escalation.

---

## Reviewer identity

- Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), **fresh
  context**, reasoning **max** — review provider per the user's 2026-09-24
  third substitution (CLAUDE.md); dossier date **2026-09-26**; campaign base
  commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; **W2 RE-REVIEW round 2**
  (campaign plan L-5 revise round 1 of <=2). I am not the authoring lane and
  not the round-1 reviewer instance; I never saw a translator self-report
  (none is in the repo; the companions were audited as claims, none credited
  as proof).
- **Writes:** only this dossier directory
  (`…/reviews/w2-r2/CU-205-donation-cardalog/`: `REVIEW.md`, `SHA256SUMS`),
  created with `mkdir -p`. No campaign ledger touched (coverage.jsonl /
  STATUS.md read only). No `src/`, `test/`, `examples/`, `Makefile`, or
  locked-surface-migration file modified. The artifact and its companions are
  unmodified by this review. Corpus was read and hashed only, **never
  executed**. **No `dune build`, no `make`** — the parse route was run via the
  pre-built `_build/install/default/bin/cardalog`, per the ask's no-build law.

## Material reviewed

- **Revised artifact:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog`
  — 165 lines, sha256 `80fa1c2ed00a84da88ff21ecf380148779d195260d590273d74d4d36d9c24573`
  (my own `shasum -a 256`) = the hash the ask names = the coverage.jsonl
  `artifact_sha256` for the CU-205-donation/cardalog row (read-only grep).
- **Round-1 dossier (read in full):**
  `…/reviews/w2-r1/CU-205-donation-cardalog/REVIEW.md` (REVISE, two findings
  F-1/F-2) and its `SHA256SUMS` (pins the as-then-reviewed artifact
  `ac82fed8…4ec3e` and companions).
- **Companions audited (none credited as proof):** `SOURCE.md` (sha256
  `61f5bfc5…` — byte-identical to the round-1 pin), `LIMITATIONS.md` (sha256
  changed via cabol/pascard sections only; cardalog section unchanged — my
  git diff), `VERIFICATION.md` (regenerated 2026-09-26; cardalog entry
  content verified against my own reproduction, §3).
- **Corpus source of record, re-read in full:**
  `…/repositories/lley154/helios-examples/186166e1a8df/donation/contracts/donation.hl`
  (77 lines).
- **Vendored compiler evidence:** `…/donation/src/helios.js` — the corrected
  citation window re-read (`sed -n '22045,22060p'`).
- **Style authority spot-check:** locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog` (sha256 `a806be07…` =
  round-1 pin), lines 1-20 re-read against the artifact's skeleton and head.
- **Revise provenance:** `git log`/`git diff` on the artifact path — authoring
  commit `908fdbacc`, revise commit `811403f23` (2026-09-26, "W2 revise
  round 1 (L-5)"); working tree clean vs HEAD for this unit.

---

## 1. Round-1 correction verification (the round-2 gate)

The round-1 dossier prescribed exactly two blocking corrections. The full
revise diff on the `.clog` (`git diff 908fdbacc 811403f23 -- <artifact>`)
touches exactly those two lines and nothing else:

**F-1 (class 1, record accuracy) — APPLIED EXACTLY, verified true.**
Round-1: `.clog:132` claimed the four key constants are "in source order";
they are listed alphabetically. Correction allowed either a rewording
(example given verbatim) or a fact reorder. The revise reworded:
- before: `% The four source key constants in source order (source lines 15-27).`
- after (`.clog:132`): `% The four source key constants (source lines 15-27), listed alphabetically.`

Verified against the bytes: fact order is `admin_key` (:133), `donor_key`
(:135), `merchant_key` (:137), `refund_key` (:139) — alphabetical; the
source declares MERCHANT (donation.hl:15), DONOR (:19), REFUND (:23),
ADMIN (:27) — so the old claim was false and the new claim is **true**. The
four 56-hex literals are unchanged and byte-identical to the source set
(4/4; my grep-extract + `diff`: `#hex` literals from donation.hl vs
`'hex'` literals from the artifact, sorted — "PKH SETS BYTE-IDENTICAL").

**F-2 (class 1, citation precision) — APPLIED EXACTLY, verified accurate.**
Round-1: `.clog:22` cited `helios.js:22050-22053`, which omits the
load-bearing registration loop at 22054-22055. Correction: `22049-22056`
(or `22054-22055`). The revise applied the first option:
- before: `donation/src/helios.js:22050-22053`
- after (`.clog:22`): `donation/src/helios.js:22049-22056`

Verified against the vendored source (`sed -n '22045,22060p' helios.js`):
22049 is the `constructor(site, name, members, impl)` line; the loop
`for (let i = 0; …) { this.#members[i].registerParent(this, i); }` sits at
**22054-22055**, inside the cited window; 22056 closes the loop. The
citation is now line-exact.

**Nothing else changed in the artifact.** The diff has exactly two hunks,
both comment lines. All code, directives, facts, and the clause are
byte-identical to the round-1-reviewed bytes, so the round-1 audits that
found zero findings in classes 2 and 3 carry over unchanged; I re-checked
the load-bearing class-1 substance independently (above and §2) rather than
relying on that carry-over alone.

**Companion updates:** VERIFICATION.md was regenerated (date token now
"2026-09-26 (regenerated after W2 revise round 1)"; the cabol diagnostic
line moved to :116 because the sibling `.cabol` artifact also revised — out
of this per-language review's scope); the **cardalog entry is content-
identical to round 1** (command, exit 1, state, diagnostic). LIMITATIONS.md's
**cardalog section is unchanged** (the file's hash moved only via cabol and
pascard section edits — my git diff; out-of-scope sections not re-audited
here). SOURCE.md is byte-identical (`61f5bfc5…` = round-1 pin).

## 2. Re-score of the six rubric classes on the revised bytes

**Class 1 — Fidelity (blocking): PASS, zero findings.** F-1/F-2 corrected
(§1). Substance re-verified on this pass: datum field order
`orderAmount/orderId/adaUsdPrce` (donation.hl:4-6) preserved as
`donation_datum(OrderAmount, _OrderId, _AdaUsdPrce)` (:158-159) with the
source typo kept; redeemer tags `spend_tag(0). refund_tag(1).` (:129-130)
match declaration order Spend (:10) / Refund (:11) with accurate vendored
grounding; the Spend arm remains fail-closed (no selector, no clause selects
`spend_tag` — :151-152 comment, code :142-144 and :153-165 confirm only
`selected_refund`/`refund_tag` are wired); the Refund clause (:153-165) is
unchanged; constants recorded-not-used re-verified (my filtered grep: no
non-comment occurrence of `90` or `1000000` in the artifact — exit 1).
Purpose spending preserved (:8, :157 `spending_script`), never swapped (A9).

**Class 2 — Surface legality (blocking): PASS, zero findings.** The revise
introduced no forms (two `%` comment lines, CLG-01-conformant: one `%` per
line). The code section is byte-identical to the round-1 bytes whose
per-predicate LD-D3 audit found zero findings. My independent spot-check:
the directive skeleton (:94-100) and clause head (:153-159) are
fixture-exact against the locked fixture (`family_vesting_claim.clog:1-16`,
hash `a806be07…` = round-1 pin): `module/2` export list, both
`use_module/1`s, `plutus(v3)`, `export_validator/1`,
`traversal_bound(tx_signer/2, signatories_of(1))`, `script_context/3` +
`spending_script/2` + `just/1` deep pattern with named ignores.

**Class 3 — Idiomaticity (quality): PASS, zero findings.** Unchanged code;
the two reworded comments are plain, accurate, and in the artifact's
established voice.

**Class 4 — Honesty (blocking): PASS, zero findings.** Companions audited
as claims: SOURCE.md byte-identical to the round-1-audited bytes;
LIMITATIONS.md cardalog section unchanged (eleven entries, round-1-verified,
still true of the revised bytes — the fail-closed Spend, both refund
weakenings with correct directions, the CLG-17 net-acceptance sentence, the
pending-route form list, the name mapping, constants recorded-not-used,
version/trace drops, the typo, the unused-fact disclosure); VERIFICATION.md
cardalog entry matches my own byte-identical reproduction (§3). No
fabricated evidence, no overstated fidelity, no concealed limitation. The
two corrected claims are now true.

**Class 5 — License/provenance (blocking): PASS.** Header :1-12 unchanged
from the round-1 bytes; round-1 verified every load-bearing field (unit-id,
corpus-row CC-0205, repo/commit/path/sha256, MIT license, purpose spending,
base commit). The wave-systemic observations O-1 (header date `2026-09-24`
vs ledger `2026-09-26`), O-2 (header lane `w2-cu-0205-cardalog` vs ledger
`w2-cu-205-cardalog`), O-3 (reviewer-field annotation) persist unchanged and
keep the round-1 disposition: **controller-routed observations, not scored
per-artifact findings**, per the campaign's documented handling of these
exact classes (round-1 dossier §7 evidence; the controller's post-revise
coverage row still carries lane `w2-cu-205-cardalog`, date `2026-09-26`, and
review "REVISE (W2 round 1) — corrections applied; round-2 re-review
queued" — my read-only grep). No new class-5 finding.

**Class 6 — Parse evidence (blocking): PASS; A6 confirmed.** See §3.

## 3. Parse evidence (my own reproduction, this session)

From `/Users/angerman/Projects/zw3rk/cabol`, the exact command the ask
names, against the pre-built binary (no build run):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.clog:94:27-94:27: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 (cardalog entry), to the coverage.jsonl
row's `diagnostic`, and to the ask's recorded mechanical state. The span
:94:27 still points at the `[` of the `module/2` export list — as round 1
predicted, the module line was untouched by the revise. **A6 determination
(rubric §5):** (a) every locked-surface form is authority-sanctioned (§2 —
fixture-exact skeleton and head; LD-D3/LD-D4 supplemental forms and
pre-lock-attested relations per the round-1 audit, all unchanged); (b) the
parse failure is reproduced here and logged in VERIFICATION.md. →
**a6_confirmed = true**; coverage: **accepted-pending-route**.

## 4. Checks run (all in this session, from /Users/angerman/Projects/zw3rk/cabol unless noted)

1. `shasum -a 256 <artifact>` → `80fa1c2e…4573` ✓ = ask = coverage.jsonl row.
2. `git log --format="%h %ad %s" --date=short -5 -- <artifact>` → authoring
   `908fdbacc` + revise `811403f23`; `git diff 908fdbacc 811403f23 -- <artifact>`
   → exactly two hunks (:22 citation, :132 order claim) ✓; `git status
   --porcelain` on the unit → clean (no post-commit edits).
3. `git diff 908fdbacc 811403f23 -- LIMITATIONS.md VERIFICATION.md` →
   cardalog sections unchanged; cabol/pascard sections revised (out of scope).
4. `sed -n '22045,22060p' …/donation/src/helios.js` → constructor at 22049,
   registration loop `registerParent(this, i)` at 22054-22055 ✓ (F-2 window
   now line-exact).
5. PKH cross-check: `grep -o '#[0-9a-f]\{56\}' donation.hl | tr -d '#' | sort`
   vs `grep -o "'[0-9a-f]\{56\}'" <artifact> | tr -d "'" | sort` → `diff`
   clean, "PKH SETS BYTE-IDENTICAL (4/4)"; artifact fact order
   admin/donor/merchant/refund (:133-139) = alphabetical ✓ (F-1 new claim
   true); source declaration order MERCHANT/DONOR/REFUND/ADMIN
   (donation.hl:15-27) confirmed by full re-read.
6. Constant-leak check: `grep -n "90\|1000000" <artifact> | grep -v
   "^[0-9]*:%"` → no matches (exit 1) — no fabricated SPLIT/minAda use.
7. `_build/install/default/bin/cardalog check <artifact>` → exit 1,
   diagnostic byte-identical to VERIFICATION.md / coverage row / ask (§3).
8. `shasum -a 256` companions + locked fixture → SOURCE.md `61f5bfc5…` =
   round-1 pin; LIMITATIONS.md `daaa29b8…` (changed via out-of-scope
   sections); VERIFICATION.md `ee386cfd…` (regenerated); fixture
   `a806be07…` = round-1 pin.
9. Read in full: revised artifact (165 lines), donation.hl (77 lines),
   round-1 REVIEW.md + SHA256SUMS, REVIEW-RUBRIC.md, VERIFICATION.md,
   SOURCE.md; extracted LIMITATIONS.md cardalog section (`awk`); fixture
   lines 1-20.
10. coverage.jsonl CU-205 cardalog row read (read-only): lane/date/diagnostic/
    review-state evidence for §2 class 5 and §3.

## 5. What I did NOT check

- **No execution of any artifact or corpus code** (hard law); fidelity
  judgments are source-to-source.
- **No build or test run** (`dune build`, `make`) — forbidden by the ask;
  the pre-built route binary was used as-is.
- **Sibling artifacts in this unit** (`.abas/.cabol/.karda/.pascard`) — out
  of scope; per-language verdicts are independent. The cabol/pascard-section
  edits in LIMITATIONS.md and the moved cabol diagnostic in VERIFICATION.md
  belong to those artifacts' own round-2 reviews.
- The round-1 reviewer's seven vendored-citation spot checks were not all
  re-executed; I re-verified the corrected one (F-2) and the constant-leak /
  PKH substance, and audited the companions as claims per the ask. Round-1's
  zero-finding classes 2/3 carry over because the code section is
  byte-identical (check 2).

---

**Bottom line:** both prescribed corrections are applied exactly and verified
true against the vendored sources; nothing else moved; the six classes pass;
the parse rejection reproduces byte-identically and is A6 evidence only.
**ACCEPT — record accepted-pending-route.**
