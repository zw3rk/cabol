(* L37 — [Basic_types.fixture_status_enum] no longer carries [failwith].

   The fixture table went through the fallible [declare_enum] and answered
   the impossible [Error] case with [failwith]. All of [declare_enum]'s
   preconditions hold by construction for the fixture (non-empty name,
   non-empty tags, empty table has no duplicates), so the fixture is now
   built directly — total by construction.

   {ul
   {- {b +} the fixture table still drives enum-typed checks end to end
      ([check_init] accepts a declared tag);}
   {- {b −} an undeclared tag is refused with the exact ABAS-COERCE member
      diagnostic;}
   {- {b R} [reg_L37_fixture_matches_declare_enum] proves the by-construction
      table equals what [declare_enum] produces and cannot raise.}) *)

open OUnit2
open Cabol_adabasic

let status_tags = [ "Pending"; "Ok"; "Failed" ]

(** +: the fixture table accepts a declared enum tag. *)
let test_fixture_accepts_declared_tag _ =
  let table = Basic_types.fixture_status_enum () in
  match
    Basic_types.check_init table ~surface:(Basic_types.Enum "Status")
      ~init_kind:(Basic_types.KEnum_tag "Ok")
  with
  | Ok () -> ()
  | Error message -> assert_failure ("declared tag refused: " ^ message)

(** −: an undeclared tag is refused with the exact member diagnostic. *)
let test_fixture_refuses_undeclared_tag _ =
  let table = Basic_types.fixture_status_enum () in
  match
    Basic_types.check_init table ~surface:(Basic_types.Enum "Status")
      ~init_kind:(Basic_types.KEnum_tag "Bogus")
  with
  | Ok () -> assert_failure "undeclared tag accepted"
  | Error message ->
      assert_equal ~msg:"exact ABAS-COERCE member diagnostic"
        "ABAS-COERCE: tag \"Bogus\" is not a member of enum \"Status\""
        message

(** R: reg_L37_fixture_matches_declare_enum — the direct table equals the
    [declare_enum] construction, and building it raises nothing. *)
let reg_L37_fixture_matches_declare_enum _ =
  let fixture = Basic_types.fixture_status_enum () in
  let via_declare =
    match
      Basic_types.declare_enum Basic_types.empty_table ~name:"Status"
        ~tags:status_tags
    with
    | Ok tt -> tt
    | Error message -> assert_failure ("declare_enum refused: " ^ message)
  in
  assert_equal ~msg:"fixture equals declare_enum construction"
    via_declare.enums fixture.enums;
  assert_equal ~msg:"fixture enum name" "Status"
    (match fixture.enums with [ e ] -> e.name | _ -> assert_failure "shape")

let suite =
  "adabasic-l37-fixture-table"
  >::: [
         "fixture accepts a declared tag" >:: test_fixture_accepts_declared_tag;
         "fixture refuses an undeclared tag with ABAS-COERCE"
         >:: test_fixture_refuses_undeclared_tag;
         "reg_L37_fixture_matches_declare_enum"
         >:: reg_L37_fixture_matches_declare_enum;
       ]

let () = run_test_tt_main suite
