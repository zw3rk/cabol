(* M31/r19: residual_sc_surface.ml was a 3,679-line monolith covering four
   sub-surfaces (legacy legs, the FC02/03/04 leg compilers, the record
   route and the narrowing route). M31 split it into one module per
   sub-surface behind this facade; r19 (ADDENDUM 12(7)) deleted the
   older-route lowering (residual_sc_narrowing.ml, residual_sc_record.ml,
   residual_sc_datum_binds.ml and the legs compilers) behind the
   unconditional refusal below. What remains besides the refusal shells is
   the legs line-scanner shared with the detectors ([Residual_sc_legs])
   plus the teaching-PROGRAM fallback classifier ([parse_legs_lines]:
   [Not_residual] still falls through to the Surface PROGRAM fallback;
   every other outcome retires). The narrowing/record detectors moved here
   verbatim from their deleted modules. *)
include Residual_sc_legs

(* FAM-1 (lane 89): the narrowing surface (PLUTUS V3 / CONTEXT ... AS
   SCRIPTCONTEXT / WITH ...) is retired. The facade-level retirement text
   names the same forward CONTRACT surface as the CLI diagnostic; the
   command-specific CLI wrapper lives in [Adabasic_canonical_cli]. *)
let narrowing_retired_message =
  "the narrowing surface (PLUTUS V3 / CONTEXT ... AS SCRIPTCONTEXT / \
   WITH ...) is retired; rewrite on the forward surface CONTRACT ... \
   TARGET PlutusV3 ... VALIDATOR ... SPENDING CONTEXT ... (model: \
   examples/adabasic/identity/vesting_fc01.abas)"

(* Lane 99 r22 (N2): the facade retirement message for legs PROGRAM
   sources. A legs source does not use the narrowing surface, so naming
   it misdiagnoses the problem. This names the older surface generically
   and points at the forward form and model. *)
let legacy_program_retired_message =
  "the older PROGRAM surface (REQUIRE ... legs then ACCEPT) is retired; \
   rewrite on the forward surface CONTRACT ... TARGET PlutusV3 ... \
   VALIDATOR ... SPENDING CONTEXT ... (model: \
   examples/adabasic/identity/vesting_fc01.abas)"

(** Does a source spell the narrowing route? Keyed on lines only this route
    accepted: a WITH line, an END WITH line, or the named CONTEXT declaration
    (its second token is a name, where the record route's second token is
    AS). Moved verbatim from the deleted residual_sc_narrowing.ml; the
    teaching grammar has no WITH. *)
let is_narrowing_candidate (src : string) : bool =
  src |> String.split_on_char '\n'
  |> List.exists (fun line ->
         if is_noise line then false
         else
           match line_tokens line |> List.map String.uppercase_ascii with
           | "WITH" :: _ | [ "END"; "WITH" ] -> true
           | "CONTEXT" :: _ :: "AS" :: _ -> true
           | _ -> false)

(** Does a source spell the record route? Keyed on the lines only this route
    accepted: PLUTUS, CONTEXT, REDEEMER openers and the DATUM TYPE declaration
    (a DATUM line with TYPE as its second token is a malformed declaration on
    the legacy route, never a valid one). Moved verbatim from the deleted
    residual_sc_record.ml; PURPOSE alone does not key the route. *)
let is_record_candidate (src : string) : bool =
  src |> String.split_on_char '\n'
  |> List.exists (fun line ->
         if is_noise line then false
         else
           match line_tokens line |> List.map String.uppercase_ascii with
           | "PLUTUS" :: _ | "CONTEXT" :: _ | "REDEEMER" :: _
           | "DATUM" :: "TYPE" :: _ ->
               true
           | _ -> false)

(* FAM-1 (lane 99 r19, ADDENDUM 12(7)): the older routes (narrowing,
   record, legs/count/mint) are deleted behind this refusal; ABAS-SURFACE-RETIRED
   fires, located, on every older route at once (CLI narrowing arm, both
   installed facades). Lane 99 r22 (ADDENDUM 12(3), controller ruling B1
   option (a)): the teaching PROGRAM fallback ([Not_residual] below, no
   legs body) no longer compiles either — it falls through to the Surface
   PROGRAM retirement. Retirement is unconditional by
   design: there is no switch, and no env var, flag or test hook may
   re-enable an older route (ADDENDUM 13(5)). *)

(* No older route produces an artifact: every route that reaches this
   facade either retires here or falls through ([Not_residual]) to the
   Surface PROGRAM retirement, which also refuses with no artifact. *)
let try_compile_with ?requested_optimization ?residual_mode
    ?(output_file : string option) ?filename (src : string) =
  (* r19: the older-route lowering is gone, so the optimization request and
     output file have nothing to reach on this facade; both stay in the
     signature for the installed API and the existing callers. *)
  ignore requested_optimization;
  ignore output_file;
  (* S4: the honesty stamp is selected by an explicit caller flag and/or the
     source's parsed MODE directive — never by comment text. The directive is
     pulled out of the numbered lines once, here, so every route below sees a
     line list with the MODE line removed (numbering preserved) and the same
     resolved mode. *)
  (* FAM-1 (lane 96): mode-directive scan failures are older-route inputs:
     the MODE directive only exists on the residual surface, so a source
     that fails the scan retires with the scan error's line when armed. *)
  let retired_at ?(message = narrowing_retired_message) (line : int option) =
    Dsl.error_outcome ~code:"ABAS-SURFACE-RETIRED"
      ~language_id:"adabasic" ?line ?filename message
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
      | Ok _residual_mode ->
          (* Every older route retires with a located refusal at the head
             line. Only [Not_residual] (the teaching PROGRAM surface, no
             legs body) falls through to the Surface PROGRAM retirement. *)
          let head_line =
            match lines with
            | (first, _) :: _ -> Some first
            | [] -> None
          in
          let retired_here = retired_at head_line in
          if is_narrowing_candidate src then Some retired_here
          else if is_record_candidate src then Some retired_here
          else
            match parse_legs_lines lines with
            | Not_residual -> None
            | Residual_error _ | Residual _ | Residual_count _ | Residual_mint _ ->
                (* Lane 99 r22 (N2): legs bodies — well-formed or malformed
                   (Residual_error fires only on legs markers: legs keywords,
                   IN-membership, LET/IF-NOT signer forms) — are older
                   PROGRAM-surface sources, not narrowing sources. Narrowing
                   and record candidates are filtered above, so the narrowing
                   text never names a source that does not use that surface. *)
                Some
                  (retired_at ~message:legacy_program_retired_message
                     head_line))

let try_compile ?residual_mode ?(output_file : string option) ?filename __p1 =
  try_compile_with ?residual_mode ?output_file ?filename __p1
