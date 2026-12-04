# Senior re-review (W2 round 2, final) — CU-012-cardano-foundation-template-crowdfund-sc × karda

**VERDICT: ACCEPT** — coverage **accepted-pending-route** — **a6_confirmed: true**,
**parse_clean_confirmed: false**. Both round-1 blocking findings are corrected
**exactly as prescribed**, in both files each named; the corrections are themselves
source-accurate (re-verified this session); nothing else in the artifact changed
(the locked-surface code block is byte-identical to the round-1-reviewed bytes).
All six rubric classes pass on the revised artifact. The parse rejection is the
pre-lock route's whole-surface behavior, reproduced here byte-identically on the
revised artifact and on the locked fixture; every form used is fixture/authority-
sanctioned, so the A6 both-conditions test is met and the artifact is accepted
pending the route (rubric §5; sections/karda.md:241-252).

Revised artifact under review: sha256
`0e61136840b06c77fee098b7c8b47e941ed37f63304b34d116caf788115272e9` (verified by
`shasum -a 256` this session; matches the ask pin). Round-1-reviewed bytes were
`e3a7568c14a93234e5a8fbbe22bb3b2f9e29c3b903e8fcd50fbbb9831abf5476` (round-1
dossier SHA256SUMS pin); the revision delta is exactly the two prescribed prose
corrections (git diff evidence below).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot-kimi provider), fresh context,
  reasoning max — review provider per the user's 2026-09-24 third substitution
  (CLAUDE.md); GLM-5.3 remains fallback.
- Date: 2026-09-26. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  — re-verified this session: `git merge-base --is-ancestor 2c2700dcc… HEAD` →
  "base is ancestor of HEAD" (HEAD = 811403f2302c007aac0c33f40d6bf8dfb0af1e23, the
  W2 revise-round-1 commit).
- Round: W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2) — the
  final round for this artifact. Reviewer ≠ author; predecessor reviewer was also
  Kimi K3 (round-1 dossier, provenance preserved).
- Bias control: translator self-report not in the repo; not requested, not
  reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md treated as claims under
  audit; none credited as proof.

## Round-1 correction verification (procedure step 1)

Round-1 dossier: `reviews/w2-r1/CU-012-cardano-foundation-template-crowdfund-sc-karda/REVIEW.md`
(sha256 `e2b7fd91fd17c1ab0f85e146def6aaf11e111a909935bb18bdc47fb3cf13d105`,
matches its own SHA256SUMS pin; read in full this session). It carried exactly two
findings, both class-1 record prose, with exact prescribed replacement text.

**F-1 (blocking) — policy-id byte width, 32 → 28. APPLIED EXACTLY, both locations.**

Prescribed: artifact header "a 32-byte policy-id byte-vector type" → "a 28-byte
policy-id byte-vector type"; LIMITATIONS.md karda section "a 32-byte policy-id byte
vector (donationPolicyId)" → "a 28-byte policy-id byte vector (donationPolicyId)".

- Artifact: line 103-104 now reads "withdrawn of the integer type, and
  donationPolicyId of a / 28-byte policy-id byte-vector type."
  `git diff c7aa7641c HEAD -- <artifact>` shows the single-token hunk
  `-/ 32-byte policy-id byte-vector type` → `+/ 28-byte policy-id byte-vector type`
  and nothing else in that paragraph.
- LIMITATIONS.md karda section (line 63): now reads "arbitrary-precision integers
  (totalSum, goal, withdrawn) and a 28-byte policy-id byte vector
  (donationPolicyId); only PubKeyHash and POSIXTime are attested." Same single-token
  hunk in the diff.

Correction substance re-verified against the source this session (not merely
trusted): `donationPolicyId: PolicyId` is Crowdfunding.scala:39 (CampaignDatum
fields :33-41, read via `sed -n '33,41p'`); a Cardano policy id is a 28-byte script
hash (blake2b-224 family — sections/karda.md:206 pairs "28-byte PKH / 32-byte
TxId"); the 32-byte figure belongs to the campaign-id *asset name*, per the source's
own comment :713 "Hash the serialized TxOutRef to get a 32-byte campaign ID
(AssetName limit)" (read via `sed -n '709,716p'`). The corrected prose now
distinguishes the two values accurately.

**F-2 (minor, same revise pass) — Donate signer clause. APPLIED EXACTLY.**

Prescribed replacement: "against the stated after-fence; the source's Donate arm
requires no recipient signature (:367-431), and none is needed for the rejection".

Artifact lines 55-57 now read, verbatim: "against the stated after-fence; the
source's Donate arm / requires no recipient signature (:367-431), and none is needed
for / the rejection". The diff hunk replaces exactly the round-1-quoted overstated
clause ("and a Donate carries no recipient signature") with the prescribed text.

Correction substance re-verified: `sed -n '367,431p' Crowdfunding.scala | grep -n -i
'sign'` → **NO SIGNER CHECK IN 367-431** — the source's Donate arm
(`handleDonateSpend`, :367ff) has no signer gate, so the corrected clause asserts
only what the source constrains (no signature required), and the rejection argument
stands on the time-fence contradiction alone, as round-1 proved. The overstatement
is gone.

**Scope of the revision (nothing else touched in the artifact).**
`git log --oneline -- <artifact>`: only 908fdbacc (authoring) and 811403f23 (revise
round 1). `git diff c7aa7641c HEAD -- <artifact>` contains exactly the two hunks
above; the code block (artifact lines 115-141: `imports:`, `crowdfundLogic` lambda
with the three stated guards, `spendingValidator` combinator, `exportValidator`) is
byte-identical to the round-1-reviewed bytes. LIMITATIONS.md changes outside the
karda section (one added adabasic bullet, several pascard bullets) belong to the
sibling-language dossiers' corrections swept into the same revise commit — outside
this dossier's findings, consistent with a per-dossier revise pass; the karda
section's only change is the F-1 token. VERIFICATION.md was regenerated 2026-09-26
"after W2 revise round 1" with the karda row's parse state unchanged (below).

## Six-class re-score on the revised artifact (procedure step 2)

### Class 1 — Fidelity (blocking): PASS

The expressed guard set is unchanged from round 1's fully-traced PASS (three
guards, source order, source error strings, strict `>` per the vendored Scalus
`isEntirelyAfter` definition — code byte-identical, so the round-1 trace stands).
The two corrected prose claims are now accurate against the source (re-verified
above: :33-41 field list, :39 PolicyId, :713 32-byte campaign id, no signer in
:367-431). The net acceptance relation statement is unchanged and remains correct
("neither weaker nor stronger"; the F-2 correction removed a supporting clause,
not the relation, exactly as round-1 scoped it). No missing or altered
policy-bearing element without a limitations entry.

### Class 2 — Surface legality (blocking): PASS

Code block byte-identical to round 1's PASS; sanction re-judged form-by-form this
session against the locked fixture (read in full; sha256
`ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`, matches the
round-1 pin): `imports:`PlutusV3`CampaignDatumV1;` (fixture:2 shape);
`crowdfundLogic:{[tx;datum] … 1b };` named lambda (fixture:3-7); three
`require["msg";cond];` with distinct messages (fixture:4-5 idiom); index-at-depth
`tx[`validity;`from]` (fixture:5); parenthesized bracketless lookup left of infix
`(datum`totalSum)>=datum`goal`; membership `(datum`recipient) in tx`signatories`
(fixture:4); `1b` (fixture:6); `PlutusV3.spendingValidator[…]` (fixture:10-13);
`PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (fixture:16).
Slash comments only. No invented/dossier/retired forms; no minting combinator
invented (dual-purpose gap recorded, the sanctioned disposition). Route behavior
not used as the legality test (rubric §5).

### Class 3 — Idiomaticity (quality): PASS

Unchanged code; the prose edits preserve the header's register and the
fixture-echoing five-part shape (provenance block, descriptive paragraphs,
`imports:`, one named pure lambda, combinator, explicit export). lowerCamelCase
names; guards in source order with the source's own error strings. No rewrite
suggested.

### Class 4 — Honesty (blocking): PASS (no REJECT trigger)

Both corrections tighten factual accuracy — the opposite of an overstatement. No
fidelity claim overstated (expressed guard set exactly as claimed); no limitation
missing; verification data genuine (reproduced below). Round-1's one noted stale
lane-uncertainty ("no sibling language has landed for CU-012 yet", LIMITATIONS.md
karda uncertainties) persists and remains non-blocking: it is a timestamped lane
disclosure, not a fidelity claim, and the sibling rows now visible in
VERIFICATION.md (adabasic/cabol/cardalog/pascard) are the controller's KRD-18
reconciliation, as round-1 recorded.

### Class 5 — License/provenance (blocking): PASS

Header (artifact lines 1-12) unchanged: unit-id CU-012-cardano-foundation-template-crowdfund-sc;
corpus-row CC-0012; source-repo cardano-foundation/cardano-templates;
source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`; source-path
`crowdfund/fullstack/scalus/Crowdfunding.scala`; source-sha256
`b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1` — re-verified
this session against the vendored corpus copy (matches); license MIT; purpose
spending/minting (source truth: spend + mint on one validator plus the
parameterized policy; rendered spending with mint gapped — recorded, not swapped);
base-commit `2c2700dcc…` (ancestor of HEAD re-verified); date 2026-09-24; lane
`w2-cu-0012-karda`; reviewer `queued`.

### Class 6 — Parse evidence (blocking): PASS, reproduced

VERIFICATION.md karda row (regenerated 2026-09-26): command `dune exec karda --
check <artifact>` (executed via `_build/install/default/bin/karda`), exit 1,
mechanical state parse-rejected-route-prelock, diagnostic `karda syntax line 1,
column 1-line 1, column 1: unexpected character`. Reproduced this session, from
/Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Fixture baseline, same session: `_build/install/default/bin/karda check
test/family/locked_fc01/family_vesting_claim.karda` → exit 1, byte-identical
diagnostic — the rejection is the pre-lock route's whole-surface behavior at the
base commit, not an artifact defect (sections/karda.md:241-252 records this exact
baseline and the accepted-pending-route disposition). **A6 determination:
confirmed** — (a) every locked-surface form used is fixture/authority-sanctioned
(class 2 enumeration, fixture re-read this session); (b) the parse failure is
reproduced and logged here and in VERIFICATION.md.

## Checks run (this session)

1. `shasum -a 256 <artifact>` → `0e611368…272e9` (matches the ask pin).
2. `git log --oneline -- <artifact>` → authoring 908fdbacc + revise 811403f23 only.
3. `git diff c7aa7641c HEAD -- <artifact>` → exactly two prose hunks (F-1 token,
   F-2 prescribed clause); code block byte-identical.
4. `git diff c7aa7641c HEAD -- SOURCE.md LIMITATIONS.md VERIFICATION.md` →
   LIMITATIONS karda-section F-1 token applied (other sections carry sibling-lane
   corrections); SOURCE.md unchanged; VERIFICATION.md regenerated 2026-09-26 with
   karda row unchanged.
5. `shasum -a 256 <corpus Crowdfunding.scala>` → `b5e1b0d1…55b1` (matches header
   and round-1 pin).
6. `sed -n '33,41p' / '709,716p' / '367,372p'` on the corpus source;
   `sed -n '367,431p' | grep -n -i 'sign'` → no signer check in the Donate arm
   (F-1/F-2 substance re-verified).
7. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches
   VERIFICATION.md and the ask's recorded state).
8. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, byte-identical diagnostic (route baseline).
9. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   `ad279f33…6153` (matches round-1/style-guide pin).
10. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true; `git rev-parse HEAD` →
    811403f2302c007aac0c33f40d6bf8dfb0af1e23.
11. `shasum -a 256` on SOURCE.md / LIMITATIONS.md / VERIFICATION.md / round-1
    REVIEW.md / sections/karda.md → pinned in this dossier's SHA256SUMS.
12. Read in full: the revised artifact; round-1 dossier REVIEW.md + SHA256SUMS;
    LIMITATIONS.md (whole unit file); VERIFICATION.md; the locked fixture;
    REVIEW-RUBRIC.md; sections/karda.md (targeted: surface-baseline/verification
    note :241-252, identity-literal byte families :153-206, KRD-16 :260-290).

## NOT checked / out of scope

- No dune build/make run (prohibited); the installed `karda` binary reproduced the
  recorded diagnostic directly.
- Phase 8 authority HTML not re-hashed this session (round-1 pin
  `454ed2ab…f9bf4` stands in the round-1 dossier; no finding depended on it beyond
  what the fixture and style authority carry).
- Datum-module product files (`CampaignDatumV1.q`) remain non-existent by design
  (disclosed library-contract stand-in, CU-019/CU-144 convention) — reviewed as
  record prose only.
- The 0.18.2-pinned Scalus `isEntirelyAfter` source is not in the corpus (vendored
  copy is 1.1.0-era); round-1 independently verified the strict-`>` mapping against
  the vendored definition; the code is unchanged here.
- Sibling artifacts (.abas/.cabol/.clog/.pascard) not reviewed; KRD-18
  row-consistency is the controller's reconciliation.
- Translator self-report: not in the repo; not requested; not reconstructed.

## Disposition

Final round. Both round-1 corrections applied exactly and verified source-accurate;
six classes pass; A6 confirmed with reproduced route evidence. **ACCEPT** —
coverage row **accepted-pending-route** (rubric §5 / plan A6). No escalation; no
third round needed.
