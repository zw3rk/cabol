(** Source map generation for CABOL to UPLC compilation *)

type source_loc = {
  file: string;
  start_line: int;
  start_col: int;
  end_line: int;
  end_col: int;
}

type source_info = {
  loc: source_loc;
  original_name: string option;  (* CABOL identifier *)
  context: string option;         (* e.g., "IF statement", "COMPUTE" *)
}

(** A mapping from generated code location to source location *)
type mapping = {
  generated_line: int;
  generated_col: int;
  source: source_info;
}

(** Annotated type that carries source location *)
type 'a with_loc = {
  node: 'a;
  source: source_info option;
}

(** Complete source map data *)
type t = {
  version: int;
  file: string;                   (* Output file name *)
  source_root: string;           (* Source root directory *)
  sources: string list;          (* List of source files *)
  names: string list;            (* List of original names *)
  mappings: mapping list;        (* The actual mappings *)
}

(** Create an empty source map *)
let create ~output_file ~source_files =
  {
    version = 1;
    file = output_file;
    source_root = "";
    sources = source_files;
    names = [];
    mappings = [];
  }

(** Add a name to the names list if not already present *)
let add_name map name =
  if List.mem name map.names then
    map
  else
    { map with names = map.names @ [name] }

(** Add a mapping *)
let add_mapping map ~generated_line ~generated_col ~source_info =
  let map = 
    match source_info.original_name with
    | Some name -> add_name map name
    | None -> map
  in
  let mapping = {
    generated_line;
    generated_col;
    source = source_info;
  } in
  { map with mappings = map.mappings @ [mapping] }

(** Convert source map to JSON *)
let to_json map =
  let open Printf in
  let json_escape s =
    (* Simple JSON string escaping *)
    let escaped = Buffer.create (String.length s) in
    String.iter (function
      | '"' -> Buffer.add_string escaped "\\\""
      | '\\' -> Buffer.add_string escaped "\\\\"
      | '\n' -> Buffer.add_string escaped "\\n"
      | '\r' -> Buffer.add_string escaped "\\r"
      | '\t' -> Buffer.add_string escaped "\\t"
      | c -> Buffer.add_char escaped c
    ) s;
    Buffer.contents escaped
  in
  
  let sources_json = 
    map.sources 
    |> List.map (fun s -> sprintf "\"%s\"" (json_escape s))
    |> String.concat ", "
  in
  
  let names_json =
    map.names
    |> List.map (fun s -> sprintf "\"%s\"" (json_escape s))
    |> String.concat ", "
  in
  
  (* Find source file index *)
  let source_index file =
    let rec find_idx idx = function
      | [] -> 0
      | x :: xs -> if x = file then idx else find_idx (idx + 1) xs
    in
    find_idx 0 map.sources
  in
  
  (* Find name index *)
  let name_index name =
    let rec find_idx idx = function
      | [] -> -1
      | x :: xs -> if x = name then idx else find_idx (idx + 1) xs
    in
    find_idx 0 map.names
  in
  
  let mapping_to_json m =
    let name_part = match m.source.original_name with
      | Some name -> sprintf ",\n      \"name\": %d" (name_index name)
      | None -> ""
    in
    let context_part = match m.source.context with
      | Some ctx -> sprintf ",\n      \"context\": \"%s\"" (json_escape ctx)
      | None -> ""
    in
    sprintf "    {\n      \"generated\": { \"line\": %d, \"column\": %d },\n      \"source\": { \"file\": %d, \"line\": %d, \"column\": %d }%s%s\n    }"
      m.generated_line m.generated_col
      (source_index m.source.loc.file)
      m.source.loc.start_line m.source.loc.start_col
      name_part context_part
  in
  
  let mappings_json =
    map.mappings
    |> List.map mapping_to_json
    |> String.concat ",\n"
  in
  
  sprintf "{\n  \"version\": %d,\n  \"file\": \"%s\",\n  \"sourceRoot\": \"%s\",\n  \"sources\": [%s],\n  \"names\": [%s],\n  \"mappings\": [\n%s\n  ]\n}"
    map.version
    (json_escape map.file)
    (json_escape map.source_root)
    sources_json
    names_json
    mappings_json

(** Write source map to file *)
let write_to_file map filename =
  let oc = open_out filename in
  output_string oc (to_json map);
  output_char oc '\n';
  close_out oc