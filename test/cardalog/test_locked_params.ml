(** Lane 91 r9 — [:- param(p/1)] compiles on the locked route (R4-P1,
    CLG-28, SUB-PARAM-1).

    A deployment fact declares the deployment value's name; the value
    itself arrives only from the deployment sidecar ([--params]) and the
    compiled script takes each parameter as a leading argument ahead of
    the script context — the family's parameter-application seam
    ([Apply_params], binder-order law, hash-after-apply). With no
    sidecar the program takes the declared-unvalued AUDIT form (curried,
    BE-PARAM-AUDIT, not deployable).

    Every value claim here is evaluated at VALUE LEVEL through the real
    invocation ([Locked_lower.compile_with] with sidecar-bound
    [script_params]) and the pinned pluc binary, at default and -O1. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module FE = Cabol_uplc.Flat_encode
module F = Cabol_kernel.Sc_fixture
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module LC = Cabol_cardalog.Locked_core
module LS = Cabol_cardalog.Locked_surface
module T = Cabol_cardalog.Cardalog_tooling
module A = Cabol_backend.Apply_params
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

(* The only evaluator (common rules): pinned store path, not PATH. *)
let pluc_bin =
  "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

(* Integer deployment fact: the validity lower bound must clear it. *)
let int_source =
  {|:- module(param_int_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(min_amount/1).
:- argument(min_amount/1, 1, integer, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    min_amount(Min),
    tx_validity_start(TxInfo, From),
    From >= Min.
|}

(* Key deployment fact: the owner must sign. *)
let owner_key = "OOOOOOOOOOOOOOOOOOOOOOOOOOOO"

let pkh_source =
  {|:- module(param_pkh_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(owner/1).
:- argument(owner/1, 1, payment_key_hash, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    owner(Owner),
    tx_signer(TxInfo, Owner).
|}

let other_key = "BBBBBBBBBBBBBBBBBBBBBBBBBBBB"

let int_sidecar_999 = {|{"params":[{"name":"min_amount","data":"1903e7"}]}|}

(* 28 bytes of 0x4f ("O"): the deployed owner key, as CBOR bytes hex. *)
let owner_sidecar =
  {|{"params":[{"name":"owner","data":"581c4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f4f"}]}|}

let bind declared text =
  match A.parse_and_bind ~declared ~path:"<test-sidecar>" ~text with
  | Ok params -> params
  | Error diagnostics ->
      assert_failure
        ("sidecar bind failed: "
        ^ String.concat "; "
            (List.map Cabol_backend.Diagnostic.to_string diagnostics))

let compile_locked ?level ?(script_params = []) ~label source =
  match
    LL.compile_with ?requested_optimization:level ~script_params
      ~filename:"<locked-params>" source
  with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let compile_applied ?level ~label source ~declared ~sidecar =
  (compile_locked ?level ~label source
     ~script_params:(bind declared sidecar))
    .Arts.uplc_program

let contains_sub ~sub text =
  let n = String.length sub and m = String.length text in
  let rec go i =
    i + n <= m && (String.sub text i n = sub || go (i + 1))
  in
  n = 0 || go 0

(* Applied instances carry deployment Data constants, which the pinned
   pluc's text parser spells with initial capitals while our emitter
   spells lowercase (pre-existing on main: test/golden/params goldens
   show it) — so the verdict cells run the real shipped FLAT bytes
   ([--input-format flat]), never a re-spelled text. The in-tree flat
   encoding is asserted [Some] first, so a failure here is a verdict
   failure, not an encoding gap. *)
let pluc_run ~label program data =
  assert_bool (label ^ ": pinned pluc is required")
    (Sys.file_exists pluc_bin);
  let flat =
    match FE.encode_program program.U.version program.U.term with
    | Some bytes -> bytes
    | None -> assert_failure (label ^ ": in-tree flat encode refused the program")
  in
  match
    Pluc.with_temp_files ~prefix:"clog_param_" (fun input _output ->
        match Pluc.try_write_text input (Bytes.to_string flat) with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:pluc_bin
                ~argv:
                  [|
                    pluc_bin;
                    "--input-format";
                    "flat";
                    "--arg";
                    Pluc.data_constant data;
                    input;
                  |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:30.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result -> result

let pluc_blob result =
  Bytes.to_string result.Pluc.stdout ^ Bytes.to_string result.Pluc.stderr

let assert_accept ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected unit accept, output %s" label
       (String.escaped output))
    (result.Pluc.status = Pluc.Exited 0 && contains_sub ~sub:"(con unit ())" output)

let assert_reject ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected rejection, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output))

let spending_ctx ?(signatories = []) ~validity_lower () =
  F.to_script_context_data ~signatories ~validity_lower
    (F.Spending
       { tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "cust";
       })

(* ------------------------------------------------------------------ *)
(* Check route: admission and located refusals                         *)
(* ------------------------------------------------------------------ *)

let check_ok source =
  match LS.check_program ~filename:"<params>" source with
  | Ok summary -> summary
  | Error error ->
      assert_failure
        (Printf.sprintf "check refused %s: %s" error.LC.code error.LC.message)

let check_code source =
  match LS.check_program ~filename:"<params>" source with
  | Ok _ -> assert_failure "expected a check refusal"
  | Error error -> error.LC.code, error.LC.message

let test_check_records_param _ =
  let summary = check_ok int_source in
  assert_equal ~msg:"declared params" [ "min_amount/1" ]
    summary.LS.declared_params

let test_e3013_names_sanctioned_form _ =
  let source =
    {|:- module(e3013_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- predicate(helper/1).
:- argument(helper/1, 1, integer, out).
:- determinism(helper/1, semidet).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    helper(X),
    tx_validity_start(TxInfo, X).
|}
  in
  let code, message = check_code source in
  assert_equal ~msg:"code" "CLOG-E3013" code;
  assert_bool "message names :- param(p/n)"
    (contains_sub ~sub:"use :- param(p/n) for a deployment value" message)

let test_duplicate_predicate_and_param _ =
  let source =
    {|:- module(dup_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- predicate(owner/1).
:- param(owner/1).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, _From).
|}
  in
  let code, _ = check_code source in
  assert_equal ~msg:"code" "CLOG-E3022" code

let test_determinism_on_param_refused _ =
  let source =
    {|:- module(det_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(owner/1).
:- determinism(owner/1, semidet).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, _From).
|}
  in
  let code, _ = check_code source in
  assert_equal ~msg:"code" "CLOG-E3006" code

let test_ctx_param_refused _ =
  let source =
    {|:- module(ctx_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(ctx/1).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, _From).
|}
  in
  let code, _ = check_code source in
  assert_equal ~msg:"code" "CLOG-E3006" code

let test_clause_for_param_refused _ =
  let source =
    {|:- module(clause_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(owner/1).
owner(_) :- 1 = 0.
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, _From).
|}
  in
  let code, _ = check_code source in
  assert_equal ~msg:"code" "CLOG-E3023" code

(* ------------------------------------------------------------------ *)
(* Compile route: audit form and applied instances                     *)
(* ------------------------------------------------------------------ *)

let test_audit_form_compiles_with_warning _ =
  match LL.compile_with ~filename:"<locked-params>" int_source with
  | Error error ->
      assert_failure
        (Printf.sprintf "audit compile refused %s: %s" error.LL.code
           error.LL.message)
  | Ok lowered -> (
      (match lowered.LL.outcome.Compile.artifacts with
      | Some _ -> ()
      | None -> assert_failure "audit compile produced no artifacts");
      let codes =
        List.map
          (fun (d : Cabol_backend.Diagnostic.t) -> d.Cabol_backend.Diagnostic.code)
          lowered.LL.outcome.Compile.diagnostics
      in
      assert_bool "BE-PARAM-AUDIT warns the curried form"
        (List.mem "BE-PARAM-AUDIT" codes))

let test_sidecar_for_paramless_module_refused _ =
  let source =
    {|:- module(noparam_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, From),
    From >= 1000.
|}
  in
  let supplied =
    [ { Cabol_backend.Backend_config.sp_name = "nope";
        sp_data = Some (U.I Z.zero);
      }
    ]
  in
  match
    LL.compile_with ~script_params:supplied ~filename:"<locked-params>" source
  with
  | Error error -> assert_equal ~msg:"code" "BE-PARAM-ARITY" error.LL.code
  | Ok _ -> assert_failure "expected BE-PARAM-ARITY for a paramless module"

let test_unknown_sidecar_name_refused _ =
  match
    A.parse_and_bind ~declared:[ "min_amount" ] ~path:"<test-sidecar>"
      ~text:{|{"params":[{"name":"other","data":"1903e7"}]}|}
  with
  | Error diagnostics -> (
      match diagnostics with
      | diagnostic :: _ ->
          assert_equal ~msg:"code" "BE-PARAM-NAME"
            diagnostic.Cabol_backend.Diagnostic.code
      | [] -> assert_failure "expected a BE-PARAM-NAME diagnostic")
  | Ok _ -> assert_failure "expected a name refusal for a wrong sidecar name"

(* ------------------------------------------------------------------ *)
(* Value level: applied instances at default and -O1                    *)
(* ------------------------------------------------------------------ *)

let o1 = Cabol_common.Optimization_level.O1

let test_int_param_accept_default _ =
  let program =
    compile_applied ~label:"int accept default" int_source ~declared:[ "min_amount" ]
      ~sidecar:int_sidecar_999
  in
  assert_accept ~label:"From 1000 clears min 999" program
    (spending_ctx ~validity_lower:1000 ())

let test_int_param_accept_o1 _ =
  let program =
    compile_applied ~level:o1 ~label:"int accept O1" int_source
      ~declared:[ "min_amount" ] ~sidecar:int_sidecar_999
  in
  assert_accept ~label:"From 1000 clears min 999 at -O1" program
    (spending_ctx ~validity_lower:1000 ())

let test_int_param_reject_default _ =
  let program =
    compile_applied ~label:"int reject default" int_source ~declared:[ "min_amount" ]
      ~sidecar:int_sidecar_999
  in
  assert_reject ~label:"From 998 misses min 999" program
    (spending_ctx ~validity_lower:998 ())

let test_int_param_reject_o1 _ =
  let program =
    compile_applied ~level:o1 ~label:"int reject O1" int_source
      ~declared:[ "min_amount" ] ~sidecar:int_sidecar_999
  in
  assert_reject ~label:"From 998 misses min 999 at -O1" program
    (spending_ctx ~validity_lower:998 ())

let test_pkh_param_accept_default _ =
  let program =
    compile_applied ~label:"pkh accept default" pkh_source ~declared:[ "owner" ]
      ~sidecar:owner_sidecar
  in
  assert_accept ~label:"owner signs" program
    (spending_ctx ~signatories:[ owner_key ] ~validity_lower:0 ())

let test_pkh_param_accept_o1 _ =
  let program =
    compile_applied ~level:o1 ~label:"pkh accept O1" pkh_source ~declared:[ "owner" ]
      ~sidecar:owner_sidecar
  in
  assert_accept ~label:"owner signs at -O1" program
    (spending_ctx ~signatories:[ owner_key ] ~validity_lower:0 ())

let test_pkh_param_reject_default _ =
  let program =
    compile_applied ~label:"pkh reject default" pkh_source ~declared:[ "owner" ]
      ~sidecar:owner_sidecar
  in
  assert_reject ~label:"stranger signs" program
    (spending_ctx ~signatories:[ other_key ] ~validity_lower:0 ())

let test_pkh_param_reject_o1 _ =
  let program =
    compile_applied ~level:o1 ~label:"pkh reject O1" pkh_source ~declared:[ "owner" ]
      ~sidecar:owner_sidecar
  in
  assert_reject ~label:"stranger signs at -O1" program
    (spending_ctx ~signatories:[ other_key ] ~validity_lower:0 ())

let test_ground_param_call_default _ =
  (* A ground actual tests the deployment value for equality. *)
  let source =
    {|:- module(param_ground_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(min_amount/1).
:- argument(min_amount/1, 1, integer, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    min_amount(999),
    tx_validity_start(TxInfo, _From).
|}
  in
  let program =
    compile_applied ~label:"ground match default" source ~declared:[ "min_amount" ]
      ~sidecar:int_sidecar_999
  in
  assert_accept ~label:"999 equals deployed 999" program
    (spending_ctx ~validity_lower:0 ())

let test_ground_param_call_mismatch _ =
  let source =
    {|:- module(param_ground_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(min_amount/1).
:- argument(min_amount/1, 1, integer, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    min_amount(999),
    tx_validity_start(TxInfo, _From).
|}
  in
  let deployed_1000 = {|{"params":[{"name":"min_amount","data":"1903e8"}]}|} in
  let program =
    compile_applied ~label:"ground mismatch default" source ~declared:[ "min_amount" ]
      ~sidecar:deployed_1000
  in
  assert_reject ~label:"999 differs from deployed 1000" program
    (spending_ctx ~validity_lower:0 ())

let test_negated_param_call_default _ =
  (* Negation lowers through the fold spine: the singleton either counts
     (deployed value equals the probe) or it does not. *)
  let source =
    {|:- module(param_neg_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(min_amount/1).
:- argument(min_amount/1, 1, integer, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    not(min_amount(0)),
    tx_validity_start(TxInfo, _From).
|}
  in
  let program =
    compile_applied ~label:"negated default" source ~declared:[ "min_amount" ]
      ~sidecar:int_sidecar_999
  in
  assert_accept ~label:"deployed 999 is not 0" program
    (spending_ctx ~validity_lower:0 ())

(* ------------------------------------------------------------------ *)
(* R3-B2: sidecar type gate (BE-PARAM-TYPE) on the locked route         *)
(* ------------------------------------------------------------------ *)

(* Negated key use: the FAM-2 bypass shape. Pre-fix, a 27-byte `banned`
   sidecar compiled silently and the script ACCEPTED a transaction
   signed by the intended 28-byte banned key. *)
let neg_pkh_source =
  {|:- module(param_neg_banned_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(banned/1).
:- argument(banned/1, 1, payment_key_hash, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    banned(Banned),
    not(tx_signer(TxInfo, Banned)).
|}

let b2_hex_of_string s =
  let buf = Buffer.create (2 * String.length s) in
  String.iter (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c))) s;
  Buffer.contents buf

let b2_cbor_bytes s =
  let n = String.length s in
  if n <= 23 then Printf.sprintf "%02x%s" (0x40 + n) (b2_hex_of_string s)
  else Printf.sprintf "58%02x%s" n (b2_hex_of_string s)

let b2_sidecar name datahex =
  Printf.sprintf {|{"params":[{"name":"%s","data":"%s"}]}|} name datahex

let b2_key28 = String.make 28 '\xab'

let b2_write_temp prefix contents =
  let path = Filename.temp_file prefix ".tmp" in
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc;
  path

let b2_delete_temp path = try Sys.remove path with Sys_error _ -> ()

(* Compile a locked source through the real CLI seam
   ([compile_bounded_auth_structured_with], the exact entry
   cardalog_main calls) with a sidecar file, at default ([None]) or -O1. *)
let b2_cli_compile ?(level = None) source sidecar_json =
  let input_file = b2_write_temp "b2_locked_src_" source in
  let sidecar_file = b2_write_temp "b2_locked_sidecar_" sidecar_json in
  Fun.protect
    ~finally:(fun () -> b2_delete_temp input_file; b2_delete_temp sidecar_file)
    (fun () ->
      ( T.compile_bounded_auth_structured_with ~requested_optimization:level
          ~params_sidecar:(Some sidecar_file) ~input_file,
        sidecar_file ))

let b2_expect_refused ?(level = None) ~label ~param ~declared ~actual source datahex =
  let sidecar = b2_sidecar param datahex in
  match b2_cli_compile ~level source sidecar with
  | Ok _, _ -> assert_failure (label ^ ": misfit sidecar compiled")
  | Error failure, sidecar_file ->
      assert_equal ~msg:(label ^ ": code") "BE-PARAM-TYPE" failure.T.code;
      assert_bool
        (label ^ ": names '" ^ param ^ "': " ^ failure.T.message)
        (contains_sub ~sub:("parameter '" ^ param ^ "'") failure.T.message);
      assert_bool
        (label ^ ": states the declared type: " ^ failure.T.message)
        (contains_sub ~sub:declared failure.T.message);
      assert_bool
        (label ^ ": describes the actual value: " ^ failure.T.message)
        (contains_sub ~sub:actual failure.T.message);
      assert_equal ~msg:(label ^ ": located in the sidecar") sidecar_file
        failure.T.span.Cabol_cardalog.Syntax.start_pos.Cabol_cardalog.Syntax
          .filename

let b2_expect_compiles ?(level = None) ~label source param datahex =
  let sidecar = b2_sidecar param datahex in
  match b2_cli_compile ~level source sidecar with
  | Ok _, _ -> ()
  | Error failure, _ ->
      assert_failure
        (Printf.sprintf "%s: fitting sidecar refused %s: %s" label failure.T.code
           failure.T.message)

let test_locked_param_type_misfits_refused _ =
  let key27 = b2_cbor_bytes (String.sub b2_key28 0 27) in
  let key29 = b2_cbor_bytes (b2_key28 ^ "b") in
  let wrapped28 = "d87981581c" ^ b2_hex_of_string b2_key28 in
  let pkh_decl = "is declared PaymentKeyHash (28 bytes)" in
  let int_decl = "is declared Integer" in
  b2_expect_refused ~label:"int for key" ~param:"owner" ~declared:pkh_decl
    ~actual:"an integer" pkh_source "01";
  b2_expect_refused ~label:"0-byte key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a byte string of 0 bytes" pkh_source (b2_cbor_bytes "");
  b2_expect_refused ~label:"3-byte key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a byte string of 3 bytes" pkh_source (b2_cbor_bytes "abc");
  b2_expect_refused ~label:"27-byte key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a byte string of 27 bytes" pkh_source key27;
  b2_expect_refused ~label:"29-byte key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a byte string of 29 bytes" pkh_source key29;
  b2_expect_refused ~label:"constr-wrapped key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a constructor" pkh_source wrapped28;
  b2_expect_refused ~label:"list for key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a list" pkh_source "8101";
  b2_expect_refused ~label:"map for key" ~param:"owner" ~declared:pkh_decl
    ~actual:"a map" pkh_source "a0";
  (* The SECURITY cell: a wrong-length key in the negated check refuses
     at compile time, so the FAM-2 bypass (accepting a transaction
     signed by the intended banned key) cannot compile. *)
  b2_expect_refused ~label:"negated 27-byte banned" ~param:"banned"
    ~declared:pkh_decl ~actual:"a byte string of 27 bytes" neg_pkh_source key27;
  b2_expect_refused ~label:"negated constr-wrapped banned" ~param:"banned"
    ~declared:pkh_decl ~actual:"a constructor" neg_pkh_source wrapped28;
  b2_expect_refused ~label:"bytes for int" ~param:"min_amount" ~declared:int_decl
    ~actual:"a byte string" int_source (b2_cbor_bytes "\x42\x01\xff");
  b2_expect_refused ~label:"constr for int" ~param:"min_amount" ~declared:int_decl
    ~actual:"a constructor" int_source "d8798101"

let test_locked_param_fitting_values_compile _ =
  let key28 = b2_cbor_bytes b2_key28 in
  b2_expect_compiles ~label:"28-byte key" pkh_source "owner" key28;
  b2_expect_compiles ~label:"negated 28-byte banned" neg_pkh_source "banned" key28;
  b2_expect_compiles ~label:"integer" int_source "min_amount" "1903e7";
  (* tx_info/data/untyped positions take any Data: no gate there. *)
  let txinfo_source =
    {|:- module(param_txinfo_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(pin/1).
:- argument(pin/1, 1, tx_info, in).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    pin(TxInfo),
    tx_validity_start(TxInfo, _From).
|}
  in
  b2_expect_compiles ~label:"tx_info takes Data" txinfo_source "pin" "d8798101"

(* N1 (lane 91 r12): a declared `:- param` no clause calls is still
   type-gated. Its value is dead in the artifact, but a misfit sidecar
   value refuses with the same located BE-PARAM-TYPE as a called
   parameter (the PasCard/AdaBasic/Karda posture). Pinned at default
   and -O1: the gate runs before lowering, so both levels refuse. *)
let dead_pkh_source =
  {|:- module(param_dead_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(spare_owner/1).
:- argument(spare_owner/1, 1, payment_key_hash, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, From),
    From >= 0.
|}

let dead_int_source =
  {|:- module(param_dead_int_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
:- param(spare_min/1).
:- argument(spare_min/1, 1, integer, out).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, From),
    From >= 0.
|}

let test_dead_param_misfits_refused _ =
  let key27 = b2_cbor_bytes (String.sub b2_key28 0 27) in
  let key28 = b2_cbor_bytes b2_key28 in
  let pkh_decl = "is declared PaymentKeyHash (28 bytes)" in
  let int_decl = "is declared Integer" in
  let o1_level = Some o1 in
  (* Wrong-length key on an uncalled key parameter, both levels. *)
  b2_expect_refused ~label:"dead 27-byte key default" ~param:"spare_owner"
    ~declared:pkh_decl ~actual:"a byte string of 27 bytes" dead_pkh_source key27;
  b2_expect_refused ~level:o1_level ~label:"dead 27-byte key -O1"
    ~param:"spare_owner" ~declared:pkh_decl ~actual:"a byte string of 27 bytes"
    dead_pkh_source key27;
  (* Integer sidecar on an uncalled key parameter, both levels. *)
  b2_expect_refused ~label:"dead int for key default" ~param:"spare_owner"
    ~declared:pkh_decl ~actual:"an integer" dead_pkh_source "01";
  b2_expect_refused ~level:o1_level ~label:"dead int for key -O1"
    ~param:"spare_owner" ~declared:pkh_decl ~actual:"an integer" dead_pkh_source
    "01";
  (* Non-integer sidecar on an uncalled integer parameter, both levels. *)
  b2_expect_refused ~label:"dead bytes for int default" ~param:"spare_min"
    ~declared:int_decl ~actual:"a byte string" dead_int_source
    (b2_cbor_bytes "\x42\x01\xff");
  b2_expect_refused ~level:o1_level ~label:"dead bytes for int -O1"
    ~param:"spare_min" ~declared:int_decl ~actual:"a byte string" dead_int_source
    (b2_cbor_bytes "\x42\x01\xff");
  (* Fitting dead values still compile, both levels. *)
  b2_expect_compiles ~label:"dead 28-byte key default" dead_pkh_source
    "spare_owner" key28;
  b2_expect_compiles ~level:o1_level ~label:"dead 28-byte key -O1"
    dead_pkh_source "spare_owner" key28;
  b2_expect_compiles ~label:"dead integer default" dead_int_source "spare_min"
    "1903e7";
  b2_expect_compiles ~level:o1_level ~label:"dead integer -O1" dead_int_source
    "spare_min" "1903e7"

let test_tooling_cost_refusal _ =
  (match T.locked_cost_refusal ~input_file:"<params>" ~source:int_source with
  | Some failure ->
      assert_equal ~msg:"code" "BE-PARAM-AUDIT" failure.T.code
  | None -> assert_failure "expected a cost refusal for a param module");
  let noparam =
    {|:- module(noparam_probe, [run/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(run/1).
run(script_context(TxInfo, _Redeemer, _ScriptInfo)) :-
    tx_validity_start(TxInfo, _From).
|}
  in
  match T.locked_cost_refusal ~input_file:"<params>" ~source:noparam with
  | None -> ()
  | Some _ -> assert_failure "no cost refusal for a paramless module"

let suite =
  "locked_params"
  >::: [
         "check records param" >:: test_check_records_param;
         "E3013 names sanctioned form" >:: test_e3013_names_sanctioned_form;
         "duplicate predicate and param" >:: test_duplicate_predicate_and_param;
         "determinism on param refused" >:: test_determinism_on_param_refused;
         "ctx param refused" >:: test_ctx_param_refused;
         "clause for param refused" >:: test_clause_for_param_refused;
         "audit form compiles with warning" >:: test_audit_form_compiles_with_warning;
         "sidecar for paramless module refused"
         >:: test_sidecar_for_paramless_module_refused;
         "unknown sidecar name refused" >:: test_unknown_sidecar_name_refused;
         "int param accept default" >:: test_int_param_accept_default;
         "int param accept O1" >:: test_int_param_accept_o1;
         "int param reject default" >:: test_int_param_reject_default;
         "int param reject O1" >:: test_int_param_reject_o1;
         "pkh param accept default" >:: test_pkh_param_accept_default;
         "pkh param accept O1" >:: test_pkh_param_accept_o1;
         "pkh param reject default" >:: test_pkh_param_reject_default;
         "pkh param reject O1" >:: test_pkh_param_reject_o1;
         "ground param call default" >:: test_ground_param_call_default;
         "ground param call mismatch" >:: test_ground_param_call_mismatch;
         "negated param call default" >:: test_negated_param_call_default;
         "param type misfits refused" >:: test_locked_param_type_misfits_refused;
         "param fitting values compile" >:: test_locked_param_fitting_values_compile;
         "dead param misfits refused" >:: test_dead_param_misfits_refused;
         "tooling cost refusal" >:: test_tooling_cost_refusal;
       ]

let () = run_test_tt_main suite
