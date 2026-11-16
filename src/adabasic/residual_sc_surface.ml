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

(* FAM-1 (lane 89): the narrowing surface (PLUTUS V3 / CONTEXT ... AS
   SCRIPTCONTEXT / WITH ...) is retired. The facade-level retirement text
   names the same forward CONTRACT surface as the CLI diagnostic; the
   command-specific CLI wrapper lives in [Adabasic_canonical_cli]. *)
let narrowing_retired_message =
  "the narrowing surface (PLUTUS V3 / CONTEXT ... AS SCRIPTCONTEXT / \
   WITH ...) is retired; rewrite on the forward surface CONTRACT ... \
   TARGET PlutusV3 ... VALIDATOR ... SPENDING CONTEXT ... (model: \
   examples/adabasic/identity/vesting_fc01.abas)"

(* FAM-1 (lane 96, parity flip): the retirement is ARMED. Item-1 parity
   audit (T/l96-adabasic/parity-table.md) shows verdict parity for
   narrowing, record and legs (signer/deadline/paid-combo/count, FAM-2
   bare-label refusals) with fee-preserving forward twins; the paid-only
   legs shape is STOP-reported (no forward twin — language decision).
   [retirement_enabled] is an immutable constant [true], so
   ABAS-SURFACE-RETIRED fires, located, on every older route at once
   (CLI narrowing arm, both installed facades, legs/count/mint arms).
   Only the teaching PROGRAM fallback ([Not_residual] below, no legs
   body) still compiles. Never make this mutable again: a per-process
   flip would change what every other caller in the process compiles. *)
let retirement_enabled = true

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
  | Dsl.Mode_scan_error (msg, line) ->
      if retirement_enabled then Some (retired_at (Some line))
      else Some (error_outcome ~line msg)
  | Dsl.Mode_scan_ok (lines, directive) -> (
      match Dsl.resolve_mode ~caller:residual_mode ~directive with
      | Error (msg, line) ->
          if retirement_enabled then Some (retired_at line)
          else Some (error_outcome ?line msg)
      | Ok residual_mode ->
          if is_narrowing_candidate src then
            (* The narrowing arm lives in its own module so this facade
               stays a thin re-export (M31 census). *)
            route_narrowing_source ~retire:retirement_enabled
              ~retired_message:narrowing_retired_message
              ?requested_optimization ~residual_mode ?output_file ?filename
              ~lines src
          else if is_record_candidate src then
            route_record_source ~retire:retirement_enabled
              ~retired_message:narrowing_retired_message
              ?requested_optimization ~residual_mode ?filename ~lines ()
          else
            (* FAM-1 (lane 96): the legs/count/mint arms retire with the
               same constant. Only [Not_residual] (the teaching PROGRAM
               surface, no legs body) falls through to the Surface
               PROGRAM fallback. *)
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
            | Residual_error (msg, line) ->
                if retirement_enabled then Some retired_outcome
                else Some (error_outcome ?line msg)
            | Residual _legs when retirement_enabled -> Some retired_outcome
            | Residual legs ->
                Some
                  (Dsl.guarding_route ~code:"ABAS-RESIDUAL-SC"
                     ~language_id:"adabasic" (fun () ->
                          compile_legs_with ?requested_optimization ~residual_mode legs))
            | Residual_count _count when retirement_enabled ->
                Some retired_outcome
            | Residual_count count ->
                Some (compile_count_with ?requested_optimization ~residual_mode count)
            | Residual_mint _mint when retirement_enabled -> Some retired_outcome
            | Residual_mint mint ->
                Some (compile_mint_with ?requested_optimization ~residual_mode mint))

let try_compile ?residual_mode ?(output_file : string option) ?filename __p1 =
  try_compile_with ?residual_mode ?output_file ?filename __p1
