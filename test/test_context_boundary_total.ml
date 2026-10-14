(** The context boundary decodes totally and checks declared types.

    Every Data value that enters through the declared LINKAGE tree is
    tested for its kind before it is unwrapped, every record for its
    constructor tag and exact field count (a null test before every
    step), and every declared typed item as its type: USAGE INTEGER /
    POSIX-TIME an integer, BYTE-STRING bytes (any length), PAYMENT-KEY-HASH
    28 bytes (OCCURS DYNAMIC: a list of them, every element), POSIX-TIME-RANGE
    the interval and its lower bound. A malformed value ends in the
    script's own error term, never in a builtin fault.

    Evidence: compile through the [cabol compile] steps, evaluate with
    [Eval_reference] on script contexts. The fixture cases carry the verdict
    of PasCard's locked fixture on the same contexts ([Boundary_cases]). *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Eval = Cabol_backend.Eval_reference
module Backend = Cabol_backend

let read_file path =
  let channel = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let compile_cli ~label source =
  let program =
    match
      Cabol_parser.Parse.parse_string ~filename:(label ^ ".cabol") source
    with
    | Ok program -> program
    | Error err ->
        assert_failure
          (label ^ ": parse failed: " ^ Cabol_parser.Parse.format_error err)
  in
  (match Cabol_validation.Validator.validate_program program with
   | Cabol_validation.Validator.Valid -> ()
   | Cabol_validation.Validator.Invalid issues ->
       List.iter
         (fun (e : Cabol_validation.Validator.validation_error) ->
           if e.severity = Cabol_validation.Validator.Error then
             assert_failure (label ^ ": invalid: " ^ e.code ^ " " ^ e.message))
         issues);
  let cps = Cabol_cps.Transform.transform_program program in
  let field_info = Cabol_cps.Field_analysis.analyze_program program cps in
  let input : Backend.Backend_input.t =
    { program = cps;
      source_files = [];
      field_strategy = Backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None }
  in
  let outcome =
    Backend.Compile.compile_from_cps (Backend.Backend_config.default ()) input
  in
  match outcome.Backend.Compile.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (label ^ ": backend produced no artifacts")

(** What the script did: accepted, ended in its own error term, or hit a
    builtin fault (the message names the builtin). *)
type verdict = Accept | Explicit_reject | Fault of string

let verdict artifact data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success _ as outcome when Eval.is_unit_success outcome -> Accept
  | Eval.Success _ -> Fault "non-unit result"
  | Eval.Failure "error term" -> Explicit_reject
  | Eval.Failure message -> Fault message
  | Eval.Unsupported message -> assert_failure ("unsupported eval: " ^ message)

let show = function
  | Accept -> "accept"
  | Explicit_reject -> "reject(error term)"
  | Fault m -> "FAULT(" ^ m ^ ")"

let locked_fc01_src () =
  read_file "test/family/locked_fc01/family_vesting_claim.cabol"

(* ------------------------------------------------------------------ *)
(* The locked fixture: identical verdicts with PasCard on 137 contexts *)
(* ------------------------------------------------------------------ *)

let test_fixture_matches_pascard _ =
  let artifact = compile_cli ~label:"locked" (locked_fc01_src ()) in
  let wrong =
    List.filter_map
      (fun (name, data, pascard_accepts) ->
        let want = if pascard_accepts then Accept else Explicit_reject in
        let got = verdict artifact data in
        if got = want then None
        else Some (Printf.sprintf "%s: want %s, got %s" name (show want) (show got)))
      Boundary_cases.cases
  in
  assert_equal ~printer:(String.concat "\n") [] wrong;
  assert_bool "the table holds accepting and rejecting rows"
    (List.exists (fun (_, _, a) -> a) Boundary_cases.cases
     && List.exists (fun (_, _, a) -> not a) Boundary_cases.cases)

(* ------------------------------------------------------------------ *)
(* A second program: other declarations, same boundary                 *)
(* ------------------------------------------------------------------ *)

(** A reference of three declared items (FILLER, INTEGER, BYTE-STRING)
    and a datum of three (PAYMENT-KEY-HASH, BYTE-STRING, POSIX-TIME):
    not the fixture's shapes. *)
let second_src =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. SECOND-BOUNDARY.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.
             03 SIGNATORY
                PIC X(28) USAGE PAYMENT-KEY-HASH
                OCCURS DYNAMIC.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 THE-REF        USAGE DATA TAG 0.
                04 FILLER      USAGE DATA.
                04 REF-INDEX   USAGE INTEGER.
                04 REF-TAIL    USAGE BYTE-STRING.
             03 THE-DATUM      USAGE DATA TAG 0 OPTIONAL.
                04 OWNER
                   PIC X(28) USAGE PAYMENT-KEY-HASH.
                04 NOTE        USAGE BYTE-STRING.
                04 UNLOCK      USAGE POSIX-TIME.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       GO-ON.
           IF THE-DATUM IS NOT OMITTED
               VALIDATE SIGNATURE OF OWNER OF THE-DATUM
                   USING TX-INFO OF SCRIPT-CONTEXT
               VALIDATE TIME-RANGE OF TX-INFO OF SCRIPT-CONTEXT
                   IS AT OR AFTER UNLOCK OF THE-DATUM
               ACCEPT
           ELSE
               REJECT BECAUSE "DATUM IS REQUIRED"
           END-IF.
       END CONTRACT SECOND-BOUNDARY.
|}

open Boundary_cases

let owner = String.make 28 'o'
let finite_t t = c 1 [ i t ]
let bound_of ext closed = c 0 [ ext; c (if closed then 1 else 0) [] ]
let interval lower upper = c 0 [ lower; upper ]
let window_ok = interval (bound_of (finite_t 2000) true) (bound_of (c 2 []) true)

let tx_info ?(window = window_ok) ?(sigs = l [ b owner ]) () =
  c 0
    [ l []; l []; l []; i 0; m []; l []; m []; window; sigs; m []; m [];
      b (String.make 32 't'); m []; l []; c 1 []; c 1 [] ]

let ref_ok = c 0 [ b "t"; i 3; b "tail" ]
let datum_ok = c 0 [ b owner; b "note"; i 1000 ]

let ctx ?(tx = tx_info ()) ?(ref_ = ref_ok) ?(maybe = c 0 [ datum_ok ]) () =
  c 0 [ tx; i 0; c 1 [ ref_; maybe ] ]

let test_second_program _ =
  let artifact = compile_cli ~label:"second" second_src in
  let check (label, data, want) =
    let got = verdict artifact data in
    assert_equal ~msg:label ~printer:show want got
  in
  List.iter check
    [ (* well-formed: accepts, or reaches the contract's own decision *)
      "well-formed", ctx (), Accept;
      "several signers, owner last",
      ctx ~tx:(tx_info ~sigs:(l [ b (String.make 28 'x'); b owner ]) ()) (),
      Accept;
      "open lower bound", ctx ~tx:(tx_info ~window:(interval
        (bound_of (finite_t 1000) false) (bound_of (c 2 []) true)) ()) (),
      Accept;
      "unsigned", ctx ~tx:(tx_info ~sigs:(l []) ()) (), Explicit_reject;
      "NegInf lower bound (the reading statement fails it closed)",
      ctx ~tx:(tx_info ~window:(interval
        (bound_of (c 0 []) true) (bound_of (c 2 []) true)) ()) (),
      Explicit_reject;
      "negative index and empty tail",
      ctx ~ref_:(c 0 [ b ""; i (-1); b "" ]) (), Accept;
      (* the spent reference: count, kind of each declared item *)
      "ref with two fields", ctx ~ref_:(c 0 [ b "t"; i 3 ]) (), Explicit_reject;
      "ref with four fields",
      ctx ~ref_:(c 0 [ b "t"; i 3; b "tail"; i 0 ]) (), Explicit_reject;
      "ref index is bytes", ctx ~ref_:(c 0 [ b "t"; b "3"; b "tail" ]) (),
      Explicit_reject;
      "ref tail is an integer", ctx ~ref_:(c 0 [ b "t"; i 3; i 0 ]) (),
      Explicit_reject;
      "ref is an integer", ctx ~ref_:(i 0) (), Explicit_reject;
      (* the datum: count, kind and length of each declared item *)
      "datum with two fields", ctx ~maybe:(c 0 [ c 0 [ b owner; b "n" ] ]) (),
      Explicit_reject;
      "datum with four fields",
      ctx ~maybe:(c 0 [ c 0 [ b owner; b "n"; i 1000; i 0 ] ]) (),
      Explicit_reject;
      "owner of 27 bytes",
      ctx ~maybe:(c 0 [ c 0 [ b (String.make 27 'o'); b "n"; i 1000 ] ]) (),
      Explicit_reject;
      "owner is an integer",
      ctx ~maybe:(c 0 [ c 0 [ i 0; b "n"; i 1000 ] ]) (), Explicit_reject;
      "note is an integer",
      ctx ~maybe:(c 0 [ c 0 [ b owner; i 0; i 1000 ] ]) (), Explicit_reject;
      "unlock is bytes",
      ctx ~maybe:(c 0 [ c 0 [ b owner; b "n"; b "1000" ] ]) (),
      Explicit_reject;
      "datum is an integer", ctx ~maybe:(c 0 [ i 0 ]) (), Explicit_reject;
      "maybe is an integer", ctx ~maybe:(i 0) (), Explicit_reject;
      "Just without a payload", ctx ~maybe:(c 0 []) (), Explicit_reject;
      (* the signatories *)
      "signatories is an integer", ctx ~tx:(tx_info ~sigs:(i 0) ()) (),
      Explicit_reject;
      "signatories is a map", ctx ~tx:(tx_info ~sigs:(m []) ()) (),
      Explicit_reject;
      "an integer element after the match",
      ctx ~tx:(tx_info ~sigs:(l [ b owner; i 0 ]) ()) (), Explicit_reject;
      "a 27-byte element after the match",
      ctx ~tx:(tx_info ~sigs:(l [ b owner; b (String.make 27 'x') ]) ()) (),
      Explicit_reject;
      (* the validity range: every level of the lower bound *)
      "range is an integer", ctx ~tx:(tx_info ~window:(i 0) ()) (),
      Explicit_reject;
      "range with one field",
      ctx ~tx:(tx_info ~window:(c 0 [ bound_of (finite_t 2000) true ]) ()) (),
      Explicit_reject;
      "range tag 1",
      ctx ~tx:(tx_info ~window:(c 1 [ bound_of (finite_t 2000) true;
        bound_of (c 2 []) true ]) ()) (), Explicit_reject;
      "lower bound is an integer",
      ctx ~tx:(tx_info ~window:(interval (i 0) (bound_of (c 2 []) true)) ()) (),
      Explicit_reject;
      "lower bound with one field",
      ctx ~tx:(tx_info ~window:(interval (c 0 [ finite_t 2000 ])
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "point is an integer",
      ctx ~tx:(tx_info ~window:(interval (c 0 [ i 0; c 1 [] ])
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "Finite without a time",
      ctx ~tx:(tx_info ~window:(interval (bound_of (c 1 []) true)
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "Finite with two fields",
      ctx ~tx:(tx_info ~window:(interval (bound_of (c 1 [ i 2000; i 0 ]) true)
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "PosInf with a field",
      ctx ~tx:(tx_info ~window:(interval (bound_of (c 2 [ i 2000 ]) true)
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "time is bytes",
      ctx ~tx:(tx_info ~window:(interval (bound_of (c 1 [ b "2000" ]) true)
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "closure is an integer",
      ctx ~tx:(tx_info ~window:(interval (c 0 [ finite_t 2000; i 1 ])
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "closure is not a Bool (tag 2)",
      ctx ~tx:(tx_info ~window:(interval (c 0 [ finite_t 2000; c 2 [] ])
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      "closure with a field",
      ctx ~tx:(tx_info ~window:(interval (c 0 [ finite_t 2000; c 1 [ i 0 ] ])
        (bound_of (c 2 []) true)) ()) (), Explicit_reject;
      (* the generic levels *)
      "context is an integer", i 0, Explicit_reject;
      "context with two fields", c 0 [ tx_info (); i 0 ], Explicit_reject;
      "TxInfo is an integer", ctx ~tx:(i 0) (), Explicit_reject;
      "script info is an integer", c 0 [ tx_info (); i 0; i 0 ],
      Explicit_reject;
      "script info with one field", c 0 [ tx_info (); i 0; c 1 [ ref_ok ] ],
      Explicit_reject ]

(** The upper bound is a field of the interval, not a declared type the
    boundary reads: a context whose upper bound is not a bound still
    reaches the contract (PasCard does not inspect it either). *)
let test_upper_bound_not_inspected _ =
  let artifact = compile_cli ~label:"second" second_src in
  assert_equal ~printer:show Accept
    (verdict artifact
       (ctx ~tx:(tx_info ~window:(interval (bound_of (finite_t 2000) true)
          (i 0)) ()) ()))

let suite =
  "context boundary"
  >::: [ "fixture-matches-pascard" >:: test_fixture_matches_pascard;
         "second-program" >:: test_second_program;
         "upper-bound-not-inspected" >:: test_upper_bound_not_inspected ]

let () = run_test_tt_main suite
