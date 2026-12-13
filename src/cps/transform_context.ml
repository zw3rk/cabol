(** CBL-77 declaration collection and the residual lookup context.
    See the [.mli] for what survives of the former lowering context
    and why. *)

open Cabol_common.Ast

type cbl77_decl = {
  c77_spelling : string;
  c77_ws : bool;
  c77_path : string list;
  c77_parent : string option;
  c77_cond : bool;
  c77_loc : Cabol_common.Ast.loc;
  c77_alias : bool;
  c77_group_leaf : bool;
}

(** Case-insensitive DATA DIVISION name equality (DEF-B-10; COBOL
    names are case-insensitive). *)
let cbl77_same_ident a b =
  String.uppercase_ascii a = String.uppercase_ascii b

(** Collect every denotable declaration, in declaration order
    (WORKING-STORAGE pre-order, then LINKAGE records in order, each
    record name before its entries pre-order — the same WS-then-
    LINKAGE order CBL-61 reports). FILLER (any case) is excluded (A2);
    REDEFINES aliases and group-REDEFINES leaves are ordinary
    [DataDescription] entries so they are collected like any other
    item; LINKAGE 01 record names count as data names (a bare record
    name reads the whole record, [linkage_result_chain]). LEDGER-
    and WITNESS-STORAGE are excluded: the lowering never reads them,
    so their declarations can never be denoted. *)
let cbl77_collect_decls ws_entries linkage_records =
  (* [under_redef] is true inside a redefining entry: any ancestor
     carries REDEFINES (the structural form of
     [desc_is_redefines_alias] without the own clause). *)
  let rec walk ws under_redef path parent acc entries =
    List.fold_left
      (fun acc entry ->
        match entry.node with
        | DataDescription desc ->
            let alias = desc.redefines <> None in
            let acc =
              if cbl77_same_ident desc.name "FILLER" then acc
              else
                {
                  c77_spelling = desc.name;
                  c77_ws = ws;
                  c77_path = path;
                  c77_parent = parent;
                  c77_cond = false;
                  c77_loc = entry.loc;
                  c77_alias = alias;
                  c77_group_leaf = under_redef;
                }
                :: acc
            in
            walk ws
              (under_redef || alias)
              (path @ [ desc.name ])
              (Some desc.name) acc desc.subordinates
        | ConditionName cn ->
            {
              c77_spelling = cn.cn_name;
              c77_ws = ws;
              c77_path = path;
              c77_parent = parent;
              c77_cond = true;
              c77_loc = entry.loc;
              c77_alias = false;
              c77_group_leaf = under_redef;
            }
            :: acc)
      acc entries
  in
  let ws = walk true false [] None [] ws_entries in
  let all =
    List.fold_left
      (fun acc (rname, rloc, entries) ->
        let acc =
          if cbl77_same_ident rname "FILLER" then acc
          else
            {
              c77_spelling = rname;
              c77_ws = false;
              c77_path = [];
              c77_parent = None;
              c77_cond = false;
              c77_loc = rloc;
              c77_alias = false;
              c77_group_leaf = false;
            }
            :: acc
        in
        walk false false [ rname ] (Some rname) acc entries)
      ws linkage_records
  in
  List.rev all

(** G1 (user decision 2026-10-30 "Restrict WS duplicates"): the
    01 (or 77) record a WS declaration belongs to — its outermost
    ancestor, or its own spelling for a top-level 01/77. Two
    declarations share a record iff these match case-insensitively.
    Uppercase form. *)
let cbl77_record_key d =
  match d.c77_path with
  | [] -> String.uppercase_ascii d.c77_spelling
  | top :: _ -> String.uppercase_ascii top

(** The display name of the record [d] belongs to: the declared
    spelling of its outermost ancestor (the 01/77's own spelling for
    a top-level item). *)
let cbl77_record_display d =
  match d.c77_path with
  | [] -> d.c77_spelling
  | top :: _ -> top

type context = { vars : (Cabol_common.Ast.identifier * Cps_ast.var) list }

let empty_context = { vars = [] }

(** Look up a variable in context, falling back to the original name.
    Lane 69 r3 (user decision 2026-11-11, "names are case-sensitive"):
    the match is exact — a case-variant reference must never resolve
    through this fallback (the CBL-84 pre-pass refuses it first). *)
let lookup_var ctx id =
  match List.find_opt (fun (k, _) -> String.equal k id) ctx.vars with
  | Some (_, v) -> v
  | None -> id
