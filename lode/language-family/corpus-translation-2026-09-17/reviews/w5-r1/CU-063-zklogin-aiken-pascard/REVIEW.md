# VERDICT: ACCEPT — CU-063-zklogin-aiken × pascard (W5 review round 1, campaign plan T-21)

- **a6_confirmed: true** — both limbs hold: every form the artifact uses is
  authority-sanctioned (locked fixture / FC00–FC07 route register / style-guide
  PAS-17 shell 2 / PAS-21(3)), and there is no parse failure to reproduce — the
  gate exits 0 clean and the logged first diagnostic matches my own run. W1–W4
  convention applies (e.g. `reviews/w1-r1/CU-037-…-pascard/REVIEW.md`:
  "both limbs hold … no parse failure to reproduce — the gate exits 0");
  A6's accepted-pending-route mechanism is not engaged because the route
  accepts, so coverage records plain **accepted**.
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
  Date 2026-09-29. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.pascard`
  (sha256 `26ce735cc6db54715a39c82940db57dabce9b32ccf41bd2890ad1d6102d0be58`,
  verified by my own `shasum -a 256` — matches the ask's expected value).
- **Source of record:** `…/repositories/eryxcoop/zklogin-aiken/315893c64eb7/backend/validators/zk_login.ak`
  read IN FULL (126 lines); sha256 `78bc5fb112c130180aa32f2f7d24eb64231896473a4e437ed2ff93cf0166f1d9`
  verified by my own `shasum -a 256` — matches the corpus row.

Zero blocking findings in all six rubric classes; two non-blocking observations
in §3. No revise round is requested.

---

## 1. Fidelity (class 1, blocking) — PASS

Every policy-bearing element of `zk_login.ak` is either traced in the artifact
or recorded in `LIMITATIONS.md` (`## pascard` section). I checked each against
my full read of the source:

| Source element (zk_login.ak) | Disposition | Verified evidence |
|---|---|---|
| `:30` validity fence `validity_range == entirely_before(max_epoch)` | gapped, no guard | LIMITATIONS.md:25 — upper-bound endpoint read has no surface form (only `StartsAfter`/`StartsAtOrAfter` evidenced); accepted precedent identical: CU-008 w2-r1 ACCEPT header (`…-bet-scalus.pascard:88-92`: "only lower-bound validity methods … are evidenced", citing CU-007); moot under the fail-closed guard |
| `:28` + `ephemeral_auth.ak:6-9` ephemeral-signature leg | signer-membership half rendered `require Context.Tx.SignedBy(Datum.ephemeralKeyHash);` (artifact :144) | `ephemeral_auth.ak` read: fn at :6-9, `blake2b_224` at :7, `list.has(tx.extra_signatories, …)` at :8 — the header's cites are exact under per-file numbering; blake2b derivation gapped (LIMITATIONS.md:24; PAS-13 DON'T "blake2b… none evidenced") |
| `:32,:43-84` Groth16 gate + `:48-63` hardcoded vk constants + `:50` nPublic 4 | fail-closed via `require Context.Tx.SignedBy(nobody);` (artifact :145); no vk hex fabricated | PAS-19(b) rung correct (the gate is the sole OIDC-credential authentication — rung (c) fail-open barred); the exact pattern is accepted precedent: CU-037 w1-r2 ACCEPT (`…-upgradable-p.pascard:67,71-73`: same `const nobody` + `require Context.Tx.SignedBy(nobody)` in the Spend branch) and CU-061 w1-r2 ACCEPT (per-branch, `…-multisig.pascard:96,101-110`) |
| `:22-26` take/drop 16 + `to_int_big_endian` | dropped, recorded | LIMITATIONS.md:26 ("moot under the key-hash coarsening") |
| `:15` parameter `zk_login_id: Int` | relocated to datum `zkLoginId` (PAS-21(3) default) | disclosed as instance/trust-model change, artifact header :24-28 + LIMITATIONS.md:27 |
| `:17` unused `_datum: Option<Data>` | datum-shape change disclosed | header :28-32 ("the datum record here is the relocation home, not a rendering of the source datum") |
| `:10-13,:18-19` `ZK<ZkLoginRedeemer>` wrapper, `proofs: List<Proof>` | unrendered, recorded | LIMITATIONS.md:28 (generics PAS-04, list-of-proof PAS-15(9)) |
| `:38-41,:65,:67-72,:73,:76,:75,:77,:43-84` Single/Many, `list.head`, `flat_map`, traces, `!`, `fail`, helper fn | recorded, not translated | LIMITATIONS.md:29 — each mapped to PAS-15(3)/(7)/(8)/(9)/(11)/(14)/(4) + PAS-07; I verified each PAS-15 item number against `sections/pascard.md:355-368` |
| `:86-126` Aiken test block | untranslated (A7 host-side harness) | LIMITATIONS.md:30 |
| Net acceptance relation | "strictly stronger — rejects every transaction" | LIMITATIONS.md:31 + header :113-116; logically sound: `SignedBy` of the 56-zero keyhash requires a 224-bit preimage |

No silent simplification found. Purpose preserved: source `spend` handler
(zk_login.ak:16-35) → `purpose spending` (artifact :136) and header `purpose:
spending` (:128). No dual-purpose ambiguity. PAS-18 untriggered (source
redeemer is a record, no enum — verified at types.ak:3-6).

## 2. Surface legality (class 2, blocking) — PASS

The file is exactly **PAS-17 shell 2** (`sections/pascard.md:442-446`):
`program ZkLoginAiken;` / `params Context` / `purpose spending` / `const` /
`type … record … end;` / `begin … accept end.` — each form verified against
the registers:

- `params Context` then `purpose …`: FC04 `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:2-3` (params before purpose); shell 2 DO cites accepted CU-019/CU-029/CU-041/CU-112.
- `const nobody: PaymentKeyHash = "…56 hex…";`: FC02:3 typed-const form; PAS-21(3) 56-zero const DO (`sections/pascard.md:530-533`); I counted the literal — exactly 56 zeros (command in §4), identical to accepted CU-037/CU-061.
- Multi-line `type ZkLoginDatum record … end;`: FC01-claim:3-6 shape; field types only `Integer`/`PaymentKeyHash` (PAS-04/PAS-15(10)).
- `require Context.Tx.SignedBy(Datum.ephemeralKeyHash);`: FC01-claim:8 verbatim pattern.
- Bare final `accept`, `end.`: FC01-claim:9-10 (PAS-07).
- No `plutus v3` pragma anywhere → the known v3-pragma+mint-forms grammar failure cannot apply (no mint forms either).
- No cross-language leakage: no Aiken/PlutusTx/Haskell forms, no `uses` clause, no dossier-only forms (PAS-15 items absent).
- Phase 8 authority (`lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`): "PasCard stays Pascal-shaped. Types live in a Pascal type section. Records, subranges, sets, typed constants, begin/end blocks, calls, and semicolons keep their Pascal roles" — the artifact uses exactly records, typed constants, begin/end, calls, semicolons.

Route behavior is not the legality test, and in any case the route accepts
(exit 0, §4).

## 3. Idiomaticity (class 3, quality) — PASS, no rewrite demanded

The file reads like accepted CU-037/CU-061 (same shell, same nobody-const,
same guard idiom, same header-disclosure posture). camelCase multiword fields
`maxEpoch`/`ephemeralKeyHash`/`zkLoginId` follow the W2+ accepted rename
convention — CU-210 w2-r2 ACCEPT (`…-escrow.pascard:92` `releaseDate`), CU-132
w4-r1 ACCEPT (`…-milestone.pascard:158` `endAt`) — and PAS-14's snake_case
ban. Datum field order keeps source record order with the relocated parameter
appended last, matching same-wave CU-027 (`owner, player, oracleVkh`).

## 4. Honesty (class 4, blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md that bears
on this language was audited; none overstated, none fabricated:

- Source sha256 `78bc5fb1…` — reproduced by my own shasum (§6 commands).
- Header sibling-file claims — reproduced exactly: `types.ak` =
  `e3be04b586967c68e3f67c5e8e7f02f964cff6cecbc0ad6b9686592c66831fa8`,
  `ephemeral_auth.ak` =
  `c12db5dd0d5f59faed8b84f6e741dab2a9fda18a5ef294891e6123109860bca3`
  (header :103-107); both files read, all line cites verified (§1 table).
- "Parse gate not run by this lane" (LIMITATIONS.md:32) is honest, and the
  controller-run VERIFICATION.md data is genuine: I reproduced exit 0 and the
  first diagnostic `name: ZkLoginAiken` verbatim (§6).
- Cited precedents all exist AND carry ACCEPT verdicts in their review
  dossiers: CU-037 (w1-r2), CU-061 (w1-r2), CU-008 (w2-r1), CU-001 (w1-r1),
  CU-132 (w4-r1), CU-210 (w2-r2) — see §6 grep over `reviews/*/CU-*-pascard/REVIEW.md`.
- License MIT — verified by reading the pinned repo's LICENSE ("MIT License,
  Copyright (c) 2025 Eryx"). W5 membership verified: `waves/W5-selection.md:52,61`.
- Net-relation claim ("rejects every transaction") is logically correct (§1).

## 5. License / provenance (class 5, blocking) — PASS

Header block carries all A1 fields with values I independently confirmed:
unit-id CU-063-zklogin-aiken, corpus-row CC-0063, repo eryxcoop/zklogin-aiken,
commit 315893c64eb7…, path backend/validators/zk_login.ak, source-sha256
(verified), license MIT (verified), purpose spending, base-commit 2c2700dc…
(= campaign base), date 2026-09-29, lane w5-cu-063-pascard, reviewer `queued`
— correct for a first-round artifact (PAS-21(1); the ask's queued-plus-reviewer
form applies only to artifacts already through an earlier round). Lane id
matches the wave convention (same-wave CU-028 header: `w5-cu-028-pascard`;
W1 CU-031: `w1-cu-0031-pascard`); PAS-21(2)'s literal `wave-<slug>` spelling
has been superseded by this practice since W1 — noted, not a finding.

## 6. Parse evidence (class 6, blocking) — PASS

VERIFICATION.md (`## pascard`) records command, exit 0, mechanical state
parsed-clean, first diagnostic `name: ZkLoginAiken`. Reproduced:

```
$ _build/install/default/bin/pascard parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-063-zklogin-aiken/CU-063-zklogin-aiken.pascard
  (cwd /Users/angerman/Projects/zw3rk/cabol)
name: ZkLoginAiken
params: [Context]
body: [require; require; accept]
exit: 0
```

Exit and first diagnostic line match the recorded gate exactly. The binary was
present and runnable; no build was performed (forbidden by the ask).

---

## Non-blocking observations (recorded for the controller, no action demanded)

1. **Premature precedent attribution (prose nit).** The artifact header cites
   "the CU-027 VerificationKeyHash precedent" (:37-38) and "the CU-027 Join
   precedents" (:56) — CU-027 is a same-round W5 sibling not yet through
   senior review (its dossier sits beside mine in `reviews/w5-r1/`). The
   underlying moves have independent ACCEPTED precedent — nominal coarsening
   to `PaymentKeyHash` fields: CU-061 w1-r2 (`fund_policy_id`/`fund_asset_name`
   typed PaymentKeyHash against non-key-hash source types); fail-closed
   nobody: CU-037/CU-061 — and PAS-15(10) sanctions the type vocabulary
   directly, so the claims are true in substance; only the attribution points
   at an unreviewed sibling.
2. **"Ed25519" in header prose (:8).** The pinned source types the key only as
   `VerificationKey` (types.ak:1,5) and never names the curve; the 32-byte
   length IS source-evidenced (test fixture zk_login.ak:100, 64 hex chars).
   The curve assertion is scheme-background knowledge, policy-neutral, and the
   coarsening record does not depend on it. The unit's adabasic/karda lanes
   phrased this more cautiously ("without claiming ed25519").

## Checks run (all executed in this session, cwd /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and on `zk_login.ak` — both match expected
   values (see header of this file).
2. Full read of `zk_login.ak` (126 lines), `types.ak`, `ephemeral_auth.ak`;
   `shasum -a 256` on the two siblings — match header claims.
3. `_build/install/default/bin/pascard parse <artifact>` → exit 0,
   `name: ZkLoginAiken` (§6, verbatim).
4. `grep -o '"0*"' | awk '{print length($0)-2}'` on the artifact → 56 (and on
   CU-037's accepted const → 56, identical).
5. Read of the locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`
   and canonical `FC01-vesting/pascard/claim.pascard`, `FC02-hello-owner/…/port.pascard`,
   `FC04-nft-mint-one-shot/…/port.pascard`, `FC07-gift-simple/…/port.pascard`.
6. Verdict sweep over `reviews/{pilot-r1,pilot-r2,w1-r1,w1-r2,w2-r1,w2-r2,w3-r1,w3-r2,w4-r1,w4-r2}/*pascard/REVIEW.md`
   to establish which cited precedents are ACCEPTED, and the a6_confirmed
   convention on clean-parse artifacts (W1–W4: true when all forms are
   sanctioned and the gate is clean).
7. Field-name precedent grep across CU-031/CU-038/CU-132/CU-210/CU-037/CU-027/
   CU-061/CU-007/CU-008 `.pascard` (camelCase + unused-field + upper-fence
   claims).
8. `head -5` of the pinned repo's LICENSE (MIT); grep of
   `waves/W5-selection.md` for CU-063/CC-0063.
9. Phase 8 authority skim (`PHASE8-DESIGN-ACTIONS.html`, pascard sections).

## What I did NOT check

- The translator's self-report — not in the repo, not requested, not
  reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md claims were
  audited against reality only; none was credited as proof.
- The unit's four sibling artifacts (cabol/adabasic/karda/cardalog) and the
  non-pascard sections of LIMITATIONS.md/VERIFICATION.md — out of scope for
  this per-artifact review; their language-specific claims (e.g. cabol
  `transform.ml:3581-3591` cites) were not audited.
- Whether `_build/install/default/bin/pascard` was built from the campaign
  base commit — verifying would require a build (forbidden); the binary
  symlink is dated Sep 29 04:25 and produced output matching the logged gate.
- Campaign ledgers (`review-log.jsonl`, `coverage.jsonl`, `STATUS.md`,
  `units.jsonl`, `campaign.lock.json`) — not found under
  `corpus-translation-2026-09-17/` and never written; precedent acceptance was
  established from the `reviews/` dossiers' own REVIEW.md verdict lines.
- Corpus code was never executed; the corpus tree was only read and hashed.
- CU-064 (the row's zk-auth sibling) does not exist yet — cross-unit
  reconciliation is the controller's, not this review's.
