(** FC01's bounded fixture residual bridge.

    Host preparation retains every output address and full [Value.t], plus the
    raw finite nominal scalars.  It only encodes each row as a credential tag
    and its lovelace amount.  The emitted residual performs the tag selection,
    selected sum, both inclusive lower-bound comparisons, short-circuit
    conjunction, and terminal decision.  Non-ADA assets remain in the input
    value but are intentionally outside this fixture residual's encoded row
    scalar. *)

module S = Syntax
module T = Typed
module I = Array_ir
module R = Reference

type output = {
  address : Cabol_kernel.Credential.address;
  value : Cabol_kernel.Value.t;
}

type fixture = {
  outputs : output list;
  datum_amount : Z.t;
  datum_deadline : Z.t;
  validity_from : Z.t;
}

type checked_plan = {
  checked : T.checked_program;
  plan : I.plan;
  source_span : S.span;
  maximum : Z.t;
  source : string;
}

type error = T.error

type artifact = {
  checked : checked_plan;
  target : Cabol_kernel.Types.Pub_key_hash.t;
  fixture : fixture;
  pairs : (int * int) list;
  cps_program : Cabol_cps.Cps_ast.program;
  input : Cabol_backend.Backend_input.t;
  outcome : Cabol_backend.Compile.compile_outcome;
}

let point =
  { S.start_pos = { line = 1; column = 1 };
    end_pos = { line = 1; column = 1 } }

let make_error code span message = { T.code = code; span; message }
let error code span message = Error (make_error code span message)
let string_of_error (error : error) =
  Printf.sprintf "%s %s: %s" error.code
    (S.string_of_span error.span) error.message

let checked_program (value : checked_plan) = value.checked
let array_plan (value : checked_plan) = value.plan
let source_span (value : checked_plan) = value.source_span
let checked (value : artifact) = value.checked
let target (value : artifact) = value.target
let pairs (value : artifact) = value.pairs
let fixture (value : artifact) = value.fixture
let cps_program (value : artifact) = value.cps_program
let input (value : artifact) = value.input
let outcome (value : artifact) = value.outcome

let first_span = function
  | [] -> point
  | first :: rest ->
      let statement_span statement =
        match statement.S.node with
        | S.Purpose _ | S.Params _ | S.Binding _ | S.Require _
        | S.Require_always_accept _ -> statement.S.span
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
      let source_span = first_span program in
      (match T.fc01_scalar_schema ~guard_id ~source:source_guard ~maximum () with
       | Error schema -> error schema.code source_span schema.message
       | Ok schema ->
           (match T.check_program ~schema program with
            | Error checked_error ->
                error checked_error.code checked_error.span checked_error.message
            | Ok checked ->
                (match Fc01.lower checked with
                 | Error lower_error ->
                     error lower_error.code lower_error.span lower_error.message
                 | Ok plan ->
                     Ok { checked; plan; source_span; maximum; source })))

let validate_host_integer (checked : checked_plan) code message value =
  if Z.fits_int value then Ok (Z.to_int value)
  else error code checked.source_span message

let payment_matches target address =
  match address.Cabol_kernel.Credential.payment with
  | Cabol_kernel.Credential.PubKey hash ->
      Cabol_kernel.Types.Pub_key_hash.equal hash target
  | Cabol_kernel.Credential.Script _ -> false

let prepare_pairs (checked : checked_plan) ~target (fixture : fixture) =
  let count = List.length fixture.outputs in
  if Z.sign checked.maximum < 0 then
    error "KARD-E2401" checked.source_span
      "FC01 output guard maximum must be non-negative"
  else if not (Z.fits_int checked.maximum) then
    error "KARD-E2414" checked.source_span
      "FC01 output guard maximum is outside the host integer domain"
  else if count > Z.to_int checked.maximum then
    error "KARD-E2413" checked.source_span
      "fixture output count exceeds the checked output bound"
  else if count > Array_core.max_bulk_residual_n then
    error "KARD-E2414" checked.source_span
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
            error "KARD-E2415" checked.source_span
              "fixture lovelace amounts must be non-negative"
          else
            (match validate_host_integer checked "KARD-E2414"
                     "fixture lovelace amount is outside the residual integer domain"
                     amount with
             | Error _ as e -> e
             | Ok amount ->
                 let tag = if payment_matches target row.address then 1 else 0 in
                 loop ((tag, amount) :: acc) rest)
    in
    loop [] fixture.outputs

let prepare_scalars (checked : checked_plan) fixture =
  if Z.sign fixture.datum_amount < 0 then
    error "KARD-E2415" checked.source_span
      "datum.amount must be non-negative"
  else
    match
      validate_host_integer checked "KARD-E2414"
        "datum.amount is outside the residual integer domain"
        fixture.datum_amount,
      validate_host_integer checked "KARD-E2414"
        "datum.deadline is outside the residual integer domain"
        fixture.datum_deadline,
      validate_host_integer checked "KARD-E2414"
        "validity_from is outside the residual integer domain"
        fixture.validity_from
    with
    | Error error, _, _ | _, Error error, _ | _, _, Error error -> Error error
    | Ok amount, Ok deadline, Ok validity_from ->
        Ok (amount, deadline, validity_from)

let reference_environment (checked : checked_plan) ~target (fixture : fixture) =
  let addresses = List.map (fun row -> R.Address row.address) fixture.outputs in
  let values = List.map (fun row -> R.Value row.value) fixture.outputs in
  let checked_statements : T.checked_program = checked.checked in
  let bound =
    match fixture.outputs, checked_statements with
    | _, T.Checked_binding binding :: _ ->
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
      let bindings =
        [ ([ "tx"; "outputs"; "address" ], addresses);
          ([ "tx"; "outputs"; "value" ], values);
          ([ "datum"; "beneficiary" ], R.scalar_payment_key_hash target);
          ([ "datum"; "amount" ],
           R.scalar_lovelace (Cabol_kernel.Types.Lovelace.of_z fixture.datum_amount));
          ([ "datum"; "deadline" ],
           R.scalar_posix_time
             (Cabol_kernel.Types.Posix_time.of_z fixture.datum_deadline));
          ([ "tx"; "validity"; "from" ],
           R.scalar_posix_time
             (Cabol_kernel.Types.Posix_time.of_z fixture.validity_from)) ]
      in
      match R.of_bindings bindings with
      | Ok environment -> Ok environment
      | Error runtime_error ->
          error runtime_error.code runtime_error.span runtime_error.message

let validated_environment (checked : checked_plan) ~target fixture =
  match prepare_scalars checked fixture, prepare_pairs checked ~target fixture with
  | Error e, _ | _, Error e -> Error e
  | Ok _, Ok _ ->
      (match reference_environment checked ~target fixture with
       | Error _ as e -> e
       | Ok environment -> Ok environment)

let eval_reference (checked : checked_plan) ~target fixture =
  match validated_environment checked ~target fixture with
  | Error _ as e -> e
  | Ok environment ->
      (match R.eval_checked_program_result environment checked.checked with
       | Ok result -> Ok result
       | Error runtime_error ->
           error runtime_error.code runtime_error.span runtime_error.message)

let eval_array_ir (checked : checked_plan) ~target fixture =
  match validated_environment checked ~target fixture with
  | Error _ as e -> e
  | Ok environment ->
      (match I.evaluate environment checked.plan with
       | Ok result -> Ok result
       | Error runtime_error ->
           error runtime_error.code runtime_error.span runtime_error.message)

let full_source_loc ~path span =
  { Cabol_common.Ast.filename = path;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    col_start = span.S.start_pos.column - 1;
    col_end = span.S.end_pos.column - 1 }

let source_map_locs ~path (checked : checked_plan) =
  let names =
    [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
      "paid_enough"; "unlocked"; "claim_ok"; "require" ]
  in
  let rec locations acc names statements =
    match names, statements with
    | [], _ | _, [] -> List.rev acc
    | name :: names, statement :: statements ->
        let span =
          match statement with
          | T.Checked_binding binding -> binding.source_binding.S.span
          | T.Checked_require require -> require.source_require.S.span
          | T.Checked_require_always_accept message -> message.S.span
          | T.Checked_params names -> (List.hd names).S.span
        in
        locations ((name, full_source_loc ~path span) :: acc) names statements
  in
  let named = locations [] names checked.checked in
  { Cabol_backend.Backend_input.loc_map =
      ("_program", full_source_loc ~path checked.source_span) :: named;
    use_locs = [];
    use_site_names = [];
    output_file = path ^ ".uplc" }

let residual_config config =
  let base = match config with
    | None -> Cabol_backend.Backend_config.default ()
    | Some config -> config
  in
  { base with
    language_id = "karda";
    language_version = "0.0.0";
    compiler_version = "karda-fc01-residual";
    deterministic_seed = "karda-fc01-residual";
    residual_mode = Some Cabol_backend.Backend_artifacts.Fixture_residual;
    emit_source_map = true }

let compile_with ?requested_optimization ?config ~path ~(checked : checked_plan) ~target (fixture : fixture) =
  match prepare_scalars checked fixture, prepare_pairs checked ~target fixture with
  | Error e, _ | _, Error e -> Error e
  | Ok (payment_threshold, deadline, validity_from), Ok pairs ->
      (match Fc01.require_message checked.checked with
       | Error plan_error ->
           error plan_error.code plan_error.span plan_error.message
       | Ok reject_message ->
           (match Fc01_cps.program
                 ~span_of:(Fc01_cps.span_of_checked ~path
                   ~source_span:checked.source_span checked.checked)
                    ~name:"karda-fc01-residual" ~pairs ~payment_threshold
                    ~deadline ~validity_from ~reject_message with
            | Error message -> error "KARD-E2414" checked.source_span message
            | Ok program ->
                let input =
                  { Cabol_backend.Backend_input.program;
                    source_files = [ { path; content = Some checked.source } ];
                    field_strategy = Cabol_backend.Backend_input.No_fields;
                    language_id = "karda";
                    language_version = "0.0.0";
                    purpose = Some Cabol_kernel.Script_context.Spending;
                    source_map_locs = Some (source_map_locs ~path checked) }
                in
                let outcome =
                  Cabol_backend.Compile.compile_from_cps ?requested_optimization
                    (residual_config config) input
                in
                match outcome.artifacts with
                | None -> error "KARD-E2417" checked.source_span
                            "FC01 residual compiler produced no artifacts"
                | Some _ ->
                    Ok { checked; target; fixture; pairs; cps_program = program;
                         input; outcome }))

let compile ?config ~path ~checked ~target __p1 =
  compile_with ?config ~path ~checked ~target __p1

let eval_residual artifact =
  match artifact.outcome.Cabol_backend.Compile.artifacts with
  | Some artifacts -> Ok (Cabol_backend.Eval_reference.evaluate_validator artifacts)
  | None -> error "KARD-E2417" artifact.checked.source_span
      "FC01 residual has no compiler artifacts for BE-009 evaluation"
