# Senior review — W3 r1 — CU-108-opshin-example-nft-minting-policy × adabasic

**Verdict: ACCEPT** (accepted-pending-route per plan A5/A6 — the pre-lock route rejects the locked surface; see §6)
**A6 confirmed: true** (every locked-surface form used is authority-sanctioned; the parse failure is reproduced by this reviewer and logged in VERIFICATION.md)
**Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet §2). Date 2026-09-27 recorded for the campaign; review performed 2026-09-28. Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan T-21).

Artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.abas`
Corpus source of record: OpShin/opshin @ `870817746fecf13ac7d0bdea99ff3f35702c38ae`, `examples/smart_contracts/nft_minting_policy.py` (read in full, 31 lines).

## 1. Fidelity (blocking) — PASS

The source policy has nine policy-bearing elements; every one is traced in the artifact's comment record or recorded in LIMITATIONS.md (adabasic §, lines 36–44):

| Source element (nft_minting_policy.py) | Where recorded |
|---|---|
| `assert ref.idx < 256` (:6) | artifact comment :29 ("ref.idx < 256 asserted"); LIMITATIONS:39 (subsumed by reject-all) |
| `ref.id + bytes([ref.idx])` name derivation (:7, :24-26) | artifact :27-29; LIMITATIONS:39 (inexpressible: helpers, TxOutRef projection, bytestring concat, index-to-byte) |
| Minting-purpose narrowing, `own_symbol = purpose.policy_id`, else `"Invalid purpose"` (:11-15) | artifact :20-23 (message quoted verbatim); LIMITATIONS:36 (purpose gap, ABA-20/LD-A3) |
| Redeemer is raw TxOutRef `initial_spend` (:17) | artifact :20-21; LIMITATIONS:41 (unbound; only LD-A4's variant `SELECT CASE REDEEMER` sanctioned; CU-104 no-relocation pattern) |
| Mint census `len(mint[own_symbol].items()) == 1` (:18-19) | artifact :24-25 (formula quoted); LIMITATIONS:37 |
| Amount `== 1` (:23) | artifact :26; LIMITATIONS:38 |
| Name equals derived name (:24-26) | artifact :27-29; LIMITATIONS:39 |
| One-shot spend: `initial_spend == inp.out_ref` for some input (:28-30) | artifact :30-32; LIMITATIONS:40 |
| No datum schema (redeemer-only policy) | artifact :46-49 ("no USES and no DIM"); LIMITATIONS:42 |

No silent simplification: the artifact is fail-closed (single `REJECT`, artifact:56), states its net relation in its own comment block ("Net relation: this validator accepts nothing. The source accepts a mint only when exactly one NFT is minted under its own symbol, its name is derived from the initial UTxO, and that UTxO is spent in the same transaction.", artifact:51-55 — an accurate summary of the source), and LIMITATIONS:36 states the same net relation ("this validator accepts nothing, which is stronger than the source (reject-all, ABA-22)"). This is ABA-22 rung (b) with the reject-all allowance for a wholly inexpressible policy; every direction is stated. Purpose is preserved as metadata (`purpose: minting`, artifact:8) with the SPENDING boundary recorded as the first gap — the exact pattern of the pilot-accepted CU-201 (`CU-201-nft-mint.abas:8,18,43`). No purpose swap.

## 2. Surface legality (blocking) — PASS

Every form in the artifact is sanctioned by the locked fixture (`test/family/locked_fc01/family_vesting_claim.abas`, sha256 verified below) or the Phase 8 authority (LD-A3/LD-A4):

- `CONTRACT FamilyOpshinNftMinting` — fixture:1; ABA-01/ABA-17.
- `TARGET PlutusV3` — fixture:2; ABA-03 DO (locked spelling). The route's diagnostic "TARGET requires a dotted target name" is the pre-lock route demanding the FC04-style `Cardano.PlutusV3` spelling that ABA-03 lists as DON'T — the artifact correctly does not appease it.
- `VALIDATOR MintNft` + indented `SPENDING CONTEXT Ctx` — fixture:5-6; ABA-04. Verified in the authority HTML: the LD-A3 "AdaBasic LOCKED" block contains exactly this shape.
- Apostrophe comments — fixture:9; LD-A3 ("AdaBasic comments start with apostrophe or REM; the CABOL `*>` marker is rejected" — passage located in the authority HTML).
- `REJECT "…"` — ABA-06; LD-A4 supplemental example `REJECT "refund is unavailable"` located verbatim in the authority HTML.
- `END VALIDATOR` / `END CONTRACT` — fixture:14-15.
- No `USES` — legal (ABA-01 `USES*`; source defines no datum schema; recorded in LIMITATIONS:42).

No invented syntax; no cross-language leakage (no `*>`, `{…}`, `%`, `//`, no `WITH` nesting, no `MATCH`); no `MINTING CONTEXT` by analogy — ABA-20 table row 1 forbids it, confirmed by reading the pre-lock FC04 example (`examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas:3` uses `VALIDATOR MintOneShot MINTING`, which the guide classifies as pre-lock only). The W3 minting-shell note in the review ask (Context.Tx.MintsExactlyOne / AuthoritySpent under the canonical minting shell) concerns the teaching-route languages' forms; this adabasic artifact uses none of them, which is the correct disposition for this language. ABA-19 one-surface discipline holds throughout.

## 3. Idiomaticity (quality) — PASS

- ABA-17 naming: `FamilyOpshinNftMinting` (Family + unit phrase, PascalCase), `MintNft`, `Ctx`; keywords uppercase.
- ABA-18 layout: apostrophe comments, one statement per line, four-space indent; byte-checked (0 tabs, 0 CR, single trailing newline).
- Header key spelling lowercase (`unit-id:`, `corpus-row:`, …) is uniform across every precedent read — pilot-accepted CU-017 (`:1-12`) and CU-201 (`:1-12`), same-wave CU-104 (`:1-12`) — and ABA-02 declares the keys "campaign metadata convention … not language syntax". Consistent with campaign convention; no finding.
- Comment block inside the validator and header immediately before `CONTRACT` match CU-104/CU-201 exactly. CU-201 carries a blank line after the header and CU-108/CU-104 do not — cosmetic divergence, no rule violated (ABA-02 requires the block immediately before `CONTRACT`), and LIMITATIONS:46 discloses it. Not a finding.
- Single `REJECT` for a single-body policy matches CU-104/CU-201; CU-017's REJECT ladder (read at `:40-70`) is the multi-redeemer shape and does not apply to this redeemer-less-variant source.

No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic §) / VERIFICATION.md audited:

- Net-relation claim ("this validator accepts nothing, which is stronger than the source") — true from the artifact body: single `REJECT` (artifact:56), no `ACCEPT` path.
- "locked surface sanctions only SPENDING CONTEXT (ABA-20, LD-A3)" — verified against the style guide's ABA-20 table and the authority HTML (the locked AdaBasic block shows only `SPENDING CONTEXT`).
- Per-leg inexpressibility claims — each consistent with the sanction set: ABA-08 (context exposes only the declared interface; no mint/inputs), ABA-20 (no redeemer binding beyond LD-A4's `SELECT CASE REDEEMER`; no iteration; no functions; no constant/literal spellings per ABA-16/FAM-2, whose "never hashes a label to invent an identity" passage was located in the authority HTML).
- "No USES/DIM: the source defines no datum schema" — true; the source is redeemer-only (source:17).
- "REJECT message text is campaign-authored, not a source string" — true ("nft mint policy cannot be verified on this surface" appears nowhere in the source).
- VERIFICATION.md adabasic entry — reproduced exactly by this reviewer (§6 below).
- Header/source sha256, commit, path — verified by my own `shasum -a 256` (§Checks).
- Wording note (non-blocking): LIMITATIONS:43 says "source assert messages are recorded descriptively in the comment block"; the comment block quotes one message verbatim ("Invalid purpose", artifact:23) and describes the policy content of the others, and LIMITATIONS:46 separately flags the source's typo'd message as "described rather than quoted; not load-bearing". Read as policy-content description the claim is accurate; no verbatim quoting is claimed anywhere. No overstated fidelity, no missing limitation, no fabricated verification data.

## 5. License/provenance (blocking) — PASS

Header (artifact:1-12) carries: row id (`corpus-row: CC-0108`), repo (`OpShin/opshin`), pin (`870817746fec…`), path (`examples/smart_contracts/nft_minting_policy.py`), source sha256 (verified: `32b8598…`), license (`MIT`, matching the corpus row), base commit (`2c2700dcc…`), date (`2026-09-27`), lane (`w3-cu-0108-adabasic`). `reviewer: queued` is correct — this is the artifact's first review round, so the queued-plus-reviewer-id form does not apply yet. SOURCE.md mirrors all fields. No GPL/AGPL hygiene issue (MIT).

## 6. Parse evidence (blocking) — PASS; A6 confirmed

VERIFICATION.md (adabasic §) records: command `dune exec adabasic -- parse <artifact>` (via `_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`, diagnostic `…CU-108-opshin-example-nft-minting-policy.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name`.

Reproduced by this reviewer (exact command and output):

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.abas   # from /Users/angerman/Projects/zw3rk/cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.abas:14:1: [ABAS-E2101] TARGET requires a dotted target name
exit=1
```

Identical exit code and first diagnostic (line 14:1 is `TARGET PlutusV3`, confirmed by direct line read). The rejection sits on the locked `TARGET PlutusV3` spelling — the A6 pattern, not a defect: the form is fixture-sanctioned (fixture:2) and the failure is both reproduced and logged. Since every locked-surface form the artifact uses is authority-sanctioned (§2) and the failure is reproduced and logged, **a6_confirmed = true**; the artifact qualifies for `accepted-pending-route`.

## Checks run (all by this reviewer, this session)

1. `shasum -a 256` artifact → `f439619fffe0a71be8cc992a95ac92d1b02c4fc889a17f40479825234a340473` (matches the ask).
2. `shasum -a 256` corpus source → `32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3` (matches pin; source read in full, 31 lines).
3. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (matches style-guide pin).
4. Read artifact in full (58 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. Read style guide `sections/adabasic.md` in full; read locked fixture in full; read FC04 `adabasic/port.abas`.
6. Read precedents: CU-201 `.abas` (full), CU-104 `.abas` (full), CU-017 `.abas` (header + REJECT ladder region).
7. Parse reproduction (§6): exit 1, identical diagnostic.
8. Phase 8 authority HTML text-extraction (python3 over `PHASE8-DESIGN-ACTIONS.html`): located LD-A3/LD-A4/FAM-1/FAM-2 action rows, the locked AdaBasic block (SPENDING-only fixture shape), the `REJECT "refund is unavailable"` supplemental example, the apostrophe/REM-vs-`*>` rule, "The compiler never manufactures a branch", FAM-2's no-label-hashing rule, and the ScriptContext/ScriptInfo wire facts (MintingScript = Constr 0 [CurrencySymbol] — confirming the minting purpose exists on the wire while no AdaBasic minting-context spelling is sanctioned).
9. Byte hygiene: 0 tabs, 0 CR bytes, 58 lines, single trailing newline (python3 byte count).

## What I did NOT check

- SOURCE.md's campaign-level claims ("Controller pre-resolved and hash-verified provenance; each lane re-verified independently (120/120 provenance_ok)", T-19 wave selection) — campaign-wide statements not testable from this unit's files; they are not per-artifact fidelity claims.
- No `dune build` / `make` (forbidden by the ask); the existing `_build/install/default/bin/adabasic` binary was used as found (symlink into the default build tree, dated Sep 28 02:09).
- The Phase 8 HTML was not read line-by-line in full; the passages bearing on AdaBasic surface sanction were extracted and read.
- Sibling-language artifacts in the unit dir (.cabol/.pascard/.karda/.clog) are outside this review's scope (adabasic cell only); the pascard controller gate-fix note in VERIFICATION.md/SOURCE.md was read but not adjudicated here.
- No semantic execution/compile route was run (none exists for the locked surface; not part of the A5/A6 gate).
- The translator's self-report is not in the repo and was neither requested nor reconstructed; SOURCE.md/LIMITATIONS.md claims were audited against reality as above and credited none of them as proof.

## Findings

None blocking. Two informational notes, no action required:

- **[info, honesty wording]** LIMITATIONS:43 "source assert messages are recorded descriptively in the comment block" — accurate in substance (one message quoted verbatim, the rest's policy content described), and LIMITATIONS:46 separately discloses the typo'd message handling; no verbatim-quoting claim is made anywhere.
- **[info, idiomaticity]** No blank line between the header block and `CONTRACT` — matches same-wave CU-104; pilot CU-201 has one. Cosmetic; ABA-02 requires the block immediately before `CONTRACT`, which this satisfies literally.

## Verdict

**ACCEPT** — zero findings in all six rubric classes. The artifact may be recorded `accepted-pending-route` (a6_confirmed = true; the pre-lock route rejects the locked `TARGET PlutusV3` spelling, reproduced and logged).
