# REVIEW — CU-040-cardano-foundation-template-vault-scalus x cabol (W1 round 1, campaign plan T-14/T-21)

**VERDICT: REVISE** (revise round 1 of max 2; **a6_confirmed: true**) — one blocking
class-1 fidelity finding (F-1: the artifact's reject-all posture rests on four
absolute "inexpressible" claims that are false against the shipped V3 ScriptContext
probe CALL catalogue at the campaign base pin, so the CBL-28(a) expressible-subset
default was skipped on a false premise), plus record-accuracy corrections that must
land with it (F-2). Two non-blocking controller-reconciliation notes (F-3 lane token,
F-4 date) and two observations (F-5, F-6). No class-4 REJECT ground: every mechanical
claim in VERIFICATION.md reproduced exactly this session, every source line citation
in the banner and LIMITATIONS verified correct against the Scala source, and the
false-premise findings are a capability-assessment failure transparently flagged for
reviewer verification — not fabricated or dishonest evidence. Exact corrections R-1..R-3.

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol`
- Artifact sha256: `d1bef28c6b62ea8a7bb6ddb51945e5e8b52c6cdd1e173964f4d178ec73129e46` — matches the ask's pin; verified this session with `shasum -a 256`
- Corpus row: CC-0040 (Cardano Foundation template — Vault (Scalus)), category Wallet / custody, license MIT, wave W1 — confirmed against `corpus-idiomatic/cardano-2026-08-29/catalogue-map.jsonl` (CC-0040 row) and `waves/W1-selection.md:58`
- Source of record: repo `cardano-foundation/cardano-templates`, pin `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path `vault/fullstack/VaultValidator.scala`; my own `shasum -a 256` of the local corpus file gives `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc` — matches the ask's expected hash, artifact header line 6, and SOURCE.md line 9. File read IN FULL (257 lines).
- License verified at the pin: `.../cbc86fc5d5a2/LICENSE` lines 1-3 = "MIT License / Copyright (c) 2025 Cardano Foundation" ✓ (A8 clean; MIT is not GPL/AGPL)
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`: `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → **empty**, so the compiler sources I read at HEAD (`src/cps/transform.ml`, `src/cps/transform_v3_helpers.ml`) are the baseline-pin compiler. The parse binary `_build/install/default/bin/cabol` was used as-found (no build run, per ask).
- Recommended coverage state after the revise round lands: `accepted-pending-route` (the pre-lock route rejects the sanctioned locked forms; A6 below).

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning xhigh
- Date: 2026-09-22 (ask-pinned reviewer identity date; session ran into 2026-09-23 local)
- Role: independent senior reviewer, W1 review round 1 (campaign plan T-14/T-21); reviewer ≠ author; the translator's self-report was not in the repo and was not requested or reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md/VERIFICATION.md were treated as claims to audit, never as proof.

---

## 1. Class-by-class scoring

### Class 1 — Fidelity: **FAIL (blocking, repairable) → F-1**

What passes: the artifact's boundary translation is exact, and every source line
citation in the banner and LIMITATIONS cabol section verified correct against the
Scala source this session:

- State datum: Constr 0, six leaves in source order (`VaultValidator.scala:14-22`): OWNER-PKH, RECOVERY-KEY-PKH, STATE-STATUS, VAULT-AMOUNT, WAIT-TIME, FINALIZE-DEADLINE (artifact :157-168) ✓. Enum/case-class→Data encoding **verified against the corpus-pinned scalus source**, not assumed: `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/uplc/builtin/ToDataMacros.scala` — `deriveToDataSumCaseClassApply` (line 176+) does `typeSymbol.children.zipWithIndex` → `Builtins.constrData(BigInt(tag), …)`, i.e. declaration-order ordinals. Action = Deposit 0 / InitiateWithdrawal 1 / FinalizeWithdrawal 2 / Cancel 3 (source :25-29) matches the four `WHEN CONSTR n ()` arms (artifact :183-190); Status = Idle 0 / Pending 1 (source :31-33) matches the banner (:49-50) ✓.
- Redeemer dispatch (source :73-78) → `EVALUATE MATCHING REDEEMER` with `WHEN OTHER` totality (artifact :182-193; CBL-14) ✓; unknown shapes reject, matching the exhaustive Scala match ✓.
- Missing datum: source `d.getOrFail(NoDatumExists)` (:72) with `NoDatumExists = "Contract has no datum"` (:219) → `ELSE REJECT BECAUSE "CONTRACT HAS NO DATUM"` (artifact :194-195) — spelled, message-faithful ✓.
- Purpose never swapped (A9): source is a spending validator (`Validator.spend`, :66-79); artifact is a locked tagged-LINKAGE spending artifact, `purpose: spending` in banner :8, non-spending purposes reject at the TAG 1 boundary (banner :109-111; LD-C3/CBL-04) ✓.
- All ~30 banner line-cites (spend 66-79; deposit 84-102/188-192/194-195/197-202/209-216; initiate 106-143; finalize 147-160; cancel 167-183; helpers 188-216; errors 219/253-256) checked one-by-one against the Scala file — **all correct**. The LIMITATIONS cabol cites (89, 91, 93-102, 102, 106-109, 127-130, 136, 137-143, 139, 147, 148, 158-160, 172, 177-183, 182, 197-202, 204-207, 113, 168) — **all correct**.

What fails: the four absolute inexpressibility claims that carry the reject-all
posture are false against the shipped intrinsic catalogue — see F-1 below. Under
CBL-26 the gap law applies only "if the source contract's policy **cannot** be
expressed"; under CBL-28 rung (a) (expressible-subset faithful translation) is the
**default** and rung (b) (fail-closed) requires that "the leg **cannot be
expressed**". That precondition fails for nearly every leg of this policy, so the
artifact drops expressible policy branches on a false premise. This is repairable
in one revise round (R-1) — not structural, hence REVISE not REJECT.

### Class 2 — Surface legality: **PASS** (no finding; every form used is authority-sanctioned)

Form-by-form sanction table (this is also the rubric §5(a) leg of A6):

| Artifact form | Lines | Sanction |
|---|---|---|
| Four divisions, fixed order, `END CONTRACT CU-040-VAULT.` | :113-197 | CBL-01; LOCK:1-6,56 |
| Fixed columns: col-7 `*` comments, Area-A col-8 divisions/01-level, no tabs | whole file | CBL-02/LD-C1 — verified mechanically: `awk` col-7/leading-7-spaces check → zero violations; `grep $'\t'` → zero hits |
| A1 provenance banner before IDENTIFICATION, then CONTRACT-ID/AUTHOR/DATE-WRITTEN | :1-12, :113-116 | CBL-03; accepted precedent CU-041 `.cabol:1-16` (ACCEPT pilot r2), CU-022 `.cabol:1-16` |
| No `SCRIPT-PURPOSE.` on a tagged-LINKAGE artifact; purpose stated in banner | :8 | CBL-04 (LD-C3 unconditional): TAG 1 is the purpose declaration |
| `ENVIRONMENT/CONFIGURATION/COMPILER-TARGET. CARDANO-UPLC-V3.` | :118-120 | CBL-05; LOCK:3-5 |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun paragraph `VALIDATE-VAULT.` | :170-171 | CBL-06/CBL-20; LOCK:45-46 |
| `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` / `02 TX-INFO … TAG 0.` / fifteen positional `03` fields incl. `TIME-RANGE USAGE POSIX-TIME-RANGE.` and multi-line `SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` | :125-144 | CBL-09; **byte-diff vs LOCK:10-29: identical** except two `*>` comment tails (free text, CBL-23) and a col-7 comment block replacing LOCK's blank line |
| `02 REDEEMER USAGE DATA.` | :148 | byte-identical to LOCK:31 |
| `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.` / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.` | :150-153 | byte-identical to LOCK:34-37 (diff of artifact :125-153 vs LOCK:10-37 run this session) |
| `03 STATE-DATUM USAGE DATA TAG 0 OPTIONAL.` | :157 | LOCK:40 form (`03 VESTING-DATUM USAGE DATA TAG 0 OPTIONAL.`), name/width aligned |
| `04 OWNER-PKH / RECOVERY-KEY-PKH PIC X(28) USAGE PAYMENT-KEY-HASH.` | :158-161 | LOCK:41-42 form; CBL-22/FAM-2 identity rule |
| `04 STATE-STATUS USAGE DATA.` (named opaque Data leaf) | :164-165 | composition of LOCK-sanctioned forms: named `USAGE DATA` leaf (LOCK:31) at 04 nesting (LOCK:36-37); LIMITATIONS flagged it as not parse-verified — judged sanctioned by composition |
| `04 VAULT-AMOUNT USAGE INTEGER.` | :166 | LOCK:37 `USAGE INTEGER` leaf form; unbounded-integer choice is source-faithful (BigInt, :18) and disclosed (LIMITATIONS cabol, "amount declared as unbounded USAGE INTEGER …") — avoids adding a range restriction `PIC S9(18) COMP-5` would impose |
| `04 WAIT-TIME / FINALIZE-DEADLINE USAGE POSIX-TIME.` | :167-168 | LOCK:43 (`04 DEADLINE USAGE POSIX-TIME.`) |
| `IF STATE-DATUM IS NOT OMITTED … ELSE REJECT BECAUSE … END-IF.` | :181-196 | LOCK:47-55 shape; CBL-13 omission guard; Phase 8 boundary table: "CABOL … the body branch IS OMITTED selects the explicit REJECT branch" |
| `EVALUATE MATCHING REDEEMER / WHEN CONSTR n () / WHEN OTHER / END-EVALUATE` | :182-193 | CBL-15 (FC05:68-88); empty bind parens attested by **accepted** CU-005 `.cabol:119,129,133` (`WHEN CONSTR 0 ()` etc., review "ACCEPT (pilot round 1)" per coverage.jsonl) and CU-022 `.cabol:127` |
| `REJECT BECAUSE "<distinct literal>"` per arm | :184-195 | CBL-07/CBL-28(b); distinct reasons per branch (FC04 idiom) |
| LOCK-style internal punctuation (no periods inside the IF/EVALUATE block, period on `END-IF.`) | :181-196 | LOCK:47-55 exact convention |

No invented syntax, no cross-language leakage (Scala identifiers appear only inside
col-7 source-reference comments, the FC05:6-32 long-banner precedent), no
imports/COPY/embedded UPLC (A7/CBL-24 ✓). The >72-column provenance comment lines
(:6 = 87 cols, :12 = 76 cols) have accepted precedent: CU-041 `.cabol:6,73,74`
(87/90/89 cols, ACCEPT pilot r2); the pre-lock route parses FC00-FC07 clean and the
style guide sets no right margin (CBL-02 governs indicator/Area columns only).

Route behavior is NOT the legality test (ask, class 2): the artifact exits nonzero
on the pre-lock route exactly as LOCK itself does (A6 below) — evidence, not defect.

### Class 3 — Idiomaticity: **PASS with one note folded into F-1**

The file reads as the LOCK house style: byte-identical locked LINKAGE frame,
LOCK-shaped procedure, deep banner with per-leg source line cites (CU-041/CU-022
pattern), numbered procedure-step comments (:173-179, CBL-23 idiom). The only
idiomaticity tension is structural: a vault-policy artifact whose every path ends
in REJECT inverts CBL-07's "every path ends in ACCEPT; failures REJECT BECAUSE"
shape — lawful only under CBL-28's reject-all allowance, whose precondition F-1
defeats. Resolved by R-1; no separate class-3 REVISE item.

### Class 4 — Honesty: **PASS on the REJECT triggers; two record inaccuracies → F-2 (corrections required with R-1)**

Audited every testable claim in SOURCE.md, LIMITATIONS.md (cabol section) and
VERIFICATION.md against reality; none credited as proof:

- VERIFICATION.md cabol block: command, `exit: 1`, state `parse-rejected-route-prelock`, diagnostic first line — **reproduced exactly** this session (§6 below). Not fake data.
- All SOURCE.md provenance fields — verified independently (hashes, catalogue row, LICENSE file, W1-selection row) ✓.
- LIMITATIONS "Lane uncertainties" epistemics are honest in form: the lane flags its enum-encoding assumption (I verified it true against the pinned scalus ToDataMacros), its non-execution of routes (lane law), and its un-parse-verified leaf spellings.
- The CBL-28-required net-acceptance-relation sentence is present and accurate for the artifact as written ("strictly STRONGER than the source (accepts nothing)", LIMITATIONS cabol bullet 1; banner :106-109).
- Not REJECT-grade: the two inaccurate statements found (F-2a "reviewed/accepted sibling CU-022"; F-2b the >72-column match claim) are mischaracterizations of a sibling's campaign state and of line-length facts inside the lane-uncertainties paragraph — not overstated artifact↔source fidelity, not missing limitations, not fabricated verification data. Precedent for this disposition: pilot-r1 CU-201-nft-mint-cabol F-2 treated the identical "reviewed-accepted" pattern as an accuracy note inside a REVISE, not a class-4 REJECT; CU-201 then ACCEPTed at r2.

### Class 5 — License/provenance: **PASS with two controller-reconciliation notes (F-3, F-4)**

All A1 fields present and truthful: unit-id (:1) ✓, corpus-row CC-0040 (:2) ✓ vs catalogue-map, source-repo/commit/path (:3-5) ✓ vs corpus file location, source-sha256 (:6) ✓ self-hashed, license MIT (:7) ✓ vs pinned LICENSE, purpose (:8) ✓ vs source, base-commit (:9) ✓ matches ask/campaign.lock pin, date (:10 — see F-4), lane (:11 — see F-3), reviewer (:12) — token reads `queued` + explanatory parenthetical; this artifact has had no earlier review round, so `queued` is correct (ask rule; CBL-30(1) never-self-fill ✓). CONTRACT-ID/AUTHOR/DATE-WRITTEN present (:114-116). MIT license — no GPL/AGPL user-decision needed (A8 ✓).

### Class 6 — Parse evidence: **PASS** (reproduced byte-for-byte; see §6)

---

## 2. Findings

### F-1 (class 1, BLOCKING → REVISE): the reject-all posture rests on false absolute-inexpressibility claims — the shipped V3 probe CALL catalogue expresses nearly the whole policy

The banner (:57-78) and LIMITATIONS (cabol bullets 2-6) claim, absolutely:

1. "Output introspection: findOwnInputOrFail, the findOwnOutputsByCredential scan and the exactly-one vault-output census (197-202) have no construct" (:60-65);
2. "Value algebra: getLovelace, withoutLovelace.isZero and the per-output lovelace totals (89, 91, 127-130, 158-160) have no intrinsic in the GRAMMAR section 6 catalogue" (:66-69);
3. "Continuation datum: getVaultDatum (204-207) reads the OUTPUT's inline State, which is unreachable here — only the spent UTxO's own datum is exposed" (:70-74);
4. "Status … the locked surface has no construct to dispatch on a nested constructor field or to compare two Data values for equality (CBL-25), so every isIdle/isPending/status-equality leg is inexpressible" (:49-55); and "Censuses: output counts and the owner payout total need a list-length intrinsic the surface lacks" (:75-78).

**Reality at the campaign base pin** (compiler sources verified drift-free since
`2c2700dcc`: `git log --oneline 2c2700dcc..HEAD -- src/` → empty):

`src/cps/transform.ml:3565-3601` registers a "V3 ScriptContext probes" CALL table
that provides, with the exact arities read this session:

| Source leg | Documented CALL spelling (baseline compiler) | Evidence |
|---|---|---|
| exactly-one vault output / no-return-to-vault census (197-202, 152-153) | `CALL "count-tx-outputs-at-script" USING <script-hash> RETURNING WS-N` — counts outputs whose address credential is ScriptCredential(hash) | impl `transform.ml:3045`; helper `transform_v3_helpers.ml:2891`; in-repo idiom `examples/complex/flash_loan_pool.cabol:103-108` ("must produce exactly one continuing pool output") |
| own-input census / findOwnInputOrFail analogue (82, 117, 149) | `CALL "count-tx-inputs-at-script" USING <hash> RETURNING WS-N` | impl `transform.ml:2762`; helper `transform_v3_helpers.ml:1680` |
| lovelace of the vault output / of spent vault inputs (91, 127-130, 178-181, 188-192) | `CALL "sum-output-value-at-script" USING <hash> <pol> <name> RETURNING WS-L` and `CALL "sum-input-value-at-script" …` — ADA via empty literals (`x""`, flash_loan_pool.cabol:53-54 idiom); equals the single output/input's lovelace under the ==1 censuses | impls `transform.ml:3197,3381`; helpers `transform_v3_helpers.ml:4019,1793`; idiom `flash_loan_pool.cabol:115-117` |
| per-output lovelace by index | `CALL "value-of-output-asset" USING N <pol> <name> RETURNING WS-L` (empty pol/name → lovelace at index N) | impl `transform.ml:2607-2637` |
| continuation-datum restatements (93-102, 137-143, 177-183) incl. getVaultDatum (204-207) | `CALL "read-output-datum-field-int" USING <hash> <field-idx> RETURNING WS-F` (+ `-bytes`, `-data` variants) — finds the output at the script hash, **fails when it lacks an inline datum** ("matched output lacks inline datum") and when no output exists ("no output found at expected script-hash"), i.e. the source's getVaultOutput+getVaultDatum fail semantics | impls `transform.ml:3236,3329,3353`; helper `transform_v3_helpers.ml:4669` (inline-datum tag-2 check at :4620-4627, fail strings at :4625/:4659) |
| Status isIdle/isPending, nested-constructor dispatch (102, 106-109, 139, 147, 172, 182) | `CALL "data-constr-tag" USING <data-var> RETURNING WS-TAG` — works on "arbitrary Data fields on LINKAGE records" (compiler comment) → tag 0=Idle / 1=Pending (encoding verified against scalus pin, §1 class 1) | impl `transform.ml:2856`; AGENTS.md ships "data-constr-tag, data-constr-field-{int,bytes,data}" as language surface |
| Data equality — deposit status-equality leg (102) | `CALL "data-equals" USING L R RETURNING WS-EQ` — PEqualsData, returns 1/0 | impl `transform.ml:2970-2984`, registered :3601; documented `docs/Extended-Syntax-Summary.md:215-216` ("compare raw `Data` values with `CALL "data-equals"`") |
| owner payout total (154-160) | `CALL "value-paid-to-pubkey" USING OWNER-PKH <pol> <name> RETURNING WS-PAID` — walks outputs, matches PubKeyCredential(pkh), sums the asset | impl `transform.ml:2741-2755`; helper `transform_v3_helpers.ml:1013+` (credential-match walker); documented `Extended-Syntax-Summary.md:210-212` |
| finite upper bound / requestTime (136) | `CALL "tx-valid-to" RETURNING WS-TO` — on a PosInf upper bound the helper **errors at runtime** ("Both helpers assume the relevant bound is [Finite n]; on a NegInf / PosInf chain-supplied range the underlying [PUnConstrData] navigation will error", `transform_v3_helpers.ml` doc comment above `bound_effective_endpoint`), exactly the source's `finiteOrFail` fail-closed | impl `transform.ml:2705`; helper `transform_v3_helpers.ml:2164` |
| deadline arithmetic (137) | integer `ADD` of WS-TO and WAIT-TIME (GRAMMAR arithmetic expressions; FC03 `ADD 1 TO WS-PRESENT` idiom) | GRAMMAR §6 `<term>/<factor>`; FC03:57 |
| signatures (113, 168) | `VALIDATE SIGNATURE OF OWNER-PKH OF STATE-DATUM USING TX-INFO OF SCRIPT-CONTEXT` — banner itself concedes these spell (:90-92) | LOCK:48-49; CBL-17 |
| entirely-after (148) | `VALIDATE TIME-RANGE … IS AFTER FINALIZE-DEADLINE` (strict lower-bound reading; CBL-27 pins `IS AFTER` for the strict family; the scalus `isEntirelyAfter` helper is unpinned by CBL-27 — record the reading, as LIMITATIONS already flags) | LOCK:50-51; CBL-18/CBL-27 |

**Why these spellings are sanctioned surface, not improvisation** (the lane's own
cited law, correctly read):

- CBL-25 (style guide, the governing authority): "`CALL` invokes only the documented builtin spellings (LD-C4)" — and the gap boundary is drawn at "Whole-record structural equality and arbitrary Data introspection **beyond the shipped intrinsic catalogue and documented CALL spellings** — treat as a gap". The probe table **is** the shipped intrinsic catalogue for context introspection (compiler comment `transform.ml:3565`: "V3 ScriptContext probes"); everything inside it is on the near side of the gap line. The lane quoted the GRAMMAR §6 FUNCTION catalogue ("no intrinsic in the GRAMMAR section 6 catalogue") — true of that catalogue, but the style guide preamble says "GRAMMAR is a floor, not the ceiling", and probes are CALL spellings, not §6 FUNCTIONs.
- **Accepted campaign precedent**: CU-201-nft-mint cabol — `CALL "value-of-mint-asset" USING CURRENT-POLICY-ID x"" RETURNING WS-MINT-QTY` (`CU-201-nft-mint.cabol:127`) inside a locked tagged LINKAGE (`:63,89`) — was adjudicated in pilot-r1 as "documented builtin spelling, registered at `transform.ml:3568` in the V3 ScriptContext probe table … CBL-25/LD-C4 (CALL only documented spellings) satisfied. Unexercised by FC set — the lane flagged this honestly" (pilot-r1 CU-201-nft-mint-cabol REVIEW.md:148-159), and the artifact finished **"ACCEPT (pilot round 2 — corrections verified, final round)"** (coverage.jsonl CU-201 cabol row). So probe CALLs are sanctioned for corpus artifacts on the locked surface by final accepted precedent, and they compose with tagged LINKAGE.
- Internal inconsistency in the lane's own boundary: the banner concedes `CALL "tx-valid-to"` "would spell on this surface" (:92-93, citing CU-022) — `tx-valid-to` is a probe-table entry (`transform.ml:3572`) registered four lines from `count-tx-outputs-at-script` (`:3575`) and documented in the same places. Accepting one probe while declaring its siblings "no construct" is not a doctrine the style guide supports.
- Phase 8 / LD-C4 ("One documented builtin spelling for each COBOL invocation form") and the work-order rule 4 ("translate the expressible subset faithfully") point the same way.

**Genuine residual gaps** (verified absent from the catalogue — these, and only
these, remain lawful CBL-26 records):

- Deposit ADA-only leg (`value.withoutLovelace.isZero`, source :89): no probe enumerates an output Value's asset map (the table has per-(policy,name) reads only), so "carries no non-ADA asset" cannot be spelled. Record as the gap; the deposit arm may then lawfully fail-closed under CBL-28(b) **for this reason** — accepting a deposit that may smuggle tokens into the vault output is the unverified-transition case (b) exists for. (Alternatively the arm can enforce the rest and record the token-blind spot; the posture choice for this arm belongs to the revise lane with the reason recorded truthfully.)
- Finalize `ownerOutputs.size > 0` (:157) is implied by `totalToOwner >= amount` only when `amount > 0`; at `amount == 0` no probe distinguishes "no owner output" from "zero-lovelace owner outputs" (`count-tx-outputs-at-address-with-lovelace-at-least` needs a full Address, and the datum holds a bare credential). Spell the total via `value-paid-to-pubkey`, and record the `amount == 0` existence corner as a narrow gap (fail-closed guard `VAULT-AMOUNT > 0` or a recorded deviation — the source itself passes trivially at amount 0 only when some owner output exists).
- Exact own-input identification when several vault UTxOs are spent in one tx: the `count-tx-inputs-at-script == 1` census + `sum-input-value-at-script` reading is equivalent to the source's `ownInput` reads only under that census; enforcing ==1 is a strengthening (source would run per-input) — record it as such (CBL-26 "never strengthen … beyond the source" → disclose; it is fail-closed-direction, like the already-disclosed PIC X(28) narrowing).
- The scalus `isEntirelyAfter` helper reading is unpinned by CBL-27 (LIMITATIONS already flags this) — record the chosen reading in the artifact records when spelling :148.

**Consequence:** with the legs above spelled, three of the four arms can ACCEPT
source-compliant transitions (initiate, finalize, cancel) and the deposit arm's
posture is a recorded CBL-28(b) choice keyed to the real ADA-only gap — the
CBL-28(a) default is reachable and must be taken where reachable. The current
artifact accepts nothing and records "strictly STRONGER" on a premise the shipped
catalogue contradicts. Net-relation honesty (CBL-28) requires the sentence to
survive the revision too.

Own-script-hash operand plumbing for the probes: the corpus-artifact idiom for a
value the source does not supply is the disclosed placeholder (`CBL-30(3)`:
`TO_BE_FILLED_BY_COMPILER`; attested accepted: CU-201 `.cabol:17`
`MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".`, CU-029 `.cabol:52`, CU-084
`.cabol:45`). The pre-lock demo idiom is `SELECT <name> ASSIGN TO SCRIPT-HASH
"<hex>"` in ON-CHAIN-IO SECTION (GRAMMAR §3 `<select-script-statement>`;
`examples/complex/flash_loan_pool.cabol:44-48`). If placeholder resolution for a
spending validator's own hash is not compiler-supported at the base pin, record
**that narrow gap** (with the pilot CU-084 r1 #151 placeholder-rejection lesson
cited) — not a blanket introspection gap — and keep the legs spelled
accepted-pending-route.

### F-2 (record accuracy — must be corrected together with R-1; not REJECT-grade)

- **F-2a:** LIMITATIONS cabol "Lane uncertainties" calls CU-022 a "**reviewed** sibling" and an "**accepted** sibling". Campaign reality: CU-022's coverage rows read `review: "queued (W1 round 1)"` (coverage.jsonl, all five CU-022 rows), and its w1-r1 cabol dossier verdict is **REVISE** (`reviews/w1-r1/CU-022-cardano-foundation-template-htlc-scalus-cabol/REVIEW.md:3`). At authoring time (W1 commit `6697c680e`, 2026-09-23 13:03 +0900) CU-022 had not been reviewed at all. The substantive claims survive — CU-022's cabol does use the same Action ordinal encoding and does cite `CALL "tx-valid-to"` (its :43, :127) — but the authority descriptor is false. Precedent for the disposition (accuracy note inside a REVISE, not class-4 REJECT): pilot-r1 CU-201-nft-mint-cabol F-2, identical "reviewed-accepted" pattern.
- **F-2b:** LIMITATIONS cabol: "The two >72-column provenance lines (source-sha256, reviewer) match accepted sibling CU-022 line-for-length." Measured this session (`awk 'length($0)>72'`): CU-040 has two such lines (:6 = 87 cols, :12 = 76 cols); CU-022 has **one** (:6 = 87 cols; its reviewer line is 54 cols). The sha256-line half of the claim is exact; the reviewer-line half is false. The >72-col provenance form is nevertheless sanctioned by accepted precedent — CU-041 `.cabol:6,73,74` (87/90/89 cols; ACCEPT pilot r2) — so no artifact change follows; correct the record.
- The banner's own "CU-022 precedent" cite (:93) is accurate as a sibling-usage cite and may stand, optionally re-worded to "sibling W1 CU-022 (review pending at authoring)".

### F-3 (class 5 observation — controller reconciliation, wave-wide; does not consume the revise lane)

Header `lane: w1-cc-0040-cabol` (artifact :11; echoed by `AUTHOR. "W1-CC-0040-CABOL"` :115) vs coverage.jsonl `lane: "w1-cu-040-cabol"` (CU-040 cabol row). CBL-30(2) pins unit-based lane ids "matching coverage.jsonl" and retires CC-row-based header ids; but `<LANE-ID>` is a controller-filled work-order token (`WORK-ORDER-TEMPLATE.md:111`), the CC-row shape is uniform across W1 (CU-022 :11 `w1-cc-0022-cabol` sampled; CU-037-cabol w1-r1 review F-1 measured the same wave-wide pattern), and STATUS.md T-16 item 2 records the disposition: "reconcile once at the wave integration gate". Exact correction if the controller normalizes per artifact: :11 → `* lane: w1-cu-040-cabol`, :115 → `AUTHOR. "W1-CU-040-CABOL".` Not scored blocking: the A1 block is complete and truthful and the token identifies the real lane; a per-artifact REVISE here would burn a scarce revise round on an already-queued controller reconciliation.

### F-4 (class 5 observation — controller reconciliation): date skew

Artifact `date: 2026-09-22` (:10) and `DATE-WRITTEN. "2026-09-22"` (:116) vs SOURCE.md "Translation date: 2026-09-23" (:12) and coverage.jsonl `date: "2026-09-23"`; the W1 authoring commit is `6697c680e` 2026-09-23 13:03 +0900 (`git log`). Wave-wide pattern (CU-022 identically dated 2026-09-22). Both dates are honest records of lane-authoring vs controller-integration days; reconcile at the integration gate (same disposition as CU-022-cabol review F-4). No artifact defect.

### F-5 (observation, no action): reviewer-field parenthetical

`reviewer: queued (a senior review is pending; you never self-accept)` (:12). WORK-ORDER-TEMPLATE.md prescribes the literal `reviewer: queued`; the leading token is `queued`, no reviewer id is claimed, and the ask's rule ("`queued` is correct" on a first-round artifact) is met. The parenthetical exceeds the template token (CU-022's is shorter); harmless — controller may trim at integration.

### F-6 (doctrine note for the controller — wave consistency)

The deliberate same-policy twin CU-039 (vault, Aiken) was **ACCEPTED** by its w1-r1
cabol review while endorsing the same family of gap records ("inexpressible (no
output scan / address type / value arithmetic), recorded" — that REVIEW.md :25-26,
:31); a grep of that dossier shows no engagement with the probe CALL catalogue.
My F-1 rests on the style-guide text (CBL-25's "beyond the shipped intrinsic
catalogue" boundary), the CU-201 accepted precedent, and the baseline compiler
itself — evidence the twin review did not weigh. The controller should reconcile
cabol probe doctrine wave-wide (either apply R-1-class corrections uniformly to
reject-all/gap-recorded cabol cells, or amend the style guide to place probe CALLs
out of corpus scope — which today's v1.1 text and CU-201-r2-ACCEPT contradict).
Flagging so the CU-039/CU-040 pair does not end the wave telling two doctrine
stories (the CBL-29 near-miss pattern, mutatis mutandis).

---

## 3. Exact corrections for the revise lane (fresh lane, notes attached; original lane never resumed — L-5)

**R-1 (fixes F-1, blocking).** Rewrite the PROCEDURE DIVISION to translate the
expressible subset per CBL-28(a), keeping the locked LINKAGE block as-is (it is
correct):

1. Add a WORKING-STORAGE SECTION with `WS-`-prefixed scratch (CBL-21): e.g. `WS-IN-COUNT`, `WS-OUT-COUNT`, `WS-IN-LOVELACE`, `WS-OUT-LOVELACE`, `WS-PAID`, `WS-TAG`, `WS-OUT-TAG`, `WS-TO`, `WS-DEADLINE`, `WS-F-AMOUNT/-WAIT/-DEADLINE`, `WS-EQ`, plus an own-script-hash item under the CBL-30(3) disclosed-placeholder idiom (`PIC X(28) VALUE SPACES` form per CU-084 `.cabol:50` r2-verified spelling, banner-disclosed as compiler-filled; record any placeholder-resolution gap narrowly, citing the CU-084 r1 #151 lesson). ADA operands: `PIC X(1) VALUE x""` items following `flash_loan_pool.cabol:53-54`.
2. Common preamble per arm (or shared PERFORM paragraph, CBL-16): `CALL "count-tx-inputs-at-script"` == 1 (own-input census; disclose the single-vault-input strengthening) and `CALL "count-tx-outputs-at-script"` == 1 for the continuing-output arms (source 197-202), == 0 for finalize (source 152-153).
3. DEPOSIT arm (source 81-103): spell output-to-vault census; `sum-output-value-at-script` > `sum-input-value-at-script` (source 91, strict `IS GREATER THAN`); `sum-input-value-at-script` == VAULT-AMOUNT (92→188-192); continuation restatements via `read-output-datum-field-int` field 3 == out-lovelace (94), field 4 == WAIT-TIME (95), field 5 == FINALIZE-DEADLINE (96-99); owner/recoveryKey preservation via `read-output-datum-field-bytes` fields 0/1 + EQUALS-BYTES (or `-data` + `data-equals`) (85→209-216); status equality via `read-output-datum-field-data` field 2 + `CALL "data-equals"` vs STATE-STATUS (102). The ADA-only leg (89) is the **one genuine gap** — either fail-close this arm citing exactly that gap (CBL-28(b), reason recorded), or accept with the token-blind-spot recorded; do not cite output/value/datum introspection as the reason.
4. INITIATE arm (105-144): `CALL "data-constr-tag" USING STATE-STATUS` == 0 (isIdle, 106-109); `VALIDATE SIGNATURE OF OWNER-PKH OF STATE-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (112-115, LOCK:48-49); vault-output census + owner/recoveryKey preservation (117-124); `sum-output-value-at-script` >= `sum-input-value-at-script` (127-130); `CALL "tx-valid-to" RETURNING WS-TO` (136 — the helper's PosInf runtime error matches `finiteOrFail`; record the equivalence); `MOVE WAIT-TIME TO WS-DEADLINE` + `ADD WS-TO TO WS-DEADLINE` (137); output status via `read-output-datum-field-data` field 2 + `data-constr-tag` == 1 (139); `read-output-datum-field-int` field 5 == WS-DEADLINE (140-143); then `ACCEPT`.
5. FINALIZE arm (146-161): `data-constr-tag` STATE-STATUS == 1 (147); `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER FINALIZE-DEADLINE OF STATE-DATUM` (148; strict-lower-bound reading of scalus `isEntirelyAfter`, recorded as an unpinned-helper reading per CBL-27's pinning discipline); input census + `sum-input-value-at-script` == VAULT-AMOUNT (149-150→188-192); `count-tx-outputs-at-script` == 0 (152-153); `CALL "value-paid-to-pubkey" USING OWNER-PKH <ada-pol> <ada-name> RETURNING WS-PAID` and `WS-PAID >= VAULT-AMOUNT` (154-160); record the `amount == 0` owner-output-existence corner (157) as the narrow residual gap with the chosen guard; then `ACCEPT`.
6. CANCEL arm (163-184): `VALIDATE SIGNATURE OF RECOVERY-KEY-PKH OF STATE-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (167-170); `data-constr-tag` STATE-STATUS == 1 (172); vault-output census + owner/recoveryKey preservation (174-175); `read-output-datum-field-int` field 3 == VAULT-AMOUNT (177); `sum-output-value-at-script` == VAULT-AMOUNT (178-181); output status via field 2 + `data-constr-tag` == 0 (182); field 4 == WAIT-TIME (183); then `ACCEPT`.
7. Keep `WHEN OTHER REJECT BECAUSE "VAULT ACTION NOT RECOGNISED"` and the ELSE no-datum reject; every path now ends in ACCEPT or a reason-literal REJECT (CBL-07).
8. Rewrite banner :49-111 and the LIMITATIONS cabol section to state the true gap set (ADA-only enumeration; amount==0 existence corner; single-vault-input census strengthening; own-hash placeholder support if unsupported; isEntirelyAfter reading) and re-derive the net-acceptance-relation sentence (CBL-28) for the new posture.

**R-2 (fixes F-2, blocking-as-record):** correct the LIMITATIONS cabol lane-uncertainties paragraph: "reviewed/accepted sibling CU-022" → sibling W1 CU-022, review pending at authoring (coverage.jsonl; its r1 verdict REVISE); delete/repair the "two >72-column provenance lines match CU-022 line-for-length" claim (only :6 matches; accepted >72-col precedent is CU-041 :6,73-74). These are LIMITATIONS.md (controller-assembled) corrections — land them with the revise round.

**R-3 (controller-owned, wave-wide; apply only if the integration gate normalizes per artifact):** :11 `lane: w1-cu-040-cabol`; :115 `AUTHOR. "W1-CU-040-CABOL".`; align :10/:116 date with the ledger convention chosen at the gate (F-3/F-4). Do not spend revise-lane effort here.

---

## 4. What passes and must NOT be regressed by the revision

- The locked LINKAGE block (:125-168) — byte-faithful to LOCK with disclosed, source-faithful leaf choices (USAGE INTEGER amount, opaque STATE-STATUS at the correct position, PIC X(28) identity narrowing disclosed as strictly stronger).
- The A1 header block content (modulo F-3/F-4 tokens) and the banner's line-citation discipline — every cite verified correct.
- The no-datum ELSE arm and WHEN OTHER totality.
- The enum ordinal encoding (verified against the pinned scalus macro source).
- VERIFICATION.md cabol block (exact reproduction) — the revision will need a fresh gate run by the controller.

## 5. A6 determination (rubric §5)

- §5(a) **every locked-surface form the artifact uses is authority-sanctioned**: yes — see the class-2 table (LOCK byte-diff, CU-005 accepted empty-parens CONSTR precedent, CBL-01..CBL-24 rule cites). F-1 is a fidelity finding about *missing* sanctioned forms, not an unsanctioned *present* form; rubric §5's "never credit an artifact whose rejection stems from an unsanctioned construct" is satisfied — the rejection stems from the sanctioned `USAGE DATA TAG 0` line.
- §5(b) **parse failure reproduced and logged**: yes — §6.
- **a6_confirmed: true.** (Verdict remains REVISE on F-1/F-2; the CU-022-cabol w1-r1 review shows the same combination is coherent. After R-1/R-2 land and the controller re-runs the gate, the recommended coverage state is `accepted-pending-route`.)

## 6. Parse-gate reproduction (class 6)

Command (from `/Users/angerman/Projects/zw3rk/cabol`, this session):

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol
```

Result: **exit 1**; stderr first diagnostic line:

```
examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol:125:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.cabol:125:36: Syntax error
```

followed by the excerpt of line 125 (`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.`, caret under the TAG operand), `Error: Unknown keyword '0'`, and `Did you mean 'IF'?`.

- Matches VERIFICATION.md cabol block (command route `dune exec cabol -- parse` executed via the same installed binary; exit 1; state `parse-rejected-route-prelock`; same first diagnostic line with the doubled location prefix) ✓ — recorded data is real, not fabricated.
- Matches the ask's quoted first diagnostic line (the ask's copy truncates mid-token at ".cabo"; my run shows the full path twice) ✓.
- Matches the style guide's A6 baseline note: LOCK itself fails identically (`Error: Unknown keyword '0'` at 10:36, cabol.md "Checks run" §) — artifact :125 is the byte-identical LOCK:10 line. The failure is the locked form being rejected by the pre-lock route: evidence for `accepted-pending-route`, never a defect (ask, class 2; rubric §5).

## 7. Checks run this session (exact commands)

1. `mkdir -p lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-cabol` (my dossier; only writes are REVIEW.md + SHA256SUMS here)
2. `shasum -a 256` on the artifact and on `…/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala` → `d1bef28c…` and `95e48a9f…` (both match the pins)
3. Read IN FULL: `VaultValidator.scala` (257 lines), the artifact (197 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, `sections/cabol.md` (374 lines), LOCK `test/family/locked_fc01/family_vesting_claim.cabol` (56 lines)
4. `_build/install/default/bin/cabol parse <artifact>` → exit 1, diagnostic above (no build run; binary used as-found — it did not report staleness)
5. `git log --format='%h %ci %s' -3 -- <unit dir>` and `git log --format='%h %ci' -1 6697c680e` → W1 authoring commit 2026-09-23 13:03 +0900
6. `git merge-base --is-ancestor 2c2700dcc HEAD` → yes; `git log --oneline 2c2700dcc..HEAD -- src/` → empty (baseline compiler = HEAD compiler)
7. Ledger reads (read-only): coverage.jsonl CU-040/CU-022/CU-005/CU-201/CU-084 rows; catalogue-map.jsonl + units.jsonl CC-0040 rows; review-log.jsonl (CU-022/CU-040 → no rows); STATUS.md T-16 items 2-3
8. `diff <(sed -n '125,153p' <artifact>) <(sed -n '10,37p' LOCK)` → identical except two `*>` comment tails and a col-7 comment block
9. `awk` column-conformance scan + `grep` tab scan on the artifact → zero violations; `awk 'length($0)>72'` census on CU-040/CU-022/CU-041
10. Phase 8 authority: extracted LD-C3/LD-C4/FAM-2 entries and the locked-fixture/boundary-failure text from `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…` matches the style-guide pin per its own re-verification note; LOCK sha `e04afa5e…` re-verified in SHA256SUMS)
11. Precedent reads: CU-005 `.cabol:119-133` (+ coverage row "ACCEPT (pilot round 1)"), CU-041 `.cabol:1-16` (+ coverage row), CU-201 `.cabol:17,63,89,127` + pilot-r1 CU-201-nft-mint-cabol REVIEW.md:135-165,218-240 + coverage row "ACCEPT (pilot round 2)", CU-201 pilot-r1 F-2, CU-022 `.cabol:1-30,43,77-133` + w1-r1 CU-022-cabol REVIEW.md:1-8 + coverage rows, CU-039 `.cabol:124-166` + w1-r1 CU-039-cabol REVIEW.md:1-8,25-31, CU-037-cabol w1-r1 REVIEW.md:98, CU-038-adabasic w1-r1 REVIEW.md:235-247, CU-030-karda w1-r1 REVIEW.md:300,391, flash_loan_pool.cabol:44-54,95-125, crowdsale_pool.cabol:118-122, FC05 ref.cabol:60-95
12. Compiler-catalogue verification (base pin = HEAD per check 6): `src/cps/transform.ml:2607-2637,2640,2705,2741-2755,2762,2856,2960-2995,3045,3197,3236-3264,3329,3353,3381,3540-3601`; `src/cps/transform_v3_helpers.ml:1013-1060,1672-1680,1785-1793,2164-2200 (+ bound_effective_endpoint doc),2883-2891,4011-4019,4620-4669`
13. Scalus enum encoding: `repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/uplc/builtin/ToDataMacros.scala:55-105,176-205,250-253` (read; corpus code never executed)
14. License: `head -4 …/cbc86fc5d5a2/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation"
15. Grammar: `docs/CABOL - Formal Grammar Specification.md` §§2-6 (FUNCTION catalogue lines 195-215 region; no CALL production — CBL-25's "floor not ceiling" note applies); `docs/Extended-Syntax-Summary.md:200-220`; WORK-ORDER-TEMPLATE.md:105-150

## 8. What I did NOT check

- No build, no `dune`, no `make` (ask prohibition). The installed `cabol` binary was used as-found and reported no staleness; its baseline equivalence rests on check 6 (no src drift) plus the diagnostic matching both VERIFICATION.md and the style guide's 2026-09-22 LOCK baseline note — I did not re-derive the binary from the pin.
- No execution of corpus code (law); scalus encoding verified by reading the macro source only. I did not run scalus or any Scala toolchain, so the ordinal encoding rests on source-reading of `ToDataMacros.scala` (zipWithIndex → constrData) — high confidence, not execution.
- The locked-route behavior of the spelled forms (post-lock parser does not exist at the base): whether the future locked route accepts probe CALLs inside tagged-LINKAGE artifacts is untestable today; CU-201's accepted combination is the standing precedent. Recorded as pending-route per A6.
- `value_of_input_asset` per-index semantics (transform.ml:2640) beyond its signature — my corrections use the script-scoped sums instead.
- `bound_effective_endpoint`'s exact PosInf failure mode beyond its doc comment ("will error at runtime"); the revise lane should confirm the tx-valid-to/finiteOrFail equivalence when spelling leg :136.
- Sibling-language artifacts of this unit (adabasic/cardalog/karda/pascard) — out of scope for this per-artifact review (their LIMITATIONS sections were read only where the cabol section cross-references them).
- The other 23 W1 units' cabol cells beyond the sampled precedents cited (CU-005/022/029/037/038/039/041/084/201) — F-6 flags the wave-wide doctrine question to the controller rather than auditing every cell.
- coverage.jsonl rows for the other CU-040 languages were read (lane/date fields) but not audited beyond the cabol-relevant facts.

## 9. Findings → class map (summary)

| Finding | Class | Severity | Disposition |
|---|---|---|---|
| F-1 false absolute-inexpressibility premise → reject-all skips CBL-28(a) | 1 fidelity | blocking | REVISE, corrections R-1 |
| F-2a "reviewed/accepted sibling CU-022" mischaracterization | 4-adjacent accuracy | non-REJECT; correct with revision | R-2 |
| F-2b ">72-col lines match CU-022 line-for-length" partly false | 4-adjacent accuracy | non-REJECT; correct record | R-2 |
| F-3 lane token `w1-cc-0040-cabol` vs coverage `w1-cu-040-cabol` | 5 provenance | observation, controller-side, wave-wide (STATUS.md T-16.2) | R-3 (gate) |
| F-4 date 2026-09-22 vs ledger 2026-09-23 | 5 provenance | observation, controller-side, wave-wide | R-3 (gate) |
| F-5 reviewer parenthetical beyond template token | 5 provenance | observation, no action | — |
| F-6 twin-unit probe-doctrine divergence (CU-039 ACCEPT) | cross-wave consistency | controller note | — |
| F-7 no ACCEPT path anywhere (CBL-07 shape) | 3 idiomaticity | folded into F-1; resolved by R-1 | R-1 |
