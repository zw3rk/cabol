(* L51 (defect campaign 2026-09-13): the four fc0X live lanes —
   Fc01_live, Fc03_live, Fc05_cancel, Fc05_claim — each carried a
   near-identical plan prelude (the [error] type, its constructor, and the
   "%s: %s: %s" formatter) and cps skeleton ([let*] binding, the one-based
   span → zero-based Source Map v3 column conversion, and the fragment
   [site] constructor). This module is that one shared skeleton; the lanes
   alias it, so behavior is pinned identical by construction. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

(** The lanes' uniform error constructor. *)
let error code span message = Error { code; span; message }

(** The cps modules' uniform constructor: same record, span-first argument
    order. *)
let error_scs span code message = Error { code; span; message }

(** The uniform rendering shared by every lane's [format_error]. *)
let format_error error =
  Printf.sprintf "%s: %s: %s" error.code
    (Syntax.string_of_span error.span)
    error.message

let string_of_error = format_error

(** The uniform result binding each cps module re-exports as [( let* )]. *)
let result_bind result f = match result with Ok value -> f value | Error _ as e -> e

(** Syntax positions are one-based; Source Map v3 source columns are
    zero-based, so the conversion is explicit at this frontend boundary. *)
let source_loc (span : Syntax.span) : Cabol_common.Ast.loc =
  let column value = max 0 (value - 1) in
  {
    filename = span.start_pos.filename;
    line_start = span.start_pos.line;
    line_end = span.end_pos.line;
    col_start = column span.start_pos.column;
    col_end = column span.end_pos.column;
  }

(** The uniform fragment site constructor (stable name + converted
    location). *)
let site stable_name span : Cabol_backend.Residual_sc_fragment.site =
  { Cabol_backend.Residual_sc_fragment.stable_name = stable_name;
    loc = source_loc span }

(** Every lane stamps the same language identity. *)
let language_id = "cardalog"
let language_version = "0.0.0"
