verdict: ACCEPT

# Round-2 focused re-review — lane R3-XA (adabasic governance), fix round

reviewer: GLM-5.3 (residual-closure r3 XA round-2 focused re-review, fresh context)
Worktree `/Users/angerman/Projects/zw3rk/cabol-xa-res01`, branch `family/xa-res01`.
Round 1 (`REVIEW.md`, commit b37cd881e) verdicted REVISE on F1 (HIGH:
CERT_CREDENTIAL_IS cert-kind table inverted vs the authoritative Conway
TxCert encoding), F2 (MEDIUM: report/ABA-32 stated the false table with
invented constructor names), F3 (LOW: unreachable ABAS-E2280 branch called
live defense in depth). Reviewed commit: the single fix commit `b37adb707`
on top of the round-1 state. I am not the author and not the round-1
reviewer; every load-bearing claim below was verified with my own runs.

## Verdict summary

F1 is genuinely and exactly fixed, F2 and F3 with it. The tag gate is now
the exact authoritative membership chain; the fixtures are real Conway
shapes; the pool kinds refuse via the policy's named Error term; the
report is corrected in place with markers and a fix-round section, round-1
text kept as history; the corrected ABA-32 states the real table. All
gates re-ran green under my own capture (full serialized `--force`
failure-set gate: exactly the 17 base signatures, 0 NEW; suite 20 OK;
sweep 154 HOLD; pins byte-identical; five route exits 0). One LOW
non-blocking finding: the fix-round report's certifying exemplar figure is
off by 2 bytes (35,676 claimed; 35,674 actual, deterministic) — recorded
below with a controller apply-time correction; it changes no semantics, no
gate and no register law. ACCEPT.

## 1. The fix commit and its scope

`git show --stat b37adb707`: exactly six files —
`src/adabasic/{basic_check_intrinsic.ml (comment), basic_core.ml (doc
comment), basic_governance_residual.ml (the gate), syntax_parser.ml (the
F3 fold)}`, `test/adabasic/test_xa_governance.ml`, and
`lode/language-family/residual-closure-2026-10-05/lanes/XA-REPORT.md`.
Confined to src/adabasic, test/adabasic and the report; no ACL violation,
no fixture-file touch, no register-file edit (controller-owned).

## 2. The authoritative table, re-derived independently

I fetched `plutus-ledger-api/src/PlutusLedgerApi/V3/Data/Contexts.hs`
(master) myself. The TxCert declaration order (= ToData tags):

0 RegStaking [Credential, Maybe Lovelace], 1 UnRegStaking [Credential,
Maybe Lovelace], 2 DelegStaking [Credential, Delegatee], 3 RegDeleg
[Credential, Delegatee, Lovelace], 4 RegDRep [DRepCredential, Lovelace],
5 UpdateDRep [DRepCredential], 6 UnRegDRep [DRepCredential, Lovelace],
7 PoolRegister [PubKeyHash, PubKeyHash], 8 PoolRetire [PubKeyHash,
Integer], 9 AuthHotCommittee [Cold, Hot], 10 ResignColdCommittee [Cold].

Credential-carrying (field 0 a Credential in each): {0,1,2,3,4,5,6,9,10};
pool: {7,8}. This matches the round-1 dossier's three-version consensus
(1.30.0.0 / 1.40.0.0 / master, identical) — four independent citations,
three Plutus versions. (Master carries `Lovelace` where 1.30/1.40 had
`Maybe Lovelace` on RegDeleg/RegDRep/UnRegDRep; tag ORDER is identical
either way, so the classification is version-stable, and the leg only ever
reads field 0.)

The fixed gate (`basic_governance_residual.ml:432-450`, the chain at
:437-447): `tag < 0 → reject` (the X-R F4 fail-closed on negatives), then
`≤ 6 → credential_body` (field-0 credential decode + bytewise equality),
`≤ 8 → pool_body` (the named error "pool registration ... carries no
stake credential"), `≤ 10 → credential_body`, else reject. That is the
exact membership chain for {0-6, 9, 10} credential / {7, 8} pool /
unknown fail-closed. `basic_core.ml`'s `Cert_credential_is` doc comment
and the module header state the same real table; the `.mli` carries no
tag table (installed-API digest posture unchanged — and indeed
`adabasic-installed-api` fails only its three inherited base rows).

## 3. My own runtime verification (not the lane's assertions)

Lane suite, my run (`dune exec -j 1 test/adabasic/test_xa_governance.exe`):

```
....................
Ran: 20 tests in: 0.23 seconds.
OK
```

Independent probe driver (my own file, scratch dir, deleted after): raw
Conway fixtures built from the fetched table (no reuse of the lane's
builders), raw ScriptContext `Constr 0 [opaque TxInfo; redeemer;
CertifyingScript Constr 3 [index; cert]]` (the decode never projects
TxInfo — verified at `decode_script_context`), compiled through the real
CLI compiler, evaluated on the reference CEK. 21 probes, all pass. The
three round-1 failure modes first:

```
RegStaking 0 Nothing, matching (R1 FAIL)   expect ACCEPT     got ACCEPT
PoolRegister 7 (R1 machine-fault)          expect error term got REJECT(error term)
ResignColdCommittee 10 (R1 unknown)        expect ACCEPT     got ACCEPT
```

Full sweep: RegStaking 0 with `Just 2_000_000` deposit ACCEPT; UnRegStaking
1, DelegStaking 2, RegDeleg 3, RegDRep 4, UpdateDRep 5, UnRegDRep 6,
AuthHotCommittee 9 (cold at field 0) all ACCEPT with matching credential;
script-credential (Constr 1) ACCEPT; PoolRetire 8 → `REJECT(error term)`;
unknown tags 11 and 99 → reject; negative tag -1 → reject; wrong cert
bytes → reject; malformed credential inside a credential-carrying kind
(`B` at field 0) → `REJECT(unConstrData: expected Constr Data)` — which is
what a REAL machine fault looks like, proving the pool rows'
exact-`"error term"` matches (the reference CEK surfaces the policy Error
term as the bare `Failure "error term"`, `eval_reference.ml:929,944`)
genuinely discriminate the named refusal from the round-1 fault class.
`PROBE RESULT: ALL 21 PASS`.

The lane's own corrected matrix asserts the same discriminations
(`assert_reject_policy_error` with exact "error term" match) on real-Conway
fixtures (Maybe-Lovelace=Nothing shapes; tags 0/1/4/7/8/10; unknown tag
probe moved to 11) — consistent with my independent run.

## 4. F3 — the deleted ABAS-E2280 branch

The fold is sound by reading: `validator_purpose_word` returns `Some` only
for the six purpose words, all six of which `purpose_context_purpose`
mapped to `Some purpose`, so the E2280 `None` arm was unreachable on every
input; the two steps are now one function returning the purpose directly
(`syntax_parser.ml:1303-1322`). No test asserted the deleted branch — my
grep over `test/` finds only historical notes ("pins moved to
parse-positives", "superseded"), and the sibling suites are green in my
runs: `test_ma_minting` OK, `test_xr_rewarding` OK, `test_qr_route_landing`
OK, `test_gen7_purposes` OK, `test_gen10_context_purpose` OK,
`test_adabasic` `OK: Cases: 270 Skip: 3` — i.e. the round-1 parse-positive
E2280 pins and the dangling-shape ABAS-E2101 refusal all still hold. The
stale-mention cleanups (`basic_check_intrinsic.ml` comment, parser header)
are in place; remaining E2280 mentions in other lanes' reports are their
own historical records, correctly out of this lane's scope.

## 5. Failure-set gate (my own serialized full capture)

`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` (background,
~40 min, log /tmp/r2-xa-fulltest.log, exit 1 as expected with base
failures). My extraction of the failing-signature set:

```
# FAILED summary blocks: 10
# distinct failing signatures: 18
CPS producer seams:{0,1,10,11,12,13}
a4g-fc05-residual:12
adabasic-installed-api:{0,1,8}
constant provenance:{6,7}
flagship-envelope:5
lsp_compile_helper:5
pascard-pc03-installed-api:0
reg-c07-lexer-columns:15
test_blaster_theorem_keywords:2
threshold-v2:15
```

= exactly the 17 signatures of
`lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`
plus `reg-c07-lexer-columns:15`, the recorded collision-sensitive flake.
Rerun discrimination on the same binary, five runs: `FAILED: Cases: 17
Tried: 17 Errors: 0 Failures: 1`, `OK`, `OK`, `FAILED … Failures: 1`,
`FAILED … Failures: 1` — same identity flipping under identical reruns;
discriminated per the law. No driver-d2/d3 failure anywhere in the
capture (grep clean). 0 NEW deterministic signatures.

Route sweep: `python3 scripts/test/family/route_sweep.py --langs adabasic`
→ `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`.

Fixture pins (my run, byte-identical to the recorded five) and the locked
dir diff vs branch point empty:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  …cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  …pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  …abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  …karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  …clog
git diff 320b75b98..HEAD -- test/family/locked_fc01/  →  empty
```

Five locked-fixture routes, my direct runs on the installed bins:
`cabol parse exit: 0`, `pascard parse exit: 0`, `adabasic parse exit: 0`,
`karda check exit: 0`, `cardalog check exit: 0`.

## 6. Report honesty and the corrected ABA-32

Corrections are in-place `*[Corrected in the R3 fix round: …]*` markers
(design-decision row, semantics-table row, summary items, disclosure 3,
exemplar figures) plus a dedicated `## R3 FIX ROUND` section; the round-1
text is kept as history everywhere. The corrected ABA-32 cert-kind list
(`XA-REPORT.md:562-572`) states the real table — tags 0-6 and 9-10
credential-carrying with the real constructor names (RegStaking …
ResignColdCommittee), pool 7/8 the well-formed "no", unknown/negative
fail-closed — and explicitly instructs "the controller must apply only
this corrected text", with the round-1 invented names marked as history.
That is the text I verified against the fetched source; it is correct.

## 7. Findings (this round)

1. **LOW (non-blocking; controller corrects at apply time) — the
   certifying exemplar measure is off by 2 bytes.** The fix-round section
   and the ABA-32 DO annotation say 35,676; the report's own DO block
   (extracted mechanically, byte-identical, filename-insensitivity
   checked) compiles to `uplc_text length: 35674 mode=residual
   stamp=[RESIDUAL-SC]`, exit 0, deterministic across repeats and across
   the pre-gate and post-gate fresh binaries. Voting 45,870 and proposing
   16,694 reproduce exactly, which validates the methodology; I also
   reproduced the round-1 figure 24,821 exactly by temporarily restoring
   the round-1 `basic_governance_residual.ml` (worktree restored to HEAD
   and rebuilt afterwards; tree clean). Required action when applying the
   report/register: change 35,676 → 35,674 in both spots. No semantic,
   gate or law impact.
2. **LOW (observation, folded into 1) — the size-jump explanation
   under-describes the mechanism.** The +10,853-byte delta vs round 1 is
   dominated not by the added comparison level but by the credential
   decode/equality body being emitted at BOTH membership arms (≤6 and
   ≤10) — the builder duplicates the shared chain rather than computing
   membership first. Correctness is unaffected (verified); a future size
   optimization could hoist the membership test. Recorded so the
   controller's cost expectations are accurate.

Neither finding touches the round-1 merge blocker or any campaign law;
by the campaign's own severity precedent (round-1's LOW F3 was recorded,
not blocking) these do not block.

## Honest limits of this review

- My independent probe covered all eleven real kinds (0-10) with
  matching credentials, the Maybe-Lovelace Nothing and Just variants on
  RegStaking, both pool kinds, unknown 11/99, negative, wrong-bytes,
  script-credential, and malformed-credential shapes; I did not probe
  field-1 wrongness (e.g. a non-Maybe second field on tag 0) — the leg
  never reads field 1, and the arity of the TxCert itself is not checked
  by design (the certificate is ledger-produced data).
- The reg-c07 flake and the driver-d2/d3 class: the flake reproduced and
  was discriminated; no d2/d3 failure appeared in my capture, so I had no
  occasion to re-prove that class at base (same as round 1).
- Host load during my full gate was nontrivial (unrelated user soak
  processes); per the scheduling law I did not signal them, ran the gate
  serialized `-j 1`, and no timing-sensitive signature appeared outside
  the recorded flake.

## Conclusion

The round-1 HIGH finding is closed with the exact authoritative
classification, real-Conway fixtures, and a failure-discriminating test
method; F2 and F3 are closed as claimed; every gate re-verified green
under my own captures; the report is honestly corrected with history
kept. Verdict: **ACCEPT** — merge-ready; the controller applies the
corrected ABA-32/33/34 text (fixing the two 35,676 → 35,674 spots when
applying) and merges the lane.
