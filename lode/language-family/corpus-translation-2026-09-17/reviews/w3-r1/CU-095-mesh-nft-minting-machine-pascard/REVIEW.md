# Senior review — CU-095-mesh-nft-minting-machine × pascard (W3 round 1)

- **VERDICT: ACCEPT** (coverage: accepted; **a6_confirmed: true**) — zero blocking findings in
  all six rubric classes; two non-blocking observations recorded under Class 1/4 below.
- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the Kimi
  allowance was exhausted (fallback law: CLAUDE.md, DEFECT-REMEDIATION-PACKET §2).
- **Date:** 2026-09-27 (review executed 2026-09-28 session); W3 review round 1 (plan T-21).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.pascard`
  (sha256 `62c4d1755b611820a08ac24401448a3cf41c47142142f7f78dd6afa4bf5417c5` — verified).
- **Source of record:** `repositories/MeshJS/mesh/bb18f6138413/packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak`
  (sha256 `b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021` — verified;
  read in full, 161 lines).

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the corpus source — both match the pinned values in
   the ask and the artifact header (artifact `62c4d175…`, source `b77aab8e…`). Companions
   hashed for SHA256SUMS (below).
2. `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-095-mesh-nft-minting-machine/CU-095-mesh-nft-minting-machine.pascard`
   → output `name: MeshNftMintingMachine` / `params: [Context]` / `body: [case]`,
   **exit 0**. Exactly reproduces VERIFICATION.md's pascard record (exit 0, parsed-clean,
   first diagnostic line `name: MeshNftMintingMachine`).
3. Read `src/backend/residual_sc_fragment.mli:136-160` (`minting_exactly_one_token`) and
   `:162-177` (`authority_spent`) — verifies the MintsExactlyOne semantics the LIMITATIONS
   claim (own-policy projection from ScriptInfo, exactly one TokenName at quantity exactly
   one, "Unrelated policies in the same mint Value are allowed and skipped") and the
   AuthoritySpent shape (a frozen TxOutRef occurring among TxInfo.inputs exactly once).
   Also read `src/pascard/v2_teaching_core.ml:666-676`: MintsExactlyOne is enrolled on
   Minting purpose only (PASC-P5-E022 fail-close otherwise) — the artifact is
   `purpose minting`, so the enrollment matches.
4. Register grep `grep -rn "Mints\|TokenName\|AssetName\|OwnPolicy\|Input\|concat\|Bytes\|Datum\b"`
   over `examples/family/contracts/FC0[0-7]*/pascard/*.pascard` +
   `test/family/locked_fc01/family_vesting_claim.pascard` → the only mint/input-adjacent
   accessors in either register are FC04's `Context.Tx.AuthoritySpent(...)` (FC04:5) and
   `Context.Tx.MintsExactlyOne()` (FC04:6); no input-value/policy-scan, input-datum,
   token-name, byte-concat or int-to-bytes form exists anywhere — grounds LIMITATIONS
   bullets 2–5.
5. Read style authorities in full: `sections/pascard.md` (PAS-01..PAS-21), the locked
   exemplar `test/family/locked_fc01/family_vesting_claim.pascard`, FC04, FC05-vault,
   FC06 canonical examples; Phase 8 authority
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   grepped for PasCard sections (nothing contradicting the artifact's forms).
6. Read precedents: accepted W3 minting shells CU-020:82-88, CU-051, CU-137, CU-203,
   CU-227 (pragma-less minting, flat guards), **CU-052:94-108 and CU-092:85-100 (both
   r1-ACCEPT per their w3-r1 dossiers — the case-dispatch-under-minting arrangement with
   `type … = (…);` that CU-095 cites)**, pilot CU-005:37-59 (dead-branch bare accepts, r1
   ACCEPT, the PAS-18 DO form), CU-201 (pilot shell 4 minting).
7. `grep waves/W3-selection.md` → row 6 confirms CU-0095 / Mesh NFT minting machine /
   NFT minting machine / Apache-2.0 / MeshJS/mesh :: the exact source path; the row note
   names plutus_nft.ak as the multi-script split's main — the translated subject.
8. Corpus-tree verification of the "helpers not vendored" claim:
   `find …/plutus-nft -type f` → only validators/{plutus_nft,oracle,oracle_nft}.ak +
   configs/off-chain files; `find … -iname "*vodka*"` → nothing. And
   `aiken-workspace/aiken.lock` pins `sidan-lab/vodka 0.1.1-beta` — the LIMITATIONS'
   provenance claim for the helper pin is accurate.
9. Leakage scan on the body (lines 71-85): no tabs, no Aiken/Haskell tokens, no braces —
   foreign syntax appears only as verbatim source quotations inside the `(** *)`
   provenance header (the FC06/CU-092 header convention). `file` reports ASCII text.

## Class 1 — Fidelity (blocking): PASS

Source policy (plutus_nft.ak:18-41): a minting validator with parameters
`collection_name: ByteArray, oracle_nft: PolicyId` (:18), redeemer `MintPolarity`
(RMint=0, RBurn=1, :13-16), RMint arm = oracle-input singleton gate (:23) + inline-datum
read (:24) + OracleDatum count projection (:25) + asset-name derivation (:26-30) +
`only_minted_token(mint, policy_id, asset_name, 1)` (:31), RBurn arm =
`check_policy_only_burn(tx.mint, policy_id)` (:34), `else(_) { fail }` purpose pinning
(:38-40), plus seven mocktail tests (:43-160). Every element is either translated or
recorded in LIMITATIONS.md (pascard section):

- **RMint expressible leg** — `only_minted_token` → `require Context.Tx.MintsExactlyOne();`
  (.pascard:78). Semantics verified against `src/backend/residual_sc_fragment.mli:136-152`:
  exactly one TokenName under the script's own CurrencySymbol at quantity exactly one,
  policy projected from ScriptInfo. Header claim "every source-accepted tx … satisfies
  MintsExactlyOne" re-derived and true (a source-accepted RMint tx mints exactly
  `[(policy, name, 1)]`, whose own-policy slice is a quantity-1 singleton). The own-policy
  projection matches the source's `policy_id` handler parameter in every deployed
  instantiation (Aiken mint handlers receive the own policy id) — the CU-092/CU-201
  accepted reading.
- **RMint inexpressible legs, all recorded** — oracle-input gate (:23) gapped with the
  correct ground (no input-value/policy-scan accessor — verified by my register grep,
  check 4; AuthoritySpent needs a pinned TxOutRef the source never pins, and fabricating
  one would add a constraint the source does not have — correct refusal, since the gate is
  a value scan, not an outref-membership test); inline-datum read (:24) and OracleDatum
  count (:25) gapped (no input-datum accessor, no minting-purpose datum channel — grep +
  FC04); asset-name derivation (:26-30) gapped (no byte concat / int-to-bytes form —
  grep). None silenced.
- **RBurn leg** — `check_policy_only_burn` (:34) wholly inexpressible (no mint-map or
  negative-quantity form — grep; MintsExactlyOne demands quantity exactly one, so it
  would reject every source-valid burn, i.e. "twist, not translate" as the header puts
  it). Rendered as a dead branch `RBurn: begin accept end` (.pascard:81-83), fail-open,
  recorded in header and LIMITATIONS with the posture explicitly deferred to senior
  review. **Posture confirmed by this review**: PAS-18 requires keeping the constructor
  for ABI position (kept — see below); PAS-19's closing clause assigns posture to review
  when a leg is wholly inexpressible and no reject statement exists (PAS-15(4)); the only
  spellable alternatives (MintsExactlyOne on RBurn, AuthoritySpent with a fabricated
  literal) would each reject source-valid burns or add fabricated constraints. The
  CU-005 (pilot r1 ACCEPT, Bid/Withdraw bare accepts), CU-052 (r1 ACCEPT, both arms bare
  accept) and CU-092 (r1 ACCEPT, `Burn: begin accept end`, same repo MeshJS/mesh) precedents
  carry exactly this pattern. Fail-open confirmed, honestly recorded, not a silence.
- **Redeemer ABI** — `type MintPolarity = (RMint, RBurn);` (.pascard:74) preserves the
  source declaration order (:13-16): RMint=Constr 0, RBurn=Constr 1 (PAS-18). The type
  name is the source's own spelling — maximal traceability.
- **Parameters dropped with disclosure** — `collection_name`/`oracle_nft` (:18) have no
  script-parameter form, no ByteArray/PolicyId types in evidence (PAS-04: field types are
  PaymentKeyHash and Integer only), no datum channel under minting (FC04 has none). The
  PAS-21(3) default (datum relocation) is unavailable, and the placeholder alternative
  exists only for parameters that feed an expressible guard — neither does here (name leg
  and oracle gate are both gapped), so dropping with disclosure rather than inert
  placeholder decoration is the correct application of the convention, and the header
  draws exactly the CU-092 `utxo_ref` distinction. Consistent with accepted CU-052 (no
  consts either).
- **Purpose** — minting preserved end to end (header `purpose: minting`, clause
  `purpose minting`, source mint handler :19; A9). `else(_) { fail }` (:38-40) recorded
  as purpose pinning with no single-purpose analogue — correct.
- **Net acceptance relation** — LIMITATIONS: "strictly weaker than the source on both
  branches - accepts a strict superset, rejects nothing the source accepts; no
  signer/deadline/payment/validity constraints added". Independently re-derived: RMint
  weaker (no oracle gate, no name pin), RBurn weaker (accept-all), nothing the source
  accepts is rejected, no constraints added. Accurate (PAS-19 sentence present and true).
- **Tests** — the seven mocktail blocks (:43-160) recorded as off-chain scaffolding, not
  translated — the canonical-example convention, same as CU-092.

**Non-blocking observation (1):** the per-leg entry says MintsExactlyOne "loses the
asset-name pin", which enumerates one of the two lost conjuncts; the second — whole-mint
exclusivity, proven by `fail_mint_with_mix` (:89-111: a foreign-policy mint alongside the
own-policy singleton is source-rejected but passes MintsExactlyOne per
`residual_sc_fragment.mli:141-142` "Unrelated policies in the same mint Value are allowed
and skipped") — is not separately spelled out in the pascard section (the cabol sibling's
entry does spell it out). It is, however, subsumed and disclosed by the same entry's "the
own-policy projection" (which names the scoping difference) and by the net-relation
bullet "accepts a strict superset". No false claim is made; recorded here for the
controller's awareness, no correction required.

## Class 2 — Surface legality (blocking): PASS

- Shell (.pascard:71-75): `program MeshNftMintingMachine;` / `params Context` /
  `purpose minting` / `type MintPolarity = (RMint, RBurn);` / `begin … end.` — exactly
  PAS-17 shell 2 (params before purpose, no era clause, optional `type` in that slot),
  the pragma-less canonical minting shell of the ask's W3 note (accepted
  CU-020/CU-137/CU-203/CU-051/CU-227 flat shapes; CU-052/CU-092 with the type+case
  composition). No `plutus v3` pragma, no `uses` — the known v3-pragma-plus-mint-forms
  grammar failure is not present.
- Case dispatch (.pascard:76-84): `case Context.Redeemer of` with bare constructor
  labels and `begin…end` branches — the PAS-06/FC05:15-26 form, punctuation exact
  (non-final `end;` at :80, final bare `end` at :83, case-closing bare `end` at :84,
  program `end.` at :85). Exhaustive over the declared enum. Under `purpose minting`
  this composition is directly precedented by r1-ACCEPTed CU-052:94-108 and
  CU-092:85-100 (CU-020's flat alternative is a choice, not a legality rule).
- Mint form: `require Context.Tx.MintsExactlyOne();` is FC04:6 verbatim (PAS-11); the
  guard style (`require …;` + final bare `accept`) is PAS-07; enrollment on minting
  purpose confirmed in `src/pascard/v2_teaching_core.ml:666-676`.
- Nothing from the dossier-only list (PAS-15): no reject, no if/then, no loops, no
  functions, no Value ops, no typed params/var section, no module scaffolding; nothing
  spliced from the locked register (no shell hybridization — the PAS-17 systematic
  failure mode). Leakage scan clean (check 9).

## Class 3 — Idiomaticity (quality): PASS

Reads like FC04's mint guard composed into FC05/FC06's enum+case dispatch — the same
composition as accepted CU-052/CU-092, i.e. the campaign's established minting
convention. Naming per PAS-14: `MeshNftMintingMachine` derived from the unit slug
(cf. `MeshGiftCard` for CU-092-mesh-gift-card), PascalCase type `MintPolarity` (the
source's own type name), bare labels `RMint`/`RBurn` matching the source constructors
verbatim. Header comment carries strategy + ABI + gaps + net relation per the
FC06/CU-020/CU-092 convention. No non-idiomatic-but-legal constructs; no rewrite
suggestions.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the pascard sections of SOURCE.md and LIMITATIONS.md audited:

- Both `residual_sc_fragment.mli` semantics claims verify (own-policy projection /
  quantity-exactly-one / unrelated-policies-skipped at :136-152; AuthoritySpent
  frozen-outref-exactly-once at :162-168).
- "No input-value/policy-scan accessor", "no input-datum read", "no datum decode under
  minting", "no byte concat or int-to-bytes form" — all verified by my register grep
  (check 4).
- The vodka/mocktail "not vendored in the corpus tree" claim — verified by find
  (check 8); the aiken.lock pin `sidan-lab/vodka 0.1.1-beta` matches the LIMITATIONS
  text verbatim; the helper-semantics grounding in the seven in-file tests (citing
  :89-111 and :125-160) checks out against the source — those line ranges are the mix
  and burn tests.
- "Parse gate not run - forbidden by the work order; … controller verifies" — consistent
  with VERIFICATION.md's controller-run record, which I reproduced exactly (check 2).
  Not fabricated.
- Net acceptance relation re-derived and accurate (Class 1); the header repeatedly
  flags strict weakness on both branches — no overstatement anywhere.
- SOURCE.md pascard section: artifact path, header purpose minting, provenance — all
  verified.

**Non-blocking observation (2):** the header cites CU-052/CU-092 as precedent; at
authoring time those were same-wave siblings (not yet reviewed). Both are now r1-ACCEPT
(verified in their w3-r1 dossiers), so the citation is retrospectively valid, and every
shared form is independently sanctioned by FC04/FC05/FC06 + PAS-17(2)/PAS-06 anyway —
the verdict does not rest on the citation.

## Class 5 — License/provenance (blocking): PASS

Header (.pascard:1-13) carries all A1 fields: unit-id CU-095-mesh-nft-minting-machine,
corpus-row CC-0095, repo MeshJS/mesh, pin bb18f613…, source path, source sha256
(verified by me), license Apache-2.0 (matches W3-selection row 6; no GPL/AGPL concern,
A8), purpose minting, base commit 2c2700dc…, date 2026-09-27, lane
`w3-cu-0095-pascard` (W3 unit-based convention, PAS-21(2), matching sibling
CU-092's `w3-cu-0092-pascard`). `reviewer: queued (a senior review is pending; you never
self-accept)` is correct for round 1 — this artifact has not been through an earlier
review round (the ask's rule: `queued` unless already reviewed); the parenthetical gloss
is the accepted W3 sibling token (identical in CU-020:80, r1 ACCEPT).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md (pascard section) records the mechanical gate via
`_build/install/default/bin/pascard`, exit 0, mechanical state parsed-clean, first
diagnostic `name: MeshNftMintingMachine`. I ran the gate myself (check 2): exit 0,
output `name: MeshNftMintingMachine` / `params: [Context]` / `body: [case]` — exact
match. The clean parse is expected and legal here: the artifact is a route-register
artifact (PAS-17 shell 2 + FC00–FC07 forms), which the style guide's parse-gate note
says parses on today's route; per the review ask I judged A3 by sanction rather than by
route acceptance, and every form is sanctioned (Class 2).

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned (route
register: FC04:6, FC05:15-26, FC06:14 forms + PAS-01/03/04/06/07/11/14/17(2)/18; the
accepted W3 minting convention CU-052/CU-092/CU-020/CU-051/CU-137/CU-203/CU-227), and
there is no parse failure to reproduce — the route accepts the artifact and the clean
parse is logged in VERIFICATION.md and was reproduced here. Per the verdict law, this
ACCEPT is plain acceptance (not accepted-pending-route; that posture applies only when
the route rejects).

## What I did NOT check

- The unit's four sibling-language artifacts (.cabol/.abas/.karda/.clog) and their
  LIMITATIONS/VERIFICATION sections — out of scope for this per-artifact pascard review
  (their sections were read as context only, never as proof).
- Any dune/make build (forbidden by the ask); the parse gate used the prebuilt
  `_build/install/default/bin/pascard` binary as directed.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — hard law, not read; lane-id consistency
  was asserted only against the sibling W3 artifacts' headers.
- SOURCE.md's controller-level "120/120 provenance_ok" prelude — not per-artifact
  auditable; this unit's own sha256 chain was verified independently instead.
- The vodka helper implementations themselves (not vendored anywhere on this machine);
  their semantics matter only to already-gapped legs, and the artifact's readings are
  grounded in the hashed source's own tests, which I read.
- No corpus code was executed; the corpus root was read only.
