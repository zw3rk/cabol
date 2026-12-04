# Senior review — CU-159-cardano-open-oracle-protocol x pascard (W5 round 1)

**Verdict: ACCEPT** (parsed-clean; no pending-route qualifier needed)
**a6_confirmed: true** — every form the artifact uses is authority-sanctioned
(PAS-17 shell 2, PAS-04, FC00 body form) and the mechanical gate was reproduced
exactly as logged (exit 0; no parse failure exists to reproduce).

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-29.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified to
  exist: `git rev-parse --verify 2c2700dc…^{commit}` → `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.pascard`
  (sha256 `87fa2a5355928b3aed4a176c9c69baea1d66e851149a8ab80a0019a42b3c6d61`, verified this session).
- **Source of record:** `coop-plutus/src/Coop/Plutus.hs` at
  `mlabs-haskell/cardano-open-oracle-protocol` @ `5f8f97e1b8ba…`, sha256
  `48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344` (verified this
  session, read in full, 683 lines).

---

## Artifact under review (whole file, :149-158)

```pascard
program CardanoOpenOracleProtocol;
params Context
purpose spending
type FsDatum record
  gcAfter: Integer;
  submitter: PaymentKeyHash;
end;
begin
  accept
end.
```

---

## Class 1 — Fidelity (blocking): PASS

The pinned source carries six on-chain entries: `fsV` (:39-43), `mkFsMp` (:46-53),
`certV` (:396-400), `mkCertMp` (:403-410), `mkAuthMp` (:507-514), `exampleConsumer`
(:608-682) — all line cites verified against my full read.

**Kept entry fsV, policy accounted for.** fsV's whole policy is
`pmustBurnOwnSingletonValue # ctx` (Plutus.hs:42); it ignores datum and redeemer
(`\_ _ ctx`, :41). I read the helper in the corpus at
`coop-plutus/src/Coop/Plutus/Aux.hs` (sed 410-460): own input's non-ADA value must
be a single currency symbol with a single token name of quantity q, and
`pnegate # q #== pvalueOf # txInfo.mint # cs # tn` — i.e. the tx mint burns
exactly −q. The header's characterization (artifact :35-48) is accurate. This is a
Value/mint read with no sanctioned form: PAS-15(12) (Value operations) and PAS-11
DON'T (which explicitly forbids `Context.Tx.Mint = Expected` value
construction/comparison). Recorded in the header AND LIMITATIONS.md pascard
bullet 1 — no silent simplification.

**Posture.** PAS-19 ladder: rung (a) is empty (nothing of fsV's policy is
expressible); rung (b) fail-closed is unattainable without inventing legs — the
only spending-shell guards evidenced (SignedBy, Validity, ValuePaidToAtLeast,
CountUnique) each add a constraint fsV never states, and FC04's
AuthoritySpent/MintsExactlyOne are minting-shell-only forms (ask; PAS-11), and in
any case encode mint-one/burn-asset-class semantics, not burn-exactly-−q. Bare
accept = rung (c), matching the accepted CU-084 precedent — I read
`CU-084-transaction-level-minting.pascard` (tail): bare `accept` against a source
spend validator with a mint check, PAS-17 shell 4, pilot accepted. The header
states the net acceptance relation explicitly ("strictly weaker", :73-76) and the
direction of every dropped leg. PAS-19 says review sets the posture for
whole-policy-inexpressible entries: I confirm bare accept is the highest
attainable rung here and the record is complete.

**Dropped entries, each recorded with accurate detail.** I verified every source
line citation in the header's dropped-entries section against my full source read:
fsMpBurn :66-97 (signedBy :82, validateAfter :85, mint==burn :88-89/:96);
fsMpMint :105-139 with FsV-address :167-172, quantity 1 :185, token name
blake2b_256(idx++txId) via phashInput :212-220 (the source's `pconsBS # txIdx # txId`
is indeed idx prepended to txId), all-auth-used :131-136, mint==accumulated :138;
validateAuthInputs :233-263; parseCertReferences/pfoldTxRefs :330; pcontains :365-368;
certMpBurn :423-470 (upper-bound :445-446, $CERT-RDMR :451, single-token :454-460,
burn :462/:468); certMpMint :482-504 (:489, :493, :496-503); pmustSpendAtLeastAa
:562-592; mkAuthMp arms :522-536/:542-555; exampleConsumer :608-682 (:615, :619-620,
:625, :631-678). All accurate.

**Datum ABI claims verified against sibling Types.hs** (outside the pinned path,
read-only): PFsDatum is a PDataRecord with fields in exactly the claimed order
(`fd'fs := PData`, `fd'fsId := PByteString`, `fd'gcAfter := PExtended PPOSIXTime`,
`fd'submitter := PPubKeyHash`); PFsMpRedeemer/PAuthMpRedeemer/PCertMpRedeemer are
each `Burn | Mint` in declaration order (Burn=0/Mint=1 under PlutusTypeData). The
artifact keeps gcAfter (as opaque Integer — PAS-15(10) forbids PosixTime) and
submitter (PaymentKeyHash, an evidenced type), drops fd'fs/fsId (no Data/ByteString
field type is evidenced, PAS-04/PAS-15(10)), and discloses the 0/1-vs-2/3 wire
position shift with the CU-047 wording — I verified CU-047's banner carries it
(`CU-047-jpg-store-contracts-v3.pascard:38`). The record is unread (no guard), so
no misread arises; disclosed as inert. Honest.

**Purpose preserved (A9).** fsV is a `PValidator` (spending); artifact purpose is
`spending`. The one-program-per-file constraint (PAS-01) forcing a single-purpose
artifact follows the accepted CU-050 precedent verbatim — I read
`CU-050-projected-nft-whirlpool.pascard:22-23`: "artifact keeps the spending leg
and leaves the minting policy unmapped - a minting purpose would be a second
program, which no [fixture allows]" (coverage row: ACCEPT W3 round 2 FINAL); CU-016
carries the same wording (`:42`). Consistent campaign convention.

**No fabrication.** fsV pins no signer, no spent reference, no literal; the
artifact invents none (header :144-146) — verified against fsV's four lines.

## Class 2 — Surface legality (blocking): PASS

- Shell is **PAS-17 shell 2** exactly: `program N;` / `params Context` /
  `purpose spending` / optional `type` declaration / `begin … end.` — clause order
  exact, no era clause, no `uses`, no hybridization (the pilot's systematic
  failure). DO citations for this shell: CU-019/CU-029/CU-041/CU-112 (style guide
  PAS-17 item 2). I confirmed CU-117 (accepted W1 r1 per coverage.jsonl) uses the
  same shell with a record.
- Record form matches FC01-claim (`type VestingDatum record beneficiary: PaymentKeyHash; deadline: Integer; end;`, read this session) and PAS-04; field types
  `Integer` + `PaymentKeyHash` are the only evidenced field types (PAS-04).
- Body is the bare `accept` — FC00's exact body form (read this session:
  `FC00-always-accept/pascard/port.pascard`).
- No FC04 mint forms, no v3 pragma (so the known v3-pragma+mint-forms grammar
  failure cannot apply), no invented helpers, no reject() (PAS-15(4)), no
  cross-language leakage (no Aiken `when`, no Haskell `txInfo*` plumbing).
- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, PasCard actions extracted):
  LD-P2 (one Pascal type section; declarations never select a route), LD-P3
  (typed PaymentKeyHash constructor), LD-P4 (subranges) all govern the locked
  typed surface; the artifact uses none of those forms, and the style guide's
  dual-register model keeps the route register sanctioned (pascard.md "Evidence
  registers" + parse-gate note: route-register artifacts "are expected to parse").

## Class 3 — Idiomaticity (quality): PASS (three non-blocking observations)

1. **`gcAfter` camelCase field** — consistent with the campaign's source-mirroring
   convention, not a PAS-14 deviation: survey across all corpus pascard artifacts
   (grep `^\s+[a-z]\w*: (PaymentKeyHash|Integer);`) shows accepted camelCase
   (`startTimestamp` ×2, `lockUntil` ×2) alongside snake_case (`highest_bidder`,
   `end_time`, `secret_hash`). No action.
2. **Declared-but-unread record** (vs the record-less CU-084 shell) — sanctioned
   (PAS-17 shell 2 optional type declarations) and matches the CU-117
   shape-preservation precedent (CU-117 declares `limit: Integer;` which no guard
   reads). The lane itself surfaced the alternative in LIMITATIONS lane
   uncertainties. Consistent; no action.
3. **LIMITATIONS.md pascard section does not restate the net-acceptance sentence
   in situ** — PAS-19's letter asks each LIMITATIONS language section to state the
   net relation; the sentence lives in the artifact header (:73-76, "strictly
   weaker") and the sibling sections (cabol, karda) carry their own. This is a
   controller-owned consolidation file; the reviewed artifact is complete.
   Controller note only, no revise lane.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions was tested and held:

- Both sha256s verified (`shasum -a 256`): artifact and pinned Plutus.hs match the
  ask's expected values exactly.
- VERIFICATION.md pascard record (exit 0 / parsed-clean / diagnostic
  `name: CardanoOpenOracleProtocol`) reproduced exactly by my own run (below).
- LIMITATIONS pascard bullet claims (burn-check unrenderability, absent surface
  capabilities, unmapped minting purposes, dropped datum fields + position shift,
  no CurrencySymbol form) each verified against source/Types.hs/style guide.
- The lane honestly reported "Parse gate … not run per ask" — the VERIFICATION.md
  gate is the controller's run, and my reproduction confirms it is genuine, not
  fabricated.
- No overstated fidelity anywhere; the header overstates nothing (it volunteers
  "strictly weaker" and enumerates what the artifact accepts that the source
  rejects, :73-78).
- Lane-uncertainty disclosures check out: base commit exists (git rev-parse);
  lane-id spelling matches the accepted W1-W4 dominant pattern (coverage rows
  `w1-cu-117-pascard`, `w4-cu-0145-pascard`), with the PAS-21(2) literal-template
  mismatch disclosed by the lane itself.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-13) carries all A1 fields with correct values: unit-id
CU-159-cardano-open-oracle-protocol, corpus-row CC-0159, source-repo
mlabs-haskell/cardano-open-oracle-protocol, source-commit
5f8f97e1b8ba35f60e0dae44d0bd79560c96aacf (full 40 hex), source-path
coop-plutus/src/Coop/Plutus.hs, source-sha256 (verified), license Apache-2.0
(matches corpus row), purpose spending, base-commit 2c2700dc… (exists), date
2026-09-29, lane w5-cu-0159-pascard, reviewer `queued` — correct for a round-1
artifact (the ask: queued-plus-reviewer-id only after an earlier round).
SOURCE.md carries the same provenance block and matches the artifact header's
purpose. Apache-2.0 is permissive; no GPL/AGPL hygiene issue (A8).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md records: command `dune exec pascard -- parse <artifact>`
(via `_build/install/default/bin/pascard`), exit 0, mechanical state parsed-clean,
diagnostic `name: CardanoOpenOracleProtocol`. My reproduction, run from the repo
root exactly as the ask names it:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-159-cardano-open-oracle-protocol/CU-159-cardano-open-oracle-protocol.pascard
name: CardanoOpenOracleProtocol
params: [Context]
body: [accept]
EXIT: 0
```

Exit and first diagnostic line match VERIFICATION.md exactly. Parsed-clean is the
expected mechanical state for a PAS-17 shell 2 route-register artifact (style
guide parse-gate note), so no accepted-pending-route qualifier is needed and A6
holds on the sanction side (all forms sanctioned) with no failure to reproduce.

---

## Checks run (this session)

1. `shasum -a 256` on the artifact and the pinned corpus Plutus.hs — both match
   the ask's expected values.
2. Full read of Plutus.hs (683 lines); targeted reads of sibling
   `Coop/Plutus/Types.hs` (PFsDatum field order, three redeemer enums) and
   `Coop/Plutus/Aux.hs:410-460` (`pmustBurnOwnSingletonValue` semantics).
3. Parse gate reproduction (exact command above) — exit 0, `name: CardanoOpenOracleProtocol`.
4. Read of the style guide `sections/pascard.md` in full (PAS-01…PAS-21), the
   locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, and
   canonical examples FC00 / FC01-claim / FC07.
5. Precedent verification: coverage.jsonl rows for CU-117/CU-145 (accepted);
   CU-050 coverage row (ACCEPT W3 r2 FINAL) + banner wording grep; CU-016 and
   CU-047 banner wording greps; CU-084 and CU-117 artifact bodies read.
6. Field-naming survey across all corpus pascard artifacts (grep) — camelCase
   fields established precedent.
7. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` — exists.
8. Phase 8 authority PasCard actions extracted (LD-P2/P3/P4) — none implicated.
9. Unit directory inventory: exactly one `.pascard` plus four companions and four
   sibling-language artifacts.
10. Companion hashes computed for SHA256SUMS (below).

## What I did NOT check

- I did not execute any corpus code (hard law) — all Haskell-semantics claims
  were verified by reading Plutus.hs/Types.hs/Aux.hs only.
- I did not verify SOURCE.md's "70/70 provenance_ok" controller-process claim
  (campaign-internal metadata outside this artifact's scope).
- I did not review the sibling-language artifacts of the unit (cabol/abas/karda/
  clog) — per-artifact review; the lane's own disclosure flags per-unit subject
  consistency (pascard and karda chose fsV; adabasic chose exampleConsumer) as a
  controller reconciliation item under PAS-20.
- I did not run `dune build`/`make` (forbidden by the ask); the existing
  `_build/install/default/bin/pascard` binary was used as-is and worked.
- I did not check the W5 selection document or campaign ledgers beyond the
  coverage rows cited above (read-only greps).
