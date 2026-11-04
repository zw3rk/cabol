# Lane 48 review r1 — CardaLog WP1 purpose gates (`git diff 3b46a4858..f64017f90`)

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision. Read-only on the worktree; probes under `.../codex/eq/clogwp-probes/r1/` (probe.py, probe2.py, survey.sh, logs probe.log, probe2.log, survey.log, head-matrix.tsv, survey/survey.tsv). Compilers: HEAD `l48-f64017f90/cardalog.exe` md5 d0d7c000ef5d5f452229e7e17ff6a6cc; MAIN `main-3b46a4858/{cardalog,cabol,karda}.exe`. Evaluator: the fixed pluc only.

## Verdict: REVISE

One BLOCKING finding (B1): under default checks the new gate accepts a ScriptContext whose TxInfo is malformed (for example `I 0`). MAIN rejected the same input (by evaluator fault, via the shared decoder), and the CABOL and Karda gate-only programs reject it with the error term. That is a new accept of malformed input under the default profile, inside the changed code. The ScriptInfo part of the gate is correct: every ledger-buildable ScriptInfo I could construct for all six purposes accepts (36 vectors, every TxCert 0..10, Voter 0..2, GovAction 0..6, both Maybe and Credential arms) and every malformed ScriptInfo (88 vectors) is the script error term. Fix for B1 is small and local (see below); the two NONBLOCKING findings N1 (fault-guards misclassified) and N2 (in-source directive now mis-diagnosed) can land in the same revision or the backlog.

## BLOCKING

### B1 — default profile accepts a malformed TxInfo (`src/cardalog/purpose_shape_gate.ml:304-321`, `check_script_context` / `take_fields ctx_fields 3` binds `_tx_info` and never inspects it)

Ruling 18 puts "TxInfo" first in the `ledger-context` class, on by default. The old gate (removed `Fragment.with_decoded_context`, `src/backend/residual_sc_fragment.mli:34` "ScriptContext and TxInfo outer shapes have been checked") decoded TxInfo; the new one checks only `Constr 0` with 3 fields and the ScriptInfo.

Concrete input (HEAD, default checks), program `pred go() is semidet.\npurpose(minting).\ngo.`:

```
pluc gate-minting-default.uplc --arg '(con data (Constr 0 [I 0, I 0, Constr 0 [B #5050...50]]))'
  -> (program 1.1.0 (con unit ()))                       ACCEPT   (HEAD)
pluc main-gate-minting.uplc  --arg (same)
  -> Type mismatch: unConstrData() failed: empty Data     reject   (MAIN, fault)
pluc cabol-minting.uplc      --arg (same)   [MAIN cabol.exe, probe5/gate-minting.cabol]
  -> Evaluation error: Encountered error term             reject   (CABOL)
pluc karda-spend.uplc        --arg '(con data (Constr 0 [I 0, I 0, Constr 1 [TxOutRef, Just datum]]))'
  -> Evaluation error: Encountered error term             reject   (Karda)
```

Depth the family applies to an unused TxInfo (same programs, default checks): CABOL rejects `Constr 0 []`, `Constr 1 [16 fields]`, 17 fields and `inputs = I 0`, accepts 15 fields and `txid = I 0` (prefix walk with kinds); Karda rejects `Constr 0 []`, `Constr 1 [...]`, 17 fields and `I 0`. CardaLog HEAD accepts all eight variants for every purpose (probe.log "CTX" rows: `txinfo arbitrary (I 0)` ACC; the TxInfo-depth table is in the transcript of probe step 9). Same for `--unchecked=ledger-context` is lawful; the default is not.

Suggested fix: in `check_script_context`, when `ledger` is on, run `with_pair`/`expect_tag 0` on `_tx_info` and walk the 16 Conway fields with `take_fields` (kinds of the first-level fields optional, but at least tag + arity as the family does), rejecting with the same error term. Add a `txinfo-malformed` row to `test_checked` (`test/cardalog/test_purpose_shape_gate.ml:299`) and a `txinfo-malformed -> accept-or-fault` row to `test_ledger_off`.

## NONBLOCKING (inside the change; fix recommended)

### N1 — `--unchecked=fault-guards` turns ScriptInfo kind rejects into ACCEPTS (`purpose_shape_gate.ml:141` `let check_kind = ledger && fault`)

Ruling 18: a fault-guard is "an explicit check in front of a builtin that fails anyway; the reject stays and only its kind changes". The gate's kind tests (`chooseData` on the currency symbol, the certifying/proposing index, TxOutRef txid/idx, the credential hash, the deposit) stand in front of no builtin, so dropping them under `fault-guards` turns a reject into an accept. The family keeps the reject:

```
MAIN cabol.exe compile gate-minting.cabol --unchecked fault-guards;  Constr 0 [I 5]
  -> Type mismatch: unBData((I 5)) ...                      reject stays (fault)
MAIN karda.exe compile gate-k-spend.karda --unchecked=fault-guards; Constr 1 [I 5, Just d]
  -> Type mismatch: unConstrData() failed: empty Data         reject stays (fault)
HEAD cardalog.exe compile ... --unchecked=fault-guards
  minting    Constr 0 [I 5] / [Constr 0 []] / [List []] / [Map []]   -> ACCEPT (4)
  certifying index B / index Constr                                   -> ACCEPT (2)
  proposing  index B / PP deposit B                                   -> ACCEPT (2)
  spending   TxOutRef txid I / txid Constr 0 [B] / idx B              -> ACCEPT (3)
  rewarding  Credential hash I                                        -> ACCEPT (1)
```

(12 of 88 malformed rows under fault-off; probe.log "fault-off" rows.) Fix: `let check_kind = ledger` (fault-guards has nothing to drop on this route, because no builtin follows the test), and a `fault-off` matrix in the test. The author's report states this behaviour as the design ("Fault-guards off: kind tests dropped"), so it is a misreading of ruling 18 rather than a slip.

### N2 — in-source `:- unchecked(ledger_context).` on the typed purpose-gated route is now mis-diagnosed

Ruling 20 makes the source form equivalent to the command line. MAIN refused it with CLOG-E2840 (over-refusal, honest). HEAD lets the policy through, but the directive clause then reaches the typed route's purpose detection:

```
:- unchecked(ledger_context).  +  pred go() is semidet. purpose(minting). go.
  HEAD -> CLOG-E2783 ... purpose unstated: a Cardano script purpose must be a purpose atom   (wrong: it is stated)
  MAIN -> CLOG-E2840 route typed refuses unchecked check classes: ledger-context
pred go() is semidet. go.  with the directive first
  HEAD -> CLOG-E2001 predicate `unchecked` is not declared
```

Every placement (before `pred`, between, after `go.`) gives E2783. The CLI spelling works (probe.log). The directive must be stripped from the typed program the way `Locked_surface.unchecked_directives` does for the locked route (`cardalog_tooling.ml:2200`), or the typed route should keep the located E2840 refusal for the source form until it does. USAGE.md now says the typed path "applies ledger-context and fault-guards", which is true only for `--unchecked`.

## Checks requested

### 1. Gate correctness (default profile) — PASS for ScriptInfo

Verified against PlutusLedgerApi.V3 (Conway), not the author's table: ScriptInfo tags Minting 0 [CurrencySymbol B], Spending 1 [TxOutRef, Maybe Datum], Rewarding 2 [Credential], Certifying 3 [Integer, TxCert], Voting 4 [Voter], Proposing 5 [Integer, ProposalProcedure]; TxOutRef `Constr 0 [B txid, I idx]` (V3 `TxId` is a newtype over bytes, not the V1/V2 `Constr 0 [B]`; the gate rejects the V1/V2 shape, which is right for V3); Maybe Just 0/Nothing 1; Credential 0/1; TxCert 0..10 (RegStaking .. ResignColdCommittee); Voter 0..2; ProposalProcedure `Constr 0 [Lovelace, Credential, GovernanceAction]`; GovernanceAction 0..6 (ParameterChange .. InfoAction). The gate's constants match (`spec_of_purpose` :46, `expect_txcert` :248 `< 11`, `expect_voter` :256 `< 3`, `expect_gov_action` :264 `< 7`, `expect_proposal` :272). Negative Constr tags cannot reach the script (pluc: "Constr tag must be non-negative"; CBOR tags are unsigned), so `<` bounds are sound.

probe.py matrix with HEAD, default: 36 well-formed ScriptInfo ACCEPT (every TxCert 0..10 with real fields incl. both Maybe Lovelace arms and three Delegatee forms, Voter 0..2, GovAction 0..6 with real fields, Just datum of kinds I/B/List/Map/Constr, Nothing, PubKey/Script credentials, index 0..12); 88 malformed REJ with the error term (other purpose, zero fields, wrong arity, unknown tag 6/7, non-Constr ScriptInfo, ill-typed first-level fields, nested tag/arity/kind violations in TxOutRef, Maybe, Credential, TxCert, Voter, ProposalProcedure, GovAction; the old 2-field ProposalProcedure rejects). ScriptContext envelope: tag 1, 2 fields, 4 fields, `I 1` all REJ. Datum (any Data inside Just) and redeemer (`Constr 9 [List []]`) are never checked: ACC. No evaluator fault anywhere in the default matrix (G2 met). `--unchecked=ledger-context --checked=all` reproduces the default matrix byte for byte (1604/3741/2301/1946/1638/4120 bytes).

Documented envelope-only depth (not blocking by the gate's stated law, for the backlog): nested variant arities/kinds inside TxCert/Voter/GovAction are not checked, so `Constr 3 [I 0, Constr 0 []]` (RegStaking with no fields), `Constr 4 [Constr 0 []]`, `Constr 5 [I 0, Constr 0 [I 1, PK, Constr 6 [I 1]]]` (InfoAction with a field) ACCEPT under default checks (6 "LAX" rows). CABOL certifying likewise accepts `TxCert = I 0` (probe2.log), so the family does not go deeper either.

### 2. Check classes vs rulings 18-20 — PARTIAL

- `--unchecked=ledger-context`: tag-only (other-purpose and unknown-tag REJ; everything else ACC or fault, 804 bytes for all six). Matches CABOL/Karda ledger-off rows (wrong-arity ACC, zero-fields fault) and the author's table. MAIN refused this flag on the typed route with CLOG-E2840 (reproduced), so the new behaviour is what ruling 18/19 ask for. In-source form: N2.
- `--unchecked=fault-guards`: N1 (kinds are not fault-guards here).
- `--unchecked=purpose` and `--unchecked=purpose,ledger-context`: rc 1, CLOG-E2840 located at file:1:1 with the class list; `--unchecked=bogus`: "unknown check class ... (known: ...)" per ruling 19. Ruling-20 visibility: one warning per class on stderr and `unchecked` in the uplc.map/blueprint (seen in g3/empty-u.*). The purpose class staying mandatory on this route is consistent with the ruling's note that the purpose check was the user's explicit ask; the other four languages keep the tag check under ledger-off too (table rows), so a refusal is stricter than the family but not a wrong verdict.

### 3. Fixture repair — PASS

`test_governance_boundary.ml:620` and `test_gen10_context_purpose.ml:195` only feed the well-formed own-purpose ACCEPT leg (`script_info_of_purpose` -> `context_of_purpose`; the gov_boundary `~malformed:true` leg drops a field from `[I 1; I 1]` and is untouched). The old `Constr 0 [I 0; cred]` was a 2-field ProposalProcedure, malformed per Conway and per `src/pascard/gov_boundary.ml:29`; the repair appends `InfoAction = Constr 6 []`. HEAD gate: old shape REJ, repaired shape ACC (probe rows "PP arity 2 (old fixture)" / "idx 0 PP(..., InfoAction)"). Nothing weakened; `git diff -- test/` removes exactly those two lines. (`dummy_tx_cert = Constr 0 [cred]` is still a 1-field RegStaking, passing on the envelope law; backlog note.)

### 4. G3 fail-closed warning — PASS (survey numbers below)

HEAD, `g3/empty.clog` (module, export, no clauses): rc 0, UPLC `(lam ctx_0 (error))`, exactly one stderr line `cardalog compile: warning: CLG-17(b) fail-closed: validator go/1 has no entry clauses; the script rejects every transaction`; `uplc.map` and `--blueprint` parse as JSON and carry `"fail_closed": <that message>` as the last top-level field after `unchecked` when both apply (`cardalog_tooling.ml:945-985` string splice; valid in both files I checked). `g3/clause.clog` (`go(_Ctx).`): no warning, no field, UPLC identical to MAIN. UPLC byte-identical to MAIN in both cases.

Survey (`survey.sh` via heavy.sh, 37 s; 260 tracked `.clog`, default `-O`, HEAD vs MAIN; `survey/survey.tsv`): rc identical on all 260 (110 compile, 150 refuse with the same diagnostics, mostly CLOG-E3102/E2001); all 110 compiled UPLC files byte-identical to MAIN; HEAD warns on exactly 33 programs, each exactly once, MAIN on none; the 33 warned programs are exactly the 33 whose output is the 38-byte `(lam ctx (error))` stub (warned-but-not-stub 0, stub-but-not-warned 0), and the set equals the author's `changed.tsv` list. No other stderr difference. So the warning fires iff the product is the fail-closed stub, and the UPLC is unchanged.

### 5. Family holes reproduced with MAIN exes — CONFIRMED

CABOL spending (`probe5/gate-spending.cabol`: `SCRIPT-PURPOSE. SPENDING.` + `ACCEPT.`), `main-3b46a4858/cabol.exe compile gate-spending.cabol -o cabol-spending.uplc`:

```
Constr 0 [TXINFO16, I 0, Constr 1 [I 5, Constr 0 [Constr 0 [B #62*28, I 1000]]]]   -> (con unit ())  ACCEPT
Constr 0 [TXINFO16, I 0, Constr 1 [Constr 0 [I 1, I 0], Constr 1 []]]                -> error term    (txid kind checked)
Constr 0 [TXINFO16, I 0, Constr 1 [Constr 0 [B #74*32, I 0], Constr 2 []]]           -> error term
Constr 0 [TXINFO16, I 0, Constr 1 []]                                                -> error term    (not the tailList fault the author's table shows for CABOL spending zero-fields; the table's own-ok TxInfo differs from mine, so the table row may be right for its vector)
```

So CABOL spending checks TxOutRef only when it is a Constr: the field-kind test on the TxOutRef slot is missing (`I 5` ACCEPT). CABOL certifying: `Constr 3 [I 0, I 0]` (TxCert = I) ACCEPT, index-kind REJ.

Karda certifying (`probe5/gate-k-cert.karda`, `PlutusV3.certifyingValidator[PartiesDatumV1.Parties; gatePolicy]`), `main-3b46a4858/karda.exe compile gate-k-cert.karda -o karda-cert.uplc`:

```
Constr 0 [TXINFO16, I 0, Constr 3 [B #aa*28, Constr 0 [B #62*28, B #61*28]]]   -> (con unit ())  ACCEPT  (index slot holds bytes)
Constr 0 [TXINFO16, I 0, Constr 3 [I 0, Constr 0 [B #62*28, B #61*28]]]        -> ACCEPT (own-ok)
Constr 0 [TXINFO16, I 0, Constr 3 []]                                          -> error term
Constr 0 [TXINFO16, I 0, Constr 3 [I 0, Constr 0 [PK, Constr 1 []]]]           -> error term  (a real Conway RegStaking cert is REJECTED by Karda's "Parties" cert law: the declared-record law is a synthetic shape, worth its own backlog row)
```

TXINFO16 = the 16-field Conway TxInfo used in test_purpose_shape_gate.ml. Exact Data strings are in probe2.py.

### 6. Tests and protected paths — PASS

`git diff 3b46a4858..f64017f90 -- test/`: the only removed lines are the two fixture lines above; additions are the new cell file, dune stanza and `test_ox_h11_installed_client.ml` digest pins. `git diff ... -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01` is empty (0 bytes). Note the new cells cover `checked` and `ledger-off` only: no `fault-off` matrix (N1) and no malformed-TxInfo row (B1); please add both with the fix.

## Backlog (pre-existing, outside the change)

- CABOL non-mint ScriptInfo field-kind hole (spending `Constr 1 [I 5, ...]`, certifying `TxCert = I 0`) and Karda certifying/proposing index-kind hole: reproduced above with MAIN exes.
- Karda's governance "declared record" laws reject real Conway certificates (`Constr 0 [Credential, Maybe Lovelace]` REJ under `certifyingValidator[PartiesDatumV1.Parties; ...]`).
- Report accuracy: the author's "worktree exe md5 identical to frozen main" row does not match the frozen set I was given (frozen main karda.exe md5 cfadc577..., cardalog.exe dc878097...; report says 8a3429e7 / ca9efe2c). Probably a different frozen build; the controller should pin which set judge results refer to.
- Envelope-only depth inside TxCert/Voter/GovAction (6 LAX accepts) and the 1-field `dummy_tx_cert` fixture.

## Commands (all under TMPDIR=probe dir; heavy survey through heavy.sh)

- `python3 -I probe.py` (HEAD, 6 purposes x 5 policies, 632 pluc runs; `head-matrix.tsv`)
- `python3 -I probe2.py` (MAIN cabol/karda compiles + 40 pluc runs; `probe2.log`)
- `heavy.sh clogwp-review-survey survey.sh` (260 tracked .clog x {HEAD, MAIN}; `survey/survey.tsv`, `survey.log`)
- ad hoc: g3/ (entryless vs clause modules, JSON validity), insrc/ (directive placements), TxInfo-depth loop (transcript).
No background processes left running; nothing written to the worktree or main checkout.
