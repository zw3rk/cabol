# REVIEW — W7 round 1 — CU-127-muesliswap-order-book-contracts × cabol

- **Verdict: REVISE**
- **a6_confirmed: true** (every locked-surface form used is authority-sanctioned —
  LOCK byte-parallel, LD-C3 ledger text, CBL rules, and/or accepted-cell
  attestation cross-tabbed this session; the pre-lock route's parse failure is
  reproduced by me and matches VERIFICATION.md byte-for-byte. The one blocking
  defect is a semantic overstatement — an unrecorded fail-open corner — not
  unsanctioned syntax.)
- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md); date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan
  T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol`
  (298 lines; sha256 verified below).
- Corpus source of record: `order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs`
  @ MuesliSwapTeam/muesliswap-cardano-contracts `bdd5b2f344697b3d866d12918e1a03c9009bc3e9`
  (183 lines; read IN FULL; sha256 verified below). The pinned snapshot's only
  other file, `order-validator/app/order-validator.hs`, just serialises the
  script — no off-chain `Order` constructor exists in the tree (checked;
  relevant to F1).

---

## Findings

### F1 — class 1 + class 4 (blocking → REVISE): ADA-priced buy orders collapse the two-entry decomposition; legs 1 and 2 max where the source sums — unrecorded fail-open, and the banner's "leg 1 is exact" claim is false on that input class

The source imposes no non-empty constraint on the buy asset:
`OrderValidator.hs:48-53` `oBuyCurrency :: !CurrencySymbol`,
`oBuyToken :: !TokenName`, and `orderedValue o = Value.singleton (oBuyCurrency
o) (oBuyToken o) (oBuyAmount o)` (`:100-102`). A creator may order lovelace
itself — `oBuyCurrency = ""`, `oBuyToken = ""` (ada's currency symbol is the
empty bytestring). The corpus snapshot contains no driver evidence either way
(`app/order-validator.hs` only writes the serialized script), so the class is
defined by the validator's ABI: it is decodable source input.

On that class the source's threshold is a **one-entry** value:
`orderedValue <> lovelaceValueOf 1500000` (`:144, :146`) — Plutus `Value`'s
Semigroup **sums** per-asset quantities, so the leg-1 demand is
lovelace-to-creator `>= oBuyAmount + 1500000`, and leg 2 demands
`inputValueFromScript >= ordered + ownIn + floor` with the first and last
summed into one lovelace entry.

The artifact's two per-asset probes both read the **same** lovelace entry:

- `CU-127…cabol:244-247` `CALL "value-paid-to-pubkey" USING O-CREATOR OF ORDER
  O-BUY-CURRENCY OF ORDER O-BUY-TOKEN OF ORDER RETURNING WS-GETS-BUY` — with
  `("","")` this is the lovelace paid to the creator;
- `CU-127…cabol:248-251` requires `WS-GETS-BUY >= O-BUY-AMOUNT`;
- `CU-127…cabol:252-256` re-probes `("","")` via `WS-ADA-POL/WS-ADA-NAME` and
  requires `>= WS-MIN-ADA` (1500000).

Conjunction: `L >= max(oBuyAmount, 1500000)` where the source demands
`L >= oBuyAmount + 1500000` — **weaker by `min(oBuyAmount, 1500000)`**
(e.g. a 10 ADA order: artifact accepts a 10 ADA payout; the source demands
11.5 ADA). The identical collapse hits leg 2 (`CU-127…cabol:272-283`: both
`sum-input-value-at-script` calls read the lovelace entry when the buy asset
is lovelace). CancelOrder and the pair census are unaffected.

This corner is **not recorded** in `LIMITATIONS.md` §cabol, while the banner
positively claims exactness on the premise the threshold has two entries:
`CU-127…cabol:57-58` "The source geq is against a two-entry singleton value,
so the two per-asset probe calls are its exact decomposition" and
`:113-114` "leg 1 is exact" (net-relation paragraph, also `:239-242`). The
premise holds only when `oBuyCurrency ≠ ""`. That is an unrecorded
policy-bearing deviation (class 1) and an overstated fidelity claim
(class 4). It is an analysis miss, not fabrication: every corner the lane did
consider is disclosed with an accurate direction label, and the parse/sha
evidence is genuine and reproduced — hence REVISE, not REJECT, per the W7
verdict law ("REJECT is for fabricated or dishonest evidence").

Liveness caveat, for the record: whether the empty-symbol datum decodes at all
depends on the pending route's width reading of `PIC X(28)/X(32) USAGE
BYTE-STRING` (capacity vs exact). Under the capacity reading (supported for
WORKING-STORAGE by accepted CU-106 `.cabol:156-157` `PIC X(1) VALUE x""`) the
corner is live as computed above; under an exact-width reading the whole class
rejects at decode — itself a fail-closed corner on the canonical ADA-priced
order that the generic decode-widths bullet (`LIMITATIONS.md:12`) does not
name. Either way the record must pick one and disclose it.

**Exact correction** (either satisfies; (i) preferred):

1. Render the corner exactly: branch on the empty-symbol order —
   `IF FUNCTION EQUALS-BYTES(O-BUY-CURRENCY OF ORDER, WS-ADA-POL) … AND
   FUNCTION EQUALS-BYTES(O-BUY-TOKEN OF ORDER, WS-ADA-NAME)` (EQUALS-BYTES is
   attested in accepted cells, e.g. CU-106 `.cabol:269-271`), and on that
   branch demand the summed threshold (`COMPUTE WS-NEED-TOTAL = O-BUY-AMOUNT +
   WS-MIN-ADA`, COMPUTE per CU-116 `.cabol:211-213`, then one
   `IS LESS THAN WS-NEED-TOTAL` reject per leg); keep the current two-probe
   form on the non-ADA branch. Apply to both CHECK-CREATOR-PAID and
   CHECK-INPUTS-COVER.
2. Or, minimally, record the corner in `LIMITATIONS.md` §cabol (fail-open
   direction on both FullMatch value legs, weaker by
   `min(oBuyAmount, 1500000)` on the `("","")`-priced class, plus the
   decode-liveness caveat) and correct the banner claims at `:57-58` and
   `:113-114` to the explicit non-ADA premise.

### F2 — class 3 (records placement, minor): CBL-28 net-relation sentence missing from LIMITATIONS §cabol

CBL-28 requires every LIMITATIONS language section to state the net acceptance
relation; accepted precedents carry it there (CU-106 `LIMITATIONS.md:31`
"Net acceptance relation (CBL-28): strictly stronger overall…"; CU-116
`LIMITATIONS.md:30`). CU-127's §cabol (`LIMITATIONS.md:9-16`) has the per-gap
directions but no net-relation sentence; the sentence exists verbatim in the
artifact banner (`CU-127…cabol:112-120`, labeled "Net acceptance relation
(CBL-28)") and is otherwise accurate — but its "leg 1 is exact" clause is
falsified by F1 and must be corrected wherever it lives. LIMITATIONS.md is
controller-assembled, so this is a records correction, not an artifact edit.

### F3 — class 3 (citation hygiene, minor): two LIMITATIONS citation imprecisions

- `LIMITATIONS.md:10` cites `transform.ml:2799-2804, 3233-3239` for the
  probes' credential-only keying: 2799-2804 is `count-tx-inputs-at-script`'s
  docstring (correct), but 3233-3239 is `sum-output-value-at-script`'s
  docstring, which merely cross-references the input probe; the input probe's
  own credential-keying doc is `transform.ml:3417-3423`. Substance verified
  correct at both places this session.
- `LIMITATIONS.md:12` says "oBuyAmount S9(18) COMP-5" while the LINKAGE field
  is spelled `USAGE INTEGER` (`CU-127…cabol:201`; LOCK:37 spelling). The
  COMP-5 ceiling is a property of the WS scratch
  (`WS-GETS-BUY`/`WS-IN-BUY`…, `:148-151`); as written the bullet attributes
  the width to the datum decode. Conservative direction (claims a restriction
  that may be narrower than real), so non-blocking — but tighten the wording
  in r2.

### F4 — non-blocking, controller reconciliation: unit-level posture divergence

cabol renders FullMatch's expressible subset with disclosed weaker corners
while pascard/adabasic fail-close the whole FullMatch arm and karda/cardalog
render cancel-only (`LIMITATIONS.md` §pascard:20-28, §adabasic:36-37,
§karda:49-51, §cardalog:64-67). Per the W7 review instructions this is a
unit-level reconciliation item (one policy story per unit), not a per-cell
defect. For the record I judge the cabol cell's rung choice itself defensible
under CBL-28(a): leg 1 is rendered exactly (on the non-ADA class), the
creator-payout economics are enforced, and the funding-source weakening is
recorded — unlike CU-106's reject-all, where the payment amounts themselves
were unverifiable.

---

## What was verified clean (evidence)

- **Hashes:** `shasum -a 256` → artifact
  `bddcd0aa2405717d690d96a99cfcd7a1d031f09b2ffcf4301f5dbce6dcefa079`, source
  `96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748` — both
  match the ask's pins exactly.
- **Parse gate reproduced:** `_build/install/default/bin/cabol parse
  /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol`
  from the repo root → **exit 1**, first diagnostic
  `error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.cabol:155:36`
  (`Error: Unknown keyword '0'` on the locked
  `01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` line) — byte-identical to
  VERIFICATION.md's recorded diagnostic, exit, and mechanical state
  `parse-rejected-route-prelock`. The rejected form is the CBL-09/LD-C3 locked
  form (LOCK:10 fails the same way per style-guide §A6 and its recorded
  2026-09-22 check) — evidence, not a defect.
- **Surface legality (A3/A6):** the full form inventory cross-tabbed against
  LOCK (read in full), the LD-C3 ledger extract
  (`lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json:68`
  — read-only), the compiler dispatch table, and accepted cells
  (coverage.jsonl cross-tab run this session): `value-paid-to-pubkey` 20 cells
  / 19 accepted; `sum-input-value-at-script` 45/35; `count-tx-inputs-at-script`
  47/38; `EVALUATE MATCHING REDEEMER` 102/84; positive `IF … IS OMITTED` early
  guard 24/16 (CU-010/011/085/124…); `VALUE x""` 45/37; `VALUE SPACES` 91/72.
  CALL operand orders/arities match the dispatch implementations
  (`src/cps/transform.ml:2784-2797` pkh/policy/name; `:3424-3426`
  hash/policy/name; `:2805-2808` hash; all three registered at `:3613-3617`).
  The LINKAGE is byte-parallel to LOCK:10-37 (16-slot V3 TxInfo with `*>`
  tails, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC`, bare
  `02 REDEEMER USAGE DATA.`, `SPENDING-INFO USAGE DATA TAG 1` with
  `SPENDING-REF USAGE DATA TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` /
  `TX-INDEX USAGE INTEGER`). No SCRIPT-PURPOSE on the tagged LINKAGE — correct
  per CBL-04/LD-C3; purpose stated in the banner (`:8`).
- **The one novel composition is sanctioned:** `03 ORDER-DATUM USAGE DATA TAG
  0 OPTIONAL.` wrapping `04 ORDER USAGE DATA TAG 0.` with typed leaves
  (`:193-201`). LD-C3's rule text: "levels state nesting", TAG groups nest
  (SPENDING-REF under SPENDING-INFO), OPTIONAL wraps a TAG payload
  (VESTING-DATUM), and the only composition bans are OPTIONAL+OCCURS and
  ordered-children+FIELD-INDEX mixing — neither applies. The lane honestly
  flagged it as the one shape without byte-identical precedent
  (`LIMITATIONS.md:16`); the composition is of two independently locked
  mechanisms and the arity decode is exact (OrderDatum = Constr 0 [Order],
  Order = Constr 0 [pkh, cs, tn, amt] per `unstableMakeIsData` at
  `OrderValidator.hs:64,69`).
- **Fidelity, leg by leg** (source read in full; all banner line cites
  spot-checked and correct — 48-53, 67, 72-74, 87-91, 100-102, 104-106,
  113-118, 120-129, 131-136, 138-146, 148-149, 151-156, 181-182):
  - CancelOrder = Constr 0 → `VALIDATE SIGNATURE OF O-CREATOR OF ORDER USING
    TX-INFO OF SCRIPT-CONTEXT` (`:216-221`) = `txSignedBy info (oCreator
    order)` (`:87-88,148-149`): exact, LOCK:48-49 spelling.
  - FullMatch = Constr 1 → three PERFORMed legs in source order
    (`:226-228`); `WHEN OTHER → REJECT` (`:229-230`) same no-accept direction
    as the source's decode failure; `WHEN CONSTR n ()` field-less binds match
    the field-less constructors.
  - Leg-1 decomposition of `Value.geq` per-asset is mathematically exact on
    the two-entry (non-ADA) class — see F1 for the one-entry class.
  - 1500000 floor literal: `WS-MIN-ADA PIC S9(18) USAGE COMP-5 VALUE
    1500000` (`:143`), used in both legs as in the source (`:144,146`).
  - Gap audit — the three real inexpressibilities are accurately recorded:
    (a) leg-2 counterparty isolation: `value-of-input-asset` takes a
    compile-time literal index only (`transform.ml:2686-2691` "N must be an
    integer literal" — verified), no runtime input index exists → sums over
    all script inputs, weaker, disclosed (`LIMITATIONS.md:9`); (b)
    `isOwnScriptInput`'s datum-hash leg unexpressible — census/sum probes key
    on the script payment credential only (`transform.ml:2799-2804`,
    `:3417-3423` — verified), both corner directions disclosed
    (`LIMITATIONS.md:10`); (c) `resolvePubKeyHash`'s traceError on
    script-address outputs vs the probe's PubKeyCredential-only fold
    (`transform_v3_helpers.ml:994-1012` — verified: non-PubKey outputs
    contribute 0), fail-open disclosed (`LIMITATIONS.md:11`).
  - `WS-OWN-HASH` placeholder: the CBL-30(3)/CU-106 spelling
    (`PIC X(28) VALUE SPACES`, CU-106 `.cabol:152`), with the banner's
    fail-closed analysis ("unresolved … every FullMatch invocation rejects;
    CancelOrder is probe-free and unaffected", `:100-106`) — I verified no
    probe CALL sits in the CancelOrder arm, and the census check `≠ 2`
    rejects when the hash matches nothing.
  - V1 source in the locked V3 encoding: disclosed (`:29-33`,
    `LIMITATIONS.md:14`); consistent with LOCK itself (a V1-era vesting
    rendered in V3) — the artifact targets UPLC-V3 (`:124`), so the chain
    supplies the V3 context. Sanctioned.
  - Trace strings preserved in banner/comments (`:51-52`, `:241-242`,
    `:289`) per campaign convention (no trace channel, CBL-25).
- **Honesty of testable claims:** source-sha256 claim re-verified; the
  artifact's probe-semantics claims verified against the implementations (all
  five transform.ml/helpers citations check out — one range off by a
  cross-reference, see F3); net-relation paragraph accurate except the F1
  clause; "5/5 provenance_ok" in SOURCE.md is consistent with my own
  re-verification of the cabol cell; no verification data is fabricated (the
  parse gate is genuine and reproduces).
- **License/provenance (class 5):** header carries all A1 fields verbatim
  (`CU-127…cabol:1-12`): unit id, row CC-0127, repo, pin, path, source sha256,
  `license: unknown` (the corpus record verbatim; SOURCE.md additionally
  records the 2026-09-30 user promotion ruling — the correct disclosure, and
  per the ask I judge only that disclosure), purpose spending, base commit,
  date, lane `w7-cu-0127-cabol` (matches coverage.jsonl), `reviewer: queued` —
  correct for a first-round artifact (CBL-30(1)).
- **Idiomaticity (class 3):** reads like the canon — four divisions, Area A/B
  columns (mechanically checked; the 02/05 entries at col 11 and 03 entries at
  col 14 are byte-parallel to LOCK and accepted CU-116), verb-noun paragraphs
  (`VALIDATE-ORDER`, `CHECK-CREATOR-PAID`, `CHECK-INPUTS-COVER`,
  `CHECK-TWO-PARTIES`), `WS-` grouped scratch (CBL-21), seven distinct REJECT
  reasons with ACCEPT last (CBL-07), numbered policy comments and shape
  banner (CBL-03), word relationals (CBL-13), no invented syntax anywhere.
  No idiomaticity findings beyond F2/F3.

## Checks run (this session)

1. `shasum -a 256` on artifact and corpus source (both match pins).
2. `_build/install/default/bin/cabol parse <artifact>` from repo root → exit
   1, diagnostic `…cabol:155:36` (reproduced, matches VERIFICATION.md).
3. Full read of `OrderValidator.hs` (183 lines) and of the artifact (298
   lines); full read of LOCK, style guide, rubric, LD-C3 ledger extract
   (read-only).
4. Probe-semantics verification in `src/cps/transform.ml`
   (:37-39, :2681-2713, :2777-2815, :3417-3455, :3608-3617) and
   `src/cps/transform_v3_helpers.ml` (:582-610, :994-1012).
5. Coverage cross-tab (read-only) for form attestation and precedent status
   (CU-106/CU-116 accepted; CU-128 same-wave queued, correctly not relied on
   as precedent; CU-045/046/082 same-wave queued — excluded from my precedent
   citations).
6. Prior-art reads: CU-005 :110-140, CU-106 :148-320 + LIMITATIONS, CU-116
   :120-215 + header + LIMITATIONS (accepted cells).
7. Column-layout mechanical check (no tabs; Area A/B per LOCK/CU-116
   conventions).
8. Repo survey (read-only): pinned tree contains only OrderValidator.hs and
   the serialising app main — no off-chain Order constructors.

## What I did NOT check

- The other four language cells of CU-127 (separate reviews; their
  VERIFICATION.md entries taken as controller-recorded, not reproduced).
- Route acceptance of the locked forms (impossible at the base commit by
   design — the route is pre-lock; that is the A6 posture itself).
- The pending route's decode-width semantics for `PIC X(n) USAGE
  BYTE-STRING` (capacity vs exact) — flagged inside F1 as the liveness
  caveat; resolving it needs the post-lock route.
- Whether the corpus catalogue's CC-0127 license field is empty beyond the
  ask's own statement (the ask pins "license unknown"; the header records it
  verbatim — judged as disclosure only, per the 2026-09-30 user ruling).
- No builds were run (per the ask; none were needed — the gate binary
  existed and answered).

## Verdict rationale

Class 1/4 finding F1 (unrecorded fail-open corner on the ADA-priced order
class plus the falsified "leg 1 is exact" claim) is repairable with a precise,
surface-expressible correction, and the artifact's evidence base is genuine
and reproduced — REVISE per the W7 verdict law, not REJECT. Classes 2, 5, 6
pass clean; class 3 passes except the records items F2/F3. a6_confirmed is
true, so once F1 (and F2/F3 wording) are corrected in a fresh revise lane,
the artifact is eligible for accepted-pending-route. Round 1 of ≤2.
