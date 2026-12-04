# VERDICT: ACCEPT — CU-205-donation × pascard (W2 RE-REVIEW round 2, final round)

- **unit_id:** `CU-205-donation`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.pascard` (95 lines)
- **artifact sha256 (recomputed by me):** `7460aef28d120e72de4c6a815e9fc7d4aa11c08fb00b9e3f9fd2eb8c5e8c8890` — matches the ask's recorded value, the round-1 dossier's pin, and the `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` pascard cell (`artifact_sha256`). The artifact is **byte-identical to the round-1-reviewed bytes**; the revise touched only companion documents.
- **verdict:** `ACCEPT` — the single round-1 blocking finding (F-1, class 1) is corrected exactly as prescribed (option (b), verbatim), the corrected claim re-verified as true against the pinned source, and all six rubric classes pass on the revised cell. Coverage to record: **`accepted`** (parse clean, route accepts).
- **a6_confirmed:** `true` — both limbs hold: (a) every form the artifact uses is authority-sanctioned (round-1 class-2 inventory, re-grounded this round by byte-identity plus my own spot-checks: `ValuePaidToAtLeast` attested verbatim at `sections/pascard.md:163` and `:298`; PAS-17 shell pinning at `sections/pascard.md:427`; PAS-17 shell 2, pure route register, no hybridization), and (b) there is no parse failure to reproduce — the gate exits 0 and the logged diagnostic matches my own run exactly, so limb (b) is satisfied by exact reproduction. The recorded coverage state is therefore plain `accepted`, not `accepted-pending-route`.
- **parse_clean_confirmed:** `true` — reproduced this session (class 6 below): exit 0, first diagnostic line `name: Donation` = the ask's expected line.
- **blocking findings:** 0
- **non-blocking observations routed to the controller:** 2 (O-1 lane-token zero-padding, O-2 header-vs-ledger date — carried over from round 1, wave-wide, controller-owned; unchanged by the revise and not artifact corrections)
- **revise rounds consumed:** 1 of 2 (this re-review closes the artifact: L-5 final round, no further revise needed)

## Reviewer identity

- Model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh context, reasoning `max` — review provider per the user's 2026-09-24 third substitution (CLAUDE.md); dossier date 2026-09-26 (every command below was run in this session on 2026-09-26 host time).
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — carried from the artifact header (:10), SOURCE.md (:11), and the coverage cell (`baseline_pin`); consistent everywhere I looked.
- W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2) — the final round for this artifact. Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (verdict rules re-read this session: rubric :44-53 — ACCEPT = zero findings in all six classes).
- I am not the author lane (`w2-cu-0205-pascard` per artifact header :12) and not the round-1 reviewer session (fresh context; the round-1 dossier was given to me as input, its prescriptions audited against the primary evidence, not trusted).
- Bias control (plan §9): the translator's self-report is not in the repo and was not requested. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims under audit; every testable claim relevant to the revise was re-derived from the pinned source, the git record, the ledgers (read-only), or my own command runs.

## Round-1 correction verification (the heart of this round)

Round 1 (dossier `reviews/w2-r1/CU-205-donation-pascard/REVIEW.md`, sha256 `fae20d59…f9a8` recomputed by me) returned exactly one blocking finding:

> **F-1 (class 1):** LIMITATIONS.md pascard section :73 claimed the dropped merchantPkh "value is preserved in the header prose only" — false; the merchant hash appears nowhere in the pascard artifact or its docs. Prescribed correction (either alternative satisfies): **(a)** add the source hash literal `3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c` to the artifact header prose at :54-55, or **(b)** rewrite the LIMITATIONS clause to `the value remains recoverable from the pinned source at donation.hl:15` — companion-only edit, artifact and gate untouched.

**Verification — correction (b) applied exactly:**

1. **The revise diff** (`git diff c7aa7641c..811403f23 -- examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/`, run this session; `c7aa7641c` = W2 review round 1 integration, `811403f23` = W2 revise round 1, confirmed by `git log` on the unit directory) changes the pascard section of LIMITATIONS.md in exactly one clause:
   - old (:73): `merchantPkh const (donation.hl:15) omitted - its only use is the dropped merchant leg (CU-011 goal precedent); the value is preserved in the header prose only.`
   - new (:73): `merchantPkh const (donation.hl:15) omitted - its only use is the dropped merchant leg (CU-011 goal precedent); the value remains recoverable from the pinned source at donation.hl:15.`
   That is prescription (b) verbatim. (The same diff also adds one trailing blank line at end of file — no consequence. The `.cabol`/`.clog` siblings and the cabol/cardalog sections of LIMITATIONS.md changed too, but those belong to the other language cells' reviews and are out of my scope.)
2. **The artifact was not touched**, as (b) requires: no `.pascard` entry in the revise diff; recomputed sha256 `7460aef2…8890` is byte-identical to the round-1 pin. `git show c7aa7641c:…/LIMITATIONS.md | shasum -a 256` → `814214a5…07ab` = the round-1 dossier's as-reviewed pin, confirming the diff base is exactly what round 1 reviewed.
3. **The corrected claim is true.** `grep -n "3d62bf" ` on the pinned source (run this session) → `15:const MERCHANT_PKH: ByteArray = #3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c` — the value is recoverable from the pinned source at donation.hl:15, exactly as the revised clause states. Source sha256 recomputed `51c0f129…5f0c` = the header/SOURCE.md pin, so "the pinned source" is the hash-verified file the clause cites.
4. **The false clause is gone everywhere**: `grep -n "preserved in the header prose" LIMITATIONS.md` → no match (grep exit 1).
5. **The gate re-run the prescription demanded**: VERIFICATION.md regenerated (`- date: 2026-09-26 (regenerated after W2 revise round 1)`, :3); the pascard section (:37-42) is unchanged — exit 0, `parsed-clean`, diagnostic `name: Donation | params: [Context] | body: [case]` — and I reproduced it exactly this session (class 6). Output unchanged, as the prescription predicted.

**F-1: CLOSED.** No new finding arises from the revise.

## Class re-scores on the revised cell

### Class 1 — Fidelity (0 findings)

The artifact is byte-identical to the bytes round 1 traced leg-by-leg against donation.hl (round-1 trace table verified round 1; source re-read this session at the merchant-const lines, source hash re-verified). The only class-1 defect was F-1's false preservation-location clause in the companion record — now corrected and re-verified true (above). The fidelity record (header :25-68 + LIMITATIONS.md pascard section :68-78) is now accurate in every clause I tested: the drop of merchantPkh is recorded, its reason (only use is the dropped merchant leg, donation.hl:60 — confirmed by my grep hit at source :60) is recorded, and its recoverability location is now truthfully stated. PAS-19 net-relation sentence present in header (:60-68) and LIMITATIONS (:71). Nothing re-litigated; nothing new found.

### Class 2 — Surface legality (0 findings)

Judged by sanction, not route acceptance (the ask's A3 rule). Byte-identity to the round-1 artifact carries the round-1 full form inventory (PAS-17 shell 2, pure route register, no locked-register forms, no PAS-15 gap forms, no hybridization); I re-grounded it this session with my own reads and spot-checks rather than trusting it: artifact read in full (95 lines; forms: `program`/`params`/`purpose spending`/typed `const … PaymentKeyHash`/`Integer`/`type … record … end`/enum `type … = (Spend, Refund)`/`case Context.Redeemer of` with bare labels/`require Context.Tx.SignedBy`/`require Context.Tx.ValuePaidToAtLeast`/bare `accept`); `ValuePaidToAtLeast` attested verbatim in the style guide (`sections/pascard.md:163`, `:298`: `require Context.Tx.ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum);`); PAS-17 shell pinning confirmed at `sections/pascard.md:427` ("Sanctioned file shells (exactly these four, no hybrids)"). No invented syntax, no cross-language leakage, no embedded UPLC (A7).

### Class 3 — Idiomaticity (0 findings)

Unchanged artifact; the round-1 quality assessment stands (FC05-vault-shaped shell-2 program, PAS-14 naming, one `require` per line, exhaustive `case`, disclosed program rename from the source's misleading validator name `vesting`). Nothing in the revise touched the code section.

### Class 4 — Honesty (0 findings; no ground for REJECT)

The single false claim round 1 found is now true (F-1 closure above). VERIFICATION.md's regeneration is truthful: its pascard claims (exit 0, parsed-clean, diagnostic) reproduce exactly under my own run; the date line honestly records the regeneration cause; the cabol diagnostic update in the same file (:21, line 107→116) correctly tracks the cabol sibling's growth per the revise diff (out of my scope but consistent). No fabricated verification data, no overstated fidelity, no hidden dropped behavior → no class-4 REJECT trigger.

### Class 5 — License/provenance (0 findings; 2 controller-routed observations carried over)

Header A1 fields unchanged (byte-identical artifact) and previously verified; coverage cell re-read this session: `artifact_sha256` = my recomputation, `baseline_pin` = the campaign base, `review` = `REVISE (W2 round 1) — corrections applied; round-2 re-review queued`, `revision` = `w2-r1-revise (2026-09-26)` — the ledger truthfully reflects the round-1 disposition and this queued re-review. The review-log.jsonl row `w2-r1-CU-205-donation-pascard` (read this session) records the round-1 dossier and reviewer model `moonshot-kimi/k3` — provenance honest.

- **O-1 (controller-owned, unchanged):** header lane token `w2-cu-0205-pascard` (4-digit) vs coverage `"lane": "w2-cu-205-pascard"` (3-digit) — wave-wide, dispositioned in W1 (w1-r1 CU-037 dossier O-1); not an artifact correction.
- **O-2 (controller-owned, unchanged):** header `date: 2026-09-24` vs controller records 2026-09-26 — uniform across all 120 W2 artifacts per the round-1 census; not an artifact correction.
- **Reviewer-token note (not a finding):** the header still carries bare `reviewer: queued …` after round 1. I verified this is wave-uniform, not a defect of this cell: the accepted siblings CU-204 (`CU-204-vesting.pascard:66`) and CU-210 (`CU-210-helios-escrow.pascard:13`) carry the identical bare `queued` token — reviewer identity lives in the coverage/review-log cells, and prescription (b) explicitly required the artifact untouched. No action.

### Class 6 — Parse evidence (0 findings; reproduced exactly)

VERIFICATION.md pascard section (:37-42): command `dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`), exit 0, `parsed-clean`, diagnostic `name: Donation | params: [Context] | body: [case]`.

My reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.pascard
name: Donation
params: [Context]
body: [case]
EXIT: 0
```

Exit 0; three diagnostic lines identical in content and order to the logged `|`-joined diagnostic; first line `name: Donation` = the ask's expected first diagnostic line = coverage.jsonl `"diagnostic"`, `parse_exit: 0`, `parse_state: "parsed-clean"`. No parse failure exists to log; A6 limb (b) is satisfied by exact reproduction. No build was needed or run (the ask forbids `dune build`/`make`; the existing binary worked).

## Findings summary

- **Round-1 F-1 (blocking, class 1): CLOSED** — correction (b) applied verbatim at LIMITATIONS.md:73 (verified in the `c7aa7641c..811403f23` diff); the corrected claim re-verified true against the pinned source (`grep -n "3d62bf"` → donation.hl:15 carries the merchant hash; source sha256 re-matched); artifact byte-identical as prescribed; parse gate re-run and reproduced.
- **New findings this round: none, blocking or otherwise.**
- **O-1/O-2 (controller):** lane-token zero-padding and header-date variances — carried over, wave-wide, controller-owned, unchanged by the revise.

## Checks run (this session, exact commands)

1. `shasum -a 256` on the artifact → `7460aef2…8890` = ask + round-1 pin + coverage cell (byte-identical to round-1-reviewed bytes).
2. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md → `61f5bfc5…0462` (unchanged vs round-1 pin), `daaa29b8…cfca` (changed — the F-1 edit), `ee386cfd…0737` (changed — regeneration); all three pinned in this dossier's SHA256SUMS.
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.pascard; echo "EXIT: $?"` from `/Users/angerman/Projects/zw3rk/cabol` → exit 0, three-line diagnostic (class 6).
4. `git log --format=… -5 -- <unit dir>` → revise commit `811403f23` (2026-09-26) over authoring `908fdbacc`; `git show c7aa7641c:…/LIMITATIONS.md | shasum -a 256` → `814214a5…07ab` = round-1 as-reviewed pin; `git diff c7aa7641c..811403f23 -- <unit dir>` → the F-1 clause change verified verbatim, no `.pascard` change.
5. `grep -n "3d62bf\|merchantPkh\|MERCHANT_PKH" <pinned donation.hl>` → hash literal at source :15, `merchantPkh` at :16, use at :60; `shasum -a 256 <pinned donation.hl>` → `51c0f129…5f0c` = header/SOURCE.md pin.
6. `grep -n "preserved in the header prose" LIMITATIONS.md` → no match (exit 1): the false clause is gone.
7. Full reads: revised artifact (95 lines), revised LIMITATIONS.md, VERIFICATION.md, SOURCE.md, the round-1 dossier (REVIEW.md + SHA256SUMS); rubric verdict rules re-read (`REVIEW-RUBRIC.md:44-53`).
8. Authority spot-checks: `grep -n "ValuePaidToAtLeast" sections/pascard.md` → :163, :298 (verbatim attestation); `grep -n "PAS-17" sections/pascard.md` → :427 shell pinning; style-guide hash `4f06c16d…c979` and rubric hash `cf881b7a…cc45` recomputed = round-1 pins (authorities unchanged).
9. Ledger reads (read-only, no writes): coverage.jsonl CU-205 pascard cell (sha256/parse_exit/parse_state/diagnostic/review/revision fields — all consistent with this re-review's inputs); review-log.jsonl row `w2-r1-CU-205-donation-pascard` (round-1 integration, reviewer model `moonshot-kimi/k3`).
10. Reviewer-token uniformity: `grep -m1 -n "reviewer:" CU-204-vesting.pascard CU-210-helios-escrow.pascard` → both accepted siblings carry the identical bare `queued` token (wave-uniform; not a defect of this cell).

## What I did NOT check

- No `dune build`, no `make` (forbidden by the ask); the prebuilt `_build/install/default/bin/pascard` ran, so no stale-executable finding. Parse only, as the ask names — no compile/run invocations.
- No corpus code execution (forbidden); the corpus tree was touched read-only (`grep`, `sed`, `shasum`).
- The runtime datum-decode behavior behind round-1 ruling R-2 (1-field record vs source 3-field struct) — below the mechanical evidence available to review (parse gate only); round-1's "unknown, disclosure sanctioned" posture stands and the revise did not touch it.
- The other four language cells of CU-205 are out of scope; the revise diff shows their artifacts/sections also changed, but those changes belong to their own round-2 re-reviews and were audited by me only as context.
- The round-1 non-blocking class-1 trace details (every donation.hl line citation) were not all re-derived this round — byte-identity of the artifact plus the unchanged, hash-verified source carries them; I re-derived everything the revise touched or the F-1 closure depends on.
- Git writes: none anywhere; filesystem writes only inside this dossier directory (REVIEW.md, SHA256SUMS).
