(** CBL-66/CBL-67 static source checks, restored from the legacy
    CPS lowering ([Transform_expr] in the pre-retirement tree): the
    operand-kind classifier and every diagnostic string/location
    below mirror that seam ([operand_check_info] /
    [classify_condition_operand] / lane 38's compare view), rebuilt
    over source declarations, program-wide writes and binder scopes
    instead of the lowering context. Only DEFINITE kind mismatches
    refuse ([Unknown] stays lenient, exactly as before); the
    Cardano gate is the legacy CBL-57 gate. *)

open Cabol_common.Ast
module Error = Transform_error

let up = String.uppercase_ascii
let same_ident a b = up a = up b

(* ---------- kinds ---------- *)

type kind =
  | KBytes
  | KInt
  | KBool
  | KList
  | KUtxo
  | KData
  | KG1
  | KG2
  | KMlResult
  | KUnknown

type info = { kind : kind; pic : string option; kind38 : kind }

let info kind pic = { kind; pic; kind38 = kind }
let unknown_info = info KUnknown None

(* ---------- declarations ---------- *)

type decl = {
  desc : data_description;
  chain : data_description list; (* outermost group .. this item *)
  ws : bool;
}

type cond_decl = { cn : condition_name; parent : decl }

type binder = {
  bname : string; (* uppercase *)
  binfo : info option; (* [None] = unproven binder *)
  bpattern : bool;
}

type globals = {
  prog : program;
  ws_decls : decl list;
  lk_decls : decl list;
  conds : cond_decl list;
  selects : (string * kind) list; (* Data or Utxo *)
  select_utxo_exact : string list;
  script_params : string list;
  using_names : string list;
  written : (string * kind option) list; (* uppercase name, proven kind *)
  written_names : string list;
  rebind_counts : (string * int) list;
  minting_payload : string option;
  purpose : program_purpose;
}

let has_data_children (d : data_description) =
  List.exists
    (fun (e : data_entry node) ->
      match e.node with
      | DataDescription dd -> dd.level <> Level88
      | ConditionName _ -> false)
    d.subordinates

let pic_is_alpha pic =
  String.contains pic 'X' || String.contains pic 'x'
  || String.contains pic 'A' || String.contains pic 'a'

let pic_is_numeric pic =
  (* Repetition counts in parentheses carry no digit positions
     ([PIC X(9)] is alphanumeric, [PIC 9(4)] numeric). *)
  let buf = Buffer.create (String.length pic) in
  let rec go i =
    if i < String.length pic then
      match pic.[i] with
      | '(' ->
          let rec skip j =
            if j >= String.length pic || pic.[j] = ')' then j + 1
            else skip (j + 1)
          in
          go (skip i)
      | c -> Buffer.add_char buf c; go (i + 1)
  in
  go 0;
  let stripped = Buffer.contents buf in
  (not (pic_is_alpha stripped))
  && (String.contains stripped '9' || String.contains stripped 'Z'
      || String.contains stripped '*')

let binds_integer (d : data_description) =
  match d.value with
  | Some (OpLiteral _) -> false
  | Some (OpIdentifier id) -> (
      match up id with "LOW-VALUE" | "LOW-VALUES" -> false | _ -> true)
  | Some _ -> true
  | None -> (
      match d.usage with
      | Some (Binary | Data) -> false
      | _ -> (
          match d.picture with
          | Some pic -> pic_is_numeric pic
          | None -> false))

let scalar_shape (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)

let display_shape (d : data_description) =
  scalar_shape d
  && (match d.usage with None | Some Display -> true | _ -> false)

(** Candidate kind of a declaration ignoring writes and table
    shape (write-source classification, element reads). *)
let desc_candidate_simple (d : data_description) : kind =
  match d.usage with
  | Some Data when scalar_shape d -> if binds_integer d then KInt else KBytes
  | Some Binary when scalar_shape d && binds_integer d -> KInt
  | Some Data -> KUnknown
  | Some Binary -> KUnknown
  | Some (Display | Blockchain _) | None ->
      if not (display_shape d) then KUnknown
      else (
        match d.picture with
        | Some pic when pic_is_numeric pic && binds_integer d -> KInt
        | Some pic when pic_is_alpha pic && not (binds_integer d) -> KBytes
        | None when not (binds_integer d) -> KBytes
        | _ -> KUnknown)
  | Some (Comp5 | OctetVector | ComputationalX) -> KUnknown

let writes_of g name =
  List.filter_map
    (fun (n, k) -> if n = up name then Some k else None)
    g.written

(** Full WS declaration kind: candidate proof dropped when any
    program-wide write to the name is not proven to store the
    candidate kind (the legacy write fixpoint, flow-insensitive).
    USAGE DATA instead joins its initial kind with every write. *)
let ws_desc_kind g (decl : decl) : kind =
  let d = decl.desc in
  let any_occurs =
    List.exists (fun x -> x.occurs <> None || x.occurs_dynamic) decl.chain
  in
  if List.exists (fun x -> x.redefines <> None) decl.chain then KUnknown
  else if any_occurs then
    (* Unsubscripted table / table-field read: a list only while no
       scalar write rebinds the bare name. *)
    match d.occurs with
    | Some (n, _) when n > 0 && writes_of g d.name = [] -> KList
    | _ -> KUnknown
  else if has_data_children d then KUnknown
  else
    match d.usage with
    | Some Data ->
        if not (scalar_shape d) then KUnknown
        else
          let initial = if binds_integer d then KInt else KBytes in
          let ws = writes_of g d.name in
          if List.for_all (fun k -> k = Some initial) ws then initial
          else KUnknown
    | Some Binary ->
        if scalar_shape d && binds_integer d then
          let ws = writes_of g d.name in
          if
            List.for_all (fun k -> k = Some KInt) ws
          then KInt
          else KUnknown
        else KUnknown
    | Some (Display | Blockchain _) | None ->
        if not (display_shape d) then KUnknown
        else
          let cand =
            match d.picture with
            | Some pic when pic_is_numeric pic && binds_integer d -> KInt
            | Some pic when pic_is_alpha pic && not (binds_integer d) ->
                KBytes
            | None when not (binds_integer d) -> KBytes
            | _ -> KUnknown
          in
          if cand = KUnknown then KUnknown
          else if
            List.for_all (fun k -> k = Some cand) (writes_of g d.name)
          then cand
          else KUnknown
    | Some _ -> KUnknown

let linkage_desc_kind (d : data_description) : kind =
  if display_shape d then
    match d.picture with
    | Some pic when pic_is_numeric pic -> KInt
    | Some pic when pic_is_alpha pic -> KBytes
    | _ -> KUnknown
  else KUnknown

(* ---------- declaration collection ---------- *)

let collect_decls ws entries =
  let rec walk chain entries =
    List.concat_map
      (fun (e : data_entry node) ->
        match e.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let decl = { desc = d; chain = chain @ [ d ]; ws } in
            decl :: walk (chain @ [ d ]) d.subordinates)
      entries
  in
  walk [] entries

let collect_conds ws entries =
  let rec walk chain entries =
    List.concat_map
      (fun (e : data_entry node) ->
        match e.node with
        | ConditionName cn ->
            (match chain with
            | [] -> []
            | _ ->
                [ { cn; parent = { desc = List.hd (List.rev chain);
                                   chain; ws } } ])
        | DataDescription d -> walk (chain @ [ d ]) d.subordinates)
      entries
  in
  walk [] entries

let last_match pred list =
  let rec go acc = function
    | [] -> acc
    | x :: xs -> go (if pred x then Some x else acc) xs
  in
  go None list

let first_match pred list = List.find_opt pred list

(** Bare resolution: WS before LINKAGE; exact spelling preferred;
    last declaration wins among equals (the legacy bare read). *)
let bare_decl g name =
  let pick decls =
    match last_match (fun (d : decl) -> d.desc.name = name) decls with
    | Some _ as found -> found
    | None -> last_match (fun d -> same_ident d.desc.name name) decls
  in
  match pick g.ws_decls with
  | Some _ as found -> found
  | None -> pick g.lk_decls

let first_bare_decl g name =
  match first_match (fun (d : decl) -> d.desc.name = name) g.ws_decls with
  | Some _ as found -> found
  | None ->
      (match first_match (fun d -> same_ident d.desc.name name) g.ws_decls with
      | Some _ as found -> found
      | None -> bare_decl g name)

let qualifiers_match ancestors qualifiers =
  Field_resolver.qualifiers_match ~ancestors qualifiers

let qualified_decl g field records =
  let ancestors (d : decl) =
    List.map
      (fun (x : data_description) -> x.name)
      (match List.rev d.chain with
      | [] -> []
      | _ :: rev_rest -> List.rev rev_rest)
  in
  let pick decls =
    last_match
      (fun (d : decl) ->
        same_ident d.desc.name field
        && qualifiers_match (ancestors d) records)
      decls
  in
  match pick g.lk_decls with
  | Some _ as found -> found
  | None -> (
      match pick g.ws_decls with
      | Some _ as found -> found
      | None -> None)

let resolve_decl g op =
  match op with
  | OpIdentifier id -> bare_decl g id
  | OpQualified (field, record) -> (
      match qualified_decl g field [ record ] with
      | Some _ as found -> found
      | None -> bare_decl g field)
  | OpQualifiedMulti (field, records) -> (
      match qualified_decl g field records with
      | Some _ as found -> found
      | None -> bare_decl g field)
  | OpArrayAccess (arr, _) -> bare_decl g arr
  | OpQualifiedArray (field, record, _) -> (
      match qualified_decl g field [ record ] with
      | Some _ as found -> found
      | None -> bare_decl g field)
  | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _ | OpFunctionCall _ ->
      None

let operand_name = function
  | OpIdentifier id -> Some id
  | OpQualified (f, _) -> Some f
  | OpQualifiedMulti (f, _) -> Some f
  | OpArrayAccess (a, _) -> Some a
  | OpQualifiedArray (f, _, _) -> Some f
  | OpLiteral _ | OpInteger _ | OpDecimal _ | OpBool _ | OpFunctionCall _ ->
      None

let rebind_count g name =
  Option.value ~default:0 (List.assoc_opt (up name) g.rebind_counts)

let is_written g name = List.mem (up name) g.written_names

(* ---------- raw (write-independent) kinds ---------- *)

let function_kind fname =
  match
    Cabol_validation.Type_checker.function_result_kind
      (Cabol_validation.Type_checker.normalise_function_name fname)
  with
  | Cabol_validation.Type_checker.RBool -> KBool
  | Cabol_validation.Type_checker.RInt -> KInt
  | Cabol_validation.Type_checker.RBytes -> KBytes
  | Cabol_validation.Type_checker.RData -> KData
  | Cabol_validation.Type_checker.RG1 -> KG1
  | Cabol_validation.Type_checker.RG2 -> KG2
  | Cabol_validation.Type_checker.RMlResult -> KMlResult
  | Cabol_validation.Type_checker.RUnknown -> KUnknown

let raw_operand_kind g op : kind =
  match op with
  | OpLiteral _ -> KBytes
  | OpInteger _ | OpDecimal _ -> KInt
  | OpBool _ -> KBool
  | OpFunctionCall (fname, _) -> function_kind fname
  | (OpIdentifier _ | OpQualified _ | OpQualifiedMulti _
    | OpArrayAccess _ | OpQualifiedArray _) -> (
      match operand_name op with
      | None -> KUnknown
      | Some name -> (
          match List.find_opt (fun (n, _) -> same_ident n name) g.selects with
          | Some (_, k) -> k
          | None -> (
              match resolve_decl g op with
              | Some d when not d.ws && d.desc.usage = Some Data -> KUnknown
              | Some d -> desc_candidate_simple d.desc
              | None -> (
                  match op with
                  | OpIdentifier id when id = "CURRENT-POLICY-ID"
                                         && g.purpose = Named Minting ->
                      KBytes
                  | OpIdentifier id
                    when g.purpose = Named Minting
                         && (match g.minting_payload with
                             | Some p -> same_ident p id
                             | None -> false) ->
                      KBytes
                  | OpIdentifier id when id = "CURRENT-SPENDING-UTXO"
                                         && g.purpose = Named Spending ->
                      KUtxo
                  | _ -> KUnknown))))

let raw_arith_kind g (e : arithmetic_expr node) : kind =
  match e.node with
  | AEOperand op -> raw_operand_kind g op
  | AEBinary _ -> KInt
  | AELengthOf _ -> KInt

(* ---------- program-wide write / binder collection ---------- *)

let collect_writes_binders g0 prog =
  let written = ref [] in
  let counts = ref [] in
  let add_write name k =
    match name with
    | None -> ()
    | Some n -> written := (up n, k) :: !written
  in
  let add_binder name =
    let u = up name in
    let cur = Option.value ~default:0 (List.assoc_opt u !counts) in
    counts := (u, cur + 1) :: List.remove_assoc u !counts
  in
  let write_operand op k =
    (* Element writes never touch the unsubscripted table storage. *)
    match op with
    | OpArrayAccess _ | OpQualifiedArray _ -> ()
    | _ -> add_write (operand_name op) k
  in
  let raw_op_kind op =
    let k = raw_operand_kind g0 op in
    if k = KUnknown then None else Some k
  in
  let rec stmts ss = List.iter stmt ss
  and stmt (st : statement node) =
    match st.node with
    | IfStmt { then_stmts; else_stmts; _ } ->
        stmts then_stmts;
        Option.iter stmts else_stmts
    | EvaluateStmt { when_clauses; when_other; _ } ->
        List.iter (fun (_, b) -> stmts b) when_clauses;
        Option.iter stmts when_other
    | EvaluateMatchingStmt { arms; when_other; _ } ->
        List.iter
          (fun arm ->
            List.iter add_binder arm.arm_binds;
            stmts arm.arm_stmts)
          arms;
        Option.iter stmts when_other
    | PerformStmt p -> perform p
    | MoveStmt (src, dest) -> write_operand dest (raw_op_kind src.node)
    | MoveDisclosureStmt (_, dest) -> write_operand dest None
    | MoveCorresponding (_, g2, _) -> add_write (Some g2) None
    | AddStmt { dest; on_size_error; not_on_size_error; _ }
    | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
        write_operand dest (Some KInt);
        Option.iter stmts on_size_error;
        Option.iter stmts not_on_size_error
    | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
        let k =
          match raw_arith_kind g0 expr with
          | KUnknown -> None
          | k -> Some k
        in
        add_write (Some dest) k;
        List.iter (fun d -> add_write (Some d) k) extra_dests;
        Option.iter stmts on_size_error;
        Option.iter stmts not_on_size_error
    | InspectStmt { tallying; _ } -> add_write (Some tallying) (Some KInt)
    | InspectReplacingStmt { target; _ } ->
        add_write (Some target) (Some KBytes)
    | StringStmt s ->
        add_write (Some s.target) (Some KBytes);
        Option.iter (fun p -> add_write (Some p) (Some KInt)) s.string_pointer
    | UnstringStmt u ->
        List.iter (fun t -> add_write (Some t) (Some KBytes)) u.targets;
        Option.iter (fun p -> add_write (Some p) (Some KInt)) u.unstring_pointer;
        Option.iter (fun t -> add_write (Some t) (Some KInt)) u.tallying
    | SetStmt (SetIndex (id, v)) -> add_write (Some id) (raw_op_kind v)
    | SetStmt (SetCondition (id, _)) -> add_write (Some id) None
    | SearchStmt s -> search s
    | CallStmt c ->
        Option.iter (fun r -> add_write (Some r) None) c.returning
    | ValidateStmt _ | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
    | GobackStmt _ | AcceptStmt | DisplayStmt _ | ExitCircuitStmt
    | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
        ()
  and search = function
    | SearchBasic { varying; at_end; when_clauses; _ } ->
        Option.iter add_binder varying;
        List.iter (fun (_, b) -> stmts b) when_clauses;
        stmts at_end
    | SearchAll { at_end; when_clause; _ } ->
        stmts (snd when_clause);
        stmts at_end
  and perform = function
    | PerformParagraph _ | PerformThru _ -> ()
    | PerformVarying { varying; body; _ } ->
        add_binder varying;
        add_write (Some varying) (Some KInt);
        stmts body
    | PerformUntil { body; _ } -> stmts body
    | PerformTimes { body; _ } -> stmts body
    | PerformVaryingMap { key_var; value_var; body; _ } ->
        add_binder key_var;
        add_binder value_var;
        stmts body
    | PerformTestAfter inner -> perform inner
  in
  let proc = prog.procedure.node in
  List.iter (fun (p : paragraph node) -> List.iter (List.iter stmt) p.node.sentences)
    proc.paragraphs;
  List.iter
    (fun (ep : entry_point node) -> List.iter (List.iter stmt) ep.node.entry_sentences)
    proc.entry_points;
  (!written, !counts)

let select_name_kind = function
  | SelectUtxo (n, _) -> (n, KUtxo)
  | SelectScript (n, _) | SelectKeyHash (n, _) | SelectData (n, _)
  | SelectReferenceInput (n, _, _) | SelectBytes (n, _, _)
  | SelectAddress (n, _, _) ->
      (n, KData)

let make_globals (prog : program) : globals =
  let ws_entries = prog.data.node.working_storage in
  let lk_records = prog.data.node.linkage_records in
  let ws_decls = collect_decls true ws_entries in
  let lk_decls =
    List.concat_map (fun (_, _, e) -> collect_decls false e) lk_records
  in
  let conds =
    collect_conds true ws_entries
    @ List.concat_map (fun (_, _, e) -> collect_conds false e) lk_records
  in
  let selects =
    List.map select_name_kind
      (prog.environment.node.reference_inputs
      @ prog.environment.node.reference_scripts)
  in
  let select_utxo_exact =
    List.filter_map
      (function SelectUtxo (n, _) -> Some n | _ -> None)
      (prog.environment.node.reference_inputs
      @ prog.environment.node.reference_scripts)
  in
  let proc = prog.procedure.node in
  let using_names =
    (match proc.procedure_using with Some n -> [ n ] | None -> [])
    @ List.concat_map (fun (ep : entry_point node) -> ep.node.entry_using)
        proc.entry_points
  in
  let parts =
    (Cabol_common.Linkage_role.of_records ~skip:[] lk_records).datum
  in
  let g0 =
    {
      prog;
      ws_decls;
      lk_decls;
      conds;
      selects;
      select_utxo_exact;
      script_params = List.map fst prog.script_parameters;
      using_names;
      written = [];
      written_names = [];
      rebind_counts = [];
      minting_payload = parts;
      purpose = prog.identification.node.script_purpose;
    }
  in
  let written, rebind_counts = collect_writes_binders g0 prog in
  (* Entry USING parameters are binder-form binds program-wide. *)
  let rebind_counts =
    List.fold_left
      (fun acc n ->
        let u = up n in
        let cur = Option.value ~default:0 (List.assoc_opt u acc) in
        (u, cur + 1) :: List.remove_assoc u acc)
      rebind_counts using_names
  in
  let written_names =
    List.fold_left
      (fun acc (n, _) -> if List.mem n acc then acc else n :: acc)
      [] written
  in
  { g0 with written; written_names; rebind_counts }

(* ---------- operand classification ---------- *)

let decl_info g (d : decl) : info =
  if d.ws then info (ws_desc_kind g d) d.desc.picture
  else
    (* LINKAGE: classic kind from the leaf PIC, lane-38 kind Unknown
       (decoded at run time). *)
    let k = linkage_desc_kind d.desc in
    { kind = k; pic = d.desc.picture; kind38 = KUnknown }

let pattern_info g name : info =
  match first_bare_decl g name with
  | Some d when d.ws -> info (ws_desc_kind g d) d.desc.picture
  | _ -> unknown_info

let binder_lookup env name =
  List.find_opt (fun (b : binder) -> b.bname = up name) env

let operand_info g env op : info =
  match op with
  | OpLiteral _ -> info KBytes None
  | OpInteger _ | OpDecimal _ -> info KInt None
  | OpBool _ -> info KBool None
  | OpFunctionCall (fname, _) -> info (function_kind fname) None
  | OpArrayAccess _ | OpQualifiedArray _ -> (
      match resolve_decl g op with
      | Some d
        when not (List.exists (fun x -> x.redefines <> None) d.chain)
             && (not (has_data_children d.desc))
             && d.desc.map_of = None && (not d.desc.optional_item)
             && (match d.desc.usage with None | Some Display -> true | _ -> false)
             && List.exists
                  (fun (x : data_description) ->
                    (match x.occurs with Some (n, _) when n > 0 -> true | _ -> false)
                    && writes_of g x.name = [])
                  d.chain ->
          let k =
            match d.desc.picture with
            | Some pic when pic_is_numeric pic -> KInt
            | Some pic when pic_is_alpha pic -> KBytes
            | _ -> KUnknown
          in
          { kind = k; pic = d.desc.picture; kind38 = KUnknown }
      | _ -> { unknown_info with kind38 = KUnknown })
  | (OpIdentifier _ | OpQualified _ | OpQualifiedMulti _) -> (
      match operand_name op with
      | None -> unknown_info
      | Some name -> (
          match binder_lookup env name with
          | Some b ->
              if b.bpattern then pattern_info g name
              else Option.value ~default:unknown_info b.binfo
          | None -> (
              match
                List.find_opt (fun (n, _) -> same_ident n name) g.selects
              with
              | Some (_, k) ->
                  if is_written g name || rebind_count g name > 0 then
                    unknown_info
                  else info k None
              | None ->
                  if List.mem name g.script_params then unknown_info
                  else if
                    List.exists (same_ident name) g.using_names
                  then unknown_info
                  else
                    match resolve_decl g op with
                    | Some d ->
                        let base = decl_info g d in
                        let payload =
                          match g.minting_payload with
                          | Some p -> same_ident p name
                          | None -> false
                        in
                        let indexed_leaf =
                          (not d.ws)
                          && List.exists
                               (fun (x : data_description) ->
                                 x.field_index
                                 = Some Cabol_common.Plutus_v3.TxInfo.tx_id
                                 || x.field_index
                                    = Some
                                        Cabol_common.Plutus_v3.TxInfo.signatories)
                               d.chain
                        in
                        if
                          ((not d.ws)
                           && payload
                           && g.purpose = Named Minting
                           && base.kind = KBytes)
                          || (indexed_leaf && base.kind = KBytes)
                        then { base with pic = None }
                        else base
                    | None -> (
                        match op with
                        | OpIdentifier id when id = "CURRENT-POLICY-ID"
                                               && g.purpose = Named Minting ->
                            info KBytes None
                        | OpIdentifier id
                          when g.purpose = Named Minting
                               && (match g.minting_payload with
                                   | Some p -> same_ident p id
                                   | None -> false) ->
                            info KBytes None
                        | OpIdentifier id
                          when id = "CURRENT-SPENDING-UTXO"
                               && g.purpose = Named Spending
                               && not (is_written g id) ->
                            { kind = KUtxo; pic = None; kind38 = KUtxo }
                        | _ -> unknown_info))))

(* ---------- CABOL_DEBUG_OPERAND_KIND hook (real compile) ---------- *)

type hook_site = HookCompare | HookOther

let hook_kind_name = function
  | KBytes -> "Bytes"
  | KInt -> "Int"
  | KBool -> "Bool"
  | KList -> "List"
  | KUtxo -> "Utxo"
  | KData -> "Data"
  | KG1 -> "G1"
  | KG2 -> "G2"
  | KMlResult -> "MlResult"
  | KUnknown -> "Unknown"

let hook_split_names s =
  let parts = ref [] and buf = Buffer.create 16 in
  let depth = ref 0 and in_str = ref false in
  String.iter
    (fun c ->
      if !in_str then (
        Buffer.add_char buf c;
        if c = '"' then in_str := false)
      else if c = '"' then (
        in_str := true;
        Buffer.add_char buf c)
      else if c = '(' then (
        incr depth;
        Buffer.add_char buf c)
      else if c = ')' then (
        decr depth;
        Buffer.add_char buf c)
      else if c = ',' && !depth = 0 then (
        parts := Buffer.contents buf :: !parts;
        Buffer.clear buf)
      else Buffer.add_char buf c)
    s;
  List.rev (Buffer.contents buf :: !parts)

let hook_names : string list option Lazy.t =
  lazy
    (match Cabol_common.Debug_env.getenv_opt "CABOL_DEBUG_OPERAND_KIND" with
    | None -> None
    | Some s ->
        let names =
          List.filter_map
            (fun piece ->
              let t = String.trim piece in
              if t = "" then None else Some t)
            (hook_split_names s)
        in
        if names = [] then None else Some names)

(* The kind the hook observes: the legacy classifier answer at the
   read site. FUNCTION calls answer Bool only for Bool functions
   (Unknown otherwise, even when the CBL-67 table proves a kind);
   binder/SELECT facts fire only at Compare sites; pattern binders
   answer Unknown. *)
let hook_kind g env ~site op : kind =
  match op with
  | OpLiteral _ -> KBytes
  | OpInteger _ | OpDecimal _ -> KInt
  | OpBool _ -> KBool
  | OpFunctionCall (fname, _) ->
      if function_kind fname = KBool then KBool else KUnknown
  | OpArrayAccess _ | OpQualifiedArray _ -> (operand_info g env op).kind
  | (OpIdentifier _ | OpQualified _ | OpQualifiedMulti _) -> (
      match operand_name op with
      | None -> KUnknown
      | Some name -> (
          match binder_lookup env name with
          | Some b ->
              if site = HookCompare && not b.bpattern then
                (match b.binfo with Some inf -> inf.kind | None -> KUnknown)
              else KUnknown
          | None ->
              if site = HookCompare then
                let inf = operand_info g env op in
                if inf.kind38 = KUtxo then KUtxo else inf.kind
              else if
                List.exists (fun (n, _) -> same_ident n name) g.selects
                || List.mem name g.script_params
                || List.exists (same_ident name) g.using_names
              then KUnknown
              else
                (match resolve_decl g op with
                | Some d -> (decl_info g d).kind
                | None -> (operand_info g env op).kind)))

let hook_matches names op display =
  let is_qual_req n =
    let u = up n in
    let m = String.length u in
    let rec go i =
      if i + 3 < m && String.sub u i 4 = " OF " then true
      else if i < m then go (i + 1)
      else false
    in
    go 0
  in
  let is_elem_req n = String.contains n '(' in
  let head_of n =
    let n = String.trim n in
    let cut =
      match String.index_opt n '(' with
      | Some i -> String.sub n 0 i
      | None -> n
    in
    let u = up cut in
    let m = String.length u in
    let rec go i =
      if i + 3 < m && String.sub u i 4 = " OF " then
        Some (String.trim (String.sub cut 0 i))
      else if i < m then go (i + 1)
      else None
    in
    match go 0 with Some h -> h | None -> String.trim cut
  in
  match op with
  | OpFunctionCall _ -> List.exists (fun n -> same_ident n display) names
  | _ ->
      let spelling, want =
        match op with
        | OpIdentifier id -> (Some id, `Bare)
        | OpQualified (field, _) -> (Some field, `Qual)
        | OpQualifiedMulti (field, _) -> (Some field, `Qual)
        | OpArrayAccess (arr, _) -> (Some arr, `Elem)
        | OpQualifiedArray (field, _, _) -> (Some field, `Elem)
        | _ -> (None, `Bare)
      in
      (match spelling with
      | None -> false
      | Some s ->
          let matches n =
            same_ident (head_of n) s
            && (match want with
                | `Bare -> (not (is_qual_req n)) && not (is_elem_req n)
                | `Qual -> is_qual_req n
                | `Elem -> is_elem_req n)
          in
          List.exists matches names)

let rec hook_emit g env ~site op =
  match Lazy.force hook_names with
  | None -> ()
  | Some names ->
      let display =
        match op with
        | OpFunctionCall _ -> Cabol_common.Ast_pp.show_operand op
        | OpIdentifier id -> id
        | OpQualified (f, r) -> f ^ " OF " ^ r
        | OpQualifiedMulti (f, rs) -> f ^ " OF " ^ String.concat " OF " rs
        | OpArrayAccess (a, _) -> a ^ "(..)"
        | OpQualifiedArray (f, r, _) -> f ^ " OF " ^ r ^ "(..)"
        | _ -> ""
      in
      if hook_matches names op display then
        Printf.eprintf "%s: %s\n%!" display
          (hook_kind_name (hook_kind g env ~site op));
      (* Nested reads (FUNCTION arguments, subscripts) are observed
         at Other sites, as in the legacy lowering. *)
      (match op with
      | OpFunctionCall (_, args) ->
          List.iter (hook_emit g env ~site:HookOther) args
      | OpArrayAccess (_, idxs) ->
          List.iter (hook_emit g env ~site:HookOther) idxs
      | OpQualifiedArray (_, _, idxs) ->
          List.iter (hook_emit g env ~site:HookOther) idxs
      | _ -> ())

let rec hook_emit_expr g env ~site (expr : arithmetic_expr node) =
  match expr.node with
  | AEOperand op -> hook_emit g env ~site op
  | AEBinary (l, _, r) ->
      hook_emit_expr g env ~site l;
      hook_emit_expr g env ~site r
  | AELengthOf _ -> ()

let hook_operand_of_name name =
  let name = String.trim name in
  let u = up name in
  if String.starts_with ~prefix:"FUNCTION " u then
    let rest = String.sub name 9 (String.length name - 9) in
    let fname =
      match String.index_opt rest '(' with
      | Some i -> String.trim (String.sub rest 0 i)
      | None -> String.trim rest
    in
    OpFunctionCall (fname, [])
  else if u = "TRUE" then OpBool true
  else if u = "FALSE" then OpBool false
  else
    match int_of_string_opt name with
    | Some i -> OpInteger i
    | None ->
        let n = String.length name in
        if n >= 2 && name.[0] = '"' && name.[n - 1] = '"' then
          OpLiteral (String.sub name 1 (n - 2))
        else if String.contains name '(' then
          let head =
            match String.index_opt name '(' with
            | Some i -> String.trim (String.sub name 0 i)
            | None -> name
          in
          OpArrayAccess (head, [ OpInteger 0 ])
        else if String.contains name ' ' then
          let parts =
            List.filter
              (fun t -> up t <> "OF")
              (List.map String.trim (String.split_on_char ' ' name))
          in
          (match parts with
          | field :: records when records <> [] ->
              if List.length records = 1 then OpQualified (field, List.hd records)
              else OpQualifiedMulti (field, List.rev records)
          | _ -> OpIdentifier name)
        else OpIdentifier name

let hook_prepass g =
  match Lazy.force hook_names with
  | None -> ()
  | Some names ->
      List.iter
        (fun name ->
          let op = hook_operand_of_name name in
          Printf.eprintf "%s: %s\n%!" name
            (hook_kind_name (hook_kind g [] ~site:HookOther op)))
        names

(** Expression classification: [kind] is the classic/CBL-66 view
    (with the txoutref pre-leg: a bare CURRENT-SPENDING-UTXO or
    SELECT UTXO-REFERENCE name reads Unknown there); [kind38] is
    lane 38's compare view for the Bool/UTXO extension. *)
let classify_expr g env (expr : arithmetic_expr node) : info =
  hook_emit_expr g env ~site:HookCompare expr;
  match expr.node with
  | AEOperand op ->
      let base = operand_info g env op in
      (match op with
      | OpIdentifier id
        when id = "CURRENT-SPENDING-UTXO"
             || List.mem id g.select_utxo_exact ->
          { base with kind = KUnknown; pic = None }
      | _ -> base)
  | AEBinary _ -> info KInt None
  | AELengthOf id -> (
      match bare_decl g id with
      | Some d
        when has_data_children d.desc && d.desc.occurs = None
             && not d.desc.occurs_dynamic ->
          unknown_info
      | _ -> info KInt None)

(* ---------- descriptions (legacy wording, verbatim) ---------- *)

let show_args args =
  String.concat ", " (List.map Cabol_common.Ast_pp.show_operand args)

let describe_cbl67_operand op inf =
  if inf.kind = KData then
    match op with
    | OpIdentifier id -> "Data item " ^ id
    | OpQualified (field, _) | OpQualifiedMulti (field, _) ->
        "Data item " ^ field
    | OpArrayAccess (arr, _) | OpQualifiedArray (arr, _, _) ->
        "Data item " ^ arr
    | OpFunctionCall (fname, args) ->
        Printf.sprintf "Data result of FUNCTION %s(%s)" fname (show_args args)
    | OpLiteral s -> Printf.sprintf "Data literal \"%s\"" s
    | OpInteger n -> Printf.sprintf "Data literal %d" n
    | OpDecimal (v, s) ->
        Printf.sprintf "Data decimal literal %s"
          (Cabol_common.Ast_pp.decimal_literal_text v s)
    | OpBool b ->
        Printf.sprintf "Data Boolean literal %s" (if b then "TRUE" else "FALSE")
  else
    let num_or_alpha = match inf.kind with KBytes -> "alphanumeric" | _ -> "numeric" in
    let named name =
      match inf.pic with
      | Some pic -> Printf.sprintf "%s %s (PIC %s)" num_or_alpha name pic
      | None -> Printf.sprintf "%s (%s)" name num_or_alpha
    in
    match op with
    | OpIdentifier id -> named id
    | OpQualified (field, _) -> named field
    | OpQualifiedMulti (field, _) -> named field
    | OpArrayAccess (arr, _) -> named arr
    | OpQualifiedArray (arr, _, _) -> named arr
    | OpLiteral s -> Printf.sprintf "alphanumeric literal \"%s\"" s
    | OpInteger n -> Printf.sprintf "numeric literal %d" n
    | OpDecimal (v, s) ->
        Printf.sprintf "decimal literal %s"
          (Cabol_common.Ast_pp.decimal_literal_text v s)
    | OpFunctionCall (fname, args) ->
        Printf.sprintf "%s result of FUNCTION %s(%s)" num_or_alpha fname
          (show_args args)
    | OpBool b ->
        Printf.sprintf "Boolean literal %s" (if b then "TRUE" else "FALSE")

let describe_cbl67_side expr inf =
  match expr.node with
  | AEOperand op -> describe_cbl67_operand op inf
  | _ -> (
      match inf.kind with
      | KBytes -> "an alphanumeric expression"
      | _ -> "an integer expression")

let cbl67_hint left lk right rk =
  if lk = KData || rk = KData then
    "hint: compare a PIC 9 or PIC X item, or use FUNCTION EQ-DATA"
  else
    let numeric_looking s = int_of_string_opt s <> None in
    match left.node, right.node with
    | (AEOperand (OpIdentifier _), AEOperand (OpLiteral s))
    | (AEOperand (OpLiteral s), AEOperand (OpIdentifier _))
      when numeric_looking s ->
        Printf.sprintf "hint: compare with %s, or use a PIC X item" s
    | _ -> "hint: compare two numerics or two alphanumerics"

let describe_l38_operand op inf =
  let num_or_alpha = match inf.kind38 with KBytes -> "alphanumeric" | _ -> "numeric" in
  let named name =
    match inf.pic with
    | Some pic -> Printf.sprintf "%s %s (PIC %s)" num_or_alpha name pic
    | None -> name
  in
  match op, inf.kind38 with
  | OpIdentifier id, KUtxo -> Printf.sprintf "a UTXO reference %s" id
  | _, _ -> (
      match op with
      | OpIdentifier id -> named id
      | OpQualified (field, _) -> named field
      | OpQualifiedMulti (field, _) -> named field
      | OpArrayAccess (arr, _) -> named arr
      | OpQualifiedArray (arr, _, _) -> named arr
      | OpLiteral s -> Printf.sprintf "alphanumeric \"%s\"" s
      | OpInteger n -> Printf.sprintf "numeric %d" n
      | OpDecimal (v, s) ->
          Printf.sprintf "numeric %s"
            (Cabol_common.Ast_pp.decimal_literal_text v s)
      | OpFunctionCall (fname, args) when inf.kind38 = KBool ->
          Printf.sprintf "Bool FUNCTION %s(%s)" fname (show_args args)
      | OpFunctionCall (fname, args) ->
          Printf.sprintf "%s result of FUNCTION %s(%s)" num_or_alpha fname
            (show_args args)
      | OpBool b -> Printf.sprintf "Bool %s" (if b then "TRUE" else "FALSE"))

let describe_l38_side expr inf =
  match expr.node with
  | AEOperand op -> describe_l38_operand op inf
  | _ -> describe_cbl67_side expr inf

let cbl67_l38_hint left right lk rk =
  let bool_call_source =
    let side s k =
      match s.node with
      | AEOperand (OpFunctionCall _ as op) when k = KBool ->
          Some (Cabol_common.Ast_pp.show_operand op)
      | _ -> None
    in
    match side left lk with Some s -> Some s | None -> side right rk
  in
  match bool_call_source with
  | Some src -> Printf.sprintf "hint: write IF %s" src
  | None when lk = KUtxo || rk = KUtxo ->
      "hint: compare two UTXO references or two non-UTXO values"
  | None when lk = KBool || rk = KBool ->
      "hint: compare two numbers or two Bools"
  | None -> cbl67_hint left lk right rk

(* ---------- refusals ---------- *)

let raise_rule loc code msg =
  Error.raise (Error.StringRule (loc, code, msg))

let check_cbl66 g env ~position expr =
  let inf = classify_expr g env expr in
  let refuse got hint =
    raise_rule expr.loc "CBL-66"
      (Printf.sprintf
         "%s condition must be a condition (comparison, condition name, \
          Bool function); got %s\nhint: %s"
         position got hint)
  in
  let gt_hint =
    Printf.sprintf "write %s %s > 0" position
      (Cabol_common.Ast_pp.show_arithmetic_expr expr.node)
  in
  let kind_hint =
    Printf.sprintf
      "use a comparison, a condition name, or a Bool FUNCTION as the %s \
       condition"
      position
  in
  match inf.kind with
  | KBool | KUnknown | KUtxo -> ()
  (* A bare table read is CBL-62's refusal, not CBL-66's. *)
  | KList -> ()
  | KBytes -> refuse "an alphanumeric expression" gt_hint
  | KInt -> refuse "an integer expression" gt_hint
  | KData -> refuse "a Data expression" kind_hint
  | KG1 -> refuse "a G1 expression" kind_hint
  | KG2 -> refuse "a G2 expression" kind_hint
  | KMlResult -> refuse "a Miller-loop-result expression" kind_hint

let check_cbl67_classic g env ~op left right =
  let li = classify_expr g env left and ri = classify_expr g env right in
  match (li.kind, ri.kind) with
  | (KBytes, KInt) | (KInt, KBytes)
  | (KData, KInt) | (KInt, KData)
  | (KData, KBytes) | (KBytes, KData) ->
      let loc =
        if li.kind = KData then left.loc
        else if ri.kind = KData then right.loc
        else if li.kind = KBytes then left.loc
        else right.loc
      in
      raise_rule loc "CBL-67"
        (Printf.sprintf "cannot compare %s with %s\n%s"
           (describe_cbl67_side left li)
           (describe_cbl67_side right ri)
           (cbl67_hint left li.kind right ri.kind))
  | (KData, KData) -> (
      match op with
      | Equal | NotEqual -> ()
      | LessThan | NotLessThan | GreaterThan | NotGreaterThan ->
          raise_rule left.loc "CBL-67"
            (Printf.sprintf "cannot compare %s with %s\n%s"
               (describe_cbl67_side left li)
               (describe_cbl67_side right ri)
               "hint: Data supports only equality comparisons; \
                use FUNCTION EQ-DATA"))
  | _ -> ()

let check_cbl67_bool_utxo g env left right =
  let li = classify_expr g env left and ri = classify_expr g env right in
  match (li.kind38, ri.kind38) with
  | (KBool, (KInt | KBytes)) | ((KInt | KBytes), KBool)
  | (KUtxo, (KInt | KBytes | KBool)) | ((KInt | KBytes | KBool), KUtxo) ->
      let loc = if li.kind38 = KInt then right.loc else left.loc in
      raise_rule loc "CBL-67"
        (Printf.sprintf "cannot compare %s with %s\n%s"
           (describe_l38_side left li)
           (describe_l38_side right ri)
           (cbl67_l38_hint left right li.kind38 ri.kind38))
  | _ -> ()

let is_bool_lit (e : arithmetic_expr node) =
  match e.node with AEOperand (OpBool _) -> true | _ -> false

let check_compare g env ~position ~op left right =
  let bool_short_circuit =
    (match op with Equal | NotEqual -> true | _ -> false)
    && ((is_bool_lit left && not (is_bool_lit right))
        || (is_bool_lit right && not (is_bool_lit left)))
  in
  if bool_short_circuit then
    let other = if is_bool_lit left then right else left in
    check_cbl66 g env ~position other
  else (
    check_cbl67_classic g env ~op left right;
    check_cbl67_bool_utxo g env left right)

let check_condition_name_inner g env ~loc cn var =
    let parent_opt, parent_info, spelling =
      if var <> "" then
        let inf =
          (operand_info g env (OpIdentifier var)).kind
          |> fun k -> (k, (operand_info g env (OpIdentifier var)).pic)
        in
        ( bare_decl g var,
          { kind = fst inf; pic = snd inf; kind38 = fst inf },
          var )
      else
        match
          List.find_opt (fun (c : cond_decl) -> c.cn.cn_name = cn) g.conds
        with
        | Some c when c.parent.ws ->
            ( Some c.parent,
              decl_info g c.parent,
              c.parent.desc.name )
        | Some c ->
            ( Some c.parent,
              (operand_info g env (OpIdentifier c.parent.desc.name)),
              c.parent.desc.name )
        | None -> (None, unknown_info, "")
    in
    let cond_decl_opt =
      match parent_opt with
      | None -> None
      | Some p ->
          List.find_opt
            (fun (c : cond_decl) ->
              c.cn.cn_name = cn && c.parent.desc == p.desc)
            g.conds
          |> fun found ->
          (match found with
          | Some _ -> found
          | None ->
              List.find_opt
                (fun (c : cond_decl) ->
                  c.cn.cn_name = cn
                  && same_ident c.parent.desc.name p.desc.name)
                g.conds)
    in
    match cond_decl_opt with
    | None -> ()
    | Some c ->
        let cond_value = c.cn.cn_value in
        let value_kind =
          if int_of_string_opt cond_value <> None then KInt else KBytes
        in
        (* Empty/unproven parent spelling: nothing proven. *)
        (match (parent_info.kind, value_kind) with
        | (KBytes, KInt) | (KInt, KBytes) when spelling <> "" ->
            let num_or_alpha k =
              if k = KBytes then "alphanumeric" else "numeric"
            in
            let parent_side =
              match parent_info.pic with
              | Some pic ->
                  Printf.sprintf "%s %s (PIC %s)"
                    (num_or_alpha parent_info.kind) spelling pic
              | None -> spelling
            in
            let value_side =
              match value_kind with
              | KBytes ->
                  Printf.sprintf "alphanumeric condition value \"%s\" (88 %s)"
                    cond_value cn
              | _ ->
                  Printf.sprintf "numeric condition value %s (88 %s)"
                    cond_value cn
            in
            let hint =
              match (parent_info.kind, value_kind) with
              | (KBytes, KInt) ->
                  Printf.sprintf "hint: use 88 %s VALUE \"%s\", or a PIC 9 parent"
                    cn cond_value
              | _ ->
                  Printf.sprintf
                    "hint: use a numeric 88 %s VALUE, or declare %s PIC X(n)"
                    cn spelling
            in
            raise_rule loc "CBL-67"
              (Printf.sprintf "cannot compare %s with %s\n%s" parent_side
                 value_side hint)
        | _ -> ())

let check_condition_name g env ~loc cn var =
  (* Presence probe unless [var] itself declares an OMITTED 88. *)
  let omitted_probe =
    var <> "" && same_ident cn "OMITTED"
    && not
         (List.exists
            (fun (c : cond_decl) ->
              c.cn.cn_name = "OMITTED" && same_ident c.parent.desc.name var)
            g.conds)
  in
  if not omitted_probe then check_condition_name_inner g env ~loc cn var

(* ---------- statement / condition walk ---------- *)

let resolve_operand_loc g op fallback =
  match
    List.find_opt (fun (stored, _) -> stored == op) g.prog.read_operand_spans
  with
  | Some (_, loc) -> loc
  | None -> (
      match op with
      | OpIdentifier s -> (
          match
            List.find_opt
              (fun (stored, _) ->
                match stored with OpIdentifier t -> t == s | _ -> false)
              g.prog.read_operand_spans
          with
          | Some (_, loc) -> loc
          | None -> fallback)
      | _ -> fallback)

let declared_condition g name =
  name <> "OMITTED"
  && List.exists (fun (c : cond_decl) -> same_ident c.cn.cn_name name) g.conds

let rec cond_mentions_declared g c =
  match c.node with
  | CondIdentifier (name, _) | CondQualified (name, _, _) ->
      if declared_condition g name then Some name else None
  | CondNot c1 -> cond_mentions_declared g c1
  | CondAnd (a, b) | CondOr (a, b) -> (
      match cond_mentions_declared g a with
      | Some _ as found -> found
      | None -> cond_mentions_declared g b)
  | CondCompare _ | CondContains _ | CondContainsOp _ | CondIn _ | CondTrue
  | CondFalse ->
      None

let rec check_cond g env ~position (cond : condition node) =
  match cond.node with
  | CondCompare (left, op, right) ->
      check_compare g env ~position ~op left right
  | CondIdentifier (cn, var) ->
      check_condition_name g env ~loc:cond.loc cn var
  | CondNot c -> check_cond g env ~position c
  | CondAnd (a, b) | CondOr (a, b) ->
      check_cond g env ~position a;
      check_cond g env ~position b
  | CondTrue | CondFalse | CondContains _ | CondContainsOp _ | CondIn _
  | CondQualified _ ->
      ()

let ae loc op = { node = AEOperand op; loc }

let check_evaluate_clause g env expr vc =
  if expr = "FALSE" then ()
  else if expr = "TRUE" then
    match vc.node with
    | Condition cond -> check_cond g env ~position:"EVALUATE WHEN" cond
    | ValueCond _ | RangeCond _ -> ()
  else
    let loc = vc.loc in
    let subject = OpIdentifier expr in
    let compare cmp value_op =
      check_compare g env ~position:"EVALUATE WHEN" ~op:cmp
        (ae loc subject) (ae loc value_op)
    in
    match vc.node with
    | ValueCond op -> compare Equal op
    | RangeCond (low, high) ->
        let bound_loc bound = resolve_operand_loc g bound loc in
        check_compare g env ~position:"EVALUATE WHEN" ~op:NotLessThan
          (ae (bound_loc low) subject) (ae (bound_loc low) low);
        check_compare g env ~position:"EVALUATE WHEN" ~op:NotGreaterThan
          (ae (bound_loc high) subject) (ae (bound_loc high) high)
    | Condition cond -> (
        match cond_mentions_declared g cond with
        | Some _ -> ()
        | None -> (
            match cond.node with
            | CondIdentifier (name, "")
              when not (declared_condition g name) ->
                compare Equal (OpIdentifier name)
            | _ -> check_cond g env ~position:"EVALUATE WHEN" cond))

let live_binder_info g name k =
  if not (is_written g name) && rebind_count g name <= 1 then
    Some (info k None)
  else None

let map_kind = function
  | MapBytestring -> KBytes
  | MapInteger -> KInt
  | MapData -> KData

let map_binder_info g ~binder map_name which =
  let kind_opt =
    match bare_decl g map_name with
    | Some d -> (
        match d.desc.map_of with
        | Some md ->
            Some
              (map_kind
                 (match which with `Key -> md.key_type | `Value -> md.value_type))
        | None -> None)
    | None -> None
  in
  match kind_opt with
  | Some k -> live_binder_info g binder k
  | None -> None

let make_binder name inf = { bname = up name; binfo = inf; bpattern = false }

let rec walk_stmts g env ss = List.iter (walk_stmt g env) ss

and walk_stmt g env (st : statement node) =
  match st.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      check_cond g env ~position:"IF" condition;
      walk_stmts g env then_stmts;
      Option.iter (walk_stmts g env) else_stmts
  | EvaluateStmt { expr; when_clauses; when_other } ->
      List.iter
        (fun (vc, b) ->
          check_evaluate_clause g env expr vc;
          walk_stmts g env b)
        when_clauses;
      Option.iter (walk_stmts g env) when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter
        (fun arm ->
          let env' =
            List.map
              (fun n -> { bname = up n; binfo = None; bpattern = true })
              arm.arm_binds
            @ env
          in
          walk_stmts g env' arm.arm_stmts)
        arms;
      Option.iter (walk_stmts g env) when_other
  | PerformStmt p -> walk_perform g env p
  | SearchStmt s -> walk_search g env s
  | AddStmt { on_size_error; not_on_size_error; _ }
  | SubtractStmt { on_size_error; not_on_size_error; _ } ->
      Option.iter (walk_stmts g env) on_size_error;
      Option.iter (walk_stmts g env) not_on_size_error
  | ComputeStmt { on_size_error; not_on_size_error; _ } ->
      Option.iter (walk_stmts g env) on_size_error;
      Option.iter (walk_stmts g env) not_on_size_error
  | MoveStmt _ | MoveDisclosureStmt _ | MoveCorresponding _ | InspectStmt _
  | InspectReplacingStmt _ | ValidateStmt _ | AssertStmt _ | RejectStmt _
  | RejectTransactionStmt _ | GobackStmt _ | AcceptStmt | DisplayStmt _
  | StringStmt _ | UnstringStmt _ | SetStmt _ | CallStmt _ | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()

and walk_perform g env = function
  | PerformParagraph _ | PerformThru _ -> ()
  | PerformVarying { varying; until; body; _ } ->
      let env' = make_binder varying None :: env in
      check_cond g env' ~position:"PERFORM UNTIL" until;
      walk_stmts g env' body
  | PerformUntil { until; body } ->
      check_cond g env ~position:"PERFORM UNTIL" until;
      walk_stmts g env body
  | PerformTimes { body; _ } -> walk_stmts g env body
  | PerformVaryingMap { key_var; value_var; map_name; body } ->
      let env' =
        make_binder key_var (map_binder_info g ~binder:key_var map_name `Key)
        :: make_binder value_var
             (map_binder_info g ~binder:value_var map_name `Value)
        :: env
      in
      walk_stmts g env' body
  | PerformTestAfter inner -> walk_perform g env inner

and walk_search g env = function
  | SearchBasic { varying; at_end; when_clauses; _ } ->
      let env' =
        match varying with
        | Some v -> make_binder v (live_binder_info g v KInt) :: env
        | None -> env
      in
      List.iter
        (fun (cond, b) ->
          check_cond g env' ~position:"SEARCH WHEN" cond;
          walk_stmts g env' b)
        when_clauses;
      walk_stmts g env' at_end
  | SearchAll { at_end; when_clause; _ } ->
      let cond, b = when_clause in
      check_cond g env ~position:"SEARCH WHEN" cond;
      walk_stmts g env b;
      walk_stmts g env at_end

let validate prog =
  if prog.environment.node.compiler_target = CardanoUplcV3 then
    let g = make_globals prog in
    hook_prepass g;
    let proc = prog.procedure.node in
    List.iter
      (fun (p : paragraph node) ->
        List.iter (List.iter (walk_stmt g [])) p.node.sentences)
      proc.paragraphs;
    List.iter
      (fun (ep : entry_point node) ->
        List.iter (List.iter (walk_stmt g [])) ep.node.entry_sentences)
      proc.entry_points
