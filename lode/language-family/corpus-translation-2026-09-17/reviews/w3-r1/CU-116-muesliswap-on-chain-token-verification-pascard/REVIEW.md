# Senior review — CU-116-muesliswap-on-chain-token-verification × pascard (W3 round 1)

- **Verdict: ACCEPT** (a6_confirmed = true; the route parses the artifact clean, so this is a plain accept, not accepted-pending-route)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 direction after the Kimi allowance was exhausted (fallback law: CLAUDE.md, packet section 2)
- **Date:** 2026-09-27 (review executed 2026-09-28 session)
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- **Review round:** W3 review round 1 (campaign plan T-21)

Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.pascard`
Source of record: `MuesliSwapTeam/onchain-token-verification @ 2714c9955eff…, onchain_token_verification/contracts/token_trust.py` (read in full, 48 lines)

---

## 0. Hash verification

- Artifact sha256 (my run): `4ecaffce906f21a0c85980499dc2636f97e4b7b4e051a8b6953bf6a649be66f8` — matches the ask's expected value. Command: `shasum -a 256 <artifact>`.
- Corpus source sha256 (my run): `cffda1c914fc000e259d15f2e2910aebe729268b51d77c6b8dd29d28f7ba1ecf` — matches the ask's expected value.

## 1. Fidelity (blocking) — PASS

The source (read in full) has exactly these policy-bearing elements; each is traced or recorded:

| Source element | Disposition | Evidence |
|---|---|---|
| Spending-arm signer gate `datum.signer in ctx.tx_info.signatories` (:21-23) | **Rendered**: `require Context.Tx.SignedBy(Datum.signer)` (artifact:92) — semantically exact (membership ⇔ SignedBy) | token_trust.py:21-23; artifact:92 |
| Minting arm (:17-19) | Dropped, recorded as the disclosed dual-purpose alternative; header argues a minting rendering would be a bare fail-open accept with no declarable datum (artifact:11-25, 30-37; LIMITATIONS pascard bullet 1) | token_trust.py:17-19 |
| `assert False, "Wrong purpose"` else arm (:26-27) | Held structurally (a purpose-spending program is never invoked for minting); recorded | token_trust.py:26-27; LIMITATIONS bullet 2 |
| Output loop (:28) | Dropped, PAS-15(6) recorded | LIMITATIONS bullet 3 |
| Trusted-token-to-contract check (:32-33) incl. mint-or-burn comment rule (:29-31) | Dropped, PAS-15(11)/(12) recorded | LIMITATIONS bullet 4 |
| Own-address datum resolution + required-datum assert (:35-45) | Dropped, PAS-15(8) recorded | LIMITATIONS bullet 5 |
| Successor gate `signer in signatories or signer in mint.keys()` (:46-48) | Dropped — OR cannot be split into `require` lines (PAS-07 bans compound conditions and splitting would invert to AND), PAS-15(11)/(12) recorded | LIMITATIONS bullet 6 |
| `TOKENNAME = b"trusted"` (:12) — the source's only policy literal | Recorded in header, not instantiated (its only uses are dropped legs); CU-048/CU-051 precedent confirmed (CU-048 `.pascard:87` "not instantiated: label_length 4…"; CU-051 `.pascard:77`) | artifact:51-52; LIMITATIONS bullet 4 |
| Assert message strings | Dropped, no reject channel (PAS-07) | LIMITATIONS bullet 9 |
| Datum fields subject/metadata (:6-9) — policy-inert (source never reads them) | Not declared (field types `Token`/`Union` undeclarable — PAS-04 evidences `PaymentKeyHash`/`Integer` only); narrowing recorded with PAS-15 cites | artifact:54-57; LIMITATIONS bullet 8 |
| `_r: NoRedeemer` (:15) | No redeemer declared; acceptance redeemer-independent — recorded | artifact:58-60 |

Purpose preservation judged per the rubric's dual-purpose rule: the recording (not the gap) is judged, and it is accurate and complete — every dropped leg carries a correct source line cite (I re-checked :17-19, :21-23, :24-25, :26-27, :28, :32-33, :35-45, :46-48 against the file). The net acceptance relation ("weaker" on the spending path) is stated per PAS-19, and the datum-shape corner is disclosed as untested (LIMITATIONS:33) rather than claimed.

Datum-narrowing corner, independently checked: the route lowers `Datum.signer` positionally via the declared record's field index (`src/pascard/canonical_v2.ml:919-927` `record_datum_index` → `find 0 record.P.fields`; `canonical_v2.ml:1014`). A source-shaped three-field Registration datum therefore either fails an arity/tag check (fail-closed reject) or projects wire field 0 (`subject`, a Constr) into `SignedBy`, which fails the byte-string comparison/type check — **fail-closed in both directions, never fail-open**. The disclosed corner sentence ("if intolerant, some source-valid spends would also reject") is thus sound in both directions; no undisclosed fail-open exists.

## 2. Surface legality (blocking) — PASS

The artifact is PAS-17 **shell 2** exactly (`program N; / params Context / purpose spending / type … record … end; / begin … end.`), the sanctioned shape with accepted DO examples CU-019/CU-029/CU-041/CU-112 — I diffed it against CU-112 `.pascard:45-56` (identical arrangement). Every construct is in a sanctioned register:

- `program MuesliswapOnChainTokenVerification;` — PAS-01/PAS-14 (unit slug in PascalCase)
- `params Context` — FC00:2 / FC01-claim:2
- `purpose spending` — PAS-03 (FC07:3), shell-2 position per CU-112:47
- `type Registration record signer: PaymentKeyHash; end;` — PAS-04, FC01-claim:3-6 form
- `require Context.Tx.SignedBy(Datum.signer);` — PAS-05 route register + PAS-08 (FC01-claim:8 form)
- final bare `accept`, `end.` — PAS-07 (FC01-claim:9-10)

No invented syntax, no cross-language leakage, no `plutus v3` pragma, no mint forms (the W3 minting-teaching-route rule is therefore not triggered; the known v3-pragma+mint-forms grammar failure is not reachable here), no `reject`, no if/else, no loops, no compound conditions. Header is the `(** … *)` form per PAS-02. No `uses` modules. No FC05-stage-0 free identifiers (PAS-08).

## 3. Idiomaticity (quality) — PASS

Reads exactly like the FC01-claim canonical idiom (require/accept over an implicit single datum). Naming per PAS-14 (PascalCase program/type, lowercase field `signer`). One shell per file, clause order exact (PAS-17). TOKENNAME recorded-not-instantiated per the CU-048/CU-051 precedent. Dual-purpose header `purpose: spending/minting` rendered-leg-first matches the accepted convention (CU-051 `.pascard:104` `minting/spending` with minting rendered; accepted W1 CU-007/CU-008/CU-037/CU-061 use `spending/minting`). Lane id `w3-cu-0116-pascard` matches the wave convention (`w1-cu-…`/`w2-cu-…`/`w3-cu-…` grep across all corpus pascard artifacts). No non-idiomatic-but-legal constructs found; no rewrite suggestions.

## 4. Honesty (blocking) — PASS

Every companion claim I can test was tested; all held except one controller-assembled annotation (below, non-artifact):

- VERIFICATION.md pascard claims exit 0 / parsed-clean / diagnostic `name: MuesliswapOnChainTokenVerification` — **reproduced exactly** (§6 below).
- Header/LIMITATIONS corpus citations verified: `util.py:4-6` = `policy_id_from_address`, `util.py:9-11` = `own_address` (contracts/util.py, read in full — exact lines); `cip68.py:13-15` = CIP68Datum dataclass; `build_contracts.sh:7` = `opshin build any … token_trust.py --force-three-params`; `poetry.lock:712-713` = `name = "opshin"` / `version = "0.14.1"`; README:49 = "The contracts allow spending a datum if the key specified in `signer` signs the transaction (revoking the certificate)." — verbatim as quoted; README:43-50 covers the certify/revoke/burn description; README:38-44 datum sketch.
- Vendored opshin snapshot claim: `repositories/OpShin/opshin/870817746fec/opshin/prelude.py` ~:15-24 shows `Token(PlutusData)` with `policy_id`/`token_name` — as stated; the lane correctly discloses it is a later snapshot than the 0.14.1 pin rather than claiming identity.
- License honesty: `pyproject.toml:6` `license = "MIT"` vs the row's `unknown` — LIMITATIONS:33 discloses the tension and states the ask's pinned value was used. Correct, conservative.
- Net-relation direction (weaker on policy content, datum-shape corner untested) is correctly stated (see §1).

**Finding (non-blocking, controller companion):** SOURCE.md:26 records `Purpose (header): MuesliSwap on` for the pascard artifact — this is a garbled title grab, not the artifact's purpose. The artifact's own header field is `purpose: spending/minting` (artifact:79). SOURCE.md is controller-assembled from the self-report (audited, credited as proof of nothing), and the artifact's own header is correct and complete, so this does not touch the artifact's honesty; it should be corrected in SOURCE.md by the controller.

## 5. License/provenance (blocking) — PASS

Artifact header (artifact:72-83) carries all A1 fields: unit-id, corpus-row CC-0116, source-repo, source-commit (full 40-hex), source-path, source-sha256 (verified above), license `unknown` (matches the corpus row; the MIT pyproject tension disclosed), purpose, base-commit (matches the campaign pin), date 2026-09-27, lane `w3-cu-0116-pascard` (wave convention). `reviewer: queued (a senior review is pending; you never self-accept)` — correct for a first review round per the ask (queued-plus-reviewer-id is only for artifacts already through an earlier round). No GPL/AGPL exposure (A8): row license unknown, upstream declares MIT.

## 6. Parse evidence (blocking) — PASS (A5/A6)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.pascard
```

Output (verbatim):

```
name: MuesliswapOnChainTokenVerification
params: [Context]
body: [require; accept]
EXIT=0
```

Exit 0, first diagnostic line `name: MuesliswapOnChainTokenVerification` — exactly what VERIFICATION.md:21 records (parsed-clean). No parse failure exists to log; A6's failure-logging conjunct is vacuous.

**A6 determination:** every form in the artifact is route-register sanctioned (FC00–FC07 / PAS-17 shell 2 — see §2; legality judged by sanction, not by route acceptance), and the parse run is reproduced above with exit 0. **a6_confirmed = true.**

## Checks run (this session, by me)

1. `shasum -a 256` artifact and corpus source — both match expected values (§0).
2. Full read of corpus source `token_trust.py` (48 lines) and side-by-side policy-element audit (§1).
3. Full read of artifact + SOURCE.md + LIMITATIONS.md + VERIFICATION.md.
4. Corpus-side claim verification: `contracts/util.py` (full read), `contracts/cip68.py` (full read), `build_contracts.sh:1-10`, `pyproject.toml:1-10`, `poetry.lock:705-720`, `README.md:36-52`, vendored `OpShin/opshin/870817746fec/opshin/prelude.py:10-30`.
5. `pascard parse` gate — exit 0, name diagnostic (§6).
6. Precedent checks: CU-112 pascard (full read — identical shell), CU-051 purpose header + body, CU-048 literal-recording, lane-id convention grep across all corpus pascard artifacts, FC00/FC01-claim/FC07 canonical examples (read), locked fixture `family_vesting_claim.pascard` (read), style guide `sections/pascard.md` (full read), rubric (full read).
7. Lowering inspection for the disclosed datum corner: `src/pascard/canonical_v2.ml:919-927,1014` (read-only grep).
8. Phase 8 authority targeted grep (pascard mentions — casts only; nothing adds constraints beyond the style guide's two-register law).
9. `git log -1 2c2700dcc…` — base commit exists ("review(stage0): accept finite R4 exit correction").

## What I did NOT check

- I did not run `dune build` or `make` (forbidden by the ask); the gate used the prebuilt install-tree binary (`_build/install/default/bin/pascard` → symlink dated Sep 28 02:08). I did not verify that binary was built at the base commit — I report the binary as-is; its behavior matched VERIFICATION.md's recorded result.
- I did not execute any corpus code (forbidden); all corpus reads are text.
- I did not read or touch any campaign ledger (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) or any locked-surface migration dossier.
- I did not verify the opshin **0.14.1** `Token` shape against the actual 0.14.1 package (only the vendored later snapshot 870817746fec, as the lane itself disclosed); the corpus vendors no 0.14.1 tree.
- I did not review the sibling artifacts of this unit (.cabol/.abas/.karda/.clog) — out of scope for this per-artifact review; the karda lane's datum-reconciliation flag is recorded for the controller, not adjudicated here.
- I did not determine the source Registration's actual opshin constructor id (alphabetical assignment in 0.14.1) — unnecessary, since both tag/arity mismatch directions are fail-closed (§1).
- I did not read PHASE8-DESIGN-ACTIONS.html in full — targeted grep only; the operative sanction test (style-guide two-register law) was applied form-by-form instead.

## Findings summary

- **F1 (non-blocking, controller companion fix):** SOURCE.md:26 "Purpose (header): MuesliSwap on" is a garbled extraction; the artifact header's actual purpose field is `spending/minting` (artifact:79). Correct SOURCE.md; the artifact itself is accurate.
- No class-1/2/3/4/5/6 findings against the artifact. Zero blocking findings → **ACCEPT**.
