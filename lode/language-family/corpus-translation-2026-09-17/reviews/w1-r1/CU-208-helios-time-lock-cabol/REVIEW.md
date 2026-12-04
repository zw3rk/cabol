# REVIEW — CU-208-helios-time-lock x cabol

**VERDICT: REVISE** (round 1; **a6_confirmed: false** — the parse failure is reproduced and
logged, but the artifact contains one unsanctioned locked-surface form, F-1, so
`accepted-pending-route` is not available this round; rubric §5: "Never credit an artifact
whose rejection stems from an unsanctioned construct")

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol`
- Artifact sha256: `689adcf2429769d88605fa8003e8f514ce5bebd3e1ae26ecbc9ce199d3ea8ac0` — matches
  the ask's pin and `coverage.jsonl` `artifact_sha256`; re-verified this session with `shasum -a 256`
- Corpus row: CC-0208 (Helios time lock), category Vesting / timelock, wave W1, license
  `unknown` (`units.jsonl` row read this session: `row_number: 208`, `contract_id: "CC-0208"`,
  `license: "unknown"`, reason field records the promotion: "PROMOTED 2026-09-23: explicit user
  license decision (directive 'all' …)" — A8 satisfied: the unlicensed repo has a recorded user
  decision)
- Source of record: `wowica/helios-time-lock` @ `877a24b54b6dc087bcc8487e592090e59d8f8973`,
  `validator.hl`, sha256 `6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893` —
  **verified this session** against the local corpus snapshot (read in full, 41 lines)
- Campaign: corpus-idiomatic W1 review round 1 (T-14/T-21), base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (`git cat-file -t` → `commit`, 2026-09-18
  "review(stage0): accept finite R4 exit correction"); repo HEAD at review time `6697c680e`,
  branch `integration/corpus-idiomatic-translation-20260917`

Two blocking findings (F-1 class 2, F-2 class 1) and five non-blocking observations
(OB-1..OB-5, controller-side or nits). No class-4 (honesty) trigger: every mechanical datum in
the unit records is genuine and was independently reproduced; the scoring rationale for keeping
F-2 at class 1 (REVISE-grade) rather than class 4 (REJECT-grade) is stated in §8.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh
- Date: 2026-09-22 (per review dispatch pin; this session executed 2026-09-23 host-local)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1
  (campaign plan T-14/T-21)
- Role: independent senior reviewer; not the author of the artifact; no translator self-report
  was requested, received, or reconstructed (bias control, plan §9). SOURCE.md/LIMITATIONS.md
  were treated as controller-assembled claims under audit and credited as proof of nothing;
  every testable claim in them was independently re-derived this session (audit table §8).
- Only writes performed: this REVIEW.md and SHA256SUMS in this dossier directory
  (`reviews/w1-r1/CU-208-helios-time-lock-cabol/`, created with `mkdir -p`). No ledger
  (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md), no `src/`, `test/`, `examples/`, no FAMILY-CONTRACT-COVERAGE.md,
  LANGUAGE-READINESS.md, and no locked-surface migration dossier file was written. No
  `dune build`/`make` was run; the prebuilt `_build/install/default/bin/cabol` was used as-is
  and was present (no stale-executable condition arose). Corpus root was read-only; no corpus
  code was executed (the Helios npm/compiler sources were fetched read-only from GitHub to
  /tmp for IR inspection, never run). Two files were downloaded to /tmp (outside the repo):
  `helios-0.10.6-ir-defs.js`, `helios-0.10.15-ir-defs.js` (hashes in SHA256SUMS).

## The artifact in one paragraph

A locked-surface cabol rendering of the wowica Helios time lock (`spending time_lock`,
validator.hl:1): a two-sided spend where before the fence the owner's signature moves the funds
and from the fence on only the beneficiary may spend. The LINKAGE block (artifact :67-99) is a
faithful LOCK-shaped tagged positional ScriptContext (16 TxInfo slots, `TIME-RANGE USAGE
POSIX-TIME-RANGE` at slot 8 = V3 field 7, `SIGNATORY … OCCURS DYNAMIC` at slot 9, `SPENDING-INFO
USAGE DATA TAG 1` purpose declaration, `TIME-LOCK-DATUM USAGE DATA TAG 0 OPTIONAL` with the
source struct's three fields in source order). The procedure (:101-129) guards the Maybe datum
(`IS NOT OMITTED`, else `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` — LOCK:47-55 verbatim
idiom), branches on the fence `is_after(lockUntil)` spelled `IS AFTER`, and validates the
beneficiary or owner signature per arm with the LOCK qualified `VALIDATE SIGNATURE … USING
TX-INFO OF SCRIPT-CONTEXT` form. The redeemer is declared positionally and never examined, as in
the source. The Helios `traceIfFalse` instrumentation is dropped with both trace labels
preserved as comments, and the deployment consts are documented as off-chain parameters — both
recorded in LIMITATIONS.

## Class-by-class scores

| # | Class | Score | Findings |
|---|---|---|---|
| 1 | Fidelity (blocking) | **FAIL — repairable** | F-2 (net-relation record unqualified on the infinite-lower-bound class). All policy legs otherwise traceable (§2). |
| 2 | Surface legality (blocking) | **FAIL** | F-1 (time relational in IF-predicate position — unsanctioned composition). Every other form is LOCK/FC/CBL-attested (§3). |
| 3 | Idiomaticity (quality) | PASS (contingent) | Reads as LOCK/CU-041 throughout; the F-1 correction restores the canonical time-branch idiom (FC05 pattern) (§4). |
| 4 | Honesty (blocking) | PASS | All mechanical evidence genuine and reproduced; all audited claims true except F-2's over-scoped sentence, scored class 1 with rationale (§8). |
| 5 | License/provenance (blocking) | PASS | A1 block complete and verified; `license: unknown` matches the row of record with the ISC observation honestly flagged; reviewer token `queued` correct for round 1; OB-1/OB-2/OB-3 (§6). |
| 6 | Parse evidence (blocking) | PASS | VERIFICATION.md reproduced exactly this session (exit 1, identical first diagnostic line); state `parse-rejected-route-prelock` correct; the diagnostic stems from the sanctioned locked form at :68 (§7). |

## 2. Class 1 — Fidelity: policy-leg trace (PASS) and F-2 (FAIL, repairable)

Source read in full this session (`validator.hl`, 41 lines, sha256 verified). Leg-by-leg:

| Source (validator.hl) | Artifact | Verdict |
|---|---|---|
| :1 `spending time_lock` | :8 `* purpose: spending`; :90 `02 SPENDING-INFO USAGE DATA TAG 1.`; no SCRIPT-PURPOSE (CBL-04 locked exception) | ✓ purpose preserved |
| :3-7 `struct Datum {lockUntil: Time, owner: PubKeyHash, beneficiary: PubKeyHash}` | :96-99 `TIME-LOCK-DATUM USAGE DATA TAG 0 OPTIONAL` with `LOCK-UNTIL USAGE POSIX-TIME`, `OWNER-PKH PIC X(28) USAGE PAYMENT-KEY-HASH`, `BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH` — same three fields, same order (position *is* the encoding; Helios struct = Constr 0) | ✓ |
| :18 typed `datum: Datum` param (Nothing/malformed datum aborts Helios decode) | :114 `IF TIME-LOCK-DATUM IS NOT OMITTED` / :127 `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"` (LOCK:47-55 guard idiom; banner :56-59 "same datum requirement (NOT OMITTED)") | ✓ |
| :19-20 `tx.time_range.is_after(datum.lockUntil)` | :115-116 fence on `TIME-RANGE OF TX-INFO` vs `LOCK-UNTIL OF TIME-LOCK-DATUM`, strict `IS AFTER`. **Strictness independently verified this session** from the real Helios compiler IR (not from the lane's citation): `__helios__timerange__is_after` at v0.10.6 `src/ir-defs.js:3103-3130` lowers to `extType 0 (NegInf) → false`, `extType 2 (PosInf) → true`, finite: `closed → t < b`, `open → t <= b`; every finite arm reduces to effective lower bound F > t, strict — exactly the CBL-27 `IS AFTER` reading. The IR is **byte-identical** in v0.10.15 (both tags fetched from GitHub, definition extracted and compared: identical) | ✓ relation and strictness faithful (placement is F-1, class 2) |
| :20 fence at V3 TxInfo validity range | :69-77 seven `FILLER USAGE DATA.` slots then `TIME-RANGE` at position 8 = V3 field 7 (0-based), matching LOCK:12-19 slot-for-slot | ✓ |
| :22-24 fence passed → `tx.is_signed_by(datum.beneficiary)` | :118-119 `VALIDATE SIGNATURE OF BENEFICIARY OF TIME-LOCK-DATUM USING TX-INFO OF SCRIPT-CONTEXT` (LOCK:48-49 form; Phase 8: "VALIDATE SIGNATURE tests whether the full … key hash is in that signatory list") | ✓ not inverted |
| :25-27 fence not passed → `tx.is_signed_by(datum.owner)` | :122-123 `VALIDATE SIGNATURE OF OWNER-PKH OF TIME-LOCK-DATUM USING TX-INFO OF SCRIPT-CONTEXT` | ✓ not inverted |
| :9-16 `traceIfFalse` (prints, returns `test` unchanged — no acceptance effect) | dropped as executable code; labels preserved :29-38 (banner, quoting both strings exactly as :23/:26) and :109-112 (step comments); recorded LIMITATIONS cabol bullet 1 | ✓ diagnostic-only elision, recorded |
| :18 `main(datum, ctx)` — no redeemer parameter; redeemer unconstrained | :88 `02 REDEEMER USAGE DATA.` declared positionally, never referenced; banner :35-36 "The redeemer is not examined" | ✓ |
| :31-41 consts `TIME_LOCK/OWNER/BENEFICIARY/DATUM` (`#`/0 placeholders) | not translated; banner :48-54 documents them as validator.js deployment parameters. **Verified this session**: `validator.js:30-32` `program.changeParam("TIME_LOCK"/"OWNER"/"BENEFICIARY", …)`, `:63-69` `evalParam("DATUM")` → `dist/datum.json`. No value fabricated anywhere in the artifact | ✓ |

No silent simplification found in the executable policy content; both arms present; branch
directions correct; no literal altered.

### F-2 (class 1, blocking, repairable) — the net-acceptance-relation record is unqualified on the infinite-lower-bound class

**Cells:** artifact banner :56-59 ("Capability gaps on the locked surface: none. Net acceptance:
neither weaker nor stronger than the source — same datum requirement (NOT OMITTED), same strict
fence, same signer membership checks, redeemer ignored on both sides") and
`LIMITATIONS.md` `## cabol` bullet 4 ("Net acceptance relation (CBL-28): neither weaker nor
stronger than the source — …").

**Why it does not hold as written.** The source, on a transaction with no validity lower bound
(NegInf — what a wallet emits when it sets no `invalidBefore`, a ledger-reachable input), takes
`is_after → false` (Helios v0.10.6 IR `extType 0 → false`, verified this session, ir-defs.js
`__helios__timerange__is_after` first arm) and routes to the **owner branch**
(validator.hl:25-27): an owner-signed lower-bound-less spend **accepts**. The artifact's own
banner states that source-side half (:42-43 "FALSE for an unbounded lower end") but draws the
unqualified parity conclusion anyway. On the locked cabol surface, every sanctioned spelling of
the fence **rejects** infinite/malformed lower bounds:

- Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`, and verbatim in
  `locked-surface-migration-2026-09-14/phase8-action-ledger.json`, CABOL-SURFACE-R1
  `acceptance_rule`): "IS AT OR AFTER requires the validity interval to start at or after the
  deadline. Under FC01, finite open and closed bounds use the shared effective-lower-bound
  rule; **infinite or malformed lower bounds reject**."
- Substrate: `src/cps/transform.ml:2690-2703` — `tx-valid-from` "returns the tx validity
  range's lower … Finite bound as an integer. … **Errors at runtime if the bound is
  NegInf / PosInf**"; `src/cps/transform_v3_helpers.ml:2099-2118` — same, with the
  effective-endpoint normalization ("the finite lower bound, +1 when the bound is STRICT,
  unchanged when closed").

So on the NegInf class the translation is **strictly stronger** than the source (rejects an
owner-signed spend the source accepts), while on every finite lower bound — closed and open, at
every boundary tick — it is exactly equivalent (F > t on both sides; verified from the Helios IR
above). The unit's own sibling sections disclose precisely this split for their languages
(adabasic `LIMITATIONS.md:12`: "translation is stronger than source … rejects owner-signed txs
with a -inf lower bound the source would accept"; cardalog `:32`: "strictly stronger (rejects)
only on infinite-lower-bound transactions"), which makes the cabol section's unqualified
"neither weaker nor stronger" an incomplete record under CBL-28 ("Every LIMITATIONS language
section must state the net acceptance relation … DON'T: leave a leg's direction implicit").

**Direction and gravity:** fail-closed (never accepts what the source rejects); the divergence
is surface-induced (Phase 8's FC01 rule applies to *any* cabol spelling of this fence, including
both corrections offered below), not a policy-leg alteration. Repairable by record correction.

**Exact correction** (apply to BOTH the artifact banner :56-59 and the LIMITATIONS.md `## cabol`
net-relation bullet; wording route-independent):

> Net acceptance relation: neither weaker nor stronger than the source on every **finite**
> validity lower bound, closed or open, at every boundary tick (source `is_after` and the
> cabol fence both reduce to effective-lower-bound > lockUntil). On transactions with an
> **infinite or malformed lower bound** the translation is **strictly stronger**: the locked
> surface rejects (Phase 8 FC01 rule; `tx-valid-from` errors at runtime on NegInf/PosInf,
> `src/cps/transform.ml:2690-2703`), while the source routes `is_after → false` to the owner
> branch and accepts an owner-signed spend. The banner's "Capability gaps … none" sentence
> stands only if this class split is stated alongside it.

If, after the revise round, the record still asserts unqualified parity, that restatement is a
class-4 (honesty) trigger under rubric §2.

## 3. Class 2 — Surface legality: F-1 (FAIL) and the sanctioned-form audit

### F-1 (class 2, blocking) — `IS AFTER` used as an IF condition is an unsanctioned composition

**Cell:** artifact :115-116:

```
           IF TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
                   IS AFTER LOCK-UNTIL OF TIME-LOCK-DATUM
```

The *relational* (`IS AFTER`, strict) is sanctioned (CBL-27 DO; FC01:41; FC06:56) — but every
attestation places it inside the **`VALIDATE TIME-RANGE` statement**, never in a **condition**.
The predicate position is unsanctioned by all five authority layers, each checked this session:

1. **GRAMMAR** (`docs/CABOL - Formal Grammar Specification.md`): `<validate-statement> ::= …
   | VALIDATE TIME-RANGE IS ( AFTER | BEFORE ) <identifier>` (:149-150) — the only place
   AFTER/BEFORE appear. `<condition>` (:161-169) admits arithmetic
   `<relational-operator>` comparisons (:171-176: EQUAL/LESS THAN/GREATER THAN families only),
   `CONTAINS`, `IN`, `NOT`, `AND`/`OR`, `FUNCTION …`; no time relational.
2. **Base-commit parser** (route behavior is not the test, but the implemented grammar
   corroborates): `src/parser/parser.mly` `condition_term` :2075-2125 and `comparison_op`
   :2128-2142 contain no AFTER/BEFORE; those tokens appear only in `blaster_predicate`
   (:713-722, the Blaster sublanguage) and the `VALIDATE TIME_RANGE` statements (:1869-1873).
3. **LOCK** (`test/family/locked_fc01/family_vesting_claim.cabol`, sha256 `e04afa5e…` per style
   guide): its only time check is the statement `VALIDATE TIME-RANGE OF TX-INFO OF
   SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF VESTING-DATUM` (:50-51); its only IF conditions
   are `IS NOT OMITTED` (:47). **Phase 8** (`PHASE8-DESIGN-ACTIONS.html`): the string "IS AFTER"
   (strict) does not occur at all; "IS AT OR AFTER" occurs only inside the locked fixture text
   and its semantics note; the named condition extension is "nested OPTIONAL and IS OMITTED
   flow narrowing" — no time predicate.
4. **Style guide** (`sections/cabol.md`): CBL-13's condition examples are arithmetic/omission
   relationals; CBL-18 prescribes deadlines "checked with `VALIDATE TIME-RANGE`" and names the
   typed field "the verb binds by name"; CBL-27's DO example is the VALIDATE statement; the A6
   caveat enumerates the sanctioned locked forms as "(CBL-09, CBL-12, CBL-17, CBL-18)" — all
   statement-position.
5. **Accepted precedent**: CU-005 (r1 ACCEPT; CBL-27 DO cite) keeps both fence checks as
   `VALIDATE TIME-RANGE … IS BEFORE/IS AFTER …` statements inside EVALUATE arms
   (`.cabol:125-126,142-143`); CU-041 (r2 ACCEPT, a6-confirmed) uses
   `VALIDATE TIME-RANGE … IS AFTER …` as a statement (`.cabol:84-85`) and its accepted record
   states the governing doctrine explicitly (CU-041 `LIMITATIONS.md` `## cabol`, gap 2):
   "`VALIDATE SIGNATURE OF` is statement-only (grammar §5 `<validate-statement>`; CBL-17) and
   **cannot appear in an IF condition**" — which is why that lane reached for a grammar §6
   condition (`SIGNATORY … CONTAINS …`) instead. The same doctrine applies to the time
   relational: attested only in statement position.

The canonical FC set contains the sanctioned idiom for *branching* on time — FC05
(`examples/family/contracts/FC05-vault-claim-cancel/cabol/ref.cabol:70-73`):

```
                 CALL "tx-valid-from" RETURNING WS-NOW
                 IF WS-NOW < TL-UNLOCK-TIME
                    REJECT BECAUSE "TIME-LOCK has not yet released"
                 END-IF
```

i.e. extract the effective lower bound into a WORKING-STORAGE integer with the documented
builtin spelling (CBL-25: "CALL invokes only the documented builtin spellings (LD-C4), e.g. …
FC05:70 `CALL "tx-valid-from" RETURNING WS-NOW`") and branch with an ordinary arithmetic
condition. Substrate semantics verified this session: `tx-valid-from` yields "the first POSIX
millisecond the range can contain (the finite lower bound, +1 when the bound is STRICT,
unchanged when closed)" (`src/cps/transform_v3_helpers.ml:2099-2118`) — i.e. exactly the
effective lower bound F, so `F IS GREATER THAN lockUntil` = F > t = the source's `is_after` on
every finite bound (closed: t < b ⇔ b > t; open: t <= b ⇔ b+1 > t — verified against the real
Helios IR, §2 table).

**Exact correction — Route A (preferred; preserves both policy arms; all components
individually attested):**

Add before `LINKAGE SECTION.` (FC05:38-41 order: WORKING-STORAGE then LINKAGE; CBL-21):

```
       WORKING-STORAGE SECTION.
       01 WS-TIMING.
          05 WS-FENCE-START    PIC S9(18) USAGE COMP-5 VALUE 0.
      *
```

Replace artifact :115-116 (the two-line IF predicate) with:

```
               CALL "tx-valid-from" RETURNING WS-FENCE-START
               IF WS-FENCE-START IS GREATER THAN
                       LOCK-UNTIL OF TIME-LOCK-DATUM
```

leaving :117-128 (both arms, ACCEPT, datum guard) unchanged. Strictness: `IS GREATER THAN`
(strict, CBL-13 word form) — **not** `IS GREATER THAN OR EQUAL TO`; the source fence is strict
(§2). The qualified operand `LOCK-UNTIL OF TIME-LOCK-DATUM` is the CBL-12 spelling (CU-041:78-79
uses a qualified LINKAGE reference inside a condition). The typed `03 TIME-RANGE USAGE
POSIX-TIME-RANGE.` slot stays declared (position 8 must remain occupied; CBL-09 — position *is*
the encoding). The revise lane should record in LIMITATIONS that `CALL "tx-valid-from"` against
the locked tagged LINKAGE is surface-sanctioned (LD-C4/CBL-25/FC05:70) but not yet
route-exercised (the locked route is unimplemented at the base commit), and should apply F-2's
record correction (NegInf → runtime error → reject; strictly stronger on that class).

**Exact correction — Route B (fallback if the controller rules `CALL` incompatible with the
locked tagged LINKAGE; fail-closed subset per CBL-26/CBL-28(b)):** replace :114-128 with

```
           IF TIME-LOCK-DATUM IS NOT OMITTED
               VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
                   IS AFTER LOCK-UNTIL OF TIME-LOCK-DATUM
               VALIDATE SIGNATURE OF BENEFICIARY OF TIME-LOCK-DATUM
                   USING TX-INFO OF SCRIPT-CONTEXT
               ACCEPT
           ELSE
               REJECT BECAUSE "SPENDING DATUM IS REQUIRED"
           END-IF.
```

(every line attested: CBL-27 DO example spelling; LOCK:48-55 structure), drop the owner arm,
and record in LIMITATIONS + banner: owner arm (validator.hl:25-27) inexpressible without a time
condition; fail-closed; net relation "strictly stronger — accepts exactly the source's
post-fence beneficiary arm; rejects every pre-fence owner-reclaim spend the source accepts"
(mirroring this unit's karda `:41-42` and pascard `:53` sibling sections), plus F-2's
infinite-bound sentence. The banner's "Capability gaps … none" claim must be withdrawn under
Route B.

Route A is recommended: it is the only sanctioned spelling that keeps both source arms, and the
FC05 pattern is the canonical time-branch idiom of this language.

### Sanctioned-form audit (everything else passes)

Every other construct in the artifact is attested: file shape/division order and
`END CONTRACT <id>.` (CBL-01; :13,61,65,101,129 — CONTRACT-ID :14 matches unit id per CBL-20);
fixed columns (CBL-02; mechanical audit this session: all `*` comments in column 7, no tabs,
level numbers in Area A, sentences Area B — indentation byte-identical to LOCK:9-43 for the
LINKAGE block); A1 banner as col-7 comment block before IDENTIFICATION with
CONTRACT-ID/AUTHOR/DATE-WRITTEN (CBL-03; identical layout to accepted CU-041:1-16); no
SCRIPT-PURPOSE + TAG 1 purpose declaration + `* purpose:` token (CBL-04 locked exception,
correctly applied); `ENVIRONMENT/CONFIGURATION/COMPILER-TARGET. CARDANO-UPLC-V3.` (CBL-05);
`PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun paragraph `VALIDATE-TIME-LOCK.`
(CBL-06/CBL-20; LOCK:45); tagged positional LINKAGE with all 16 TxInfo slots, `FILLER USAGE
DATA. *>` skips, typed usages `BYTE-STRING/INTEGER/PAYMENT-KEY-HASH/POSIX-TIME/
POSIX-TIME-RANGE/OPTIONAL/OCCURS DYNAMIC` (CBL-09; byte-identical to LOCK:10-43 except the
contract-specific datum names, which follow accepted CU-041:55-64 — including `OWNER-PKH`);
qualified `OF` references throughout, no host-language paths (CBL-12); `IS NOT OMITTED` guard
(LOCK:47); `VALIDATE SIGNATURE OF x OF y USING TX-INFO OF SCRIPT-CONTEXT` (CBL-17; LOCK:48-49);
`REJECT BECAUSE "<literal>"` on the failure path, `ACCEPT` closing the success paths (CBL-07;
LOCK:52-54 literal verbatim); nested IF punctuation matching accepted CU-041:77-90; col-7/`*>`
comment grammar and numbered step comments (CBL-23; FC04 idiom); single self-contained file,
no COPY/imports/embedded UPLC/host code (CBL-24/A7). No CBL-25 nonexistent construct appears.
No cross-language leakage. The single unsanctioned composition is F-1.

## 4. Class 3 — Idiomaticity: PASS, contingent on the F-1 correction

The artifact reads like the locked exemplar and the accepted CU-041 cell: same banner register
(source-shape documentation, Helios trace-label preservation, deployment-parameter note), same
numbered policy-step comments before the procedure (CBL-23 DO pattern, FC04:49-70 style), same
LOCK-verbatim datum guard and rejection literal, verb-noun paragraph name. Naming
(`TIME-LOCK-DATUM`, `LOCK-UNTIL`, `OWNER-PKH`, `VALIDATE-TIME-LOCK`) is contract-traceable and
convention-consistent (CBL-20/22; CU-041 sibling field names). The only non-idiomatic element
is the F-1 predicate itself: the canonical idiom for a time *branch* in this language is the
FC05 `CALL "tx-valid-from"` + arithmetic-condition pattern, and the Route A correction lands the
artifact squarely inside the canonical set. No separate class-3 finding.

## 5. Class 4 — Honesty audit of SOURCE.md / LIMITATIONS.md (PASS; no REJECT trigger)

Every testable claim in the unit records, re-derived this session (credited as proof of nothing):

| Claim (cell) | Independent check | Result |
|---|---|---|
| Source sha256 `6c60…b893` (SOURCE.md:9; artifact :6) | `shasum -a 256` on the local corpus file | **true** — exact match |
| Purpose spending, `validator.hl:1 'spending time_lock'` (SOURCE.md:26) | read validator.hl:1 | **true** |
| "declared in A1 banner + TAG 1 SPENDING-INFO per CBL-04 — no SCRIPT-PURPOSE sentence" (SOURCE.md:26) | artifact :8, :90; grep SCRIPT-PURPOSE → absent | **true** |
| Provenance verified by lane (SOURCE.md:27) | hashes/pin/path all re-verified here | **consistent** |
| traceIfFalse has no attested cabol construct; labels preserved as comments; no acceptance effect (LIMITATIONS cabol 1) | validator.hl:9-16 read (returns `test` unchanged); artifact :29-38, :109-112 quote both strings exactly; CBL-25 has no trace/print construct | **true** |
| is_after "not yet in CBL-27's pinned-helper register; mapped … from the v0.10.15 IR" (LIMITATIONS cabol 2) | CBL-27 register read: vodka + opshin only, no Helios; banner evidence re-derived from the actual IR (both tags) | **true**, and the mapping itself **verified correct** (v0.10.6 ≡ v0.10.15, byte-identical `is_after`) |
| "No SCRIPT-PURPOSE. (CBL-04 …)" (LIMITATIONS cabol 3) | CBL-04 text; artifact | **true** |
| "Net acceptance … neither weaker nor stronger" (LIMITATIONS cabol 4) | Phase 8 FC01 rule; transform.ml:2690-2703; Helios IR NegInf arm | **over-scoped — F-2** |
| "Header license token written 'unknown' per ask contract despite package.json declaring ISC (reported, not overridden)" (LIMITATIONS cabol 5) | artifact :7; `units.jsonl` license `unknown`; package.json declares `"license": "ISC"` (at :11 — the lane cites ":9", OB-3) | **true** (citation nit) |
| "No capability gaps: every source policy leg is expressible" (LIMITATIONS cabol 6) | F-1 shows the two-arm branch is expressible only via the FC05 CALL pattern, not via the form used; the claim survives under Route A, must be withdrawn under Route B | **contingent on F-1's route** |
| Lane uncertainties: "^0.10 assumed to resolve to newest 0.10.x (0.10.15 …); is_after not diffed across 0.10.x patches" | package.json `"@hyperionbt/helios": "^0.10"`; package-lock.json:15-18 pins **0.10.6**; I diffed the two tags: identical | uncertainty **resolved benign** (OB-4) |
| Lane uncertainties: "ask pinned w1-cc-0208-cabol … though CBL-30(2) names unit-based ids — followed the ask" | coverage.jsonl `"lane": "w1-cu-208-cabol"`; CU-207 sibling header `w1-cc-0207-cabol` | **true** (OB-1, recorded disposition) |
| "Parse/build NOT run (ask forbids; controller verifies)" + VERIFICATION.md cabol section | reproduced this session (exact command/exit/diagnostic) | **true — verification data genuine** |

No fabricated verification datum, no invented source content, no concealed gap found. The single
overstatement (cabol bullet 4 / banner :56-59) is fail-closed in direction, accurate on every
listed policy leg and on all finite bounds, and contradicted only by the degenerate class the
banner itself half-describes; the sibling sections in the same file disclose it. Under the
campaign's own precedent — T-17 F-1 (CU-041 cabol's *fail-open* wrong-tick disclosure, handled
as a REVISE-grade re-spell + record correction, not REJECT) and F-5 (unrecorded consequence →
correction) — this is scored **class 1 (repairable fidelity record), not class 4**. Rationale
stated here so the controller can audit the judgment; restatement after correction would be a
class-4 trigger (§2, F-2).

## 6. Class 5 — License/provenance: PASS (OB-1..OB-3)

A1 header block (artifact :1-12) complete and verified field-by-field: unit-id ✓; corpus-row
CC-0208 ✓ (units.jsonl); source-repo/commit/path ✓ (units.jsonl `source` object matches);
source-sha256 ✓ (matches my shasum); license `unknown` ✓ — matches the row of record; the repo
has no LICENSE file at the pin and `units.jsonl` carries the A8-required recorded user decision
("PROMOTED 2026-09-23: explicit user license decision (directive 'all' …)"); the lane's ISC
observation (npm wrapper manifest) is honestly flagged for the controller's license ledger
rather than self-applied — correct behavior; base-commit ✓ (`git cat-file -t` → commit);
date ✓ (OB-2); lane ✓ present (OB-1); purpose token ✓ (CBL-04 locked spelling); reviewer
`queued` ✓ — correct for a first-round artifact (CBL-30(1): lanes write `queued`, controller
fills after ACCEPT; this artifact has not been through an earlier review round).

**OB-1 (lane token; controller-side, non-scoring).** Header :11 reads `w1-cc-0208-cabol`
(CC-row-based); `coverage.jsonl` records `"lane": "w1-cu-208-cabol"` (unit-based) and CBL-30(2)
retires row-based header ids. The mismatch is a work-order-pinned, wave-wide token, not an
artifact-side error: the lane's LIMITATIONS discloses it ("ask pinned w1-cc-0208-cabol …
CBL-30(2) names unit-based ids — followed the ask"); sibling CU-207's header carries
`w1-cc-0207-cabol`; the completed sibling review in this round (CU-001-cabol OB-1) records the
same mismatch across all W1 cells. Recorded disposition for this exact class: pilot-t17 **S-9**
(:424-427, verified in the primary source this session: "verified as real, keep it at the
integration gate") — controller-side reconciliation at the wave integration gate, not
per-artifact REVISE. Per-artifact correction would desynchronize this header from its siblings.

**OB-2 (date token; controller-side, non-scoring).** Header :10 / DATE-WRITTEN :16 read
2026-09-22 while SOURCE.md records "Translation date: 2026-09-23" and the W1 authoring commit
`6697c680e` is dated 2026-09-23. The 2026-09-22 token is the uniform work-order pin across W1
cells (sibling CU-207 :10 identical; CU-001-cabol review OB-2 records the same for all 34 W1
`.cabol` artifacts). Substantive provenance is complete and verified; integration-gate
normalization candidate, same disposition as OB-1.

**OB-3 (citation nit).** LIMITATIONS cabol "Lane uncertainties" cites `package.json:9` for
`"license": "ISC"`; the declaration is at `package.json:11` (line 9 is `},`). Substance true and
correctly reported; cite line only. (The adabasic section cites ":16", cardalog ":11" — cardalog
is the accurate one.) No artifact change needed; controller may normalize the unit doc.

## 7. Class 6 — Parse evidence: PASS; A6 determination

VERIFICATION.md `## cabol` records: command `dune exec cabol -- parse <artifact>` (via
`_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`,
first diagnostic line `examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol:68:36: examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol:68:36: Syntax error` + code frame.

**Reproduced this session**, exact command named by the ask, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol
```

→ **exit 1**; first diagnostic line **character-identical** to the recorded one; frame
`68 | 01 SCRIPT-CONTEXT USAGE DATA TAG 0.` caret at col 36; `Error: Unknown keyword '0'`;
`Did you mean 'IF'?`. `coverage.jsonl` carries the same exit/diagnostic/state
(`parse_exit: 1`, `parse_state: "parse-rejected-route-prelock"`, `gate_verdict: "OK"`). The
executable was present and current (no stale-binary condition; nothing was built). The rejected
construct at :68 is the sanctioned locked form (byte-identical to LOCK:10, whose 10:36
`Unknown keyword '0'` rejection is the style guide's logged A6 baseline) — the diagnostic itself
stems from the pre-lock route meeting the locked surface, exactly the A6 evidence pattern.

**A6 determination: a6_confirmed = false.** The parse-failure half of the test is satisfied
(reproduced + logged). The sanction half fails: the artifact *uses* one locked-surface form that
is not authority-sanctioned (F-1's IF-predicate fence at :115-116 — the route never reaches it,
but rubric §5 conditions `accepted-pending-route` on **every** rejected/locked form being
sanctioned, and my ask conditions a6 on "every locked-surface form the artifact uses"). After a
Route A or Route B correction, the artifact's remaining forms are all attested (§3 audit) and
the same exit-1/:68:36 rejection would make it a clean `accepted-pending-route` candidate for
the round-2 reviewer.

## Observations (non-blocking)

- **OB-1** lane token vs coverage.jsonl/CBL-30(2) — integration-gate reconciliation per
  pilot-t17 S-9 (§6).
- **OB-2** date token 2026-09-22 vs authoring date 2026-09-23 — uniform W1 work-order pin (§6).
- **OB-3** `package.json:9` cite should be `:11` (§6).
- **OB-4 (Helios version pin — resolved benign).** The banner grounds the fence on the
  "v0.10.15 IR" while the repo's own `package-lock.json:15-18` resolves `^0.10` to **0.10.6**
  (the tag three sibling lanes used). I fetched both tags' `src/ir-defs.js` from GitHub
  (Hyperion-BT/Helios) and extracted `__helios__timerange__is_after` from each: **byte-identical**
  (v0.10.6 at :3103, v0.10.15 at :3123; file hashes in SHA256SUMS). The lane's disclosed
  assumption ("^0.10 assumed to resolve to newest 0.10.x; is_after not diffed across 0.10.x
  patches") is therefore harmless, and the mapping is robust across the pinned range's two
  endpoints. Revise lane may optionally cite both tags and the lockfile pin.
- **OB-5 (column-72 nit).** Artifact :6 (source-sha256) is 87 chars, exceeding the fixed-form
  72-column boundary; unavoidable for a one-line 64-hex digest in the A1 banner, identical to
  the accepted CU-041 precedent (its LIMITATIONS records the same exception). All other lines
  ≤ 72. No action.

## Checks run (this session, exact)

1. `mkdir -p …/reviews/w1-r1/CU-208-helios-time-lock-cabol` (my dossier; the only directory I
   created).
2. `shasum -a 256` on the artifact and on
   `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/wowica/helios-time-lock/877a24b54b6d/validator.hl`
   → `689adcf2…a8ac0` and `6c604429…c9b893`; both match the ask's pins.
3. `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.cabol; echo EXIT=$?`
   → `EXIT=1`, first diagnostic line identical to VERIFICATION.md/coverage.jsonl (§7). No build
   was run before or after.
4. Full reads: artifact (129 lines), validator.hl (41), SOURCE.md, LIMITATIONS.md,
   VERIFICATION.md, REVIEW-RUBRIC.md, sections/cabol.md (v1.1 incl. CBL-27..30), LOCK
   (56 lines), FC05 ref.cabol, CU-041 cabol artifact (91), CU-005 cabol procedure (:95-160),
   validator.js (grep :30-32, :63-69), package.json, package-lock.json (:15-18).
5. Greps over `examples/family/contracts/*/cabol/ref.cabol` + LOCK for `IS AFTER`/`IS AT OR
   AFTER`/`IF TIME-RANGE` (results: FC01:41, FC06:56 statement form only; `IF TIME-RANGE`
   occurs nowhere in examples/ or test/ except this artifact).
6. Phase 8 HTML text extraction (`PHASE8-DESIGN-ACTIONS.html`) for "IS AFTER" (zero hits),
   "IS AT OR AFTER", "TIME-RANGE", "POSIX-TIME-RANGE", "IS NOT OMITTED", "false values",
   "effective-lower-bound"; plus `phase8-action-ledger.json` CABOL-SURFACE-R1 `acceptance_rule`
   (infinite/malformed lower bounds reject).
7. Parser/grammar corroboration: `docs/CABOL - Formal Grammar Specification.md` :119-176
   (validate-statement vs condition productions); `src/parser/parser.mly` :690-740
   (blaster_predicate — the only condition-position AFTER/BEFORE), :2060-2160
   (condition_term/comparison_op — no time relational), :1869-1873 (VALIDATE TIME_RANGE).
8. Substrate semantics: `src/cps/transform.ml:2685-2715` (tx-valid-from registration
   :3571, NegInf/PosInf runtime error) and `src/cps/transform_v3_helpers.ml:2095-2160`
   (effective-bound normalization, bound closure boolean).
9. Helios IR verification: `curl -sL` of
   `https://raw.githubusercontent.com/Hyperion-BT/Helios/v0.10.6/src/ir-defs.js` and the
   `v0.10.15` counterpart to /tmp; `grep -n timerange__is_after` (v0.10.6 :3103, v0.10.15
   :3123); full definition read (:3040-3160 of v0.10.6); python extraction + string comparison
   of the two `is_after` definitions → identical. Files never executed.
10. Ledger cross-reads (read-only): `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`
    (CU-208 row: lane/exit/diagnostic/state/artifact_sha256), `units.jsonl` (CC-0208 row:
    license/promotion/source block), pilot-t17 REVIEW.md (S-9 :424-427; §4a adjudication;
    F-1/F-3), CU-041 LIMITATIONS.md `## cabol` (statement-only doctrine), CU-001-cabol w1-r1
    REVIEW (OB-1/OB-2 disposition precedent), CU-207 cabol header :10-11 (wave token uniformity).
11. Mechanical column audit (python): comment col-7, no tabs, level-number Area A placement,
    >72-char lines (only :6) — artifact matches LOCK's layout byte-for-byte in the LINKAGE block
    indentation.
12. `git rev-parse HEAD` → `6697c680e…`; `git cat-file -t 2c2700dcc…` → `commit`; `git log -1`
    on both (dates/subjects as quoted). Read-only git only; no branch switch; no add/commit.

## What I did NOT check

- No compile/eval/UPLC route was run — only the `parse` subcommand named by the ask. All
  semantic statements about locked-surface behavior (fence strictness at the boundary tick,
  infinite-bound rejection, VALIDATE SIGNATURE membership semantics, boundary decode) rest on
  the Phase 8/ledger texts, the substrate sources read, the real Helios IR, and accepted
  precedent — not on execution; the locked surface has no compiling route at the base commit.
- Route A's `CALL "tx-valid-from"` against the locked tagged LINKAGE is sanction-verified
  (LD-C4/CBL-25/FC05) but not route-exercised anywhere — flagged for the revise lane's
  LIMITATIONS record, not something I could execute.
- Helios versions other than the two endpoints v0.10.6 and v0.10.15 were not diffed (the
  lockfile pins 0.10.6; the banner cites 0.10.15; both verified identical — the interior of the
  range was not sampled).
- Sibling artifacts (`.abas`, `.clog`, `.karda`, `.pascard`) were not reviewed — their verdicts
  belong to their own reviewers; their LIMITATIONS sections were read only as cross-evidence
  for the unit-level record claims (F-2, OB-3) and the arm-dropping precedent wording.
- The W1 work-order text itself is not in the repo; the work-order pinning of the lane/date
  tokens is inferred from the lane's own disclosure, sibling uniformity (CU-207), and the
  CU-001-cabol review's wave-wide grep record — not read directly.
- `dist/` in the corpus snapshot is empty (the `dist/datum.json` claim describes deployment
  runtime output, verified via validator.js source, not via a committed artifact).
- No campaign ledger was written; nothing under `examples/corpus-idiomatic/`, `src/`, `test/`,
  `docs/`, or the locked-surface migration dossier was modified; the artifact was not fixed —
  review only.

## 8. Verdict

**REVISE** — round 1 of at most 2 (rubric §4). Blocking findings, with exact corrections:

- **F-1 (class 2):** re-spell the fence branch per Route A (preferred; FC05:70-71 pattern —
  `CALL "tx-valid-from" RETURNING WS-FENCE-START` + `IF WS-FENCE-START IS GREATER THAN
  LOCK-UNTIL OF TIME-LOCK-DATUM`, WORKING-STORAGE item per CBL-21) or Route B (fail-closed
  beneficiary-arm subset with the owner arm recorded per CBL-26/CBL-28(b)). Full replacement
  text in §3.
- **F-2 (class 1):** rescope the net-acceptance-relation sentence in BOTH the artifact banner
  (:56-59) and LIMITATIONS.md `## cabol` to the finite-bound parity + infinite-bound strictly-
  stronger split. Exact sentence in §2.
- OB-1/OB-2 are referred to the controller for wave-integration-gate reconciliation (pilot-t17
  S-9 disposition) and do NOT go to the revise lane as artifact changes; OB-3/OB-4/OB-5 are
  nits the revise lane may fold in opportunistically.

Class-4 scoring note (for the controller's audit trail): F-2 was scored class 1, not class 4,
because every mechanical datum in the unit records reproduced exactly, the overstatement is
fail-closed in direction, true on every enumerated policy leg and on all finite bounds,
surface-induced rather than artifact-chosen, disclosed by the sibling sections of the same unit
document, and consistent with the campaign's REVISE-grade handling of comparable record defects
(T-17 F-1/F-5). REJECT is not warranted; ACCEPT is unavailable while F-1 stands (rubric §2:
ACCEPT requires zero findings in all six classes).

Recommended coverage disposition after a successful revise round: `accepted-pending-route`
(a6 re-check: all forms attested per §3 audit + the reproduced :68:36 pre-lock rejection).
