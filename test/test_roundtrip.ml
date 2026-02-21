(** Roundtrip testing: parse → pretty-print → reparse for all test contracts.

    Verifies that the pretty-printer produces output that the parser can
    consume, ensuring AST → text → AST is a valid roundtrip. *)

open OUnit2

(** Discover all .cabol files in the test/contracts directory.
    Handles both dune sandbox (contracts/ relative to test dir) and
    direct invocation (test/contracts/ from project root). *)
let discover_contracts () =
  let candidates = ["contracts"; "test/contracts"] in
  let dir = match List.find_opt Sys.file_exists candidates with
    | Some d -> d
    | None -> failwith "Cannot find test/contracts directory"
  in
  Sys.readdir dir
  |> Array.to_list
  |> List.filter (fun f -> Filename.check_suffix f ".cabol")
  |> List.sort String.compare
  |> List.map (fun f -> Filename.concat dir f)

(** Test that a single contract roundtrips: parse → pretty-print → reparse. *)
let test_roundtrip_file filepath _ctx =
  let basename = Filename.basename filepath in
  (* Skip test_replace_directive — known to use old syntax *)
  if basename = "test_replace_directive.cabol" then
    skip_if true "test_replace_directive.cabol uses old syntax"
  else begin
    (* Parse the original file *)
    let program = match Cabol_parser.Parse.parse_file ~copy_dirs:[] filepath with
      | Ok p -> p
      | Error err ->
          assert_failure
            (Printf.sprintf "Failed to parse original %s: %s"
               basename (Cabol_parser.Parse.format_error err))
    in
    (* Pretty-print the AST *)
    let pp_text = Cabol_common.Ast_pp.show_contract program in
    (* Reparse the pretty-printed text *)
    let tmpfile = Filename.temp_file "cabol_rt_" ".cabol" in
    Fun.protect ~finally:(fun () -> Sys.remove tmpfile) (fun () ->
      let oc = open_out tmpfile in
      output_string oc pp_text;
      close_out oc;
      match Cabol_parser.Parse.parse_file ~copy_dirs:[] tmpfile with
      | Ok _reparsed ->
          () (* Success — the pretty-printed output parses cleanly *)
      | Error err ->
          assert_failure
            (Printf.sprintf "Roundtrip failed for %s:\n  Parse error: %s\n  Pretty-printed output:\n%s"
               basename (Cabol_parser.Parse.format_error err) pp_text)
    )
  end

let suite =
  let contracts = discover_contracts () in
  "Roundtrip" >::: List.map (fun filepath ->
    let name = Filename.chop_extension (Filename.basename filepath) in
    name >:: test_roundtrip_file filepath
  ) contracts

let () = run_test_tt_main suite
