(** OX-F07 — AdaBasic retro-control non-goal negatives.

    Each excluded construct has its own fixture and must fail with one exact
    located [ABAS-E23xx] through [Syntax_parser], [Basic_check.check_source],
    [Surface.parse_and_compile], and the public [adabasic check]/[compile] CLI.
    Adjacent structured neighborhoods and identifier prefixes stay green. *)

open OUnit2

module A = Cabol_adabasic
module Diagnostic = Cabol_backend.Diagnostic

let contains ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i = i + m <= n && (String.sub s i m = sub || scan (i + 1)) in
  m = 0 || scan 0

let count_sub ~sub s =
  let n = String.length s and m = String.length sub in
  let rec scan i acc =
    if i + m > n then acc
    else if String.sub s i m = sub then scan (i + 1) (acc + 1)
    else scan (i + 1) acc
  in
  if m = 0 then 0 else scan 0 0

let cli_path =
  match Sys.getenv_opt "ADABASIC_OX_F07_CLI" with
  | Some path -> path
  | None ->
      Filename.concat (Sys.getcwd ())
        "_build/default/src/adabasic/adabasic_main.exe"

let require_cli () =
  assert_bool
    ("adabasic CLI missing at " ^ cli_path ^ " (dune deps must build it)")
    (Sys.file_exists cli_path)

let wrap_validator body =
  String.concat "\n"
    [ "CONTRACT OxF07";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Check SPENDING";
      body;
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

let wrap_validator_with_types types body =
  String.concat "\n"
    ([ "CONTRACT OxF07"; "TARGET Cardano.PlutusV3" ]
    @ types
    @ [ "VALIDATOR Check SPENDING"; body; "END VALIDATOR"; "END CONTRACT"; "" ])

(* LD-A2 (lane 89): adjacent accepted neighborhoods need a lowering that
   owns them. Context-free SPENDING bodies outside the structural Accept /
   signer / validity-REQUIRE shapes have no lowering, so check refuses
   them (ABAS-E2401); the same bodies with a SPENDING CONTEXT lower
   through the general route and stay green. *)
let wrap_context_validator body =
  String.concat "\n"
    [ "CONTRACT OxF07";
      "TARGET Cardano.PlutusV3";
      "VALIDATOR Check";
      "SPENDING CONTEXT Ctx";
      body;
      "END VALIDATOR";
      "END CONTRACT";
      "" ]

type expect = {
  code : string;
  line : int;
  column : int;
  filename : string;
}

let loc_token expect =
  Printf.sprintf "%s:%d:%d:" expect.filename expect.line expect.column

let assert_one_error ~msg expect (error : A.Syntax.error) =
  assert_equal ~msg:(msg ^ ": code") ~printer:(fun s -> s) expect.code
    error.code;
  assert_equal ~msg:(msg ^ ": filename") ~printer:(fun s -> s) expect.filename
    error.span.start.filename;
  assert_equal ~msg:(msg ^ ": line") ~printer:string_of_int expect.line
    error.span.start.line;
  assert_equal ~msg:(msg ^ ": column") ~printer:string_of_int expect.column
    error.span.start.column

let assert_parser_reject ~msg expect source =
  match A.Syntax_parser.parse ~filename:expect.filename source with
  | Ok _ -> assert_failure (msg ^ ": expected parse failure")
  | Error error -> assert_one_error ~msg:(msg ^ " parse") expect error

let assert_check_reject ~msg expect source =
  match A.Basic_check.check_source ~filename:expect.filename source with
  | Ok _ -> assert_failure (msg ^ ": expected check failure")
  | Error error -> assert_one_error ~msg:(msg ^ " check") expect error

let assert_surface_compile_reject ~msg expect source =
  let expect = { expect with filename = "<input>" } in
  let out = A.Surface.parse_and_compile source in
  assert_bool (msg ^ ": no artifacts") (out.artifacts = None);
  let errors =
    List.filter (fun d -> d.Diagnostic.severity = Diagnostic.Error) out.diagnostics
  in
  assert_equal ~msg:(msg ^ ": exactly one error diagnostic")
    ~printer:string_of_int 1 (List.length errors);
  let text = Diagnostic.to_string (List.hd errors) in
  assert_bool (msg ^ ": carries " ^ expect.code) (contains ~sub:expect.code text);
  (* MENV: the outer diagnostic code is the precise code, which also
     appears verbatim inside the located message; count the outer
     diagnostic form. *)
  assert_equal ~msg:(msg ^ ": single code occurrence") ~printer:string_of_int 1
    (count_sub ~sub:("error: [" ^ expect.code ^ "]") text);
  assert_bool
    (msg ^ ": located " ^ loc_token expect ^ " in " ^ text)
    (contains ~sub:(loc_token expect) text)

let assert_library_accept ~msg source =
  match A.Basic_check.check_source ~filename:"ox-f07-ok.abas" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (msg ^ ": unexpected reject " ^ A.Syntax.error_to_string error)

type cli_result = { status : int; stdout : string; stderr : string }

let read_text path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let run_cli ?(extra = "") ~command ~source () =
  let path = Filename.temp_file "ox_f07_" ".abas" in
  let out_path = Filename.temp_file "ox_f07_out" ".txt" in
  let err_path = Filename.temp_file "ox_f07_err" ".txt" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  let status =
    Sys.command
      (Printf.sprintf "%s %s %s%s >%s 2>%s" (Filename.quote cli_path) command
         (Filename.quote path)
         (if extra = "" then "" else " " ^ extra)
         (Filename.quote out_path) (Filename.quote err_path))
  in
  let result =
    { status; stdout = read_text out_path; stderr = read_text err_path }
  in
  ( path,
    result,
    fun () ->
      List.iter (fun p -> try Sys.remove p with _ -> ())
        [ path; out_path; err_path ] )

let assert_cli_reject ~msg expect source =
  require_cli ();
  let path, result, cleanup = run_cli ~command:"check" ~source () in
  Fun.protect ~finally:cleanup (fun () ->
      assert_bool (msg ^ ": nonzero exit") (result.status <> 0);
      assert_bool (msg ^ ": pure stdout") (String.trim result.stdout = "");
      assert_equal ~msg:(msg ^ ": single code in stderr") ~printer:string_of_int 1
        (count_sub ~sub:("error: [" ^ expect.code ^ "]") result.stderr);
      assert_bool (msg ^ ": names path") (contains ~sub:path result.stderr);
      assert_bool
        (msg ^ ": line:column")
        (contains
           ~sub:(Printf.sprintf ":%d:%d:" expect.line expect.column)
           result.stderr))

let assert_no_artifacts ~msg paths =
  List.iter
    (fun path ->
      assert_bool (msg ^ ": no artifact " ^ path) (not (Sys.file_exists path)))
    paths

let assert_cli_compile_no_artifact ~msg expect source =
  require_cli ();
  let path = Filename.temp_file "ox_f07_src" ".abas" in
  let uplc = path ^ ".uplc" in
  let map = uplc ^ ".map" in
  let flat = Filename.remove_extension path ^ ".flat" in
  let cbor = Filename.remove_extension path ^ ".double-cbor.hex" in
  let oc = open_out_bin path in
  output_string oc source;
  close_out oc;
  Fun.protect
    ~finally:(fun () ->
      List.iter
        (fun p -> try Sys.remove p with _ -> ())
        [ path; uplc; map; flat; cbor ])
    (fun () ->
      let out_path = Filename.temp_file "ox_f07_cout" ".txt" in
      let err_path = Filename.temp_file "ox_f07_cerr" ".txt" in
      Fun.protect
        ~finally:(fun () ->
          List.iter (fun p -> try Sys.remove p with _ -> ())
            [ out_path; err_path ])
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "%s compile %s -o %s >%s 2>%s"
                 (Filename.quote cli_path) (Filename.quote path)
                 (Filename.quote uplc) (Filename.quote out_path)
                 (Filename.quote err_path))
          in
          let stderr = read_text err_path in
          let stdout = read_text out_path in
          assert_bool (msg ^ ": nonzero compile exit") (status <> 0);
          assert_bool (msg ^ ": pure compile stdout") (String.trim stdout = "");
          assert_equal ~msg:(msg ^ ": single compile code") ~printer:string_of_int
            1 (count_sub ~sub:("error: [" ^ expect.code ^ "]") stderr);
          assert_no_artifacts ~msg [ uplc; map; flat; cbor ]))

let assert_reject_all_routes ~msg expect source =
  assert_parser_reject ~msg expect source;
  assert_check_reject ~msg expect source;
  assert_surface_compile_reject ~msg expect source;
  assert_cli_reject ~msg expect source;
  assert_cli_compile_no_artifact ~msg expect source

(* ------------------------------------------------------------------ *)
(* Six separate negatives                                              *)
(* ------------------------------------------------------------------ *)

let neg_line_number = wrap_validator "10 ACCEPT\n"
let neg_goto = wrap_validator "GOTO 10\nACCEPT\n"
let neg_on_error = wrap_validator "ON ERROR RESUME NEXT\nACCEPT\n"
let neg_variant = wrap_validator "DIM Loose AS Variant\nACCEPT\n"
let neg_print = wrap_validator "PRINT \"hello\"\nACCEPT\n"
let neg_do_loop = wrap_validator "DO\nACCEPT\nLOOP\n"

let test_line_number _ =
  assert_reject_all_routes ~msg:"line-number"
    { code = "ABAS-E2301"; line = 4; column = 1; filename = "line-number.abas" }
    neg_line_number

let test_goto _ =
  assert_reject_all_routes ~msg:"goto"
    { code = "ABAS-E2302"; line = 4; column = 1; filename = "goto.abas" }
    neg_goto

let test_on_error _ =
  assert_reject_all_routes ~msg:"on-error"
    { code = "ABAS-E2303"; line = 4; column = 1; filename = "on-error.abas" }
    neg_on_error

let test_variant _ =
  (* "DIM Loose AS Variant" — Variant begins at column 14. *)
  assert_reject_all_routes ~msg:"variant"
    { code = "ABAS-E2304"; line = 4; column = 14; filename = "variant.abas" }
    neg_variant

let test_print _ =
  assert_reject_all_routes ~msg:"print"
    { code = "ABAS-E2305"; line = 4; column = 1; filename = "print.abas" }
    neg_print

let test_do_loop _ =
  assert_reject_all_routes ~msg:"do-loop"
    { code = "ABAS-E2306"; line = 4; column = 1; filename = "do-loop.abas" }
    neg_do_loop

let test_implicit_dim_variant _ =
  let source = wrap_validator "DIM Loose\nACCEPT\n" in
  assert_reject_all_routes ~msg:"implicit DIM"
    { code = "ABAS-E2304"; line = 4; column = 5; filename = "implicit.abas" }
    source

(* ------------------------------------------------------------------ *)
(* Adjacent accepted neighborhoods                                     *)
(* ------------------------------------------------------------------ *)

let test_adjacent_integer_literal _ =
  let source =
    wrap_context_validator
      "DIM Label AS Integer\nLabel = 10\nREQUIRE Label = 10\nACCEPT\n"
  in
  assert_library_accept ~msg:"integer literal + nominal Label" source

let test_adjacent_if_for _ =
  let source =
    wrap_validator_with_types
      [ "TYPE Values AS LIST OF Integer MAX 8" ]
      "PARAMETER Items AS Values\n\
       PARAMETER Flag AS Boolean\n\
       IF Flag THEN\n\
       FOR EACH Item IN Items\n\
       REQUIRE Item > 0\n\
       NEXT Item\n\
       ACCEPT\n\
       ELSE\n\
       REJECT \"no\"\n\
       END IF\n"
  in
  (* Lane 99 r8 (class (iii)): the IF/FOR EACH body over parameters has
     no lowering, so public check refuses it with compile's E2401 triple
     at the first statement (7:1). *)
  assert_check_reject ~msg:"IF/FOR EACH"
    { code = "ABAS-E2401"; line = 7; column = 1; filename = "ox-f07-ok.abas" }
    source

let test_adjacent_explicit_type _ =
  let source =
    wrap_context_validator
      "DIM Amount AS Integer\nAmount = 1\nREQUIRE Amount = 1\nACCEPT\n"
  in
  assert_library_accept ~msg:"explicit Integer DIM" source

(* Lane 99 r8 (class (iii)): a bare Boolean-parameter REQUIRE has no
   lowering, so public check refuses it with compile's E2401 triple at
   the first statement — the display-free spelling stays out of the
   non-goal triggers either way. *)
let test_adjacent_display_free_policy _ =
  let source =
    wrap_validator "PARAMETER Ready AS Boolean\nREQUIRE Ready = TRUE\nACCEPT\n"
  in
  assert_check_reject ~msg:"display-free REQUIRE/ACCEPT"
    { code = "ABAS-E2401"; line = 5; column = 1; filename = "ox-f07-ok.abas" }
    source

(** Identifier prefixes must not trip whole-word non-goal heads. *)
let test_identifier_prefix_non_triggers _ =
  let source =
    wrap_context_validator
      "DIM PRINTABLE AS Integer\n\
       DIM INPUT_HASH AS Integer\n\
       DIM LOOP_COUNT AS Integer\n\
       PRINTABLE = 1\n\
       INPUT_HASH = 2\n\
       LOOP_COUNT = 3\n\
       REQUIRE PRINTABLE = 1\n\
       REQUIRE INPUT_HASH = 2\n\
       REQUIRE LOOP_COUNT = 3\n\
       ACCEPT\n"
  in
  assert_library_accept ~msg:"PRINTABLE/INPUT_HASH/LOOP_COUNT identifiers" source;
  match A.Syntax_parser.parse ~filename:"prefix.abas" source with
  | Error error ->
      assert_failure
        ("prefix parse: " ^ A.Syntax.error_to_string error)
  | Ok _ ->
      let out = A.Surface.parse_and_compile source in
      (* With a SPENDING CONTEXT the arithmetic body lowers through the
         general route; the non-goal is that the prefix names are not
         classified as E2305/E2306. *)
      let joined =
        String.concat "\n"
          (List.map Diagnostic.to_string out.diagnostics)
      in
      assert_bool "prefix not E2305" (not (contains ~sub:"ABAS-E2305" joined));
      assert_bool "prefix not E2306" (not (contains ~sub:"ABAS-E2306" joined))

let suite =
  "ox_f07_nongoal_negatives"
  >::: [ "line_number" >:: test_line_number;
         "goto" >:: test_goto;
         "on_error" >:: test_on_error;
         "variant" >:: test_variant;
         "print" >:: test_print;
         "do_loop" >:: test_do_loop;
         "implicit_dim_variant" >:: test_implicit_dim_variant;
         "adjacent_integer_literal" >:: test_adjacent_integer_literal;
         "adjacent_if_for" >:: test_adjacent_if_for;
         "adjacent_explicit_type" >:: test_adjacent_explicit_type;
         "adjacent_display_free_policy" >:: test_adjacent_display_free_policy;
         "identifier_prefix_non_triggers" >:: test_identifier_prefix_non_triggers ]

let () = run_test_tt_main suite
