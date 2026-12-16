(** LINKAGE as destructuring of the one script argument.

    A V3 script is one [lam ctx] over ScriptContext =
    [Constr 0 [TxInfo; Redeemer; ScriptInfo]]. The LINKAGE SECTION
    names that value and its Constr fields as a COBOL record:

    {[
      01 SCRIPT-CONTEXT.
         05 TX-INFO.
         05 REDEEMER.
         05 SCRIPT-INFO.
            10 DATUM.
    ]}

    Immediate 05s of the argument 01 are positional ScriptContext
    fields (0 TxInfo, 1 Redeemer, 2 ScriptInfo). Under ScriptInfo,
    one named child is the purpose payload (spending datum, certifying
    certificate, …); two named children are leading Constr field then
    payload.

    Extra top-level 01s are not the argument — they are SELECT
    REFERENCE-INPUT records. Names do not claim roles. *)

open Ast

type pieces = {
  context : string option;
  txinfo : string option;
  redeemer : string option;
  script_info : string option;
  datum : string option;
}

let empty =
  {
    context = None;
    txinfo = None;
    redeemer = None;
    script_info = None;
    datum = None;
  }

let is_filler name = String.uppercase_ascii name = "FILLER"

let same a b = String.uppercase_ascii a = String.uppercase_ascii b

let groups entries =
  List.filter_map
    (fun (e : data_entry node) ->
      match e.node with
      | DataDescription d -> Some d
      | ConditionName _ -> None)
    entries

let name_of (d : data_description) =
  if is_filler d.name then None else Some d.name

let named (d : data_description) = not (is_filler d.name)

(** Lane 95 r2 N3: a REDEFINES overlay occupies no position (the
    same convention as the TxInfo boundary walk in
    [Transform.check_txinfo_positions]), so it is skipped when
    resolving the datum role: the datum of an untagged script-info
    group is its only named non-alias child, else its second named
    non-alias child (leading Constr field then payload). A datum
    group declared before a named SPENDING-REF is therefore NOT
    repaired here: positionally it is the leading field, and names
    are arbitrary, so no checkable rule distinguishes it — that
    sharp edge is a GAPS line, not a silent rebind. Reads through
  the alias itself keep the generic REDEFINES storage semantics
  (the alias picture over the base storage, not a structural
  descent): a base group and an alias whose pictures disagree read
  different Data shapes, so such a declaration is
  self-contradictory and faults on one side or the other. *)
let payload_name si_desc =
  let kids =
    List.filter
      (fun d -> named d && d.redefines = None)
      (groups si_desc.subordinates)
  in
  match kids with
  | [ only ] -> Some only.name
  | _ :: payload :: _ -> Some payload.name
  | [] -> None

let of_records ~skip records =
  let skip_u = List.map String.uppercase_ascii skip in
  let keep (name, _, _) =
    not (List.exists (fun s -> same name s) skip_u)
  in
  match List.filter keep records with
  | [ (ctx_name, _, entries) ] ->
      let kids = groups entries in
      let at i =
        match List.nth_opt kids i with
        | Some d -> name_of d
        | None -> None
      in
      let script_info_desc = List.nth_opt kids 2 in
      {
        context = (if is_filler ctx_name then None else Some ctx_name);
        txinfo = at 0;
        redeemer = at 1;
        script_info = at 2;
        datum =
          (match script_info_desc with
           | Some d -> payload_name d
           | None -> None);
      }
  | _ -> empty

let rec find_group_in_entries name entries =
  match entries with
  | [] -> None
  | entry :: rest -> (
      match entry.node with
      | DataDescription d ->
          if same d.name name then Some (d.name, entry.loc, d.subordinates)
          else (
            match find_group_in_entries name d.subordinates with
            | Some _ as found -> found
            | None -> find_group_in_entries name rest)
      | ConditionName _ -> find_group_in_entries name rest)

let find_group name records =
  let rec walk = function
    | [] -> None
    | (n, loc, entries) :: rest ->
        if same n name then Some (n, loc, entries)
        else (
          match find_group_in_entries name entries with
          | Some _ as found -> found
          | None -> walk rest)
  in
  walk records

(** The script-info group's own description: the third 05-or-deeper
    group of the context 01 (the same positional rule as
    [of_records]). Needed because [find_group] returns a group's
    location and subordinates but not its own description, and the
    TAG/OPTIONAL clauses live on the description. *)
let script_info_desc records pieces =
  match pieces.context with
  | None -> None
  | Some ctx -> (
      match find_group ctx records with
      | None -> None
      | Some (_, _, entries) -> List.nth_opt (groups entries) 2)

(** Direct children of the script-info group in declared position
    order (named items and FILLERs alike; condition names excluded).
    [] when there is no context record or no script-info group. *)
let si_child_descs records pieces =
  match script_info_desc records pieces with
  | None -> []
  | Some si -> groups si.subordinates

(** True when the script-info group carries a TAG clause (word or
    number). Only then does the M4 walker drive the preamble
    bindings; untagged records keep the legacy fixed arms. *)
let si_tagged records pieces =
  match script_info_desc records pieces with
  | None -> false
  | Some si -> si.tag <> None

(** Field resolution still keys off 01-shaped records. After nesting,
    TxInfo / Redeemer / datum are 05/10 groups; expose them as extra
    records so [BENEFICIARY OF VESTING-DATUM] binds to the datum Data,
    not a TSelect through ScriptContext.

    EP-CABOL M2: the script-info group itself is a root too, bound to
    the preamble's script-info variable (narrowed under a named
    purpose, raw under ANY), so the declared item and its children
    (e.g. SPENDING-REF) resolve. It sorts after the datum root, so
    every name that resolved before keeps its resolution; only names
    that fell through to the context record (and failed in the
    backend) are newly captured. *)
let explode_field_roots records pieces =
  let add opt acc =
    match opt with
    | None -> acc
    | Some name -> (
        match find_group name records with
        | Some triple -> triple :: acc
        | None -> acc)
  in
  add pieces.txinfo []
  |> add pieces.redeemer
  |> add pieces.datum
  |> add pieces.script_info
  |> List.rev
  |> fun extra -> extra @ records

type ledger_table = {
  field : int;
  item : data_description;
  at : loc;
  minimum : int;
  maximum : int;
  is_map : bool;
}

(* Only direct TxInfo children bind ledger collections. A FIELD-INDEX on
   a payload or on a nested record belongs to a different coordinate system. *)
let ledger_tables (program : program) =
  let records = program.data.node.linkage_records in
  let skip = List.filter_map (function SelectReferenceInput (name, _, _) ->
      Some name | _ -> None) program.environment.node.reference_inputs in
  let roles = of_records ~skip records in
  let tx = Option.bind roles.context (fun name ->
    Option.bind (find_group name records) (fun (_, _, es) ->
      List.find_opt (fun (d : data_description) -> Some d.name = roles.txinfo)
        (groups es))) in
  match tx with
  | None -> []
  | Some t ->
      List.filter_map (fun e -> match e.node with
        | DataDescription d when d.redefines = None -> Some (d, e.loc)
        | _ -> None) t.subordinates
      |> List.mapi (fun i ((item : data_description), at) ->
        let index = match item.field_index with
          | None when t.tag <> None -> Some i
          | explicit -> explicit in
        match index, item.occurs with
        | Some field, Some (maximum, _) ->
            let minimum = match item.occurs_depending with
              | None -> maximum | Some (n, _) -> n in
            let table is_map = Some {field; item; at; minimum; maximum; is_map} in
            (match field with
             | 0 | 1 | 2 | 5 | 8 | 13 -> table false
             | 4 | 6 | 9 | 10 | 12 -> table true
             | _ -> None)
        | _ -> None)
      |> List.filter_map Fun.id
