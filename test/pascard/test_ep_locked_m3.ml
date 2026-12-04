(* EP-PASCARD M3 — functions, procedures and file units.

   Characterization through the public entries ([Pascard.compile_source],
   [Pascard.compile_file] and the shipped CLI), evaluated with
   [Cabol_backend.Eval_reference.evaluate_validator_with_data] on the
   six-purpose matrix from [Ep_test_context]. Covers: procedures
   (params, inlining, M1 verdicts kept), boolean- and value-returning
   functions, routine refusals (E014 structure, E007 dominance, E008
   arg-kind), and [uses] resolution to a unit file beside the source
   (verdicts, E012 bad field type, E003 unknown unit, wrong
   constructor index rejected at run time). *)

open OUnit2

module Diag = Cabol_backend.Diagnostic
module Ctx = Ep_test_context
module U = Cabol_uplc.Uplc_ast
module Purpose = Cabol_kernel.Script_context

let cli_path =
  match Sys.getenv_opt "PASCARD_PUBLIC_CLI" with
  | Some p when Sys.file_exists p -> p
  | Some p -> failwith ("PASCARD_PUBLIC_CLI set but missing: " ^ p)
  | None ->
      failwith
        "PASCARD_PUBLIC_CLI unset — run via the dune test stanza (injected \
         test path)"

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let write_text path content =
  let oc = open_out path in
  Fun.protect
    ~finally:(fun () -> close_out_noerr oc)
    (fun () -> output_string oc content)

let write_temp_program src =
  let path = Filename.temp_file "ep_m3_prog" ".pascard" in
  write_text path src;
  path

let make_temp_dir () =
  let base = Filename.get_temp_dir_name () in
  let rec go i =
    let path = Filename.concat base (Printf.sprintf "ep_m3_%d_%d" (Unix.getpid ()) i) in
    if Sys.file_exists path then go (i + 1)
    else (Unix.mkdir path 0o700; path)
  in
  go 0

let run_cli args =
  let out_p = Filename.temp_file "ep_m3_out" ".txt" in
  let err_p = Filename.temp_file "ep_m3_err" ".txt" in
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

let error_codes_of out =
  List.map (fun (d : Diag.t) -> d.Diag.code) (errors_of out)

let compile_artifact_or_fail ~label src =
  let out = Cabol_pascard.Pascard.compile_source src in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None ->
      assert_failure
        (label ^ " did not compile: "
        ^ String.concat "; "
            (List.map Diag.to_string out.Cabol_backend.Compile.diagnostics))

let compile_file_artifact_or_fail ~label path =
  let out = Cabol_pascard.Pascard.compile_file path in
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

let assert_cli_check_compile_0 ~label src =
  let path = write_temp_program src in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with _ -> ())
    (fun () ->
      let status, _, stderr = run_cli ("check " ^ Filename.quote path) in
      assert_equal ~msg:(label ^ ": check exit 0; " ^ stderr) 0 status;
      let out_p = Filename.temp_file "ep_m3_uplc" ".uplc" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove out_p with _ -> ())
        (fun () ->
          let status, _, stderr =
            run_cli
              ("compile " ^ Filename.quote path ^ " -o "
             ^ Filename.quote out_p)
          in
          assert_equal ~msg:(label ^ ": compile exit 0; " ^ stderr) 0
            status))

let assert_refused ~label ~code src =
  let out = Cabol_pascard.Pascard.compile_source src in
  (match out.Cabol_backend.Compile.artifacts with
  | Some _ -> assert_failure (label ^ " must be refused")
  | None -> ());
  assert_equal ~msg:(label ^ ": code") [ code ] (error_codes_of out)

(* ------------------------------------------------------------------ *)
(* Programs.                                                          *)
(* ------------------------------------------------------------------ *)

(* WO M3 check: the fixture with both requires inside a procedure. *)
let proc_fixture_src =
  {|program ProcVesting;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
procedure CheckLegs;
begin
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
end;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  CheckLegs;
  accept
end.
|}

let proc_param_src limit =
  Printf.sprintf
    {|program ProcAfter;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
procedure CheckAfter(limit: PosixTime);
begin
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, limit));
end;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  CheckAfter(%d);
  accept
end.
|} limit

let func_bool_src =
  {|program FuncTimely;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
function Timely(v: PosixTime; d: PosixTime): Boolean;
begin
  Timely := StartsAtOrAfter(v, d);
end;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary)
    and Timely(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

let func_value_src cap =
  Printf.sprintf
    {|program FuncCap;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
function Cap(x: PosixTime): PosixTime;
begin
  Cap := x;
end;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  require(ClaimDatum.deadline < Cap(%d));
  accept
end.
|} cap

let custodian_hex = "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

(* Lane 88 r13 (ADDENDUM 8(1), audit): the procedure gate carries
   the Spending cast at the entry; no-cast SignedBy is refused. *)
let r2_proc_src =
  Printf.sprintf
    {|program R2ProcGate;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Custodian: PaymentKeyHash =
    PaymentKeyHash('%s');
var
  Spend: PlutusV3.SpendingScript;
procedure CheckCustodian;
begin
  require(SignedBy(ctx.TxInfo, Custodian));
end;
begin
  Spend :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  CheckCustodian;
  accept
end.
|} custodian_hex

let custodian_pkh =
  let hex_value c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> failwith "bad hex"
  in
  String.init 28 (fun i ->
      Char.chr
        ((hex_value custodian_hex.[2 * i] lsl 4)
        + hex_value custodian_hex.[(2 * i) + 1]))

(* ------------------------------------------------------------------ *)
(* File units (written beside the program).                           *)
(* ------------------------------------------------------------------ *)

let tmp_datum_unit_src =
  {|unit TmpDatum;
interface
type
  TmpVesting = record
    beneficiary: PaymentKeyHash;
    deadline: PosixTime;
  end;
implementation
end.
|}

let tmp_datum_prog_src =
  {|program TmpVestingClaim;
uses PlutusV3, TmpDatum;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: TmpDatum.TmpVesting;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as TmpDatum.TmpVesting;
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
  accept
end.
|}

let bad_field_unit_src =
  {|unit BadDatum;
interface
type
  BadVesting = record
    beneficiary: BogusType;
    deadline: PosixTime;
  end;
implementation
end.
|}

let bad_field_prog_src =
  {|program BadVestingClaim;
uses PlutusV3, BadDatum;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: BadDatum.BadVesting;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as BadDatum.BadVesting;
  accept
end.
|}

let missing_unit_prog_src =
  {|program MissingUnitClaim;
uses PlutusV3, MissingUnit;
plutus v3;
params ctx: PlutusV3.ScriptContext;
begin
  accept
end.
|}

(* ------------------------------------------------------------------ *)
(* Routine refusal sources.                                           *)
(* ------------------------------------------------------------------ *)

let with_routines routines body =
  Printf.sprintf
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
%s
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
%s
end.
|} routines body

let ok_procedure =
  {|procedure CheckLegs;
begin
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, ClaimDatum.deadline));
end;
|}

let unknown_routine_src = with_routines ok_procedure "  Nope;\n  accept\n"

let arity_mismatch_src =
  with_routines
    {|procedure CheckAfter(limit: PosixTime);
begin
  require(StartsAtOrAfter(ctx.TxInfo.Validity, limit));
end;
|} "  CheckAfter();\n  accept\n"

let kind_mismatch_src =
  Printf.sprintf
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  Custodian: PaymentKeyHash =
    PaymentKeyHash('%s');
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
procedure CheckAfter(limit: PosixTime);
begin
  require(StartsAtOrAfter(ctx.TxInfo.Validity, limit));
end;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  CheckAfter(Custodian);
  accept
end.
|} custodian_hex

(* Uncalled: the recursion ban is validated at declaration. *)
let call_in_body_src =
  with_routines
    {|procedure Inner;
begin
  require(SignedBy(ctx.TxInfo, ClaimDatum.beneficiary));
end;
procedure Outer;
begin
  Inner;
end;
|} "  accept\n"

let cast_in_body_src =
  with_routines
    {|procedure Bind;
begin
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
end;
|} "  accept\n"

let duplicate_name_src =
  with_routines (ok_procedure ^ ok_procedure) "  CheckLegs;\n  accept\n"

let bad_function_shape_src =
  with_routines
    {|function F(x: PosixTime): PosixTime;
begin
  F := x;
  F := x;
end;
|} "  accept\n"

let wrong_result_name_src =
  with_routines
    {|function F(x: PosixTime): PosixTime;
begin
  G := x;
end;
|} "  accept\n"

let shadowing_src =
  with_routines
    {|procedure SignedBy;
begin
  accept
end;
|} "  accept\n"

let call_before_casts_src =
  Printf.sprintf
    {|program T;
uses PlutusV3, VestingDatumV1;
plutus v3;
params ctx: PlutusV3.ScriptContext;
var
  SpendScript: PlutusV3.SpendingScript;
  ClaimDatum: VestingDatumV1.VestingDatum;
%s
begin
  CheckLegs;
  SpendScript :=
    ctx.ScriptInfo as PlutusV3.SpendingScript;
  ClaimDatum :=
    SpendScript.Datum as VestingDatumV1.VestingDatum;
  accept
end.
|} ok_procedure

(* ------------------------------------------------------------------ *)
(* CLI admission.                                                     *)
(* ------------------------------------------------------------------ *)

let test_m3_forms_check_compile_0 _test_ctxt =
  assert_cli_check_compile_0 ~label:"procedure fixture" proc_fixture_src;
  assert_cli_check_compile_0 ~label:"procedure params" (proc_param_src 1000);
  assert_cli_check_compile_0 ~label:"bool function" func_bool_src;
  assert_cli_check_compile_0 ~label:"value function" (func_value_src 2000);
  assert_cli_check_compile_0 ~label:"R2 procedure" r2_proc_src;
  let dir = make_temp_dir () in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "TmpDatum.pasunit") with _ -> ());
      (try Sys.remove (Filename.concat dir "prog.pascard") with _ -> ());
      (try Unix.rmdir dir with _ -> ()))
    (fun () ->
      write_text (Filename.concat dir "TmpDatum.pasunit") tmp_datum_unit_src;
      let prog = Filename.concat dir "prog.pascard" in
      write_text prog tmp_datum_prog_src;
      let status, _, stderr = run_cli ("check " ^ Filename.quote prog) in
      assert_equal ~msg:("tmpdir unit: check exit 0; " ^ stderr) 0 status;
      let out_p = Filename.temp_file "ep_m3_uplc" ".uplc" in
      Fun.protect
        ~finally:(fun () -> try Sys.remove out_p with _ -> ())
        (fun () ->
          let status, _, stderr =
            run_cli
              ("compile " ^ Filename.quote prog ^ " -o "
             ^ Filename.quote out_p)
          in
          assert_equal ~msg:("tmpdir unit: compile exit 0; " ^ stderr) 0
            status))

(* ------------------------------------------------------------------ *)
(* WO M3 check: the procedure fixture keeps the M1 verdicts.          *)
(* ------------------------------------------------------------------ *)

let test_m3_procedure_keeps_m1_verdicts _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"procedure fixture" proc_fixture_src
  in
  accept artifact "signed timely" (Ctx.spending_data ());
  reject artifact "unsigned" (Ctx.spending_data ~signatories:[] ());
  reject artifact "early"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
  let base = Ctx.spending_data () in
  reject artifact "datum Nothing"
    (Ctx.with_spending_datum Ctx.nothing base);
  reject artifact "malformed datum"
    (Ctx.with_spending_datum
       (Ctx.just (U.Constr (Z.zero, [ Ctx.bstr "short"; Ctx.int Ctx.deadline ])))
       base);
  List.iter
    (fun purpose ->
      match purpose with
      | Purpose.Spending -> ()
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

let test_m3_procedure_params _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"proc 1000" (proc_param_src 1000)
  in
  accept artifact "signed at 1000"
    (Ctx.spending_data ~validity_lower:1000 ());
  reject artifact "signed before 1000"
    (Ctx.spending_data ~validity_lower:999 ());
  reject artifact "unsigned at 1000"
    (Ctx.spending_data ~signatories:[] ~validity_lower:1000 ());
  (* The argument flows: the same program with limit 2000 rejects at
     1000. *)
  let artifact2 =
    compile_artifact_or_fail ~label:"proc 2000" (proc_param_src 2000)
  in
  reject artifact2 "limit 2000 rejects at 1000"
    (Ctx.spending_data ~validity_lower:1000 ());
  accept artifact2 "limit 2000 accepts at 2000"
    (Ctx.spending_data ~validity_lower:2000 ())

let test_m3_function_bool_leg _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"bool function" func_bool_src
  in
  accept artifact "signed timely" (Ctx.spending_data ());
  reject artifact "unsigned" (Ctx.spending_data ~signatories:[] ());
  reject artifact "early"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ())

let test_m3_function_value _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"cap 2000" (func_value_src 2000)
  in
  accept artifact "deadline under cap" (Ctx.spending_data ());
  reject artifact "early"
    (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
  let artifact2 =
    compile_artifact_or_fail ~label:"cap 500" (func_value_src 500)
  in
  (* Datum deadline 1000 is not under 500. *)
  reject artifact2 "deadline above cap" (Ctx.spending_data ())

let test_m3_r2_procedure _test_ctxt =
  let artifact =
    compile_artifact_or_fail ~label:"R2 procedure" r2_proc_src
  in
  let signed_spending =
    Ctx.Fx.to_script_context_data ~signatories:[ custodian_pkh ]
      ~validity_lower:Ctx.deadline
      (Ctx.spending_fixture ())
  in
  accept artifact "custodian signed (spending)" signed_spending;
  reject artifact "custodian absent"
    (Ctx.Fx.to_script_context_data ~signatories:[ Ctx.ben28 ]
       ~validity_lower:Ctx.deadline
       (Ctx.spending_fixture ()));
  (* Lane 88 r13 (ADDENDUM 8(1), audit): the entry cast gates
     ScriptInfo through expansion — minting rejects (the r12 row
     accepted). *)
  let signed_minting =
    match Ctx.context_of_purpose Purpose.Minting with
    | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ]) ->
        let fields =
          List.mapi
            (fun i f ->
              if i = Cabol_common.Plutus_v3.TxInfo.signatories then
                U.DataList [ Ctx.bstr custodian_pkh ]
              else f)
            fields
        in
        U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    | _ -> assert_failure "minting context is not a ScriptContext"
  in
  reject artifact "custodian signed (minting)" signed_minting

(* ------------------------------------------------------------------ *)
(* Routine refusals.                                                  *)
(* ------------------------------------------------------------------ *)

let test_m3_routine_refusals _test_ctxt =
  assert_refused ~label:"unknown routine" ~code:"PASC-EP-E014"
    unknown_routine_src;
  assert_refused ~label:"arity mismatch" ~code:"PASC-EP-E014"
    arity_mismatch_src;
  (* Arg kinds surface where the substituted arg is checked. *)
  assert_refused ~label:"arg kind mismatch" ~code:"PASC-EP-E008"
    kind_mismatch_src;
  assert_refused ~label:"call in body" ~code:"PASC-EP-E014" call_in_body_src;
  assert_refused ~label:"cast in body" ~code:"PASC-EP-E014" cast_in_body_src;
  assert_refused ~label:"duplicate name" ~code:"PASC-EP-E014"
    duplicate_name_src;
  assert_refused ~label:"bad function shape" ~code:"PASC-EP-E014"
    bad_function_shape_src;
  assert_refused ~label:"wrong result name" ~code:"PASC-EP-E014"
    wrong_result_name_src;
  assert_refused ~label:"predicate shadowed" ~code:"PASC-EP-E014"
    shadowing_src;
  assert_refused ~label:"call before casts" ~code:"PASC-EP-E007"
    call_before_casts_src

(* ------------------------------------------------------------------ *)
(* File units.                                                        *)
(* ------------------------------------------------------------------ *)

let with_tmpdir_unit ~unit_name ~unit_src ~prog_src f =
  let dir = make_temp_dir () in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir (unit_name ^ ".pasunit"))
       with _ -> ());
      (try Sys.remove (Filename.concat dir "prog.pascard") with _ -> ());
      (try Unix.rmdir dir with _ -> ()))
    (fun () ->
      write_text (Filename.concat dir (unit_name ^ ".pasunit")) unit_src;
      let prog = Filename.concat dir "prog.pascard" in
      write_text prog prog_src;
      f prog)

let with_tmpdir_prog prog_src f =
  let dir = make_temp_dir () in
  Fun.protect
    ~finally:(fun () ->
      (try Sys.remove (Filename.concat dir "prog.pascard") with _ -> ());
      (try Unix.rmdir dir with _ -> ()))
    (fun () ->
      let prog = Filename.concat dir "prog.pascard" in
      write_text prog prog_src;
      f prog)

let test_m3_tmpdir_unit_verdicts _test_ctxt =
  with_tmpdir_unit ~unit_name:"TmpDatum" ~unit_src:tmp_datum_unit_src
    ~prog_src:tmp_datum_prog_src (fun prog ->
      let artifact =
        compile_file_artifact_or_fail ~label:"tmpdir unit" prog
      in
      accept artifact "signed timely" (Ctx.spending_data ());
      reject artifact "unsigned" (Ctx.spending_data ~signatories:[] ());
      reject artifact "early"
        (Ctx.spending_data ~validity_lower:(Ctx.deadline - 1) ());
      reject artifact "minting"
        (Ctx.context_of_purpose Purpose.Minting);
      let base = Ctx.spending_data () in
      (* WO M3 check: a wrong constructor index rejects at run time. *)
      reject artifact "datum constr 1"
        (Ctx.with_spending_datum
           (Ctx.just
              (U.Constr
                 (Z.one, [ Ctx.bstr Ctx.ben28; Ctx.int Ctx.deadline ])))
           base);
      reject artifact "datum constr 0 arity 3"
        (Ctx.with_spending_datum
           (Ctx.just
              (U.Constr
                 (Z.zero,
                  [ Ctx.bstr Ctx.ben28; Ctx.int Ctx.deadline; Ctx.int 0 ])))
           base))

let test_m3_unit_field_type_refused _test_ctxt =
  with_tmpdir_unit ~unit_name:"BadDatum" ~unit_src:bad_field_unit_src
    ~prog_src:bad_field_prog_src (fun prog ->
      let out = Cabol_pascard.Pascard.compile_file prog in
      (match out.Cabol_backend.Compile.artifacts with
      | Some _ -> assert_failure "bad unit field type must be refused"
      | None -> ());
      assert_equal ~msg:"bad field code" [ "PASC-EP-E012" ]
        (error_codes_of out))

let test_m3_unknown_unit_refused _test_ctxt =
  with_tmpdir_prog missing_unit_prog_src (fun prog ->
      let out = Cabol_pascard.Pascard.compile_file prog in
      (match out.Cabol_backend.Compile.artifacts with
      | Some _ -> assert_failure "unknown unit must be refused"
      | None -> ());
      assert_equal ~msg:"unknown unit code" [ "PASC-EP-E003" ]
        (error_codes_of out))

let () =
  run_test_tt_main
    ("ep-locked-m3"
    >::: [
           "forms check+compile 0" >:: test_m3_forms_check_compile_0;
           "procedure keeps M1 verdicts" >:: test_m3_procedure_keeps_m1_verdicts;
           "procedure params" >:: test_m3_procedure_params;
           "function bool leg" >:: test_m3_function_bool_leg;
           "function value" >:: test_m3_function_value;
           "R2 procedure" >:: test_m3_r2_procedure;
           "routine refusals" >:: test_m3_routine_refusals;
           "tmpdir unit verdicts" >:: test_m3_tmpdir_unit_verdicts;
           "unit field type refused" >:: test_m3_unit_field_type_refused;
           "unknown unit refused" >:: test_m3_unknown_unit_refused;
         ])
