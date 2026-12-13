(* reg_WOB_semantics — DEFECT-REMEDIATION-PACKET-2026-09-27 WO-B (mid items).

   Value-level regressions (packet §4) for:
   - DEF-B-06: [expr IN array] swapped args + no Data lift.
   - DEF-B-07: CALL … RETURNING invisible to loop mutation threading.
   - DEF-B-08: INSPECT … TALLYING compared a raw WS scalar against Data
     elements.
   - DEF-B-09: literal "self" binders capturable by a user variable of
     the same (lowercase) name.
   - DEF-B-10: case-sensitive variable lookup / accumulator filtering. *)

open OUnit2

let default_sc () =
  Cabol_kernel.Sc_fixture.to_script_context_data
    (Cabol_kernel.Sc_fixture.c01_accept_fixture ())

let compile_and_eval ?(level = Cabol_common.Optimization_level.O0) ?sc source =
  let sc =
    match sc with Some sc -> sc | None -> default_sc ()
  in
  match Cabol_parser.Parse.parse_string ~filename:"reg-wob-sem.cabol" source with
  | Error err -> `Parse (Cabol_parser.Parse.format_error err)
  | Ok ast -> (
      try
        let cps_prog = Cir_fixture.lower ast in
        let check = Cabol_cps.Cps_validator.validate_program cps_prog in
        if check.Cabol_cps.Cps_validator.errors <> [] then
          `Cps ("cps validator: "
               ^ String.concat "; "
                   (List.map Cabol_cps.Cps_validator.string_of_issue
                      check.Cabol_cps.Cps_validator.errors))
        else
          let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
          let input : Cabol_backend.Backend_input.t =
            {
              program = cps_prog;
              source_files = [];
              field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
              language_id = "cabol";
              language_version = "0.0.0";
              purpose = None;
              source_map_locs = None;
            }
          in
          let c = Cabol_backend.Backend_config.default () in
          let config =
            { c with Cabol_backend.Backend_config.optimization = level }
          in
          match (Cabol_backend.Compile.compile_from_cps config input).artifacts with
          | None -> `Compile_failed
          | Some arts -> (
              match
                Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc
              with
              | Cabol_backend.Eval_reference.Success _ -> `Accepted
              | Cabol_backend.Eval_reference.Failure msg -> `Rejected msg
              | Cabol_backend.Eval_reference.Unsupported msg -> `Unsupported msg)
      with e -> `Exn (Printexc.to_string e))

let show = function
  | `Parse e -> "parse: " ^ e
  | `Cps e -> e
  | `Compile_failed -> "compile failed"
  | `Rejected msg -> "rejected: " ^ msg
  | `Unsupported msg -> "unsupported: " ^ msg
  | `Accepted -> "accepted"
  | `Exn e -> "exn: " ^ e

let expect_accept name outcome =
  match outcome with
  | `Accepted -> ()
  | other -> assert_failure (Printf.sprintf "%s: expected accept, got %s" name (show other))

let expect_reject name outcome =
  match outcome with
  | `Rejected _ -> ()
  | other -> assert_failure (Printf.sprintf "%s: expected reject, got %s" name (show other))

(* ------------------------------------------------------------------ *)
(* DEF-B-06                                                            *)
(* ------------------------------------------------------------------ *)

let b06_source positive =
  Printf.sprintf
    {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-SEM-IN.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TAB PIC 9 OCCURS 4 TIMES.
PROCEDURE DIVISION.
    MAIN-LOGIC.
        IF %d IN WS-TAB
            ACCEPT
        ELSE
            REJECT BECAUSE "not found"
        END-IF.
END CONTRACT REG-WOB-SEM-IN.
|}
    (if positive then 0 else 7)

(* WS-TAB's elements default to Data [I 0]; the membership walk lifts the
   scalar item via the same EqualsData path as the CondContains sibling.
   Pre-fix the walker got [list; item] swapped against its [elem; list]
   parameters and never matched. *)
let test_b06_in_positive _ =
  expect_accept "B-06: 0 IN WS-TAB"
    (compile_and_eval (b06_source true))

let test_b06_in_negative _ =
  expect_reject "B-06: 7 IN WS-TAB"
    (compile_and_eval (b06_source false))

(* ------------------------------------------------------------------ *)
(* DEF-B-07                                                            *)
(* ------------------------------------------------------------------ *)

let b07_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-SEM-CALL.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE 0.
01 WS-DONE PIC 9 VALUE 0.
01 WS-MSG PIC X VALUE "A".
01 WS-D1 PIC X(32).
01 WS-D2 PIC X(32).
PROCEDURE DIVISION.
    MAIN-LOGIC.
        PERFORM UNTIL WS-DONE = 1
            CALL "sha256" USING WS-MSG RETURNING WS-D2
            MOVE WS-D2 TO WS-D1
            ADD 1 TO WS-I
            IF WS-I >= 1
                MOVE 1 TO WS-DONE
            END-IF
        END-PERFORM.
        CALL "sha256" USING WS-MSG RETURNING WS-D2.
        IF WS-D1 NOT = WS-D2
            REJECT BECAUSE "stale returning value"
        END-IF.
        ACCEPT.
END CONTRACT REG-WOB-SEM-CALL.
|}

(* Pre-fix WS-D2 was not threaded as a loop mutation, so WS-D1 captured
   the stale pre-loop binding while the post-loop recomputation wrote
   the real digest: the compare rejected. *)
let test_b07_call_returning_threaded _ =
  expect_accept "B-07: post-loop read of CALL RETURNING value"
    (compile_and_eval b07_source);
  expect_accept "B-07: same at O3"
    (compile_and_eval ~level:Cabol_common.Optimization_level.O3 b07_source)

(* ------------------------------------------------------------------ *)
(* DEF-B-08                                                            *)
(* ------------------------------------------------------------------ *)

let b08_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-SEM-INSPECT.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-TAB PIC 9 OCCURS 4 TIMES.
01 WS-CNT PIC 9(4) VALUE 0.
01 WS-NEEDLE PIC 9 VALUE 0.
PROCEDURE DIVISION.
    MAIN-LOGIC.
        INSPECT WS-TAB TALLYING WS-CNT FOR WS-NEEDLE.
        IF WS-CNT NOT = 4
            REJECT BECAUSE "tally mismatch"
        END-IF.
        ACCEPT.
END CONTRACT REG-WOB-SEM-INSPECT.
|}

(* Pre-fix the tally compared the raw WS scalar against Data elements,
   never matched, and counted 0. *)
let test_b08_tallying_counts_matches _ =
  expect_accept "B-08: INSPECT TALLYING counts 4 matches"
    (compile_and_eval b08_source);
  expect_accept "B-08: same at O3"
    (compile_and_eval ~level:Cabol_common.Optimization_level.O3 b08_source)

(* ------------------------------------------------------------------ *)
(* DEF-B-09                                                            *)
(* ------------------------------------------------------------------ *)

(* A user variable literally named lowercase "self": pre-fix the loop's
   fix-combinator bound the literal "self", capturing the user's
   reference inside the loop body (the ADD then saw the loop closure and
   faulted). Post-fix the binder is fresh and the user variable
   resolves. *)
let b09_source =
  {|IDENTIFICATION DIVISION.
CONTRACT-ID. REG-WOB-SEM-SELF.
ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
DATA DIVISION.
WORKING-STORAGE SECTION.
01 self PIC 9 VALUE 5.
01 WS-X PIC 9(4) VALUE 0.
01 WS-I PIC 9 VALUE 0.
PROCEDURE DIVISION.
    MAIN-LOGIC.
        PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
            ADD self TO WS-X
        END-PERFORM.
        IF WS-X = 15
            ACCEPT
        ELSE
            REJECT BECAUSE "captured self"
        END-IF.
END CONTRACT REG-WOB-SEM-SELF.
|}

let test_b09_user_self_not_captured _ =
  expect_accept "B-09: user variable named self survives the loop walker"
    (compile_and_eval b09_source)

(* ------------------------------------------------------------------ *)
(* DEF-B-10                                                            *)
(* ------------------------------------------------------------------ *)

(* WS variables bind by declared spelling in the program preamble (they
   are not in ctx.vars), so the cited fix is the ctx.vars lookup itself.
   Lane 69 r3 (user decision 2026-11-11, "names are case-sensitive")
   superseded the legacy case-insensitive match: [lookup_var] is exact,
   a case-variant reference never resolves through this fallback (the
   CBL-84 pre-pass refuses it first), and the exact spelling resolves
   to the bound name. *)
let test_b10_lookup_var_exact_case _ =
  let ctx =
    { Cabol_cps.Transform_context.vars = [ ("WS-TOTAL", "bound_name") ] }
  in
  assert_equal ~printer:(fun s -> "resolved: " ^ s)
    "bound_name" (Cabol_cps.Transform_context.lookup_var ctx "WS-TOTAL");
  assert_equal ~printer:(fun s -> "resolved: " ^ s)
    "ws-total" (Cabol_cps.Transform_context.lookup_var ctx "ws-total")

let suite =
  "reg-wob-semantics" >::: [
    "B-06: 30 IN VALUES accepts"
      >:: test_b06_in_positive;
    "B-06: 99 IN VALUES rejects"
      >:: test_b06_in_negative;
    "B-07: CALL RETURNING value visible after the loop"
      >:: test_b07_call_returning_threaded;
    "B-08: INSPECT TALLYING counts matches"
      >:: test_b08_tallying_counts_matches;
    "B-09: user variable named self is not captured"
      >:: test_b09_user_self_not_captured;
    "B-10: case-sensitive variable lookup"
      >:: test_b10_lookup_var_exact_case;
  ]

let () = run_test_tt_main suite
