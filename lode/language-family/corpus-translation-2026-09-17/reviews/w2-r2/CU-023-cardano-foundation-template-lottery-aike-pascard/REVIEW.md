# RE-REVIEW (round 2, final) — CU-023-cardano-foundation-template-lottery-aike x pascard

**VERDICT: ACCEPT** — all three parts of round-1 finding F-1 (the inverted
Timeout2 fence-collapse direction) are applied **exactly as prescribed**, in
both files; the corrected claims were independently re-derived from the source
and are mathematically accurate; the code is untouched (as prescribed); all six
rubric classes pass on the revised artifact. Coverage: **accepted** (parse
clean). a6_confirmed = **true** (every form used is authority-sanctioned
route-register shell 1; the parse gate was reproduced clean and is logged).

- Campaign: corpus-idiomatic-translation-2026-09-17, W2 RE-REVIEW round 2
  (plan L-5: revise round 1 of <=2 — final round for this artifact).
- Reviewer identity: model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi
  provider), fresh context, reasoning max; review provider per the user's
  2026-09-24 third substitution (CLAUDE.md); review date 2026-09-26; campaign
  base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified present:
  `git cat-file -t` → `commit`; `git log -1` → "review(stage0): accept finite
  R4 exit correction", 2026-09-18). Branch not switched; no git writes; no
  dune/make run.
- Round-1 dossier read in full:
  `reviews/w2-r1/CU-023-cardano-foundation-template-lottery-aike-pascard/REVIEW.md`
  (VERDICT REVISE, one blocking class-1 finding F-1; its SHA256SUMS pin the
  as-then-reviewed artifact `5026c09f…`).
- Revised artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.pascard`,
  sha256 `f5114e93ededf19a9acee289defd85ca62f2dea05b50a4d7637bba273a1efcbf` —
  **verified with `shasum -a 256`, matches the ask** and differs from the r1
  pin `5026c09f…` exactly as expected for the F-1 header wording correction.
- Source of record: `…/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/lottery/onchain/aiken/validators/lottery.ak`
  (150 lines, read IN FULL), sha256
  `06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a` —
  re-verified, matches the r1 pin, the artifact header (:7), and SOURCE.md (:9).
  Corpus never executed (read + hash only).
- Bias control: the translator's self-report is not in the repo and was not
  requested or reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md treated
  as controller-assembled claims; every testable claim independently audited;
  none credited as proof.

---

## 1. Round-1 correction verification (F-1, three prescribed edits)

F-1 (r1 §1): the Timeout2 fence collapse (`valid_after(end_reveal+delta)` →
`StartsAfter(Datum.end_reveal)`) had its deviation direction recorded
**inverted** — "fail-closed" where the truth is fail-open — in the artifact
header and LIMITATIONS.md, plus a wrong derived net-relation line. The r1
dossier prescribed exact replacement wording. Verification against the revised
files:

**Correction 1 — artifact header comment.** Prescribed: replace "which closes
the source's grace window (fail-closed)" with wording to the effect of "which
drops the source's grace window: the artifact accepts player1-signed Timeout2
claims inside (end_reveal, end_reveal+delta] that the source rejects —
fail-open on the fence dimension".

Revised `.pascard:25-30`: "Timeout2 keeps player1's signature with the same
fence collapsed from end_reveal+delta (the +delta arithmetic is inexpressible),
which drops the source's grace window: the artifact accepts player1-signed
Timeout2 claims inside (end_reveal, end_reveal+delta] that the source rejects,
fail-open on the fence dimension." — **APPLIED EXACTLY** (the prescribed
wording, near-verbatim).

**Correction 2 — LIMITATIONS.md pascard fence entry.** Prescribed: replace the
"rejects source-valid Timeout2 claims inside the grace window — fail-closed"
sentence with the fail-open statement plus the F-implication argument.

Revised `LIMITATIONS.md:76`: "Timeout2 fence valid_after(end_reveal + delta)
collapsed to StartsAfter(Datum.end_reveal): + arithmetic inexpressible
(PAS-15(11)); the artifact accepts player1-signed Timeout2 claims inside the
source's grace window (end_reveal, end_reveal+delta] that the source rejects —
fail-open; no source-valid Timeout2 claim is rejected by the collapsed fence,
since F > end_reveal+delta implies F > end_reveal (delta > 0 per
lottery.ak:28-31); delta declared but unreferenced" — **APPLIED EXACTLY**.

**Correction 3 — LIMITATIONS.md pascard net-relation line.** Prescribed:
Timeout2 → "strictly weaker than source (collapsed fence admits grace-window
claims; n1!=\"\"/n2==\"\" sentinels, state-continuation and burn unchecked;
signer guard exact)" plus one added sentence recording the front-running
interaction.

Revised `LIMITATIONS.md:79`: "…Timeout2 strictly weaker than source (collapsed
fence admits grace-window claims; n1!=\"\"/n2==\"\" sentinels,
state-continuation and burn unchecked; signer guard exact). With the n1!=\"\"
sentinel dropped, artifact Timeout2 also lets player1 claim after end_reveal
without ever having revealed, front-running player2's Timeout1 window —
compounding, not changing, the strictly-weaker direction" — **APPLIED
EXACTLY**, including the added interaction sentence.

**Independent re-derivation of the corrected substance** (not credited to the
records): source Timeout2 (`lottery.ak:110-119`) requires
`valid_after(validity_range, end_reveal + delta)` (:111) — strict per the
PAS-16 pin (sections/pascard.md:404-411), i.e. `F > end_reveal+delta`; the
artifact (`.pascard:65`) requires `StartsAfter(Datum.end_reveal)`, i.e.
`F > end_reveal`. The source's own comments define delta as a positive grace
period (`lottery.ak:28-31`: "once end_reveal+delta passes, P1 can claim by
Timeout2"). For delta > 0, `F > end_reveal+delta` ⇒ `F > end_reveal`: the
artifact fence rejects no source-valid Timeout2 and admits player1-signed
claims in (end_reveal, end_reveal+delta] that the source rejects — the
corrected wording is accurate, and the interval notation is exact (both fences
strict, so the difference set is `end_reveal < F <= end_reveal+delta`). The
added front-running sentence is also accurate: with `n1!=""` (`lottery.ak:111`)
dropped, artifact Timeout2 needs only fence+player1-signature, so when P1 never
revealed both artifact Timeout1 (P2) and artifact Timeout2 (P1) are open after
end_reveal — a race the source forecloses on the Timeout2 side. Direction
unchanged (strictly weaker), compounding confirmed.

**Scope check — nothing else touched in the artifact.** The r1 dossier
prescribed "no code change". Comparing the revised artifact against r1's
line-cited description: the header comment grew by 3 lines (:1-35 → :1-38) and
every code element matches r1's citations modulo the +3 shift — record
(r1 :39-44 → :42-47, same four fields), enum (r1 :45 → :48, same five ctors in
source order), case (r1 :47-71 → :50-74), per-branch guards (Reveal1
SignedBy(player1); Reveal2 SignedBy(player2); Timeout1 StartsAfter+SignedBy(player2);
Timeout2 StartsAfter+SignedBy(player1); Settle both signatures) — all identical.
The only artifact change is the prescribed header wording. LIMITATIONS.md :85
honestly records the revision itself: "Artifact sha256: f5114e93… (post-revision,
W2 round-1 F-1 header wording correction, re-hashed …; pre-revision 5026c09f…
as reviewed)" — my own hashes confirm both values. The r1 optional observation
O-3 (name `lottery_creator`) was folded into LIMITATIONS :81 ("the source's
minting arm lives in the separate lottery_creator.ak (referenced at
lottery.ak:12)…") — verified against lottery.ak:12 ("see lottery_creator").

## 2. Fidelity (blocking) — PASS

With F-1 corrected, the full element trace from r1 (which I re-verified against
the source read in full) now stands with accurate directions everywhere:

- Datum record keeps the four typed-expressible fields (player1, player2,
  end_reveal, delta — source positions 0,1,6,7 of `lottery.ak:18-32`); ByteArray
  omission recorded at LIMITATIONS :73 with the non-prefix positional risk
  flagged. Verified: `delta` is declared (.pascard:46) but read by no guard —
  the "declared but unreferenced" claim (:76) is true.
- Redeemer enum keeps all five constructors in source order
  (`lottery.ak:34-40` → .pascard:48) — PAS-18 complied, no dropped/reordered
  ctor, exhaustive case (:50-74).
- Reveal1/Reveal2 (source :81-84, :89-92): signer-only; hash/sentinel/state
  drops recorded fail-open, weaker — direction accurate (LIMITATIONS :70-72).
- Timeout1 (source :96-105): strict fence + player2 signature kept per PAS-16;
  sentinel/state/burn drops recorded weaker with expressible guards exact —
  accurate (LIMITATIONS :79).
- Timeout2 (source :110-119): corrected fail-open recording — accurate (§1).
- Settle (source :124-143): both-signatures tightening with sentinel/state/burn
  weaker, net "neither weaker nor stronger" (LIMITATIONS :77-79) — accurate:
  both-signers ⊇ winner-signer on the signature dimension.
- Burn checks (`lottery.ak:100-105, 114-119, 137-142`), `script_utxo_consumed`
  (:71-76), sentinels (:82, :90, :97, :111, :125), preamble (:52-54),
  `else(_) fail` (:147-149), validator params (:42 — `_game_index` verified
  unused: appears only at :42) — all recorded with exact citations, no
  substitute guessed. No branch inverted; no policy-bearing literal altered;
  purpose never swapped (A9).

No fidelity findings.

## 3. Surface legality (blocking) — PASS (by sanction)

Authorities re-verified byte-identical to the r1 pins (SHA256SUMS): locked
fixture `3a8ae2ce…`, `sections/pascard.md` `4f06c16d…`, rubric `cf881b7a…`,
Phase 8 authority `454ed2ab…`. FC05 vault.pascard and FC06 port.pascard read in
full. Judged by sanction, not route acceptance:

- **Shell**: `program CardanoFoundationTemplateLottery;` / `params Context` /
  record + enum declarations / `begin … end.` with no era clause and no purpose
  clause — exactly **PAS-17 shell 1** (sections/pascard.md:435-441). Purpose in
  the header (:9) as required.
- **Record/enum**: PAS-04 forms (FC05:7-13, FC06:8-14); evidenced field types
  only (`PaymentKeyHash`, `Integer`).
- **Dispatch**: `case Context.Redeemer of` with bare labels; non-final branches
  close `end;`, final branch bare `end`, case bare `end`, program `end.` —
  punctuation exact against FC05:15-27. Exhaustive over the five declared
  ctors (PAS-06/PAS-18).
- **Guards**: one-condition `require … ;` lines, final bare `accept` (PAS-07;
  FC05:17-20); `Context.Tx.SignedBy(Datum.…)` (PAS-08; FC06:19,24);
  `Context.Validity.StartsAfter(Datum.end_reveal)` (PAS-10 strict; FC06:23;
  PAS-16-pinned spelling for vodka `valid_after`).
- **Foreign-token scan** of the live code lines (:40-75):
  `sed -n '40,75p' <artifact> | grep -n '==\|&&\|||\|//\|#\|{\|}\|::'` → no
  hits (exit 1). Source spellings (`blake2b_256`, `end_reveal+delta`) appear
  only inside the `(** … *)` header as documentation. No pseudo-imports, no
  embedded UPLC, no cross-language forms (A7). No invented syntax.

No legality findings.

## 4. Idiomaticity (quality) — PASS, no findings

Canonical FC05/FC06 idiom: shell-1 arrangement, exhaustive FC05-shaped case,
FC06-shaped strict fence preceding the signer guard on Timeout1/Timeout2
(mirrors FC06 Refund :23-24). PascalCase program derived from the unit slug,
PascalCase types, source-derived field/constructor naming per PAS-14 and the
CU-005 precedent. The revised header wording lengthens the comment by three
lines without disturbing layout or naming. Nothing non-idiomatic-but-legal to
cite.

## 5. Honesty (blocking) — PASS

- The three corrected direction claims are now true (independently re-derived,
  §1). The r1 error was analytical wording; the correction is complete and the
  revision is itself honestly disclosed (LIMITATIONS :85, pre/post hashes —
  both values confirmed by my own `shasum -a 256`).
- Spot-audited claims: "delta declared but unreferenced" — true (grep: delta at
  :46 declaration and header-comment mentions only); "_game_index is unused in
  the source" — true (grep: lottery.ak:42 only); "lottery_creator referenced at
  lottery.ak:12" — true (grep); "the sole evidenced redeemer hash predicate on
  this surface is Sha256" — per PAS-13/FC06:18; "no hash/mint substitute was
  written rather than guessed" — true of the artifact text.
- VERIFICATION.md regenerated 2026-09-26 (:3); its pascard row (:39-42: exit 0,
  parsed-clean, `name: CardanoFoundationTemplateLottery | params: [Context] |
  body: [case]`) reproduces **byte-identically** under my own run (§7). No fake
  data.

## 6. License/provenance (blocking) — PASS

- Header A1 fields all present (:2-13) and verified against reality: unit-id;
  corpus-row CC-0023 (catalogue row confirmed:
  `catalogue/tables/contract_catalogue.jsonl:23`, "Cardano Foundation template —
  Lottery (Aiken)", purpose "Spending + minting" — mint side in
  `lottery_creator.ak`, correctly outside this unit's source path and now named
  at LIMITATIONS :81); source-repo; source-commit; source-path (matches the
  verified local file); source-sha256 `06d9d366…` (re-verified); license MIT
  (repo `LICENSE`: "MIT License / Copyright (c) 2025 Cardano Foundation" —
  permissive, A8); purpose spending (source spend validator + `else(_) fail`);
  base-commit (exists, verified); lane `w2-cu-0023-pascard` (PAS-21(2)
  unit-based convention); `reviewer: queued` (PAS-21(1) — correct for this
  round; the lane did not self-fill).
- SOURCE.md pascard entry (:43-45) checks out (artifact path, spending
  purpose, provenance verified — hashes independently re-verified here).
- r1 observation O-1 stands (non-blocking, controller): header `date:
  2026-09-24` (:11) is the wave's work-order-pinned value while the
  controller-assembled docs carry 2026-09-26; not an artifact defect.

## 7. Parse evidence (blocking) — PASS; A6 CONFIRMED

Reproduced by me from `/Users/angerman/Projects/zw3rk/cabol` with the ask's
named command:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-023-cardano-foundation-template-lottery-aike/CU-023-cardano-foundation-template-lottery-aike.pascard
name: CardanoFoundationTemplateLottery
params: [Context]
body: [case]
EXIT=0
```

Byte-identical to VERIFICATION.md :39-42. The prebuilt installed binary was
present; no build was run (per the ask). **A6 determination: a6_confirmed =
true** — every locked-surface form the artifact uses is authority-sanctioned
(route-register shell 1; §3), and the parse run succeeded and is logged. The
artifact is parsed-clean; its A3 sanction rests on the register mapping in §3,
not on route behavior.

---

## Checks run (all during this re-review, from /Users/angerman/Projects/zw3rk/cabol unless stated)

1. `shasum -a 256 <artifact>` → `f5114e93…` — matches the ask; differs from the
   r1 pin `5026c09f…` as expected for the prescribed wording correction. PASS.
2. `shasum -a 256 …/lottery.ak` (corpus root, read-only) → `06d9d366…` —
   matches r1 pin/header/SOURCE.md. PASS.
3. `_build/install/default/bin/pascard parse <artifact>` (the ask's named
   gate) → exit 0, diagnostic `name: CardanoFoundationTemplateLottery |
   params: [Context] | body: [case]` — byte-identical to VERIFICATION.md. PASS.
4. `shasum -a 256` on the four authorities (locked fixture, sections/pascard.md,
   REVIEW-RUBRIC.md, PHASE8-DESIGN-ACTIONS.html) → all byte-identical to the r1
   SHA256SUMS pins. PASS.
5. `git cat-file -t 2c2700dcc…` → `commit`; `git log -1 --format` → base commit
   identified (2026-09-18). PASS.
6. Foreign-token scan: `sed -n '40,75p' <artifact> | grep -n '==\|&&\|||\|//\|#\|{\|}\|::'`
   → no hits (exit 1). PASS.
7. Greps on the read-only corpus source: `_game_index` → lottery.ak:42 only
   (unused-claim true); `lottery_creator` → lottery.ak:12 (LIMITATIONS :81
   claim true). PASS.
8. Catalogue row: `sed -n '23p' catalogue/tables/contract_catalogue.jsonl` →
   CC-0023, "Cardano Foundation template — Lottery (Aiken)", "Spending +
   minting". `head -3 …/LICENSE` → MIT, Cardano Foundation 2025. PASS.
9. Full reads: lottery.ak (150 lines), the r1 REVIEW.md + SHA256SUMS, the
   revised artifact, SOURCE.md, LIMITATIONS.md (all sections; pascard audited
   against reality), VERIFICATION.md, REVIEW-RUBRIC.md, the locked fixture,
   FC05 vault.pascard, FC06 port.pascard; targeted reads of sections/pascard.md
   (PAS-16 :396-425, PAS-17 :427-460, PAS-18 :462-481, PAS-19 :483-502,
   PAS-21 :517-535).

## What I did NOT check

- The other four language artifacts of this unit (out of scope — one-artifact
  re-review); their LIMITATIONS/VERIFICATION sections were not audited.
- Campaign ledger files (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — untouched per the hard laws.
- The Phase 8 authority HTML was hash-pinned but not re-read end-to-end (r1
  grounded O-2's positional-decode concern in it; that observation is
  unchanged and remains a controller/route integration item).
- No `dune build`/`make` run (forbidden); the parse gate used the prebuilt
  installed binary, which was present and ran.
- Corpus code never executed; corpus tree never written; the artifact never
  modified.
- The translator's self-report: not in the repo; not requested; not
  reconstructed.

## Observations carried forward (non-blocking, dispositions unchanged)

- **O-1** (controller, integration): header date 2026-09-24 vs docs 2026-09-26
  — wave-pinned value; not an artifact defect.
- **O-2** (controller/route): retained datum fields at source positions
  0,1,6,7 — not a positional prefix; positional decode would misbind
  end_reveal/delta. Recorded at LIMITATIONS :73/:85; flagged for the
  integration gate when the route lands.
- **O-4**: `delta` declared (:46) but referenced by no guard — honest residue
  of the fence collapse, disclosed at LIMITATIONS :76. Harmless.

## Round-2 disposition

All round-1 corrections applied exactly; six classes pass. **ACCEPT**;
coverage to be recorded **accepted** (parsed-clean). This is the final round
under L-5; no further rounds.
