# W7 r1 senior review — CU-134-plutus-scaffold × pascard

- **Verdict: ACCEPT** (a6_confirmed = true; artifact parsed-clean on the current route)
- **Reviewer identity:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  date 2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`;
  W7 review round 1 (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.pascard`
  — sha256 `6787aba78a90d7fc90efae3ffccc4884d59ecc11c68f8ff66ede1d0dd4310bd5` (verified by me, matches ask and coverage.jsonl).
- **Source of record:** `repositories/mlabs-haskell/the-plutus-scaffold/26ff37dca7a5/onchain/src/Plutarch/ExampleContracts.hs`
  — sha256 `82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b` (verified by me; read in full, 104 lines).

## Six-class scoring

### 1. Fidelity — PASS

The rendered subject is `nftMp` (source :20-32); the other three exports are dropped
alternatives, each with a per-export reason in the header banner (artifact :61-69) and
LIMITATIONS.md (pascard §). Judged per the rubric's dual/multi-purpose rule: the recording
is honest and complete.

- Mint-quantity leg `PValue.pvalueOf # mint # ownSym # tn #== 1` (source :30-31) is rendered
  by `require Context.Tx.MintsExactlyOne();` (artifact :80). I verified the substrate
  semantics at `src/backend/residual_sc_fragment.ml:1700-1714` (doc comment): own-symbol
  projected from ScriptInfo, exactly one TokenName at quantity exactly one, unrelated
  policies skipped, second own-policy entry rejected rather than merged — the citation in
  the header (:42) is accurate.
- Ref-consumption leg `pguardC "UTxO not consumed"` (source :27-29) is dropped, disclosed
  (artifact :46-50, LIMITATIONS pascard bullet 2). The stated ground verifies:
  `Context.Tx.AuthoritySpent` binds only frozen literal arguments —
  `src/pascard/v2_teaching_core.ml:211` (`V2_authority_spent { tx_id; index; _ } -> Ok
  (Authority (tx_id, index))` from parsed tokens), the authority-leg doc at
  `residual_sc_fragment.ml:1936-1949` ("the frozen authority reference"), and FC04's own
  literal form (`examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard:5`).
  Pinning a concrete anchor the source parameterizes would fabricate policy — accepted
  PAS-19 rung-(a) reasoning, consistent with the accepted CU-108 pascard precedent
  (same refusal, same rationale; coverage.jsonl: CU-108 pascard `ACCEPT (W3 round 2, FINAL)`).
- Net acceptance relation "neither weaker nor stronger" (artifact :53-58, LIMITATIONS
  bullet 4): I re-derived both axes independently — weaker on the ref axis (source demands
  `ref ∈ inputs`, artifact does not check), stronger on own-policy name cardinality (source
  `pvalueOf(ownSym, tn) == 1` permits co-minting a second own-policy name; the artifact
  rejects it per residual_sc_fragment.ml:1707-1708). The stated relation is correct.
- Parameter drops (ignored PScriptHash, `ref`, `tn`; source :20-21) disclosed with the
  PAS-21(3) no-datum-on-a-minting-endpoint ground (artifact :50-53) — correct; a minting
  endpoint carries redeemer + context only.
- `pguardC` failure messages dropped — PAS-15(4): no reject channel exists on this surface
  (grep-verified by the style guide; the artifact contains no `reject`).
- Purpose never swapped: source `nftMp :: … :--> PMintingPolicy` stays `purpose minting`;
  the source's incomplete `PMinting` pmatch (source :24) corresponds to the artifact's
  minting-purpose boundary (non-minting invocations never reach it).
- The source's own security warning (:61-65) is carried into the header (:23-25) — good.
- mkSimpleMP non-render analysis (:64-69) checks out: both branch guards are mint-quantity
  sign checks (:50-51 `#> 0`, :53-54 `#< 0`); no mint-value accessor exists (PAS-11), no
  evidenced comparison beyond `>=` (PAS-15(11)), no Value form (PAS-15(12)) — fail-open
  bare accepts would be the only spelling, correctly refused. mkPasswordValidator:
  sha3_256 is a non-evidenced hash family (PAS-13 DON'T names it explicitly).
  alwaysSucceeds: exact behavior is the bare accept; not rendering a second accept-story
  for a scaffold smoke-test export is the PAS-20 discipline, disclosed.

No silent simplification found. No policy-bearing literal, branch, operator or state
transition of the rendered subject is missing without a limitations entry.

### 2. Surface legality — PASS

- Body is the FC04 route-register idiom verbatim in clause order:
  `program PlutusScaffold; / params Context / purpose minting / begin /
  require Context.Tx.MintsExactlyOne(); / accept end.` — exactly
  `FC04-nft-mint-one-shot/pascard/port.pascard:1-8` minus the AuthoritySpent guard, and
  PAS-17 shell 2 (params-before-purpose, no era clause).
- `MintsExactlyOne` is enrolled on Minting purpose only
  (`src/pascard/v2_teaching_core.ml:701-703`: "[MintsExactlyOne] is enrolled on Minting
  purpose only"); the artifact declares `purpose minting`. Match.
- Comment form is the sanctioned `(** … *)` (PAS-02); no `--`/`#`/Javadoc forms.
- Grep of the artifact for unsanctioned forms (`reject`, `uses`, `plutus v3`, `unit`,
  `interface`, `validator`, `data record/variant`, `for`, `while`, `function`,
  `procedure`) matched comment prose only, never code. Non-ASCII is em-dash in comment
  prose only. No cross-language leakage, no invented syntax, no pseudo-imports.

### 3. Idiomaticity — PASS (one non-blocking nit)

- Reads exactly like the canonical FC04 example and the accepted CU-108 precedent
  (identical body shape: `require Context.Tx.MintsExactlyOne(); accept`).
- Naming per PAS-14: `PlutusScaffold` derived from the unit slug, PascalCase; lowercase
  keywords; one `program` per file.
- **Nit (non-blocking, wave-wide):** the purpose key reads "selection disclosed **above**"
  (artifact :9) but the controller's r1 gate fix moved the prose banner **below** the key
  block, so the disclosure now sits below. The pointer is stale post-fix. It is identical
  in sibling fixed cells (CU-043 `.pascard` purpose key: "disclosed above"), i.e. a
  systematic artifact of the disclosed comment-position fix, cosmetic only — the full
  selection disclosure is present in the same comment block (:26-31). Recorded for the
  controller; does not drive a revise round on its own.

### 4. Honesty — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md (pascard sections) audited:

- Substrate line citations verified at the exact lines (1700-1714; 1936-1949;
  v2_teaching_core.ml 211, 701-703) — see class 1 and 2 above.
- LIMITATIONS honestly states the lane did NOT run the parse gate ("that is expectation,
  not an executed check") — and the controller's re-gate record plus my own reproduction
  confirm the expectation. No fake lane-level verification data.
- License recorded verbatim `unknown`; LIMITATIONS flags the empty corpus record and asks
  the controller to confirm the user ruling covers CU-134 — honest, never upgraded.
  units.jsonl row CC-0134 carries `license: "unknown"` and the W7-makeup-selection.md:55
  entry "empty record — promoted" — the disclosure matches the record of record.
- Subject-reconciliation uncertainty (sibling languages chose different subjects) is
  flagged for the controller rather than papered over.
- Companion nit (non-blocking): SOURCE.md's "Purpose (header)" line is a light paraphrase
  of the artifact's purpose token, not a verbatim quote (it enumerates the four exports by
  name; the artifact's purpose token says "selection disclosed above"). Substance
  identical; SOURCE.md is a controller-assembled companion, and the artifact banner does
  enumerate all four exports with line numbers (:17-31).

No overstated fidelity, no missing limitation, no fabricated verification data.

### 5. License / provenance — PASS

All 12 A1 keys present at the file top in canonical order (artifact :1-13): unit-id,
corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose,
base-commit, date, lane, reviewer. Values verified against the record of record
(`corpus-idiomatic/cardano-2026-08-29/units.jsonl`, contract CC-0134): repo, commit,
path, source sha256 (re-hashed by me), license `unknown` verbatim, category, promotion
reason. Lane `w7-cu-0134-pascard` and date `2026-09-30` match the coverage.jsonl row.
Reviewer field reads `queued (…)` — correct for a first-round artifact (PAS-21(1); the
reviewer id is filled only by the controller after ACCEPT). Header layout matches the
wave-wide post-fix convention (CU-043 identical layout).

### 6. Parse evidence — PASS (reproduced)

VERIFICATION.md (pascard §) records: command `dune exec pascard -- parse <artifact>`
(via `_build/install/default/bin/pascard`), exit 0, parsed-clean (controller re-gate
2026-09-30), diagnostic `name: PlutusScaffold`. I reproduced it myself:

```
$ _build/install/default/bin/pascard parse \
    examples/corpus-idiomatic/cardano-2026-08-29/CU-134-plutus-scaffold/CU-134-plutus-scaffold.pascard
name: PlutusScaffold
params: [Context]
body: [require; accept]
EXIT=0
```

First diagnostic line `name: PlutusScaffold`, exit 0 — exact match with the recorded
gate. No unlogged failure.

## A6 determination

**a6_confirmed = true.** Every form the artifact uses is authority-sanctioned (FC04
route-register idiom; PAS-17 shell 2; PAS-11 mint guard; PAS-02 comment form) and there
is no parse failure to reproduce — the artifact parses clean on the current route and I
reproduced the clean parse myself.

## Controller gate-fix audit (disclosed edit)

The disclosed fix (12-key provenance block moved from after the prose banner to the file
top, canonical order, terminator relocated to the prose end) — verified against final
bytes: keys at :1-13 in canonical order, prose banner :15-73, terminator `*)` at :73.
Values match units.jsonl/coverage.jsonl records; on-disk digest equals the coverage row's
re-taken `artifact_sha256`; the parse result is comment-position-invariant and my
reproduction matches the recorded post-fix gate. Nothing was masked by the edit; the only
detectable artifact of it is the wave-wide stale "disclosed above" pointer (nit, class 3).
The fix preserves the lane's expressed records.

## Checks run

1. `shasum -a 256` on artifact and corpus source — both match the ask's expected digests.
2. Read corpus source `ExampleContracts.hs` in full (104 lines).
3. `_build/install/default/bin/pascard parse <artifact>` from repo root — exit 0,
   `name: PlutusScaffold` (recorded above).
4. Read rubric, pascard style guide, FC04 exemplar, CU-108 accepted precedent artifact.
5. Read `src/backend/residual_sc_fragment.ml:1690-1729` and `:1928-1949`;
   `src/pascard/v2_teaching_core.ml:205-213` and `:694-707` — semantic-citation audit.
6. units.jsonl CC-0134 row and coverage.jsonl CU-134 rows (all five languages) —
   provenance/fix/lane audit; W7-makeup-selection.md:55.
7. Grep of artifact for unsanctioned forms and non-ASCII; header-layout comparison with
   sibling W7 cells (CU-043, CU-058 row listing).

## Not checked

- The other four languages' artifacts and parse routes of this unit (separate cells with
  their own reviews); I read only their SOURCE.md/LIMITATIONS summaries for the
  reconciliation note below.
- The pre-fix bytes of the pascard artifact (no pre-fix copy available to me; I audited
  final bytes as instructed).
- Corpus code never executed (prohibited); no dune/make builds run (prohibited; existing
  binary used).
- Units 27 W7 pascard cells beyond CU-043/CU-058 spot checks (layout convention only).

## Reconciliation note (controller item, not a per-cell defect)

Unit-level subject divergence: pascard/cabol/cardalog render nftMp (minting-capable
surfaces); adabasic/karda render the mkPasswordValidator spending entry (spending-only /
no-minting-cominator surfaces), each disclosure internally consistent. Per the review
instructions this is a controller reconciliation item under PAS-20's keep-consistent
rule — flagged, not scored against this cell.
