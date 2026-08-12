# Sample-parity M-V5A review record

Date: 2026-08-12

M-V5A is **DEFERRED after 2/2 rejected Luna attempts**. No schema-v3
product code was accepted or committed. M-V5B through M-V5E and all downstream
sample lanes remain prerequisite-blocked. The accepted boundary remains schema
v2, 0 `example`, 16 `test-only`, 0 `absent`; completeness is RED.

The manager did not request Sol review. Both candidates failed manager-owned
executable counterexamples first, so neither could satisfy the required Sol
xhigh PASS gate. Dispatcher exit 0 was never treated as acceptance.

After the controller integrated this DEFERRED boundary, a fresh cleared-context
Sol xhigh reviewer independently assessed the architecture only. Its verbatim
[follow-on review](sol-xhigh-follow-on-architecture-review.md) confirms all four
manager blockers, finds an additional missing invalid-source/check-profile
authority and an evidence-route I/O-direction defect, and confirms that no
downstream lane is independently actionable under the consumed M-V5 goal. This
was not a candidate acceptance review and did not authorize another attempt.

## Frozen lane

- Controller and lane base:
  `ccf4127c292a797a3e79907c672d5b040ac0b4c9`.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-sample-parity-mv5a-20260812`.
- Branch: `audit/sample-parity-mv5a-20260812`.
- Product ACL: new
  `scripts/test/family/sample_parity_schema.py` and new
  `test/family/test_sample_parity_schema.py` only.
- Both Luna dispatches used `gpt-5.6-luna`, mode `impl`, effort `high`, the
  Codex dispatcher, and a 2,400-second outer timeout.
- The ignored `dune-project` was copied byte-identically from the controller
  only as manager-provided build environment. It is not product evidence.
- No push occurred.

## Attempt 1

Luna produced an additive two-file schema core and 16 individually executable
cases. The manager independently ran the aggregate and every individual case;
they passed. The candidate was still rejected before Sol because fresh public
API counterexamples established these false greens:

- sample and group source length/digest could be fictional if changed together;
- natural output paths were not bound to the selected profile;
- artifact and map roles could alias;
- an unknown cell was accepted;
- a diagnostic profile could serve as compile authority;
- a compile profile could serve as runtime authority;
- all four languages could consistently introduce a different second-sample FC
  file authority under the same `(cell, vector-id)`;
- measured cost accepted arbitrary provenance kinds;
- profiles omitted the required executable prefix.

The repair order added one independent case for each defect and materially
changed the required route, source, output, provenance, and FC authority rules.

## Attempt 2

Luna repaired the attempt-1 false greens. Its 39 listed cases passed both as an
aggregate and one by one. The manager's attempt-1 counterexamples then rejected
for their intended structural reasons. The final candidate was still rejected
because four route-authority defects remained:

1. All 14 route profiles freeze `dune exec -- <language>`, but the accepted
   parity checker freezes `dune exec --no-build -- <language>` for prebuilt
   public CLI execution. The candidate's own response confirms the weaker
   prefix was intentional.
2. It declares `pascard.eval.v1` executable even though the live PasCard parser
   has no `eval` selector.
3. Generic validation calls `assert_profile_executable` on vector profiles, so
   a structurally valid future plan using a planned evidence profile is rejected
   before later execution policy can decide whether it may run.
4. The AdaBasic, PasCard, and CardaLog planned evidence profiles are labeled
   `diagnostic`, so they cannot serve the required runtime vector authority even
   after those FE routes land.

The manager reproduction is preserved in
[`manager/attempt-2-blockers.log`](manager/attempt-2-blockers.log). It records
14 exact prefix mismatches, the invented PasCard executable, planned-future
validation rejection, and all three wrong evidence roles.

The rejected attempt-2 two-file diff was 78,233 bytes with SHA-256
`ea27aa3500c84c05da39aae73aa254da0c27aad73f00900cfad5e7a4857c2053`.
It is not committed as product source.

## Independent gates

The final manager gate log is preserved in
[`manager/final-independent-gates.log`](manager/final-independent-gates.log).

| Command | Cap | Exit / result |
|---|---:|---|
| `python3 test/family/test_sample_parity_schema.py` | 1200s | 0; 39 cases |
| each listed schema case via `--case` | 1200s each | 39/39 exit 0 |
| `make test-language-sample-parity-self-test` | 1200s | 0 |
| `make test-language-sample-parity-audit` | 1200s | 0 |
| `make check-language-sample-parity-generated` | 1200s | 0 |
| `make test-family-portfolio` | 1200s | 0; 13/13 |
| `make test-family-native-identity` | 1200s | 0; 4/4 |
| direct completeness | 1200s | 1; exactly 16 non-example cells |

The current default JSON, checker, wrapper, and generated report stayed
byte-identical to BASE. Their Git blob IDs were respectively
`1e8e55d5cc43b80f7d1f9c0ef4c5d9640ec2d551`,
`c77c93134c503050374801f271ba530eabac6512`,
`678b89cd130c7d44b35a5f83eb80e07ebd0d806a`, and
`155a6b0af8973e5092d1b0822c73f5bf64297440`.

## Preserved raw evidence

All listed files are verbatim copies from the manager evidence root.

| File | Bytes | SHA-256 |
|---|---:|---|
| `attempt-1/work-order.md` | 10,773 | `0c41a2aef9abb0d92ad0293959ff0893c4593d3862c784c97b900d5697bd210d` |
| `attempt-1/luna-response.md` | 1,363 | `66951fb7e8f15b20027f44491c01e515ea6d87cc5e17cf09def15034debfe0bb` |
| `attempt-1/luna-meta.env` | 227 | `16930900950566ddf97679305fb4212f64edc943ed5f47bd9d3ce96b2d9bcbbe` |
| `attempt-1/luna-stderr.log` | 4,883,085 | `848422fe03e8dbc41a32e7ad973a1136291c07d8f5c28f520ee4ea44db00b6d8` |
| `attempt-2/repair-order.md` | 7,860 | `f957d1461cb6aba6a302530dd8cc2c64a8cd67cb55b1c2bef9a622942f9bb80c` |
| `attempt-2/luna-response.md` | 1,553 | `f34a582a511e18425e1baab1ee87e1a7883dd214bad5e1f6e3a7eeafb6b676de` |
| `attempt-2/luna-meta.env` | 227 | `2a2ba125d1c14dfeca6bc6623ac338788bb64b699979982a288650b362d0400b` |
| `attempt-2/luna-stderr.log` | 2,076,197 | `d1e5fb1f4bd8fc9fb70e270d0e166c5efe967f2f122eeb70c5a26196c9d046a3` |
| `manager/manager-counterexamples.py` | 4,079 | `eaaccc967160cbe2f93e5fc1d59dfe5b6639362e1c61daf1438a9a2a49030140` |
| `manager/manager-counterexamples-attempt-2.log` | 2,422 | `a8817df569deecdf1e262bad8ad77ecdd72e159023175b9e1758c92f0fb5480f` |
| `manager/attempt-2-blockers.py` | 2,195 | `3f4a3b57f55f17a827b5c9ef714396a147c52641c1f2dd9cec6e2f8a2605eda0` |
| `manager/attempt-2-blockers.log` | 2,222 | `20e2cd3d5fa98482f2709056bfa5727d35d1aa266b5910baea46358ff9328597` |
| `manager/final-independent-gates.log` | 13,196 | `d998c31613b715375f6f1f03813e96873bae272eaba8a556c09e9553b4b14641` |
| `sol-xhigh-follow-on-architecture-review.md` | 9,662 | `d00d0c2d93f72ae0aabbcf346900288cd7eb72c991510f175581b8f6a8d2406e` |

## Exact frontier

M-V5A did not falsify schema-v3 qualification or equal sample coverage. It
failed to qualify the route authority after the complete 2/2 implementation
budget. The smallest next design decision is whether planned profiles are
structural future authorities that generic validation accepts but execution
rejects, and to freeze one exact current/public executable prefix. Any future
attempt must remove invented executable selectors and give evidence profiles
the runtime role required by native vectors. It must also require a distinct
invalid-source/located-diagnostic authority for every example and model future
evidence routes as reading artifact/map inputs rather than creating product
outputs. No later M-V5 stage may start from either rejected candidate.
