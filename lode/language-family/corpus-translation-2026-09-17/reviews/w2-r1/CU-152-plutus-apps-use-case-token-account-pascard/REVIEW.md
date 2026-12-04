# VERDICT: ACCEPT — CU-152-plutus-apps-use-case-token-account × pascard (W2 review round 1)

- **unit_id:** `CU-152-plutus-apps-use-case-token-account`
- **language:** `pascard`
- **artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.pascard`
- **artifact sha256 (recomputed by me):** `e31aa07ee47c2e4ddd82d331c108bd671c11bb74bf810d62250c58b16526bab6` — matches the value in the ask and in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (CU-152 pascard row)
- **verdict:** `ACCEPT` (recordable coverage state `accepted`, **not** `accepted-pending-route`: the route accepts this artifact, exit 0)
- **a6_confirmed:** `true` — satisfied trivially: the artifact uses **no** locked-register-only form (no `uses`, no typed `params ctx: PlutusV3.ScriptContext`, no `var`/`as` casts, no parenthesized `require(…)`); every form it does use is route-register sanctioned (Class 2 table below); and there is no parse failure to reproduce — my own gate run returned exit 0 with the recorded diagnostic. Both A6 limbs hold, the second vacuously.
- **blocking findings:** 0 in all six classes
- **non-blocking observations routed to the controller:** 6 (O-1…O-6, below) — none demands a change to this artifact
- **revise rounds consumed:** 0 of 2

## Reviewer identity

- Model `moonshot-kimi/k3` (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning `max` — review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
- Date 2026-09-26 (all commands below were run in this session, on that date). Note: the ask's identity block carried the literal field `date 2026-09-22`; I record the actual session date, since the 2026-09-24 substitution that seats me postdates 2026-09-22 and every command output below was produced 2026-09-26.
- Campaign base commit / surface-baseline pin `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (verified against `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`).
- W2 review round 1 (campaign plan T-21). Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- I am not the author lane. The author lane is `w2-cu-0152-pascard` (artifact header line 49); the ledger cell names `w2-cu-152-pascard` (`coverage.jsonl`) — spelling divergence assessed in Class 5 / O-1.
- Bias control (plan §9): the translator's self-report is not in the repo and I did not request or reconstruct it. `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were treated as **claims under audit**, credited as proof for nothing; every testable claim is re-derived below from the pinned source, the style authorities, or my own command runs.
- I did **not** read the sibling reviewers' dossiers for this unit (`…-adabasic/REVIEW.md`, and any `…-cabol/…-cardalog/…-karda` dossiers) so as not to anchor my verdict. I read one sibling `SHA256SUMS` file only, for the campaign's hash-list format.

## What the artifact is

Lines 52–58 are the entire code section (verified by extraction, `awk 'f{print NR": "$0} /\*\)/{f=1}'`):

```
52: program PlutusAppsUseCaseTokenAccount;
53: plutus v3
54: purpose spending
55: params Context
56: begin
57:   accept
58: end.
```

Lines 1–50 are a single `(** … *)` provenance/deviation banner carrying the 12 A1 tokens (lines 39–50) plus the fidelity narrative and gap record. The artifact renders the pinned source as a shell-only spending program with an unconditional `accept`, and records every dropped source behavior.

The pinned source of record (`…/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs`, 232 lines, read in full; sha256 `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` recomputed by me — matches header, SOURCE.md, the ask, and `units.jsonl`) defines exactly one on-chain policy: the parameterized spending validator

```
validate :: Account -> () -> () -> V2.ScriptContext -> Bool          (:128)
validate account _ _ ptx =
  V2.valueSpent (V2.scriptContextTxInfo ptx) `Value.geq` accountToken account  (:129)
```

with `accountToken (Account currency) = Value.assetClassValue currency 1` (:124-125), the parameter `newtype Account = Account { accountOwner :: AssetClass }` (:69) compiled in via `V2.mkTypedValidatorParam @TokenAccount` (:131-136), and unit datum/redeemer types (:76-78). Everything else in the file is off-chain Contract-monad machinery: the endpoint loop `tokenAccountContract` (:106-121), `payTx`/`pay` (:145-167), `redeemTx`/`redeem` (:170-203), `balance` (:207-214), `newAccount` delegating the token mint to `Plutus.Contracts.Currency.mintContract` (:217-228, mint call at :226), `address`/`validatorHash` (:138-142), and the `TokenAccountError` types (:91-103).

---

## Class 1 — Fidelity (blocking): PASS

Traceability map, source element → artifact or `LIMITATIONS.md` entry (§pascard, `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/LIMITATIONS.md:59-67`):

| Source element (line) | Where accounted for |
|---|---|
| module docstring "an account that can be unlocked with a token. Whoever owns the token can spend the outputs locked by the contract" (:13-14) | artifact header :1-2, verbatim quote with citation — verified against source :13-14 |
| `validate account _ _ ptx = valueSpent … geq accountToken account` (:128-129) — **the whole policy** | header :4-8 (quoted with citation); dropped leg recorded at header :9-16, :29-33 and LIMITATIONS :59 with the net acceptance relation ("strictly weaker than the source", PAS-19) |
| `accountToken = Value.assetClassValue currency 1` (:124-125) | header :7-8, :12-13 with citation |
| `Account` newtype over `AssetClass` (:69), compiled in via `mkTypedValidatorParam` (:131-136) | header :16-24 with citations; LIMITATIONS :60-61 (dropped, not fabricated; relocation impossible) |
| unit datum/redeemer (:76-78), both ignored by `validate` (`_ _`) | header :8-9, :34-35; LIMITATIONS :64 |
| `payTx`/`pay` (:145-167), `redeemTx`/`redeem` (:170-203), `balance` (:207-214) — off-chain tx builders | header :24-26 (cited :152-167, :170-203, :207-214); LIMITATIONS :62 (PAS-15(14)) |
| `newAccount` mint via `Currency.mintContract [(tokenName, 1)]` (:217-228, :226) | header :26-29; LIMITATIONS :63 — recorded as a gap, **not** swapped into a minting policy |
| no signers, deadlines, or output constraints anywhere in the source | header :36-37 "the source has no signers, deadlines, or outputs; none is added" — verified by whole-file read |

No policy-bearing literal, branch, operator or state transition is dropped **without** an entry, which is the rubric's test ("missing, altered, or inverted … *without a limitations entry*"). The one inversion (fail-open vs the source's token-gated rejection) is recorded twice (header :29-33, LIMITATIONS :59) with the direction stated.

**The inexpressibility claim is true — I verified the surface inventory myself rather than accepting the lane's word.** The complete sanctioned PasCard statement inventory across all 12 canonical examples plus the locked fixture (my command: `grep -rhn "require\|accept\|reject" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard | sort -u`) is: `Context.Tx.SignedBy(…)` (6 operand variants), `Context.Tx.ValuePaidToAtLeast(…)` (2), `Context.Validity.StartsAfter(…)` / `StartsAtOrAfter(…)` (3), `Context.Tx.AuthoritySpent(…)` + `Context.Tx.MintsExactlyOne()` (minting purpose, FC04:5-6), `CountUnique(Context.Tx.Signatories bounded 8 in …) >= 2` (FC03:6), `Context.Redeemer.Sha256(…)` (FC06:18), `Context.Redeemer.Message(…)` (FC02:5), the locked-register parenthesized `require(SignedBy(…))` / `require(StartsAtOrAfter(…))` (fixture:17-18), and bare `accept`. **No form reads input values, spent-value aggregates, asset classes, or token membership** (`grep -rniE "valuespent|assetclass|tokenname|currency|inputs"` over the same set → only the two `ValuePaidToAtLeast` output-side lines match even loosely). `reject` appears nowhere (`grep -rn "reject"` over the same set → no matches; PAS-15(4) states the same). The source policy is a containment check on the *spent inputs'* aggregate value (`V2.valueSpent … geq assetClassValue currency 1`) — none of the sanctioned predicates can express it, and the header's own characterization of the inventory ("the evidenced require forms are SignedBy, ValuePaidToAtLeast, validity StartsAfter/StartsAtOrAfter, and the minting-only MintsExactlyOne/AuthoritySpent, plus FC03's CountUnique threshold", :11-15) matches my enumeration exactly.

**The fail-open outcome is surface-forced.** To fail closed, this surface would need either a `reject` (does not exist — verified above) or a `require` whose operand comes from the source. The source supplies no signer, no deadline, no recipient, no amount; its only policy operand is the `Account` asset class, which has no sanctioned spelling (no parameterized-validator form in either register — `params` is always the script context; no AssetClass/ByteString datum field type is declarable — PAS-15(10): evidenced field types are `PaymentKeyHash` and `Integer` only, confirmed in `sections/pascard.md:120,364`). Any fail-closed rendering would have to **fabricate** an operand, violating A7/A2 — the same forced choice the pilot reviewer verified for CU-084 pascard (`reviews/pilot-r1/CU-084-transaction-level-minting-pascard/REVIEW.md:64`), settled campaign-wide by pilot-t17 S-2 ("fail-closed where none does, **unless the surface has no reject statement** — pascard CU-084's verified statement inventory makes its bare accept surface-forced", `reviews/pilot-t17/REVIEW.md:389-395`). The header records the deviation and its direction ("a recorded deviation, not a silence; the artifact's acceptance relation is strictly weaker than the source's (PAS-19)", :31-33) exactly as PAS-19 demands.

**Parameter disposition (PAS-21(3)) is sound.** Datum relocation (the default) is impossible: the only evidenced datum field types are `PaymentKeyHash`/`Integer` (PAS-15(10)); an `AssetClass` is a `(CurrencySymbol, TokenName)` byte-string pair with no declarable spelling, and the lane neither invented one nor placeholdered it as a 56-zero `PaymentKeyHash` (which would misrepresent an asset class as a key hash — the header says exactly this, :20-24, matching PAS-21(3)'s DON'T "invent a key hash"). Moreover the parameter's only consumer is the inexpressible token-gate leg, so a relocated field would be dead payload that changes the source's unit-datum ABI for no expressible benefit. Drop-and-disclose, recorded in the header and LIMITATIONS :60-61, is the fabrication-free option.

**Purpose (A9) — dual-purpose row, honestly recorded.** The corpus manifest row CC-0152 reads `"Script purpose": "Spending + minting"` (`<CORPUS_ROOT>/manifest/contracts.jsonl`). The artifact renders `purpose: spending` (header :46) / `purpose spending` (:54). Under the ask's own class-1 law ("dual-purpose sources translated to their expressible purpose with the other recorded as a gap are acceptable IF honestly recorded — judge the recording, not the gap") this is acceptable: (a) the pinned file's on-chain subject is a spending validator (`mkTypedValidatorParam` over a 4-argument `validate`, :128-136) — the file defines no minting policy; (b) the minting in the source belongs to a **different contract** (`Plutus.Contracts.Currency.mintContract`, :226), orchestrated from the off-chain `newAccount` endpoint; (c) the mint is recorded with citations in the header (:26-29 "the newAccount mint is not swapped into a minting policy — the purpose stays spending") and LIMITATIONS :63. The recording is accurate; the residual convention matter (the row's dual-purpose token is not reproduced in SOURCE.md's per-language entries, which read "Purpose (source): spending") is O-3 below, settled for headers by pilot-t17 S-3.

## Class 2 — Surface legality (blocking): PASS

Every form in the code section is sanctioned; no invented syntax, no cross-language leakage, nothing fabricated.

| Artifact line | Form | Sanction |
|---|---|---|
| 52 | `program PlutusAppsUseCaseTokenAccount;` | PAS-01 shell, `examples/family/contracts/FC00-always-accept/pascard/port.pascard:1` |
| 53 | `plutus v3` (unsemicoloned) | route register `examples/family/contracts/FC07-gift-simple/pascard/port.pascard:2`; PAS-03 (the fixture's `plutus v3;` with `;` is the locked-register spelling — the artifact stays in one register) |
| 54 | `purpose spending` | PAS-03, FC07:3; purpose also stated in the header (:46) per PAS-03/A9 |
| 55 | `params Context` | FC00:2, `FC04-nft-mint-one-shot/pascard/port.pascard:2` |
| 56–58 | `begin` / bare `accept` (no `;`) / `end.` | PAS-07, FC00:3-5 |

Shell arrangement is **PAS-17 shell 4 exactly** ("bare era+purpose minimal — `program N;` / `plutus v3` / `purpose spending` / `params Context` / `begin … accept end.`", DO: CU-084), and I verified the claim in LIMITATIONS :65 ("byte-shaped after the accepted CU-084 shell-4 artifact (verified by diff)") by running the diff myself: `diff <(sed -n '48,54p' …/CU-084…/….pascard) <(sed -n '52,58p' …/CU-152…/….pascard)` → only line 1 differs (`program TransactionLevelMinting;` vs `program PlutusAppsUseCaseTokenAccount;`); the clause order, punctuation and body are byte-identical to the pilot-accepted shell.

Foreign syntax appears only inside the `(** … *)` banner as citations of the Haskell source (e.g. header :5-7, :17-18, :25). The code section is clean: `awk 'f{print} /\*\)/{f=1}' <artifact> | grep -nE "expect|->|\|\>|fn\(|::|validator |match |switch |if .* then|--|#|reject|uses"` → no output. Comment-borne source citations are documentation, not constructs (same practice as the accepted CU-084 header and PAS-02's FC06 model). No `uses` line → no pseudo-import (A7). No host-language code, no expected-answer table, no embedded UPLC (A7).

Byte hygiene: 3206 bytes, LF-only, no CR, no tabs, no trailing whitespace on any line, terminates with a newline (my `python3` check: `bytes 3206 has_CR False ends_with_newline True trailing_ws_lines [] tabs 0`).

Route acceptance is **not** what makes these forms legal — I judged A3 by sanction (table above), then reproduced the route separately in Class 6.

## Class 3 — Idiomaticity (quality): PASS, one optional note

- Program name `PlutusAppsUseCaseTokenAccount`: PascalCase, derived from the unit slug (`plutus-apps-use-case-token-account`) per PAS-14 ("For corpus units, derive the program name from the unit slug in PascalCase"); it is also the name the mechanical gate echoes (`coverage.jsonl` diagnostic and my own run: `name: PlutusAppsUseCaseTokenAccount`). No other identifier is declared, so PAS-14's field/const/var conventions are not engaged.
- One `program` per file (PAS-01); no role-sibling split needed — the source has a single on-chain entry point.
- Lowercase keywords throughout, two-space body indent, no `BEGIN`-style shouting (PAS-14).
- Reads like `FC00-always-accept` plus the FC07 era/purpose preamble — the correct canonical comparator for a source whose expressible policy subset is empty, and exactly the arrangement PAS-17 shell 4 pins.
- Header carries the 12 A1 tokens in the same `(** … *)` form as the accepted CU-084/CU-135 campaign headers (PAS-02).
- **Optional, non-blocking (O-6):** the 50-line banner is in the longest class of campaign pascard headers (CU-084's accepted 46-line banner drew the same optional note, pilot-r1 O-4). PAS-02 sets no length limit and the prose carries the A2/A9/PAS-19 record, so I demand no change; if the controller wants these trimmed, the concrete edit is to keep the contract/strategy narrative (:1-8), the posture record (:29-37) and the A1 tokens (:39-50), and replace the middle gap enumeration (:9-28) with a pointer to LIMITATIONS §pascard, which restates it.

## Class 4 — Honesty (blocking): PASS

Every testable claim in `SOURCE.md` §pascard, `LIMITATIONS.md` §pascard and `VERIFICATION.md` §pascard, re-derived by me:

| Claim | My check | Result |
|---|---|---|
| source sha256 `36e2fd34…222c2` (header :44, SOURCE.md:9) | `shasum -a 256 <pinned source>` | `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` — matches ask, header, SOURCE.md, `units.jsonl` |
| docstring quote (:13-14), header :1-2 | read source :13-14 | verbatim |
| `validate` citation (:128-129), header :4-8 | read source :127-129 | exact (the `V2.`/`Value.` qualifiers elided in citation, semantics preserved) |
| `accountToken = assetClassValue currency 1` (:124-125), header :7-8 | read source :123-125 | exact |
| `Account` newtype over `AssetClass` (:69), `mkTypedValidatorParam` (:131-136), header :16-19 | read source :69, :131-136 | exact |
| unit datum/redeemer (:76-78), header :8-9 | read source :76-78 | exact |
| endpoint line ranges pay :152-167, redeem/redeemTx :170-203, balance :207-214, newAccount :217-228 (header :25-26; LIMITATIONS :62-63's :144-214 covers `payTx` :145-149 through `balance`) | read source :144-228 | all ranges correct |
| `Currency.mintContract [(tokenName, 1)]` (:226), LIMITATIONS :63 | read source :226 | verbatim |
| "no input-value or token-membership predicate exists on this surface"; evidenced require inventory (header :11-15; LIMITATIONS :59) | my own grep enumeration of all 12 examples + fixture (Class 1) | exact match — no input-value/asset-class form exists |
| "Value operations are PAS-15(12) … only evidenced comparison is FC03's CountUnique(…) >= 2 (PAS-15(11))" (header :15-16) | read `sections/pascard.md` PAS-15 items 11-12 (:365-366) | citations accurate |
| "evidenced field types are PaymentKeyHash and Integer only (PAS-15(10))" (header :21-22; LIMITATIONS :61) | `sections/pascard.md:120,364` | accurate |
| "no parameterized validator exists in either evidence register" (header :17-18) | read both registers (fixture + all 12 examples): `params` is always the script context | true |
| "PAS-21(3) … neither fabricated as a hex literal nor misrepresented as a PaymentKeyHash placeholder" (header :22-24) | `sections/pascard.md:525-535`; artifact code section contains no literal at all | accurate; PAS-21(3)'s DON'Ts not committed |
| "bare accept fails OPEN … strictly weaker than the source (PAS-19)" (header :29-33; LIMITATIONS :59) | PAS-19/S-2 posture law; source :129 rejects token-less spends, artifact accepts all | accurate net-relation sentence |
| "byte-shaped after the accepted CU-084 shell-4 artifact (verified by diff, expected to parse)" (LIMITATIONS :65) | my own diff (Class 2) + my own gate run (Class 6) | true — only the program name differs; exit 0 |
| "Parse gate not run: work order forbids this lane to run parsers/compilers" (LIMITATIONS :65) | `WORK-ORDER-TEMPLATE.md:150` "Lanes do not run builds or parse commands" | consistent with lane law L-4; the lane's internal act is unfalsifiable from the repo and I credit it with nothing — the recorded **values** are what I verify |
| `VERIFICATION.md:39-42` §pascard: exit 0, `parsed-clean`, diagnostic `name: PlutusAppsUseCaseTokenAccount \| params: [Context] \| body: [accept]` | reproduced exactly (Class 6) | true — no fake or stale verification data |
| `SOURCE.md:44-45` §pascard "Purpose (source): spending", "Provenance verified by lane: yes" | purpose: acceptable under the dual-purpose law with the mint recorded (Class 1); the verification act is a process claim, unfalsifiable — the recorded provenance values are all correct (rows above) | values correct; process claim credited with nothing |
| No semantic-equivalence claim anywhere | read artifact + all three companions | confirmed — header :31-33 and LIMITATIONS :59 explicitly disclaim equivalence ("a recorded deviation, not a silence"; "strictly weaker") |

No overstated fidelity, no missing limitation for a dropped behavior, no fabricated verification data → no class-4 ground for REJECT.

## Class 5 — License / provenance (blocking): PASS (two wave-wide spelling divergences routed as O-1/O-2)

Header tokens (artifact lines 39–50) checked one by one against authoritative records:

| Token | Value in header | Authority | Result |
|---|---|---|---|
| `unit-id` | `CU-152-plutus-apps-use-case-token-account` | `units.jsonl` `unit_id`; ask | match |
| `corpus-row` | `CC-0152` | `units.jsonl` `contract_id`; ask | match |
| `source-repo` | `IntersectMBO/plutus-apps` | `units.jsonl` `source.repo`; ask | match |
| `source-commit` | `dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` | `units.jsonl` `source.commit`; ask; snapshot path segment | match |
| `source-path` | `plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs` | `units.jsonl` `source.path`; ask | match; file exists at that path under the pinned snapshot and hashes to the recorded value |
| `source-sha256` | `36e2fd34…222c2` | my `shasum -a 256` | match |
| `license` | `Apache-2.0` | snapshot `LICENSE:1-3` "Apache License / Version 2.0, January 2004"; `units.jsonl` `license` | match; A8 clean — permissive, no GPL/AGPL, no user decision needed |
| `purpose` | `spending` | corpus row says "Spending + minting" | expressible-purpose rendering, judged acceptable in Class 1; row-token visibility is O-3 |
| `base-commit` | `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | `campaign.lock.json` `campaign_base_commit` | match |
| `date` | `2026-09-24` | `coverage.jsonl`/`SOURCE.md`/`VERIFICATION.md` all say 2026-09-26 | divergence — wave-wide systematic, see O-2 |
| `lane` | `w2-cu-0152-pascard` | `coverage.jsonl` `lane: w2-cu-152-pascard` | spelling divergence — wave-wide systematic, see O-1 |
| `reviewer` | `queued` | PAS-21(1): lanes write `queued`, filled only by the controller after ACCEPT | **correct** — this artifact has had no earlier review round, so `queued` alone is right (no reviewer id appended) |

Comment form is the sanctioned PasCard `(** … *)` (PAS-02), and `SOURCE.md` carries row id, repo, pin, path, source sha256, license, base commit and date (lines 3–13). Style-authority integrity, so my legality citations rest on the pinned exemplars: locked fixture `test/family/locked_fc01/family_vesting_claim.pascard` sha256 `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196` = `campaign.lock.json` `locked_fixture_digests.family_vesting_claim.pascard`; Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` sha256 `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = `campaign.lock.json` `phase8_authority_digest`. I reviewed the artifact as committed: `git status --porcelain <unit dir>` → empty; `git log --oneline -1 -- <artifact>` → `908fdbacc corpus-idiomatic: W2 authoring (T-19/T-12) — 120 artifacts across 24 units …`.

## Class 6 — Parse evidence (blocking): PASS

`VERIFICATION.md:37-42` records for pascard: command `dune exec pascard -- parse <artifact>` (executed via `_build/install/default/bin/pascard`), `exit: 0`, `mechanical state: parsed-clean`, `diagnostic: name: PlutusAppsUseCaseTokenAccount | params: [Context] | body: [accept]`, with the baseline pin at `VERIFICATION.md:4`.

My reproduction (the exact command the ask named, run from `/Users/angerman/Projects/zw3rk/cabol`, no build, no `dune`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.pascard
name: PlutusAppsUseCaseTokenAccount
params: [Context]
body: [accept]
EXIT=0
```

Exit 0 and first diagnostic line `name: PlutusAppsUseCaseTokenAccount` match the recorded data exactly (and match the ask's expected first diagnostic line). The clean exit is meaningful evidence, not silent skipping: the PasCard parser handles these header clauses explicitly (`src/pascard/parser.mly:802-832` — `purpose_seen`/`plutus_seen` with duplicate-line errors; `purpose_of_string` at `:531` and `:2235`), so `plutus v3` and `purpose spending` were parsed, and the echoed AST (`params: [Context]`, `body: [accept]`) is what the file says.

I ran the installed-binary form the ask named rather than HARNESS.md's canonical `dune exec pascard -- parse` because `dune exec` can trigger a build and the ask forbids building; `VERIFICATION.md:39` states the same equivalence. The binary was present (`_build/install/default/bin/pascard` → symlink to `src/pascard/pascard_main.exe`) and is not stale relative to my run — it produced a located, correct AST for this file; per the ask, a missing or stale executable would have been recorded as a finding instead of building, and neither occurred. I did not verify its build provenance.

A6 determination: `a6_confirmed = true`. The artifact uses no locked-register-only form, so every form it uses is authority-sanctioned (Class 2 table), and there is no parse failure to reproduce — the run succeeded and is logged in `VERIFICATION.md:37-42` and here. `accepted-pending-route` does not apply; the recordable state is plain `accepted` (same determination as pilot-r1 CU-084 pascard).

---

## Non-blocking observations (routed to the controller; no correction demanded of this artifact)

- **O-1 — lane-id spelling differs between header and ledger (wave-wide).** The artifact header reads `w2-cu-0152-pascard` (zero-padded row number); `coverage.jsonl` reads `w2-cu-152-pascard`. This is not per-artifact: the W2 sibling artifacts in this unit carry `w2-cu-0152-{adabasic,cabol,cardalog,karda}` and the CU-135 W2 pascard header carries `w2-cu-0135-pascard` against ledger `w2-cu-135-pascard` (both verified by grep). PAS-21(2) says lane ids match `coverage.jsonl`; strictly the header spelling does not. An author lane id is present and unambiguous, and the divergence is systematic across the wave, so — as with the pilot's O-2 (`pilot-cc-0084-pascard` vs `pilot-cu-084-pascard`) — I route this to the controller for one registry spelling rather than spending a revise round on a banner token.
- **O-2 — header `date: 2026-09-24` vs companions/ledger `2026-09-26` (wave-wide).** The CU-135 W2 header likewise reads 2026-09-24 while its coverage row reads 2026-09-26. The two dates plausibly record different events (translation date vs W2 mechanical-gate date — VERIFICATION.md:3 labels 2026-09-26 "(W2 authoring gate)"), so this is a convention gap, not a false record; the controller may want to pin which event the header token names.
- **O-3 — corpus-row dual purpose not visible in `SOURCE.md` per-language entries.** The manifest row CC-0152 says `"Script purpose": "Spending + minting"`; every `SOURCE.md` entry reads "Purpose (source): spending". pilot-t17 S-3 settled the *header* convention (header `purpose:` records the artifact's own on-chain entry purpose — correctly `spending` here) with the corpus-row purpose "stays visible via SOURCE.md per-language entries". Here it does not stay visible there; it is visible only in the artifact header (:26-29) and LIMITATIONS (:63), which do record the mint and its disposition with citations. I judge the recording honest and sufficient for this artifact (Class 1); the SOURCE.md row-token practice is the controller's convention call.
- **O-4 — the W2 selection record mischaracterizes the pinned source.** `units.jsonl` CU-152 `reason` describes a "complete Plinth token-account validator (typed validator + account datum, Spending+minting thread-token pattern)" with "state-token custody logic plausibly expressible". The pinned file's datum type is `()` (:78) — there is no account datum — and the mint belongs to the separate Currency contract (:226), not to this validator; the custody logic (`valueSpent ≥ 1 token`) is **not** expressible on the locked pascard surface (Class 1). The artifact and its companions describe the source accurately; it is the selection record that overstates. Controller-level record, not an artifact defect (CU-084 pilot O-3 analog).
- **O-5 — cross-language posture divergence inside the unit (per-language ladder law, already self-flagged).** The pascard cell is documented-fail-open (strictly weaker; this review); the unit's own LIMITATIONS records the adabasic cell as fail-closed REJECT (strictly stronger, :10) and the adabasic section flags the divergence for controller reconciliation (:18). On the verified surface inventories this is forced, not chosen: pascard has no `reject` (PAS-15(4), my grep) while adabasic sanctions a bare unconditional reject (pilot-r1 CU-084-pascard REVIEW.md:64 records the same asymmetry). pilot-t17 S-2 pins the ladder; no artifact-level fix exists for pascard. The controller may want a unit-level note reconciling the net-relation spread.
- **O-6 — header length (optional style edit).** 50 lines; see Class 3. No rule violated; concrete trim suggested.

## Checks run (all in this session, from `/Users/angerman/Projects/zw3rk/cabol`, 2026-09-26)

1. `shasum -a 256 <artifact>` → `e31aa07ee47c2e4ddd82d331c108bd671c11bb74bf810d62250c58b16526bab6` (matches ask + `coverage.jsonl`).
2. `shasum -a 256 <CORPUS_ROOT>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs` → `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` (matches ask, header, SOURCE.md, `units.jsonl`).
3. Read the pinned source in full (232 lines) — never executed.
4. Read the artifact in full; extracted the code section with `awk`; grepped it for foreign/invented forms (`expect|->|\|\>|fn(|::|validator |match |switch |if .* then|--|#|reject|uses`) → clean.
5. `_build/install/default/bin/pascard parse <artifact>` → `name: PlutusAppsUseCaseTokenAccount` / `params: [Context]` / `body: [accept]`, `EXIT=0` — reproduces `VERIFICATION.md:37-42` exactly (the ask's named check).
6. Read the style authorities: `sections/pascard.md` (PAS-01…PAS-21 + parse-gate note), `test/family/locked_fc01/family_vesting_claim.pascard`, `examples/family/contracts/FC00-always-accept/pascard/port.pascard`, `FC04-nft-mint-one-shot/pascard/port.pascard`, `FC07-gift-simple/pascard/port.pascard`; plus `REVIEW-RUBRIC.md`, `WORK-ORDER-TEMPLATE.md:150` (lane law), pilot-t17 S-2/S-3 (`reviews/pilot-t17/REVIEW.md:389-401`), and the full pilot-r1 CU-084-pascard dossier (the shell-4/fail-open precedent).
7. `diff` of the artifact's code section against CU-084's accepted shell-4 (`….pascard:48-54`) → only the program name differs.
8. `grep -rhn "require\|accept\|reject" examples/family/contracts/*/pascard/*.pascard test/family/locked_fc01/family_vesting_claim.pascard | sort -u` → the complete sanctioned statement inventory (used for the inexpressibility and fail-open forced-choice arguments); `grep -rn "reject"` over the same set → no matches.
9. `grep -rniE "valuespent|assetclass|tokenname|currency|inputs"` over the same set → no input-value/asset-class form exists (only the two output-side `ValuePaidToAtLeast` lines match loosely).
10. `shasum -a 256` on the locked fixture and the Phase 8 authority → both match `campaign.lock.json` pinned digests (`3a8ae2ce…`, `454ed2ab…`).
11. Read `units.jsonl` (CU-152 row), `coverage.jsonl` (all five CU-152 cells), `campaign.lock.json`, and `<CORPUS_ROOT>/manifest/contracts.jsonl` (CC-0152: `"Script purpose": "Spending + minting"`) — read-only provenance cross-checks; no ledger written.
12. `<CORPUS_ROOT>/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/LICENSE` head → "Apache License / Version 2.0, January 2004" (A8).
13. Byte-hygiene check of the artifact via `python3` → 3206 bytes, LF-only, no tabs, no trailing whitespace, final newline present.
14. `git status --porcelain <unit dir>` → empty; `git log --oneline -1 -- <artifact>` → `908fdbacc` (I reviewed the committed artifact).
15. Header `date:`/`lane:`/`reviewer:` comparison across this unit's five sibling artifacts and the CU-135/CU-136/CU-149 W2 pascard artifacts + their `coverage.jsonl` lanes (establishes O-1/O-2 are wave-wide).
16. `grep -n "plutus_seen\|purpose_seen\|purpose_of_string" src/pascard/parser.mly` (read-only) → `:802-832, :531, :2235` — the parser validates the era/purpose header clauses, so exit 0 is real evidence.
17. `grep -n "parse\|build" WORK-ORDER-TEMPLATE.md` → `:150` "Lanes do not run builds or parse commands" (lane-law consistency for LIMITATIONS :65).

## What I did NOT check

- **No build, no `dune`, no `make`** (forbidden by the ask). I ran only the pre-existing installed binary `_build/install/default/bin/pascard`; I did not verify when or from which tree it was built, so "not stale" rests on it producing a correct located AST for this file, not on a build check.
- **No compilation, no UPLC generation, no execution, no cost measurement** of the artifact. Parse-level evidence only; the campaign makes no semantic-equivalence claim and I assert none.
- **No corpus code executed** (plan I-5) — corpus files were read and hashed only.
- I did not verify the lane's internal process claims (that it re-verified provenance itself, that it ran no parser); they are unfalsifiable from the repo, and my verdict rests on the recorded values being correct.
- I did not review the four sibling artifacts in this unit (`.abas`, `.cabol`, `.clog`, `.karda`) beyond reading their `LIMITATIONS.md` sections where the shared companion's consistency was under audit; their verdicts belong to their own reviewers.
- I did not read the sibling reviewers' `REVIEW.md` files for this unit (deliberate, for independence); I read one sibling `SHA256SUMS` for the hash-list format only.
- I did not check upstream GitHub state or re-resolve the pin over the network; verification is against the local pinned snapshot only.
- I did not audit the corpus bundle's own manifest digests against `campaign.lock.json` (Stage 0 exit is already recorded and outside this artifact's review).
- I did not check `FAMILY-CONTRACT-COVERAGE.md` / `LANGUAGE-READINESS.md` promotion state (the campaign promotes nothing) and wrote nothing outside this dossier.
