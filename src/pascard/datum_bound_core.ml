(** Sealed located/config/source datum-bound core (preprocessor-injected;
    not a library compilation unit / not installed).

    Public {!Datum_bound} keeps the baseline plan signature; this nested
    module adds exact sites, real [to_source_map_locs], and an explicit
    Spending purpose gate for teaching routes. *)

open Cabol_backend

module F = Residual_sc_fragment

let ( let* ) = Result.bind

(** Lane 88 r22: the older-route origin mapping retired with
    [Surface_bridge] (the sealed teaching compile that consumed the
    occurrence evidence retired with the canonical route). Every caller
    gets the source-free shape; never consume a queue keyed by the
    variable name. *)
let with_context_origins ?context_var:_ ~filename:_ ~source:_ term =
  let module C = Cabol_cps.Cps_ast in
  C.strip_locations term

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

type sites = {
  beneficiary_field : F.site;
  deadline_field : F.site;
  signer : F.site;
  validity : F.site;
  accept : F.site;
  purpose : F.site;
}

let compile ?bounds ?requested_optimization ?config ?(filename = "pascard-datum-bound.pascard") ?output_file
    ?source ?sites ?program_span ~record_width ~(beneficiary : (string * int) option)
    ~(deadline : (string * int) option) () : Compile.compile_outcome =
  let fail message = invalid_arg ("pascard datum-bound: " ^ message) in
  if beneficiary = None && deadline = None then
    fail "plan needs at least one datum-bound leg";
  let get = function
    | Ok value -> value
    | Error error -> fail (F.error_message error)
  in
  let output_file = Option.value output_file ~default:(filename ^ ".uplc") in
  let legacy_loc line : Cabol_common.Ast.loc =
    {
      filename;
      line_start = line;
      line_end = line;
      col_start = 0;
      col_end = 0;
    }
  in
  let legacy_site name line : F.site =
    { F.stable_name = name; loc = legacy_loc line }
  in
  let resolved : sites =
    match sites with
    | Some s -> s
    | None ->
        {
          beneficiary_field = legacy_site "datum-beneficiary" 10;
          deadline_field = legacy_site "datum-deadline" 11;
          signer = legacy_site "signer-bound" 4;
          validity = legacy_site "validity-bound" 3;
          accept = legacy_site "accept" 5;
          purpose = legacy_site "purpose" 1;
        }
  in
  let scope = get (F.scope "pascard-datum-bound") in
  let done_f = get (F.unit_success ~scope ~site:resolved.accept) in
  let legs context ~(ben_var : string option) ~(ddl_var : string option) :
      (F.fragment, F.error) result =
    let* valid =
      match ddl_var with
      | None -> Ok done_f
      | Some var ->
          F.validity_starts_at_or_after_bound_in_context ~context
            ~deadline_var:var ~site:resolved.validity
            ~reject:"pascard: validity lower bound is before the datum deadline"
            ~success:done_f
    in
    match ben_var with
    | None -> Ok valid
    | Some var -> (
        match bounds with
        | None ->
            F.signer_present_bound_in_context ~context ~pkh_var:var
              ~site:resolved.signer
              ~reject:"pascard: datum beneficiary did not sign" ~success:valid
              ()
        | Some bounds ->
            Enrolled_sc_fragment.signer_present_bound_in_context ~bounds
              ~context ~pkh_var:var ~overflow_site:resolved.signer
              ~overflow_reject:"pascard: too many signatories"
              ~site:resolved.signer
              ~reject:"pascard: datum beneficiary did not sign" ~success:valid
              ())
  in
  let field_site name =
    if String.equal (String.lowercase_ascii name) "beneficiary" then
      resolved.beneficiary_field
    else if String.equal (String.lowercase_ascii name) "deadline" then
      resolved.deadline_field
    else legacy_site ("datum-" ^ name) 10
  in
  let specs =
    (match beneficiary with
     | Some (name, index) -> [ (name, index, F.Datum_bytes) ]
     | None -> [])
    @ (match deadline with
       | Some (name, index) -> [ (name, index, F.Datum_int) ]
       | None -> [])
    |> List.stable_sort (fun (_, i, _) (_, j, _) -> compare i j)
  in
  (* One shared datum walk, then one decoded context. The checked envelope
     runs the old per-field checks (the Maybe Nothing test, then the
     element decodes) once plus the datum constructor tag and the
     DECLARED record boundary (tag 0, exactly [record_width] fields, as
     the canonical route proves at canonical_v2.ml): datum contents are
     user data, so the lane must not pin a fixed width — a record
     [beneficiary; deadline; memo] accepts [Constr 0 [B; I; I 7]] exactly
     as the baseline did. [specs] indices always lie inside the declared
     record; the [max] keeps the fold as a defensive floor. Field
     projections stay outside the context decode, matching the baseline
     order of bindings before legs. *)
  let arity =
    max record_width
      (List.fold_left (fun acc (_, index, _) -> max acc (index + 1)) 1 specs)
  in
  let envelope_site, envelope_reject =
    match specs with
    | (name, _, _) :: _ ->
        (* A site of its own: reusing the first field's site would record
           the same evidence name twice (envelope and projection). *)
        ( { F.stable_name = "datum-envelope"; loc = (field_site name).loc },
          "pascard: datum field " ^ name ^ " unreadable" )
    | [] -> fail "plan needs at least one datum-bound leg"
  in
  let rec project_fields datum (rest : (string * int * F.datum_element) list)
      ~(ben_var : string option) ~(ddl_var : string option) ~leaf :
      (F.fragment, F.error) result =
    match rest with
    | [] -> leaf ~ben_var ~ddl_var
    | (name, index, element) :: remaining ->
        F.with_datum_field_in_decoded ~datum ~index ~element
          ~site:(field_site name)
          ~reject:("pascard: datum field " ^ name ^ " unreadable")
          ~body:(fun binder ->
            project_fields datum remaining
              ~ben_var:
                (if element = F.Datum_bytes then Some binder else ben_var)
              ~ddl_var:
                (if element = F.Datum_int then Some binder else ddl_var)
              ~leaf)
  in
  let inner =
    get
      (* Lane 61: the checked walk proves the datum constructor tag and
         the record boundary of the pinned VestingDatumV1 type (tag 0,
         width 2), not just Just-vs-Nothing, so a wrong-tag datum, or
         one shorter or longer than the pinned type, rejects here
         instead of deciding by its projections -- while a program
         reading a subset of the datum still accepts the full ledger
         datum. *)
      (F.with_spending_datum_checked ~scope ~context_var:"ctx"
         ~constr_tag:0 ~constr_arity:arity ~site:envelope_site
         ~reject:envelope_reject
         ~body:(fun datum ->
           project_fields datum specs ~ben_var:None ~ddl_var:None
             ~leaf:(fun ~ben_var ~ddl_var ->
               F.with_decoded_context ~purpose:F.Guard_spending ~scope
                 ~context_var:"ctx" ~decoder_use_site:envelope_site
                 ~stable_projection_site:None
                 ~reject:"pascard: script context unreadable"
                 ~body:(fun context -> legs context ~ben_var ~ddl_var))))
  in
  let fragment =
    get
      (F.declare_purpose ~purpose:F.Guard_spending ~scope ~context_var:"ctx"
         ~site:resolved.purpose
         ~reject:"pascard: the script does not run for this purpose"
         ~success:inner)
  in
  (* Lane 63: the discharged guard proves the Spending ScriptInfo payload
     shape the legs leave unread (the spent TxOutRef subtree and the Maybe
     envelope) in its own walk, instead of a separate pre-walk ahead of it.
     The fused gate is unconditional; the teaching datum-bound route
     refuses [--unchecked] outright, so it matches the route contract.
     Datum contents inside Just stay readers' business. *)
  let term = F.term ~payload:true fragment in
  let source_map_locs =
    match F.to_source_map_locs ~output_file fragment with
    | Ok locs -> locs
    | Error error -> fail (F.error_code error ^ ": " ^ F.error_message error)
  in
  let source_map_locs =
    match program_span with
    | None -> source_map_locs
    | Some span ->
        let loc : Cabol_common.Ast.loc =
          {
            filename;
            line_start = span.Surface_ast.start_pos.line;
            line_end = span.Surface_ast.end_pos.line;
            col_start = span.Surface_ast.start_pos.column;
            col_end = span.Surface_ast.end_pos.column;
          }
        in
        {
          source_map_locs with
          loc_map =
            ("_program", loc)
            :: List.filter
                 (fun (n, _) -> not (String.equal n "_program"))
                 source_map_locs.loc_map;
        }
  in
  let program =
    Cps_builder.program ~name:"pascard-datum-bound"
      ~params:[ "ctx" ]
      ~body:(with_context_origins ~context_var:"ctx" ~filename
        ~source:(Option.value source ~default:"") term) ()
  in
  let base = Option.value config ~default:(Backend_config.default ()) in
  let config =
    {
      base with
      language_id;
      language_version;
      pretty = true;
      emit_source_map = true;
      residual_mode = Some Backend_artifacts.Residual;
    }
  in
  let input : Backend_input.t =
    {
      program;
      source_files = [ { path = filename; content = source } ];
      field_strategy = No_fields;
      language_id;
      language_version;
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = Some source_map_locs;
    }
  in
  Compile.compile_from_cps ?requested_optimization config input
