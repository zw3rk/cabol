# Senior re-review (pilot round 2 — FINAL for this artifact) — CU-017-cardano-foundation-template-escrow-aiken × cardalog

**VERDICT: ACCEPT** — coverage `accepted-pending-route`. Every round-1 blocking correction
(F-1/C1 steps 1–7, F-2/C3, F-3/C4) and both non-blocking lane corrections (F-4/C5, F-8) are
applied in the revised bytes; all six rubric classes pass on re-score; the route rejection is
pre-lock baseline evidence. **a6_confirmed: true** (both limbs, §8). **parse_clean_confirmed:
false** — `cardalog check` exits 1 with the LOCK-fixture-identical rejection token (§8 transcript),
so the coverage state is `accepted-pending-route`, not plain `accepted`. Five new findings, all
advisory (§9) — none is a rubric-class finding and none reopens the artifact; this is the final
round, and nothing here would justify a REJECT or a third revise.

- **Artifact (revised):** `examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog`
  — 128 lines / 5291 bytes (`wc -l -c`), sha256 `a6b71a009e4ebd29962d71942061efac085f37894d785933485bba15064ed723`
  (my `shasum -a 256` run) = the hash the ask records = `coverage.jsonl` CU-017/cardalog `artifact_sha256`.
  Committed at `2a316f449` ("pilot revise round 1 (L-5)"); `git status --porcelain` on the unit dir is clean.
- **Revise delta authenticated:** `git show be17e1b92:<artifact> | shasum -a 256` → `352f8a21…64c9`,
  exactly the bytes the round-1 dossier pinned in its `SHA256SUMS`. So `git diff be17e1b92 2a316f449`
  is precisely round-1-reviewed → revised; I read that diff in full (§10 check 6, §2 below).
  77 insertions / 13 deletions; **nothing before artifact line 27 changed** — the A1 header (1–12),
  the locked skeleton (14–20) and the comment-block opening (22–29) are byte-identical to what
  round 1 verified field-by-field.
- **Source of record:** `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/escrow/onchain/aiken/validators/escrow.ak`
  — 169 lines, re-read **in full** this session; sha256 `b18ccbecf0ab1c419b5cbfcf471159d7f2b831c0cfa183ceeb8b55632314de36`
  (my run) = artifact header :6 = SOURCE.md:9 = `catalogue-map.jsonl` CC-0017 `source_sha256` = round-1 pin.
- **Companions re-audited as claims, credited as none:** `SOURCE.md` (unchanged — sha `7b1e0ca8…` =
  round-1 pin), `LIMITATIONS.md` (revised — sha `1729a76a…`; cardalog section rewritten per the
  corrections, diff read in full), `VERIFICATION.md` (regenerated 2026-09-23 — sha `83640afe…`;
  cardalog diagnostic now **byte-identical** to my run, §8).

## Reviewer identity

- Model **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context, reasoning
  **xhigh**; date **2026-09-23**; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (= `campaign.lock.json:campaign_base_commit`, re-read this session; = coverage row `baseline_pin`
  = VERIFICATION.md:4). Campaign plan L-5, pilot **re-review round 2** — the final round for this
  artifact (rubric §4: a second failed round would be terminal REJECT + escalation; it did not come to that).
- Reviewer is not the author (plan I-6/L-5); the revise lane's self-report was not requested or
  reconstructed (bias control) — the "Lane uncertainties" blocks in LIMITATIONS.md were audited as claims.
- **Writes:** only this dossier directory (`…/reviews/pilot-r2/CU-017-cardano-foundation-template-escrow-aiken-cardalog/`:
  `REVIEW.md`, `SHA256SUMS`), created with `mkdir -p`. No ledger (`campaign.lock.json`,
  `catalogue-map.jsonl`, `units.jsonl`, `coverage.jsonl`, `review-log.jsonl`, `STATUS.md`) created,
  modified or staged — all read-only. No `src/`, `test/`, `examples/`, `Makefile` or
  `locked-surface-migration-2026-09-14/` file touched. **No `dune build`, no `make`** — the gate
  used the pre-existing installed binary (`_build/install/default/bin/cardalog` →
  `../../../default/src/cardalog/cardalog_main.exe`, symlink dated Sep 13 23:07, `ls -la`).
  Corpus read and hashed only, never executed. One ephemeral capture outside the repo:
  `/tmp/phase8-r2.txt` (tag-stripped authority text).

## 1. Authorities used (read this session; digests verified against round-1 pins and campaign.lock.json)

| Authority | Digest I computed | Matches |
|---|---|---|
| `test/family/locked_fc01/family_vesting_claim.clog` (LOCK, 20 lines, re-read) | `a806be07…22ff5` | round-1 SHA256SUMS, `campaign.lock.json:locked_fixture_digests.family_vesting_claim.clog`, `sections/cardalog.md:7` |
| `PHASE8-DESIGN-ACTIONS.html` | `454ed2ab…f9bf4` | round-1 pin, `campaign.lock.json:phase8_authority_digest` |
| `sections/cardalog.md` (CLG-01…CLG-15, re-read in full) | `e3a8dcdd…3194d6` | round-1 pin |
| `REVIEW-RUBRIC.md` (re-read in full) | `cf881b7a…6cc45` | round-1 pin |
| `HARNESS.md` (route table + baseline sections re-read) | `2bed4901…6fb52` | round-1 pin |
| FC05 `cardalog/dispatch.clog` + `claim.clog` (re-read) | `192c3b9f…` / `9e884bee…` | round-1 pins |
| `campaign.lock.json`, `catalogue-map.jsonl`, `units.jsonl` | `14fea174…`, `c3382e9e…`, `f9167bc4…` | round-1 pins — **unchanged** since round 1 |
| CU-005 `.clog` (precedent, :30–130 re-read) | `a3be1e15…` | differs from round-1 pin `e3536b42…` — CU-005 was itself revised in `2a316f449`; I read the current bytes |
| `coverage.jsonl` / `review-log.jsonl` | `90e69922…` / `fded8324…` | changed since round 1 (controller updates `1554b0791`/`2a316f449`), as expected |

Phase 8 authority passages re-read in the tag-stripped text: LD-D1 ("a solution accepts; no
solution rejects… A later matching clause could still succeed"; ordinary-Prolog form list
"`module/2`, `use_module/1`, predicate indicators, directives, compound terms, underscore-prefixed
ignored variables, a clause, conjunction, and the final period"), LD-D3 (verbatim directive forms
`:- predicate/1`, `:- argument/4`, `:- determinism/2`; "Use Prolog-shaped directives. Do not import
Mercury declaration syntax"; imported relations "a contract does not repeat them"), LD-D4/FAM-2,
and the "CardaLog boundary" definition-of-done test list, which includes **"alternative clauses"**.

## 2. Round-1 corrections — verification, item by item

Round 1 (dossier sha `525233ab…`, `review-log.jsonl` row `pilot-r1-CU-017-…-cardalog`, verdict
REVISE, a6_confirmed true) mandated C1 (steps 1–7), C3, C4 (or C1-5a), C5, and advisories F-8/F-9;
controller-side items C6/F-6/F-7/F-9 were explicitly *not* lane corrections.

| Mandate | Required | Revised bytes | Status |
|---|---|---|---|
| **C1 preamble** | keep lines 1–20 and both head patterns unchanged | diff starts at old :27; LOCK skeleton :14–20 untouched; the initiation head (:82–89) and the Initiator+Recipient active_escrow head (:117–124) are byte-identical to round-1 clause heads | ✓ |
| **C1.1** | tag facts in source declaration order + index assumption recorded | `deposit_tag(0). cancel_tag(1). complete_tag(2).` (:52–54) — matches `escrow.ak:29–33` order (RecipientDeposit :30, CancelTrade :31, CompleteTrade :32, re-read); assumption recorded at comment :31–33 "(source declaration order, escrow.ak:29-33)" and LIMITATIONS:40–41 (incl. "no compiled blueprint exists in the snapshot to confirm them") | ✓ |
| **C1.2** | `selected_cancel/1`, `selected_complete/1` in the exact CLG-08/FC05 spelling | :56–57 `selected_cancel(Action) :- tx_redeemer_constr(Action), cancel_tag(Action).` / `selected_complete(Action) :- tx_redeemer_constr(Action), complete_tag(Action).` — same shape as FC05 `dispatch.clog:20–21` (re-read) | ✓ |
| **C1.3** | CLG-12/LD-D3 Prolog-shaped directives for each new user relation, CU-005-shaped; no Mercury | :36–50 declare all five new relations (`deposit_tag/1`, `cancel_tag/1`, `complete_tag/1` in/semidet; `selected_cancel/1`, `selected_complete/1` out/semidet) — directive-for-directive the CU-005 shape and LD-D3's verbatim forms; modes match FC05's Mercury declarations (`claim_tag(integer::in) is semidet`, `selected_claim(integer::out) is semidet`); zero `pred … is …` lines in the file (forbidden-form scan, §4) | ✓ |
| **C1.4** | clause 1 body → `selected_cancel(Action), tx_signer(TxInfo, Initiator).` | :90–91 exactly (source CancelTrade/Initiation, `escrow.ak:101–104`) | ✓ |
| **C1.5** | complete-leg clause gated + both signatures; either-signed cancel via (a) two alternative clauses or (b) justified fail-closed | **(a) adopted**: :126–128 `selected_complete(Action), tx_signer(TxInfo, Initiator), tx_signer(TxInfo, Recipient).` (source `all_key_signed`, :156–161); two alternative cancel clauses :93–103 (initiator signs) and :105–115 (recipient signs) rendering `one_of_keys_signed` (:126–131); repayment gap still recorded (LIMITATIONS:46) | ✓ |
| **C1.6** | RecipientDeposit: decide and record explicitly — no silent merge | option (a) taken: `deposit_tag/1` fact exists but **no clause selects it** → leg rejects (LD-D1 no-solution-rejects). Recorded in artifact comment :59–66 (incl. the mandated sentence "The Initiation -> ActiveEscrow transition is therefore unreachable on-chain in this translation") and LIMITATIONS:42 (same sentence + per-condition list with `escrow.ak` lines :30, :51–52, :53–54, :55–75, :80–85) | ✓ |
| **C1.7** | LIMITATIONS: `tx_redeemer_constr/1` pre-lock-attested → pending-route, CLG-11 caveat style | LIMITATIONS:40: "attested only on the pre-lock example surface (FC05/FC06 dispatch) and is not demonstrated by the locked fixture — pending-route (A6), noted per the CLG-11 aggregate-caveat style" + the CLG-12-required note that the directive forms are "authority-sanctioned supplemental forms, also not fixture-attested" (CLG-12: "note that in LIMITATIONS.md when used" — done) | ✓ |
| **C3 (F-2)** | scope the fail-closed claim; record net acceptance as incomparable with witnesses | artifact :71–75: "Net acceptance is neither weaker nor stronger than the source: the RecipientDeposit leg rejects where the source conditionally accepts, while fully-signed spends that omit the inexpressible value and isolation conditions are accepted where the source rejects them (e.g. a CompleteTrade that repays neither bundle, escrow.ak:148-153,161)"; LIMITATIONS:48 explicitly retracts the old label ("not 'fail-closed' as the prior text claimed") and lists both directions. **Applied differently-but-equivalently in one respect, weighed and accepted:** round 1 named witnesses W1/W2, but C1 itself eliminates them (§3.2) — they no longer exist to name; the corrected text names the *actual* residual divergences in both directions with source lines, which is the intent of C3. No unqualified fail-closed claim remains anywhere (the two surviving "fail-closed"/"rejects" statements, artifact :63–64 and LIMITATIONS:42, are explicitly leg-scoped and true) | ✓ |
| **C4 (F-3)** | re-justify the tightening or adopt C1.5(a) | C1.5(a) adopted — the tightening no longer exists; the false round-1 rationale ("either-signed clauses would also accept one-signature CompleteTrade…") is gone from LIMITATIONS (diff verified) and replaced by LIMITATIONS:46, which states the either-signature policy is now faithful and records only the *gap-driven* widening (one-signature cancels that repay nothing, `escrow.ak:112–123` conditions inexpressible) | ✓ |
| **C5 (F-4)** | LIMITATIONS line mapping `else(_) { fail }` to the rejection path | LIMITATIONS:52: "Non-Spending ScriptInfo (source else(_) { fail }, escrow.ak:166-168) maps to ordinary head-match failure of spending_script/2 (CLG-03/LD-D1)" | ✓ |
| **F-8 (advisory)** | `escrow.ak` line numbers in the cardalog LIMITATIONS section | applied throughout (every cardalog entry now cites lines: :29–33, :30, :45–52, :51–52, :53–54, :55–75, :64–75, :80–85, :96–97, :101–104, :112–123, :126–131, :139–140, :148–153, :156–161, :166–168, :1–8, :16–17, :16–33, :102,124–125,154–155) | ✓ |
| **F-9 (advisory, controller)** | record the diagnostic whole | VERIFICATION.md regenerated 2026-09-23 with the **full 214-char** diagnostic — byte-identical to my run (`mine == rec → True`, §8); coverage.jsonl also carries the full line now | ✓ fixed |
| **C6/F-5, F-6, F-7 (controller-side)** | lane-token reconciliation; aiken.toml Apache-2.0 lineage; vodka re-verify | not lane corrections (round 1 said so explicitly). Lane divergence **persists**: artifact :11 `pilot-cc-0017-cardalog` vs coverage row `"lane": "pilot-cu-017-cardalog"`. `aiken.toml` (sha `45015046…`) and repo `LICENSE` (sha `8e789817…`) unchanged from round-1 pins → F-6/F-7 context identical. Carried forward as advisories (§9) | carried |

**No correction was skipped, weakened, or applied dishonestly.** The revise also stayed inside its
mandate: the diff contains nothing beyond C1/C3/C4/C5 material (comment block, directives, tag
facts, dispatch rules, two new alternative clauses, two added body goals).

## 3. Fidelity (class 1) — **PASS** on re-score

### 3.1 Clause-by-clause trace against the re-read source

| Source (`escrow.ak`) | Revised artifact | Status |
|---|---|---|
| :29–33 `EscrowRedeemer { RecipientDeposit{…} \| CancelTrade \| CompleteTrade }` | tag facts :52–54 in declaration order; dispatch rules :56–57; index presumption recorded (LIMITATIONS:41) | ✓ discriminated (round-1 F-1 cured) |
| :50–87 **RecipientDeposit** (isolation :51–52, inline datums :53–54, Initiation precondition :55–56, ActiveEscrow continuation :57–62, initiator/recipient equality :64–65, bundle equalities :67–75, `value_geq(…merge…)` :80–85, five-way conjunction :86, no signature check :45–49) | no clause selects `deposit_tag` → leg rejects; every dropped condition enumerated at LIMITATIONS:42–43 with line cites; transition-unreachability stated (artifact :64–66) | ✓ recorded rejection, exactly as C1.6 prescribed |
| :95–104 **CancelTrade/Initiation** (isolation :96–97, inline+typed datum :98–99, `address_pub_key` :102, `key_signed` :103) | clause 1 :82–91 — `initiation` head + `selected_cancel` gate + `tx_signer(TxInfo, Initiator)`; signature condition exact; isolation recorded (LIMITATIONS:44); Address→pkh narrowing recorded (LIMITATIONS:49, artifact :27–29) | ✓ |
| :106–132 **CancelTrade/ActiveEscrow** (isolation :96–97, repayments :112–123, `address_pub_key` :124–125, `one_of_keys_signed` :126–130, conjunction :131) | clauses 2–3 :93–115 — either-party signature now faithful via two alternative clauses; repayment + isolation recorded as inexpressible (LIMITATIONS:44, :46) with the residual gap-driven widening stated | ✓ |
| :138–161 **CompleteTrade** (isolation :139–140, inline datum :141, ActiveEscrow precondition :142–147, crossed `value_geq` :148–153, `address_pub_key` :154–155, `all_key_signed` :156–160, conjunction :161) | clause 4 :117–128 — `active_escrow` head + `selected_complete` gate + both signatures (faithful conjunction rendering); crossed values + isolation recorded (LIMITATIONS:44, :47) with the widening stated | ✓ |
| :166–168 `else(_) { fail }` | head matches only `spending_script/2` → non-Spending purpose is ordinary clause failure (CLG-03/LD-D1; authority: "a non-Spending purpose or Nothing fails the head match"); `% purpose: spending` :8; now documented (LIMITATIONS:52) | ✓ realized + documented (round-1 F-4 cured) |
| :16–17 `MValue`, :1–8 imports | LIMITATIONS:50, :53 | ✓ recorded |
| literals | `grep -n "[0-9]" escrow.ak` → **no match** (my run): the source has no numeric literal; the artifact's only numerals are the tag indices 0/1/2 (justified by declaration order) and `v3` in the locked directive | ✓ nothing added/inverted |
| validity interval | `grep -in "valid\|interval\|time" escrow.ak` → only `35:validator escrow {` (my run) — artifact :78–79 "The source has no validity-interval constraint; none is added" is true; no `tx_validity_*` goal in the file | ✓ |

### 3.2 Round-1 witnesses re-tested against the revised clauses

- **W1 (was: Initiation + CompleteTrade + initiator-only → artifact accepted)** — **eliminated**:
  the only `initiation` clause (:82–91) requires `selected_cancel(Action)`; on a CompleteTrade
  redeemer (`tx_redeemer_constr` = 2) `cancel_tag(2)` fails → no solution → rejects, like the source
  (:142–147 requires ActiveEscrow). 
- **W2 (was: ActiveEscrow + RecipientDeposit + both signatures → artifact accepted)** —
  **eliminated**: no clause selects `deposit_tag`; every `active_escrow` clause is gated on
  `selected_cancel` or `selected_complete` → rejects. (The source also rejects on the :55–56
  Initiation precondition, so the directions now agree here.)
- **T2 (was: one-signature ActiveEscrow cancel with full repayment rejected by the artifact)** —
  **resolved in the signature dimension**: clause 2 or 3 accepts on either single signature, matching
  `one_of_keys_signed`; the remaining divergence is only the recorded repayment/isolation gap.
- **T1 (Initiation + RecipientDeposit, source conditionally accepts)** — still rejected, but now as
  the *prescribed, recorded* fail-closed leg rejection (C1.6 option (a)), not a silent merge.
- Residual divergences are exactly the recorded gap-driven ones: accepted-where-source-rejects for
  fully-signed spends omitting value/isolation conditions (LIMITATIONS:44, :46, :47 — each names the
  inexpressible source conditions with line cites); rejected-where-source-conditionally-accepts for
  the whole RecipientDeposit leg (LIMITATIONS:42). The net relation is honestly labelled
  "neither weaker nor stronger" (artifact :71–75, LIMITATIONS:48) — I verified both directions
  exist, so the label is accurate.

A2 (traceable policy decisions) and A9 (purpose preserved) hold. **Class 1: PASS.**

## 4. Surface legality (class 2) — **PASS**; complete form inventory of the revised file

Mechanical scan (python, §10 check 8): no tabs, no CR, no trailing whitespace; one non-ASCII char
— em-dash U+2014 in comment :22, **present already in the round-1-reviewed bytes** (`git show
be17e1b92:<artifact>` non-ascii scan → line 22) and preceded by the canonical model comment itself
(FC05 `dispatch.clog:1` contains U+2014; byte scan). No charset rule exists in `sections/cardalog.md`
(my `grep -nE "column|line length|72"` → exit 1, no match — so the 74/78-col dispatch rule lines
:56–57 and the 73–75-col comment lines are also legal; FC05 `dispatch.clog:22` is far longer).

| Form (revised line) | Sanction |
|---|---|
| `%` percent comments only; provenance block :1–12 first; technical comments modelled on FC05 :1–3 and LOCK :9 (:22–35, :59–81, incl. LOCK's own sentence at :80) | CLG-01 ✓ |
| skeleton :14–20 (`module/2` → `use_module(cardano_plutus_v3)` → `use_module(escrow_datum_v1)` → blank → `plutus(v3)` → `export_validator(escrow/1)` → `traversal_bound(tx_signer/2, signatories_of(1))`) — byte-identical to round 1 | LOCK:1–7, CLG-02/03/13 ✓; bound is used (`tx_signer/2` at :91, :103, :115, :127–128), declared once, structural |
| CLG-12 directives :36–50 (`:- predicate/1`, `:- argument/4`, `:- determinism/2` ×5 relations) | LD-D3 verbatim forms ("Use Prolog-shaped directives"); CLG-12; CU-005 :42–56 in-campaign shape; LIMITATIONS:40 carries the CLG-12-required "not fixture-attested" note ✓ |
| tag facts :52–54; dispatch rules :56–57 over `tx_redeemer_constr/1` | CLG-08 DO block verbatim idiom; FC05 `dispatch.clog:17–21`, FC06 `dispatch.clog:21–22` (my grep); relation real in the product tree (`src/cardalog/family_ports.ml:461`, `src/cardalog/fc06_dispatch_family.ml:114` — my grep); pre-lock attestation → pending-route noted (CLG-15, LIMITATIONS:40) ✓ |
| four alternative clauses of `escrow/1` (:82, :93, :105, :117) | LD-D1: "a solution accepts; no solution rejects… A later matching clause could still succeed"; authority CardaLog-boundary test list includes "alternative clauses"; CLG-08 "Alternative clauses are ordinary Prolog" ✓ |
| nested heads `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(initiation/2 \| active_escrow/4)))` | LOCK:10–17 structural copy, CLG-04, LD-D1 (context 0/3, Spending 1/2, Just 0/1; datum constructors from the imported datum module, CLG-15 last row) ✓ |
| bodies: `selected_cancel(Action), tx_signer(TxInfo, Initiator).` etc. — conjunction of imported/declared relations only | LOCK:18, CLG-06, CLG-08 ✓; `Action` singleton-in-body exactly as FC05 :22–23 and CU-005 precedent |
| ignores: `_Redeemer`, `_TxOutRef`, `_InitiatorAssets`, `_RecipientAssets`, plus `_Initiator` (clause 3) / `_Recipient` (clause 2) — each once per clause, none shared, none policy-relied-on (the unused party in each single-signature cancel clause genuinely carries no checked condition there; bundle ignores covered by LIMITATIONS:50) | CLG-05, LD-D1 ✓ |
| functor inventory (mechanical): `module/2, use_module/1, plutus/1, export_validator/1, traversal_bound/2, signatories_of/1, predicate/1, argument/4, determinism/2, deposit_tag/1, cancel_tag/1, complete_tag/1, selected_cancel/1, selected_complete/1, tx_redeemer_constr/1, tx_signer/2, script_context/3, spending_script/2, just/1, initiation/2, active_escrow/4` — nothing else; variables: `TxInfo, Initiator, Recipient, Action` + six named ignores | every functor LOCK-attested, LD-D3-sanctioned, CLG-08/FC05-attested, or an imported datum constructor; **no invented syntax**; no `field/3`/`datum_field/3`/`D.field`/`nth0` accessors (CLG-04 DON'T) ✓ |
| forbidden-form scan over all 70 code lines (`; ! -> \+ not( once( findall( forall( bagof( setof( assert( retract( call( =.. :: pred det nondet multi semidet` outside `:- determinism(…)` lines): **zero hits**; semicolons only inside `%` prose (:35, :79, :80) | CLG-08/11/12/15 ✓; no Mercury lines; no foreign spelling (no `PIC`, `DIM … AS`, `PaymentKeyHash('…')`, q `[`…`]` application); no embedded UPLC, no host-language imports (A7) ✓ |

Cross-language leakage: none. Naming (CLG-14): snake_case predicates/module, meaningful uppercase
variables, `name/arity` indicators everywhere. **Class 2: PASS.**

## 5. Idiomaticity (class 3) — **PASS** (round-1 idiom miss cured)

The round-1 sole idiom defect (CLG-08/CLG-09 dispatch not used) is gone: the file now *is* the
canonical idiom — FC05's tag-fact + `selected_*` dispatch transplanted verbatim in shape, CU-005's
directive block shape (the campaign's own locked-surface rendering of the FC05 Mercury declarations),
LOCK's head layout byte-structurally preserved, CLG-01-style comment model, and the LD-D1
no-clause-selects-the-tag rejection pattern matching CU-005's WITHDRAW treatment (:76–78). Reads
like the FC00–FC07 family. No layout/naming findings.

## 6. Honesty (class 4) — **PASS**

Every testable claim in the revised companions re-derived:

| Claim | Test | Result |
|---|---|---|
| Artifact :31–35 tag mapping + "(source declaration order, escrow.ak:29-33)" | source re-read :29–33 | ✓ true; presumption labelled as presumption (LIMITATIONS:41) |
| Round-1's false premise ("no redeemer relation… cannot be discriminated") | removed from artifact and LIMITATIONS (diff read); replaced by true statements | ✓ cured |
| LIMITATIONS:40 "attested only on the pre-lock example surface (FC05/FC06 dispatch)" | my grep: FC05 `dispatch.clog:6,20,21`, FC06 `dispatch.clog:6,21,22`; absent from LOCK (re-read, 20 lines) | ✓ true |
| LIMITATIONS:42 RecipientDeposit condition list (:30, :51–52, :53–54, :55–75, :80–85) | each traced to source lines | ✓ accurate |
| LIMITATIONS:45–47 signature-policy statements (initiation exact; either-party via alternative clauses; both-party complete) | clauses :82–128 vs source :101–104, :126–131, :156–161 | ✓ accurate, with widenings disclosed |
| LIMITATIONS:48 net relation "neither weaker nor stronger" + retraction of prior "fail-closed" | §3.2 witness re-test | ✓ accurate |
| LIMITATIONS:52 else-fail mapping; :53 imports; :54 module resolvability (`grep` precedent: neither module resolves in `src/cardalog/` — round-1 finding, unchanged) | source :166–168; :1–8; CLG-15 last row | ✓ accurate |
| VERIFICATION.md cardalog block (command, exit 1, `parse-rejected-route-prelock`, diagnostic) | my run: byte-identical 214-char diagnostic, exit 1; command form matches HARNESS.md route table (`cardalog check`; `parse` is not a cardalog subcommand) | ✓ **no fabricated or altered data**; round-1's truncation advisory (F-9) fixed |
| coverage.jsonl row (`artifact_sha256`, `parse_exit`, `diagnostic`, `parse_state`, `baseline_pin`, `revision: pilot-r1-revise`, `review: REVISE … round-2 re-review queued`) | my shasum/run/lock reads | ✓ consistent |
| Artifact :64 & LIMITATIONS:42 "FC05 WITHDRAW precedent" | `grep -rin withdraw examples/family/contracts/FC05-vault-claim-cancel/` → **exit 1, no match** (and none in `examples/family/contracts/` at all); the real precedent is CU-005 `.clog:76–78` — which is what round-1 C1.6 cited | **✗ misattributed name** → R2-F1, advisory only: the *behaviour* claimed ("has its tag fact but no clause selects it → always rejects") is true, the governing principle cited alongside it (LD-D1 no-solution-rejects) is authority-verbatim, and nothing about the source or the artifact is misrepresented. Not a class-4 trigger (no overstated fidelity claim, no missing limitation, no fake verification data) |

**Class 4: PASS** — one wrong cross-reference name (R2-F1), no dishonesty.

## 7. License / provenance (class 5) — **PASS**

Header :1–12 byte-identical to the round-1-verified block (diff touches nothing before :27; round 1
verified all twelve A1 tokens field-by-field against `catalogue-map.jsonl` CC-0017, `units.jsonl`,
`campaign.lock.json`, the corpus file hash and the repo LICENSE). Spot re-verification this session:
`unit-id`/`corpus-row` = ledger `unit_id`/`contract_id CC-0017 row_number 17`; `source-sha256` =
my shasum of the corpus file; `license: MIT` = row license = repo `LICENSE` (sha `8e789817…`
unchanged); `base-commit` = `campaign.lock.json`; `purpose: spending` = `escrow.ak:35–41` (A9).
`% reviewer: queued` (:12) is the uniform campaign state — all ten pilot `.clog` artifacts,
including round-1-revised CU-005/CU-041, carry `queued` (my grep); the controller fills it at
A11/A12 after this review, so it is correct-as-of-now, not a missing field. A8 not triggered
(MIT row of record; the `aiken.toml` Apache-2.0 lineage note is carried campaign item F-6, hashes
unchanged). **Class 5: PASS.**

## 8. Parse evidence (class 6) + A6 — **PASS**, reproduced; a6_confirmed true

My run (§10 check 3–5, §11 transcript), from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cardalog check examples/…/CU-017-….clog; echo EXIT=$?
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog:14:59-14:59: invalid character '['
EXIT=1
$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo EXIT=$?
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1
$ _build/install/default/bin/cardalog plan examples/…/CU-017-….clog
cardalog plan: CLOG-LC2-E-PARSE: …:14:59-14:59: invalid character '['   (PLAN_EXIT=1)
```

- The first line matches the ask's recorded state, VERIFICATION.md:28 (**byte-identical**, python
  comparison: `mine == rec → True`, 214 chars) and the coverage row's `diagnostic` — the round-1
  truncation is gone.
- The fixture line is identical to HARNESS.md's baseline evidence and
  `campaign.lock.json:route_baseline_observation.per_language_baseline.cardalog`
  (`CLOG-LC2-E-PARSE ... 1:33 invalid character '['`).
- Failing-token attribution re-verified mechanically: artifact :14 is
  `:- module(cu017_cardano_foundation_template_escrow_aiken, [escrow/1]).` and its first `[` is at
  column 59 (python) — LOCK's own `module/2` export-list bracket, the same token that sinks the
  locked fixture at 1:33. The route dies at :14 and never reaches the body, so none of §4's
  inventory is implicated by the rejection.

**A6 limb (a)** — every locked-surface form authority-sanctioned: §4's inventory, form by form
(LOCK-attested skeleton/heads/bodies; LD-D3-verbatim directives; CLG-08/FC05/FC06-attested tag
dispatch; LD-D1/boundary-test-sanctioned alternative clauses; CLG-15-sanctioned `*_datum_v1`
import). Rubric §5's bar — "Never credit an artifact whose rejection stems from an unsanctioned
construct" — is met: the rejected construct is the locked fixture's own.
**A6 limb (b)** — failure reproduced (above) and logged (VERIFICATION.md:25–28 at the baseline pin,
with the state law stated at :5–7; coverage row `parse_exit: 1`, `parse_state:
parse-rejected-route-prelock`, `gate_verdict: OK`). **a6_confirmed: true.**
**parse_clean_confirmed: false** (exit 1) → coverage is `accepted-pending-route`, per the ask's
verdict law and rubric §5; A3 sanction judged by authority, not by route behaviour.

## 9. Findings (all advisory — no verdict impact; nothing reopens the artifact)

- **R2-F1 (advisory, artifact comment :64 + LIMITATIONS:42):** "FC05 WITHDRAW precedent" is
  misattributed — WITHDRAW appears nowhere in FC05 or in `examples/family/contracts/` at all (my
  grep, exit 1); the tag-fact-without-clause precedent is the sibling pilot CU-005 `.clog:76–78`
  (exactly what round-1 C1.6 cited). The claimed behaviour and the LD-D1 principle are true; only
  the example name is wrong. Controller may fix the two strings at the next touch of this unit
  (cosmetic; no re-review needed — a name swap changes no policy, form, or evidence).
- **R2-F2 (advisory, artifact comment :31):** "Tag-only EscrowRedeemer" is loose — the source's
  `RecipientDeposit` carries a payload (`escrow.ak:30`), as the same sentence's brackets and
  LIMITATIONS:42 correctly disclose; it is the artifact's *treatment* that is tag-only. Phrasing
  nit; no claim is falsified.
- **R2-F3 (observation, artifact :22):** the comment em-dash (U+2014) is non-ASCII — present already
  in the round-1 bytes (verified via `git show`), and the canonical model comment FC05
  `dispatch.clog:1` uses the same character; no charset rule exists in the cardalog section. Round
  1's "all ASCII" scan statement was imprecise; its class-2 conclusion stands unchanged.
- **R2-F4 (carried, controller-side, = round-1 F-5/C6):** lane token divergence persists —
  artifact :11 `pilot-cc-0017-cardalog` vs coverage row `pilot-cu-017-cardalog`; systemic
  campaign-wide, explicitly not a per-artifact revise item.
- **R2-F5 (observation):** `deposit_tag/1` is declared and defined but never called — intentional
  and documented (LIMITATIONS:42; CU-005's `withdraw_tag(1)` does the same). LD-D2's located-error
  list (unknown/duplicate/unused/contradictory) governs *traversal bounds*, not relations, so no
  authority error applies; noted for the future checker's lint design.
- **Carried campaign items unchanged (controller-side):** F-6 (aiken.toml Apache-2.0 lineage —
  hashes re-verified unchanged), F-7 (vodka helpers not vendored; my source trace of
  `one_of_keys_signed`/`all_key_signed`/`value_geq`/`get_all_value_to`/`inputs_at`/`outputs_at`/
  `from_asset_list`/`merge`/`address_pub_key` rests, as in round 1, on names, the source's own
  comments :45–49/:77–79/:88–94/:135–137, and the corpus tests — STATUS.md carries the re-verify item).
- **Controller actions after this ACCEPT (A11/A12):** set the coverage row to
  `accepted-pending-route` with this review's identity, fill artifact :12 `% reviewer:` per the
  campaign convention, and append the verdict to `review-log.jsonl`. Re-verify at the wave
  integration gate (HARNESS.md A6 law).

## 10. Checks I ran (this session, in order)

1. `ls` of the round-1 dossier and the unit dir; Read round-1 `REVIEW.md` (233 lines) and `SHA256SUMS` in full.
2. `shasum -a 256` artifact (→ `a6b71a00…` = ask = coverage row), `wc -l -c` (128/5291), `shasum` corpus `escrow.ak` (→ `b18ccbec…`); Read artifact (128 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
3. **The gate the ask names:** `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog` → exit 1, diagnostic as §8/§11.
4. Baseline: `… cardalog check test/family/locked_fc01/family_vesting_claim.clog` → exit 1, `1:33-1:33: invalid character '['`; extra route evidence `… cardalog plan <artifact>` → exit 1, identical diagnostic.
5. Read in full: `REVIEW-RUBRIC.md`, LOCK `.clog` (20 lines), `sections/cardalog.md` (CLG-01…CLG-15), FC05 `dispatch.clog`+`claim.clog`, source `escrow.ak` (169 lines); HARNESS.md :25–80 (route table, A6 caveat, baseline evidence).
6. Git evidence: `git log`/`git status --porcelain` on the unit dir (clean; revise committed at `2a316f449`); `git show be17e1b92:<artifact> | shasum -a 256` → `352f8a21…` (= round-1 pin); `git diff be17e1b92 2a316f449` for the `.clog` (read in full) and `LIMITATIONS.md` (read in full); `git show --stat 2a316f449` on the unit dir.
7. Authority digests: `shasum -a 256` of LOCK, Phase 8 HTML, cardalog.md, rubric, HARNESS, FC05 dispatch/claim, CU-005 `.clog`, campaign.lock.json, coverage.jsonl, review-log.jsonl, catalogue-map.jsonl, units.jsonl, SOURCE/LIMITATIONS/VERIFICATION, aiken.toml, repo LICENSE — compared against round-1 SHA256SUMS and campaign.lock fields (all match except the three controller-updated ledgers/companions and CU-005, each explained in §1).
8. Mechanical artifact scan (python): tabs/CR/non-ASCII/trailing-ws/line-length; :14 first-`[` column attribution (= 59); forbidden-form regex over all code lines (zero hits); directive inventory (:14–20, :36–50); functor + variable inventories; clause-head positions (:82, :93, :105, :117); fact/rule positions ground-truthed with `grep -n` (facts :52–54, dispatch :56–57 — my first scan print had a self-inflicted off-by-one, corrected against `grep -n` and a tail hexdump: file ends `…Recipient).\n`, 128 lines).
9. Phase 8 authority: python tag-strip → `/tmp/phase8-r2.txt`; read LD-D1 clause-form block, LD-D3 directive block (verbatim forms), LD-D4/FAM-2, "CardaLog boundary"/"plan evidence" definition-of-done rows (incl. "alternative clauses").
10. Source-side: `grep -n "[0-9]" escrow.ak` → none; `grep -in "valid|interval|time" escrow.ak` → only :35; redeemer declaration order :29–33; either/both-signature helpers :126–131/:156–161.
11. Precedent/implementation greps: `tx_redeemer_constr` in FC0*/cardalog (FC05:6,20,21; FC06:6,21,22) and `src/cardalog/` (family_ports.ml:461; fc06_dispatch_family.ml:114,227,236,242); `withdraw` in FC05 dir and all `examples/family/contracts/` → exit 1 both (R2-F1); CU-005 `.clog:30–130` read (directive shape + WITHDRAW precedent :76–78); `% reviewer:` grep over all ten pilot `.clog` files (all `queued`); `grep -nE "column|line length|72" sections/cardalog.md` → exit 1.
12. Ledgers read-only: coverage.jsonl CU-017/cardalog row (all fields vs my measurements); review-log.jsonl CU-017 rows (round-1 cardalog REVISE recorded with a6_confirmed true and matching dossier path/first-finding); campaign.lock.json (base commit, `route_baseline_observation.per_language_baseline.cardalog`, `locked_fixture_digests`, `phase8_authority_digest`); catalogue-map.jsonl CC-0017; units.jsonl CU-017.
13. Diagnostic fidelity: python capture of my `cardalog check` output vs VERIFICATION.md's recorded line → exact match, both 214 chars.
14. `ls -la _build/install/default/bin/cardalog` (symlink → `_build/default/src/cardalog/cardalog_main.exe`, Sep 13 23:07 — pre-existing; **I did not build**).
15. `mkdir -p` this dossier; wrote `REVIEW.md` + `SHA256SUMS` (my only writes).

## 11. Reproduced parse transcript (my run, this session)

```
$ cd /Users/angerman/Projects/zw3rk/cabol
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog; echo "EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog:14:59-14:59: invalid character '['
EXIT=1

$ _build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog; echo "EXIT=$?"
cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['
EXIT=1

$ _build/install/default/bin/cardalog plan examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog; echo "PLAN_EXIT=$?"
cardalog plan: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-017-cardano-foundation-template-escrow-aiken/CU-017-cardano-foundation-template-escrow-aiken.clog:14:59-14:59: invalid character '['
PLAN_EXIT=1
```

No `dune build`, no `make`, no compiler invocation of any kind; no corpus code executed.

## 12. What I did NOT check

- **No build / no binary-freshness proof** (ask law): the installed binary is the pre-existing
  Sep-13 build; I did not verify it is byte-current with `src/cardalog/` at HEAD (same caveat
  round 1 recorded; the executable ran and reproduced every recorded observation).
- **No semantic evaluation**: `cardalog eval`/`compile`/`cost` cannot pass the same parse rejection;
  all acceptance behaviour (§3.2 witnesses) is derived by reading, not execution.
- **Constr index order not verified against a compiled blueprint** (none exists in the snapshot);
  the 0/1/2 presumption is recorded as a presumption (LIMITATIONS:41) and re-verifies at the wave
  integration gate.
- **`escrow_datum_v1`'s real shape remains unknowable at base** (constructor names/arities
  `initiation/2`, `active_escrow/4`; pkh typing of party fields) — lane presumption, recorded,
  unchanged from round 1; no checker validated the head.
- **Vodka helper implementations not read** (not vendored — carried F-7).
- **Corpus test suite** (`tests/escrow.ak`, 445 lines) not re-read this session; round 1's
  corroborating reads (:94–95 signer flags, :235–241 deposit case) were relied on only where §3
  restates them, and the file hash (`12df2873…` in round-1 sums) pins what was read.
- **The other four CU-017 artifacts** (`.abas`, `.cabol`, `.karda`, `.pascard`) — out of scope;
  their LIMITATIONS sections were read only as this unit's shared companion file; their own
  round-2 reviewers judge them.
- **Ledger fields beyond the CU-017 rows quoted**, the T-13 mechanical gate script, `STATUS.md`,
  the migration dossier and the pre-existing `migration-ledger.json` working-tree change — untouched/unread.
- **The revise lane's self-report** — not requested, not reconstructed (bias control).

## 13. Verdict

**ACCEPT**, coverage **`accepted-pending-route`** (a6_confirmed true; route rejects on LOCK's own
export-list bracket, reproduced + logged). All round-1 corrections verified applied in the revised
bytes (C1.1–C1.7, C3, C4 via C1.5(a), C5, F-8; F-9 fixed controller-side); six classes re-scored:
fidelity PASS, surface legality PASS, idiomaticity PASS, honesty PASS, license/provenance PASS,
parse evidence PASS. Findings R2-F1…R2-F5 are advisory only (§9). Final round for this artifact
(plan L-5); it passes. Controller: A11/A12 as listed in §9, plus the carried C6/F-6/F-7 items.
