# VERDICT: ACCEPT (W2 round 2, FINAL) — CU-007-cardano-foundation-template-bet-aiken × adabasic

Coverage posture: **accepted-pending-route** (a6_confirmed = true; the route rejects the
fixture-sanctioned locked spelling `TARGET PlutusV3`, reproduced and logged — rubric §5).

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- date: 2026-09-26
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review time: `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2
  revise round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run"),
  branch `integration/corpus-idiomatic-translation-20260917` (verified: `git log -1`)
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas`
  sha256 `204e1164cf5de745a69d0691dc8e0dfbc32e81948616447eab2ebfb2024259d2` — **verified by my
  own `shasum -a 256` this session; matches the dispatch value and the coverage.jsonl row**
- round-1 dossier audited:
  `reviews/w2-r1/CU-007-cardano-foundation-template-bet-aiken-adabasic/REVIEW.md` (sha256
  `e270c670…a34b1d`, my own hash) — verdict REVISE, two class-5 findings (F-1 lane id, F-2 date)
  plus a required companion edit and an optional parity note.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier
  directory (`reviews/w2-r2/CU-007-cardano-foundation-template-bet-aiken-adabasic/`, created with
  `mkdir -p`). No campaign ledger, `src/`, `test/`, `Makefile`, `examples/` file, or
  locked-surface-migration file was created, modified, or staged; the artifact was not modified;
  no corpus code executed (corpus files read and hashed only); git used read-only (`log`,
  `status`); no builds run (the pre-existing `_build/install/default/bin/adabasic` binary was
  invoked for the prescribed parse gate only). The byte-level round-1 reconstruction check ran
  in-memory (python3 heredoc, no file writes). coverage.jsonl was **read** only.

## 0. Verdict in one paragraph

All three round-1 corrections (plus the optional parity note) are applied **exactly as
prescribed**, and I proved byte-level that the revise touched nothing else: reverting artifact
lines 10–11 to the round-1 values in memory reproduces the round-1 pinned sha256
`88d745d8…8366c` exactly, so the policy body (lines 31–85) that round 1 passed on all six
classes is bit-identical in the revised bytes. The corrected header now matches the campaign
ledger on every contested field (lane `w2-cu-007-adabasic`, date 2026-09-26, artifact sha256,
diagnostic), the LIMITATIONS stale-justification item is rewritten per ABA-21's law, and my own
re-gate of the revised bytes reproduces the recorded diagnostic byte-for-byte (exit 1,
`…:32:1: [ABAS-E2101] TARGET requires a dotted target name`). My independent re-score of all
six rubric classes on the revised artifact — re-deriving the surface sanctions from the locked
fixture, ABA-20/21/22/24, and the LD-A4 block of the Phase 8 authority rather than inheriting
round 1's table — finds zero findings. Per the final-round verdict law this is ACCEPT,
coverage `accepted-pending-route`.

## 1. Round-1 corrections audit (each blocking finding → verified in the revised bytes)

| # | Round-1 prescription (w2-r1 REVIEW.md §5/§7) | Revised state (verified this session) | Disposition |
|---|---|---|---|
| F-1 | Artifact line 11 → `' lane: w2-cu-007-adabasic` (match coverage.jsonl; ABA-24(2)) | artifact:11 reads exactly `' lane: w2-cu-007-adabasic`; coverage.jsonl row `"lane": "w2-cu-007-adabasic"` (my grep + json parse of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`) | **APPLIED EXACTLY** |
| F-2 | Artifact line 10 → `' date: 2026-09-26` (match SOURCE.md:12, VERIFICATION.md:3, coverage.jsonl) | artifact:10 reads exactly `' date: 2026-09-26`; SOURCE.md:12 "Translation date: 2026-09-26"; VERIFICATION.md:3 "date: 2026-09-26 (regenerated after W2 revise round 1)"; ledger `"date": "2026-09-26"` | **APPLIED EXACTLY** |
| F-3 | LIMITATIONS.md adabasic "Lane uncertainties" item (2): strike or rewrite so it no longer justifies the superseded values (ABA-21 stale-justification law) | LIMITATIONS.md:23 item (2) rewritten: "Header date 2026-09-26 and lane w2-cu-007-adabasic now match SOURCE.md, VERIFICATION.md, and the coverage.jsonl row — the W2 round-1 review corrected the initially mis-copied date 2026-09-24 and four-digit lane w2-cu-0007-adabasic; the earlier 'work order wins' justification is superseded (ABA-24(2) makes the ledger the authoritative lane convention)." — the stale justification is gone; the item now records the correction and its authority | **APPLIED (rewrite, as permitted)** |
| (opt) | Optional: one-line "embedded Aiken tests not translated" parity note | LIMITATIONS.md:20 added: "Source's embedded Aiken test blocks (bet.ak:154-312) are host-side harness code, not policy; not translated." — closes round-1 note N-2 | **APPLIED** |
| C-4 | Do NOT change the policy body (lines 31–85); re-gate must reproduce `…:32:1: [ABAS-E2101]`, exit 1 | **Byte-level proof**: current bytes with only lines 10–11 reverted hash to the round-1 pinned `88d745d8…8366c` (python3 in-memory reconstruction, output in §7 check 4) — the revise touched exactly lines 10–11 and nothing else. My re-gate of the revised bytes: exit 1, identical diagnostic at 32:1 | **HONORED** |

No correction was applied differently-but-equivalently; none was omitted. The header retains
`' reviewer: queued` (artifact:12), correct per ABA-24(1): the reviewer token is filled only by
the controller after ACCEPT, so `queued` is the right value for the as-reviewed bytes.

## 2. Fidelity (blocking) — PASS (re-scored on revised bytes)

Policy body bit-identical to the bytes round 1 passed (§1 C-4 proof), so the round-1 trace
carries; I independently spot-re-derived its load-bearing rows against the source of record
(`…/cardano-templates/cbc86fc5d5a2/bet/onchain/aiken/validators/bet.ak`, sha256
`fd1bacc7…24998` — my own `shasum -a 256`, matches artifact:6 and SOURCE.md:9):

- ANNOUNCE_WINNER's two expressible legs render exactly: `REQUIRE BetState.Oracle IN
  Ctx.Signers` (artifact:68 ↔ source `key_signed(extra_signatories, oracle)`) and `REQUIRE
  Ctx.ValidityStart > BetState.Expiration` (artifact:69 ↔ source `valid_after`; strict `>` is
  the ABA-21-pinned vodka 0.1.23 mapping — I re-verified the 0.1.23 pin in
  `bet/onchain/aiken/aiken.toml` and `aiken.lock` this session).
- JOIN fails closed (artifact:59 `REJECT "join cannot be verified"`, ABA-22 rung b) with all
  ten source conditions recorded as gaps in both artifact comments (45–58) and LIMITATIONS
  entries 2–7; the "strictly stronger" net relation is stated (LIMITATIONS entry 2).
- Mint arm (CREATE) recorded as a purpose gap (artifact:8 `purpose: spending`; header comments
  22–29; LIMITATIONS entry 1) per ABA-20 row 1 and the CU-005 precedent.
- Dropped ANNOUNCE legs (winner membership, joined-bet sentinel, payout shape) recorded with
  the "weaker" net relation stated in both places (artifact:77–79; LIMITATIONS entry 10).
- `else(_) fail` rendered as `CASE ELSE REJECT "unsupported redeemer"` (artifact:81–82).

**No class-1 finding.**

## 3. Surface legality (blocking) — PASS (sanctions re-derived independently)

I read the locked fixture `test/family/locked_fc01/family_vesting_claim.abas` (sha256
`964b9604…f649d9`, matches sections/adabasic.md:9) and the authority texts myself:

- `CONTRACT … END CONTRACT`, `TARGET PlutusV3`, `USES BetDatumV1`, `VALIDATOR … SPENDING
  CONTEXT Ctx … END VALIDATOR`, `DIM BetState AS BetDatum = Ctx.Datum`, `REQUIRE … IN
  Ctx.Signers`, `REQUIRE Ctx.ValidityStart > …`, `ACCEPT`, apostrophe comments — all
  fixture-sanctioned (fixture:1–15).
- `SELECT CASE REDEEMER / CASE Join / CASE AnnounceWinner / CASE ELSE / REJECT "…" / END
  SELECT` — LD-A4 supplemental example verified verbatim in `PHASE8-DESIGN-ACTIONS.html`
  (`<h3 class="action" id="ld-a4">`, html line 753: `SELECT CASE REDEEMER … CASE ELSE /
  REJECT "unsupported redeemer" / END SELECT`).
- My grep of the artifact for pre-lock/foreign markers (`\*>`, `REM `, `MATCH `, `WHEN `,
  `WITH `, `TRANSACTION_`, `OUTPUT_PAID_TO`, `FOR EACH`, `{`, `}`, `%`, `MINTING`) returned
  zero hits (exit 1).
- ABA-20 gap table honored: no invented MINTING/bytestring-literal/value-predicate/upper-bound
  spellings; every inexpressible construct is a recorded gap, not an analogy.

**No class-2 finding.**

## 4. Idiomaticity (quality) — PASS

Unchanged body: `FamilyBet` fixture-pattern naming, PascalCase identifiers, four-space indent
ladder, one REQUIRE per condition in policy order with rationale comments, fail-closed ladder
with per-leg messages (CU-017 pattern), rung-(a) AnnounceWinner on the CU-005 Settle precedent.
Header key casing/order matches accepted campaign convention. **No class-3 finding.**

## 5. Honesty (blocking) — PASS

- The round-1 stale-justification issue is resolved: LIMITATIONS item (2) now records the
  corrected values, cites ABA-24(2), and marks the earlier "work order wins" claim superseded —
  accurate against the ledger I read.
- Re-verified claims: vodka 0.1.23 pin (`aiken.toml:18`, `aiken.lock` version "0.1.23"); MIT
  license (`LICENSE` head: "MIT License / Copyright (c) 2025 Cardano Foundation"); SOURCE.md:12
  and VERIFICATION.md:3 dates consistent with the corrected header; ledger `gate_verdict: OK`,
  `parse_state: parse-rejected-route-prelock` consistent with my own reproduction.
- VERIFICATION.md regenerated post-revise (2026-09-26) with the identical diagnostic — no fake
  or stale verification data.
- Non-blocking observation carried from round 1: SOURCE.md:20 adabasic row "Purpose (source):
  spending" remains imprecise for a dual-purpose source (sibling rows say minting+spending),
  but the artifact header and LIMITATIONS entry 1 record the mint arm explicitly — no
  deception, controller-assembled doc label only.

**No class-4 finding.**

## 6. License/provenance (blocking) — PASS (the round-1 class-5 findings are fixed)

All A1-required header fields present (unit-id, corpus-row, repo, pin, path, source sha256,
license, purpose, base-commit, date, lane, reviewer). The two contested fields now match the
authoritative ledger exactly: lane `w2-cu-007-adabasic` and date `2026-09-26` (artifact:10–11
↔ coverage.jsonl row, my own read). License MIT hygienic (A8). `reviewer: queued` correct per
ABA-24(1). **No class-5 finding.**

## 7. Parse evidence (blocking) — PASS (reproduced on the revised bytes)

VERIFICATION.md (adabasic section, lines 11–14) records: command `dune exec adabasic -- parse
<artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `…abas:32:1: [ABAS-E2101] TARGET requires a dotted
target name`.

My own reproduction this session, from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-007-cardano-foundation-template-bet-aiken/CU-007-cardano-foundation-template-bet-aiken.abas:32:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Byte-identical diagnostic, identical exit, identical to the ledger row's `"diagnostic"` and
`"parse_exit": 1`. The rejection stems solely from the locked-surface `TARGET PlutusV3`
spelling (fixture:2) rejected by the pre-lock route — the documented baseline behavior, every
other form sanctioned (§3). Per rubric §5 both A6 conditions hold: **a6_confirmed = true**,
coverage `accepted-pending-route`.

## Checks run (this session)

1. `shasum -a 256` revised artifact → `204e1164…4259d2` ✓ matches dispatch + coverage.jsonl.
2. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic 32:1
   ABAS-E2101 byte-identical to VERIFICATION.md and the ledger (§7).
3. `grep` + json-parse of `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (READ ONLY):
   CU-007 × adabasic row — lane `w2-cu-007-adabasic` ✓, date 2026-09-26 ✓, artifact sha256
   `204e1164…` ✓, diagnostic ✓, `gate_verdict: OK`,
   `review: "REVISE (W2 round 1) — corrections applied; round-2 re-review queued"`.
4. Byte-level body-integrity proof: python3 in-memory reconstruction — revised bytes with
   lines 10–11 reverted to `' date: 2026-09-24` / `' lane: w2-cu-0007-adabasic` hash to the
   round-1 pinned `88d745d8…8366c` exactly (no file writes performed).
5. `shasum -a 256` corpus bet.ak → `fd1bacc7…24998` ✓ matches artifact:6 + SOURCE.md:9;
   `grep vodka` aiken.toml (`sidan-lab/vodka`) + aiken.lock (version "0.1.23") ✓;
   `head LICENSE` → MIT / © 2025 Cardano Foundation ✓.
6. `shasum -a 256` locked fixture → `964b9604…f649d9` ✓ matches sections/adabasic.md:9;
   fixture read in full (15 lines) for the sanction table.
7. Read `sections/adabasic.md` ABA-16/17/20/21/22/24 rule text directly (sed line ranges);
   LD-A4 block of `PHASE8-DESIGN-ACTIONS.html` read directly (SELECT CASE REDEEMER
   supplemental example, html line 753).
8. Grep artifact for pre-lock/foreign markers → zero hits (exit 1).
9. Read in full: revised artifact (85 lines), round-1 dossier REVIEW.md + SHA256SUMS,
   SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md.
10. `git log -1` (HEAD `811403f2…`, the W2 revise-round-1 integration commit) + `git status
    --porcelain` for write-set confirmation (only my new dossier directory is added by me; the
    other entries predate this session per the dispatch-time snapshot).

## What I did NOT check

- I did not run `dune exec adabasic -- parse` itself (the `_build/install/default/bin/adabasic`
  binary it dispatches to was invoked directly — same executable per VERIFICATION.md's own
  parenthetical); no builds of any kind (`dune build`/`make` prohibited).
- I did not execute or compile any corpus code (read/hash only, per law); vodka's strictness
  mapping is pinned by ABA-21 and corroborated by the source's own comment — the
  campaign-sanctioned ground.
- The other four languages' artifacts of this unit are out of scope (this review is the
  adabasic cell only); sibling LIMITATIONS sections were read but no verdict is passed on them.
- No GLM/Qwen/Astra dispatch was made or needed; reviewer identity is as stated in the header.

## Final disposition

ACCEPT — final round (L-5: round 2 of ≤2). All round-1 corrections verified applied; six
classes pass on the revised bytes; A6 confirmed → coverage `accepted-pending-route`. The
controller fills `reviewer:` per ABA-24(1)/A11–A12 and records this verdict in
`review-log.jsonl`; the coverage row's `review` field should move from "round-2 re-review
queued" to the round-2 ACCEPT.
