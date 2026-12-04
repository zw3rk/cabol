# Senior review — CU-227-scalus-starter-hello-cardano x adabasic (W3 round 1)

**Verdict: ACCEPT (accepted-pending-route)** — a6_confirmed = true

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- Date: 2026-09-27 (review executed 2026-09-28). Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan
  T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.abas`
  (sha256 `32490d7ddeaf58162b270716d9a6c20a4bfd1ec96e0bf795e7f17392b5fab7be`,
  re-verified by me with `shasum -a 256` — matches the ask).
- Source of record: `repositories/scalus3/scalus-starter/8b2a87ea971a/src/main/scala/starter/MintingPolicy.scala`
  in the pinned corpus (note: the ask's path fragment `8b2a87ea` truncates the
  real directory name `8b2a87ea971a`; the file was located by find and read in
  full). sha256 `73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a`
  — verified by me, matches the expected hash exactly.

## The six rubric classes

### 1. Fidelity (blocking) — PASS

The source is a parameterized one-token-name minting/burning policy with a
mint deadline. Every policy-bearing literal, branch, operator, and state
transition is traceable in the artifact's owed-policy record and/or
LIMITATIONS.md; the artifact spells all five source failure strings verbatim:

| Source element (MintingPolicy.scala) | Record in artifact / LIMITATIONS |
|---|---|
| `MintingConfig(adminPubKeyHash, tokenName)` baked at deployment (:24-28) | artifact `.abas:19-23`; LIMITATIONS adabasic bullet on PARAMETER (line 42) |
| `tx.mint.tokens(ownPolicyId)` (:81) | `.abas:24-26`; LIMITATIONS line 37 |
| exactly-one `Cons((tokName, amount), Nil)` match, `fail("Multiple tokens found")` (:85-94) | `.abas:25-27` (string verbatim); LIMITATIONS line 37 |
| `require(tokName == tokenName, "Token name not found")` (:87) | `.abas:28-29` (verbatim); LIMITATIONS line 38 |
| mint/burn split `amount > BigInt(0)`; burns anytime (:88-90) | `.abas:30-31,34-35`; LIMITATIONS line 39 |
| `validRange.to.finiteOrFail("Must have finite upper bound")` (:91) | `.abas:31-32` (verbatim); LIMITATIONS line 40 |
| `to <= mintDeadline` / `"Minting deadline passed"` / `1893456000000` (:50,:92) | `.abas:32-34` (verbatim constant + date); LIMITATIONS line 41 |
| `tx.isSignedBy(adminPubKeyHash)`, `"Not signed by admin"` (:97) | `.abas:36-37` (verbatim); LIMITATIONS line 43 |
| `param.to[MintingConfig]` decode (:120-121) | `.abas:22-23` |
| redeemer accepted but unused (:114-119) | `.abas:38`; LIMITATIONS line 44 |

Deadline constant independently verified: `python3 -c "...fromtimestamp(1893456000,
utc)"` → `2030-01-01 00:00:00+00:00`, matching the artifact's "2030-01-01 00:00:00
UTC" and the source comment (:44-49). No silent simplification: nothing is
expressible on this surface and nothing pretends to be — the single REJECT is
the ABA-22 rung-(b) fail-closed posture, which the style guide permits when the
whole policy is inexpressible (CU-017 precedent). Purpose: minting is
inexpressible on the AdaBasic locked surface (ABA-20 table, verified below); the
header keeps `purpose: minting` (the source's purpose), the SPENDING boundary is
declared and repeatedly flagged as vehicle-only ("must not be deployed as a
spending validator in its place", `.abas:42-44`), and the gap is recorded
(LIMITATIONS line 36) — the honest recording the rubric asks me to judge. Net
acceptance relation stated per ABA-22 (LIMITATIONS line 45: accepts nothing,
strictly stronger, nominal across purposes). No unrecorded gap found.

### 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned; I verified the locked fixture's own
hash first (`shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` →
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`, matching the
style guide's pin). Forms used, each with sanction:

- `CONTRACT … END CONTRACT`, `VALIDATOR … END VALIDATOR`, `SPENDING CONTEXT Ctx`,
  four-space body indent — locked fixture lines 1-15; ABA-01/ABA-04.
- `TARGET PlutusV3` — fixture line 2, ABA-03 (the pre-lock dotted spelling is
  the DON'T).
- Apostrophe comments — ABA-02/LD-A3 ("AdaBasic comments start with apostrophe
  or REM"), verified in the Phase 8 HTML.
- `REJECT "hello cardano mint policy cannot be verified on this surface"` —
  ABA-06; LD-A4 supplemental form `REJECT "refund is unavailable"` verified
  verbatim in PHASE8-DESIGN-ACTIONS.html.
- No `USES`/`DIM`: ABA-01 makes `USES*` zero-or-more and the source carries no
  datum schema; identical to CU-104 (`.abas:43-44`).
- The decisive legality point: the artifact does **not** write `MINTING CONTEXT`
  by analogy. ABA-20's table row is explicit — "Non-spending purposes (MINTING,
  …): Only `SPENDING CONTEXT` is sanctioned (LD-A3); FC04 `VALIDATOR MintOneShot
  MINTING` … is pre-lock → Record purpose gap; never write `MINTING CONTEXT …`
  by analogy". I read `examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas`
  and confirmed its minting forms (`TARGET Cardano.PlutusV3`, `WITH Ctx.SCRIPT AS
  MINTING`, `TRANSACTION_MINTS_EXACTLY_ONE()`, `CONST`, …) are all pre-lock
  (sections/adabasic.md evidence tier 3: FC examples are authoritative for
  naming/layout/idiom only, never locked syntax). The ask's W3 note about FC04
  `Context.Tx.MintsExactlyOne`/`AuthoritySpent` minting forms concerns the
  languages whose surface has a minting route (the pascard sibling uses
  MintsExactlyOne); the adabasic FC04 spellings are the pre-lock `TRANSACTION_*`
  ones and are not available here.
- Cross-language leakage / invented syntax: grep over the artifact for
  `MINTING CONTEXT|WITH |MATCH |CONST |TRANSACTION_|*>` outside comments → no
  matches (exit 1); file is plain ASCII with no tabs/CR. A7 clean.

### 3. Idiomaticity (quality) — PASS

- Naming follows ABA-17 and the same-wave minting precedent exactly:
  `FamilyScalusHelloMinting` / `MintHelloToken` pattern-matches CU-104
  (`FamilyOpshinLpMinting`/`MintLp`) and CU-108 (`FamilyOpshinNftMinting`/`MintNft`).
- The REJECT message convention ("… mint policy cannot be verified on this
  surface") matches CU-104/CU-108 verbatim in shape.
- Layout: header block immediately before `CONTRACT`, blank line after TARGET,
  four-space indent, one statement per line, uppercase keywords — matches the
  fixture and the CU-104/CU-108 siblings.
- Citing style-rule ids (`(ABA-20)`, `(FAM-2)`, `(ABA-24)`, `(ABA-22)`) inside
  apostrophe comments is precedented campaign-wide (grep: 50 `.abas` artifacts
  cite `(ABA-`), so the comment form and content are both in-convention.
- No non-idiomatic-but-legal construct found; no rewrite suggestions needed.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md and the LIMITATIONS adabasic section was
audited against reality; none failed:

- Both sha256s (artifact, source) verified by me — the "provenance verified by
  lane: yes" claim holds.
- "Only SPENDING CONTEXT is sanctioned (ABA-20)" — verified against the ABA-20
  table and LD-A3 (the Phase 8 checked-meaning table gives SPENDING CONTEXT only).
- "Ctx.ValidityStart is the lower bound, which the source never reads" —
  verified: LD-A3 fixes ValidityStart as the effective lower bound; the source's
  only interval read is `tx.validRange.to` (:91), the upper bound; `validRange.from`
  appears nowhere.
- "Full validity interval is named-but-unspelled" — LD-A3: "Code that handles
  unbounded ranges uses the separately exposed full validity interval" with no
  spelling fixed; ABA-20's last table row says the same.
- "No constant-literal spelling exists for 1893456000000 (FAM-2 open decision)" —
  verified in the Phase 8 HTML: "The exact AdaBasic and Karda constant-literal
  spellings remain open decisions outside the locked FC01 fixtures"; ABA-20
  lists constants as a gap.
- Relocation refusal (ABA-24) is the rule-prescribed action, not an omission:
  ABA-24(3) — where datum relocation would change the policy, record the gap;
  this surface has no sanctioned CONST alternative, and relocating a minting
  policy's baked-in config into spender data would make it attacker-controlled
  (the cabol sibling records the same trust-model reasoning).
- "Source redeemer is unused (:114-119)" — verified (mint entry never reads it).
- "python3 datetime gives 2030-01-01 00:00:00+00:00 for 1893456000 s" —
  reproduced by me with the identical result.
- The lane-uncertainties paragraph is candid about what was not derived (license
  taken from the ask, not independently researched) and what was not run (parse
  — controller-owned, and the controller did run and log it; I reproduced it).
- No overstated fidelity, no missing limitation, no fabricated verification
  data. The one unverifiable controller prose claim ("120/120 provenance_ok") is
  a wave-level census statement, not an artifact fidelity claim (see "not
  checked").

### 5. License/provenance (blocking) — PASS

The artifact header (`.abas:1-12`) carries all nine required fields with correct
values: row id CC-0227, repo scalus3/scalus-starter, pin
8b2a87ea971a12155c55b54ef99d6a785b64e420, path
src/main/scala/starter/MintingPolicy.scala, source sha256 73e74ca…c80a (verified),
license unknown (carried faithfully from the corpus row, not upgraded), base
commit 2c2700dcc…, date 2026-09-27, lane w3-cu-0227-adabasic (ABA-24(2) unit-based
form). `reviewer: queued` is correct — this is the artifact's first review round.
SOURCE.md mirrors every field. License "unknown" carries no GPL/AGPL exposure
requiring a recorded user decision (A8: nothing copied verbatim that I can see —
the artifact is an original fail-closed record quoting only short error strings,
which is fine).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (adabasic section) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the full diagnostic. I reproduced the gate
myself, exactly as the ask names it, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-227-scalus-starter-hello-cardano/CU-227-scalus-starter-hello-cardano.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
$ echo $?
1
```

Exit 1 and the diagnostic are byte-identical to VERIFICATION.md line 28. Line
14 col 1 is `TARGET PlutusV3` — the locked-fixture spelling (ABA-03); the pre-lock
route demands the dotted `Cardano.PlutusV3` spelling, which is precisely the
documented A5/A6 pre-lock rejection of the locked surface
(sections/adabasic.md "Parse route": at the campaign base this route rejects the
locked fixture). Evidence, not a defect.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses
(CONTRACT / TARGET PlutusV3 / VALIDATOR / SPENDING CONTEXT Ctx / apostrophe
comments / REJECT "…" / END VALIDATOR / END CONTRACT) is sanctioned by the
locked fixture (hash-verified), the Phase 8 authority (LD-A3/LD-A4 verified in
the HTML), and the style guide; (b) the parse failure is reproduced by me and
logged in VERIFICATION.md. Per rubric §5 and the ask's verdict law, the artifact
may be recorded **accepted-pending-route**.

## Checks run (all executed in this review)

1. `shasum -a 256` on the artifact → `32490d7d…b7be` (matches ask).
2. `shasum -a 256` on the corpus source (located under `8b2a87ea971a/`) →
   `73e74ca1…c80a` (matches expected; ask's path fragment had a truncated dir
   name).
3. Read MintingPolicy.scala in full (125 lines).
4. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → matches
   the style-guide pin `964b9604…49d9`.
6. Read the style guide `sections/adabasic.md` (ABA-01..24) and the locked
   fixture; read FC04 adabasic port (pre-lock forms confirmed).
7. Phase 8 HTML text-extracted and LD-A3 / LD-A4 / FAM-1 / FAM-2 statements
   verified (SPENDING-only purpose table, REJECT supplemental form, validity
   interval unspelled, AdaBasic constant-literal spelling an open decision).
8. Parse gate reproduced: `_build/install/default/bin/adabasic parse <artifact>`
   from repo root → exit 1, diagnostic identical to VERIFICATION.md.
9. `python3` datetime check of 1893456000 s → 2030-01-01T00:00:00+00:00 UTC.
10. Precedent reads: CU-104 (full), CU-108 (tail), CU-017 (pilot reject-all),
    headers of CU-020/CU-051/CU-137/CU-203 — posture, naming, and header
    convention all consistent with this artifact.
11. Hygiene greps: no tabs/CR, ASCII only, no unsanctioned tokens outside
    comments; `(ABA-` citation precedent census (50 artifacts).

## What I did NOT check

- The sibling .cabol/.pascard/.karda/.clog artifacts of this unit — separate
  review cells; only their LIMITATIONS prose was cross-read where it bore on
  the adabasic claims (config-relocation trust-model reasoning).
- The wave-level "120/120 provenance_ok" count in SOURCE.md — a controller
  census claim; verifying it would require campaign ledger data I did not read.
- Any route beyond the single `adabasic parse` command the ask names (no check
  route, no compile, no execution — corpus code was never executed).
- The corpus catalogue row for CC-0227 (campaign ledger; category/license taken
  from the ask, which matches SOURCE.md).
- The translator's self-report — not in the repo, not requested, not
  reconstructed (bias control, plan §9).

## Provenance note

The ask's "Local source file" path contains `8b2a87ea` where the corpus
directory is actually `8b2a87ea971a`; the pinned-commit directory prefix and
the file's verified sha256 (`73e74ca…`, exactly the expected value) confirm it
is the source of record.
