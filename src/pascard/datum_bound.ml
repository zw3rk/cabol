(** Datum-bound vesting residual: one artifact, many agreements.

    Every scalar Cardano leg bakes its operand into the compiled script, so
    a second beneficiary needs a second artifact. This route instead binds
    the operands from the V3 spending datum at run time — the datum shape
    [Constr 0 [B beneficiary; I deadline]] — through
    [Cabol_backend.Residual_sc_fragment]:

    {v
    with_datum_field (field i, bytes)      -- beneficiary PubKeyHash
      with_datum_field (field j, integer)  -- deadline PosixTime
        validity_starts_at_or_after_bound  -- tx validity ≥ datum deadline
          signer_present_bound            -- datum beneficiary signed
            unit_success
    v}

    Datum-field bindings go outermost (ascending field index), legs
    innermost (signer outer of validity), matching the fragment-composition
    convention the backend test "datum-bound vesting" pins. The route
    carries the S-02 Spending purpose gate via the fragment program itself,
    so a Minting context fails closed without a datum walk. *)

open Cabol_backend

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

(** Compile the datum-bound plan. [beneficiary] / [deadline] carry
    (field name, 0-based index) for the bytes / integer datum fields; at
    least one must be present (the lower guarantees this). *)
let compile_with ?requested_optimization ~(beneficiary : (string * int) option)
    ~(deadline : (string * int) option) () : Compile.compile_outcome =
  let module F = Residual_sc_fragment in
  let fail message = invalid_arg ("pascard datum-bound: " ^ message) in
  if beneficiary = None && deadline = None then
    fail "plan needs at least one datum-bound leg";
  let get = function
    | Ok value -> value
    | Error error -> fail (F.error_message error)
  in
  let loc line : Cabol_common.Ast.loc =
    { filename = "pascard-datum-bound.pascard";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : F.site = { F.stable_name = name; loc = loc line } in
  let scope = get (F.scope "pascard-datum-bound") in
  let done_f = get (F.unit_success ~scope ~site:(site "accept" 5)) in
  (* Legs: validity inner, signer outer — the fragment convention keeps
     the signer gate outermost so the cheapest reject fires first. *)
  let legs ~(ben_var : string option) ~(ddl_var : string option) : F.fragment
      =
    let valid =
      match ddl_var with
      | None -> done_f
      | Some var ->
          get
            (F.validity_starts_at_or_after_bound ~scope ~context_var:"ctx"
               ~deadline_var:var ~site:(site "validity-bound" 3)
               ~reject:
                 "pascard: validity lower bound is before the datum deadline"
               ~success:done_f)
    in
    match ben_var with
    | None -> valid
    | Some var ->
        get
          (F.signer_present_bound ~scope ~context_var:"ctx" ~pkh_var:var
             ~site:(site "signer-bound" 4)
             ~reject:"pascard: datum beneficiary did not sign" ~success:valid)
  in
  (* Bindings outermost-first in ascending field index: field 0 is wrapped
     first and stays in scope for every inner binding and leg. *)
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
          ~site:(site ("datum-" ^ name) (10 + index))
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
  let fragment = get (bind_fields specs ~ben_var:None ~ddl_var:None) in
  let program =
    Cabol_backend.Cps_builder.program ~name:"pascard-datum-bound"
      ~params:[ "ctx" ] ~body:(F.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with
      language_id;
      language_version;
      pretty = true;
      emit_source_map = false;
      residual_mode = Some Backend_artifacts.Residual
    }
  in
  let input : Backend_input.t =
    { program;
      source_files = [];
      field_strategy = No_fields;
      language_id;
      language_version;
      purpose = Some Cabol_kernel.Script_context.Spending;
      source_map_locs = None
    }
  in
  Compile.compile_from_cps ?requested_optimization config input
let compile ~beneficiary ~deadline __p1 =
  compile_with ~beneficiary ~deadline __p1

