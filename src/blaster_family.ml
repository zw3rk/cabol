(** Shared language-agnostic Blaster substrate. See [blaster_family.mli]. *)

open Cabol_common.Ast

type language =
  | Cabol
  | Pascard
  | Adabasic
  | Cardalog
  | Karda
  | Cardaql
  | Uplc_c
  | Spada
  | Forthano
  | Lamada
  | Linada
  | Adatalk
  | Obj_uplc

let language_name = function
  | Cabol -> "cabol"
  | Pascard -> "pascard"
  | Adabasic -> "adabasic"
  | Cardalog -> "cardalog"
  | Karda -> "karda"
  | Cardaql -> "cardaql"
  | Uplc_c -> "uplc-c"
  | Spada -> "spada"
  | Forthano -> "forthano"
  | Lamada -> "lamada"
  | Linada -> "linada"
  | Adatalk -> "adatalk"
  | Obj_uplc -> "obj-uplc"

let language_of_string s =
  match String.lowercase_ascii (String.trim s) with
  | "cabol" -> Some Cabol
  | "pascard" -> Some Pascard
  | "adabasic" -> Some Adabasic
  | "cardalog" -> Some Cardalog
  | "karda" -> Some Karda
  | "cardaql" -> Some Cardaql
  | "uplc-c" | "uplcc" -> Some Uplc_c
  | "spada" -> Some Spada
  | "forthano" -> Some Forthano
  | "lamada" -> Some Lamada
  | "linada" -> Some Linada
  | "adatalk" -> Some Adatalk
  | "obj-uplc" | "objuplc" -> Some Obj_uplc
  | _ -> None

let purpose_of_string s =
  match String.lowercase_ascii (String.trim s) with
  | "spending" | "spend" -> Some Spending
  | "minting" | "mint" -> Some Minting
  | "certifying" | "certify" -> Some Certifying
  | "rewarding" | "reward" -> Some Rewarding
  | "voting" | "vote" -> Some Voting
  | "proposing" | "propose" -> Some Proposing
  | _ -> None

let purpose_name = function
  | Spending -> "spending"
  | Minting -> "minting"
  | Certifying -> "certifying"
  | Rewarding -> "rewarding"
  | Voting -> "voting"
  | Proposing -> "proposing"

type field_kind =
  | PubKeyHash
  | Bytes
  | Integer
  | TokenName
  | PolicyId
  | ScriptHash
  | DatumHash
  | Bool
  | Data_kind

type field_type =
  | Leaf of field_kind
  | Option_t of field_type
  | List_t of field_type * int option
  | Map_t
  | Variant_t of (int * family_field list) list
  | Record_t of family_field list

and family_field = {
  ff_name : string;
  ff_type : field_type;
  ff_index : int option;
  ff_occurs : (int * int) option;
  ff_tag : int option;
}

let leaf_field ?index ?occurs ?tag name kind =
  { ff_name = name; ff_type = Leaf kind; ff_index = index;
    ff_occurs = occurs; ff_tag = tag }

let typed_field ?index ?occurs ?tag name ty =
  { ff_name = name; ff_type = ty; ff_index = index;
    ff_occurs = occurs; ff_tag = tag }

type record_role =
  | Datum_role
  | Redeemer_role
  | TxInfo_role
  | Certificate_role
  | ProposalAction_role
  | Proposal_role
  | StakeCredential_role
  | Voter_role
  | Other_role

type family_record = {
  fr_name : string;
  fr_role : record_role;
  fr_fields : family_field list;
  fr_tag : int option;
}

let mk_record ?tag name role fields =
  { fr_name = name; fr_role = role; fr_fields = fields; fr_tag = tag }

type const_kind =
  | ScriptHash_c
  | KeyHash_c
  | PolicyId_c
  | AssetName_c
  | DatumHash_c
  | Data_c
  | Address_c of bool
  | Utxo_c

type family_const = { fc_name : string; fc_kind : const_kind; fc_value : string }

type txinfo_bound = {
  tb_field : int;
  tb_name : string;
  tb_min : int;
  tb_max : int;
}

type schema = {
  records : family_record list;
  constants : family_const list;
  txinfo_bounds : txinfo_bound list;
}

let empty_schema = { records = []; constants = []; txinfo_bounds = [] }

let same a b = String.equal (String.uppercase_ascii a) (String.uppercase_ascii b)

(* ------------------------------------------------------------------ *)
(* Schema -> CABOL data descriptions                                  *)
(* ------------------------------------------------------------------ *)

let loc0 filename =
  { filename; line_start = 1; line_end = 1; col_start = 1; col_end = 1 }

let mk_desc ~loc ~name ?picture ?usage ?index ?tag ?map_of
    ?(occurs = None) ?(depends = None) ?(dynamic = false) subs =
  {
    level = Level10;
    name;
    picture;
    usage;
    occurs;
    value = None;
    redefines = None;
    field_index = index;
    map_of;
    tag = Option.map (fun t -> (TagNumber t, loc)) tag;
    optional_item = false;
    declared_type = None;
    occurs_dynamic = dynamic;
    occurs_depending = depends;
    subordinates = subs;
  }

let leaf_picture_usage = function
  | PubKeyHash -> (Some "X(56)", Some (Blockchain PKH))
  | Bytes -> (Some "X", Some OctetVector)
  | Integer -> (Some "S9(18)", Some Comp5)
  | Bool -> (Some "S9(18)", Some Comp5)
  | TokenName -> (Some "X(64)", Some (Blockchain AssetName))
  | PolicyId -> (Some "X(56)", Some (Blockchain PolicyId))
  | ScriptHash -> (Some "X(56)", Some (Blockchain ScriptHash))
  | DatumHash -> (Some "X(64)", Some (Blockchain DatumHash))
  | Data_kind -> (None, Some Data)

let occurs_parts ~name ff_occurs =
  match ff_occurs with
  | Some (mn, mx) ->
      (Some (mx, None), (if mn < mx then Some (mn, name ^ "-COUNT") else None), false)
  | None -> (None, None, false)

let rec field_to_desc loc (ff : family_field) : data_entry node =
  let node_of ty =
    match ty with
    | Leaf kind ->
        let picture, usage = leaf_picture_usage kind in
        let occurs, depends, dynamic = occurs_parts ~name:ff.ff_name ff.ff_occurs in
        mk_desc ~loc ~name:ff.ff_name ?picture ?usage ?index:ff.ff_index
          ?tag:ff.ff_tag ~occurs ~depends ~dynamic []
    | Option_t inner ->
        (* One Constr field whose payload is the inner field. *)
        let inner_node =
          field_to_node loc
            { ff with ff_type = inner; ff_index = None; ff_occurs = None;
                      ff_tag = None }
        in
        let occurs, depends, dynamic = occurs_parts ~name:ff.ff_name ff.ff_occurs in
        mk_desc ~loc ~name:ff.ff_name ?index:ff.ff_index ?tag:ff.ff_tag
          ~occurs ~depends ~dynamic [ inner_node ]
    | List_t (inner, maxo) ->
        let occurs, depends, dynamic =
          match ff.ff_occurs with
          | Some _ -> occurs_parts ~name:ff.ff_name ff.ff_occurs
          | None -> (
              match maxo with
              | Some mx -> (Some (mx, None), None, false)
              | None -> (None, None, true))
        in
        (match inner with
        | Leaf kind ->
            let picture, usage = leaf_picture_usage kind in
            mk_desc ~loc ~name:ff.ff_name ?picture ?usage ?index:ff.ff_index
              ?tag:ff.ff_tag ~occurs ~depends ~dynamic []
        | _ ->
            let inner_node =
              field_to_node loc
                { ff with ff_type = inner; ff_index = None; ff_occurs = None;
                          ff_tag = None }
            in
            mk_desc ~loc ~name:ff.ff_name ?index:ff.ff_index ?tag:ff.ff_tag
              ~occurs ~depends ~dynamic [ inner_node ])
    | Map_t ->
        let occurs, depends, dynamic = occurs_parts ~name:ff.ff_name ff.ff_occurs in
        mk_desc ~loc ~name:ff.ff_name ~usage:Data ?index:ff.ff_index
          ?tag:ff.ff_tag ~occurs ~depends ~dynamic
          ~map_of:{ key_type = MapBytestring; value_type = MapData } []
    | Variant_t arms ->
        let subs =
          List.concat_map
            (fun (arm_tag, fields) ->
              List.map
                (fun f ->
                  field_to_desc loc { f with ff_tag = Some arm_tag })
                fields)
            arms
        in
        let occurs, depends, dynamic = occurs_parts ~name:ff.ff_name ff.ff_occurs in
        mk_desc ~loc ~name:ff.ff_name ?index:ff.ff_index
          ~occurs ~depends ~dynamic subs
    | Record_t fields ->
        let occurs, depends, dynamic = occurs_parts ~name:ff.ff_name ff.ff_occurs in
        mk_desc ~loc ~name:ff.ff_name ?index:ff.ff_index ?tag:ff.ff_tag
          ~occurs ~depends ~dynamic
          (List.map (field_to_desc loc) fields)
  in
  { node = DataDescription (node_of ff.ff_type); loc }

and field_to_node loc ff = field_to_desc loc ff

let record_group_desc loc (rec_ : family_record) : data_description =
  { (mk_desc ~loc ~name:rec_.fr_name ?tag:rec_.fr_tag [])
    with subordinates = List.map (field_to_desc loc) rec_.fr_fields }

let filler_desc () =
  leaf_field "FILLER" Bytes

let find_role records role =
  List.find_opt (fun r -> r.fr_role = role) records

let bound_field_desc loc (b : txinfo_bound) : data_entry node =
  let depends =
    if b.tb_min < b.tb_max then Some (b.tb_min, b.tb_name ^ "-COUNT") else None
  in
  { node =
      DataDescription
        (mk_desc ~loc ~name:b.tb_name ~index:b.tb_field
           ~occurs:(Some (b.tb_max, None)) ~depends []);
    loc }

let program_of_family ~language:_ ~filename ~contract_id ~purpose ~schema
    ~theorems =
  let loc = loc0 filename in
  let records = schema.records in
  (* TxInfo children: typed TxInfo-role fields first, then the explicit
     OCCURS bounds for field indexes they do not already cover. *)
  let txinfo_fields =
    List.concat_map
      (fun r -> if r.fr_role = TxInfo_role then r.fr_fields else []) records
  in
  let covered =
    List.filter_map (fun f -> f.ff_index) txinfo_fields
  in
  let tx_children =
    List.map (field_to_desc loc) txinfo_fields
    @ List.filter_map
        (fun b ->
          if List.mem b.tb_field covered then None
          else Some (bound_field_desc loc b))
        schema.txinfo_bounds
  in
  let tx_group =
    { node =
        DataDescription
          { (mk_desc ~loc ~name:"TX-INFO" [] ) with subordinates = tx_children };
      loc }
  in
  let redeemer_group =
    match find_role records Redeemer_role with
    | Some r -> { node = DataDescription (record_group_desc loc r); loc }
    | None ->
        let name = "REDEEMER" in
        { node =
            DataDescription
              { (mk_desc ~loc ~name [])
                with subordinates = [ field_to_desc loc (filler_desc ()) ] };
          loc }
  in
  let payload_groups =
    let roles =
      [ Datum_role; Certificate_role; ProposalAction_role; Proposal_role;
        StakeCredential_role; Voter_role ]
    in
    let present =
      List.filter_map
        (fun role ->
          Option.map
            (fun r -> { node = DataDescription (record_group_desc loc r); loc })
            (find_role records role))
        roles
    in
    if present = [] then
      [ { node =
            DataDescription
              { (mk_desc ~loc ~name:"DATUM" [])
                with subordinates = [ field_to_desc loc (filler_desc ()) ] };
          loc } ]
    else present
  in
  let script_info_group =
    { node =
        DataDescription
          { (mk_desc ~loc ~name:"SCRIPT-INFO" [])
            with subordinates = payload_groups };
      loc }
  in
  let context_record =
    ( "SCRIPT-CONTEXT",
      loc,
      [ tx_group; redeemer_group; script_info_group ] )
  in
  (* Other-role records ride as reference-input records (skipped by the
     positional role resolution, found by the reference-input field
     discovery), exactly as CABOL LINKAGE extra 01s do. *)
  let other_records =
    List.filter (fun r -> r.fr_role = Other_role) records
  in
  let other_linkage =
    List.map
      (fun r ->
        (r.fr_name, loc, List.map (field_to_desc loc) r.fr_fields))
      other_records
  in
  let reference_scripts, reference_inputs =
    let scripts = ref [] and inputs = ref [] in
    let push_script s = scripts := s :: !scripts in
    List.iter
      (fun (c : family_const) ->
        match c.fc_kind with
        | ScriptHash_c -> push_script (SelectScript (c.fc_name, c.fc_value))
        | KeyHash_c -> push_script (SelectKeyHash (c.fc_name, c.fc_value))
        | PolicyId_c ->
            push_script (SelectBytes (c.fc_name, SelectPolicyId, c.fc_value))
        | AssetName_c ->
            push_script (SelectBytes (c.fc_name, SelectAssetName, c.fc_value))
        | DatumHash_c ->
            push_script (SelectBytes (c.fc_name, SelectDatumHash, c.fc_value))
        | Data_c -> push_script (SelectData (c.fc_name, c.fc_value))
        | Address_c is_script ->
            push_script
              (SelectAddress
                 ( c.fc_name,
                   (if is_script then SelectScriptAddress else SelectKeyAddress),
                   c.fc_value ))
        | Utxo_c -> inputs := SelectUtxo (c.fc_name, c.fc_value) :: !inputs)
      schema.constants;
    (List.rev !scripts, List.rev !inputs)
  in
  let reference_inputs =
    reference_inputs
    @ List.map
        (fun r -> SelectReferenceInput (r.fr_name, ScriptHashLiteral "", []))
        other_records
  in
  {
    identification =
      { node =
          {
            contract_id;
            author = None;
            version = None;
            date_written = None;
            contract_hash = None;
            minting_policy = None;
            script_purpose = Named purpose;
            script_purpose_declared = true;
          };
        loc };
    environment =
      { node =
          {
            compiler_target = CardanoUplcV3;
            check_directives = [];
            decimal_point_is_comma = false;
            reference_scripts;
            reference_inputs;
          };
        loc };
    data =
      { node =
          {
            working_storage = [];
            ledger_storage = [];
            witness_storage = [];
            linkage_records = context_record :: other_linkage;
          };
        loc };
    verification = { node = { blaster_theorems = theorems }; loc };
    procedure =
      { node = { paragraphs = []; entry_points = []; procedure_using = None };
        loc };
    end_contract_name = contract_id;
    script_parameters = [];
    write_spans = [];
    write_span_stmts = [];
    function_call_spans = [];
    read_operand_spans = [];
    read_qual_chains = [];
    occ_identities = [];
  }

let emit_project ~language ~contract_id ~purpose ~records ~constants ~occurs
    ~theorems ~uplc_text ~flat_bytes ?(prep_fuel = 10000)
    ?(solver_timeout = 10) ~output_dir () =
  if theorems = [] then
    failwith
      (Printf.sprintf
         "%s blaster: no theorem declared in the source; declare an \
          authentic-lineage theorem surface (see the language's blaster \
          usage) before running blaster"
         (language_name language));
  let schema = { records; constants; txinfo_bounds = occurs } in
  let program =
    program_of_family ~language ~filename:"" ~contract_id ~purpose ~schema
      ~theorems
  in
  Blaster_scaffold_internal.generate_with_prep_fuel ~prep_fuel ~solver_timeout
    ~program ~uplc_text ~flat_bytes ~output_dir

(* ------------------------------------------------------------------ *)
(* Referenced-field discovery                                         *)
(* ------------------------------------------------------------------ *)

let referenced_fields ~datum_record ~redeemer_record theorems =
  let datum_ints = ref [] and datum_all = ref [] in
  let red_ints = ref [] and red_all = ref [] in
  let push r x = if not (List.exists (same x) !r) then r := !r @ [ x ] in
  let rec walk_operand ~int_ctx = function
    | OpQualified (field, record) ->
        if same record datum_record then begin
          push datum_all field;
          if int_ctx then push datum_ints field
        end else if same record redeemer_record then begin
          push red_all field;
          if int_ctx then push red_ints field
        end
    | OpQualifiedMulti (field, records) ->
        (* The record qualifier is the last chain element. *)
        (match List.rev records with
        | [] -> ()
        | record :: _ -> walk_operand ~int_ctx (OpQualified (field, record)))
    | OpFunctionCall (fn, args) ->
        let int_ctx =
          match String.uppercase_ascii fn with
          | "EQ-INTEGER" | "LT-INTEGER" | "LE-INTEGER" | "ADD-INTEGER"
          | "SUBTRACT-INTEGER" | "MULTIPLY-INTEGER" | "DIVIDE-INTEGER"
          | "MOD-INTEGER" | "LESS-THAN-INTEGER" | "LESS-THAN-EQUALS-INTEGER" ->
              true
          | "EQ-BYTESTRING" | "EQ-DATA" | "EQUALS-BYTES" | "EQUALS-BYTESTRING"
          | "VERIFY-ED25519-SIGNATURE" | "VERIFY-ED25519" | "SERIALISE-DATA"
          | "SERIALIZE-DATA" | "BLAKE2B-224" | "BLAKE2B-256" | "SHA2-256"
          | "SHA3-256" | "KECCAK-256" | "LENGTH-BYTESTRING" | "DATA-CONSTR-TAG"
          | "DATA-CONSTR-FIELD-DATA" | "APPEND-BYTESTRING" | "SLICE-BYTESTRING"
          | "CONS-BYTESTRING" | "INDEX-BYTESTRING" | "REPLICATE-BYTE" ->
              false
          | _ -> int_ctx
        in
        List.iter (walk_operand ~int_ctx) args
    | OpArrayAccess (_, args) -> List.iter (walk_operand ~int_ctx) args
    | OpQualifiedArray (_, _, args) -> List.iter (walk_operand ~int_ctx) args
    | OpIdentifier _ | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _ ->
        ()
  in
  let walk_call ~int_default op =
    match op with
    | OpFunctionCall (fn, args) ->
        let int_ctx =
          match String.uppercase_ascii fn with
          | "EQ-INTEGER" | "LT-INTEGER" | "LE-INTEGER" | "ADD-INTEGER"
          | "SUBTRACT-INTEGER" ->
              true
          | "EQ-BYTESTRING" | "EQ-DATA" | "EQUALS-BYTES" | "EQUALS-BYTESTRING"
          | "VERIFY-ED25519-SIGNATURE" | "VERIFY-ED25519" | "SERIALISE-DATA"
          | "SERIALIZE-DATA" | "BLAKE2B-224" | "BLAKE2B-256" | "SHA2-256"
          | "SHA3-256" | "KECCAK-256" | "LENGTH-BYTESTRING" | "DATA-CONSTR-TAG"
          | "DATA-CONSTR-FIELD-DATA" -> false
          | _ -> int_default
        in
        List.iter (walk_operand ~int_ctx) args
    | other -> walk_operand ~int_ctx:int_default other
  in
  let wi = walk_operand ~int_ctx:true and wb = walk_operand ~int_ctx:false in
  let rec walk_pred = function
    | BlasterTransactionSignedBy op -> wb op
    | BlasterTransactionSignedByAtLeast (ops, n) ->
        List.iter wb ops; wi n
    | BlasterTransactionFeeIs op -> wi op
    | BlasterTransactionFeeCompare (_, op) -> wi op
    | BlasterValidityRangeStartAfter op -> wi op
    | BlasterValidityRangeStartBefore op -> wi op
    | BlasterValidityRangeEndAfter op -> wi op
    | BlasterValidityRangeEndBefore op -> wi op
    | BlasterFunctionBoolIs (op, _) ->
        walk_call ~int_default:true op
    | BlasterCurrentDatumDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentRedeemerDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentCertificateDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentProposalActionDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentProposalDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentStakeCredentialDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentVoterDataFieldCompare (_, _, op) -> wi op
    | BlasterCurrentCertIndexCompare (_, op) -> wi op
    | BlasterCurrentProposalIndexCompare (_, op) -> wi op
    | BlasterInputsContainCount (op, e) -> wb op; walk_count wi e
    | BlasterReferenceInputsContainCount (op, e) -> wb op; walk_count wi e
    | BlasterInputsAtScriptHashCount (op, e) -> wb op; walk_count wi e
    | BlasterReferenceInputsAtScriptHashCount (op, e) -> wb op; walk_count wi e
    | BlasterOutputsAtScriptHashCount (op, e) -> wb op; walk_count wi e
    | BlasterInputsAtAddressCount (op, e) -> wb op; walk_count wi e
    | BlasterReferenceInputsAtAddressCount (op, e) -> wb op; walk_count wi e
    | BlasterOutputsAtAddressCount (op, e) -> wb op; walk_count wi e
    | BlasterInputsAtScriptHashAssetCount (h, p, n, e) ->
        wb h; wb p; wb n; walk_count wi e
    | BlasterReferenceInputsAtScriptHashAssetCount (h, p, n, e) ->
        wb h; wb p; wb n; walk_count wi e
    | BlasterOutputsAtScriptHashAssetCount (h, p, n, e) ->
        wb h; wb p; wb n; walk_count wi e
    | BlasterInputsAtAddressAssetCount (h, p, n, e) ->
        wb h; wb p; wb n; walk_count wi e
    | BlasterReferenceInputsAtAddressAssetCount (h, p, n, e) ->
        wb h; wb p; wb n; walk_count wi e
    | BlasterOutputsAtAddressAssetCount (h, p, n, e) ->
        wb h; wb p; wb n; walk_count wi e
    | BlasterInputsAtScriptHashAssetTotalQuantity (h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | BlasterReferenceInputsAtScriptHashAssetTotalQuantity (h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | BlasterOutputsAtScriptHashAssetTotalQuantity (h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | BlasterInputsAtAddressAssetTotalQuantity (h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | BlasterReferenceInputsAtAddressAssetTotalQuantity (h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | BlasterOutputsAtAddressAssetTotalQuantity (h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | BlasterInputsAtScriptHashLovelaceTotalQuantity (h, q) -> wb h; wi q
    | BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity (h, q) ->
        wb h; wi q
    | BlasterOutputsAtScriptHashLovelaceTotalQuantity (h, q) -> wb h; wi q
    | BlasterInputsAtAddressLovelaceTotalQuantity (h, q) -> wb h; wi q
    | BlasterReferenceInputsAtAddressLovelaceTotalQuantity (h, q) -> wb h; wi q
    | BlasterOutputsAtAddressLovelaceTotalQuantity (h, q) -> wb h; wi q
    | BlasterInputsAtScriptHashLovelaceAtLeastCount (h, m, e) ->
        wb h; wi m; walk_count wi e
    | BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount (h, m, e) ->
        wb h; wi m; walk_count wi e
    | BlasterOutputsAtScriptHashLovelaceAtLeastCount (h, m, e) ->
        wb h; wi m; walk_count wi e
    | BlasterInputsAtAddressLovelaceAtLeastCount (h, m, e) ->
        wb h; wi m; walk_count wi e
    | BlasterReferenceInputsAtAddressLovelaceAtLeastCount (h, m, e) ->
        wb h; wi m; walk_count wi e
    | BlasterOutputsAtAddressLovelaceAtLeastCount (h, m, e) ->
        wb h; wi m; walk_count wi e
    | BlasterMintCurrentPolicyAssetCount e -> walk_count wi e
    | BlasterMintPolicyAssetCount (p, e) -> wb p; walk_count wi e
    | BlasterMintCurrentPolicyTotalQuantity q -> wi q
    | BlasterMintCurrentPolicyAssetTotalQuantity (n, q) -> wb n; wi q
    | BlasterMintAssetTotalQuantity (p, n, q) -> wb p; wb n; wi q
    | BlasterOutputAtAddressLovelaceAtLeast (_, a, m) -> wb a; wi m
    | BlasterCurrentDatumDataFieldEquals (_, op)
    | BlasterCurrentRedeemerDataFieldEquals (_, op) -> (
        match op with OpInteger _ -> wi op | _ -> wb op)
    | BlasterCurrentDatumConstrTagIs op
    | BlasterCurrentRedeemerConstrTagIs op -> wi op
    | BlasterCurrentDatumDataFieldConstrTagIs (_, op)
    | BlasterCurrentRedeemerDataFieldConstrTagIs (_, op) -> wi op
    | BlasterCurrentSpendingUtxoIs op -> wb op
    | BlasterCurrentSpendingUtxoIsInput _ -> ()
    | BlasterInputsAtScriptHashDatumFieldEqualsCount (h, _, rhs, e)
    | BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount (h, _, rhs, e)
    | BlasterOutputsAtScriptHashDatumFieldEqualsCount (h, _, rhs, e)
    | BlasterInputsAtAddressDatumFieldEqualsCount (h, _, rhs, e)
    | BlasterReferenceInputsAtAddressDatumFieldEqualsCount (h, _, rhs, e)
    | BlasterOutputsAtAddressDatumFieldEqualsCount (h, _, rhs, e) -> (
        wb h;
        (match rhs with OpInteger _ -> wi rhs | _ -> wb rhs);
        walk_count wi e)
    | BlasterInputsAtScriptHashDatumFieldCompareCount (h, _, _, rhs, e)
    | BlasterReferenceInputsAtScriptHashDatumFieldCompareCount (h, _, _, rhs, e)
    | BlasterOutputsAtScriptHashDatumFieldCompareCount (h, _, _, rhs, e)
    | BlasterInputsAtAddressDatumFieldCompareCount (h, _, _, rhs, e)
    | BlasterReferenceInputsAtAddressDatumFieldCompareCount (h, _, _, rhs, e)
    | BlasterOutputsAtAddressDatumFieldCompareCount (h, _, _, rhs, e) ->
        wb h; wi rhs; walk_count wi e
    | BlasterInputsAtScriptHashDatumFieldConstrTagCount (h, _, rhs, e)
    | BlasterReferenceInputsAtScriptHashDatumFieldConstrTagCount (h, _, rhs, e)
    | BlasterOutputsAtScriptHashDatumFieldConstrTagCount (h, _, rhs, e)
    | BlasterInputsAtAddressDatumFieldConstrTagCount (h, _, rhs, e)
    | BlasterReferenceInputsAtAddressDatumFieldConstrTagCount (h, _, rhs, e)
    | BlasterOutputsAtAddressDatumFieldConstrTagCount (h, _, rhs, e) ->
        wb h; wi rhs; walk_count wi e
    | BlasterInputsAtScriptHashDatumFromCount (h, _, repls, e)
    | BlasterReferenceInputsAtScriptHashDatumFromCount (h, _, repls, e)
    | BlasterOutputsAtScriptHashDatumFromCount (h, _, repls, e)
    | BlasterInputsAtAddressDatumFromCount (h, _, repls, e)
    | BlasterReferenceInputsAtAddressDatumFromCount (h, _, repls, e)
    | BlasterOutputsAtAddressDatumFromCount (h, _, repls, e) ->
        wb h;
        List.iter
          (fun r ->
            push datum_all r.replace_field;
            wb r.replace_value)
          repls;
        walk_count wi e
    | BlasterInputAtScriptHash (_, h) | BlasterOutputAtScriptHash (_, h) ->
        wb h
    | BlasterOutputAtAddress (_, h) -> wb h
    | BlasterInputAtScriptHashDatumFieldEquals (_, h, _, rhs)
    | BlasterOutputAtScriptHashDatumFieldEquals (_, h, _, rhs) -> (
        wb h;
        match rhs with OpInteger _ -> wi rhs | _ -> wb rhs)
    | BlasterInputAtScriptHashLovelaceTotalQuantity (_, h, q)
    | BlasterOutputAtScriptHashLovelaceTotalQuantity (_, h, q) ->
        wb h; wi q
    | BlasterInputAtScriptHashAssetTotalQuantity (_, h, p, n, q)
    | BlasterOutputAtScriptHashAssetTotalQuantity (_, h, p, n, q)
    | BlasterOutputAtAddressAssetTotalQuantity (_, h, p, n, q) ->
        wb h; wb p; wb n; wi q
    | _ -> ()
  and walk_count wi = function
    | BlasterCountExactly op -> wi op
    | BlasterCountAtLeast op -> wi op
  in
  List.iter
    (fun t ->
      match t.node.conclusion with
      | BlasterAcceptsImplies ps | BlasterPredicatesImplyAccepts ps ->
          List.iter walk_pred ps)
    theorems;
  let refs ints all =
    List.map
      (fun f -> (f, if List.exists (same f) ints then Integer else Bytes))
      all
  in
  (refs !datum_ints !datum_all, refs !red_ints !red_all)

let augment_schema ~datum_record ~redeemer_record schema theorems =
  let datum_refs, redeemer_refs =
    referenced_fields ~datum_record ~redeemer_record theorems
  in
  let ensure records role name refs =
    let existing =
      match List.find_opt (fun r -> r.fr_role = role || same r.fr_name name) records with
      | Some r -> Some r
      | None -> None
    in
    let have = match existing with Some r -> r.fr_fields | None -> [] in
    let missing =
      List.filter_map
        (fun (fname, kind) ->
          if List.exists (fun f -> same f.ff_name fname) have then None
          else Some (leaf_field fname kind))
        refs
    in
    match existing with
    | Some r ->
        let r' = { r with fr_fields = r.fr_fields @ missing } in
        List.map (fun x -> if x.fr_role = role || same x.fr_name name then r' else x) records
    | None ->
        if missing = [] then records
        else
          { fr_name = name; fr_role = role; fr_fields = missing; fr_tag = None }
          :: records
  in
  let records = ensure schema.records Datum_role datum_record datum_refs in
  let records = ensure records Redeemer_role redeemer_record redeemer_refs in
  { schema with records }

(* ------------------------------------------------------------------ *)
(* Shared predicate constructors                                      *)
(* ------------------------------------------------------------------ *)

let comparison_of_string = function
  | "=" | "==" -> Some Equal
  | "<>" | "!=" -> Some NotEqual
  | "<" -> Some LessThan
  | ">" -> Some GreaterThan
  | "<=" | "=<" -> Some NotGreaterThan
  | ">=" -> Some NotLessThan
  | _ -> None

let compare_predicate l op r =
  match op with
  | Equal -> BlasterFunctionBoolIs (OpFunctionCall ("EQ-INTEGER", [ l; r ]), true)
  | NotEqual ->
      BlasterFunctionBoolIs (OpFunctionCall ("EQ-INTEGER", [ l; r ]), false)
  | LessThan -> BlasterFunctionBoolIs (OpFunctionCall ("LT-INTEGER", [ l; r ]), true)
  | GreaterThan ->
      BlasterFunctionBoolIs (OpFunctionCall ("LT-INTEGER", [ r; l ]), true)
  | NotGreaterThan ->
      BlasterFunctionBoolIs (OpFunctionCall ("LE-INTEGER", [ l; r ]), true)
  | NotLessThan ->
      BlasterFunctionBoolIs (OpFunctionCall ("LE-INTEGER", [ r; l ]), true)

let equality_predicate fn l r =
  BlasterFunctionBoolIs (OpFunctionCall (fn, [ l; r ]), true)

let start_after op = BlasterValidityRangeStartAfter op
let start_before op = BlasterValidityRangeStartBefore op
let end_after op = BlasterValidityRangeEndAfter op
let end_before op = BlasterValidityRangeEndBefore op

let start_ge op =
  BlasterValidityRangeStartAfter
    (OpFunctionCall ("SUBTRACT-INTEGER", [ op; OpInteger 1 ]))

let end_le op =
  BlasterValidityRangeEndBefore
    (OpFunctionCall ("ADD-INTEGER", [ op; OpInteger 1 ]))

(* ------------------------------------------------------------------ *)
(* Authentic-lineage theorem surfaces                                 *)
(* ------------------------------------------------------------------ *)

type surface = {
  stripped : string;
  theorems : blaster_theorem node list;
  schema : schema;
  purpose : script_purpose option;
}

exception Surface of string

let boom msg = raise (Surface msg)

let contract_id_of_filename path =
  let base = Filename.basename path in
  let base =
    try Filename.chop_extension base with Invalid_argument _ -> base
  in
  let buf = Buffer.create (String.length base) in
  String.iter
    (fun c ->
      if
        (c >= 'A' && c <= 'Z')
        || (c >= 'a' && c <= 'z')
        || (c >= '0' && c <= '9')
        || c = '_' || c = '-'
      then Buffer.add_char buf c
      else Buffer.add_char buf '_')
    base;
  let s = Buffer.contents buf in
  if s = "" then "CONTRACT" else s

let blank_ranges source ranges =
  if ranges = [] then source
  else
    let buf = Bytes.of_string source in
    List.iter
      (fun (a, b) ->
        for i = a to b - 1 do
          match Bytes.get buf i with
          | '\n' | '\r' -> ()
          | _ -> Bytes.set buf i ' '
        done)
      ranges;
    Bytes.to_string buf

type trivia = Trivia_pascal | Trivia_basic | Trivia_prolog

type tk =
  | TId of string
  | TNum of int
  | TStr of string
  | TSym of string
  | TBad of string
  | TEof

type tok = { k : tk; a : int; b : int }

let is_alpha c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') || c = '_'

let is_digit c = c >= '0' && c <= '9'
let is_alnum c = is_alpha c || is_digit c

let skip_eol s i =
  let n = String.length s in
  let rec go j = if j >= n || s.[j] = '\n' then j else go (j + 1) in
  go i

let rec skip_until s i stop =
  let n = String.length s in
  if i >= n then None
  else if s.[i] = stop then Some i
  else skip_until s (i + 1) stop

let rec skip_pascal_comment s i =
  let n = String.length s in
  if i + 1 >= n then None
  else if s.[i] = '*' && s.[i + 1] = ')' then Some (i + 2)
  else skip_pascal_comment s (i + 1)

let rec skip_block_comment s i =
  let n = String.length s in
  if i + 1 >= n then None
  else if s.[i] = '*' && s.[i + 1] = '/' then Some (i + 2)
  else skip_block_comment s (i + 1)

let at_bol s i =
  let rec back j =
    if j < 0 then true
    else
      match s.[j] with
      | ' ' | '\t' | '\r' -> back (j - 1)
      | '\n' -> true
      | _ -> false
  in
  back (i - 1)

let rec skip_trivia kind s i =
  let n = String.length s in
  if i >= n then i
  else
    match (kind, s.[i]) with
    | _, (' ' | '\t' | '\r' | '\n') -> skip_trivia kind s (i + 1)
    | Trivia_pascal, '/' when i + 1 < n && s.[i + 1] = '/' ->
        skip_trivia kind s (skip_eol s (i + 2))
    | Trivia_pascal, '#' -> skip_trivia kind s (skip_eol s (i + 1))
    | Trivia_pascal, '{' -> (
        match skip_until s (i + 1) '}' with
        | None -> n
        | Some j -> skip_trivia kind s (j + 1))
    | Trivia_pascal, '(' when i + 1 < n && s.[i + 1] = '*' -> (
        match skip_pascal_comment s (i + 2) with
        | None -> n
        | Some j -> skip_trivia kind s j)
    | Trivia_basic, '\'' -> skip_trivia kind s (skip_eol s (i + 1))
    | Trivia_prolog, '%' -> skip_trivia kind s (skip_eol s (i + 1))
    | Trivia_prolog, '/' when i + 1 < n && s.[i + 1] = '*' -> (
        match skip_block_comment s (i + 2) with
        | None -> n
        | Some j -> skip_trivia kind s j)
    | _ -> i

let two_char s i =
  let n = String.length s in
  if i + 1 >= n then None
  else
    match (s.[i], s.[i + 1]) with
    | (':', '-') | ('<', '=') | ('>', '=') | ('<', '>') | ('!', '=')
    | ('=', '=') | ('=', '<') | (':', '=') ->
        Some (String.init 2 (function 0 -> s.[i] | _ -> s.[i + 1]))
    | _ -> None

(* Tolerant string lexing: an unterminated string yields [ok = false]
   instead of raising, so a lex error OUTSIDE any theorem declaration
   stays inert here and the language's own lexer reports it on the
   untouched source. A raw newline ends the literal (AdaBasic and Karda
   both reject a string at end of line) so the error cannot swallow a
   theorem later in the file. Inside a theorem the parser fails on the
   [TBad] token this produces, keeping the theorem-surface diagnostic. *)
let lex_string s i quote =
  let n = String.length s in
  let buf = Buffer.create 16 in
  let rec go j =
    if j >= n then (Buffer.contents buf, j, false)
    else if s.[j] = '\n' || s.[j] = '\r' then (Buffer.contents buf, j, false)
    else if s.[j] = quote then
      if j + 1 < n && s.[j + 1] = quote then (
        Buffer.add_char buf quote;
        go (j + 2))
      else (Buffer.contents buf, j + 1, true)
    else (
      Buffer.add_char buf s.[j];
      go (j + 1))
  in
  go (i + 1)

let lex kind s =
  let n = String.length s in
  let toks = ref [] in
  let push k a b = toks := { k; a; b } :: !toks in
  let rec go i =
    let i = skip_trivia kind s i in
    if i >= n then ()
    else
      let c = s.[i] in
      if is_alpha c then (
        let j = ref (i + 1) in
        while !j < n && is_alnum s.[!j] do incr j done;
        let word = String.sub s i (!j - i) in
        if
          kind = Trivia_basic
          && String.lowercase_ascii word = "rem"
          && at_bol s i
        then go (skip_eol s !j)
        else (
          push (TId word) i !j;
          go !j))
      else if is_digit c then (
        let j = ref (i + 1) in
        while !j < n && is_digit s.[!j] do incr j done;
        let text = String.sub s i (!j - i) in
        (match int_of_string_opt text with
        | Some v -> push (TNum v) i !j
        | None ->
            push
              (TBad ("integer out of range in a theorem surface: " ^ text))
              i !j);
        go !j)
      else if c = '\'' && kind <> Trivia_basic then (
        let text, j, ok = lex_string s i '\'' in
        if ok then push (TStr text) i j
        else push (TBad "unterminated string in a theorem surface") i j;
        go j)
      else if c = '"' then (
        let text, j, ok = lex_string s i '"' in
        if ok then push (TStr text) i j
        else push (TBad "unterminated string in a theorem surface") i j;
        go j)
      else
        match two_char s i with
        | Some sym ->
            push (TSym sym) i (i + 2);
            go (i + 2)
        | None ->
            push (TSym (String.make 1 c)) i (i + 1);
            go (i + 1)
  in
  go 0;
  Array.of_list (List.rev ({ k = TEof; a = n; b = n } :: !toks))

type pst = { toks : tok array; mutable p : int }

let peek st = st.toks.(st.p)

let bump st =
  if st.p < Array.length st.toks - 1 then st.p <- st.p + 1

let pst_of toks = { toks; p = 0 }

let loc_note st =
  match (peek st).k with
  | TEof -> "at end of theorem"
  | _ -> Printf.sprintf "near offset %d" (peek st).a

let fail st msg =
  match (peek st).k with
  | TBad m -> boom m
  | _ -> boom (msg ^ " (" ^ loc_note st ^ ")")

let is_word tok name =
  match tok.k with
  | TId s -> String.lowercase_ascii s = name
  | _ -> false

let is_sym tok s = match tok.k with TSym x -> x = s | _ -> false

let kw st name =
  if is_word (peek st) name then (
    bump st;
    true)
  else false

let expect_kw st name =
  if not (kw st name) then fail st ("expected '" ^ name ^ "'")

let sym st s =
  if is_sym (peek st) s then (
    bump st;
    true)
  else false

let expect_sym st s =
  if not (sym st s) then fail st ("expected '" ^ s ^ "'")

let word_of st =
  match (peek st).k with TId s -> Some (String.lowercase_ascii s) | _ -> None

let ident st =
  match (peek st).k with
  | TId s ->
      bump st;
      s
  | _ -> fail st "expected a name"

let expect_num st =
  match (peek st).k with
  | TNum n ->
      bump st;
      n
  | TSym "-" -> (
      bump st;
      match (peek st).k with
      | TNum n ->
          bump st;
          -n
      | _ -> fail st "expected an integer")
  | _ -> fail st "expected an integer"

let tx_index name =
  let name =
    match String.uppercase_ascii name with
    | "REFERENCE_INPUTS" -> "REFERENCE-INPUTS"
    | "VALID_RANGE" -> "VALID-RANGE"
    | other -> other
  in
  match Cabol_common.Plutus_v3.txinfo_field_of_name name with
  | Some i -> i
  | None -> boom ("unknown ledger table '" ^ name ^ "' in an OCCURS bound")

let param_kind_of st name =
  match String.lowercase_ascii name with
  | "integer" | "int" -> BlasterParameterInteger
  | "bytes" | "bytestring" -> BlasterParameterBytes
  | "pkh" | "pubkeyhash" | "keyhash" -> BlasterParameterPubKeyHash
  | "tokenname" | "assetname" -> BlasterParameterTokenName
  | "scripthash" -> BlasterParameterScriptHash
  | "datumhash" -> BlasterParameterDatumHash
  | "data" -> BlasterParameterData
  | "address" -> BlasterParameterAddress
  | "utxo" | "txoutref" -> BlasterParameterTxOutRef
  | other -> fail st ("unknown theorem parameter usage '" ^ other ^ "'")

let const_kind_of st name =
  match String.lowercase_ascii name with
  | "scripthash" -> ScriptHash_c
  | "keyhash" | "pkh" -> KeyHash_c
  | "policy" | "policyid" -> PolicyId_c
  | "asset" | "assetname" | "tokenname" -> AssetName_c
  | "datumhash" -> DatumHash_c
  | "data" -> Data_c
  | "scriptaddress" -> Address_c true
  | "keyaddress" -> Address_c false
  | "utxo" -> Utxo_c
  | other -> fail st ("unknown constant kind '" ^ other ^ "'")

let fn_name_of_surface name =
  String.map
    (fun c -> if c = '_' then '-' else Char.uppercase_ascii c)
    name

let rec parse_operand st =
  match (peek st).k with
  | TNum n ->
      bump st;
      OpInteger n
  | TSym "-" ->
      OpInteger (expect_num st)
  | TStr s ->
      bump st;
      OpLiteral s
  | TSym "(" ->
      bump st;
      let lhs = parse_operand st in
      let arith =
        if sym st "+" then
          let rhs = parse_operand st in
          OpFunctionCall ("ADD-INTEGER", [ lhs; rhs ])
        else if sym st "-" then
          let rhs = parse_operand st in
          OpFunctionCall ("SUBTRACT-INTEGER", [ lhs; rhs ])
        else if sym st "*" then
          let rhs = parse_operand st in
          OpFunctionCall ("MULTIPLY-INTEGER", [ lhs; rhs ])
        else lhs
      in
      expect_sym st ")";
      arith
  | TId name ->
      bump st;
      if String.lowercase_ascii name = "current_policy_id" then
        OpIdentifier "CURRENT-POLICY-ID"
      else if sym st "(" then (
        let args =
          if sym st ")" then []
          else
            let rec args () =
              let a = parse_operand st in
              if sym st "," then a :: args () else [ a ]
            in
            let xs = args () in
            expect_sym st ")";
            xs
        in
        OpFunctionCall (fn_name_of_surface name, args))
      else if sym st "." then
        let field = ident st in
        let record = String.lowercase_ascii name in
        if record = "datum" || record = "redeemer" then
          OpQualified (field, String.uppercase_ascii name)
        else OpQualified (field, name)
      else if kw st "of" then
        let rec chain acc =
          let record = ident st in
          let acc = acc @ [ record ] in
          if kw st "of" then chain acc else acc
        in
        (match chain [] with
        | [ record ] -> OpQualified (name, record)
        | records -> OpQualifiedMulti (name, records))
      else OpIdentifier name
  | _ -> fail st "expected an operand"

let parse_cmp st =
  match (peek st).k with
  | TSym s -> (
      match comparison_of_string s with
      | Some op ->
          bump st;
          op
      | None -> fail st ("expected a comparison operator, got '" ^ s ^ "'"))
  | _ -> fail st "expected a comparison operator"

let count_exp st op operand =
  match op with
  | Equal -> BlasterCountExactly operand
  | NotLessThan -> BlasterCountAtLeast operand
  | _ -> fail st "a count comparison must be '=' or '>='"

let expect_equal st =
  let op = parse_cmp st in
  if op <> Equal then fail st "this total must use '='";
  ()

let fold_add op delta =
  match op with
  | OpInteger n -> OpInteger (n + delta)
  | other ->
      let fn = if delta >= 0 then "ADD-INTEGER" else "SUBTRACT-INTEGER" in
      OpFunctionCall (fn, [ other; OpInteger (abs delta) ])

let parse_validity st =
  let which =
    if kw st "start" then `Start
    else if kw st "end" then `End
    else fail st "expected 'validity start' or 'validity end'"
  in
  if kw st "after" then
    let op = parse_operand st in
    if which = `Start then start_after op else end_after op
  else if kw st "before" then
    let op = parse_operand st in
    if which = `Start then start_before op else end_before op
  else
    let cmp = parse_cmp st in
    let op = parse_operand st in
    match (which, cmp) with
    | `Start, NotLessThan -> start_after (fold_add op (-1))
    | `Start, GreaterThan -> start_after op
    | `Start, LessThan -> start_before op
    | `Start, NotGreaterThan -> start_before (fold_add op 1)
    | `End, NotGreaterThan -> end_before (fold_add op 1)
    | `End, LessThan -> end_before op
    | `End, GreaterThan -> end_after op
    | `End, NotLessThan -> end_after (fold_add op (-1))
    | _, Equal ->
        fail st "a validity bound is after, before, or an inequality"
    | _ -> fail st "unsupported validity comparison"

let field_predicate ~redeemer name op rhs =
  let lhs =
    OpQualified (name, if redeemer then "REDEEMER" else "DATUM")
  in
  match (op, rhs) with
  | Equal, OpInteger _ -> compare_predicate lhs op rhs
  | Equal, _ -> equality_predicate "EQ-BYTESTRING" lhs rhs
  | _ -> compare_predicate lhs op rhs

let parse_named_field st ~redeemer =
  if kw st "field" then
    let idx = expect_num st in
    if kw st "constr" then (
      expect_kw st "tag";
      expect_kw st "is";
      let rhs = parse_operand st in
      if redeemer then BlasterCurrentRedeemerDataFieldConstrTagIs (idx, rhs)
      else BlasterCurrentDatumDataFieldConstrTagIs (idx, rhs))
    else
      let op = parse_cmp st in
      let rhs = parse_operand st in
      match op with
      | Equal ->
          if redeemer then BlasterCurrentRedeemerDataFieldEquals (idx, rhs)
          else BlasterCurrentDatumDataFieldEquals (idx, rhs)
      | _ ->
          if redeemer then
            BlasterCurrentRedeemerDataFieldCompare (idx, op, rhs)
          else BlasterCurrentDatumDataFieldCompare (idx, op, rhs)
  else if kw st "constr" then (
    expect_kw st "tag";
    expect_kw st "is";
    let rhs = parse_operand st in
    if redeemer then BlasterCurrentRedeemerConstrTagIs rhs
    else BlasterCurrentDatumConstrTagIs rhs)
  else
    let name = ident st in
    let op = parse_cmp st in
    let rhs = parse_operand st in
    field_predicate ~redeemer name op rhs

let parse_io_count st target which place =
  (* current token is just past [count] *)
  let op = parse_cmp st in
  let n = parse_operand st in
  let exp = count_exp st op n in
  match (which, place) with
  | `Out, `Script -> BlasterOutputsAtScriptHashCount (target, exp)
  | `In, `Script -> BlasterInputsAtScriptHashCount (target, exp)
  | `Ref, `Script -> BlasterReferenceInputsAtScriptHashCount (target, exp)
  | `Out, `Address -> BlasterOutputsAtAddressCount (target, exp)
  | `In, `Address -> BlasterInputsAtAddressCount (target, exp)
  | `Ref, `Address -> BlasterReferenceInputsAtAddressCount (target, exp)

let io_place st =
  if kw st "script" then `Script
  else if kw st "address" then `Address
  else fail st "expected 'script' or 'address'"

let parse_io st which =
  if not (kw st "at") then fail st "expected 'at' after inputs/outputs";
  let place = io_place st in
  let target = parse_operand st in
  if kw st "count" then parse_io_count st target which place
  else if kw st "lovelace" then
    let op = parse_cmp st in
    let q = parse_operand st in
    match op with
    | Equal -> (
        match (which, place) with
        | `Out, `Script ->
            BlasterOutputsAtScriptHashLovelaceTotalQuantity (target, q)
        | `In, `Script ->
            BlasterInputsAtScriptHashLovelaceTotalQuantity (target, q)
        | `Ref, `Script ->
            BlasterReferenceInputsAtScriptHashLovelaceTotalQuantity
              (target, q)
        | `Out, `Address ->
            BlasterOutputsAtAddressLovelaceTotalQuantity (target, q)
        | `In, `Address ->
            BlasterInputsAtAddressLovelaceTotalQuantity (target, q)
        | `Ref, `Address ->
            BlasterReferenceInputsAtAddressLovelaceTotalQuantity (target, q))
    | NotLessThan ->
        let exp = BlasterCountAtLeast (OpInteger 1) in
        (match (which, place) with
        | `Out, `Script ->
            BlasterOutputsAtScriptHashLovelaceAtLeastCount (target, q, exp)
        | `In, `Script ->
            BlasterInputsAtScriptHashLovelaceAtLeastCount (target, q, exp)
        | `Ref, `Script ->
            BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
              (target, q, exp)
        | `Out, `Address ->
            BlasterOutputsAtAddressLovelaceAtLeastCount (target, q, exp)
        | `In, `Address ->
            BlasterInputsAtAddressLovelaceAtLeastCount (target, q, exp)
        | `Ref, `Address ->
            BlasterReferenceInputsAtAddressLovelaceAtLeastCount
              (target, q, exp))
    | _ -> fail st "a lovelace total uses '=' or '>='"
  else if kw st "with" then
    if kw st "lovelace" then (
      expect_kw st "at";
      expect_kw st "least";
      let q = parse_operand st in
      expect_kw st "count";
      let op = parse_cmp st in
      let n = parse_operand st in
      let exp = count_exp st op n in
      match (which, place) with
      | `Out, `Script ->
          BlasterOutputsAtScriptHashLovelaceAtLeastCount (target, q, exp)
      | `In, `Script ->
          BlasterInputsAtScriptHashLovelaceAtLeastCount (target, q, exp)
      | `Ref, `Script ->
          BlasterReferenceInputsAtScriptHashLovelaceAtLeastCount
            (target, q, exp)
      | `Out, `Address ->
          BlasterOutputsAtAddressLovelaceAtLeastCount (target, q, exp)
      | `In, `Address ->
          BlasterInputsAtAddressLovelaceAtLeastCount (target, q, exp)
      | `Ref, `Address ->
          BlasterReferenceInputsAtAddressLovelaceAtLeastCount
            (target, q, exp))
    else if kw st "datum" then
      if kw st "field" then (
        let idx = expect_num st in
        let op = parse_cmp st in
        let rhs = parse_operand st in
        expect_kw st "count";
        let cop = parse_cmp st in
        let n = parse_operand st in
        let exp = count_exp st cop n in
        match (which, place, op) with
        | `Out, `Script, Equal ->
            BlasterOutputsAtScriptHashDatumFieldEqualsCount
              (target, idx, rhs, exp)
        | `Out, `Script, _ ->
            BlasterOutputsAtScriptHashDatumFieldCompareCount
              (target, idx, op, rhs, exp)
        | `In, `Script, Equal ->
            BlasterInputsAtScriptHashDatumFieldEqualsCount
              (target, idx, rhs, exp)
        | `In, `Script, _ ->
            BlasterInputsAtScriptHashDatumFieldCompareCount
              (target, idx, op, rhs, exp)
        | `Ref, `Script, Equal ->
            BlasterReferenceInputsAtScriptHashDatumFieldEqualsCount
              (target, idx, rhs, exp)
        | `Ref, `Script, _ ->
            BlasterReferenceInputsAtScriptHashDatumFieldCompareCount
              (target, idx, op, rhs, exp)
        | `Out, `Address, Equal ->
            BlasterOutputsAtAddressDatumFieldEqualsCount
              (target, idx, rhs, exp)
        | `Out, `Address, _ ->
            BlasterOutputsAtAddressDatumFieldCompareCount
              (target, idx, op, rhs, exp)
        | `In, `Address, Equal ->
            BlasterInputsAtAddressDatumFieldEqualsCount
              (target, idx, rhs, exp)
        | `In, `Address, _ ->
            BlasterInputsAtAddressDatumFieldCompareCount
              (target, idx, op, rhs, exp)
        | `Ref, `Address, Equal ->
            BlasterReferenceInputsAtAddressDatumFieldEqualsCount
              (target, idx, rhs, exp)
        | `Ref, `Address, _ ->
            BlasterReferenceInputsAtAddressDatumFieldCompareCount
              (target, idx, op, rhs, exp))
      else if kw st "from" then (
        let record = ident st in
        let rec repls acc =
          if kw st "replacing" then
            let field = ident st in
            expect_kw st "by";
            let value = parse_operand st in
            repls (acc @ [ { replace_field = field; replace_value = value } ])
          else acc
        in
        let replacements = repls [] in
        expect_kw st "count";
        let op = parse_cmp st in
        let n = parse_operand st in
        let exp = count_exp st op n in
        let record = String.uppercase_ascii record in
        match (which, place) with
        | `Out, `Script ->
            BlasterOutputsAtScriptHashDatumFromCount
              (target, record, replacements, exp)
        | `In, `Script ->
            BlasterInputsAtScriptHashDatumFromCount
              (target, record, replacements, exp)
        | `Ref, `Script ->
            BlasterReferenceInputsAtScriptHashDatumFromCount
              (target, record, replacements, exp)
        | `Out, `Address ->
            BlasterOutputsAtAddressDatumFromCount
              (target, record, replacements, exp)
        | `In, `Address ->
            BlasterInputsAtAddressDatumFromCount
              (target, record, replacements, exp)
        | `Ref, `Address ->
            BlasterReferenceInputsAtAddressDatumFromCount
              (target, record, replacements, exp))
      else fail st "expected 'datum field' or 'datum from'"
    else fail st "expected 'with lovelace' or 'with datum'"
  else if kw st "containing" then (
    expect_kw st "asset";
    let pol = parse_operand st in
    let name = parse_operand st in
    if kw st "total" then (
      expect_kw st "quantity";
      let q = parse_operand st in
      match (which, place) with
      | `Out, `Script ->
          BlasterOutputsAtScriptHashAssetTotalQuantity (target, pol, name, q)
      | `In, `Script ->
          BlasterInputsAtScriptHashAssetTotalQuantity (target, pol, name, q)
      | `Ref, `Script ->
          BlasterReferenceInputsAtScriptHashAssetTotalQuantity
            (target, pol, name, q)
      | `Out, `Address ->
          BlasterOutputsAtAddressAssetTotalQuantity (target, pol, name, q)
      | `In, `Address ->
          BlasterInputsAtAddressAssetTotalQuantity (target, pol, name, q)
      | `Ref, `Address ->
          BlasterReferenceInputsAtAddressAssetTotalQuantity
            (target, pol, name, q))
    else if kw st "count" then (
      let op = parse_cmp st in
      let n = parse_operand st in
      let exp = count_exp st op n in
      match (which, place) with
      | `Out, `Script ->
          BlasterOutputsAtScriptHashAssetCount (target, pol, name, exp)
      | `In, `Script ->
          BlasterInputsAtScriptHashAssetCount (target, pol, name, exp)
      | `Ref, `Script ->
          BlasterReferenceInputsAtScriptHashAssetCount
            (target, pol, name, exp)
      | `Out, `Address ->
          BlasterOutputsAtAddressAssetCount (target, pol, name, exp)
      | `In, `Address ->
          BlasterInputsAtAddressAssetCount (target, pol, name, exp)
      | `Ref, `Address ->
          BlasterReferenceInputsAtAddressAssetCount (target, pol, name, exp))
    else fail st "expected 'total quantity' or 'count' after an asset")
  else fail st "expected 'count', 'lovelace', 'with', or 'containing'"

let parse_singular_io st which =
  (* [input|output] <idx> at script|address <target> [suffix]; the head
     word and index were already parsed by the caller. *)
  let idx = expect_num st in
  expect_kw st "at";
  let place = io_place st in
  let target = parse_operand st in
  if kw st "with" then
    if kw st "lovelace" then
      if kw st "total" then (
        expect_kw st "quantity";
        let q = parse_operand st in
        match (which, place) with
        | `In, `Script ->
            BlasterInputAtScriptHashLovelaceTotalQuantity (idx, target, q)
        | `Out, `Script ->
            BlasterOutputAtScriptHashLovelaceTotalQuantity (idx, target, q)
        | _ -> fail st "indexed lovelace total is script-only here")
      else (
        expect_kw st "at";
        expect_kw st "least";
        let q = parse_operand st in
        match (which, place) with
        | `Out, `Address ->
            BlasterOutputAtAddressLovelaceAtLeast (idx, target, q)
        | _ -> fail st "indexed lovelace-at-least is output-at-address here")
    else if kw st "datum" then (
      expect_kw st "field";
      let fidx = expect_num st in
      let op = parse_cmp st in
      if op <> Equal then fail st "an indexed datum field must use '='";
      let rhs = parse_operand st in
      match (which, place) with
      | `In, `Script ->
          BlasterInputAtScriptHashDatumFieldEquals (idx, target, fidx, rhs)
      | `Out, `Script ->
          BlasterOutputAtScriptHashDatumFieldEquals (idx, target, fidx, rhs)
      | _ -> fail st "indexed datum field is script-only here")
    else fail st "expected 'with lovelace' or 'with datum'"
  else if kw st "containing" then (
    expect_kw st "asset";
    let pol = parse_operand st in
    let name = parse_operand st in
    expect_kw st "total";
    expect_kw st "quantity";
    let q = parse_operand st in
    match (which, place) with
    | `In, `Script ->
        BlasterInputAtScriptHashAssetTotalQuantity (idx, target, pol, name, q)
    | `Out, `Script ->
        BlasterOutputAtScriptHashAssetTotalQuantity (idx, target, pol, name, q)
    | `Out, `Address ->
        BlasterOutputAtAddressAssetTotalQuantity (idx, target, pol, name, q)
    | _ -> fail st "indexed asset total is unsupported here")
  else
    match (which, place) with
    | `In, `Script -> BlasterInputAtScriptHash (idx, target)
    | `Out, `Script -> BlasterOutputAtScriptHash (idx, target)
    | `Out, `Address -> BlasterOutputAtAddress (idx, target)
    | _ -> fail st "indexed input-at-address is unsupported here"

let parse_mint st =
  if kw st "containing" then (
    expect_kw st "asset";
    if kw st "current" then (
      expect_kw st "policy";
      let name = parse_operand st in
      expect_kw st "total";
      expect_kw st "quantity";
      let q = parse_operand st in
      BlasterMintCurrentPolicyAssetTotalQuantity (name, q))
    else
      let pol = parse_operand st in
      let name = parse_operand st in
      expect_kw st "total";
      expect_kw st "quantity";
      let q = parse_operand st in
      BlasterMintAssetTotalQuantity (pol, name, q))
  else if kw st "current" then
    if kw st "asset" then (
      let name = parse_operand st in
      expect_kw st "quantity";
      expect_equal st;
      let q = parse_operand st in
      BlasterMintCurrentPolicyAssetTotalQuantity (name, q))
    else if kw st "count" then (
      let op = parse_cmp st in
      let n = parse_operand st in
      BlasterMintCurrentPolicyAssetCount (count_exp st op n))
    else fail st "expected 'mint current asset' or 'mint current count'"
  else if kw st "policy" then (
    let pol = parse_operand st in
    if kw st "asset" then (
      let name = parse_operand st in
      expect_kw st "quantity";
      expect_equal st;
      let q = parse_operand st in
      BlasterMintAssetTotalQuantity (pol, name, q))
    else if kw st "count" then (
      let op = parse_cmp st in
      let n = parse_operand st in
      BlasterMintPolicyAssetCount (pol, count_exp st op n))
    else fail st "expected 'mint policy <id> asset' or 'mint policy <id> count'")
  else fail st "expected 'mint current' or 'mint policy'"

let which_io st =
  if kw st "outputs" then Some `Out
  else if kw st "inputs" then Some `In
  else if kw st "reference" then (
    expect_kw st "inputs";
    Some `Ref)
  else None

let parse_predicate st =
  if kw st "signed" then (
    expect_kw st "by";
    BlasterTransactionSignedBy (parse_operand st))
  else if kw st "validity" then parse_validity st
  else if kw st "function" then (
    let op = parse_operand st in
    expect_kw st "is";
    if kw st "true" then BlasterFunctionBoolIs (op, true)
    else if kw st "false" then BlasterFunctionBoolIs (op, false)
    else fail st "expected 'true' or 'false' after 'is'")
  else if kw st "current" then
    if kw st "spending" then (
      expect_kw st "utxo";
      expect_kw st "is";
      if kw st "input" then
        BlasterCurrentSpendingUtxoIsInput (expect_num st)
      else BlasterCurrentSpendingUtxoIs (parse_operand st))
    else if kw st "datum" then parse_named_field st ~redeemer:false
    else if kw st "redeemer" then parse_named_field st ~redeemer:true
    else fail st "expected 'current spending', 'current datum', or 'current redeemer'"
  else if kw st "datum" then parse_named_field st ~redeemer:false
  else if kw st "redeemer" then parse_named_field st ~redeemer:true
  else if kw st "mint" then parse_mint st
  else if kw st "input" then parse_singular_io st `In
  else if kw st "output" then parse_singular_io st `Out
  else
    match which_io st with
    | Some which -> (
        if kw st "contain" then (
          let op = parse_operand st in
          expect_kw st "count";
          let cop = parse_cmp st in
          let n = parse_operand st in
          let exp = count_exp st cop n in
          match which with
          | `In -> BlasterInputsContainCount (op, exp)
          | `Ref -> BlasterReferenceInputsContainCount (op, exp)
          | `Out -> fail st "'outputs contain' is not a theorem predicate")
        else parse_io st which)
    | None -> fail st "unknown theorem predicate"

let pred_stop st =
  match word_of st with
  | Some ("implies" | "accepts" | "end") -> true
  | _ -> false

let rec parse_pred_list st =
  if pred_stop st || (peek st).k = TEof then []
  else
    let p = parse_predicate st in
    if kw st "and" || sym st "," then p :: parse_pred_list st else [ p ]

type direction = ImplyAccepts | AcceptsImply

let parse_direction st =
  if kw st "when" then
    if kw st "accepts" then (
      expect_kw st "implies";
      (AcceptsImply, parse_pred_list st))
    else
      let ps = parse_pred_list st in
      if kw st "implies" then expect_kw st "accepts" else expect_kw st "accepts";
      (ImplyAccepts, ps)
  else if kw st "accepts" then (
    expect_kw st "implies";
    (AcceptsImply, parse_pred_list st))
  else fail st "expected 'when <predicates> accepts' or 'accepts implies <predicates>'"

let expect_purpose st =
  let name = ident st in
  match purpose_of_string name with
  | Some p -> p
  | None -> fail st ("unknown script purpose '" ^ name ^ "'")

let parse_value st =
  match (peek st).k with
  | TStr s ->
      bump st;
      s
  | TId s ->
      bump st;
      s
  | TNum n ->
      bump st;
      string_of_int n
  | _ -> fail st "expected a constant value"

type meta = {
  m_params : blaster_theorem_parameter list;
  m_consts : family_const list;
  m_bounds : txinfo_bound list;
  m_assume : bool;
  m_purpose : script_purpose option;
}

let empty_meta = {
  m_params = [];
  m_consts = [];
  m_bounds = [];
  m_assume = false;
  m_purpose = None;
}

let parse_meta st =
  let params = ref [] and consts = ref [] and bounds = ref [] in
  let assume = ref false and purpose = ref None in
  let rec loop () =
    if kw st "for" then (
      purpose := Some (expect_purpose st);
      ignore (sym st ";");
      loop ())
    else if kw st "assume" then (
      expect_kw st "valid";
      expect_kw st "context";
      assume := true;
      ignore (sym st ";");
      loop ())
    else if kw st "parameter" then (
      let name = ident st in
      expect_kw st "usage";
      let kind = param_kind_of st (ident st) in
      params :=
        { blaster_parameter_name = name; blaster_parameter_kind = kind }
        :: !params;
      ignore (sym st ";");
      loop ())
    else if kw st "const" then (
      let name = ident st in
      let kind = const_kind_of st (ident st) in
      let value = parse_value st in
      consts := { fc_name = name; fc_kind = kind; fc_value = value } :: !consts;
      ignore (sym st ";");
      loop ())
    else if kw st "occurs" then (
      let name =
        let raw = ident st in
        if String.lowercase_ascii raw = "reference" then (
          expect_kw st "inputs";
          "REFERENCE-INPUTS")
        else String.uppercase_ascii raw
      in
      let lo = expect_num st in
      expect_kw st "to";
      let hi = expect_num st in
      if lo < 0 || hi < lo then fail st "OCCURS bounds must satisfy 0 <= min <= max";
      bounds :=
        { tb_field = tx_index name; tb_name = name; tb_min = lo; tb_max = hi }
        :: !bounds;
      ignore (sym st ";");
      loop ())
    else ()
  in
  loop ();
  {
    m_params = List.rev !params;
    m_consts = List.rev !consts;
    m_bounds = List.rev !bounds;
    m_assume = !assume;
    m_purpose = !purpose;
  }

let conclusion_of direction preds =
  match direction with
  | ImplyAccepts -> BlasterPredicatesImplyAccepts preds
  | AcceptsImply -> BlasterAcceptsImplies preds

let theorem_node ~filename name meta direction preds stop =
  ignore stop;
  {
    node =
      {
        theorem_name = name;
        theorem_purpose = meta.m_purpose;
        assume_valid_context = meta.m_assume;
        theorem_parameters = meta.m_params;
        conclusion = conclusion_of direction preds;
      };
    loc = loc0 filename;
  }

let finish_pascal st =
  ignore (kw st "end");
  expect_sym st ";"

let finish_basic st =
  expect_kw st "end";
  expect_kw st "theorem"

let parse_english_theorem st ~filename ~basic =
  let start = (peek st).a in
  expect_kw st "theorem";
  let name = ident st in
  let meta = parse_meta st in
  let direction, preds = parse_direction st in
  if basic then finish_basic st else finish_pascal st;
  let stop = st.toks.(st.p - 1).b in
  (theorem_node ~filename name meta direction preds stop, meta, start, stop)

let looks_like_theorem st =
  let saved = st.p in
  if not (kw st "theorem") then false
  else
    let ok = match (peek st).k with TId _ -> true | _ -> false in
    st.p <- saved;
    ok

let scan_english ~filename ~basic toks =
  let st = pst_of toks in
  let theorems = ref [] and ranges = ref [] in
  let consts = ref [] and bounds = ref [] in
  while (peek st).k <> TEof do
    (* A lex error that is not inside a theorem is the language's
       diagnostic. Do not turn it into a theorem-surface error. *)
    match (peek st).k with
    | TBad _ -> bump st
    | _ ->
        if looks_like_theorem st then (
          let th, meta, a, b = parse_english_theorem st ~filename ~basic in
          theorems := th :: !theorems;
          ranges := (a, b) :: !ranges;
          consts := meta.m_consts @ !consts;
          bounds := meta.m_bounds @ !bounds)
        else bump st
  done;
  (List.rev !theorems, List.rev !ranges, List.rev !consts, List.rev !bounds)

(* Prolog terms *)

type pterm =
  | PAtom of string
  | PVar of string
  | PInt of int
  | PStr of string
  | PApp of string * pterm list

let is_var_name s =
  s <> "" && (s.[0] = '_' || (s.[0] >= 'A' && s.[0] <= 'Z'))

let rec parse_term st =
  match (peek st).k with
  | TNum n ->
      bump st;
      PInt n
  | TSym "-" -> PInt (expect_num st)
  | TStr s ->
      bump st;
      PStr s
  | TId name ->
      bump st;
      if sym st "(" then (
        let args =
          if sym st ")" then []
          else
            let rec args () =
              let t = parse_term st in
              if sym st "," then t :: args () else [ t ]
            in
            let xs = args () in
            expect_sym st ")";
            xs
        in
        PApp (String.lowercase_ascii name, args))
      else if is_var_name name then PVar name
      else PAtom (String.lowercase_ascii name)
  | _ -> fail st "expected a Prolog term"

let parse_goals st =
  let rec go acc =
    if sym st "." then List.rev acc
    else
      let t = parse_term st in
      if sym st "," || is_sym (peek st) "." then go (t :: acc)
      else fail st "expected ',' or '.' in a theorem clause"
  in
  go []

let term_operand = function
  | PInt n -> OpInteger n
  | PStr s -> OpLiteral s
  | PVar s | PAtom s -> OpIdentifier s
  | PApp ("datum", [ PAtom f | PVar f ]) -> OpQualified (f, "DATUM")
  | PApp ("redeemer", [ PAtom f | PVar f ]) -> OpQualified (f, "REDEEMER")
  | PApp (name, _) -> boom ("unsupported theorem operand '" ^ name ^ "(...)'")

let cmp_of_atom st atom =
  match atom with
  | "eq" | "=" -> Equal
  | "ne" | "<>" -> NotEqual
  | "lt" | "<" -> LessThan
  | "gt" | ">" -> GreaterThan
  | "le" | "=<" | "<=" -> NotGreaterThan
  | "ge" | ">=" -> NotLessThan
  | other -> fail st ("unknown comparison '" ^ other ^ "'")

let count_of_term st = function
  | PInt _ | PVar _ | PAtom _ | PStr _ as t ->
      BlasterCountExactly (term_operand t)
  | PApp (("at_least" | "ge"), [ t ]) -> BlasterCountAtLeast (term_operand t)
  | PApp (("exactly" | "eq"), [ t ]) -> BlasterCountExactly (term_operand t)
  | _ -> fail st "a count is an integer, or at_least(N)"

let prolog_field st record args =
  match args with
  | [ field; op; rhs ] ->
      let fname =
        match field with
        | PAtom s | PVar s -> s
        | _ -> fail st "a field name must be an atom or variable"
      in
      let op =
        match op with
        | PAtom s -> cmp_of_atom st s
        | _ -> fail st "a field comparison operator must be an atom (eq, lt, ge, ...)"
      in
      field_predicate ~redeemer:(record = "REDEEMER") fname op (term_operand rhs)
  | _ -> fail st "datum_field(Field, Op, Value) takes three arguments"

let prolog_predicate st = function
  | PApp ("signed_by", [ t ]) -> BlasterTransactionSignedBy (term_operand t)
  | PApp ("validity_start_after", [ t ]) -> start_after (term_operand t)
  | PApp ("validity_start_before", [ t ]) -> start_before (term_operand t)
  | PApp ("validity_start_ge", [ t ]) -> start_after (fold_add (term_operand t) (-1))
  | PApp ("validity_end_after", [ t ]) -> end_after (term_operand t)
  | PApp ("validity_end_before", [ t ]) -> end_before (term_operand t)
  | PApp ("validity_end_le", [ t ]) -> end_before (fold_add (term_operand t) 1)
  | PApp ("datum_field", args) -> prolog_field st "DATUM" args
  | PApp ("redeemer_field", args) -> prolog_field st "REDEEMER" args
  | PApp ("outputs_at_script", [ h; n ]) ->
      BlasterOutputsAtScriptHashCount (term_operand h, count_of_term st n)
  | PApp ("inputs_at_script", [ h; n ]) ->
      BlasterInputsAtScriptHashCount (term_operand h, count_of_term st n)
  | PApp ("outputs_at_address", [ h; n ]) ->
      BlasterOutputsAtAddressCount (term_operand h, count_of_term st n)
  | PApp ("inputs_at_address", [ h; n ]) ->
      BlasterInputsAtAddressCount (term_operand h, count_of_term st n)
  | PApp ("outputs_lovelace_at_script", [ h; q ]) ->
      BlasterOutputsAtScriptHashLovelaceTotalQuantity
        (term_operand h, term_operand q)
  | PApp ("inputs_lovelace_at_script", [ h; q ]) ->
      BlasterInputsAtScriptHashLovelaceTotalQuantity
        (term_operand h, term_operand q)
  | PApp ("outputs_lovelace_at_address", [ h; q ]) ->
      BlasterOutputsAtAddressLovelaceTotalQuantity
        (term_operand h, term_operand q)
  | PApp ("inputs_lovelace_at_address", [ h; q ]) ->
      BlasterInputsAtAddressLovelaceTotalQuantity
        (term_operand h, term_operand q)
  | PApp ("mint_asset", [ p; a; q ]) ->
      BlasterMintAssetTotalQuantity
        (term_operand p, term_operand a, term_operand q)
  | PApp ("mint_current_asset", [ a; q ]) ->
      BlasterMintCurrentPolicyAssetTotalQuantity (term_operand a, term_operand q)
  | PApp ("mint_current_count", [ n ]) ->
      BlasterMintCurrentPolicyAssetCount (count_of_term st n)
  | PApp ("mint_policy_count", [ p; n ]) ->
      BlasterMintPolicyAssetCount (term_operand p, count_of_term st n)
  | PApp (name, _) -> fail st ("unknown theorem predicate '" ^ name ^ "'")
  | PAtom name -> fail st ("unknown theorem predicate '" ^ name ^ "'")
  | _ -> fail st "a theorem goal must be a predicate"

let atom_name = function PAtom s | PVar s -> Some s | _ -> None

let take_meta_goal st = function
  | PAtom "assume_valid_context" -> Some (`Assume, empty_meta)
  | PApp ("parameter", [ name; kind ]) -> (
      match (atom_name name, atom_name kind) with
      | Some n, Some k ->
          Some
            ( `Keep,
              {
                empty_meta with
                m_params =
                  [ {
                      blaster_parameter_name = n;
                      blaster_parameter_kind = param_kind_of st k;
                    } ];
              } )
      | _ -> fail st "parameter(Name, Kind)")
  | PApp ("const", [ name; kind; value ]) -> (
      match (atom_name name, atom_name kind) with
      | Some n, Some k ->
          let v =
            match value with
            | PStr s | PAtom s | PVar s -> s
            | PInt i -> string_of_int i
            | PApp _ -> fail st "a constant value must be atomic"
          in
          Some
            ( `Keep,
              {
                empty_meta with
                m_consts = [ { fc_name = n; fc_kind = const_kind_of st k; fc_value = v } ];
              } )
      | _ -> fail st "const(Name, Kind, Value)")
  | PApp ("occurs", [ field; PInt lo; PInt hi ]) -> (
      match atom_name field with
      | Some name ->
          let name = String.uppercase_ascii name in
          if lo < 0 || hi < lo then fail st "OCCURS bounds must satisfy 0 <= min <= max";
          Some
            ( `Keep,
              {
                empty_meta with
                m_bounds =
                  [ {
                      tb_field = tx_index name;
                      tb_name = name;
                      tb_min = lo;
                      tb_max = hi;
                    } ];
              } )
      | None -> fail st "occurs(Table, Min, Max)")
  | _ -> None

let parse_prolog_clause st ~filename =
  let start = (peek st).a in
  expect_kw st "theorem";
  expect_sym st "(";
  let name = ident st in
  let purpose =
    if sym st "," then Some (expect_purpose st) else None
  in
  expect_sym st ")";
  expect_sym st ":-";
  let goals = parse_goals st in
  let stop = st.toks.(st.p - 1).b in
  let metas = ref empty_meta in
  let preds = ref [] in
  let accepts = ref false in
  let accepts_implies = ref false in
  let merge extra =
    metas :=
      {
        m_params = !metas.m_params @ extra.m_params;
        m_consts = !metas.m_consts @ extra.m_consts;
        m_bounds = !metas.m_bounds @ extra.m_bounds;
        m_assume = !metas.m_assume || extra.m_assume;
        m_purpose = (match extra.m_purpose with None -> !metas.m_purpose | Some _ as p -> p);
      }
  in
  List.iter
    (fun g ->
      match g with
      | PAtom "accepts" -> accepts := true
      | PAtom "accepts_implies" -> accepts_implies := true
      | PAtom "predicates_imply_accepts" -> ()
      | PAtom "assume_valid_context" ->
          merge { empty_meta with m_assume = true }
      | other -> (
          match take_meta_goal st other with
          | Some (`Assume, _) -> merge { empty_meta with m_assume = true }
          | Some (`Keep, m) -> merge m
          | None -> preds := prolog_predicate st other :: !preds))
    goals;
  if not !accepts && not !accepts_implies then
    fail st "a theorem clause must conclude with accepts";
  let first_is_accepts =
    match goals with PAtom "accepts" :: _ -> true | _ -> false
  in
  let direction =
    if !accepts_implies || first_is_accepts then AcceptsImply else ImplyAccepts
  in
  let meta = { !metas with m_purpose = (match purpose with None -> !metas.m_purpose | Some _ as p -> p) } in
  (theorem_node ~filename name meta direction (List.rev !preds) stop, meta, start, stop)

let looks_like_clause st =
  let saved = st.p in
  let ok =
    kw st "theorem" && sym st "(" && match (peek st).k with TId _ -> true | _ -> false
  in
  st.p <- saved;
  ok

let scan_prolog ~filename toks =
  let st = pst_of toks in
  let theorems = ref [] and ranges = ref [] in
  let consts = ref [] and bounds = ref [] in
  while (peek st).k <> TEof do
    match (peek st).k with
    | TBad _ -> bump st
    | _ ->
    if looks_like_clause st then (
      let saved = st.p in
      bump st;
      bump st;
      ignore (ident st);
      ignore (if sym st "," then ignore (ident st));
      if sym st ")" && sym st ":-" then (
        st.p <- saved;
        let th, meta, a, b = parse_prolog_clause st ~filename in
        theorems := th :: !theorems;
        ranges := (a, b) :: !ranges;
        consts := meta.m_consts @ !consts;
        bounds := meta.m_bounds @ !bounds)
      else (
        st.p <- saved;
        bump st))
    else bump st
  done;
  (List.rev !theorems, List.rev !ranges, List.rev !consts, List.rev !bounds)

let k_operand text =
  match int_of_string_opt text with
  | Some n -> OpInteger n
  | None -> OpIdentifier text

let k_int st text =
  match int_of_string_opt text with
  | Some n -> OpInteger n
  | None -> fail st ("expected an integer, got '" ^ text ^ "'")

let k_count st text =
  match int_of_string_opt text with
  | Some n -> BlasterCountExactly (OpInteger n)
  | None ->
      if String.length text > 9 && String.sub text 0 9 = "at_least:" then
        match int_of_string_opt (String.sub text 9 (String.length text - 9)) with
        | Some n -> BlasterCountAtLeast (OpInteger n)
        | None -> fail st ("expected at_least:<integer>, got '" ^ text ^ "'")
      else BlasterCountExactly (OpIdentifier text)

let parse_k_items ~filename body =
  let st = pst_of (lex Trivia_pascal body) in
  let name = ident st in
  let meta = ref empty_meta in
  let preds = ref [] in
  let direction = ref ImplyAccepts in
  let set_purpose p =
    match !meta.m_purpose with
    | None -> meta := { !meta with m_purpose = Some p }
    | Some q when q = p -> ()
    | Some _ -> fail st "conflicting purposes in one theorem"
  in
  let rec items () =
    ignore (sym st ";");
    if (peek st).k = TEof then ()
    else if kw st "implies_accepts" then (
      direction := ImplyAccepts;
      items ())
    else if kw st "accepts_implies" then (
      direction := AcceptsImply;
      items ())
    else if kw st "assume_valid_context" then (
      meta := { !meta with m_assume = true };
      items ())
    else
      match purpose_of_string (match word_of st with Some s -> s | None -> "") with
      | Some p when not (is_sym (let _ = () in peek st) "[") ->
          (* A bare purpose word, not a bracketed predicate. *)
          ignore (ident st);
          set_purpose p;
          items ()
      | _ ->
          let head = String.lowercase_ascii (ident st) in
          if head = "signed_by" then (
            preds := BlasterTransactionSignedBy (parse_operand st) :: !preds;
            items ())
          else if head = "validity_start_after" then (
            preds := start_after (parse_operand st) :: !preds;
            items ())
          else if head = "validity_start_before" then (
            preds := start_before (parse_operand st) :: !preds;
            items ())
          else if head = "validity_start_ge" then (
            preds := start_after (fold_add (parse_operand st) (-1)) :: !preds;
            items ())
          else if head = "validity_end_after" then (
            preds := end_after (parse_operand st) :: !preds;
            items ())
          else if head = "validity_end_before" then (
            preds := end_before (parse_operand st) :: !preds;
            items ())
          else if head = "validity_end_le" then (
            preds := end_before (fold_add (parse_operand st) 1) :: !preds;
            items ())
          else if head = "datum" || head = "redeemer" then (
            expect_sym st ".";
            let field = ident st in
            let op = parse_cmp st in
            let rhs = parse_operand st in
            preds :=
              field_predicate ~redeemer:(head = "redeemer") field op rhs
              :: !preds;
            items ())
          else if sym st "[" then (
            let rec args () =
              if sym st "]" then []
              else
                let v = parse_value st in
                if sym st ";" then v :: args ()
                else (
                  expect_sym st "]";
                  [ v ])
            in
            let xs = args () in
            (match (head, xs) with
            | "parameter", [ n; k ] ->
                meta :=
                  {
                    !meta with
                    m_params =
                      !meta.m_params
                      @ [ {
                            blaster_parameter_name = n;
                            blaster_parameter_kind = param_kind_of st k;
                          } ];
                  }
            | "const", [ n; k; v ] ->
                meta :=
                  {
                    !meta with
                    m_consts =
                      !meta.m_consts
                      @ [ { fc_name = n; fc_kind = const_kind_of st k; fc_value = v } ];
                  }
            | "occurs", [ table; lo; hi ] -> (
                match (int_of_string_opt lo, int_of_string_opt hi) with
                | Some lo, Some hi when lo >= 0 && hi >= lo ->
                    let table = String.uppercase_ascii table in
                    meta :=
                      {
                        !meta with
                        m_bounds =
                          !meta.m_bounds
                          @ [ {
                                tb_field = tx_index table;
                                tb_name = table;
                                tb_min = lo;
                                tb_max = hi;
                              } ];
                      }
                | _ -> fail st "occurs[Table; Min; Max]")
            | "outputs_at_script", [ h; n ] ->
                preds :=
                  BlasterOutputsAtScriptHashCount
                    (k_operand h, k_count st n)
                  :: !preds
            | "inputs_at_script", [ h; n ] ->
                preds :=
                  BlasterInputsAtScriptHashCount
                    (k_operand h, k_count st n)
                  :: !preds
            | "outputs_at_address", [ h; n ] ->
                preds :=
                  BlasterOutputsAtAddressCount
                    (k_operand h, k_count st n)
                  :: !preds
            | "inputs_at_address", [ h; n ] ->
                preds :=
                  BlasterInputsAtAddressCount
                    (k_operand h, k_count st n)
                  :: !preds
            | "outputs_lovelace", [ h; q ] ->
                preds :=
                  BlasterOutputsAtScriptHashLovelaceTotalQuantity
                    (k_operand h, k_int st q)
                  :: !preds
            | "inputs_lovelace", [ h; q ] ->
                preds :=
                  BlasterInputsAtScriptHashLovelaceTotalQuantity
                    (k_operand h, k_int st q)
                  :: !preds
            | "mint", [ p; a; q ] ->
                preds :=
                  BlasterMintAssetTotalQuantity
                    (k_operand p, k_operand a, k_int st q)
                  :: !preds
            | "mint_current", [ a; q ] ->
                preds :=
                  BlasterMintCurrentPolicyAssetTotalQuantity
                    (k_operand a, k_int st q)
                  :: !preds
            | "mint_count", [ n ] ->
                preds :=
                  BlasterMintCurrentPolicyAssetCount (k_count st n) :: !preds
            | _ -> fail st ("unknown K theorem item '" ^ head ^ "'"));
            items ())
          else fail st ("unknown K theorem item '" ^ head ^ "'")
  in
  ignore (sym st ";");
  items ();
  let meta = !meta in
  (theorem_node ~filename name meta !direction (List.rev !preds) 0, meta)

let scan_k ~filename source =
  let n = String.length source in
  let theorems = ref [] and ranges = ref [] in
  let consts = ref [] and bounds = ref [] in
  let i = ref 0 in
  let in_string = ref false in
  while !i < n do
    if not !in_string && source.[!i] = '"' then (
      in_string := true;
      incr i)
    else if !in_string then (
      (* A newline closes an unterminated K string the way the Karda
         lexer does, so a later [/theorem[]] is still visible. *)
      if source.[!i] = '\n' || source.[!i] = '\r' then (
        in_string := false;
        incr i)
      else if source.[!i] = '\\' && !i + 1 < n then i := !i + 2
      else if source.[!i] = '"' then (
        in_string := false;
        incr i)
      else incr i)
    else if source.[!i] = '\n' then incr i
    else if
      ( !i = 0
      || source.[!i - 1] = '\n'
      || source.[!i - 1] = ' '
      || source.[!i - 1] = '\t' )
      && !i + 9 <= n
      && String.sub source !i 9 = "/theorem["
    then (
      let start = !i in
      let j = ref (!i + 9) in
      let depth = ref 1 in
      while !j < n && !depth > 0 do
        if source.[!j] = '[' then incr depth
        else if source.[!j] = ']' then decr depth;
        incr j
      done;
      if !depth <> 0 then boom "unterminated /theorem[ ... ] annotation";
      let body = String.sub source (!i + 9) (!j - !i - 10) in
      let th, meta = parse_k_items ~filename body in
      theorems := th :: !theorems;
      ranges := (start, !j) :: !ranges;
      consts := meta.m_consts @ !consts;
      bounds := meta.m_bounds @ !bounds;
      i := !j)
    else incr i
  done;
  (List.rev !theorems, List.rev !ranges, List.rev !consts, List.rev !bounds)

let finish_surface ~filename source theorems ranges consts bounds =
  let schema =
    augment_schema ~datum_record:"DATUM" ~redeemer_record:"REDEEMER"
      { records = []; constants = consts; txinfo_bounds = bounds }
      theorems
  in
  let purpose =
    List.fold_left
      (fun acc t ->
        match (acc, t.node.theorem_purpose) with
        | _, None -> acc
        | None, Some p -> Some p
        | Some a, Some b when a = b -> acc
        | Some _, Some _ ->
            boom "theorems declare conflicting script purposes")
      None theorems
  in
  {
    stripped = blank_ranges source ranges;
    theorems;
    schema;
    purpose;
  }
  |> fun s -> ignore filename; s

(** Forthano/LamAda/LinAda/AdaTalk theorem surface: comment annotations
    in each language's own line-comment idiom, mirroring the inline
    [@test] surface in [Test_spec]:

    {[
      \ @theorem 'VestingClaim'
      \ @for spending
      \ @assume valid context
      \ @when signed by beneficiary of datum
      \ @and validity start after deadline of datum accepts
      \ @end
    ]}

    The annotation text is reassembled into the shared English theorem
    grammar and parsed by [parse_english_theorem]. The annotations are
    comments in the host language, so the stripped source is the
    original source (every frontend lexer already ignores them) and
    no ranges are blanked. An unquoted [@theorem] line is prose and
    ignored, exactly like [@test]. *)
let annotated_prefix = function
  | Forthano -> ("\\ @", false)
  | Lamada -> ("; @", false)
  | Linada -> ("// @", false)
  | Adatalk -> ("\" @", true)
  | Obj_uplc -> ("// @", false)
  | _ -> ("", false)

let trim_ascii s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < !j && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\r') do
    incr i
  done;
  while !j > !i && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t' || s.[!j - 1] = '\r')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

let scan_annotated language ~filename source =
  let prefix, trailing_quote = annotated_prefix language in
  let label = language_name language in
  let plen = String.length prefix in
  let theorems = ref [] and consts = ref [] and bounds = ref [] in
  let current : (string * string list) option ref = ref None in
  (* [@test] blocks belong to [<lang> test] ([Test_spec]); skip them
     here so a source may carry both annotation kinds. *)
  let in_test = ref false in
  let finish_block name body =
    let synthetic =
      "theorem " ^ name ^ " "
      ^ String.concat " " (List.rev body)
      ^ " ;"
    in
    let st = pst_of (lex Trivia_pascal synthetic) in
    let th, meta, _, _ = parse_english_theorem st ~filename ~basic:false in
    theorems := th :: !theorems;
    consts := meta.m_consts @ !consts;
    bounds := meta.m_bounds @ !bounds
  in
  List.iter
    (fun raw_line ->
      let line = trim_ascii raw_line in
      if String.length line >= plen && String.sub line 0 plen = prefix then begin
        let raw =
          trim_ascii (String.sub line plen (String.length line - plen))
        in
        let raw =
          if
            trailing_quote && String.length raw > 0
            && raw.[String.length raw - 1] = '"'
          then trim_ascii (String.sub raw 0 (String.length raw - 1))
          else raw
        in
        let lower = String.lowercase_ascii raw in
        if !in_test then begin
          if lower = "end" then in_test := false
        end else if
          String.starts_with ~prefix:"test " lower && !current = None
        then begin
          let text =
            trim_ascii (String.sub raw 5 (String.length raw - 5))
          in
          if String.length text >= 1 && text.[0] = '\'' then
            in_test := true
        end else if String.starts_with ~prefix:"theorem " lower then begin
          if !current <> None then
            boom (label ^ " nested @theorem annotation");
          let text =
            trim_ascii (String.sub raw 8 (String.length raw - 8))
          in
          let n = String.length text in
          if n >= 1 && text.[0] = '\'' then begin
            if n < 2 || text.[n - 1] <> '\'' then
              boom (label ^ " @theorem requires a quoted name");
            current := Some (String.sub text 1 (n - 2), [])
          end
          (* Unquoted [@theorem] mention: prose, ignored like [@test]. *)
        end else if lower = "end" then begin
          match !current with
          | None -> boom (label ^ " -- @end without -- @theorem")
          | Some (name, body) ->
              finish_block name body;
              current := None
        end else begin
          match !current with
          | None ->
              if String.starts_with ~prefix:"theorem" lower then
                boom (label ^ " malformed @theorem annotation")
          | Some (name, body) ->
              (* The whole annotation text ([for spending],
                 [when signed by ...], ...) is theorem text. *)
              current := Some (name, raw :: body)
        end
      end)
    (String.split_on_char '\n' source);
  if !current <> None then boom (label ^ " @theorem without @end");
  (List.rev !theorems, [], List.rev !consts, List.rev !bounds)

let extract_surface ~language ~filename source =
  try
    let theorems, ranges, consts, bounds =
      match language with
      | Forthano | Lamada | Linada | Adatalk | Obj_uplc ->
          scan_annotated language ~filename source
      | Cabol | Cardaql | Spada -> ([], [], [], [])
      | Pascard ->
          let t, r, c, b =
            scan_english ~filename ~basic:false (lex Trivia_pascal source)
          in
          (t, r, c, b)
      | Adabasic ->
          let t, r, c, b =
            scan_english ~filename ~basic:true (lex Trivia_basic source)
          in
          (t, r, c, b)
      | Cardalog ->
          let t, r, c, b = scan_prolog ~filename (lex Trivia_prolog source) in
          (t, r, c, b)
      | Karda -> scan_k ~filename source
      | Uplc_c -> boom "uplC annotations require the C frontend parser"
    in
    Ok (finish_surface ~filename source theorems ranges consts bounds)
  with Surface msg ->
    Error
      (Printf.sprintf "%s blaster: %s" (language_name language) msg)

(* ------------------------------------------------------------------ *)
(* Uniform blaster CLI                                                *)
(* ------------------------------------------------------------------ *)

type blaster_args = {
  ba_file : string;
  ba_output_dir : string;
  ba_prep_fuel : int;
  ba_solver_timeout : int;
  ba_optimization : Cabol_common.Optimization_level.t option;
  ba_unchecked : Cabol_common.Check_policy.cli;
  ba_copy_dirs : string list;
  ba_verbose : bool;
}

let blaster_usage lang =
  Printf.sprintf
    "Usage: %s blaster [FLAGS] FILE -o OUT_DIR\n\
     Flags (before or after FILE): -o/--output/--output-dir OUT_DIR, \\\n\
     --blaster-prep-fuel N, --blaster-solver-timeout N, -O0|-O1|-O2|-O3, \\\n\
     -O N, --no-optimize, --unchecked CLASS[,CLASS...], --checked CLASS|all, \\\n\
     -I DIR, --copy-path DIR, -v/--verbose. --stdout is not supported."
    (language_name lang)

exception Stopped of (unit, int) result

let parse_blaster_argv ~language args =
  let lang = language_name language in
  let err msg =
    Printf.eprintf "%s blaster: %s\n%s\n" lang msg (blaster_usage language);
    Error 2
  in
  let file = ref None and out = ref None in
  let prep_fuel = ref 10000 and timeout = ref 10 in
  let opt = ref None and cli = ref Cabol_common.Check_policy.empty_cli in
  let copy_dirs = ref [] and verbose = ref false in
  let positive_int flag s =
    match int_of_string_opt s with
    | Some n when n > 0 -> Ok n
    | _ -> Error (flag ^ " must be a positive integer, got " ^ s)
  in
  (* [stop] aborts the walk with the given outcome. *)
  let stop r = raise (Stopped r) in
  let rec set_int target flag v rest =
    match positive_int flag v with
    | Ok n -> target := n; go rest
    | Error m -> stop (err m)
  and set_cli add v rest =
    match add !cli v with
    | Ok c -> cli := c; go rest
    | Error m -> stop (err m)
  and go = function
    | [] -> Ok ()
    | ("-h" | "--help" | "help") :: _ ->
        print_endline (blaster_usage language);
        stop (Error 0)
    | "--stdout" :: _ ->
        stop (err "--stdout is not supported for blaster; use -o OUT_DIR")
    | ("-o" | "--output" | "--output-dir") :: v :: rest -> out := Some v; go rest
    | ("-o" | "--output" | "--output-dir") :: [] ->
        stop (err "missing value for -o/--output")
    | "--blaster-prep-fuel" :: v :: rest -> set_int prep_fuel "--blaster-prep-fuel" v rest
    | "--blaster-prep-fuel" :: [] ->
        stop (err "missing value for --blaster-prep-fuel")
    | "--blaster-solver-timeout" :: v :: rest ->
        set_int timeout "--blaster-solver-timeout" v rest
    | "--blaster-solver-timeout" :: [] ->
        stop (err "missing value for --blaster-solver-timeout")
    | "-O0" :: r -> opt := Some Cabol_common.Optimization_level.O0; go r
    | "-O1" :: r -> opt := Some Cabol_common.Optimization_level.O1; go r
    | "-O2" :: r -> opt := Some Cabol_common.Optimization_level.O2; go r
    | "-O3" :: r -> opt := Some Cabol_common.Optimization_level.O3; go r
    | "-O" :: v :: r -> (
        match Cabol_common.Optimization_level.of_string v with
        | level ->
            opt := Some level;
            go r
        | exception Failure m -> stop (err m))
    | "-O" :: [] -> stop (err "missing value for -O")
    | "--no-optimize" :: r ->
        opt := Some Cabol_common.Optimization_level.O0; go r
    | "--unchecked" :: v :: r ->
        set_cli Cabol_common.Check_policy.add_unchecked v r
    | "--unchecked" :: [] -> stop (err "missing value for --unchecked")
    | "--checked" :: v :: r -> set_cli Cabol_common.Check_policy.add_checked v r
    | "--checked" :: [] -> stop (err "missing value for --checked")
    | "-I" :: v :: r -> copy_dirs := v :: !copy_dirs; go r
    | "-I" :: [] -> stop (err "missing value for -I")
    | "--copy-path" :: v :: r -> copy_dirs := v :: !copy_dirs; go r
    | "--copy-path" :: [] -> stop (err "missing value for --copy-path")
    | "-v" :: r -> verbose := true; go r
    | "--verbose" :: r -> verbose := true; go r
    | "--" :: r ->
        List.iter
          (fun f ->
            match !file with
            | None -> file := Some f
            | Some _ -> stop (err ("unexpected argument: " ^ f)))
          r;
        Ok ()
    | a :: r ->
        let attached prefix_opt value =
          match prefix_opt with
          | Some v -> out := Some v; go r
          | None -> ignore value; go r
        in
        if String.length a > 9 && String.starts_with ~prefix:"--output=" a then
          attached (Some (String.sub a 9 (String.length a - 9))) ()
        else if String.length a > 2 && String.starts_with ~prefix:"-o" a && a.[2] <> 'O' then
          attached (Some (String.sub a 2 (String.length a - 2))) ()
        else if String.starts_with ~prefix:"--blaster-prep-fuel=" a then
          set_int prep_fuel "--blaster-prep-fuel"
            (String.sub a 20 (String.length a - 20)) r
        else if String.starts_with ~prefix:"--blaster-solver-timeout=" a then
          set_int timeout "--blaster-solver-timeout"
            (String.sub a 25 (String.length a - 25)) r
        else if String.starts_with ~prefix:"--unchecked=" a then
          set_cli Cabol_common.Check_policy.add_unchecked
            (String.sub a 12 (String.length a - 12)) r
        else if String.starts_with ~prefix:"--checked=" a then
          set_cli Cabol_common.Check_policy.add_checked
            (String.sub a 10 (String.length a - 10)) r
        else if String.length a > 2 && String.starts_with ~prefix:"-I" a then begin
          copy_dirs := String.sub a 2 (String.length a - 2) :: !copy_dirs; go r
        end else if String.length a > 0 && a.[0] = '-' then
          stop (err ("unknown flag: " ^ a))
        else begin
          match !file with
          | None -> file := Some a; go r
          | Some _ -> stop (err ("unexpected argument: " ^ a))
        end
  in
  let outcome = try go args with Stopped r -> r in
  match outcome with
  | Error _ as e -> e
  | Ok () -> (
      match !file, !out with
      | None, _ -> err "missing FILE"
      | _, None ->
          err "missing -o OUT_DIR (the Blaster project directory is required)"
      | Some f, Some o ->
          Ok
            {
              ba_file = f;
              ba_output_dir = o;
              ba_prep_fuel = !prep_fuel;
              ba_solver_timeout = !timeout;
              ba_optimization = !opt;
              ba_unchecked = !cli;
              ba_copy_dirs = List.rev !copy_dirs;
              ba_verbose = !verbose;
            })

(* pluc flat encoding                                                 *)
(* ------------------------------------------------------------------ *)

let pluc_flat_encode uplc_text =
  let tmp_in = Filename.temp_file "cabol_blaster_" ".uplc" in
  let tmp_out = Filename.temp_file "cabol_blaster_" ".flat" in
  let oc = open_out tmp_in in
  output_string oc uplc_text;
  close_out oc;
  let cmd =
    Printf.sprintf "pluc --echo --output-format flat %s > %s 2>/dev/null"
      (Filename.quote tmp_in) (Filename.quote tmp_out)
  in
  let rc = Sys.command cmd in
  let bytes =
    if rc = 0 && Sys.file_exists tmp_out then begin
      let ic = open_in_bin tmp_out in
      let n = in_channel_length ic in
      let b = Bytes.create n in
      really_input ic b 0 n;
      close_in ic;
      b
    end else Bytes.empty
  in
  (try Sys.remove tmp_in with _ -> ());
  (try Sys.remove tmp_out with _ -> ());
  if rc <> 0 then
    failwith
      (Printf.sprintf
         "pluc --output-format flat failed (exit %d). \
          Ensure pluc is on PATH (e.g. via `nix develop`)." rc);
  if Bytes.length bytes = 0 then
    failwith
      "pluc --output-format flat produced no output (exit 0, empty file). \
       Ensure the pluc on PATH is functional.";
  bytes

let run_family_blaster ~language (args : blaster_args) compile =
  let lang = language_name language in
  let source =
    try
      let ic = open_in_bin args.ba_file in
      Fun.protect
        ~finally:(fun () -> close_in_noerr ic)
        (fun () -> really_input_string ic (in_channel_length ic))
    with Sys_error msg ->
      Printf.eprintf "%s blaster: %s\n" lang msg;
      exit 1
  in
  match extract_surface ~language ~filename:args.ba_file source with
  | Error msg ->
      prerr_endline msg;
      1
  | Ok surface when surface.theorems = [] ->
      Printf.eprintf
        "%s blaster: no theorem declared in %s\n" lang args.ba_file;
      1
  | Ok surface -> (
      match
        compile args.ba_optimization args.ba_unchecked args.ba_copy_dirs
          args.ba_file surface.stripped
      with
      | Error msg ->
          Printf.eprintf "%s blaster: %s\n" lang msg;
          1
      | Ok uplc_text -> (
          match
            (try Ok (pluc_flat_encode uplc_text) with Failure msg -> Error msg)
          with
          | Error msg ->
              Printf.eprintf "%s blaster: %s\n" lang msg;
              1
          | Ok flat_bytes -> (
              let purpose =
                match surface.purpose with Some p -> p | None -> Spending
              in
              try
                emit_project ~language
                  ~contract_id:(contract_id_of_filename args.ba_file)
                  ~purpose ~records:surface.schema.records
                  ~constants:surface.schema.constants
                  ~occurs:surface.schema.txinfo_bounds
                  ~theorems:surface.theorems ~uplc_text ~flat_bytes
                  ~output_dir:args.ba_output_dir
                  ~prep_fuel:args.ba_prep_fuel
                  ~solver_timeout:args.ba_solver_timeout ();
                Printf.eprintf "Wrote Blaster project %s\n" args.ba_output_dir;
                0
              with Failure msg ->
                Printf.eprintf "%s blaster: %s\n" lang msg;
                1)))

let emit_compiled_invariants ~language ~purpose ~validator ~invariants
    ~prep_fuel ~solver_timeout ~output_dir =
  if invariants = [] then invalid_arg "no invariant declared";
  let module S = Blaster_scaffold_internal in
  S.ensure_dir output_dir;
  let path name = Filename.concat output_dir name in
  S.ensure_dir (path "artifacts");
  S.ensure_dir (path "CabolBlaster");
  S.write_text_file (path "lakefile.lean") S.lakefile;
  S.write_text_file (path "lean-toolchain") (S.lean_toolchain ^ "\n");
  let prepared = Buffer.create 1024 and theorems = Buffer.create 1024 in
  Buffer.add_string prepared
    "import Blaster\nimport PlutusCore.Data\nimport PlutusCore.UPLC\nimport PlutusCore.UPLC.Utils\nimport CardanoLedgerApi.V3\n\nopen CardanoLedgerApi.V3\nopen PlutusCore.UPLC.Utils\nset_option maxHeartbeats 80000000\n\n";
  Buffer.add_string theorems
    "import CabolBlaster.Prepared\n\nopen CardanoLedgerApi.V3\nopen PlutusCore.UPLC.Utils\nset_option maxHeartbeats 80000000\n\n";
  let artifact id text flat =
    S.write_text_file (path ("artifacts/" ^ id ^ ".uplc")) text;
    S.write_binary_file (path ("artifacts/" ^ id ^ ".flat")) flat;
    let cbor = "artifacts/" ^ id ^ ".single-cbor.hex" in
    S.write_text_file (path cbor) (S.single_cbor_wrap_hex flat ^ "\n");
    Buffer.add_string prepared
      (Printf.sprintf "#import_uplc %s PlutusV3 single_cbor_hex %S\n#prep_uplc applied_%s %s %s %d\n\n"
        id cbor id id (S.lean_input_constructor purpose) prep_fuel)
  in
  let text, flat = validator in artifact "validator" text flat;
  List.iteri (fun i (_name, text, flat) ->
    let id = Printf.sprintf "invariant_%d" i in
    artifact id text flat;
    Buffer.add_string theorems
      (Printf.sprintf
        "theorem safety_%d : forall (ctx : ScriptContext),\n  isSuccessful (applied_validator.prop ctx) ->\n  isSuccessful (applied_%s.prop ctx) := by\n  intro ctx\n  blaster (timeout: %d)\n\n"
        i id solver_timeout)) invariants;
  S.write_text_file (path "CabolBlaster/Prepared.lean") (Buffer.contents prepared);
  S.write_text_file (path "CabolBlaster/Theorems.lean") (Buffer.contents theorems);
  S.write_text_file (path "CabolBlaster.lean") "import CabolBlaster.Theorems\n";
  let json = `Assoc [
    "language", `String (language_name language);
    "status", `String "emitted-not-proved";
    "semantics", `String "accepted validator implies accepted invariant (fuel-bounded CEK)";
    "lean", `Assoc ["buildTargets", `List [`String "CabolBlaster.Theorems"];
      "prepFuel", `Int prep_fuel; "solverTimeoutSeconds", `Int solver_timeout];
    "invariants", `List (List.mapi (fun i (name, _, _) ->
      `Assoc ["name", `String name; "theorem", `String (Printf.sprintf "safety_%d" i)]) invariants)
  ] in
  S.write_text_file (path "manifest.json") (Yojson.Safe.pretty_to_string json ^ "\n");
  S.write_text_file (path "README.md")
    "# Compiled safety invariants\n\nEach theorem states that an accepted transaction satisfies its separately\ncompiled SQL invariant. Validator and invariant use the same ScriptContext\nand the same explicit CEK fuel bound. These files are emitted obligations,\nnot completed proofs. Fuel exhaustion can change a result: replay any\ncounterexample through the production evaluator and check fuel sufficiency.\n\nRun `lake build CabolBlaster.Theorems` under the repository timeout wrapper.\n"
