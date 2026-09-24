# VERDICT: REVISE — CU-164-plinth-plutarch-comparison-vesting-spend × karda (W1 RE-REVIEW round 2, FINAL; a6_confirmed = true — one exact last-round correction R2-C1: round-1 correction C2 was never applied, SOURCE.md:38 still mislabels the pinned source as "the Plinth mkVestingValidator" and still lacks the ordered variant record; the artifact itself passes all six classes and must not change)

- reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the session model), fresh context — interim review provider per the user's 2026-09-23 directive while the qwen3.8-max quota is exhausted (resets 2026-10-04); same review laws (fresh context, never the author, evidence-backed verdicts)
- review date (ask-pinned reviewer identity): 2026-09-22; environment clock during this run showed 2026-09-24 — recorded honestly, the pinned identity governs the dossier
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in this repo (my `git log -1 2c2700dcc…` → Fri Sep 18 20:58:26 2026 +0900, "review(stage0): accept finite R4 exit correction")
- repo HEAD at review: `fccd5ef18fd99835c4a56497da0551b9ca217d13` ("corpus-idiomatic: W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run", Wed Sep 23 22:47:35 2026 +0900), branch `integration/corpus-idiomatic-translation-20260917`
- mandate: round-2 (FINAL) re-review of ONE revised W1 artifact against `REVIEW-RUBRIC.md` (six classes) after controller-applied revise-round-1 corrections; round-1 dossier `reviews/w1-r1/CU-164-plinth-plutarch-comparison-vesting-spend-karda/REVIEW.md` (verdict REVISE; corrections C1–C3 + controller coordination C4) read in full first; every blocking correction independently verified against git bytes (§2); all six classes re-scored from primary evidence (§3–§8)
- artifact under review: `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.karda`, sha256 `17761892f07929b1681ab68118e06e96b7758544d40e420910cc1de0c6304d44` — my own `shasum -a 256` this session, matches the ask's pin
- dossier provenance (recorded for honesty): this dossier directory already contained `REVIEW.md` (sha256 `96e1efcad41d86726a1cfeabb888a0fc77f58e6954df44222fd2361c7d03603b`) and `SHA256SUMS` (sha256 `bd87278b23e74fb78a8401355dd54080fe1d0cfca3d70baf4d3ef0c74d517964`) from the **interrupted qwen3.8-max round-2 run** (its header self-identifies as qwen3.8-max, files dated Sep 24 01:19/01:20; that run was stopped mid-flight by the quota exhaustion per the campaign record). I read only its first 30 header lines to identify provenance before overwriting; my verdict below is derived entirely from my own reads and commands in this session. Both files are replaced by mine per the controller's GLM-interim dispatch.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory. No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, written or staged. No `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md` or locked-surface-migration file was modified. The artifact and its unit directory were not modified (`git status --short` at the end matches the session-start snapshot plus the pre-existing untracked `reviews/w1-r2/`). Git used read-only. No `dune build`/`make` run. No corpus code executed (corpus files read and hashed only).
- bias control honored: the translator's self-report was not requested or reconstructed. SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as controller-assembled claims — every testable statement was re-verified by me against the artifact, the hash-verified corpus source and the authorities, and none is credited as proof. Sibling reviewers' round-2 dossiers for the other CU-164 cells were NOT read.

## 0. Verdict in one paragraph

Round-1 correction **C1 is applied exactly** and **C3 is applied verbatim**; correction **C2 was never applied**: `SOURCE.md` is byte-identical to its round-1 committed state (sha256 `2e261bae…` at `6697c680e` and now, verified by hash and by empty diff), its line 38 still reads "the pinned source is the **Plinth** mkVestingValidator under PSpendingScript (Vesting.hs:169)", and the variant record the selection row ordered is still absent — while the hash-verified pinned file `src/Vesting/Contracts/Vesting.hs` is unambiguously the **Plutarch** implementation (§4). The artifact itself is final-round clean: the diff from the round-1 pinned bytes (`b0df67a7…` at `6697c680e`) to the current bytes (`17761892…`) is exactly the one ordered word on line 14, "(the Plinth" → "(the Plutarch", with no other byte changed (§2); I re-read the pinned source in full (252 lines, sha `ed3a77b0…` = the ask's expected pin) and re-resolved every policy-bearing citation (§3); every form is fixture- or authority-sanctioned (§5); idiomaticity follows the locked fixture skeleton (§6); every testable honesty claim reproduces (§7); and I reproduced the mechanical gate myself — exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character`, byte-identical to the regenerated VERIFICATION.md record, with the locked fixture failing identically on the same binary — so **a6_confirmed = true** (§8). Verdict **REVISE** under the final-round law ("REVISE only for a specific exact last-round correction"): exactly one correction remains, R2-C1 = apply round-1 C2 to SOURCE.md (controller-owned file). Nothing is fabricated — every hash, citation and diagnostic reproduces — so this is not REJECT; and the artifact is explicitly out of the correction's scope: it must not change.

## 1. Materials and identity checks (mine, this session)

| Item | Value | Check |
|---|---|---|
| Artifact sha256 | `17761892f07929b1681ab68118e06e96b7758544d40e420910cc1de0c6304d44` | `shasum -a 256` → matches the ask's pin |
| Round-1 artifact bytes | `b0df67a710afd42746bec5b3521dba62c29f93d09c0aa19ab66e6c311f1fcfcc` | `git show 6697c680e:…karda \| shasum -a 256` → matches the round-1 dossier's pin |
| Corpus source sha256 | `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5` | `shasum -a 256` on `…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Vesting/Contracts/Vesting.hs` → matches the ask's expected pin, header:6 and SOURCE.md:9 |
| Companion `VestingState.hs` | sha256 `9d1a79aad655becb80876f45f77982226974267664a8ef50a60c16752d15ec59` | my `shasum -a 256`; read in full (79 lines) |
| Twin `VestingPlinth.hs` | sha256 `04bbf5228ac90d2ca29cbba0b58f63b049921574fb3a69f2330e65f5cf6ecacc` | my `shasum -a 256`; equals the hash round-1 C2/C3 ordered into the variant record |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.karda` sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | my `shasum -a 256` → equals the pin in `sections/karda.md:5`; read in full (16 lines) |
| Phase 8 authority | `PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | my `shasum -a 256` → equals the `sections/karda.md:8` pin; cited ranges read directly (893–902, 936–946, 947–953, 959–985, 1205–1220, 1264–1272) |
| Style authority | `sections/karda.md` (KRD-01…KRD-19) | read in full (338 lines) |
| Corpus row CC-0164 | "Plinth–Plutarch comparison — Vesting / spending", purpose **Spending**, "Benchmark / paired implementation", "Equivalent source variants for comparison" | `contract_catalogue.jsonl` (corpus snapshot, not a campaign ledger) row read |
| License | BSD-3-Clause | `plinth-plutarch-paper-code.cabal:5` `license:       BSD-3-Clause` — verified from the pinned snapshot itself; matches header:7, SOURCE.md:10, W1-selection.md:67 |
| Base commit | `2c2700dcc…` | exists (git log, 2026-09-18); matches header:9 |
| W1 selection directive | row 12: "pick the **Plutarch** main source, **record the Plinth twin as variant**" | `waves/W1-selection.md:67` read |

## 2. Round-1 corrections — application status (each verified against git bytes)

- **C1 (artifact header lines 14–15, Plinth → Plutarch): APPLIED EXACTLY.**
  `git show 6697c680e:examples/…/CU-164-…-karda` hashes to `b0df67a7…` (round-1 pin);
  `diff` of those bytes against the current file (hash `17761892…` = ask pin) outputs
  exactly `14c14 / < / Plinth-Plutarch comparison vesting, spending side (the Plinth` →
  `> / Plinth-Plutarch comparison vesting, spending side (the Plutarch` and nothing else
  (DIFF_EXIT=1, single hunk). This is word-for-word the ordered one-word correction, with
  the ordered "no other artifact byte changes" honored.
- **C3 (LIMITATIONS.md `## karda` lane-uncertainty 4): APPLIED VERBATIM.** `git diff
  6697c680e -- …/LIMITATIONS.md` shows the karda uncertainty-4 sentence replaced with the
  exact ordered text: "The comparison's Plinth twin (`src/Vesting/Contracts/VestingPlinth.hs`,
  exporting `plinthVestingScript`) is outside this row's pinned file and was not read for
  translation; recorded as the row's equivalent-source variant per W1-selection (the repo's
  minting contracts are separate corpus rows, not a half of this comparison)." (now
  LIMITATIONS.md:68, item 4).
- **C2 (SOURCE.md:38 + variant record): **NOT APPLIED**.** `git show
  6697c680e:…/SOURCE.md | shasum -a 256` = `2e261bae08b1855f6723f4c1ddf58189929e8abf210147acc625e89d57500b33`
  = current `shasum -a 256` (byte-identical; empty diff). SOURCE.md:38 still reads:
  "Purpose (source): spending — the pinned source is the **Plinth** mkVestingValidator under
  PSpendingScript (Vesting.hs:169); purpose preserved, never swapped." — the ordered
  Plinth→Plutarch fix is absent, and I read SOURCE.md in full (46 lines): no variant record
  for `VestingPlinth.hs` exists anywhere in it. The revise commit `fccd5ef18` itself
  confirms the omission: `git show --stat fccd5ef18` on this unit touches `.cabol`, `.clog`,
  `.karda`, `.pascard`, `LIMITATIONS.md`, `VERIFICATION.md` — not `SOURCE.md`.
- **C4 (controller coordination across the unit): PARTIALLY APPLIED.** In `fccd5ef18`:
  `.pascard:2-5` now reads "the Plutarch mkVestingValidator half of the comparison (the
  Plinth twin src/Vesting/Contracts/VestingPlinth.hs is a recorded variant, not
  translated))"; `.cabol:23-26` gained the ordered variant record ("the repo's Plinth twin
  … is the unselected variant; this artifact translates only the row-pinned Plutarch source
  Vesting.hs"); `.clog:14` now reads "Plutarch linear vesting, spend leg". `.abas` was not
  touched; its remaining references (`.abas:15` "plinth-plutarch-comparison repo
  (mkVestingValidator, Vesting.hs:159)", `.abas:66` `CONTRACT FamilyPlinthVesting`) no
  longer assert the false "Plinth mkVestingValidator" claim — they are repo/function naming,
  a residue for the controller to sweep if it wishes, not a false provenance statement.
  The one place the unit still tells the false story is SOURCE.md:38 — which is exactly C2.

## 3. Class 1 — Fidelity (PASS)

Source of record read in full this session: `Vesting.hs` (252 numbered lines, sha256
verified above) and `VestingState.hs` (79 lines). Element-by-element trace, independently
re-derived (not credited from round 1):

| Source element (Vesting.hs unless noted) | Disposition | Verified this session |
|---|---|---|
| `pcheck` :25–26 | combinator-owned boundary (Boolean→Unit) | header:33–38; authority 896–898 |
| `plistLength` :28–30 | recorded (single-output count) | LIMITATIONS karda:61 |
| `pfindOwnInput` :36–44 | recorded (own-input lovelace) | LIMITATIONS karda:59, 60; header:25–26 |
| `pcredentialMatchesVkh` :46–50, `pgetLovelaceAmount` :52–64 | recorded inside the credential-folds gap | LIMITATIONS karda:60; header:26–28 |
| `pfoldAdaByVkhOutputs` :67–80, `pfoldAdaByVkhInputs` :85–99 | recorded (ADA output/input folds) | header:26–28 cites :46-99 — range exact |
| `pgetOutputsByAddress` :101–113 | recorded (continuation output collection) | LIMITATIONS karda:61 |
| `pmustBeSignedBy` :115–121 + gate :198–199 (else `perror` :249) | **translated** — artifact:109 `require["unauthorized";(datum`beneficiary) in tx`signatories];` | :199 is exactly `pmustBeSignedBy # pfromData ptxInfo'signatories # beneficiary`; require-abort ≡ the `perror` else-leg |
| `pgetEarliestTime` :123–129 (closure flag dropped :126; `PFinite t` coerce :128; `_ -> 0` :129) | recorded with **both** time-read deviations (non-finite→0 vs reject-on-access; raw finite bound vs open→t+1 ms) | header:44–53; LIMITATIONS karda:62; locked-view semantics read at authority 977–981 |
| `pgetOutputDatum` :131–137 (`_ -> perror` :137) | recorded (output-datum read-back) | LIMITATIONS karda:61; coerce :136 in karda:64 |
| `plinearVesting` :143–153 | recorded with exact formula paraphrase "0 below startTimestamp, amount above startTimestamp + duration, else amount * (t - startTimestamp) div duration" | header:55–57 matches :147/:150/:152 clause-for-clause; LIMITATIONS karda:58 |
| `PSpendingScript` narrowing :169; non-Spending → `perror` :251 | boundary: combinator-owned purpose; recorded | LIMITATIONS karda:64; header:35–36 |
| `PDJust` :171 / `PDNothing` → `perror` :250 | boundary: required-Just decode owned by the locked combinator (KRD-15(3)); recorded | LIMITATIONS karda:64; header:35–36 |
| `punsafeCoerce` casts :128, :136, :174, :177 | recorded as host machinery (all four line numbers exact) | header:37–38; LIMITATIONS karda:64 |
| datum field binds :178–188 | mirrored by the comment-documented `VestingDatumV1` record: tag 0, fields beneficiary/startTimestamp/duration/amount in source order | header:85–97; field order verified against :179–182 and `VestingState.hs:26–30` (`vdBeneficiary :: PubKeyHash`, three `Integer`s) and :51–59 (`PVestingDatum`, `DeriveAsDataStruct` :59 ⇒ single-constructor Constr tag 0) |
| `Release` redeemer (`VestingState.hs:42` `data VestingRedeemer = Release Integer`; decode :209–210) | recorded: no redeemer reaches the locked policy (KRD-15(4)); declaredAmount equality untranslated | header:38–42; LIMITATIONS karda:57 |
| TxInfo binds :189–196 | signatories used; inputs/outputs/fee/validRange each recorded | LIMITATIONS karda:57–62 |
| own input + `contractAmount` :203–208 | recorded | LIMITATIONS karda:59 |
| `txEarliestTime` :211, `fee` :212, `released = totalAmount - contractAmount` :213, `releaseAmount = plinearVesting … - released` :214–220 | recorded; header's equation paraphrase ("declaredAmount == linearVesting(startTimestamp, duration, amount, t) - released, where released is amount minus the own input's lovelace, Vesting.hs:211-220") verified exact against :211–220 | LIMITATIONS karda:58–59; header:23–25 |
| `beneAdaOut`/`beneAdaIn` :221–222; identity :243–246 | recorded; header:26–28's "net ADA … equals declaredAmount - fee" is the algebraically equivalent rearrangement of :243–246 over integers, folds range :46-99 cited correctly | LIMITATIONS karda:60 |
| `checkContractOutput` :223–238 (whole-balance :225–226; else exactly-one output at the contract address :227–231, datum equality :232–237) | recorded; header:29–31 verified branch-exact | LIMITATIONS karda:61 |
| final conjunction :239–247 (three `#&&` legs) | all three legs individually recorded | LIMITATIONS karda:57–61; header:23–31 |
| literals `0` :129/:148, count `1` :231 | inside the recorded time/schedule/continuation gap text | header:50–57, 67–70; LIMITATIONS karda:58, 61–62 |
| operators `#== #&& #< #> + - * pdiv pif` | equality/membership translated; arithmetic/branching uses inside the recorded inexpressible legs | KRD-07/KRD-15 sanctioned set (no scalar `*`, `div`, `-`; no value-producing branching) |

Purpose (A9): catalogue row CC-0164 purpose **Spending**; source is the spending validator
under `PSpendingScript` :169; artifact states `purpose: spending` (header:8) and uses the
`spendingValidator` call site — preserved, never swapped. The row's paired-implementation
aspect: the pinned **Plutarch** side was translated (per W1-selection.md:67) — the correct
side was picked; the record still mislabels it (C2 outstanding, §4) and the Plinth twin's
variant record is missing from SOURCE.md (same correction).

Posture soundness re-derived: the header's "No regime leaves these legs vacuous" argument
(header:70–75) holds against :239–247 — even a fully-vested whole-balance spend owes the
declaredAmount equation and the balance identity, and a partial spend owes the equal-datum
continuation output — so signature-only would admit draining unvested funds; KRD-17(b)
fail-closed is the right rung and both required net-relation sentences are present
(header:80–83; LIMITATIONS karda:65: "strictly stronger"). No source-accepted input is
artifact-accepted (artifact accepts ∅), and source-accepted compliant spends exist, so
"strictly stronger" is correct. No standalone time-fence exists in the source (the
earliest-time read only feeds :211/:214–220), so no KRD-16 pin arises and none was invented
— correct.

## 4. Class 5 finding — the pinned source is Plutarch, not "Plinth" (drives the verdict)

Independently established this session (not credited from round 1):

- `Vesting.hs:15–17`: `import Plutarch.LedgerApi.V3`, `import Plutarch.Prelude`,
  `import Plutarch.Unsafe (punsafeCoerce)`.
- `Vesting.hs:159`: `mkVestingValidator :: Term s (PScriptContext :--> PUnit)` — a Plutarch
  `Term` type; `:169` `PSpendingScript`, `:171` `PDJust` — P-prefixed Plutarch constructors.
- The Plinth twin is a different pinned file: `src/Vesting/Contracts/VestingPlinth.hs`
  (sha256 `04bbf522…` verified): `{-# OPTIONS_GHC -fplugin Plinth.Plugin #-}` :6, module
  exports `plinthVestingScript` :13, its own `mkVestingValidator :: BuiltinData -> ()` :218.
- W1-selection.md:67 (row 12) orders: "pick the Plutarch main source, record the Plinth
  twin as variant."

Therefore SOURCE.md:38's "the pinned source is the **Plinth** mkVestingValidator under
PSpendingScript (Vesting.hs:169)" is false as stated (and internally contradictory —
`PSpendingScript` is a Plutarch constructor), and the W1-ordered variant record is absent
from SOURCE.md. This is the round-1 F-1/C2 finding, still standing. Classification stays
class-5 (wrong record data / missing ordered record → REVISE), not class-4 REJECT: nothing
is fabricated — the source of record is unambiguous via repo+commit+path+sha256 (all
hash-verified), every policy claim reproduces (§3), and the artifact's own header was
already corrected (C1). The correction is one line plus one sentence in a
controller-assembled file.

## 5. Class 2 — Surface legality (PASS)

Route behavior is not the legality test; sanction is. Every form in the artifact:

| Artifact form (line) | Sanction (read this session) |
|---|---|
| `/` slash comments, whole file | fixture:1,9,15; KRD-02; authority 983–985 (slash at line start or after whitespace), 1208 ("Karda applies q slash-comment rules and does not treat percent as a comment") |
| twelve-key provenance header, exact keys, order, consecutive (:1–12) | WORK-ORDER-TEMPLATE §7 key set (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer); KRD-02 |
| `imports:`PlutusV3`VestingDatumV1;` (:99) | fixture:2 byte-identical; KRD-03(1), KRD-14; authority 959–964 (frozen `imports:` extension) |
| `vestingLogic:{[tx;datum] … };` (:106–117) | fixture:3–7 shape; KRD-03(2); lowerCamelCase per KRD-11 |
| `require["unauthorized";(datum`beneficiary) in tx`signatories];` (:109) | fixture:4 byte-identical; KRD-06 (bracketless single key, parenthesized left of infix), KRD-07, KRD-10; authority 936–939 (require semantics), 969–971 (membership traverses the complete decoded signatory list) |
| trailing `0b` (:116) | authority 941 ("`0b` rejects and `1b` becomes the required V3 Unit success") and 1214 ("`0b` rejects; `1b` returns actual UPLC Unit"); KRD-12; KRD-17(b) reject-all posture; in-wave precedent CU-211 karda:113 (trailing `0b` after an identical fail-closed comment) |
| `compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic];` (:121–124) | fixture:10–13 identical modulo the policy name; KRD-03(3), KRD-14; authority 893–902 (purpose at the call site; checker derives `[TxInfo; VestingDatum] -> Bool`), 1264–1272 (frozen extension list) |
| `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:127) | fixture:16 byte-identical; KRD-03(4), KRD-05; authority 900–902 |

No invented syntax; no pre-lock forms (no percent comments, no `plutus: v3`/`ctx:` preamble,
no `on Tag:` dispatch, no dot paths, no dossier algebra, no vector-leg routes); one layer
per artifact, the locked layer cited in the header (:15) per KRD-01; no cross-language
leakage (Haskell vocabulary only inside slash comments); no pseudo-imports, no embedded
UPLC, no host code (A7). The executable surface touches only fixture-attested keys
(`datum`beneficiary`, `tx`signatories` — fixture:4); `tx[`validity;`from]` appears only in
comments describing the source, never as executable code. KRD-15 gap ledger: every
untranslatable need (redeemer payload, arithmetic, Value/TxInfo views, address/output/datum
views) is recorded, none invented.

## 6. Class 3 — Idiomaticity (PASS)

The file is the locked fixture's four-part skeleton (comment → `imports:` → named policy
lambda → combinator → export) with the CU-211 in-wave fail-closed idiom: same naming shape
(`vestingLogic`, `compiledValidator`, KRD-11), one `/` per line, mapping-and-gap narrative
in the header with per-claim source-line citations, one require with a distinct message
(KRD-07), trailing Boolean atom. The pre-lock FC01 `examples/family/contracts/FC01-vesting/karda/claim.karda`
(percent comments, plan-route) is not the applicable idiom for a locked-surface artifact;
the locked fixture is, and the artifact matches it. No non-idiomatic-but-legal construct
found; no rewrite suggestions.

## 7. Class 4 — Honesty (PASS for the karda cell; the one false unit record is the booked C2)

Every testable claim audited by me (none credited):

| Claim | Where | Result |
|---|---|---|
| header/source sha256s, base commit, license, row data | header:1–12, SOURCE.md | all reproduce (§1) |
| every `Vesting.hs:NNN` / `VestingState.hs:NN` citation (~20 header + 10 LIMITATIONS) | header, LIMITATIONS karda | all resolve exactly (§3) |
| "no redeemer reaches the locked policy (KRD-15(4); CU-204 karda:30, CU-207 karda:31 precedent)" | header:40–41; LIMITATIONS karda:57 | CU-204 karda:30 and CU-207 karda:31 read this session — verbatim matches; KRD-15(4) + authority 896–898 confirm the policy signature carries no redeemer |
| "fixture module form attests only PubKeyHash and POSIXTime … CU-207 amount field, CU-144 bare-integer record" | header:93–97 | authority 947–953 read (2-field record, exactly those types); CU-207 karda:49–52 and CU-144 karda:49–51 read — claims accurate at the cited lines |
| "No .q datum module tree exists in the repo" | LIMITATIONS karda:68 (unc. 1) | my `find /Users/angerman/Projects/zw3rk/cabol -name '*.q' -not -path '*/.git/*'` → empty |
| "sibling pascard … neither weaker nor stronger" | LIMITATIONS karda:65, 68 (unc. 2) | pascard LIMITATIONS section:81 states exactly that net relation — cross-language divergence honestly disclosed for controller reconciliation |
| VERIFICATION.md parse record | VERIFICATION.md:30–35 | reproduced by me byte-identically (§8); file header notes "(regenerated after W1 revise round 1)" consistent with `fccd5ef18` |
| "the repo's minting half … was not read" (round-1 F-2) | — | **fixed** — karda uncertainty 4 now names the Plinth twin correctly (C3, §2) |
| "the Plinth mkVestingValidator" (round-1 F-1) | SOURCE.md:38 | **still false** — the booked C2 (§4); class-5 wrong record, no fabrication (source of record unambiguous via hash chain; artifact header already corrected) |

No overstated fidelity, no missing limitations, no fake verification data in the karda
cell's own records.

## 8. Class 6 — Parse evidence (PASS) and A6 determination

VERIFICATION.md karda entry (:30–35): command `dune exec karda -- check <artifact>`
"(executed via _build/install/default/bin/karda)", exit 1, mechanical state
`parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column 1-line 1, column 1:
unexpected character`.

My reproduction (this session, from `/Users/angerman/Projects/zw3rk/cabol`, the exact
command the ask named):

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Corroboration that this is route-register rejection, not artifact syntax:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The locked fixture fails identically (the pre-lock route cannot read the locked surface's
leading `/`), matching HARNESS.md baseline-route evidence and the style guide's verification
note. `parse` is correctly not used for karda (`parse` is not a karda subcommand). Binary
freshness re-verified: `_build/install/default/bin/karda` → `karda_main.exe` (mtime
Sep 14 08:45); newest commit touching `src/karda` is `2a52e488c` (Sun Sep 13 23:49:28 2026
+0900) and `git log --since='2026-09-14 09:00' HEAD -- src/karda` is empty — the binary is
current at both the base pin and HEAD. The command reported no missing or stale executable;
no build was run (prohibited, and unnecessary).

**A6 determination: a6_confirmed = true.** (a) Every locked-surface form the artifact uses
is authority-sanctioned (§5 mapping; four forms byte-identical to the locked fixture), so
the rejection does not stem from any unsanctioned construct. (b) The parse failure is
reproduced by me and logged in VERIFICATION.md, byte-identical. Per rubric §5 the artifact
qualifies as `accepted-pending-route` once R2-C1 lands; the row re-verifies at the wave
integration gate.

## 9. Provenance/class-5 items that do NOT block (checked, no correction)

- **Reviewer field** (header:12 `reviewer: queued (a senior review is pending; you never
  self-accept)`): correct per KRD-19(1) — the field is "written `queued` by lanes and filled
  ONLY by the controller … after ACCEPT". Round-1's verdict was REVISE (not ACCEPT), so
  there is no reviewer id to fill yet; the corpus's only filled field is
  `CU-041-….cabol:12` (`qwen3.8-max/smoke-cu041-r2-review-… (ACCEPT, a6 confirmed)`), a
  post-ACCEPT controller fill. When the controller accepts this cell after R2-C1, the field
  should then carry the reviewer identity per the round's record.
- **Lane id** (header:11 `lane: w1-cc-0164-karda`): KRD-19(2) prescribes unit-based
  `wave-<unit-slug>-karda`, but the token is work-order-supplied and all W1 karda siblings
  carry the same CC-row-based shape. Note for the controller: the revise commit `fccd5ef18`
  did rename the `.cabol`/`.clog` lane ids to `w1-cu-164-*` while leaving karda (and
  pascard) at the old shape — the unit now mixes both spellings. Wave-wide controller
  reconciliation item (round-1 O-3); not a cell defect, and I could not check
  coverage.jsonl (campaign ledger, off limits).
- **Header date** 2026-09-22 vs SOURCE.md "Translation date: 2026-09-23" — work-order token,
  wave-wide (round-1 O-2).
- **Membership nuance** (round-1 O-1): `pmustBeSignedBy` short-circuits where locked
  membership validates every element (authority 969–971, 1214) — equivalent on well-formed
  lists, strictly stronger on malformed tails, moot under the trailing `0b`.

## 10. Checks run / not run

Run this session (exact commands; all from `/Users/angerman/Projects/zw3rk/cabol` unless
shown absolute):

1. `shasum -a 256` on: the artifact (`17761892…` = ask pin); round-1 artifact bytes via
   `git show 6697c680e:…karda` (`b0df67a7…` = round-1 pin); SOURCE.md at `6697c680e` and
   now (both `2e261bae…`); LIMITATIONS.md and VERIFICATION.md at both points (changed:
   `7035d44d…`→`1173c292…`, `bf762671…`→`8209a8c2…`); corpus `Vesting.hs` (`ed3a77b0…` =
   expected pin), `VestingState.hs` (`9d1a79aa…`), `VestingPlinth.hs` (`04bbf522…`);
   `plinth-plutarch-paper-code.cabal` (license grep :5); locked fixture (`ad279f33…` =
   sections/karda.md pin); PHASE8 HTML (`454ed2ab…f9bf4` = pin); pre-existing dossier files
   before overwrite (`96e1efca…`, `bd87278b…`); all files listed in my SHA256SUMS.
2. Full reads: artifact (128 lines); `Vesting.hs` (252 lines); `VestingState.hs` (79 lines);
   `VestingPlinth.hs` (:1–45 + grep); SOURCE.md (46 lines); LIMITATIONS.md (87 lines);
   VERIFICATION.md (43 lines); locked fixture (16 lines); `sections/karda.md` (338 lines);
   round-1 dossier REVIEW.md (441 lines); FC01 pre-lock canonical; catalogue row CC-0164;
   W1-selection.md:67; PHASE8 authority lines 893–902, 936–946, 947–953, 959–985,
   1205–1220, 1264–1272 (sed); CU-211 karda:108–116, CU-204 karda:28–32, CU-207 karda:29–33
   + 48–52, CU-144 karda:48–53 (precedent verification); `.abas` :12–20, 60–70 (C4 state).
3. Correction diffs: `diff` round-1-pinned vs current artifact (single-word hunk, §2);
   `git diff 6697c680e -- …/LIMITATIONS.md` (C3 hunk verbatim + cardalog/adabasic
   controller additions); `git show fccd5ef18` for this unit (C4 scope; SOURCE.md absent).
4. Parse gate (the ask's exact command): `_build/install/default/bin/karda check
   examples/…/CU-164-…-vesting-spend.karda` → exit 1, `karda syntax line 1, column 1-line 1,
   column 1: unexpected character` — byte-identical to VERIFICATION.md. Same binary on the
   locked fixture → exit 1, identical diagnostic.
5. Binary freshness: `ls -la _build/install/default/bin/karda` (symlink → `karda_main.exe`,
   mtime Sep 14 08:45); `git log --since='2026-09-14 09:00' HEAD -- src/karda` → empty;
   newest src/karda commit `2a52e488c` (2026-09-13 23:49).
6. Module-tree claim: `find /Users/angerman/Projects/zw3rk/cabol -name '*.q' -not -path
   '*/.git/*'` → empty.
7. Reviewer-field census: grep over `examples/corpus-idiomatic/` artifact headers — all
   `queued` variants except the single post-ACCEPT controller fill at CU-041 `.cabol:12`.
8. Git read-only: `git log -1` for HEAD (`fccd5ef18…`, 2026-09-23 22:47:35 +0900) and base
   (`2c2700dcc…`, 2026-09-18 20:58:26 +0900); `git status --short` at session start and end
   — unchanged apart from my own dossier writes.

NOT run / not verified (stated, never guessed):

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`): not read, not written — the ask's
  no-touch law. The lane-id ↔ coverage.jsonl match was therefore not verifiable (§9).
- `dune build` / `make`: prohibited; not run. The parse gate used the prebuilt `_build`
  binary, which reported nothing missing or stale (freshness independently checked).
- Sibling artifacts (`.abas`, `.cabol`, `.clog`, `.pascard`): not reviewed — grepped and
  spot-read only for the C4 coordination evidence (§2); their cells have their own reviews.
- Upstream GitHub state of commit `e21532661107…`: no network verification; reliance is on
  the hash-verified local corpus snapshot (the ask's source of record), whose directory name
  matches the commit prefix.
- Execution semantics beyond parsing (UPLC compilation, `0b` runtime): no post-lock karda
  compiler exists at the base pin; `0b`-rejects semantics are from the authority's stated
  contract (lines 941, 1214), not from execution.
- Sibling round-2 dossiers under `reviews/w1-r2/` for the other CU-164 cells: not read
  (independence). The interrupted qwen3.8-max round-2 dossier previously occupying THIS
  dossier slot was identified from its 30-line header only (provenance record, §0) and then
  replaced; its verdict was not used as input to mine.

## 11. Result summary

- verdict: **REVISE** — final-round law satisfied: exactly one specific, exact,
  last-round correction remains (R2-C1 = round-1 C2, below). The artifact itself passes all
  six classes and must not change. Not REJECT: nothing is fabricated or dishonest; the
  source of record is hash-unambiguous; the defect is a one-line + one-sentence
  controller-owned record fix.
- a6_confirmed: **true** (§8).
- **R2-C1 (the exact last-round correction; controller-owned file):** in
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/SOURCE.md`,
  line 38, replace "the pinned source is the **Plinth** mkVestingValidator under
  PSpendingScript (Vesting.hs:169)" with "the pinned source is the **Plutarch**
  mkVestingValidator under PSpendingScript (Vesting.hs:169)", and add the variant record
  ordered by W1-selection.md:67 (round-1 C2 text): "Plinth twin recorded as the row's
  equivalent-source variant, not translated: `src/Vesting/Contracts/VestingPlinth.hs` @
  e21532661107 (sha256 `04bbf5228ac90d2ca29cbba0b58f63b049921574fb3a69f2330e65f5cf6ecacc`)"
  — that hash verified by me this session. No karda bytes change. Appeal: `Vesting.hs:15–17,
  159, 169` (Plutarch imports, Term type, PSpendingScript); `VestingPlinth.hs:6,13,218`.
- Controller awareness (non-blocking): C4 residue — `.abas` still carries the pre-revise
  repo-banner wording and `CONTRACT FamilyPlinthVesting` (naming-level, no longer the false
  claim); lane-id spellings now mixed across the unit after the partial `fccd5ef18` rename
  (§9).
- six-class scoring: 1 fidelity PASS · 2 surface legality PASS · 3 idiomaticity PASS ·
  4 honesty PASS (the false SOURCE.md record is booked class-5 as round-1 did; no
  fabrication) · 5 license/provenance FAIL→REVISE (C2 unapplied) · 6 parse evidence PASS.
- After R2-C1 lands, this cell is accepted-pending-route (a6_confirmed) per the rubric;
  re-verify the route at the wave integration gate per HARNESS.md.
