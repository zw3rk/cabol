# REVIEW — CU-116-muesliswap-on-chain-token-verification × cabol (W3 round 1)

**VERDICT: ACCEPT** — **a6_confirmed: true** — zero blocking findings in any of the six
rubric classes; three informational findings (F-1 companion-side provenance label,
F-2 sub-nuance of a recorded restatement, F-3 dead-guard style note), none of which
require an artifact revision. Recommended recording: `accepted-pending-route` (rubric
§5 / plan A6): the artifact uses only authority-sanctioned locked-surface forms and
the pre-lock route rejection was reproduced by this reviewer and is logged in the
unit's VERIFICATION.md.

- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fallback law: CLAUDE.md "Fourth
  review-provider substitution — 2026-09-28"; DEFECT-REMEDIATION-PACKET §2). Date of
  record 2026-09-27; review executed 2026-09-28. Campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W3 review round 1 (campaign plan T-21).
  Reviewer is not the author lane; translator self-report neither seen nor
  reconstructed (bias control, plan §9).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.cabol`
  — sha256 `5b8b844d93a55a6170fe0fd03d195fa9fad148a3b63cedd3a7fe55d10ee094ed`
  (matches the ask's expected hash; re-hashed this session).
- **Corpus source of record:** `token_trust.py` @ repo `MuesliSwapTeam/onchain-token-verification`,
  commit `2714c9955eff7b6f08110949bbdf08b142bffeb7` — sha256
  `cffda1c914fc000e259d15f2e2910aebe729268b51d77c6b8dd29d28f7ba1ecf` verified
  against the corpus copy; read in full (49 lines).

---

## 1. Fidelity (class 1, blocking) — PASS

The source is one dual-purpose opshin validator (minting arm `token_trust.py:17-19`,
spending arm `:20-25`, wrong-purpose `:26-27`) converging on a per-output scan
(`:28-48`). Tracing every policy-bearing element:

| Source element | Artifact trace | Recorded where |
|---|---|---|
| `TOKENNAME = b"trusted"` (`:12`) | `WS-TOKEN-NAME PIC X(7) VALUE "trusted"` (artifact `:144-145`), the census/probe key (`:204-212`, `:231-233`) | banner `:142-143` |
| `pid = purpose.policy_id` (`:19`) | `CURRENT-POLICY-ID`, compiler-bound from the MintingScript payload (`MINTING-INFO USAGE DATA TAG 0`, artifact `:191-192`) | banner `:50-59`, `:186-190` |
| `own_addr = Address(ScriptCredential(pid), NoStakingCredential())` (`:18`, `util.py:9-11` — verified verbatim in the corpus copy) | census keys on script payment credential == `CURRENT-POLICY-ID` | corner recorded, LIMITATIONS cabol bullet 2 |
| no-escape leg (`:28-33`): any output with `pid/b"trusted" > 0` must sit at own address | aggregate identity `WS-TRUSTED-OUT == WS-TRUSTED-IN + WS-TRUSTED-MINT` (`:204-217`) | banner `:61-69`, LIMITATIONS bullet 6 |
| datum leg (`:35-48`): every own-address output needs a Registration datum whose `signer` ∈ signatories ∪ mint.keys() | first-output inline probe field 1 + `count-signatures-in` present-flag 1 (`:228-241`) | banner `:101-126`, LIMITATIONS bullets 3-5 |
| spending arm (`:20-25`) | dropped subject: spending invocations reject at the boundary decode (one-tag LINKAGE) | banner `:44-59`, LIMITATIONS bullet 1 |
| wrong purpose (`:26-27`) | non-minting ScriptInfo tags reject at the same boundary decode | implicit in the one-tag boundary; subsumed by the subject-choice record |
| `NoRedeemer` (`:15`) | `02 REDEEMER USAGE DATA.` unconstrained (artifact `:185`) | banner `:183-184` |
| Registration `subject`/`metadata` never read (`:5-9`) | not declared; probe reads field 1 only | LIMITATIONS bullet 7 |

Compiler-side semantics I verified at the base pin (see §7 checks): the census probes
aggregate `(policy,name)` over outputs/inputs whose payment credential is a
ScriptCredential equal to the supplied hash (`transform.ml:3189-3235` at `2c2700dcc`);
`value-of-mint-asset` returns the signed mint quantity, negative for burns
(`transform.ml:2672-2675`), so the identity holds for burns as the source's
burn-to-escape comment (`:29-31`) requires; `read-output-datum-field-bytes` walks to
the FIRST match at the credential, asserts inline `OutputDatum` (tag 2), reads the
0-based field of the inner Constr, and TErrors on no-match/non-inline/non-bytes
(`transform_v3_helpers.ml:4557-4656`, `access_field_at` at `:68-74`); field 1 of the
Registration Constr is `signer` under opshin dataclass declaration order
(`subject,signer,metadata` = fields 0,1,2 — `token_trust.py:6-9`);
`count-signatures-in` with present flag 1 TErrors ("Signature not found") iff the
signer is absent from `txInfo.signatories` (`transform_v3_helpers.ml:234-311`,
`PEq`-against-one + `TError` at `:299-311`).

Subject choice (spending dropped, minting kept) is a CBL-29/CBL-28 posture call, and
its stated justification is factually true: I enumerated the entire CALL dispatch
table at the base pin — there is no self-hash/validator-hash/payment-credential
extraction probe (the "CU-131 finding" claim), so the spending arm's
`policy_id_from_address(resolve_spent_utxo(...).address)` (`:24-25`, `util.py:4-6`
verified) has no locked spelling, while `CURRENT-POLICY-ID` is preamble-bound under
Minting (`transform.ml:4809-4833`: tag 0, arity 1, `TLet ("CURRENT-POLICY-ID", ...)`).
The dual-purpose recording is honest and the purpose was not silently swapped.

The aggregate-identity restatement is mathematically sound: with nonnegative output
quantities, `out_script == in_script + mint` ⟺ `out_off == in_off` (off-credential
totals), and the source's leg ⟺ `out_off == 0`; the two coincide on every ledger
reachable under the source policy (this policy is the sole minter of `pid`, and every
movement of `pid/trusted` off the credential would have violated the source leg in
the very transaction that created the state). See F-2 for the residual corner.

**No silent simplification found; every gap has a LIMITATIONS entry with direction
(fail-open/fail-closed) and the CBL-28 net-relation sentence is present and accurate
(banner `:128-134`).**

## 2. Surface legality (class 2, blocking) — PASS

Every construct is sanctioned; judged by sanction, not route acceptance (per this
ask's A3 instruction):

- Locked tagged LINKAGE: `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO USAGE
  DATA TAG 0.` / sixteen `03 FILLER USAGE DATA. *>` in the exact LOCK field order /
  `02 REDEEMER USAGE DATA.` — LOCK `test/family/locked_fc01/family_vesting_claim.cabol:10-31`
  verbatim in shape; sixteen TxInfo positions per LD-C3.
- `02 MINTING-INFO USAGE DATA TAG 0.` + one child `03 POLICY-SYMBOL USAGE DATA.` —
  the minting analogue of LOCK:34-35's `SPENDING-INFO TAG 1`; tag 0 and arity 1 are
  the Plutus V3 facts (`plutus_v3.ml:62` `minting_tag = 0 (* Constr 0
  [CurrencySymbol] *)`; preamble decode `transform.ml:4809-4833`). LD-C3's
  "one purpose declaration" law honored; `SCRIPT-PURPOSE` correctly absent (CBL-04
  locked-surface exception; purpose stated in the banner instead).
- `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` — FC04:5 / CBL-04 exact form.
- All six CALL names are entries of the base-pin dispatch table
  (`sum-output-value-at-script`, `sum-input-value-at-script`, `value-of-mint-asset`,
  `count-tx-outputs-at-script`, `read-output-datum-field-bytes`,
  `count-signatures-in`) — LD-C4 documented spellings.
- `CURRENT-POLICY-ID` as a CALL operand: sanctioned already-Data source
  (`transform_expr.ml:1493-1501` at base pin: "bound by the preamble to a [B hash]
  Data. Pass through unchanged"); the double occurrence in one USING list is
  unproblematic because each operand is lifted independently
  (`transform.ml:3198-3200`).
- Integer literal operands (`USING CURRENT-POLICY-ID 1`, `USING 1 WS-OUT-SIGNER`):
  `read-output-datum-field-bytes` requires an integer-literal field-index
  (`transform.ml:3333-3338`); `count-signatures-in` takes present/signer pairs
  (`transform.ml:2997-3028`).
- `COMPUTE <id> = <arith>` — GRAMMAR §143; accepted precedent CU-007 cabol (W2-r1
  ACCEPT) uses `COMPUTE WS-DOUBLE = WS-IN-LOVELACE * 2` (CU-007 `.cabol:271`).
- Word relationals `IS NOT EQUAL TO` / `IS GREATER THAN ZERO` / `IS LESS THAN` —
  GRAMMAR §173-175; `THAN ZERO` in accepted CU-042 cabol (W1-r1 ACCEPT).
- No W3-known grammar failure composition: no `PLUTUS V3` pragma, no FC04-only
  mint forms (`MintsExactlyOne` / `AuthoritySpent`), no `FIELD-INDEX` mixed into the
  ordered-children tagged group (LD-C3 forbids mixing — absent here).
- No cross-language leakage, no pseudo-imports, no embedded UPLC, no invented
  syntax (A7). Column discipline verified mechanically: `*` banner at col 7,
  divisions/`01` records at col 8, `05` fields at col 11 matching FC03:25-27 byte
  for byte (`cat -A` comparison run).

## 3. Idiomaticity (class 3, quality) — PASS

Reads like the canonical set: numbered policy-step comments (FC04:49-70 convention;
artifact `:197-203`, `:219-227`), verb-noun paragraph `VALIDATE-TOKEN-TRUST`
(CBL-20; CONTRACT-ID derived from the unit id), `WS-` scratch groups (CBL-21),
distinct REJECT reason literals with `ACCEPT.` last (CBL-07), typed PICs per CBL-22
(`S9(18) USAGE COMP-5` amounts, `X(28)` pkh, `X(7)` token-name with literal width =
PIC width). The banner's length (FC05:6-32 precedent) is in service of CBL-26 gap
disclosure. Em-dash in a comment (`:156`) matches FC01 and 50 corpus artifacts. See
F-3 for one harmless belt-and-braces guard.

## 4. Honesty (class 4, blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / VERIFICATION.md audited true:
source sha256 (re-hashed), provenance fields, `util.py:4-6`/`:9-11` citations
(read in the corpus copy), every compiler line-citation (§7), first-match/inline-only/
erroring semantics, "no mint-key enumeration probe" (registry enumeration run), "no
datum-map resolver" (same enumeration), present-flag semantics, field-1 order, and
the lane-uncertainty disclosures ("not parser-verified (forbidden in this lane)";
"I did not run the parser, build, or any compiler — controller verifies"). The
VERIFICATION.md diagnostic matches my independent reproduction exactly. Net-relation
claims are accurate. No overstated fidelity, no missing limitation, no fabricated
verification data.

## 5. License / provenance (class 5, blocking) — PASS (one companion-side note, F-1)

Artifact header `:1-12` carries every A1 field: unit id, corpus row CC-0116, repo,
pinned commit, source path, source sha256 (correct), license `unknown` (matches the
corpus row of record; not GPL/AGPL — A8 clean), purpose, base commit, date, unit-based
lane id `w3-cu-0116-cabol` (CBL-30(2)), reviewer `queued` — correct for a first
review round per this ask's reviewer-field law. No fabricated policy-id literal
(CBL-04/CBL-30(3) posture honored via `TO_BE_FILLED_BY_COMPILER`).

## 6. Parse evidence (class 6, blocking) — PASS

VERIFICATION.md (cabol section) records command (`dune exec cabol -- parse`,
executed via the `_build/install/default/bin/cabol` snapshot), exit 1, mechanical
state `parse-rejected-route-prelock`, first diagnostic
`...CU-116-...cabol:165:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-1`.
I reproduced it myself:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-116-muesliswap-on-chain-token-verification/CU-116-muesliswap-on-chain-token-verification.cabol
examples/.../CU-116-muesliswap-on-chain-token-verification.cabol:165:36: examples/.../CU-116-muesliswap-on-chain-token-verification.cabol:165:36: Syntax error
 165 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
Error: Unknown keyword '0'
EXIT=1
```

Line 165 col 36 is the locked `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` form — the same
known pre-lock rejection the style guide verified for LOCK itself (`Unknown keyword
'0'` at 10:36). Evidence, not a defect (A6).

**A6 determination:** (a) every locked-surface form used is sanctioned (§2, with
LOCK / LD-C3 / FC04 / GRAMMAR / base-pin registry citations); (b) the parse failure
is reproduced by me and logged in VERIFICATION.md. → **a6_confirmed = true**;
the artifact may be recorded `accepted-pending-route`.

---

## Findings (all informational; none block ACCEPT)

- **F-1 (class 5, companion-side, controller action, no artifact change).**
  `SOURCE.md:5` reads "Category / wave: Token verification registry /
  **W1-candidate**" — a stale wave label, contradicted and corrected by the same
  file at `SOURCE.md:14` ("Wave W3 (T-19 selection: waves/W3-selection.md)" — I
  confirmed CU-116 appears in `waves/W3-selection.md`). The same stale label appears
  in four sibling units (CU-061, CU-117, CU-213, CU-227 SOURCE.md), so this is a
  controller template-batch issue, not a CU-116-cabol authoring error. The artifact's
  own header is complete and accurate (`lane: w3-cu-0116-cabol`), so this does not
  drive a revise round for the artifact; the controller should fix the five
  companion files (reviewers may not write them).
- **F-2 (class 1, observation, no action).** The aggregate-identity restatement has
  a third corner beside the two recorded ones: if inputs already carry `pid/trusted`
  at a different payment credential (`in_off > 0` — reachable only on ledgers where
  the source policy was previously violated) and outputs gather them back on-credential
  (`out_off == 0`), the artifact rejects where the source's outputs-only scan
  accepts (artifact-stronger). This is subsumed by the accurate CBL-28
  "neither weaker nor stronger" net-relation sentence (banner `:128-134`) and is
  unreachable on source-consistent histories; naming it would be nice-to-have, not
  required.
- **F-3 (class 3, style note, no action).** `IF WS-SCRIPT-SIGS IS LESS THAN 1`
  (artifact `:237`) is dead code given `count-signatures-in`'s error-on-absent
  semantics (the count is 1 or the script errors). Harmless belt-and-braces that
  mirrors the registry's count idiom; acceptable as-is.

## Checks run (this session, from `/Users/angerman/Projects/zw3rk/cabol`)

1. `shasum -a 256` on the artifact and the corpus source — both match the ask's
   expected hashes (`5b8b844d…`, `cffda1c9…`).
2. Read the corpus source `token_trust.py` in full (49 lines) and the artifact in
   full (245 lines); read SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the rubric
   (`REVIEW-RUBRIC.md`), the style guide (`sections/cabol.md`), the locked fixture
   (`test/family/locked_fc01/family_vesting_claim.cabol`), and
   `phase8-action-ledger.json` LD-C3/LD-C4 entries.
3. Parse gate: `_build/install/default/bin/cabol parse <artifact>` → exit 1,
   diagnostic at 165:36 (output quoted in §6). No dune/make run (forbidden by this
   ask); prebuilt binary used as directed.
4. Base-pin compiler verification via `git show 2c2700dcc…:src/...` (read-only):
   `transform.ml` (census dispatch ~3189-3235; `value-of-mint-asset` 2672-2688;
   `read-output-datum-field-bytes` 3327-3348 incl. integer-literal field-index
   requirement; `count-signatures-in` 2997-3079; Minting preamble CURRENT-POLICY-ID
   binding 4809-4833; full CALL dispatch-table enumeration), `transform_v3_helpers.ml`
   (`count_signatures_in_lookup` 234-311; `bounded_read_output_datum_field_lookup`
   ~4557-4656; `access_field_at` 68-74), `transform_expr.ml`
   (`lift_operand_to_data` / CURRENT-POLICY-ID already-Data, ~1493-1501),
   `plutus_v3.ml:62-63` (minting_tag 0 / spending_tag 1).
5. Corpus `util.py` read — `policy_id_from_address` (`:4-6`) and `own_address`
   (`:9-11`) match the banner's citations exactly.
6. Column-format check with `cat -A` (header/banner col 7, Area A col 8, FC03
   indent match); em-dash precedent check (FC01 + 50 corpus artifacts).
7. Precedent checks: COMPUTE — CU-007 cabol W2-r1 REVIEW.md verdict ACCEPT; `THAN
   ZERO` — CU-042 cabol W1-r1 REVIEW.md verdict ACCEPT; `MINTING-INFO TAG 0` idiom —
   present in sibling CU-113 cabol (same wave; NOT relied on as precedent — see
   below).

## What I did NOT check

- The sibling-language artifacts (`.pascard`, `.abas`, `.karda`, `.clog`) and the
  non-cabol sections of SOURCE.md/LIMITATIONS.md/VERIFICATION.md — out of scope for
  this per-artifact review (their own W3-r1 dossiers cover them); noted only that
  the F-1 stale wave label is shared file-wide.
- Corpus code was never executed (law); opshin was not run to confirm dataclass→Constr
  field order — grounded instead on the source's declaration order
  (`token_trust.py:6-9`) and the artifact's own disclosed assumption.
- The vintage of the `_build/install/default/bin/cabol` snapshot vs the base pin was
  not established (that would need a build, which is forbidden); the A6 evidence
  standard is the reproduced diagnostic matching the logged one, which holds.
- CU-113 cabol's review outcome: no REVIEW.md exists for it at review time (same
  wave, in flight). The MINTING-INFO-TAG-0 sanction here rests on LOCK/LD-C3/
  `plutus_v3.ml`/the base-pin Minting preamble, not on CU-113's acceptance.
- No campaign ledger, STATUS, coverage, or locked-surface file was written (law);
  writes were limited to this dossier's REVIEW.md and SHA256SUMS.

## Verdict

**ACCEPT** (record as `accepted-pending-route`; a6_confirmed = true). The artifact
translates the expressible subset of the source faithfully, records every gap with
direction and an accurate net-relation statement, uses only sanctioned locked-surface
forms, and its pre-lock route rejection is reproduced evidence per A6.
