(** OX-B05 Karda CPS source spans.

    Reject fabricated [karda:fusion:<name>] filenames and the fixed line 1–3
    fusion-site pattern as source-map evidence. Carry Syntax, checked, and
    Array_ir spans into located CPS. Programmatic Array_core constructors stay
    unlocated; routes without parsed source mark maps unavailable. Explicit
    tables win per name; derived locations fill missing names only and
    qualify only for an exact nonempty input source path. Pin O0/O1/O2/O3
    repeated-use order, byte-identical UPLC, exact output-file provenance,
    and disabled-route [None]. *)

open OUnit2
open Cabol_karda
open Cabol_backend
open Cabol_cps

module Cps = Cps_ast
module Opt = Cabol_common.Optimization_level
module Types = Cabol_kernel.Types
module Value = Cabol_kernel.Value
module Eval = Eval_reference

let fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let fc03_source =
  "authorized: [\"alice\"; \"bob\"; \"carol\"]\n\
   signed: authorized in tx`signatories\n\
   votes: int' signed\n\
   count: +/ votes\n\
   enough: count >= 2\n\
   require[\"at least two authorized signers\"] enough"

let fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let narrowing_source =
  "plutus: v3\n\
   ctx: ScriptContext\n\
   VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
   \n\
   s: Spending $ ctx`script\n\
   d: VestingDatum $ s`datum\n\
   \n\
   signed:   d`beneficiary in ctx`tx`signatories\n\
   unlocked: ctx`tx`validity`from >= d`deadline\n\
   require[\"vesting claim failed\"] signed & unlocked"

let script_argument_source =
  "plutus: v3\n\
   purpose: spending\n\
   datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
   redeemer: _\n\
   \n\
   signed:   datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   require[\"vesting claim failed\"] signed & unlocked"

let fc01_path = "test/karda/public-fc01.karda"
let fc03_path = "test/karda/public-fc03.karda"
let fc05_path = "test/karda/public-fc05.karda"
let residual_fc01_path = "examples/karda/fc01_fixture.karda"
let residual_fc03_path = "examples/karda/fc03.karda"
let residual_fc05_path = "examples/karda/vault_s3_claim_cancel.karda"

let fc01_spec =
  { Fc01_live.beneficiary = Types.Pub_key_hash.of_string "fc01-target";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let fc05_spec =
  { Fc05_live.beneficiary = Types.Pub_key_hash.of_string "fc05-target";
    custodian = Types.Pub_key_hash.of_string "fc05-custodian";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let contains ~needle text =
  let n = String.length needle in
  let rec loop i =
    i + n <= String.length text
    && (String.sub text i n = needle || loop (i + 1))
  in
  loop 0

let project_root =
  let rec loop directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then directory
    else
      let parent = Filename.dirname directory in
      if parent = directory then failwith "could not find project root"
      else loop parent
  in
  loop (Filename.dirname Sys.executable_name)

let read_file path =
  let channel = open_in_bin path in
  Fun.protect
    ~finally:(fun () -> close_in channel)
    (fun () -> really_input_string channel (in_channel_length channel))

let loc_of_span ~path (span : Syntax.span) : Cabol_common.Ast.loc =
  { filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let string_of_loc (loc : Cabol_common.Ast.loc) =
  Printf.sprintf "%s:%d:%d-%d:%d" loc.filename loc.line_start loc.col_start
    loc.line_end loc.col_end

let loc_equal (left : Cabol_common.Ast.loc) (right : Cabol_common.Ast.loc) =
  String.equal left.filename right.filename
  && left.line_start = right.line_start
  && left.line_end = right.line_end
  && left.col_start = right.col_start
  && left.col_end = right.col_end

let rec fold_term f acc term =
  let acc = f acc term in
  match term with
  | Cps.TLocated (_, inner) -> fold_term f acc inner
  | Cps.TLet (_, left, right) | Cps.TLetCont (_, _, left, right) ->
      fold_term f (fold_term f acc left) right
  | Cps.TApp (fn, args) ->
      List.fold_left (fold_term f) (fold_term f acc fn) args
  | Cps.TContApp (_, args) | Cps.TPrimApp (_, args, _) ->
      List.fold_left (fold_term f) acc args
  | Cps.TIf (condition, yes, no) ->
      fold_term f (fold_term f (fold_term f acc condition) yes) no
  | Cps.TSelect (inner, _) | Cps.THalt inner -> fold_term f acc inner
  | Cps.TValue _ | Cps.TVar _ | Cps.TError _ -> acc

let located_locs term =
  fold_term
    (fun acc -> function
      | Cps.TLocated (loc, _) -> loc :: acc
      | _ -> acc)
    [] term

let has_located term = located_locs term <> []

let count_loc expected term =
  List.length (List.filter (loc_equal expected) (located_locs term))

let lambda_binder_count name term =
  fold_term
    (fun count -> function
      | Cps.TApp
          ( Cps.TValue (Cps.VBuiltin "lambda"),
            [ Cps.TVar candidate; _ ] )
        when String.equal name candidate ->
          count + 1
      | _ -> count)
    0 term

let fail_error prefix error = assert_failure (prefix ^ Typed.string_of_error error)

let artifacts_of label (outcome : Compile.compile_outcome) =
  if !Surface.retirement_enabled then (

    match outcome.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          (label ^ " produced no artifacts: "
          ^ String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics))
  ) else (

    match outcome.artifacts with
    | Some arts -> arts
    | None ->
        assert_failure
          (label ^ " produced no artifacts: "
          ^ String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics))
  )


(** FAM-1: the narrowing / script-argument / canonical Surface routes are
    retired. The located outcome carries no artifacts and the single
    KARD-SURFACE-RETIRED error naming the retired shape (the source map stays
    trivially unavailable). *)
let assert_surface_retired ~shape label (outcome : Compile.compile_outcome) =
  if !Surface.retirement_enabled then (

    assert_equal ~msg:(label ^ ": retired route has no artifacts") None
      outcome.artifacts;
    match
      List.filter
        (fun (d : Diagnostic.t) -> d.Diagnostic.severity = Diagnostic.Error)
        outcome.diagnostics
    with
    | [ diag ] ->
        assert_equal ~msg:(label ^ ": retired code") "KARD-SURFACE-RETIRED"
          diag.Diagnostic.code;
        assert_bool
          (label ^ ": retired shape: " ^ diag.Diagnostic.message)
          (contains ~needle:shape diag.Diagnostic.message)
    | _ -> assert_failure (label ^ ": retired route must report one Error")
  ) else (

    (* Retirement OFF: the older route runs as on main — it never reports
       KARD-SURFACE-RETIRED. Callers with main counterparts pin the exact
       legacy behaviour in their own OFF branches; this generic pin covers
       the lane-new callers. *)
    List.iter
      (fun (d : Diagnostic.t) ->
        assert_bool
          (label ^ ": older route must not retire with retirement OFF, got: "
         ^ Diagnostic.to_string d)
          (d.Diagnostic.code <> "KARD-SURFACE-RETIRED"))
      outcome.diagnostics
  )

let decode_map label text =
  match
    Source_map_v3.decode ~empty_policy:Source_map_v3.Require_nonempty text
  with
  | Ok decoded -> decoded
  | Error error ->
      assert_failure
        (label ^ " source-map decode failed: "
        ^ Source_map_v3.error_to_string error)

let fusion_outcome ?config () =
  Array_core.compile_bulk_filter_map_sum_list_walk_residual ?config
    ~name:"Karda-kard4-smap" ~amounts:[ 1; 2; 3; 10 ] ~min_keep:3
    ~mode:Array_core.Map_double ~threshold:26 ~reject_message:"smap" ()

let fusion_config level =
  let config = Backend_config.default () in
  { config with
    optimization = level;
    language_id = "karda";
    language_version = "0.0.0";
    compiler_version = "karda-cps-spans";
    deterministic_seed = "karda-cps-spans";
    residual_mode = Some Backend_artifacts.Fixture_residual;
    emit_source_map = true;
    pretty = true }

let live_config level =
  let config = Backend_config.default () in
  { config with
    optimization = level;
    language_id = "karda";
    language_version = "0.0.0";
    compiler_version = "karda-cps-spans";
    deterministic_seed = "karda-cps-spans";
    residual_mode = Some Backend_artifacts.Residual;
    emit_source_map = true;
    pretty = true }

let compile_input level input = Compile.compile_from_cps (live_config level) input

let opt_levels = [ Opt.O0; Opt.O1; Opt.O2; Opt.O3 ]

let string_of_level = Opt.to_string

let assert_no_fusion_filename label text =
  assert_bool (label ^ " must not name karda:fusion:")
    (not (contains ~needle:"karda:fusion:" text))

let assert_no_fabricated_fusion_lines label mappings =
  let fabricated mapping =
    contains ~needle:"karda:fusion:" mapping.Source_map_v3.source
    && (String.equal mapping.name "filter_keep"
       || String.equal mapping.name "map_apply"
       || String.equal mapping.name "acc_add")
    && mapping.original_line <= 2
  in
  assert_bool
    (label ^ " must not use fabricated fusion lines 1-3")
    (not (List.exists fabricated mappings))

let compile_fc01_live () =
  match
    Fc01_live.lower_source ~path:fc01_path ~guard_id:"karda-public-fc01"
      ~specialization:fc01_spec fc01_source
  with
  | Error error -> fail_error "FC01 live lower: " error
  | Ok plan ->
      (match Fc01_live.compile plan with
       | Error error -> fail_error "FC01 live compile: " error
       | Ok compiled -> (plan, compiled))

let compile_fc03_live () =
  match
    Fc03_live.lower_source ~path:fc03_path ~guard_id:"karda-public-fc03"
      ~maximum:(Z.of_int 8) fc03_source
  with
  | Error error -> fail_error "FC03 live lower: " error
  | Ok plan ->
      (match Fc03_live.compile plan with
       | Error error -> fail_error "FC03 live compile: " error
       | Ok compiled -> (plan, compiled))

let compile_fc05_live () =
  match
    Fc05_live.lower_source ~path:fc05_path
      ~output_guard_id:"karda-public-fc05-outputs"
      ~signer_guard_id:"karda-public-fc05-signers" ~specialization:fc05_spec
      fc05_source
  with
  | Error error -> fail_error "FC05 live lower: " error
  | Ok plan ->
      (match Fc05_live.compile plan with
       | Error error -> fail_error "FC05 live compile: " error
       | Ok compiled -> (plan, compiled))

let fc01_matches_loc plan =
  match Array_ir.operations (Fc01_live.array_plan plan) with
  | _credentials :: matches :: _ -> loc_of_span ~path:fc01_path (Array_ir.span matches)
  | _ -> assert_failure "FC01 Array_ir operation count changed"

let fc03_signed_loc plan =
  match Array_ir.operations (Fc03_live.array_plan plan) with
  | _authorized :: signed :: _ -> loc_of_span ~path:fc03_path (Array_ir.span signed)
  | _ -> assert_failure "FC03 Array_ir operation count changed"

let fc05_matches_loc plan =
  match Array_ir.operations (Fc05_live.array_plan plan) with
  | _credentials :: matches :: _ -> loc_of_span ~path:fc05_path (Array_ir.span matches)
  | _ -> assert_failure "FC05 Array_ir operation count changed"

let require_located label term =
  assert_bool (label ^ " CPS must carry TLocated wrappers") (has_located term)

let require_loc_present label expected term =
  assert_bool
    (label ^ " must carry Array_ir loc " ^ string_of_loc expected)
    (count_loc expected term > 0)

let mapping_coords mappings name =
  List.filter_map
    (fun mapping ->
      if String.equal mapping.Source_map_v3.name name then
        Some
          ( mapping.source,
            mapping.original_line,
            mapping.original_column )
      else None)
    mappings

let v3_coords (loc : Cabol_common.Ast.loc) =
  (loc.filename, loc.line_start - 1, loc.col_start)

(** {1 Fabricated fusion evidence} *)

let test_programmatic_fusion_map_unavailable _ =
  if !Surface.retirement_enabled then (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    assert_equal ~msg:"programmatic fusion map is unavailable"
      None arts.source_map_v3
  ) else (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    assert_equal ~msg:"programmatic fusion map is unavailable"
      None arts.source_map_v3
  )


let test_programmatic_fusion_rejects_karda_fusion _ =
  if !Surface.retirement_enabled then (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    (match arts.source_map_v3 with
     | None -> ()
     | Some text ->
         assert_no_fusion_filename "programmatic fusion JSON" text;
         let decoded = decode_map "programmatic fusion" text in
         List.iter
           (fun mapping ->
             assert_no_fusion_filename
               ("named mapping " ^ mapping.Source_map_v3.name)
               mapping.source)
           decoded.named_mappings)
  ) else (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    (match arts.source_map_v3 with
     | None -> ()
     | Some text ->
         assert_no_fusion_filename "programmatic fusion JSON" text;
         let decoded = decode_map "programmatic fusion" text in
         List.iter
           (fun mapping ->
             assert_no_fusion_filename
               ("named mapping " ^ mapping.Source_map_v3.name)
               mapping.source)
           decoded.named_mappings)
  )


let test_programmatic_fusion_rejects_fixed_lines_1_3 _ =
  if !Surface.retirement_enabled then (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    match arts.source_map_v3 with
    | None -> ()
    | Some text ->
        assert_no_fusion_filename "programmatic fusion lines JSON" text;
        let decoded = decode_map "programmatic fusion lines" text in
        assert_no_fabricated_fusion_lines "programmatic fusion"
          decoded.named_mappings;
        assert_bool
          "fusion mappings must not use karda:fusion original lines 1-3"
          (not
             (List.exists
                (fun mapping ->
                  contains ~needle:"karda:fusion:" mapping.Source_map_v3.source
                  && mapping.original_line <= 2)
                decoded.named_mappings))
  ) else (

    let arts = artifacts_of "programmatic fusion" (fusion_outcome ()) in
    match arts.source_map_v3 with
    | None -> ()
    | Some text ->
        assert_no_fusion_filename "programmatic fusion lines JSON" text;
        let decoded = decode_map "programmatic fusion lines" text in
        assert_no_fabricated_fusion_lines "programmatic fusion"
          decoded.named_mappings;
        assert_bool
          "fusion mappings must not use karda:fusion original lines 1-3"
          (not
             (List.exists
                (fun mapping ->
                  contains ~needle:"karda:fusion:" mapping.Source_map_v3.source
                  && mapping.original_line <= 2)
                decoded.named_mappings))
  )


let test_array_core_fusion_program_unlocated _ =
  let program =
    Array_core.bulk_filter_map_sum_list_walk_residual_program
      ~name:"Karda-kard4-smap" ~amounts:[ 1; 2; 3; 10 ] ~min_keep:3
      ~mode:Array_core.Map_double ~threshold:26 ~reject_message:"smap"
  in
  assert_bool "public Array_core fusion constructor stays unlocated"
    (not (has_located program.body))

(** {1 Located CPS from Syntax / checked / Array_ir} *)

let test_fc01_live_cps_carries_array_ir_spans _ =
  let plan, compiled = compile_fc01_live () in
  let body = (Fc01_live.cps_program compiled).body in
  let expected = fc01_matches_loc plan in
  require_located "FC01 live" body;
  require_loc_present "FC01 live matches" expected body;
  assert_bool "FC01 live loc uses the real source path"
    (List.for_all
       (fun loc -> String.equal loc.Cabol_common.Ast.filename fc01_path)
       (located_locs body));
  assert_bool "FC01 live loc is not karda:fusion"
    (not
       (List.exists
          (fun loc -> contains ~needle:"karda:fusion:" loc.Cabol_common.Ast.filename)
          (located_locs body)));
  assert_bool "FC01 repeated fusion uses share the Array_ir matches span"
    (count_loc expected body >= 2)

let test_fc03_live_cps_carries_array_ir_spans _ =
  let plan, compiled = compile_fc03_live () in
  let body = (Fc03_live.cps_program compiled).body in
  let expected = fc03_signed_loc plan in
  require_located "FC03 live" body;
  require_loc_present "FC03 live signed" expected body;
  assert_bool "FC03 live loc uses the real source path"
    (List.for_all
       (fun loc -> String.equal loc.Cabol_common.Ast.filename fc03_path)
       (located_locs body))

let test_fc05_live_cps_carries_array_ir_spans _ =
  let plan, compiled = compile_fc05_live () in
  let body = (Fc05_live.cps_program compiled).body in
  let expected = fc05_matches_loc plan in
  require_located "FC05 live" body;
  require_loc_present "FC05 live matches" expected body;
  assert_bool "FC05 live loc uses the real source path"
    (List.for_all
       (fun loc -> String.equal loc.Cabol_common.Ast.filename fc05_path)
       (located_locs body));
  assert_bool "FC05 repeated fusion uses share the Array_ir matches span"
    (count_loc expected body >= 2)

let test_fc01_residual_cps_located _ =
  let checked =
    match
      Fc01_residual.lower_source ~guard_id:"fc01-test"
        ~source_guard:"fixture outputs" ~maximum:(Z.of_int 8) fc01_source
    with
    | Ok value -> value
    | Error error -> fail_error "FC01 residual lower: " error
  in
  let target = Types.Pub_key_hash.of_string "fc01-target" in
  let address =
    Cabol_kernel.Credential.make
      ~payment:(Cabol_kernel.Credential.payment_pubkey target) ()
  in
  let fixture =
    { Fc01_residual.outputs =
        [ { address;
            value = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int 5)) } ];
      datum_amount = Z.of_int 5;
      datum_deadline = Z.of_int 10;
      validity_from = Z.of_int 10 }
  in
  match
    Fc01_residual.compile ~path:residual_fc01_path ~checked ~target fixture
  with
  | Error error -> fail_error "FC01 residual compile: " error
  | Ok artifact ->
      let body = (Fc01_residual.cps_program artifact).body in
      require_located "FC01 residual" body;
      let expected =
        loc_of_span ~path:residual_fc01_path (Fc01_residual.source_span checked)
      in
      require_loc_present "FC01 residual program" expected body;
      assert_bool "FC01 residual retains a real source-map table"
        (match (Fc01_residual.input artifact).source_map_locs with
         | Some _ -> true
         | None -> false);
      assert_bool "FC01 residual loc uses the residual source path"
        (List.for_all
           (fun loc ->
             String.equal loc.Cabol_common.Ast.filename residual_fc01_path)
           (located_locs body))

let test_fc05_residual_cps_located _ =
  let checked =
    match
      Fc05_residual.lower_source ~output_guard_id:"fc05-outputs"
        ~signer_guard_id:"fc05-signers" ~output_source:"tx.outputs length"
        ~signer_source:"tx.signatories length" ~output_maximum:(Z.of_int 8)
        ~signer_maximum:(Z.of_int 8) fc05_source
    with
    | Ok value -> value
    | Error error -> fail_error "FC05 residual lower: " error
  in
  let beneficiary = Types.Pub_key_hash.of_string "k3g-beneficiary" in
  let custodian = Types.Pub_key_hash.of_string "k3g-custodian" in
  let address =
    Cabol_kernel.Credential.make
      ~payment:(Cabol_kernel.Credential.payment_pubkey beneficiary) ()
  in
  let fixture =
    { Fc05_residual.outputs =
        [ { address;
            value = Value.of_lovelace (Types.Lovelace.of_z (Z.of_int 5)) } ];
      signers = [ beneficiary ];
      beneficiary;
      custodian;
      amount = Z.of_int 5;
      deadline = Z.of_int 10;
      validity_from = Z.of_int 10;
      action = "CLAIM" }
  in
  match Fc05_residual.compile ~path:residual_fc05_path ~checked fixture with
  | Error error -> fail_error "FC05 residual compile: " error
  | Ok artifact ->
      let body = (Fc05_residual.cps_program artifact).body in
      require_located "FC05 residual" body;
      let expected =
        loc_of_span ~path:residual_fc05_path (Fc05.source_span checked)
      in
      require_loc_present "FC05 residual program" expected body;
      assert_bool "FC05 residual retains a real source-map table"
        (match (Fc05_residual.input artifact).source_map_locs with
         | Some _ -> true
         | None -> false)

let test_fc03_residual_map_uses_real_path _ =
  if !Surface.retirement_enabled then (

    match
      Fc03_residual.compile_source ~path:residual_fc03_path
        ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8)
        ~signers:[ "alice"; "bob" ] fc03_source
    with
    | Error error -> fail_error "FC03 residual compile: " error
    | Ok outcome ->
        let arts = artifacts_of "FC03 residual" outcome in
        (match arts.source_map_v3 with
         | None -> assert_failure "FC03 residual map missing"
         | Some text ->
             assert_no_fusion_filename "FC03 residual" text;
             assert_bool "FC03 residual map keeps the input path"
               (contains ~needle:("\"file\": \"" ^ residual_fc03_path ^ ".uplc\"")
                  text);
             let decoded = decode_map "FC03 residual" text in
             List.iter
               (fun mapping ->
                 assert_equal ~msg:"FC03 residual mapping source"
                   residual_fc03_path mapping.Source_map_v3.source)
               decoded.named_mappings)
  ) else (

    match
      Fc03_residual.compile_source ~path:residual_fc03_path
        ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8)
        ~signers:[ "alice"; "bob" ] fc03_source
    with
    | Error error -> fail_error "FC03 residual compile: " error
    | Ok outcome ->
        let arts = artifacts_of "FC03 residual" outcome in
        (match arts.source_map_v3 with
         | None -> assert_failure "FC03 residual map missing"
         | Some text ->
             assert_no_fusion_filename "FC03 residual" text;
             assert_bool "FC03 residual map keeps the input path"
               (contains ~needle:("\"file\": \"" ^ residual_fc03_path ^ ".uplc\"")
                  text);
             let decoded = decode_map "FC03 residual" text in
             List.iter
               (fun mapping ->
                 assert_equal ~msg:"FC03 residual mapping source"
                   residual_fc03_path mapping.Source_map_v3.source)
               decoded.named_mappings)
  )


(** {1 O0/O1/O2/O3 repeated-use order, UPLC, provenance} *)

let uplc_origins name term =
  let module U = Cabol_uplc.Uplc_ast in
  let rec walk origin = function
    | U.TLocated (loc, inner) -> walk (Some loc) inner
    | U.Var (U.Name (candidate, _)) when candidate = name ->
        [Option.get origin]
    | U.Lambda (_, body) | U.Delay body | U.Force body -> walk origin body
    | U.Apply (fn, arg) -> walk origin fn @ walk origin arg
    | U.Case (c, bs) -> walk origin c @ List.concat_map (walk origin) bs
    | U.Var _ | U.Constant _ | U.Builtin _ | U.Error -> []
  in
  walk None term

(* Lane 97 (paid-sum dedup fix, 2026-11-14): no stable "matches" binder
   remains. The old binder was never the filter output: label_source_loop
   had renamed the dup walk's list parameter (lambda-bound at the filter
   span with three uses) to the language row name. The dedup walk is
   removed, so no lambda binder at the matches row qualifies for the
   rename. The filter output itself remains bound (paid_filter_matches
   continuation parameter at the matches site) and remains mapped under
   its generated name — pinned by the FC01 live generated-site names
   and the tooling mapped-site counts. Pin the absence so a reappearing
   "matches" binder trips. *)
let test_repeated_use_order_o0_o1_o2_o3 _ =
  if !Surface.retirement_enabled then (

    let _plan, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    assert_equal ~msg:"no stable matches binder remains" 0
      (lambda_binder_count "matches" input.program.body);
    List.iter (fun level ->
      let arts = artifacts_of "FC01 origin composition" (compile_input level input) in
      let uses = uplc_origins "matches" arts.uplc_program.term in
      assert_equal ~msg:("no retained matches uses at " ^ string_of_level level)
        ~printer:string_of_int 0 (List.length uses);
      let decoded = decode_map "FC01 origins" (Option.get arts.source_map_v3) in
      assert_equal ~msg:"no matches node origins remain" []
        (mapping_coords decoded.named_mappings "matches");
      assert_no_fusion_filename "FC01 live" (Option.get arts.source_map_v3)) opt_levels
  ) else (

    let _plan, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    assert_equal ~msg:"no stable matches binder remains" 0
      (lambda_binder_count "matches" input.program.body);
    List.iter (fun level ->
      let arts = artifacts_of "FC01 origin composition" (compile_input level input) in
      let uses = uplc_origins "matches" arts.uplc_program.term in
      assert_equal ~msg:("no retained matches uses at " ^ string_of_level level)
        ~printer:string_of_int 0 (List.length uses);
      let decoded = decode_map "FC01 origins" (Option.get arts.source_map_v3) in
      assert_equal ~msg:"no matches node origins remain" []
        (mapping_coords decoded.named_mappings "matches");
      assert_no_fusion_filename "FC01 live" (Option.get arts.source_map_v3)) opt_levels
  )


let test_removed_early_use_keeps_late_origin _ =
  if !Surface.retirement_enabled then (

    let _, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    let origin line col = Cabol_common.Ast.{filename = fc01_path;
      line_start = line; line_end = line; col_start = col; col_end = col + 1} in
    let early = origin 2 1 and late = origin 8 3 and decl = origin 1 0 in
    let body = Cps.TLet ("unused", Cps.TLocated (early, Cps.TVar "ctx"),
      Cps.THalt (Cps.TLocated (late, Cps.TVar "ctx"))) in
    let program = {input.program with body} in
    let locs = Backend_input.{loc_map = ["ctx", decl; "_program", decl];
      use_locs = []; use_site_names = []; output_file = "actual-output.uplc"} in
    List.iter (fun level ->
      let arts = artifacts_of "removed early" (compile_input level
        {input with program; source_map_locs = Some locs}) in
      let decoded = decode_map "removed early" (Option.get arts.source_map_v3) in
      let uses = uplc_origins "ctx" arts.uplc_program.term in
      assert_equal (if level = Opt.O0 then [late; early] else [late]) uses;
      assert_equal ~msg:"no declaration fallback on a located use"
        (v3_coords decl :: List.map v3_coords uses)
        (mapping_coords decoded.named_mappings "ctx")) opt_levels
  ) else (

    let _, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    let origin line col = Cabol_common.Ast.{filename = fc01_path;
      line_start = line; line_end = line; col_start = col; col_end = col + 1} in
    let early = origin 2 1 and late = origin 8 3 and decl = origin 1 0 in
    let body = Cps.TLet ("unused", Cps.TLocated (early, Cps.TVar "ctx"),
      Cps.THalt (Cps.TLocated (late, Cps.TVar "ctx"))) in
    let program = {input.program with body} in
    let locs = Backend_input.{loc_map = ["ctx", decl; "_program", decl];
      use_locs = []; use_site_names = []; output_file = "actual-output.uplc"} in
    List.iter (fun level ->
      let arts = artifacts_of "removed early" (compile_input level
        {input with program; source_map_locs = Some locs}) in
      let decoded = decode_map "removed early" (Option.get arts.source_map_v3) in
      let uses = uplc_origins "ctx" arts.uplc_program.term in
      assert_equal (if level = Opt.O0 then [late; early] else [late]) uses;
      assert_equal ~msg:"no declaration fallback on a located use"
        (v3_coords decl :: List.map v3_coords uses)
        (mapping_coords decoded.named_mappings "ctx")) opt_levels
  )


let test_source_shift_and_output_leaf _ =
  if !Surface.retirement_enabled then (

    let _, compiled = compile_fc01_live () in
    let original = Fc01_live.input compiled in
    let shifted_source = "\n\n\n" ^
      String.concat "\n" (List.map (fun line -> "    " ^ line)
        (String.split_on_char '\n' fc01_source)) in
    let plan = match Fc01_live.lower_source ~path:fc01_path
      ~guard_id:"karda-public-fc01" ~specialization:fc01_spec shifted_source with
      | Ok plan -> plan | Error e -> fail_error "shifted lower" e in
    let shifted = match Fc01_live.compile plan with
      | Ok compiled -> Fc01_live.input compiled
      | Error e -> fail_error "shifted compile" e in
    let shifted = {shifted with source_map_locs = Option.map
      (fun locs -> {locs with Backend_input.output_file = "chosen-output.uplc"})
      shifted.source_map_locs} in
    List.iter (fun level ->
      let before = artifacts_of "before shift" (compile_input level original) in
      let after = artifacts_of "after shift" (compile_input level shifted) in
      assert_equal ~msg:"source indentation cannot change UPLC bytes"
        before.uplc_text after.uplc_text;
      let bm = decode_map "before shift" (Option.get before.source_map_v3) in
      let am = decode_map "after shift" (Option.get after.source_map_v3) in
      assert_bool "shift regression is nonvacuous" (bm.named_mappings <> []);
      assert_equal (List.length bm.named_mappings) (List.length am.named_mappings);
      List.iter2 (fun (b : Source_map_v3.named_mapping) (a : Source_map_v3.named_mapping) ->
        assert_equal b.name a.name;
        assert_equal ~msg:"every original line shifts by three" (b.original_line + 3) a.original_line;
        assert_equal ~msg:"every original column shifts by four" (b.original_column + 4) a.original_column;
        assert_equal fc01_path a.source) bm.named_mappings am.named_mappings;
      let json = Yojson.Safe.from_string (Option.get after.source_map_v3) in
      assert_equal (`String "chosen-output.uplc") (Yojson.Safe.Util.member "file" json)) opt_levels
  ) else (

    let _, compiled = compile_fc01_live () in
    let original = Fc01_live.input compiled in
    let shifted_source = "\n\n\n" ^
      String.concat "\n" (List.map (fun line -> "    " ^ line)
        (String.split_on_char '\n' fc01_source)) in
    let plan = match Fc01_live.lower_source ~path:fc01_path
      ~guard_id:"karda-public-fc01" ~specialization:fc01_spec shifted_source with
      | Ok plan -> plan | Error e -> fail_error "shifted lower" e in
    let shifted = match Fc01_live.compile plan with
      | Ok compiled -> Fc01_live.input compiled
      | Error e -> fail_error "shifted compile" e in
    let shifted = {shifted with source_map_locs = Option.map
      (fun locs -> {locs with Backend_input.output_file = "chosen-output.uplc"})
      shifted.source_map_locs} in
    List.iter (fun level ->
      let before = artifacts_of "before shift" (compile_input level original) in
      let after = artifacts_of "after shift" (compile_input level shifted) in
      assert_equal ~msg:"source indentation cannot change UPLC bytes"
        before.uplc_text after.uplc_text;
      let bm = decode_map "before shift" (Option.get before.source_map_v3) in
      let am = decode_map "after shift" (Option.get after.source_map_v3) in
      assert_bool "shift regression is nonvacuous" (bm.named_mappings <> []);
      assert_equal (List.length bm.named_mappings) (List.length am.named_mappings);
      List.iter2 (fun (b : Source_map_v3.named_mapping) (a : Source_map_v3.named_mapping) ->
        assert_equal b.name a.name;
        assert_equal ~msg:"every original line shifts by three" (b.original_line + 3) a.original_line;
        assert_equal ~msg:"every original column shifts by four" (b.original_column + 4) a.original_column;
        assert_equal fc01_path a.source) bm.named_mappings am.named_mappings;
      let json = Yojson.Safe.from_string (Option.get after.source_map_v3) in
      assert_equal (`String "chosen-output.uplc") (Yojson.Safe.Util.member "file" json)) opt_levels
  )


let test_mismatched_origin_is_not_qualified _ =
  if !Surface.retirement_enabled then (

    let _, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    let locs = Backend_input.{loc_map=[]; use_locs=[]; use_site_names=[];
      output_file="unqualified.uplc"} in
    List.iter (fun path ->
      let arts = artifacts_of "unqualified origins" (compile_input Opt.O1
        {input with source_files=[{path; content=None}]; source_map_locs=Some locs}) in
      let decoded = match Source_map_v3.decode ~empty_policy:Source_map_v3.Allow_empty
        (Option.get arts.source_map_v3) with
        | Ok decoded -> decoded
        | Error e -> assert_failure (Source_map_v3.error_to_string e) in
      assert_equal ~msg:"no mismatched/empty source origin may create a mapping"
        [] decoded.named_mappings) [""; "different.karda"]
  ) else (

    let _, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    let locs = Backend_input.{loc_map=[]; use_locs=[]; use_site_names=[];
      output_file="unqualified.uplc"} in
    List.iter (fun path ->
      let arts = artifacts_of "unqualified origins" (compile_input Opt.O1
        {input with source_files=[{path; content=None}]; source_map_locs=Some locs}) in
      let decoded = match Source_map_v3.decode ~empty_policy:Source_map_v3.Allow_empty
        (Option.get arts.source_map_v3) with
        | Ok decoded -> decoded
        | Error e -> assert_failure (Source_map_v3.error_to_string e) in
      assert_equal ~msg:"no mismatched/empty source origin may create a mapping"
        [] decoded.named_mappings) [""; "different.karda"]
  )


let test_byte_identical_uplc_located_vs_stripped _ =
  if !Surface.retirement_enabled then (

    let _plan, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    require_located "FC01 live UPLC pair" input.program.body;
    let stripped =
      { input.program with body = Cps.strip_locations input.program.body }
    in
    let located_arts =
      artifacts_of "located FC01" (compile_input Opt.O1 input)
    in
    let stripped_arts =
      artifacts_of "stripped FC01"
        (compile_input Opt.O1 { input with program = stripped })
    in
    assert_equal ~msg:"located CPS must not change UPLC bytes"
      located_arts.uplc_text stripped_arts.uplc_text;
    assert_equal ~msg:"located CPS must not change compact UPLC bytes"
      located_arts.uplc_compact_text stripped_arts.uplc_compact_text;
    List.iter
      (fun level ->
        let fusion_located =
          artifacts_of
            ("fusion " ^ string_of_level level)
            (fusion_outcome ~config:(fusion_config level) ())
        in
        let raw_program =
          Array_core.bulk_filter_map_sum_list_walk_residual_program
            ~name:"Karda-kard4-smap" ~amounts:[ 1; 2; 3; 10 ] ~min_keep:3
            ~mode:Array_core.Map_double ~threshold:26 ~reject_message:"smap"
        in
        assert_bool "fusion constructor remains unlocated"
          (not (has_located raw_program.body));
        let fusion_again =
          artifacts_of
            ("fusion again " ^ string_of_level level)
            (fusion_outcome ~config:(fusion_config level) ())
        in
        assert_equal
          ~msg:("fusion UPLC is deterministic at " ^ string_of_level level)
          fusion_located.uplc_text fusion_again.uplc_text)
      opt_levels
  ) else (

    let _plan, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    require_located "FC01 live UPLC pair" input.program.body;
    let stripped =
      { input.program with body = Cps.strip_locations input.program.body }
    in
    let located_arts =
      artifacts_of "located FC01" (compile_input Opt.O1 input)
    in
    let stripped_arts =
      artifacts_of "stripped FC01"
        (compile_input Opt.O1 { input with program = stripped })
    in
    assert_equal ~msg:"located CPS must not change UPLC bytes"
      located_arts.uplc_text stripped_arts.uplc_text;
    assert_equal ~msg:"located CPS must not change compact UPLC bytes"
      located_arts.uplc_compact_text stripped_arts.uplc_compact_text;
    List.iter
      (fun level ->
        let fusion_located =
          artifacts_of
            ("fusion " ^ string_of_level level)
            (fusion_outcome ~config:(fusion_config level) ())
        in
        let raw_program =
          Array_core.bulk_filter_map_sum_list_walk_residual_program
            ~name:"Karda-kard4-smap" ~amounts:[ 1; 2; 3; 10 ] ~min_keep:3
            ~mode:Array_core.Map_double ~threshold:26 ~reject_message:"smap"
        in
        assert_bool "fusion constructor remains unlocated"
          (not (has_located raw_program.body));
        let fusion_again =
          artifacts_of
            ("fusion again " ^ string_of_level level)
            (fusion_outcome ~config:(fusion_config level) ())
        in
        assert_equal
          ~msg:("fusion UPLC is deterministic at " ^ string_of_level level)
          fusion_located.uplc_text fusion_again.uplc_text)
      opt_levels
  )


let test_output_file_provenance _ =
  let _plan, compiled = compile_fc01_live () in
  let input = Fc01_live.input compiled in
  (match input.source_map_locs with
   | None -> assert_failure "FC01 live explicit table missing"
   | Some locs ->
       assert_equal ~msg:"FC01 live output_file"
         (fc01_path ^ ".uplc") locs.output_file);
  let arts = Fc01_live.artifact compiled in
  (match arts.source_map_v3 with
   | None -> assert_failure "FC01 live emitted map missing"
   | Some text ->
       assert_bool "emitted map file is the input path plus .uplc"
         (contains ~needle:("\"file\": \"" ^ fc01_path ^ ".uplc\"") text));
  let _fc03_plan, fc03_compiled = compile_fc03_live () in
  (match (Fc03_live.input fc03_compiled).source_map_locs with
   | None -> assert_failure "FC03 live explicit table missing"
   | Some locs ->
       assert_equal ~msg:"FC03 live output_file"
         (fc03_path ^ ".uplc") locs.output_file);
  let _fc05_plan, fc05_compiled = compile_fc05_live () in
  (match (Fc05_live.input fc05_compiled).source_map_locs with
   | None -> assert_failure "FC05 live explicit table missing"
   | Some locs ->
       assert_equal ~msg:"FC05 live output_file"
         (fc05_path ^ ".uplc") locs.output_file)

let test_disabled_routes_none _ =
  if !Surface.retirement_enabled then (

    let smoke = artifacts_of "smoke" (Karda.compile_smoke ()) in
    assert_equal ~msg:"smoke map is disabled" None smoke.source_map_v3;
    assert_bool "smoke CPS stays unlocated"
      (not (has_located (Karda.smoke_program ()).body));
    (* FAM-1: the narrowing / script-argument Surface routes are retired; the
       located refusal carries no artifacts (hence no map) and names the
       retired shape. *)
    assert_surface_retired ~shape:"narrowing surface" "narrowing"
      (Surface.compile_located ~path:"karda-narrowing.karda" narrowing_source);
    assert_surface_retired ~shape:"script-argument surface" "script-argument"
      (Surface.compile_located ~path:"karda-script-argument.karda"
         script_argument_source)
  ) else (

    let smoke = artifacts_of "smoke" (Karda.compile_smoke ()) in
    assert_equal ~msg:"smoke map is disabled" None smoke.source_map_v3;
    assert_bool "smoke CPS stays unlocated"
      (not (has_located (Karda.smoke_program ()).body));
    let narrowing =
      artifacts_of "narrowing"
        (Surface.compile_located ~path:"karda-narrowing.karda" narrowing_source)
    in
    assert_equal ~msg:"narrowing map is disabled" None narrowing.source_map_v3;
    let script_argument =
      artifacts_of "script-argument"
        (Surface.compile_located ~path:"karda-script-argument.karda"
           script_argument_source)
    in
    assert_equal ~msg:"script_argument map is disabled"
      None script_argument.source_map_v3
  )


let test_explicit_tables_win_and_are_retained _ =
  let plan, compiled = compile_fc01_live () in
  let input = Fc01_live.input compiled in
  match input.source_map_locs with
  | None -> assert_failure "FC01 live explicit table was deleted"
  | Some locs ->
      let expected = fc01_matches_loc plan in
      (match List.assoc_opt "matches" locs.loc_map with
       | None -> assert_failure "explicit matches site was deleted"
       | Some loc ->
           assert_equal ~printer:string_of_loc ~msg:"explicit matches loc"
             expected loc);
      assert_equal ~msg:"located routes never supply a name-ordered use queue"
        [] locs.use_locs;
      assert_equal [] locs.use_site_names;
      List.iter
        (fun (name, loc) ->
          assert_bool (name ^ " explicit filename matches the input path")
            (String.equal loc.Cabol_common.Ast.filename fc01_path);
          assert_bool (name ^ " is not a fabricated fusion file")
            (not (contains ~needle:"karda:fusion:" loc.filename)))
        locs.loc_map;
      (* Derived locations may fill names the explicit table lacks, but they
         must not replace an explicit loc or concatenate a second use queue. *)
      let explicit_names = List.map fst locs.loc_map in
      let unique =
        List.sort_uniq String.compare explicit_names
      in
      assert_equal ~msg:"explicit loc_map keeps one loc per name"
        (List.length unique) (List.length explicit_names)

(* R2 (lane 97 r2): the "matches" language row no longer has node origins
   (the renamed dup-walk binder is gone), so the precedence differential is
   re-targeted to the selected-row paid-loop list binder, which keeps node
   origins at every opt level. Decoded name:
   a4g:karda-fc01-live/selected/paid_loop_xs/0. The stale-"matches"
   absence stays pinned by the repeated-use test above. *)
let precedence_probe_name =
  "a4g_x6bx61x72x64x61x2dx66x63x30x31x2dx6cx69x76x65_x73x65x6cx65x63x74x65x64_x70x61x69x64x5fx6cx6fx6fx70x5fx78x73_0"

let test_missing_derived_and_explicit_precedence_differential _ =
  if !Surface.retirement_enabled then (

    let _, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    let locs = Option.get input.source_map_locs in
    assert_equal [] locs.use_locs;
    assert_equal [] locs.use_site_names;
    let original = List.assoc precedence_probe_name locs.loc_map in
    let declaration = {original with Cabol_common.Ast.line_start = 99; line_end = 99} in
    let locs = {locs with loc_map = (precedence_probe_name, declaration) ::
      List.remove_assoc precedence_probe_name locs.loc_map} in
    List.iter (fun level ->
      let arts = artifacts_of "explicit declaration" (compile_input level
        {input with source_map_locs = Some locs}) in
      let uses = uplc_origins precedence_probe_name arts.uplc_program.term in
      assert_bool "precedence check is nonvacuous: the probe row keeps node uses"
        (uses <> []);
      assert_bool "uses keep node coordinates, not the declaration fallback"
        (List.for_all (fun loc -> not (loc_equal declaration loc)) uses);
      let decoded = decode_map "explicit declaration" (Option.get arts.source_map_v3) in
      assert_equal (v3_coords declaration :: List.map v3_coords uses)
        (mapping_coords decoded.named_mappings precedence_probe_name)) opt_levels
  ) else (

    let _, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    let locs = Option.get input.source_map_locs in
    assert_equal [] locs.use_locs;
    assert_equal [] locs.use_site_names;
    let original = List.assoc precedence_probe_name locs.loc_map in
    let declaration = {original with Cabol_common.Ast.line_start = 99; line_end = 99} in
    let locs = {locs with loc_map = (precedence_probe_name, declaration) ::
      List.remove_assoc precedence_probe_name locs.loc_map} in
    List.iter (fun level ->
      let arts = artifacts_of "explicit declaration" (compile_input level
        {input with source_map_locs = Some locs}) in
      let uses = uplc_origins precedence_probe_name arts.uplc_program.term in
      assert_bool "precedence check is nonvacuous: the probe row keeps node uses"
        (uses <> []);
      assert_bool "uses keep node coordinates, not the declaration fallback"
        (List.for_all (fun loc -> not (loc_equal declaration loc)) uses);
      let decoded = decode_map "explicit declaration" (Option.get arts.source_map_v3) in
      assert_equal (v3_coords declaration :: List.map v3_coords uses)
        (mapping_coords decoded.named_mappings precedence_probe_name)) opt_levels
  )


let test_no_new_wrapped_cps_helper_unit _ =
  let dune_path = Filename.concat project_root "src/karda/dune" in
  let helper_path = Filename.concat project_root "src/karda/cps_spans.ml" in
  let dune = read_file dune_path in
  assert_bool "OX-B05 must not add a wrapped cps_spans unit"
    (not (contains ~needle:"cps_spans" dune));
  assert_bool "OX-B05 helper must not exist as an installed wrapped module"
    (not (Sys.file_exists helper_path))

let test_derived_qualifies_only_for_exact_source_path _ =
  if !Surface.retirement_enabled then (

    let _plan, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    (match input.source_files with
     | [ { path; content = Some _ } ] ->
         assert_equal ~msg:"live input path" fc01_path path
     | _ -> assert_failure "FC01 live must supply one nonempty source path");
    List.iter
      (fun loc ->
        assert_bool "derived/live loc filename matches the input path"
          (String.equal loc.Cabol_common.Ast.filename fc01_path);
        assert_bool "derived loc path is nonempty"
          (String.trim loc.filename <> ""))
      (located_locs input.program.body);
    let arts = Fc01_live.artifact compiled in
    (match arts.source_map_v3 with
     | None -> assert_failure "FC01 live map missing"
     | Some text ->
         let decoded = decode_map "FC01 derived qualify" text in
         List.iter
           (fun mapping ->
             assert_equal ~msg:"emitted mapping source is the input path"
               fc01_path mapping.Source_map_v3.source;
             assert_bool "emitted mapping source is nonempty"
               (String.trim mapping.source <> ""))
           decoded.named_mappings);
    let fusion = artifacts_of "fusion qualify" (fusion_outcome ()) in
    assert_equal ~msg:"no source path means fusion map stays unavailable"
      None fusion.source_map_v3
  ) else (

    let _plan, compiled = compile_fc01_live () in
    let input = Fc01_live.input compiled in
    (match input.source_files with
     | [ { path; content = Some _ } ] ->
         assert_equal ~msg:"live input path" fc01_path path
     | _ -> assert_failure "FC01 live must supply one nonempty source path");
    List.iter
      (fun loc ->
        assert_bool "derived/live loc filename matches the input path"
          (String.equal loc.Cabol_common.Ast.filename fc01_path);
        assert_bool "derived loc path is nonempty"
          (String.trim loc.filename <> ""))
      (located_locs input.program.body);
    let arts = Fc01_live.artifact compiled in
    (match arts.source_map_v3 with
     | None -> assert_failure "FC01 live map missing"
     | Some text ->
         let decoded = decode_map "FC01 derived qualify" text in
         List.iter
           (fun mapping ->
             assert_equal ~msg:"emitted mapping source is the input path"
               fc01_path mapping.Source_map_v3.source;
             assert_bool "emitted mapping source is nonempty"
               (String.trim mapping.source <> ""))
           decoded.named_mappings);
    let fusion = artifacts_of "fusion qualify" (fusion_outcome ()) in
    assert_equal ~msg:"no source path means fusion map stays unavailable"
      None fusion.source_map_v3
  )


let test_route_inventory _ =
  if !Surface.retirement_enabled then (

    let require_table label input =
      assert_bool (label ^ " retains a real source-map table")
        (match input.Backend_input.source_map_locs with
         | Some _ -> true
         | None -> false)
    in
    (* Array_core is programmatic: raw CPS is unlocated and its map is
       disabled. The legacy public constructor shape stays unchanged. *)
    test_array_core_fusion_program_unlocated ();
    test_programmatic_fusion_map_unavailable ();
    (* Fc05_cps is the one public hand-built CPS constructor. It has no source
       owner, so it remains unlocated. FC01's analogous helper is private and
       FC03 has no public raw-CPS constructor. *)
    let hand_cps =
      match
        Fc05_cps.program ~name:"ox-b05-route-inventory"
          ~output_pairs:[ (1, 5) ] ~signer_pairs:[ (1, 1) ] ~action_tag:1
          ~amount:5 ~deadline:10 ~validity_from:10 ~reject_message:"reject"
      with
      | Ok program -> program
      | Error message -> assert_failure ("Fc05_cps route: " ^ message)
    in
    assert_bool "inventory public Fc05_cps stays unlocated"
      (not (has_located hand_cps.body));
    (* FC01/FC03/FC05 checked residual routes carry real source evidence. *)
    test_fc01_residual_cps_located ();
    test_fc03_residual_map_uses_real_path ();
    test_fc05_residual_cps_located ();
    (* FC01/FC03/FC05 live routes carry real parsed source, located CPS, and
       explicit tables augmented only by missing derived names. *)
    let _fc01_plan, fc01 = compile_fc01_live () in
    require_located "inventory FC01 live" (Fc01_live.cps_program fc01).body;
    require_table "inventory FC01 live" (Fc01_live.input fc01);
    let _fc03_plan, fc03 = compile_fc03_live () in
    require_located "inventory FC03 live" (Fc03_live.cps_program fc03).body;
    require_table "inventory FC03 live" (Fc03_live.input fc03);
    let _fc05_plan, fc05 = compile_fc05_live () in
    require_located "inventory FC05 live" (Fc05_live.cps_program fc05).body;
    require_table "inventory FC05 live" (Fc05_live.input fc05);
    (* FAM-1: Surface's parsed FC01 arm is a retired canonical route: it refuses
       with KARD-SURFACE-RETIRED (naming the canonical array route) before any
       located CPS is produced. *)
    (match
       try
         Ok
           (Surface.compile_auto ~path:fc01_path
              ~fc01_specialization:fc01_spec fc01_source)
       with Invalid_argument message -> Error message
     with
     | Ok _ -> assert_failure "surface FC01 retired route must not compile"
     | Error message ->
         assert_bool
           ("surface FC01 expected KARD-SURFACE-RETIRED, got: " ^ message)
           (contains ~needle:"KARD-SURFACE-RETIRED" message);
         assert_bool
           ("surface FC01 expected canonical-array shape, got: " ^ message)
           (contains ~needle:"canonical array route" message));
    (* Narrowing and Script_argument are public hand-built routes. Their maps
       remain explicitly disabled, both directly and through Surface. *)
    let narrowing =
      match Narrowing.split narrowing_source with
      | Ok (Some split) ->
          artifacts_of "direct narrowing"
            (Narrowing.compile ~path:"karda-narrowing-direct.karda" split)
      | Ok None -> assert_failure "narrowing inventory source was not recognized"
      | Error error -> fail_error "narrowing inventory: " error
    in
    assert_equal ~msg:"inventory direct narrowing map is disabled"
      None narrowing.source_map_v3;
    let script_argument =
      match Script_argument.split script_argument_source with
      | Ok (Some split) ->
          artifacts_of "direct script_argument"
            (Script_argument.compile ~path:"karda-script-direct.karda" split)
      | Ok None ->
          assert_failure "script_argument inventory source was not recognized"
      | Error error -> fail_error "script_argument inventory: " error
    in
    assert_equal ~msg:"inventory direct script_argument map is disabled"
      None script_argument.source_map_v3;
    (* Smoke is also hand-built and map-disabled. *)
    test_disabled_routes_none ()
  ) else (

    let require_table label input =
      assert_bool (label ^ " retains a real source-map table")
        (match input.Backend_input.source_map_locs with
         | Some _ -> true
         | None -> false)
    in
    (* Array_core is programmatic: raw CPS is unlocated and its map is
       disabled. The legacy public constructor shape stays unchanged. *)
    test_array_core_fusion_program_unlocated ();
    test_programmatic_fusion_map_unavailable ();
    (* Fc05_cps is the one public hand-built CPS constructor. It has no source
       owner, so it remains unlocated. FC01's analogous helper is private and
       FC03 has no public raw-CPS constructor. *)
    let hand_cps =
      match
        Fc05_cps.program ~name:"ox-b05-route-inventory"
          ~output_pairs:[ (1, 5) ] ~signer_pairs:[ (1, 1) ] ~action_tag:1
          ~amount:5 ~deadline:10 ~validity_from:10 ~reject_message:"reject"
      with
      | Ok program -> program
      | Error message -> assert_failure ("Fc05_cps route: " ^ message)
    in
    assert_bool "inventory public Fc05_cps stays unlocated"
      (not (has_located hand_cps.body));
    (* FC01/FC03/FC05 checked residual routes carry real source evidence. *)
    test_fc01_residual_cps_located ();
    test_fc03_residual_map_uses_real_path ();
    test_fc05_residual_cps_located ();
    (* FC01/FC03/FC05 live routes carry real parsed source, located CPS, and
       explicit tables augmented only by missing derived names. *)
    let _fc01_plan, fc01 = compile_fc01_live () in
    require_located "inventory FC01 live" (Fc01_live.cps_program fc01).body;
    require_table "inventory FC01 live" (Fc01_live.input fc01);
    let _fc03_plan, fc03 = compile_fc03_live () in
    require_located "inventory FC03 live" (Fc03_live.cps_program fc03).body;
    require_table "inventory FC03 live" (Fc03_live.input fc03);
    let _fc05_plan, fc05 = compile_fc05_live () in
    require_located "inventory FC05 live" (Fc05_live.cps_program fc05).body;
    require_table "inventory FC05 live" (Fc05_live.input fc05);
    (* Surface's parsed FC01 arm uses the same real located route. *)
    let surface =
      artifacts_of "surface FC01"
        (Surface.compile_auto ~path:fc01_path ~fc01_specialization:fc01_spec
           fc01_source)
    in
    (match surface.source_map_v3 with
     | None -> assert_failure "surface FC01 map missing"
     | Some text ->
         assert_no_fusion_filename "surface FC01" text;
         assert_bool "surface FC01 output path"
           (contains ~needle:("\"file\": \"" ^ fc01_path ^ ".uplc\"") text));
    (* Narrowing and Script_argument are public hand-built routes. Their maps
       remain explicitly disabled, both directly and through Surface. *)
    let narrowing =
      match Narrowing.split narrowing_source with
      | Ok (Some split) ->
          artifacts_of "direct narrowing"
            (Narrowing.compile ~path:"karda-narrowing-direct.karda" split)
      | Ok None -> assert_failure "narrowing inventory source was not recognized"
      | Error error -> fail_error "narrowing inventory: " error
    in
    assert_equal ~msg:"inventory direct narrowing map is disabled"
      None narrowing.source_map_v3;
    let script_argument =
      match Script_argument.split script_argument_source with
      | Ok (Some split) ->
          artifacts_of "direct script_argument"
            (Script_argument.compile ~path:"karda-script-direct.karda" split)
      | Ok None ->
          assert_failure "script_argument inventory source was not recognized"
      | Error error -> fail_error "script_argument inventory: " error
    in
    assert_equal ~msg:"inventory direct script_argument map is disabled"
      None script_argument.source_map_v3;
    (* Smoke is also hand-built and map-disabled. *)
    test_disabled_routes_none ()
  )


let suite =
  "ox-karda-cps-spans"
  >::: [ "programmatic fusion map unavailable"
           >:: test_programmatic_fusion_map_unavailable;
         "programmatic fusion rejects karda:fusion"
           >:: test_programmatic_fusion_rejects_karda_fusion;
         "programmatic fusion rejects fixed lines 1-3"
           >:: test_programmatic_fusion_rejects_fixed_lines_1_3;
         "Array_core fusion constructor stays unlocated"
           >:: test_array_core_fusion_program_unlocated;
         "FC01 live CPS carries Array_ir spans"
           >:: test_fc01_live_cps_carries_array_ir_spans;
         "FC03 live CPS carries Array_ir spans"
           >:: test_fc03_live_cps_carries_array_ir_spans;
         "FC05 live CPS carries Array_ir spans"
           >:: test_fc05_live_cps_carries_array_ir_spans;
         "FC01 residual CPS is located from checked source"
           >:: test_fc01_residual_cps_located;
         "FC05 residual CPS is located from checked source"
           >:: test_fc05_residual_cps_located;
         "FC03 residual map uses the real source path"
           >:: test_fc03_residual_map_uses_real_path;
         "O0/O1/O2/O3 repeated-use order and Array_ir coords"
           >:: test_repeated_use_order_o0_o1_o2_o3;
         "removed early use keeps late node origin"
           >:: test_removed_early_use_keeps_late_origin;
         "parsed source shift preserves UPLC and shifts every coordinate"
           >:: test_source_shift_and_output_leaf;
         "empty and mismatched source paths reject node origins"
           >:: test_mismatched_origin_is_not_qualified;
         "located vs stripped UPLC is byte-identical"
           >:: test_byte_identical_uplc_located_vs_stripped;
         "output_file provenance is the input path"
           >:: test_output_file_provenance;
         "smoke, narrowing, and script_argument maps stay None"
           >:: test_disabled_routes_none;
         "explicit tables win and are retained"
           >:: test_explicit_tables_win_and_are_retained;
         "explicit declarations do not replace node origins"
           >:: test_missing_derived_and_explicit_precedence_differential;
         "no new wrapped CPS helper unit"
           >:: test_no_new_wrapped_cps_helper_unit;
         "derived locations qualify only for the exact source path"
           >:: test_derived_qualifies_only_for_exact_source_path;
         "public route inventory"
           >:: test_route_inventory ]

let () = run_test_tt_main suite
