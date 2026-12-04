# REVIEW — CU-064-cardano-ambassador-tool-validators x karda (W5 round 1)

**VERDICT: ACCEPT** (accepted-pending-route; a6_confirmed = true)

- unit_id: CU-064-cardano-ambassador-tool-validators
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.karda
- artifact sha256 (verified this session, `shasum -a 256`): 2f7886e44e9bc8a91680214c69428d2ad9442444e74c2d095973eeb984ef9a65 (matches the ask's expected value)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); reviewer never the author lane
- review date: 2026-09-29; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; W5 review round 1 (campaign plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes)
- bias control: translator self-report neither seen nor requested; SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as controller-assembled claims under audit, none credited as proof

The artifact is a fail-closed (KRD-17(b)) spending validator whose policy body is the
constant Boolean `0b`; every policy-bearing element of the pinned source
(on-chain/validators/proposal/spend.ak, 29 lines, read in full, sha256 verified) is
either owned by the locked combinator's boundary, recorded as an inexpressibility gap
with accurate source-line citations and correct rule ids, or mapped in the header; the
net acceptance relation ("strictly stronger") is stated in the artifact header and is
true. Every locked-surface form is fixture/authority/style-guide sanctioned, and the
pre-lock route rejection is reproduced and logged. No findings in any of the six rubric
classes. Three non-blocking observations are recorded in §7.

## Class 1 — Fidelity (blocking): PASS

Full inventory of the source (spend.ak read in full this session; every line cited
below verified against the file):

- Validator parameter `oracle_nft: PolicyId` (spend.ak:7) → relocated into the datum
  module record as the single field of the `ProposalDatum` constrType (artifact header
  lines 93-98), the KRD-19(3) default, disclosed in header and LIMITATIONS (karda
  section line 53) as an instance/trust-model change. The locked surface has no
  parameter construct and no sanctioned identity-literal spelling (KRD-12/KRD-19(3)),
  so relocation (not a fabricated literal) is the sanctioned default.
- `spend(\n _datum: Option<ProposalDatum>,\n _,\n utxo: OutputReference,\n self: Transaction,)`
  (spend.ak:8-13):
  - `_datum` never read (spend.ak:9) → required-Just datum stand-in module
    `ProposalDatumV1` (artifact lines 88-110); acceptance-moot under the `0b` body —
    correctly reasoned and recorded (LIMITATIONS karda line 51).
  - redeemer `_` never read (spend.ak:10) → no redeemer reaches the locked
    `[tx;datum]` policy; not separately recorded, but the source itself imposes no
    redeemer condition, so there is no policy to lose (header lines 22-25 state the
    "no redeemer selection" reading).
  - `utxo: OutputReference` → owned by the combinator's raw context decode (artifact
    lines 122-125, "owns the raw context decode including the spent output reference
    the source recovers via find_input (spend.ak:19)").
  - `self: Transaction` → checked TxInfo argument of the policy lambda (artifact
    line 118).
- Destructuring `let Transaction { inputs, reference_inputs, mint, .. } = self`
  (spend.ak:14) → all three consumed fields covered by the gap records below.
- Oracle lookup (spend.ak:16-18) → recorded inexpressible: reference-inputs view,
  value-quantity lookup, inline-datum decode, typed expect — none exist on the locked
  surface (artifact lines 27-36; LIMITATIONS karda lines 49-50). The header's
  description of the helper was verified line-exact against lib/utils.ak:
  `get_oracle_nft_datum` at utils.ak:13-33; the find predicate
  `quantity_of(ref_input.output.value, oracle_nft, "") == 1` at utils.ak:21; NoDatum
  fails at utils.ak:27; DatumHash fails at utils.ak:28 with "must be inlined";
  InlineDatum at utils.ak:29; typed `expect … : OracleDatum` at utils.ak:31.
- `let OracleDatum { proposal_token, .. }` (spend.ak:18) → covered by the same record;
  OracleDatum is types.ak:19-39 with `proposal_token: PolicyId` at types.ak:33 —
  verified exact.
- `expect Some(own_input) = find_input(inputs, utxo)` (spend.ak:19) → combinator-owned
  boundary (ledger-tautological for a valid Spend context) — artifact lines 36-37,
  122-125.
- Token identification (spend.ak:21-22) and burn gate (spend.ak:23) → recorded
  inexpressible (mint-field and value-policy views, KRD-15(5)/(6)); artifact lines
  38-48. The burn reading "mint field consisting solely of that one token at quantity
  -1" is hedged as call-site-only (artifact lines 41-48) and independently grounded by
  me: the repo spec `on-chain/spec/5_proposal/spend.md:16-18` ("Approve Sign-off
  Proposal … `Proposal` token in own input is burnt") and the repo test
  `on-chain/validators/tests/proposal/spend.ak:43` (`|> mint(is_proposal_burnt, -1,
  mock_proposal_token, "")` — the success case burns exactly one proposal token, empty
  asset name, toggled by the single `is_proposal_burnt` flag).
- `else(_) { fail }` (spend.ak:26-28) → named in the header (artifact lines 19-20,
  "(26-28)") and structurally realized by the spending-only combinator (artifact
  lines 122-125 "fixes purpose (spending)"; KRD-15(2): no non-spend combinator is
  sanctioned, so the artifact cannot serve any other purpose). See observation §7.2.
- Policy-bearing literals: `1` (utils.ak:21 quantity predicate) and `-1` (spend.ak:23
  burn quantity) both quoted and discussed (artifact lines 30-31, 41-44). No other
  literals exist in the source.
- Purpose (A9): the pinned file's sole handler is `spend` (spend.ak:8); artifact
  header line 8 records `purpose: spending`; the artifact uses
  `PlutusV3.spendingValidator` (artifact line 126). The catalogue row's package-level
  "Minting + spending" (contract_catalogue.jsonl CC-0064, read this session) describes
  the validator family, not the pinned single path — no purpose swap. The unit subject
  is scoped to the pinned path in the header (artifact lines 14-16).
- Net acceptance relation: header lines 79-86 claim "strictly stronger — this artifact
  rejects every transaction; it accepts nothing the source accepts … and nothing it
  rejects". Verified true by me: the policy body is the constant `0b` (artifact line
  119) and the combinator's required-Just datum only adds earlier failure, so the
  artifact's acceptance set is empty; the source's acceptance set is non-empty (spec
  User Action 1 plus the success test at validators/tests/proposal/spend.ak:53-65);
  ∅ ⊊ source's set, and nothing the source rejects is accepted. Strictly stronger is
  correct, and it is the safe (under-claim) direction.
- No weaker surrogate is fabricated (header lines 69-72): correct per the CU-084
  fail-open lesson; a mint-non-empty or token-presence surrogate would be weaker than
  the source's single-token burn at -1.

No silent simplification found.

## Class 2 — Surface legality (blocking): PASS

Every code form in the artifact is authority-sanctioned (the artifact's code is lines
112-132; everything else is slash comments):

- `imports:`PlutusV3`ProposalDatumV1;` (artifact:112) — fixture
  test/family/locked_fc01/family_vesting_claim.karda:2 form (KRD-03(1), KRD-14);
  sha256 of the fixture verified this session: ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153
  (matches the style guide's pin). The datum module is an installed-module import
  exactly as the fixture imports VestingDatumV1 and as accepted in CU-094 w2-r1
  (ACCEPT) — not a pseudo-import; the module text lives outside the artifact by the
  adjudicated CU-011/CU-019/CU-144/CU-094/CU-124 convention.
- `proposalLogic:{[tx;datum] … 0b };` (artifact:118-120) — fixture:3-7 lambda shape
  (KRD-03(2), KRD-04, KRD-07). The body is the constant Boolean atom `0b`: "0b
  rejects and 1b becomes the required V3 Unit success" (Phase 8 authority, Karda
  section, require/Boolean semantics); the result is a scalar Boolean, so the
  adapter's static non-Boolean rejection does not apply. The constant-Boolean
  unconditional policy is the KRD-15(8) "confirm with review" case — **confirmed
  here**: KRD-17 explicitly permits reject-all "as a policy lambda that never admits"
  when the whole policy is inexpressible, and this exact shape (locked combinator +
  `0b` body + registered export) was accepted at w3-r1 and in the same wave's CU-063
  karda review (reviews/w5-r1/CU-063-zklogin-aiken-karda/REVIEW.md, ACCEPT, which
  cites the w3-r1 acceptance); 47 corpus karda artifacts share the `0b`-terminal
  shape (grep this session).
- `compiledValidator:PlutusV3.spendingValidator[ProposalDatumV1.ProposalDatum;
  proposalLogic];` (artifact:126-129) — fixture:10-13 combinator form; qualified
  datum-module reference per KRD-14; purpose stated by call site (LD-K3).
- `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (artifact:132) —
  fixture:16 explicit two-argument registration (KRD-05).
- Slash comments only; every comment line starts with `/` at line start (q rules,
  authority "A slash starts a comment at the beginning of a line or after
  whitespace"); no percent comments, no `plutus: v3` preamble, no `on Tag:` dispatch,
  no dotted field paths, no dossier algebra, no glyph/Unicode syntax (KRD-01, KRD-02,
  KRD-06, KRD-13). The chosen layer is cited in the header (artifact lines 17-18),
  per KRD-01.
- No identity literal is embedded anywhere (KRD-12 respected; the only would-be
  literal, the oracle PolicyId parameter, is relocated not fabricated).
- Phase 8 authority verified this session: sha256 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4
  (matches the style guide's "454ed2ab…f9bf4"). The frozen extension list is exactly
  module/imports:/constrType/cast/spendingValidator/exportValidator; the artifact
  uses only imports:/spendingValidator/exportValidator. The authority's datum-module
  section attests only PubKeyHash/POSIXTime field spellings — matching the artifact's
  header claim (artifact lines 98-101) that a PolicyId field spelling is
  module-owned/unattested and recorded.

## Class 3 — Idiomaticity (quality): PASS

Reads like the locked fixture: comment header → imports → policy lambda → combinator
→ export (KRD-01 single layer). lowerCamelCase `proposalLogic`/`compiledValidator`
(KRD-11). Posture per KRD-17(b) with the net-relation sentence in the header
(KRD-17's DON'T clauses are satisfied at artifact level: no leg direction left
implicit — every leg is individually dispositioned; fail-closed is claimed together
with the net relation sentence, artifact lines 74-86). No surrogate threshold or
truthiness idiom (KRD-08/KRD-10 are inapplicable — no vector, no signer leg — and
none is invented). The extensive mapping/provenance header matches the accepted
wave idiom (CU-094, CU-063). No non-idiomatic-but-legal constructs found.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions was audited; none credited as proof:

- SOURCE.md: row CC-0064, repo cardano-foundation/cardano-ambassador-tool, commit
  77297436704b93ba53887a0284203a4b264e64ad, path
  on-chain/validators/proposal/spend.ak, source sha256
  ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668 — all match the
  catalogue row (contract_catalogue.jsonl CC-0064, read this session), the pinned
  local file (sha256 verified this session), and the W5 selection
  (waves/W5-selection.md:62 — CU-064 / CC-0064 / MIT). License MIT verified against
  the pinned repo's LICENSE ("MIT License", Copyright (c) 2025 SIDAN Lab).
- Artifact header citations verified line-exact against the corpus files (see Class
  1): spend.ak:7, 9, 10, 19, 21-22, 23, 26-28; utils.ak:13-33, 21, 27, 28, 29, 31;
  types.ak:19-39, 33, 102-107. All accurate.
- Cocktail-absence claim (artifact lines 44-48; LIMITATIONS karda uncertainty 1 "the
  cocktail package is not vendored … aiken.lock pins only aiken-lang/stdlib v2.2.0
  and sidan-lab/vodka 0.1.13 (verified first-hand)"): TRUE — aiken.lock read this
  session (exactly those two requirements/packages), and `find` over the pinned repo
  and the corpus root for *cocktail* returns nothing. The burn-gate semantics are
  hedged as call-site reading in both artifact and LIMITATIONS, and I additionally
  grounded them in the repo spec and tests (Class 1) — the hedge is honest and the
  reading is right.
- Cross-sibling claims (artifact lines 47-48, 105-110): "the AdaBasic sibling …
  records the same reading" and "records the parameter without relocating it and
  declares no datum stand-in … both artifacts reject every input" — verified against
  LIMITATIONS.md adabasic section (lines 38-39: parameter "recorded, not relocated",
  cocktail call-site reading) and the .abas artifact itself (read this session: bare
  `REJECT "proposal burn cannot be verified on this surface"` inside a SPENDING
  CONTEXT validator — reject-all, no datum DIM). Accurate.
- LIMITATIONS karda section entries: each cross-checked (reference-input/own-input/
  mint views KRD-15(5)/(6) ✓ per style guide; no expect/list.find vocabulary
  KRD-15(4) family ✓ — the sanctioned vocabulary list in KRD-15 has neither;
  datum-less spending unattested KRD-15(3) ✓ per style guide and authority lines
  920-936; PolicyId field spelling module-owned, only PubKeyHash/POSIXTime attested
  ✓ per authority constrType example; parameter relocation KRD-19(3) ✓ disclosed).
  Uncertainty 2 (PolicyId byte-width not re-verified; artifact only claims the module
  owns the spelling) is consistent with the artifact text (lines 98-101). All true.
- VERIFICATION.md karda section: command, exit, mechanical state, first diagnostic
  line — reproduced exactly this session (Class 6).
- Net relation "strictly stronger" (header lines 79-86): verified true (Class 1).
- No overstated fidelity, no missing limitations, no fake verification data found.

## Class 5 — License/provenance (blocking): PASS

A1 header block complete (artifact lines 1-12) and verified: unit-id (1), corpus-row
CC-0064 (2, matches catalogue), source-repo (3), source-commit (4, matches pin),
source-path (5), source-sha256 (6, matches shasum of the actual file), license MIT
(7, matches repo LICENSE), purpose spending (8, matches the pinned file's sole
handler), base-commit 2c2700dcc… (9, matches the campaign pin), date 2026-09-29 (10,
matches the ask's wave date), lane w5-cu-0064-karda (11 — the w<n>-cu-<nnn>-karda
unit-based form used by all accepted prior waves, e.g. CU-094's w2-cu-0094-karda
explicitly credited as "KRD-19(2) unit-based form" in its accepted review), reviewer
`queued` (12 — correct for a first-round artifact; never self-filled per KRD-19(1)).
License hygiene: MIT source, permissive; no GPL/AGPL concern (A8). Hygiene checks
this session: 0 non-ASCII lines (perl scan), 0 tab lines (perl scan), 0
trailing-whitespace lines (perl scan), final newline present (tail byte 0x0a), max
line length 81 at line 6 (the sha256 header line — same width the adabasic sibling
recorded under the CU-041 header precedent; no karda column limit is authored by the
style guide).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section (lines 30-35) records: command `dune exec karda --
check <artifact>` executed via _build/install/default/bin/karda, exit 1, mechanical
state parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line
1, column 1: unexpected character`. Reproduced this session with the ask's exact
command from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-064-cardano-ambassador-tool-validators/CU-064-cardano-ambassador-tool-validators.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT: 1
```

Baseline reproduced this session — the locked fixture rejects identically:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE-EXIT: 1
```

The base-commit route speaks the pre-lock surface and rejects the locked surface
itself, so the artifact's rejection is route-prelock evidence, not a defect (rubric
§5; style-guide Verification note). The recorded diagnostic matches byte-for-byte.

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority / style guide (Class 2
inventory: imports, policy lambda with `0b` terminal, spendingValidator combinator,
exportValidator registration, slash comments — nothing else); (b) the parse failure
is reproduced and logged (Class 6, matching VERIFICATION.md). The artifact may be
recorded accepted-pending-route.

## Non-blocking observations (no corrective action owed by a revise lane)

1. **KRD-17 net-relation sentence placement.** The full, accurate net-relation
   sentence lives in the artifact header (lines 79-86, "strictly stronger … accepts
   nothing the source accepts … and nothing it rejects"). The karda section of the
   controller-assembled LIMITATIONS.md states the reject-all substance twice ("the
   body rejects every input", line 51; "both reject-all", line 53) but does not carry
   the explicit comparative wording that the same-wave accepted CU-063 karda section
   and W2 CU-094 karda section carry. The artifact satisfies KRD-17's DON'T clauses
   (no implicit leg direction; fail-closed claimed together with the net relation
   sentence), and the derivation from the section's own words is immediate, so this
   is a recording-placement nit in a controller-owned companion, not an artifact
   defect. Recommended (controller-side, no artifact change): mirror one bullet —
   "net acceptance relation strictly stronger than the source: the registered entry
   rejects every transaction; accepts nothing the source accepts and nothing it
   rejects (stated in artifact)" — into the karda section for wave consistency.
2. **else-arm disposition phrasing.** The source's `else(_) { fail }` (spend.ak:26-28)
   is named with its lines in the header and is structurally realized by the
   spending-only combinator (artifact lines 122-125), which is the same disposition
   the accepted CU-094 review credited; CU-094's artifact additionally spelled out
   "the source's non-spend else(_) { fail } is the same boundary's purpose pinning".
   The arm is fail-only (no accept path to lose) and the artifact cannot serve
   non-spend purposes (KRD-15(2)), so fidelity is traceable; the missing explicit
   sentence is cosmetic.
3. **Controller process claim not independently auditable.** SOURCE.md line 14-15
   ("each lane re-verified independently (70/70 provenance_ok)") is a wave-wide
   process statistic outside this dossier's reach; the per-unit substance (hashes,
   pin, path, license, purpose) was verified directly by me instead.

## Checks run (all this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → 2f7886e44e9bc8a91680214c69428d2ad9442444e74c2d095973eeb984ef9a65 (matches ask).
2. `shasum -a 256` on the pinned corpus source spend.ak → ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668 (matches header/SOURCE.md).
3. Full reads: spend.ak (29 lines), lib/utils.ak (137 lines), lib/types.ak (133 lines), aiken.lock, spec/5_proposal/spend.md, validators/tests/proposal/spend.ak (first 60 lines, incl. the mint mock at :43 and success test), repo LICENSE head.
4. `find` over the pinned repo and corpus root for *cocktail* → nothing (not vendored).
5. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (matches VERIFICATION.md).
6. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route-prelock baseline); fixture sha256 verified: ad279f33…d0b6153.
7. Phase 8 authority sha256 → 454ed2ab…f9bf4 (matches style guide); Karda-actions section read (LD-K1/K2/K3, adapter, datum module, comment/view semantics, extension freeze).
8. Style guide sections/karda.md read in full (KRD-01..KRD-19 incl. v1.1 additions); REVIEW-RUBRIC.md read in full.
9. Catalogue row CC-0064 (contract_catalogue.jsonl) read; W5-selection.md:62 read (CU-064/CC-0064/MIT).
10. Sibling/cross checks: CU-094 .karda (module-import convention) + its accepted w2-r1 review; CU-063 .karda (same-wave `0b` shape) + its w5-r1 ACCEPT review (KRD-15(8) confirmation); CU-064 .abas artifact and adabasic LIMITATIONS section (cross-sibling claims); grep: 47 karda artifacts with `0b`-terminal bodies.
11. Hygiene: perl scans (non-ASCII, tabs, trailing whitespace — all zero), final newline (0x0a), max line length 81 at line 6.

## Not checked

- No dune build / make run (prohibited by the ask); the pre-built
  `_build/install/default/bin/karda` was used as instructed and it ran.
- Corpus code never executed (corpus root read-only; hard law).
- The ProposalDatumV1 module record file itself is not on this unit's review surface
  (installed-module import per the adjudicated CU-011/CU-019/CU-144/CU-094/CU-124
  convention, exactly as the locked fixture references VestingDatumV1, whose module
  text exists only in the Phase 8 authority); its field-spelling gap is recorded in
  LIMITATIONS karda line 52 and judged as a recording.
- The other four languages of this unit are outside this dossier (per-language
  verdicts; their w5-r1 dossiers exist separately).
- The wave-wide "70/70 provenance_ok" statistic (observation 3).
- No git commands beyond none-needed; base commit taken as the campaign pin stated in
  the ask (matching the artifact header) — `git log`/`cat-file` not run this session.
- Campaign ledgers untouched (hard law); corpus files untouched.

## Reviewer identity

model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning
max; review provider per the user's 2026-09-28 fourth review-provider substitution
(CLAUDE.md), after the Kimi allowance was exhausted; reviewer is not the author lane;
verdict formed from the artifact, the corpus source and its repo siblings, the style
authorities, and the rubric only — never from any translator self-report.
