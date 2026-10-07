verdict: ACCEPT

reviewer: GLM-5.3 (residual-closure r1 K1 round-2 focused re-review, fresh context)

Focused round-2 re-review of lane K1 (karda KARD-E2832 x17), worktree
`/Users/angerman/Projects/zw3rk/cabol-k1-res01`, branch `family/k1-res01`.
Scope per instruction: the round-1 findings only. The round-1 dossier
(REVIEW.md, this directory) verdicted REVISE on one blocking finding and one
disclosed minor; everything else was verified by execution in round 1 and is
not re-litigated here (2 route spot-checks excepted, as permitted).

## (a) Lane branch unchanged since round 1

`git -C <worktree> log --oneline` HEAD = `7c042338d`
("residual-closure(r1): K1 lane review — REVISE"), i.e. the round-1 dossier
commit itself on top of the three lane commits (`7d1d67b09`, `76f9a506d`,
`1b4c878c8`, base `c28eeb4ee`). `git status --short` empty; branch
`family/k1-res01`; no lane commit after the dossier. The resolution is
entirely controller-side, as stated: controller repo commit `d5511ac6c`
("normalize ledger artifact keys — 225 absolute /Users/... prefixes
rewritten repo-relative") rewrites the ledger, not the lane.

## (b) Blocking finding (R1-1) dissolved — verified by read-only replication

R1-1 held that 8 of 17 rows in `lanes/K1-dispositions.json` (repo-relative
spellings: CU-060, CU-083, CU-115, CU-160, CU-161, CU-167, CU-226, CU-228)
would hit `apply-dispositions.py`'s `unknown artifact` abort because the
live ledger keyed those rows absolutely.

Resolution evidence, both legs checked:

1. **Ledger normalized (controller commit `d5511ac6c`).** Live ledger
   `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (controller repo,
   770 rows): 0 artifact keys start with `/` (all repo-relative). The commit
   diff for a formerly-absolute K1 row (CU-060 `.karda`) shows the `-`/`+`
   line pair differing ONLY in the artifact-key prefix; `artifact_sha256`
   (`fa6fe9d37c2764bbe9bc1ceaeb637cbfbe66ec7ab8cee7073192ab390d134c57`),
   `state` (`accepted-pending-route`), `note` ("... honest residual per lane
   census") and every other field byte-identical — the normalization is
   purely orthographic, as the commit message claims.

2. **Flip-script validation replicated read-only for ALL 17 rows against the
   live ledger.** I re-implemented `apply-dispositions.py`'s complete
   validation pipeline in python3 — its new `norm()` (lines 61-65, strips
   the absolute controller prefix from either side), `by_artifact`
   construction, and every per-entry gate in order (required keys, terminal
   disposition, bare-"honest residual"-note refusal, `unknown artifact`,
   unit_id match, residual-set membership, duplicate) — running it against
   the live controller ledger and the lane's
   `lode/language-family/residual-closure-2026-10-05/lanes/K1-dispositions.json`.
   No ledger write performed. Output:

   ```
   ledger rows: 770; honest-residual rows: 102
   dispositions entries: 17
     OK  CU-052-cip-113-programmable-tokens-core   ... disposition=recorded-gap
     OK  CU-060-pyth-crosschain-cardano-components ... disposition=recorded-gap
     OK  CU-083-withdraw-zero-stake-validator      ... disposition=recorded-gap
     OK  CU-084-transaction-level-minting          ... disposition=recorded-gap
     OK  CU-085-merkleized-validator               ... disposition=recorded-gap
     OK  CU-087-utxo-indexer                       ... disposition=recorded-gap
     OK  CU-088-linked-list                        ... disposition=recorded-gap
     OK  CU-089-validity-range-handling            ... disposition=recorded-gap
     OK  CU-115-teddyswap-uada                     ... disposition=recorded-gap
     OK  CU-160-wsc-programmable-token-proof-of-…  ... disposition=recorded-gap
     OK  CU-161-plinth-plutarch-comparison-smart…  ... disposition=recorded-gap
     OK  CU-162-plinth-plutarch-comparison-guard…  ... disposition=recorded-gap
     OK  CU-166-plinth-plutarch-comparison-cert…   ... disposition=recorded-gap
     OK  CU-167-plinth-plutarch-comparison-votin…  ... disposition=recorded-gap
     OK  CU-226-bifrost-bridge                     ... disposition=recorded-gap
     OK  CU-228-scalus-merkle-tree                 ... disposition=recorded-gap
     OK  CU-229-scalus-merkle-patricia-forestry    ... disposition=recorded-gap

   validation result: 17/17 entries validate (accepted 0, recorded-gap 17); failures: 0
   replication exit: 0
   ```

   All 17 are exact ledger keys under the script's normalization, all 17 are
   in the 102-row honest-residual flip set, all unit_ids match the ledger
   rows, all dispositions terminal `recorded-gap`, no duplicates, no bare
   notes. Note the fix is belt-and-braces: even under the pre-`d5511ac6c`
   ledger the new `norm()` in `apply-dispositions.py:61-65,68,100` would
   now map K1's repo-relative spellings onto the (formerly) absolute keys,
   and vice versa; with the normalized ledger both mechanisms agree. The
   dispositions file is consumable by the controller's scripted flip as
   committed — R1-1's specific defect ("the merge gate's flip fails for the
   whole lane") no longer holds under either resolution leg alone.

## Route spot-checks (2 of 17, as permitted)

`DUNE_CACHE=enabled direnv exec . dune exec karda -- check <artifact>` in
the lane worktree: CU-060 and CU-161 (one formerly-absolute row, one row
carrying the stale-citation disclosure) each exit **1** with exactly one
`KARD-E2832` diagnostic ending "— this artifact applies none" — the same
located refusal shape round 1 verified on all 17 rows. Consistent; no
re-open.

## (c) Minor finding (R1-2) — no lane action

R1-2 (stale pre-KRD-23 register citations inside artifact comments) was
classified by round 1 as disclosed-in-report, immaterial to every posture,
"no action required for merge". Nothing changed on the lane branch since,
and round 1 verified the current register state is recorded in the unit
LIMITATIONS sections. Carried as recorded context; nothing to do.

## Verdict rationale

The single blocking finding is dissolved by verified controller action
(ledger normalized, sha/states byte-identical; flip script normalizes both
sides), confirmed by my own read-only replication of the flip validation
over all 17 rows: 17/17 validate, 0 failures. The minor finding was already
no-action. The lane branch is byte-unchanged since the round-1 dossier, so
every execution-verified round-1 check (17/17 routes, ACL, fixture pins,
17/17 base signatures, sweep 0 REGRESS, suite gates, commit hygiene)
carries over. Per round 1's own closure condition ("re-spell those 8 values
to the ledger's exact key spelling and this is an ACCEPT on re-review" —
the ledger now carries exactly that spelling), lane K1 is ACCEPT for merge.
