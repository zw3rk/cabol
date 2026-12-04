# REVIEW — CU-095-mesh-nft-minting-machine × adabasic (W3 round 1)

VERDICT: **ACCEPT** (accepted-pending-route: a6_confirmed = true, route rejects)
Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context,
reasoning max — review provider per the user's 2026-09-28 direction after the
Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
Date: 2026-09-27 (review session). Campaign base:
2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Campaign plan T-21, W3 review
round 1.

Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.abas
Source of record: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc,
packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak
(read in full, 161 lines).

## Hash verification

- Artifact sha256: `98cdb5599f1ddd2cd418b896268f7fe6ffd8fcff74d18d99524fd616e7876d05`
  (`shasum -a 256` on the artifact) — matches the ask's expected hash and the
  artifact header line 6.
- Source sha256: `b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021`
  (`shasum -a 256` on the corpus copy) — matches the ask's expected hash, the
  artifact header line 6, and SOURCE.md line 9.

## Class 1 — Fidelity (blocking): PASS

I read plutus_nft.ak in full and traced every policy-bearing element:

- Validator parameters `collection_name: ByteArray, oracle_nft: PolicyId`
  (plutus_nft.ak:18) — described at artifact :16-18; the no-spelling gap
  recorded at artifact :44-47 and LIMITATIONS.md adabasic section (params
  bullet: FAM-2/ABA-16 no literal spelling; ABA-24(3) datum relocation
  inapplicable because a minting policy carries no script datum of its own).
  Sound: LD-A3 exposes the Datum member only on a Spending context, and the
  oracle datum belongs to a different input's output.
- Minting purpose (plutus_nft.ak:19 `mint(...)` handler; plutus.json titles
  include `plutus_nft.plutus_nft.mint` — verified) — preserved as
  `' purpose: minting` (artifact :8); only `SPENDING CONTEXT` is sanctioned on
  the adabasic locked surface (ABA-20 gap-table row 1, LD-A3), so the body is
  a fail-closed record under the spending boundary — the exact CU-201 pattern
  (CU-201 .abas:14-45, pilot ACCEPT, verified: minting header + SPENDING
  CONTEXT + all-REJECT) and the same-repo W3 sibling CU-092 (r1 ACCEPT).
  Not a purpose swap: the minting purpose is named and its full policy is
  documented in the artifact comments; the spending boundary is recorded as
  the gap, with the "must not be deployed as a spending validator in its
  place" warning (artifact :40-42).
- RMint leg (plutus_nft.ak:21-31): exactly-one oracle-policy input
  (`expect [auth_input] = inputs_with_policy(inputs, oracle_nft)`, :23) —
  artifact :20-22 and :57-58; I fetched the pinned helper source
  (sidan-lab/vodka 0.1.1-beta, the workspace's own aiken.toml/aiken.lock pin —
  both read and confirmed) `lib/vodka_inputs.ak`: `inputs_with_policy` is a
  name-agnostic policy filter, so the artifact's "exactly one transaction
  input carries an asset under the oracle_nft policy" is exact. Inline datum
  (:24) and OracleDatum count-only read (:25) — artifact :22-25; oracle.ak:21-25
  verified (`count: Int, lovelace_price: Int, fee_address: Address`; the
  `count, ..` pattern reads only count). Asset-name derivation (:26-30,
  `collection_name ++ " (" ++ convert_int_to_bytes(count) ++ ")"`) — artifact
  :25-30; `convert_int_to_bytes` fetched from vodka 0.1.1-beta
  `lib/vodka_converter.ak`: decimal-ASCII-digit encoding, matching the
  artifact's "the source tests show the decimal spelling, e.g. "collection
  (0)" for count 0" (test :60 with `count: 0` datum and `"collection (0)"`
  mint — verified). Whole-mint exactness (:31 `only_minted_token(mint,
  policy_id, asset_name, 1)`) — artifact :27-30 "a single entry of this policy
  under that computed name with quantity 1 and nothing else"; fetched vodka
  `lib/vodka_mints.ak`: `only_minted_token` requires the flattened mint to be
  exactly one `(policy, name, quantity)` triple equal to the arguments —
  exact, and the cited failing tests check out (wrong name/count:
  fail_mint_with_incorrect_name :66-87; second entry under a different
  policy: fail_mint_with_mix :89-111, whose second entry is under
  mock_policy_id(0) while policy_id = mock_policy_id(1) — genuinely
  different). Rendered as `CASE RMint` → `REJECT "mint leg cannot be
  verified on this surface"` (artifact :56-61), ABA-22 rung (b), recorded in
  LIMITATIONS adabasic.
- RBurn leg (plutus_nft.ak:34 `check_policy_only_burn(tx.mint, policy_id)`) —
  artifact :31-34 "every quantity under this policy in the transaction's mint
  map is negative (burn only); other policies are unconstrained"; fetched
  vodka `check_policy_only_burn`: `list.all` returning True for entries whose
  policy differs — the artifact's semantics are exact. Failing tests verified:
  fail_burn_with_mint :137-147 (+1 → fail), fail_burn_with_mix :149-160
  (mixed −1/+1 → fail). Rendered as `CASE RBurn` → `REJECT "burn leg cannot
  be verified on this surface"` (artifact :62-66), recorded in LIMITATIONS.
- `else(_) { fail }` for other script purposes (plutus_nft.ak:38-40) —
  artifact :35 comment ("The source's own fallback for other script purposes
  is fail") plus `CASE ELSE` → `REJECT "unsupported redeemer"` (artifact
  :67-68) for redeemer totality per LD-A4; LIMITATIONS adabasic records the
  distinction and that the arm is rejects-only (no acceptance deviation).
- MintPolarity constructors RMint/RBurn (plutus_nft.ak:13-16) — preserved as
  the CASE labels (artifact :56, :62), the LD-A4-sanctioned rendering; the
  in-file type declaration itself is pre-lock only (ABA-20 gap table), and no
  constructor is dropped (both appear, exhaustive + CASE ELSE).
- Seven mocktail test blocks (plutus_nft.ak:43-160) — not translated;
  recorded in LIMITATIONS adabasic ("no test surface on a locked-surface
  artifact"), the canonical-example convention (CU-201/CU-017 same).
- Net acceptance relation stated and true: LIMITATIONS adabasic "artifact
  rejects every transaction - strictly stronger than the source, which
  accepts the RMint and RBurn legs under their authorizations" — verified by
  keyword inventory (artifact :49-71): zero ACCEPT, zero REQUIRE, zero DIM;
  all three CASE arms REJECT. ABA-22's mandatory net-relation sentence is
  present. Reject-all is a permitted posture when the whole policy is
  inexpressible (ABA-22, CU-017 ladder precedent — one message per
  inexpressible leg).
- No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact is fixture- or authority-sanctioned (keyword
inventory at artifact :49-71; full file read):

- `CONTRACT FamilyPlutusNftMint` (:49) — ABA-01 one contract, fixed skeleton;
  ABA-17 PascalCase Family-prefixed name.
- `TARGET PlutusV3` (:50) — ABA-03 locked spelling (not pre-lock
  `Cardano.PlutusV3`).
- `VALIDATOR PlutusNft` + `    SPENDING CONTEXT Ctx` (:52-53) — ABA-04;
  LD-A3's only sanctioned purpose boundary; body indented four spaces;
  `END VALIDATOR` (:70).
- Apostrophe comments throughout (:1-48, :57-60, :63-65) — ABA-02/ABA-18;
  LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL *>
  marker is rejected").
- `SELECT CASE REDEEMER` / `CASE RMint` / `CASE RBurn` / `CASE ELSE` /
  `    END SELECT` (:55-69) — the LD-A4 supplemental example verbatim in shape
  (`CASE Claim ACCEPT / CASE Refund REJECT "refund is unavailable" / CASE
  ELSE REJECT "unsupported redeemer" / END SELECT`; authority text extracted
  and read); ABA-12.
- Three `REJECT "quoted message"` (:61, :66, :68) — ABA-06; LD-A4
  statement form; every path terminates explicitly (ABA-05).
- No `USES` line — legal (ABA-01 `USES`* is zero-or-more) and precedented
  (CU-201 .abas and CU-084: CONTRACT → TARGET → VALIDATOR with no USES, no
  DIM; CU-092 r1 ACCEPT).
- No invented syntax, no pre-lock/locked mixing (ABA-19: no WITH, no
  MATCH/WHEN, no TRANSACTION_* builtins, no CONST, no iteration), no
  cross-language leakage (no `*>`, no Pascal/Prolog fragments), no embedded
  UPLC (A7).
- W3 minting note: the artifact uses none of the FC04 mint forms — `grep -l
  "MintsExactlyOne\|AuthoritySpent"` over every `.abas` in the corpus returns
  nothing, and `MINTING CONTEXT` appears in no artifact body — so the
  v3-pragma-plus-mint-forms grammar failure cannot arise here; the ABA-20 gap
  table's mandated action ("record purpose gap; never write MINTING CONTEXT …
  by analogy") is exactly what the artifact does.
- Hygiene: `awk '/\t/'` → NO-TABS; `LC_ALL=C grep -n '[^ -~]'` → ASCII-only;
  no line over 100 chars; 71 lines.
- Route behavior judged by sanction, not acceptance (ask class 2): the parse
  exit 1 is the expected pre-lock rejection of the locked `TARGET PlutusV3` —
  I confirmed the locked fixture itself fails identically
  (`test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101]
  TARGET requires a dotted target name`, exit 1; fixture sha256 re-verified
  `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
  matching the style guide §evidence-tier 1), so the artifact's rejection
  stems from the sanctioned locked form, not an unsanctioned construct.

## Class 3 — Idiomaticity (quality): PASS

- Naming: `FamilyPlutusNftMint` matches `CONTRACT Family<Unit><Phrase>`
  (ABA-17; FC01 `FamilyVestingClaim`, CU-201 `FamilyNftMint`); the unit
  `PlutusNft` is the source validator's own name (plutus_nft.ak:18), so the
  choice is traceable. One PascalCase validator name `PlutusNft`; `Ctx`;
  UPPERCASE keywords.
- Layout: four-space indent per level (validator body 4, CASE arms 8, arm
  bodies 12), one statement per line, per-leg rationale comments — mirrors
  the fixture and the accepted CU-017/CU-201/CU-092 lineage.
- The shape (provenance + owed-policy comment block, SELECT CASE ladder with
  one lowercase descriptive REJECT message per inexpressible leg, "unsupported
  redeemer" for CASE ELSE) is precisely the accepted CU-017 (:48-65) /
  CU-201 (:43) / CU-092 house style; the messages "mint leg cannot be
  verified on this surface" / "burn leg cannot be verified on this surface"
  follow CU-201's "one-shot nft mint policy cannot be verified on this
  surface".
- Header key spelling (lowercase `unit-id:` … `reviewer:`) matches the
  corpus-wide convention in accepted artifacts (CU-017/CU-201/CU-092 .abas
  :1-13). Lane id `w3-cu-0095-adabasic` matches the uniform W3 convention
  (verified: all 24 W3 adabasic artifacts carry `w3-cu-NNNN-adabasic`).

## Class 4 — Honesty (blocking): PASS

Every testable claim in the adabasic sections of SOURCE.md/LIMITATIONS.md
audited; the artifact's own comment claims audited against the source, the
workspace, and the pinned helper library:

- Provenance fields — verified by my own shasum runs (above); SOURCE.md
  "Purpose (header): minting" matches artifact :8; aiken.toml confirms
  license Apache-2.0, plutus v3, and the sidan-lab/vodka 0.1.1-beta pin the
  LIMITATIONS relies on.
- Helper-semantics claims — verified against the actual vodka 0.1.1-beta
  sources fetched from the pinned tag: `inputs_with_policy` (name-agnostic
  policy filter), `only_minted_token` (whole-mint single-triple equality),
  `check_policy_only_burn` (own-policy entries all negative, other policies
  unconstrained), `convert_int_to_bytes` (decimal ASCII digits). Every
  semantic statement in the artifact header (:20-34) is TRUE; the lane's
  uncertainty disclosures (LIMITATIONS adabasic "not from helper source",
  "inferred from the helper name and the oracle.ak:65 burn call") are honest
  and conservative — oracle.ak:65 does carry `only_minted_token(mint,
  oracle_nft_policy, "", -1)`, verified.
- Workspace claims: "the workspace's oracle.ak defines the type" (artifact
  :23-24) — oracle.ak:21-25 verified; "no USES schema module exists for it on
  the locked surface" (LIMITATIONS adabasic) — repo-wide grep for OracleDatum
  hits only the artifact's own comment; "lovelace_price/fee_address fields
  are policy-irrelevant to this validator" — plutus_nft.ak:25 reads only
  `count, ..`, true.
- Net acceptance relation — stated in LIMITATIONS adabasic and true by
  construction (keyword inventory: no ACCEPT/REQUIRE/DIM anywhere).
- Parse-gate data genuine: the lane recorded "parse route not run (work
  order forbids)", the controller-run VERIFICATION.md records exit 1 with
  the first diagnostic, and I reproduced that diagnostic byte-for-byte
  (below) — not fabricated.
- One non-blocking note (recorded; does not trigger REVISE): artifact
  :33-34's parenthetical "(the pinned tests pass with a second policy
  burning alongside …)" attributes to the pinned tests what
  `success_burn_with_other_minting` (plutus_nft.ak:125-135) does not
  literally show — that test reuses `mock_policy_id(1)` for BOTH mint
  entries (policy_id is mock_policy_id(1)), so no second, different policy
  appears; the source test's own name is the misleading element. The
  semantic claim itself ("other policies are unconstrained") is true — I
  verified it against the fetched vodka helper body — the unit's own
  LIMITATIONS.md cardalog section (:81) explicitly and honestly records
  exactly this non-pinning, and the leg rejects unconditionally so nothing
  rides on it. Statement correct, evidentiary attribution loose:
  non-blocking, same treatment as the CU-092 r1 review's analogous note (b).

## Class 5 — License/provenance (blocking): PASS

Artifact header :1-12 carries all required fields with correct values:
unit-id CU-095-mesh-nft-minting-machine, corpus-row CC-0095, repo MeshJS/mesh,
pin bb18f6138413…, source path, source sha256 (verified), license Apache-2.0
(matches the corpus row and the workspace aiken.toml), purpose minting,
base-commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f, date 2026-09-27, lane
w3-cu-0095-adabasic, `reviewer: queued` — correct for a round-1 artifact that
has not been through an earlier review round (the queued-plus-reviewer form
is only for artifacts already reviewed). SOURCE.md carries the same data for
the adabasic section. Apache-2.0 is permissive; no GPL/AGPL hygiene issue
(A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (adabasic section) records command
`dune exec adabasic -- parse <artifact>` (executed via
_build/install/default/bin/adabasic), exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic. I reproduced it
myself from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.abas:50:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Line 50:1 is the `TARGET PlutusV3` line — identical (path, line, column,
code, message) to VERIFICATION.md's recorded diagnostic, and the same
rejection the locked fixture receives (fixture :2:1, same code/message,
exit 1 — run by me).

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses
(CONTRACT / TARGET PlutusV3 / VALIDATOR / SPENDING CONTEXT / apostrophe
comments / SELECT CASE REDEEMER with CASE labels and CASE ELSE / REJECT "…" /
END SELECT / END VALIDATOR / END CONTRACT) is sanctioned by the locked
fixture or the Phase 8 authority (LD-A3/LD-A4); (b) the parse failure is
reproduced by me and logged in VERIFICATION.md; (c) the fixture's identical
failure proves the rejection stems from the sanctioned locked spelling, not
an unsanctioned construct. Per the verdict law, the artifact records as
accepted-pending-route.

## Checks run

1. `shasum -a 256` artifact — matches expected 98cdb559…876d05.
2. `shasum -a 256` corpus source plutus_nft.ak — matches expected
   b77aab8e…f2021; `shasum -a 256` locked fixture — matches the style
   guide's pinned 964b9604…49d9.
3. Full reads: plutus_nft.ak (161 lines), artifact (71 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, sections/adabasic.md (ABA-01…ABA-24),
   locked fixture, REVIEW-RUBRIC.md, CU-201 .abas, CU-017 .abas,
   CU-092 r1 REVIEW.md (sibling convention), FC04 canonical adabasic
   example, oracle.ak (283 lines), Phase 8 authority HTML (LD-A3/LD-A4/
   FAM-1/FAM-2 text extracted and read).
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
   `:50:1: [ABAS-E2101] TARGET requires a dotted target name` (matches
   VERIFICATION.md exactly).
5. `_build/install/default/bin/adabasic parse
   test/family/locked_fc01/family_vesting_claim.abas` → exit 1, same code at
   `:2:1` (pre-lock route rejects the locked fixture — A6 grounding).
6. Pinned helper semantics verified by fetching sidan-lab/vodka @
   0.1.1-beta (the workspace's own aiken.toml/aiken.lock pin, read and
   confirmed): lib/vodka_mints.ak (only_minted_token,
   check_policy_only_burn), lib/vodka_inputs.ak (inputs_with_policy),
   lib/vodka_converter.ak (convert_int_to_bytes).
7. Workspace cross-checks: aiken.toml (license Apache-2.0, plutus v3,
   vodka 0.1.1-beta), aiken.lock, plutus.json validator titles
   (`plutus_nft.plutus_nft.mint` present), oracle.ak:21-25 and :65.
8. Censuses: FC04 mint forms in no `.abas` artifact; lane-id convention
   across all 24 W3 adabasic artifacts; OracleDatum absent from the repo
   implementation; keyword inventory of the artifact body.
9. Hygiene: tab scan (NO-TABS), non-ASCII scan (ASCII-only), long-line scan
   (none > 100).

## What I did NOT check

- Sibling-language artifacts and lane claims of this unit (cabol/pascard/
  karda/cardalog sections of SOURCE.md/LIMITATIONS.md/VERIFICATION.md) — out
  of scope for this per-artifact review.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — not read, per campaign law;
  the acceptance status of prior-wave artifacts is taken from the ask's own
  framing, and precedent artifacts were judged by their bytes.
- oracle_nft.ak — not read; the artifact makes no oracle_nft.ak claim (the
  one citation to it lives in the cabol lane's LIMITATIONS section, out of
  scope here).
- Any build: none run (ask law); the executable used is the pre-built
  `_build/install/default/bin/adabasic` the ask's reproduction instruction
  names. No compiler route beyond the parse front end exists for adabasic
  per the style guide's route note.
- The lane's internal authoring process (self-report not in the repo; per
  bias control it was neither requested nor reconstructed — SOURCE.md and
  LIMITATIONS.md were audited as controller-assembled claims, credited only
  where independently verified above).
