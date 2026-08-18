# Family portfolio defects (Wave 11)

Living matrix. **Documenting a gap is success.**

| ID | Sev | Lang | Contract | Symptom | Evidence | Workaround | Status |
|----|-----|------|----------|---------|----------|------------|--------|
| W10-D001 | HIGH | all FE | FC02 | Redeemer message string eq not residual-ported on FE residual_sc_surface | backend `redeemer_message_is`; four FE ports evaluated on shared vectors (2026-08-17) | — | **closed** — all four frontends now carry a full FC02 source proving both conjuncts in one residual: the redeemer is exactly the expected bytes AND the owner signed. The signer-only partials are superseded and removed. |
| W10-D002 | HIGH | all FE | FC03 | Multi-signer threshold count residual fold | FC03 residual programs + 2-of-3/1-of-3 observations ×4 FE; hardened matrix green | CABOL ref remains reference | **closed** |
| W10-D003 | HIGH | all FE | FC04 | Minting purpose residual SC portfolio port missing | backend Minting gate + `minting_exactly_one_token` + `minting_authority_input_spent`; four FE ports evaluated on shared vectors (2026-08-17) | — | **closed** — all four frontends now carry an FC04 one-shot minting source that decides on chain: the authority reference must be consumed exactly once and exactly one TokenName minted under the script's own CurrencySymbol at quantity one. Residual limit: the input encoding is the teaching DEF-011 shape, not the ledger's TxInInfo/TxOutRef. |
| W10-D004 | HIGH | all FE | FC06 | Hash preimage residual not exposed on FE residual SC wrappers | backend `redeemer_hash_is` + Sha2_256 in the reference evaluator; four FE ports evaluated on shared vectors (2026-08-17) | — | **closed** — all four frontends carry an FC06 claim source proving sha256(preimage) opens the frozen hashlock AND the buyer signed. Supplying the digest itself is a rejection vector, so the residual demonstrably hashes rather than compares. |
| W10-D005 | MED | cardalog | FC00 | Always-accept via FACT/THRESHOLD residual fold, not pure unit | port.clog | — | **closed** (2026-08-17) — FC00 is now `always_accept.`, lowering to a residual that binds the context, adds no guard of its own, and halts on unit (it still carries the shared S-02 purpose gate, added 2026-08-18). The old form reached accept by folding a zero payment against a zero threshold, which decided the right answer for the wrong reason. |
| W10-D006 | MED | karda | FC00 | Always-accept via TABLE THRESHOLD 0 residual | port.karda | acceptable teaching residual | **closed** (2026-08-17) — the tabular dialect is retired; FC00 is now `&/ ()`, the empty and-reduction, compiling to a genuine unit-halt residual rather than a threshold fold. It stamps `[RESIDUAL-SC]`; since 2026-08-18 it also carries the shared S-02 purpose gate, so the stamp is literal rather than caveated. See the S-02 and R5 dossiers. |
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

<!-- C32-GENERATED-BEGIN -->
<!-- Generated by the C32 checker; manual text is outside this block. -->
- Census: 32 cells, all declared L0; sources: 134; Aiken references: 10.
- Shared corpus per language: PasCard 18, AdaBasic 18, Karda 18, CardaLog 18 (equal by gate); showcases 37/10/2/5.
- Semantic kernel: 76 semantic cases + 54 derived ABI cases.
- Acceptance boundary: source census only. No source review, compilation, artifact, or promotion claim.
<!-- C32-GENERATED-END -->
