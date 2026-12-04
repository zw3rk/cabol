# Senior review — W3 r1 — CU-095-mesh-nft-minting-machine × cabol

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, packet §2).
- **Date:** 2026-09-27 (review executed 2026-09-28 session).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Round:** W3 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.cabol`

## VERDICT

**ACCEPT** (recommended coverage state: `accepted-pending-route`; **a6_confirmed: true** —
every locked-surface form used is authority-sanctioned and the pre-lock parse rejection
is reproduced and logged below).

No blocking findings. Three non-blocking precision notes (N-1..N-3) and one resolved lane
uncertainty (U-1) are recorded for the ledger; none requires a revise round.

## Checks run (all executed in this review session)

1. `shasum -a 256` on the artifact →
   `8129c9a32c5513c1997ef4c1ec786a0735b23d41c629d4488ccc5eef157303d2` — matches the ask's pin.
2. `shasum -a 256` on
   `…/repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak`
   → `b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021` — matches the ask's
   source-of-record pin. Read the file IN FULL (161 lines).
3. Read the workspace siblings `validators/oracle.ak` (283 lines) and
   `validators/oracle_nft.ak` (116 lines) to audit the banner's collateral claims.
4. `python3` JSON over `plutus.json`: validator titles and the
   `plutus_nft/MintPolarity` schema →
   `RMint = constructor index 0, fields []` / `RBurn = constructor index 1, fields []`;
   title `plutus_nft.plutus_nft.mint`.
5. `grep aiken.lock aiken.toml` → `sidan-lab/vodka` pinned at `version = "0.1.1-beta"` —
   matches the banner's helper-semantics pin claim.
6. Probe-catalogue audit in `src/cps/transform.ml` (read, not executed):
   `value-of-input-asset` takes `(N : Integer, policy, name)` with literal index
   (transform.ml:2711-2713 arity error, :3608-3612 dispatch); `value-of-mint-asset` is a
   per-`(policy, name)` lookup (:2715-2719); `read-input-datum-field-{int,bytes,data}`
   find the FIRST spending input at a supplied **script-hash** with a literal field index
   (:2823-2900); `integer-to-bytestring`/`cons-bytestring` are binary-encoding /
   single-byte-prepend primops (:3604, :3606). No mint-map enumeration or policy-only
   input census probe exists in the CALL table (:3604-3641) — the artifact's five
   expressibility-gap claims are each mechanically corroborated.
7. Phase 8 authority: read `LD-C1`, `LD-C3`, `LD-C5`, `FAM-1`, `FAM-2` from
   `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`.
8. Style authorities read: `sections/cabol.md` (CBL-01..CBL-30), the byte-locked exemplar
   `test/family/locked_fc01/family_vesting_claim.cabol`, and the FC04 canonical minting
   header (`examples/family/contracts/FC04-*/cabol/ref.cabol:1-19`).
9. **Parse gate reproduced** (the exact command the ask names, from
   `/Users/angerman/Projects/zw3rk/cabol`):
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.cabol`
   → **exit 1**; first diagnostic line
   `…CU-095-mesh-nft-minting-machine.cabol:126:36: … Syntax error` with
   `Error: Unknown keyword '0'` at
   ` 126 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` — the same locked-form
   rejection mode as LOCK (`Unknown keyword '0'` at its `TAG 0` line, style-guide A6
   caveat), and byte-identical to VERIFICATION.md's recorded diagnostic/exit.
10. Fixed-column audit: `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` / `02 TX-INFO` /
    `03 FILLER` lines are byte-identical in layout to LOCK:10-29 (`cat -A` compared);
    division/paragraph names in Area A, sentences in Area B, `*` comments in col 7.
11. Nullary-bind sanction: `src/parser/parser.mly:1638-1642` —
    `WHEN CONSTR tag = INTEGER_LITERAL LPAREN binds = separated_list(COMMA_DELIM, constr_bind) RPAREN`
    uses `separated_list`, which accepts an **empty** bind list; plus campaign precedent
    CU-005 `.cabol:119,129,133` (r1 ACCEPT per CBL-27) and CU-008 `.cabol:242,376`.
12. Corpus registry: `catalogue/tables/contract_catalogue.csv` row CC-0095 (NFT minting
    machine, Script purpose Minting) and
    `licenses/MeshJS/mesh/bb18f6138413/LICENSE.md` → "Apache License / Version 2.0".
13. Sibling precedent: `CU-052-cip-113-programmable-tokens-core.cabol` read in full;
    its w3-r1 review dossier records **VERDICT: ACCEPT** (accepted-pending-route,
    a6_confirmed true) — CU-095 follows that accepted locked-minting shape.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `plutus_nft.ak` (read in full, sha-verified) is traced:

| Source element (line) | Artifact disposition | Verified how |
|---|---|---|
| `when redeeder is {RMint, RBurn}` dispatch (20) | `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` / `WHEN OTHER` (artifact 169-184) | indices verified from `plutus.json` (`RMint` index 0, `RBurn` index 1, both nullary) |
| `expect [auth_input] = inputs_with_policy(inputs, oracle_nft)` (23) | recorded gap (banner 62-71; LIMITATIONS line 10) | no policy-only input probe in the CALL table — `value-of-input-asset` is per-(policy,name) at a literal index; the ""-name-is-convention reading verified against `oracle_nft.ak:18-30` (RMint pins only the spent UTxO ref) and `oracle.ak:42-43` (filter keeps any non-empty name) |
| `InlineDatum(input_datum)` + `OracleDatum {count}` (24-25) | recorded gap (banner 72-80; LIMITATIONS line 11) | `read-input-datum-field-*` keys on a **script-hash** (transform.ml:2823+); the auth input is credentialed by `oracle.ak` while the parameter is `oracle_nft`'s policy id — different scripts; `count` unreachable |
| asset_name concat (26-30) | recorded gap (banner 81-88; LIMITATIONS line 12) | `collection_name` has no locked spelling (no ByteArray parameter construct); `integer-to-bytestring` is binary, `cons-bytestring` prepends one byte |
| `only_minted_token(mint, policy_id, asset_name, 1)` (31) | recorded gap (banner 89-93; LIMITATIONS line 13) | `value-of-mint-asset` is a per-(policy,name) lookup (transform.ml:2715-2719); no mint-map enumeration/total probe exists |
| `check_policy_only_burn(tx.mint, policy_id)` (34) | recorded gap (banner 94-97; LIMITATIONS line 14) | all-names-under-policy quantifier has no carrier without enumeration |
| `else(_) { fail }` (38-40) | boundary-decode rejection via `MINTING-INFO USAGE DATA TAG 0` (banner 52-56; artifact 154) | LD-C3: "Any constructor, arity, field, or leaf mismatch rejects the validator atomically" |
| params `collection_name`/`oracle_nft` (18) | undeclared with disclosed reasoning (banner 99-107) | relocation impossible (no datum channel under minting); every consumer is itself a gap; identical to the accepted CU-052:91-98 convention (CU-048 also ACCEPT) |
| `policy_id` | `POLICY-SYMBOL` under `MINTING-INFO TAG 0` (artifact 154-155) | ScriptPurpose Mint = Constr 0 [CurrencySymbol]; CU-052:155-156 identical |
| 7 test blocks (43-160) | not translated | off-chain mocktail scaffolding; uniform campaign convention (accepted CU-052 likewise omits them) |

No silent simplification: every leg is either spelled (dispatch, purpose boundary) or in
LIMITATIONS.md. Net acceptance relation stated exactly (reject-all, strictly stronger
than the source — LIMITATIONS line 9). Purpose never swapped: `purpose: minting` in the
header, grounded in the `plutus_nft.plutus_nft.mint` title (verified) and the FC04
`MINTING-POLICY-OF` spelling.

## Class 2 — Surface legality (blocking): PASS

- CBL-01: four divisions in fixed order, closed by `END CONTRACT CU-095-MESH-NFT-MINTING-MACHINE.`
- CBL-02 / LD-C1: fixed columns — LINKAGE lines byte-identical to LOCK's layout (check 10).
- CBL-03: provenance banner in col-7 comments with every A1 field.
- CBL-04: `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` exactly as FC04:5; **no**
  `SCRIPT-PURPOSE.` on the locked tagged LINKAGE (LD-C3 prohibition), purpose stated in
  the banner instead.
- CBL-05: `COMPILER-TARGET. CARDANO-UPLC-V3.`
- CBL-06 / CBL-20: `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / verb-shaped named
  paragraph `VALIDATE-NFT-MINT.`; `CONTRACT-ID` derived from the unit id.
- CBL-09 / LD-C3: tagged positional LINKAGE — `SCRIPT-CONTEXT TAG 0` → `TX-INFO TAG 0`
  with all sixteen V3 TxInfo positions in LOCK order (artifact 126-143), `FILLER USAGE
  DATA.` + `*>` tails, opaque `REDEEMER`, `MINTING-INFO TAG 0` + `POLICY-SYMBOL` as the
  minting twin of LD-C3's `SPENDING-INFO TAG 1`.
- CBL-14/CBL-15: `EVALUATE MATCHING` with `WHEN OTHER` and `END-EVALUATE.`; nullary
  `WHEN CONSTR n ()` sanctioned by parser.mly:1640 (`separated_list` accepts the empty
  list) and by accepted precedent (check 11).
- CBL-07: every branch a `REJECT BECAUSE` with a distinct literal.
- W3 minting-route note (ask): the artifact does **not** compose the teaching route's
  `Context.Tx.MintsExactlyOne`/`Context.Tx.AuthoritySpent` forms with a v3 pragma — it
  uses the CU-052 accepted locked-minting composition (v3 target + FC04 minting header +
  locked tagged LINKAGE). No cross-language leakage, no invented syntax, no dotted paths
  (CBL-12), no C-family operators (CBL-13).

## Class 3 — Idiomaticity (quality): PASS

No non-idiomatic-but-legal constructs requiring rule citations. The reject-all posture
with per-arm proof-naming reason literals is the CBL-28(b) idiom; the banner narrates
policy, helper semantics, gaps, parameter disposition and the net acceptance relation
per CBL-03/CBL-26/CBL-28. Consistent with the accepted CU-052 sibling throughout (same
LINKAGE skeleton, same banner structure, same reviewer token).

## Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (cabol) / VERIFICATION.md audited:
provenance hashes (checks 1-2), MintPolarity indices (check 4), vodka pin (check 5),
probe existence and arity/semantics (check 6), 16-field order (checks 8, 10), parse-gate
record (check 9 — reproduced exactly), purpose grounding (check 4). The six lane
uncertainties are honest disclosures, not overstatements; U-1 (nullary binds) resolves
in the artifact's favor on grammar evidence. Two precision notes below — neither is an
overstated fidelity claim about what the artifact does (both concern source
characterisations whose outcomes do not change the recorded gaps).

- **N-1 (non-blocking, citation precision).** LIMITATIONS.md (cabol) line 14 and banner
  lines 40-43 cite `plutus_nft.ak:125-135` (`success_burn_with_other_minting`) as
  proving `check_policy_only_burn` leaves "other policies unconstrained" — but that test
  mints `-1` twice under the **same** `mock_policy_id(1)`. The corroborating test inside
  the pinned workspace is `oracle_nft.ak:80-90`, which burns under `mock_policy_id(0)`
  and `mock_policy_id(1)` and succeeds. The semantic claim is true; the citation names
  the weaker test. No policy impact: the entire RBurn arm is a recorded gap, so nothing
  in the artifact depends on the cross-policy clause. (The cardalog section of the same
  LIMITATIONS.md discloses exactly this nuance.)
- **N-2 (non-blocking, disclosure precision).** Banner lines 43-45 state flatly that
  `convert_int_to_bytes` is decimal-ASCII; locally this is pinned only at count 0
  (`success_mint` → `"collection (0)"`). The lane's vodka-source fetch (uncertainty 3)
  cannot be re-performed here — vodka is not vendored in the corpus. Immaterial either
  way: the name-construction leg is a recorded gap under binary or decimal encoding,
  and the cabol uncertainty 3 discloses the method ("no line numbers cited for vodka,
  function names only").
- **N-3 (non-blocking, lineage trivia).** Banner line 113 cites "the CU-052 shape" for
  the reject-all posture; CU-052's own banner cites "the CU-001 shape". CU-052's w3-r1
  review verdict is ACCEPT, so the citation is to an accepted sibling — fine as written.
- **U-1 (lane uncertainty 1 — resolved).** Nullary `WHEN CONSTR n ()` binds: sanctioned
  by `src/parser/parser.mly:1640` (`separated_list` accepts zero binds) and attested by
  CU-005 `.cabol:119,129,133` (r1 ACCEPT) and CU-008 `.cabol:242,376`. The uncertainty
  was correctly flagged by the lane and resolves in the artifact's favor.

## Class 5 — License / provenance (blocking): PASS

SOURCE.md and the artifact header (artifact lines 1-12) carry row id CC-0095, repo
MeshJS/mesh, pin bb18f6138413…, source path, source sha256 (re-verified), license
Apache-2.0 (verified against `licenses/MeshJS/mesh/bb18f6138413/LICENSE.md` and the
catalogue row), base commit, date 2026-09-27, lane `w3-cu-0095-cabol`. Reviewer token
`queued (a senior review is pending; you never self-accept)` is the correct form for an
artifact in its first review round (CBL-30(1)).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (cabol) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic `…cabol:126:36: …` — reproduced exactly
(check 9): exit 1, `Syntax error` / `Error: Unknown keyword '0'` at 126:36 on the
`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line, matching LOCK's canonical A6 rejection mode.
The controller's mechanical-state law is satisfied; the record is honest.

## A6 determination

`a6_confirmed = true`: every locked-surface form the artifact uses (`USAGE DATA TAG n`
positional LINKAGE, 16-field TxInfo, FILLER skips, `MINTING-INFO TAG 0` minting twin,
nullary `WHEN CONSTR n ()`, `MINTING-POLICY-OF`) is sanctioned by LOCK, LD-C3, FC04, the
implemented grammar, and accepted campaign precedent (CU-052 ACCEPT); the parse failure
is reproduced and logged above. Recommended coverage state: `accepted-pending-route`.

## What I did NOT check

- Did not fetch `sidan-lab/vodka` 0.1.1-beta helper bodies (not vendored in the corpus;
  the lane's vodka-source cross-check is a self-report I could not re-perform — its
  locally-pinnable content was re-derived from the in-file tests instead).
- Did not audit the unit's non-cabol artifacts (pascard/adabasic/karda/cardalog) — other
  reviewers own those cells; their LIMITATIONS sections were used only as context.
- Did not verify SOURCE.md's campaign-level "120/120 provenance_ok" claim (controller
  ledger statistic; this cell's provenance was independently hash-verified).
- Did not run `dune`/`make` (forbidden by the ask); used the prebuilt
  `_build/install/default/bin/cabol` exactly as the ask instructed.
