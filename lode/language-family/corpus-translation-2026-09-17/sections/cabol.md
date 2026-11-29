# STYLE-GUIDE — CABOL (`.cabol`)

Corpus-idiomatic campaign T-06 section. Rules `CBL-nn` are citable from work
orders and reviews. Distilled, with quotes, from:

- **LOCK** — `test/family/locked_fc01/family_vesting_claim.cabol`
  (sha256 `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`,
  re-verified 2026-09-22), the byte-locked idiomatic anchor.
- **FC00–FC07** — `examples/family/contracts/FC0{0..7}-*/cabol/ref.cabol`
  (the canonical example set).
- **AUTH/LEDGER** — `lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
  (sha256 `454ed2ab…f9bf4`, re-verified) and
  `lode/language-family/locked-surface-migration-2026-09-14/phase8-action-ledger.json`
  (actions FAM-1/2, LD-C1..C5, C7).
- **GRAMMAR** — `docs/CABOL - Formal Grammar Specification.md`;
  **V3** — `docs/CABOL - Plutus V3 Update.md`;
  **TYPES** — `docs/CABOL_DATA_TYPES.md`;
  dossier `06-CABOL-LANGUAGE-ROLE.md` ("CABOL narrates": institutional,
  procedure-shaped readability).

## Surface-baseline caveat (checklist A6)

Verified 2026-09-22 at base `2c2700dcc`:

- `direnv exec . dune exec cabol -- parse <file>` → **exit 0** for all eight
  FC00–FC07 `ref.cabol` files.
- Same command on **LOCK** → **exit 1**,
  `Error: Unknown keyword '0'` at `10:36` (the locked
  `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line) — matching `HARNESS.md`.

The locked-surface forms sanctioned by LOCK/AUTH (CBL-09, CBL-12, CBL-17,
CBL-18) are therefore **expected to be rejected by today's pre-lock route**.
Never weaken an artifact to satisfy the old route; record the reproduced
diagnostic and mark the row `accepted-pending-route` (plan §8 A6). `GRAMMAR`
is a floor, not the ceiling: it omits accepted forms the canonical set uses
(`SCRIPT-PURPOSE.`, `ACCEPT.`, `CALL`, `SET`, `EXIT PERFORM`); LOCK and the
parse-verified FC set are the authorities.

---

## 1. File header and provenance

**CBL-01 — Four divisions, fixed order, one contract.** A CABOL artifact is
exactly IDENTIFICATION → ENVIRONMENT → DATA → PROCEDURE, closed by
`END CONTRACT <CONTRACT-ID>.` DO (FC01:1-5, 45; LOCK:1-5, 55):
`IDENTIFICATION DIVISION.` / `CONTRACT-ID. AIKEN-VESTING.` … `END CONTRACT AIKEN-VESTING.`
DON'T: extra or missing divisions, or a bare tail — FC00:7-13 documents that
IDENTIFICATION+PROCEDURE with no ENVIRONMENT/DATA "does not parse".

**CBL-02 — COBOL fixed columns.** Division/paragraph names start in Area A
(col 8, i.e. seven leading spaces); sentences start in Area B (col 12+);
full-line comments put `*` in col 7 (`      *`). DO: every FC file and LOCK
maintains these columns. DON'T: free-format/left-margin code or tab
indentation (LD-C1 locks "correct COBOL fixed columns").

**CBL-03 — Provenance lives in IDENTIFICATION + a `*` comment block.** Use
`CONTRACT-ID.`, `AUTHOR. "<literal>".`, `DATE-WRITTEN. "<date>".` (FC01:2-4),
then a column-7 comment banner carrying every A1 field: corpus unit id, row
id, upstream repo + pinned commit + path, source sha256, license identifier,
campaign base commit, translation date, lane id, reviewer id. DO (FC01:6-9):
`* CABOL implementation of Aiken vesting contract` style banner; long form
FC05:6-32 documents datum shapes in the banner. DON'T: prose in an invented
paragraph — `REMARKS.` appears only in the superseded v1.0 design doc
(correction banner at its lines 1-8) and is not in GRAMMAR §2.

**CBL-04 — Purpose and policy identity in the header.** State
`SCRIPT-PURPOSE. SPENDING.` / `. MINTING.` (FC00:3, FC04:6; A9 purpose
preservation) — EXCEPT on the locked inline tagged LINKAGE: an artifact that
uses the locked tagged LINKAGE boundary must NOT emit `SCRIPT-PURPOSE.`
Phase 8 LD-C3 is unconditional here: `TAG 1` on SPENDING-INFO is the one
purpose declaration, and "SCRIPT-PURPOSE cannot accompany this linkage
description" (the locked fixture LOCK:1-5 carries no SCRIPT-PURPOSE). On the
locked surface, state the purpose in the A1 header banner instead
(`* purpose: spending`) together with the TAG 1 declaration. Correction
record: Qwen smoke review round 1 (2026-09-22, finding F-1a) — the earlier
"DON'T drop SCRIPT-PURPOSE because LOCK omits it" clause misread why LOCK
omits it. A minting policy declares
`MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` exactly as FC04:5 does.
DON'T: hardcode a fabricated policy-id literal, or add SCRIPT-PURPOSE to a
tagged-linkage artifact.

## 2. Validator / entry-point structure

**CBL-05 — ENVIRONMENT carries the target.** DO (FC01:10-12, all FC files):
`ENVIRONMENT DIVISION.` / `CONFIGURATION SECTION.` /
`COMPILER-TARGET. CARDANO-UPLC-V3.` DON'T: `SOURCE-COMPUTER.`/`OBJECT-COMPUTER.`/
`NETWORK IS MAINNET.` — those are v1.0-design-doc relics, not in GRAMMAR §3.

**CBL-06 — Named paragraphs; one SCRIPT-CONTEXT binding.** Every paragraph is
named and verb-shaped; on the locked surface bind the context explicitly.
DO (LOCK:45-46): `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` / `CLAIM.`;
canonical bare form (FC07:33-34): `PROCEDURE DIVISION.` / `VALIDATE-GIFT.`
DON'T: unnamed paragraphs (FC00:7-13: "no paragraph name … does not parse");
a multi-record `USING datum redeemer ctx` list — dossier 06:102-104 shows
that only as explicitly illustrative, not grammar.

**CBL-07 — Every path ends in ACCEPT; failures REJECT BECAUSE.** Fall-through
guards early, `ACCEPT.` last. DO (FC03:63-67):
`CHECK-THRESHOLD.` / `IF WS-PRESENT IS LESS THAN THRESHOLD` / `REJECT BECAUSE "Insufficient signatures"` / `END-IF.` / `ACCEPT.`
Give each branch a distinct reason literal (FC04:53, 62, 68: three different
messages). DON'T: silent no-op failure branches, `ACCEPT.` as a guard, or
omitting the reason literal on policy rejections.

## 3. Datum / script-context access

**CBL-08 — One `01 SCRIPT-CONTEXT` in LINKAGE; datum lives under
SCRIPT-INFO.** Name the `05` groups after the contract. DO (FC01:16-31):
`01 SCRIPT-CONTEXT.` / `05 SCRIPT-TRANSACTION. …` / `05 VESTING-REDEEMER. …` / `05 SCRIPT-INFO.` / `10 VESTING-DATUM. …`
DON'T: pre-V3 separate `01 DATUM-RECORD.` / `01 REDEEMER-RECORD.` records
(V3 §2 shows that shape only as "Before (Pre-V3)"), or a
`TRANSACTION SECTION` — removed per V3 §3, absent from GRAMMAR §4, and
superseded by LD-C3's "one inline, tagged LINKAGE record".

**CBL-09 — Locked surface: tagged positional declaration with typed USAGEs.**
Declare the ScriptContext by Constr position with `USAGE DATA TAG n`, skip
unwanted fields with `FILLER USAGE DATA.` + `*>` comment, and type the fields
you use. DO (LOCK:10-22, 31-43):
`01 SCRIPT-CONTEXT       USAGE DATA TAG 0.` / `02 TX-INFO           USAGE DATA TAG 0.` / `03 FILLER         USAGE DATA. *> inputs` / `03 SIGNATORY PIC X(28) USAGE PAYMENT-KEY-HASH OCCURS DYNAMIC.` / `03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.` (with `BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH`, `DEADLINE USAGE POSIX-TIME.`)
DON'T: renumber or silently drop positional fields (position *is* the
encoding), and don't approximate typed usages with plain `PIC` — the typed
`PAYMENT-KEY-HASH` / `POSIX-TIME` / `POSIX-TIME-RANGE` / `OPTIONAL` /
`OCCURS DYNAMIC` forms are what FAM-2/LD-C3 lock. Expect the current route to
reject these lines (A6 caveat above).

**CBL-10 — Canonical (pre-lock) shape: FILLER placeholders with comments.**
When following the FC shape, declare every context slot you skip as
`FILLER PIC X(1)` and say what it stands for. DO (FC07:17-25):
`05 GIFT-REDEEMER.` / `10 FILLER PIC X(1).` with comment
`* SCRIPT CONTEXT — VALIDATE SIGNATURE consults txInfo via the V3 preamble.`
DON'T: declare only the fields you like in invented positions.

**CBL-11 — Real V3 fields bind via `FIELD-INDEX`.** DO (FC03:32-33):
`10 TX-SIGNATORY FIELD-INDEX SIGNATORIES PIC X(28) OCCURS 10 TIMES.`
(FC04:33, 36: `FIELD-INDEX INPUTS`, `FIELD-INDEX MINT`). DON'T: guessing a
V3 field by writing its ordinal as a bare `OCCURS` child — point the named
V3 field explicitly.

**CBL-12 — Qualified access with `OF`.** DO (LOCK:48-51):
`VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT`
(GRAMMAR §6 qualified-reference). DON'T: host-language paths —
`txInfo.signatories`, `TxInfo.Signatories`, `ctx.tx_info[i]`, `datum.beneficiary`
are Aiken/Pascal/Python/Haskell spellings and are rejected in review.

## 4. Conditionals and control flow

**CBL-13 — COBOL word relationals inside IF/ELSE/END-IF.** DO (FC03:64,
FC04:52): `IF WS-PRESENT IS LESS THAN THRESHOLD`, `IF WS-COUNT IS NOT EQUAL TO 1`;
locked omission guard (LOCK:47): `IF VESTING-DATUM IS NOT OMITTED`.
DON'T: C-family operators `==`, `!=`, `&&`, `||` or braces — they are foreign
syntax; prefer the word forms even though bare `<`/`=` parse (FC05:71).

**CBL-14 — EVALUATE on an identifier, always with WHEN OTHER.** DO (FC06:45-61):
`EVALUATE ACTION` / `WHEN "CLAIM" …` / `WHEN "REFUND" …` / `WHEN OTHER` / `REJECT BECAUSE "Invalid HTLC action"` / `END-EVALUATE.`
Unknown redeemer/datum shapes are policy failures, not omissions.
DON'T: a WHEN chain without WHEN OTHER, or `switch`/`match` expressions.
`EVALUATE TRUE` is grammar-legal (GRAMMAR §5) but unexercised by the
canonical set — flag it to review before using it in an artifact.

**CBL-15 — Sum-type datums: EVALUATE MATCHING … WHEN CONSTR n (binds).**
Document the Constr tags in the banner, declare the per-arm bind targets in
DATA DIVISION, dispatch by tag. DO (FC05:68-88):
`EVALUATE MATCHING VAULT-DATUM` / `WHEN CONSTR 0 (TL-OWNER-PK, TL-UNLOCK-TIME) …` / `WHEN OTHER` / `REJECT BECAUSE "datum shape not recognised"` / `END-EVALUATE.`
DON'T: Aiken-style `when datum is {…}` destructuring, or inventing
`MATCH …` / `case` syntax.

**CBL-16 — Bounded PERFORM for iteration; PERFORM paragraph for sub-checks.**
DO (FC03:52-61):
`PERFORM VARYING WS-IDX FROM 1 BY 1 UNTIL WS-IDX > 5 … END-PERFORM.` with
`ADD 1 TO WS-PRESENT` inside and `PERFORM CHECK-THRESHOLD.` after.
`EXIT PERFORM` leaves the innermost loop (LD-C5). DON'T: `while`/`for`
expressions or unbounded loops — every loop bound must be a
declared literal or field (see CBL-25 on the missing list-length intrinsic).
Recursive `PERFORM` (direct/mutual paragraph cycles) is admitted: paragraphs
in a cycle lower through shared call/return with `WORKING-STORAGE` threaded
as state, and depth is bounded only by the on-chain execution budget.

## 5. Timing / deadline and signer checks

**CBL-17 — Signer checks are `VALIDATE SIGNATURE OF`.** Single-signer policy
DO (FC07:37): `VALIDATE SIGNATURE OF BENEFICIARY.`; locked qualified form DO
(LOCK:48-49): `VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM USING TX-INFO OF SCRIPT-CONTEXT`.
DON'T: `FUNCTION VERIFY-ED25519-SIGNATURE(...)` for "did this party sign the
tx" — that builtin is for raw payload signatures; and don't hand-roll a
membership scan where one VALIDATE applies. (Aggregates like N-of-M
thresholds are the exception: FC03's `CONTAINS` + counted `PERFORM` is the
canonical pattern.)

**Amendment to CBL-17 (residual-closure R1 lane C1, 2026-10-07).**

The membership condition's left operand spells the signatory list as
the bare declared identifier (resolved hierarchically through the
tagged LINKAGE): `IF SIGNATORY CONTAINS <pkh>`. The OF-qualified
spelling (`IF SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT CONTAINS …`) is
not a word-form and never parses. DO (CU-017:159):
`IF SIGNATORY CONTAINS AC-INITIATOR OR SIGNATORY CONTAINS AC-RECIPIENT`.
DON'T: qualify the CONTAINS left operand, or replace a disjunctive or
inverted signer policy with stacked `VALIDATE SIGNATURE` guards
(conjunction-only, reject-on-absent) — a disjunction spells as the
membership condition, an N-of-M aggregate as CONTAINS + counted
PERFORM (FC03), and signed-⇒-reject as the membership condition under
REJECT.

**CBL-18 — Deadlines are `PIC S9(18) COMP-5` (POSIX ms) checked with
`VALIDATE TIME-RANGE`.** Canonical DO (FC01:41, FC06:56):
`VALIDATE TIME-RANGE IS AFTER DEADLINE.`; locked qualified form DO
(LOCK:50-51): `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AT OR AFTER DEADLINE OF VESTING-DATUM`
with the range typed in LINKAGE (LOCK:19): `03 TIME-RANGE USAGE POSIX-TIME-RANGE.`
Name the typed range field `TIME-RANGE` as LOCK does — the verb binds it by
name. DON'T: ad-hoc comparisons against self-invented context field names
(TIME_VALIDATION_GUIDE:13-27 shows nested fields are the fragile path), and
don't shift units (ms) or use unsigned `9(18)` for time.

**CBL-19 — No wall clock exists.** The only time input is the transaction
validity range; there is no `CURRENT-TIME`/`NOW` intrinsic in the GRAMMAR §6
function catalogue. DON'T: invent `FUNCTION NOW`, "current slot", or
deadline-versus-now logic — express time policy only against the validity
range or datum fields, else record a capability gap (CBL-26).

## 6. Naming conventions

**CBL-20 — Contract and paragraph names.** `CONTRACT-ID` is uppercase,
hyphenated, traces to the source contract; for corpus artifacts derive it
from the unit id (e.g. `CU-012-VESTING` → `CONTRACT-ID. CU-012-VESTING.`).
Paragraphs are verb-noun: `VALIDATE-VESTING` (FC01:35), `CHECK-THRESHOLD`
(FC03:63), `CLAIM` (LOCK:46). DON'T: camelCase or lowercase ids
(`SimpleValidator` appears only in the historical V3 doc), or purpose-free
names (`MAIN.`, `RUN.`) — the canonical set never uses them.

**CBL-21 — `WS-` prefix for WORKING-STORAGE scratch.** DO (FC03:25-27):
`01 WS-COUNTERS.` / `05 WS-PRESENT PIC 9(2) VALUE 0.` / `05 WS-IDX PIC 9(2) VALUE 0.`
(TYPES:150-154 same convention). DON'T: undeclared temporaries or scratch
items hidden in LINKAGE — LINKAGE is the on-chain boundary only.

**CBL-22 — PIC conventions follow the exemplars, not the prose docs.**
Signer hashes and key hashes `PIC X(28)` (raw bytes: FC01:30, FC03:44,
LOCK:21), tx-id/digest bytes `PIC X(32)` (LOCK:36, FC06:39), times and
amounts `PIC S9(18) USAGE COMP-5` (FC03:45, FC04:39), fixed action words
`PIC X(10)` with `88`-level condition names (FC06:26-27):
`88 CLAIM VALUE IS "CLAIM".` DON'T: the hex-text `PIC X(56)` PKH convention
from TYPES:14-17 (no canonical example or LOCK uses it for datum fields),
floating point, `PIC 9(18)V` decimals, or renamed level words.

## 7. Comments, layout, scope

**CBL-23 — Column-7 `*` full-line comments, `*>` inline tails, banner
continuations.** DO (LOCK:12-13): `03 FILLER USAGE DATA. *> inputs`;
numbered policy steps as comments (FC04:49-70: `*    1. The authorising
UTxO must be among the spent inputs.`). DON'T: `//`, `#`, `--`, `/* */`,
docstrings, or blank-line-separated "paragraph prose" outside the comment
grammar.

**CBL-24 — Artifacts are single, self-contained files.** The campaign layout
ships exactly one `<UNIT-ID>.cabol` per unit (plan §6; A3 bans imports).
Keep all declarations inline; do not use `COPY`/copybooks in campaign
artifacts (LD-C7 sanctions copybooks in the language, but not here), no
pseudo-`import`, no embedded UPLC, no host-language code (A7).

## 8. Expressibility gaps of the locked surface

**CBL-25 — These constructs do NOT exist; never write them.** A translation
needing one records a gap (CBL-26) instead of inventing syntax (plan §3, A3):

- `PROGRAM-ID.` — the implemented keyword is `CONTRACT-ID` (v1.0 doc
  correction banner, lines 1-8; GRAMMAR §2). Dossier 06's `PROGRAM-ID`
  schematic is explicitly illustrative (dossier 06:81).
- `FILE SECTION` / `FD` — never built (v1.0 correction banner).
- `TRANSACTION SECTION` — removed (V3 §3); all context via LINKAGE (LD-C3).
- `REMARKS.` — not in GRAMMAR §2.
- Parameterized subroutines — `PERFORM <paragraph>` passes nothing
  (recursive `PERFORM` threads `WORKING-STORAGE`/`LINKAGE` values per
  call through shared call/return); `CALL`
  invokes only the documented builtin spellings (LD-C4), e.g. FC06:48
  `CALL "sha256" USING PREIMAGE RETURNING WS-HASH`, FC05:70
  `CALL "tx-valid-from" RETURNING WS-NOW`. There is no user-defined
  FUNCTION/PROCEDURE definition, no type aliases (TYPES:3).
- List/occurs length intrinsic — the GRAMMAR §6 catalogue has `LENGTH-BYTES`
  but no list length; loops run to declared bounds (FC03:52-53,
  `OCCURS n TIMES`/`OCCURS DYNAMIC` is a declaration, not a runtime count).
  Dynamic-count signatory scans beyond `VALIDATE SIGNATURE` are a gap.
- `GO TO`, `GOBACK`, `STOP RUN`, `NEXT SENTENCE`, multiple `RETURNING`
  points — absent from GRAMMAR §5; only `EXIT PERFORM` exists (LD-C5).
- `STRING`/`UNSTRING`, `INSPECT … REPLACING`, pointer/reference semantics —
  `INSPECT` is tallying-only (GRAMMAR §5:145-147).
- Floating point / decimals — integers only; money is lovelace/token
  quantity in `S9(18) COMP-5`.
- Whole-record structural equality and arbitrary Data introspection beyond
  the shipped intrinsic catalogue and documented `CALL` spellings — treat as
  a gap, not a place to improvise.

**CBL-26 — Gap law.** If the source contract's policy cannot be expressed
with the constructs above, translate the expressible subset faithfully and
write the missing behavior into the unit's `LIMITATIONS.md` (per language,
explicit "none" when empty — A10), citing the CBL-25 bullet. Never invent
syntax, silently drop a policy branch, or strengthen a deadline/signer check
beyond the source (A2, honesty rule §9.4).

---

### Checks run for this section (2026-09-22)

- `shasum -a 256` on AUTH HTML and LOCK: both match plan §5 pins
  (`454ed2ab…`, `e04afa5e…`).
- `direnv exec . dune exec cabol -- parse examples/family/contracts/FC0*/cabol/ref.cabol`
  → exit 0 ×8 (canonical set parses on the current route).
- `direnv exec . dune exec cabol -- parse test/family/locked_fc01/family_vesting_claim.cabol`
  → exit 1, `Error: Unknown keyword '0'` at `10:36` (locked forms
  pending-route, A6).

---

## v1.1 additions (2026-09-23, post-pilot)

Added after the Stage 1 pilot and the T-17 whole-pilot review
(`lode/language-family/corpus-translation-2026-09-17/reviews/pilot-t17/REVIEW.md`,
verdict REVISE, all five blocking findings applied). Numbering continues
CBL-01..CBL-26; cite the new rules as CBL-27..CBL-30.

**CBL-27 — Pinned helper mappings (per helper, not per language).** The
boundary reading of a source time-fence helper is pinned BY THE HELPER, never
re-judged per cell or per language: the pilot proved this language can spell
both readings (`IS AFTER` vs `IS AT OR AFTER`), so "the rule made me" is never
a justification. Ground (T-17 F-1/F-2 and the thread-(a) adjudication,
`reviews/pilot-t17/REVIEW.md` §2 and §4a):

- vodka/cocktail `valid_after(t)` (sidan-lab/vodka **0.1.23**, the templates'
  aiken.lock pin) is **STRICT** on the effective lower bound F (closed `b`→`b`,
  open `b`→`b+1` ms): closed arm `b > t`, open arm `b >= t` ⇔ `b+1 > t`,
  non-finite → False — every finite arm reduces to `F > t`. Spell it
  **`IS AFTER`**. DO (CU-005 `.cabol:142-143`, r1 ACCEPT; CU-041 `.cabol:84-85`,
  the F-1 re-spell): `VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT IS AFTER
  LOCK-UNTIL OF VESTING-DATUM.` DON'T: `IS AT OR AFTER` for this helper — that
  was CU-041's one-tick fail-open (closed lower bound `b == lock_until` accepts
  where the source rejects), the pilot's only true cross-language semantic
  contradiction. `valid_before(t)` is the mirror image on the effective upper
  bound: `< t`.
- opshin `contains(make_from(d), r)` is **INCLUSIVE** — the whole validity
  range at or after `d`, `F >= d`. Spell the `>=` family: **`IS AT OR
  AFTER`** (CU-112 `.cabol:81-82`, r1 ACCEPT). Preserve the helper difference:
  the same datum deadline takes `IS AFTER` under vodka and `IS AT OR AFTER`
  under opshin.

Ground each mapping in the artifact's records with one citation: the pilot
review dossier (F-1/F-2), the CU-005 precedents, and the pinned corpus's own
off-chain drivers, which state the strict requirement in terms
(`vesting/offchain/meshjs/vesting.ts:217,219` "invalidBefore strictly after
lockShortSlot", `lockShortSlot + 1`;
`vesting/offchain/pycardano/vesting.py:452,474` "validity_start must be
strictly after lock_until_slot (valid_after check)").

**CBL-28 — Posture ladder for inexpressible legs.** When a source policy leg
cannot be expressed on this surface, take the highest rung of the ladder and
record the choice: (a) **expressible-subset faithful translation** — the
default; (b) **fail-closed** — `REJECT BECAUSE "…"` (CBL-07) or a tightened
`VALIDATE`/`VALIDATE SIGNATURE` — when the leg cannot be expressed and
accepting would authorize unverified state transitions; (c) **documented
fail-open** ONLY when the source's own leg is a no-op-ish accept this surface
cannot constrain (the CU-084 pascard bare-accept case). When the whole policy
is inexpressible, reject-all is a permitted posture (the CU-017 adabasic
shape). Every LIMITATIONS language section must state the net acceptance
relation against the source — weaker / stronger / "neither weaker nor
stronger" — the exact sentence round-1 review forced into CU-017's cardalog
section in place of a false "fail-closed" claim (pilot-t17 §5; unit
`LIMITATIONS.md`, "Net acceptance relation (review round 1, F-2/C3)").
DON'T: leave a leg's direction implicit, or claim fail-closed without the net
relation sentence.

**CBL-29 — Row-subject selection rule for contract-free rows.** When the
pinned source defines no on-chain validator (off-chain tx builders, native
scripts, wallet drivers), render the strongest on-chain policy the row
actually contains — a native m-of-n script outranks a plain
wallet-signature leg — disclose the subject choice in the artifact banner and
LIMITATIONS together with the dropped alternative, and keep the choice
consistent across the unit's languages (the controller reconciles per unit).
Recorded near-miss: CU-032, where three languages rendered the MultiSigWallet
`Timelock.MOf` m-of-n policy and two the single-owner wallet leg — each cell
individually disclosed, but the unit told two policy stories (pilot-t17 §4b,
thread (b)).

**CBL-30 — Campaign conventions (reviewer tokens, lane ids, parameter
relocation).** (1) The provenance header's reviewer token is written
`queued` by lanes and filled ONLY by the controller, per A11/A12, after
ACCEPT (pilot census S-7: 49/50 accepted artifacts correctly carried
`queued`; never self-fill). (2) Lane ids are unit-based,
`wave-<unit-slug>-cabol`, matching coverage.jsonl; the pilot's CC-row-based
`pilot-cc-NNNN-cabol` header ids are retired (S-9). (3) A source validator
parameter with no locked construct relocates to the decoded datum by default —
disclosed in the banner and LIMITATIONS as an instance/trust-model change
(parameter selection moves to output-datum configuration). Where datum
relocation would change the policy, the disclosed-placeholder alternative is
the `TO_BE_FILLED_BY_COMPILER` + `VALUE SPACES` spelling: DO (CU-084
`.cabol:50`, r2-verified) `05 WS-COUPLED-POLICY-ID PIC X(28) VALUE SPACES.`
with the banner note that the compiler rejects a VALUE literal narrower than
the PIC width, so SPACES defers initialization to deployment. DON'T:
fabricate a source value, or leave the parameter undeclared.


---

## Gap-closure W1 stage additions (2026-10-03)

Applied verbatim from lane VC's REGISTER PROPOSAL (review-ACCEPTed;
full evidence in `lode/language-family/gap-closure-2026-10-03/lanes/VC-REPORT.md`).

Cite as an amendment to the cabol register
(`corpus-translation-2026-09-17/sections/cabol.md`). CBL-25's CALL
sentence and CBL-26 are unchanged; the sanctioned spellings are added
to the CALL catalogue CBL-25 already documents (LD-C4). Proposal:
append the following block after CBL-30 (numbering continues
CBL-31..CBL-32; the CBL-25 CALL bullet gains the pointer sentence
quoted in CBL-31).

---

**CBL-31 — Value probes are CALL spellings, not invented syntax.**
Per-side value reads, folds, presence censuses, and distinct-asset
enumerations are spelled as documented CALL builtins (LD-C4; CBL-25
CALL sentence): `sum-output-value-of-asset`,
`sum-reference-input-value-of-asset`, `sum-input-lovelace`,
`sum-output-lovelace`, `count-tx-outputs-at-script-with-asset`,
`count-tx-inputs-at-script-with-asset`, `count-output-assets`,
`count-input-assets`, `count-mint-assets`,
`value-of-nth-input-asset`, `value-of-nth-output-asset`. The
input-side fold and the mint quantity keep their existing names
`value-spent-of-asset` and `value-of-mint-asset` — prefer the
existing spelling. An empty-string policy AND name pair reads the
side's lovelace (`sum-output-value-of-asset "" ""`), the same
convention the at-script sums already use. Value-level equality is a
quantity comparison: for each contract-relevant asset, compare the
side sums; assert the expected asset-shape with the count probes;
never write a "value equals value" verb — it does not exist. DO
(AMM reserve check, FC-shaped):

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "sum-input-value-at-script"
                    USING POOL-SCRIPT POOL-POLICY POOL-NAME
                    RETURNING WS-RESERVES.
               CALL "sum-output-value-at-script"
                    USING POOL-SCRIPT POOL-POLICY POOL-NAME
                    RETURNING WS-PAYOUT.
               IF WS-RESERVES IS NOT EQUAL TO WS-PAYOUT
                  REJECT BECAUSE "pool token not conserved"
               END-IF.
               CALL "count-tx-outputs-at-script-with-asset"
                    USING POOL-SCRIPT POOL-POLICY POOL-NAME
                    RETURNING WS-CARRIED.
               IF WS-CARRIED IS LESS THAN 1
                  REJECT BECAUSE "continuing output carries no pool token"
               END-IF.
               ACCEPT.
```

DON'T: `IF OUTPUT-VALUE OF TX IS EQUAL TO INPUT-VALUE OF TX`
(whole-value equality verb — does not exist; enumerate the relevant
assets through the probes instead), or a runtime-index read without
an out-of-range guard when the index comes from datum/redeemer data —
the probe fails closed, so spell the accept path assuming the index
is in range only after the count guard:

```cobol
      * DON'T: unguarded datum-supplied index into positional read
               CALL "value-of-nth-output-asset"
                    USING WS-DATUM-INDEX POOL-POLICY POOL-NAME
                    RETURNING WS-AMOUNT.
```

**CBL-32 — Runtime-indexed positional reads fail closed; guard the
index first.** `value-of-nth-{input,output}-asset i` walks to the
i-th element at runtime; an index past the last element (or negative)
errors the script. When `i` originates from datum or redeemer data,
guard it with a count or occurs bound before the read. DO:

```cobol
               CALL "count-tx-inputs-at-script"
                    USING POOL-SCRIPT
                    RETURNING WS-POOL-INPUTS.
               IF WS-POOL-INPUTS IS LESS THAN WS-REQUESTED-INDEX
                  REJECT BECAUSE "requested input index out of range"
               END-IF.
               CALL "value-of-nth-input-asset"
                    USING WS-REQUESTED-INDEX POOL-POLICY POOL-NAME
                    RETURNING WS-AMOUNT.
```

DON'T: reading `value-of-nth-*` with an unguarded datum index and
treating the failure as a zero amount — the probe never substitutes 0
for an absent position.

---

*Checks run for this report: §3 records the round-2 commands verbatim
(including the compile-gate regression check against the pre-fix
helpers) and §4 the round-2 digests + route exits; the round-1 record
is retained beneath each as history.*


---

## Gap-closure W2 stage additions (2026-10-03)

Applied verbatim from lane I-C's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/IC-REPORT.md`).

Verbatim, ready to paste into
`corpus-translation-2026-09-17/sections/cabol.md` (numbering continues
after CBL-30; CBL-25/CBL-26 amendments included).

---

**CBL-25 (amendment — replace the CALL-catalogue bullet and the
identity gap):** In the CBL-25 list, the bullet

> Parameterized subroutines — `PERFORM <paragraph>` passes nothing;
> `CALL` invokes only the documented builtin spellings (LD-C4), e.g.
> FC06:48 … There is no user-defined FUNCTION/PROCEDURE definition …

now reads "`CALL` invokes only the documented builtin spellings
(LD-C4) **as amended by CBL-51**", and the final bullet

> Whole-record structural equality and arbitrary Data introspection
> beyond the shipped intrinsic catalogue and documented `CALL`
> spellings — treat as a gap, not a place to improvise.

gains the exception "**except own-script identity, which CBL-51
sanctions** (an artifact must still never invent its own script hash
as a literal — FAM-2)."

**CBL-26 (amendment):** After "… citing the CBL-25 bullet." insert:
"*Exception:* an own-identity leg (the contract's own script
credential/hash, role-token equality, outputs-at-own-script probes) is
no longer a CBL-26 gap — CBL-51 expresses it on the surface. Record a
CBL-26 gap for identity legs only where the running purpose carries no
own credential (CERTIFYING/VOTING/PROPOSING, where the I-C forms are
compile-time rejects) or where *another* party's script identity is
needed."

**CBL-51 — Own-script identity comes from the context, never a
literal.** (renumbered from CBL-31 on 2026-10-14, ruling 12) State the running validator's own credential/hash with the
five I-C CALL forms; never `SELECT`-deploy or hardcode the contract's
own script hash to approximate it (FAM-2: the compiler never hashes a
label to invent an identity).

- DO (role-token: "is this output/datum credential MINE?"):

```
       CALL "own-script-credential" RETURNING WS-OWN-CRED.
       CALL "script-credential-equals"
            USING ROLE-CREDENTIAL OF ROLE-DATUM WS-OWN-CRED
            RETURNING WS-IS-MINE.
       IF WS-IS-MINE IS NOT EQUAL TO 1
          REJECT BECAUSE "credential is not this script's".
```

- DO (continuing-output / value-at-own-script probes; SPENDING):

```
       CALL "count-tx-outputs-at-own-script" RETURNING WS-CONTINUE-COUNT.
       IF WS-CONTINUE-COUNT IS NOT EQUAL TO 1
          REJECT BECAUSE "no single continuing output at own script".
       CALL "value-paid-to-own-script"
            USING EXPECTED-POLICY-ID EXPECTED-ASSET-NAME
            RETURNING WS-PAID.
```

- DON'T: `SELECT OWN-SCRIPT ASSIGN TO SCRIPT-HASH "ab…"` used as
  "my hash" (a deployment literal, not context identity — the exact
  approximation CBL-51 retires); comparing hashes with
  `FUNCTION` string equality before validating the credential tag;
  or any of the five forms under CERTIFYING/VOTING/PROPOSING (compile
  reject: ScriptInfo carries no own credential for those purposes).

---

*Checks run for this section (2026-10-04, branch `family/ic-gap01`):*
`dune build -j 1` exit 0; `test_call_cps.exe` 153/153 OK (12 new);
`test_call_statement.exe` 5/5 OK (1 new); `test_features.exe` 20/20 OK
(2 new); full `dune test -j 1` = the recorded base-failure set only;
`make test-golden-uplc`/`make compile-examples` red at base, zero
lane-added failures; LOCK sha256 + five route exits byte-identical
before/after; FC00–FC07 parse exit 0 ×8.

---

Applied verbatim from lane T-C's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/TC-REPORT.md`).

*(controller applies; register file untouched by this lane per COMMON-LAWS)*

**Amendment to CBL-18** (append to the rule text):

> Upper-bound fences mirror the lower-bound pair: `VALIDATE TIME-RANGE IS
> BEFORE` is the strict reading (vodka `valid_before`: effective upper end
> `< t`), `VALIDATE TIME-RANGE IS AT OR BEFORE` the inclusive reading
> (effective upper end `<= t`); see CBL-52 for the finite-bound law.

**New rule CBL-52 — Validity upper-bound fences and the finite-bound law.**

> **CBL-52 — Upper-bound fences are `IS BEFORE` (strict) and
> `IS AT OR BEFORE` (inclusive); they are FALSE on a non-finite upper
> bound.** (renumbered from CBL-31 on 2026-10-14, ruling 12) The upper fence reads the transaction validity range's
> effective inclusive upper endpoint — a closed upper bound `v` counts as
> "valid through v" (endpoint `v`), a strict upper bound `v` as endpoint
> `v-1` — and compares it against a POSIX-ms bound operand: `IS BEFORE t`
> accepts iff `endpoint < t` (the vodka `valid_before` mirror, per
> CBL-27's helper-pinned strictness), `IS AT OR BEFORE t` accepts iff
> `endpoint <= t`. A fence demanding a finite upper bound is FALSE when
> the interval's upper bound is `NegInf`/`PosInf` — fail-closed, never a
> wall clock (CBL-19), never a sentinel integer. The endpoint also stays
> readable as a value via `FUNCTION TX-VALID-TO()` /
> `CALL "tx-valid-to" RETURNING WS-END` (closure-decoded).
>
> DO (strict, vodka-templated units — CU-005/CU-112 valid_before shape):
>
> ```cobol
> VALIDATE TIME-RANGE IS BEFORE EXPIRY OF VESTING-DATUM.
> ```
>
> DO (inclusive — opshin `contains`-style upper leg, WS bound):
>
> ```cobol
> VALIDATE TIME-RANGE IS AT OR BEFORE WS-EXPIRY.
> ```
>
> DON'T: approximate an upper fence with the lower-bound readings
> (`IS AFTER`/`IS AT OR AFTER` read the range's START, CBL-27 — a
> one-tick-to-infinite fail-open swap); DON'T test the fence's direction
> by hand-rolling `FUNCTION TX-VALID-TO() < t` arithmetic — the bare
> lookup errors (rather than reading FALSE) on infinite bounds, while the
> fence spellings own the fail-closed decode; DON'T spell the strict
> reading as `IS AT OR BEFORE` (or vice versa) — the helper's pinned
> strictness chooses the spelling, never the translator's convenience.

**CBL-25/CBL-26 annotation** (the gap-law lists stay, with this row
narrowed):

> Row narrowed 2026-10-04 (lane T-C): the validity upper bound is no
> longer a CBL-25 gap — `IS BEFORE` / `IS AT OR BEFORE` (CBL-52) express
> the strict/inclusive upper fences with fail-closed infinite handling.
> The locked qualified subject form (`VALIDATE TIME-RANGE OF TX-INFO OF
> SCRIPT-CONTEXT IS …`, LOCK:50-51) remains pending-route.

---

Applied verbatim from lane M-C's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/MC-REPORT.md`).

Amendment to `lode/language-family/corpus-translation-2026-09-17/sections/cabol.md` —
apply verbatim (controller-owned file; numbering continues after CBL-30):

---

**CBL-53 — COMPUTE arithmetic: glyph `*` and `/`, word `MOD`; zero-divisor
law.** (renumbered from CBL-31 on 2026-10-14, ruling 12) Fee/price/bond arithmetic is expressed in COMPUTE expressions (and
the same expressions inside IF conditions) with the glyph operators
`COMPUTE WS-TOTAL = WS-PRICE * WS-QTY.` / `COMPUTE WS-SHARE = WS-POT /
WS-N.` and the COBOL word form `COMPUTE WS-PARITY = WS-N MOD 2.` — `MOD`
binds at the `*`/`/` tier, so `A + B MOD 2` is `A + (B MOD 2)`. Sign
semantics are fixed by the lowered builtins and must not be re-derived
per artifact: `/` truncates toward zero (`quotientInteger`), `MOD` takes
the divisor's sign (`modInteger`); for a consistent divide/mod pair on
possibly-negative operands use `FUNCTION DIVIDE-INTEGER`/`FUNCTION
MOD-INTEGER` (floor pair) or `FUNCTION QUOTIENT-INTEGER`/`FUNCTION
REMAINDER-INTEGER` (truncating pair) instead of mixing the glyph with
the word form. A literal-zero divisor never compiles: `X / 0` is the
validator's `STMT002` diagnostic, `X MOD 0` / `X MOD ZERO` is the
parser's located `PARSE-040`; a runtime zero divisor (from datum data)
fails the script on-chain — never write a guard that substitutes a
default value. `MOD` takes simple operands on both sides; compute a
compound sub-expression into a WORKING-STORAGE item first (the parser's
`PARSE-039` says so at the MOD word). DO (parity over a datum field,
CU-229 idiom):

```cobol
       COMPUTE WS-PARITY = WS-NIBBLE MOD 2.
       IF WS-PARITY IS EQUAL TO 0
          REJECT BECAUSE "even branch"
       END-IF.
```

DON'T: `COMPUTE X = ( WS-A + WS-B ) MOD 2.` (compound operand —
`PARSE-039`), `COMPUTE X = WS-N MOD 0.` (`PARSE-040`), `*` as a leading
comment asterisk after tokens on the same line (a `*` following any token
is MULTIPLY — full-line comments live in column 7, CBL-02/23), and
C-family spellings (`%`, `%%`, `**` — no exponentiation exists; CBL-25).

Also amend the CBL-25 list: strike nothing (word-form arithmetic was
never listed), but the CBL-26 gap-law citations for "modulo not
expressible" should now cite CBL-53 instead — modulo IS expressible as
`FUNCTION MOD-INTEGER` (pre-existing) and word `MOD` (this lane); what
remains a gap is only compound-operand MOD and arbitrary-precision floor
division spelled infix.

---

---

Applied verbatim from lane S-C's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/SC-REPORT.md`).

Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(numbering continues CBL-01..CBL-30). The substrate lane adds no
artifact-writable surface; the rule records that fact so reviewers can cite
it when the FE lanes land mixed-leg composition.

---

**CBL-54 — Substrate composition seam is not surface; mixed-leg programs
cite their lanes, not the backend.** (renumbered from CBL-31 on 2026-10-14, ruling 12) The backend fragment module now exposes
a leaf-fragment constructor (`Residual_sc_fragment.leaf_term`), bound-vs-bound
integer comparisons (`bound_int_at_least`, `bound_int_greater_than`), and a
CountUnique threshold-from-bound-variable combinator
(`bounded_authorized_signer_count_at_least_bound{,_in_context}`) — the seams
the V-P/V-A/R-K/R-P lanes recorded as their ACL-blocked follow-ups
(gap-closure W2, S-C lane). These are **implementation-layer names, not CABOL
spellings**: no artifact may reference them, and no new `.cabol` construct
exists (CBL-25 unchanged). A translation whose policy needs a mixed body
(a value predicate leg composed with a legacy fragment leg) keeps the
CBL-26 gap law until the language's own lane wires the composition and its
register row is amended; when that happens, the artifact cites its language's
sanctioned spelling, never the backend combinator names.

DO (unchanged surface; express the policy in the sanctioned predicates and
record any mixing need as a gap):

```cobol
      * Policy: owner signed AND payout carried the asset.
           VALIDATE SIGNATURE OF OWNER.
      * (value leg: per-language sanctioned predicate spelling, when the
      *  language's register amends to allow mixed bodies)
```

DON'T — invent a spelling for "compose with the fragment route"
(`COMPOSE WITH Residual_sc_fragment.leaf_term`, `USE COMBINATOR
bound_int_at_least`), reference backend identifiers in an artifact or its
LIMITATIONS as if they were language features, or claim mixed-leg
composition before the language's own lane lands it.

---

---

Applied verbatim from lane D-S's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/DS-REPORT.md`).

Cabol register (CBL-55, new — controller files; number continues
CBL-01..CBL-30):

```markdown
**CBL-55 — Datum-schema references resolve against the mined product
library.** (renumbered from CBL-31 on 2026-10-14, ruling 12) A cabol artifact that names a corpus datum module spells the
reference as a CALL literal in the datum-schema family:
`CALL "datum-schema-<module>" RETURNING <var>.` where `<module>` is the
mined module in either spelling (CamelCase `<T>DatumV1` as
Karda/AdaBasic import it, or snake_case `<t>_datum_v1` as CardaLog
imports it); resolution is checked at compile time and `<var>` binds the
module's declared primary Constr tag. DO (the lane's own probe,
test/family_datums/test_datum_schema_hook.ml):
`CALL "datum-schema-vesting_datum_v1" RETURNING WS-TAG.` Unknown modules
in the family are located compile-time errors that name near-miss
spellings — DO check the spelling against the library's known set
(`src/family_datums/`) before shipping. DON'T: import a datum module
with an invented name or inline a fabricated shape (CBL-25 gap law
still applies — the module set is the mined census, not a free
namespace); DON'T pass USING parameters to a schema reference; DON'T
treat a shape-unrecorded module (e.g. `factory_datum_v1`) as tag-0 —
it is a located error, not a default.
```

CBL side-effects noted (no register text change proposed):

- **CBL-24 (single self-contained files, A3 bans imports):** unaffected —
  the CALL family carries no file inclusion; the module reference is a
  checked name, not a copybook (LD-C7 stays the only copybook route).
- **CBL-25 (gap law, "no type aliases / no user-defined types"):**
  unaffected — the library is substrate-side; an artifact still declares
  its LINKAGE records inline (CBL-08/09/10); the schema reference yields
  a tag integer, not a type.
- **CLG-15 (cardalog) row "datum modules not resolvable products"** and
  the sibling KRD/ABA/PAS register rows recording the same gap: the
  library layer that those rows deferred to now exists; the per-language
  flips belong to lanes D-P/D-A/D-K/D-L (they should cite this report's
  mli when amending their registers).

Controller note (recorded collision, 2026-10-13, not renumbered): the
register carries six entries numbered CBL-31: Value probes are CALL
spellings (lane VC, line 409); Own-script identity comes from the
context (lane I-C, line 533); Upper-bound fences are `IS BEFORE`
and `IS AT OR BEFORE` (lane T-C, line 594); COMPUTE arithmetic
(lane M-C, line 648); Substrate composition seam is not surface
(lane S-C, line 704); Datum-schema references resolve against the
mined product library (lane D-S, line 746). Cite them by title or
lane, not by number alone.

---

## Gap-closure Q-R stage additions (2026-10-04)

Applied verbatim from lane QR-cabol's REGISTER PROPOSAL (review-ACCEPTed;
evidence in `lode/language-family/gap-closure-2026-10-03/lanes/QRcabol-REPORT.md`).


Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned file). Numbering continues after CBL-30; cite as
**CBL-33** (CBL-31 is taken by the W2 lanes' time-fence/identity/arithmetic
rows).

---

**CBL-33 — The locked surface parses; spell it as LOCK spells it.**
The base `parse` route accepts the locked FC01 surface (QR lane,
2026-10-04): tagged positional LINKAGE (`USAGE DATA TAG n [OPTIONAL]`,
`FILLER USAGE DATA.` with `*>` tails), typed USAGEs
(`PAYMENT-KEY-HASH`, `POSIX-TIME`, `POSIX-TIME-RANGE`, `BYTE-STRING`,
`INTEGER`), `OCCURS DYNAMIC`, integer entry levels `02`–`06`,
`PROCEDURE DIVISION USING SCRIPT-CONTEXT.`, `IF x IS [NOT] OMITTED`,
`VALIDATE SIGNATURE OF s [OF rec]* [USING TX-INFO OF SCRIPT-CONTEXT]`,
`VALIDATE TIME-RANGE [OF TX-INFO [OF SCRIPT-CONTEXT]] IS [AT OR]
AFTER/BEFORE <operand>`, `IS GREATER/LESS THAN OR EQUAL TO`, and
qualified `EVALUATE MATCHING` scrutinees. The A6 caveat is retired for
these spellings: a new artifact that spells them parses; never record
`accepted-pending-route` for one again. Two boundaries stay pinned:
(a) **the route is not the compiler** — `IS [NOT] OMITTED` parses but
fails closed at compile until the locked-surface lowering lane lands
(CBL-28(b) posture; never work around it with a condition-name or a
sentinel), and the level-number family must stay internally consistent
(01/02/03/04 or 01/05/10/15 — a mixed record like a 04 group with a 05
child is refused with PARSE-041 rather than accepted with a re-nested
tree); (b) the bare `*` after tokens is still MULTIPLY — only the `*>`
digraph comments (DEF-C-10 stands as amended).

DO (LOCK:10-22 shape, parses exit 0 at HEAD):

```cobol
      * ScriptContext = Constr 0 [TxInfo, Redeemer, ScriptInfo]
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           IF VESTING-DATUM IS NOT OMITTED
               VALIDATE SIGNATURE OF BENEFICIARY OF VESTING-DATUM
                   USING TX-INFO OF SCRIPT-CONTEXT
               VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
                   IS AT OR AFTER DEADLINE OF VESTING-DATUM
               ACCEPT
           END-IF.
```

DON'T: mix level families inside one record (04 parent, 05 child —
PARSE-041, located); spell the omission test as a declared 88-level or
sentinel compare to dodge the compile fail-closed; write a bare `*`
where the `*>` digraph is meant (`COMPUTE X = A * B` is multiply at any
column); or record `accepted-pending-route` for any spelling CBL-33
lists.

**Amendment to CBL-33 (residual-closure R2 lane CO, 2026-10-08; round-2
re-review ACCEPT).** Boundary (a) corrected — the omission check is now
LOWERED (the "not the compiler" sentence and its CBL-28(b) posture are
superseded); the level-family sentence stands unchanged:

(a) `IF <field> IS [NOT] OMITTED` (field: a LINKAGE `USAGE DATA` entry with
no OCCURS and no MAP-OF, not the argument record; a field's own
declared 88-levels win over the omission reading) lowers to the Maybe
Constr-tag presence probe — `Nothing = Constr 1 []` is omitted,
`Just = Constr 0 [payload]` present (LOCK:40's OPTIONAL pairing).
Under `SCRIPT-PURPOSE. SPENDING` the top-level payload's presence is
enforced by the S-02A preamble (Nothing fails the script before the
body); the probe is fully evaluated for optionals nested inside the
payload. Malformed shapes refuse, located at the IF: non-`USAGE DATA`
field, `OCCURS n TIMES` field, `MAP-OF` field, the script-context
record itself; an unknown name keeps the UndefinedCondition refusal.
`OCCURS DYNAMIC` is indistinguishable at CPS (the occurs ADT carries no
carrier for the dynamic form) and fails closed at runtime — never spell
an omission test on an OCCURS field. Never work around the check with a
condition-name or a sentinel (a declared 88 `OMITTED` keeps its
condition-name meaning for its own variable). The level-number family
must stay internally consistent (01/02/03/04 or 01/05/10/15 — a mixed
record like a 04 group with a 05 child is refused with PARSE-041 rather
than accepted with a re-nested tree);

Extended DON'T (adds to the row's DON'T above): DON'T: `IF SIGNATORY IS OMITTED …` on a `PAYMENT-KEY-HASH` field
(usage refusal, located); `IF SCRIPT-CONTEXT IS OMITTED …` (the argument
record is always present); an omission test on an `OCCURS` (or
`OCCURS DYNAMIC`) datum field (fails closed on-chain instead of
answering); spelling the check as a declared 88-level or sentinel compare
to dodge the probe; mix level families inside one record (PARSE-041).

## Dispositions

`CO-dispositions.json` is an empty array: the work order names no corpus
rows; the lane's terminal state is this capability record (boundary (a)
shipped) plus the controller-owned follow-ups recorded above.

## R2 FIX ROUND — corrections per the round-1 review (2026-10-08)

The round-1 review (`lode/critical-review/residual-closure-r2/co/REVIEW.md`,
verdict **REVISE**) demonstrated one substantive correctness defect at the
root-depth edge plus matching honesty gaps. The round-1 text above is kept
as written; pointers mark what this section supersedes. Fix commit:
`68eec5598` (code + tests), plus the report commit you are reading. No new
ACL: `src/cps/transform_expr.ml`, `test/test_features.ml`,
`test/test_call_cps.ml` (WO ACL), `test/test_qr_route_landing.ml` (within
the recorded ruling `dwfq-1805e798-1` amendment scope; its `test/dune`
stanza needed no change). Parser untouched.

### F1 (HIGH, correctness) — the root-depth probe read the wrong data's tag

**Mechanism (round-1 state).** `transform_omitted_probe`'s root-depth arm
(`src/cps/transform_expr.ml` at round-1 HEAD `52dbfcf93`,
`Some { field_path = []; _ }`) probed `TVar param_name` for **all three**
exploded roots (`pieces.txinfo`, `pieces.redeemer`, `pieces.datum`). Two of
them hold no Maybe wrapper at body time:

- **SPENDING payload root**: the S-02A preamble
  (`src/cps/transform.ml:5450-5465`) validates the Maybe Just tag
  (`~tag:P.Maybe.just_tag`, rejecting `"S-02A: Spending datum is not
  Just"` at `:5461`) and binds **field 0 of the Just — the unwrapped
  payload —** to the datum root (`~fields:[(0, datum_var)]`,
  `src/cps/transform.ml:5464`). The round-1 probe therefore read the
  **payload's own Constr tag**: right only because the locked fixture
  declares `TAG 0`
  (`test/family/locked_fc01/family_vesting_claim.cabol:38-39`).
- **REDEEMER**: an always-present script argument holding arbitrary user
  Data (no preamble constrains its shape).

**Consequence (reviewer-demonstrated through the full pipeline into the
reference CEK; the cause, not just the numbers).** Because the probe
compared the payload's/argument's own tag to 1:

- a `TAG 1` payload root (a PRESENT datum) made `IF VESTING-DATUM IS NOT
  OMITTED … ELSE REJECT` take the REJECT branch — a present datum answered
  "omitted", silently wrong;
- `IF REDEEMER IS NOT OMITTED` with a perfectly valid Maybe-shaped
  redeemer (`Constr 1 [I 7]`) answered "omitted" on an always-present
  argument;
- the same spelling with an integer redeemer (`I 5`) errored at runtime
  (`unConstrData: expected Constr Data`) on a compile-accepted program;
- `IF TX-INFO IS NOT OMITTED` read the TxInfo constr tag and answered
  whatever that tag happened to be.

All of these shapes were compile-refused pre-lane (`UndefinedCondition`,
base `src/cps/transform_expr.ml:2346-2347`); round 1 accepted them and
answered wrongly or errored. The lane's own round-1 CEK tests could not
see any of it: the fixture payload is `TAG 0`, where wrapper-read and
payload-tag-read are observationally identical.

**Fix (two-tier, `68eec5598`).**

- **REDEEMER and TX-INFO roots refuse outright**, reusing the located
  "always present" refusal class (`transform_omitted_probe`'s root-depth
  arm): no preamble pins their shape to the Maybe convention, so a
  constant answer could be silently true or silently false — the class
  the campaign bar forbids. Omission tests on them are compile-refused
  again (the pre-lane posture), now with a named law instead of a bare
  `UndefinedCondition`.
- **The SPENDING payload root answers the constant NOT-omitted**
  (`mk_value (VBool false)`; the NOT spelling negates at the existing
  `CondNot` arm). Choice justified: its presence IS preamble-enforced —
  the S-02A Just gate fails the script before any body statement runs, so
  reaching the body *proves* the payload present and the constant is a
  true answer, not a guessed one; refusing it would retract the CBL-33
  LOCK form (`IF VESTING-DATUM IS NOT OMITTED` — the register's DO
  example and the locked surface's spelling), which is the capability
  this WO orders shipped. It also removes a latent round-1 hazard: the
  non-Spending purposes never bind this root's name as a CPS var at all
  (they bind literal names — CURRENT-POLICY-ID `transform.ml:5487`,
  CURRENT-CERTIFICATE `:5503`, CURRENT-STAKE-CRED, CURRENT-VOTER,
  CURRENT-PROPOSAL `:5556`) — the round-1 tag probe would have referenced
  an unbound var there; the constant never dereferences the root.

**Value-level edge tests added (the reviewer's cases verbatim, all
individually run).**

- `test_co_root_payload_tag_independent_semantics`
  (`test/test_call_cps.ml`): TAG 1 payload (present) × both spellings —
  `IS NOT OMITTED` ACCEPTs (round 1 REJECTed exactly this present datum),
  `IS OMITTED` REJECTs; plus the TAG 0 inverted spelling pinning the
  canonical shape's constant. Real reference-CEK evaluations.
- `test_co_root_redeemer_refuses_before_runtime`
  (`test/test_call_cps.ml`): `Constr 1 [I 7]` and `I 5` redeemers are
  compile-refused with the located always-present message — the evaluator
  never runs, so neither the wrong answer nor the `unConstrData` runtime
  error can occur (asserted: the outcome is `compile_failed`, not a
  runtime verdict).
- `test_co_omitted_txinfo_root_located_refusal` /
  `test_co_omitted_redeemer_root_located_refusal`
  (`test/test_features.ml`): refusals carry the exact IF line (27) and
  name the root argument.
- `test/test_qr_route_landing.ml` (amendment scope): the probe-count
  test's linkage was itself an unsound round-1 shape — it declared
  VESTING-DATUM as the sole 02 of SCRIPT-CONTEXT, i.e. positionally the
  TX-INFO slot. The linkage now declares the spending shape; counts run
  on the nested CLAIM-WINDOW (the fully-evaluated class) and pin the
  payload root's IF adding **zero** probes (the constant's structural
  signature); the malformed-shapes test asserts both root refusals. The
  existing nested-optional truth table stays green, unchanged.

### F2 (MEDIUM, honesty) — corrected semantics record (supersedes the round-1 table above)

What actually executes after the fix:

| Omission test spelled on | Runtime situation | What executes | Outcome |
|---|---|---|---|
| an optional nested inside the payload (e.g. CLAIM-WINDOW), or any deeper field resolving to a Data chain | `Just p = Constr 0 [p]` | the presence probe `UnConstrData → FstPair → PEq 1` on the wrapper | `IS NOT OMITTED` → ACCEPT; `IS OMITTED` → REJECT |
| same | `Nothing = Constr 1 []` | the same probe | `IS NOT OMITTED` → REJECT; `IS OMITTED` → ACCEPT |
| the SPENDING payload root (the LOCK spelling) | body only ever runs with the payload present — the S-02A preamble requires Just (`transform.ml:5460-5461`) and binds the unwrapped payload (`:5464`); Nothing fails the script before the body | **no probe** — the constant NOT-omitted, tag-independent | `IS NOT OMITTED` → ACCEPT (true whatever tag the payload carries — `test_co_root_payload_tag_independent_semantics`); `IS OMITTED` → REJECT; a Nothing payload → script fails closed in the preamble (`"S-02A: Spending datum is not Just"`), never silently answered |
| the REDEEMER root | arbitrary user Data (integer, Constr-1, …), always present | compile refusal, located at the IF | `… 'REDEEMER' is the script context's redeemer argument, which is always present and carries no optional wrapper` |
| the TX-INFO root | always-present TxInfo constr | compile refusal, located at the IF | `… 'TX-INFO' is the script context's tx-info argument, which is always present and carries no optional wrapper` |
| the argument record (the 01) | always present | compile refusal (round-1 law, unchanged) | `… 'X' is the script-argument record Y itself and is always present` |
| a name resolving to nothing | — | `UndefinedCondition (name, "OMITTED")` (pre-lane class, unchanged) | located diagnostic |

The round-1 fail-closed refusals table above omitted the REDEEMER and
TX-INFO rows entirely — those were exactly the rows' unsound accept-shapes;
they are refusal rows now. Round-1 uncertainty 3 described the wrapper
mechanics but never the wrong-answer/runtime-error consequence; the
consequence and its mechanism are stated in F1 above (the L2A precedent:
name the cause, not just the numbers).

### F3 (LOW) — qr evaluator mapping hardened (was: disclosed only)

Round 1's `qr_omission_eval` mapped
`Eval_reference.Unsupported msg → Qr_reject msg`, so an evaluator gap
could in principle pass a reject-cell without a real rejection (mitigated
by the paired accept-cells and by `xr_expect_reject` in
`test/test_call_cps.ml` failing on Unsupported). The qr file was touched
this round within the amendment scope, so it now carries the xr
convention: `Qr_unsupported` is its own outcome and fails both
`qr_expect_accept` and `qr_expect_reject`. All 26 qr cells still pass, so
no cell's verdict depended on the folded mapping.

### F4 (NOTE) — the compile-refused → runtime-error conversion class, recorded

Round 1's admitted `OCCURS DYNAMIC` corner (uncertainty 1: the omission
test compiles and fails closed at runtime — `unConstrData` on a list) is
the same conversion class the reviewer flagged for F1's integer-redeemer
case (compile-refused pre-lane → runtime error post-lane). Disposition:
the OCCURS DYNAMIC runtime-fail-closed corner remains open (closing it
needs a `src/common` ADT carrier for the dynamic form, outside this lane's
ACL; the register DON'T pins the discipline); the REDEEMER/TX-INFO/payload
corners of the class are closed outright by the two-tier fix (compile
refusal / preamble-enforced constant). Both are named in the corrected
DON'T below.

### Fix-round gates

- Three scoped suites at `68eec5598`, each new/changed test also run
  individually (`-only-test`, Skip counts confirm exactly the targeted
  case ran): `test_call_cps.exe` **198/198 OK** (was 196; +2),
  `test_features.exe` **42/42 OK** (was 40; +2), `test_qr_route_landing.exe`
  **26/26 OK** (cells extended inside the existing flip tests; count
  unchanged).
- Full-suite failure-set gate (serialized
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force`, run logs
  `/tmp/co-r2-fix-fulltest-run{1,2}.log`): run 1 extracted **19
  signatures: the 17 base signatures (0 missing) plus two extras** —
  `Equivalence Tests:3:vesting_equivalence` (an Aiken-oracle mismatch on
  a random QCheck scenario, CABOL matching the oracle) and
  `reg-c07-lexer-columns:16` (a preprocessed PARSE-004 location read
  0 instead of 9). **Rerun discrimination (the ask's one rerun):** both
  suites pass standalone under the direnv environment immediately after
  (`reg_C07_lexer_columns.exe` 17/17 OK, `test_equivalence.exe` 15/15
  OK — no pluc/tool path issues), and the full-gate rerun (run 2, same
  command) extracted **exactly the 17 base signatures — 0 NEW, 0
  missing** (`diff` of run1/run2 sets: exactly those two lines gone).
  Neither suite touches the omission lowering; both extras are the
  known host-load flake class (subprocess/tool interactions under the
  serialized --force rebuild), discriminated and not caused by this
  diff. The gate's verdict: **17/17 base, 0 NEW**.
- Route sweep
  (`python3 scripts/test/family/route_sweep.py --langs cabol --out
  /tmp/co-r2-fix-sweep.jsonl`): `sweep: 154 rows  HOLD 154  IMPROVE 0
  REGRESS 0` — 0 REGRESS (compile-level lane; parse routes untouched,
  as in round 1).
- Fixture pins byte-identical before/after
  (`shasum -a 256 …` before `/tmp/co-r2-pins-before.txt` vs after
  `/tmp/co-r2-pins-after.txt`: empty diff; all five digests equal the
  round-1 table above). Five locked routes exit 0 ×5 before and after
  (cabol/pascard/adabasic `parse`, karda/cardalog `check`, each on its
  own locked fixture; logs `/tmp/co-r2-route-{before,after}-*.log`).

### REGISTER PROPOSAL (corrected — supersedes the round-1 text above; controller applies as the amendment to CBL-33)

Amendment to the **CBL-33** row in
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned; boundary (a) first sentence replaced, level-family
sentence kept, DON'T extended — the R2 fix corrections applied):

> (a) **the omission check is lowered — spell it on a plain optional
> datum field** — `IF <field> IS [NOT] OMITTED` (a field's own declared
> 88-levels win over the omission reading). An optional nested inside
> the payload — or any deeper field resolving to a Data chain — lowers
> to the Maybe Constr-tag presence probe: `Nothing = Constr 1 []` is
> omitted, `Just = Constr 0 [payload]` present (LOCK:38-39's OPTIONAL
> pairing). The SPENDING payload root itself is preamble-enforced
> present (the S-02A preamble requires Just — Nothing fails the script
> before the body — and binds the unwrapped payload), so its omission
> test answers the constant NOT-omitted and emits no probe; the answer
> never depends on the payload's own tag. The REDEEMER, TX-INFO, and
> script-argument-record roots refuse outright, located at the IF —
> always-present script arguments whose shape nothing pins to the Maybe
> convention, where a constant answer could be silently true or
> silently false. Malformed leaf shapes refuse, located at the IF:
> non-`USAGE DATA` field, `OCCURS n TIMES` field, `MAP-OF` field; an
> unknown name keeps the UndefinedCondition refusal. `OCCURS DYNAMIC`
> is indistinguishable at CPS (the occurs ADT carries no dynamic form)
> and such a test fails closed at runtime — never spell an omission
> test on an OCCURS field. Never work around the check with a
> condition-name or a sentinel (a declared 88 `OMITTED` keeps its
> condition-name meaning for its own variable). The level-number family
> must stay internally consistent (01/02/03/04 or 01/05/10/15 — a mixed
> record like a 04 group with a 05 child is refused with PARSE-041
> rather than accepted with a re-nested tree);

DO (unchanged from round 1 — the fully-evaluated nested optional;
LOCK:38-43 shape extended):

```cobol
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA. *> inputs …
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG 1.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
                04 BENEFICIARY PIC X(28) USAGE PAYMENT-KEY-HASH.
                04 CLAIM-WINDOW USAGE DATA TAG 0 OPTIONAL.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       CLAIM.
           IF CLAIM-WINDOW IS NOT OMITTED
               ACCEPT
           ELSE
               REJECT BECAUSE "CLAIM WINDOW OMITTED"
           END-IF.
```

DON'T: `IF SIGNATORY IS OMITTED …` on a `PAYMENT-KEY-HASH` field
(usage refusal, located); `IF SCRIPT-CONTEXT IS OMITTED …` (the argument
record is always present); `IF REDEEMER IS [NOT] OMITTED` or
`IF TX-INFO IS [NOT] OMITTED` (compile refusal — always-present argument
roots; round 1 briefly compiled these and answered wrongly or errored at
runtime: the same compile-refused→runtime-error conversion class as the
OCCURS DYNAMIC corner below); an omission test on an `OCCURS` (or
`OCCURS DYNAMIC`) datum field (fails closed on-chain instead of
answering); spelling the check as a declared 88-level or sentinel compare
to dodge the probe; mix level families inside one record (PARSE-041).

---

## Gap-closure W3 stage additions (2026-10-05)

Applied verbatim from lanes GB-cabol and XR-cabol's REGISTER PROPOSALs
(review-ACCEPTed; evidence in `lode/language-family/gap-closure-2026-10-03/lanes/GBcabol-REPORT.md` and
`lode/language-family/gap-closure-2026-10-03/lanes/XRcabol-REPORT.md`). Controller renumber: the Q-R row above takes
CBL-33 (stage order), so GB-cabol's drafted CBL-33 lands as **CBL-34**
and XR-cabol's drafted CBL-34 lands as **CBL-35** — each rule's
internal self-references were renumbered with it (nothing else changed).

### GB-cabol proposal (renumbered CBL-33 → CBL-34)


Verbatim-ready amendment for
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`.
Numbering: continues after CBL-30 as **CBL-34** (queued CBL-31/CBL-32
rows from other lanes are controller-owned; renumber as needed). Also
apply the two-line CBL-25 annotation below.

---

**CBL-34 — Bitwise word policies: `BYTESTRING-XOR/AND/OR` are
fail-closed and equal-length; `INTEGER-TO-BYTESTRING` is
`bytes_big_from_unsigned_int`.** Bitwise policy over fixed-width words
(256-bit masks, digests-as-words) is spelled with the FUNCTION carrier:
`FUNCTION INTEGER-TO-BYTESTRING(TRUE, <width>, <n>)` is
`bytes_big_from_unsigned_int` (TRUE = big-endian; width in bytes, 32 for
a 256-bit word), `FUNCTION BYTESTRING-TO-INTEGER(TRUE, <bytes>)` decodes
back (unsigned; total), and `FUNCTION BYTESTRING-XOR/AND/OR(flag, a, b)`
combine two words (the flag is UPLC's extend-to-left switch — irrelevant
once lengths are equal, and policy code must keep them equal). The
`BYTESTRING-*` spellings **fail closed on length mismatch**: two literal
operands of different lengths are a located compile-time reject; any
runtime mismatch errors the script — CABOL never zero-pads a policy
computation. The legacy `AND/OR/XOR-BYTESTRING` (and `*-BYTES`)
spellings keep UPLC's raw zero-extension semantics (theorem-corpus
compatibility) and MUST NOT be used for policy legs. Width honesty:
`INTEGER-TO-BYTESTRING` rejects literal negative width/value and literal
width overflow at compile time (UPLC itself errors the script on those —
it never returns a padded or empty stand-in; width 0 + value 0 is the
one legal empty result).

DO (the CC-0100 shape — two 32-byte words, XOR/AND/OR pipeline):

```cobol
       MOVE x"aaaaaaaa…32 bytes…" TO WS-WORD-A.
       MOVE x"bbbbbbbb…32 bytes…" TO WS-WORD-B.
       MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 32, WS-AMOUNT)
            TO WS-MASK.
       MOVE FUNCTION BYTESTRING-XOR(FALSE, WS-WORD-A, WS-WORD-B)
            TO WS-XOR-W.
       MOVE FUNCTION BYTESTRING-AND(FALSE, WS-XOR-W, WS-MASK)
            TO WS-AND-W.
       MOVE FUNCTION BYTESTRING-OR(FALSE, WS-AND-W, WS-WORD-A)
            TO WS-OR-W.
       COMPUTE WS-N = FUNCTION BYTESTRING-TO-INTEGER(TRUE, WS-OR-W).
```

DON'T: `FUNCTION XOR-BYTESTRING(FALSE, WS-PKH, "bb")` as a policy leg
(legacy spelling — silently zero-pads the 2-byte operand to 56 bytes);
mixing 32-byte and 28-byte operands under `BYTESTRING-XOR` and
expecting padding (located reject / script error — that mismatch IS the
bug the spelling exists to catch); `FUNCTION INTEGER-TO-BYTESTRING(TRUE,
1, 300)` (located compile-time reject — raise the width); a signed
reinterpretation of `BYTESTRING-TO-INTEGER` (it is unsigned; there is no
signedness flag in UPLC).

**CBL-25 annotation** (the CALL/FUNCTION catalogue bullet gains): the
bitwise catalogue is sanctioned per CBL-34 — `BYTESTRING-XOR/AND/OR` for
policy legs (fail-closed, equal-length), `INTEGER-TO-BYTESTRING` /
`BYTESTRING-TO-INTEGER` for word↔integer conversion; the legacy
`AND/OR/XOR-BYTESTRING` spellings remain theorem-corpus surface only.
The "whole-record structural equality" gap bullet is unchanged.

---

### XR-cabol proposal (renumbered CBL-34 → CBL-35)


Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned file; numbering continues after the QR lane's CBL-33 —
CBL-31/32/33 are taken by the W1/W2/QR rows). Amends the CBL-04 purpose
rows by adding the rewarding row.

---

**CBL-35 — The rewarding purpose boundary: `reward-credential` from the
context, the withdrawals view through the CALL probes.** A rewarding
policy declares `SCRIPT-PURPOSE. REWARDING.` (CBL-04) and states its
legs with five CALL spellings: `CALL "reward-credential" RETURNING
WS-STAKE-CRED.` binds the stake credential the reward is paid to
(RewardingScript = `Constr 2 [Credential]`, preamble-validated — the
same fail-closed S-02A gate the spending boundary uses), and the
withdrawals view of the transaction is read with
`count-tx-withdrawals` (entry count / presence),
`count-tx-withdrawals-at-credential USING cred` (claim at one
credential), `sum-withdrawal-lovelace` (total withdrawn), and
`withdrawal-lovelace-at-credential USING cred` (quantity at one
credential; 0 when absent — pair it with the count probe to separate
absent from zero, CBL-32's presence-before-amount law). Identity is
context-derived only (FAM-2): `reward-credential` is a compile-time
located reject under every other declared purpose — never approximate
it with `own-script-credential` under SPENDING (the spent input's
payment credential is a different credential) or with a SELECT-deployed
literal. Declared-credential equality composes with the I-C forms: the
expected recipient rides a `USAGE DATA` field (datum under SPENDING,
redeemer under REWARDING) into `script-credential-equals`, and the
pubkey-vs-script stake-key predicate is `data-constr-tag` over the
reward credential (0 = stake key, 1 = script) — no dedicated predicate
spelling exists.

DO (oracle-reward claim policy, CU-oracle shape):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. ORACLE-REWARD-CLAIM.
       SCRIPT-PURPOSE. REWARDING.
      * (DATA/LINKAGE: WS-STAKE-CRED PIC X(200); counters COMP-5;
      *  05 REWARD-REDEEMER. 10 EXPECTED-CRED USAGE DATA.)
       PROCEDURE DIVISION.
           MAIN.
               CALL "reward-credential" RETURNING WS-STAKE-CRED.
               CALL "script-credential-equals"
                    USING EXPECTED-CRED OF REWARD-REDEEMER WS-STAKE-CRED
                    RETURNING WS-IS-EXPECTED.
               IF WS-IS-EXPECTED IS NOT EQUAL TO 1
                  REJECT BECAUSE "reward paid to unexpected stake credential"
               END-IF.
               CALL "count-tx-withdrawals-at-credential"
                    USING WS-STAKE-CRED
                    RETURNING WS-CLAIM-COUNT.
               IF WS-CLAIM-COUNT IS LESS THAN 1
                  REJECT BECAUSE "reward not claimed in this transaction"
               END-IF.
               CALL "withdrawal-lovelace-at-credential"
                    USING WS-STAKE-CRED
                    RETURNING WS-CLAIM-AMOUNT.
               IF WS-CLAIM-AMOUNT IS LESS THAN 1000000
                  REJECT BECAUSE "reward amount below policy floor"
               END-IF.
               ACCEPT.
```

DON'T: spell `reward-credential` in a SPENDING/MINTING/CERTIFYING/
VOTING/PROPOSING artifact (compile-time located reject — the stake
credential exists only in Rewarding ScriptInfo); treat a 0 from
`withdrawal-lovelace-at-credential` as "withdraws zero" without the
count probe (absent and zero read the same — the ledger never pays a
zero reward, but the policy should test presence explicitly); or read
the withdrawals view by hand-rolled `DATA-FIELD` walks over `TX-INFO
FIELD-INDEX WITHDRAWALS` (a Map, not a list — the probes own the
UnMapData fold; the positional walk faults).

---

### CD-cabol proposal (CBL-36 as drafted)

residual-closure R1 lane CD (2026-10-07), reviewed ACCEPT, merged; CBL-36 as drafted.

---

**CBL-36 — Integer literal range: ±(2^62-1); overflow is a located
refusal, never a crash.** CABOL integer literals (decimal digit runs,
optional `_` separators, optional `-` in literal position) must denote
a value between -4611686018427387903 and 4611686018427387903
(±(2^62-1), the 63-bit integer path's bound). A literal beyond the
bound is refused at the literal with a located
`[CABOL-LEXICAL-ERROR]` diagnostic that names the digit run and the
boundary (before 2026-10-07 the compiler crashed with a bare
`int_of_string` — the CU-130 defect). The picture repetition count in
`PIC X(9(…))`-style clauses is bounded by the same rule (located
transform refusal). Values beyond the range are carried as data — read
from a datum/redeemer operand (runtime UPLC integers are unbounded) —
or composed arithmetically from in-range literals: runtime
`addInteger`/`multiplyInteger` are exact bignums, so
`COMPUTE WS-BIG = 4611686018427387903 * 2 + 1` holds 2^63-1 exactly.
The declared PIC width does not clamp or wrap an over-wide literal
(`S9(18)` stores what it is given; width honesty is the program's
duty, cf. the CBL-22 arithmetic-width note).

DO (Spectrum Finance maxLqCap, source value 0x7fffffffffffffff):

```cobol
      * exact 2^63-1 at runtime from in-range literals:
       COMPUTE WS-MAX-LQ-CAP = 4611686018427387903 * 2 + 1.
```

DON'T: `MOVE 9223372036854775807 TO WS-MAX-LQ-CAP` (located refusal —
and a compiler crash before the CU-130 fix); `PIC X(99999999999999999999)`
(located refusal — repetition counts obey the same bound); expecting a
narrow `PIC` to truncate a wide literal into range.

### C2-cabol proposal (renumbered CBL-36 → CBL-37)

residual-closure R1 lane C2 (2026-10-07), reviewed ACCEPT, merged; renumbered CBL-36 (as drafted) → CBL-37.

---

**CBL-37 — Deep records continue the canonical family; level numbers are
column-sensitive.** A record deeper than four levels MUST spell its levels
in the canonical identity family continued past 15: `01/05/10/15/20/25`
(depths 1–6; `20`/`25` are real level tokens). The integer spellings
`02..06` cannot express depth ≥ 5: `05`/`06` desugar back onto Level05/
Level10 (the 02/03 token values), so a 04-parented 05 child is refused
with PARSE-041 (CBL-33 stands) and the fix is re-leveling the whole record
into the identity family, never re-nesting. Separately, a level number
lexes as a level token only when it STARTS before column 20 of its line;
past col 19 the lexeme falls through to INTEGER_LITERAL, where only
2–6 are legal (anything else — including `20`/`25` — is refused with a
located PARSE-042). Indent deep records so every level number starts
before col 20 (e.g. cols 17/19 for depth 5/6).

DO (parses exit 0 at HEAD; shape from CU-103 after this lane):

```cobol
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          05 TX-INFO           USAGE DATA TAG 0.
             10 POOL-DATUM     USAGE DATA TAG 0 OPTIONAL.
                15 IM-POOL-PARAMS USAGE DATA TAG 0.
                   20 TOKEN-A     USAGE DATA. *> opaque
                   20 POOL-LP-TOKEN USAGE DATA TAG 0.
                      25 LP-POLICY PIC X(28) USAGE BYTE-STRING.
```

DON'T: extend the 01/02/03/04 integer family with `05`/`06` for deeper
levels (04 parent, 05 child — PARSE-041, located); park a deep level
number at column 20 or beyond (`25` there is INTEGER_LITERAL 25 —
PARSE-042, located); or "fix" either refusal by re-nesting the record —
the tree the source integers express is the contract.

### C1 proposal (b) (renumbered CBL-36 → CBL-38)

residual-closure R1 lane C1 (2026-10-07), reviewed ACCEPT, merged; renumbered CBL-36 (as drafted) → CBL-38. C1's proposal (a) is applied as an amendment in the CBL-17 section above.

---

**CBL-38 — INSPECT consumption censuses name a
non-reserved FIELD-INDEX-pinned target.**

The outRef consumption census (`the authorising UTxO is among the
spent inputs`) is the FC04 tally: `INSPECT <inputs-field>
TALLYING <counter> FOR <select-utxo-ref>.` where <inputs-field> is
the declared TxInInfo list — a name that must not collide with a
reserved token (`TX-INPUT` is reserved, lexer.mll:300) and carries
`FIELD-INDEX INPUTS` so the lowering extracts the txInfo field
directly (CBL-11; a rename without FIELD-INDEX fails CPS
well-formedness with a free variable). The tally projects each
TxInInfo's field 0 and compares with the SELECT UTXO-REFERENCE
binding (GAP-H8). DO (CU-201 after R1 C1):
`03 TX-INPUTS FIELD-INDEX INPUTS USAGE DATA OCCURS DYNAMIC. *> inputs`
/ `INSPECT TX-INPUTS TALLYING WS-AUTH-COUNT FOR MINT-AUTH-UTXO.`
DON'T: `INSPECT TX-INPUT …` (reserved word — located syntax error at
the token), an INSPECT target without its FIELD-INDEX pin, or
restating the census with `count-tx-inputs-at-script` (counts inputs
at a script address — a different predicate).

### MC-cabol proposal (CBL-39 as drafted)

residual-closure R3 lane MC (2026-10-08), reviewed ACCEPT, merged; CBL-39 as
drafted. The round-1 review's application-time correction is folded into the
DON'T list below (the gate matches spellings, not resolved references —
fail-closed; zero in-tree effect at merge).

---

**CBL-39 — The minting purpose boundary: the policy id from the
context, the mint view through the mint probes.** A minting policy
declares `MINTING-POLICY-OF "TO_BE_FILLED_BY_COMPILER".` (FC04:5) and
`SCRIPT-PURPOSE. MINTING.` (FC04:6; CBL-04); the preamble validates
MintingScript = `Constr 0 [CurrencySymbol]` (tag, exact arity, and a
UnBData+PBData byte-roundtrip — the same fail-closed S-02A gates the
spending boundary uses) and binds `CURRENT-POLICY-ID` (the currency
symbol, the minting script's own hash). The minted value is read with
`CALL "value-of-mint-asset" USING CURRENT-POLICY-ID name` (signed
integer quantity — negative for burns, 0 when the key is absent — pair
with the count probe to separate absent from zero, CBL-32's
presence-before-amount law) and `CALL "count-mint-assets"` (distinct
asset classes; the value view also spells as `FUNCTION
VALUE-OF-MINT-ASSET(policy, name)`). Identity is context-derived only
(FAM-2): `own-script-hash` yields the currency symbol,
`own-script-credential` reconstructs `ScriptCredential
(CURRENT-POLICY-ID)`, declared-id equality composes with the I-C forms
(the expected policy id rides a `USAGE DATA` / `PIC X(56) USAGE
POLICY-ID` redeemer field into `script-credential-equals` or a plain
bytestring IF-compare). The bare identity names are per-purpose
compile-time gated: `CURRENT-POLICY-ID` spelled under any other
declared purpose — and likewise CURRENT-SPENDING-UTXO, CURRENT-STAKE-CRED,
CURRENT-CERTIFICATE, CURRENT-CERT-INDEX, CURRENT-VOTER,
CURRENT-PROPOSAL, CURRENT-PROPOSAL-INDEX under a purpose that does not
bind them — is a located compile-time reject naming the owning purpose
(the R3 minting wave closed the class; before it, such a spelling fell
through to a free CPS variable and died as `[BE-CPS-WF] Free variable
in CPS (compiler bug)` — fail-closed, but mislabeled as a compiler bug
and silent when the dead use was DCE'd away).

DO (one-shot mint policy, the value-level oracle shape):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. MC-MINT-POLICY.
       SCRIPT-PURPOSE. MINTING.
      * (DATA/LINKAGE: WS-MINTED S9(18) TOKEN-AMOUNT; counters COMP-5;
      *  05 MINT-REDEEMER. 10 EXPECTED-ASSET-NAME PIC X(64) USAGE ASSET-NAME.)
       PROCEDURE DIVISION.
           MAIN.
               CALL "value-of-mint-asset"
                    USING CURRENT-POLICY-ID EXPECTED-ASSET-NAME
                    RETURNING WS-MINTED.
               IF WS-MINTED IS NOT EQUAL TO 1000
                  REJECT BECAUSE "mint quantity deviates from policy"
               END-IF.
               CALL "count-mint-assets" RETURNING WS-ASSET-COUNT.
               IF WS-ASSET-COUNT IS NOT EQUAL TO 1
                  REJECT BECAUSE "policy mints exactly one asset class"
               END-IF.
               ACCEPT.
```

DON'T: spell `CURRENT-POLICY-ID` in a SPENDING/CERTIFYING/REWARDING/
VOTING/PROPOSING artifact (located compile-time reject — the currency
symbol exists only in Minting ScriptInfo; a spending contract auditing
a mint names the policy id literally or from a datum field, never via
the minting identity name); read the mint view with hand-rolled
DATA-FIELD walks over `TX-INFO FIELD-INDEX MINT` (a two-level Map, not
a list — the probes own the UnMapData folds; the positional walk
faults); treat a 0 from `value-of-mint-asset` as "burned nothing"
(absent and explicit-zero read the same); accept the old
"[BE-CPS-WF] Free variable" note as a compiler-bug report (it was the
wrong-purpose refusal wearing the wrong label), or rely on DCE to drop
a wrong-purpose spelling in dead code (the spelling itself is now the
refusal). User-declared variables spelled like the eight ScriptInfo
identity names under non-owning purposes now refuse located (the gate
matches spellings, not resolved references — fail-closed; zero
in-tree effect at merge).

### XC-cabol proposal (CBL-40 as drafted)

residual-closure R3 wave-2 lane XC (2026-10-08), reviewed ACCEPT, merged; CBL-40 as drafted.

---

**CBL-40 — The certifying, voting, and proposing purpose boundaries:
the identity names from the context, the values through the Data
destructuring family.** A certifying/voting/proposing contract declares
`SCRIPT-PURPOSE. CERTIFYING.` / `VOTING.` / `PROPOSING.` (CBL-04); the
preamble validates CertifyingScript = `Constr 3 [Integer, TxCert]`,
VotingScript = `Constr 4 [Voter]`, ProposingScript = `Constr 5
[Integer, ProposalProcedure]` — tag, exact arity, and (for the integer
index fields) a UnIData+PIData roundtrip, the same fail-closed S-02A
gates every purpose uses — and binds the purpose's identity names:
`CURRENT-CERTIFICATE` (the raw TxCert Data) and `CURRENT-CERT-INDEX`
(the unwrapped integer), `CURRENT-VOTER` (the raw Voter Data),
`CURRENT-PROPOSAL` (the raw ProposalProcedure Data) and
`CURRENT-PROPOSAL-INDEX` (the unwrapped integer). A program run against
a sibling purpose's ScriptInfo fails at the tag gate before any policy
leg runs. The value legs read the bound Data with the generic
destructuring family: `data-constr-tag` for the certificate kind / the
voter role / the governance-action kind, `data-constr-field-data` for
the certificate's field-0 Credential, the voter's field-0 Credential,
and the proposal's field-2 GovAction, `data-constr-field-int` for the
proposal's field-0 deposit; credential comparisons compose with
`script-credential-equals`, the declared side riding a `USAGE DATA`
redeemer field (FAM-2 — identity from context only; the I-C
own-identity forms are compile-time rejects under these three purposes
because their ScriptInfo carries no own credential). The bare identity
names are per-purpose compile-time gated per CBL-39: any of the five
spelled under a purpose that does not bind it is a located
compile-time reject naming the owning purpose, dead uses included.

DO (one-shot certifying registration guard, the value-level oracle
shape):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. XC-CERT-POLICY.
       SCRIPT-PURPOSE. CERTIFYING.
      * (DATA: WS-CERT-INDEX/WS-CERT-TAG/WS-IS-EXPECTED COMP-5;
      *  WS-CERT-CRED PIC X(200);
      *  LINKAGE 05 CERT-REDEEMER. 10 EXPECTED-CRED USAGE DATA.)
       PROCEDURE DIVISION.
           MAIN.
               MOVE CURRENT-CERT-INDEX TO WS-CERT-INDEX.
               IF WS-CERT-INDEX IS NOT EQUAL TO 0
                  REJECT BECAUSE "certificate is not at the sanctioned index"
               END-IF.
               CALL "data-constr-tag"
                    USING CURRENT-CERTIFICATE
                    RETURNING WS-CERT-TAG.
               IF WS-CERT-TAG IS NOT EQUAL TO 0
                  REJECT BECAUSE "only stake registrations are sanctioned"
               END-IF.
               CALL "data-constr-field-data"
                    USING CURRENT-CERTIFICATE 0
                    RETURNING WS-CERT-CRED.
               CALL "script-credential-equals"
                    USING EXPECTED-CRED OF CERT-REDEEMER WS-CERT-CRED
                    RETURNING WS-IS-EXPECTED.
               IF WS-IS-EXPECTED IS NOT EQUAL TO 1
                  REJECT BECAUSE "certificate key is not the declared credential"
               END-IF.
               ACCEPT.
```

DON'T: spell a sibling purpose's identity name (CBL-39's located
reject); read the certificate's key with `data-constr-field-bytes`
straight on `CURRENT-CERTIFICATE` field 0 — field 0 is a Credential
Constr and the UnBData walk faults the machine (go through
`data-constr-field-data` first, then compare at the credential level or
walk the Credential's own field 0); expect dedicated cert/vote/prop
CALL probes on the model of `reward-credential` — none exist, the
generic family is the sanctioned carrier; treat the txInfo-side
CERTIFICATES/VOTES/PROPOSAL-PROCEDURES views (fields 5/12/13) as part
of this boundary (they are the R4 census class — a spending contract
auditing governance reads them there, this row does not speak to it);
pin certificate tags 4-7, GovAction payloads, or DRep variants a policy
never reads (only load-bearing indices belong in fixtures — CU-166's
numbering law); or rely on DCE to drop a wrong-purpose spelling in dead
code (the spelling is the refusal, CBL-39).

---

### R4P1C-cabol proposal (CBL-41 as drafted)

residual-closure R4-P1 lane R4P1C (2026-10-13), reviewed ACCEPT after fix
round (round-2 re-review), merged; cites SUB-PARAM-1. Application-time
corrections from the fix-round reviews, folded here and into the DON'T
below: (1) the write-law is the round-2-verified state — INSPECT
REPLACING, INSPECT TALLYING counters, and CALL RETURNING into a
parameter are refused located exactly like MOVE/COMPUTE (the round-1
write guard's catch-all exempted the INSPECT/CALL forms; the fix closed
all three and the round-2 re-review verified the never-write law true at
the fix HEAD); (2) the parser's parameter carrier table is reset per
parse, so a parameterized program cannot contaminate a later
same-process parse — a section-less program compiles byte-identical to
its alone-compile (the round-1 "zero behavior change for any program
without the section" claim was FALSE until that fix; the round-2
re-review proved both defects absent by A/B `cabol batch` probes);
(3) batch compilation does not thread `--params`: a parameterized
program batch-compiled today still emits the curried form WITHOUT the
audit warning (disclosed — the controller refuse-or-audit one-liners
remain to be applied at merge; only compile-verb artifacts carry the
audit-honesty warning).

---

**CBL-41 — The SCRIPT-PARAMETERS SECTION (first section of the DATA
DIVISION) declares one leading binder per entry, spelled `LEVEL NAME
USAGE DATA.` (05 canonical; 02–06/77 accepted), in declaration
order.** Parameter binders lead the compiled entry: the remaining
final binder is the script context the LINKAGE SECTION names. A
parameter is a compile-time constant: procedures read it as raw
Plutus Data through the data-constr family (`data-equals`,
`data-constr-tag`, `data-constr-field-{int,bytes,data}`, `EVALUATE
MATCHING`) and never write it. Its value comes ONLY from the
deployment sidecar at compile time (`cabol compile --params
<sidecar.json>`, SUB-PARAM-1): unknown, missing, duplicate,
out-of-order names and count mismatches are hard errors; with no
sidecar the compile emits the curried audit form, which is NOT
deployable — the APPLIED instance is the only deployable artifact and
its hash (hash-after-apply) is the deployment hash. Parameter names
must be fresh (no WORKING-STORAGE/LINKAGE/condition-name collision,
no CTX/FILLER/CURRENT-*); VALUE, PIC, OCCURS, REDEFINES,
FIELD-INDEX, MAP-OF, subordinates, and condition-name entries have no
parameter spelling. Parameters are deployment configuration only:
the channel carries Data only, never functions, and never stands in
for owning-policy identity — policy ids, key hashes, and script
hashes still arrive only from the script context (FAM-2 unchanged;
identity literals remain unsanctioned in source AND sidecars).

DO:

```cobol
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 FEE-THRESHOLD USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.  *> …
PROCEDURE DIVISION USING SCRIPT-CONTEXT.
CLAIM.
    CALL "data-equals" USING FEE-THRESHOLD 42 RETURNING FEE-OK.
    IF FEE-OK IS EQUAL TO 1 ACCEPT ELSE REJECT END-IF.
```

```json
{"params": [{"name": "FEE-THRESHOLD", "data": "182a"}]}
```

→ `cabol compile contract.cabol --params fee.json` emits the applied
instance `λctx. … (con data (i 42)) …`, deployed BY ITS OWN HASH,
`params_digest` recorded in the envelope.

DON'T: spell a value into the declaration (`VALUE` is refused — that
is the FAM-2 placeholder mutation); deploy or hash the curried audit
form; write into a parameter in any statement form — MOVE/COMPUTE and,
equally, the INSPECT REPLACING target, the INSPECT TALLYING counter,
and the CALL RETURNING target (all refused, located at the statement —
a parameter is a compile-time constant; the INSPECT/CALL forms were
round-1 guard holes, closed by the fix round and verified at the
round-2 re-review); name a parameter CURRENT-* / CTX or after an
existing data name; apply the sidecar out of declaration order
(BE-PARAM-NAME); or let a parameter configure what the script IS
rather than what it checks.

---

### R4P2C-cabol proposal (CBL-41 amendment as drafted)

residual-closure R4-P2 lane R4P2C (2026-10-13), reviewed ACCEPT after fix
round (round-2 re-review), merged; CBL-41 amendment as drafted.

**CBL-41 amendment (DON'T clause, replace the final sentence's tail) —
name the own-identity case concretely:**

> … or let a parameter stand in for owning-policy identity — a sidecar
> can configure what the policy checks, never what the script IS. The
> script's own hash / own policy id is never a parameter: it is knowable
> only after apply (hash-after-apply), it arrives from the script
> context, and the locked surface has no self-hash binding — declare NO
> SCRIPT-PARAMETERS entry where the corpus spells WS-OWN-HASH; that
> VALUE SPACES placeholder stands until a context self-hash role exists.
> A parameter also needs a live consumer: a declared-but-unread entry
> adds sidecar obligation, not capability.

DO (the served class, corpus CU-104 as the example):

```cobol
DATA DIVISION.
SCRIPT-PARAMETERS SECTION.
05 POOL-NFT-CS USAGE DATA.
LINKAGE SECTION.
01 SCRIPT-CONTEXT USAGE DATA TAG 0.  *> …
```

```json
{"params": [{"name": "POOL-NFT-CS", "data": "<the pool NFT currency symbol, 28-byte hex>"}]}
```

DON'T (the corpus's own recorded refusals, now law-named): a SCRIPT-PARAMETERS
entry for the script's own hash (FAM-2; CU-007/CU-011/CU-024/CU-027/CU-040/
CU-050/CU-056/CU-106/CU-110/CU-124/CU-127/CU-131/CU-146/CU-212 class);
substitution into a literal slot (the SELECT … UTXO-REFERENCE
TO_BE_FILLED_BY_COMPILER shape — CU-092/CU-134/CU-053; parameters are
declared names consumed as operands); a parameter for host-language
meta-programming (typedValidator/wrap, CU-148 — the channel carries
Data, not combinators).

---

residual-closure R4 census lane R4MV (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; CBL-42 as drafted (final id equals the draft id).

**CBL-42 — The per-policy mint census: `count-mint-assets-under-policy`.**
The mint-field view family gains the per-policy census as a documented
CALL probe (LD-C4; CBL-25/CBL-31): `CALL "count-mint-assets-under-policy"
USING policy RETURNING n` — the number of DISTINCT token names
`txInfo.mint` carries under `policy` (a burn entry counts; an absent
policy reads 0). Combined with `count-mint-assets` (the whole-mint
census, CBL-31) it states "nothing else minted under any other policy"
(whole = under-policy), and with `value-of-mint-asset` (per-name
quantity, CBL-39) the exact [(name, quantity)] shape. The policy operand
is external configuration (a datum/parameter-carried policy id) — never
a literal (FAM-2/CBL-30). DO (spending-side burn census, FC-shaped):

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "count-mint-assets-under-policy"
                    USING POLICY-ID OF GAME-DATUM
                    RETURNING WS-UNDER.
               IF WS-UNDER IS NOT EQUAL TO 1
                  REJECT BECAUSE "exactly one asset burns under the policy"
               END-IF.
               CALL "count-mint-assets" RETURNING WS-WHOLE.
               IF WS-WHOLE IS NOT EQUAL TO WS-UNDER
                  REJECT BECAUSE "nothing else minted under another policy"
               END-IF.
               CALL "value-of-mint-asset"
                    USING POLICY-ID OF GAME-DATUM TOKEN-NAME
                    RETURNING WS-MINT.
               IF WS-MINT IS NOT EQUAL TO -1
                  REJECT BECAUSE "the burn quantity deviates"
               END-IF.
               ACCEPT.
```

DON'T: treat 0 from `count-mint-assets-under-policy` as "the map is
empty" (it reads 0 for an ABSENT policy — pair it with
`count-mint-assets` for the whole-map claim), or a runtime-indexed or
datum-supplied policy without the same guard discipline as CBL-32.

---

residual-closure R4 census lane R4MO (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered CBL-42 (as drafted) → CBL-43.

**CBL-43 — Keyed datum-map operations (CALL probes).**

DO: read datum-carried Plutus maps through the keyed probe family —
`CALL "map-value-of-key" USING <map>, <key> RETURNING <v>.` (strict
first-match keyed read; the value unwraps at the declared `MAPOF KEY
TO VALUE` type — INTEGER, BYTESTRING, or raw Data; an absent key fails
the transaction), `CALL "map-contains-key" USING <map>, <key>
RETURNING <n>.` (1/0 membership — the checked form),
`CALL "map-entry-count" USING <map> RETURNING <n>.` (entry census; 0
on empty), and unwrap raw Data values with `CALL "data-as-integer"` /
`CALL "data-as-bytestring"`. The map operand is a declared `MAP-OF`
item or any raw `USAGE DATA` value holding a Map; keys compare as raw
Data (PEqualsData). len(mint[policy]) == 1 is spelled as
map-value-of-key into the inner map plus map-entry-count == 1.

```cobol
       05 PRICE-REDEEMER USAGE DATA MAP-OF INTEGER TO INTEGER.
      *    ...
           CALL "map-value-of-key" USING PRICE-REDEEMER 0
                RETURNING WS-PRICE.
           IF WS-PRICE IS LESS THAN 50
              REJECT BECAUSE "PRICE BELOW FLOOR"
           END-IF.
```

DON'T: read an optional key with `map-value-of-key` (it is strict —
absent keys fail the transaction; use `map-contains-key` for the
checked probe); enumerate keys or iterate a loop-bound map value with
the probes (lookups need known keys — enumeration over a loop-bound
map stays the recorded residual, the PERFORM VARYING requires a
declared MAP-OF item law); expect the probes to reach the CONTEXT
fields (mint/withdrawals/votes/redeemers views stay their own probe
designs — no raw TxInfo field walks); construct or rewrite map entries
(Data maps are immutable values — no insert/update spelling exists or
is sanctioned); or rely on duplicate keys (the probe reads the FIRST
match — the Map.lookup law; ledger-canonical serializers emit unique
keys).

Minimal DO/DON'T evidence: the DO block is `test_mo_price_map_*`
(value-tested accept/reject); the DON'T laws are
`test_mo_strict_lookup_fails_closed_on_missing_key` (strict miss),
`test_mo_map_probe_misuse_located` (located malformed use), and the
CU-084/CU-104 posture records (loop-bound iteration residual).

---

residual-closure R4 census lane R4RI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered CBL-42 (as drafted) → CBL-44. Application-time presentation correction: the proposal's two heading lines are joined into one bold register title.

**CBL-44 — Reference-input census probes: count the read side, never guess presence from amounts.**

**DO** — state reference-input presence/count as CALL probes (the
CBL-31 CALL-catalogue law; reference inputs are READ, never spent):
`count-tx-reference-inputs` (no USING — the transaction-level census)
and `count-tx-reference-inputs-at-script` (script-hash USING — the
count at that script's credential). Separate absence from zero by the
count-before-read convention (CBL-32's guard law): spell the count,
compare it to the policy bound, and only then read values.

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "count-tx-reference-inputs-at-script"
                    USING CONFIG-SCRIPT
                    RETURNING WS-CONFIG-REFS.
               IF WS-CONFIG-REFS IS NOT EQUAL TO 1
                  REJECT BECAUSE "config reference input not present exactly once"
               END-IF.
               CALL "sum-reference-input-value-of-asset"
                    USING CONFIG-POLICY CONFIG-NAME
                    RETURNING WS-CONFIG-AMOUNT.
               IF WS-CONFIG-AMOUNT IS LESS THAN 1
                  REJECT BECAUSE "config token not referenced"
               END-IF.
               ACCEPT.
```

DON'T: infer presence from a value sum (a sum of 0 is also a missing
 UTxO — count first, CBL-32's law on the read side); expect a
 pubkey-credentialed reference input to match the at-script probe
 (credential equality is typed — tag 1 Script only); spell
 `count-tx-reference-inputs USING …` (it takes none — located
 refusal); or count an unbounded runtime list when the LINKAGE
 declares `FIELD-INDEX REFERENCE-INPUTS OCCURS n` (the declared bound
 caps the scan; declare the bound or accept the complete walk).

---

residual-closure R4 census lane R4PI (2026-10-13), reviewed ACCEPT by GLM-5.3, merged; renumbered CBL-42 (as drafted) → CBL-45. Posture entry: it records the positional-I/O posture and sanctions nothing new.

**CBL-45 — Positional I/O: runtime-indexed value reads are carried;
everything else positional is recorded.** DO: read the i-th side
element's asset quantity at any runtime index with
`CALL "value-of-nth-input-asset" USING <idx-operand> <policy> <name>
RETURNING WS-N.` (outputs-side mirror `value-of-nth-output-asset`),
guarding a datum-supplied index with a count probe first (CBL-32);
empty-string policy AND name literals read the element's lovelace.
These carry the class's expressible kernel: an exact-index element read
with fail-closed range behavior. DON'T: read a non-value TxOut field
(address, datum) at a runtime index, index the tx-level redeemers
list, or walk a Data list by position — no probe family exists
(CBL-25); record the gap instead of inventing a CALL name.

```cobol
       PROCEDURE DIVISION.
           MAIN.
               CALL "count-tx-inputs-at-script"
                    USING POOL-SCRIPT
                    RETURNING WS-COUNT.
               IF WS-COUNT IS LESS THAN WS-REQUESTED-INDEX
                  REJECT BECAUSE "requested input index out of range"
               END-IF.
               CALL "value-of-nth-input-asset"
                    USING WS-REQUESTED-INDEX POOL-POLICY POOL-NAME
                    RETURNING WS-AMOUNT.
               IF WS-AMOUNT IS LESS THAN 1
                  REJECT BECAUSE "pool input lacks the pool token"
               END-IF.
               ACCEPT.
```

DON'T counter-example: `CALL "address-of-nth-output" USING WS-I
RETURNING WS-ADDR.` — the name does not exist; the address read at a
runtime index is the recorded residual.

---

residual-closure R4 census lane R4CL (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-3 review after fix rounds 1 and 2), merged; renumbered CBL-42 (as drafted) → CBL-46.

**CBL-46 — The total-count probes: `count-tx-inputs` /
`count-tx-outputs` are the context-list length reads.** The CBL-31
probe family extends with the two no-param spellings `CALL
"count-tx-inputs" RETURNING WS-N.` and `CALL "count-tx-outputs"
RETURNING WS-N.` — the exact element count of `txInfo.inputs` /
`txInfo.outputs` (the list-length walk proper; elements are never
inspected — a count is a length, not a validation). An empty side
reads 0; a non-list field faults the script (fail-closed — never a
zero count); the probes compose with CBL-32's guard law: compare a
datum/redeemer-supplied index against the count BEFORE any
`value-of-nth-*` read. DO (the exactly-one-total-output leg):

```cobol
               CALL "count-tx-outputs" RETURNING WS-OUTS.
               IF WS-OUTS IS NOT EQUAL TO 1
                  REJECT BECAUSE "expected exactly one total output"
               END-IF.
```

DON'T: key the total counts (the at-script/address-keyed probes of
CBL-31 own entry selection — the total counts own the SIDE); treat a
count as a presence test for a specific entry (use the keyed counts);
or read `value-of-nth-*` with a datum index unguarded against
`count-tx-inputs`/`count-tx-outputs` (CBL-32).

---

residual-closure R4 census lane R4BS (2026-10-13), reviewed ACCEPT by gpt-6.1-sol (round-4 review after fix rounds 1 to 3), merged; renumbered CBL-42 (as drafted) → CBL-47. Application-time correction: the lane text gave the INTEGER-TO-BYTES arguments as (value, width, endianness flag); the right order is (big-endian flag, width, value) with a Boolean first argument (src/cps/transform_expr.ml, checked by a compile: the emitted UPLC applies integerToByteString to True, 8, then the value). Two more corrections found by the same check against that source: the DO example now reads SLICE-BYTES(1, 4, WS-NAME) (the lane wrote the arguments as (WS-NAME, 1, 4); the order is start, length, bytes, as the emitted sliceByteString shows), and "Bool-first" is narrowed to the bitwise members that take a Boolean (AND/OR/XOR first; COMPLEMENT is unary; SHIFT/ROTATE/TEST-BIT take bytes then count or index; WRITE-BIT takes bytes, index, Boolean).

**CBL-47 — The byte FUNCTION catalogue (CBL-25's GRAMMAR §6 pointer,
completed).** The sanctioned byte spellings are the IMPLEMENTED catalogue
of the FUNCTION surface (`src/cps/transform_expr.ml`, landed 2026-06-15
`cd0eadb06`, attested in accepted CU-043/CU-057/CU-213): APPEND-BYTES,
SLICE-BYTES, LENGTH-BYTES, EQ-BYTES/EQUALS-BYTES, LT-BYTES/
LESS-THAN-BYTES, LE-BYTES (and each spelling's BYTESTRING/BYTES
variants), CONS-BYTES, INDEX-BYTES, REPLICATE-BYTE, the bitwise family
(AND/OR/XOR/COMPLEMENT/SHIFT/ROTATE/TEST-BIT/WRITE-BIT-BYTES; AND/OR/XOR
take the Boolean padding flag first, COMPLEMENT is unary, SHIFT/ROTATE/
TEST-BIT take (bytes, count-or-index) and WRITE-BIT takes (bytes, index,
Boolean))
with the fail-closed BYTESTRING-AND/OR/XOR policy spellings, and the
conversions INTEGER-TO-BYTES (big-endian flag, width, value) /
BYTES-TO-INTEGER (endianness flag, bytes). The v1.0 GRAMMAR §6 document
catalogue (APPEND-BYTES | LENGTH-BYTES | SLICE-BYTES | EQUALS-BYTES) is
the subset in the doc, not the surface's boundary: a corpus note citing
CBL-25 for a "missing" slice/append/index/ordering intrinsic is stale on
its face. DO: `COMPUTE WS-TAG = FUNCTION SLICE-BYTES(1, 4, WS-NAME)` /
`IF FUNCTION LT-BYTES(WS-A, WS-B) …`. DON'T: cite CBL-25 for a byte
builtin the catalogue carries (record the real gap instead — CBL-26);
expect a variable-length byte PIC or a substring-search (contains)
intrinsic (neither exists — record per CBL-26).

Note (2026-10-24, DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS, no new CBL
number; rule broadened 2026-10-24 for the round-1 review, missing-PIC
fallback and fused-lowering inventory 2026-10-25 for the round-2
review): an `OCCURS` array element (flat or qualified) at a typed
`FUNCTION` position unwraps exactly like the other typed reads of
that element kind — every array is a `List Data`, so the element is
`unBData`-unwrapped for `PIC X/A` and `unIData`-unwrapped otherwise,
including a missing `PIC` (`USAGE INTEGER` arrays, PIC-less `LINKAGE`
`USAGE DATA` arrays), which takes the integer fallback
(`src/cps/transform_expr.ml`: one shared `array_elem_unwrap_primop`
decides for both `prepare_native_args` for the native-primop
builtins and `unwrap_array_arg_by_pic` for the `CONSTR-DATA` tag,
the `COUNT-SIGNATURES-IN` present flags, and the
`COUNT-TX-*-AT-ADDRESS-WITH-LOVELACE-AT-LEAST` minimums). The
unwrap is selected by the element's `PIC`, not by the position: a
kind-mismatched program still faults. Positions that take `Data`
(`SERIALISE-DATA`, `EQ-DATA`, …, and the `VALUE-OF-*`
policy/name keys — including the fused `MOVE FUNCTION`/`IF-REJECT`
guard lowering (`src/cps/transform.ml:1578`) — whose lifts pass
`OCCURS` elements through raw) keep the raw element. A `PIC X` `OCCURS` array initializes
each element with `bData`, not `iData`
(`src/cps/transform_perf.ml`: `wrap_as_data`). A nested `FUNCTION`
result is passed to the outer builtin as-is — a call result is
neither a `LINKAGE` read nor an array element, so no second
automatic unwrap fires: `EQUALS-BYTES(FUNCTION
UN-B-DATA(WS-ARR(2)), "AB")` succeeds. Recorded exceptions: the
`VALUE-OF-*` index is a syntactic
integer literal and cannot take an array element; unknown
`FUNCTION` names keep the raw operands and fail loudly downstream.
DO: pass `WS-SIGNATORY(i)` to `EQUALS-BYTES` directly. DON'T:
pre-unwrap an element by hand — it is redundant (no second unwrap
fires on a call result), and a kind-mismatched manual unwrap
faults.

Note (2026-10-25, DEBT-CBL-DATA-ARRAY-REMAINDER, no new CBL number;
the 2026-10-24 `LINKAGE`-scalar-tag exception above is lifted): a
`WORKING-STORAGE` `OCCURS`-group subordinate is itself a table
column — it initializes as a list of N element defaults (N =
nearest enclosing `OCCURS` count) and its indexed reads/writes walk
that list like a flat `OCCURS` leaf
(`src/cps/transform_perf.ml`: `build_var_init_list`). `MOVE` from an
`OCCURS` element unwraps with the element `PIC`'s primop (`unBData`
for `PIC X/A`; `src/cps/transform.ml`, through the one shared
`array_elem_unwrap_primop` decision), and `MOVE` of a scalar into an
element wraps with the destination `PIC`'s constructor (`bData` for
`PIC X/A`; `src/cps/transform_utils.ml` `ListUpdate`, whose new
`array_elem_wrap_primop` sibling delegates to that same decision). A
`LINKAGE` scalar at the `CONSTR-DATA` tag position now unwraps
(`WS` scalars stay raw). DO: index `WS` table subordinates
(`WS-R-NIBBLE (WS-K)`), move across the scalar/element boundary in
either kind. DON'T: hand-wrap an element being stored — the
destination arm wraps once already, and a second wrap faults.

---

cost research, strictness equalization (ruling 1 of 2026-10-13), lane family/eq-cabol (2026-10-14), author Claude Sonnet 5.5, reviewed ACCEPT by gpt-6.1-sol (`lode/critical-review/cost-autoresearch/eq-cabol/REVIEW.md`), merged; CBL-48 as proposed. Application-time correction: the proposal said "a declared TAG group of the script info"; the entry states the decoder's scope as the reviewer measured it (named immediate children only; the exclusions are listed). The DO and DON'T were run on the locked vesting fixture with the merged compiler and the guard (`scripts/cost/guard.py matrix --case locked-fc01-cabol`).

**CBL-48 — A named `TAG n` child of the script-info group is an exact
record.** A named immediate child of the tagged script-info group that
carries `TAG n` and declares children (the spent reference; the Just
payload of an `OPTIONAL` datum; the Credential, certificate, Voter or
proposal group of the other purposes) is decoded as a constructor with
tag `n` and exactly as many fields as the group declares child items.
`FILLER` items inside the group count; 88-level condition names and
`REDEFINES` overlays do not. A constructor with more or fewer fields ends
in the script's own error term before the procedure runs, whether or not
the procedure reads the fields (`src/cps/transform_si_walker.ml`:
`declared_arity`, `exact_fields`; `src/cps/transform_v3_helpers.ml`:
`validate_exact_list_explicit`, which tests for the end of the list before
every step, so a short constructor is a reject and not a builtin fault).
Not checked by this entry: the Data kind and the byte length of the
fields (a reference whose id is not bytes, or whose index is not an
integer, is still accepted when the procedure does not use the field; an
integer where the constructor belongs ends in a builtin fault, not in the
error term). Outside the rule, with the old behaviour: a child named
`FILLER` (even with `TAG` and children), groups nested inside a checked
group, a `TAG` group with no children (tag check only), untagged legacy
script-info records, `SCRIPT-PURPOSE ANY`, the redeemer, the records
inside `TX-INFO`, and Data that the procedure destructures later.
DO: declare every field the ledger sends, and write `FILLER USAGE DATA.`
for a field the procedure does not read:
```cobol
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
```
(the locked vesting fixture, `test/family/locked_fc01/family_vesting_claim.cabol`)
— a reference `Constr 0 [id, index]` passes; `Constr 0 [id]` and
`Constr 0 [id, index, extra]` reject by the error term; the same holds
for the datum behind `OPTIONAL` (the locked vesting fixture declares two
datum fields: one or three fields reject). DON'T: leave out a field the
ledger sends and expect the context to pass (the count is the declared
count); write a test context whose field count differs from the
declaration (two such contexts passed before this rule only because the
count was not checked); cite this entry for a field-kind or length
check (there is none; record that gap per CBL-26).

---

residual-closure strictness work, round 2 (rulings 5, 9 and 16 of 2026-10-14), lane family/eq-cabol, author Claude Sonnet 5.5, reviewed by gpt-6.1-sol in two rounds (`lode/critical-review/cost-autoresearch/eq-cabol/REVIEW-ID.md`: REVISE, six changes; `REVIEW-ID-R2.md`: compiler accepted, register wording left), merged; CBL-49 as proposed, with the reviewer's wording corrections applied by the controller: the parity claim names its evaluator, the closure-tag sentence states the ruled common law, three claims are bounded to their tested scope. The locked vesting fixture's 118 guard rows are identical with PasCard's (with PasCard's strict closure, PAS-31) under the evaluator pinned since 2026-10-14; beyond the fixture CABOL keeps its own law (ruling 9), and the known differences to PasCard are listed.

**CBL-49 — The context boundary rejects malformed Data by the script's own error term, and checks the declared types of the items a program declares.** Every Data value that the compiled script unwraps in the generic preamble, or that a program declares with a typed USAGE, is tested for its Data kind before it is unwrapped; every record is proven to have its tag and exact field count by a test for the end of the list before each step. A malformed value ends in the script's error term, not in a builtin fault. This is CABOL's law of declared fields: it validates what the program DECLARES, eagerly, before the procedure runs, whether or not the procedure reads the item. PasCard validates what the procedure CONSUMES.

**What is checked**

1. The generic preamble, for every purpose and every program that declares a context (tagged or not): ScriptContext (`Constr 0`, 3 fields), TxInfo (`Constr 0`, 16 fields), the script info of the declared purpose (its tag and field count), and the payload the preamble itself unwraps: the Minting currency symbol (bytes), the Certifying and Proposing index (integer), the Maybe around a spending datum (Just with 1 field, Nothing with 0). Under `SCRIPT-PURPOSE ANY` the script info must be a constructor (kind check); its tag and field count stay arbitrary and its children are not walked.
2. A named child of the script-info group and a named child of a `TAG n` group of it whose item declares one of these USAGEs, once the record's count is proven: `USAGE INTEGER` and `USAGE POSIX-TIME` an integer; `USAGE BYTE-STRING` bytes of any length (`PIC X(32) USAGE BYTE-STRING` is a kind check only); `USAGE PAYMENT-KEY-HASH` bytes of exactly 28 (the PIC is ignored). The count proof and the checks of one record are one walk.
3. A child of the `TX-INFO` group, at its TxInfo field, in the same walk that proves the 16 fields: `USAGE PAYMENT-KEY-HASH ... OCCURS DYNAMIC` a Data list whose every element is 28 bytes (the whole list is walked, an element after a match is checked too); `USAGE POSIX-TIME-RANGE` the interval's lower side: `Constr 0` with 2 fields, the lower `Bound` `Constr 0` with 2 fields, its point exactly `NegInf` (tag 0) or `PosInf` (tag 2) with no field or `Finite` (tag 1) with one integer, and its closure exactly a Bool (`Constr 0 []` or `Constr 1 []`). Every other tag, negative ones included, is rejected. A non-finite lower bound is well formed; the statement that reads it (`VALIDATE TIME-RANGE ... IS AT OR AFTER`) fails it closed. The VALIDATE SIGNATURE and VALIDATE TIME-RANGE (lower bound) statements reuse the list and the decomposition that the boundary checked when the declaration puts them at TxInfo fields 8 and 7; otherwise they decode the field themselves.
4. Layout. A `FILLER` item occupies its position and counts for the arity, and carries NO kind, length or type check, also when it names a typed USAGE, in `TX-INFO` and inside a `TAG` group. A `REDEFINES` overlay names the field of its base and occupies no position (as in a `TAG` group). An explicit `FIELD-INDEX` names the field. A typed item whose implicit position lies outside the 16 TxInfo fields is refused at compile time with a located diagnostic (an explicit position outside them is DATA008).
5. Any other typed `OCCURS DYNAMIC` item in the covered boundary (not a key-hash list) is checked as a list and nothing more: its elements are not inspected.

**Where it is not CBL-49** (unchanged, with the old behaviour): a child named `FILLER`; the children of a group nested inside a checked group (`CLAIM-WINDOW` in the datum); a `TAG` group with no children (tag, kind and the Maybe wrapper only); untagged legacy script-info records (the generic preamble only); the children of the script info under `SCRIPT-PURPOSE ANY` (not walked; the TX-INFO children are checked); the redeemer; TxInfo items the program does not declare with a typed USAGE (counted, not typed); the upper bound of the interval; and Data that later statements destructure themselves (`CALL` intrinsics, `ASSERT`, `EVALUATE MATCHING`, reference inputs). No claim of totality is made for those later decoders.

**Known differences to PasCard** (CABOL's own law; PasCard's compiler and PlutusV3 unit are unchanged)

- Eager against demand-driven. CABOL checks every declared typed item before the procedure; PasCard checks the fields the policy consumes. A malformed datum field, signatory or interval that the procedure never reads is rejected by CABOL and accepted by PasCard. A field a program declares as `FILLER` or plain `USAGE DATA` is accepted by both.
- OPTIONAL. A datum that is `Nothing` reaches the CABOL procedure (`IS OMITTED` decides); PasCard's datum cast rejects it. This difference on well-formed input is older than CBL-49 and is kept: CABOL's OPTIONAL semantics stand. A malformed `Nothing` (with a field) and a `Just` without payload are rejected by both.
- ANY. CABOL requires the outer constructor of the script info; since user decision 2026-11-12 PasCard requires it too on its R2 params-without-cast route (tag, arity and payload stay raw there, as in CABOL).
- Other purposes. CABOL requires an integer index for Certifying and Proposing and bytes for the Minting symbol, with explicit rejects; PasCard accepts a byte index for Certifying and Proposing (the payload is not consumed) and rejects an integer in place of the Minting bytes symbol; valid bytes accept in both.
- Closure tags. A closure is a Bool: CABOL accepts exactly tags 0 and 1 and rejects every other tag, positive and negative. Since ruling 16 of 2026-10-14 this is the law of all five languages (PasCard and Karda were changed to it); it is no longer a difference. An earlier observation that PasCard rejected tags 2 and 7 to 13 came from the defect of the evaluator pinned before that day, not from PasCard.
- Points. CABOL's boundary admits infinite lower points as well formed; PasCard's lower-bound reader rejects them as malformed. On the locked fixture both reject (CABOL by the time statement).
- Upper bound: neither checks it.

**Cost.** The generic preamble costs every program that declares a context (a program without a context skips the preamble, and a plain `USAGE DATA` item gets no declared-type check). Measured on the context-declaring family programs: the seven spending cases +11,721,632 CPU, +47,862 memory, +412 witness bytes; the minting family case (fc04) +10,940,668 CPU, +389 bytes (measured with the default optimization level). The locked fixture pays for the typed checks as well: 28,592,251 → 58,459,223 CPU, 870 → 2,111 bytes (PasCard's fixture: 55,800,042 CPU, 2,033 bytes).

**DO** (each context below is in `test/test_context_boundary_total.ml` or `test/boundary_cases.ml` and was run against the final compiler; the locked fixture `test/family/locked_fc01/family_vesting_claim.cabol`):
```cobol
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 SPENDING-REF   USAGE DATA TAG 0.
                04 TX-ID       PIC X(32) USAGE BYTE-STRING.
                04 TX-INDEX    USAGE INTEGER.
             03 VESTING-DATUM  USAGE DATA TAG 0 OPTIONAL.
                04 BENEFICIARY
                   PIC X(28) USAGE PAYMENT-KEY-HASH.
                04 DEADLINE    USAGE POSIX-TIME.
```
accepts: an interval `[Finite 2000 closed, PosInf closed]`, an open lower bound, one or several 28-byte signatories, an empty or long reference id, a negative or huge index, a negative deadline. It rejects by the error term: a context, TxInfo, script info, reference or datum that is not a constructor; a TxInfo of 15 fields; a record with one field more or fewer; an id that is an integer or an index that is bytes; a hash of 27 bytes or an integer; a deadline that is bytes; a Maybe that is an integer or a Just without payload; signatories that are not a list or hold an integer or a 27-byte element anywhere; an interval, bound, point or closure of the wrong kind, tag or field count (closure tag 2, -1 or -2; a point of tag -1; a Finite point without a time; a PosInf point with a field). Typed `FILLER` (`03 FILLER USAGE INTEGER.` over the ledger's input list, `04 FILLER USAGE PAYMENT-KEY-HASH.` over an integer) accepts; `03 FEE USAGE INTEGER.` followed by `03 FEE-ALIAS REDEFINES FEE USAGE INTEGER.` accepts the ledger's integer fee.

**DON'T:** write `PIC X(32)` and expect 32 bytes; declare an item as `FILLER` (typed or not) or `USAGE DATA` and expect its kind to be checked; rely on the upper bound, on a nested group, or on the redeemer being checked; expect a `Nothing` datum to be rejected before the procedure when the item is `OPTIONAL`; declare a typed item as a seventeenth `TX-INFO` child (it is refused at compile time); use a test context whose item has another kind, length or field count than its declaration (a 19-byte "hash" or a two-field datum for a one-child group was accepted only because nothing checked it); expect a `VALIDATE` statement to read a TxInfo field that the program declares elsewhere than at its ledger position.

**Provenance notes.** The two added AST fields (`declared_type`, `occurs_dynamic`) change the structural hash that parser source-level bookkeeping uses: a program that had a false PARSE-041 on two identical-looking nested groups of different typed USAGE now parses (a repaired false rejection); the change is not claimed to be byte-additive for every program. Of the source-map goldens, the six `.uplc.golden` / `.pretty.uplc.golden` files and the two `size_error_test` map goldens were stale before CBL-49; the four map goldens of `test_replace_directive` and `evaluate_range_test` matched the base compiler and were made stale by CBL-49 and re-pinned. The `pluc` pinned before 2026-10-14 classified constructor tag 2 as a list and tags 7 to 126 as an integer in `chooseData`, so a well-formed REWARDING script info (tag 2) was rejected by the kind test under it; that was the evaluator's defect, not part of the law. The fixed evaluator pinned since then (pluc-private `d35af1cc`) accepts it.

---

residual-closure strictness work, closure lane 10k (rulings 16 and 24 of 2026-10-14), lane family/closure-rest, author grok-4.7, reviewed by gpt-6.1-sol in three rounds (`lode/critical-review/cost-autoresearch/closure-rest/REVIEW.md`: REVISE, CardaLog recoverable misses and a cheaper kind check; `REVIEW-R2.md`: REVISE, scope the fatal check to the owned readers; `REVIEW-R3.md`: REVISE, remaining user-data faults), round 4 checked by the controller against the reviewer's round-3 probes, merged; applied from the lane's proposal. Worked rows run with the fixed evaluator (pluc-private `d35af1cc`).

**CBL-50 — Self-decoded validity bounds require a Bool closure (extends CBL-49).** CBL-49 does not cover the upper bound of the interval, nor Data that a later statement destructures itself. Two of those arms now check the closure. `transform_v3_helpers.bound_effective_endpoint` (`TX-VALID-FROM`, `TX-VALID-TO`) and `transform_validate.bound_effective_endpoint` when no closure tag was pre-proved (`VALIDATE TIME-RANGE IS AFTER`, `IS BEFORE`, `IS AT OR BEFORE`, `IS AT OR AFTER`, and `VALIDITY-RANGE END IS AFTER`) require constructor kind, tag 0 or tag 1, and zero fields. Anything else is the script error `validity closure is not a Bool`. The arm that receives a tag the `POSIX-TIME-RANGE` boundary already proved is unchanged. Open on a lower bound stays `t + 1`. Open on an upper bound stays `t - 1`. Closed stays `t`.

**DO** — `TX-VALID-FROM` compared with 1000. Both accept:

- Finite 1000, `Constr 1 []` (closed). Effective start 1000.
- Finite 999, `Constr 0 []` (open). Effective start 1000.

**DO** — `VALIDATE TIME-RANGE IS BEFORE DEADLINE`, deadline 2001. Both accept:

- Finite upper 2000, `Constr 1 []` (closed). Effective end 2000, and 2000 < 2001.
- Finite upper 2001, `Constr 0 []` (open). Effective end 2000, and 2000 < 2001.

**DON'T** — the same programs reject with the error term:

- `TX-VALID-FROM` at finite 999, `Constr 1 []` (closed). Effective start 999.
- `VALIDATE TIME-RANGE IS BEFORE DEADLINE` at finite upper 2000 with deadline 2000. Effective end 2000, and 2000 < 2000 is false.
- `TX-VALID-FROM` at finite 1000, and the BEFORE fence at finite upper 2000, with `Constr 2 []`, `Constr 3 []`, `Constr 7 []`, `Constr 127 []`, `Constr 0 [I 5]`, `Constr 1 [I 5]`, or an integer closure. These are not a Bool.

`TX-VALID-TO` compared with 2000 accepts finite 2000 closed and finite 2001 open, and rejects finite 2001 closed and the same non-Bool closures. `VALIDATE TIME-RANGE IS AFTER DEADLINE` with deadline 999 accepts finite lower 1000 closed and finite lower 999 open.

The three decoders above now take the Bool from `chooseData` as the kind condition. The reject term, the one unwrap, the empty-field test, the exact 0/1 admission, the endpoint arithmetic, and CABOL's pre-proved arm are unchanged. `transform_v3_helpers.require_kind` is unchanged.

**CBL-56 — Run-time check classes can be turned off (rulings 17 to 20, 2026-10-14).** Three classes of run-time checks can be turned off; every class is on by default, and `-O` never changes a verdict. A class is off when the source or `--unchecked=CLASS[,CLASS...]` names it (`ledger-context`, `fault-guards`, `purpose`); `--checked=CLASS` or `--checked=all` turns classes back on and beats the source. An unknown class is an error that lists the three names. The compiler prints one warning per class that is off, with the directive's location or `command line`, and the uplc.map and the blueprint list the classes that are off; the UPLC carries no marker.

- `ledger-context` skips the shape checks of what the ledger builds: TxInfo and its fields, ScriptInfo fields, the validity range and its closure Bool, signatories, the spent output reference. The datum, the redeemer, parameters, other user Data and the program's own checks stay. The ScriptInfo purpose tag test belongs to `purpose`, not to this class.
Scope (user decision 2026-11-11): a no-purpose (R1) script ignores its argument and decodes nothing, so no `ledger-context` check is emitted for it — it accepts any argument under every flag.
- `fault-guards` drops a check only when a builtin that fails on the same inputs runs right after it on every path (a kind test before `unConstrData`/`unIData`/`unBData`/`unListData`/`unMapData`, an empty-list test before `headList`/`tailList`). The verdict stays; the reject kind may change from the error term to an evaluator fault. Exact-length checks, tag tests, checks on values read lazily or on some paths only, and checks whose failure selects another clause or alternative stay.
- `purpose` drops the check that the script runs under its declared purpose, including the ScriptInfo tag test.

The classes act on the locked route only (the route of `test/family/locked_fc01/`); every other route refuses a source or command line that leaves a class off with a located diagnostic that names the route.

In-source form, in the CONFIGURATION SECTION after `COMPILER-TARGET.`: `CHECKING LEDGER-CONTEXT IS OFF.`, `CHECKING FAULT-GUARDS IS OFF.`, `CHECKING PURPOSE IS OFF.` (`IS ON` records nothing; an unknown class is PARSE-043). The Midnight route refuses them (`CABOL-CHECK-ROUTE`).

**DO** — `cabol compile --unchecked=fault-guards` on the locked fixture: the accepting spending context accepts; a datum whose deadline is bytes rejects as an evaluator fault (with the class on: by check). User-record arity failures keep their explicit check.

**DON'T** — `--unchecked=purpose` does not make a rewarding context succeed: the measured rewarding context rejects by check (the spending ScriptInfo arity stays).

**CBL-57 — Writes to LINKAGE items are compile errors on the Cardano target (user decision 2026-10-24).** A `PROCEDURE DIVISION` write to a `LINKAGE SECTION` item is refused with a located diagnostic: `file:line:col: error: [CBL-57] <NAME> is a LINKAGE item (read-only transaction input); MOVE it into a WORKING-STORAGE item and write that.` LINKAGE items are read-only transaction inputs; a write used to compile and be silently lost (later reads resolve the script-context field chain again). Every static write form is refused — MOVE (TO and CORRESPONDING), COMPUTE (all targets), ADD (TO), SUBTRACT (FROM), SET, STRING (INTO and POINTER), UNSTRING (INTO, POINTER, TALLYING), INSPECT (REPLACING and TALLYING), PERFORM VARYING (the control; MAP accumulators that denote LINKAGE storage), SEARCH VARYING (on an INDEXED BY table, the VARYING item, which the search writes each position from its entry value; and writes in the WHEN branches), CALL RETURNING — to a 01 record, a subordinate, a group as a whole, an OCCURS element, a level-88 name, a REDEFINES alias, or a COPY-book item, wherever the write sits (paragraphs and entry points are all walked). The SEARCH index and the MAP key/value are flow-local binders and are never refused. STRING/UNSTRING WITH POINTER and UNSTRING TALLYING IN targets count as writes: a LINKAGE item there is refused (lane 31 threads the pointer/count through the lowering, closing DEBT-CBL57-POINTER-TALLYING-IGNORED). Reads of LINKAGE items are unchanged. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply: there LINKAGE holds ENTRY-POINT USING arguments and GOBACK RETURNING outputs, and writing them is legitimate.

**DO** — copy first, then write the copy:

```
       WORKING-STORAGE SECTION.
       01 WS-N PIC 9(4).
       ...
           MOVE INPUT-N TO WS-N.
           MOVE 7 TO WS-N.
```

**DON'T** — `MOVE 7 TO INPUT-N.` (or any write form above to a LINKAGE item) under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-57 naming the item.

compiler-backlog lane family/compiler-backlog-20261024 (2026-10-24), commits aa2335dd7 (round 1) and round-2 follow-ups; DEBT-RC-CABOL-BUILTIN-ARGS. Builtin FUNCTION calls are checked at the semantic check (Cabol_validation.Type_checker, codes TYPE007/TYPE008); the unknown-CALL error is located on every transform-running subcommand. Every newly refused program failed before (a wrong-argument artifact, a late codegen failure, a runtime evaluator fault, or an uncaught exception); the fault class did produce artifacts at base — the round-2 probes compiled and then faulted at pluc evaluation — so refusal replaces a faulting artifact, never a working one. The one emitter change is the round-3 Data-position fix (a nested definite-bytestring result lowers with BData instead of IData). Regression: test/reg_RC_builtin_function_args.ml (36 tests: the round-1 pins, the round-1 review's exact probe programs — Boolean-carrying items, native BLS kinds, both AND/OR sides, nested calls, nested call spans — and the round-2 review's three blocking variants — COMPUTE NOT ON SIZE ERROR, identical-call spans, nested bytes at Data — with exact file, line, column and message). Corpus gate: make compile-examples 247 passed / 6 Midnight failures (unchanged from base); 8/8 family manifests compile. The calibration that keeps every compiling corpus program compiling (no program newly refused) is recorded in DEBT-RC-CABOL-BUILTIN-ARGS.

**CBL-58 — Builtin FUNCTION arity and argument kinds check at the semantic check.** Every builtin FUNCTION the Cardano lowering maps is table-driven in the semantic check: 123 spellings — 84 canonical names (one per lowering arm) and 39 aliases — case- and underscore-insensitive, exact arity (variadic LIST-DATA; even >= 2 present-flag/signer pairs for COUNT-SIGNATURES-IN), per-position kinds (Boolean / integer / bytestring / Data / integer-literal / G1-element / G2-element / Miller-loop-result), and the definite UPLC result kind of every entry. The kind rule refuses only a DEFINITE mismatch: a literal of the wrong kind, a nested call whose scalar result kind is definite (ADD-INTEGER yields an integer, SHA-256 a bytestring, BLS12-381-G1-HASHTOGROUP a G1 element, EQ-INTEGER a Boolean), an arity error, or anything but an integer literal at an integer-literal-only position. A DATA ITEM's run-time kind is not fixed by its PICTURE (base programs MOVE TRUE or a G1 element into a numeric item and use it), so data items are UNKNOWN and pass; Data-yielding and unmapped call results pass the same way. Both AND/OR operands and every nested call (arity, kinds, locations) are checked; every diagnostic points at the offending FUNCTION call via program.function_call_spans (the parser records each operand-rule call span; the lowering ignores it). Argument orders to note: SLICE-BYTESTRING takes (start, length, bytes), and BLS scalarMul takes (scalar, element). Midnight programs skip this check (midnight_ir owns the intrinsics). A mismatch refuses with a located diagnostic naming the function, the argument position, the expected kind and the found kind.

**DON'T** — `MOVE FUNCTION INTEGER-TO-BYTES(WS-N, 8, TRUE) TO WS-BS.` refuses: `reg-rc-builtin.cabol:19:9: error: [TYPE007] FUNCTION INTEGER-TO-BYTES: argument 3 must be an integer, but found a Boolean literal` (arguments 1-2 pass: WS-N is UNKNOWN, 8 is an integer; before: compiled, emitting integerToByteString with the arguments in the wrong positions). **DO** — `MOVE FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8, WS-AMT-CACHE)` still compiles (corpus order). **DO** — `MOVE FUNCTION INTEGER-TO-BYTES(WS-B, 1, WS-N) TO WS-X.` after `MOVE TRUE TO WS-B` still compiles byte-identically (WS-B carries TRUE at run time).

**CBL-59 — Unmapped FUNCTION names refuse at the semantic check.** A FUNCTION name the compiler does not map (e.g. INTEGER-TO-STRING, which has no UPLC builtin) refuses at the semantic check with a located diagnostic (code TYPE008) listing the supported FUNCTION names, instead of dying late in code generation.

**DON'T** — `MOVE FUNCTION INTEGER-TO-STRING(WS-N) TO WS-S.` refuses: `reg-rc-builtin.cabol:19:9: error: [TYPE008] FUNCTION INTEGER-TO-STRING is not mapped by this compiler (no UPLC builtin implements it); supported FUNCTION names: ADD-INTEGER, ...` (before: `error: [BE-CODEGEN] Builtin INTEGER-TO-STRING not yet mapped`).

**CBL-60 — Every transform-running subcommand reports the same located diagnostic.** `cabol cps` on an unknown CALL name died with an uncaught Cabol_cps.Transform_error.Error (exit 2). It now catches the error and reports `CPS transformation error: <file>:<line>:<col>: Invalid CALL usage: Unknown function: <name>`, exiting non-zero — the same located diagnostic `cabol compile` reports (the unknown-CALL error itself now carries the CALL statement's span via raise_located; the message text is unchanged). `cabol parse` stays syntax-only.

**CBL-61 — A data name declared in both WORKING-STORAGE and LINKAGE is a compile error on the Cardano target (user decision 2026-10-25).** Either section alone resolves an unqualified name, but the two resolutions disagree (plain reads resolve LINKAGE-first while the WS-only lookup resolves WS-first), so the name is ambiguous. The check runs on declarations, before lowering, so it fires before any CBL-57 refusal of that name: `prog.cabol:10:11: error: [CBL-61] N is declared in both WORKING-STORAGE (8:11) and LINKAGE (10:11); rename one (an unqualified N is ambiguous).` One diagnostic per clashing name: declarations group by the compiler's own case-insensitive name equality (COBOL names are case-insensitive), so a name declared twice in one section still raises exactly one diagnostic; diagnostics are ordered by each name's first WORKING-STORAGE declaration. Each diagnostic is located at the FIRST LINKAGE declaration of its name — always the later section, since the grammar fixes WORKING-STORAGE before LINKAGE, in the parser's production order after COPY expansion (never a line-number comparison) — spelled as the first WORKING-STORAGE declaration spells it, naming EVERY declaration of that name in both sections, each list in declaration order (a single-location section keeps the `(8:11)` form). Only data-description names count, at any level including LINKAGE 01 record names; level-88 condition names are not data names, and FILLER (any case) is excluded. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57). Regression: test/reg_CBL61_ws_linkage_clash.ml (WS-first and LINKAGE-first order via a COPY-book, nested levels, 88-level boundary, case variants, duplicate declarations grouping to one diagnostic with every location named — including the reviewer's duplicate_name input on the transform, CLI compile/run/blueprint/batch, and LSP routes — the reviewer's ws_observe/resolution probes now refusing CBL-61, CLI and LSP pins). Corpus gate: the survey over all tracked .cabol/.cabal sources at -O1 reports CBL-61 only on the lane's own fixtures.

**DON'T** — declare `01 N` in WORKING-STORAGE and `15 N` in LINKAGE under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-61 naming both declarations even when nothing ever writes `N`.

**CBL-62 — Unsubscripted table-field references are located compile errors.** A "table field" is a data item described with OCCURS (a flat OCCURS leaf or an OCCURS group) or any item subordinate to one, at any depth, in WORKING-STORAGE or LINKAGE. A reference to a table field WITHOUT a subscript at a position where the lowering reads or writes ONE element value is refused, located at the reference: conditions (IF/EVALUATE/UNTIL/WHEN), arithmetic (COMPUTE/ADD/SUBTRACT), MOVE source and destination, FUNCTION scalar arguments and CALL RETURNING, STRING/UNSTRING/INSPECT element positions, 88-level condition names defined under a table field, qualified forms (X OF G, X IN G), group operations that would move a table field without a subscript (MOVE CORRESPONDING, group MOVE over an OCCURS group or a group containing table fields), and the EVALUATE MATCHING scrutinee. The check lives at the single seam where an identifier is resolved to one element value (`transform_operand`'s `OpIdentifier` arm and the qualified fallbacks, plus the binding sites that bypass operands); the message names the field and its nearest OCCURS item with the subscript spelling to use. Positions where the language takes the WHOLE table stay legal and unchanged: the SEARCH/SEARCH ALL table name, LENGTH OF, CONTAINS/IN, the DISPLAY trace of a table itself, the INSPECT tallying target (which traverses the target as a whole list), FUNCTION parameters that take a whole table (NULL-LIST/HEAD-LIST/TAIL-LIST, CONSTR-DATA fields, the SERIALISE-DATA argument, both EQ-DATA arguments, LIST-DATA items; COUNT-SIGNATURES-IN signers and the one-Data value/lookup positions stay element), and subscripted element reads. The check is gated on the Cardano target (same gate as CBL-57; Midnight unaffected). Rule order on one operand: CBL-61 > CBL-57 > CBL-62 > CBL-63/64/65 — at write positions the CBL-57 refusal fires first (a LINKAGE write is CBL-57 whether or not it is subscripted), then CBL-62, so an unsubscripted table field in a STRING/UNSTRING write slot reports CBL-62, never CBL-63/64/65. The same text and location surface on compile/run/blueprint/batch/cps and as a ranged LSP diagnostic. Single-binding rule (user decision 2026-10-27): CBL-62 fires only when the referenced name has exactly ONE binding in the program. A name declared more than once (any section, REDEFINES members and group subordinates included, copybooks expanded), or also bound by an EVALUATE MATCHING pattern binder, a SELECT, a MAP key/value or SEARCH binder, a function-paragraph parameter, or any other construct that introduces the name with its own value, is never refused by CBL-62 anywhere in that program (it compiles exactly as base); overrides carrying the SAME item's value (PERFORM VARYING / UNTIL accumulators of the item, LINKAGE leaf caches of the item) are not second bindings. Example: `01 T PIC 9 OCCURS 3 TIMES VALUE 7.` with `COMPUTE N = T + 1.` refuses (`use T(n)`); `01 G OCCURS 3 TIMES. 05 X PIC 9.` with `WHEN CONSTR 0 (X)` anywhere in the program never refuses for `X`. A full-width REDEFINES alias declared once (`01 X REDEFINES A PIC 9.`) still carries the table and still refuses.

**DON'T** — `01 G OCCURS 3 TIMES. 05 X PIC 9(4) VALUE 7.` with `IF X IS EQUAL TO 7 ...` refuses: `prog.cabol:22:10: error: [CBL-62] X is a table field (G OCCURS 3); use X(n)` (before: compiled, then `Type mismatch: Expected integer constant` at run time). The same refusal covers `X OF G`, an 88-level under `X`, `MOVE CORRESPONDING G TO H`, `MOVE 9 TO X`, and a flat leaf (`05 A PIC 9(4) OCCURS 3 TIMES` with `IF A IS EQUAL TO 0` refuses `[CBL-62] A is a table field (A OCCURS 3)`). **DO** — `SEARCH G WHEN X(G_IDX) = 7 ...`, `COMPUTE N = LENGTH OF A`, `IF A CONTAINS 7`, `DISPLAY A`, `INSPECT NUMS TALLYING WS-COUNT FOR ALL WS-NEEDLE`, and subscripted reads/writes (`MOVE X(2) TO N`, `PERFORM VARYING I ... MOVE X(I) TO N`) still compile and evaluate exactly as before (byte-identical UPLC).

**CBL-63 — A STRING target / UNSTRING receiver must be an elementary alphanumeric (PIC X) byte slot on the Cardano target (user decision 2026-10-26).** Only the shapes MOVE can assign a byte string to lower: a group, OCCURS table (static or DYNAMIC), REDEFINES alias, MAP-OF item, OPTIONAL item, USAGE DATA (raw Data, not bytes), encoded usage (COMP-5/BINARY/Blockchain/OctetVector/ComputationalX), or a non-X picture is refused with a located diagnostic at the written operand, e.g. `lane31.cabol:16:46: error: [CBL-63] STRING INTO target NUM must be an elementary alphanumeric (PIC X) item: it is declared as PIC 9(4).` (a group receiver: `... UNSTRING receiver GRP must be an elementary alphanumeric (PIC X) item: it is a group item.`). A PIC-less elementary item passes (its runtime length is the only extent known); an undeclared name keeps the existing leniency for unknown names. CBL-61 (clash), CBL-57 (LINKAGE) and CBL-62 (table field) run first, so a LINKAGE target still reports CBL-57 and an unsubscripted table target reports CBL-62.

**DON'T** — `STRING "AB" DELIMITED BY SIZE INTO NUM.` with `01 NUM PIC 9(4)`: it is refused with CBL-63 naming the target instead of compiling a silently mistyped write.

**CBL-64 — A STRING/UNSTRING WITH POINTER item must be an integer item large enough to hold the extent + 1 on the Cardano target (user decision 2026-10-26, the ISO rule).** The need is target size + 1 for STRING, source-extent size + 1 for UNSTRING (a literal UNSTRING source counts its bytes); with no static size (a PIC-less target/source) only the integer half applies. A PIC-less item counts as an integer item only when the compiler binds it to an integer — an integer `VALUE` literal with a non-`BINARY` usage — anything else binds bytes (alphanumeric `VALUE`, no `VALUE`, `USAGE BINARY`) and is refused, e.g. `lane31.cabol:14:58: error: [CBL-64] STRING pointer P must be an integer item large enough to hold 7 (target size 6 + 1): its VALUE "3" binds bytes, not an integer.` Refusals are located at the POINTER operand, e.g. `lane31.cabol:16:63: error: [CBL-64] STRING pointer P must be an integer item large enough to hold 7 (target size 6 + 1): it is declared as PIC X(4).` and `lane31.cabol:16:63: error: [CBL-64] STRING pointer P (PIC 9(1)) holds at most 9 but must hold 10 (target size 9 + 1): use PIC 9(2) or larger.` (UNSTRING spells `UNSTRING pointer P ...` with the source size.) CBL-57 and CBL-62 run first, so a LINKAGE pointer still reports CBL-57 and an unsubscripted table pointer reports CBL-62.

**DON'T** — `STRING "AB" DELIMITED BY SIZE INTO OUT-X WITH POINTER P.` with `01 P PIC X(4)`: it is refused with CBL-64 naming the pointer instead of compiling a pointer the lowering cannot step.

**CBL-65 — An UNSTRING TALLYING IN item must be an integer item on the Cardano target (user decision 2026-10-26).** It counts receivers acted upon, so there is no size rule — only the integer shape, with the same PIC-less known-integer rule as CBL-64 (an integer `VALUE` literal with a non-`BINARY` usage; anything else binds bytes and is refused). Refusals are located at the TALLYING operand, e.g. `lane31.cabol:17:64: error: [CBL-65] UNSTRING TALLYING IN counter T must be an integer item: it is declared as PIC X(4).` CBL-57 and CBL-62 run first, so a LINKAGE tally still reports CBL-57 and an unsubscripted table tally reports CBL-62.

**DON'T** — `UNSTRING "A,B" DELIMITED BY "," INTO X Y TALLYING IN T.` with `01 T PIC X(4)`: it is refused with CBL-65 naming the tally.

**CBL-69 — A STRING source must not be a signed numeric item on the Cardano target (user decision 2026-10-27).** COBOL renders a signed source with a sign overpunch; this compiler does not invent that, so a `PIC S9(n)` source (scalar or OCCURS element) is a located compile error at the STRING statement, e.g. `prog.cabol:13:11: error: [CBL-69] STRING source WS-S is signed (PIC S9(3)); use an unsigned PIC 9 or alphanumeric item.` An unsigned `PIC 9(n)` source instead contributes its COBOL digits (see the lane-37 runtime paragraph below); a signed item used as a delimiter reports CBL-70, not CBL-69.

**DON'T** — `STRING "N=" DELIMITED BY SIZE WS-S DELIMITED BY SIZE INTO WS-OUT.` with `01 WS-S PIC S9(3)`: it is refused with CBL-69 instead of compiling a silently mistyped source.

**CBL-70 — A STRING/UNSTRING delimiter must be alphanumeric on the Cardano target (user decision 2026-10-27).** A numeric delimiter (an integer literal, a `PIC 9` / `S9` identifier, or an OCCURS element of one) is a located compile error at the statement, e.g. `prog.cabol:13:11: error: [CBL-70] STRING delimiter must be alphanumeric: WS-D is declared as PIC 9(1).` (UNSTRING spells `UNSTRING delimiter must be alphanumeric`.) Refusals run after CBL-57/63/64/65 so those keep precedence.

**DON'T** — `STRING "A1B" DELIMITED BY WS-D INTO WS-OUT.` with `01 WS-D PIC 9(1)`: it is refused with CBL-70 naming the declaration instead of compiling a delimiter the scanner cannot step.

**CBL-71 — LENGTH OF a group item is not defined in CABOL on the Cardano target (user decision 2026-10-27).** Members are separate values, so `LENGTH OF GRP` is a located compile error at the LENGTH OF operand (the arithmetic-node span when available, else the statement), naming the group's first members in the hint (up to three, `, ...` when more), e.g. `prog.cabol:16:30: error: [CBL-71] LENGTH OF a group item is not defined in CABOL (members are separate values); use LENGTH OF A, B.`

**DON'T** — `COMPUTE L = LENGTH OF GRP.` with `01 GRP.` grouping `05 A` and `05 B`: it is refused with CBL-71 instead of compiling the list-count lowering that faults at run time.

**CBL-72 — An UNSTRING source must not be numeric on the Cardano target (user decision 2026-10-27).** A `PIC 9` / `S9` identifier (or OCCURS element of one) as the UNSTRING source is a located compile error at the statement, e.g. `prog.cabol:14:11: error: [CBL-72] UNSTRING source WS-N is numeric (PIC 9(3)); use an alphanumeric item.` A PIC-less source keeps today's behavior (Q3 names a PIC); literals are bytes. Refusals run after CBL-57/63/64/65 so those keep precedence.

**DON'T** — `UNSTRING WS-N DELIMITED BY "," INTO X Y.` with `01 WS-N PIC 9(3)`: it is refused with CBL-72 instead of compiling a source the scanner cannot step.

**CBL-73 — A numeric STRING source must declare its digit width on the Cardano target (user decision 2026-10-27).** `01 N VALUE 42.` holds an integer but declares no `PIC`, so S1's n-digit rule cannot apply: a PIC-less integer-bound WS scalar used as a STRING source is a located compile error at the statement, e.g. `prog.cabol:13:11: error: [CBL-73] STRING source N has no PIC; declare PIC 9(n) to give its digit width.` An integer literal source keeps the static-digits path; BINARY/DATA usages, groups/tables/aliases and linkage names keep today's path. Refusals run after CBL-57/63/64/65 and after CBL-69 (a signed source reports CBL-69, which carries a PIC).

**DON'T** — `STRING "N=" DELIMITED BY SIZE N DELIMITED BY SIZE INTO WS-OUT.` with `01 N VALUE 42.`: it is refused with CBL-73 instead of compiling a widthless source; declare `01 N PIC 9(2) VALUE 42.` to contribute `"42"`.

**CBL-76 — A numeric item with a non-numeric VALUE is a located compile error on the Cardano target (user decision 2026-10-27).** A `PIC 9` / `S9` item (any digits, any level, `WORKING-STORAGE` or any other section the lane checks read) with an alphanumeric, hex, `SPACE`/`SPACES`, or `LOW-VALUE`/`LOW-VALUES` `VALUE` cannot stand — the item holds an integer — so the declaration is refused at the `VALUE` literal, before any statement check runs, e.g. `prog.cabol:7:27: error: [CBL-76] numeric item N (PIC 9(3)) cannot have the alphanumeric VALUE "A,B"; hint: use VALUE 42, or declare N PIC X(3)`. Still legal: numeric literals, `ZERO`/`ZEROS`/`ZEROES`, any `VALUE` on a `PIC X` item, and a `PIC 9 REDEFINES` alias without its own `VALUE` over `PIC X` storage (it stays byte-backed and keeps base behavior). Midnight targets are unaffected. Runs before lowering, right after the CBL-61 clash check.

**DON'T** — `STRING N DELIMITED BY SIZE INTO OUT.` with `01 N PIC 9(3) VALUE "A,B".`: it is refused with CBL-76 at the `VALUE "A,B"` literal instead of compiling a numeric item whose initial binding holds bytes; declare `01 N PIC 9(3) VALUE 42.` or `01 N PIC X(3) VALUE "A,B".`.

**DON'T** — `IF MATCHED` with `01 N PIC 9 VALUE 1.` and `88 MATCHED VALUE "a".`: it is refused with CBL-76 at the 88's `VALUE "a"` literal instead of compiling a condition that faults `Expected bytestring constant`; use `88 MATCHED VALUE 1.` or declare `N PIC X`.

Runtime semantics (same user decision, lane 31): STRING transfers sources in order at the POINTER position (1 when absent), each `DELIMITED BY d` source contributing the bytes before the first `d` (all of them when `d` is absent; `DELIMITED BY SIZE` the whole source); a source without its own delimiter takes the next source's, a trailing group with none is SIZE; untouched target bytes keep their old values; a gap before the start counts as spaces. UNSTRING scans from the POINTER position (1 when absent), each receiver taking the bytes up to the earliest match of any listed delimiter (first-listed wins ties; adjacent delimiters give an empty field), continuing past the matched delimiter or, with no match, taking the rest and ending; receivers past the end are unchanged; leftover data after the last receiver continues normally. TALLYING IN adds the number of receivers acted upon; the pointer ends at start + bytes examined (STRING: start + bytes transferred). A bad starting pointer (`p < 1`, past the target end / the source value's runtime byte length — `MOVE` stores values verbatim, so the declared width can differ in either direction) or a target overrun rejects the transaction with the script error term (`Transaction rejected: STRING overflow` / `Transaction rejected: UNSTRING pointer out of range`); nothing truncates silently. Byte results are verbatim byte strings in the `MOVE` assignment representation (no padding or truncation to `n`), so later comparisons and `MOVE`s behave as they do for a `MOVE`. Regression: test/reg_CBL63_string_unstring.ml (47 tests: 13 STRING values, 14 UNSTRING values, 7 rejections, 10 exact located refusals, 2 CBL-57 probes, 1 O3 cost pin — value-level through Compile.compile_from_cps at O1 and O3 with the fixed pluc; 23 of the 28 runnable value/reject tests fail on the old lowering, 5 pass coincidentally, and the base compiler accepts the CBL-64 probe silently; of the 12 round-2 tests, 10 fail at the round-1 HEAD and the 2 integer-VALUE accept tests already pass there). Re-pins: the string_unstring single-UPLC and single+pretty sourcemap goldens (verdict ACCEPT unchanged; round-2 re-pin for the runtime-length check, chunked gaps, and loop-parameter finder: test-16 context cpu 7661173 to 9293143, mem 37339 to 44675; the 64-byte scan probe at O3 drops cpu 81015248 to 73504658 as lengthOfByteString goes 196 to 3 per statement). Corpus gate: the survey over every tracked source of all five languages at O1 and O3 reports differences only on the two STRING/UNSTRING programs. Midnight keeps its own STRING/UNSTRING lowering (untouched — new DEBT entry).

**CBL-66 — A non-Bool condition is a compile error on the Cardano target (user decision 2026-10-27).** Every condition position where a non-Bool term can reach a condition — IF, PERFORM UNTIL, EVALUATE WHEN (including EVALUATE TRUE), NOT/AND/OR operands, `= TRUE` / `= FALSE` with a non-Bool operand — refuses a term that is not a condition (a comparison, a condition name, a Bool FUNCTION): `prog.cabol:15:15: error: [CBL-66] IF condition must be a condition (comparison, condition name, Bool function); got an integer expression` with `hint: write IF FUNCTION LENGTH-BYTESTRING("a") > 0`. Each diagnostic is located at the offending operand's span and names its position (IF, PERFORM UNTIL, EVALUATE WHEN, or condition operand). `IF FUNCTION LENGTH-BYTESTRING("a")` used to compile and always reject at run time ("Type mismatch: Expected bool constant"). Near-misses that still compile: comparisons, condition names, and Bool FUNCTIONs such as EQUALS-BYTES. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before.

**DON'T** — `IF FUNCTION LENGTH-BYTESTRING("a")` under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-66 naming the operand instead of compiling a condition that rejects every transaction.

**CBL-67 — Comparing alphanumeric with numeric is a compile error on the Cardano target (user decision 2026-10-27).** All comparison operators and every comparison position (IF, PERFORM UNTIL, EVALUATE subject/object pairs, conditions nested in NOT/AND/OR): `prog.cabol:15:15: error: [CBL-67] cannot compare numeric WS-N (PIC 9) with alphanumeric literal "5"` with `hint: compare with 5, or use a PIC X item`. A condition name is an implicit comparison of its parent with its VALUE at every condition position (user decision D2): `IF MATCHED` with `01 N PIC X` and `88 MATCHED VALUE 1` is refused with `prog.cabol:16:16: error: [CBL-67] cannot compare alphanumeric N (PIC X) with numeric condition value 1 (88 MATCHED)` with `hint: use 88 MATCHED VALUE "1", or a PIC 9 parent`. Each diagnostic is located at the comparison's offending operand span (at the condition-name reference for the implicit form). `IF "a" = 1` and `IF WS-N = "a"` (WS-N PIC 9) used to compile and reject at run time ("Expected bytestring constant"). Comparisons of two numerics and of two alphanumerics still compile. A proven Data operand (a MAP-OF DATA iteration binder, a non-UTXO-REFERENCE SELECT-bound name, while the lowering reads the original binding — a write to the name (spelled any case), shadowing by another binder, or a binder-form bind of the name anywhere in the program (round 11, Z1: SEARCH VARYING, an EVALUATE MATCHING arm bind, a nested PERFORM VARYING ... IN install, a PERFORM VARYING counter, including inside performed paragraphs) ends the fact. A binder name bound by exactly one binder occurrence and never written keeps its MAP-OF kind; a SELECT name never written and never binder-bound keeps its Data/Utxo kind) compared with a numeric or alphanumeric literal or item is refused the same way (`cannot compare Data item SLX with numeric literal 1`); a SELECT name assigned TO UTXO-REFERENCE instead proves Utxo at comparison positions (a re-bound or written UTXO-REFERENCE name stays Unknown); Data compared with Data still compiles, using the Data equality builtin, while Data ordering is refused (Data has no ordering builtin). A scalar WS USAGE DATA item holds its native empty-bytestring initial value: unwritten it compares as alphanumeric, written it takes the kind of its writes (all-Bytes writes stay Bytes; mixed-kind or unproven writes stay Unknown and lenient — the accepted gap, lode/DEBT.md DEBT-CBL67-UNKNOWN-MIXED-USAGE-DATA). The comparison lowering picks the builtin from the same proven kinds, so a proven kind never reaches the wrong builtin. This also makes true, for CABOL comparisons, the optimizer's documented precondition that builtin arguments are well typed (lode/DEBT.md DEBT-UPLC-TOTALITY-WELL-TYPED-ASSUMPTION). Unproven kinds stay assumed well-typed: mixed-kind/unproven-write USAGE DATA items, LINKAGE USAGE DATA items, LINKAGE items without a proven PIC rule, SCRIPT-PARAMETERS reads, unproven FUNCTION results, binder/SELECT names written or re-bound anywhere in the program, spelling compared case-insensitively like SELECT resolution (round 11, Z1; the void is flow-insensitive), WS group items compared as a whole (round 11: groups bind no scalar), binder names read inside a performed paragraph (round 11: the pasted paragraph captures the loop binding while the classifier sees no binder), a WS item used as a SEARCH VARYING index, read after END-SEARCH (round 12: the index bind ends the PIC fact — Unknown at every read — while the comparison lowering keeps the historical picture dispatch, so the dead read faults at O0 and is erased at O1/O3/default), binder/SELECT reads at FUNCTION-argument and arithmetic positions (proven only at comparison positions), REDEFINES aliases whose picture crosses the base's proven kind, undeclared names (refused at every level; unlike a binder name read in a performed paragraph, which compiles), unproven table reads and elements. Extended (user decision 2026-10-27): Bool and UTXO references are definite kinds of their own, compared at every comparison position (IF, PERFORM UNTIL, EVALUATE subject/object pairs, NOT/AND/OR). A Bool compared with a number refuses: `IF FUNCTION EQUALS-BYTES("a", "a") = 1` gives `error: [CBL-67] cannot compare Bool FUNCTION EQUALS-BYTES("a", "a") with numeric 1` with `hint: write IF FUNCTION EQUALS-BYTES("a", "a")`, and `IF WS-N > TRUE` (WS-N PIC 9(4)) gives `error: [CBL-67] cannot compare numeric WS-N (PIC 9(4)) with Bool TRUE`. A UTXO reference compared with a non-UTXO value refuses: `IF CURRENT-SPENDING-UTXO = 1` gives `error: [CBL-67] cannot compare a UTXO reference CURRENT-SPENDING-UTXO with numeric 1` (alphanumeric sides refuse the same way). Sides denoting run-time Data (LINKAGE USAGE DATA items, table elements) stay lenient, exactly like KUnknown; Bool FUNCTIONs compared with TRUE/FALSE as today, condition names, UTXO = UTXO and numeric = numeric still compile. Regression: test/reg_CBL67_binder_select_data.ml, test/reg_CBL67_bool_utxo_compare.ml. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply: the Midnight route behaves exactly as before.

**DON'T** — `IF "a" = 1` under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-67 instead of compiling an equality the evaluator faults on.

**CBL-68 — A MOVE literal whose length differs from the PIC X width is a compile error on the Cardano target (user decision 2026-10-27).** Mirrors the VALUE-width rule's exemptions (an empty literal and VALUE SPACES pass; hex literals count decoded bytes), applied to MOVE statements with a literal source onto alphanumeric (PIC X/A) destinations: `prog.cabol:12:17: error: [CBL-68] literal is 2 bytes but WS-NAME is PIC X(5); use a 5-byte literal or PIC X(2)`. A numeric destination with an alphanumeric literal is already refused by the semantic check (TYPE003), so CBL-68 does not cover it. Each diagnostic is located at the MOVE literal's span. MOVE of a variable is unchanged. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply: the Midnight route behaves exactly as before.

**DON'T** — `MOVE "ab" TO WS-NAME.` with `01 WS-NAME PIC X(5)` under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-68 naming the literal instead of storing 2 bytes regardless of the PIC width.

Lane-37 runtime semantics (same user decision, lane 37, 2026-10-27): a `STRING` source that holds an integer contributes its COBOL digits — with `01 WS-N PIC 9(3) VALUE 42.`, `STRING "N=" DELIMITED BY SIZE WS-N DELIMITED BY SIZE INTO WS-OUT` stores `"N=042"`: a `PIC 9(n)` source contributes its `n` decimal digits, zero-padded on the left; a wider value keeps its low-order `n` digits (as a `MOVE` to `PIC 9(n)` would); an unsigned `PIC 9` drops the sign; an integer literal source contributes its static digits. The formatter is one shared program-level helper (a small quotient/remainder/cons loop), emitted only when a program uses a numeric source. A `PIC X` `OCCURS` element used as a source or delimiter behaves like any alphanumeric item (it arrives as Plutus Data and is unwrapped). `LENGTH OF` a `PIC X` scalar is its run-time byte length (`lengthOfByteString` of the value it holds now, so a verbatim `MOVE` is tracked); `LENGTH OF` a `PIC 9(n)` scalar is `n`, the digit width (COBOL DISPLAY size, the bytes its digits take in `STRING`), a compile-time constant — signed `PIC S9(n)` is `n` as well (the sign does not change the digit width); `LENGTH OF` a list/table still counts its elements, while `LENGTH OF` a group item is refused (CBL-71). Regression: test/reg_CBL37_string_digits_length.ml (10 digit values incl. OCCURS elements, 6 exact located CBL-69/70 refusals, 3 LENGTH OF values, the no-formatter pin and the one-helper pin, plus round-3 Q1-Q4: 3 LENGTH OF PIC 9/S9 values, 3 exact located CBL-71/72/73 refusals, and the UNSTRING PIC X near-miss — value-level through Compile.compile_from_cps at O1 and default with the fixed pluc; every value test faults at the base and every refusal test compiles cleanly there).

**CBL-74 — A FUNCTION argument with a definite PIC kind that the builtin's typed parameter rejects is a compile error on the Cardano target (user decision 2026-10-27).** Every FUNCTION with typed (bytestring, integer, Boolean) parameters checks each argument position, both directions: `MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.` with `01 WS-N PIC 9(4)` refuses `prog.cabol:15:17: error: [CBL-74] LENGTH-BYTESTRING expects a bytestring; WS-N is numeric (PIC 9(4))`, located at the offending call (argument operands carry no AST spans, so the call span is the most precise available — the same convention as the validator's TYPE007). Only DEFINITE mismatches refuse: LINKAGE/DATA items decoded at run time, table elements, undeclared names and Data/unknown-kind call results keep today's behavior, as do KData, KIntLit, G1/G2 and Miller positions. A named PIC X item where a bytestring is expected still compiles, as does a named PIC 9 item where an integer is expected. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply: the Midnight route behaves exactly as before. Regression: test/reg_CBL74_function_arg_kind.ml.

**DON'T** — `MOVE FUNCTION LENGTH-BYTESTRING(WS-N) TO WS-N.` with `01 WS-N PIC 9(4)` under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-74 naming the argument's kind instead of compiling a builtin the evaluator faults on ("Expected bytestring constant").

**CBL-75 — An arithmetic operand with a definite non-numeric kind is a compile error on the Cardano target (user decision 2026-10-27).** COMPUTE, ADD, SUBTRACT, MULTIPLY and DIVIDE (the `*`/`/` operators) and nested expressions check every direct operand at every optimization level: `COMPUTE WS-N = FUNCTION APPEND-BYTESTRING("a", "b") + 1.` refuses `prog.cabol:15:27: error: [CBL-75] arithmetic operand is a bytestring (FUNCTION APPEND-BYTESTRING result); COMPUTE needs numbers`, and `COMPUTE WS-N = TRUE + 1.` refuses `prog.cabol:15:27: error: [CBL-75] arithmetic operand is a Bool (TRUE); COMPUTE needs numbers`, each located at the operand's own span. Only DEFINITE mismatches refuse: numerics, LINKAGE/DATA items decoded at run time, table elements, unknown names and numeric FUNCTION results keep today's behavior. A numeric FUNCTION result in arithmetic (`FUNCTION LENGTH-BYTESTRING(WS-X) + 1`) still compiles and evaluates as before. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply: the Midnight route behaves exactly as before. Regression: test/reg_CBL75_arith_operand_kind.ml.

**DON'T** — `COMPUTE WS-N = TRUE + 1.` under `COMPILER-TARGET. CARDANO-UPLC-V3`: it is refused with CBL-75 naming the operand instead of compiling an addition the evaluator faults on ("Expected integer constant").

**CBL-77 — An ambiguous data name is a located compile error on the Cardano target (user decision 2026-10-30, "Refuse ambiguous names").** A bare (unqualified) reference to a data name with more than one DATA DIVISION declaration it could denote — at every read and write position (conditions, MOVE source/destination, arithmetic, FUNCTION arguments, STRING/UNSTRING, SET, SEARCH, PERFORM VARYING, CALL USING, GOBACK RETURNING, LENGTH OF, subscripts, 88 condition names declared under two parents, REDEFINES aliases sharing a name with another item, group-REDEFINES leaves, WS vs LINKAGE duplicates) — is refused at the reference, e.g. `prog.cabol:14:15: error: [CBL-77] N is ambiguous (N OF H, N OF G); qualify it`, with the candidates in declaration order, each written as the shortest OF-qualification that names exactly that candidate (`N OF H`; a top-level item renders bare). A qualified reference still matching more than one declaration (e.g. `N OF G` where G holds two N at different depths) is likewise refused and lists its candidates. A qualified reference matching exactly one declaration compiles, and everything on that reference — the value read, the comparison/arithmetic operator dispatch, the lane 29 CBL-62..65 checks, the lane 37 checks and classifier, the lane 36 CBL-66/67/68 checks — reads that same declaration (so `IF N OF G = 5` with an integer G.N compiles to `equalsInteger`). Not ambiguous (behavior unchanged): a name declared once; a reference the lowering binds to a non-DATA-DIVISION local that shadows WS names (loop/SEARCH/MAP binders, SELECT-bound names, SCRIPT-PARAMETERS, function value parameters) — scoping, not ambiguity; built-in names with exactly one WS homonym; FILLER; paragraph and section names. Names differing only by case are the same name (DATA DIVISION names are case-insensitive, DEF-B-10; 88 condition names match case-sensitively, as the lowering does). CBL-77 is a resolution error: it comes before every other check on the same reference (CBL-61, CBL-57, CBL-62.., lanes 36/37) — so a program that references a WORKING-STORAGE/LINKAGE clash reports CBL-77 at the reference, while a clash nothing references still reports CBL-61. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Declaration rule (user decision 2026-10-30, "Restrict WS duplicates"): a data name may be declared more than once in WORKING-STORAGE only in different 01 (or 77) records, and only for plain items — declaring it twice inside one 01 record, or duplicating a REDEFINES alias or group-REDEFINES leaf, is a CBL-77 compile error at the second declaration, before every reference check (e.g. `N is declared twice in record G (N OF A, N OF B); rename one`). LINKAGE duplicates are not restricted.

**DON'T** — `IF N = 5` with `01 H. 05 N PIC X(3) VALUE "ABC".` and `01 G. 05 N PIC S9(3) VALUE -5.`: it is refused with CBL-77 naming both declarations instead of compiling `equalsByteString (con integer -5)` (the value of G.N, the operator of H.N), which faults every transaction with `Type mismatch: Expected bytestring constant`.

**CBL-78 — A USAGE BYTE-STRING item with a numeric or boolean VALUE is a located compile error on the Cardano target (lane 45, 2026-11-03).** `USAGE BYTE-STRING` parses to usage Data with the `DtByteString` declared type; a numeric (`OpInteger`, incl. `ZERO`) or boolean (`TRUE`/`FALSE`) VALUE would otherwise bind a UPLC integer (the lane-37 VALUE-kind rule, kept for plain `USAGE DATA`/`USAGE BINARY` items), silently switching the byte item's kind. The declaration is refused at the `VALUE` literal, right after the CBL-76 check (disjoint shapes: CBL-76 is a numeric PIC with a non-numeric VALUE), e.g. `prog.cabol:9:46: error: [CBL-78] BYTE-STRING item N (PIC X(3)) cannot have the numeric VALUE 42; a byte string cannot hold a number`. Still legal: alphanumeric and hex literals, `LOW-VALUE`/`LOW-VALUES` (which bind bytes), any `VALUE` on a plain `USAGE DATA`/`USAGE BINARY` item, and any `VALUE` on a `PIC X` item without a `BYTE-STRING` usage. WORKING-STORAGE only (a LINKAGE `VALUE` never reaches a binding). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL45_ws_value_init.ml (`bs-int`, `bs-bool`).

**DON'T** — `GOBACK RETURNING WS-S.` with `01 WS-S PIC X(3) USAGE BYTE-STRING VALUE 42.`: it is refused with CBL-78 at the `VALUE 42` literal instead of binding `(con integer 42)`; use a hex literal (`VALUE x"00002A"`) or declare `WS-S PIC 9(3)`.

**CBL-79 — A USAGE BINARY/DATA numeric item that holds an integer is a located compile error wherever the language needs character data, on the Cardano target (lane 45, 2026-11-03).** A `USAGE BINARY` or `USAGE DATA` numeric (`PIC 9`) item is an integer: a numeric `VALUE` binds the COBOL integer (lane 45 D2), and an integer write (TALLYING, arithmetic, pointer) keeps that classification. Wherever the language needs character data from such an item — a `STRING` source, `LENGTH OF`, or an `INSPECT` byte operand (a character inspected target, a character search operand, a `REPLACING` replacement) — the use is refused with CBL-79 naming the item, its usage and its role. A `TALLYING` search item over a whole-table list target (an `OCCURS` table or LINKAGE list) stays legal: list counting compares Data values, so a numeric needle compiles, e.g. `prog.cabol:13:11: error: [CBL-79] STRING source N is a USAGE BINARY integer (PIC 9(3)); it holds an integer, not character data; use a DISPLAY item`, and `LENGTH OF N` reports `CABOL does not model binary storage width`. Numeric `DISPLAY` sources keep their COBOL-digits behaviour; delimiters still refuse CBL-70, `UNSTRING` sources CBL-72, signed sources CBL-69 (which keeps precedence for signed BINARY items), comparisons with bytes CBL-67 and `LENGTH-BYTES` CBL-74. The integer TALLYING counter stays allowed, and integer uses (arithmetic, `GOBACK RETURNING`) keep working. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL37_string_digits_parity.ml (lane-45 R1/R2/R3/R4/R5 rows).

**DON'T** — `STRING N DELIMITED BY SIZE INTO OUT` with `01 N PIC 9(3) USAGE BINARY VALUE 42.`: it is refused with CBL-79 instead of contributing `042`; declare `N PIC 9(3)` (DISPLAY) for digits, or `PIC X(3)` for bytes.

**CBL-80 — A numeric item whose integer VALUE does not fit its PIC is a located compile error on the Cardano target (lane 45, 2026-11-03).** Standard VALUE rules prohibit nonzero-digit truncation and require the value to fit the picture: a `VALUE` needing more digits than the picture holds, or a negative `VALUE` on an unsigned picture, cannot stand, e.g. `prog.cabol:9:40: error: [CBL-80] numeric item N (PIC 9(1)) cannot have the VALUE 42: 42 needs 2 digits but PIC 9(1) holds 1; use a wider PIC or a smaller VALUE`. Reported at the `VALUE` literal, right after the CBL-78 check (disjoint shapes: CBL-76 is a numeric PIC with a non-numeric VALUE, CBL-78 a BYTE-STRING item with a numeric/boolean VALUE, #151 a text VALUE width). Still legal: any fitting integer `VALUE` on any usage, `VALUE 0`, a negative `VALUE` on a signed (`S9`) picture whose digits fit, and a `REDEFINES` alias without its own `VALUE` (it reads the base's storage). WORKING-STORAGE only (a LINKAGE `VALUE` never reaches a binding). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL37_string_digits_parity.ml (lane-45 R5 rows).

**DON'T** — `GOBACK RETURNING N.` with `01 N PIC 9(1) USAGE BINARY VALUE 42.`: it is refused with CBL-80 at the `VALUE 42` literal instead of returning `(con integer 42)`; use `PIC 9(2)` or a smaller VALUE.

**CBL-81 — An unsubscripted LENGTH OF a LINKAGE item subordinate to an OCCURS table is a located compile error on the Cardano target (lane 62, 2026-11-10).** Such a read has no defined value on any compiler: the table holds a list, not one element, so `LENGTH OF INPUT-N` with `20 INPUT-N PIC 9(3)` under `15 G OCCURS 2 TIMES` is refused, e.g. `prog.cabol:26:24: error: [CBL-81] INPUT-N is an element of the table G (OCCURS 2 TIMES); use a subscript, e.g. INPUT-N(1)`. Reported at the `LENGTH OF` expression, on the pasted, the shared-PERFORM, and the recursive-PERFORM call/return path (every other bare element position already refuses with CBL-62; `LENGTH OF` was the one that escaped it — the shared path faulted on valid data, the pasted path died with the unlocated `[BE-CPS-WF] Free variable`). Still legal: `LENGTH OF` the table itself (`LENGTH OF G` counts the elements), `LENGTH OF` a WORKING-STORAGE leaf, a subscripted read (`INPUT-N(1)`), a no-`PIC` leaf, reads the language already resolves through `PERFORM VARYING` / `SEARCH` binders, and multiply-bound names (which keep base behaviour). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL58_perform_occurs_capture.ml (lane-62 r2 value cells at budget 0 and ambient, bare-read refusal cells at default and budget 0) and test/reg_CBL37_unknown_is_main.ml (`f2-len-occ`, `f2-len-occ-thr` RefuseBothMsg rows at both budgets).

**DON'T** — `COMPUTE L = LENGTH OF INPUT-N.` with `20 INPUT-N PIC 9(3)` under `15 G OCCURS 2 TIMES` in `LINKAGE`: it is refused with CBL-81 at the `LENGTH OF` expression instead of faulting at run time; read `INPUT-N(1)` with a subscript, or measure the table with `LENGTH OF G`.

**CBL-82 — A subscripted read of a `LINKAGE` leaf under one or more `OCCURS` groups lowers by indexing the table at each `OCCURS` level, then walking the intermediate groups to the leaf, on the Cardano target (lane 64, 2026-11-10).** `INPUT-N(1)` under `15 G OCCURS 2 TIMES > 20 H` reads element 1's `H` field; `INPUT-N(1, 2)` under `G OCCURS 2 TIMES > H OCCURS 3 TIMES` reads element 1's `H` element 2. The count includes a table sitting directly under `SCRIPT-INFO`: `INPUT-N(2, 1, 2)` under `10 G OCCURS 2 TIMES > 15 H OCCURS 2 TIMES > 20 J OCCURS 2 TIMES` reads element 2's `H` element 1's `J` element 2 (lane 64 r3, 2026-11-10; before, the base root was ignored, so the legal 3-subscript read was refused and the 2-subscript read it asked for compiled and faulted). A read needs exactly one subscript per `OCCURS` level above the leaf, e.g. `prog.cabol:27:24: error: [CBL-82] INPUT-N needs 2 subscripts (one per OCCURS level: G, H); got 1`. A descent crossing a `DYNAMIC` table at any level (an outermost or middle `DYNAMIC` group, including a DYNAMIC table above a static inner table, or a `DYNAMIC` table sitting directly under `SCRIPT-INFO`), a `TAG` group, a `MAP` group, a `REDEFINES` group, an `OPTIONAL` group, or a declared-type (`USAGE`-typed, e.g. `USAGE INTEGER`) item is a located compile error at the read instead of a runtime fault, e.g. `prog.cabol:27:24: error: [CBL-82] H cannot be read through TAG group H; subscripted reads through it are not supported` (the `DYNAMIC` / `MAP-OF` / `REDEFINES` / `OPTIONAL` / `typed-USAGE` twins name their own kind). A well-supplied qualified subscripted read through a nested descent (`INPUT-N OF H (2)` for one `OCCURS` level above the leaf, `INPUT-N OF H (2, 1)` for two) reads the value like the unqualified read of the selected declaration (lane 70, 2026-11-11); a wrong subscript count, or a blocked descent, is a located compile error the same way instead of faulting at run time. The qualifier selects the declaration (lane 64 r4, 2026-11-10): a qualified read whose declaration is a flat leaf (`INPUT-N OF REC2 (2)` where REC2's INPUT-N carries its own OCCURS and no OCCURS group sits above it, even when another same-named INPUT-N sits under a nested OCCURS group) keeps the flat read and its value instead of refusing. Each refused form had no working value on any compiler: on MAIN `13d1e16ea` all six probes compile and fault on valid data with `Type mismatch: unConstrData((List ...))` (the pre-lane-64 reader applied `unConstrData` to the table list itself), evaluated with `/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc` (`pluc version 0.2.0`); lane 64 r4 re-verified on MAIN `7a0dfcc8f` that the DYNAMIC-above-static read, the qualified nested reads, and the qualified DYNAMIC-above read all compile there and fault on valid data with `Type mismatch: unConstrData((List ...))` (or refuse to compile without any accept path, for the unresolvable qualifications), while the qualifier-selected flat reads give their values byte-identically on both compilers; the refusal fires on the pasted, the shared-PERFORM, and the recursive-PERFORM call/return path. Still legal: the exact subscript count through plain-group descents, flat (direct-child) reads with unchanged codegen, `WORKING-STORAGE` leaves, and `OCCURS`-free reads. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_WOB_occurs_index.ml (lane-64 value cells at default and budget 0 plus located CBL-82 refusal cells for the arity, all six descent kinds, the base-root 2-level and 3-level reads, the outer and base-root DYNAMIC refusals, and the qualified nested-read refusals; lane-64r4 compile-clean cells for the qualifier-selected flat reads in both declaration orders plus the renamed-leaf control, the DYNAMIC-above-static refusal cell, and the dynamic-leaf value cell; lane 70 real-pluc value cells for qualified flat, direct-child, nested, and double-nested reads at default, -O1, and budget 0, malformed-datum twin parity cells, and the repointed qualified-nested value cell).

**DON'T** — `COMPUTE L = INPUT-N(1).` with `25 INPUT-N PIC 9(3)` under `20 H USAGE DATA TAG 1.` under `15 G OCCURS 2 TIMES` in `LINKAGE`: it is refused with CBL-82 at the read instead of faulting at run time; only descents through plain groups with the exact subscript count lower (the `DYNAMIC` / `MAP` / `REDEFINES` / `OPTIONAL` / declared-type twins refuse the same way).

**CBL-83 — An undeclared SEARCH VARYING name on an INDEXED BY table is a located compile error on the Cardano target (lane 65, 2026-11-10).** COBOL rejects an undeclared identifier in `SEARCH ... VARYING` position; the historical position-literal binding hid the mistake, and the scan still starts from the table index's entry value, so the value differs from a compiler that scans from 1. The use is refused at the `VARYING` operand, e.g. `prog.cabol:26:24: error: [CBL-83] Q is not declared (no DATA DIVISION item, INDEXED BY index, or flow-local binder spells it); SEARCH VARYING needs a declared data item or index name.` The refusal fires only on tables declared with `OCCURS ... INDEXED BY` and only for names nothing declares. Still legal: a group or alphanumeric item (declared, but not an integer at entry — it keeps the legacy position-literal binding), a declared data item, an `INDEXED BY` index, a flow-local binder (loop counter or accumulator, outer `SEARCH` position, `MAP` binder), the table's own index or implicit `<table>_IDX` compatibility alias, a ScriptInfo identity name, and any `VARYING` name on a table without `INDEXED BY` that nothing declares and no in-scope binder spells in any letter case (which keeps the legacy binding byte-for-byte; lane 69 round 2: a `VARYING` name matching a declaration or binder only by letter case is a located CBL-84). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_search_indexed.ml (lane-65 r3 refusal cells at default and budget 0, pasted, shared, and recursive) and test/reg_CBL57_linkage_readonly.ml (B5 refusal cells naming the `VARYING` operand).

**DON'T** — `SEARCH G VARYING Q WHEN INPUT-N(Q) = 7 ... END-SEARCH.` with `15 G OCCURS 2 TIMES INDEXED BY GI` and no `Q` declared anywhere: it is refused with CBL-83 at the `VARYING` operand instead of silently binding the position literal; declare `01 Q PIC 9(3)` (or spell the intended index) to step it.

**CBL-84 — A reference spelled differently from its declaration only in letter case is a located compile error on the Cardano target (lane 69, 2026-11-11).** User-defined names are case-sensitive: the use is refused at the reference (reads and writes, `OF`/`IN` qualifiers on both sides, 88 condition names bare and qualified, `INDEXED BY` index uses in `SET`/`SEARCH VARYING`/subscripts, `PERFORM VARYING` counters declared or not, `SEARCH` tables, paragraph targets at the target name, `REDEFINES` targets at the alias declaration, `SCRIPT-PARAMETERS` items, `SELECT` binder names, flow-local binders — `EVALUATE MATCHING` / `WHEN CONSTR` binds, `MAP-OF` key/value, `SEARCH` stepped names — a `SEARCH VARYING` name over a table without `INDEXED BY` matching a declaration or binder, a case-variant binder use after its loop naming the binding, and `PROCEDURE DIVISION USING` names through their `LINKAGE` denotation (checked in validation: PURP004 owns the clause)), e.g. `prog.cabol:22:22: error: [CBL-84] ws-x is not declared; did you mean WS-X (declared at 9:11)? Names are case-sensitive.` Before, the write compiled into an invisible variable (the later exact-spelled read saw the initial value), the LINKAGE read matched silently, and mixed-case reads died unlocated (`BE-CPS-WF` free variable). Still legal: exact spellings (byte-identical UPLC), declarations differing only by case (still CBL-61/CBL-77), keywords in any case, names nothing declares or binds in any letter case (legacy diagnostics), and anything under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` (same gate as CBL-57). Location notes: a `SELECT` "declared at" is the `ENVIRONMENT DIVISION` holding the clause; an index "declared at" points at the `INDEXED BY` name; a `MAP-OF` key/value "declared at" points at the binder token; a `MATCHING` bind "declared at" is the `EVALUATE` statement. Regression: test/reg_CBL84_case_sensitive_names.ml (refusal cells with message and line:col per name class at default and budget 0, pasted, shared, and recursive, plus exact-spelling controls).

**DON'T** — `MOVE 5 TO ws-x.` with `01 WS-X PIC 9(3)`: it is refused with CBL-84 at the written operand instead of writing an invisible variable the later read never sees; spell the declared name exactly.
**CBL-85 — MOVE of a `USAGE DATA` value into a group is a located compile error on the Cardano target (lane 72 r2, 2026-11-11; lane 76, 2026-11-11).** User decision 2026-11-11: a `MOVE` of a `USAGE DATA` value (a scalar or table-element source, `LINKAGE` or `WORKING-STORAGE`, qualified or not) into a group item has no defined landing — before, the scalar form compiled as a silent no-op (the members kept their `VALUE` defaults) and the element form faulted at run time — so it is refused at the `MOVE` statement, e.g. `prog.cabol:24:12: error: [CBL-85] cannot MOVE a USAGE DATA value into the group GD; MOVE it into a USAGE DATA item or a PIC field.` The same refusal covers every other source that denotes a Data value (lane 76): a live `SELECT`-bound name (including `UTXO-REFERENCE` binds, which hold a `TxOutRef` Data term), a `MAP-OF ... TO DATA` iteration binder, an `EVALUATE MATCHING` arm bind holding raw Data, a `CALL ... RETURNING` name registered Data-bound, a `SCRIPT-PARAMETERS` name, and a `FUNCTION` result of Data type (`I-DATA`, `B-DATA`, `LIST-DATA`, `CONSTR-DATA`, `HEAD-LIST`, `TAIL-LIST`), and the preamble-bound `CURRENT-SPENDING-UTXO` under Spending (a `TxOutRef` Data term; `CURRENT-POLICY-ID` is a bytestring, not Data). The refusal fires on the pasted, the shared-`PERFORM`, and the recursive-`PERFORM` call/return path at the default and zero call budgets. For `USAGE DATA` sources, `MOVE` is defined as follows: into a `USAGE DATA` item the value copies raw; into a `PIC` item it converts by the destination `PIC` (the transaction faults when the Data is of another kind, with the destination-`PIC` head); into a group it is this refusal. A `USAGE DATA` leaf under a static `OCCURS` group reads raw Data like an own-`OCCURS` table leaf. Writing into a `USAGE DATA` table element takes the write's kind (lane 76): a bytes write is stored as bytes Data (`bData`), an integer as integer Data (`iData`), and an already-Data value is stored raw — a bytes write no longer faults `Expected integer`. Still legal: a `MOVE` of a group into a `USAGE DATA` item, a group-to-group `MOVE`, and every `MOVE` whose destination is a `USAGE DATA` item or a `PIC` field. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL85_move_data_to_group.ml (CBL-85 refusal cells with message and line:col per source form at default and budget 0, pasted and shared, lane-76 binder/FUNCTION/CALL refusals with non-group-destination accepts, DATA-element write-kind value cells with static and dynamic subscripts and malformed twins, plus the kept lane-72 Data-to-Data accepts, PIC conversions, malformed twins, and nested-leaf value cells).

**DON'T** — `MOVE DN(2) TO GD.` with `20 DN USAGE DATA OCCURS 3 TIMES` and `01 GD.` holding `05 GA PIC 9(5)` / `05 GB PIC X(3)`: it is refused with CBL-85 at the `MOVE` statement instead of faulting at run time (element) or silently keeping the member defaults (scalar); MOVE the value into a `USAGE DATA` item or a `PIC` field.

**CBL-86 — `ON SIZE ERROR` follows COBOL on the Cardano target (lane 86, 2026-11-13; user decision 2026-11-13).** Before, an arithmetic statement carrying the clause compiled only the `NOT ON SIZE ERROR` branch and silently dropped the `ON SIZE ERROR` body (DEBT-CABOL-ON-SIZE-ERROR-DROPPED, GAP-M5). Now `ADD`, `SUBTRACT` and `COMPUTE` with `ON SIZE ERROR` and/or `NOT ON SIZE ERROR` evaluate once and check the result against each receiving field's `PIC`: the integer digits must hold the result (truncation of excess fraction digits is not a size error) and an unsigned field receiving a negative result does not fit. A fitting result stores and runs the `NOT` body; an overflowing result leaves that field unchanged and runs the `ON` body. With several receiving fields each stores iff it fits and the `ON` body runs iff any one overflows. `DIVIDE` by zero (the `/` operator) with the clause is a size error (`STMT002` is skipped for a literal `/ 0` when either clause is present); without the clause it faults (dynamic divisor) or refuses (`STMT002`, literal divisor) exactly as before. The integer digits follow the full COBOL picture-editing rules: `9`, `Z` and `*` are digit positions, a floating insertion string (`$$$`, `---`, `+++`) counts its float characters minus one as digit positions (`,` and `B` inside a floating string ride inside it: `$$,$$9` holds four digits); elsewhere `B`, `0`, `/` and `,` are insertion characters, and the `.` editing character (or `V`) is the decimal point; a picture is signed with `S`, `-`/`+`, or `CR`/`DB`, otherwise unsigned (a negative result into an unsigned picture is a size error). A checked statement whose receiver has no derivable numeric bound (`USAGE DATA`, group, undeclared, non-numeric picture) is refused with a located `[CBL-86]` error naming the receiver and its declared shape — the `ON SIZE ERROR` body is never silently dropped (a zero divisor with no `PIC`-bounded receiver keeps the guards-only plan and still runs the `ON` body). CABOL has no `MULTIPLY`/`DIVIDE` statements and no `GIVING`. `ROUNDED` is implemented (user decision 2026-11-24, ADDENDUM 14(1)): per-receiver `ROUNDED` on `COMPUTE`/`ADD`/`SUBTRACT` rounds half away from zero at the receiver's last digit position (`V`/`.` fraction positions, numeric-edited and trailing-`P` receivers included) from the exact intermediate, rounded once at the store; with `ON SIZE ERROR` the size check uses the `ROUNDED` value (a `NOT`-only overflow stores the rounded value truncated to the receiver width); `ROUNDED` is a reserved word (a field named `ROUNDED`, or the phrase without a receiver, is a located `[CBL-86]` refusal). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the phrase is refused with a located `TARGET019` diagnostic (the Midnight lowering would otherwise keep the historical truncation). All 810 tracked CABOL sources compile to byte-identical UPLC at default and `-O1` against the parent commit except the units the lane report lists as moved (each value-checked against its COBOL oracle or corpus original); the changed behaviour is proven by the probe matrix and the regression suite. The rule fires on the pasted, the shared-`PERFORM`, and the recursive-`PERFORM` call/return path at the default and zero call budgets and inside every inline loop form (`VARYING`, `UNTIL`, `n TIMES`, `WITH TEST AFTER`); handler-body writes inside loops are loop-carried values like any other write (review r2 F3), except a `WITH TEST AFTER VARYING` body that writes its own counter through an `ON`/`NOT ON SIZE ERROR` arm, which is a located `[CBL-86]` refusal (lane 86 r33; the arm exit pack cannot thread the counter reads — open lane-86 r8 B1 arm-counter class); a `SEARCH` in an `ON SIZE ERROR` handler inside a loop threads its stepped index out of the loop (review r22 B3). Review r22 B4/B5 closed lane 86 r28 on the probed shapes (performed-paragraph writes thread through loop-exit joins; unthreadable shared bodies are a located `[CBL-86] unsupported shape` refusal); the remaining boundaries are the over-budget shared paragraph holding a loop inside an `IF`/`EVALUATE` arm lowering to `(con unit ())`, and the `TEST AFTER` arm-counter refusal above. A NOT-only overflow of a negative result into an unsigned picture stores the low-order digits of its absolute value per the `MOVE` rules (review r5 B2). A with-clause division nested inside inline loops lowers whenever every arm representation stays native and is refused with a located `[CBL-86]` diagnostic only when its arms disagree on a name that held `Data` (or a bytestring) just before the loop (review r5 B1; division by zero faults on the base compiler there). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the checked-statement rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before, except `ROUNDED` phrases, which are refused with a located `TARGET019` diagnostic. Regression: test/reg_CBL86_on_size_error.ml (136 tests with real pluc at O3/O1/O0, default and zero call budgets, incl. fit/no-fit/boundary, sign-edited and floating-insertion receivers, negative-divisor signs, edited-scale rounding, no-`9` edited receivers, unresolvable-bound `[CBL-86]` refusals, `SEARCH`-in-`ON`-handler loop threading, signed/unsigned, div-zero, multi-receiver, nested, loop, performed and over-budget shared paragraphs, nested divisor takes with constant/literal/zero/runtime divisors, plus malformed twins and located-refusal cells; cell rounded-word-is-phrase pins the new `ROUNDED` phrase) and test/reg_CBL86_rounded.ml (58 cells with real pluc at O3/O1/O0 plus default and zero call budgets: halves above/below/at halfway both signs, integer/`V`/`.`/edited/trailing-`P`/leading-`P` receivers, mixed rounded/unrounded receivers, `ON`/`NOT`-only size boundaries, `IF`/loop/paragraph/recursive-`PERFORM` contexts, Budget error/memory twins, plus located-refusal twins). Recursive PERFORM (lane 86 r23): paragraphs in a cycle lower through shared call/return with WORKING-STORAGE threaded as state (depth bounded by the on-chain budget); regression test/reg_CBL86_recursive_perform.ml (30 cells: user example, self/mutual/THRU/loop-driver/counter/accumulator/depth-ladder/dead-cycle/no-base-case/ON SIZE ERROR/SEARCH/GOBACK-refusal/fall-through classes with real pluc at O3/O1/O0 plus budget 0). ADDENDUM 17(1) (user decision 2026-11-25, lane 86 r29): `V` and `.`-edited fields use COBOL decimal alignment in every arithmetic statement (`ADD`, `SUBTRACT`, `COMPUTE`), scalar `MOVE`, numeric comparisons, and `VALUE` clauses — literals and operand reads align on the decimal point at their own scale (integers 0, `9V99` 2, `99PP` implied zeros, decimal literals their written scale), the exact value truncates toward zero at the receiver scale (`ROUNDED` rounds half away from zero), unsigned receivers take the absolute value per `MOVE` rules, and `ON SIZE ERROR` decides on the aligned value; statements without the clause align identically and only skip the overflow branch. Pure-integer straight-line statements without division keep the lowering byte-for-byte across lane 86 r33 (loop lowerings changed shape at B4 and again at r33 — `VARYING` `FROM`/`BY` hoisting, `TEST AFTER` order — with integer loops byte-identical across r33), and `USAGE DATA` is unaffected. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` a `V`/`.`-scaled receiver or a decimal literal/scale-carrying operand is refused with a located `TARGET020` diagnostic (decimals have no `Uint<64>` landing; the Midnight totality arms mirror the integer behavior and are unreachable past that refusal). Lane 86 r33 closes the GAPS r29 gap: `MOVE` into a subscripted array element aligns to the element picture (`MOVE 949` into `9PP` stores `900`); `DATA`, alphanumeric and group destinations keep the historical store. Regression: test/reg_CBL86_decimal_align.ml (value cells across verbs x scales x signs x `ROUNDED`/`ON SIZE ERROR`, plus `TARGET020` refusal twins, with real pluc at default and `-O1`) and the 237-probe oracle matrix (474/474 at default and `-O1`). Lane 86 r33 completes ADDENDUM 17(1): decimal alignment reaches every remaining site — 88-level conditions and `SET ... TO TRUE` scale `VALUE`s by the parent slots; `PERFORM VARYING` `FROM`/`BY` convert into counter scale (binds hoisted, integer loops byte-identical); `PERFORM n TIMES` counts convert; subscripts convert `V`-scaled values to integer (`OpDecimal` literal subscripts are a located refusal); `MOVE` into an array element aligns; `*-INTEGER` builtins truncate `V` operands and `CALL ... RETURNING` into `V`-scaled stores at receiver scale. `WITH TEST AFTER` uses the ISO body-step-test order (step the counter, then test the stepped value, so an initially-false condition runs the same bodies as `TEST BEFORE`; an entry-true `UNTIL` diverges). ADDENDUM 18 (user decision 2026-11-26): every arithmetic statement evaluates the whole expression with an exact intermediate and truncates (or rounds with `ROUNDED`) once at the store (`COMPUTE N = 2 / 3 + 2 / 3` into `PIC 9` gives 1; `COMPUTE N = 7 / 2 * 2` gives 7); addition-only integer statements keep the classic lowering byte-for-byte. Regression: the r33 suite re-pins (TEST AFTER cells 34/12/diverges/44/32/4 with `TEST BEFORE` twins agreeing at HEAD, array-`MOVE` 900, mixed-truncation 77) and the lane-86 r33 probe/oracle evidence.

**DON'T** — `ADD 1 TO N ON SIZE ERROR MOVE 0 TO N END-ADD.` as an overflow guard that keeps the old value silently: the guard now works — on overflow `N` keeps its old value and the `ON` body runs — so write the recovery in the `ON` body instead of repeating the store there.

**CBL-87 — An artifact that accepts every transaction warns once with a located `CBL-W87` on the Cardano target (lane 86, 2026-11-25; user decision 2026-11-23, ADDENDUM 13(6)).** A script that accepts every transaction (the USAGE R1 form: no `SCRIPT-PURPOSE`, no `LINKAGE`, no `USING`, `PROCEDURE DIVISION` with `ACCEPT`; per the controller ruling under ADDENDUM 15, any purpose-agnostic script whose artifact accepts every well-formed transaction) compiles unchanged — byte-identical artifact, exit 0 — with ONE located warning on stderr on every compiling path (`compile` at every `-O` level, `blueprint`, `run`, `batch`), e.g. `prog.cabol:12:8: warning: [CBL-W87] this script accepts every transaction (no purpose declared)`, located at the `PROCEDURE DIVISION` header. The verdict is artifact semantics, never source text (`src/r1_warning.ml`, like CardaLog lane 94 r23 `CLOG-W3105`): strip the outer lambda spine of the real backend artifact, require that no spine binder occurs free in the body, and evaluate the program applied to unit arguments with the in-tree reference evaluator — `true` exactly for accept-everything. A program that rejects every transaction (`(lam ctx (error))`, e.g. the `tiny.cabol` `REJECT` skeleton) and a purposeful script (declared `SPENDING` with `ACCEPT`, whose preamble still rejects) both classify false and stay silent, as does `SCRIPT-PURPOSE. ANY.` with `ACCEPT` (its envelope checks reject malformed contexts, so the artifact is not accept-everything). Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL87_r1_warning.ml (8 cells: warning text+span at default and every `-O` level incl. attached `-O1` with byte-identical artifacts, reject-all/purposeful/ANY silence, blueprint/run/batch paths).
**CBL-88 — A comparison of a fixed-width ledger slot against compile-time-known bytes of another width is a located compile error on the Cardano target (user decision 2026-11-23: ADDENDUM 12(8) txid rule and ADDENDUM 12(1) fixed-width ledger fields).** A fixed-width slot against compile-time-known bytes of another width can never match, so the lowering refuses it, e.g. `prog.cabol:15:15: error: [CBL-88] cannot compare TXID (32-byte transaction id) with the "abcde" literal (5 bytes): TXID (32-byte transaction id) is 32 bytes, so this check can never match` (with the txid hint naming the 64-hex-character / `x"..."` / txid-typed-constant-or-parameter / ledger-read alternatives; the 28-byte hash hint names the 56-hex-character alternatives). Covered slots: `TX-ID` linkage leaves (32 bytes), `SIGNATORIES` leaves (28 bytes), `SELECT` hash/asset slots versus `SELECT` counterparts, and every hash/policy/name operand position (`ASSERT ... AT SCRIPT-HASH`, `VALIDATE SIGNATURES`, `COUNT`/`SUM` helpers, reference-input filters, continuing-asset clauses, asset builtins). Still legal: valid widths, txid-typed constants/parameters, and unknown-width ledger values (which lower exactly as before). Located at the known-width side. Precedence: CBL-88 records during lowering and the final phase raises the smallest source-order refusal; lane 38's CBL-67 kind gate fires first wherever a kind mismatch coincides, and whole-`TxOutRef` slots stay kind-gated. Only `Equal`/`NotEqual` are gated; ordering stays lexicographic. Under `COMPILER-TARGET. MIDNIGHT-ZKIR-V1` the rule does not apply (same gate as CBL-57): the Midnight route behaves exactly as before. Regression: test/reg_CBL88_txid_width.ml (37 cases incl. CLI twins at default and `-O1`; positive twin evaluates under pluc).
## Lane 95 addendum (2026-11-14): datum-less spends for datum-ignoring programs

User decision 2026-11-13 ("ignorers accept, readers reject"),
implemented in `src/cps/transform.ml` (`generate_v3_preamble`'s Spending
arm plus its helpers, commit `3678856c9`), pinned by
`test/test_v3_preamble.ml` ("spending datum Nothing: ignorers accept,
readers reject") and pluc cells at default, `-O1`, and `-O0`.

The F2 table above (row 3: "the S-02A preamble requires Just — Nothing
fails the script before the body") now holds only for programs that
read the datum. An untagged SPENDING program that never reads its
datum accepts a ledger-valid spend whose V3 ScriptInfo datum is
Nothing (`Constr 1 []`, CIP-69); a program that reads a datum field
still requires Just, fail-closed with the named
`S-02A: Spending datum is not Just` check. "Reads the datum" means the
lowered body references the datum variable (any datum LINKAGE
item/child or FUNCTION read, on any path including PERFORMed
paragraphs) or probes the datum root's presence; a FILLER-only datum
group is not a read. Malformed Maybe shapes (wrong Data kind, a tag
other than Just/Nothing, wrong field count) still reject with the
named `S-02A` checks at every level. The tagged M4 walker path is
unchanged (OPTIONAL children already accept Nothing; non-optional
children pin their declared shape). This matches the recorded family
behavior (PasCard, AdaBasic, Karda, CardaLog accept datum-less spends
for datum-ignoring programs) and `lode/GAPS.md` ox-alpha R-1/R-2
(2026-08-23).

**LD-C1 — A `*` comment line inside an unfinished statement is a located error (user decision 2026-11-13, lane 92).** A `*` in the first non-whitespace column of its line starts a comment — unless the previous significant token ends a value (an identifier, an integer or string literal, `)`, `TRUE`/`FALSE`, `ZERO`/`ZEROS`/`ZEROES`, `SPACES`, or a level number) and the line is exactly an optional `-`, an integer literal, and the sentence period (`* 7.`, `* -7.`): such a line is indistinguishable from a `*`-multiplication continuation, so it is refused at lex time with `error: [PARSE-044] '*' starts a comment inside an unfinished statement; use *> for a comment or put the operand on the previous line`, located at the `*`. Anything else stays a comment (prose and numbered lists, identifier content such as `* datum.`, bare `*` lines, comments after a period or at file start), and `*>` anywhere stays a comment — the documented escape hatch. Well-formed programs are unchanged (no tracked source changes verdict or UPLC over the tracked sweep). Regression: test/reg_LDC1_star_comment.ml.

**LD-C4 — One canonical spelling per builtin FUNCTION and CALL name; alias spellings are refused with a located error naming the canonical spelling (user decision 2026-11-13, lane 92).** The canonical FUNCTION spellings are the documented names (`SHA-256`, `APPEND-BYTESTRING`, `SLICE-BYTES`, `LENGTH-BYTESTRING`, `EQUALS-BYTES`, `LT-BYTES`, `LESS-THAN-EQUALS-BYTESTRING`, `LE-INTEGER`, `LESS-THAN-INTEGER`, `EQ-DATA`, `EQ-INTEGER`, `INTEGER-TO-BYTESTRING`, `BYTESTRING-TO-INTEGER`, `CONS-BYTES`, `INDEX-BYTES`, `SERIALISE-DATA`, the `AND`/`OR`/`XOR`/`COMPLEMENT`/`SHIFT`/`ROTATE`/`TEST-BIT`/`WRITE-BIT-BYTESTRING` family, `BYTESTRING-AND`/`BYTESTRING-OR`/`BYTESTRING-XOR`, the `VALUE-OF-*`/`SUM-*`/`COUNT-*`/time/BLS families and the remaining single forms); static `CALL` names keep their existing lowercase spellings (`data-equals`, `blake2b_256`). Any other spelling that still names a known builtin (abbreviations such as `APPEND-BYTES`, `SHA2-256`, `VERIFY-ED25519`, `DATA-EQUALS`, case variants, `CALL "blake2b"`) is refused: `error: [TYPE009] FUNCTION APPEND-BYTES is not the canonical spelling; use FUNCTION APPEND-BYTESTRING`, located at the call. Builtin names are case-sensitive (the contract grants case-insensitivity only to data names). A spelling change never changes the compiled UPLC: rewritten tracked sources are byte-identical except CU-020 and CU-043, which are alpha-equivalent only at `-O1` (binder renaming only; same evaluated values). A dynamic `CALL` target with a statically-known `VALUE` that is never written is checked like a literal `CALL` (located TYPE009 naming e.g. `blake2b_256`); a genuinely runtime-valued target dispatches through retired-alias rows mapped to the canonical builtin, so no artifact faults. The Midnight intrinsics (`CALL "GET-LOCAL-WITNESS"`, `FUNCTION PERSISTENT-HASH`) are untouched. Regression: test/reg_LDC4_canonical_spellings.ml; the tracked sources were rewritten to canonical spellings with byte-identical UPLC (modulo the two alpha-only `-O1` exceptions).
