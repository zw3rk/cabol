(** Private FC01 live core — not publicly exposed.

    Dune [@install] may place implementation [.cmx] at the package root with
    the CMI under [.private]; this module is not part of the public API.
    Public {!Fc01_live} re-exports the sealed surface; {!Surface} uses
    {!lower_checked} for one-pass compilation. *)

(** Canonical FC01 live teaching-ScriptContext residual.

    This is an Array-IR-to-backend lowering/fusion.  The ordinary Karda source
    is parsed and checked first; retained-plan inspection then guards the
    complete nine-operation graph before the residual fragment is constructed.
    The fragment deliberately supports only the teaching ScriptContext shape
    documented by [Residual_sc_fragment].

    Datum ABI: the source reads [datum.beneficiary], [datum.amount] and
    [datum.deadline], so the locked output's datum is the three-field
    teaching product [Constr 0 [B beneficiary; I amount; I deadline]]
    (field indices 0, 1, 2).  The residual reads beneficiary, amount, and
    deadline from that datum exactly as the source does -- none of them is
    baked from the CLI specialization.  The optional specialization remains
    for probe/compatibility only: changing it must not change the emitted
    UPLC.  Compile still probes the artifact against a context whose datum
    carries the stated specialization, so a self-inconsistent probe still
    refuses. *)

module S = Syntax
module T = Typed
module I = Array_ir
module F = Cabol_backend.Residual_sc_fragment
module Cps_builder = Cabol_backend.Cps_builder

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  minimum : Z.t;
  deadline : Z.t;
}

type extracted = {
  credentials : I.operation;
  matches : I.operation;
  selected : I.operation;
  paid : I.operation;
  paid_lovelace : I.operation;
  paid_enough : I.operation;
  unlocked : I.operation;
  claim_ok : I.operation;
  terminal : I.operation;
  maximum : Z.t option;
  guard_id : string;
}

type plan = {
  path : string;
  source : string;
  guard_id : string;
  maximum : Z.t option;
  specialization : specialization;
  source_checked : T.checked_program;
  checked : T.checked_program;
  array_plan : I.plan;
  source_span : S.span;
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

let program_span (program : S.program) =
  match program with
  | [] -> point
  | first :: rest ->
      let statement_span (statement : S.statement S.located) = statement.span in
      List.fold_left
        (fun (span : S.span) statement ->
          { S.start_pos = span.start_pos;
            end_pos = (statement_span statement).end_pos })
        (statement_span first) rest

let validate_nonnegative_int ~span ~code ~label value =
  if Z.sign value < 0 then
    make_error code span
      (Printf.sprintf "%s must be non-negative, got %s" label
         (Z.to_string value))
  else if not (Z.fits_int value) then
    make_error "KARD-E2424" span
      (Printf.sprintf "%s is outside the host integer domain" label)
  else Ok (Z.to_int value)

let validate_int ~span ~label value =
  if Z.fits_int value then Ok (Z.to_int value)
  else
    make_error "KARD-E2424" span
      (Printf.sprintf "%s is outside the host integer domain" label)

let validate_maximum ~span maximum =
  (* Author-declared bounds are language. The teaching ceiling of 8 is not
     a refuse: only a negative bound, or a value outside the host [int]
     domain used by the residual fragment, is illegal here. *)
  if Z.sign maximum < 0 then
    make_error "KARD-E2420" span
      (Printf.sprintf "output maximum must be non-negative, got %s"
         (Z.to_string maximum))
  else if not (Z.fits_int maximum) then
    make_error "KARD-E2424" span
      "output maximum is outside the host integer domain"
  else Ok (Z.to_int maximum)

let output_bound operation =
  match I.typ operation with
  | T.Option_array (_, { T.axis = T.Output; bound })
  | T.Shaped_array (_, { T.axis = T.Output; bound }) -> Some bound
  | T.Array (_, T.Output) -> Some T.Unbounded
  | _ -> None

let let_name operation =
  match I.node operation with
  | I.Let (name, _) -> Some name
  | _ -> None

let is_named name operation = let_name operation = Some name

let extract_plan ~guard_id ~maximum (array_plan : I.plan) =
  let fail span message = make_error "KARD-E2425" span message in
  match I.operations array_plan with
  | [ credentials; matches; selected; paid; paid_lovelace; paid_enough;
      unlocked; claim_ok; terminal ] ->
      if not (is_named "credentials" credentials)
         || not (is_named "matches" matches)
         || not (is_named "selected" selected)
         || not (is_named "paid" paid)
         || not (is_named "paid_lovelace" paid_lovelace)
         || not (is_named "paid_enough" paid_enough)
         || not (is_named "unlocked" unlocked)
         || not (is_named "claim_ok" claim_ok)
      then fail (I.span credentials) "FC01 live operation order is not canonical"
      else
        (match I.node terminal with
         | I.Require _ ->
             (match output_bound credentials, output_bound selected, maximum with
              | Some (T.Dynamic c), Some (T.Dynamic s), Some requested
                when c.guard_id = guard_id && s.guard_id = guard_id
                     && c.source = "tx.outputs length"
                     && s.source = "tx.outputs length"
                     && Z.equal c.maximum requested
                     && Z.equal s.maximum requested ->
                  Ok { credentials; matches; selected; paid; paid_lovelace;
                       paid_enough; unlocked; claim_ok; terminal;
                       maximum = Some requested; guard_id }
              | Some T.Unbounded, Some T.Unbounded, None ->
                  Ok { credentials; matches; selected; paid; paid_lovelace;
                       paid_enough; unlocked; claim_ok; terminal;
                       maximum = None; guard_id }
              | _ ->
                  fail (I.span credentials)
                    "FC01 live output operations do not share the requested output bound")
         | _ -> fail (I.span terminal) "FC01 live plan has no terminal require")
  | first :: _ ->
      fail (I.span first) "FC01 live plan must contain exactly nine operations"
  | [] -> fail point "FC01 live plan is empty"

(** Inspect a retained lowered plan without calling {!Fc01.lower} again. *)
let validate_retained ~guard_id ~maximum checked array_plan =
  match Fc01.validate_checked_plan checked with
  | Error error -> Error error
  | Ok () -> extract_plan ~guard_id ~maximum array_plan

let lower_checked ~path ~guard_id ?maximum ~specialization ~source:source
    (syntax : S.program) (checked : T.checked_program) =
  let source_span = program_span syntax in
  (match
     (match maximum with
      | None -> Ok ()
      | Some requested ->
          Result.map (fun _ -> ())
            (validate_maximum ~span:source_span requested))
   with
   | Error _ as error -> error
   | Ok () ->
       (match validate_nonnegative_int ~span:source_span
                ~code:"KARD-E2421" ~label:"specialization minimum"
                specialization.minimum with
        | Error _ as error -> error
        | Ok _ ->
            (match validate_int ~span:source_span ~label:"specialization deadline"
                     specialization.deadline with
             | Error _ as error -> error
             | Ok _ ->
                 let source_checked = checked in
                 let checked =
                   match
                     Semantic_specialization.normalize_checked
                       Semantic_specialization.Fc01 checked
                   with
                   | Some normalized -> normalized
                   | None -> checked
                 in
                 (match Fc01.lower checked with
                  | Error error -> Error error
                  | Ok array_plan ->
                      (match validate_retained ~guard_id ~maximum checked
                               array_plan with
                       | Error error -> Error error
                       | Ok _ ->
                           Ok { path; source; guard_id; maximum;
                                specialization; source_checked; checked;
                                array_plan; source_span })))))

let lower_source ~path ~guard_id ?maximum ~specialization source =
  match S.parse source with
  | Error parse -> make_error "KARD-E2000" parse.span parse.message
  | Ok syntax ->
      let source_span = program_span syntax in
      (* Direct-API precedence matches HEAD: maximum, then specialization
         minimum/deadline, then schema/check. Invalid specialization must win
         over a later check error on a parse-valid but check-invalid source. *)
      (match
         (match maximum with
          | None -> Ok ()
          | Some requested ->
              Result.map (fun _ -> ())
                (validate_maximum ~span:source_span requested))
       with
       | Error _ as error -> error
       | Ok () ->
           (match validate_nonnegative_int ~span:source_span
                    ~code:"KARD-E2421" ~label:"specialization minimum"
                    specialization.minimum with
            | Error _ as error -> error
            | Ok _ ->
                (match validate_int ~span:source_span
                         ~label:"specialization deadline"
                         specialization.deadline with
                 | Error _ as error -> error
                 | Ok _ ->
                     (match T.fc01_scalar_schema ~guard_id
                              ~source:"tx.outputs length" ?maximum () with
                      | Error schema ->
                          make_error schema.code source_span schema.message
                      | Ok schema ->
                          (match T.check_program ~schema syntax with
                           | Error error ->
                               make_error error.code error.span error.message
                           | Ok checked ->
                               lower_checked ~path ~guard_id ?maximum
                                 ~specialization ~source syntax checked)))))

let array_plan plan = plan.array_plan
let checked_program plan = plan.source_checked
let specialization plan = plan.specialization
let source plan = plan.source
let path plan = plan.path
let guard_id plan = plan.guard_id
let maximum plan = plan.maximum
let plan compiled = compiled.plan
let cps_program compiled = compiled.cps_program
let input compiled = compiled.input
let artifact compiled = compiled.artifact

let full_loc ~path (span : S.span) =
  { Cabol_common.Ast.filename = path;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = span.start_pos.column - 1;
    col_end = span.end_pos.column - 1 }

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

let fused_spans first rest =
  List.fold_left
    (fun span operation ->
      let operation_span = I.span operation in
      let start_pos =
        if span.S.start_pos.line < operation_span.start_pos.line
           || (span.start_pos.line = operation_span.start_pos.line
               && span.start_pos.column <= operation_span.start_pos.column)
        then span.start_pos else operation_span.start_pos
      in
      let end_pos =
        if span.end_pos.line > operation_span.end_pos.line
           || (span.end_pos.line = operation_span.end_pos.line
               && span.end_pos.column >= operation_span.end_pos.column)
        then span.end_pos else operation_span.end_pos
      in
      { S.start_pos; end_pos })
    (I.span first) rest

let site ~path name span : F.site =
  { F.stable_name = name; loc = full_loc ~path span }

let fragment_error plan error =
  make_error "KARD-E2426" plan.source_span
    (Printf.sprintf "live FC01 residual fragment: %s: %s"
       (F.error_code error) (F.error_message error))

let build_fragment plan extracted =
  let path = plan.path in
  let projection_span =
    fused_spans extracted.credentials
      [ extracted.matches; extracted.selected; extracted.paid;
        extracted.paid_lovelace ]
  in
  let sum_span = fused_span extracted.paid extracted.paid_lovelace in
  let done_site = site ~path "require" (I.span extracted.terminal) in
  let projection_site = site ~path "projection-fused" projection_span in
  let context_decode_site =
    site ~path "context-decode" projection_span
  in
  (* One owned Spending-datum envelope, then field projections where the
     source reads each teaching-datum field. *)
  let datum_scope_site =
    site ~path "datum"
      (fused_spans extracted.matches
         [ extracted.paid_enough; extracted.unlocked ])
  in
  let datum_beneficiary_site =
    site ~path "matches-datum" (I.span extracted.matches)
  in
  let datum_amount_site =
    site ~path "paid_enough-datum" (I.span extracted.paid_enough)
  in
  let datum_deadline_site =
    site ~path "unlocked-datum" (I.span extracted.unlocked)
  in
  let unlocked_site = site ~path "unlocked" (I.span extracted.unlocked) in
  match F.scope "karda-fc01-live" with
  | Error error -> fragment_error plan error
  | Ok scope ->
      let done_result = F.unit_success ~scope ~site:done_site in
      match done_result with
      | Error error -> fragment_error plan error
      | Ok done_fragment ->
          (* One decoded ScriptContext prefix; one exact datum envelope;
             fields project from that envelope; paid/validity reuse the
             owned context. Specialization values never enter the residual. *)
          let fragment_result =
            F.with_decoded_context ~d2_checks:false ~purpose:F.Guard_spending ~scope
              ~context_var:"ctx" ~decoder_use_site:context_decode_site
              ~stable_projection_site:(Some context_decode_site)
              ~reject:"vesting claim failed"
              ~body:(fun context ->
                F.with_spending_datum_in_context ~context ~constr_tag:0
                  ~constr_arity:3 ~site:datum_scope_site
                  ~reject:"vesting claim failed"
                  ~body:(fun datum ->
                    F.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:0
                      ~element:F.Datum_bytes ~site:datum_beneficiary_site
                      ~reject:"vesting claim failed"
                      ~body:(fun beneficiary_var ->
                        F.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:1
                          ~element:F.Datum_int ~site:datum_amount_site
                          ~reject:"vesting claim failed"
                          ~body:(fun minimum_var ->
                            F.with_datum_field_in_decoded ~d2_checks:false ~datum ~index:2
                              ~element:F.Datum_int ~site:datum_deadline_site
                              ~reject:"vesting claim failed"
                              ~body:(fun deadline_var ->
                                match
                                  F.validity_starts_at_or_after_bound_in_context
                                    ~context ~deadline_var
                                    ~site:unlocked_site
                                    ~reject:"vesting claim failed"
                                    ~success:done_fragment
                                with
                                | Error error -> Error error
                                | Ok validity_fragment ->
                                    F.bounded_value_paid_to_at_least_bound_in_context
                                      ~context ~beneficiary_var ~minimum_var
                                      ?max_outputs:
                                        (Option.map
                                           (fun n -> Z.of_int (Z.to_int n))
                                           plan.maximum)
                                      ~loop_site:
                                        (site ~path "selected"
                                           (I.span extracted.selected))
                                      ~projection_site
                                      ~filter_site:
                                        (site ~path "matches"
                                           (I.span extracted.matches))
                                      ~sum_site:
                                        (site ~path "paid-paid_lovelace"
                                           sum_span)
                                      ~threshold_site:
                                        (site ~path "paid_enough"
                                           (I.span extracted.paid_enough))
                                      ~overflow_site:
                                        (site ~path "outputs-overflow"
                                           projection_span)
                                      ~reject:"vesting claim failed"
                                      ~overflow_reject:
                                        "tx.outputs length exceeds the checked bound"
                                      ~success:validity_fragment)))))
          in
          (match fragment_result with
           | Error error -> fragment_error plan error
           | Ok fragment -> Ok fragment)

(* A teaching Spending context whose locked output carries exactly the
   specialization as its datum, one output pays the beneficiary exactly the
   minimum, and the validity lower bound is the stated deadline: the probe
   the compiled artifact is cross-validated against. If the artifact rejects
   its own stated specialization, the compile refuses -- the CLI values and
   the program disagree, and shipping that artifact would be dishonest. *)
let probe_context (plan : plan) : Cabol_uplc.Uplc_ast.data =
  let open Cabol_uplc.Uplc_ast in
  let open Cabol_kernel.Sc_fixture in
  let empty = DataList [] in
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string plan.specialization.beneficiary
  in
  let minimum = Z.to_int plan.specialization.minimum in
  let deadline = Z.to_int plan.specialization.deadline in
  let datum =
    Constr (Z.zero,
            [ B (Bytes.of_string beneficiary); I (Z.of_int minimum);
              I (Z.of_int deadline) ])
  in
  let outputs =
    DataList
      [ data_teaching_txout ~address:beneficiary ~lovelace:minimum () ]
  in
  let txinfo =
    Constr
      (Z.zero,
       [ empty; empty; outputs; I Z.zero; empty; empty; empty;
         data_teaching_valid_range ~lower:deadline ();
         DataList []; empty; empty; empty; empty; empty; empty; empty ])
  in
  let script_info =
    (* Spending with a Just datum, matching the owned Spending-datum scope. *)
    Constr
      (Z.one,
       [ Constr (Z.zero, [ B (Bytes.of_string "karda-fc01-live-probe");
                           I Z.zero ]);
         Constr (Z.zero, [ datum ]) ])
  in
  Constr (Z.zero, [ txinfo; I Z.zero; script_info ])

(* Refuse an artifact that does not accept the probe context built from its
   stated specialization (written into the probe datum). Specialization does
   not enter the residual; this only checks the probe is self-consistent with
   datum-bound policy, or nothing is shipped. *)
let cross_validate_specialization plan artifact =
  let outcome =
    Cabol_backend.Eval_reference.evaluate_validator_with_data artifact
      (probe_context plan)
  in
  if Cabol_backend.Eval_reference.is_unit_success outcome then Ok ()
  else
    make_error "KARD-E2429" plan.source_span
      (Printf.sprintf
         "the compile-time specialization (beneficiary, minimum, deadline) \
          does not satisfy the compiled FC01 program: the probe context that \
          pays the stated beneficiary the stated minimum at the stated \
          deadline evaluates to %s, so the artifact would reject every \
          context it was configured for"
         (Cabol_backend.Eval_reference.string_of_outcome outcome))

let compile_with ?requested_optimization ?(output_file : string option) plan =
  let output_file =
    Option.value output_file ~default:(plan.path ^ ".uplc")
  in
  match validate_retained ~guard_id:plan.guard_id ~maximum:plan.maximum
          plan.checked plan.array_plan with
  | Error error -> Error error
  | Ok extracted ->
      (match build_fragment plan extracted with
       | Error error -> Error error
       | Ok fragment ->
           let cps_program =
             Cps_builder.program ~name:"karda-fc01-live"
               ~params:[ "ctx" ] ~body:(F.term fragment) ()
           in
           let source_map_result =
             F.to_source_map_locs ~output_file fragment
           in
           (match source_map_result with
            | Error error -> fragment_error plan error
            | Ok source_map_locs ->
                let cps_program = Array_live_impl.label_source_loop
                  ~stable:"matches" ~locs:source_map_locs cps_program in
                let input =
                  { Cabol_backend.Backend_input.program = cps_program;
                    source_files = [ { path = plan.path; content = Some plan.source } ];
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
                    compiler_version = "karda-fc01-live";
                    deterministic_seed = "karda-fc01-live";
                    residual_mode = Some Cabol_backend.Backend_artifacts.Residual;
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
                     make_error "KARD-E2427" plan.source_span
                       (if message = "" then
                          "live FC01 backend produced no artifact"
                        else message)
                 | Some artifact ->
                     (match cross_validate_specialization plan artifact with
                      | Error error -> Error error
                      | Ok () ->
                          (match artifact.residual_mode with
                           | Some Cabol_backend.Backend_artifacts.Residual ->
                               Ok { plan; cps_program; input; artifact }
                           | Some mode ->
                               make_error "KARD-E2428" plan.source_span
                                 (Printf.sprintf
                                    "live FC01 backend produced unexpected residual mode %s"
                                    (Cabol_backend.Backend_artifacts.string_of_residual_mode
                                       mode))
                           | None ->
                               make_error "KARD-E2428" plan.source_span
                                 "live FC01 backend produced no residual mode")))))

let compile ?output_file __p1 =
  compile_with ?output_file __p1

let evaluate compiled data =
  Cabol_backend.Eval_reference.evaluate_validator_with_data
    compiled.artifact data
