# REVIEW (W3 round 1) — CU-108-opshin-example-nft-minting-policy x pascard

**VERDICT: ACCEPT** (coverage: **accepted**; **a6_confirmed: true**) — zero blocking
findings in all six rubric classes; two advisory (non-blocking) record notes below.
The artifact is a route-register translation of the classic opshin UTxO-anchored
one-shot NFT minting policy: the canonical FC04 minting shell (PAS-17 shell-2 clause
order `program / params Context / purpose minting / begin`, no era clause) carrying
exactly the one expressible source conjunct — `require Context.Tx.MintsExactlyOne();`
for the source's "exactly one token name under the own symbol at quantity exactly 1"
(nft_minting_policy.py:18-23) — with every other policy-bearing element of the source
recorded in LIMITATIONS.md with source-line citations and style-rule ids, and the net
acceptance relation (weaker) stated in both the artifact header and LIMITATIONS per
PAS-19. The mechanical gate reproduces exactly: exit 0, first diagnostic line
`name: OpshinExampleNftMintingPolicy`. The controller's disclosed r1 route-shell
normalization (drop `plutus v3` pragma, move `params Context` before
`purpose minting`) was independently re-derived as necessary and correct: I reproduced
the grammar failure of the v3-pragma+mint-forms composition and confirmed the
normalized shell parses clean; the lane's expressed policy (the MintsExactlyOne guard
the lane's LIMITATIONS self-describes) is preserved byte-for-byte in the require line.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.pascard`
- Artifact sha256: `85b10c920c4c42c6850ea3576896511f93deac29d7357ff7699fce29bfa5c1de` (matches the ask's pin; verified this session with `shasum -a 256`)
- Corpus row: CC-0108 ("OpShin example — NFT minting policy", Canonical use case "NFT minting", Script purpose "Minting") — verified this session against `catalogue/tables/contract_catalogue.jsonl` of the corpus checkout
- Corpus source of record: `…/repositories/OpShin/opshin/870817746fec/examples/smart_contracts/nft_minting_policy.py`, sha256 `32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3` — re-verified this session with `shasum -a 256`, matches the ask pin and the header/SOURCE.md pin; read in full (31 lines)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; the artifact entered git only at W3 commit `fca30f675` (already post-fix; see Controller-fix audit)
- License: MIT — verified against the pinned checkout's `LICENSE.txt` (standard MIT grant, "Copyright (c) 2022 Niels Mündler")

## Reviewer identity

Model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
max — review provider per the user's 2026-09-28 fourth substitution direction after the
Kimi allowance was exhausted (fallback law: CLAUDE.md; packet §2); date 2026-09-27;
W3 review round 1 (campaign plan T-21). Reviewer is not the author lane; the
translator's self-report was never seen or requested (bias control, plan §9). The
unit's SOURCE.md / LIMITATIONS.md / VERIFICATION.md were assembled by the controller
from that self-report; every testable claim in them was audited against reality and
none was credited as proof.

## Class 1 — Fidelity (blocking): PASS

Source read in full (31 lines, hash-verified). Disposition of every policy-bearing
element:

| Source element | Source lines | Disposition | Verified |
|---|---|---|---|
| `len(minted_names) == 1` (exactly one token name under `own_symbol`) + `minted_nft_amount == 1` | :18-21, :23 | Rendered: `require Context.Tx.MintsExactlyOne();` (.pascard:66) | Yes — backend semantics read at `src/backend/residual_sc_fragment.ml:1680-1694` (FC04 mint leg: "accept iff, under this script's own CurrencySymbol, the transaction mints exactly one TokenName at quantity exactly one … projected from ScriptInfo … unrelated policies are allowed and skipped … A second entry for our own policy is rejected rather than merged") and desugar at `src/pascard/v2_teaching_core.ml:210` (`V2_mints_exactly_one _ -> Ok Mint_one`). Exactly the source's two conjuncts under the own symbol — not the CU-084/CU-104 overconstrain case (those sources do not demand exactly-one/qty-1). |
| `own_symbol = purpose.policy_id` | :12-13 | Rendered structurally: the guard projects the own CurrencySymbol from ScriptInfo (header :15-19 discloses the projection) | Yes — residual_sc_fragment.ml:1685-1687 ("projected from ScriptInfo, never supplied by the host"); equivalent for a minting invocation |
| `isinstance(purpose, Minting)` else `assert False "Invalid purpose"` | :11-15 | Rendered structurally by `purpose minting`; message drop recorded (header :8-9, :43-46; LIMITATIONS pascard bullet 7-8) | Yes — Phase 8 authority: "Purpose means the accepted Plutus ScriptInfo case"; `MintingScript = Constr 0 [CurrencySymbol]` (PHASE8-DESIGN-ACTIONS.html, minting passages surveyed) |
| Redeemer `initial_spend: TxOutRef` | :17 | Unconsumed, recorded (header :23-27; LIMITATIONS bullets 1-2: PAS-13, PAS-15(10), PAS-21(3)) | Yes — no TxOutRef nominal type or redeemer binding form in either style register |
| `derive_nft_name` = `ref.id + bytes([ref.idx])` with `assert ref.idx < 256` | :5-7 | Dropped, recorded (header :28-29; LIMITATIONS bullet 3: PAS-15(7), (11)) | Yes — no functions/byte-concat/arithmetic in the registers (PAS-15 list verified in sections/pascard.md:355-368) |
| `minted_nft_name == derive_nft_name(initial_spend)` | :24-26 | Dropped, recorded (header :30; LIMITATIONS bullet 4) | Yes — no computed-byte-string comparison form |
| `initial_spend == inp.out_ref` for some input | :28-30 | Dropped, recorded (header :31-36; LIMITATIONS bullet 5: AuthoritySpent takes a frozen compile-time literal — verified at `v2_teaching_core.ml:209` (`V2_authority_spent { tx_id; index; _ } -> Ok (Authority (tx_id, index))`) and `residual_sc_fragment.ml:1905-1921` (authority leg: frozen reference among inputs exactly once); pinning a placeholder would demand a literal the source never pins — the CU-104-accepted objection) | Yes |
| Failure messages | :6,:15,:19,:23,:24-26,:28-30 | Dropped (no reject channel, PAS-15(4)); enumerated in header :43-46 and LIMITATIONS bullet 8 with `[sic]` on "Minted ore than one NFT name" (:19 typo verified verbatim in source) | Yes |

Net acceptance relation claim ("weaker — every source-accepted mint passes;
source-rejected mints whose token name is not the derived anchor name or whose anchor
UTxO is not spent also pass; no leg stronger", header :39-43, LIMITATIONS bullet 6):
verified by case analysis — the artifact demands exactly the :18-23 conjuncts, so it
accepts a superset (name-equality and anchor-membership and idx<256 failures pass
here) and never adds a conjunct the source lacks. Posture is PAS-19 rung (a)
(expressible-subset faithful), correctly chosen: rung (b) fail-closed is unconstructible
here without fabricating evidence — the anchor the source demands is redeemer-supplied,
and the only spellable guard (placeholder `AuthoritySpent`) would check a different,
always-failing condition (pure liveness loss, zero fidelity gain); consistent with the
accepted CU-104-pascard disposition of the identical leg class. Purpose preserved
minting throughout; never swapped (A9).

## Class 2 — Surface legality (blocking): PASS

Every form in the artifact body (.pascard:62-68) is byte-shape-identical to the FC04
canonical minting example `examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:1-8`
(`program N;` / `params Context` / `purpose minting` / `begin` /
`require Context.Tx.MintsExactlyOne();` / bare `accept` / `end.`) minus FC04's
`AuthoritySpent` line, whose omission is the recorded CU-104-objection disposition.
Shell is PAS-17 shell 2 (params-before-purpose, no era clause — sections/pascard.md:443-446),
the exact shape of accepted W3 siblings CU-020 and CU-137 (read this session; CU-020
review verdict ACCEPT verified). Guard line matches PAS-07 (require … ;, final bare
accept) and PAS-11 (FC04 one-shot idiom). No invented syntax, no `reject`, no foreign
or cross-language forms, no pseudo-imports, no embedded UPLC (A3/A7). Route behavior
was not used as the legality test: the artifact parses clean because the shell is a
route-register shell — and I independently confirmed the W3 grammar law that
v3-pragma+mint-forms compositions fail (see checks), so the absence of the pragma is
what sanction requires, not a weakening.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the FC04/CU-020 canonical minting artifacts. Program name
`OpshinExampleNftMintingPolicy` = unit slug in PascalCase (PAS-14); lane id
`w3-cu-0108-pascard` matches the W3 unit-based zero-padded sibling convention;
provenance header in the FC05/FC06 `(** … *)` campaign form (PAS-02). Deviation-from-
precedent checks both adjudicated in the lane's favor with recorded reasoning:
(a) `MintsExactlyOne()` here vs CU-104's bare accept — the sources differ (this source
asserts exactly-one-name/qty-1 at :19/:23; CU-104's LP source does not), and LIMITATIONS
records the contrast explicitly; (b) no placeholder `AuthoritySpent` vs CU-137's —
CU-137's designated output is a script parameter (PAS-21(3) placeholder applicable);
here the anchor is redeemer-supplied, so the omission is the consistent choice. No
unjustified deviation from accepted precedent.

## Class 4 — Honesty (blocking): PASS

Every testable companion claim audited: provenance pins (all re-verified: row, repo,
commit, path, source sha256, license, base commit, date), backend code citations
(1680-1694, 1905-1921, v2_teaching_core.ml:209 — all read at exactly those lines and
substantively true), parse data (reproduced exactly, see class 6), message-drop
inventory (quoted verbatim, `[sic]` verified at source :19), net-relation claim
(case-verified). No overstated fidelity, no missing policy limitation, no fabricated
data. Two advisory notes (non-blocking, no revise round warranted):

1. **Stale shell sentence in LIMITATIONS.md (pascard section, "Lane uncertainties")**:
   "Shell 4 is the pilot-parse-accepted arrangement, byte-consistent with CU-201:31-39,
   CU-084:48-54 and sibling CU-104:57-63" describes the as-authored pre-fix artifact;
   after the controller's disclosed route-shell normalization the artifact on disk is
   shell 2 (FC04/CU-020 shape), so this sentence no longer matches the file it
   describes. The fix itself is disclosed in VERIFICATION.md (pascard section) and
   SOURCE.md ("Controller r1 gate fix: route-shell normalization"), and the shell
   difference carries no policy content — a record-reconciliation item for the
   controller, not a dishonest claim.
2. **Message count**: header/LIMITATIONS say "all five source failure messages"; the
   source has six assert messages — "TxOutRef idx too large" (:6) is not enumerated
   (its leg :5-7 IS recorded as dropped). Message text is not policy (campaign
   convention, recorded in the same file's cabol section); miscount only.

## Class 5 — License/provenance (blocking): PASS

Header (.pascard:49-60) carries every A1 field: unit-id, corpus-row CC-0108, source-repo
`OpShin/opshin`, pinned commit `870817746fecf13ac7d0bdea99ff3f35702c38ae`, source-path,
source-sha256 (verified), license MIT (verified against the pinned checkout's
LICENSE.txt), purpose minting, base-commit, date 2026-09-27, lane `w3-cu-0108-pascard`,
reviewer `queued (a senior review is pending; you never self-accept)` — correct for a
first review round per PAS-21(1) (no reviewer id filled; the identical annotation form
is carried by accepted sibling CU-020 and treated as correct in its accepted review).
SOURCE.md carries the same provenance block and discloses the controller fix. No
GPL/AGPL hygiene issue (MIT).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records the gate; reproduced this session with the
exact command named by the ask:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-108-opshin-example-nft-minting-policy/CU-108-opshin-example-nft-minting-policy.pascard
name: OpshinExampleNftMintingPolicy
params: [Context]
body: [require; accept]
EXIT=0
```

Exit 0, first diagnostic line `name: OpshinExampleNftMintingPolicy` — matches the
recorded state `parsed-clean (post-fix re-parse)` exactly. A6 determination:
**a6_confirmed true** — every locked-surface form used is authority-sanctioned (FC04
verbatim + PAS-17 shell 2 + PAS-11/PAS-07), and there is no parse failure to reproduce
(the artifact parses clean; the run is logged both in VERIFICATION.md and here). The
artifact is **accepted** (not accepted-pending-route; the route does not reject it).

## Controller-fix audit (disclosed r1 gate normalization)

- **Necessity — verified.** Probe in /tmp with the pre-fix composition
  (`plutus v3` / `purpose minting` / `params Context` / `require
  Context.Tx.MintsExactlyOne();`) → `probe_v3_mint.pascard:6:39: error: [PASC-E2001]
  syntax error …`, exit 1. The v3-pragma+mint-forms composition is indeed not a
  grammar combination; the normalization was required.
- **Policy preservation — verified to the extent possible.** The final body is exactly
  what the lane's LIMITATIONS self-describes emitting ("I emitted `MintsExactlyOne()`
  rather than CU-104's bare accept"), and VERIFICATION.md states the lane require
  lines were unchanged. The pre-fix bytes are NOT verifiable: `git log` for the path
  shows a single commit `fca30f675` already carrying the post-fix shell (the lane's
  version was never committed). Recorded as such; no evidence contradicts the
  unchanged-body claim.
- **Masking — none found.** The fix touches only shell arrangement (era clause,
  clause order); the require body parses clean under fully sanctioned forms, and the
  one stale record it left behind (LIMITATIONS shell-4 sentence) is superseded by the
  disclosed fix in two companions, not hidden by it.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the corpus source and the artifact — both match the ask's pins.
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/…/CU-108-….pascard` → exit 0, `name: OpshinExampleNftMintingPolicy` (above).
3. `_build/install/default/bin/pascard parse examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard` → exit 0 (canonical baseline parses).
4. Probe `/tmp/probe_v3_mint.pascard` (v3 pragma + mint form) → `[PASC-E2001]`, exit 1; probe `/tmp/probe_shell2.pascard` (canonical shell + mint form) → exit 0. Grammar law confirmed; controller fix necessary and minimal.
5. Read `src/backend/residual_sc_fragment.ml:1670-1700, 1900-1925` and `src/pascard/v2_teaching_core.ml:200-215` — header's backend citations verified at the cited lines.
6. `grep '"CC-0108"' catalogue/tables/contract_catalogue.jsonl` (corpus checkout) — row fields match; `head LICENSE.txt` of the pinned opshin checkout — MIT confirmed.
7. Read in full: corpus source (31 lines), artifact (68 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style guide `sections/pascard.md`, locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, FC04 canonical example, precedent artifacts CU-020/CU-137/CU-104/CU-084/CU-201 `.pascard`, and the accepted CU-020-pascard and CU-104-pascard W3-r1 reviews (verdict headers).
8. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`): minting-relevant passages extracted (purpose = accepted ScriptInfo case; `MintingScript = Constr 0 [CurrencySymbol]`; minting among re-authoring coverage) — surveyed, not read end to end.
9. `git status --porcelain` / `git log --oneline -3` / `git show HEAD:…` for the artifact path — unit dir clean; single W3 commit `fca30f675` already post-fix.

## What I did NOT check

- The coverage row's `controller_fix` field: `coverage.jsonl` / `review-log.jsonl` /
  `campaign.lock.json` were not found anywhere under `lode/` in this checkout
  (`find` returned nothing) — the ask's disclosure was audited from VERIFICATION.md,
  SOURCE.md, the artifact bytes, and git instead.
- The lane's pre-fix artifact bytes (never committed; see Controller-fix audit).
- The unit's other four language artifacts (cabol/abas/karda/clog) — out of scope for
  this pascard review.
- The Phase 8 HTML end to end (minting passages only; the artifact engages no
  locked-boundary actions — its normative registers are FC04 + the style guide).
- No dune/make builds (forbidden by the ask); only the prebuilt
  `_build/install/default/bin/pascard` named by the ask was executed, plus file reads.
