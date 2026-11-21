(** G6 (lane 91): `Left = Right` equality goals on the locked route.

    The locked schema gains the `=` goal over one nominal type (bytes,
    integers) plus Data-carried bytes tested against a bytes side: the
    Data side unwraps with unBData first, faulting fail-closed on
    non-bytes Data — the same fault the older route raises (G1:
    straight unBData, no kind probe). One side may be an unbound
    variable, which the goal binds (Out discipline); two unbound sides
    are E3009. Cross-nominal bytes (a string against a key) are E3010
    (FAM-2: a quoted string is not a key literal; nominal casts are
    program-level primitives, G7). Two opaque Data sides are E3010
    (structural Data equality has no older-route twin). Atoms defer to
    the lowerer (E3103, as in G5).

    Cells: locked bytes test/bind, mixed Data/bytes test, and integer
    tag test at default and -O1 through the pinned pluc binary; the
    pre-rewrite FC02 port (inlined below, byte-identical) as the
    bytes/mixed older-route twin and the enrolled FC06 dispatch
    (claim leg held good, tag varied) as the integer twin, all with
    identical verdicts; every locked reject carries its kind pin (N9:
    `=` misses fire the script error term, the Constr unwrap faults);
    E3009/E3010/E3103/CLOG-LC2-E-PARSE refusals. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture
module E = Cabol_backend.Eval_reference
module Pluc = Cabol_backend.Pluc_process
module LL = Cabol_cardalog.Locked_lower
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts

let constr tag fields = U.Constr (Z.of_int tag, fields)
let bytes text = U.B (Bytes.of_string text)

let message = "Hello, World!"

let owner_key_hex = "0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898"

let owner_key =
  Bytes.init (String.length owner_key_hex / 2) (fun i ->
      Char.chr (int_of_string ("0x" ^ String.sub owner_key_hex (i * 2) 2)))
  |> Bytes.to_string

let base_ctx =
  F.to_script_context_data ~signatories:[ owner_key ]
    (F.Spending
       {
         tx_id = "tx";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "cust";
       })

let with_redeemer redeemer = function
  | U.Constr (tag, [ txinfo; _; info ]) -> U.Constr (tag, [ txinfo; redeemer; info ])
  | _ -> failwith "script context shape"

let hello_ctx = with_redeemer (bytes message) base_ctx
let goodbye_ctx = with_redeemer (bytes "Goodbye, World!") base_ctx
let constr_redeemer_ctx = with_redeemer (constr 0 [ bytes message ]) base_ctx
let tag0_ctx = with_redeemer (constr 0 []) base_ctx
let tag1_ctx = with_redeemer (constr 1 []) base_ctx

let contains_sub ~sub text =
  let rec find idx =
    idx + String.length sub <= String.length text
    && (String.sub text idx (String.length sub) = sub || find (idx + 1))
  in
  find 0

let pluc_run ~label program data =
  assert_bool (label ^ ": pluc is required")
    (Sys.command "command -v pluc >/dev/null 2>&1" = 0);
  match
    Pluc.with_temp_files ~prefix:"clog_equal_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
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

(* N9 (lane 91 r7): an `=` miss fires the script error term
   (fail-closed; probed: bytes/bind/mixed/int misses all evaluate the
   error term, exit 6). A builtin fault never carries the error term.
   The older-route twins keep verdict-level pins. *)
let assert_check ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected the script error term, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && contains_sub ~sub:"Encountered error term" output
    && not (contains_sub ~sub:"Type mismatch:" output))

(* A builtin fault (unBData on a Constr redeemer): non-zero exit, no
   unit, and no script error term — the same fault the older route
   raises on the same input (G1: straight unBData, no kind probe).
   The fault marker is positive: pluc names the failing builtin
   (`Type mismatch:`) or the evaluation failure (`Evaluation error:`). *)
let assert_fault ~label program data =
  let result = pluc_run ~label program data in
  let output = pluc_blob result in
  assert_bool
    (Printf.sprintf "%s: expected an evaluator fault, output %s" label
       (String.escaped output))
    (result.Pluc.status <> Pluc.Exited 0
    && not (contains_sub ~sub:"(con unit ())" output)
    && not (contains_sub ~sub:"Encountered error term" output)
    && (contains_sub ~sub:"Type mismatch:" output
       || contains_sub ~sub:"Evaluation error:" output))

let header =
  {|:- module(equal_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).

owner(pkh('|} ^ owner_key_hex ^ {|')).
|}

let locked_bytes_source =
  header
  ^ {|go(script_context(Tx, R, spending_script(_, _))) :-
    tx_signer(Tx, Key),
    owner(Key),
    redeemer_as_bytes(R, Msg),
    Msg = "Hello, World!".
|}

let locked_bind_source =
  header
  ^ {|go(script_context(Tx, R, spending_script(_, _))) :-
    tx_signer(Tx, Key),
    owner(Key),
    Msg = "Hello, World!",
    redeemer_as_bytes(R, Msg).
|}

let locked_mixed_source =
  header
  ^ {|go(script_context(_, R, spending_script(_, _))) :-
    R = "Hello, World!".
|}

let locked_int_source =
  header
  ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_constr_tag(R, Tag),
    Tag = 0.
|}

let compile_locked ?(level = None) ~label source =
  match LL.compile_with ?requested_optimization:level ~filename:"<locked-equal>" source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: locked compile refused %s: %s" label error.LL.code
           error.LL.message)
  | Ok lowered -> (
      match lowered.LL.outcome.Compile.artifacts with
      | Some arts -> arts.Arts.uplc_text
      | None -> assert_failure (label ^ ": locked lowering produced no artifacts"))

let test_bytes_accept_default _ =
  assert_accept ~label:"locked bytes test accept default"
    (compile_locked ~label:"default" locked_bytes_source)
    hello_ctx

let test_bytes_accept_o1 _ =
  assert_accept ~label:"locked bytes test accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_bytes_source)
    hello_ctx

let test_bytes_reject_default _ =
  assert_check ~label:"locked bytes test wrong message rejects default"
    (compile_locked ~label:"default" locked_bytes_source)
    goodbye_ctx

let test_bytes_reject_o1 _ =
  assert_check ~label:"locked bytes test wrong message rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_bytes_source)
    goodbye_ctx

let test_bind_accept_default _ =
  assert_accept ~label:"locked bytes bind accept default"
    (compile_locked ~label:"default" locked_bind_source)
    hello_ctx

let test_bind_accept_o1 _ =
  assert_accept ~label:"locked bytes bind accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_bind_source)
    hello_ctx

let test_bind_reject_default _ =
  assert_check ~label:"locked bytes bind wrong message rejects default"
    (compile_locked ~label:"default" locked_bind_source)
    goodbye_ctx

let test_bind_reject_o1 _ =
  assert_check ~label:"locked bytes bind wrong message rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_bind_source)
    goodbye_ctx

let test_mixed_accept_default _ =
  assert_accept ~label:"locked mixed Data/bytes accept default"
    (compile_locked ~label:"default" locked_mixed_source)
    hello_ctx

let test_mixed_accept_o1 _ =
  assert_accept ~label:"locked mixed Data/bytes accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_mixed_source)
    hello_ctx

let test_mixed_reject_default _ =
  assert_check ~label:"locked mixed Data/bytes mismatch rejects default"
    (compile_locked ~label:"default" locked_mixed_source)
    goodbye_ctx

let test_mixed_reject_o1 _ =
  assert_check ~label:"locked mixed Data/bytes mismatch rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_mixed_source)
    goodbye_ctx

let test_mixed_constr_fault_default _ =
  assert_fault ~label:"locked mixed Constr redeemer faults default"
    (compile_locked ~label:"default" locked_mixed_source)
    constr_redeemer_ctx

let test_mixed_constr_fault_o1 _ =
  assert_fault ~label:"locked mixed Constr redeemer faults O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_mixed_source)
    constr_redeemer_ctx

let test_int_accept_default _ =
  assert_accept ~label:"locked int tag accept default"
    (compile_locked ~label:"default" locked_int_source)
    tag0_ctx

let test_int_accept_o1 _ =
  assert_accept ~label:"locked int tag accept O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_int_source)
    tag0_ctx

let test_int_reject_default _ =
  assert_check ~label:"locked int tag mismatch rejects default"
    (compile_locked ~label:"default" locked_int_source)
    tag1_ctx

let test_int_reject_o1 _ =
  assert_check ~label:"locked int tag mismatch rejects O1"
    (compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
       locked_int_source)
    tag1_ctx

let test_embeds_equality _ =
  let uplc = compile_locked ~label:"default" locked_bytes_source in
  assert_bool "default UPLC tests bytes equality"
    (contains_sub ~sub:"equalsByteString" uplc);
  let uplc_o1 =
    compile_locked ~level:(Some Cabol_common.Optimization_level.O1) ~label:"o1"
      locked_bytes_source
  in
  assert_bool "O1 UPLC tests bytes equality"
    (contains_sub ~sub:"equalsByteString" uplc_o1)

let test_embeds_unwrap _ =
  let uplc = compile_locked ~label:"default" locked_mixed_source in
  assert_bool "default mixed UPLC unwraps Data with unBData"
    (contains_sub ~sub:"unBData" uplc);
  assert_bool "default mixed UPLC tests bytes equality"
    (contains_sub ~sub:"equalsByteString" uplc)

let test_embeds_int_equality _ =
  let uplc = compile_locked ~label:"default" locked_int_source in
  assert_bool "default UPLC tests integer equality"
    (contains_sub ~sub:"equalsInteger" uplc)

(** {1 Older-route twins} *)

(* The shipped FC02 port.clog is a locked module since the FAM-1
   Item-4 rewrite; the bytes/mixed twin cells run on this
   byte-identical pre-rewrite program (md5
   d87e63ec3fbae9c6429c0a15b7efdb4d) on the older public route until
   parity. *)
let legacy_fc02_port =
  "% FC02 hello-owner — typed owner 56-hex fact, then a variable Horn rule.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_message(string::out) is semidet.\n"
  ^ "pred owner(payment_key_hash::in) is semidet.\n"
  ^ "pred hello_owner(payment_key_hash::out) is semidet.\n" ^ "\n"
  ^ "owner(\"0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898\").\n"
  ^ "\n"
  ^ "hello_owner(Key) :- owner(Key), tx_signatory(Key), \
     tx_redeemer_message(\"Hello, World!\").\n"

let compile_older ~label source =
  match Cabol_cardalog.Surface.compile ~name:label source with
  | out -> (
      match out.Compile.artifacts with
      | Some arts -> arts
      | None ->
          assert_failure
            (label ^ ": older route refused: "
            ^ String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string out.Compile.diagnostics)))

let twin_ctx ~signatories ~redeemer =
  with_redeemer redeemer
    (F.to_script_context_data ~signatories ~validity_lower:0 ~output_addrs:[]
       (F.Spending
          {
            tx_id = "tx";
            out_index = 0;
            redeemer_int = 0;
            deadline_posix_ms = 0;
            lovelace_have = 0;
            lovelace_need = 0;
            datum_beneficiary = "cust";
          }))

(* The bytes/mixed twin is the pre-rewrite FC02 port (inlined above): the older
   `tx_redeemer_message("Hello, World!")` literal match decides the
   same verdicts the locked `=` tests decide. *)
let test_twin_bytes_accept _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 accept"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts
          (twin_ctx ~signatories:[ owner_key ] ~redeemer:(bytes message))))

let test_twin_bytes_reject _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 wrong message rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~signatories:[ owner_key ]
             ~redeemer:(bytes "Goodbye, World!"))))

let test_twin_constr_reject _ =
  let arts = compile_older ~label:"twin" legacy_fc02_port in
  assert_bool "older twin FC02 Constr redeemer rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_ctx ~signatories:[ owner_key ]
             ~redeemer:(constr 0 [ bytes message ]))))

(* The shipped dispatch.clog is a locked module since the FAM-1 Item-4
   rewrite; the integer twin runs on this byte-identical pre-rewrite
   program (md5 6b20d97d8b02fb33e9bab14689b80d64, verified against the
   HEAD blob) on the older public route until parity. *)
let legacy_fc06_dispatch =
  "% FC06 HTLC — one Constr claim/refund Horn program (marker: selected_claim/selected_refund).\n"
  ^ "% Redeemer: Constr 0 [preimage bytes] Claim, Constr 1 [] Refund. Spending Just-datum:\n"
  ^ "% Constr 0 [seller bytes, buyer bytes, hashlock bytes, deadline int].\n"
  ^ "% Claim: sha2_256(preimage)=hashlock and buyer signed. Refund: lower > deadline and seller signed.\n"
  ^ "pred tx_signatory(payment_key_hash::out) is nondet.\n"
  ^ "pred tx_redeemer_constr(integer::out) is semidet.\n"
  ^ "pred claim_tag(integer::in) is semidet.\n"
  ^ "pred refund_tag(integer::in) is semidet.\n"
  ^ "pred claim_preimage(string::out) is semidet.\n"
  ^ "pred htlc_datum(payment_key_hash::out, payment_key_hash::out, string::out, integer::out) is semidet.\n"
  ^ "pred tx_validity_strict_after(integer::in) is semidet.\n"
  ^ "pred sha256_eq(string::in, string::in) is semidet.\n"
  ^ "pred selected_claim(integer::out) is semidet.\n"
  ^ "pred selected_refund(integer::out) is semidet.\n"
  ^ "pred fc06_claim(payment_key_hash::out) is semidet.\n"
  ^ "pred fc06_refund(payment_key_hash::out) is semidet.\n"
  ^ "\n"
  ^ "claim_tag(0).\n"
  ^ "refund_tag(1).\n"
  ^ "\n"
  ^ "selected_claim(Action) :- tx_redeemer_constr(Action), claim_tag(Action).\n"
  ^ "selected_refund(Action) :- tx_redeemer_constr(Action), refund_tag(Action).\n"
  ^ "fc06_claim(Buyer) :- selected_claim(Action), claim_preimage(Preimage), htlc_datum(Seller, Buyer, Hashlock, Deadline), sha256_eq(Preimage, Hashlock), tx_signatory(Buyer).\n"
  ^ "fc06_refund(Seller) :- selected_refund(Action), htlc_datum(Seller, Buyer, Hashlock, Deadline), tx_signatory(Seller), tx_validity_strict_after(Deadline).\n"

(* The integer twin is the pre-rewrite FC06 dispatch: the claim leg holds
   every row good (preimage, datum, buyer signature) and varies only
   the redeemer tag, so the `claim_tag` join decides the same verdicts
   the locked `Tag = 0` test decides. *)
let dispatch_seller = "seller"
let dispatch_buyer = "buyer"
let dispatch_preimage = Bytes.of_string "open-sesame"

let dispatch_digest = Cabol_common.Sha256.sha256_bytes dispatch_preimage
let dispatch_deadline = 2000

let dispatch_datum =
  constr 0
    [
      bytes dispatch_seller;
      bytes dispatch_buyer;
      U.B dispatch_digest;
      U.I (Z.of_int dispatch_deadline);
    ]

let spending_script_info datum =
  let open Cabol_common.Plutus_v3 in
  constr ScriptInfo.spending_tag
    [
      constr 0 [ bytes (String.make 32 't'); U.I Z.zero ];
      constr Maybe.just_tag [ datum ];
    ]

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) -> U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> failwith "script context shape"

let twin_dispatch_ctx ~redeemer =
  with_redeemer_and_script_info ~redeemer
    ~script_info:(spending_script_info dispatch_datum)
    (F.to_script_context_data ~signatories:[ dispatch_buyer ] ~output_addrs:[]
       ~validity_lower:0
       (F.Spending
          {
            tx_id = "tx";
            out_index = 0;
            redeemer_int = 0;
            deadline_posix_ms = 0;
            lovelace_have = 0;
            lovelace_need = 0;
            datum_beneficiary = "cust";
          }))

let test_twin_int_accept _ =
  let arts = compile_older ~label:"twin-int" legacy_fc06_dispatch in
  assert_bool "older twin dispatch tag accept"
    (E.is_unit_success
       (E.evaluate_validator_with_data arts
          (twin_dispatch_ctx ~redeemer:(constr 0 [ bytes (Bytes.to_string dispatch_preimage) ]))))

let test_twin_int_reject _ =
  let arts = compile_older ~label:"twin-int" legacy_fc06_dispatch in
  assert_bool "older twin dispatch tag mismatch rejects"
    (E.is_failure
       (E.evaluate_validator_with_data arts
          (twin_dispatch_ctx ~redeemer:(constr 1 []))))

(** {1 Check-time and lower-time refusals} *)

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-equal>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let test_unbound_both_refused _ =
  let source =
    header
    ^ {|go(script_context(_, _, spending_script(_, _))) :-
    X = Y.
|}
  in
  assert_equal ~msg:"both unbound" "CLOG-E3009" (refusal_code ~label:"unbound" source)

let test_wild_refused _ =
  let source =
    header
    ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    _ = Msg.
|}
  in
  assert_equal ~msg:"anonymous" "CLOG-E3009" (refusal_code ~label:"wild" source)

let test_int_vs_bytes_refused _ =
  let source =
    header
    ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_constr_tag(R, Tag),
    Tag = "Hello, World!".
|}
  in
  assert_equal ~msg:"int vs bytes" "CLOG-E3010" (refusal_code ~label:"int-bytes" source)

let test_string_vs_key_refused _ =
  let source =
    header
    ^ {|go(script_context(Tx, R, spending_script(_, _))) :-
    tx_signer(Tx, Key),
    redeemer_as_bytes(R, Msg),
    Msg = Key.
|}
  in
  assert_equal ~msg:"string vs key" "CLOG-E3010"
    (refusal_code ~label:"string-key" source)

let test_data_vs_data_refused _ =
  let source =
    header
    ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_field_value(R, 0, A),
    redeemer_field_value(R, 0, B),
    A = B.
|}
  in
  assert_equal ~msg:"data vs data" "CLOG-E3010"
    (refusal_code ~label:"data-data" source)

let test_data_vs_int_refused _ =
  let source =
    header
    ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_field_value(R, 0, A),
    A = 0.
|}
  in
  assert_equal ~msg:"data vs int" "CLOG-E3010" (refusal_code ~label:"data-int" source)

let test_atom_refused_on_lowering _ =
  let source =
    header
    ^ {|go(script_context(_, R, spending_script(_, _))) :-
    redeemer_as_bytes(R, Msg),
    Msg = meltdown.
|}
  in
  assert_equal ~msg:"atom" "CLOG-E3103" (refusal_code ~label:"atom" source)

let test_compound_refused_at_parse _ =
  let source =
    header
    ^ {|go(script_context(Tx, R, spending_script(_, _))) :-
    tx_signer(Tx, Key),
    Key = pkh('0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898').
|}
  in
  assert_equal ~msg:"compound" "CLOG-LC2-E-PARSE"
    (refusal_code ~label:"compound" source)

let suite =
  "locked-equal"
  >::: [
         "locked bytes test accept default" >:: test_bytes_accept_default;
         "locked bytes test accept O1" >:: test_bytes_accept_o1;
         "locked bytes test wrong message rejects default" >:: test_bytes_reject_default;
         "locked bytes test wrong message rejects O1" >:: test_bytes_reject_o1;
         "locked bytes bind accept default" >:: test_bind_accept_default;
         "locked bytes bind accept O1" >:: test_bind_accept_o1;
         "locked bytes bind wrong message rejects default" >:: test_bind_reject_default;
         "locked bytes bind wrong message rejects O1" >:: test_bind_reject_o1;
         "locked mixed Data/bytes accept default" >:: test_mixed_accept_default;
         "locked mixed Data/bytes accept O1" >:: test_mixed_accept_o1;
         "locked mixed Data/bytes mismatch rejects default" >:: test_mixed_reject_default;
         "locked mixed Data/bytes mismatch rejects O1" >:: test_mixed_reject_o1;
         "locked mixed Constr redeemer faults default" >:: test_mixed_constr_fault_default;
         "locked mixed Constr redeemer faults O1" >:: test_mixed_constr_fault_o1;
         "locked int tag accept default" >:: test_int_accept_default;
         "locked int tag accept O1" >:: test_int_accept_o1;
         "locked int tag mismatch rejects default" >:: test_int_reject_default;
         "locked int tag mismatch rejects O1" >:: test_int_reject_o1;
         "locked UPLC tests bytes equality" >:: test_embeds_equality;
         "locked mixed UPLC unwraps Data" >:: test_embeds_unwrap;
         "locked UPLC tests integer equality" >:: test_embeds_int_equality;
         "older twin FC02 accept" >:: test_twin_bytes_accept;
         "older twin FC02 wrong message rejects" >:: test_twin_bytes_reject;
         "older twin FC02 Constr redeemer rejects" >:: test_twin_constr_reject;
         "older twin dispatch tag accept" >:: test_twin_int_accept;
         "older twin dispatch tag mismatch rejects" >:: test_twin_int_reject;
         "both unbound refused E3009" >:: test_unbound_both_refused;
         "anonymous refused E3009" >:: test_wild_refused;
         "int vs bytes refused E3010" >:: test_int_vs_bytes_refused;
         "string vs key refused E3010" >:: test_string_vs_key_refused;
         "data vs data refused E3010" >:: test_data_vs_data_refused;
         "data vs int refused E3010" >:: test_data_vs_int_refused;
         "atom refused E3103" >:: test_atom_refused_on_lowering;
         "compound refused at parse" >:: test_compound_refused_at_parse;
       ]

let () = run_test_tt_main suite
