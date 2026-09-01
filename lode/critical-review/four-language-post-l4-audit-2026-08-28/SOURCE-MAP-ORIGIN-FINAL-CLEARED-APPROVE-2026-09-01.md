# Source-map physical-origin final cleared review

**Reviewer:** fresh GPT-5.6-sol xhigh review agent  
**Base:** `34eb4c83b`  
**Candidate:** `57c93d64c`  
**Integrated:** `b31924916`  
**Verdict:** **APPROVE** — no HIGH or MEDIUM correctness finding.

The review covered the complete five-commit range, including the initially
rejected source-origin model, the 43 approved map candidates, the
discontinuous-boundary RED, and the final left/right-origin repair.

## Findings and evidence

- `Preprocessor.preprocessed` retains a left and right physical origin for
  every byte boundary. Ordinary, zero-length, COPY, REPLACE, SUPPRESS, nested
  include, collision, UTF-8 byte-column, and EOF cases preserve physical
  provenance.
- Lexer token starts use the right origin and token ends use the left origin.
  The copied `FIELD3` token therefore ends at the copybook EOF, not at the
  following main-file `COPY` boundary.
- All 608 CABOL inputs produced byte-identical preprocessed text before and
  after the origin repair.
- No UPLC, Flat, or CBOR bytes changed. The final boundary repair changed no
  generated map bytes after the approved `eb5456abf` map commit.
- The source-qualified candidate checker accepted 43 maps and 48,825 mapping
  segments, while identifying 5,642 non-monotone lines in the old maps. Its
  missing-origin, wrong-source, shifted-coordinate, collision, non-mapping
  drift, and UTF-8 continuation-byte mutants reject.
- The public change is additive: `origin_at` remains right-biased, while
  `start_origin_at` and `end_origin_at` expose the two boundary directions.
  The parser public interface is unchanged.
- ACL, commit structure, installed interfaces, clean archive, clean status,
  and `git diff --check` passed.

## Exact green gates

```text
timeout 600 nix develop -c dune exec test/test_replacing_fix.exe       6/6
normal Dune discovery of test_replacing_fix                            6/6
python3 scripts/check_golden_sourcemap_candidates.py --self-test       PASS
timeout 1200 nix develop -c make test-golden-sourcemaps                86/86
timeout 1200 nix develop -c make compile-examples test-example-sourcemaps
                                                                         93 examples; 83 map pairs
timeout 1200 nix develop -c make test-backend                          PASS
individual PasCard, AdaBasic, Karda, and CardaLog gates                PASS
timeout 1200 nix develop -c dune build @install                        PASS
clean git archive: focused origin test and @install                    PASS
git diff --check 34eb4c83b..57c93d64c                                 PASS
```

One forced combined run saw an unrelated transient AdaBasic `pluc`
`posix_spawn` failure. The standalone AdaBasic gate passed, as did every other
frontend when run individually. It is not a candidate regression.
