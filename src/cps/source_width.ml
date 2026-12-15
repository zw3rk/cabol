(** CBL-88 (user decision 2026-11-23: ADDENDUM 12(8) txid rule and
    ADDENDUM 12(1) non-txid fixed-width ledger fields), restored as a
    static source check. A comparison (or hash/policy/name operand)
    of a fixed-width ledger slot against compile-time-known bytes of
    a different width can never match, so it is a located CBL-88
    error on the Cardano target; Midnight is unaffected.

    Slots: SELECT byte bindings by kind (SCRIPT-HASH / KEY-HASH /
    POLICY-ID are 28-byte hashes, DATUM-HASH is 32 bytes, ASSET-NAME
    is at most 32 bytes), CURRENT-POLICY-ID and the minting payload
    symbol (28-byte currency symbols), and linkage leaves under a
    FIELD-INDEX TX-ID group (32-byte transaction id) or a
    SIGNATORIES group (28-byte payment key hashes). Whole-TxOutRef
    slots carry no CBL-88 slot of their own.

    Known widths: quoted and hex literals, SELECT literals by kind
    (hex-decoded for hashes, raw for asset names; malformed literals
    stay silent), and FUNCTION results of exactly-known width
    (APPEND-BYTESTRING sums, SLICE-BYTES with a zero start inside a
    known input is its length argument, CONS-BYTES adds one, and the
    SHA-256 / SHA3-256 / BLAKE2B-256 / KECCAK-256 digests are 32
    bytes while BLAKE2B-224 is 28). Everything else is unknown and
    stays silent. Only Equal/NotEqual comparisons are gated.

    Like the legacy lowering, violations record during the walk and
    the smallest source-order refusal raises at the end. *)

open Cabol_common.Ast
module Error = Transform_error

let same_ident a b = String.uppercase_ascii a = String.uppercase_ascii b
let up = String.uppercase_ascii

type slot = Fixed of int | Max of int

let violates = function
  | Fixed w -> fun k -> k <> w
  | Max m -> fun k -> k > m

let expectation = function
  | Fixed w -> Printf.sprintf "is %d bytes" w
  | Max m -> Printf.sprintf "is at most %d bytes" m

let slot_hint = function
  | Fixed 32 ->
      "hint: a transaction id is 64 hexadecimal characters (32 bytes), a \
       64-character x\"...\" hex literal, a txid-typed constant or \
       parameter, or a value read from the ledger"
  | Fixed 28 ->
      "hint: a 28-byte hash is 56 hexadecimal characters, a 56-character \
       x\"...\" hex literal, a hash-typed constant or parameter, or a \
       value read from the ledger"
  | Fixed w ->
      Printf.sprintf
        "hint: this ledger field is %d bytes; compare a %d-byte value, a \
         constant or parameter of that width, or a value read from the \
         ledger"
        w w
  | Max m ->
      Printf.sprintf
        "hint: this ledger field is at most %d bytes; compare a value of \
         at most %d bytes, or a value read from the ledger"
        m m

type select_kind = Hash of int | Asset | Txoutref

type env = {
  prog : program;
  linkage_records : (string * loc * data_entry node list) list;
  linkage_params : string list;
  select_cbl88 : (string * select_kind * string) list;
  select_utxo_names : string list;
  select_script_hashes : (string * string) list;
  script_params : string list;
  purpose : program_purpose;
  datum_name : string option;
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  binders : string list; (* uppercase scoped binder names *)
}

let pending : (loc * string) list ref = ref []

let record loc msg = pending := !pending @ [ (loc, msg) ]

let bind env names = { env with binders = List.map up names @ env.binders }
let is_binder env name = List.mem (up name) env.binders

let make_env prog =
  let records = prog.data.node.linkage_records in
  let params = List.map (fun (n, _, _) -> n) records in
  let scripts =
    List.filter_map
      (function
        | SelectScript (n, lit) -> Some (n, Hash 28, lit)
        | SelectKeyHash (n, lit) -> Some (n, Hash 28, lit)
        | SelectBytes (n, SelectPolicyId, lit) -> Some (n, Hash 28, lit)
        | SelectBytes (n, SelectDatumHash, lit) -> Some (n, Hash 32, lit)
        | SelectBytes (n, SelectAssetName, lit) -> Some (n, Asset, lit)
        | SelectData _ | SelectAddress _ -> None
        | SelectUtxo _ | SelectReferenceInput _ -> None)
      prog.environment.node.reference_scripts
  in
  let utxos =
    List.filter_map
      (function
        | SelectUtxo (n, lit) -> Some (n, Txoutref, lit)
        | _ -> None)
      prog.environment.node.reference_inputs
  in
  let reference_input_names =
    List.filter_map
      (function
        | SelectReferenceInput (n, _, _) -> Some n | _ -> None)
      prog.environment.node.reference_inputs
  in
  let pieces =
    Cabol_common.Linkage_role.of_records ~skip:reference_input_names records
  in
  {
    prog;
    linkage_records = records;
    linkage_params = params;
    select_cbl88 = scripts @ utxos;
    select_utxo_names =
      List.filter_map
        (function SelectUtxo (n, _) -> Some n | _ -> None)
        prog.environment.node.reference_inputs;
    select_script_hashes =
      List.filter_map
        (function SelectScript (n, h) -> Some (n, h) | _ -> None)
        prog.environment.node.reference_scripts;
    script_params = List.map fst prog.script_parameters;
    purpose = prog.identification.node.script_purpose;
    datum_name = pieces.datum;
    redefines =
      Redefines_utils.build_full_redefines_map
        (prog.data.node.working_storage
        @ List.concat_map (fun (_, _, e) -> e) records);
    binders = [];
  }

(* --- locations (mirroring the legacy span tables) --- *)

let op_loc env fallback op =
  let spans = env.prog.read_operand_spans in
  match List.find_opt (fun (stored, _) -> stored == op) spans with
  | Some (_, loc) -> loc
  | None -> (
      match op with
      | OpIdentifier s -> (
          match
            List.find_opt
              (fun (stored, _) ->
                match stored with OpIdentifier t -> t == s | _ -> false)
              spans
          with
          | Some (_, loc) -> loc
          | None -> fallback)
      | _ -> fallback)

let id_loc env fallback name =
  let spans = env.prog.read_operand_spans in
  match
    List.find_opt
      (fun (stored, _) ->
        match stored with OpIdentifier t -> t == name | _ -> false)
      spans
  with
  | Some (_, loc) -> loc
  | None -> (
      match Transform_utils.occ_loc_of env.prog.occ_identities name with
      | Some loc -> loc
      | None -> fallback)

(* --- known widths --- *)

let is_hex_digit c =
  (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

let hex_len s =
  let n = String.length s in
  if n mod 2 <> 0 then None
  else if String.for_all is_hex_digit s then Some (n / 2)
  else None

let select_entry env id =
  List.find_opt (fun (n, _, _) -> same_ident n id) env.select_cbl88

let known_select_bytes = function
  | Hash _, lit -> hex_len lit
  | Asset, lit -> Some (String.length lit)
  | Txoutref, _ -> None

let slot_of_select = function
  | Hash w -> Some (Fixed w) | Asset -> Some (Max 32) | Txoutref -> None

let rec known_bytes env op =
  match op with
  | OpLiteral s -> Some (String.length s)
  | OpIdentifier id -> (
      match select_entry env id with
      | Some (_, kind, lit) -> known_select_bytes (kind, lit)
      | None -> None)
  | OpFunctionCall (fname, args) -> (
      let key = Cabol_validation.Type_checker.canonical_function_key fname in
      let known_int = function OpInteger n -> Some n | _ -> None in
      match (key, args) with
      | "APPEND-BYTESTRING", [ a; b ] -> (
          match (known_bytes env a, known_bytes env b) with
          | Some x, Some y -> Some (x + y)
          | _ -> None)
      | "CONS-BYTES", [ i; bs ] -> (
          match (known_int i, known_bytes env bs) with
          | Some _, Some y -> Some (1 + y)
          | _ -> None)
      | "SLICE-BYTES", [ start; len; bs ] -> (
          match (known_int start, known_int len, known_bytes env bs) with
          | Some 0, Some n, Some m when n >= 0 && n <= m -> Some n
          | _ -> None)
      | ("SHA-256" | "SHA3-256" | "BLAKE2B-256" | "KECCAK-256"), [ _ ] ->
          Some 32
      | "BLAKE2B-224", [ _ ] -> Some 28
      | "RIPEMD-160", [ _ ] -> Some 20
      | _ -> None)
  | _ -> None

let describe_known env op k =
  let show_lit s =
    if String.length s <= 24 then Printf.sprintf "\"%s\"" s
    else Printf.sprintf "\"%s...\"" (String.sub s 0 24)
  in
  match op with
  | OpLiteral s -> Printf.sprintf "the %s literal (%d bytes)" (show_lit s) k
  | OpIdentifier id -> (
      match select_entry env id with
      | Some _ -> Printf.sprintf "SELECT %s (%d bytes)" id k
      | None -> Printf.sprintf "%s (%d bytes)" id k)
  | OpFunctionCall (fname, args) ->
      Printf.sprintf "FUNCTION %s(%s) (%d bytes)" fname
        (String.concat ", " (List.map Cabol_common.Ast_pp.show_operand args))
        k
  | _ -> Printf.sprintf "the value (%d bytes)" k

let refuse_compare env slot what known_op known_loc =
  match known_bytes env known_op with
  | Some k when violates slot k ->
      record known_loc
        (Printf.sprintf "cannot compare %s with %s: %s %s, so this check \
                         can never match\n%s"
           what
           (describe_known env known_op k)
           what (expectation slot) (slot_hint slot))
  | _ -> ()

let check_hash_operand env stmt_loc slot what op =
  let at = op_loc env stmt_loc op in
  refuse_compare env slot what op at

let is_empty_literal = function OpLiteral "" -> true | _ -> false

let check_policy_name env stmt_loc what policy_op name_op =
  if is_empty_literal policy_op && is_empty_literal name_op then ()
  else (
    check_hash_operand env stmt_loc (Fixed 28)
      (what ^ " currency symbol (28-byte policy id)")
      policy_op;
    check_hash_operand env stmt_loc (Max 32)
      (what ^ " token name (at most 32 bytes)")
      name_op)

let check_hex_literal env slot what lit =
  match hex_len lit with
  | Some k when violates slot k ->
      let show =
        if String.length lit <= 30 then Printf.sprintf "\"%s\"" lit
        else Printf.sprintf "\"%s...\"" (String.sub lit 0 30)
      in
      record env.prog.environment.loc
        (Printf.sprintf "cannot use %s for %s: it decodes to %d bytes but \
                         %s %s, so this check can never match\n%s"
           show what k what (expectation slot) (slot_hint slot))
  | _ -> ()

(* --- linkage slot resolution --- *)

let entries_for_param env param_name =
  let rec go records params =
    match (records, params) with
    | (_, _, entries) :: rest_records, p :: rest_params ->
        if same_ident p param_name then Some entries
        else go rest_records rest_params
    | _ -> None
  in
  go env.linkage_records env.linkage_params

let indexed_group_desc env name =
  let rec search_entries entries =
    match entries with
    | [] -> None
    | e :: rest -> (
        match e.node with
        | DataDescription d ->
            if same_ident d.name name && d.field_index <> None then Some d
            else (
              match search_entries d.subordinates with
              | Some _ as found -> found
              | None -> search_entries rest)
        | ConditionName _ -> search_entries rest)
  in
  let rec search_records = function
    | [] -> None
    | (_, _, entries) :: rest -> (
        match search_entries entries with
        | Some _ as found -> found
        | None -> search_records rest)
  in
  search_records env.linkage_records

let linkage_group_slot env (result : Field_resolver.resolution_result) =
  let tx_id = Cabol_common.Plutus_v3.TxInfo.tx_id in
  let signatories = Cabol_common.Plutus_v3.TxInfo.signatories in
  let slot_of_index = function
    | Some i when i = tx_id -> Some (Fixed 32)
    | Some i when i = signatories -> Some (Fixed 28)
    | _ -> None
  in
  match entries_for_param env result.param_name with
  | None -> None
  | Some entries ->
      let rec walk entries path =
        match path with
        | [] -> None
        | seg :: rest -> (
            match
              List.find_opt
                (fun e ->
                  match e.node with
                  | DataDescription d -> same_ident d.name seg
                  | ConditionName _ -> false)
                entries
            with
            | None -> None
            | Some e -> (
                match e.node with
                | ConditionName _ -> None
                | DataDescription d -> (
                    match slot_of_index d.field_index with
                    | Some _ as found -> found
                    | None -> walk d.subordinates rest)))
      in
      (match walk entries result.field_path with
      | Some _ as found -> found
      | None -> (
          match indexed_group_desc env result.param_name with
          | Some d -> slot_of_index d.field_index
          | None -> None))

let linkage_leaf_desc env (result : Field_resolver.resolution_result) =
  match entries_for_param env result.param_name with
  | None -> None
  | Some entries ->
      let rec walk entries path =
        match path with
        | [] -> None
        | seg :: rest -> (
            match
              List.find_opt
                (fun e ->
                  match e.node with
                  | DataDescription d -> same_ident d.name seg
                  | ConditionName _ -> false)
                entries
            with
            | None -> None
            | Some e -> (
                match e.node with
                | ConditionName _ -> None
                | DataDescription d -> (
                    match rest with
                    | [] -> Some d
                    | _ -> walk d.subordinates rest)))
      in
      (match walk entries result.field_path with
      | Some _ as found -> found
      | None -> indexed_group_desc env result.param_name)

(* A bare name denotes its linkage leaf unless an earlier binding in
   the legacy resolution order (flow-local binder, REDEFINES alias,
   script parameter) shadows it. *)
let bare_shadowed env id =
  is_binder env id
  || List.assoc_opt id env.redefines <> None
  || List.exists (same_ident id) env.script_params

let linkage_result env op =
  match op with
  | OpIdentifier id ->
      if bare_shadowed env id then None
      else
        Field_resolver.find_field_hierarchical env.linkage_records
          env.linkage_params id
  | OpQualified (field, record) ->
      Field_resolver.resolve_qualified_field env.linkage_records
        env.linkage_params field [ record ]
  | OpQualifiedMulti (field, records) ->
      Field_resolver.resolve_qualified_field env.linkage_records
        env.linkage_params field records
  | OpArrayAccess (field, _) ->
      if bare_shadowed env field then None
      else
        Field_resolver.find_field_hierarchical env.linkage_records
          env.linkage_params field
  | _ -> None

let is_minting_symbol env id =
  match env.purpose with
  | Named Minting -> (
      match env.datum_name with
      | Some datum -> same_ident id datum
      | None -> false)
  | _ -> false

let slot_of_operand env op =
  let linkage_slot what =
    match linkage_result env op with
    | Some result -> (
        match linkage_group_slot env result with
        | Some (Fixed 32 as s) ->
            Some (s, Printf.sprintf "%s (32-byte transaction id)" what)
        | Some (Fixed _ as s) ->
            Some (s, Printf.sprintf "%s (28-byte payment key hash)" what)
        | Some (Max _) | None -> None)
    | None -> None
  in
  match op with
  | OpIdentifier id -> (
      match select_entry env id with
      | Some (_, kind, _) -> (
          match slot_of_select kind with
          | Some s ->
              let what =
                match kind with
                | Hash w -> Printf.sprintf "SELECT %s (%d-byte hash)" id w
                | Asset ->
                    Printf.sprintf "SELECT %s (token name, at most 32 bytes)"
                      id
                | Txoutref -> id
              in
              Some (s, what)
          | None -> None)
      | None ->
          if id = "CURRENT-POLICY-ID" then
            Some (Fixed 28, "CURRENT-POLICY-ID (28-byte minting policy)")
          else if is_minting_symbol env id then
            Some
              ( Fixed 28,
                Printf.sprintf "%s (28-byte minting policy symbol)" id )
          else linkage_slot id)
  | OpQualified (field, _) -> linkage_slot field
  | OpArrayAccess (field, _) -> linkage_slot field
  | OpQualifiedMulti (field, _) -> linkage_slot field
  | _ -> None

let target_is_txininfo_rows env target =
  match
    Field_resolver.find_field_hierarchical env.linkage_records
      env.linkage_params target
  with
  | Some result -> (
      match linkage_leaf_desc env result with
      | Some d -> (
          match d.field_index with
          | Some i ->
              i = Cabol_common.Plutus_v3.TxInfo.inputs
              || i = Cabol_common.Plutus_v3.TxInfo.reference_inputs
          | None -> false)
      | None -> false)
  | None -> false

(* The legacy scalar-known predicate gating the INSPECT ... FOR
   check: an unknown FOR item reports the scalar gate instead. *)
let inspect_id_known env id =
  let ws_name n =
    let rec walk entries =
      List.exists
        (fun entry ->
          match entry.node with
          | DataDescription d -> d.name = n || walk d.subordinates
          | ConditionName _ -> false)
        entries
    in
    walk env.prog.data.node.working_storage
  in
  ws_name id
  || List.mem id env.select_utxo_names
  || List.exists (same_ident id) env.script_params
  || (Field_resolver.find_field_hierarchical env.linkage_records
        env.linkage_params id
      <> None
      && (match
            Field_resolver.find_occurs_descent env.linkage_records
              env.linkage_params id
          with
          | Field_resolver.No_occurs_above -> true
          | Field_resolver.Supported _ | Field_resolver.Unsupported _ ->
              false))

let check_inspect_for env stmt_loc target id =
  if target_is_txininfo_rows env target && inspect_id_known env id then
    match slot_of_operand env (OpIdentifier id) with
    | Some (_, what) ->
        record (id_loc env stmt_loc id)
          (Printf.sprintf
             "cannot count %s in %s: the rows are whole spent-input \
              references (TxOutRef: 32-byte transaction id plus index) \
              but %s is bytes, so this tally can never match\n\
              hint: INSPECT ... TALLYING ... FOR a SELECT ... \
              UTXO-REFERENCE name, or a value read from the ledger (a \
              txid slot takes a 64-hex literal (32 bytes), a \
              txid-typed constant or parameter, or a ledger value)"
             what target what)
    | None -> ()

(* --- comparisons --- *)

let check_comparison env op left right =
  match op with
  | Equal | NotEqual -> (
      let operand_of (n : arithmetic_expr node) =
        match n.node with AEOperand o -> Some o | _ -> None
      in
      match (operand_of left, operand_of right) with
      | Some lop, Some rop ->
          (match slot_of_operand env lop with
          | Some (s, what) -> refuse_compare env s what rop right.loc
          | None -> ());
          (match slot_of_operand env rop with
          | Some (s, what) -> refuse_compare env s what lop left.loc
          | None -> ())
      | _ -> ())
  | LessThan | NotLessThan | GreaterThan | NotGreaterThan -> ()

(* --- builtin CALL/FUNCTION operand positions --- *)

let check_builtin_operands env stmt_loc surface name args =
  let norm =
    String.map (fun c -> if c = '_' then '-' else c) (up name)
  in
  let hash what op = check_hash_operand env stmt_loc (Fixed 28) what op in
  let pair what p n = check_policy_name env stmt_loc what p n in
  let tag rest = Printf.sprintf "%s \"%s\"%s" surface norm rest in
  match (norm, args) with
  | ( "COUNT-TX-INPUTS-AT-SCRIPT" | "COUNT-TX-OUTPUTS-AT-SCRIPT"
    | "COUNT-TX-REFERENCE-INPUTS-AT-SCRIPT" ),
    [ h ] ->
      hash (tag " script hash (28 bytes)") h
  | ( "READ-INPUT-DATUM-FIELD-INT" | "READ-INPUT-DATUM-FIELD-BYTES"
    | "READ-INPUT-DATUM-FIELD-DATA" | "READ-OUTPUT-DATUM-FIELD-INT"
    | "READ-OUTPUT-DATUM-FIELD-BYTES" | "READ-OUTPUT-DATUM-FIELD-DATA"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-INT"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-BYTES"
    | "READ-REFERENCE-INPUT-DATUM-FIELD-DATA" ),
    [ h; _ ] ->
      hash (tag " script hash (28 bytes)") h
  | ( "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM-OUTPUT-VALUE-AT-SCRIPT"
    | "COUNT-TX-INPUTS-AT-SCRIPT-WITH-ASSET"
    | "COUNT-TX-OUTPUTS-AT-SCRIPT-WITH-ASSET" ),
    [ h; p; n ] ->
      hash (tag " script hash (28 bytes)") h;
      pair (tag "") p n
  | ("SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM-INPUT-VALUE-AT-ADDRESS"), [ _; p; n ]
    ->
      pair (tag "") p n
  | ( "VALUE-OF-INPUT-ASSET" | "VALUE-OF-OUTPUT-ASSET"
    | "VALUE-OF-NTH-INPUT-ASSET" | "VALUE-OF-NTH-OUTPUT-ASSET"
    | "VALUE-OF-REFERENCE-INPUT-ASSET"
    | "VALUE-OF-NTH-REFERENCE-INPUT-ASSET" ),
    [ _; p; n ] ->
      pair (tag "") p n
  | "READ-OUTPUT-DATUM", [ h ] -> hash (tag " script hash (28 bytes)") h
  | "VALUE-GEQ", [ k; _ ] -> hash (tag " payment key hash (28 bytes)") k
  | ( "VALUE-OF-MINT-ASSET" | "VALUE-SPENT-OF-ASSET"
    | "SUM-OUTPUT-VALUE-OF-ASSET" | "SUM-REFERENCE-INPUT-VALUE-OF-ASSET" ),
    [ p; n ] ->
      pair (tag "") p n
  | "VALUE-PAID-TO-PUBKEY", [ k; p; n ] ->
      hash (tag " payment key hash (28 bytes)") k;
      pair (tag "") p n
  | "COUNT-MINT-ASSETS-UNDER-POLICY", [ p ] ->
      hash (tag " policy (28 bytes)") p
  | _ -> ()

(* --- statement walk --- *)

let rec operand env stmt_loc op =
  match op with
  | OpFunctionCall (fname, args) ->
      check_builtin_operands env stmt_loc "FUNCTION" fname args;
      List.iter (operand env stmt_loc) args
  | OpArrayAccess (_, idxs) -> List.iter (operand env stmt_loc) idxs
  | OpQualifiedArray (_, _, idxs) -> List.iter (operand env stmt_loc) idxs
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ | OpLiteral _
  | OpInteger _ | OpBool _ | OpDecimal _ ->
      ()

let rec arith env stmt_loc = function
  | AEOperand op -> operand env stmt_loc op
  | AEBinary (l, _, r) ->
      arith env stmt_loc l.node;
      arith env stmt_loc r.node
  | AELengthOf _ -> ()

let rec cond env stmt_loc = function
  | CondCompare (l, op, r) ->
      arith env stmt_loc l.node;
      arith env stmt_loc r.node;
      check_comparison env op l r
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue
  | CondFalse ->
      ()
  | CondContainsOp (_, o) -> operand env stmt_loc o
  | CondIn (o, _) -> operand env stmt_loc o
  | CondNot c -> cond env stmt_loc c.node
  | CondAnd (a, b) | CondOr (a, b) ->
      cond env stmt_loc a.node;
      cond env stmt_loc b.node

let voc env stmt_loc = function
  | ValueCond o -> operand env stmt_loc o
  | Condition c -> cond env stmt_loc c.node
  | RangeCond (a, b) ->
      operand env stmt_loc a;
      operand env stmt_loc b

let identifier_hash env stmt_loc slot what id =
  check_hash_operand env stmt_loc slot what (OpIdentifier id)

let replacements env stmt_loc rs =
  List.iter
    (fun (r : datum_replacement) -> operand env stmt_loc r.replace_value)
    rs

let rec assert_walk env stmt_loc = function
  | AssertWithReason (a, _) -> assert_walk env stmt_loc a
  | AssertOutputAtScriptHash (n, id) ->
      identifier_hash env stmt_loc (Fixed 28)
        (Printf.sprintf "ASSERT OUTPUT %d AT SCRIPT-HASH %s (28-byte hash)"
           n id)
        id
  | AssertTxInputAtScriptHash id ->
      identifier_hash env stmt_loc (Fixed 28)
        (Printf.sprintf "ASSERT TX-INPUT AT SCRIPT-HASH %s (28-byte hash)"
           id)
        id
  | AssertContinuingOutput (n, id, clauses) ->
      identifier_hash env stmt_loc (Fixed 28)
        (Printf.sprintf
           "ASSERT CONTINUING OUTPUT %d AT SCRIPT-HASH %s (28-byte hash)" n
           id)
        id;
      List.iter
        (function
          | ContinuingCount o -> operand env stmt_loc o
          | ContinuingDatumConstr (_, ops) ->
              List.iter (operand env stmt_loc) ops
          | ContinuingDatumFrom (_, rs) -> replacements env stmt_loc rs
          | ContinuingValue (p, nm, _) ->
              check_policy_name env stmt_loc
                (Printf.sprintf "ASSERT CONTINUING OUTPUT %d HAS-VALUE" n)
                p nm)
        clauses
  | AssertOutputDatumConstr (_, _, ops) ->
      List.iter (operand env stmt_loc) ops
  | AssertOutputDatumFrom (_, _, rs) -> replacements env stmt_loc rs
  | AssertOutputHasValue _ | AssertOutputHasDatum _ | AssertOutputMatches _
  | AssertMintedValue _ ->
      ()

let rec stmts env ss = List.iter (stmt env) ss

and stmt env (st : statement node) =
  let sloc = st.loc in
  let oloc (n : operand node) = operand env sloc n.node in
  let opt_stmts = Option.iter (stmts env) in
  match st.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      cond env sloc condition.node;
      stmts env then_stmts;
      opt_stmts else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter
        (fun (v, body) ->
          voc env sloc v.node;
          stmts env body)
        when_clauses;
      opt_stmts when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter
        (fun arm -> stmts (bind env arm.arm_binds) arm.arm_stmts)
        arms;
      opt_stmts when_other
  | PerformStmt p -> perform env sloc p
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      oloc src;
      operand env sloc dest
  | MoveCorresponding _ -> ()
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      oloc source;
      operand env sloc dest;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      arith env sloc expr.node;
      opt_stmts on_size_error;
      opt_stmts not_on_size_error
  | InspectStmt { target; for_what; _ } -> (
      match for_what with
      | InspectIdentifier id -> check_inspect_for env sloc target id
      | InspectAnyAsset id ->
          identifier_hash env sloc (Fixed 28)
            (Printf.sprintf
               "INSPECT ... FOR ANY ASSET OF %s (28-byte policy)" id)
            id
      | InspectAll _ -> ())
  | InspectReplacingStmt { search; replacement; _ } ->
      operand env sloc search;
      operand env sloc replacement
  | ValidateStmt (ValidateSignature id) ->
      identifier_hash env sloc (Fixed 28)
        (Printf.sprintf
           "VALIDATE SIGNATURES signer %s (28-byte payment key hash)" id)
        id
  | ValidateStmt (ValidateSignatureThreshold t) ->
      List.iter
        (fun id ->
          identifier_hash env sloc (Fixed 28)
            (Printf.sprintf
               "VALIDATE SIGNATURES signer %s (28-byte payment key hash)" id)
            id)
        t.threshold_signers;
      operand env sloc t.threshold_at_least
  | ValidateStmt
      (ValidateTimeAfter _ | ValidateTimeBefore _ | ValidateRangeEndAfter _) ->
      ()
  | AssertStmt a -> assert_walk env sloc a
  | StringStmt s ->
      List.iter
        (fun (src, delim) ->
          operand env sloc src;
          match delim with
          | Some (DelimitedBy d) -> operand env sloc d
          | Some DelimitedSize | None -> ())
        s.sources
  | UnstringStmt u ->
      operand env sloc u.source;
      List.iter (operand env sloc) u.delimiters
  | SetStmt (SetIndex (_, value)) -> operand env sloc value
  | SetStmt (SetCondition _) -> ()
  | SearchStmt (SearchBasic { when_clauses; at_end; varying; _ }) ->
      let env = bind env (Option.to_list varying) in
      List.iter
        (fun (w, body) ->
          cond env sloc w.node;
          stmts env body)
        when_clauses;
      stmts env at_end
  | SearchStmt (SearchAll { when_clause; at_end; _ }) ->
      let w, body = when_clause in
      cond env sloc w.node;
      stmts env body;
      stmts env at_end
  | CallStmt c -> (
      (match c.call_target with
      | CallLiteral name ->
          check_builtin_operands env sloc "CALL" name c.using_params
      | CallIdentifier _ -> ());
      List.iter (operand env sloc) c.using_params)
  | GobackStmt ret -> Option.iter (operand env sloc) ret
  | DisplayStmt op -> operand env sloc op
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()

and perform env stmt_loc = function
  | PerformParagraph _ | PerformThru _ -> ()
  | PerformVarying { varying; from; by; until; body } ->
      operand env stmt_loc from.node;
      operand env stmt_loc by.node;
      cond env stmt_loc until.node;
      stmts (bind env [ varying ]) body
  | PerformUntil { until; body } ->
      cond env stmt_loc until.node;
      stmts env body
  | PerformVaryingMap { key_var; value_var; body; _ } ->
      stmts (bind env [ key_var; value_var ]) body
  | PerformTimes { count; body } ->
      operand env stmt_loc count.node;
      stmts env body
  | PerformTestAfter inner -> perform env stmt_loc inner

(* --- entry point --- *)

let check_select_binds env =
  List.iter
    (fun s ->
      match s with
      | SelectUtxo (name, lit) -> (
          match String.split_on_char '#' lit with
          | [ hash_hex; _ ] ->
              check_hex_literal env (Fixed 32)
                (Printf.sprintf
                   "SELECT %s ASSIGN TO UTXO-REFERENCE (32-byte \
                    transaction id)"
                   name)
                hash_hex
          | _ -> ())
      | SelectReferenceInput (name, target, filters) ->
          let hash_hex =
            match target with
            | ScriptHashLiteral lit -> Some lit
            | ScriptHashBinding bname ->
                List.assoc_opt bname env.select_script_hashes
          in
          (match hash_hex with
          | Some lit ->
              check_hex_literal env (Fixed 28)
                (Printf.sprintf
                   "SELECT %s ASSIGN TO REFERENCE-INPUT AT SCRIPT-HASH \
                    (28-byte hash)"
                   name)
                lit
          | None -> ());
          List.iter
            (function
              | ReferenceInputContainingAsset (p, n) ->
                  check_policy_name env env.prog.environment.loc
                    "reference input CONTAINING ASSET" p n
              | ReferenceInputDatumFieldEquals _
              | ReferenceInputDatumFieldCompare _
              | ReferenceInputDatumFieldConstrTagIs _ ->
                  ())
            filters
      | SelectScript _ | SelectKeyHash _ | SelectBytes _ | SelectData _
      | SelectAddress _ ->
          ())
    env.prog.environment.node.reference_inputs

let validate prog =
  if prog.environment.node.compiler_target <> CardanoUplcV3 then ()
  else (
    pending := [];
    let env = make_env prog in
    check_select_binds env;
    let proc = prog.procedure.node in
    List.iter
      (fun (p : paragraph node) -> List.iter (stmts env) p.node.sentences)
      proc.paragraphs;
    List.iter
      (fun (ep : entry_point node) -> List.iter (stmts env) ep.node.entry_sentences)
      proc.entry_points;
    match !pending with
    | [] -> ()
    | first :: rest ->
        let loc, msg =
          List.fold_left
            (fun ((bloc, _) as best) ((loc, _) as cand) ->
              if (loc.line_start, loc.col_start)
                 < (bloc.line_start, bloc.col_start)
              then cand
              else best)
            first rest
        in
        Error.raise (Error.StringRule (loc, "CBL-88", msg))
  )
