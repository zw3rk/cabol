# Language readiness matrix (living)

**Updated:** 2026-08-06 (ambitious goal drive)  
**Goal:** [`GOAL-LANGUAGES-AMBITIOUS.md`](./GOAL-LANGUAGES-AMBITIOUS.md)

Legend: `open` | `partial` | `done` | `narrowed` | `blocked`

## Substrate

| Bar | Status | Evidence | Blocker |
|-----|--------|----------|---------|
| S-SC ScriptContext fixture Data → host views | **partial→advanced** | `Sc_fixture` + **Just VestingDatum** in Spending ScriptInfo; deadline/beneficiary roundtrip; ≡ `Host_codec` product Data | Full V3 Data CEK; richer TxInfo |
| S-BE009 residual growth | **partial** | C00, Force/Delay, eq/lt/lte, ifThenElse, SC-fixture residual | Public suite |
| S-036 C01 agreement PasCard↔CABOL | **partial→advanced** | `c01_teaching_vectors.md`; deadline+lovelace+redeemer reject fixtures; `c01-agreement.sh` pass=4; Host_codec datum | Full SC Data decode shared inputs |
| S-032 Class A family set | **partial→advanced** | Family C00–C06 + **C01 reject** Class A **8/8** | Deeper SC-backed policy bodies |
| S-COST product labeling | **partial** | m5 uncosted docs | Pinned cost envelopes |

## PasCard (product) — dossier PASC-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| PASC-0 syntax/grammar | **partial→advanced** | Menhir: eq/ne/lt/le/gt/ge; **require-between**; and-chains; exhaustiveness; when Tag(bind); parse.mli current; ≥40 errors | Full ISO Pascal; Constr field extract |
| PASC-1 types/schemas | **partial→advanced** | enum/variant/record; payload; Host_codec; **SC inject `deadline` alias** for VestingDatum field name | Nested Constr payload match in CEK; field projection; ADR-038 |
| PASC-2 PasCore scalar control | **partial→advanced** | If/Seq/Require/Let; Ne; gt/ge; residual Var/Bool 0/1; and-chain; between→Seq; pure+block; Host_eval; DA | Nested recursion; multi-path merge edge cases |
| PASC-3 C01+C06 + SC eval | **partial→advanced** | Live SC C01/C06; shared reject; SC and-chain + **deadline alias residual**; Menhir-only; **166 OK** | Full SC Data field decode into CPS (still flat inject) |
| PASC-4 bounded collections | **partial→advanced** | Host Bound_coll + surface **bound/require-len/list/threshold**; injects `present`+`_len`; `c04_list_threshold` uncosted | CPS bounded loops; on-chain list fold; cost formula |
| PASC-5 purposes/artifacts | **partial→advanced** | **All six purposes** Menhir parse+compile; redeemer+schema headers | Source maps/blueprint/CLI full dossier; LSP |
| PASC-6 audit preview | **open** | — | |

## AdaBasic (prototype) — ABAS-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| ABAS-0 surface grammar | **partial→advanced** | PROGRAM/DIM/REQUIRE; IF multi-line; **EVALUATE multi-line WHEN/OTHER**; TYPE ENUM; pretty; **25 OK** | Menhir optional |
| ABAS-1 typing/explain | **partial** | Basic_types + IR `explain` | Full surface typing |
| ABAS-2 vesting UPLC+eval | **partial→advanced** | Host C01 EVALUATE + `Surface.c01_from_sc_fixture` accept/reject on Sc_fixture | Full BE-009 CEK on residual SC path |
| ABAS-3+ | **open** | — | |

## CardaLog (prototype) — CLOG-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| CLOG-0 finite interpreter | **partial→advanced** | RelCore + Facts host; `explain_goal` tree | Surface syntax |
| CLOG-1 modes/det | **partial→advanced** | `check_mode` Det/SemiDet + tests | Out modes |
| CLOG-2 RelCore CPS MVP | **partial→advanced** | recovery-vault accept + reject error-term UPLC; **19 OK** | Extensional SC relations |
| CLOG-3+ | **open** | — | |

## Karda (prototype) — KARD-*

| WP | Status | Evidence | Blocker |
|----|--------|----------|---------|
| KARD-0 types/ops host | **partial→advanced** | table + array_core map/filter/reduce/group | Surface/formatter |
| KARD-1 Value/keyed | **partial→advanced** | Kernel.Value multi-asset | |
| KARD-2 ArrayCore CPS MVP | **narrowed** | Host decision + **library embedding spike tests** (scalar residual); `KARD-2-LIBRARY-EXIT.md` | Costed UPLC bulk kernels |
| KARD-3+ / library exit | **narrowed** | Library exit documented (honest cost miss) | |

## CABOL family

| Bar | Status | Evidence | Blocker |
|-----|--------|----------|---------|
| Dedicated C01–C06 fixtures | **partial→advanced** | C00–C06 + **`c01_vesting_reject.cabol`** host IF bodies | Full SC redeemer shared vectors |
| Class A on dedicated set | **done** (for current bodies) | Class A **8/8** (incl. C01 reject ~370 B) | |
| C01 vs PasCard agreement | **partial→advanced** | Shared `c01_teaching_vectors.md`; deadline+lovelace axes; agreement script pass=4 | Same SC Data inputs (not yet) |

## Honest incomplete (anti-early-exit)

This matrix is **not** all `done`. Ambitious goal remains **in progress**.
Do not mark goal complete until PASC-0 full grammar, deeper SC, ABAS/CLOG
MVP bars, and real CABOL policy bodies (or explicit narrows) land.

## Process law (do not regress)

Controller coordinates only for FE: WORK ORDER → GLM on
`cabol-{pascard,adabasic,karda,cardalog}` via headless zcode/`zrun`
(`m3/scripts/fe-worker-pane.sh`). **Never** implement FE packages in
controller cwd. Full text: project `Agents.md` + `GOAL-LANGUAGES-AMBITIOUS.md` §4.
2026-08-06: in-controller PasCard DIY = process failure; resume via GLM WO.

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
