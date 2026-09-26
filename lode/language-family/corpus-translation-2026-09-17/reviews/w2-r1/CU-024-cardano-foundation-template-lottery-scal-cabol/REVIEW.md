# REVIEW — CU-024-cardano-foundation-template-lottery-scal × cabol (W2, round 1)

**Verdict: ACCEPT** (record `accepted-pending-route`: a6_confirmed = true; the pre-lock
route rejects the locked-surface forms exactly as the style-guide A6 caveat predicts).

- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
- Review date: 2026-09-26. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.cabol
  (sha256 bceb4654741ff4c5c9daecc2151b2b5ad5b95489dc1c67dd8b8f4ceaab2000dd — matches the
  review ask; re-hashed by me with `shasum -a 256`).
- Source of record: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72,
  lottery/fullstack/scalus/LotteryValidator.scala — read IN FULL (307 lines) from the corpus
  snapshot; sha256 11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3
  re-verified by me; matches the expected value in the ask and SOURCE.md:9.
- Rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes).
- Bias control: no translator self-report was consulted; SOURCE.md/LIMITATIONS.md/VERIFICATION.md
  claims were treated as claims under audit, never as proof. None failed audit.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of LotteryValidator.scala (read in full) is traceable in the
artifact or recorded in LIMITATIONS.md. Trace by source leg (artifact line refs):

- Datum/redeemer shapes: `State` 4-field Constr 0 (source:15-21) → STATE-DATUM OPTIONAL
  with fields in source order (artifact:232-242); `LotteryState` Empty/PlayerOneRevealed/
  PlayerTwoRevealed = Constr 0/1/2 (source:23-26) → WHEN CONSTR 0 ()/1 (P1-LEN, P1-PKH)/
  2 (P2-LEN, P2-PKH) (artifact:270, 420, 504); `Action` RevealPlayerOne/RevealPlayerTwo/
  Lose/Timeout = Constr 0/1/2/3 (source:29-33) → inner EVALUATE MATCHING REDEEMER arms
  with matching arity (Lose binds preimage+winnerOutputIdx, artifact:454, 537). Enum-tag
  by declaration order follows the Scalus derives; disclosed in banner:28-34.
- Preamble (source:76-77 findOwnInputOrFail + getLovelace): spelled as `== 1` script-input
  census + `sum-input-value-at-script` (artifact:261-268). Strengthening on multi-UTxO
  spends and the post-datum-guard ordering are disclosed (banner:85-93; LIMITATIONS.md
  cabol bullets 3-4). Probe existence verified at the base pin (src/cps/transform.ml
  dispatch: `count-tx-inputs-at-script` :1337, doc :2756; `sum-input-value-at-script` :1503).
- Datum required (source:80 getOrFail "Datum not found"): `IF STATE-DATUM IS NOT OMITTED …
  ELSE REJECT BECAUSE "DATUM NOT FOUND"` (artifact:260, 588-589). Exact.
- Empty/RevealPlayerOne (source:86-128): sha2_256(preimage)==playerOneSecret (:88-89 →
  artifact:277-284); exactly-one continuation (:91-96 → artifact:288-294); inline-datum
  expect (:100-103 → read-probe fail-closed NoInlineDatum, disclosed banner:99-100,
  confirmed against the pin doc comment for `read-output-datum-field-int` :3230 "asserts
  its datum is an inline OutputDatum"); PlayerOneRevealed transition with
  length==preimage.length and declared-pkh-signed (:106-114 → artifact:299-321); secrets/
  deadline unchanged (:117-128 → artifact:323-348). Field indices 0/1/2/3 match source
  State order; length is field 0 and pkh field 1 of the nested constr, matching
  PlayerOneRevealed(length, pkh).
- Empty/RevealPlayerTwo (source:130-172): mirror with tag==2 and playerTwoSecret
  (artifact:349-415). Exact.
- Empty catch-all (source:174-175 "Too early…"): WHEN OTHER REJECT (artifact:416-418).
  Covers Lose/Timeout in Empty and malformed tags; verdict-identical decode difference
  disclosed (LIMITATIONS.md cabol bullet 13).
- PlayerOneRevealed/RevealPlayerOne fails (source:188-189) → artifact:423-426.
- Winning reveal by player two (source:190-201): hash check (:191-193 → 434-441);
  `isEntirelyBefore(revealDeadline)` (:196-199 → `VALIDATE TIME-RANGE … IS BEFORE
  REVEAL-DEADLINE OF STATE-DATUM`, 442-445); total-length mod 2 == 0 (:200-201 →
  `COMPUTE WS-TOTAL = P1-LEN + WS-PRE-LEN`; `COMPUTE WS-PARITY = FUNCTION
  MOD-INTEGER(WS-TOTAL, 2)`; `IF WS-PARITY IS NOT EQUAL TO 0 REJECT "UNLUCKY"`, 446-453).
  No payout leg in source — preserved, not strengthened (artifact:432-433 comment;
  LIMITATIONS.md bullet 10). Confirmed source :200-201 ends the arm.
- Lose by player two (source:203-219): hash check (:205-207 → 461-468); indexed winner
  output with pubkey-credential==playerOnePkh and lovelace >= pot (:210-219 → disclosed
  proxy `value-paid-to-pubkey(P1-PKH, ada, ada) >= WS-POT`, 469-475). Proxy direction
  (weaker: sums across outputs, ignores the runtime index; "Winner must be pubkey" holds
  only because the proxy counts pubkey outputs exclusively) recorded in banner:101-111
  and LIMITATIONS.md bullets 7-8. L2-WINNER-IDX bound but unused — disclosed "kept for
  shape" (artifact:176, 460).
- Timeout by player one (source:221-237): hash check (:223-225 → 481-488);
  `isEntirelyAfter` (:227-230 → `IS AFTER`, 489-492); paysAtLeast (:234-237, helper
  :299-305 → proxy, 493-499) with the one-output-vs-sum split-payout corner recorded
  (banner:112-115; LIMITATIONS.md bullet 9).
- PlayerTwoRevealed branch (source:241-294): full mirror (artifact:504-583) — already-
  revealed fail (:243-244 → 533-536), winning reveal by player one (:245-257 → 508-532),
  Lose by player one (:259-274 → 537-556), Timeout by player two (:276-293 → 557-579).
- Exhaustiveness: source has no catch-alls on the revealed-state matches (enum-exhaustive
  after decode); artifact adds CBL-14/15-mandated WHEN OTHER REJECTs (artifact:500-502,
  580-582, 584-585) — verdict-identical, disclosed (LIMITATIONS.md bullet 13).
- Purpose: spending-only source (`Validator.spend`); artifact declares TAG 1 SPENDING-INFO
  (artifact:226) and no SCRIPT-PURPOSE per LD-C3/CBL-04; non-spending purposes reject at
  the TAG 1 boundary (banner:131-133). Purpose never swapped.
- Time-helper strictness (the policy-bearing operator): I verified the banner's claim
  (banner:66-73) against the corpus's pinned scalus checkout
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/
  cardano/onchain/plutus/v1/Contexts.scala` — `isEntirelyAfter` reduces to strict
  `F > t` on the effective lower bound, `isEntirelyBefore` to strict `T < t` on the
  effective upper bound, non-finite → false in both. `IS AFTER`/`IS BEFORE` are the
  correct spellings; matches CBL-27's pinning discipline.
- Recorded deviations all confirmed present and accurate: PIC X(32) preimage binds vs
  arbitrary-length source preimages (LIMITATIONS.md bullet 1; source docstring :62-65
  verified); WS-OWN-HASH disclosed placeholder (bullet 2; CBL-30(3)); ==1 input census
  strengthening (bullet 3); credential-vs-full-address continuation keying (bullet 5;
  source :92,:137 verified full-address equality); inline-datum via probe (bullet 6);
  Lose proxy (bullet 7); pubkey-credential arm (bullet 8); paysAtLeast sum corner
  (bullet 9); winning-reveal payout absence preserved (bullet 10); VALIDATE reason-literal
  absence diagnostic-only (bullet 11); LENGTH-BYTES/MOD-INTEGER flagged (bullet 12 —
  line cites transform_expr.ml:871/951 verified EXACT at the pin); WHEN OTHER vs decode
  (bullet 13). Net acceptance relation sentence present (banner:125-133; LIMITATIONS.md)
  and matches my independent analysis: strengthened reject-only at the census and
  placeholder corners, weaker exactly at the recorded proxy corners.

Non-blocking observation (not scored as a finding): the preimage-bind limitation names
the >32-byte divergence explicitly; the <32-byte sub-case (reject at the bind, or padded
bind feeding a 32-valued LENGTH-BYTES read, which for odd lengths flips the parity leg)
is covered by the general "arbitrary-length vs PIC X(32)" disclosure but not spelled out.
It creates no new attack surface (a cooperating committer controls the commitment anyway;
the second-revealer-knows-outcome property is inherent to the source, docstring :50-54)
and the disclosure class is recorded, so it does not warrant a revise round; a future
polish could name it in one clause. The sibling CU-023-cabol (ACCEPT, this wave) discloses
the analogous fixed-width corner at comparable granularity.

## Class 2 — Surface legality (blocking): PASS

Every form used is sanctioned by LOCK, the Phase 8 authority, or the style guide; no
invented syntax, no cross-language leakage. Sanction table (form → authority):

- Tagged positional LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0` / `02 TX-INFO USAGE DATA
  TAG 0` / FILLER-per-skipped-field with `*>` comments / `03 TIME-RANGE USAGE
  POSIX-TIME-RANGE` / `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC` /
  `02 REDEEMER USAGE DATA` / `02 SPENDING-INFO USAGE DATA TAG 1` / `03 SPENDING-REF USAGE
  DATA TAG 0` / `TX-ID PIC X(32) USAGE BYTE-STRING` / `TX-INDEX USAGE INTEGER` /
  `STATE-DATUM USAGE DATA TAG 0 OPTIONAL` with typed children (artifact:200-242) —
  LD-C3's canonical block verbatim + LOCK:10-43; CBL-09. The 16 FILLER slots match TxInfo's
  field count exactly (LOCK:12-29).
- No SCRIPT-PURPOSE on the tagged linkage; purpose in the A1 banner (`* purpose: spending`,
  artifact:8) — LD-C3/CBL-04 exactly.
- Typed usages PAYMENT-KEY-HASH / POSIX-TIME / POSIX-TIME-RANGE / BYTE-STRING / INTEGER /
  OPTIONAL / OCCURS DYNAMIC — CBL-09's locked list; FAM-2 ledger entry ("A value used as a
  payment key hash has static type PaymentKeyHash"). USE in WORKING-STORAGE bind targets
  (P1-PKH/P2-PKH artifact:179,181; WS-NEW-STATE USAGE DATA :169) is the same locked type
  discipline applied to decoded values — CU-040 (W1 r2 ACCEPT) has `WS-OUT-STATUS USAGE
  DATA`; CU-029/CU-210 (W2 siblings) carry WS PAYMENT-KEY-HASH. Form sanctioned; position
  consistent with the campaign.
- `IF STATE-DATUM IS NOT OMITTED` — LOCK:47.
- `EVALUATE MATCHING <x> [OF <y>] … WHEN CONSTR n (binds) … WHEN OTHER` incl. empty binds
  `()` and nesting — CBL-15; FC05:68-88; qualified-OF precedent CU-123:234,337 (W1 r2
  ACCEPT); empty-binds precedent CU-005/006/007/008/011/018/022; nesting precedent
  CU-123 (REDEEMER outer, datum-field inner; this artifact nests datum-state outer,
  REDEEMER inner — same structural composition).
- `VALIDATE SIGNATURE OF <x>` bare — FC07:37, FC05:75; `VALIDATE TIME-RANGE OF TX-INFO OF
  SCRIPT-CONTEXT IS BEFORE|IS AFTER <d> OF STATE-DATUM` — LOCK:50-51 qualified shape with
  grammar-sanctioned operators (`<validate-statement>` grammar:149-150); strictness per
  CBL-27 verified against the pinned Scalus source (above).
- Word relationals only (`IS NOT EQUAL TO`, `IS LESS THAN`) — CBL-13; byte-string
  inequality via IS NOT EQUAL TO — FC05:79.
- `CALL` spellings — all ten verified present in the base-pin dispatch table
  (src/cps/transform.ml @2c2700dcc): count-tx-inputs-at-script (:1337), sum-input-value-
  at-script (:1503), count-tx-outputs-at-script (:1397), read-output-datum-field-data/
  -int/-bytes (:3349/:3230/:3327), data-constr-tag (:2850), data-constr-field-int/-bytes
  (:2912/:2918), value-paid-to-pubkey (:2734), sha256 (:3514). Arity of every call site
  matches the pin's doc comments. LD-C4 (documented builtin spellings only).
- `MOVE FUNCTION LENGTH-BYTES(…) TO …` — FC05:78 idiom; `COMPUTE <id> = <id> + <id>` and
  `COMPUTE <id> = FUNCTION MOD-INTEGER(<id>, 2)` — grammar:143 with `<factor> ::=
  <function-call>` (grammar:198-202); LENGTH-BYTES/MOD-INTEGER in the GRAMMAR §6
  catalogue (:209,:211) and implemented at the pin (transform_expr.ml:871-872, :951).
- `PIC X(28) VALUE SPACES` disclosed placeholder — CBL-30(3) (CU-084 r2-verified).
- `PIC X(1) VALUE x""` empty-hex ADA selectors — implemented at the pin (lexer.mll
  :73-94 hex_to_byte_string accepts even length incl. 0); W1-accepted idiom (CU-040 r2
  ACCEPT; also CU-007/011/012/023/106/123).
- `REJECT BECAUSE "<reason>"` on every failure path, fall-through `ACCEPT` — CBL-07.
- Single self-contained file; no COPY/import/pseudo-import/embedded UPLC — CBL-24/A7
  (grep sweep: `==`/`!=`/`&&`/`||`/`//`/`#`/`switch`/`import` occur only inside column-7
  comment prose; no tabs — awk verified; all 216 comment lines put `*` in col 7).
- Column discipline: Area A headers at col 8 (IDENTIFICATION:13, ENVIRONMENT:135, DATA:139,
  PROCEDURE:244, END CONTRACT:591), sentences in Area B — CBL-02/LD-C1.
- Route behavior is NOT the legality test (rubric §5): the pre-lock route's rejection is
  expected and reproduced (class 6); judged by sanction, the artifact is clean.

## Class 3 — Idiomaticity (quality): PASS

Reads like the canonical FC family: four divisions in fixed order (CBL-01); COMPILER-TARGET
CARDANO-UPLC-V3 (CBL-05); named verb-noun paragraph VALIDATE-LOTTERY (CBL-06/CBL-20);
long-form provenance+datum-shape banner in col-7 comments (CBL-03, FC05:6-32 long form);
numbered policy steps as comments (artifact:247-258, FC04 style); WS- scratch prefix and
per-arm bind groups explicitly in the FC05 idiom (CBL-21; artifact:173-196); PIC
conventions per CBL-22 (X(28) pkh, X(32) digests/secrets, S9(18) COMP-5 ints/times);
qualified OF access throughout, no host-language paths (CBL-12); WHEN OTHER on every
EVALUATE (CBL-14/15). Mirrored arms reuse the source's own reason strings ("FRAUDULENT
ATTEMPT" ×8 etc.) — CBL-07's distinct-literal rule is satisfied per distinct policy check;
the reuse mirrors the source's own identical messages (source:89/133/193/207/225/248/263/
280) and is the fidelity-preserving choice, consistent with the FC06 shared WHEN-OTHER
literal precedent. The one novel-but-sanctioned position (typed USAGE in WS bind targets)
is noted in class 2; it is clearer than the plain-PIC alternative and shared with two W2
siblings. No rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

Every auditable claim passed; none credited as proof without independent verification:

- Banner source-line citations (15+ refs: :76-77, :84-176, :88-89, :91-114, :100-103,
  :117-128, :132-158, :174-175, :186-238, :188-201, :203-219, :221-237, :241-294,
  :245-257, :259-274, :276-293, :299-305, docstring :35-65/:62-65, datum :15-26,
  redeemer :29-33) — all checked against my full read of the source; all accurate.
- "implemented at the base pin (transform_expr.ml:871, 951)" — exact (git show
  2c2700dcc:src/cps/transform_expr.ml; LENGTH-BYTES at :871-872, MOD-INTEGER at :951).
- "scalus 0.18.2 per the source build.sbt" — verified (`val scalusVersion = "0.18.2"` in
  the pinned repo's lottery build.sbt).
- Time-mapping strictness "verified at the pinned snapshot scalus-core v1/Contexts.scala
  253-270" — reproduced at the corpus's scalus checkout (see class 1); the definitions sit
  at those lines and are strict/non-finite-rejecting as claimed.
- "read probes' fail-closed NoInlineDatum behavior" — matches the pin's doc comment for
  read-output-datum-field-int (:3230, "asserts its datum is an inline OutputDatum").
- Precedent claims (CU-040 round-1 F-1 probe basis, CU-022 conventions, CU-084 r2
  placeholder, CU-006 compositions) — CU-040-cabol w1-r2 REVIEW.md verified ACCEPT with
  a6_confirmed true; the w1-r2 wave record shows the campaign accepted these idioms.
- "reviewer: queued" — correct for round 1 (CBL-30(1)); no self-acceptance anywhere.
- LIMITATIONS.md exists, is per-language, states the net acceptance relation (CBL-28), and
  contains no claim I could falsify. The cabol lane uncertainties are honest about the
  unverified corners (arity enforcement, >32 decode behavior, pending-route status).

Non-blocking observations (recorded, not scored): (i) the corpus's scalus checkout
ea3f939bdc3b postdates the template's 0.18.2 pin — the pascard sibling records this
caveat, the cabol records do not restate it; the verified helper semantics are standard
interval math and the claim as written ("verified at the pinned snapshot …") is literally
true, so this is completeness polish, not overstatement. (ii) the <32-byte preimage
sub-case granularity noted in class 1.

## Class 5 — License/provenance (blocking): PASS

- Header (artifact:1-12) carries every A1 field: unit-id, corpus-row CC-0024, source-repo,
  pinned commit, source path, source sha256 (re-verified by me), license MIT, purpose
  spending, base commit, date, lane, reviewer.
- MIT confirmed in the pinned repo: repositories/cardano-foundation/cardano-templates/
  cbc86fc5d5a2/LICENSE reads "MIT License / Copyright (c) 2025 Cardano Foundation".
- `reviewer: queued` — correct for a round-1 artifact (CBL-30(1)).
- Header `date: 2026-09-24` / DATE-WRITTEN "2026-09-24" is the wave-wide lane-authoring
  date (all 12 W2 cabol artifacts carry 2026-09-24; W1 artifacts carried their own wave
  date); SOURCE.md:12 and VERIFICATION.md:3 carry the 2026-09-26 integration date, and the
  authoring commit 908fdbacc is dated 2026-09-26 (git log verified). Consistent; not a
  header error.
- Lane id `w2-cu-0024-cabol` matches the uniform campaign convention (30/30 cabol
  artifacts surveyed use `w{1,2}-cu-00NN-cabol`, including all W1-accepted ones).
- SOURCE.md cabol section: purpose spending ✓, artifact path ✓; "Provenance verified by
  lane: yes" — I independently re-verified provenance; no contradiction.

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cabol block (lines 16-21) records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and the first diagnostic line. I reproduced it myself:

```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.cabol
examples/corpus-idiomatic/cardano-2026-08-29/CU-024-cardano-foundation-template-lottery-scal/CU-024-cardano-foundation-template-lottery-scal.cabol:1:48: Unknown usage type: PAYMENT-KEY-HASH
   1 |       * unit-id: CU-024-cardano-foundation-template-lottery-scal
     |                                                ^
EXIT=1
```

Byte-identical first diagnostic line to VERIFICATION.md:21 and to the ask's expectation.
(Pre-built executable `_build/install/default/bin/cabol` → default/src/cabol.exe; per
lane law I ran no build — none was needed, the executable exists and ran.)

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses
is authority-sanctioned — the class-2 sanction table enumerates each form against
LOCK/LD-C3/FAM-2/CBL/FC precedents, and the rejected token family (typed USAGEs, TAG
linkage) is exactly what CBL-09 locks and the style-guide A6 caveat predicts the pre-lock
route rejects. (b) The parse failure is reproduced (above) and logged in VERIFICATION.md.
Per rubric §5 the artifact may be recorded `accepted-pending-route`; no weakening was
demanded or needed.

## Checks run (all by me, this session)

- `shasum -a 256` on the artifact → bceb4654…00dd (matches ask); on the corpus source →
  11e89890…1bd3 (matches ask/SOURCE.md); on LOCK → e04afa5e…9e3c (matches style-guide
  pin); on PHASE8-DESIGN-ACTIONS.html → 454ed2ab…9bf4 (matches style-guide pin).
- Read in full: artifact (591 lines); LotteryValidator.scala (307 lines); REVIEW-RUBRIC.md;
  sections/cabol.md (style guide incl. CBL-27..30); locked exemplar LOCK; FC05 ref.cabol;
  SOURCE.md; LIMITATIONS.md; VERIFICATION.md.
- `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic byte-identical
  to VERIFICATION.md (class 6, above).
- `git show 2c2700dcc:src/cps/transform.ml` greps — all ten CALL spellings + arities +
  doc comments (probe table) verified at the base pin.
- `git show 2c2700dcc:src/cps/transform_expr.ml` — LENGTH-BYTES :871-872, MOD-INTEGER
  :951 (LIMITATIONS.md's exact line cites confirmed).
- `git show 2c2700dcc:src/parser/lexer.mll` :73-94 — empty hex literal accepted.
- Grammar doc greps: validate-statement :149-150, evaluate :129, move/compute :140/:143,
  factor/function-call/function-name :198-215.
- Pinned Scalus helper semantics: sed 240-280 of the corpus's scalus ea3f939bdc3b
  v1/Contexts.scala — isEntirelyAfter/isEntirelyBefore strict, non-finite → false.
- Template build.sbt — `scalusVersion = "0.18.2"`.
- Template LICENSE — MIT, Cardano Foundation.
- Campaign-convention sweeps (grep/awk over examples/corpus-idiomatic/*/*.cabol):
  WHEN CONSTR 0 () ×7 precedents; x"" idiom ×8 (incl. W1-accepted CU-040); qualified
  EVALUATE MATCHING OF (CU-006, CU-123); nested EVALUATE MATCHING (CU-123 ×2, CU-149 ×9);
  WS USAGE DATA (CU-040); WS PAYMENT-KEY-HASH (CU-029, CU-210); lane-id and date
  conventions uniform across all 30 cabol artifacts; no tabs; all comments col-7.
- Phase 8 ledger: FAM-2 and LD-C3 entries read (python3 json) — typed-identity rule and
  canonical LINKAGE block confirmed.
- Sibling dossiers read for convention: w2-r1/CU-023-…-cabol (ACCEPT, same wave/lottery
  family), w1-r2/CU-040-…-cabol (ACCEPT, a6_confirmed true).
- `git log` on the artifact — authored in 908fdbacc (2026-09-26).

## NOT checked (out of scope or not runnable)

- No execution/compilation of the artifact and no UPLC-level semantic run (review gate is
  parse-level; lane law forbade building; the locked-surface route does not exist at the
  base pin).
- The unit's other four language cells (.abas/.clog/.karda/.pascard) — own reviewers.
- Probe IMPLEMENTATIONS beyond doc comments/dispatch (no UPLC execution of
  value-paid-to-pubkey etc.).
- Scalus 0.18.2 sources proper (not in the corpus); used the corpus's pinned scalus
  checkout ea3f939bdc3b — the same basis the lane used; skew noted under class 4.
- EVALUATE MATCHING arity-enforcement and >32-byte bind decode behavior (compiler-defined,
  unexercised at this pin; recorded by the lane as uncertainties — I agree they are
  uncertainties, and they do not change any verdict-relevant acceptance corner).

## Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review date
2026-09-26. W2 review round 1 (campaign plan T-21). I am not the authoring lane; no
translator self-report was consulted at any point.
