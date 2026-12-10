(** A declared TAG group is an exact record.

    The spending boundary decodes the script-info children the LINKAGE
    SECTION declares. A child with [TAG n] and declared children (the
    spent output reference, the Just payload of an OPTIONAL datum) must
    be a constructor with tag [n] and exactly as many fields as it
    declares children, FILLER included. A constructor with more or fewer
    fields ends in an explicit error term of the script, not in
    a later builtin fault.

    Evidence: compile through the [cabol compile] steps, then evaluate
    with [Eval_reference] on authentic script contexts built from the
    shared C-01 fixture. *)

open OUnit2

module U = Cabol_uplc.Uplc_ast
module Fx = Cabol_kernel.Sc_fixture
module Eval = Cabol_backend.Eval_reference
module Backend = Cabol_backend

let read_file path =
  let channel = open_in path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let locked_fc01_src () =
  read_file "test/family/locked_fc01/family_vesting_claim.cabol"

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

let assert_accept ~label artifact data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Success _ -> ()
  | Eval.Failure message ->
      assert_failure (label ^ ": expected accept, got reject: " ^ message)
  | Eval.Unsupported message -> assert_failure (label ^ ": " ^ message)

(** The script must end in its own reject path: an [error] term of the
    script, not a builtin fault (a builtin fault names the primitive).
    UPLC [error] carries no text, so the group name labels the failure. *)
let assert_arity_reject ~label ~group artifact data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure message ->
      assert_equal ~msg:(Printf.sprintf "%s (%s): explicit error term" label group)
        "error term" message
  | Eval.Success _ -> assert_failure (label ^ ": expected reject, got accept")
  | Eval.Unsupported message -> assert_failure (label ^ ": " ^ message)

let z = Z.of_int
let i n = U.I (z n)
let constr tag fields = (U.Constr (z tag, fields) : U.data)

(* A declared PAYMENT-KEY-HASH is 28 bytes: the fixture's 19-byte stand-in
   beneficiary is replaced by a 28-byte hash. *)
let beneficiary = String.make 28 'b'

let base_ctx () =
  let fixture =
    match Fx.c01_accept_fixture () with
    | Fx.Spending s -> Fx.Spending { s with Fx.datum_beneficiary = beneficiary }
    | other -> other
  in
  Fx.to_script_context_data ~signatories:[ beneficiary ]
    ~validity_lower:1001 fixture

(** Replace the spent reference and the Maybe datum of the spending
    script info. *)
let with_si f g (ctx : U.data) =
  match ctx with
  | U.Constr (t, [ a; b; U.Constr (st, [ r; m ]) ]) ->
      (U.Constr (t, [ a; b; (U.Constr (st, [ f r; g m ]) : U.data) ]) : U.data)
  | _ -> assert_failure "not a spending ScriptContext"

let id x = x
let with_ref f = with_si f id
let with_maybe g = with_si id g

let add_field (d : U.data) =
  match d with
  | U.Constr (t, fields) -> (U.Constr (t, fields @ [ i 0 ]) : U.data)
  | other -> other

let drop_field (d : U.data) =
  match d with
  | U.Constr (t, fields) when fields <> [] ->
      (U.Constr (t, List.filteri (fun k _ -> k < List.length fields - 1) fields) :
       U.data)
  | other -> other

(** Just (datum) -> Just (f datum). *)
let map_just f (d0 : U.data) =
  match d0 with
  | U.Constr (t, [ d ]) -> (U.Constr (t, [ f d ]) : U.data)
  | other -> other

let test_locked_fixture _ =
  let artifact = compile_cli ~label:"locked" (locked_fc01_src ()) in
  let base = base_ctx () in
  assert_accept ~label:"well-formed" artifact base;
  assert_arity_reject ~label:"reference_extra_field" ~group:"SPENDING-REF"
    artifact (with_ref add_field base);
  assert_arity_reject ~label:"reference_missing_field" ~group:"SPENDING-REF"
    artifact (with_ref drop_field base);
  assert_arity_reject ~label:"datum_extra_field" ~group:"VESTING-DATUM"
    artifact (with_maybe (map_just add_field) base);
  assert_arity_reject ~label:"datum_missing_field" ~group:"VESTING-DATUM"
    artifact (with_maybe (map_just drop_field) base)

(** A second program, not the fixture: a spending script whose reference
    group declares two items and whose datum group declares three (one
    FILLER each). The reference slot is gate-checked to the ledger
    TxOutRef shape (tag 0, exactly [txid; index]), so the arity rule
    "from the declaration, not from the fixture" is proven on the
    datum, whose contents the gate leaves to the program. *)
let three_field_src =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. THREE-FIELD-DATUM.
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
             03 FILLER         USAGE DATA.
             03 FILLER         USAGE DATA.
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
                04 FILLER      USAGE DATA.
             03 THE-DATUM      USAGE DATA TAG 0 OPTIONAL.
                04 FILLER      USAGE DATA.
                04 FILLER      USAGE DATA.
                04 FILLER      USAGE DATA.
       PROCEDURE DIVISION USING SCRIPT-CONTEXT.
       GO.
           ACCEPT.
       END CONTRACT THREE-FIELD-DATUM.
|}

let test_second_program _ =
  let artifact = compile_cli ~label:"three-field-datum" three_field_src in
  let base = base_ctx () in
  let three = constr 0 [ i 1; i 2; i 3 ] in
  (* The fixture's two-field vesting datum is short for this program:
     the rule comes from the declaration, not from the fixture. *)
  assert_accept ~label:"three-field datum" artifact
    (with_maybe (map_just (fun _ -> three)) base);
  assert_arity_reject ~label:"two fields" ~group:"THE-DATUM" artifact
    (with_maybe (map_just (fun _ -> drop_field three)) base);
  assert_arity_reject ~label:"four fields" ~group:"THE-DATUM" artifact
    (with_maybe (map_just (fun _ -> add_field three)) base);
  assert_arity_reject ~label:"fixture datum" ~group:"THE-DATUM" artifact base

let suite =
  "declared TAG group arity"
  >::: [ "locked-fixture" >:: test_locked_fixture;
         "second-program" >:: test_second_program ]

let () = run_test_tt_main suite
