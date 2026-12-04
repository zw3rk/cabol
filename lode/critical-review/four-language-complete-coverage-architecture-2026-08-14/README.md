# Four-language complete-coverage architecture review

This dossier preserves the fresh cleared-context Sol xhigh review of the
FC00–FC07 complete-coverage goal at controller commit `694da471647e32df49be18118da75ede66be7917`.

## Independent review

- Reviewer: `gpt-5.6-sol`
- Reasoning effort: `xhigh`
- Mode: read-only; no repository edits
- Verdict: `HOLD for specification and trust-boundary repair`
- Verbatim review: `sol-xhigh-review.md`
- Bytes: `18382`
- SHA-256: `5d3885ee4818930ad5ffb2313e2fe14771ae3c11d080f3cd9dffafe299ea68c9`

The review keeps three authorities separate: the existing 16-cell public
example registry, a new versioned 32-cell L0–L4 census, and future executable
route-profile receipts. It rejects promotion of the existing privileged
family routes to L2. It also freezes policy and ABI decisions that must be
encoded before frontend source work begins.

## Stage-0 Luna inventory

A bounded read-only `gpt-5.6-luna` inventory ran through a manager subagent.
The manager rejected Luna's response because it contained a malformed source
SHA-256, leaked draft notes, and stopped before its promised classification
and dependency report. Dispatcher exit zero was not treated as acceptance.

The manager independently verified:

- 115 scoped tracked source files: 71 top-level frontend examples, 36 family
  frontend sources, and eight CABOL references;
- family source coverage for FC00, FC01, FC03, FC05, and FC07 in all four
  languages;
- signer-only, incomplete FC02 sources in all four languages;
- no FC04 or FC06 frontend sources;
- eight byte-identical FC05 top-level/family duplicate pairs;
- top-level-glob public discovery that omits the supplemental family tree.

The manager's tentative L2 count was not accepted. The independent Sol review
confirmed that direct library calls and privileged residual line routes do not
satisfy the goal's normal-route L2 boundary. The new census must derive its
initial levels from reviewer-backed evidence rather than file existence or
library-only compilation.

Raw rejected-worker evidence was not promoted into this dossier. It remains
outside the repository at `/tmp/fc00-fc07-stage0-luna.2jUj9r/` for the life of
that temporary directory:

| File | Bytes | SHA-256 |
|---|---:|---|
| `response.md` | 20549 | `584cecc3825cb1cf432176ff2df094a641e15c0edf1f7090ca380b78261f8e6f` |
| `stderr.log` | 1033783 | `e5b74d3bd527b6ea5939fd8d42279aaac6070fa22cad3f4c312384d3edb11a63` |
| `meta.env` | 565 | `77b1e6ad0c88120efb3a4d2d38aabeee5d997c5207ceee82f2cb59e4405cafb8` |
| `manager-source-hashes.txt` | 13717 | `9e050eec93601e3147d7cc8bf32bdae4f3f3e7d6bcf6b1ec0159aeceef4f60fe` |

## Claim boundary

- Existing public registry: `0/16 example`, `16/16 test-only`, `0/16 absent`.
- New 32-cell L0–L4 census: not yet implemented or accepted.
- L3 and L4 coverage: not claimed.
- Optimizer work: not started.
- No push or deployment.
