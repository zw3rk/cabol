verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1; implementer: muse. Reviewed exactly `git diff 2de4303b6..HEAD`,
ending at `156458520b5c69b8e0a59e7f501b403ffe9277d3` (six commits), on
`family/stale-corpus-text` in `/Users/angerman/Projects/zw3rk/cabol-stale-corpus`.

Findings and exact change list:

1. [P2] Three edited minting notes still describe landed census capability as
   absent or blocking. KRD-30 sanctions both `tx[`mint;`count_at(`script)]`
   and `tx[`mint;`count]`. An independent program using both, the scalar
   asset read, and `mintingValidator` checks, compiles, and evaluates correctly.
   These remaining claims contradict the current surface and, in CU-129 and
   CU-203, their own preceding sentence. Under
   `examples/corpus-idiomatic/cardano-2026-08-29/`, change precisely:

   - `CU-001-cardano-foundation-template-anonymous-da/LIMITATIONS.md:80`:
     replace “the only mint view is the scalar” with wording that acknowledges
     the scalar view and KRD-30's per-policy and whole-mint census views.
     Distinguish the remaining raw-map/enumeration/output requirements from
     those shipped counts. Preserve the recorded gap and open re-derivation.
   - `CU-129-muesliswap-myield-contracts/LIMITATIONS.md:96`: replace
     “Unblocks at the census/signer legs” with “The census composition is open
     re-derivation under KRD-30; the signer-subject gap remains (KRD-12).”
   - `CU-203-nft-multisig/LIMITATIONS.md:76`: remove “census” from
     “Unblocks at the output-id/census legs”; explicitly retain KRD-30 as
     landed and its translation as open. Preserve the output-id and
     deployment-operand gaps already stated in that paragraph.

2. [P2] Six revised sentences give the current purpose family as “spending XOR
   rewarding XOR minting”. That is an incomplete enumeration. KRD-28 also
   sanctions `certifyingValidator`, `votingValidator`, and
   `proposingValidator`; its KRD-15(2) amendment explicitly closes the
   non-Spending-purpose remainder. The one-combinator-per-artifact rule is
   still valid. In each location below, remove the three-purpose XOR
   enumeration and retain “exactly one purpose combinator per artifact
   (KRD-05)”, with KRD-27 for minting. If enumerating the family, include all
   six purposes and cite KRD-28 for certifying/voting/proposing:

   - `CU-005-cardano-foundation-template-auction-aike/LIMITATIONS.md:60`.
   - `CU-052-cip-113-programmable-tokens-core/LIMITATIONS.md:101`.
   - `CU-115-teddyswap-uada/LIMITATIONS.md:105` and `:115`.
   - `CU-160-wsc-programmable-token-proof-of-concept/LIMITATIONS.md:98`
     and `:108` (the existing “governance since KRD-28” aside does not
     complete the XOR list or name certifying).

These are prose corrections. They require no artifact, compiler, digest, or
accept/reject change. The remaining checked work is supported as described below.

What I checked:

- Scope: 56 changed paths comprise 53 `LIMITATIONS.md` files, the two ledgers,
  and `lode/DEBT.md`. Item 1 changes 50 note files. There are no executable,
  artifact, fixture, or historical lane-report changes in the reviewed diff.
  `git diff --check 2de4303b6..HEAD` exits 0.
- Item 1: sampled CU-001, CU-005, CU-052, CU-084, CU-095, CU-129, CU-160,
  CU-201, CU-203, and CU-227. Read KRD-27, KRD-30, and R3-MK report section 5;
  additionally checked the repeated purpose wording in CU-115 against KRD-28.
  The minting-boundary correction itself is supported. The sampled notes
  preserve the existing artifact posture and describe translation as open,
  rather than claiming a retranslation. The textual inconsistencies above
  prevent accepting item 1 as finished.
- Independent mint probe: used this worktree's installed
  `_build/install/default/bin/karda`, without invoking a build. The small
  `mint-probe.karda` uses `PlutusV3.mintingValidator`, the own-policy
  empty-name quantity read, `count_at`, and whole-mint `count`.
  Both `check` and `compile ... -o mint.uplc` exit 0. With the fixed evaluator,
  exactly one empty-name token accepts; quantity two, an extra name under
  the own policy, and an extra asset under another policy each reject.
- Item 2: parsed all before/after JSON rows and checked their order and keys.
  Exactly 565 of 775 rows change, exclusively in `diagnostic`: cabol 154,
  adabasic 154, cardalog 140, karda 117. Every changed value equals the
  author's `sweep-final.jsonl` diagnostic and has `current_exit: 0` there.
  No nonzero-exit row changed. Independently reran 15 changed rows: cabol
  CU-001/061/145/236, adabasic CU-001/061/145/236, cardalog CU-001/108/236,
  karda CU-005/056/144/236. All exit 0 and match both ledger and sweep.
  PasCard has no changed rows; three additional controls, CU-001/113/236,
  exit 0 and match the unchanged ledger's `name:` marker on stdout. The
  sweep's stderr diagnostic is empty for those controls, as expected.
- Item 3: all 25 catalogue changes alter only `wave`, to W7. Each matches
  current dispositions, the dispositions snapshot at `f32df290a`, and its
  selected row in `W7-makeup-selection.md`. Inspected five explicit samples:
  CC-0043 (none), CC-0062 (W1-candidate), CC-0083 (W0-candidate), CC-0128
  (W1-candidate), CC-0236 (W1-candidate), each becoming W7. Read the sanction
  commit and `74abda132`; the latter already corrected CC-0165/CC-0181 to W7.
  Zero remaining wave mismatches where dispositions supplies a wave. The
  report identifies the separate CU-165 units-wave and CC-0181 linkage
  questions as left undecided; this diff does not silently decide them.
- Item 4: `src/cps/transform_expr.ml:1579` maps INTEGER-TO-BYTES and
  INTEGER-TO-BYTESTRING to the same checked ternary PIntegerToByteString
  lowering. CBL-34 supports the unsigned conversion with Boolean endianness,
  width, value argument order. The CU-149 correction accurately leaves the
  sign-prefixed seal composition open and its artifact untouched.
- Item 5: independently copied the shipped CU-008 source into probe files,
  inserted a `bytes[`len(datum`player2)]<>0` guard in the candidate, and
  checked/compiled both with the installed Karda. All four commands exit 0.
  Old and candidate both ACCEPT a 28-byte player2 and REJECT 27-, 1-, and
  0-byte player2 contexts with the oracle signature and a post-expiration
  validity start. This confirms the Shape_bytes28 boundary in
  `src/karda/locked_ast.ml:390` pre-empts the empty sentinel. The author's
  `eval-cu008.log` ends `VERDICT: FAIL` because its exploratory script expected
  old/empty to accept; the actual recorded old/empty rejection agrees with
  this independent rerun and supports the final NO decision. The extra 27/1
  cases are independently established here, rather than attributed to that
  two-context log. CU-082's complete derivation still needs unsanctioned
  sha3_256; concat alone does not express its source rule (KRD-17). CU-128
  still lacks the token-name/map and redeemer-index operands; KRD-34's
  byte-to-integer view does not supply them. The three NO decisions stand.
- Artifact freeze: independently hashed and compared all 775 ledger artifacts
  byte-for-byte with base, including CU-008/082/128 and CU-149. All are
  identical and match their ledger SHA-256 values.
- Items 6/7: reran `python3 scripts/test/family/check_family_contract_coverage.py
  --audit` and `--check-generated`: both PASS, exit 0. Audit reports 153
  sources, 15 Aiken, 40 implementations, 32 cells, 77 semantic and 54 ABI
  checks. `python3 scripts/test/family/check_language_sample_parity.py
  --check-generated` exits 0. `python3 scripts/test/family/ledger_digest_refresh.py`
  reports 775 rows, zero stale digests, exit 0. History at `9f034e061`
  supports the October 13 census/pin refresh. Header dates are unchanged.
  The DEBT accounting otherwise matches the diff and these checks; item 1
  needs the prose revisions above before its closure is accepted.
- Sweep evidence: parsed all 775 author rows: HOLD 775, IMPROVE 0, REGRESS 0;
  exits are 720 zero and 55 one. Read `sweep-final.log`. This is author
  evidence for the full sweep; my independent live route check covers the
  18 samples listed above. HOLD is not treated as runtime acceptance.

Probe evidence and reproduction scripts are in
`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/stale-corpus-probes/`.
Run `python3 <that directory>/review_probes.py ledger`, `census`, and
`compile-eval`, then `python3 <that directory>/additional_checks.py` from the
worktree. Per-command JSON logs preserve exact absolute argv, exit code,
stdout, and stderr; the directory also contains the reviewed diff, note
samples, all artifact digests, and wave/diagnostic comparisons.

Every evaluation invoked only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`
by full path, with evaluator and subprocess timeouts. No dune, lake, build,
full suite, commit, or push was run. Only this dossier and probe files were written.
