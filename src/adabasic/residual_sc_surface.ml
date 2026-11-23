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

(* FAM-1 (lane 89): the narrowing surface (PLUTUS V3 / CONTEXT ... AS
   SCRIPTCONTEXT / WITH ...) is retired. The facade-level retirement text
   names the same forward CONTRACT surface as the CLI diagnostic; the
   command-specific CLI wrapper lives in [Adabasic_canonical_cli]. *)
let narrowing_retired_message =
  "the narrowing surface (PLUTUS V3 / CONTEXT ... AS SCRIPTCONTEXT / \
   WITH ...) is retired; rewrite on the forward surface CONTRACT ... \
   TARGET PlutusV3 ... VALIDATOR ... SPENDING CONTEXT ... (model: \
   examples/adabasic/identity/vesting_fc01.abas)"

(* FAM-1 (lane 99 r19, ADDENDUM 12(7)): the older routes (narrowing,
   record, legs/count/mint) are deleted behind this refusal; ABAS-SURFACE-RETIRED
   fires, located, on every older route at once (CLI narrowing arm, both
   installed facades). Only the teaching PROGRAM fallback ([Not_residual]
   below, no legs body) still compiles. Retirement is unconditional by
   design: there is no switch, and no env var, flag or test hook may
   re-enable an older route (ADDENDUM 13(5)). *)

(* FAM-1 (lane 89): ?output_file threads through to the narrowing
   compile while the parity gate is off; when the retirement is armed
   no artifact is produced on any route. *)
let try_compile_with ?requested_optimization ?residual_mode
    ?(output_file : string option) ?filename (src : string) =
  (* S4: the honesty stamp is selected by an explicit caller flag and/or the
     source's parsed MODE directive — never by comment text. The directive is
     pulled out of the numbered lines once, here, so every route below sees a
     line list with the MODE line removed (numbering preserved) and the same
     resolved mode. *)
  (* FAM-1 (lane 96): mode-directive scan failures are older-route inputs:
     the MODE directive only exists on the residual surface, so a source
     that fails the scan retires with the scan error's line when armed. *)
  let retired_at (line : int option) =
    Dsl.error_outcome ~code:"ABAS-SURFACE-RETIRED"
      ~language_id:"adabasic" ?line ?filename narrowing_retired_message
  in
  match Dsl.scan_mode_lines ~mode_argument (numbered_lines src) with
  | Dsl.Mode_scan_error (_msg, line) ->
      (* The MODE directive exists only on the retired residual surface, so
         a source that fails the scan is an older-route input and retires
         with the scan error's line. *)
      Some (retired_at (Some line))
  | Dsl.Mode_scan_ok (lines, directive) -> (
      match Dsl.resolve_mode ~caller:residual_mode ~directive with
      | Error (_msg, line) -> Some (retired_at line)
      | Ok residual_mode ->
          if is_narrowing_candidate src then
            (* The narrowing arm lives in its own module so this facade
               stays a thin re-export (M31 census). *)
            route_narrowing_source
              ~retired_message:narrowing_retired_message
              ?requested_optimization ~residual_mode ?output_file ?filename
              ~lines src
          else if is_record_candidate src then
            route_record_source
              ~retired_message:narrowing_retired_message
              ?requested_optimization ~residual_mode ?filename ~lines ()
          else
            (* The legs/count/mint arms retire with the same refusal.
               Only [Not_residual] (the teaching PROGRAM surface, no legs
               body) falls through to the Surface PROGRAM fallback. *)
            let retired_outcome =
              let line =
                match lines with
                | (first, _) :: _ -> Some first
                | [] -> None
              in
              Dsl.error_outcome ~code:"ABAS-SURFACE-RETIRED"
                ~language_id:"adabasic" ?line ?filename
                narrowing_retired_message
            in
            match parse_legs_lines lines with
            | Not_residual -> None
            | Residual_error _ | Residual _ | Residual_count _
            | Residual_mint _ ->
                Some retired_outcome)

let try_compile ?residual_mode ?(output_file : string option) ?filename __p1 =
  try_compile_with ?residual_mode ?output_file ?filename __p1
