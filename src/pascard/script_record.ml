(** The script argument as a record — residual compile route.

    Plutus V3 passes the script **one** argument, and [ScriptContext] is a
    record: binding script arguments is ordinary field projection, not a
    bespoke syntax. Two surfaces lower through this route.

    The m7 record surface:

    {v
    plutus v3
    purpose spending
    type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
    params Context: ScriptContext of VestingDatum
    redeemer _
    begin
      require Context.Tx.SignedBy(Context.Datum.beneficiary);
      require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);
      accept
    end.
    v}

    The m8 narrowing surface — one argument, paths from it, narrowing as
    the single operation that proves a constructor. The purpose line, the
    datum declaration and the ignore marker are gone: narrowing
    [ctx.script] states the purpose, narrowing [datum] discharges the
    Maybe, and a program that reads the redeemer narrows [ctx.redeemer].

    {v
    plutus v3
    type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
    params ctx: ScriptContext
    begin
      with ctx.script as Spending do
        with datum as VestingDatum do
        begin
          require ctx.tx.SignedBy(beneficiary);
          require ctx.tx.Validity.StartsAtOrAfter(deadline);
          accept
        end
    end.
    v}

    Lowering through [Cabol_backend.Residual_sc_fragment]:

    {v
    declare_purpose (narrowed variant)  -- m8 only: the narrowing is the gate
    with_datum_field (field i, bytes)          -- datum bindings, ascending,
      with_datum_field (field j, integer)      --   outermost first
        with_redeemer_value (declared purpose) -- bind-or-nothing
          signer_present_bound                 -- signer outer of validity
            validity_starts_at_or_after_bound
              unit_success
    v}

    Purpose follows the backend's composition rule: the **outermost**
    declared purpose survives. On the m8 surface the [declare_purpose] wrap
    is outermost, so the narrowed variant is the program's purpose whatever
    the inner legs record — which is what makes the narrowing, not a leg's
    incidental purpose, the S-02 gate. On the m7 surface the gate comes
    from the datum walk (a datum exists only under Spending) or the
    redeemer binding's declared purpose, as before. The declared [plutus]
    target is threaded into [Backend_config.target] verbatim — a V1/V2
    declaration reaches [compile_from_cps] and surfaces [BE-E011], which is
    the seam proving the declaration is real rather than decorative. *)

open Cabol_backend

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

let backend_target_of (target : Ast.target_version) : Backend_config.target =
  match target with
  | Ast.Cardano_uplc_v1 -> Backend_config.Cardano_uplc_v1
  | Ast.Cardano_uplc_v2 -> Backend_config.Cardano_uplc_v2
  | Ast.Cardano_uplc_v3 -> Backend_config.Cardano_uplc_v3

(** Parse guarantees the m7 surface declares spending or minting when a
    redeemer is bound (PASC-E2312 refuses the other four purposes), and a
    datum read implies spending. The m8 surface can narrow to any of the
    six variants — [declare_purpose] and the redeemer binding both take
    all six — so the mapping covers them all. *)
let guard_of_purpose (purpose : Cabol_kernel.Script_context.purpose) :
    Residual_sc_fragment.guard_purpose =
  match purpose with
  | Cabol_kernel.Script_context.Spending ->
      Residual_sc_fragment.Guard_spending
  | Minting -> Residual_sc_fragment.Guard_minting
  | Rewarding -> Residual_sc_fragment.Guard_rewarding
  | Certifying -> Residual_sc_fragment.Guard_certifying
  | Voting -> Residual_sc_fragment.Guard_voting
  | Proposing -> Residual_sc_fragment.Guard_proposing

(** Compile the script-argument plan. [signer] / [validity] are the plan's
    operands — [Op_datum] reads the spending datum, [Op_redeemer] the bound
    redeemer, [Op_none] contributes no leg; [redeemer] is the declared
    binding (m7 header or m8 [ctx.redeemer] narrowing) or the implicit
    unread; [gated] is the m8 narrowing surface, whose compile wraps the
    whole composition in [declare_purpose] of the narrowed variant. *)
let compile ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
    ~(gated : bool)
    ~(signer : Lower.bound_operand) ~(validity : Lower.bound_operand) () :
    Compile.compile_outcome =
  let module F = Residual_sc_fragment in
  let fail message = invalid_arg ("pascard script-record: " ^ message) in
  let get = function
    | Ok value -> value
    | Error error -> fail (F.error_message error)
  in
  let loc line : Cabol_common.Ast.loc =
    { filename = "pascard-script-record.pascard";
      line_start = line; line_end = line; col_start = 0; col_end = 0 }
  in
  let site name line : F.site = { F.stable_name = name; loc = loc line } in
  let guard = guard_of_purpose purpose in
  let scope = get (F.scope "pascard-script-record") in
  let done_f = get (F.unit_success ~scope ~site:(site "accept" 5)) in
  let is_datum op = match op with Lower.Op_datum _ -> true | _ -> false in
  let validity_is_datum = is_datum validity in
  let signer_is_datum = is_datum signer in
  (* Legs: validity inner, signer outer — the fragment convention keeps the
     signer gate outermost so the cheapest reject fires first. Each leg
     reads the binder its plan operand names: the datum binder for
     [Op_datum], the redeemer binder for [Op_redeemer]; [Op_none]
     contributes no leg. *)
  let legs ~(ben_var : string option) ~(ddl_var : string option)
      ~(red_var : string option) : F.fragment =
    let valid =
      match (if validity = Lower.Op_redeemer then red_var else ddl_var) with
      | Some var ->
          get
            (F.validity_starts_at_or_after_bound ~scope ~context_var:"ctx"
               ~deadline_var:var
               ~site:
                 (site
                    (if validity_is_datum then "validity-bound"
                     else "validity-redeemer")
                    3)
               ~reject:
                 (if validity_is_datum then
                    "pascard: validity lower bound is before the datum deadline"
                  else
                    "pascard: validity lower bound is before the redeemer \
                     deadline")
               ~success:done_f)
      | None -> done_f
    in
    match (if signer = Lower.Op_redeemer then red_var else ben_var) with
    | Some var ->
        get
          (F.signer_present_bound ~scope ~context_var:"ctx" ~pkh_var:var
             ~site:
               (site
                  (if signer_is_datum then "signer-bound"
                   else "signer-redeemer")
                  4)
             ~reject:
               (if signer_is_datum then
                  "pascard: datum beneficiary did not sign"
                else "pascard: the redeemer's key did not sign")
             ~success:valid)
    | None -> valid
  in
  (* Redeemer binding: wraps the legs so the binder is in scope for the leg
     that reads it. Nothing is wrapped for the explicit ignore. *)
  let with_redeemer (body : string option -> F.fragment) : F.fragment =
    match redeemer with
    | Ast.Redeemer_ignored -> body None
    | Ast.Redeemer_bound { element; _ } -> (
        let element =
          match element with
          | Ast.Redelem_bytes -> F.Datum_bytes
          | Ast.Redelem_int -> F.Datum_int
        in
        (* If a datum leg supplies the same operand, the plan is
           single-source (parse guarantees at most one operand per kind),
           so the binding is simply available to the legs that name it. *)
        F.with_redeemer_value ~purpose:guard ~scope ~context_var:"ctx"
          ~element ~site:(site "redeemer" 2)
          ~reject:"pascard: redeemer unreadable"
          ~body:(fun binder -> Ok (body (Some binder)))
        |> get)
  in
  (* Datum bindings outermost-first in ascending field index, matching the
     fragment-composition convention the backend datum tests pin. *)
  let specs =
    (match signer with
     | Lower.Op_datum (name, index) -> [ (name, index, F.Datum_bytes) ]
     | Lower.Op_none | Lower.Op_redeemer -> [])
    @ (match validity with
       | Lower.Op_datum (name, index) -> [ (name, index, F.Datum_int) ]
       | Lower.Op_none | Lower.Op_redeemer -> [])
    |> List.stable_sort (fun (_, i, _) (_, j, _) -> compare i j)
  in
  let rec bind_fields (rest : (string * int * F.datum_element) list)
      ~(ben_var : string option) ~(ddl_var : string option) :
      (F.fragment, F.error) result =
    match rest with
    | [] -> Ok (with_redeemer (fun red_var -> legs ~ben_var ~ddl_var ~red_var))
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
  (* m8: the narrowing of [ctx.script] is the purpose declaration, so it —
     not whatever a leg records incidentally — gates the program. The
     outermost declared purpose wins, which is exactly why this wrap is
     applied to the finished composition. *)
  let fragment =
    if gated then
      F.declare_purpose ~purpose:guard ~scope ~context_var:"ctx"
        ~site:(site "narrow-gate" 1)
        ~reject:"pascard: the script does not run for this purpose"
        ~success:fragment
      |> get
    else fragment
  in
  let program =
    Cabol_backend.Cps_builder.program ~name:"pascard-script-record"
      ~params:[ "ctx" ] ~body:(F.term fragment) ()
  in
  let config =
    let c = Backend_config.default () in
    { c with
      language_id;
      language_version;
      pretty = true;
      emit_source_map = false;
      residual_mode = Some Backend_artifacts.Residual;
      target = backend_target_of target
    }
  in
  let input : Backend_input.t =
    { program;
      source_files = [];
      field_strategy = No_fields;
      language_id;
      language_version;
      purpose = Some purpose;
      source_map_locs = None
    }
  in
  Compile.compile_from_cps config input
