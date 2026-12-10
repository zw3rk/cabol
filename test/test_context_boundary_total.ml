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

(** A reference of two declared items (FILLER, INTEGER) and a datum of
    three (PAYMENT-KEY-HASH, BYTE-STRING, POSIX-TIME): not the
    fixture's shapes. A third reference child is not ledger-buildable
    (a TxOutRef is exactly [txid; index]) and the purpose gate rejects
    it, so the declaration keeps two. *)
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

(* A ledger TxOutRef is Constr 0 [txid bytes; index], exactly two
   fields: a third field is not ledger-buildable and the purpose gate
   rejects it. *)
let ref_ok = c 0 [ b "t"; i 3 ]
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
      "negative index", ctx ~ref_:(c 0 [ b ""; i (-1) ]) (), Accept;
      (* the spent reference: count, kind of each declared item. The
         gate owns the count and the kinds here (tag 0, exactly two
         fields, bytes+int); the program's own checks still decide the
         datum below. *)
      "ref with one field", ctx ~ref_:(c 0 [ b "t" ]) (), Explicit_reject;
      "ref with four fields",
      ctx ~ref_:(c 0 [ b "t"; i 3; b "tail"; i 0 ]) (), Explicit_reject;
      "ref index is bytes", ctx ~ref_:(c 0 [ b "t"; b "3" ]) (),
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


(* ------------------------------------------------------------------ *)
(* Physical layout: FILLER, REDEFINES, FIELD-INDEX, the 17th child      *)
(* ------------------------------------------------------------------ *)

let filler = "             03 FILLER         USAGE DATA.\n"

(** A spending program whose TX-INFO group is [tx_children] (lines at
    level 03) and whose script info declares two FILLER items; the
    procedure accepts, so only the boundary decides. *)
let layout_src tx_children =
  "       IDENTIFICATION DIVISION.\n\
  \       CONTRACT-ID. LAYOUT.\n\
  \       SCRIPT-PURPOSE. SPENDING.\n\
  \       ENVIRONMENT DIVISION.\n\
  \       CONFIGURATION SECTION.\n\
  \       COMPILER-TARGET. CARDANO-UPLC-V3.\n\
  \       DATA DIVISION.\n\
  \       LINKAGE SECTION.\n\
  \       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.\n\
  \          02 TX-INFO           USAGE DATA TAG 0.\n"
  ^ tx_children
  ^ "          02 REDEEMER          USAGE DATA.\n\
  \          02 SPENDING-INFO     USAGE DATA TAG SPENDING.\n\
  \             03 FILLER         USAGE DATA.\n\
  \             03 FILLER         USAGE DATA.\n\
  \       PROCEDURE DIVISION USING SCRIPT-CONTEXT.\n\
  \       GO-ON.\n\
  \           ACCEPT.\n\
  \       END CONTRACT LAYOUT.\n"

let repeat n line = String.concat "" (List.init n (fun _ -> line))

(* a ledger-shaped TxInfo: inputs list, integer fee, byte-string tx id *)
let ledger_tx ?(fee = i 7) ?(inputs = l [ c 0 [ c 0 [ b "id"; i 0 ]; c 0 [] ] ]) () =
  c 0
    [ inputs; l []; l []; fee; m []; l []; m []; window_ok; l [ b owner ];
      m []; m []; b (String.make 32 't'); m []; l []; c 1 []; c 1 [] ]

let spend_ctx tx =
  c 0 [ tx; i 0; c 1 [ ref_ok; c 0 [ datum_ok ] ] ]

let test_filler_is_not_checked _ =
  (* typed FILLER in TX-INFO: the ledger's input list under INTEGER, bytes
     under INTEGER: positions count, nothing is checked *)
  let src =
    layout_src
      ("             03 FILLER         USAGE INTEGER.\n" ^ repeat 2 filler
       ^ "             03 FILLER         USAGE INTEGER.\n" ^ repeat 12 filler)
  in
  let artifact = compile_cli ~label:"typed-filler-tx" src in
  assert_equal ~printer:show Accept
    (verdict artifact (spend_ctx (ledger_tx ())));
  assert_equal ~printer:show Accept
    (verdict artifact (spend_ctx (ledger_tx ~fee:(b "bytes") ())));
  (* ... but the count still holds *)
  assert_equal ~printer:show Explicit_reject
    (verdict artifact
       (spend_ctx (c 0 [ l []; l []; l []; i 0; m [] ])));
  (* typed FILLER inside a TAG group counts for the arity, carries no check *)
  let src =
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. TAG-FILLER.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT       USAGE DATA TAG 0.
          02 TX-INFO           USAGE DATA TAG 0.
             03 FILLER         USAGE DATA.
          02 REDEEMER          USAGE DATA.
          02 SPENDING-INFO     USAGE DATA TAG SPENDING.
             03 THE-REF        USAGE DATA TAG 0.
                04 FILLER      USAGE PAYMENT-KEY-HASH.
                04 IDX         USAGE INTEGER.
             03 FILLER         USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       GO-ON.
           ACCEPT.
       END CONTRACT TAG-FILLER.
|}
  in
  let artifact = compile_cli ~label:"typed-filler-tag" src in
  let with_ref r = c 0 [ ledger_tx (); i 0; c 1 [ r; c 0 [ datum_ok ] ] ] in
  (* The ref kinds are owned by the purpose gate now (txid bytes,
     index int): an integer txid rejects there, so the FILLER's
     no-check shows in the short-bytes accept (a declared
     PAYMENT-KEY-HASH takes 5 bytes) rather than in a wrong kind. *)
  assert_equal ~printer:show Explicit_reject
    (verdict artifact (with_ref (c 0 [ i 0; i 3 ])));
  assert_equal ~printer:show Accept
    (verdict artifact (with_ref (c 0 [ b "short"; i 3 ])));
  assert_equal ~printer:show Explicit_reject
    (verdict artifact (with_ref (c 0 [ i 0; b "x" ])));
  assert_equal ~printer:show Explicit_reject
    (verdict artifact (with_ref (c 0 [ i 0 ])))

let test_redefines_is_no_position _ =
  (* FEE INTEGER at field 3 and FEE-ALIAS REDEFINES FEE: the alias names
     the same field, it is not a seventeenth one *)
  let src =
    layout_src
      (repeat 3 filler ^ "             03 FEE            USAGE INTEGER.\n\
        \             03 FEE-ALIAS      REDEFINES FEE USAGE INTEGER.\n"
       ^ repeat 12 filler)
  in
  let artifact = compile_cli ~label:"redefines" src in
  assert_equal ~printer:show Accept
    (verdict artifact (spend_ctx (ledger_tx ())));
  (* the real child is still checked at its own index (3, not 4) *)
  assert_equal ~printer:show Explicit_reject
    (verdict artifact (spend_ctx (ledger_tx ~fee:(b "bytes") ())));
  (* a REDEFINES alias does not move the children after it: a typed
     child at the last field is still field 15 *)
  let src =
    layout_src
      (repeat 3 filler ^ "             03 FEE            USAGE INTEGER.\n\
        \             03 FEE-ALIAS      REDEFINES FEE USAGE INTEGER.\n"
       ^ repeat 11 filler ^ "             03 DONATION       USAGE INTEGER.\n")
  in
  let artifact = compile_cli ~label:"redefines-last" src in
  let tx donation =
    match ledger_tx () with
    | (U.Constr (t, fs) : U.data) ->
        (U.Constr (t, List.filteri (fun k _ -> k < 15) fs @ [ donation ]) : U.data)
    | other -> other
  in
  assert_equal ~printer:show Accept (verdict artifact (spend_ctx (tx (i 5))));
  assert_equal ~printer:show Explicit_reject
    (verdict artifact (spend_ctx (tx (b "x"))))

let test_field_index_is_kept _ =
  let src =
    layout_src
      ("             03 FEE            FIELD-INDEX 3 USAGE INTEGER.\n")
  in
  let artifact = compile_cli ~label:"field-index" src in
  assert_equal ~printer:show Accept
    (verdict artifact (spend_ctx (ledger_tx ())));
  assert_equal ~printer:show Explicit_reject
    (verdict artifact (spend_ctx (ledger_tx ~fee:(b "bytes") ())))

let test_seventeenth_child_is_refused _ =
  let src =
    layout_src
      (repeat 16 filler ^ "             03 EXTRA          USAGE INTEGER.\n")
  in
  (match compile_cli ~label:"seventeenth" src with
   | _ -> assert_failure "a typed seventeenth child must be refused"
   | exception Cabol_cps.Transform_error.Error e ->
       let text = Cabol_cps.Transform_error.to_string e in
       assert_bool ("located diagnostic names the child: " ^ text)
         (Str.string_match (Str.regexp ".*EXTRA.*position 16") text 0
          || (try ignore (Str.search_forward (Str.regexp "EXTRA") text 0); true
              with Not_found -> false)));
  (* a FILLER seventeenth child is a position without a check: no refusal *)
  ignore
    (compile_cli ~label:"seventeenth-filler"
       (layout_src (repeat 17 filler)))

(* ------------------------------------------------------------------ *)
(* The other purposes: kind before every unwrap                         *)
(* ------------------------------------------------------------------ *)

let purpose_src purpose =
  Printf.sprintf
    {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. PURPOSE-KIND.
       SCRIPT-PURPOSE. %s.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 TEST-TRANSACTION.
          10 FILLER PIC X(1).
       05 TEST-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 TEST-PAYLOAD.
          15 FILLER PIC X(1).
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT.
       END CONTRACT PURPOSE-KIND.
|}
    purpose

let test_purpose_payload_kinds _ =
  let tx = ledger_tx () in
  let with_si si = c 0 [ tx; i 0; si ] in
  let check label purpose si want =
    let artifact = compile_cli ~label (purpose_src purpose) in
    assert_equal ~msg:label ~printer:show want (verdict artifact (with_si si))
  in
  (* the payload name is unused in these programs *)
  check "minting, integer for the symbol" "MINTING" (c 0 [ i 5 ])
    Explicit_reject;
  check "certifying, bytes for the index" "CERTIFYING"
    (c 3 [ b "x"; c 0 [] ]) Explicit_reject;
  check "proposing, bytes for the index" "PROPOSING"
    (c 5 [ b "x"; c 0 [] ]) Explicit_reject;
  check "ANY, integer for the script info" "ANY" (i 0) Explicit_reject;
  (* the requirements that were there stay *)
  check "ANY accepts any constructor, any tag, any count" "ANY"
    (c 9 [ i 1; i 2; i 3; i 4 ]) Accept;
  check "certifying with a well-formed index" "CERTIFYING"
    (c 3 [ i 4; c 0 [] ]) Accept;
  (* The proposal itself is a ProposalProcedure (Constr 0 [deposit int;
     return Credential; action]): an empty Constr is not ledger-buildable
     and the purpose gate rejects it. The program ignores the proposal. *)
  check "proposing with a well-formed index" "PROPOSING"
    (c 5 [ i 4; c 0 [ i 0; c 0 [ b "p" ]; c 0 [] ] ]) Accept;
  check "minting with a well-formed symbol" "MINTING"
    (c 0 [ b (String.make 28 'p') ]) Accept

(* ------------------------------------------------------------------ *)
(* Exact non-negative tags in the interval                              *)
(* ------------------------------------------------------------------ *)

let unused_range_src =
  layout_src
    (repeat 7 filler ^ "             03 TIME-RANGE     USAGE POSIX-TIME-RANGE.\n"
     ^ repeat 8 filler)

let test_interval_tags_are_exact _ =
  let in_range window = spend_ctx
      (match ledger_tx () with
       | U.Constr (t, fs) ->
           U.Constr (t, List.mapi (fun k f -> if k = 7 then window else f) fs)
       | other -> other)
  in
  List.iter
    (fun (label, src) ->
      let artifact = compile_cli ~label src in
      let rej name window =
        assert_equal ~msg:(label ^ ": " ^ name) ~printer:show Explicit_reject
          (verdict artifact (in_range window))
      in
      let lower point clos = interval (c 0 [ point; clos ]) (bound_of (c 2 []) true) in
      assert_equal ~msg:(label ^ ": well-formed") ~printer:show Accept
        (verdict artifact (in_range window_ok));
      rej "closure -1" (lower (finite_t 2000) (c (-1) []));
      rej "closure -2" (lower (finite_t 2000) (c (-2) []));
      rej "point -1, no field" (lower (c (-1) []) (c 1 []));
      rej "point -1, one field" (lower (c (-1) [ i 2000 ]) (c 1 []));
      rej "point -2" (lower (c (-2) []) (c 0 []));
      (* the alternatives that are in the law *)
      List.iter
        (fun (name, window) ->
          assert_bool (label ^ ": " ^ name)
            (verdict artifact (in_range window) <> Fault ""
             && (match verdict artifact (in_range window) with
                 | Fault _ -> false | _ -> true)))
        [ "NegInf", lower (c 0 []) (c 0 []);
          "PosInf", lower (c 2 []) (c 1 []);
          "open closure", lower (finite_t 2000) (c 0 []) ])
    [ "second", second_src; "unused range", unused_range_src ]

let suite =
  "context boundary"
  >::: [ "fixture-matches-pascard" >:: test_fixture_matches_pascard;
         "second-program" >:: test_second_program;
         "upper-bound-not-inspected" >:: test_upper_bound_not_inspected;
         "r1-filler-is-not-checked" >:: test_filler_is_not_checked;
         "r1-redefines-is-no-position" >:: test_redefines_is_no_position;
         "r1-field-index-is-kept" >:: test_field_index_is_kept;
         "r1-seventeenth-child-refused" >:: test_seventeenth_child_is_refused;
         "r2-purpose-payload-kinds" >:: test_purpose_payload_kinds;
         "r3-interval-tags-exact" >:: test_interval_tags_are_exact ]

let () = run_test_tt_main suite
