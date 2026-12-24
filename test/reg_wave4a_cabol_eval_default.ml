(** Wave 4A defect 1: EVALUATE / EVALUATE MATCHING / SEARCH without a
    default arm ([WHEN OTHER] / [AT END]) must still run the
    post-statement continuation on the no-match fallthrough. The
    lowering treated a missing default as vacuously terminating
    ([None -> true] in the [all_term] computation), so the statement
    lowered in tail position and the fallthrough branch produced
    [unit] instead of the continuation: a [REJECT] after
    [END-EVALUATE] / [END-SEARCH] was silently skipped and the
    validator ACCEPTED past it.

    Every cell compiles in-process (via [Cir_fixture] +
    [compile_from_cps]) at -O1 and -O3 and evaluates with the real
    [pluc] on PATH (fail closed when absent). [+]: a matching arm
    runs and the continuation still runs. [-]: a non-matching
    statement without a default runs the continuation (and rejects
    when the continuation rejects). [reg]: an explicit
    [WHEN OTHER] / [AT END] behaves as before. *)

open OUnit2

module Parse = Cabol_parser.Parse
module Field_analysis = Cabol_cps.Field_analysis
module Backend = Cabol_backend
module Opt = Cabol_common.Optimization_level

let require_pluc () =
  match Sys.getenv_opt "PATH" with
  | None -> assert_failure "PATH is not set; cannot find pluc"
  | Some _ -> (
      match Unix.system "command -v pluc >/dev/null 2>&1" with
      | Unix.WEXITED 0 -> ()
      | _ -> assert_failure "pluc is not on PATH")

let txinfo =
  "Constr 0 [List [], List [], List [], I 0, Map [], List [], Map [], \
   Constr 0 [Constr 0 [Constr 1 [I 0], Constr 1 []], Constr 0 [Constr 2 \
   [], Constr 1 []]], List [], Map [], Map [], Constr 0 [B #00], Map \
   [], List [], Constr 1 [], I 0]"

let datum_arg d =
  Printf.sprintf
    "(con data (Constr 0 [%s, Constr 0 [], Constr 1 [Constr 0 [B #00, I \
     0], Constr 0 [%s]]]))"
    txinfo d

let d0 = datum_arg "Constr 0 [I 0]"
let d_match = datum_arg "Constr 0 [Constr 0 [I 42]]"

let compile_source ~label ~optimization ~source =
  match Parse.parse_string ~filename:(label ^ ".cabol") source with
  | Error err ->
      assert_failure
        (Printf.sprintf "%s: parse error: %s" label
           (Parse.format_error err))
  | Ok program -> (
      let cps, _synthetic_locs = Cir_fixture.lower_with_locations program in
      let field_info = Field_analysis.analyze_program program cps in
      let input : Backend.Backend_input.t =
        {
          program = cps;
          source_files =
            [ { path = label ^ ".cabol"; content = Some source } ];
          field_strategy = Backend.Backend_input.Cabol_fields field_info;
          language_id = "cabol";
          language_version = "0.0.0";
          purpose = None;
          source_map_locs = None;
        }
      in
      let config =
        { (Backend.Backend_config.default ()) with optimization }
      in
      let outcome = Backend.Compile.compile_from_cps config input in
      match outcome.artifacts with
      | Some arts -> arts.Backend.Backend_artifacts.uplc_text
      | None ->
          assert_failure
            (Printf.sprintf "%s: compile failed: %s" label
               (String.concat "; "
                  (List.map Backend.Diagnostic.to_string
                     outcome.diagnostics))))

let read_file path =
  let ic = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () ->
      let n = in_channel_length ic in
      let buf = Bytes.create n in
      really_input ic buf 0 n;
      Bytes.to_string buf)

let eval_uplc uplc_text arg =
  let uplc_path = Filename.temp_file "w4a_eval_" ".uplc" in
  Fun.protect
    ~finally:(fun () -> try Sys.remove uplc_path with Sys_error _ -> ())
    (fun () ->
      let output = open_out_bin uplc_path in
      Fun.protect
        ~finally:(fun () -> close_out_noerr output)
        (fun () -> output_string output uplc_text);
      let stdout_path = Filename.temp_file "w4a_eval_" ".out" in
      let stderr_path = Filename.temp_file "w4a_eval_" ".err" in
      Fun.protect
        ~finally:(fun () ->
          (try Sys.remove stdout_path with Sys_error _ -> ());
          (try Sys.remove stderr_path with Sys_error _ -> ()))
        (fun () ->
          let status =
            Sys.command
              (Printf.sprintf "pluc --timeout 60 %s --arg %s > %s 2>%s"
                 (Filename.quote uplc_path) (Filename.quote arg)
                 (Filename.quote stdout_path) (Filename.quote stderr_path))
          in
          let err =
            try read_file stderr_path with Sys_error _ -> ""
          in
          (status, read_file stdout_path ^ "\n[stderr]\n" ^ err)))

let first_line s =
  match String.split_on_char '\n' (String.trim s) with
  | first :: _ -> String.trim first
  | [] -> ""

let int_want n = Printf.sprintf "(program 1.1.0 (con integer %d))" n

let check_value ~label ~source ~arg ~want _ =
  require_pluc ();
  List.iter
    (fun (oname, optimization) ->
      let uplc = compile_source ~label ~optimization ~source in
      let status, out = eval_uplc uplc arg in
      let tag = label ^ "-" ^ oname in
      assert_bool
        (Printf.sprintf "%s: expected ACCEPT (status 0), got %d out %s" tag
           status
           (String.sub out 0 (min 200 (String.length out))))
        (status = 0);
      assert_equal ~msg:(tag ^ ": value") want (first_line out))
    [ ("o1", Opt.O1); ("o3", Opt.O3) ]

let check_accept_unit ~label ~source ~arg _ =
  require_pluc ();
  List.iter
    (fun (oname, optimization) ->
      let uplc = compile_source ~label ~optimization ~source in
      let status, out = eval_uplc uplc arg in
      assert_bool
        (Printf.sprintf "%s-%s: expected ACCEPT (status 0), got %d out %s"
           label oname status
           (String.sub out 0 (min 200 (String.length out))))
        (status = 0))
    [ ("o1", Opt.O1); ("o3", Opt.O3) ]

let check_reject ~label ~source ~arg _ =
  require_pluc ();
  List.iter
    (fun (oname, optimization) ->
      let uplc = compile_source ~label ~optimization ~source in
      let status, _out = eval_uplc uplc arg in
      assert_bool
        (Printf.sprintf "%s-%s: expected REJECT (nonzero pluc status), got %d"
           label oname status)
        (status <> 0))
    [ ("o1", Opt.O1); ("o3", Opt.O3) ]

let prog ~id source =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. %s.
SCRIPT-PURPOSE. SPENDING.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
COMPILER-TARGET. CARDANO-UPLC-V3.
%s
END CONTRACT %s.
|}
    id source id

let std_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(3) VALUE 0.
01 I PIC 9(3) VALUE 0.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

let search_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(3) VALUE 0.
01 TBL.
05 NUMS PIC 9(3) OCCURS 3 TIMES VALUE ZERO.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 FILLER PIC X(1).
05 FILLER PIC X(1).
05 SCRIPT-INFO.
10 INPUT-DATA.
15 UNUSED PIC 9.
PROCEDURE DIVISION.
|}

let matching_prelude =
  {|DATA DIVISION.
WORKING-STORAGE SECTION.
01 N PIC 9(3) VALUE 0.
01 I PIC 9(3) VALUE 0.
01 M PIC 9(3).
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 TX.
10 FILLER PIC X.
05 RDM.
10 FILLER PIC X.
05 SCRIPT-INFO.
10 DATUM.
15 D USAGE DATA.
PROCEDURE DIVISION.
|}

let eval_nomatch_cont =
  prog ~id:"W4A-EVAL-NOMATCH"
    (std_prelude
   ^ {|MAIN-LOGIC.
       MOVE 7 TO I.
       EVALUATE I WHEN 0 GOBACK RETURNING 1 END-EVALUATE.
       MOVE 99 TO N.
       GOBACK RETURNING N.
|})

let eval_match_cont =
  prog ~id:"W4A-EVAL-MATCH"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE I WHEN 0 GOBACK RETURNING 1 END-EVALUATE.
       MOVE 99 TO N.
       GOBACK RETURNING N.
|})

let eval_nomatch_reject =
  prog ~id:"W4A-EVAL-NOMATCH-REJECT"
    (std_prelude
   ^ {|MAIN-LOGIC.
       MOVE 7 TO I.
       EVALUATE I WHEN 0 ACCEPT WHEN 1 ACCEPT END-EVALUATE.
       REJECT.
|})

let eval_match_accept =
  prog ~id:"W4A-EVAL-MATCH-ACCEPT"
    (std_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE I WHEN 0 ACCEPT WHEN 1 ACCEPT END-EVALUATE.
       REJECT.
|})

let eval_other_reg =
  prog ~id:"W4A-EVAL-OTHER"
    (std_prelude
   ^ {|MAIN-LOGIC.
       MOVE 7 TO I.
       EVALUATE I WHEN 0 ADD 1 TO N WHEN OTHER ADD 5 TO N END-EVALUATE.
       ADD 10 TO N.
       GOBACK RETURNING N.
|})

let search_nomatch_cont =
  prog ~id:"W4A-SEARCH-NOMATCH"
    (search_prelude
   ^ {|MAIN-LOGIC.
       MOVE 5 TO NUMS(1).
       MOVE 6 TO NUMS(2).
       MOVE 7 TO NUMS(3).
       SEARCH NUMS WHEN NUMS(NUMS_IDX) = 9 GOBACK RETURNING 1 END-SEARCH.
       MOVE 99 TO N.
       GOBACK RETURNING N.
|})

let search_match_cont =
  prog ~id:"W4A-SEARCH-MATCH"
    (search_prelude
   ^ {|MAIN-LOGIC.
       MOVE 5 TO NUMS(1).
       MOVE 6 TO NUMS(2).
       MOVE 7 TO NUMS(3).
       SEARCH NUMS WHEN NUMS(NUMS_IDX) = 6 GOBACK RETURNING 1 END-SEARCH.
       MOVE 99 TO N.
       GOBACK RETURNING N.
|})

let search_nomatch_reject =
  prog ~id:"W4A-SEARCH-NOMATCH-REJECT"
    (search_prelude
   ^ {|MAIN-LOGIC.
       MOVE 5 TO NUMS(1).
       SEARCH NUMS WHEN NUMS(NUMS_IDX) = 9 ACCEPT END-SEARCH.
       REJECT.
|})

let search_atend_reg =
  prog ~id:"W4A-SEARCH-ATEND"
    (search_prelude
   ^ {|MAIN-LOGIC.
       MOVE 5 TO NUMS(1).
       SEARCH NUMS AT END ADD 3 TO N WHEN NUMS(NUMS_IDX) = 9 ADD 2 TO N END-SEARCH.
       ADD 100 TO N.
       GOBACK RETURNING N.
|})

let matching_match_cont =
  prog ~id:"W4A-MATCHING-MATCH"
    (matching_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE MATCHING D WHEN CONSTR 0 (M) GOBACK RETURNING 1 END-EVALUATE.
       MOVE 99 TO N.
       GOBACK RETURNING N.
|})

let matching_nomatch_cont =
  prog ~id:"W4A-MATCHING-NOMATCH"
    (matching_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE MATCHING D WHEN CONSTR 1 (M) GOBACK RETURNING 1 END-EVALUATE.
       MOVE 99 TO N.
       GOBACK RETURNING N.
|})

let matching_nomatch_reject =
  prog ~id:"W4A-MATCHING-NOMATCH-REJECT"
    (matching_prelude
   ^ {|MAIN-LOGIC.
       EVALUATE MATCHING D WHEN CONSTR 1 (M) ACCEPT END-EVALUATE.
       REJECT.
|})

let suite =
  "reg_wave4a_cabol_eval_default"
  >::: [
         "eval-matching-arm-terminates"
         >:: check_value ~label:"eval-match" ~source:eval_match_cont
               ~arg:d0 ~want:(int_want 1);
         "eval-nomatch-without-other-runs-continuation"
         >:: check_value ~label:"eval-nomatch" ~source:eval_nomatch_cont
               ~arg:d0 ~want:(int_want 99);
         "eval-nomatch-without-other-never-accepts-past-reject"
         >:: check_reject ~label:"eval-nomatch-reject"
               ~source:eval_nomatch_reject ~arg:d0;
         "eval-match-accepts"
         >:: check_accept_unit ~label:"eval-match-accept"
               ~source:eval_match_accept ~arg:d0;
         "eval-when-other-regression"
         >:: check_value ~label:"eval-other" ~source:eval_other_reg ~arg:d0
               ~want:(int_want 15);
         "search-matching-arm-terminates"
         >:: check_value ~label:"search-match" ~source:search_match_cont
               ~arg:d0 ~want:(int_want 1);
         "search-nomatch-without-at-end-runs-continuation"
         >:: check_value ~label:"search-nomatch" ~source:search_nomatch_cont
               ~arg:d0 ~want:(int_want 99);
         "search-nomatch-without-at-end-never-accepts-past-reject"
         >:: check_reject ~label:"search-nomatch-reject"
               ~source:search_nomatch_reject ~arg:d0;
         "search-at-end-regression"
         >:: check_value ~label:"search-atend" ~source:search_atend_reg
               ~arg:d0 ~want:(int_want 103);
         "matching-matching-arm-terminates"
         >:: check_value ~label:"matching-match" ~source:matching_match_cont
               ~arg:d_match ~want:(int_want 1);
         "matching-nomatch-without-other-runs-continuation"
         >:: check_value ~label:"matching-nomatch"
               ~source:matching_nomatch_cont ~arg:d_match
               ~want:(int_want 99);
         "matching-nomatch-without-other-never-accepts-past-reject"
         >:: check_reject ~label:"matching-nomatch-reject"
               ~source:matching_nomatch_reject ~arg:d_match;
       ]

let () = run_test_tt_main suite
