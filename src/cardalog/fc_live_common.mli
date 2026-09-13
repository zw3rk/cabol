(* L51 — the one shared skeleton behind the four fc0X live lanes
   (Fc01_live, Fc03_live, Fc05_cancel, Fc05_claim). The lanes alias these
   definitions, so their behavior is pinned identical by construction; the
   parity test in the lane suite pins the aliasing. *)

type error = {
  code : string;
  span : Syntax.span;
  message : string;
}

val error : string -> Syntax.span -> string -> ('a, error) result

(** Same record, span-first argument order (the cps modules' convention). *)
val error_scs : Syntax.span -> string -> string -> ('a, error) result

val format_error : error -> string
val string_of_error : error -> string

val result_bind : ('a, 'e) result -> ('a -> ('b, 'e) result) -> ('b, 'e) result

val source_loc : Syntax.span -> Cabol_common.Ast.loc

val site : string -> Syntax.span -> Cabol_backend.Residual_sc_fragment.site

val language_id : string
val language_version : string
