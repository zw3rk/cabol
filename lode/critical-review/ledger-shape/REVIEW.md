# Independent review r1 of lane 61 (257316527..89c323cd5)

Reviewer: Claude Fable (subagent), the campaign reviewer by user decision 2026-11-09. Date 2026-11-10. Verbatim. Probes: scratchpad takeover/ledgershape/review-r1/.

Reviewer: Claude Fable (subagent), lane 61 review r1, 2026-11-10

**Verdict: REVISE**

Scope reviewed: `git diff 257316527 89c323cd5` in /Users/angerman/Projects/zw3rk/cabol-ledgershape, author report, full4.json (176 records; my re-summary matches the report: 0 valid-control diffs, 0 new accepts, 14 hole closures, all 36 compile refusals `--unchecked` on route-gated routes). All probes below use the fixed pluc through `direnv exec`; scripts and outputs are under `.../scratchpad/takeover/ledgershape/review-r1/` (probe_datum.py, probe_fc06.py, probe_txinfo.py, probe_general.py).

## BLOCKING

**1. False reject: the FC01 datum walk pins datum width to 2 regardless of the program's declared/used datum (Q1).**
`src/pascard/datum_bound_core.ml:209-211` and `src/karda/surface.ml:1841-1843` compute `arity = max 2 needed` and feed it to `with_spending_datum_checked`, whose `validate_exact_list` (`src/backend/residual_sc_fragment.ml:3077-3079`) requires exactly that many fields. The PasCard route admits any single record containing `beneficiary` and `deadline` (`src/pascard/v2_teaching_core.ml:659-672`, `record_field_index` only), so a wider declared record is accepted by the compiler but its own datum is rejected on chain. The canonical route uses the declared width (`src/pascard/canonical_v2.ml:1954,2058`: `List.length record.P.fields`); the FC01 route should too.
Evidence (probe_datum.py, default and `-O 1`):
- `rec3.pascard` (record `beneficiary; deadline; memo: Integer`), datum `Constr 0 [B ben; I 1000; I 7]`, valid signer/validity: MAIN **accept**, HEAD **reject/check**. Expected: accept (the declared type admits it).
- Karda `ben_only.karda` (`signed: datum\`beneficiary in tx\`signatories; require[...] signed`), datum `Constr 0 [B ben]`: MAIN **accept**, HEAD **reject/check**; datum `Constr 0 [B; I; I 7]`: MAIN accept, HEAD reject. Karda's array route declares no datum type (`surface.ml:1778-1795`, indices follow first use), so "pinned VestingDatumV1" is a compiler assumption, not the program's. The mutant re-pin comment (`test/karda/public_compile_profile_suite.ml:1014-1017`) documents exactly this width-1 to width-2 move.
This is outside the lane contract (payload law `purpose_payload.mli:1-14`: datum contents are user data; the report itself says "Datum contents inside Just stay readers' business") and changes datum semantics on two public routes. Fix: PasCard use the declared record width; Karda keep the MAIN unchecked walk (or bounds-only `needed`) and drop the tag/arity pin. Keep the TxOutRef/Maybe payload gate, which is correct.

**2. CardaLog FC06 dispatch accepts a wrong-kind spent TxOutRef (Q3).**
`src/cardalog/fc06_dispatch_family.ml:656-664` reverts the pre-gate and calls the hole "presumed ... unsurveyed". Evaluated (probe_fc06.py, `htlc_family_claim` base): HEAD default and `-O 1` **accept** `outref=I 0`, `outref tag 1`, `outref arity 1`, `txid=I 0`, `index=B ""` (MAIN identical). Under the 2026-11-09 decision a wrong-kind spent TxOutRef must reject by default even when unread; this is an in-scope hole on a shipped public route, not an acceptable documented residual. The F1/F2/count pins (`test/cardalog/test_fc06_datum_envelope.ml:81-84,287-294`) are static decode-site counts and may be re-pinned with evidence; they do not override the user decision. FC05 on the same base rejects all five rows on HEAD (correct).

**3. AdaBasic general route still accepts unread wrong-kind payloads; the report's "general-contract fallback ... already validates" is not true.**
`src/adabasic/basic_general_cps.ml:365` passes `~check_payload:(needs.datum <> None)`, so `require_payload_shape` (`basic_ctx_decode.ml:403`) runs only when datum fields are read; `basic_ctx_decode.ml:302-309` documents the gap. The general route is the public fallback for every named purpose (`adabasic_canonical_cli.ml:1821-1830`). Evidence (probe_general.py, `VALIDATOR V / MINTING CONTEXT Ctx / IF 1 < 2 THEN ACCEPT ELSE REJECT ... END IF`): HEAD default and `-O 1` **accept** currency `I 0` and `B ""`; rewarding credential `I 0`: accept; certifying index/cert `I 0`/`B ""`: accept; spending Maybe `I 0` and `Constr 5 []`: accept. MAIN identical, so not a regression, but it is the decision's exact case (unread wrong-kind payload must reject) and was neither surveyed nor listed as a residual.

## Non-blocking notes

- Q1 other probes: AdaBasic WITH and CardaLog unused routes accept every legitimate alternative tag I tried (TxCert 0/2/4/9/10, Voter 0/1/2, GovAction 0/2/3/5, script credentials in Rewarding and ProposalProcedure return address) at default and unchecked (probe_txinfo.py). FC01 ports accept the valid vesting claim. No false rejects beyond finding 1.
- Q2: no MAIN-reject/HEAD-accept row anywhere (survey + my probes). CardaLog `~skip_txinfo_envelope:true`: MAIN did not check the TxInfo envelope on the locked unused routes either (`txinfo=I 0`, `arity+1` accept on both HEAD and MAIN for cardalog-unused-*; locked FC01 fixture rejects on both via body decode). Parity, not fail-open; a gap the family (CABOL, AdaBasic narrowing now) does close, worth a backlog row.
- Q3 residuals: valid-alternative tags and per-variant interiors are correctly outside the decision per `purpose_payload.mli:7-9`. FC05 `--unchecked=ledger-context` is a no-op on dispatch (HEAD rejects all rows under the flag); safe direction, pre-existing, documented.
- Q4: new checks are named at `-O 1` (reject/check on every mutated row in probes); AdaBasic nested envelopes reuse D2-aware unwraps (default shows evaluator faults only where a builtin follows). Survey default and o1 hole sets identical. OK.
- Q5: ox-h11 digest verified: `md5 -q src/cardalog/purpose_shape_gate.mli` = 24851ca7edfb2d4bdb5fef3ce4dc50e8 (installed copy identical). PasCard 43->52 and Karda fingerprints are consistent with the changes, but Karda's will move again after finding 1 is fixed; re-pin then with a one-line reason.
- Q6 fee: the overhead is largely duplicated walks. adabasic-unused-minting MAIN->HEAD: unConstrData 2->5, headList 0->19, error terms 8->38 for one `Constr 0 [B]` check; the payload gate re-decodes ScriptContext and ScriptInfo already decoded by the route and adds a TxInfo envelope walk. port-pascard-fc01: unConstrData 12->17, chooseData 3->12. Threading the gate into the existing decoded context (as FC06's shared envelope does) would recover most of the +12.8k/+22k lovelace. Not blocking under ruling 18.
- Fixture repairs (a4l rewarding credential, locked proposing full ProposalProcedure) are correct shape-law fixes.
