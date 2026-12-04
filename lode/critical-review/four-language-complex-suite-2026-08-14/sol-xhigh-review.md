## Cleared Sol-xhigh audit result

The repository does not yet have the same accepted contract corpus across all four languages.

Five FC families have source files in all four frontend directories, FC02 is only signer-partial, and FC04/FC06 have no frontend source. Even the five source-complete rows are not accepted semantic parity: the current portfolio uses privileged routes, and the approved Karda decision invalidates its old tabular FC00 source. The active goal correctly keeps the target at 32 canonical cells and requires L1–L4 evidence rather than file presence ([goal](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal:15), [Karda decision](/Users/angerman/Projects/zw3rk/cabol/lode/language-family/GOAL-FOUR-LANGUAGE-COMPLETE-CONTRACT-COVERAGE-BEFORE-OPTIMIZATION-2026-08-14.goal:26)). The live CABOL corpus also has 621 passing and 62 failing integration cases, concentrated in complex contracts ([STATE.md](/Users/angerman/Projects/zw3rk/cabol/lode/STATE.md:130)), while the 93/0 `compile-examples` run remains candidate-only ([FULL-COMPLETION-STATUS.md](/Users/angerman/Projects/zw3rk/cabol/lode/FULL-COMPLETION-STATUS.md:173)).

### Recommended complex challenge suite

Rank these eight families in this order. The first six form the minimum challenge suite and already cover SPENDING and MINTING. Governance and AMM are stretch quartets.

| Rank | Family | Purpose and frozen ABI | Required gates | Hard primitives |
|---|---|---|---|---|
| 1 | Joint escrow | SPENDING. Datum: sender, receiver, positive locked lovelace, timeout. Redeemer: Release or Refund. | Release: both sign, receiver paid locked amount, no continuation. Refund: lower bound ≥ timeout, sender signs, sender paid locked amount, no continuation. Bind the datum amount to the actual own-input value. Allow cooperative release after timeout unless the spec explicitly chooses another model. | Purpose validation, own-input identity/value, signatures, time, payments, action dispatch. |
| 2 | Multi-shape vault | SPENDING. Datum sum: `TimeLock(owner,time)`, `HashLock(receiver,digest)`, `Revoke(admin)`. Redeemer carries hash preimage only where relevant. | Exact constructor/arity checks. Time/signature, SHA-256/signature, or admin signature according to the selected arm. Reject unknown shapes. Freeze this as authorization-only or explicitly add payout/no-continuation rules; do not imply payout without checks. | Data constructor matching, typed fields, arbitrary bytes, SHA-256, time, signatures, branch noninterference. |
| 3 | Subscription | SPENDING. Datum: provider, subscriber, positive period/amount, last claim, nonnegative pool balance. Redeemer: Claim(n) or Cancel. | Bind input lovelace to pool balance. Claim requires n>0, provider signature, time boundary, sufficient balance, provider payment, unique continuation found by script identity, exact datum/value update. Cancel requires subscriber signature, no continuation, and refund. | Integer arithmetic, output search, datum transition, input/output value accounting, action dispatch. |
| 4 | NFT marketplace | SPENDING. Datum: seller, asset identity, positive price, royalty/market recipients and valid BPS. Redeemer: Buy(buyer), Cancel, Update(new price). | Input owns exactly one listed NFT. Buy pays all shares, transfers the NFT to buyer, and leaves no listing. Cancel returns NFT to seller with no listing. Update requires positive price and exactly one continuing output with unchanged configuration and exactly one NFT. | Nested Value maps, BPS multiplication/division, asset transfer, unique continuation, datum equality/update. |
| 5 | Lido-style oracle | SPENDING. Datum: fixed admin, aggregated public key, accepted digest, count. Redeemer: Post(report, signature) or Rotate(new key). | Post verifies the exact BLS equation and exact state update. Rotate requires admin and a valid, non-identity compressed key, or must explicitly state a weaker deployment policy. Both require one unique continuation. | BLS12-381 builtins, SHA-256, bytes, typed state transition, signatures. |
| 6 | Prediction market + outcome mint | SPENDING + MINTING. Market datum carries fixed outcome policy/names, collateral, supplies, resolution parameters, outcome. Redeemer has five actions. Companion mint policy is fixed to the market script and YES/NO names. | Exact state/mint deltas for Split/Merge/Resolve/Redeem. Oracle reference-input origin and datum shape. Mint policy rejects every extra token name under its own policy while allowing unrelated other-policy assets. Require exactly one market input. | Reference inputs, nested mint map/current policy, multi-action state machine, paired script purposes. |
| 7 | Conway governance pair | PROPOSING + VOTING. Admin/controller credentials are compile-time or installed configuration, never redeemer-selected. | Proposal requires configured admin, minimum deposit, exact proposal shape, selected GovAction. Voting requires the fixed controller asset and an explicit policy on vote payload validation. | V3 purpose adapters, proposal/vote ScriptInfo, Data destructuring, configured authority, asset inspection. |
| 8 | AMM pool + LP mint | SPENDING + MINTING. Datum: fixed asset identities, reserves, LP identity/supply, fee. Four actions. | Positive reserves/supply, bounded fee, actual input value equals datum, exact formulas and continuation, exact LP delta. Companion policy permits only the fixed LP name and exactly one configured pool input. | Wide integer arithmetic/division, exact Value accounting, state transition, mint coupling, two purposes. |

Every family needs:

- One accept per action.
- One mutation negative per conjunct.
- Equality and adjacent boundary cases.
- Zero, negative, and oversized integers where relevant.
- Malformed relevant datum/redeemer/context.
- Wrong purpose and wrong ScriptInfo.
- Branch noninterference.
- Ledger-valid semantic, hostile raw-Data ABI, and resource-bound vector classes kept separate.

### CABOL source defects found

- Joint escrow checks payment but not that `LOCKED-AMOUNT` equals the consumed input or that no continuing output exists ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/joint_escrow.cabol:71)). Its comment about the receiver having no claim window is inconsistent with the Release branch, which has no time gate ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/joint_escrow.cabol:86)).
- Multi-shape vault implements the three authorization branches cleanly, but it is not a payout/conservation policy. It also fixes preimages to 32 bytes ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/multi_shape_vault.cabol:55)).
- Subscription lacks positivity checks for period and per-period amount and does not bind datum balance to own-input lovelace. It assumes the unique continuation is transaction output 0 ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/subscription.cabol:100)).
- Marketplace Buy never checks that the NFT reaches the buyer. Price and BPS are unbounded, so negative shares can make payment tests vacuous. Cancel can be satisfied by another copy of the asset. Update permits nonpositive prices and uses output 0 ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/nft_marketplace.cabol:105)).
- Lido Rotate claims to reject zero/malformed keys but performs no such check ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/lido_oracle.cabol:162)). The BLS Post path has meaningful live vectors, but the exact pinned builtin equation still needs independent qualification ([integration vectors](/Users/angerman/Projects/zw3rk/cabol/scripts/test_pluc_integration.sh:4004)).
- Prediction’s spending validator checks the named YES/NO deltas ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/prediction_market.cabol:157)), but its companion mint policy checks only for a market input ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/prediction_market_outcome_mint.cabol:46)). Arbitrary additional token names under the same policy are therefore not excluded.
- Conway Propose takes `ADMIN-PKH` from the redeemer, so an attacker can choose their own authority ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/conway_dao_propose.cabol:53)). Conway Voting similarly takes controller policy/name from the redeemer and explicitly ignores the vote payload ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/conway_dao_voting.cabol:20)).
- AMM assumes positive reserves and LP supply without enforcing them ([source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/amm_pool.cabol:54)). It does not bind input Value to the datum and uses output 0. Its thin LP policy does not restrict own-policy token names ([mint source](/Users/angerman/Projects/zw3rk/cabol/examples/complex/amm_lp_mint.cabol:62)).

Current tests exercise several happy and mutation paths, but miss these attacks. For example, marketplace tests cover payment and update mutations but not missing buyer transfer or invalid BPS ([tests](/Users/angerman/Projects/zw3rk/cabol/scripts/test_pluc_integration.sh:3278)); joint escrow omits continuation/input-value attacks ([tests](/Users/angerman/Projects/zw3rk/cabol/scripts/test_pluc_integration.sh:4603)).

### Aiken reference qualification

There is no accepted exact Aiken reference for the selected complex suite.

For FC00–FC07:

| FC | Tracked Aiken status |
|---|---|
| FC00 | `always_accept.ak` is a plausible exact source candidate, but has no current pinned clean-build/policy receipt ([source](/Users/angerman/Projects/zw3rk/cabol/comparison/aiken-project/validators/always_accept.ak:9)). |
| FC01 | Project Vesting is Claim-only and uses strict `deadline < lower`, not frozen `lower ≥ deadline`; no Refund ([source](/Users/angerman/Projects/zw3rk/cabol/comparison/aiken-project/validators/vesting.ak:23)). Approximate only. |
| FC02 | Illustrative `hello_world.ak` expresses the intended two conjuncts but uses an old, non-project API and has no build qualification ([source](/Users/angerman/Projects/zw3rk/cabol/comparison/examples/aiken/hello_world.ak:1)). Illustrative-uncompiled only. |
| FC03 | Project source uses datum-provided signer list and threshold. Duplicate entries can inflate votes, and it is not the fixed distinct 2-of-3 policy ([source](/Users/angerman/Projects/zw3rk/cabol/comparison/aiken-project/validators/multisig.ak:22)). Approximate only. |
| FC04 | Project NFT source is a strong exact candidate: fixed authority, one own-policy asset, quantity one ([source](/Users/angerman/Projects/zw3rk/cabol/comparison/aiken-project/validators/nft_minting.ak:53)). Still unaccepted until pinned live compilation and vectors pass. |
| FC05 | No exact tracked Aiken source. |
| FC06 | No exact tracked Aiken source. |
| FC07 | No exact tracked Aiken source. |

The project declares Apache-2.0 and Aiken stdlib v2 ([aiken.toml](/Users/angerman/Projects/zw3rk/cabol/comparison/aiken-project/aiken.toml:1)), but `aiken.lock`, `plutus.json`, and build state are ignored. The compile script defaults to an unpinned network-facing `nix run nixpkgs#aiken`, writes decoded UPLC directly to final paths, and emits no source/toolchain/policy receipt ([script](/Users/angerman/Projects/zw3rk/cabol/scripts/compile_aiken_references.sh:21)). The current Nix environment did not expose `aiken`, so no live qualification was possible in this read-only audit.

Author modern Apache-2.0 project validators for missing FC references after the policies are frozen. Import upstream code only with an immutable revision, path, license, and exact-policy audit. For complex families, prefer a small locally authored exact reference. Display “no accepted Aiken reference” until live compile and the shared policy vectors pass. Never show the illustrative Fortuna source as equivalent: it explicitly hardcodes the difficult operation to zero ([source](/Users/angerman/Projects/zw3rk/cabol/comparison/examples/aiken/fortuna.ak:39)).

### Frontend dependency map

PasCard’s current canonical route exposes only FC01/FC03 and a small signer/time/payment requirement set ([API](/Users/angerman/Projects/zw3rk/cabol/src/pascard/pascard.mli:16), [surface](/Users/angerman/Projects/zw3rk/cabol/src/pascard/surface_ast.mli:177)). It needs bytes/Data, subtraction/multiplication/division, typed state, Value/maps, output/reference-input traversal, mint/current-policy, new purposes, SHA/BLS.

AdaBasic has rich structured syntax and all purpose names ([AST](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/syntax_ast.mli:19)), but the package remains a prototype ([API](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/adabasic.mli:1)) and several residual paths still use host-prepared stand-ins rather than live `TxInfo` ([Basic IR](/Users/angerman/Projects/zw3rk/cabol/src/adabasic/basic_ir.ml:24)). Its work is mainly typed live lowering, not more decorative syntax.

Karda must first pass the approved array-language identity gate. Its new syntax recognizes arrays, projections, masks, membership, reductions, scans, and alignment, but explicitly has no public lowering semantics ([syntax](/Users/angerman/Projects/zw3rk/cabol/src/karda/syntax.mli:1)). The stale package API still describes TABLE/ROW and exact-policy specializations ([API](/Users/angerman/Projects/zw3rk/cabol/src/karda/karda.mli:1)). Complex work must use general typed Array IR over live ledger arrays, not another selector.

CardaLog has credible Horn syntax, typed predicates, rules, aggregates, and comparisons ([syntax](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/syntax.mli:23)), but its planner explicitly performs no lowering, evaluation, or validator decision ([planner](/Users/angerman/Projects/zw3rk/cabol/src/cardalog/planner.mli:1)). It needs finite relational evaluation/lowering over live transaction relations. SHA/BLS can be typed deterministic primitive relations; they must not become host oracles.

Dependency-ordered complex quartets:

1. Joint escrow after FC01/FC05 signer/time/payment/action foundations.
2. Multi-shape vault after FC06 bytes/SHA/Data constructors.
3. Subscription after generic state/output/value infrastructure.
4. Marketplace after asset Value and arithmetic.
5. Lido after crypto builtin lowering.
6. Prediction after MINTING/current-policy/reference-input infrastructure.
7. Governance after PROPOSING/VOTING ScriptInfo adapters.
8. AMM after all arithmetic, state, Value, and mint coupling foundations.

### Manifest and generated site architecture

Create a separate `cabol.family-contract-coverage` v1 authority. Do not mutate the legacy 16-cell parity schema in place. The new manifest should contain:

- Contract ID, class, policy version/digest, purpose, configuration, ABI version, variants, vector manifest/digest.
- For each implementation: role (`family-cell` or `reference`), language, exact path, SHA-256, byte count, route ID, L0–L4 level, evidence receipts, first missing gate.
- Reference status: `accepted-exact`, `candidate-exact-unqualified`, `approximate`, `illustrative-uncompiled`, `rejected`, or `absent`.
- Aiken provenance URL, immutable revision, repository path, license, license evidence, toolchain/lock digest, compile receipt.
- `countsTowardCanonical32=false` for CABOL and Aiken.
- Variant topology so Claim/Refund cannot disappear behind one row or inflate the 32-cell count.

Generate site data deterministically from the manifest and exact tracked file bytes. Do not hand-copy source into HTML. The current page has inline hardcoded source ([portfolio](/Users/angerman/Projects/zw3rk/cabol/docs/family-site/portfolio.html:463)), only four language tabs ([portfolio](/Users/angerman/Projects/zw3rk/cabol/docs/family-site/portfolio.html:414)), and still embeds rejected tabular Karda ([portfolio](/Users/angerman/Projects/zw3rk/cabol/docs/family-site/portfolio.html:467)).

The generated page needs six tabs: PasCard, AdaBasic, Karda, CardaLog, CABOL, Aiken. CABOL/Aiken are reference tabs. Add proper `tablist`, stable tab/panel IDs, `aria-controls`, `aria-labelledby`, roving `tabindex`, Left/Right/Home/End keys, variant-tab semantics, mobile wrapping, long-source scrolling, reduced motion, and explicit missing/approximate panels.

Required site gates:

- Manifest/schema and source-hash validation.
- Generate twice and compare bytes.
- Regenerate to a temporary tree and compare tracked output.
- Reject missing, traversal, symlink, duplicate, hash, role, variant, and count mutations.
- HTML parse and ID/ARIA-reference checks.
- `node --check` for generated JavaScript.
- Internal link/path checks.
- Escaping tests for `<`, `&`, backticks, U+2028/U+2029, and `</script>`.
- Browser interaction at 1440×900, 768×1024, and 390×844.
- Pixel inspection across every contract, six language/reference tabs, and every variant. Check clipping, stale code, wrong labels, misleading equivalence, focus visibility, keyboard order, and unexpected artifacts. Preserve a screenshot index and selected full-resolution captures.

### Live reference gates

Aiken acceptance requires a pinned toolchain and tracked lock, clean `aiken check/build`, exact validator title lookup, nonempty blueprint code, atomic artifact publication, source/toolchain/blueprint hashes, shared policy vectors against one retained artifact, clean rebuild identity, and a typed receipt.

CABOL reference acceptance requires exact-source `check` and `compile`, purpose-correct UPLC and source map, one retained artifact evaluated against all shared vectors, exact source/artifact hashes, clean rebuild identity, and an explicit reference status. `compile-examples` alone is not a policy gate.

### Bounded execution plan

1. Sol freezes the eight policies, ABI choices, vector classes, and exact CABOL repair decisions.
2. Luna implements the controller-owned v1 manifest, validator, deterministic generator, reference compiler gates, and site tests.
3. Luna repairs or relabels CABOL references and adds missing exploit vectors. Sol independently reviews each frozen reference.
4. Luna middle-managers dispatch GLM in isolated frontend worktrees. One family/language per lane. The manager reviews the complete diff and independently reruns the lane gates.
5. Sol xhigh reviews each four-language quartet for policy equivalence and true-to-form syntax.
6. Luna integrates accepted receipts and regenerates the site. Sol performs final source, claim, browser, and visual review.

Stop a lane on ambiguous policy, missing common purpose decoder, unsupported primitive, hidden specialization, source/route mismatch, vector divergence, unpinned reference, compile timeout, or failed visual/source drift. Record DEFERRED at the exact frontier.

## Paste-ready Luna controller work order

```markdown
WORK ORDER: C32-COMPLEX-REFERENCE-SITE-V1

Fresh isolated worktree from recorded BASE. Controller-owned paths only:
Makefile; scripts/family_*; test/family/*coverage*; docs/family-site/**;
comparison/aiken-project/**; comparison/compiled/**; comparison/README.md;
comparison/CONTRACT_SOURCES.md; examples/family/**/{SPEC,STATUS,CABOL}*;
review-approved CABOL reference/complex files only. No src/test/examples
frontend-language paths. No push/deploy.

Implement cabol.family-contract-coverage v1 as the sole new-programme authority.
Keep legacy 16-cell parity bytes and claims unchanged. Model 32 canonical cells,
required variants, complex families, L0-L4 evidence, first blocker, vectors,
routes, exact source hashes, and CABOL/Aiken reference roles. References never
increase the 32 count. Use explicit exact/candidate/approximate/illustrative/
rejected/absent statuses.

Write schema and mutation tests first. Generate the portfolio site from exact
tracked source bytes; never duplicate source manually in HTML. Add six accessible
tabs, variant tabs, honest missing panels, provenance, deterministic generation,
drift/link/HTML/JS/escaping tests, and browser screenshot drivers.

Replace the floating Aiken script with a pinned, locked, bounded, atomic
producer/checker flow. Promote no Aiken source without clean live compile,
policy vectors, source/toolchain hashes, and receipt. Preserve illustrative
sources as illustrative. If Aiken is unavailable, report DEFERRED and render
“no accepted Aiken reference.”

Add exploit vectors for each reviewed CABOL complex reference before repair.
Do not weaken policy. Run focused tests under 300s each and suites under 1200s.
Make focused commits. Obtain independent Sol xhigh source/claims/visual review.
```

## Paste-ready per-language GLM work-order template

```markdown
WORK ORDER: COMPLEX-<FAMILY>-<LANGUAGE>-L1-L4

Use the language’s isolated worktree and ACL only:
src/<language>/** test/<language>/** examples/<language>/**.
The Luna middle-manager reads glm-lane, records BASE/status, dispatches GLM,
waits <=1800s, reviews all output/diff/commits/dirt, and independently tests it.
At most two materially different GLM repair orders. No controller FE edits.

Implement frozen policy <ID/version/digest> and exact variants through the
normal public located parser -> checker -> typed native IR -> lowering -> shared
backend. Preserve the language’s form:
PasCard typed Pascal constructs; AdaBasic structured BASIC;
Karda arrays/projections/masks/reductions with no TABLE dialect or policy switch;
CardaLog real finite Horn relations/rules/aggregates with no hidden plan.

Red tests first: every policy conjunct mutation, boundaries, malformed relevant
ABI, wrong purpose, branch noninterference, source-location diagnostics, route
origin, source map, retained-artifact vectors, serial/parallel identity. No host
oracle, expected-result table, filename/comment selector, direct hidden AST,
generated full source, or approximation.

Bound commands: compiler/eval 300s, PluC 600s, suite 1200s. Stop DEFERRED on a
missing shared primitive or purpose decoder; do not simplify the policy. Commit
only reviewed progress. Report exact commands, exits, hashes, artifacts, vectors,
first blocker, residual dirt, and no-push confirmation. A fresh Sol xhigh agent
must accept policy equivalence and true-to-form syntax before quartet promotion.
```

No files were edited, no builds wrote repository artifacts, and nothing was pushed.
