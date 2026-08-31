# AdaBasic OX-F05 — cleared GPT-5.6-sol xhigh reviews

## Final rebased candidate

- Base: `c07c7fbba68c5bfb200f55bd9bfc8520121012a5`
- Initial RED: `8214a0145400f658120362b5794c5dfdc69dc6cf`
- Initial GREEN: `181561087f62fe59f0264a4c27cf7fb791a01f70`
- Review RED: `e8d066c72bd99577c80712b17d0ae3f46431e9dc`
- Final GREEN/head: `44037558234cdd11d93c3504286847d6d85ec9e4`
- Final tree: `5afeed969c95db5062567a06b5803a0aae239dc6`
- Integrated commits: `fcbcd4288`, `84a7612f2`, `8d705a891`, `902ee81c7`

## First cleared review — verbatim

> Finding:
>
> 1. Structured `ENDIF` does not produce the required `END IF` diagnostic.
> Public `adabasic check -` exits 1 with empty stdout, but stderr is:
> `-:8:1: error: [ABAS-CHECK] -:8:1: [ABAS-E2101] malformed assignment`
>
> The work order requires every omitted terminator diagnostic to name
> `END IF`, and the preflight explicitly requires `ENDIF` and `END-IF`
> negatives. `is_if_boundary` only detects `END` keywords. The focused tests
> use `END IFF` and `END IF ACCEPT`, but omit both required exact spellings.
>
> Evidence:
>
> - Exact range contains two commits; RED parent equals `19ad430c...`. Both
>   commits have no attribution trailers.
> - RED `c825cd5f7...`: concrete OX-F05 executable failed 11/11, exit 1.
> - Candidate concrete OX-F05 executable: 11/11 pass.
> - Required wildcard: 270/270 skipped, so it is vacuous.
> - Exact public negative and family diagnostic match required line 5,
>   columns 1–7. Positive check and two formatter passes are byte-identical.
> - Membership migration: 18/18 pass.
> - Full AdaBasic gate: candidate and exact base both exit 2 with the same
>   three pre-existing failures: A4e source-map baseline, A4f artifact
>   baseline, and A4h live matrix. No new candidate failure.
> - Examples pass; portfolio 27/27; native identity 4/4;
>   `dune build @install` passes.
> - Installed `adabasic` compiles the FC05 Claim source successfully:
>   217,977-byte UPLC and 37,575-byte map.
> - Public interface comparison: 32 installed CMI names unchanged; inferred
>   `Surface` signature diff is empty.
> - ACL clean; `git diff --check` passes; worktree status is clean.
> - The cross-family installed-profile gate separately fails before AdaBasic
>   because PasCard rejects `--source`.
>
> REJECT

## Final cleared review — verbatim

> Findings:
>
> - No blocking findings.
> - Previous blocker is fixed. Canonical installed and development routes
>   reject both `ENDIF` and `END-IF` with exit 1, empty stdout, `ABAS-E2101`,
>   and `IF requires END IF`. Failed compiles create zero artifacts. Family
>   spans are exact:
>   - `ENDIF`: line 8, columns 1–6.
>   - `END-IF`: line 8, columns 1–4.
> - Concise omitted/`ENDIF`/`END-IF` forms fail; real `END IF` passes.
>   Structured missing terminators fail. Nested, mixed-case, comments, strings,
>   and SELECT/FOR cases pass the focused oracle.
> - `ENDIF`, `ENDIFValue`, and `FRIEND_IF` remain valid identifiers in
>   assignments. No false positive.
> - Formatter emits one `END IF` per `If`; the two-IF public probe emitted
>   exactly two and was byte-idempotent.
>
> Evidence:
>
> - Initial RED `8214a014…`: meaningful failure, 11/11 failed.
> - Review RED `e8d066c7…`: 1/13 failed specifically because `ENDIF` had the
>   wrong parser diagnostic.
> - Head focused suite: 13/13 passed.
> - Work-order wildcard: vacuous—270/270 skipped; not counted as coverage.
> - BasicEval: 13/13 passed.
> - Membership: 18/18 passed.
> - Examples: 4 passed.
> - Portfolio: 27/27 passed.
> - Native identity: 4/4 passed.
> - `dune build @install`: passed.
> - Installed API client: 4/4 passed.
> - Full AdaBasic gate: only the known A4h live-matrix failure. Exact base and
>   head have the same input, fingerprint
>   `cc147185a0c6d5a4b18fe89d237bf182`, artifact sizes, runtime, and cost
>   `cpu=18844667 mem=72437`.
> - Exact four-commit parent chain verified from base `c07c7fbb…`.
> - ACL violations: none.
> - `.mli`/public API delta: none.
> - `git diff --check`: passed.
> - Trailer scan: empty.
> - Worktree: clean.
>
> APPROVE

After integration, one bounded Nix invocation passed the focused suite 13/13,
four examples, portfolio 27/27, native identity 4/4, and `@install`.
