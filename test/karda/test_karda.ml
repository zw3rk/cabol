(** Karda smoke + Table/Value host tests (Gate 4 / PARALLEL-FE C1). *)

open OUnit2
open Cabol_backend
open Cabol_karda
open Cabol_kernel

let test_compile_smoke_artifacts _ =
  let out = Karda.compile_smoke () in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "karda smoke: expected Some artifacts, got None; diags=[%s]" diags)
  | Some arts ->
      assert_bool "karda smoke: uplc_text non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "karda smoke: no Error diagnostics"
    (not (Diagnostic.has_error out.diagnostics))

let test_smoke_program_is_named _ =
  let prog = Karda.smoke_program () in
  assert_equal ~printer:(fun s -> s) "Karda-smoke" prog.name;
  assert_equal ~msg:"smoke param" [ "ctx" ] prog.params

(** C1: Value.leq / lovelace_leq host helper — true when have ≥ need. *)
let test_table_lovelace_leq_ok _ =
  let r = Table.row_of_lovelace ~id:"out0" ~lovelace:2_000_000 in
  assert_bool "2 ADA covers need 1 ADA" (Table.row_lovelace_leq ~need:1_000_000 r);
  assert_bool "exact cover" (Table.row_lovelace_leq ~need:2_000_000 r);
  assert_equal ~printer:string_of_int 2_000_000 (Table.row_lovelace_int r)

(** C1: leq false when have < need. *)
let test_table_lovelace_leq_short _ =
  let r = Table.row_of_lovelace ~id:"out1" ~lovelace:500_000 in
  assert_bool "0.5 ADA does not cover need 1 ADA"
    (not (Table.row_lovelace_leq ~need:1_000_000 r));
  let need_v = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int 1_000_000)) in
  assert_bool "Value.leq need have = false" (not (Value.leq need_v r.value))

let test_table_filter_map_stubs _ =
  let tbl =
    Table.empty
    |> fun t -> Table.add_row t (Table.row_of_lovelace ~id:"a" ~lovelace:100)
    |> fun t -> Table.add_row t (Table.row_of_lovelace ~id:"b" ~lovelace:50)
  in
  let rich = Table.filter_rows (Table.row_lovelace_leq ~need:75) tbl in
  assert_equal ~printer:string_of_int 1 (List.length rich);
  let doubled =
    Table.map_rows
      (fun r ->
        {
          r with
          Table.value =
            Value.add r.value
              (Value.of_lovelace (Types.Lovelace.of_z (Z.of_int 10)));
        })
      rich
  in
  match doubled with
  | [ r ] -> assert_equal ~printer:string_of_int 110 (Table.row_lovelace_int r)
  | _ -> assert_failure "expected one mapped row"

(** C2: any row covers 1 ADA → accept compile. *)
let test_filter_any_accept _ =
  let tbl = Table.fixture_two_outputs () in
  let pred = Table.row_lovelace_leq ~need:1_000_000 in
  assert_bool "any covers 1 ADA" (Table.rows_decide Table.Any pred tbl);
  let out =
    Table.compile_filter_decision ~name:"Karda-any-ok" ~mode:Table.Any ~pred
      ~reject_message:"no output covers need" tbl
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "filter any: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "filter any: uplc non-empty" (String.length arts.uplc_text > 0));
  assert_bool "filter any: no Error" (not (Diagnostic.has_error out.diagnostics))

(** C2: all rows cover 1 ADA → reject (poor row fails). *)
let test_filter_all_reject _ =
  let tbl = Table.fixture_two_outputs () in
  let pred = Table.row_lovelace_leq ~need:1_000_000 in
  assert_bool "not all cover 1 ADA" (not (Table.rows_decide Table.All pred tbl));
  let out =
    Table.compile_filter_decision ~name:"Karda-all-miss" ~mode:Table.All ~pred
      ~reject_message:"not every output covers need" tbl
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf
           "filter all reject: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "filter all reject: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "filter all reject: no compiler Error"
    (not (Diagnostic.has_error out.diagnostics))

(** C3: multi-asset Value.contains true (token obligation met). *)
let test_contains_token_ok _ =
  let r = Table.fixture_token_row () in
  let need =
    Table.obligation ~lovelace:1_000_000
      ~assets:[ ("deadbeef", "MyToken", 3) ]
      ()
  in
  assert_bool "row covers 1 ADA + 3 tokens" (Table.row_covers ~required:need r);
  assert_bool "Value.contains"
    (Value.contains r.value need);
  let out =
    Table.compile_contains_decision ~name:"Karda-contains-ok" ~required:need
      ~reject_message:"missing token obligation" r
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "contains ok: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "contains ok: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "contains ok: no Error" (not (Diagnostic.has_error out.diagnostics))

(** C3: multi-asset contains false when token amount short. *)
let test_contains_token_short _ =
  let r = Table.fixture_token_row () in
  let need =
    Table.obligation ~lovelace:0 ~assets:[ ("deadbeef", "MyToken", 99) ] ()
  in
  assert_bool "5 tokens does not cover 99"
    (not (Table.row_covers ~required:need r));
  let out =
    Table.compile_contains_decision ~name:"Karda-contains-miss" ~required:need
      ~reject_message:"missing token obligation" r
  in
  (match out.artifacts with
  | None ->
      let diags =
        String.concat "; " (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_failure
        (Printf.sprintf "contains miss: expected artifacts; diags=[%s]" diags)
  | Some arts ->
      assert_bool "contains miss: uplc non-empty"
        (String.length arts.uplc_text > 0));
  assert_bool "contains miss: no Error"
    (not (Diagnostic.has_error out.diagnostics))

let suite =
  "karda"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "table lovelace_leq ok" >:: test_table_lovelace_leq_ok;
         "table lovelace_leq short" >:: test_table_lovelace_leq_short;
         "table filter/map stubs" >:: test_table_filter_map_stubs;
         "filter any → accept" >:: test_filter_any_accept;
         "filter all → reject" >:: test_filter_all_reject;
         "contains multi-asset token ok" >:: test_contains_token_ok;
         "contains multi-asset token short" >:: test_contains_token_short;
       ]

let () = run_test_tt_main suite
