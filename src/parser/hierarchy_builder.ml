(** Build hierarchical data structures from flat parsed entries *)

open Cabol_common.Ast

(** Convert a flat list of data entries into a hierarchical structure *)
let build_hierarchy entries =
  (* Helper to get the numeric level value *)
  let level_to_int = function
    | Level01 -> 1
    | Level05 -> 5
    | Level10 -> 10
    | Level15 -> 15
    | Level20 -> 20
    | Level25 -> 25
    | Level77 -> 77
    | Level88 -> 88
  in
  
  (* Stack to track current hierarchy *)
  let rec build_from_list entries =
    match entries with
    | [] -> []
    | entry :: rest ->
        match entry.node with
        | DataDescription desc ->
            let current_level = level_to_int desc.level in
            
            (* Find all subordinate entries (higher level numbers) *)
            let rec collect_subordinates level acc = function
              | [] -> (List.rev acc, [])
              | (e :: es) as remaining ->
                  match e.node with
                  | DataDescription d when level_to_int d.level > level ->
                      collect_subordinates level (e :: acc) es
                  | ConditionName _ when current_level < 88 ->
                      (* Level 88 condition names belong to the preceding data item *)
                      collect_subordinates level (e :: acc) es
                  | _ -> (List.rev acc, remaining)
            in
            
            let (subordinates, remaining) = collect_subordinates current_level [] rest in
            
            (* Recursively build subordinate hierarchy *)
            let built_subordinates = build_from_list subordinates in
            
            (* Create updated data description with subordinates *)
            let updated_desc = { desc with subordinates = built_subordinates } in
            let updated_entry = { entry with node = DataDescription updated_desc } in
            
            (* Continue with remaining entries *)
            updated_entry :: build_from_list remaining
            
        | ConditionName _ ->
            (* Condition names are handled as subordinates of their parent *)
            entry :: build_from_list rest
  in
  
  build_from_list entries

(** Process a linkage record to build hierarchy *)
let process_linkage_record (name, loc, entries) =
  let hierarchical_entries = build_hierarchy entries in
  (name, loc, hierarchical_entries)

(** Process all linkage records in a data division *)
let process_data_division data_div =
  { linkage_records = List.map process_linkage_record data_div.linkage_records;
    working_storage = build_hierarchy data_div.working_storage;
    ledger_storage = build_hierarchy data_div.ledger_storage;
    witness_storage = build_hierarchy data_div.witness_storage;
  }
