open OUnit2
open Cabol_karda

module Live = Karda.Fc03_live
module S = Karda.Syntax
module T = Karda.Typed
module I = Karda.Array_ir
module R = Karda.Reference
module U = Cabol_uplc.Uplc_ast
module C = Cabol_cps.Cps_ast
module Eval = Cabol_backend.Eval_reference
module Types = Cabol_kernel.Types
module Core = Array_core

let source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let path = "test/karda/fc03_live.karda"
let guard_id = "fc03-live-signers"
let maximum = Z.of_int 8
let authorized = [ "alice"; "bob"; "carol" ]
let threshold = Z.of_int 2

let assert_error code = function
  | Ok _ -> assert_failure ("expected " ^ code)
  | Error error ->
      assert_bool
        (Printf.sprintf "expected %s, got %s" code (Live.string_of_error error))
        (String.equal code error.T.code)

let assert_ok label = function
  | Ok value -> value
  | Error error -> assert_failure (label ^ ": " ^ Live.string_of_error error)

let compile_or_backend_residual plan =
  match Live.compile plan with
  | Ok compiled -> Some compiled
  | Error error ->
      assert_bool
        (Printf.sprintf
           "author bound 9 must not be a teaching-ceiling refuse: %s"
           (Live.string_of_error error))
        (error.T.code <> "KARD-E2420" && error.T.code <> "KARD-E2433");
      None

let nine_authorized_source =
  String.concat "\n"
    [ "authorized: [\"a\"; \"b\"; \"c\"; \"d\"; \"e\"; \"f\"; \"g\"; \"h\"; \"i\"]";
      "signed: authorized in tx`signatories"; "votes: int' signed";
      "count: +/ votes"; "enough: count >= 1";
      "require[\"x\"] enough" ]

let build_plan () =
  match Live.lower_source ~path ~guard_id ~maximum source with
  | Ok plan -> plan
  | Error error -> assert_failure (Live.string_of_error error)

let canonical_plan = build_plan ()

let canonical_compiled =
  match Live.compile canonical_plan with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Live.string_of_error error)

let contains ~needle haystack =
  let needle_length = String.length needle in
  let haystack_length = String.length haystack in
  let rec loop index =
    if index + needle_length > haystack_length then false
    else if String.sub haystack index needle_length = needle then true
    else loop (index + 1)
  in
  needle_length = 0 || loop 0

let byte_encoding value =
  Cabol_uplc.Uplc_pp.hex_of_bytes (Bytes.of_string value)

let case_only_signers =
  [ "unrelated"; "unrelated-0"; "unrelated-1"; "unrelated-2";
    "unrelated-3"; "unrelated-4"; "unrelated-5"; "unrelated-6";
    "unrelated-7" ]

let span_loc ~path (span : S.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let rec has_prim operation = function
  | C.TPrimApp (candidate, arguments, _) ->
      candidate = operation || List.exists (has_prim operation) arguments
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      has_prim operation value || has_prim operation body
  | C.TApp (function_term, arguments) ->
      has_prim operation function_term
      || List.exists (has_prim operation) arguments
  | C.TContApp (_, arguments) -> List.exists (has_prim operation) arguments
  | C.TIf (condition, when_true, when_false) ->
      has_prim operation condition || has_prim operation when_true
      || has_prim operation when_false
  | C.TSelect (term, _) | C.THalt term -> has_prim operation term

let rec has_if = function
  | C.TIf _ -> true
  | C.TValue _ | C.TVar _ | C.TError _ -> false
  | C.TLet (_, value, body) | C.TLetCont (_, _, value, body) ->
      has_if value || has_if body
  | C.TApp (function_term, arguments) ->
      has_if function_term || List.exists has_if arguments
  | C.TContApp (_, arguments) | C.TPrimApp (_, arguments, _) ->
      List.exists has_if arguments
  | C.TSelect (term, _) | C.THalt term -> has_if term

let plan_operations plan =
  match I.operations (Live.array_plan plan) with
  | [ authorized; signed; votes; count; enough; terminal ] ->
      (authorized, signed, votes, count, enough, terminal)
  | _ -> assert_failure "FC03 live operation count changed"

let signer_name name = Types.Pub_key_hash.of_string name

let reference_environment names =
  let bound =
    T.Dynamic { guard_id; source = "tx.signatories length"; maximum }
  in
  match
    R.bounded_array ~element:T.Payment_key_hash ~axis:T.Signer ~bound
      (List.map (fun name -> R.Payment_key_hash (signer_name name)) names)
  with
  | Error error -> Error error
  | Ok signers -> R.of_bindings [ ([ "tx"; "signatories" ], signers) ]

let reference_accepts plan names =
  match reference_environment names with
  | Error _ -> false
  | Ok environment ->
      (match R.eval_checked_program_result environment (Live.checked_program plan) with
       | Error _ -> false
       | Ok result ->
           (match result.R.decision with R.Accepted -> true | R.Rejected _ -> false))

let array_ir_accepts plan names =
  match reference_environment names with
  | Error _ -> false
  | Ok environment ->
      (match I.evaluate environment (Live.array_plan plan) with
       | Error _ -> false
       | Ok result ->
           (match result.R.decision with R.Accepted -> true | R.Rejected _ -> false))

let signer_data = function
  | `Valid name -> U.B (Bytes.of_string name)
  | `Malformed -> U.Constr (Z.zero, [ U.I Z.one ])

(* S-02: canonical Spending ScriptInfo; the malformed [Constr 0 []] this
   fixture used is now rejected by finalized Spending routes. *)
let canonical_script_info =
  U.Constr
    ( Z.of_int Cabol_common.Plutus_v3.ScriptInfo.spending_tag,
      [ U.Constr (Z.zero, [ U.B (Bytes.of_string "karda-fc03-live"); U.I Z.zero ]);
        U.Constr (Z.of_int Cabol_common.Plutus_v3.Maybe.nothing_tag, []) ] )

let teaching_context rows =
  let empty = U.DataList [] in
  let signatories = U.DataList (List.map signer_data rows) in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; empty; empty; empty; empty; empty; empty; signatories;
         empty; empty; empty; empty; empty; empty; empty ])
  in
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; canonical_script_info ])

let pluc_data =
  let rec print = function
    | U.Constr (tag, fields) ->
        Printf.sprintf "(Constr %s [%s])" (Z.to_string tag)
          (String.concat ", " (List.map print fields))
    | U.Map pairs ->
        Printf.sprintf "Map [%s]"
          (String.concat ", " (List.map (fun (key, value) ->
             Printf.sprintf "(%s, %s)" (print key) (print value)) pairs))
    | U.DataList values -> "List [" ^ String.concat ", " (List.map print values) ^ "]"
    | U.I value -> "I " ^ Z.to_string value
    | U.B bytes -> "B #" ^ Cabol_uplc.Uplc_pp.hex_of_bytes bytes
  in
  print

let test_plan_and_limits _ctx =
  let authorized_op, signed_op, votes_op, count_op, enough_op, terminal_op =
    plan_operations canonical_plan
  in
  let name = function
    | operation ->
        (match I.node operation with
         | I.Let (name, _) -> name
         | I.Require _ -> "require"
         | _ -> assert_failure "unexpected FC03 live operation")
  in
  assert_equal [ "authorized"; "signed"; "votes"; "count"; "enough"; "require" ]
    (List.map name [ authorized_op; signed_op; votes_op; count_op; enough_op;
                     terminal_op ]);
  assert_equal authorized (Live.authorized canonical_plan);
  assert_equal threshold (Live.threshold canonical_plan);
  assert_equal "at least two authorized signers" (Live.require_message canonical_plan);
  let signed_right =
    match I.node signed_op with
    | I.Let (_, body) ->
        (match I.node body with
         | I.Membership_each (_, right) -> right
         | _ -> assert_failure "signed operation lost membership")
    | _ -> assert_failure "signed operation lost let binding"
  in
  assert_equal (guard_id, "tx.signatories length", maximum)
    (match I.typ signed_right with
     | T.Shaped_array (_, { T.axis = T.Signer;
                            bound = T.Dynamic { guard_id; source; maximum } }) ->
         (guard_id, source, maximum)
     | _ -> assert_failure "signatories projection lost dynamic Signer guard");
  assert_equal (Ok ()) (Karda.Fc03_residual.extract ~guard_id
                          ~guard_source:"tx.signatories length" ~maximum
                          (Live.array_plan canonical_plan)
                        |> Result.map (fun _ -> ()))

let test_live_evaluation_matrix _ctx =
  let compiled = canonical_compiled in
  let plan = Live.plan compiled in
  let fingerprint = (Live.artifact compiled).build_fingerprint in
  let cases =
    [ ("alice + bob", [ `Valid "alice"; `Valid "bob" ], true, Some [ "alice"; "bob" ]);
      ("alice only", [ `Valid "alice" ], false, Some [ "alice" ]);
      ("duplicate alice", [ `Valid "alice"; `Valid "alice" ], false, Some [ "alice"; "alice" ]);
      ("bob unrelated carol",
       [ `Valid "bob"; `Valid "unrelated"; `Valid "carol" ], true,
       Some [ "bob"; "unrelated"; "carol" ]);
      ("empty", [], false, Some []);
      ("eight rows",
       [ `Valid "alice"; `Valid "unrelated-1"; `Valid "bob";
         `Valid "unrelated-2"; `Valid "unrelated-3"; `Valid "unrelated-4";
         `Valid "unrelated-5"; `Valid "unrelated-6" ], true,
       Some [ "alice"; "unrelated-1"; "bob"; "unrelated-2"; "unrelated-3";
              "unrelated-4"; "unrelated-5"; "unrelated-6" ]);
      ("nine valid rows overflow",
       [ `Valid "alice"; `Valid "bob"; `Valid "unrelated-1";
         `Valid "unrelated-2"; `Valid "unrelated-3"; `Valid "unrelated-4";
         `Valid "unrelated-5"; `Valid "unrelated-6"; `Valid "unrelated-7" ],
       false,
       Some [ "alice"; "bob"; "unrelated-1"; "unrelated-2";
              "unrelated-3"; "unrelated-4"; "unrelated-5"; "unrelated-6";
              "unrelated-7" ]) ]
  in
  List.iter
    (fun (label, rows, expected, ordinary_names) ->
      let reference, array_ir =
        match ordinary_names with
        | Some names -> reference_accepts plan names, array_ir_accepts plan names
        | None -> expected, expected
      in
      let live = Live.evaluate compiled (teaching_context rows) in
      assert_equal ~printer:string_of_bool ~msg:(label ^ " Reference/Array_ir") reference array_ir;
      assert_equal ~printer:string_of_bool ~msg:(label ^ " expected") expected reference;
      (match expected, live with
       | true, outcome ->
           assert_bool (label ^ " Eval_reference accept")
             (Eval.is_unit_success outcome)
       | false, Eval.Failure _ -> ()
       | false, Eval.Success _ ->
           assert_failure (label ^ " Eval_reference reject returned Success")
       | false, Eval.Unsupported reason ->
           assert_failure
             (label ^ " Eval_reference reject returned Unsupported: " ^ reason));
      assert_equal ~msg:(label ^ " fingerprint") fingerprint
        (Live.artifact compiled).build_fingerprint)
    cases

let test_malformed_and_overflow_order _ctx =
  let compiled = canonical_compiled in
  let eight =
    [ `Valid "unrelated-0"; `Valid "alice"; `Valid "unrelated-1";
      `Valid "bob"; `Valid "unrelated-2"; `Valid "unrelated-3";
      `Valid "unrelated-4"; `Valid "unrelated-5" ]
  in
  let assert_failure label rows =
    assert_bool label
      (Eval.is_failure (Live.evaluate compiled (teaching_context rows)))
  in
  assert_failure "malformed in-bound signer fails"
    [ `Valid "alice"; `Malformed ];
  assert_failure "ninth valid signer overflows before projection"
    (eight @ [ `Valid "carol" ]);
  assert_failure "malformed ninth signer overflows before decoding"
    (eight @ [ `Malformed ])

let test_artifact_metadata_and_structure _ctx =
  let plan = canonical_plan in
  let compiled = canonical_compiled in
  let retained_plan = Live.plan compiled in
  let artifact = Live.artifact compiled in
  let input = Live.input compiled in
  let cps = Live.cps_program compiled in
  assert_equal source (Live.source retained_plan);
  assert_equal path (Live.path retained_plan);
  assert_equal guard_id (Live.guard_id retained_plan);
  assert_equal maximum (Live.maximum retained_plan);
  assert_equal authorized (Live.authorized retained_plan);
  assert_equal threshold (Live.threshold retained_plan);
  assert_equal (Live.require_message plan) (Live.require_message retained_plan);
  assert_equal artifact (Live.artifact compiled);
  assert_equal input (Live.input compiled);
  assert_equal cps (Live.cps_program compiled);
  assert_equal "karda" input.Cabol_backend.Backend_input.language_id;
  assert_equal "0.0.0" input.language_version;
  assert_equal [ "ctx" ] cps.params;
  assert_equal Cabol_backend.Backend_input.No_fields input.field_strategy;
  assert_equal (Some Cabol_kernel.Script_context.Spending) input.purpose;
  assert_equal [ { Cabol_backend.Backend_input.path; content = Some source } ]
    input.source_files;
  let _, signed_op, votes_op, count_op, enough_op, terminal_op =
    plan_operations plan
  in
  (match input.source_map_locs with
   | None -> assert_failure "missing source map locations"
   | Some locations ->
       let fused =
         { S.start_pos = (I.span votes_op).start_pos;
           end_pos = (I.span count_op).end_pos }
       in
       List.iter
         (fun (name, span) ->
           assert_equal ~msg:(name ^ " exact source location")
             (Some (span_loc ~path span)) (List.assoc_opt name locations.loc_map))
         [ ("signed", I.span signed_op); ("signed-live-fused", I.span signed_op);
           ("signed-overflow", I.span signed_op);
           ("votes-count-fused", fused); ("enough", I.span enough_op);
           ("require", I.span terminal_op) ];
       assert_bool "real source mappings" (locations.loc_map <> []);
       assert_bool "generated use names" (locations.use_site_names <> []));
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) artifact.residual_mode;
  assert_bool "pretty UPLC nonempty" (artifact.uplc_text <> "");
  assert_bool "compact UPLC nonempty"
    (match artifact.uplc_compact_text with Some value -> value <> "" | None -> false);
  assert_bool "source map nonempty"
    (match artifact.source_map_v3 with Some value -> value <> "" | None -> false);
  List.iter
    (fun primitive -> assert_bool "CPS primitive present" (has_prim primitive cps.body))
    [ C.PUnConstrData; C.PUnListData; C.PUnBData; C.PHeadList; C.PTailList;
      C.PNullList; C.PEqualsByteString; C.PAdd; C.PSub; C.PLte ];
  assert_bool "CPS If present" (has_if cps.body);
  List.iter
    (fun primitive -> assert_bool ("UPLC primitive " ^ primitive)
       (contains ~needle:primitive artifact.uplc_text))
    [ "unConstrData"; "unListData"; "unBData"; "headList"; "tailList";
      "nullList"; "equalsByteString"; "addInteger"; "subtractInteger";
      "lessThanEqualsInteger"; "ifThenElse" ];
  List.iter
    (fun key ->
      assert_bool ("authorized literal " ^ key)
        (contains ~needle:(byte_encoding key) artifact.uplc_text))
    authorized;
  List.iter
    (fun key ->
      assert_bool ("case-only runtime literal absent " ^ key)
        (not (contains ~needle:(byte_encoding key) artifact.uplc_text)))
    case_only_signers;
  Printf.printf
    "FC03-LIVE-BASELINE pretty=%d compact=%d source-map=%d fingerprint=%s flat/double-cbor=unavailable (no lane serializer)\n%!"
    (String.length artifact.uplc_text)
    (match artifact.uplc_compact_text with Some value -> String.length value | None -> 0)
    (match artifact.source_map_v3 with Some value -> String.length value | None -> 0)
    artifact.build_fingerprint;
  assert_bool "pretty size ceiling with 25% headroom"
    (String.length artifact.uplc_text <= 69099);
  assert_bool "compact size ceiling with 25% headroom"
    (match artifact.uplc_compact_text with
     | Some value -> String.length value <= 44324
     | None -> false);
  assert_bool "source map size ceiling with 25% headroom"
    (match artifact.source_map_v3 with
     | Some value -> String.length value <= 24613
     | None -> false)

let test_invalid_inputs_and_forged_plan _ctx =
  assert_error "KARD-E2420"
    (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int (-1)) source);
  let maximum_nine =
    assert_ok "author maximum 9"
      (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 9) source)
  in
  assert_equal (Z.of_int 9) (Live.maximum maximum_nine);
  assert_error "KARD-E2424"
    (Live.lower_source ~path ~guard_id
       ~maximum:(Z.shift_left Z.one 1000) source);
  assert_error "KARD-E2000"
    (Live.lower_source ~path ~guard_id ~maximum
       ("authorized: []\n\
        signed: authorized in tx`signatories\n\
        votes: int' signed\n\
        count: +/ votes\n\
        enough: count >= 1\n\
        require[\"x\"] enough"));
  assert_error "KARD-E2209"
    (Live.lower_source ~path ~guard_id ~maximum
       (String.concat "\n"
          [ "authorized: [\"alice\"; \"alice\"]";
            "signed: authorized in tx`signatories"; "votes: int' signed";
            "count: +/ votes"; "enough: count >= 1";
            "require[\"x\"] enough" ]));
  (* Zero is legal now, by decision: a 0-of-N threshold is how this array
     language states "no condition" while still projecting tx`signatories,
     which is what lets FC00 be written canonically -- `&/ ()` is not an
     expression and `[]` is refused as an empty array literal. Negative and
     over-cardinality thresholds below stay rejected; those catch real
     mistakes. *)
  (match
     Live.lower_source ~path ~guard_id ~maximum
       (String.concat "\n"
          [ "authorized: [\"alice\"; \"bob\"]";
            "signed: authorized in tx`signatories"; "votes: int' signed";
            "count: +/ votes"; "enough: count >= 0";
            "require[\"x\"] enough" ])
   with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        ("0-of-N threshold should be accepted: " ^ Live.string_of_error error));
  assert_error "KARD-E2212"
    (Live.lower_source ~path ~guard_id ~maximum
       (String.concat "\n"
          [ "authorized: [\"alice\"; \"bob\"]";
            "signed: authorized in tx`signatories"; "votes: int' signed";
            "count: +/ votes"; "enough: count >= 3";
            "require[\"x\"] enough" ]));
  let huge_threshold = Z.shift_left Z.one 1000 |> Z.to_string in
  assert_error "KARD-E2212"
    (Live.lower_source ~path ~guard_id ~maximum
       (String.concat "\n"
          [ "authorized: [\"alice\"; \"bob\"]";
            "signed: authorized in tx`signatories"; "votes: int' signed";
            "count: +/ votes";
            "enough: count >= " ^ huge_threshold;
            "require[\"x\"] enough" ]));
  assert_error "KARD-E2430"
    (Live.lower_source ~path ~guard_id ~maximum
       (String.concat "\n"
          [ "authorized: [\"\"]";
            "signed: authorized in tx`signatories"; "votes: int' signed";
            "count: +/ votes"; "enough: count >= 1";
            "require[\"x\"] enough" ]));
  let nine_authorized =
    assert_ok "nine authorized keys"
      (Live.lower_source ~path ~guard_id ~maximum nine_authorized_source)
  in
  assert_equal 9 (List.length (Live.authorized nine_authorized));
  assert_error "KARD-E2000"
    (Live.lower_source ~path ~guard_id ~maximum "not canonical Karda");
  let _, signed, _, _, _, terminal = plan_operations canonical_plan in
  let forged =
    I.For_testing.make_plan ~root:terminal
      ~operations:[ terminal; signed ]
      ~checked:(I.checked_program (Live.array_plan canonical_plan))
  in
  (match Karda.Fc03_residual.extract ~guard_id
           ~guard_source:"tx.signatories length" ~maximum forged with
   | Error error -> assert_equal "KARD-E2213" error.T.code
   | Ok _ -> assert_failure "forged/reordered FC03 plan was accepted")

let test_author_maximum_nine _ctx =
  let plan =
    assert_ok "lower maximum 9"
      (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 9) source)
  in
  assert_equal (Z.of_int 9) (Live.maximum plan);
  let nine_authorized =
    assert_ok "lower nine authorized at maximum 9"
      (Live.lower_source ~path ~guard_id ~maximum:(Z.of_int 9)
         nine_authorized_source)
  in
  assert_equal 9 (List.length (Live.authorized nine_authorized));
  (match compile_or_backend_residual plan with
   | None -> ()
   | Some compiled ->
       let rows =
         [ `Valid "alice"; `Valid "bob"; `Valid "unrelated-1";
           `Valid "unrelated-2"; `Valid "unrelated-3"; `Valid "unrelated-4";
           `Valid "unrelated-5"; `Valid "unrelated-6"; `Valid "unrelated-7" ]
       in
       assert_bool "9th matching signer succeeds at maximum 9"
         (Eval.is_unit_success
            (Live.evaluate compiled (teaching_context rows))));
  match compile_or_backend_residual nine_authorized with
  | None -> ()
  | Some compiled ->
      assert_bool "ninth authorized key matches"
        (Eval.is_unit_success
           (Live.evaluate compiled (teaching_context [ `Valid "i" ])))

let assert_input_metadata_equal first second =
  assert_equal first.Cabol_backend.Backend_input.language_id
    second.Cabol_backend.Backend_input.language_id;
  assert_equal first.language_version second.language_version;
  assert_equal first.field_strategy second.field_strategy;
  assert_equal first.purpose second.purpose;
  assert_equal first.source_files second.source_files;
  match first.source_map_locs, second.source_map_locs with
  | Some first_locs, Some second_locs ->
      assert_equal first_locs.loc_map second_locs.loc_map;
      assert_equal first_locs.use_locs second_locs.use_locs;
      assert_equal first_locs.use_site_names second_locs.use_site_names;
      assert_equal first_locs.output_file second_locs.output_file
  | None, None -> ()
  | _ -> assert_failure "determinism: asymmetric source-map locations"

let test_determinism _ctx =
  let first_compiled =
    match Live.compile (build_plan ()) with
    | Ok compiled -> compiled
    | Error error -> assert_failure (Live.string_of_error error)
  in
  let second_compiled =
    match Live.compile (build_plan ()) with
    | Ok compiled -> compiled
    | Error error -> assert_failure (Live.string_of_error error)
  in
  let first = Live.artifact first_compiled in
  let second = Live.artifact second_compiled in
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.uplc_compact_text second.uplc_compact_text;
  assert_equal first.source_map_v3 second.source_map_v3;
  assert_equal first.build_fingerprint second.build_fingerprint;
  assert_equal
    (Cabol_cps.Cps_pp.program_to_string (Live.cps_program first_compiled))
    (Cabol_cps.Cps_pp.program_to_string (Live.cps_program second_compiled));
  assert_input_metadata_equal (Live.input first_compiled)
    (Live.input second_compiled)

let test_pluc_cost_when_available _ctx =
  let artifact = Live.artifact canonical_compiled in
  let accepting_data = teaching_context [ `Valid "alice"; `Valid "bob" ] in
  if Core.pluc_on_path () then
    let apply = "(con data " ^ pluc_data accepting_data ^ ")" in
    (match Core.pluc_cost_of_uplc ~apply artifact.uplc_text with
     | Ok { Core.cpu = Some cpu; mem = Some memory } ->
         assert_bool "provisional pluc CPU positive" (cpu > 0);
         assert_bool "provisional pluc memory positive" (memory > 0);
         Printf.printf
           "FC03-LIVE-COST pluc 0.2.0/detected version; provisional pluc units cpu=%d memory=%d; Plutus Core 1.1.0; Plutus V3 spending teaching fixture; execution input=teaching ScriptContext Data\n%!"
           cpu memory
     | Ok _ -> assert_failure "pluc returned incomplete cost"
     | Error error -> assert_failure ("pluc cost failed: " ^ error))
  else
    Printf.printf
      "FC03-LIVE-COST unavailable: pluc not on PATH; label=pluc 0.2.0/detected version; provisional pluc units; Plutus Core 1.1.0; Plutus V3 spending teaching fixture; execution input=teaching ScriptContext Data\n%!"

let suite =
  "fc03 live" >::: [
    "plan and limits" >:: test_plan_and_limits;
    "live evaluation matrix" >:: test_live_evaluation_matrix;
    "malformed and overflow order" >:: test_malformed_and_overflow_order;
    "artifact metadata and structure" >:: test_artifact_metadata_and_structure;
    "invalid inputs and forged plan" >:: test_invalid_inputs_and_forged_plan;
    "author maximum 9" >:: test_author_maximum_nine;
    "determinism" >:: test_determinism;
    "pluc cost" >:: test_pluc_cost_when_available;
  ]

let () = run_test_tt_main suite
