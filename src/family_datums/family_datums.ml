(* Datum-schema product library — implementation. See family_datums.mli.
   The data types and the mined tables come from Family_datums_data; this
   module adds the loader and the lookup/spelling API and re-exports both
   under the names the .mli seals. *)

include Family_datums_data

(* Minimal ordered string set (keeps the library dependency-free). *)
module StringSet = struct
  include Set.Make (String)
end

let modules () =
  List.sort (fun a b -> compare a.module_name b.module_name) schemas

let load = modules

let census_stats () =
  let lines = List.length census_rows in
  let units, mods =
    List.fold_left
      (fun (us, ms) (_, u, m) ->
        (StringSet.add u us, StringSet.add m ms))
      (StringSet.empty, StringSet.empty) census_rows in
  (lines, StringSet.cardinal units, StringSet.cardinal mods)

let lower = String.lowercase_ascii

(* Both lookups accept either spelling: the corpus uses CamelCase in
   Karda/AdaBasic and snake_case in CardaLog for the same module. *)
let find name =
  let key = lower name in
  List.find_opt
    (fun s -> lower s.module_name = key || lower s.snake_name = key)
    schemas

let find_snake = find

let camel_of_snake s =
  let cap = function
    | "" -> ""
    | x ->
        String.uppercase_ascii (String.sub x 0 1)
        ^ String.sub x 1 (String.length x - 1) in
  String.concat "" (List.map cap (String.split_on_char '_' s))

let snake_of_camel s =
  let buf = Buffer.create (String.length s + 4) in
  String.iter
    (fun c ->
      if c >= 'A' && c <= 'Z' then (
        if Buffer.length buf > 0 then Buffer.add_char buf '_';
        Buffer.add_char buf (Char.lowercase_ascii c))
      else Buffer.add_char buf c)
    s;
  Buffer.contents buf

let normalize name = if String.contains name '_' then camel_of_snake name else name

let primary s = match s.constructors with c :: _ -> Some c | [] -> None

let field_at s ~pos =
  match primary s with
  | None -> None
  | Some c -> List.nth_opt c.cfields pos

let field_named s name =
  let key = lower name in
  match primary s with
  | None -> None
  | Some c -> List.find_opt (fun f -> lower f.fname = key) c.cfields

let rec type_to_string = function
  | T_bool -> "bool"
  | T_int -> "int"
  | T_bytes -> "bytes"
  | T_string -> "string"
  | T_pub_key_hash -> "pub_key_hash"
  | T_script_hash -> "script_hash"
  | T_posix_time -> "posix_time"
  | T_data -> "data"
  | T_value -> "value"
  | T_list t -> "list<" ^ type_to_string t ^ ">"
  | T_map (k, v) -> "map<" ^ type_to_string k ^ "," ^ type_to_string v ^ ">"
  | T_pair (a, b) -> "pair<" ^ type_to_string a ^ "," ^ type_to_string b ^ ">"
  | T_option t -> "option<" ^ type_to_string t ^ ">"
  | T_unrecorded -> "unrecorded"

let pp_type fmt t = Format.pp_print_string fmt (type_to_string t)

let schema_to_string s =
  let buf = Buffer.create 256 in
  Buffer.add_string buf s.module_name;
  (match primary s with
   | None -> Buffer.add_string buf " (shape unrecorded)"
   | Some c ->
       Buffer.add_string buf ".";
       Buffer.add_string buf c.cname;
       Buffer.add_string buf (Printf.sprintf "/%d" (List.length c.cfields)));
  Buffer.add_string buf " [";
  (match primary s with
   | Some c ->
       List.iteri
         (fun i f ->
           if i > 0 then Buffer.add_string buf ", ";
           Buffer.add_string buf f.fname;
           Buffer.add_string buf ":";
           Buffer.add_string buf (type_to_string f.ftype))
         c.cfields
   | None -> ());
  Buffer.add_string buf "] (";
  Buffer.add_string buf s.shape_source;
  Buffer.add_string buf ")";
  Buffer.contents buf

let call_spelling_prefix = "datum-schema-"

let is_call_spelling name =
  let n = String.length name in
  let p = String.length call_spelling_prefix in
  n >= p
  && String.lowercase_ascii (String.sub name 0 p) = call_spelling_prefix

let resolve_call_spelling name =
  if not (is_call_spelling name) then None
  else
    let rest =
      String.sub name (String.length call_spelling_prefix)
        (String.length name - String.length call_spelling_prefix) in
    let canon s = (s, call_spelling_prefix ^ s.snake_name) in
    (* One lookup suffices: find already accepts either spelling,
       case-insensitively (find_snake is the same function). *)
    Option.map canon (find rest)

let call_spelling_of_module s = call_spelling_prefix ^ s.snake_name
