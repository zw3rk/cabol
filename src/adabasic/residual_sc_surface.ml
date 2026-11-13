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

(* PARITY GATE (lane 89 r2, FAM-1 parity rule): the retirement below is
   armed only when the forward CONTRACT surface expresses every
   older-route capability (redeemer value views, Ref.Id, Policy).
   Keep [false] until then; flipping it re-arms ABAS-SURFACE-RETIRED
   on every route at once. While [false], older routes compile exactly
   as on main. *)
let retirement_enabled = ref false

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
  match Dsl.scan_mode_lines ~mode_argument (numbered_lines src) with
  | Dsl.Mode_scan_error (msg, line) -> Some (error_outcome ~line msg)
  | Dsl.Mode_scan_ok (lines, directive) -> (
      match Dsl.resolve_mode ~caller:residual_mode ~directive with
      | Error (msg, line) -> Some (error_outcome ?line msg)
      | Ok residual_mode ->
          if is_narrowing_candidate src then
            if !retirement_enabled then
              (* FAM-1: retirement armed at parity. Narrowing candidates
                 are recognized only to issue the located
                 ABAS-SURFACE-RETIRED diagnostic naming the forward
                 CONTRACT surface; no artifact is produced on any route. *)
              let line =
                match lines with
                | (first, _) :: _ -> Some first
                | [] -> None
              in
              Some
                (error_outcome ?line ~code:"ABAS-SURFACE-RETIRED" ?filename
                   narrowing_retired_message)
            else
              (* PARITY GAP: the narrowing route compiles as on main. The
                 record and legacy routes below are untouched and still take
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
            if !retirement_enabled then
              (* FAM-1: retirement armed at parity. Record candidates are
                 recognized only to issue the located ABAS-SURFACE-RETIRED
                 diagnostic; no artifact is produced. *)
              let line =
                match lines with
                | (first, _) :: _ -> Some first
                | [] -> None
              in
              Some
                (error_outcome ?line ~code:"ABAS-SURFACE-RETIRED" ?filename
                   narrowing_retired_message)
            else
              (* PARITY GAP: the record route compiles as on main: its
                 declarations (PLUTUS / DATUM TYPE / CONTEXT / REDEEMER lines)
                 are unknown lines on the legacy scanner below. *)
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

let try_compile ?residual_mode ?(output_file : string option) ?filename __p1 =
  try_compile_with ?residual_mode ?output_file ?filename __p1
