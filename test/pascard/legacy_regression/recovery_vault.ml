(* TEST-ONLY CONTRACT-SPECIFIC MODULE (adv0821 S3 fence — do not generalize).

   This is NOT a general PasCard compiler route: it recognizes exactly one
   program, the FC05 canonical recovery vault
   ([examples/pascard/canonical_recovery_vault.pascard] — beneficiary,
   custodian, deadline 1000, minimum payout 40, Claim/Cancel redeemer
   dispatch), re-derives its typed plan, and compiles that one plan through
   the shared fragment builders. Anything else is refused by admission.
   It is reachable only from the non-installed legacy regression library.
   A general vesting surface would be a language decision, not an edit here. *)

module S = Surface_ast
module P = Pascore
module B = Surface_bridge
module F = Cabol_backend.Residual_sc_fragment
module Cps_builder = Cabol_backend.Cps_builder
module Backend_input = Cabol_backend.Backend_input
module Backend_config = Cabol_backend.Backend_config
module Compile = Cabol_backend.Compile
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3_reader
module Measurement = Measurement_tools
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast

let ( let* ) = Result.bind

type specialization = {
  beneficiary : Cabol_kernel.Types.Pub_key_hash.t;
  custodian : Cabol_kernel.Types.Pub_key_hash.t;
  deadline : Cabol_kernel.Types.Posix_time.t;
  minimum_payout : Cabol_kernel.Types.Lovelace.t;
}

type plan = {
  path : string;
  source : string;
  typed : P.program;
  specialization : specialization;
  action_tags : (string * int) list;
}

type artifact = {
  backend : Arts.t;
  pretty_uplc_bytes : int;
  compact_uplc_bytes : int option;
  source_map_locs : Backend_input.source_map_locs;
  source_map_bytes : int;
  fingerprint : string;
}

type compiled = { plan : plan; artifact : artifact }

type source_site_status = Mapped | Retained_but_unemitted

type source_site = {
  stable_name : string;
  loc : Cabol_common.Ast.loc;
  status : source_site_status;
}

type byte_measurement =
  | Measured_bytes of int
  | Unavailable_bytes of string

type cost_measurement =
  | Measured_cost of { cpu : int; memory : int }
  | Unavailable_cost of string

type measurement_evidence = {
  build_fingerprint : string;
  flat_bytes : byte_measurement;
  double_cbor_bytes : byte_measurement;
  claim_cost : cost_measurement;
  cancel_cost : cost_measurement;
}

let error_of_bridge = B.error_to_string

let valid_identifier value =
  let is_first c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
  in
  let is_rest c =
    is_first c || (c >= '0' && c <= '9') || c = '-'
  in
  String.length value > 0 && is_first value.[0]
  && String.for_all is_rest value

let z_nonnegative label value =
  if Z.sign value < 0 then Error (label ^ " must be non-negative")
  else if not (Z.fits_int value) then
    Error (label ^ " is outside the host integer domain")
  else Ok ()

let canonical_source (specialization : specialization) =
  let beneficiary = Cabol_kernel.Types.Pub_key_hash.to_string specialization.beneficiary in
  let custodian = Cabol_kernel.Types.Pub_key_hash.to_string specialization.custodian in
  let deadline = Cabol_kernel.Types.Posix_time.to_z specialization.deadline in
  let payout = Cabol_kernel.Types.Lovelace.to_z specialization.minimum_payout in
  if not (valid_identifier beneficiary) then
    Error "beneficiary is not a valid PasCard identifier spelling"
  else if not (valid_identifier custodian) then
    Error "custodian is not a valid PasCard identifier spelling"
  else
    match z_nonnegative "deadline" deadline, z_nonnegative "minimum_payout" payout with
    | Error message, _ | _, Error message -> Error message
    | Ok (), Ok () ->
        if not (Z.fits_int deadline) then
          Error "deadline is outside the host integer domain"
        else
          Ok
            (Printf.sprintf
               "program CanonicalRecoveryVault;\nparams Context\npurpose spending\n\
                type RecoveryAction = (Claim, Cancel);\nbegin\n  case Context.Redeemer of\n\
                Claim: begin\n    require Context.Tx.SignedBy(%s);\n    require Context.Validity.StartsAtOrAfter(%s);\n\
    require Context.Tx.ValuePaidToAtLeast(%s, %s);\n    accept\n  end;\n  Cancel: begin\n\
    require Context.Tx.SignedBy(%s);\n    accept\n  end\nend\nend.\n"
               beneficiary (Z.to_string deadline) beneficiary
               (Z.to_string payout) custodian)

let statement_list = function
  | [ P.Block { body; _ } ] -> Ok body
  | _ -> Error "FC05 branch must contain exactly one compound block"

let literal_pkh = function
  | P.Payment_key_hash_literal (value, span) -> Ok (value, span)
  | _ -> Error "FC05 signer/address must be a typed PaymentKeyHash literal"

let literal_deadline = function
  | P.Posix_time_literal (value, span) -> Ok (value, span)
  | _ -> Error "FC05 deadline must be a typed PosixTime literal"

let literal_payout = function
  | P.Lovelace_literal (value, span) -> Ok (value, span)
  | _ -> Error "FC05 minimum payout must be a typed Lovelace literal"

let required_body label body =
  match String.lowercase_ascii label, body with
  | "claim",
    [ P.Require (P.Signed_by signer, signer_span);
      P.Require (P.Validity_starts_at_or_after time, validity_span);
      P.Require (P.Value_paid_to_at_least (address, amount), paid_span);
      P.Accept terminal_span ] ->
      let* beneficiary, _ = literal_pkh signer in
      let* address, _ = literal_pkh address in
      let* deadline, _ = literal_deadline time in
      let* payout, _ = literal_payout amount in
      if not (String.equal (String.lowercase_ascii beneficiary)
                (String.lowercase_ascii address)) then
        Error "FC05 Claim signer and paid address differ"
      else Ok (beneficiary, deadline, payout, [ signer_span; validity_span; paid_span; terminal_span ])
  | "cancel", [ P.Require (P.Signed_by signer, signer_span); P.Accept terminal_span ] ->
      let* custodian, _ = literal_pkh signer in
      Ok (custodian, Z.zero, Z.zero, [ signer_span; terminal_span ])
  | _ -> Error ("FC05 " ^ label ^ " branch has a non-canonical statement sequence")

let extract_typed path source (typed : P.program) =
  match typed.purpose, typed.types, typed.parameters, typed.body with
  | Some Cabol_kernel.Script_context.Spending, [ declaration ], [ context ],
    [ P.Case { scrutinee = P.Context_redeemer entry; arms; default = []; _ } ]
    when String.equal (String.lowercase_ascii context.spelling) "context"
         && context.typ = P.Scalar P.ScriptContext
         && context.immutable
         && String.equal (String.lowercase_ascii entry.context.spelling) "context"
         && String.equal (String.lowercase_ascii entry.action_type.spelling) "recoveryaction"
         && entry.context.id = context.id
         && entry.action_type.id = declaration.nominal.id
         && List.length declaration.constructors = 2
         && List.length arms = 2
         && List.length (List.filter (fun (constructor : P.constructor) ->
              let label = String.lowercase_ascii constructor.spelling in
              label = "claim" || label = "cancel") declaration.constructors) = 2
         && List.length (List.filter (fun (arm : P.case_arm) ->
              let label = String.lowercase_ascii arm.constructor.spelling in
              label = "claim" || label = "cancel") arms) = 2 ->
      let constructors = declaration.constructors in
      let find_unique_arm label =
        match List.filter
                (fun (arm : P.case_arm) ->
                  String.equal (String.lowercase_ascii arm.constructor.spelling)
                    (String.lowercase_ascii label)) arms with
        | [ arm ] -> Some arm
        | _ -> None
      in
      (match constructors, find_unique_arm "Claim", find_unique_arm "Cancel" with
       | [ first; second ], Some claim_arm, Some cancel_arm
         when String.equal (String.lowercase_ascii first.spelling) "claim"
              <> String.equal (String.lowercase_ascii second.spelling) "claim" ->
           let* claim_body = statement_list claim_arm.body in
           let* cancel_body = statement_list cancel_arm.body in
           let* beneficiary, deadline, payout, _ = required_body "Claim" claim_body in
           let* custodian, _, _, _ = required_body "Cancel" cancel_body in
           let* () = z_nonnegative "deadline" deadline in
           let* () = z_nonnegative "minimum payout" payout in
           if not (String.equal context.spelling entry.context.spelling) then
             Error "FC05 Context projection is not tied to the immutable Context binding"
           else
             Ok
               { path; source; typed;
                 specialization =
                   { beneficiary = Cabol_kernel.Types.Pub_key_hash.of_string beneficiary;
                     custodian = Cabol_kernel.Types.Pub_key_hash.of_string custodian;
                     deadline = Cabol_kernel.Types.Posix_time.of_z deadline;
                     minimum_payout = Cabol_kernel.Types.Lovelace.of_z payout };
                 action_tags = List.mapi (fun index (constructor : P.constructor) ->
                   (constructor.spelling, index)) constructors }
       | _ -> Error "FC05 action declaration/order or case association is not canonical")
  | _ -> Error "FC05 typed program does not retain the canonical Context.Redeemer case"

let build ?(path = "<canonical-recovery-vault>") specialization =
  let* source = canonical_source specialization in
  match Parse.parse_fc05_recovery ~filename:path source with
  | Error error -> Error (error_of_bridge error)
  | Ok typed ->
      let* plan = extract_typed path source typed in
      if plan.specialization <> specialization then
        Error "FC05 source specialization did not round-trip through typed PasCore"
      else Ok plan

let format (plan : plan) =
  let* typed_plan = extract_typed plan.path "" plan.typed in
  let typed = typed_plan.typed in
  match typed.types, typed.parameters, typed.body with
  | [ declaration ], [ context ],
    [ P.Case { scrutinee = P.Context_redeemer entry; arms; _ } ] ->
      let find_arm label =
        List.find_opt
          (fun (arm : P.case_arm) ->
            String.equal (String.lowercase_ascii arm.constructor.spelling)
              (String.lowercase_ascii label)) arms
      in
      let render_branch label =
        let* arm =
          match find_arm label with
          | Some arm -> Ok arm
          | None -> Error ("FC05 formatter is missing " ^ label ^ " branch")
        in
        let* body = statement_list arm.body in
        let* first, deadline, payout, _ = required_body label body in
        let statements =
          match String.lowercase_ascii label with
          | "claim" ->
              Printf.sprintf
                "    require %s.Tx.SignedBy(%s);\n    require %s.Validity.StartsAtOrAfter(%s);\n    require %s.Tx.ValuePaidToAtLeast(%s, %s);\n    accept\n"
                context.spelling first context.spelling (Z.to_string deadline)
                context.spelling first (Z.to_string payout)
          | "cancel" ->
              Printf.sprintf "    require %s.Tx.SignedBy(%s);\n    accept\n"
                context.spelling first
          | _ -> ""
        in
        if String.length statements = 0 then
          Error "FC05 formatter encountered an unknown branch"
        else
          Ok
            (Printf.sprintf "  %s: begin\n%s  end" arm.constructor.spelling
               statements)
      in
      let constructor_names =
        List.map (fun (constructor : P.constructor) -> constructor.spelling)
          declaration.constructors
      in
      let* first_constructor, second_constructor =
        match constructor_names with
        | [ first; second ] -> Ok (first, second)
        | _ -> Error "FC05 formatter requires exactly two constructors"
      in
      let* first_branch = render_branch first_constructor in
      let* second_branch = render_branch second_constructor in
      let formatted =
        Printf.sprintf
          "program %s;\nparams %s\npurpose spending\ntype %s = (%s, %s);\nbegin\n  case %s.Redeemer of\n%s;\n%s\n  end\nend.\n"
          typed.name context.spelling declaration.nominal.spelling first_constructor
          second_constructor entry.context.spelling first_branch second_branch
      in
      (match Parse.parse_fc05_recovery ~filename:plan.path formatted with
       | Error error -> Error (error_of_bridge error)
       | Ok reparsed when P.equal_semantic reparsed typed -> Ok formatted
       | Ok _ -> Error "FC05 formatter output does not resolve to the typed plan")
  | _ -> Error "FC05 formatter received a non-canonical typed plan"

let loc_of_span (span : S.span) : Cabol_common.Ast.loc =
  { filename = span.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = span.start_pos.column;
    col_end = span.end_pos.column }

let site name span : F.site = { stable_name = name; loc = loc_of_span span }

let fragment_result = function
  | Ok value -> Ok value
  | Error error -> Error (F.error_code error ^ ": " ^ F.error_message error)

let build_fragment (plan : plan) =
  let typed = plan.typed in
  match typed.body with
  | [ P.Case { scrutinee = P.Context_redeemer entry; arms; span = case_span; _ } ] ->
      let* scope = fragment_result (F.make_scope (plan.path ^ ":FC05")) in
      let find_arm label =
        List.find_opt
          (fun (arm : P.case_arm) ->
            String.equal (String.lowercase_ascii arm.constructor.spelling)
              (String.lowercase_ascii label)) arms
      in
      let* claim =
        match find_arm "Claim" with
        | Some value -> Ok value
        | None -> Error "FC05 Claim branch is missing"
      in
      let* cancel =
        match find_arm "Cancel" with
        | Some value -> Ok value
        | None -> Error "FC05 Cancel branch is missing"
      in
      let* claim_body = statement_list claim.body in
      let* cancel_body = statement_list cancel.body in
      let claim_statements = required_body "Claim" claim_body in
      let cancel_statements = required_body "Cancel" cancel_body in
      let* beneficiary, deadline, payout, claim_spans = claim_statements in
      let* custodian, _, _, cancel_spans = cancel_statements in
      let* claim_signer_span, claim_validity_span, claim_paid_span, claim_terminal_span =
        match claim_spans with
        | [ signer; validity; paid; terminal ] -> Ok (signer, validity, paid, terminal)
        | _ -> Error "FC05 Claim span inventory is incomplete"
      in
      let* cancel_signer_span, cancel_terminal_span =
        match cancel_spans with
        | [ signer; terminal ] -> Ok (signer, terminal)
        | _ -> Error "FC05 Cancel span inventory is incomplete"
      in
      let tag_for label =
        List.find_map
          (fun (spelling, tag) ->
            if String.equal (String.lowercase_ascii spelling)
                 (String.lowercase_ascii label)
            then Some tag
            else None)
          plan.action_tags
      in
      let* claim_tag =
        match tag_for "Claim" with
        | Some value -> Ok value
        | None -> Error "FC05 Claim tag missing"
      in
      let* cancel_tag =
        match tag_for "Cancel" with
        | Some value -> Ok value
        | None -> Error "FC05 Cancel tag missing"
      in
      let redeemer_projection_site = site "fc05.redeemer.projection" entry.span in
      fragment_result
        (F.with_decoded_context ~purpose:F.Guard_spending ~scope
           ~context_var:entry.context.spelling
           ~decoder_use_site:redeemer_projection_site
           ~stable_projection_site:(Some redeemer_projection_site)
           ~reject:"unknown recovery action"
           ~body:(fun context ->
             let* claim_done =
               F.unit_success ~scope
                 ~site:(site "fc05.claim.terminal" claim_terminal_span)
             in
             let* claim_paid =
               F.bounded_value_paid_to_at_least_in_context ~context
                 ~beneficiary_credential:(Bytes.of_string beneficiary)
                 ~minimum:(Z.to_int payout) ?max_outputs:None
                 ~loop_site:(site "fc05.claim.paid.loop" claim_paid_span)
                 ~projection_site:(site "fc05.claim.paid.projection" claim_paid_span)
                 ~filter_site:(site "fc05.claim.paid.filter" claim_paid_span)
                 ~sum_site:(site "fc05.claim.paid.sum" claim_paid_span)
                 ~threshold_site:(site "fc05.claim.paid.threshold" claim_paid_span)
                 ~overflow_site:(site "fc05.claim.paid.overflow" claim_paid_span)
                 ~reject:"claim minimum payout not met"
                 ~overflow_reject:"too many outputs" ~success:claim_done
             in
             let* claim_valid =
               F.validity_starts_at_or_after_in_context ~context
                 ~deadline:(Z.to_int deadline)
                 ~site:(site "fc05.claim.validity" claim_validity_span)
                 ~reject:"claim validity starts too early" ~success:claim_paid
             in
             let* claim_fragment =
               F.signer_present_in_context ~context
                 ~pkh:(Bytes.of_string beneficiary)
                 ~site:(site "fc05.claim.signer" claim_signer_span)
                 ~reject:"claim beneficiary signer missing" ~success:claim_valid ()
             in
             let* cancel_done =
               F.unit_success ~scope
                 ~site:(site "fc05.cancel.terminal" cancel_terminal_span)
             in
             let* cancel_fragment =
               F.signer_present_in_context ~context
                 ~pkh:(Bytes.of_string custodian)
                 ~site:(site "fc05.cancel.signer" cancel_signer_span)
                 ~reject:"cancel custodian signer missing" ~success:cancel_done ()
             in
             F.dispatch_redeemer_int_in_context ~context
               ~first_tag:claim_tag
               ~first_branch_site:(site "fc05.claim.label" claim.constructor.span)
               ~first_branch:claim_fragment ~second_tag:cancel_tag
               ~second_branch_site:(site "fc05.cancel.label" cancel.constructor.span)
               ~second_branch:cancel_fragment
               ~dispatch_site:(site "fc05.case.dispatch" case_span)
               ~reject:"unknown recovery action"))
  | _ -> Error "FC05 fragment builder received a non-canonical typed plan"

let compile ?requested_optimization ?output_file (plan : plan) =
  match Parse.parse_fc05_recovery ~filename:plan.path plan.source with
  | Error error -> Error (error_of_bridge error)
  | Ok typed ->
      let* rebuilt = extract_typed plan.path plan.source typed in
      if not (P.equal_semantic rebuilt.typed plan.typed)
         || rebuilt.typed <> plan.typed
         || rebuilt.specialization <> plan.specialization
         || rebuilt.action_tags <> plan.action_tags
      then Error "FC05 retained source content no longer matches the checked plan"
      else
      let* fragment = build_fragment rebuilt in
      let output_file = Option.value output_file ~default:(plan.path ^ ".uplc") in
      let* source_map_locs =
        match F.to_source_map_locs ~output_file fragment with
        | Ok value -> Ok value
        | Error error -> Error (F.error_code error ^ ": " ^ F.error_message error)
      in
      let program =
        Cps_builder.program ~name:"CanonicalRecoveryVault"
          ~params:[ "Context" ] ~body:(F.term fragment) ()
      in
      let input =
        { Backend_input.program; source_files = [ { path = plan.path; content = Some plan.source } ];
          field_strategy = Backend_input.No_fields; language_id = "pascard";
          language_version = "0.4.0-fc05";
          purpose = Some Cabol_kernel.Script_context.Spending;
          source_map_locs = Some source_map_locs }
      in
      let config =
        { (Backend_config.default ()) with
          emit_source_map = true; pretty = true; deterministic_seed = "pascard-fc05";
          language_id = "pascard"; language_version = "0.4.0-fc05";
          residual_mode = Some Arts.Residual }
      in
      let outcome = Compile.compile_from_cps ?requested_optimization config input in
      match outcome.artifacts with
      | None -> Error (String.concat "\n" (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
      | Some backend ->
          Ok
            { plan = rebuilt;
              artifact =
                { backend; pretty_uplc_bytes = String.length backend.uplc_text;
                  compact_uplc_bytes = Option.map String.length backend.uplc_compact_text;
                  source_map_locs;
                  source_map_bytes = Option.value ~default:0 (Option.map String.length backend.source_map_v3);
                  fingerprint = backend.build_fingerprint } }

let compile_source ?requested_optimization ?(path = "<canonical-recovery-vault>") specialization =
  let* plan = build ~path specialization in
  compile ?requested_optimization plan

let compile_checked_source ?requested_optimization ?(path = "<canonical-recovery-vault>") source =
  match Parse.parse_fc05_recovery ~filename:path source with
  | Error error -> Error (error_of_bridge error)
  | Ok typed ->
      let* plan = extract_typed path source typed in
      compile ?requested_optimization plan

let evaluate_artifact (artifact : artifact) data =
  Cabol_backend.Eval_reference.evaluate_validator_with_data artifact.backend data

let evaluate (compiled : compiled) data = evaluate_artifact compiled.artifact data

let stable_site = function
  | "fc05.redeemer.projection" | "fc05.case.dispatch"
  | "fc05.claim.label" | "fc05.claim.signer" | "fc05.claim.validity"
  | "fc05.claim.paid.loop" | "fc05.claim.paid.projection"
  | "fc05.claim.paid.filter" | "fc05.claim.paid.sum"
  | "fc05.claim.paid.threshold" | "fc05.claim.paid.overflow"
  | "fc05.claim.terminal" | "fc05.cancel.label" | "fc05.cancel.signer"
  | "fc05.cancel.terminal" -> true
  | _ -> false

let encoded_source_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter
    (fun c -> Printf.bprintf buffer "x%02x" (Char.code c))
    text;
  Buffer.contents buffer

let rec normalize_source filename =
  if String.length filename >= 2 && String.sub filename 0 2 = "./" then
    normalize_source (String.sub filename 2 (String.length filename - 2))
  else filename

let valid_source_loc (loc : Cabol_common.Ast.loc) =
  let normalized_filename = normalize_source loc.filename in
  String.trim normalized_filename <> "" && loc.line_start >= 1
  && loc.col_start >= 0

let encoded_component_is_valid text =
  let is_lower_hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
  in
  let rec loop index =
    if index = String.length text then String.length text > 0
    else if text.[index] <> 'x' || index + 2 >= String.length text then false
    else if not (is_lower_hex text.[index + 1])
            || not (is_lower_hex text.[index + 2]) then false
    else loop (index + 3)
  in
  loop 0

let decimal_index_is_valid text =
  String.length text > 0
  && String.for_all (fun c -> c >= '0' && c <= '9') text

let generated_name_matches mapping_name stable_name =
  match String.split_on_char '_' mapping_name with
  | [ "a4g"; encoded_scope; encoded_site; encoded_role; index ] ->
      encoded_component_is_valid encoded_scope
      && encoded_component_is_valid encoded_site
      && String.equal encoded_site (encoded_source_name stable_name)
      && encoded_component_is_valid encoded_role
      && decimal_index_is_valid index
  | _ -> false

let mapped_site mapping stable_name loc =
  valid_source_loc loc
  && (String.equal mapping.Source_map.name stable_name
      || generated_name_matches mapping.Source_map.name stable_name)
  && String.equal
       (normalize_source mapping.Source_map.source)
       (normalize_source loc.Cabol_common.Ast.filename)
  && mapping.Source_map.original_line = loc.Cabol_common.Ast.line_start - 1
  && mapping.Source_map.original_column = loc.Cabol_common.Ast.col_start

let classify_source_map source_map candidates =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty source_map with
  | Error error ->
      Error
        ("FC05 artifact source map is invalid: "
        ^ Source_map.error_to_string error)
  | Ok parsed ->
      Ok
        (List.map
           (fun (stable_name, loc) ->
             { stable_name; loc;
               status =
                 if List.exists
                      (fun mapping -> mapped_site mapping stable_name loc)
                      parsed.named_mappings
                 then Mapped
                 else Retained_but_unemitted })
           candidates)

module For_test = struct
  let source_map_evidence = classify_source_map
end

let source_map_evidence (artifact : artifact) =
  let locs =
    List.filter (fun (stable_name, _) -> stable_site stable_name)
      artifact.source_map_locs.loc_map
  in
  match artifact.backend.source_map_v3 with
  | None -> Error "FC05 artifact has no source map"
  | Some source_map -> classify_source_map source_map locs

let nonempty_reason context reason =
  let reason = String.trim reason in
  if reason = "" then context ^ " unavailable; no diagnostic was returned"
  else context ^ ": " ^ reason

let replace_all text needle replacement =
  let needle_length = String.length needle in
  let buffer = Buffer.create (String.length text) in
  let rec loop index =
    if index >= String.length text then ()
    else if
      index + needle_length <= String.length text
      && String.sub text index needle_length = needle
    then (
      Buffer.add_string buffer replacement;
      loop (index + needle_length))
    else (
      Buffer.add_char buffer text.[index];
      loop (index + 1))
  in
  loop 0;
  Buffer.contents buffer

let pluc_data_argument data =
  let printed = Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data in
  List.fold_left
    (fun text (lower, upper) -> replace_all text lower upper)
    printed
    [ ("(constr ", "(Constr "); ("(map ", "(Map "); ("(list ", "(List ");
      ("(i ", "(I "); ("(b ", "(B ") ]

let measure_artifact ?command ?timeout_seconds (artifact : artifact) ~claim_data
    ~cancel_data =
  let flat_bytes, double_cbor_bytes =
    match
      Measurement.flat_encode ?command ?timeout_seconds artifact.backend.uplc_text
    with
    | Error reason ->
        let reason = nonempty_reason "flat serialization" reason in
        (Unavailable_bytes reason,
         Unavailable_bytes (nonempty_reason "double-CBOR serialization" reason))
    | Ok flat ->
        let wrapped_hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
        let double_cbor_bytes =
          if String.length wrapped_hex mod 2 = 0 then
            Measured_bytes (String.length wrapped_hex / 2)
          else
            Unavailable_bytes
              "double-CBOR serialization unavailable; wrapper returned odd-length hex"
        in
        (Measured_bytes (Bytes.length flat), double_cbor_bytes)
  in
  let cost label data =
    let unavailable reason = Unavailable_cost (nonempty_reason label reason) in
    match evaluate_artifact artifact data with
    | Eval.Success (Eval.VConst U.Unit) -> (
        match
          Measurement.cost_with_data ?command ?timeout_seconds
            ~data:(pluc_data_argument data) artifact.backend.uplc_text
        with
        | Measurement.Measured_cost { cpu; memory } -> Measured_cost { cpu; memory }
        | Measurement.Uncosted reason -> unavailable reason)
    | Eval.Success _ -> unavailable "precheck returned a non-unit success"
    | Eval.Failure reason -> unavailable ("precheck rejected: " ^ reason)
    | Eval.Unsupported reason -> unavailable ("precheck unsupported: " ^ reason)
  in
  { build_fingerprint = artifact.fingerprint;
    flat_bytes;
    double_cbor_bytes;
    claim_cost = cost "Claim cost" claim_data;
    cancel_cost = cost "Cancel cost" cancel_data }
