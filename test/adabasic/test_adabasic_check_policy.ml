(** [--unchecked]/[--checked] parity for AdaBasic: the library
    [?cabol_checks] route (classes dropped by the shared backend
    preamble while user contract logic still decides), the source
    [PRAGMA SUPPRESS …_CHECK] directives merged with the CLI, and the
    [adabasic] CLI flags including source-map annotation. The FAM-2
    [OPTION LENIENT] length policy stays independent.
    Mirrors [test/cardalog/test_clog_check_policy.ml]. *)

open OUnit2
open Ab_support

module CP = Cabol_common.Check_policy
module O = Cabol_common.Optimization_level
module Adabasic = Cabol_adabasic.Adabasic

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

let hex_decode s =
  Bytes.init (String.length s / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub s (2 * i) 2)))

let owner_b =
  hex_decode "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let src = read_file "../../examples/adabasic/spending_signer.abas"
let range_all = interval (bound neginf true) (bound posinf true)

let valid_ctx =
  ctx_of ~inputs:[] ~outputs:[ txout (addr_pkh owner_b) 40 [] None ]
    ~range:range_all ~sigs:[ owner_b ] ~redeemer:(uI 0)
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 7)) ()

let wrong_purpose_ctx =
  ctx_of ~inputs:[] ~outputs:[ txout (addr_pkh owner_b) 40 [] None ]
    ~range:range_all ~sigs:[ owner_b ] ~redeemer:(uI 0)
    ~scriptinfo:(uC 0 [ spent_ref; just (uI 7) ]) ()

let user_reject_ctx =
  ctx_of ~inputs:[] ~outputs:[ txout (addr_pkh owner_b) 40 [] None ]
    ~range:range_all ~sigs:[] ~redeemer:(uI 0)
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 7)) ()

let with_ctx_tag tag (ctx : U.data) =
  match ctx with U.Constr (_, fs) -> uC tag fs | _ -> assert false

let with_txinfo_tag tag (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (t, [ U.Constr (_, fs); r; si ]) ->
      U.Constr (t, [ uC tag fs; r; si ])
  | _ -> assert false

let with_txinfo_tag1 = with_txinfo_tag 1

let compile_checked ?cabol_checks level source =
  compile_text ?cabol_checks ~filename:"spending_signer.abas" level source

let test_ledger_context_off _ =
  let default_text = compile_checked O.O1 src in
  let ledger_text = compile_checked ~cabol_checks:ledger_off O.O1 src in
  assert_bool "ledger-off artifact differs" (ledger_text <> default_text);
  assert_pluc_accept ~label:"valid ctx, default" default_text valid_ctx;
  assert_pluc_accept ~label:"valid ctx, ledger-context off" ledger_text
    valid_ctx;
  assert_pluc_reject ~label:"TxInfo tag 1, default" default_text
    (with_txinfo_tag1 valid_ctx);
  assert_pluc_accept ~label:"TxInfo tag 1, ledger-context off" ledger_text
    (with_txinfo_tag1 valid_ctx);
  assert_pluc_reject ~label:"ScriptContext tag 1, default" default_text
    (with_ctx_tag 1 valid_ctx);
  assert_pluc_accept ~label:"ScriptContext tag 1, ledger-context off"
    ledger_text (with_ctx_tag 1 valid_ctx);
  assert_pluc_reject ~label:"wrong purpose, default" default_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"wrong purpose, ledger-context off" ledger_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"user reject, default" default_text
    user_reject_ctx;
  assert_pluc_reject ~label:"user reject, ledger-context off" ledger_text
    user_reject_ctx

let test_purpose_class_specificity _ =
  let purpose_text = compile_checked ~cabol_checks:purpose_off O.O1 src in
  assert_pluc_accept ~label:"wrong purpose, purpose off only" purpose_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"TxInfo tag 1, purpose off only" purpose_text
    (with_txinfo_tag1 valid_ctx);
  let both_off =
    compile_checked ~cabol_checks:purpose_and_payload_off O.O1 src
  in
  assert_pluc_accept ~label:"valid ctx, purpose+payload off" both_off
    valid_ctx;
  assert_pluc_accept ~label:"wrong purpose, purpose+payload off" both_off
    wrong_purpose_ctx

let test_checked_overrides_unchecked _ =
  let either_order =
    policy_of [ "--unchecked=ledger-context,fault-guards"; "--checked=all" ]
  in
  let reversed =
    policy_of [ "--checked=all"; "--unchecked=ledger-context,fault-guards" ]
  in
  assert_equal [] (CP.unchecked_names either_order);
  assert_equal [] (CP.unchecked_names reversed);
  let checked_text = compile_checked ~cabol_checks:checked_all O.O1 src in
  let either_text = compile_checked ~cabol_checks:either_order O.O1 src in
  let reversed_text = compile_checked ~cabol_checks:reversed O.O1 src in
  let unchecked_text = compile_checked ~cabol_checks:ledger_off O.O1 src in
  assert_equal checked_text either_text;
  assert_equal checked_text reversed_text;
  assert_bool "checked differs from unchecked"
    (checked_text <> unchecked_text);
  assert_pluc_reject ~label:"TxInfo tag 1, checked-all" checked_text
    (with_txinfo_tag1 valid_ctx)

let test_all_classes_off _ =
  let checked_text = compile_checked ~cabol_checks:checked_all O.O1 src in
  let off_text = compile_checked ~cabol_checks:all_off O.O1 src in
  assert_bool "all-off artifact differs from checked-all"
    (off_text <> checked_text);
  assert_bool "all-off artifact is smaller at -O1"
    (String.length off_text < String.length checked_text);
  assert_pluc_accept ~label:"valid ctx, all off" off_text valid_ctx;
  assert_pluc_accept ~label:"wrong purpose, all off" off_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"user reject, all off" off_text user_reject_ctx

let with_header_line ~after ~line source =
  let lines = String.split_on_char '\n' source in
  let rec go acc = function
    | [] -> String.concat "\n" (List.rev acc)
    | l :: rest when includes l after -> go ((line :: l :: acc)) rest
    | l :: rest -> go (l :: acc) rest
  in
  go [] lines

let test_source_pragma_merge _ =
  (* [PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK] alone honours the opt-out
     through the library route (no explicit [?cabol_checks]). *)
  let switched =
    with_header_line ~after:"TARGET Cardano.PlutusV3"
      ~line:"PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" src
  in
  let source_text = compile_checked O.O1 switched in
  let ledger_text = compile_checked ~cabol_checks:ledger_off O.O1 src in
  assert_equal ledger_text source_text;
  (* [--checked] beats the source directive. *)
  let cli =
    match CP.extract ~value_options:[] [ "--checked=all" ] with
    | Ok (cli, _) -> cli
    | Error _ -> assert_failure "extract"
  in
  let g =
    match Adabasic.check ~filename:"spending_signer.abas" switched with
    | Ok g -> g
    | Error ds -> assert_failure (diag_text ds)
  in
  let policy, cabol_checks =
    Adabasic.resolve_check_policy ~cli
      ~source:(Adabasic.checks_of_genv g)
  in
  assert_equal [] (CP.unchecked_names policy);
  (match cabol_checks with
   | None -> assert_failure "checked-all must forward a policy"
   | Some p -> assert_equal [] (CP.unchecked_names p));
  let checked_text =
    compile_checked
      ~cabol_checks:(match cabol_checks with
        | Some p -> p
        | None -> assert_failure "checked-all must forward a policy")
      O.O1 switched
  in
  assert_bool "source+checked differs from ledger-off"
    (checked_text <> ledger_text)

let test_lenient_lengths_composition _ =
  (* [OPTION LENIENT] is the FAM-2 length policy, independent of the
     check classes. *)
  let auction = read_file "../../examples/adabasic/english_auction_cu005.abas" in
  let lenient_src =
    with_header_line ~after:"TARGET Cardano.PlutusV3"
      ~line:"OPTION LENIENT" auction
  in
  let compile name ?cabol_checks level source =
    compile_text ?cabol_checks ~filename:name level source
  in
  let strict = compile "auction.abas" O.O3 auction in
  let lenient = compile "auction.abas" O.O3 lenient_src in
  let unchecked_only =
    compile "auction.abas" ~cabol_checks:ledger_off O.O3 auction
  in
  let both =
    compile "auction.abas" ~cabol_checks:ledger_off O.O3 lenient_src
  in
  assert_bool "lenient differs from strict" (lenient <> strict);
  assert_bool "unchecked differs from strict" (unchecked_only <> strict);
  assert_bool "lenient+unchecked differs from lenient-only"
    (both <> lenient);
  assert_bool "lenient+unchecked differs from unchecked-only"
    (both <> unchecked_only)

(* ------------------------------------------------------------------ *)
(* CLI: flags, warnings, source-map annotation.                        *)
(* ------------------------------------------------------------------ *)

let exe = "../../src/adabasic/adabasic_main.exe"
let source_path = "../../examples/adabasic/spending_signer.abas"

let temp_dir () =
  let dir = Filename.temp_file "abas_cp" "" in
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

let write_file path text =
  let oc = open_out_bin path in
  output_string oc text;
  close_out oc

let test_cli_flags_and_annotation _ =
  let dir = temp_dir () in
  let f n = Filename.concat dir n in
  let compile name source extra =
    let uplc = f (name ^ ".uplc") in
    let code, _out, err =
      run_cli dir
        ([ "compile"; "-O1"; source; "-o"; uplc; "--source-map" ] @ extra)
    in
    assert_equal ~msg:(name ^ ": " ^ err) ~printer:string_of_int 0 code;
    (uplc, read_file (uplc ^ ".map"), err)
  in
  let def_uplc, def_map, _ = compile "default" source_path [] in
  assert_bool "default map has no unchecked record"
    (not (includes def_map "\"unchecked\""));
  let off_uplc, off_map, off_err =
    compile "off" source_path [ "--unchecked=ledger-context" ]
  in
  assert_bool "off warning names the class"
    (includes off_err "check class ledger-context is off (command line)");
  assert_bool "off map records the class"
    (includes off_map "\"unchecked\":[\"ledger-context\"]");
  assert_bool "off artifact differs from default"
    (read_file off_uplc <> read_file def_uplc);
  let checked1_uplc, checked1_map, _ =
    compile "checked1" source_path
      [ "--unchecked=ledger-context"; "--checked=all" ]
  in
  let checked2_uplc, checked2_map, _ =
    compile "checked2" source_path
      [ "--checked=all"; "--unchecked=ledger-context" ]
  in
  assert_equal (read_file checked1_uplc) (read_file checked2_uplc);
  assert_bool "checked map has no unchecked record"
    (not (includes checked1_map "\"unchecked\"")
     && not (includes checked2_map "\"unchecked\""));
  assert_bool "checked artifact differs from unchecked"
    (read_file checked1_uplc <> read_file off_uplc);
  let _sep_uplc, _sep_map, _ =
    compile "sep" source_path [ "--unchecked"; "ledger-context" ]
  in
  (* Source [PRAGMA SUPPRESS] alone records/reports the class. *)
  let switched_path = f "switched.abas" in
  write_file switched_path
    (with_header_line ~after:"TARGET Cardano.PlutusV3"
       ~line:"PRAGMA SUPPRESS LEDGER_CONTEXT_CHECK" src);
  let src_uplc, src_map, src_err = compile "srcpragma" switched_path [] in
  assert_bool "source pragma artifact matches CLI opt-out"
    (read_file src_uplc = read_file off_uplc);
  assert_bool "source pragma map records the class"
    (includes src_map "\"unchecked\":[\"ledger-context\"]");
  assert_bool "source pragma warning names file:line"
    (includes src_err "check class ledger-context is off ("
     && includes src_err "switched.abas:");
  (* [--checked] beats the source directive on the CLI too. *)
  let src_checked_uplc, src_checked_map, _ =
    compile "srcpragma-checked" switched_path [ "--checked=all" ]
  in
  assert_bool "source+checked map has no unchecked record"
    (not (includes src_checked_map "\"unchecked\""));
  assert_bool "source+checked artifact differs from source-off"
    (read_file src_checked_uplc <> read_file src_uplc);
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

let suite =
  "adabasic_check_policy"
  >::: [ "ledger-context-off" >:: test_ledger_context_off;
         "purpose-class-specificity" >:: test_purpose_class_specificity;
         "checked-overrides" >:: test_checked_overrides_unchecked;
         "all-classes-off" >:: test_all_classes_off;
         "source-pragma-merge" >:: test_source_pragma_merge;
         "lenient-composition" >:: test_lenient_lengths_composition;
         "cli-flags-annotation" >:: test_cli_flags_and_annotation ]

let () = run_test_tt_main suite
