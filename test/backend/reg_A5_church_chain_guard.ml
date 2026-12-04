(** reg_A5 — DEF-A-05: Church-encoded field access used [List.hd
    position_chain], silently taking the FIRST level of a multi-level
    chain and extracting the wrong field. The chain is now matched
    explicitly: single-level chains generate the flat FstPair/SndPair
    access; anything else fails loudly naming the field.

    + a crafted 2-level chain over a Church-encoded record raises a
      located failure (pre-fix: silently generated FstPair for level 0);
    − a 1-level chain still generates the flat access. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module FA = Cabol_cps.Field_analysis
module Cps_ast = Cabol_cps.Cps_ast
module CG = Cabol_uplc.Codegen_textual

let entry ~path ~name ~position =
  { FA.path; name; position; level = 5 }

let two_level_info =
  {
    FA.linkage_fields =
      [ ( "GRP",
          [ entry ~path:[ "A" ] ~name:"A" ~position:0;
            entry ~path:[ "A"; "B" ] ~name:"B" ~position:1;
          ] ) ];
    FA.var_encodings = [ ("GRP", Cps_ast.ChurchEncoded) ];
    FA.linkage_param_names = [ "GRP" ];
  }

let one_level_info =
  {
    FA.linkage_fields =
      [ ( "GRP", [ entry ~path:[ "B" ] ~name:"B" ~position:1 ] ) ];
    FA.var_encodings = [ ("GRP", Cps_ast.ChurchEncoded) ];
    FA.linkage_param_names = [ "GRP" ];
  }

let env info =
  CG.Env.bind_var "GRP" (U.Name ("GRP", 1)) (CG.Env.with_field_info info CG.Env.empty)

let count_node term pred =
  let rec go acc t =
    let acc = if pred t then acc + 1 else acc in
    match t with
    | U.TLocated (_, t) -> go acc t
    | U.Apply (f, x) -> go (go acc f) x
    | U.Lambda (_, b) | U.Delay b | U.Force b -> go acc b
    | _ -> acc
  in
  go 0 term

let test_multi_level_chain_fails_loudly _ =
  (* TSelect (TSelect (GRP, A), B) → chain [0; 1] on a Church-encoded
     record: the old [List.hd] took level 0 and silently generated
     FstPair (field A) for a request of field B. *)
  let term = Cps_ast.TSelect (Cps_ast.TSelect (Cps_ast.TVar "GRP", "A"), "B") in
  match
    (try
       let t = CG.generate_term (env two_level_info) term in
       Ok t
     with Failure msg -> Error msg)
  with
  | Error msg ->
      assert_bool
        "the failure must name the single-level chain expectation"
        (try
           ignore (Str.search_forward (Str.regexp_string "single-level") msg 0);
           true
         with Not_found -> false)
  | Ok t ->
      assert_bool
        (Printf.sprintf
           "multi-level chain over Church-encoded record must fail loudly, \
            not silently extract the head level (generated %d fstPair nodes)"
           (count_node t (fun n -> n = U.Builtin U.FstPair)))
        false

let test_single_level_chain_still_flat_access _ =
  let term = Cps_ast.TSelect (Cps_ast.TVar "GRP", "B") in
  let t = CG.generate_term (env one_level_info) term in
  assert_bool
    "single-level Church access must still generate the SndPair projection"
    (count_node t (fun n -> n = U.Builtin U.SndPair) >= 1)

let () =
  run_test_tt_main
    ("reg-a5-church-chain-guard"
    >::: [
           "multi-level chain fails loudly" >:: test_multi_level_chain_fails_loudly;
           "single-level chain still flat access" >:: test_single_level_chain_still_flat_access;
         ])
