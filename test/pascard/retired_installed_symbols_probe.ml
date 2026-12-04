(* Negative installed-API probe for OX-E03/OX-E09.
   After the v2-only product break this file must fail to compile against
   the installed [cabol.pascard] library. The focused suite asserts that
   failure. Do not "fix" this probe by restoring retired symbols. *)

module P = Cabol_pascard.Pascard

let (_ : P.surface_version) = P.V1

let (_ : P.surface_version) = P.V2

let _ =
  P.compile_source ~surface_version:P.V1 "program Legacy\nparams ctx\naccept\n"

let _ =
  P.compile_file ~surface_version:P.V1 "legacy.pascard"

let _ = Cabol_pascard.Parse_rd.of_string

let _ = Cabol_pascard.Parse_rd.source_has_begin_kw

let _ = Cabol_pascard.Parse_rd.looks_like_wirth

let _ = Cabol_pascard.Smoke.public_v2_same_name_non_candidate

let _ = Cabol_pascard.Residual_sc_surface.try_compile

let () = print_endline "retired symbols unexpectedly compiled"
