(** Compact UPLC pretty printer without formatting *)

open Uplc_ast

(** Pretty-print a builtin type *)
let rec pp_builtin_type_compact buf = function
  | TyInteger -> Buffer.add_string buf "integer"
  | TyByteString -> Buffer.add_string buf "bytestring"
  | TyString -> Buffer.add_string buf "string"
  | TyUnit -> Buffer.add_string buf "unit"
  | TyBool -> Buffer.add_string buf "bool"
  | TyList ty ->
      Buffer.add_string buf "(list ";
      pp_builtin_type_compact buf ty;
      Buffer.add_string buf ")"
  | TyPair (ty1, ty2) ->
      Buffer.add_string buf "(pair ";
      pp_builtin_type_compact buf ty1;
      Buffer.add_string buf " ";
      pp_builtin_type_compact buf ty2;
      Buffer.add_string buf ")"
  | TyData -> Buffer.add_string buf "data"

(** Pretty-print data in compact form *)
let rec pp_data_compact buf = function
  | Constr (tag, fields) ->
      Buffer.add_string buf "(constr ";
      Buffer.add_string buf (Z.to_string tag);
      Buffer.add_string buf " [";
      List.iteri (fun i d ->
        if i > 0 then Buffer.add_string buf ", ";
        pp_data_compact buf d
      ) fields;
      Buffer.add_string buf "])"
  | Map pairs ->
      Buffer.add_string buf "(map [";
      List.iteri (fun i (k, v) ->
        if i > 0 then Buffer.add_string buf ", ";
        Buffer.add_string buf "(";
        pp_data_compact buf k;
        Buffer.add_string buf ", ";
        pp_data_compact buf v;
        Buffer.add_string buf ")"
      ) pairs;
      Buffer.add_string buf "])"
  | DataList ds ->
      Buffer.add_string buf "(list [";
      List.iteri (fun i d ->
        if i > 0 then Buffer.add_string buf ", ";
        pp_data_compact buf d
      ) ds;
      Buffer.add_string buf "])"
  | I n ->
      Buffer.add_string buf "(i ";
      Buffer.add_string buf (Z.to_string n);
      Buffer.add_string buf ")"
  | B bytes ->
      Buffer.add_string buf "(b #";
      Buffer.add_string buf (Bytes.to_string bytes |> String.escaped);
      Buffer.add_string buf ")"

(** Pretty-print a constant in compact form *)
let rec pp_constant_compact buf = function
  | Integer n ->
      Buffer.add_string buf "(con integer ";
      Buffer.add_string buf (Z.to_string n);
      Buffer.add_string buf ")"
  | ByteString bytes ->
      Buffer.add_string buf "(con bytestring #";
      Buffer.add_string buf (Bytes.to_string bytes |> String.escaped);
      Buffer.add_string buf ")"
  | String s ->
      Buffer.add_string buf "(con string \"";
      Buffer.add_string buf (String.escaped s);
      Buffer.add_string buf "\")"
  | Unit ->
      Buffer.add_string buf "(con unit ())"
  | Bool b ->
      Buffer.add_string buf "(con bool ";
      Buffer.add_string buf (if b then "True" else "False");
      Buffer.add_string buf ")"
  | Data d ->
      Buffer.add_string buf "(con data ";
      pp_data_compact buf d;
      Buffer.add_string buf ")"
  | List (ty, cs) ->
      Buffer.add_string buf "(con (list ";
      pp_builtin_type_compact buf ty;
      Buffer.add_string buf ") [";
      List.iteri (fun i c ->
        if i > 0 then Buffer.add_string buf ", ";
        pp_constant_compact buf c
      ) cs;
      Buffer.add_string buf "])"
  | Pair (ty1, ty2, c1, c2) ->
      Buffer.add_string buf "(con (pair ";
      pp_builtin_type_compact buf ty1;
      Buffer.add_string buf " ";
      pp_builtin_type_compact buf ty2;
      Buffer.add_string buf ") (";
      pp_constant_compact buf c1;
      Buffer.add_string buf ", ";
      pp_constant_compact buf c2;
      Buffer.add_string buf "))"

(** Pretty-print a term in compact form *)
let rec pp_term_compact buf = function
  | Var (Name (s, _)) ->
      Buffer.add_string buf s
  | Var (DeBruijn i) ->
      Buffer.add_string buf (Printf.sprintf "_%d" i)
  | Lambda (Name (s, _), body) ->
      Buffer.add_string buf "(lam ";
      Buffer.add_string buf s;
      Buffer.add_string buf " ";
      pp_term_compact buf body;
      Buffer.add_string buf ")"
  | Lambda (DeBruijn i, body) ->
      Buffer.add_string buf "(lam ";
      Buffer.add_string buf (Printf.sprintf "_%d" i);
      Buffer.add_string buf " ";
      pp_term_compact buf body;
      Buffer.add_string buf ")"
  | Apply (f, arg) ->
      Buffer.add_string buf "[";
      pp_term_compact buf f;
      Buffer.add_string buf " ";
      pp_term_compact buf arg;
      Buffer.add_string buf "]"
  | Constant c ->
      pp_constant_compact buf c
  | Force t ->
      Buffer.add_string buf "(force ";
      pp_term_compact buf t;
      Buffer.add_string buf ")"
  | Error ->
      Buffer.add_string buf "(error)"
  | Builtin b ->
      Buffer.add_string buf "(builtin ";
      Buffer.add_string buf (Uplc_ast.string_of_builtin b);
      Buffer.add_string buf ")"
  | Delay t ->
      Buffer.add_string buf "(delay ";
      pp_term_compact buf t;
      Buffer.add_string buf ")"

(** Convert program to compact string *)
let string_of_program prog =
  let buf = Buffer.create 1024 in
  let major, minor, patch = prog.version in
  Buffer.add_string buf (Printf.sprintf "(program %d.%d.%d\n" major minor patch);
  pp_term_compact buf prog.term;
  Buffer.add_string buf ")";
  Buffer.contents buf