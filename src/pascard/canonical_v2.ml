module S = Surface_ast
module P = Pascore
module F = Cabol_backend.Residual_sc_fragment
module B = Cabol_backend
open Cabol_backend

let ( let* ) = Result.bind

type flagship = Fc01 | Fc03

type parsed = {
  surface : S.v2_program;
  typed : P.v2_program;
}

let parse ?(filename = "<input>") source =
  let* surface = Surface_bridge.of_v2_string ~filename source in
  match Surface_resolve.resolve_v2 surface with
  | Ok typed -> Ok { surface; typed }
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

let expr_text = function
  | S.Integer_literal { value; _ } -> Z.to_string value
  | S.Payment_key_hash_literal { value; _ } -> value
  | S.Boolean_literal { value; _ } -> if value then "true" else "false"
  | S.Lovelace_literal { value; _ } -> Z.to_string value
  | S.Posix_time_literal { value; _ } -> Z.to_string value
  | S.Identifier ident -> ident.S.spelling
  | S.Context_redeemer { context; projection; action_type; _ } ->
      context.S.spelling ^ "." ^ projection.S.spelling ^ "." ^ action_type.S.spelling

let path3 context tx field =
  context.S.spelling ^ "." ^ tx.S.spelling ^ "." ^ field.S.spelling

let path2 context tx field =
  context.S.spelling ^ "." ^ tx.S.spelling ^ "." ^ field

let requirement_text = function
  | S.V2_signed_by { context; tx; signer; _ } ->
      path2 context tx "SignedBy" ^ "(" ^ expr_text signer ^ ")"
  | S.V2_validity_starts_at_or_after { context; validity; deadline; _ } ->
      context.S.spelling ^ "." ^ validity.S.spelling ^ ".StartsAtOrAfter(" ^ expr_text deadline ^ ")"
  | S.V2_value_paid_to_at_least { context; tx; beneficiary; amount; _ } ->
      path2 context tx "ValuePaidToAtLeast" ^ "(" ^ expr_text beneficiary
      ^ ", " ^ expr_text amount ^ ")"
  | S.V2_unique_count_at_least
      { context; tx; signatories; runtime_bound; set_name; threshold; _ } ->
      Printf.sprintf "CountUnique(%s bounded %s in %s) >= %s"
        (path3 context tx signatories) (Z.to_string runtime_bound)
        set_name.S.spelling (Z.to_string threshold)

let pretty (program : S.v2_program) =
  let type_lines =
    List.map
      (fun (decl : S.v2_set_decl) ->
        Printf.sprintf "type %s = set of %s max %s;"
          decl.S.name.S.spelling (type_ref_name decl.S.element)
          (Z.to_string decl.S.capacity))
      program.S.sets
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
  let const_lines =
    List.map
      (fun (decl : S.v2_const_decl) ->
        Printf.sprintf "const %s: %s = set(%s);" decl.S.name.S.spelling
          (type_ref_name decl.S.typ)
          (String.concat ", " (List.map expr_text decl.S.elements)))
      program.S.constants
  in
  let rec statement_lines indent = function
    | S.V2_accept _ -> [ indent ^ "accept" ]
    | S.V2_require { requirement; _ } ->
        [ indent ^ "require " ^ requirement_text requirement ^ ";" ]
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
  let body_lines = List.concat_map (statement_lines "  ") program.S.body in
  String.concat "\n"
    ([ Printf.sprintf "program %s;" program.S.name.S.spelling;
       "params " ^ String.concat ", "
         (List.map (fun (p : S.parameter) -> p.S.name.S.spelling)
            program.S.parameters) ]
     @ type_lines @ action_lines @ const_lines @ [ "begin" ] @ body_lines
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
              B.Diagnostic.error ~code:diagnostic.S.code
                ~message:diagnostic.S.message
                ~primary:(diagnostic_loc_of_span diagnostic.S.primary)
                ~origin:B.Diagnostic.Typing ~language_id:"pascard" ())
            diagnostics }
  | Surface_bridge.Parse_error { filename; message } ->
      failure "PASC-P5-E010" (filename ^ ": " ^ message)

let flagship (program : P.v2_program) =
  match program.P.body with
  | [ P.V2_require (P.V2_unique_count_at_least _, _); P.V2_accept _ ] -> Ok Fc03
  | [ P.V2_require (P.V2_signed_by _, _);
      P.V2_require (P.V2_validity_starts_at_or_after _, _);
      P.V2_require (P.V2_value_paid_to_at_least _, _); P.V2_accept _ ] -> Ok Fc01
  | _ -> Error "wrong canonical v2 statement shape"

let finite_int ~code ~label span value =
  if Z.fits_int value then Ok (Z.to_int value)
  else
    Error
      { F.code = code;
        message =
          Printf.sprintf "%s at %s:%d:%d is outside the finite backend integer range"
            label span.S.filename span.S.start_pos.line span.S.start_pos.column }

let compile_typed ?config ?purpose ?(filename = "<input>") ?output_file ~source program =
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let purpose = Option.value purpose ~default:(Some Cabol_kernel.Script_context.Spending) in
  if purpose <> Some Cabol_kernel.Script_context.Spending then
    failure "PASC-P5-E013"
      "v2 canonical residuals support only Spending purpose"
  else match F.scope "pascard.v2" with
  | Error error -> failure (F.error_code error) (F.error_message error)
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
      let fragment =
        match flagship program, terminal with
        | Ok Fc03, Ok terminal ->
            (match List.hd program.P.body with
             | P.V2_require (P.V2_unique_count_at_least p, clause_span) ->
                 let* threshold = finite_int ~code:"PASC-P5-E009" ~label:"threshold"
                     p.threshold_span p.threshold in
                 let* max_signatories = finite_int ~code:"PASC-P5-E010"
                     ~label:"runtime signatory bound" p.runtime_bound_span
                     p.runtime_bound in
                 F.with_decoded_context ~scope ~context_var:p.context.P.spelling
                   ~decoder_use_site:(site "pascard.v2.fc03.context" clause_span)
                   ~stable_projection_site:None ~reject:"pascard-v2: malformed context"
                   ~body:(fun context ->
                     F.bounded_authorized_signer_count_at_least_in_context
                       ~context ~authorized:(List.map Bytes.of_string p.set_value.P.elements)
                       ~threshold ~max_signatories
                       ~loop_site:(site "pascard.v2.fc03.signatories" clause_span)
                       ~membership_site:(site "pascard.v2.fc03.membership" p.set_value.P.span)
                       ~sum_site:(site "pascard.v2.fc03.sum" clause_span)
                       ~threshold_site:(site "pascard.v2.fc03.threshold" p.threshold_span)
                       ~overflow_site:(site "pascard.v2.fc03.overflow" p.runtime_bound_span)
                       ~reject:"pascard-v2: authorized signer threshold not met"
                       ~overflow_reject:"pascard-v2: too many live signatories"
                       ~success:terminal)
             | _ -> Error { F.code = "PASC-P5-E012"; message = "wrong FC03 typed shape" })
        | Ok Fc01, Ok terminal ->
            (match program.P.body with
             | P.V2_require (P.V2_signed_by p, _)
               :: P.V2_require (P.V2_validity_starts_at_or_after v, _)
               :: P.V2_require (P.V2_value_paid_to_at_least paid, _) :: _ ->
                 let* minimum = finite_int ~code:"PASC-P5-E009" ~label:"minimum amount"
                     paid.span paid.amount in
                 let* deadline = finite_int ~code:"PASC-P5-E009" ~label:"deadline"
                     v.span v.deadline in
                 F.with_decoded_context ~scope ~context_var:p.context.P.spelling
                   ~decoder_use_site:(site "pascard.v2.fc01.context" p.span)
                   ~stable_projection_site:None ~reject:"pascard-v2: malformed context"
                   ~body:(fun context ->
                     let* paid_fragment =
                       F.bounded_value_paid_to_at_least_in_context ~context
                         ~beneficiary_credential:(Bytes.of_string paid.beneficiary)
                         ~minimum ~max_outputs:8
                         ~loop_site:(site "pascard.v2.fc01.paid.loop" paid.span)
                         ~projection_site:(site "pascard.v2.fc01.paid.projection" paid.span)
                         ~filter_site:(site "pascard.v2.fc01.paid.filter" paid.span)
                         ~sum_site:(site "pascard.v2.fc01.paid.sum" paid.span)
                         ~threshold_site:(site "pascard.v2.fc01.paid.threshold" paid.span)
                         ~overflow_site:(site "pascard.v2.fc01.paid.overflow" paid.span)
                         ~reject:"pascard-v2: paid output below minimum"
                         ~overflow_reject:"pascard-v2: too many paid outputs"
                         ~success:terminal
                     in
                     let* valid_fragment =
                       F.validity_starts_at_or_after_in_context ~context
                         ~deadline
                         ~site:(site "pascard.v2.fc01.validity" v.span)
                         ~reject:"pascard-v2: validity lower bound not met"
                         ~success:paid_fragment
                     in
                     F.signer_present_in_context ~context
                       ~pkh:(Bytes.of_string p.signer)
                       ~site:(site "pascard.v2.fc01.signer" p.span)
                       ~reject:"pascard-v2: required signer missing"
                       ~success:valid_fragment)
             | _ -> Error { F.code = "PASC-P5-E012"; message = "wrong FC01 typed shape" })
        | Error message, _ ->
            let code, message =
              match program.P.body with
              | [ P.V2_case _ ] ->
                  ( "PASC-P5-E022",
                    "FC05 typed action/redeemer admission has no backend lowering yet" )
              | _ -> "PASC-P5-E012", message
            in
            Error { F.code = code; message }
        | _, Error error -> Error error
      in
      match fragment with
      | Error error -> failure (F.error_code error) (F.error_message error)
      | Ok fragment ->
          (match F.to_source_map_locs ~output_file fragment with
           | Error error -> failure (F.error_code error) (F.error_message error)
           | Ok source_map_locs ->
               let params =
                 List.map (fun (binding : P.binding) -> binding.P.spelling)
                   program.P.parameters
               in
               let cps =
                 Cps_builder.program ~name:program.P.name ~params
                   ~body:(F.term fragment) ()
               in
               let version = "2" in
               let input : B.Backend_input.t =
                 { program = cps;
                   source_files = [ { path = filename; content = Some source } ];
                   field_strategy = B.Backend_input.No_fields;
                   language_id = "pascard"; language_version = version;
                   purpose;
                   source_map_locs = Some source_map_locs }
               in
               let base = Option.value config ~default:(B.Backend_config.default ()) in
               let config =
                 { base with emit_source_map = true;
                   language_id = "pascard"; language_version = version;
                   residual_mode = Some B.Backend_artifacts.Residual }
               in
               B.Compile.compile_from_cps config input)

let compile_source ?config ?purpose ?(filename = "<input>") ?output_file source =
  match parse ~filename source with
  | Error error -> failure_of_surface_error error
  | Ok parsed -> compile_typed ?config ?purpose ~filename ?output_file ~source parsed.typed

let compile_file ?config ?purpose ?output_file path =
  match In_channel.with_open_text path In_channel.input_all with
  | source -> compile_source ?config ?purpose ~filename:path ?output_file source
  | exception Sys_error message -> failure "PASC-P5-E010" message
