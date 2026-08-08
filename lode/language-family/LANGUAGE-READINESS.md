# Language readiness matrix (living)

**Updated:** 2026-08-08 (canonical syntax + first typed foundations; residual bars remain closed)
**Full DoD:** see [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md).  
**Goal (full):** [`GOAL-FOUR-LANGUAGES-COMPLETE.md`](./GOAL-FOUR-LANGUAGES-COMPLETE.md)  
**Goal (MVP, already closed):** [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md)

Legend: `open` | `partial` | `done` | `narrowed` | `blocked`

> **Scope warning:** “full completion” below is the historical
> `GOAL-FOUR-LANGUAGES-COMPLETE` residual/product evidence boundary. It does
> **not** mean that the four source languages yet satisfy their dossier
> identities. The active identity programme requires each canonical flagship
> to enter through the language's normal located parser, typed domain IR, and
> shared backend. Those gates remain open and are tracked here separately.

**Goal-complete rule (§5):** every §3 MVP row (PASC-0…3, ABAS-0…2,
CLOG-0…2, KARD-0…2, CABOL family C01 + Class A + agreement) must be
`done` or `narrowed` with evidence — no silent open/partial leftovers.

## Source-language identity programme (active)

Baseline review: 2026-08-08. Goal prompt:
[`GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md`](./GOAL-PROMPT-FOUR-LANGUAGE-IDENTITY-2026-08-08.md).

| Language | Status | Integrated identity evidence | Still required for identity completion |
|----------|--------|-----------------|----------------------------------------|
| **PasCard** | **partial** | Public compilation is parse-first; legacy aliases and canonical `Context...` calls construct the same explicit Cardano predicate AST and normal lower plan. Canonical Wirth syntax now covers scalar declarations/statements, `if`, `case ... of`, pure functions/calls, and an exact/idempotent formatter; **339/339** plus examples | A truthful located/Z/typed P3 path requires the proposed parallel `Surface_ast` + `Pascore` API because the legacy AST has already erased spans and declaration/type facts; approval pending. Bounded Pascal collections and native flagship maps/costs remain open |
| **AdaBasic** | **partial** | Located case-insensitive structured syntax feeds nominal enums/records/bounded lists and typed pure functions in BasicCore. A pure language-owned evaluator covers persistent variables, branches, `SELECT CASE`, calls, bounded recursion, exact injection, and deterministic traces; canonical `SIGNER_PRESENT` is typed over bounded `LIST OF PaymentKeyHash`; **6/6 signer + 12/12 evaluator + 254/254 legacy**, plus 9 examples | Body-aware bounded iteration and typed Cardano context operations; normal BasicCore residual lowering; native flagships, real maps, and costs |
| **CardaLog** | **partial** | Located typed Horn syntax feeds a checked resolver and finite planner with deterministic SCCs/strata, source-goal scheduling, and exact Z bounds. Normal source facts have explicit Set/Bag admission and stable row identity; a typed `tx_signatory` extensional relation preserves ledger fixture provenance; **12/12 signatory + 12/12 catalog + 25/25 planner + 33/33 checked + 174/174 legacy**, plus 8 examples | Execute scheduled positive rules with proof/determinism evidence; bounded aggregates and native residual flagships; maps/costs. Negation, recursion, and derived Bag semantics remain deliberately fail-closed |
| **Karda** | **partial** | Located K/APL expressions feed named-axis typed Array IR and immutable reference semantics. FC03 has a strict source-to-IR residual bridge; output selection preserves every raw row and performs tag selection/sum/threshold in UPLC. Canonical `lovelace'`, nominal Lovelace/PosixTime scalars, validity projections, and strict scalar comparison are covered by reference-vs-IR differentials; **8/8 FC01 scalar + 14/14 Array IR + 10/10 output mask + 6/6 output residual + 11/11 FC03 residual + 33/33 reference + 215/215 legacy** | Compose the scalar/output foundations into a canonical FC01 residual plan; live ScriptContext decoding, optional validity endpoints, native flagship portfolio, audit-normal maps, and measured costs remain open |

Combined controller gate after these integrations: backend **46/46**, PasCard
**339/339** plus examples, AdaBasic **6/6 signer + 12/12 evaluator + 254/254
legacy** plus 9 examples, CardaLog **12/12 signatory + 12/12 catalog +
25/25 planner + 33/33 checked + 174/174 legacy** plus 8 examples, Karda
**8/8 FC01 scalar + 14/14 Array IR + 10/10 output mask + 6/6 output
residual + 11/11 FC03 residual + 33/33 reference + 215/215 legacy**, family
portfolio **13/13**, and C01 agreement **16/16** (`pass=5 fail=0`).

---

## Substrate

| Bar | Status | Evidence | Residual / narrow |
|-----|--------|----------|-------------------|
| **S-SC** ScriptContext fixture Data → host views | **done** | `Sc_fixture` materializes Spending (+ Minting) host views from fixture Data; **Just VestingDatum** in ScriptInfo; deadline/beneficiary roundtrip ≡ `Host_codec` product Constr 0; FEs use `No_fields` / no TSelect | **Narrow residual (not S-SC bar):** full V3 ScriptContext **CEK Data decode** of live chain TxInfo (richer fields, multi-input) is **out of MVP** — see §Narrow residuals |
| **S-BE009** residual growth | **done** | Claimed showcases call `Eval_reference.evaluate_validator`: PasCard C01/C06 live SC; **AdaBasic** C01 SC + EVALUATE (`Surface.eval_c01_sc_fixture` / `Basic_ir.evaluate_program`); **CardaLog** recovery-vault accept unit + reject Failure; **Karda** library residual accept/reject; CABOL family C01 via `test/family/test_c01_agreement`. Residuals: PEq/PLt/PLte/PAdd, Force/Delay, ifThenElse | **Narrow residual:** public BE-009 suite completeness / unclaimed IR classes still grow outside this goal |
| **S-036** C01 agreement PasCard↔CABOL | **done** | `test/family/test_c01_agreement.ml` — both sides **Eval_reference** (accept unit + deadline reject Failure); Class A on family fixtures; `m4/scripts/c01-agreement.sh` **pass=5** (executes OUnit, not name-echo); teaching vectors doc | **Narrow residual:** same *binary* ScriptContext Data CEK inputs (NR-SC-DATA-CEK); today shared teaching constants + Sc_fixture flat inject |
| **S-032** Class A family set | **done** | Dedicated family C00–C06 + `c01_vesting_reject`; Class A harness **8/8** backend≡legacy | Deeper SC-backed policy bodies = future corpus, not Class A identity bar |
| **S-COST** product labeling | **done** | Product-track examples with missing envelopes labeled **uncosted** / not deployment-ready (`c04_*`, threshold host, readiness notes) | Pinned cost envelopes = later M5; not required for MVP “labeled” bar |

## PasCard (product) — dossier PASC-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **PASC-0** syntax/grammar | **done** | Menhir primary (`lexer.mll`/`parser.mly`) + RD fallback; units/types/spending; `require` (eq/ne/lt/le/gt/ge/between/and-chain); multi-line `case`/`if`; pretty; parse/error corpus **≥40**; `make test-pascard` **166 OK** | Full ISO Pascal **out of scope**; Constr **field extract in CPS** → §Narrow residuals |
| **PASC-1** types/schemas | **done** | enum/variant/record; schema header + fingerprint lock (KERN-007a); `Host_codec` Constr 0 encode/decode; SC inject `deadline` alias; Constr-style `when Tag` as **tag index** (no TSelect) | Nested Constr **payload field projection in CEK/CPS** → §Narrow residuals; ADR-038 full surface later |
| **PASC-2** PasCore scalar control | **done** | If/Seq/Require/Let; pure+block `function`; Call/Call_stmt; residual Var/Bool 0/1; `Host_eval`; definite-assignment (`assign.ml`) | Nested recursion / multi-path merge edge cases deferred (not MVP blockers) |
| **PASC-3** C01+C06 + SC eval | **done** | **C01** live SC accept+reject (redeemer/deadline/lovelace); **C06** live `c06_live_sc` + surface `c06_mint_sc`: accept unit + **reject Failure** via `c06_mint_reject_redeemer_fixture` / `c06_mint_reject_lovelace_fixture` + `eval_with_sc_fixture`; SC and-chain + deadline alias; **166 OK** | **Narrow residual:** full SC **Data field decode into CPS** (still **flat inject** via `with_sc_fixture`) — honest MVP path per goal §0 item 3 “or equivalent pre-decoded host view” |
| **PASC-4** bounded collections | **done** (MVP) / residual **narrowed** | Host `Bound_coll` + surface `bound`/`require-len`/`list`/`threshold`; injects `present`+`_len`; examples `c04_list_threshold` / threshold host **uncosted** | **Narrowed:** on-chain CPS bounded loops / list fold + cost formula not shipped |
| **PASC-5** purposes/artifacts | **narrowed** | **All six purposes** Menhir parse+compile; redeemer+schema headers | Source maps/blueprint/full CLI dossier/LSP **deferred** (written deferral for this goal) |
| **PASC-6** audit preview | **narrowed** | — | Negative/fuzz corpus + version freeze **deferred** (audit prep; not MVP gate) |

## AdaBasic (prototype) — ABAS-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **ABAS-0** surface grammar | **done** | PROGRAM/DIM/REQUIRE/ACCEPT/REJECT; multi-line IF; multi-line **EVALUATE WHEN/OTHER**; TYPE ENUM; pretty+round-trip (emits TYPE ENUM); WHEN OTHER/INT scrutinee; located errors; **29 OK** | Menhir optional (RD surface sufficient for prototype) |
| **ABAS-1** typing/explain | **done** | `Basic_types` enum table + Dim checks; IR `explain` walks Require/IF/EVALUATE to ACCEPT/REJECT lines | Full surface typing of every keyword form **narrow residual** for prototype |
| **ABAS-2** vesting UPLC+eval | **done** | C01 SC fixture + C01 EVALUATE: UPLC artifacts with **`source_map_v3` Some**; **BE-009** `Eval_reference.evaluate_validator` accept unit + reject Failure (`test_c01_sc_fixture_accept_reject`, `test_c01_evaluate_be009_observational`) | Host fold remains teaching aid; observational path is Eval_reference on compiled UPLC |
| **ABAS-3+** | **narrowed** | — | Optional in goal; skipped with explicit narrow |

## CardaLog (prototype) — CLOG-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **CLOG-0** finite interpreter | **done** | RelCore + Facts host; `explain_goal` tree | Rich surface syntax deferred (prototype IR path) |
| **CLOG-1** modes/det | **done** | `check_mode` Det/SemiDet + tests | Out-mode completeness deferred |
| **CLOG-2** RelCore CPS MVP | **done** | recovery-vault accept unit + reject Failure via **Eval_reference**; reject UPLC carries error term; **19 OK**; no unbounded Prolog in UPLC | Extensional SC relations deferred |
| **CLOG-3+** | **narrowed** | — | Aggregates/negation preferred but not required; explicit skip |

## Karda (prototype) — KARD-*

| WP | Status | Evidence | Residual / narrow |
|----|--------|----------|-------------------|
| **KARD-0** types/ops host | **done** | table + `array_core` map/filter/reduce/group host | Dedicated surface language/formatter deferred (host package API) |
| **KARD-1** Value/keyed | **done** | Kernel.Value multi-asset keyed lookup path in package | |
| **KARD-2** ArrayCore CPS MVP | **narrowed** | Cost miss → **Karda-as-library**; host bulk → scalar residual UPLC; embedding spike **Eval_reference** accept unit / reject Failure; [`KARD-2-LIBRARY-EXIT.md`](./karda/KARD-2-LIBRARY-EXIT.md); **23 OK** | Costed UPLC bulk kernels not shipped (deliberate library exit) |
| **KARD-3+** / library exit | **narrowed** | Library exit documented (honest cost miss) | Product FE not claimed |

## CABOL family

| Bar | Status | Evidence | Residual / narrow |
|-----|--------|----------|-------------------|
| Dedicated C01–C06 fixtures | **done** | `test/family/cabol/` C00–C06 + **`c01_vesting_reject.cabol`** host IF bodies | Richer SC redeemer shared vectors = future corpus |
| Class A on dedicated set | **done** | Class A **8/8** (incl. C01 reject ~370 B) | |
| C01 vs PasCard agreement | **done** | `test/family/test_c01_agreement.ml` (7 observational cases); script **pass=5**; Class A + executed PasCard/AdaBasic subsets | Same *binary* SC Data CEK inputs → NR-SC-DATA-CEK |

---

## Narrow residuals — MVP closed them; **full-completion reopens**

**Authority for full dossier DoD:** [`FOUR-COMPLETE-STATUS.md`](./FOUR-COMPLETE-STATUS.md)
(W12: some PASC WPs `done` with evidence; ABAS/CLOG/KARD bulk still open).  
**MVP goal** (`GOAL-LANGUAGES-AMBITIOUS.md`) may treat rows above as
`done`/`narrowed`. **GOAL-FOUR-LANGUAGES-COMPLETE** forbids treating the
following as end states without evidence:

| ID | Residual | Full-completion status (W12) | Close when |
|----|----------|------------------------------|------------|
| **NR-CONSTR-CEK** | Constr payload field projection in CEK | **closed (full goal)** — residual Constr field + W15 surface when-bind residual lower | — |
| **NR-SC-DATA-CEK** | ScriptContext Data CEK field use | **closed (full goal)** — residual multi-axis C01/C06 + family residual suite; product CABOL host-IF is parallel teaching path | — |
| **NR-PASC-ART** | maps/blueprint/CLI/cost | **closed (full goal)** — pluc double-CBOR hex + `pluc-exunits` cost_report | — |
| **NR-BULK-UPLC** | on-chain list fold / ArrayCore bulk | **closed (full goal)** under measured residual emission: list-walk + Constr-row table residual CEK + pluc costs (not unbounded recursive table kernels) | — |

---

## Goal status

### Ambitious MVP (`GOAL-LANGUAGES-AMBITIOUS.md`)

| Check | State |
|-------|-------|
| Smokes / M3 / frontends-alone as “done”? | **Forbidden** — not used |
| PASC-0…3 | **done** MVP (full-goal NR table is separate; see below) |
| PASC-4…5 | **done** MVP / **narrowed** artifacts for MVP only |
| ABAS-0…2 | **done** MVP |
| CLOG-0…2 | **done** MVP |
| KARD-0…2 | **done** MVP / **narrowed** library exit (**not** full-goal KARD-2 alone) |
| CABOL family + Class A + C01 agreement | **done** MVP |
| Ambitious MVP goal complete? | **yes** (2026-08-06) |

### Historical residual/full-WP completion (`GOAL-FOUR-LANGUAGES-COMPLETE.md`)

| Check | State |
|-------|-------|
| Every §3 WP full DoD `done`? | **yes** — see `FOUR-COMPLETE-STATUS.md` (W16 KARD-4/5 worktree close) |
| NR-SC-DATA-CEK / NR-CONSTR-CEK / NR-PASC-ART | **closed** under residual bars |
| NR-BULK-UPLC / KARD-4 real fusion maps | **closed** — `source_map_locs = Some (fusion_source_map_locs …)` on worktree tip `c2091a2e` |
| Anti-early-exit | verification ready |
| Source-language identity complete? | **no** — see the active identity table above |

Evidence snapshot (full-completion W15): pascard **230** / adabasic **138** /
cardalog **106** / karda **125**; Class A **8/8**; c01 residual suite;
**40** lane waves glm-lane W6–W15.

## Process law (do not regress)

Controller coordinates only for FE: bounded WORK ORDER → implementation
workhorse in `cabol-{pascard,adabasic,karda,cardalog}` → lane review/tests →
controller cherry-pick. **Never** implement FE packages in controller cwd.
Full text: project `Agents.md` + `GOAL-LANGUAGES-AMBITIOUS.md` §4.
2026-08-06: in-controller PasCard DIY = process failure. The active identity
programme uses user-authorized Copilot Luna after GLM transport repeatedly
returned empty/no-delta; this changes the workhorse, not the isolated-worktree
or senior-review law. GLM dispatch helpers remain available at
`m4/scripts/dispatch-four-glm.sh` and `dispatch-four-glm-short.sh`.

## Session log

- 2026-08-06: Matrix initialized.
- 2026-08-06: S-SC `Sc_fixture` + PasCard C01 SC eval; dedicated family C00–C06 Class A; AdaBasic `Surface` parser; Karda library-exit narrow doc.
- 2026-08-06 (later): PasCard PASC-0/1/3 slice — schema header, require-le / if-eq-accept, Pretty module, ≥40 error corpus, surface C01+C06 SC eval tests; `make test-pascard` 103 OK (`pascard-mvp.log`).
- 2026-08-06 (later): AdaBasic ABAS-0/2 — IF surface, REQUIRE >=/=, pretty, error corpus, `c01_from_sc_fixture`; `make test-adabasic` 22 OK.
- 2026-08-06 (later): CardaLog CLOG-2 recovery-vault policy fixture + compile/explain; 18 OK. Karda 21 OK (library-exit remains).
- 2026-08-06 (later): PasCard multi-line `case`/`if-eq|lt|le` blocks + located errors; `c01_case_redeemer` SC accept/reject; family C01 real host IF body; test-pascard 108 OK.
- 2026-08-06 (later): PASC-1 type enum + require-schema-lock fingerprint; c03_schema_lock example; test-pascard **113 OK**.
- 2026-08-06 (later): PASC-2 `Host_eval`; PASC-3 live SC fixtures with residual fixture Vars (accept+reject); test-pascard **118 OK**.
- 2026-08-06 (later): PASC-0 Menhir primary path (`lexer.mll`/`parser.mly`) + RD fallback; parity tests; test-pascard **121 OK**.
- 2026-08-06 (later): Family C01 reject fixture + Class A 8/8; `c01-agreement.sh` S-036 accept/reject evidence; pascard-mvp.log 121 OK.
- 2026-08-06 (later): PASC-1 record types (`type Name record …`) + fingerprint API; test-pascard **124 OK**.
- 2026-08-06 (later): PASC-1 variant types (`type Name variant …`) + c01_variant_action SC eval; test-pascard **127 OK**.
- 2026-08-06 (later): PASC-2 pure `function`/`add`/`call` + residual PAdd; c01_function_threshold; test-pascard **130 OK**.
- 2026-08-06 (later): Menhir function headers + let=expr; lexer hex/keyword fix for `add`/`call`; test-pascard **131 OK**.
- 2026-08-06 (later): PASC-2 multi-stmt block functions + statement call; c01_block_function; test-pascard **133 OK**.
- 2026-08-06 (later): Menhir block `function…end-function` (body-stream Fun items; no header S/R); test-pascard **134 OK**.
- 2026-08-06 (later): Nested if/case inside Menhir block functions; leading newline before program; test-pascard **136 OK**.
- 2026-08-06 (later): PASC-2 definite-assignment analysis (`assign.ml`, wired in `Lower.to_cps`); test-pascard **140 OK**.
- 2026-08-06 (later): PASC-1 Constr-style `when Claim` tag-index resolve (host, no TSelect); c01_variant_action; test-pascard **142 OK**.
- 2026-08-06 (later): PASC-1 **`Host_codec`** schema product Data (Constr 0) encode/decode roundtrip, missing/arity errors, inject_lets + host/BE-009; test-pascard **147 OK** (`pascard-mvp.log`).
- 2026-08-06 (later): S-036 shared C01 teaching vectors + `c01_reject_deadline`/`lovelace` fixtures; agreement pass=4; test-pascard **150 OK**.
- 2026-08-06 (later): S-SC embed **Just VestingDatum** in Spending ScriptInfo; decode recovers deadline/beneficiary; Host_codec layout agreement; test-pascard **151 OK**.
- 2026-08-06 (later): PASC-4 **`Bound_coll`** host bounded lists + threshold-treasury residual; Data→c01 eval path; test-pascard **153 OK**; example `c04_threshold_host` labeled uncosted.
- 2026-08-06 (later): PASC-0 Menhir **nested if in case arms** + **variant/enum exhaustiveness**; Menhir-only examples+fixtures corpus; test-pascard **156 OK**.
- 2026-08-06 (later): ABAS-0 multi-line **IF … THEN / ELSE / END IF** surface; test-adabasic **23 OK**.
- 2026-08-06 (later): PASC-0/1/2 **`Ne`/`require-ne`/`if-ne`**, bool operands, **`when Claim(amount)`** payload surface (tag match; bind host-doc); example `c01_payload_when`; test-pascard **159 OK**.
- 2026-08-06 (later): residual **Var/Bool PEq** via 0/1 int encoding; Menhir **six purposes** compile; test-pascard **160 OK**.
- 2026-08-06 (later): PASC-4 surface **`bound`/`require-len`/`threshold … of …`**; RD case exhaustiveness parity; test-pascard **161 OK**.
- 2026-08-06 (later): PASC-4 **`list name v1 v2…`** surface (host fold vs bound; injects `name_len`+`present`); example `c04_list_threshold`; test-pascard **162 OK**.
- 2026-08-06 (later): PASC-0 **`require … and require …`** chains (Menhir+RD); Seq flatten in lower; SC fixture and-chain residual; example `c01_require_and`; test-pascard **163 OK**.
- 2026-08-06 (later): PASC-0 **`require-gt/ge` + `if-gt/ge`** (desugar to flipped Lt/Le); error corpus bound/list/threshold; example `c01_require_gt`; test-pascard **164 OK**.
- 2026-08-06 (later): PASC-0 **`require-between lo x hi`**; SC `deadline` alias (=deadline_ms) for Host_codec field names; parse.mli refreshed; example `c01_require_between`; test-pascard **166 OK**.
- 2026-08-06 (later): **Process fix** — encoded controller≠FE / GLM worktree law in `Agents.md`, GOAL-LANGUAGES-AMBITIOUS §4, GOAL-PROGRAMME-FULL; remaining FE via WORK ORDER to `cabol-pascard` (no more controller DIY surface).
- 2026-08-06 (later): **Four concurrent GLM lanes** dispatched (ABAS/KARD/CLOG/PASC) via `m4/scripts/dispatch-four-glm.sh`; controller supervises only.
- 2026-08-06 (later): Worktrees merged to controller HEAD; **four GLM lanes re-dispatched** (PASC/ABAS/KARD/CLOG); controller gates refreshed (pascard **166 OK**, Class A **8/8**, protos 23/18/21).
- 2026-08-06 (later): **Harvested multi-lane residuals** — PasCard `c01_deadline_alias` SC residual (**166 OK**); CardaLog vault reject error-term (**19 OK**); Karda library embedding spike (**23 OK**); merged family/*-dev.
- 2026-08-06 (later): **AdaBasic multi-line EVALUATE** merged (**25 OK**); all four FE residual slices harvested (PASC 166 / ABAS 25 / CLOG 19 / KARD 23).
- 2026-08-06 (later): PasCard CLI gate skip for SC-residual examples (`505de5b5` merge); **readiness finalization** — every MVP row `done` or explicit `narrowed`; Constr CEK + full SC Data CEK recorded as **NR-CONSTR-CEK** / **NR-SC-DATA-CEK**.
- 2026-08-06 (later): Harvest AdaBasic `8b53cdba` EVALUATE pretty round-trip + arm tests (**28 OK**); verification re-run: pascard 166 / adabasic 28 / cardalog 19 / karda 23; Class A 8/8; c01-agreement pass=4.
- 2026-08-06 (skeptic fix): **ABAS-2 BE-009** — `evaluate_program` / `eval_c01_sc_fixture` + `source_map_v3`; tests observational accept/reject (**29 OK**). **S-036** — `test/family/test_c01_agreement.ml` Eval_reference both sides; `c01-agreement.sh` executes OUnit (**pass=5**). CardaLog vault + Karda embedding **Eval_reference**. Readiness rows re-evidenced honestly.
- 2026-08-06 (skeptic fix): **PASC-3 C06 reject** — `c06_mint_reject_redeemer_fixture` + `c06_mint_reject_lovelace_fixture`; live `c06_live_sc` + surface `c06_mint_sc` BE-009 Failure; readiness footer **29 / pass=5**.

## FE LSP (DEF-022 / G5) — multi-year deferral

**Status (2026-08-07):** **deferred** — not product residual bar.

| Language | LSP |
|----------|-----|
| CABOL `.cabol` | **shipped** (`cabol-lsp`) |
| PasCard / AdaBasic / Karda / CardaLog | **absent** — no FE language server this year |

Reopen only under a dedicated tooling goal. Do not claim FE IDE parity.

## W5-027 PasCard / FE LSP — explicit multi-year deferral (Wave 5)

**Status (2026-08-07):** **wontfix / deferred** for product residual + spirit wave gating.

| Claim | Reality |
|-------|---------|
| CABOL `.cabol` LSP | **shipped** (`make lsp` / `cabol-lsp`) |
| PasCard LSP beachhead (parse + hover/completion) | **not shipped** this wave |
| AdaBasic / Karda / CardaLog LSP | **absent** |

**Forbidden claims:** FE IDE parity, “PasCard has LSP”, multi-language language servers.

Reopen only under a dedicated tooling goal with W5-027 skeleton scope. Spirit/ergonomics work proceeds via CLI diagnostics + residual honesty labels.
