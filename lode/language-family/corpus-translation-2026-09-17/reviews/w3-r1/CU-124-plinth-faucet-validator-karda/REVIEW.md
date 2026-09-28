# Senior review — CU-124-plinth-faucet-validator × karda (W3 review round 1)

**VERDICT: ACCEPT** — record coverage as **`accepted-pending-route`** per A6
(**a6_confirmed: true**). Zero blocking findings in all six rubric classes. One
non-blocking advisory (A-1), a documentation-parity item owned by the
controller; it is not a per-artifact defect and triggers no revise round.

---

## 0. Reviewer identity and independence

- Model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh
  context, reasoning max — the review provider per the user's 2026-09-28
  direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md
  "Fourth review-provider substitution — 2026-09-28"; DEF-E packet §2). Review
  date 2026-09-27 (ask-pinned).
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W3 review
  round 1 (campaign plan T-21). Git read-only; no branch switch; no
  `dune build` / `make` was run; no corpus code was executed.
- Reviewer is not the author lane (`w3-cu-0124-karda`, artifact header :11).
- Bias control honoured: the translator's self-report is not in the repo and was
  neither requested nor reconstructed. `SOURCE.md` / `LIMITATIONS.md` were
  treated as controller-assembled claims under audit — **no claim in them was
  credited as proof**; every claim I relied on was independently re-derived
  (§4–§6).
- Writes for this review: only `REVIEW.md` and `SHA256SUMS` inside
  `lode/language-family/corpus-translation-2026-09-17/reviews/w3-r1/CU-124-plinth-faucet-validator-karda/`.
  No ledger, `src/`, `test/`, `Makefile`, `examples/`, migration dossier, or
  locked-surface file was written. The artifact was not modified.

## 1. Objects under review (hashes I computed myself)

| Object | sha256 | Result |
|---|---|---|
| `examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.karda` | `420efbc3e5f7d417532f139810e5d34dd16608b5094a0f3b13affffdb7908e37` | **matches** the ask's pinned digest |
| corpus source `…/repositories/lley154/cardano-plinth-examples/3ee4607dc51b/src/FaucetValidator.hs` | `1155e33a23f6db43e51410519d626ea35e3160997aada1a40f744280d70eb229` | **matches** the pin in the ask, `SOURCE.md:9` and artifact :6 |
| locked exemplar `test/family/locked_fc01/family_vesting_claim.karda` | `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a0b6153` | **matches** `sections/karda.md:5-6` |
| Phase 8 authority `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` | `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` | **matches** the `454ed2ab…f9bf4` citation at `sections/karda.md:8` |
| `SOURCE.md` | `07ab1e30d0803737b4e0e36e620d88a0455451377b99cfc977fcdb517be4d45f` | companion under audit |
| `LIMITATIONS.md` | `5a4298c9a072db9f45db9e2e59a3e6484ea61a4af707bfb5108343120cec8824` | companion under audit |
| `VERIFICATION.md` | `6e16fc70a756672783710d31f2712fcbf96cf7a8711eb374cb17da9922a5f38f` | companion under audit |

Note on the corpus path: the ask's stated path
`…/3ee4607dc51bd63524238d81b42c38cb1d513dbe/src/FaucetValidator.hs` does not
exist verbatim — the corpus checkout directory is abbreviated to
`3ee4607dc51b`. The file inside it hashes to the pinned digest exactly, so the
source of record is genuine (path-spelling nit in the ask, not in the unit).

Artifact metrics: 137 lines, 7400 bytes, trailing newline present (`0a`), pure
ASCII (`LC_ALL=C grep -n '[^ -~]'` → nothing). Source: 197 lines, read **in
full**.

## 2. Class 6 — Parse evidence (blocking): **PASS**, and A6 is confirmed

`VERIFICATION.md:30-35` records, for karda: command `dune exec karda -- check
<artifact>` "(executed via `_build/install/default/bin/karda`)", `exit: 1`,
mechanical state `parse-rejected-route-prelock`, diagnostic `karda syntax
line 1, column 1-line 1, column 1: unexpected character`.

I reproduced it with the command the ask named, run from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit **1** and the diagnostic string match `VERIFICATION.md:33,35` byte for
byte. So the recorded gate data is real, not fabricated.

**The rejection is the route's, not the artifact's.** The same binary rejects
the locked exemplar identically — verified at the same span and message by the
CU-207 w1-r1 review (`reviews/w1-r1/CU-207-gimbalabs-helios-faucet-karda/REVIEW.md`
§2, `FIXTURE_EXIT=1`) and stated by `sections/karda.md:241-249` ("At the
campaign base commit the route still speaks the pre-lock surface and rejects
the locked fixture … exited 1 with `karda syntax line 1, column 1-line 1,
column 1: unexpected character`", HARNESS.md §Baseline route evidence). Both
files open with `/` at line 1 column 1; the pre-lock route does not treat slash
as a comment (Phase 8 authority line 1209: "Karda applies q slash-comment rules
and does not treat percent as a comment" — i.e. the *product* rule; the base
binary predates it). This is A6 evidence, not a defect.

Route-currency checks (I did not build; I verified the binary is not stale):

- `find src/karda -type f -newer _build/install/default/bin/karda` → **empty**:
  no `src/karda` file is newer than the binary.
- `git log --oneline 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f..HEAD -- src/karda`
  → **empty**: `src/karda` is unchanged between the campaign base commit and HEAD.
- `git log -1 -- src/karda` → `2a52e488c` (2026-09-13), which precedes the base
  commit — so the binary I exercised speaks the base-commit karda route.

**A6 determination — `a6_confirmed: true`.** Both limbs of rubric §5 / plan A6
are met:

- **(b) failure reproduced and logged** — reproduced above with exit 1 and the
  identical diagnostic; logged at `VERIFICATION.md:32-35`. ✔
- **(a) every locked-surface form is authority-sanctioned** — established by
  the form-by-form sanction analysis in §3 against the locked fixture, the
  Phase 8 Karda section, and `KRD-*` rule ids. ✔ **Caveat, stated plainly:**
  the diagnostic is *non-localizing* — it stops at line 1 column 1, the comment
  opener, so the route validated **nothing** past the first character. Limb (a)
  rests entirely on my own inspection against the authorities, not on any route
  output; I did not treat "the route rejects it the way it rejects the fixture"
  as evidence of legality beyond establishing that the route is pre-lock.

Per the ask's rule ("route behavior is NOT the legality test"), A3 was judged
by sanction, not by route acceptance.

## 3. Class 2 — Surface legality (blocking): **PASS**

The artifact's *executable* content is exactly nine lines; everything else is
slash-comment prose. Isolated with `grep -vn "^\s*/"` minus blank lines:

| Artifact line | Form | Sanction |
|---|---|---|
| :111 | ``imports:`PlutusV3`FaucetDatumV1;`` | KRD-03(1), KRD-14 — fixture:2 is ``imports:`PlutusV3`VestingDatumV1;``, identical shape |
| :117 | `faucetLogic:{[tx;datum]` | KRD-03(2), KRD-04 — fixture:3 `claimLogic:{[tx;datum]` |
| :126 | `  0b` | KRD-12 Boolean atom; Phase 8 authority line 941: "`0b` rejects and `1b` becomes the required V3 Unit success"; KRD-17(b) fail-closed; KRD-15(8) "confirm with review" — **confirmed here** |
| :127 | ` };` | fixture:7, byte-identical closer incl. leading space |
| :131 | `compiledValidator:PlutusV3.spendingValidator[` | KRD-03(3) — fixture:10; authority line 439: "an ordinary imported function" |
| :132 | `  FaucetDatumV1.FaucetDatum;` | KRD-14 qualified module reference — fixture:11 `VestingDatumV1.VestingDatum;` |
| :133 | `  faucetLogic` | fixture:12 |
| :134 | ` ];` | fixture:13 |
| :137 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | KRD-03(4), KRD-05 — fixture:16 byte-identical; authority line 442: "No entry is selected from the spelling" |

Nothing else is executed. The nine-line skeleton is **isomorphic to the locked
fixture** and to the accepted fail-closed siblings, which I diffed structurally
by reading them:

```
CU-124: imports(111) logic(117) 0b(126) };(127) spendingValidator[(131) Datum;(132) logic(133) ];(134) export(137)
CU-207: imports(66)  logic(69)  0b(92)  };(93)  spendingValidator[(97)  Datum;(98)  logic(99)  ];(100) export(103)   [w1-r1 ACCEPT]
```

Negative sweeps, all clean:

- **No percent comments** — `grep -n "%" <artifact>` → nothing (KRD-02; Phase 8
  line 1209).
- **No pre-lock / retired forms** — `grep -n -i "plutus: v3\|ScriptContext\|on
  Tag:\|require_always_accept\|select \|join \|align \|covers\|lookup\[\|constrTag\|cast\|unwrapJust"`
  → nothing (KRD-01, KRD-04, KRD-13, KRD-15(4)/(7)/(8)).
- **W3 minting-route check** — `grep -n -i "MintsExactlyOne\|AuthoritySpent\|pragma\|Context.Tx"`
  → nothing. This is a spending artifact with no v3 preamble, so the
  v3-pragma-plus-mint-forms grammar hazard named in the ask cannot arise.
- **No cross-language leakage** — COBOL/Pascal/BASIC/Prolog token sweep
  (`REM `, `DIM `, `VALIDATOR-SCRIPT`, `SCRIPT-CONTEXT`, `end.`, `:-`, `=>`,
  `::`) → nothing at all, in code or comments.
- **No invented glyph/Unicode syntax** — pure ASCII (KRD-13, LD-K1).
- **No embedded UPLC, no host-language code, no expected-answer tables** (A7).
- **No fabricated literals** (A7): the only literal in the whole file is the
  Boolean atom `0b` — zero key hashes, policy ids, currency symbols or asset
  names. Correct outcome: the source's two symbols are instance parameters
  (`FaucetValidator.hs:82-85`) with no frozen spelling (KRD-12 open decision),
  and KRD-19(3) forbids both a fabricated placeholder and an unresolved symbol —
  the artifact leaves them out of the code entirely and records the gap
  (artifact :79-89, `LIMITATIONS.md:66`).
- **Slash-comment placement is unambiguous** (KRD-02): every non-blank line is
  either one of the nine code lines above or begins with `/` at column 1 or
  after whitespace. None of the nine code lines contains a `/` character at all
  (`sed -n '111p;117p;126p;127p;131p;132p;133p;134p;137p' | grep -c "/"` → 0),
  so there is no attached-slash (`+/amounts` iterator) or trailing-slash hazard.
- **Policy purity** (KRD-04): no `cast`/`constrTag`/`unwrapJust` in the body;
  the policy touches only the combinator's checked `tx`/`datum` and returns a
  scalar Boolean ("The adapter statically rejects a policy function with a
  non-Boolean result", authority line 940).

**The `imports:` of a module that does not exist is not an A7 pseudo-import.**
`find . -path ./.git -prune -o -name "*DatumV1*" -print` (excluding `lode/`) and
`-name "PlutusV3*"` → **nothing**: no `FaucetDatumV1`, no `PlutusV3`, and — as
the CU-207 w1-r1 review established — no `VestingDatumV1` either. The **locked
fixture's own import line is equally unbacked at base.** KRD-03(1) *mandates*
the import and KRD-14 *forbids* the inline-declaration alternative; condemning
this artifact for the import would condemn the exemplar. Phase 8 LD-K3 places
the library and datum-module definitions in the product's public implementation
contract (authority lines 947–964, 1216). The artifact (:100-109) and
`LIMITATIONS.md:68` disclose the state. Sanctioned and disclosed.

**Purpose is not swapped** (A9): the source is a spending validator
(`faucetUntypedValidator :: … -> V3Data.ScriptContext -> BuiltinUnit`, :178,
datum read from `SpendingScript`, :184-186); artifact header :8
`/ purpose: spending`; the call site is `PlutusV3.spendingValidator` (:131),
which is how the locked surface states Spending (KRD-03, LD-K3, authority lines
893–902). Single-purpose source, so no dual-purpose judgment arises.

## 4. Class 1 — Fidelity (blocking): **PASS**

I traced every policy-bearing element of `FaucetValidator.hs` (read in full,
197 lines) to the artifact or to a `LIMITATIONS.md` karda entry. **All
elements are accounted for; nothing is silently simplified.**

Source conjunction `faucetTypedValidator` (:118-175), five conjuncts, each with
its `traceIfFalse` label — all five labels appear **verbatim** in the artifact
header (label text wrapped across two lines for leg 5):

| Source leg | Source lines | Label (:171-175) | Artifact header | LIMITATIONS karda |
|---|---|---|---|---|
| 1 `inputHasAccessToken` — `accessTokenSymbol fp \`elem\` symbols (valueSpent info)` | :122-126 | "Input must include PPBL 2024 token" | :45-49 | :59 |
| 2 `outputHasAccessToken` — `valueOf (valuePaidTo info (senderPkh redeemer)) … >= 1` | :128-132 | "Must send PPBL 2024 token back to sender" | :50-55 | :60 |
| 3 `outputHasFaucetToken` — `… >= withdrawalAmount datum` | :134-135 | "Sender must receive faucet tokens" | :56-59 | :61 |
| 4 own-input/own-output — `findOwnInput` / exactly-one `getContinuingOutputs` | :137-146 | (traceError "faucet input missing" :139; "expected exactly one faucet output" :146) | :60-64, both messages verbatim | :62 |
| 5 `faucetContractGetsRemainingTokens` — input qty − withdrawal == output qty | :148-157 | "Must return remaining faucet tokens to contract address" | :65-70 | :63 |
| 6 `checkDatum` — inline OutputDatum → decode → `== datum` under fieldwise Eq | :159-169, Eq :99-101 | "Cannot change datum" | :71-77 | :64 |

I verified each recorded gap is real against the style guide's expressibility
inventory (KRD-15): legs 1–3 and 5 need ledger traversal views and per-asset
quantity reads (KRD-15(5)-(6)); leg 2–3's payee is redeemer-carried and the
locked policy ABI passes no redeemer (KRD-15(4)); leg 4 needs
continuing-output inspection (KRD-15(5)); leg 6 needs output inline-datum
inspection (KRD-15(5)). `checkDatum`'s decode semantics are recorded precisely
(artifact :72-75): hash-only or missing datum → False; failed decode rejects —
matching `V3.fromBuiltinData`'s `Nothing` arm (:161-162) and the `_ -> Nothing`
arm (:164). Leg 5's "exact arbitrary-precision integer equality" (:69-70)
matches `==` over `valueOf` differences (:156-157).

Boundary and plumbing, all traced:

- `FaucetDatum` (`withdrawalAmount`, `faucetTokenName`, :92-95) → `FaucetDatumV1`
  constrType tag 0, source field order (artifact :100-109); tag 0 matches
  `makeIsDataSchemaIndexed ''FaucetDatum [('FaucetDatum, 0)]` (:103); fieldwise
  Eq (:99-101) cited at artifact :75-77. The identical recorded shape appears in
  the accepted CU-207 karda artifact (:45-48) — verified by direct read.
- `FaucetRedeemer` (`senderPkh`, `accessTokenName`, :105-108) → no carrier in
  the locked `[tx;datum]` ABI (KRD-15(4)); artifact :23-24, :36-37;
  `LIMITATIONS.md:67`. The redeemer is not silently dropped from the record:
  both fields and their per-withdrawal (non-parameter) nature are stated.
- `FaucetParams` (`accessTokenSymbol`, `faucetTokenSymbol`, :82-85, applied via
  `liftCode`/`unsafeApplyCode` :194-197) → relocation into the datum record
  declined on the CU-006/CU-123 disposition: every consumer of either symbol
  sits in an inexpressible leg, so relocation buys no enforceable check
  (artifact :79-89; `LIMITATIONS.md:66`). I verified both named precedents are
  real and accepted with exactly this disposition: CU-123 karda
  (`…/CU-123-plinth-template-auction.karda:81-88`, w2-r1 ACCEPT) and CU-006
  karda (`…/CU-006-cardano-foundation-template-auction-scal.karda:85-89`,
  w2-r1 ACCEPT).
- Untyped wrapper `faucetUntypedValidator` (:178-192): the `SpendingScript
  _TxOutRef (Just (Datum datum))` narrowing with its `"No datum found"` error
  (:184-186, quoted verbatim at artifact :30-31) and the redeemer unwrap
  (:188-190) are mapped onto the combinator's raw-ABI + required-Just decode
  (artifact :27-37); `makeLift`/`makeIsDataSchemaIndexed` (:89-112) and
  `unsafeApplyCode` instantiation (:194-197) likewise (artifact :20-21, :31-34;
  `LIMITATIONS.md:69`).
- **No invented condition:** the source states no signature and no
  validity-range condition anywhere in :118-175 (authorization is access-token
  possession) — so no KRD-16 helper pin arises and no surrogate `require` guard
  is fabricated (artifact :39-43, :91-95; `LIMITATIONS.md:70`). This is the
  KRD-10 discipline (no surrogate conditions) applied correctly.
- **"Unlike CU-164 there is no directly expressible leg to keep" (artifact
  :43-44)** — verified: CU-164 karda carries an expressible
  `require["unauthorized";(datum`beneficiary) in tx`signatories];` leg
  (`…/CU-164-plinth-plutarch-comparison-vesting-spend.karda:109`); CU-124's
  source has no signatory/time leg, and every value/output leg is
  inexpressible, so the empty-guard fail-closed body is the faithful maximum.
- **Posture** KRD-17(b) fail-closed `0b` with the net acceptance relation
  stated in the required form — "strictly stronger — this artifact rejects
  every transaction; it accepts nothing the source accepts and nothing it
  rejects" (artifact :95-98; `LIMITATIONS.md:65`). Accepting anything would
  authorize an unverified faucet drain (legs 3 and 5 are the contract's whole
  point). This is the same posture as the accepted CU-207 sibling (faucet,
  all legs inexpressible), reviewed ACCEPT at w1-r1.

## 5. Class 3 — Idiomaticity (quality): **PASS**

- Single locked layer, modelled on the fixture's five-part shape (comment
  header / `imports:` / policy lambda / combinator / export) — KRD-01, KRD-03.
- Provenance block as slash comments, one `/` per line, all A1 fields present
  (KRD-02) — see §6.
- Naming per KRD-11: `faucetLogic`, `compiledValidator` (lowerCamelCase,
  matching the fixture's `claimLogic` and CU-207's `faucetLogic`).
- Boolean atom `0b` (KRD-12); no guard-surrogate threshold (KRD-10); no
  dossier/retired algebra (KRD-13); datum via imported module, not inline
  declaration (KRD-14).
- Consistency with accepted campaign precedent: the executable skeleton, the
  header/grand-prose structure, the FaucetDatumV1 paragraph and the
  params-disposition wording all follow the accepted CU-207 / CU-006 / CU-123
  karda artifacts. No deviation from accepted precedent without recorded
  justification — the one deliberate difference from CU-207 (explicitly
  declining to represent the two symbol *constants*, vs CU-207's empty-byte-array
  constants also unrepresented) is recorded, not silent (artifact :79-89).

## 6. Class 5 — License / provenance (blocking): **PASS**

Artifact header :1-12 carries every A1 field, all independently verified:

- `unit-id: CU-124-plinth-faucet-validator` ✓ (matches the ask and
  `SOURCE.md:3`)
- `corpus-row: CC-0124` ✓ (ask)
- `source-repo: lley154/cardano-plinth-examples`, `source-commit:
  3ee4607dc51b…`, `source-path: src/FaucetValidator.hs` ✓ — the file at that
  repo/pin/path hashes to the pinned digest (§1)
- `source-sha256: 1155e33a…` ✓ — recomputed, matches
- `license: Apache-2.0` ✓ (ask, corpus row) — permissive; no GPL/AGPL hygiene
  issue under A8, no user decision required
- `purpose: spending` ✓ (§3 A9)
- `base-commit: 2c2700dcc…` ✓ (ask); `date: 2026-09-27` ✓ (ask's pinned date)
- `lane: w3-cu-0124-karda` ✓ — unit-based lane id per KRD-19(2), matching the
  accepted conventions (`w1-cu-0207-karda`, `w2-cu-006-karda`, `w2-cu-123-karda`)
- `reviewer: queued (a senior review is pending; you never self-accept)` ✓ —
  correct for a round-1 artifact per the ask's rule (queued-plus-reviewer-id is
  only for artifacts already through an earlier round; CU-124 karda has no
  earlier dossier — I confirmed `reviews/w3-r1/CU-124-plinth-faucet-validator-karda/`
  did not exist before this review). KRD-19(1): lanes never self-fill.

`SOURCE.md` provenance fields match the artifact header and my own hashes;
`SOURCE.md:14-15`'s "120/120 provenance_ok" is a controller-level claim I could
not test per-unit and did not credit — this unit's provenance stands on my own
re-derivation above.

## 7. Class 4 — Honesty (blocking): **PASS**

Every testable claim in the companions was audited; none is overstated, none is
fabricated:

- `VERIFICATION.md:30-35` (karda gate) — reproduced byte for byte (§2). ✔
- `LIMITATIONS.md:59-64` (six leg entries) — each verified against source and
  KRD-15 (§4). ✔
- `LIMITATIONS.md:62` "both traceError messages preserved verbatim in
  comments" — verified: "faucet input missing" and "expected exactly one
  faucet output" appear verbatim at artifact :61-63. ✔
- `LIMITATIONS.md:65` net acceptance relation — true and stated in the
  KRD-17-mandated form. ✔
- `LIMITATIONS.md:66-68` (params/redeemer dispositions, datum-field-spelling
  gap) — verified against KRD-19(3)/KRD-15(4)/KRD-12 and the accepted
  CU-006/CU-123/CU-207 precedents (§4). ✔
- `LIMITATIONS.md:69-70` (plumbing replacement; no signature/validity
  condition, so no KRD-16 pin and no require guard) — verified against the
  source (§4). ✔
- `LIMITATIONS.md:72` lane uncertainties — honest: FaucetDatumV1 resolution
  defers to the controller-installed module set (the fixture's own state, §3);
  the syntax route was not run by the lane (the controller's gate ran it —
  `VERIFICATION.md:32-35` — and I reproduced it). ✔
- Artifact :100-109 "the same shape the accepted CU-207 artifact records for
  its FaucetDatumV1" — verified by reading CU-207 karda :45-48. ✔
- Artifact :43-44 "unlike CU-164 there is no directly expressible leg" —
  verified against CU-164 karda :109 (§4). ✔

**Advisory A-1 (non-blocking, controller-owned documentation parity):** the
karda section of `LIMITATIONS.md` does not separately itemize the five
`traceIfFalse` failure labels (:171-175) as a dropped reject-channel item,
whereas the pascard section does (`LIMITATIONS.md:34`) and the cardalog section
does for its diagnostics (`:84`). The substance is nonetheless fully covered:
each leg entry records the leg untranslated, and the artifact header preserves
all five labels verbatim (§4 table). Same recording granularity as the
accepted CU-207 karda. No revise round warranted; noted for cross-language
parity only.

## 8. Checks run (all by me, this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact, corpus source, locked fixture, Phase 8
   authority, `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md` (§1).
2. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-124-plinth-faucet-validator/CU-124-plinth-faucet-validator.karda`
   → `karda syntax line 1, column 1-line 1, column 1: unexpected character`,
   exit 1 (§2).
3. `find src/karda -type f -newer _build/install/default/bin/karda` → empty;
   `git log --oneline 2c2700dcc…..HEAD -- src/karda` → empty;
   `git log -1 -- src/karda` → `2a52e488c` 2026-09-13 (§2, route currency).
4. Executable-line isolation `grep -vn "^\s*/"` → exactly 9 lines (§3).
5. Negative sweeps: `%`; pre-lock/retired/dossier vocabulary; mint-route forms
   (`MintsExactlyOne`/`AuthoritySpent`/pragma/`Context.Tx`); cross-language
   tokens; `LC_ALL=C grep -n '[^ -~]'` (ASCII); `/`-in-code-lines count → 0;
   `grep -n "%"`, all as listed in §3.
6. Module-existence finds for `*DatumV1*` / `PlutusV3*` (§3).
7. Full reads: corpus source (197 lines), artifact (137 lines), `SOURCE.md`,
   `LIMITATIONS.md`, `VERIFICATION.md`, rubric, `sections/karda.md`, locked
   fixture, CU-207 / CU-164 / CU-123 / CU-006 karda artifacts (precedent),
   CU-207 w1-r1 review; verdict greps on the CU-006 / CU-123 w2-r1 reviews.
8. `wc -lc` and trailing-byte check on the artifact (§1).

## 9. What I did NOT check

- The four sibling-language artifacts of CU-124 (cabol/pascard/adabasic/
  cardalog) and their `VERIFICATION.md` gate lines — out of scope for this
  per-artifact review; only the karda gate was reproduced.
- `SOURCE.md:14-15`'s controller-level "120/120 provenance_ok" census claim —
  not testable per-unit here; not credited (this unit's provenance was
  re-derived independently instead).
- Locked-surface *acceptance* of the artifact: no locked-surface checker
  exists at the base commit (the route speaks pre-lock and stops at line 1
  column 1), so body legality rests entirely on my form-by-form inspection
  (§3), not on route output. Re-verification belongs to the wave integration
  gate, per A6.
- No build was run (`dune`/`make` forbidden by the ask); binary currency was
  established via `find -newer` and git history instead.
- The corpus source's off-chain siblings and the W3-selection (T-19) document
  cited by `SOURCE.md:14` — not needed for this verdict.
- The Haskell typechecker's view of the source (no GHC run); source semantics
  were read directly.

## 10. Verdict

**ACCEPT — `accepted-pending-route` (A6), a6_confirmed: true.** Zero blocking
findings across fidelity, surface legality, idiomaticity, honesty,
license/provenance, and parse evidence. One non-blocking advisory (A-1,
documentation parity, controller-owned). The artifact may be recorded accepted
in the W3 round-1 ledger; route re-verification occurs at the wave integration
gate.
