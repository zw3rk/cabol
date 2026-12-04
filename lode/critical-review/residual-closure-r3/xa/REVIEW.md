verdict: REVISE

# Independent review — lane R3-XA (adabasic certifying/voting/proposing), wave 2

reviewer: GLM-5.3 (residual-closure r3 lane review, fresh context)
Worktree `/Users/angerman/Projects/zw3rk/cabol-xa-res01`, branch `family/xa-res01`,
diff `320b75b988e8349b6680b49322d3a8aaf03a2ee8..HEAD` (5 commits:
3904df992, 7822b5c80, 34d835381, 4d64ac702, a1fd7ff58). Reviewed against
COMMON-LAWS.md, WO-R3-XA.md, the adabasic register (`sections/adabasic.md`,
tail ABA-31 at the controller HEAD), and the authoritative Conway/Plutus V3
source (see Finding 1).

The lane's engineering is real and nearly everything it claims is true — I
verified the gates, the suites, the probes and the exemplars myself (below).
One finding blocks the merge: the CERT_CREDENTIAL_IS leg's certificate-kind
classification is wrong against the actual Conway `TxCert` encoding that
on-chain scripts receive, and the report plus the ABA-32 register proposal
state the wrong table (with constructor names that do not exist in Conway
Plutus) as fact. The error direction is fail-closed everywhere I probed
(never a silent accept, never a wrong-purpose acceptance), so this is a
fixable REVISE, not a REJECT.

## Findings

1. **HIGH (blocks merge) — CERT_CREDENTIAL_IS cert-kind tag table is
   inverted vs the authoritative Conway `TxCert`; the flagship stake
   registration/deregistration kinds are rejected and real pool certs
   machine-fault.**
   The implementation classifies certificate tags as "pool registration
   kinds (tags 0–1)" and "credential-carrying kinds (tags 2–9)":
   `src/adabasic/basic_governance_residual.ml:349-355` (comment),
   `:383-434` (`le_pool` = `tag <= 1` → pool error; `le_cred` =
   `tag <= 9` → credential path; `tag >= 10` → reject); documented the same
   in `src/adabasic/basic_core.ml` (Cert_credential_is doc comment) and
   `XA-REPORT.md:109-120` and `:159` and the ABA-32 proposal text
   (`XA-REPORT.md:409-417`).
   The authoritative Conway `TxCert` declaration order (which is what
   `ToData` constructor tags follow and what a script receives) is, from
   `plutus-ledger-api/src/PlutusLedgerApi/V3/Data/Contexts.hs` — fetched
   verbatim by me at tags `1.30.0.0`, `1.40.0.0` and master (identical in
   all three):
   0 `TxCertRegStaking [Credential, Maybe Lovelace]`, 1
   `TxCertUnRegStaking [Credential, Maybe Lovelace]`, 2
   `TxCertDelegStaking [Credential, Delegatee]`, 3 `TxCertRegDeleg
   [Credential, Delegatee, Lovelace]`, 4 `TxCertRegDRep [DRepCredential,
   Lovelace]`, 5 `TxCertUpdateDRep [DRepCredential]`, 6 `TxCertUnRegDRep
   [DRepCredential, Lovelace]`, 7 `TxCertPoolRegister [PubKeyHash,
   PubKeyHash]`, 8 `TxCertPoolRetire [PubKeyHash, Integer]`, 9
   `TxCertAuthHotCommittee [Cold, Hot]`, 10 `TxCertResignColdCommittee
   [Cold]`.
   The names the lane uses (`TxCertStakeRegister` 6,
   `TxCertStakeRegisterDeleg` 7, `TxCertStakeDeleg` 8,
   `TxCertStakeUnRegister` 9 — `basic_governance_residual.ml:349-352`,
   `test_xa_governance.ml:121-126`) do not exist in Conway Plutus.
   Runtime confirmation on MY OWN shapes (probe driver compiled against the
   worktree libs; CEK `evaluate_validator_with_data`):
   - REAL RegStaking (tag 0) with a **matching** credential → **reject**
     (mislabeled "pool registration ... carries no stake credential")
     — should accept; this is the most common credential-carrying cert and
     the natural certifying policy ("the cert registers the stated
     credential") cannot be expressed;
   - REAL PoolRegister (tag 7) → machine fault
     (`unConstrData: expected Constr Data`) — the PubKeyHash walks the
     credential path; should be the well-formed named "no";
   - REAL ResignColdCommittee (tag 10, credential-carrying) → reject as
     unknown;
   - REAL tags 2–6 and 9 behave as documented (field 0 is a credential
     under both tables for those tags).
   The lane's suite is self-consistent with the wrong table
   (`test_xa_governance.ml:121-126` builds "StakeRegister" as tag 6,
   "RegDRep" as tag 3, "PoolRegister" as tag 0), so its green matrix cannot
   catch this. Severity: fail-closed direction only (no silent accept / no
   wrong-purpose acceptance found anywhere), but "shipped with genuine
   value-level semantics" (report summary line 13) is not true for this leg
   on real ledger certificates, and ABA-32 as drafted would bake the false
   table into the style guide. Required fix: correct the classification
   (credential-carrying tags 0–6, 9, 10 with a field-0 credential read;
   pool kinds 7/8 the named well-formed "no"), update the fixtures, the
   module/core doc comments, the report's design-decision/semantics-table
   rows, and the ABA-32 cert-kind list; re-run the certifying CEK matrix on
   the corrected real-Conway kinds.

2. **MEDIUM — the report and ABA-32 assert a false Conway fact with
   invented constructor names (folds into Finding 1).**
   `XA-REPORT.md:109-120` ("the Conway credential-carrying cert kinds (TxCert
   tags 2–9: RegDeleg, RegDRep, UpdateDRep, UnRegDRep, StakeRegister,
   StakeRegisterDeleg, StakeDeleg, StakeUnRegister)") and the ABA-32 text at
   `XA-REPORT.md:409-417` repeat the invented table; the disclosures section
   does not treat it as a limitation (evidently believed, not concealed —
   hence REVISE, not REJECT). The register rule text must be corrected with
   the code fix before the controller applies it.

3. **LOW — ABAS-E2280 is now unreachable dead code on every input, while
   the report presents it as live defense in depth.**
   `src/adabasic/syntax_parser.ml:1304-1321`: `validator_purpose_word`
   recognizes exactly {SPENDING, MINTING, CERTIFYING, REWARDING, VOTING,
   PROPOSING} and `purpose_context_purpose` now maps all six, so the E2280
   branch (`syntax_parser.ml:1354`) can never fire for any word. The report
   (disclosure 3) says it is "unreachable for the six purpose words", which
   is accurate but understates: it is unreachable, period. The capability
   flips in the sibling suites are lawful (the still-reachable refusal
   posture — the dangling purpose line, ABAS-E2101 — is pinned with exact
   line/column in the MA/XR/QR/XA suites, e.g. `test_xa_governance.ml:636-647`,
   `test_qr_route_landing.ml:370-372`), so no assertion strength was lost on
   a reachable posture. Note for the controller: consider deleting the dead
   branch or keeping it with an honest "unreachable" comment.

4. **NOTE (no action) — installed-API digest re-pin is the sanctioned
   additive-only class.**
   `test/adabasic/test_adabasic_installed_api.ml:110-120`: `basic_core.mli`
   digest `416665d4…` → `fe92192a…`, disclosed with before/after; the `.mli`
   diff is purely additive (eight constructors + `governance_action_kind`),
   same precedent as X-R/MA. Verified by reading the diff.

## What I verified as TRUE (all run by me in this session)

- **ACL/law compliance (dimension A): PASS.** `git diff --name-only
  320b75b9..HEAD` touches only `src/adabasic/`, `test/adabasic/`, and
  `lanes/XA-REPORT.md` (nothing else; no corpus ledgers, no register files,
  no controller files). No attribution trailers on any of the 5 commits
  (`git log --format='%B' | grep -iE 'co-authored|generated-by|assisted-by'`
  → empty). Branch has no upstream — never pushed. Locked fixtures
  byte-identical: `git diff 320b75b9..HEAD -- test/family/locked_fc01/` is
  empty and `shasum -a 256` matches the report's five recorded pins
  (e04afa5e…, 3a8ae2ce…, 964b9604…, ad279f33…, a806be07…).
- **Five locked-fixture routes: exit 0.** `_build/install/default/bin/<lang>
  <parse|check> test/family/locked_fc01/family_vesting_claim.*` →
  `cabol parse exit: 0 / pascard parse exit: 0 / adabasic parse exit: 0 /
  karda check exit: 0 / cardalog check exit: 0`.
- **Scoped suites (run by me):** `test_xa_governance` 20/20 OK (0.23s),
  `test_ma_minting` 15 OK, `test_xr_rewarding` 14 OK, `test_qr_route_landing`
  11 OK — the sibling wave-1 minting/rewarding lanes hold (no regression).
- **Wrong-purpose fail-closed, per purpose, on MY OWN shapes (dimension B):**
  probe driver (native exe linked against the worktree's
  cabol_adabasic/cabol_backend libs, no worktree files touched) feeding
  foreign ScriptInfo shapes through the reference CEK:
  `VOTE x certifying SI → reject`, `VOTE x proposing SI → reject`,
  `VOTE x spending SI → reject`, `VOTE x voting SI arity 2 → reject`,
  `CERT x voting SI → reject`, `CERT x proposing SI → reject`,
  `PROP x certifying SI → reject`, `PROP x voting SI → reject`
  (all "reject(error term)" — the named purpose-gate message). Wrong-purpose
  PROGRAMS also reject located through the compile route:
  governance leg under SPENDING → `[ABAS-CTX-CORE]` located 1:1;
  `VOTER_IS_DREP()` inside a CERTIFYING payload body → `[ABAS-XA-CORE]`
  located 7:1; `CERT_AT_INDEX` inside a REWARDING payload body →
  `[ABAS-XR-CORE]` located 7:1. No silent acceptance path found.
- **FAM-2 upheld:** no identity operand or literal exists on any leg —
  `resolve_credential` (`basic_governance_residual.ml:607-629`) refuses
  every operand that is not an exact live Credential payload-field binding;
  the check layer applies the ABAS-E2273 law; credentials/keys carry no
  literal spelling anywhere in the diff.
- **Voting and proposing tag tables are authoritative-correct:** Voter
  (Committee 0 [Credential], DRep 1 [Credential], StakePool 2 [PubKeyHash])
  and GovernanceAction (ParameterChange 0 … InfoAction 6) and
  ProposalProcedure = Constr 0 [deposit, returnAddr, action] all match the
  fetched `PlutusLedgerApi/V3/Data/Contexts.hs` / `Governance` verbatim;
  `governance_action_kind_tag` (`basic_core.ml`) matches 0–6.
- **Failure-set gate (dimension B, required): PASS.**
  `DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (full serialized
  capture, ~46 min under host load 64): failing-signature extraction yields
  the **17 base signatures exactly** (a4g-fc05-residual:12;
  adabasic-installed-api:{0,1,8}; constant provenance:{6,7}; CPS producer
  seams:{0,1,10,11,12,13}; flagship-envelope:5; lsp_compile_helper:5;
  pascard-pc03-installed-api:0; test_blaster_theorem_keywords:2;
  threshold-v2:15) plus one extra, `reg-c07-lexer-columns:15` — the
  known collision-sensitive flake; one rerun of
  `./_build/default/test/reg_C07_lexer_columns.exe` → "Ran: 17 tests … OK",
  discriminated per the law. **0 NEW deterministic signatures.** No
  driver-d2/d3 failures appeared in my capture at all.
- **Route sweep:** `python3 scripts/test/family/route_sweep.py --langs
  adabasic` → `sweep: 154 rows HOLD 154 IMPROVE 0 REGRESS 0`.
- **Exemplars (report's numbers reproduced exactly):** CLI `compile` of the
  three ABA-32/33/34 DO programs → exit 0, `uplc_text length: 24821 /
  45870 / 16694 mode=residual stamp=[RESIDUAL-SC] ok` — byte-for-byte the
  report's figures.
- **Route chain order:** `adabasic_canonical_cli.ml` core_residual
  (:1495) → X-R (:1548) → MA (:1563) → XA (:1582) → ABAS-E2402 fallthrough
  — GEN-7 empty-ACCEPT stays owned upstream, pinned by
  `test_gen7_empty_accept_unchanged` on all three purposes (structural and
  CONTEXT-prefix forms, compile + eval gate), which I ran green inside the
  20/20 suite.
- **REGISTER PROPOSAL (dimension D): present and correctly numbered.**
  ABA-32/33/34 are next-free after the applied tail ABA-31 (verified
  against the register at the controller HEAD; other tails KRD-27, CBL-39,
  CLG-26, PAS-24 as the WO states); no wave-2 sibling lane drafts an ABA-3x
  number (checked CL/MC/MK/ML/MP reports); the ABA-20 row amendment follows
  the register's row-amendment idiom. DO/DON'T blocks per rule present and
  the DO programs compile (verified above). Contingent on Finding 1: ABA-32's
  cert-kind list must be corrected before the controller applies it.

## Honest limits of this review

- I did not re-run the five locked-fixture routes at the base commit (the
  fixtures are byte-identical to base by git diff, and the lane's
  before-record plus the QR-wave base record both show exit 0; HEAD exits 0
  verified by me).
- The driver-d2/d3 contended-timing flake class did not appear in my
  capture, so I had no occasion to re-prove it at base; the lane's base
  proof stands untested by me.
- My probes for Finding 1 cover real kinds 0, 7, 9, 10 plus the lane's own
  fixtures (kinds 2, 3, 6); kinds 1, 4, 5, 8 were verified against the
  authoritative table by reading (field 0 is a credential for 1/4/5; kind 8
  mirrors 7), not each executed.

Verdict: **REVISE** — merge blocked on Finding 1 (and its documentation
fold-in, Finding 2): correct the CERT_CREDENTIAL_IS cert-kind classification
against the real Conway TxCert table, with fixtures/report/ABA-32 updated
and the certifying CEK matrix re-run. Everything else in the lane is solid
and merge-worthy as-is.
