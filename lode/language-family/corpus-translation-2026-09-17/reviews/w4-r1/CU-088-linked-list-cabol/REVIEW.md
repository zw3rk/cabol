# Senior review — W4 round 1 — CU-088-linked-list x cabol

**Verdict: REVISE** (one blocking finding with an exact, small correction; plus one
minor honesty-class citation correction. No fabricated evidence found — REJECT is
not warranted.)

**a6_confirmed: false (this round).** The route rejection itself is at a sanctioned
locked form and was reproduced and logged by me (below), so the artifact must NOT
be weakened to satisfy the pre-lock route. But A6's conjunction ("every
locked-surface form the artifact uses is authority-sanctioned") fails on finding
F-1: the `EVALUATE MATCHING SPENDING-DATUM WHEN CONSTR 0 (a, b)` composition
(plain `USAGE DATA` Maybe slot + payload-arity binds) is not sanctioned by LOCK,
the canonical FC set, the grammar, or any accepted artifact. After F-1 is fixed, a
later round can confirm A6.

- Reviewer: GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 direction after the
  Kimi allowance was exhausted (fourth substitution, CLAUDE.md).
- Date: 2026-09-28. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
  W4 review round 1 (campaign plan T-21).
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.cabol`
  (sha256 `5635e063bedad8e4829e53d2e9e3bd51a7ef004ed6b97996134a7e4d888218ba` —
  re-hashed by me, matches the ask).
- Source of record: `…/repositories/Anastasia-Labs/aiken-design-patterns/dab059406035/lib/aiken-design-patterns/linked-list.ak`
  (sha256 `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095` —
  re-hashed by me, matches the ask; read IN FULL, 2023 lines, read-only, never
  executed).
- Authorities used: REVIEW-RUBRIC.md; `sections/cabol.md` (CBL-01..CBL-30); LOCK
  `test/family/locked_fc01/family_vesting_claim.cabol` (sha256 re-verified =
  `e04afa5e…`, the style-guide pin); the canonical FC00–FC07 shapes as quoted in
  the style guide and `docs/family-site/portfolio.html`; the base-commit compiler
  CALL registry in `src/cps/transform.ml` / `transform_v3_helpers.ml`; accepted
  precedents CU-017 (pilot r2 ACCEPT), CU-084 (pilot r2 ACCEPT), CU-053, CU-092,
  CU-213 (all W3 round 2 FINAL ACCEPT — verified in `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`,
  read-only).

---

## Part 1 — Blocking finding

### F-1 (class 1 fidelity + class 2 surface legality): the update arm's Element
decode binds through the `Maybe Datum` wrapper at the wrong level

**Where.** `CU-088-linked-list.cabol:277` declares the spending datum slot as

```
             03 SPENDING-DATUM USAGE DATA.
```

and `:344-345` matches it with a two-field pattern:

```
           EVALUATE MATCHING SPENDING-DATUM
               WHEN CONSTR 0 (WS-ELEM-DATA, WS-ELEM-LINK)
```

The downstream code proves the intent is the ELEMENT envelope's two fields:
`CALL "data-constr-tag" USING WS-ELEM-DATA RETURNING WS-IN-ROLE-TAG` (`:350-351`,
expects Root=0/Node=1 per source 470-473) and `CALL "data-equals" USING
WS-ELEM-LINK WS-CONT-LINK` (`:367-369`, the Link). But `SPENDING-DATUM` is the
third field of `SpendingScript = Constr 1 [TxOutRef, Maybe Datum]` — a
**Maybe-wrapped** slot, and the artifact's own banner says so (`:269-276`: "Maybe:
Just = Constr 0 [Element] | Nothing = Constr 1 [] … The payload is the Element
envelope Constr 0 [ElementData, Link]"). `Just` has **one** field; the two binds
are the payload's arity, one level down.

**The sanctioned semantics, from the authorities and accepted precedents:**

- LOCK `:33-43`: the same slot is declared `USAGE DATA TAG 0 OPTIONAL.` —
  `OPTIONAL` is what declares the Maybe, and the payload's fields are the 04
  children (`IF VESTING-DATUM IS NOT OMITTED` tests Nothing, `:47`).
- CU-213 (W3 r2 FINAL ACCEPT), the closest structural precedent — spending
  validator, plain `03 STATE-DATUM USAGE DATA.` — matches `WHEN CONSTR 0
  (WS-STATE-PAYLOAD)` with **one** bind: Constr 0 is the `Just` wrapper and the
  single bind is its payload, then `data-constr-tag` dispatches inside
  (`CU-213…cabol:405-416`). Its banner comment states the level explicitly
  ("Maybe state: Just = Constr 0 [payload] | Nothing = Constr 1 []").
- CU-048 (accepted), banner `:163-166`: "OPTIONAL = Nothing | Just TradeDatum;
  the payload is itself a sum type … EVALUATE MATCHING dispatches the arm (CU-017
  precedent)" — `03 TRADE-DATUM USAGE DATA OPTIONAL.` + `WHEN CONSTR 1 (BD-OWNER,
  BD-REQUESTED-OPTION)` = payload-arity binds **under OPTIONAL**. CU-017 (pilot
  ACCEPT) is the same convention (`:109`, `:117`, `:141-142`); so are CU-142,
  CU-150, CU-153, CU-225 (surveyed below).
- Every other multi-bind match in the corpus is on a value already at payload
  level (a WS bind target or a read-probe result), never on the raw Maybe slot.

I ran a binder-count survey over all corpus `.cabol` artifacts (script: for each
`EVALUATE MATCHING <non-redeemer subject>`, first `WHEN CONSTR n (…)`, bind count
vs the subject's declaration). Output (excerpt):

```
CU-017…: ESCROW-DATUM  WHEN CONSTR 0 binds=2 decl=03 ESCROW-DATUM USAGE DATA OPTIONAL.
CU-048…: TRADE-DATUM   WHEN CONSTR 1 binds=2 decl=03 TRADE-DATUM  USAGE DATA OPTIONAL.
CU-142…: GAME-STATE    WHEN CONSTR 0 binds=3 decl=03 GAME-STATE   USAGE DATA OPTIONAL.
CU-150…: BANK-STATE    WHEN CONSTR 0 binds=2 decl=03 BANK-STATE   USAGE DATA OPTIONAL.
CU-213…: STATE-DATUM   WHEN CONSTR 0 binds=1 decl=03 STATE-DATUM  USAGE DATA.
CU-088…: SPENDING-DATUM WHEN CONSTR 0 binds=2 decl=03 SPENDING-DATUM USAGE DATA.
```

CU-088 is the only artifact in the corpus that binds payload arity on a
plain-`USAGE DATA` Maybe slot. It fits neither sanctioned branch (OPTIONAL →
payload-level binds; plain → wrapper-level arity).

**Fidelity consequence.** The source's decode is `expect Element { data:
elem_data, link: elem_link }` at `linked-list.ak:1253` — the update arm's entry
leg. Under the accepted binder semantics the WHEN arm as written cannot bind
`(WS-ELEM-DATA, WS-ELEM-LINK)` from `Just`'s single field: either the arm never
matches (the update arm then rejects every element datum — dead arm, net
acceptance silently much weaker than the banner's claim) or the binding is
partial/undefined. Either way the banner's step-3 claim (`:340-343`: "must decode
as Element … Nothing, a missing datum, or any other shape rejects") and the net
acceptance claim (`:177-192`: "exact on … the Element decode with Nothing
rejection, role preservation, link preservation") are overstated for the code as
written. This is an error of level, not of recording — the banner documents both
wire levels accurately and the LIMITATIONS flag the locked LINKAGE forms as
compiler-unverified — so I class the honesty dimension inside F-1 (correct the
claim with the fix) rather than as a standalone class-4 REJECT.

**Exact corrections (either shape is sanctioned; pick one and say so in the
banner):**

(a) CU-017/CU-048 convention — change `:277` to

```
             03 SPENDING-DATUM USAGE DATA OPTIONAL.
```

keep `WHEN CONSTR 0 (WS-ELEM-DATA, WS-ELEM-LINK)` (now correctly the Element
payload `Constr 0 [ElementData, Link]`, two fields), and reject `Nothing`
explicitly the CU-017 way — `IF SPENDING-DATUM IS NOT OMITTED` guard before the
EVALUATE (`CU-017…cabol:117`) — stating in the banner which mechanism rejects
Nothing (guard vs `WHEN OTHER "ELEMENT DATUM IS REQUIRED"`).

(b) CU-213 peel style — keep plain `USAGE DATA`; bind Just's one payload then peel:

```
           EVALUATE MATCHING SPENDING-DATUM
               WHEN CONSTR 0 (WS-ELEM)
                   CALL "data-constr-field-data"
                      USING WS-ELEM 0 RETURNING WS-ELEM-DATA
                   CALL "data-constr-field-data"
                      USING WS-ELEM 1 RETURNING WS-ELEM-LINK
```

declaring `05 WS-ELEM USAGE DATA.` in `01 WS-BINDS` (`data-constr-field-data` is
attested at `CU-213…cabol:489-492`); the rest of the arm is unchanged.

In both cases update the banner (`:269-276`, `:340-343`) and the LIMITATIONS cabol
section to name the level actually matched.

---

## Part 2 — Non-blocking finding

### F-2 (class 4, minor): LIMITATIONS attestation citation over-claims

`LIMITATIONS.md:23` (cabol lane uncertainties): "INSPECT-on-mint with a WS policy
identifier and EVALUATE MATCHING inside a PERFORMed paragraph are attested in
accepted-pending-review W3 artifacts (CU-092, CU-213)". I checked each part:

- `grep -rn -A1 "FOR ANY ASSET" …/*/*.cabol | grep "OF "` → all seven prior uses
  are `OF CURRENT-POLICY-ID.` (CU-020 ×2, CU-092, CU-108, CU-201, CU-203, CU-227);
  **no** artifact uses `FOR ANY ASSET OF WS-…`. CU-088 is the first — legal (the
  grammar sanctions `FOR ( <identifier> | ANY ASSET OF <identifier> | ALL
  <identifier> )`, `docs/CABOL - Formal Grammar Specification.md:147`) and forced
  (a spending validator gating on a foreign policy has no `CURRENT-POLICY-ID`,
  which is minting-bound per `CU-092…cabol:158-165`), but it is not "attested" in
  CU-092.
- `grep -c INSPECT CU-213…cabol` → `0`: CU-213 attests neither INSPECT-on-mint nor
  a WS policy identifier.
- EVALUATE MATCHING inside a PERFORMed paragraph is attested in **CU-017**
  (VALIDATE-DEPOSIT/CANCEL/COMPLETE at `:141/:154/:175`, PERFORMed from `:118-127`),
  not in CU-092/CU-213.

Correction for the revise lane: restate the sentence with the accurate citations —
INSPECT-on-mint attested in CU-092 (with `CURRENT-POLICY-ID`); EVALUATE inside a
PERFORMed paragraph attested in CU-017; `FOR ANY ASSET OF <WS-identifier>` a
first use sanctioned by GRAMMAR §5:147's generic `<identifier>`, unattested by
any accepted artifact. This is citation sloppiness in a note whose function is to
flag the forms as unverified (true), not fabricated verification data — the
VERIFICATION.md gate data is genuine (reproduced below) — so it does not rise to
the class-4 REJECT of the rubric §2.

---

## Part 3 — The six rubric classes

**1. Fidelity (blocking).** One finding: F-1. Everything else traces cleanly:

- Subject selection (CBL-29): the source is a library with no validator; the
  artifact renders the library's own fixed spend-side policy — the two
  `spend_for_*` helpers the usage guideline (`linked-list.ak:33-35`) mandates as
  the only spend-script branches — as the two redeemer arms, and records the
  mint-side structural half (init 519 / deinit 575 / insert_* 648/676 / append 720
  / prepend 829 / remove 913 / fold_from_root 1067 and the exact-input scanners
  1552/1627) as a gap at a different ScriptInfo constructor (LD-C3). This is the
  rubric's sanctioned dual-purpose pattern: expressible purpose translated, other
  half honestly recorded (banner `:121-131`; LIMITATIONS cabol `:9-10`). The
  source's own split quote ("This spend/mint split is a deliberate budget
  compromise…", `linked-list.ak:36-40`) is cited verbatim and correctly.
- Structural arm = `spend_for_adding_or_removing_an_element` (`:1193-1198`):
  `INSPECT MINT-VALUE TALLYING WS-MINT-HITS FOR ANY ASSET OF WS-LIST-POLICY` +
  `IF WS-MINT-HITS IS LESS THAN 1 REJECT` (`:288-316`) is exact for
  `!(assets.tokens(tx_mint, policy) |> dict.is_empty)`, with the no-empty-token-
  maps serialization note disclosed (CU-084 note).
- Update arm legs vs `spend_for_updating_elements_data` (`:1216-1314`): mint-free
  flag `:1237` → `WS-MINT-HITS IS NOT EQUAL TO 0` reject (`:323-326`) ✓;
  index/outref selection `:1217-1219` → spending-boundary input + census==1
  first-at-script output, disclosed as stronger-and-different (banner `:160-168`,
  LIMITATIONS `:17`) ✓; role preservation `:1273-1296` → tag equality with
  Root=0/Node=1 (`:347-359`) ✓; link preservation `:1269` → `data-equals`
  (`:361-373`) ✓; root-key leg `:1277-1278` + NFT preservation `:1268` → custody
  sums ==1 both sides, disclosed as an address-keyed proxy (banner `:133-142`,
  `:396-416`; LIMITATIONS `:12-14`) ✓; node-namespace legs `:1296-1298`,
  singleton value legs `:1249-1264`, ref-script rejection `:1484`, staking
  credential `:1969`, callbacks — all recorded gaps (LIMITATIONS `:12-16`),
  matching my independent source read ✓.
- Placeholder instantiations (list policy, own script hash, root key) follow
  CBL-30(3) `VALUE SPACES` with the fail-closed posture stated per CBL-28(b)
  (banner `:73-105`, `:189-192`; LIMITATIONS `:20`) ✓.
- I spot-verified ~30 of the banner's source line citations against
  `linked-list.ak` (460-463, 470-473, 197-203, 407/422/436, 519, 575, 648, 676,
  720, 829, 913, 1067, 1193, 1216, 1237, 1253, 1266-1269, 1273-1296, 1484,
  1552, 1627, 33-40, 110-112, 125, 169-177, 186-195, 515-518, 1217-1218,
  1322-1458, 1969) — all accurate.

**2. Surface legality (blocking).** One finding: F-1's composition. Individually
every other form is sanctioned:

- `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE DATA TAG 0.` /
  `02 REDEEMER USAGE DATA.` / `02 SPENDING-INFO USAGE DATA TAG 1.` /
  `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` /
  `04 TX-INDEX USAGE INTEGER.` — LOCK `:10-11, 31, 34-37` verbatim shapes; the
  16 TxInfo FILLER/MINT-VALUE slots match LOCK's positions (mint at position 5).
- `03 MINT-VALUE USAGE DATA MAP-OF BYTESTRING TO DATA.` — CU-092 `:152`
  identical (accepted).
- `INSPECT … TALLYING … FOR ANY ASSET OF <identifier>` — GRAMMAR §5:145-147.
- All six CALL spellings are in the base-commit compiler registry: read-only
  greps in `src/cps/`: `count-tx-outputs-at-script` (`transform.ml:1397,1639`),
  `sum-input-value-at-script` (`transform.ml:1503,1813`), 
  `sum-output-value-at-script` (`transform.ml:1512,1535`; three-arg form
  documented at `transform_v3_helpers.ml:2841`), `read-output-datum-field-data`
  (`transform.ml:3392-3414`), `data-equals` (`transform.ml:3644`),
  `data-constr-tag` (`transform.ml:2893`); all six also attested in accepted
  CU-053/CU-213 with the same USING/RETURNING arities.
- `WHEN CONSTR 0 ()` / `WHEN CONSTR 1 ()` empty-binder redeemer arms — CU-092
  `:194-198` identical (accepted); nested IF/ELSE tag dispatch inside a WHEN arm —
  CU-213 `:417-431` identical.
- `01 WS-BINDS. 05 … USAGE DATA.` in WORKING-STORAGE — CU-213 `:357-359`
  identical; `PIC X(28) VALUE SPACES` placeholders — CBL-30(3), CU-084 `:50`,
  CU-213 `:234`; `PIC S9(18) USAGE COMP-5` counters, `PIC 9(2) VALUE 0` tally —
  CBL-21/CBL-22.
- CBL-01 four divisions + `END CONTRACT CU-088-LINKED-LIST.`; CBL-02 fixed
  columns (verified: col-7 `*` comments, Area A headers, LOCK-style col-11 record
  levels); CBL-04 **no** `SCRIPT-PURPOSE.` on the tagged LINKAGE with
  `* purpose: spending` in the banner; CBL-05 `COMPILER-TARGET.
  CARDANO-UPLC-V3.`; CBL-06 `PROCEDURE DIVISION USING SCRIPT-CONTEXT.`; CBL-07
  ACCEPT last, eight distinct REJECT literals; CBL-13 word relationals only;
  CBL-14/15 WHEN OTHER on both EVALUATEs; CBL-20 verb-noun paragraphs and
  unit-derived CONTRACT-ID; CBL-23 comment discipline; CBL-24 single
  self-contained file, no imports/UPLC/host code (A7 ✓). No minting FC04 forms,
  no pragma composition issue (spending artifact).

**3. Idiomaticity (quality).** No separate findings. The artifact reads like the
canonical set and the accepted W3 corpus: numbered policy-step comments, probe
idioms with census pinning, banner depth in the CU-213 style, LOCK-shaped
LINKAGE. `TX-ID`/`TX-INDEX` are declared but unreferenced — LOCK does the same
(`LOCK:36-37` unused by its CLAIM paragraph), so that is exemplar shape, not a
deviation. The two deviations that exist (WS policy identifier in the INSPECT
OF-clause; EVALUATE inside a PERFORMed paragraph) are recorded as F-2's citation
problem only — the uses themselves are grammar-legal and CU-017-precedented
respectively.

**4. Honesty (blocking).** Audited every testable claim in SOURCE.md and
LIMITATIONS.md (cabol sections):

- SOURCE.md: row id CC-0088, repo/pin/path/sha256/license/base/date/lane all
  match reality (hashes re-computed by me); "Purpose (header): spending" matches
  the artifact banner `:8`. ✓
- LIMITATIONS.md cabol `:9-21`: every gap entry corresponds to a real
  expressibility boundary I verified against the source and the style guide
  (CBL-25: no user functions/parameterized subroutines, no dynamic-count loops,
  no asset-name reads; LD-C3 one purpose per LINKAGE); the net-acceptance
  relation with the fail-closed placeholder posture is present (CBL-28). ✓
- VERIFICATION.md: reproduced exactly (Part 4). ✓
- One inaccuracy: F-2 (attestation citation). Recorded as minor; not REJECT
  material per rubric §2 (no overstated fidelity claim about the translation
 itself, no missing limitation, no fake verification data).

**5. License/provenance (blocking).** Clean. The artifact header (`:1-12`)
carries unit id, corpus row, repo, pinned commit, source path, source sha256,
license MIT, base commit, date 2026-09-28, lane `w4-cu-0088-cabol` (CBL-30(2)
unit-based form), and `reviewer: queued` — correct for a round-1 artifact (the
ask's queued-plus-reviewer-id form applies only to artifacts already through an
earlier round). MIT row license matches the corpus row; no GPL/AGPL hygiene
issue. A1/A8 ✓.

**6. Parse evidence (blocking).** Clean. VERIFICATION.md records the command,
exit 1, mechanical state `parse-rejected-route-prelock`, and the first diagnostic
line; all reproduced by me (Part 4). A5 ✓. A6 fails only on the F-1 sanction
prong (see header).

---

## Part 4 — Checks run (all executed by me in this session)

1. `shasum -a 256` on the artifact → `5635e063bedad8e4829e53d2e9e3bd51a7ef004ed6b97996134a7e4d888218ba`
   (matches ask); on the source → `987a68117c7f3d4fe49d0d5127bd18d7f9352529fcb0647111403de8d231f095`
   (matches ask). Also re-hashed LOCK (`e04afa5e…`, matches the style-guide pin)
   and the dossier inputs for SHA256SUMS.
2. Parse gate reproduced from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-088-linked-list/CU-088-linked-list.cabol`
   → **exit 1**, first diagnostic
   `examples/…/CU-088-linked-list.cabol:235:36: examples/…/CU-088-linked-list.cabol:235:36: Syntax error`
   (`Error: Unknown keyword '0'` at `01 SCRIPT-CONTEXT USAGE DATA TAG 0.`,
   `:235`). Identical failure class and column to the style guide's documented
   LOCK rejection (`10:36`, same `TAG 0` form) — matching VERIFICATION.md.
3. Full read of `linked-list.ak` (2023 lines), the artifact (419 lines), and the
   three companions; ~30 banner line-citations spot-verified against the source.
4. Binder-survey script over all 24 corpus `.cabol` artifacts (EVALUATE MATCHING
   subjects vs declarations) — output quoted in F-1.
5. `grep -rn -A1 "FOR ANY ASSET" … | grep "OF "` → 7 uses, all
   `OF CURRENT-POLICY-ID`; `grep -c INSPECT` on CU-213 → 0.
6. Read-only greps of the base-commit CALL registry in `src/cps/transform.ml`
   and `src/cps/transform_v3_helpers.ml` for all six CALL spellings (hits
   quoted in class 2).
7. Acceptance status of precedents from `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
   (read-only): CU-084 "ACCEPT (pilot round 2 …)"; CU-053, CU-092, CU-213
   "ACCEPT (W3 round 2, FINAL)".
8. Column-discipline script over the artifact (col-7 comments, Area A/B,
   LOCK-style record levels) — conforms.
9. GRAMMAR §5 productions for INSPECT/EVALUATE/PERFORM read;
   `docs/Extended-Syntax-Summary.md` data-equals section read; portfolio.html
   FC04/FC05 canonical quotations read.

## Part 5 — What I did NOT check

- The four sibling artifacts (pascard/adabasic/karda/cardalog) and the
  controller's cross-language reconciliation for CU-088 (CBL-29 consistency
  across the unit) — outside this cell's scope; the pascard/adabasic "purpose
  token" divergence is visible in SOURCE.md and is the controller's call.
- `waves/W4-selection.md` and the campaign lock/catalogue ledgers beyond the
  read-only coverage.jsonl acceptance lookups.
- Compile/runtime semantics beyond the parse gate (dune build/make are
  prohibited for me; the locked surface is pre-lock-rejected anyway), including
  the `#151` "VALUE literal narrower than PIC width" compiler note (taken on the
  style guide's CBL-30(3) record, not independently re-derived).
- The linked_list/internal.ak helpers (`authenticate_element_utxo_and_get_info_helper`,
  `is_only_mint_under_policy`, `key_fits_between`) and singular_utxo_indexer —
  imports outside the pinned source path; I verified their behavior only as
  cited at the linked-list.ak usage sites (1239-1252, 1237, 548-554 etc.).
- Whether the next wave's route (post-lock) accepts the artifact.

## Verdict restated

**REVISE** — apply F-1 (one of the two exact renderings) and F-2's citation
correction in a fresh revise lane (plan L-5; round 1 of 2 used). The artifact is
otherwise faithful, legal, honest, provenance-complete, and its parse evidence
reproduces exactly; nothing here is REJECT-grade.
