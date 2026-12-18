# Bank safety-invariant falsification (Lane H2: bank 00–13)

Each `BankNN*.lean` module proves, for one Bank contract in
`test/contracts/`, that the intended safety invariant is **falsified**:
there is a canonical counterexample `ctx*` accepted by the compiled
UPLC (Lean CEK model over the real `#import_uplc` artifact) that
violates `Safe`:

- `safety_falsified : ¬ (∀ ctx, Canonical ctx → Accepts ctx → Safe ctx)`
- `witness_violates_safety : Canonical ctx* ∧ Accepts ctx* ∧ ¬ Safe ctx*`

with zero `sorry` and only the standard axioms (`propext`,
`Classical.choice`, `Quot.sound`, checked via `#print axioms`).

Modules are checked witness-style (as in `test/blaster_witness/run.sh`):
`verify_bank.py` generates the per-contract Blaster project with the
local `cabol` (`--blaster`), builds `CabolBlaster.Prepared` offline
from the pinned Nix Lean deps (prep-CEK fast path), then runs
`Context.lean` + the module through `lake env lean --stdin`. It then
replays the same `ctx*` on real `pluc` and on `Eval_reference`
(`cabol eval --context`) and writes receipts to
`test/blaster_safety/receipts/`.

Run: `nix develop -c python3 test/blaster_safety/bank/verify_bank.py`
(cached generated projects under `.work/`, gitignored; delete to rebuild).
