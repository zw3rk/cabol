open Lamada_ast

let hex_of_bytes b =
  let buf = Buffer.create (Bytes.length b * 2) in
  Bytes.iter
    (fun c -> Buffer.add_string buf (Printf.sprintf "%02x" (Char.code c)))
    b;
  Buffer.contents buf

let rec to_string sx =
  match sx.sx_node with
  | SInt n -> Z.to_string n
  | SBytes b -> "0x" ^ hex_of_bytes b
  | SStr s -> "\"" ^ String.escaped s ^ "\""
  | SBool true -> "#t"
  | SBool false -> "#f"
  | SIdent n -> n
  | SDefRef n -> n
  | SList xs -> "(" ^ String.concat " " (List.map to_string xs) ^ ")"

let program_to_string p =
  "(module " ^ p.prog_name
  ^ (match p.prog_decls with [] -> "" | ds -> " " ^ String.concat "\n  " (List.map to_string ds))
  ^ ")\n"
