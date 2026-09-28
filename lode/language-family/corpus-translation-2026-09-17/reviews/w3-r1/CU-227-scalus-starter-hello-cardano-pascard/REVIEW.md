# Senior review — CU-227-scalus-starter-hello-cardano x pascard (W3 round 1)

**Verdict: ACCEPT** (plain accept — route parses the artifact clean; not accepted-pending-route)
**a6_confirmed: true** (every form authority-sanctioned; no parse failure exists to reproduce)

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max.
  Review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted
  (fallback law: CLAUDE.md "Fourth review-provider substitution"; DEF-REMEDIATION-PACKET §2).
- Date: 2026-09-27 (review executed 2026-09-28 session). Campaign base commit
  2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Campaign plan T-21, W3 review round 1.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.pascard`
  — sha256 `29f24702aa242362ce4e0808106f26d42d8d643e2482242b2281cce148ca2a49`, verified by me (SHA256SUMS).
- Source of record: `repositories/scalus3/scalus-starter/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala`
  — read in full (124 lines), sha256 `73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a`, verified by me.

## What the artifact is

A 71-line pascard artifact: shell-2 canonical minting shell (`program ScalusStarterHelloCardano;`
/ `params Context` / `purpose minting` / typed `const admin: PaymentKeyHash = "<56 zeros>"` /
`begin require Context.Tx.MintsExactlyOne(); require Context.Tx.SignedBy(admin); accept end.`)
with a 60-line provenance header recording the four source rules, the dropped legs, the
placeholder posture, and the net acceptance relation.

## Six rubric classes

### 1. Fidelity — PASS

Every policy-bearing element of `MintingPolicy.scala` is traced or recorded:

| Source element | Source lines | Artifact / record |
|---|---|---|
| MintingConfig(adminPubKeyHash, tokenName) script params | :24-28, :120-121 | admin → typed 56-zero placeholder const (`.pascard:66`), disclosed as instantiation placeholder per PAS-21(3), LIMITATIONS.md:25; tokenName → dropped, LIMITATIONS.md:22 |
| mintDeadline = 1893456000000 (2030-01-01T00:00:00Z) | :44-50 | literal recorded in header `.pascard:10,27`; guard dropped with the no-upper-bound-view reason, LIMITATIONS.md:23 |
| exactly-one mint entry under own policy (Cons/Nil match, "Multiple tokens found") | :81-94 | `require Context.Tx.MintsExactlyOne();` `.pascard:68`, with the quantity-+1 pinning liveness loss disclosed LIMITATIONS.md:26 |
| tokName == tokenName | :87 | dropped, PAS-11/PAS-15(11)/PAS-15(10), LIMITATIONS.md:22 |
| amount > 0 mint-only deadline gate + finiteOrFail | :88-92 | inexpressible (no amount inspection, no if/then PAS-15(5), no upper-bound view), LIMITATIONS.md:23-24 |
| tx.isSignedBy(adminPubKeyHash) | :97 | `require Context.Tx.SignedBy(admin);` `.pascard:69` |
| unused redeemer | :108, :114-119 | no redeemer declaration emitted, header `.pascard:34-37` records acceptance identical for every redeemer |
| error strings | :87, :91-92, :94, :97 | dropped, PAS-07 no reject channel, LIMITATIONS.md:28 |

The PAS-19 net-acceptance-relation sentence is present in both header (`.pascard:41-48`,
"neither weaker nor stronger") and LIMITATIONS.md:26-27, and it is accurate: I independently
confirmed both directions — weaker corners (post-deadline / unbounded-bound / wrong-name mints
pass; the deadline and name legs are gone) and stronger corners (MintsExactlyOne pins quantity
to exactly +1, so source-valid burns and multi-quantity mints are rejected — verified in the
lowering, see check 5 below). Purpose preserved: source is a minting policy
(`DataParameterizedValidator`, `override inline def mint`, :42, :114) → `purpose minting`
(`.pascard:65`), matching FC04:3 and the W3-selection description ("minting policy",
`waves/W3-selection.md:79`).

### 2. Surface legality — PASS

Every form is sanctioned; no invented syntax; no cross-language leakage (whole file read):

- `program N;` PascalCase from unit slug — PAS-01/PAS-14.
- `params Context` / `purpose minting` / `const` / `begin … end.` — PAS-17 shell 2 exactly
  (clause order exact, no era clause). CU-019 `.pascard:37-44` is the named shell-2 DO.
- `const admin: PaymentKeyHash = "<56 lowercase hex>";` — PAS-08 route-register DO
  (`FC02:3`, FC01-refund:3) + PAS-21(3) placeholder DO (CU-019 `.pascard:40`); 56 hex chars
  = 28 bytes counted by me, matching Phase 8 FAM-2 ("A literal contains exactly 28 bytes").
  FAM-2's `PaymentKeyHash('…')` constructor spelling is scoped by its own note to FC01
  supplemental constants; the campaign style guide (PAS-08) and every accepted key-const
  artifact (CU-019/CU-051/CU-203) sanction the typed-const form this artifact uses.
- `require Context.Tx.MintsExactlyOne();` — PAS-11 DO, FC04:6 verbatim form; used under the
  canonical minting shell **without** the plutus v3 pragma, which is the sanctioned
  composition (the v3-pragma-plus-mint-forms mix is the known grammar failure; this artifact
  does not carry the pragma).
- `require Context.Tx.SignedBy(admin);` — PAS-08 DO, FC01-claim:8 form.
- Final bare `accept` (no semicolon) then `end.` — PAS-07.
- Provenance header in `(** … *)` — PAS-02 (FC05/FC06 form).

### 3. Idiomaticity — PASS

Reads exactly like the canonical minting idiom: FC04's guard plus FC01-claim's signer guard,
same register throughout (non-parenthesized `require`, one condition per line, guard order
mirroring the source's mint-checks-then-signature order). Lowercase `admin` const, PascalCase
program name, bare lowercase-hex literal — all PAS-14. Near-exact shape match with the accepted
CU-051 pascard (shell 2 minting + MintsExactlyOne + SignedBy(placeholder const)), and the
CU-020/CU-203/CU-137 mint family: no deviation from accepted precedent.

### 4. Honesty — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that I could audit, I
audited; none failed (checks 1-11 below). VERIFICATION.md's pascard record (exit 0,
parsed-clean, first diagnostic `name: ScalusStarterHelloCardano`) reproduces exactly under my
own run. The header's "grep-verified 2026-09-27" no-Ends* claim reproduces under my own grep.
The quantity-pin claim is true in the lowering source. The "W1-candidate" category tag in
SOURCE.md:5 is consistent with, not contradictory to, its "Wave W3" line: W3-selection.md:44,79
records CU-227 as a promoted W1-candidate whose content is the W3 mint rung. "license: unknown"
is accurate — the pinned tree carries no LICENSE file (checked). Two non-blocking observations
(not findings requiring correction):

- **Obs-1 (citation precision):** LIMITATIONS.md:32 cites `residual_sc_fragment.ml:1811-1818`
  for the MintsExactlyOne quantity pinning. The quoted comment ("Our policy: exactly one token
  name, quantity exactly one") is at line 1789 and the `PEq [qty; 1]` check at 1791-1798;
  1811-1818 is the tail of the same lowering (single-entry chain + second-entry reject). The
  claim is substantively true; the window is ~13 lines early. No fidelity or honesty impact.
- **Obs-2:** the pascard section does not spell "fail-closed as shipped until instantiated"
  verbatim (the cabol section does, LIMITATIONS.md:16). The header does state the const is "an
  instantiation placeholder, not a value taken from the source" and records the trust-model
  move; this is the exact disclosure level of the accepted CU-019/CU-051 precedent
  (PAS-21(3) DO), so it is consistent, not deficient.

### 5. License / provenance — PASS

Header block (`.pascard:50-61`) carries all A1 fields: unit-id, corpus-row CC-0227, repo
scalus3/scalus-starter, pin 8b2a87ea971a12155c55b54ef99d6a785b64e420, path, source sha256
(matches my hash), license unknown, purpose minting, base commit 2c2700dc…, date 2026-09-27,
lane `w3-cu-0227-pascard`, reviewer `queued` — correct for a round-1 artifact (no earlier
review round). Lane id matches all seven W3 pascard siblings exactly (w3-cu-0104/0108/0113/
0116/0137/0203/0213-pascard). Unknown license is unblocked by the recorded 2026-09-23 user
decision (W3-selection.md:39,182); no GPL/AGPL claim. SOURCE.md repeats the fields consistently.

### 6. Parse evidence — PASS

VERIFICATION.md records the mechanical gate for pascard: command, exit 0, mechanical state
parsed-clean, first diagnostic `name: ScalusStarterHelloCardano`. I reproduced it (check 3):
identical exit, identical first diagnostic line. Route-register artifact parsing clean is the
expected outcome per the style-guide parse-gate note; A3 was judged by sanction (class 2
above), not by route acceptance, per the rubric caveat.

## Checks run (this session, by me)

1. `shasum -a 256` artifact → `29f24702…ca2a49` — matches ask. PASS
2. `shasum -a 256` corpus source → `73e74ca1…4c80a` — matches ask; file read in full (124 lines). PASS
3. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.pascard`
   (from repo root) → stdout `name: ScalusStarterHelloCardano` / `params: [Context]` /
   `body: [require; require; accept]`, **exit 0** — matches VERIFICATION.md. PASS
4. `grep -rn "Ends" --include="*.pascard" examples/ test/` → 4 hits, all inside `(** … *)`
   provenance comments (CU-013, CU-022, CU-040, CU-227 itself); no `Ends*` code form exists —
   LIMITATIONS.md:23 claim verified. PASS
5. Read `src/backend/residual_sc_fragment.ml:1789-1829` → comment "Our policy: exactly one
   token name, quantity exactly one." (:1789), `quantity_is_one` via `PEq [qty; 1]` (:1791-1798),
   single-entry + null-tail chain (:1802-1814) — MintsExactlyOne pins quantity to exactly +1;
   LIMITATIONS.md:26 claim true (see Obs-1 for the window). PASS
6. `python3 -c … fromtimestamp(1893456000, utc)` → `2030-01-01 00:00:00+00:00` — header's
   deadline decoding of 1893456000000 ms correct vs source comment :44. PASS
7. Read `waves/W3-selection.md` (:34-79, :105, :182) → CU-227 is a W3 row, promoted
   W1-candidate, minting policy, unknown license user-authorized 2026-09-23. PASS
8. Catalogue `contract_catalogue.csv:228` → CC-0227 row matches repo/contract/category. PASS
9. `ls` the pinned scalus-starter tree → no LICENSE file; "license: unknown" accurate. PASS
10. `printf %s "<const literal>" | wc -c` → 56 (28 bytes), FAM-2 conformant. PASS
11. Lane-id survey: `grep -h "^    lane:" …/[CU-*]/[A-Z]*.pascard` → `w3-cu-0227-pascard`
    matches all W3 siblings' `w3-cu-<slug>-pascard` convention. PASS
12. Read precedents FC04 `port.pascard` (canonical mint shell), locked fixture
    `family_vesting_claim.pascard`, and accepted artifacts CU-019/CU-020/CU-048/CU-051/CU-137/
    CU-201/CU-203 pascard bodies — shape and disclosure precedents confirmed. PASS
13. Read Phase 8 authority excerpts (FAM-2 table + PasCard actions section, lines 175-215,
    641+) — no sanction conflict for any form used. PASS

## What I did NOT check

- The controller's process claims I cannot audit from here: "(120/120 provenance_ok)"
  (SOURCE.md:15) and the wave-gate ledger states — campaign ledgers are outside my write/read
  scope for verdicts; I verified only this unit's two hashes.
- The upstream scalus-starter repository's actual license beyond the corpus snapshot (none in
  the pinned tree; upstream network fetch not performed).
- The full 1338-line Phase 8 HTML — I read the FAM-2/LD-P/PasCard sections relevant to the
  forms used, via targeted excerpts.
- Sibling-language artifacts of this unit (cabol/abas/karda/clog) — out of scope for this ask.
- No dune build/make was run (forbidden); the parse gate used the prebuilt
  `_build/install/default/bin/pascard` as instructed. No corpus code was executed; corpus tree
  only read.
- Semantic route behavior beyond parse (compilation/execution of the artifact) — not part of
  the round-1 gate.
