# Wave 10 — careful engineering plan

**Date:** 2026-08-08  
**Goal authority:** [`GOAL-WAVE10-FAMILY-CORPUS.md`](./GOAL-WAVE10-FAMILY-CORPUS.md)  
**Living status:** [`WAVE10-STATUS.md`](./WAVE10-STATUS.md)  
**Baseline closed:** Wave 9 residual SC composite claim + cancel  
([`WAVE9-STATUS.md`](./WAVE9-STATUS.md), tip family of `8bf41091`)  
**Paste prompt:** [`GOAL-PROMPT-WAVE10.md`](./GOAL-PROMPT-WAVE10.md)  
**Design inheritance:** dossier  
[`dossier/11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md`](./dossier/11-CROSS-LANGUAGE-EXAMPLE-CONTRACTS.md)  
(layout + comparison model — Wave 10 **implements a staged cut**, not the full C00–C13 dream in one wave)

---

## 1. Outcome (what “done” means)

Wave 10 is **ambitious product-hard corpus + language expose**, not another
syntax sugar wave and **not** LINQ/CardaSQL product.

| Must ship | Must not ship |
|-----------|----------------|
| A **named multi-language contract portfolio** with CABOL reference + FE ports | Claiming full ISO Pascal / full BASIC / full Datalog / full SQL residual |
| Shared **scenario vectors** + observational BE-009 (or honest residual_mode) per port | Silent “compiles” without accept/reject oracle |
| **Language review expose** (readability, idioms, residual honesty, cost notes) | Fake parity where FE cannot express the policy |
| **Defect matrix** (gaps, gaps-by-FE, severity, blocking-vs-teaching) | LINQ / CardaSQL implementation (still deferred) |
| CI-gatable smoke: portfolio compiles + at least T0/T1 observational gates | Byte-equivalence to Aiken UPLC as a Wave 10 gate |
| Family site / docs entry for the corpus | FE LSP; Blaster bank residual parity as FE gate |

### Why this wave (ambition thesis)

Waves 6–9 deepened **idiom dual-parse**, **vault residual S1→S3**, and
**single residual claim UPLC**. The family still lacks a **comparable body of
real smart contracts** across CABOL + PasCard + AdaBasic + CardaLog + Karda.

The tree already holds a rich CABOL seed corpus:

| Seed tree | Role |
|-----------|------|
| `examples/aiken/*.cabol` | Aiken-porting classics: hello, vesting, multisig, nft_mint, fortuna |
| `examples/opshin/`, `plutarch/`, `pluts/`, `plutustx/`, `scalus/` | Same policies from other host languages |
| `examples/complex/*.cabol` | DeFi/DAO stretch (treasury, HTLC, auction, …) |
| `examples/{pascard,adabasic,karda,cardalog}/` | FE vault + teaching; **thin** vs CABOL corpus |
| `test/contracts/`, bank/ctf Blaster fixtures | Proof/defect corpus — **not** FE surface ports |

Wave 10 turns seeds into a **reviewable family portfolio**: same policies,
authentic surfaces, shared oracles, and an honest **defect expose**.

---

## 2. Engineering law

| Law | Detail |
|-----|--------|
| **Dual-parse** | New ports may use residual SC surfaces / authentic idioms; W7–W9 green surfaces stay green |
| **Observable oracle** | Portfolio contracts carry scenario vectors (accept / reject / optional malformed). Comparison is **behaviour over pinned ScriptContext Data**, not identical source shape |
| **Honest residual_mode** | Each port stamps Host_fold / Fixture_residual / Residual-SC honestly; teach-only paths labeled |
| **NOT-APPLICABLE** | A language may ship `NOT-APPLICABLE.md` + reason for a contract **only** when the policy is outside residual bar; counts as expose evidence, not a silent skip |
| **CABOL is reference, not dictator** | Ports re-express policy in FE spirit (Wirth / QBasic / Horn / K-vector); no token-level CABOL clone required |
| **Defects are first-class** | Compiler/FE gaps discovered during porting **must** land in the defect matrix with severity — not papered over with host-fold theater |
| **Deferred freeze** | LINQ (`ADABASIC-LINQ-W8.md`), CardaSQL (`BACKLOG-CARDASQL.md`) — **no W10 product impl** unless user elevates a single port and only as desugar to residual list (prefer still freeze) |
| **FE process** | Ports via worktrees + glm-lane preferred; controller corpus layout, vectors, expose, merge |

---

## 3. Portfolio design (staged tiers)

### 3.1 Layout (implements dossier cut)

```text
examples/family/
  README.md                          # how to read the portfolio
  PORTFOLIO.md                       # contract index + tier + status
  DEFECTS.md                         # living defect matrix (Wave 10 expose)
  EXPOSE.md                          # language review expose (narrative)
  contracts/
    FC00-always-accept/
    FC01-vesting/
    FC02-hello-owner/
    FC03-multisig-threshold/
    FC04-nft-mint-one-shot/          # minting purpose stretch
    FC05-vault-claim-cancel/         # residual SC composite (W9)
    FC06-htlc-hashlock/              # stretch from scalus/complex
    FC07-gift-simple/                # opshin/plutarch gift
  vectors/                           # shared JSON or OCaml fixtures (optional collocate)
  site/                              # optional link into docs/family-site/
```

Each contract directory (minimum):

```text
SPEC.md                 # normative policy (language-neutral)
CABOL.md                # pointer to reference CABOL source + notes
vectors.md or vectors.json   # accept/reject scenarios (pkh, deadline, outputs, …)
cabol/ref.cabol         # copy or symlink/path to reference (prefer in-tree path)
pascard/                # port or NOT-APPLICABLE.md
adabasic/
cardalog/
karda/
STATUS.md               # per-lang residual_mode, suite test names, open defects
```

### 3.2 Tier definitions

| Tier | Intent | Observational bar | Target count |
|------|--------|-------------------|--------------|
| **T0** Teaching | Always-accept / trivial reject | Compile + unit success | ≥1 |
| **T1** Residual SC classic | Vesting, hello-owner, gift | BE-009 accept + ≥1 reject; residual SC preferred | ≥3 |
| **T2** Multi-axis residual | Multisig threshold, vault claim/cancel | Multi-blob or composite residual; multi-scenario | ≥2 |
| **T3** Stretch | NFT mint, HTLC, complex seed | Honest partial port + defect rows if blocked | ≥2 attempted |

**Gating cut for Wave 10 close:** all T0+T1 fully multi-lang (or N/A with reason); T2 residual SC on ≥3 languages each; T3 ≥2 contracts with CABOL + **≥2 FE ports** or documented block with defect IDs.

### 3.3 Seed → portfolio mapping (primary)

| ID | Policy | Primary CABOL seed | Secondary seeds |
|----|--------|--------------------|-----------------|
| **FC00** | Always accept | `test/contracts/always_accept.cabol` or teaching FE | — |
| **FC01** | Vesting (sig + time) | `examples/aiken/vesting.cabol` | opshin/plutarch/pluts vesting |
| **FC02** | Hello owner (message + sig) | `examples/aiken/hello_world.cabol` | — |
| **FC03** | N-of-M multisig threshold | `examples/aiken/multisig.cabol` | opshin multisig, plutustx multi_sig |
| **FC04** | One-shot NFT mint | `examples/aiken/nft_minting.cabol` | opshin/pluts nft |
| **FC05** | Vault claim ∧ cancel | W9 residual SC demos + vault SPEC | `VAULT-VESTED-SPEC.md` |
| **FC06** | HTLC / hash preimage | `examples/scalus/htlc_contract.cabol` / `complex/htlc_swap.cabol` | — |
| **FC07** | Simple gift / claim | `examples/opshin/gift.cabol` | plutarch gift |

Additional stretch (non-gating backlog rows in PORTFOLIO.md): fortuna, oracle, auction, treasury from `examples/complex/`.

### 3.4 Observational vector shape (minimum)

For each T1+ contract, ≥ scenarios:

| Scenario | Expectation |
|----------|-------------|
| `accept_happy` | unit success under residual/host oracle |
| `reject_bad_sig` or policy-specific reject | Failure / error term |
| optional `reject_time` / `reject_threshold` / `reject_hash` | Failure |

Vectors pin teaching ScriptContext fields compatible with `Sc_fixture` / residual SC walks. Document when a port uses **fixture inject** vs **full residual SC**.

---

## 4. Gating IDs (product-hard)

| ID | Title | DoD |
|----|-------|-----|
| **W10-001** | Portfolio skeleton | `examples/family/` layout + `PORTFOLIO.md` index for FC00–FC07 with seed links; SPEC stubs for all eight |
| **W10-002** | Shared vectors + harness | Machine-readable or OUnit-driven scenarios for T0+T1; one family test module (or per-FE suite sections) runs ports against vectors |
| **W10-003** | CABOL reference freeze | Each FC0x has stable CABOL reference path + compile smoke (existing UPLC OK); note residual vs host-IF teaching |
| **W10-004** | FE ports T0+T1 | FC00–FC02 (and FC07 if T1) implemented in **all four FEs** or N/A+defect; residual SC preferred for vesting/hello |
| **W10-005** | FE ports T2 | FC03 multisig + FC05 vault claim/cancel in **≥3 FEs** each with multi-scenario BE-009 |
| **W10-006** | Stretch T3 attempts | FC04 and FC06: CABOL + ≥2 FE ports **or** blocked with severity≥HIGH defect rows |
| **W10-007** | Cross-lang observational matrix | Table: contract × language × accept/reject status; CI-captured SCRATCH log |
| **W10-008** | Language review **EXPOSE** | `examples/family/EXPOSE.md` (or `lode/language-family/EXPOSE-W10.md`): per-language strengths, pain, residual honesty, UPLC size notes, comparison quotes |
| **W10-009** | Defect matrix | `examples/family/DEFECTS.md` + optional links into `lode/GAPS.md` / readiness; every blocked port has a row |
| **W10-010** | Site + docs entry | `docs/family-site/` portfolio page or section; README pointers; deferred LINQ/CardaSQL called out |
| **W10-011** | Suites green | kernel, backend, 4 FE, c01-agreement, **family portfolio** suite green with SCRATCH logs |

### Explicitly out of Wave 10

| Item | Disposition |
|------|-------------|
| AdaBasic LINQ product | Deferred |
| CardaSQL package | Deferred |
| Full C00–C13 dossier catalogue | Backlog after W10 cut |
| Aiken **byte**-identical UPLC | Optional research; not gate |
| Blaster bank residual product | Separate track |
| FE LSP | Deferred |
| Public release | Permission required |

---

## 5. Expose & defect methodology

### 5.1 EXPOSE.md structure (required sections)

1. **Executive summary** — what a reviewer should conclude about the family  
2. **Per-language dossier** (PasCard, AdaBasic, CardaLog, Karda, CABOL host)  
   - Natural contracts / unnatural contracts  
   - Residual SC reach (signer / time / paid / mint / hash)  
   - Surface authenticity vs residual theater risks  
   - Typical UPLC size class for T1 ports  
3. **Cross-language comparison table** — same policy, different idioms  
4. **Where the family still hurts** — top defects with links to DEFECTS.md  
5. **Recommended next ports** (post-W10)  

### 5.2 DEFECTS.md row schema

| Field | Meaning |
|-------|---------|
| ID | `W10-D###` |
| Severity | CRITICAL / HIGH / MEDIUM / LOW |
| Language | pascard / adabasic / cardalog / karda / cabol / substrate |
| Contract | FC0x or general |
| Symptom | what failed (parse, residual, eval, size, honesty) |
| Evidence | test/log/commit |
| Workaround | N/A / host-fold / fixture / partial |
| Status | open / partial / closed / wontfix |

**Rule:** discovering a defect **is success** for Wave 10. Closing every defect is **not** required; documenting them is.

---

## 6. Substrate / FE capability needed (inventory)

### Already shipped (W6–W9)

- Residual SC: signer member, validity lower, valuePaidTo, vault claim composite, cancel  
- FE residual_sc surfaces + vault demos  
- CLI stamps HOST-FOLD / FIXTURE-RESIDUAL / RESIDUAL-SC  
- PasCard C01 residual / case / when; AdaBasic FOR EACH / HAS_SIGNER; CardaLog facts/threshold; Karda vector  

### Likely gaps Wave 10 will **expose** (not pre-fix everything)

| Gap | Contracts hit | Wave 10 action |
|-----|---------------|----------------|
| Multi-signer **count ≥ N** residual fold | FC03 | Implement residual if cheap; else HIGH defect + partial host count |
| Hash preimage residual (sha2/sha3 builtins) | FC06 | Port if builtin exposed; else HIGH defect |
| Minting purpose residual SC | FC04 | Partial mint residual or N/A + defect |
| Message/redeemer string eq residual | FC02 | Residual bytes eq or fixture |
| Datum field project residual (W9-004 wontfix) | FC01 deadline from datum | Prefer residual project; else fixture + MEDIUM defect |
| CardaLog expressing multisig | FC03 | Horn finite count or N/A |
| Karda vector multisig | FC03 | Vector membership count fold |

**Controller may ship thin residual helpers** when they unblock ≥2 portfolio contracts; each helper needs −/+ BE-009 tests.

---

## 7. Phased orchestration

```
Wave 0  docs     WAVE10-STATUS + plan + goal + prompt          [this session]
Wave 1  corpus   W10-001 skeleton + SPEC stubs + seed links + CABOL freeze (W10-003)
Wave 2  harness  W10-002 vectors + family portfolio test entry points
Wave 3  T0–T1    W10-004 FE ports FC00–FC02 (+FC07); residual preferred
Wave 4  T2       W10-005 multisig + vault ports; residual helpers if needed
Wave 5  T3       W10-006 mint + HTLC attempts; defects for blocks
Wave 6  expose   W10-007 matrix + W10-008 EXPOSE + W10-009 DEFECTS
Wave 7  site     W10-010 family-site + README
Wave 8  verify   W10-011 suites + SCRATCH; skeptic review of expose honesty
```

### Dependency graph

```
W10-001 skeleton ──→ W10-003 CABOL freeze ──→ ports (004–006)
                 └──→ W10-002 harness ──────→ ports + matrix (007)

W10-004 T0/T1 ──→ W10-005 T2 ──→ W10-006 T3
                              └──→ defects feed 009

W10-007 matrix + W10-008 expose + W10-009 defects ──→ W10-010 site
All ──→ W10-011 verify
```

**Do not** write EXPOSE before T1 ports land (theater narrative).  
**Do** open DEFECT rows as soon as a port blocks.

---

## 8. Work packages (by wave)

### Wave 1 — Controller corpus

| WP | Deliverable |
|----|-------------|
| W1-A | Create `examples/family/` tree FC00–FC07 |
| W1-B | SPEC.md for each from seed policy + CABOL path |
| W1-C | PORTFOLIO.md index with tiers |
| W1-D | CABOL ref compile smoke script or make target |

### Wave 2 — Harness

| WP | Deliverable |
|----|-------------|
| W2-A | Vector format (JSON or OCaml records) for FC01/FC02/FC00 |
| W2-B | `test/family/test_portfolio.ml` (or extend c01-agreement) — load port → BE-009 |
| W2-C | Makefile `test-family-portfolio` |

### Wave 3 — T0/T1 ports (4 FE MMs concurrent)

| Lane | Contracts |
|------|-----------|
| pascard | FC00, FC01, FC02, FC07 |
| adabasic | same |
| cardalog | same (Horn / residual SC surface) |
| karda | same (vector residual) |

### Wave 4 — T2

Multisig residual count helper if needed; vault claim/cancel already W9 — package as FC05 with full STATUS.

### Wave 5 — T3

Mint + HTLC; aggressive defect logging.

### Wave 6–7 — Expose + site

Narrative EXPOSE, DEFECTS, matrix, site page.

### Wave 8 — Verify

Full suite SCRATCH; honesty grep (no residual theater claims in EXPOSE).

---

## 9. Skeptic checklist (anti-theater)

Before `completed=true`:

1. Every “✅ multi-lang” row has **real sources** under `examples/family/contracts/FC*/{lang}/` or N/A with defect ID.  
2. T1 ports show **accept and reject** observational results, not compile-only.  
3. residual_mode stamps honest on residual-claimed ports.  
4. EXPOSE does not claim CardaSQL/LINQ/full SQL/Prolog product.  
5. DEFECTS.md non-empty if any T3 blocked (expected).  
6. Dual-parse legacy suites still green.  
7. No Co-authored-by trailers; no push without permission.

---

## 10. Risks and mitigations

| Risk | Mitigation |
|------|------------|
| Scope explodes to full C00–C13 | Hard tier cut FC00–FC07; extra = PORTFOLIO backlog only |
| Multisig residual too hard | HIGH defect + partial host count labeled; still port teaching path |
| FE process thrash | glm-lane WO per contract×lang; max 2 repair rounds |
| EXPOSE becomes marketing | Require DEFECTS cross-links; skeptic review |
| Vector format bikeshed | Start with OUnit inline fixtures; JSON optional |
| Complex CABOL uses features FEs lack | N/A + defect; do not invent unlowered syntax |

---

## 11. Success snapshot

Wave 10 is closed when:

- Portfolio FC00–FC07 exists with SPECs and CABOL refs  
- T0+T1 multi-lang (or N/A+defect); T2 ≥3 FEs; T3 attempted  
- Observational matrix + EXPOSE + DEFECTS shipped  
- Family suite + standard suites green in SCRATCH  
- Reviewer can open `EXPOSE.md` and **see where the family hurts**

---

## 12. Session log

- 2026-08-08: Ambitious Wave 10 planned — family contract corpus + language expose + defect matrix; seeds from `examples/aiken` and peer ports; LINQ/CardaSQL stay deferred.
