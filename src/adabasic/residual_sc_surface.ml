(* M31: residual_sc_surface.ml was a 3,679-line monolith covering four
   sub-surfaces (legacy legs, the FC02/03/04 leg compilers, the record
   route and the narrowing route). It is now a facade: one module per
   sub-surface, re-exported here so every name that used to live in this
   module is still reachable as Residual_sc_surface.<name> — the public
   surface is unchanged and all tests hold without edits to their
   assertions. *)
include Residual_sc_legs

include Residual_sc_record

include Residual_sc_narrowing

(** [line] becomes the primary span when the failure is about one line; see
    the PasCard surface for why the ladder needs it. *)
let error_outcome ?line ?(code = "ABAS-RESIDUAL-SC") ?(filename = "") msg =
  Dsl.error_outcome ~code ~language_id:"adabasic" ?line ~filename msg

let try_compile_with ?requested_optimization ?residual_mode ?output_file ?filename (src : string) =
  (* S4: the honesty stamp is selected by an explicit caller flag and/or the
     source's parsed MODE directive — never by comment text. The directive is
     pulled out of the numbered lines once, here, so every route below sees a
     line list with the MODE line removed (numbering preserved) and the same
     resolved mode. *)
  match Dsl.scan_mode_lines ~mode_argument (numbered_lines src) with
  | Dsl.Mode_scan_error (msg, line) -> Some (error_outcome ~line msg)
  | Dsl.Mode_scan_ok (lines, directive) -> (
      match Dsl.resolve_mode ~caller:residual_mode ~directive with
      | Error (msg, line) -> Some (error_outcome ?line msg)
      | Ok residual_mode ->
          if is_narrowing_candidate src then
            (* The narrowing route goes first: its WITH lines and named
               CONTEXT are unknown lines on every earlier route, so a
               narrowing source would otherwise die with a generic scanner
               error instead of this route's located diagnostics. The record
               and legacy routes below are untouched and still take
               everything they ever took. The compile still runs under the
               shared guard: an internal Invalid_argument becomes a located
               refusal instead of a CLI crash (S6). *)
            match parse_narrowing_program lines with
            | Error (msg, line) ->
                Some (error_outcome ?line ~code:"ABAS-SC-NARROW" msg)
            | Ok program -> (
                match resolve_narrowing_program program with
                | Error (msg, line) ->
                    Some (error_outcome ?line ~code:"ABAS-SC-NARROW" msg)
                | Ok resolved ->
                    Some
                      (Dsl.guarding_route ~code:"ABAS-SC-NARROW"
                         ~language_id:"adabasic" (fun () ->
                              compile_narrowing_program_with ?requested_optimization ~residual_mode
                                ?output_file ?filename ~source:src resolved)))
          else if is_record_candidate src then
            (* The record route is tried before the legacy scanner: its
               declarations (PLUTUS / DATUM TYPE / CONTEXT / REDEEMER lines)
               are unknown lines there. *)
            match parse_record_program lines with
            | Error (msg, line) ->
                Some (error_outcome ?line ~code:"ABAS-SC-RECORD" msg)
            | Ok program ->
                Some
                  (Dsl.guarding_route ~code:"ABAS-SC-RECORD"
                     ~language_id:"adabasic" (fun () ->
                          compile_record_program_with ?requested_optimization ~residual_mode program))
          else
            match parse_legs_lines lines with
            | Not_residual -> None
            | Residual_error (msg, line) -> Some (error_outcome ?line msg)
            | Residual legs ->
                Some
                  (Dsl.guarding_route ~code:"ABAS-RESIDUAL-SC"
                     ~language_id:"adabasic" (fun () ->
                          compile_legs_with ?requested_optimization ~residual_mode legs))
            | Residual_count count ->
                Some (compile_count_with ?requested_optimization ~residual_mode count)
            | Residual_mint mint ->
                Some (compile_mint_with ?requested_optimization ~residual_mode mint))

let try_compile ?residual_mode ?output_file ?filename __p1 =
  try_compile_with ?residual_mode ?output_file ?filename __p1
