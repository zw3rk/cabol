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

(* A Spending ScriptContext with Constr redeemer + Just-datum vault fields. *)
let vault_datum ~ben ~cust ~deadline ~minimum =
  U.Constr
    ( Z.zero,
      [ U.B (Bytes.of_string ben);
        U.B (Bytes.of_string cust);
        U.I (Z.of_int deadline);
        U.I (Z.of_int minimum) ] )

let spending_script_info datum =
  let open Cabol_common.Plutus_v3 in
  U.Constr
    ( Z.of_int ScriptInfo.spending_tag,
      [ U.Constr
          ( Z.zero,
            [ U.B (Bytes.of_string (String.make 32 't')); U.I Z.zero ] );
        U.Constr (Z.of_int Maybe.just_tag, [ datum ]) ] )

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let open Cabol_common.Plutus_v3 in
      let fields =
        List.mapi
          (fun index field ->
            if index = TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let teaching_output ~pkh ~lovelace =
  F.data_teaching_txout ~address:pkh ~lovelace ()

let fc05_context ~redeemer ~signatories ~outputs ~lower
    ?(ben = "ben") ?(cust = "cust") ?(deadline = 1000) ?(minimum = 40) () =
  let base =
    F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
      (F.Spending
         { tx_id = "tx"; out_index = 0; redeemer_int = 0;
           deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
           datum_beneficiary = ben })
  in
  let outs =
    List.map (fun (pkh, lovelace) -> teaching_output ~pkh ~lovelace) outputs
  in
  base
  |> with_outputs outs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:
         (spending_script_info
            (vault_datum ~ben ~cust ~deadline ~minimum))

let claim_redeemer = U.Constr (Z.zero, [])
let cancel_redeemer = U.Constr (Z.one, [])
let unknown_redeemer = U.Constr (Z.of_int 7, [])

(* The FC06 bare-preimage claim stem still uses a whole-redeemer hashlock. *)
let with_redeemer redeemer = function
  | U.Constr (tag, fields) ->
      U.Constr (tag, List.mapi (fun i f -> if i = 1 then redeemer else f) fields)
  | other -> other

let malformed_redeemer data =
  match data with
  | U.Constr (tag, [ txinfo; _redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string "not-a-constr"); script_info ])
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
let fc06_dispatch_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "dispatch.clog" ]
let fc06_claim_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "claim.clog" ]
let fc06_refund_path = fam_path [ "contracts"; "FC06-htlc-hashlock"; "cardalog"; "refund.clog" ]

let sha256_of_string text =
  let hex = Cabol_common.Sha256.hex_bytes (Bytes.of_string text) in
  Bytes.init (String.length hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub hex (i * 2) 2)))

(** {1 FC05 dispatch — Constr+datum portfolio vectors} *)

let test_fc05_dispatch_vectors _ =
  let arts, _ = compile_file dispatch_path in
  assert_bool "FC05 dispatch residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  (* Claim Constr 0 []: ben signed ∧ paid ≥ 40 ∧ validity ≥ 1000. *)
  assert_bool "claim +"
    (eval
       (fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
          ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ()));
  assert_bool "claim −missing signer"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ())));
  assert_bool "claim −wrong signer"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ "cust" ]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ())));
  assert_bool "claim −low payout"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
             ~outputs:[ "ben", 5 ] ~lower:1000 ())));
  (* Lane 97: equal amounts both count — 20 + 20 = 40 accepts. *)
  assert_bool "claim +equal payouts"
    (eval
       (fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
          ~outputs:[ "ben", 20; "ben", 20 ] ~lower:1000 ()));
  assert_bool "claim −early validity"
    (not
       (eval
          (fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:999 ())));
  (* Cancel Constr 1 []: custodian signed. *)
  assert_bool "cancel +"
    (eval
       (fc05_context ~redeemer:cancel_redeemer ~signatories:[ "cust" ]
          ~outputs:[ "other", 9 ] ~lower:0 ()));
  assert_bool "cancel −wrong signer"
    (not
       (eval
          (fc05_context ~redeemer:cancel_redeemer ~signatories:[ "ben" ]
             ~outputs:[] ~lower:0 ())));
  (* Unknown Constr tags reject — the dispatch is fail-closed. *)
  assert_bool "unknown Constr 7 rejects"
    (not
       (eval
          (fc05_context ~redeemer:unknown_redeemer ~signatories:[ "ben" ]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ())));
  assert_bool "claim wrong arity rejects"
    (not
       (eval
          (fc05_context ~redeemer:(U.Constr (Z.zero, [ U.I Z.zero ]))
             ~signatories:[ "ben" ]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ())));
  (* Malformed redeemer / context reject at the shape gates. *)
  let claim_ok =
    fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
      ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ()
  in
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
  (* Constr-tag comparisons are present on chain; no teaching keys baked in. *)
  let lower = String.lowercase_ascii arts.uplc_text in
  assert_bool "tag comparisons present"
    (count lower "(builtin equalsinteger)" >= 2);
  assert_bool "no baked teaching ben"
    (not (contains arts.uplc_text "62656e"));
  assert_bool "no baked teaching cust"
    (not (contains arts.uplc_text "63757374"))

(** {1 FC06 combined Constr dispatch + split claim/refund stems} *)

let test_fc06_dispatch_vectors _ =
  let arts, _ = compile_file fc06_dispatch_path in
  assert_bool "FC06 dispatch residual mode"
    (arts.residual_mode = Some Cabol_backend.Backend_artifacts.Residual);
  let seller = "seller" and buyer = "buyer" in
  let preimage = Bytes.of_string "open-sesame" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 2000 in
  let datum =
    U.Constr
      ( Z.zero,
        [ U.B (Bytes.of_string seller);
          U.B (Bytes.of_string buyer);
          U.B hashlock;
          U.I (Z.of_int deadline) ] )
  in
  let claim = U.Constr (Z.zero, [ U.B preimage ]) in
  let refund = U.Constr (Z.one, []) in
  let ctx ~redeemer ~signatories ~lower =
    let base =
      F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
        (F.Spending
           { tx_id = "tx"; out_index = 0; redeemer_int = 0;
             deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
             datum_beneficiary = "" })
    in
    base
    |> with_redeemer_and_script_info ~redeemer
         ~script_info:(spending_script_info datum)
  in
  let eval data = E.is_unit_success (E.evaluate_validator_with_data arts data) in
  assert_bool "combined claim +"
    (eval (ctx ~redeemer:claim ~signatories:[ buyer ] ~lower:0));
  assert_bool "combined refund +"
    (eval (ctx ~redeemer:refund ~signatories:[ seller ] ~lower:(deadline + 1)));
  assert_bool "combined refund equality rejects"
    (not (eval (ctx ~redeemer:refund ~signatories:[ seller ] ~lower:deadline)));
  assert_bool "combined wrong preimage rejects"
    (not
       (eval
          (ctx ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
             ~signatories:[ buyer ] ~lower:0)))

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
            (contains (diagnostic_text out) "distinct")))

let test_fc05_missing_leg_refused _ =
  with_dispatch_source (fun source ->
      let bad =
        (* Drop the fc05_cancel rule: the program still carries the dispatch
           marker, so it must be refused by the dispatch port — located, not
           silently lowered and not passed to another recognizer. *)
        replace_once
          ~needle:
            "fc05_cancel(Pkh) :- selected_cancel(Action), vault_datum(Ben, Pkh, Deadline, Minimum), tx_signatory(Pkh).\n"
          ~replacement:"" source
      in
      temp_source bad (fun path ->
          let out = refused_file path in
          assert_bool "missing leg carries CLOG-E2772"
            (contains (diagnostic_codes out) "CLOG-E2772");
          assert_bool "missing leg message names the shape"
            (contains (diagnostic_text out) "unexpected rule"
             || contains (diagnostic_text out) "four rules")))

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
        [ dispatch_path; fc06_dispatch_path; fc06_claim_path; fc06_refund_path ])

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
                (contains err "CLOG-E2773" && contains err "distinct");
              assert_bool "no wrapper Fatal error" (not (contains err "Fatal error")))))

(** {1 Lane 78: the dispatch gates honor [--unchecked=ledger-context]} *)

module CP = Cabol_common.Check_policy

let policy_off name =
  match CP.add_unchecked CP.empty_cli name with
  | Error message -> assert_failure message
  | Ok cli -> CP.merge ~cli ~source:[]

let compile_arts path policy =
  let source = read_file path in
  let out =
    Cabol_cardalog.Family_ports.with_policy policy (fun () ->
        Cabol_cardalog.Surface.compile ~name:path source)
  in
  match out.Compile.artifacts with
  | Some arts -> arts
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifacts: %s" path
           (String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string
                 out.Compile.diagnostics)))

(* Lane 78r3: rejection-kind pins. The named checks lower to the
   error term; a dropped structural guard lets the following builtin
   fault instead. *)
type kind = Accept | Reject_check | Reject_evaluator

let show_kind = function
  | Accept -> "accept"
  | Reject_check -> "reject/check"
  | Reject_evaluator -> "reject/evaluator"

let kind_of label = function
  | E.Success (E.VConst U.Unit) -> Accept
  | E.Failure "error term" -> Reject_check
  | E.Failure _ -> Reject_evaluator
  | E.Success _ | E.Unsupported _ ->
      assert_failure (label ^ ": unexpected evaluation outcome")

let assert_kind label expected actual =
  assert_equal ~msg:label ~printer:show_kind expected actual

(* Whole-context malformations that hit the shared gate's structural
   guards rather than a retained tag check: a non-Constr context and a
   short (2-field) context. *)
let malformed_non_constr _data = U.I Z.zero

let malformed_short_list data =
  match data with
  | U.Constr (tag, txinfo :: redeemer :: _ :: _) ->
      U.Constr (tag, [ txinfo; redeemer ])
  | _ -> assert_failure "fixture is not a 3-field ScriptContext"

(* Lane 78: the FC05 dispatch gate threads the effective policy. The
   unchecked build differs from the checked build; the valid claim
   accepts on both; a context-tag mutation the checked gate rejects
   accepts with ledger-context off (the envelope check is dropped) while
   user-data verdicts stay put. *)
let test_fc05_dispatch_unchecked_ledger_context _ =
  let checked = compile_arts dispatch_path CP.all_on in
  let unchecked = compile_arts dispatch_path (policy_off "ledger-context") in
  assert_bool "unchecked ledger-context changes FC05 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let claim_ok =
    fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
      ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ()
  in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  (* The dropped envelope check faults instead of naming the check: the
     verdict stays reject, only the kind moves. *)
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects unknown redeemer"
    (not
       (eval_unchecked
          (fc05_context ~redeemer:unknown_redeemer ~signatories:[ "ben" ]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ())))

(* Lane 78: same contract for the FC06 dispatch gate. *)
let test_fc06_dispatch_unchecked_ledger_context _ =
  let checked = compile_arts fc06_dispatch_path CP.all_on in
  let unchecked = compile_arts fc06_dispatch_path (policy_off "ledger-context") in
  assert_bool "unchecked ledger-context changes FC06 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let seller = "seller" and buyer = "buyer" in
  let preimage = Bytes.of_string "open-sesame" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 2000 in
  let datum =
    U.Constr
      ( Z.zero,
        [ U.B (Bytes.of_string seller);
          U.B (Bytes.of_string buyer);
          U.B hashlock;
          U.I (Z.of_int deadline) ] )
  in
  let claim = U.Constr (Z.zero, [ U.B preimage ]) in
  let ctx ~redeemer ~signatories ~lower =
    let base =
      F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
        (F.Spending
           { tx_id = "tx"; out_index = 0; redeemer_int = 0;
             deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
             datum_beneficiary = "" })
    in
    base
    |> with_redeemer_and_script_info ~redeemer
         ~script_info:(spending_script_info datum)
  in
  let claim_ok = ctx ~redeemer:claim ~signatories:[ buyer ] ~lower:0 in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  (* The dropped envelope check faults instead of naming the check: the
     verdict stays reject, only the kind moves. *)
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects wrong preimage"
    (not
       (eval_unchecked
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
             ~signatories:[ buyer ] ~lower:0)))

(* Lane 78r2 B2: the dispatch gate honours fault-guards. The
   unchecked build differs from the checked build; the valid leg
   accepts on both; a malformed shape still rejects (the dropped
   named guard becomes a builtin fault, so only the kind moves). *)
let test_fc05_dispatch_unchecked_fault_guards _ =
  let checked = compile_arts dispatch_path CP.all_on in
  let unchecked = compile_arts dispatch_path (policy_off "fault-guards") in
  assert_bool "unchecked fault-guards changes FC05 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let claim_ok =
    fc05_context ~redeemer:claim_redeemer ~signatories:[ "ben" ]
      ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ()
  in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects unknown redeemer"
    (not
       (eval_unchecked
          (fc05_context ~redeemer:unknown_redeemer ~signatories:[ "ben" ]
             ~outputs:[ "ben", 20; "ben", 25 ] ~lower:1000 ())));
  (* Lane 78r3: pin the rejection kind. The outer-tag case above still
     hits a retained tag check, so these whole-context malformations
     exercise the dropped guards instead. *)
  let kind_checked data =
    kind_of "fc05-fault-off" (E.evaluate_validator_with_data checked data)
  in
  let kind_unchecked data =
    kind_of "fc05-fault-off" (E.evaluate_validator_with_data unchecked data)
  in
  assert_kind "checked rejects non-constr by named check" Reject_check
    (kind_checked (malformed_non_constr claim_ok));
  assert_kind "unchecked rejects non-constr by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_non_constr claim_ok));
  assert_kind "checked rejects short list by named check" Reject_check
    (kind_checked (malformed_short_list claim_ok));
  assert_kind "unchecked rejects short list by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_short_list claim_ok))

(* Lane 78r2 B2: same contract for the FC06 dispatch gate. *)
let test_fc06_dispatch_unchecked_fault_guards _ =
  let checked = compile_arts fc06_dispatch_path CP.all_on in
  let unchecked = compile_arts fc06_dispatch_path (policy_off "fault-guards") in
  assert_bool "unchecked fault-guards changes FC06 dispatch UPLC"
    (checked.uplc_text <> unchecked.uplc_text);
  let seller = "seller" and buyer = "buyer" in
  let preimage = Bytes.of_string "open-sesame" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let deadline = 2000 in
  let datum =
    U.Constr
      ( Z.zero,
        [ U.B (Bytes.of_string seller);
          U.B (Bytes.of_string buyer);
          U.B hashlock;
          U.I (Z.of_int deadline) ] )
  in
  let claim = U.Constr (Z.zero, [ U.B preimage ]) in
  let ctx ~redeemer ~signatories ~lower =
    let base =
      F.to_script_context_data ~signatories ~output_addrs:[] ~validity_lower:lower
        (F.Spending
           { tx_id = "tx"; out_index = 0; redeemer_int = 0;
             deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
             datum_beneficiary = "" })
    in
    base
    |> with_redeemer_and_script_info ~redeemer
         ~script_info:(spending_script_info datum)
  in
  let claim_ok = ctx ~redeemer:claim ~signatories:[ buyer ] ~lower:0 in
  let eval_checked data =
    E.is_unit_success (E.evaluate_validator_with_data checked data)
  in
  let eval_unchecked data =
    E.is_unit_success (E.evaluate_validator_with_data unchecked data)
  in
  assert_bool "checked claim accepts" (eval_checked claim_ok);
  assert_bool "unchecked claim accepts" (eval_unchecked claim_ok);
  assert_bool "checked rejects bad context tag"
    (not (eval_checked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects bad context tag"
    (not (eval_unchecked (malformed_outer_tag claim_ok)));
  assert_bool "unchecked still rejects wrong preimage"
    (not
       (eval_unchecked
          (ctx
             ~redeemer:(U.Constr (Z.zero, [ U.B (Bytes.of_string "guess") ]))
             ~signatories:[ buyer ] ~lower:0)));
  (* Lane 78r3: pin the rejection kind. The outer-tag case above still
     hits a retained tag check, so these whole-context malformations
     exercise the dropped guards instead. *)
  let kind_checked data =
    kind_of "fc06-fault-off" (E.evaluate_validator_with_data checked data)
  in
  let kind_unchecked data =
    kind_of "fc06-fault-off" (E.evaluate_validator_with_data unchecked data)
  in
  assert_kind "checked rejects non-constr by named check" Reject_check
    (kind_checked (malformed_non_constr claim_ok));
  assert_kind "unchecked rejects non-constr by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_non_constr claim_ok));
  assert_kind "checked rejects short list by named check" Reject_check
    (kind_checked (malformed_short_list claim_ok));
  assert_kind "unchecked rejects short list by builtin fault" Reject_evaluator
    (kind_unchecked (malformed_short_list claim_ok))

let suite =
  "fc05_fc06_family" >::: [
    "fc05 dispatch vectors" >:: test_fc05_dispatch_vectors;
    "fc05 dispatch artifact" >:: test_fc05_dispatch_artifact;
    "fc06 dispatch vectors" >:: test_fc06_dispatch_vectors;
    "fc06 claim vectors" >:: test_fc06_claim_vectors;
    "fc06 refund vectors" >:: test_fc06_refund_vectors;
    "fc05 equal tags refused" >:: test_fc05_equal_tags_refused;
    "fc05 missing leg refused" >:: test_fc05_missing_leg_refused;
    "fc06 bad digest refused" >:: test_fc06_bad_digest_refused;
    "fc05 dispatch honors unchecked ledger-context"
    >:: test_fc05_dispatch_unchecked_ledger_context;
    "fc06 dispatch honors unchecked ledger-context"
    >:: test_fc06_dispatch_unchecked_ledger_context;
    "fc05 dispatch honors unchecked fault-guards"
    >:: test_fc05_dispatch_unchecked_fault_guards;
    "fc06 dispatch honors unchecked fault-guards"
    >:: test_fc06_dispatch_unchecked_fault_guards;
    "cli compiles family ports" >:: test_cli_compiles_family_ports;
    "cli refuses malformed port" >:: test_cli_refuses_malformed_port ]

let () = run_test_tt_main suite
