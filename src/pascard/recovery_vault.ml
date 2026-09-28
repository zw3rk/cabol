(* The public FC05 helper is an adapter to the current v2 production route.
   The retired FC05 parser/compiler remains test-only. *)

module P = Pascore
module V2 = Canonical_v2
module Compile = Cabol_backend.Compile
module Backend_input = Cabol_backend.Backend_input
module Arts = Cabol_backend.Backend_artifacts
module Source_map = Cabol_backend.Source_map_v3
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
  typed : P.v2_program;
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

let error_of_bridge = Surface_bridge.error_to_string

let valid_identifier value =
  let is_first c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
  in
  let is_rest c = is_first c || (c >= '0' && c <= '9') || c = '-' in
  String.length value > 0 && is_first value.[0] && String.for_all is_rest value

let hex_alphabet value =
  String.for_all
    (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false)
    value

(** Same hex-shape gate the v2 surface applies to PaymentKeyHash spellings
    (surface_resolve [pkh_hex_shaped]). *)
let pkh_hex_shaped value =
  let len = String.length value in
  hex_alphabet value && len >= 54 && len <= 58

(** DEF-H-09: a real PubKeyHash spelling is hexadecimal. The v2 surface
    resolves quoted hex keyhash literals ([decode_quoted_pkh]) and
    deliberately refuses unquoted hex-shaped identifiers — including
    letter-led ones that [valid_identifier] would accept — so the
    hex-shape check must come first and quote every hex-shaped spelling;
    only non-hex teaching labels stay raw. *)
let pkh_source_spelling (what : string) (value : string) :
    (string, string) result =
  if pkh_hex_shaped value then Ok ("\"" ^ value ^ "\"")
  else if valid_identifier value then Ok value
  else
    Error (Printf.sprintf "%s is not a valid PasCard identifier spelling" what)

(** The v2 surface resolves a quoted 56-hex literal to its decoded 28 bytes
    ([Residual_line_dsl.normalize_source_keyhash]); mirror that so the FC05
    specialization round-trip compares the same domain. *)
let normalize_pkh (value : string) : string =
  if String.length value = 56 && hex_alphabet value then
    match Cabol_backend.Residual_line_dsl.decode_hex value with
    | Some bytes -> Bytes.to_string bytes
    | None -> value
  else value

let specializations_agree (a : specialization) (b : specialization) =
  String.equal
    (normalize_pkh (Cabol_kernel.Types.Pub_key_hash.to_string a.beneficiary))
    (normalize_pkh (Cabol_kernel.Types.Pub_key_hash.to_string b.beneficiary))
  && String.equal
       (normalize_pkh (Cabol_kernel.Types.Pub_key_hash.to_string a.custodian))
       (normalize_pkh (Cabol_kernel.Types.Pub_key_hash.to_string b.custodian))
  && Z.equal
       (Cabol_kernel.Types.Posix_time.to_z a.deadline)
       (Cabol_kernel.Types.Posix_time.to_z b.deadline)
  && Z.equal
       (Cabol_kernel.Types.Lovelace.to_z a.minimum_payout)
       (Cabol_kernel.Types.Lovelace.to_z b.minimum_payout)

let z_nonnegative label value =
  if Z.sign value < 0 then Error (label ^ " must be non-negative")
  else if not (Z.fits_int value) then
    Error (label ^ " is outside the host integer domain")
  else Ok ()

let canonical_source (specialization : specialization) =
  let beneficiary =
    Cabol_kernel.Types.Pub_key_hash.to_string specialization.beneficiary
  in
  let custodian =
    Cabol_kernel.Types.Pub_key_hash.to_string specialization.custodian
  in
  let deadline = Cabol_kernel.Types.Posix_time.to_z specialization.deadline in
  let payout = Cabol_kernel.Types.Lovelace.to_z specialization.minimum_payout in
  let* beneficiary = pkh_source_spelling "beneficiary" beneficiary in
  let* custodian = pkh_source_spelling "custodian" custodian in
  let* () = z_nonnegative "deadline" deadline in
  let* () = z_nonnegative "minimum_payout" payout in
    Ok
      (Printf.sprintf
         "program CanonicalRecoveryVault;\nparams Context\npurpose spending\n\
          type RecoveryAction = (Claim, Cancel);\nbegin\n  case Context.Redeemer of\n\
          Claim: begin\n    require Context.Tx.SignedBy(%s);\n    require Context.Validity.StartsAtOrAfter(%s);\n\
          require Context.Tx.ValuePaidToAtLeast(%s, %s);\n    accept\n  end;\n  Cancel: begin\n\
          require Context.Tx.SignedBy(%s);\n    accept\n  end\nend\nend.\n"
         beneficiary (Z.to_string deadline) beneficiary (Z.to_string payout)
         custodian)

let find_arm label arms =
  List.find_opt
    (fun (arm : P.v2_case_arm) ->
      String.equal (String.lowercase_ascii arm.constructor.spelling)
        (String.lowercase_ascii label))
    arms

let find_predicate select body =
  List.find_map
    (function P.V2_require (predicate, _) -> select predicate | _ -> None)
    body

let extract_specialization (typed : P.v2_program) =
  match typed.actions, typed.body with
  | [ action ],
    [ P.V2_case { arms; default = []; _ } ]
    when List.length action.constructors = 2 ->
      let* claim =
        match find_arm "Claim" arms with
        | Some arm -> Ok arm
        | None -> Error "FC05 Claim arm is missing"
      in
      let* cancel =
        match find_arm "Cancel" arms with
        | Some arm -> Ok arm
        | None -> Error "FC05 Cancel arm is missing"
      in
      let beneficiary =
        find_predicate
          (function
            | P.V2_signed_by { signer = P.Bytes_lit (value, _); _ } ->
                Some value
            | _ -> None)
          claim.body
      in
      let paid =
        find_predicate
          (function
            | P.V2_value_paid_to_at_least
                { beneficiary = P.Bytes_lit (value, _);
                  amount = P.Int_lit amount; _ } ->
                Some (value, amount)
            | _ -> None)
          claim.body
      in
      let deadline =
        find_predicate
          (function
            | P.V2_validity_starts_at_or_after
                { deadline = P.Int_lit value; _ } -> Some value
            | _ -> None)
          claim.body
      in
      let custodian =
        find_predicate
          (function
            | P.V2_signed_by { signer = P.Bytes_lit (value, _); _ } ->
                Some value
            | _ -> None)
          cancel.body
      in
      (match beneficiary, paid, deadline, custodian with
       | Some beneficiary, Some (paid_to, minimum_payout), Some deadline,
         Some custodian
         when String.equal beneficiary paid_to ->
           let* () = z_nonnegative "deadline" deadline in
           let* () = z_nonnegative "minimum payout" minimum_payout in
           Ok
             ({ beneficiary =
                  Cabol_kernel.Types.Pub_key_hash.of_string beneficiary;
                custodian = Cabol_kernel.Types.Pub_key_hash.of_string custodian;
                deadline = Cabol_kernel.Types.Posix_time.of_z deadline;
                minimum_payout =
                  Cabol_kernel.Types.Lovelace.of_z minimum_payout },
              List.map
                (fun (constructor : P.v2_action_constructor) ->
                  constructor.spelling, constructor.tag)
                action.constructors)
       | Some _, Some _, Some _, Some _ ->
           Error "FC05 Claim signer and paid address differ"
       | _ -> Error "FC05 branches have a non-canonical predicate shape")
  | _ -> Error "FC05 program has a non-canonical action or case shape"

let checked_plan ~path source =
  match V2.parse ~filename:path source with
  | Error error -> Error (error_of_bridge error)
  | Ok parsed ->
      let diagnostics =
        V2.check_typed ~purpose:(Some Cabol_kernel.Script_context.Spending)
          ~filename:path ~source parsed.typed
      in
      if Cabol_backend.Diagnostic.has_error diagnostics then
        Error
          (String.concat "\n"
             (List.map Cabol_backend.Diagnostic.to_string diagnostics))
      else
        let* specialization, action_tags =
          extract_specialization parsed.typed
        in
        Ok { path; source; typed = parsed.typed; specialization; action_tags }

let build ?(path = "<canonical-recovery-vault>") specialization =
  let* source = canonical_source specialization in
  let* plan = checked_plan ~path source in
  if specializations_agree plan.specialization specialization then Ok plan
  else Error "FC05 specialization did not round-trip through the current v2 route"

let format plan =
  match V2.parse ~filename:plan.path plan.source with
  | Ok parsed -> Ok (V2.pretty parsed.surface)
  | Error error -> Error (error_of_bridge error)

let locs_of_backend ~output_file backend =
  match backend.Arts.source_map_v3 with
  | None ->
      { Backend_input.loc_map = []; use_locs = []; use_site_names = [];
        output_file }
  | Some source_map ->
      (match Source_map.decode ~empty_policy:Source_map.Allow_empty source_map with
       | Error _ ->
           { Backend_input.loc_map = []; use_locs = []; use_site_names = [];
             output_file }
       | Ok decoded ->
           let loc_map =
             List.map
               (fun (mapping : Source_map.named_mapping) ->
                 (mapping.name,
                  { Cabol_common.Ast.filename = mapping.source;
                    line_start = mapping.original_line + 1;
                    line_end = mapping.original_line + 1;
                    col_start = mapping.original_column;
                    col_end = mapping.original_column + 1 }))
               decoded.named_mappings
           in
           { Backend_input.loc_map; use_locs = loc_map;
             use_site_names = decoded.mapped_names; output_file })

let compile ?output_file plan =
  let* rebuilt = checked_plan ~path:plan.path plan.source in
  if not (P.equal_v2_semantic rebuilt.typed plan.typed)
     || rebuilt.specialization <> plan.specialization
     || rebuilt.action_tags <> plan.action_tags
  then Error "FC05 retained source content no longer matches the checked plan"
  else
    let outcome =
      V2.compile_source ~purpose:(Some Cabol_kernel.Script_context.Spending)
        ~filename:plan.path ?output_file plan.source
    in
    match outcome.Compile.artifacts with
    | None ->
        Error
          (String.concat "\n"
             (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics))
    | Some backend ->
        let output_file =
          Option.value output_file ~default:(plan.path ^ ".uplc")
        in
        let source_map_locs = locs_of_backend ~output_file backend in
        Ok
          { plan = rebuilt;
            artifact =
              { backend;
                pretty_uplc_bytes = String.length backend.uplc_text;
                compact_uplc_bytes =
                  Option.map String.length backend.uplc_compact_text;
                source_map_locs;
                source_map_bytes =
                  Option.value ~default:0
                    (Option.map String.length backend.source_map_v3);
                fingerprint = backend.build_fingerprint } }

let compile_source ?(path = "<canonical-recovery-vault>") specialization =
  let* plan = build ~path specialization in
  compile plan

let compile_checked_source ?(path = "<canonical-recovery-vault>") source =
  let* plan = checked_plan ~path source in
  compile plan

let evaluate_artifact artifact data =
  Eval.evaluate_validator_with_data artifact.backend data

let evaluate compiled data = evaluate_artifact compiled.artifact data

let normalize_source filename =
  let rec loop value =
    if String.length value >= 2 && String.sub value 0 2 = "./" then
      loop (String.sub value 2 (String.length value - 2))
    else value
  in
  loop filename

let mapped_site mapping stable_name loc =
  String.equal mapping.Source_map.name stable_name
  && String.equal (normalize_source mapping.source)
       (normalize_source loc.Cabol_common.Ast.filename)
  && mapping.original_line = loc.line_start - 1
  && mapping.original_column = loc.col_start

let classify_source_map source_map candidates =
  match Source_map.decode ~empty_policy:Source_map.Require_nonempty source_map with
  | Error error ->
      Error
        ("FC05 artifact source map is invalid: "
        ^ Source_map.error_to_string error)
  | Ok decoded ->
      Ok
        (List.map
           (fun (stable_name, loc) ->
             { stable_name; loc;
               status =
                 if List.exists
                      (fun mapping -> mapped_site mapping stable_name loc)
                      decoded.named_mappings
                 then Mapped
                 else Retained_but_unemitted })
           candidates)

module For_test = struct
  let source_map_evidence = classify_source_map
end

let source_map_evidence artifact =
  match artifact.backend.source_map_v3 with
  | None -> Error "FC05 artifact has no source map"
  | Some source_map ->
      let candidates = artifact.source_map_locs.loc_map in
      classify_source_map source_map candidates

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
    [ ("(constr ", "(Constr "); ("(map ", "(Map ");
      ("(list ", "(List "); ("(i ", "(I "); ("(b ", "(B ") ]

let measure_artifact ?command ?timeout_seconds artifact ~claim_data
    ~cancel_data =
  let flat_bytes, double_cbor_bytes =
    match
      Measurement.flat_encode ?command ?timeout_seconds artifact.backend.uplc_text
    with
    | Error reason ->
        let reason = nonempty_reason "flat serialization" reason in
        (Unavailable_bytes reason,
         Unavailable_bytes
           (nonempty_reason "double-CBOR serialization" reason))
    | Ok flat ->
        let wrapped_hex = Cabol_common.Cip57.double_cbor_wrap_hex flat in
        let double_cbor_bytes =
          if String.length wrapped_hex mod 2 = 0 then
            Measured_bytes (String.length wrapped_hex / 2)
          else
            Unavailable_bytes
              "double-CBOR serialization unavailable; wrapper returned odd-length hex"
        in
        Measured_bytes (Bytes.length flat), double_cbor_bytes
  in
  let cost label data =
    let unavailable reason = Unavailable_cost (nonempty_reason label reason) in
    match evaluate_artifact artifact data with
    | Eval.Success (Eval.VConst U.Unit) ->
        (match
           Measurement.cost_with_data ?command ?timeout_seconds
             ~data:(pluc_data_argument data) artifact.backend.uplc_text
         with
         | Measurement.Measured_cost { cpu; memory } ->
             Measured_cost { cpu; memory }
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
