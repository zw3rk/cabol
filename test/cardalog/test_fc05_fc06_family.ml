(** FC05 dispatch + FC06 claim/refund family ports through the PUBLIC
    [cardalog compile] route ([Surface.compile] + [Family_ports]).

    These tests drive the shipped family sources — not canonical fixtures —
    so they gate exactly what a user compiles: portfolio claim/cancel
    vectors, unknown-action and malformed-action rejections on chain, and
    fail-closed FE-boundary refusals for malformed ports. *)

open OUnit2

module Compile = Cabol_backend.Compile
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let fam_path parts =
  List.fold_left Filename.concat project_root ("examples" :: "family" :: parts)

let read_file path = In_channel.with_open_text path In_channel.input_all

let contains haystack needle =
  let length = String.length needle in
  let rec loop index =
    if index + length > String.length haystack then false
    else if String.sub haystack index length = needle then true
    else loop (index + 1)
  in
  loop 0

let count haystack needle =
  let length = String.length needle in
  let rec loop index total =
    if index + length > String.length haystack then total
    else if String.sub haystack index length = needle then
      loop (index + length) (total + 1)
    else loop (index + 1) total
  in
  loop 0 0

(* Replace the first occurrence of [needle] with [replacement]. *)
let replace_once ~needle ~replacement haystack =
  match
    (try Some (Str.search_forward (Str.regexp_string needle) haystack 0)
     with Not_found -> None)
  with
  | None -> assert_failure ("test source edit: needle not found: " ^ needle)
  | Some at ->
      String.sub haystack 0 at ^ replacement
      ^ String.sub haystack (at + String.length needle)
        (String.length haystack - at - String.length needle)

(* The public compile route: parse + lower exactly as `cardalog compile` does
   through the Surface → Family_ports path. *)
let compile_file path =
  let source = read_file path in
  let out = Cabol_cardalog.Surface.compile ~name:path source in
  (match out.Compile.artifacts with
   | Some arts -> arts, out
   | None ->
       assert_failure
         (Printf.sprintf "%s: no artifacts: %s" path
            (String.concat "; "
               (List.map Cabol_backend.Diagnostic.to_string
                  out.Compile.diagnostics))))

let refused_file path =
  let source = read_file path in
  let out = Cabol_cardalog.Surface.compile ~name:path source in
  assert_bool (Filename.basename path ^ " should have no artifacts")
    (Option.is_none out.Compile.artifacts);
  out

let diagnostic_codes out =
  String.concat " "
    (List.map (fun (d : Cabol_backend.Diagnostic.t) -> d.code) out.Compile.diagnostics)

let diagnostic_text out =
  String.concat " "
    (List.map Cabol_backend.Diagnostic.to_string out.Compile.diagnostics)

(* A Spending ScriptContext with the given integer redeemer action. *)
let fc05_context ~redeemer_int ~signatories ~outputs ~lower =
  F.to_script_context_data ~signatories ~output_addrs:outputs ~validity_lower:lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int; deadline_posix_ms = lower;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "ben" })

(* The FC06 redeemer is the preimage BYTES; the base context carries an
   integer redeemer, so field 1 is replaced wholesale. *)
let with_redeemer redeemer = function
  | U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let malformed_redeemer data =
  match data with
  | U.Constr (tag, [ txinfo; _redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string "not-an-integer"); script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let malformed_outer_tag data =
  match data with
  | U.Constr (_tag, fields) -> U.Constr (Z.one, fields)
  | _ -> assert_failure "fixture is not a ScriptContext"

let fc06_context ~redeemer ~signatories =
  with_redeemer redeemer
    (F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:0
       (F.c01_accept_fixture ()))

let dispatch_path = fam_path [ "contracts"; "FC05-vault-claim-cancel"; "cardalog"; "dispatch.clog" ]
let fc06_claim_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "claim.clog" ]
let fc06_refund_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "refund.clog" ]

let sha256_of_string text =
  let hex = Cabol_common.Sha256.hex_bytes (Bytes.of_string text) in
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))

(** {1 FC05 dispatch — portfolio vectors with action dispatch} *)

let test_fc05_dispatch_vectors _ =
  let arts, _ = compile_file dispatch_path in
  assert_bool "FC05 dispatch residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  (* Claim action 0: ben signed ∧ paid ≥ 40 ∧ validity ≥ 1000. *)
  assert_bool "claim +" (eval (fc05_context ~redeemer_int:0 ~signatories:[ "ben" ]
                                ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000));
  assert_bool "claim −missing signer"
    (not (eval (fc05_context ~redeemer_int:0 ~signatories:[]
                  ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000)));
  assert_bool "claim −wrong signer"
    (not (eval (fc05_context ~redeemer_int:0 ~signatories:[ "cust" ]
                  ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000)));
  assert_bool "claim −low payout"
    (not (eval (fc05_context ~redeemer_int:0 ~signatories:[ "ben" ]
                  ~outputs:[ "ben", 5 ] ~lower:1000)));
  assert_bool "claim −early validity"
    (not (eval (fc05_context ~redeemer_int:0 ~signatories:[ "ben" ]
                  ~outputs:[ "ben", 20; "ben", 25 ] ~lower:999)));
  (* Cancel action 1: custodian signed. *)
  assert_bool "cancel +" (eval (fc05_context ~redeemer_int:1 ~signatories:[ "cust" ]
                                ~outputs:[ "other", 9 ] ~lower:0));
  assert_bool "cancel −wrong signer"
    (not (eval (fc05_context ~redeemer_int:1 ~signatories:[ "ben" ]
                  ~outputs:[] ~lower:0)));
  (* Unknown actions reject — the dispatch is fail-closed. *)
  assert_bool "unknown action 7 rejects"
    (not (eval (fc05_context ~redeemer_int:7 ~signatories:[ "ben" ]
                  ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000)));
  assert_bool "unknown action −1 rejects"
    (not (eval (fc05_context ~redeemer_int:(-1) ~signatories:[ "ben" ]
                  ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000)));
  (* Malformed redeemer / context reject at the shape gates. *)
  let claim_ok = fc05_context ~redeemer_int:0 ~signatories:[ "ben" ]
      ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 in
  assert_bool "malformed redeemer rejects" (not (eval (malformed_redeemer claim_ok)));
  assert_bool "malformed ScriptContext tag rejects"
    (not (eval (malformed_outer_tag claim_ok)))

let test_fc05_dispatch_artifact _ =
  let arts, _ = compile_file dispatch_path in
  let again, _ = compile_file dispatch_path in
  assert_bool "deterministic UPLC" (arts.uplc_text = again.uplc_text);
  assert_bool "deterministic source map"
    (Option.value arts.source_map_v3 ~default:""
     = Option.value again.source_map_v3 ~default:"");
  let map = Option.value arts.source_map_v3 ~default:"" in
  assert_bool "map is nonempty" (map <> "");
  assert_bool "map names the shipped source" (contains map "dispatch.clog");
  assert_bool "map has mappings" (not (contains map "\"mappings\": \"\""));
  (* The dispatch compares both action tags on chain. *)
  let lower = String.lowercase_ascii arts.uplc_text in
  assert_bool "both tag comparisons present"
    (count lower "(builtin equalsinteger)" >= 2)

(** {1 FC06 claim/refund — hashlock + timelock legs} *)

let test_fc06_claim_vectors _ =
  let arts, _ = compile_file fc06_claim_path in
  assert_bool "FC06 claim residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  let b v = U.B v in
  let preimage = Bytes.of_string "open-sesame" in
  assert_bool "claim + preimage and buyer"
    (eval (fc06_context ~redeemer:(b preimage) ~signatories:[ "buyer" ]));
  assert_bool "claim −wrong preimage"
    (not (eval (fc06_context ~redeemer:(b (Bytes.of_string "guess"))
                  ~signatories:[ "buyer" ])));
  assert_bool "claim −empty preimage"
    (not (eval (fc06_context ~redeemer:(b Bytes.empty) ~signatories:[ "buyer" ])));
  assert_bool "claim −buyer absent"
    (not (eval (fc06_context ~redeemer:(b preimage) ~signatories:[ "other" ])));
  (* Supplying the digest itself must not open the lock: the residual
     hashes the redeemer rather than comparing it. *)
  assert_bool "claim −digest as preimage"
    (not (eval (fc06_context ~redeemer:(b (sha256_of_string "open-sesame"))
                  ~signatories:[ "buyer" ])))

let test_fc06_refund_vectors _ =
  let arts, _ = compile_file fc06_refund_path in
  assert_bool "FC06 refund residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let ctx ~signatories ~lower =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.c01_accept_fixture ())
  in
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  assert_bool "refund + at deadline"
    (eval (ctx ~signatories:[ "seller" ] ~lower:2000));
  assert_bool "refund −before deadline"
    (not (eval (ctx ~signatories:[ "seller" ] ~lower:1999)));
  assert_bool "refund −wrong signer"
    (not (eval (ctx ~signatories:[ "buyer" ] ~lower:2000)))

(** {1 FE-boundary refusals for malformed ports} *)

let with_dispatch_source f =
  f (read_file dispatch_path)

let temp_source ?(suffix = ".clog") contents f =
  let path = Filename.temp_file "cardalog_family_" suffix in
  Fun.protect
    ~finally:(fun () -> try Sys.remove path with Sys_error _ -> ())
    (fun () ->
      let channel = open_out path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr channel)
        (fun () -> output_string channel contents);
      f path)

let test_fc05_equal_tags_refused _ =
  with_dispatch_source (fun source ->
      let bad = replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(1)." source in
      temp_source bad (fun path ->
          let out = refused_file path in
          assert_bool "equal tags carry CLOG-E2773" (contains (diagnostic_codes out) "CLOG-E2773");
          assert_bool "equal tags message is precise"
            (contains (diagnostic_text out) "must be distinct")))

let test_fc05_missing_leg_refused _ =
  with_dispatch_source (fun source ->
      let bad =
        (* Drop the fc05_cancel rule: the program still carries the dispatch
           marker, so it must be refused by the dispatch port — located, not
           silently lowered and not passed to another recognizer. *)
        replace_once
          ~needle:"fc05_cancel(Pkh) :- selected_cancel(Action), custodian(Pkh), tx_signatory(Pkh).\n"
          ~replacement:"" source
      in
      temp_source bad (fun path ->
          let out = refused_file path in
          assert_bool "missing leg carries CLOG-E2772"
            (contains (diagnostic_codes out) "CLOG-E2772");
          assert_bool "missing leg message names the shape"
            (contains (diagnostic_text out) "four rules")))

let test_fc06_bad_digest_refused _ =
  let bad =
    String.concat "\n"
      [ "pred tx_signatory(payment_key_hash::out) is nondet.";
        "pred buyer(payment_key_hash::in) is semidet.";
        "pred hashlock(string::in) is semidet.";
        "pred fc06_claim(payment_key_hash::out) is semidet.";
        "buyer(buyer).";
        "hashlock(\"not-hex\").";
        "fc06_claim(Buyer) :- buyer(Buyer), hashlock(Digest), tx_signatory(Buyer)." ]
  in
  temp_source bad (fun path ->
      let out = refused_file path in
      assert_bool "bad digest carries CLOG-E2780"
        (contains (diagnostic_codes out) "CLOG-E2780");
      assert_bool "bad digest message says 64 hex"
        (contains (diagnostic_text out) "64 hex"))

(** {1 Public CLI route} *)

let cardalog_exe =
  Filename.concat project_root "_build/default/src/cardalog/cardalog_main.exe"

let read_all channel =
  let buffer = Buffer.create 1024 in
  (try while true do Buffer.add_channel buffer channel 4096 done
   with End_of_file -> ());
  Buffer.contents buffer

let status_code = function
  | Unix.WEXITED code -> code
  | Unix.WSIGNALED signal -> 128 + signal
  | Unix.WSTOPPED signal -> 128 + signal

let run_cli args =
  let argv = Array.of_list (cardalog_exe :: args) in
  let stdout_channel, stdin_channel, stderr_channel =
    Unix.open_process_args_full cardalog_exe argv (Unix.environment ())
  in
  close_out stdin_channel;
  let out = read_all stdout_channel in
  let err = read_all stderr_channel in
  let status = status_code (Unix.close_process_full (stdout_channel, stdin_channel, stderr_channel)) in
  (out, err, status)

let test_cli_compiles_family_ports _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  let output = Filename.temp_file "cardalog_family_cli_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> List.iter (fun path -> try Sys.remove path with _ -> ()) [ output; output ^ ".map" ])
    (fun () ->
      List.iter
        (fun path ->
          let out, err, status = run_cli [ "compile"; path; "-o"; output; "--source-map" ] in
          assert_bool
            (Printf.sprintf "CLI compile %s failed: %s" path err)
            (status = 0);
          assert_bool "CLI residual stamp" (contains out "stamp=[RESIDUAL-SC] ok");
          assert_bool "CLI wrote UPLC" (Sys.file_exists output);
          assert_bool "CLI wrote map" (Sys.file_exists (output ^ ".map")))
        [ dispatch_path; fc06_claim_path; fc06_refund_path ])

let test_cli_refuses_malformed_port _ =
  skip_if (not (Sys.file_exists cardalog_exe)) "cardalog_main.exe not built";
  with_dispatch_source (fun source ->
      let bad = replace_once ~needle:"claim_tag(0)." ~replacement:"claim_tag(1)." source in
      temp_source bad (fun path ->
          let output = Filename.temp_file "cardalog_family_cli_" ".uplc" in
          Fun.protect
            ~finally:(fun () ->
              List.iter (fun p -> try Sys.remove p with _ -> ()) [ output; output ^ ".map" ])
            (fun () ->
              let _out, err, status = run_cli [ "compile"; path; "-o"; output ] in
              assert_bool "CLI refuses equal tags (exit 1)" (status = 1);
              assert_bool "CLI diagnostic is located and coded"
                (contains err "CLOG-E2773" && contains err "must be distinct");
              assert_bool "no wrapper Fatal error" (not (contains err "Fatal error")))))

let suite =
  "fc05_fc06_family" >::: [
    "fc05 dispatch vectors" >:: test_fc05_dispatch_vectors;
    "fc05 dispatch artifact" >:: test_fc05_dispatch_artifact;
    "fc06 claim vectors" >:: test_fc06_claim_vectors;
    "fc06 refund vectors" >:: test_fc06_refund_vectors;
    "fc05 equal tags refused" >:: test_fc05_equal_tags_refused;
    "fc05 missing leg refused" >:: test_fc05_missing_leg_refused;
    "fc06 bad digest refused" >:: test_fc06_bad_digest_refused;
    "cli compiles family ports" >:: test_cli_compiles_family_ports;
    "cli refuses malformed port" >:: test_cli_refuses_malformed_port ]

let () = run_test_tt_main suite
