# Repaired-contract safety status

Universal `Valid` proofs: **0**. Runtime-checked repairs: **1**.

| id | runtime checks | universal compiled-UPLC proof |
|---|---|---|
| ctf-02-vesting | 7/7 cases in both pluc and Eval_reference | pending |

The boundary, later, and open-boundary windows accept. The before-lock, open-before-lock, missing-signature, and wrong-signature cases reject. No baseline counterexample was replayed. Other repairs and the 120-cell family replay matrix are not verified here.

Regenerate with `python3 scripts/check_blaster_fixed_vesting.py` inside `nix develop`, after `dune build -j 1 src/cabol.exe`.
