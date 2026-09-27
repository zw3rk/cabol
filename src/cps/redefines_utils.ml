(** Utilities for handling REDEFINES clause *)

open Cabol_common.Ast

type field_info = {
  name : string;
  pic : string option;
  offset : int;  (* Offset in digits/characters from start of record *)
  length : int;  (* Length in digits/characters *)
  level : int;   (* Numeric level *)
  redefines : string option;
}

(** Calculate length from PIC clause.

    DEF-B-13: the previous single anchored regex matched only an
    uppercase [9X](n) prefix — "9(8)X" reported 8 (trailing category
    ignored) and lowercase pictures fell through to the length-1 floor.
    Uppercase first, then scan the whole picture: runs of category
    characters contribute one position each, and a parenthesised repeat
    multiplies the run that precedes it. *)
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
  let rec scan i run acc =
    if i >= n then acc + run
    else
      let c = pic.[i] in
      if c = '(' then begin
        let close =
          match String.index_from_opt pic (i + 1) ')' with
          | Some j -> j
          | None -> n
        in
        let reps =
          match
            int_of_string_opt (String.sub pic (i + 1) (close - i - 1))
          with
          | Some k when k > 0 -> k
          | _ -> 1
        in
        let run = if run = 0 then 1 else run in
        scan (min n (close + 1)) 0 (acc + run * reps)
      end
      else if is_position c then scan (i + 1) (run + 1) acc
      else scan (i + 1) run acc
  in
  max 1 (scan 0 0 0)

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
             } in
             (name, (base_name, extraction_info)) :: acc
         | None -> acc)
    | None -> acc
  ) [] field_map