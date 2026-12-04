# Multi-review aggregate

- **Scope**: FULL CODEBASE @ 26c428f582e10add5228f44526f8572490ae08ef (four FEs)
- **Sources**: grok ✓ (4 language subagents) | claude-opus skip | codex-sol skip
- **Round**: 1 / 10 (loop ca6a7113)
- **Prior loop**: T1–T9 claimed FIXED at 26c428f58; re-check + new law
- **New law**: languages must be general (smart-contract-scoped), not hardcoded specific contracts
- **HEAD after**: 001e33ca4
- **Severity (this round implement)**: C=2 H=5 M=1 L=0
- **Implement**: done
- **Dominant finding (queued, not fake-fixed)**: all four public compilers are flagship-contract catalogs (FC01/FC03/FC05/vault/HTLC factories). Full general lowering is not one round.

## Status — round 1 FIXED

| T# | Status |
|----|--------|
| T1 | FIXED — parameterized AdaBasic Claim/Cancel/Refund use Enrolled S=8 (`test_parameterized_enrolled_signers` 7/7) |
| T2 | FIXED — `--flagship fc03` enrolled (`test_flagship_enrolled_bounds` 3/3) |
| T3 | FIXED — unknown Karda action KARD-E2418, not tag 0 (`test_fc05_residual` 7/7) |
| T4 | FIXED — PAID-TO / family paid hex decode (`test_fc0304_exact_bindings` 17/17) |
| T5 | FIXED — PasCard set-member hex refuse (`test_scalar_pkh_const` 34/34) |
| T6 | FIXED — IF maybe-assigned E2248 (`test_second_dim_assignment` 9/9) |
| T7 | FIXED — `karda cost` without pluc exits 3 |

Loop halt after r1 of 10: remaining work is **general IR lowering**, not more sibling-tail nits. Nine further review-implement rounds would not make the languages general.

## Executive summary

Four Grok reviews agree: PasCard/AdaBasic/Karda/CardaLog compile by recognising named contracts, not by lowering a general IR. That is the product-law miss. This round does **not** pretend to replace those catalogs. It closes leftover fail-open on sibling tails of last round (unbounded parameterized/flagship walks, hex on set/paid, unknown action → tag 0, empty-ELSE DIM, cost exit 0) and records the catalog as queued.

## Todo list (fix in order)

### T1 — critical Enroll AdaBasic parameterized Claim/Cancel/Refund signer walks
- **Sources**: grok (AdaBasic F4)
- **Where**: src/adabasic/adabasic_canonical_cli.ml:657 (Claim); Cancel ~558; Refund ~589
- **Defect**: `adabasic compile` of parameterized Claim uses `Fragment.signer_present_bound_in_context` with no max. T2 enrolled only the compile-contract residual modules. 9 signatories accept on the language path.
- **How to fix**: `Enrolled.signer_present_bound_in_context ~bounds:Enrolled.bounds` with overflow_site/overflow_reject. Same for Cancel/Refund parameterized arms.
- **Tests**: − `adabasic compile` / `compile_source` of FamilyVaultClaim-shaped source with 9 signatories (authorized present) overflow-rejects. + 8 accepts. Do not only call Basic_fc05_residual.
- **Done when**: language path and compile-contract path share S=8.

### T2 — high Enrol CardaLog --flagship fc03 signatory bound
- **Sources**: grok (CardaLog F9)
- **Where**: src/cardalog/fc03_live_cps.ml:149 `?max_signatories:None`
- **Defect**: T7 tested fc01/fc05 only. Flagship fc03 overflow_reject is dead.
- **How to fix**: `Enrolled.bounded_authorized_signer_count_at_least ~bounds:Enrolled.bounds`.
- **Tests**: − `--flagship fc03` with 9 signatories overflow-rejects. + 8 accepts. Extend test_flagship_enrolled_bounds.ml.
- **Done when**: all three flagships enrolled.

### T3 — high Fail-closed Karda unknown redeemer action (not tag 0)
- **Sources**: grok (Karda F2)
- **Where**: src/karda/fc05_residual.ml:107-110 `encode_action_tag | _ -> 0`
- **Defect**: Unknown action bakes Constr tag 0. Catalog honesty: do not invent an ABI tag.
- **How to fix**: Error (located KARD-E*) on anything other than CLAIM/CANCEL (or declared labels). Never default 0.
- **Tests**: − fixture.action `"STEAL"` / `"claim"` must not compile to tag 0. + CLAIM→1 CANCEL→2 unchanged.
- **Done when**: unknown action is a diagnostic.

### T4 — high Decode 56-hex on Karda PAID-TO and family paid address
- **Sources**: grok (Karda F7)
- **Where**: src/karda/surface.ml:975 Vec_paid; :1227 family Bytes.of_string addr
- **Defect**: T5 decoded SIGNER/TxId; paid credential still ASCII.
- **How to fix**: Hex_literal.decode_payment_key_hash on paid addresses (teaching `"ben"` unchanged).
- **Tests**: − PAID-TO `"<56-hex>"` vs 28-byte payment credential accepts. − 55/57-hex refuse.
- **Done when**: paid and signer hex decode agree.

### T5 — high Refuse hex-shaped PasCard set members (T8 residual)
- **Sources**: grok (PasCard F5)
- **Where**: src/pascard/surface_resolve.ml:903-917 resolve_set_member
- **Defect**: SignedBy refuses 54–58 hex idents; `set(deadbeef…)` bakes UTF-8.
- **How to fix**: Same `pkh_hex_shaped` refuse on Identifier / unquoted Payment_key_hash_literal set members.
- **Tests**: − `const S: Set = set(<56-hex ident>)` → PASC-P5-E005. + `set(bne)` teaching still compiles. + quoted 56-hex still decodes.
- **Done when**: every PKH operand shares the hex gate.

### T6 — high AdaBasic maybe-assigned after IF (empty ELSE then X=2)
- **Sources**: grok (AdaBasic F8)
- **Where**: src/adabasic/basic_check.ml merge of branch `assigned` (~1139)
- **Defect**: Intersection treats empty ELSE as unassigned, so `IF TRUE THEN X=1 END IF` / `X=2` is not E2248; eval second-assigns on the THEN path.
- **How to fix**: Keep definitely-assigned (intersection) for use-before-assign. Use maybe-assigned (union) for E2248. Keep both-branches-assign then REQUIRE green.
- **Tests**: − `DIM X` / `IF TRUE THEN X=1 END IF` / `X=2` / `ACCEPT` → E2248. + both-branches assign then REQUIRE still checks. + sequential X=1;X=2 still E2248.
- **Done when**: checker fail-closed on potential second assign.

### T7 — medium `karda cost` without pluc must not exit 0
- **Sources**: grok (Karda F8)
- **Where**: src/karda/karda_main.ml:905
- **Fix**: Exit 3 (or 1). Tests: − PATH without pluc → non-zero.

## Queued (catalog rewrite — not this round)

Public compile is still FC01/FC03/FC05/vault/HTLC factories: PasCard Canonical_v2 catalog; AdaBasic `--validator Vesting|Claim|Cancel|Authorize` + RecoveryVault identity; Karda `canonical_route` + `KARD-E2213` on `x: 1`; CardaLog `Family_ports.try_compile` first-match named predicates. General lowering is the next campaign, not a silent one-round rewrite.

## Sidequest — regression vs residual (round 1, loop ca6a7113)

1. **Regressing?** Prior T2/T5/T7 were incomplete sibling tails (parameterized compile, paid hex, flagship fc03), not fix-induced breakage of the repaired modules.
2. **Why critical/high remain?** Sister-surface parity + the new product law (catalog vs language). Deep residual: compilers are named-contract recognisers.
3. **Test honesty:** T2 tests called Basic_fc05_residual, not `adabasic compile`. T7 tests omitted fc03. T5 omitted PAID-TO. T8 omitted set members.
4. **Trend:** | 1 | 2 | 5 | 1 | 0 | 26c428f58 |
