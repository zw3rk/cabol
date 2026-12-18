# Repaired-contract safety status

Universal `Valid` proofs (specification-level `AcceptsFixed` mirror, standard axioms only): **7**. Runtime-checked repairs (pluc + Eval_reference exploit reject / control accept): **7**.

| id | Lean `safety_holds` axioms | accepts scope | exploit pluc/Eval_ref | control pluc CPU/mem |
|---|---|---|---|---|
| ctf-01-sell-nft | propext, Quot.sound | specification-level mirror | reject/reject | accept 16535794/63382 |
| ctf-04-tipjar | propext, Quot.sound | specification-level mirror | reject/reject | accept 23725066/110627 |
| bank-00-core-invariant | propext, Quot.sound | specification-level mirror | reject/reject | accept 44485575/197057 |
| bank-01-deposit | propext, Quot.sound | specification-level mirror | reject/reject | accept 37646121/191160 |
| bank-03-increase-balance | propext, Quot.sound | specification-level mirror | reject/reject | accept 18958493/98757 |
| bank-06-free-mint | propext, Quot.sound | specification-level mirror | reject/reject | accept 7320246/36501 |
| ctf-02-vesting | propext, Quot.sound | specification-level mirror | reject/reject | accept 9810791/42598 |

Honesty boundary: each Lean theorem proves `forall ctx, Canonical ctx -> AcceptsFixed ctx -> Safe ctx` where `AcceptsFixed` mirrors the fixed CABOL checks over `ScriptContext` decoders. It is **not** a compiled-UPLC CEK universal proof; the compiled-contract binding is the `pluc`/`Eval_reference` replay in `scripts/verify_blaster_fixed_safety.py` (exploit ctx* rejects, legitimate control accepts, on both evaluators). Per-fixture theorem name, accepts scope, and verbatim `#print axioms` output are recorded in `test/blaster_safety/fixed_receipts/<id>.json`.

Regenerate with `python3 scripts/verify_blaster_fixed_safety.py` inside `nix develop`, after `dune build -j 1 src/cabol.exe`. Note: `scripts/check_blaster_fixed_vesting.py` rewrites these status files with its vesting-only subset when run standalone; rerun this script afterwards for the full status.
