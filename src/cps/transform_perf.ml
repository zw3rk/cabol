(** Performance optimizations for CPS transformation *)

module StringMap = Map.Make(String)

(** Merge condition lists efficiently using a map *)
let merge_condition_lists lists =
  let map = 
    List.fold_left
      (fun acc_map (var, conds) ->
        StringMap.update var 
          (function
            | None -> Some conds
            | Some existing -> Some (conds @ existing))
          acc_map)
      StringMap.empty
      lists
  in
  StringMap.bindings map

(** Bind a primop result to a fresh continuation. Inlined here to keep
    transform_perf independent of transform_validate. *)
(* L11: shared implementation; the "wsi" prefix preserves historical
   fresh-name hints in generated terms. *)
let bind_primop op args result_var body =
  let k = Transform_utils.fresh_cont "wsi" in
  Cps_ast.TLetCont (k, [result_var], body, Cps_ast.TPrimApp (op, args, k))

(** Wrap a scalar term as a Plutus [Data] value via the appropriate
    constructor (bytestring scalar → [bData], otherwise → [iData]).
    Returns a CPS chain that binds the result to [result_var] before
    running [body]. The wrapper must match the scalar kind: wrapping
    a PIC X OCCURS array's empty initial element with [iData] faults
    the first typed use ([iData (con bytestring #)], CU-145). *)
let wrap_as_data scalar_term result_var body =
  let primop =
    match scalar_term with
    | Cps_ast.TValue (Cps_ast.VByteString _) -> Cps_ast.PBData
    | _ -> Cps_ast.PIData
  in
  bind_primop primop [scalar_term] result_var body

(** Build a Plutus [Data] list of [n] copies of [init_term] (wrapped as
    [Data] via [wrap_as_data], so bytestring scalars become [B] and
    integer scalars become [I] elements). Returns a CPS chain whose
    value is the constructed list — usable directly as the RHS of a
    [TLet]. Used for WORKING-STORAGE entries with [OCCURS n TIMES]:
    array reads via [PHeadList] / [PTailList] expect a [List Data],
    so a scalar VALUE ZERO must be lifted into a homogenous list of
    [n] [I 0] elements (and a string VALUE into [n] [B] elements). *)
let build_data_list_init n init_term =
  let nil_var = Transform_utils.fresh_var "wsl_nil" in
  let elem_data = Transform_utils.fresh_var "wsl_elem" in
  bind_primop Cps_ast.PMkNilData [Transform_utils.mk_value Cps_ast.VUnit] nil_var
    (wrap_as_data init_term elem_data
      (let rec cons_n remaining last_var =
         if remaining = 0 then Cps_ast.TVar last_var
         else
           let next = Transform_utils.fresh_var "wsl_cons" in
           bind_primop Cps_ast.PMkCons
             [Cps_ast.TVar elem_data; Cps_ast.TVar last_var] next
             (cons_n (remaining - 1) next)
       in
       cons_n n nil_var))

(** Compute the default initial value for a data description based on
    its USAGE, VALUE, and PIC clauses. Returns a CPS term suitable as
    the RHS of a TLet binding for the variable.

    OCCURS handling: when [desc.occurs] is set, the scalar default is
    lifted into a Plutus [Data] list of N copies via
    [build_data_list_init]. The shape of array reads downstream
    ([PHeadList] / [PTailList] on [PlutusData] values) requires this
    encoding regardless of [value_encoding] tagging. *)
let scalar_default (desc : Cabol_common.Ast.data_description) =
  let empty_bs () = Transform_utils.mk_value (Cps_ast.VByteString Bytes.empty) in
  let bs_of_string s =
    Transform_utils.mk_value (Cps_ast.VByteString (Bytes.of_string s))
  in
  let is_low_values = function
    | Cabol_common.Ast.OpIdentifier id -> (
        match String.uppercase_ascii id with
        | "LOW-VALUE" | "LOW-VALUES" -> true
        | _ -> false)
    | _ -> false
  in
  match desc.usage with
  | Some Cabol_common.Ast.Binary -> empty_bs ()
  | Some Cabol_common.Ast.Data -> empty_bs ()
  | _ -> (
      match desc.value with
      | Some (Cabol_common.Ast.OpInteger n) -> Transform_utils.mk_value (Cps_ast.VInt n)
      | Some (Cabol_common.Ast.OpLiteral s) -> bs_of_string s
      | Some value when is_low_values value -> empty_bs ()
      | Some _ -> Transform_utils.mk_value (Cps_ast.VInt 0)
      | None -> (
          match desc.picture with
          | Some pic when String.contains pic '9' ->
              Transform_utils.mk_value (Cps_ast.VInt 0)
          | _ -> empty_bs ()))

let default_value_of_desc ?(inherited_occurs : int option = None)
    (desc : Cabol_common.Ast.data_description) =
  let scalar = scalar_default desc in
  match desc.occurs with
  | Some (n, _idx) when n > 0 -> build_data_list_init n scalar
  | _ -> (
      (* DEBT-CBL-DATA-ARRAY-REMAINDER G1: a subordinate of an OCCURS
         group is itself a table column — read and written through the
         flat indexed path ([OpArrayAccess] over the subordinate name),
         which walks a [List Data]. Bind it as a list of N element
         defaults, exactly like a flat OCCURS leaf, where N is the
         nearest enclosing OCCURS count. The entry's own OCCURS still
         wins (nested OCCURS keeps its own count). *)
      match inherited_occurs with
      | Some n when n > 0 -> build_data_list_init n scalar
      | _ -> scalar)

(** Construct an internal qualified name for a WS subordinate
    [<record>_q_<field>]. The literal [_q_] separator survives the
    UPLC codegen name sanitiser (hyphen → underscore) and avoids
    collision with regular CABOL identifiers — programmers never write
    [_q_] in source. *)
let qualified_field_name record field = record ^ "_q_" ^ field

(** Lane 39 E1: per-declaration binding for multiply-declared WS names.
    [full_qualified_name path leaf] joins the full declaration path
    (outermost group first, leaf last) with [_q_], e.g. [G;A;N] ->
    [G_q_A_q_N]. For depth-2 items this equals [qualified_field_name]
    (top_q_leaf); for deeper same-top duplicates (G.A.N vs G.B.N) it is
    distinct per declaration, so each owns its storage. Singly-declared
    WS names keep [qualified_field_name] exactly (D1). *)
let full_qualified_name path leaf =
  String.concat "_q_" (path @ [ leaf ])

(** Count WS DataDescription names (case-insensitive, all depths). *)
let ws_name_counts entries =
  let tbl = Hashtbl.create 64 in
  let rec scan entries =
    List.iter
      (fun (entry : Cabol_common.Ast.data_entry Cabol_common.Ast.node) ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            let k = String.uppercase_ascii desc.name in
            Hashtbl.replace tbl k
              (1 + Option.value ~default:0 (Hashtbl.find_opt tbl k));
            scan desc.subordinates
        | Cabol_common.Ast.ConditionName _ -> ())
      entries
  in
  scan entries;
  tbl

(** Build variable initialization list, recursing into subordinates so
    that nested WS fields (e.g. level-10 items under level-05 groups)
    also get TLet bindings.

    For level-01 group subordinates, the recursive walk also emits a
    qualified binding [<group>_q_<field>] alongside the bare one. This
    lets two records share a subordinate name (e.g. WS-SRC.ALPHA and
    WS-DST.ALPHA) without one shadowing the other — [OpQualified]
    references resolve to the qualified name, while bare references
    pick up whichever was last bound (shadowing semantics, used by
    contracts where a name is unique).

    A subordinate of an OCCURS group is bound as a list of N element
    defaults — the same [List Data] representation a flat OCCURS leaf
    gets — where N is the nearest enclosing OCCURS count
    (DEBT-CBL-DATA-ARRAY-REMAINDER G1). Indexed reads and writes over
    the subordinate name then walk a list, as they already assume. *)
let build_var_init_list ?(exempt : string list = []) entries =
  let is_exempt name =
    List.mem (String.uppercase_ascii name) exempt
  in
  let counts = ws_name_counts entries in
  let is_multi name =
    Option.value ~default:0
      (Hashtbl.find_opt counts (String.uppercase_ascii name))
    > 1
  in
  (* E1: full-path occurrence counts for per-declaration bindings. *)
  let full_counts = Hashtbl.create 64 in
  let rec scan_full path entries =
    List.iter
      (fun (entry : Cabol_common.Ast.data_entry Cabol_common.Ast.node) ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            let full = full_qualified_name path desc.name in
            let k = String.uppercase_ascii full in
            Hashtbl.replace full_counts k
              (1 + Option.value ~default:0 (Hashtbl.find_opt full_counts k));
            scan_full (path @ [ desc.name ]) desc.subordinates
        | Cabol_common.Ast.ConditionName _ -> ())
      entries
  in
  scan_full [] entries;
  let full_seen = Hashtbl.create 64 in
  let rec collect ?qualifier ?(path : string list = []) ?(occurs_n : int option = None) acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            (* Build the init term separately for the bare and the
               qualified binding, exactly like the pre-G1 code did:
               each construction mints its own fresh variables, so
               programs that do not use the new list representation
               keep byte-identical output (no renumbering churn in
               their pins). Sharing one term would be semantically
               identical but renumbers every nested-OCCURS program.
               Multiply-bound names (CBL-62 single-binding rule) bind
               as at base: the G1 inherited subordinate list is
               skipped, while the entry's own OCCURS still lists
               (flat OCCURS support predates the lane). *)
            let own_occurs_n =
              if is_exempt desc.name then None else occurs_n
            in
            let acc =
              (desc.name, default_value_of_desc ~inherited_occurs:own_occurs_n desc)
              :: acc
            in
            let acc =
              match qualifier with
              | Some q ->
                  ( qualified_field_name q desc.name,
                    default_value_of_desc ~inherited_occurs:own_occurs_n desc )
                  :: acc
              | None -> acc
            in
            (* E1: for multiply-declared WS names, also bind the full
               declaration path (G_q_A_q_N for G.A.N) with the
               declaration's own initial value, so each declaration owns
               its storage. Singly-declared names emit nothing extra
               (D1: byte-identical). The full name equals the old top_q
               for depth-2 items, so no duplicate is emitted there.
               Same-full duplicates (including top-level 01 duplicates)
               get a per-occurrence suffix (FULL_dK) so each owns its
               storage; top-level multiples always suffix since FULL
               equals the colliding bare name. *)
            let full_here = full_qualified_name path desc.name in
            let full_k = String.uppercase_ascii full_here in
            let occ =
              1 + Option.value ~default:0 (Hashtbl.find_opt full_seen full_k)
            in
            Hashtbl.replace full_seen full_k occ;
            let full_count =
              Option.value ~default:0 (Hashtbl.find_opt full_counts full_k)
            in
            let acc =
              if not (is_multi desc.name) then acc
              else
                match qualifier with
                | Some _ ->
                    let old =
                      match qualifier with
                      | Some q -> qualified_field_name q desc.name
                      | None -> ""
                    in
                    if full_count > 1 then
                      ( full_here ^ "_d" ^ string_of_int occ,
                        default_value_of_desc ~inherited_occurs:own_occurs_n
                          desc )
                      :: acc
                    else if full_here <> old then
                      ( full_here,
                        default_value_of_desc ~inherited_occurs:own_occurs_n
                          desc )
                      :: acc
                    else acc
                | None ->
                    (* Top-level: FULL equals bare, which collides, so
                       always suffix per occurrence. *)
                    ( full_here ^ "_d" ^ string_of_int occ,
                      default_value_of_desc ~inherited_occurs:own_occurs_n desc )
                    :: acc
            in
            (* Use this entry's own name as the qualifier for its
               subordinates. If we're already inside a level-01 group,
               keep the outermost qualifier so nested level-10 fields
               qualify against the level-01 record name. *)
            let sub_qualifier =
              match qualifier with
              | Some q -> q
              | None -> desc.name
            in
            let sub_path = path @ [ desc.name ] in
            (* A subordinate inherits the nearest enclosing OCCURS
               count (G1): the entry's own OCCURS wins, otherwise the
               count already in force stays in force — including
               through a multiply-bound group (the single-binding
               rule is per name: a single-binding subordinate keeps
               the G1 list even under an exempt group, so its kind
               and its binding agree). *)
            let sub_occurs =
              match desc.Cabol_common.Ast.occurs with
              | Some (n, _idx) when n > 0 -> Some n
              | _ -> occurs_n
            in
            collect ~qualifier:sub_qualifier ~path:sub_path
              ~occurs_n:sub_occurs acc desc.subordinates
        | Cabol_common.Ast.ConditionName _ -> acc)
      acc entries
  in
  collect [] entries

(** Efficient field position assignment *)
let assign_field_positions entries =
  let rec aux pos acc = function
    | [] -> List.rev acc
    | entry :: rest -> (
        match entry.Cabol_common.Ast.node with
        | Cabol_common.Ast.DataDescription desc ->
            aux (pos + 1) ((desc.name, pos) :: acc) rest
        | Cabol_common.Ast.ConditionName _ ->
            aux pos acc rest)
  in
  aux 0 [] entries

(** Memoization table for field lookups (reserved for future use) *)
module FieldMemo = struct
  let table = Hashtbl.create 64

  let _clear () = Hashtbl.clear table

  let _find_or_compute key compute_fn =
    match Hashtbl.find_opt table key with
    | Some result -> result
    | None ->
        let result = compute_fn () in
        Hashtbl.add table key result;
        result
end
