(** Obj-uplC Wave A checker gates: examples check clean; purpose
    gating ([self ownPolicy]/[ownScriptHash]), for-in restrictions,
    exhaustive switch, literal ranges, selector suggestions, helper
    DAG, and definite-return refusals. *)
open OUnit2
module O = Cabol_obj_uplc.Obj_uplc
module D = Cabol_backend.Diagnostic

let root =
  let rec up dir n =
    if n = 0 then Sys.getcwd ()
    else if Sys.file_exists (Filename.concat dir "dune-project") then dir
    else up (Filename.dirname dir) (n - 1)
  in
  up (Sys.getcwd ()) 8

let read_file path =
  let ic = open_in_bin path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let example_text name =
  let p1 = Filename.concat root ("examples/obj_uplc/" ^ name) in
  let p2 = Filename.concat root ("examples/hydra_doom/" ^ name) in
  if Sys.file_exists p1 then read_file p1 else read_file p2

let examples =
  [
    "vesting.m"; "escrow.m"; "mint_policy.m"; "treasury_split.m";
    "auction.m"; "payout_invariants.m";
  ]

let test_examples_check _ =
  List.iter
    (fun name ->
       let ds = O.check_diags ~path:name (example_text name) in
       assert_bool
         (name ^ " check: " ^ String.concat ";" (List.map D.to_string ds))
         (not (D.has_error ds)))
    examples

let expect_code code src =
  let ds = O.check_diags ~path:"t.m" src in
  assert_bool
    ("expected " ^ code ^ ", got "
     ^ String.concat "," (List.map (fun d -> d.D.code) ds))
    (List.exists (fun d -> String.equal d.D.code code) ds);
  ds

let skeleton ?(validator = "@validator(spending) V") head body =
  "@record VestingDatum { Pkh beneficiary; PosixTime deadline; }\n"
  ^ "@variant Act { Go = 0, Stop = 1 }\n@opaque R;\n"
  ^ validator ^ "\n@implementation V\n" ^ head ^ " {\n" ^ body
  ^ "\n}\n@end\n"

let spending_head =
  "- (Bool)validate:(VestingDatum)datum redeeming:(Act)redeemer"

let test_purpose_gating _ =
  ignore
    (expect_code "OU-E-PURP"
       (skeleton spending_head
          "  PolicyId p = [self ownPolicy];\n  return true;"));
  ignore
    (expect_code "OU-E-PURP"
       (skeleton ~validator:"@validator(minting) V"
          "- (Bool)policy:(Act)redeemer"
          "  ScriptHash h = [self ownScriptHash];\n  return true;"))

let test_for_restrictions _ =
  ignore
    (expect_code "OU-E-LOOP"
       (skeleton spending_head
          (String.concat "\n"
             [
               "  TxInfo tx = [self txInfo];";
               "  Int c = 0;";
               "  for (TxOut o in [tx outputs]) {";
               "    c = c + 1;";
               "    return true;";
               "  }";
               "  return c == 0;";
             ])));
  ignore
    (expect_code "OU-E-LOOP"
       (skeleton spending_head
          (String.concat "\n"
             [
               "  TxInfo tx = [self txInfo];";
               "  for (TxOut o in [tx outputs]) {";
               "    break;";
               "  }";
               "  return true;";
             ])))

let test_switch_rules _ =
  ignore
    (expect_code "OU-E-SWITCH"
       (skeleton spending_head
          (String.concat "\n"
             [
               "  switch (redeemer) {";
               "    case @Go:";
               "      return true;";
               "  }";
             ])));
  (* typed binder mismatch *)
  ignore
    (expect_code "OU-E-SWITCH"
       (skeleton spending_head
          (String.concat "\n"
             [
               "  switch (redeemer) {";
               "    case @Go(Int x):";
               "      return true;";
               "    case @Stop:";
               "      return false;";
               "  }";
             ])))

let test_literal_ranges _ =
  ignore
    (expect_code "OU-E-RANGE"
       (skeleton spending_head
          "  Bps b = 10001;\n  return true;"));
  ignore
    (expect_code "OU-E-RANGE"
       (skeleton spending_head
          "  Lovelace x = 45000000000000001;\n  return true;"))

let test_selector_suggestion _ =
  let ds =
    expect_code "OU-E-SEL"
      (skeleton spending_head
         (String.concat "\n"
            [
               "  TxInfo tx = [self txInfo];";
               "  require([tx isSigneddBy:datum.beneficiary]);";
               "  return true;";
             ]))
  in
  let text =
    String.concat " "
      (List.concat_map
         (fun d ->
            d.D.message
            :: (match d.D.help with Some h -> [ h ] | None -> []))
         ds)
  in
  assert_bool ("expected a did-you-mean hint, got: " ^ text)
    (let n = String.length "isSignedBy:" and m = String.length text in
     let rec go i =
       if i + n > m then false
       else if String.sub text i n = "isSignedBy:" then true
       else go (i + 1)
     in
     go 0)

let test_helper_dag _ =
  let helpers =
    "- (Bool)alpha:(Int)x { return [self beta:x]; }\n"
    ^ "- (Bool)beta:(Int)x { return [self alpha:x]; }\n"
  in
  ignore
    (expect_code "OU-E-CYCLE"
       (skeleton
          (helpers ^ spending_head)
          "  return [self alpha:1];"))

let test_definite_return _ =
  ignore
    (expect_code "OU-E-RET"
       (skeleton spending_head
          "  if ([self txInfo] == [self txInfo]) { return true; }"))
  (* helper without return on a path *)
  ;
  ignore
    (expect_code "OU-E-RET"
       (skeleton
          ("- (Int)pos:(Int)x { if (x > 0) { return x; } }\n" ^ spending_head)
          "  Int y = [self pos:1];\n  return y > 0;"))

let test_params_sidecar_check _ =
  (* @params bindings flow into method scope *)
  let src =
    "@params { Pkh owner; }\n@opaque R;\n@validator(minting) V\n"
    ^ "@implementation V\n- (Bool)policy:(R)redeemer {\n"
    ^ "  TxInfo tx = [self txInfo];\n"
    ^ "  require([tx isSignedBy:owner]);\n  return true;\n}\n@end\n"
  in
  let ds = O.check_diags ~path:"t.m" src in
  assert_bool "params source checks" (not (D.has_error ds))

(* Wave 4B 3g: unknown message sends are rejected with OU-E-SEL on
   every receiver kind, never silently dropped. *)
let test_wave4b_unknown_sends _ =
  ignore
    (expect_code "OU-E-SEL"
       (skeleton spending_head
          "  TxInfo tx = [self txInfo];\n  Int x = [tx bogusSel];\n  return x == 0;"));
  ignore
    (expect_code "OU-E-SEL"
       (skeleton spending_head
          "  Int x = [self bogusMsg];\n  return x == 0;"));
  ignore
    (expect_code "OU-E-SEL"
       (skeleton spending_head
          (String.concat "\n"
             [
               "  TxInfo tx = [self txInfo];";
               "  Int c = 0;";
               "  for (TxOut o in [tx outputs]) {";
               "    c = [o bogusSel];";
               "  }";
               "  return c == 0;";
             ])))

let suite =
  "obj_uplc_check" >::: [
    "examples check" >:: test_examples_check;
    "purpose gating" >:: test_purpose_gating;
    "for-in restrictions" >:: test_for_restrictions;
    "switch rules" >:: test_switch_rules;
    "literal ranges" >:: test_literal_ranges;
    "selector suggestion" >:: test_selector_suggestion;
    "helper DAG" >:: test_helper_dag;
    "definite return" >:: test_definite_return;
    "params sidecar scope" >:: test_params_sidecar_check;
    "W4B unknown sends" >:: test_wave4b_unknown_sends;
  ]

let () = run_test_tt_main suite
