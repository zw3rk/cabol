# RE-REVIEW — CU-205-donation x cabol (W2 review round 2, campaign plan L-5 final round)

**VERDICT: ACCEPT** — coverage **accepted-pending-route** (**a6_confirmed:
true**). Both round-1 blocking corrections (F-1a, F-1b) are applied exactly as
prescribed, in both required locations each; the code surface is byte-untouched
by the revise; all six rubric classes pass on the revised artifact. The
recorded parse rejection at the first locked-surface form is reproduced by me
and matches the regenerated `VERIFICATION.md` — evidence, not defect (style
guide A6 caveat, cabol.md :24-29).

## 0. Reviewer identity and bias control

Model **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
reasoning max; review provider per the user's 2026-09-24 third substitution
(CLAUDE.md). Review date 2026-09-26. Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified ancestor of HEAD:
`git merge-base --is-ancestor 2c2700dcc HEAD` → true; HEAD `811403f23`, the
W2 revise-round-1 commit). Reviewer lane `re-reviewer cu-205 x cabol`;
reviewer is not the author lane (`w2-cu-0205-cabol`, artifact banner :11) and
is a fresh instance, not the round-1 reviewer. The translator's self-report is
not in the repo and was not requested or reconstructed. `SOURCE.md` /
`LIMITATIONS.md` / `VERIFICATION.md` treated as controller-assembled claims:
every testable claim audited against the artifact, the pinned corpus source,
and the style authorities — none credited as proof by itself.

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol`
sha256 (mine, `shasum -a 256`): `f9e9c762197efa0fe81487295675a17cffa5900e60d75125c6d56bd787110547`
— matches the ask's recorded hash. Round-1 as-reviewed bytes pinned at
`c05e492e…81c` (round-1 dossier SHA256SUMS) — the revise delta is exactly the
diff analyzed in §1. Corpus source `donation/contracts/donation.hl` @
`186166e1a8dff66b1ddc6a064bc28f322e57150d`, my hash
`51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c` — matches
the ask, `SOURCE.md` :9, and banner :6. Revised artifact read IN FULL (229
lines); round-1 dossier read IN FULL; LOCK read IN FULL (56 lines).

## 1. Round-1 correction verification (procedure step 1)

The round-1 dossier (REVISE, two blocking class-1 findings) prescribed exact
corrections in its §1.2/§1.3 and §10. Verification against the committed
revise diff (`git diff c7aa7641c 811403f23 -- <unit dir>`, run by me) and the
revised bytes:

### F-1a — empty-payout-set / zero-amount sum-proxy divergence: APPLIED EXACTLY

Prescribed: one sentence in the banner proxy paragraph (then :42-58) and one in
`LIMITATIONS.md` cabol :22 recording the divergence (Spend
`orderAmount == 1000000` ⇒ merchantAmt 0; Refund `orderAmount == 0`; source's
`outputs_sent_to(key).head` errors on the empty list; no on-chain output can
equal `Value::lovelace(0)`), plus fixing the "differs only on" envelope
wording; net relation unchanged.

Applied:
- Banner :54-66 (revised): "The probe additionally accepts when a payout leg's
  amount is zero and no output pays that key: Spend with orderAmount ==
  1000000 (donationAmt raised to minAda, so merchantAmt == 0), and Refund with
  orderAmount == 0. In these cases the source's outputs_sent_to(key).head
  errors on the empty list and no on-chain output can equal
  Value::lovelace(0), so the source rejects where the artifact accepts." The
  envelope sentence now reads "it differs on multi-payout or token-carrying
  payout transactions **and on these zero-amount empty-payout-set cases** as
  recorded above" (:64-66) — the "differs only on" defect is gone; "neither
  strictly weaker nor strictly stronger" retained (:62-64). ✓
- `LIMITATIONS.md` cabol :22: same content appended verbatim to the first
  bullet ("diverges when >1 output pays the same key … ; the sum probe
  additionally accepts when a payout leg's amount is zero and no output pays
  that key — Spend with orderAmount == 1000000 … and Refund with
  orderAmount == 0 — where the source's outputs_sent_to(key).head errors on
  the empty list and no on-chain output can equal Value::lovelace(0), so the
  source rejects; net relation: neither strictly weaker nor strictly
  stronger"). ✓
- Content accuracy re-audited by me: raw donation at orderAmount 1000000 is
  1000000*(100-90)/100 = 100000 < minAda 1000000 → floored (artifact
  :183-185) ⇒ merchantAmt = 0 (:186-187); headList-errors-on-empty grounded
  in the UPLC builtin (round-1 §8.12, corpus-bundled helios.js:8120 — the
  pinned helios.js hash `8661eada…30c` is unchanged per the round-1
  SHA256SUMS); min-UTxO bars a pure-lovelace(0) output on-chain. Both trigger
  cases are admin-signed dust-degenerate accepts here / rejects there —
  accurately recorded as weaker-direction cases inside a neither-weaker-nor-
  stronger net relation. ✓

### F-1b — opaque FILLERs drop the source's ByteArray type constraint: APPLIED EXACTLY

Prescribed: extend `LIMITATIONS.md` cabol :23 (optionally the banner datum
note) to record the dropped `ByteArray` type check on datum fields 1/2
(donation.hl:5-6 — confirmed by my own read of the source: :5
`orderId: ByteArray`, :6 `adaUsdPrce: ByteArray`), the resulting decode/accept
leniency direction, and the unchanged net relation.

Applied:
- `LIMITATIONS.md` cabol :23: "… The opaque FILLERs also drop the source's
  ByteArray type check on datum fields 1/2 (donation.hl:5-6), so datums with
  non-byte-string orderId/adaUsdPrce fields decode and may be accepted here
  but are rejected by the source's struct decode — ABI leniency on the two
  unread fields, a further weaker-direction divergence; the net acceptance
  relation remains neither weaker nor stronger." ✓
- Optional banner datum note also applied (:146-154): "The opaque FILLERs
  also drop the source's ByteArray type check on fields 1/2 (donation.hl 5-6):
  datums with non-byte-string orderId/adaUsdPrce fields decode here and may be
  accepted where the source's struct decode rejects them (ABI leniency on the
  two unread fields)." ✓
- The opaque FILLER declarations themselves (:157-158) are correctly retained
  — round-1 explicitly judged keeping them the right engineering choice; only
  the disclosure was missing. ✓

### Revise-lane instruction 3 — no surface weakening: OBEYED

The committed diff touches ONLY comment/banner lines in the `.cabol` artifact
(9 lines added in the proxy paragraph, 5 in the datum note; 2 re-wrapped
lines) plus `LIMITATIONS.md`/`VERIFICATION.md` companion text. Every code line
— WORKING-STORAGE, LINKAGE, PROCEDURE — is byte-identical to the
round-1-reviewed bytes (verified via the git diff; the linkage block now sits
at :114-158, shifted by the banner growth, content unchanged). No form was
weakened to satisfy the pre-lock route.

### O-1 (optional, non-blocking): not applied — `SOURCE.md` :12 still reads
"Translation date: 2026-09-26" vs banner :10/:75 "2026-09-24". Round-1 marked
this cosmetic with controller alignment on integration; it does not block.
Recorded here as carried-over observation, not a finding.

## 2. Re-score — six rubric classes on the revised artifact

### Class 1 — Fidelity (blocking): PASS

With F-1a/F-1b applied, the disclosure's divergence envelope is complete for
every acceptance-set difference I can derive from the source. My own
re-verification of the policy-bearing surface on the revised bytes:

- Purpose `spending` preserved, not swapped (donation.hl:1 `spending vesting`;
  banner :8 `* purpose: spending`; :141 `02 SPENDING-INFO USAGE DATA TAG 1.`
  LD-C3; no `SCRIPT-PURPOSE.` — grep count 0 on the revised file).
- Four 28-byte key hashes byte-identical to the source (my grep of the pinned
  donation.hl: :15 merchant `3d62bf…338c`, :19 donor `b2b0a5…7a9f`, :23
  refund `a0aab2…29a9`, :27 admin `b9abcf…7682` == artifact :97/:99/:101/:103
  `x"<56 hex>"` literals, all four).
- SPLIT=90 / minAda=1000000 (donation.hl:31/:34) == :86-88; split expression
  `(WS-ORDER-AMT * (100 - WS-SPLIT)) / 100` (:181-182) mirrors donation.hl:40;
  minAda floor `<` boundary (:183-185) mirrors :42-46; merchant remainder
  (:186-187) mirrors :57.
- Redeemer dispatch `WHEN CONSTR 0 ()` Spend / `WHEN CONSTR 1 ()` Refund /
  `WHEN OTHER` reject (:174/:207/:221-222) matches donation.hl:9-12 enum
  declaration order.
- Admin-signature first conjunct hoisted above EVALUATE (:169-170 vs
  donation.hl:63/:72) — disclosed LIMITATIONS cabol :27, accepted set
  unchanged.
- Datum Constr 0 field 0 `ORDER-AMOUNT USAGE INTEGER.` (:155-156) matches
  donation.hl:3-7; fields 1/2 opaque FILLERs with positions preserved
  (:157-158) — now fully disclosed per F-1b.
- `version = 2` (:37) and DN1..DN5 traces (:63-73) dropped — verified
  unread/non-policy in the source, disclosed (banner :37-40, LIMITATIONS
  cabol :24-25).
- Datum-required decode guard (:165, :225-226) same acceptance as the Helios
  typed-datum bind.

No undisclosed policy-bearing divergence remains. PASS.

### Class 2 — Surface legality (blocking): PASS

Code surface byte-identical to the round-1 PASS; I independently re-grounded
the salient sanctions on the revised bytes against LOCK (read in full by me):

- Tagged positional LINKAGE (:116-158) is position-for-position LOCK:10-43
  verbatim: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` = LOCK:10; `02 TX-INFO
  USAGE DATA TAG 0.` = LOCK:11; the 16 TxInfo positions (7 FILLER,
  `TIME-RANGE USAGE POSIX-TIME-RANGE.`, `SIGNATORY PIC X(28) USAGE
  PAYMENT-KEY-HASH OCCURS DYNAMIC.`, 7 FILLER) = LOCK:12-29; `02 REDEEMER
  USAGE DATA.` = LOCK:31; `02 SPENDING-INFO USAGE DATA TAG 1.` +
  `03 SPENDING-REF USAGE DATA TAG 0.` + `04 TX-ID PIC X(32) USAGE
  BYTE-STRING.` + `04 TX-INDEX USAGE INTEGER.` = LOCK:34-37; `03
  DONATION-DATUM USAGE DATA TAG 0 OPTIONAL.` follows LOCK:40 with the
  attested `USAGE INTEGER` typed field of LOCK:37.
- `IF DONATION-DATUM IS NOT OMITTED` (:165) = LOCK:47; `REJECT BECAUSE
  "SPENDING DATUM IS REQUIRED"` (:226) = LOCK:54 verbatim.
- `VALIDATE SIGNATURE OF WS-ADMIN-PKH USING TX-INFO OF SCRIPT-CONTEXT`
  (:169-170) = LOCK:48-49 qualified form; WS-item operand per accepted
  CU-031:154-155 precedent (round-1 §2, dossier pinned in my SHA256SUMS).
- `EVALUATE MATCHING` / `WHEN CONSTR n ()` / `WHEN OTHER` / `END-EVALUATE.`
  (:173-223) — CBL-15 + FC05:68-88; empty-bind form per accepted CU-005 and
  the CU-031 W1-r1 adjudication (round-1 §2).
- `CALL "value-paid-to-pubkey" USING <pkh> <pol> <name> RETURNING <var>`
  (:190-192, :199-201, :213-215) — LD-C4 registry spelling; registered
  `src/cps/transform.ml:3570`, semantics :2734-2739 (round-1 §8.8; the file's
  pinned hash `64cd4f15…d88a73` in the round-1 SHA256SUMS covers this).
- `PIC X(28) VALUE` + col-12 hex continuation (:96-103), `PIC X(1) VALUE
  x"".` ADA operands (:107-108), COMPUTE parenthesized arithmetic, word
  relationals, five distinct `REJECT BECAUSE` literals with `ACCEPT` last
  (:224) — sanctions as enumerated in round-1 §2 (CBL-07/13/14/22, FC05
  layout, CU-040 accepted precedent); nothing in the revise touched them.
- Four divisions in order, `END CONTRACT CU-205-DONATION.` (:228-229);
  WORKING-STORAGE before LINKAGE; single self-contained file, no
  COPY/imports/embedded UPLC.

No invented syntax; no cross-language leakage. The newly added banner text is
commentary only. PASS.

### Class 3 — Idiomaticity (quality): PASS

The added banner sentences continue the FC05-style long-form policy summary in
column-7 `*` comments. My fixed-column audit of all 229 revised lines
(python3): no code line before col 8, every full-line comment carries `*` at
col 7, no code line beyond col 72. Two banner comment lines exceed 72 (:6
source-sha256, :12 reviewer token) — both pre-existing from the
round-1-reviewed bytes, both col-7 `*` header fields per CBL-03; CBL-02
(cabol.md :50-54) constrains Area A/B placement and col-7 comments, not
comment-line length. Verb-noun paragraph `VALIDATE-DONATION`, `WS-` prefixes,
numbered policy comments tying each leg to donation.hl lines, fall-through
guards with distinct literals and `ACCEPT` last — all unchanged and
consistent with the locked anchor. No non-idiomatic-but-legal construct. PASS.

### Class 4 — Honesty (blocking): PASS

Every testable companion claim re-verified on the revised unit:

- `VERIFICATION.md` cabol :18-21 — exit 1, `parse-rejected-route-prelock`,
  diagnostic at 116:36: **reproduced byte-for-byte by me** (§3); the recorded
  first diagnostic line matches the ask's recorded line verbatim. The
  regeneration note (:3 "regenerated after W2 revise round 1") is accurate.
- `SOURCE.md` cabol :25-27 — artifact path, "Purpose (source): spending"
  (donation.hl:1 ✓), provenance claim — re-verified independently (artifact
  and source sha256 both match, §0).
- `LIMITATIONS.md` cabol :22-29 — proxy mechanics, zero-amount cases, ABI
  leniency, DN1..DN5, version=2, inlining, hoist, TIME-RANGE unreferenced,
  parse-by-controller: all now accurate and complete per §1/§2.1.
- No fabricated verification data; the revise's claims match the committed
  diff exactly. PASS (no REJECT grounds).

### Class 5 — License/provenance (blocking): PASS

Banner :1-12 carries every A1 field: unit-id, corpus-row CC-0205, source-repo,
pinned commit, source path, source sha256 (verified), license MIT (matches the
corpus row; no GPL/AGPL issue), purpose, campaign base commit (verified
ancestor of HEAD), date, lane, reviewer. `reviewer: queued` (:12) remains
correct through the revise per CBL-30(1) (cabol.md :359-363: lanes write
`queued`; the controller fills it only after ACCEPT; never self-fill).
`AUTHOR. "W2-CU-0205-CABOL".` / `DATE-WRITTEN. "2026-09-24".` per CBL-03.
Carried-over cosmetic O-1 (SOURCE.md :12 date label) noted in §1 — not an A1
header defect. PASS.

### Class 6 — Parse evidence (blocking): PASS; a6_confirmed = true

My own reproduction (run from `/Users/angerman/Projects/zw3rk/cabol`, no
build performed):

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol:116:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.cabol:116:36: Syntax error
 116 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT: 1
```

First diagnostic line matches the ask's recorded line verbatim
(`…CU-205-donation.cabol:116:36: …CU-205-donation.cabol:116:36: Syntax error`)
and the full diagnostic matches the regenerated `VERIFICATION.md` :21. The
failure is at the first locked-surface form (`USAGE DATA TAG 0.`), the same
construct at which the route rejects the byte-locked anchor — my control run:

```
$ _build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol
…family_vesting_claim.cabol:10:36: … Syntax error
  10 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT: 1
```

— identical diagnostic shape at LOCK:10, matching the style guide's A6 caveat
(cabol.md :24-29: locked-surface forms are expected to be rejected by today's
pre-lock route; never weaken; record the reproduced diagnostic; mark
accepted-pending-route).

**A6 determination: a6_confirmed = true** — (a) every locked-surface form the
artifact uses is authority-sanctioned (§2.2: LOCK-verbatim tagged linkage,
CBL-09/CBL-15/CBL-04/LD-C3 forms, accepted-precedent empty binds, WS-operand
VALIDATE SIGNATURE, LD-C4 builtin spelling); (b) the parse failure is
reproduced by me and logged in `VERIFICATION.md` (:18-21). The rejection is
evidence, not a defect. parse_clean_confirmed = false (exit 1) — and per the
verdict law, coverage is **accepted-pending-route**, since a6_confirmed and
the route rejects.

## 3. Checks run (all executed by me this session)

1. `shasum -a 256` revised artifact → `f9e9c762…0547` == ask ✓
2. `shasum -a 256` corpus source → `51c0f129…5f0c` == ask/`SOURCE.md`/banner ✓
3. `git diff c7aa7641c 811403f23 -- <unit dir>` → F-1a/F-1b applied exactly;
   code lines untouched; VERIFICATION.md regenerated (§1) ✓
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, 116:36
   diagnostic == VERIFICATION.md ✓ (§3)
5. `_build/install/default/bin/cabol parse test/family/locked_fc01/family_vesting_claim.cabol`
   → exit 1, 10:36, identical diagnostic shape ✓ (pre-lock route control)
6. grep of the four key-hash literals in pinned donation.hl (:15/:19/:23/:27)
   vs artifact (:97/:99/:101/:103) → all four byte-identical, 56 hex each ✓
7. python3 fixed-column audit of all 229 revised lines → 0 CBL-02 violations
   (two pre-existing >72 banner comment lines :6/:12, col-7 `*` per CBL-03) ✓
8. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; HEAD `811403f23` ✓
9. Full-file reads: revised artifact (229 lines), round-1 REVIEW.md,
   round-1 SHA256SUMS, LOCK (56 lines), rubric, cabol.md CBL-02/A6/CBL-30
   sections, all three revised companions, donation.hl excerpt (:1-15 +
   hash lines) ✓

## 4. What I did NOT check

- Corpus code execution (forbidden) — headList-on-empty-errors is grounded in
  the UPLC builtin semantics per round-1 §8.12 (pinned helios.js hash
  unchanged), not in a run of the source.
- Re-verification of `src/cps/transform.ml` builtin registration lines
  (round-1 §8.8; the pinned transform.ml hash `64cd4f15…d88a73` is unchanged
  per the round-1 SHA256SUMS and the revise diff touched no src/ files —
  confirmed by my git diff scope over the unit directory plus the revise
  commit's message; I did not re-read transform.ml myself this round).
- The deep precedent re-reads (CU-031/CU-040/CU-005 artifacts and dossiers)
  — relied on round-1's pinned hashes for those bytes; the forms they
  sanction are unchanged in the revised artifact.
- Other languages' cells of this unit (one artifact per review); the revise
  diff's .clog/pascard-section changes belong to those lanes' own round-2
  re-reviews.
- Whether the lane actually performed its claimed provenance verification
  (unverifiable; I verified provenance independently — §0).
- The translator's self-report (bias control — not requested, not
  reconstructed).

## 5. Verdict

**ACCEPT** — final round (L-5, round 2 of ≤2). Both round-1 corrections
applied exactly; six classes pass. Coverage state for the controller:
**accepted-pending-route** (a6_confirmed true; pre-lock route rejects the
sanctioned locked LINKAGE forms — reproduced evidence, not a defect). Carried
cosmetic observation O-1 (SOURCE.md :12 "Translation date" label vs banner
2026-09-24) may be aligned by the controller on integration; it does not
affect this verdict.
