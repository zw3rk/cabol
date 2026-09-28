# Senior review — W3 round 1 — CU-227-scalus-starter-hello-cardano × karda

**Verdict: ACCEPT** (a6_confirmed = true; the base-commit route rejects the artifact, so the
controller may record **accepted-pending-route** per plan A6 / REVIEW-RUBRIC §5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.karda`
- sha256 `47e0574eb9dc0b129f3741d8b9d4db958b35d32068d005fedfa10cf9ca7c1865` — verified this session (`shasum -a 256`, matches the ask).
- Source of record: `repositories/scalus3/scalus-starter/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala`
  (the ask's path truncated the directory to `8b2a87ea`; the actual snapshot dir is `8b2a87ea971a`),
  sha256 `73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a` — verified this session. Read in full (125 lines).
- Reviewer: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance
  was exhausted (fallback law: CLAUDE.md "Fourth review-provider substitution — 2026-09-28";
  packet §2). Date 2026-09-27. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  W3 review round 1 (campaign plan T-21). Reviewer is not the author lane.

## Posture under review

The artifact is a **contract-only no-export rendering**: 91 lines, every non-blank line a q
slash comment (grep `'^/'` — the 8 non-matching lines 13/23/35/46/52/66/73/83 are all zero-length,
verified with awk). It uses no other surface form. It registers no entry, per KRD-17's minting
DO ("no minting combinator exists (KRD-15(2)), so the artifact records the gap and registers no
entry") and the accepted pilot precedent CU-201 (comments-only) / CU-084 (no export). Header
`purpose: minting` — the purpose is preserved, not swapped to spending.

## Class 1 — Fidelity: PASS

Every policy-bearing element of `MintingPolicy.scala` is traceable in the artifact's stated
contract or LIMITATIONS.md. Element-by-element against the source I read:

| Source element | Source lines | Recording |
|---|---|---|
| `MintingConfig(adminPubKeyHash, tokenName)` deployment parameterization | 24–28 | artifact ENTRY-PARAMS block (lines 74–82); LIMITATIONS karda ENTRY-PARAMS |
| `mintDeadline = BigInt("1893456000000")` | 50 | MINT-DEADLINE block: constant stated verbatim; "exactly 2030-01-01 00:00:00 UTC" — verified: `python3 -c "import datetime; print(datetime.datetime.fromtimestamp(1893456000, datetime.timezone.utc))"` → `2030-01-01 00:00:00+00:00` |
| own-policy mint view `tx.mint.tokens(ownPolicyId)` | 81 | SINGLE-TOKEN block, lines 36–45 |
| exactly-one `Cons((tokName, amount), Nil)` match; zero pairs and ≥2 pairs both fall to `case _` | 85–94 | SINGLE-TOKEN block states both zero and two-or-more fail with "Multiple tokens found" — accurate reading of the catch-all |
| `require(tokName == tokenName, "Token name not found")` | 87 | TOKEN-NAME block with the source's own message |
| `amount > BigInt(0)` gate — minting only; burn and zero-amount exempt | 90 | MINT-DEADLINE "only when amount > 0"; LIMITATIONS records the amount=0 edge ("explicit zero entry passes the deadline check since only amount>0 is gated") |
| `validRange.to.finiteOrFail("Must have finite upper bound")` | 91 | MINT-DEADLINE block, message quoted |
| `require(to <= mintDeadline, "Minting deadline passed")` | 92 | MINT-DEADLINE block, message quoted |
| `require(tx.isSignedBy(adminPubKeyHash), "Not signed by admin")` | 97 | ADMIN-SIGNER block, message quoted |
| redeemer unused by the entry | 107–108, 114–122 | "the redeemer is discarded by the source itself" (ENTRY-PARAMS) |

No silent simplification: nothing is expressed as code, so nothing can be silently weakened —
and the contract text preserves each leg's direction and failure message. Net acceptance
relation is stated in both the artifact ("registers no entry, so it deploys nothing and accepts
nothing … neither weakened into a surrogate nor restated as a spending validator") and
LIMITATIONS karda ("no entry => the artifact accepts nothing"), satisfying KRD-17's mandatory
net-relation sentence. Purpose preserved (`purpose: minting`); the no-export choice exists
precisely to avoid the spending purpose-swap — the rubric's dual-purpose clause says judge the
recording, not the gap; the recording is complete and accurate.

## Class 2 — Surface legality: PASS

The only forms used are q slash comments at line start — sanctioned by the locked fixture
itself (`test/family/locked_fc01/family_vesting_claim.karda:1,9,15`, sha256 verified this
session as `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`), KRD-02, and
the Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html:983-985`, q slash-comment rules; file is
1337 lines, citation in range). No invented syntax, no pre-lock vocabulary (no `%` comments, no
`plutus: v3` preamble, no `on Tag:` dispatch — KRD-01 one-layer check passes), no cross-language
leakage, no embedded UPLC, no fabricated identity literal (KRD-12/KRD-19(3) honored). The
no-export posture itself is sanctioned by KRD-17's DO sentence and KRD-15(2) ("only
`spendingValidator` has a locked contract; no minting … combinators are sanctioned"), grounded
in the authority's frozen extension list at `PHASE8-DESIGN-ACTIONS.html:1266-1272` ("Freeze
`module`, top-level `imports:` … `constrType`, `cast`, `spendingValidator`, and
`exportValidator` contracts" — located by grep at line 1268). The ask's W3-specific note about
the FC04 minting teaching-route forms (`Context.Tx.MintsExactlyOne` / `Context.Tx.AuthoritySpent`
under a `program/params/purpose minting/begin` shell) concerns languages that have a minting
route; karda's locked surface has none, so those forms are not available here and are correctly
not used.

## Class 3 — Idiomaticity: PASS (two observations, neither a revise-level deviation)

- The artifact matches the accepted CU-201 pilot shape exactly, and the W3 convention is
  uniform: sibling minting karda artifacts `CU-104-opshin-example-lp-minting-policy.karda`
  (lane `w3-cu-0104-karda`), `CU-108-opshin-example-nft-minting-policy.karda`
  (`w3-cu-0108-karda`), `CU-137-plutus-apps-use-case-currency.karda` (`w3-cu-0137-karda`) are
  likewise comments-only no-export renderings (grep: same "no minting combinator" rationale;
  their non-slash line counts are 1/2/1 — blank separators, same as here). The artifact's
  claim that they "take the same posture" is verified. Lane id `w3-cu-0227-karda` follows the
  KRD-19(2) unit-based convention.
- Observation (non-blocking): the ADMIN-SIGNER leg is expressible in isolation as an unattached
  parameterized lambda (CU-084's expressible-subset shape —
  `CU-084-transaction-level-minting.karda:57-59` writes `validateMintMinimal:{[amounts] …}`
  with no export). The artifact instead takes CU-201's comments-only posture and records the
  rationale ("the compared value is the deployment parameter and no entry exists to state the
  guard in"; LIMITATIONS: "no fabricated hash, no unresolved symbol"). KRD-17's DO sentence
  blesses both (it pairs CU-084/CU-201), and the whole policy — a minting policy — is
  inexpressible as an entry on this surface, which is KRD-17's stated condition for no-export.
  This is a disclosed judgment with accepted precedent on both sides, not a deviation without
  recorded justification; no revise demanded.

## Class 4 — Honesty: PASS

Every claim I could test held:

- VERIFICATION.md karda gate reproduced exactly (see Class 6). Not fabricated.
- "No minting combinator exists in Karda's frozen extension list (authority 1266-1270)" —
  verified against `PHASE8-DESIGN-ACTIONS.html:1266-1272`.
- "(key) in tx`signatories … locked fixture line 4" — fixture line 4 is
  `require["unauthorized";(datum`beneficiary) in tx`signatories];` ✓.
- "only the effective finite LOWER-bound view tx[`validity;`from] is documented (authority
  978-982)" — verified (grep hits at 979–982; "effective finite lower bound", "The complete
  interval remains available through `tx[`validity]`"). Treating the source's upper-bound read
  as a capability gap rather than guessing `tx[`validity;`to]` is exactly KRD-06's "don't
  guess keys" instruction, echoed in KRD-15(6).
- "no frozen identity-literal spelling … (an open decision, authority lines 191-193)" —
  verified (grep: "constant-literal spellings remain open decisions outside the locked FC01
  fixtures" at line 192; the rejected "symbol or character vector used as a key" design at 189).
- "byte-array literals have no frozen locked spelling" — consistent with KRD-12 (only `1b`/`0b`
  and integer literals sanctioned; identity/byte literal spellings open or rejected).
- Header `/ source-sha256: 73e74ca1…c80a` and `/ license: unknown` both true against the
  snapshot: the pinned tree `8b2a87ea971a/` contains no LICENSE file (ls: build.sbt, CLAUDE.md,
  docs, flake.lock, flake.nix, integration, project, Readme.md, src), corroborated by
  units.jsonl ("license rule fails: no LICENSE in pinned 8b2a87ea tree", PROMOTED 2026-09-23 by
  explicit user license decision). No GPL/AGPL hygiene issue (A8 satisfied by the recorded user
  decision).
- LIMITATIONS karda "Not syntax-checked: no parser/build was run (barred by the work order)" is
  consistent with VERIFICATION.md being the controller's mechanical-gate record, not a lane run.
- Minor precision slip (non-blocking): the ENTRY-PARS note cites "unused here", source line
  117" — the phrase sits at `MintingPolicy.scala:108` (doc comment; the `redeemer: Data,`
  parameter is line 116; line 117 is `policyId: PolicyId,`). The substantive claim (redeemer
  discarded) is verifiably true; adjacent entry-point citation "source lines 114-122" is
  correct. Recorded here so the controller may fix the line number at the next touch; not an
  overstatement of fidelity, so not a class-4 finding.
- SOURCE.md "Purpose (header): minting" ✓ (artifact line 8). "Provenance verified by lane: yes"
  ✓ for the karda cell (sha256 verified independently here). The aggregate "120/120
  provenance_ok" is a controller claim; arithmetic is consistent (W3 = 24 units per
  `waves/W3-selection.md` "Selected units" table × 5 lanes = 120) but only this cell was
  re-verified by me.

## Class 5 — License/provenance: PASS

Header block complete per A1/KRD-02/KRD-19: unit-id, corpus-row CC-0227, source-repo
scalus3/scalus-starter, source-commit 8b2a87ea971a12155c55b54ef99d6a785b64e420 (matches
units.jsonl and the snapshot dir), source-path, source-sha256 (verified), license unknown
(accurate; user-authorized per ledger), purpose minting, base-commit 2c2700dc…, date 2026-09-27,
lane w3-cu-0227-karda, reviewer `queued` — correct, since `corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
(409 entries) contains no prior round for CU-227; this is round 1.

## Class 6 — Parse evidence: PASS (A6 confirmed)

Reproduced myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.karda
karda vector: empty
EXIT:1
```

Matches VERIFICATION.md's karda record exactly (exit 1; mechanical state
parse-rejected-route-prelock; first diagnostic line `karda vector: empty`). Context baseline
also reproduced: the locked fixture rejects with `karda syntax line 1, column 1-line 1, column
1: unexpected character`, exit 1 — the exact HARNESS.md baseline quoted in the style guide's
verification note. Diagnostic mechanics inspected read-only: `src/karda/surface.ml:421` emits
`karda vector: empty` as `KARD-E2400` when the file yields no significant lines — a comments-only
locked-surface file is refused by the pre-lock route, which is evidence, not a defect (A6).
a6_confirmed = true: every form used (slash comments only) is authority-sanctioned, and the
parse failure is reproduced and logged.

## Checks run

1. `shasum -a 256` artifact → `47e0574e…7c1865` (matches ask).
2. `shasum -a 256` corpus source (located at `…/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala` after the ask's truncated path failed) → `73e74ca1…c64c80a` (matches ask + header + units.jsonl).
3. Read `MintingPolicy.scala` in full (125 lines).
4. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda vector: empty`.
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, `unexpected character` at 1:1 (HARNESS baseline).
6. `grep -cv '^/'` artifact → 8; awk shows lines 13/23/35/46/52/66/73/83 all zero-length (comments + blank separators only).
7. Authority line verification via sed/grep on `PHASE8-DESIGN-ACTIONS.html` (1337 lines): extension-freeze list at 1266–1272; membership/"Unknown keys fail checking" at 970; `tx[`validity;`from]` documented checked view / effective finite lower bound / complete interval at 979–982; Karda identity-literal open decision at 189–193; slash-comment rules at 983–985.
8. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…b6153` (matches style guide).
9. Sibling posture check: grep of CU-104/CU-108/CU-137 `.karda` (purpose/lane/no-minting rationale, non-slash line counts).
10. Precedent read: CU-084 and CU-201 karda artifacts (headers + CU-084:57-59 lambda).
11. `python3` epoch check: 1893456000 s = 2030-01-01T00:00:00+00:00.
12. ls of the pinned scalus-starter snapshot (no LICENSE file present).
13. units.jsonl CU-227 row (repo/commit/path/sha256/license/notes) and review-log.jsonl (no prior CU-227 round; 409 entries).
14. Style authorities read: `sections/karda.md` (KRD-01..19), locked fixture, rubric.

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask). My gate run used the existing
  `_build/install/default/bin/karda` at HEAD `57449e0d3`, not the base-commit binary; its exit
  and diagnostic match VERIFICATION.md's recorded snapshot run, so the mechanical state is
  confirmed at HEAD, while the base-commit execution itself remains credited to the
  controller's record, not re-run by me.
- I did not execute any corpus code (read-only law).
- The aggregate "120/120 provenance_ok" and the other four lanes' sibling artifacts of CU-227
  (cabol/pascard/adabasic/cardalog) were not reviewed — out of scope for this karda cell.
- I did not search the current route implementation for an upper-bound validity view beyond
  the authority documents; the authority is the sanction source, and KRD-06 forbids guessing
  keys regardless, so the artifact's capability-gap treatment stands either way.
- Prior-wave convention was sampled (CU-084/CU-201 + W3 siblings), not exhaustively re-read.
