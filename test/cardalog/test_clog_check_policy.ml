(** [--unchecked]/[--checked] parity for CardaLog: the library
    [?cabol_checks] route (ledger-context / purpose / fault-guard
    classes dropped by the shared backend preamble while user
    contract logic still decides) and the [cardalog] CLI flags,
    including source-map and CIP-57 blueprint annotation and the
    independent [--lenient-lengths] FAM-2 policy. *)

open OUnit2
open Clog_support

module CP = Cabol_common.Check_policy
module IR = Cabol_backend.Cardano_ir

let policy_of args =
  match CP.extract ~value_options:[] args with
  | Ok (cli, _) -> CP.merge ~cli ~source:[]
  | Error (code, message) ->
      failwith (Printf.sprintf "policy_of %d: %s" code message)

let ledger_off = policy_of [ "--unchecked=ledger-context" ]
let purpose_off = policy_of [ "--unchecked=purpose" ]

let purpose_and_payload_off =
  policy_of [ "--unchecked=purpose,scriptinfo-payload" ]

let all_off =
  policy_of
    [ "--unchecked=ledger-context,fault-guards,purpose,payload-shape,\
       purpose-tag,scriptinfo-payload,txinfo-arity,txoutref-walk,field-kinds" ]

let checked_all = policy_of [ "--checked=all" ]

let range_all = interval (bound neginf true) (bound posinf true)
let src = read_file (example "spending_paid_to.clog")
let ben_b = Bytes.of_string ("ben" ^ String.make 25 '_')

let ctx_with ~outputs ~scriptinfo =
  ctx_of ~inputs:[] ~outputs ~range:range_all ~sigs:[] ~redeemer:(uI 0)
    ~scriptinfo ()

let paid_outputs = [ txout (addr_pkh ben_b) 40 [] None ]

let valid_ctx =
  ctx_with ~outputs:paid_outputs
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 7))

(* Minting tag (0) carrying a spending-shaped payload (out-ref,
   Just datum): only the purpose-tag gate rejects this shape. *)
let wrong_purpose_ctx =
  ctx_with ~outputs:paid_outputs
    ~scriptinfo:(uC 0 [ spent_ref; just (uI 7) ])

(* The contract's own verdict: nobody paid [ben] enough. *)
let user_reject_ctx =
  ctx_with ~outputs:[ txout (addr_pkh seller_b) 40 [] None ]
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 7))

let with_ctx_tag tag (ctx : U.data) =
  match ctx with U.Constr (_, fs) -> uC tag fs | _ -> assert false

let with_txinfo_tag tag (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (t, [ U.Constr (_, fs); r; si ]) ->
      U.Constr (t, [ uC tag fs; r; si ])
  | _ -> assert false

let compile_checked ?cabol_checks level =
  compile_text ?cabol_checks level src

let test_ledger_context_off _ =
  let default_text = compile_checked O.O1 in
  let ledger_text = compile_checked ~cabol_checks:ledger_off O.O1 in
  assert_bool "ledger-off artifact differs" (ledger_text <> default_text);
  assert_pluc_accept ~label:"valid ctx, default" default_text valid_ctx;
  assert_pluc_accept ~label:"valid ctx, ledger-context off" ledger_text
    valid_ctx;
  assert_pluc_reject ~label:"TxInfo tag 1, default" default_text
    (with_txinfo_tag 1 valid_ctx);
  assert_pluc_accept ~label:"TxInfo tag 1, ledger-context off" ledger_text
    (with_txinfo_tag 1 valid_ctx);
  assert_pluc_reject ~label:"ScriptContext tag 1, default" default_text
    (with_ctx_tag 1 valid_ctx);
  assert_pluc_accept ~label:"ScriptContext tag 1, ledger-context off"
    ledger_text (with_ctx_tag 1 valid_ctx);
  assert_pluc_reject ~label:"wrong purpose, default" default_text
    wrong_purpose_ctx;
  (* Ledger-context off alone keeps the fine purpose-tag class on. *)
  assert_pluc_reject ~label:"wrong purpose, ledger-context off" ledger_text
    wrong_purpose_ctx;
  (* User contract logic is preserved under the opt-out. *)
  assert_pluc_reject ~label:"user reject, default" default_text
    user_reject_ctx;
  assert_pluc_reject ~label:"user reject, ledger-context off" ledger_text
    user_reject_ctx

let test_purpose_class_specificity _ =
  let purpose_text = compile_checked ~cabol_checks:purpose_off O.O1 in
  (* Purpose off drops the tag gate (the payload shape here is
     spending-shaped, so the remaining checks pass), but the TxInfo
     envelope stays fully checked. *)
  assert_pluc_accept ~label:"wrong purpose, purpose off only" purpose_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"TxInfo tag 1, purpose off only" purpose_text
    (with_txinfo_tag 1 valid_ctx);
  let both_off =
    compile_checked ~cabol_checks:purpose_and_payload_off O.O1
  in
  assert_pluc_accept ~label:"valid ctx, purpose+payload off" both_off
    valid_ctx;
  assert_pluc_accept ~label:"wrong purpose, purpose+payload off" both_off
    wrong_purpose_ctx

let test_checked_overrides_unchecked _ =
  (* Merge precedence is order-independent: [--checked] beats
     [--unchecked] whichever comes first. *)
  let either_order =
    policy_of [ "--unchecked=ledger-context,fault-guards"; "--checked=all" ]
  in
  let reversed =
    policy_of [ "--checked=all"; "--unchecked=ledger-context,fault-guards" ]
  in
  assert_equal [] (CP.unchecked_names either_order);
  assert_equal [] (CP.unchecked_names reversed);
  let checked_text = compile_checked ~cabol_checks:checked_all O.O1 in
  let either_text = compile_checked ~cabol_checks:either_order O.O1 in
  let reversed_text = compile_checked ~cabol_checks:reversed O.O1 in
  let unchecked_text = compile_checked ~cabol_checks:ledger_off O.O1 in
  assert_equal checked_text either_text;
  assert_equal checked_text reversed_text;
  assert_bool "checked differs from unchecked"
    (checked_text <> unchecked_text);
  assert_pluc_reject ~label:"TxInfo tag 1, checked-all" checked_text
    (with_txinfo_tag 1 valid_ctx)

let test_all_classes_off _ =
  let checked_text = compile_checked ~cabol_checks:checked_all O.O1 in
  let off_text = compile_checked ~cabol_checks:all_off O.O1 in
  assert_bool "all-off artifact differs from checked-all"
    (off_text <> checked_text);
  assert_bool "all-off artifact is smaller at -O1"
    (String.length off_text < String.length checked_text);
  assert_pluc_accept ~label:"valid ctx, all off" off_text valid_ctx;
  assert_pluc_accept ~label:"wrong purpose, all off" off_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"user reject, all off" off_text user_reject_ctx

let test_lenient_lengths_composition _ =
  let auction = read_file (example "english_auction_cu005.clog") in
  let strict = compile_text O.O3 auction in
  let lenient =
    compile_text ~check_policy:IR.Lenient_lengths O.O3 auction
  in
  let unchecked_only =
    compile_text ~cabol_checks:ledger_off O.O3 auction
  in
  let both =
    compile_text ~check_policy:IR.Lenient_lengths
      ~cabol_checks:ledger_off O.O3 auction
  in
  assert_bool "lenient differs from strict" (lenient <> strict);
  assert_bool "unchecked differs from strict" (unchecked_only <> strict);
  assert_bool "lenient+unchecked differs from lenient-only"
    (both <> lenient);
  assert_bool "lenient+unchecked differs from unchecked-only"
    (both <> unchecked_only)

(* ------------------------------------------------------------------ *)
(* CLI: flags, warnings, source-map / blueprint annotation.           *)
(* ------------------------------------------------------------------ *)

let exe = "../../src/cardalog/cardalog_main.exe"
let source_path = example "spending_paid_to.clog"

let temp_dir () =
  let dir = Filename.temp_file "clog_cp" "" in
  Sys.remove dir;
  Sys.mkdir dir 0o700;
  dir

let run_cli dir args =
  let out = Filename.concat dir "stdout.txt" in
  let err = Filename.concat dir "stderr.txt" in
  let cmd =
    String.concat " " (List.map Filename.quote (exe :: args))
    ^ " >" ^ Filename.quote out ^ " 2>" ^ Filename.quote err
  in
  let code = Sys.command cmd in
  (code, read_file out, read_file err)

let test_cli_flags_and_annotation _ =
  let dir = temp_dir () in
  let f n = Filename.concat dir n in
  let compile name extra =
    let uplc = f (name ^ ".uplc") in
    let code, _out, err =
      run_cli dir
        ([ "compile"; "-O1"; source_path; "-o"; uplc; "--source-map" ] @ extra)
    in
    assert_equal ~msg:(name ^ ": exit") ~printer:string_of_int 0 code;
    (uplc, read_file (uplc ^ ".map"), err)
  in
  let def_uplc, def_map, _ = compile "default" [] in
  assert_bool "default map has no unchecked record"
    (not (includes def_map "\"unchecked\""));
  let off_uplc, off_map, off_err = compile "off" [ "--unchecked=ledger-context" ] in
  assert_bool "off warning names the class"
    (includes off_err "check class ledger-context is off (command line)");
  assert_bool "off map records the class"
    (includes off_map "\"unchecked\":[\"ledger-context\"]");
  assert_bool "off artifact differs from default"
    (read_file off_uplc <> read_file def_uplc);
  let checked1_uplc, checked1_map, _ =
    compile "checked1" [ "--unchecked=ledger-context"; "--checked=all" ]
  in
  let checked2_uplc, checked2_map, _ =
    compile "checked2" [ "--checked=all"; "--unchecked=ledger-context" ]
  in
  assert_equal (read_file checked1_uplc) (read_file checked2_uplc);
  assert_bool "checked map has no unchecked record"
    (not (includes checked1_map "\"unchecked\"")
     && not (includes checked2_map "\"unchecked\""));
  assert_bool "checked artifact differs from unchecked"
    (read_file checked1_uplc <> read_file off_uplc);
  (* Separate-argument and lenient-lengths forms compile too. *)
  let _sep_uplc, _sep_map, _ = compile "sep" [ "--unchecked"; "ledger-context" ] in
  let lenient_uplc = f "lenient.uplc" in
  let code, _out, err =
    run_cli dir
      [ "compile"; source_path; "--lenient-lengths";
        "--unchecked=ledger-context"; "-o"; lenient_uplc ]
  in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "lenient artifact written" (Sys.file_exists lenient_uplc);
  (* Unknown class fails closed. *)
  let code, _out, err =
    run_cli dir [ "compile"; source_path; "--unchecked=nope" ]
  in
  assert_bool "unknown class exits nonzero" (code <> 0);
  assert_bool "unknown class is named" (includes err "unknown check class");
  (* [check] accepts the same flags and reports the class. *)
  let code, _out, err =
    run_cli dir [ "check"; "--unchecked=ledger-context"; source_path ]
  in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "check reports the off class"
    (includes err "check class ledger-context is off")

let test_cli_blueprint_annotation _ =
  let dir = temp_dir () in
  let f n = Filename.concat dir n in
  let blueprint_out name extra =
    let code, out, err =
      run_cli dir
        ([ "compile"; source_path; "-o"; f (name ^ ".uplc"); "--blueprint" ]
         @ extra)
    in
    assert_equal ~msg:err ~printer:string_of_int 0 code;
    out
  in
  let default_bp = blueprint_out "bpdefault" [] in
  assert_bool "default blueprint is real CIP-57"
    (includes default_bp "\"cardalogStub\":false"
     && includes default_bp "\"compiledCode\":\"");
  assert_bool "default blueprint has no unchecked record"
    (not (includes default_bp "\"unchecked\""));
  let off_bp = blueprint_out "bpoff" [ "--unchecked=ledger-context" ] in
  assert_bool "unchecked blueprint records the class"
    (includes off_bp "\"unchecked\":[\"ledger-context\"]");
  let checked_bp =
    blueprint_out "bpchecked"
      [ "--unchecked=ledger-context"; "--checked=all" ]
  in
  assert_bool "checked blueprint has no unchecked record"
    (not (includes checked_bp "\"unchecked\""))

let suite =
  "clog_check_policy"
  >::: [ "ledger-context-off" >:: test_ledger_context_off;
         "purpose-class-specificity" >:: test_purpose_class_specificity;
         "checked-overrides" >:: test_checked_overrides_unchecked;
         "all-classes-off" >:: test_all_classes_off;
         "lenient-composition" >:: test_lenient_lengths_composition;
         "cli-flags-annotation" >:: test_cli_flags_and_annotation;
         "cli-blueprint-annotation" >:: test_cli_blueprint_annotation ]

let () = run_test_tt_main suite
