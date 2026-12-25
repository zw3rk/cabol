(** Utilities for handling REDEFINES clause *)

open Cabol_common.Ast

type field_info = {
  name : string;
  pic : string option;
  offset : int;  (* Offset in digits/characters from start of record *)
  length : int;  (* Length in digits/characters *)
  level : int;   (* Numeric level *)
  redefines : string option;
  occurs : int option;
      (* Lane 36 round 8 (N2): the item's own OCCURS repetition count
         ([None] when its declaration carries no OCCURS clause). *)
  occurs_dynamic : bool;
      (* Lane 36 round 8 (N2): the item's own OCCURS DYNAMIC flag. *)
}

(** Repeat count from a [(n)] PIC clause, overflow-guarded (R2
    Non-Midnight PIC): counts beyond the host [int] (e.g.
    [X(max_int)X]) previously wrapped to a negative width or fell
    back to 1. Decode via [Z], clamp to a safe bound so accumulators
    can never overflow into negative/[Bytes.create] crashes; the
    clamp is far beyond any allocatable picture, so downstream
    allocation failure stays a clean located error. *)
let pic_repeat_cap = 1_000_000

let pic_repeat_count txt =
  match (try Some (Z.of_string txt) with _ -> None) with
  | Some z when z > Z.zero ->
      if z > Z.of_int pic_repeat_cap then pic_repeat_cap else Z.to_int z
  | _ -> 1

(** Calculate length from PIC clause.

    DEF-B-13: the previous single anchored regex matched only an
    uppercase [9X](n) prefix — "9(8)X" reported 8 (trailing category
    ignored) and lowercase pictures fell through to the length-1 floor.
    Uppercase first, then scan the whole picture: category characters
    contribute one position each, and a parenthesised repeat binds to
    the SINGLE preceding symbol (count-includes-symbol: [c(n)] is [n]
    copies of [c], the pinned rule [pic_expand_repeats] implements by
    expansion) — never to the whole preceding run ([99(3)] is 4, not
    6). This is the canonical PIC-width helper: the CIR display
    length delegates here, and the midnight/VALUE-width sites mirror
    the same rule. *)
let pic_length pic_str =
  let pic = String.uppercase_ascii pic_str in
  let n = String.length pic in
  let is_position = function
    (* Display-position categories: numeric, alphabetic, edited. S
       (sign), V (assumed decimal point) and P (scaling) occupy no
       storage and are skipped. *)
    | '9' | 'X' | 'A' | 'Z' | 'B' | '0' | '*' | '$' | '-' | '+' | '/'
    | ',' | '.' -> true
    | _ -> false
  in
  let rec scan i prev_counted acc =
    if i >= n then acc
    else
      let c = pic.[i] in
      if
        (c = 'C' || c = 'D') && i + 1 < n
        && (pic.[i + 1] = 'R' || pic.[i + 1] = 'B')
        && pic.[i + 1] = (if c = 'C' then 'R' else 'B')
      then
        (* R2 Non-Midnight PIC: [CR]/[DB] credit symbols each occupy
           TWO display positions ([999CR] is 5, [9(4)DB]/[9(4)CR] are
           both 6). A following [(n)] repeat binds to the pair as the
           pair's last symbol was counted, adding [2 * (n - 1)]. *)
        let pair_reps =
          if i + 2 < n && pic.[i + 2] = '(' then
            match String.index_from_opt pic (i + 2) ')' with
            | Some close ->
                let reps =
                  pic_repeat_count
                    (String.sub pic (i + 3) (close - i - 3))
                in
                (reps, close)
            | None -> (1, i + 1)
          else (1, i + 1)
        in
        let reps, last = pair_reps in
        scan (min n (last + 1)) false (acc + (2 * reps))
      else if c = '(' then begin
        match String.index_from_opt pic (i + 1) ')' with
        | None -> scan (i + 1) false acc
        | Some close ->
            let reps =
              pic_repeat_count (String.sub pic (i + 1) (close - i - 1))
            in
            (* The symbol before [(] was already counted once; a
               repeat to [reps] copies adds [reps - 1] more — and
               only that symbol, not the preceding run. *)
            let acc = if prev_counted then acc + (reps - 1) else acc in
            scan (min n (close + 1)) false acc
      end
      else if is_position c then scan (i + 1) true (acc + 1)
      else scan (i + 1) false acc
  in
  max 1 (scan 0 false 0)

(** Get numeric level from level_number type *)
(* L11: single definition lives in Field_analysis; aliased here. *)
let level_to_int = Field_analysis.level_to_int

(** Build field information with calculated offsets *)
let build_field_map entries =
  let rec process_entries current_offset parent_level entries acc =
    match entries with
    | [] -> (acc, current_offset)
    | entry :: rest ->
        match entry.node with
        | DataDescription desc ->
            let level = level_to_int desc.level in
            if level <= parent_level && parent_level > 0 then
              (* This entry is at same or higher level than parent, stop processing *)
              (acc, current_offset)
            else
              let length = Option.fold ~none:1 ~some:pic_length desc.picture in
              let offset =
                match desc.redefines with
                | Some base_name -> (
                    match List.find_opt (fun fi -> fi.name = base_name) acc with
                    | Some base -> base.offset
                    | None -> current_offset)
                | None -> current_offset
              in
              let field_info = {
                name = desc.name;
                pic = desc.picture;
                offset;
                length;
                level;
                redefines = desc.redefines;
                occurs =
                  (match desc.occurs with
                   | Some (n, _) -> Some n
                   | None -> None);
                occurs_dynamic = desc.occurs_dynamic;
              } in
              (* Check if this is a group item (no PIC clause) *)
              if desc.picture = None && desc.redefines = None then
                (* Group item - process subordinate items *)
                let (sub_items, sub_rest) = collect_subordinates level rest in
                let (sub_acc, sub_offset) = process_entries current_offset level sub_items [] in
                process_entries sub_offset parent_level sub_rest ((field_info :: sub_acc) @ acc)
              else if desc.redefines <> None then
                (* REDEFINES overlays the base; do not advance the record
                   offset. Group REDEFINES still walks subordinates from the
                   base offset so YEAR/MONTH sit at 0/4, not after the base. *)
                let sub_items, sub_rest =
                  if desc.picture = None then collect_subordinates level rest
                  else [], rest
                in
                let sub_acc, _ =
                  process_entries field_info.offset level sub_items []
                in
                process_entries current_offset parent_level sub_rest
                  ((field_info :: sub_acc) @ acc)
              else
                (* Elementary item - advance offset *)
                process_entries (current_offset + length) parent_level rest (field_info :: acc)
        | ConditionName _ ->
            (* Skip condition names *)
            process_entries current_offset parent_level rest acc
  
  and collect_subordinates parent_level entries =
    (* Collect all entries subordinate to the given level *)
    let rec collect acc = function
      | [] -> (List.rev acc, [])
      | (entry :: rest) as all ->
          match entry.node with
          | DataDescription desc ->
              let level = level_to_int desc.level in
              if level > parent_level then
                collect (entry :: acc) rest
              else
                (List.rev acc, all)
          | ConditionName _ ->
              collect (entry :: acc) rest
    in
    collect [] entries
  in
  
  let (field_list, _) = process_entries 0 0 entries [] in
  (* Convert to map *)
  List.fold_left (fun map info -> (info.name, info) :: map) [] (List.rev field_list)

(** Build REDEFINES extraction info *)
let build_redefines_map field_map =
  List.fold_left (fun acc (name, info) ->
    match info.redefines with
    | Some base_name ->
        (* Find the base field to get its offset *)
        (match List.assoc_opt base_name field_map with
         | Some base_info ->
             let extraction_info : Redefines_types.redefines_info = {
               base_field = base_name;
               base_pic = base_info.pic;
               redef_pic = info.pic;
               offset = info.offset - base_info.offset;
               length = info.length;
               redef_occurs = info.occurs;
               redef_occurs_dynamic = info.occurs_dynamic;
             } in
             (name, (base_name, extraction_info)) :: acc
         | None -> acc)
    | None -> acc
  ) [] field_map

(** DEF-B-03: register the elementary subordinates of a group REDEFINES.

    [build_redefines_map] only admits entries whose OWN redefines clause
    is non-None, so in

      01 WS-DATE PIC 9(8).
      01 DATE-REC REDEFINES WS-DATE.
         05 YEAR  PIC 9(4).
         05 MONTH PIC 9(2).

    YEAR/MONTH never entered the map and every read fell through to the
    0-initialized WS binding. Note that build_field_map cannot supply
    their offsets either: the parser nests subordinates under the group
    (desc.subordinates), so the flat collector never sees them. This walk
    therefore computes left-anchored digit offsets directly from the
    subordinate PICs, relative to the redefines base. Leaves carrying
    their own REDEFINES are skipped (the own map owns them); entries are
    appended after the own map so direct entries keep priority.

    Round 16 (controller decision K1): the collector also carries each
    leaf's own [desc.picture], recorded as [redef_pic] — the leaf whose
    offset and length the lowering extracts — so lane 37 judges group
    leaves by that picture exactly as own-REDEFINES aliases. *)
let build_group_redefines_map entries field_map =
  (* R2 Shared: walk returns the threaded [(pos, acc)] so siblings
     appearing AFTER a nested group are neither dropped nor
     mis-offset (the old group arm recursed on [desc.subordinates]
     alone and discarded [rest]). *)
  let rec collect pos acc = function
    | [] -> (pos, acc)
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             if desc.picture <> None && desc.redefines = None then
               let len =
                 pic_length (match desc.picture with Some p -> p | None -> "")
               in
               (* Lane 36 round 8 (N2): carry the leaf's own OCCURS
                  fact with the offset/length/picture the record
                  keeps. *)
               let leaf_occurs =
                 match desc.occurs with
                 | Some (n, _) -> Some n
                 | None -> None
               in
               collect (pos + len)
                 (( desc.name,
                    pos,
                    len,
                    desc.picture,
                    leaf_occurs,
                    desc.occurs_dynamic )
                 :: acc)
                 rest
             else if desc.picture = None && desc.redefines = None then begin
               let pos', acc' = collect pos acc desc.subordinates in
               collect pos' acc' rest
             end
             else
               (* own REDEFINES leaf/group: build_redefines_map owns it *)
               collect pos acc rest
         | ConditionName _ -> collect pos acc rest)
  in
  let rec walk acc = function
    | [] -> acc
    | entry :: rest ->
        (match entry.node with
         | DataDescription desc ->
             let acc =
               match (desc.redefines, desc.picture) with
               | Some base_name, None ->
                   let base_info = List.assoc_opt base_name field_map in
                   let _, leaves = collect 0 [] desc.subordinates in
                   List.fold_left
                     (fun acc
                          ( leaf_name,
                            rel,
                            len,
                            leaf_pic,
                            leaf_occurs,
                            leaf_occurs_dynamic ) ->
                       if List.mem_assoc leaf_name acc then acc
                       else
                         let extraction_info :
                             Redefines_types.redefines_info =
                           {
                             base_field = base_name;
                             base_pic =
                               (match base_info with
                                | Some bi -> bi.pic
                                | None -> None);
                             redef_pic = leaf_pic;
                             offset = rel;
                             length = len;
                             redef_occurs = leaf_occurs;
                             redef_occurs_dynamic = leaf_occurs_dynamic;
                           }
                         in
                         (leaf_name, (base_name, extraction_info)) :: acc)
                     acc leaves
               | _ -> acc
             in
             walk acc rest
         | ConditionName _ -> walk acc rest)
  in
  walk [] entries

(** Combined map: entries with their own REDEFINES clause, plus the
    elementary subordinates of REDEFINES groups (DEF-B-03). *)
let build_full_redefines_map entries =
  let field_map = build_field_map entries in
  build_redefines_map field_map @ build_group_redefines_map entries field_map