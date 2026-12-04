(** Test-only reader for the textual terms emitted by the enrolled routes.
    Unsupported syntax fails closed. A mandatory printer round trip checks
    that execution uses the exact retained artifact. *)
open Cabol_uplc.Uplc_ast

type sexp = Atom of string | Form of sexp list | App of sexp list

let parse text =
  let pos = ref 0 in
  let bad () = failwith (Printf.sprintf "retained UPLC syntax at byte %d" !pos) in
  let rec space () =
    if !pos < String.length text && List.mem text.[!pos] [' '; '\n'; '\r'; '\t']
    then (incr pos; space ())
  and item () =
    space ();
    if !pos >= String.length text then bad ();
    match text.[!pos] with
    | '(' -> incr pos; Form (items ')')
    | '[' -> incr pos; App (items ']')
    | '"' ->
        let start = !pos in
        incr pos;
        let rec quoted () =
          if !pos >= String.length text then bad ();
          match text.[!pos] with
          | '"' -> incr pos
          | '\\' -> pos := !pos + 2; quoted ()
          | _ -> incr pos; quoted ()
        in
        quoted (); Atom (String.sub text start (!pos - start))
    | ')' | ']' -> bad ()
    | _ ->
        let start = !pos in
        while !pos < String.length text &&
          not (List.mem text.[!pos] [' '; '\n'; '\r'; '\t'; '('; ')'; '['; ']'])
        do incr pos done;
        Atom (String.sub text start (!pos - start))
  and items close =
    space ();
    if !pos >= String.length text then bad ();
    if text.[!pos] = close then (incr pos; [])
    else let head = item () in head :: items close
  in
  let tree = item () in space ();
  if !pos <> String.length text then bad ();
  tree

let builtins = [AddInteger; SubtractInteger; MultiplyInteger; EqualsInteger;
  LessThanInteger; LessThanEqualsInteger; EqualsByteString; LengthOfByteString;
  Sha2_256; IfThenElse; ChooseUnit; Trace; FstPair; SndPair; ChooseList;
  MkCons; HeadList; TailList; NullList; DropList; ChooseData; ConstrData; MapData;
  ListData; IData; BData; UnConstrData; UnMapData; UnListData; UnIData;
  UnBData; EqualsData; MkPairData; MkNilData; MkNilPairData]

let name text =
  match String.rindex_opt text '_' with
  | Some i -> Name (String.sub text 0 i,
      int_of_string (String.sub text (i+1) (String.length text-i-1)))
  | None -> failwith ("retained UPLC name has no unique: " ^ text)

let rec term = function
  | Atom text -> Var (name text)
  | App (fn :: args) -> List.fold_left (fun f a -> Apply (f, term a)) (term fn) args
  | Form [Atom "lam"; Atom n; body] -> Lambda (name n, term body)
  | Form [Atom "delay"; body] -> Delay (term body)
  | Form [Atom "force"; body] -> Force (term body)
  | Form [Atom "error"] -> Error
  | Form [Atom "builtin"; Atom text] ->
      Builtin (List.find (fun b -> string_of_builtin b = text) builtins)
  | Form [Atom "con"; Atom "integer"; Atom n] -> Constant (Integer (Z.of_string n))
  | Form [Atom "con"; Atom "bytestring"; Atom hex] when String.starts_with ~prefix:"#" hex ->
      Constant (ByteString (Family_frozen_data.hex_to_bytes
        (String.sub hex 1 (String.length hex - 1))))
  | Form [Atom "con"; Atom "string"; Atom text] ->
      Constant (String (Scanf.unescaped (String.sub text 1 (String.length text - 2))))
  | Form [Atom "con"; Atom "unit"; Form []] -> Constant Unit
  | Form [Atom "con"; Atom "bool"; Atom "True"] -> Constant (Bool true)
  | Form [Atom "con"; Atom "bool"; Atom "False"] -> Constant (Bool false)
  (* PV11 UPLC 1.1.0: (case scrutinee branch ...) *)
  | Form (Atom "case" :: scrutinee :: branches) ->
      Case (term scrutinee, List.map term branches)
  | _ -> failwith "unsupported retained UPLC term"

let program text =
  match parse text with
  | Form [Atom "program"; Atom version; body] ->
      let version = match String.split_on_char '.' version |> List.map int_of_string with
        | [a;b;c] -> a,b,c | _ -> failwith "retained UPLC version" in
      let program = { version; term = term body } in
      OUnit2.assert_equal ~msg:"retained UPLC reader/printer byte identity" text
        (Cabol_uplc.Uplc_pp.string_of_program_compact program);
      program
  | _ -> failwith "retained UPLC program"
