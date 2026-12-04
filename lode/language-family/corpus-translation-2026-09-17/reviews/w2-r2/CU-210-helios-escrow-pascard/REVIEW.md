# RE-REVIEW round 2 — CU-210-helios-escrow x pascard

**VERDICT: ACCEPT** — coverage **accepted** (parse clean). All three round-1
F-1 corrections verified applied exactly, the O-1 phrase tightening applied,
zero code changes against the round-1 pinned bytes, parse gate reproduced
clean (exit 0), all six rubric classes pass on the revised artifact.

- Campaign: corpus-idiomatic-translation-2026-09-17, **W2 RE-REVIEW round 2**
  (campaign plan L-5: revise round 1 of <=2; this is the final round).
- Reviewer identity: model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi
  provider), fresh context, reasoning max — review provider per the user's
  2026-09-24 third substitution (CLAUDE.md). Review date **2026-09-26**.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Repo HEAD
  at review time: `811403f23` (W2 revise round 1 commit, 2026-09-26 18:09:58
  +0900); branch `integration/corpus-idiomatic-translation-20260917`, not
  switched; the unit directory is clean at HEAD (git status --porcelain empty).
- Revised artifact:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.pascard`,
  sha256 `77ea01c759e2adfeee11d5bed8abcdb151626ce187f8b48b44986f9d4ba9eca9` —
  **verified with `shasum -a 256`, matches the ask exactly**.
- Round-1 dossier: `reviews/w2-r1/CU-210-helios-escrow-pascard/REVIEW.md`
  (REVISE, one blocking class-1 finding F-1 + two nits O-1/O-2), read IN FULL;
  its SHA256SUMS pin `8fb6e023da518fef1f6f19fd711435123408c8214906f37da18d8fa75d782ecc`
  for the as-then-reviewed artifact bytes was independently recovered:
  `git show 908fdbacc:<artifact> | shasum -a 256` → `8fb6e023…` — **the pin
  matches**, so the diff below is against exactly the bytes round 1 reviewed.

---

## 1. Round-1 correction verification (procedure step 1)

### Diff against the round-1 pinned bytes — documentation only, zero code change

`diff` of the pinned round-1 artifact (git `908fdbacc`, sha `8fb6e023…`)
against the revised artifact (sha `77ea01c7…`) yields **exactly two hunks,
both inside the `(** … *)` header comment block; the entire code body
(program/params/purpose/const/types/case, revised :85-117) is byte-identical**:

- Hunk A (round-1 :26 → revised :26-29): F-1 correction 2 (header mapping
  sentence) — see below.
- Hunk B (round-1 :60-61 → revised :63-66): O-1 phrase tightening — see §3.

### F-1 correction 1 — LIMITATIONS.md pascard entry: APPLIED EXACTLY

LIMITATIONS.md :81 now carries the prescribed entry verbatim:

> "Validity lower-bound mapping corner (PAS-16 surface semantics; Phase 8
> ValidityStart): the source reads the raw finite lower-bound value via
> `tx.time_range.start` (:70; `__helios__timerange__start` discards the
> open/closed flag — pinned compiler makeRawFuncs.js:10906-10911), while
> `Context.Validity.StartsAtOrAfter/StartsAfter` compare against the
> effective lower bound F (closed b → b; open b → b+1 ms). Exact on the
> closed-bound class the repo's own off-chain emits (validFromSlot,
> tests/helios/escrow.test.ts:256-257). On the open-bound class both kept
> fences are one tick fail-open at the boundary: Cancel admits open
> b == cancelWindowStart − 1 …; Complete admits open b == releaseDate where
> the source's strict `now > datum.releaseDate` (:120) rejects — a weaker
> instance beyond the enumerated payout/fee leg losses. Both sides reject
> infinite/malformed lower bounds, so no fail-closed corner. Cf. this unit's
> cabol/cardalog LIMITATIONS entries."

This is the exact form the round-1 dossier prescribed (its §1c correction 1);
the cabol/cardalog cross-reference it names is real (LIMITATIONS.md :29, :48
— read this session).

### F-1 correction 2 — artifact header mapping sentence: APPLIED EXACTLY

Revised artifact :25-28:

> "now is tx.time_range.start (source :70), this surface's validity
> lower bound — exact on closed bounds; one tick fail-open at the
> fence boundary on the open-bound class (raw b vs effective b+1 ms;
> recorded in LIMITATIONS)."

The prescribed amendment ("— exact on closed bounds; one tick fail-open at
the fence boundary on the open-bound class (raw b vs effective b+1 ms;
recorded in LIMITATIONS)") is appended verbatim to the original sentence.

### F-1 correction 3 — lane-uncertainty build-pin sentence: REPLACED

LIMITATIONS.md :84 (pascard lane uncertainties) now reads: "…that pin
grounding was verified accurate in review, and the one-millisecond
sensitivity at the kept fences is the pin-independent raw-vs-effective
lower-bound corner recorded in the dedicated entry above, not a build-pin
effect." The round-1-misattributing sentence (one-millisecond sensitivity
ascribed to a possibly different Helios build pin) is gone — replaced by the
corrected pin-independent attribution, exactly as prescribed.

### O-1 (nit) — header phrase tightening: APPLIED

Revised artifact :63-66: "The datum record keeps the source field order and
the camelCase style, the exact identifiers dropping the source's Pkh suffix
(beneficiaryPkh -> beneficiary, benefactorPkh -> benefactor; CU-208 lockUntil
precedent), for positions 0-6; …" — the loose phrase round 1 flagged is now
precise. Nit resolved.

### O-2 (nit) — unchanged, standing

Header `date: 2026-09-24` (:11) vs SOURCE.md "Translation date: 2026-09-26"
(:12) — SOURCE.md is byte-identical to the round-1 pin (`08ca3655…` — hash
verified this session), so the nit stands unchanged. Wave-uniform,
non-blocking, controller may normalize at integration (round-1 §5).

**No round-1 correction is missing, and none is applied
differently-but-equivalently** — all three F-1 corrections are the prescribed
text verbatim. REVISE/REJECT on correction grounds is not engaged.

## 2. Six-class re-score on the revised artifact

### Class 1 — fidelity (blocking): PASS

The sole round-1 blocking finding (F-1) is corrected (§1). The code body is
byte-identical to the bytes whose full element-by-element trace round 1
verified accurate (its §1a/§1b: all source line citations checked, net
acceptance relations re-derived and found accurate, constructor order ABI
preserved, treasury const byte-identical to source `TREASURY_PKH`). Nothing
the revise touched alters any policy-bearing operator; the header amendments
only disclose. No new fidelity finding.

### Class 2 — surface legality (blocking): PASS

Code unchanged from the round-1-verified bytes; round 1's register check (its
§2: PAS-17 shell 2, PAS-04/06/07/08/10/14 forms with FC01/FC02/FC05/FC06
exemplars, no unsanctioned construct) therefore carries verbatim. I
independently re-read the revised artifact in full and re-ran the mechanical
foreign-token scan over the 35 live (non-comment) lines of the revised file:
**zero hits** for `--`, `#`, `{`, `}`, `->`, `==`, `!=`, `&&`, `||`, `::`,
`reject`, `if `, `else`, `for `, `while`, `txInfo`, `ctx.`, `0x` — no
cross-language leakage introduced by the revise (the `->` in header :65 is
inside the comment block; parse exit 0 confirms the comment block is intact).
Style authorities re-hashed this session and unchanged since round 1:
sections/pascard.md `4f06c16d…`, locked fixture
`test/family/locked_fc01/family_vesting_claim.pascard` `3a8ae2ce…`, Phase 8
authority `454ed2ab…`.

### Class 3 — idiomaticity (quality): PASS

Unchanged code, unchanged register discipline; the O-1 header phrase was
tightened (§1). No new nit.

### Class 4 — honesty (blocking): PASS

The corrections are applied exactly as prescribed and are fully visible in
the artifact header and LIMITATIONS.md — no concealment, no fabricated
evidence. VERIFICATION.md was honestly regenerated (pascard section :37-42:
exit 0, `name: HeliosEscrow | params: [Context] | body: [case]`) and I
reproduced it byte-for-byte (§3). Companion hashes: SOURCE.md unchanged from
the round-1 pin; LIMITATIONS.md changed exactly where the corrections land;
corpus source of record re-hashed this session → `446be0e8…` — still matches
the header (:7) and SOURCE.md. Round 1's full honesty audit (all 14 source
line-citation ranges verified, constants recomputed, net relations
re-derived) stands on the unchanged code and unchanged citations.

### Class 5 — license/provenance (blocking): PASS

The A1 header block (:1-13) is byte-unchanged by the revise (the diff shows
no hunk there): unit-id, corpus-row, source-repo/commit/path/sha256, license
BSD-3-Clause, purpose spending, base-commit, date, lane, reviewer field
(`queued (a senior review is pending; you never self-accept)` — correct for
an artifact whose round-2 review is what you are reading; PAS-21(1)). Source
sha re-verified against the corpus tree this session. O-2 stands as a
wave-uniform nit.

### Class 6 — parse evidence (blocking): PASS; A6 CONFIRMED

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:
`_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.pascard`
→ **exit 0**, three lines: `name: HeliosEscrow` / `params: [Context]` /
`body: [case]` — byte-identical to VERIFICATION.md (:39-42, regenerated
2026-09-26) and the first diagnostic line is exactly the `name: HeliosEscrow`
the ask names. **a6_confirmed = true**: every form is authority-sanctioned
(class 2) and there is no parse failure to caveat — verdict-law coverage is
plain **accepted** (not accepted-pending-route).

## 3. Verdict (final round, plan L-5)

**ACCEPT** — coverage **accepted**. Every round-1 correction verified applied
exactly against the round-1 pinned bytes; the six classes pass on the revised
artifact; parse reproduced clean; nothing dishonest or missing. This closes
the artifact's review history: W2 round 1 REVISE (F-1) → revise round 1
(811403f23) → W2 round 2 ACCEPT.

## Findings

- None blocking. Standing nit (non-blocking, carried from round 1): **O-2** —
  header `date: 2026-09-24` (:11) vs SOURCE.md "Translation date: 2026-09-26"
  (:12); wave-uniform lane-authoring vs assembly-date convention; controller
  may normalize at the integration gate.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <revised artifact>` → `77ea01c759e2adfeee11d5bed8abcdb151626ce187f8b48b44986f9d4ba9eca9` — matches the ask.
2. `git show 908fdbacc:<artifact> | shasum -a 256` → `8fb6e023da518fef1f6f19fd711435123408c8214906f37da18d8fa75d782ecc` — matches the round-1 SHA256SUMS pin; `diff` against the revised artifact → exactly two header-comment hunks (F-1 corr. 2; O-1 tightening), zero code-body changes.
3. `_build/install/default/bin/pascard parse <revised artifact>` → **exit 0**; output `name: HeliosEscrow` / `params: [Context]` / `body: [case]` — byte-identical to VERIFICATION.md; no build run (forbidden); pre-existing binary only.
4. Read IN FULL: round-1 REVIEW.md (440 lines) and SHA256SUMS; the revised artifact (117 lines); LIMITATIONS.md (incl. new pascard entry :81 and replaced uncertainty sentence :84); VERIFICATION.md (regenerated 2026-09-26).
5. `shasum -a 256` of companions and authorities: SOURCE.md `08ca3655…` (= round-1 pin, unchanged); LIMITATIONS.md `4fd07d66…` (changed — corrections 1+3); VERIFICATION.md `07492e76…` (changed — regenerated); corpus `EscrowContract.hl` `446be0e8…` (unchanged, matches header :7); locked fixture `3a8ae2ce…`; sections/pascard.md `4f06c16d…`; REVIEW-RUBRIC.md `cf881b7a…`; PHASE8-DESIGN-ACTIONS.html `454ed2ab…` — all authorities unchanged since round 1.
6. `git status --porcelain -- <unit dir>` → empty (unit clean at HEAD `811403f23`); `git log --format='%h %ci %s' -3 -- <artifact>` → `811403f23` (W2 revise round 1) over `908fdbacc` (W2 authoring); branch not switched.
7. Mechanical foreign-token scan (python) over the revised artifact's 35 live lines → NONE (class-2 re-confirmation on the revised bytes).

## What I did NOT check

- No build/compile/make/dune of any kind (forbidden); only the pre-existing
  `_build/install/default/bin/pascard` binary was executed. No other language
  route was run; this review covers the pascard cell only.
- Corpus code never executed (law); the corpus tree was read and hashed only.
- The translator's self-report: not available, not requested, not
  reconstructed (bias control). The round-1 full source trace (element table,
  net-relation re-derivation, pinned-compiler grounding) was relied on as the
  predecessor's verified record for the **unchanged** code body, and
  spot-confirmed by my own full read of the revised artifact and companions;
  I did not re-derive every source line citation independently this round.
- Campaign ledgers were never touched; my only writes are this REVIEW.md and
  the sibling SHA256SUMS in this dossier directory.
