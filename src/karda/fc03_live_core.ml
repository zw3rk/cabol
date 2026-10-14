(** Private FC03 live core — prepared {!lower_checked} lives here.

    The installed {!Fc03_live} facade re-exports only the HEAD-safe public
    surface ([lower_source] / [compile] / …). [compile] uses retained
    [plan.extracted] with no re-extract or [I.lower]. *)

module S = Syntax
module T = Typed
module I = Array_ir
module R = Fc03_residual_core
module F = Cabol_backend.Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment
module Cps_builder = Cabol_backend.Cps_builder

type plan = {
  path : string;
  source : string;
  guard_id : string;
  maximum : Z.t option;
  source_checked : T.checked_program;
  extracted : R.extracted;
  array_plan : I.plan;
}

type compiled = {
  plan : plan;
  cps_program : Cabol_cps.Cps_ast.program;
  input : Cabol_backend.Backend_input.t;
  artifact : Cabol_backend.Backend_artifacts.t;
}

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let make_error code span message = Error { T.code; span; message }

let string_of_error (error : T.error) =
  Printf.sprintf "%s %s: %s" error.code
    (S.string_of_span error.span) error.message

let statement_span (statement : S.statement S.located) = statement.span

let program_span (program : S.program) =
  match program with
  | [] -> point
  | first :: rest ->
      List.fold_left
        (fun (span : S.span) statement ->
          { S.start_pos = span.start_pos;
            end_pos = (statement_span statement).end_pos })
        (statement_span first) rest

let full_loc ~path (span : S.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    (* Karda spans are one-based; [Ast.loc] source-map columns are zero-based. *)
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

let validate_maximum ~span maximum =
  (* Author-declared signer bounds are language. A teaching ceiling of 8
     is not a refuse: only a negative bound, or a value outside the host
     [int] domain used by the residual fragment, is illegal here. *)
  if Z.sign maximum < 0 then
    make_error "KARD-E2420" span
      (Printf.sprintf "signer maximum must be non-negative, got %s"
         (Z.to_string maximum))
  else if not (Z.fits_int maximum) then
    make_error "KARD-E2424" span
      "signer maximum is outside the host integer domain"
  else Ok ()

let validate_authorized ~span values =
  let rec loop seen = function
    | [] -> Ok ()
    | value :: rest ->
        if String.equal value "" then
          make_error "KARD-E2430" span
            "authorized signer keys must not be empty"
        else if List.exists (String.equal value) seen then
          make_error "KARD-E2431" span
            (Printf.sprintf "authorized signer key %S is duplicated" value)
        else loop (value :: seen) rest
  in
  if values = [] then
    make_error "KARD-E2432" span "authorized signer list must not be empty"
  else loop [] values

(** Floor is zero, not one.

    A 0-of-N threshold is the array language's way of saying "no condition":
    it still projects [tx.signatories], counts the hits and compares, so the
    program reads the ScriptContext and decides on-chain. That is what lets
    FC00 be written canonically -- the alternatives all fail, because `&/ ()`
    is not an expression and `[]` is rejected as an empty array literal.

    The residual layer already supported zero (see test_fc03_residual's
    zero-threshold case, which compiles and accepts), and [Typed] already
    documented the bound as "between zero and authorized cardinality". This
    check was the one place still demanding one, so the three layers now
    agree. The vector-leg `SIGNER-COUNT 0` form keeps its own rejection: a leg
    spelled that way is a mistake, whereas the canonical 0-of-N is written out
    in full and means it. *)
let validate_threshold ~span ~cardinality threshold =
  if not (Z.fits_int threshold) then
    make_error "KARD-E2424" span
      "FC03 threshold is outside the host integer domain"
  else if Z.lt threshold Z.zero || Z.gt threshold (Z.of_int cardinality) then
    make_error "KARD-E2212" span
      (Printf.sprintf
         "FC03 threshold must be between zero and authorized cardinality, got %s"
         (Z.to_string threshold))
  else Ok ()

let operations plan =
  match I.operations plan.array_plan with
  | [ authorized; signed; votes; count; enough; terminal ] ->
      Ok (authorized, signed, votes, count, enough, terminal)
  | first :: _ ->
      make_error "KARD-E2213" (I.span first)
        "FC03 live plan must contain exactly six operations"
  | [] -> make_error "KARD-E2213" point "FC03 live plan is empty"

let validate_limits plan =
  match operations plan with
  | Error _ as error -> error
  | Ok (authorized_op, _, _, _, enough_op, _) ->
      (match validate_authorized ~span:(I.span authorized_op)
               (R.authorized plan.extracted) with
       | Error _ as error -> error
       | Ok () ->
           validate_threshold ~span:(I.span enough_op)
             ~cardinality:(List.length (R.authorized plan.extracted))
             (R.threshold plan.extracted))

let lower_checked ~path ~guard_id ?maximum ~source (syntax : S.program)
    (source_checked : T.checked_program) =
  let source_span = program_span syntax in
  match
    (match maximum with
     | None -> Ok ()
     | Some requested -> validate_maximum ~span:source_span requested)
  with
  | Error _ as error -> error
  | Ok () ->
      (match R.lower_checked ~guard_id ?maximum syntax source_checked with
       | Error _ as error -> error
       | Ok extracted ->
           let array_plan = R.plan extracted in
           let plan =
             { path; source; guard_id; maximum; source_checked; extracted;
               array_plan }
           in
           (match validate_limits plan with
            | Error _ as error -> error
            | Ok () -> Ok plan))

let lower_source ~path ~guard_id ?maximum source =
  match S.parse source with
  | Error parse -> make_error "KARD-E2000" parse.span parse.message
  | Ok syntax ->
      let source_span = program_span syntax in
      (match
         (match maximum with
          | None -> Ok ()
          | Some requested -> validate_maximum ~span:source_span requested)
       with
       | Error _ as error -> error
       | Ok () ->
           (match T.fc03_schema ~guard_id ~source:"tx.signatories length"
                    ?maximum () with
            | Error schema -> make_error schema.code source_span schema.message
            | Ok schema ->
                (match T.check_program ~schema syntax with
                 | Error error -> make_error error.code error.span error.message
                 | Ok source_checked ->
                     lower_checked ~path ~guard_id ?maximum ~source syntax
                       source_checked)))

let array_plan plan = plan.array_plan
let checked_program plan = plan.source_checked
let authorized plan = R.authorized plan.extracted
let threshold plan = R.threshold plan.extracted
let require_message plan = R.require_message plan.extracted
let source plan = plan.source
let path plan = plan.path
let guard_id plan = plan.guard_id
let maximum plan = plan.maximum
let plan compiled = compiled.plan
let cps_program compiled = compiled.cps_program
let input compiled = compiled.input
let artifact compiled = compiled.artifact

let fused_span left right =
  let left_span = I.span left and right_span = I.span right in
  let start_pos =
    if left_span.start_pos.line < right_span.start_pos.line
       || (left_span.start_pos.line = right_span.start_pos.line
           && left_span.start_pos.column <= right_span.start_pos.column)
    then left_span.start_pos else right_span.start_pos
  in
  let end_pos =
    if left_span.end_pos.line > right_span.end_pos.line
       || (left_span.end_pos.line = right_span.end_pos.line
           && left_span.end_pos.column >= right_span.end_pos.column)
    then left_span.end_pos else right_span.end_pos
  in
  { S.start_pos; end_pos }

let site ~path name span : F.site =
  { F.stable_name = name; loc = full_loc ~path span }

let fragment_error plan error =
  make_error "KARD-E2426" (R.source_span plan.extracted)
    (Printf.sprintf "live FC03 residual fragment: %s: %s"
       (F.error_code error) (F.error_message error))

let build_fragment plan extracted =
  match operations plan with
  | Error _ as error -> error
  | Ok (_, signed_op, votes_op, count_op, enough_op, terminal_op) ->
      let votes_count_span = fused_span votes_op count_op in
      let path = plan.path in
      (match F.scope "karda-fc03-live" with
       | Error error -> fragment_error plan error
       | Ok scope ->
           (match F.unit_success ~scope
                    ~site:(site ~path "require" (I.span terminal_op)) with
            | Error error -> fragment_error plan error
            | Ok success ->
                (match
                   (match plan.maximum with
                    | None -> E.bounded_authorized_signer_count_at_least ~bounds:E.bounds
                    | Some n when Z.equal n (Z.of_int E.bounds.max_signatories) ->
                        E.bounded_authorized_signer_count_at_least ~bounds:E.bounds
                    | Some n -> F.bounded_authorized_signer_count_at_least
                        ~max_signatories:(Z.to_int n))
                     ~scope ~context_var:"ctx"
                     ~authorized:(List.map Bytes.of_string (R.authorized extracted))
                     ~threshold:(Z.to_int (R.threshold extracted))
                     ~loop_site:(site ~path "signed-live-fused" (I.span signed_op))
                     ~membership_site:(site ~path "signed" (I.span signed_op))
                     ~sum_site:(site ~path "votes-count-fused" votes_count_span)
                     ~threshold_site:(site ~path "enough" (I.span enough_op))
                     ~overflow_site:(site ~path "signed-overflow" (I.span signed_op))
                     ~reject:(R.require_message extracted)
                     ~overflow_reject:"tx.signatories length exceeds the checked bound"
                     ~success
                 with
                | Error error -> fragment_error plan error
                | Ok fragment -> Ok fragment)))

let compile_with ?requested_optimization ?(output_file : string option) plan =
  let output_file =
    Option.value output_file ~default:(plan.path ^ ".uplc")
  in
  (* Use the retained extraction from {!lower_checked}; never re-extract or
     re-lower. Public adversarial rebuild remains {!Fc03_residual.extract}. *)
  let extracted = plan.extracted in
  match validate_limits plan with
  | Error _ as error -> error
  | Ok () -> (
      match build_fragment plan extracted with
      | Error _ as error -> error
      | Ok fragment ->
          let cps_program =
            Cps_builder.program ~name:"karda-fc03-live"
              ~params:[ "ctx" ] ~body:(F.term fragment) ()
          in
          (match
             F.to_source_map_locs ~output_file fragment
           with
           | Error error -> fragment_error plan error
           | Ok source_map_locs ->
               let input =
                 { Cabol_backend.Backend_input.program = cps_program;
                   source_files =
                     [ { path = plan.path; content = Some plan.source } ];
                   field_strategy = Cabol_backend.Backend_input.No_fields;
                   language_id = "karda";
                   language_version = "0.0.0";
                   purpose = Some Cabol_kernel.Script_context.Spending;
                   source_map_locs = Some { source_map_locs with use_locs = []; use_site_names = [] } }
               in
               let config = Cabol_backend.Backend_config.default () in
               let config =
                 { config with
                   language_id = "karda";
                   language_version = "0.0.0";
                   compiler_version = "karda-fc03-live";
                   deterministic_seed = "karda-fc03-live";
                   residual_mode =
                     Some Cabol_backend.Backend_artifacts.Residual;
                   emit_source_map = true }
               in
               let outcome =
                 Cabol_backend.Compile.compile_from_cps ?requested_optimization config input
               in
               (match outcome.artifacts with
                | None ->
                    let message =
                      String.concat "; "
                        (List.map Cabol_backend.Diagnostic.to_string
                           outcome.diagnostics)
                    in
                    make_error "KARD-E2427"
                      (R.source_span extracted)
                      (if message = "" then
                         "live FC03 backend produced no artifact"
                       else message)
                | Some artifact ->
                    (match artifact.residual_mode with
                     | Some Cabol_backend.Backend_artifacts.Residual ->
                         Ok { plan; cps_program; input; artifact }
                     | Some mode ->
                         make_error "KARD-E2428"
                           (R.source_span extracted)
                           (Printf.sprintf
                              "live FC03 backend produced unexpected residual mode %s"
                              (Cabol_backend.Backend_artifacts.string_of_residual_mode
                                 mode))
                     | None ->
                         make_error "KARD-E2428"
                           (R.source_span extracted)
                           "live FC03 backend produced no residual mode"))))

let compile ?output_file __p1 =
  compile_with ?output_file __p1

let evaluate compiled data =
  Cabol_backend.Eval_reference.evaluate_validator_with_data
    compiled.artifact data
