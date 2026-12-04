# Muse Gate 5 — generator-identity delta review

**Result:** the evidence pack is accurate and complete — census independently reproduced, pack integrity confirmed, baseline precondition independently re-verified 24/24. But the ANALYSIS prose contains two false statements, cites a G3 review that has no recorded verdict (ledger: pending), the repin procedure doesn't bind `--emit` output to the reviewed trees, and I found a suspected semantic defect in the pinned Spec prelude (`cabolDataListTail`). All fixable without regenerating — provided G3 ACCEPTs with no source change.

## P1 findings (block ACCEPT)

**P1-1 — ANALYSIS claim 1 is false: ctf-08 `Spec.lean` has 3 hunks, not just the prelude.**
`ctf-08-lending.diff:462` (`@@ -1552,9 +1551,13 @@`) and `:478` (`@@ -1567,6 +1570,10 @@`) add Option-unwrap call-site wrappers with `none => Data.Constr 0 []` / `none => 0` defaults. Claim 2 covers only `Theorems.lean`+`Obligations.lean`, so these Spec hunks are unclassified — an unexplained Spec change under B4 law. (The hunks themselves are coherent: I verified the 2 new hypotheses pin field-0 to `some (Data.Constr 0 _)`, covering all 4 unwrap sites. Classification gap, not a semantic gap.)
*Exact edit:* in [ANALYSIS.md](/private/tmp/cabol-blaster-g5-ws/review/lode/critical-review/blaster-completion-2026-09-30/identity-review/ANALYSIS.md), item 1, replace `Verified: the Spec hunks contain ONLY these prelude changes.` with `Verified: 23/24 Spec hunks are prelude-only (byte-identical); ctf-08 carries 2 further hunks (Spec.lean @@ -1552 / @@ -1567) wrapping its 4 census-exercised call sites with none-defaults, guarded by the item-2 hypotheses.` Widen item 2's scope to `Theorems.lean + Obligations.lean + the 2 ctf-08 Spec use-site hunks`.

**P1-2 — ANALYSIS claim 4 misdescribes the manifest delta.**
`(plus D2b's Spec content hash in the manifest)` and `they embed the artifact digests/commands` are both false: the generator ([blaster_scaffold_internal.ml](/private/tmp/cabol-blaster-g5-ws/review/src/blaster_scaffold_internal.ml), manifest template) embeds no Spec hash and no digests. All 24 manifest hunks change **only** `uplcTextBytes`/`uplcTextLines` (ctf-09: bytes only), values exactly matching the README profile lines. The real delta is narrower and benign — but the prose must say so.
*Exact edit:* replace item 4 with ``manifest.json` + `README.md` (24/24) — follow-on metric embedding only: the single manifest hunk changes just `uplcTextBytes`/`uplcTextLines` (24/24, values match README); no toolchain/buildTargets/requirements/dependency-rev/proof-target changes.`

**P1-3 — "G3-reviewed" is cited but G3 has no recorded verdict.**
[ledger.json](/private/tmp/cabol-blaster-g5-ws/review/lode/critical-review/blaster-completion-2026-09-30/ledger.json) says `G3-theorem-semantics: pending`; `muse/g3/` holds only `prompt.md` (no verdict artifacts, unlike g1/g2/g4); ledger `D2b` status is `running` with no verdict; the sole "supervisor ACCEPTed" assertion is a sentence inside the G3 prompt itself. WO-D2b's theorem-domain change "awaits supervisor + Muse G3 review" per its own text.
*Required:* record G3 ACCEPT at the exact candidate revision **before** repin; ANALYSIS must say `pending` until then. If G3 forces any source change, regenerate + re-diff + G5 re-confirmation is required (hashes will move).

**P1-4 — Suspected semantic defect in the pinned prelude: `cabolDataListTail` is now identity, not tail.**
Candidate bytes ([Spec.lean:247-249](/private/tmp/cabol-blaster-g5-ws/review/src/blaster_spec_internal.ml), confirmed in tree bytes, diff, and generator source [blaster_spec_internal.ml:942-944](/private/tmp/cabol-blaster-g5-ws/review/src/blaster_spec_internal.ml)):
`| Data.List tail => some (Data.List tail)` — returns the whole list. Old code dropped the head; CEK `tailList` drops the head and fails on empty, so the failure-preserving form is `| Data.List (_ :: tail) => some (Data.List tail) | _ => none`. Mitigating: my word-boundary census of candidate trees shows **zero** call sites outside the prelude (ctf-08 uses only ConstrTag×2/FieldData×2, matching WO-D2b's census), so no 24-row theorem is affected today — but the defect ships in the pinned bytes.
*Required:* G3 must explicitly rule on the ListTail totalisation with CEK evidence before repin; if fixed, regenerate + re-review.

**P1-5 — Repin procedure doesn't bind pinned hashes to the reviewed trees.**
`--emit` regenerates fresh at repin time; it never hashes `/tmp/blaster-candidate-trees`. Two clean runs agreeing with each other proves determinism, not identity-with-reviewed-bytes (a post-review HEAD move would pin unreviewed bytes while the twice-run still passes).
*Required acceptance:* (1) record the exact candidate source revision; build `cabol.exe` from it; (2) `--emit` rows MUST equal the independent anchor table below (my from-spec digest reimplementation, proven correct by reproducing all 24 committed baseline hashes); any row mismatch aborts the repin; (3) only then run the gate twice from clean generation, both exit 0 against the repinned file.

## P2

**P2-1 — Repin mechanics.** Preserve the `# cabol.blaster-generator-tree/v1; -O3; …` header line (`--emit` prints rows only); keep existing row order; define "identical results" as both runs exiting 0 versus the repinned file.

## P3

**P3-1 — Claim 3 over-attributes "UPLC textual escape fixes".** Zero backslash/`#`/string-constant lines in any fixture's `.uplc` delta; the normalized residual across all 24 is uniformly added `[(lam …]` + `[f_headList]/[f_tailList]` + delay/error re-wrap + re-bracketing, with zero constant/builtin changes (builtin counts identical 24/24). Narrow the attribution to the CPS/binder fixes or confirm the escape fix is output-neutral on these fixtures.
**P3-2 — B2.2 follow-up** (add identity to the fast aggregate after B4 exits) is out of repin scope; track it so the renewed baseline actually becomes a required gate.

## Verified true (with independent evidence)

- **Census:** recomputed from retained trees — 22×6, ctf-08×8, ctf-09×4, 0 added/removed, exact file names. Prepared/Optimize/Diagnostics/`lakefile.lean`/`lean-toolchain`/`CabolBlaster.lean` byte-identical 24/24; Theorems/Obligations differ only in ctf-08.
- **Prelude hunk** byte-identical 24/24; exactly the 9 WO-D2b ops; defaults removed.
- **ctf-08 Theorems/Obligations:** exactly 2 new conjuncts + mechanical renumber cascade; hypothesis text matches the exercised chains.
- **ctf-09:** `.uplc` delta is pure renumbering (binder-normalized residual 0/0); `.flat`/`.hex` byte-identical — determinism cross-check passes.
- **Baseline precondition:** my independent `tree_sha256` reimplementation reproduces all 24 committed hashes on the baseline trees.
- **Pack integrity:** recomputed `diff -u` sections match the reports exactly.
- **DEF provenance:** wo-b/c/d ACCEPT, wo-a REVISE→fixed→revise-confirmation ACCEPT (one-line comment).

## Commands run (all read-only; generator never executed)

Summaries/sections/hunk maps per diff (`grep -a '^=== \|^@@ '`); Spec-prelude extraction + `cmp` across 24; manifest/README `+/-` line enumeration; `/tmp/uplc_check{,2}.py`, `/tmp/uplc_all.py` (binder/whitespace-normalized residual classification, all fixtures); `/tmp/census.py` (sha256 census from retained trees); `cmp` loops for sensitive files; recomputed `diff -u` spot checks; manifest-template read; WO-D2b/G3-prompt/ledger/DEF-REVIEW reads; `/tmp/digests.py` (baseline re-verification + candidate anchors); `/tmp/esc.py`; word-boundary op-use census.

## Frozen syntax + claims vs evidence

Frozen: tree digest = `sha256(DOMAIN || Σ len‖relpath ‖ len‖content)`, `DOMAIN=cabol.blaster-generator-tree/v1\0`, path-sorted, 14 files/tree; gate regenerates via `cabol compile -O 3 <src> -o <uplc> --blaster <project>` and compares per-label. Claim 1: prelude part TRUE, "ONLY prelude" FALSE (P1-1). Claim 2: scope TRUE, review-citation UNEVIDENCED (P1-3). Claim 3: delta shape TRUE, commit-level attribution UNVERIFIABLE here (no git), escape-fix mention UNSUPPORTED (P3-1). Claim 4: "metrics-only" TRUE, mechanism as written FALSE (P1-2). Repin proposal: direction right, binding + G3 gating MISSING (P1-5, P1-3).

## Independent candidate-digest anchor (must-match for `--emit`, committed-file order)

```
9c12a2b06a7e41bb1ee878da28ef36431a37c25c556557596bc4bdfa010a8cd8  ctf-01-sell-nft
4b9e5d65723bc6c91d45a9313dfba1d326b92f672a6bf4711d17d5741a2ae237  ctf-02-vesting
388929d5a25633c0949adf107586eb882525b6423307139aceedd2bd64f1ae6e  ctf-03-multisig-treasury
75398dd4ef68cd03995dfb133ec741b74f7f155b0806cd3305bf6319776b1e11  ctf-04-tipjar
b1a3710dbb808d2d3a4b03ea9ed36e52753a9240b2f28469b2eca9da9803abdb  ctf-05-purchase-offer
3ebeff560dafe43d703e38fe77aafc7c03a5129763248379df49ab166960d35f  ctf-06-tipjar-v2
8ea08738bdc179e2028a71b9cfe852249ad3f0b6f7f9055548a818a2e90bbe3a  ctf-07-multisig-treasury-v2
70554cdcac2b54842fca1efb8a0788fb6fa471066798a5afc5d7a8c03f053605  ctf-08-lending
6c5594fc441b38bf30a3c5cd1a819e1f75196f280a5bb654076880f1acb4b8a8  ctf-09-multisig-treasury-v3
651c3891686f6d95b9d707b143469159067a21cda9a40e879b923f9de133fc9e  ctf-10-king-of-cardano
da8b14330ba673cf5bb1a871d7f32ab62218f973a5645b48eeae1b4ef718a5b7  bank-00-core-invariant
942d87d71673fcd2e3b718cb001d094457b06eec3a0be74abc3125c0d233fee9  bank-01-deposit
b5fdfb2bab587e1bf48df01f96077f1adc5f1781d562367d4dbebf01cf6caaec  bank-02-mutual-exclusion
2a3f2f469bbb7ecb9efd8596fbc96e057954d93a13dcb044d95a84fb5e3903e9  bank-03-increase-balance
8f7439c521d10f28e4ddd9c538e90a952565df3e531ef9d83ca99bdae20c7816  bank-04-lifecycle
f6a59e5c09b561c544080ad13dcb3e2963649e9f9aab5e1057945954731a963c  bank-05-misconfiguration
de1e0b96e9275691649677d5190ee7c4d0e99d373c5dc792b3be5e832e62ecc6  bank-06-free-mint
b352e9d06fd89df854dc1cfbf762aa543656ecf6d3fbf00492b7d4fc2c078b76  bank-07-no-mint-no-problem
20b5264f6dae36916223eff272f4f998019b6a67ae1bc29dde3da99113853609  bank-08-self-collision
921879efe4ecc8b0772eec4c03498eb9ea671a38702dec00fd2db73aaacbcd00  bank-09-twin-bank
a3e28b8a90d2a1b89517108efee2cf77efd4b07c1b1d640ad362d7543db3f038  bank-10-transfer
22b25603ff212a8ad1977203d67510c4c8546f95ef7ec8253fafea9c0b639c2e  bank-11-cheques
fef076fd3a67d9f723a97101234e9a19e35dcef26c59121926aa4d08107cc7da  bank-12-free-pass
9094b6d9b94fbbaaeca6e9f435e1b273376c1a90c4766f0cf2915ddfc246d101  bank-13-almost-there
```

VERDICT: REVISE
