module S = Syntax
module T = Typed
module I = Array_ir
module AC = Array_core
module R = Reference

type output = {
  address : Cabol_kernel.Credential.address;
  value : Cabol_kernel.Value.t;
}

type fixture = output list

type checked_plan = {
  checked : T.checked_program;
  plan : I.plan;
  source_span : S.span;
  maximum : Z.t;
  source : string;
}

type error = {
  code : string;
  span : S.span;
  message : string;
}

type artifact = {
  checked : checked_plan;
  pairs : (int * int) list;
  cps_program : Cabol_cps.Cps_ast.program;
  input : Cabol_backend.Backend_input.t;
  outcome : Cabol_backend.Compile.compile_outcome;
}

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let make_error code span message = { code; span; message }
let error code span message = Error (make_error code span message)

let string_of_error error =
  Printf.sprintf "%s at %s: %s" error.code
    (S.string_of_span error.span) error.message

let source_span (checked : checked_plan) =
  checked.source_span

let max_bulk_residual_n = AC.max_bulk_residual_n

let checked_program (checked : checked_plan) = checked.checked
let array_plan (checked : checked_plan) = checked.plan

let first_span = function
  | [] -> point
  | first :: rest ->
      let statement_span = function
        | S.{ span; node = S.Purpose _ } -> span
        | S.{ span; node = S.Binding _ } -> span
        | S.{ span; node = S.Require _ } -> span
        | S.{ span; node = S.Require_always_accept _ } -> span
        | S.{ span; node = S.Params _ } -> span
      in
      let first_span = statement_span first in
      List.fold_left
        (fun _ statement ->
          { S.start_pos = first_span.start_pos;
            end_pos = (statement_span statement).end_pos })
        first_span rest

let lower_source ~guard_id ~source_guard ~maximum source =
  match S.parse source with
  | Error parse -> error "KARD-E2000" parse.span parse.message
  | Ok program ->
      let span = first_span program in
      (match T.output_mask_schema ~guard_id ~source:source_guard ~maximum () with
       | Error schema ->
           error schema.code span schema.message
       | Ok schema ->
           (match T.check_program ~schema program with
            | Error checked_error ->
                error checked_error.code checked_error.span checked_error.message
            | Ok checked ->
                (match I.lower_output_mask checked with
                 | Error lower_error ->
                     error lower_error.code lower_error.span lower_error.message
                 | Ok plan ->
                     Ok { checked; plan; source_span = span; maximum; source })))

let validate_host_integer checked code message value =
  if Z.fits_int value then Ok (Z.to_int value)
  else error code checked.source_span message

let validate_threshold checked threshold =
  if Z.sign threshold < 0 then
    error "KARD-E2315" checked.source_span
      "lovelace threshold must be non-negative"
  else
    validate_host_integer checked "KARD-E2314"
      "lovelace threshold is outside the residual integer domain" threshold

let validate_bound checked =
  if Z.sign checked.maximum < 0 then
    error "KARD-E2300" checked.source_span
      "output mask maximum must be non-negative"
  else
    validate_host_integer checked "KARD-E2314"
      "output mask maximum is outside the residual integer domain"
      checked.maximum

let payment_matches target address =
  match address.Cabol_kernel.Credential.payment with
  | Cabol_kernel.Credential.PubKey hash ->
      Cabol_kernel.Types.Pub_key_hash.equal hash target
  | Cabol_kernel.Credential.Script _ -> false

let prepare_pairs checked ~target fixture =
  match validate_bound checked with
  | Error _ as error -> error
  | Ok maximum ->
      let count = List.length fixture in
      if count > maximum then
        error "KARD-E2313" checked.source_span
          "fixture output count exceeds the checked output bound"
      else if count > AC.max_bulk_residual_n then
        error "KARD-E2314" checked.source_span
          "fixture output count exceeds the residual list-walk bound"
      else
        let rec loop acc = function
          | [] -> Ok (List.rev acc)
          | row :: rest ->
              let amount =
                Cabol_kernel.Types.Lovelace.to_z
                  (Cabol_kernel.Value.lovelace row.value)
              in
              if Z.sign amount < 0 then
                error "KARD-E2315" checked.source_span
                  "fixture lovelace amounts must be non-negative"
              else
                (match validate_host_integer checked "KARD-E2314"
                         "fixture lovelace amount is outside the residual integer domain"
                         amount with
                 | Error _ as error -> error
                 | Ok amount ->
                     let tag = if payment_matches target row.address then 1 else 0 in
                     loop ((tag, amount) :: acc) rest)
        in
        loop [] fixture

let reference_environment checked ~target fixture =
  let addresses = List.map (fun row -> R.Address row.address) fixture in
  let values = List.map (fun row -> R.Value row.value) fixture in
  let checked_statements : T.checked_program =
    (checked : checked_plan).checked
  in
  let bound =
    match checked_statements with
    | T.Checked_binding binding :: _ ->
        (match binding.value.typ with
         | T.Option_array (_, shape) -> shape.bound
         | _ -> T.Static checked.maximum)
    | _ -> T.Static checked.maximum
  in
  match R.bounded_array ~element:T.Address ~axis:T.Output ~bound addresses,
        R.bounded_array ~element:T.Value ~axis:T.Output ~bound values with
  | Error runtime_error, _ | _, Error runtime_error ->
      error runtime_error.code runtime_error.span runtime_error.message
  | Ok addresses, Ok values ->
      let beneficiary = R.scalar_payment_key_hash target in
      (match R.of_bindings
               [ ([ "tx"; "outputs"; "address" ], addresses);
                 ([ "tx"; "outputs"; "value" ], values);
                 ([ "datum"; "beneficiary" ], beneficiary) ] with
       | Error runtime_error ->
           error runtime_error.code runtime_error.span runtime_error.message
       | Ok environment -> Ok environment)

let eval_plan checked ~target fixture =
  match prepare_pairs checked ~target fixture with
  | Error error -> Error error
  | Ok _ ->
      (match reference_environment checked ~target fixture with
       | Error error -> Error error
       | Ok environment ->
           (match I.evaluate environment checked.plan with
            | Ok result -> Ok result
            | Error reference_error ->
                error reference_error.code reference_error.span
                  reference_error.message))

let eval_reference checked ~target ~threshold fixture =
  match validate_threshold checked threshold with
  | Error error -> Error error
  | Ok threshold ->
      (match eval_plan checked ~target fixture with
       | Error error -> Error error
       | Ok result ->
           (match List.find_opt
                    (fun binding -> binding.R.name = "paid")
                    result.R.bindings with
            | Some { R.value = R.Scalar (R.Value value); _ } ->
                Ok (Z.geq
                      (Cabol_kernel.Types.Lovelace.to_z
                         (Cabol_kernel.Value.lovelace value))
                      (Z.of_int threshold))
            | _ ->
                error "KARD-E2316" checked.source_span
                  "reference output-mask evaluation did not produce a Value sum"))

let full_source_loc ~path span =
  { Cabol_common.Ast.filename = path;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    col_start = span.S.start_pos.column - 1;
    col_end = span.S.end_pos.column - 1 }

let residual_config config =
  let base =
    match config with
    | Some config -> config
    | None -> Cabol_backend.Backend_config.default ()
  in
  { base with
    language_id = "karda";
    language_version = "0.0.0";
    compiler_version = "karda-output-mask-residual";
    deterministic_seed = "karda-output-mask-residual";
    residual_mode = Some Cabol_backend.Backend_artifacts.Fixture_residual;
    emit_source_map = true }

let compile_with ?requested_optimization ?config ~path ~checked ~target ~threshold fixture ~reject_message =
  match validate_threshold checked threshold,
        prepare_pairs checked ~target fixture with
  | Error error, _ | _, Error error -> Error error
  | Ok threshold, Ok pairs ->
      let operation_span index =
        Array_live_impl.Residual_cps.span_of_loc
          (full_source_loc ~path (I.span (List.nth (I.operations checked.plan) index)))
      in
      let program =
        Array_live_impl.Residual_cps.tagged_sum_list_walk_residual_program
          ~max_bulk_residual_n:AC.max_bulk_residual_n
          ~sp:(operation_span 2)
          ~projection_sp:(operation_span 0)
          ~filter_sp:(operation_span 1)
          ~sum_sp:(operation_span 3)
          ~threshold_sp:(Array_live_impl.Residual_cps.span_of_loc
            (full_source_loc ~path (I.span (I.root checked.plan))))
          ~name:"karda-output-mask-residual" ~pairs ~want_tag:1
          ~threshold ~reject_message
      in
      let input =
        { Cabol_backend.Backend_input.program;
          source_files = [ { path; content = Some checked.source } ];
          field_strategy = Cabol_backend.Backend_input.No_fields;
          language_id = "karda";
          language_version = "0.0.0";
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs =
            Some
              { loc_map =
                  [ ("_program", full_source_loc ~path checked.source_span) ];
                use_locs = [];
                use_site_names = [];
                output_file = path ^ ".uplc" } }
      in
      let outcome =
        Cabol_backend.Compile.compile_from_cps ?requested_optimization
          (residual_config config) input
      in
      Ok { checked; pairs; cps_program = program; input; outcome }

let compile ?config ~path ~checked ~target ~threshold __p1 ~reject_message =
  compile_with ?config ~path ~checked ~target ~threshold __p1 ~reject_message

let eval_residual artifact =
  match artifact.outcome.Cabol_backend.Compile.artifacts with
  | Some artifacts ->
      Ok (Cabol_backend.Eval_reference.evaluate_validator artifacts)
  | None ->
      error "KARD-E2317" artifact.checked.source_span
        "fixture residual compilation did not produce evaluator artifacts"
