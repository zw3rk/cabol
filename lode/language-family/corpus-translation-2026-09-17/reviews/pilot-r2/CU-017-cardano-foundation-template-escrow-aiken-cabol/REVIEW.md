# REVIEW (round 2, final) — CU-017-cardano-foundation-template-escrow-aiken x cabol

**VERDICT: ACCEPT** — coverage row: **`accepted-pending-route`** (**a6_confirmed: true**; parse_clean_confirmed: false — the pre-lock route rejects at the LOCK-identical boundary line, which is A6 evidence, not a defect).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol`
- Revised artifact sha256: `de9202c31a5662035c4f951394cb1a0e0ada35d3dbbc1a5f977140da2edcf570` — **matches the ask's pin**; verified this session with `shasum -a 256` (checks run §2). Working tree is clean for this path (`git status --porcelain` shows only the pre-existing `migration-ledger.json` modification and `.zcode/`), so working-tree bytes = `1554b0791` blob.
- Round-1 bytes anchor: round-1 dossier `SHA256SUMS` pins the as-then-reviewed artifact at `ce655b9e84ca6dbde667d43fdfbc2b2a1aab0aa6c29a5db76bbfe8ea6efc7354`, and `git show be17e1b92:<artifact> | shasum -a 256` reproduces exactly that hash. `git log` shows only two commits ever touched the file (`be17e1b92` authoring, `2a316f449` revise round 1), so the diff I audited (`git diff 50f071f9d 1554b0791 -- <artifact>`) is precisely *round-1-reviewed bytes → revised bytes* (checks run §3).
- Corpus row: CC-0017 — "Cardano Foundation template — Escrow (Aiken)", canonical use case Escrow, script purpose **Spending**, Aiken. Re-verified against the corpus of record this session: `catalogue/tables/contract_catalogue.jsonl` row `"ID": "CC-0017"` and `manifest/contract-files.jsonl` row `CF-0003669` (checks run §12). No campaign ledger was read or written (forbidden by my ask).
- Source of record: `cardano-foundation/cardano-templates` @ `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, `escrow/onchain/aiken/validators/escrow.ak`, sha256 `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36` — **re-verified by my own `shasum -a 256`**; manifest row carries the same commit/path/sha256 and `size_bytes` 6786 = my `wc -c`; 169 lines, read IN FULL again this session.
- Campaign: corpus-idiomatic pilot **RE-REVIEW round 2** (plan L-5: revise round 1 of ≤2 consumed; this is the final round for this artifact). Base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — `git cat-file -t` → `commit`. Review HEAD this session: `1554b07912d4543483148e340ef2c6b3c948974e`.
- Reviewer lane: `re-reviewer cu-017 x cabol`. Author lane (artifact line 11): `pilot-cc-0017-cabol`; revise landed via the controller's revise commit `2a316f449`. Reviewer ≠ author (plan I-6, L-5).

## Reviewer identity and bias control

Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl`), fresh context, reasoning **xhigh**; date **2026-09-23**; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; pilot RE-REVIEW round 2 (final round — an artifact that still could not pass here would be REJECT + escalation, not a third revise).

The translator's self-report is not in the repo and was **not** requested or reconstructed. `SOURCE.md`, `LIMITATIONS.md` and `VERIFICATION.md` were audited as claims against the artifact, the source, the authorities, the parser/lexer/transform sources and the route; nothing was credited as proof. The round-1 dossier (`reviews/pilot-r1/CU-017-…-cabol/REVIEW.md`) is an input to this ask (its corrections define the revise packet), but **every technical fact below was re-established by my own reads and runs this session** — round-1 assertions were used only as the checklist of what to verify, never as evidence.

## Why ACCEPT, in one paragraph

All five round-1 corrections are applied: R1/R3/R4 byte-exactly as prescribed in the artifact (the `git diff` contains nothing else), R2/R5 as recorded text in `LIMITATIONS.md` (verbatim to the suggested wording, which the round-1 packet explicitly allowed adjusting). With the qualified scrutinees gone, **every form in the artifact is now authority-sanctioned**: the locked projection is byte-identical to LOCK:10-37 (non-blank), the entry paragraph is LOCK:47-55's dominated `IS NOT OMITTED` shape down to its reject literal, and every procedure-division construct is either implemented-and-attested on today's route (bare `EVALUATE MATCHING`, nullary arms, in-arm `ACCEPT`, bare `CONTAINS` + `OR`/`AND`, `VALIDATE SIGNATURE OF`, `PERFORM`-in-arm — the last now positively route-proven by my own synthetic parse, exit 0) or a locked-surface pending form (TAG/OPTIONAL/PAYMENT-KEY-HASH/POSIX-TIME-RANGE/OCCURS DYNAMIC/OMITTED — all zero-hit in `lexer.mll`, all LOCK/Phase-8-sanctioned). The one authority-designated open decision the artifact touches (TAG-less `OPTIONAL` on a sum payload) is now recorded and routed exactly as Phase 8's "Open decisions outside the locked fixtures" demands. Fidelity is unchanged (the diff touches form only; the full policy map was re-verified against the 169-line source), honesty and provenance re-audited clean, and the recorded parse failure reproduces byte-exactly. Rubric §5(a)+(b) are both satisfied ⇒ `ACCEPT` as `accepted-pending-route`.

## Part 1 — Round-1 corrections: verification (all 5 applied)

### R1 (class 2, blocking) — bare `EVALUATE MATCHING` scrutinees: **APPLIED exactly**

Round 1 prescribed four replacements. Revised artifact (line numbers current):

| Site | Round-1 prescription | Revised bytes | Status |
|---|---|---|---|
| old :122 | `EVALUATE MATCHING REDEEMER` | :118 `               EVALUATE MATCHING REDEEMER` (inside the R3 block) | ✓ |
| old :141-142 | one line `EVALUATE MATCHING ESCROW-DATUM` | :141 `           EVALUATE MATCHING ESCROW-DATUM` | ✓ |
| old :155-156 | same | :154 | ✓ |
| old :178-179 | same | :175 | ✓ |

Machine evidence: my scan lists every `EVALUATE MATCHING` site as (:108 comment, :118, :141, :154, :175) — all bare; `grep -rn "EVALUATE MATCHING.*OF [A-Z]" --include="*.cabol" examples/ test/` → **zero hits repo-wide** (the round-1 O-6 sibling CU-019 was also corrected by its own lane — out of my scope, noted only as grep output). Qualified `OF` chains remaining in code lines: only :156 `VALIDATE SIGNATURE OF IN-INITIATOR`, where `OF` is part of the verb form (`parser.mly:1857`), not a qualified reference. The optional "keep the qualified path in the adjacent comment" allowance was not used — fine, it was a *may*. Name-uniqueness precondition for bare resolution re-verified: `REDEEMER` declared once (:100), `ESCROW-DATUM` once (:109), `SIGNATORY` once (:90); only `FILLER` repeats (×14, by design).

### R2 (class 2, blocking-recording) — TAG-less `OPTIONAL` recorded as authority gap: **APPLIED**

`LIMITATIONS.md` cabol section, new bullet (line 34) — added by the revise commit (`git diff be17e1b92 2a316f449` shows the `+` hunk):

> "Maybe-of-sum spelling: ESCROW-DATUM is declared `USAGE DATA OPTIONAL` with no `TAG n` (artifact 106-109) because the payload is the two-constructor EscrowDatum sum (escrow.ak 19-27); a TAG would assert one constructor and reject the other arm. This is the 'general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape' that PHASE8-DESIGN-ACTIONS.html lists under 'Open decisions outside the locked fixtures' — the spelling is undefined at the base commit and needs a grammar-gate ruling, not a lane fix."

This is the round-1 suggested text verbatim. Every element audited as a claim and **confirmed accurate this session**: artifact lines 106-109 are the disclosure comment + `             03 ESCROW-DATUM   USAGE DATA OPTIONAL.` (no TAG, no payload children); `escrow.ak` 19-27 is the two-constructor `EscrowDatum` sum; my own tag-stripped extraction of `PHASE8-DESIGN-ACTIONS.html` (sha `454ed2ab…f9bf4` re-verified) yields at extracted line **1117** "Open decisions outside the locked fixtures" and **1120-1121** "Define CABOL's general nested OPTIONAL payload spelling beyond the one / locked VestingDatum shape." — the quoted section title and sentence exist exactly as cited. Uncertainty item **(3)** was extended as prescribed: "…applied to the opaque REDEEMER and to an OPTIONAL-wrapped subject **declared with no TAG n (two-constructor payload; see the Maybe-of-sum bullet above)**" (diff-verified). The declaration itself was kept as-is, per the prescription ("The declaration should stay as it is").

### R3 (class 3) — attested omission-guard polarity and bare subject: **APPLIED byte-exactly**

Revised :113-132 is character-for-character the round-1 prescribed replacement block: col-7 comment ("…The redeemer constructor is dispatched / inside the datum-present branch (LOCK:47-55 shape)."), `           IF ESCROW-DATUM IS NOT OMITTED`, the dispatch moved inside the dominated branch with bare `EVALUATE MATCHING REDEEMER`, the three `PERFORM`s, `WHEN OTHER → REJECT BECAUSE "ESCROW REDEEMER NOT RECOGNISED"`, `END-EVALUATE` (no period — sentence continues), `ACCEPT`, `ELSE`, `REJECT BECAUSE "SPENDING DATUM IS REQUIRED"`, `END-IF.`. Verified against LOCK:47-55 directly: same polarity (`IS NOT OMITTED`), same bare subject, same leads (IF at 11, body 15, ELSE/END-IF at 11), same in-branch terminal `ACCEPT`, and the ELSE literal is LOCK:54's verbatim. Policy unchanged: same three arms, same literals, same fall-through success. `OMITTED` remains a pending locked form (zero hits in `lexer.mll` — my grep), sanctioned by LOCK:47 and Phase 8 extracted **524-528** ("CABOL extends the familiar IBM OMITTED condition…", "Payload fields are available only on paths dominated by IS NOT OMITTED. FC01's ELSE branch rejects absence") — both lines re-extracted verbatim this session. `IS OMITTED` (the unattested polarity) no longer appears anywhere: my scan shows the only `OMITTED` site is :117.

### R4 (class 3, recommended) — bare `CONTAINS` subjects: **APPLIED byte-exactly** (preferred option taken)

- Revised :159-161 = the prescribed `IF SIGNATORY CONTAINS AC-INITIATOR OR SIGNATORY / CONTAINS AC-RECIPIENT / ACCEPT` (rest of the IF unchanged: `ELSE / REJECT BECAUSE / "CANCEL REQUIRES A PARTY SIGNATURE" / END-IF`).
- Revised :178-180 = the prescribed `IF SIGNATORY CONTAINS AC-INITIATOR AND SIGNATORY / CONTAINS AC-RECIPIENT / ACCEPT` (ELSE literal `"COMPLETE REQUIRES BOTH PARTY SIGNATURES"` unchanged).

Both match the round-1 replacement text exactly; the qualified subjects (`SIGNATORY OF TX-INFO OF SCRIPT-CONTEXT`) are gone. Implemented and attested: `condition_term: | id1 = IDENTIFIER CONTAINS op = operand` (`parser.mly:2078` — re-read this session), `CondAnd`/`CondOr` (`:2071`/`:2073`), bare-subject pattern attested by FC03:54 `IF TX-SIGNATORY CONTAINS SIGNATORY(WS-IDX)` (re-read). The line-split continuations (:159→:160, :178→:179) tokenize as one condition: `lexer.mll:118 | newline { update_loc lexbuf; token lexbuf }` — newline is whitespace (re-verified). Because the preferred fix was taken, the alternative "record the gap" branch is moot, and the round-1 O-1 route-risk (qualified CONTAINS, which CU-041 still carries) **no longer applies to this artifact**.

### R5 (class 3, recording) — two unattested combinations in the uncertainty list: **APPLIED verbatim**

`LIMITATIONS.md` cabol uncertainty list now ends with items **(8)** and **(9)**, diff-verified as additions in `2a316f449`, textually identical to the round-1 suggested addition. Both audited as claims:

- **(8)** cites `parser.mly:1641` ("arms take nonempty_list(statement)") and `:1568` ("statement includes perform_statement"). Re-read: `when_constr_arm:` begins at :1638 and its `stmts = nonempty_list(statement)` line **is :1641**; `| s = perform_statement { s }` **is :1568**. Citations exact. "Unattested in any shipped .cabol or inline fixture" — re-verified: the only `.cabol` repo-wide (excl. `_build`) whose `EVALUATE MATCHING … END-EVALUATE` block contains `PERFORM` is this artifact itself; the `.ml` fixture flags (`reg_M5_statement_recursion.ml` ×1, `test_midnight.ml` ×5) are all false positives on inspection — the midnight blocks contain `EXIT PERFORM` (a different statement, `parser.mly:1727`) inside arms, and the remaining hits are OCaml test-name prose / `__perform_active_1` lowering-output identifiers. Claim accurate. **New positive evidence this session:** I parsed a synthetic fixture combining `EVALUATE MATCHING` + in-arm `PERFORM <paragraph>` through the installed route → **exit 0** ("Successfully parsed … Contract: PERFORM-IN-ARM-TEST"), so the combination is not merely grammar-legal but route-accepted today; it contributes no route-failure risk (checks run §10).
- **(9)** records the inter-procedural narrowing question for the three `PERFORM`ed sub-paragraphs reading `ESCROW-DATUM` (:141-146, :154-168, :175-188 current lines). Accurate and honest: Phase 8 extracted 526-528 states the dominance law without specifying whether narrowing survives a `PERFORM` boundary, and no repo evidence settles it. Recording the risk with its contingency (inline + re-flow) is exactly what A2/A10 want.

Items (1)-(7) were retained unchanged; (1)(2)(5) remain resolved in the artifact's favour by the blaster-fixture attestations (re-run this session, exit 0 ×3 — checks run §9). Item **(7)** ("qualified-reference continuation lines (EVALUATE subject split after head identifier)") is now **vestigial** — after R1 no split/qualified EVALUATE subject exists in the artifact. Retaining a historical entry in an uncertainty list is not dishonesty; noted as advisory F-6.

## Part 2 — Six-class re-score on the revised artifact

### Class 1 — Fidelity: **PASS** (blocking; re-verified in full)

Source re-read IN FULL (169 lines, sha re-verified). The revise diff touches **form only** — no arm, bind, literal, operator or branch order changed — but I re-walked the whole policy map against the revised line numbers rather than inheriting round 1:

| Source (`escrow.ak`) | Revised artifact | Disposition |
|---|---|---|
| `EscrowDatum`: `Initiation{initiator, initiator_assets}` (:20) → Constr 0 (2 fields); `ActiveEscrow{initiator, initiator_assets, recipient, recipient_assets}` (:21-26) → Constr 1 (4 fields) | banner :33-39; `WHEN CONSTR 0 (IN-INITIATOR, IN-INITIATOR-ASSETS)` :142/:155; `WHEN CONSTR 1 (AC-INITIATOR, AC-INITIATOR-ASSETS, AC-RECIPIENT, AC-RECIPIENT-ASSETS)` :157-158/:176-177 | Expressed exactly, field order and arity preserved |
| `EscrowRedeemer`: `RecipientDeposit{recipient, recipient_assets}`/`CancelTrade`/`CompleteTrade` (:29-33) → Constr 0/1/2 | banner :40-42; arms :119 (2 binds), :121 `()`, :123 `()` | Expressed exactly incl. nullary arms |
| `spend(_datum: Option<EscrowDatum>, …)`; source re-reads the inline datum (:43-44, 53, 98, 141) | :117 `IS NOT OMITTED` requires the purpose-resolved datum; ELSE :131 rejects | Narrowing recorded (LIMITATIONS :28 — now literally consistent with the artifact's spelling) |
| RecipientDeposit: **no signature check** (:46-50 "Anyone can call this") | :141-146 contain no signer condition; banner :24-26 says so | Faithful (nothing invented) |
| RecipientDeposit: `expect Initiation` (:55-56) | :142 `WHEN CONSTR 0 → ACCEPT`; :144-145 `WHEN OTHER → "DEPOSIT REQUIRES INITIATION STATE"` | Expressed |
| RecipientDeposit: isolation/inline/output-datum/continuation equalities (:51-54, 57-75), `value_geq(merge)` (:80-85) | — | Recorded gaps (LIMITATIONS :24, :26, :27 — citations re-checked against source, all exact) |
| CancelTrade/Initiation: `address_pub_key` + `key_signed` (:101-104) | :155-156 `WHEN CONSTR 0 (…) VALIDATE SIGNATURE OF IN-INITIATOR` | Expressed as single-signer membership (CBL-17) |
| CancelTrade/ActiveEscrow: `one_of_keys_signed([initiator, recipient])` (:126-131) | :159-161 `CONTAINS AC-INITIATOR **OR** CONTAINS AC-RECIPIENT` | **Disjunction preserved** — not tightened |
| CancelTrade: repayments `get_all_value_to`+2×`value_geq` (:112-123); isolation (:96-97) | — | Recorded gaps (LIMITATIONS :24, :26) |
| CompleteTrade: `expect ActiveEscrow` (:142-147) | :176 `WHEN CONSTR 1 (…)`; :185-187 OTHER → "COMPLETE REQUIRES ACTIVE ESCROW STATE" | Expressed |
| CompleteTrade: `all_key_signed` — **both** (:156-161) | :178-180 `CONTAINS … **AND** CONTAINS …` | Conjunction preserved |
| CompleteTrade: crossed value checks (:148-153) | — | Recorded gap (LIMITATIONS :24; banner :172-174) |
| `address_pub_key`/`expect Some` on full `Address` (:102, 124-125, 154-155) | `PIC X(28)` bind targets; banner :53-56 | Recorded narrowing (LIMITATIONS :29) |
| `else(_) { fail }` (:166-168) | `02 SPENDING-INFO USAGE DATA TAG 1.` (:102) boundary + WHEN OTHER rejects | Expressed (LD-C3; LIMITATIONS :31) |
| Aiken `expect`/`fail` carry no messages | 7 `REJECT BECAUSE` literals, all distinct (machine-checked) | Recorded addition (LIMITATIONS :30; CBL-07) |

**No silent simplification** (every drop has a LIMITATIONS entry with accurate line cites — each cite re-checked this session), **no silent strengthening** (no added signer/deadline/amount; each arm is weaker-or-equal; the OR/AND polarities match `one_of_keys_signed`/`all_key_signed` exactly), **purpose never swapped** (A9: catalogue "Spending"; source `spend` + `else(_) { fail }`; artifact TAG 1 boundary + banner `* purpose: spending` :8; `grep -c SCRIPT-PURPOSE` → 0). Control flow terminates correctly: every path ends in `ACCEPT` (terminal — `transform.ml:2232-2233 AcceptStmt -> THalt (mk_value VUnit)`, re-read) or `REJECT BECAUSE` (CBL-07), including after the R3 restructure (sub-paragraph fall-through returns to the entry paragraph's post-`END-EVALUATE` `ACCEPT` :129, which mirrors LOCK:52).

### Class 2 — Surface legality: **PASS** (blocking; round-1 findings R1/R2 resolved)

Full form inventory of the revised artifact; authorities re-verified this session (LOCK sha `e04afa5e91…379e3c` matches the style-guide pin; Phase 8 sha `454ed2ab…f9bf4` matches; parser/lexer/ast/transform hashes identical to round-1's pins — no source drift):

| Form (revised line) | Status | Sanction |
|---|---|---|
| A1 banner (:1-12) + `CONTRACT-ID.`/`AUTHOR.`/`DATE-WRITTEN.` (:13-16) + descriptive banner (:17-56) | ✓ | CBL-03; campaign header convention (unchanged from round 1's ✓) |
| No `SCRIPT-PURPOSE.`; purpose via banner :8 + TAG 1 :102 | ✓ | CBL-04; Phase 8 extracted 516, 521 (re-extracted verbatim) |
| Four divisions in order + `END CONTRACT CU-017-ESCROW.` (:13, 58, 62, 111, 190) | ✓ | CBL-01; LOCK:1-6, 56 |
| Fixed columns; no tabs; only :6 exceeds 72 cols (87, comment-only) | ✓ (recorded) | CBL-02/CBL-23/LD-C1; my machine scan: zero lead/column anomalies; LIMITATIONS :32 records :6 with CU-041 precedent |
| `COMPILER-TARGET. CARDANO-UPLC-V3.` (:60) | ✓ | CBL-05; LOCK:5 |
| Locked tagged projection (:80-105) | ✓ pending-route | CBL-09; **byte-identical to LOCK:10-37 (non-blank)** — my `difflib` comparison: IDENTICAL |
| `03 ESCROW-DATUM USAGE DATA OPTIONAL.` no TAG (:106-109) | ✓ pending-route, **recorded + routed** | LOCK:40 sanctions the OPTIONAL clause in this exact slot; Phase 8 extracted 517-523 ("OPTIONAL … accepts exactly Nothing = Constr 1 [] or Just = Constr 0 [payload]…", "OPTIONAL is an independent CABOL data clause; it does not replace USAGE or TAG") makes `USAGE DATA OPTIONAL`-without-TAG compositionally coherent; the sum-payload variant is the authority's own open decision (extracted 1117, 1120-1121), recorded at LIMITATIONS :34 + uncertainty (3) per R2. In-file disclosure :106-108 is accurate |
| `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` + verb-noun paragraphs (:111-112, 134, 148, 170) | ✓ | CBL-06/CBL-20; LOCK:45-46 |
| `IF ESCROW-DATUM IS NOT OMITTED … ACCEPT ELSE REJECT … END-IF.` (:117-132) | ✓ pending-route | LOCK:47-55 verbatim shape (bare subject, dominated payload reads, in-branch ACCEPT, LOCK's own ELSE literal); Phase 8 extracted 524-528 |
| Bare `EVALUATE MATCHING REDEEMER` / `ESCROW-DATUM` ×4 (:118, 141, 154, 175) | ✓ **implemented** | `parser.mly:1625` sole MATCHING production (`scrutinee = IDENTIFIER`); `ast.ml:183` + `:29` (`identifier = string`); GRAMMAR §5:129; CBL-15/FC05:68; blaster fixtures exit 0 |
| `WHEN CONSTR 1 ()` / `WHEN CONSTR 2 ()` nullary arms (:121, 123) | ✓ implemented | `parser.mly:1638-1641` `separated_list` binds; blaster fixtures exit 0; midnight inline fixtures also contain `WHEN CONSTR 1 ()`/`WHEN CONSTR 0 ()` (my block scan) |
| `PERFORM <paragraph>` inside arms (:120, 122, 124) | ✓ implemented, unattested-in-shipped (recorded) | `parser.mly:1568`+:1641; CBL-16; **my synthetic route parse: exit 0** (checks run §10); uncertainty (8) |
| `ACCEPT` in-arm/in-branch (:129, 143, 161, 180); `END-EVALUATE.` sentence terminators (:146, 168, 188) | ✓ implemented | `parser.mly:1950`; `transform.ml:2232` terminal; blaster attestation; FC05:88-89 punctuation pattern |
| Bare `CONTAINS` + `OR`/`AND` (:159-160, 178-179) | ✓ implemented | `parser.mly:2078`, `:2071/:2073`; FC03:54; CBL-13 word forms; CBL-17 aggregate exception covers the 2-key disjunction/conjunction `VALIDATE SIGNATURE` cannot express |
| `VALIDATE SIGNATURE OF IN-INITIATOR` (:156) | ✓ implemented | `parser.mly:1857`; FC07:37 / FC05:75 in-arm form; see F-3 on the LOCK `USING` variant |
| WS-BIND groups with `PIC X(28)` and `USAGE DATA` targets (:66-76) | ✓ implemented | CBL-21; FC05:46-53 pattern; blaster fixture (`77 WS-PAYLOAD USAGE DATA.` dispatched via `EVALUATE MATCHING`) exit 0 |
| `REJECT BECAUSE "<literal>"` ×7, all distinct; no bare REJECT; no silent branch | ✓ | CBL-07; distinctness machine-checked |
| No time logic; `TIME-RANGE` declared only as locked positional field (:89), never read | ✓ | CBL-18/CBL-19 |
| A7: single self-contained file — no `COPY`, no imports, no embedded UPLC (only the sanctioned target line :60), no host-language tokens (`txInfo`, `->`, `\|>`, `&&`, `==`, `expect `, `Some(`, `::` — zero code-line hits) | ✓ | CBL-24/A7; my greps (checks run §11) |

No unsanctioned construct remains. The round-1 blocker (qualified scrutinee — unrepresentable in the AST, absent from GRAMMAR/Phase 8/migration scope) is eliminated, not papered over.

### Class 3 — Idiomaticity: **PASS** (round-1 findings R3/R4/R5 resolved)

The revised file now reads as canonical set: LOCK-identical boundary projection; LOCK:47-55's dominated-guard entry shape with LOCK's own reject literal; FC05's `WS-BIND-*` + `EVALUATE MATCHING … WHEN CONSTR n (binds) … WHEN OTHER` dispatch (including FC05's in-arm `VALIDATE SIGNATURE OF`); FC03's bare `CONTAINS` membership idiom with grammar-legal `OR`/`AND` composition; CBL-07 guard-early/`ACCEPT`-last; verb-noun paragraphs; `CU-017-ESCROW` contract id per CBL-20. The `PERFORM`-per-redeemer decomposition is the CBL-16 "CABOL narrates" shape and is now route-proven. Banner documents Constr tags/field indices (CBL-15) and per-arm comments carry source citations, keeping the fidelity audit trivial. Remaining idiom notes are advisory only (F-3 mixed signer idiom, F-6 vestigial uncertainty item) — neither warrants a change; round 1 explicitly judged both fine.

### Class 4 — Honesty: **PASS** (blocking; re-audited including the revise edits)

| Claim | Verdict | How tested this session |
|---|---|---|
| `SOURCE.md` (unchanged — hash `7b1e0ca8…` = round-1 pin; revise did not touch it) | ✓ correct | my `shasum` on source, manifest row, LICENSE files, `git cat-file` on base commit — all re-run |
| `SOURCE.md` "Provenance verified by lane: yes" | **not auditable** | no lane logs in the unit directory; content independently verified, so recorded as untestable, not credited |
| `LIMITATIONS.md` cabol gap entries :24-33 (unchanged by the revise) | ✓ cites re-checked | each `escrow.ak` range (80-85, 112-123, 148-153, 64-75, 51-52/96-97/139-140, 53-86, 55-56, 43-44, 102/124-125/154-155, 166-168) re-verified against the source |
| New :34 Maybe-of-sum bullet (R2) | ✓ accurate | Phase 8 extraction 1117/1120-1121 verbatim; artifact 106-109; escrow.ak 19-27 |
| Uncertainty (3) extension, (8), (9) (R2/R5) | ✓ accurate | parser.mly :1641/:1568 exact; unattestation re-verified incl. the `.ml` false-positive analysis; (9)'s open question genuinely open (Phase 8 526-528 silent on inter-procedural reach) |
| :28 "(IS NOT OMITTED)" | ✓ now literally consistent | `git show be17e1b92:LIMITATIONS.md` shows the parenthetical predates the revise; after R3 the artifact spells it that way |
| `VERIFICATION.md` (regenerated 2026-09-23) cabol row: command, exit 1, state `parse-rejected-route-prelock`, diagnostic | ✓ faithful | my reproduction: exit 1, `:80:36`, same first line; recorded diagnostic (387 visible chars + trailing whitespace) is a **byte-exact prefix** of the blank-stripped `' | '`-flattened reproduction (programmatic: first mismatch = None); label correct per style-guide A6 caveat |
| Artifact banner claims (:18-56) | ✓ accurate | each citation re-checked against the source (50-87, 95-134, 138-162, 19-33, address_pub_key narrowing) |
| No self-acceptance anywhere | ✓ | header :12 still `queued`; nothing in the companions claims a verdict |

REJECT was considered (mandatory for any class-4 finding) and rejected: nothing fabricated, nothing overstated; the revise changed only what the packet prescribed; the recorded parse evidence reproduces byte-exactly.

### Class 5 — License / provenance: **PASS** (blocking; re-verified)

A1 fields (header :1-12, untouched by the revise — diff confirms) all re-verified this session: unit-id = directory/ask; `corpus-row: CC-0017` = catalogue row; `source-repo`/`source-commit`/`source-path`/`source-sha256` = manifest row CF-0003669 + my own `shasum`/`wc -c` (6786 bytes); `license: MIT` = both LICENSE files (identical hash `8e7898…`, "MIT License", "Copyright (c) 2025 Cardano Foundation" :3) — A8 satisfied, no GPL/AGPL; `purpose: spending` = catalogue "Script purpose": Spending + source shape (A9); `base-commit` = `git cat-file -t` → commit; `date: 2026-09-22` + `DATE-WRITTEN. "2026-09-22".` consistent (translation date; the revise did not re-date the artifact — see F-7); `lane: pilot-cc-0017-cabol` ≠ reviewer lane; `reviewer: queued (a senior review is pending)` — the correct pre-integration state for an artifact under re-review (sibling CU-019, likewise awaiting round 2, carries `queued`; CU-041:12 shows the controller-populated post-verdict form `qwen3.8-max/smoke-cu041-r2-… (ACCEPT, a6 confirmed)`). The controller should refresh :12 when integrating this verdict (F-5).

### Class 6 — Parse evidence: **PASS** (blocking; own reproduction below)

`VERIFICATION.md` cabol row records: command `dune exec cabol -- parse <artifact>` "(executed via `_build/install/default/bin/cabol`)", `exit: 1`, `mechanical state: parse-rejected-route-prelock`, and a flattened diagnostic. My reproduction from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol
examples/corpus-idiomatic/…/CU-017-….cabol:80:36: examples/corpus-idiomatic/…/CU-017-….cabol:80:36: Syntax error

  80 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^

Error: Unknown keyword '0'

Did you mean 'IF'?

exit=1
```

- Exit code: recorded 1, reproduced **1** ✓. Position: recorded `:80:36`, reproduced `:80:36` ✓. Diagnostic: recorded string is a **byte-exact prefix** of my output's blank-stripped `' | '` flattening (programmatic check, first mismatch = None; the gate's ~400-char cap cuts inside the caret line's whitespace, so the informative `Error: Unknown keyword '0'` tail is still outside the recorded window — round-1 O-5 partially addressed, remainder advisory F-8) ✓. The ask's recorded first diagnostic line matches my first line's prefix ✓.
- Cause: :80 is byte-identical to LOCK:10; my LOCK baseline re-run reproduces **exit 1 at `10:36`, `Error: Unknown keyword '0'`** — the same failure at the same column on the same line, matching the style guide's recorded baseline and HARNESS. All eight `examples/family/contracts/FC0*/cabol/ref.cabol` → **exit 0 ×8** (re-run). So the rejection is the sanctioned locked boundary meeting the pre-lock route — recorded evidence (A5/A6), not a defect. `parse-rejected-route-prelock` is the right label.

## A6 determination — **a6_confirmed: true**

Rubric §5: `accepted-pending-route` requires (a) the rejected form is sanctioned by the locked fixture / Phase 8 authority / style guide, and (b) the parse failure is reproduced and logged; never credit an artifact whose rejection stems from an unsanctioned construct.

- **(b) satisfied**: reproduced byte-exactly and logged in the regenerated `VERIFICATION.md` (above).
- **(a) satisfied**: the observed rejection stems solely from `:80` `USAGE DATA TAG 0` — LOCK:10-identical bytes, CBL-09-sanctioned, the exact failure the style guide/HARNESS record for LOCK itself. Because the pre-lock route stops at the first error, every later form was judged by sanction (per my ask: "judge A3 by sanction, not by route behavior") — the class-2 inventory finds each one LOCK/Phase-8/GRAMMAR/FC-sanctioned, and each *implemented* form additionally attested exit-0 (fixtures ×3, FC set ×8, my synthetic PERFORM-in-arm parse). Round 1's two A6 blockers are gone: the unsanctioned qualified scrutinee (removed, zero repo-wide hits) and the unrecorded open-decision spelling (recorded + routed per R2, with the declaration kept exactly as prescribed).
- Both round-1 A6 failure counts resolved ⇒ the round-1 closing anticipation ("a re-review could confirm A6 on the same reproduced diagnostic") is now the finding of record. **Coverage row: `accepted-pending-route`.**
- Post-migration residual risk (for the controller's register, no artifact action): (i) the TAG-less `OPTIONAL` sum-payload spelling awaits the grammar-gate ruling Phase 8 itself schedules — the artifact's conservative choice is on the record either way; (ii) uncertainty (9)'s inter-procedural narrowing question is semantic, not parse-level, with a documented contingency (inline + re-flow). Nothing in the artifact is *known* to fail a post-lock route.

## Findings (all advisory; zero verdict impact)

- **F-1 (resolved blockers)** — R1-R5 verified applied as detailed in Part 1; R1/R3/R4 byte-exact to the prescribed replacements, R2/R5 verbatim recordings. Evidence: `git diff 50f071f9d 1554b0791` (artifact) and `git diff be17e1b92 2a316f449` (LIMITATIONS.md), plus the machine scans in checks run §5-§8.
- **F-2 (new positive evidence)** — `PERFORM`-in-arm is route-accepted today: synthetic fixture parsed **exit 0** (checks run §10). Uncertainty (8) can be treated as settled-positive by the controller; only the shipped-attestation absence remains (accurately recorded).
- **F-3 (carried, no change required)** — mixed signer idioms: :156 bare `VALIDATE SIGNATURE OF IN-INITIATOR` (FC07:37 form, implemented at `parser.mly:1857`) vs LOCK:48-49's `… USING TX-INFO OF SCRIPT-CONTEXT` (pending-route; `validate_statement` has no USING production today). Both CBL-17 DOs; round 1 required no change and I concur — using the bare form keeps the statement implemented-and-attested.
- **F-4 (carried, do not "fix")** — bind targets `IN-INITIATOR`/`AC-INITIATOR`/`AC-RECIPIENT`/`RD-RECIPIENT` are plain `PIC X(28)` without `USAGE PAYMENT-KEY-HASH`: FC05:47-53 precedent, CBL-22 sanctions `PIC X(28)` for key hashes, and `PAYMENT-KEY-HASH` is itself a pending form (zero lexer hits). Post-lock typing question for the migration, not an artifact change (round-1 O-3 re-confirmed).
- **F-5 (controller integration step)** — header :12 still reads `reviewer: queued (a senior review is pending)`; correct for the pre-integration state (CU-019 sibling identical), but on recording this ACCEPT the controller should refresh it to the round-2 reviewer record, following the CU-041:12 pattern (A12/rubric §2 make verdict recording the controller's act).
- **F-6 (record hygiene, advisory)** — LIMITATIONS uncertainty item (7) ("qualified-reference continuation lines (EVALUATE subject split after head identifier)") is vestigial after R1: no qualified/split EVALUATE subject exists in the artifact any more. Harmless as a historical entry; the controller may strike or annotate it at integration. Items (1)(2)(5) likewise stand resolved-positive by attestation.
- **F-7 (no action)** — `DATE-WRITTEN`/`* date:` remain 2026-09-22 after the 2026-09-23 revise: A1 asks for the *translation* date, which is unchanged; `VERIFICATION.md` carries the regeneration date. Consistent.
- **F-8 (gate advisory, carried)** — the regenerated `VERIFICATION.md` widened the diagnostic window (round 1: 200 chars; now ~400), but the recorded prefix still cuts before `Error: Unknown keyword '0'` / `Did you mean 'IF'?`, i.e. the tail naming the rejected construct remains unrecorded. Suggest the gate append the `Error:` line (round-1 O-5, partially addressed).
- **F-9 (route-risk register update)** — round-1 O-1's qualified-`CONTAINS` risk no longer applies to this artifact (R4 removed it); it survives only in CU-041:76-77 (out of my scope, flagged for the controller's migration census). This artifact's pending-route surface is now exactly the locked projection family + `OMITTED`/`OPTIONAL` — all migration-scope material.
- **F-10 (cross-artifact note, out of scope)** — the repo-wide grep shows the sibling CU-019 qualified-scrutinee site round 1 flagged (its :108) is also gone; its own round-2 reviewer should confirm independently. I reviewed no artifact other than CU-017 x cabol.

## Checks run (this session, in order)

1. `mkdir -p lode/language-family/corpus-translation-2026-09-17/reviews/pilot-r2/CU-017-cardano-foundation-template-escrow-aiken-cabol/` (my only repo writes are this dossier's `REVIEW.md` + `SHA256SUMS`); `git rev-parse HEAD` → `1554b07912d4543483148e340ef2c6b3c948974e`; `git status --porcelain` → only pre-existing ` M …migration-ledger.json` + `?? .zcode/`; unit directory listing (5 artifacts + 3 companions; LIMITATIONS/VERIFICATION mtimes 2026-09-23 06:07, cabol artifact 05:51).
2. `shasum -a 256` on the revised artifact → `de9202c31a5662035c4f951394cb1a0e0ada35d3dbbc1a5f977140da2edcf570` (matches the ask's pin); on `escrow.ak` → `b18ccbec…2314de36`; on LOCK → `e04afa5e…379e3c`; on `PHASE8-DESIGN-ACTIONS.html` → `454ed2ab…f9bf4` (all match the style-guide/round-1 pins).
3. `git log --oneline -- <artifact>` → only `2a316f449` (revise) and `be17e1b92` (authoring); `git show be17e1b92:<artifact> | shasum -a 256` → `ce655b9e…` = round-1 `SHA256SUMS` pin; `git diff 50f071f9d 1554b0791 -- <artifact>` → exactly the R1/R3/R4 hunks, nothing else.
4. Read IN FULL: round-1 dossier `REVIEW.md` (321 lines); revised artifact (190 lines); `escrow.ak` (169 lines); `LIMITATIONS.md` (all sections; cabol audited, others read for context only); `VERIFICATION.md` (43 lines); `SOURCE.md` (44 lines); `REVIEW-RUBRIC.md`; `sections/cabol.md`; LOCK (56 lines); FC05 `ref.cabol` :44-90; FC03 `ref.cabol` :50-67; `blaster_redeemer_field_tag_accepts_theorem_test.cabol` (full); CU-041/CU-019 header `reviewer:` lines.
5. **The named parse gate**: `_build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.cabol` → **exit 1**, first line `…cabol:80:36: …cabol:80:36: Syntax error`, `Error: Unknown keyword '0'`, `Did you mean 'IF'?`. No `dune build`, no `make`, no branch switch; binary `_build/install/default/bin/cabol -> ../../../default/src/cabol.exe` dated Sep 14 (same as round 1).
6. Baselines: `… parse examples/family/contracts/FC0*/cabol/ref.cabol` → **exit 0 ×8**; `… parse test/family/locked_fc01/family_vesting_claim.cabol` → **exit 1** at `10:36`, `Error: Unknown keyword '0'` (matches the style guide's recorded baseline).
7. Machine scan of the revised artifact (python): 190 lines; >72 cols = `[(6, 87)]` only; tabs none; col-7 comment anomalies none; locked projection :80-105 vs LOCK:10-37 non-blank `difflib` → **IDENTICAL**; data-name uniqueness → only `FILLER` ×14 repeats; `REDEEMER`@100, `ESCROW-DATUM`@109, `SIGNATORY`@90; 7 `REJECT BECAUSE` literals, 7 distinct; single `OMITTED` site :117; `CONTAINS` sites :159-160/:178-179 bare; `EVALUATE MATCHING` sites :118/:141/:154/:175 all bare; `SCRIPT-PURPOSE` count 0.
8. Lead-position scan (python): zero anomalies; revised-region leads printed (IF/ELSE/END-IF at 11, bodies 15-27, statements Area B) — matches LOCK:47-55 leads.
9. Route attestations re-run: `… parse test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol` → **exit 0**; `…blaster_redeemer_tag_accepts_theorem_test.cabol` → **exit 0**; `…blaster_current_datum_fields_accepts_theorem_test.cabol` → **exit 0**.
10. **New**: synthetic PERFORM-in-arm fixture (blaster-shaped: `EVALUATE MATCHING TAG-REDEEMER / WHEN CONSTR 0 (WS-FIELD) / PERFORM SUB-CHECK / … / SUB-CHECK.`) written by `mktemp` to `/tmp/rev2_cu017_performarm.XXXXXX.cabol`, parsed → **"Successfully parsed … Contract: PERFORM-IN-ARM-TEST", exit 0**, then `rm -f` in the same command (`scratch-removed=yes`). An earlier attempt piping into `parse /dev/stdin` failed with `File error: Illegal seek` (the parser seeks; no file was written by that attempt). This /tmp scratch is the only file I created outside my dossier; it never touched the repo, the corpus or any campaign surface, and was deleted immediately (round-1 precedent, documented).
11. A7 greps on the artifact: `COPY `/`IMPORT`/`UPLC` → only :60 `COMPILER-TARGET. CARDANO-UPLC-V3.`; leakage tokens (`txInfo`, `TxInfo`, `ctx.`, `datum.`, `->`, `\|>`, `&&`, `==`, `!=`, `expect `, `Some(`, `::`) on non-comment lines → **zero hits**.
12. Corpus of record (read-only, nothing executed): catalogue row `"ID": "CC-0017"` (Escrow / **Spending** / Aiken / "Cardano Foundation template — Escrow (Aiken)"); manifest row `CF-0003669` (repository_url, commit `cbc86fc5…`, source_path, sha256 `b18ccbec…`, size 6786, contract_ids ∋ CC-0017; `grep -c` → exactly one such row); `wc -lc` on the source → 169 lines / 6786 bytes; both LICENSE files → sha `8e7898…` (identical), "MIT License" :1, "Copyright (c) 2025 Cardano Foundation" :3; `git cat-file -t 2c2700dcc…` → `commit`.
13. Parser/lexer/AST/transform re-reads for the revised forms: `parser.mly` :1560-1660 (`statement` incl. `perform_statement` :1568 / `accept_statement`; `if_statement` + `else_clause`; `evaluate_statement` with sole `EVALUATE MATCHING scrutinee = IDENTIFIER` :1625; `when_constr_arm` :1638-1642 with `separated_list` binds and `nonempty_list(statement)` :1641), :1850-1885 (`validate_statement` :1857, no USING production), :1930-1965 (`reject_statement` :1934, `accept_statement` :1950), :2050-2100 (`condition` `CondAnd` :2071 / `CondOr` :2073; `condition_term` `IDENTIFIER CONTAINS operand` :2078); `lexer.mll` newline-as-whitespace :118; keyword greps → `OMITTED`/`TAG`/`OPTIONAL`/`PAYMENT-KEY-HASH`/`POSIX-TIME-RANGE` **zero hits** (only `OCCURS` :287); `ast.ml:183` `scrutinee : identifier`, `:29 type identifier = string`; `transform.ml:2232-2233` `AcceptStmt -> THalt (mk_value VUnit)`. File hashes identical to round-1 pins (no drift).
14. Phase 8 authority re-extraction (python tag-strip of the HTML, sha re-verified): extracted 510-535 (LD-C3: :516 TAG-1 purpose, :517-519 OPTIONAL/Nothing/Just + "payload must then match VESTING-DATUM TAG 0", :521 no SCRIPT-PURPOSE, :522-523 OPTIONAL independent clause, :524-528 OMITTED + dominance law) and 1113-1128 ("Open decisions outside the locked fixtures" :1117; "Define CABOL's general nested OPTIONAL payload spelling beyond the one locked VestingDatum shape." :1120-1121). GRAMMAR §5:129-132 re-read (`EVALUATE ( <identifier> | TRUE )`).
15. `VERIFICATION.md` fidelity (python): reproduced parse captured; blank-stripped `' | '` flattening computed; recorded diagnostic (stripped, 387 chars; raw field 401 incl. trailing whitespace) is a **byte-exact prefix** (first mismatch = None); four other flattening variants ruled out (first mismatch at 323/324/0).
16. LIMITATIONS revise-diff audit: `git diff be17e1b92 2a316f449 -- …/LIMITATIONS.md` → cabol: Maybe-of-sum bullet added (+), uncertainty list extended with (3)-extension/(8)/(9) (+); cardalog/pascard/karda hunks belong to sibling lanes (read for context, not audited); `git show be17e1b92:…LIMITATIONS.md | grep 'IS NOT OMITTED'` → :28 parenthetical predates the revise.
17. PERFORM-in-arm attestation survey (python block scan): `.cabol` — only CU-017 combines `PERFORM` inside `EVALUATE MATCHING…END-EVALUATE`; `.ml` fixtures — `reg_M5_statement_recursion.ml` ×1 (prose), `test_blaster_theorem.ml` ×0, `test_negative.ml` ×0, `test_midnight.ml` ×5 → all inspected: 3 are `EXIT PERFORM` inside arms (which additionally attest nullary `WHEN CONSTR 1 ()`/`WHEN CONSTR 0 ()` arms), 2 are OCaml test-name/lowering-output strings. Uncertainty (8)'s claim confirmed accurate.
18. Repo-wide qualified-scrutinee grep: `grep -rn "EVALUATE MATCHING.*OF [A-Z]" --include="*.cabol" examples/ test/` (excl. `_build`) → **zero hits**.
19. Header-convention check: CU-041 artifact :12 carries the controller-populated round-2 reviewer record `(ACCEPT, a6 confirmed)`; CU-019 :12 remains `queued` — CU-017's `queued` is the correct pre-integration state.
20. Wrote only `REVIEW.md` and `SHA256SUMS` inside my dossier directory (plus the transient `/tmp` scratch created and deleted within one command, check §10). Nothing under `examples/`, `src/`, `test/`, `Makefile`, the campaign ledgers, `lode/language-family/locked-surface-migration-2026-09-14/`, or the corpus root was written; no corpus code executed; no `dune build`/`make`; no branch switch; no `git add`/`commit`.

## What I did NOT check

- **No build** — forbidden by my ask; all route runs used the pre-existing `_build/install/default/bin/*` binaries (cabol dated Sep 14, same as round 1). I did not verify the installed binary matches the current `src/` tree; my parser claims rest on reading the sources at HEAD (hash-identical to round-1's pins) cross-checked against observable behaviour on FC00-FC07, LOCK, three blaster fixtures and my synthetic fixture.
- **No post-lock behaviour**: whether the future locked route accepts the TAG-less `OPTIONAL` spelling is exactly the grammar-gate ruling Phase 8 schedules — I judged sanction from LOCK + Phase 8 + style guide + GRAMMAR + implementation, as my ask directs, and predicted nothing beyond that.
- **No compilation/UPLC/sourcemap/execution-unit measurement** for this artifact; `parse` is the only route the campaign gate defines at this stage, and it stops at :80 before the procedure division. I did not verify the artifact would compile even on a locked route.
- **No semantic equivalence proof** against the Aiken source; policy compared element-by-element (class-1 table), no Aiken toolchain run, no corpus code executed.
- **No campaign ledgers** (`units.jsonl`, `catalogue-map.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `campaign.lock.json`, `STATUS.md`) — read nor written, per my ask; the recorded coverage transition to `accepted-pending-route` is the controller's act.
- **The other four languages' artifacts** in this unit and their `VERIFICATION.md` rows: out of scope (I reproduced only the cabol row). Their LIMITATIONS sections were read for context only; their revise hunks were not audited.
- **`SOURCE.md`'s "Provenance verified by lane: yes"** and any lane self-report: not auditable from the repo and, per bias control, not requested.
- **CU-019 and CU-041**: touched only via repo-wide greps and header-line reads for convention evidence; not reviewed.
