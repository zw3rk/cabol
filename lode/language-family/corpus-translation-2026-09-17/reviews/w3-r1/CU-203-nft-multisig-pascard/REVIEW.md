# REVIEW — CU-203-nft-multisig x pascard (W3 round 1)

**Verdict: ACCEPT** — zero findings in all six rubric classes. a6_confirmed = true.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2).
- **Date:** 2026-09-27 (review executed 2026-09-28).
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- **Wave/round:** W3 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.pascard`
  (69 lines; sha256 verified below).
- **Corpus source of record:** repo `lley154/helios-examples`, commit
  `186166e1a8dff66b1ddc6a064bc28f322e57150d`, path `nft-multisig/pages/index.tsx`
  (353 lines, read in full; sha256 verified below).

Per bias control (plan §9) the translator's self-report was not requested or
reconstructed; SOURCE.md/LIMITATIONS.md were treated as claims to audit, not proof.

---

## Checks run (all executed in this review session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and on the local corpus source —
   both match the ask's expected digests exactly:
   - artifact `634d86ee4e8aee9b4dd2e7ad095b5b7473e755046900b6a2f4d9fb3111a842b8`
   - source `a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758`
2. Full read of `nft-multisig/pages/index.tsx` (353 lines) — every line-number
   citation below was checked against it.
3. Full read of the artifact (69 lines) including header block and body.
4. Hex-literal length measurement on artifact lines 59-67
   (`awk | grep -o | length`): buyer/seller consts 56 hex, admin const 56 hex
   (byte-identical to `index.tsx:144`), AuthoritySpent txid 64 hex.
5. Parse gate reproduced with the exact command the review ask names:
   `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-203-nft-multisig/CU-203-nft-multisig.pascard`
   → output `name: NftMultisig` / `params: [Context]` /
   `body: [require; require; require; require; require; accept]`, **exit=0**.
   (Binary present as symlink `_build/install/default/bin/pascard ->
   ../../../default/src/pascard/pascard_main.exe`; no build was run — none was
   needed.)
6. Style-authority reads: `sections/pascard.md` (all rules PAS-01..PAS-21),
   locked exemplar `test/family/locked_fc01/family_vesting_claim.pascard`,
   canonical `examples/family/contracts/FC02-hello-owner/pascard/port.pascard`,
   `FC03-multisig-threshold/pascard/port.pascard`,
   `FC04-nft-mint-one-shot/pascard/port.pascard`; Phase 8 authority
   `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   grepped for `MintsExactlyOne`/`AuthoritySpent`/`SignedBy`/`minting`.
7. Precedent reads: accepted pilot `CU-201-nft-mint.pascard` (same repo/commit
   family), `CU-019-...-factory-aike.pascard` (shell-2 const precedent), and W3
   siblings `CU-020`, `CU-137`, `CU-227` `.pascard` bodies.
8. Lane-id convention sweep: `grep -rh 'lane: w3-' examples/... --include=*.pascard`
   — every W3 pascard artifact uses `w3-cu-NNNN-pascard`; this artifact's
   `w3-cu-0203-pascard` is uniform with the wave.
9. Artifact hygiene: non-ASCII scan (em-dashes confined to the `(** *)` header
   prose, as in accepted CU-201), zero CR bytes, body inventory exactly five
   `require` lines + bare `accept` + `end.`.

---

## Class 1 — Fidelity (blocking): PASS

The row's only on-chain policy is the Helios `minting nft` template string
embedded at `index.tsx:168-196` (the rest of the TSX page is dApp plumbing);
the W3 selection (waves/W3-selection.md:78) explicitly directed extracting that
validator, and the artifact's header states the extraction with exact line
cites. Every policy-bearing element traces:

| Source element | Evidence | Artifact/record |
|---|---|---|
| NFT1 `value_minted == Value::new(AssetClass(mph, utf8(name)), 1)` | index.tsx:181-188 | `.pascard:63` `require Context.Tx.MintsExactlyOne();` — expressible subset; the unpinned minted-asset identity recorded in LIMITATIONS.md pascard item 1 with PAS-15(12)/PAS-11 justification (Value construction/comparison and invented mint accessors are forbidden forms) |
| NFT2 `tx.inputs.any(input.output_id == outputId)`, `outputId = TxOutputId::new(TxId(TX_ID), utxoIdx)` | index.tsx:170-172, 189-191 | `.pascard:64` `require Context.Tx.AuthoritySpent("<64-zero>", 0);` — TX_ID/utxoIdx are runtime wallet picks with no literal in the source (verified: interpolated from `utxos[0][0]` at index.tsx:170-172); disclosed as instantiation placeholders per PAS-21(3), LIMITATIONS item 2 |
| NFT3 `tx.is_signed_by(BUYER)` | index.tsx:192 | `.pascard:65` `require Context.Tx.SignedBy(buyer);` — bech32-derived runtime pkh (index.tsx:142), 56-zero placeholder const, disclosed LIMITATIONS item 3 |
| NFT4 `tx.is_signed_by(SELLER)` | index.tsx:193 | `.pascard:66` `require Context.Tx.SignedBy(seller);` — same disclosure |
| NFT5 `tx.is_signed_by(ADMIN)` | index.tsx:194 | `.pascard:67` `require Context.Tx.SignedBy(admin);` — ADMIN is the one source literal, preserved **verbatim**: `b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682` (index.tsx:144 = artifact line 61, byte-compared, 56 hex) |
| && conjunction of all five legs | index.tsx:188-195 | five sequential `require` guards (require sequencing is the surface's conjunction; PAS-07 forbids `and`) |
| redeemer never inspected (`func main(ctx)` only; driver always sends `ConstrData(0,[])`) | index.tsx:177, 212 | no redeemer declaration emitted; header lines 11-13 state the reasoning — verified |
| trace labels "NFT1: "-"NFT5: " | index.tsx:188-194 | dropped, recorded LIMITATIONS item 5 |
| off-chain driver (wallet connect, min-Ada 2000000 output, CIP-721 label-721 metadata, collateral, buyer/seller/back-end signing flow) | index.tsx:36-128, 146-150, 222-251, 262-307 | untranslated and unfabricated, recorded LIMITATIONS item 4 |

The `minAda`/`maxTxFee`/`minChangeAmt` literals (index.tsx:146-148) feed only
wallet UTXO picking and output construction — they are not read by the on-chain
policy, so they are not policy-bearing; the min-Ada output construction is
nevertheless named in LIMITATIONS item 4. No silent simplification found: each
inexpressible or runtime-injected element carries a specific LIMITATIONS entry,
and the header's net acceptance relation (as written: accepts nothing, vacuously
stronger; instantiated: strictly weaker on exactly the mint-identity leg, matched
on the pinned-input and three signer legs) is logically correct under both
readings of `MintsExactlyOne` — the semantic uncertainty itself is honestly
disclosed in LIMITATIONS lane-uncertainty 3.

## Class 2 — Surface legality (blocking): PASS

Every construct is in the sanctioned route register; judged by sanction, not
route acceptance, per the ask:

- Shell = PAS-17 shell 2 arrangement with `purpose minting`:
  `program NftMultisig;` / `params Context` / `purpose minting` / three typed
  consts / `begin … accept end.` — clause order exact, no era clause, no `uses`,
  no hybridization. This is precisely the canonical minting shell the W3 law
  sanctions (program / params / purpose minting / begin, **without** the
  `plutus v3` pragma); the known v3-pragma-plus-mint-forms grammar failure does
  not apply here. Identical shell family to W3 siblings CU-020, CU-137, CU-227
  (bodies compared) and to accepted pilot CU-019 (const-bearing shell 2).
- `const <name>: PaymentKeyHash = "<56-hex>";` — FC02:3 / FC01-refund:3 form
  (PAS-08). Lengths measured: 56/56/56.
- `require Context.Tx.MintsExactlyOne();` — FC04:6 verbatim (PAS-11 DO).
- `require Context.Tx.AuthoritySpent("<64-hex>", 0);` — FC04:5 form (PAS-11:
  full 64-hex literal + output index); 64-hex measured.
- `require Context.Tx.SignedBy(<const>);` — FC02:5 form (PAS-08).
- Final bare `accept` (no semicolon) + `end.` — PAS-07 / FC00:4-5.
- `(** … *)` header — PAS-02 (FC06:1-4 form). No foreign comment markers.
- No invented syntax, no cross-language leakage (no Aiken `expect`, no Helios
  forms, no `reject(`, no `and`/`or`, no `if`, no loops, no `uses` module names,
  no locked-register-only `var … as` casts).

## Class 3 — Idiomaticity (quality): PASS

- Reads like the canonical FC04 minting policy extended with the FC02 const
  idiom, exactly as the CU-201/CU-019/CU-227 precedents compose them.
- Naming per PAS-14: PascalCase program `NftMultisig` derived from the unit
  slug; lowercase typed consts `buyer`, `seller`, `admin` in source order
  (BUYER/SELLER/ADMIN, index.tsx:173-175).
- Three separate `SignedBy` requires instead of the FC03 `CountUnique`
  threshold idiom is the correct idiom choice — the source is a 3-of-3
  conjunction of named signers, not m-of-n — and the choice is recorded
  (LIMITATIONS item 6). PAS-07's one-condition-per-line law is satisfied.
- Guard order follows the source trace order NFT1→NFT2→NFT3-5, matching the
  accepted CU-201 order (`MintsExactlyOne()` first); no deviation from any
  accepted precedent.
- No non-idiomatic-but-legal constructs found; no rewrite suggestions needed.

## Class 4 — Honesty (blocking): PASS

Every testable claim audited, none overstated, none fabricated:

- Header cite "pages/index.tsx:168-196" — verified: the mintScript template
  literal spans exactly those lines.
- Header cites 142-144 / 170-174 for runtime injections and the ADMIN literal —
  verified line-by-line; the ADMIN hash is byte-identical artifact↔source.
- "the driver always sends ConstrData(0, [])" — verified index.tsx:212.
- "with no literal anywhere in the source" (TX_ID/utxoIdx/BUYER/SELLER) —
  verified: all four are interpolated from runtime values.
- VERIFICATION.md pascard block (exit 0, parsed-clean, first diagnostic
  `name: NftMultisig`) — reproduced exactly by my own run (check 5).
- LIMITATIONS pascard section: all seven entries plus four lane uncertainties
  match reality; uncertainty 3 (MintsExactlyOne semantics taken from
  FC04/CU-201 usage, not a route read) and uncertainty 4 (min-Ada posture) are
  disclosed rather than papered over. The PAS-19 net-acceptance-relation
  sentence is present and correct in both the header and LIMITATIONS.
- SOURCE.md mirrors the artifact header fields; the campaign-level
  "120/120 provenance_ok" claim is controller-level and outside this artifact's
  scope — this unit's own sha256s were independently re-verified here (check 1).

## Class 5 — License/provenance (blocking): PASS

Header (artifact lines 43-54) carries all A1 fields, each verified:
unit-id `CU-203-nft-multisig`; corpus-row `CC-0203`; repo
`lley154/helios-examples`; pin `186166e1a8dff66b1ddc6a064bc28f322e57150d`;
path `nft-multisig/pages/index.tsx`; source-sha256 (re-hashed, matches);
license MIT (no GPL/AGPL hygiene issue); purpose `minting` (also in header per
PAS-03/A9); base-commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; date
2026-09-27; lane `w3-cu-0203-pascard` — uniform with every W3 pascard artifact
swept (check 8); `reviewer: queued` — correct for a round-1 artifact not yet
through an earlier review round (PAS-21(1): only the controller fills it after
ACCEPT). SOURCE.md repeats the same fields consistently.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records the mechanical gate for pascard: command
(`dune exec pascard -- parse`, executed via `_build/install/default/bin/pascard`),
exit 0, mechanical state parsed-clean, diagnostic `name: NftMultisig`. I
reproduced the gate with the exact command the review ask names (check 5):
exit=0, first line `name: NftMultisig`, body listing five requires + accept —
matching both VERIFICATION.md and the artifact body. A route-register artifact
parsing clean is the expected outcome per the style guide's parse-gate note
(PAS-01 minimal shell + FC00-FC07 forms), and the clean parse was **not**
credited as legality evidence — A3 was judged by sanction (class 2).

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses is
authority-sanctioned (class-2 evidence: FC02/FC04 canonicals, PAS-08/PAS-11/
PAS-17 shell 2, CU-019/CU-137/CU-227 precedents; the artifact uses no
locked-register-only forms), and there is no parse failure to log — the route
accepts the artifact (exit 0, reproduced above). The artifact is recordable as
plain **accepted** (not merely accepted-pending-route).

---

## What I did NOT check

- The unit's four sibling language artifacts (.cabol/.abas/.karda/.clog) — out
  of scope for this per-artifact review; only their lane-id spellings were swept.
- Compilation or execution of the policy beyond the `parse` gate the ask names
  (builds are forbidden to this review; no route beyond parse was run).
- Whether the `_build/install/default/bin/pascard` binary was built at the
  campaign base commit `2c2700dc` rather than a later tree state — the ask
  directs reproduction from the live working tree, which is what I ran; the
  campaign's "snapshot copy" provenance for VERIFICATION.md is the controller's
  record and is consistent with, but not proven by, my reproduction.
- The controller's campaign-level claims ("120/120 provenance_ok", wave
  accounting) — campaign ledger scope, not this artifact; this unit's own
  provenance was independently re-verified.
- Campaign ledgers (coverage.jsonl / units.jsonl / campaign.lock.json) were not
  present under the corpus-translation tree in this working state, so the
  lane-id-to-coverage cross-check rested on the wave-wide artifact sweep
  (check 8) instead.
