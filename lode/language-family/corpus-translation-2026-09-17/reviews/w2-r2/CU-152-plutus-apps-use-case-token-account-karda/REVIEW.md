# Senior re-review — CU-152-plutus-apps-use-case-token-account × karda (W2 round 2, final)

**VERDICT: ACCEPT** — coverage **accepted-pending-route** (rubric §5 / plan A6).
The round-1 REVISE carried exactly one blocking finding (F-1, class 5: header
mis-cited the AssetClass definition line) plus one non-blocking tidy
(LIMITATIONS rule-id). Both corrections are applied exactly as prescribed and
verified against the pinned plutus tree; nothing else in the artifact changed.
All six rubric classes pass on the revised bytes. **a6_confirmed: true** —
every locked-surface form is authority-sanctioned and the base-route parse
failure was reproduced byte-identically by this reviewer (artifact and locked
fixture alike).

- Unit: `CU-152-plutus-apps-use-case-token-account` (corpus row CC-0152,
  category Token account / custody, license Apache-2.0)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.karda`
  (sha256 `0f1f07cafb08cd9ed99c5efce36d3efa0a395d1628ef19f70d910b89b45635c8` —
  verified, matches the ask's recorded digest)
- Round-1 dossier: `lode/language-family/corpus-translation-2026-09-17/reviews/w2-r1/CU-152-plutus-apps-use-case-token-account-karda/REVIEW.md`
  (VERDICT: REVISE; its SHA256SUMS pin the as-then-reviewed artifact
  `e2cefe7412b4a3e2b58384f5ab0777c5a28bc45a7644f59dbe679e260cbf8303`)
- Reviewer: model `moonshot-kimi/k3` (Kimi K3, moonshot-kimi provider), fresh
  context, reasoning max — review provider per the user's 2026-09-24 third
  substitution (CLAUDE.md); reviewer never the author; translator self-report
  never consulted (bias control, plan §9).
- Review date: 2026-09-26; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 RE-REVIEW round 2 (campaign
  plan L-5, revise round 1 of ≤2 — final round for this artifact).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (six classes).

## Round-1 finding verification (diff against the pinned round-1 bytes)

Diff command: `git diff c7aa7641c HEAD --
examples/.../CU-152-plutus-apps-use-case-token-account.karda
examples/.../LIMITATIONS.md` (c7aa7641c is the round-1 review-integration
commit; read-only, no branch switch).

### F-1 (class 5, blocking) — header mis-cites the AssetClass definition line — CORRECTED, applied exactly

Round-1 prescription: repoint the citation supporting "itself a
(CurrencySymbol, TokenName) pair" from `V1/Value.hs:410-411` to
`V1/Value.hs:207`; optionally move `:410-411` to the `assetClassValue` helper
clause where it belongs.

The revised artifact does both, exactly:

- Header lines 23-26 (`.../CU-152-plutus-apps-use-case-token-account.karda`):
  the `accountToken (:123-125): assetClassValue currency 1` clause now carries
  `plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs:410-411` — verified true:
  `sed -n '410,411p'` of the pinned tree prints `assetClassValue :: AssetClass
  -> Integer -> Value` / `assetClassValue (AssetClass (c, t)) = singleton c t`.
- Header lines 27-30: the "Account is a newtype over AssetClass (accountOwner
  :: AssetClass, :69), itself a (CurrencySymbol, TokenName) pair" clause now
  cites `V1/Value.hs:207` — verified true: `grep -n "newtype AssetClass"` →
  `207:newtype AssetClass = AssetClass {unAssetClass :: (CurrencySymbol,
  TokenName)}` (both against
  `.../repositories/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs`,
  read-only).

The diff shows the header clause was rewrapped only to carry the two citations;
no sentence was weakened, dropped, or added.

### Non-blocking tidy — LIMITATIONS karda bullet 1 rule-id — CORRECTED

`KRD-15(5)/(6)` → `KRD-15(5)` (LIMITATIONS.md:46), exactly the round-1
suggestion. The rest of the karda section (bullets 2-8, lane uncertainties)
is unchanged; the recorded gap substance is untouched.

### Nothing else changed

The diff touches only the header comment block (artifact lines 23-30) and the
one LIMITATIONS line. All code lines — `imports:`PlutusV3`AccountDatumV1;`
(artifact:101), `tokenAccountLogic:{[tx;datum] … 0b };` (:107-113),
`compiledValidator:PlutusV3.spendingValidator[AccountDatumV1.AccountDatum;
tokenAccountLogic];` (:117-120),
`PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (:123) — are
byte-identical to the round-1-reviewed artifact. SOURCE.md is unchanged
(sha256 `e9b8ce10292eab0fb8c0e76ec9b3aca7c144206d697970fa7fc47eb06526af9f`
matches the round-1 pin). VERIFICATION.md was regenerated 2026-09-26
(recorded) with the karda entry byte-identical in substance to my reproduction
(below).

## Class-by-class re-score on the revised bytes

### 1. Fidelity (blocking) — PASS

Unchanged from round 1 (whose class-1 audit I re-grounded by reading the full
revised artifact): the fail-closed `0b` policy with the KRD-17(b) justification
and strictly-stronger net-acceptance sentence (artifact:60-66, :107-113), the
KRD-19(3) parameter relocation into `AccountDatumV1.AccountDatum` with the
instance/trust-model disclosure (:68-87), the recorded inexpressibility of
`valueSpent`/`Value.geq` (:52-59), the datum-shape deviation and deployment
records (:81-87), and the minting-delegation record (:89-99) are all present
and untouched. The citation correction strengthens the fidelity record; it
does not alter any policy-bearing claim.

### 2. Surface legality (blocking) — PASS

No code line changed in the revise (diff evidence above). The four forms
remain the fixture/authority-sanctioned set audited in round 1 class 2:
fixture-form `imports:` (fixture:2, KRD-03(1)/KRD-14), named pure lambda with
Boolean atom `0b` (KRD-03(2), KRD-12), `spendingValidator` combinator
(fixture:10-13 form), name-blind `exportValidator` (fixture:16, KRD-05).
Slash comments only, no pre-lock leakage (KRD-01), lowerCamelCase (KRD-11).

### 3. Idiomaticity (quality) — PASS

Layout still mirrors the locked fixture part-for-part; the header rewrap keeps
the provenance block's register and line width. No style rule violated.

### 4. Honesty (blocking) — PASS

The single wrong datum in the round-1 traceability record (F-1) is now right
and re-verified by me against the pinned tree (both coordinates, both
directions). LIMITATIONS' rule-id is now precise. SOURCE.md's claims
re-verified: source sha256
`36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2` recomputed
against the corpus pin and matching; license Apache-2.0; pins as recorded.
VERIFICATION.md (regenerated 2026-09-26) karda entry matches my own
reproduction byte-identically — no fake verification data.

### 5. License/provenance (blocking) — PASS

A1 header block complete and correct (unit-id, corpus-row, repo, commit, path,
sha256, license, purpose, base-commit, date, lane `w2-cu-0152-karda`,
`reviewer: queued`). Sole round-1 defect (F-1) resolved exactly.

### 6. Parse evidence (blocking) — PASS; A6 confirmed

Reproduced by this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

- `_build/install/default/bin/karda check
  examples/corpus-idiomatic/cardano-2026-08-29/CU-152-plutus-apps-use-case-token-account/CU-152-plutus-apps-use-case-token-account.karda`
  → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected
  character` (matches VERIFICATION.md:32-35 and the ask's recorded mechanical
  state `parse-rejected-route-prelock`).
- Baseline: `_build/install/default/bin/karda check
  test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical
  diagnostic — the pre-lock route rejects the locked fixture itself.

Every form the artifact uses is authority-sanctioned (class 2) and the failure
is reproduced + logged → **a6_confirmed: true**; the rejection is
route-baseline evidence, not an artifact defect. Coverage:
**accepted-pending-route**.

## Checks run (all executed by this reviewer in this session)

1. `shasum -a 256 <artifact>.karda SOURCE.md LIMITATIONS.md VERIFICATION.md` →
   artifact `0f1f07cafb08cd9ed99c5efce36d3efa0a395d1628ef19f70d910b89b45635c8`
   (matches the ask); SOURCE.md
   `e9b8ce10292eab0fb8c0e76ec9b3aca7c144206d697970fa7fc47eb06526af9f`
   (unchanged from the round-1 pin); LIMITATIONS.md
   `622dab0f3736c173b386e797a6d277eb85d7d42250d967ce1cfecd4b22e60a17` and
   VERIFICATION.md
   `540eef51a7a9548b674907dd776bc15546a1d2fb1ce47c053865fa62f7c2f026`
   (revised/regenerated, as expected).
2. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic
   `karda syntax line 1, column 1-line 1, column 1: unexpected character`
   (reproduces VERIFICATION.md:32-35 and the ask byte-identically).
3. `_build/install/default/bin/karda check
   test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical
   diagnostic (route baseline).
4. `git diff c7aa7641c HEAD -- <artifact>.karda LIMITATIONS.md` → the only
   changes are the F-1 header repoint (lines 23-30) and the LIMITATIONS
   `KRD-15(5)/(6)` → `KRD-15(5)` tidy; all code lines byte-identical
   (read-only; no branch switch, no add/commit).
5. Pinned plutus lookups (grep/sed, read-only, corpus pin
   `.../IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Value.hs`):
   `newtype AssetClass` at :207 (corrected citation true); `assetClassValue`
   at :410-411 (moved citation true in its new position).
6. `shasum -a 256 <corpus
   repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs>`
   → `36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2`
   (matches SOURCE.md:9 and artifact header:6).
7. Full reads: round-1 REVIEW.md + SHA256SUMS; revised artifact (123 lines);
   revised LIMITATIONS.md; SOURCE.md; regenerated VERIFICATION.md.

## What I did NOT check

- The full re-verification of every round-1 line citation (~20 against
  TokenAccount.hs and the pinned plutus tree) — round 1 verified them all
  exact except F-1; the revise diff touched none of those lines, so the
  round-1 evidence stands. I re-verified the two citations the revise touched
  plus the source digest (checks 4-6).
- The `AccountDatumV1` module text — deferred to the controller's module
  resolution per the recorded convention (round-1 dossier, same note).
- The other four languages' artifacts of this unit (sibling lanes).
- The translator's self-report — not in the repo; never requested (plan §9).
- No builds run (`dune build`/`make` prohibited by the ask; the installed
  `_build/install/default/bin/karda` was used directly). No writes outside
  this dossier directory; no ledger files touched; corpus read-only, no
  corpus code executed.
