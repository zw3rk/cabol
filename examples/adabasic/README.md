# AdaBasic examples

Runnable `.abas` samples for the **AdaBasic** teaching frontend
(`cabol.adabasic` / `src/adabasic/`). AdaBasic is the ABAS-0…4 prototype
track on the CABOL substrate — **not** the product frontend (that is PasCard).
These examples demonstrate the shipped line-oriented surface and the two
distinct verdict paths it produces.

| Example | Surface | Verdict decided by | Compiled UPLC |
|---------|---------|--------------------|---------------|
| `hello_gate.abas` | `DIM` + `REQUIRE` + `ACCEPT` | **host fold** (compiler) | tiny `~41` B |
| `vault_host_fold.abas` | `LET` + multi-line `IF` (W6-020/022) | **host fold** (compiler) | tiny `~41` B |
| `vault_fixture_residual.abas` | `FOR EACH o IN SC.OUTPUTS … NEXT o REQUIRE Total` (W6-021) | **on-chain ScriptContext decode + walk** | `~5.7` KB |
| `map_sum.abas` | `MAP OF STRING TO INT` + `REQUIRE MAP_SUM` | **on-chain residual walk** | `~1.5` KB |
| `sc_outputs_sum.abas` | `FOR EACH RESIDUAL o IN SC.OUTPUTS >= N` | **on-chain ScriptContext decode + walk** | `~5.7` KB |
| `tx_outputs_host.abas` | `TX_OUTPUTS` stand-in + `REQUIRE TX_OUTPUT_SUM` | **on-chain residual walk** | `~1.5` KB |
| `map_for_each.abas` | `FOR EACH RESIDUAL v IN m >= N` (alias) | **on-chain residual walk** | `~1.5` KB |

## Honesty: residual sugar, not a host loop

AdaBasic programs fall into **two categories**, and the difference matters:

1. **Host-folded** (`DIM x AS INT = n` … `REQUIRE x > n` … `ACCEPT`).
   The accept/reject verdict is computed by the *compiler* (`Basic_ir` folds
   the constant at compile time). Because there is nothing left for the
   validator to decide, the emitted UPLC is just
   `(program … (lam ctx (con unit ())))` — the accept is baked in. This is
   the ABAS-0 teaching path; it is **not** a real on-chain gate.

2. **Residual** (`MAP`, `TX_OUTPUTS`, `SC.OUTPUTS`, `FOR [EACH] RESIDUAL`,
   `REQUIRE MAP_SUM`, `REQUIRE TX_OUTPUT_SUM`, `REQUIRE SC_OUTPUTS_SUM`).
   Here the compiler emits a genuine on-chain list
   walk — `headList` / `tailList` / `unIData` / `addInteger` /
   `lessThanEqualsInteger` appear in the UPLC, and the accept/reject verdict
   is decided **at UPLC runtime**. `adabasic eval` reports this real residual
   verdict (BE-009 observational evidence).

Two flavours of the outputs walk are shown, and the distinction is the honest
teaching point of this directory:

- **`sc_outputs_sum.abas`** — the *real* on-chain ScriptContext outputs walk.
  `SC.OUTPUTS` is not a stand-in: it names the real `ScriptContext →
  TxInfo.outputs` Data blob, which the emitted UPLC **decodes and sums**
  (~5.7 KB; carries the Data decode + the list walk). A full CABOL frontend
  does exactly this.
- **`tx_outputs_host.abas`** — a host-prepared `TX_OUTPUTS` stand-in. The
  per-output lovelace amounts are declared via `DIM outs AS TX_OUTPUTS =
  [1, 5]`, so the compiler does **not** decode the real outputs Data blob —
  it leaves only the SUM + threshold check residual (~1.5 KB, no Data decode).
  This is the honest "intermediate step": the list walk is real, the output
  decode is hosted.

### Vault stage progression (S1 → S2)

The vault examples trace the two verdict paths through the *same* check (locked
amount must reach a threshold):

- **S1 `vault_host_fold.abas`** — host fold. `LET amount = 150` / `LET threshold
  = 100` are folded by the compiler; the emitted UPLC bakes the accept verdict
  in (`~41` B, `mode=host-fold`). This is a teaching stub, not a real gate.
- **S2 `vault_fixture_residual.abas`** — residual. `FOR EACH o IN SC.OUTPUTS …
  NEXT o REQUIRE Total >= N` (W6-021 dual-parse idiom) lowers to the real
  on-chain ScriptContext outputs decode + sum (`~5.7` KB, `mode=residual`). The
  verdict depends on the actual on-chain outputs — a real vault gate.

  The S2 form is the COBOL/Ada loop shape *without* the `[RESIDUAL]` keyword:
  it lowers to byte-identical UPLC as `FOR EACH RESIDUAL o IN SC.OUTPUTS >= N`
  and `REQUIRE SC_OUTPUTS_SUM >= N` (all three are sugar for the same residual
  walk).

> **Note on `adabasic eval` for `sc_outputs_sum`:** the CLI `eval` path runs
> the compiled UPLC against a *dummy* `(con unit ())` ScriptContext, not a
> real outputs Data blob, so it rejects with `unConstrData: expected Constr
> Data`. That is expected — and is itself residual evidence: the on-chain
> program really does try to decode `ctx` as a ScriptContext. On-chain it
> would receive a real Data blob and sum its outputs.

## CLI

Build the `adabasic` executable, then compile / eval / check any sample:

```bash
dune build

# Compile to UPLC text (prints to stdout when no -o is given):
dune exec -- adabasic compile examples/adabasic/hello_gate.abas

# Compile to a file:
dune exec -- adabasic compile examples/adabasic/map_sum.abas -o /tmp/map.uplc

# Run the (residual) verdict — accept/reject decided at UPLC runtime:
dune exec -- adabasic eval examples/adabasic/sc_outputs_sum.abas

# Parse + compile, print only ok/fail:
dune exec -- adabasic check examples/adabasic/map_for_each.abas

# Pretty-print the parsed program back to canonical keyword form:
dune exec -- adabasic parse examples/adabasic/hello_gate.abas
```

`compile` also takes `--blueprint` (emit a CIP-57-shaped JSON stub) and
`--source-map` (best-effort: writes `<out>.map` when the backend returns a
`source_map_v3`; otherwise reports that none was produced).

### Compile all examples (CI gate)

```bash
make examples-adabasic
```

This runs `dune exec -- adabasic compile` on every `.abas` file here and
fails the build if any sample does not compile. It is wired into
`make test-adabasic`, so `make test-adabasic` is the single green gate.

## Surface cheat-sheet

```
PROGRAM Name
LET name = int|true|false|Name(args…)   ' W6-022 optional assign sugar → DIM (type inferred)
DIM x AS INT = n | Name(args…)          ' int / call init
DIM b AS BOOL = true|false
DIM s AS <Enum> = tag                   ' tag must be a declared enum
DIM m AS MAP OF STRING TO INT = { "k" = v, … }
DIM o AS TX_OUTPUTS = [ n, n, … ]
CONST name = n
TYPE Name IS ENUM tag, tag, …
REQUIRE x >|>=|=|<|<=|<> n
REQUIRE MAP_SUM m >= N                  ' residual map-values walk
REQUIRE TX_OUTPUT_SUM outs >= N         ' residual tx-outputs stand-in walk
REQUIRE SC_OUTPUTS_SUM >= N             ' residual real-ScriptContext outputs walk
FOR EACH RESIDUAL v IN m|outs >= N      ' alias of the two REQUIRE … SUM forms above
FOR EACH RESIDUAL o IN SC.OUTPUTS >= N  ' alias of REQUIRE SC_OUTPUTS_SUM (real SC)
FOR EACH o IN SC.OUTPUTS >= N           ' W6-021: dual-parse idiom (no RESIDUAL kw)
NEXT o                                  '   …lowers to the same residual SC walk
FOR EACH o IN SC.OUTPUTS                ' W6-021: deferred-threshold residual form
NEXT o
REQUIRE Total >= N                      '   (Total = the loop's running sum)
IF x > n THEN ACCEPT                    ' concise body; END IF is mandatory
END IF
IF x > n THEN                           ' structured IF; END IF is mandatory
  ACCEPT | REJECT [msg]
ELSE
  ACCEPT | REJECT [msg]
END IF
SELECT CASE s                           ' W6-023: EVALUATE sugar (Ada/COBOL CASE)
  CASE "tag" | n | true                 '   maps to EVALUATE / WHEN / WHEN OTHER
  ACCEPT | REJECT [msg] | IF …
  CASE ELSE
  ACCEPT | REJECT [msg] | IF …
END SELECT
ACCEPT | REJECT [msg]
```

`'` starts a line comment (COBOL/BASIC style); `REM …` is also a comment.
See the per-file headers and `src/adabasic/surface.ml` for the full grammar.
