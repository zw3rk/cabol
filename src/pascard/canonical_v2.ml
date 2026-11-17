(* CONTRACT-SPECIFIC MODULE (adv0821 S3 fence — do not generalize).

   The V2 surface here admits exactly the canonical flagship shapes — the
   FC01 claim, the FC03 threshold, and the FC05 recovery vault — checked
   against strict token-walk alignments over those fixed sources. It is a
   recognizer for those [flagship] shapes plus their typed lowering, not a
   general PasCard compiler; the public route is grammar-first via
   [Product_compile.compile_source]. *)

module S = Surface_ast
module P = Pascore
module F = Cabol_backend.Residual_sc_fragment
module E = Cabol_backend.Enrolled_sc_fragment
module B = Cabol_backend
open Cabol_backend

let ( let* ) = Result.bind

type flagship = Fc01 | Fc03

type parsed = {
  surface : S.v2_program;
  typed : P.v2_program;
  warnings : S.diagnostic list;
}

let parse ?(filename = "<input>") source =
  let* bridged = Surface_bridge.of_v2_bridged ~filename source in
  match
    Surface_resolve.resolve_v2_with_set_expr_spans
      ~set_expr_spans:bridged.set_expr_spans bridged.program
  with
  | Ok (typed, warnings) -> Ok { surface = bridged.program; typed; warnings }
  | Error diagnostics -> Error (Surface_bridge.Diagnostics diagnostics)

let scalar_type_name = function
  | S.Integer -> "Integer"
  | S.Boolean -> "Boolean"
  | S.PaymentKeyHash -> "PaymentKeyHash"
  | S.Lovelace -> "Lovelace"
  | S.PosixTime -> "PosixTime"
  | S.ScriptContext -> "ScriptContext"

let type_ref_name = function
  | S.Scalar scalar -> scalar_type_name scalar
  | S.Named ident -> ident.S.spelling

let rec expr_text = function
  | S.Integer_literal { value; _ } -> Z.to_string value
  | S.Payment_key_hash_literal { value; _ } -> value
  | S.Boolean_literal { value; _ } -> if value then "true" else "false"
  | S.Lovelace_literal { value; _ } -> Z.to_string value
  | S.Posix_time_literal { value; _ } -> Z.to_string value
  | S.Identifier ident -> ident.S.spelling
  | S.Context_redeemer { context; projection; action_type; _ } ->
      context.S.spelling ^ "." ^ projection.S.spelling ^ "." ^ action_type.S.spelling
  | S.String_literal { value; _ } -> value
  | S.Datum_field_ref { record; field; _ } ->
      record.S.spelling ^ ".Datum." ^ field.S.spelling
  | S.Redeemer_int_field { context; index; _ } ->
      context.S.spelling ^ ".Redeemer.IntField(" ^ Z.to_string index ^ ")"
  | S.Redeemer_bytes_field { context; index; _ } ->
      context.S.spelling ^ ".Redeemer.BytesField(" ^ Z.to_string index ^ ")"
  | S.Redeemer_tag { context; _ } ->
      context.S.spelling ^ ".Redeemer.Tag"
  | S.Own_hash_ref { context; _ } -> context.S.spelling ^ ".OwnHash"
  | S.Reward_cred_ref { context; _ } ->
      context.S.spelling ^ ".RewardCred"
  | S.Arith { op; lhs; rhs; _ } ->
      let op_spelling =
        match op with S.Mul -> "*" | S.Div -> "div" | S.Mod -> "mod"
      in
      "(" ^ expr_text lhs ^ " " ^ op_spelling ^ " " ^ expr_text rhs ^ ")"
  | S.Output_datum_tag { context; output; _ } ->
      context.S.spelling ^ ".Tx.OutputDatum(" ^ Z.to_string output ^ ").Tag"
  | S.Output_datum_int_field { context; output; field; _ } ->
      context.S.spelling ^ ".Tx.OutputDatum(" ^ Z.to_string output
      ^ ").IntField(" ^ Z.to_string field ^ ")"
  | S.Output_datum_bytes_field { context; output; field; _ } ->
      context.S.spelling ^ ".Tx.OutputDatum(" ^ Z.to_string output
      ^ ").BytesField(" ^ Z.to_string field ^ ")"

let path3 context tx field =
  context.S.spelling ^ "." ^ tx.S.spelling ^ "." ^ field.S.spelling

let path2 context tx field =
  context.S.spelling ^ "." ^ tx.S.spelling ^ "." ^ field

let requirement_text = function
  | S.V2_signed_by { context; tx; signer; _ } ->
      path2 context tx "SignedBy" ^ "(" ^ expr_text signer ^ ")"
  | S.V2_validity_starts_at_or_after { context; validity; deadline; _ } ->
      context.S.spelling ^ "." ^ validity.S.spelling ^ ".StartsAtOrAfter(" ^ expr_text deadline ^ ")"
  | S.V2_validity_starts_after { context; validity; deadline; _ } ->
      context.S.spelling ^ "." ^ validity.S.spelling ^ ".StartsAfter(" ^ expr_text deadline ^ ")"
  | S.V2_validity_ends_before { context; validity; bound; _ } ->
      context.S.spelling ^ "." ^ validity.S.spelling ^ ".EndsBefore(" ^ expr_text bound ^ ")"
  | S.V2_validity_ends_at_or_before { context; validity; bound; _ } ->
      context.S.spelling ^ "." ^ validity.S.spelling ^ ".EndsAtOrBefore(" ^ expr_text bound ^ ")"
  | S.V2_value_paid_to_at_least { context; tx; beneficiary; amount; _ } ->
      path2 context tx "ValuePaidToAtLeast" ^ "(" ^ expr_text beneficiary
      ^ ", " ^ expr_text amount ^ ")"
  | S.V2_unique_count_at_least
      { context; tx; signatories; runtime_bound; set_name; threshold; _ } ->
      let bound_text =
        match runtime_bound with
        | None -> ""
        | Some n -> " bounded " ^ Z.to_string n
      in
      Printf.sprintf "CountUnique(%s%s in %s) >= %s"
        (path3 context tx signatories) bound_text
        set_name.S.spelling (Z.to_string threshold)
  | S.V2_validity_datum_deadline { context; validity; _ } ->
      context.S.spelling ^ "." ^ validity.S.spelling ^ ".StartsAtOrAfter(Datum.deadline)"
  | S.V2_redeemer_message { context; redeemer; message; _ } ->
      context.S.spelling ^ "." ^ redeemer.S.spelling ^ ".Message(" ^ expr_text message ^ ")"
  | S.V2_redeemer_sha256 { context; redeemer; digest; _ } ->
      context.S.spelling ^ "." ^ redeemer.S.spelling ^ ".Sha256(" ^ expr_text digest ^ ")"
  | S.V2_authority_spent { context; tx; tx_id; index; _ } ->
      path2 context tx "AuthoritySpent" ^ "(" ^ expr_text tx_id ^ ", " ^ Z.to_string index ^ ")"
  | S.V2_mints_exactly_one { context; tx; _ } ->
      path2 context tx "MintsExactlyOne()"
  | S.V2_output_pays_asset_at_least
      { context; tx; party; symbol; token; quantity; _ } ->
      path2 context tx "OutputPaysAssetAtLeast" ^ "(" ^ expr_text party ^ ", "
      ^ expr_text symbol ^ ", " ^ expr_text token ^ ", " ^ expr_text quantity
      ^ ")"
  | S.V2_asset_paid_to_at_least
      { context; tx; party; symbol; token; bound; _ } ->
      path2 context tx "AssetPaidToAtLeast" ^ "(" ^ expr_text party ^ ", "
      ^ expr_text symbol ^ ", " ^ expr_text token ^ ", " ^ expr_text bound
      ^ ")"
  | S.V2_output_pays_lovelace_at_least { context; tx; party; lovelace; _ } ->
      path2 context tx "OutputPaysLovelaceAtLeast" ^ "(" ^ expr_text party
      ^ ", " ^ expr_text lovelace ^ ")"
  | S.V2_mints_asset_at_least { context; tx; symbol; token; bound; _ } ->
      path2 context tx "MintsAssetAtLeast" ^ "(" ^ expr_text symbol ^ ", "
      ^ expr_text token ^ ", " ^ expr_text bound ^ ")"
  | S.V2_mints_asset_exactly { context; tx; symbol; token; quantity; _ } ->
      path2 context tx "MintsAssetExactly" ^ "(" ^ expr_text symbol ^ ", "
      ^ expr_text token ^ ", " ^ expr_text quantity ^ ")"
  | S.V2_spends_asset_at_least { context; tx; symbol; token; bound; _ } ->
      path2 context tx "SpendsAssetAtLeast" ^ "(" ^ expr_text symbol ^ ", "
      ^ expr_text token ^ ", " ^ expr_text bound ^ ")"
  | S.V2_own_hash_is { context; expected; _ } ->
      context.S.spelling ^ ".OwnHashIs(" ^ expr_text expected ^ ")"
  | S.V2_reward_cred_is { context; expected; _ } ->
      context.S.spelling ^ ".RewardCredIs(" ^ expr_text expected ^ ")"
  | S.V2_reward_cred_is_pub_key { context; _ } ->
      context.S.spelling ^ ".RewardCredIsPubKey()"
  | S.V2_withdraws_from { context; tx; cred; _ } ->
      path2 context tx "WithdrawsFrom" ^ "(" ^ expr_text cred ^ ")"
  | S.V2_withdraws_at_least { context; tx; cred; minimum; _ } ->
      path2 context tx "WithdrawsAtLeast" ^ "(" ^ expr_text cred ^ ", "
      ^ expr_text minimum ^ ")"
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): governance boundary
     spans. *)
  | S.V2_cert_kind_is { context; kind; _ } ->
      context.S.spelling ^ ".CertKindIs(" ^ kind.S.spelling ^ ")"
  | S.V2_cert_cred_is { context; expected; _ } ->
      context.S.spelling ^ ".CertCredIs(" ^ expr_text expected ^ ")"
  | S.V2_voter_kind_is { context; kind; _ } ->
      context.S.spelling ^ ".VoterKindIs(" ^ kind.S.spelling ^ ")"
  | S.V2_voter_cred_is { context; expected; _ } ->
      context.S.spelling ^ ".VoterCredIs(" ^ expr_text expected ^ ")"
  | S.V2_proposal_action_is { context; kind; _ } ->
      context.S.spelling ^ ".ProposalActionIs(" ^ kind.S.spelling ^ ")"
  | S.V2_proposal_deposit_at_least { context; minimum; _ } ->
      context.S.spelling ^ ".ProposalDepositAtLeast(" ^ expr_text minimum
      ^ ")"

let pretty (program : S.v2_program) =
  let type_lines =
    List.map
      (fun (decl : S.v2_set_decl) ->
        Printf.sprintf "type %s = set of %s max %s;"
          decl.S.name.S.spelling (type_ref_name decl.S.element)
          (Z.to_string decl.S.capacity))
      program.S.sets
  in
  let record_lines =
    List.map
      (fun (decl : S.v2_record_decl) ->
        let fields =
          String.concat " "
            (List.map
               (fun (field : S.v2_record_field) ->
                 Printf.sprintf "%s: %s;" field.S.field_name.S.spelling
                   (type_ref_name field.S.typ))
               decl.S.fields)
        in
        Printf.sprintf "type %s record %s end;" decl.S.name.S.spelling fields)
      program.S.records
  in
  let action_lines =
    List.map
      (fun (decl : S.v2_action_decl) ->
        Printf.sprintf "type %s = (%s);" decl.S.name.S.spelling
          (String.concat ", "
             (List.map (fun (constructor : S.ident) -> constructor.S.spelling)
                decl.S.constructors)))
      program.S.actions
  in
  let set_type_keys =
    List.map
      (fun (decl : S.v2_set_decl) ->
        String.lowercase_ascii decl.S.name.S.spelling)
      program.S.sets
  in
  let is_declared_set_type = function
    | S.Named name ->
        List.mem (String.lowercase_ascii name.S.spelling) set_type_keys
    | _ -> false
  in
  let const_lines =
    List.map
      (fun (decl : S.v2_const_decl) ->
        if is_declared_set_type decl.S.typ then
          Printf.sprintf "const %s: %s = set(%s);" decl.S.name.S.spelling
            (type_ref_name decl.S.typ)
            (String.concat ", " (List.map expr_text decl.S.elements))
        else
          let initializer_text =
            match decl.S.elements with
            | [ S.String_literal { value; _ } ] ->
                Printf.sprintf "\"%s\"" value
            | [ value ] -> expr_text value
            | _ ->
                String.concat ", " (List.map expr_text decl.S.elements)
          in
          Printf.sprintf "const %s: %s = %s;" decl.S.name.S.spelling
            (type_ref_name decl.S.typ) initializer_text)
      program.S.constants
  in
  let rec statement_lines indent = function
    | S.V2_accept _ -> [ indent ^ "accept" ]
    | S.V2_require { requirement; _ } ->
        [ indent ^ "require " ^ requirement_text requirement ^ ";" ]
    | S.V2_call { name; _ } -> [ indent ^ "call " ^ name.S.spelling ]
    | S.V2_case { scrutinee; arms; _ } ->
        let case_head =
          match scrutinee with
          | S.Context_redeemer { context; projection; _ } ->
              indent ^ "case " ^ context.S.spelling ^ "."
              ^ projection.S.spelling ^ " of"
          | _ -> indent ^ "case <invalid> of"
        in
        let arm_lines arm_index (arm : S.v2_case_arm) =
          let suffix = if arm_index = List.length arms - 1 then "" else ";" in
          [ indent ^ arm.S.label.S.spelling ^ ": begin" ]
          @ List.concat_map (statement_lines (indent ^ "  ")) arm.S.body
          @ [ indent ^ "end" ^ suffix ]
        in
        [ case_head ]
        @ List.concat (List.mapi (fun index arm -> arm_lines index arm) arms)
        @ [ indent ^ "end" ]
  in
  let function_lines =
    List.concat_map
      (fun (fn : S.v2_function_decl) ->
        [ Printf.sprintf "function %s" fn.S.name.S.spelling; "begin" ]
        @ List.concat_map (statement_lines "  ") fn.S.body
        @ [ "end-function" ])
      program.S.functions
  in
  let body_lines = List.concat_map (statement_lines "  ") program.S.body in
  String.concat "\n"
    ([ Printf.sprintf "program %s;" program.S.name.S.spelling;
       "params " ^ String.concat ", "
         (List.map (fun (p : S.parameter) -> p.S.name.S.spelling)
            program.S.parameters) ]
     @ type_lines @ record_lines @ action_lines @ const_lines @ function_lines
     @ [ "begin" ] @ body_lines
     @ [ "end." ])

let diagnostic_loc_of_span (span : S.span) : B.Diagnostic.loc =
  { filename = span.S.filename;
    line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line;
    col_start = span.S.start_pos.column;
    col_end = span.S.end_pos.column }

let fragment_loc_of_span (span : S.span) : Cabol_common.Ast.loc =
  { filename = span.S.filename; line_start = span.S.start_pos.line;
    line_end = span.S.end_pos.line; col_start = span.S.start_pos.column;
    col_end = span.S.end_pos.column }

let site stable_name span : F.site =
  { stable_name; loc = fragment_loc_of_span span }

let failure code message : B.Compile.compile_outcome =
  { artifacts = None;
    diagnostics =
      [ B.Diagnostic.error ~code ~message ~origin:B.Diagnostic.Lowering
          ~language_id:"pascard" () ] }

let failure_of_surface_error (error : Surface_bridge.error) : B.Compile.compile_outcome =
  match error with
  | Surface_bridge.Diagnostics diagnostics ->
      { artifacts = None;
        diagnostics =
          List.map
            (fun (diagnostic : S.diagnostic) ->
              let notes =
                match diagnostic.S.related with
                | None -> []
                | Some span ->
                    let s = span.S.start_pos in
                    let e = span.S.end_pos in
                    (* Deterministic full related declaration span for the
                       public backend note channel (start and end). *)
                    [ Printf.sprintf "related %s:%d:%d-%d:%d" span.S.filename
                        s.line s.column e.line e.column ]
              in
              B.Diagnostic.error ~code:diagnostic.S.code
                ~message:diagnostic.S.message
                ~primary:(diagnostic_loc_of_span diagnostic.S.primary)
                ~notes ~origin:B.Diagnostic.Typing ~language_id:"pascard" ())
            diagnostics }
  | Surface_bridge.Parse_error { filename; message } ->
      {
        artifacts = None;
        diagnostics =
          [
            B.Diagnostic.error ~code:"PASC-P5-E010"
              ~message:(filename ^ ": " ^ message)
              ~primary:
                {
                  B.Diagnostic.filename =
                    (if String.trim filename = "" then "<input>" else filename);
                  line_start = 1;
                  line_end = 1;
                  col_start = 1;
                  col_end = 2;
                }
              ~origin:B.Diagnostic.Parser ~language_id:"pascard" ();
          ];
      }

(** Surface warnings as backend [Warning] diagnostics (P1 diagnostics
    lane, 2026-11-03; FAM-2 2026-11-03 leaves the channel empty — no
    warning producer remains). Same span/note rendering as the refusal
    channel above, but [Warning] severity so outcomes still carry artifacts
    and [Diagnostic.has_error] stays false. *)
let warnings_of_surface_diagnostics (warnings : S.diagnostic list) :
    B.Diagnostic.t list =
  List.map
    (fun (diagnostic : S.diagnostic) ->
      let notes =
        match diagnostic.S.related with
        | None -> []
        | Some span ->
            let s = span.S.start_pos in
            let e = span.S.end_pos in
            [ Printf.sprintf "related %s:%d:%d-%d:%d" span.S.filename s.line
                s.column e.line e.column ]
      in
      B.Diagnostic.warning ~code:diagnostic.S.code
        ~message:diagnostic.S.message
        ~primary:(diagnostic_loc_of_span diagnostic.S.primary)
        ~notes ~origin:B.Diagnostic.Typing ~language_id:"pascard" ())
    warnings

let flagship (program : P.v2_program) =
  match program.P.body with
  | [ P.V2_require (P.V2_unique_count_at_least _, _); P.V2_accept _ ] -> Ok Fc03
  | stmts -> (
      (* FC01 typed authority is the predicate *set* (signer + validity +
         paid), not source order — any permutation of the three requires
         followed by accept is the flagship shape. *)
      match List.rev stmts with
      | P.V2_accept _ :: requires -> (
          let requires = List.rev requires in
          let signed =
            List.find_map
              (function
                | P.V2_require (P.V2_signed_by _ as p, _) -> Some p
                | _ -> None)
              requires
          in
          let validity =
            List.find_map
              (function
                | P.V2_require (P.V2_validity_starts_at_or_after _ as p, _) ->
                    Some p
                | _ -> None)
              requires
          in
          let paid =
            List.find_map
              (function
                | P.V2_require (P.V2_value_paid_to_at_least _ as p, _) -> Some p
                | _ -> None)
              requires
          in
          match (signed, validity, paid, List.length requires) with
          | Some _, Some _, Some _, 3 -> Ok Fc01
          | _ -> Error "wrong canonical v2 statement shape")
      | _ -> Error "wrong canonical v2 statement shape")

let fc01_predicates body =
  match List.rev body with
  | P.V2_accept _ :: requires ->
      let requires = List.rev requires in
      let validity =
        List.find_map
          (function
            | P.V2_require
                (P.V2_validity_starts_at_or_after
                   { context; deadline = P.Int_lit deadline; span }, _) ->
                Some (context, deadline, span)
            | _ -> None)
          requires
      in
      let paid =
        List.find_map
          (function
            | P.V2_require
                (P.V2_value_paid_to_at_least
                   { context;
                     beneficiary = P.Bytes_lit (beneficiary, beneficiary_span);
                     amount = P.Int_lit amount; span }, _) ->
                Some (context, beneficiary, amount, span, beneficiary_span)
            | _ -> None)
          requires
      in
      let signed =
        List.find_map
          (function
            | P.V2_require
                (P.V2_signed_by
                   { context; signer = P.Bytes_lit (signer, use_span); span },
                 _) ->
                Some (context, signer, span, use_span)
            | _ -> None)
          requires
      in
      (match (signed, validity, paid) with
      | Some signed, Some validity, Some paid -> Some (signed, validity, paid)
      | _ -> None)
  | _ -> None

let finite_int ~code ~label span value =
  if Z.fits_int value then Ok (Z.to_int value)
  else
    Error
      { F.code = code;
        message =
          Printf.sprintf "%s at %s:%d:%d is outside the finite backend integer range"
            label span.S.filename span.S.start_pos.line span.S.start_pos.column }

let valid_identifier value =
  let is_first c =
    (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'
  in
  let is_rest c = is_first c || (c >= '0' && c <= '9') || c = '-' in
  String.length value > 0 && is_first value.[0]
  && String.for_all is_rest value

(** Resolved PaymentKeyHash chain values are 28 decoded bytes; teaching
    identifiers remain short spellings. Do not run [valid_identifier] on
    decoded bytes after scalar resolution. *)
let is_decoded_payment_key_hash value = String.length value = 28

let acceptable_pkh_operand value =
  is_decoded_payment_key_hash value || valid_identifier value

(* Keep this policy identical to Surface_resolve: nominal identifiers are
   looked up with ASCII case-folding, while their original spellings remain
   stored for provenance and strict identity checks. *)
let same_normalized_nominal_identifier left right =
  String.equal (String.lowercase_ascii left) (String.lowercase_ascii right)

let fc05_error code message : (('a), F.error) result =
  Error { F.code; message }

let finite_nonnegative_int ~code ~label span value =
  if Z.sign value < 0 then
    fc05_error code
      (Printf.sprintf "%s at %s:%d:%d must be non-negative" label
         span.S.filename span.S.start_pos.line span.S.start_pos.column)
  else finite_int ~code ~label span value

let same_context (expected : P.binding) (actual : P.binding) =
  actual.P.id = expected.P.id
  && String.equal actual.P.spelling expected.P.spelling
  && actual.P.typ = expected.P.typ
  && actual.P.immutable
  && actual.P.declaration_span = expected.P.declaration_span

type fc05_entry = {
  context : P.binding;
  context_span : S.span;
  projection_span : S.span;
  action_type : P.nominal;
  span : S.span;
}

type fc05_plan = {
  context : P.binding;
  entry : fc05_entry;
  case_span : S.span;
  claim_constructor : P.v2_action_constructor;
  cancel_constructor : P.v2_action_constructor;
  claim_tag : int;
  cancel_tag : int;
  beneficiary : string;
  custodian : string;
  deadline : int;
  minimum_payout : int;
  claim_signer_span : S.span;
  claim_validity_span : S.span;
  claim_paid_span : S.span;
  claim_beneficiary_span : S.span;
  claim_terminal_span : S.span;
  cancel_signer_span : S.span;
  cancel_terminal_span : S.span;
}

let same_nominal (left : P.nominal) (right : P.nominal) =
  left.P.id = right.P.id
  && String.equal left.P.spelling right.P.spelling
  && left.P.kind = right.P.kind
  && left.P.span = right.P.span

let canonical_action_owner (action : P.v2_action) : P.nominal =
  { P.id = action.P.id; spelling = action.P.spelling; kind = P.Enum;
    span = action.P.span }

let action_owner (action : P.v2_action) =
  match action.P.constructors with
  | constructor :: _ -> Some constructor.P.owner
  | [] -> None

let same_action_owner (action : P.v2_action) (owner : P.nominal) =
  match action_owner action with
  | Some expected -> same_nominal expected owner
  | None -> false

let same_v2_constructor (left : P.v2_action_constructor)
    (right : P.v2_action_constructor) =
  left.P.id = right.P.id
  && left.P.tag = right.P.tag
  && String.equal left.P.spelling right.P.spelling
  && left.P.span = right.P.span
  && same_nominal left.P.owner right.P.owner

let same_v2_action (left : P.v2_action) (right : P.v2_action) =
  left.P.id = right.P.id
  && String.equal left.P.spelling right.P.spelling
  && left.P.span = right.P.span
  && List.length left.P.constructors = List.length right.P.constructors
  && List.for_all2 same_v2_constructor left.P.constructors right.P.constructors

let validate_fc05_action (actions : P.v2_action list) =
  match actions with
  | [ action ] when same_normalized_nominal_identifier action.P.spelling
                     "RecoveryAction"
                     && action.P.id = 0
                     && List.length action.P.constructors = 2 ->
      let expected_owner = canonical_action_owner action in
      let labels =
        List.map
          (fun (constructor : P.v2_action_constructor) ->
            String.lowercase_ascii constructor.P.spelling)
          action.P.constructors
      in
      if (labels <> [ "claim"; "cancel" ]
          && labels <> [ "cancel"; "claim" ])
         || List.exists
              (fun (constructor : P.v2_action_constructor) ->
                not (same_nominal constructor.P.owner expected_owner))
              action.P.constructors then
        fc05_error "PASC-P5-E016"
          "FC05 RecoveryAction declaration has non-canonical constructor identity"
      else
        let invalid_index =
          List.find_opt
            (fun (index, (constructor : P.v2_action_constructor)) ->
              constructor.P.id <> index
              || constructor.P.tag <> index
              || not (same_action_owner action constructor.P.owner))
            (List.mapi (fun index constructor -> index, constructor)
               action.P.constructors)
        in
        (match invalid_index with
         | Some (index, _) ->
             fc05_error "PASC-P5-E016"
               (Printf.sprintf
                  "FC05 RecoveryAction constructor at declaration index %d has forged identity or tag"
                  index)
         | None -> Ok action)
  | [ action ] when not (same_normalized_nominal_identifier action.P.spelling
                           "RecoveryAction") ->
      fc05_error "PASC-P5-E016"
        "FC05 requires exactly one action declaration named RecoveryAction"
  | [ _ ] ->
      fc05_error "PASC-P5-E016"
        "FC05 RecoveryAction must declare exactly two constructors"
  | _ ->
      fc05_error "PASC-P5-E016"
        "FC05 requires exactly one action declaration named RecoveryAction"

let constructor_for_label action label =
  List.find_opt
    (fun (constructor : P.v2_action_constructor) ->
      same_normalized_nominal_identifier constructor.P.spelling label)
    action.P.constructors

(* Contract-context fail-closed (2026-09-13): [true] iff the program
   announces the FC05 vault skeleton — one immutable ScriptContext
   parameter, a single Context.Redeemer case over the admitted
   RecoveryAction (constructors exactly Claim/Cancel), exactly two arms and
   no default. Such programs belong to the FC05 gates; when those gates
   refuse them, the GEN-1 general case route must not rescue them into a
   vacuous accept-all residual. *)
let is_fc05_vault_skeleton (program : P.v2_program) : bool =
  match validate_fc05_action program.P.actions with
  | Error _ -> false
  | Ok _action -> (
      match program.P.parameters, program.P.body with
      | [ context ],
        [ P.V2_case
            { scrutinee = P.Context_redeemer { context = entry_context; _ };
              arms; default; _ } ] ->
          context.P.typ = P.Scalar P.ScriptContext
          && context.P.immutable
          && same_context context entry_context
          && default = []
          && List.length arms = 2
      | _ -> false)

let validate_fc05_typed (program : P.v2_program) =
  let* action = validate_fc05_action program.P.actions in
  let expected_owner = canonical_action_owner action in
  if program.P.sets <> [] || program.P.constants <> [] then
    fc05_error "PASC-P5-E012"
      "FC05 recovery action does not admit bounded-set declarations or constants"
  else
    match program.P.parameters, program.P.body with
    | [ context ],
      [ P.V2_case
          { scrutinee = P.Context_redeemer entry; action = case_action;
            arms; default; span = case_span } ] ->
        if not (String.equal (String.lowercase_ascii context.P.spelling) "context")
           || context.P.id <> 0
           || context.P.typ <> P.Scalar P.ScriptContext
           || not context.P.immutable then
          fc05_error "PASC-P5-E018"
            "FC05 case requires one immutable ScriptContext binding named Context"
        else if not (same_context context entry.context) then
          fc05_error "PASC-P5-E018"
            "FC05 Context.Redeemer projection is not tied to the immutable Context binding"
        else if not (same_nominal entry.action_type expected_owner) then
          fc05_error "PASC-P5-E018"
            "FC05 case scrutinee is not owned by the admitted RecoveryAction"
        else if not (same_v2_action case_action action) then
          fc05_error "PASC-P5-E018"
            "FC05 case action identity does not agree with RecoveryAction"
        else if default <> [] then
          fc05_error "PASC-P5-E020"
            "FC05 case must not contain a default or extra arm"
        else
          let* claim_constructor =
            match constructor_for_label action "Claim" with
            | Some constructor -> Ok constructor
            | None -> fc05_error "PASC-P5-E016" "FC05 Claim constructor is missing"
          in
          let* cancel_constructor =
            match constructor_for_label action "Cancel" with
            | Some constructor -> Ok constructor
            | None -> fc05_error "PASC-P5-E016" "FC05 Cancel constructor is missing"
          in
          if List.length arms <> 2 then
            fc05_error "PASC-P5-E016"
              "FC05 case must contain exactly the Claim and Cancel arms"
          else
            let arm_for (constructor : P.v2_action_constructor) =
              List.filter
                (fun (arm : P.v2_case_arm) ->
                  same_v2_constructor arm.P.constructor constructor)
                arms
            in
            (match arm_for claim_constructor, arm_for cancel_constructor with
               | [ claim ], [ cancel ] ->
                 let claim_result =
                   match claim.P.body with
                   | [ P.V2_require
                         (P.V2_signed_by
                            { context = claim_signer_context;
                              signer = P.Bytes_lit (signer, claim_signer_span);
                              span = _ },
                          _);
                       P.V2_require
                         (P.V2_validity_starts_at_or_after
                            { context = validity_context;
                              deadline = P.Int_lit deadline; span = _ },
                          claim_validity_span);
                       P.V2_require
                         (P.V2_value_paid_to_at_least
                            { context = paid_context;
                              beneficiary =
                                P.Bytes_lit (beneficiary, claim_beneficiary_span);
                              amount = P.Int_lit amount; span = _ },
                          claim_paid_span);
                       P.V2_accept claim_terminal_span ] ->
                       if not (same_context context claim_signer_context)
                               || not (same_context context validity_context)
                               || not (same_context context paid_context) then
                         fc05_error "PASC-P5-E018"
                           "FC05 Claim predicates are not tied to the immutable Context binding"
                       else if not (acceptable_pkh_operand signer)
                               || not (acceptable_pkh_operand beneficiary)
                               || not (String.equal signer beneficiary) then
                         fc05_error "PASC-P5-E019"
                           "FC05 Claim signer and paid beneficiary must be the same PaymentKeyHash literal"
                       else
                         let* deadline =
                           finite_nonnegative_int ~code:"PASC-P5-E009"
                             ~label:"deadline" claim_validity_span deadline
                         in
                         let* minimum_payout =
                           finite_nonnegative_int ~code:"PASC-P5-E009"
                             ~label:"minimum payout" claim_paid_span amount
                         in
                         Ok
                           (signer, deadline, minimum_payout,
                            claim_signer_span, claim_validity_span,
                            claim_paid_span, claim_beneficiary_span,
                            claim_terminal_span)
                   | _ ->
                       fc05_error "PASC-P5-E019"
                         "FC05 Claim arm must be SignedBy, StartsAtOrAfter, ValuePaidToAtLeast, accept"
                 in
                 let cancel_result =
                   match cancel.P.body with
                   | [ P.V2_require
                         (P.V2_signed_by
                            { context = cancel_context;
                              signer = P.Bytes_lit (signer, cancel_signer_span);
                              span = _ },
                          _);
                       P.V2_accept cancel_terminal_span ] ->
                       if not (same_context context cancel_context) then
                         fc05_error "PASC-P5-E018"
                           "FC05 Cancel predicate is not tied to the immutable Context binding"
                       else if not (acceptable_pkh_operand signer) then
                         fc05_error "PASC-P5-E019"
                           "FC05 Cancel signer must be a PaymentKeyHash literal"
                       else Ok (signer, cancel_signer_span, cancel_terminal_span)
                   | _ ->
                       fc05_error "PASC-P5-E019"
                         "FC05 Cancel arm must be SignedBy, accept"
                 in
                 let* beneficiary, deadline, minimum_payout,
                     claim_signer_span, claim_validity_span, claim_paid_span,
                     claim_beneficiary_span, claim_terminal_span = claim_result in
                 let* custodian, cancel_signer_span, cancel_terminal_span =
                   cancel_result
                 in
                 Ok
                   { context;
                     entry =
                       { context = entry.context;
                         context_span = entry.context_span;
                         projection_span = entry.projection_span;
                         action_type = entry.action_type; span = entry.span };
                     case_span; claim_constructor;
                     cancel_constructor; claim_tag = claim_constructor.P.tag;
                     cancel_tag = cancel_constructor.P.tag; beneficiary; custodian;
                     deadline; minimum_payout; claim_signer_span;
                     claim_validity_span; claim_paid_span; claim_beneficiary_span;
                     claim_terminal_span;
                     cancel_signer_span; cancel_terminal_span }
             | _ ->
                 fc05_error "PASC-P5-E021"
                   "FC05 case arms must contain exactly one canonical Claim and Cancel arm")
    | _ ->
        fc05_error "PASC-P5-E012"
          "FC05 typed program must contain exactly one Context.Redeemer case"

let build_fc05_fragment ~scope (plan : fc05_plan) =
  let fragment_result = function
    | Ok value -> Ok value
    | Error error -> Error error
  in
  let redeemer_projection_site =
    site "fc05.redeemer.projection" plan.entry.projection_span
  in
  fragment_result
    (F.with_decoded_context ~d2_checks:false ~purpose:F.Guard_spending ~scope
       ~context_var:plan.context.P.spelling
       ~decoder_use_site:redeemer_projection_site
       ~stable_projection_site:(Some redeemer_projection_site)
       ~reject:"pascard-v2: unknown recovery action"
       ~body:(fun context ->
         let* claim_done =
           F.unit_success ~scope
             ~site:(site "fc05.claim.terminal" plan.claim_terminal_span)
         in
         let* claim_paid =
           E.bounded_value_paid_to_at_least_in_context ~bounds:E.bounds ~context
             ~beneficiary_credential:(Bytes.of_string plan.beneficiary)
             ~minimum:plan.minimum_payout
             ~loop_site:(site "fc05.claim.paid.loop" plan.claim_paid_span)
             ~projection_site:(site "fc05.claim.paid.projection" plan.claim_paid_span)
             ~filter_site:(site "fc05.claim.paid.filter" plan.claim_beneficiary_span)
             ~sum_site:(site "fc05.claim.paid.sum" plan.claim_paid_span)
             ~threshold_site:(site "fc05.claim.paid.threshold" plan.claim_paid_span)
             ~overflow_site:(site "fc05.claim.paid.overflow" plan.claim_paid_span)
             ~reject:"pascard-v2: claim minimum payout not met"
             ~overflow_reject:"pascard-v2: too many paid outputs"
             ~success:claim_done
         in
         let* claim_valid =
           F.validity_starts_at_or_after_in_context ~context
             ~deadline:plan.deadline
             ~site:(site "fc05.claim.validity" plan.claim_validity_span)
             ~reject:"pascard-v2: claim validity starts too early"
             ~success:claim_paid
         in
         let* claim_fragment =
           E.signer_present_in_context ~d2_checks:false ~bounds:E.bounds ~context
             ~pkh:(Bytes.of_string plan.beneficiary)
             ~site:(site "fc05.claim.signer" plan.claim_signer_span)
             ~reject:"pascard-v2: claim beneficiary signer missing"
             ~success:claim_valid ()
         in
         let* cancel_done =
           F.unit_success ~scope
             ~site:(site "fc05.cancel.terminal" plan.cancel_terminal_span)
         in
         let* cancel_fragment =
           E.signer_present_in_context ~d2_checks:false ~bounds:E.bounds ~context
             ~pkh:(Bytes.of_string plan.custodian)
             ~site:(site "fc05.cancel.signer" plan.cancel_signer_span)
             ~reject:"pascard-v2: cancel custodian signer missing"
             ~success:cancel_done ()
         in
         if plan.claim_tag < plan.cancel_tag then
           F.dispatch_redeemer_int_in_context ~context
             ~first_tag:plan.claim_tag
             ~first_branch_site:(site "fc05.claim.label"
                                  plan.claim_constructor.P.span)
             ~first_branch:claim_fragment ~second_tag:plan.cancel_tag
             ~second_branch_site:(site "fc05.cancel.label"
                                    plan.cancel_constructor.P.span)
             ~second_branch:cancel_fragment
             ~dispatch_site:(site "fc05.case.dispatch" plan.case_span)
             ~reject:"pascard-v2: unknown recovery action"
         else
           F.dispatch_redeemer_int_in_context ~context
             ~first_tag:plan.cancel_tag
             ~first_branch_site:(site "fc05.cancel.label"
                                  plan.cancel_constructor.P.span)
             ~first_branch:cancel_fragment ~second_tag:plan.claim_tag
             ~second_branch_site:(site "fc05.claim.label"
                                    plan.claim_constructor.P.span)
             ~second_branch:claim_fragment
             ~dispatch_site:(site "fc05.case.dispatch" plan.case_span)
             ~reject:"pascard-v2: unknown recovery action"))

let validate_fc05_filename filename (plan : fc05_plan) =
  let spans =
    [ plan.context.P.declaration_span; plan.entry.context_span;
      plan.entry.projection_span; plan.entry.action_type.P.span; plan.entry.span;
      plan.case_span; plan.claim_constructor.P.span;
      plan.cancel_constructor.P.span; plan.claim_signer_span;
      plan.claim_validity_span; plan.claim_paid_span; plan.claim_beneficiary_span;
      plan.claim_terminal_span;
      plan.cancel_signer_span; plan.cancel_terminal_span ]
  in
  match List.find_opt (fun span -> not (String.equal span.S.filename filename)) spans with
  | None -> Ok ()
  | Some span ->
      fc05_error "PASC-P5-E018"
        (Printf.sprintf
           "FC05 typed source span uses %S but compile_typed input filename is %S"
           span.S.filename filename)

let nominal_type_spans = function
  | P.Scalar _ -> []
  | P.Nominal nominal -> [ nominal.P.span ]

let binding_spans (binding : P.binding) =
  [ binding.P.declaration_span ] @ nominal_type_spans binding.P.typ

let v2_expr_spans = function
  | P.Integer_literal (_, span)
  | P.Boolean_literal (_, span)
  | P.Payment_key_hash_literal (_, span)
  | P.Lovelace_literal (_, span)
  | P.Posix_time_literal (_, span) -> [ span ]
  | P.Variable (binding, span) ->
      binding_spans binding @ [ span ]
  | P.Context_redeemer
      { context; context_span; projection_span; action_type; span } ->
      binding_spans context
      @ [ context_span; projection_span; action_type.P.span; span ]

let v2_action_spans (action : P.v2_action) =
  action.P.span
  :: List.concat_map
       (fun (constructor : P.v2_action_constructor) ->
         [ constructor.P.span; constructor.P.owner.P.span ])
       action.P.constructors

let v2_predicate_spans = function
  | P.V2_signed_by { context; span; _ }
  | P.V2_validity_starts_at_or_after { context; span; _ }
  | P.V2_validity_starts_after { context; span; _ }
  | P.V2_validity_ends_before { context; span; _ }
  | P.V2_validity_ends_at_or_before { context; span; _ }
  | P.V2_value_paid_to_at_least { context; span; _ } ->
      binding_spans context @ [ span ]
  | P.V2_unique_count_at_least
      { context; set_value; span; runtime_bound_span; threshold_span; _ } ->
      binding_spans context
      @ [ set_value.P.span; set_value.P.typ.P.span; span ]
      @ Option.to_list runtime_bound_span
      @ [ threshold_span ]
  | P.V2_validity_datum_deadline { context; span; _ }
  | P.V2_redeemer_message { context; span; _ }
  | P.V2_redeemer_sha256 { context; span; _ }
  | P.V2_authority_spent { context; span; _ }
  | P.V2_mints_exactly_one { context; span; _ } ->
      binding_spans context @ [ span ]
  (* VP lane (gap-closure 2026-10-03): value/token predicate spans. *)
  | P.V2_output_pays_asset_at_least
      { context; party = P.Bytes_lit (_, use_span); span; _ } ->
      binding_spans context @ [ span; use_span ]
  | P.V2_output_pays_asset_at_least { context; span; _ } ->
      binding_spans context @ [ span ]
  | P.V2_asset_paid_to_at_least
      { context; party = P.Bytes_lit (_, use_span); span; _ } ->
      binding_spans context @ [ span; use_span ]
  | P.V2_asset_paid_to_at_least { context; span; _ } ->
      binding_spans context @ [ span ]
  | P.V2_output_pays_lovelace_at_least
      { context; party = P.Bytes_lit (_, use_span); span; _ } ->
      binding_spans context @ [ span; use_span ]
  | P.V2_output_pays_lovelace_at_least { context; span; _ } ->
      binding_spans context @ [ span ]
  | P.V2_mints_asset_at_least { context; span; _ }
  | P.V2_mints_asset_exactly { context; span; _ }
  | P.V2_spends_asset_at_least { context; span; _ } ->
      binding_spans context @ [ span ]
  (* I-P lane (gap-closure 2026-10-03): own-credential equality spans. *)
  | P.V2_own_hash_is { context; expected = P.Bytes_lit (_, use_span); span; _ }
    ->
      binding_spans context @ [ span; use_span ]
  | P.V2_own_hash_is { context; span; _ } ->
      binding_spans context @ [ span ]
  (* XR lane (gap-closure 2026-10-03): rewarding boundary spans. *)
  | P.V2_reward_cred_is { context; expected = P.Bytes_lit (_, use_span); span; _ }
    ->
      binding_spans context @ [ span; use_span ]
  | P.V2_reward_cred_is { context; span; _ } ->
      binding_spans context @ [ span ]
  | P.V2_reward_cred_is_pub_key { context; span; _ }
  | P.V2_withdraws_from { context; span; _ }
  | P.V2_withdraws_at_least { context; span; _ } ->
      binding_spans context @ [ span ]
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): governance boundary
     spans. *)
  | P.V2_cert_kind_is { context; span; _ }
  | P.V2_cert_cred_is { context; span; _ }
  | P.V2_voter_kind_is { context; span; _ }
  | P.V2_voter_cred_is { context; span; _ }
  | P.V2_proposal_action_is { context; span; _ }
  | P.V2_proposal_deposit_at_least { context; span; _ } ->
      binding_spans context @ [ span ]

let rec v2_statement_spans = function
  | P.V2_accept span -> [ span ]
  | P.V2_require (predicate, span) ->
      [ span ] @ v2_predicate_spans predicate
  | P.V2_case
      { scrutinee; action; arms; default; span } ->
      [ span ] @ v2_expr_spans scrutinee @ v2_action_spans action
      @ List.concat_map
          (fun (arm : P.v2_case_arm) ->
            [ arm.P.span; arm.P.constructor.P.span;
              arm.P.constructor.P.owner.P.span ]
            @ List.concat_map v2_statement_spans arm.P.body)
          arms
      @ List.concat_map v2_statement_spans default

let fc05_provenance (program : P.v2_program) =
  [ program.P.name_span; program.P.span ]
  @ List.concat_map binding_spans program.P.parameters
  @ List.concat_map v2_action_spans program.P.actions
  @ List.concat_map v2_statement_spans program.P.body

let fc05_plan_provenance (plan : fc05_plan) =
  [ plan.context.P.declaration_span; plan.entry.context_span;
    plan.entry.projection_span; plan.entry.action_type.P.span; plan.entry.span;
    plan.case_span; plan.claim_constructor.P.span;
    plan.claim_constructor.P.owner.P.span; plan.cancel_constructor.P.span;
    plan.cancel_constructor.P.owner.P.span; plan.claim_signer_span;
    plan.claim_validity_span; plan.claim_paid_span; plan.claim_beneficiary_span;
    plan.claim_terminal_span;
    plan.cancel_signer_span; plan.cancel_terminal_span ]

let validate_fc05_source_agreement ~filename ~source ~program ~plan =
  match parse ~filename source with
  | Error error ->
      fc05_error "PASC-P5-E018"
        (Printf.sprintf
           "FC05 compile_typed source could not be admitted from %S: %s"
           filename (Surface_bridge.error_to_string error))
  | Ok trusted ->
      let* trusted_plan = validate_fc05_typed trusted.typed in
      if not (P.equal_v2_semantic program trusted.typed) then
        fc05_error "PASC-P5-E018"
          "FC05 compile_typed typed program does not semantically agree with supplied source"
      else if fc05_provenance program <> fc05_provenance trusted.typed then
        fc05_error "PASC-P5-E018"
          "FC05 compile_typed provenance does not agree with supplied source positions"
      else if fc05_plan_provenance plan <> fc05_plan_provenance trusted_plan then
        fc05_error "PASC-P5-E018"
          "FC05 compile_typed mapped provenance does not agree with supplied source positions"
      else Ok ()

let is_fc05_case = function
  | [ P.V2_case _ ] -> true
  | _ -> false

(* Family Constr+datum plans: recognized from typed predicate shapes.
   Constructor tags stay constructor identity. Datum field spellings map to
   Constr indices from the declared record's field order; unknown names and
   a missing record are located family errors. *)

type family_shape_error =
  [ `Shape of F.error | `Refused of B.Diagnostic.t ]

let family_shape code message : ('a, family_shape_error) result =
  Error (`Shape { F.code; message })

let family_refused code span message : ('a, family_shape_error) result =
  Error
    (`Refused
       (B.Diagnostic.error ~code ~message
          ~primary:(diagnostic_loc_of_span span)
          ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ()))

let family_case_entry (program : P.v2_program) =
  match program.P.parameters, program.P.body, program.P.actions with
  | [ context ],
    [ P.V2_case
        { scrutinee =
            P.Context_redeemer
              { context = entry_context; projection_span; _ };
          action; arms; default; span = case_span } ],
    [ _ ] ->
      if context.P.typ <> P.Scalar P.ScriptContext || not context.P.immutable then
        family_shape "PASC-P5-E018"
          "family case requires one immutable ScriptContext parameter"
      else if not (same_context context entry_context) then
        family_shape "PASC-P5-E018"
          "family Context.Redeemer projection is not tied to the parameter"
      else if default <> [] then
        family_shape "PASC-P5-E020" "family case must not contain a default arm"
      else if List.length arms <> 2 then
        family_shape "PASC-P5-E016" "family case must contain exactly two arms"
      else Ok (context, projection_span, action, arms, case_span)
  | _ ->
      family_shape "PASC-P5-E012"
        "family typed program must contain exactly one Context.Redeemer case"

let record_field_index (record : P.v2_record) name =
  let key = String.lowercase_ascii name in
  let rec find index = function
    | [] -> None
    | (field : P.v2_record_field) :: rest ->
        if String.equal (String.lowercase_ascii field.P.name) key then Some index
        else find (index + 1) rest
  in
  find 0 record.P.fields

let record_datum_index ~span records name =
  match records with
  | [] ->
      family_refused "PASC-P5-E023" span
        (Printf.sprintf
           "Datum.%s used but no record is declared; declare a record for \
            datum fields"
           name)
  | _ :: _ :: _ ->
      family_refused "PASC-P5-E023" span
        (Printf.sprintf
           "Datum.%s used but more than one record is declared; declare \
            exactly one datum record"
           name)
  | [ record ] -> (
      match record_field_index record name with
      | Some index -> Ok index
      | None ->
          family_refused "PASC-P5-E023" span
            (Printf.sprintf "unknown datum field %S" name))

let program_datum_arity (program : P.v2_program) =
  match program.P.records with
  | [ record ] -> List.length record.P.fields
  | [] | _ :: _ :: _ -> 0

let family_fc05_of_typed (program : P.v2_program) :
    (Family_fc_residual.fc05_family_plan, family_shape_error) result =
  let* context, projection_span, _action, arms, case_span =
    family_case_entry program
  in
  let claim_arm =
    List.find_map
      (fun (arm : P.v2_case_arm) ->
        match arm.P.body with
        | [ P.V2_require
              (P.V2_signed_by
                 { signer = P.Bytes_datum signer_field; span = signer_pred; _ },
               claim_signer);
            P.V2_require (validity_pred, claim_second);
            P.V2_require
              (P.V2_value_paid_to_at_least
                 { beneficiary = P.Bytes_datum paid_field;
                   amount = P.Int_datum minimum_field;
                   span = paid_pred; _ },
               claim_third);
            P.V2_accept claim_terminal ] -> (
            match validity_pred with
            | P.V2_validity_starts_at_or_after
                { deadline = P.Int_datum deadline_field; span = deadline_pred; _ }
              ->
                Some
                  ( arm, signer_field, signer_pred, deadline_field,
                    deadline_pred, paid_field, paid_pred, minimum_field,
                    claim_signer, claim_second, claim_third, claim_terminal )
            | P.V2_validity_datum_deadline { span = deadline_pred; _ } ->
                Some
                  ( arm, signer_field, signer_pred, "deadline", deadline_pred,
                    paid_field, paid_pred, minimum_field, claim_signer,
                    claim_second, claim_third, claim_terminal )
            | _ -> None)
        | _ -> None)
      arms
  in
  let cancel_arm =
    List.find_map
      (fun (arm : P.v2_case_arm) ->
        match arm.P.body with
        | [ P.V2_require
              (P.V2_signed_by
                 { signer = P.Bytes_datum cancel_field; span = cancel_pred; _ },
               other_signer);
            P.V2_accept other_terminal ] ->
            Some (arm, cancel_field, cancel_pred, other_signer, other_terminal)
        | _ -> None)
      arms
  in
  match claim_arm, cancel_arm with
  | Some
      ( claim, signer_field, signer_pred, deadline_field, deadline_pred,
        paid_field, paid_pred, minimum_field, claim_signer, claim_second,
        claim_third, claim_terminal ),
    Some (cancel, cancel_field, cancel_pred, other_signer, other_terminal)
    when claim.P.constructor.P.id <> cancel.P.constructor.P.id ->
      let* claim_signer_index =
        record_datum_index ~span:signer_pred program.P.records signer_field
      in
      let* claim_deadline_index =
        record_datum_index ~span:deadline_pred program.P.records deadline_field
      in
      let* claim_paid_index =
        record_datum_index ~span:paid_pred program.P.records paid_field
      in
      let* claim_minimum_index =
        record_datum_index ~span:paid_pred program.P.records minimum_field
      in
      let* cancel_signer_index =
        record_datum_index ~span:cancel_pred program.P.records cancel_field
      in
      Ok
        { Family_fc_residual.context_name = context.P.spelling;
          claim_tag = claim.P.constructor.P.tag;
          cancel_tag = cancel.P.constructor.P.tag;
          claim_signer_index; claim_deadline_index; claim_paid_index;
          claim_minimum_index; cancel_signer_index;
          datum_arity = program_datum_arity program;
          spans =
            { case_span;
              claim_label = claim.P.constructor.P.span;
              cancel_or_refund_label = cancel.P.constructor.P.span;
              claim_signer; claim_second; claim_third = Some claim_third;
              claim_terminal; other_signer; other_validity = None;
              other_terminal; projection = projection_span } }
  | _ ->
      family_shape "PASC-P5-E019"
        "family FC05 requires datum-bound Claim (signer/validity/paid) and Cancel (signer) arms"

let family_fc06_of_typed (program : P.v2_program) :
    (Family_fc_residual.fc06_family_plan, family_shape_error) result =
  let* context, projection_span, _action, arms, case_span =
    family_case_entry program
  in
  let claim_arm =
    List.find_map
      (fun (arm : P.v2_case_arm) ->
        match arm.P.body with
        | [ P.V2_require
              (P.V2_redeemer_sha256
                 { digest = P.Bytes_datum hashlock_field; span = hashlock_pred; _ },
               claim_second);
            P.V2_require
              (P.V2_signed_by
                 { signer = P.Bytes_datum buyer_field; span = buyer_pred; _ },
               claim_signer);
            P.V2_accept claim_terminal ] ->
            Some
              ( arm, buyer_field, buyer_pred, hashlock_field, hashlock_pred,
                claim_signer, claim_second, claim_terminal )
        | _ -> None)
      arms
  in
  let refund_arm =
    List.find_map
      (fun (arm : P.v2_case_arm) ->
        match arm.P.body with
        | [ P.V2_require
              (P.V2_validity_starts_after
                 { deadline = P.Int_datum deadline_field; span = deadline_pred; _ },
               other_validity);
            P.V2_require
              (P.V2_signed_by
                 { signer = P.Bytes_datum seller_field; span = seller_pred; _ },
               other_signer);
            P.V2_accept other_terminal ] ->
            Some
              ( arm, seller_field, seller_pred, deadline_field, deadline_pred,
                other_signer, other_validity, other_terminal )
        | _ -> None)
      arms
  in
  match claim_arm, refund_arm with
  | Some
      ( claim, buyer_field, buyer_pred, hashlock_field, hashlock_pred,
        claim_signer, claim_second, claim_terminal ),
    Some
      ( refund, seller_field, seller_pred, deadline_field, deadline_pred,
        other_signer, other_validity, other_terminal )
    when claim.P.constructor.P.id <> refund.P.constructor.P.id ->
      let* claim_buyer_index =
        record_datum_index ~span:buyer_pred program.P.records buyer_field
      in
      let* claim_hashlock_index =
        record_datum_index ~span:hashlock_pred program.P.records hashlock_field
      in
      let* refund_seller_index =
        record_datum_index ~span:seller_pred program.P.records seller_field
      in
      let* refund_deadline_index =
        record_datum_index ~span:deadline_pred program.P.records deadline_field
      in
      Ok
        { Family_fc_residual.context_name = context.P.spelling;
          claim_tag = claim.P.constructor.P.tag;
          refund_tag = refund.P.constructor.P.tag;
          claim_buyer_index; claim_hashlock_index; refund_seller_index;
          refund_deadline_index;
          datum_arity = program_datum_arity program;
          spans =
            { case_span;
              claim_label = claim.P.constructor.P.span;
              cancel_or_refund_label = refund.P.constructor.P.span;
              claim_signer; claim_second; claim_third = None; claim_terminal;
              other_signer; other_validity = Some other_validity;
              other_terminal; projection = projection_span } }
  | _ ->
      family_shape "PASC-P5-E019"
        "family FC06 requires datum-bound Claim (sha256/signer) and Refund (StartsAfter/signer) arms"

type family_fragment_attempt =
  | Family_built of (F.fragment, F.error) result
  | Family_located of B.Diagnostic.t

let try_family_fragment ~scope (program : P.v2_program) :
    family_fragment_attempt option =
  match family_fc05_of_typed program with
  | Ok plan ->
      Some (Family_built (Family_fc_residual.build_fc05_fragment ~scope plan))
  | Error (`Refused diagnostic) -> Some (Family_located diagnostic)
  | Error (`Shape _) -> (
      match family_fc06_of_typed program with
      | Ok plan ->
          Some
            (Family_built (Family_fc_residual.build_fc06_fragment ~scope plan))
      | Error (`Refused diagnostic) -> Some (Family_located diagnostic)
      | Error (`Shape _) -> None)

(* M26/M56: single canonical call site — see v2_teaching_core.ml. *)
let hex_bytes = Cabol_common.Hex.decode

let case_site ~tag ~role (span : S.span) =
  site
    (Printf.sprintf "case.arm%d.%s.L%dC%d" tag role span.S.start_pos.line
       span.S.start_pos.column)
    span

let general_unsupported_error : F.error =
  { F.code = "PASC-P5-E022";
    message =
      "unsupported teaching lowering: this checked require combination has no \
       correct residual lowerer" }

let of_frag r = Result.map_error (fun e -> `Shape e) r

(** F2 (user decision 2026-11-03): the four sanctioned compositions lower
    on this shared canonical path. [~purpose] selects the script-purpose
    gate for context reads (spending arms vs minting arms). Mint legs lower
    only under a minting purpose and non-mint legs only under spending; the
    admission predicates enforce the split, and the leg constructors below
    assume it. *)
let wrap_general_require ~scope ~purpose ~context_var ~tag ~datum_index pred
    span success : (F.fragment, family_shape_error) result =
  match pred with
  | P.V2_signed_by { signer = P.Bytes_lit (pkh, use_span); _ } ->
      of_frag
        (E.signer_present ~d2_checks:false ~bounds:E.bounds
           ~overflow_site:(case_site ~tag ~role:"signer.overflow" span)
           ~overflow_reject:"pascard: too many signatories" ~scope ~context_var
           ~pkh:(Bytes.of_string pkh)
           ~site:(case_site ~tag ~role:"signer" use_span)
           ~reject:"pascard: required signer missing" ~success)
  | P.V2_signed_by { signer = P.Bytes_datum field; span = use_span; _ } ->
      let* index = datum_index ~span:use_span field in
      of_frag
        (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_bytes
           ~site:(case_site ~tag ~role:"signer.datum" use_span)
           ~reject:"pascard: datum signer unreadable"
           ~body:(fun pkh_var ->
             E.signer_present_bound ~d2_checks:false ~bounds:E.bounds
               ~overflow_site:(case_site ~tag ~role:"signer.overflow" span)
               ~overflow_reject:"pascard: too many signatories" ~scope
               ~context_var ~pkh_var
               ~site:(case_site ~tag ~role:"signer" use_span)
               ~reject:"pascard: required signer missing" ~success))
  | P.V2_validity_starts_at_or_after { deadline = P.Int_lit deadline; _ } ->
      let* deadline =
        of_frag
          (finite_int ~code:"PASC-P5-E009" ~label:"deadline" span deadline)
      in
      of_frag
        (F.validity_starts_at_or_after ~d2_checks:false ~scope ~context_var ~deadline
           ~site:(case_site ~tag ~role:"validity" span)
           ~reject:"pascard: validity lower bound not met" ~success)
  | P.V2_validity_starts_after { deadline = P.Int_lit deadline; _ } ->
      (* F2: strict twin of the sanctioned inclusive lit leg. The bound
         rejects; bound-plus-one accepts (strict tick law). *)
      let* deadline =
        of_frag
          (finite_int ~code:"PASC-P5-E009" ~label:"deadline" span deadline)
      in
      of_frag
        (F.validity_starts_after ~d2_checks:false ~scope ~context_var ~deadline
           ~site:(case_site ~tag ~role:"validity" span)
           ~reject:"pascard: validity lower bound not met" ~success)
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_datum field; span = use_span; _ } ->
      let* index = datum_index ~span:use_span field in
      of_frag
        (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_int
           ~site:(case_site ~tag ~role:"validity.datum" use_span)
           ~reject:"pascard: datum deadline unreadable"
           ~body:(fun deadline_var ->
             F.validity_starts_at_or_after_bound ~d2_checks:false ~scope ~context_var
               ~deadline_var
               ~site:(case_site ~tag ~role:"validity" span)
               ~reject:"pascard: validity lower bound not met" ~success))
  | P.V2_validity_starts_after
      { deadline = P.Int_datum field; span = use_span; _ } ->
      let* index = datum_index ~span:use_span field in
      of_frag
        (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_int
           ~site:(case_site ~tag ~role:"validity.datum" use_span)
           ~reject:"pascard: datum deadline unreadable"
           ~body:(fun deadline_var ->
             F.validity_starts_after_bound ~d2_checks:false ~scope ~context_var ~deadline_var
               ~site:(case_site ~tag ~role:"validity" span)
               ~reject:"pascard: validity lower bound not met" ~success))
  | P.V2_validity_datum_deadline { span = use_span; _ } ->
      let* index = datum_index ~span:use_span "deadline" in
      of_frag
        (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_int
           ~site:(case_site ~tag ~role:"datum-deadline" use_span)
           ~reject:"pascard: datum deadline unreadable"
           ~body:(fun deadline_var ->
             F.validity_starts_at_or_after_bound ~d2_checks:false ~scope ~context_var
               ~deadline_var
               ~site:(case_site ~tag ~role:"validity" span)
               ~reject:"pascard: validity lower bound is before the datum deadline"
               ~success))
  | P.V2_value_paid_to_at_least
      { beneficiary = P.Bytes_lit (beneficiary, beneficiary_span);
        amount = P.Int_lit amount; _ } ->
      let* minimum =
        of_frag
          (finite_int ~code:"PASC-P5-E009" ~label:"minimum amount" span amount)
      in
      of_frag
        (E.bounded_value_paid_to_at_least ~d2_checks:false ~bounds:E.bounds ~scope ~context_var
           ~beneficiary_credential:(Bytes.of_string beneficiary) ~minimum
           ~loop_site:(case_site ~tag ~role:"paid.loop" span)
           ~projection_site:(case_site ~tag ~role:"paid.projection" span)
           ~filter_site:(case_site ~tag ~role:"paid.filter" beneficiary_span)
           ~sum_site:(case_site ~tag ~role:"paid.sum" span)
           ~threshold_site:(case_site ~tag ~role:"paid.threshold" span)
           ~overflow_site:(case_site ~tag ~role:"paid.overflow" span)
           ~reject:"pascard: value paid below minimum"
           ~overflow_reject:"pascard: too many paid outputs" ~success)
  | P.V2_value_paid_to_at_least
      { beneficiary = P.Bytes_datum paid_field;
        amount = P.Int_datum min_field;
        span = paid_span; _ } ->
      let* paid_index = datum_index ~span:paid_span paid_field in
      let* min_index = datum_index ~span:paid_span min_field in
      of_frag
        (F.with_datum_field ~scope ~context_var ~index:paid_index
           ~element:F.Datum_bytes
           ~site:(case_site ~tag ~role:"paid.datum" paid_span)
           ~reject:"pascard: paid beneficiary unreadable"
           ~body:(fun paid_var ->
             F.with_datum_field ~scope ~context_var ~index:min_index
               ~element:F.Datum_int
               ~site:(case_site ~tag ~role:"paid.minimum.datum" paid_span)
               ~reject:"pascard: minimum unreadable"
               ~body:(fun min_var ->
                 E.bounded_value_paid_to_at_least_bound ~d2_checks:false ~bounds:E.bounds ~scope
                   ~context_var ~beneficiary_var:paid_var ~minimum_var:min_var
                   ~loop_site:(case_site ~tag ~role:"paid.loop" span)
                   ~projection_site:(case_site ~tag ~role:"paid.projection" span)
                   ~filter_site:(case_site ~tag ~role:"paid.filter" paid_span)
                   ~sum_site:(case_site ~tag ~role:"paid.sum" span)
                   ~threshold_site:(case_site ~tag ~role:"paid.threshold" span)
                   ~overflow_site:(case_site ~tag ~role:"paid.overflow" span)
                   ~reject:"pascard: value paid below minimum"
                   ~overflow_reject:"pascard: too many paid outputs" ~success)))
  | P.V2_redeemer_sha256 { digest = P.Bytes_lit (digest, _); _ } -> (
      match hex_bytes digest with
      | Some digest_bytes when Bytes.length digest_bytes = 32 ->
          of_frag
            (F.redeemer_hash_is ~scope ~context_var ~digest:digest_bytes
               ~site:(case_site ~tag ~role:"sha256" span)
               ~reject:"pascard: redeemer sha256 mismatch" ~success)
      | _ when String.length digest = 28 ->
          (* F2: a declared digest const resolves to decoded 28 bytes
             (PaymentKeyHash-typed consts), not a hex string. Lowered
             faithfully; a 32-byte sha256 can never equal 28 bytes, so
             the arm is unsatisfiable but fail-closed. *)
          of_frag
            (F.redeemer_hash_is ~scope ~context_var
               ~digest:(Bytes.of_string digest)
               ~site:(case_site ~tag ~role:"sha256" span)
               ~reject:"pascard: redeemer sha256 mismatch" ~success)
      | _ -> Error (`Shape general_unsupported_error))
  (* R-P (2026-10-03): typed Constr redeemer reads as predicate operands.
     Each read walks ScriptContext -> redeemer -> UnConstrData and fails
     closed on a non-Constr redeemer, an out-of-range index, or a payload
     of the wrong type (UnIData / UnBData), so every new diagnostic is a
     runtime reject, never an accept. *)
  | P.V2_signed_by
      { signer = P.Bytes_redeemer_field { index; index_span };
        span = use_span; _ } ->
      of_frag
        (F.with_redeemer_field ~purpose ~scope ~context_var
           ~index ~element:F.Datum_bytes
           ~site:(case_site ~tag ~role:"signer.redeemer" index_span)
           ~reject:"pascard: redeemer signer unreadable"
           ~body:(fun pkh_var ->
             E.signer_present_bound ~d2_checks:false ~bounds:E.bounds
               ~overflow_site:(case_site ~tag ~role:"signer.overflow" span)
               ~overflow_reject:"pascard: too many signatories" ~scope
               ~context_var ~pkh_var
               ~site:(case_site ~tag ~role:"signer" use_span)
               ~reject:"pascard: required signer missing" ~success))
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_redeemer_field { index; index_span };
        span = use_span; _ } ->
      of_frag
        (F.with_redeemer_field ~purpose ~scope ~context_var
           ~index ~element:F.Datum_int
           ~site:(case_site ~tag ~role:"validity.redeemer" index_span)
           ~reject:"pascard: redeemer deadline unreadable"
           ~body:(fun deadline_var ->
             F.validity_starts_at_or_after_bound ~d2_checks:false ~scope ~context_var
               ~deadline_var
               ~site:(case_site ~tag ~role:"validity" use_span)
               ~reject:"pascard: validity lower bound not met" ~success))
  | P.V2_validity_starts_after
      { deadline = P.Int_redeemer_field { index; index_span };
        span = use_span; _ } ->
      of_frag
        (F.with_redeemer_field ~purpose ~scope ~context_var
           ~index ~element:F.Datum_int
           ~site:(case_site ~tag ~role:"validity.redeemer" index_span)
           ~reject:"pascard: redeemer deadline unreadable"
           ~body:(fun deadline_var ->
             F.validity_starts_after_bound ~d2_checks:false ~scope ~context_var ~deadline_var
               ~site:(case_site ~tag ~role:"validity" use_span)
               ~reject:"pascard: validity lower bound not met" ~success))
  | P.V2_validity_starts_at_or_after
      { deadline = P.Int_redeemer_tag tag_span; span = use_span; _ } ->
      of_frag
        (F.with_redeemer_tag ~purpose ~scope ~context_var
           ~site:(case_site ~tag ~role:"tag" tag_span)
           ~reject:"pascard: redeemer tag unreadable"
           ~body:(fun tag_var ->
             F.validity_starts_at_or_after_bound ~d2_checks:false ~scope ~context_var
               ~deadline_var:tag_var
               ~site:(case_site ~tag ~role:"validity" use_span)
               ~reject:"pascard: validity lower bound not met" ~success))
  | P.V2_validity_starts_after
      { deadline = P.Int_redeemer_tag tag_span; span = use_span; _ } ->
      of_frag
        (F.with_redeemer_tag ~purpose ~scope ~context_var
           ~site:(case_site ~tag ~role:"tag" tag_span)
           ~reject:"pascard: redeemer tag unreadable"
           ~body:(fun tag_var ->
             F.validity_starts_after_bound ~d2_checks:false ~scope ~context_var
               ~deadline_var:tag_var
               ~site:(case_site ~tag ~role:"validity" use_span)
               ~reject:"pascard: validity lower bound not met" ~success))
  | P.V2_value_paid_to_at_least
      { beneficiary = P.Bytes_redeemer_field
          { index = beneficiary_index; index_span = beneficiary_span };
        amount = P.Int_redeemer_field
          { index = minimum_index; index_span = minimum_span };
        span = paid_span; _ } ->
      of_frag
        (F.with_redeemer_field ~purpose ~scope ~context_var
           ~index:beneficiary_index ~element:F.Datum_bytes
           ~site:
             (case_site ~tag ~role:"paid.beneficiary.redeemer"
                beneficiary_span)
           ~reject:"pascard: paid beneficiary unreadable"
           ~body:(fun paid_var ->
             F.with_redeemer_field ~purpose ~scope
               ~context_var ~index:minimum_index ~element:F.Datum_int
               ~site:
                 (case_site ~tag ~role:"paid.minimum.redeemer" minimum_span)
               ~reject:"pascard: paid minimum unreadable"
               ~body:(fun min_var ->
                 E.bounded_value_paid_to_at_least_bound ~d2_checks:false ~bounds:E.bounds ~scope
                   ~context_var ~beneficiary_var:paid_var ~minimum_var:min_var
                   ~loop_site:(case_site ~tag ~role:"paid.loop" span)
                   ~projection_site:(case_site ~tag ~role:"paid.projection" span)
                   ~filter_site:(case_site ~tag ~role:"paid.filter" paid_span)
                   ~sum_site:(case_site ~tag ~role:"paid.sum" span)
                   ~threshold_site:(case_site ~tag ~role:"paid.threshold" span)
                   ~overflow_site:(case_site ~tag ~role:"paid.overflow" span)
                   ~reject:"pascard: value paid below minimum"
                   ~overflow_reject:"pascard: too many paid outputs" ~success)))
  | P.V2_authority_spent { tx_id; index; span = use_span; _ }
    when purpose = F.Guard_minting ->
      (* F2: FC04 one-shot authority leg. The tx_id resolved to 32 bytes;
         placeholders never reach this constructor (PAS-11). *)
      of_frag
        (F.minting_authority_input_spent ~d2_checks:false ?max_inputs:None ~scope ~context_var
           ~tx_id:(Bytes.of_string tx_id) ~index
           ~site:(case_site ~tag ~role:"authority" use_span)
           ~reject:"pascard: authority input not spent" ~success)
  | P.V2_mints_exactly_one { span = use_span; _ }
    when purpose = F.Guard_minting ->
      (* F2: FC04 exactly-one-mint leg (alone or above the authority leg). *)
      of_frag
        (F.minting_exactly_one_token ~d2_checks:false ?max_policies:None ~scope ~context_var
           ~site:(case_site ~tag ~role:"mint" use_span)
           ~reject:"pascard: mint is not exactly one token" ~success)
  | _ -> Error (`Shape general_unsupported_error)

let compose_general_arm ~scope ~purpose ~context_var ~datum_index
    (arm : P.v2_case_arm) =
  let tag = arm.P.constructor.P.tag in
  match List.rev arm.P.body with
  | P.V2_accept accept_span :: prefix_rev -> (
      let requires = List.rev prefix_rev in
      match
        F.unit_success ~scope
          ~site:(case_site ~tag ~role:"accept" accept_span)
      with
      | Error err -> Error (`Shape err)
      | Ok terminal ->
          List.fold_right
            (fun stmt acc ->
              let* success = acc in
              match stmt with
              | P.V2_require (pred, span) ->
                  wrap_general_require ~scope ~purpose ~context_var ~tag
                    ~datum_index pred span success
              | P.V2_accept _ | P.V2_case _ ->
                  Error (`Shape general_unsupported_error))
            requires (Ok terminal))
  | _ -> Error (`Shape general_unsupported_error)

let first_unsupported_span ~purpose (arm : P.v2_case_arm) =
  List.find_map
    (function
      | P.V2_require (pred, span) -> (
          match pred with
          | P.V2_signed_by { signer = P.Bytes_lit _; _ }
          | P.V2_signed_by { signer = P.Bytes_datum _; _ }
          | P.V2_signed_by { signer = P.Bytes_redeemer_field _; _ }
          | P.V2_validity_starts_at_or_after { deadline = P.Int_lit _; _ }
          | P.V2_validity_starts_at_or_after { deadline = P.Int_datum _; _ }
          | P.V2_validity_starts_at_or_after
              { deadline = P.Int_redeemer_field _; _ }
          | P.V2_validity_starts_at_or_after
              { deadline = P.Int_redeemer_tag _; _ }
          | P.V2_validity_starts_after { deadline = P.Int_lit _; _ }
          | P.V2_validity_starts_after { deadline = P.Int_datum _; _ }
          | P.V2_validity_starts_after
              { deadline = P.Int_redeemer_field _; _ }
          | P.V2_validity_starts_after
              { deadline = P.Int_redeemer_tag _; _ } ->
              None
          | P.V2_authority_spent _
          | P.V2_mints_exactly_one _ ->
              if purpose = F.Guard_minting then None else Some span
          | P.V2_validity_datum_deadline _
          | P.V2_value_paid_to_at_least
              { beneficiary = P.Bytes_lit _; amount = P.Int_lit _; _ }
          | P.V2_value_paid_to_at_least
              { beneficiary = P.Bytes_datum _; amount = P.Int_datum _; _ }
          | P.V2_value_paid_to_at_least
              { beneficiary = P.Bytes_redeemer_field _;
                amount = P.Int_redeemer_field _; _ }
          | P.V2_redeemer_sha256 { digest = P.Bytes_lit _; _ } ->
              None
          | _ -> Some span)
      | P.V2_accept _ -> None
      | P.V2_case { span; _ } -> Some span)
    arm.P.body

let lit_claim_shape = function
  | [ P.V2_require (P.V2_signed_by { signer = P.Bytes_lit _; _ }, _);
      P.V2_require
        (P.V2_validity_starts_at_or_after { deadline = P.Int_lit _; _ }, _);
      P.V2_require
        ( P.V2_value_paid_to_at_least
            { beneficiary = P.Bytes_lit _; amount = P.Int_lit _; _ },
          _ );
      P.V2_accept _ ] ->
      true
  | _ -> false

let lit_cancel_shape = function
  | [ P.V2_require (P.V2_signed_by { signer = P.Bytes_lit _; _ }, _);
      P.V2_accept _ ] ->
      true
  | _ -> false

(* Canonical FC05 lit vault (claim 4-stmt + cancel 2-stmt) stays on the
   existing named FC05 fragment path so RecoveryAction/Claim/Cancel
   admission and its near-miss diagnostics remain unchanged. *)
let is_canonical_vault_lit_pair (arms : P.v2_case_arm list) =
  match arms with
  | [ a; b ] ->
      (lit_claim_shape a.P.body && lit_cancel_shape b.P.body)
      || (lit_cancel_shape a.P.body && lit_claim_shape b.P.body)
  | _ -> false

let general_unsupported_diagnostic span =
  B.Diagnostic.error ~code:"PASC-P5-E022"
    ~message:general_unsupported_error.F.message
    ~primary:(diagnostic_loc_of_span span) ~origin:B.Diagnostic.Lowering
    ~language_id:"pascard" ()

(** R-P (2026-10-03): the highest zero-based redeemer field index an arm
    reads, if any. Only the typed field reads count — [Int_redeemer_tag]
    reads the tag, not a field, so it does not widen the arm's declared
    arity. *)
let arm_max_redeemer_index (arm : P.v2_case_arm) : int option =
  let of_bytes = function
    | P.Bytes_redeemer_field { index; _ } -> index
    | _ -> -1
  in
  let of_int = function
    | P.Int_redeemer_field { index; _ } -> index
    | _ -> -1
  in
  let step acc stmt =
    match stmt with
    | P.V2_require (pred, _) ->
        let candidate =
          match pred with
          | P.V2_signed_by { signer; _ } -> of_bytes signer
          | P.V2_validity_starts_at_or_after { deadline; _ }
          | P.V2_validity_starts_after { deadline; _ } -> of_int deadline
          | P.V2_value_paid_to_at_least { beneficiary; amount; _ } ->
              max (of_bytes beneficiary) (of_int amount)
          | _ -> -1
        in
        if candidate > acc then candidate else acc
    | _ -> acc
  in
  match List.fold_left step (-1) arm.P.body with
  | -1 -> None
  | max_index -> Some max_index

(** F2 (user decision 2026-11-03): the sanctioned minting-arm shape.
    Every arm ends in accept; each require is either the FC04 one-shot
    authority reference, exactly-one mint (alone or above the authority
    leg), or nothing (bare accept). N1 (user decision 2026-11-03; PAS-11
    amended keeps minting [SignedBy] sanctioned): signer legs — any
    sanctioned operand — are admitted alongside the mint legs, so
    manager-signed minting arms compile on the shared composition path.
    Validity, paid, and digest legs under a minting purpose stay refused. *)
let is_mint_leg pred =
  match pred with
  | P.V2_authority_spent _ | P.V2_mints_exactly_one _ -> true
  | _ -> false

let is_mint_signer_leg pred =
  match pred with
  | P.V2_signed_by _ -> true
  | _ -> false

let arm_is_minting_shape (arm : P.v2_case_arm) =
  match List.rev arm.P.body with
  | P.V2_accept _ :: prefix_rev ->
      List.for_all
        (function
          | P.V2_require (pred, _) ->
              is_mint_leg pred || is_mint_signer_leg pred
          | _ -> false)
        prefix_rev
  | _ -> false

let program_is_minting_case (program : P.v2_program) =
  match program.P.body with
  | [ P.V2_case { arms; default; _ } ] ->
      default = [] && arms <> []
      && List.for_all arm_is_minting_shape arms
  | _ -> false

(** F2: the sanctioned general-case shape for a spending program — every
    arm ends in accept and every require is on the shared allowlist
    ([first_unsupported_span] is the single source of truth), with no
    mint legs (those belong to the minting shape above). Multi-arm,
    mixed, and value-bearing cases keep flowing to teaching. *)
let arm_is_spending_shape (arm : P.v2_case_arm) =
  match List.rev arm.P.body with
  | P.V2_accept _ :: prefix_rev ->
      Option.is_none (first_unsupported_span ~purpose:F.Guard_spending arm)
      && List.for_all
           (function
             | P.V2_require (pred, _) -> not (is_mint_leg pred)
             | _ -> false)
           prefix_rev
  | _ -> false

let program_is_spending_case (program : P.v2_program) =
  match program.P.body with
  | [ P.V2_case { arms; default; _ } ] ->
      default = [] && arms <> []
      && List.for_all arm_is_spending_shape arms
  | _ -> false

(** True when the program declares a datum record with fields (the
    spending datum-constr guard reads them; minting programs with datum
    fields stay on the teaching route). *)
let has_datum_fields (program : P.v2_program) =
  List.exists
    (fun record -> record.P.fields <> [])
    program.P.records

(** F2 (user decision 2026-11-03): flat single and double [SignedBy]
    bodies over datum fields or declared consts (both resolve to
    [Bytes_lit]/[Bytes_datum]). N1 (user decision 2026-11-03): flat
    signer-plus-validity compositions — one or two [SignedBy] legs plus
    up to two validity legs ([StartsAfter]/[StartsAtOrAfter] over
    literals or datum fields, i.e. declared consts and [Datum] reads) —
    and a [SignedBy] over a typed redeemer field ([PAS-33] operand).
    Anything else in a flat body — paid, digest, mint, redeemer-read
    validity, case — stays on the teaching route. Every flat body keeps
    at least one signer leg: validity-only bodies are not a sanctioned
    flat shape. *)
let is_flat_signer_body (program : P.v2_program) =
  let legs_ok = function
    | P.V2_require (P.V2_signed_by { signer = P.Bytes_lit _; _ }, _) -> true
    | P.V2_require (P.V2_signed_by { signer = P.Bytes_datum _; _ }, _) -> true
    | P.V2_require
        (P.V2_signed_by { signer = P.Bytes_redeemer_field _; _ }, _) ->
        true
    | P.V2_require
        (P.V2_validity_starts_at_or_after { deadline = P.Int_lit _; _ }, _) ->
        true
    | P.V2_require
        (P.V2_validity_starts_at_or_after { deadline = P.Int_datum _; _ }, _) ->
        true
    | P.V2_require
        (P.V2_validity_starts_after { deadline = P.Int_lit _; _ }, _) ->
        true
    | P.V2_require
        (P.V2_validity_starts_after { deadline = P.Int_datum _; _ }, _) ->
        true
    | _ -> false
  in
  let is_signer = function
    | P.V2_require (P.V2_signed_by _, _) -> true
    | _ -> false
  in
  match program.P.body with
  | [ P.V2_require _ as r1; P.V2_accept _ ] ->
      legs_ok r1 && is_signer r1
  | [ P.V2_require _ as r1; P.V2_require _ as r2; P.V2_accept _ ] ->
      legs_ok r1 && legs_ok r2 && (is_signer r1 || is_signer r2)
  | [ P.V2_require _ as r1; P.V2_require _ as r2; P.V2_require _ as r3;
      P.V2_accept _ ] ->
      legs_ok r1 && legs_ok r2 && legs_ok r3
      && (is_signer r1 || is_signer r2 || is_signer r3)
  | _ -> false

(** Lower a flat 1-2 signer body: the declared record boundary (B1),
    then one purpose-gated context decode, then the signer legs in source
    order, then unit. The boundary is the same check the case path applies
    ([guard_spending_datum_constr] with tag 0 and the declared arity):
    [with_datum_field] knows only one field index, so without the guard a
    wrong-tag, short, or long datum carrying a readable signer field would
    accept. Lit operands lower by constant key; datum operands resolve
    through the program's single record ([`Refused] carries the located
    E023). Only [is_flat_signer_body] shapes reach here. *)
let build_flat_signer_fragment ~scope ~context_var ~records
    (body : P.v2_statement list) : (F.fragment, family_shape_error) result =
  let wrap_leg leg_index pred span success =
    let flat_site role =
      site (Printf.sprintf "pascard.v2.flat.leg%d.%s" leg_index role) span
    in
    match pred with
    | P.V2_signed_by { signer = P.Bytes_lit (pkh, _); _ } ->
        of_frag
          (E.signer_present ~d2_checks:false ~bounds:E.bounds
             ~overflow_site:(flat_site "signer.overflow")
             ~overflow_reject:"pascard: too many signatories" ~scope
             ~context_var ~pkh:(Bytes.of_string pkh)
             ~site:(flat_site "signer")
             ~reject:"pascard: required signer missing" ~success)
    | P.V2_signed_by { signer = P.Bytes_datum field; span = use_span; _ } ->
        let* index = record_datum_index ~span:use_span records field in
        of_frag
          (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_bytes
             ~site:(flat_site "signer.datum")
             ~reject:"pascard: signer datum unreadable"
             ~body:(fun pkh_var ->
               E.signer_present_bound ~d2_checks:false ~bounds:E.bounds
                 ~overflow_site:(flat_site "signer.overflow")
                 ~overflow_reject:"pascard: too many signatories" ~scope
                 ~context_var ~pkh_var ~site:(flat_site "signer")
                 ~reject:"pascard: required signer missing" ~success))
    | P.V2_signed_by { signer = P.Bytes_redeemer_field { index; _ }; _ } ->
        of_frag
          (F.with_redeemer_field ~purpose:F.Guard_spending ~scope ~context_var
             ~index ~element:F.Datum_bytes
             ~site:(flat_site "signer.redeemer")
             ~reject:"pascard: redeemer signer unreadable"
             ~body:(fun pkh_var ->
               E.signer_present_bound ~d2_checks:false ~bounds:E.bounds
                 ~overflow_site:(flat_site "signer.overflow")
                 ~overflow_reject:"pascard: too many signatories" ~scope
                 ~context_var ~pkh_var
                 ~site:(flat_site "signer")
                 ~reject:"pascard: required signer missing" ~success))
    | P.V2_validity_starts_at_or_after { deadline = P.Int_lit deadline; _ } ->
        let* deadline =
          of_frag
            (finite_int ~code:"PASC-P5-E009" ~label:"deadline" span deadline)
        in
        of_frag
          (F.validity_starts_at_or_after ~d2_checks:false ~scope ~context_var ~deadline
             ~site:(flat_site "validity")
             ~reject:"pascard: validity lower bound not met" ~success)
    | P.V2_validity_starts_after { deadline = P.Int_lit deadline; _ } ->
        let* deadline =
          of_frag
            (finite_int ~code:"PASC-P5-E009" ~label:"deadline" span deadline)
        in
        of_frag
          (F.validity_starts_after ~d2_checks:false ~scope ~context_var ~deadline
             ~site:(flat_site "validity")
             ~reject:"pascard: validity lower bound not met" ~success)
    | P.V2_validity_starts_at_or_after
        { deadline = P.Int_datum field; span = use_span; _ } ->
        let* index = record_datum_index ~span:use_span records field in
        of_frag
          (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_int
             ~site:(flat_site "validity.datum")
             ~reject:"pascard: datum deadline unreadable"
             ~body:(fun deadline_var ->
               F.validity_starts_at_or_after_bound ~d2_checks:false ~scope ~context_var
                 ~deadline_var
                 ~site:(flat_site "validity")
                 ~reject:"pascard: validity lower bound not met" ~success))
    | P.V2_validity_starts_after
        { deadline = P.Int_datum field; span = use_span; _ } ->
        let* index = record_datum_index ~span:use_span records field in
        of_frag
          (F.with_datum_field ~scope ~context_var ~index ~element:F.Datum_int
             ~site:(flat_site "validity.datum")
             ~reject:"pascard: datum deadline unreadable"
             ~body:(fun deadline_var ->
               F.validity_starts_after_bound ~d2_checks:false ~scope ~context_var ~deadline_var
                 ~site:(flat_site "validity")
                 ~reject:"pascard: validity lower bound not met" ~success))
    | _ -> Error (`Shape general_unsupported_error)
  in
  match List.rev body with
  | P.V2_accept accept_span :: prefix_rev -> (
      let terminal =
        F.unit_success ~scope ~site:(site "pascard.v2.flat.accept" accept_span)
      in
      match terminal with
      | Error err -> Error (`Shape err)
      | Ok terminal -> (
          let reqs =
            List.rev prefix_rev
            |> List.filter_map (function
                 | P.V2_require (pred, span) -> Some (pred, span)
                 | _ -> None)
          in
          match
            List.fold_right
              (fun (leg_index, (pred, span)) acc ->
                let* success = acc in
                wrap_leg leg_index pred span success)
              (List.mapi (fun i req -> (i, req)) reqs)
              (Ok terminal)
          with
          | Ok legs -> (
              match
                F.with_decoded_context ~d2_checks:false ~purpose:F.Guard_spending ~scope
                  ~context_var
                  ~decoder_use_site:
                    (site "pascard.v2.flat.projection" accept_span)
                  ~stable_projection_site:None
                  ~reject:"pascard: context purpose mismatch" ~body:(fun _ ->
                    Ok legs)
              with
              | Error err -> of_frag (Error err)
              | Ok decoded -> (
                  match records with
                  | [ record ] when record.P.fields <> [] ->
                      (* B1: the declared record boundary — the same
                         constructor/arity check the case path applies, so
                         malformed datums reject before any field read. *)
                      of_frag
                        (F.guard_spending_datum_constr ~d2_checks:false ~scope ~context_var
                           ~constr_tag:0
                           ~constr_arity:(List.length record.P.fields)
                           ~site:
                             (site "pascard.v2.flat.datum.constr"
                                accept_span)
                           ~reject:
                             "pascard: datum constructor shape mismatch"
                           ~success:decoded)
                  | _ -> Ok decoded))
          | Error _ as err -> err))
  | _ -> Error (`Shape general_unsupported_error)

(** F2 (user decision 2026-11-03): [~purpose] selects the
    script-purpose gate for the decoded context. Minting programs reach
    this fragment only for the sanctioned minting-arm shape; a minting
    program that also declares datum fields stays on the teaching route
    (the datum-constr guard below is spending-specific). *)
let try_general_case_fragment ~scope ~purpose (program : P.v2_program) :
    family_fragment_attempt option =
  match program.P.parameters, program.P.body with
  | [ context ],
    [ P.V2_case
        { scrutinee =
            P.Context_redeemer
              { context = entry_context; projection_span; _ };
          arms; default; span = case_span; _ } ]
    when context.P.typ = P.Scalar P.ScriptContext && context.P.immutable
         && same_context context entry_context && default = [] && arms <> []
         && not (is_canonical_vault_lit_pair arms)
         && (purpose <> F.Guard_minting || not (has_datum_fields program))
       -> (
      let datum_index ~span name =
        record_datum_index ~span program.P.records name
      in
      let rec lower_arms acc = function
        | [] -> Ok (List.rev acc)
        | (arm : P.v2_case_arm) :: rest -> (
            match
              compose_general_arm ~scope ~purpose
                ~context_var:context.P.spelling ~datum_index arm
            with
            | Error (`Refused diagnostic) -> Error (`Located diagnostic)
            | Error (`Shape err)
              when String.equal (F.error_code err)
                     general_unsupported_error.F.code ->
                Error
                  (`Unsupported
                     (Option.value
                        (first_unsupported_span ~purpose arm)
                        ~default:arm.P.span))
            | Error (`Shape err) -> Error (`Frag err)
            | Ok branch_body ->
                (* R-P (2026-10-03): an arm that reads redeemer fields
                   declares the exact field count of its tag's Constr — the
                   highest index read plus one. Field-less arms keep the
                   bare-action ABI (arity 0). The dispatch's exact-list gate
                   then rejects shorter AND longer field lists for that tag
                   before any read runs, so every read inside the arm is
                   in-range by construction and the remaining runtime
                   failure mode is the payload decode (UnIData / UnBData). *)
                let constr_arity =
                  match arm_max_redeemer_index arm with
                  | None -> 0
                  | Some max_index -> max_index + 1
                in
                let branch =
                  { F.constr_tag = arm.P.constructor.P.tag;
                    constr_arity;
                    constr_site =
                      case_site ~tag:arm.P.constructor.P.tag ~role:"label"
                        arm.P.constructor.P.span;
                    constr_branch = branch_body }
                in
                lower_arms (branch :: acc) rest)
      in
      match lower_arms [] arms with
      | Error (`Located diagnostic) -> Some (Family_located diagnostic)
      | Error (`Unsupported span) ->
          Some (Family_located (general_unsupported_diagnostic span))
      | Error (`Frag err) -> Some (Family_built (Error err))
      | Ok branches ->
          let ordered =
            List.sort
              (fun (a : F.constr_branch) (b : F.constr_branch) ->
                compare a.F.constr_tag b.F.constr_tag)
              branches
          in
          let projection = site "case.projection" projection_span in
          let dispatch =
            F.with_decoded_context ~d2_checks:false ~purpose ~scope
              ~context_var:context.P.spelling ~decoder_use_site:projection
              ~stable_projection_site:(Some projection)
              ~reject:"pascard: unknown action"
              ~body:(fun decoded ->
                F.dispatch_redeemer_constr_in_context ~context:decoded
                  ~branches:ordered
                  ~dispatch_site:(site "case.dispatch" case_span)
                  ~reject:"pascard: unknown action")
          in
          let fragment =
            match program.P.records with
            | [ record ] when record.P.fields <> [] ->
                let* inner = dispatch in
                F.guard_spending_datum_constr ~d2_checks:false ~scope
                  ~context_var:context.P.spelling ~constr_tag:0
                  ~constr_arity:(List.length record.P.fields)
                  ~site:(site "case.datum.constr" projection_span)
                  ~reject:"pascard: datum constructor shape mismatch"
                  ~success:inner
            | _ -> dispatch
          in
          Some (Family_built fragment))
  | _ -> None

let use_teaching_route ?purpose:_ (program : P.v2_program) =
  (* Canonical residuals stay Spending-only (PASC-P5-E013), except the
     F2-sanctioned shapes below (user decision 2026-11-03): flat 1-2
     SignedBy bodies and allowlisted case arms under Spending, and the
     FC04 mint-idiom/bare-accept arms under Minting. Source-stated
     remaining purposes — empty accept included — belong to teaching
     [declare_purpose], not the FC00 Spending decoder. *)
  match program.P.purpose with
  | Some Cabol_kernel.Script_context.Minting ->
      not (program_is_minting_case program)
  | Some Cabol_kernel.Script_context.Rewarding
  | Some Cabol_kernel.Script_context.Certifying
  | Some Cabol_kernel.Script_context.Voting
  | Some Cabol_kernel.Script_context.Proposing ->
      true
  | Some Cabol_kernel.Script_context.Spending | None -> (
      match flagship program with
      | Ok _ -> false
      | Error _ ->
          not
            (is_fc05_case program.P.body
            || is_flat_signer_body program
            || program_is_spending_case program))

(** Canonical (non-teaching) admission through fragment construction and
    source-map loc validation — the same seam [compile_typed] owns before
    [Compile.compile_from_cps]. *)
type canonical_admitted = {
  purpose : Cabol_kernel.Script_context.purpose;
  fragment : F.fragment;
  source_map_locs : B.Backend_input.source_map_locs;
  params : string list;
  name : string;
}

let admit_canonical_typed ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source program :
    (canonical_admitted, B.Diagnostic.t list) result =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let purpose =
    match program.P.purpose, purpose with
    | Some p, _ -> p
    | None, Some p -> p
    | None, None -> Cabol_kernel.Script_context.Spending
  in
  let bound_error =
    List.find_map
      (function
        | P.V2_require (P.V2_unique_count_at_least p, clause_span) -> (
            match p.runtime_bound with
            | None -> None
            | Some n when Z.compare n Z.one >= 0 -> None
            | Some _ ->
                let bound_span =
                  Option.value p.runtime_bound_span ~default:clause_span
                in
                Some
                  (B.Diagnostic.error ~code:"PASC-P5-E010"
                     ~message:
                       "runtime signatory bound must be a positive finite integer"
                     ~primary:(diagnostic_loc_of_span bound_span)
                     ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ()))
        | _ -> None)
      program.P.body
  in
  match bound_error with
  | Some diagnostic -> Error [ diagnostic ]
  | None ->
  let purpose_admitted =
    purpose = Cabol_kernel.Script_context.Spending
    || purpose = Cabol_kernel.Script_context.Minting
       && program_is_minting_case program
  in
  (* F2: Minting is admitted only for the sanctioned minting-arm shape;
     every other non-Spending purpose keeps the E013 refusal. *)
  if not purpose_admitted then
    Error
      (failure "PASC-P5-E013"
         "v2 canonical residuals support only Spending purpose")
        .diagnostics
  else
    match F.scope "pascard.v2" with
    | Error error ->
        Error
          (failure (F.error_code error) (F.error_message error)).diagnostics
    | Ok scope ->
        let terminal_span =
          match List.rev program.P.body with
          | P.V2_accept span :: _ -> span
          | _ -> program.P.span
        in
        let terminal =
          F.unit_success ~scope
            ~site:(site "pascard.v2.accept" terminal_span)
        in
        let fragment, located_family =
          match flagship program, terminal with
          | Ok Fc03, Ok terminal ->
              ( (match List.hd program.P.body with
               | P.V2_require (P.V2_unique_count_at_least p, clause_span) ->
                   let* threshold =
                     finite_int ~code:"PASC-P5-E009" ~label:"threshold"
                       p.threshold_span p.threshold
                   in
                   F.with_decoded_context ~d2_checks:false ~purpose:F.Guard_spending ~scope
                     ~context_var:p.context.P.spelling
                     ~decoder_use_site:
                       (site "pascard.v2.fc03.context" clause_span)
                     ~stable_projection_site:None
                     ~reject:"pascard-v2: malformed context"
                     ~body:(fun context ->
                       let membership_span = p.set_value.P.span in
                       let overflow_span =
                         Option.value p.runtime_bound_span ~default:clause_span
                       in
                       F.bounded_authorized_signer_count_at_least_in_context ~d2_checks:false
                         ~context
                         ~authorized:
                           (List.map
                              (fun (m : P.set_member) ->
                                Bytes.of_string m.P.value)
                              p.set_value.P.elements)
                         ~threshold
                         ?max_signatories:p.runtime_bound
                         ~loop_site:
                           (site "pascard.v2.fc03.signatories" clause_span)
                         ~membership_site:
                           (site "pascard.v2.fc03.membership" membership_span)
                         ~sum_site:(site "pascard.v2.fc03.sum" clause_span)
                         ~threshold_site:
                           (site "pascard.v2.fc03.threshold" p.threshold_span)
                         ~overflow_site:
                           (site "pascard.v2.fc03.overflow" overflow_span)
                         ~reject:
                           "pascard-v2: authorized signer threshold not met"
                         ~overflow_reject:
                           "pascard-v2: too many live signatories"
                         ~success:terminal)
               | _ ->
                   Error
                     {
                       F.code = "PASC-P5-E012";
                       message = "wrong FC03 typed shape";
                     })),
              None
          | Ok Fc01, Ok terminal ->
              ( (match fc01_predicates program.P.body with
              | Some
                  ( (p_context, p_signer, p_pred_span, p_use_span),
                    (_v_context, v_deadline, v_span),
                    ( _paid_context,
                      paid_beneficiary,
                      paid_amount,
                      paid_span,
                      paid_beneficiary_span ) ) ->
                  let* minimum =
                    finite_int ~code:"PASC-P5-E009" ~label:"minimum amount"
                      paid_span paid_amount
                  in
                  let* deadline =
                    finite_int ~code:"PASC-P5-E009" ~label:"deadline" v_span
                      v_deadline
                  in
                  F.with_decoded_context ~d2_checks:false ~purpose:F.Guard_spending ~scope
                    ~context_var:p_context.P.spelling
                    ~decoder_use_site:
                      (site "pascard.v2.fc01.context" p_pred_span)
                    ~stable_projection_site:None
                    ~reject:"pascard-v2: malformed context"
                    ~body:(fun context ->
                      let* paid_fragment =
                        E.bounded_value_paid_to_at_least_in_context ~bounds:E.bounds ~context
                          ~beneficiary_credential:
                            (Bytes.of_string paid_beneficiary)
                          ~minimum
                          ~loop_site:
                            (site "pascard.v2.fc01.paid.loop" paid_span)
                          ~projection_site:
                            (site "pascard.v2.fc01.paid.projection" paid_span)
                          ~filter_site:
                            (site "pascard.v2.fc01.paid.filter"
                               paid_beneficiary_span)
                          ~sum_site:(site "pascard.v2.fc01.paid.sum" paid_span)
                          ~threshold_site:
                            (site "pascard.v2.fc01.paid.threshold" paid_span)
                          ~overflow_site:
                            (site "pascard.v2.fc01.paid.overflow" paid_span)
                          ~reject:"pascard-v2: paid output below minimum"
                          ~overflow_reject:"pascard-v2: too many paid outputs"
                          ~success:terminal
                      in
                      let* valid_fragment =
                        F.validity_starts_at_or_after_in_context ~context
                          ~deadline
                          ~site:(site "pascard.v2.fc01.validity" v_span)
                          ~reject:"pascard-v2: validity lower bound not met"
                          ~success:paid_fragment
                      in
                      E.signer_present_in_context ~d2_checks:false ~bounds:E.bounds ~context
                        ~pkh:(Bytes.of_string p_signer)
                        ~site:(site "pascard.v2.fc01.signer" p_use_span)
                        ~reject:"pascard-v2: required signer missing"
                        ~success:valid_fragment ())
              | None ->
                  Error
                    {
                      F.code = "PASC-P5-E012";
                      message = "wrong FC01 typed shape";
                    })),
              None
          | Error message, _ -> (
              match program.P.body with
              | [ P.V2_case _ ] -> (
                  match validate_fc05_typed program with
                  | Ok plan ->
                      ( (let* () = validate_fc05_filename filename plan in
                         let* () =
                           validate_fc05_source_agreement ~filename ~source
                             ~program ~plan
                         in
                         build_fc05_fragment ~scope plan),
                        None )
                  | Error teach_err -> (
                      match try_family_fragment ~scope program with
                      | Some (Family_built fragment_result) ->
                          fragment_result, None
                      | Some (Family_located diagnostic) ->
                          Error teach_err, Some diagnostic
                      | None when is_fc05_vault_skeleton program -> (
                          (* Contract-context fail-closed (2026-09-13): the
                             program announces the FC05 vault skeleton
                             (Claim/Cancel action, two arms) but its arms do
                             not satisfy a frozen vault shape. The GEN-1
                             general case route must not rescue it into a
                             vacuous accept-all residual — refuse with the
                             located FC05 diagnostic instead. *)
                          match program.P.body with
                          | [ P.V2_case { span = case_span; _ } ] ->
                              Error teach_err,
                              Some
                                (B.Diagnostic.error
                                   ~code:(F.error_code teach_err)
                                   ~message:(F.error_message teach_err)
                                   ~primary:(diagnostic_loc_of_span case_span)
                                   ~origin:B.Diagnostic.Lowering
                                   ~language_id:"pascard" ())
                          | _ -> Error teach_err, None)
                      | None -> (
                          let guard =
                            match purpose with
                            | Cabol_kernel.Script_context.Minting ->
                                F.Guard_minting
                            | _ -> F.Guard_spending
                          in
                          match
                            try_general_case_fragment ~scope ~purpose:guard
                              program
                          with
                          | Some (Family_built fragment_result) ->
                              fragment_result, None
                          | Some (Family_located diagnostic) ->
                              Error teach_err, Some diagnostic
                          | None -> Error teach_err, None)))
              | _ when purpose = Cabol_kernel.Script_context.Spending
                && is_flat_signer_body program -> (
                  match program.P.parameters with
                  | [ context ] ->
                      (match
                         build_flat_signer_fragment ~scope ~context_var:context.P.spelling
                           ~records:program.P.records program.P.body
                       with
                       | Ok fragment -> (Ok fragment, None)
                       | Error (`Shape err) -> (Error err, None)
                       | Error (`Refused diagnostic) ->
                           (* The [`Refused] E023 carries the located
                              diagnostic; the fragment error below never
                              surfaces (the located diagnostic does). *)
                           ( Error
                               { F.code = "PASC-P5-E023"; message = "flat signer body: datum field unreadable" },
                             Some diagnostic ))
                  | _ -> Error { F.code = "PASC-P5-E012"; message }, None)
              | _ -> Error { F.code = "PASC-P5-E012"; message }, None)
          | _, Error error -> Error error, None
        in
        match located_family with
        | Some diagnostic -> Error [ diagnostic ]
        | None -> (
        match fragment with
        | Error error ->
            Error
              (failure (F.error_code error) (F.error_message error))
                .diagnostics
        | Ok fragment -> (
            match F.to_source_map_locs ~output_file fragment with
            | Error error ->
                Error
                  (failure (F.error_code error) (F.error_message error))
                    .diagnostics
            | Ok source_map_locs ->
                let params =
                  List.map
                    (fun (binding : P.binding) -> binding.P.spelling)
                    program.P.parameters
                in
                Ok
                  {
                    purpose;
                    fragment;
                    source_map_locs;
                    params;
                    name = program.P.name;
                  }))

(* M-P (gap-closure 2026-10-03): dynamic arithmetic operands ([P.Int_arith])
   lower only on the [Value_predicates] route — the pascard-side CPS builder.
   The legacy lowering is the closed backend fragment seam
   ([Residual_sc_fragment] exposes no raw-term constructor and [src/backend]
   is outside a pascard lane's ACL), so an arithmetic operand reaching a
   legacy predicate leg refuses, located and fail-closed, instead of
   emitting a silently-wrong or partial program. *)
let arith_legacy_code = "PASC-P5-E027"

let arith_operand_span = function
  | P.Int_arith { span; _ } -> Some span
  | P.Int_lit _ | P.Int_datum _ | P.Int_redeemer_field _
  | P.Int_redeemer_tag _ | P.Int_output_datum_field _
  | P.Int_output_datum_tag _ -> None

let predicate_arith_span = function
  | P.V2_validity_starts_at_or_after { deadline; _ }
  | P.V2_validity_starts_after { deadline; _ } ->
      arith_operand_span deadline
  | P.V2_value_paid_to_at_least { amount; _ } ->
      arith_operand_span amount
  | _ -> None

let first_legacy_arithmetic (program : P.v2_program) : (S.span * string) option =
  let rec statements = function
    | [] -> None
    | P.V2_require (pred, _) :: rest -> (
        match predicate_arith_span pred with
        | Some span -> Some (span, Value_predicates.pretty_predicate_name pred)
        | None -> statements rest)
    | P.V2_accept _ :: rest -> statements rest
    | P.V2_case { arms; default; _ } :: rest -> (
        let arms_hit =
          List.find_map
            (fun (arm : P.v2_case_arm) -> statements arm.P.body)
            arms
        in
        match arms_hit with
        | Some _ -> arms_hit
        | None -> (
            match statements default with
            | Some _ as hit -> hit
            | None -> statements rest))
  in
  statements program.P.body

let arith_legacy_refusal ~filename span what =
  ignore filename;
  B.Diagnostic.error
    ~code:arith_legacy_code
    ~message:(Printf.sprintf
       "arithmetic operands (* div mod) lower only on the value-predicate \
        route (OutputPaysLovelaceAtLeast, OutputPaysAssetAtLeast, \
        AssetPaidToAtLeast, MintsAssetAtLeast, SpendsAssetAtLeast); this \
        use sits on %s, whose lowering is the closed backend fragment seam \
        — refused, located, instead of a silently-wrong program" what)
    ~primary:
      {
        B.Diagnostic.filename = span.S.filename;
        line_start = span.S.start_pos.line;
        line_end = span.S.end_pos.line;
        col_start = span.S.start_pos.column;
        col_end = span.S.end_pos.column;
      }
    ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ()

let check_typed_without_fences
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source program =
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): programs carrying
     the governance boundary guards route to [Gov_boundary] — the scan
     runs first so a certifying / voting / proposing program gets this
     lane's located refusals instead of the teaching route's generic
     downstream failure. *)
  match Gov_boundary.scan_program program with
  | Gov_boundary.Route_gov ->
      Gov_boundary.check_program ~purpose ~filename ?output_file ~source
        program
  | Gov_boundary.Refuse (span, message) ->
      [
        B.Diagnostic.error
          ~code:Gov_boundary.placement_code ~message
          ~primary:
            {
              B.Diagnostic.filename = span.S.filename;
              line_start = span.S.start_pos.line;
              line_end = span.S.end_pos.line;
              col_start = span.S.start_pos.column;
              col_end = span.S.end_pos.column;
            }
          ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
      ]
  | Gov_boundary.No_gov_guards ->
  (* XR lane (gap-closure 2026-10-03): programs carrying the rewarding
     boundary guards route to [Reward_cred] — the scan runs first so a
     rewarding program gets this lane's located refusals instead of the
     teaching route's generic downstream failure. *)
  match Reward_cred.scan_program program with
  | Reward_cred.Route_reward ->
      Reward_cred.check_program ~purpose ~filename ?output_file ~source program
  | Reward_cred.Refuse (span, message) ->
      [
        B.Diagnostic.error
          ~code:Reward_cred.placement_code ~message
          ~primary:
            {
              B.Diagnostic.filename = span.S.filename;
              line_start = span.S.start_pos.line;
              line_end = span.S.end_pos.line;
              col_start = span.S.start_pos.column;
              col_end = span.S.end_pos.column;
            }
          ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
      ]
  | Reward_cred.No_reward_guards ->
  (* D-P lane (gap-closure 2026-10-03): programs carrying output-datum
     reads route to [Output_datum] — the pascard-side CPS lowering — before
     the value-predicate scan, so a read-carrying program is never silently
     re-routed. Composition between the two pascard-side residuals is the
     located PASC-P5-E025 refusal. *)
  match Output_datum.scan_program program with
  | Output_datum.Route_output_datum ->
      Output_datum.check_program ~purpose ~filename ?output_file ~source program
  | Output_datum.Refuse (span, message) ->
      [
        B.Diagnostic.error
          ~code:Output_datum.placement_code ~message
          ~primary:
            {
              B.Diagnostic.filename = span.S.filename;
              line_start = span.S.start_pos.line;
              line_end = span.S.end_pos.line;
              col_start = span.S.start_pos.column;
              col_end = span.S.end_pos.column;
            }
          ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
      ]
  | Output_datum.No_output_datum_reads ->
  (* VP lane (gap-closure 2026-10-03): programs carrying the value/token
     predicate family route to [Value_predicates] — the pascard-side CPS
     lowering. A misplaced or mixed use gets this lane's located PASC-P5-E025
     refusal instead of a generic downstream failure. *)
  match Value_predicates.scan_program program with
  | Value_predicates.No_value_predicates -> (
      match first_legacy_arithmetic program with
      | Some (span, what) -> [ arith_legacy_refusal ~filename span what ]
      | None ->
          if use_teaching_route ?purpose program then
            V2_teaching_core.check_typed ~bounds:E.bounds ~purpose ~filename ?output_file
              ~source program
          else
            (match
               admit_canonical_typed ~purpose ~filename ?output_file ~source program
             with
             | Ok _ -> []
             | Error diagnostics -> diagnostics))
  | Value_predicates.Route_value ->
      Value_predicates.check_program ~purpose ~filename ?output_file ~source program
  | Value_predicates.Refuse (span, message) ->
      [
        B.Diagnostic.error
          ~code:Value_predicates.placement_code ~message
          ~primary:
            {
              B.Diagnostic.filename = span.S.filename;
              line_start = span.S.start_pos.line;
              line_end = span.S.end_pos.line;
              col_start = span.S.start_pos.column;
              col_end = span.S.end_pos.column;
            }
          ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
      ]

(* T-P lane (gap-closure 2026-10-03): programs carrying the validity
   upper-bound fences route to [Validity_upper] — the pascard-side CPS
   mirror of the backend validity walks. A misplaced or mixed use gets
   this lane's located PASC-P5-E025 refusal instead of a generic
   downstream failure. The fence scan runs before the V-P scan so a
   fence program gets fence-route diagnostics. *)
let check_typed ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source program =
  match Validity_upper.scan_program program with
  | Validity_upper.Route_ends ->
      Validity_upper.check_program ~purpose ~filename ?output_file ~source
        program
  | Validity_upper.No_ends_fences ->
      check_typed_without_fences ~purpose ~filename ?output_file ~source
        program
  | Validity_upper.Refuse (span, message) ->
      [
        B.Diagnostic.error
          ~code:Validity_upper.placement_code ~message
          ~primary:
            {
              B.Diagnostic.filename = span.S.filename;
              line_start = span.S.start_pos.line;
              line_end = span.S.end_pos.line;
              col_start = span.S.start_pos.column;
              col_end = span.S.end_pos.column;
            }
          ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
      ]

let check_source ?purpose ?(filename = "<input>") ?output_file source =
  match parse ~filename source with
  | Error error -> (failure_of_surface_error error).diagnostics
  | Ok parsed ->
      warnings_of_surface_diagnostics parsed.warnings
      @ check_typed ?purpose ~filename ?output_file ~source parsed.typed

let compile_typed_without_fences ?requested_optimization ?config
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source program =
  (* XP lane (residual-closure R3 wave 2, 2026-10-08): governance-boundary
     programs lower through the pascard-side [Gov_boundary] residual
     builder — the scan runs first so a certifying / voting / proposing
     program gets this lane's located refusals instead of the teaching
     route's generic downstream failure. *)
  match Gov_boundary.scan_program program with
  | Gov_boundary.Route_gov ->
      Gov_boundary.compile_program_with ?requested_optimization ?config ~purpose ~filename ?output_file
        ~source program
  | Gov_boundary.Refuse (span, message) ->
      {
        artifacts = None;
        diagnostics =
          [
            B.Diagnostic.error
              ~code:Gov_boundary.placement_code ~message
              ~primary:
                {
                  B.Diagnostic.filename = span.S.filename;
                  line_start = span.S.start_pos.line;
                  line_end = span.S.end_pos.line;
                  col_start = span.S.start_pos.column;
                  col_end = span.S.end_pos.column;
                }
              ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
          ];
      }
  | Gov_boundary.No_gov_guards ->
  (* XR lane (gap-closure 2026-10-03): rewarding-boundary programs lower
     through the pascard-side [Reward_cred] residual builder — the scan
     runs first so a rewarding program gets this lane's located refusals
     instead of the teaching route's generic downstream failure. *)
  match Reward_cred.scan_program program with
  | Reward_cred.Route_reward ->
      Reward_cred.compile_program_with ?requested_optimization ?config ~purpose ~filename ?output_file
        ~source program
  | Reward_cred.Refuse (span, message) ->
      {
        artifacts = None;
        diagnostics =
          [
            B.Diagnostic.error
              ~code:Reward_cred.placement_code ~message
              ~primary:
                {
                  B.Diagnostic.filename = span.S.filename;
                  line_start = span.S.start_pos.line;
                  line_end = span.S.end_pos.line;
                  col_start = span.S.start_pos.column;
                  col_end = span.S.end_pos.column;
                }
              ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
          ];
      }
  | Reward_cred.No_reward_guards ->
  (* D-P lane (gap-closure 2026-10-03): output-datum-reading programs lower
     through the pascard-side [Output_datum] residual builder; see
     [check_typed] for the placement-refusal routing. *)
  match Output_datum.scan_program program with
  | Output_datum.Route_output_datum ->
      Output_datum.compile_program_with ?requested_optimization ?config ~purpose ~filename ?output_file
        ~source program
  | Output_datum.Refuse (span, message) ->
      {
        artifacts = None;
        diagnostics =
          [
            B.Diagnostic.error
              ~code:Output_datum.placement_code ~message
              ~primary:
                {
                  B.Diagnostic.filename = span.S.filename;
                  line_start = span.S.start_pos.line;
                  line_end = span.S.end_pos.line;
                  col_start = span.S.start_pos.column;
                  col_end = span.S.end_pos.column;
                }
              ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
          ];
      }
  | Output_datum.No_output_datum_reads ->
  (* VP lane (gap-closure 2026-10-03): value/token predicate programs lower
     through the pascard-side [Value_predicates] residual builder; see
     [check_typed] for the placement-refusal routing. *)
  match Value_predicates.scan_program program with
  | Value_predicates.Route_value ->
      Value_predicates.compile_program_with ?requested_optimization ?config ~purpose ~filename ?output_file
        ~source program
  | Value_predicates.No_value_predicates -> (
      match first_legacy_arithmetic program with
      | Some (span, what) ->
          {
            artifacts = None;
            diagnostics = [ arith_legacy_refusal ~filename span what ];
          }
      | None ->
      if use_teaching_route ?purpose program then
        V2_teaching_core.compile_typed ~bounds:E.bounds ?requested_optimization ?config ~purpose ~filename
          ?output_file ~source program
      else
        (match
           admit_canonical_typed ~purpose ~filename ?output_file ~source program
         with
         | Error diagnostics -> { artifacts = None; diagnostics }
         | Ok admitted ->
        let cps =
          Cps_builder.program ~name:admitted.name ~params:admitted.params
            ~body:(Datum_bound_core.with_context_origins ~filename ~source (F.term admitted.fragment)) ()
        in
        let version = "2" in
        let input : B.Backend_input.t =
          {
            program = cps;
            source_files = [ { path = filename; content = Some source } ];
            field_strategy = B.Backend_input.No_fields;
            language_id = "pascard";
            language_version = version;
            purpose = Some admitted.purpose;
            source_map_locs = Some admitted.source_map_locs;
          }
        in
        let base = Option.value config ~default:(B.Backend_config.default ()) in
        let config =
          {
            base with
            emit_source_map = true;
            language_id = "pascard";
            language_version = version;
            residual_mode = Some B.Backend_artifacts.Residual;
          }
        in
        B.Compile.compile_from_cps ?requested_optimization config input))
  | Value_predicates.Refuse (span, message) ->
      {
        artifacts = None;
        diagnostics =
          [
            B.Diagnostic.error
              ~code:Value_predicates.placement_code ~message
              ~primary:
                {
                  B.Diagnostic.filename = span.S.filename;
                  line_start = span.S.start_pos.line;
                  line_end = span.S.end_pos.line;
                  col_start = span.S.start_pos.column;
                  col_end = span.S.end_pos.column;
                }
              ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
          ];
      }

(* T-P lane (gap-closure 2026-10-03): validity upper-bound fence programs
   lower through the pascard-side [Validity_upper] residual builder; see
   [check_typed] for the placement-refusal routing. *)
let compile_typed_with ?requested_optimization ?config
    ?(purpose : Cabol_kernel.Script_context.purpose option = None)
    ?(filename = "<input>") ?output_file ~source program =
  match Validity_upper.scan_program program with
  | Validity_upper.Route_ends ->
      Validity_upper.compile_program_with ?requested_optimization ?config ~purpose ~filename ?output_file
        ~source program
  | Validity_upper.No_ends_fences ->
      compile_typed_without_fences ?requested_optimization ?config ~purpose ~filename ?output_file
        ~source program
  | Validity_upper.Refuse (span, message) ->
      {
        artifacts = None;
        diagnostics =
          [
            B.Diagnostic.error
              ~code:Validity_upper.placement_code ~message
              ~primary:
                {
                  B.Diagnostic.filename = span.S.filename;
                  line_start = span.S.start_pos.line;
                  line_end = span.S.end_pos.line;
                  col_start = span.S.start_pos.column;
                  col_end = span.S.end_pos.column;
                }
              ~origin:B.Diagnostic.Lowering ~language_id:"pascard" ();
          ];
      }

let compile_typed ?config ?purpose ?filename ?output_file ~source __p1 =
  compile_typed_with ?config ?purpose ?filename ?output_file ~source __p1

let compile_source_with ?requested_optimization ?config ?purpose ?(filename = "<input>") ?output_file source =
  match parse ~filename source with
  | Error error -> failure_of_surface_error error
  | Ok parsed ->
      let outcome =
        compile_typed_with ?requested_optimization ?config ?purpose ~filename ?output_file ~source parsed.typed
      in
      (* P1 warnings annotate every outcome (success or refusal): they never
         block, so they append after the lowerer's own diagnostics. *)
      { outcome with
        diagnostics =
          outcome.diagnostics @ warnings_of_surface_diagnostics parsed.warnings }

let compile_source ?config ?purpose ?filename ?output_file __p1 =
  compile_source_with ?config ?purpose ?filename ?output_file __p1

let compile_file_with ?requested_optimization ?config ?purpose ?output_file path =
  match In_channel.with_open_text path In_channel.input_all with
  | source -> compile_source_with ?requested_optimization ?config ?purpose ~filename:path ?output_file source
  | exception Sys_error message -> failure "PASC-P5-E010" message
let compile_file ?config ?purpose ?output_file __p1 =
  compile_file_with ?config ?purpose ?output_file __p1

