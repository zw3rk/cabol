(** [--unchecked]/[--checked] parity for Karda: the library
    [?cabol_checks] route (ledger-context / purpose / fault-guard
    classes dropped by the shared backend preamble while user
    contract logic still decides) and the [karda] CLI flags,
    including source-map and CIP-57 blueprint (public profile)
    annotation and the independent [--lenient-lengths] FAM-2 policy. *)

open OUnit2
open Karda_test_support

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

let signer_path, signer_src = example "shared_signer.karda"
let cu005_path, cu005_src = example "english_auction_cu005.karda"
let custodian = Bytes.make 28 '\x99'

let ctx_with ~sigs ~scriptinfo =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs ~redeemer:(uI 0)
    ~scriptinfo ()

let valid_ctx =
  ctx_with ~sigs:[ custodian ]
    ~scriptinfo:(scriptinfo_spending spent_ref (uI 7))

(* Minting tag (0) carrying a spending-shaped payload (out-ref,
   Just datum): only the purpose-tag gate rejects this shape. *)
let wrong_purpose_ctx =
  ctx_with ~sigs:[ custodian ]
    ~scriptinfo:(uC 0 [ spent_ref; just (uI 7) ])

(* The contract's own verdict: the custodian did not sign. *)
let user_reject_ctx =
  ctx_with ~sigs:[] ~scriptinfo:(scriptinfo_spending spent_ref (uI 7))

let with_ctx_tag tag (ctx : U.data) =
  match ctx with U.Constr (_, fs) -> uC tag fs | _ -> assert false

let with_txinfo_tag tag (ctx : U.data) : U.data =
  match ctx with
  | U.Constr (t, [ U.Constr (_, fs); r; si ]) ->
      U.Constr (t, [ uC tag fs; r; si ])
  | _ -> assert false

let compile_signer ?cabol_checks level =
  compile_text ?cabol_checks ~path:signer_path level signer_src

let test_ledger_context_off _ =
  let default_text = compile_signer O.O1 in
  let ledger_text = compile_signer ~cabol_checks:ledger_off O.O1 in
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
  let purpose_text = compile_signer ~cabol_checks:purpose_off O.O1 in
  (* Purpose off drops the tag gate (the payload shape here is
     spending-shaped, so the remaining checks pass), but the TxInfo
     envelope stays fully checked. *)
  assert_pluc_accept ~label:"wrong purpose, purpose off only" purpose_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"TxInfo tag 1, purpose off only" purpose_text
    (with_txinfo_tag 1 valid_ctx);
  let both_off =
    compile_signer ~cabol_checks:purpose_and_payload_off O.O1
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
  let checked_text = compile_signer ~cabol_checks:checked_all O.O1 in
  let either_text = compile_signer ~cabol_checks:either_order O.O1 in
  let reversed_text = compile_signer ~cabol_checks:reversed O.O1 in
  let unchecked_text = compile_signer ~cabol_checks:ledger_off O.O1 in
  assert_equal checked_text either_text;
  assert_equal checked_text reversed_text;
  assert_bool "checked differs from unchecked"
    (checked_text <> unchecked_text);
  assert_pluc_reject ~label:"TxInfo tag 1, checked-all" checked_text
    (with_txinfo_tag 1 valid_ctx)

let test_all_classes_off _ =
  let checked_text = compile_signer ~cabol_checks:checked_all O.O1 in
  let off_text = compile_signer ~cabol_checks:all_off O.O1 in
  assert_bool "all-off artifact differs from checked-all"
    (off_text <> checked_text);
  assert_bool "all-off artifact is smaller at -O1"
    (String.length off_text < String.length checked_text);
  assert_pluc_accept ~label:"valid ctx, all off" off_text valid_ctx;
  assert_pluc_accept ~label:"wrong purpose, all off" off_text
    wrong_purpose_ctx;
  assert_pluc_reject ~label:"user reject, all off" off_text user_reject_ctx

let test_lenient_lengths_composition _ =
  let path = cu005_path in
  let strict = compile_text ~path O.O3 cu005_src in
  let lenient =
    compile_text ~check_policy:IR.Lenient_lengths ~path O.O3 cu005_src
  in
  let unchecked_only =
    compile_text ~cabol_checks:ledger_off ~path O.O3 cu005_src
  in
  let both =
    compile_text ~check_policy:IR.Lenient_lengths
      ~cabol_checks:ledger_off ~path O.O3 cu005_src
  in
  assert_bool "lenient differs from strict" (lenient <> strict);
  assert_bool "unchecked differs from strict" (unchecked_only <> strict);
  assert_bool "lenient+unchecked differs from lenient-only"
    (both <> lenient);
  assert_bool "lenient+unchecked differs from unchecked-only"
    (both <> unchecked_only)

(* ------------------------------------------------------------------ *)
(* CLI: flags, warnings, map / blueprint annotation.                  *)
(* ------------------------------------------------------------------ *)

let test_cli_flags_and_annotation _ =
  let d = scratch_dir "kp_cp" in
  let f n = Filename.concat d n in
  let compile name extra =
    let uplc = f (name ^ ".uplc") in
    let map = f (name ^ ".map") in
    let code, _out, err =
      run_exe
        ([ "compile"; "-O1"; cu005_path; "-o"; uplc; "--map-output"; map ]
         @ extra)
    in
    assert_equal ~msg:(name ^ ": " ^ err) ~printer:string_of_int 0 code;
    (uplc, read_file map, err)
  in
  let def_uplc, def_map, _ = compile "default" [] in
  assert_bool "default map has no unchecked record"
    (not (includes def_map "\"unchecked\""));
  let off_uplc, off_map, off_err =
    compile "off" [ "--unchecked=ledger-context" ]
  in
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
  assert_bool "checked maps have no unchecked record"
    (not (includes checked1_map "\"unchecked\"")
     && not (includes checked2_map "\"unchecked\""));
  assert_bool "checked artifact differs from unchecked"
    (read_file checked1_uplc <> read_file off_uplc);
  (* Separate-argument and lenient-lengths forms compile too. *)
  let _sep_uplc, _sep_map, _ =
    compile "sep" [ "--unchecked"; "ledger-context" ]
  in
  let lenient_uplc = f "lenient.uplc" in
  let code, _out, err =
    run_exe
      [ "compile"; cu005_path; "--lenient-lengths";
        "--unchecked=ledger-context"; "-o"; lenient_uplc ]
  in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "lenient artifact written" (Sys.file_exists lenient_uplc);
  (* Unknown class fails closed. *)
  let code, _out, err =
    run_exe [ "compile"; cu005_path; "--unchecked=nope" ]
  in
  assert_bool "unknown class exits nonzero" (code <> 0);
  assert_bool "unknown class is named" (includes err "unknown check class");
  (* [check] accepts the same flags and reports the class. *)
  let code, out, err =
    run_exe [ "check"; cu005_path; "--unchecked=ledger-context" ]
  in
  assert_equal ~msg:err ~printer:string_of_int 0 code;
  assert_bool "check prints ok" (includes out "ok");
  assert_bool "check reports the off class"
    (includes err "check class ledger-context is off")

let test_cli_public_profile_blueprint _ =
  let run_profile dir extra =
    let f n = Filename.concat dir n in
    let code, out, err =
      run_exe
        ([ "compile"; "--family-diagnostic"; "--source"; cu005_path;
           "--out"; f "pretty.uplc"; "--compact-out"; f "compact.uplc";
           "--map"; f "m.map"; "--fingerprint"; f "fp.txt"; "--blueprint";
           f "bp.json" ]
         @ extra)
    in
    assert_equal ~msg:err ~printer:string_of_int 0 code;
    assert_equal ~msg:"empty stdout" "" out;
    (read_file (f "bp.json"), read_file (f "m.map"))
  in
  let default_bp, default_map = run_profile (scratch_dir "kp_bp1") [] in
  assert_bool "default blueprint is real"
    (includes default_bp "\"kardaStub\":false");
  assert_bool "default blueprint has no unchecked record"
    (not (includes default_bp "\"unchecked\"")
     && not (includes default_map "\"unchecked\""));
  let off_bp, off_map =
    run_profile (scratch_dir "kp_bp2") [ "--unchecked=ledger-context" ]
  in
  assert_bool "unchecked blueprint records the class"
    (includes off_bp "\"unchecked\":[\"ledger-context\"]");
  assert_bool "unchecked map records the class"
    (includes off_map "\"unchecked\":[\"ledger-context\"]")

let suite =
  "karda_check_policy"
  >::: [ "ledger-context-off" >:: test_ledger_context_off;
         "purpose-class-specificity" >:: test_purpose_class_specificity;
         "checked-overrides" >:: test_checked_overrides_unchecked;
         "all-classes-off" >:: test_all_classes_off;
         "lenient-composition" >:: test_lenient_lengths_composition;
         "cli-flags-annotation" >:: test_cli_flags_and_annotation;
         "cli-blueprint-annotation" >:: test_cli_public_profile_blueprint ]

let () = run_test_tt_main suite
