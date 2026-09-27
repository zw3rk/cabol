# Senior re-review (W2 round 2, final) — CU-018-cardano-foundation-template-escrow-scalu × karda

**VERDICT: ACCEPT** — coverage **accepted-pending-route** (rubric §5 / plan A6).
**a6_confirmed: true. parse_clean_confirmed: false** (the pre-lock route rejects
sanctioned locked-surface forms; reproduced and logged).

Round-1's single blocking finding (F-1, the unscoped "every source-valid Refund
spend rejects here" quantifier) is corrected **exactly as prescribed, in both
files**, and nothing else in the artifact changed. The executable code is
byte-identical to the round-1-reviewed code; every executable form remains
fixture/authority-sanctioned; the parse rejection is the pre-lock route's
whole-surface behavior, reproduced byte-identically here (locked fixture
included). No new findings in any of the six classes.

Revised artifact under review: sha256
`a9dd3ab0dcf21c5923c94fee9b7f2a8180d5a4b913674c905366bafc1687a59a` (verified by
`shasum -a 256` this session; matches the ask's recorded pin).

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); dossier records the actual provider.
- Dossier date: 2026-09-26 (session date).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified
  extant: `git cat-file -t 2c2700dcc…` → `commit`).
- Round: W2 re-review round 2 (campaign plan L-5: revise round 1 of ≤2) — the
  final round for this artifact. Reviewer is not the author lane and is a
  different instance than the round-1 reviewer; translator self-report never
  seen (bias control, plan §9).

## 1. Round-1 correction verification (F-1 — the only blocking finding)

Round-1 dossier:
`reviews/w2-r1/CU-018-cardano-foundation-template-escrow-scalu-karda/REVIEW.md`,
whose SHA256SUMS pins the as-reviewed artifact bytes at `6870c7bf…`. I
reconstructed those bytes from git (`git show
c7aa7641c:<artifact> | shasum -a 256` → `6870c7bf03f7…`, exact match), so the
delta I audited is exactly the round-1→round-2 revision.

`git diff c7aa7641c..HEAD -- <artifact>` shows the **only** change is the
header net-relation paragraph:

- **Artifact header (:57-61)** — the old sentence "Stronger: every source-valid
  Refund spend rejects here (the seller's signature alone does not satisfy the
  stated guard)" is replaced with the prescribed scoped form: "Stronger: every
  source-valid Refund spend the buyer does not co-sign rejects here (the
  source's Refund arm requires only the seller's signature, :175-178; the
  stated guard requires the buyer's membership in the signatory list). A
  buyer-co-signed source-valid Refund spend is admitted here -- the weaker
  sentence covers it." The "Aligned, not a divergence" sentence is preserved
  verbatim and moved to its own comment lines (:62-64). **Applied exactly.**
- **`LIMITATIONS.md` karda bullet 5 (:59)** — the old clause "rejects every
  source-valid Refund spend (seller-only signature)" is replaced with the
  prescribed text: "rejects every source-valid Refund spend not co-signed by
  the buyer (the Refund arm requires only the seller's signature, :175-178); a
  buyer-co-signed source-valid Refund passes the stated guard." **Applied
  exactly.** (The same LIMITATIONS.md diff carries a pascard-section bullet
  rewrite — that is the pascard lane's own round-1 correction, outside this
  dossier's scope.)

**Accuracy of the correction re-verified against the source** (full read this
session, 185 lines, sha256 `0f01f2ac3e…` matching the ask/header/SOURCE.md
pin): the Refund arm (:150-184) requires only
`txInfo.isSignedBy(escrowDatum.seller)` (:175-178) and nowhere forbids
additional signatories; hence a buyer-co-signed source-valid Refund spend
satisfies the artifact's single guard
`require["Buyer must sign deposit transaction";(datum`buyer) in tx`signatories]`
(:90) and is admitted — exactly what the corrected sentences now say. The
header's weaker-direction sentence (:54-56) and the corrected stronger
sentence are mutually consistent; the self-contradiction is gone. The headline
net relation "neither weaker nor stronger" stands.

Non-blocking round-1 observations (no correction demanded, unchanged): header
:62-64's aligned sentence still cites ":51-53" where :53 is the redeemer
decode; the datum-decode claim is exact for :51-52. Recorded, not re-scored.

## 2. Class 1 — Fidelity: **PASS**

Trace re-audited against my own full read of the pinned source
(`…/cardano-templates/cbc86fc5d5a2/escrow/fullstack/scalus/EscrowValidator.scala`):

- Datum `Config` (:14-20): seller, buyer, escrowAmount, initializationAmount —
  artifact header :66-76 declares module `EscrowConfigV1.Config` as constrType
  tag 0 with the four fields in source order; bare-integer Lovelace spellings
  disclosed as module-owned (LIMITATIONS.md:60).
- Redeemer `Action` (:28-31) + dispatch (:59-66): inexpressible on the locked
  combinator (no redeemer passed), recorded at LIMITATIONS.md:54 and header
  :26-31 (KRD-15(4)).
- Boundary (:51-57): getOrFail+to[Config] (:51-52) owned by the combinator's
  required-Just decode; findOwnInputOrFail/credential narrowing (:54-56)
  absorbed as boundary machinery; `Utils.getAdaFromInputs` (:57) machinery for
  the recorded dropped balance legs.
- Deposit signer leg (:76-79) **stated** at artifact :90, message :78
  byte-exact ("Buyer must sign deposit transaction"); legs :85, :88, :90-93,
  :95-100, :102-109 recorded dropped (LIMITATIONS.md:56, header :40-45). ✓
- Pay signer leg (:137-140) stated by the same require; distinct Pay message
  "Only buyer can release payment" (:139, byte-exact) disclosed as dropped in
  favor of the Deposit string (header :80-85, LIMITATIONS.md:61); legs :117-120,
  :127-130, :132-135, :142-147 recorded dropped. ✓
- Refund seller signer leg (:175-178) recorded **unstated** with justification
  (no disjunction idiom attested — KRD-15's sanction list, read this session at
  `sections/karda.md:196-204`, contains membership and comparisons but no
  boolean-or form; conjoining would fabricate a both-parties guard); legs
  :155-158, :165-168, :170-173, :180-183 recorded dropped. ✓
- "No deadline or time fence exists anywhere in the source" (header :23-24):
  verified — the full read finds no validity/deadline reference in any arm.
- Every source line citation in the header and LIMITATIONS karda section was
  checked against the full read — all exact.

## 3. Class 2 — Surface legality: **PASS** (A3 by sanction; A7 clean)

Executable content (my own `grep -vn '^/ \|^/\|^$\|^  /'` on the revised
artifact) is seven lines, each verified this session against the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`, full read):

- `imports:`PlutusV3`EscrowConfigV1;` (:78) — fixture:2 form (KRD-03(1)).
- `escrowLogic:{[tx;datum] … 1b };` (:86-92) — fixture:3-7 policy lambda; pure
  `[TxInfo; Config] -> Bool` body, no library-only forms (KRD-04).
- `require["Buyer must sign deposit transaction";(datum`buyer) in tx`signatories];`
  (:90) — fixture:4 form exactly: string message, parenthesized bracketless
  symbol-key lookup left of infix (KRD-06), membership over the complete
  signatory list (KRD-10).
- `1b` (:91) — Boolean atom success (fixture:6, KRD-07).
- `compiledValidator:PlutusV3.spendingValidator[EscrowConfigV1.Config; escrowLogic];`
  (:97-100) — fixture:10-13 combinator with module-qualified constrType
  reference (KRD-03(3), KRD-14); spending purpose, matching the source's single
  `spend` handler.
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:103) —
  fixture:16 exact (KRD-05).
- Slash comments throughout, `/` at line start or after whitespace (KRD-02);
  my marker scan (`%`, `plutus:`, `on A `, `datum.`, `tx.`, `if`, `else`)
  finds one match, inside comment text (:29) — no pre-lock or cross-language
  forms in code.

The `EscrowConfigV1` import stands as the locked fixture's own `VestingDatumV1`
import does (module resolution is forward work; disclosed at header :66-76 and
LIMITATIONS.md:60).

## 4. Class 3 — Idiomaticity: **PASS**

Code is byte-identical to the round-1-reviewed code (git diff touches only
header comment prose); the round-1 idiomaticity findings (single locked layer,
A1 provenance block as q slash comments, four-part skeleton in fixture order,
guard-clause + `1b`, plain membership signer check, lowerCamelCase bindings)
carry over and are confirmed by my own read against the fixture and
`sections/karda.md`. KRD-09 N/A (no time fence in source — verified). No
non-idiomatic-but-legal constructs found.

## 5. Class 4 — Honesty: **PASS**

The one false quantifier found in round 1 is corrected in both files (§1);
every claim I independently re-tested is accurate: all source line citations
(§2), "no deadline or time fence" (full read), "no disjunction idiom attested"
(KRD-15 sanction list read this session), source sha256 `0f01f2ac…`
(recomputed), mechanical parse state (reproduced byte-identical, §7).
VERIFICATION.md (regenerated 2026-09-26, read this session) records the karda
command, exit 1, state `parse-rejected-route-prelock`, and the exact
diagnostic — genuine. No rubric class-4 trigger: fidelity is not overstated,
no limitation is missing, verification data is not fake.

## 6. Class 5 — License/provenance: **PASS**

Header block (:1-12) unchanged and complete: unit-id
`CU-018-cardano-foundation-template-escrow-scalu` ✓; corpus-row `CC-0018` ✓;
source-repo `cardano-foundation/cardano-templates` ✓; source-commit
`cbc86fc5d5a25daece94666a9e6f1c48368c1c72` ✓ (pinned tree dir `cbc86fc5d5a2` is
its 12-char short form); source-path
`escrow/fullstack/scalus/EscrowValidator.scala` ✓ (file read in full at that
path); source-sha256 `0f01f2ac…` ✓ recomputed this session; license MIT ✓
(pinned-tree `LICENSE` head read this session: "MIT License / Copyright (c)
2025 Cardano Foundation"; no GPL/AGPL — A8 clean); purpose spending ✓ (source
overrides only `spend`; artifact uses `spendingValidator`); base-commit
`2c2700dcc…` ✓ (`git cat-file -t` → commit); date 2026-09-24 (W2 work-order
date) ✓; lane `w2-cu-0018-karda` (wave zero-padding convention) ✓; reviewer
`queued (…)` — correct for the authoring lane per KRD-19(1).

## 7. Class 6 — Parse evidence: **PASS** (reproduced this session)

VERIFICATION.md:32-35 records command `dune exec karda -- check <artifact>`
(executed via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.

Reproduced by me with the ask's exact command from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical diagnostic and exit code. Baseline confirmed this session: the
locked fixture itself rejects identically
(`karda check test/family/locked_fc01/family_vesting_claim.karda` → same
diagnostic, exit 1), so the rejection is the pre-lock route's whole-surface
behavior — evidence, not a defect (A6; rubric §5). The prebuilt executable
(`_build/install/default/bin/karda -> ../../../default/src/karda/karda_main.exe`,
dated Sep 13, predating the base pin) was used as-is; no build run (ask
prohibition).

## 8. A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is
sanctioned by the locked fixture, the Phase 8 authority (LD-K3), and the style
guide — enumerated form-by-form in §3, each verified against my own fixture
read this session. (b) The parse failure is reproduced and logged —
VERIFICATION.md and my own run, byte-identical (§7). The artifact stands
accepted-pending-route; nothing was weakened to please the pre-lock route.

## 9. Findings summary

None. Zero findings in all six classes; the sole round-1 blocking finding F-1
is verified corrected exactly as prescribed in both files (§1).

| id | class | severity | finding | status |
|----|-------|----------|---------|--------|
| F-1 (round 1) | 1 (fidelity, recording) | blocking | "every source-valid Refund spend rejects here" false in the buyer-co-signed corner (`…karda:57-58`, `LIMITATIONS.md:59`) | **corrected** — scoped form applied verbatim in both files; accuracy re-verified against source :150-184 |

## 10. Checks run this session (evidence index)

1. `shasum -a 256 <artifact>` → `a9dd3ab0dc…` (matches the ask's recorded
   revised-artifact pin).
2. `git show c7aa7641c:<artifact> | shasum -a 256` → `6870c7bf03…` (matches the
   round-1 dossier's pinned as-reviewed bytes; confirms the audited delta).
3. `git diff c7aa7641c..HEAD -- <artifact>` and `-- <LIMITATIONS.md>` → the
   F-1 text corrections and nothing else in the karda artifact/section (a
   pascard-section bullet also changed — the sibling lane's own round-1
   correction, out of scope here).
4. Full read of the pinned corpus source (185 lines; `shasum -a 256` →
   `0f01f2ac3e…` matches ask/header/SOURCE.md pin) — trace audit §2 and F-1
   accuracy §1.
5. Full read of the revised artifact, LIMITATIONS.md, VERIFICATION.md; the
   rubric; the locked fixture `family_vesting_claim.karda`; KRD-15 sanction
   list at `sections/karda.md:196-235` (no disjunction form sanctioned);
   pinned-tree `LICENSE` head (MIT).
6. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   byte-identical to VERIFICATION.md (§7); same command on the locked fixture
   → identical rejection (baseline).
7. Executable-line extraction (`grep -vn '^/ \|^/\|^$\|^  /'`) → seven code
   lines; marker scan for pre-lock/foreign forms (`%`, `plutus:`, `on A `,
   `datum.`, `tx.`, `if`, `else`) → one match, comment text only (:29).
8. `git cat-file -t 2c2700dcc…` → commit (base extant);
   `ls -la _build/install/default/bin/karda` → symlink dated Sep 13, prebuilt,
   predating the base pin.

## 11. What I did NOT check

- **No builds, no dune, no make** (ask prohibition); the prebuilt install tree
  was used as found. No corpus code executed; no writes outside this dossier.
- **No semantic execution** of the artifact: no locked karda route exists at
  base; accept/reject reasoning derives from the fixture/authority combinator
  contract and the source read, not from a run.
- **Sibling language artifacts** (.abas/.cabol/.clog/.pascard) and their
  VERIFICATION.md rows — other reviewers own them; the pascard-section
  LIMITATIONS.md change in the same revision diff was noted but not scored.
- **`EscrowConfigV1` module shape not byte-verified** (not in the repo at base;
  controller/library-owned, pending-route — same standing as the locked
  fixture's own `VestingDatumV1` import; disclosed at header :66-76 and
  LIMITATIONS.md:60). The constrType field order/tag was audited against the
  source case class (:14-20), not against a module file.
- **The round-1 dossier's own full check set** (vendored scalus
  `Utils.getAdaFrom*` definitions, CU-008/CU-011/CU-040 precedent files) was
  not re-run end-to-end; I re-verified every claim bearing on the F-1
  correction and the seven executable forms directly, and the code under those
  claims is byte-identical to what round 1 verified.
- **Translator self-report**: not in the repo; not requested or reconstructed
  (bias control, plan §9).
