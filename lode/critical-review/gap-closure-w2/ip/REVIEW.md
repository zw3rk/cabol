# Lane I-P review — gap-closure W2 (pascard own-script identity + credential equality)

reviewer: GLM-5.3 (gap-closure w2 lane review, fresh context)
worktree: `/Users/angerman/Projects/zw3rk/cabol-ip-gap01`, branch `family/ip-gap01`
range reviewed: `ac04a625ecd12eba89f9ddd314b8e6dce8824bee..HEAD` (3 commits,
linear: 79673bdc7 → 9d49dad9f → 6a69b8c7a; parent of the first lane commit is
exactly the W2-dispatch controller HEAD `ac04a625e`, confirmed via
`git log --format="%h %p"`)

## Verdict: ACCEPT

The lane delivers the WO's fixed semantics (context-derived own credential,
bytewise equality, party-keyed probes) on the canonical route, additively,
inside the ACL, with value-level tests whose outcomes I reproduced. Every
claim in IP-REPORT that I could check reproduced exactly, including the
failing-test attribution and the PC-03 base-passing claim (after correcting
an environment error of my own, see §Checks, item 8). Three minor findings,
none blocking; the merge carries one controller-owned consequence already
flagged by the report (PC-03 re-pin, R-P precedent e09c16cdf).

## Findings

1. **[minor] Dead defensive `try` in `build_body` — latent, not reachable.**
   `src/pascard/value_predicates.ml:1658-1668`: the refactored code binds
   `let term = …` (which fully evaluates the leg chain, where `Leg_error` is
   raised at `value_predicates.ml:1633`) and only then wraps `(try Ok term
   with Leg_error d -> Error [d])`. In OCaml the `let` evaluates outside the
   `try`'s dynamic extent, so the handler can never fire; at base the chain
   was constructed inside the `try` (`Ok (chain …)`), which converted a
   `Leg_error` into a located diagnostic list. I verified no reachable path
   raises today: every user-reachable refusal (legacy mixing, `case`
   placement, redeemer operands, undeclared datum fields, non-Spending
   purpose) is emitted by `scan_program` / `check_datum_operands` / purpose
   checks before `build_body` runs (`value_predicates.ml:1695-1698`); the
   `other ->` fallback of `leg_of_predicate` is unreachable because
   `rejects` is filtered by `is_value_predicate` (`:1610-1615`); and
   `predicate_uses_own_hash` (`:1394-1416`) covers exactly the bytes-operand
   slots of every value predicate that the resolver can fill with
   `Bytes_own_hash` (`surface_resolve.ml:1688-1743`; signer/beneficiary are
   on non-value predicates and never enter `rejects`), so
   `unsupported_own_hash` cannot fire with `own = None`. Behavior on all
   reachable paths is identical to base — but if a later lane adds a
   reachable `Error` to `leg_of_predicate`, the compiler now crashes with an
   uncaught exception instead of emitting the located diagnostic the shape
   promises. Recommend the controller move the `try` around the construction
   (or delete it) in a follow-up. Not blocking.

2. **[minor] Located-diagnostic tests pin the line, not the column.**
   `test/pascard/test_ip_identity_predicates.ml:479-503`
   (`assert_diagnostic` asserts only `primary.Diag.line_start = line`).
   COMMON-LAWS "Value-level tests" asks for exact source positions
   (`file:line:col`); the report even cites a column ("PASC-P5-E023 … at
   `8:35`", §3) that no test pins. The diagnostics themselves carry columns
   (verified via `expect_context`'s span use, `surface_resolve.ml:1258-1270`);
   only the test assertions are line-level. Minor hardening opportunity.

3. **[minor] One fail-closed test case is misnamed.** The "malformed address
   rejects" case (`test_ip_identity_predicates.ml:424-436`) actually builds a
   malformed **TxOut** (`Constr 5`), which rejects at the TxOut tag check;
   an Address with tag ≠ 0 is not directly exercised anywhere (the deeper
   credential-tag-7 case at `:438-449` covers the path below it). The
   Address-tag path is structurally identical (`expect_constr ~tag:0` on
   `addr_d`, `value_predicates.ml`, `own_hash_term`'s `decode_own`), so this
   is cosmetic.

Observation (not a finding): `OwnHashIs(Context.OwnHash)` self-equality runs
the context walk twice (the leg embeds its own `own_hash_term` plus the
program-level prologue decodes `own`) — correct, redundant, and honestly
admitted in report §6.5.

No REJECT-grade issues: no hidden limitations (everything material in the
diff is either tested or reported in §6), no ACL breach, no test weakening,
no fixture drift, no attribution trailers, no push.

## Checks run (all in this session, commands and outcomes)

1. **ACL / diff boundary** — `git -C … diff --name-only ac04a625e..HEAD`:
   15 files, all in `src/pascard/`, `test/pascard/`, plus
   `lode/…/lanes/IP-REPORT.md`. Inverse grep for anything else: no match.
   Grep for `corpus-idiomatic|migration-ledger|locked_fc01|flake.nix`: no
   match. No ACL amendments claimed and none needed (diff ⊆ WO ACL).
2. **Commit hygiene** — `git log --format=full` over the range: three
   commits, plain author identity, no `Co-authored-by:`/`Generated-by:`/
   attribution trailers. `git for-each-ref … refs/heads/family/ip-gap01`:
   no upstream — branch never pushed.
3. **Fixture pin check (run myself)** —
   `shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`:
   `e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c`,
   `3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196`,
   `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
   `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`,
   `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`
   — identical to the report's §4 and to the campaign baseline. Route
   rejections via the lane's built binaries, all **exit 1** with the
   recorded diagnostics: cabol (parse refusal, the `SCRIPT-CONTEXT` frame),
   pascard `2:5 [PASC-E2001]`, adabasic `[ABAS-E2101]`, karda (syntax
   refusal), cardalog `CLOG-LC2-E-PARSE 1:33`.
4. **Corpus spot-check (additivity, route behavior)** — parsed five pascard
   artifacts read-only with the lane's `pascard` binary: CU-005 (auction),
   CU-017 (escrow), CU-021 (htlc), CU-045 (stableswap), CU-116 (muesliswap):
   all **exit 0, parsed-clean**, names `CardanoFoundationTemplateAuction`,
   `CardanoFoundationTemplateEscrowAiken`, `CardanoFoundationTemplateHtlc`,
   `MinswapStableswap`, `MuesliswapOnChainTokenVerification` — matching each
   unit's `VERIFICATION.md` `## pascard` baseline (exit 0, parsed-clean).
5. **Serialized build + lane-scoped tests** —
   `DUNE_CACHE=enabled direnv exec . dune build -j 1` → exit 0;
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 ./test/pascard` →
   exactly three failing runners: `flagship-envelope:5:native artifact and
   sizes`, `threshold-v2:15:v2 size and cost envelopes`,
   `pascard-pc03-installed-api:0:Lower and Pascard CMI digests match
   approved PC-03`. This is exactly the report's §3 failure set. Direct IP
   suite run (`dune exec … test_ip_identity_predicates.exe`): `Ran: 8 tests
   in: 0.44 seconds. OK`, exit 0 — matches §3.
6. **Base attribution (clean scratch worktree at `ac04a625e`, shared dune
   cache, direnv env)** — `test_flagship_envelope`: FAILED case 5 only;
   `test_threshold_v2`: FAILED case 15 only; `test_pc03_installed_api`:
   `Ran: 3 tests … OK` (exit 0). So both envelope failures are pre-existing
   at base, and PC-03 passes at base — the report's §3/§6.1 claims are true.
   On the lane branch, PC-03's failure fires at the
   `Cabol_pascard__Pascard` digest assert (the `Lower` assert passes first;
   rerun myself, output line 30: "Cabol_pascard__Pascard CMI digest must
   match PC-03"), matching §6.1 including the cited test lines. The lane did
   not touch the pin; re-pinning is controller-owned (R-P precedent
   `e09c16cdf`).
7. **Non-vacuity (run myself)** — `/tmp/ip_nonvacuity.pascard`
   (`Context.OwnHashIs(Datum.beneficiary)` + own-keyed probe): at base,
   `pascard parse` **exit 1** with `:8:28: error: [PASC-P5-E010] expected
   '.'`; on the lane, **exit 0**, `body: [require; require; accept]` —
   byte-identical to the report's §3 evidence: the forms were rejected
   before and are new accepted surface.
8. **Reviewer process note (honesty about my own check)** — my first
   base-attempt ran the test executables directly outside the direnv
   devshell; `ocamlobjinfo` was then not on PATH (exit 127) and PC-03
   "failed" at base in all three cases. Rerun inside the devshell (as the
   dune stanza does), PC-03 passes at base. The report was right; my
   environment was wrong. Recorded here so the record is complete.
9. **Residual byte-for-byte claim (run myself)** — compiled an OwnHash-free
   value-route program WITH datum operands at base and on the lane
   (`pascard compile`): residuals byte-identical
   (`sha256 a1e919edb4668a2e78a556099755e8dee54b4f6d773b311a068a073dfc6a686e`
   both sides); likewise a NO-datum-operand program: byte-identical. Both
   branches of the refactored `build_body` (`datum_stage` with/without the
   prologue) preserve the previous lowering for old programs.
10. **Semantics of the walk (code read, full diff)** —
    `own_hash_term` derives the own credential exactly as the WO fixes:
    ScriptContext `Constr 0` → field 2 (`P3.ScriptContext.script_info_idx =
    2`) → Spending (`spending_tag = 1`) → field 0 TxOutRef (`Constr 0
    [TxId bytes; Index int]`), then a `fix` loop over TxInfo field 0 inputs
    matching id bytewise (`PEqualsByteString`) AND index
    (`PEq`→`EqualsInteger`, `src/uplc/codegen_textual.ml:123`); on first
    match the TxOut (`P3.TxOut.constr_tag = 0`) Address (`Constr 0`)
    credential must be Script (tag 1) — PubKey (tag 0) and any other tag
    reject — and the walk CONTINUES so a second identically-keyed input
    rejects (duplicate law); unresolved reference rejects at list end;
    non-Constr/non-bytes/non-int shapes error the builtin (fail closed).
    `OwnHashIs` lowers to `PEqualsByteString(own, expected)` → success |
    reject. All constants checked against `src/common/plutus_v3.ml`.
    The own-hash prologue runs once and `predicate_uses_own_hash` provably
    covers every resolver slot that can produce `Bytes_own_hash`.
11. **Report honesty** — present, all seven mandated sections; every
    checked claim reproduced (fixture digests, route exits, base failures,
    PC-03 base-passing + exact firing assert, non-vacuity bytes, Q-R shells
    3/4 ruling citation — recorded controller-side at
    `lanes/VP-REPORT.md:334`); limitations (PC-03 re-pin, composition
    posture, minting-purpose gap, self-equality) are disclosed and scoped,
    none hidden.
12. **Test files diff discipline** — `git diff` on `test/pascard/` shows
    only extensions: one new test file + dune stanza, and two new
    `Bytes_own_hash` match arms in `test_scalar_pkh_const.ml` carrying the
    same `assert_failure` strength as the neighboring arms (exhaustivity
    after the new constructor; no assertion weakened or removed).

## Dimension summary

- **A. Law compliance**: PASS (checks 1-4, 11; no amendments needed).
- **B. Additive-only**: PASS (checks 3, 4, 7, 9, 12; parser interception is
  spelling-exact and ordered after the Datum branch; no renumbering).
- **C. Implementation correctness**: PASS (check 10; fail-closed matrix
  exercised by the suite: unresolved ref, tx-id/index mismatch, PubKey own
  credential, duplicate input, Minting ScriptInfo, malformed shapes).
- **D. Test quality**: PASS (check 5; concrete-case semantics through the
  public route with positive and negative fixtures, located diagnostics for
  seven malformed uses, goldens N/A per §6.8 — the value route has no
  golden corpus; minor findings 2-3 above).

Merge note for the controller: PC-03 must be re-pinned at merge (the
`.mli` additions change the `Cabol_pascard__Pascard` facade CMI digest);
finding 1's dead `try` is a small follow-up candidate, not a merge blocker.
