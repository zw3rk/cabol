# VERDICT: ACCEPT — CU-205-donation × adabasic (W2 review round 1; record as accepted-pending-route, a6_confirmed = true)

- reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md)
- review date (ask-pinned reviewer identity): 2026-09-22; campaign W2 review round 1 (plan T-21)
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — exists in this repo (`git log -1 --format='%H %s' 2c2700dcc…` → `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f review(stage0): accept finite R4 exit correction`)
- repo HEAD at review: `908fdbacc72c54f25a4438a6d71754546eabaf98` ("corpus-idiomatic: W2 authoring (T-19/T-12) — 120 artifacts across 24 units…"), branch `integration/corpus-idiomatic-translation-20260917`
- mandate: senior review of one W2 artifact against `REVIEW-RUBRIC.md` (six classes), round 1 — no prior round for CU-205: `ls` of `reviews/pilot-r1`, `reviews/pilot-r2`, `reviews/w1-r1`, `reviews/w1-r2` grep `cu-205|donation` → no match; `reviews/w2-r1/` held no CU-205 dossier before this one
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory (created with `mkdir -p`). No campaign ledger (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) was read, written or staged — the ask's no-touch law; no `src/`, `test/`, `Makefile`, `examples/`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md` or locked-surface-migration file was modified; the artifact and its unit directory were not modified. Git used read-only (`log`, `rev-parse`). No `dune build`/`make` was run. No corpus code was executed (corpus files read and hashed only).
- bias control honored: the translator's self-report was not requested, sought or reconstructed. `SOURCE.md` and `LIMITATIONS.md` were treated as controller-assembled claims to audit against the artifact, the corpus source and the authorities — none of their statements is credited as proof below; each was independently re-verified or marked unverifiable.

## 0. Verdict in one paragraph

The artifact is a locked-surface, fail-closed rendering of the Helios spending validator
`spending vesting` (donation split; corpus source sha256 `51c0f129…` verified by my own
`shasum -a 256` run against the pinned snapshot path). Every policy-bearing element of the
source is either translated (purpose spending; Spend/Refund redeemer dispatch with explicit
totality; the admin-signature leg, with the baked admin hash relocated to the datum per the
sanctioned ABA-24(3) pattern) or recorded in the adabasic `LIMITATIONS.md` section with line
citations I verified one by one against the source bytes (§2). Every form in the file is
fixture/authority-sanctioned (§3): the twelve-key lowercase header exactly matches the
work-order template §7 mandate, and the body uses only `CONTRACT`/`TARGET PlutusV3`/`USES`/
`VALIDATOR`/`SPENDING CONTEXT Ctx`/`DIM … AS … = Ctx.Datum`/apostrophe comments/`SELECT CASE
REDEEMER … CASE … CASE ELSE … END SELECT`/`REQUIRE <datum field> IN Ctx.Signers`/`REJECT "…"`/
`END VALIDATOR`/`END CONTRACT` — the fixture plus LD-A4's supplemental `SELECT CASE`/`REJECT`
forms, nothing else. The inexpressible payout legs and split arithmetic are recorded gaps, and
each arm fails closed after recording the expressible signature leg — net acceptance ∅,
strictly stronger than the source, exactly as stated in the header and LIMITATIONS (ABA-22
rung (b)). All honesty-auditable claims checked out, including the source-typo field spelling
`adaUsdPrce` (donation.hl:6), the unread datum fields (the source policy reads only
`datum.orderAmount`), and the dead `version = 2` constant (§5). The header carries every A1
field; `reviewer: queued` is correct for round 1 (§6). I reproduced the mechanical gate myself
— `_build/install/default/bin/adabasic parse <artifact>` → exit 1,
`…abas:60:1: [ABAS-E2101] TARGET requires a dotted target name` — byte-identical to the logged
diagnostic, and the locked fixture itself draws the same diagnostic at `2:1` under the same
binary (§7): the rejection is pre-lock route drift against the locked TARGET spelling, i.e.
A6 evidence, not a defect. **a6_confirmed = true**; the verdict is ACCEPT, to be recorded as
accepted-pending-route. Four non-blocking observations (§9) are controller reconciliation or
optional-documentation items; none weakens a class and none demands an artifact change.

## 1. Materials and identity checks

| Item | Value | Check |
|---|---|---|
| Artifact | `examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.abas` (98 lines, trailing newline, no tabs — my `wc -l`, `tail -c 1 | xxd` → `0a`, `grep -n "$(printf '\t')"` → no match) | read in full |
| Artifact sha256 | `78b1972030e4e0100853927480c2e267a21b6ffae823b2d22c1835cc9adfbb1c` | my `shasum -a 256` == ask-stated pin |
| Corpus source | `…/lley154/helios-examples/186166e1a8df/donation/contracts/donation.hl` (76 lines + trailing blank) | read in full, never executed |
| Source sha256 | `51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c` | my `shasum -a 256` == ask-stated pin == artifact header `:6` == `SOURCE.md:9` |
| Locked fixture | `test/family/locked_fc01/family_vesting_claim.abas` | sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9` (my run) == style-guide pin (`sections/adabasic.md:9`) |
| Corpus row | CC-0205 | `catalogue/tables/contract_catalogue.jsonl:205`: Donation, "Donation / crowdfunding", Script purpose "Spending", URL `https://github.com/lley154/helios-examples` — matches ask/SOURCE.md |
| Upstream license | `…/186166e1a8df/LICENSE` | first lines: "MIT License / Copyright (c) 2023 Context Solutions Inc." — matches row/header/SOURCE.md `MIT` (A8: no GPL/AGPL) |

Source shape (my reading of `donation.hl`): `spending vesting` (`:1`); `struct Datum {
orderAmount: Int, orderId: ByteArray, adaUsdPrce: ByteArray }` (`:3-7`); `enum Redeemer {
Spend, Refund }` (`:9-12`); four baked key-hash constants MERCHANT/DONOR/REFUND/ADMIN
(`:15-28`); `SPLIT = 90` (`:31`), `minAda = 1000000` (`:34`), `version = 2` (`:37`);
`getDonationAmt` (`:39-47`) computing `(orderAmt * (100 - SPLIT)) / 100` floored at `minAda`;
`main` (`:49-76`) switching on the redeemer: Spend (`:54-66`) requires
`tx.is_signed_by(adminPkh)` ∧ head output to merchant == `Value::lovelace(orderAmt -
donationAmt)` ∧ head output to donor == `Value::lovelace(donationAmt)`; Refund (`:67-74`)
requires the same admin signature ∧ head output to the refund key == `Value::lovelace(orderAmt)`.
Five `.trace("DN1:"…"DN5:")` wrappers (`:63-65,72-73`) annotate the booleans.

## 2. Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source is traceable in the artifact or recorded in the
adabasic LIMITATIONS section; I verified each cited line number against the source bytes myself:

| Source element | Where traceable | Verified |
|---|---|---|
| `spending vesting` purpose (`.hl:1`) | `SPENDING CONTEXT Ctx` (artifact `:64`); header `:8` `purpose: spending`; SOURCE.md adabasic "preserved, not swapped" | ✓ (A9); script *name* `vesting` unused — validator named `Donation`, disclosed (LIMITATIONS uncertainty 3; LD-A3: the name has no ABI effect) |
| `struct Datum` 3 fields (`.hl:3-7`) | schema note (artifact `:44-57`): `OrderAmount Int, OrderId ByteArray, AdaUsdPrce ByteArray` + relocated `AdminPkh PaymentKeyHash` | ✓; source typo `adaUsdPrce` preserved as `AdaUsdPrce` (`.hl:6`, my read) |
| `enum Redeemer {Spend, Refund}` (`.hl:9-12`) | `SELECT CASE REDEEMER` / `CASE Spend` (`:70`) / `CASE Refund` (`:83`) / `CASE ELSE` (`:92`, comment cites `.hl:9-12`) | ✓ explicit totality per LD-A4/ABA-12 |
| ADMIN_PKH + `is_signed_by(adminPkh)` (`.hl:27-28,63,72`) | `AdminPkh` datum-relocated (schema note `:50-53`); `REQUIRE DonationState.AdminPkh IN Ctx.Signers` (`:72` Spend, `:85` Refund); comments cite `.hl:63`/`.hl:72` | ✓ the one expressible leg, kept in both arms in source order; trust-model change recorded (LIMITATIONS bullet 4; ABA-24(3)/CU-029 pattern) |
| MERCHANT/DONOR/REFUND PKH consts (`.hl:15-24`) | Not carried; recorded (LIMITATIONS bullet 3; header `:54-57`: they appear only in inexpressible payout legs) | ✓ hashes at `.hl:15,19,23` confirmed baked-only |
| `SPLIT = 90` (`.hl:31`), `minAda = 1000000` (`.hl:34`) | Recorded in header `:17-18`, artifact comment `:78-79`, LIMITATIONS bullet 2 — no sanctioned spelling (ABA-16/FAM-2 open decision) | ✓ values accurate |
| `getDonationAmt` (`.hl:39-47`) | Untranslated, recorded (LIMITATIONS bullet 2); owed formula stated verbatim in artifact comment `:77-81` as `max(orderAmount * (100 - SPLIT) / 100, minAda)` | ✓ matches `.hl:40,42-46` (`if donationAmt < minAda then minAda else donationAmt`) |
| Spend payout legs (`.hl:55-65`, DN2/DN3 at `:64-65`) | Owed-policy comment `:73-81` + fail-closed `REJECT "payment split cannot be verified"` (`:82`); LIMITATIONS bullet 1 | ✓ `merchantAmt = orderAmt - donationAmt` (`.hl:57`), `outputs_sent_to` at `:60-61` |
| Refund leg (`.hl:68-73`, DN5 at `:73`) | Owed-policy comment `:86-90` + fail-closed `REJECT "refund cannot be verified"` (`:91`); LIMITATIONS bullet 1 | ✓ `returnAmtVal = Value::lovelace(orderAmt)` (`.hl:69`) |
| `.trace("DN1"…"DN5")` (`.hl:63-65,72-73`) | Dropped as non-policy instrumentation; recorded (LIMITATIONS bullet 6, CU-204 precedent) | ✓ Helios `.trace` returns its wrapped Bool unchanged |
| `version = 2` (`.hl:37`) | Dropped as dead metadata; recorded (LIMITATIONS bullet 7) | ✓ `version` is never referenced in `.hl:39-76` (my full read) |
| head-of-list + whole-`Value` equality semantics (`.hl:60-61,64-65,70,73`) | Subsumed in the dropped legs — LIMITATIONS bullet 1 cites the full `tx.outputs_sent_to(pkh).head.value == Value::lovelace(n)` shape | ✓ no rendering depends on them (fail-closed) |

Purpose handling (A9): single-purpose spending source; `SPENDING CONTEXT` preserves it; no swap.

Posture (ABA-22): the payout legs and split arithmetic have no locked-surface sanction
(ABA-08/ABA-20), and accepting on the signature leg alone "would release the order value
without its payout legs" (artifact `:36-42`) — the rung-(b) fail-closed condition verbatim.
The required net acceptance relation sentence is present and true of the bytes: header
`:38-40` and LIMITATIONS bullet 1 both state the artifact accepts nothing at all, strictly
stronger than the source; my read confirms every path rejects (datum decode failure rejects
at the `DIM` per LD-A3; each `CASE` ends in `REJECT`; `CASE ELSE` rejects). The per-arm
`REQUIRE`-before-`REJECT` records the expressible leg in source order (`.hl:63` before
`:64-65`; `.hl:72` before `:73`) — same ∅ acceptance as CU-017's pure REJECT ladder; see O-3.

No silent simplification found. **Class 1: PASS.**

## 3. Class 2 — Surface legality (blocking): PASS (A3 judged by sanction, not by route)

Form-by-form against the three authorities (locked fixture; Phase 8 HTML LD-A3/LD-A4/FAM-1/FAM-2,
extracted this session; `sections/adabasic.md` ABA rules v1.1):

| Artifact form (line) | Sanction |
|---|---|
| `' …` apostrophe comments: 12-key header block (`:1-12`), provenance/schema prose (`:14-57`), in-body rationale comments (`:65-66,71,73-81,84,86-90,93-94`) | LD-A3 (extracted from Phase 8 HTML: AdaBasic comments start with apostrophe or REM; CABOL `*>` rejected); ABA-02/ABA-18; fixture `:9` |
| Header keys/order `unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer` — consecutive `:1-12`, no extras, none omitted | `WORK-ORDER-TEMPLATE.md` §7 "exact keys, exact order" (my read of §7, including "The lane always writes the literal `reviewer: queued`"); identical convention in W1/W2 siblings (CU-001, CU-005, CU-006 `.abas:1-12`, my reads) |
| `CONTRACT FamilyHeliosDonation` (`:59`) / `END CONTRACT` (`:98`) | ABA-01 fixed skeleton; ABA-17 `Family<Unit><Phrase>` PascalCase (cf. fixture `FamilyVestingClaim`; accepted siblings `FamilyAuction`) |
| `TARGET PlutusV3` (`:60`) | ABA-03 locked spelling, fixture `:2`, LD-A3 checked-meaning table (extracted). NOT the pre-lock `TARGET Cardano.PlutusV3` (FC00 `port.abas:2`, style-guide DON'T). The route's `[ABAS-E2101] TARGET requires a dotted target name` at `:60:1` is the pre-lock route rejecting the *locked* spelling — the locked fixture itself draws the same diagnostic at `2:1` under the same binary (my run, §7); HARNESS.md surface-baseline caveat: "all five routes reject the locked FC01 fixtures" |
| `USES DonationDatumV1` (`:61`) | Fixture `:3` one-module-per-line form (ABA-03, LD-A3). It is a disclosed campaign datum-module stand-in (schema note `:44-46`: "no schema products resolve at this base"; LIMITATIONS bullet 8, CU-204 pattern). My `grep -rn DonationDatumV1 src/ test/` → no hits, so the stand-in claim is accurate; the fixture's own `VestingDatumV1` likewise appears only in fixture sources, not as an installed module. The parse stops at `:60:1` before module resolution — moot at this base |
| `VALIDATOR Donation` (`:63`) + `SPENDING CONTEXT Ctx` (`:64`) | ABA-04, fixture `:5-6`, LD-A3 (purpose fixed by the CONTEXT line; the name has no ABI effect — validator named `Donation` vs source script `vesting` is disclosed, LIMITATIONS uncertainty 3). No pre-lock `WITH`/`CONTEXT … AS` boundary anywhere |
| `DIM DonationState AS DonationDatum = Ctx.Datum` (`:67`) | Fixture `:7`, ABA-07, LD-A3 typed-local form; decode-once idiom with the malformed-datum comment (`:65-66`) matching LD-A3's "Nothing, a malformed datum, an unresolved type … rejects at the DIM" |
| `SELECT CASE REDEEMER` (`:69`) … `CASE Spend`/`CASE Refund`/`CASE ELSE` … `END SELECT` (`:96`) | LD-A4 supplemental example (extracted verbatim: `SELECT CASE REDEEMER / CASE Claim / ACCEPT / CASE Refund / REJECT "refund is unavailable" / CASE ELSE / REJECT "unsupported redeemer" / END SELECT`); ABA-12 DO |
| `REQUIRE DonationState.AdminPkh IN Ctx.Signers` (`:72,85`) | Fixture `:10` idiom; ABA-09 (field access via the decoded local), ABA-15 (`IN` typed membership; LD-A3 extracted: `Ctx.Signers` is `LIST OF PaymentKeyHash`, `IN` is the ordinary membership operator); datum-relocated identity per FAM-2 (FC01 embeds no identity literal) + ABA-24(3) |
| `REJECT "payment split cannot be verified"` (`:82`), `REJECT "refund cannot be verified"` (`:91`), `REJECT "unsupported redeemer"` (`:95`) | ABA-06 quoted-message form; LD-A4 supplemental `REJECT "refund is unavailable"`; FC05 `port.abas:25` `REJECT "unknown vault action"` attestation (my grep); the `CASE ELSE` message is LD-A4's own wording |
| `END VALIDATOR` (`:97`); every path terminates; no fall-off | ABA-05; LD-A4 (extracted): "The compiler never manufactures a branch" |
| Absent: arithmetic, `CONST`/key literals, `FUNCTION`, loops, value/payment predicates, boolean `AND`/`OR`, in-file `TYPE`/`ENUM`, `MATCH`/`WHEN`, `WITH`, `TRANSACTION_*` builtins, `_` continuations, invented `Ctx.Tx.*` fields | Every ABA-20 gap row stays unwritten — gaps recorded in LIMITATIONS instead, exactly as ABA-20/ABA-13 require; FAM-2 leaves the constant spelling an open decision, so the lane correctly picked none |

Cross-language leakage (A3/A7): none — no CABOL `*>`, no Pascal `{…}`, no Prolog `%`, no C
`//`, no pseudo-imports, no embedded UPLC, no fabricated key hashes. Single-surface discipline
(ABA-19): the file opens locked (`TARGET PlutusV3`) and contains no pre-lock form anywhere.
Layout (ABA-18): four-space indent per level, one statement per line, no tabs (my grep),
trailing newline. **Class 2: PASS.**

## 4. Class 3 — Idiomaticity (quality): PASS, no rewrite findings

The artifact reads like the fixture extended by LD-A4's supplemental control flow, in the
accepted reject-all register of CU-017 (which I read: `.abas` CASE ladder with per-arm
rationale comments and `REJECT "… cannot be verified"` / `"unsupported redeemer"` messages).
Naming per ABA-17 (`FamilyHeliosDonation`, `Donation`, `Ctx`, `DonationState`, `AdminPkh`,
uppercase keywords); one `REQUIRE` per condition with rationale comments in policy order
(ABA-10); prose wraps at fixture-like width; the `CASE ELSE` message reuses LD-A4's own
"unsupported redeemer". FC00–FC07 were consulted for naming/layout idiom only — their pre-lock
conflicting forms (dotted TARGET, `WITH`, `MATCH`, `TRANSACTION_*`) are correctly absent.
ABA-21 is not engaged (no time-fence helper in this source — my full read finds no validity
logic). The one judgment call — keeping the expressible `REQUIRE` before each arm's `REJECT`
rather than CU-017's pure ladder — has an identical acceptance relation and better
traceability; it is within ABA-22(b) ("a tightened REQUIRE, or REJECT") and was flagged by the
lane for reviewer discretion (LIMITATIONS uncertainties 1). No non-idiomatic-but-legal
construct found. **Class 3: PASS (quality, no findings).**

## 5. Class 4 — Honesty (blocking): PASS

I audited every adabasic-section claim I could test (SOURCE.md and LIMITATIONS.md credited as
nothing but claims):

1. LIMITATIONS adabasic bullets 1-8: every rule citation (ABA-08, ABA-16, ABA-20, ABA-24(3),
   FAM-2) and every source line citation (`.hl:60-65,69-73`, `:31-47`, `:15-24`, `:27-28`,
   `:5-6`, `:63-73`, `:37`) re-verified against the authorities and the source bytes — all
   accurate (§2 table). Inexpressibility claims match the ABA-20 sanction table (value/payment
   predicates, functions, constants, arithmetic: all pre-lock-only or open-decision rows) and
   FAM-2 (extracted: "The exact AdaBasic … constant-literal spellings remain open decisions
   outside the locked FC01 fixtures").
2. "the source's own policy never reads [OrderId/AdaUsdPrce]" (bullet 5) — verified: `main`
   reads only `datum.orderAmount` (`.hl:55,68`); `adaUsdPrce` spelling confirmed at `.hl:6`.
3. "Constant version = 2 … is unused by the source's own logic" (bullet 7) — verified by full
   read: `version` appears nowhere in `.hl:39-76`.
4. "Helios trace annotations DN1-DN5 … are debug labels wrapped around the same booleans, not
   policy" (bullet 6) — consistent with the source (`.trace("DNn: ")` wraps each `&&` operand,
   `.hl:63-65,72-73`).
5. Net acceptance relation claim ("the artifact rejects every input, strictly stronger than
   the source") — verified against the artifact bytes (§2 posture). No overstatement anywhere:
   the LIMITATIONS never claims any source acceptance is preserved.
6. Header prose claims (artifact `:14-42`): "donation is (100 - SPLIT)% of the order with
   SPLIT = 90, floored at minAda = 1000000" ✓ (`.hl:40,42-46`); "the Spend arm pays the
   merchant orderAmount minus the donation and the donor the donation itself" ✓ (`.hl:57-65`);
   "the Refund arm returns the full orderAmount" ✓ (`.hl:69-73`); "Every arm requires the
   admin's signature (donation.hl:63,72)" ✓.
7. Lane uncertainty disclosures are honest and scoped: (1) REQUIRE-before-REJECT flagged as a
   discretion point with the correct observation that a pure ladder has the identical
   reject-all relation; (2) datum-relocation scope; (3) validator naming with the correct
   LD-A3 citation; (4) REJECT wording pattern. The process note admits one read-only
   `git status --porcelain` against the lane's no-git rule — a self-reported, harmless
   read-only command; it modifies nothing and is disclosed, not concealed.
8. SOURCE.md adabasic section: artifact path exists (hashed), "Purpose (source): spending …
   preserved, not swapped" ✓, "Provenance verified by lane: yes" — the substance
   (repo/commit/path/sha) independently re-verified by me and correct.
9. VERIFICATION.md gate data is real — I reproduced it byte-identically (§7); no fake
   verification data.

No fabricated evidence, no missing limitation I could identify, no overstated fidelity.
**Class 4: PASS** (nothing REJECT-grade; nothing REVISE-grade).

## 6. Class 5 — License/provenance (blocking): PASS

- Artifact header `:1-12` carries all twelve template-§7 keys in the mandated order,
  consecutive, lowercase house spelling: `unit-id: CU-205-donation` ✓ (unit directory name
  matches), `corpus-row: CC-0205` ✓ (catalogue row exists — Donation, Donation / crowdfunding,
  Script purpose Spending, repo URL matches), `source-repo: lley154/helios-examples` ✓,
  `source-commit: 186166e1a8dff66b1ddc6a064bc28f322e57150d` ✓ (snapshot directory
  `186166e1a8df` holds the file), `source-path: donation/contracts/donation.hl` ✓,
  `source-sha256: 51c0f129…` ✓ (== my own hash), `license: MIT` ✓ (== pinned snapshot
  LICENSE, my read; A8: no GPL/AGPL, no user decision needed), `purpose: spending` ✓
  (== `.hl:1` and the catalogue's Script purpose), `base-commit: 2c2700dcc…` ✓ (== ask pin;
  commit exists in this repo), `date: 2026-09-24`, `lane: w2-cu-0205-adabasic`,
  `reviewer: queued`.
- `reviewer: queued` is correct: this is round 1 — CU-205 appears in no earlier review
  dossier (`ls reviews/pilot-r1 pilot-r2 w1-r1 w1-r2 | grep -i 'cu-205|donation'` → no match;
  `reviews/w2-r1/` had no CU-205 directory before this dossier). The lane wrote the literal
  per template §7 and ABA-24(1); no self-acceptance anywhere in the unit records.
- SOURCE.md carries the same provenance fields plus category/wave and per-language artifact
  paths; all values I could test match reality.
- Observations O-1 (lane-id convention vs ABA-24(2)) and O-2 (date token vs SOURCE.md) are
  controller-owned reconciliation items, not wrong data: both values match the W2 sibling
  convention exactly (CU-006 `.abas:11-12` carries `date: 2026-09-24` /
  `lane: w2-cu-0006-adabasic` with its SOURCE.md at 2026-09-26 — my reads). **Class 5: PASS.**

## 7. Class 6 — Parse evidence (blocking): PASS — reproduced

My run, from `/Users/angerman/Projects/zw3rk/cabol`, exactly the command the ask names:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-205-donation/CU-205-donation.abas:60:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

- Exit 1, mechanical state `parse-rejected-route-prelock`, first diagnostic line byte-identical
  to `VERIFICATION.md` adabasic entry (`:11-14`: command, exit 1, state, same diagnostic string).
- Position sanity: artifact line 60 col 1 is `TARGET PlutusV3` (my read of the file) — the
  diagnostic is located on the locked TARGET spelling.
- Same-binary control run on the locked fixture:
  `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas`
  → exit 1, `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name`.
  The artifact's rejection is identical in class to the normative fixture's own rejection
  (HARNESS.md surface-baseline caveat: "all five routes reject the locked FC01 fixtures … the
  routes still speak the pre-lock surface") — route behavior is evidence, not the legality
  test, per the ask.
- Executable currency: `_build/install/default/bin/adabasic` → symlink (Sep 13 23:07) to
  `_build/default/src/adabasic/adabasic_main.exe` (mtime Sep 14 08:45, my `ls -la`). Newest
  `src/adabasic` commit: `a9e0cadcf` 2026-09-13 14:35 (`git log -3 -- src/adabasic`) — the
  executable postdates every frontend change up to HEAD; not stale. The parse command reported
  nothing missing; no build was run (prohibited).
- VERIFICATION.md also carries the date (2026-09-26, W2 authoring gate) and the surface-baseline
  pin — the A5 record is complete for this cell. (Sibling-language entries exist in the same
  file; outside my mandate — I neither re-ran nor judged them.)

**Class 6: PASS.**

## 8. A6 determination — a6_confirmed = true

Per rubric §5, accepted-pending-route requires (a) every locked-surface form the artifact uses
is sanctioned by the locked fixture / Phase 8 authority / style guide, and (b) the parse
failure is reproduced and logged. (a): the rejection fires on `TARGET PlutusV3` (`:60:1`) —
the locked spelling sanctioned by fixture `:2`, LD-A3 and ABA-03; everything before line 60 is
apostrophe comment + `CONTRACT` (both sanctioned); every remaining form is sanctioned
form-by-form in §3; no unsanctioned construct exists in the file, so none can contribute to a
rejection the pre-lock route would mask. (b): reproduced above — exit 1, byte-identical
diagnostic — and logged in VERIFICATION.md with command/exit/state/date/pin. The artifact was
not weakened toward the pre-lock route (the forbidden anti-pattern) — it keeps the locked
surface throughout. **a6_confirmed = true; recording disposition: accepted-pending-route.**

## 9. Findings (all non-blocking; controller reconciliation / optional documentation — no artifact change demanded)

- **O-1 (lane id vs ABA-24(2)).** Header `:11` `lane: w2-cu-0205-adabasic` is corpus-row-derived;
  ABA-24(2) prescribes unit-based `wave-<unit-slug>-adabasic` "matching coverage.jsonl". The
  value matches the W2 sibling convention exactly (CU-006 `.abas:12`: `lane: w2-cu-0006-adabasic`,
  my read), and template §7 makes the lane id a controller pin (`<LANE-ID>`), so the lane had no
  discretion. I could not check coverage.jsonl (ask's no-touch ledger law). Disposition:
  controller reconciles the W2 lane-id convention wave-wide or amends the rule; not a defect.
- **O-2 (date token).** Header `:10` `date: 2026-09-24` vs SOURCE.md `Translation date:
  2026-09-26` vs VERIFICATION.md gate date 2026-09-26. The same pattern holds in W2 sibling
  CU-006 (header 2026-09-24; SOURCE.md/VERIFICATION.md 2026-09-26 — my greps), so the 09-24
  token is the W2-wide pinned authoring-date convention and 09-26 the controller's
  docs-assembly/gate date. Disposition: controller reconciles the token wave-wide; the field is
  present and convention-consistent, so class 5 stands.
- **O-3 (REQUIRE-before-REJECT per arm).** Each arm keeps the expressible admin-signature
  `REQUIRE` ahead of its unconditional `REJECT`, where CU-017's accepted reject-all ladder is
  pure `REJECT`s. The acceptance relations are identical (∅ either way); the `REQUIRE` records
  the source's only expressible leg in source order (`.hl:63` → `:72`; `.hl:72` → `:85`), which
  aids traceability, and the lane flagged the choice for reviewer discretion (LIMITATIONS
  uncertainties 1). Within ABA-22(b). Disposition: no change demanded; if the controller prefers
  wave-wide uniformity with the pure-ladder style, that is a style choice, not a defect.
- **O-4 (datum-shape ABI note).** The stand-in schema adds `AdminPkh` to the source's 3-field
  struct, so a spend carrying a source-shaped datum would fail the typed `DIM` decode. The
  adabasic section does not state this consequence explicitly (the unit's karda section records
  the analogous deviation). Consequence-free here: the artifact rejects every input regardless,
  so the stated net relation holds under either datum shape, and ABA-24(3)'s required disclosure
  (instance/trust-model change) is present (schema note `:50-53`, LIMITATIONS bullet 4).
  Disposition: optional documentation improvement on any future touch; no revise demanded.

## 10. Checks run (this session, exact commands)

1. `shasum -a 256 examples/…/CU-205-donation/CU-205-donation.abas` → `78b19720…` == ask pin.
2. `shasum -a 256 <corpus snapshot>/donation/contracts/donation.hl` → `51c0f129…` == ask/header/SOURCE.md pin.
3. Full reads: corpus source (donation.hl), artifact (98 lines), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/adabasic.md (incl. v1.1 ABA-21..24), locked
   fixture, WORK-ORDER-TEMPLATE.md §6-7, HARNESS.md surface-baseline caveat (grep), CU-017
   `.abas` (reject-all precedent, `:40-70`), sibling headers CU-001/CU-005/CU-006 `.abas:1-13`,
   w1-r1 CU-001 adabasic dossier (format convention).
4. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.abas` → `964b9604…` == style-guide pin (`sections/adabasic.md:9`).
5. `_build/install/default/bin/adabasic parse examples/…/CU-205-donation.abas; echo EXIT=$?` → diagnostic `…abas:60:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1` — byte-identical to VERIFICATION.md `:14`.
6. `_build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas; echo EXIT=$?` → `…:2:1: [ABAS-E2101] TARGET requires a dotted target name`, `EXIT=1` (fixture rejection, same class).
7. `git log -1 --format='%H %s' 2c2700dcc…` (exists), `git rev-parse HEAD` (`908fdbacc…`), `git log -3 --format=… -- src/adabasic` (newest `a9e0cadcf` 2026-09-13 14:35 < exe mtime Sep 14 08:45 → executable current). Git read-only only.
8. Phase 8 authority extraction: python3 HTML-strip + context search over
   `PHASE8-DESIGN-ACTIONS.html` — LD-A3 checked-meaning table (TARGET/USES/VALIDATOR/SPENDING
   CONTEXT/DIM/Ctx.Signers/IN), LD-A4 supplemental example (`SELECT CASE REDEEMER` …
   `REJECT "refund is unavailable"` … `END SELECT`; "The compiler never manufactures a
   branch"), FAM-1 (one forward surface), FAM-2 (FC01 embeds no identity literal; AdaBasic
   constant-literal spelling an open decision) — all confirmed as quoted by the style guide.
9. `grep -n 'REJECT' examples/family/contracts/FC05-vault-claim-cancel/adabasic/*.abas` →
   `port.abas:25: REJECT "unknown vault action"` (ABA-06 attestation).
10. Corpus citation audit: `grep -rn CC-0205 <corpus>/catalogue/tables/…` (row CC-0205:
    Donation / crowdfunding, Spending, lley154/helios-examples); `head -20
    …/186166e1a8df/LICENSE` (MIT, Context Solutions Inc. 2023).
11. Stand-in audit: `grep -rn DonationDatumV1 src/ test/` → no hits (stand-in claim accurate);
    `grep -rln VestingDatumV1 src/ test/` → only the locked fixture sources.
12. Artifact hygiene: tab scan `grep -n "$(printf '\t')"` → none; `tail -c 1 | xxd` → `0a`;
    `wc -l` → 98; header key order/contiguity checked line-by-line against template §7.
13. Prior-round check: `ls reviews/pilot-r1 pilot-r2 w1-r1 w1-r2 | grep -i 'cu-205|donation'`
    → none; `ls reviews/w2-r1 | grep -i cu-205` → none before this dossier.
14. Dossier writes: `mkdir -p reviews/w2-r1/CU-205-donation-adabasic`, then this REVIEW.md +
    SHA256SUMS (only writes performed).

## 11. What I did NOT check

- Campaign ledgers (`campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl`,
  `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`): neither read nor written, per the ask's
  no-touch law. Consequence: the lane-id↔coverage.jsonl match (ABA-24(2), O-1) is unverified by
  me; the reconciliation is explicitly the controller's.
- No `dune build`/`make` and no other route binary; executable currency inferred from mtime +
  `git log -- src/adabasic` only (no rebuild to confirm, prohibited).
- The translator's self-report: not requested, not reconstructed (bias control).
  SOURCE.md/LIMITATIONS.md audited as claims only.
- Sibling-language artifacts (`.cabol/.clog/.karda/.pascard`) and their VERIFICATION.md
  entries: out of mandate; hashed to pin bytes only (SHA256SUMS). Their LIMITATIONS sections
  were read solely where they evidence unit-wide conventions — as claims, not proof.
- Helios library semantics (`outputs_sent_to` head-on-empty, `Value::lovelace` equality): no
  Helios library is vendored in the snapshot path and none was fetched; immaterial here — the
  legs that would depend on those readings are dropped and the artifact accepts nothing under
  any reading.
- Corpus code execution: never (read + hash only). Upstream GitHub pin `186166e1…` not
  re-fetched; the local snapshot path's hash matches the recorded pin, which is the campaign's
  provenance mechanism.
- ABA-21 helper mappings: not engaged (no time-fence helper in this source).
- The other 23 W2 units and any whole-wave consistency question beyond this cell.

## 12. Rubric disposition

- Class 1 Fidelity: PASS (§2). Class 2 Surface legality: PASS (§3). Class 3 Idiomaticity:
  PASS, no findings (§4). Class 4 Honesty: PASS (§5). Class 5 License/provenance: PASS (§6,
  with O-1/O-2). Class 6 Parse evidence: PASS, reproduced (§7).
- Blocking findings: none. Non-blocking observations: O-1…O-4 (§9).
- Verdict: **ACCEPT** — record as **accepted-pending-route** (a6_confirmed = true, route
  rejects at the base pin with the reproduced logged diagnostic). Zero blocking findings in
  all six classes per rubric §2; the observations are controller reconciliation or optional
  documentation items that demand no artifact change and consume no revise round.
