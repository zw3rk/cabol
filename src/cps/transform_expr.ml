(** Expression and condition transformation for CABOL CPS.

    Transforms CABOL operands, arithmetic expressions, and conditions into
    CPS terms. These transforms are non-recursive with respect to statement
    transforms — they only call each other. *)

open Cabol_common.Ast
open Cps_ast
open Transform_context
module Error = Transform_error
module Utils = Transform_utils

let fresh_var = Utils.fresh_var
let fresh_cont = Utils.fresh_cont
let mk_var = Utils.mk_var
let mk_value = Utils.mk_value

let is_empty_literal_operand = function
  | OpLiteral "" -> true
  | _ -> false

let same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(** True iff [id] is bound by an identity local override: the entry
    maps the name to itself, so the binder holds a native value, not
    a Data chain. That is the loop-accumulator contract
    ([Transform_perform.make_accumulator_init] unwraps LINKAGE leaves
    before the loop) and the shared-function parameter contract (call
    sites pass unwrapped values): use sites must not unwrap the
    binder again, but Data positions must re-wrap it. Non-identity
    overrides (LINKAGE leaf caches, which hold Data chains) are
    unaffected and keep the old paths. *)
let is_value_override ctx id =
  match
    List.find_opt
      (fun (name, _) -> same_ident name id)
      ctx.local_overrides
  with
  | Some (_, v) -> same_ident v id
  | None -> false

(** Bind a primop result to a variable via a fresh continuation *)
(* L11: shared implementation; the prefix preserves this module's historical fresh-name hints. *)
let bind_primop op args result_var body =
  Transform_v3_helpers.bind_primop ~prefix:"v3" op args result_var body

let select_from_cached_fields fields_term position_chain =
  let rec select_list_at list_term pos body_fn =
    if pos <= 0 then
      let field_var = fresh_var "link_record_field" in
      bind_primop PHeadList [list_term] field_var (body_fn (TVar field_var))
    else
      let tail_var = fresh_var "link_record_tail" in
      bind_primop PTailList [list_term] tail_var
        (select_list_at (TVar tail_var) (pos - 1) body_fn)
  in
  let rec go current_fields = function
    | [] -> current_fields
    | [pos] ->
        select_list_at current_fields pos (fun selected -> selected)
    | pos :: rest ->
        select_list_at current_fields pos (fun selected ->
          let pair_var = fresh_var "link_record_pair" in
          let fields_var = fresh_var "link_record_fields" in
          bind_primop PUnConstrData [selected] pair_var
            (bind_primop PSndPair [TVar pair_var] fields_var
               (go (TVar fields_var) rest)))
  in
  go fields_term position_chain

let cached_linkage_field_access ctx
    (result : Field_resolver.resolution_result) =
  match
    List.find_opt
      (fun cache ->
         same_ident cache.linkage_record_param_name result.param_name)
      ctx.linkage_record_fields_caches
  with
  | None -> None
  | Some cache -> (
      match
        Field_resolver.position_chain_for_result
          ctx.linkage_records ctx.linkage_param_names result
      with
      | Some (_ :: _ as position_chain) ->
          Some
            (select_from_cached_fields
               (TVar cache.linkage_record_fields_var)
               position_chain)
      | Some [] | None -> None)

let field_access_from_result ctx
    (result : Field_resolver.resolution_result) =
  match cached_linkage_field_access ctx result with
  | Some term -> term
  | None -> Field_resolver.build_field_access_from_result result

(** Classification for an OCCURS group's underlying Plutus representation. *)
type occurs_shape =
  | OccursList     (** Constr / List of Constr — UnConstrData + HeadList chain *)
  | OccursMap      (** Map K V        — UnMapData + FstPair / SndPair *)
  | OccursMap2     (** Map K (Map K' V) — nested 2-level Map (Value, votes) *)

(** Inspect the linkage records for the data-description of [group_name].
    If the group carries a FIELD-INDEX clause resolving to a Plutus V3
    TxInfo field, classify it as Map-typed when appropriate so the
    OCCURS-subfield destructuring uses [UnMapData] instead of the
    Constr-list chain. *)
let classify_occurs_group ctx group_name =
  let upper = String.uppercase_ascii in
  let rec scan entries =
    List.find_map (fun entry ->
      match entry.node with
      | DataDescription d when upper d.name = upper group_name ->
          (match d.field_index with
           | Some idx when Cabol_common.Plutus_v3.txinfo_field_is_nested_map idx ->
               Some OccursMap2
           | Some idx when Cabol_common.Plutus_v3.txinfo_field_is_map idx ->
               Some OccursMap
           | _ -> Some OccursList)
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None)
      entries
  in
  let from_records =
    List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records
  in
  match from_records with
  | Some shape -> shape
  | None -> OccursList

(** Generate extraction function for numeric REDEFINES.
    Simulates modulo arithmetic to extract specific digit ranges from
    a composite numeric field (e.g., MONTH from YYYYMMDD).

    DEF-B-03: COBOL REDEFINES overlays from the LEFT of the base field.
    The old code computed (n / 10^offset) mod 10^length — a RIGHT-
    anchored window — so `YEAR REDEFINES DATE-FULL` (9(8), offset 0,
    length 4) read the LAST 4 digits of 20241231 (1231) instead of the
    first (2024). The window is now [offset, offset+length) digits from
    the left of a total_len-digit field, i.e.
      p = total_len - offset - length   (digits right of the window)
      value = (n / 10^p) mod 10^length *)
let pow10 k = int_of_float (10.0 ** float_of_int k)

let generate_numeric_extraction base_term total_len offset length =
  (* value = (n / 10^p) mod 10^length, with p = digits right of the
     window. When the window starts at the left edge the mod is
     redundant (n / 10^p keeps exactly the window). When it also ends
     at the right edge the division is redundant too. A negative p
     (window overruns the base) clamps to the whole field. *)
  let right_digits = total_len - offset - length in
  if offset <= 0 && right_digits <= 0 then
    (* window covers the whole field *)
    base_term
  else if offset <= 0 then
    let k_div = fresh_cont "div_cont" in
    let div_result = fresh_var "div_res" in
    TLetCont (
      k_div, [div_result],
      TVar div_result,
      TPrimApp (PDiv, [base_term; mk_value (VInt (pow10 right_digits))],
        k_div))
  else
    let p = max 0 right_digits in
    let divisor = pow10 p in
    let modulus = pow10 length in
    let k_div = fresh_cont "div_cont" in
    let k_quot = fresh_cont "quot_cont" in
    let k_mul = fresh_cont "mul_cont" in
    let k_sub = fresh_cont "sub_cont" in
    let div_result = fresh_var "div_res" in
    let quot_result = fresh_var "quot_res" in
    let mul_result = fresh_var "mul_res" in
    let mod_result = fresh_var "mod_result" in
    (* shifted = n / 10^p;
       mod     = shifted - (shifted / 10^len) * 10^len
       — mod by subtraction, each intermediate bound exactly once per
       expansion (reg_C2). *)
    TLetCont (
      k_div, [div_result],
      TLetCont (
        k_quot, [quot_result],
        TLetCont (
          k_mul, [mul_result],
          TLetCont (
            k_sub, [mod_result],
            TVar mod_result,
            TPrimApp (PSub, [TVar div_result; TVar mul_result], k_sub)),
          TPrimApp (PMul, [TVar quot_result; mk_value (VInt modulus)],
            k_mul)),
        TPrimApp (PDiv, [TVar div_result; mk_value (VInt modulus)], k_quot)),
      TPrimApp (PDiv, [base_term; mk_value (VInt divisor)], k_div))

(** Total display width of a REDEFINES base field: from its PIC, or —
    when the base has no PIC (unknown group layout) — the minimal
    layout that keeps the authored window flush right. *)
let redefines_base_total_len (info : Redefines_types.redefines_info) =
  match info.base_pic with
  | Some pic -> Redefines_utils.pic_length pic
  | None -> info.offset + info.length

(** Look up the PIC string for a top-level identifier across the
    WORKING-STORAGE and LINKAGE entries. Returns [None] when the
    identifier is a group with no PIC clause or not found at all.

    Defined ahead of the [let rec] chain because [OpFunctionCall]
    consults it to decide whether to PUnBData- or PUnIData-unwrap
    a LINKAGE leaf field before passing it to a native primop. *)
let find_pic ctx name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii name in
  let rec scan entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name -> d.picture
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None
    ) entries
  in
  match scan ctx.working_storage_entries with
  | Some _ as p -> p
  | None ->
      List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records

(** Shared array-element unwrap decision for typed builtin positions
    (R3: DEBT-CBL-DATA-ARRAY-BUILTIN-ARGS). Returns [Some primop]
    exactly when [op] reads an OCCURS element
    ([OpArrayAccess]/[OpQualifiedArray]) — separating "is this operand
    an array element" from "which PIC does it have" — and [None] for
    anything else. The primop is the declared element PIC's
    ([PUnBData] for PIC X/A, [PUnIData] otherwise), INCLUDING a
    missing PIC (USAGE INTEGER arrays, PIC-less USAGE DATA arrays):
    every array is a [List Data], so an element read yields Data and
    must be unwrapped, and [None] PIC falls back to integer — exactly
    [prepare_native_args]' decision. Both [prepare_native_args] and
    [unwrap_array_arg_by_pic] call this so they cannot drift apart. *)
let array_elem_unwrap_primop ctx op =
  let elem_pic =
    match op with
    | OpArrayAccess (arr, _) -> Some (find_pic ctx arr)
    | OpQualifiedArray (field, _, _) -> Some (find_pic ctx field)
    | _ -> None
  in
  match elem_pic with
  | None -> None
  | Some (Some pic)
    when String.contains pic 'X' || String.contains pic 'A' ->
      Some PUnBData
  | Some _ -> Some PUnIData

(** M2: full description lookup, working-storage first (MOVE
    destinations usually live there). *)
let find_data_desc ctx name =
  let same n = String.uppercase_ascii n = String.uppercase_ascii name in
  let rec scan entries =
    List.find_map (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d when same d.name -> Some d
      | DataDescription d -> scan d.subordinates
      | ConditionName _ -> None
    ) entries
  in
  match scan ctx.working_storage_entries with
  | Some _ as found -> found
  | None ->
      List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records

(** Lane 37 round 6 (R3 F2, controller decision 3): the declaration
    that owns the winning [<record>_q_<field>] binding — the LAST
    same-named descendant in pre-order, at any depth, or [None].
    [Transform_perf.build_var_init_list] emits the qualified binding
    for EVERY nested same-named subordinate (the qualifier stays the
    outermost record) and the last emission shadows, so a nested
    [10 N] under [05 MID] beats the direct [05 N]; the read sees the
    nested declaration. (COBOL would reject the ambiguous reference;
    the controller keeps that error on the backlog — here we keep
    base behavior by describing what the lowering reads.) *)
let find_winning_qualified_member group_desc field =
  let rec scan entries best =
    List.fold_left
      (fun best entry ->
        match entry.node with
        | DataDescription s ->
            let best =
              if same_ident s.name field then Some s else best
            in
            scan s.subordinates best
        | ConditionName _ -> best)
      best entries
  in
  scan group_desc.subordinates None

(** Lane 37 round 5 (controller decision, ONE resolution): the single
    WORKING-STORAGE read resolution shared by the lowering
    ([transform_identifier]/[transform_operand]) and the lane-37
    classifiers, so the two can no longer drift apart. Each case says
    WHICH binding a read uses, in exactly the order
    [transform_identifier] consults:

    - [WsLocal v]: bound by a flow-local override
      ([ctx.local_overrides], same case-sensitive assoc); the read is
      [v].
    - [WsAlias]: [id] is in [ctx.redefines] — direct REDEFINES
      clauses AND subordinates of REDEFINES groups (the same
      [build_full_redefines_map] assoc [transform_identifier]
      consults). The read extracts from the base with [info]'s
      window ([generate_numeric_extraction]): [alias] is the alias's
      own declaration (the last WS description with that name, for
      width/usage rules), [base_name]/[info] the window. A whole
      window ([whole]) reads the base binding itself; a partial
      window computes over it — an integer over an integer base, the
      base fault over a byte base (never a new refusal).
    - [WsScriptParam name]: a SCRIPT-PARAMETERS binder (the parse
      refuses collisions with WS/LINKAGE names).
    - [WsLinkage result]: a LINKAGE field access built from [result].
    - [WsBare desc]: the bare WS variable. [desc] is the LAST WS
      description with that name in document (pre-order) order — the
      same order [Transform_perf.build_var_init_list] binds, whose
      last binding shadows: the read sees the last declaration.
      [None] when no WS item carries the name.
    - [WsQualified (record, desc)]: the [record_q_field] binding for
      single-level [field OF record] when a TOP-LEVEL WS entry
      [record] has a subordinate [field] — exactly the binding
      [transform_operand] reads with NO redefines extraction.
      [desc] is the declaration that owns the winning binding (round
      6: the pre-order-last same-named descendant at any depth, since
      every such declaration emits the binding and the last emission
      shadows). [record] is the last top-level entry with such a
      subordinate.
    - [WsFaultFieldNotFound]/[WsFaultUnresolved]: the DEF-B-12 / C-1
      located faults [transform_operand] raises when the record names
      linkage storage without the field.
    - [WsUndeclared]: denoted nowhere; the lowering binds the bare
      spelling and reads it back identically.

    Multi-level qualification ([field OF a OF b]) has no qualified
    binding: the lowering reads the bare name (pre-existing defect,
    controller backlog), so the resolver answers the bare
    resolution — the classifier then classifies what the lowering
    reads. *)
type ws_read =
  | WsLocal of var
  | WsScriptParam of string
  | WsLinkage of Field_resolver.resolution_result
  | WsBare of data_description option
  | WsQualified of string * data_description
  | WsAlias of {
      alias : data_description option;
      base_name : string;
      info : Redefines_types.redefines_info;
      whole : bool;
    }
  | WsFaultFieldNotFound of string
  | WsFaultUnresolved of string
  | WsUndeclared

(** True iff a REDEFINES window covers its whole base — the same
    condition [generate_numeric_extraction] uses to return the base
    term itself. *)
let redefines_window_is_whole (info : Redefines_types.redefines_info) =
  let total = redefines_base_total_len info in
  info.offset <= 0 && total - info.offset - info.length <= 0

(** The LAST WS description named [name] in document (pre-order)
    order: the declaration whose binding [build_var_init_list]'s
    shadowing leaves visible to a bare read. *)
let last_ws_desc ctx name =
  let rec scan entries best =
    List.fold_left
      (fun best entry ->
        match entry.node with
        | DataDescription d ->
            let best =
              if same_ident d.name name then Some d else best
            in
            scan d.subordinates best
        | ConditionName _ -> best)
      best entries
  in
  scan ctx.working_storage_entries None

(** ONE resolution for bare names, in [transform_identifier]'s
    order: value overrides, [ctx.redefines] (direct aliases and
    REDEFINES-group subordinates alike), SCRIPT-PARAMETERS binders,
    LINKAGE fields, WS bindings. *)
let resolve_ws_name ctx id =
  match List.assoc_opt id ctx.local_overrides with
  | Some v -> WsLocal v
  | None -> (
      match List.assoc_opt id ctx.redefines with
      | Some (_base_field, info) ->
          WsAlias
            {
              alias = last_ws_desc ctx id;
              base_name = info.Redefines_types.base_field;
              info;
              whole = redefines_window_is_whole info;
            }
      | None -> (
          match
            List.find_opt
              (fun (name, _) -> same_ident name id)
              ctx.script_params
          with
          | Some (name, _loc) -> WsScriptParam name
          | None -> (
              match
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records
                  ctx.linkage_param_names id
              with
              | Some result -> WsLinkage result
              | None -> (
                  match last_ws_desc ctx id with
                  | Some _ as desc -> WsBare desc
                  | None -> WsUndeclared))))

(** ONE resolution for single-level [field OF record]: LINKAGE first,
    then the qualified binding exactly when a top-level WS [record]
    has a subordinate [field] (the binding the lowering reads —
    [desc] is the winning declaration, round 6), then the DEF-B-12 /
    C-1 faults, else the bare fallback ([transform_identifier
    field]). *)
let resolve_ws_qualified ctx field record =
  match
    Field_resolver.resolve_qualified_field ctx.linkage_records
      ctx.linkage_param_names field [ record ]
  with
  | Some result -> WsLinkage result
  | None -> (
      let hit =
        List.fold_left
          (fun best entry ->
            match entry.node with
            | DataDescription d when same_ident d.name record -> (
                match find_winning_qualified_member d field with
                | Some _ as member -> Some (d.name, member)
                | None -> best)
            | _ -> best)
          None ctx.working_storage_entries
      in
      match hit with
      | Some (record_name, Some member) ->
          WsQualified (record_name, member)
      | Some (_, None) | None -> (
          if
            Field_resolver.base_record_exists ctx.linkage_records
              ctx.linkage_param_names record
          then WsFaultFieldNotFound (field ^ " OF " ^ record)
          else if
            Field_resolver.linkage_name_exists ctx.linkage_records
              ctx.linkage_param_names record
          then WsFaultUnresolved (field ^ " OF " ^ record)
          else resolve_ws_name ctx field))

(** ONE resolution for [field OF r1 OF ...]: LINKAGE first, then the
    linkage-guard fault, else the bare fallback — the lowering emits
    no qualified binding for multi-level qualification, so neither
    does the resolver. *)
let resolve_ws_multi ctx field records =
  match
    Field_resolver.resolve_qualified_field ctx.linkage_records
      ctx.linkage_param_names field records
  with
  | Some result -> WsLinkage result
  | None ->
      if
        List.exists
          (Field_resolver.linkage_name_exists ctx.linkage_records
             ctx.linkage_param_names)
          records
        && Field_resolver.linkage_name_exists ctx.linkage_records
             ctx.linkage_param_names field
      then WsFaultUnresolved (field ^ " OF " ^ String.concat " OF " records)
      else resolve_ws_name ctx field

(** ONE resolution for a STRING/UNSTRING/LENGTH OF operand:
    [resolve_ws_name] for bare names, the qualified resolvers above
    otherwise. Non-identifier operands keep today's path
    ([WsUndeclared]). *)
let resolve_ws_operand ctx op =
  match op with
  | OpIdentifier id -> resolve_ws_name ctx id
  | OpQualified (field, record) -> resolve_ws_qualified ctx field record
  | OpQualifiedMulti (field, records) -> resolve_ws_multi ctx field records
  | _ -> WsUndeclared

(** Lane 37 round 4 (controller decision 3): true iff [desc]'s bound
    value is a UPLC integer — an exact mirror of
    [Transform_perf.scalar_default]'s integer-vs-bytes decision
    (Binary/Data usage binds bytes; a literal or LOW-VALUES value
    binds bytes; any other VALUE binds an integer; otherwise a
    numeric picture binds integer zero and anything else binds empty
    bytes). Byte-backed-ness is its negation. *)
let ws_desc_binds_integer (desc : data_description) =
  (match desc.usage with Some (Binary | Data) -> false | _ -> true)
  && (match desc.value with
      | Some (OpLiteral _) -> false
      | Some (OpIdentifier id) -> (
          match String.uppercase_ascii id with
          | "LOW-VALUE" | "LOW-VALUES" -> false
          | _ -> true)
      | Some _ -> true
      | None -> (
          match desc.picture with
          | Some pic when String.contains pic '9' -> true
          | _ -> false))

(** Lane 37 round 7 (review R4 F4, controller decision 4): true iff
    [desc] has subordinate DATA items — a level-88 condition-name
    child never makes an item a group. [ConditionName] entries are
    never data children; a [DataDescription] child at level 88 (never
    produced by the parser today, guarded like the MOVE-destination
    check in [Transform]) is not one either. Every group-ness
    predicate on the lane-37 paths uses this (STRING/UNSTRING/LENGTH
    OF shapes, CBL-63/CBL-64/65 slots), so an 88 child keeps the
    item elementary. *)
let has_data_children (desc : data_description) =
  List.exists
    (fun (entry : data_entry node) ->
      match entry.node with
      | DataDescription d -> d.level <> Level88
      | ConditionName _ -> false)
    desc.subordinates

(** Transform an identifier that might be a field access or REDEFINES.

    Resolution order:
    1. {!Transform_context.context.local_overrides} — loop accumulators
       and other transform-local bindings that must shadow LINKAGE
       fields with the same COBOL name.
    2. REDEFINES — generate a substring/extraction over the base field.
    3. LINKAGE hierarchical field resolution.
    4. [ctx.vars] / raw identifier fallback. *)
(** {2 MC per-purpose gate on the ScriptInfo identity names (R3 minting wave)}

    The V3 preamble binds each purpose's ScriptInfo identity name —
    [generate_v3_preamble]'s [with_scriptinfo] arms: CURRENT-POLICY-ID
    under Minting, CURRENT-SPENDING-UTXO under Spending,
    CURRENT-STAKE-CRED under Rewarding, CURRENT-CERTIFICATE /
    CURRENT-CERT-INDEX under Certifying, CURRENT-VOTER under Voting,
    CURRENT-PROPOSAL / CURRENT-PROPOSAL-INDEX under Proposing. The
    declared purpose decides which of the names exist.

    A bare reference to a name another purpose owns used to fall
    through [lookup_var]'s identity fallback into a free CPS variable
    and die in the backend as "[BE-CPS-WF] Free variable in CPS
    (compiler bug)" — fail-closed, but a diagnostic that told the user
    the program was fine and the compiler broken. The gate refuses the
    spelling at the identifier itself, located at the referencing
    statement and naming the owning purpose — the same law the CALL
    layer enforces for reward-credential (xr_require_rewarding) and the
    I-C own-identity forms (ic_require_own_identity_purpose): identity
    is context-derived only (FAM-2), and a wrong-purpose identity read
    is a compile-time located reject, never a substitution. *)

let purpose_spelling = function
  | Spending -> "SPENDING"
  | Minting -> "MINTING"
  | Certifying -> "CERTIFYING"
  | Rewarding -> "REWARDING"
  | Voting -> "VOTING"
  | Proposing -> "PROPOSING"

(* Title-case owner spelling in the parenthetical, matching the
   xr_require_rewarding diagnostic convention ("… exists only in
   Rewarding ScriptInfo"). *)
let purpose_spelling_title = function
  | Spending -> "Spending"
  | Minting -> "Minting"
  | Certifying -> "Certifying"
  | Rewarding -> "Rewarding"
  | Voting -> "Voting"
  | Proposing -> "Proposing"

(* Canonical spelling (the preamble binds these uppercased), owning
   purpose, and the short description the diagnostic carries. *)
let scriptinfo_name_purposes : (string * script_purpose * string) list =
  [ ("CURRENT-POLICY-ID", Minting, "policy id");
    ("CURRENT-SPENDING-UTXO", Spending, "spent UTXO reference");
    ("CURRENT-STAKE-CRED", Rewarding, "stake credential");
    ("CURRENT-CERTIFICATE", Certifying, "governed certificate");
    ("CURRENT-CERT-INDEX", Certifying, "certificate index");
    ("CURRENT-VOTER", Voting, "voter");
    ("CURRENT-PROPOSAL", Proposing, "governance proposal");
    ("CURRENT-PROPOSAL-INDEX", Proposing, "proposal index"); ]

let require_scriptinfo_name_purpose ctx id =
  let want = String.uppercase_ascii id in
  match
    List.find_map
      (fun (name, owner, desc) ->
         if want = name then Some (owner, desc) else None)
      scriptinfo_name_purposes
  with
  | None -> ()
  | Some (owner, desc) -> (
      match ctx.script_purpose with
      | Named _ when owner = lowering_purpose ctx -> ()
      | Named _ ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); %s ScriptInfo carries no %s"
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)
               (purpose_spelling (lowering_purpose ctx))
               desc)
      | No_context when is_r1 ctx ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s is a purpose-specific ScriptInfo name, but this program \
                declares no SCRIPT-PURPOSE and no LINKAGE context (R1), so \
                it cannot read the script info."
               want)
      | No_context when owner = Spending -> ()
      | No_context ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); Spending ScriptInfo carries no %s"
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)
               desc)
      | Any_purpose when ctx.in_scriptinfo_match -> ()
      | Any_purpose ->
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s requires SCRIPT-PURPOSE. %s. (the %s exists only in %s \
                ScriptInfo); under SCRIPT-PURPOSE. ANY. a purpose-specific \
                name is allowed only inside an EVALUATE MATCHING \
                <script-info item> WHEN CONSTR arm."
               want (purpose_spelling owner) desc
               (purpose_spelling_title owner)))

(** M2 R1: names an R1 program (no paragraph, no LINKAGE context)
    may still read: working-storage items (any nesting), condition
    names, transform-local bindings, SELECT constants, and paragraph
    names. Anything else is a ledger read (or a typo for one) and
    fails closed with a located error instead of a backend free
    variable. *)
let r1_known_names ctx =
  let names = Hashtbl.create 64 in
  let add name = Hashtbl.replace names (String.uppercase_ascii name) () in
  let rec walk_entries entries =
    List.iter
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            add desc.name;
            walk_entries desc.subordinates
        | ConditionName cn -> add cn.cn_name)
      entries
  in
  walk_entries ctx.working_storage_entries;
  List.iter (fun (name, _) -> add name) ctx.condition_values;
  List.iter (fun (name, _) -> add name) ctx.local_overrides;
  List.iter (fun (name, _) -> add name) ctx.redefines;
  List.iter (fun (name, _) -> add name) ctx.vars;
  List.iter add ctx.select_utxo_names;
  List.iter add ctx.select_script_names;
  List.iter add ctx.paragraph_names;
  names

(** M2 R1: undeclared names that spell the canonical LINKAGE shape.
    Statement-bound locals such as SEARCH indexes are never declared
    as data items, so the gate below must not fire on every unknown
    name — only on these ledger spellings. *)
let r1_ledger_shaped_name id =
  let want = String.uppercase_ascii id in
  want = "TX-INFO" || want = "TXINFO" || want = "REDEEMER"
  || want = "SCRIPT-INFO" || want = "SCRIPT-CONTEXT"
  || String.ends_with ~suffix:"-INFO" want
  (* C-5: the raw argument is the lambda parameter [ctx], and the
     preamble binds its pieces under [v3...] names. With no purpose
     there is no context, so a declared item is the only way to own
     these names. *)
  || want = "CTX" || String.starts_with ~prefix:"V3" want

(** M2 R1: a resolved LINKAGE read under R1 is a located error. *)
let r1_reject_linkage_read ctx what =
  if is_r1 ctx then
    Error.raise_located !Utils.current_stmt_loc
      (Printf.sprintf
         "%s is a LINKAGE field, but this program declares no \
          SCRIPT-PURPOSE and no LINKAGE context (R1), so it cannot read \
          the ledger."
         what)

(** C-1: a qualified LINKAGE name that cannot resolve is a located
    error, never a read of some other declaration. *)
let qualification_unresolved what =
  Error.raise_located !Utils.current_stmt_loc
    (Printf.sprintf
       "Field not found in linkage records: %s (no declaration of the \
        field has the qualifying LINKAGE item(s) as ancestors)"
       what)

(** The same refusal for a name that resolves to a LINKAGE record: the
    typed [FieldNotFound] (pinned by reg_WOB_hygiene) with the source
    position appended, so the diagnostic is located. *)
let field_not_found_located what =
  let where =
    match !Utils.current_stmt_loc with
    | Some (loc : Cabol_common.Ast.loc) ->
        Printf.sprintf " (at %s:%d:%d)" loc.filename loc.line_start
          loc.col_start
    | None -> ""
  in
  Error.raise (FieldNotFound (what ^ where))

let rec transform_identifier ctx id =
  require_scriptinfo_name_purpose ctx id;
  (* Lane 37 round 5: the binding comes from the ONE shared WS
     resolution ([resolve_ws_name]), whose order is this function's
     historical order (local overrides, REDEFINES, SCRIPT-PARAMETERS
     binders, LINKAGE fields, WS bindings). *)
  match resolve_ws_name ctx id with
  | WsLocal local -> mk_var local
  | WsAlias { base_name; info; _ } ->
      let base_term = transform_identifier ctx base_name in
      generate_numeric_extraction base_term
        (redefines_base_total_len info)
        info.offset info.length
  | WsScriptParam name ->
      (* SCRIPT-PARAMETERS binders (CBL-41): the reference IS the
         leading lambda binder — its raw Plutus Data value was applied
         at compile time from the deployment sidecar (SUB-PARAM-1), so
         there is no ctx path to select. Resolution is case-insensitive
         to the declared binder name; the parse refuses any collision
         with LINKAGE/WS names, so this branch cannot shadow field
         resolution of an existing form. *)
      mk_var name
  | WsLinkage result ->
      r1_reject_linkage_read ctx id;
      field_access_from_result ctx result
  | WsBare _ | WsUndeclared ->
      if is_r1 ctx && r1_ledger_shaped_name id
         && not (Hashtbl.mem (r1_known_names ctx) (String.uppercase_ascii id))
      then
        Error.raise_located !Utils.current_stmt_loc
          (Printf.sprintf
             "%s is not declared, and this program declares no \
              SCRIPT-PURPOSE and no LINKAGE context (R1), so it cannot \
              read the ledger (transaction, redeemer or script info)."
             id);
      mk_var (lookup_var ctx id)
  | WsQualified _ | WsFaultFieldNotFound _ | WsFaultUnresolved _ ->
      (* Unreachable: a bare name never resolves qualified or faulty. *)
      mk_var (lookup_var ctx id)


(** Transform operand to CPS term *)
and transform_operand ctx = function
  | OpIdentifier id -> transform_identifier ctx id
  | OpLiteral s ->
      (* CABOL alphanumeric literals ("hello", etc.) map to UPLC
         bytestrings. STRING / UNSTRING and other byte-oriented
         operations expect a bytestring on the operand side, and the
         legacy VString path was the source of "Expected bytestring
         constant" type mismatches at runtime. *)
      mk_value (VByteString (Bytes.of_string s))
  | OpInteger n -> mk_value (VInt n)
  | OpBool b -> mk_value (VBool b)
  | OpArrayAccess (arr, indices) -> (
      (* MAP-OF dispatch (#163): if [arr] was declared with a
         MAP-OF KEY-TYPE TO VALUE-TYPE clause, the parenthesised
         indices are a KEY lookup, not OCCURS positional access.
         Emit a fix-combinator walker that scans the map's
         entries, returning the matching value (or runtime error
         on a missing key). Key lifting and value unwrap are
         driven by the declared key/value types. *)
      match List.assoc_opt arr ctx.map_fields with
      | Some md ->
          let key_op = match indices with
            | [k] -> k
            | _ ->
                Error.raise (UnsupportedPattern
                  "MAP-OF lookup currently requires exactly one \
                   key argument")
          in
          let map_term = transform_identifier ctx arr in
          let raw_key  = transform_operand ctx key_op in
          (* Lift the key operand to Data. Skip the lift if the
             operand is already-Data (LINKAGE field, CURRENT-*,
             data-bound name); the same already_data check used by
             lift_operand_to_data, repeated here because that
             function is defined later in this file and the let-rec
             chain doesn't include it. *)
          let key_already_data =
            match key_op with
            | Cabol_common.Ast.OpIdentifier id ->
                id = "CURRENT-POLICY-ID"
                || id = "CURRENT-SPENDING-UTXO"
                || id = "CURRENT-CERTIFICATE"
                || id = "CURRENT-STAKE-CRED"
                || id = "CURRENT-VOTER"
                || id = "CURRENT-PROPOSAL"
                || Utils.is_data_bound id
                || List.mem id ctx.select_utxo_names
                || List.mem id ctx.select_script_names
                || List.mem id ctx.linkage_param_names
                || Field_resolver.find_field_hierarchical
                     ctx.linkage_records ctx.linkage_param_names id <> None
                   && not (is_value_override ctx id)
            | Cabol_common.Ast.OpQualified (field, record) ->
                Field_resolver.resolve_qualified_field
                  ctx.linkage_records ctx.linkage_param_names field [record]
                <> None
            | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
                Field_resolver.resolve_qualified_field
                  ctx.linkage_records ctx.linkage_param_names field records
                <> None
            | Cabol_common.Ast.OpArrayAccess _ -> true
            | _ -> false
          in
          let key_data =
            if key_already_data then raw_key
            else
              let lift_op = match md.key_type with
                | MapBytestring -> PBData
                | MapInteger -> PIData
                | MapData -> PBData  (* unreachable for well-typed *)
              in
              let lifted = fresh_var "mapk" in
              bind_primop lift_op [raw_key] lifted (TVar lifted)
          in
          let walker_fn = fresh_var "map_walker" in
          let entries_var = fresh_var "map_entries" in
          let lst_param = fresh_var "mw_lst" in
          let key_param = fresh_var "mw_key" in
          let k_null = fresh_cont "mw_null" in
          let null_result = fresh_var "mw_null_r" in
          let k_head = fresh_cont "mw_head" in
          let k_eq   = fresh_cont "mw_eq"   in
          let k_tail = fresh_cont "mw_tail" in
          let k_kdata = fresh_cont "mw_kd" in
          let k_vdata = fresh_cont "mw_vd" in
          let is_null = fresh_var "mw_isnull" in
          let head_val = fresh_var "mw_head" in
          let entry_k = fresh_var "mw_ek" in
          let entry_v = fresh_var "mw_ev" in
          let is_eq = fresh_var "mw_iseq" in
          let tail_val = fresh_var "mw_tail" in
          (* DEF-B-09: freshen the self binder and the zero constant
             binder — literal names are capturable by user variables. *)
          let self_v = fresh_var "self" in
          let zero_v = fresh_var "zero" in
          let check_body =
            TLetCont (k_null, [null_result], TVar null_result,
              TLet (is_null, TPrimApp (PListLength, [TVar lst_param], k_null),
                TIf (
                  TLet (zero_v, mk_value (VInt 0),
                    TPrimApp (PEq, [TVar is_null; TVar zero_v], k_null)),
                  TError "MAP key not found",
                  TLetCont (k_head, [head_val],
                    TLetCont (k_kdata, [entry_k],
                      TLetCont (k_eq, [is_eq],
                        TIf (TVar is_eq,
                          TLetCont (k_vdata, [entry_v],
                            TVar entry_v,
                            TPrimApp (PSndPair, [TVar head_val], k_vdata)),
                          TLetCont (k_tail, [tail_val],
                            TApp (TVar walker_fn,
                              [TVar tail_val; TVar key_param]),
                            TPrimApp (PTailList, [TVar lst_param], k_tail))),
                        TPrimApp (PEqualsData,
                          [TVar entry_k; TVar key_param], k_eq)),
                      TPrimApp (PFstPair, [TVar head_val], k_kdata)),
                    TPrimApp (PHeadList, [TVar lst_param], k_head)))))
          in
          let walker_fix =
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                TVar self_v;
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar lst_param;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar key_param;
                    TLet (walker_fn, TVar self_v, check_body)])])])])
          in
          (* The walker returns the matching SndPair as raw Data.
             Consumers (CondCompare, COMPUTE, MOVE) already apply
             the right unwrap via is_linkage_field_expr — which
             returns true for any AEOperand(OpArrayAccess) and
             routes through maybe_unwrap_int / maybe_unwrap_bs.
             Trying to unwrap here too would double-unwrap. *)
          let _ = md.value_type in
          bind_primop PUnMapData [map_term] entries_var (
            TLet (walker_fn, walker_fix,
              TApp (TApp (TVar walker_fn, [TVar entries_var]),
                            [key_data])))
      | None ->
      match Field_resolver.find_occurs_parent
              ctx.linkage_records ctx.linkage_param_names arr with
      | Some occurs_info ->
          (* Sub-field of OCCURS group: split access at group boundary.
             1. Access the group (single-level TSelect via codegen FIELD-INDEX)
             2. Index the list (OCCURS array access with COBOL 1-based indexing)
             3. Destructure element to extract sub-field (UnConstrData chain,
                or UnMapData for Map-typed groups like MINT). *)
          let group_term =
            field_access_from_result ctx occurs_info.group_result in
          let sub_pos = occurs_info.sub_field_position in
          (* The group's COBOL name lives at the end of field_path. *)
          let group_name =
            let path = occurs_info.group_result.field_path in
            match List.rev path with
            | last :: _ -> last
            | [] -> arr
          in
          let shape = classify_occurs_group ctx group_name in
          (* Walk through [cobol_idx] tail-list applications, then yield
             the head element to the [on_head] continuation. *)
          let walk_to_head cobol_idx list_term on_head =
            let rec apply_tails n term =
              if n <= 0 then
                let k = fresh_cont "head" in
                let elem = fresh_var "elem" in
                TLetCont (k, [elem], on_head elem,
                  TPrimApp (PHeadList, [term], k))
              else
                let k = fresh_cont "tail" in
                let tail_result = fresh_var "tail" in
                TLetCont (k, [tail_result],
                  apply_tails (n - 1) (TVar tail_result),
                  TPrimApp (PTailList, [term], k))
            in
            apply_tails cobol_idx list_term
          in
          (* Destructure an OCCURS-list element via UnConstrData →
             SndPair → access at [sub_pos]. *)
          let constr_subfield elem =
            let pair_var = fresh_var "epair" in
            let fields_var = fresh_var "efields" in
            let result_var = fresh_var "subfield" in
            bind_primop PUnConstrData [TVar elem] pair_var
              (bind_primop PSndPair [TVar pair_var] fields_var
                (let rec access_at list_v pos result body =
                   if pos = 0 then
                     bind_primop PHeadList [TVar list_v] result body
                   else
                     let tl = fresh_var "tl" in
                     bind_primop PTailList [TVar list_v] tl
                       (access_at tl (pos - 1) result body)
                 in
                 access_at fields_var sub_pos result_var (TVar result_var)))
          in
          (* Flat Map K V destructuring. The OCCURS element is a
             Pair Data Data:
               sub_pos 0 = key   = fstPair
               sub_pos 1 = value = sndPair
             For now we only support these two positions. *)
          let map_subfield entry =
            let result_var = fresh_var "mapsub" in
            if sub_pos = 0 then
              bind_primop PFstPair [TVar entry] result_var (TVar result_var)
            else
              bind_primop PSndPair [TVar entry] result_var (TVar result_var)
          in
          (* Nested Map K (Map K' V): the OCCURS group is a 2-level
             flattened (outer_key, inner_key, inner_value) view, e.g.
             MINT = Value = Map CurrencySymbol (Map TokenName Integer):
               sub_pos 0 = outer key (POLICY-ID)
                         = fstPair entry
               sub_pos 1 = inner key (ASSET-NAME)
                         = fstPair (headList (unMapData (sndPair entry)))
               sub_pos 2 = inner value (QUANTITY)
                         = sndPair (headList (unMapData (sndPair entry)))
             Higher [sub_pos] is unsupported and falls through to
             [constr_subfield] for diagnostics. *)
          let nested_map_subfield entry =
            let res = fresh_var "nmapsub" in
            if sub_pos = 0 then
              bind_primop PFstPair [TVar entry] res (TVar res)
            else
              let inner_data = fresh_var "inner_map" in
              let inner_entries = fresh_var "inner_entries" in
              let inner_head = fresh_var "inner_head" in
              bind_primop PSndPair [TVar entry] inner_data
                (bind_primop PUnMapData [TVar inner_data] inner_entries
                  (bind_primop PHeadList [TVar inner_entries] inner_head
                    (let pick =
                       if sub_pos = 1 then PFstPair
                       else PSndPair
                     in
                     bind_primop pick [TVar inner_head] res (TVar res))))
          in
          (* Pick the per-element destructuring strategy based on the
             group's shape. *)
          let destructure_element elem =
            match shape with
            | OccursList -> constr_subfield elem
            | OccursMap -> map_subfield elem
            | OccursMap2 -> nested_map_subfield elem
          in
          (* For Map groups the outer list to index over is the entries
             of [unMapData group]; for Constr-list groups it's the
             group term itself. Wrap [list_term] so the apply_tails
             walk reaches the right element source. *)
          let wrap_list_source list_term k =
            match shape with
            | OccursList ->
                (* DEF-B-04: the group access chain yields the OCCURS
                   list as Plutus [List Data] (a datum field or txInfo
                   field); headList/tailList need the UPLC list, so
                   unwrap once here — same convention as the flat-array
                   path's PUnListData wrap for LINKAGE arrays. *)
                let entries = fresh_var "grp_unlist" in
                bind_primop PUnListData [list_term] entries (k (TVar entries))
            | OccursMap | OccursMap2 ->
                let entries = fresh_var "mentries" in
                bind_primop PUnMapData [list_term] entries (k (TVar entries))
          in
          let generate_indexed_subfield list_term idx =
            wrap_list_source list_term (fun source ->
              match idx with
              | OpInteger n ->
                  if n < 1 then
                    Error.raise (UnsupportedPattern
                      (Printf.sprintf
                         "OCCURS-group subfield index %d is not 1-based" n));
                  (* COBOL 1-based → 0-based: subtract 1 *)
                  walk_to_head (n - 1) source destructure_element
              | _ ->
                  (* DEF-B-04 / D-7: dynamic COBOL 1-based index. This
                     path used to fall back to the head element silently.
                     Emit the same fix-combinator walker the flat-array
                     path uses: walk the list while decrementing a
                     0-based counter, destructuring the head element when
                     the counter reaches 0. Same overrun contract as the
                     flat path — headList/tailList on an exhausted list
                     fault at runtime. *)
                  let idx_term = transform_operand ctx idx in
                  (* A LINKAGE index operand arrives as Data [I n]; the
                     walker's counter math needs the raw integer. *)
                  let idx_is_data =
                    match idx with
                    | OpIdentifier id ->
                        (not (List.mem_assoc id ctx.local_overrides))
                        && Field_resolver.find_field_hierarchical
                             ctx.linkage_records ctx.linkage_param_names id
                           <> None
                    | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
                    | OpArrayAccess _ -> true
                    | OpLiteral _ | OpInteger _ | OpBool _
                    | OpFunctionCall _ -> false
                  in
                  let bind_idx body =
                    if idx_is_data then
                      let raw = fresh_var "fnd_idxraw" in
                      let unwrapped = fresh_var "fnd_idxint" in
                      TLet (raw, idx_term,
                        bind_primop PUnIData [TVar raw] unwrapped
                          (body (TVar unwrapped)))
                    else body idx_term
                  in
                  let find_fn = fresh_var "grp_find" in
                  let self = fresh_var "self" in
                  let lst_param = fresh_var "fnd_lst" in
                  let idx_param = fresh_var "fnd_idx" in
                  let zero_check = fresh_var "fnd_iz" in
                  let tail_var = fresh_var "fnd_t" in
                  let dec_var = fresh_var "fnd_dec" in
                  let one_var = fresh_var "fnd_one" in
                  let head_var = fresh_var "fnd_h" in
                  let zero_v = fresh_var "zero" in
                  let zero_branch =
                    bind_primop PHeadList [TVar lst_param] head_var
                      (destructure_element head_var)
                  in
                  let recurse_branch =
                    bind_primop PTailList [TVar lst_param] tail_var
                      (TLet (one_var, mk_value (VInt 1),
                        bind_primop PSub [TVar idx_param; TVar one_var]
                          dec_var
                          (TApp (TVar self, [TVar tail_var; TVar dec_var]))))
                  in
                  let body_term =
                    TLet (zero_v, mk_value (VInt 0),
                      let k_eq = fresh_cont "fnd_iz" in
                      TLetCont (k_eq, [zero_check],
                        TIf (TVar zero_check, zero_branch, recurse_branch),
                        TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
                  in
                  let zero_based_idx = fresh_var "fnd_zi" in
                  let cobol_one = fresh_var "fnd_cobol_one" in
                  bind_idx (fun idx_term ->
                    TLet (find_fn,
                      TApp (mk_value (VBuiltin "fix"), [
                        TApp (mk_value (VBuiltin "lambda"), [
                          TVar self;
                          TApp (mk_value (VBuiltin "lambda"), [
                            TVar lst_param;
                            TApp (mk_value (VBuiltin "lambda"), [
                              TVar idx_param;
                              body_term])])])]),
                      TLet (cobol_one, mk_value (VInt 1),
                        let k_sub = fresh_cont "fnd_zi" in
                        TLetCont (k_sub, [zero_based_idx],
                          TApp (TApp (TVar find_fn, [source]),
                            [TVar zero_based_idx]),
                          TPrimApp (PSub, [idx_term; TVar cobol_one],
                            k_sub))))))
          in
          (match indices with
           | [idx] -> generate_indexed_subfield group_term idx
           | _ ->
               List.fold_left
                 (fun acc_term idx -> generate_indexed_subfield acc_term idx)
                 group_term indices)
      | None ->
          (* Not inside an OCCURS group: flat-array element access.
             COBOL arr(N) is 1-based, mapping to UPLC list index N-1.
             The OCCURS-subfield path already does this conversion; the
             flat path used to apply N tail-list calls directly, which
             made arr(1) resolve to UPLC index 1. The corresponding
             ListUpdate write path consumes the same N, so this fix
             realigns both read and write to the COBOL convention. *)
          (* For LINKAGE OCCURS leaves (e.g. `05 PKH PIC X(28) OCCURS 3`
             where PKH is itself the OCCURS array, no inner sub-fields)
             [transform_identifier] returns the Data field access chain
             — a Plutus [List Data]. tailList/headList operate on UPLC
             lists, not on Data, so wrap with UnListData first. WS
             arrays are already UPLC List Data via build_data_list_init,
             so the fallback uses the bare term. *)
          let arr_raw = transform_identifier ctx arr in
          let arr_is_linkage =
            Field_resolver.find_field_hierarchical
              ctx.linkage_records ctx.linkage_param_names arr <> None
          in
          let arr_term =
            if arr_is_linkage then
              let unwrapped = fresh_var "arr_unlist" in
              bind_primop PUnListData [arr_raw] unwrapped (TVar unwrapped)
            else
              arr_raw
          in
          let generate_list_access list_term idx =
            match idx with
            | OpInteger n ->
                if n < 1 then
                  Error.raise (UnsupportedPattern
                    (Printf.sprintf
                       "Array index %d is not 1-based" n));
                let cobol_idx = n - 1 in
                let rec apply_tails n term =
                  if n <= 0 then
                    let k = fresh_cont "head" in
                    let result = fresh_var "elem" in
                    TLetCont (k, [result], TVar result,
                      TPrimApp (PHeadList, [term], k))
                  else
                    let k = fresh_cont "tail" in
                    let tail_result = fresh_var "tail" in
                    TLetCont (k, [tail_result],
                      apply_tails (n - 1) (TVar tail_result),
                      TPrimApp (PTailList, [term], k))
                in
                apply_tails cobol_idx list_term
            | _ ->
                (* Dynamic (non-literal) COBOL 1-based index. Mirrors
                   ListUpdate.update_at_dynamic_index: emit a fix that
                   walks the list while decrementing a 0-based counter,
                   returning [headList lst] when the counter reaches 0,
                   otherwise recursing on [tailList lst].

                   The COBOL 1-based → 0-based conversion happens once
                   outside the loop; the recursive body is purely
                   0-indexed. *)
                let idx_term = transform_operand ctx idx in
                (* DEF-B-04: a LINKAGE index operand arrives as Data
                   [I n]; the walker's counter math needs the raw
                   integer (same treatment as the OCCURS-group walker). *)
                let idx_is_data =
                  match idx with
                  | OpIdentifier id ->
                      (not (List.mem_assoc id ctx.local_overrides))
                      && Field_resolver.find_field_hierarchical
                           ctx.linkage_records ctx.linkage_param_names id
                         <> None
                  | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
                  | OpArrayAccess _ -> true
                  | OpLiteral _ | OpInteger _ | OpBool _
                  | OpFunctionCall _ -> false
                in
                let bind_idx body =
                  if idx_is_data then
                    let raw = fresh_var "fnd_idxraw" in
                    let unwrapped = fresh_var "fnd_idxint" in
                    TLet (raw, idx_term,
                      bind_primop PUnIData [TVar raw] unwrapped
                        (body (TVar unwrapped)))
                  else body idx_term
                in
                let find_fn = fresh_var "idx_find" in
                (* DEF-B-09: freshen the self binder. *)
                let self = fresh_var "self" in
                let lst_param = fresh_var "fnd_lst" in
                let idx_param = fresh_var "fnd_idx" in
                let zero_check = fresh_var "fnd_iz" in
                let tail_var = fresh_var "fnd_t" in
                let dec_var = fresh_var "fnd_dec" in
                let one_var = fresh_var "fnd_one" in
                let head_var = fresh_var "fnd_h" in
                let zero_branch =
                  bind_primop PHeadList [TVar lst_param] head_var
                    (TVar head_var)
                in
                let recurse_branch =
                  bind_primop PTailList [TVar lst_param] tail_var
                    (TLet (one_var, mk_value (VInt 1),
                      bind_primop PSub [TVar idx_param; TVar one_var] dec_var
                        (TApp (TApp (TVar self, [TVar tail_var]),
                          [TVar dec_var]))))
                in
                let zero_v = fresh_var "zero" in
                let body_term =
                  TLet (zero_v, mk_value (VInt 0),
                    let k_eq = fresh_cont "fnd_iz" in
                    TLetCont (k_eq, [zero_check],
                      TIf (TVar zero_check, zero_branch, recurse_branch),
                      TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
                in
                let zero_based_idx = fresh_var "fnd_zi" in
                let cobol_one = fresh_var "fnd_cobol_one" in
                bind_idx (fun idx_term ->
                  TLet (find_fn,
                    TApp (mk_value (VBuiltin "fix"), [
                      TApp (mk_value (VBuiltin "lambda"), [
                        TVar self;
                        TApp (mk_value (VBuiltin "lambda"), [
                          TVar lst_param;
                          TApp (mk_value (VBuiltin "lambda"), [
                            TVar idx_param;
                            body_term])])])]),
                    TLet (cobol_one, mk_value (VInt 1),
                      let k_sub = fresh_cont "fnd_zi" in
                      TLetCont (k_sub, [zero_based_idx],
                        TApp (TApp (TVar find_fn, [list_term]),
                          [TVar zero_based_idx]),
                        TPrimApp (PSub, [idx_term; TVar cobol_one],
                          k_sub)))))
          in
          match indices with
          | [idx] -> generate_list_access arr_term idx
          | _ ->
              List.fold_left
                (fun acc_term idx -> generate_list_access acc_term idx)
                arr_term indices)
  | OpQualified (field, record) ->
      (* Lane 37 round 5: the binding comes from the ONE shared WS
         resolution ([resolve_ws_qualified]) — the qualified binding
         when a top-level WS [record] has the direct subordinate
         (read with no redefines extraction), the DEF-B-12 / C-1
         faults, else the bare fallback. *)
      (match resolve_ws_qualified ctx field record with
      | WsLinkage result ->
          r1_reject_linkage_read ctx (field ^ " OF " ^ record);
          field_access_from_result ctx result
      | WsQualified _ ->
          (* Not a LINKAGE field. [record] is a WS group whose
             subordinates include [field]; resolve via the qualified
             binding emitted by [Transform_perf.build_var_init_list],
             which distinguishes same-named subordinates across
             distinct groups. *)
          mk_var (Transform_perf.qualified_field_name record field)
      | WsFaultFieldNotFound what ->
          (* DEF-B-12: the record exists but has no such field — a
             located diagnostic instead of a confusing downstream
             free-variable failure. *)
          field_not_found_located what
      | WsFaultUnresolved what ->
          (* C-1: [record] is a LINKAGE item below the 01 level and
             no declaration of [field] sits under it. Falling back
             to the bare name would read some other declaration. *)
          qualification_unresolved what
      | WsLocal _ | WsScriptParam _ | WsBare _ | WsAlias _
      | WsUndeclared ->
          transform_identifier ctx field)
  | OpQualifiedMulti (field, records) -> (
      (* Lane 37 round 5: the binding comes from the ONE shared WS
         resolution ([resolve_ws_multi]) — LINKAGE, the
         linkage-guard fault, else the bare fallback (multi-level
         qualification emits no qualified binding). *)
      match resolve_ws_multi ctx field records with
      | WsLinkage result ->
          r1_reject_linkage_read ctx
            (field ^ " OF " ^ String.concat " OF " records);
          field_access_from_result ctx result
      | WsFaultUnresolved what ->
          qualification_unresolved what
      | WsLocal _ | WsScriptParam _ | WsBare _ | WsAlias _
      | WsQualified _ | WsFaultFieldNotFound _ | WsUndeclared ->
          transform_identifier ctx field)
  | OpQualifiedArray (field, record, indices) -> (
      (* DEF-B-05: this read used to emit [TPrimApp (PListNth, [list;
         idx], fresh_cont "array") with the continuation never bound —
         the CPS validator rejected every program using it — with the
         args swapped against the codegen's [index; list] order, and the
         COBOL 1-based index passed to the 0-based walk (so ARR(0) sent
         the O2 array-access pass into unbounded [generate_access
         (idx-1)] recursion). Mirror the flat-array read path instead:
         1-based literal/dynamic indexing over the unwrapped list. *)
      let arr_raw = TSelect (transform_identifier ctx record, field) in
      let arr_is_linkage =
        Field_resolver.find_field_hierarchical
          ctx.linkage_records ctx.linkage_param_names record <> None
      in
      let field_term =
        if arr_is_linkage then
          let unwrapped = fresh_var "arr_unlist" in
          bind_primop PUnListData [arr_raw] unwrapped (TVar unwrapped)
        else
          arr_raw
      in
      let one_index () acc_term =
        let k = fresh_cont "head" in
        let result = fresh_var "elem" in
        TLetCont (k, [result], TVar result,
          TPrimApp (PHeadList, [acc_term], k))
      in
      let literal_index n acc_term =
        if n < 1 then
          Error.raise (UnsupportedPattern
            (Printf.sprintf
               "Qualified array index %d is not 1-based (in %s OF %s)"
               n field record));
        let rec apply_tails m term =
          if m <= 0 then one_index () term
          else
            let k = fresh_cont "tail" in
            let tail_result = fresh_var "tail" in
            TLetCont (k, [tail_result],
              apply_tails (m - 1) (TVar tail_result),
              TPrimApp (PTailList, [term], k))
        in
        apply_tails (n - 1) acc_term
      in
      let dynamic_index idx acc_term =
        let idx_term = transform_operand ctx idx in
        (* LINKAGE index operands arrive as Data [I n] — unwrap before
           the walker's counter math (same as the other dynamic walks). *)
        let idx_is_data =
          match idx with
          | OpIdentifier id ->
              (not (List.mem_assoc id ctx.local_overrides))
              && Field_resolver.find_field_hierarchical
                   ctx.linkage_records ctx.linkage_param_names id <> None
          | OpQualified _ | OpQualifiedMulti _ | OpQualifiedArray _
          | OpArrayAccess _ -> true
          | OpLiteral _ | OpInteger _ | OpBool _ | OpFunctionCall _ -> false
        in
        let bind_idx body =
          if idx_is_data then
            let raw = fresh_var "qa_idxraw" in
            let unwrapped = fresh_var "qa_idxint" in
            TLet (raw, idx_term,
              bind_primop PUnIData [TVar raw] unwrapped (body (TVar unwrapped)))
          else body idx_term
        in
        let find_fn = fresh_var "qa_find" in
        let self = fresh_var "self" in
        let lst_param = fresh_var "qa_lst" in
        let idx_param = fresh_var "qa_idx" in
        let zero_check = fresh_var "qa_iz" in
        let tail_var = fresh_var "qa_t" in
        let dec_var = fresh_var "qa_dec" in
        let one_var = fresh_var "qa_one" in
        let head_var = fresh_var "qa_h" in
        let zero_v = fresh_var "zero" in
        let zero_branch =
          bind_primop PHeadList [TVar lst_param] head_var (TVar head_var)
        in
        let recurse_branch =
          bind_primop PTailList [TVar lst_param] tail_var
            (TLet (one_var, mk_value (VInt 1),
              bind_primop PSub [TVar idx_param; TVar one_var] dec_var
                (TApp (TVar self, [TVar tail_var; TVar dec_var]))))
        in
        let body_term =
          TLet (zero_v, mk_value (VInt 0),
            let k_eq = fresh_cont "qa_iz" in
            TLetCont (k_eq, [zero_check],
              TIf (TVar zero_check, zero_branch, recurse_branch),
              TPrimApp (PEq, [TVar idx_param; TVar zero_v], k_eq)))
        in
        let zero_based_idx = fresh_var "qa_zi" in
        let cobol_one = fresh_var "qa_cobol_one" in
        bind_idx (fun idx_term ->
          TLet (find_fn,
            TApp (mk_value (VBuiltin "fix"), [
              TApp (mk_value (VBuiltin "lambda"), [
                TVar self;
                TApp (mk_value (VBuiltin "lambda"), [
                  TVar lst_param;
                  TApp (mk_value (VBuiltin "lambda"), [
                    TVar idx_param;
                    body_term])])])]),
            TLet (cobol_one, mk_value (VInt 1),
              let k_sub = fresh_cont "qa_zi" in
              TLetCont (k_sub, [zero_based_idx],
                TApp (TApp (TVar find_fn, [acc_term]), [TVar zero_based_idx]),
                TPrimApp (PSub, [idx_term; TVar cobol_one], k_sub)))))
      in
      let access idx acc_term =
        match idx with
        | OpInteger n -> literal_index n acc_term
        | _ -> dynamic_index idx acc_term
      in
      match indices with
      | [idx] -> access idx field_term
      | _ -> List.fold_left (fun acc_term idx -> access idx acc_term)
               field_term indices)
  | OpFunctionCall (fname, args) ->
      (* FUNCTION fname(args) — pure-value operand form. COBOL's
         intrinsic-function shape, complementary to CALL (which
         models statement-level subroutines). The dispatch is
         case-insensitive and shares the underlying primop set
         with the CALL dispatch in [Transform.transform_call_stmt],
         so the same builtins are reachable through both surfaces.

         Each branch wraps the [TPrimApp] in an identity continuation
         so the resulting CPS is closed under the cont-binding
         invariant. *)
      let arg_terms = List.map (transform_operand ctx) args in
      (* Auto-unwrap Data-carrying operands before native primops.
         A LINKAGE PIC X field reaches [transform_operand] as a
         [TSelect] chain producing a [Data] value (B bytes); a
         native primop like [PSha256] / [PVerifyEd25519Signature] /
         [PIntegerToByteString] expects raw [ByteString] /
         [Integer]. Without an unwrap the primop fails at runtime
         with "Expected bytestring constant" / "Expected integer
         constant".
         For each arg whose source is a LINKAGE leaf, bind the
         data value to a fresh var and apply [PUnBData] (PIC X/A)
         or [PUnIData] (PIC 9/S/V) before passing the unwrapped
         value to the primop. OCCURS element reads
         ([OpArrayAccess] / [OpQualifiedArray]) take the same path:
         every array is a [List Data] (LINKAGE lists arrive as such;
         WS arrays are built as such by [build_data_list_init]), so
         each element is Data regardless of WS/LINKAGE origin — the
         same rule as [is_linkage_field_expr] — and the element kind
         is the array's declared PIC — the same rule as
         [is_bytestring_expr]. Non-array, non-LINKAGE args pass
         through — WS scalars are already native and literals are
         already constants. Special handlers below
         (VALUE-OF-OUTPUT-ASSET, VALUE-PAID-TO-PUBKEY, …) bypass
         this since they call [lift_operand_to_data] themselves to
         keep the Data shape they need. *)
      let prepare_native_args body_fn =
        let pic_is_alphanumeric pic =
          String.contains pic 'X' || String.contains pic 'A'
        in
        let rec go args raws acc = match args, raws with
          | [], [] -> body_fn (List.rev acc)
          | op :: rest_args, raw :: rest_raws ->
              let is_linkage = match op with
                | OpIdentifier id ->
                    Field_resolver.find_field_hierarchical
                      ctx.linkage_records ctx.linkage_param_names id <> None
                    && not (is_value_override ctx id)
                | OpQualified (field, record) ->
                    Field_resolver.resolve_qualified_field
                      ctx.linkage_records ctx.linkage_param_names
                      field [record] <> None
                | OpQualifiedMulti (field, records) ->
                    Field_resolver.resolve_qualified_field
                      ctx.linkage_records ctx.linkage_param_names
                      field records <> None
                (* OCCURS element reads yield Data regardless of
                   WS/LINKAGE origin — the same rule as
                   [is_linkage_field_expr], extended to the qualified
                   form, which reads through the same
                   headList/tailList Data path. *)
                | OpArrayAccess _ | OpQualifiedArray _ -> true
                | _ -> false
              in
              if not is_linkage then
                (match raw with
                 | TVar _ -> go rest_args rest_raws (raw :: acc)
                 | _ ->
                     let v = fresh_var "fnarg" in
                     TLet (v, raw, go rest_args rest_raws (TVar v :: acc)))
              else
                let bs = match op with
                  | OpIdentifier id ->
                      (match find_pic ctx id with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  | OpQualified (field, _) ->
                      (match find_pic ctx field with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  | OpQualifiedMulti (field, _) ->
                      (match find_pic ctx field with
                       | Some pic -> pic_is_alphanumeric pic
                       | None -> false)
                  (* The element kind is the array's declared PIC —
                     the shared [array_elem_unwrap_primop] decision
                     (which reads the array name for [OpArrayAccess]
                     and the field name for [OpQualifiedArray],
                     matching [operand_type] in validation), including
                     its integer fallback for a missing PIC. *)
                  | OpArrayAccess _ as arr_op ->
                      (match array_elem_unwrap_primop ctx arr_op with
                       | Some PUnBData -> true
                       | _ -> false)
                  | OpQualifiedArray _ as arr_op ->
                      (match array_elem_unwrap_primop ctx arr_op with
                       | Some PUnBData -> true
                       | _ -> false)
                  | _ -> false
                in
                let primop = if bs then PUnBData else PUnIData in
                let unwrapped = fresh_var "fnarg_uw" in
                bind_primop primop [raw] unwrapped
                  (go rest_args rest_raws (TVar unwrapped :: acc))
          | _ -> body_fn (List.rev acc) (* length mismatch — caller checks *)
        in
        go args arg_terms []
      in
      let primop_term primop kname expected_arity =
        if List.length arg_terms <> expected_arity then
          Error.raise (UnsupportedPattern
            (Printf.sprintf "FUNCTION %s expects %d argument(s)"
               fname expected_arity))
        else
          prepare_native_args (fun unwrapped_terms ->
            let k = fresh_cont kname in
            let r = fresh_var (kname ^ "_result") in
            TLetCont (k, [r], TVar r,
              TPrimApp (primop, unwrapped_terms, k)))
      in
      let unary_fn op kname  = primop_term op kname 1 in
      let binary_fn op kname = primop_term op kname 2 in
      let ternary_fn op kname = primop_term op kname 3 in
      let lift_data_arg op =
        let raw = transform_operand ctx op in
        let already_data =
          match op with
          | Cabol_common.Ast.OpIdentifier id ->
              id = "CURRENT-POLICY-ID"
              || id = "CURRENT-SPENDING-UTXO"
              || id = "CURRENT-CERTIFICATE"
              || id = "CURRENT-STAKE-CRED"
              || id = "CURRENT-VOTER"
              || id = "CURRENT-PROPOSAL"
              || Utils.is_data_bound id
              || List.mem id ctx.select_utxo_names
              || List.mem id ctx.select_script_names
              || Field_resolver.find_field_hierarchical
                   ctx.linkage_records ctx.linkage_param_names id <> None
                 && not (is_value_override ctx id)
          | Cabol_common.Ast.OpQualified (field, record) ->
              Field_resolver.resolve_qualified_field
                ctx.linkage_records ctx.linkage_param_names field [record] <> None
          | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
              Field_resolver.resolve_qualified_field
                ctx.linkage_records ctx.linkage_param_names field records <> None
          | Cabol_common.Ast.OpArrayAccess (_, _)
          | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
          | _ -> false
        in
        if already_data then raw
        else
          let is_bytestring =
            match op with
            | Cabol_common.Ast.OpLiteral _ -> true
            | Cabol_common.Ast.OpIdentifier id ->
                (match find_pic ctx id with
                 | Some pic -> String.contains pic 'X'
                            || String.contains pic 'A'
                 | None -> false)
            | Cabol_common.Ast.OpQualified (field, _) ->
                (match find_pic ctx field with
                 | Some pic -> String.contains pic 'X'
                            || String.contains pic 'A'
                 | None -> false)
            | Cabol_common.Ast.OpQualifiedMulti (field, _) ->
                (match find_pic ctx field with
                 | Some pic -> String.contains pic 'X'
                            || String.contains pic 'A'
                 | None -> false)
            | Cabol_common.Ast.OpFunctionCall (fname, _) ->
                (* A nested call with a definite bytestring result
                   (SHA-256, APPEND-BYTES, SERIALISE-DATA, ...) lowers
                   to a raw UPLC bytestring exactly like a string
                   literal, so it takes BData; any other call result
                   keeps IData (integers must keep it). *)
                (match
                   Cabol_validation.Type_checker.function_result_kind
                     (Cabol_validation.Type_checker.normalise_function_name
                        fname)
                 with
                | Cabol_validation.Type_checker.RBytes -> true
                | _ -> false)
            | _ -> false
          in
          let primop =
            if is_bytestring then PBData else PIData
          in
          let lifted = fresh_var "lift" in
          bind_primop primop [raw] lifted (TVar lifted)
      in
      let build_data_list args body_with_list =
        let unit_var = fresh_var "list_data_unit" in
        let nil_list = fresh_var "list_data_nil" in
        let rec cons_chain vars acc =
          match vars with
          | [] -> body_with_list acc
          | v :: rest ->
              let next = fresh_var "list_data_cons" in
              bind_primop PMkCons [TVar v; TVar acc] next
                (cons_chain rest next)
        in
        let build_from_vars vars =
          TLet (unit_var, mk_value VUnit,
            bind_primop PMkNilData [TVar unit_var] nil_list
              (cons_chain (List.rev vars) nil_list))
        in
        let rec lift_all remaining acc =
          match remaining with
          | [] -> build_from_vars (List.rev acc)
          | op :: rest ->
              let item = fresh_var "list_data_item" in
              TLet (item, lift_data_arg op,
                lift_all rest (item :: acc))
        in
        lift_all args []
      in
      let with_unlisted_data label data_op body_with_list =
        let data = fresh_var (label ^ "_data") in
        let list = fresh_var (label ^ "_list") in
        let k_unlist = fresh_cont (label ^ "_unlist") in
        TLet (data, lift_data_arg data_op,
          TLetCont (k_unlist, [list],
            body_with_list list,
            TPrimApp (PUnListData, [TVar data], k_unlist)))
      in
      let expect_args label expected body =
        if List.length args = expected then body ()
        else
          Error.raise (UnsupportedPattern
            (Printf.sprintf "FUNCTION %s expects %d argument(s)"
               label expected))
      in
      (* M59: the inner arg-shape matches under [expect_args] are
         guaranteed by the arity check just performed; if one ever sees
         a different shape, report a typed internal error naming the
         FUNCTION instead of an opaque [assert false] abort. *)
      let invariant_arg_shape label =
        Error.raise (Internal_invariant
          (Printf.sprintf
             "FUNCTION %s: argument shape does not match the arity \
              just checked by expect_args" label))
      in
      (* OCCURS elements at typed positions unwrap with the shared
         [array_elem_unwrap_primop] decision — the SAME rule as
         [prepare_native_args] above, including its integer fallback
         for a missing PIC. Non-array operands pass through
         unchanged. *)
      let unwrap_array_arg_by_pic op raw =
        match array_elem_unwrap_primop ctx op with
        | None -> raw
        | Some primop ->
            let raw_var = fresh_var "fnarg_arr_data" in
            let unwrapped = fresh_var "fnarg_arr" in
            TLet (raw_var, raw,
              bind_primop primop [TVar raw_var] unwrapped
                (TVar unwrapped))
      in
      let unwrap_integer_arg_if_linkage op raw =
        match op with
        | Cabol_common.Ast.OpArrayAccess _
        | Cabol_common.Ast.OpQualifiedArray _ ->
            unwrap_array_arg_by_pic op raw
        | _ ->
            let needs_unwrap =
              match op with
              | Cabol_common.Ast.OpIdentifier id ->
                  Field_resolver.find_field_hierarchical
                    ctx.linkage_records ctx.linkage_param_names id <> None
                  && not (is_value_override ctx id)
              | Cabol_common.Ast.OpQualified (field, record) ->
                  Field_resolver.resolve_qualified_field
                    ctx.linkage_records ctx.linkage_param_names field [record]
                  <> None
              | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
                  Field_resolver.resolve_qualified_field
                    ctx.linkage_records ctx.linkage_param_names field records
                  <> None
              | _ -> false
            in
            if not needs_unwrap then raw
            else
              let raw_var = fresh_var "fnarg_int_data" in
              let unwrapped = fresh_var "fnarg_int" in
              TLet (raw_var, raw,
                bind_primop PUnIData [TVar raw_var] unwrapped
                  (TVar unwrapped))
      in
      (* G-B gap-closure (WO-GB-cabol, CC-0100 unlock): the
         BYTESTRING-AND/OR/XOR spellings are the policy-grade bitwise
         surface. UPLC's byteStringAnd/Or/Xor zero-pads the SHORTER
         operand when lengths differ (per the extend-to-left flag);
         CABOL must never silently pad a policy computation, so these
         spellings enforce equal operand lengths:
           - compile-time located diagnostic when both byte operands
             are literals of different lengths;
           - a runtime length guard that errors the script (UPLC
             [Error] term, fail-closed) for non-literal operands.
         The legacy AND/OR/XOR-BYTESTRING spellings keep their exact
         raw lowering (flag passed straight to UPLC) because the
         blaster theorem corpus pins it. *)
      let gb_bitwise_length_guard ~label op flag_t a_t b_t =
        let a = fresh_var "gbbw_a" in
        let b = fresh_var "gbbw_b" in
        let len_a = fresh_var "gbbw_len_a" in
        let len_b = fresh_var "gbbw_len_b" in
        let same = fresh_var "gbbw_same" in
        let k_len_a = fresh_cont "gbbw_kla" in
        let k_len_b = fresh_cont "gbbw_klb" in
        let k_same = fresh_cont "gbbw_ksame" in
        let k = fresh_cont "gbbw_k" in
        let r = fresh_var "gbbw_result" in
        (* Continuation scoping: in TLetCont (k, vars, body, rest) the
           [vars] bind inside [body] (what runs when k is invoked) and
           [rest] is the term that eventually jumps into k. So each
           length computation nests the NEXT step inside the previous
           continuation's body, and the triggering primop app sits in
           the [rest] position where its operands are in scope. *)
        TLet (a, a_t,
          TLet (b, b_t,
            TLetCont (k_len_a, [len_a],
              TLetCont (k_len_b, [len_b],
                TLetCont (k_same, [same],
                  TIf (TVar same,
                    TLetCont (k, [r], TVar r,
                      TPrimApp (op, [flag_t; TVar a; TVar b], k)),
                    mk_error
                      (label ^ ": operand length mismatch — bitwise \
                                operands must be equal length; CABOL \
                                never pads (this spelling refuses the \
                                UPLC zero-extension)")),
                  TPrimApp (PEq, [TVar len_a; TVar len_b], k_same)),
                TPrimApp (PLengthOfByteString, [TVar b], k_len_b)),
              TPrimApp (PLengthOfByteString, [TVar a], k_len_a))))
      in
      let gb_fail_closed_bitwise ~label op =
        (* Unreachable through [Transform.transform_program]: the
           [Type_checker.check_program] guard in
           [transform_program_with_locations] refuses a wrong-arity
           builtin call first (TYPE007, at the call's own span, with
           this same parameter description carried in the builtin
           table). Kept, not deleted: this is the fail-closed backstop
           for any lowering that bypasses the guard. No such caller
           exists today — [transform_program_unlocked] is called only
           by the guarded [transform_program_with_locations], is
           absent from [transform.mli], and this FUNCTION-lowering
           entry is not exported from [transform_expr.mli] — but a
           future in-library caller lowering without the guard still
           gets a located refusal instead of a raw primop arity
           failure. *)
        if List.length args <> 3 then
          Error.raise_located !Utils.current_stmt_loc
            (Printf.sprintf
               "%s expects 3 arguments (extend-to-left flag, left \
                bytestring, right bytestring)" label)
        else
          match args with
          | [_flag_op; left_op; right_op] ->
              let literal_len = function
                | OpLiteral s -> Some (String.length s)
                | _ -> None
              in
              (match literal_len left_op, literal_len right_op with
               | Some ll, Some rl when ll <> rl ->
                   Error.raise_located !Utils.current_stmt_loc
                     (Printf.sprintf
                        "%s: operand length mismatch (%d vs %d bytes) — \
                         bitwise operands must be equal length; CABOL \
                         never pads or truncates" label ll rl)
               | _ ->
                   prepare_native_args (function
                     | [flag_t; a_t; b_t] ->
                         gb_bitwise_length_guard ~label op flag_t a_t b_t
                     | _ -> invariant_arg_shape label))
          | _ -> invariant_arg_shape label
      in
      (* G-B: integerToByteString (FUNCTION INTEGER-TO-BYTESTRING)
         honest failure modes, per the Plutus builtins spec
         (CIP-121): the UPLC machine ERRORS the script when the width
         is negative, the value is negative, or the value does not fit
         in [width] bytes — it never returns a padded or empty
         stand-in. On-chain that is already fail-closed; when width
         and value are both literals, reject at compile time with a
         located diagnostic instead of emitting a validator that can
         only fail on-chain. *)
      let gb_check_i2bs_literals () =
        match args with
        | [_flag; OpInteger width; OpInteger value] ->
            if width < 0 then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "FUNCTION INTEGER-TO-BYTESTRING: negative width %d — \
                    UPLC integerToByteString fails the script; width \
                    must be >= 0" width)
            else if value < 0 then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "FUNCTION INTEGER-TO-BYTESTRING: negative value %d — \
                    UPLC integerToByteString fails the script; only \
                    non-negative values encode" value)
            else if
              (* value must fit in width bytes: value < 2^(8*width).
                 [OpInteger] is an OCaml int, so once 8*width exceeds
                 the word width every non-negative int fits. *)
              width <= 7 && value >= (1 lsl (8 * width))
            then
              Error.raise_located !Utils.current_stmt_loc
                (Printf.sprintf
                   "FUNCTION INTEGER-TO-BYTESTRING: value %d does not \
                    fit in width %d (%d byte(s)) — UPLC \
                    integerToByteString fails the script; raise the \
                    width" value width width)
            else ()
        | _ -> ()
      in
      let fn_upper = String.uppercase_ascii fname in
      (match fn_upper with
       (* Cryptographic hashes. *)
       | "SHA-256" | "SHA2-256" | "SHA_256" | "SHA2_256"
       | "SHA256"
                              -> unary_fn PSha256       "sha256"
       | "SHA3-256" | "SHA3_256"
                              -> unary_fn PSha3_256     "sha3_256"
       | "BLAKE2B-256" | "BLAKE2B_256"
                              -> unary_fn PBlake2b_256  "blake2b_256"
       | "BLAKE2B-224" | "BLAKE2B_224"
                              -> unary_fn PBlake2b_224  "blake2b_224"
       | "KECCAK-256" | "KECCAK_256"
                              -> unary_fn PKeccak_256   "keccak_256"
       (* Signature verification. *)
       | "VERIFY-ED25519" | "VERIFY_ED25519"
       | "VERIFY-ED25519-SIGNATURE" | "VERIFY_ED25519_SIGNATURE"
                              -> ternary_fn PVerifyEd25519Signature
                                            "verify_ed25519"
       | "VERIFY-ECDSA-SECP256K1-SIGNATURE"
       | "VERIFY_ECDSA_SECP256K1_SIGNATURE"
                              -> ternary_fn PVerifyEcdsaSecp256k1Signature
                                            "verify_ecdsa_secp256k1"
       | "VERIFY-SCHNORR-SECP256K1-SIGNATURE"
       | "VERIFY_SCHNORR_SECP256K1_SIGNATURE"
                              -> ternary_fn PVerifySchnorrSecp256k1Signature
                                            "verify_schnorr_secp256k1"
       (* Bytestring queries / primitives. *)
       | "APPEND-BYTESTRING" | "APPEND_BYTESTRING"
       | "APPEND-BYTES" | "APPEND_BYTES"
                              -> binary_fn PAppendByteString  "append_bs"
       | "SLICE-BYTESTRING" | "SLICE_BYTESTRING"
       | "SLICE-BYTES" | "SLICE_BYTES"
                              -> ternary_fn PSliceByteString  "slice_bs"
       | "LENGTH-BYTESTRING" | "LENGTH_BYTESTRING"
       | "LENGTH-BYTES" | "LENGTH_BYTES"
                              -> unary_fn PLengthOfByteString "length_bs"
       | "EQ-BYTESTRING" | "EQ_BYTESTRING"
       | "EQUALS-BYTESTRING" | "EQUALS_BYTESTRING"
       | "EQ-BYTES" | "EQ_BYTES"
       | "EQUALS-BYTES" | "EQUALS_BYTES"
                              -> binary_fn PEqualsByteString  "eq_bs"
       | "LT-BYTESTRING" | "LT_BYTESTRING"
       | "LESS-THAN-BYTESTRING" | "LESS_THAN_BYTESTRING"
       | "LT-BYTES" | "LT_BYTES"
       | "LESS-THAN-BYTES" | "LESS_THAN_BYTES"
                              -> binary_fn PLessThanByteString "lt_bs"
       | "LE-BYTESTRING" | "LE_BYTESTRING"
       | "LESS-THAN-EQUALS-BYTESTRING"
       | "LESS_THAN_EQUALS_BYTESTRING"
       | "LESS-THAN-OR-EQUAL-BYTESTRING"
       | "LESS_THAN_OR_EQUAL_BYTESTRING"
       | "LESS-THAN-EQUAL-BYTESTRING"
       | "LESS_THAN_EQUAL_BYTESTRING"
       | "LE-BYTES" | "LE_BYTES"
       | "LESS-THAN-EQUALS-BYTES"
       | "LESS_THAN_EQUALS_BYTES"
       | "LESS-THAN-OR-EQUAL-BYTES"
       | "LESS_THAN_OR_EQUAL_BYTES"
       | "LESS-THAN-EQUAL-BYTES"
       | "LESS_THAN_EQUAL_BYTES"
                              -> binary_fn PLessThanEqualsByteString "le_bs"
       | "CONS-BYTESTRING" | "CONS_BYTESTRING"
       | "CONS-BYTES" | "CONS_BYTES"
                              -> binary_fn PConsByteString    "cons_bs"
       | "INDEX-BYTESTRING" | "INDEX_BYTESTRING"
       | "INDEX-BYTES" | "INDEX_BYTES"
                              -> binary_fn PIndexByteString   "index_bs"
       (* Bitwise ByteString — all take a Bool first arg. *)
       | "AND-BYTESTRING" | "AND_BYTESTRING"
       | "AND-BYTES" | "AND_BYTES"
                              -> ternary_fn PAndByteString    "and_bs"
       | "OR-BYTESTRING" | "OR_BYTESTRING"
       | "OR-BYTES" | "OR_BYTES"
                              -> ternary_fn POrByteString     "or_bs"
       | "XOR-BYTESTRING" | "XOR_BYTESTRING"
       | "XOR-BYTES" | "XOR_BYTES"
                              -> ternary_fn PXorByteString    "xor_bs"
       | "COMPLEMENT-BYTESTRING" | "COMPLEMENT_BYTESTRING"
       | "COMPLEMENT-BYTES" | "COMPLEMENT_BYTES"
                              -> unary_fn PComplementByteString "compl_bs"
       | "SHIFT-BYTESTRING" | "SHIFT_BYTESTRING"
       | "SHIFT-BYTES" | "SHIFT_BYTES"
                              -> binary_fn PShiftByteString   "shift_bs"
       | "ROTATE-BYTESTRING" | "ROTATE_BYTESTRING"
       | "ROTATE-BYTES" | "ROTATE_BYTES"
                              -> binary_fn PRotateByteString  "rotate_bs"
       | "TEST-BIT-BYTESTRING" | "TEST_BIT_BYTESTRING"
       | "TEST-BIT-BYTES" | "TEST_BIT_BYTES"
                              -> binary_fn PTestBitByteString "testbit_bs"
       | "WRITE-BIT-BYTESTRING" | "WRITE_BIT_BYTESTRING"
       | "WRITE-BIT-BYTES" | "WRITE_BIT_BYTES"
                              -> ternary_fn PWriteBitByteString "writebit_bs"
       | "REPLICATE-BYTE" | "REPLICATE_BYTE"
                              -> binary_fn PReplicateByte     "replicate_byte"
       (* G-B gap-closure (WO-GB-cabol, CC-0100): policy-grade
          fail-closed bitwise spellings — equal-length operands are
          enforced (compile-time on literals, runtime guard otherwise);
          see gb_fail_closed_bitwise above. *)
       | "BYTESTRING-AND" | "BYTESTRING_AND"
                              -> gb_fail_closed_bitwise
                                   ~label:"FUNCTION BYTESTRING-AND"
                                   PAndByteString
       | "BYTESTRING-OR" | "BYTESTRING_OR"
                              -> gb_fail_closed_bitwise
                                   ~label:"FUNCTION BYTESTRING-OR"
                                   POrByteString
       | "BYTESTRING-XOR" | "BYTESTRING_XOR"
                              -> gb_fail_closed_bitwise
                                   ~label:"FUNCTION BYTESTRING-XOR"
                                   PXorByteString
       (* ByteString <-> Integer conversion (Bool flag arg). *)
       | "INTEGER-TO-BYTESTRING" | "INTEGER_TO_BYTESTRING"
       | "INTEGER-TO-BYTES" | "INTEGER_TO_BYTES" ->
           gb_check_i2bs_literals ();
           ternary_fn PIntegerToByteString "i2bs"
       | "BYTESTRING-TO-INTEGER" | "BYTESTRING_TO_INTEGER"
       | "BYTES-TO-INTEGER" | "BYTES_TO_INTEGER"
                              -> binary_fn PByteStringToInteger  "bs2i"
       | "ADD-INTEGER" | "ADD_INTEGER"
                              -> binary_fn PAdd "add_integer"
       | "SUBTRACT-INTEGER" | "SUBTRACT_INTEGER"
                              -> binary_fn PSub "subtract_integer"
       | "MULTIPLY-INTEGER" | "MULTIPLY_INTEGER"
                              -> binary_fn PMul "multiply_integer"
       | "DIVIDE-INTEGER" | "DIVIDE_INTEGER"
                              -> binary_fn PDiv "divide_integer"
       | "QUOTIENT-INTEGER" | "QUOTIENT_INTEGER"
                              -> binary_fn PQuotient "quotient_integer"
       | "REMAINDER-INTEGER" | "REMAINDER_INTEGER"
                              -> binary_fn PRemainder "remainder_integer"
       | "MOD-INTEGER" | "MOD_INTEGER"
                              -> binary_fn PMod "mod_integer"
       | "EQ-INTEGER" | "EQ_INTEGER"
       | "EQUALS-INTEGER" | "EQUALS_INTEGER"
                              -> binary_fn PEq "eq_integer"
       | "LT-INTEGER" | "LT_INTEGER"
       | "LESS-THAN-INTEGER" | "LESS_THAN_INTEGER"
                              -> binary_fn PLt "lt_integer"
       | "LE-INTEGER" | "LE_INTEGER"
       | "LESS-THAN-EQUALS-INTEGER"
       | "LESS_THAN_EQUALS_INTEGER"
       | "LESS-THAN-OR-EQUAL-INTEGER"
       | "LESS_THAN_OR_EQUAL_INTEGER"
       | "LESS-THAN-EQUAL-INTEGER"
       | "LESS_THAN_EQUAL_INTEGER"
                              -> binary_fn PLte "le_integer"
       | "EQ-DATA" | "EQ_DATA"
       | "EQUALS-DATA" | "EQUALS_DATA"
       | "DATA-EQUALS" | "DATA_EQUALS" ->
           expect_args "EQUALS-DATA" 2 (fun () ->
             match args with
             | [left_op; right_op] ->
                 let left = fresh_var "eq_data_left" in
                 let right = fresh_var "eq_data_right" in
                 let k = fresh_cont "eq_data" in
                 let r = fresh_var "eq_data_result" in
                 TLet (left, lift_data_arg left_op,
                   TLet (right, lift_data_arg right_op,
                     TLetCont (k, [r], TVar r,
                       TPrimApp (PEqualsData, [TVar left; TVar right], k))))
             | _ -> invariant_arg_shape "EQUALS-DATA")
       | "I-DATA" | "I_DATA"
                              -> unary_fn PIData "i_data"
       | "B-DATA" | "B_DATA"
                              -> unary_fn PBData "b_data"
       | "LIST-DATA" | "LIST_DATA" ->
           build_data_list args (fun list_var ->
             let k = fresh_cont "list_data" in
             let r = fresh_var "list_data_result" in
             TLetCont (k, [r], TVar r,
               TPrimApp (PListData, [TVar list_var], k)))
       | "CONSTR-DATA" | "CONSTR_DATA" ->
           expect_args "CONSTR-DATA" 2 (fun () ->
             match args with
             | [tag_op; fields_op] ->
                 let fields_data = fresh_var "constr_data_fields_data" in
                 let fields = fresh_var "constr_data_fields" in
                 let k_unlist = fresh_cont "constr_data_unlist" in
                 let k_constr = fresh_cont "constr_data" in
                 let r = fresh_var "constr_data_result" in
                 TLet (fields_data, lift_data_arg fields_op,
                   TLetCont (k_constr, [r], TVar r,
                     TLetCont (k_unlist, [fields],
                       TPrimApp (PConstrData,
                         [unwrap_array_arg_by_pic tag_op
                            (transform_operand ctx tag_op);
                          TVar fields],
                         k_constr),
                       TPrimApp (PUnListData, [TVar fields_data], k_unlist))))
             | _ -> invariant_arg_shape "CONSTR-DATA")
       | "HEAD-LIST" | "HEAD_LIST" ->
           expect_args "HEAD-LIST" 1 (fun () ->
             match args with
             | [data_op] ->
                 with_unlisted_data "head_list" data_op (fun list ->
                   let k = fresh_cont "head_list" in
                   let r = fresh_var "head_list_result" in
                   TLetCont (k, [r], TVar r,
                     TPrimApp (PHeadList, [TVar list], k)))
             | _ -> invariant_arg_shape "HEAD-LIST")
       | "TAIL-LIST" | "TAIL_LIST" ->
           expect_args "TAIL-LIST" 1 (fun () ->
             match args with
             | [data_op] ->
                 with_unlisted_data "tail_list" data_op (fun list ->
                   let k_tail = fresh_cont "tail_list" in
                   let k_data = fresh_cont "tail_list_data" in
                   let tail = fresh_var "tail_list_result" in
                   let data = fresh_var "tail_list_data_result" in
                   TLetCont (k_data, [data], TVar data,
                     TLetCont (k_tail, [tail],
                       TPrimApp (PListData, [TVar tail], k_data),
                       TPrimApp (PTailList, [TVar list], k_tail))))
             | _ -> invariant_arg_shape "TAIL-LIST")
       | "NULL-LIST" | "NULL_LIST" ->
           expect_args "NULL-LIST" 1 (fun () ->
             match args with
             | [data_op] ->
                 with_unlisted_data "null_list" data_op (fun list ->
                   let k = fresh_cont "null_list" in
                   let r = fresh_var "null_list_result" in
                   TLetCont (k, [r], TVar r,
                     TPrimApp (PNullList, [TVar list], k)))
             | _ -> invariant_arg_shape "NULL-LIST")
       | "UN-I-DATA" | "UN_I_DATA" ->
           expect_args "UN-I-DATA" 1 (fun () ->
             match args with
             | [data_op] ->
                 let k = fresh_cont "un_i_data" in
                 let r = fresh_var "un_i_data_result" in
                 TLetCont (k, [r], TVar r,
                   TPrimApp (PUnIData, [lift_data_arg data_op], k))
             | _ -> invariant_arg_shape "UN-I-DATA")
       | "UN-B-DATA" | "UN_B_DATA" ->
           expect_args "UN-B-DATA" 1 (fun () ->
             match args with
             | [data_op] ->
                 let k = fresh_cont "un_b_data" in
                 let r = fresh_var "un_b_data_result" in
                 TLetCont (k, [r], TVar r,
                   TPrimApp (PUnBData, [lift_data_arg data_op], k))
             | _ -> invariant_arg_shape "UN-B-DATA")
       | "SERIALISE-DATA" | "SERIALISE_DATA"
       | "SERIALIZE-DATA" | "SERIALIZE_DATA" ->
           expect_args "SERIALISE-DATA" 1 (fun () ->
             match args with
             | [data_op] ->
                 let k = fresh_cont "serialise_data" in
                 let r = fresh_var "serialise_data_result" in
                 TLetCont (k, [r], TVar r,
                   TPrimApp (PSerialiseData, [lift_data_arg data_op], k))
             | _ -> invariant_arg_shape "SERIALISE-DATA")
       (* BLS12-381 — full set; arity from uplc_ast comments. *)
       | "BLS12-381-G1-ADD" | "BLS12_381_G1_ADD"
                              -> binary_fn PBls12_381_G1_add  "bls_g1_add"
       | "BLS12-381-G1-NEG" | "BLS12_381_G1_NEG"
                              -> unary_fn PBls12_381_G1_neg   "bls_g1_neg"
       | "BLS12-381-G1-SCALARMUL" | "BLS12_381_G1_SCALARMUL"
                              -> binary_fn PBls12_381_G1_scalarMul "bls_g1_sm"
       | "BLS12-381-G1-EQUAL" | "BLS12_381_G1_EQUAL"
                              -> binary_fn PBls12_381_G1_equal     "bls_g1_eq"
       | "BLS12-381-G1-HASHTOGROUP" | "BLS12_381_G1_HASHTOGROUP"
                              -> binary_fn PBls12_381_G1_hashToGroup "bls_g1_h2g"
       | "BLS12-381-G1-COMPRESS" | "BLS12_381_G1_COMPRESS"
                              -> unary_fn PBls12_381_G1_compress    "bls_g1_cp"
       | "BLS12-381-G1-UNCOMPRESS" | "BLS12_381_G1_UNCOMPRESS"
                              -> unary_fn PBls12_381_G1_uncompress  "bls_g1_unc"
       | "BLS12-381-G2-ADD" | "BLS12_381_G2_ADD"
                              -> binary_fn PBls12_381_G2_add  "bls_g2_add"
       | "BLS12-381-G2-NEG" | "BLS12_381_G2_NEG"
                              -> unary_fn PBls12_381_G2_neg   "bls_g2_neg"
       | "BLS12-381-G2-SCALARMUL" | "BLS12_381_G2_SCALARMUL"
                              -> binary_fn PBls12_381_G2_scalarMul "bls_g2_sm"
       | "BLS12-381-G2-EQUAL" | "BLS12_381_G2_EQUAL"
                              -> binary_fn PBls12_381_G2_equal     "bls_g2_eq"
       | "BLS12-381-G2-HASHTOGROUP" | "BLS12_381_G2_HASHTOGROUP"
                              -> binary_fn PBls12_381_G2_hashToGroup "bls_g2_h2g"
       | "BLS12-381-G2-COMPRESS" | "BLS12_381_G2_COMPRESS"
                              -> unary_fn PBls12_381_G2_compress    "bls_g2_cp"
       | "BLS12-381-G2-UNCOMPRESS" | "BLS12_381_G2_UNCOMPRESS"
                              -> unary_fn PBls12_381_G2_uncompress  "bls_g2_unc"
       | "BLS12-381-MILLERLOOP" | "BLS12_381_MILLERLOOP"
                              -> binary_fn PBls12_381_millerLoop    "bls_ml"
       | "BLS12-381-MULMLRESULT" | "BLS12_381_MULMLRESULT"
                              -> binary_fn PBls12_381_mulMlResult   "bls_mml"
       | "BLS12-381-FINALVERIFY" | "BLS12_381_FINALVERIFY"
                              -> binary_fn PBls12_381_finalVerify   "bls_fv"
       | "VALUE-PAID-TO-PUBKEY" | "VALUE_PAID_TO_PUBKEY" ->
           expect_args "VALUE-PAID-TO-PUBKEY" 3 (fun () ->
             match args with
             | [pkh_op; policy_op; name_op] ->
                 Transform_v3_helpers.value_paid_to_pubkey_lookup ctx
                   ~pkh_data_term:(lift_data_arg pkh_op)
                   ~policy_data_term:(lift_data_arg policy_op)
                   ~name_data_term:(lift_data_arg name_op)
             | _ -> invariant_arg_shape "VALUE-PAID-TO-PUBKEY")
       | "COUNT-SIGNATURES-IN" | "COUNT_SIGNATURES_IN" ->
           let rec pairs_of_args = function
             | [] -> []
             | present :: signer :: rest ->
                 (present, signer) :: pairs_of_args rest
             | _ ->
                 Error.raise (UnsupportedPattern
                   "FUNCTION COUNT-SIGNATURES-IN expects an even \
                    number of arguments: present-flag/signer pairs")
           in
           if args = [] then
             Error.raise (UnsupportedPattern
               "FUNCTION COUNT-SIGNATURES-IN expects at least one \
                present-flag/signer pair")
           else
             let pairs =
               pairs_of_args args
               |> List.map (fun (present_op, signer_op) ->
                    (unwrap_integer_arg_if_linkage present_op
                       (transform_operand ctx present_op),
                     lift_data_arg signer_op))
             in
             Transform_v3_helpers.count_signatures_in_lookup ctx pairs
       | "VALUE-SPENT-OF-ASSET" | "VALUE_SPENT_OF_ASSET" ->
           expect_args "VALUE-SPENT-OF-ASSET" 2 (fun () ->
             match args with
             | [policy_op; name_op] ->
                 Transform_v3_helpers.value_spent_of_asset_lookup ctx
                   ~policy_data_term:(lift_data_arg policy_op)
                   ~name_data_term:(lift_data_arg name_op)
             | _ -> invariant_arg_shape "VALUE-SPENT-OF-ASSET")
       | "COUNT-TX-INPUTS-AT-SCRIPT" | "COUNT_TX_INPUTS_AT_SCRIPT" ->
           expect_args "COUNT-TX-INPUTS-AT-SCRIPT" 1 (fun () ->
             match args with
             | [hash_op] ->
                 Transform_v3_helpers.count_inputs_at_script_lookup ctx
                   ~hash_data_term:(lift_data_arg hash_op)
             | _ -> invariant_arg_shape "COUNT-TX-INPUTS-AT-SCRIPT")
       | "COUNT-TX-OUTPUTS-AT-SCRIPT" | "COUNT_TX_OUTPUTS_AT_SCRIPT" ->
           expect_args "COUNT-TX-OUTPUTS-AT-SCRIPT" 1 (fun () ->
             match args with
             | [hash_op] ->
                 Transform_v3_helpers.count_outputs_at_script_lookup ctx
                   ~hash_data_term:(lift_data_arg hash_op)
             | _ -> invariant_arg_shape "COUNT-TX-OUTPUTS-AT-SCRIPT")
       | "SUM-INPUT-VALUE-AT-SCRIPT" | "SUM_INPUT_VALUE_AT_SCRIPT" ->
           expect_args "SUM-INPUT-VALUE-AT-SCRIPT" 3 (fun () ->
             match args with
             | [hash_op; policy_op; name_op] ->
                 let hash_data_term = lift_data_arg hash_op in
                 let policy_data_term = lift_data_arg policy_op in
                 let name_data_term = lift_data_arg name_op in
                 (match
                    ( is_empty_literal_operand policy_op,
                      is_empty_literal_operand name_op,
                      Transform_v3_helpers.txinfo_occurs_bound
                        ctx.linkage_records
                        Cabol_common.Plutus_v3.TxInfo.inputs )
                  with
                  | true, true, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_input_lovelace_at_script_lookup ctx
                        ~hash_data_term limit
                  | _, _, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_input_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term
                        limit
                  | _ ->
                      Transform_v3_helpers.sum_input_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term)
             | _ -> invariant_arg_shape "SUM-INPUT-VALUE-AT-SCRIPT")
       | "SUM-OUTPUT-VALUE-AT-SCRIPT" | "SUM_OUTPUT_VALUE_AT_SCRIPT" ->
           expect_args "SUM-OUTPUT-VALUE-AT-SCRIPT" 3 (fun () ->
             match args with
             | [hash_op; policy_op; name_op] ->
                 let hash_data_term = lift_data_arg hash_op in
                 let policy_data_term = lift_data_arg policy_op in
                 let name_data_term = lift_data_arg name_op in
                 (match
                    ( is_empty_literal_operand policy_op,
                      is_empty_literal_operand name_op,
                      Transform_v3_helpers.txinfo_occurs_bound
                        ctx.linkage_records
                        Cabol_common.Plutus_v3.TxInfo.outputs )
                  with
                  | true, true, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_lovelace_at_script_lookup ctx
                        ~hash_data_term limit
                  | _, _, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term
                        limit
                  | _ ->
                      Transform_v3_helpers.sum_output_value_at_script_lookup ctx
                        ~hash_data_term ~policy_data_term ~name_data_term)
             | _ -> invariant_arg_shape "SUM-OUTPUT-VALUE-AT-SCRIPT")
       | "SUM-OUTPUT-VALUE-AT-ADDRESS" | "SUM_OUTPUT_VALUE_AT_ADDRESS" ->
           expect_args "SUM-OUTPUT-VALUE-AT-ADDRESS" 3 (fun () ->
             match args with
             | [address_op; policy_op; name_op] ->
                 let address_data_term = lift_data_arg address_op in
                 let policy_data_term = lift_data_arg policy_op in
                 let name_data_term = lift_data_arg name_op in
                 (match
                    ( is_empty_literal_operand policy_op,
                      is_empty_literal_operand name_op,
                      Transform_v3_helpers.txinfo_occurs_bound
                        ctx.linkage_records
                        Cabol_common.Plutus_v3.TxInfo.outputs )
                  with
                  | true, true, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_lovelace_at_address_lookup ctx
                        ~address_data_term limit
                  | true, true, None ->
                      Transform_v3_helpers
                        .sum_output_lovelace_at_address_lookup ctx
                        ~address_data_term
                  | _, _, Some limit ->
                      Transform_v3_helpers
                        .bounded_sum_output_value_at_address_lookup ctx
                        ~address_data_term ~policy_data_term ~name_data_term
                        limit
                  | _ ->
                      Transform_v3_helpers.sum_output_value_at_address_lookup
                        ctx ~address_data_term ~policy_data_term
                        ~name_data_term)
             | _ -> invariant_arg_shape "SUM-OUTPUT-VALUE-AT-ADDRESS")
       | "SUM-INPUT-VALUE-AT-ADDRESS" | "SUM_INPUT_VALUE_AT_ADDRESS" ->
           expect_args "SUM-INPUT-VALUE-AT-ADDRESS" 3 (fun () ->
             match args with
             | [address_op; policy_op; name_op] ->
                 Transform_v3_helpers.sum_input_value_at_address_lookup ctx
                   ~address_data_term:(lift_data_arg address_op)
                   ~policy_data_term:(lift_data_arg policy_op)
                   ~name_data_term:(lift_data_arg name_op)
             | _ -> invariant_arg_shape "SUM-INPUT-VALUE-AT-ADDRESS")
       | "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
       | "COUNT_TX_OUTPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST" ->
           expect_args
             "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
             2
             (fun () ->
               match args with
               | [address_op; minimum_op] ->
                   Transform_v3_helpers.count_outputs_at_address_lovelace_at_least_lookup
                     ctx
                     ~address_data_term:(lift_data_arg address_op)
                     ~minimum_term:
                       (unwrap_integer_arg_if_linkage minimum_op
                          (transform_operand ctx minimum_op))
               | _ -> invariant_arg_shape "COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST")
       | "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
       | "COUNT_TX_INPUTS_AT_ADDRESS_WITH_LOVELACE_AT_LEAST" ->
           expect_args
             "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST"
             2
             (fun () ->
               match args with
               | [address_op; minimum_op] ->
                   Transform_v3_helpers.count_inputs_at_address_lovelace_at_least_lookup
                     ctx
                     ~address_data_term:(lift_data_arg address_op)
                     ~minimum_term:
                       (unwrap_integer_arg_if_linkage minimum_op
                          (transform_operand ctx minimum_op))
               | _ -> invariant_arg_shape "COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST")
       | "TX-VALID-FROM" | "TX_VALID_FROM" ->
           expect_args "TX-VALID-FROM" 0 (fun () ->
             Transform_v3_helpers.valid_from_lookup ctx)
       | "TX-VALID-TO" | "TX_VALID_TO" ->
           expect_args "TX-VALID-TO" 0 (fun () ->
             Transform_v3_helpers.valid_to_lookup ctx)
       | "VALUE-OF-OUTPUT-ASSET" | "VALUE_OF_OUTPUT_ASSET" ->
           (* outputs[N].value lookup. N must be a literal integer.
              Operands are bytestring-shaped keys; if they're
              already-Data sources (LINKAGE field, SELECT binding,
              CURRENT-POLICY-ID, OCCURS element) pass through
              unchanged, otherwise PBData-wrap. *)
           let lift op =
             let raw = transform_operand ctx op in
             let already_data =
               match op with
               | Cabol_common.Ast.OpIdentifier id ->
                   id = "CURRENT-POLICY-ID"
                   || id = "CURRENT-SPENDING-UTXO"
                   || List.mem id ctx.select_utxo_names
                   || List.mem id ctx.select_script_names
                   || Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id <> None
                     && not (is_value_override ctx id)
               | Cabol_common.Ast.OpArrayAccess (_, _)
               | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
               | _ -> false
             in
             if already_data then raw
             else
               let lifted = fresh_var "lift" in
               bind_primop PBData [raw] lifted (TVar lifted)
           in
           (match args with
            | [Cabol_common.Ast.OpInteger n; policy_op; name_op] ->
                if is_empty_literal_operand policy_op
                   && is_empty_literal_operand name_op then
                  Transform_v3_helpers.output_lovelace_value_at_index_lookup
                    ctx n
                else
                  Transform_v3_helpers.output_asset_value_at_index_lookup ctx n
                    ~policy_data_term:(lift policy_op)
                    ~name_data_term:(lift name_op)
            | _ ->
                Error.raise (UnsupportedPattern
                  "FUNCTION VALUE-OF-OUTPUT-ASSET expects \
                   (integer-literal, policy, name)"))
       | "VALUE-OF-INPUT-ASSET" | "VALUE_OF_INPUT_ASSET" ->
           (* inputs[N].value lookup. N must be a literal integer.
              Policy/name operands that are already Data (LINKAGE
              field, SELECT binding, CURRENT-POLICY-ID, OCCURS
              element) pass through unchanged, otherwise
              PBData-wrap. *)
           let lift op =
             let raw = transform_operand ctx op in
             let already_data =
               match op with
               | Cabol_common.Ast.OpIdentifier id ->
                   id = "CURRENT-POLICY-ID"
                   || id = "CURRENT-SPENDING-UTXO"
                   || List.mem id ctx.select_utxo_names
                   || List.mem id ctx.select_script_names
                   || Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id <> None
                     && not (is_value_override ctx id)
               | Cabol_common.Ast.OpArrayAccess (_, _)
               | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
               | _ -> false
             in
             if already_data then raw
             else
               let lifted = fresh_var "lift" in
               bind_primop PBData [raw] lifted (TVar lifted)
           in
           (match args with
            | [Cabol_common.Ast.OpInteger n; policy_op; name_op] ->
                if is_empty_literal_operand policy_op
                   && is_empty_literal_operand name_op then
                  Transform_v3_helpers.input_lovelace_value_at_index_lookup
                    ctx n
                else
                  Transform_v3_helpers.input_asset_value_at_index_lookup ctx n
                    ~policy_data_term:(lift policy_op)
                    ~name_data_term:(lift name_op)
            | _ ->
                Error.raise (UnsupportedPattern
                  "FUNCTION VALUE-OF-INPUT-ASSET expects \
                   (integer-literal, policy, name)"))
       | "VALUE-OF-MINT-ASSET" | "VALUE_OF_MINT_ASSET" ->
           (* Minted-value lookup. Policy/name operands that are
              already Data (LINKAGE field, SELECT binding,
              CURRENT-POLICY-ID, OCCURS element) pass through
              unchanged, otherwise PBData-wrap. *)
           let lift op =
             let raw = transform_operand ctx op in
             let already_data =
               match op with
               | Cabol_common.Ast.OpIdentifier id ->
                   id = "CURRENT-POLICY-ID"
                   || id = "CURRENT-SPENDING-UTXO"
                   || List.mem id ctx.select_utxo_names
                   || List.mem id ctx.select_script_names
                   || Field_resolver.find_field_hierarchical
                        ctx.linkage_records ctx.linkage_param_names id <> None
                     && not (is_value_override ctx id)
               | Cabol_common.Ast.OpArrayAccess (_, _)
               | Cabol_common.Ast.OpQualifiedArray (_, _, _) -> true
               | _ -> false
             in
             if already_data then raw
             else
               let lifted = fresh_var "lift" in
               bind_primop PBData [raw] lifted (TVar lifted)
           in
           (match args with
            | [policy_op; name_op] ->
                Transform_v3_helpers.mint_asset_value_lookup ctx
                  ~policy_data_term:(lift policy_op)
                  ~name_data_term:(lift name_op)
            | _ ->
                Error.raise (UnsupportedPattern
                  "FUNCTION VALUE-OF-MINT-ASSET expects (policy, name)"))
       | _ ->
           (* Unknown function name — fall back to a runtime
              dispatch on a VBuiltin. Codegen will fail loudly if
              this leaks through, which is preferable to silently
              producing wrong output. *)
           TApp (mk_value (VBuiltin fname), arg_terms))

(** Transform arithmetic operator to CPS primop *)
let transform_arith_op = function
  | Add -> PAdd
  | Subtract -> PSub
  | Multiply -> PMul
  | Divide -> PDiv

(** Check if an arithmetic expression leaf carries a Plutus [Data]
    representation, requiring [UnIData] unwrap before use in integer
    builtins.

    - LINKAGE identifiers and qualified fields resolve through V3
      ScriptContext and arrive as [Data].
    - Array element reads via [OpArrayAccess] produce [Data] values
      regardless of LINKAGE / WS origin: LINKAGE OCCURS lists are
      already [List Data], and WS OCCURS arrays are initialized as
      [List Data] by [build_data_list_init]. *)
let is_linkage_field_expr ctx expr =
  match expr.node with
  | AEOperand (OpIdentifier id) ->
      (* #160 — if id is in local_overrides (a PERFORM accumulator
         that already had its LINKAGE Data initial unwrapped to
         Integer/ByteString before the lambda call), it is NOT
         Data anymore inside this scope. Avoid wrapping it again
         with UnIData / UnBData. *)
      not (List.mem_assoc id ctx.local_overrides)
      && (id = "CURRENT-POLICY-ID"
          || Field_resolver.find_field_hierarchical
               ctx.linkage_records ctx.linkage_param_names id <> None)
  | AEOperand (OpQualified (field, record)) ->
      Field_resolver.resolve_qualified_field
        ctx.linkage_records ctx.linkage_param_names field [record] <> None
  | AEOperand (OpQualifiedMulti (field, records)) ->
      Field_resolver.resolve_qualified_field
        ctx.linkage_records ctx.linkage_param_names field records <> None
  | AEOperand (OpArrayAccess (_, _)) -> true
  | _ -> false

(** M4: under Minting, the declared payload child (e.g.
    POLICY-SYMBOL) denotes the currency symbol — a bytestring —
    exactly like CURRENT-POLICY-ID. *)
let is_minting_payload_symbol ctx id =
  match ctx.script_purpose with
  | Named Minting -> (
      match ctx.linkage_pieces.datum with
      | Some datum -> same_ident id datum
      | None -> false)
  | _ -> false

(** True iff [expr] resolves to a CABOL alphanumeric (PIC X / VByteString
    literal). Used by [transform_condition] to dispatch [Equal] / [LessThan]
    onto the bytestring relops instead of the integer ones. *)
let is_bytestring_expr ctx expr =
  let pic_is_alphanumeric pic =
    String.contains pic 'X' || String.contains pic 'A'
  in
  match expr.node with
  | AEOperand (OpLiteral _) -> true
  | AEOperand (OpIdentifier "CURRENT-POLICY-ID") -> true
  | AEOperand (OpIdentifier id) ->
      is_minting_payload_symbol ctx id
      ||
      (match find_pic ctx id with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | AEOperand (OpQualified (field, _)) ->
      (match find_pic ctx field with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | AEOperand (OpQualifiedMulti (field, _)) ->
      (match find_pic ctx field with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | AEOperand (OpArrayAccess (arr, _))
  | AEOperand (OpQualifiedArray (arr, _, _)) ->
      (* Indexing an OCCURS array yields an element of the leaf's
         declared PIC type. find_pic returns the array's PIC string
         (which is the element type for an OCCURS leaf). *)
      (match find_pic ctx arr with
       | Some pic -> pic_is_alphanumeric pic
       | None -> false)
  | _ -> false

let is_txoutref_data_expr ctx expr =
  match expr.node with
  | AEOperand (OpIdentifier id) ->
      id = "CURRENT-SPENDING-UTXO" || List.mem id ctx.select_utxo_names
  | _ -> false

(** Optionally wrap a variable with UnIData if it holds a Data value *)
let maybe_unwrap_int needs_unwrap var_name body =
  if needs_unwrap then
    let unwrapped = fresh_var (var_name ^ "_int") in
    bind_primop PUnIData [TVar var_name] unwrapped (body unwrapped)
  else
    body var_name

(** Optionally wrap a variable with UnBData if it holds a Data
    [B bytes] value. Symmetric to [maybe_unwrap_int]; used by the
    bytestring branch of [CondCompare] so LINKAGE PIC X fields
    compared with [PEqualsByteString] get their Data wrapping
    stripped (#135). *)
let maybe_unwrap_bs needs_unwrap var_name body =
  if needs_unwrap then
    let unwrapped = fresh_var (var_name ^ "_bs") in
    bind_primop PUnBData [TVar var_name] unwrapped (body unwrapped)
  else
    body var_name

(** Lift a CABOL operand into a Plutus [Data] value, deciding the
    correct wrapping based on what the operand is. Used by the
    Value-Map lookup callers (CALL and FUNCTION surfaces) where
    the pair keys are Data-typed and operands must match.

    Three classes of operand:
    - Already-Data sources: level-01 LINKAGE records, LINKAGE
      fields/sub-fields, SELECT UTXO-REFERENCE bindings,
      SELECT SCRIPT-HASH bindings,
      CURRENT-POLICY-ID (the minting policy's own currency symbol,
      bound by the preamble to a [B hash] Data). Pass through
      unchanged.
    - Bytestring sources: PIC X identifiers and string literals.
      Wrap with [PBData] to form [B bytes].
    - Integer sources: PIC 9 / S9 identifiers, integer literals.
      Wrap with [PIData] to form [I n]. *)
let lift_operand_to_data ctx op =
  let op_node =
    Cabol_common.Ast.{
      loc = { filename = ""; line_start = 0; col_start = 0;
              line_end = 0; col_end = 0 };
      node = AEOperand op
    }
  in
  let raw = transform_operand ctx op in
  let already_data =
    match op with
    | Cabol_common.Ast.OpIdentifier id ->
        (* Preamble-bound Data names from V3 ScriptInfo destructuring.
           CURRENT-POLICY-ID (Minting), CURRENT-CERTIFICATE
           (Certifying), CURRENT-STAKE-CRED (Rewarding), CURRENT-VOTER
           (Voting), CURRENT-PROPOSAL (Proposing) all hold raw Data
           Constr or Data Bytestring values. CURRENT-CERT-INDEX and
           CURRENT-PROPOSAL-INDEX are bound as already-unwrapped raw
           integers (the preamble applies UnIData), so they are NOT
           in this list. *)
        id = "CURRENT-POLICY-ID"
        || id = "CURRENT-SPENDING-UTXO"
        || id = "CURRENT-CERTIFICATE"
        || id = "CURRENT-STAKE-CRED"
        || id = "CURRENT-VOTER"
        || id = "CURRENT-PROPOSAL"
        || Utils.is_data_bound id
        || List.mem id ctx.select_utxo_names
        || List.mem id ctx.select_script_names
        || Field_resolver.find_field_hierarchical
             ctx.linkage_records ctx.linkage_param_names id <> None
           && not (is_value_override ctx id)
    | Cabol_common.Ast.OpQualified (field, record) ->
        Field_resolver.resolve_qualified_field
          ctx.linkage_records ctx.linkage_param_names field [record] <> None
    | Cabol_common.Ast.OpQualifiedMulti (field, records) ->
        Field_resolver.resolve_qualified_field
          ctx.linkage_records ctx.linkage_param_names field records <> None
    | Cabol_common.Ast.OpArrayAccess (_, _) ->
        (* Array element reads via OpArrayAccess yield Data values
           regardless of LINKAGE / WS origin — LINKAGE OCCURS lists
           are List Data already, and WS OCCURS arrays are
           initialized as List Data by build_data_list_init. *)
        true
    | Cabol_common.Ast.OpQualifiedArray (_, _, _) ->
        true
    | _ -> false
  in
  if already_data then raw
  else
    let bs = is_bytestring_expr ctx op_node in
    let primop = if bs then PBData else PIData in
    let lifted = fresh_var "lift" in
    bind_primop primop [raw] lifted (TVar lifted)

(** True when [id] is registered as a REDEFINES of some base field. *)
let is_redefines_field ctx id = List.mem_assoc id ctx.redefines

(** DEF-B-03: numeric REDEFINES write path. Reads of a REDEFINES field
    always extract from the base, so a plain TLet rebinding of the
    shadow name would be invisible to every later read. Writes instead
    splice the value into the base field's digits:
      base' = high*10^q + value*10^p + low
    where p digits sit strictly right of the window and q at-or-right
    (left-anchored window of [length] digits at [offset] in a
    total_len-digit base). Returns None when [id] is not a REDEFINES
    field; numeric only — the extraction read path is numeric too. *)
let redefines_splice_write ctx id value_term =
  match List.assoc_opt id ctx.redefines with
  | None -> None
  | Some (base_field, info) ->
      let total_len = redefines_base_total_len info in
      let p = max 0 (total_len - info.offset - info.length) in
      let q = max 0 (total_len - info.offset) in
      let bind op args var body =
        let k = fresh_cont "rw" in
        TLetCont (k, [var], body, TPrimApp (op, args, k))
      in
      let base = transform_identifier ctx base_field in
      let base_var = fresh_var "rw_base" in
      let bind_base body =
        TLet (base_var, base, body)
      in
      let base' = TVar base_var in
      let low_digits k =
        (* base mod 10^p = base - (base/10^p)*10^p; [k] receives the
           variable holding the low digits. *)
        let lp = fresh_var "rw_lp" in
        let lows = fresh_var "rw_lows" in
        let low = fresh_var "rw_low" in
        bind PDiv [base'; mk_value (VInt (pow10 p))] lp
          (bind PMul [TVar lp; mk_value (VInt (pow10 p))] lows
            (bind PSub [base'; TVar lows] low (k low)))
      in
      if p = 0 && q = 0 then
        (* the window is the whole base field *)
        Some (TLet (base_field, value_term, mk_value VUnit))
      else if q = 0 then
        (* left-anchored window, digits remain to the right *)
        let shifted = fresh_var "rw_shifted" in
        let sum = fresh_var "rw_sum" in
        Some (bind_base
          (bind PMul [value_term; mk_value (VInt (pow10 p))] shifted
            (low_digits (fun low ->
               bind PAdd [TVar shifted; TVar low] sum
                 (TLet (base_field, TVar sum, mk_value VUnit))))))
      else begin
        let high = fresh_var "rw_high" in
        let scaled = fresh_var "rw_scaled" in
        let shifted = fresh_var "rw_shifted" in
        let s1 = fresh_var "rw_s1" in
        let sum = fresh_var "rw_sum" in
        let p_shift body =
          if p = 0 then body
          else
            bind PMul [value_term; mk_value (VInt (pow10 p))] shifted body
        in
        let p_addend = if p = 0 then value_term else TVar shifted in
        Some (bind_base
          (p_shift
            (bind PDiv [base'; mk_value (VInt (pow10 q))] high
              (bind PMul [TVar high; mk_value (VInt (pow10 q))] scaled
                (bind PAdd [TVar scaled; p_addend] s1
                  (if p = 0 then
                     (* s1 is already the complete new base *)
                     TLet (base_field, TVar s1, mk_value VUnit)
                   else
                     low_digits (fun low ->
                       bind PAdd [TVar s1; TVar low] sum
                         (TLet (base_field, TVar sum, mk_value VUnit)))))))))
      end

(** CBL-57 (user decision 2026-10-24): ONE RESOLUTION for write
    targets, shared by every write-lowering site.

    [classify_write_target ctx name] decides what storage a write to
    [name] lands on, with exactly the resolution the lowering uses:

    - [Local]: bound by a flow-local override
      ([ctx.local_overrides], checked with the same case-sensitive
      assoc [transform_identifier] uses) — genuine iteration binders
      (SEARCH index, MAP key/value, tracked in
      [ctx.iteration_binders]) shadow consistently within the body;
      loop accumulators and the linkage-leaf read cache also sit here
      but are lost-write vehicles when they denote LINKAGE storage.
    - REDEFINES names follow the chain first (same case-sensitive
      assoc, cycle-guarded), exactly like [transform_identifier] and
      [redefines_splice_write]: a WS alias over WS storage stays a WS
      write; a WS alias over LINKAGE storage resolves to the LINKAGE
      base.
    - [WorkingStorage]: a WORKING-STORAGE item of that name — the same
      entries [Transform_perf.build_var_init_list] binds in the
      preamble, which the lowering's [TLet]/loop bindings shadow by
      spelling (the binding [lookup_var] would consult resolves to
      that same spelling).
    - [Linkage base]: no local or WS binding; the write would fall back
      to the LINKAGE item — the binding that is silently lost, since
      later reads resolve through the script-context field chain
      again. [base] is the LINKAGE spelling reached (an alias message
      when it differs from the written name).
    - [Undeclared]: denoted nowhere; the lowering binds a variable
      reads resolve identically — allowed, as before.

    Two rules share this resolution. Writes the lowering binds
    through the WS-only [lookup_var] (INSPECT TALLYING counter and
    REPLACING target, PERFORM VARYING counter, SET 88 parent) are
    WS-first: a WS item of that name is a WS write, allowed even when
    a LINKAGE item shares the spelling (the review's INSPECT WS-shadow
    probes compile and evaluate correctly at base). Every other
    value-write position ([check_plain_write_target]) refuses when the
    REDEFINES-followed name denotes a LINKAGE item: plain reads
    resolve a WS/LINKAGE collision LINKAGE-first (measured at base: a
    shadowed write is invisible to the later read), so WS membership
    does not save a plain write. Genuine iteration binders are exempt
    (the review's search_local_write / map_local_write probes).

    Because every write site calls the checks below with the live
    lowering context — overrides and iteration binders included — the
    refusal and the lowering cannot disagree.

    Note on [ctx.vars]: that table stays empty through the whole
    lowering pipeline ([lookup_var] is the identity fallback there),
    so WS membership is tested against the preamble-bound entries
    below, not against [ctx.vars]. *)
type write_storage =
  | Local
  | WorkingStorage
  | Linkage of string
  | Undeclared

(** True when [id] names a WORKING-STORAGE item: every DataDescription
    entry (recursing into subordinates, as [build_var_init_list] does
    when it binds the preamble), compared case-insensitively like
    [lookup_var]. Condition (88) names are not storage and are
    skipped, as in the preamble. *)
let ws_entry_exists ctx id =
  let want = String.uppercase_ascii id in
  let rec walk entries =
    List.exists
      (fun entry ->
        match entry.node with
        | DataDescription desc ->
            String.uppercase_ascii desc.name = want
            || walk desc.subordinates
        | ConditionName _ -> false)
      entries
  in
  walk ctx.working_storage_entries

(** Follow the REDEFINES chain exactly like [transform_identifier] and
    [redefines_splice_write] (same case-sensitive assoc, cycle-guarded):
    a WS alias over WS storage stays a WS write; a WS alias over LINKAGE
    storage resolves to the LINKAGE base. *)
let follow_redefines ctx id =
  let rec follow seen name =
    match List.assoc_opt name ctx.redefines with
    | Some (_base_field, info) ->
        let base = info.Redefines_types.base_field in
        let upper = String.uppercase_ascii base in
        if List.mem upper seen then name else follow (upper :: seen) base
    | None -> name
  in
  follow [] id

(** The LINKAGE spelling [name] denotes (after REDEFINES-following),
    or [None] when it denotes no LINKAGE item. *)
let linkage_base_of ctx name =
  let base = follow_redefines ctx name in
  match
    Field_resolver.find_field_hierarchical ctx.linkage_records
      ctx.linkage_param_names base
  with
  | Some _ -> Some base
  | None -> None

(** True when [name] is bound as a genuine iteration variable by an
    enclosing SEARCH VARYING index / PERFORM VARYING MAP key+value
    construct: it shadows consistently within the loop body (the
    review's search_local / map_local probes compile and evaluate
    correctly at base), so writes to it are never refused. Loop
    ACCUMULATORS also sit in [local_overrides] but are NOT listed
    here.

    The exemption uses exactly the lowering's lookup: a write is
    exempt only when the lowering writes the binder. [transform_identifier]
    resolves overrides with the case-sensitive [List.assoc_opt] (and
    binds the written spelling), so a write to [N] when only [n] is
    bound does not reach the binder — the review's
    [search_case_observe] probe ([SEARCH WS-ROW VARYING n ... MOVE 7
    TO N] with LINKAGE [N]) is a lost write and must be refused.
    Matching is therefore exact (case-sensitive) on both the override
    lookup and the binder list. *)
let is_iteration_binder ctx name =
  match List.assoc_opt name ctx.local_overrides with
  | Some _ -> List.mem name ctx.iteration_binders
  | None -> false

let classify_write_target ctx id =
  let rec follow seen name =
    match List.assoc_opt name ctx.local_overrides with
    | Some _ -> Local
    | None -> (
        match List.assoc_opt name ctx.redefines with
        | Some (_base_field, info) ->
            let base = info.Redefines_types.base_field in
            let upper = String.uppercase_ascii base in
            if List.mem upper seen then Undeclared
            else follow (upper :: seen) base
        | None ->
            if ws_entry_exists ctx name then WorkingStorage
            else
              match
                Field_resolver.find_field_hierarchical
                  ctx.linkage_records
                  ctx.linkage_param_names name
              with
              | Some _ -> Linkage name
              | None -> Undeclared)
  in
  follow [] id

(** [write_operand_loc ctx ~target] is the [target]-th written-operand
    location of the innermost statement: by physical identity of the
    statement node first ([!Utils.current_stmt_node], which
    [transform_stmt] and the direct PERFORM lowering paths set for the
    statement they lower, keyed into [ctx.cbl57_span_stmts]) — two
    COPY-expansions of one copybook line share one structural location
    but are distinct nodes, so identical locations from different
    expansions cannot collide. Desugaring re-keys each rebuilt
    statement's entry to the rebuilt node (see [Desugar]), so rebuilt
    statements resolve to their own entry here — the "operand's own
    location from the rebuilt statement". Falls back to the statement
    location lookup ([!Utils.current_stmt_loc] into [ctx.cbl57_spans])
    only when exactly one recorded statement has that location (an
    ambiguous key shared by several expansions must never resolve to
    another expansion's entry), then to the statement location when the
    parser recorded no entry (a form without refusal-consumed
    positions), and to [dummy_loc] when no statement is being lowered:
    the refusal stays located either way. *)
let write_operand_loc ctx ~target =
  let stmt_loc =
    match !Utils.current_stmt_loc with
    | Some l -> l
    | None -> dummy_loc
  in
  let by_node =
    match !Utils.current_stmt_node with
    | None -> None
    | Some stmt -> (
        match
          List.find_opt (fun (n, _) -> n == stmt) ctx.cbl57_span_stmts
        with
        | None -> None
        | Some (_, locs) -> List.nth_opt locs target)
  in
  match by_node with
  | Some l -> l
  | None -> (
      match List.filter (fun (l, _) -> l = stmt_loc) ctx.cbl57_spans with
      | [ (_, locs) ] -> (
          match List.nth_opt locs target with
          | Some l -> l
          | None -> stmt_loc)
      | _ -> stmt_loc)

let linkage_refusal_message ~written ~linkage =
  if same_ident written linkage then
    Printf.sprintf
      "%s is a LINKAGE item (read-only transaction input); MOVE it into \
       a WORKING-STORAGE item and write that."
      written
  else
    Printf.sprintf
      "%s redefines LINKAGE item %s (read-only transaction input); MOVE \
       it into a WORKING-STORAGE item and write that."
      written linkage

(** [refuse_linkage_write_at ctx ~target ~written ~linkage] raises the
    located CBL-57 error for a write the site already resolved to
    LINKAGE storage (MOVE CORRESPONDING into a matching LINKAGE group,
    SET of an 88 whose parent is LINKAGE). No-op when CBL-57 is
    inactive (non-Cardano target). *)
let refuse_linkage_write_at ctx ~target ~written ~linkage =
  if ctx.cbl57_active then
    Error.raise
      (Error.LinkageWrite
         ( write_operand_loc ctx ~target,
           linkage_refusal_message ~written ~linkage ))

(** [check_write_target ctx ~target name]: WS-first, for writes the
    lowering binds through the WS-only [lookup_var] — the INSPECT
    TALLYING counter and REPLACING target, the PERFORM VARYING
    counter, the SET 88 parent (same WS-first merge). A WS item of
    that name is a WS write (allowed even when a LINKAGE item shares
    the spelling — the review's INSPECT WS-shadow probes); otherwise a
    LINKAGE-denoting name is refused. *)
let check_write_target ctx ~target name =
  if ctx.cbl57_active then
    match classify_write_target ctx name with
    | Linkage base ->
        refuse_linkage_write_at ctx ~target ~written:name ~linkage:base
    | Local ->
        (* Loop accumulators and the linkage-leaf read cache also sit
           in [local_overrides]: a LINKAGE-denoting name there that is
           not a genuine iteration binder is a lost-write vehicle, not
           a local — refuse it. (A WS item of that name is a WS write
           and stays allowed.) *)
        (match linkage_base_of ctx name with
        | Some base
          when (not (ws_entry_exists ctx name))
               && not (is_iteration_binder ctx name) ->
            refuse_linkage_write_at ctx ~target ~written:name ~linkage:base
        | _ -> ())
    | WorkingStorage | Undeclared -> ()

(** [check_plain_write_target ctx ~target name]: for every other
    value-write position (MOVE/ADD/SUBTRACT/COMPUTE/STRING/UNSTRING
    destinations, pointers and tallyings, SET index, CALL RETURNING,
    MATCHING binds). Plain reads resolve a WORKING-STORAGE/LINKAGE
    collision LINKAGE-first (later reads re-resolve the script-context
    field chain), so a plain write to a LINKAGE-denoting name is lost
    whether or not a WS item shares the spelling — WS membership does
    not save it. Refuse when the REDEFINES-followed name denotes a
    LINKAGE item, unless it is a genuine iteration binder (SEARCH
    index / MAP key+value shadow consistently within the body — the
    review's search_local_write / map_local_write probes). *)
let check_plain_write_target ctx ~target name =
  if ctx.cbl57_active then
    match linkage_base_of ctx name with
    | Some base when not (is_iteration_binder ctx name) ->
        refuse_linkage_write_at ctx ~target ~written:name ~linkage:base
    | _ -> ()

(** [check_set_parent_write ctx ~target cond parent]: the SET lowering
    writes the 88 condition's parent flag (resolved through the same
    WS-first [condition_values] merge the lowering uses, which the
    caller passes as [parent]); refuse with the SET message form when
    that parent classifies as LINKAGE storage. *)
let check_set_parent_write ctx ~target cond parent =
  let refuse base =
    Error.raise
      (Error.LinkageWrite
         ( write_operand_loc ctx ~target,
           Printf.sprintf
             "%s sets LINKAGE item %s (read-only transaction input); \
              MOVE it into a WORKING-STORAGE item and write that."
             cond base ))
  in
  if ctx.cbl57_active then
    match classify_write_target ctx parent with
    | Linkage base -> refuse base
    | Local -> (
        (* Same lost-accumulator hole as [check_write_target]: a
           LINKAGE-denoting accumulator parent is refused. *)
        match linkage_base_of ctx parent with
        | Some base
          when (not (ws_entry_exists ctx parent))
               && not (is_iteration_binder ctx parent) ->
            refuse base
        | _ -> ())
    | WorkingStorage | Undeclared -> ()

(** CBL-61 (user decision 2026-10-25): a data name declared in both
    WORKING-STORAGE and LINKAGE is a located compile error on the
    Cardano target (same gate as CBL-57; Midnight unaffected).

    Either section alone resolves an unqualified name, but the two
    resolutions disagree (plain reads resolve LINKAGE-first while the
    WS-only [lookup_var] resolves WS-first), so the name is
    ambiguous. The check runs on declarations, before lowering, so it
    fires before any CBL-57 refusal of that name.

    Name equality is the compiler's own [same_ident]
    (case-insensitive: COBOL names are case-insensitive, DEF-B-10).
    Only [DataDescription] entries count, at any level including
    LINKAGE 01 record names; [ConditionName] (88-level) entries are not
    data names, and FILLER (any case) is excluded. One diagnostic per
    clashing name, in WORKING-STORAGE source order (by each name's
    first WORKING-STORAGE declaration): declarations are grouped by
    case-insensitive name, so a name declared twice in one section
    still raises exactly one diagnostic (finding R5-1). Each diagnostic
    is located at the FIRST LINKAGE declaration of its name, spelled as
    the first WORKING-STORAGE declaration spells it, and names EVERY
    declaration of that name in both sections, each list in declaration
    order. The later declaration is always the LINKAGE one: the grammar
    fixes the DATA DIVISION section order (WORKING-STORAGE before
    LINKAGE in [data_division]), so in the parser's production order
    after COPY expansion every LINKAGE declaration follows every
    WORKING-STORAGE declaration. Line/column comparison across files
    would misorder COPY-book declarations (finding R4-1), so no line
    number is ever compared. *)
let ws_linkage_declared_names entries =
  let rec walk acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let acc =
              if same_ident desc.name "FILLER" then acc
              else (desc.name, entry.loc) :: acc
            in
            walk acc desc.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  List.rev (walk [] entries)

let check_ws_linkage_clashes ~cbl57_active data_div =
  if cbl57_active then (
    let ws_names =
      ws_linkage_declared_names data_div.node.working_storage
    in
    let linkage_names =
      List.concat_map
        (fun (record_name, record_loc, entries) ->
          let record =
            if same_ident record_name "FILLER" then []
            else [ (record_name, record_loc) ]
          in
          record @ ws_linkage_declared_names entries)
        data_div.node.linkage_records
    in
    (* Group declarations by case-insensitive name ([same_ident]),
       keeping first-appearance order of groups and declaration order
       within each group. One clashing spelling declared twice in one
       section is still one name (finding R5-1). *)
    let group_by_ident decls =
      List.fold_left
        (fun groups (name, loc) ->
          let rec add = function
            | [] -> [ (name, [ loc ]) ]
            | ((first, locs) as group) :: rest ->
                if same_ident first name then (first, locs @ [ loc ]) :: rest
                else group :: add rest
          in
          add groups)
        [] decls
    in
    let ws_groups = group_by_ident ws_names in
    let linkage_groups = group_by_ident linkage_names in
    (* A single-location section keeps today's exact text (`(9:3)` or
       its file-qualified form); several locations join with ", ". *)
    let render_list ~here locs =
      "("
      ^ String.concat ", "
          (List.map
             (fun loc ->
               if String.equal loc.filename here then
                 Printf.sprintf "%d:%d" loc.line_start loc.col_start
               else
                 Printf.sprintf "%s:%d:%d" loc.filename loc.line_start
                   loc.col_start)
             locs)
      ^ ")"
    in
    (* The LINKAGE declaration is always the later one (see the doc
       comment above). One diagnostic per clashing name (decision A as
       refined for R5-1): located at the FIRST LINKAGE declaration of
       that name, spelled as the first WORKING-STORAGE declaration
       spells it, naming EVERY declaration of that name in both
       sections, each list in declaration order. Diagnostics stay
       ordered by the first WORKING-STORAGE declaration of each
       name. *)
    let clashes =
      List.filter_map
        (fun (ws_name, ws_locs) ->
          match
            List.find_opt
              (fun (linkage_name, _) -> same_ident linkage_name ws_name)
              linkage_groups
          with
          | None -> None
          | Some (_, linkage_locs) ->
              let linkage_loc = List.hd linkage_locs in
              Some
                ( linkage_loc,
                  Printf.sprintf
                    "%s is declared in both WORKING-STORAGE %s and \
                     LINKAGE %s; rename one (an unqualified %s is \
                     ambiguous)."
                    ws_name
                    (render_list ~here:linkage_loc.filename ws_locs)
                    (render_list ~here:linkage_loc.filename linkage_locs)
                    ws_name ))
        ws_groups
    in
    (match clashes with
    | [] -> ()
    | _ -> Error.raise (Error.DuplicateWsLinkage clashes)))

(** Lane 37 round 6 (controller decision 1 + user decision
    2026-10-27 "Located error, like COBOL"): CBL-76 — a numeric item
    (PIC 9 / S9, any digits, any level, WORKING-STORAGE and LINKAGE)
    with a NON-NUMERIC VALUE (alphanumeric literal, hex literal,
    SPACE/SPACES, LOW-VALUE(S)) is a located compile error on the
    Cardano target, located at the VALUE literal:
    [p.cabol:7:27: error: [CBL-76] numeric item N (PIC 9(3)) cannot
    have the alphanumeric VALUE "A,B"; hint: use VALUE 42, or declare
    N PIC X(3)].

    Still legal: numeric literals, ZERO/ZEROS/ZEROES, VALUE on PIC X,
    and REDEFINES aliases without their own VALUE (a PIC 9 REDEFINES
    over PIC X storage stays byte-backed and keeps base behavior).
    It removes the round-2 B3/B4 shapes and the R3 F1-second-half/F4
    shapes by construction: no accepted program declares a numeric
    item whose initial VALUE binds bytes.

    The VALUE literal carries no span (the parser records the entry
    span from the name to the DOT, and the lane adds no grammar/AST
    edits), so the check re-reads the declaring file and slices the
    literal out of the entry span (quoted regions blanked first, so
    the word VALUE inside a literal cannot match; the clause keyword
    is the last VALUE word before the entry's final DOT). Columns
    follow the codebase-wide convention (1-based lines, 0-based
    columns, as [Lsp_protocol.range_of_loc] documents). When the file
    cannot be read (LSP unsaved buffer, synthesized filename), the
    check falls back to the declaration entry location and renders
    the VALUE from the AST — still located, coded, and ranged. *)

(** True iff [pic] is a numeric picture in the classifier's sense:
    no alphanumeric position (checked first, like the classifier),
    with a 9 digit. *)
let cbl76_numeric_pic pic =
  let has c = String.contains pic c in
  (not (has 'X' || has 'x' || has 'A' || has 'a')) && has '9'

(** True iff [value] binds bytes rather than an integer — the exact
    negation of [ws_desc_binds_integer]'s VALUE case (usage examined
    separately: a non-numeric VALUE is refused whatever the usage). *)
let cbl76_value_is_non_numeric = function
  | Some (OpLiteral _) -> true
  | Some (OpIdentifier id) -> (
      match String.uppercase_ascii id with
      | "LOW-VALUE" | "LOW-VALUES" -> true
      | _ -> false)
  | _ -> false

(** True iff [desc] violates CBL-76: a numeric PIC with a non-numeric
    VALUE, except a REDEFINES alias without its own VALUE (it reads
    the base's storage and stays byte-backed). *)
let cbl76_violates (desc : data_description) =
  (desc.redefines = None || desc.value <> None)
  && (match desc.picture with
     | Some pic -> cbl76_numeric_pic pic
     | None -> false)
  && cbl76_value_is_non_numeric desc.value

(** A CBL-76 candidate: either a numeric item with a non-numeric
    VALUE, or an 88-level condition name under a numeric conditional
    variable (controller addendum A, 2026-10-27: COBOL refuses an
    alphanumeric condition value on a numeric conditional; today [IF
    name] faults "Expected bytestring constant"). Whether the 88's
    VALUE is non-numeric is decided from the source slice at report
    time — the AST cannot tell [VALUE "1"] from [VALUE 1] (both reach
    [cn_value] as ["1"]). The parent description supplies the item
    name and picture for the message. *)
type cbl76_violation =
  | Cbl76_item of Cabol_common.Ast.loc * data_description
  | Cbl76_cond of Cabol_common.Ast.loc * data_description * condition_name

(** All CBL-76 candidates in document order: WORKING-STORAGE entries,
    then every LINKAGE record's entries; each item before its own
    88s, each 88 before the next nested item (pre-order). *)
let cbl76_collect_violations ws_entries linkage_records =
  let parent_is_numeric (desc : data_description) =
    match desc.picture with
    | Some pic -> cbl76_numeric_pic pic
    | None -> false
  in
  let rec scan_entries entries =
    List.concat_map
      (fun (entry : data_entry node) ->
        match entry.node with
        | ConditionName _ -> []
        | DataDescription d ->
            let here =
              if cbl76_violates d then [ Cbl76_item (entry.loc, d) ]
              else []
            in
            let conds =
              if parent_is_numeric d then
                List.filter_map
                  (fun (sub : data_entry node) ->
                    match sub.node with
                    | ConditionName cn ->
                        Some (Cbl76_cond (sub.loc, d, cn))
                    | DataDescription _ -> None)
                  d.subordinates
              else []
            in
            here @ conds @ scan_entries d.subordinates)
      entries
  in
  let ws = scan_entries ws_entries in
  let linkage =
    List.concat_map
      (fun (_, _, entries) -> scan_entries entries)
      linkage_records
  in
  ws @ linkage

(** True iff the 88's VALUE is non-numeric — from the AST alone
    (controller decision 2): [cn_value] is the literal's TEXT, so
    [VALUE "1"] (same AST as [VALUE 1]) stays legal exactly as the
    base compares it as the integer, and only a [cn_value] that is
    not the text of an integer literal refuses. (Backlog: the AST
    does not record the literal kind.) *)
let cbl76_cond_value_is_non_numeric (cn : condition_name) =
  match int_of_string_opt cn.cn_value with
  | Some _ -> false
  | None -> true

(** Read the whole file as lines, or [None] when it cannot be read. *)
let cbl76_read_lines filename =
  try
    let ic = open_in filename in
    let rec go acc =
      match input_line ic with
      | line -> go (line :: acc)
      | exception End_of_file -> close_in ic; List.rev acc
    in
    Some (go [])
  with Sys_error _ -> None

(** Entry-relative text of the declaration span, or [None] when the
    span does not fit the file lines. *)
let cbl76_entry_text lines
    (entry_loc : Cabol_common.Ast.loc) =
  let ls = entry_loc.line_start and le = entry_loc.line_end in
  let total = List.length lines in
  if ls < 1 || le < ls || le > total then None
  else
    let arr = Array.of_list lines in
    let first = arr.(ls - 1) and last = arr.(le - 1) in
    if
      entry_loc.col_start > String.length first
      || entry_loc.col_end > String.length last
    then None
    else if ls = le then
      Some
        (String.sub first entry_loc.col_start
           (entry_loc.col_end - entry_loc.col_start))
    else
      let buf = Buffer.create 128 in
      Buffer.add_substring buf first entry_loc.col_start
        (String.length first - entry_loc.col_start);
      Buffer.add_char buf '\n';
      for i = ls to le - 2 do
        Buffer.add_string buf arr.(i);
        Buffer.add_char buf '\n'
      done;
      Buffer.add_substring buf last 0 entry_loc.col_end;
      Some (Buffer.contents buf)

(** Absolute (line, col) of the entry-relative [offset] in [text]:
    lines 1-based, columns 0-based (the codebase convention). *)
let cbl76_offset_pos entry_loc text offset =
  let line = ref entry_loc.line_start in
  let bol = ref 0 in
  let i = ref 0 in
  while !i < offset && !i < String.length text do
    if text.[!i] = '\n' then begin
      incr line;
      bol := !i + 1
    end;
    incr i
  done;
  let col_base = if !line = entry_loc.line_start then entry_loc.col_start else 0 in
  (!line, col_base + (offset - !bol))

(** Skip one gap unit (whitespace, a [*>] or full-line [*]
    comment, or a standalone IS word) at [i] in the entry fragment
    [text], mirroring the lexer's comment rules ([*>] anywhere; a
    bare [*] only as the first non-whitespace character of its
    line, which after a VALUE token can only start a comment —
    anything else there is a syntax error, and the entry parsed).
    Returns the advanced offset, or [None] when no gap unit starts
    at [i]. *)
let cbl76_skip_gap text i =
  let n = String.length text in
  if i >= n then None
  else
    let c = text.[i] in
    if c = ' ' || c = '\t' || c = '\n' || c = '\r' then
      Some (i + 1)
    else if
      c = '*' && i + 1 < n && text.[i + 1] = '>'
    then begin
      let j = ref (i + 2) in
      while !j < n && text.[!j] <> '\n' do
        incr j
      done;
      Some !j
    end
    else if c = '*' then begin
      (* Full-line comment iff only whitespace precedes it on its
         line. *)
      let k = ref (i - 1) in
      while !k >= 0
            && (text.[!k] = ' ' || text.[!k] = '\t' || text.[!k] = '\r')
      do
        decr k
      done;
      let at_line_start = !k < 0 || text.[!k] = '\n' in
      if at_line_start then begin
        let j = ref (i + 1) in
        while !j < n && text.[!j] <> '\n' do
          incr j
        done;
        Some !j
      end
      else None
    end
    else
      let is_word c =
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9') || c = '_' || c = '-'
      in
      if
        (c = 'I' || c = 'i')
        && i + 1 < n
        && (text.[i + 1] = 'S' || text.[i + 1] = 's')
        && (i + 2 >= n || not (is_word text.[i + 2]))
      then Some (i + 2)
      else None

(** The VALUE literal's relative extent in the entry fragment
    [text], via the existing lexer (read-only use of the [token]
    function): token identity decides (comments are skipped and
    quotes handled exactly as the parser handles them, so a
    comment's [VALUE "a"] can never be mistaken for the real
    literal), while positions are anchored end-first. Only
    [lex_curr_p] (the token END) is trustworthy — the lexer's
    multi-part string/hex rules clobber [lex_start_p] — and the
    entry parsed, so between the LAST VALUE's end and the
    literal's end there is only gap (whitespace, comments, an
    optional IS). The literal starts where the gap scan from the
    VALUE end stops; its end is the lexer's token end (extended
    over the number for a leading MINUS). Returns [None] when the
    fragment does not lex to a VALUE literal (the caller falls back
    to the entry location). Any lexer failure means [None] — never
    a wrong location; per the lexer's M7 contract this uses
    [from_string]/[next_token], whose global state the next parse
    resets. *)
let cbl76_lex_literal entry_loc text =
  let module L = Cabol_parser.Lexer in
  let module P = Cabol_parser.Parser in
  try
    let lexbuf = L.from_string entry_loc.Cabol_common.Ast.filename text in
    let toks = ref [] in
    let budget = ref (String.length text * 2 + 10) in
    let finished = ref false in
    while not !finished && !budget > 0 do
      decr budget;
      let tok = L.next_token lexbuf in
      if tok = P.EOF then finished := true
      else
        toks := (tok, lexbuf.Lexing.lex_curr_p.Lexing.pos_cnum) :: !toks
    done;
    let toks = List.rev !toks in
    let last_vi = ref (-1) in
    let value_end = ref (-1) in
    List.iteri
      (fun i (tok, e) ->
        if tok = P.VALUE then (last_vi := i; value_end := e))
      toks;
    if !last_vi < 0 then None
    else
      let ntoks = List.length toks in
      let at j = if j < ntoks then Some (List.nth toks j) else None in
      (* The literal is the first non-IS token after VALUE; a
         leading MINUS extends over the number that follows. *)
      let lit_end =
        match at (!last_vi + 1) with
        | Some (tok, _) when tok = P.IS -> (
            match at (!last_vi + 2) with
            | Some (tok2, e2) when tok2 = P.MINUS -> (
                match at (!last_vi + 3) with
                | Some (_, e3) -> Some e3
                | None -> Some e2)
            | Some (_, e2) -> Some e2
            | None -> None)
        | Some (tok, e) when tok = P.MINUS -> (
            match at (!last_vi + 2) with
            | Some (_, e2) -> Some e2
            | None -> Some e)
        | Some (_, e) -> Some e
        | None -> None
      in
      (match lit_end with
      | None -> None
      | Some e ->
          let i = ref !value_end in
          let stop = ref false in
          while !i < e && !i < String.length text && not !stop do
            match cbl76_skip_gap text !i with
            | Some j -> i := j
            | None -> stop := true
          done;
          if !i >= 0 && !i < e && e <= String.length text then
            Some (!i, e)
          else None)
  with _ -> None

(** The VALUE literal's location and source spelling for the entry at
    [entry_loc]: the lexer-found literal span when the file reads,
    else the entry location with [None] (the caller renders the
    VALUE from the AST). Only the first error is needed, so the
    file is read lazily here. *)
let cbl76_value_loc entry_loc =
  match cbl76_read_lines entry_loc.Cabol_common.Ast.filename with
  | None | Some [] -> (entry_loc, None)
  | Some lines -> (
      match cbl76_entry_text lines entry_loc with
      | None -> (entry_loc, None)
      | Some text -> (
          match cbl76_lex_literal entry_loc text with
          | None -> (entry_loc, None)
          | Some (lit_start, lit_end) ->
              let line1, col1 =
                cbl76_offset_pos entry_loc text lit_start
              in
              let line2, col2 =
                cbl76_offset_pos entry_loc text lit_end
              in
              ( {
                  Cabol_common.Ast.filename = entry_loc.Cabol_common.Ast.filename;
                  line_start = line1;
                  line_end = line2;
                  col_start = col1;
                  col_end = col2;
                },
                Some (String.sub text lit_start (lit_end - lit_start)) )))

(** Fallback VALUE rendering from the AST (file unreadable). *)
let cbl76_value_fallback = function
  | Some (OpLiteral s) -> Printf.sprintf "%S" s
  | Some (OpIdentifier id) -> id
  | _ -> "?"

(** CBL-76 (user decision 2026-10-27 + controller decision 2):
    refuse the first numeric item with a non-numeric VALUE, or
    the first 88-level condition name with a non-numeric VALUE
    under a numeric conditional variable — on the Cardano target
    only (the Midnight lowering is untouched). Runs on
    declarations before the data-division lowering (hence before
    the PIC/VALUE width check, so a numeric item with a text VALUE
    reports CBL-76 at the literal), right after the CBL-61 clash
    check. Acceptance comes
    ONLY from the AST (item VALUE: [OpLiteral] vs [OpInteger];
    88 VALUE: [cn_value] integer text or not); the source only
    locates the literal, via the existing lexer. *)
let check_cbl76_numeric_values ~cbl57_active data_div =
  if cbl57_active then (
    let rec first candidates =
      match candidates with
      | [] -> ()
      | Cbl76_item (entry_loc, desc) :: _ ->
          let loc, spelling = cbl76_value_loc entry_loc in
          let value_text =
            match spelling with
            | Some s -> s
            | None -> cbl76_value_fallback desc.value
          in
          let pic =
            match desc.picture with Some p -> p | None -> "9"
          in
          Error.raise
            (Error.StringRule
               ( loc,
                 "CBL-76",
                 Printf.sprintf
                   "numeric item %s (PIC %s) cannot have the alphanumeric \
                    VALUE %s; hint: use VALUE 42, or declare %s PIC X(3)"
                   desc.name pic value_text desc.name ))
      | Cbl76_cond (entry_loc, parent, cn) :: rest ->
          let loc, spelling = cbl76_value_loc entry_loc in
          if cbl76_cond_value_is_non_numeric cn then
            let value_text =
              match spelling with
              | Some s -> s
              | None -> Printf.sprintf "%S" cn.cn_value
            in
            let pic =
              match parent.picture with Some p -> p | None -> "9"
            in
            Error.raise
              (Error.StringRule
                 ( loc,
                   "CBL-76",
                   Printf.sprintf
                     "condition %s of numeric item %s (PIC %s) cannot have \
                      the alphanumeric VALUE %s; hint: use a numeric \
                      VALUE, or declare %s PIC X(n)"
                     cn.cn_name parent.name pic value_text parent.name ))
          else first rest
    in
    first
      (cbl76_collect_violations data_div.node.working_storage
         data_div.node.linkage_records))

(** Lane 37 round 7 (controller decision 1): ONE classifier,
    allow-list. [operand_runtime_kind] is the only kind answer on
    the STRING/UNSTRING/LENGTH OF paths; the pre-pass feeds it. A
    PIC 9 declaration is never taken as proof of an integer — every
    fact below is keyed by STORAGE (the binding the lowering
    reads, via the shared resolver): a REDEFINES alias and its
    base share one storage, so a write through either name is a
    write to the storage and an alias read classifies by the
    storage.

    The allow-list (each proven source with the lowering seam that
    decides the stored representation):

    - integer literal ([OpInteger]; [scalar_default] binds [VInt]).
    - arithmetic results: [COMPUTE] with an operator ([AEBinary];
      transform.ml COMPUTE dispatch [~2305]: [PAdd]/[PSub]/[PMul]/
      [PDiv] fault on bytes rather than store them), [ADD]/[SUBTRACT]
      destinations (transform.ml ADD/SUBTRACT dispatches: [PAdd]/
      [PSub] of the current value), and [LENGTH OF] ([AELengthOf]
      always yields an integer).
    - [PERFORM VARYING] counter with integer [FROM] and [BY]
      (transform_perform.ml [transform_perform_varying ~577]: the
      counter binds the FROM term verbatim first, stepped by BY).
    - [INSPECT TALLYING] counters and STRING/UNSTRING pointer and
      [TALLYING] destinations: integers by construction.
    - [MOVE]/[MOVE WITH DISCLOSURE]/bare-[COMPUTE]/[SET] index
      [TO] from an operand that itself classifies [Int].
    - [SET] condition: the parent flag takes the 88's VALUE —
      proven [Int] iff [cn_value] parses as an integer.
    - [EVALUATE MATCHING] arm binds (transform.ml
      [transform_evaluate_matching ~6343]): PIC-directed unwraps
      of the bind's own declaration — the PIC-directed conversion
      the lowering performs at the bind (transform.ml
      [transform_evaluate_matching]'s [unwrap_for_bind]): a MAP-OF
      name binds raw Data; otherwise the WS-first declaration's own
      picture decides (uppercase X/A unwraps to bytes, a picture
      containing '9' to integer); PIC-less and undeclared names bind
      raw Data. Mirrored exactly ([lane37_match_bind_proof]).
    - [MOVE CORRESPONDING] leaves (transform.ml
      [transform_move_corresponding ~6475]): per-leaf verbatim
      rebinds — the destination leaf proves the source leaf's
      kind. The leaf walk mirrors the lowering's
      [collect_leaf_names] exactly (an 88-carrying item contributes
      no leaf there either).
    - text literals ([OpLiteral]; [Bytes]) and [STRING INTO]
      targets (transform.ml [~3241]: byte strings) prove [Bytes].
    - [TRUE]/[FALSE] literals and the allow-listed Bool builtins
      ([lane37_bool_function]) prove [Bool].
    - a list-initial table ([OCCURS n], [n > 0]) with every write to
      the unsubscripted name storing a proven list (a copy of a
      [List]-proven operand) proves [List]; any scalar write to the
      unsubscripted name drops it ([lane37_list_candidate]).
    - binder-observed reads: a [SEARCH VARYING] index ([ScopeSearch])
      observes the position's [VInt] literal ([Int]); a [PERFORM
      VARYING] counter ([ScopeCounter]) observes [Int] iff FROM and
      BY both carry [Int]; a PIC-converted [EVALUATE MATCHING] bind
      ([ScopeMatch]) observes its conversion proof. Reads resolve
      through the lowering's own resolver with the lowering's own
      override spellings (exact case, exact qualification), and a
      binder entry proves only while no write in the program targets
      its bound variable ([lane37_entry_live]).

    Everything else is [Unknown]: [FUNCTION] results not proven,
    [CALL ... RETURNING], MAP key/value binders and copies of them,
    LINKAGE/DATA leaves unless a proven rule covers them (the
    LINKAGE PIC rule in [operand_runtime_kind]), table elements
    (element reads/writes are Data-list machinery),
    [UNSTRING INTO] targets, [INSPECT]/[INSPECT REPLACING]
    targets, and any statement not listed above (no [INITIALIZE]
    statement exists in CABOL; [GOBACK]/[ACCEPT]/[DISPLAY]/[EXIT]/
    [CONTINUE]/[VALIDATE]/[ASSERT]/[REJECT] store nothing; [IF]/
    [EVALUATE]/[SEARCH]/[PERFORM] bodies recurse; [PERFORM
    PARAGRAPH]/[THRU] add nothing — every paragraph is walked, so
    every store is live).

    Provenance is a greatest fixpoint over storages: start with
    every candidate storage proven, drop any storage with a write
    that is not proven under the current sets, repeat until
    stable. A missed case costs a decided digit, never a changed
    base success or a wrong refusal: [Unknown] always means base
    behavior on lane 37 (read the value as-is) and no refusal on
    lanes 36/38. *)

(** Lane 37 round 7: STORAGE keys. A storage is the binding the
    lowering reads, keyed by REDEFINES-equivalence, not by bare
    name: a REDEFINES alias and its ultimate base share one key,
    so a write through either name is a write to the storage and
    an alias read classifies by the storage; same-named items in
    different records (the R6 F2 shape) stay DISTINCT storages, so
    a qualified read answers from its own winning declaration.
    Keys encode the immediate parent record
    ([upper-record ^ "\x00" ^ upper-name], ["" ] for top-level);
    an alias takes its ultimate base's key. The case-sensitive
    assoc walk mirrors
    [transform_identifier]/[redefines_splice_write] exactly
    (cycle-guarded); everything is uppercased after. *)
let lane37_key_join record name = record ^ "\x00" ^ name

(** The immediate parent record name of the description [d]
    ([""] for top-level items), by physical identity: [d] comes
    from the same post-desugar trees the resolver scans, so [==]
    finds its exact node. *)
let lane37_record_of_desc ctx (d : data_description) =
  let rec scan record entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription dd when dd == d -> Some record
        | DataDescription dd -> scan dd.name dd.subordinates
        | ConditionName _ -> None)
      entries
  in
  match scan "" ctx.working_storage_entries with
  | Some record -> String.uppercase_ascii record
  | None -> ""

(** The immediate parent record of the LAST pre-order WS match
    of [name] ([""] for a top-level item), or [None] when [name]
    denotes no WS item. *)
let lane37_record_of_name ctx name =
  let want = String.uppercase_ascii name in
  let rec scan record entries best =
    List.fold_left
      (fun best entry ->
        match entry.node with
        | DataDescription dd when String.uppercase_ascii dd.name = want ->
            Some record
        | DataDescription dd -> scan dd.name dd.subordinates best
        | ConditionName _ -> best)
      best entries
  in
  match scan "" ctx.working_storage_entries None with
  | Some record -> Some (String.uppercase_ascii record)
  | None -> None

(** The storage key of the description [d] whose immediate parent
    record is [record] ([None] when unknown — then scanned by
    identity). *)
let lane37_key_of_desc ctx record_opt (d : data_description) =
  let upper_name = String.uppercase_ascii d.name in
  match List.assoc_opt d.name ctx.redefines with
  | Some _ ->
      (* A REDEFINES alias: the ultimate base's key. The base
         record is whatever the base's own binding uses (top-level
         in practice); a base with no WS description leaves a key
         no storage holds (LINKAGE bases read [Unknown]). *)
      let base = follow_redefines ctx d.name in
      let base_upper = String.uppercase_ascii base in
      let base_record =
        match lane37_record_of_name ctx base with
        | Some record -> record
        | None -> ""
      in
      lane37_key_join base_record base_upper
  | None ->
      let record =
        match record_opt with
        | Some record -> String.uppercase_ascii record
        | None -> lane37_record_of_desc ctx d
      in
      lane37_key_join record upper_name

(** True iff [pic] is an alphanumeric slot (PIC X/A,
    case-insensitive) — the same rule [Transform.string_pic_is_alpha]
    uses on the classifier side. *)
let lane37_pic_is_alpha pic =
  String.contains pic 'X' || String.contains pic 'x'
  || String.contains pic 'A' || String.contains pic 'a'

(** True iff [d] has the scalar shape provenance can reason about:
    no DATA children (an 88 child is fine), no OCCURS, no MAP-OF,
    not optional, DISPLAY usage. Groups, tables, USAGE DATA/BINARY
    and friends keep today's lowering (base behavior) and never
    prove a kind. *)
let lane37_scalar_shape (d : data_description) =
  (not (has_data_children d))
  && d.occurs = None && (not d.occurs_dynamic)
  && d.map_of = None && (not d.optional_item)
  && (match d.usage with None | Some Display -> true | _ -> false)

(** True iff [d] may start proven [Int]: scalar shape, an integer
    initial binding ([ws_desc_binds_integer], the exact mirror of
    [Transform_perf.scalar_default]), and a numeric picture or no
    picture (the PIC 9/S9 gate for the [Int] answer lives in
    [operand_runtime_kind]; the PIC-less case feeds the CBL-73 /
    delimiter tier-2 rules). *)
let lane37_int_candidate (d : data_description) =
  lane37_scalar_shape d && ws_desc_binds_integer d
  && (match d.picture with
     | Some pic -> cbl76_numeric_pic pic
     | None -> true)

(** True iff [d] may start proven [Bytes]: scalar shape, a bytes
    initial binding, and an alphanumeric picture or no picture. *)
let lane37_bytes_candidate (d : data_description) =
  lane37_scalar_shape d && not (ws_desc_binds_integer d)
  && (match d.picture with
     | Some pic -> lane37_pic_is_alpha pic
     | None -> true)

(** No WS storage ever proves [Bool]: an [OpBool] VALUE binds
    integer 0 ([scalar_default]'s [Some _] case), so no initial
    binding is a Bool. [Bool] answers come only from [TRUE]/[FALSE]
    literals and the allow-listed Bool builtins. The fixpoint keeps
    the (always empty) Bool set so the write rule holds uniformly. *)

(** Lane 37 round 7: the proven-[Bool] FUNCTION allow-list.
    Every name below evaluates to a UPLC Bool on every path
    (verify* / comparison primops); every other FUNCTION result is
    [Unknown] (the builtin table mixes integers, bytestrings, bools
    and Data). Both hyphen and underscore spellings, as in the
    [OpFunctionCall] table. *)
let lane37_bool_function fname =
  match String.uppercase_ascii fname with
  | "VERIFY-ED25519" | "VERIFY_ED25519"
  | "VERIFY-ED25519-SIGNATURE" | "VERIFY_ED25519_SIGNATURE"
  | "VERIFY-ECDSA-SECP256K1-SIGNATURE" | "VERIFY_ECDSA_SECP256K1_SIGNATURE"
  | "VERIFY-SCHNORR-SECP256K1-SIGNATURE"
  | "VERIFY_SCHNORR_SECP256K1_SIGNATURE" -> true
  | "EQ-BYTESTRING" | "EQ_BYTESTRING" | "EQUALS-BYTESTRING"
  | "EQUALS_BYTESTRING" | "EQ-BYTES" | "EQ_BYTES" | "EQUALS-BYTES"
  | "EQUALS_BYTES" -> true
  | "LT-BYTESTRING" | "LT_BYTESTRING" | "LESS-THAN-BYTESTRING"
  | "LESS_THAN_BYTESTRING" | "LT-BYTES" | "LT_BYTES"
  | "LESS-THAN-BYTES" | "LESS_THAN_BYTES" -> true
  | "LE-BYTESTRING" | "LE_BYTESTRING" | "LESS-THAN-EQUALS-BYTESTRING"
  | "LESS_THAN_EQUALS_BYTESTRING" | "LESS-THAN-OR-EQUAL-BYTESTRING"
  | "LESS_THAN_OR_EQUAL_BYTESTRING" | "LESS-THAN-EQUAL-BYTESTRING"
  | "LESS_THAN_EQUAL_BYTESTRING" | "LE-BYTES" | "LE_BYTES"
  | "LESS-THAN-EQUALS-BYTES" | "LESS_THAN_EQUALS_BYTES"
  | "LESS-THAN-OR-EQUAL-BYTES" | "LESS_THAN_OR_EQUAL_BYTES"
  | "LESS-THAN-EQUAL-BYTES" | "LESS_THAN_EQUAL_BYTES" -> true
  | "EQ-INTEGER" | "EQ_INTEGER" | "EQUALS-INTEGER" | "EQUALS_INTEGER"
  | "LT-INTEGER" | "LT_INTEGER" | "LESS-THAN-INTEGER"
  | "LESS_THAN_INTEGER" | "LE-INTEGER" | "LE_INTEGER"
  | "LESS-THAN-EQUALS-INTEGER" | "LESS_THAN_EQUALS_INTEGER"
  | "LESS-THAN-OR-EQUAL-INTEGER" | "LESS_THAN_OR_EQUAL_INTEGER"
  | "LESS-THAN-EQUAL-INTEGER" | "LESS_THAN_EQUAL_INTEGER" -> true
  | "EQ-DATA" | "EQ_DATA" | "EQUALS-DATA" | "EQUALS_DATA"
  | "DATA-EQUALS" | "DATA_EQUALS" -> true
  | _ -> false

(** The storage key a [ws_read] resolution reads, or [None]
    when the read is not a WS scalar storage (linkage /
    script-param / local / element / fault reads never prove).
    REDEFINES aliases resolve to their ultimate base key, so an
    alias read classifies by the storage; same-named items in
    different records keep distinct keys (R6 F2). *)
let lane37_key_of_rd ctx rd =
  match rd with
  | WsBare (Some d) -> Some (lane37_key_of_desc ctx None d)
  | WsQualified (record_name, d) ->
      Some (lane37_key_of_desc ctx (Some record_name) d)
  | WsAlias { base_name; _ } ->
      let base = follow_redefines ctx base_name in
      let base_record =
        match lane37_record_of_name ctx base with
        | Some record -> record
        | None -> ""
      in
      Some
        (lane37_key_join base_record (String.uppercase_ascii base))
  | WsLocal _ | WsScriptParam _ | WsLinkage _ | WsBare None
  | WsFaultFieldNotFound _ | WsFaultUnresolved _ | WsUndeclared ->
      None

(** All storage keys a write to the bare spelling [name] may
    land on: the key of every WS description so named, in any
    record (the lowering writes the winning binding, which
    flow-insensitive analysis cannot name). A REDEFINES alias's
    own description keys to its base, so both land together.
    Over-marking only ever drops a proof (safe); keys with no
    candidate storage are ignored by the fixpoint. *)
let lane37_write_keys ctx name =
  let rec scan record entries acc =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d ->
            let acc =
              if same_ident d.name name then
                lane37_key_of_desc ctx (Some record) d :: acc
              else acc
            in
            scan d.name d.subordinates acc
        | ConditionName _ -> acc)
      acc entries
  in
  List.sort_uniq String.compare
    (scan "" ctx.working_storage_entries [])

(** The storage key the operand [op] reads under the plain shared
    resolution (the pre-pass context carries no overrides, so this
    is the resolution the lowering starts from). [None] for
    non-storage reads. *)
let lane37_storage_key_of_operand ctx op =
  lane37_key_of_rd ctx (resolve_ws_operand ctx op)

(** Names bound by iteration/binder statements in the current walk
    scope, with the proofs a read through the binding carries. Every
    entry mirrors the lowering's own binding mechanism EXACTLY — the
    same case rule (binders are case-sensitive: [k] is not [K],
    because [resolve_ws_name] consults [local_overrides] with the
    case-sensitive assoc and [lookup_var] is the identity) and the
    same qualification rule ([K OF SRCG] reads the qualified
    binding, never the index, through [resolve_ws_qualified]) — so a
    read resolves to the binder in the proof walk iff the lowering
    reads the binder there:

    - [ScopeSearch v]: [SEARCH T VARYING v] installs the identity
      override [(v, v)] ([transform_search_unrolled]). A bare read
      spelling [v] EXACTLY resolves [WsLocal v] and observes the
      position's [VInt] literal ([Int]); any other spelling misses
      the override and resolves on; a qualified read resolves
      through [resolve_ws_qualified] (never the binder).
    - [ScopeMap (k, vv)]: [PERFORM VARYING k, vv IN map] installs
      [(k, k); (vv, vv)] ([transform_perform_varying_map]); the
      bindings hold raw Data, so reads through them prove nothing.
    - [ScopeCounter (v, from_op, by_op)]: [PERFORM VARYING v]
      installs NO override — the counter binds [v] itself as the
      fix-combinator parameter. A bare read of the exact spelling
      [v] that otherwise resolves to a plain value binding
      ([WsBare]/[WsUndeclared], or a same-spelled script parameter
      the counter shadows) observes the counter: [Int] iff the FROM
      and BY operands both carry [Int] (evaluated in the ENCLOSING
      scope — FROM/BY run before the binding, exactly like the
      counter's [W_copy2] write).
    - [ScopeMatch (b, proof)]: an [EVALUATE MATCHING] arm bind of
      spelling [b] installs NO override — the arm body binds the
      exact spelling ([transform_evaluate_matching]'s
      [build_arm_body] TLet's [b]). A bare read of the exact
      spelling that otherwise resolves to a plain value binding
      observes the bind: [proof] (the PIC-directed conversion the
      lowering performs at the bind — [Some p] iff it unwraps by
      PIC, mirrored from [unwrap_for_bind]; [None] for a raw
      unconverted Data bind, which proves nothing).

    A read resolving to anything else (a qualified binding, an alias
    extraction, a LINKAGE field, a fault) never observes a binder.
    The innermost entry binding the produced variable wins — exactly
    the CPS shadowing. Entries compare structurally; two textually
    identical binders in nested scopes carry identical proofs. *)
type lane37_scope_entry =
  | ScopeSearch of string
  | ScopeMap of string * string
  | ScopeCounter of
      string * Cabol_common.Ast.operand * Cabol_common.Ast.operand
  | ScopeMatch of
      string * [ `Int | `Bytes | `Bool | `List ] option

(** Binder entries, innermost first. *)
type lane37_scope = lane37_scope_entry list

(** True iff [entry] binds the variable [v] through an
    identity-override read (SEARCH index, MAP key/value, MATCHING
    bind spelling — counters install no override). Exact spelling:
    the lowering's assoc is case-sensitive. *)
let lane37_entry_binds_override entry v =
  match entry with
  | ScopeSearch w -> String.equal w v
  | ScopeMap (k, vv) -> String.equal k v || String.equal vv v
  | ScopeCounter _ -> false
  | ScopeMatch (b, _) -> String.equal b v

(** The innermost entry binding the override variable [v], or [None]
    (a lowering-installed local the walk does not model — loop
    accumulator, linkage cache — which proves nothing). *)
let lane37_innermost_owner scope v =
  List.find_opt (fun e -> lane37_entry_binds_override e v) scope

(** The innermost counter/MATCHING entry binding the plain-produced
    variable [t] (exact spelling — the lowering TLet's the exact
    spelling), or [None]. SEARCH/MAP entries bind override
    variables, never plain-produced ones. *)
let lane37_innermost_plain scope t =
  List.find_opt
    (function
      | ScopeCounter (v, _, _) when String.equal v t -> true
      | ScopeMatch (b, _) when String.equal b t -> true
      | _ -> false)
    scope

(** The identity overrides the scope's binders install in the
    lowering, innermost first (SEARCH/MAP only — counters and
    MATCHING binds install none). *)
let lane37_scope_overrides scope =
  List.concat_map
    (function
      | ScopeSearch v -> [ (v, v) ]
      | ScopeMap (k, vv) -> [ (k, k); (vv, vv) ]
      | ScopeCounter _ | ScopeMatch _ -> [])
    scope

(** The bound variable names of [entry] (exact spellings). *)
let lane37_entry_bound_names entry =
  match entry with
  | ScopeSearch v -> [ v ]
  | ScopeMap (k, vv) -> [ k; vv ]
  | ScopeCounter (v, _, _) -> [ v ]
  | ScopeMatch (b, _) -> [ b ]

(** True iff the binder entry [entry] proves reads under [scope]:
    [entry] encloses the read, and no write in the program targets
    [entry]'s bound variable. Writes are flow-insensitive (every
    paragraph is walked, so every store is live): a write spelled
    exactly like the bound variable inside the binder's region
    changes what in-region reads observe (sibling statements write
    the binder's own TLet; an inner loop threading the name shadows
    it with an accumulator), while writes spelled otherwise write a
    different binding (the WS homonym the binder shadows, never the
    TLet). The binder's own binding writes never void it: the
    counter's [W_copy2] and a MATCHING bind's [W_always] sit at the
    enclosing scope, which does not contain the entry. *)
let lane37_entry_live writes scope entry =
  List.mem entry scope
  && (let bound = lane37_entry_bound_names entry in
      not
        (List.exists
           (fun (_, _, _, spelling) ->
             match spelling with
             | Some s -> List.exists (String.equal s) bound
             | None -> false)
           writes))

(** The proofs the operand [op] carries under the current fixpoint
    state [proofs_of] (storage key to proven proofs), the full write
    list [writes] (for the binder-void rule), and binder [scope]:
    literals and proven builtins directly; binder-observed reads
    from their scope entry (never the WS homonym — the binding
    shadows it); other WS reads from their storage's current proofs;
    everything else (LINKAGE and DATA leaves, table elements,
    unproven FUNCTION results, undeclared names) proves nothing.
    This is the ONE provenance function for the fixpoint ([W_copy]
    checks); the final answer ([operand_runtime_kind]) resolves
    through the lowering's own locals instead. *)
let rec lane37_operand_proofs proofs_of writes ctx scope op =
  match op with
  | OpInteger _ -> [ `Int ]
  | OpLiteral _ -> [ `Bytes ]
  | OpBool _ -> [ `Bool ]
  | OpFunctionCall (fname, _) ->
      if lane37_bool_function fname then [ `Bool ] else []
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      let ctx' =
        {
          ctx with
          local_overrides =
            lane37_scope_overrides scope @ ctx.local_overrides;
        }
      in
      match resolve_ws_operand ctx' op with
      | WsLocal v -> (
          match lane37_innermost_owner scope v with
          | Some (ScopeSearch _ as e)
            when lane37_entry_live writes scope e ->
              [ `Int ]
          | Some (ScopeMatch (_, Some p) as e)
            when lane37_entry_live writes scope e ->
              [ p ]
          | _ -> [])
      | rd -> (
          match lane37_plain_binder proofs_of writes ctx scope rd op with
          | Some ps -> ps
          | None -> (
              match lane37_storage_key_of_operand ctx op with
              | None -> []
              | Some key -> (
                  match List.assoc_opt key proofs_of with
                  | None -> []
                  | Some proofs -> proofs))))
  | OpArrayAccess _ | OpQualifiedArray _ -> []

(** The binder a non-override read observes: a counter or MATCHING
    entry whose exact spelling the lowering's produced variable
    carries. [WsBare]/[WsUndeclared] reads produce the read spelling
    itself ([lookup_var] is the identity); a same-spelled script
    parameter is shadowed by the binder's TLet. Anything else (a
    qualified binding, an alias extraction, a LINKAGE field, a fault)
    never observes a binder. *)
and lane37_plain_binder proofs_of writes ctx scope rd op =
  let produced =
    match (rd, op) with
    | ( (WsBare _ | WsUndeclared),
        ( OpIdentifier id
        | OpQualified (id, _)
        | OpQualifiedMulti (id, _) ) ) ->
        Some id
    | WsScriptParam name, _ -> Some name
    | _ -> None
  in
  match produced with
  | None -> None
  | Some t -> (
      match lane37_innermost_plain scope t with
      | Some (ScopeCounter (_, a, b) as e)
        when lane37_entry_live writes scope e ->
          let scope' = List.filter (fun x -> x <> e) scope in
          let pa = lane37_operand_proofs proofs_of writes ctx scope' a in
          let pb = lane37_operand_proofs proofs_of writes ctx scope' b in
          Some (if List.mem `Int pa && List.mem `Int pb then [ `Int ] else [])
      | Some (ScopeMatch (_, proof) as e)
        when lane37_entry_live writes scope e -> (
          match proof with Some p -> Some [ p ] | None -> Some [])
      | _ -> None)

(** A write to a storage, in fixpoint terms: [W_copy] is proven
    for a proof iff the operand carries it ([MOVE]/bare-[COMPUTE]/
    [SET] index verbatim stores, [MOVE CORRESPONDING] per-leaf
    rebinds); [W_copy2] iff both operands carry it ([PERFORM
    VARYING] binds FROM first, stepped by BY); [W_always]
    unconditionally (arithmetic, counters, [LENGTH OF], PIC-directed
    [MATCHING] binds, [STRING INTO]/[SET] condition values);
    [W_never] for anything unproven ([CALL ... RETURNING],
    [UNSTRING INTO], [INSPECT] targets, ...). *)
type lane37_write =
  | W_copy of Cabol_common.Ast.operand
  | W_copy2 of Cabol_common.Ast.operand * Cabol_common.Ast.operand
  | W_always of [ `Int | `Bytes | `Bool | `List ]
  | W_never

(** Elementary leaf names of a WS or LINKAGE record, for MOVE
    CORRESPONDING writes. Mirrors the lowering's
    [Transform.transform_move_corresponding]/[collect_leaf_names]
    exactly — including its 88 behavior (an 88-carrying item
    contributes no leaf there, so no write is recorded either);
    the lowering is the contract here. *)
let lane37_corr_leaves ctx rec_name =
  let want = String.uppercase_ascii rec_name in
  let rec find_top entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when String.uppercase_ascii d.name = want ->
            Some d
        | DataDescription d -> (
            match find_top d.subordinates with
            | Some _ as found -> found
            | None -> None)
        | ConditionName _ -> None)
      entries
  in
  let top =
    match find_top ctx.working_storage_entries with
    | Some _ as found -> found
    | None ->
        List.find_map
          (fun (_, _, entries) -> find_top entries)
          ctx.linkage_records
  in
  match top with
  | None -> []
  | Some d ->
      let rec leaves acc desc =
        if desc.subordinates = [] then desc.name :: acc
        else
          List.fold_left
            (fun acc entry ->
              match entry.node with
              | DataDescription s -> leaves acc s
              | ConditionName _ -> acc)
            acc desc.subordinates
      in
      leaves [] d

(** The WS description owning the 88 condition name [cn_name]
    (first pre-order hit, like the lowering's WS-first
    [condition_values] merge), or [None] for LINKAGE/undeclared
    parents (a [SET] there writes no WS storage). *)
let lane37_88_parent ctx cn_name =
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d ->
            let here =
              List.exists
                (fun sub ->
                  match sub.node with
                  | ConditionName cn -> same_ident cn.cn_name cn_name
                  | DataDescription _ -> false)
                d.subordinates
            in
            if here then Some d else scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  scan ctx.working_storage_entries

(** The proof an [EVALUATE MATCHING] arm bind of [name] stores:
    the PIC-directed conversion the lowering performs at the bind —
    an exact mirror of [transform_evaluate_matching]'s
    [unwrap_for_bind] (same order, same case rules): a MAP-OF (or
    otherwise map-declared) name binds raw Data; otherwise the
    WS-first declaration's own picture decides — alphanumeric
    (uppercase X/A) unwraps to bytes ([PUnBData]), a picture
    containing '9' (including S9) to integer ([PUnIData]); PIC-less
    and undeclared names bind raw Data — or [None] when the bind
    proves nothing recordable. *)
let lane37_match_bind_proof ctx name =
  match List.assoc_opt name ctx.map_fields with
  | Some _ -> None
  | None -> (
      match find_pic ctx name with
      | Some pic when String.contains pic 'X' || String.contains pic 'A' ->
          Some `Bytes
      | Some pic when String.contains pic '9' -> Some `Int
      | _ -> None)

(** Storage keys a write to the destination operand [dest]
    lands on. Element destinations ([OpArrayAccess]/
    [OpQualifiedArray]) write Data-list machinery, not a scalar
    storage: no keys. A qualified destination marks its winning
    member's key (alias-aware); if the member cannot be found, the
    bare fan-out. *)
let lane37_dest_keys ctx dest =
  match dest with
  | OpIdentifier id -> lane37_write_keys ctx id
  | OpQualified (field, record) -> (
      match
        List.find_map
          (fun entry ->
            match entry.node with
            | DataDescription d when same_ident d.name record ->
                Some d
            | _ -> None)
          ctx.working_storage_entries
      with
      | None -> lane37_write_keys ctx field
      | Some record_desc -> (
          match find_winning_qualified_member record_desc field with
          | None -> lane37_write_keys ctx field
          | Some member ->
              [ lane37_key_of_desc ctx (Some record) member ]))
  | OpQualifiedMulti (field, _) -> lane37_write_keys ctx field
  | OpLiteral _ | OpInteger _ | OpBool _ | OpArrayAccess _
  | OpQualifiedArray _ | OpFunctionCall _ ->
      []

(** Whether [transform_search_unrolled] unrolls any position for
    [table_name]: the zero/nonzero mirror of [find_occurs_count]
    (only zero/nonzero matters here — every unrolled position
    binds a [VInt] literal). With no positions the WHEN bodies are
    structurally absent from the term (only the not-found branch
    remains), so the walk skips them. *)
let lane37_search_has_positions ctx table_name =
  let same n =
    String.uppercase_ascii n = String.uppercase_ascii table_name
  in
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when same d.name -> (
            match d.occurs with
            | Some (n, _) -> Some n
            | None -> Some 0)
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  match scan ctx.working_storage_entries with
  | Some n when n > 0 -> true
  | _ -> (
      match
        List.find_map
          (fun (_, _, entries) -> scan entries)
          ctx.linkage_records
      with
      | Some n -> n > 0
      | None -> false)

(** True iff AT-END reads spelling the SEARCH index [v] observe an
    integer when no position unrolls: the not-found branch sits
    outside the position TLet's, so it observes the WS homonym's
    initial binding — the TLet [build_var_init_list] binds under the
    exact spelling [v] (last pre-order hit shadows). That binding is
    an integer exactly for a scalar description binding one
    ([ws_desc_binds_integer]'s exact mirror of [scalar_default]);
    with positions the branch observes the last [VInt] (always an
    integer), and without a same-spelled description the read is a
    free variable (claim nothing). *)
let lane37_search_homonym_int ctx v =
  let rec scan entries best =
    List.fold_left
      (fun best entry ->
        match entry.node with
        | DataDescription d ->
            let best =
              if String.equal d.name v then Some d else best
            in
            scan d.subordinates best
        | ConditionName _ -> best)
      best entries
  in
  match scan ctx.working_storage_entries None with
  | None -> false
  | Some d ->
      d.occurs = None && (not d.occurs_dynamic)
      && ws_desc_binds_integer d

(** The binder scope for a SEARCH body: the index entry observes
    the exact spelling [v] in WHEN bodies (position [VInt] TLet's)
    and, when the not-found branch binds it, in AT END; with no
    positions the WHEN bodies are absent from the term and walked
    not at all. *)
let lane37_search_scopes ctx scope table_name varying =
  let entry_opt =
    match varying with
    | None -> Some (ScopeSearch (table_name ^ "_IDX"))
    | Some v -> Some (ScopeSearch v)
  in
  let positions = lane37_search_has_positions ctx table_name in
  let when_scope =
    match entry_opt with
    | Some e when positions -> e :: scope
    | _ -> scope
  in
  let at_end_scope =
    match entry_opt with
    | Some (ScopeSearch v as e)
      when positions || lane37_search_homonym_int ctx v ->
        e :: scope
    | _ -> scope
  in
  (when_scope, at_end_scope, positions)

(** The exact destination spelling a write targets ([Some] for
    identifier-like destinations, [None] for element, function and
    literal destinations, which never name a binder variable). A
    write spelled exactly like a binder observes the binder's own
    binding in the lowering (the case-sensitive override assoc),
    voiding that binder's scope proofs; any other spelling writes a
    different binding. *)
let lane37_dest_spelling = function
  | OpIdentifier id -> Some id
  | OpQualified (field, _) | OpQualifiedMulti (field, _) -> Some field
  | _ -> None

(** [(scope, key, write, spelling)] quadruples from one statement:
    [scope] is the binder scope at the write (innermost first), so
    a [W_copy] operand naming a bound identifier resolves through
    the binding (never the WS homonym it shadows) when the fixpoint
    checks it; [spelling] is the write's exact destination spelling
    (for the binder-void rule). Nested statement lists recurse;
    conditions hold no stores and are not walked. Writes to a
    shadowed name still mark the same-named storage: over-marking,
    hence proof-dropping, hence safe (a spurious write can only
    remove proofs, never add one). *)
let rec lane37_writes_of_stmt ctx (scope : lane37_scope) st =
  let at_here keys write spelling =
    List.map (fun k -> (scope, k, write, spelling)) keys
  in
  match st.node with
  | MoveStmt (src, dest) | MoveDisclosureStmt (src, dest) ->
      at_here (lane37_dest_keys ctx dest) (W_copy src.node)
        (lane37_dest_spelling dest)
  | MoveCorresponding (src_rec, dst_rec, _) ->
      (* Mirror the lowering's per-leaf moves exactly (see
         [Transform.transform_move_corresponding]): the source leaf
         is read through its QUALIFIED binding (never the bare
         winner — a same-named destination field would shadow it),
         and the destination leaf is written through its qualified
         binding. *)
      let src_leaves = lane37_corr_leaves ctx src_rec in
      let dst_leaves = lane37_corr_leaves ctx dst_rec in
      List.concat_map
        (fun dname ->
          match
            List.find_opt (fun sname -> same_ident sname dname) src_leaves
          with
          | Some sname ->
              at_here
                (lane37_dest_keys ctx (OpQualified (dname, dst_rec)))
                (W_copy (OpQualified (sname, src_rec)))
                (Some dname)
          | None -> [])
        dst_leaves
  | AddStmt { dest; on_size_error; not_on_size_error; _ }
  | SubtractStmt { dest; on_size_error; not_on_size_error; _ } ->
      at_here (lane37_dest_keys ctx dest) (W_always `Int)
        (lane37_dest_spelling dest)
      @ lane37_writes_of_opt_list ctx scope on_size_error
      @ lane37_writes_of_opt_list ctx scope not_on_size_error
  | ComputeStmt { dest; extra_dests; expr; on_size_error; not_on_size_error } ->
      let write =
        match expr.node with
        | AEOperand op -> W_copy op
        | AEBinary _ -> W_always `Int
        | AELengthOf _ -> W_always `Int
      in
      List.concat_map
        (fun id -> at_here (lane37_write_keys ctx id) write (Some id))
        (dest :: extra_dests)
      @ lane37_writes_of_opt_list ctx scope on_size_error
      @ lane37_writes_of_opt_list ctx scope not_on_size_error
  | SetStmt (SetIndex (id, value)) ->
      at_here (lane37_write_keys ctx id) (W_copy value) (Some id)
  | SetStmt (SetCondition (cn_name, _)) -> (
      (* The parent flag takes the 88's VALUE: proven [Int] iff it
         parses as an integer, [Bytes] otherwise (CBL-76 keeps
         numeric parents numeric). The write targets the parent
         flag's own binding, so it voids a same-spelled binder. *)
      match lane37_88_parent ctx cn_name with
      | None -> []
      | Some parent -> (
          match
            List.find_map
              (fun sub ->
                match sub.node with
                | ConditionName cn when same_ident cn.cn_name cn_name ->
                    Some cn.cn_value
                | _ -> None)
              parent.subordinates
          with
          | None -> []
          | Some value ->
              let proof =
                match int_of_string_opt value with
                | Some _ -> `Int
                | None -> `Bytes
              in
              at_here [ lane37_key_of_desc ctx None parent ]
                (W_always proof)
                (Some parent.name)))
  | StringStmt s ->
      at_here (lane37_write_keys ctx s.target) (W_always `Bytes)
        (Some s.target)
      @ (match s.string_pointer with
        | None -> []
        | Some p ->
            at_here (lane37_write_keys ctx p) (W_always `Int) (Some p))
  | UnstringStmt u ->
      List.concat_map
        (fun t -> at_here (lane37_write_keys ctx t) W_never (Some t))
        u.targets
      @ (match u.unstring_pointer with
        | None -> []
        | Some p ->
            at_here (lane37_write_keys ctx p) (W_always `Int) (Some p))
      @ (match u.tallying with
        | None -> []
        | Some t ->
            at_here (lane37_write_keys ctx t) (W_always `Int) (Some t))
  | SearchStmt (SearchBasic { table_name; varying; at_end; when_clauses; _ }) ->
      (* The SEARCH index is bound to a literal integer at each
         unrolled position ([transform_search_unrolled] installs the
         identity override [(index_var, index_var)] and TLet's
         [VInt] literals). WHEN bodies observe the index through
         the exact-spelled override; AT END observes the not-found
         branch's own binding (the last [VInt] with positions, the
         WS homonym's initial binding without). *)
      let when_scope, at_end_scope, positions =
        lane37_search_scopes ctx scope table_name varying
      in
      lane37_writes_of_stmts ctx at_end_scope at_end
      @ (if positions then
           List.concat_map
             (fun (_, body) -> lane37_writes_of_stmts ctx when_scope body)
             when_clauses
         else [])
  | SearchStmt
      (SearchAll { table_name; at_end; when_clause = (_, body); _ }) ->
      let when_scope, at_end_scope, positions =
        lane37_search_scopes ctx scope table_name None
      in
      lane37_writes_of_stmts ctx at_end_scope at_end
      @ (if positions then lane37_writes_of_stmts ctx when_scope body
         else [])
  | CallStmt c -> (
      match c.returning with
      | Some r -> at_here (lane37_write_keys ctx r) W_never (Some r)
      | None -> [])
  | PerformStmt (PerformVarying { varying; from; by; body; _ }) ->
      (* The counter write stays at the homonym's keys (the
         top-level read after the loop needs it); reads of the exact
         spelling inside the body resolve through the scope entry
         (FROM/BY run before the binding), never the homonym. *)
      at_here (lane37_write_keys ctx varying)
        (W_copy2 (from.node, by.node))
        (Some varying)
      @ lane37_writes_of_stmts ctx
          (ScopeCounter (varying, from.node, by.node) :: scope)
          body
  | PerformStmt (PerformUntil { body; _ }) ->
      lane37_writes_of_stmts ctx scope body
  | PerformStmt (PerformVaryingMap { key_var; value_var; body; _ }) ->
      (* MAP key/value install identity overrides holding raw Data
         (decision-1 Unknown), shadowing any WS homonym in the body
         at the exact spelling. *)
      lane37_writes_of_stmts ctx
        (ScopeMap (key_var, value_var) :: scope)
        body
  | PerformStmt (PerformParagraph _ | PerformThru _) -> []
  | IfStmt { then_stmts; else_stmts; _ } ->
      lane37_writes_of_stmts ctx scope then_stmts
      @ (match else_stmts with
        | Some bodies -> lane37_writes_of_stmts ctx scope bodies
        | None -> [])
  | EvaluateStmt { when_clauses; when_other; _ } ->
      List.concat_map
        (fun (_, body) -> lane37_writes_of_stmts ctx scope body)
        when_clauses
      @ (match when_other with
        | Some bodies -> lane37_writes_of_stmts ctx scope bodies
        | None -> [])
  | EvaluateMatchingStmt { arms; when_other; _ } ->
      List.concat_map
        (fun arm ->
          List.concat_map
            (fun bind ->
              match lane37_match_bind_proof ctx bind with
              | None -> (
                  match find_data_desc ctx bind with
                  | None -> []
                  | Some _ ->
                      at_here (lane37_write_keys ctx bind) W_never None)
              | Some proof ->
                  at_here (lane37_write_keys ctx bind)
                    (W_always proof) None)
            arm.arm_binds
          @ lane37_writes_of_stmts ctx
              (List.fold_left
                 (fun sc b ->
                   if String.equal b "_" then sc
                   else
                     ScopeMatch
                       ( b,
                         (lane37_match_bind_proof ctx b
                           : [ `Int | `Bytes | `Bool ] option
                           :> [ `Int | `Bytes | `Bool | `List ] option)
                       )
                     :: sc)
                 scope arm.arm_binds)
              arm.arm_stmts)
        arms
      @ (match when_other with
        | Some bodies -> lane37_writes_of_stmts ctx scope bodies
        | None -> [])
  | InspectStmt { target; tallying; _ } ->
      at_here (lane37_write_keys ctx target) W_never (Some target)
      @ at_here (lane37_write_keys ctx tallying) (W_always `Int)
          (Some tallying)
  | InspectReplacingStmt { target; _ } ->
      at_here (lane37_write_keys ctx target) W_never (Some target)
  | ValidateStmt _ | AssertStmt _ | RejectStmt _ | RejectTransactionStmt _
  | GobackStmt _ | AcceptStmt | DisplayStmt _ | ExitCircuitStmt
  | ExitPerformStmt | ContinueStmt ->
      []

and lane37_writes_of_stmts ctx (scope : lane37_scope) stmts =
  List.concat_map (lane37_writes_of_stmt ctx scope) stmts

and lane37_writes_of_opt_list ctx (scope : lane37_scope) = function
  | Some bodies -> lane37_writes_of_stmts ctx scope bodies
  | None -> []

(** Lane 37 round 6 (R3 F3, controller decision 4): the resolution
    lane-37 classifiers use for an operand. A carrying override —
    an identity ([is_value_override]) local that is not a genuine
    iteration binder — holds the SAME item's value (PERFORM
    VARYING/UNTIL accumulator, LINKAGE leaf native, or
    function-paragraph parameter), so it classifies as the item's
    own declaration: the name re-resolved with an empty override
    table. Every other resolution (including genuine iteration
    binders, which hold fresh index/key values, and non-identity
    DATA caches) is today's shared answer. The lowering is
    untouched — it keeps reading the override variable. *)
let resolve_ws_operand_for_classify ctx op =
  let field_name =
    match op with
    | OpIdentifier id -> Some id
    | OpQualified (field, _) | OpQualifiedMulti (field, _) -> Some field
    | _ -> None
  in
  match resolve_ws_operand ctx op, field_name with
  | WsLocal _, Some id when List.assoc_opt id ctx.local_overrides <> None
      && is_value_override ctx id
      && not (is_iteration_binder ctx id) ->
      resolve_ws_operand { ctx with local_overrides = [] } op
  | rd, _ -> rd

(** All WS scalar descriptions merged by storage key (every
    nesting level; LINKAGE lives outside this table — LINKAGE
    leaves never prove through writes). *)
let lane37_collect_storages ctx =
  let rec walk record acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription d ->
            walk d.name
              ((lane37_key_of_desc ctx (Some record) d, d) :: acc)
              d.subordinates
        | ConditionName _ -> acc)
      acc entries
  in
  walk "" [] ctx.working_storage_entries

(** The proofs a storage key currently holds: [None] when the key
    is not a candidate storage (groups, tables, DATA usages and
    friends keep today's lowering). *)
let lane37_proofs_of kinds key = List.assoc_opt key kinds

(** True iff the resolution [rd] reads a storage whose fixpoint
    proofs include [Int] (the PIC gate is the caller's: the [Int]
    answer needs a numeric picture, the CBL-73 / delimiter tier-2
    rules need a missing one). *)
let lane37_storage_holds_int ctx rd =
  match lane37_key_of_rd ctx rd with
  | None -> false
  | Some key -> (
      match lane37_proofs_of ctx.lane37_kinds key with
      | Some proofs -> List.mem `Int proofs
      | None -> false)

(** A LINKAGE-only description scan (the WS-first [find_data_desc]
    could return a WS shadow; a WS/LINKAGE collision is CBL-61 on
    the Cardano target, but the classifier is target-independent). *)
let lane37_linkage_desc ctx name =
  let want = String.uppercase_ascii name in
  let rec scan entries =
    List.find_map
      (fun entry ->
        match entry.node with
        | DataDescription d when String.uppercase_ascii d.name = want ->
            Some d
        | DataDescription d -> scan d.subordinates
        | ConditionName _ -> None)
      entries
  in
  List.find_map (fun (_, _, entries) -> scan entries) ctx.linkage_records

(** The proven kind of a LINKAGE leaf read: LINKAGE items are
    read-only (procedure writes are CBL-57), so a PIC 9/S9 scalar
    leaf always denotes an integer datum and a PIC X scalar leaf a
    byte string — the same PIC-directed assumption the arithmetic
    and comparison lowerings already make ([is_linkage_field_expr]
    unwraps by PIC). Anything else (groups, tables, PIC-less,
    non-DISPLAY) is [Unknown]. *)
let lane37_linkage_kind ctx name =
  match lane37_linkage_desc ctx name with
  | None -> `Unknown
  | Some d ->
      if
        (not (has_data_children d))
        && d.occurs = None && (not d.occurs_dynamic)
        && d.map_of = None && (not d.optional_item)
        && (match d.usage with
           | None | Some Display -> true
           | _ -> false)
      then
        match d.picture with
        | Some pic when cbl76_numeric_pic pic -> `Int
        | Some pic when lane37_pic_is_alpha pic -> `Bytes
        | _ -> `Unknown
      else `Unknown

(** True iff the local [v] is a linkage-leaf read-cache
    variable: installed as a non-identity override by the
    statement-level linkage cache in [Transform] (the
    [link_cached_] prefix, see [Transform.operand_data_var]).
    Identity overrides (accumulators, function parameters,
    SEARCH/MAP binders) never match. *)
let lane37_is_linkage_cache_var v =
  let prefix = "link_cached_" in
  String.length v >= String.length prefix
  && String.sub v 0 (String.length prefix) = prefix

(** The LINKAGE base denoted by the cached leaf [name], or [None]
    (uncached, or shadowed by a non-cache local). *)
let lane37_cached_linkage_base ctx name =
  match List.assoc_opt name ctx.local_overrides with
  | Some v
    when v <> name && lane37_is_linkage_cache_var v ->
      linkage_base_of ctx name
  | _ -> None

(** Lane 37 round 7 (controller decision 5): the digit width of
    a LINKAGE scalar leaf read, or [None]. [Some w] iff [name]
    denotes LINKAGE and its LINKAGE description proves [Int]
    (PIC 9/S9 scalar, read-only datum): the STRING SIntWidth
    width for cached ([WsLocal] DATA cache) and direct
    ([WsLinkage]) reads alike. A non-cache shadowing local (an
    accumulator, binder or parameter of the same name) proves
    nothing — the read sees the local, not the datum. *)
let lane37_linkage_int_width ctx name =
  let base =
    match lane37_cached_linkage_base ctx name with
    | Some _ as found -> found
    | None -> (
        match List.assoc_opt name ctx.local_overrides with
        | Some _ -> None
        | None -> linkage_base_of ctx name)
  in
  match base with
  | None -> None
  | Some b -> (
      match lane37_linkage_kind ctx b with
      | `Int -> (
          match lane37_linkage_desc ctx b with
          | Some { picture = Some pic; _ } ->
              Some (Redefines_utils.pic_length pic)
          | _ -> None)
      | _ -> None)

(** True iff [d] is an unsubscripted table (or OCCURS-DYNAMIC
    binding): a table-shaped declaration. The term is a UPLC list
    only while every write to the unsubscripted name stores a list
    (the [List] write rule below); a scalar write (or a scalar
    initial binding) makes it [Unknown]. *)
let lane37_is_table_desc (d : data_description) =
  d.occurs <> None || d.occurs_dynamic

(** True iff [d] is a list-initial table: the lowering's initial
    binding is a UPLC list. Mirrors [default_value_of_desc]: an
    [OCCURS n] with [n > 0] binds [build_data_list_init]; anything
    else (including [OCCURS 0] and OCCURS-DYNAMIC) binds the scalar
    default. *)
let lane37_list_candidate (d : data_description) =
  match d.occurs with
  | Some (n, _) when n > 0 -> true
  | _ -> false

(** The kind answer for a WS scalar description [d] whose
    immediate parent record is [record] ([None] scans by identity):
    the storage's fixpoint proofs, gated by the declaration's own
    picture (the PIC 9/S9 gate for [Int]; alphanumeric-or-absent
    for [Bytes]). [Bool] needs no gate (no WS storage ever proves
    it). A table answers [List] only while its storage keeps the
    [List] proof — any scalar write to the unsubscripted name (or a
    scalar initial binding) drops it to [Unknown]; element writes
    never touch the unsubscripted storage. *)
let lane37_kind_of_ws_desc ctx record_opt (d : data_description) =
  if lane37_is_table_desc d then
    match
      lane37_proofs_of ctx.lane37_kinds
        (lane37_key_of_desc ctx record_opt d)
    with
    | Some proofs when List.mem `List proofs -> `List
    | _ -> `Unknown
  else
    match
      lane37_proofs_of ctx.lane37_kinds
        (lane37_key_of_desc ctx record_opt d)
    with
    | None -> `Unknown
    | Some proofs ->
        if
          List.mem `Int proofs
          && (match d.picture with
             | Some pic -> cbl76_numeric_pic pic
             | None -> false)
        then `Int
        else if
          List.mem `Bytes proofs
          && (match d.picture with
             | Some pic -> lane37_pic_is_alpha pic
             | None -> true)
        then `Bytes
        else if List.mem `Bool proofs then `Bool
        else `Unknown

(** The greatest fixpoint over storages: start every candidate
    proven, drop any storage with a write that is not proven under
    the current sets, repeat until stable. [writes] is collected
    once (flow-insensitive); only the sets shrink, so iteration
    terminates. *)
let lane37_fixpoint ctx stored_kinds writes =
  (* Per-key, per-proof check: a proof survives iff every write to
     the key proves it. Each write carries the binder scope at its
     site, so a copy through a shadowed name resolves through the
     binding, never the WS homonym. *)
  let check_key proofs_of (key, proofs) =
    let relevant =
      List.filter_map
        (fun (scope, k, w, _) ->
          if String.equal k key then Some (scope, w) else None)
        writes
    in
    List.filter
      (fun (p : [ `Int | `Bytes | `Bool | `List ]) ->
        List.for_all
          (fun (scope, w) ->
            match w with
            | W_copy op ->
                List.mem p
                  (lane37_operand_proofs proofs_of writes ctx scope op)
            | W_copy2 (a, b) ->
                List.mem p
                  (lane37_operand_proofs proofs_of writes ctx scope a)
                && List.mem p
                     (lane37_operand_proofs proofs_of writes ctx scope b)
            | W_always q -> p = q
            | W_never -> false)
          relevant)
      proofs
  in
  let by_key (a, _) (b, _) = String.compare a b in
  let rec fix proofs_of =
    let next =
      List.map
        (fun (key, proofs) -> (key, check_key proofs_of (key, proofs)))
        proofs_of
    in
    let norm =
      List.sort by_key
        (List.map
           (fun (k, ps) -> (k, List.sort compare ps))
           next)
    in
    let prev =
      List.sort by_key
        (List.map
           (fun (k, ps) -> (k, List.sort compare ps))
           proofs_of)
    in
    if norm = prev then proofs_of else fix next
  in
  fix stored_kinds

(** The write-path pre-pass (controller decision 1): every
    paragraph and entry point body, flow-insensitive, to the
    greatest fixpoint for write chains. Returns storage key to
    proven proofs. *)
let collect_lane37_storage_kinds ctx paragraphs entry_sentence_lists =
  let all =
    List.concat_map
      (fun (p : paragraph node) -> List.concat p.node.sentences)
      paragraphs
    @ List.concat_map List.concat entry_sentence_lists
  in
  let writes = lane37_writes_of_stmts ctx [] all in
  let merged = lane37_collect_storages ctx in
  let by_key =
    List.fold_left
      (fun acc (key, d) ->
        match List.assoc_opt key acc with
        | None -> (key, [ d ]) :: acc
        | Some ds -> (key, d :: ds) :: List.remove_assoc key acc)
      [] merged
  in
  let kinds =
    List.filter_map
      (fun (key, ds) ->
        (* Group descs bind no scalar storage (their subordinates do,
           under the same key), so only scalar descs constrain the
           candidacy — a group REDEFINES alias over an integer base
           must not veto the windows' proofs. A key with no scalar
           desc at all (a group-table key) can still prove [List]. *)
        let scalar_ds =
          List.filter
            (fun (d : data_description) -> not (has_data_children d))
            ds
        in
        match scalar_ds with
        | [] ->
            let list_ok = List.for_all lane37_list_candidate ds in
            if list_ok then Some (key, [ `List ]) else None
        | _ ->
            let int_ok = List.for_all lane37_int_candidate scalar_ds in
            let bytes_ok =
              List.for_all lane37_bytes_candidate scalar_ds
            in
            (* The List write rule: a table storage starts proven
               [List] only when EVERY description sharing the key is
               a list-initial table; any scalar write to the
               unsubscripted name (a [W_copy] of a non-list, a
               [W_always] of a scalar, a [W_never], or a MATCHING
               bind of the table name) drops it in the fixpoint, as
               does any non-table description sharing the key. *)
            let list_ok = List.for_all lane37_list_candidate ds in
            (match (int_ok, bytes_ok, list_ok) with
            | false, false, false -> None
            | _ ->
                Some
                  (key,
                   (if int_ok then [ `Int ] else [])
                   @ (if bytes_ok then [ `Bytes ] else [])
                   @ (if list_ok then [ `List ] else []))))
      by_key
  in
  lane37_fixpoint ctx kinds writes

(** Lane 37 round 7 (controller decision 1 + addendum B): ONE
    entry point to the run-time representation classifier for
    lanes 36/38 (and lane 37 itself). Built on the shared resolver
    ([resolve_ws_operand_for_classify], hence F3-aware) and the
    write-path fixpoint ([collect_lane37_storage_kinds], keyed by
    storage).

    The answer contract is the TYPED USE-SITE KIND below.
    Target-independent (a representation truth, not a refusal);
    callers keep their own target gating.

    Contract — the TYPED USE-SITE KIND (round 8, controller
    decision 2): what each answer guarantees about the value that
    TYPED use sites receive after the lowering's own read
    conversion. Typed use sites are: comparison and arithmetic
    operands (unwrapped by PIC), STRING/UNSTRING operands and
    delimiters, LENGTH OF operands, FUNCTION arguments prepared by
    PIC, and MOVE destinations into typed WS items. In detail:
    - [`Int]: typed use sites receive a UPLC Integer: an integer
      literal; a scalar WS storage whose every declaration is
      PIC 9/S9-shaped with an integer initial binding and whose
      every procedure write stores a proven integer; a
      PIC-converted binder (SEARCH index, integer PERFORM VARYING
      counter, integer EVALUATE MATCHING bind); or a LINKAGE
      PIC 9/S9 scalar leaf (a read-only datum the typed lowerings
      unwrap by PIC).
    - [`Bytes]: typed use sites receive a UPLC ByteString: an
      alphanumeric literal, a scalar WS storage with an
      alphanumeric-or-absent picture, bytes initial binding and
      all-bytes writes, a PIC-converted alphanumeric MATCHING
      bind, or a LINKAGE PIC X scalar leaf.
    - [`Bool]: the term is a UPLC Bool: a TRUE/FALSE literal or an
      allow-listed Bool builtin ([lane37_bool_function]).
    - [`List]: typed list uses receive a UPLC list: an
      unsubscripted OCCURS table whose every write to the
      unsubscripted name stores a proven list.
    - [`Unknown]: no guarantee — write-unproven storages, table
      elements (Plutus Data until the use site unwraps), LINKAGE
      items without a proven PIC rule, SCRIPT-PARAMETERS/USAGE-DATA
      reads (Data), unproven FUNCTION results, raw (unconverted)
      binders, undeclared names, and refusal shapes.

    WS bindings hold native values, so a WS answer also describes
    raw reads ([GOBACK RETURNING] and any other raw position
    observes the same kind). LINKAGE leaves and PIC-converted
    MATCHING binds read as Plutus Data: a datum violating the
    declared PIC fails at the conversion at run time, at base as at
    HEAD. Raw positions of such bindings ([GOBACK RETURNING],
    Data-typed slots, CALL Data arguments) are OUTSIDE the
    guarantee — they observe Data. *)

(** Lane 37 round 8 (controller decision 2a): private debug hook
    observing the classifier in the real compile. When
    [CABOL_DEBUG_OPERAND_KIND] holds a comma-separated list of
    operand spellings, each [operand_runtime_kind] call whose
    operand matches a listed spelling (case-insensitive) prints
    "<operand spelling>: <kind>" to stderr — resolved in the real
    lowering context, after the pre-pass. No effect on output when
    unset (stderr only, never the compiled term).

    Split a hook name list on top-level commas: commas inside
    parentheses or double-quoted strings do not separate, so an
    operand spelling such as [FUNCTION F("A", "A")] names a single
    operand. *)
let lane37_split_hook_names s =
  let parts = ref [] in
  let buf = Buffer.create 16 in
  let depth = ref 0 in
  let in_str = ref false in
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

let lane37_debug_names : string list option Lazy.t =
  lazy
    (match Sys.getenv_opt "CABOL_DEBUG_OPERAND_KIND" with
    | None -> None
    | Some s ->
        let names =
          List.filter_map
            (fun piece ->
              let t = String.trim piece in
              if t = "" then None else Some t)
            (lane37_split_hook_names s)
        in
        if names = [] then None else Some names)

let lane37_debug_print display kind =
  Printf.eprintf "%s: %s\n%!" display
    (match kind with
    | `Int -> "Int"
    | `Bytes -> "Bytes"
    | `Bool -> "Bool"
    | `List -> "List"
    | `Unknown -> "Unknown")

let lane37_debug_emit ?display op kind =
  match Lazy.force lane37_debug_names with
  | None -> ()
  | Some names ->
      let spelling =
        match op with
        | OpIdentifier id -> Some id
        | OpQualified (field, _) | OpQualifiedMulti (field, _) ->
            Some field
        | _ -> None
      in
      (match spelling with
      | None -> ()
      | Some s ->
          if List.exists (fun n -> same_ident n s) names then
            lane37_debug_print
              (match display with Some d -> d | None -> s)
              kind)

(** Parse a hook name back into an operand for the pre-pass
    observation point. Supported forms (enough for the API
    conformance operands): integer literals ([42]), text literals
    (["A,B"]), [TRUE]/[FALSE], bare and [F OF R ...] qualified
    reads, element reads ([N(1)]), and function calls
    ([FUNCTION EQ-BYTESTRING("A", "A")]). Anything else becomes an
    [OpIdentifier] of the whole name (likely [Unknown]). *)
let lane37_debug_operand_of_name name =
  let name = String.trim name in
  let n = String.length name in
  let unquote s =
    let m = String.length s in
    if m >= 2 && s.[0] = '"' && s.[m - 1] = '"' then
      Some (String.sub s 1 (m - 2))
    else None
  in
  let split_top_commas s =
    let parts = ref [] in
    let buf = Buffer.create 16 in
    let depth = ref 0 in
    let in_str = ref false in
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
  in
  let rec parse_atom s =
    let s = String.trim s in
    match int_of_string_opt s with
    | Some i -> Cabol_common.Ast.OpInteger i
    | None -> (
        match unquote s with
        | Some lit -> Cabol_common.Ast.OpLiteral lit
        | None -> (
            match String.uppercase_ascii s with
            | "TRUE" -> Cabol_common.Ast.OpBool true
            | "FALSE" -> Cabol_common.Ast.OpBool false
            | _ ->
                let m = String.length s in
                if
                  m > 2 && s.[m - 1] = ')'
                  && String.contains s '('
                then
                  let open_paren = String.index s '(' in
                  let head =
                    String.trim (String.sub s 0 open_paren)
                  in
                  let inner =
                    String.sub s (open_paren + 1) (m - open_paren - 2)
                  in
                  let args =
                    List.map parse_atom (split_top_commas inner)
                  in
                  if
                    String.length head >= 8
                    && String.uppercase_ascii
                         (String.sub head 0 8)
                       = "FUNCTION"
                  then
                    let fname =
                      String.trim
                        (String.sub head 8 (String.length head - 8))
                    in
                    Cabol_common.Ast.OpFunctionCall (fname, args)
                  else
                    let idx_args =
                      List.map
                        (function
                          | Cabol_common.Ast.OpInteger i ->
                              Cabol_common.Ast.OpInteger i
                          | _ -> Cabol_common.Ast.OpInteger 1)
                        args
                    in
                    Cabol_common.Ast.OpArrayAccess (head, idx_args)
                else Cabol_common.Ast.OpIdentifier s))
  in
  (* Qualification splits on top-level " OF " (string literals
     cannot appear in qualifiers, so no quote tracking needed). *)
  let split_of s =
    let m = String.length s in
    let rec go i =
      if i + 3 < m && String.sub s i 4 = " OF " then
        Some
          ( String.trim (String.sub s 0 i),
            String.trim (String.sub s (i + 4) (m - i - 4)) )
      else if i < m then go (i + 1)
      else None
    in
    go 0
  in
  let rec split_chain s =
    match split_of s with
    | None -> [ s ]
    | Some (head, rest) -> head :: split_chain rest
  in
  (* A quoted name is a text literal, never a qualifier. *)
  if n >= 2 && name.[0] = '"' && name.[n - 1] = '"' then
    parse_atom name
  else
    match split_chain name with
    | [] -> Cabol_common.Ast.OpIdentifier name
    | [ single ] -> parse_atom single
    | [ field; record ] ->
        Cabol_common.Ast.OpQualified (field, String.trim record)
    | field :: records ->
        Cabol_common.Ast.OpQualifiedMulti
          (field, List.map String.trim records)

let operand_runtime_kind ctx op =
  let kind =
    match op with
    | OpInteger _ -> `Int
    | OpLiteral _ -> `Bytes
    | OpBool _ -> `Bool
    | OpFunctionCall (fname, _) ->
        if lane37_bool_function fname then `Bool else `Unknown
  | OpIdentifier _ | OpQualified _ | OpQualifiedMulti _ -> (
      let rd = resolve_ws_operand_for_classify ctx op in
      match rd with
      | WsBare (Some d) -> lane37_kind_of_ws_desc ctx None d
      | WsQualified (record_name, d) ->
          lane37_kind_of_ws_desc ctx (Some record_name) d
      | WsAlias { alias = Some d; base_name; _ } -> (
          let base = follow_redefines ctx base_name in
          let base_record =
            match lane37_record_of_name ctx base with
            | Some record -> record
            | None -> ""
          in
          match
            lane37_proofs_of ctx.lane37_kinds
              (lane37_key_join base_record (String.uppercase_ascii base))
          with
          | None -> `Unknown
          | Some proofs ->
              if
                List.mem `Int proofs
                && (match d.picture with
                   | Some pic -> cbl76_numeric_pic pic
                   | None -> false)
              then `Int
              else if
                List.mem `Bytes proofs
                && (match d.picture with
                   | Some pic -> lane37_pic_is_alpha pic
                   | None -> true)
              then `Bytes
              else `Unknown)
      | WsAlias { alias = None; _ } -> `Unknown
      | WsLocal _ -> (
          let id =
            match op with
            | OpIdentifier i -> Some i
            | OpQualified (field, _) | OpQualifiedMulti (field, _) ->
                Some field
            | _ -> None
          in
          match id with
          | None -> `Unknown
          | Some name -> (
              (* Only the DATA cache proves: every other local
                 (accumulators, binders, parameters) reads the
                 local, not the datum. *)
              match lane37_cached_linkage_base ctx name with
              | Some base -> lane37_linkage_kind ctx base
              | None -> `Unknown))
      | WsLinkage _ -> (
          let field =
            match op with
            | OpIdentifier i -> i
            | OpQualified (f, _) | OpQualifiedMulti (f, _) -> f
            | _ -> ""
          in
          lane37_linkage_kind ctx field)
      | _ -> `Unknown)
  | OpArrayAccess _ | OpQualifiedArray _ -> `Unknown
  in
  lane37_debug_emit op kind;
  kind

(** Lane 37 round 8 (controller decision 2a): pre-pass observation
    point — resolve each requested name with the real pre-pass
    context (after the fixpoint) and print. Called once per
    compilation from [Transform.transform_program]; stderr only,
    never the term. Identifier operands are additionally observed
    at their real use sites by the hook in [operand_runtime_kind]
    (those lines must agree); non-identifier operands (literals,
    builtins, elements) never reach the classifier during lowering
    — their branches ignore the context by construction — so the
    pre-pass point is their only observation. *)
let lane37_debug_emit_prepass ctx =
  match Lazy.force lane37_debug_names with
  | None -> ()
  | Some names ->
      List.iter
        (fun name ->
          let op = lane37_debug_operand_of_name name in
          lane37_debug_print name (operand_runtime_kind ctx op))
        names

(** Lane 37 round 7 (controller decision 5): true iff binding the
    operand [op] as a numeric STRING source must [PUnIData]-unwrap
    the read term first. The read term is Data (not a native
    integer) exactly for direct LINKAGE reads ([WsLinkage]) and
    non-identity locals (the linkage-leaf read caches); identity
    locals (accumulators, carrying the unwrapped native — the F3
    rule) and WS bindings need no unwrap. Gated by the single kind
    answer: only an [Int]-classified read unwraps. *)
let lane37_source_needs_unwrap ctx op =
  if operand_runtime_kind ctx op <> `Int then false
  else
    let id =
      match op with
      | OpIdentifier i -> Some i
      | OpQualified (field, _) | OpQualifiedMulti (field, _) ->
          Some field
      | _ -> None
    in
    match id with
    | None -> false
    | Some name -> (
        match resolve_ws_name ctx name with
        | WsLinkage _ -> true
        | WsLocal _ ->
            Option.is_some (lane37_cached_linkage_base ctx name)
        | _ -> false)

(** Lane 37 LENGTH OF lowering for [AELengthOf] (rounds 4+7).
    [ws_desc] is the resolved WS description ([None] keeps today's
    lowering for linkage and undeclared names — the D5 linkage
    rule resolves those at the [AELengthOf] site instead),
    [read_scalar] lowers the operand for the PIC X run-time-length
    path, and [list_name] is the variable the list-count path
    measures.

    Order (controller decision, round 4): a table (any OCCURS item,
    group or elementary) keeps the base list count; CBL-71 applies
    only to a group item WITHOUT OCCURS (an 88 child is not a
    group); then the scalar rules. Round 7 (controller decision
    1): a WS PIC 9(n)/S9(n) scalar is the compile-time constant n
    only when the lane-37 kind answer is [Int] (proven through the
    write fixpoint); an unproven numeric scalar keeps the
    list-count lowering (base behavior — the base faults there).
    WS PIC X keeps its run-time byte length. REDEFINES aliases keep
    today's list-count lowering exactly (base behavior,
    byte-identical). *)
let lower_length_of ctx expr ws_desc read_scalar list_name =
  let length_operand_loc () =
    if expr.loc.filename <> "" then expr.loc
    else (match !Utils.current_stmt_loc with
      | Some l -> l
      | None -> dummy_loc)
  in
  (match ws_desc with
   | Some d when has_data_children d && d.occurs = None
        && (not d.occurs_dynamic) ->
       let member_names =
         List.filter_map
           (fun (entry : data_entry node) ->
             match entry.node with
             | DataDescription dd -> Some dd.name
             | ConditionName _ -> None)
           d.subordinates
       in
       let shown =
         let rec take n acc = function
           | [] -> List.rev acc
           | _ when n <= 0 -> List.rev acc
           | x :: xs -> take (n - 1) (x :: acc) xs
         in
         take 3 [] member_names
       in
       let hint =
         match shown with
         | [] -> "use LENGTH OF its members"
         | names ->
             let listed = "use LENGTH OF " ^ String.concat ", " names in
             if List.length member_names > List.length shown then
               listed ^ ", ..."
             else listed
       in
       Error.raise
         (Error.StringRule
            ( length_operand_loc (),
              "CBL-71",
              Printf.sprintf
                "LENGTH OF a group item is not defined in CABOL \
                 (members are separate values); %s." hint))
   | _ -> ());
  let ws_pic_x_scalar =
    match ws_desc with
    | Some d
      when (not (has_data_children d))
           && d.occurs = None && (not d.occurs_dynamic)
           && d.redefines = None && d.map_of = None
           && (not d.optional_item)
           && (match d.usage with None | Some Display -> true | _ -> false)
      -> (
        match d.picture with
        | Some pic
          when String.contains pic 'X' || String.contains pic 'x'
               || String.contains pic 'A' || String.contains pic 'a' ->
            true
        | _ -> false)
    | _ -> false
  in
  (* Round 7: the compile-time width applies only to proven
     integers — the single kind answer, which already gates on the
     storage proofs, the numeric picture, and the non-table shape.
     An unproven numeric scalar falls through to the list-count
     lowering (base behavior). *)
  let ws_pic9_width =
    match ws_desc with
    | Some d when lane37_kind_of_ws_desc ctx None d = `Int -> (
        match d.picture with
        | Some pic -> Some (Redefines_utils.pic_length pic)
        | None -> None)
    | _ -> None
  in
  (match ws_pic9_width with
   | Some n -> mk_value (VInt n)
   | None ->
       if ws_pic_x_scalar then
         let k = fresh_cont "len" in
         let len_result = fresh_var "len_result" in
         let v = fresh_var "len_bs" in
         TLetCont (k, [len_result], TVar len_result,
           TLet (v, read_scalar (),
             TPrimApp (PLengthOfByteString, [TVar v], k)))
       else
         let k = fresh_cont "len" in
         let len_result = fresh_var "len_result" in
         TLetCont (k, [len_result], TVar len_result,
           Transform_v3_helpers.with_iter_list ctx list_name (fun list_var ->
             TPrimApp (PListLength, [TVar list_var], k))))

(** Transform arithmetic expression.
    LINKAGE datum fields are Data in V3 — automatically applies UnIData
    when a leaf operand resolves to a LINKAGE field. *)
let rec transform_arith_expr ctx expr =
  TLocated (expr.loc, transform_arith_expr_body ctx expr)

and transform_arith_expr_body ctx expr =
  match expr.node with
  | AEOperand op -> transform_operand ctx op
  | AEBinary (left, op, right) ->
      let k = fresh_cont "arith" in
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let result_var = fresh_var "result" in
      let left_is_data = is_linkage_field_expr ctx left in
      let right_is_data = is_linkage_field_expr ctx right in
      TLetCont (k, [result_var], TVar result_var,
        TLet (x, transform_arith_expr ctx left,
          TLet (y, transform_arith_expr ctx right,
            maybe_unwrap_int left_is_data x (fun x_ref ->
              maybe_unwrap_int right_is_data y (fun y_ref ->
                TPrimApp (transform_arith_op op,
                  [TVar x_ref; TVar y_ref], k))))))
  | AELengthOf id ->
      (* LENGTH OF <id>: count items in a list-valued identifier —
         see [lower_length_of] for the table-first, group, and scalar
         rules (round 4: tables keep the base list count, CBL-71 only
         for groups without OCCURS). The description is the lane-37
         classification resolution's WS answer ([None] keeps today's
         lowering for aliases — which keep the list-count lowering
         exactly — and undeclared names; round 6: a carrying
         override answers its item's own declaration, so a PIC 9
         accumulator measures the digit width and a PIC X
         accumulator the run-time bytes). Round 7 (controller
         decision 5): a linkage-denoting leaf read with a proven
         [Int] LINKAGE description measures the digit-width
         constant — reading the same binding other reads use, so no
         free variable (the pre-existing fault when the list-count
         path met a linkage name). Anything else linkage keeps
         today's lowering. Midnight keeps its own AELengthOf
         lowering and is untouched. *)
      let rd = resolve_ws_operand_for_classify ctx (OpIdentifier id) in
      let linkage_width =
        match rd with
        | WsLinkage _ | WsLocal _ -> lane37_linkage_int_width ctx id
        | _ -> None
      in
      (match linkage_width with
      | Some width -> mk_value (VInt width)
      | None ->
          let ws_desc =
            match rd with
            | WsBare (Some d) | WsQualified (_, d) -> Some d
            | WsLocal _ | WsScriptParam _ | WsLinkage _ | WsBare None
            | WsAlias _ | WsFaultFieldNotFound _ | WsFaultUnresolved _
            | WsUndeclared ->
                None
          in
          lower_length_of ctx expr ws_desc
            (fun () -> transform_identifier ctx id)
            id)

(** Transform condition.

    Operand-type dispatch:
    - Bytestring vs bytestring → PEqualsByteString / PLessThanByteString.
    - LINKAGE Data operand → wrap with PUnIData before integer compare,
      so an int-typed LINKAGE field can still be compared against a
      WS scalar.
    - Default integer comparison via PEq / PLt.

    The dispatch happens BEFORE the UnIData wrapper so we don't
    accidentally unwrap a bytestring as if it were Data-encoded. *)

(** Shared walker for CondContains / CondContainsOp (#159).

    Walks a Plutus [List Data] looking for an element that equals
    [item_data] (via PEqualsData). The list source is opened via
    [Transform_v3_helpers.with_iter_list], which navigates a
    FIELD-INDEX'd OCCURS LINKAGE field into the right txInfo
    position + applies UnListData, and falls back to a bare WS
    variable name when the target isn't a FIELD-INDEX subordinate.
    Either way the walker receives a UPLC list whose elements are
    Data values, and PEqualsData compares two Data values
    type-agnostically — works for List of B (bytestrings),
    List of I (integers), List of Constr (records), etc. *)
let cond_contains_walker ctx list_id item_data =
  (* DEF-B-09: freshen the self binder. *)
  let self_v = fresh_var "self" in
  let check_fn = fresh_var "check_contains" in
  let lst_param = fresh_var "lst" in
  let item_param = fresh_var "item" in
  let k_null = fresh_cont "null_check" in
  let null_result = fresh_var "null_result" in
  let k_head = fresh_cont "head_check" in
  let k_eq = fresh_cont "eq_check" in
  let k_tail = fresh_cont "tail_check" in
  let is_null = fresh_var "is_null" in
  let head_val = fresh_var "head" in
  let is_eq = fresh_var "is_eq" in
  let tail_val = fresh_var "tail" in
  (* The emptiness probe is a single [PNullList] test on the current
     spine cell — O(1) per recursion level, so each chain is descended
     exactly once by the search walk below. Probing via [PListLength]
     here would re-descend the whole remaining chain at every level:
     the length primop codegens to a full null/tail/addInteger walk
     ([List_helpers.generate_list_length]), so every authorized chain
     was measured once to decide emptiness and then searched again.
     The check itself is unchanged: empty ⟺ length zero, and head/tail
     stay guarded by this explicit null test (no builtin-fault path). *)
  let check_body =
    TLetCont (k_null, [null_result], TVar null_result,
      TLet (is_null, TPrimApp (PNullList, [TVar lst_param], k_null),
        TIf (TVar is_null,
          mk_value (VBool false),
          TLetCont (k_head, [head_val],
            TLetCont (k_eq, [is_eq],
              TIf (TVar is_eq, mk_value (VBool true),
                TLetCont (k_tail, [tail_val],
                  TApp (TVar check_fn, [TVar tail_val; TVar item_param]),
                  TPrimApp (PTailList, [TVar lst_param], k_tail))),
              TPrimApp (PEqualsData,
                [TVar head_val; TVar item_param], k_eq)),
            TPrimApp (PHeadList, [TVar lst_param], k_head)))))
  in
  let walker_fix =
    TApp (mk_value (VBuiltin "fix"), [
      TApp (mk_value (VBuiltin "lambda"), [
        TVar self_v;
        TApp (mk_value (VBuiltin "lambda"), [
          TVar lst_param;
          TApp (mk_value (VBuiltin "lambda"), [
            TVar item_param;
            TLet (check_fn, TVar self_v, check_body)])])])])
  in
  Transform_v3_helpers.with_iter_list ctx list_id (fun list_var ->
    TLet (check_fn, walker_fix,
      TApp (TApp (TVar check_fn, [mk_var list_var]), [item_data])))

(** First data_description named [name] anywhere in the linkage
    records (classify_occurs_group's scan): the leaf declaration the
    IS [NOT] OMITTED probe reads its shape from. *)
let find_datum_description linkage_records name =
  let rec scan entries =
    List.find_map
      (fun entry ->
         match entry.node with
         | DataDescription d when same_ident d.name name -> Some d
         | DataDescription d -> scan d.subordinates
         | ConditionName _ -> None)
      entries
  in
  List.find_map
    (fun (_record_name, _loc, entries) -> scan entries)
    linkage_records

let rec transform_condition ctx cond =
  TLocated (cond.loc, transform_condition_body ctx cond)

and transform_condition_body ctx cond =
  match cond.node with
  | CondCompare (left, op, right)
       when (* "X = TRUE/FALSE" or "TRUE/FALSE = X" with op ∈ {=, ≠}
               short-circuit the integer-PEq dispatch: emit X (or NOT X)
               as a Bool-typed CPS term. The PEq builtin would fail at
               runtime if applied to Bool values because it expects
               Integer; the right semantics is "X iff true". *)
            (match op with Equal | NotEqual -> true | _ -> false)
            && (let try_bool e = match e.node with
                  | AEOperand (OpBool b) -> Some b | _ -> None in
                match try_bool left, try_bool right with
                | Some _, None | None, Some _ -> true
                | _ -> false) ->
      let extract_bool_lit e = match e.node with
        | AEOperand (OpBool b) -> Some b | _ -> None
      in
      let lit, other =
        match extract_bool_lit left, extract_bool_lit right with
        | Some b, None -> b, right
        | None, Some b -> b, left
        | _ ->
            (* M59: unreachable — the `when` guard above proved exactly
               one side is a Bool literal; typed internal error instead
               of [assert false] if the guard logic ever regresses. *)
            Error.raise (Internal_invariant
              "boolean-literal condition rewrite: expected exactly one \
               Bool literal operand")
      in
      (* Equal+TRUE or NotEqual+FALSE → bool expression itself.
         Equal+FALSE or NotEqual+TRUE → negate. *)
      let negate =
        match op, lit with
        | Equal, true | NotEqual, false -> false
        | Equal, false | NotEqual, true -> true
        | _ ->
            (* M59: unreachable — the `when` guard restricted op to
               Equal/NotEqual; typed internal error instead of
               [assert false]. *)
            Error.raise (Internal_invariant
              "boolean-literal condition rewrite: operator/literal shape \
               mismatch after Equal/NotEqual guard")
      in
      let bool_term = transform_arith_expr ctx other in
      if not negate then bool_term
      else
        let result = fresh_var "boolneg" in
        TLet (result, bool_term,
          TIf (TVar result,
            mk_value (VBool false),
            mk_value (VBool true)))
  | CondCompare (left, op, right) ->
      let x = fresh_var "x" in
      let y = fresh_var "y" in
      let k = fresh_cont "cmp" in
      let cmp_result = fresh_var "cmp_result" in
      let either_bs = is_bytestring_expr ctx left || is_bytestring_expr ctx right in
      let either_txoutref =
        is_txoutref_data_expr ctx left || is_txoutref_data_expr ctx right
      in
      if either_txoutref then
        (match op with
         | Equal | NotEqual -> ()
         | LessThan | NotLessThan | GreaterThan | NotGreaterThan ->
             Error.raise (UnsupportedPattern
               "CURRENT-SPENDING-UTXO and UTXO-REFERENCE operands only \
                support equality comparisons in procedure conditions"));
      let left_is_data = is_linkage_field_expr ctx left in
      let right_is_data = is_linkage_field_expr ctx right in
      let wrap_operands body_fn =
        if either_txoutref then
          body_fn x y
        else if either_bs then
          (* Symmetric to the integer path: PUnBData a LINKAGE
             Data operand so PEqualsByteString sees a native
             ByteString (#135). *)
          maybe_unwrap_bs left_is_data x (fun x_ref ->
            maybe_unwrap_bs right_is_data y (fun y_ref ->
              body_fn x_ref y_ref))
        else
          maybe_unwrap_int left_is_data x (fun x_ref ->
            maybe_unwrap_int right_is_data y (fun y_ref ->
              body_fn x_ref y_ref))
      in
      let eq_op =
        if either_txoutref then PEqualsData
        else if either_bs then PEqualsByteString
        else PEq
      in
      let lt_op = if either_bs then PLessThanByteString else PLt in
      (* Bind [k] as the identity continuation so the resulting CPS
         term is closed under the "every cont reference is bound"
         rule. Identical idiom to [transform_arith_expr] above. The
         identity Lambda inlines away at O1+ via UPLC beta_reduce. *)
      TLetCont (k, [cmp_result], TVar cmp_result,
        TLet (x, transform_arith_expr ctx left,
          TLet (y, transform_arith_expr ctx right,
            wrap_operands (fun x_ref y_ref ->
              let xv = TVar x_ref and yv = TVar y_ref in
              match op with
              | Equal -> TPrimApp (eq_op, [xv; yv], k)
              | NotEqual ->
                  let eq_result = fresh_var "eq_result" in
                  TLet (eq_result, TPrimApp (eq_op, [xv; yv], k),
                    TIf (TVar eq_result, mk_value (VBool false),
                      mk_value (VBool true)))
              | LessThan -> TPrimApp (lt_op, [xv; yv], k)
              | NotLessThan ->
                  let lt_result = fresh_var "lt_result" in
                  TLet (lt_result, TPrimApp (lt_op, [xv; yv], k),
                    TIf (TVar lt_result, mk_value (VBool false),
                      mk_value (VBool true)))
              | GreaterThan ->
                  TPrimApp (lt_op, [yv; xv], k)
              | NotGreaterThan ->
                  let gt_result = fresh_var "gt_result" in
                  TLet (gt_result, TPrimApp (lt_op, [yv; xv], k),
                    TIf (TVar gt_result, mk_value (VBool false),
                      mk_value (VBool true)))))))
  | CondIdentifier (cond_name, var_name) ->
      (* CBL-33 boundary (a): the locked surface's `IF <datum> IS [NOT]
         OMITTED` (the QR route landing spells it
         [CondIdentifier ("OMITTED", <field>)]). When the condition
         name is that omission spelling and the TARGET VARIABLE itself
         declares no 88-level condition named OMITTED, lower the
         optional-datum presence probe. Otherwise fall through to the
         historical condition-name lowering, moved verbatim to
         [transform_condition_identifier] at the end of this recursion
         chain. The check is per-variable because `X IS <cond-name>`
         reads X's own 88 in COBOL: one variable's OMITTED condition
         must not capture another datum's omission test. Additive-only:
         a program that declared OMITTED keeps its meaning, and every
         shape the probe refuses was refused with [UndefinedCondition]
         before this lane. *)
      let var_declares_omitted =
        match List.assoc_opt var_name ctx.condition_values with
        | Some conds ->
            List.exists (fun (c, _value) -> same_ident c "OMITTED") conds
        | None -> false
      in
      if var_name <> "" && same_ident cond_name "OMITTED"
         && not var_declares_omitted
      then transform_omitted_probe ctx var_name
      else transform_condition_identifier ctx cond_name var_name
  | CondContains (list_id, item_id) ->
      (* #159 — walk list_id via with_iter_list so FIELD-INDEX'd
         OCCURS in LINKAGE navigates into the right V3 txInfo
         position and UnListData's. Item is lifted to Data via
         lift_operand_to_data — LINKAGE access chains already are
         Data, WS bytestrings get BData-wrapped, WS integers get
         IData-wrapped. Comparison uses PEqualsData which is
         type-agnostic across the Data taxonomy, so the walker
         works equally for List of B (bytestrings, e.g. signatories)
         and List of I (integers, e.g. WS OCCURS arrays). *)
      let item_term = lift_operand_to_data ctx (OpIdentifier item_id) in
      cond_contains_walker ctx list_id item_term
  | CondContainsOp (list_id, item_op) ->
      (* #159 — same shape as CondContains. item_op can be an
         OpArrayAccess (e.g. SIGNER-PKH(idx)) which yields Data
         directly; lift_operand_to_data is a no-op for already-
         Data operands and wraps the rest. *)
      let item_term = lift_operand_to_data ctx item_op in
      cond_contains_walker ctx list_id item_term
  | CondIn (item_op, arr_id) ->
      (* DEF-B-06: this emitted PListContains with the args as
         [list; elem] while the codegen's walker takes [elem; list],
         and fed the raw operand without a Data lift even though
         generate_list_contains compares with EqualsData — so the test
         never matched and could fault. Match the CondContains path:
         lift the item and reuse the shared walker (which also gets
         FIELD-INDEX'd OCCURS navigation via with_iter_list for free). *)
      let item_term = lift_operand_to_data ctx item_op in
      cond_contains_walker ctx arr_id item_term
  | CondNot cond ->
      let inner = transform_condition ctx cond in
      let result = fresh_var "not_result" in
      TLet (result, inner,
        TIf (TVar result, mk_value (VBool false), mk_value (VBool true)))
  | CondAnd (c1, c2) ->
      let left = transform_condition ctx c1 in
      let right = transform_condition ctx c2 in
      let left_result = fresh_var "and_left" in
      TLet (left_result, left,
        TIf (TVar left_result, right, mk_value (VBool false)))
  | CondOr (c1, c2) ->
      let left = transform_condition ctx c1 in
      let right = transform_condition ctx c2 in
      let left_result = fresh_var "or_left" in
      TLet (left_result, left,
        TIf (TVar left_result, mk_value (VBool true), right))
  | CondTrue -> mk_value (VBool true)
  | CondFalse -> mk_value (VBool false)
  (* L6: the parser's qualified-condition paths desugar to CondIdentifier
     before CPS, so this arm is believed unreachable; it is retained
     because the condition TYPE admits the constructor and the match
     must stay exhaustive. *)
  | CondQualified (cond_name, field, record) ->
      let field_term = TSelect (transform_identifier ctx record, field) in
      TApp (mk_value (VBuiltin "hasCondition"),
        [field_term; mk_value (VString cond_name)])

(** Historical 88-level condition-name lowering for [CondIdentifier],
    moved verbatim out of the [CondIdentifier] arm when the
    IS [NOT] OMITTED presence probe (CBL-33 boundary (a)) took over
    the [cond_name = "OMITTED"] spelling with a non-empty target. *)
and transform_condition_identifier ctx cond_name var_name =
      let resolved_var_term =
        if var_name = "" then
          (try
             let var, _ = List.find (fun (_v, conds) ->
               List.exists (fun (c, _) -> c = cond_name) conds
             ) ctx.condition_values in
             transform_identifier ctx var
           with Not_found ->
             Error.raise (UndefinedCondition ("<unknown>", cond_name)))
        else
          transform_identifier ctx var_name
      in
      let var_for_conditions =
        if var_name = "" then
          (try
             let var, _ = List.find (fun (_v, conds) ->
               List.exists (fun (c, _) -> c = cond_name) conds
             ) ctx.condition_values in
             var
           with Not_found ->
             Error.raise (UndefinedCondition ("<unknown>", cond_name)))
        else
          var_name
      in
      (try
         let conditions = List.assoc var_for_conditions ctx.condition_values in
         let cond_value = List.assoc cond_name conditions in
         let value_term =
           try mk_value (VInt (int_of_string cond_value))
           with Failure _ ->
             (* 88-level VALUE "STR" is compared against a PIC X
                bytestring field; emit the literal as VByteString
                so PEqualsByteString sees matching constant types.
                Previously emitted as VString → "con string …" →
                runtime "Expected bytestring" when paired with a
                bytestring field. *)
             mk_value (VByteString (Bytes.of_string cond_value))
         in
         (* If the underlying CABOL variable is a LINKAGE field (or
            sub-field), [resolved_var_term] carries a Data-typed
            value — PEq would then crash at runtime with "Type
            mismatch: Expected integer constant". Wrap with PUnIData
            for integer conditions, PUnBData for bytestring
            conditions. The wrap is a no-op for WS variables. *)
         let var_is_linkage =
           Field_resolver.find_field_hierarchical
             ctx.linkage_records ctx.linkage_param_names var_for_conditions
           <> None
           && not (is_value_override ctx var_for_conditions)
         in
         let value_is_bytestring =
           match value_term with
           | TValue (VString _) | TValue (VByteString _) -> true
           | _ -> false
         in
         let k = fresh_cont "cond_check" in
         let cc_result = fresh_var "cond_check_result" in
         let primop = if value_is_bytestring then PEqualsByteString else PEq in
         let unwrap = if value_is_bytestring then PUnBData else PUnIData in
         let body unwrapped_term =
           TLetCont (k, [cc_result], TVar cc_result,
             TPrimApp (primop, [unwrapped_term; value_term], k))
         in
         if var_is_linkage then
           let holder = fresh_var "cc_var" in
           let unwrapped = fresh_var "cc_unwrapped" in
           TLet (holder, resolved_var_term,
             bind_primop unwrap [TVar holder] unwrapped
               (body (TVar unwrapped)))
         else
           body resolved_var_term
       with Not_found ->
         Error.raise (UndefinedCondition (var_for_conditions, cond_name)))

(** CBL-33 boundary (a) — lowering for `IF <datum> IS [NOT] OMITTED`,
    the locked surface's optional-datum presence test (the QR route
    landing spells it [CondIdentifier ("OMITTED", <field>)] because
    the condition ADT has no omission constructor).

    Encoding: the locked fixture documents an OPTIONAL datum field as
    the Plutus Maybe — [Just <payload>] is [Constr 0 [<payload>]],
    [Nothing] is [Constr 1 []]; [src/kernel/sc_fixture.ml] encodes the
    same convention for Spending's Maybe Datum. The probe reads the
    wrapper's Constr tag with the data-constr-tag machinery:
    [UnConstrData -> FstPair -> PEq 1]. [FstPair] of [unConstrData]
    yields the tag as a raw Integer (per the note at transform.ml's
    reference-input inline-datum check), so no [PUnIData] unwrap is
    needed. `IS OMITTED` is true on tag 1 (Nothing); the parser's
    `IS NOT OMITTED` reaches this term through the existing [CondNot]
    lowering, i.e. true on tag 0 (Just).

    Fail-closed on malformed shapes, located at the enclosing
    statement:
    - a name resolving to no LINKAGE field raises UndefinedCondition —
      the pre-lowering refusal class, unchanged;
    - the linkage record itself is refused (a script argument is
      always present);
    - the TX-INFO and REDEEMER roots are refused too: they are
      always-present script arguments whose shape no preamble pins to
      the Maybe convention, so a wrapper-tag read would answer an
      arbitrary datum's own tag (a Constr-1 redeemer would read as
      "omitted"; an integer redeemer would error in unConstrData);
    - the purpose-payload root answers the preamble's omitted-flag
      when the declared child is OPTIONAL (M4: Nothing reaches the
      body with the flag set; Just binds the inner payload with the
      flag clear, whatever its own Constr tag); a non-optional
      payload keeps the constant NOT-omitted, since the preamble
      requires the Maybe Just and binds the unwrapped payload to
      that root before any body statement runs, so reaching the
      body proves presence;
    - a leaf that is not a plain USAGE DATA field — wrong usage,
      OCCURS list, MAP-OF map — is refused, naming the declaration.

    A declared 88-level condition named OMITTED never reaches this
    function (the arm dispatches it to
    [transform_condition_identifier] first), so no existing program
    changes meaning. *)
and transform_omitted_probe ctx var_name =
  let refuse msg = Error.raise_located !Utils.current_stmt_loc msg in
  let undefined () = Error.raise (UndefinedCondition (var_name, "OMITTED")) in
  (* The presence probe itself: [UnConstrData -> FstPair -> PEq 1].
     The tag comes out as a raw Integer (FstPair of unConstrData per
     Plutus's typing), so the comparison is PEq with no PUnIData. *)
  let probe data_term =
    let holder = fresh_var "omit_val" in
    let pair = fresh_var "omit_pair" in
    let tag = fresh_var "omit_tag" in
    let omitted = fresh_var "omit_flag" in
    let k = fresh_cont "omit" in
    TLet (holder, data_term,
      bind_primop PUnConstrData [TVar holder] pair (
        bind_primop PFstPair [TVar pair] tag (
          TLetCont (k, [omitted], TVar omitted,
            TPrimApp (PEq, [TVar tag; mk_value (VInt 1)], k)))))
  in
  match
    Field_resolver.find_field_hierarchical ctx.linkage_records
      ctx.linkage_param_names var_name
  with
  | None -> undefined ()
  | Some { field_path = []; param_name; _ } ->
      (* Root-depth resolution: [Linkage_role.explode_field_roots]
         exposes the role groups (TxInfo, Redeemer, and the purpose
         payload) as root-depth names, but the three roots do not
         share one runtime shape, so the probe dispatches per role.

         TX-INFO and REDEEMER are always-present script arguments
         whose shape no preamble pins to the Maybe convention — the
         S-02A preamble binds them raw. A wrapper-tag read there would
         answer an arbitrary datum's own tag (a Constr-1 redeemer
         would read as "omitted"; an integer redeemer would error in
         unConstrData): refuse, located at the IF.

         The purpose payload (the SPENDING datum root) IS
         preamble-enforced present: the S-02A preamble validates the
         Maybe Just tag ("S-02A: Spending datum is not Just") and
         binds field 0 of the Just — the unwrapped payload — to this
         root before any body statement runs (generate_v3_preamble).
         Reaching the body therefore proves the payload present, so
         the omission question is settled before it is asked: answer
         the constant NOT-omitted. (Non-Spending purposes validate
         their payload the same way before the body and bind this
         root's name to no var at all — the constant answer keeps
         those programs compiling and truthful too.) *)
      let pieces = ctx.linkage_pieces in
      let is_root n =
        match n with Some p -> same_ident p param_name | None -> false
      in
      if is_root pieces.txinfo then
        refuse
          (Printf.sprintf
             "IS [NOT] OMITTED tests the optional presence of a datum \
              field; '%s' is the script context's tx-info argument, \
              which is always present and carries no optional wrapper"
             var_name)
      else if is_root pieces.redeemer then
        refuse
          (Printf.sprintf
             "IS [NOT] OMITTED tests the optional presence of a datum \
              field; '%s' is the script context's redeemer argument, \
              which is always present and carries no optional wrapper"
             var_name)
      else if is_root pieces.datum then
        (* M4: an OPTIONAL payload child is a real Maybe — the
           preamble walker binds the child's omitted-flag, and the
           probe reads it (Nothing reaches the body with the flag
           set). A non-optional payload is preamble-enforced present
           exactly as before: the constant NOT-omitted, with the
           parser's NOT spelling negating it at the CondNot arm. *)
        let descs =
          Cabol_common.Linkage_role.si_child_descs ctx.linkage_records
            ctx.linkage_pieces
        in
        let is_optional =
          match
            List.find_opt
              (fun (d : Cabol_common.Ast.data_description) ->
                same_ident d.name var_name)
              descs
          with
          | Some d -> d.optional_item
          | None -> false
        in
        if not is_optional then mk_value (VBool false)
        else
          (* Flags allocate exactly for tagged records, and the
             walker (or the ANY tail above it) binds every allocated
             flag — so a miss means untagged, where the legacy
             preamble requires presence: the M3 constant answer. *)
          match
            List.assoc_opt
              (String.uppercase_ascii var_name)
              ctx.omitted_flags
          with
          | Some flag -> TVar flag
          | None -> mk_value (VBool false)
      else
        refuse
          (Printf.sprintf
             "IS [NOT] OMITTED tests the optional presence of a datum \
              field; '%s' is the script-argument record %s itself and \
              is always present" var_name param_name)
  | Some _ ->
      (match find_datum_description ctx.linkage_records var_name with
       | None -> undefined ()
       | Some d ->
           if d.occurs <> None then
             refuse
               (Printf.sprintf
                  "IS [NOT] OMITTED requires a plain optional datum \
                   field; '%s' is declared OCCURS (a list, not an \
                   optional datum)" var_name)
           else if d.map_of <> None then
             refuse
               (Printf.sprintf
                  "IS [NOT] OMITTED requires a plain optional datum \
                   field; '%s' is declared MAP-OF (a map, not an \
                   optional datum)" var_name)
           else if d.usage <> Some Data then
             refuse
               (Printf.sprintf
                  "IS [NOT] OMITTED requires a USAGE DATA (optional \
                   datum) field; '%s' declares a different usage" var_name)
           else
             probe (transform_identifier ctx var_name))
