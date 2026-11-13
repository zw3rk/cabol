(** Public Script_argument facade (FL-W2 option A).

    Semantics live once in {!Script_argument_impl} (private). This seals the
    historical public API: [split] returns [Error Typed.error] carrying the
    legacy [Typed.string_of_error] text; [compile] raises [Invalid_argument].
    No [Structured_refuse.Controlled] escapes. *)

include Script_argument_impl

module SR = Typed_schema.Structured_refuse

let typed_of_controlled (r : SR.t) : Typed.error =
  let span = Option.value r.legacy_span ~default:r.span in
  {
    Typed.code = r.code;
    span =
      {
        Syntax.start_pos =
          { Syntax.line = span.start_pos.line; column = span.start_pos.column };
        end_pos =
          { Syntax.line = span.end_pos.line; column = span.end_pos.column };
      };
    message = r.message;
  }

let split (src : string) : (split option, Typed.error) result =
  try Script_argument_impl.split src with
  | SR.Controlled r ->
      let legacy =
        match r.legacy_invalid_argument with
        | Some s -> s
        | None -> Typed.string_of_error (typed_of_controlled r)
      in
      SR.raise_invalid_argument { r with legacy_invalid_argument = Some legacy }

let compile_with ?requested_optimization ~path (sp : split) : Cabol_backend.Compile.compile_outcome =
  try Script_argument_impl.compile_with ?requested_optimization ~path sp with
  | SR.Controlled r ->
      let legacy =
        match r.legacy_invalid_argument with
        | Some s -> s
        | None -> Typed.string_of_error (typed_of_controlled r)
      in
      SR.raise_invalid_argument { r with legacy_invalid_argument = Some legacy }
let compile ~path __p1 =
  compile_with ~path __p1

