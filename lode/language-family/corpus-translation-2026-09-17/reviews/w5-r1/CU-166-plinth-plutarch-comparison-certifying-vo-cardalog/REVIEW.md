# Senior review — W5 r1 — CU-166-plinth-plutarch-comparison-certifying-vo × cardalog

**Verdict: REVISE** — one blocking class-5 finding (defective precedent
citation in the artifact header: "(CU-104 .clog:79-90, 113-117)" at
`CU-166-...clog:121-122` — the range `113-117` exists in no file of the
CU-104 unit, and `79-90` overshoots the 89-line artifact by one line).
Exact correction below; no clause or code change is requested — the code
section is the sanctioned whole-policy reject-all shell and every policy
claim, hash, and diagnostic I audited is genuine. Not REJECT: the cited
precedent is real and accurately characterized at its true lines
(CU-104 .clog:79-89), the phantom range was inherited verbatim from the
same-repo sibling CU-162 (.clog:100), and the unit's verification data
(parse run, exit, diagnostic) reproduces exactly — this is wrong header
data, not fabricated or dishonest evidence.

**a6_confirmed = true**: every locked-surface form the artifact uses is
authority-sanctioned (enumerated in class 2 below), and the parse failure
is reproduced by this reviewer and logged in the unit's VERIFICATION.md.

- **Unit:** CU-166-plinth-plutarch-comparison-certifying-vo (corpus row
  CC-0166, Plinth–Plutarch comparison — Certifying / vote delegation,
  Governance delegation, BSD-3-Clause)
- **Language / lane:** cardalog / `w5-cu-166-cardalog`
- **Reviewer identity:** model GLM-5.3
  (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning
  max — review provider per the user's 2026-09-28 fourth substitution
  direction (CLAUDE.md), after the Kimi allowance was exhausted.
- **Review date:** 2026-09-29 (W5 review round 1, campaign plan T-21)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified `git cat-file -t` → commit)
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.clog`
  (201 lines) — sha256
  `ab0db56bd9347f97bfc67ad24924409c29d678576e7ec33053c1b9a15a2b9ae9`
  (recomputed with `shasum -a 256`, matches the ask). Committed in the W5
  wave commit c0069de32; working tree clean for this unit.
- **Corpus source of record:**
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs`
  — sha256
  `c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026`
  (recomputed, matches the ask's pin and the artifact header line 6).
  Read in full (90 lines).
- **Style authorities applied:** `sections/cardalog.md` (CLG-01..CLG-19),
  locked fixture `test/family/locked_fc01/family_vesting_claim.clog`
  (sha256 `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  recomputed, matches the style guide's manifest pin), Phase 8 authority
  `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing literal, branch, operator, and state transition of
`Certifying.hs` is traced in the artifact header with line citations I
verified one-for-one against my full read of the source:

| Source (Certifying.hs) | Header claim | Verified |
|---|---|---|
| :83-90 entry; `pasInt # expirationData` :85 | threshold is the redeemer, decoded with pasInt at 85 | ✓ (:85) |
| `PCertifyingScript _idx certData` :88 | matches only CertifyingScript; index ignored (88) | ✓ (`_idx`) |
| `_ -> perror` :90 | every other scriptInfo perror (90) | ✓ |
| `pasConstr # certData` :61, split :62-63 | constr decode into index and fields (61-63) | ✓ |
| `pcond` :65-77, default False :77 | four-arm dispatch, default reject (65-77) | ✓ |
| certIdx 0 → True :66 | registration accepted outright (66) | ✓ |
| certIdx 1 → `pisEntirelyAfter` :67 | deregistration requires entirely-after (67) | ✓ |
| certIdx 2,3 → `pisDelegateToAbstain # (phead # (ptail # certFields))` :69-75 | field 1, the delegatee (69-75) | ✓ (`ptail`∘`phead` = positional field 1) |
| :30-40 closure arms :38, PNegInf :39 False, PPosInf :40 True | inclusive b>t / exclusive b>=t, -inf False, +inf True | ✓ |
| `punsafeCoerce` :37 | host machinery, not policy | ✓ |
| :42-53 delegIdx==1 :48, drep head :49, drepIdx==1 :50-51 | delegatee constr 1, DRep constr 1 (48, 50) | ✓ |

The time-fence mapping is derived correctly and grounded: the Phase 8
authority (LD-D1, quoted by this reviewer from the HTML) states "A closed
lower bound t yields t; an open lower bound yields t + 1 millisecond.
Infinite or malformed lower bounds reject when that checked view is
evaluated … never reads wall-clock time or inserts a sentinel." The
header's reduction — inclusive b: From=b needs b>T; exclusive t:
From=t+1 needs t>=T ⇔ t+1>T; both spell `From > T` over
`tx_validity_start/2` — is exact on integer milliseconds, and matches
CLG-16's vodka/valid_after STRICT pin and its accepted spellings
(CU-041 `.clog:92-93` `From > LockUntil` — verified; CU-005 `.clog:107`
`tx_validity_strict_after(Expiration)` — verified).

The one deviation class — source's PPosInf arm (:40, True) vs
`tx_validity_start/2` rejection — is recorded (header :59-62, LIMITATIONS
cardalog bullet "PPosInf lower-bound arm"), correctly subsumed under
reject-all. No leg is silently simplified: the header's six expressibility
gaps (purpose constructor, script-info carrier, constr decode, redeemer
payload, delegatee/DRep decode, arm dispatch) each carry their source
lines, and the sweep evidence backing gap 1 reproduces (class 4 below).
The purpose is never swapped: the header explicitly refuses a
`spending_script` recast (:69-75 of the header, "inverting the gate"),
which would accept contexts the source always rejects (:90) — the
correct refusal, and my sweep confirms zero certifying purpose
constructors exist anywhere to swap to. The threshold parameter is
recorded, not relocated, with the trust-model refusal grounded in CU-060
`.clog:128-135` (verified). Net acceptance relation sentence present and
correct (header :140-151): strictly stronger (empty acceptance set),
with every source accept class and reject class enumerated.

## Class 2 — Surface legality (blocking): PASS

The code section (`CU-166-...clog:183-188`) is exactly the locked
fixture's directive skeleton (`test/family/locked_fc01/family_vesting_claim.clog:1-7`)
minus the conditional parts:

- `:- module/2` with the unit's lowercase snake name (fixture:1; CLG-02,
  CLG-14) — wrapped across two lines, legal Prolog, same-repo W5
  convention (CU-162/164/167 all wrap; the fixture itself wraps its
  clause head :10-17).
- `:- use_module(cardano_plutus_v3).` (fixture:2).
- No datum module — correct: the source has no spending purpose and no
  datum; CLG-02's datum module is conditional and the skeleton note
  (header :153-156) cites the verified CU-084/CU-104/CU-060/CU-162
  precedent.
- `:- plutus(v3).` (fixture:5) and `:- export_validator(certifying_policy/1).`
  (fixture:6).
- No `traversal_bound/2` — correct: no clause enumerates anything;
  unused bounds are located errors (LD-D2/CLG-13, header :156-158).
- No clause for the entry: sanctioned by CLG-17 ("When the whole policy
  is inexpressible, reject-all and no-export are permitted postures"),
  with the accepted W3 precedent in exactly this shape — CU-060
  (`.clog:97-115, 174-181`, entry declared, no clause, no tag fact) and
  CU-104 (`.clog:79-89`, same), both verified by this reviewer. The
  no-tag-fact decision is the CU-085/CU-089 dead-fact rule as applied at
  CU-060 `.clog:110-113` (verified, and CU-085 `.clog:110-114` carries
  the rule's origin).
- Comments are percent-only (CLG-01); no `/* */`, `#`, no invented
  directives, no host-language imports, no cross-language leakage, no
  embedded UPLC (A7). No fabricated accessors or decode forms (CLG-04).

Route behavior is not the legality test, and the right thing happened:
the pre-lock route rejects the locked module-export-list form itself —
I reproduced the locked fixture failing with
`CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['`
(exit 1), the same rejection class as the artifact's own failure at
184:11. The FC04 minting-shell caveat is inapplicable (no mint forms, no
minting shell here).

## Class 3 — Idiomaticity (quality): PASS (two non-blocking observations)

The artifact reads exactly like the campaign's accepted reject-all line
(CU-055 → CU-060 → CU-104): banner header with pinned provenance, posture
paragraph citing CLG-17 rung (b), net-relation sentence, skeleton notes,
in-file closing comment restating the reject-all rationale. Naming is
policy-descriptive snake_case (`certifying_policy/1`, CLG-14).

Observations (no rule violated, recorded for the controller):

1. Lane id `w5-cu-166-cardalog` (header :11) deviates from CLG-19.2's
   letter (`wave-<unit-slug>-cardalog`) but matches the campaign-wide
   convention in every W3/W4/W5 cardalog header I surveyed
   (`w3-cu-0227-cardalog`, `w4-cu-0225-cardalog`, `w5-cu-162-cardalog`,
   …) — consistent with accepted precedent; disclosed in LIMITATIONS
   cardalog uncertainty 3. Not a finding against this artifact.
2. The wrapped module directive appears only in the four same-repo W5
   siblings; prior waves are single-line. Legal and fixture-consistent
   in spirit; a fresh revise lane may keep it.

## Class 4 — Honesty (blocking): PASS, with the citation defect booked under class 5

Every testable claim audited; all genuine:

- Source sha256 pins: recomputed, exact matches (artifact, source).
- Scalus sibling citation (header :162-174), claimed "recomputed this
  session": `Contexts.scala` sha256
  `4a55e6c746833adcb03f9df57bbd17911be3fae66c1d7f84e50189b84c8a7726` —
  recomputed by this reviewer, exact match. Every cited line verified:
  DRep enum 87-90 with AlwaysAbstain second (:89 = index 1); Delegatee
  136-139 with Vote second (:138 = index 1); TxCert 184-194 with
  RegStaking (:185, 0), UnRegStaking (:186, 1), DelegStaking (:187, 2),
  RegDeleg (:188, 3); derived ToData/FromData 367-368; ScriptInfo's
  `CertifyingScript(index, cert)` at :769. These pin the semantic names
  the header glosses ("stake registration", "vote delegation",
  "always abstaining") — accurate.
- Census claim (header :66-71, LIMITATIONS cardalog bullet 1): "147
  code-position spending_script occurrences and zero
  certifying/proposing/rewarding/minting purpose constructors" across
  the campaign `.clog` artifacts — reproduced exactly by this reviewer
  (147 / 0 / 0 / 0 / 0, plus voting_script 0). The claimed artifact
  count "112" was the mid-wave census; today's tree (W5 commit c0069de32)
  holds 114 — the two later-landing siblings do not change the
  substantive result (still 147/zero).
- CU-162 citations (`.clog:95-126, 109-113, 128-137, 176-184`) — all
  verified within CU-162's 184-line artifact; CU-164 contrast claim
  ("signature leg rendered beside its fail-closed carrier") — verified
  (CU-164 `.clog:128` `spending_script(` head, :132 `tx_signer`); CU-201
  boundary-shell description — verified (`CU-201-nft-mint.clog:52-59`);
  CU-060 citations `.clog:97-115, 110-113, 128-135, 174-181` — verified.
- Verification paragraph (header :176-181): consistent — the lane ran no
  parser (work-order prohibition) and VERIFICATION.md's cardalog entry is
  the controller's run, which this reviewer reproduced exactly (class 6).
- No overstated fidelity: the header does not claim any leg rendered;
  it claims exactly zero expressible conjuncts, and the style guide
  supports each gap (CLG-15 table rows for redeemer-pattern heads and
  product schema modules; CLG-04 for accessors; fixture:14 for the
  spending-only head attestation).

The one claim that fails audit is the CU-104 precedent citation — wrong
header data, booked as the class-5 finding below rather than REJECT,
because the precedent exists, is correctly characterized, and nothing
verified (hash, parse record, source line, sweep number) is fabricated.

## Class 5 — License/provenance (blocking): ONE FINDING → REVISE

The A1 provenance block is complete and correct (unit id, row id, repo,
pin, path, source sha256 verified, license BSD-3-Clause matching the
corpus row, base commit, date, lane, purpose); reviewer field `queued`
is correct for a round-1 artifact (matches CU-060/CU-104/CU-162's
round-1 spelling). One defect:

**Finding F-1 (class 5): phantom precedent line range.** Artifact
header lines 121-122 cite "the CU-104 pure-minting precedent (CU-104
.clog:79-90, 113-117)". Evidence:

- `wc -l examples/corpus-idiomatic/cardano-2026-08-29/CU-104-opshin-example-lp-minting-policy/CU-104-opshin-example-lp-minting-policy.clog`
  → 89 lines. `git log --oneline -- <that file>` → a single commit
  (fca30f675, W3); `git status --short` on the CU-104 and CU-166 unit
  dirs → clean. `git show HEAD:<file> | wc -l` → 89. So line 90 does not
  exist (range `79-90` overshoots by one) and `113-117` exists in no
  revision.
- No CU-104 companion reaches line 113 either: LIMITATIONS.md 80 lines,
  SOURCE.md 45, VERIFICATION.md 42 (all `wc -l`, this session).
- The precedent's substance is real at its true lines: CU-104 `.clog:79`
  module, :80 use_module, :82 `plutus(v3)`, :83 `export_validator(lp_mint/1)`,
  :85-89 the reject-all comment — the exact pure-minting reject-all shape
  CU-166 mirrors.
- Origin: the phantom range was inherited verbatim from the same-repo
  sibling CU-162 `.clog:100` ("CU-104 .clog:79-90, 113-117"), itself
  unreviewed at this writing. Sibling CU-167 cites "the CU-104
  pure-minting precedent" without the phantom range, so the correction
  is unambiguous.

**Exact correction for the revise lane:** in
`CU-166-...clog:121-122`, replace "(CU-104 .clog:79-90, 113-117)" with
"(CU-104 .clog:79-89)" (or "(CU-104 .clog:85-89)" if citing only the
posture comment). Nothing else in the artifact changes. The controller
should apply the same fix at CU-162 `.clog:100` in that unit's own
review round (out of scope here, recorded for the controller).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md cardalog entry records command, exit 1, mechanical state
`parse-rejected-route-prelock`, and first diagnostic line. Reproduced by
this reviewer from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.clog:184:11-184:11: invalid character '['
EXIT=1
```

Identical exit and diagnostic to the recorded one (VERIFICATION.md
truncates the line at 80 chars through "inval", which matches the true
first line through that point). Position 184:11 is the `[` of the module
export list — the identical rejection character and class as the locked
fixture's own baseline failure (`:1:33: invalid character '['`),
confirming the failure is the pre-lock route rejecting the locked
module-export-list form, i.e. A6 evidence, not a defect. VERIFICATION.md
also states the mechanical-state law correctly (nonzero exit on
locked-surface forms is recorded evidence; accepted-pending-route is
conferred only by senior review).

---

## A6 determination

`a6_confirmed = true`: (a) every form in the code section
(module/2, use_module(cardano_plutus_v3), plutus(v3),
export_validator/1, percent comments, clauseless CLG-17 whole-policy
reject-all entry) is sanctioned by the locked fixture, CLG-17, and the
accepted CU-060/CU-104 precedents; (b) the parse failure is reproduced
by this reviewer and logged in VERIFICATION.md. On ACCEPT-after-revise
the artifact is recordable `accepted-pending-route`.

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact and the pinned source — both match
   the ask's pins.
2. Full read of `Certifying.hs` (90 lines) and line-by-line
   verification of every header citation (table in class 1).
3. `_build/install/default/bin/cardalog check <CU-166 artifact>` —
   exit 1, `CLOG-LC2-E-PARSE: ...:184:11-184:11: invalid character '['`
   (recorded above).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   — exit 1, `:1:33-1:33: invalid character '['`; fixture sha256
   `a806be07...` matches the style-guide pin.
5. Purpose-constructor sweep over all 114 campaign `.clog` files:
   147 code-position `spending_script` occurrences; 0 each for
   certifying/proposing/rewarding/minting/voting purpose constructors.
6. `shasum -a 256` + cited-line reads of scalus
   `Contexts.scala` (DRep 87-90, Delegatee 136-139, TxCert 184-194,
   367-368, ScriptInfo 769) — all exact.
7. Phase 8 authority HTML: extracted the LD-D1 validity-view passage
   (closed t / open t+1 ms / infinite-malformed reject / no sentinel).
8. Line-range verification of every precedent citation: CU-041
   (92-93), CU-005 (107), CU-060 (97-115, 110-113, 128-135, 174-181),
   CU-104 (real content 79-89; 113-117 phantom), CU-162 (95-126,
   109-113, 128-137, 176-184), CU-164 (100-107, 128, 132), CU-201
   (52-59), CU-085 (110-114).
9. Lane-id and reviewer-field surveys across W3/W4/W5 cardalog headers;
   `git cat-file -t 2c2700dcc...` → commit; `git log`/`git status` on
   the CU-104 and CU-166 units; `.clog` count at HEAD (114) via
   `git ls-tree -r --name-only HEAD`.

## What I did NOT check

- The translator self-report: not in the repo, not requested, not
  reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md claims
  were audited as controller-assembled text and credited only where
  independently verified above.
- The four sibling-language artifacts of this unit (.cabol/.pascard/
  .abas/.karda) and their VERIFICATION.md entries — out of scope for
  this cardalog review; not re-run.
- CU-162's and CU-167's own review merits (same wave, separately
  reviewed); CU-162 appears here only as the verified origin of the
  phantom citation, recorded for the controller.
- Route acceptance semantics beyond the recorded diagnostic: no dune
  build, no make, no other compiler runs (forbidden; the existing
  `_build/install/default/bin/cardalog` binary sufficed for the named
  check).
- The "112 artifacts" mid-wave census basis (not directly reproducible
  post-wave; today's 114-file sweep substantiates the claim's substance
  with an exact 147/zero match).
- Sibling-internal citations not load-bearing for this artifact's
  claims (CU-048/CU-052/CU-056/CU-084/CU-086/CU-089/CU-143 …).
- No campaign ledger exists in the tree (`find lode -name
  review-log.jsonl -o -name units.jsonl` → empty), so "accepted" status
  of cited precedents was taken from the ask's prior-wave list plus the
  W3 commit provenance of CU-060/CU-104, not from a ledger.
