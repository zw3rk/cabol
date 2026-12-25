(* Recursive-descent C parser. It preserves an open syntax tree; type and
   ledger meaning belong to the frontend checker, never source recognizers. *)
open Uplc_c_ast
module L = Uplc_c_lex
module D = Cabol_backend.Diagnostic

exception Parse_error of D.t
type state = {
  tokens : L.token array; mutable pos : int;
  names : (string, unit) Hashtbl.t;
  constants : (string, Z.t) Hashtbl.t;
  mutable pending : declaration list;
  mutable anon : int;
}
type attributes = { purpose : string option; tag : int option }
let no_attrs = { purpose = None; tag = None }
let fail ?(code = "UPLC-E3001") at message =
  raise (Parse_error (D.error ~code ~message ~primary:at ~origin:D.Parser
                  ~language_id:"uplc_c" ()))
let peek s = s.tokens.(min s.pos (Array.length s.tokens-1))
let at s = (peek s).L.at
let take s = let token = peek s in s.pos <- s.pos + 1; token
let is s spelling = match (peek s).L.kind with
  | L.Id x | Symbol x -> x = spelling | _ -> false
let accept s spelling = if is s spelling then (ignore (take s); true) else false
let found_token s = match (peek s).L.kind with
  | L.Id x -> "'" ^ x ^ "'"
  | L.Integer (z, _, _) -> "'" ^ Z.to_string z ^ "'"
  | L.Float _ -> "a floating-point literal"
  | L.Str _ -> "a string literal"
  | L.Symbol x -> "'" ^ x ^ "'"
  | L.Eof -> "end of input"
let expect s spelling =
  if not (accept s spelling) then
    fail (at s) (Printf.sprintf "expected '%s', found %s" spelling (found_token s))
let reserved = ["auto"; "break"; "case"; "char"; "const"; "continue";
  "default"; "do"; "double"; "else"; "enum"; "extern"; "float"; "for";
  "goto"; "if"; "inline"; "int"; "long"; "register"; "restrict"; "return";
  "short"; "signed"; "sizeof"; "static"; "struct"; "switch"; "typedef";
  "union"; "unsigned"; "void"; "volatile"; "while"; "_Alignas";
  "_Alignof"; "_Atomic"; "_Bool"; "_Complex"; "_Generic"; "_Imaginary";
  "_Noreturn"; "_Static_assert"; "_Thread_local"]
let identifier s = match take s with
  | { L.kind = Id name; at } ->
      if List.mem name reserved then fail at ("Reserved C keyword cannot name a declaration: " ^ name);
      name, at
  | token -> fail token.at "Expected identifier"
let mk at node : expr = { node; at }
let statement at stmt : stmt = { stmt; at }
let fresh s prefix = s.anon <- s.anon+1; prefix ^ string_of_int s.anon
let push s decl = s.pending <- s.pending @ [decl]
(* Parameter/field types carry value constness themselves. Local declarations
   retain their separate readonly bit; borrowed pointers already carry the
   pointee qualifier in [Pointer], so their established shape stays intact. *)
let qualified_type readonly typ =
  match typ with
  | Pointer _ -> typ
  | _ when readonly -> Const typ
  | _ -> typ

let rec constant s (e : expr) =
  match e.node with
  | Int n -> n
  | Name name -> (match Hashtbl.find_opt s.constants name with
      | Some n -> n | None -> fail e.at ("Expected integer constant; unknown " ^ name))
  | Unary ("-", a) -> Z.neg (constant s a)
  | Unary ("+", a) -> constant s a
  | Unary ("~", a) -> Z.lognot (constant s a)
  | Binary (op, a, b) ->
      let a = constant s a and b = constant s b in
      (match op with
      | "+" -> Z.add a b | "-" -> Z.sub a b | "*" -> Z.mul a b
      | "/" when not (Z.equal b Z.zero) -> Z.div a b
      | "%" when not (Z.equal b Z.zero) -> Z.rem a b
      | "|" -> Z.logor a b | "&" -> Z.logand a b | "^" -> Z.logxor a b
      | "<<" | ">>" when Z.sign b >= 0 && Z.fits_int b && Z.to_int b <= 65536 ->
          if op = "<<" then Z.shift_left a (Z.to_int b) else Z.shift_right a (Z.to_int b)
      | _ -> fail e.at "Invalid integer constant expression")
  | _ -> fail e.at "Expected integer constant expression"

let builtin_types = ["void"; "bool"; "_Bool"; "int"; "char"; "signed";
  "unsigned"; "short"; "long"; "size_t"; "int8_t"; "int32_t"; "int64_t";
  "uint8_t"; "uint32_t"; "uint64_t"; "plutus_int_t"; "bytes_t";
  "bytes28_t"; "bytes32_t"; "pkh_t"; "policy_id_t"; "tx_id_t";
  "str_t"; "cstr_t"; "data_t"; "float"; "double"; "ScriptContext";
  "TxOut"; "TxInInfo"; "list_t"; "map_t"]

let type_start s = match (peek s).L.kind with
  | Id name -> List.mem name ["const"; "struct"; "union"; "enum"]
               || Hashtbl.mem s.names name
  | _ -> false

let precedence = function
  | "||" -> 1 | "&&" -> 2 | "|" -> 3 | "^" -> 4 | "&" -> 5
  | "==" | "!=" -> 6 | "<" | "<=" | ">" | ">=" -> 7
  | "<<" | ">>" -> 8 | "+" | "-" -> 9 | "*" | "/" | "%" -> 10
  | _ -> 0

let rec expression s min_prec =
  let lhs = unary s in
  let rec tail (lhs : expr) =
    let op = match (peek s).L.kind with Symbol op -> op | _ -> "" in
    let prec = precedence op in
    if prec > 0 && prec >= min_prec then begin
      ignore (take s);
      let rhs = expression s (prec+1) in
      tail (mk lhs.at (Binary (op, lhs, rhs)))
    end else if min_prec <= 1 && accept s "?" then begin
      let yes = expression s 1 in expect s ":";
      let no = expression s 1 in mk lhs.at (Conditional (lhs, yes, no))
    end else lhs
  in tail lhs

and unary s =
  let start = at s in
  match (peek s).L.kind with
  | Symbol ("!" | "~" | "+" | "-" | "&" | "*" as op) ->
      ignore (take s); mk start (Unary (op, unary s))
  | Symbol "(" ->
      let old = s.pos in
      ignore (take s);
      if type_start s then begin
        let typ, _ = typ s in expect s ")";
        if is s "{" then
          let init = primary s in postfix s (mk start (Cast (typ, init)))
        else mk start (Cast (typ, unary s))
      end else begin
        s.pos <- old;
        postfix s (primary s)
      end
  | _ -> postfix s (primary s)

and primary s =
  let token = take s in
  match token.L.kind with
  | Integer (n, _, _) -> mk token.at (Int n)
  | Float f -> mk token.at (FloatLit f)
  | Str text ->
      let buf = Buffer.create (String.length text) in Buffer.add_string buf text;
      let rec strings () = match (peek s).L.kind with
        | Str next -> ignore (take s); Buffer.add_string buf next; strings () | _ -> () in
      strings (); mk token.at (String (Buffer.contents buf))
  | Id "true" -> mk token.at (Bool true)
  | Id "false" -> mk token.at (Bool false)
  | Id name -> mk token.at (Name name)
  | Symbol "(" -> let e = expression s 1 in expect s ")"; e
  | Symbol "{" ->
      let rec fields acc =
        if accept s "}" then List.rev acc
        else
          let field = if accept s "." then
              let name, _ = identifier s in expect s "="; Some name else None in
          let value = expression s 1 in
          let acc = (field, value) :: acc in
          if accept s "," then fields acc else (expect s "}"; List.rev acc)
      in mk token.at (Init (fields []))
  | _ -> fail token.at "Expected C expression"

and postfix s (value : expr) =
  if accept s "." || accept s "->" then begin
    let member, _ = identifier s in postfix s (mk value.at (Member (value, member)))
  end else if accept s "[" then begin
    let index = expression s 1 in expect s "]";
    postfix s (mk value.at (Index (value, index)))
  end else if accept s "(" then begin
    let name = match value.node with Name name -> name
      | _ -> fail value.at "Only named helper and builtin calls are supported" in
    let rec args acc =
      if accept s ")" then List.rev acc
      else let arg = expression s 1 in
        if accept s "," then args (arg::acc)
        else (expect s ")"; List.rev (arg::acc)) in
    postfix s (mk value.at (Call (name, args [])))
  end else value

and attributes s =
  let rec loop (attrs : attributes) =
    if not (accept s "[[") then attrs
    else begin
      expect s "plutus"; expect s "::";
      let name, where = identifier s in expect s "(";
      let attrs = match name with
        | "validator" ->
            let purpose, _ = identifier s in
            if not (List.mem purpose ["spending"; "minting"; "certifying"; "rewarding"; "voting"; "proposing"]) then
              fail where ("Unknown validator purpose: " ^ purpose);
            if attrs.purpose <> None then fail where "Repeated validator attribute";
            { attrs with purpose = Some purpose }
        | "constr" ->
            let value = constant s (expression s 1) in
            if Z.sign value < 0 || not (Z.fits_int value) then fail where "Constructor tag must be a nonnegative machine integer";
            if attrs.tag <> None then fail where "Repeated constructor attribute";
            { attrs with tag = Some (Z.to_int value) }
        | _ -> fail where ("Unknown plutus attribute: " ^ name)
      in expect s ")"; expect s "]]"; loop attrs
    end
  in loop no_attrs

and typ s =
  let is_const = accept s "const" in
  let pre = attributes s in
  let token = take s in
  let base = match token.L.kind with
    | Id ("struct" | "union" as kind) ->
        let attrs = attributes s in
        let tag = match attrs.tag with Some n -> n | None -> Option.value pre.tag ~default:0 in
        let name = match (peek s).L.kind with Id _ -> Some (fst (identifier s)) | _ -> None in
        if accept s "{" then begin
          let fields = fields s [] in
          let result = if kind = "struct" then Record (tag, fields) else Union fields in
          (match name with Some name -> Hashtbl.replace s.names name (); push s (Typedef (name, result, token.at)) | None -> ());
          result
        end else (match name with Some name -> Named name | None -> fail token.at "Expected struct or union name/body")
    | Id "enum" ->
        let name = match (peek s).L.kind with Id _ -> fst (identifier s) | _ -> fresh s "__uplc_enum_" in
        if accept s "{" then begin
          let rec values next acc =
            if accept s "}" then List.rev acc
            else
              let member, where = identifier s in
              let value = if accept s "=" then constant s (expression s 1) else next in
              if Hashtbl.mem s.constants member then fail where ("Repeated enumerator: " ^ member);
              Hashtbl.add s.constants member value;
              if accept s "," then values (Z.succ value) ((member,value)::acc)
              else (expect s "}"; List.rev ((member,value)::acc))
          in
          let members = values Z.zero [] in
          if members = [] then fail token.at "An enum must declare at least one enumerator";
          Hashtbl.replace s.names name (); push s (Enum (name, members, token.at))
        end;
        Named name
    | Id "list_t" -> expect s "("; let elem, _ = typ s in expect s ")"; List elem
    | Id "map_t" -> expect s "("; let key, _ = typ s in expect s ",";
        let value, _ = typ s in expect s ")"; Map (key, value)
    | Id ("unsigned" | "signed" as sign) ->
        let width = if accept s "char" then 8
          else if accept s "long" then (ignore (accept s "long"); ignore (accept s "int"); 64)
          else (ignore (accept s "short"); ignore (accept s "int"); 32) in
        Named ((if sign = "unsigned" then "uint" else "int") ^ string_of_int width ^ "_t")
    | Id "long" -> ignore (accept s "long"); ignore (accept s "int"); Named "int64_t"
    | Id "short" -> ignore (accept s "int"); Named "int32_t"
    | Id name -> Named name
    | _ -> fail token.at "Expected C type"
  in
  let const = accept s "const" || is_const in
  let rec pointer base readonly =
    if accept s "*" then begin
      let next_const = accept s "const" in
      pointer (Pointer (readonly, base)) next_const
    end else base
  in pointer base const, const

and fields s acc =
  if accept s "}" then List.rev acc
  else begin
    let field_type, readonly = typ s in
    let field_type = qualified_type readonly field_type in
    let name, where = identifier s in
    if is s "[" then fail ~code:"UPLC-E3012" (at s) "Stack and inline arrays are unavailable; use list_t(T)";
    if List.mem_assoc name acc then fail where ("Duplicate field: " ^ name);
    expect s ";"; fields s ((name, field_type)::acc)
  end

let terminal (s : stmt) =
  let rec ends s = match s.stmt with
    | Break | Return _ -> true
    | Block statements -> (match List.rev statements with last::_ -> ends last | [] -> false)
    | If (_, yes, Some no) -> ends yes && ends no
    | _ -> false
  in ends s

let rec parse_stmt s =
  let start = at s in
  if accept s "{" then statement start (Block (block s))
  else if accept s ";" then statement start (Block [])
  else if accept s "if" then begin
    expect s "("; let cond = expression s 1 in expect s ")";
    let yes = parse_stmt s in
    let no = if accept s "else" then Some (parse_stmt s) else None in
    statement start (If (cond, yes, no))
  end else if accept s "switch" then begin
    expect s "("; let value = expression s 1 in expect s ")"; expect s "{";
    let rec cases acc =
      if accept s "}" then List.rev acc
      else
        let label = if accept s "case" then Some (expression s 1)
          else if accept s "default" then None else fail (at s) "Expected case/default label" in
        expect s ":";
        let rec body acc =
          if is s "case" || is s "default" || is s "}" then List.rev acc
          else body (parse_stmt s :: acc) in
        let statements = body [] in
        (match List.rev statements with
        | [] -> ()
        | last::_ when terminal last -> ()
        | last::_ -> fail ~code:"UPLC-E3020" last.at "Implicit switch fallthrough is forbidden; end each non-empty case with break or return");
        cases ((label, statements)::acc)
    in statement start (Switch (value, cases []))
  end else if accept s "for" then begin
    expect s "(";
    let init = simple s ";" in
    let cond = expression s 1 in expect s ";";
    let step = simple s ")" in
    let body = parse_stmt s in
    statement start (For (init, cond, step, body))
  end else if is s "while" || is s "do" then
    fail ~code:"UPLC-E3015" start "Unbounded while/do loops are unavailable on-chain; use a bounded for loop"
  else if accept s "break" then (expect s ";"; statement start Break)
  else if accept s "continue" then (expect s ";"; statement start Continue)
  else if accept s "return" then begin
    let value = if accept s ";" then None else
        let value = expression s 1 in expect s ";"; Some value in
    statement start (Return value)
  end else if is s "goto" then fail ~code:"UPLC-E3015" start "goto is unavailable in statically terminating validators"
  else simple s ";"

and block s =
  if accept s "}" then []
  else if (peek s).L.kind = Eof then fail (at s) "Unterminated function/block"
  else let head = parse_stmt s in head :: block s

and simple s delimiter =
  let start = at s in
  if accept s delimiter then statement start (Block [])
  else if type_start s then begin
    let typ, readonly = typ s in
    let name, _ = identifier s in
    if is s "[" then fail ~code:"UPLC-E3012" (at s) "Stack arrays are unavailable; use list_t(T)";
    let value = if accept s "=" then Some (expression s 1) else None in
    expect s delimiter; statement start (Decl (typ, readonly, name, value))
  end else begin
    let prefix = if accept s "++" then Some "+=" else if accept s "--" then Some "-=" else None in
    let lhs = expression s 1 in
    let node = match prefix with
      | Some op -> Assign (lhs, op, mk start (Int Z.one))
      | None ->
          if accept s "++" then Assign (lhs, "+=", mk start (Int Z.one))
          else if accept s "--" then Assign (lhs, "-=", mk start (Int Z.one))
          else match (peek s).L.kind with
            | Symbol ("=" | "+=" | "-=" | "*=" | "/=" | "%=" | "&=" | "|=" | "^=" | "<<=" | ">>=" as op) ->
                ignore (take s); let rhs = expression s 1 in Assign (lhs, op, rhs)
            | _ -> Expr lhs
    in expect s delimiter; statement start node
  end

let parameter_list s =
  if accept s ")" then []
  else if is s "void" && s.pos + 1 < Array.length s.tokens
       && s.tokens.(s.pos+1).L.kind = Symbol ")" then
    (ignore (take s); ignore (take s); [])
  else
    let rec params acc =
      if accept s "..." then (expect s ")"; List.rev (("__uplc_variadic", Named "...") :: acc))
      else begin
      let typ, readonly = typ s in
      let typ = qualified_type readonly typ in
      let name = match (peek s).L.kind with
        | Id _ -> fst (identifier s)
        | _ -> fresh s "__uplc_arg_" in
      if List.mem_assoc name acc then fail (at s) ("Duplicate parameter: " ^ name);
      if is s "[" then fail ~code:"UPLC-E3012" (at s) "Array parameters are unavailable; use const struct views or list_t(T)";
      let acc = (name,typ)::acc in
      if accept s "," then params acc else (expect s ")"; List.rev acc)
      end
    in params []

let declaration s =
  let start = at s in
  let attrs = attributes s in
  let typedef = accept s "typedef" in
  ignore (accept s "static");
  let library = if accept s "extern" then
      match take s with
      | { L.kind = Str name; _ } -> Some name
      | token -> fail token.at "Foreign declarations require extern \"library\""
    else None in
  let raw_type, readonly = typ s in
  let typ = match attrs.tag, raw_type with
    | Some tag, Record (_, fields) ->
        let tagged = Record (tag, fields) in
        (match List.rev s.pending with
        | Typedef (name, old, where) :: rest when old = raw_type ->
            s.pending <- List.rev (Typedef (name, tagged, where) :: rest)
        | _ -> ());
        tagged
    | _ -> raw_type in
  if accept s ";" then begin
    if typedef || attrs.purpose <> None || library <> None then fail start "Expected declaration name";
    []
  end else begin
    let name, name_at = identifier s in
    if is s "[" then fail ~code:"UPLC-E3012" (at s) "Stack/global arrays are unavailable; use list_t(T)";
    if typedef then begin
      expect s ";"; Hashtbl.replace s.names name ();
      let typ = qualified_type readonly typ in
      (* C's tag and typedef namespaces commonly share a spelling:
         typedef struct S {...} S; / typedef enum E {...} E;.
         The AST has one type namespace, so retain the definition once. *)
      if List.exists (function
          | Typedef (defined, _, _) | Enum (defined, _, _) -> defined = name
          | _ -> false) s.pending
         || typ = Named name then []
      else [Typedef (name, typ, start)]
    end else if accept s "(" then begin
      let params = parameter_list s in
      let trailing = attributes s in
      let purpose = match trailing.purpose with Some _ as purpose -> purpose | None -> attrs.purpose in
      let body = if accept s ";" then None else Some (parse_stmt s) in
      (match body with Some { stmt = Block _; _ } | None -> ()
        | Some stmt -> fail stmt.at "Expected function body in braces");
      if library <> None && body <> None then fail start "An extern declaration cannot have a body";
      [Function { name; result = typ; params; body; purpose; library; at = start }]
    end else begin
      if library <> None then fail start "extern library declarations must name a function";
      if not readonly then fail name_at "Global variables must be const";
      expect s "="; let value = expression s 1 in expect s ";";
      (try Hashtbl.replace s.constants name (constant s value) with Parse_error _ -> ());
      [Global (typ, name, value, start)]
    end
  end

let parse ~filename ?include_dirs source =
  match Uplc_c_preprocess.preprocess ~filename ?include_dirs source with
  | Error d -> Error d
  | Ok processed ->
      match L.lex processed.source with
      | Error d -> Error d
      | Ok tokens ->
          let s = { tokens; pos = 0; names = Hashtbl.create 32;
                    constants = Hashtbl.create 32; pending = []; anon = 0 } in
          List.iter (fun name -> Hashtbl.add s.names name ()) builtin_types;
          try
            let rec declarations acc =
              if (peek s).L.kind = Eof then List.rev acc
              else begin
                let ds = declaration s in
                let ds = s.pending @ ds in s.pending <- [];
                declarations (List.rev_append ds acc)
              end
            in
            Ok { target = processed.target; pragmas = processed.pragmas;
                 declarations = declarations [] }
          with Parse_error d -> Error d
