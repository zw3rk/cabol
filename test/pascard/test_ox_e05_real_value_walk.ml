(** OX-E05 — PasCard real Plutus V3 nested-Map Value walk.

    Compiles the shipped [compile_residual_project_output_lovelace] path once
    and reuses that retained artifact across Map_ada accept, quantity /
    policy / token opposite verdicts, malformed Map shapes, and the old
    [Teaching_constr] fail-closed negative. Tests call only shipped
    compile/evaluate entry points. *)

open OUnit2

module Pascard = Cabol_pascard.Pascard
module Eval_reference = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let assert_unit ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected unit success; got %s" msg
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_unit_success ev)

let assert_failure_outcome ~msg ev =
  assert_bool
    (Printf.sprintf "%s: expected Failure; got %s" msg
       (Eval_reference.string_of_outcome ev))
    (Eval_reference.is_failure ev)

(** Rebuild SC→TxInfo outputs, replacing each TxOut Value (field 1) with [f i]. *)
let map_output_values (f : int -> U.data) (ctx : U.data) : U.data =
  let swap_txout i (o : U.data) : U.data =
    match o with
    | U.Constr (tag, addr :: _ :: rest) -> U.Constr (tag, addr :: f i :: rest)
    | _ -> assert_failure "ox-e05: TxOut not Constr[addr; Value; …]"
  in
  let swap_outputs (field : U.data) : U.data =
    match field with
    | U.DataList outs -> U.DataList (List.mapi swap_txout outs)
    | _ -> assert_failure "ox-e05: outputs not DataList"
  in
  match ctx with
  | U.Constr (sc_tag, txinfo :: sc_rest) -> (
      match txinfo with
      | U.Constr (ti_tag, fields) ->
          let fields =
            List.mapi
              (fun i field -> if i = 2 then swap_outputs field else field)
              fields
          in
          U.Constr (sc_tag, U.Constr (ti_tag, fields) :: sc_rest)
      | _ -> assert_failure "ox-e05: TxInfo not Constr")
  | _ -> assert_failure "ox-e05: ScriptContext not Constr"

let compile_retained_artifact () =
  let out = Pascard_fixtures.compile_residual_project_output_lovelace () in
  match out.artifacts with
  | None ->
      let diags =
        String.concat "; "
          (List.map Cabol_backend.Diagnostic.to_string out.diagnostics)
      in
      assert_failure ("OX-E05 compile: expected artifacts; diags=[" ^ diags ^ "]")
  | Some arts ->
      assert_bool "OX-E05: uplc non-empty" (String.length arts.uplc_text > 0);
      List.iter
        (fun b ->
          assert_bool
            (Printf.sprintf "OX-E05 UPLC must mention %s (real Map walk)" b)
            (let n = String.length arts.uplc_text and m = String.length b in
             let rec scan i =
               i + m <= n
               && (String.sub arts.uplc_text i m = b || scan (i + 1))
             in
             scan 0))
        [
          "unMapData";
          "unBData";
          "equalsByteString";
          "unIData";
          "unListData";
          "unConstrData";
        ];
      (* Teaching Constr Value decode must be gone from the Value subgraph:
         the residual still uses unConstrData for SC/TxInfo/TxOut, but must
         not decode Value via Constr-only lovelace head after unMapData. *)
      arts

(** Same retained artifact: Map_ada positive, quantity/policy/token flips,
    malformed Map, and Teaching_constr fail-closed. *)
let test_ox_e05_same_artifact_real_value_walk _ =
  let arts = compile_retained_artifact () in
  let fx_ok = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
  let fx_qty = Cabol_kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let base_ctx = Cabol_kernel.Sc_fixture.to_script_context_data fx_ok in
  (* Positive: default chain-shaped Map CurrencySymbol→TokenName→Integer. *)
  let ev_ok =
    Eval_reference.evaluate_validator_with_data arts
      (Cabol_kernel.Sc_fixture.to_script_context_data fx_ok)
  in
  assert_unit ~msg:"OX-E05 Map_ada accept (have=10, need=5)" ev_ok;
  (* Quantity opposite: same walk, under-funded head output. *)
  let ev_qty =
    Eval_reference.evaluate_validator_with_data arts
      (Cabol_kernel.Sc_fixture.to_script_context_data fx_qty)
  in
  assert_failure_outcome ~msg:"OX-E05 quantity opposite (have=3 < need=5)"
    ev_qty;
  (* Policy opposite: quantity lives only under a foreign CurrencySymbol. *)
  let foreign_policy_value =
    Cabol_kernel.Sc_fixture.data_mint_value
      [ ("policyA", [ ("", 10) ]) ]
  in
  let ev_policy =
    Eval_reference.evaluate_validator_with_data arts
      (map_output_values (fun _ -> foreign_policy_value) base_ctx)
  in
  assert_failure_outcome
    ~msg:"OX-E05 policy opposite (qty under foreign CS, Ada=0)" ev_policy;
  (* Token opposite: empty CS, but quantity under a non-empty TokenName. *)
  let foreign_token_value =
    Cabol_kernel.Sc_fixture.data_mint_value [ ("", [ ("tokenX", 10) ]) ]
  in
  let ev_token =
    Eval_reference.evaluate_validator_with_data arts
      (map_output_values (fun _ -> foreign_token_value) base_ctx)
  in
  assert_failure_outcome
    ~msg:"OX-E05 token opposite (qty under foreign TN, Ada=0)" ev_token;
  (* Multi-asset still accepts when Ada lovelace is present and sufficient. *)
  let multi_ok =
    Cabol_kernel.Sc_fixture.data_mint_value
      [ ("policyA", [ ("tokenA", 99) ]); ("", [ ("tokenX", 3); ("", 7) ]) ]
  in
  let ev_multi_ok =
    Eval_reference.evaluate_validator_with_data arts
      (map_output_values (fun _ -> multi_ok) base_ctx)
  in
  assert_unit ~msg:"OX-E05 multi-asset Ada=7 ≥ need=5 accepts" ev_multi_ok;
  let multi_bad =
    Cabol_kernel.Sc_fixture.data_mint_value
      [ ("policyA", [ ("tokenA", 99) ]); ("", [ ("tokenX", 3); ("", 3) ]) ]
  in
  let ev_multi_bad =
    Eval_reference.evaluate_validator_with_data arts
      (map_output_values (fun _ -> multi_bad) base_ctx)
  in
  assert_failure_outcome ~msg:"OX-E05 multi-asset Ada=3 < need=5 rejects"
    ev_multi_bad;
  (* Malformed Map: Ada CurrencySymbol maps to Integer, not Map TokenName. *)
  let malformed_inner =
    U.Map [ (U.B (Bytes.of_string ""), U.I (Z.of_int 10)) ]
  in
  let ev_malformed_inner =
    Eval_reference.evaluate_validator_with_data arts
      (map_output_values (fun _ -> malformed_inner) base_ctx)
  in
  assert_failure_outcome
    ~msg:"OX-E05 malformed Map (Ada value is Integer, not inner Map)"
    ev_malformed_inner;
  (* Malformed Map: non-bytes CurrencySymbol key. *)
  let malformed_key =
    U.Map
      [
        ( U.I Z.zero,
          U.Map [ (U.B (Bytes.of_string ""), U.I (Z.of_int 10)) ] );
      ]
  in
  let ev_malformed_key =
    Eval_reference.evaluate_validator_with_data arts
      (map_output_values (fun _ -> malformed_key) base_ctx)
  in
  assert_failure_outcome
    ~msg:"OX-E05 malformed Map (non-bytes CurrencySymbol key)" ev_malformed_key;
  (* Old teaching Constr 0 [I lovelace] must fail closed (not accept). *)
  let ev_teaching =
    Eval_reference.evaluate_validator_with_data arts
      (Cabol_kernel.Sc_fixture.to_script_context_data
         ~value_encoding:Teaching_constr fx_ok)
  in
  assert_failure_outcome
    ~msg:"OX-E05 Teaching_constr fail-closed (legacy Constr Value)" ev_teaching

let suite =
  "OX-E05 real Value walk"
  >::: [
         "same retained artifact: Map_ada + quantity/policy/token + \
          malformed + Teaching_constr"
         >:: test_ox_e05_same_artifact_real_value_walk;
       ]

let () = run_test_tt_main suite
