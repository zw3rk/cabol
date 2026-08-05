# Multi-model review log — language family programme

**Plan under review:** `PROGRAMME-PLAN.md` (v5.1 FINAL)  
**Dossier under review:** `dossier/`  
**Date:** 2026-08-05  

## Participants

| Role | Tool / model |
|------|----------------|
| Synthesis + adaptation | Grok (this session) |
| Architecture critique | Claude Opus (`claude -p --model opus`) |
| Second opinion | Qwen3.8-Max (`bl text chat --model qwen3.8-max`) |
| Joint residual review | Claude Opus + Codex (`codex exec -m gpt-5.6-sol`) |

## Round outcomes

| Round | Agent | Outcome |
|-------|--------|---------|
| v0 | Grok | Initial plan from dossier |
| R1 | Opus | **AGREE: NO** — B1–B6 (API signature, TSelect enforcement, CABOL compat standard, in-tree eval, ABI timing, determinism harness) |
| v1 | Grok | Folded B1–B6; product-track = CABOL+PasCard; ADRs 031–039 |
| R2 | Opus | **AGREE: YES** — B1–B6 addressed; nits only |
| v2–v3 | Grok | Nits: BE-009a, outcome invariant, corpus pin, ADR-038 default, CI determinism, cost variant type |
| R3 | Opus | **AGREE: YES** |
| Qwen | qwen3.8-max | **PROCEED-WITH-CONDITIONS** |
| v4 | Grok | M2a/M2b, ADR-032 classes, BE-009-CONF, rollback, API freeze |
| Joint Opus | Opus | **AGREE YES** (named residuals) |
| Joint Codex | gpt-5.6-sol | **AGREE NO** → residuals |
| v5–v5.1 | Grok | Cost deploy rule, category observation channel, Class B observational, M3 gates |
| Final Opus | Opus | **AGREE YES** |
| Final Codex | gpt-5.6-sol | **AGREE YES** (v5.1) |

## Consensus conditions retained as plan law

1. Product track through M4: **CABOL + PasCard only**  
2. First product: **`compile_from_cps`**, not a new language  
3. **BE-009-CONF** required before any M3 semantic exit  
4. **ADR-032** Class A default; Class B observational; BE-007 requires Class A unless named exception  
5. Cost: `Ok` envelope or `uncosted` / `not deployment-ready`; `Unavailable` blocks deploy  
6. ADR-036 category observation channel (test-only / off-chain classifier)  
7. M2a MVP kernel unblocks FE implementation; not unqualified M3 semantic exit  

## Artifacts not checked in

Full model transcripts lived under `/tmp/cardano-lang-plan-review/` during the
session and were intentionally not imported (ephemeral, large). This log is
the durable summary.
