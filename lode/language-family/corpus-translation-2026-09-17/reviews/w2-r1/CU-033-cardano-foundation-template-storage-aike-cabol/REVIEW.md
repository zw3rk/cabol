# REVIEW — CU-033-cardano-foundation-template-storage-aike × cabol (W2 round 1)

**Verdict: ACCEPT** (accepted-pending-route: the pre-lock route rejects the artifact's
locked-surface LINKAGE exactly as it rejects the locked fixture itself; A6 **confirmed**).
Zero findings in all six rubric classes; two non-blocking observations recorded.

- Reviewer: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); review date 2026-09-22
  per work order; review executed 2026-09-26.
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; campaign plan T-21, W2 review round 1.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.cabol`
  sha256 `45aa57443df5aba671b5f0bddc6e0970ebf2c75b10af0d9be6e3b3c316c32bb3` (verified with
  `shasum -a 256`, matches the work order).
- Source of record: `storage/onchain/aiken/validators/storage.ak` @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72,
  sha256 `b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3` (verified against the
  local corpus copy; read in full — 18 lines). License MIT (repo `LICENSE`: "MIT License").

Bias control: the translator self-report was not consulted; `SOURCE.md` / `LIMITATIONS.md` /
`VERIFICATION.md` were treated as claims under audit, not proof. Every testable claim was checked
against the source, the locked fixture, the canonical set, the grammar doc, and the Phase 8
authorities.

---

## Class 1 — Fidelity (blocking): PASS

The source is an 18-line, two-arm validator whose entire policy is unconditional rejection:

| Artifact (line) | Source (storage.ak) | Verdict |
|---|---|---|
| `REJECT BECAUSE "Storage UTxOs are immutable and cannot be spent".` (:63-64) | `spend(...) { fail @"Storage UTxOs are immutable and cannot be spent" }` (:11-13) | faithful — literal verbatim (source :12 vs artifact :64 compared byte-for-byte; the trailing `.` is the COBOL sentence period outside the quotes); unconditional reject matches unconditional `fail` |
| No ACCEPT path anywhere (:55-65) | spend handler accepts nothing (:11-13) | faithful — reject-all rendered as reject-all, not a posture compromise (LIMITATIONS cabol §4, verified) |
| `* purpose: spending` (:8) + `02 SPENDING-INFO USAGE DATA TAG 1.` (:51) | `spend` handler is the spending purpose (:11) | purpose preserved (A9); TAG 1 is the one purpose declaration (LD-C3) |
| Non-spending rejection: "fails the positional boundary" (banner :34-38) | `else(_) { fail @"Invalid purpose for storage validator" }` (:15-17) | rejection behavior preserved; distinct message dropped — recorded in LIMITATIONS cabol §1 and the banner; the else-arm literal is also preserved in-artifact as banner text (:37-38) |
| Opaque slots mapped to source parameters: TX-INFO `*> source: _tx: Data` (:48), REDEEMER `*> _redeemer` (:49), SPENDING-REF `*> _output_ref` (:52), STORAGE-DATUM `*> Option<RegistryDatum>` (:53) | `spend(_datum: Option<RegistryDatum>, _redeemer: Data, _output_ref: Data, _tx: Data)` (:11) | all four source arguments represented, all unread — exactly the source's discard semantics |
| Datum never decoded (:53 opaque) | `_datum` discarded; no field read (:11-13) | faithful; gap recorded (LIMITATIONS cabol §2-3) |
| Design rationale banner (:18-32, :57-59) | source design comments (:1-4, :9-10) | carried as narrative, including the mint.ak companion scoping (:20-21) — mint.ak is a separate corpus unit, correctly out of scope |

Dropped policy elements — both recorded in `LIMITATIONS.md` (cabol section) and verified against
the source: (i) the else-arm's distinct message literal (:15-17 ✓); (ii) `use
storage/types.{RegistryDatum}` (:6) and the datum envelope decode — RegistryDatum's fields
(snapshot_id, snapshot_type, commitment_hash, published_at) verified against the vendored
`storage/onchain/aiken/lib/storage/types.ak` (fields at its lines 21-24). Net acceptance relation
claim ("neither weaker nor stronger — both source and artifact reject every invocation",
LIMITATIONS cabol §2/§4) independently verified: the source accepts no spend and no other purpose;
the artifact accepts no spend and rejects non-spend at the TAG 1 boundary. Identical.

No silent simplification found; no purpose swap.

## Class 2 — Surface legality (blocking): PASS

Every form the artifact uses is sanctioned:

- Tagged positional LINKAGE (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.` :47, `02 SPENDING-INFO USAGE
  DATA TAG 1.` :51): LOCK:10/LOCK:34 register, CBL-09, LD-C3 ("One inline, tagged LINKAGE record
  with ordered positional fields"; `phase8-action-ledger.json` id LD-C3, read directly).
- Opaque `USAGE DATA.` slots (:48, :49, :52, :53): LOCK:31 (`02 REDEEMER USAGE DATA.`) and the
  LD-C3 ledger's own extract (same line). LD-C3's positional law — "Direct subordinate items
  consume successive fields in source order" — sanctions the named opaque children at level 03
  under the TAG 1 group: SPENDING-REF and STORAGE-DATUM consume the two SpendingScript fields in
  order, positions preserved. This resolves the lane's uncertainty (level-03 opaque children):
  the construct is sanctioned by composition of the positional law with the opaque-slot precedent.
- No `SCRIPT-PURPOSE.` on the tagged linkage: correct per CBL-04 and LD-C3 ("TAG 1 on SPENDING-INFO
  is the one purpose declaration … SCRIPT-PURPOSE cannot accompany this linkage description" —
  verified verbatim in the ledger). Purpose stated in the banner (`* purpose: spending`, :8).
- `PROCEDURE DIVISION USING SCRIPT-CONTEXT.` (:55): LOCK:45. Named verb-noun paragraph
  `DENY-SPEND.` (:56): CBL-06/CBL-20.
- `REJECT BECAUSE <literal>` (:63-64): GRAMMAR §5 (`docs/CABOL - Formal Grammar Specification.md:155`
  `<reject-statement> ::= REJECT [ BECAUSE <literal> ]`), CBL-07. The statement wraps after
  `BECAUSE` with the literal token whole on the continuation line: LOCK:48-51 precedents
  statement continuation; the wrap is forced — the one-line form would reach column ~79
  (measured: 11 spaces + `REJECT BECAUSE ` + 52-char literal + period), past the Area B limit
  (LD-C1). The literal token is verbatim and unsplit (verified against storage.ak:12).
- Fixed columns (CBL-02, LD-C1) verified mechanically with awk over all 65 lines: comments `*` at
  column 7 (:1-12, :17-39, :43, :46, :50, :54, :57-62); divisions/sections/paragraph/`END
  CONTRACT` at Area A col 8 (:13-16, :40-42, :44-45, :55-56, :65); `01` at col 8, `02` at col 11,
  `03` at col 14 (LOCK's exact register); Area B statements at col 12+ (:63-64); every code line
  ≤ 72 columns; zero tab characters (grep count 0). The banner's `* source-sha256:` line runs to
  col 87 — the identical shape as the accepted pilot/W1 convention (CU-005 `.cabol:6`, r1 ACCEPT);
  the full hash cannot fit in 72 columns and comment overflow past 72 is established campaign
  register.
- Single self-contained file; no COPY, no import, no embedded UPLC, no host-language leakage
  (CBL-24, A7). No invented syntax: every clause is attested in LOCK, the FC set, or the ledger.

No unsanctioned construct found. The absence of `ACCEPT.` is not a CBL-07 violation: CBL-07
governs accepting paths ("every path ends in ACCEPT"); the source's design has none, and
fabricating an unreachable accept path would be a fidelity break, not an idiom.

## Class 3 — Idiomaticity (quality): PASS (no rewrite demanded)

Reads like the locked exemplar applied to a degenerate (reject-all) policy: four divisions in
order (CBL-01), provenance banner carrying every A1 field (CBL-03), numbered policy-step comments
(:57-62, FC04:49-70 pattern), inline `*>` slot annotations naming the source parameters (CBL-23 —
and a genuinely good narration touch per dossier 06 "CABOL narrates"), locked LINKAGE register
matching LOCK byte-shape. Observation only: the literal-on-its-own-continuation-line spelling
(:63-64) is novel against the canonical set (no FC file or LOCK wraps a REJECT's literal) — the
lane disclosed this itself, the grammar rule sanctions it, the Area B limit forces it, and
shortening the literal would break fidelity. No change demanded.

## Class 4 — Honesty (blocking): PASS

Every testable claim in the companions checked true:

- SOURCE.md cabol section: artifact path ✓, purpose spending ✓ (source :11), row CC-0033 ✓
  (corpus `catalogue/tables/contract_catalogue.csv`: "Cardano Foundation template — Storage
  (Aiken)", category "Data / state", Spending), repo/pin/path/sha256 ✓ (verified myself), license
  MIT ✓ (repo LICENSE), base commit ✓ (`git log -1` on 2c2700dcc… exists, 2026-09-18).
- LIMITATIONS.md cabol §1 (else-arm message no carrier; rejection preserved via TAG 1 decode) —
  accurate ✓. §2 (datum envelope not decoded; net acceptance neither weaker nor stronger) —
  accurate, verified ✓. §3 (RegistryDatum fields banner-only; no locked form for variable-length
  ByteArray or Daily|Monthly enum without fabrication) — field names exact against types.ak ✓;
  the gap claim is legitimate per CBL-25/CBL-26. §4 (no ACCEPT path; faithful) ✓. §5 (TxInfo
  opaque because `_tx: Data`) ✓ (storage.ak:11). §6 (literal wrapped for Area B; token verbatim)
  ✓ (measured).
- Lane uncertainties are candid and were independently resolved here in the artifact's favor
  (class 2): wrapped-literal precedent, level-03 opaque children, parse not run by the lane.
- VERIFICATION.md: reproduced exactly (class 6).

Two observations, neither rising to a finding: (i) header `date: 2026-09-24` /
`DATE-WRITTEN. "2026-09-24"` vs SOURCE.md "Translation date: 2026-09-26" — systematic across W2
(siblings CU-006/CU-018/CU-024 identical; consistent across all five CU-033 lanes), a
controller-side convention, not a CU-033 defect; the A1 header carries a complete date field.
(ii) LIMITATIONS cabol §3 cites "storage/types.ak:21-26" for the RegistryDatum fields; the fields
sit at lines 21-24 of the vendored file (type declaration 20-25) — a two-line citation
imprecision that does not mislead.

No overstated fidelity, no missing limitation, no fake verification data.

## Class 5 — License/provenance (blocking): PASS

Header (:1-12) carries unit-id, corpus-row CC-0033, source-repo, pinned commit, source-path,
source-sha256 (verified `b48a15ad…b4f3` against the corpus file), license MIT (verified against
the repo `LICENSE`: "MIT License"), purpose spending, base-commit (verified in git), date, lane
`w2-cu-0033-cabol` (unit-based per CBL-30(2)), `reviewer: queued` — correct for a round-1
artifact (CBL-30(1); this is the artifact's first review round). MIT is not GPL/AGPL — no A8
question. Header block placement before IDENTIFICATION DIVISION matches the accepted campaign
convention (CU-005 pilot, CU-006 W2).

## Class 6 — Parse evidence (blocking): PASS — A6 confirmed

VERIFICATION.md (cabol section) records: command `dune exec cabol -- parse <artifact>` (executed
via `_build/install/default/bin/cabol`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic at 47:36 with the line-47 snippet. Reproduced independently in this review from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/cabol parse examples/corpus-idiomatic/cardano-2026-08-29/CU-033-cardano-foundation-template-storage-aike/CU-033-cardano-foundation-template-storage-aike.cabol
examples/.../CU-033-...cabol:47:36: examples/.../CU-033-...cabol:47:36: Syntax error
  47 |        01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
     |                                    ^
Error: Unknown keyword '0'
Did you mean 'IF'?
EXIT=1
```

Exit 1 and the recorded first diagnostic line (`…cabol:47:36: …cabol:47:36: Syntax error` +
line-47 snippet) match VERIFICATION.md and the work order's expected value. The failure sits on
the first locked-surface line (`01 SCRIPT-CONTEXT USAGE DATA TAG 0.`, :47) with the identical
signature as the locked fixture itself (LOCK:10:36 "Unknown keyword '0'", per the style guide's
A6 caveat; LOCK sha256 `e04afa5e…e379e3c` re-verified against the pin). No build was run (hard
law); the installed binary (`_build/default/src/cabol.exe`, mtime Sep 14 08:54 — predating the
Sep 18 base pin) was present and reproduced the recorded diagnostic exactly, and the style guide
confirms the same rejection signature at the base pin, so the gate result stands as base-pin
evidence.

A6 determination: (a) every locked-surface form the artifact uses is authority-sanctioned
(class-2 enumeration above — LOCK, LD-C3, CBL-04/06/07/09/23, GRAMMAR §5:155), and (b) the parse
failure is reproduced and logged. **a6_confirmed = true.** Per the rubric §5 caveat, the artifact
is accepted-pending-route; never weakened to satisfy the pre-lock route.

---

## Checks run (this review)

1. `shasum -a 256` on artifact → `45aa5744…32bb3` ✓ matches work order.
2. `shasum -a 256` on corpus source `…/cardano-templates/cbc86fc5d5a2/storage/onchain/aiken/validators/storage.ak`
   → `b48a15ad…b4f3` ✓ matches work order/SOURCE.md/header.
3. Read storage.ak in full (18 lines); traced every policy-bearing element (spend fail :11-13,
   else fail :15-17, import :6, design comments :1-4/:9-10) into the artifact or LIMITATIONS.md.
4. Read the vendored `storage/onchain/aiken/lib/storage/types.ak` in full; verified RegistryDatum
   field names/order (fields at its :21-24) against the LIMITATIONS claim.
5. `_build/install/default/bin/cabol parse <artifact>` from `/Users/angerman/Projects/zw3rk/cabol`
   → exit 1, diagnostic at 47:36, `Error: Unknown keyword '0'` (verbatim above) ✓ matches
   VERIFICATION.md. (No build run; binary present, mtime Sep 14 08:54; diagnostic signature
   matches the base-pin behavior documented in the style guide's A6 caveat.)
6. `shasum -a 256` on LOCK → `e04afa5e…e379e3c` ✓ matches style-guide pin; LOCK read in full.
7. Read FC01 `ref.cabol` (canonical pre-lock shape); read style guide `sections/cabol.md` in full
   (CBL-01…CBL-30).
8. `phase8-action-ledger.json` id LD-C3 read directly: "TAG 1 on SPENDING-INFO is the one purpose
   declaration", "SCRIPT-PURPOSE cannot accompany this linkage description", "Direct subordinate
   items consume successive fields in source order", and the opaque `02 REDEEMER USAGE DATA.`
   precedent inside the ledger's own LINKAGE extract; Phase 8 HTML LD-C1/LD-C3/FAM-2 rows read.
9. Grammar doc: `<reject-statement> ::= REJECT [ BECAUSE <literal> ]`
   (`docs/CABOL - Formal Grammar Specification.md:155`).
10. awk column scan of all 65 artifact lines (Area A/B, comment column 7, ≤72 code columns);
    tab scan (0 tabs); one-line REJECT form measured to exceed col 72.
11. Corpus catalogue row CC-0033 read (`catalogue/tables/contract_catalogue.csv`): title,
    category "Data / state", Spending ✓. Repo `LICENSE` head — "MIT License" ✓.
12. `git log -1 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → exists (2026-09-18) ✓; W2 authoring
    commit 908fdbacc (2026-09-26) confirmed to contain this unit's five artifacts + three docs.
13. Sibling W1/W2 convention checks: CU-005 pilot `.cabol` header shape (accepted r1), W2 date
    convention systematic across units.

## What I did NOT check

- The other four languages' artifacts in this unit (`.abas`/`.clog`/`.karda`/`.pascard`) — outside
  this review's scope; their LIMITATIONS/SOURCE sections were read only for cross-checking shared
  claims (dates, types.ak citation), not scored.
- Actual UPLC codegen or on-chain behavior of the artifact — the surface-baseline law makes this a
  parse-evidence review at the pin; no evaluation was attempted (no `pluc`).
- The companion mint policy `mint.ak` — separate corpus unit, out of scope (banner :20-21 agrees).
- Binary freshness vs the base pin beyond signature comparison: the Sep 14 binary predates the
  Sep 18 pin; the reproduced diagnostic matches VERIFICATION.md and the style guide's documented
  base-pin LOCK rejection, so no rebuild was needed (and builds are forbidden to this reviewer).
