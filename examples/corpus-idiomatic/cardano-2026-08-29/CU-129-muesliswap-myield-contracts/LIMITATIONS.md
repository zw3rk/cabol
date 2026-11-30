# LIMITATIONS — CU-129-muesliswap-myield-contracts

Per-language expressibility gaps and deviations, assembled by the controller from the
authoring lanes' self-reports (plan A2/A10). Every entry is a recorded gap or intentional
deviation — never a silent simplification.

## cabol

- {(MYIELD, 0)} singleton zero-quantity mint passes the source (n=0 mint arm) and rejects here — fail-closed; the census + non-zero-quantity probe cannot separate it from a foreign singleton name (which the source's nOfMYield rejects)
- Duplicate own-symbol keys in the mint map (non-canonical serializer output): Map.lookup reads the first entry in the source, the census counts every entry — fail-closed corner (CU-150 duplicate-keys note)
- Degenerate empty (NegInf-upper) validity range accepts in the source's raw bound comparison (with signature) and rejects here via the non-finite-bound decode — fail-closed corner. Both compilers reject non-finite upper bounds (PosInf and NegInf); only the fault site moves (MAIN raises the Data-type mismatch, HEAD raises the empty-list head fault).
- Mint quantity carried as PIC S9(18) COMP-5 (CBL-22) against the source's unbounded Integer — >18-digit quantities out-of-spec
- WS-OWNER-PKH VALUE literal line extends past column 72 (~col 80), byte-shape identical to accepted precedent CU-131:231 — recorded against the fixed-column law (CBL-02/LD-C1)
- WS-OWNER-PKH is declared `PIC X(28) USAGE BYTE-STRING` (compile-examples 2026-10-15): the `USAGE PAYMENT-KEY-HASH` spelling expands the picture to X(56) at parse (Type_expansion), which cannot carry the original's 28-byte owner hash literal (Minting.hs params; LIMITATIONS hex-decoded 28-byte owner hash); BYTE-STRING keeps X(28), the literal bytes and the VALIDATE SIGNATURE consumer unchanged.
- No parse/compile/check executed by this lane (work-order interlock: controller verifies); artifact is accepted-pending-route per A6
- Locked-surface forms (tagged LINKAGE, qualified VALIDATE, MAP-OF) are expected to be rejected by today's pre-lock route; the artifact was not weakened to satisfy it

Lane uncertainties for the reviewer: The decisive semantic fact is a derivation, not a pinned ruling: at the repo's own dependency pin (cabal.project, plutus cc72a56e), upstream Plutus/V1/Ledger/Interval.hs defines `after h (Interval _ t) = upperBound h > t` — the deadline is later than the range's END, so the mint leg is an upper-bound relation (the mint window CLOSES at 2022-08-27T15:00:00Z; only burns remain after). CBL-27 pins no Plutus-helper mapping by name; I fetched and quoted the file at that exact commit this session (plus Crypto.hs/Bytes.hs for the hex-decoded 28-byte owner hash, and Value.hs for the nested mint map), derived closed/open corner deltas as exact, and flagged the mapping for review in the banner. License 'unknown' recorded verbatim per the ask; CU-129 is a W7 user-ruling promotion whose corpus license record I did not independently inspect. No parse/compile run (work-order interlock; accepted-pending-route per A6). Sibling-language lanes wrote their artifacts alongside; this lane touched only the .cabol.

## pascard
- Lane l88 r27 (batch E1, verified centrally):
- RECORDED GAP: Fail-open (wrong-composition + post-deadline mints accept); located refusal, no artifact ships
- Mint arm honest guard MintedCompositionIsSingletonMyield: the nOfMYield singleton-{MYIELD:1} composition pin (Minting.hs:97-102); no minted-asset composition spelling on the surface. [CAP:MINT]
- Mint arm honest guard MintWindowClosesAtDeadline: the mpDeadline-after-validRange upper fence (Minting.hs:88); the EndsBefore view ships over per-instance literals (CU-136 precedent) with the datum-driven deadline unaddressable — entry renders an upper fence never.
- Battery refs: CU-129.prefail.json (fail-open proof vs the current compiling form, runner reports CLAIM-NOT-VERIFIED) and CU-129.json (refusal battery, rows [], claim RECORDED-GAP, runner reports CLAIM-VERIFIED).
- Net acceptance relation vs source: the unit accepts nothing (no artifact ships); the recorded cost is liveness only. Review sets the posture (PAS-19).
- `pascard parse` stays exit 0 (route-sweep compatibility); `pascard check` and `pascard compile` (default, -O1) refuse with the located [PASC-EP-E008] unknown-predicate diagnostic and no artifact is written.

- Minted-composition leg dropped (Minting.hs:97-102): the singleton {MYIELD: n} txInfoMint check needs Value algebra (PAS-15(12)) and a mint accessor (PAS-11 DON'T); fail-open on minted quantities and token composition under the own currency; MintsExactlyOne/AuthoritySpent deliberately not fabricated (CU-137 reasoning).
- Burn/mint branch on sign of minted quantity (Minting.hs:86-90) inexpressible: the retired wording denied an if/then/else form (retired form, superseded r32) — the if-expression ships; no minted-quantity read exists (PAS-15(12)) [CAP:MINT]; only the common signedByOwner conjunct is carried, unconditionally and exactly.
- Deadline leg dropped (Minting.hs:88): 'mpDeadline after txInfoValidRange' is an upper-bound fence (whole validity range strictly before 1661612400000; plutus Interval.hs:430-431); surface has only lower-bound StartsAtOrAfter/StartsAfter forms and no inversion operators (PAS-15(11); CU-138/CU-204 gap precedents) — mint residual fail-open in time; StartsAfter was NOT used (it would invert the fence).
- Deadline literal 1661612400000 and token name 'MYIELD' (hex 4d5949454c44) carried in header prose only — both feed dropped legs; no dead consts fabricated (CU-128 convention; no TokenName/ByteString field type, PAS-15(10)).
- Net acceptance relation: strictly weaker than the source — every source-accepted class (owner burns anytime; owner in-window singleton mints) is accepted; owner-signed out-of-window or arbitrary-composition mints are additionally accepted.
- Parse gate not run: lane law bars running the parser/compiler; verification is controller-owned — artifact is route-register shell 2 (PAS-17.2), expected to parse per the guide's parse-gate note.
- License recorded verbatim as 'unknown' (corpus record empty; W7 user-ruling promotion disclosed in the header) — never invented or upgraded.

Lane uncertainties for the reviewer: Decisive reading: Plutus `after t range` is an upper-bound fence (whole range strictly before t), grounded directly this session in the corpus-vendored plutus Interval.hs:430-431 (`after h (Interval _ t) = upperBound h > t`) and matching CU-138's mapping (.pascard:32-40); a reviewer reading `after` as 'range starts after t' would demand StartsAfter, which would invert the fence — the leg is recorded as a gap rather than guessed. Deadline 1661612400000 (ms) → 2022-08-27T15:00:00Z, computed this session. License is 'unknown' exactly as the work order pins (W7 user-ruling promotion, corpus record empty) — not inferred from the sibling MuesliSwap pool repo (GPL-3.0, different repo). Parse gate NOT run: lane law bars the parser/compiler; artifact is route-register shell 2, expected to parse per the guide's parse-gate note; controller verifies. Reviewer queued; never self-accepted.
- Lane l88 FAM-1 port (2026-11-13): artifact rewritten from the retired route-register shape to the ep_* locked surface (uses PlutusV3, params ctx, checked as-casts). Preserved checks: SignedBy(owner const) under minting purpose. Verdict battery pairs-2.json CU-129-muesliswap-myield-contracts agrees BASE-vs-HEAD at default and -O1 (pinned pluc) on 11 contexts.
## adabasic

- RECORDED GAP (lane 99 r27): ships no artifact; refuses at check and compile (default, -O 1) with [ABAS-E2279] at line 89 of the .abas. Needs source guard per line-1 comment.
- Diagnostic-vs-capability: the [ABAS-E2279] diagnostic is a shape/type refusal on the DIM projection line, not a capability predicate; the gap is mint-shape gate needing Ctx.Mint per the header.
- Minting purpose unrendered: MINTING CONTEXT validators spell and evaluate on this surface (probe ABA-20-minting-own.abas) — boundary written as a spending stand-in; artifact must not be deployed as either kind of script in the source's place.
- Mint-value gate inexpressible: no mint-value, own-policy-id, or per-token quantity projection and no map-shape equality on this surface (ABA-08).
- Owner-signature leg has an expressible check form (IN Ctx.Signers, ABA-15) but its operand — hardcoded owner PKH a3f48e…274 — has no sanctioned constant-literal spelling (ABA-16, FAM-2 open decision).
- MintingParams relocation into a datum (ABA-24(3) default) set aside with disclosure: the source policy has no datum, and the gate and deadline legs stay inexpressible even with parameters bound (CU-128 posture).
- Deadline leg reads the validity range's upper bound (after h i = upperBound h > t); closed-bound upper fences spell (probe ABA-21-validity-end-fence.abas) but the deadline leg belongs to the unrendered minting policy and is not rendered in this file.
- Recorded gap (ABA-22 rung b): the unit ships no artifact (refuses at line 89); the REJECT is unreached, so no fail-closed posture is deployed and nothing is accepted, rejected, or fail-closed by it. The source accepts single-entry MYIELD mints/burns with owner signature (mints only before the 2022-08-27 deadline).
- No USES and no DIM: the source defines no datum schema (lifted params, no datum in the signature); the unused redeemer gives SELECT CASE nothing to dispatch (CU-108 precedent).
- Parse route `dune exec adabasic -- parse <file>` NOT run — forbidden for this lane (the controller verifies); artifact stands accepted-pending-route pending the controller's parse and the queued senior review.

Lane uncertainties for the reviewer: License written exactly as the ask gave it — unknown; CC-0129 is a W7 user-ruling promotion whose corpus license record is empty, disclosed here per the ask. The `after` helper is pinned as "deadline later than the validity range's end" (mint window closes at the deadline) from corpus IntersectMBO/plutus plutus-ledger-api V1/Interval.hs:429-431 plus the repo README's plain-English "minting must happen before the deadline"; the source actually imports Ledger.after from the legacy plutus-apps package, whose Interval.hs is absent from the corpus checkout, so identical semantics for that re-export is a corroborated inference, not a direct read. date: 2026-09-30 written as pinned by the ask (today 2026-10-02). This lane is first on the unit: no sibling-language CU-129 artifacts exist, so cross-language subject consistency (ABA-23) could not be checked and is left to the controller.

## karda

- Minting purpose inexpressible: the locked surface sanctions spendingValidator, rewardingValidator and mintingValidator, one per artifact (KRD-05; mintingValidator since KRD-27, R3-MK lane merged 2026-10-08 — the KRD-15(2) minting bar is retired); no entry stated, nothing exported (recorded gap stands) - net relation strictly stronger than the source (admits nothing) — re-derivation against the landed boundary is open (R3-MK report §5 assesses this row's legs), not pursued in this lane.
- MINT-SHAPE gate (Minting.hs:97-102) kept as contract-not-code: tx mint view, own-policy symbol, and value-map shape census are unsanctioned views (KRD-15(5)-(6)).
- Token-name literal 'MYIELD' (hex 4d5949454c44, Minting.hs:59) has no frozen locked byte-string spelling (KRD-15(1)).
- Owner key hash (Minting.hs:79) has no sanctioned 28-byte identity-literal spelling (KRD-12, authority lines 1280-1282); no placeholder written and no unresolved symbol left.
- KRD-19(3) parameter relocation set aside (the CU-128 posture): the source declares no datum and the artifact registers no entry that could consume a constrType record.
- Deadline fence (Minting.hs:88) kept as contract-not-code: needs the validity range's upper end, which no documented locked-surface view exposes (tx[`validity;`from] is the effective finite lower bound only, authority lines 978-981); fence direction pinned by the helper (KRD-16): whole validity range strictly before 2022-08-27T15:00:00 GMT.
- Syntax route not run: the ask prohibits running parsers/compilers (the controller verifies); the artifact is comment-only (no bindings, no entry), so `dune exec karda -- check` would exercise header comments only.

Lane uncertainties for the reviewer: 1) The after reading (validity range strictly BEFORE the deadline) is grounded this session: curl of Plutus.V1.Ledger.Interval.hs at the repo's pinned plutus tag cc72a56e (cabal.project line 110) and README.md line 3; concordant with the queued AdaBasic sibling in the unit directory. 2) FLAG for the controller: the queued W7 sibling CU-128 karda describes the same helper as validity range 'strictly after' the deadline; at CU-128's own pinned tag d24a7540 I verified the identical point-vs-end definition this session, so that artifact's fence direction reads inverted - the controller owns reconciliation. 3) License recorded exactly as given ('unknown'); this row is a W7 user-ruling promotion with an empty corpus license record. 4) Reviewer field left 'queued'; senior review pending, never self-accepted. 5) The .abas/.pascard files in the unit directory are parallel lanes' outputs; untouched.

## karda — Lane 90 r18 rewrite (2026-11-22, lane l90-r18-cu-129-karda)

- Locked rewrite landed: anyValidator with the Minting purpose cast (the R3-MK combinator wave retired the KRD-15(2) blocker) and the own currency symbol from the ScriptInfo (m`currencySymbol, FAM-2). All three lifted source constants are pinned: mpTokenName as the hex 4d5949454c44 (six ASCII bytes MYIELD, the locked mint slot's even-length-hex name spelling, KRD-20), mpOwnerPkh as the 28-byte FAM-2 0x key-hash literal, mpDeadline as POSIXTime 1661612400000. Route: `karda check` exit 0 (was comment-only KRD-17, `karda vector: empty`).
- Every leg is code, not contract: MINT-SHAPE is the scalar per-name view plus the count_at/count censuses (KRD-30) plus the name-exactness guard (MYIELD quantity = summed own-policy quantity, so a lone foreign name with nonzero quantity rejects); SIGNER is signatories membership over the 0x literal; the fence is the finite upper end (tx[`validity;`to] < deadline, T-K fail-closed on infinite).
- Net: identical to the source on every ledger-shaped context except two disclosed degenerate corners (both unreachable on chain): an unbounded NegInf upper range rejects here but the source's raw upperBound comparison accepts (a PosInf upper bound rejects on both sides) (fail-closed, README-supported: an unbounded range does not end before the deadline); a zero-quantity foreign-name mint entry accepts here but the source errors (fail-open; canonical mint maps carry no zero entries, and the 2022 deadline is long past so no mint accepts on chain today either way).
- Retired blockers closed by this rewrite: KRD-15(2) minting host (Minting cast), KRD-15(5)-(6) mint views and censuses, KRD-15(1) name spelling (KRD-20 hex), KRD-12 owner-literal spelling (FAM-2 0x), KRD-16 fence direction (upper-end read). KRD-19(3) relocation stays moot (source constants, no datum host needed). No recorded gap remains on this row.
- Value evidence: pinned pluc verdict table (T/l90-karda/r18/verdict_cu129.py) — 5 accepts (burn anytime incl. post-deadline, in-window mint, zero-qty mint, foreign redeemer) + 9 business rejects (post-deadline/infinite-upper mint, unsigned mint/burn/empty-sig, extra name, other-policy extra, empty mint, wrong-name-only) + 1 disclosed degenerate corner (zero-foreign-name, accepts) + 5 purpose rejects + 6 ScriptInfo-mutant rejects + 6 envelope rejects (incl. malformed validity), at default AND -O1, FAILS = 0; fees def cpu 28866432 mem 103113, -O1 cpu 69743866 mem 268194.
- Lane 90 r20 fix (review r18 B1): the r18 shape gate took a whole-mint census (`count = 1`), rejecting an owner-signed burn/mint bundled with another policy's mint that the source accepts (Map.lookup reads only the own-policy map). The rewrite now checks only the own-policy map (`count_at(`script) = 1` + `n = own_total`; no `count` census), so other-policy entries never affect the verdict. Pinned-pluc batteries: the review's 40-row battery (T/l90-karda/r20/replay_cu129.py over the retained .arg files) — all 39 source rows == the source verdict at default and -O1, incl. all three SOURCE-ACCEPTS rows (FAIL = 0; the disclosed unreachable zero-qty corner still accepts); corrected author probe T/l90-karda/r20/verdict_cu129.py (extra-policy cases now expect accept per the source) FAILS = 0 at both levels; fees def cpu 25669038 mem 89955, -O1 cpu 64946276 mem 246932.

## cardalog

- Minting-purpose head narrowing unattested on the locked surface - _ScriptInfo stand-in makes the head match every well-formed V3 purpose (strictly wider than the source's minting-only gate); purpose never swapped to spending_script (CU-203 recorded disposition)
- nOfMYield only-token well-formedness guard (mint value restricted to own symbol must be exactly {MYIELD: n}, else error, including the absent-ownSymbol-key error case; Minting.hs:97-102) unexpressible - no tx mint field (TxInfo field 4) or Value map lookup relation exists
- Burn/mint branch condition (sign of the minted amount n, :86/:88) unexpressible - reads the same gapped mint field; both branches collapse to their shared expressible signer conjunct in one clause (two identical clauses would break the semidet entry)
- after mpDeadline (txInfoValidRange info) fence (:88) unexpressible - no upper-bound validity relation on the locked surface at all (only lower-bound tx_validity_start/2 attested; CU-089 recorded gap); its pinned direction (validity range must end strictly before POSIXTime 1661612400000, i.e. minting is a pre-deadline window; burns exempt) is recorded but unreached
- mpTokenName (hex 4d5949454c44 = "MYIELD", :57-59) and mpDeadline (:80) have call sites only inside gapped legs - recorded in the header, no byte literal or fabricated call on the surface (CLG-10, CLG-19.3; CU-116 disposition)
- Net acceptance relation (CLG-17): weaker than the source - every source-accepted context is owner-signed and satisfies the clause; contexts with non-minting purpose, only-token-guard-violating mints, or post-deadline-ending ranges are also accepted; no source-accepted context is rejected
- Route: accepted-pending-route per A6 - this lane ran no builds, parsers, or compilers (work-order prohibition); the controller verifies the check route; sha256 of the source verified this session (0a376b47...f616, match)
- r31 REWRITE (lane 94 r31, B6): the whole validateMint is now rendered (minting_script/1 head, count + MYIELD pin, N <= -1 / N >= 0 sign split, tx_signer owner, tx_validity_end To <= D-1 fence). Battery CU-129-muesliswap-myield-contracts_battery.py: 16/16 rows match (5 accept, 11 reject), default and -O1. Class FAITHFUL. All five r30 gap bullets above are SUPERSEDED (minting head, mint field, sign split, upper-bound fence, and the MYIELD/deadline call sites are now expressed); the r30 A6 route note is retired (check rc=0, compiles dflt/-O1).

Lane uncertainties for the reviewer: License recorded exactly as the ask gives it (unknown) - this W7 row is a user-ruling promotion with an empty corpus license record; nothing invented or upgraded (disclosed per the ask). The pinned MuesliSwap repo's own 2022 plutus-ledger pin is not vendored in the corpus, so the `after` boundary reading is grounded on the corpus-vendored Plutus (IntersectMBO/plutus c3077e3665ff Interval.hs) plus era-matched plutus-apps usage (SimpleEscrow notLapsed; Escrow escrowDeadline-after/(deadline-1) before), not on the repo's own dependency source. The date field carries the wave-pinned 2026-09-30 from the ask; this session ran 2026-10-02. Reviewer stays queued - a senior review is pending; never self-accepted. Sibling .abas/.karda/.pascard files in the unit directory belong to parallel lanes; untouched.

## Controller unit-level reconciliation (H-4 consistency pass, 2026-10-05)

A single fresh-eyes cross-language pass (the T-31 pattern; read-only)
scored this unit's five cells together post-Q-R and recorded the
controller reconciliation the W7 reviews deferred:

- Subject consistent (the MYIELD owner-mint policy, purpose minting x5; the
decisive upper-bound fence independently derived and agreed in all five).
Rung split traces to census-recorded capability gaps for the owner-signer
leg (cabol decision-exact; pascard/cardalog expressible-subset with
fail-open residual; adabasic REJECT/karda no-entry), EXCEPT two
discretionary edges: adabasic set aside its ABA-24(3) datum-relocation
default and karda its KRD-19(3), citing the CU-128 posture, while
pascard/cardalog carried the leg by literal/typed fact. Both declines
are disclosed per cell with their CU-128 grounding; endorsed as
conservative (the declining cells are strictly stronger, never weaker).
- Ledger reality (sweep-qr-final-reverification.jsonl): 5/5 match the ledger (4 IMPROVE incl. cabol exact; karda HOLD
'empty-vector' — the comment-only artifact, an intentional recorded
posture, N-2 of the H-4 report).
- Disposition: SPLIT ENDORSED (capability-traced + two disclosed conservative edges);
harmonization declined — relaxing the two strict cells would weaken
reviewed accept sets; the capability gaps that forced the rest are
retired by the gap-closure stages and re-expression remains follow-on
work as recorded.

## karda — R4-P2 R4P2K residual disposition (2026-10-13, lane R4P2K)

- Terminal state: recorded-gap; no artifact byte was changed. The artifact stays refused (comment-only KRD-17 gap recording; karda vector: empty at route selection). Blocking form (updated): the minting purpose has its combinator (KRD-27, R3-MK lane merged 2026-10-08; KRD-15(2) minting half retired); the MINT-SHAPE gate (every other leg stands on it) needs the mint value's census under the own symbol — that leg has since gained KRD-30's count_at(`script), coverage open re-derivation; the SIGNER membership leg is the sanctioned form but its subject — the 28-byte owner key hash — has no literal spelling (KRD-12 open decision) and no datum relocation target. The census composition is open re-derivation under KRD-30; the signer-subject gap remains (KRD-12); the R3-purposes half retired with KRD-27. R4-P2 parameterization finding: the census bullet records relocation set aside (the CU-128 posture — the source declares no datum and the artifact registers no entry that could consume a constrType record); the signer subject is identity-valued — KRD-12/SUB-PARAM-1: unsanctioned in source AND sidecar (FAM-2 unchanged) — so the KRD-29 channel cannot carry it either.
- Route evidence: `dune exec karda -- check <artifact>` exit 1 ('karda vector: empty' (comment-only artifact; fail-closed at route selection); re-run 2026-10-13 on branch family/r4p2k-res01). The KRD-29 parameter channel (R4-P1) does not flip this row: see the finding above; the note refresh is the terminal work (goal §0.7; COMMON-LAWS terminal states).

## R4-MO map-operations posture (2026-10-13, lane R4MO)

- The duplicate-keys corner sharpens with the landed probe law (R4-MO
  ship): the strict `map-value-of-key` reads the FIRST matching entry (the
  source's Map.lookup law, now named in the probe contract), so the
  lookup-vs-census divergence is precisely nameable as lookup-first (the
  probe) vs census-every-entry (the existing census probes) on
  non-canonical duplicate keys; ledger-canonical serializers emit unique
  keys (the bullet's own unreachable-corner note).
- No artifact byte change — correct posture (accepted row byte-frozen).

## r29 (lane 94, ADDENDUM 16)
- Class: PARTIAL, rows=8 accepts=3/3 rejects=2/5 dflt_o1_agree=True.
- Battery: test/cardalog/corpus_batteries/CU-129-muesliswap-myield-contracts_battery.py.
- Disclosure: owner-signature leg only; deadline fence, only-token guard, minting-purpose narrowing dropped (3 disclosed rows)
## karda-r37 battery (CU-129-muesliswap-myield-contracts)

- Schema migration only (no verdict change): the r37 battery carries the ORIGINAL's verdict in `expect` (identical here — every row MATCHes), purpose, source_lines, encoder def: quotes, and datum_shape per the r37 format. 21 rows, 10 original accepts, 11 original rejects, 0 DIFFs, 0 wrong-accepts at default and -O1. all MATCH; Net-bullet corrected (PosInf upper rejects both sides; only NegInf diverges).
