(** Generate source maps from position mappings *)

open Cabol_common

let json_escape s =
  let buf = Buffer.create (String.length s) in
  String.iter (function
    | '"' -> Buffer.add_string buf "\\\""
    | '\\' -> Buffer.add_string buf "\\\\"
    | '\n' -> Buffer.add_string buf "\\n"
    | '\r' -> Buffer.add_string buf "\\r"
    | '\t' -> Buffer.add_string buf "\\t"
    | c -> Buffer.add_char buf c
  ) s;
  Buffer.contents buf

let generate ~input_file ~output_file ~mappings =
  (* Collect unique names *)
  let names = 
    List.fold_left (fun acc m ->
      match m.Position_tracker.name with
      | Some n when not (List.mem n acc) -> n :: acc
      | _ -> acc
    ) [] mappings |> List.rev
  in
  
  (* Build name index *)
  let name_index = 
    List.mapi (fun i name -> (name, i)) names
  in
  
  (* Generate mapping entries *)
  let mapping_entries = List.map (fun m ->
    let name_part = match m.Position_tracker.name with
      | Some n -> 
          let idx = List.assoc n name_index in
          Printf.sprintf ",\n      \"name\": %d" idx
      | None -> ""
    in
    Printf.sprintf {|    {
      "generated": { "line": %d, "column": %d },
      "source": {
        "file": 0,
        "line": %d, 
        "column": %d
      }%s
    }|}
      m.Position_tracker.generated_pos.Position_tracker.line
      m.Position_tracker.generated_pos.Position_tracker.column
      m.Position_tracker.source_loc.Ast.line_start
      m.Position_tracker.source_loc.Ast.col_start
      name_part
  ) mappings in
  
  Printf.sprintf {|{
  "version": 1,
  "file": "%s",
  "sourceRoot": "",
  "sources": ["%s"],
  "names": [%s],
  "mappings": [
%s
  ]
}|}
    (json_escape output_file)
    (json_escape input_file)
    (String.concat ", " (List.map (fun n -> Printf.sprintf {|"%s"|} (json_escape n)) names))
    (String.concat ",\n" mapping_entries)