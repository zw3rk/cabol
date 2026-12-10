(* Evaluator regression: Data kinds through the real pluc seam.

   pluc aff38dcc (the pin until 2026-10-14) decided the kind of a Data value
   from its first CBOR bytes with a wrong rule: [chooseData] sent constructor
   tag 2 to the LIST branch and tags 7 to 126 to the INTEGER branch, and
   [unConstrData] faulted on tags 7 to 126 ("invalid tag 1280"). pluc-private
   fixed the Constr-2 case in 54557eb8 (2026-08-19) and the constructor-range
   cases (tags 7 to 126, the unConstrData fault) in 61d6fadd; both are in
   d35af1cc. A compiled validator that dispatches
   on a ScriptInfo or redeemer tag then took the wrong branch silently.

   This suite runs two tiny programs through [Pluc_process.run_contained],
   the repository's normal evaluator seam, and checks:
   + [chooseData] selects the constructor branch, and [unConstrData] returns
     the tag, for tags 0, 1, 2, 6, 7, 10, 126, 127, 128 and 1000, with and
     without fields;
   + List, Map, I and B each select their own branch.
   Skipped when pluc is not on PATH. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Pluc = Cabol_backend.Pluc_process

let pluc_on_path () = Sys.command "command -v pluc >/dev/null 2>&1" = 0

(* Branch numbers: 0 Constr, 1 Map, 2 List, 3 I, 4 B (the builtin's order). *)
let kind_program =
  "(program 1.1.0 (lam d (force [ (force (builtin chooseData)) d \
   (delay (con integer 0)) (delay (con integer 1)) (delay (con integer 2)) \
   (delay (con integer 3)) (delay (con integer 4)) ])))\n"

(* The tag that [unConstrData] reads back. *)
let tag_program =
  "(program 1.1.0 (lam d [ (force (force (builtin fstPair))) \
   [ (builtin unConstrData) d ] ]))\n"

(* Evaluate [program] applied to the Data value [data]; return the trimmed
   stdout of a clean run, or fail with pluc's own diagnostic. *)
let evaluate ~label program data =
  match
    Pluc.with_temp_files ~prefix:"pluc_data_kinds_" (fun input _output ->
        match Pluc.try_write_text input program with
        | Error message -> Error message
        | Ok () -> (
            match
              Pluc.run_contained ~program:"pluc"
                ~argv:[| "pluc"; "--arg"; Pluc.data_constant data; input |]
                ~environment:(Unix.environment ()) ~cwd:(Sys.getcwd ())
                ~stdin:Pluc.Dev_null_stdin ~wall_seconds:20.0
                ~term_grace_seconds:0.25 ~kill_grace_seconds:0.5
                ~output_bytes:Pluc.max_output_bytes
            with
            | Error failure -> Error (Pluc.contained_failure_message failure)
            | Ok result -> Ok result))
  with
  | Error message -> assert_failure (label ^ ": " ^ message)
  | Ok result ->
      if result.Pluc.status <> Pluc.Exited 0 then
        assert_failure
          (label ^ ": pluc failed: " ^ Bytes.to_string result.Pluc.stderr);
      String.trim (Bytes.to_string result.Pluc.stdout)

let integer_result n = Printf.sprintf "(program 1.1.0 (con integer %d))" n

let tags = [ 0; 1; 2; 6; 7; 10; 126; 127; 128; 1000 ]

let field_sets =
  [ ("no fields", []);
    ("fields", [ U.I (Z.of_int 5); U.B (Bytes.of_string "ab") ]) ]

let for_each_constr f =
  List.iter
    (fun tag ->
      List.iter
        (fun (fields_name, fields) ->
          let label = Printf.sprintf "Constr %d (%s)" tag fields_name in
          f ~label ~tag ((U.Constr (Z.of_int tag, fields) : U.data)))
        field_sets)
    tags

let test_choose_data_constr_branch _ctx =
  if pluc_on_path () then
    for_each_constr (fun ~label ~tag:_ data ->
        assert_equal ~msg:(label ^ ": chooseData must select Constr")
          ~printer:(fun s -> s) (integer_result 0)
          (evaluate ~label:(label ^ " chooseData") kind_program data))
  else skip_if true "pluc not on PATH"

let test_un_constr_data_tag _ctx =
  if pluc_on_path () then
    for_each_constr (fun ~label ~tag data ->
        assert_equal ~msg:(label ^ ": unConstrData must return the tag")
          ~printer:(fun s -> s) (integer_result tag)
          (evaluate ~label:(label ^ " unConstrData") tag_program data))
  else skip_if true "pluc not on PATH"

let test_other_kinds_select_own_branch _ctx =
  if pluc_on_path () then
    List.iter
      (fun (label, branch, data) ->
        assert_equal ~msg:(label ^ ": chooseData branch")
          ~printer:(fun s -> s) (integer_result branch)
          (evaluate ~label:(label ^ " chooseData") kind_program data))
      [ ("Map empty", 1, U.Map []);
        ("Map one pair", 1, U.Map [ (U.I Z.one, U.B (Bytes.of_string "x")) ]);
        ("List empty", 2, U.DataList []);
        ("List two", 2, U.DataList [ U.I Z.one; U.I (Z.of_int 2) ]);
        ("I zero", 3, U.I Z.zero);
        ("I 2", 3, U.I (Z.of_int 2));
        ("I 7", 3, U.I (Z.of_int 7));
        ("I negative", 3, U.I (Z.of_int (-1)));
        ("B empty", 4, U.B Bytes.empty);
        ("B bytes", 4, U.B (Bytes.of_string "hello")) ]
  else skip_if true "pluc not on PATH"

let suite =
  "pluc Data kinds (evaluator regression)" >::: [
    "chooseData selects the Constr branch for every tag"
    >:: test_choose_data_constr_branch;
    "unConstrData returns every tag" >:: test_un_constr_data_tag;
    "List, Map, I and B select their own branches"
    >:: test_other_kinds_select_own_branch;
  ]

let () = run_test_tt_main suite
