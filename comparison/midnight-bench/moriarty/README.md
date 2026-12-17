# Moriarty: language of intention for Midnight

Moriarty is a programming language for financial intention on the Midnight
blockchain: an owner specifies the outcomes they will accept, the authority
they delegate, the costs they permit and the obligations that must survive
incomplete execution, and a solver proposes how to carry out that intention
within those bounds. The design target is Midnight's ZKIRv3 circuit IR with
typed agreement semantics (bounded action bodies, `requires`/`ensures`
postconditions, explicit `transfer`/`fee`/`liability` effects); see the
upstream requirements, language reference and native-core guide linked from
the repository README. Moriarty is experimental: supported source programs
can be authored, checked and simulated today, while the full proof-carrying
settlement path remains under development upstream.

## Public provenance (checked 2026-12-17)

- Public repository: <https://github.com/CharlesHoskinson/Moriarty>
  ("A bounded financial language for Midnight, with typed agreement
  semantics, Compact compilation and mandatory proof-carrying transactions
  under development"), Apache-2.0, default branch `main`, project page
  <https://charleshoskinson.github.io/Moriarty/>.
- Pinned revision in this bench: `875666133b80e2fc21ec2312fdd2350819bc675c`
  ("wiki: tyr GPU containers via CDI", 2026-11-16), recorded as
  `tools.moriarty.rev` in `../manifest.json`.
- A private mirror exists at `input-output-hk/Moriarty` (not accessible
  here, not used).
- GitHub queries run 2026-12-17: `gh search repos moriarty` (public hit:
  `CharlesHoskinson/Moriarty`; other hits are unrelated OSINT/Infocom
  projects), `--owner midnightntwrk moriarty` (no hits), `--owner
  input-output-hk moriarty` (private repo only), `--owner IntersectMBO
  moriarty` (no hits), `"moriarty" midnight` (`CharlesHoskinson/Moriarty`
  only).

## Compiler availability on this host: not built

The upstream Rust CLI is the `mori` binary (`crates/mori`, version 0.1.0):
`mori check` / `mori simulate` for the `language "moriarty/1"` Core profile
(no default features), and `mori compile` to pinned ZKIRv3 artifacts with
the default `native` feature. A checkout was cloned to
`.scratch/midnight-tools/moriarty` (gitignored) and built under a 300s
bound on 2026-12-17:

- `cargo build -p mori --locked --no-default-features --bin mori` in the
  repo's pinned Rust 1.95.0 shell failed: `rustc 1.95.0 is not supported`
  — every workspace crate (`mori@0.1.0`, `mori-ast`, …) requires rustc
  1.99 (`rust-toolchain.toml` pins channel 1.99.0).
- A `--ignore-rust-version` retry also timed out at 300s (exit 124) with
  no binary emitted.

So no `mori` binary exists on this host and Moriarty carries **no
measured numbers** in this bench:
`status: reference_only_toolchain_unavailable` in `../manifest.json` /
`../results.json`. To measure it, build with Rust 1.99
(`cd .scratch/midnight-tools/moriarty && cargo build -p mori --locked
--bin mori`) or set `MORIARTY_BIN` to an existing binary; the runner then
live-runs `mori check --json` per workload (check-only; no ZKIR bundle is
claimed from a check run).

## Workload references

`../contracts/<workload>/moriarty/*.mori` are uncompiled reference
sketches in authentic Core/1 syntax
(`language "moriarty/1"; agreement … { state …; action … { requires …;
let …; next …; ensures …; emit "…" (…); } }`), modelled on the upstream
examples (`examples/core/language/counter.mori`,
`examples/core/escrow-recovery/escrow.mori`). Where a shared workload
needs constructs Core/1 does not admit (Bytes witnesses /
`persistentHash`, `Map` lookup by dynamic key), the file header names the
gap and the sketch uses the closest scalar form. Nothing in those files
was checked by a `mori` binary, and no metric is derived from them.
