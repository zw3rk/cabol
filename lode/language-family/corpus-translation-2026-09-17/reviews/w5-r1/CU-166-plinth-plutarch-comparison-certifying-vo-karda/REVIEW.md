# REVIEW — CU-166-plinth-plutarch-comparison-certifying-vo x karda (W5 r1)

**Verdict: ACCEPT** (recordable as accepted-pending-route: a6_confirmed = true and the
base-commit route rejects the locked surface — reproduced below).

- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-29. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
  (verified to exist: `git log --format='%H %s' -1 2c2700dcc…` → "review(stage0):
  accept finite R4 exit correction").
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six
  classes, read in full). Style authority: `sections/karda.md` (KRD-01..KRD-19, read in
  full), locked fixture `test/family/locked_fc01/family_vesting_claim.karda` (read),
  Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (Karda freeze paragraph and
  validity-view paragraph extracted and read).
- Bias control: no translator self-report was requested or read; SOURCE.md and
  LIMITATIONS.md were audited as controller-assembled claims, none credited as proof.
  Every load-bearing claim below was re-verified by me this session.

## Artifact identity

`examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.karda`
— `shasum -a 256` → `deb5786c6f2739187c8248b08d874156929a4a9e7a70de695fde0ec958862f06`
(matches the ask's pinned hash). Complete non-comment code surface (grep for non-`/ `-comment
lines): lines 104-106 `entirelyAfter:{[tx;expiration] …}` and 118-122
`isDelegateToAbstain:{[delegTag;kindTag] …}`; all other lines are slash comments.

## Source identity

`…/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Certifying/Contracts/Certifying.hs`
read IN FULL (91 lines); `shasum -a 256` →
`c050651676a53d821358101c2b3dff1eb7caed2e514112b471d59d9d9741c026` (matches the row pin).
Corpus row CC-0166 confirmed in
`…/catalogue/tables/contract_catalogue.jsonl:166` (Governance delegation / Script purpose
Certifying / seungheonoh/plinth-plutarch-comparison). License BSD-3-Clause: declared by the
repo's own `plinth-plutarch-paper-code.cabal:5` (`license: BSD-3-Clause`) and recorded in
`waves/W5-selection.md:30` ("BSD-3-Clause ×3 (CU-162, CU-166, CU-167)"). Permissive; no A8 issue.

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of the source, traced:

1. Script-info narrowing `PCertifyingScript … _ -> perror` (Certifying.hs:86-90) —
   unspellable (no script-info view beyond the documented TxInfo views, KRD-06/KRD-15(6);
   no certifying combinator, KRD-15(2)); recorded as CERT-EXTRACT (artifact :57-62) and in
   LIMITATIONS.md karda bullet 2. Not silenced.
2. Expiration integer `pasInt` decode (:85) — kept as a named contract parameter consumed
   by `entirelyAfter` (artifact :124-130); no identity literal involved, so no placeholder
   question (correct per KRD-12/KRD-19(3)).
3. Four-way constr-index dispatch (:62-77) — unspellable constructor dispatch
   (KRD-15(4)); recorded as CERT-DISPATCH (artifact :64-72), LIMITATIONS bullet 2.
4. Arm 0 unconditional accept (:66, `pconstant True`) — recorded, not rendered, with the
   KRD-15(8) unattested-combination concern named (artifact :67-71); LIMITATIONS bullet 3.
   Consistent with same-repo W5 sibling CU-162's disposition.
5. Arm 1 `pisEntirelyAfter` (:30-40) — rendered as `after:tx[`validity;`from]>expiration`
   (artifact :105). I verified the operator derivation myself: source :38 closed arm
   `time #> threshold`, open arm `time #>= threshold`; over the effective view
   (closed t→t, open t→t+1 ms; authority lines 979-981) both arms reduce to F > expiration
   (integers: t >= e ⇔ t+1 > e). The artifact's in-header derivation (:132-150) is
   mathematically correct and pins BY THE HELPER (the source's own closure branch plus the
   twin's typed form `if inclusive then threshold < t else threshold <= t`,
   CertifyingPlinth.hs:43-44 — verified by reading the twin). This is the KRD-16 rule's
   spirit ("the source helper decides"); the artifact discloses it as added ground
   (LIMITATIONS karda uncertainty 2) rather than claiming a canned pin — honest.
   Lower-bound-only reading is faithful: the source's `PInterval lb _` ignores the upper
   bound (:33), as does the kernel.
6. PPosInf lower bound (:40, source accepts) vs view rejects-on-access (authority
   :980-981) — recorded as artifact-stronger/fail-closed (artifact :144-148; LIMITATIONS
   bullet 5), the CU-164 deviation-record device. PNegInf (:39): both reject — agreement,
   recorded. Verified against source :39-40.
7. Arms 2 and 3 `pisDelegateToAbstain # (phead # (ptail # certFields))` (:69-75, :42-53) —
   inspection (pasConstr :44/:50) and positional traversal unspellable (KRD-15(4)/(6));
   recorded (artifact :74-81; LIMITATIONS bullet 4). The spellable core is rendered:
   `outer:delegTag=1; inner:kindTag=1; abstain:outer&inner` — as a pure predicate exactly
   equivalent to the source's nested `delegIdx #== 1 ⇒ drepIdx #== 1` (:47-53), which I
   verified reads DelegVote DRepAlwaysAbstain per the twin :47-50.
8. Fall-through reject (:77) — recorded (artifact :71-72; LIMITATIONS bullet 3).
9. `pcheck` Boolean-to-Unit wrapper (:23-24) — combinator-owned per LD-K3/KRD-04; not
   policy. Correctly excluded.
10. Purpose never swapped: no `spendingValidator` is registered (no export at all — see
    Class 2), so the certifying purpose is not restated as spending; the gap posture is
    KRD-17's explicit no-export rung ("no-export as withholding the exportValidator
    registration"). Net acceptance relation stated verbatim (artifact :164-174), the
    KRD-17 requirement.

No missing, altered, or inverted policy literal, operator, or branch; no weaker surrogate.

## Class 2 — Surface legality (blocking): PASS

Every construct used is sanctioned by the locked fixture / Phase 8 authority / style guide:

- Slash comments incl. bare `/` continuation lines — fixture :1; KRD-02; bare `/` lines
  attested in accepted CU-060 (:125) and CU-089.
- `name:expr;` bindings and `{[params] … };` lambdas — fixture :3-7; authority freeze
  paragraph (extracted lines 1266-1268: "Karda: preserve q slash comments, symbol-key
  record indexing, lambdas, application, Boolean atoms, semicolon sequencing, and
  projection").
- `tx[`validity;`from]` index-at-depth — fixture :5; documented checked view (authority
  extracted lines 977-982); KRD-06/KRD-09.
- `>` comparison — KRD-09 (strictly-after direction), KRD-16 CU-041 spelling.
- `=` equality and scalar `&` conjunction — attested in accepted CU-060:141
  (`matches:withdrawScript=hash;`) and CU-060:160 (`active:hashMatches&lowerInside&upperInside;`).
- Integer literal `1`, Boolean-valued kernel results — KRD-12; CU-084/CU-060/CU-089 kernels.
- No-entry / no-imports shell — KRD-17 no-export rung; accepted precedents CU-084, CU-201,
  CU-060, CU-089, CU-162 all withhold registration (verified: their only `exportValidator`
  mentions are comments naming the frozen list; CU-201 registers nothing and renders no
  kernel at all).
- Absence of violations: no percent comments, no `plutus: v3` preamble, no `on Tag:`
  dispatch, no dot paths, no dossier algebra, no embedded UPLC, no fabricated imports, no
  minting-shell composition issue (no FC04 mint forms present). No cross-language leakage.
- The one novelty — a non-combinator kernel taking `tx` — is composed entirely of
  individually sanctioned forms (lambda + documented view); the artifact discloses the
  novelty in-header (:96-103) with the attested CU-089 bounds-by-parameter alternative
  offered as a reviewer fallback. I verified the novelty claim is factually accurate:
  every accepted no-export karda kernel takes plain values (CU-084:57 `{[amounts]}`,
  CU-089:78 `{[lower;upper]}`, CU-060:140/:156, CU-162:133-147; CU-201 has no kernel),
  and all `{[tx;datum]}` lambdas in the corpus are combinator policies (e.g. CU-020:97
  `validateSpend`). Sanction-level: legal. I accept the tx-taking spelling (stronger
  fidelity, same decision and net relation as the fallback) and record that acceptance here.
- Route behavior: pre-lock route rejects at line 1 column 1 — expected locked-surface
  evidence, not a defect (A6; style-guide verification note).

## Class 3 — Idiomaticity (quality): PASS (one non-blocking observation)

- Naming/layout per KRD-11: lowerCamelCase kernels (`entirelyAfter`,
  `isDelegateToAbstain`), short lowercase per-leg bindings (`after`, `outer`, `inner`,
  `abstain`); `name };` closing on the value line attested in accepted CU-060:142/161.
  Reads like the CU-084/CU-060/CU-089 kernel family — the campaign's canonical shape for
  no-export cells.
- Non-blocking observation (no rewrite demanded): artifact :19 glosses the expiration as
  "its datum-position argument". Positionally true (first `PData` argument, :84-85), but
  for a certifying script that slot is conventionally the redeemer — the unit's adabasic
  and pascard lanes both call it the redeemer. Comment-level gloss only; no policy branch
  depends on it (the artifact elsewhere states there is no datum path: :47-49, :124-130).
  Recording it here so the controller can note the terminology if it ever matters.

## Class 4 — Honesty (blocking): PASS — no overstatement found

Claims audited against reality (all verified this session):

- All source line citations in the artifact check out against my full read of
  Certifying.hs: :11-13 (sole export), :23-24 (pcheck), :30-40, :37 (punsafeCoerce),
  :38-40, :42-53, :44/:50/:61 (pasConstr), :47-48/:51 (#== 1 tests), :59-77, :62-63,
  :66/:67/:69-71/:73-75/:77 (dispatch arms), :70/:74 (phead # ptail # certFields), :83-90,
  :85 (pasInt), :86-90, :88 (PCertifyingScript), :90 (perror fall-through).
- Plinth twin: sha256 recomputed →
  `aa4f39ee8e070ad857a40148bb35b882835b38fc41cbd2c9838cfaa4f6c89b25` (matches artifact
  :153-154 and LIMITATIONS karda bullet 8); twin read in full; citations :38-45, :43-44,
  :47-50 (DelegVote DRepAlwaysAbstain), :60-67 (constructor names incl. else-error :67),
  :79-81 (CertifyingScript narrowing), :83-85 (plinthCertifyingScript) all verified.
  Only the row-pinned Plutarch source is translated — true (the twin is cited, never
  rendered from).
- LIMITATIONS.md karda section: all 8 bullets + 4 uncertainties match observable reality
  (checked item by item in Classes 1-2 above; the "syntax route not run by lane" claim is
  consistent with VERIFICATION.md attributing the run to the controller).
- The in-artifact disclosure sentences (novelty :96-103; declined CU-089 alternative
  :99-103) are accurate descriptions, verified by my exhaustive kernel grep.
- No fabricated verification data: the karda gate record in VERIFICATION.md was
  reproduced exactly (below). No fake parse output, no fake hashes.

## Class 5 — License/provenance (blocking): PASS

Artifact header (:1-12) carries unit-id, corpus-row CC-0166, source-repo, commit
e21532661107…, source-path, source-sha256 (verified above), license BSD-3-Clause
(verified above), base-commit 2c2700dcc… (exists in git), date 2026-09-29, lane
`w5-cu-0166-karda`, reviewer `queued` — correct for a round-1 artifact per KRD-19(1) and
the ask's rule (queued-plus-reviewer-id is only for artifacts already through an earlier
round). SOURCE.md carries the same pins. Lane-id form is not the KRD-19(2) ideal spelling
`wave-<unit-slug>-karda`, but it is the uniform campaign practice in artifact headers
(verified: W1 CU-164 `w1-cu-0164-karda`, CU-089 `w1-cu-089-karda`; same-day same-repo W5
CU-162 `w5-cu-0162-karda`) — consistent convention, not an unexplained deviation;
coverage.jsonl does not exist in the repo to compare against (noted below).

## Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md karda section records command `dune exec karda -- check <artifact>`
(via `_build/install/default/bin/karda`), exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`karda syntax line 1, column 1-line 1, column 1: unexpected character`.
I reproduced the gate myself, exactly as the ask names it:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-166-plinth-plutarch-comparison-certifying-vo/CU-166-plinth-plutarch-comparison-certifying-vo.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Identical exit and diagnostic. (No dune build/make was run; the existing binary was used
as-is.)

## A6 determination

a6_confirmed = **true**: (a) every locked-surface form the artifact uses is
authority-sanctioned (Class 2 list above); (b) the parse failure is reproduced by me and
logged in VERIFICATION.md. The artifact qualifies for accepted-pending-route recording.

## Checks run (this session)

1. `shasum -a 256` artifact → deb5786c…2f06 (matches pin).
2. `shasum -a 256` Certifying.hs → c0506516…c026 (matches pin); file read in full.
3. `shasum -a 256` CertifyingPlinth.hs → aa4f39ee…89b25 (matches artifact/LIMITATIONS
   claim); file read in full.
4. `_build/install/default/bin/karda check <artifact>` from /Users/angerman/Projects/zw3rk/cabol
   → exit 1, diagnostic above (reproduces VERIFICATION.md).
5. Read in full: REVIEW-RUBRIC.md, sections/karda.md, locked fixture
   family_vesting_claim.karda, artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md.
6. Phase 8 authority extraction (HTML stripped) of the Karda freeze paragraph
   (lines ~1266-1271) and the tx[`validity;`from] view paragraph (lines ~975-982).
7. Catalogue row CC-0166 (catalogue/tables/contract_catalogue.jsonl:166); repo cabal
   license field (plinth-plutarch-paper-code.cabal:5); W5-selection.md CU-166 entries.
8. Precedent verification: CU-084 (no-export + amounts kernel + `0<>`/`+/`/`>=`), CU-060
   (`=` equality :141, scalar `&` :160, kernel tails, net-relation wording), CU-089
   (bounds-by-parameter kernel :78), CU-162 (W5 sibling no-export, lane id, constant-arm
   recording), CU-164 (W1 sibling header/lane), CU-201 (no-export, no kernel); grep of
   all no-export kernels' signatures and of all `{[tx` lambdas (all combinator policies).
9. `git log -1 2c2700dcc…` (base commit exists).
10. Full non-comment code-surface enumeration of the artifact (two kernels only).

## What I did NOT check

- The sibling-language artifacts (.abas/.cabol/.clog/.pascard) and their SOURCE.md /
  LIMITATIONS.md claims — out of scope for this karda cell; cited only where they
  corroborate the karda record.
- test/Certifying/Test/Certifying.hs driver citations (:75-81, :99-143, :156) — used by
  sibling lanes, not load-bearing for the karda artifact (its only off-row citation, the
  Plinth twin, was verified).
- No dune/make build of any kind (forbidden by the ask); the karda check binary was used
  as found.
- coverage.jsonl / units.jsonl lane-id conformance: no such ledger files exist under
  lode/ at this time (`find lode -name coverage.jsonl -o -name units.jsonl` → nothing);
  lane convention was verified against accepted artifact headers instead.
- The controller-level "70/70 provenance_ok" claim in SOURCE.md (not re-auditable here
  beyond my own hash verifications, which passed).
- The cardalog section's "0 occurrences across 112 artifacts" census (other lane's claim).

## Findings

- F-1 (non-blocking observation, class 3): artifact :19 "datum-position argument" — the
  certifying script's first PData slot is conventionally the redeemer (sibling lanes say
  redeemer). Comment gloss only; no policy impact; no correction required for acceptance.
- No blocking findings in any of the six classes.

**Verdict: ACCEPT** — zero blocking findings; record as accepted-pending-route (A6
satisfied, route rejects the locked surface).
