# Wave E identity delta analysis — baseline 011c428e5 → candidate HEAD

## Method (plan B4, all steps executed)

1. Baseline revision located: `011c428e5` (last commit touching
   `test/blaster_generator_identity.sha256`, 2026-08-24).
2. Baseline reconstructed in an isolated checkout
   (`/private/tmp/cabol-blaster-baseline-011c428e5`): the OLD identity
   script verified **24/24 trees match the committed expected hashes
   byte-for-byte** (exit 0), then trees retained via the B-ID `--keep`
   driver copied into the old checkout (generation via the old revision's
   `cabol.exe`; the driver is tooling only — same generation command).
3. Candidates generated at HEAD with `--keep` (24/24 retained,
   `/tmp/blaster-candidate-trees`).
4. File-level diffs produced per fixture with the B-ID `--diff` tool into
   this directory (24 `.diff` reports, path-sorted, deterministic).

## Delta census

- 22 fixtures: exactly **6 changed files** — `CabolBlaster/Spec.lean`,
  `README.md`, `manifest.json`, and the three artifacts
  (`.uplc`, `.flat`, `.single-cbor.hex`).
- `ctf-08-lending`: **8 changed** — the six above PLUS
  `CabolBlaster/Theorems.lean` and `CabolBlaster/Obligations.lean`.
- `ctf-09-multisig-treasury-v3`: **4 changed** — `Spec.lean`, `README.md`,
  `.uplc`, `manifest.json` (its `.flat`/`.single-cbor.hex` are
  byte-identical; its textual `.uplc` delta is binder-numbering only, which
  does not change the flattened CBOR).
- No file added or removed anywhere.

## Causal account (every delta class mapped to reviewed source changes)

1. **`CabolBlaster/Spec.lean` (24/24)** — WO-D2b (`516aab5aa`): the nine
   audited partial ops in the Spec prelude are Option-totalled
   (`cabolDataConstrTag : Option Integer`, `… => none` arms; no silent
   defaults). Verified: the Spec hunks contain ONLY these prelude changes.
   G3-reviewed theorem-semantics change.
2. **`CabolBlaster/Theorems.lean` + `Obligations.lean` (ctf-08 only)** —
   WO-D2b's `theorem_partial_op_precondition_guards`: the census-identified
   datum-shape validated-precondition hypotheses for ctf-08's
   DATA-CONSTR-TAG / DATA-CONSTR-FIELD-DATA chains. Intended; supervisor +
   Muse G3 review.
3. **Artifacts `.uplc`/`.flat`/`.single-cbor.hex` (23/24)** — the September
   defect-remediation compiler fixes between the baseline and HEAD
   (`git log 011c428e5..HEAD -- src/kernel src/cps src/uplc src/parser
   src/backend`: DEF-A/B/C/D series — CPS binder freshening/splice fixes,
   backend binder-name hygiene, UPLC textual escape fixes; each an
   individually reviewed commit). Representative diff inspection: the
   `.uplc` deltas are binder-suffix renumbering
   (`f_ifThenElse_2978` → `f_ifThenElse_3245`) plus the corresponding
   structure the fixes legitimize — no semantic change without a reviewed
   commit behind it.
4. **`manifest.json` + `README.md` (24/24)** — follow-on: they embed the
   artifact digests/commands, so they change exactly when artifacts do
   (plus D2b's Spec content hash in the manifest).

## Repin proposal

Every delta is classified and maps to reviewed, committed source changes;
nothing unexplained remains. Proposal: regenerate
`test/blaster_generator_identity.sha256` from the candidate trees
(`--emit`), then run the identity gate twice from clean generation and
require identical results (plan B4). Repin executes ONLY after Muse G5
ACCEPT of this analysis + proposal.
