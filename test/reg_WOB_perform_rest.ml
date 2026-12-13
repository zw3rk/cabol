(* reg_WOB_perform_rest — DEF-B-01.

   [PERFORM paragraph] splices the paragraph body through
   [replace_terminal_unit (sub body) (sub rest)]. When the body has no
   terminal [TValue VUnit] — e.g. the paragraph's last statement is an
   inline PERFORM VARYING/UNTIL whose term terminates in the loop's
   [TApp] invocation — [replace_terminal_unit] returned the body
   unchanged and the statements after the PERFORM were silently deleted
   from the program: the deleted statements' on-chain effects (here, a
   REJECT) never occurred.

   Value-level regression (packet §4): compile, evaluate in the in-tree
   host evaluator, assert the post-PERFORM REJECT now rejects at every
   optimization level; pre-fix the contract accepted. A structural
   companion asserts a mutating rest survives into the substituted CPS. *)

open OUnit2
open Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-wob-perform-rest.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let transform source = Cir_fixture.lower (parse source)

let compile_and_eval ~level source =
  let ast = parse source in
  let cps_prog = transform source in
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
  let config = { c with Cabol_backend.Backend_config.optimization = level } in
  match (Cabol_backend.Compile.compile_from_cps config input).artifacts with
  | None ->
      assert_failure
        ("compile_from_cps failed at "
         ^ Cabol_common.Optimization_level.to_string level)
  | Some arts ->
      let sc = Cabol_kernel.Sc_fixture.to_script_context_data
          (Cabol_kernel.Sc_fixture.c01_accept_fixture ()) in
      Cabol_backend.Eval_reference.evaluate_validator_with_data arts sc

let accepted = function
  | Cabol_backend.Eval_reference.Success _ -> true
  | _ -> false

let outcome_string o =
  Cabol_backend.Eval_reference.string_of_outcome o

let levels =
  [ Cabol_common.Optimization_level.O0;
    Cabol_common.Optimization_level.O1;
    Cabol_common.Optimization_level.O2;
    Cabol_common.Optimization_level.O3 ]

(* P's only statement is an inline PERFORM VARYING, so P's body term is
   the loop application — no terminal VUnit. MAIN performs P and then
   REJECTs; pre-fix the REJECT (and any statement after PERFORM P.) was
   dropped and the contract accepted. *)
let reject_rest_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-wob-perform-rest.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        PERFORM P.
        REJECT.

    P.
        PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
            CONTINUE
        END-PERFORM.

END CONTRACT review-wob-perform-rest.
|}

(* Paragraph ending in a chain: Q performs loop-paragraph P and MAIN
   performs Q — the drop is transitive through paragraph substitution. *)
let transitive_reject_rest_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-wob-perform-rest-transitive.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        PERFORM Q.
        REJECT.

    Q.
        PERFORM P.

    P.
        PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
            CONTINUE
        END-PERFORM.

END CONTRACT review-wob-perform-rest-transitive.
|}

let test_b01_reject_after_loop_paragraph_runs _ =
  List.iter
    (fun source ->
       List.iter
         (fun level ->
            let outcome = compile_and_eval ~level source in
            assert_bool
              (Printf.sprintf
                 "DEF-B-01: statements after PERFORM of a loop-ending \
                  paragraph must execute (REJECT fires) at %s; got %s"
                 (Cabol_common.Optimization_level.to_string level)
                 (outcome_string outcome))
             (not (accepted outcome)))
         levels)
    [ reject_rest_source; transitive_reject_rest_source ]

(* Structural companion: a rest that MUTATES must survive the splice.
   Pre-fix the whole rest vanished from the substituted CPS; post-fix
   the ADD's literal survives. (The value-level companion is the REJECT
   variant above — the accept-path outcome is identical pre/post fix,
   so the structural fingerprint is the observable here.) *)
let accept_rest_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-wob-perform-rest-accept.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-I PIC 9 VALUE 0.
01 WS-X PIC 9 VALUE 0.

PROCEDURE DIVISION.
    MAIN.
        PERFORM P.
        ADD 2 TO WS-X.
        IF WS-X = 2
            ACCEPT
        END-IF.
        REJECT.

    P.
        PERFORM VARYING WS-I FROM 1 BY 1 UNTIL WS-I > 3
            CONTINUE
        END-PERFORM.

END CONTRACT review-wob-perform-rest-accept.
|}

let rec strip = function TLocated (_, t) -> strip t | t -> t

let contains_vint n term =
  let hit = ref false in
  let walk () t =
    match strip t with
    | TValue (VInt v) when v = n -> hit := true
    | TValue (VInteger v) when Z.equal v (Z.of_int n) -> hit := true
    | _ -> ()
  in
  let rec fold f acc term =
    let acc = f acc term in
    match term with
    | TLocated (_, t) -> fold f acc t
    | TLet (_, e1, e2) | TLetCont (_, _, e1, e2) ->
        fold f (fold f acc e1) e2
    | TIf (c, t, e) -> fold f (fold f (fold f acc c) t) e
    | TSelect (e, _) | THalt e -> fold f acc e
    | TApp (fn, args) -> List.fold_left (fold f) (fold f acc fn) args
    | TContApp (_, args) | TPrimApp (_, args, _) ->
        List.fold_left (fold f) acc args
    | TConstr (_, fields) -> List.fold_left (fold f) acc fields
    | TCase (s, branches) ->
        List.fold_left (fold f) (fold f acc s) branches
    | TValue _ | TVar _ | TError _ -> acc
  in
  ignore (fold walk () term);
  !hit

let contains_unresolved_marker term =
  let hit = ref false in
  let walk () t =
    match strip t with
    | TVar v when String.length v >= 16
                 && String.sub v 0 16 = "__cabol_perform_" -> hit := true
    | _ -> ()
  in
  let rec fold f acc term =
    let acc = f acc term in
    match term with
    | TLocated (_, t) -> fold f acc t
    | TLet (_, e1, e2) | TLetCont (_, _, e1, e2) ->
        fold f (fold f acc e1) e2
    | TIf (c, t, e) -> fold f (fold f (fold f acc c) t) e
    | TSelect (e, _) | THalt e -> fold f acc e
    | TApp (fn, args) -> List.fold_left (fold f) (fold f acc fn) args
    | TContApp (_, args) | TPrimApp (_, args, _) ->
        List.fold_left (fold f) acc args
    | TConstr (_, fields) -> List.fold_left (fold f) acc fields
    | TCase (s, branches) ->
        List.fold_left (fold f) (fold f acc s) branches
    | TValue _ | TVar _ | TError _ -> acc
  in
  ignore (fold walk () term);
  !hit

let test_b01_mutating_rest_survives_substitution _ =
  let cps = transform accept_rest_source in
  (* transform_procedure substitutes markers before returning, so the
     entry body must carry the rest's ADD literal — a dropped rest would
     leave no VInt 2 anywhere. *)
  assert_bool
    "DEF-B-01: statements after PERFORM must survive into the CPS \
     (ADD's literal 2 present)"
    (contains_vint 2 cps.body);
  assert_bool
    "DEF-B-01: no paragraph marker may remain unresolved"
    (not (contains_unresolved_marker cps.body))

let () =
  run_test_tt_main
    ("reg-wob-perform-rest"
    >::: [
           "B-01: REJECT after loop-ending PERFORM fires at O0..O3"
             >:: test_b01_reject_after_loop_paragraph_runs;
           "B-01: mutating rest survives paragraph substitution"
             >:: test_b01_mutating_rest_survives_substitution;
         ])
