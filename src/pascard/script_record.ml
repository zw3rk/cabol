(** The script argument as a record — residual compile route.

    Plutus V3 passes the script **one** argument, and [ScriptContext] is a
    record: binding script arguments is ordinary field projection, not a
    bespoke syntax. The surface this route serves:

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

    Lowering through [Cabol_backend.Residual_sc_fragment]:

    {v
    with_datum_field (field i, bytes)          -- datum bindings, ascending,
      with_datum_field (field j, integer)      --   outermost first
        with_redeemer_value (declared purpose) -- bind-or-nothing
          signer_present_bound                 -- signer outer of validity
            validity_starts_at_or_after_bound
              unit_success
    v}

    Purpose follows the backend's composition rule: the **outermost**
    declared purpose survives, so a datum walk records Spending (a datum
    exists only there) while a redeemer binding under [Guard_minting]
    carries a minting policy that also requires a signature. The declared
    [plutus] target is threaded into [Backend_config.target] verbatim — a
    V1/V2 declaration reaches [compile_from_cps] and surfaces [BE-E011],
    which is the seam proving the declaration is real rather than
    decorative. *)

open Cabol_backend

let language_id = "pascard"

(* W5 / PASC-6 freeze stamp (matches examples/pascard/AUDIT-FREEZE.md). *)
let language_version = "0.1.0-rc1"

let backend_target_of (target : Ast.target_version) : Backend_config.target =
  match target with
  | Ast.Cardano_uplc_v1 -> Backend_config.Cardano_uplc_v1
  | Ast.Cardano_uplc_v2 -> Backend_config.Cardano_uplc_v2
  | Ast.Cardano_uplc_v3 -> Backend_config.Cardano_uplc_v3

(** Parse guarantees the record surface declares spending or minting when a
    redeemer is bound (PASC-E2312 refuses the other four purposes), and a
    datum read implies spending. This maps the declared purpose onto the
    fragment gate. *)
let guard_of_purpose (purpose : Cabol_kernel.Script_context.purpose) :
    Residual_sc_fragment.guard_purpose =
  match purpose with
  | Cabol_kernel.Script_context.Spending ->
      Residual_sc_fragment.Guard_spending
  | Minting -> Residual_sc_fragment.Guard_minting
  | Rewarding | Certifying | Voting | Proposing ->
      (* The fragment gate covers spending and minting only; see
         PASC-E2312 on the parse side. *)
      invalid_arg
        "pascard script-record: the residual purpose gate covers spending \
         and minting only"

(** Compile the script-argument record plan. [signer] / [validity] are the
    plan's operands — [Op_datum] reads the spending datum, [Op_redeemer]
    the bound redeemer, [Op_none] contributes no leg; [redeemer] is the
    declared binding or the explicit ignore. *)
let compile ~(purpose : Cabol_kernel.Script_context.purpose)
    ~(target : Ast.target_version) ~(redeemer : Ast.script_redeemer)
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
