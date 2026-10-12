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

module C = Cabol_cps.Cps_ast

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

module Cb = Cps_builder

(** Compile the PAS-26 param-bound plan (residual-closure 2026-10-05).

    Same signer/validity residual walks as [compile], but the decoded
    operands come from SCRIPT PARAMETERS (SUB-PARAM-1), not the spending
    datum: the declared parameters are the CPS program's LEADING binders
    ([declared @ ["ctx"]], declaration order, [ctx] final), each decoded
    once at entry — [unBData] for the PaymentKeyHash signer, [unIData] for
    the Integer validity bound — and the deployment sidecar supplies their
    values through [Backend_config.script_params]. The backend substitutes
    the leading binders PRE-optimize and emits the APPLIED instance; the
    instance's own hash is the deployment hash. Without a sidecar the
    compile still succeeds as the full curried audit form — NOT
    deployable — and the caller (Product_compile) attaches the frontend
    audit warning naming the unvalued parameters.

    [declared] is the source's declared parameter list in order (possibly
    supersets of the consumed legs — every declared parameter is a binder
    the sidecar must value, used or not). [signer] / [validity] are the
    consumed parameter names (the lower guarantees they are declared and
    type-matched). *)
let compile_params ?config ~(declared : string list)
    ~(signer : string option) ~(validity : string option) () :
    Compile.compile_outcome =
  let module F = Residual_sc_fragment in
  let fail message = invalid_arg ("pascard param-bound: " ^ message) in
  if declared = [] then fail "plan needs at least one declared parameter";
  if signer = None && validity = None then
    fail "plan needs at least one parameter leg";
  let get = function
    | Ok value -> value
    | Error error -> fail (F.error_message error)
  in
  let loc line : Cabol_common.Ast.loc =
    { filename = "pascard-param-bound.pascard";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : F.site = { F.stable_name = name; loc = loc line } in
  let scope = get (F.scope "pascard-param-bound") in
  let done_f = get (F.unit_success ~scope ~site:(site "accept" 5)) in
  let sp = Cb.synthetic_span ~filename:"pascard-param-bound.pascard" () in
  (* Legs: validity inner, signer outer — the same fragment convention
     [compile] pins (the cheapest reject fires first). *)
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
                 "pascard: validity lower bound is before the parameter \
                  deadline"
               ~success:done_f)
    in
    match ben_var with
    | None -> valid
    | Some var ->
        get
          (F.signer_present_bound ~scope ~context_var:"ctx" ~pkh_var:var
             ~site:(site "signer-bound" 4)
             ~reject:"pascard: the parameter beneficiary did not sign"
             ~success:valid)
  in
  let decoded_name (prm : string) (element : string) : string =
    (* Deliberately not prefixed by the parameter name: the value-level
       tests assert the applied instance keeps no `(lam <param>` binder, so
       generated decode names must never carry the parameter as a leading
       substring after "(lam ". *)
    "decode_" ^ prm ^ "_" ^ element
  in
  let ben_var = Option.map (fun p -> decoded_name p "bytes") signer in
  let ddl_var = Option.map (fun p -> decoded_name p "int") validity in
  let legs_term = F.term (legs ~ben_var ~ddl_var) in
  (* Decode wrappers, outermost-first in declaration order: the signer
     parameter decodes outside the validity parameter, so a bytes refusal
     (wrong type) surfaces before the int decode runs. Unwrapping is
     per-leg: a plan with only one leg wraps only that decode. *)
  let wrap_validity body =
    match validity with
    | None -> body
    | Some prm ->
        let k = "decode_" ^ prm ^ "_k" in
        Cb.letcont sp k [ Option.get ddl_var ] body
          (Cb.prim sp C.PUnIData [ Cb.var sp prm ] k)
  in
  let wrap_signer body =
    match signer with
    | None -> body
    | Some prm ->
        let k = "decode_" ^ prm ^ "_k" in
        Cb.letcont sp k [ Option.get ben_var ] body
          (Cb.prim sp C.PUnBData [ Cb.var sp prm ] k)
  in
  let body = wrap_signer (wrap_validity legs_term) in
  let program =
    Cb.program ~name:"pascard-param-bound" ~params:(declared @ [ "ctx" ])
      ~body ()
  in
  let config =
    let c = Option.value config ~default:(Backend_config.default ()) in
    {
      c with
      language_id;
      language_version;
      pretty = true;
      emit_source_map = false;
      residual_mode = Some Backend_artifacts.Residual;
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
  Compile.compile_from_cps config input

(** Compile the datum-bound plan. [beneficiary] / [deadline] carry
    (field name, 0-based index) for the bytes / integer datum fields; at
    least one must be present (the lower guarantees this). *)
let compile ~(beneficiary : (string * int) option)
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
  Compile.compile_from_cps config input
