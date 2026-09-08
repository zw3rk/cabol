(** Sealed located/config/source datum-bound core (preprocessor-injected;
    not a library compilation unit / not installed).

    Public {!Datum_bound} keeps the baseline plan signature; this nested
    module adds exact sites, real [to_source_map_locs], and an explicit
    Spending purpose gate for teaching routes. *)

open Cabol_backend

module F = Residual_sc_fragment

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

let compile ?bounds ?config ?(filename = "pascard-datum-bound.pascard") ?output_file
    ?source ?sites ?program_span ~(beneficiary : (string * int) option)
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
  let legs ~(ben_var : string option) ~(ddl_var : string option) : F.fragment =
    let valid =
      match ddl_var with
      | None -> done_f
      | Some var ->
          get
            (F.validity_starts_at_or_after_bound ~scope ~context_var:"ctx"
               ~deadline_var:var ~site:resolved.validity
               ~reject:
                 "pascard: validity lower bound is before the datum deadline"
               ~success:done_f)
    in
    match ben_var with
    | None -> valid
    | Some var ->
        get
          ((match bounds with
           | None -> F.signer_present_bound
           | Some bounds ->
               Enrolled_sc_fragment.signer_present_bound ~bounds
                 ~overflow_site:resolved.signer
                 ~overflow_reject:"pascard: too many signatories")
             ~scope ~context_var:"ctx" ~pkh_var:var
             ~site:resolved.signer
             ~reject:"pascard: datum beneficiary did not sign" ~success:valid)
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
  let rec bind_fields (rest : (string * int * F.datum_element) list)
      ~(ben_var : string option) ~(ddl_var : string option) :
      (F.fragment, F.error) result =
    match rest with
    | [] -> Ok (legs ~ben_var ~ddl_var)
    | (name, index, element) :: remaining ->
        F.with_datum_field ~scope ~context_var:"ctx" ~index ~element
          ~site:(field_site name)
          ~reject:("pascard: datum field " ^ name ^ " unreadable")
          ~body:(fun binder ->
            let ben_var' =
              if element = F.Datum_bytes then Some binder else ben_var
            in
            let ddl_var' =
              if element = F.Datum_int then Some binder else ddl_var
            in
            bind_fields remaining ~ben_var:ben_var' ~ddl_var:ddl_var')
  in
  let inner = get (bind_fields specs ~ben_var:None ~ddl_var:None) in
  let fragment =
    get
      (F.declare_purpose ~purpose:F.Guard_spending ~scope ~context_var:"ctx"
         ~site:resolved.purpose
         ~reject:"pascard: the script does not run for this purpose"
         ~success:inner)
  in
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
    Cabol_backend.Cps_builder.program ~name:"pascard-datum-bound"
      ~params:[ "ctx" ] ~body:(F.term fragment) ()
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
  Compile.compile_from_cps config input
