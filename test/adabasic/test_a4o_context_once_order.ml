(* Cost experiment adabasic-context-once-no-fc07: rejection-order regression.

   F1: the baseline unwraps every declared datum field before its first
   context decode, so a wrong-kind datum field crossed with a malformed
   TxInfo must fault in the datum unwrap (evaluator fault), not in the
   TxInfo tag/arity guard (explicit check).
   F2: FC06 Claim writes REQUIRE SHA2_256_EQ before REQUIRE
   TRANSACTION_SIGNED_BY, so a bad preimage crossed with malformed
   signatories must stop at the hashlock check, before any signatory
   list decode runs. *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let env name =
  match Sys.getenv_opt name with
  | Some value -> value
  | None -> assert_failure (name ^ " is not set")

let fc01_claim_path = env "ADABASIC_A4O_FC01_CLAIM"
let fc05_port_path = env "ADABASIC_A4O_FC05_PORT"
let fc06_port_path = env "ADABASIC_A4O_FC06_PORT"

let read_file path = In_channel.with_open_text path In_channel.input_all

let data_i n = U.I (Z.of_int n)
let data_b bytes = U.B bytes
let data_constr tag fields = U.Constr (Z.of_int tag, fields)

(* Family portfolio credentials: sha256("c32.credential:" ^ name)[:28]. *)
let family_cred name =
  let digest =
    Digestif.SHA256.to_raw_string
      (Digestif.SHA256.digest_string ("c32.credential:" ^ name))
  in
  String.sub digest 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ data_b (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let output ~pkh ~lovelace =
  Cabol_kernel.Sc_fixture.data_teaching_txout ~address:pkh ~lovelace ()

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let script_context ~redeemer ~datum ~outputs ~signatories ~lower =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "a4o-order-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let rec replace_at list index value =
  match list, index with
  | _ :: rest, 0 -> value :: rest
  | head :: rest, n -> head :: replace_at rest (n - 1) value
  | [], _ -> assert_failure "replace_at: index out of range"

let map_txinfo f = function
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) ->
      U.Constr (tag, [ f txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected 3-field ScriptContext"

let map_datum f = function
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match script_info with
      | U.Constr (si_tag, [ txoutref; maybe ]) -> (
          match maybe with
          | U.Constr (m_tag, [ datum ]) ->
              U.Constr
                (tag, [ txinfo; redeemer;
                        U.Constr (si_tag, [ txoutref;
                                            U.Constr (m_tag, [ f datum ]) ]) ])
          | _ -> assert_failure "expected Maybe datum")
      | _ -> assert_failure "expected ScriptInfo")
  | _ -> assert_failure "expected 3-field ScriptContext"

let with_datum_field ctx index value =
  map_datum
    (function
      | U.Constr (tag, fields) -> U.Constr (tag, replace_at fields index value)
      | _ -> assert_failure "expected Constr datum")
    ctx

let with_txinfo_tag ctx tag =
  map_txinfo
    (function
      | U.Constr (_, fields) -> U.Constr (Z.of_int tag, fields)
      | _ -> assert_failure "expected Constr TxInfo")
    ctx

let with_signatories ctx value =
  map_txinfo
    (function
      | U.Constr (tag, fields) ->
          U.Constr (tag, replace_at fields P.TxInfo.signatories value)
      | _ -> assert_failure "expected Constr TxInfo")
    ctx

let arts_of label path =
  let out = Surface.parse_and_compile (read_file path) in
  match out.Compile.artifacts with
  | None ->
      assert_failure
        (Printf.sprintf "%s: no artifacts: %s" label
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))
  | Some a -> a

let outcome arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let expect_accept label arts ctx =
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval_reference.string_of_outcome (outcome arts ctx)))
    (Eval_reference.is_unit_success (outcome arts ctx))

(* A builtin fault (unBData/unIData/...): the datum unwrap ran first. *)
let expect_evaluator_fault label expected_msg arts ctx =
  match outcome arts ctx with
  | Eval_reference.Failure msg ->
      assert_equal ~printer:(fun s -> s) expected_msg msg
        ~msg:(Printf.sprintf "%s: wrong rejection" label)
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected evaluator fault %S, got %s" label
           expected_msg
           (Eval_reference.string_of_outcome other))

(* The explicit [error] check fired: no builtin fault preceded it. *)
let expect_check label arts ctx =
  match outcome arts ctx with
  | Eval_reference.Failure "error term" -> ()
  | Eval_reference.Failure msg ->
      assert_failure
        (Printf.sprintf
           "%s: expected explicit check, got evaluator fault %S" label msg)
  | other ->
      assert_failure
        (Printf.sprintf "%s: expected rejection, got %s" label
           (Eval_reference.string_of_outcome other))

let fc06_accept () =
  let buyer = family_cred "buyer" in
  let seller = family_cred "seller" in
  let preimage = Bytes.of_string "c32-r6-preimage" in
  let hashlock = Cabol_common.Sha256.sha256_bytes preimage in
  let datum =
    data_constr 0
      [ data_b (Bytes.of_string seller); data_b (Bytes.of_string buyer);
        data_b hashlock; data_i 1000 ]
  in
  let ctx =
    script_context
      ~redeemer:(data_constr 0 [ data_b preimage ])
      ~datum ~outputs:[] ~signatories:[ buyer ] ~lower:0
  in
  (ctx, preimage)

let fc05_claim_accept () =
  let ben = family_cred "ben" in
  let cust = family_cred "cust" in
  let datum =
    data_constr 0
      [ data_b (Bytes.of_string ben); data_b (Bytes.of_string cust);
        data_i 1000; data_i 40 ]
  in
  let ctx =
    script_context ~redeemer:(data_constr 0 []) ~datum
      ~outputs:[ output ~pkh:ben ~lovelace:40 ]
      ~signatories:[ ben ] ~lower:1000
  in
  ctx

let fc01_claim_accept () =
  let ben = family_cred "ben" in
  let datum =
    data_constr 0 [ data_b (Bytes.of_string ben); data_i 1000 ]
  in
  script_context ~redeemer:(data_constr 0 []) ~datum ~outputs:[]
    ~signatories:[ ben ] ~lower:1000

(* F1: wrong-kind last datum field (int read as bytes) plus wrong TxInfo
   tag. Baseline order faults in the datum unwrap first. *)
let test_f1_fc06_claim _ =
  let a = arts_of "FC06 port" fc06_port_path in
  let ctx, _ = fc06_accept () in
  expect_accept "fc06/accept" a ctx;
  expect_evaluator_fault "fc06/dual datum+txinfo" "unIData: expected I Data" a
    (with_txinfo_tag (with_datum_field ctx 3 (data_b (Bytes.of_string "x"))) 1);
  (* Single-invalid controls keep their corners. *)
  expect_evaluator_fault "fc06/datum-only" "unIData: expected I Data" a
    (with_datum_field ctx 3 (data_b (Bytes.of_string "x")));
  expect_check "fc06/txinfo-only" a (with_txinfo_tag ctx 1)

let test_f1_fc05_claim _ =
  let a = arts_of "FC05 port" fc05_port_path in
  let ctx = fc05_claim_accept () in
  expect_accept "fc05/accept" a ctx;
  expect_evaluator_fault "fc05/dual datum+txinfo" "unIData: expected I Data" a
    (with_txinfo_tag (with_datum_field ctx 3 (data_b (Bytes.of_string "x"))) 1);
  expect_evaluator_fault "fc05/datum-only" "unIData: expected I Data" a
    (with_datum_field ctx 3 (data_b (Bytes.of_string "x")));
  expect_check "fc05/txinfo-only" a (with_txinfo_tag ctx 1)

let test_f1_fc01_claim _ =
  let a = arts_of "FC01 claim" fc01_claim_path in
  let ctx = fc01_claim_accept () in
  expect_accept "fc01/accept" a ctx;
  expect_evaluator_fault "fc01/dual datum+txinfo" "unIData: expected I Data" a
    (with_txinfo_tag (with_datum_field ctx 1 (data_b (Bytes.of_string "x"))) 1);
  expect_evaluator_fault "fc01/datum-only" "unIData: expected I Data" a
    (with_datum_field ctx 1 (data_b (Bytes.of_string "x")));
  expect_check "fc01/txinfo-only" a (with_txinfo_tag ctx 1)

(* F2: bad preimage plus malformed signatories. The source runs the
   hashlock REQUIRE first, so the explicit check must fire before any
   signatory list decode. *)
let test_f2_fc06_claim _ =
  let a = arts_of "FC06 port" fc06_port_path in
  let ctx, _ = fc06_accept () in
  (* Rebuild only the redeemer on the untouched accept context. *)
  let with_bad_preimage base =
    match base with
    | U.Constr (tag, [ txinfo; _; script_info ]) ->
        U.Constr
          (tag,
           [ txinfo; data_constr 0 [ data_b (Bytes.of_string "guess") ];
             script_info ])
    | _ -> assert_failure "expected 3-field ScriptContext"
  in
  let bad = with_bad_preimage ctx in
  expect_check "fc06/bad-preimage-only" a bad;
  expect_check "fc06/bad-preimage+int-signatories" a
    (with_signatories bad (data_i 0));
  expect_check "fc06/bad-preimage+list-signatories" a
    (with_signatories bad (U.DataList [ data_i 0 ]))

let suite =
  "a4o-context-once-order" >::: [
    "f1_fc06_claim" >:: test_f1_fc06_claim;
    "f1_fc05_claim" >:: test_f1_fc05_claim;
    "f1_fc01_claim" >:: test_f1_fc01_claim;
    "f2_fc06_claim" >:: test_f2_fc06_claim;
  ]

let () = run_test_tt_main suite
