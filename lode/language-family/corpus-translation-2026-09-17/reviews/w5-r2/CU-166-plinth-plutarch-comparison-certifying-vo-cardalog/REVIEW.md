# REVIEW — CU-166-plinth-plutarch-comparison-certifying-vo × cardalog (W5 round 2 — FINAL)

**Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed true and the
pre-lock route rejects the locked surface) — FINAL at this round per L-5.

**a6_confirmed: true** — every locked-surface form the artifact uses is
authority-sanctioned (enumerated under class 2), and the parse failure was
reproduced by this reviewer in this session and is logged in the unit's
VERIFICATION.md (re-gated post-revise, 2026-09-30).

- **Unit:** CU-166-plinth-plutarch-comparison-certifying-vo (corpus row
  CC-0166, Plinth–Plutarch comparison — Certifying / vote delegation,
  Governance delegation, BSD-3-Clause)
- **Language / lane:** cardalog / `w5-cu-166-cardalog`
- **Reviewer identity:** model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-30 (W5 review round 2, campaign plan T-21/L-5)
- **Campaign base commit:** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified: `git cat-file -t` → `commit`)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.clog`
  (201 lines, read in full) — sha256
  `85af9d82d1a0aedc3370756bab68afbb83e84eba2edfa7206d71d81bbab0bfe3`
  (recomputed with `shasum -a 256`, matches the ask). Working tree clean for
  the unit directory (`git status --short` → empty).
- **Corpus source of record:** `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs`
  (corpus root prefix per the ask) — sha256
  `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026`
  (recomputed, matches the ask's pin and the artifact header line 6). Read in
  full (90 lines).
- **Rubric:** `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
  Style authorities: `sections/cardalog.md` (CLG-01..CLG-19), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog` (sha256
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  recomputed, matches the style guide's manifest pin), FC00–FC07 canonical
  cardalog examples (15 files confirmed present under
  `examples/family/contracts/FC0*/cardalog/`), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

---

## Round-1 corrections verified

Round-1 dossier: `reviews/w5-r1/CU-166-plinth-plutarch-comparison-certifying-vo-cardalog/REVIEW.md`
(verdict REVISE, one class-5 finding F-1). Round-1 reviewed the wave-commit
bytes — `git show c0069de32:<artifact> | shasum -a 256` →
`ab0db56bd9347f97bfc67ad24924409c29d678576e7ec33053c1b9a15a2b9ae9`, exactly
round-1's pin — so the full delta between the reviewed bytes and today's is
visible in one diff.

- **F-1 (class 5, phantom CU-104 precedent range at artifact :121-122):
  applied-exactly.** Round-1's correction: replace "(CU-104 .clog:79-90,
  113-117)" with "(CU-104 .clog:79-89)". `git diff c0069de32 -- <artifact>`
  shows exactly ONE changed line in the whole file:
  `-% .clog:79-90, 113-117) and the CU-162 same-repo same-wave sibling` →
  `+% .clog:79-89) and the CU-162 same-repo same-wave sibling` (current
  artifact lines 121-122). Nothing else changed, as the correction
  prescribed. Verified against reality: CU-104's `.clog` is 89 lines
  (`wc -l`), and lines 79-89 are exactly what the citation now claims —
  `:- module(cu104_…, [lp_mint/1]).` (:79), `:- use_module(cardano_plutus_v3).`
  (:80), `:- plutus(v3).` (:82), `:- export_validator(lp_mint/1).` (:83),
  and the reject-all posture comment (:85-89). The citation is now accurate.

No other round-1 findings existed (round-1 passed classes 1, 2, 3, 4, 6 and
found only F-1).

## Fresh re-score — the revision introduced no new defects

The only byte delta from round-1's reviewed artifact is the corrected
citation (verified above), and I re-scored all six classes from scratch
against the current bytes, the source, and the authorities.

### Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator, and state transition of
`Certifying.hs` (read in full, 90 lines) traces one-for-one to the artifact
header, with source line citations I re-verified against the source bytes:

| Source (Certifying.hs, re-read this session) | Header claim (artifact line) | Verified |
|---|---|---|
| :83-90 entry; `pasInt # expirationData` :85 | threshold is the redeemer, pasInt at 85 (:16-19) | ✓ |
| `PCertifyingScript _idx certData` :88 | matches only CertifyingScript, index ignored (:19-20) | ✓ |
| `_ -> perror` :90 | every other scriptInfo perror (:20-21) | ✓ |
| `pforgetData (pdata certData)` :89 | raw-constr certificate carrier (:22) | ✓ |
| `pasConstr` split :61-63 | constr decode into index and fields (:21-23) | ✓ |
| `pcond` :65-77, default False :77 | four-arm dispatch, default reject (:23-24, :30) | ✓ |
| certIdx 0 → `pconstant True` :66 | registration accepted outright (:24-25) | ✓ |
| certIdx 1 → `pisEntirelyAfter` :67 | deregistration requires entirely-after (:25-27) | ✓ |
| certIdx 2,3 → `pisDelegateToAbstain # (phead # (ptail # certFields))` :69-75 | field 1, the delegatee (:27-29) | ✓ (`ptail`∘`phead` = positional field 1) |
| :33-35 validRange lower bound; :38 inclusive `#>` / exclusive `#>=` | closure arms (:34-38) | ✓ (source :38 `pif (pfromData closure) (time #> threshold) (time #>= threshold)` — closure True is the inclusive `>` arm, exactly as the header states) |
| PNegInf :39 False; PPosInf :40 True | -inf fails, +inf vacuously passes (:38-40) | ✓ |
| `punsafeCoerce` :37 | host machinery, not policy (:40-42) | ✓ |
| delegIdx `#== 1` :48; `phead # delegFields` :49; drepIdx `#== 1` :50-51 | delegatee constr 1, DRep head field constr 1 (:42-45) | ✓ |

Time-fence mapping re-derived: the source helper `pisEntirelyAfter` is
arm-for-arm the CLG-16 vodka/`valid_after` STRICT profile (closed arm
`b > t`, open arm `b >= t` ⇔ `b+1 > t`, −inf False, +inf True), and the
header's reduction over `tx_validity_start/2` — closed t gives `From = t`
needing `t > T`; open t gives `From = t + 1` needing `t + 1 > T`; both spell
`From > Threshold` — is exact on integer milliseconds. Both grounds verified
this session: the Phase 8 authority LD-D1 passage (extracted from the HTML:
"A closed lower bound t yields t ; an open lower bound yields t + 1
millisecond. Infinite or malformed lower bounds reject when that checked
view is evaluated. The compiler uses arbitrary-precision ledger integers and
never reads wall-clock time or inserts a sentinel.") and the accepted
spelling precedents (CU-041 `.clog:92-93` = `tx_validity_start(TxInfo, From),`
/ `From > LockUntil.`; CU-005 `.clog:107` = `tx_validity_strict_after(Expiration),`
— both re-read this session).

The one deviation class (source PPosInf arm :40 returns True where
`tx_validity_start/2` fails) is recorded (header :59-62; LIMITATIONS cardalog
bullet "PPosInf lower-bound arm"), correctly subsumed under reject-all. The
six expressibility gaps each carry source lines and all check out; gap 1
(no certifying purpose constructor on this surface) is independently
confirmed by my sweep (class 4). The purpose is never swapped: the header
explicitly refuses the `spending_script` recast (:69-75), which would accept
contexts the source always rejects (:90). The threshold parameter is
recorded, not relocated, with the trust-model refusal grounded in CU-060
`.clog:128-135` (re-read: exactly the "recorded, not relocated … changing
the trust model" passage) and CU-162 `.clog:128-137` (re-read: same). Net
acceptance relation sentence present and correct (header :140-151): no
clause for `certifying_policy/1` ⇒ empty acceptance set ⇒ strictly stronger
than the source, with every source accept class and reject class enumerated.

### Class 2 — Surface legality (blocking): PASS

The code section (artifact :183-188 + closing comment :190-201) is the
locked fixture's directive skeleton
(`test/family/locked_fc01/family_vesting_claim.clog:1-7`) minus the
conditional parts, every form sanctioned:

- `:- module/2` with the unit's lowercase snake name and export list
  (fixture:1; CLG-02, CLG-14), wrapped across two lines — legal Prolog, the
  fixture itself wraps its clause head (:10-17), and the same-repo W5
  siblings (CU-162/164/167) wrap identically.
- `:- use_module(cardano_plutus_v3).` (fixture:2).
- No datum module — correct: no spending purpose, no datum (CLG-02
  conditional); precedent verified: CU-060 `.clog:171`, CU-162 `.clog:171`,
  and CU-104 `.clog:80` all import only `cardano_plutus_v3`.
- `:- plutus(v3).` (fixture:5) and `:- export_validator(certifying_policy/1).`
  (fixture:6).
- No `traversal_bound/2` — correct: no clause enumerates anything (LD-D2/
  CLG-13; unused bounds are located errors).
- Clauseless entry — sanctioned by CLG-17 ("When the whole policy is
  inexpressible, reject-all and no-export are permitted postures"), with
  accepted same-language precedent in exactly this shape, all re-verified
  this session: CU-104 cardalog (W3-r1 verdict **ACCEPT**,
  `reviews/w3-r1/CU-104-opshin-example-lp-minting-policy-cardalog/REVIEW.md`),
  CU-060 cardalog (w5-r1 REVISE → w5-r2 **ACCEPT**), CU-162 cardalog
  (w5-r1 **ACCEPT**) — entry declared, no clause, no tag fact
  (CU-060 `.clog:97-115, 174-181`; CU-104 `.clog:79-89`; CU-162
  `.clog:95-126, 176-184` — all re-read).
- Comments percent-only (CLG-01); no `/* */`, `#`, invented directives,
  host-language imports, cross-language leakage, or embedded UPLC (A7). No
  fabricated accessors or decode forms (CLG-04). The FC04 minting-shell
  caveat is inapplicable: no minting forms and no minting shell exist in
  this artifact.

Route behavior is not the legality test, and the right thing happened: my
own runs (below) show the pre-lock route rejecting the locked
module-export-list form in both the artifact (184:11) and the locked fixture
itself (1:33) with the identical character and diagnostic class — A6
evidence, not a defect.

### Class 3 — Idiomaticity (quality): PASS (two non-blocking observations)

The artifact reads exactly like the campaign's accepted reject-all line
(CU-055 → CU-060 → CU-104 → CU-162, all ACCEPT): banner header with pinned
provenance, posture paragraph on the CLG-17 rung with precedent citations,
net-relation sentence, skeleton notes, in-file closing comment restating the
reject-all rationale. Naming is policy-descriptive snake_case
(`certifying_policy/1`, CLG-14). The 15 FC00–FC07 canonical cardalog sources
exist as cited by the style guide.

Non-blocking observations (recorded for the controller, no rule violated):

1. Lane id `w5-cu-166-cardalog` (header :11) deviates from CLG-19.2's letter
   (`wave-<unit-slug>-cardalog`) but matches the campaign-wide convention
   (verified this session: CU-162 header :11 `w5-cu-162-cardalog`, CU-104
   header :11 `w3-cu-0104-cardalog`) and is disclosed in LIMITATIONS
   cardalog uncertainty 3.
2. The artifact-count basis "112 campaign .clog artifacts" (header :67-68;
   LIMITATIONS cardalog bullet 1) is the authoring-session census; today's
   tree holds 114 (`ls examples/corpus-idiomatic/cardano-2026-08-29/*/*.clog
   | wc -l`). The substantive sweep numbers reproduce exactly on today's
   tree (see class 4), so this is a stale census base, not an overstatement.

### Class 4 — Honesty (blocking): PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact header was
audited; none fails:

- Hash pins recomputed this session, all exact: artifact
  `85af9d82d1a0…` (matches ask), source `c050651676…` (matches ask and
  header :6), scalus `Contexts.scala` `4a55e6c746…` (matches header :166-167),
  locked fixture `a806be07e0…` (matches style-guide pin).
- Scalus sibling citations all exact (re-read from
  `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v3/Contexts.scala`,
  1271 lines): DRep enum 87-90 with `AlwaysAbstain` second (:89 = index 1);
  Delegatee 136-139 with `Vote` second (:138 = 1); TxCert 184-194 with
  RegStaking (:185, 0), UnRegStaking (:186, 1), DelegStaking (:187, 2),
  RegDeleg (:188, 3); derived ToData/FromData 367-368;
  `case CertifyingScript(index: BigInt, cert: TxCert)` at :769.
- Purpose-constructor sweep reproduced exactly: after stripping `%` comments
  from all 114 campaign `.clog` files — 147 code-position `spending_script`
  occurrences; **0** each for `certifying_script`, `proposing_script`,
  `rewarding_script`, `minting_script`, `voting_script`. (The 34 raw
  grep hits for the non-spending names are all comment text, including
  CU-166's own :71 "a would-be certifying_script/2 is unattested" — which is
  precisely the honest claim.) The header's sweep numbers (147 / zero) are
  exactly true; only the artifact count basis (112 vs today's 114) is stale,
  as noted in class 3.
- Every precedent citation re-verified against real bytes: CU-060
  `.clog:97-115` (posture paragraph), `:110-113` (no-tag-fact/dead-fact
  application), `:128-135` (trust-model refusal), `:174-181`
  (`:- export_validator(pyth_price/1).` + closing comment); CU-162
  `.clog:95-126`, `:109-113`, `:128-137`, `:176-184`; CU-041 `:92-93`;
  CU-005 `:107`; CU-201 `:52-59` (module skeleton/head exposition — the
  boundary-shell pilot form); CU-164 `:128` (`spending_script(` head) and
  `:132` (`tx_signer(TxInfo, Beneficiary),` — the signature leg rendered
  beside its carrier); CU-085 `:110-114` (dead-fact rule origin).
- Verification paragraph (header :176-181) accurate: the lane ran no parser
  (work-order prohibition), and VERIFICATION.md's cardalog entry is the
  controller's re-gated run (2026-09-30), which this reviewer reproduced
  exactly (class 6).
- No overstated fidelity: the header claims exactly zero expressible
  conjuncts; each gap is grounded (CLG-15 table rows for redeemer-pattern
  heads; CLG-04 for accessors; fixture:14 for the spending-only head
  attestation — fixture line 14 re-read: `spending_script(_TxOutRef,`).

### Class 5 — License/provenance (blocking): PASS

The A1 provenance block (artifact :1-12) is complete and correct: unit id,
corpus row CC-0166, repo, pin `e2153266…`, path, source sha256 (verified),
license BSD-3-Clause (matches the corpus row per the ask), purpose
certifying, base commit `2c2700dcc…` (verified a commit), date 2026-09-29
(authoring date, consistent with the wave commit), lane, reviewer field
`queued` — correct for an unaccepted artifact per CLG-19.1 (filled only by
the controller after ACCEPT). The round-1 defect (F-1) is fixed exactly;
no provenance data is missing, wrong, or stale in a way that misstates
anything.

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cardalog entry records command
(`dune exec cardalog -- check <artifact>`, executed via
`_build/install/default/bin/cardalog`), exit 1, mechanical state
`parse-rejected-route-prelock (re-gated post w5-r1-revise 2026-09-30)`, and
the first diagnostic line (truncated at 80 chars through "inval"). I
reproduced the gate myself from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.clog:184:11-184:11: invalid character '['
EXIT=1
```

Identical exit and diagnostic to the recorded one (the recorded prefix
matches the true first line through the truncation point). Position 184:11
is the `[` of the module export list — the identical rejection character,
class, and form as the locked fixture's own baseline failure, which I also
reproduced:

```
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
```

This confirms the failure is the pre-lock route rejecting the locked
module-export-list form — A6 evidence, not a defect. VERIFICATION.md also
states the mechanical-state law correctly (nonzero exit on locked-surface
forms is recorded evidence; accepted-pending-route is conferred only by
senior review).

---

## A6 determination

`a6_confirmed = true`: (a) every form in the code section (`module/2` with
export list, `use_module(cardano_plutus_v3)`, `plutus(v3)`,
`export_validator/1`, percent comments, clauseless CLG-17 whole-policy
reject-all entry) is sanctioned by the locked fixture, the style guide, and
the accepted CU-104 (W3) / CU-060 / CU-162 (W5) precedents; (b) the parse
failure is reproduced by this reviewer and logged in VERIFICATION.md. The
artifact is recordable **accepted-pending-route**.

## Controller note (out of scope for this verdict)

CU-162 `.clog:101-102` still carries the phantom range "(CU-104 .clog:79-90,
113-117)" — the origin from which CU-166 inherited its round-1 defect.
CU-162's own w5-r1 review ACCEPTed it without flagging this. Recorded for
the controller; not a finding against CU-166.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact (→ `85af9d82d1a0…`, matches ask), the
   pinned source (→ `c050651676…`, matches ask), the locked fixture (→
   `a806be07e0…`, matches style-guide pin), scalus `Contexts.scala` (→
   `4a55e6c746…`, matches header), and the unit companions (recorded in
   this dossier's SHA256SUMS).
2. `git show c0069de32:<artifact> | shasum -a 256` → round-1's pin
   `ab0db56bd9…`; `git diff c0069de32 -- <artifact>` → exactly one changed
   line (the F-1 correction); `git status --short` on the unit dir → clean;
   `git cat-file -t 2c2700dcc…` → commit.
3. `_build/install/default/bin/cardalog check <CU-166 artifact>` — exit 1,
   `CLOG-LC2-E-PARSE: …clog:184:11-184:11: invalid character '['` (recorded
   above).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `:1:33-1:33: invalid character '['`.
5. Full read of `Certifying.hs` (90 lines); line-by-line re-verification of
   every header citation (class-1 table).
6. Purpose-constructor sweep over all 114 campaign `.clog` files with
   `%`-comment stripping: 147 code-position `spending_script`; 0 each
   certifying/proposing/rewarding/minting/voting.
7. Cited-line re-reads: scalus `Contexts.scala` (87-90, 136-139, 184-194,
   367-368, 769), CU-060 (97-115, 110-113, 128-135, 174-181, 171), CU-162
   (95-126, 101-102, 109-113, 128-137, 171, 176-184), CU-104 (75-90, wc -l
   89), CU-041 (92-93), CU-005 (107), CU-201 (52-59), CU-164 (126-133),
   CU-085 (110-114), fixture (full, 20 lines).
8. Phase 8 authority HTML: extracted the LD-D1 validity-view passage via
   tag-stripping (closed t / open t+1 ms / infinite-malformed reject / no
   wall-clock, no sentinel).
9. Precedent-acceptance confirmation from review dossiers (read-only):
   CU-104 cardalog w3-r1 ACCEPT; CU-060 cardalog w5-r1 REVISE → w5-r2
   ACCEPT; CU-162 cardalog w5-r1 ACCEPT.
10. `ls examples/family/contracts/FC0*/cardalog/*.clog` → 15 canonical
    sources present; lane-id comparison across CU-162/CU-104 headers.

## What I did NOT check

- The translator's and reviser's self-reports: not in the repo, not
  requested, not reconstructed (bias control, plan §9). SOURCE.md and
  LIMITATIONS.md were audited as controller-assembled text; no claim was
  credited without independent verification above.
- The four sibling-language artifacts (.cabol/.pascard/.abas/.karda) and
  their VERIFICATION.md entries — out of scope for this cardalog review;
  not re-run.
- CU-162's and CU-167's own review merits (separately reviewed cells);
  CU-162 appears here only as verified precedent and as the still-unfixed
  origin of the phantom citation (controller note).
- Route acceptance semantics beyond the recorded diagnostics: no dune
  build, no make, no other compiler runs (forbidden by the ask; the
  existing `_build/install/default/bin/cardalog` binary sufficed for the
  named check).
- The "112 artifacts" authoring-session census basis (not directly
  reproducible post-wave); today's 114-file sweep substantiates the
  claim's substance with an exact 147/zero match.
- No campaign ledger was read or written (the ask forbids touching them);
  precedent acceptance was taken from the review dossiers under
  `reviews/`, which are not ledgers.
