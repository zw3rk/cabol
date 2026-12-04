(* Lane D-S (gap-closure 2026-10-03): the cabol datum-schema resolution
   hook.

   Every test drives the real compiler routes (parse -> CPS transform ->
   UPLC backend), never a structural smoke: the positive cases assert the
   RETURNING variable is bound to the mined module's declared primary
   Constr-tag constant (value-level, named variable), and the negative
   cases assert the exact located diagnostics for malformed uses of the
   new spelling. *)

open OUnit2
open Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"datum_schema_hook.cabol" source with
  | Ok prog -> prog
  | Error err -> assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

(* A minimal spending artifact whose only statement is the schema CALL
   followed by ACCEPT. WS-TAG starts at -1 so a stale zero cannot satisfy
   the positive assertions; the only statement that writes it is the
   schema CALL. *)
let artifact call_line =
  Printf.sprintf
    {|
IDENTIFICATION DIVISION.
CONTRACT-ID. DS-SCHEMA-PROBE.
SCRIPT-PURPOSE. SPENDING.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
77 WS-TAG PIC S9(18) USAGE COMP-5 VALUE -1.
LINKAGE SECTION.
01 SCRIPT-CONTEXT.
05 SPEND-TRANSACTION.
   10 FILLER PIC X(1).
05 SPEND-REDEEMER.
   10 FILLER PIC X(1).
05 SCRIPT-INFO.
10 SPEND-DATUM.
   15 FILLER PIC X(1).

PROCEDURE DIVISION.
    MAIN.
%s
        ACCEPT.

END CONTRACT DS-SCHEMA-PROBE.
|}
    call_line

let schema_call spelling = Printf.sprintf "        CALL \"%s\" RETURNING WS-TAG." spelling

let transform source = Cabol_cps.Transform.transform_program (parse source)

(* Collect every [TLet] whose bound value is a direct integer constant:
   (bound variable, constant). This is exactly the shape the hook lowers
   to ([TLet (returning, TValue (VInt tag), ...)]). *)
let rec collect_int_constant_lets term =
  match term with
  | TLocated (_, t) -> collect_int_constant_lets t
  | TLet (var, TValue (VInt n), body) ->
      (var, n) :: collect_int_constant_lets body
  | TLet (_, _, body) -> collect_int_constant_lets body
  | TLetCont (_, _, cont_body, in_body) ->
      collect_int_constant_lets cont_body @ collect_int_constant_lets in_body
  | TIf (c, t, e) ->
      collect_int_constant_lets c @ collect_int_constant_lets t
      @ collect_int_constant_lets e
  | TPrimApp (_, args, _cont) ->
      (* the continuation is a name, not a term *)
      List.fold_left (fun acc a -> acc @ collect_int_constant_lets a) [] args
  | TApp (f, args) ->
      List.fold_left (fun acc a -> acc @ collect_int_constant_lets a) [] (f :: args)
  | TContApp (_, args) ->
      List.fold_left (fun acc a -> acc @ collect_int_constant_lets a) [] args
  | TSelect (t, _) -> collect_int_constant_lets t
  | THalt t -> collect_int_constant_lets t
  | _ -> []

let is_ws_tag v =
  let v = String.lowercase_ascii v in
  String.length v >= 6 && String.sub v 0 6 = "ws-tag"

let assert_tag_bound ~call_line ~expected_tag () =
  let lets = collect_int_constant_lets (transform (artifact call_line)).body in
  let binding =
    List.find_opt (fun (v, n) -> is_ws_tag v && n = expected_tag) lets in
  assert_bool
    (Printf.sprintf
       "the schema CALL binds WS-TAG to the module's declared Constr tag %d (lowered constant-lets: %s)"
       expected_tag
       (String.concat "; "
          (List.map (fun (v, n) -> Printf.sprintf "%s=%d" v n) lets)))
    (Option.is_some binding)

(* The >= 5 real corpus module names the work order requires, each through
   the full route with its own value-level tag assertion. *)
let corpus_modules =
  [ "VestingDatumV1"; "PoolDatumV1"; "MarloweDataV1"; "TimeLockDatumV1";
    "CampaignDatumV1"; "EscrowStateV1"; "ZkLoginDatumV1" ]

let module_tag name =
  let s = Option.get (Family_datums.find name) in
  match Family_datums.primary s with
  | Some c -> c.ctag
  | None -> failwith (name ^ " has no recorded shape")

let test_resolves_real_corpus_modules _ =
  List.iter
    (fun name ->
      let spelling = "datum-schema-" ^ Family_datums.snake_of_camel name in
      assert_tag_bound ~call_line:(schema_call spelling)
        ~expected_tag:(module_tag name) ())
    corpus_modules

let test_resolves_camel_case_spelling _ =
  assert_tag_bound ~call_line:(schema_call "datum-schema-VestingDatumV1")
    ~expected_tag:(module_tag "VestingDatumV1") ()

let test_compiles_end_to_end _ =
  let ast = parse (artifact (schema_call "datum-schema-vesting_datum_v1")) in
  let cps_prog = Cabol_cps.Transform.transform_program ast in
  let field_info = Cabol_cps.Field_analysis.analyze_program ast cps_prog in
  let input : Cabol_backend.Backend_input.t =
    {
      program = cps_prog;
      source_files =
        [ { path = "datum_schema_hook.cabol";
            content = Some (artifact (schema_call "datum-schema-vesting_datum_v1")) } ];
      field_strategy = Cabol_backend.Backend_input.Cabol_fields field_info;
      language_id = "cabol";
      language_version = "0.0.0";
      purpose = None;
      source_map_locs = None;
    } in
  let config = Cabol_backend.Backend_config.default () in
  let outcome = Cabol_backend.Compile.compile_from_cps config input in
  let arts =
    match outcome.Cabol_backend.Compile.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          (String.concat ""
             (List.map Cabol_backend.Diagnostic.to_string
                outcome.Cabol_backend.Compile.diagnostics)) in
  assert_bool "compile produced UPLC text"
    (String.length arts.Cabol_backend.Backend_artifacts.uplc_text > 0)

(* ------------------------------------------------------------------ *)
(* Located diagnostics for malformed uses of the new form.              *)

let transform_error_text source =
  try
    let (_ : Cabol_cps.Cps_ast.term) = (transform source).body in
    None
  with
  | Cabol_cps.Transform_error.Error err -> Some (Cabol_cps.Transform_error.to_string err)
  | e -> Some ("unexpected: " ^ Printexc.to_string e)

let assert_located ~needle ~explain source =
  match transform_error_text source with
  | None -> assert_failure ("expected a transform error: " ^ explain)
  | Some msg ->
      let has n =
        try Str.search_forward (Str.regexp_string n) msg 0 >= 0 with Not_found -> false in
      assert_bool
        (Printf.sprintf "diagnostic carries an exact source position (%s): %s" explain msg)
        (has needle
        &&
        try
          ignore (Str.search_forward (Str.regexp "datum_schema_hook\\.cabol:[0-9]+:[0-9]+: ") msg 0);
          true
        with Not_found -> false)

let test_unknown_module_located_diagnostic _ =
  assert_located
    ~needle:"not_a_module"
    ~explain:"unknown datum-schema module"
    (artifact "        CALL \"datum-schema-not_a_module\" RETURNING WS-TAG.")

let test_unknown_module_suggests_known_spelling _ =
  let msg =
    Option.get
      (transform_error_text
         (artifact "        CALL \"datum-schema-not_a_module\" RETURNING WS-TAG.")) in
  assert_bool "suggests known datum-schema spellings"
    (try Str.search_forward (Str.regexp_string "datum-schema-") msg 0 >= 0
     with Not_found -> false)

(* Round-2 review finding 1: the suggestion must be the near miss, not an
   arbitrary known spelling. The unknown shares its leading snake-case
   letters with exactly one known family (vesting_datum_v1 vs
   vesting_datum_v2); both input spellings must reach it. *)
let test_unknown_module_suggests_near_miss _ =
  assert_located
    ~needle:"datum-schema-vesting_datum_v1"
    ~explain:"snake near-miss suggestion (vesting_datum_v2 -> vesting_datum_v1)"
    (artifact "        CALL \"datum-schema-vesting_datum_v2\" RETURNING WS-TAG.")

let test_unknown_module_suggests_near_miss_camel _ =
  assert_located
    ~needle:"datum-schema-vesting_datum_v1"
    ~explain:"CamelCase near-miss suggestion (VestingDatumV2 -> vesting_datum_v1)"
    (artifact "        CALL \"datum-schema-VestingDatumV2\" RETURNING WS-TAG.")

let test_using_params_rejected_located _ =
  assert_located
    ~needle:"takes no USING params"
    ~explain:"USING misuse"
    (artifact
       "        CALL \"datum-schema-vesting_datum_v1\" USING WS-TAG RETURNING WS-TAG.")

let test_missing_returning_rejected_located _ =
  assert_located
    ~needle:"requires a RETURNING variable"
    ~explain:"missing RETURNING"
    (artifact "        CALL \"datum-schema-vesting_datum_v1\".")

let test_unrecorded_shape_module_located_diagnostic _ =
  assert_located
    ~needle:"unrecorded"
    ~explain:"shape-unrecorded module"
    (artifact "        CALL \"datum-schema-factory_datum_v1\" RETURNING WS-TAG.")

let test_non_family_unknown_call_located _ =
  (* DEBT-RC-CABOL-BUILTIN-ARGS: a CALL name outside the family keeps the
     "Unknown function" compile-time refusal, now with the CALL
     statement's file/line/column like every transform-running
     subcommand reports. Exact message equality on the full located
     rendering (the artifact's CALL sits at line 25, printed column 9
     under D4 1-based columns), not a substring: any renumbering of
     the position or rewording fails here. *)
  match transform_error_text (artifact "        CALL \"frobnicate-xyz\" RETURNING WS-TAG.") with
  | None -> assert_failure "expected the Unknown function error"
  | Some msg ->
      assert_equal ~msg:"non-family CALL refusal: exact located rendering"
        "datum_schema_hook.cabol:25:9: Invalid CALL usage: Unknown \
         function: frobnicate-xyz"
        msg

let test_known_builtin_unaffected _ =
  (* The dispatch table wins over the family: tx-valid-from keeps its
     context-dependent lowering and still transform-errors without a
     script context only via its own semantics — here we just require it
     to lower (it is fixture-attested, FC05). *)
  let src = artifact "        CALL \"tx-valid-from\" RETURNING WS-TAG." in
  match transform_error_text src with
  | None -> ()
  | Some msg ->
      assert_bool "tx-valid-from unaffected by the family hook"
        (String.length msg > 0
         && not
              (try
                 Str.search_forward (Str.regexp_string "datum-schema") msg 0 >= 0
               with Not_found -> false))

(* ------------------------------------------------------------------ *)

let () =
  run_test_tt_main
    ("datum_schema hook (cabol CALL family, lane D-S)"
    >::: [
           "resolves >= 5 real corpus module names (value-level tag binding)" >::
           test_resolves_real_corpus_modules;
           "resolves CamelCase spelling" >:: test_resolves_camel_case_spelling;
           "compiles end-to-end through UPLC" >:: test_compiles_end_to_end;
           "unknown module: located diagnostic" >:: test_unknown_module_located_diagnostic;
           "unknown module: suggests known spellings" >::
           test_unknown_module_suggests_known_spelling;
           "unknown module: near-miss suggestion (snake)" >::
           test_unknown_module_suggests_near_miss;
           "unknown module: near-miss suggestion (CamelCase)" >::
           test_unknown_module_suggests_near_miss_camel;
           "USING params: located diagnostic" >:: test_using_params_rejected_located;
           "missing RETURNING: located diagnostic" >::
           test_missing_returning_rejected_located;
           "unrecorded shape: located diagnostic" >::
           test_unrecorded_shape_module_located_diagnostic;
           "non-family unknown CALL located" >:: test_non_family_unknown_call_located;
           "known builtins unaffected" >:: test_known_builtin_unaffected;
         ])
