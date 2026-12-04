# Senior review — CU-207-gimbalabs-helios-faucet × karda (W1 review round 1)

**VERDICT: ACCEPT** — record coverage as **`accepted-pending-route`** per A6
(**a6_confirmed: true**). Zero blocking findings in all six rubric classes. Five
non-blocking advisories (A-1…A-5), all controller-owned or documentation-parity
items; none is a per-artifact defect and none triggers a revise round.

---

## 0. Reviewer identity and independence

- Model `qwen3.8-max` (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning `xhigh`. Review date 2026-09-22 (ask-pinned reviewer date).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; reviewed at
  HEAD `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b` (branch
  `integration/corpus-idiomatic-translation-20260917`, not switched).
- Reviewer is not the author lane (`w1-cc-0207-karda`, artifact header :11).
- Bias control honoured: the translator's self-report is not in the repo and was
  not requested or reconstructed. `SOURCE.md` / `LIMITATIONS.md` were treated as
  controller-assembled claims under audit — **no claim in them was credited as
  proof**; every one I relied on was independently re-derived (§4).
- Writes for this review: only `REVIEW.md` and `SHA256SUMS` inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-207-gimbalabs-helios-faucet-karda/`.
  No ledger, `src/`, `test/`, `Makefile`, `examples/`, migration dossier, or
  locked-surface file was written. No `dune build` / `make` was run. No corpus
  code was executed. The artifact was not modified.

## 1. Objects under review (hashes I computed myself)

| Object | sha256 | Result |
|---|---|---|
| `examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.karda` | `1750b592230cc0ab2ebd2b4ddfe070405348a2224758037474abaffdf16da881` | **matches** the ask's pinned digest |
| corpus source `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` | `aff230e8edcdca094744dcdb3a711fd90267a29961bf7b58121178419d4f2c03` | **matches** the pin in the ask, `SOURCE.md:9` and artifact :6 |
| locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` | **matches** `sections/karda.md:5-6` |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | **matches** the `454ed2ab…f9bf4` citation at `sections/karda.md:8` |

Artifact metrics: 103 lines, 5255 bytes, trailing newline present (`0a`), pure
ASCII (no non-ASCII byte; `LC_ALL=C grep -n '[^ -~]'` returned nothing).
Source: 60 lines, read **in full**.

The three style authorities I was pointed at are therefore the genuine pinned
objects, not substitutes — which matters, because the whole A3 sanction analysis
in §3 rests on byte-comparison against the fixture and the Phase 8 Karda section.

## 2. Class 6 — Parse evidence (blocking): **PASS**, and A6 is confirmed

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`)", `exit: 1`,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax line
1, column 1-line 1, column 1: unexpected character`.

I reproduced it with the command the ask named, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit **1** and the diagnostic string match `VERIFICATION.md:33,35` byte for
byte. So the recorded gate data is real, not fabricated.

**The rejection is the route's, not the artifact's.** I ran the same binary on
the locked exemplar:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

The *locked fixture itself* fails identically, at the same span, with the same
message. Both files open with `/` at line 1 column 1, and the pre-lock route does
not treat slash as a comment — exactly the baseline `HARNESS.md:73` records
("karda `check` — exit 1, `karda syntax line 1, column 1: unexpected
character`") and `sections/karda.md:241-249` states. This is A6 evidence, not a
defect.

Route-currency checks (I did not build; I verified the binary is not stale):

- `find src/karda -type f -newer _build/install/default/bin/karda` → **empty**:
  no `src/karda` file is newer than the binary.
- `git log --oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/karda`
  → **empty**: `src/karda` is unchanged between the campaign base commit and HEAD.
- `git log -1 -- src/karda` → `2a52e488c` (2026-09-13), and
  `git merge-base --is-ancestor 2a52e488c 2c2700dcc…` → **YES**.

So the binary I exercised speaks the base-commit karda route.

**A6 determination — `a6_confirmed: true`.** Both limbs of rubric §5 / plan A6
are met:

- **(b) failure reproduced and logged** — reproduced above with exit 1 and the
  identical diagnostic; logged at `VERIFICATION.md:32-35`. ✔
- **(a) every rejected form is authority-sanctioned** — established by the
  form-by-form sanction analysis in §3, against the locked fixture, the Phase 8
  Karda section, and `KRD-*` rule ids. ✔ **Important caveat, stated plainly:**
  the diagnostic is *non-localizing* — it stops at line 1 column 1, the comment
  opener, so the route validated **nothing** past the first character and proved
  nothing about the artifact's body. Limb (a) therefore rests entirely on my own
  inspection against the authorities, not on any route output. I did not treat
  "the route rejects it the same way it rejects the fixture" as evidence of
  legality beyond establishing that the route is pre-lock.

Per the ask's rule ("route behavior is NOT the legality test"), I judged A3 by
sanction, not by route acceptance.

## 3. Class 2 — Surface legality (blocking): **PASS**

The artifact's *executable* content is exactly nine lines; everything else is
slash-comment prose. I isolated them with `grep -vn "^\s*/"`:

| Artifact line | Form | Sanction |
|---|---|---|
| :66 | ``imports:`PlutusV3`FaucetDatumV1;`` | KRD-03(1), KRD-14 — fixture:2 is ``imports:`PlutusV3`VestingDatumV1;``, identical shape |
| :69 | `faucetLogic:{[tx;datum]` | KRD-03(2), KRD-04 — fixture:3 `claimLogic:{[tx;datum]` |
| :92 | `  0b` | KRD-12 Boolean atom; Phase 8 Karda-composition gate: "`0b` rejects; `1b` returns actual UPLC Unit"; KRD-17(b) fail-closed; KRD-15(8) "confirm with review" — **confirmed here** |
| :93 | ` };` | fixture:7, byte-identical closer incl. leading space |
| :97 | `compiledValidator:PlutusV3.spendingValidator[` | KRD-03(3) — fixture:10 |
| :98 | `  FaucetDatumV1.FaucetDatum;` | KRD-14 qualified module reference — fixture:11 `VestingDatumV1.VestingDatum;` |
| :99 | `  faucetLogic` | fixture:12 |
| :100 | ` ];` | fixture:13 |
| :103 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4), KRD-05 — fixture:16 byte-identical |

Nothing else is executed. The nine-line skeleton is **isomorphic to the locked
fixture** and to the two already-accepted fail-closed siblings, which I diffed
structurally:

```
CU-207: imports(66) logic(69) 0b(92) };(93) spendingValidator[(97) Datum;(98) logic(99) ];(100) export(103)
CU-025: imports(49) logic(52) 0b(66) };(67) spendingValidator[(75) Datum;(76) logic(77) ];(78)  export(81)
CU-040: imports(62) logic(65) 0b(90) };(91) spendingValidator[(95) Datum;(96)  logic(97) ];(98)  export(101)
```

Negative sweeps, all clean:

- **No percent comments** — `grep -n "%" <artifact>` → nothing (KRD-02; Phase 8:
  "Karda applies q slash-comment rules and does not treat percent as a comment").
- **No pre-lock / retired forms** — `grep -n -i "plutus:\|ScriptContext\|Spending \$\|on [A-Z][a-z]*:\|require_always_accept\|select \|join \|align \|covers\|lookup\[\|KARD-SURFACE"` → nothing (KRD-01, KRD-13, KRD-15(4)/(7)/(8)).
- **No cross-language leakage** — the only hits for COBOL/Pascal/BASIC/Prolog/Scala
  tokens (`REM`, `DIM`, `VALIDATOR`, `SCRIPT-CONTEXT`, `end.`, `:-`, `ACCEPT`,
  `REJECT`, `func`, `const`, `=>`, `::`) are **inside comment prose** naming the
  Helios source's own constructs (`MintingPolicyHash::new`, `AssetClass::new` at
  :61) or the header's `self-accept` wording (:12). Naming a foreign construct in
  a comment is attested canonical practice — `FC00-always-accept/karda/port.karda:8-14`
  itself discusses `require_always_accept`, `&/ ()` and `&/ []` in comment prose.
- **No invented glyph/Unicode syntax** — pure ASCII (KRD-13, LD-K1).
- **No embedded UPLC, no host-language code, no expected-answer tables** (A7).
  The `constr`/`constrType` hits are comment prose describing the datum module.
- **No fabricated literals** (A7): the artifact contains **zero** byte-array
  literals, key hashes, policy ids, or asset names. The only literal in the whole
  file is the Boolean atom `0b`. This is the right outcome — KRD-12 / Phase 8
  "Open decisions outside the locked fixtures" leave 28-byte identity spellings
  unfrozen, and the source's two symbols are the empty byte array
  (`faucet.hl:15-16`, both literally `#`). Inventing hex would have been the
  fabrication; declining to is sanctioned (KRD-19(3): "NO placeholder-literal
  alternative exists").
- **Slash-comment placement is unambiguous** (KRD-02): every non-blank line is
  either one of the nine code lines above or begins with `/` at column 1 or after
  whitespace (indented `  / …` at :70-91). None of the nine code lines contains a
  `/` at all, so there is no attached-slash (`+/amounts` iterator) or
  trailing-slash hazard anywhere in the file.
- **Policy purity** (KRD-04): no `cast`, `constrTag`, or `unwrapJust` in the body;
  the policy touches only the combinator's checked `tx`/`datum` and returns a
  scalar Boolean, satisfying "the adapter statically rejects a policy function
  with a non-Boolean result".

**The `imports:` of a module that does not exist is not an A7 pseudo-import.** I
tested this rather than assuming it:

- `find . -path ./.git -prune -o -name "*DatumV1*" -print` → **nothing**.
- `find . -path ./.git -prune -o -name "PlutusV3*" -print` → **nothing**.
- Repo-wide `grep -rl "VestingDatumV1"` finds it only in the locked fixtures
  (`test/family/locked_fc01/family_vesting_claim.{karda,pascard,abas}`), the
  Phase 8 authority, the style guides, and review dossiers — never as a module
  source file. The only `PlutusV3` hits in `src/` are adabasic's unrelated
  `type target = PlutusV3` (`src/adabasic/basic_core.mli:91`).

So the **locked fixture's own import line is equally unbacked at base.** KRD-03(1)
*mandates* the import and KRD-14 *forbids* the inline-declaration alternative;
reading A7's "pseudo-`import` of nonexistent modules" to condemn this artifact
would condemn the exemplar. Phase 8 LD-K3 places "the library and datum-module
definitions … part of its public implementation contract", i.e. product-library
work, not artifact work. The artifact and `LIMITATIONS.md:65,68` disclose the
state ("described, not authored"; field spellings "owned by the product datum
library implementation contract"). Sanctioned and disclosed — see advisory A-5
for the one wording nuance.

**Purpose is not swapped** (A9): source `faucet.hl:1` is `spending faucet`;
artifact header :8 `/ purpose: spending`; the call site is
`PlutusV3.spendingValidator` (:97), which is how the locked surface states
Spending (KRD-03, LD-K3: "states Spending purpose at the call site"). The source
is single-purpose, so no dual-purpose judgment arises.

## 4. Class 1 — Fidelity (blocking): **PASS**

I traced every policy-bearing element of `faucet.hl` (read in full, 60 lines) to
the artifact or to a `LIMITATIONS.md` karda entry. **All 19 elements are
accounted for; nothing is silently simplified.**

| # | Source element | Where it lands |
|---|---|---|
| 1 | `spending faucet` (:1) | artifact :8 `purpose: spending`; :97 `spendingValidator` call site |
| 2 | `struct Datum {withdrawalAmount: Int; faucetTokenName: ByteArray}` (:3-6) | artifact :45-52 (tag 0, both fields, **source order**); :98 `FaucetDatumV1.FaucetDatum`; field-type spelling gap at `LIMITATIONS.md:65` |
| 3 | mandatory `datumIn: Datum` arg (:18) | artifact :29-30 — combinator's required-Just decode. **Verified true**: Phase 8 `spendingValidatorApply` does `unwrapJust[spending`maybeDatum;datumType]` |
| 4 | `enum Redeemer {Withdraw {senderPkh; accessTokenName}}` (:8-13) | `LIMITATIONS.md:55` (KRD-15(4): no redeemer in the ABI; KRD-19(3) relocation inapplicable — per-transaction choices, not instance parameters); artifact :31-32, :54-57 |
| 5 | `const ACCESS_TOKEN_SYMBOL: ByteArray = #` (:15) | `LIMITATIONS.md:56`; artifact :57-64 |
| 6 | `const FAUCET_TOKEN_SYMBOL: ByteArray = #` (:16) | `LIMITATIONS.md:56`; artifact :57-64 |
| 7 | `ctx.tx` (:19) | artifact :30-31 — combinator owns context decode, policy gets checked `TxInfo`. **Verified**: Phase 8 `userFunc[ctx`tx;typedDatum]` |
| 8 | `ctx.get_current_validator_hash()` (:20) | `LIMITATIONS.md:62` (SPV5: "no validator-hash view"); artifact :33-34 |
| 9 | `tx.outputs_locked_by(vHash)` (:21) | `LIMITATIONS.md:62`; artifact :33, :71-73 |
| 10 | `ctx.get_current_input().value` (:22) | `LIMITATIONS.md:58` (SPV1: "needs current-input value") |
| 11 | `MintingPolicyHash::new` ×2, `AssetClass::new` ×2 (:26-36) | `LIMITATIONS.md:57`; artifact :34-35, :61-62 |
| 12 | `tx.outputs_sent_to(red.senderPkh)` (:37) | `LIMITATIONS.md:59` (SPV2: "sender-keyed output traversal") |
| 13 | shape gate `length == 1 && length >= 1` (:38-39) | `LIMITATIONS.md:62`; artifact :71-73 — **directions preserved**: "exactly one" for `== 1`, "at least one" for `>= 1` |
| 14 | SPV5 else-arm `false.trace` (:55-57) | `LIMITATIONS.md:62`; artifact :73 "else SPV5 rejects (56)" |
| 15 | **SPV1** `faucetAssetValIn - faucetAssetValOut == datumIn.withdrawalAmount` (:44, operands :22,:40,:41) | `LIMITATIONS.md:58`; artifact :74-76 — **operator direction preserved**: "the spent input's faucet-token quantity (22, 41) **minus** the continuation output's (40)" |
| 16 | **SPV2** `faucetAssetPkhOut == datumIn.withdrawalAmount` (:45, operand :42) | `LIMITATIONS.md:59`; artifact :77-78, incl. `.head` → "the **first** output to senderPkh" |
| 17 | **SPV3** `accessTokenPkhOut == 1` (:46, operand :43) | `LIMITATIONS.md:60`; artifact :79-80 — literal `1` recorded, "that **same** output" (`txOutputsPkh.head`), "redeemer-named asset class" (`red.accessTokenName`, :35) |
| 18 | **SPV4** `head.datum.switch {Inline => from_data(..) == datumIn; else => false}` (:47-53) | `LIMITATIONS.md:61`; artifact :81-82 — both arms captured ("is inline **and** decodes to a FaucetDatum **equal to the spent one**") |
| 19 | **SPV6** `else => false.trace("SPV6: ")` (:59) | `LIMITATIONS.md:63`; artifact :83-84 "the wrong-redeemer arm rejects (59), unreachable with the source's single Withdraw constructor" |

Also accounted for: the `&&` chain (:44-46) — conjunction *is* expressible on this
surface (KRD-07 sequences independent conditions as separate `require`s), so it
is not a gap and correctly is not recorded as one; it is the **operands** that are
inexpressible. All six SPV trace labels survive: SPV1-SPV5 in the artifact
(:73,:74,:77,:79,:81) and SPV1-SPV6 in `LIMITATIONS.md:58-63`.

### The posture is the right rung, and I checked the alternative

`LIMITATIONS.md:64` states the posture and the KRD-17-mandated net relation:
"Posture KRD-17(b) fail-closed: policy result is constant `0b`; **net acceptance
relation is strictly stronger than the source** — rejects every spend, accepts
nothing the source accepts and nothing it rejects." Artifact :40-43 says the same.
Both are **correct**: a policy accepting the empty set accepts a strict subset of
the source's accepts.

Rung (b) rather than the default rung (a) is the right call and is properly
grounded (artifact :38-39: "Accepting anything would authorize an unverified
faucet drain"). KRD-17(a) is an *expressible-subset* translation; here the
expressible subset of obligations is **empty**, so rung (a) would degenerate to
`1b` — accepting every spend of a faucet UTxO holding a token stock, with SPV1-SPV5
all unverified. That is precisely the "accepting would authorize unverified state
transitions" trigger for rung (b).

**I specifically tested whether any obligation was expressible and dropped.** The
datum *is* readable on this surface — KRD-06 sanctions symbol-key lookup, and the
fixture does `(datum`beneficiary) in tx`signatories` (fixture:4). So
`datum`withdrawalAmount` and `datum`faucetTokenName` are spellable. But every
source obligation *compares those fields against ledger quantities* (token amounts
in outputs, asset-class counts, output-set shapes), and no sanctioned view exposes
outputs, values, per-asset-class quantities, output inline datums, or the current
validator hash. No source condition becomes statable from a datum lookup alone,
and any standalone predicate on `withdrawalAmount` (e.g. `>0`) would assert a
condition the source never makes. The artifact reaches the same conclusion
explicitly at :88-89 ("a surrogate condition would state one the source does not
make"), which is KRD-10's anti-surrogate rule applied correctly. **No expressible
obligation was withheld.**

I verified the artifact's negative claim about the surface rather than trusting
it: extracting the Phase 8 `<section id="karda">` and grepping for
`output|value|assetclass|validator hash|inline` returns only (i) the LD-K1
**supplemental** reduction fragment `amounts:outputs[`lovelace];` — which the
authority itself fences ("This reduction fragment is supplemental. The locked FC01
fixture uses only the q operations shown in its policy") and which KRD-15(5)
classifies as pre-lock-only; (ii) prose about the *ignored output reference* in
the Spending tag-1/arity-2 check; (iii) unrelated `PubKeyHash`/`value` word
matches. The only documented checked view named anywhere in the authority is
`tx[`validity;`from]` (and `tx[`validity]`), plus `tx`signatories` in the fixture.
Note that even the supplemental fragment would not rescue SPV1-SPV3: it yields
lovelace, not per-asset-class token quantities, and `AssetClass::new` has no
construct at all. The artifact's citation `(KRD-06, KRD-15(5)-(6))` at :34 is
accurate.

### Source-line citations: every one I checked is correct

Because a reject-all artifact carries its whole fidelity burden in its records, I
re-derived each cited line against the source instead of spot-checking:

- `faucet.hl:15-16` (artifact :59, `LIMITATIONS.md:56`) → the two `const … : ByteArray = #` lines. ✔ and `#` with no digits *is* the empty byte array. ✔
- `faucet.hl:38-56` (artifact :25) → the full `if … else { false.trace("SPV5: ") }` block. ✔
- `faucet.hl:24-57` (artifact :70) → `redeemer.switch {` through the else-arm's closing brace. ✔ (the switch as a whole closes at :60; the cited range covers the Withdraw obligations — no misrepresentation)
- `38-39` / `56` (artifact :73) → `if (txOutputsContract.length == 1 &&` / `txOutputsPkh.length >= 1 ) {` / `false.trace("SPV5: ")`. ✔
- `22, 41` / `40` / `44` (artifact :75-76) → `faucetAssetVal … get_current_input().value` / `faucetAssetValIn` / `faucetAssetValOut` / the SPV1 conjunct. ✔
- `42, 45` (artifact :78) → `faucetAssetPkhOut` / SPV2 conjunct. ✔
- `43, 46` (artifact :80) → `accessTokenPkhOut` / SPV3 conjunct. ✔
- `47-53` (artifact :82) → `txOutputsContract.head.datum.switch { … }` incl. `else => false.trace("SPV4: ")`. ✔
- `59` (artifact :83) → `else => false.trace("SPV6: ") // wrong redeemer`. ✔ and `enum Redeemer` has exactly one constructor (:8-13), so "unreachable" is right. ✔

**15 of 15 checked citations resolve to the claimed content.** Rule-id citations
are also correct: KRD-15(4) really is in-policy redeemer dispatch; KRD-19(3)
really is datum relocation and really does say no placeholder-literal alternative
exists; KRD-12 really is literals/identities with the open decision; KRD-17(b)
really is fail-closed; KRD-06/KRD-15(5)/(6) really govern the missing views.

### Precedent citations: all three verified real, not invented

- "the CU-017/CU-025/CU-040 karda posture" (artifact :40) → all three artifacts
  end in a constant `0b` fail-closed policy: `CU-017….karda:57`,
  `CU-025….karda:66`, `CU-040….karda:90` (CU-025:65 even carries the same
  sentence shape, "a `0b` result rejects every spend of the pooled UTxO"). ✔
  All three also register the entry (one `exportValidator` each), so
  reject-all-**with**-export is the family convention, and KRD-17 permits it. ✔
- "as with the CU-040 status field" (artifact :52) → `CU-040….karda:52-58`
  ("implementation contract, in the EscrowDatumV1 pattern"; the Status sum type's
  spelling left to the library). ✔
- "the CU-021 secret-parameter precedent" (artifact :64) → `CU-021….karda:60-65`
  ("The secret parameter (ByteArray, a …) … is unrepresented here — a recorded
  gap, not an unresolved [symbol]"). ✔
- "`LIMITATIONS.md:68` CU-029/CU-040/CU-031 precedent" for datum modules being
  product-library contract → `CU-029….karda:29-31` uses **byte-identical** header
  wording ("the locked module form, resolved from the installed module set like
  the fixture's `VestingDatumV1`"); `CU-031….karda:64-66,72` likewise ("`FundsDatumV1`
  declares `FundsDatum` as constrType tag 0 …"; "attests no ScriptHash constrType
  field type (the fixture module …)"). ✔ My first keyword grep missed these two
  because they phrase it differently; I re-checked with the right terms before
  concluding the citation is sound.

## 5. Class 3 — Idiomaticity (quality): **PASS**

Judged against the locked fixture (the FC00-FC07 karda examples are **pre-lock**
and cannot be the model — Phase 8: "Current Karda examples use the older
plan-shaped route and percent comments"; I confirmed
`FC00-always-accept/karda/port.karda:1-15` is percent-commented and ends in the
retired `require_always_accept[…]`, and `FC07-gift-simple/karda/port.karda:2-7`
carries a `plutus: v3` / `ctx: ScriptContext` / `s: Spending $ ctx`script`
preamble).

- **Single layer** (KRD-01): locked surface throughout, no mixed preamble. ✔
- **Order matches the fixture exactly** (KRD-01): comment → `imports:` → policy
  lambda → combinator → export. ✔
- **Naming** (KRD-11): `faucetLogic`, `compiledValidator` lowerCamelCase; no
  value capitalized to look like a type. ✔
- **Layout**: 2-space body indent, ` };` and ` ];` closers with leading space,
  matching fixture:7,13 byte for byte. ✔
- **Comment register**: the analytic slash-comment header is the W1 karda family
  idiom, not an outlier — `imports:` lands at line 66 here vs 49 (CU-025), 62
  (CU-040), 80 (CU-144). The `--` em-dash substitute in prose appears in 28 of 34
  karda artifacts. ✔
- **No `require` statements**: correct, not a KRD-07 lapse — there is no
  expressible condition to guard, and KRD-15(8)/KRD-17 sanction the degenerate
  constant-Boolean result. I am the review KRD-15(8) asks to confirm it, and I
  confirm.

No non-idiomatic-but-legal construct found, so there are no rewrite suggestions to
make.

## 6. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the companions was re-derived from primary evidence; none
was credited on assertion. Results:

- `LIMITATIONS.md:68` "Provenance verified by running `shasum -a 256` on the pinned local file; output equaled the controller's pre-verified digest" → **true**: I ran it, `aff230e8…f2c03`. ✔
- `LIMITATIONS.md:56` "empty byte arrays, `faucet.hl:15-16`" → **true** (both `= #`). ✔
- `LIMITATIONS.md:64` net-acceptance "strictly stronger" → **true** (§4). ✔
- `LIMITATIONS.md:65` "fixture module form attests only PubKeyHash/POSIXTime" → **true**: Phase 8's `VestingDatumV1` module shows exactly `PlutusV3.PubKeyHash` and `PlutusV3.POSIXTime`, and adds "Capitalization alone never creates a type". So there genuinely is no attested spelling for an `Int` or `ByteArray` datum field. ✔
- `LIMITATIONS.md:55` "No redeemer in the locked policy ABI (KRD-15(4))" → **true**: `spendingValidator:{[datumType;userFunc] …}` and `userFunc[ctx`tx;typedDatum]` pass two arguments. ✔
- `LIMITATIONS.md:58-62` SPV1-SPV5 inexpressibility → **true** (§4 sweep of the Phase 8 karda section). ✔
- `LIMITATIONS.md:66` "No syntax route run: the ask forbids parsers/builds" → consistent with `WORK-ORDER-TEMPLATE.md:150` ("Lanes do not run builds or parse commands — the controller performs") and with the controller-run data in `VERIFICATION.md`. No contradiction between the two files. ✔
- `SOURCE.md:3-11` provenance block → repo, commit, path, source sha256, license, base commit all **verified** (§1, §7). ✔
- `SOURCE.md:14` "Wave W1 (T-19 selection: `waves/W1-selection.md`)" → **true**: `W1-selection.md:59` row 4 is `CU-207-gimbalabs-helios-faucet | Gimbalabs Helios faucet | Faucet / controlled distribution | W1 | MIT | gimbalabs/ppbl-2024-helios-examples :: contracts/faucet.hl`. ✔
- `SOURCE.md:38` "Purpose (source): spending" → **true** (`faucet.hl:1`). ✔
- `SOURCE.md:15` "each lane re-verified independently" / `:39` "Provenance verified by lane: yes" → **not independently verifiable by me** (I cannot observe the lane's session). Immaterial: the underlying fact is true, so the claim is not false in substance.

No overstated fidelity claim, no missing limitation for a policy-bearing element,
no fabricated verification data. The records are unusually precise — they name the
exact source line for each untranslated obligation, state the operator direction
of SPV1 correctly, and volunteer the gaps (field-type spellings, unrepresented
constants, unauthored module) rather than papering over them. **No REJECT
trigger.**

## 7. Class 5 — License / provenance (blocking): **PASS**

All A1 fields present in the artifact header, one `/` per line (KRD-02):

| Field | Artifact | Verified against |
|---|---|---|
| unit id | :1 `CU-207-gimbalabs-helios-faucet` | ask; unit directory name |
| corpus row | :2 `CC-0207` | ask |
| repo | :3 `gimbalabs/ppbl-2024-helios-examples` | `W1-selection.md:59`; local corpus path |
| commit | :4 `59037411336a80e8e48555a0b6173aa5ff55dddd` | local path segment `59037411336a` |
| path | :5 `contracts/faucet.hl` | file exists there |
| source sha256 | :6 `aff230e8…f2c03` | **my own `shasum`** (§1) |
| license | :7 `MIT` | **upstream `LICENSE`** (below) |
| purpose | :8 `spending` | `faucet.hl:1` |
| base commit | :9 `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` | ask; `git log -1` on that sha → "review(stage0): accept finite R4 exit correction" (2026-09-18) — the commit exists |
| date | :10 `2026-09-22` | see A-2 |
| lane | :11 `w1-cc-0207-karda` | see A-3 |
| reviewer | :12 `queued (a senior review is pending; you never self-accept)` | see A-4 |

**A8 license hygiene, verified first-hand** — I did not take MIT on trust:
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/LICENSE`
begins "MIT License / Copyright (c) 2023 Context Solutions Inc. / Permission is
hereby granted, free of charge…". Permissive; **no GPL/AGPL**, so no user
decision is required. ✔

**Reviewer field is correct for this round.** The ask's rule: `queued`-plus-reviewer-id
only on artifacts already through an earlier review round, otherwise plain
`queued`. This is W1 round 1 and the field names no reviewer id — it reads
`queued`. KRD-19(1) ("written `queued` by lanes and filled ONLY by the
controller"; "never self-fill") is satisfied: the lane did not self-accept. ✔

## 8. Findings

**Blocking findings: none.** Non-blocking advisories, each with the reason it does
not trigger REVISE:

**A-1 (class 1/4 documentation parity — non-blocking).** The karda section of
`LIMITATIONS.md` (:55-68) is the only one of the five language sections with no
explicit entry for the source's `.trace("SPVn: ")` diagnostics; adabasic (:16),
cabol (:33) and cardalog (:47) each record the drop.
*Why not blocking:* `.trace()` is **not policy-bearing** — in Helios it emits an
off-chain log tag and returns its operand unchanged, so it cannot alter
acceptance; rubric class 1 scopes to "policy-bearing literal, branch, or
operator". Nothing is hidden either: all six labels survive (SPV1-SPV5 in the
artifact at :73,:74,:77,:79,:81; SPV1-SPV6 in `LIMITATIONS.md:58-63`), and there
is no `trace` construct in KRD-15's sanctioned list, so the intrinsic is
inexpressible by rule rather than by omission. *Optional controller wording, if
parity is wanted:* add to the karda section — "`.trace("SPVn: ")` diagnostics have
no locked construct (KRD-15); labels preserved as comment text only, off-chain
effect, no policy consequence."

**A-2 (class 5 — non-blocking, controller-owned).** Artifact header :10 reads
`date: 2026-09-22` while `SOURCE.md:12` reads "Translation date: 2026-09-23".
*Why not blocking:* the A1 field is present and well-formed; `2026-09-22` is
uniform across the wave (my census of 30 `.karda` artifacts: **30/30** carry
`date: 2026-09-22`), the sibling adabasic lane discloses the pin
(`LIMITATIONS.md:20` "Header date 2026-09-22 per the ask, not today"), and the
peer review record already logs the same census (`…/CU-001-…-karda/REVIEW.md:306`,
"date tokens across all 170 artifacts (170/170 `2026-09-22`)"). This is a
controller header-convention item, not a per-artifact defect the lane could fix.

**A-3 (class 5 — non-blocking, systemic, controller-owned).** Header :11 lane
`w1-cc-0207-karda` is CC-row-based, while KRD-19(2) prescribes unit-based
`wave-<unit-slug>-karda` "matching coverage.jsonl".
*Why not blocking:* the value is controller-pinned (`WORK-ORDER-TEMPLATE.md:111`
has the controller fill `<LANE-ID>`) and campaign-uniform — my census shows all W1
karda artifacts on `w1-cc-NNNN-karda` and all pilot ones on `pilot-cc-NNNN-karda`.
Sibling lanes disclosed the conflict and deferred to the pin
(`CU-026…/LIMITATIONS.md:57`). Peer reviews rule it a systemic advisory for the
integration gate, not a lane deviation:
`…/CU-001-…-karda/REVIEW.md:238-245`, `…/CU-021-…-karda/REVIEW.md:312`
("advisory, systemic S-9 … non-blocking … controller integration-gate
reconciliation"), `…/CU-022-…-karda/REVIEW.md:331-339`. REVISE-ing this artifact
for a field the lane had no discretion over would be inconsistent with that
record and would burn a revise round on a controller reconciliation. If the
controller reconciles toward KRD-19(2), the one-token edit here is
`w1-cc-0207-karda` → `w1-cu-207-karda`.

**A-4 (class 5 — non-blocking nit).** `WORK-ORDER-TEMPLATE.md:122-123` says "The
lane always writes the literal `reviewer: queued`"; header :12 appends the
parenthetical `(a senior review is pending; you never self-accept)`.
*Why not blocking:* the field **begins with the literal `queued`** and names no
reviewer id, so KRD-19(1)'s substance (never self-fill, controller fills after
ACCEPT) and the ask's own criterion are both met. The parenthetical is a
campaign-wide lane convention, not a this-lane invention: my census of 30 karda
artifacts finds it (or the CU-029 variant `…; self-accept barred`) on 14, and
plain `queued` on the rest — including artifacts peer reviews already ACCEPTed
(CU-025, CU-031, CU-037, CU-039, CU-144, CU-154, CU-164). Controller may strip it
wave-wide for template literalism.

**A-5 (class 2 wording nuance — non-blocking).** Artifact :45-46 says
`FaucetDatumV1` is "resolved from the installed module set like the fixture's
`VestingDatumV1`". No installed module set containing either name exists at base:
`find` for `*DatumV1*` and `PlutusV3*` returns nothing repo-wide (§3).
*Why not blocking:* the sentence's own comparator is the fixture, whose import is
in exactly the same unbacked state, so the claim is true *as a convention
statement* and cannot be an A7 pseudo-import (§3). The artifact discloses the
residual gap in the same breath (:49-52 — the fixture "attests only PubKeyHash and
POSIXTime field types, so the concrete spellings … are the product datum library's
implementation contract … the gap is recorded"), as does `LIMITATIONS.md:65,68`
("described, not authored"). CU-029 `.karda:29-31` carries byte-identical wording,
so this is family-wide phrasing. *Optional sharpening, if the controller wants it
wave-wide:* "…named per the fixture's `VestingDatumV1` convention; no module file
resolves at campaign base — product-library implementation contract."

## 9. Checks run (all executed during this review)

Hashes and provenance:
1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-207-gimbalabs-helios-faucet/CU-207-gimbalabs-helios-faucet.karda` → `1750b592…a881` (matches ask).
2. `shasum -a 256 <corpus>/repositories/gimbalabs/ppbl-2024-helios-examples/59037411336a/contracts/faucet.hl` → `aff230e8…f2c03` (matches pin).
3. `wc -l` on the source → 60 lines; source **read in full**.
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` → `ad279f33…b6153` (matches `sections/karda.md:5-6`).
5. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` (matches `sections/karda.md:8`).
6. `head -5 <corpus>/…/59037411336a/LICENSE` → "MIT License / Copyright (c) 2023 Context Solutions Inc." (A8, first-hand).
7. `git log -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → exists, 2026-09-18.

Mechanical gate (A5/A6):
8. `_build/install/default/bin/karda check <artifact>` → **exit 1**, `karda syntax line 1, column 1-line 1, column 1: unexpected character` — matches `VERIFICATION.md:33,35` exactly.
9. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → **exit 1**, identical diagnostic (baseline: the route is pre-lock).
10. `_build/install/default/bin/karda` (no args) → usage; confirms `check FILE` is a real subcommand and `parse` is not a karda route (matches the `sections/karda.md:246-252` correction record).
11. Route currency without building: `find src/karda -type f -newer _build/install/default/bin/karda` → empty; `git log --oneline 2c2700dcc…HEAD -- src/karda` → empty; `git merge-base --is-ancestor 2a52e488c 2c2700dcc…` → YES.

Surface legality and idiom:
12. `grep -vn "^\s*/" <artifact>` → code-line census (9 executable lines) and blank-line map.
13. `grep -n "%" <artifact>` → nothing (no percent comments).
14. `grep -n -i "plutus:\|ScriptContext\|Spending \$\|on [A-Z][a-z]*:\|require_always_accept\|select \|join \|align \|covers\|lookup\[\|KARD-SURFACE" <artifact>` → nothing.
15. `grep -n -i "\bREM\b\|\bDIM\b\|\bVALIDATOR\b\|SCRIPT-CONTEXT\|end\.\|:-\|ACCEPT\b\|REJECT\b\|PROCEDURE\|IDENTIFICATION\|def \|func \|let \|const \|=>\|::" <artifact>` → comment-prose hits only.
16. `LC_ALL=C grep -n '[^ -~]' <artifact>` → nothing (pure ASCII); `wc -l`/`wc -c` → 103 lines / 5255 bytes; `tail -c1 | xxd -p` → `0a`.
17. `grep -n -i "constr\|builtin\|force\|delay\|lam \|ZK-\|#" <artifact>` → comment prose only (no embedded UPLC).
18. Read `test/family/locked_fc01/family_vesting_claim.karda` (16 lines) and compared all nine artifact code lines against it.
19. Read `examples/family/contracts/FC00-always-accept/karda/port.karda` and `FC07-gift-simple/karda/port.karda` (confirms both are pre-lock, so not the model).
20. Structural diff of code lines vs `CU-025….karda` and `CU-040….karda`.
21. `grep -l -- " -- " <all .karda>` → 28 of 34; `grep -n '^imports:'` line numbers across CU-207/CU-025/CU-040/CU-144 → 66/49/62/80 (header-length idiom).
22. Module-existence tests: `find . -name "*DatumV1*" -print` → none; `find . -name "PlutusV3*" -print` → none; `grep -rl "VestingDatumV1" --exclude-dir=.git .` → docs/fixtures/reviews only; `grep -rn "PlutusV3" src/` → adabasic's unrelated `type target = PlutusV3`.

Authorities and fidelity:
23. Read `REVIEW-RUBRIC.md` (all 6 classes, verdict rules, §5 A6 caveat), plan `§8` A1-A12 and `§9` (lines 255-334), `sections/karda.md` in full (337 lines, KRD-01…KRD-19), `HARNESS.md:64-79` baseline route evidence, `WORK-ORDER-TEMPLATE.md` header/lane/reviewer pins, `waves/W1-selection.md:59`.
24. Read Phase 8 `<section id="karda">` (lines 865-985) plus the conformance-matrix Karda rows and "Open decisions outside the locked fixtures" (lines 1195-1290) — verified `spendingValidator` arity, `unwrapJust` required-Just decode, purpose-at-call-site, `0b` rejects / `1b` Unit, the frozen extension list, `constrType` module form, q slash-comment rule, and the unfrozen identity-literal decision.
25. Phase 8 karda-section sweep for sanctioned output/value views: `awk '/<section id="karda">/,/<\/section>/' | grep -n -i "output\|value\|assetclass\|asset class\|validator hash\|validatorhash\|inline"` → only the fenced LD-K1 supplemental fragment and unrelated prose.
26. Full 19-element source-to-artifact fidelity trace (§4 table), including all 15 source-line citations and every KRD rule-id citation re-derived from `sections/karda.md`.
27. Precedent verification: `grep -n "0b\|1b\|require\["` in CU-017/CU-025/CU-040 `.karda` → constant `0b` in all three; `grep -c exportValidator` → 1 each; CU-021 `.karda:48-65` secret-parameter gap; CU-040 `.karda:52-58` status-field contract; CU-029 `.karda:29-31` and CU-031 `.karda:64-72` datum-module convention.
28. Header-field census across all 30 `.karda` artifacts under `examples/corpus-idiomatic/` (`reviewer:` / `lane:` / `date:`), for A-2/A-3/A-4.
29. `grep -o "SPV[0-9]"` on the artifact (SPV1-SPV5) and on the `LIMITATIONS.md` karda section (SPV1-SPV6) — label-survival check for A-1.
30. Peer-review record for consistency: verdict lines of all 21 completed `w1-r1/*karda*/REVIEW.md`, plus their lane-id rulings (`CU-001`:238-245, `CU-021`:215-227,312, `CU-022`:331-339).
31. `mkdir -p` of my own dossier directory; writes limited to `REVIEW.md` + `SHA256SUMS` there.

## 10. What I did NOT check (stated, not guessed)

- **I did not run `dune exec karda -- check`** — the literal command string at
  `VERIFICATION.md:32`. `dune exec` can trigger a build, and the ask bars
  `dune build` / `make`. I ran the ask's command,
  `_build/install/default/bin/karda check …`, which `VERIFICATION.md` itself says
  is how the recorded run was executed ("executed via
  `_build/install/default/bin/karda`"). Exit and diagnostic matched.
- **I did not build anything**, so I cannot certify the binary is byte-identical
  to a from-scratch rebuild of `src/karda` at HEAD. I verified the weaker but
  relevant facts: no `src/karda` file is newer than the binary, and `src/karda` is
  unchanged between base commit `2c2700dcc` and HEAD.
- **I did not open any campaign ledger** — `campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`,
  `STATUS.md` — because the ask bars touching them. Consequences, stated plainly:
  (i) the header-lane vs coverage-lane comparison in A-3 rests on the **peer
  review records** (`CU-001`:238-239, `CU-021`:222-227, `CU-022`:331-339) and my
  own artifact-header census, **not** on my own read of `coverage.jsonl`; (ii) the
  `CC-0207` row id, category and MIT license rest on the ask's statement,
  `W1-selection.md:59`, and the upstream `LICENSE` file — not on
  `catalogue-map.jsonl`.
- **I did not compile or evaluate the artifact** (no UPLC, no `eval`, no `cost`,
  no source map). This is impossible, not skipped: the route rejects at line 1
  column 1, and it rejects the locked fixture identically. So the artifact's
  *runtime* behaviour — that a constant `0b` policy really rejects every spend
  through the emitted validator — is reasoned from Phase 8's semantics ("`0b`
  rejects"; `require["validator returned false";result]`), **not measured**.
- **The route validated nothing past line 1 column 1.** No parse-level evidence
  exists for lines 2-103; my A3 sanction for the body is inspection-based (§2
  caveat).
- **I did not execute any Helios toolchain** and did not read Helios compiler
  sources, so two source-side readings are reasoned, not executed: (i) `#` with no
  digits is the empty `ByteArray` (`faucet.hl:15-16`) — supported by the source's
  own type annotation and by the cardalog lane's independent note that a digitless
  literal is what the template ships; (ii) a lone Helios `struct Datum` maps to
  constructor tag 0, matching the fixture's `constrType[0; …]`. Neither affects
  the verdict: both constants are unrepresented and the datum is only decoded, so
  no acceptance behaviour turns on them.
- **`.trace()` semantics** are reasoned from its use in the source (a method on a
  `Bool` inside the returned `&&` chain, returning the operand) and from three
  sibling language sections that characterize it as off-chain — not from executing
  Helios. This underpins A-1's "not policy-bearing" judgment.
- **Whether a `FaucetDatumV1` module with `Int`/`ByteArray` fields would actually
  check** is unverifiable at base — no module exists, and no attested spelling for
  those field types exists (Phase 8 attests only `PubKeyHash`/`POSIXTime`).
  Correctly recorded as a gap at `LIMITATIONS.md:65`.
- **I did not review the four sibling-language artifacts** in this unit
  (`.abas`, `.cabol`, `.clog`, `.pascard`) beyond grepping them for precedent and
  convention evidence. One artifact per ask; their verdicts belong to their own
  reviews.
- **I did not read the translator's self-report** — not in the repo, not
  requested, not reconstructed (bias control).
- **I did not verify the filled W1 work order's bytes** — it is not persisted in
  the repo. The claim that it pinned `lane: w1-cc-0207-karda`, `date: 2026-09-22`
  and the parenthetical reviewer wording is **inferred** from the 30/30 and 30/30
  header censuses plus sibling lanes' disclosure notes (`CU-026…/LIMITATIONS.md:57`,
  `CU-207…/LIMITATIONS.md:20`), not from the work order itself.

---

## 11. Verdict

**ACCEPT** — record as **`accepted-pending-route`** (A6; `a6_confirmed: true`).

The artifact is a locked-surface, fixture-isomorphic Karda spending validator
whose nine executable lines are each individually sanctioned; whose 19 source
policy elements are all traceable to the artifact's records or to a
`LIMITATIONS.md` karda entry with correct line-level citations (15/15 checked);
which takes the correct KRD-17 rung — fail-closed, because the expressible
obligation set is genuinely empty and rung (a) would have degenerated to a
faucet-draining `1b`; which fabricates nothing (zero literals beyond `0b`, no
invented hex, no unsanctioned views); whose companions' testable claims all
survived independent re-derivation; whose MIT provenance I verified from the
pinned upstream `LICENSE`; and whose recorded gate failure I reproduced exactly
and showed to be the pre-lock route's, since the locked fixture fails identically.

Advisories A-1…A-5 are documentation-parity and controller-owned header-convention
items. None is a per-artifact defect, none misstates the source, and none should
consume a revise round.
