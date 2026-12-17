# midnight-bench: Midnight ZKIR / Impact VM compiler comparison

Side-by-side comparison of compilers that target **Midnight** (ZKIR
circuits executed by Midnight's Impact VM / ZKIR checker), as opposed to
`comparison/v3-bench/`, which measures Plutus V3 / UPLC compilers with the
pinned `pluc` evaluator.

This directory is an index. A compiler listed here is *tracked*;
it is *measured* only when a real compiled artifact from that compiler
has been evaluated by Midnight's own checker and the measurement is
recorded here with its exact command. Nothing in this bench is estimated
or copied from another tool.

## Compilers

| Compiler | Source language | Target | Directory / provenance |
|---|---|---|---|
| CABOL / PasCard / AdaBasic / CardaLog / Karda (`--target midnight`) | COBOL-85 / Wirthian Pascal / Structured BASIC / Edinburgh Prolog / APL-K3–K4 | Midnight ZKIR via the shared `cabol.kernel` + `compile_from_cps` (`Backend_input.No_fields`) substrate | `cabol-family/` (index only; the compilers themselves live in `src/` at the repo root, outside this bench's edit scope) |
| Compact / Minokawa | Compact (Midnight official) | Midnight ZKIR (official Compact compiler) | `compact/` (index only; not yet built or measured here) |
| Minocrab | Rust | Midnight | `minocrab/` (index only; not yet built or measured here) |
| Damp (`SeungheonOh/damp` @ `96afe52f7e24a7ab43288ff2fbb398c4fd4dfe16`) | Lean 4 | Midnight ZKIR circuits (`Damp/Compile`, `docs/language.md`; `lake exe damp-examples` emits `zkir/<circuit>.zkir` + `contract.json`) | [`damp/README.md`](damp/README.md) |
| Moriarty (`CharlesHoskinson/Moriarty` @ `875666133b80e2fc21ec2312fdd2350819bc675c`) | Moriarty Core (`language "moriarty/1"`, bounded agreements) | Midnight ZKIRv3 via the Rust `mori` CLI `compile` (native feature; `mori check`/`simulate` without it) | [`moriarty/README.md`](moriarty/README.md) |

## Why Damp lives here, not in v3-bench

Damp was previously listed in `comparison/v3-bench/` as
`not-expressible`: it compiles Lean 4 to Midnight ZKIR circuits for
Midnight's Impact VM and has no Plutus/UPLC backend, so it cannot emit a
Plutus V3 ScriptContext validator on the shared
`comparison/v3-bench/vectors.py` wire ABI and cannot be measured by the
pinned `pluc` evaluator. It was moved here on 2026-12-11 so the Plutus
V3 bench contains only compilers that can honestly be measured in UPLC,
and the Midnight comparison contains every Midnight-targeting compiler
side by side. Provenance notes: [`damp/README.md`](damp/README.md).

## Status

No compiler in this directory has been built or measured yet. There are
no numbers in this bench. When a cell is measured, record here: the
compiler revision, the exact build/evaluate commands, the artifact
hash, and the checker output — the same honesty rule as
`comparison/v3-bench/RESULTS.md`, with Midnight's ZKIR checker in place
of `pluc`.
