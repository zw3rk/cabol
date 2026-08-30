# AdaBasic examples

Product samples for the AdaBasic teaching frontend. Top-level `*.abas` files
are **canonical `CONTRACT … END CONTRACT` sources** compiled by
`make examples-adabasic`. Bodies own semantics: filenames must not claim a
policy the validator does not enforce.

| Example | Body-owned policy |
|---------|-------------------|
| `always_accept.abas` | Spending-gated `ACCEPT` |
| `shared_signer.abas` | `REQUIRE SIGNER_PRESENT` then `ACCEPT` |
| `shared_valid_from.abas` | `REQUIRE VALIDITY_STARTS_AT_OR_AFTER` then `ACCEPT` |

`identity/` holds family FC ports (`adabasic contract compile`). `legacy/`
holds retired PROGRAM surface samples plus historical ACCEPT-only name-route
CONTRACT archives (`shared_paid_to`, `shared_signer_count`) that are
**check-only/historical** and excluded from `make examples-adabasic`.

## CLI

```bash
dune build

dune exec -- adabasic compile examples/adabasic/always_accept.abas
dune exec -- adabasic compile examples/adabasic/shared_signer.abas -o /tmp/signer.uplc
dune exec -- adabasic check examples/adabasic/shared_valid_from.abas
```

### Compile all product examples (CI gate)

```bash
make examples-adabasic
```

This runs `dune exec -- adabasic compile` on every `.abas` file here and
fails the build if any sample does not compile. It is wired into
`make test-adabasic`, so `make test-adabasic` is the single green gate.

Only top-level `examples/adabasic/*.abas` files are product samples. The
gate excludes `legacy/` and other nested directories.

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
