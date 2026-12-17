# Midnight shootout workloads

Four shared workloads, each implemented in every CABOL-family language that
targets Midnight ZKIR in v0.5.0 (`cabol`, `pascard`, `adabasic`, `cardalog`,
`karda` — all five already support Midnight; see `test/midnight_family/`), plus
Compact, MinoCrab, Damp, and Moriarty references (nine languages in all).
Layout per workload:

```
<workload>/
  cabol/<name>.cabol        pascard/<name>.pascard   adabasic/<name>.abas
  cardalog/<name>.clog      karda/<name>.karda
  compact/<name>.compact    minocrab/<name>.rs       damp/<name>.lean
  moriarty/<name>.mori
  vectors.json              (positive + negative accept/reject vectors)
```

| Workload | Semantics |
|---|---|
| `01-counter` | Public ledger `counter: Uint<64>` with bounds-checked set/increment and read. Enrollment measured live: CABOL enrolls `set_counter` (`>1000` reject), `increment` (`COMPUTE +1`, `=1000` reject), `read_counter`; scalar subtract/decrement is not enrolled in any CABOL-family Midnight frontend (the direct executor gates `subtract` to map read-modify-write), so PasCard/AdaBasic/CardaLog/Karda use the enrolled bounded-vector scalar shape (`set_first`/`set_second`/`read_counter`). Compact/MinoCrab/Damp references carry the full set/increment/decrement semantics. |
| `02-witness-auth` | Bulletin board: private witness secret via `GET-LOCAL-WITNESS`; only `persistentHash("bboard:pk:", secret)` is disclosed as `author_public_key`. Post requires vacant; clear requires the same derived key. |
| `03-map-vault` | Ledger `Map<Bytes<32>, Uint<64>>`: `initialize`, `credit`, `debit`, `read_balance` (missing key reads 0). |
| `04-shielded-escrow` | Map transfer gated by a private witness: `persistentHash(domain, secret)` must equal `source_key`, source ≠ target, then disclosed debit/credit. |

Provenance of the CABOL-family sources: `02`/`03`/`04` are the enrolled
`test/midnight_family/fixtures/` shapes (`privacy_bulletin_board`,
`map_accounting`, `map_private_transfer`) present in all five languages;
`01` follows the enrolled scalar/vector shapes (`disclosed_scalar_ledger_write`,
`bounded_vector_working_return`, `boolean_transition`).

Compact sources follow the official Compact syntax attested by the managed
reference in `test/golden/midnight/privacy_bulletin_board/contract.compact.golden`
(`disclose`, `persistentHash`, `assert(false, …)` guards).

MinoCrab (`.rs`) and Damp (`.lean`) files are **reference only**:
`status: reference_only_toolchain_unavailable` in `../manifest.json` /
`../results.json`. No `minocrab` or `damp` binary was found on this host
(PATH, `/nix/store`, `/Users/angerman/Projects` checked 2026-12-17), so they
are never compiled or measured here; each file carries its status header and
the manifest records the exact build/fetch path. Nothing about them is
counted in any metric.

Moriarty (`.mori`) files are likewise **reference only** on this host:
the public `CharlesHoskinson/Moriarty` compiler was checked out under
`.scratch/midnight-tools/moriarty` but its `mori` binary could not be
built here within the bounded probe (requires rustc 1.99; host shell
provides 1.95.0 — see [`../moriarty/README.md`](../moriarty/README.md)).
Each `.mori` file carries that status header in authentic Core/1 syntax
and names the constructs (Bytes witnesses, `Map` keys) the pinned
profile does not yet admit. Nothing about Moriarty is counted in any
metric until a real `mori` binary is built and run.
