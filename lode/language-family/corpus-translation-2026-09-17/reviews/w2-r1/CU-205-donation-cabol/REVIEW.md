# REVIEW — CU-205-donation x cabol (W2 review round 1, campaign plan T-21)

**VERDICT: REVISE** (round 1 of max 2 per L-5; **a6_confirmed: true**) — two
blocking class-1 (fidelity) disclosure corrections, F-1a and F-1b, each a
one-sentence amendment to the banner and `LIMITATIONS.md`; no class-2/3/4/5/6
blocking findings. The artifact's surface is fully sanctioned and its recorded
parse rejection is reproduced below, so once F-1a/F-1b are applied by a fresh
revise lane and re-reviewed, the appropriate coverage state is
**accepted-pending-route** (the pre-lock route rejects the sanctioned locked
LINKAGE forms — evidence, not defect).

## 0. Reviewer identity and bias control

Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max; review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date recorded for the campaign: 2026-09-22 window per the
ask; actual review performed 2026-09-26. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD:
`git merge-base --is-ancestor 2c2700dcc HEAD` → true; HEAD `908fdbacc`).
Reviewer lane `reviewer cu-205 x cabol`; reviewer is not the author lane
(`w2-cu-0205-cabol`, artifact banner :11). The translator's self-report is not
in the repo and was not requested or reconstructed. `SOURCE.md` /
`LIMITATIONS.md` / `VERIFICATION.md` were treated as controller-assembled
claims: every testable claim was audited against the artifact, the pinned
corpus source, and the style authorities — none credited as proof by itself.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol`
sha256 (mine, `shasum -a 256`): `c05e492e5f480cc3290535c123ab446a22e20a3ac46a9c1590f4e853601bc81c`
— matches the ask. Corpus row CC-0205 (Donation), MIT. Source of record:
`lley154/helios-examples` @ `186166e1a8dff66b1ddc6a064bc28f322e57150d`,
`donation/contracts/donation.hl`; my own hash of the local pinned file:
`51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c` — matches
the ask, `SOURCE.md` :9, and artifact banner :6. donation.hl read IN FULL
(78 lines); artifact read IN FULL (214 lines).

## 1. Class 1 — Fidelity (blocking): REVISE, two findings

Everything testable in the policy traces; the two findings are acceptance-set
divergences the disclosure does not record. Verified-traceable inventory first,
then the findings.

### 1.1 Verified traceable (no finding)

| Source (donation.hl) | Artifact | Result |
|---|---|---|
| :1 `spending vesting` | banner :8 `* purpose: spending` + :132 `02 SPENDING-INFO USAGE DATA TAG 1.` (LD-C3; no SCRIPT-PURPOSE per CBL-04) | purpose preserved, not swapped |
| :3-7 Datum struct, Constr 0, field 0 `orderAmount: Int` | :141-142 `03 DONATION-DATUM USAGE DATA TAG 0 OPTIONAL.` / `04 ORDER-AMOUNT USAGE INTEGER.` | traceable |
| :5-6 `orderId` / `adaUsdPrce` ByteArray, unread by the policy (only `datum.orderAmount` read, :55/:68) | :143-144 opaque `FILLER USAGE DATA.`, positions preserved | traceable — but see **F-1b** |
| :9-12 `enum Redeemer { Spend, Refund }` (tags in declaration order) | :160/:193 `WHEN CONSTR 0 ()` (Spend) / `WHEN CONSTR 1 ()` (Refund), :207 `WHEN OTHER` reject | traceable |
| :15/:19/:23/:27 four 28-byte key hashes | :88/:90/:92/:94 `PIC X(28) VALUE x"…"` | byte-identical (python3 compare: all four 56-hex literals == source consts, merchant `3d62bf…338c`, donor `b2b0a5…7a9f`, refund `a0aab2…29a9`, admin `b9abcf…7682`) |
| :31 `SPLIT = 90`, :34 `minAda = 1000000` | :77-79 `WS-SPLIT … VALUE 90.` / `WS-MIN-ADA … VALUE 1000000.` | traceable |
| :40 `(orderAmt * (100 - SPLIT)) / 100` | :167-168 `COMPUTE WS-DONATION-AMT = (WS-ORDER-AMT * (100 - WS-SPLIT)) / 100` | mirrored verbatim (getDonationAmt inlined — no parameterized subroutines, CBL-25; disclosed LIMITATIONS cabol :26) |
| :42-46 minAda floor (`if donationAmt < minAda { minAda } else { donationAmt }`) | :169-171 `IF WS-DONATION-AMT IS LESS THAN WS-MIN-ADA MOVE WS-MIN-ADA …` | exact (boundary `<` identical; `== minAda` goes to the else/unchanged arm in both) |
| :57 `merchantAmt = orderAmt - donationAmt` | :172-173 `COMPUTE WS-MERCHANT-AMT = WS-ORDER-AMT - WS-DONATION-AMT` | traceable |
| :63/:72 `tx.is_signed_by(adminPkh)` first conjunct in both arms | :155-156 hoisted `VALIDATE SIGNATURE OF WS-ADMIN-PKH USING TX-INFO OF SCRIPT-CONTEXT` above the EVALUATE | same conjunction, accepted set unchanged; disclosed LIMITATIONS cabol :27 |
| :64/:65/:73 exact `outputs_sent_to(k).head.value == Value::lovelace(amt)` legs | :176-192/:199-206 `CALL "value-paid-to-pubkey"` + `IS NOT EQUAL TO` reject | disclosed proxy — see **F-1a** for the unrecorded edge |
| :37 `version = 2` | not carried | verified: `version` never read in the source; disclosed (banner :37-38, LIMITATIONS cabol :25) |
| :63-73 `.trace("DN1: ")`…`.trace("DN5: ")` | not carried | verified: trace wrappers return their Bool unchanged; disclosed (banner :38-40, LIMITATIONS cabol :24) |
| Helios spending script binds a typed datum (decode failure on `Nothing`) | :151 `IF DONATION-DATUM IS NOT OMITTED` … :212 `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` | same acceptance; LOCK:47/54 idiom |

### 1.2 F-1a — sum-proxy envelope omits the empty-payout-set / zero-amount case (blocking, class 1)

The banner (:42-58) and LIMITATIONS cabol (:22) disclose the
`CALL "value-paid-to-pubkey"` sum proxy and bound its divergence to
"multi-payout or token-carrying payout transactions" (banner :57-58: "it
differs only on multi-payout or token-carrying payout transactions as recorded
above"). I verified the builtin's semantics at `src/cps/transform.ml:2734-2739`
("folds over [txInfo.outputs], summing [(policy, name)] amount across every
entry whose address has a [PubKeyCredential] matching [pkh]. Returns the
total") and its registration at `src/cps/transform.ml:3570`; the disclosed
mechanics are accurate for the cases they cover.

But the envelope is incomplete. The source's `outputs_sent_to(key).head`
(donation.hl :64, :65, :73) calls UPLC `headList` (corpus-bundled
`extracted-contracts/GH-0062/donation/src/helios.js:8120`
`builtinConfig("headList", …)` — the Plutus Core builtin, which errors on the
empty list), so an empty payout set makes the source reject. The sum probe
instead returns 0, which passes the artifact's equality legs exactly when the
leg's amount is 0. Two reachable trigger cases:

1. **Spend with `orderAmount == 1000000`**: raw donation 100000 is raised to
   the minAda floor 1000000 (:169-171), so `merchantAmt == 0` (:172-173). If
   no output pays the merchant, the artifact's leg :179-183 passes
   (0 == 0). The source rejects: `merchOutTxs.head` errors on the empty
   list, and no on-chain output can carry `value == Value::lovelace(0)`
   (min-UTxO), so donation.hl:64 is unsatisfiable at this datum.
2. **Refund with `orderAmount == 0`**: the artifact's leg :202-206 passes
   with no refund output (0 == 0). The source's donation.hl:73
   (`refundOutTxs.head.value == Value::lovelace(0)`) is unsatisfiable —
   reject.

Both cases are admin-signed, dust-degenerate transactions the artifact accepts
and the source rejects — a weaker-direction divergence outside the recorded
envelope. The banner's net relation ("neither strictly weaker nor strictly
stronger", :54-56) remains true, but the "differs only on" enumeration is
wrong as stated. The unit's other lanes treated head-on-empty as
policy-bearing (LIMITATIONS cardalog :36 cites `__core__headList`
errors-on-empty; karda :53 records the head semantics as a distinct item), so
consistency also wants it recorded here.

**Exact correction (fresh revise lane):** extend the banner proxy paragraph
(:42-58) and the first cabol bullet of `LIMITATIONS.md` (:22) with one
sentence recording: the sum probe additionally accepts when a payout leg's
amount is zero and no output pays that key — Spend with
`orderAmount == 1000000` (donationAmt raised to minAda ⇒ merchantAmt == 0)
and Refund with `orderAmount == 0` — where the source's
`outputs_sent_to(key).head` errors on the empty list and no on-chain output
can equal `Value::lovelace(0)`, so the source rejects; and adjust the
"differs only on multi-payout or token-carrying payout transactions" wording
accordingly (net relation unchanged: neither weaker nor stronger).

### 1.3 F-1b — opaque datum FILLERs drop the source's ByteArray type constraint (blocking, class 1)

donation.hl:5-6 types datum fields 1/2 as `ByteArray`; the Helios `Datum`
struct decode rejects a datum whose fields 1/2 are not byte-string Data
before `main` runs. The artifact declares both as opaque `FILLER USAGE DATA.`
(:143-144), which skips the field entirely: a datum whose `orderId` /
`adaUsdPrce` fields carry non-ByteArray Data (e.g. an integer) decodes here
and can be accepted, where the source rejects at the struct decode — a
weaker-direction ABI leniency on the two unread fields. LIMITATIONS cabol :23
records the choice but only the other direction of the tradeoff ("to avoid
adding a decode constraint the source lacks" — i.e. the byte-width a typed
`PIC X(n)` would impose); it does not record the dropped type constraint.
The lane itself flagged this as reviewer uncertainty (1) (LIMITATIONS cabol
:31). CU-031's ACCEPT (reviews/w1-r1/CU-031-…-cabol/REVIEW.md :21) blessed
opaque FILLER for a datum the source binds and *never reads at all* ("typing
it would reject datum shapes the source accepts — honest and
fidelity-correct"); here the datum is partially read and the source *does*
constrain the skipped fields' type, so the CU-031 rationale does not fully
carry — the widening direction must be recorded, not just the width
rationale. (Keeping the opaque FILLERs remains the right engineering choice —
no variable-width ByteArray field usage is attested on the locked surface —
but the divergence belongs in the record per CBL-28's complete-net-relation
rule.)

**Exact correction (fresh revise lane):** extend the second cabol bullet of
`LIMITATIONS.md` (:23) (and optionally the banner datum note :137-140) to
record: the opaque FILLERs also drop the source's `ByteArray` type check on
datum fields 1/2 (donation.hl:5-6), so datums with non-byte-string
`orderId`/`adaUsdPrce` fields decode and may be accepted here but are rejected
by the source's struct decode — ABI leniency on the two unread fields, a
further weaker-direction divergence; the net acceptance relation remains
neither weaker nor stronger.

## 2. Class 2 — Surface legality (blocking): PASS

Every form the artifact uses is sanctioned by the locked fixture, the Phase 8
authority, the style guide, or senior-review-accepted campaign precedent:

| Form (artifact) | Sanction |
|---|---|
| Tagged positional LINKAGE :107-144 — `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, `02 TX-INFO USAGE DATA TAG 0.`, 16 TxInfo positions (7 FILLER, `TIME-RANGE USAGE POSIX-TIME-RANGE.`, `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.`, 7 FILLER), `02 REDEEMER USAGE DATA.`, `02 SPENDING-INFO USAGE DATA TAG 1.`, `03 SPENDING-REF USAGE DATA TAG 0.`, `04 TX-ID PIC X(32) USAGE BYTE-STRING.`, `04 TX-INDEX USAGE INTEGER.`, `03 DONATION-DATUM USAGE DATA TAG 0 OPTIONAL.` | position-for-position LOCK:10-43 verbatim (CBL-09, LD-C3); `USAGE INTEGER` datum field per LOCK:37's attested typed usage |
| `04 FILLER USAGE DATA.` skips inside the datum (:143-144) | CBL-09 "skip unwanted fields with FILLER USAGE DATA. + \*> comment" |
| `EVALUATE MATCHING REDEEMER` / `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` / `WHEN OTHER` / `END-EVALUATE.` (:159-209) | CBL-15 + FC05:68-88; empty-bind form attested by accepted CU-005:119,129,133 and adjudicated in CU-031 W1-r1 ACCEPT dossier (:52); grammar §129-132 predates MATCHING — grammar is a floor (style guide :35-37) |
| `IF DONATION-DATUM IS NOT OMITTED` (:151) | LOCK:47 |
| `VALIDATE SIGNATURE OF WS-ADMIN-PKH USING TX-INFO OF SCRIPT-CONTEXT` (:155-156) | LOCK:48-49 qualified form; WS-item operand attested by accepted CU-031:154-155 (`VALIDATE SIGNATURE OF WS-OWNER USING TX-INFO OF SCRIPT-CONTEXT`, per its ACCEPT dossier :27) |
| `CALL "value-paid-to-pubkey" USING <pkh> <pol> <name> RETURNING <var>` (:176-178, :185-187, :199-201) | LD-C4 one-registry builtin spelling, registered `src/cps/transform.ml:3570` with matching (pkh, policy, name)+RETURNING arity (:2743-2756); used by accepted CU-040-cabol:447 (W1-r2 ACCEPT) |
| `PIC X(28) VALUE` + continuation `x"<56 hex>".` (:87-94) | FC05:41-42 hex-literal VALUE on WS (`PIC X(32) VALUE` / `x"<64 hex>".`) at CBL-22's `PIC X(28)` key-hash width; VALUE/continuation split mirrors FC05's layout; continuation at col 12 inside Area B |
| `PIC X(1) VALUE x"".` ADA operands (:98-99) | accepted CU-040-cabol:157-158 (W1-r2 ACCEPT); empty bytestring selects lovelace |
| `COMPUTE <id> = (a * (100 - b)) / 100` (:167-168, :172-173) | grammar §143 `<compute-statement>` with §194-199 parenthesized arithmetic; COMPUTE used in accepted W1 artifacts (CU-007, CU-023, CU-024, CU-039, CU-086, …) |
| `REJECT BECAUSE "<reason>"` ×5 with distinct literals, `ACCEPT` last (:210), `WHEN OTHER` guard | CBL-07, CBL-14 |
| Word relationals `IS LESS THAN` / `IS NOT EQUAL TO` | CBL-13 |
| No `SCRIPT-PURPOSE.` (grep count 0) with tagged linkage; purpose in banner :8 | CBL-04 (LD-C3 unconditional) |
| Four divisions in order, `END CONTRACT CU-205-DONATION.` (:214) | CBL-01 |
| WORKING-STORAGE before LINKAGE in DATA DIVISION | FC05:38,55 canonical order |
| Single self-contained file; no COPY/imports/embedded UPLC | CBL-24, A7 |

No invented syntax, no cross-language leakage. Route behavior is not the
legality test (style guide §2.2 caveat): see §6 — the route rejects this
artifact at the same construct at which it rejects the byte-locked anchor.

## 3. Class 3 — Idiomaticity (quality): PASS

Reads like the locked anchor extended with the canonical sum-type dispatch:
verb-noun paragraph `VALIDATE-DONATION` (CBL-20), `WS-` scratch prefixes
(CBL-21), PIC conventions per exemplars (CBL-22), column-7 `*` banners and
`*>` inline tails (CBL-23), provenance banner in IDENTIFICATION (CBL-03 —
long-form policy summary in the FC05 style), `CONTRACT-ID` derived from the
unit id (CBL-20), fall-through guards with distinct reason literals and
`ACCEPT` last (CBL-07). Column audit (python3, every non-blank line): 0
violations — Area A headers at col 8, no content before col 8, all `*`
comments at col 7, no code line beyond col 72. Numbered policy comments tie
each leg to donation.hl lines. No non-idiomatic-but-legal construct found.

## 4. Class 4 — Honesty (blocking): PASS (no REJECT grounds)

Every testable companion claim verified true:

- `SOURCE.md` cabol :25-27 — artifact path, "Purpose (source): spending"
  (donation.hl:1 `spending vesting` ✓), "Provenance verified by lane: yes" —
  I re-verified independently: artifact and source sha256 both match (§0).
- `VERIFICATION.md` cabol :18-21 — exit 1, `parse-rejected-route-prelock`,
  diagnostic at 107:36: **reproduced byte-for-byte** (§6).
- `LIMITATIONS.md` cabol :22-29 — proxy mechanics ✓ (transform.ml:2734-2739),
  unread datum fields ✓ (donation.hl:55,68 read only `orderAmount`), DN1..DN5
  ✓, version=2 ✓, inlining ✓ (expression verbatim), hoist ✓, TIME-RANGE
  unreferenced ✓, "parse not run per lane law" ✓ consistent with the
  controller-run gate. Lane uncertainties (:31) are honestly disclosed — my
  F-1a/F-1b are completeness gaps in an otherwise accurate disclosure, handled
  as class-1 corrections, not dishonesty; nothing fabricated.

## 5. Class 5 — License/provenance (blocking): PASS

Banner :1-12 carries every A1 field: unit-id `CU-205-donation`, corpus-row
`CC-0205`, source-repo, pinned commit, source path, source sha256 (verified),
license MIT (matches corpus row; no GPL/AGPL issue), purpose, campaign base
commit, date, lane, reviewer. `reviewer: queued` (:12) is correct per CBL-30(1)
— this artifact has not been through an earlier review round. Lane id
`w2-cu-0205-cabol` matches the W2 sibling convention (CU-136
`w2-cu-0136-cabol`, CU-047 `w2-cu-0047-cabol`) and the accepted W1 convention
(`w1-cu-0204-cabol`, `w1-cu-0031-cabol`). `AUTHOR. "W2-CU-0205-CABOL".` /
`DATE-WRITTEN. "2026-09-24".` per CBL-03.

Observation O-1 (non-blocking): `SOURCE.md` :12 says "Translation date:
2026-09-26" while the banner :10 and :66 carry 2026-09-24; `VERIFICATION.md`
:3 dates the authoring gate 2026-09-26. The A1 header itself is complete and
internally consistent (translation 2026-09-24, gate 2026-09-26 is a coherent
reading); `SOURCE.md`'s "Translation date" label is the odd one out.
Cosmetic — the controller may align it on integration.

## 6. Class 6 — Parse evidence (blocking): PASS; a6_confirmed = true

`VERIFICATION.md` cabol section (:18-21) records the mechanical gate: command
`dune exec cabol -- parse <artifact>` (via `_build/install/default/bin/cabol`),
exit 1, `parse-rejected-route-prelock`, diagnostic at 107:36.

My own reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`,
no build performed):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol:107:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol:107:36: Syntax error
 107 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT: 1
```

First diagnostic line matches the ask's recorded line verbatim
(`…CU-205-donation.cabol:107:36: …CU-205-donation.cabol:107:36: Syntax error`)
and the full diagnostic matches `VERIFICATION.md` :21. The failure is at the
first locked-surface form (`USAGE DATA TAG 0.`), the same construct at which
the route rejects the byte-locked anchor — my control run:

```
$ _build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol
…family_vesting_claim.cabol:10:36: … Syntax error
  10 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT: 1
```

— identical diagnostic shape at LOCK:10, matching the style guide's A6 caveat
(cabol.md :24-29). This pins the route behaviorally as pre-lock regardless of
the binary's build provenance (see O-2 below).

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the
artifact uses is authority-sanctioned (§2: LOCK-verbatim tagged linkage,
CBL-09/CBL-15/CBL-04/LD-C3 forms, accepted-precedent empty binds and builtin
spelling); (b) the parse failure is reproduced by me and logged in
`VERIFICATION.md`. The rejection is evidence, not a defect.

## 7. Observations (non-blocking; do not consume the revise round)

- **O-1** — `SOURCE.md` :12 "Translation date: 2026-09-26" vs banner :10/:66
  "2026-09-24" (§5). Cosmetic companion/header inconsistency.
- **O-2** — the parse binary `_build/install/default/bin/cabol` predates this
  review (mtime Sep 14); I did not rebuild (ask forbids builds). Route
  provenance is pinned behaviorally instead: the same binary rejects LOCK at
  10:36 with the identical diagnostic the style guide records for base
  `2c2700dcc`, and `git merge-base` confirms the base is an ancestor of HEAD.
- **O-3** — lane uncertainty (2) (LIMITATIONS cabol :31) about the 56-hex
  continuation placement: resolved — continuation sits at col 12 inside
  Area B (column audit, §3), mirroring FC05:41-42's VALUE/continuation split.
  No sanction problem.

## 8. Checks run (all executed by me this session)

1. `shasum -a 256` artifact → `c05e492e…81c` == ask ✓
2. `shasum -a 256` corpus source → `51c0f129…5f0c` == ask/`SOURCE.md`/banner ✓
3. `_build/install/default/bin/cabol parse <artifact>` → exit 1, 107:36
   diagnostic == VERIFICATION.md ✓ (§6)
4. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
   → exit 1, 10:36, identical diagnostic shape ✓ (pre-lock route control)
5. python3 byte-compare of the four key-hash literals vs donation.hl
   :15/:19/:23/:27 → all four exact, 56 hex chars each ✓
6. python3 fixed-column audit of all 214 lines → 0 CBL-02 violations ✓
7. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true ✓
8. Builtin semantics/registry: `src/cps/transform.ml:2734-2739` (doc),
   :2753 (arity), :3570 (registry) ✓
9. LD-C4 text: `phase8-action-ledger.json` action LD-C4 acceptance_rule
   (one registry; CALL strings exact) ✓
10. Grammar: compute-statement §143, arithmetic-expression §194-199,
    evaluate-statement §129-132 (`docs/CABOL - Formal Grammar Specification.md`) ✓
11. Precedent verdicts read: `reviews/w1-r2/CU-040-…-cabol/REVIEW.md`
    (ACCEPT, a6_confirmed true; artifact uses `x""` :157-158 +
    `value-paid-to-pubkey` :447) and `reviews/w1-r1/CU-031-…-cabol/REVIEW.md`
    (ACCEPT; opaque-FILLER treatment :21, empty-bind attestation :52,
    WS-operand VALIDATE SIGNATURE :27) ✓; CU-031 REVIEW.md sha256 matches its
    own dossier's SHA256SUMS record (`cdf2cb5b…`) ✓
12. `headList` grounding: corpus-bundled
    `extracted-contracts/GH-0062/donation/src/helios.js:8120`
    (`builtinConfig("headList", …)` — the UPLC builtin) ✓
13. W2 sibling lane-id convention: CU-136 / CU-047 banners ✓
14. Full-file reads: donation.hl (78 lines), artifact (214 lines),
    LOCK, FC05 ref.cabol, style guide, rubric, all three companions ✓

## 9. What I did NOT check

- Corpus code execution (forbidden) — no Helios compile or emulation;
  `headList`-on-empty-errors is grounded in the UPLC builtin semantics
  (§8.12), not in a run of the source.
- The exact Helios version lley154/helios-examples pinned (its package-lock
  was not consulted; `headList`/`outputs_sent_to` semantics used here are
  version-stable UPLC-builtin behavior).
- Stake-credential granularity of `outputs_sent_to` vs the builtin's
  PubKeyCredential match (both operate at payment-credential level; no
  bearing on F-1a/F-1b).
- Other languages' cells of this unit (one artifact per review) — cardalog /
  karda / pascard / adabasic sections of SOURCE/LIMITATIONS/VERIFICATION were
  read only as context for unit-level consistency (they corroborate treating
  head-on-empty as policy-bearing).
- Whether the lane actually performed its claimed provenance verification
  (unverifiable; I verified provenance independently instead — §0).
- The translator's self-report (bias control — not requested, not
  reconstructed).
- Off-chain drivers (none bear on this on-chain policy).

## 10. Revise-lane instruction summary (L-5: fresh lane, notes attached)

1. Apply **F-1a** (§1.2): one sentence in the banner proxy paragraph
   (artifact :42-58) and one in `LIMITATIONS.md` cabol :22 recording the
   empty-payout-set / zero-amount acceptance divergence (Spend
   `orderAmount == 1000000` ⇒ merchantAmt 0; Refund `orderAmount == 0`),
   and fix the "differs only on" envelope wording.
2. Apply **F-1b** (§1.3): extend `LIMITATIONS.md` cabol :23 (optionally the
   banner datum note :137-140) to record the dropped `ByteArray` type
   constraint on datum fields 1/2 and the resulting ABI leniency direction.
3. Do not weaken any locked-surface form to satisfy the pre-lock route
   (style guide §2.2); the 107:36 rejection stands as A6 evidence.
4. Optionally align `SOURCE.md` :12's date label (O-1).
