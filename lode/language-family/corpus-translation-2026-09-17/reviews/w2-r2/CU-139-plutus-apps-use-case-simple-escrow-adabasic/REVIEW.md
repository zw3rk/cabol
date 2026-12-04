# VERDICT: ACCEPT — CU-139-plutus-apps-use-case-simple-escrow × adabasic (W2 round 2, final)

- reviewer: **moonshot-kimi/k3** (Kimi K3, `moonshot-kimi` provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (workspace instructions); review-round
  label per the ask: W2-r2 (campaign plan L-5: revise round 1 of ≤2 — this is the **final** round for
  this artifact); checks executed and dossier written 2026-09-26.
- campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
- repo HEAD at review: `811403f2302c007aac0c33f40d6bf8dfb0af1e23` ("corpus-idiomatic: W2 revise
  round 1 (L-5) — 39 artifacts corrected per Kimi reviewer dossiers, gates re-run", 2026-09-26
  18:09:58 +0900), branch `integration/corpus-idiomatic-translation-20260917`; no branch switch, git
  read-only only (`git log`, `git show`, `git rev-parse`).
- artifact under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.abas`
  sha256 `78f716b4b35f42a8498e674a7d8f953a6b75d4e05aaa0be82f321b493dff7b19` — **verified by my own
  `shasum -a 256` this session; matches the ask's pin and the round-1 dossier's as-reviewed pin
  byte-for-byte.** The round-1 verdict prescribed no artifact-byte change, and none occurred.
- **coverage recording: accepted-pending-route** — `a6_confirmed: true` (§6): every locked-surface
  form the artifact uses is fixture/authority-sanctioned and the pre-lock route rejection is
  reproduced byte-for-byte and logged in the regenerated VERIFICATION.md; the parse is exit 1
  (rejected by the pre-lock route's dotted-name demand), so `parse_clean_confirmed: false`.
- write-set law honored: my only writes are `REVIEW.md` + `SHA256SUMS` inside this dossier directory
  (`reviews/w2-r2/CU-139-plutus-apps-use-case-simple-escrow-adabasic/`, created with `mkdir -p`). No
  campaign ledger was modified — `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` was read once,
  read-only, for header/ledger consistency. No `src/`, `test/`, `Makefile`, `examples/` (beyond
  reading), or locked-surface-migration file was created, modified, or staged. The artifact and its
  unit companions were not modified. No corpus code was executed. No `dune build` / `make` was run;
  the parse check used the pre-existing `_build/install/default/bin/adabasic` exactly as the ask
  prescribed.
- bias control: the translator's self-report was not requested and is not in the repo.
  `SOURCE.md`/`LIMITATIONS.md`/`VERIFICATION.md` were treated as controller-assembled claims to
  audit; none was credited as proof.

## 0. Verdict in one paragraph

**ACCEPT.** The round-1 dossier's single blocking finding (F-1, class 3, ABA-22: the LIMITATIONS.md
adabasic section claimed "Redeem arm fails closed (ABA-22 rung b)" without the mandated net
acceptance relation sentence) is corrected **exactly as prescribed**: the revised section now closes
with the sentence "Net acceptance relation: strictly stronger than the source — the artifact rejects
every Redeem the source accepts, and on source-decodable datums the Refund legs are decision-exact
on finite validity classes, modulo the disclosed PosInf/empty-range tick and the datum-schema
narrowing at the DIM." (LIMITATIONS.md:16) — verbatim the round-1 prescribed text, consistent with
the artifact banner (.abas:70-76), and now in parity with all four sibling sections. My byte-level
diff of the revised LIMITATIONS.md against the round-1 pinned bytes (via `git show c7aa7641c:…`)
confirms the correction is the **only** change to the adabasic section; the one other hunk is a
provenance-accuracy touch-up in the **cardalog** lane-uncertainty paragraph (sibling sections no
longer misdescribe CU-135/CU-138 as "accepted" — they were queued at authoring time), outside this
cell's correction scope and strictly more honest. The artifact bytes are untouched (hash identical
to round-1), so round-1's passing classes 1/2/4/5 stand on the same bytes, and the parse evidence is
reproduced this session (exit 1, diagnostic byte-identical). All six classes pass; round-1's two
systemic header-token observations (O-1/O-2) are carried as controller-level, non-blocking (§5).

## 1. Round-1 correction verification (the round-2 gate)

Round-1 had exactly one blocking finding. Verification:

| Finding | Prescribed correction | Revised bytes | Verdict |
|---|---|---|---|
| **F-1** (class 3, ABA-22; w2-r1 dossier §3): LIMITATIONS.md adabasic section (:7-17 as then) stated "Redeem arm fails closed (ABA-22 rung b)" (:9) without the net acceptance relation sentence that ABA-22 mandates for **every** LIMITATIONS language section (sections/adabasic.md:380-384: "Every LIMITATIONS language section must state the net acceptance relation against the source … DON'T: … claim fail-closed without the net relation sentence") | "add one sentence (e.g. after the :10 Redeem bullet or as a closing bullet): 'Net acceptance relation: strictly stronger than the source — the artifact rejects every Redeem the source accepts, and on source-decodable datums the Refund legs are decision-exact on finite validity classes, modulo the disclosed PosInf/empty-range tick and the datum-schema narrowing at the DIM.' … The artifact bytes require **no** change." | **Applied exactly.** Added as the closing bullet of the adabasic section (LIMITATIONS.md:16), verbatim the prescribed sentence. Artifact bytes unchanged (sha256 `78f716b4…dff7b19` identical to the round-1 pin — my `shasum -a 256`). | **CORRECTED** |

Evidence for the diff scope — my own run this session:

```
$ git show c7aa7641c:examples/.../CU-139.../LIMITATIONS.md | shasum -a 256
ef9553784886f535e50a9bf6308088dd10a4cba848ccbdcd2095cf98411c798b   (== round-1 dossier's pinned hash for the as-reviewed bytes)
$ git show c7aa7641c:…/LIMITATIONS.md | diff - examples/.../LIMITATIONS.md
15a16
> - Net acceptance relation: strictly stronger than the source — … (the F-1 sentence, verbatim)
43c44  (cardalog lane-uncertainty paragraph only: "accepted sibling CU-138" → "same-wave sibling
        CU-138 (W2; itself queued, w2-r1 review pending, no verdict recorded)"; "accepted at
        CU-135/CU-138" → "used at same-wave CU-135/CU-138 (W2; themselves queued, …)")
```

The adabasic section's only delta is the prescribed sentence. The cardalog hunk is a
controller-level accuracy fix in a sibling-language section (corrects an overstatement of sibling
review status — at authoring, CU-135/CU-138 were queued, not accepted); it does not touch this
cell's artifact, header, or adabasic record, and it makes the unit document more honest, not less.
Weighed and dismissed as non-blocking — not a divergence from the prescription.

Rule-text re-check this session: ABA-22 at sections/adabasic.md:380-384 (file hash `a7f5bde4…`,
unchanged since round 1) — the revised section now satisfies "state the net acceptance relation
against the source" with "strictly stronger," matching the banner's full statement (.abas:70-76) and
the sibling convention (cabol:22, cardalog:36, karda:51, pascard:62 in the revised numbering — all
carry net-relation sentences).

## 2. Re-score of the six rubric classes on the revised artifact

### Class 1 — fidelity (blocking): PASS, zero findings

The artifact bytes are identical to the bytes round 1 scored PASS after a full 188-line source read,
an independent Refund-fence re-derivation, and pinned-helper verification (w2-r1 dossier §1, §1.1).
I re-read the full artifact this session (124 lines) and spot-checked the policy-bearing mapping
against the corpus source (sha256 `04399cfe…c0b756`, my hash, unchanged): Refund signer leg
(SimpleEscrow.hs:121 → `REQUIRE EscrowDatum.Payee IN Ctx.Signers` .abas:112), Refund fence (:123 →
`REQUIRE Ctx.ValidityStart >= EscrowDatum.Deadline` .abas:116), Redeem fail-closed arm
(.abas:103-108), `CASE ELSE` totality (.abas:118-121), source leg order kept (signer before fence).
Datum-schema narrowing and both non-finite edge behaviors remain disclosed (banner :63-66, :78-90;
LIMITATIONS.md:11,13). No new fidelity surface was introduced by the revise (companion-only). PASS.

### Class 2 — surface legality (blocking): PASS, zero findings

Same bytes as round 1's form-by-form inventory (w2-r1 dossier §2): `CONTRACT … END CONTRACT`,
`TARGET PlutusV3`, `USES EscrowParamsV1`, `VALIDATOR`/`SPENDING CONTEXT`, `DIM … AS … = Ctx.Datum`,
`SELECT CASE REDEEMER` ladder with `REJECT`/`REQUIRE … IN Ctx.Signers`/`REQUIRE Ctx.ValidityStart >=
…`/`ACCEPT`/`CASE ELSE`, apostrophe comments throughout — each fixture- or Phase-8-authority
sanctioned; no invented syntax, no embedded UPLC, no pseudo-imports (A3/A7). Style authorities are
byte-unchanged since round 1 (rubric `cf881b7a…`, adabasic.md `a7f5bde4…`, PHASE8 HTML `454ed2ab…`,
locked fixture `964b9604…` — all my hashes this session). PASS.

### Class 3 — idiomaticity (quality): PASS, zero findings

The round-1 defect was a companion-record defect (F-1), now corrected exactly (§1). The artifact
proper was conforming then and is unchanged now: ABA-17 naming, ABA-18 layout, one REQUIRE per
policy condition in source order, LD-A4 SELECT CASE ladder — the canonical idiom for this policy
shape. PASS.

### Class 4 — honesty (blocking): PASS, zero findings

Round 1 audited every testable claim and found zero findings. The revise's deltas are honest: the
added net-relation sentence is true of the bytes (it restates the banner at .abas:70-76, which round
1 re-derived and confirmed); VERIFICATION.md was regenerated (hash `8186070f…`) with the same
adabasic gate content I reproduced independently (§6 below) — no fake verification data; the
cardalog uncertainty-paragraph edit removes an overstatement. Nothing overstated, no limitation
missing, no fabrication. PASS.

### Class 5 — license/provenance (blocking): PASS, zero findings (two carried observations)

Header block (.abas:1-12) unchanged (same bytes): all A1 fields present — unit-id, corpus-row
CC-0139, source-repo/commit/path/sha256 (sha matches my corpus hash), license Apache-2.0, purpose
spending, base-commit pin, lane/date, `reviewer: queued` — correct for the cell as reviewed (this
round-2 verdict is the first senior verdict to land on the revised bytes). A8 clean (Apache-2.0).
Carried from round 1, unchanged and still controller-level (not per-cell corrections):

- **O-1 (systemic):** header :11 `lane: w2-cu-0139-adabasic` (zero-padded) vs ledger row
  `"lane": "w2-cu-139-adabasic"` (my read-only grep this session) — wave-uniform convention
  divergence; same disposition as w2-r1 O-1.
- **O-2 (systemic):** header :10 `date: 2026-09-24` (lane authoring date) vs SOURCE.md:12
  "Translation date: 2026-09-26" and the ledger row date 2026-09-26 (controller assembly/gate
  date) — both dates recorded, roles consistent; same disposition as w2-r1 O-2.

### Class 6 — parse evidence (blocking): PASS; **a6_confirmed = true**, parse_clean_confirmed = false

VERIFICATION.md (regenerated 2026-09-26, "regenerated after W2 revise round 1", :3) records for
adabasic (:11-14): command `dune exec adabasic -- parse <artifact>` (executed via
`_build/install/default/bin/adabasic`), exit 1, mechanical state `parse-rejected-route-prelock`,
diagnostic `…abas:93:1: [ABAS-E2101] TARGET requires a dotted target name`. My own reproduction this
session, exact ask-prescribed command from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-139-plutus-apps-use-case-simple-escrow/CU-139-plutus-apps-use-case-simple-escrow.abas:93:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Exit 1, diagnostic byte-identical to VERIFICATION.md:14, to the ask's recorded mechanical state, and
to the ledger row's diagnostic field (read-only grep). A6 determination (rubric §5): (a) the
rejecting line :93 `TARGET PlutusV3` is the locked fixture's own spelling (fixture :2) and every
form in the artifact is fixture/authority-sanctioned (§2); (b) the failure is reproduced and logged.
**a6_confirmed: true.** Recommended recording: **accepted-pending-route** — never weaken the
artifact to satisfy the pre-lock route.

## 3. Checks run (all this session; each passed unless stated)

1. `shasum -a 256` artifact → `78f716b4…dff7b19` = ask pin = round-1 as-reviewed pin ✓ (artifact
   bytes untouched by the revise, as prescribed)
2. `git show c7aa7641c:…/LIMITATIONS.md | shasum -a 256` → `ef955378…c798b` = round-1 dossier's
   pinned as-reviewed hash ✓; `git show … | diff - <revised LIMITATIONS.md>` → two hunks: the
   verbatim F-1 sentence added at adabasic :16; one cardalog uncertainty-paragraph accuracy fix.
   Correction scope verified exact ✓ (§1)
3. `shasum -a 256` revised companions: LIMITATIONS.md `1393bdce…c2d8` (changed — the revise),
   SOURCE.md `28f3cad7…0cfe` (unchanged from round-1 pin), VERIFICATION.md `8186070f…4bac`
   (regenerated, adabasic gate content reproduced independently) ✓
4. `_build/install/default/bin/adabasic parse <artifact>` → exit 1, diagnostic reproduced
   byte-for-byte ✓ (§6); no build run (pre-existing binary, per the ask)
5. `shasum -a 256` corpus source → `04399cfe…c0b756` = header/SOURCE.md/round-1 pin ✓; locked
   fixture → `964b9604…f649d9` = style-guide pin ✓; style authorities (rubric `cf881b7a…`,
   sections/adabasic.md `a7f5bde4…`, PHASE8 `454ed2ab…`) byte-identical to round-1 pins ✓
6. ABA-22 rule text re-read at sections/adabasic.md:380-384 (net-relation sentence mandate) ✓
7. Full reads this session: revised artifact (124 lines), revised LIMITATIONS.md (70 lines),
   SOURCE.md, regenerated VERIFICATION.md, REVIEW-RUBRIC.md, round-1 REVIEW.md + SHA256SUMS
8. Ledger (read-only): `grep CU-139 corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` → five rows;
   adabasic row: artifact_sha256 `78f716b4…` ✓, parse_exit 1, diagnostic matches, review "REVISE (W2
   round 1) — corrections applied; round-2 re-review queued", state "mechanical-gate-passed" ✓
9. `git log -1` → HEAD `811403f23` (the W2 revise-round-1 commit); `git rev-parse --abbrev-ref HEAD`
   → `integration/corpus-idiomatic-translation-20260917` (read-only; no branch switch, no staging) ✓

## 4. Not checked / not done

- No `dune build` / `make` (forbidden by the ask); the parse used the pre-existing installed binary
  exactly as prescribed.
- No corpus code executed (read/hash only).
- Pinned-helper citations in the plutus checkout (`c3077e3665ff`) were **not** re-grepped this
  session: the artifact bytes carrying those citations are identical to the bytes round 1 verified
  line-by-line, and the revise touched no citation. Round 1's verification (w2-r1 dossier §4,
  checks 6-7) stands on unchanged bytes; reported here as inherited-from-round-1-on-identical-bytes,
  not as re-run.
- The corpus source was hashed but not re-read line-by-line in full this session (round 1 read all
  188 lines; the file hash is unchanged and the artifact bytes are unchanged, so no fidelity claim
  shifted).
- Sibling-language artifacts of this unit are out of scope for this per-artifact review; their
  LIMITATIONS.md sections were read only to confirm ABA-22 net-relation parity and to weigh the
  cardalog-paragraph edit.

## 5. Verdict law application (final round)

Plan L-5: this is revise round 1 of ≤2 — the final round. The single round-1 blocking correction
(F-1) is applied exactly (§1); all six rubric classes pass on the revised unit (§2); no class-4
trigger (nothing fabricated or dishonest — the revise's one extra edit removes an overstatement).
**Verdict: ACCEPT**, coverage recording **accepted-pending-route** (a6_confirmed true; parse exit 1
on the sanctioned fixture spelling `TARGET PlutusV3`, reproduced and logged). Carried, non-blocking:
systemic header-token observations O-1/O-2 (controller-level wave conventions, unchanged from round
1).
