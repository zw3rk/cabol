(** Simple source map generation for CABOL *)

let generate_simple ~input_file ~output_file =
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
  in
  
  Printf.sprintf {|{
  "version": 1,
  "file": "%s",
  "sourceRoot": "",
  "sources": ["%s"],
  "names": [],
  "mappings": []
}|}
    (json_escape output_file)
    (json_escape input_file)