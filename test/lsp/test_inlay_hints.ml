let () = ignore Lsp_test_helper.ready
(** Regression test: [Lsp_inlay.hints_for_range] emits the expected
    hint counts per contract under default settings, and the labels
    follow the documented format ([": <pic>"], ["[ChurchEncoded]"],
    ["[PlutusData]"], ["[idx N]"], ["[FIELD-INDEX N]"]). *)

open OUnit2
open Lsp.Types

let full_range =
  Range.create
    ~start:(Position.create ~line:0 ~character:0)
    ~end_:(Position.create ~line:1_000 ~character:0)

let hints path =
  let content = In_channel.with_open_text path In_channel.input_all in
  match Cabol_parser.Parse.parse_string ~filename:path content with
  | Error _ -> assert_failure (path ^ ": parse failed")
  | Ok prog -> Cabol_lsp.Lsp_inlay.hints_for_range prog full_range

let label_of (h : InlayHint.t) =
  match h.label with `String s -> s | `List _ -> "<parts>"

let count_matching labels needle =
  List.fold_left
    (fun acc l ->
       if try let _ = Str.search_forward (Str.regexp_string needle) l 0 in true
          with Not_found -> false
       then acc + 1 else acc)
    0 labels

let arithmetic_proper_counts _ =
  let labels = hints "test/contracts/arithmetic_proper.cabol"
               |> List.map label_of in
  let total = List.length labels in
  (* 6 PIC use-sites + 5 encoding (1 WS ChurchEncoded + ScriptContext,
     TxInfo, Redeemer, ScriptInfo, Datum as PlutusData) + 8 FIELD-INDEX
     (the three ScriptContext 05s and nested Constr fields under them).
     ScriptInfo joined the roots when the compiler started resolving
     through the exploded script-info group (EP-CABOL M2). *)
  assert_equal ~printer:string_of_int ~msg:"total" 20 total;
  assert_equal ~printer:string_of_int ~msg:"ChurchEncoded count" 1
    (count_matching labels "ChurchEncoded");
  assert_equal ~printer:string_of_int ~msg:"PlutusData count" 5
    (count_matching labels "PlutusData")

let fortuna_has_field_index _ =
  let labels = hints "examples/aiken/fortuna.cabol" |> List.map label_of in
  assert_bool "expected at least one [idx N] hint"
    (count_matching labels "[idx " > 0);
  assert_bool "expected at least one [PlutusData] hint"
    (count_matching labels "PlutusData" > 0)

let suite =
  "lsp_inlay" >::: [
    "arithmetic_proper: hint counts match expectations"
    >:: arithmetic_proper_counts;
    "fortuna: surfaces FIELD-INDEX + encoding hints"
    >:: fortuna_has_field_index;
  ]

let () = run_test_tt_main suite