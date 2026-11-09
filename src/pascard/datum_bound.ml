(** Datum-bound vesting residual: one artifact, many agreements.

    Every scalar Cardano leg bakes its operand into the compiled script, so
    a second beneficiary needs a second artifact. This route instead binds
    the operands from the V3 spending datum at run time — the datum shape
    [Constr 0 [B beneficiary; I deadline]] — through
    [Cabol_backend.Residual_sc_fragment]:

    {v
    with_spending_datum_checked             -- one datum walk (Just tag + arity)
      with_datum_field_in_decoded (i)      -- beneficiary PubKeyHash
        with_datum_field_in_decoded (j)    -- deadline PosixTime
          with_decoded_context             -- one ScriptContext/TxInfo decode
            validity_starts_at_or_after_bound_in_context
              signer_present_bound_in_context
                unit_success
    v}
    Lane 61 wraps the whole body in the shared ScriptInfo payload gate
    (spent TxOutRef subtree and Maybe envelope), so an ill-typed outref
    rejects even when no leg reads it.

    Datum-field bindings go outermost (ascending field index), legs
    innermost (signer outer of validity), matching the fragment-composition
    convention the backend test "datum-bound vesting" pins. The route
    carries the S-02 Spending purpose gate via the fragment program itself,
    so a Minting context fails closed without a datum walk. *)

open Cabol_backend

let ( let* ) = Result.bind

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
     the signer gate outermost so the cheapest reject fires first. Both legs
     read the one decoded context, so no ScriptContext/TxInfo walk repeats. *)
  let legs context ~(ben_var : string option) ~(ddl_var : string option) :
      (F.fragment, F.error) result =
    let* valid =
      match ddl_var with
      | None -> Ok done_f
      | Some var ->
          F.validity_starts_at_or_after_bound_in_context ~context
            ~deadline_var:var ~site:(site "validity-bound" 3)
            ~reject:"pascard: validity lower bound is before the datum deadline"
            ~success:done_f
    in
    match ben_var with
    | None -> Ok valid
    | Some var ->
        F.signer_present_bound_in_context ~context ~pkh_var:var
          ~site:(site "signer-bound" 4)
          ~reject:"pascard: datum beneficiary did not sign" ~success:valid ()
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
  (* One shared datum walk, then one decoded context. Lane 61: the
     checked walk proves the datum constructor tag and exact arity (the
     B1 record boundary), not just Just-vs-Nothing, so a wrong-tag, short
     or long datum carrying a readable signer field rejects here instead
     of deciding by its projections. Field projections stay outside the
     context decode, matching the baseline order of bindings before
     legs. *)
  let arity =
    List.fold_left (fun acc (_, index, _) -> max acc (index + 1)) 1 specs
  in
  let envelope_site, envelope_reject =
    match specs with
    | (name, index, _) :: _ ->
        (* A site of its own: reusing the first field's site would record
           the same evidence name twice (envelope and projection). *)
        ( site "datum-envelope" (10 + index),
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
          ~site:(site ("datum-" ^ name) (10 + index))
          ~reject:("pascard: datum field " ^ name ^ " unreadable")
          ~body:(fun binder ->
            project_fields datum remaining
              ~ben_var:
                (if element = F.Datum_bytes then Some binder else ben_var)
              ~ddl_var:
                (if element = F.Datum_int then Some binder else ddl_var)
              ~leaf)
  in
  let fragment =
    get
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
  (* Lane 61: prove the Spending ScriptInfo payload shape the legs leave
     unread (the spent TxOutRef subtree and the Maybe envelope) before
     the body runs. The shared backend gate is unconditional; this legacy
     route refuses [--unchecked] outright, so the wrapper matches the
     route contract. Datum contents inside Just stay readers' business. *)
  let term = F.term fragment in
  let gate_sp =
    Cabol_backend.Cps_builder.synthetic_span ~filename:"pascard-datum-bound"
      ()
  in
  let gated =
    Cabol_backend.Purpose_gate.gate_payload_term ~sp:gate_sp
      ~context_var:"ctx"
      ~reject:"pascard: malformed Spending ScriptInfo payload"
      ~purpose:
        (Cabol_backend.Purpose_gate.of_kernel_purpose
           Cabol_kernel.Script_context.Spending)
      ~body:term
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"pascard-datum-bound"
      ~params:[ "ctx" ] ~body:gated ()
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

