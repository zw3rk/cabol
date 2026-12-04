(* EP-PASCARD M1 — the locked fixture compiles, with real casts.

   Characterization through the public entries ([Pascard.compile_source]
   and the shipped CLI), evaluated with
   [Cabol_backend.Eval_reference.evaluate_validator_with_data] on the
   six-purpose matrix from [Ep_test_context]. *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast
module Pv3 = Cabol_common.Plutus_v3

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_PUBLIC_CLI unset — run via the dune test stanza (injected \
         test path)"

let workspace_root =
  match Sys.getenv_opt "PASCARD_WORKSPACE_ROOT" with
  | Some r when r <> "" -> r
  | _ -> Sys.getcwd ()

let repo_path rel = Filename.concat workspace_root rel
let locked_fixture_path =
  repo_path "test/family/locked_fc01/family_vesting_claim.pascard"
let claim_port_path =
  repo_path "examples/family/contracts/FC01-vesting/pascard/claim.pascard"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let run_cli args =
  let out_p = Filename.temp_file "ep_m1_out" ".txt" in
  let err_p = Filename.temp_file "ep_m1_err" ".txt" in
  let status =
    Sys.command
      (Printf.sprintf "%s %s >%s 2>%s" (Filename.quote cli_path) args
         (Filename.quote out_p) (Filename.quote err_p))
  in
  let stdout = read_text out_p and stderr = read_text err_p in
  List.iter (fun p -> try Sys.remove p with _ -> ()) [ out_p; err_p ];
  (status, stdout, stderr)

let errors_of out =
  List.filter
    (fun (d : Diag.t) -> d.Diag.severity = Diag.Error)
    out.Cabol_backend.Compile.diagnostics

let compile_artifact_or_fail ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let accept artifact label data =
  try Ctx.require_accept artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

let reject artifact label data =
  try Ctx.require_reject artifact label data
  with Ctx.Verdict_mismatch msg -> assert_failure msg

(* The locked body with the datum record declared in the program as a
   Pascal record. The retired one-line spelling
   ([type X record f:T g:U]) is refused (see test_qr_locked_route). *)
let locked_pascal_record =
  {|program LockedPascalRecord;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
type
  VestingDatum = record
    beneficiary: PaymentKeyHash;
    deadline: PosixTime;
  end;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatum;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

(* ------------------------------------------------------------------ *)
(* M1 check: the exact fixture gives [check] 0 and [compile] 0.       *)
(* ------------------------------------------------------------------ *)

let test_fixture_check_exit_0 _test_ctxt =
  assert_bool "locked fixture exists" (Sys.file_exists locked_fixture_path);
  let status, stdout, stderr =
    run_cli ("check " ^ Filename.quote locked_fixture_path)
  in
  assert_equal ~msg:("check exit 0; stderr: " ^ stderr) 0 status;
  assert_bool ("check stdout names the file: " ^ stdout)
    (let prefix = "ok: " in
     String.length stdout >= String.length prefix
     && String.sub stdout 0 (String.length prefix) = prefix)

let test_fixture_compile_exit_0 _test_ctxt =
  let out_p = Filename.temp_file "ep_m1_fixture" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove out_p with _ -> ())
    (fun () ->
      let status, _stdout, stderr =
        run_cli
          ("compile " ^ Filename.quote locked_fixture_path ^ " -o "
         ^ Filename.quote out_p)
      in
      assert_equal ~msg:("compile exit 0; stderr: " ^ stderr) 0 status;
      assert_bool "compile wrote UPLC" (Sys.file_exists out_p))

let test_fixture_compiles_via_api _test_ctxt =
  let src = read_text locked_fixture_path in
  let out = Cabol_pascard.Pascard.compile_source src in
  (match out.Cabol_backend.Compile.artifacts with
  | Some _ -> ()
  | None ->
      assert_failure
        ("fixture did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string
               out.Cabol_backend.Compile.diagnostics)));
  assert_equal ~msg:"fixture compile: no errors" [] (errors_of out);
  let diags = Cabol_pascard.Pascard.check_source src in
  let errs =
    List.filter (fun (d : Diag.t) -> d.Diag.severity = Diag.Error) diags
  in
  assert_equal ~msg:"fixture check: no errors" [] errs

(* ------------------------------------------------------------------ *)
(* M1 verdicts on the six-purpose matrix.                             *)
(* ------------------------------------------------------------------ *)

let fixture_artifact_lazy = lazy (
  compile_artifact_or_fail ~label:"locked fixture"
    (read_text locked_fixture_path))

let test_m1_accept_signed_timely _test_ctxt =
  let artifact = Lazy.force fixture_artifact_lazy in
  accept artifact "signed at deadline" (Ctx.spending_data ());
  accept artifact "signed after deadline"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline + 500) ())

let test_m1_reject_unsigned_and_early _test_ctxt =
  let artifact = Lazy.force fixture_artifact_lazy in
  reject artifact "unsigned" (Ctx.spending_data ~signatories:[] ());
  reject artifact "wrong signer"
    (Ctx.spending_data ~signatories:[ Ctx.other28 ] ());
  reject artifact "early"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ())

let test_m1_reject_datum_absent_and_malformed _test_ctxt =
  let artifact = Lazy.force fixture_artifact_lazy in
  let base = Ctx.spending_data () in
  (* Datum absent: Nothing follows the declared failure path and
     rejects. (Eval verdicts carry no messages — the backend drops
     TError text at codegen — so the Nothing-vs-malformed distinctness
     is pinned structurally on the lowered CPS in test_ep_locked_units;
     here both paths must reject.) *)
  reject artifact "datum Nothing"
    (Ctx.with_spending_datum Ctx.nothing base);
  (* Malformed datum: every shape rejects. *)
  let malformed =
    [
      ("wrong-tag", U.Constr (Z.of_int 7, [ Ctx.bstr Ctx.ben28; Ctx.int Ctx.deadline ]));
      ( "arity-1",
        U.Constr (Z.zero, [ Ctx.bstr Ctx.ben28 ]) );
      ( "arity-3",
        U.Constr
          (Z.zero, [ Ctx.bstr Ctx.ben28; Ctx.int Ctx.deadline; Ctx.int 0 ]) );
      ("non-constr", Ctx.bstr "junk");
      ("short-pkh", Ctx.vesting_datum ~beneficiary:"short" ());
      ( "non-bytes-pkh",
        U.Constr (Z.zero, [ Ctx.int 42; Ctx.int Ctx.deadline ]) );
      ( "non-int-deadline",
        U.Constr (Z.zero, [ Ctx.bstr Ctx.ben28; Ctx.bstr "late" ]) );
    ]
  in
  List.iter
    (fun (label, datum) ->
      reject artifact ("malformed datum: " ^ label)
        (Ctx.with_spending_datum (Ctx.just datum) base))
    malformed

let test_m1_reject_other_purposes_and_malformed_info _test_ctxt =
  let artifact = Lazy.force fixture_artifact_lazy in
  List.iter
    (fun purpose ->
      match purpose with
      | Ctx.Purpose.Spending -> ()
      | _ ->
          reject artifact
            ("purpose " ^ Ctx.purpose_name purpose)
            (Ctx.context_of_purpose purpose))
    Ctx.known_purposes;
  List.iter
    (fun (label, script_info) ->
      reject artifact ("malformed script info: " ^ label)
        (Ctx.with_script_info script_info))
    Ctx.malformed_script_infos

let test_m1_reject_malformed_context_shapes _test_ctxt =
  let artifact = Lazy.force fixture_artifact_lazy in
  let base = Ctx.spending_data () in
  (* ScriptContext tag/arity. *)
  (match base with
  | U.Constr (_, [ txinfo; redeemer; script_info ]) ->
      reject artifact "scriptcontext tag 1"
        (U.Constr (Z.one, [ txinfo; redeemer; script_info ]));
      reject artifact "scriptcontext arity 4"
        (U.Constr (Z.zero, [ txinfo; redeemer; script_info; Ctx.int 0 ]))
  | _ -> assert_failure "base is not a ScriptContext");
  (* TxInfo tag/arity. *)
  let ti_tag, fields =
    match Ctx.txinfo_field 0 base with
    | _ -> (
        match base with
        | U.Constr (_, [ U.Constr (t, fs); _; _ ]) -> (t, fs)
        | _ -> assert_failure "base TxInfo is not a Constr")
  in
  (match base with
  | U.Constr (tag, [ _; redeemer; script_info ]) ->
      reject artifact "txinfo tag 1"
        (U.Constr (tag, [ U.Constr (Z.one, fields); redeemer; script_info ]));
      reject artifact "txinfo arity 17"
        (U.Constr
           (tag, [ U.Constr (ti_tag, fields @ [ Ctx.int 0 ]); redeemer; script_info ]))
  | _ -> assert_failure "base is not a ScriptContext");
  (* TxOutRef: tag 0 with byte-string TxId and integer index. *)
  let good_ref = Ctx.spending_out_ref base in
  let txid, index =
    match good_ref with
    | U.Constr (_, [ t; i ]) -> (t, i)
    | _ -> assert_failure "base out-ref is not a 2-field Constr"
  in
  List.iter
    (fun (label, out_ref) ->
      reject artifact ("malformed out-ref: " ^ label)
        (Ctx.with_spending_out_ref out_ref base))
    [
      ("tag-1", U.Constr (Z.one, [ txid; index ]));
      ("arity-1", U.Constr (Z.zero, [ txid ]));
      ("non-bytes-txid", U.Constr (Z.zero, [ Ctx.int 7; index ]));
      ("non-int-index", U.Constr (Z.zero, [ txid; Ctx.bstr "x" ]));
    ];
  (* Every signatory is validated, including after a match. *)
  let bad_tail =
    U.DataList [ Ctx.bstr Ctx.ben28; U.Constr (Z.zero, []) ]
  in
  reject artifact "non-bytes signatory after match"
    (Ctx.with_signatories_data bad_tail base);
  let short_tail = U.DataList [ Ctx.bstr Ctx.ben28; Ctx.bstr "short" ] in
  reject artifact "short signatory after match"
    (Ctx.with_signatories_data short_tail base);
  (* Validity: open lower bound is t+1; infinite/malformed reject. *)
  accept artifact "open lower at deadline-1 (eff deadline)"
    (Ctx.with_lower_bound
       (Ctx.bound (Ctx.finite (Ctx.deadline - 1)) false)
       base);
  reject artifact "open lower at deadline-2 (eff deadline-1)"
    (Ctx.with_lower_bound
       (Ctx.bound (Ctx.finite (Ctx.deadline - 2)) false)
       base);
  let neg_inf =
    U.Constr (Z.of_int Pv3.Interval.Extended.neg_inf_tag, [])
  in
  reject artifact "infinite lower bound"
    (Ctx.with_lower_bound (Ctx.bound neg_inf true) base);
  reject artifact "non-constr lower bound"
    (Ctx.with_lower_bound (Ctx.bstr "junk") base)

(* ------------------------------------------------------------------ *)
(* Vault-cell equivalents (retired test_recovery_vault battery).      *)
(* ------------------------------------------------------------------ *)

(* Lane 88 r26 (FAM-1 rule 4, deleted test_recovery_vault.ml cells):
   the retired host-eval vault battery varied one TxInfo shape each;
   the same mutants through the locked artifacts give the same verdicts
   (pinned-pluc probe T/l88-pascard/r26/b2/vault_probe.py, default and
   -O1 agree):
   - "duplicate signer" accepts (v1:364);
   - a wrong validity-range constructor tag rejects on a program that
     reads validity (v1:299);
   - malformed validity/outputs are ignored by a program that never
     reads them (cancel laziness, v1:384-395) and reject on one that
     does (claim strictness). The malformed-signer-element cell is
   already pinned above ("non-bytes signatory after match"). *)
let locked_signer_only =
  {|program LockedSignerOnly;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  beneficiary: PaymentKeyHash = PaymentKeyHash('62626262626262626262626262626262626262626262626262626262');
var
  SpendScript: PlutusV3.SpendingScript;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, beneficiary));
  accept
end.
|}

let test_m1_vault_cell_equivalents _test_ctxt =
  let artifact = Lazy.force fixture_artifact_lazy in
  let base = Ctx.spending_data () in
  accept artifact "duplicate signer accepts"
    (Ctx.spending_data ~signatories:[ Ctx.ben28; Ctx.ben28 ] ());
  (match Ctx.txinfo_field Pv3.TxInfo.valid_range base with
  | U.Constr (_, fields) ->
      reject artifact "validity-range tag 1 rejects"
        (Ctx.with_validity_range (U.Constr (Z.one, fields)) base)
  | _ -> assert_failure "validity range is not a Constr");
  let signer_only =
    compile_artifact_or_fail ~label:"signer-only" locked_signer_only
  in
  accept signer_only "unread malformed validity ignored"
    (Ctx.with_validity_range (Ctx.bstr "malformed-validity") base);
  accept signer_only "unread malformed outputs ignored"
    (Ctx.with_txinfo_field Pv3.TxInfo.outputs (Ctx.bstr "malformed-outputs")
       base);
  reject artifact "read malformed validity rejects"
    (Ctx.with_validity_range (Ctx.bstr "malformed-validity") base)

(* ------------------------------------------------------------------ *)
(* Parity with the two older artifacts on well-formed contexts.       *)
(* ------------------------------------------------------------------ *)

let test_m1_parity_with_older_artifacts _test_ctxt =
  let new_artifact = Lazy.force fixture_artifact_lazy in
  let pascal_art =
    compile_artifact_or_fail ~label:"in-file Pascal record body"
      locked_pascal_record
  in
  let old_b =
    compile_artifact_or_fail ~label:"FC01 claim port"
      (read_text claim_port_path)
  in
  let well_formed =
    [
      ("signed at deadline", Ctx.spending_data ());
      ("signed after deadline", Ctx.spending_data ~validity_lower:(Ctx.deadline + 1) ());
      ("unsigned", Ctx.spending_data ~signatories:[] ());
      ("wrong signer", Ctx.spending_data ~signatories:[ Ctx.other28 ] ());
      ("early", Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
    ]
  in
  let verdict artifact data =
    match Ctx.eval_outcome artifact data with
    | `Accept -> "accept"
    | `Non_unit -> "NON-UNIT"
    | `Reject _ -> "reject"
    | `Unsupported _ -> "UNSUPPORTED"
  in
  List.iter
    (fun (label, data) ->
      let expected = verdict pascal_art data in
      let got_b = verdict old_b data in
      let got_new = verdict new_artifact data in
      assert_equal ~msg:("A==B verdict: " ^ label) expected got_b;
      assert_equal ~msg:("new==A verdict: " ^ label) expected got_new)
    well_formed

(* ------------------------------------------------------------------ *)
(* Documented strictness diffs vs the older artifacts.                *)
(* ------------------------------------------------------------------ *)

let test_m1_documented_malformed_diffs _test_ctxt =
  let new_artifact = Lazy.force fixture_artifact_lazy in
  let base = Ctx.spending_data () in
  let verdict artifact data =
    match Ctx.eval_outcome artifact data with
    | `Accept -> "accept"
    | `Non_unit -> "NON-UNIT"
    | `Reject _ -> "reject"
    | `Unsupported _ -> "UNSUPPORTED"
  in
  let verdict_full artifact data =
    match Ctx.eval_outcome artifact data with
    | `Accept -> "accept"
    | `Non_unit -> "NON-UNIT"
    | `Reject msg -> "reject: " ^ msg
    | `Unsupported msg -> "UNSUPPORTED: " ^ msg
  in
  (* Each row is a context the retired one-line route accepted; the
     checked casts reject all of them (see the report). *)
  let diffs =
    [
      ( "non-bytes signatory after match",
        Ctx.with_signatories_data
          (U.DataList [ Ctx.bstr Ctx.ben28; U.Constr (Z.zero, []) ])
          base );
      ( "short signatory after match",
        Ctx.with_signatories_data
          (U.DataList [ Ctx.bstr Ctx.ben28; Ctx.bstr "short" ])
          base );
      (* Short datum pkh, signed with the short key: the legacy walk
         compares raw bytes and accepts; the new compiler requires a
         28-byte hash. *)
      ("short datum pkh, signed",
       Ctx.spending_data ~signatories:[ "short" ] ()
       |> Ctx.with_spending_datum
            (Ctx.just (Ctx.vesting_datum ~beneficiary:"short" ())));
      ( "extra datum field",
        Ctx.with_spending_datum
          (Ctx.just
             (U.Constr
                (Z.zero, [ Ctx.bstr Ctx.ben28; Ctx.int Ctx.deadline; Ctx.int 0 ])))
          base );
    ]
  in
  List.iter
    (fun (label, data) ->
      assert_equal
        ~msg:
          ("new rejects (strict): " ^ label ^ " got "
         ^ verdict_full new_artifact data)
        "reject"
        (verdict new_artifact data))
    diffs;
  (* TxOutRef contents: old ignores them, new checks them. The old
     verdict depends on how much the legacy walk projects; assert only
     that the new artifact rejects and record the old verdict in the
     report. *)
  let bad_ref =
    U.Constr (Z.one, [ Ctx.bstr "tx"; Ctx.int 0 ])
  in
  reject new_artifact "new rejects bad out-ref tag"
    (Ctx.with_spending_out_ref bad_ref base)

(* The Pascal-record spelling gives the fixture's verdicts on the
   fixture contexts: accept signed and timely; reject unsigned, early,
   datum Nothing and a wrong datum constructor. *)
let test_m1_pascal_record_matches_fixture _test_ctxt =
  let fixture = Lazy.force fixture_artifact_lazy in
  let pascal =
    compile_artifact_or_fail ~label:"in-file Pascal record body"
      locked_pascal_record
  in
  let base = Ctx.spending_data () in
  let wrong_ctor =
    U.Constr (Z.of_int 7, [ Ctx.bstr Ctx.ben28; Ctx.int Ctx.deadline ])
  in
  let accepts =
    [
      ("signed at deadline", Ctx.spending_data ());
      ( "signed after deadline",
        Ctx.spending_data ~validity_lower:(Ctx.deadline + 500) () );
    ]
  and rejects =
    [
      ("unsigned", Ctx.spending_data ~signatories:[] ());
      ("early", Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
      ("datum Nothing", Ctx.with_spending_datum Ctx.nothing base);
      ( "wrong datum constructor",
        Ctx.with_spending_datum (Ctx.just wrong_ctor) base );
    ]
  in
  List.iter
    (fun (label, data) ->
      accept fixture ("fixture: " ^ label) data;
      accept pascal ("pascal record: " ^ label) data)
    accepts;
  List.iter
    (fun (label, data) ->
      reject fixture ("fixture: " ^ label) data;
      reject pascal ("pascal record: " ^ label) data)
    rejects

(* Closure is a Bool: Constr 0 [] open, Constr 1 [] closed. Any other
   tag is the script error term. Tags 2 and 7 to 126 stay out of this
   suite: the pinned pluc misclassifies them in chooseData. *)
let test_m1_closure_tag_is_bool _test_ctxt =
  let fixture = Lazy.force fixture_artifact_lazy in
  let other =
    compile_artifact_or_fail ~label:"in-file Pascal record body"
      locked_pascal_record
  in
  let lower ~time ~tag =
    let closure = U.Constr (Z.of_int tag, []) in
    U.Constr
      ( Z.of_int Pv3.Interval.Bound.constr_tag,
        [ Ctx.finite time; closure ] )
  in
  let ctx ~time ~tag =
    Ctx.with_lower_bound (lower ~time ~tag) (Ctx.spending_data ())
  in
  let error_term artifact label data =
    match Ctx.eval_outcome artifact data with
    | `Reject "error term" -> ()
    | `Reject message ->
        assert_failure (label ^ " rejected without the error term: " ^ message)
    | `Accept -> assert_failure (label ^ " accepted")
    | `Non_unit -> assert_failure (label ^ " returned non-unit success")
    | `Unsupported message ->
        assert_failure (label ^ " unsupported: " ^ message)
  in
  let check name artifact =
    accept artifact (name ^ ": closed 1000") (ctx ~time:1000 ~tag:1);
    accept artifact (name ^ ": open 999") (ctx ~time:999 ~tag:0);
    error_term artifact (name ^ ": closed 999") (ctx ~time:999 ~tag:1);
    error_term artifact (name ^ ": tag 3") (ctx ~time:1000 ~tag:3);
    error_term artifact (name ^ ": tag 200") (ctx ~time:1000 ~tag:200)
  in
  check "fixture" fixture;
  check "pascal record" other

let () =
  run_test_tt_main
    ("ep-locked-m1"
    >::: [
           "fixture check exit 0" >:: test_fixture_check_exit_0;
           "fixture compile exit 0" >:: test_fixture_compile_exit_0;
           "fixture compiles via API" >:: test_fixture_compiles_via_api;
           "accept signed timely" >:: test_m1_accept_signed_timely;
           "reject unsigned and early" >:: test_m1_reject_unsigned_and_early;
           "reject datum absent and malformed"
           >:: test_m1_reject_datum_absent_and_malformed;
           "reject other purposes and malformed info"
           >:: test_m1_reject_other_purposes_and_malformed_info;
           "reject malformed context shapes"
           >:: test_m1_reject_malformed_context_shapes;
           "pascal record matches fixture verdicts"
           >:: test_m1_pascal_record_matches_fixture;
           "parity with older artifacts"
           >:: test_m1_parity_with_older_artifacts;
           "documented malformed diffs"
           >:: test_m1_documented_malformed_diffs;
           "vault-cell equivalents"
           >:: test_m1_vault_cell_equivalents;
           "closure tag is a bool"
           >:: test_m1_closure_tag_is_bool;
         ])
