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
  signers : Cabol_kernel.Types.Pub_key_hash.t list;
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  amount : Z.t;
  deadline : Z.t;
  validity_from : Z.t;
  action : string;
}

type checked_plan = Fc05.checked_plan

type error = T.error

type artifact = {
  checked : checked_plan;
  fixture : fixture;
  output_pairs : (int * int) list;
  signer_pairs : (int * int) list;
  action_tag : int;
  cps_program : Cabol_cps.Cps_ast.program;
  input : Cabol_backend.Backend_input.t;
  outcome : Cabol_backend.Compile.compile_outcome;
}

let error code span message = Error { T.code = code; span; message }
let string_of_error error =
  Printf.sprintf "%s %s: %s" error.T.code
    (S.string_of_span error.T.span) error.T.message

let checked value = value.checked
let array_plan value = Fc05.plan value.checked
let source_span value = Fc05.source_span value.checked
let fixture value = value.fixture
let output_pairs value = value.output_pairs
let signer_pairs value = value.signer_pairs
let action_tag value = value.action_tag
let cps_program value = value.cps_program
let input value = value.input
let outcome value = value.outcome

let normalized checked = I.checked_program (Fc05.plan checked)

let lower_source ~output_guard_id ~signer_guard_id ~output_source ~signer_source
    ~output_maximum ~signer_maximum source =
  Fc05.lower_source ~output_guard_id ~signer_guard_id ~output_source ~signer_source
    ~output_maximum ~signer_maximum source

(* The FC05 flagship plan always declares the [credentials] and [signers]
   bindings, and [name] is always one of those two literals, so a miss is a
   broken internal invariant. Raise instead of fabricating a bound
   (DEF-J-09): the callers used to disagree — the fixture paths fabricated
   [Dynamic { maximum = Z.zero }] (rejecting every fixture) while the
   reference environment fabricated [T.Unbounded] (bounding nothing). *)
let checked_bound (checked : checked_plan) name =
  let values = normalized checked in
  let value_for binding_name = List.find_map
          (function
           | T.Checked_binding binding
             when binding.source_binding.S.node.S.name.S.node = binding_name ->
               Some binding.value.typ
           | _ -> None) values in
  let value =
    match name with
    | "signers" ->
        (match value_for "beneficiary_signed" with
         | Some (T.Scalar T.Boolean) ->
             List.find_map
               (function
                | T.Checked_binding binding
                  when binding.source_binding.S.node.S.name.S.node
                       = "beneficiary_signed" ->
                    (match binding.value.form with
                     | T.Checked_membership (_, right) -> Some right.typ
                     | _ -> None)
                | _ -> None) values
         | _ -> None)
    | _ -> value_for name
  in
  match value with
  | Some (T.Option_array (_, shape)) -> shape.T.bound
  | Some (T.Shaped_array (_, shape)) -> shape.T.bound
  | Some (T.Array (_, _)) -> T.Unbounded
  | _ ->
      invalid_arg
        (Printf.sprintf
           "karda fc05: the checked plan has no %S array binding (internal \
            invariant broken)"
           name)

let maximum_of_bound = function
  | T.Static value | T.Dynamic { maximum = value; _ } -> Some value
  | T.Unbounded -> None

let validate_host_integer checked code message value =
  if Z.fits_int value then Ok (Z.to_int value)
  else error code (Fc05.source_span checked) message

let payment_matches target address =
  match address.Cabol_kernel.Credential.payment with
  | Cabol_kernel.Credential.PubKey hash ->
      Cabol_kernel.Types.Pub_key_hash.equal hash target
  | Cabol_kernel.Credential.Script _ -> false

let encode_action_tag span = function
  | "CLAIM" -> Ok 1
  | "CANCEL" -> Ok 2
  | action ->
      error "KARD-E2418" span
        (Printf.sprintf
           "unknown FC05 fixture action %S; expected CLAIM or CANCEL"
           action)

let prepare_outputs checked fixture =
  let bound = checked_bound checked "credentials" in
  let maximum = maximum_of_bound bound in
  let count = List.length fixture.outputs in
  match maximum with
  | Some maximum when Z.sign maximum < 0 ->
      error "KARD-E2401" (Fc05.source_span checked)
        "FC05 output guard maximum must be non-negative"
  | Some maximum when not (Z.fits_int maximum) ->
      error "KARD-E2414" (Fc05.source_span checked)
        "FC05 output guard maximum is outside the host integer domain"
  | Some maximum when Z.gt (Z.of_int count) maximum ->
      error "KARD-E2413" (Fc05.source_span checked)
        "fixture output count exceeds the checked output bound"
  | _ when count > Array_core.max_bulk_residual_n ->
      error "KARD-E2414" (Fc05.source_span checked)
        "fixture output count exceeds the residual list-walk bound"
  | _ ->
      let rec loop acc = function
        | [] -> Ok (List.rev acc)
        | row :: rest ->
            let lovelace =
              Cabol_kernel.Types.Lovelace.to_z
                (Cabol_kernel.Value.lovelace row.value)
            in
            if Z.sign lovelace < 0 then
              error "KARD-E2415" (Fc05.source_span checked)
                "fixture output lovelace must be non-negative"
            else
              (match validate_host_integer checked "KARD-E2414"
                       "fixture output lovelace is outside the residual integer domain"
                       lovelace with
               | Error _ as error -> error
               | Ok amount ->
                   let tag = if payment_matches fixture.beneficiary row.address then 1 else 0 in
                   loop ((tag, amount) :: acc) rest)
      in
      loop [] fixture.outputs

let prepare_signers checked fixture =
  let bound = checked_bound checked "signers" in
  let maximum = maximum_of_bound bound in
  let count = List.length fixture.signers in
  match maximum with
  | Some maximum when Z.sign maximum < 0 ->
      error "KARD-E2401" (Fc05.source_span checked)
        "FC05 signer guard maximum must be non-negative"
  | Some maximum when not (Z.fits_int maximum) ->
      error "KARD-E2414" (Fc05.source_span checked)
        "FC05 signer guard maximum is outside the host integer domain"
  | Some maximum when Z.gt (Z.of_int count) maximum ->
      error "KARD-E2413" (Fc05.source_span checked)
        "fixture signer count exceeds the checked signer bound"
  | _ when count > Array_core.max_bulk_residual_n ->
      error "KARD-E2414" (Fc05.source_span checked)
        "fixture signer count exceeds the residual list-walk bound"
  | _ ->
      Ok
        (List.map
           (fun signer ->
             ( (if Cabol_kernel.Types.Pub_key_hash.equal signer
                     fixture.beneficiary then 1 else 0),
               (if Cabol_kernel.Types.Pub_key_hash.equal signer
                     fixture.custodian then 1 else 0) ))
           fixture.signers)

let prepare_scalars checked fixture =
  if Z.sign fixture.amount < 0 then
    error "KARD-E2415" (Fc05.source_span checked)
      "datum.amount must be non-negative"
  else
    match validate_host_integer checked "KARD-E2414"
            "datum.amount is outside the residual integer domain" fixture.amount,
          validate_host_integer checked "KARD-E2414"
            "datum.deadline is outside the residual integer domain" fixture.deadline,
          validate_host_integer checked "KARD-E2414"
            "validity_from is outside the residual integer domain" fixture.validity_from with
    | Ok amount, Ok deadline, Ok validity_from -> Ok (amount, deadline, validity_from)
    | Error error, _, _ | _, Error error, _ | _, _, Error error -> Error error

let reference_environment checked fixture =
  let output_bound = checked_bound checked "credentials" in
  let signer_bound = checked_bound checked "signers" in
  let addresses = List.map (fun row -> R.Address row.address) fixture.outputs in
  let values = List.map (fun row -> R.Value row.value) fixture.outputs in
  let signers = List.map (fun signer -> R.Payment_key_hash signer) fixture.signers in
  match R.bounded_array ~element:T.Address ~axis:T.Output ~bound:output_bound addresses,
        R.bounded_array ~element:T.Value ~axis:T.Output ~bound:output_bound values,
        R.bounded_array ~element:T.Payment_key_hash ~axis:T.Signer
          ~bound:signer_bound signers with
  | Ok addresses, Ok values, Ok signers ->
      R.of_bindings
        [ ([ "tx"; "outputs"; "address" ], addresses);
          ([ "tx"; "outputs"; "value" ], values);
          ([ "tx"; "signatories" ], signers);
          ([ "datum"; "beneficiary" ], R.scalar_payment_key_hash fixture.beneficiary);
          ([ "datum"; "custodian" ], R.scalar_payment_key_hash fixture.custodian);
          ([ "datum"; "amount" ], R.scalar_lovelace
             (Cabol_kernel.Types.Lovelace.of_z fixture.amount));
          ([ "datum"; "deadline" ], R.scalar_posix_time
             (Cabol_kernel.Types.Posix_time.of_z fixture.deadline));
          ([ "tx"; "validity"; "from" ], R.scalar_posix_time
             (Cabol_kernel.Types.Posix_time.of_z fixture.validity_from));
          ([ "redeemer"; "action" ], R.scalar_string fixture.action) ]
  | Error runtime_error, _, _ | _, Error runtime_error, _ | _, _, Error runtime_error ->
      Error runtime_error

let eval_reference checked fixture =
  match reference_environment checked fixture with
  | Error runtime_error -> error runtime_error.code runtime_error.span runtime_error.message
  | Ok environment ->
      (match R.eval_checked_program_result environment (normalized checked) with
       | Ok result -> Ok result
       | Error runtime_error ->
           error runtime_error.code runtime_error.span runtime_error.message)

let eval_array_ir checked fixture =
  match reference_environment checked fixture with
  | Error runtime_error -> error runtime_error.code runtime_error.span runtime_error.message
  | Ok environment ->
      (match I.evaluate environment (Fc05.plan checked) with
       | Ok result -> Ok result
       | Error runtime_error ->
           error runtime_error.code runtime_error.span runtime_error.message)

let full_source_loc ~path span =
  { Cabol_common.Ast.filename = path;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    col_start = span.S.start_pos.column - 1;
    col_end = span.S.end_pos.column - 1 }

let source_map_locs ~path checked =
  let names =
    [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
      "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
      "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
      "cancel_selected"; "authorized"; "require" ]
  in
  let statements = normalized checked in
  let rec locations acc names statements =
    match names, statements with
    | [], _ | _, [] -> List.rev acc
    | name :: names, statement :: statements ->
        let span = match statement with
          | T.Checked_binding binding -> binding.source_binding.S.span
          | T.Checked_require require -> require.source_require.S.span
          | T.Checked_require_always_accept message -> message.S.span
          | T.Checked_params names -> (List.hd names).S.span
        in
        locations ((name, full_source_loc ~path span) :: acc) names statements
  in
  let named = locations [] names statements in
  { Cabol_backend.Backend_input.loc_map =
      ("_program", full_source_loc ~path (Fc05.source_span checked)) :: named;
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
    compiler_version = "karda-fc05-residual";
    deterministic_seed = "karda-fc05-residual";
    residual_mode = Some Cabol_backend.Backend_artifacts.Fixture_residual;
    emit_source_map = true }

let compile_with ?requested_optimization ?config ~path ~(checked : checked_plan) fixture =
  match prepare_scalars checked fixture,
        prepare_outputs checked fixture,
        prepare_signers checked fixture with
  | Ok (amount, deadline, validity_from), Ok output_pairs, Ok signer_pairs ->
      (match encode_action_tag (Fc05.source_span checked) fixture.action with
       | Error error -> Error error
       | Ok tag ->
           let message =
             match List.rev (normalized checked) with
             | T.Checked_require require :: _ ->
                 require.source_require.S.node.S.message.S.node
             | _ -> "FC05 action unauthorized"
           in
           (match Fc01_cps.Fc05.program
                    ~span_of:(Fc01_cps.span_of_checked ~path
                      ~source_span:(Fc05.source_span checked)
                      (normalized checked))
                    ~name:"karda-fc05-residual" ~output_pairs ~signer_pairs
                    ~action_tag:tag ~amount ~deadline ~validity_from
                    ~reject_message:message with
            | Error message ->
                error "KARD-E2414" (Fc05.source_span checked) message
            | Ok program ->
                let input =
                  { Cabol_backend.Backend_input.program;
                    source_files =
                      [ { path; content = Some (Fc05.source checked) } ];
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
                | None ->
                    let diagnostics =
                      String.concat "; "
                        (List.map Cabol_backend.Diagnostic.to_string
                           outcome.diagnostics)
                    in
                    error "KARD-E2417" (Fc05.source_span checked)
                      ("FC05 residual compiler produced no artifacts" ^
                       if diagnostics = "" then "" else "; " ^ diagnostics)
                | Some _ ->
                    Ok { checked; fixture; output_pairs; signer_pairs;
                         action_tag = tag; cps_program = program; input;
                         outcome }))
  | Error error, _, _ | _, Error error, _ | _, _, Error error -> Error error

let compile ?config ~path ~checked __p1 =
  compile_with ?config ~path ~checked __p1

let eval_residual artifact =
  match artifact.outcome.Cabol_backend.Compile.artifacts with
  | Some artifacts -> Ok (Cabol_backend.Eval_reference.evaluate_validator artifacts)
  | None -> error "KARD-E2417" (Fc05.source_span artifact.checked)
      "FC05 residual has no compiler artifacts for BE-009 evaluation"
