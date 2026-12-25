(** Source-only CBL-74/CBL-75 checks, extracted from the legacy
    legacy lowering checks ([check_cbl74_function_args],
    [check_cbl75_arith_sides] / [check_cbl75_arith_operand]) and from
    the shared operand-kind classifier they read
    ([lane38_operand_info] over [operand_check_info] /
    [operand_runtime_kind], lane 37/38): WORKING-STORAGE storage
    proofs by the flow-insensitive write fixpoint (W1 copy-keep),
    LINKAGE/table-element/USAGE-DATA leniency, the USAGE DATA/BINARY
    write join, and FUNCTION result kinds from the Type_checker
    builtin table. Binder/SELECT names stay [KUnknown] at these
    non-Compare sites, exactly as lane 34 answered there. No CPS is
    emitted and no lowering module is referenced; the first refusal
    in source (lowering) order raises immediately. *)

open Cabol_common.Ast
module Error = Transform_error

let up s = String.uppercase_ascii s
let same_ident a b = up a = up b

(* ---- picture helpers (mirroring the retired perf helpers) ---- *)

let pic_expand_repeats s =
  let n = String.length s in
  let buf = Buffer.create n in
  let rec go i =
    if i >= n then ()
    else if s.[i] = '(' && i > 0 then
      match String.index_from_opt s (i + 1) ')' with
      | None ->
          Buffer.add_char buf s.[i];
          go (i + 1)
      | Some close ->
          (* R2 PIC overflow guard: clamp expansion repeats (Z-decoded)
             so a huge [(n)] cannot loop/OOM into an unbounded buffer. *)
          let reps =
            match (try Some (Z.of_string (String.sub s (i + 1) (close - i - 1))) with _ -> None) with
            | Some z when z > Z.zero ->
                if z > Z.of_int 10000 then 10000 else Z.to_int z
            | _ -> 1
          in
          for _ = 2 to reps do
            Buffer.add_char buf s.[i - 1]
          done;
          go (close + 1)
    else (
      Buffer.add_char buf s.[i];
      go (i + 1))
  in
  go 0;
  Buffer.contents buf

let pic_float_digits intpart =
  let n = String.length intpart in
  let is_float = function '$' | '-' | '+' -> true | _ -> false in
  let is_float_insertion = function ',' | 'B' | '0' | '/' -> true | _ -> false in
  let rec go i acc =
    if i >= n then acc
    else if not (is_float intpart.[i]) then go (i + 1) acc
    else
      let c = intpart.[i] in
      let floats = ref 1 in
      let rec run j =
        if j < n && (intpart.[j] = c || is_float_insertion intpart.[j]) then begin
          if intpart.[j] = c then incr floats;
          run (j + 1)
        end
        else j
      in
      let j = run (i + 1) in
      go j (acc + max 0 (!floats - 1))
  in
  go 0 0

let pic_has_digit_positions pic =
  let upper = up pic in
  let n = String.length upper in
  let rec has_digit i =
    if i >= n then false
    else
      (upper.[i] = '9' || upper.[i] = 'Z' || upper.[i] = '*')
      || has_digit (i + 1)
  in
  if has_digit 0 then true else pic_float_digits (pic_expand_repeats upper) > 0

let pic_is_numeric_storage pic =
  let has c = String.contains pic c in
  (not (has 'X' || has 'x' || has 'A' || has 'a'))
  && pic_has_digit_positions pic

let pic_is_alpha pic =
  String.contains pic 'X' || String.contains pic 'x'
  || String.contains pic 'A' || String.contains pic 'a'

(* ---- kinds, declarations, environment ---- *)

type proof = PInt | PBytes | PBool | PList

type kind =
  | KInt
  | KBytes
  | KBool
  | KData
  | KList
  | KG1
  | KG2
  | KMlResult
  | KUnknown

type decl = {
  d_desc : data_description;
  d_chain : data_description list; (* outermost first, item last *)
}

type resolved =
  | RLinkage
  | RUnknown
  | RWs of decl
  | RAlias of decl * string option (* base decl, alias pic override *)

type write =
  | W_copy of operand
  | W_copy2 of operand * operand
  | W_always of proof
  | W_never

type env = {
  prog : program;
  ws_decls : decl list;
  linkage_records : (string * loc * data_entry node list) list;
  linkage_params : string list;
  script_params : string list;
  select_names : string list;
  redefines : (string * (string * Redefines_types.redefines_info)) list;
  binder_names : string list ref; (* exact spellings; filled by pre-walk *)
  writes : (string * write) list ref; (* storage key -> write *)
  proofs : (string * proof list) list ref;
  written_keys : string list ref;
  data_join : (string * kind) list ref;
}

let has_data_children (desc : data_description) =
  List.exists
    (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d -> d.level <> Level88
      | ConditionName _ -> false)
    desc.subordinates

(* Mirror of the legacy [ws_desc_binds_integer]
   (the retired [scalar_default]): VALUE by kind; no VALUE: BINARY/DATA usage
   binds bytes, numeric-storage picture binds integer zero. *)
let ws_desc_binds_integer (desc : data_description) =
  match desc.value with
  | Some (OpLiteral _) -> false
  | Some (OpIdentifier id) -> (
      match up id with
      | "LOW-VALUE" | "LOW-VALUES" -> false
      | _ -> true)
  | Some _ -> true
  | None -> (
      match desc.usage with
      | Some (Binary | Data) -> false
      | _ -> (
          match desc.picture with
          | Some pic when pic_is_numeric_storage pic -> true
          | _ -> false))

let scalar_shape (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with None | Some Display -> true | _ -> false)

let int_candidate (d : data_description) =
  scalar_shape d && ws_desc_binds_integer d
  && (match d.picture with
      | Some pic -> pic_is_numeric_storage pic
      | None -> true)

let bytes_candidate (d : data_description) =
  scalar_shape d && not (ws_desc_binds_integer d)
  && (match d.picture with
      | Some pic -> pic_is_alpha pic
      | None -> true)

let list_candidate (d : data_description) =
  match d.occurs with Some (n, _) when n > 0 -> true | _ -> false

let collect_ws_decls entries =
  let rec walk chain acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let chain' = chain @ [ desc ] in
            walk chain' ({ d_desc = desc; d_chain = chain' } :: acc)
              desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (walk [] [] entries)

let plain_key_of_chain (chain : data_description list) =
  String.concat "/" (List.map (fun (d : data_description) -> up d.name) chain)

let find_decl_ci env name =
  match List.rev (List.filter (fun d -> same_ident d.d_desc.name name) env.ws_decls) with
  | decl :: _ -> Some decl
  | [] -> None

let find_decl_exact env name =
  match List.rev (List.filter (fun d -> String.equal d.d_desc.name name) env.ws_decls) with
  | decl :: _ -> Some decl
  | [] -> None

let alias_info env name =
  match
    List.find_opt (fun (n, _) -> same_ident n name) env.redefines
  with
  | Some (_, (base, _info)) -> Some base
  | None -> None

let rec ultimate_base env name depth =
  if depth <= 0 then name
  else
    match alias_info env name with
    | Some base -> ultimate_base env base (depth - 1)
    | None -> name

(* Storage key of a chain: a REDEFINES alias keys to its ultimate
   base declaration's key when that resolves, else its own key. *)
let key_of_chain (env : env) (chain : data_description list) =
  match List.rev chain with
  | [] -> ""
  | last :: _ -> (
      if (last : data_description).redefines = None then
        plain_key_of_chain chain
      else
        let base = ultimate_base env last.name 32 in
        match (find_decl_exact env base, find_decl_ci env base) with
        | Some decl, _ | None, Some decl -> decl.d_chain |> plain_key_of_chain
        | None, None -> plain_key_of_chain chain)

let key_of_decl env decl = key_of_chain env decl.d_chain

(* The nearest OCCURS (or OCCURS DYNAMIC) ancestor-or-self key of a
   chain: the owning table's storage. *)
let table_key_of_chain (env : env) (chain : data_description list) =
  let rec go = function
    | [] -> None
    | d :: rest ->
        let here =
          if d.occurs <> None || d.occurs_dynamic then Some d else None
        in
        (match go rest with Some _ as found -> found | None -> here)
  in
  match go chain with
  | None -> None
  | Some table ->
      let rec prefix (acc : data_description list)
          (l : data_description list) : data_description list option =
        match l with
        | [] -> None
        | d :: rest ->
            let acc' = acc @ [ d ] in
            if d == table then Some acc' else prefix acc' rest
      in
      (match prefix [] chain with
       | Some chain' -> Some (key_of_chain env chain')
       | None -> None)

let storage_key_of_decl env decl =
  match table_key_of_chain env decl.d_chain with
  | Some key -> key
  | None -> key_of_decl env decl

let select_name = function
  | SelectScript (n, _) | SelectKeyHash (n, _) | SelectData (n, _)
  | SelectUtxo (n, _) | SelectReferenceInput (n, _, _) | SelectBytes (n, _, _)
  | SelectAddress (n, _, _) ->
      n

let is_binder (env : env) id = List.exists (String.equal id) !(env.binder_names)

let ws_bare_decl env id =
  match find_decl_exact env id with
  | Some _ as found -> found
  | None -> find_decl_ci env id

(* Bare resolution, legacy precedence (binders/script-params/aliases
   and LINKAGE shadow WS; an exact-spelled SELECT name shadows WS).
   [~bare] false for a qualified fallback read, which never observes
   a binder. All non-WS answers are lenient kinds at our sites. *)
let resolve_bare env ~bare id =
  if bare && is_binder env id then RUnknown
  else if List.exists (same_ident id) env.script_params then RUnknown
  else if alias_info env id <> None then (
    let base = ultimate_base env id 32 in
    match ws_bare_decl env base with
    | Some decl -> (
        let alias_pic =
          match find_decl_exact env id with
          | Some adecl -> adecl.d_desc.picture
          | None -> (
              match find_decl_ci env id with
              | Some adecl -> adecl.d_desc.picture
              | None -> None)
        in
        RAlias (decl, alias_pic))
    | None -> RUnknown)
  else if
    Field_resolver.find_field_hierarchical env.linkage_records
      env.linkage_params id
    <> None
  then RLinkage
  else if
    List.exists (fun n -> String.equal n id) env.select_names
  then RUnknown
  else
    match ws_bare_decl env id with
    | Some decl -> RWs decl
    | None -> RUnknown

let ws_qualified_decl env field records =
  let matching =
    List.filter
      (fun (decl : decl) ->
        same_ident decl.d_desc.name field
        && Field_resolver.qualifiers_match
             ~ancestors:
               (List.map (fun (d : data_description) -> d.name)
                  (List.tl decl.d_chain))
             records)
      env.ws_decls
  in
  match List.rev matching with decl :: _ -> Some decl | [] -> None

let resolve_named env op =
  match op with
  | OpIdentifier id -> resolve_bare env ~bare:true id
  | OpQualified (field, record) -> (
      if
        Field_resolver.resolve_qualified_field env.linkage_records
          env.linkage_params field [ record ]
        <> None
      then RLinkage
      else
        match ws_qualified_decl env field [ record ] with
        | Some decl -> RWs decl
        | None -> resolve_bare env ~bare:false field)
  | OpQualifiedMulti (field, records) -> (
      if
        Field_resolver.resolve_qualified_field env.linkage_records
          env.linkage_params field records
        <> None
      then RLinkage
      else
        match ws_qualified_decl env field records with
        | Some decl -> RWs decl
        | None -> resolve_bare env ~bare:false field)
  | _ -> RUnknown

(* Lane 37 Bool FUNCTION allow-list (canonical spellings). *)
let bool_function fname =
  match Cabol_validation.Type_checker.canonical_function_key fname with
  | "VERIFY-ED25519-SIGNATURE" | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE" | "EQUALS-BYTES" | "LT-BYTES"
  | "LESS-THAN-EQUALS-BYTESTRING" | "EQ-INTEGER" | "LESS-THAN-INTEGER"
  | "LE-INTEGER" | "EQ-DATA" ->
      true
  | _ -> false

let function_call_kind fname =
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

(* Directly-proven kind of a literal/FUNCTION source (W1 copy-keep
   and DATA-join sources), or [None]. *)
let direct_kind op =
  match op with
  | OpInteger _ | OpDecimal _ -> Some KInt
  | OpLiteral _ -> Some KBytes
  | OpBool _ -> Some KBool
  | OpFunctionCall (fname, _) -> (
      match function_call_kind fname with
      | KInt -> Some KInt
      | KBytes -> Some KBytes
      | KBool -> Some KBool
      | _ -> None)
  | _ -> None

let proofs_of_key proofs key =
  match List.assoc_opt key proofs with Some ps -> ps | None -> []

(* Provenance of one operand under the current fixpoint state
   (legacy [lane37_operand_proofs], minus binder-scope proofs: a
   bare read spelling a binder name proves nothing here). *)
let operand_proofs env proofs op =
  match op with
  | OpInteger _ | OpDecimal _ -> [ PInt ]
  | OpLiteral _ -> [ PBytes ]
  | OpBool _ -> [ PBool ]
  | OpFunctionCall (fname, _) -> if bool_function fname then [ PBool ] else []
  | OpIdentifier id when is_binder env id -> []
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      match resolve_named env op with
      | RWs decl -> proofs_of_key proofs (storage_key_of_decl env decl)
      | RAlias (decl, _) ->
          proofs_of_key proofs (storage_key_of_decl env decl)
      | RLinkage | RUnknown -> [])
  | OpArrayAccess _ | OpQualifiedArray _ -> []

let copy_keeps_proof op p =
  match (direct_kind op, p) with
  | Some KInt, PInt | Some KBytes, PBytes | Some KBool, PBool -> true
  | _ -> false

type info = { kind : kind; pic : string option }

let unknown_info = { kind = KUnknown; pic = None }

(* WS USAGE DATA/BINARY scalar classification (lane 34 join):
   unwritten DATA binds Int/Bytes by its initial VALUE rule;
   unwritten BINARY binds Int only when integer-valued; written
   items follow the write join. *)
let data_binary_info env decl =
  let d = decl.d_desc in
  let key = key_of_decl env decl in
  let written = List.mem key !(env.written_keys) in
  let joined =
    match List.assoc_opt key !(env.data_join) with
    | Some k -> Some k
    | None -> None
  in
  match d.usage with
  | Some Data ->
      let kind =
        if written then Option.value ~default:KUnknown joined
        else if ws_desc_binds_integer d then KInt
        else KBytes
      in
      { kind; pic = d.picture }
  | Some Binary ->
      let kind =
        if written then
          (match joined with Some KInt -> KInt | _ -> KUnknown)
        else if ws_desc_binds_integer d then KInt
        else KUnknown
      in
      { kind; pic = d.picture }
  | _ -> unknown_info

let scalar_data_decl d =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with Some Data | Some Binary -> true | _ -> false)

let ws_decl_info env decl =
  let d = decl.d_desc in
  match table_key_of_chain env decl.d_chain with
  | Some table_key ->
      let kind =
        if List.mem PList (proofs_of_key !(env.proofs) table_key) then KList
        else KUnknown
      in
      { kind; pic = d.picture }
  | None ->
      if scalar_data_decl d then data_binary_info env decl
      else if not (scalar_shape d) then { kind = KUnknown; pic = d.picture }
      else
        let proofs = proofs_of_key !(env.proofs) (key_of_decl env decl) in
        let kind =
          if
            List.mem PInt proofs
            && (match d.picture with
                | Some pic -> pic_is_numeric_storage pic
                | None -> false)
          then KInt
          else if
            List.mem PBytes proofs
            && (match d.picture with
                | Some pic -> pic_is_alpha pic
                | None -> true)
          then KBytes
          else if List.mem PBool proofs then KBool
          else KUnknown
        in
        { kind; pic = d.picture }

(* Lane-38 view of an operand: array elements and LINKAGE-carrying
   resolutions are Unknown; everything else follows the resolved
   declaration / literal / FUNCTION result kind. *)
let operand_info env op =
  match op with
  | OpArrayAccess _ | OpQualifiedArray _ -> unknown_info
  | OpLiteral _ -> { kind = KBytes; pic = None }
  | OpInteger _ | OpDecimal _ -> { kind = KInt; pic = None }
  | OpBool _ -> { kind = KBool; pic = None }
  | OpFunctionCall (fname, _) -> { kind = function_call_kind fname; pic = None }
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      match resolve_named env op with
      | RLinkage | RUnknown -> unknown_info
      | RWs decl -> ws_decl_info env decl
      | RAlias (decl, alias_pic) ->
          let info = ws_decl_info env decl in
          {
            info with
            pic = (match alias_pic with Some _ -> alias_pic | None -> info.pic);
          })

(* ---- write collection (legacy [lane37_writes_of_stmt], simplified) ---- *)

let multiply_bound env name =
  List.length
    (List.filter (fun d -> same_ident d.d_desc.name name) env.ws_decls)
  > 1

let exempt_table_keys env name =
  if not (multiply_bound env name) then []
  else
    List.sort_uniq String.compare
      (List.filter_map
         (fun decl ->
           if same_ident decl.d_desc.name name then
             table_key_of_chain env decl.d_chain
           else None)
         env.ws_decls)

let bare_write_keys env name =
  List.sort_uniq String.compare
    (List.concat_map
       (fun decl ->
         if same_ident decl.d_desc.name name then
           key_of_decl env decl :: exempt_table_keys env name
         else [])
       env.ws_decls)

let dest_keys env dest =
  match dest with
  | OpIdentifier id -> bare_write_keys env id
  | OpQualified (field, record) -> (
      match ws_qualified_decl env field [ record ] with
      | Some decl ->
          List.sort_uniq String.compare
            (key_of_decl env decl :: exempt_table_keys env field)
      | None -> bare_write_keys env field)
  | OpQualifiedMulti (field, records) -> (
      match ws_qualified_decl env field records with
      | Some decl ->
          List.sort_uniq String.compare
            (key_of_decl env decl :: exempt_table_keys env field)
      | None -> bare_write_keys env field)
  | _ -> []

let add_write env keys write =
  List.iter
    (fun key ->
      if key <> "" then env.writes := (key, write) :: !(env.writes))
    keys

let add_binder (env : env) name =
  if name <> "_" then env.binder_names := name :: !(env.binder_names)

let rec collect_writes env stmts = List.iter (collect_write env) stmts

and collect_opt env = Option.iter (collect_writes env)

and collect_perform env = function
  | PerformVarying { varying; from; by; body; _ } ->
      add_binder env varying;
      add_write env (bare_write_keys env varying) (W_copy2 (from.node, by.node));
      collect_writes env body
  | PerformUntil { body; _ } | PerformTimes { body; _ } ->
      collect_writes env body
  | PerformVaryingMap { key_var; value_var; body; _ } ->
      add_binder env key_var;
      add_binder env value_var;
      collect_writes env body
  | PerformTestAfter inner -> collect_perform env inner
  | PerformParagraph _ | PerformThru _ -> ()

and collect_write env st =
  match st.node with
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      add_write env (dest_keys env dest) (W_copy src.node)
  | MoveCorresponding _ ->
      (* Correspondence leaf writes are not modelled (proof-dropping
         only; see the gap note in the module summary). *)
      ()
  | AddStmt { dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
      add_write env (dest_keys env dest) (W_always PInt);
      collect_opt env on_size_error;
      collect_opt env not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error; _ } ->
      let write =
        match expr.node with
        | AEOperand op -> W_copy op
        | AEBinary _ | AELengthOf _ -> W_always PInt
      in
      List.iter
        (fun id -> add_write env (bare_write_keys env id) write)
        (dest :: extra_dests);
      collect_opt env on_size_error;
      collect_opt env not_on_size_error
  | SetStmt (SetIndex (id, value)) ->
      add_write env (bare_write_keys env id) (W_copy value)
  | SetStmt (SetCondition _) -> () (* 88-parent write: proof-dropping only *)
  | StringStmt s ->
      add_write env (bare_write_keys env s.target) (W_always PBytes);
      Option.iter
        (fun p -> add_write env (bare_write_keys env p) (W_always PInt))
        s.string_pointer
  | UnstringStmt u ->
      List.iter
        (fun t -> add_write env (bare_write_keys env t) W_never)
        u.targets;
      Option.iter
        (fun p -> add_write env (bare_write_keys env p) (W_always PInt))
        u.unstring_pointer;
      Option.iter
        (fun t -> add_write env (bare_write_keys env t) (W_always PInt))
        u.tallying
  | InspectStmt { target; tallying; _ } ->
      add_write env (bare_write_keys env target) W_never;
      add_write env (bare_write_keys env tallying) (W_always PInt)
  | InspectReplacingStmt { target; _ } ->
      add_write env (bare_write_keys env target) W_never
  | CallStmt c -> (
      match c.returning with
      | Some r -> add_write env (bare_write_keys env r) W_never
      | None -> ())
  | SearchStmt (SearchBasic { varying; at_end; when_clauses; _ }) ->
      Option.iter
        (fun v ->
          add_binder env v;
          add_write env (bare_write_keys env v) (W_always PInt))
        varying;
      collect_writes env at_end;
      List.iter (fun (_, body) -> collect_writes env body) when_clauses
  | SearchStmt (SearchAll { at_end; when_clause = (_, body); _ }) ->
      collect_writes env at_end;
      collect_writes env body
  | PerformStmt p -> collect_perform env p
  | IfStmt { then_stmts; else_stmts; _ } ->
      collect_writes env then_stmts;
      collect_opt env else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter (fun (_, body) -> collect_writes env body) when_clauses;
      collect_opt env when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter
        (fun arm ->
          List.iter
            (fun bind ->
              add_binder env bind;
              if bind <> "_" then
                add_write env (bare_write_keys env bind) W_never)
            arm.arm_binds;
          collect_writes env arm.arm_stmts)
        arms;
      collect_opt env when_other
  | ValidateStmt _ | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
  | GobackStmt _ | DisplayStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()

let write_proves env proofs write p =
  match write with
  | W_copy op ->
      List.mem p (operand_proofs env proofs op) || copy_keeps_proof op p
  | W_copy2 (a, b) ->
      List.mem p (operand_proofs env proofs a)
      && List.mem p (operand_proofs env proofs b)
  | W_always q -> q = p
  | W_never -> false

let initial_proofs env =
  let by_key =
    List.fold_left
      (fun acc decl ->
        let key = key_of_decl env decl in
        match List.assoc_opt key acc with
        | None -> (key, [ decl ]) :: acc
        | Some decls -> (key, decl :: decls) :: List.remove_assoc key acc)
      [] env.ws_decls
  in
  List.filter_map
    (fun (key, decls) ->
      let scalar_ds =
        List.filter (fun d -> not (has_data_children d.d_desc)) decls
      in
      let descs = List.map (fun d -> d.d_desc) decls in
      let scalar = List.map (fun d -> d.d_desc) scalar_ds in
      let list_ok = List.for_all list_candidate descs in
      match scalar with
      | [] -> if list_ok then Some (key, [ PList ]) else None
      | _ ->
          let int_ok = List.for_all int_candidate scalar in
          let bytes_ok = List.for_all bytes_candidate scalar in
          (match (int_ok, bytes_ok, list_ok) with
           | false, false, false -> None
           | _ ->
               Some
                 ( key,
                   (if int_ok then [ PInt ] else [])
                   @ (if bytes_ok then [ PBytes ] else [])
                   @ (if list_ok then [ PList ] else []) )))
    by_key

let run_fixpoint env =
  let writes = !(env.writes) in
  let rec fix proofs =
    let next =
      List.map
        (fun (key, ps) ->
          let relevant =
            List.filter_map
              (fun (k, w) -> if k = key then Some w else None)
              writes
          in
          ( key,
            List.filter
              (fun p ->
                List.for_all (fun w -> write_proves env proofs w p) relevant)
              ps ))
        proofs
    in
    if next = proofs then next else fix next
  in
  fix (initial_proofs env)

let data_source_kinds env proofs op =
  let ps = operand_proofs env proofs op in
  (if List.mem PInt ps || copy_keeps_proof op PInt then [ KInt ] else [])
  @ (if List.mem PBytes ps || copy_keeps_proof op PBytes then [ KBytes ]
     else [])

let compute_data_join env =
  let proofs = !(env.proofs) in
  let written = !(env.written_keys) in
  List.filter_map
    (fun key ->
      let decls =
        List.filter (fun d -> key_of_decl env d = key) env.ws_decls
      in
      let scalar_ds =
        List.filter
          (fun d -> not (has_data_children d.d_desc))
          decls
      in
      let scalar = List.map (fun d -> d.d_desc) scalar_ds in
      if scalar = [] || not (List.for_all scalar_data_decl scalar) then None
      else
        let relevant =
          List.filter_map
            (fun (k, w) -> if k = key then Some w else None)
            !(env.writes)
        in
        (match relevant with
         | [] -> None
         | _ ->
             let per_write =
               List.map
                 (function
                   | W_copy op -> data_source_kinds env proofs op
                   | W_copy2 (a, b) ->
                       let ka = data_source_kinds env proofs a in
                       let kb = data_source_kinds env proofs b in
                       List.filter (fun k -> List.mem k kb) ka
                   | W_always PInt -> [ KInt ]
                   | W_always PBytes -> [ KBytes ]
                   | W_always _ | W_never -> [])
                 relevant
             in
             if List.exists (fun ks -> ks = []) per_write then
               Some (key, KUnknown)
             else
               let init =
                 if List.for_all ws_desc_binds_integer scalar then [ KInt ]
                 else [ KBytes ]
               in
               let joined =
                 List.sort_uniq compare (init @ List.concat per_write)
               in
               let kind =
                 match joined with
                 | [ k ] -> k
                 | _ -> KUnknown
               in
               Some (key, kind)))
    written

(* ---- spans ---- *)

let find_span spans pred =
  match List.find_opt (fun (op, _) -> pred op) spans with
  | Some (_, loc) -> Some loc
  | None -> None

let arg_loc env ~call_op ~stmt_loc arg =
  let by_physical spans = find_span spans (fun op -> op == arg) in
  let by_structural spans = find_span spans (fun op -> op = arg) in
  let by_ident_name =
    match arg with
    | OpIdentifier id ->
        find_span env.prog.read_operand_spans (function
          | OpIdentifier t -> t == id
          | _ -> false)
    | _ -> None
  in
  let inner_call_loc =
    match arg with
    | OpFunctionCall _ ->
        (match by_physical env.prog.function_call_spans with
         | Some _ as found -> found
         | None -> by_structural env.prog.function_call_spans)
    | _ -> None
  in
  let call_loc =
    match by_physical env.prog.function_call_spans with
    | Some _ as found -> found
    | None ->
        (match find_span env.prog.function_call_spans (fun op -> op == call_op) with
         | Some _ as found -> found
         | None -> find_span env.prog.function_call_spans (fun op -> op = call_op))
  in
  match by_physical env.prog.read_operand_spans with
  | Some loc -> loc
  | None -> (
      match by_ident_name with
      | Some loc -> loc
      | None -> (
          match by_structural env.prog.read_operand_spans with
          | Some loc -> loc
          | None -> (
              match inner_call_loc with
              | Some loc -> loc
              | None -> (
                  match call_loc with
                  | Some loc -> loc
                  | None -> stmt_loc))))

(* ---- CBL-74 ---- *)

let describe_cbl74_arg op info =
  let named name =
    match info.pic with
    | Some pic ->
        let cls =
          match info.kind with
          | KBytes -> "alphanumeric"
          | KData -> "Data"
          | _ -> "numeric"
        in
        Printf.sprintf "%s is %s (PIC %s)" name cls pic
    | None -> Cabol_common.Ast_pp.show_operand op
  in
  match op with
  | OpIdentifier id -> named id
  | OpQualified (field, _) -> named field
  | OpQualifiedMulti (field, _) -> named field
  | _ -> Cabol_common.Ast_pp.show_operand op

let check_cbl74 env ~stmt_loc call_op fname args =
  match
    List.assoc_opt
      (Cabol_validation.Type_checker.normalise_function_name fname)
      Cabol_validation.Type_checker.builtin_function_table
  with
  | None -> ()
  | Some spec ->
      let expected_at i =
        match spec.Cabol_validation.Type_checker.arity with
        | Cabol_validation.Type_checker.Fixed _ ->
            List.nth_opt spec.Cabol_validation.Type_checker.kinds i
        | Cabol_validation.Type_checker.Variadic_data -> None
        | Cabol_validation.Type_checker.Flag_signer_pairs ->
            List.nth_opt spec.Cabol_validation.Type_checker.kinds (i mod 2)
      in
      List.iteri
        (fun i arg ->
          match expected_at i with
          | Some
              ((Cabol_validation.Type_checker.KBytes
               | Cabol_validation.Type_checker.KInt
               | Cabol_validation.Type_checker.KBool) as expected) ->
              let info = operand_info env arg in
              let expected_kind =
                match expected with
                | Cabol_validation.Type_checker.KBytes -> KBytes
                | Cabol_validation.Type_checker.KInt -> KInt
                | _ -> KBool
              in
              if info.kind = KUnknown || info.kind = expected_kind then ()
              else
                let loc = arg_loc env ~call_op ~stmt_loc arg in
                Error.raise
                  (Error.StringRule
                     ( loc,
                       "CBL-74",
                       Printf.sprintf "%s expects %s; %s" fname
                         (Cabol_validation.Type_checker.kind_name expected)
                         (describe_cbl74_arg arg info) ))
          | _ -> ())
        args

(* ---- CBL-75 ---- *)

let check_cbl75 env ~statement ~loc op =
  let info = operand_info env op in
  match info.kind with
  | KBytes | KBool ->
      let kind_word = if info.kind = KBytes then "bytestring" else "Bool" in
      let desc =
        match op with
        | OpFunctionCall (fname, _) ->
            Printf.sprintf "FUNCTION %s result" fname
        | OpBool b -> if b then "TRUE" else "FALSE"
        | OpIdentifier id | OpQualified (id, _) | OpQualifiedMulti (id, _) -> (
            match info.pic with
            | Some pic -> Printf.sprintf "%s (PIC %s)" id pic
            | None -> Cabol_common.Ast_pp.show_operand op)
        | _ -> Cabol_common.Ast_pp.show_operand op
      in
      Error.raise
        (Error.StringRule
           ( loc,
             "CBL-75",
             Printf.sprintf "arithmetic operand is a %s (%s); %s needs numbers"
               kind_word desc statement ))
  | _ -> ()

(* ---- source walk (lowering order: nested calls, then the call's
   own CBL-74; binary sides, then their CBL-75) ---- *)

let rec walk_operand env stmt_loc op =
  match op with
  | OpFunctionCall (fname, args) ->
      List.iter (walk_operand env stmt_loc) args;
      check_cbl74 env ~stmt_loc op fname args
  | OpArrayAccess (_, idxs) -> List.iter (walk_operand env stmt_loc) idxs
  | OpQualifiedArray (_, _, idxs) -> List.iter (walk_operand env stmt_loc) idxs
  | _ -> ()

let walk_arith_labeled env ~statement expr =
  let rec go expr =
    match expr.node with
    | AEOperand op -> walk_operand env expr.loc op
    | AELengthOf _ -> ()
    | AEBinary (left, _, right) ->
        go left;
        go right;
        (match left.node with
         | AEOperand op ->
             check_cbl75 env ~statement ~loc:left.loc op
         | _ -> ());
        (match right.node with
         | AEOperand op ->
             check_cbl75 env ~statement ~loc:right.loc op
         | _ -> ())
  in
  go expr

let rec walk_cond env cond =
  match cond.node with
  | CondCompare (left, _, right) ->
      walk_arith_labeled env ~statement:"arithmetic" left;
      walk_arith_labeled env ~statement:"arithmetic" right
  | CondNot c -> walk_cond env c
  | CondAnd (a, b) | CondOr (a, b) ->
      walk_cond env a;
      walk_cond env b
  | CondContainsOp (_, op) -> walk_operand env cond.loc op
  | CondIn (op, _) -> walk_operand env cond.loc op
  | CondIdentifier _ | CondQualified _ | CondContains _ | CondTrue | CondFalse
    ->
      ()

let walk_voc env voc =
  match voc.node with
  | ValueCond op -> walk_operand env voc.loc op
  | Condition c -> walk_cond env c
  | RangeCond (a, b) ->
      walk_operand env voc.loc a;
      walk_operand env voc.loc b

let rec walk_stmts env = List.iter (walk_stmt env)

and walk_opt env = Option.iter (walk_stmts env)

and walk_perform env stmt_loc = function
  | PerformVarying { from; by; until; body; _ } ->
      walk_operand env stmt_loc from.node;
      walk_operand env stmt_loc by.node;
      walk_cond env until;
      walk_stmts env body
  | PerformUntil { until; body } ->
      walk_cond env until;
      walk_stmts env body
  | PerformTimes { count; body } ->
      walk_operand env stmt_loc count.node;
      walk_stmts env body
  | PerformVaryingMap { body; _ } -> walk_stmts env body
  | PerformTestAfter inner -> walk_perform env stmt_loc inner
  | PerformParagraph _ | PerformThru _ -> ()

and walk_validate env loc = function
  | ValidateSignatureThreshold t ->
      walk_operand env loc t.threshold_at_least
  | ValidateSignature _ | ValidateTimeAfter _ | ValidateTimeBefore _
  | ValidateRangeEndAfter _ ->
      ()

and walk_assert env loc = function
  | AssertWithReason (a, _) -> walk_assert env loc a
  | AssertOutputDatumConstr (_, _, ops) ->
      List.iter (walk_operand env loc) ops
  | AssertOutputDatumFrom (_, _, replacements) ->
      List.iter (fun r -> walk_operand env loc r.replace_value) replacements
  | AssertContinuingOutput (_, _, clauses) ->
      List.iter
        (function
          | ContinuingCount o -> walk_operand env loc o
          | ContinuingDatumConstr (_, ops) ->
              List.iter (walk_operand env loc) ops
          | ContinuingDatumFrom (_, replacements) ->
              List.iter (fun r -> walk_operand env loc r.replace_value) replacements
          | ContinuingValue (a, b, c) ->
              walk_operand env loc a;
              walk_operand env loc b;
              walk_operand env loc c)
        clauses
  | AssertOutputHasValue _ | AssertOutputAtScriptHash _
  | AssertOutputHasDatum _ | AssertOutputMatches _ | AssertMintedValue _
  | AssertTxInputAtScriptHash _ ->
      ()

and walk_stmt env st =
  let loc = st.loc in
  match st.node with
  | IfStmt { condition; then_stmts; else_stmts } ->
      walk_cond env condition;
      walk_stmts env then_stmts;
      walk_opt env else_stmts
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.iter
        (fun (voc, body) ->
          walk_voc env voc;
          walk_stmts env body)
        when_clauses;
      walk_opt env when_other
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.iter (fun arm -> walk_stmts env arm.arm_stmts) arms;
      walk_opt env when_other
  | PerformStmt p -> walk_perform env loc p
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      walk_operand env loc src.node;
      walk_operand env loc dest
  | MoveCorresponding _ -> ()
  | AddStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      walk_operand env loc dest;
      walk_operand env loc source.node;
      check_cbl75 env ~statement:"ADD" ~loc:source.loc source.node;
      walk_opt env on_size_error;
      walk_opt env not_on_size_error
  | SubtractStmt { source; dest; on_size_error; not_on_size_error; _ } ->
      walk_operand env loc dest;
      walk_operand env loc source.node;
      check_cbl75 env ~statement:"SUBTRACT" ~loc:source.loc source.node;
      walk_opt env on_size_error;
      walk_opt env not_on_size_error
  | ComputeStmt { expr; on_size_error; not_on_size_error; _ } ->
      walk_arith_labeled env ~statement:"COMPUTE" expr;
      walk_opt env on_size_error;
      walk_opt env not_on_size_error
  | InspectStmt _ -> ()
  | InspectReplacingStmt { search; replacement; _ } ->
      walk_operand env loc search;
      walk_operand env loc replacement
  | ValidateStmt v -> walk_validate env loc v
  | AssertStmt a -> walk_assert env loc a
  | RejectStmt _ | RejectTransactionStmt _ | AcceptStmt | ExitCircuitStmt
  | ExitPerformStmt | ExitPerformCycleStmt | ContinueStmt ->
      ()
  | GobackStmt (Some op) -> walk_operand env loc op
  | GobackStmt None -> ()
  | DisplayStmt op -> walk_operand env loc op
  | StringStmt s ->
      List.iter
        (fun (src, delim) ->
          walk_operand env loc src;
          match delim with
          | Some (DelimitedBy d) -> walk_operand env loc d
          | Some DelimitedSize | None -> ())
        s.sources
  | UnstringStmt u ->
      walk_operand env loc u.source;
      List.iter (walk_operand env loc) u.delimiters
  | SetStmt (SetIndex (_, value)) -> walk_operand env loc value
  | SetStmt (SetCondition _) -> ()
  | SearchStmt (SearchBasic { at_end; when_clauses; _ }) ->
      List.iter
        (fun (cond, body) ->
          walk_cond env cond;
          walk_stmts env body)
        when_clauses;
      walk_stmts env at_end
  | SearchStmt (SearchAll { at_end; when_clause = (cond, body); _ }) ->
      walk_cond env cond;
      walk_stmts env body;
      walk_stmts env at_end
  | CallStmt c -> List.iter (walk_operand env loc) c.using_params

let validate prog =
  if prog.environment.node.compiler_target <> CardanoUplcV3 then ()
  else
    let linkage_records = prog.data.node.linkage_records in
    let env =
      {
        prog;
        ws_decls = collect_ws_decls prog.data.node.working_storage;
        linkage_records;
        linkage_params = List.map (fun (n, _, _) -> n) linkage_records;
        script_params = List.map fst prog.script_parameters;
        select_names =
          List.map select_name
            (prog.environment.node.reference_inputs
            @ prog.environment.node.reference_scripts);
        redefines =
          Redefines_utils.build_full_redefines_map
            prog.data.node.working_storage;
        binder_names = ref [];
        writes = ref [];
        proofs = ref [];
        written_keys = ref [];
        data_join = ref [];
      }
    in
    let proc = prog.procedure.node in
    let all_stmts =
      List.concat_map
        (fun (p : paragraph node) -> List.concat p.node.sentences)
        proc.paragraphs
      @ List.concat_map List.concat
          (List.map (fun (ep : entry_point node) -> ep.node.entry_sentences)
             proc.entry_points)
    in
    collect_writes env all_stmts;
    env.written_keys :=
      List.sort_uniq String.compare
        (List.filter_map
           (fun (k, _) -> if k = "" then None else Some k)
           !(env.writes));
    env.proofs := run_fixpoint env;
    env.data_join := compute_data_join env;
    List.iter
      (fun (p : paragraph node) -> List.iter (walk_stmts env) p.node.sentences)
      proc.paragraphs;
    List.iter
      (fun (ep : entry_point node) ->
        List.iter (walk_stmts env) ep.node.entry_sentences)
      proc.entry_points
