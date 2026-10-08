# XC lane report — cabol certifying / voting / proposing purpose boundaries (R3 wave 2)

Lane: XC · worktree `cabol-xc-res01` · branch `family/xc-res01` · branch
point `320b75b98` (the wave-2 gate-fix commit, ≥ the R2/R3-wave-1 state;
includes WO-R3-XC.md). WO: `work-orders/WO-R3-XC.md`; laws:
`work-orders/COMMON-LAWS.md`. Status at submission: **done** — all three
purposes closed as **shipped** boundaries: the carrier was verified live
on every leg it names (preamble fail-closed gates, per-purpose identity
gate, generic Data destructuring value legs, FAM-2 own-identity
rejects), zero compiler change was needed, and the value-level
accept/reject evidence the register previously lacked shipped for each
purpose (24 new CEK-level tests). Zero regressions: the quiet-window
full `--force` suite shows exactly the 17 recorded base signatures (§5 —
one reg-c07 intermittent re-demonstrated and base-proven; one contended
second run preserved as inconclusive per the scheduling law), fixture
bytes and five route exits byte/exit-identical, 0 sweep REGRESS, and the
cabol sweep's 154 rows all HOLD with 0 per-row mismatches vs
`sweep-r3w1-final.jsonl`.

## 0. Scope finding (no coverage rows owned; dispositions N/A)

WO-R3-XC.md owns no corpus rows — the wave closes cabol's CERTIFYING,
VOTING, and PROPOSING purpose *boundaries*, not an artifact set. Per
COMMON-LAWS the dispositions file is N/A for this lane; the terminal
posture lives in the REGISTER PROPOSAL (§7). The one certifying corpus
unit that exists (CU-166 cabol) is Q-R-accepted and protected — read for
ground truth (its banner pins the genTxCert indices and the repo's own
test-built cert shapes), never touched.

## 1. Verify-live: what the surface carries at the base

The wave-2 mission's three purposes were already *wired* at
`320b75b98`; the lane verified each leg live before deciding anything:

- **Purpose declarations parse** for all three
  (`script_purpose_paragraph`, src/parser/parser.mly:466-469, the
  CERTIFYING/VOTING/PROPOSING arms; default purpose Spending at :436).
- **Preamble arms with fail-closed S-02A gates** (src/cps/transform.ml,
  `generate_v3_preamble`'s `with_scriptinfo`):
  CertifyingScript = Constr 3 [Integer, TxCert] (:5494-5520) gates the
  tag, the exact arity 2, and the index's UnIData+PIData integer
  roundtrip before binding `CURRENT-CERTIFICATE` (raw TxCert Data) and
  `CURRENT-CERT-INDEX` (unwrapped integer); VotingScript = Constr 4
  [Voter] (:5531-5542) gates tag + exact arity 1 and binds
  `CURRENT-VOTER` (raw Voter Data); ProposingScript = Constr 5 [Integer,
  ProposalProcedure] (:5544-5569) gates tag + exact arity 2 + the index
  roundtrip and binds `CURRENT-PROPOSAL` (raw ProposalProcedure Data)
  and `CURRENT-PROPOSAL-INDEX` (unwrapped integer). A program of
  purpose P run against a sibling purpose's ScriptInfo fails at the tag
  gate before any policy runs.
- **Per-purpose compile gate on the identity names** (the MC lane's
  `require_scriptinfo_name_purpose`, src/cps/transform_expr.ml:270-287,
  called first thing in `transform_identifier` :289): all 22
  wrong-purpose spellings of the five cert/vote/prop names
  (CURRENT-CERTIFICATE, CURRENT-CERT-INDEX, CURRENT-VOTER,
  CURRENT-PROPOSAL, CURRENT-PROPOSAL-INDEX × the five purposes that do
  not bind each) refuse located at the referencing statement — live
  CLI-probed at the base commit, every one exit 1 with
  `<NAME> requires SCRIPT-PURPOSE. <OWNER>. (the <desc> exists only in
  <Owner> ScriptInfo); <P> ScriptInfo carries no <desc>` at `12:8`
  (raw) — and the MOVE results were never read, so the dead-code leg
  (liveness irrelevant, the spelling is the violation) held too.
- **The value legs** ride the generic Data destructuring CALL family —
  `data-constr-tag` (transform.ml:2935-2953, dispatch table :4208),
  `data-constr-field-{int,bytes,data}` (:2979-3060) — which
  `lift_operand_to_data` feeds without re-wrapping because the
  preamble-bound Data names are in its already-Data list
  (transform_expr.ml:1983-2038; the comment explicitly excludes
  CURRENT-CERT-INDEX / CURRENT-PROPOSAL-INDEX, which are raw integers).
  Credential-level comparison composes with the I-C
  `script-credential-equals`. FAM-2 holds: the I-C own-identity forms
  are compile-time rejects under the three purposes (transform.ml
  `ic_require_own_identity_purpose` :3160-3174 — their ScriptInfo
  carries no own credential), pinned since the I-C wave
  (test/test_call_cps.ml:10046-10061, incl. the CERTIFYING/VOTING/
  PROPOSING pins).
- **Live CLI route run at base (all exit 0)**: three concrete policy
  probes — a certifying policy (index + certificate tag + field-0
  credential equality), a voting policy (voter role tag + committee
  credential equality), a proposing policy (index + deposit floor +
  action tag) — each through `dune exec cabol -- parse` → `Successfully
  parsed`, `check` → `Check passed (source)`, `cps` → exit 0, `compile`
  → `Wrote <f>.uplc`. `/tmp/xc-live/{cert,vote,prop}_policy.cabol`,
  probes run at base before any lane commit.

One probe-side lesson worth recording (it shaped the tests): the
certificate's field 0 is a **Credential Constr, not a bytestring** —
`data-constr-field-bytes` applied directly to CURRENT-CERTIFICATE field
0 would fault the machine (`UnBData` on a Constr). The honest two-level
walk is `data-constr-field-data` (the Credential) then either
`script-credential-equals` against a redeemer-declared credential (the
shipped idiom) or a second `data-constr-field-bytes` on the Credential's
field 0. The register row's DON'T list carries this.

## 2. The decision: SHIP — no compiler change required

WO-R3-XC.md's mission clause is "per purpose: either SHIP the sanctioned
boundary … or RECORD the terminal posture naming the exact missing
form". For cabol, all three purposes had **no missing form**: every leg
the mission names — reads the certificate (kind, its key), the voter
(which role/committee), the proposal (action, deposit); per-purpose
gated; FAM-2; fail-closed wrong-purpose — was carried at the base by the
four pieces of §1. What the register lacked was the *evidence* and the
*carrier idiom row*, not surface. The lane therefore shipped evidence
and the register proposal, and changed zero compiler lines (additive-only
trivially satisfied; `src/parser/` and `src/cps/` untouched — the wave-1
MC gate already covered these purposes' identity names, exactly as MC
report §8.3 predicted).

Honest boundary statement (what this closure does NOT claim):

- No dedicated typed CALL probes exist for the three purposes (no
  `certifying-certificate` / `current-voter`-like CALL forms analogous
  to `reward-credential` or `value-of-mint-asset`); the generic
  `data-constr-*` family is the carrier. No corpus class needs more
  (CU-166's cabol artifact predates the purpose wiring and is accepted
  on its own surface), and the WO's recorded-posture clause warns
  against inventing surface without appetite.
- The **txInfo-side** certificate/votes/proposal-procedures views
  (fields 5/12/13, `txinfo_field_of_name` src/common/plutus_v3.ml —
  the spending contract auditing governance) are the R4 census class,
  not this purpose boundary; nothing in this lane gates or closes them.
- The value tests pin exactly the wire shapes they read (below); cert
  tags 4-7 (pool/committee arms), the GovAction payload layout beyond
  its tag, and the DRep payload beyond the always-abstain marker are
  deliberately NOT load-bearing in the fixtures (the CU-166 banner's
  law: only source-hardcoded, load-bearing indices get pinned).

## 3. Semantics table (the tested boundary, per purpose)

No compiler behavior changed; the table states the *now-evidenced*
semantics (all rows CEK-level unless noted):

| Purpose / leg | Surface | Accepts when | Rejects when (distinct legs) |
|---|---|---|---|
| CERTIFYING · index | `MOVE CURRENT-CERT-INDEX` | index = sanctioned 0 | foreign index (fixture idx 4) |
| CERTIFYING · cert kind | `CALL "data-constr-tag" USING CURRENT-CERTIFICATE` | tag 0 (registration) | tag 1 (deregistration), same index+credential |
| CERTIFYING · key | `CALL "data-constr-field-data" USING CURRENT-CERTIFICATE 0` + `script-credential-equals` (declared side rides the redeemer) | credential equals declared | foreign key credential |
| CERTIFYING · wrong-purpose runtime | whole program on Spending ScriptInfo | — | S-02A tag gate before any policy leg |
| CERTIFYING · malformed ScriptInfo | Constr 3 with 1 field / B index | — | arity gate / index-roundtrip gate (CEK + exact TError strings at CPS) |
| VOTING · role | `data-constr-tag` on CURRENT-VOTER | tag 0 (committee voter) | tag 1 (DRep voter, always-abstain payload) |
| VOTING · member | `data-constr-field-data` field 0 + `script-credential-equals` | credential equals declared member | foreign committee member |
| VOTING · wrong-purpose runtime | on Certifying fixture | — | S-02A tag gate |
| VOTING · malformed ScriptInfo | Constr 4 with 0 fields | — | arity gate (CEK + CPS string) |
| PROPOSING · index | `MOVE CURRENT-PROPOSAL-INDEX` | index = 0 | foreign index (fixture idx 4) |
| PROPOSING · deposit | `data-constr-field-int USING CURRENT-PROPOSAL 0` | deposit ≥ floor 1_000_000 | below-floor deposit 999_999 |
| PROPOSING · action | `data-constr-field-data` field 2 + `data-constr-tag` | action tag 2 (treasury withdrawals) | action tag 3, same index+deposit |
| PROPOSING · wrong-purpose runtime | on Voting fixture | — | S-02A tag gate |
| PROPOSING · malformed ScriptInfo | Constr 5 with 3 fields / B index | — | arity gate / index-roundtrip gate (CEK + CPS string) |
| all three · wrong-purpose compile | bare identity name under non-owning purpose (live + pinned) | own purpose compiles (over-gate guard) | located reject at the statement, naming the owner; 25 combinations pinned at 16:8 |

## 4. Value-level tests (WO DoD; no structural smoke)

`test/test_call_cps.ml` — 24 new `test_xc_*` tests, all through the full
pipeline (parse → CPS → backend → reference CEK, the `xr_eval` harness)
on hand-built concrete V3 fixtures (canonical 16-field TxInfo; the wire
shapes of §2):

- *certifying* (4): the sanctioned registration accepts; wrong index /
  deregistration kind / foreign key each reject on a distinct leg (each
  reject fixture differs from the accept fixture in exactly one leg).
- *voting* (3): the declared committee member accepts; DRep voter (role
  tag) and foreign member reject.
- *proposing* (4): the sanctioned proposal accepts; below-floor
  deposit / wrong action kind / foreign index reject.
- *wrong-purpose runtime* (3): each policy on a sibling purpose's
  ScriptInfo rejects at the S-02A tag gate (cert-on-spending,
  vote-on-certifying, prop-on-voting).
- *malformed ScriptInfo* (5): certifying arity-1 + bytestring index,
  voting arity-0, proposing arity-3 + bytestring index — one shape per
  gate class; the full six-purpose short/long/wrong-tag/wrong-primitive
  CEK matrix already lives in `test/test_v3_preamble.ml` (all six
  purposes, incl. these three — cited, not duplicated).
- *S-02A strings* (1): the eight gate TError strings for the three arms
  ("invalid Certifying/Voting/Proposing ScriptInfo tag/arity",
  "invalid Certifying certificate index payload", "invalid Proposing
  proposal index payload") pinned at CPS level (`vc_contains_terror` —
  the backend lowers TError to bare UPLC `error`, so CEK rejections
  read `error term`; the I-C/T-C message-surface convention, not a
  weakening: the fail-closed behavior is asserted on every path).
- *located diagnostics* (3): all 25 wrong-purpose spellings of the five
  cert/vote/prop names pinned with exact per-name owner messages at raw
  `16:8` (0-based F4 convention; prints as 16:9 in CLI output) — the
  MOVE result never read, so the dead-code leg is pinned too.
- *over-gate guard* (1): the three own-purpose policies compile through
  the full backend (`vc_expect_compiles`).

`test/test_features.ml` / `test/test_call_statement.ml` — no change
needed: the parse surface did not change (the live probes pin parse/
check/cps/compile exits), the FUNCTION catalogue has no data-constr
spellings (CALL-only, transform_expr.ml — so no FUNCTION-funnel pin
exists to add), and the I-C wrong-purpose pins for the three purposes
already live in test_call_cps.ml:10046-10061.

Test evidence (real tail, serialized `DUNE_CACHE=enabled … -j 1`):

```
$ dune exec test/test_call_cps.exe
Ran: 239 tests in: 0.51 seconds.
OK                                                  (24 new XC, 215 before)
```

## 5. Full-suite failure-set gate (WO DoD)

`DUNE_CACHE=enabled direnv exec . dune test -j 1 --force` at the lane
head (commit `8dc0e8044`, clean tree — `git status` empty), **run 1**,
quiet host: exit 1 (the recorded base failures fail the suite, as at
base). The failing-signature set extracted from the complete log is the
**17 recorded base signatures + one**:

```
a4g-fc05-residual:12 · adabasic-installed-api:{0,1,8} ·
constant provenance:{6,7} · CPS producer seams:{0,1,10,11,12,13} ·
flagship-envelope:5 · lsp_compile_helper:5 ·
pascard-pc03-installed-api:0 · test_blaster_theorem_keywords:2 ·
threshold-v2:15 · reg-c07-lexer-columns:16
```

`reg-c07-lexer-columns:16` ("FIX3: preprocessed PARSE-004 points at
typo token") is the QR-cabol/XR/MC-documented order-dependent
shared-temp-file class (`$TMPDIR/reg-c07-fix3.cabol`,
test/reg_C07_lexer_columns.ml:616-641), listed by none of the three
prior lanes' final runs. One-rerun discrimination, as the gate law
demands:

- in-tree standalone reruns: fail (`:16`, "expected: 9 but got: 0"),
  then **OK**, then **OK** — intermittent, as documented;
- **base proof**: a scratch worktree at the base commit `320b75b98`
  (no XC changes) fails the same suite standalone with a *different*
  member — `reg-c07-lexer-columns:15:FIX3: preprocessed PARSE-038
  points at OCCURS`, "expected: 34 but got: 11" — i.e. the class is
  base-inherited and nondeterministic across its own FIX3 tests; it is
  not this lane's diff (test/reg_C07_lexer_columns.ml and the
  lexer/preprocessor are untouched by the lane; the lane diff is one
  test file).

**Contended second run, preserved as inconclusive (scheduling law).**
A second full `--force` run of the identical tree during a heavy-load
window (host load average 13-50; the user's external Gradle build at
200-400% CPU and sibling wave-2 lanes' suites — verified `ps`/`lsof`,
no lane process of mine among them) added 26 signatures, **all
wall-clock route-timeout failures** in the driver suites: driver-d2 ×18
("route exceeded 1.000 seconds"), driver-d3:22 ("route exceeded 2.000
seconds"), family-portfolio:{13,25} ("Timeout after 600.0s"),
reg-m49-bounded-tool-invocations:{0,1}, reg-wob-hygiene:{0,1} — while
`reg-c07` did not reproduce in that run. Standalone driver-d2 reruns
under the same load failed with *varying counts* (18, 26, 35, 33
across four runs of byte-identical code), every failure text a
`route exceeded` timeout — contention nondeterminism, not semantics.
Preserved inconclusive per COMMON-LAWS/AGENTS.md ("preserve interrupted
or contended timing runs as inconclusive and rerun the smallest
affected gate after contention drops"); the discriminators that stand:
run 1 passed all of these suites on the same committed bytes
(driver-d2 "Ran: 50 … OK", driver-d3 "Ran: 27 … OK",
family-portfolio "Ran: 31 … OK", reg-m49/reg-wob zero errors), the base
record lists none of them, and the lane diff cannot even link into
those executables. A base-scratch driver-d2 run under the same load was
aborted rather than recorded (inconclusive either way). No timeout,
cleanup, or semantic assertion was weakened.

## 6. Fixture pin check + route sweep

`shasum -a 256 test/family/locked_fc01/family_vesting_claim.{cabol,pascard,abas,karda,clog}`
— before (first lane step) and after (final gate step): **byte-identical**:

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

Route exits — before and after, identical (at this post-QR base all
five locked fixtures are accepted — the XR report §4 finding 8
baseline):

| fixture route | before | after |
|---|---|---|
| `cabol parse …claim.cabol` | 0 | 0 |
| `pascard parse …claim.pascard` | 0 | 0 |
| `adabasic parse …claim.abas` | 0 | 0 |
| `karda check …claim.karda` | 0 | 0 |
| `cardalog check …claim.clog` | 0 (locked manifest JSON) | 0 |

Sweep (WO DoD): `python3 scripts/test/family/route_sweep.py --langs
cabol --out /tmp/xc-live/sweep-xc-final.jsonl` → exit 0, 154 cabol
rows: **HOLD 154, IMPROVE 0, REGRESS 0**; per-row `current_exit`
compared against `sweep-r3w1-final.jsonl` (154 cabol rows): **0
mismatches** — the banked flips all HOLD.

No lake/Lean commands (none needed).

## 7. REGISTER PROPOSAL

Verbatim, ready to paste into
`lode/language-family/corpus-translation-2026-09-17/sections/cabol.md`
(controller-owned file). Numbering continues after CBL-39 (verified
current tail: CBL-39, MC lane, applied); no same-stage sibling writes
this register this wave (XA/XK/XL/XP own the other languages'), but the
controller owns the final number.

---

**CBL-40 — The certifying, voting, and proposing purpose boundaries:
the identity names from the context, the values through the Data
destructuring family.** A certifying/voting/proposing contract declares
`SCRIPT-PURPOSE. CERTIFYING.` / `VOTING.` / `PROPOSING.` (CBL-04); the
preamble validates CertifyingScript = `Constr 3 [Integer, TxCert]`,
VotingScript = `Constr 4 [Voter]`, ProposingScript = `Constr 5
[Integer, ProposalProcedure]` — tag, exact arity, and (for the integer
index fields) a UnIData+PIData roundtrip, the same fail-closed S-02A
gates every purpose uses — and binds the purpose's identity names:
`CURRENT-CERTIFICATE` (the raw TxCert Data) and `CURRENT-CERT-INDEX`
(the unwrapped integer), `CURRENT-VOTER` (the raw Voter Data),
`CURRENT-PROPOSAL` (the raw ProposalProcedure Data) and
`CURRENT-PROPOSAL-INDEX` (the unwrapped integer). A program run against
a sibling purpose's ScriptInfo fails at the tag gate before any policy
leg runs. The value legs read the bound Data with the generic
destructuring family: `data-constr-tag` for the certificate kind / the
voter role / the governance-action kind, `data-constr-field-data` for
the certificate's field-0 Credential, the voter's field-0 Credential,
and the proposal's field-2 GovAction, `data-constr-field-int` for the
proposal's field-0 deposit; credential comparisons compose with
`script-credential-equals`, the declared side riding a `USAGE DATA`
redeemer field (FAM-2 — identity from context only; the I-C
own-identity forms are compile-time rejects under these three purposes
because their ScriptInfo carries no own credential). The bare identity
names are per-purpose compile-time gated per CBL-39: any of the five
spelled under a purpose that does not bind it is a located
compile-time reject naming the owning purpose, dead uses included.

DO (one-shot certifying registration guard, the value-level oracle
shape):

```cobol
       IDENTIFICATION DIVISION.
       CONTRACT-ID. XC-CERT-POLICY.
       SCRIPT-PURPOSE. CERTIFYING.
      * (DATA: WS-CERT-INDEX/WS-CERT-TAG/WS-IS-EXPECTED COMP-5;
      *  WS-CERT-CRED PIC X(200);
      *  LINKAGE 05 CERT-REDEEMER. 10 EXPECTED-CRED USAGE DATA.)
       PROCEDURE DIVISION.
           MAIN.
               MOVE CURRENT-CERT-INDEX TO WS-CERT-INDEX.
               IF WS-CERT-INDEX IS NOT EQUAL TO 0
                  REJECT BECAUSE "certificate is not at the sanctioned index"
               END-IF.
               CALL "data-constr-tag"
                    USING CURRENT-CERTIFICATE
                    RETURNING WS-CERT-TAG.
               IF WS-CERT-TAG IS NOT EQUAL TO 0
                  REJECT BECAUSE "only stake registrations are sanctioned"
               END-IF.
               CALL "data-constr-field-data"
                    USING CURRENT-CERTIFICATE 0
                    RETURNING WS-CERT-CRED.
               CALL "script-credential-equals"
                    USING EXPECTED-CRED OF CERT-REDEEMER WS-CERT-CRED
                    RETURNING WS-IS-EXPECTED.
               IF WS-IS-EXPECTED IS NOT EQUAL TO 1
                  REJECT BECAUSE "certificate key is not the declared credential"
               END-IF.
               ACCEPT.
```

DON'T: spell a sibling purpose's identity name (CBL-39's located
reject); read the certificate's key with `data-constr-field-bytes`
straight on `CURRENT-CERTIFICATE` field 0 — field 0 is a Credential
Constr and the UnBData walk faults the machine (go through
`data-constr-field-data` first, then compare at the credential level or
walk the Credential's own field 0); expect dedicated cert/vote/prop
CALL probes on the model of `reward-credential` — none exist, the
generic family is the sanctioned carrier; treat the txInfo-side
CERTIFICATES/VOTES/PROPOSAL-PROCEDURES views (fields 5/12/13) as part
of this boundary (they are the R4 census class — a spending contract
auditing governance reads them there, this row does not speak to it);
pin certificate tags 4-7, GovAction payloads, or DRep variants a policy
never reads (only load-bearing indices belong in fixtures — CU-166's
numbering law); or rely on DCE to drop a wrong-purpose spelling in dead
code (the spelling is the refusal, CBL-39).

---

## 8. Uncertainties / findings

1. **No compiler diff is the finding, not an omission.** The wave-2
   mission's per-purpose legs were already carried (MC's family-wide
   gate + the pre-existing preamble arms + the generic destructuring
   family); the lane's contribution is the first end-to-end value-level
   proof of all three boundaries and the register row. Every new test
   passed on its first authoring run except positional/message tuning
   (none needed — the exact-message pins came from the compiler's
   actual diagnostics, probe-first).
2. **Voter wire shape.** The tests pin CommitteeVoter = `Constr 0
   [Credential]` and DRepVoter = `Constr 1 [DRep]` (DRep
   always-abstain = `Constr 1 []`). The preamble itself is shape-blind
   (binds field 0), and the repo's earlier pins (test_v3_preamble)
   used an empty `Constr 0 []` committee voter; the CU-166 banner pins
   the Delegatee/DRep indices from the repo's own drivers. If the
   ledger ever numbers Voter differently, the policy legs (tag +
   field-0 Credential) move with it — the carrier does not.
3. **GovAction payload.** Only the action tag (2 = the
   treasury-withdrawals arm in the V3 enumeration) is load-bearing in
   the fixtures; the Map payload is carried but unread. Deeper action
   walks are expressible with the same `data-constr-field-*` family
   when a corpus class asks for them.
4. **The contention incident (§5) is the wave's systemic risk.** Five
   wave-2 lanes gate on one host; the driver suites enforce 1-2s
   wall-clock route timeouts. The failure-set gate must be read from a
   quiet-window run (run 1 here); controller merge gates should expect
   this pattern from sibling lanes and apply the same
   preserve-inconclusive + quiet-rerun law rather than reading
   contended runs as NEW signatures.
5. **reg-c07-lexer-columns** remains outside the base record after four
   lanes (QR, XR, MC, XC) have each caught it once and discriminated
   it. The controller may want to book the shared-temp-path fix
   (`reg-c07-fix3.cabol` under `$TMPDIR`, one fixed name reused across
   the FIX3 tests) as controller-owned cleanup — it is not a lane item.
6. **Compile-matrix hygiene** (the MC §5 lesson) observed: all live
   probes wrote under `/tmp/xc-live/`, never into `test/golden/`;
   `git status` was clean before both full-suite runs.
7. **Sweep provenance:** the sweep ran against the installed binaries
   (`_build/install/default/bin/`), built fresh at the lane head in the
   same command; per-row JSONL retained at `/tmp/xc-live/
   sweep-xc-final.jsonl` for the merge gate.

## 9. Commit list (all on `family/xc-res01`, no trailers, not pushed)

- `8dc0e8044` — value-level evidence for the certifying/voting/
  proposing purpose boundaries (test/test_call_cps.ml ×24; §4).
- (this commit) the lane report.

*Checks run for this report: §1's live route commands and 22-combo
wrong-purpose probes (at base), §4's test executable, §5's two full
`--force` suite runs with signature extraction, the reg-c07 standalone
reruns (fail/OK/OK) and the base-scratch failure proof at `320b75b98`,
§6's pin shasums (before/after), the five route exits (before/after),
and the sweep with its per-row record comparison. Every number above
was produced by a command in this lane session.*
