(** Hierarchical field resolution for CABOL programs *)

open Cabol_common.Ast
open Cps_ast

(** Field resolution result *)
type resolution_result = {
  param_name : string;      (* The parameter containing the field *)
  field_path : string list; (* Path to the field from the parameter *)
}

let same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(** Check if a data entry contains a field (recursively) *)
let rec contains_field field_name entry =
  match entry.node with
  | DataDescription desc ->
      if same_ident desc.name field_name then
        true
      else
        (* Check subordinates *)
        List.exists (contains_field field_name) desc.subordinates
  | ConditionName _ -> false

(** Find the path to a field within a data entry *)
let rec find_field_path field_name entry =
  match entry.node with
  | DataDescription desc ->
      if same_ident desc.name field_name then
        Some [desc.name]
      else
        (* Search in subordinates *)
        let rec search_subs = function
          | [] -> None
          | sub :: rest ->
              match find_field_path field_name sub with
              | Some path -> Some (desc.name :: path)
              | None -> search_subs rest
        in
        search_subs desc.subordinates
  | ConditionName _ -> None

(** Find a field in linkage records with hierarchical support *)
let find_field_hierarchical linkage_records linkage_param_names field_name =
  let rec check_records records params =
    match (records, params) with
    | (record_name, _, entries) :: rest_records, param_name :: rest_params ->
        if same_ident record_name field_name then
          Some { param_name; field_path = [] }
        else
        (* Check if any entry contains this field *)
        let rec check_entries = function
          | [] -> None
          | entry :: rest ->
              if contains_field field_name entry then
                (* Found it - now get the path *)
                match find_field_path field_name entry with
                | Some path -> Some { param_name; field_path = path }
                | None -> check_entries rest
              else
                check_entries rest
        in
        (match check_entries entries with
         | Some result -> Some result
         | None -> check_records rest_records rest_params)
    | _ -> None
  in
  check_records linkage_records linkage_param_names

(** Build nested field access from a resolution result *)
let build_field_access_from_result result =
  let rec build acc = function
    | [] -> acc
    | fname :: rest -> build (TSelect (acc, fname)) rest
  in
  build (mk_var result.param_name) result.field_path

let position_chain_for_result linkage_records linkage_param_names result =
  let rec find_entries records params =
    match records, params with
    | (_record_name, _, entries) :: rest_records, param_name :: rest_params ->
        if same_ident param_name result.param_name then
          Some entries
        else
          find_entries rest_records rest_params
    | _ -> None
  in
  let rec position_in_entries path entries =
    match path with
    | [] -> Some []
    | field :: rest ->
        let rec scan pos = function
          | [] -> None
          | entry :: tail -> (
              match entry.node with
              | DataDescription desc ->
                  if same_ident desc.name field then
                    let field_pos =
                      Option.value desc.field_index ~default:pos
                    in
                    (match position_in_entries rest desc.subordinates with
                     | Some sub_chain -> Some (field_pos :: sub_chain)
                     | None -> None)
                  else
                    scan (pos + 1) tail
              | ConditionName _ -> scan pos tail)
        in
        scan 0 entries
  in
  match find_entries linkage_records linkage_param_names with
  | Some entries -> position_in_entries result.field_path entries
  | None -> None

(** DEF-B-12: does [path] name a real subordinate chain under [entries]?
    resolve_qualified_field used to build a path unconditionally, so a
    typo'd leaf surfaced later as a confusing free-variable/access
    failure instead of an unknown-field diagnostic. *)
let rec path_exists path entries =
  match path with
  | [] -> true
  | step :: rest ->
      List.exists
        (fun entry ->
           match entry.node with
           | DataDescription desc when same_ident desc.name step ->
               path_exists rest desc.subordinates
           | _ -> false)
        entries

(** True when [record] names a top-level LINKAGE record (used by callers
    that need to distinguish "unknown record — try another route" from
    "record exists but the field does not"). *)
let base_record_exists linkage_records linkage_param_names record =
  let rec go records params =
    match (records, params) with
    | (record_name, _, _) :: rest_records, _ :: rest_params ->
        if same_ident record_name record then true
        else go rest_records rest_params
    | _ -> false
  in
  go linkage_records linkage_param_names

(** Outer ancestors of a linkage record: when a record in the list is an
    exploded root (a script-info child lifted to a record of its own),
    its ancestors in the declared tree sit above it, in the 01 record
    that nests it. Lane 40 P5: an exploded container is itself
    transparent — the ancestry continues through the container's own
    outer ancestors, so two qualifications denoting the same
    declaration (C1 rule) resolve to the same read. *)
let outer_ancestors_of linkage_records name =
  (* [target] is explicit: the inner [outer] recursion shadows
     [name], so a closure over it would keep searching for the
     original record at every level. *)
  let rec search target ancestors entries =
    List.find_map
      (fun entry ->
         match entry.node with
         | ConditionName _ -> None
         | DataDescription desc ->
             if same_ident desc.name target then Some (List.rev ancestors)
             else search target (desc.name :: ancestors) desc.subordinates)
      entries
  in
  let rec outer visited target =
    let container =
      List.find_map
        (fun (record_name, _, entries) ->
           if same_ident record_name target then None
           else
             match search target [ record_name ] entries with
             | Some _ -> Some record_name
             | None -> None)
        linkage_records
    in
    match container with
    | None -> []
    | Some r when List.exists (same_ident r) visited -> [ r ]
    | Some r -> outer (target :: visited) r @ [ r ]
  in
  outer [] name

(** Every declaration of [field_name] in the LINKAGE records, in source
    order, with its ancestor names (outermost first, the 01 record
    included) and the path from the record's children. *)
let linkage_declarations linkage_records linkage_param_names field_name =
  (* See [outer_ancestors_of] for why the ancestry continues through
     exploded containers. *)
  let outer_ancestors name = outer_ancestors_of linkage_records name in
  let rec walk_entries ~param_name ~ancestors ~path_rev entries acc =
    List.fold_left
      (fun acc entry ->
         match entry.node with
         | ConditionName _ -> acc
         | DataDescription desc ->
             let path_rev' = desc.name :: path_rev in
             let acc =
               if same_ident desc.name field_name then
                 (param_name, List.rev ancestors, List.rev path_rev') :: acc
               else acc
             in
             walk_entries ~param_name ~ancestors:(desc.name :: ancestors)
               ~path_rev:path_rev' desc.subordinates acc)
      acc entries
  in
  let rec go records params acc =
    match records, params with
    | (record_name, _, entries) :: rest_records, param_name :: rest_params ->
        let outer = outer_ancestors record_name in
        go rest_records rest_params
          (walk_entries ~param_name
             ~ancestors:(record_name :: List.rev outer)
             ~path_rev:[] entries acc)
    | _ -> List.rev acc
  in
  go linkage_records linkage_param_names []

(** Is [qualifiers] (nearest first, as COBOL writes them) an in-order
    subsequence of [ancestors] (outermost first)? Any ancestor may
    qualify a descendant and levels may be skipped. *)
let qualifiers_match ~ancestors qualifiers =
  let rec go ancestors = function
    | [] -> true
    | q :: rest -> (
        match ancestors with
        | [] -> false
        | a :: tail ->
            if same_ident a q then go tail rest else go tail (q :: rest))
  in
  go ancestors (List.rev qualifiers)

(** Does any LINKAGE item, at any depth, carry [name]? *)
let linkage_name_exists linkage_records linkage_param_names name =
  find_field_hierarchical linkage_records linkage_param_names name <> None

(** Resolve a qualified field (e.g., "TX-FEE OF TX-INFO OF SCRIPT-CTX").

    The exact chain from a 01 record resolves first. Otherwise the
    qualifiers may name any ancestors of one declaration of the field,
    in order and with levels skipped, as COBOL qualification allows
    ("TX-ID OF SPENDING-REF", "TX-ID OF SPENDING-INFO"). The result is
    the same path the bare name resolves to, so a qualified read has the
    same value and the same representation as the bare read. *)
let resolve_qualified_field linkage_records linkage_param_names field_name qualifiers =
  match List.rev qualifiers with
  | [] -> None
  | base_record :: path_rev ->
      let rec find_base records params =
        match (records, params) with
        | (record_name, _, entries) :: rest_records, param_name :: rest_params ->
            if same_ident record_name base_record then
              Some (param_name, entries)
            else
              find_base rest_records rest_params
        | _ -> None
      in
      let exact =
        match find_base linkage_records linkage_param_names with
        | None -> None
        | Some (param_name, entries) ->
            let full_path = List.rev path_rev @ [field_name] in
            if path_exists full_path entries then
              Some { param_name; field_path = full_path }
            else None
      in
      match exact with
      | Some _ -> exact
      | None ->
          List.find_map
            (fun (param_name, ancestors, field_path) ->
               if qualifiers_match ~ancestors qualifiers then
                 Some { param_name; field_path }
               else None)
            (linkage_declarations linkage_records linkage_param_names
               field_name)

(** One step of the descent from an OCCURS-group element to a nested leaf. *)
type occurs_descent_step =
  | Field of int
      (** Select the subordinate at this 0-based Constr position.
          Positions count DATA DESCRIPTION entries only (ConditionName
          entries never occupy a Constr slot); an explicit FIELD-INDEX
          on the selected child takes precedence, mirroring
          [position_chain_for_result]. *)
  | Table of string
      (** Index into a nested static OCCURS group (name). Only static
          OCCURS levels produce this step; a DYNAMIC table between the
          group and the leaf is unsupported (see below). *)

(** Descent from an OCCURS-group element to a nested leaf. *)
type occurs_parent_info = {
  group_result : resolution_result;
      (** Resolution to the outermost static OCCURS group strictly
          above the leaf. For a leaf directly under a single OCCURS
          group this is that group. *)
  sub_field_position : int;
      (** Leaf's raw 0-based position within its direct parent group
          (DATA DESCRIPTION siblings only). *)
  steps : occurs_descent_step list;
      (** From the group element to the leaf: [Field] selects walk one
          Constr level; each [Table] consumes one more subscript.
          Ends with [Field] (or a [Table] when the leaf itself carries
          a static OCCURS); a single [[Field p]] step is the
          direct-child shape. *)
}

(** How a subscripted read resolves against the OCCURS structure. *)
type occurs_resolution =
  | No_occurs_above
      (** No static OCCURS group strictly above the read name: the
          legacy flat path applies (a leaf carrying its own OCCURS, a
          whole-table read, or no table at all). *)
  | Supported of occurs_parent_info
  | Unsupported of string
      (** A static OCCURS group sits above the leaf but the descent is
          not supportable (a DYNAMIC table, MAP/TAG/REDEFINES/OPTIONAL
          group, or a declared-type item between the table and the
          leaf). Carries the CBL-82 diagnostic body. *)

(** [find_occurs_descent_qualified] (lane 64, lane 64 r4): the old
    direct-child search matched only DIRECT children of an OCCURS
    group, so a leaf under an intermediate group fell through to the
    flat path, which descends the OCCURS list itself with unConstrData
    (runtime fault on every datum). This search walks each record
    pre-order, tracking the ancestor chain, and returns the descent
    from the OUTERMOST static OCCURS group above the first same-named
    leaf occurrence to that leaf.

    [qualifiers] (nearest first, as COBOL writes them; empty means no
    qualification) selects among same-named declarations: only an
    occurrence whose ancestor chain contains the qualifiers is
    considered, and the search continues past the rest. Lane 64 r4
    (B1): resolving a qualified subscripted read by the field name
    alone picked the first same-named occurrence with an OCCURS above
    it even when the qualifier named a different, flat declaration
    (e.g. `INPUT-N OF REC2 (2)` where another `INPUT-N` sits under a
    nested OCCURS group), refusing a program that works. The qualifier
    now selects the declaration; a qualified read whose declaration is
    a flat leaf keeps the legacy lowering, while the nested descent or
    the CBL-82 refusal applies only when THAT declaration has a nested
    OCCURS group above it.

    Compatibility: for a leaf directly under a single static OCCURS
    group the answer is the old one (same group, same raw position,
    single [Field] step), so the lowering keeps the old codegen
    bit-for-bit there. Name matching is case-insensitive (COBOL names
    are), where the old search used exact equality. *)
let find_occurs_descent_qualified linkage_records linkage_param_names
    field_name qualifiers =
  let is_static_table d = d.occurs <> None in
  (* Blocker on the descent below the outermost group: anything whose
     runtime value is not a plain Constr nesting. *)
  let blocker desc =
    if desc.occurs_dynamic then Some "DYNAMIC"
    else if desc.map_of <> None then Some "MAP-OF"
    else if desc.tag <> None then Some "TAG"
    else if desc.redefines <> None then Some "REDEFINES"
    else if desc.optional_item then Some "OPTIONAL"
    else if desc.declared_type <> None then Some "typed-USAGE"
    else None
  in
  let unsupported_here (leaf_desc : data_description) what =
    Printf.sprintf
      "%s cannot be read through %s group %s; subscripted reads \
       through it are not supported"
      leaf_desc.name what leaf_desc.name
  in
  (* The description of the OCCURS group a root triple is named
     for, when the triple's own name carries an OCCURS clause, static
     or DYNAMIC (a table sitting directly under SCRIPT-INFO, whose
     datum param holds the table itself). Searched in record order
     like the walk. *)
  let record_group_desc record_name =
    let rec scan_entries = function
      | [] -> None
      | entry :: rest -> (
          match entry.node with
          | ConditionName _ -> scan_entries rest
          | DataDescription d ->
              if same_ident d.name record_name
                 && (is_static_table d || d.occurs_dynamic) then
                Some d
              else (
                match scan_entries d.subordinates with
                | Some _ as found -> found
                | None -> scan_entries rest))
    in
    let rec scan_records = function
      | [] -> None
      | (_, _, entries) :: rest -> (
          match scan_entries entries with
          | Some _ as found -> found
          | None -> scan_records rest)
    in
    scan_records linkage_records
  in
  let consider_leaf param_name base stack leaf_desc leaf_pos =
    (* [stack]: ancestors innermost-first as [(desc, sibling_pos)];
       [leaf_pos]: the leaf's own sibling position. [base]: the
       record-name group description, when the triple itself is a
       table (its param holds the table list); then the group path is
       empty and the stack's elements all sit below the group. *)
    let above = List.rev stack in
    let statics =
      List.filter (fun (d, _) -> is_static_table d) above
    in
    (* Lane 64r3 (R1): the base root is itself an OCCURS level above
       the leaf, so it seeds the static chain: the root table is the
       outermost level and the steps start with its element. Without
       this the root table was consulted only when no static group
       sat below it, and a base-root table with a nested OCCURS below
       it misresolved (wrong arity, faulting read). *)
    let static_above, seeded_base =
      match base with
      | Some b when is_static_table b ->
          if List.exists (fun (d, _) -> d == b) statics then (statics, false)
          else ((b, 0) :: statics, true)
      | _ -> (statics, false)
    in
    let outermost, is_base =
      match static_above with
      | [] -> (
          match base with
          | Some b when is_static_table b -> (b, true)
          | _ -> (leaf_desc, false))
      | (o, _) :: _ -> (
          (* A seeded base is the outermost level with the whole stack
             below it, so it lowers exactly like a base root: empty
             group path, path headed by the base element. *)
          match base with
          | Some _ when seeded_base -> (o, true)
          | _ -> (o, false))
    in
    (* A DYNAMIC table above the outermost static group — the dynamic
       base root, a dynamic ancestor above the outermost group, or a
       DYNAMIC table between the outermost group and the leaf — refuses
       the same way as one below it. Base roots need no check here: a
       static base is the top of the descent, and a dynamic base never
       reaches the body below (it refuses in the empty-static branch
       above). Lane 64 r4 (R2-1): [drop_through] used to return only
       the groups below the outermost group toward the leaf, never the
       ancestors above it, so a DYNAMIC table above a static inner
       table compiled and faulted. Scan the prefix above the outermost
       group too. *)
    let dyn_above_outermost =
      if is_base || static_above = [] then None
      else
        let rec drop_through = function
          | [] -> []
          | (d, _) :: tl -> if d == outermost then tl else drop_through tl
        in
        let rec take_before = function
          | [] -> []
          | (d, pos) :: tl ->
              if d == outermost then [] else (d, pos) :: take_before tl
        in
        (match base with
         | Some b when b.occurs_dynamic -> Some b
         | _ -> (
             match
               List.find_opt
                 (fun (d, _) -> d.occurs_dynamic)
                 (take_before above @ drop_through above)
             with
             | Some (d, _) -> Some d
             | None -> None))
    in
    if (not is_base) && static_above = [] then
      (* No static OCCURS above the leaf: a DYNAMIC table at any level
         above it — outermost in the stack, or the dynamic base root
         itself — is a located CBL-82 refusal, not a flat-path fault. *)
      let dyn_above =
        List.filter (fun (d, _) -> d.occurs_dynamic) above
      in
      (match dyn_above, base with
       | [], (None | Some { occurs_dynamic = false; _ }) ->
           No_occurs_above
       | _ ->
           let blocker =
             match base with
             | Some b when b.occurs_dynamic -> b
             | _ -> fst (List.hd dyn_above)
           in
           Unsupported (unsupported_here blocker "DYNAMIC"))
    else if (not is_base) && dyn_above_outermost <> None then
      let dyn =
        match dyn_above_outermost with
        | Some d -> d
        | None -> leaf_desc
      in
      Unsupported (unsupported_here dyn "DYNAMIC")
    else (
        (* Split the innermost-first ancestor stack at the outermost
           group: [below] runs from the leaf's parent down to the
           group (inclusive); [above] holds the ancestors strictly
           above the group (innermost-first). For a base group the
           whole stack sits below it. *)
        let rec take_to_outer = function
          | [] -> []
          | (d, p) :: tl ->
              (d, p) :: (if d == outermost then [] else take_to_outer tl)
        in
        let below = if is_base then stack else take_to_outer stack in
        let above =
          let rec drop n xs =
            if n <= 0 then xs
            else match xs with [] -> [] | _ :: tl -> drop (n - 1) tl
          in
          drop (List.length below) stack
        in
        (* Field path from the record's children down through the
           outermost group; empty when the record param holds the
           table itself. *)
        let group_path =
          if is_base then []
          else List.rev_map (fun ((d : data_description), _) -> d.name) above
               @ [ outermost.name ]
        in
        (* Elements from the outermost group down to the leaf,
           outermost-first, each with its sibling position. In the
           base case [below] holds only the elements under the group,
           so the group heads the path explicitly. *)
        let path =
          if is_base then
            (outermost, 0) :: List.rev below @ [ (leaf_desc, leaf_pos) ]
          else
            let below_outermost_first = List.rev below in
            let outer_pos =
              match below_outermost_first with
              | (_, p) :: _ -> p
              | [] -> 0
            in
            let rest =
              match below_outermost_first with [] -> [] | _ :: tl -> tl
            in
            (outermost, outer_pos) :: rest @ [ (leaf_desc, leaf_pos) ]
        in
        let sub_field_position = leaf_pos in
        (* Steps from the group element to the leaf, outermost-first:
           one [Field] per level below the group, plus a [Table] after
           the field selecting a nested static OCCURS group. Returns
           [Error msg] at the first blocker. *)
        let rec build acc = function
          | [] | [ _ ] -> Ok (List.rev acc)
          | _ :: (((child, child_pos) :: _) as tl) ->
              let pos =
                Option.value child.Cabol_common.Ast.field_index
                  ~default:child_pos
              in
              let acc = Field pos :: acc in
              (match tl with
               | [] | [ _ ] -> Ok (List.rev acc)
               | (mid, _) :: _ -> (
                   match blocker mid with
                   | Some what -> Error (unsupported_here mid what)
                   | None -> (
                       let acc =
                         match mid.Cabol_common.Ast.occurs with
                         | Some _ ->
                             Table mid.Cabol_common.Ast.name :: acc
                         | None -> acc
                       in
                       build acc tl)))
        in
        let leaf_table =
          match leaf_desc.Cabol_common.Ast.occurs with
          | Some _ ->
              (* A leaf carrying its own static OCCURS consumes one
                 more subscript after its field is selected. *)
              [ Table leaf_desc.Cabol_common.Ast.name ]
          | None -> []
        in
        (match build [] path with
         | Error msg -> Unsupported msg
         | Ok steps ->
             Supported
               {
                 group_result = { param_name; field_path = group_path };
                 sub_field_position;
                 steps = steps @ leaf_table;
               }))
  in
  (* Lane 64 r4 (B1): does the qualifier chain select this
     occurrence? [stack] is innermost-first, so the ancestor names
     run from the record's outer ancestors through the record itself
     down to the leaf's parent. An empty [qualifiers] list (the bare
     read) matches every occurrence, preserving the old first-match
     walk exactly. *)
  let occurrence_matches record_name
      (stack : (Cabol_common.Ast.data_description * int) list) =
    match qualifiers with
    | [] -> true
    | _ ->
        let ancestors =
          outer_ancestors_of linkage_records record_name
          @ (record_name
             :: List.rev_map
                  (fun
                    ((d : Cabol_common.Ast.data_description), _) ->
                      d.Cabol_common.Ast.name)
                  (List.rev stack))
        in
        qualifiers_match ~ancestors qualifiers
  in
  let rec walk_siblings record_name param_name base stack siblings pos =
    match siblings with
    | [] -> No_occurs_above
    | entry :: rest -> (
        match entry.node with
        | ConditionName _ ->
            walk_siblings record_name param_name base stack rest pos
        | DataDescription desc ->
            let this =
              if
                same_ident desc.name field_name
                && occurrence_matches record_name stack
              then consider_leaf param_name base stack desc pos
              else No_occurs_above
            in
            (match this with
             | No_occurs_above -> (
                 match
                   walk_siblings record_name param_name base
                     ((desc, pos) :: stack)
                     desc.subordinates 0
                 with
                 | No_occurs_above ->
                     walk_siblings record_name param_name base stack rest
                       (pos + 1)
                 | other -> other)
             | other -> other))
  in
  let rec walk_records records params =
    match records, params with
    | (record_name, _, entries) :: rest_records, param_name :: rest_params
      -> (
        let base = record_group_desc record_name in
        match walk_siblings record_name param_name base [] entries 0 with
        | No_occurs_above -> walk_records rest_records rest_params
        | other -> other)
    | _ -> No_occurs_above
  in
  walk_records linkage_records linkage_param_names

(** [find_occurs_descent] is the unqualified entry point: the bare
    read keeps the first-match walk. *)
let find_occurs_descent linkage_records linkage_param_names field_name =
  find_occurs_descent_qualified linkage_records linkage_param_names field_name
    []

(** Convert old-style flat field info to be used with hierarchical resolver *)
let flatten_linkage_fields linkage_records =
  let rec flatten_entries acc entries =
    List.fold_left (fun acc entry ->
      match entry.node with
      | DataDescription desc ->
          (* Add this field *)
          let acc' = (desc.name, 0) :: acc in  (* Position not used in hierarchical *)
          (* Recursively add subordinates *)
          flatten_entries acc' desc.subordinates
      | ConditionName _ -> acc
    ) acc entries
  in
  List.map (fun (name, _, entries) ->
    (name, flatten_entries [] entries)
  ) linkage_records
