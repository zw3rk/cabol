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

let suite =
  "karda"
  >::: [
         "compile_smoke → artifacts Some, no Error" >:: test_compile_smoke_artifacts;
         "smoke_program name/params" >:: test_smoke_program_is_named;
         "table lovelace_leq ok" >:: test_table_lovelace_leq_ok;
         "table lovelace_leq short" >:: test_table_lovelace_leq_short;
         "table filter/map stubs" >:: test_table_filter_map_stubs;
       ]

let () = run_test_tt_main suite
