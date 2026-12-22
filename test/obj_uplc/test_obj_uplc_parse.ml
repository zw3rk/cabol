(** Obj-uplC Wave A parse gates: all shootout + Hydra examples parse,
    pretty-printer round-trip stability, lexer spans (1-based lines /
    0-based columns), grammar bans (postfix subscript, uninitialized
    declarations, ternary), and the Midnight surface claims/parse. *)
open OUnit2
module O = Cabol_obj_uplc.Obj_uplc
module Lex = Cabol_obj_uplc.Obj_uplc.Lex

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

let codes ds =
  String.concat "," (List.map (fun d -> d.Cabol_backend.Diagnostic.code) ds)

let test_parse_examples _ =
  List.iter
    (fun name ->
       match O.parse_source ~path:name (example_text name) with
       | Ok _ -> ()
       | Error ds ->
           assert_failure (name ^ ": " ^ codes ds))
    examples

let test_pp_roundtrip _ =
  List.iter
    (fun name ->
       let src = example_text name in
       match O.parse_source ~path:name src with
       | Error _ -> assert_failure (name ^ ": first parse failed")
       | Ok p1 ->
           let t1 = O.Pp.program_to_string p1 in
           (match O.parse_source ~path:name t1 with
            | Error ds -> assert_failure (name ^ " reparse: " ^ codes ds)
            | Ok p2 ->
                let t2 = O.Pp.program_to_string p2 in
                assert_equal ~msg:(name ^ " pp stable") t1 t2))
    examples

let test_spans _ =
  let toks = Lex.tokenize ~path:"t.m" "Int x = 1;\n  Int yy = 22;\n" in
  let idents =
    List.filter_map
      (fun t ->
         match t.Lex.kind with
         | Lex.Ident n -> Some (n, t.Lex.span)
         | _ -> None)
      toks
  in
  (match idents with
   | ("Int", si) :: ("x", sx) :: ("Int", _) :: ("yy", sy) :: _ ->
       assert_equal ~msg:"first line is 1-based" 1 si.Cabol_backend.Diagnostic.line_start;
       assert_equal ~msg:"first col is 0-based" 0 si.Cabol_backend.Diagnostic.col_start;
       assert_equal ~msg:"x col" 4 sx.Cabol_backend.Diagnostic.col_start;
       assert_equal ~msg:"second line" 2 sy.Cabol_backend.Diagnostic.line_start;
       assert_equal ~msg:"second col 0-based indent" 6 sy.Cabol_backend.Diagnostic.col_start
   | _ -> assert_failure "unexpected token stream")

let expect_parse_error code src =
  match O.parse_source ~path:"t.m" src with
  | Ok _ -> assert_failure ("expected parse error " ^ code)
  | Error ds ->
      assert_bool
        ("expected " ^ code ^ " got " ^ codes ds)
        (List.exists
           (fun d -> String.equal d.Cabol_backend.Diagnostic.code code)
           ds)

let vesting_skeleton body =
  "@record VestingDatum { Pkh beneficiary; PosixTime deadline; }\n"
  ^ "@opaque R;\n@validator(spending) V\n@implementation V\n"
  ^ "- (Bool)validate:(VestingDatum)datum redeeming:(R)redeemer {\n"
  ^ body ^ "\n}\n@end\n"

let test_grammar_bans _ =
  expect_parse_error "OU-E-PARSE"
    (vesting_skeleton
       "  Int x = datum.beneficiary[0];\n  return true;");
  expect_parse_error "OU-E-INIT"
    (vesting_skeleton "  Int count;\n  return true;");
  expect_parse_error "OU-E-PARSE"
    (vesting_skeleton "  return datum.deadline > 0 ? true : false;")

let test_midnight_surface _ =
  let src = example_text "midnight_counter.m" in
  assert_bool "midnight claims counter"
    (Cabol_obj_uplc_midnight.Midnight_syntax.claims_source
       ~filename:"midnight_counter.m" ~source:src);
  assert_bool "midnight does not claim plain source"
    (not
       (Cabol_obj_uplc_midnight.Midnight_syntax.claims_source
          ~filename:"vesting.m" ~source:"plain source\n"));
  (match
     Cabol_obj_uplc_midnight.Midnight_syntax.parse
       ~filename:"midnight_counter.m" src
   with
   | Error ds ->
       assert_failure
         ("midnight parse: "
          ^ String.concat "," (List.map (fun (d : Cabol_midnight.Checked_input.diagnostic) -> d.code) ds))
   | Ok prog ->
       assert_equal "counter" prog.circuit;
       assert_equal "enabled" prog.ledger.name;
       assert_equal (Some false) prog.ledger.initial_value;
       assert_equal "flag" prog.parameter.name)

let suite =
  "obj_uplc_parse" >::: [
    "examples parse" >:: test_parse_examples;
    "pp roundtrip" >:: test_pp_roundtrip;
    "lexer spans" >:: test_spans;
    "grammar bans" >:: test_grammar_bans;
    "midnight surface" >:: test_midnight_surface;
  ]

let () = run_test_tt_main suite
