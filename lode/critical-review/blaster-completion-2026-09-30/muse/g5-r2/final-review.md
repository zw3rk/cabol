# Muse Gate 5 round 2 — identity delta review + repin decision

**Result:** the r2 trees, r2 diff pack, and G3-r2 ACCEPT are all sound — census reproduced from tree bytes 24/24, baseline precondition re-verified 24/24 with my own digest reimplementation, r1→r2 delta proven to be exactly the two D-INT edits and nothing else. But the controller's claim that "ctf-08's 2 extra Spec hunks" were classified is false: round-1 P1-1's exact edit was never applied, and ANALYSIS.md line 36 still carries the verbatim false sentence. One P1 remains, so the repin law's own premise ("every delta is classified") does not yet hold. Doc-only fix, no regeneration needed.

## P1 findings (block ACCEPT)

**P1-1 (round-1 P1-1 unresolved) — the 2 extra ctf-08 Spec hunks are still unclassified and item 1 is still false.**
The r2 pack still contains them ([ctf-08 diff](lode/critical-review/blaster-completion-2026-09-30/identity-review/r2/ctf-08-lending.diff), Spec.lean `@@ -1552,9 +1551,13` / `@@ -1567,6 +1570,10` — same headers as r1, content byte-identical r1→r2). [ANALYSIS.md:36](lode/critical-review/blaster-completion-2026-09-30/identity-review/ANALYSIS.md) still reads `Verified: the Spec hunks contain ONLY these prelude changes.`, item 2's scope is still `Theorems.lean + Obligations.lean` only, and the file contains zero mentions of `1552`/`1567`/`use-site`/`call-site`. The round-2 prompt's "2 extra Spec hunks classified" assertion is therefore incorrect. The hunks themselves remain semantically coherent per r1 (4 unwrap sites, now guarded by shape-only hyps), so this is purely the documentation correction r1 prescribed.
*Required:* apply r1-P1-1's exact edit verbatim (item-1 replacement + widen item 2 to `Theorems.lean + Obligations.lean + the 2 ctf-08 Spec use-site hunks`). No tree/pack change; re-review scope is the edited lines only.

## P3 findings (non-blocking; fix with the P1-1 touch)

**P3-a — Addendum misquotes the guard literal.** It says guard text is `` `Data.Constr _ fields` ``; tree bytes and all 8 r2 `+` lines say `some (Data.Constr _ _)` (4 in Obligations, 4 in Theorems; old `Constr 0` text survives only in the 4 `cabolSpendingDatum` linkage-root lines, a separate mechanism correctly left alone). `Data.Constr _ fields` occurs exactly once in the r2 ctf-08 diff — a prelude-hunk *context* line. Substance ("shape-only") is true; correct the literal while the file is open.

**P3-b — `muse/g3-r2/final-review.md` contains draft debris** (prompt echo on line 1, garbled mid-section with a split `VER`/`DICT: ACCEPT`). The clean final section and sole `VERDICT: ACCEPT` (:419) are intact, `muse.exit=0`, ledger consistent — verdict stands, hygiene only.

**P3-c — Ledger process gaps (as G3-r2 already noted):** task `D2b` still `status: running`, no D-INT entry, and the G3 gate record names no revision hash. The functional requirement is met by content-binding (below); recommend the controller name the post-D-INT revision hash in the ledger.

**P3-d — Addendum says D-INT is named "alongside D2b in classes 1–2" but classes 1–2 still name only D2b** (`516aab5aa`); commit `5ac30416d` appears only in the addendum. Fold the naming into the P1-1 edit. (Revision-identity itself is unverifiable here — no git access, same disclosed limitation as r1/G3-r2.)

## Round-1 P1 resolution status

- **P1-1:** NOT resolved (see above) — the single ACCEPT blocker.
- **P1-2 (manifest):** Resolved. Item 4 rewritten as prescribed; I verified leaf-exact from tree bytes: only `/proofPreparation/uplcTextBytes`+`/uplcTextLines` differ 24/24 (ctf-09 bytes-only), values match README profiles in both trees, builtin counts unchanged 24/24.
- **P1-3 (G3 verdict):** Resolved. Ledger: `G3-theorem-semantics: ACCEPT (r2, after D-INT; muse max)`; `muse/g3-r2/` holds prompt, exit-0 marker, 1.2 MB review transcript, and final `VERDICT: ACCEPT`. Content-binding verified: r2 trees contain exactly the ACCEPTed D-INT semantics, and the r1→r2 pack delta is exactly D-INT (below) — no unreviewed semantic entered the pinned bytes.
- **P1-4 (ListTail):** Resolved. `| Data.List (_ :: tail) => some (Data.List tail)` + `| _ => none` in the 24/24 prelude hunk (pack sha1-of-24 identical) and 24/24 tree Specs; old arm zero hits in trees, `src/blaster_spec_internal.ml:943`, and both pin files; G3-r2 ruled explicitly with CEK-failure consistency evidence.
- **P1-5 (repin binding):** Resolved as procedure. The law now orders: (1) record exact revision + build, (2) `--emit` rows MUST equal an independent anchor table over the reviewed trees or abort, (3) double clean-gate exit 0 with header + row order preserved. It is operationalized by the r2 anchor table below (r1's table is 24/24 superseded, as expected). R1 P2-1 mechanics and P3-1 attribution-narrowing are also addressed (item 3 names only CPS/binder fixes).

## Independent verification highlights

- **Census from tree bytes:** 22×6, ctf-08×8, ctf-09×4, 0 added/removed, 14 files/tree; pack `changed files:` summaries match trees 24/24.
- **Byte-identical 24/24:** Prepared, Optimize, Diagnostics, `lakefile.lean`, `lean-toolchain`, `CabolBlaster.lean` (change frequency 0); ctf-09 `.flat`/`.hex` identical, `.uplc` differs (renumber-only per r1, hunk byte-identical r1→r2).
- **r1→r2 confinement:** all differing lines across all 24 fixtures are exactly 24× prelude-arm + 8× guard lines (`Constr 0` → `Constr _ _`); artifact/manifest/README sections byte-identical. D-INT touched classified-hunk contents only (the unclassified Spec use-site hunks were untouched, hence still pending P1-1 prose, not new substance).
- **Digest proof:** my independent `tree_sha256` reimplementation reproduces all 24 committed baseline hashes, then yields the r2 table.

## Commands run (all read-only; generator never executed)

Reads: `muse/g5/final-review.md`, `ANALYSIS.md`, `ledger.json`, `muse/g3-r2/{prompt,final-review}.md`, `muse.exit`, `muse.stderr.jsonl`, `scripts/test_blaster_generator_identity.py` (digest spec), `test/blaster_generator_identity.sha256`. `grep -a` hunk maps per diff; `sed` reads of Spec/guard/manifest/README hunks; `diff -a` r1-vs-r2 per fixture (counts + full line-pattern assertion); `/tmp/g5r2.py` (baseline 24/24 reproduction, r2 anchors, tree-vs-pack census), `/tmp/g5r2b.py` (prelude-hunk/tree-region sha, arm counts), `/tmp/g5r2c.py` (manifest leaf-diff, README match, builtin counts), `/tmp/g5r2d.py` (ctf-08 hunk map, guard counts, sensitive-file frequencies, ctf-09 artifacts); `src` arm/guard greps; r1-vs-r2 anchor comparison. No builds, no Lean/Lake/Nix, no `--emit`/`--keep` runs.

## Frozen syntax + claims statements

Frozen: tree digest = `sha256(DOMAIN || Σ len‖relpath ‖ len‖content)`, `DOMAIN=cabol.blaster-generator-tree/v1\0`, `>Q` length prefixes, path-sorted, 14 files/tree; gate regenerates via `cabol compile -O3 <src> -o <uplc> --blaster <project>` and compares per label. No CABOL syntax/grammar change anywhere in this delta (generator templates + pins only). Claim 1: prelude part TRUE (24/24 byte-identical, ListTail fixed), "ONLY prelude" still FALSE (P1-1). Claim 2: Theorems/Obligations TRUE incl. shape-only guards; scope still excludes the Spec use-site hunks (P1-1). Claim 3: TRUE as narrowed (r1→r2 artifact-identity inherits r1's residual analysis). Claim 4: TRUE leaf-exact. Addendum: census TRUE, D-INT confinement TRUE, guard literal FALSE (P3-a). Repin law: correctly anchored procedure; premise "every delta classified" FALSE until P1-1's edit lands. Unverifiable (no git, disclosed): commit hashes `516aab5aa`/`5ac30416d`, suite-green claims.

## Independent r2 candidate-digest anchor (must-match for `--emit`, committed-file order)

```
d14314a77c0953235ef070c025eaaea6083e29a855f98c9badba823347c693d6  ctf-01-sell-nft
784458b7830df7a98f329918b66265f505d4d415865e88a6a76f296ae555464a  ctf-02-vesting
867448f18c44ba06d4b9e1774f6185137b98b0b14519f127d9f03c1ab296d2e9  ctf-03-multisig-treasury
eadd80b60bfa91b2b7d80e585a7c2f6850b982baa5d6bacae5f7a92a47c472e5  ctf-04-tipjar
8b58798e149bd8ac84664d662a02f753eb141c88019e77fb6588ebdcf8917109  ctf-05-purchase-offer
0d8e78c6bc17d355fd0fa4a8a623fe17e7bc6c8b05e941dab9951b3aaddede0b  ctf-06-tipjar-v2
6dec1bb48bb9312b3f5704bff8ae122ef0258911b4bc9a9ca93124c915e91ca8  ctf-07-multisig-treasury-v2
3ba44f41949de5772f8390190b96b37b6123104261267aa633362b06edc7b05a  ctf-08-lending
6478217df395e968ace8c09137d2d8a131a4f983c06621e1a7a50a73e0410d87  ctf-09-multisig-treasury-v3
5eda1e44a42820799ed8712cbb9839c0f16c4d9028c253b741e610f7a57706fb  ctf-10-king-of-cardano
9b03db784e0900d0a1aa3ad33d0fb7391c86a379c487d7be9e45a5d0ca6cba37  bank-00-core-invariant
382322f762e2a4d8a2815186c31e6c917e6369b302962aa7df8f7cbb58c96c3c  bank-01-deposit
1ef50c8bc586dd7222aff329a061894e4cf4d88d79616c60a09e3343cff39273  bank-02-mutual-exclusion
ef09c8c163f2c4dfe5e5df027b635587460636d8fd62a2a5864613fccb7d6950  bank-03-increase-balance
4e269898b8b25cc6744ca40d5871a7975ee5d15faa6063dc9461cf86488e71e6  bank-04-lifecycle
5934502aaa8d86c5df949768f0b8bb647457c24c96d0403313ba48c8b9c2a03c  bank-05-misconfiguration
ee175866470a96b1cca168dc425c62858d7a1595a8583f9d9a5df974f9abb8ad  bank-06-free-mint
5607f23d88e473b1f7ecfcd914b2752ea87823d5091904ed929a9a03b2ff2c73  bank-07-no-mint-no-problem
cd73ad954b5505da54db6429f6877e784d0b990abb8b319117b60b1475db2177  bank-08-self-collision
937defe70d7a78fe9741aebc5382ebdf9876c89fd0aca0adbc0cbc25d37a88f4  bank-09-twin-bank
0b5e2bcc92980a597747a6dbb88416117c9eccbb5c5159a3ecfd6530977832fb  bank-10-transfer
f06caf05843dd034382ca1061a4d58b8c545da8572b1b1ce5718b10922c1eb56  bank-11-cheques
a6c7c6bb734024955dc652d868269e12166cfa988cd77bd6dab2665ee7a6e6f1  bank-12-free-pass
c68c55d85d2202c91582feaeabad11993d463cd3b36d816b5f24e641ea708e4e  bank-13-almost-there
```

Repin is not yet authorized: apply the P1-1 exact edit (plus the one-literal P3-a correction in the same touch), confirm the edited lines, and the repin may then proceed exactly per the law with the table above — no regeneration or tree re-review required.

VERDICT: REVISE
