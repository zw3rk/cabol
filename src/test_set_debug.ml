(* Debug condition name collection *)

open Cabol_common.Ast

let test_file = "/Users/angerman/Projects/zw3rk/cabol/test/set_test.cabol"

let () =
  (* Parse the file *)
  match Cabol_parser.Parse.parse_file test_file with
  | Error err ->
      Printf.printf "Parse error: %s\n" (Cabol_parser.Parse.format_error err)
  | Ok prog ->
      (* Get working storage entries *)
      let ws_entries = prog.data.node.working_storage in
      
      (* Debug print entries *)
      Printf.printf "Working storage entries:\n";
      let rec print_entries indent entries = 
        List.iter (fun entry ->
          match entry.node with
          | DataDescription desc ->
              Printf.printf "%sDataDescription: %s (level %s)\n" indent desc.name
                (match desc.level with
                 | Level01 -> "01" | Level05 -> "05" | Level77 -> "77" | Level88 -> "88" | _ -> "??")
              ;
              (* Print subordinates *)
              if desc.subordinates <> [] then begin
                Printf.printf "%s  Subordinates:\n" indent;
                print_entries (indent ^ "    ") desc.subordinates
              end
          | ConditionName cn ->
              Printf.printf "%sConditionName: %s = %s\n" indent cn.cn_name cn.cn_value
        ) entries
      in
      print_entries "  " ws_entries;
      
      (* Collect condition names using the same logic *)
      let collect_condition_names entries =
        let rec collect current_var acc entries =
          match entries with
          | [] -> acc
          | entry :: rest -> (
              match entry.node with
              | ConditionName { cn_name; cn_value; _ } ->
                  Printf.printf "  Found condition %s for variable '%s'\n" cn_name current_var;
                  let updated_acc =
                    match List.assoc_opt current_var acc with
                    | Some conditions -> 
                        (current_var, (cn_name, cn_value) :: conditions) :: 
                        List.remove_assoc current_var acc
                    | None -> 
                        (current_var, [(cn_name, cn_value)]) :: acc
                  in
                  collect current_var updated_acc rest
              | DataDescription { name; _ } ->
                  Printf.printf "  Switching to variable %s\n" name;
                  (* New variable context *)
                  collect name acc rest)
        in
        collect "" [] entries
      in
      
      Printf.printf "\nCollecting conditions:\n";
      let conditions = collect_condition_names ws_entries in
      
      Printf.printf "\nFinal condition mappings:\n";
      List.iter (fun (var, conds) ->
        Printf.printf "  Variable '%s' has conditions:\n" var;
        List.iter (fun (cn, cv) ->
          Printf.printf "    %s = %s\n" cn cv
        ) conds
      ) conditions