# W7 round-1 senior review — CU-127-muesliswap-order-book-contracts x pascard

**Verdict: ACCEPT** (a6_confirmed = true)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.pascard`
- Artifact sha256 (verified by me, `shasum -a 256`): `054caa86c486c8a5ce63a5688b30dc8287bd96dd54716106775e13ce7d9fae2b` — matches the ask and the coverage row.
- Corpus source of record: `repositories/MuesliSwapTeam/muesliswap-cardano-contracts/bdd5b2f34469/order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs`, sha256 verified by me: `96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748` — matches the expected pin. Read in full (183 lines).
- Reviewer identity: model **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution direction (CLAUDE.md); date 2026-09-30 (review executed 2026-10-02 session); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 r1 (campaign T-21). Reviewer is not the author lane (`w7-cu-0127-pascard`).
- Zero findings in all six rubric classes. Non-blocking observations listed at the end.

---

## Class 1 — Fidelity (blocking): PASS

Every policy-bearing element of `OrderValidator.hs` is either expressed or recorded as a gap with an accurate source-line citation. All citations below were checked against my full read of the source.

Expressed:

- **Redeemer dispatch** — source `case redeemer of` (:86) → artifact `case Context.Redeemer of` (.pascard:115), two arms in source constructor order.
- **CancelOrder leg (exact)** — source :87-88 `traceIfFalse "…" checkSig` with `checkSig = txSignedBy info (oCreator order)` (:148-149) → artifact :117 `require Context.Tx.SignedBy(Datum.creator);`. Identical condition (creator signature); the datum field `creator` carries `oCreator` through the disclosed flattening. Trace string dropped and recorded (PAS-07; no reject channel exists — grep-verified claim of the style guide, and `reject` appears in no FC example I read).
- **Redeemer ABI, no shift** — source `data OrderAction = CancelOrder | FullMatch` (:67) + `unstableMakeIsData` (:69) pins CancelOrder=Constr 0, FullMatch=Constr 1 → artifact :113 `type OrderAction = (CancelOrder, FullMatch);` in the same order (PAS-18).
- **Purpose preserved** — source is a typed V1 spend validator (`ValidatorTypes OrderScript` :79-82, `wrapValidator` :164-165) → `purpose spending` (:pascard:108, header :9). Not swapped.

Dropped (each recorded in header :51-73 AND `LIMITATIONS.md` pascard section :21-25, citations verified accurate):

- `getsAtLeastValue (oCreator order) (orderedValue <> lovelaceValueOf 1500000)` (:143-144) — Value.singleton (:100-102) union + geq; surface has no Value ops (PAS-15(12)) and the payment predicate takes a lovelace Integer only — I read `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard:19`: `ValuePaidToAtLeast(Datum.beneficiary, Datum.minimum)` with `minimum: Integer`.
- `getsValue` output scan/sum with `resolvePubKeyHash (toPubKeyHash (txOutAddress o'))` (:108-118) — list summation + address→pkh resolution, both below surface.
- Own-input conservation `inputValueFromScript geq orderedValue <> ownInValue <> lovelaceValueOf 1500000` (:145-146), incl. `isOwnScriptInput` (:124-129), `scriptAddress` (:120-122), `ownInValue` (:104-106), `inputValueFromScript` (:131-136).
- `twoParties` exactly-two own-script-input pattern `[_,_]` (:151-156) — input counting.
- Source-pinned literal `1500000` (:144 and :146 — both verified present in source) recorded, not instantiated; `license`-style fabrication absent. The only hex literal in the artifact is the 56-zero placeholder (verified by extraction: one literal, length 56), disclosed as PAS-21(3) instantiation placeholder, not a source value. Source pins no literal key hash — verified by my read.
- All four trace/error strings (:88, :90, :91, :111) recorded verbatim in header :89-92 and LIMITATIONS :27.

**Posture (PAS-19) judged correct:** FullMatch is load-bearing (authorizes consuming the order UTxO and paying out its contents), so documented fail-open (rung c) is barred; the branch fails closed (rung b) via `require Context.Tx.SignedBy(nobody)` (:121) — the mechanism of accepted CU-103 (w4-r2 ACCEPT; on-disk CU-103 `.pascard:137,142-156` uses the identical const + per-branch SignedBy(nobody) form). The stated reason a partial expression was barred is sound: a lovelace-only `ValuePaidToAtLeast` fragment would accept matches paying only the 1.5-ADA floor without the ordered asset — strictly weaker than the source. LIMITATIONS :32 records this reasoning.

**Datum ABI narrowing judged as a recorded gap, per the rubric:** source nests `OrderDatum = Constr 0 [Order]`, `Order = Constr 0 [oCreator, oBuyCurrency, oBuyToken, oBuyAmount]` (:48-53, :72-74, unstableMakeIsData :64, :76); the artifact declares flat `OrderDatum record creator: PaymentKeyHash` (.pascard:110-112) — the one field the expressible guard consumes; disclosed in header :75-86 and LIMITATIONS :26 with the fail-closed-on-decode consequence. The consumed-field convention is a genuine accepted precedent: CU-116 pascard (W3 r1 ACCEPT) declares only `signer` out of Registration's three source fields (on-disk `CU-116-…pascard:85-92`). `oBuyCurrency`/`oBuyToken` have no declarable field type (PAS-04/PAS-15(10): evidenced field types are PaymentKeyHash and Integer only) — verified against FC01/FC05/FC07 field types I read.

**Net acceptance relation claim verified:** CancelOrder = same creator-signature condition (neither weaker nor stronger); FullMatch accepts nothing (56-zero hash unsignable — accepted CU-103/CU-114/CU-062/CU-128 mechanism); overall subset of the source's acceptance set, no class loosened. Correct.

**"No validity-interval, mint, or deadline constraint exists in the source and none was added" (LIMITATIONS :30) — verified** by grep of the source for valid/mint/deadline/time: only identifier substrings (`mkOrderValidator`, `mkTypedValidator`), no `txInfoValidTimeRange`/mint logic. True.

## Class 2 — Surface legality (blocking): PASS

Every construct is sanctioned by the style guide's two evidence registers; none invented; no cross-language leakage; no old-register hybridization (no `plutus v3` era clause, no `uses`, no `var`/`as` casts):

- Shell = PAS-17 shell 2 exactly (`program N; / params Context / purpose spending / const / type / begin … end.`) — accepted-pilot arrangement (CU-019 `.pascard:37-41` read on disk; CU-112 `.pascard:45-52`) and the W7 sibling form (CU-114 `.pascard:144-151`, CU-062 `.pascard:146-150`, CU-128 `.pascard:182-187`), with the same `const` → datum record → action enum order as CU-114.
- `const nobody: PaymentKeyHash = "<56 zero hex>";` — PAS-08 const form / PAS-21(3) disclosed placeholder (CU-019:40 identical).
- `type OrderDatum record creator: PaymentKeyHash; end;` — FC01 `claim.pascard:3-6` form.
- `type OrderAction = (CancelOrder, FullMatch);` — FC05 `vault.pascard:13` form.
- `case Context.Redeemer of` with bare-label arms and exact PAS-06 punctuation (non-final `end;`, final bare `end`, case bare `end`, program `end.`) — byte-pattern-identical to FC05 `vault.pascard:15-27`.
- `require Context.Tx.SignedBy(Datum.creator);` — FC01 `claim.pascard:8`; bare `accept` — FC01:10.

The artifact parses clean on the route (expected for a route-register artifact); per the task's A3 law I judged sanction, not route acceptance — all forms above are sanctioned, so parsed-clean here is consistent, not old-register residue.

## Class 3 — Idiomaticity (quality): PASS

Reads exactly like the canonical FC05 vault shape with the accepted CU-103 fail-closed idiom. Naming per PAS-14: PascalCase program name derived from the unit slug (`MuesliswapOrderBookContracts`, wave-consistent with CU-128's `MuesliswapPoolContracts`), PascalCase type names preserving source names (`OrderDatum`, `OrderAction`), lowercase field (`creator`) and lowercase typed const (`nobody`), lowercase keywords, two/four-space indent matching FC05/CU-103/CU-128. Purpose stated in the header (PAS-03/A9). No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## Class 4 — Honesty (blocking): PASS

- `SOURCE.md`: every field cross-checked against `corpus-idiomatic/cardano-2026-08-29/units.jsonl` row CU-127 (read-only) — unit id, CC-0127, repo, commit, path, source sha256, license `unknown`, W7 wave, purpose spending all match. The W7 user-ruling promotion is disclosed ("empty corpus record — user promotion 2026-09-30"), matching units.jsonl's reason/notes.
- `LIMITATIONS.md` pascard section: every claim I could test is true — dropped legs verified above; net-relation statement present and correct (PAS-19 requirement); placeholder disclosed; "Parse gate not run — the ask bars this lane from parsers/builds" honestly discloses that the lane itself did not run the parse (the controller re-gate did, per VERIFICATION.md).
- `VERIFICATION.md`: parse record reproduced exactly by me (below). No overstated fidelity, no fake verification data, no missing limitations.

## Class 5 — License/provenance (blocking): PASS

All 12 header fields present at the file top in canonical token order (unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose, base-commit, date, lane, reviewer) — the order matches the PAS-02 field enumeration and is identical across the four post-gate-fix W7 siblings I read (CU-114, CU-062, CU-128 headers, CU-127). Every value matches units.jsonl. License recorded verbatim `unknown` per the W7 user-ruling disclosure duty — judged as disclosure, correct. `reviewer: queued (…)` is correct for a round-1 artifact (no reviewer id — that is added only after an earlier round). Lane `w7-cu-0127-pascard` matches coverage.jsonl exactly.

## Class 6 — Parse evidence (blocking): PASS

`VERIFICATION.md` pascard section records: exit 0, mechanical state parsed-clean (controller re-gate 2026-09-30), first diagnostic `name: MuesliswapOrderBookContracts`. **I reproduced it**:

```
$ _build/install/default/bin/pascard parse /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.pascard
name: MuesliswapOrderBookContracts
params: [Context]
body: [case]
EXIT=0
```

Exit 0 and first diagnostic match the record exactly.

## Controller gate-fix audit (disclosed comment-position fix)

On-disk bytes equal HEAD commit 0851e64b7 (`git show HEAD:<artifact> | shasum -a 256` → same digest; `git diff HEAD --stat` on the unit dir → empty). The 12-key block sits at the file top in canonical order with a single comment terminator at the prose end (.pascard:103); the comment is well-formed and the file parses clean. All 12 key values match units.jsonl individually (verified field-by-field). The prose banner and expressible-subset discussion are intact and every source-line citation in them checks out against the source. **No finding introduced or masked by the edit was detected.** The pre-fix bytes are not recoverable from git (the file has exactly one commit), so a byte-diff of pre/post fix was not possible; the audit rests on final-bytes conformance, registry-value verification, and parse reproduction — all recorded above.

## A6 determination

a6_confirmed = **true**: every form the artifact uses is authority-sanctioned (FC00–FC07 examples read directly, PAS-17 shell 2, PAS-21(3) placeholder const), and the mechanical gate was reproduced by me (parsed-clean, exit 0 — no failure to log).

## Checks run (all executed this session)

1. `shasum -a 256` on the artifact → `054caa86…d9fae2b` (matches ask + coverage row).
2. `shasum -a 256` on the corpus source → `96677cc0…5fc68748` (matches expected pin); read the source in full (183 lines).
3. `_build/install/default/bin/pascard parse <artifact>` from repo root → exit 0, first diagnostic `name: MuesliswapOrderBookContracts` (reproduces VERIFICATION.md).
4. Read in full: artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/pascard.md`, locked fixture `test/family/locked_fc01/family_vesting_claim.pascard`, FC01-claim/FC05-vault/FC07-port canonical examples.
5. On-disk precedent reads: CU-103, CU-116, CU-112, CU-128, CU-114, CU-062 pascard artifacts (shell shape, const/enum/case forms, header key blocks).
6. Read-only ledger reads: `units.jsonl` CU-127 row, `coverage.jsonl` CU-127×pascard row, `review-log.jsonl` verdicts for CU-103/CU-105/CU-110/CU-112/CU-116 pascard (all cited precedents confirmed ACCEPT).
7. `git show HEAD:<artifact> | shasum -a 256` + `git diff HEAD --stat` → on-disk == HEAD; `git log --oneline --all -- <artifact>` → single commit 0851e64b7.
8. Literal extraction: exactly one hex literal in the artifact, length 56, all zeros.
9. Grep of source for valid/mint/deadline/time → no such constraints (LIMITATIONS :30 claim true).

## What I did NOT check

- No byte-diff against the pre-controller-fix artifact: the pre-fix bytes are not in git history (single commit), so the fix audit is final-bytes conformance, not a diff.
- The four sibling-language artifacts of the unit (cabol/adabasic/karda/cardalog) and their parse gates were not re-run — out of scope for this per-artifact review; their VERIFICATION.md entries were read only as context.
- I did not verify the internal truth of CU-128's own header claims beyond its on-disk shape (CU-128 is an unaccepted same-wave sibling; the CU-127 mechanism does not rest on it — it rests on accepted CU-103, verified).
- The underlying license question is settled by the user (2026-09-30) and was not re-litigated; only the disclosure was judged.
- No dune build/make was run (forbidden by the ask); the parse binary was used as found.

## Non-blocking observations (recorded, no action required)

1. `units.jsonl` notes say the "license caveat travels in the artifact provenance header"; the header carries `license: unknown` verbatim, which satisfies the disclosure as the task frames it. The sibling-repo GPL-3.0 caution itself lives in units.jsonl only, not in the header — noted in case the controller wants the caveat wording to travel too.
2. SOURCE.md's "Provenance verified by lane: yes" for pascard is not narrated in the pascard section of LIMITATIONS.md (unlike the adabasic/cardalog sections, which record their sha runs). The recorded value is independently verified correct (check 2), so no honesty issue.
3. CU-114/CU-062/CU-128 are cited in the header as W7 siblings sharing the fail-closed posture; they are same-wave and not yet accepted. The posture's authority chain rests on accepted CU-103 (w4-r2 ACCEPT) and PAS-19(b), which I verified independently — the sibling citations are corroboration, not the basis.
