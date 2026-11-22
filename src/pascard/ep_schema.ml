(* EP-PASCARD — the M4 context schema.

   A unit environment becomes the context schema when the program's
   context parameter names one of its records and that record has the
   context shape: three fields whose first is a transaction record and
   whose third is a script-info variant. [resolve] validates the whole
   schema up front and resolves every name, tag, arity and index the
   checker and lowering need; the numbers in the PlutusV3 unit text
   are the single source of truth.

   Two faults: [`Program] (the program's context member does not
   resolve to a context shape; the checker reports E010) and [`Unit]
   (the unit's schema content is broken; the checker reports E012).
   Unit faults point into the unit file; program faults point at the
   program's params. The M4 completion bar: no Plutus V3 tag, arity,
   index or member name in OCaml outside this resolution. What stays
   hardcoded is the locked vocabulary (PaymentKeyHash, PosixTime,
   Data, Bytes, Integer, Boolean), the six purpose names (the kernel
   ontology bridge in [Ep_units]), and the prim table ([Ep_prim]). *)

type error_kind = [ `Program | `Unit ]

type error = { kind : error_kind; message : string; at : Ep_syntax.span }

type case_shape = {
  case_name : string;
  case_tag : int;
  case_fields : (string * Ep_units.field_type) list;
}

type scalar_kind = K_bytes | K_int | K_bytes28 | K_data

type interval = {
  range_tag : int;
  bound_tag : int;
  finite_tag : int;
  closed_tag : int;
}

type leg =
  | Signed_by of { sigs_field : int; sigs_field_name : string }
  | Threshold_count of { sigs_field : int; sigs_field_name : string }
  | Starts_after of {
      range_field : int;
      range_field_name : string;
      interval : interval;
      strict : bool;
    }
  | Value_paid of { outputs_field : int; outputs_field_name : string }
  | Mints_one of { mint_field : int; mint_field_name : string }
  | Mints_asset_at_least of {
      mint_field : int;
      mint_field_name : string;
    }
  | Mints_asset_exactly of {
      mint_field : int;
      mint_field_name : string;
    }
  | Spends_asset_at_least of {
      inputs_field : int;
      inputs_field_name : string;
    }
  | Output_pays_asset_at_least of {
      outputs_field : int;
      outputs_field_name : string;
    }
  | Asset_paid_to_at_least of {
      outputs_field : int;
      outputs_field_name : string;
    }
  | Own_hash_is of {
      inputs_field : int;
      inputs_field_name : string;
    }
  | Withdraws_from of {
      wdrl_field : int;
      wdrl_field_name : string;
    }
  | Withdraws_at_least of {
      wdrl_field : int;
      wdrl_field_name : string;
    }
  | Ends_before of {
      validity_field : int;
      validity_field_name : string;
    }
  | Ends_at_or_before of {
      validity_field : int;
      validity_field_name : string;
    }
  | Output_pays_lovelace_at_least of {
      outputs_field : int;
      outputs_field_name : string;
    }
  | Cert_kind_is
  | Cert_cred_is
  | Voter_kind_is
  | Voter_cred_is
  | Proposal_action_is
  | Proposal_deposit_at_least
  | Authority_spent of { inputs_field : int; inputs_field_name : string }
  | Sha256_preimage
  | Reward_cred_is
  | Sha256_of

type predicate = { prim : Ep_prim.prim; arity : int; leg : leg }

type t = {
  unit_name : string;
  variant_name : string;
  ctx_name : string;
  ctx_tag : int;
  tx_field : int;
  tx_field_name : string;
  re_field : int;
  re_field_name : string;
  si_field : int;
  si_field_name : string;
  tx_name : string;
  tx_tag : int;
  tx_arity : int;
  cases : case_shape list;
  predicates : (string * predicate) list;
}

let canon = String.lowercase_ascii

let find_named get_name xs name =
  List.find_opt
    (fun x -> String.equal (canon (get_name x)) (canon name))
    xs

let program_error at member what =
  Error
    {
      kind = `Program;
      message =
        Printf.sprintf
          "the context parameter must be a context record, not '%s' (%s)"
          member what;
      at;
    }

let unit_error at message = Error { kind = `Unit; message; at }

let scalar_kind_of_scalar : Ep_units.scalar -> scalar_kind = function
  | Ep_units.Bytes -> K_bytes
  | Ep_units.Integer -> K_int
  | Ep_units.Bytes28 -> K_bytes28
  | Ep_units.Int -> K_int
  | Ep_units.Data -> K_data

let scalar_kind_of_field : Ep_units.field_type -> scalar_kind option =
  function
  | Ep_units.F_scalar s -> Some (scalar_kind_of_scalar s)
  | _ -> None

(* --- Payload rules (checked for every script-info case). --- *)

(* An option-typed payload field: exactly two cases, one empty (the
   absent shape) and one with a single opaque payload (the present
   shape). Structural: no case names are assumed. *)
let check_option_payload (variant : Ep_units.variant_shape) :
    (unit, string) result =
  match variant.cases with
  | [ c0; c1 ] ->
      let arities =
        List.sort compare
          (List.map
             (fun (c : Ep_units.variant_case_shape) ->
               List.length c.case_fields)
             [ c0; c1 ])
      in
      if arities <> [ 0; 1 ] then
        Error
          (Printf.sprintf
             "variant '%s' opens no datum: want one empty case and one \
              single-payload case"
             variant.variant_name)
      else
        let present =
          List.find
            (fun (c : Ep_units.variant_case_shape) ->
              List.length c.case_fields = 1)
            [ c0; c1 ]
        in
        (match present.case_fields with
        | [ (_, Ep_units.F_scalar Ep_units.Data) ] -> Ok ()
        | _ ->
            Error
              (Printf.sprintf
                 "variant '%s' opens no datum: the present case must \
                  carry one Data payload"
                 variant.variant_name))
  | _ ->
      Error
        (Printf.sprintf "variant '%s' opens no datum: want exactly two cases"
           variant.variant_name)

let check_payload_field case_name
    (fname, ftype : string * Ep_units.field_type) : (unit, string) result =
  match ftype with
  | Ep_units.F_scalar _ -> Ok ()
  | Ep_units.F_record record ->
      let bad =
        List.find_opt
          (fun (_, f) -> scalar_kind_of_field f = None)
          record.fields
      in
      (match bad with
      | None -> Ok ()
      | Some (n, _) ->
          Error
            (Printf.sprintf "case '%s' field '%s': record '%s' holds '%s', \
                             which the legs cannot read"
               case_name fname record.record_name n))
  | Ep_units.F_variant variant -> (
      match check_option_payload variant with
      | Ok () -> Ok ()
      | Error detail ->
          Error (Printf.sprintf "case '%s' field '%s': %s" case_name fname
                   detail))
  | _ ->
      Error
        (Printf.sprintf
           "case '%s' field '%s' has a type the legs cannot read" case_name
           fname)

(* --- Resolution. --- *)

type gate = {
  gate_tag : int;
  gate_arity : int;
  gate_payload : (int * scalar_kind) list;
  gate_nested : (int * Cabol_common.Purpose_payload.nested) list;
}

let pp_purpose_of_tag tag =
  let open Cabol_common.Purpose_payload in
  List.find_opt
    (fun purpose -> (spec purpose).tag = tag)
    [ Minting; Spending; Rewarding; Certifying; Voting; Proposing ]

(* Table kinds as scalar checks: only the kinds the scalar checker
   proves (bytes, integer, 28-byte hash). Constructors, maps and lists
   descend through [gate_nested], so they contribute nothing here. *)
let table_scalar_kind : Cabol_common.Purpose_payload.kind -> scalar_kind option
    = function
  | Cabol_common.Purpose_payload.Data_bytes -> Some K_bytes
  | Cabol_common.Purpose_payload.Data_int -> Some K_int
  | Cabol_common.Purpose_payload.Data_constr
  | Cabol_common.Purpose_payload.Data_map
  | Cabol_common.Purpose_payload.Data_list ->
      None

(* The named gate validates the scalar payload fields (Data needs no
   check). Lane 48r2 S1/S3: fields whose shape the shared
   [Purpose_payload] table fixes (records, variants, bounded tags) are
   checked from the table; the table is followed only when the declared
   case has exactly the table's arity, otherwise today's scalar
   behavior stays (a custom unit keeps its own lowering). Lane 48r2 S3
   follow-up: a field the declared case leaves opaque (Data, or a
   non-scalar) but the table fixes to a scalar kind (the
   certifying/proposing index, declared Data in the PlutusV3 unit)
   takes the table kind — otherwise a bytes index accepts. Nested
   fields keep only the nested descent; a concretely declared scalar
   keeps only its declared check. *)
let gate_payload (case : case_shape) : (int * scalar_kind) list =
  let open Cabol_common.Purpose_payload in
  let table_fallback =
    match pp_purpose_of_tag case.case_tag with
    | None -> []
    | Some purpose ->
        let table_fields = (spec purpose).fields in
        if List.length case.case_fields <> List.length table_fields then []
        else
          List.filter_map
            (fun (index, (field : field)) ->
              match field.nested with
              | Some _ -> None
              | None -> (
                  match table_scalar_kind field.kind with
                  | None -> None
                  | Some kind -> Some (index, kind)))
            (List.mapi (fun index field -> (index, field)) table_fields)
  in
  let declared_opaque index =
    match List.nth_opt case.case_fields index with
    | None -> true
    | Some (_, ftype) -> (
        match scalar_kind_of_field ftype with
        | None | Some K_data -> true
        | Some _ -> false)
  in
  let fallback =
    List.filter (fun (index, _) -> declared_opaque index) table_fallback
  in
  let declared =
    List.filter_map
      (fun (index, (_, ftype)) ->
        match scalar_kind_of_field ftype with
        | None | Some K_data -> None
        | Some kind -> Some (index, kind))
      (List.mapi (fun index field -> (index, field)) case.case_fields)
  in
  declared @ fallback

let gate_nested (case : case_shape)
    : (int * Cabol_common.Purpose_payload.nested) list =
  let open Cabol_common.Purpose_payload in
  match pp_purpose_of_tag case.case_tag with
  | None -> []
  | Some purpose ->
      let fields = (spec purpose).fields in
      if List.length case.case_fields <> List.length fields then []
      else
        List.filter_map
          (fun (index, (field : field)) ->
            match field.nested with
            | None -> None
            | Some nested -> Some (index, nested))
          (List.mapi (fun index field -> (index, field)) fields)

let gate_of_case (case : case_shape) : gate =
  {
    gate_tag = case.case_tag;
    gate_arity = List.length case.case_fields;
    gate_payload = gate_payload case;
    gate_nested = gate_nested case;
  }

let rec resolve ~(params_at : Ep_syntax.span) ~(context : string)
    ~(unit : Ep_units.unit_env) : (t, error) result =
  let not_context what = program_error params_at context what in
  match Ep_units.find_record unit context with
  | None -> not_context "it names no record here"
  | Some ctx -> (
      match ctx.fields with
      | [
          (tx_name, Ep_units.F_record tx);
          (re_name, Ep_units.F_scalar Ep_units.Data);
          (si_name, Ep_units.F_variant si);
        ] -> (
          match check_routines ~params_at ~unit ~tx with
          | Error _ as e -> e
          | Ok predicates -> (
              match check_cases ~unit si with
              | Error _ as e -> e
              | Ok cases ->
                  Ok
                    {
                      unit_name = unit.unit_name;
                      variant_name = si.variant_name;
                      ctx_name = ctx.record_name;
                      ctx_tag = ctx.constr_tag;
                      tx_field = 0;
                      tx_field_name = tx_name;
                      re_field = 1;
                      re_field_name = re_name;
                      si_field = 2;
                      si_field_name = si_name;
                      tx_name = tx.record_name;
                      tx_tag = tx.constr_tag;
                      tx_arity = List.length tx.fields;
                      cases;
                      predicates;
                    }))
      | _ -> not_context "want three fields (transaction, redeemer, info)")

and check_routines ~params_at ~unit
    ~(tx : Ep_units.record_shape) :
    ((string * predicate) list, error) result =
  let predicates = ref [] in
  let rec go = function
    | [] -> Ok (List.rev !predicates)
    | (routine : Ep_units.unit_routine_env) :: rest -> (
        match Ep_prim.of_name routine.prim_name with
        | None ->
            unit_error routine.at
              (Printf.sprintf
                 "unit '%s' routine '%s' links unknown primitive '%s' \
                  (the locked surface knows %s)"
                 unit.unit_name routine.routine_name routine.prim_name
                 (String.concat " and " Ep_prim.known_names))
        | Some prim ->
            let want_link = Ep_prim.linkage_arity prim in
            let got_link = List.length routine.prim_args in
            if got_link <> want_link then
              unit_error routine.at
                (Printf.sprintf
                   "unit '%s' routine '%s': primitive '%s' takes %d \
                    linkage argument(s), got %d"
                   unit.unit_name routine.routine_name
                   (Ep_prim.name prim) want_link got_link)
            else
              (* Aliases share a prim: each routine resolves its own
                 leg, so nothing is ambiguous. *)
              let want_call = Ep_prim.call_arity prim in
              let got_call = List.length routine.routine_params in
              if got_call <> want_call then
                unit_error routine.at
                  (Printf.sprintf
                     "unit '%s' routine '%s' takes %d parameter(s), got %d"
                     unit.unit_name routine.routine_name want_call got_call)
              else (
                match
                  check_linkage ~unit ~tx routine prim
                with
                | Error _ as e -> e
                | Ok leg ->
                    predicates :=
                      ( routine.routine_name,
                        { prim; arity = got_call; leg } )
                      :: !predicates;
                    go rest))
  in
  match go unit.routines with
  | Error _ as e -> e
  | Ok predicates -> (
      let has prim =
        List.exists (fun (_, p) -> p.prim = prim) predicates
      in
      if not (has Ep_prim.Signatories_member) then
        unit_error params_at
          (Printf.sprintf "unit '%s' links no 'signatories_member' primitive"
             unit.unit_name)
      else if not (has Ep_prim.Interval_lower) then
        unit_error params_at
          (Printf.sprintf "unit '%s' links no 'interval_lower' primitive"
             unit.unit_name)
      else Ok predicates)

and check_linkage ~unit ~(tx : Ep_units.record_shape)
    (routine : Ep_units.unit_routine_env) (prim : Ep_prim.prim) :
    (leg, error) result =
  let field_at name =
    match
      List.find_opt
        (fun (a, _) -> String.equal (canon a) (canon name))
        routine.prim_args
    with
    | Some (_, at) -> at
    | None -> routine.at
  in
  let tx_field_index name =
    let rec go i = function
      | [] -> None
      | (n, f) :: rest ->
          if String.equal (canon n) (canon name) then Some (i, f)
          else go (i + 1) rest
    in
    go 0 tx.fields
  in
  match (prim, routine.prim_args) with
  | Ep_prim.Signatories_member, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_list (Ep_units.F_scalar Ep_units.Bytes28)) ->
          Ok (Signed_by { sigs_field = index; sigs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be a list of \
                PaymentKeyHash"
               unit.unit_name routine.routine_name field))
  | Ep_prim.Value_paid_to_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.outputs ->
          Ok (Value_paid { outputs_field = index; outputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data outputs field \
                at TxInfo index %d (the shared value walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.outputs))
  | Ep_prim.Mints_exactly_one, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.mint ->
          Ok (Mints_one { mint_field = index; mint_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data mint field at \
                TxInfo index %d (the shared mint walk projects that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.mint))
  | Ep_prim.Mints_asset_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.mint ->
          (* Lane 88 r10 (twin 4): the asset-mint leg reads the mint
             Value (the shared asset walk projects that slot, like the
             exactly-one mint walk). *)
          Ok
            (Mints_asset_at_least
               { mint_field = index; mint_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data mint field at \
                TxInfo index %d (the shared asset walk projects that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.mint))
  | Ep_prim.Mints_asset_exactly, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.mint ->
          (* Lane 88 r10 (twin 5): the exact asset-mint read projects
             the same mint-Value slot as the at-least leg. *)
          Ok
            (Mints_asset_exactly
               { mint_field = index; mint_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data mint field at \
                TxInfo index %d (the shared asset walk projects that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.mint))
  | Ep_prim.Spends_asset_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.inputs ->
          (* Lane 88 r10 (twin 6): the input-side asset walk scans the
             inputs list (the shared input-sum walk projects that
             slot). *)
          Ok
            (Spends_asset_at_least
               { inputs_field = index; inputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data inputs field \
                at TxInfo index %d (the shared input-sum walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.inputs))
  | Ep_prim.Output_pays_asset_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.outputs ->
          (* Lane 88 r10 (twin 7): the per-output existence walk scans
             the outputs list (the shared existence walk projects that
             slot). *)
          Ok
            (Output_pays_asset_at_least
               { outputs_field = index; outputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data outputs field \
                at TxInfo index %d (the shared existence walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.outputs))
  | Ep_prim.Asset_paid_to_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.outputs ->
          (* Lane 88 r10 (twin 8): the every-output sum walk scans the
             outputs list (the shared sum walk projects that slot). *)
          Ok
            (Asset_paid_to_at_least
               { outputs_field = index; outputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data outputs field \
                at TxInfo index %d (the shared sum walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.outputs))
  | Ep_prim.Own_hash_is, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.inputs ->
          (* Lane 88 r10 (twin 9): the own-credential walk resolves the
             ScriptInfo reference against the inputs list (the shared
             own-hash walk projects that slot). *)
          Ok (Own_hash_is { inputs_field = index; inputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data inputs field \
                at TxInfo index %d (the shared own-hash walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.inputs))
  | Ep_prim.Withdraws_from, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.wdrl ->
          (* Lane 88 r10 (twin 10): the withdrawals walks scan the
             withdrawals map (the shared withdrawals walks project that
             slot). *)
          Ok
            (Withdraws_from { wdrl_field = index; wdrl_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data withdrawals \
                field at TxInfo index %d (the shared withdrawals walks \
                project that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.wdrl))
  | Ep_prim.Withdraws_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.wdrl ->
          (* Lane 88 r10 (twin 10): the withdrawals walks scan the
             withdrawals map (the shared withdrawals walks project that
             slot). *)
          Ok
            (Withdraws_at_least
               { wdrl_field = index; wdrl_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data withdrawals \
                field at TxInfo index %d (the shared withdrawals walks \
                project that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.wdrl))
  | Ep_prim.Ends_before, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_record _)
        when index = Cabol_common.Plutus_v3.TxInfo.valid_range ->
          (* Lane 88 r10 (twin 11): the upper-bound fence walks project
             the validity range record (the shared fence walks project
             that slot; the walk decodes by fixed V3 indices). *)
          Ok (Ends_before { validity_field = index; validity_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the validity range \
                record at TxInfo index %d (the shared fence walks project \
                that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.valid_range))
  | Ep_prim.Ends_at_or_before, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_record _)
        when index = Cabol_common.Plutus_v3.TxInfo.valid_range ->
          (* Lane 88 r10 (twin 11): the upper-bound fence walks project
             the validity range record (the shared fence walks project
             that slot; the walk decodes by fixed V3 indices). *)
          Ok
            (Ends_at_or_before
               { validity_field = index; validity_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the validity range \
                record at TxInfo index %d (the shared fence walks project \
                that slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.valid_range))
  | Ep_prim.Output_pays_lovelace_at_least, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.outputs ->
          (* Lane 88 r10 (twin 12): the lovelace existence walk scans
             the outputs list (the shared existence walk projects that
             slot). *)
          Ok
            (Output_pays_lovelace_at_least
               { outputs_field = index; outputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data outputs field \
                at TxInfo index %d (the shared existence walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.outputs))
  | Ep_prim.Authority_spent, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_scalar Ep_units.Data)
        when index = Cabol_common.Plutus_v3.TxInfo.inputs ->
          Ok
            (Authority_spent
               { inputs_field = index; inputs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be the Data inputs field \
                at TxInfo index %d (the shared authority walk projects that \
                slot)"
               unit.unit_name routine.routine_name field
               Cabol_common.Plutus_v3.TxInfo.inputs))
  | Ep_prim.Sha256_preimage, [] ->
      (* Capability 5: the sha256 walk projects only the redeemer out
         of the context (the slot is fixed by schema resolution), so
         the empty linkage validates by arity alone. *)
      Ok Sha256_preimage
  | Ep_prim.Reward_cred_is, [] ->
      (* Capability 9: the reward-credential walk projects only the
         ScriptInfo credential out of the context (the slot is fixed
         by schema resolution), so the empty linkage validates by
         arity alone. *)
      Ok Reward_cred_is
  | Ep_prim.Sha256_of, [] ->
      (* Capability 11b: the explicit-preimage sha256 walk takes the
         preimage and digest as call-site operands (bound through the
         bytes-operand walk, like the whole-redeemer digest), so the
         empty linkage validates by arity alone. *)
      Ok Sha256_of
  | Ep_prim.Cert_kind_is, [] ->
      (* Lane 88 r10 (twin 13): the certificate-kind walk projects
         only the Certifying ScriptInfo certificate out of the
         context (the slot is fixed by schema resolution), so the
         empty linkage validates by arity alone. *)
      Ok Cert_kind_is
  | Ep_prim.Cert_cred_is, [] ->
      (* Lane 88 r10 (twin 13): the certificate-credential walk takes
         the expected governing key as a call-site operand (bound
         through the bytes-operand walk, like the stake credential),
         so the empty linkage validates by arity alone. *)
      Ok Cert_cred_is
  | Ep_prim.Voter_kind_is, [] ->
      (* Lane 88 r10 (twin 13): the voter-kind walk projects only the
         Voting ScriptInfo voter out of the context, so the empty
         linkage validates by arity alone. *)
      Ok Voter_kind_is
  | Ep_prim.Voter_cred_is, [] ->
      (* Lane 88 r10 (twin 13): the voter-credential walk takes the
         expected governing key as a call-site operand, so the empty
         linkage validates by arity alone. *)
      Ok Voter_cred_is
  | Ep_prim.Proposal_action_is, [] ->
      (* Lane 88 r10 (twin 13): the governance-action walk projects
         only the Proposing ScriptInfo procedure out of the context,
         so the empty linkage validates by arity alone. *)
      Ok Proposal_action_is
  | Ep_prim.Proposal_deposit_at_least, [] ->
      (* Lane 88 r10 (twin 13): the proposal-deposit walk takes the
         minimum as a call-site integer literal, so the empty linkage
         validates by arity alone. *)
      Ok Proposal_deposit_at_least
  | Ep_prim.Threshold_count, [ (field, _) ] -> (
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_list (Ep_units.F_scalar Ep_units.Bytes28)) ->
          (* Lane 88 r10 (twin 3): the bounded threshold-count leg
             scans the signatory list (the shared bounded
             authorized-signer walk reads that slot). *)
          Ok (Threshold_count { sigs_field = index; sigs_field_name = field })
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be a list of \
                PaymentKeyHash"
               unit.unit_name routine.routine_name field))
  | (Ep_prim.Interval_lower | Ep_prim.Interval_lower_strict),
    [ (field, _); (closed, _) ] -> (
      (* Capability 6: the strict linkage resolves the same range and
         closed-bound case; only the comparison differs (strict), like
         the backend's own [~strict] flag on one validity walk. *)
      let strict =
        match prim with
        | Ep_prim.Interval_lower_strict -> true
        | _ -> false
      in
      match tx_field_index field with
      | None ->
          unit_error (field_at field)
            (Printf.sprintf "unit '%s' routine '%s': '%s' names no '%s' field"
               unit.unit_name routine.routine_name field tx.record_name)
      | Some (index, Ep_units.F_record range) -> (
          match range.fields with
          | [ (_, Ep_units.F_record bound); _ ] -> (
              match bound.fields with
              | [ (_, Ep_units.F_variant ext); (_, Ep_units.F_variant closure) ]
                -> (
                  let finites =
                    List.filter
                      (fun (c : Ep_units.variant_case_shape) ->
                        List.length c.case_fields = 1)
                      ext.cases
                  in
                  match finites with
                  | [ finite ] -> (
                      match finite.case_fields with
                      | [ (_, Ep_units.F_scalar Ep_units.Int) ] -> (
                          match
                            find_named
                              (fun
                                (c : Ep_units.variant_case_shape) ->
                                c.case_name)
                              closure.cases closed
                          with
                          | None ->
                              unit_error (field_at closed)
                                (Printf.sprintf
                                   "unit '%s' routine '%s': '%s' names no \
                                    '%s' case"
                                   unit.unit_name routine.routine_name closed
                                   closure.variant_name)
                          | Some closed_case ->
                              if List.length closed_case.case_fields <> 0 then
                                unit_error (field_at closed)
                                  (Printf.sprintf
                                     "unit '%s' routine '%s': closed case \
                                      '%s' takes no payload"
                                     unit.unit_name routine.routine_name
                                     closed)
                              else
                                Ok
                                  (Starts_after
                                     {
                                       range_field = index;
                                       range_field_name = field;
                                       interval =
                                         {
                                           range_tag = range.constr_tag;
                                           bound_tag = bound.constr_tag;
                                           finite_tag = finite.case_tag;
                                           closed_tag = closed_case.case_tag;
                                         };
                                       strict;
                                     }))
                      | _ ->
                          unit_error routine.at
                            (Printf.sprintf
                               "unit '%s' routine '%s': the finite '%s' case \
                                must carry one PosixTime"
                               unit.unit_name routine.routine_name
                               ext.variant_name))
                  | _ ->
                      unit_error routine.at
                        (Printf.sprintf
                           "unit '%s' routine '%s': variant '%s' must have \
                            exactly one single-payload case"
                           unit.unit_name routine.routine_name
                           ext.variant_name))
              | _ ->
                  unit_error routine.at
                    (Printf.sprintf
                       "unit '%s' routine '%s': bound '%s' must have two \
                        fields (point, closure)"
                       unit.unit_name routine.routine_name bound.record_name))
          | _ ->
              unit_error routine.at
                (Printf.sprintf
                   "unit '%s' routine '%s': range '%s' must have two fields \
                    (lower, upper)"
                   unit.unit_name routine.routine_name range.record_name))
      | Some _ ->
          unit_error (field_at field)
            (Printf.sprintf
               "unit '%s' routine '%s': '%s' must be a validity range record"
               unit.unit_name routine.routine_name field))
  | _ -> failwith "ep_schema: linkage arity checked above"

and check_cases ~unit (si : Ep_units.variant_shape) :
    (case_shape list, error) result =
  let rec go xs acc =
    match xs with
    | [] -> Ok (List.rev acc)
    | (case : Ep_units.variant_case_shape) :: rest ->
        let rec check_fields = function
          | [] -> Ok ()
          | field :: fields -> (
              match check_payload_field case.case_name field with
              | Error detail -> Error detail
              | Ok () -> check_fields fields)
        in
        (match check_fields case.case_fields with
        | Error detail ->
            unit_error case.at
              (Printf.sprintf "unit '%s': %s" unit.unit_name detail)
        | Ok () ->
            go rest
              (( {
                   case_name = case.case_name;
                   case_tag = case.case_tag;
                   case_fields = case.case_fields;
                 }
                 : case_shape )
              :: acc))
  in
  go si.cases []

(* --- Lookups. --- *)

let find_case (schema : t) name =
  find_named (fun (c : case_shape) -> c.case_name) schema.cases name

let find_predicate (schema : t) name =
  match find_named (fun (n, _) -> n) schema.predicates name with
  | None -> None
  | Some (_, predicate) -> Some predicate

let predicate_names (schema : t) : string list =
  List.map (fun (n, _) -> n) schema.predicates

(* The datum opening: the selector-named option field plus every other
   payload field checked in place. Total: the payload rules above
   validated every shape. *)
type datum_check =
  | Check_scalar of scalar_kind
  | Check_record of { name : string; tag : int; kinds : scalar_kind list }

type datum_open = {
  opt_index : int;
  opt_nothing_tag : int;
  opt_nothing_name : string;
  opt_just_tag : int;
  opt_just_name : string;
  checks : (int * datum_check) list;
}

let datum_open (case : case_shape) ~(opt_field : string) : datum_open =
  let opt_index = ref 0 in
  let opt_variant = ref None in
  let checks = ref [] in
  List.iteri
    (fun index (fname, ftype) ->
      if String.equal (canon fname) (canon opt_field) then (
        opt_index := index;
        match ftype with
        | Ep_units.F_variant variant -> opt_variant := Some variant
        | _ -> failwith "ep_schema: datum option checked at cast")
      else
        let check =
          match ftype with
          | Ep_units.F_scalar s -> Check_scalar (scalar_kind_of_scalar s)
          | Ep_units.F_record record ->
              let kinds =
                List.filter_map
                  (fun (_, f) -> scalar_kind_of_field f)
                  record.fields
              in
              Check_record
                { name = record.record_name; tag = record.constr_tag; kinds }
          | _ -> failwith "ep_schema: payload shapes checked at resolve"
        in
        checks := (index, check) :: !checks)
    case.case_fields;
  let variant =
    match !opt_variant with
    | Some variant -> variant
    | None -> failwith "ep_schema: datum option checked at cast"
  in
  let shapes =
    List.map
      (fun (c : Ep_units.variant_case_shape) ->
        (c.case_name, c.case_tag, List.length c.case_fields))
      variant.cases
  in
  let find_arity arity =
    match List.find_opt (fun (_, _, a) -> a = arity) shapes with
    | Some (name, tag, _) -> (name, tag)
    | None -> failwith "ep_schema: option shapes checked at resolve"
  in
  let nothing_name, nothing_tag = find_arity 0 in
  let just_name, just_tag = find_arity 1 in
  {
    opt_index = !opt_index;
    opt_nothing_tag = nothing_tag;
    opt_nothing_name = nothing_name;
    opt_just_tag = just_tag;
    opt_just_name = just_name;
    checks = List.rev !checks;
  }
