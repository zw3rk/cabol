# Family portfolio defects (Wave 11)

Living matrix. **Documenting a gap is success.**

| ID | Sev | Lang | Contract | Symptom | Evidence | Workaround | Status |
|----|-----|------|----------|---------|----------|------------|--------|
| W10-D001 | HIGH | all FE | FC02 | Redeemer message string eq not residual-ported on FE residual_sc_surface | backend `redeemer_message_is`; four FE ports evaluated on shared vectors (2026-08-17) | — | **closed** — all four frontends now carry a full FC02 source proving both conjuncts in one residual: the redeemer is exactly the expected bytes AND the owner signed. The signer-only partials are superseded and removed. |
| W10-D002 | HIGH | all FE | FC03 | Multi-signer threshold count residual fold | FC03 residual programs + 2-of-3/1-of-3 observations ×4 FE; hardened matrix green | CABOL ref remains reference | **closed** |
| W10-D003 | HIGH | all FE | FC04 | Minting purpose residual SC portfolio port missing | backend Minting gate + `minting_exactly_one_token` + `minting_authority_input_spent`; four FE ports evaluated on shared vectors (2026-08-17) | — | **closed** — all four frontends now carry an FC04 one-shot minting source that decides on chain: the authority reference must be consumed exactly once and exactly one TokenName minted under the script's own CurrencySymbol at quantity one. Residual limit: the input encoding is the teaching DEF-011 shape, not the ledger's TxInInfo/TxOutRef. |
| W10-D004 | HIGH | all FE | FC06 | Hash preimage residual not exposed on FE residual SC wrappers | backend `redeemer_hash_is` + Sha2_256 in the reference evaluator; four FE ports evaluated on shared vectors (2026-08-17) | — | **closed** — all four frontends carry an FC06 claim source proving sha256(preimage) opens the frozen hashlock AND the buyer signed. Supplying the digest itself is a rejection vector, so the residual demonstrably hashes rather than compares. |
| W10-D005 | MED | cardalog | FC00 | Always-accept via FACT/THRESHOLD residual fold, not pure unit | port.clog | — | **closed** (2026-08-17) — FC00 is now `always_accept.`, lowering to a residual that binds the context, adds no guard of its own, and halts on unit (it still carries the shared S-02 purpose gate, added 2026-08-18). The old form reached accept by folding a zero payment against a zero threshold, which decided the right answer for the wrong reason. |
| W10-D006 | MED | karda | FC00 | Always-accept via TABLE THRESHOLD 0 residual | port.karda | acceptable teaching residual | **closed** (2026-08-17; corrected 2026-08-23) — the tabular dialect is retired. FC00 is a canonical 0-of-1 threshold written with immutable array bindings, signer projection/membership, integer conversion, reduction, and `count >= 0`. It compiles to a purpose-gated residual that performs the decision on-chain and stamps `[RESIDUAL-SC]`. See the S-02 and R5 dossiers. |
| W10-D007 | LOW | pascard | FC00 | Line-oriented `accept` host path (not residual SC) | port.pascard | — | **closed** (2026-08-17) — FC00 is now `require-always-accept`, lowering to a unit-halt residual. Independent review found the same defect live and unremarked in AdaBasic; `REQUIRE ALWAYS_ACCEPT` was added and its FC00 port switched, so all four frontends now use a real residual. |
| W10-D008 | MED | substrate | FC01 | Deadline constant in FE surface not residual datum project (W9-004) | backend `validity_lower_at_least_datum_deadline`; four FE ports evaluated on varying datum deadlines (2026-08-17) | — | **closed** — W9-004 preferred the residual project over the wontfix, and it now exists. All four FC01 ports read the deadline from the Spending datum, so one compiled program accepts or rejects according to what the locked output carries. Proven by varying the datum deadline itself, since the old fixture value of 1000 would have passed against a source constant too. |
| **W10-D009** | **CRIT** | all FE residual_sc_surface | general | Line scanners ignore unknown/malformed lines yet may still residual-compile | ChatGPT; Wave 11 fix; regression found by independent review 2026-08-17 | hard error when residual route active | **done** (W11), **regressed and re-fixed 2026-08-17** — the five legs added for FC00/FC02/FC04/FC06 were not added to Karda's `is_vector_candidate_line`, so junk preceding a new-only leg was silently ignored: `AUTHORTY "auth-tx" 1` (one-character typo) plus `MINT-ONE` compiled with the authority leg dropped. All five legs are now listed, and the list carries a comment saying why every future leg must be added. |
| **W10-D010** | **CRIT** | adabasic/pascard | general | Residual scanner treats `REJECT` as ignorable after residual requires | ChatGPT; Wave 11 fix | error if REJECT after residual requires | **done** (W11) |
| **W10-D011** | **CRIT** | all FE + Residual_sc_pred | general | Multi `SignedBy` collapsed (`find_map`) | ChatGPT; `~signers` And nest | multi-signer residual | **done** (W11) |
| **W10-D012** | HIGH | cardalog | general | Residual route without `:- residual_sc.` | ChatGPT; Wave 11 fix | goal required for residual SC route | **done** (W11) |
| **L2-D001** | **CRIT** | all four | all | **Re-scoped 2026-08-18 after independent review: this is the shape of the whole family corpus, not a PasCard FC02/FC06 defect.** Every public `compile` entry point tries a residual **line scanner** either before the grammar (AdaBasic `surface.ml:2167`, CardaLog `surface.ml:1105`) or as a fallback (PasCard `smoke.ml:809`, Karda vector legs). Only **4 of 32** cells are accepted by their own language grammar, and all four are PasCard (FC01, FC03, FC05, FC07). CardaLog's real grammar is `PREDICATE/COLUMN/FACT/THRESHOLD`; `tx_signed_by(ben).` is a line pattern, not CardaLog syntax. | `test_cells_accepted_by_the_language_grammar` pins the 4/32 measurement. Originally recorded as affecting 2 cells; the real figure is 28, an under-report by a factor of seven. | none | **open** — the goal forbids a "privileged line scanner" substituting for the normal route, so **no cell can pass L2 today**, in any language, with or without a reviewer. Closing it means each language's grammar actually accepting its ports: for PasCard that is the AST/lexer/grammar work described above; for the others it is larger. |
| **L3-D001** | **CRIT** | all four | all | The four languages emit **byte-identical UPLC** for a given contract (FC03 sha `74a42ff1ecef1365`, 5722 bytes, identical across PasCard/AdaBasic/CardaLog/Karda). All four surfaces lower through the same `Residual_sc_pred` / `Residual_sc_fragment` builders, so cross-language "agreement" is one program evaluated four times and cannot fail. | `test_family_cells_share_one_backend_artifact` pins it. Found by independent review 2026-08-18 and reproduced directly with the four CLIs. | none | **open** — L3 asks that the four routes execute the same typed vectors. They do, trivially. The check is still worth keeping as a parser-table test (the four keyword tables map to the same backend leg) but must not be quoted as semantic equivalence. A meaningful L3 needs at least one frontend with an independent lowering path. |

## Notes

- D002 is a W11 flagship result and is **closed** after the hardened full
  verification matrix: backend 46/46; PasCard 285/285; AdaBasic 200/200;
  Karda 199/199; CardaLog 163/163; family portfolio 13/13 after a PasCard
  fixture comment fix; optional C01 agreement 16/16.
- D003–D004 remain expected portfolio gaps.
- Residual SC composite vault (FC05) closed W9 product-hard — no defect for claim/cancel residual path.
- **D009–D012** accepted from ChatGPT 2026-08-08 review as **P0 residual-path integrity** (see `lode/language-family/critical-review/EXTERNAL-REVIEW-SYNTHESIS-2026-08-08.md`).

## Offload notes (DeepSeek flash review 2026-08-08)

DeepSeek suggested elevating D002/D004 to CRITICAL and splitting datum-schema rows.
Controller keeps **HIGH** for portfolio product gaps (FE residual surface missing) —
not full on-chain security rating of Aiken production scripts. FC05 residual path is
**shipped** (W9); no FC05 residual defect. Teaching constant (D008) remains MEDIUM honesty.

Priority for *portfolio unlock* (controller): D001 message residual → D004 hash
residual → D003 mint residual → D008 datum project. D002 is closed by the final
matrix described above.

Adversarial hardening is closed: residual routing is order-independent and
fail-closed; duplicate validity and payment clauses are rejected; backend
N-of-M preconditions are enforced; and PasCard/CardaLog signer-count tokens
are strictly validated. Existing defects above remain open where marked open.

### Audit residuals — Low, diagnostic only

- Karda recognizes `ASSERT <pkh> IN SIGNERS` as a vector candidate only at the
  exact token shape. Malformed standalone variants still reject, but may report
  a table-surface rather than vector-surface diagnostic.
- A quoted whitespace-only CardaLog signer-count token still rejects through
  backend `Invalid_argument`, rather than an earlier `CLOG-RESIDUAL-SC`
  diagnostic.

Both items are fail-closed diagnostic-consistency polish. They do not reopen
W10-D002, W11-B, or W11-C.

## Qualification ladder (L2/L3 promotion pipeline)

### L2-D002 — unlocated rejections on every family route — CRITICAL — RESOLVED 2026-08-19

L2 asks that the source bytes travel a *located* parser and checker. Measuring
it for the first time showed no language met it. Appending one garbage line to
a valid port was rejected by all four routes, and none said where: PasCard,
AdaBasic and CardaLog returned a diagnostic with `primary = None`, and Karda
raised `Invalid_argument` — an exception carrying no code, severity or span at
all. All 32 cells were capped at L1 by this, and nobody had noticed, because
"it compiles" had been standing in for "the route is a parser".

Two causes, both fixed. The three scanner surfaces built their line list by
trimming and dropping comments, so by the time an error was raised the
position in that list was no longer the position in the file; they now carry
the 1-based source line beside each line and attach it. Karda discarded the
array parser's located error and reported the vector scanner's generic
refusal instead — the comment at that site claimed the opposite — so a
canonical program with a syntax error was answered with "expected
SIGNER|PAID-TO|…". It now defers to the located parse error, and the vector
scanner's own refusals carry the line they refused.

All 44 family sources now reject both malformed and semantically invalid
input with a located diagnostic.

### L2-D003 — `Karda.Surface.compile_auto` reports by raising — HIGH — OPEN

Every rejection path in Karda's public compile entry raises `Invalid_argument`
with a formatted string. A caller gets no code, no severity and no span, and a
tool that forgets to catch dies instead of reporting. The other three surfaces
return `compile_outcome` with a `Diagnostic`.

`Surface.compile_located` now runs the same compilation and returns the
diagnostic it should have been, recovering the span from the message text.
That is salvage: the spans exist structurally inside the compiler and are
flattened to strings on the way out.

Left open deliberately. Changing `compile_auto` to return diagnostics is a
breaking change to a public API with about sixteen call sites pinning the
exception, and this repository requires breaking changes to be reviewed and
confirmed rather than taken in passing. The fix is to carry spans through and
delete the recovery in `compile_located`.

### L3-D002 — FC01 ships a source no declared implementation claims — MEDIUM — OPEN

FC01 has three programs per language — `claim`, `refund` and `port` — where
the census declares two variants. `port` is not a duplicate: `claim` compares
the validity bound against a fixed slot, `port` reads the deadline from the
spending datum (W10-D008), and they lower to different artifacts. So four
measured sources belong to no declared implementation and cannot promote.

The census reports each by name rather than absorbing it, since silently
attaching an unclaimed source to a variant is how FC05 came to look covered
while half of it went unmeasured. Fixing it means declaring the third variant,
which moves pinned inventory totals and should be done deliberately.

### Note on FC05

FC05 declares one variant, `vault-claim-cancel`, over two programs, `claim`
and `cancel`. Enumerating one source per cell took whichever sorted first, so
`claim` — the only one of the two that requires payment — was never measured
while the cell appeared covered. A declared variant may now span several
sources and qualifies only when every one of them does.

<!-- C32-GENERATED-BEGIN -->
<!-- Generated by the C32 checker; manual text is outside this block. -->
- Census: 32 cells (L3×32); sources: 144; Aiken references: 15.
- Shared corpus per language: PasCard 15, AdaBasic 15, Karda 15, CardaLog 15 (equal by gate); showcases 44/15/5/12.
- Semantic kernel: 76 semantic cases + 54 derived ABI cases.
- Qualification boundary: declared implementation levels are evidence-derived (36 L3). Independent source review, compilation, artifact, and vector facts are recorded. L4 remains blocked on validated publication facts.
<!-- C32-GENERATED-END -->
