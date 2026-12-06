(** Paradigm guardrail matrix (OPEN-WORLD-GOLDEN-SPEC §3, AdaBasic column)
    and the located-diagnostic contract.

    Positive: [TYPE .. END TYPE], [SELECT CASE], [FOR EACH .. IF .. NEXT],
    [IN] membership, case-insensitive spelling. Negative: every hard-refused
    drift token ([FROM], [WHERE], [JOIN], bare [SELECT], [GOTO], [GOSUB],
    plus the other LINQ/SQL words), implicit [Variant] coercions, and the
    structural rules (termination, scoping, static bounds) each fail with
    their code at a source location. *)

open OUnit2
open Ab_support

let wrap body =
  "CONTRACT T\nTARGET Cardano.PlutusV3\n" ^ body ^ "\nEND CONTRACT\n"

let validator body =
  wrap ("VALIDATOR Main SPENDING CONTEXT Ctx\n" ^ body ^ "\nEND VALIDATOR")

let located ~code ?line source =
  let d = expect_error ~code ~filename:"g.abas" source in
  match (line, d.D.primary) with
  | Some l, Some p ->
      assert_equal ~msg:(code ^ " line") ~printer:string_of_int l p.D.line_start
  | _ -> ()

(* ---- Hard-refused drift tokens ------------------------------------ *)

let test_linq_sql_words _ =
  List.iter
    (fun (word, usage) ->
      located ~code:"ABAS-E2301" ~line:5
        (validator ("  DIM X AS Integer = 1\n" ^ usage))
      |> ignore;
      ignore word)
    [
      ("FROM", "  FROM O IN Ctx.Outputs");
      ("WHERE", "  REQUIRE X WHERE X > 0");
      ("JOIN", "  JOIN Ctx.Outputs");
      ("GROUP", "  GROUP Ctx.Outputs");
      ("ORDER", "  ORDER Ctx.Outputs");
      ("HAVING", "  HAVING X");
    ];
  (* case-insensitive refusal *)
  located ~code:"ABAS-E2301" (validator "  from O in Ctx.Outputs")

let test_bare_select _ =
  located ~code:"ABAS-E2303" ~line:5
    (validator "  DIM X AS Integer = 1\n  SELECT X FROM Ctx.Outputs");
  (* SELECT CASE and END SELECT are authentic and stay valid *)
  ignore
    (compile_text ~filename:"g.abas" O.O1
       (validator
          "  DIM X AS Integer = 1\n  SELECT CASE X\n    CASE 1\n      ACCEPT\n    CASE ELSE\n      REJECT\n  END SELECT"))

let test_goto_gosub _ =
  located ~code:"ABAS-E2302" ~line:5
    (validator "  DIM X AS Integer = 1\n  GOTO Done\n  ACCEPT");
  located ~code:"ABAS-E2302" (validator "  GOSUB Helper\n  ACCEPT")

let test_drift_words_are_inert_in_comments_and_strings _ =
  ignore
    (compile_text ~filename:"g.abas" O.O1
       (validator
          "  ' FROM WHERE JOIN GOTO in a comment\n  REJECT \"SELECT FROM WHERE\""))

let test_no_variant_coercion _ =
  located ~code:"ABAS-E2308" (validator "  DIM V AS Variant = 1\n  ACCEPT");
  located ~code:"ABAS-E2308" (validator "  DIM V AS Object = 1\n  ACCEPT");
  located ~code:"ABAS-E2308" ~line:4
    (validator "  DIM B AS Boolean = 1\n  ACCEPT");
  located ~code:"ABAS-E2308" (validator "  DIM I AS Integer = TRUE\n  ACCEPT");
  located ~code:"ABAS-E2308" (validator "  REQUIRE 1\n  ACCEPT");
  located ~code:"ABAS-E2308" (validator "  DIM I AS Integer = 1 + TRUE\n  ACCEPT");
  located ~code:"ABAS-E2308"
    (validator "  DIM I AS Integer = 1\n  I = FALSE\n  ACCEPT");
  located ~code:"ABAS-E2308"
    (validator "  REQUIRE 1 = TRUE\n  ACCEPT")

(* ---- Surface rules ------------------------------------------------- *)

let test_syntax_errors _ =
  located ~code:"ABAS-E2108" ~line:5
    (validator "  DIM X AS Integer = 1\n  IF X = 1 THEN ACCEPT\n  ACCEPT");
  located ~code:"ABAS-E2105" ~line:4 (validator "  DIM X AS Integer\n  ACCEPT");
  located ~code:"ABAS-E2103"
    (validator "  IF TRUE THEN\n    ACCEPT\n  ACCEPT");
  located ~code:"ABAS-E2104" (validator "  DIM End AS Integer = 1\n  ACCEPT");
  located ~code:"ABAS-E2104" (validator "  DIM _tmp AS Integer = 1\n  ACCEPT");
  located ~code:"ABAS-E2102" (validator "  REQUIRE 1 ! 2\n  ACCEPT");
  located ~code:"ABAS-E2101" (validator "  REJECT \"unterminated\n")

let test_decl_errors _ =
  let e ~code body = located ~code (wrap body) in
  e ~code:"ABAS-E2210" "FUNCTION F() AS Integer\n  RETURN 1\nEND FUNCTION";
  e ~code:"ABAS-E2202"
    "TYPE A CONSTR 0\n  X AS Missing\nEND TYPE\nVALIDATOR M SPENDING\n  ACCEPT\nEND VALIDATOR";
  e ~code:"ABAS-E2201"
    "TYPE A CONSTR 0\n  X AS Integer\nEND TYPE\nTYPE a CONSTR 0\n  Y AS Integer\nEND TYPE\nVALIDATOR M SPENDING\n  ACCEPT\nEND VALIDATOR";
  e ~code:"ABAS-E2201"
    "CHOICE C\n  CASE A CONSTR 0\n  CASE B CONSTR 0\nEND CHOICE\nVALIDATOR M SPENDING\n  ACCEPT\nEND VALIDATOR";
  located ~code:"ABAS-E2200"
    "CONTRACT T\nTARGET Cardano.PlutusV2\nVALIDATOR M SPENDING\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_scoping _ =
  located ~code:"ABAS-E2205" (validator "  REQUIRE Nope = 1\n  ACCEPT");
  located ~code:"ABAS-E2201"
    (validator "  DIM X AS Integer = 1\n  DIM x AS Integer = 2\n  ACCEPT");
  located ~code:"ABAS-E2206"
    (validator "  PARAMETER P AS Integer\n  P = 3\n  ACCEPT") |> ignore

let test_parameter_assignment _ =
  located ~code:"ABAS-E2206"
    "CONTRACT T\nTARGET Cardano.PlutusV3\nVALIDATOR M SPENDING CONTEXT Ctx\n  PARAMETER P AS Integer\n  P = 3\n  ACCEPT\nEND VALIDATOR\nEND CONTRACT\n"

let test_loop_variable_scope _ =
  located ~code:"ABAS-E2205"
    (validator
       "  DIM T AS Integer = 0\n  FOR EACH O IN Ctx.Outputs\n    T = T + 1\n  NEXT O\n  REQUIRE O.Lovelace > 0\n  ACCEPT")

(* ---- Termination and structure ------------------------------------ *)

let test_termination _ =
  located ~code:"ABAS-E2410" (validator "  REQUIRE TRUE");
  located ~code:"ABAS-E2410"
    (validator "  IF TRUE THEN\n    ACCEPT\n  END IF");
  located ~code:"ABAS-E2411" ~line:5
    (validator "  ACCEPT\n  REQUIRE TRUE");
  located ~code:"ABAS-E2412"
    (wrap
       "FUNCTION F(X AS Integer) AS Integer\n  IF X > 0 THEN\n    RETURN 1\n  END IF\nEND FUNCTION\nVALIDATOR M SPENDING\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2414"
    (wrap
       "FUNCTION F() AS Integer\n  ACCEPT\nEND FUNCTION\nVALIDATOR M SPENDING\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2414" (validator "  RETURN 1")

let test_static_bounds _ =
  located ~code:"ABAS-E2430"
    (validator
       "  DIM N AS Integer = Ctx.Redeemer\n  FOR i = 1 TO N\n  NEXT i\n  ACCEPT");
  located ~code:"ABAS-E2432"
    (validator "  FOR i = 1 TO 1000\n  NEXT i\n  ACCEPT");
  located ~code:"ABAS-E2430" (validator "  FOR i = 1 TO 3 STEP 0\n  NEXT i\n  ACCEPT");
  located ~code:"ABAS-E2431"
    (validator
       "  FOR EACH O IN Ctx.Outputs\n    ACCEPT\n  NEXT O\n  ACCEPT");
  (* helpers cannot recurse (statically terminating) *)
  match
    Cabol_adabasic.Adabasic.compile ~filename:"g.abas"
      (wrap
         "FUNCTION F(X AS Integer) AS Integer\n  RETURN F(X)\nEND FUNCTION\nVALIDATOR M SPENDING\n  REQUIRE F(1) = 1\n  ACCEPT\nEND VALIDATOR")
  with
  | Error _ -> ()
  | Ok _ -> assert_failure "recursive helper must be rejected"

let test_context_rules _ =
  located ~code:"ABAS-E2312"
    (validator "  REQUIRE Ctx.Redeemer = 1\n  ACCEPT");
  located ~code:"ABAS-E2313"
    (wrap
       "VALIDATOR M MINTING CONTEXT Ctx\n  DIM D AS Integer = Ctx.Datum\n  ACCEPT\nEND VALIDATOR");
  located ~code:"ABAS-E2311" (validator "  REQUIRE Ctx.Nonsense = 1\n  ACCEPT");
  located ~code:"ABAS-E2314"
    (validator
       "  REQUIRE PaymentKeyHash(\"abcd\") IN Ctx.Signers\n  ACCEPT");
  located ~code:"ABAS-E2314"
    (validator "  REQUIRE PaymentKeyHash(\"zz\") IN Ctx.Signers\n  ACCEPT")

let test_validator_selection _ =
  let src =
    wrap
      "VALIDATOR A SPENDING\n  ACCEPT\nEND VALIDATOR\nVALIDATOR B SPENDING\n  ACCEPT\nEND VALIDATOR"
  in
  located ~code:"ABAS-E2502" src;
  (match
     Cabol_adabasic.Adabasic.compile ~validator:"Nope" ~filename:"g.abas" src
   with
  | Error ds ->
      assert_bool "ABAS-E2501"
        (List.exists (fun (d : D.t) -> d.D.code = "ABAS-E2501") ds)
  | Ok _ -> assert_failure "unknown validator must be rejected");
  ignore (compile_text ~validator:"b" ~filename:"g.abas" O.O1 src)

(* ---- Authentic constructs compile --------------------------------- *)

let test_authentic_constructs _ =
  ignore
    (compile_text ~filename:"g.abas" O.O3
       (wrap
          {|
TYPE Bid CONSTR 0
  Bidder AS PaymentKeyHash
  Amount AS Lovelace
END TYPE
CHOICE Opt
  CASE Some1(B AS Bid) CONSTR 0
  CASE None1           CONSTR 1
END CHOICE
ENUM Mode
  Fast
  Slow
END ENUM
VALIDATOR M SPENDING CONTEXT Ctx
  DIM O AS Opt = Ctx.Redeemer
  SELECT CASE O
    CASE Some1(B)
      REQUIRE B.Bidder IN Ctx.Signers
      ACCEPT
    CASE None1
      REJECT
  END SELECT
END VALIDATOR|}))

let suite =
  "adabasic_guardrails"
  >::: [
        "linq-sql-words" >:: test_linq_sql_words;
        "bare-select" >:: test_bare_select;
        "goto-gosub" >:: test_goto_gosub;
        "drift-words-inert-in-comments-strings"
        >:: test_drift_words_are_inert_in_comments_and_strings;
        "no-variant-coercion" >:: test_no_variant_coercion;
        "syntax-errors" >:: test_syntax_errors;
        "declaration-errors" >:: test_decl_errors;
        "scoping" >:: test_scoping;
        "parameter-assignment" >:: test_parameter_assignment;
        "loop-variable-scope" >:: test_loop_variable_scope;
        "termination" >:: test_termination;
        "static-bounds" >:: test_static_bounds;
        "context-rules" >:: test_context_rules;
        "validator-selection" >:: test_validator_selection;
        "authentic-constructs" >:: test_authentic_constructs;
      ]

let () = run_test_tt_main suite
