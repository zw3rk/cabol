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

1. **`CabolBlaster/Spec.lean` (24/24)** — WO-D2b (`516aab5aa`) + D-INT
   (`5ac30416d`): the nine audited partial ops in the Spec prelude are
   Option-totalled (`cabolDataConstrTag : Option Integer`, `… => none`
   arms; the ListTail empty arm fails like CEK; no silent defaults).
   Verified: 23/24 Spec hunk sets are prelude-only (byte-identical across
   fixtures); **ctf-08 carries 2 further Spec hunks** (Spec.lean
   `@@ -1552,9 +1551,13` / `@@ -1567,6 +1570,10`) wrapping its 4
   census-exercised call sites with none-default unwrap arms
   (`none => Data.Constr 0 []` / `none => 0` at the typed positions),
   guarded by the item-2 hypotheses — Muse G5 r1 verified the hypotheses
   cover all 4 unwrap sites. G3-r2-reviewed theorem-semantics changes.
2. **`CabolBlaster/Theorems.lean` + `Obligations.lean` + the 2 ctf-08
   Spec use-site hunks (ctf-08 only)** — WO-D2b's
   `theorem_partial_op_precondition_guards` (D-INT: shape-only
   `Data.Constr _ fields`): the census-identified
   datum-shape validated-precondition hypotheses for ctf-08's
   DATA-CONSTR-TAG / DATA-CONSTR-FIELD-DATA chains. Intended; supervisor +
   Muse G3 review.
3. **Artifacts `.uplc`/`.flat`/`.single-cbor.hex` (23/24)** — the September
   defect-remediation compiler fixes between the baseline and HEAD
   (`git log 011c428e5..HEAD -- src/kernel src/cps src/uplc src/parser
   src/backend`: DEF-A/B/C/D series — CPS binder freshening/splice fixes,
   backend binder-name hygiene; each an individually reviewed commit).
   Muse G5's normalized residual analysis: the deltas are uniformly added
   `[(lam …]` wrappers + `[f_headList]/[f_tailList]` bindings + delay/error
   re-wrap + re-bracketing, with ZERO constant/builtin changes (builtin
   counts identical 24/24; ctf-09's `.uplc` residual is pure renumbering
   and its `.flat`/`.hex` are byte-identical — a determinism cross-check).
4. **`manifest.json` + `README.md` (24/24)** — follow-on metric embedding
   only: the single manifest hunk changes just `uplcTextBytes`/
   `uplcTextLines` (24/24; ctf-09 bytes only; values match the README
   profile lines); no toolchain/buildTargets/requirements/dependency-rev/
   proof-target changes (G5-verified).

## Sequencing note (G5 P1-3/P1-4)

G5 r1 ran while Muse G3 was still in flight and independently confirmed
G3's P2-1 (`cabolDataListTail` identity defect — zero corpus call sites
today, but ships in pinned bytes). Sequence: D-INT corrective (G3 P2-1/P2-2)
integrates → G3-r2 fresh review ACCEPTs at the exact revision → candidates
REGENERATED at that revision with a delta addendum classifying D-INT's
hunks → G5-r2 → repin.

## Repin proposal (G5 P1-5 acceptance law)

Every delta is classified and maps to reviewed, committed source changes;
nothing unexplained remains. Repin acceptance, in order:
1. Record the exact candidate source revision; build `cabol.exe` from it.
2. `--emit` rows MUST equal an INDEPENDENT anchor table computed directly
   over the reviewed candidate trees (digest reimplementation per the
   frozen domain spec); any row mismatch aborts the repin.
3. Only then run the identity gate twice from clean generation; both runs
   exit 0 against the repinned file (header line + row order preserved).
Repin executes ONLY after Muse G5-r2 ACCEPT. Post-B4: identity joins the
fast aggregate as a required gate (G5 P3-2, tracked).

## Round-2 addendum (post-D-INT regeneration)

Candidates regenerated at the post-D-INT revision (D-INT = G3 P2-1/P2-2).
Fresh diff pack in `r2/`. Census UNCHANGED in shape: 22×6, ctf-08×8,
ctf-09×4, zero added/removed files. D-INT's edits modify only the CONTENT of
already-classified hunks: the Spec prelude's `cabolDataListTail` arm
(`Data.List (_ :: tail)`, empty fails like CEK — appears in the 24/24
prelude hunk) and ctf-08's precondition guard text (`Data.Constr _ fields`,
shape-only). No new file class; no new attribution needed beyond naming
D-INT (commit 5ac30416d) alongside D2b in classes 1–2.

## Round-3 addendum (heartbeat raise, Wave-H pass-3 finding)

bank-11/12/13 elaboration hit Lean's internal whnf heartbeat cap (40000000)
after the D2b Option-totalling made generated matches heavier; the deep-pin
path already runs 80000000. Generator emissions raised 40000000→80000000
(src/blaster_scaffold_internal.ml ×3; structural PRODUCT_CAP + theorem pins
updated; the axiom-policy allowlist pins deep-pin files only — unchanged).
Identity regenerated at the raised revision: anchored repin per the
acceptance law (emit rows == independent anchor table over retained trees,
24/24; header+order preserved); delta vs round 2 = exactly the heartbeat
lines in Prepared/Theorems emissions (verified: Spec unchanged, 0 new
hunks). Identity gate run twice from clean generation below.
