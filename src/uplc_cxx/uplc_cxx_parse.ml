[@@@warning "-26-27-32-39"]
(* C++17 parser for uplC++: classes/templates/namespaces/functions
   -> Uplc_cxx_ast.program.  Lowering lives in Uplc_cxx_lower. *)
open Uplc_cxx_ast
module L = Uplc_cxx_lex
module D = Cabol_backend.Diagnostic

exception Parse_error of D.t

type state = {
  tokens : L.token array;
  mutable pos : int;
  tu : int;
  filename : string;
  ns_stack : string list ref;
  typedefs : (string, ty) Hashtbl.t;
  aliases : (string, ty) Hashtbl.t;
  class_names : (string, unit) Hashtbl.t;
  enum_names : (string, unit) Hashtbl.t;
  template_names : (string, unit) Hashtbl.t;
  mutable tparam_scopes : string list list;
  using_ns : string list ref;
  using_decls : string list ref;
  mutable anon_ctr : int;
  mutable c_linkage : bool;
  mutable last_params : param list;
  mutable class_is_struct : bool;
  mutable class_is_union : bool;
  mutable pending_vars : (qname * decl) list;
  mutable last_fn_consumed_semi : bool;
  mutable tmpl_arg_depth : int;
  mutable pending_classes : classdef list;
  mutable pending_enums : enumdef list;
  anon_fields : (string, field list) Hashtbl.t; (* synth anon type -> members (for promotion) *)
}

let parse_stmt_fwd : (state -> stmt) ref = ref (fun _ -> failwith "uplcxx internal: statement parser not bound")
let parse_class_body_fwd : (state -> string -> bool -> field list * funcdef list * tdecl list * qname list) ref =
  ref (fun _ _ _ -> failwith "uplcxx internal: class parser not bound")

let fail ?(code = "UPLCXX-E3001") at message =
  raise (Parse_error (D.error ~code ~message ~primary:at ~origin:D.Parser ~language_id:"uplcxx" ()))

let peek s = s.tokens.(min s.pos (Array.length s.tokens - 1))
let peek_at s k = if s.pos + k < Array.length s.tokens then s.tokens.(s.pos + k) else peek s
let at s = (peek s).L.at
let take s = let t = peek s in s.pos <- s.pos + 1; t
let is s spelling =
  match (peek s).L.kind with
  | L.Id x -> x = spelling
  | L.Symbol x ->
      x = spelling
      || (spelling = "]" && x = "]]")
      || (spelling = "[" && x = "[[")
  | _ -> false
let is_id_tok s name = match (peek s).L.kind with L.Id x -> x = name | _ -> false
let accept s spelling =
  if is s spelling then begin
    (* split a combined bracket token: consume one half, keep the rest *)
    (match (peek s).L.kind with
     | L.Symbol "]]" when spelling = "]" ->
         let t = peek s in s.tokens.(s.pos) <- { t with L.kind = L.Symbol "]" }
     | L.Symbol "[[" when spelling = "[" ->
         let t = peek s in s.tokens.(s.pos) <- { t with L.kind = L.Symbol "[" }
     | _ -> ignore (take s));
    true
  end else false
let found_token s = match (peek s).L.kind with
  | L.Id x -> "'" ^ x ^ "'"
  | L.Integer (z, _) -> "'" ^ Z.to_string z ^ "'"
  | L.FloatTok _ -> "a floating-point literal"
  | L.Str _ -> "a string literal"
  | L.CharTok _ -> "a character literal"
  | L.Symbol x -> "'" ^ x ^ "'"
  | L.Eof_tok -> "end of input"
let expect s spelling =
  if not (accept s spelling) then fail (at s) (Printf.sprintf "expected '%s', found %s" spelling (found_token s))
let kind_at s i = if s.pos + i < Array.length s.tokens then s.tokens.(s.pos + i).L.kind else L.Eof_tok

(* Consume a template-closing '>' even when lexed as '>>'/'>>='/'>>>' tail:
   rewrite the current token to its remainder and do not advance fully. *)
let accept_gt s =
  match (peek s).L.kind with
  | L.Symbol ">" -> ignore (take s); true
  | L.Symbol ">>" ->
      let t = peek s in s.tokens.(s.pos) <- { t with L.kind = L.Symbol ">" }; true
  | L.Symbol ">>=" ->
      let t = peek s in s.tokens.(s.pos) <- { t with L.kind = L.Symbol ">=" }; true
  | L.Symbol ">=" -> false
  | _ -> false
let expect_gt s = if not (accept_gt s) then fail (at s) (Printf.sprintf "expected '>', found %s" (found_token s))

let reserved =
  [ "alignas"; "alignof"; "and"; "asm"; "auto"; "bitand"; "bitor"; "bool"; "break";
    "case"; "catch"; "char"; "char8_t"; "char16_t"; "char32_t"; "class"; "compl";
    "concept"; "const"; "consteval"; "constexpr"; "constinit"; "const_cast";
    "continue"; "co_await"; "co_return"; "co_yield"; "decltype"; "default";
    "delete"; "do"; "double"; "dynamic_cast"; "else"; "enum"; "explicit";
    "export"; "extern"; "false"; "float"; "for"; "friend"; "goto"; "if";
    "inline"; "int"; "long"; "mutable"; "namespace"; "new"; "noexcept"; "not";
    "not_eq"; "nullptr"; "operator"; "or"; "or_eq"; "private"; "protected";
    "public"; "register"; "reinterpret_cast"; "requires"; "return"; "short";
    "signed"; "sizeof"; "static"; "static_assert"; "static_cast"; "struct";
    "switch"; "template"; "this"; "thread_local"; "throw"; "true"; "try";
    "typedef"; "typeid"; "typename"; "union"; "unsigned"; "using"; "virtual";
    "void"; "volatile"; "wchar_t"; "while"; "xor"; "xor_eq" ]

let identifier s =
  match take s with
  | { L.kind = L.Id name; at } ->
      if List.mem name reserved then fail at ("Reserved C++ keyword cannot name a declaration: " ^ name);
      (name, at)
  | token -> fail token.at "Expected identifier"

let mk at e = { e; at }
let mkstmt at s = { s; sat = at }

let builtin_types =
  [ ("void", TyVoid); ("bool", TyBool);
    ("char", TyInt (8, true)); ("signed char", TyInt (8, true)); ("unsigned char", TyInt (8, false));
    ("wchar_t", TyInt (32, true));
    ("short", TyInt (16, true)); ("unsigned short", TyInt (16, false));
    ("int", TyInt (32, true)); ("unsigned int", TyInt (32, false)); ("unsigned", TyInt (32, false));
    ("long", TyInt (32, true)); ("unsigned long", TyInt (32, false));
    ("long long", TyInt (64, true)); ("unsigned long long", TyInt (64, false));
    ("float", TyFloat 32); ("double", TyFloat 64);
    ("__builtin_va_list", TyPtr TyVoid);
    (* compiler-provided size types (native mode has no predefined
       macros; clang++ -E defines these in --cpp mode) *)
    ("__SIZE_TYPE__", TyInt (32, false)); ("__PTRDIFF_TYPE__", TyInt (32, true));
    ("int8_t", TyInt (8, true)); ("uint8_t", TyInt (8, false));
    ("int16_t", TyInt (16, true)); ("uint16_t", TyInt (16, false));
    ("int32_t", TyInt (32, true)); ("uint32_t", TyInt (32, false));
    ("int64_t", TyInt (64, true)); ("uint64_t", TyInt (64, false));
    ("intptr_t", TyInt (32, true)); ("uintptr_t", TyInt (32, false));
    ("size_t", TyInt (32, false)); ("ssize_t", TyInt (32, true));
    ("ptrdiff_t", TyInt (32, true));
    ("intmax_t", TyInt (64, true)); ("uintmax_t", TyInt (64, false));
    ("nullptr_t", TyNullptr); ("auto", TyAuto) ]

let qualified_key_of_qname (q : qname) =
  String.concat "::" (List.map fst q)

let ns_prefix s =
  match !(s.ns_stack) with [] -> "" | parts -> String.concat "::" parts ^ "::"

let register_typedef s qname ty =
  let key = qualified_key_of_qname qname in
  (* never record a self-alias (typedef enum E {...} E; / using T = T;):
     the bare tag name already denotes the underlying type *)
  let self_alias =
    match ty with TyNamed [ (n, []) ] -> n = last_segment qname | _ -> false in
  if not self_alias then begin
    Hashtbl.replace s.typedefs key ty;
    Hashtbl.replace s.typedefs (last_segment qname) ty
  end

let lookup_typedef s name =
  let pref = ns_prefix s in
  match Hashtbl.find_opt s.typedefs (pref ^ name) with
  | Some t -> Some t
  | None ->
      (match List.find_map (fun u ->
         Hashtbl.find_opt s.typedefs (u ^ "::" ^ name)) !(s.using_ns) with
       | Some t -> Some t
       | None -> Hashtbl.find_opt s.typedefs name)

let is_tparam s name =
  List.exists (List.mem name) s.tparam_scopes

let is_type_name s name =
  is_tparam s name
  || (match lookup_typedef s name with Some _ -> true | None -> false)
  || Hashtbl.mem s.aliases (ns_prefix s ^ name) || Hashtbl.mem s.aliases name
  || Hashtbl.mem s.class_names (ns_prefix s ^ name) || Hashtbl.mem s.class_names name
  || Hashtbl.mem s.enum_names (ns_prefix s ^ name) || Hashtbl.mem s.enum_names name
  || Hashtbl.mem s.template_names name
  || List.mem_assoc name builtin_types
  || List.mem name [ "std" ]

let type_start_token s =
  match (peek s).L.kind with
  | L.Id name ->
      List.mem name
        [ "const"; "volatile"; "signed"; "unsigned"; "struct"; "union"; "enum";
          "class"; "typename"; "auto"; "void"; "bool"; "char"; "short"; "int";
          "long"; "float"; "double"; "wchar_t"; "constexpr"; "static"; "extern";
          "typedef"; "inline"; "virtual"; "explicit"; "friend"; "mutable";
          "_Bool"; "register"; "thread_local"; "__attribute__"; "alignas" ]
      || is_type_name s name
  | L.Symbol "::" -> true
  | L.Symbol "[[" -> true
  | _ -> false

let skip_balanced s open_sym close_sym =
  (* opening symbol already consumed by the caller *)
  let depth = ref 1 in
  while !depth > 0 do
    let t = take s in
    (match t.L.kind with
     | L.Symbol x when x = open_sym -> incr depth
     | L.Symbol x when x = close_sym -> decr depth
     | L.Eof_tok -> fail t.at "Unterminated bracketed group"
     | _ -> ())
  done

let skip_attributes s =
  let rec loop () =
    if accept s "[[" then begin
      let depth = ref 1 in
      while !depth > 0 do
        let t = take s in
        (match t.L.kind with
         | L.Symbol "[[" -> incr depth
         | L.Symbol "]]" -> decr depth
         | L.Symbol "]" -> if !depth = 1 then decr depth
         | L.Eof_tok -> fail t.at "Unterminated attribute"
         | _ -> ())
      done;
      loop ()
    end else if is_id_tok s "__attribute__" then begin
      ignore (take s);
      if accept s "(" then skip_balanced s "(" ")";
      loop ()
    end else if is_id_tok s "alignas" then begin
      ignore (take s);
      if accept s "(" then skip_balanced s "(" ")";
      loop ()
    end else () in
  loop ()

let rec expression s min_prec_input = parse_assign_expr s min_prec_input
and parse_assign_expr s _min =
  let lhs : expr = parse_conditional s in
  match (peek s).L.kind with
  | L.Symbol ("=" | "+=" | "-=" | "*=" | "/=" | "%=" | "&=" | "|=" | "^=" | "<<=" | ">>=" as op) ->
      ignore (take s);
      let rhs = parse_assign_expr s 0 in
      mk lhs.at (EAssign (op, lhs, rhs))
  | _ -> lhs

and parse_conditional s =
  let lhs : expr = parse_binary s 1 in
  if accept s "?" then begin
    let yes = parse_comma_expr s in
    expect s ":";
    let no = parse_conditional s in
    mk lhs.at (ETernary (lhs, yes, no))
  end else lhs

and precedence = function
  | "||" | "or" -> 1 | "&&" | "and" -> 2 | "|" | "bitor" -> 3
  | "^" | "xor" -> 4 | "&" | "bitand" -> 5
  | "==" | "!=" | "not_eq" -> 6
  | "<=>" -> 7 | "<" | ">" | "<=" | ">=" -> 7
  | "<<" | ">>" -> 8 | "+" | "-" -> 9 | "*" | "/" | "%" -> 10
  | ".*" | "->*" -> 11 | _ -> 0

and parse_binary s min_prec =
  let lhs : expr = parse_unary s in
  let rec tail lhs =
    let op = match (peek s).L.kind with L.Symbol op -> op | L.Id op -> op | _ -> "" in
    let prec = precedence op in
    let stop_gt = s.tmpl_arg_depth > 0 && (op = ">" || op = ">=" || op = ">>") in
    if prec > 0 && prec >= min_prec && not stop_gt then begin
      (* '>>' closing a template in expression position is handled by
         type parsing; here it is always the shift operator. *)
      ignore (take s);
      let op' = match op with "and" -> "&&" | "or" -> "||" | "bitand" -> "&" | "bitor" -> "|" | "xor" -> "^" | "not_eq" -> "!=" | "compl" -> "~" | x -> x in
      let rhs = parse_binary s (prec + 1) in
      tail (mk lhs.at (EBinary (op', lhs, rhs)))
    end else lhs in
  tail lhs

and parse_comma_expr s =
  let first = parse_assign_expr s 0 in
  let rec loop acc =
    if accept s "," then loop (mk acc.at (EComma [acc; parse_assign_expr s 0])) else acc in
  loop first

and parse_unary s =
  let start = at s in
  match (peek s).L.kind with
  | L.Symbol ("++" | "--" as op) ->
      ignore (take s);
      mk start (EIncDec (parse_unary s, (if op = "++" then 1 else -1), false))
  | L.Symbol ("!" | "~" | "+" | "-" | "*" | "&" as op) ->
      ignore (take s); mk start (EUnary (op, parse_unary s))
  | L.Id "not" -> ignore (take s); mk start (EUnary ("!", parse_unary s))
  | L.Id "compl" -> ignore (take s); mk start (EUnary ("~", parse_unary s))
  | L.Id "sizeof" ->
      ignore (take s);
      if accept s "(" then begin
        (* Disambiguate [sizeof(T)] from [sizeof(expr)]: a parenthesised
           operand naming a variable/expression is an expression even
           though a bare unknown identifier also parses as a named type. *)
        let looks_like_type () =
          let tok_at k =
            if s.pos + k < Array.length s.tokens then s.tokens.(s.pos + k).L.kind else L.Eof_tok in
          let type_kw =
            [ "void"; "bool"; "char"; "short"; "int"; "long"; "float"; "double";
              "signed"; "unsigned"; "wchar_t"; "struct"; "union"; "enum"; "class";
              "typename"; "auto"; "const"; "volatile"; "decltype"; "_Bool";
              "char8_t"; "char16_t"; "char32_t" ] in
          let skip_tmpl i =
            let depth = ref 0 and j = ref i in
            let done_ = ref false in
            while not !done_ && !j < Array.length s.tokens do
              (match tok_at (!j - s.pos) with
               | L.Symbol "<" -> incr depth; incr j
               | L.Symbol ">" -> decr depth; incr j; if !depth <= 0 then done_ := true
               | L.Symbol ">>" -> depth := !depth - 2; incr j; if !depth <= 0 then done_ := true
               | L.Eof_tok -> done_ := true
               | _ -> incr j)
            done;
            !j in
          let i0 = ref s.pos in
          (match tok_at 0 with L.Symbol "::" -> incr i0 | _ -> ());
          (match tok_at (!i0 - s.pos) with
           | L.Id kw when List.mem kw type_kw -> true
           | L.Id _ ->
               let segs = ref [] in
               let i = ref !i0 in
               let ok = ref true in
               (while !ok do
                  (match tok_at (!i - s.pos) with
                   | L.Id nm ->
                       segs := nm :: !segs; incr i;
                       if (match tok_at (!i - s.pos) with L.Symbol "<" -> true | _ -> false) then i := skip_tmpl !i;
                       (match tok_at (!i - s.pos) with
                        | L.Symbol "::" ->
                            incr i;
                            (match tok_at (!i - s.pos) with L.Id _ -> () | _ -> ok := false)
                        | _ -> ok := false)
                   | _ -> ok := false)
                done);
               let segs = List.rev !segs in
               let after_ok =
                 match tok_at (!i - s.pos) with
                 | L.Symbol (")" | "*" | "&" | "&&" | "[") -> true
                 | _ -> false in
               after_ok &&
               (match segs with
                | [] -> false
                | [ single ] -> is_type_name s single
                | first :: _ ->
                    let last = List.nth segs (List.length segs - 1) in
                    first = "std" || is_type_name s last || is_tparam s first && is_type_name s last)
           | _ -> false) in
        if looks_like_type () then begin
          let ty = parse_type_full s in
          expect s ")";
          mk start (ESizeofTy ty)
        end else begin
          let e = parse_comma_expr s in
          expect s ")";
          mk start (ESizeof e)
        end
      end else mk start (ESizeof (parse_unary s))
  | L.Id "alignof" ->
      ignore (take s);
      if accept s "(" then begin
        let ty = parse_type_full s in expect s ")";
        mk start (EAlignofTy ty)
      end else mk start (EAlignofTy (TyInt (32, true)))
  | L.Id "offsetof" ->
      ignore (take s);
      expect s "(";
      let ty = parse_type_full s in
      expect s ",";
      let fname, _ = identifier s in
      expect s ")";
      mk start (EOffsetof (ty, fname))
  | L.Id "new" -> ignore (take s); parse_new s start
  | L.Id "delete" ->
      ignore (take s);
      let arr = accept s "[" in
      if arr then expect s "]";
      mk start (EDelete (parse_unary s, arr))
  | L.Id ("static_cast" | "reinterpret_cast" | "const_cast" | "dynamic_cast" as kind) ->
      ignore (take s);
      expect s "<";
      let ty = parse_type_full s in
      expect_gt s;
      expect s "(";
      let e = parse_comma_expr s in
      expect s ")";
      parse_postfix s (mk start (ECppCast (kind, ty, e)))
  | L.Symbol "(" ->
      let saved = s.pos in
      (try
         ignore (take s);
         if not (type_start_token s) then raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"not a cast" ~primary:(at s) ~origin:D.Parser ~language_id:"uplcxx" ()));
         let ty = parse_type_full s in
         expect s ")";
         if is s "{" then mk start (ECast ("c", ty, parse_primary s))
         else mk start (ECast ("c", ty, parse_unary s))
       with Parse_error _ -> s.pos <- saved; parse_postfix s (parse_primary s))
  | _ -> parse_postfix s (parse_primary s)

and parse_postfix s (value : expr) =
  let parse_member_segment () : string * targ list =
    if is s "operator" then begin ignore (take s); (parse_operator_symbol s, []) end
    else if is s "~" then begin ignore (take s); let n, _ = identifier s in ("~" ^ n, []) end
    else begin
      let n, _ = identifier s in
      let a =
        let saved = s.pos in
        if accept s "<" then begin
          (try
             let a2 = parse_template_args_after_lt s in expect_gt s;
             if is s "(" || is s "::" || is s "{" then a2 else (s.pos <- saved; [])
           with Parse_error _ -> s.pos <- saved; [])
        end else [] in
      (n, a)
    end in
  let rec loop (value : expr) =
    if accept s "." then begin
      let first = parse_member_segment () in
      let rec rest acc =
        if accept s "::" then rest (parse_member_segment () :: acc) else List.rev acc in
      let tail = rest [] in
      (match tail with
       | [] when snd first = [] -> loop (mk value.at (EField (value, fst first, false)))
       | _ -> loop (mk value.at (EScopeField (value, first :: tail))))
    end else if accept s "->" then begin
      let first = parse_member_segment () in
      let rec rest acc =
        if accept s "::" then rest (parse_member_segment () :: acc) else List.rev acc in
      let tail = rest [] in
      (match tail with
       | [] when snd first = [] -> loop (mk value.at (EField (value, fst first, true)))
       | _ -> loop (mk value.at (EScopeField (value, first :: tail))))
    end else if accept s "[" then begin
      let idx = parse_assign_expr s 0 in expect s "]";
      loop (mk value.at (EIndex (value, idx)))
    end else if accept s "(" then begin
      let rec args acc =
        if accept s ")" then List.rev acc
        else begin
          let a = parse_assign_expr s 0 in
          if accept s "," then args (a :: acc) else (expect s ")"; List.rev (a :: acc))
        end in
      loop (mk value.at (ECall (value, args [])))
    end else if is s "++" then (ignore (take s); mk value.at (EIncDec (value, 1, true)))
    else if is s "--" then (ignore (take s); mk value.at (EIncDec (value, -1, true)))
    else value in
  loop value

and parse_primary s =
  let token = take s in
  match token.L.kind with
  | L.Integer (n, raw) -> mk token.at (EInt (n, raw))
  | L.FloatTok raw -> mk token.at (EFloat raw)
  | L.CharTok v -> mk token.at (ECharLit v)
  | L.Str text ->
      let buf = Buffer.create (String.length text) in
      Buffer.add_string buf text;
      let rec strs () =
        (match (peek s).L.kind with
         | L.Str next -> ignore (take s); Buffer.add_string buf next; strs ()
         | _ -> ()) in
      strs (); mk token.at (EStr (Buffer.contents buf))
  | L.Id "true" -> mk token.at (EBoolLit true)
  | L.Id "false" -> mk token.at (EBoolLit false)
  | L.Id "nullptr" -> mk token.at (EUnary ("nullptr", mk token.at (EInt (Z.zero, "0"))))
  | L.Id "this" -> mk token.at EThis
  | L.Symbol "::" ->
      let q = parse_qual_path_rest s token.at in
      parse_postfix s (mk token.at (EQual q))
  | L.Id "operator" ->
      (* explicit operator call by name inside the owning class:
         [operator()(args)] / [operator+(x)] denotes the member
         operator of the implicit object *)
      mk token.at (EName (parse_operator_symbol s))
  | L.Id "__builtin_va_arg" when is s "(" ->
      ignore (take s);
      let ap = parse_assign_expr s 0 in
      expect s ",";
      let ty = parse_type_full s in
      expect s ")";
      parse_postfix s (mk token.at (ECall (mk token.at (EName "__builtin_va_arg"),
        [ ap; mk token.at (ECast ("c", ty, mk token.at (EInt (Z.zero, "0")))) ])))
  | L.Id name ->
      (* qualified path? *)
      if is s "::" then begin
        let q = parse_qual_path_from s token.at name in
        parse_postfix s (mk token.at (EQual q))
      end else if is s "<" then begin
        (* Name<args> as expression: could be construct or explicit
           template call / nested name; speculative: parse template args,
           then if '(' -> EQual call, if '{' -> construct, if '::' -> qual path *)
        let saved = s.pos in
        (try
           let args = parse_template_args s in
           if is s "(" then begin
             let q = [ (name, args) ] in parse_postfix s (mk token.at (EQual q))
           end else if is s "{" then begin
             let ty = TyNamed [ (name, args) ] in
             let items = parse_brace_expr_list s in
             parse_postfix s (mk token.at (EConstruct (ty, items)))
           end else if is s "::" then begin
             ignore (take s);
             let rest = parse_qual_path_rest s token.at in
             parse_postfix s (mk token.at (EQual ((name, args) :: rest)))
           end else raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"not template expr" ~primary:token.at ~origin:D.Parser ~language_id:"uplcxx" ()))
         with Parse_error _ -> s.pos <- saved; mk token.at (EName name))
      end else if List.mem name [ "void"; "bool"; "_Bool"; "char"; "short"; "int"; "long";
                                  "float"; "double"; "signed"; "unsigned"; "wchar_t";
                                  "char16_t"; "char32_t"; "char8_t" ]
        && (let rec scan k =
              match kind_at s k with
              | L.Id ("signed" | "unsigned" | "long" | "short" | "char" | "int") -> scan (k + 1)
              | L.Id "double" -> (match kind_at s (k + 1) with L.Symbol ("(" | "{") -> true | _ -> scan (k + 1))
              | L.Symbol ("(" | "{") -> true
              | _ -> false in scan 0) then begin
        (* functional cast / value-initialization to a builtin type:
           T(expr), T(), T{...} for int/long/unsigned long/bool/... *)
        let saved = s.pos - 1 in
        (try
           s.pos <- saved;
           let ty = parse_basetype s in
           ignore (collect_quals s);
           if accept s "(" then begin
             let rec args acc =
               if accept s ")" then List.rev acc
               else begin let a = parse_assign_expr s 0 in if accept s "," then args (a :: acc) else (expect s ")"; List.rev (a :: acc)) end in
             let items = args [] in
             parse_postfix s (mk token.at (EConstruct (ty, items)))
           end else if is s "{" then begin
             let items = parse_brace_expr_list s in
             parse_postfix s (mk token.at (EConstruct (ty, items)))
           end else raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"not builtin functional cast" ~primary:token.at ~origin:D.Parser ~language_id:"uplcxx" ()))
         with Parse_error _ -> s.pos <- saved; mk token.at (EName name))
      end else if is_type_name s name && (is s "(" || is s "{") then begin
        (* function-style construction T(args) / T{args} *)
        let saved = s.pos in
        (try
           let ty = if is_tparam s name then TyTParam name else TyNamed [ (name, []) ] in
           if accept s "(" then begin
             let rec args acc =
               if accept s ")" then List.rev acc
               else begin let a = parse_assign_expr s 0 in if accept s "," then args (a :: acc) else (expect s ")"; List.rev (a :: acc)) end in
             let items = args [] in
             parse_postfix s (mk token.at (EConstruct (ty, items)))
           end else begin
             let items = parse_brace_expr_list s in
             parse_postfix s (mk token.at (EConstruct (ty, items)))
           end
         with Parse_error _ -> s.pos <- saved; mk token.at (EName name))
      end else mk token.at (EName name)
  | L.Symbol "(" ->
      let e = parse_comma_expr s in expect s ")"; e
  | L.Symbol "{" ->
      let items = parse_brace_items s in
      mk token.at (EInitList items)
  | L.Symbol "[" ->
      (* lambda: '[' captured ']' ... *)
      parse_lambda s token.at
  | _ -> fail token.at "Expected C++ expression"

and parse_brace_expr_list s =
  expect s "{";
  let rec items acc =
    if accept s "}" then List.rev acc
    else begin
      let v = parse_assign_expr s 0 in
      let acc = v :: acc in
      if accept s "," then items acc else (expect s "}"; List.rev acc)
    end in
  items []

and parse_brace_items s =
  let rec items acc =
    if accept s "}" then List.rev acc
    else begin
      let v = parse_assign_expr s 0 in
      let acc = v :: acc in
      if accept s "," then items acc else (expect s "}"; List.rev acc)
    end in
  items []

and parse_qual_path_from s _at first =
  let first_args =
    if accept s "<" then let a = parse_template_args_after_lt s in expect_gt s; a else [] in
  let rec cont acc =
    if accept s "::" then begin
      if is s "~" then begin ignore (take s); let n, _ = identifier s in List.rev acc @ [ ("~" ^ n, []) ] end
      else if is s "operator" then begin
        ignore (take s);
        let op = parse_operator_symbol s in
        List.rev acc @ [ (op, []) ]
      end else begin
        let n, _ = identifier s in
        let a = if accept s "<" then let a = parse_template_args_after_lt s in expect_gt s; a else [] in
        cont ((n, a) :: acc)
      end
    end else List.rev acc in
  cont [ (first, first_args) ]

and ty_to_string_for_op = function
  | TyNamed q -> qual_string q
  | TyInt (b, sg) -> Printf.sprintf "int%d%s" b (if sg then "" else "u")
  | TyFloat 32 -> "float32"
  | TyFloat _ -> "float64"
  | TyPtr t -> ty_to_string_for_op t ^ "*"
  | TyRef t -> ty_to_string_for_op t ^ "&"
  | TyBool -> "bool"
  | TyVoid -> "void"
  | TyNullptr -> "nullptr"
  | TyAuto -> "auto"
  | TyConst t -> ty_to_string_for_op t
  | TyTParam n -> n
  | _ -> "conv"

and parse_operator_symbol s =
  (* current token is operator symbol or '[' ']' '(' ')' etc after 'operator' *)
  let t = take s in
  match t.L.kind with
  | L.Symbol "[" -> expect s "]"; "operator[]"
  | L.Symbol "(" -> expect s ")"; "operator()"
  | L.Symbol sym -> "operator" ^ sym
  | L.Id "new" -> if accept s "[" then (expect s "]"; "operator new[]") else "operator new"
  | L.Id "delete" -> if accept s "[" then (expect s "]"; "operator delete[]") else "operator delete"
  | L.Id kw when List.mem kw [ "void"; "bool"; "char"; "short"; "int"; "long"; "float"; "double";
                               "signed"; "unsigned"; "wchar_t"; "struct"; "union"; "enum";
                               "class"; "typename"; "auto"; "const"; "volatile" ] || is_type_name s kw ->
      (* conversion operator: [operator <type-id>] mangled with the same
         type spelling as the in-class declaration *)
      s.pos <- s.pos - 1;
      let base_ty = parse_basetype s in
      let rec wrap t =
        if accept s "*" then begin ignore (collect_quals s); wrap (TyPtr t) end
        else if accept s "&&" then wrap (TyRef t)
        else if accept s "&" then begin ignore (collect_quals s); wrap (TyRef t) end
        else t in
      "operator" ^ ty_to_string_for_op (wrap base_ty)
  | L.Id kw -> "operator" ^ kw
  | _ -> fail t.at "Expected operator symbol"

and parse_qual_path_rest s _at =
  let n, _ = identifier s in
  let first_args =
    if accept s "<" then let a = parse_template_args_after_lt s in expect_gt s; a else [] in
  let rec cont acc =
    if accept s "::" then begin
      if is s "~" then begin ignore (take s); let n, _ = identifier s in List.rev acc @ [ ("~" ^ n, []) ] end
      else if is s "operator" then begin
        ignore (take s);
        let op = parse_operator_symbol s in
        List.rev acc @ [ (op, []) ]
      end else begin let n, _ = identifier s in
        let a = if accept s "<" then let a = parse_template_args_after_lt s in expect_gt s; a else [] in
        cont ((n, a) :: acc) end
    end else List.rev acc in
  cont [ (n, first_args) ]

and parse_template_args s =
  expect s "<";
  let a = parse_template_args_after_lt s in
  expect_gt s;
  a

and parse_template_args_after_lt s =
  if (match (peek s).L.kind with L.Symbol ">" | L.Symbol ">>" -> true | _ -> false) then [] else begin
    let rec args acc =
      let a = parse_template_arg s in
      let acc = a :: acc in
      if accept s "," then args acc else List.rev acc in
    args []
  end

and parse_template_arg s =
  let parse_int_arg () =
    s.tmpl_arg_depth <- s.tmpl_arg_depth + 1;
    let r =
      (try parse_assign_expr s 0
       with Parse_error d -> s.tmpl_arg_depth <- s.tmpl_arg_depth - 1; raise (Parse_error d)) in
    s.tmpl_arg_depth <- s.tmpl_arg_depth - 1;
    AInt r in
  if type_start_token s then begin
    let saved = s.pos in
    (try ATy (parse_type_full s)
     with Parse_error _ -> s.pos <- saved; parse_int_arg ())
  end else parse_int_arg ()

and parse_lambda s at =
  (* '[' already consumed *)
  let def_ref = ref None in
  let captures = ref [] in
  let rec cap_loop () =
    if accept s "]" then ()
    else begin
      if accept s "&" then begin
        if accept s "=" then def_ref := Some true
        else if is s "]" || is s "," then def_ref := Some true
        else begin
          let n, _ = identifier s in
          let init = if accept s "=" then Some (parse_assign_expr s 0) else None in
          captures := (n, true, init) :: !captures
        end
      end else if accept s "=" then def_ref := Some false
      else if accept s "*" then begin
        let n, _ = identifier s in captures := (n, false, None) :: !captures
      end else if is_id_tok s "this" then begin
        ignore (take s);
        captures := ("this", true, None) :: !captures
      end else if is_id_tok s "this" then begin
        ignore (take s);
        captures := ("this", true, None) :: !captures
      end else begin
        let n, _ = identifier s in
        let byref = accept s "&" in
        let init =
          if accept s "=" then Some (parse_assign_expr s 0)
          else if is s "{" then Some (mk at (EInitList (parse_brace_expr_list s)))
          else if accept s "(" then begin
            let e = parse_comma_expr s in expect s ")"; Some e
          end else None in
        captures := (n, byref, init) :: !captures
      end;
      if accept s "," then cap_loop () else expect s "]"
    end in
  cap_loop ();
  let params =
    if accept s "(" then begin
      let ps = parse_params s in expect s ")"; ps
    end else [] in
  let mutable_flag = ref false in
  let ret = ref None in
  let rec trailing () =
    if is_id_tok s "mutable" then begin ignore (take s); mutable_flag := true; trailing () end
    else if is_id_tok s "constexpr" || is_id_tok s "noexcept" || is_id_tok s "consteval" then begin
      ignore (take s);
      if accept s "(" then skip_balanced s "(" ")";
      trailing ()
    end else if accept s "->" then begin ret := Some (parse_type_full s); trailing () end
    else () in
  trailing ();
  let body = !parse_stmt_fwd s in
  let lam = { lam_captures = List.rev !captures; lam_default_ref = !def_ref;
              lam_params = List.map (fun p -> (p.pname, p.pty, p.pdefault)) params;
              lam_ret = !ret; lam_body = body; lam_mutable = !mutable_flag } in
  mk at (ELambda lam)

and parse_new s start =
  let leading = accept s "::" in ignore leading;
  let placement = ref None in
  let arr_count = ref None in
  (* placement form: new (ptr) T(args) -- distinguish from new (T) *)
  if is s "(" then begin
    let saved = s.pos in
    (try
       ignore (take s);
       let e = parse_comma_expr s in
       expect s ")";
       if not (type_start_token s) then raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"not placement new" ~primary:(at s) ~origin:D.Parser ~language_id:"uplcxx" ()));
       placement := Some e
     with Parse_error _ -> s.pos <- saved)
  end;
  (* type-id: base type + abstract declarator *)
  let (ty, count) = parse_new_type s in
  arr_count := count;
  let (args, brace) =
    if accept s "(" then begin
      let rec al acc =
        if accept s ")" then List.rev acc
        else begin let a = parse_assign_expr s 0 in if accept s "," then al (a :: acc) else (expect s ")"; List.rev (a :: acc)) end in
      (Some (al []), false)
    end else if is s "{" then (Some (parse_brace_expr_list s), true)
    else (None, false) in
  mk start (ENew { nw_ty = ty; nw_count = !arr_count; nw_args = args; nw_brace = brace; nw_placement = !placement })

and parse_new_type s =
  let base = parse_basetype s in
  let rec decl_abs base =
    if accept s "*" then begin ignore (collect_quals s); decl_abs (TyPtr base) end
    else if accept s "&" then decl_abs (TyRef base)
    else if accept s "[" then begin
      let cnt = if is s "]" then None else Some (parse_assign_expr s 0) in
      expect s "]";
      let inner = decl_abs base in
      (* array declarator: count belongs to outermost *)
      (match inner with
       | _, Some _ as r -> r
       | _ -> (TyArray (base, cnt), cnt))
    end else (base, None) in
  decl_abs base

and collect_quals s =
  let rec loop () =
    if is_id_tok s "const" || is_id_tok s "volatile" || is_id_tok s "restrict" then begin ignore (take s); loop () end else () in
  loop ()

(* ---------- types & declarators ---------- *)

and parse_basetype s =
  skip_attributes s;
  let is_const = ref false in
  let rec quals () =
    if is_id_tok s "const" then begin ignore (take s); is_const := true; quals () end
    else if is_id_tok s "volatile" || is_id_tok s "restrict" || is_id_tok s "__restrict" || is_id_tok s "__restrict__" || is_id_tok s "__const" || is_id_tok s "__volatile__" then begin ignore (take s); quals () end
    else if is_id_tok s "mutable" || is_id_tok s "thread_local" then begin ignore (take s); quals () end
    else () in
  quals ();
  skip_attributes s;
  let start = at s in
  let sign = ref 0 and n_long = ref 0 and saw_short = ref false and saw_char = ref false and saw_int = ref false in
  let rec words () =
    match (peek s).L.kind with
    | L.Id "signed" -> ignore (take s); sign := 1; words ()
    | L.Id "unsigned" -> ignore (take s); sign := -1; words ()
    | L.Id "long" -> ignore (take s); incr n_long; words ()
    | L.Id "short" -> ignore (take s); saw_short := true; words ()
    | L.Id "char" -> ignore (take s); saw_char := true; words ()
    | L.Id "int" -> ignore (take s); saw_int := true; words ()
    | _ -> () in
  let peek_is_int_word =
    match (peek s).L.kind with L.Id ("signed" | "unsigned" | "long" | "short" | "char" | "int") -> true | _ -> false in
  let base =
    if peek_is_int_word then begin
      words ();
      if !saw_char then TyInt (8, !sign >= 0)
      else if !saw_short then TyInt (16, !sign >= 0)
      else if !n_long >= 2 then TyInt (64, !sign >= 0)
      else TyInt (32, !sign >= 0)
    end else begin
      let t = take s in
      match t.L.kind with
      | L.Id "void" -> TyVoid
      | L.Id "bool" | L.Id "_Bool" -> TyBool
      | L.Id "float" -> TyFloat 32
      | L.Id "double" -> ignore (accept s "long"); TyFloat 64
      | L.Id "wchar_t" -> TyInt (32, true)
      | L.Id "char16_t" -> TyInt (16, false)
      | L.Id "char32_t" -> TyInt (32, false)
      | L.Id "char8_t" -> TyInt (8, false)
      | L.Id "auto" -> TyAuto
      | L.Id "decltype" ->
          ignore (accept s "("); ignore (parse_comma_expr s); ignore (accept s ")");
          TyAuto
      | L.Id ("struct" | "class" | "union" as kw) ->
          let is_union_kw = kw = "union" in
          let parse_inline_body cname cqual =
            let saved_struct = s.class_is_struct and saved_union = s.class_is_union in
            s.class_is_struct <- not is_union_kw; s.class_is_union <- is_union_kw;
            let (flds, mths, nst, frds) = !parse_class_body_fwd s cname (kw <> "class") in
            s.class_is_struct <- saved_struct; s.class_is_union <- saved_union;
            let flds = List.rev flds and mths = List.rev mths and nst = List.rev nst in
            (* anonymous union/struct members take the access of the member
               declaration in the enclosing class, not a private access of
               the synthetic type; the enclosing field governs exposure *)
            let flds =
              if String.starts_with ~prefix:"__anon" cname
              then List.map (fun f -> { f with fld_access = `Public }) flds
              else flds in
            Hashtbl.replace s.anon_fields cname flds;
            Hashtbl.replace s.class_names (String.concat "::" (List.map fst cqual)) ();
            Hashtbl.replace s.class_names cname ();
            let cd = { cname; cqual; cfields = flds; cmethods = mths;
                       cbases = []; cnested = nst; cfriends = frds;
                       c_is_struct = not is_union_kw; c_is_union = is_union_kw;
                       ctu = s.tu; cat = start } in
            s.pending_classes <- cd :: s.pending_classes;
            TyNamed [ (cname, []) ] in
          if is s "{" then begin
            (* anonymous struct/union definition in type position *)
            s.anon_ctr <- s.anon_ctr + 1;
            (* TU-qualified synthetic names: bare __anonN counters
               collide across TUs in the merged registry (ra_gap_29) *)
            let synth = "__anon" ^ string_of_int (s.tu + 1) ^ "_" ^ string_of_int s.anon_ctr in
            let cqual : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (synth, []) ] in
            parse_inline_body synth cqual
          end else begin
            let q = parse_tag_qname s in
            if is s "{" then begin
              if q = [] then begin
                s.anon_ctr <- s.anon_ctr + 1;
                let synth = "__anon" ^ string_of_int (s.tu + 1) ^ "_" ^ string_of_int s.anon_ctr in
                let cqual : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (synth, []) ] in
                parse_inline_body synth cqual
              end else parse_inline_body (last_segment q) q
            end else begin
              (* elaborated specifier for a forward/undeclared tag:
                 register the tag and synthesise an incomplete class
                 so pointer members/parameters resolve cleanly *)
              if q <> [] then begin
                let joined = String.concat "::" (List.map fst q) in
                if not (Hashtbl.mem s.class_names joined) && not (Hashtbl.mem s.class_names (last_segment q)) then begin
                  Hashtbl.replace s.class_names joined ();
                  Hashtbl.replace s.class_names (last_segment q) ();
                  let cd = { cname = last_segment q; cqual = q; cfields = []; cmethods = [];
                             cbases = []; cnested = []; cfriends = []; c_is_struct = not is_union_kw;
                             c_is_union = is_union_kw; ctu = s.tu; cat = start } in
                  s.pending_classes <- cd :: s.pending_classes
                end
              end;
              TyNamed q
            end
          end
      | L.Id "enum" ->
          let escoped = is_id_tok s "class" || is_id_tok s "struct" in
          ignore (accept s "class"); ignore (accept s "struct");
          let q = parse_tag_qname s in
          let ename0 = last_segment q in
          let eunder0 = if accept s ":" then Some (parse_basetype s) else None in
          if is s "{" then begin
            ignore (take s);
            let eitems = ref [] in
            let cur_val = ref None in
            let rec iloop () =
              if accept s "}" then ()
              else begin
                let eat2 = at s in
                let n2, _ = identifier s in
                let v2 =
                  if accept s "=" then begin
                    let e2 = parse_assign_expr s 0 in
                    cur_val := Some e2; Some e2
                  end else begin
                    cur_val := (match !cur_val with None -> None | Some prev -> Some (mk eat2 (EBinary ("+", prev, mk eat2 (EInt (Z.one, "1"))))));
                    !cur_val
                  end in
                eitems := (n2, v2, eat2) :: !eitems;
                if accept s "," then iloop () else (expect s "}")
              end in
            iloop ();
            let ename =
              if ename0 = "" then begin s.anon_ctr <- s.anon_ctr + 1; "__anon" ^ string_of_int (s.tu + 1) ^ "_" ^ string_of_int s.anon_ctr end
              else ename0 in
            let equal : qname =
              if ename0 = "" then (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (ename, []) ] else q in
            Hashtbl.replace s.enum_names (String.concat "::" (List.map fst equal)) ();
            Hashtbl.replace s.enum_names ename ();
            let ed = { ename; equal; escoped; eunder = eunder0;
                       eitems = List.rev !eitems; etu = s.tu; eat = start } in
            s.pending_enums <- ed :: s.pending_enums;
            TyNamed [ (ename, []) ]
          end else begin
            if q <> [] then begin
              let joined = String.concat "::" (List.map fst q) in
              if not (Hashtbl.mem s.enum_names joined) && not (Hashtbl.mem s.enum_names (last_segment q)) then begin
                Hashtbl.replace s.enum_names joined ();
                Hashtbl.replace s.enum_names (last_segment q) ();
                let ed = { ename = last_segment q; equal = q; escoped;
                           eunder = eunder0; eitems = []; etu = s.tu; eat = start } in
                s.pending_enums <- ed :: s.pending_enums
              end
            end;
            TyNamed q
          end
      | L.Id "typename" ->
          (match (peek s).L.kind with
           | L.Id _ ->
               let q = parse_tag_qname s in
               (match q with
                | [ (nm, []) ] when is_tparam s nm -> TyTParam nm
                | _ -> TyNamed q)
           | L.Symbol "::" ->
               let q = parse_qual_path_rest s t.at in TyNamed q
           | _ -> fail t.at "Expected type name after typename")
      | L.Id name ->
          if is_tparam s name && not (is s "<" || is s "::") then TyTParam name
          else if name = "std" && is s "::" then begin
            let q = parse_qual_path_from s t.at name in TyNamed q
          end else if is s "::" then begin
            let q = parse_qual_path_from s t.at name in TyNamed q
          end else if is s "<" then begin
            ignore (take s);
            let args = parse_template_args_after_lt s in
            expect_gt s;
            let q = [ (name, args) ] in
            if is s "::" then begin
              ignore (take s);
              let rest = parse_qual_path_rest s t.at in
              TyNamed (q @ rest)
            end else TyNamed q
          end else if name = "size_t" || name = "ptrdiff_t" then TyInt (32, name = "ptrdiff_t")
          else begin
            (match lookup_typedef s name with
             | Some ty -> ty
             | None ->
                 (match List.assoc_opt name builtin_types with
                  | Some ty -> ty
                  | None -> TyNamed [ (name, []) ]))
          end
      | L.Symbol "::" ->
          let q = parse_qual_path_rest s t.at in TyNamed q
      | _ -> fail t.at "Expected C++ type"
    end in
  (if !is_const then ignore !is_const);
  let rec post () =
    if is_id_tok s "const" then begin ignore (take s); post () end
    else if is_id_tok s "volatile" || is_id_tok s "restrict" then begin ignore (take s); post () end
    else () in
  post ();
  skip_attributes s;
  ignore start;
  base

and parse_tag_qname s =
  skip_attributes s;
  if accept s "::" then parse_qual_path_rest s (at s)
  else if match (peek s).L.kind with L.Id _ -> true | _ -> false then begin
    let n, _ = identifier s in
    let args = if accept s "<" then let a = parse_template_args_after_lt s in expect_gt s; a else [] in
    let rec cont acc =
      if accept s "::" then begin
        let n2, _ = identifier s in
        let a2 = if accept s "<" then let a = parse_template_args_after_lt s in expect_gt s; a else [] in
        cont ((n2, a2) :: acc)
      end else List.rev acc in
    cont [ (n, args) ]
  end else []

and parse_qual_head s atok =
  (* like parse_tag but first segment already consumed as [atok]'s name *)
  ignore atok;
  []

and parse_type_full s =
  let base = parse_basetype s in
  let (_, ty) = parse_declarator s base in
  ty

and parse_declarator s base : (string option * ty) =
  let (name, wrap) = parse_declarator_wrap s in
  (name, wrap base)

and parse_declarator_wrap s : (string option * (ty -> ty)) =
  skip_attributes s;
  if accept s "*" then begin
    collect_quals s;
    let (n, w) = parse_declarator_wrap s in
    (n, fun b -> w (TyPtr b))
  end else if accept s "&" then begin
    collect_quals s;
    let (n, w) = parse_declarator_wrap s in
    (n, fun b -> w (TyRef b))
  end else if accept s "&&" then begin
    let (n, w) = parse_declarator_wrap s in
    (n, fun b -> w (TyRef b))
  end else parse_direct_declarator s

and parse_direct_declarator s =
  let (name, w) =
    if accept s "(" then begin
      let (n, w) = parse_declarator_wrap s in
      expect s ")";
      (n, w)
    end else if is s "operator" then begin
      ignore (take s);
      let op = parse_operator_symbol s in
      (Some op, fun b -> b)
    end else if is s "~" then begin
      ignore (take s);
      let n, _ = identifier s in
      (Some ("~" ^ n), fun b -> b)
    end else if accept s "::" then begin
      let q = parse_qual_path_rest s (at s) in
      (Some (qual_string q), fun b -> b)
    end else if (match (peek s).L.kind with L.Id _ -> true | _ -> false) then begin
      let n, _ = identifier s in
      if is s "::" || is s "<" then begin
        (* qualified declarator name (out-of-line definition); render
           template args on the final segment faithfully so explicit
           specializations keep their argument types *)
        let q = parse_qual_path_from s (at s) n in
        let rec ty_spell = function
          | TyVoid -> "void" | TyBool -> "bool" | TyAuto -> "auto"
          | TyNullptr -> "nullptr"
          | TyInt (b, sg) -> Printf.sprintf "int%d%s" b (if sg then "" else "u")
          | TyFloat 32 -> "float32" | TyFloat _ -> "float64"
          | TyNamed qq -> qual_string qq
          | TyTParam nm -> nm
          | TyPtr t -> ty_spell t ^ "*"
          | TyRef t -> ty_spell t ^ "&"
          | TyConst t -> ty_spell t
          | TyArray (t, _) -> ty_spell t ^ "[]"
          | TyFn _ -> "conv" in
        let targ_str = function
          | ATy t -> ty_spell t
          | AInt e -> "#" ^ (match e.e with EInt (z, _) -> Z.to_string z | _ -> "?")
          | AName nm -> nm in
        let last_str =
          match List.rev q with
          | [] -> ""
          | (ln, la) :: _ ->
              if la = [] then ln
              else ln ^ "<" ^ String.concat "," (List.map targ_str la) ^ ">" in
        let full =
          match List.rev q with
          | [] -> ""
          | _ :: rev_pre ->
              let pre = qual_string (List.rev rev_pre) in
              if pre = "" then last_str else pre ^ "::" ^ last_str in
        (Some full, fun b -> b)
      end else (Some n, fun b -> b)
    end else (None, fun b -> b) in
  let rec suffixes base =
    skip_attributes s;
    if accept s "[" then begin
      let cnt = if is s "]" then None else Some (parse_assign_expr s 0) in
      expect s "]";
      (* array suffixes bind left-to-right: the first suffix is the
         outermost array ([int M[2][3]] = array of 2 arrays of 3) *)
      let rec more acc =
        skip_attributes s;
        if accept s "[" then begin
          let c2 = if is s "]" then None else Some (parse_assign_expr s 0) in
          expect s "]";
          more (c2 :: acc)
        end else acc in
      let rest = more [] in
      List.fold_left (fun t c -> TyArray (t, c)) base (rest @ [ cnt ])
    end else if is s "(" then begin
      (* Function declarator vs direct-initialization: speculatively parse
         a parameter list; on failure this is `name(args)` initialization
         and the '(' is left for the caller's initializer handling. *)
      let saved = s.pos in
      (try
         ignore (take s);
         let params = parse_params s in
         expect s ")";
         (* most-vexing parse guard: a parameter whose base type is a
            single unknown name is a direct-initialization argument
            (e.g. [Probe p3(p2);]), not a declaration *)
         let rec plausible = function
           | TyPtr t | TyRef t | TyConst t -> plausible t
           | TyArray (t, _) -> plausible t
           | TyFn (r, _) -> plausible r
           | TyNamed q ->
               (match q with
                | [] -> true
                | _ ->
                    let n = last_segment q in
                    is_type_name s n || List.mem n [ "size_t"; "ptrdiff_t" ])
           | _ -> true in
         if List.exists (fun p -> p.pname <> Some "..." && not (plausible p.pty)) params
         then raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"direct-initialization" ~primary:(at s) ~origin:D.Parser ~language_id:"uplcxx" ()));
         s.last_params <- params;
         suffixes (TyFn (base, List.map (fun p -> (p.pname, p.pty)) params))
       with Parse_error _ -> s.pos <- saved; base)
    end else base in
  (name, fun b -> w (suffixes b))

and parse_params s =
  if is s ")" then [] else
  if is_id_tok s "void" && (match kind_at s 1 with L.Symbol ")" -> true | _ -> false) then begin
    ignore (take s); []
  end else begin
    let rec loop acc =
      if accept s "..." then begin
        let p = { pname = Some "..."; pty = TyPtr TyVoid; pdefault = None; pat = at s } in
        p :: acc
      end else begin
        let p = parse_param s in
        let acc = p :: acc in
        if accept s "," then loop acc else List.rev acc
      end in
    loop []
  end

and parse_param s =
  let pat = at s in
  skip_attributes s;
  (* storage specifiers in params *)
  let rec storage () =
    if is_id_tok s "register" || is_id_tok s "constexpr" then begin ignore (take s); storage () end else () in
  storage ();
  let base = parse_basetype s in
  let (name, ty) = parse_declarator s base in
  let default =
    if accept s "=" then Some (parse_assign_expr s 0) else None in
  { pname = name; pty = ty; pdefault = default; pat }

(* specifier flags collected before a declaration *)
type spec_flags = {
  sp_static : bool; sp_extern : bool; sp_typedef : bool; sp_constexpr : bool;
  sp_inline : bool; sp_virtual : bool; sp_explicit : bool; sp_friend : bool;
  sp_const : bool; sp_mutable : bool;
}

let rec empty_spec () =
  { sp_static = false; sp_extern = false; sp_typedef = false; sp_constexpr = false;
    sp_inline = false; sp_virtual = false; sp_explicit = false; sp_friend = false;
    sp_const = false; sp_mutable = false }

and parse_declspec s =
  let f = Hashtbl.create 8 in
  let get k = match Hashtbl.find_opt f k with Some v -> v | None -> false in
  let set k v = Hashtbl.replace f k v in
  let rec loop () =
    skip_attributes s;
    match (peek s).L.kind with
    | L.Id ("static" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("extern" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("typedef" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("constexpr" | "consteval" | "constinit" as k) -> ignore (take s); set "constexpr" true; ignore k; loop ()
    | L.Id ("inline" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("virtual" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("explicit" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("friend" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("const" as k) -> ignore (take s); set k true; loop ()
    | L.Id ("mutable" as k) -> ignore (take s); set k true; loop ()
    | L.Id "thread_local" -> ignore (take s); loop ()
    | L.Id "register" -> ignore (take s); loop ()
    | L.Id "volatile" -> ignore (take s); loop ()
    | _ -> () in
  loop ();
  (* 'constexpr' may also follow 'static' etc; loop covers interleavings
     because basetype is parsed after this returns and callers re-loop *)
  { sp_static = get "static"; sp_extern = get "extern"; sp_typedef = get "typedef";
    sp_constexpr = get "constexpr"; sp_inline = get "inline"; sp_virtual = get "virtual";
    sp_explicit = get "explicit"; sp_friend = get "friend"; sp_const = get "const";
    sp_mutable = get "mutable" }

and parse_func_trailing s (flags : func_flags) =
  let rec loop () =
    if is_id_tok s "const" then begin ignore (take s); flags.fl_const_method <- true; loop () end
    else if is_id_tok s "volatile" || is_id_tok s "restrict" then begin ignore (take s); loop () end
    else if is_id_tok s "override" then begin ignore (take s); flags.fl_override <- true; loop () end
    else if is_id_tok s "final" then begin ignore (take s); flags.fl_final <- true; loop () end
    else if is_id_tok s "noexcept" || is_id_tok s "throw" then begin
      ignore (take s);
      if accept s "(" then skip_balanced s "(" ")";
      loop ()
    end else if accept s "&" || accept s "&&" then loop ()
    else () in
  loop ();
  let trailing_ret =
    if accept s "->" then Some (parse_type_full s) else None in
  loop ();
  trailing_ret

and parse_template_params s =
  expect s "<";
  let rec loop acc =
    if accept_gt s then List.rev acc else begin
      let is_type = ref true in
      if is_id_tok s "typename" || is_id_tok s "class" then begin ignore (take s); end
      else if is_id_tok s "template" then begin
        ignore (take s);
        if accept s "<" then begin
          let depth = ref 1 in
          while !depth > 0 do
            let t = take s in
            (match t.L.kind with L.Symbol "<" -> incr depth | L.Symbol ">" -> decr depth | L.Symbol ">>" -> depth := !depth - 2 | L.Eof_tok -> fail t.at "Unterminated template parameter list" | _ -> ())
          done;
        end;
        if is_id_tok s "typename" || is_id_tok s "class" then ignore (take s);
        is_type := true
      end else is_type := false;
      (* default *)
      let save_tparams = s.tparam_scopes in
      let _ = save_tparams in
      if !is_type then begin
        let name = if (match (peek s).L.kind with L.Id _ -> true | _ -> false) && not (is s "=") && not (is s "," ) then fst (identifier s) else "" in
        let default = if accept s "=" then Some (parse_template_arg s) else None in
        let tp = { tpname = name; tpdefault = default; tp_is_type = true } in
        if accept s "," then loop (tp :: acc) else (expect_gt s; List.rev (tp :: acc))
      end else begin
        let ty = parse_basetype s in
        let (n_opt, ty) = parse_declarator s ty in
        let name = Option.value n_opt ~default:"" in
        ignore ty;
        let default = if accept s "=" then Some (parse_template_arg s) else None in
        let tp = { tpname = name; tpdefault = default; tp_is_type = false } in
        if accept s "," then loop (tp :: acc) else (expect_gt s; List.rev (tp :: acc))
      end
    end in
  loop []

and with_tparams : 'a. state -> tparam list -> (unit -> 'a) -> 'a = fun s tparams f ->
  let names = List.map (fun tp -> tp.tpname) tparams |> List.filter ((<>) "") in
  let old = s.tparam_scopes in
  s.tparam_scopes <- names :: old;
  let r = f () in
  s.tparam_scopes <- old;
  r

(* ---------- statements ---------- *)

and is_enum_definition_ahead s =
  (* current token is [enum] and a definition body follows:
     [enum (class|struct)? Tag? (: underlying-type)? {] *)
  let i = ref 1 in
  (match kind_at s !i with L.Id ("class" | "struct") -> incr i | _ -> ());
  (match kind_at s !i with L.Id _ -> incr i | _ -> ());
  (match kind_at s !i with
   | L.Symbol "{" -> true
   | L.Symbol ":" ->
       incr i;
       let rec skip () =
         match kind_at s !i with
         | L.Symbol "{" -> true
         | L.Id _ | L.Symbol "::" | L.Symbol "<" | L.Symbol ">" | L.Symbol "," ->
             incr i; skip ()
         | _ -> false in
       skip ()
   | _ -> false)

and parse_block_stmts s =
  expect s "{";
  (* block-scope typedefs/aliases are scoped to this block: snapshot the
     parser type environment and restore it on block exit *)
  let saved_typedefs = Hashtbl.to_seq s.typedefs |> List.of_seq in
  let saved_aliases = Hashtbl.to_seq s.aliases |> List.of_seq in
  let saved_enums = Hashtbl.to_seq s.enum_names |> List.of_seq in
  let restore tbl saved =
    Hashtbl.clear tbl;
    List.iter (fun (k, v) -> Hashtbl.replace tbl k v) saved in
  let rec loop acc =
    if accept s "}" then List.rev acc else loop (parse_stmt s :: acc) in
  let stmts = loop [] in
  restore s.typedefs saved_typedefs;
  restore s.aliases saved_aliases;
  restore s.enum_names saved_enums;
  stmts

and parse_stmt s =
  let start = at s in
  skip_attributes s;
  match (peek s).L.kind with
  | L.Symbol "{" ->
      let stmts = parse_block_stmts s in mkstmt start (SBlock stmts)
  | L.Symbol ";" -> ignore (take s); mkstmt start SEmpty
  | L.Id "if" ->
      ignore (take s);
      let is_constexpr_if =
        is_id_tok s "constexpr" || is_id_tok s "consteval" in
      if is_constexpr_if then ignore (take s);
      expect s "(";
      let init =
        let saved = s.pos in
        (try
           let ds = parse_decl_stmt_inner s in
           if is s ";" then begin ignore (take s); Some ds end else raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"not init" ~primary:(at s) ~origin:D.Parser ~language_id:"uplcxx" ()))
         with Parse_error _ -> s.pos <- saved; None) in
      let cond = parse_comma_expr s in
      expect s ")";
      let then_s = parse_stmt s in
      let else_s = if accept s "else" then Some (parse_stmt s) else None in
      let if_node =
        if is_constexpr_if then SIfConstexpr (cond, then_s, else_s)
        else SIf (cond, then_s, else_s) in
      let body = match init with
        | None -> if_node
        | Some ds -> SBlock [ mkstmt start (SDecl ds); mkstmt start if_node ] in
      mkstmt start body
  | L.Id "while" ->
      ignore (take s); expect s "(";
      let cond = parse_comma_expr s in expect s ")";
      let body = parse_stmt s in mkstmt start (SWhile (cond, body))
  | L.Id "do" ->
      ignore (take s);
      let body = parse_stmt s in
      expect s "while"; expect s "(";
      let cond = parse_comma_expr s in expect s ")"; expect s ";";
      mkstmt start (SDoWhile (body, cond))
  | L.Id "for" ->
      ignore (take s); expect s "(";
      parse_for_rest s start
  | L.Id "switch" ->
      ignore (take s); expect s "(";
      let v = parse_comma_expr s in expect s ")";
      expect s "{";
      let cases = ref [] in
      let rec loop cur_label cur_stmts =
        if accept s "}" then begin
          cases := (!cur_label, List.rev !cur_stmts) :: !cases;
        end else if accept s "case" then begin
          cases := (!cur_label, List.rev !cur_stmts) :: !cases;
          let e = parse_assign_expr s 0 in
          expect s ":";
          cur_label := Some e; cur_stmts := [];
          loop cur_label cur_stmts
        end else if accept s "default" then begin
          cases := (!cur_label, List.rev !cur_stmts) :: !cases;
          expect s ":";
          cur_label := Some (mk (at s) (EUnary ("__default__", mk (at s) (EInt (Z.zero, "0")))));
          cur_stmts := [];
          loop cur_label cur_stmts
        end else begin
          let st = parse_stmt s in
          cur_stmts := st :: !cur_stmts;
          loop cur_label cur_stmts
        end in
      loop (ref None) (ref []);
      let arms = List.rev !cases in
      (* Drop empty leading prologue arm if present *)
      let arms = match arms with
        | (_, []) :: rest when List.length arms > 1 -> rest
        | _ -> arms in
      mkstmt start (SSwitch (v, arms))
  | L.Id "break" -> ignore (take s); expect s ";"; mkstmt start SBreak
  | L.Id "continue" -> ignore (take s); expect s ";"; mkstmt start SContinue
  | L.Id "return" ->
      ignore (take s);
      if accept s ";" then mkstmt start (SReturn None)
      else if is s "{" then begin
        let items = parse_brace_expr_list s in
        expect s ";";
        mkstmt start (SReturn (Some (mk start (EInitList items))))
      end else begin
        let e = parse_comma_expr s in expect s ";";
        mkstmt start (SReturn (Some e))
      end
  | L.Id "enum" when is_enum_definition_ahead s ->
      (* block-scope enum definition: scoped to the enclosing block by
         the lowerer (snapshot/restore in SBlock) and by the parser
         enum-name snapshot in [parse_block_stmts] *)
      let before_pending = List.length s.pending_enums in
      let ed0 = parse_enum_decl s in
      (if List.length s.pending_enums > before_pending then
         s.pending_enums <- List.tl s.pending_enums);
      let ed =
        if ed0.ename = "" then begin
          s.anon_ctr <- s.anon_ctr + 1;
          let synth = "__anon" ^ string_of_int (s.tu + 1) ^ "_" ^ string_of_int s.anon_ctr in
          Hashtbl.replace s.enum_names synth ();
          { ed0 with ename = synth;
                     equal = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (synth, []) ] }
        end else ed0 in
      let ds = List.map snd (parse_post_enum_declarators s ed.equal) in
      mkstmt start (SEnumDecl (ed, ds))
  | L.Id "typedef" ->
      mkstmt start (STypedef (parse_typedef_stmt s))
  | L.Id "using" ->
      (match parse_using_decl s with
       | TUsingAlias (q, ty) -> mkstmt start (STypedef [ (qual_string q, ty) ])
       | _ -> mkstmt start SEmpty)
  | L.Id "goto" ->
      ignore (take s);
      let n, _ = identifier s in
      expect s ";";
      mkstmt start (SGoto n)
  | L.Id "static_assert" ->
      ignore (take s); expect s "(";
      let e = parse_assign_expr s 0 in
      let msg = if accept s "," then (match (take s).L.kind with L.Str m -> Some m | _ -> None) else None in
      expect s ")"; expect s ";";
      mkstmt start (SStaticAssert (e, msg))
  | L.Id "try" ->
      ignore (take s);
      let body = parse_stmt s in
      while accept s "catch" do
        if accept s "(" then skip_balanced s "(" ")";
        ignore (parse_stmt s)
      done;
      body
  | L.Id name when (match kind_at s 1 with L.Symbol ":" -> true | _ -> false) && not (List.mem name reserved) ->
      ignore (take s); expect s ":";
      let inner = parse_stmt s in
      mkstmt start (SLabel (name, inner))
  | _ ->
      (* declaration or expression statement *)
      let saved = s.pos in
      (try
         let ds = parse_decl_stmt_inner s in
         expect s ";";
         mkstmt start (SDecl ds)
       with Parse_error _ ->
         s.pos <- saved;
         if accept s ";" then mkstmt start SEmpty
         else begin
           let e = parse_comma_expr s in
           expect s ";";
           mkstmt start (SExpr (Some e))
         end)

and parse_for_rest s start =
  (* '(' consumed *)
  if accept s ";" then begin
    let cond = if is s ";" then None else Some (parse_comma_expr s) in
    expect s ";";
    let step = if is s ")" then None else Some (parse_comma_expr s) in
    expect s ")";
    let body = parse_stmt s in
    mkstmt start (SFor (None, cond, step, body))
  end else begin
    let saved = s.pos in
    (try
       let ds = parse_decl_stmt_inner s in
       if accept s ":" then begin
         let rng = parse_assign_expr s 0 in
         expect s ")";
         let body = parse_stmt s in
         (match ds with
          | [ d ] -> mkstmt start (SForRange (d, rng, body))
          | _ -> fail (at s) "Range-for requires a single declaration")
       end else if accept s ";" then begin
         let cond = if is s ";" then None else Some (parse_comma_expr s) in
         expect s ";";
         let step = if is s ")" then None else Some (parse_comma_expr s) in
         expect s ")";
         let body = parse_stmt s in
         mkstmt start (SFor (Some (mkstmt (at s) (SDecl ds)), cond, step, body))
       end else raise (Parse_error (D.error ~code:"UPLCXX-E3001" ~message:"not a for-init" ~primary:(at s) ~origin:D.Parser ~language_id:"uplcxx" ()))
     with Parse_error _ ->
       s.pos <- saved;
       let e = parse_comma_expr s in
       expect s ";";
       (try
          if accept s ":" then begin
            fail (at s) "Range-for over a non-declaration is unsupported"
          end else ()
        with Parse_error _ -> ());
       let cond = if is s ";" then None else Some (parse_comma_expr s) in
       expect s ";";
       let step = if is s ")" then None else Some (parse_comma_expr s) in
       expect s ")";
       let body = parse_stmt s in
       mkstmt start (SFor (Some (mkstmt (at s) (SExpr (Some e))), cond, step, body)))
  end

and parse_decl_stmt_inner s =
  (* Parses one or more declarators after a base type; does not consume ';' *)
  skip_attributes s;
  let spec = parse_declspec s in
  if spec.sp_typedef then fail (at s) "typedef inside a block is unsupported here";
  let typeish =
    match (peek s).L.kind with
    | L.Id n -> List.mem n [ "void"; "bool"; "char"; "short"; "int"; "long"; "float"; "double";
        "signed"; "unsigned"; "struct"; "union"; "enum"; "class"; "typename"; "auto";
        "wchar_t"; "decltype" ] || is_type_name s n
        || (not (List.mem n reserved)
            && (match kind_at s 1 with
                | L.Id _ | L.Symbol ("*" | "&" | "::" | "<" | "&&") -> true
                | _ -> false))
    | L.Symbol "::" -> true
    | _ -> false in
  if not typeish then fail (at s) "Not a declaration";
  let base = parse_basetype s in
  (* a lone type with no declarator (e.g. elaborated decl) is an error here *)
  let rec decls acc =
    let dat = at s in
    let (name_opt, ty) = parse_declarator s base in
    (match name_opt with
     | None -> fail dat "Expected declarator name in declaration"
     | Some _ -> ());
    let name = Option.get name_opt in
    (* structured binding 'auto [a, b]' unsupported -> error *)
    let init =
      if accept s "=" then begin
        if is s "{" then InitListE (parse_brace_expr_list s)
        else InitExpr (parse_assign_expr s 0)
      end else if is s "{" then InitListE (parse_brace_expr_list s)
      else if accept s "(" then begin
        let rec al a2 =
          if accept s ")" then List.rev a2
          else begin let a = parse_assign_expr s 0 in if accept s "," then al (a :: a2) else (expect s ")"; List.rev (a :: a2)) end in
        InitCtor (al [])
      end else NoInit in
    let d = { dname = name; dty = ty; dinit = init; dstatic = spec.sp_static;
              dconst = spec.sp_const; dconstexpr = spec.sp_constexpr; dat } in
    if accept s "," then decls (d :: acc) else List.rev (d :: acc) in
  decls []

(* ---------- classes & members ---------- *)

and class_decl_ahead s =
  (* At a [class|struct|union] keyword inside a class body: true when this
     is a nested class declaration/definition ([struct N {..};],
     [struct N;], [struct N : B {..}], anonymous [struct {..} ..]),
     false for an elaborated member type ([struct N* p;],
     [struct N m;]) which must go through member parsing. *)
  let tok k = if s.pos + k < Array.length s.tokens then s.tokens.(s.pos + k).L.kind else L.Eof_tok in
  let skip_tmpl i =
    let depth = ref 0 and j = ref i and done_ = ref false in
    while not !done_ && !j < Array.length s.tokens do
      (match tok (!j - s.pos) with
       | L.Symbol "<" -> incr depth; incr j
       | L.Symbol ">" -> decr depth; incr j; if !depth <= 0 then done_ := true
       | L.Symbol ">>" -> depth := !depth - 2; incr j; if !depth <= 0 then done_ := true
       | L.Eof_tok -> done_ := true
       | _ -> incr j)
    done;
    !j in
  let i = ref 1 in
  (match tok !i with L.Symbol "::" -> incr i | _ -> ());
  (match tok !i with
   | L.Symbol "{" -> true
   | L.Id _ ->
       incr i;
       let cont = ref true in
       (while !cont do
          (match tok !i with
           | L.Symbol "<" -> i := skip_tmpl !i
           | L.Symbol "::" ->
               incr i;
               (match tok !i with L.Id _ -> incr i | _ -> cont := false)
           | _ -> cont := false)
        done);
       (match tok !i with L.Symbol ("{" | ";" | ":") -> true | _ -> false)
   | _ -> false)

and parse_class_body s classname is_struct =
  (* current token is '{' *)
  expect s "{";
  let fields = ref [] in
  let methods = ref [] in
  let nested = ref [] in
  let friends = ref ([] : qname list) in
  let access = ref (if is_struct then `Public else `Private) in
  let class_qual : qname = (match !(s.ns_stack) with [] -> [ (classname, []) ] | ns -> List.map (fun n -> (n, [])) ns @ [ (classname, []) ]) in
  let class_tparams = s.tparam_scopes in
  ignore class_tparams;
  let rec loop () =
    if accept s "}" then ()
    else if accept s ";" then loop ()
    else if is_id_tok s "public" && (match kind_at s 1 with L.Symbol ":" -> true | _ -> false) then begin
      ignore (take s); expect s ":"; access := `Public; loop ()
    end else if is_id_tok s "private" && (match kind_at s 1 with L.Symbol ":" -> true | _ -> false) then begin
      ignore (take s); expect s ":"; access := `Private; loop ()
    end else if is_id_tok s "protected" && (match kind_at s 1 with L.Symbol ":" -> true | _ -> false) then begin
      ignore (take s); expect s ":"; access := `Protected; loop ()
    end else if accept s "friend" then begin
      (* friend class X; is inert; friend functions (incl. operators with
         bodies) are parsed as free functions granting access *)
      let _friend_at = at s in
      if is_id_tok s "class" || is_id_tok s "struct" || is_id_tok s "union" then begin
        ignore (take s);
        let fq = parse_tag_qname s in
        if fq <> [] then friends := fq :: !friends;
        expect s ";"
      end else if is s "{" then begin
        ignore (take s); skip_balanced s "{" "}"
      end else begin
        let saved_pos = s.pos in
        (try
           let ftps =
             if accept s "template" then parse_template_params s else [] in
           let flags = default_flags () in
           let spec2 = parse_declspec s in
           flags.fl_static <- spec2.sp_static;
           flags.fl_constexpr <- spec2.sp_constexpr;
           flags.fl_inline <- spec2.sp_inline;
           flags.fl_virtual <- spec2.sp_virtual;
           flags.fl_explicit <- spec2.sp_explicit;
           let fstart = at s in
           let base = parse_basetype s in
           let (name_opt, ty) = parse_declarator s base in
           (match ty, name_opt with
            | TyFn (ret, _), Some fname_full ->
                let params = s.last_params in
                s.last_params <- [];
                let (fname, fqual, fclass) = split_qualified_name fname_full in
                ignore (fname, fqual, fclass);
                let fd = finish_free_function s ~start:fstart ~flags ~fname ~fqual ~fclass ~ret:(Some ret) ~params ~tp:ftps in
                s.last_fn_consumed_semi <- true;
                (* friend functions are free functions (no this), even
                   when defined inside a class body *)
                fd.fflags.fl_friend_of <- Some (qual_string class_qual);
                let fd = { fd with fclass = None } in
                (if ftps = [] then nested := TFunc fd :: !nested
                 else nested := TTemplateFunc (ftps, fd) :: !nested)
            | _ -> fail fstart "friend declaration is not a function")
         with Parse_error _ ->
           s.pos <- saved_pos;
           skip_to_semi_or_body s);
        s.last_fn_consumed_semi <- false
      end;
      loop ()
    end else if accept s "template" then begin
      let tps = parse_template_params s in
      with_tparams s tps (fun () ->
        match (peek s).L.kind with
        | L.Id ("class" | "struct") ->
            s.class_is_struct <- is_id_tok s "struct"; s.class_is_union <- is_id_tok s "union" || (match (peek s).L.kind with L.Id "union" -> true | _ -> false);
            ignore (take s);
            nested := parse_class_decl_rest s ~template_params:tps :: !nested
        | _ ->
            let fd = parse_member_function s ~classname ~class_qual ~tp:tps ~faccess:!access in
            (match fd with Some f -> methods := f :: !methods | None -> ()));
      loop ()
    end else if is_id_tok s "typedef" then begin
      let td = parse_typedef_decl s in
      nested := td :: !nested; loop ()
    end else if is_id_tok s "using" then begin
      let td = parse_using_decl s in
      nested := td :: !nested; loop ()
    end else if is_id_tok s "enum" then begin
      let ed = parse_enum_decl s in
      nested := TEnum ed :: !nested;
      (* declarators after the enum are members of the enclosing class *)
      let vars = parse_post_enum_declarators s ed.equal in
      List.iter (fun (_q, d) ->
        let finit =
          match d.dinit with
          | InitExpr e -> Some e
          | InitCtor xs -> Some (mk d.dat (EConstruct (d.dty, xs)))
          | InitListE xs -> Some (mk d.dat (EInitList xs))
          | _ -> None in
        fields := { fld_name = d.dname; fld_ty = d.dty; fld_init = finit;
                    fld_static = d.dstatic; fld_access = !access;
                    fld_at = d.dat; fld_const = d.dconst; fld_bw = None } :: !fields) vars;
      loop ()
    end else if is_id_tok s "static_assert" then begin
      ignore (take s); expect s "(";
      let e = parse_assign_expr s 0 in
      let msg = if accept s "," then (match (take s).L.kind with L.Str m -> Some m | _ -> None) else None in
      expect s ")"; expect s ";";
      nested := TStaticAssert (e, msg, at s) :: !nested; loop ()
    end else if (is_id_tok s "class" || is_id_tok s "struct" || is_id_tok s "union") && class_decl_ahead s then begin
      let td = parse_class_decl_top s in
      nested := td :: !nested;
      (* declarators after a nested type definition are members of the
         enclosing class; an unnamed anonymous struct/union member
         promotes its members with the enclosing access *)
      let vars = s.pending_vars in
      s.pending_vars <- [];
      (match td with
       | TClass cd when vars = [] && String.starts_with ~prefix:"__anon" cd.cname ->
           List.iter (fun f -> fields := { f with fld_access = !access } :: !fields) cd.cfields
       | _ -> ());
      List.iter (fun (_q, d) ->
        let finit =
          match d.dinit with
          | InitExpr e -> Some e
          | InitCtor xs -> Some (mk d.dat (EConstruct (d.dty, xs)))
          | InitListE xs -> Some (mk d.dat (EInitList xs))
          | _ -> None in
        fields := { fld_name = d.dname; fld_ty = d.dty; fld_init = finit;
                    fld_static = d.dstatic; fld_access = !access;
                    fld_at = d.dat; fld_const = d.dconst; fld_bw = None } :: !fields) vars;
      loop ()
    end else begin
      parse_member s ~classname ~class_qual ~access:!access ~fields ~methods;
      loop ()
    end in
  loop ();
  (!fields, !methods, !nested, !friends)

and parse_member s ~classname ~class_qual ~access ~fields ~methods =
  let start = at s in
  skip_attributes s;
  (* constructor / destructor by name *)
  let is_ctor_name =
    (match (peek s).L.kind with
     | L.Id n -> n = classname && (match kind_at s 1 with L.Symbol "(" -> true | _ -> false)
     | _ -> false) in
  let is_dtor =
    is s "~" && (match kind_at s 1 with L.Id n -> n = classname | _ -> false) in
  if is_ctor_name then begin
    ignore (take s); expect s "(";
    let params = parse_params s in expect s ")";
    let flags = default_flags () in
    let fd = finish_ctor_or_dtor s ~start ~classname ~class_qual ~flags ~params ~is_ctor:true ~tp:[] ~faccess:access in
    methods := fd :: !methods
  end else if is_dtor then begin
    ignore (take s);
    ignore (take s);
    expect s "(";
    let params = parse_params s in expect s ")";
    let flags = default_flags () in
    flags.fl_virtual <- false;
    let fd = finish_ctor_or_dtor s ~start ~classname ~class_qual ~flags ~params ~is_ctor:false ~tp:[] ~faccess:access in
    methods := fd :: !methods
  end else begin
    let spec = parse_declspec s in
    let flags = default_flags () in
    flags.fl_static <- spec.sp_static;
    flags.fl_constexpr <- spec.sp_constexpr;
    flags.fl_inline <- spec.sp_inline;
    flags.fl_virtual <- spec.sp_virtual;
    flags.fl_explicit <- spec.sp_explicit;
    (* ctor with leading specifiers: explicit/virtual ClassName(...) *)
    let ctor_ahead =
      (match (peek s).L.kind with L.Id n -> n = classname && (match kind_at s 1 with L.Symbol "(" -> true | _ -> false) | _ -> false) in
    let dtor_ahead =
      is s "~" && (match kind_at s 1 with L.Id n -> n = classname | _ -> false) in
    if ctor_ahead || dtor_ahead then begin
      if dtor_ahead then begin ignore (take s); ignore (take s) end else ignore (take s);
      expect s "(";
      let params = parse_params s in expect s ")";
      let fd = finish_ctor_or_dtor s ~start ~classname ~class_qual ~flags ~params ~is_ctor:(not dtor_ahead) ~tp:[] ~faccess:access in
      methods := fd :: !methods
    end else begin
      (* operator conversion / member function / field *)
      if is s "operator" then begin
        (* conversion operator: operator <type-id>(...) [const] *)
        ignore (take s);
        let saved = s.pos in
        (try
           let base_ty = parse_basetype s in
           (* abstract declarator of the type-id: pointers/references/quals *)
           let rec wrap t =
             if accept s "*" then begin ignore (collect_quals s); wrap (TyPtr t) end
             else if accept s "&&" then wrap (TyRef t)
             else if accept s "&" then begin ignore (collect_quals s); wrap (TyRef t) end
             else t in
           let ty = wrap base_ty in
           expect s "(";
           let params = parse_params s in expect s ")";
           let fd = finish_method_after_sig s ~start ~classname ~class_qual ~flags ~fname:("operator" ^ ty_to_string_for_op ty) ~ret:(Some ty) ~params ~tp:[] ~faccess:access in
           methods := fd :: !methods
         with Parse_error _ -> s.pos <- saved; fail start "Unsupported operator declaration")
      end else begin
        let base = parse_basetype s in
        parse_member_after_type s ~start ~classname ~class_qual ~access ~fields ~methods ~spec ~flags ~base
      end
    end
  end

and finish_ctor_or_dtor s ~start ~classname ~class_qual ~flags ~params ~is_ctor ~tp ~faccess =
  let _tr = parse_func_trailing s flags in
  let (finit, body, special) = parse_ctor_body_or_semi s ~is_ctor in
  let fname = if is_ctor then classname else "~" ^ classname in
  { fname; fclass = Some (qual_string class_qual); fqual = None;
    fret = None; fparams = params; fbody = body; finit; fflags = flags;
    fat = start; ftu = s.tu; ftparams = tp; faccess }
  |> (fun fd ->
       (match special with
        | Some `Default -> fd.fflags.fl_defaulted <- true
        | Some `Deleted -> fd.fflags.fl_deleted <- true
        | Some `Pure -> fd.fflags.fl_pure <- true
        | None -> ());
       fd)

and parse_ctor_body_or_semi s ~is_ctor =
  if accept s "=" then begin
    if accept s "default" then begin expect s ";"; ([], None, Some `Default) end
    else if accept s "delete" then begin expect s ";"; ([], None, Some `Deleted) end
    else if accept s "0" then begin expect s ";"; ([], None, Some `Pure) end
    else begin skip_to_semi s; ([], None, None) end
  end else if accept s ":" then begin
    let items = parse_init_list_items s in
    let body =
      if is_id_tok s "try" then begin ignore (take s); parse_stmt s end
      else parse_stmt s in
    (items, Some body, None)
  end else if is s "{" then begin
    let body = parse_stmt s in (ignore is_ctor; ([], Some body, None))
  end else if accept s ";" then ([], None, None)
  else if is_id_tok s "try" then begin
    ignore (take s);
    let body = parse_stmt s in
    ignore (try_catch_skip s);
    ([], Some body, None)
  end else fail (at s) "Expected constructor/destructor body, ';', '= default' or '= delete'"

and try_catch_skip s =
  if accept s "catch" then begin
    if accept s "(" then skip_balanced s "(" ")";
    ignore (parse_stmt s);
    try_catch_skip s
  end

and skip_to_semi_or_body s =
  let depth = ref 0 in
  let stop = ref false in
  while not !stop && (peek s).L.kind <> L.Eof_tok do
    match (peek s).L.kind with
    | L.Symbol "{" -> if !depth = 0 then begin ignore (take s); skip_balanced s "{" "}"; stop := true end else (ignore (take s); incr depth)
    | L.Symbol "}" -> decr depth; ignore (take s)
    | L.Symbol ";" when !depth = 0 -> ignore (take s); stop := true
    | _ -> ignore (take s)
  done

and skip_to_semi s =
  let rec loop () =
    if accept s ";" then ()
    else if (peek s).L.kind = L.Eof_tok then ()
    else begin ignore (take s); loop () end in
  loop ()

and parse_init_list_items s =
  let rec loop acc =
    let iat = at s in
    let iname =
      if is s "~" then begin ignore (take s); let n, _ = identifier s in "~" ^ n end
      else if accept s "::" then begin
        let q = parse_qual_path_rest s iat in qual_string q
      end else begin
        let n, _ = identifier s in
        if is s "::" then begin
          let q = parse_qual_path_from s iat n in qual_string q
        end else if is s "<" then begin
          ignore (take s);
          let a = parse_template_args_after_lt s in expect_gt s;
          let q = parse_qual_path_from s iat n in
          ignore q;
          n ^ "<" ^ String.concat "," (List.map (function ATy _ -> "?" | AInt _ -> "#" | AName x -> x) a) ^ ">"
        end else n
      end in
    let (iargs, ibrace, ias_expr) =
      if accept s "(" then begin
        let rec al a2 =
          if accept s ")" then List.rev a2
          else begin let a = parse_assign_expr s 0 in if accept s "," then al (a :: a2) else (expect s ")"; List.rev (a :: a2)) end in
        (al [], false, false)
      end else if accept s "{" then (parse_brace_expr_list s, true, false)
      else if accept s "=" then ([ parse_assign_expr s 0 ], false, true)
      else ([], false, false) in
    let item = { iname; iargs; ibrace; ias_expr; iat } in
    let acc = item :: acc in
    if accept s "," then loop acc else List.rev acc in
  loop []

and finish_method_after_sig s ~start ~classname ~class_qual ~flags ~fname ~ret ~params ~tp ~faccess =
  let tr = parse_func_trailing s flags in
  let ret = match tr with Some t -> Some t | None -> ret in
  let (body, special) =
    (if accept s "=" then begin
      if accept s "default" then begin expect s ";"; (None, Some `Default) end
      else if accept s "delete" then begin expect s ";"; (None, Some `Deleted) end
      else if accept s "0" then begin expect s ";"; (None, Some `Pure) end
      else begin skip_to_semi s; (None, None) end
    end else if is s "{" then (Some (parse_stmt s), None)
    else if accept s ";" then (None, None)
    else if is_id_tok s "try" then begin
      ignore (take s);
      let b = parse_stmt s in ignore (try_catch_skip s);
      (Some b, None)
    end else fail (at s) "Expected method body, ';', '= default', '= delete' or '= 0'") in
  (match special with
   | Some `Default -> flags.fl_defaulted <- true
   | Some `Deleted -> flags.fl_deleted <- true
   | Some `Pure -> flags.fl_pure <- true; flags.fl_virtual <- true
   | None -> ());
  { fname; fclass = Some (qual_string class_qual); fqual = None;
    fret = ret; fparams = params; fbody = body; finit = []; fflags = flags;
    fat = start; ftu = s.tu; ftparams = tp; faccess }


and parse_member_function s ~classname ~class_qual ~tp ~faccess =
  (* used for template members; mirrors member-function path *)
  let start = at s in
  skip_attributes s;
  let spec = parse_declspec s in
  let flags = default_flags () in
  flags.fl_static <- spec.sp_static;
  flags.fl_constexpr <- spec.sp_constexpr;
  flags.fl_inline <- spec.sp_inline;
  flags.fl_virtual <- spec.sp_virtual;
  flags.fl_explicit <- spec.sp_explicit;
  let ctor_ahead =
    (match (peek s).L.kind with L.Id n -> n = classname && (match kind_at s 1 with L.Symbol "(" -> true | _ -> false) | _ -> false) in
  if ctor_ahead then begin
    ignore (take s); expect s "(";
    let params = parse_params s in expect s ")";
    Some (finish_ctor_or_dtor s ~start ~classname ~class_qual ~flags ~params ~is_ctor:true ~tp ~faccess)
  end else if is s "~" then begin
    ignore (take s); ignore (take s);
    expect s "(";
    let params = parse_params s in expect s ")";
    Some (finish_ctor_or_dtor s ~start ~classname ~class_qual ~flags ~params ~is_ctor:false ~tp ~faccess)
  end else if is s "operator" then begin
    ignore (take s);
    let base_ty = parse_basetype s in
    let rec wrap t =
      if accept s "*" then begin ignore (collect_quals s); wrap (TyPtr t) end
      else if accept s "&&" then wrap (TyRef t)
      else if accept s "&" then begin ignore (collect_quals s); wrap (TyRef t) end
      else t in
    let ty = wrap base_ty in
    expect s "(";
    let params = parse_params s in expect s ")";
    Some (finish_method_after_sig s ~start ~classname ~class_qual ~flags
      ~fname:("operator" ^ ty_to_string_for_op ty) ~ret:(Some ty) ~params ~tp ~faccess)
  end else begin
    let base = parse_basetype s in
    let (name_opt, ty) = parse_declarator s base in
    (match ty, name_opt with
     | TyFn (ret, params_named), Some fname ->
         let params = if s.last_params <> [] then s.last_params else List.map (fun (pn, pt) -> { pname = pn; pty = pt; pdefault = None; pat = start }) params_named in
         s.last_params <- [];
         (* re-parse defaults not possible; template member defaults appear
            rarely and are re-derived from the in-class declaration *)
         Some (finish_method_after_sig s ~start ~classname ~class_qual ~flags ~fname ~ret:(Some ret) ~params ~tp ~faccess)
     | _ -> fail start "Template member must be a function")
  end

and parse_member_after_type s ~start ~classname ~class_qual ~access ~fields ~methods ~spec ~flags ~base =
  (* first declarator after basetype *)
  let rec declarators first =
    let dat = at s in
    let (name_opt, ty) = parse_declarator s base in
    let first = first && true in
    ignore first;
    (match ty with
     | TyFn (ret, _params_typed) ->
         (* params with defaults were consumed by declarator suffix parsing
            without defaults; re-derive: our parse_params inside declarator
            DID capture defaults into TyFn? No: TyFn drops them. Handle by
            reparsing is impossible; instead declarator stores params via
            a side channel -- see parse_params_full below. We work around by
            requiring default args to be recovered from a fresh parse:
            the params were parsed by parse_params which discards defaults
            only in the TyFn mapping. Accept loss: defaults re-attached
            from later declarations by the lowerer when present. *)
         let fname = Option.value name_opt ~default:"" in
         let params = match _params_typed with _ -> [] in
         ignore params;
         (* Recover real params: declarator suffix parsing stored them in
            [last_function_params] global-ish field on the state. *)
         let params = s.last_params in
         s.last_params <- [];
         let fd = finish_method_after_sig s ~start ~classname ~class_qual ~flags ~fname ~ret:(Some ret) ~params ~tp:[] ~faccess:access in
         s.last_fn_consumed_semi <- true;
         methods := fd :: !methods
     | _ ->
         (* bitfield width: ':' const-expr (captured, not discarded) *)
         let bw =
           if accept s ":" then begin
             let we = parse_assign_expr s 0 in
             (match we.e with
              | EInt (z, _) -> if Z.fits_int z then Some (Z.to_int z) else None
              | _ -> fail dat "Bitfield width is not an integer literal")
           end else None in
         (match name_opt, bw with
          | None, Some _ ->
              (* unnamed bitfield padding *)
              let fld = { fld_name = ""; fld_ty = ty; fld_init = None;
                          fld_static = spec.sp_static; fld_access = access;
                          fld_at = dat; fld_const = spec.sp_const; fld_bw = bw } in
              fields := fld :: !fields
          | None, None ->
              (* unnamed anonymous struct/union member: promote its
                 members into the enclosing scope/access *)
              let promoted =
                match ty with
                | TyNamed [ (nm, []) ] ->
                    (match Hashtbl.find_opt s.anon_fields nm with Some fs -> fs | None -> [])
                | _ -> [] in
              (match promoted with
               | [] -> fail dat "Expected member name"
               | fs ->
                   List.iter (fun f ->
                     fields := { f with fld_access = access } :: !fields) fs)
          | Some name, _ ->
              let finit =
                if accept s "=" then begin
                  if is s "{" then Some (mk dat (EInitList (parse_brace_expr_list s)))
                  else Some (parse_assign_expr s 0)
                end else if is s "{" then Some (mk dat (EInitList (parse_brace_expr_list s)))
                else if accept s "(" then begin
                  let e = parse_comma_expr s in expect s ")"; Some e
                end else None in
              let fld = { fld_name = name; fld_ty = ty; fld_init = finit;
                          fld_static = spec.sp_static; fld_access = access;
                          fld_at = dat; fld_const = spec.sp_const; fld_bw = bw } in
              fields := fld :: !fields;
              if accept s "," then declarators false));
    if (match ty with TyFn _ -> true | _ -> false) then () else () in
  declarators true;
  (if not s.last_fn_consumed_semi then expect s ";");
  s.last_fn_consumed_semi <- false

(* ---------- typedef / using / enum / class declarations ---------- *)

and parse_typedef_stmt s =
  (* block-scope typedef: registers in the parser type environment
     (restored by [parse_block_stmts]) and returns (name, ty) pairs
     for the lowerer *)
  expect s "typedef";
  ignore (parse_declspec s);
  let base = parse_basetype s in
  let rec loop acc =
    let (name_opt, ty) = parse_declarator s base in
    (match name_opt with
     | Some n -> register_typedef s [ (n, []) ] ty
     | None -> fail (at s) "Expected typedef name");
    let acc = (match name_opt with Some n -> (n, ty) | None -> ("", ty)) :: acc in
    if accept s "," then loop acc else List.rev acc in
  let pairs = loop [] in
  expect s ";";
  pairs

and parse_typedef_decl s =
  expect s "typedef";
  let spec = parse_declspec s in ignore spec;
  let base = parse_basetype s in
  let rec loop acc =
    let (name_opt, ty) = parse_declarator s base in
    (match name_opt with
     | Some n -> register_typedef s [ (n, []) ] ty
     | None -> fail (at s) "Expected typedef name");
    let acc = (match name_opt with Some n -> n | None -> "") :: acc in
    if accept s "," then loop acc else acc in
  let names = loop [] in
  expect s ";";
  TTypedef (List.map (fun n -> (n, [])) names |> (fun q -> match q with [] -> [] | x :: _ -> x :: List.tl q), base, at s)

and parse_using_decl s =
  expect s "using";
  if accept s "namespace" then begin
    let q = parse_tag_qname s in
    expect s ";";
    s.using_ns := qual_string q :: !(s.using_ns);
    TUsingNamespace q
  end else if is s "enum" then begin
    ignore (take s);
    let q = parse_tag_qname s in
    expect s ";";
    TUsingDecl q
  end else if is s "::" then begin
    (* global-qualified using-declaration: [using ::name;] brings the
       global-scope symbol into the current namespace *)
    let fat = at s in
    ignore (accept s "::");
    let q = parse_qual_path_rest s fat in
    expect s ";";
    s.using_decls := qual_string q :: !(s.using_decls);
    TUsingDecl q
  end else begin
    (* using-declaration or alias *)
    let saved = s.pos in
    let first, fat = identifier s in
    if accept s "=" then begin
      let ty = parse_type_full s in
      expect s ";";
      let qn : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (first, []) ] in
      register_typedef s qn ty;
      Hashtbl.replace s.aliases (qualified_key_of_qname qn) ty;
      TUsingAlias (qn, ty)
    end else begin
      s.pos <- saved;
      let q = if accept s "::" then parse_qual_path_rest s fat else parse_tag_qname s in
      expect s ";";
      s.using_decls := qual_string q :: !(s.using_decls);
      ignore fat;
      TUsingDecl q
    end
  end

and parse_enum_decl s =
  expect s "enum";
  let scoped = accept s "class" || accept s "struct" in
  skip_attributes s;
  let ename =
    if match (peek s).L.kind with L.Id _ -> true | _ -> false then fst (identifier s) else "" in
  let equal : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ (if ename = "" then [] else [ (ename, []) ]) in
  Hashtbl.replace s.enum_names (qualified_key_of_qname equal) ();
  Hashtbl.replace s.enum_names ename ();
  let eunder = if accept s ":" then Some (parse_basetype s) else None in
  expect s "{";
  let items = ref [] in
  let cur_val = ref None in
  let rec loop () =
    if accept s "}" then ()
    else begin
      let eat = at s in
      let n, _ = identifier s in
      let v =
        if accept s "=" then begin
          let e = parse_assign_expr s 0 in
          cur_val := Some e; Some e
        end else begin cur_val := (match !cur_val with None -> None | Some prev -> Some (mk eat (EBinary ("+", prev, mk eat (EInt (Z.one, "1")))))); !cur_val end in
      items := (n, v, eat) :: !items;
      if accept s "," then loop () else (expect s "}")
    end in
  loop ();
  (* trailing ';' / declarators are consumed by the caller *)
  { ename; equal; escoped = scoped; eunder; eitems = List.rev !items; etu = s.tu; eat = at s }

and parse_class_decl_rest s ~template_params =
  (* 'class'/'struct'/'union' word already consumed by caller where noted;
     here current token is just after the keyword *)
  let start = at s in
  (* capture kind flags now: nested type parses overwrite the side channel *)
  let my_is_struct = s.class_is_struct and my_is_union = s.class_is_union in
  skip_attributes s;
  let cname_opt =
    if match (peek s).L.kind with L.Id _ -> true | _ -> false then Some (fst (identifier s)) else None in
  (* register the class tag before parsing base specifiers so CRTP
     bases such as [Node<Derived>] resolve the derived name as a type *)
  (match cname_opt with
   | Some n ->
       let pre_q : qname = (List.map (fun x -> (x, [])) !(s.ns_stack)) @ [ (n, []) ] in
       Hashtbl.replace s.class_names (qualified_key_of_qname pre_q) ();
       Hashtbl.replace s.class_names n ();
       if template_params <> [] then Hashtbl.replace s.template_names n ()
   | None -> ());
  let bases = ref [] in
  if accept s ":" then begin
    let rec loop () =
      let baccess = ref `Private in
      let bvirtual = ref false in
      let rec specs () =
        if accept s "public" then baccess := `Public
        else if accept s "private" then baccess := `Private
        else if accept s "protected" then baccess := `Protected
        else ();
        if accept s "virtual" then bvirtual := true;
      in
      specs ();
      if accept s "virtual" then bvirtual := true;
      let bn = parse_tag_qname s in
      bases := { bname = bn; baccess = !baccess; bvirtual = !bvirtual } :: !bases;
      if accept s "..." then ();
      if accept s "," then loop () in
    loop ();
    bases := List.rev !bases
  end;
  (* final / attributes *)
  while accept s "final" do () done;
  skip_attributes s;
  let cname = match cname_opt with Some n -> n | None ->
    s.anon_ctr <- s.anon_ctr + 1; "__anon" ^ string_of_int (s.tu + 1) ^ "_" ^ string_of_int s.anon_ctr in
  let cqual : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (cname, []) ] in
  Hashtbl.replace s.class_names (qualified_key_of_qname cqual) ();
  Hashtbl.replace s.class_names cname ();
  if template_params <> [] then Hashtbl.replace s.template_names cname ();
  let is_union = false in
  ignore is_union;
  if is s "{" then begin
    let is_struct = my_is_struct in
    (* union members default to public access, like struct members *)
    let (fields, methods, nested, friends) = parse_class_body s cname (is_struct || my_is_union) in
    let cd = { cname; cqual; cfields = List.rev fields; cmethods = List.rev methods;
               cbases = !bases; cnested = List.rev nested; cfriends = friends; c_is_struct = is_struct;
               c_is_union = my_is_union;
               ctu = s.tu; cat = start } in
    (* optional declarators:  class X {..} var1, *p; *)
    let extra_decls = parse_post_class_declarators s cd in
    (match extra_decls with
     | [] -> (if template_params = [] then TClass cd else TTemplateClass (template_params, cd))
     | _ ->
         (* return class plus vars encoded as nested-ish: emit class now and
            stash vars into a pending list consumed by top loop *)
         s.pending_vars <- s.pending_vars @ extra_decls;
         if template_params = [] then TClass cd else TTemplateClass (template_params, cd))
  end else begin
    expect s ";";
    let cd = { cname; cqual; cfields = []; cmethods = []; cbases = [];
               cnested = []; cfriends = []; c_is_struct = my_is_struct; c_is_union = my_is_union; ctu = s.tu; cat = start } in
    if template_params = [] then TClass cd else TTemplateClass (template_params, cd)
  end

and parse_post_enum_declarators s equal =
  (* After an enum definition: ';' alone, or declarators of the enum type *)
  if accept s ";" then [] else begin
    let base = TyNamed equal in
    let rec loop acc =
      let dat = at s in
      let (name_opt, ty) = parse_declarator s base in
      let name = match name_opt with Some n -> n | None -> fail dat "Expected name after enum definition" in
      let init =
        if accept s "=" then begin
          if is s "{" then InitListE (parse_brace_expr_list s) else InitExpr (parse_assign_expr s 0)
        end else if is s "{" then InitListE (parse_brace_expr_list s)
        else if accept s "(" then begin
          let rec al a2 =
            if accept s ")" then List.rev a2
            else begin let a = parse_assign_expr s 0 in if accept s "," then al (a :: a2) else (expect s ")"; List.rev (a :: a2)) end in
          InitCtor (al [])
        end else NoInit in
      let d = { dname = name; dty = ty; dinit = init; dstatic = false; dconst = false; dconstexpr = false; dat } in
      let qn : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (name, []) ] in
      if accept s "," then loop ((qn, d) :: acc) else List.rev ((qn, d) :: acc) in
    let vars = loop [] in
    expect s ";";
    vars
  end

and parse_post_class_declarators s cd =
  (* After a class body: either ';' (no declarators) or declarator list ';'.
     Declarators become global vars of the class type. *)
  if accept s ";" then [] else begin
    let base = TyNamed cd.cqual in
    let rec loop acc =
      let dat = at s in
      let (name_opt, ty) = parse_declarator s base in
      let name = match name_opt with Some n -> n | None -> fail dat "Expected name after class definition" in
      let init =
        if accept s "=" then begin
          if is s "{" then InitListE (parse_brace_expr_list s) else InitExpr (parse_assign_expr s 0)
        end else if is s "{" then InitListE (parse_brace_expr_list s)
        else if accept s "(" then begin
          let rec al a2 =
            if accept s ")" then List.rev a2
            else begin let a = parse_assign_expr s 0 in if accept s "," then al (a :: a2) else (expect s ")"; List.rev (a :: a2)) end in
          InitCtor (al [])
        end else NoInit in
      let d = { dname = name; dty = ty; dinit = init; dstatic = false; dconst = false; dconstexpr = false; dat } in
      let qn : qname = (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (name, []) ] in
      if accept s "," then loop ((qn, d) :: acc) else List.rev ((qn, d) :: acc) in
    let vars = loop [] in
    expect s ";";
    vars
  end

and parse_class_decl_top s =
  let is_struct = is_id_tok s "struct" in
  s.class_is_struct <- is_struct; s.class_is_union <- is_id_tok s "union";
  ignore (take s);
  parse_class_decl_rest s ~template_params:[]

(* ---------- top-level declarations ---------- *)

and parse_top_decl s =
  let start = at s in
  skip_attributes s;
  match (peek s).L.kind with
  | L.Symbol ";" -> ignore (take s); []
  | L.Id "namespace" ->
      ignore (take s);
      let segs = ref [] in
      let rec seg_loop () =
        if match (peek s).L.kind with L.Id _ -> true | _ -> false then begin
          segs := fst (identifier s) :: !segs;
          if accept s "::" then seg_loop ()
        end in
      seg_loop ();
      let segs = List.rev !segs in
      let is_anon = segs = [] in
      let anon_name = if is_anon then begin s.anon_ctr <- s.anon_ctr + 1; "__anon" ^ string_of_int (s.tu + 1) ^ "_" ^ string_of_int s.anon_ctr end else "" in
      let push_segs = if is_anon then [ anon_name ] else segs in
      let old_ns = !(s.ns_stack) in
      s.ns_stack := old_ns @ push_segs;
      let decls =
        if accept s "=" then begin
          (* namespace alias: namespace X = A::B; *)
          ignore (parse_tag_qname s);
          expect s ";";
          []
        end else begin
          expect s "{";
          let rec loop acc =
            if accept s "}" then List.rev acc
            else loop (parse_top_decl s @ acc) in
          let ds = loop [] in
          ds
        end in
      s.ns_stack := old_ns;
      decls
  | L.Id "inline" when (match kind_at s 1 with L.Id "namespace" -> true | _ -> false) ->
      ignore (take s);
      parse_top_decl s
  | L.Id "extern" ->
      (* extern "C" { ... } / extern "C" decl / extern var *)
      let save = s.pos in
      ignore (take s);
      (match (peek s).L.kind with
       | L.Str _ ->
           ignore (take s);
           let old_link = s.c_linkage in
           s.c_linkage <- true;
           let ds =
             if accept s "{" then begin
               let rec loop acc =
                 if accept s "}" then List.rev acc else loop (parse_top_decl s @ acc) in
               loop []
             end else parse_top_decl s in
           s.c_linkage <- old_link;
           ds
       | _ -> s.pos <- save; parse_general_decl s)
  | L.Id "template" ->
      ignore (take s);
      if accept s "<" then begin
        let tps = parse_template_params_after_lt s in
        parse_template_decl_rest s tps
      end else if accept s ">" || true then begin
        (* explicit instantiation: template class Foo<int>; -> skip *)
        skip_to_semi s;
        []
      end else []
  | L.Id "typedef" -> [ parse_typedef_decl s ]
  | L.Id "using" -> [ parse_using_decl s ]
  | L.Id "static_assert" ->
      ignore (take s); expect s "(";
      let e = parse_assign_expr s 0 in
      let msg = if accept s "," then (match (take s).L.kind with L.Str m -> Some m | _ -> None) else None in
      expect s ")"; expect s ";";
      [ TStaticAssert (e, msg, start) ]
  | L.Id "enum" -> let ed = parse_enum_decl s in TEnum ed :: List.map (fun (q, d) -> TVar (q, d)) (parse_post_enum_declarators s ed.equal)
  | L.Id ("class" | "struct" | "union") -> parse_general_decl s
  | L.Id "friend" ->
      ignore (take s); skip_to_semi s; []
  | _ -> parse_general_decl s

and parse_template_params_after_lt s =
  (* '<' already consumed *)
  if accept_gt s then [] else begin
    let rec loop acc =
      let is_type = ref true in
      if is_id_tok s "typename" || is_id_tok s "class" then ignore (take s)
      else if is_id_tok s "template" then begin
        ignore (take s);
        if accept s "<" then begin
          let depth = ref 1 in
          while !depth > 0 do
            let t = take s in
            (match t.L.kind with L.Symbol "<" -> incr depth | L.Symbol ">" -> decr depth | L.Symbol ">>" -> depth := !depth - 2 | L.Eof_tok -> fail t.at "Unterminated template parameter list" | _ -> ())
          done
        end;
        if is_id_tok s "typename" || is_id_tok s "class" then ignore (take s)
      end else is_type := false;
      if !is_type then begin
        let name = if (match (peek s).L.kind with L.Id _ -> true | _ -> false) && not (is s "=") && not (is s ",") then fst (identifier s) else "" in
        let default = if accept s "=" then Some (parse_template_arg s) else None in
        let tp = { tpname = name; tpdefault = default; tp_is_type = true } in
        if accept s "," then loop (tp :: acc) else (expect_gt s; List.rev (tp :: acc))
      end else begin
        let ty0 = parse_basetype s in
        let (n_opt, _ty) = parse_declarator s ty0 in
        let name = Option.value n_opt ~default:"" in
        let default = if accept s "=" then Some (parse_template_arg s) else None in
        let tp = { tpname = name; tpdefault = default; tp_is_type = false } in
        if accept s "," then loop (tp :: acc) else (expect_gt s; List.rev (tp :: acc))
      end in
  loop []
end

and parse_template_decl_rest s tps =
  skip_attributes s;
  match (peek s).L.kind with
  | L.Id ("class" | "struct" | "union") ->
      let is_struct = is_id_tok s "struct" in
      s.class_is_struct <- is_struct; s.class_is_union <- is_id_tok s "union";
      ignore (take s);
      with_tparams s tps (fun () -> [ parse_class_decl_rest s ~template_params:tps ])
  | _ ->
      with_tparams s tps (fun () -> parse_general_decl ~template_params:tps s)

and parse_general_decl ?(template_params = []) s =
  let start = at s in
  skip_attributes s;
  (* class/struct/union/enum/typedef-led declarations *)
  (match (peek s).L.kind with
   | L.Id ("class" | "struct" | "union") ->
       let is_struct = is_id_tok s "struct" in
       s.class_is_struct <- is_struct; s.class_is_union <- is_id_tok s "union";
       ignore (take s);
       let r = parse_class_decl_rest s ~template_params in
       let vars = s.pending_vars in
       s.pending_vars <- [];
       r :: List.map (fun (q, d) -> TVar (q, d)) vars
   | L.Id "enum" -> let ed = parse_enum_decl s in TEnum ed :: List.map (fun (q, d) -> TVar (q, d)) (parse_post_enum_declarators s ed.equal)
   | L.Id "typedef" -> [ parse_typedef_decl s ]
   | L.Id "using" -> [ parse_using_decl s ]
   | _ -> parse_func_or_var_decl s ~template_params ~start)

and parse_func_or_var_decl s ~template_params ~start =
  skip_attributes s;
  let spec = parse_declspec s in
  let flags = default_flags () in
  flags.fl_static <- spec.sp_static;
  flags.fl_constexpr <- spec.sp_constexpr;
  flags.fl_inline <- spec.sp_inline;
  flags.fl_virtual <- spec.sp_virtual;
  flags.fl_explicit <- spec.sp_explicit;
  flags.fl_c_linkage <- s.c_linkage;
  (* out-of-line ctor/dtor without return type:  Cls::Cls(...) / Cls::~Cls(...) *)
  let ol_ctor =
    let saved = s.pos in
    let probe () =
      if match (peek s).L.kind with L.Id _ -> true | _ -> false then begin
        let c1, _ = identifier s in
        if accept s "<" then begin ignore (parse_template_args_after_lt s); expect_gt s end;
        if accept s "::" then begin
          if accept s "~" then begin
            let c2, _ = identifier s in
            if c2 = c1 && is s "(" then Some ([ (c1, []) ], false) else None
          end else if (match (peek s).L.kind with L.Id _ -> true | _ -> false) then begin
            let c2, _ = identifier s in
            if accept s "<" then begin ignore (parse_template_args_after_lt s); expect_gt s end;
            if c2 = c1 && is s "(" then Some ([ (c1, []) ], true) else None
          end else None
        end else None
      end else None in
    match (try probe () with Parse_error _ -> None) with
    | Some result -> Some result
    | None -> s.pos <- saved; None in
  (* out-of-line conversion operator definition:
     [Cls::operator <type-id>(...) [const] { ... }] (possibly templated
     owner [Cls<T>::operator ...]) with no written return type *)
  let conv_probe =
    let saved = s.pos in
    let probe () =
      if not (match (peek s).L.kind with L.Id _ -> true | _ -> false) then None else begin
        let rec owner acc =
          let n, _ = identifier s in
          let a = if accept s "<" then let a2 = parse_template_args_after_lt s in expect_gt s; a2 else [] in
          if accept s "::" then begin
            if is s "operator" then Some (List.rev ((n, a) :: acc))
            else if (match (peek s).L.kind with L.Id _ -> true | _ -> false) then owner ((n, a) :: acc)
            else None
          end else None in
        match owner [] with
        | None -> None
        | Some owner_q ->
            ignore (take s);
            let parse_conv_ty () =
              let base_ty = parse_basetype s in
              let rec wrap t =
                if accept s "*" then begin ignore (collect_quals s); wrap (TyPtr t) end
                else if accept s "&&" then wrap (TyRef t)
                else if accept s "&" then begin ignore (collect_quals s); wrap (TyRef t) end
                else t in
              let ty = wrap base_ty in
              if is s "(" then Some (owner_q, ty) else None in
            (match (peek s).L.kind with
             | L.Symbol "::" -> parse_conv_ty ()
             | L.Id ("new" | "delete") -> None
             | L.Id _ -> parse_conv_ty ()
             | _ -> None)
      end in
    match (try probe () with Parse_error _ -> None) with
    | Some _ as r -> (match r with Some v -> Some v | None -> None)
    | None -> s.pos <- saved; None in
  (match conv_probe with
   | Some (owner_q, conv_ty) ->
       let owner_plain : qname = List.map (fun (n, _) -> (n, [])) owner_q in
       let fname_op = "operator" ^ ty_to_string_for_op conv_ty in
       expect s "(";
       let params = parse_params s in expect s ")";
       let fd = finish_free_function s ~start ~flags ~fname:fname_op
         ~fqual:(Some (owner_plain @ [ (fname_op, []) ]))
         ~fclass:(Some (String.concat "::" (List.map fst owner_plain)))
         ~ret:(Some conv_ty) ~params ~tp:template_params in
       if template_params = [] then [ TFunc fd ] else [ TTemplateFunc (template_params, fd) ]
   | None ->
  (match ol_ctor with
   | Some (owner_q, is_ctor) ->
       expect s "(";
       let params = parse_params s in expect s ")";
       let cname = last_segment owner_q in
       let fd0 = finish_ctor_or_dtor s ~start ~classname:cname ~class_qual:owner_q ~flags ~params ~is_ctor ~tp:template_params ~faccess:`Public in
       let fname = if is_ctor then cname else "~" ^ cname in
       let fd = { fd0 with fname; fqual = Some (owner_q @ [ (fname, []) ]); fclass = Some (qual_string owner_q) } in
       (if template_params = [] then [ TFunc fd ] else [ TTemplateFunc (template_params, fd) ])
   | None ->
       parse_func_or_var_decl_after_spec s ~template_params ~start ~spec ~flags))

and parse_func_or_var_decl_after_spec s ~template_params ~start ~spec ~flags =
  (* NOTE: the speculative out-of-line ctor probe above may have advanced
     [s.pos] without success in rare paths; callers only reach here when
     the probe consumed nothing (qname parse failed early) or matched.
     To stay safe we do NOT rewind here. *)
  ignore (specsp_dummy ());
  let base = parse_basetype s in
  (* multiple declarators *)
  let rec declarators acc =
    let dat = at s in
    let (name_opt, ty) = parse_declarator s base in
    (match ty with
     | TyFn (ret, _pt) ->
         let fname_full = Option.value name_opt ~default:"" in
         let params = s.last_params in
         s.last_params <- [];
         let (fname, fqual, fclass) = split_qualified_name fname_full in
         let ret = if fname = "main" || flags.fl_c_linkage then ret else ret in
         let fd = finish_free_function s ~start ~flags ~fname ~fqual ~fclass ~ret:(Some ret) ~params ~tp:template_params in
         s.last_fn_consumed_semi <- true;
         let decl = if template_params = [] then TFunc fd else TTemplateFunc (template_params, fd) in
         decl :: acc
     | _ ->
         let name = match name_opt with Some n -> n | None -> fail dat "Expected declarator name" in
         let init =
           if accept s "=" then begin
             if is s "{" then InitListE (parse_brace_expr_list s) else InitExpr (parse_assign_expr s 0)
           end else if is s "{" then InitListE (parse_brace_expr_list s)
           else if accept s "(" then begin
             let rec al a2 =
               if accept s ")" then List.rev a2
               else begin let a = parse_assign_expr s 0 in if accept s "," then al (a :: a2) else (expect s ")"; List.rev (a :: a2)) end in
             InitCtor (al [])
           end else NoInit in
         if accept s ":" then ignore (parse_assign_expr s 0);
         let d = { dname = (match String.rindex_opt name ':' with Some _ -> name | None -> name);
                   dty = ty; dinit = init; dstatic = spec.sp_static;
                   dconst = spec.sp_const; dconstexpr = spec.sp_constexpr; dat } in
         let qn = declarator_qname s name in
         let decl = TVar (qn, d) in
         if accept s "," then declarators (decl :: acc) else decl :: acc) in
  let decls = declarators [] in
  (if not s.last_fn_consumed_semi then expect s ";");
  s.last_fn_consumed_semi <- false;
  List.rev decls

and specsp_dummy () = ()

and split_qualified_name full =
  if full = "" then ("", None, None) else
  let parts = String.split_on_char ':' full |> List.filter ((<>) "") in
  match List.rev parts with
  | [] -> ("", None, None)
  | last :: rev_rest ->
      let rest = List.rev rev_rest in
      let q : qname = List.map (fun n -> (n, [])) (rest @ [ last ]) in
      let fname = if String.starts_with ~prefix:"operator" last then last else last in
      (fname, Some q, (match rest with [] -> None | _ ->
        (* owner segments may carry template arguments ([Idx<T>::m]);
           the owning-class key is the plain qualified name *)
        Some (String.concat "::" (List.map (fun seg ->
          match String.index_opt seg '<' with Some i -> String.sub seg 0 i | None -> seg) rest))))

and declarator_qname s name =
  if String.contains name ':' then
    let segs = String.split_on_char ':' name |> List.filter ((<>) "") in
    (* a qualified declarator written inside a namespace without repeating
       the namespace prefix denotes the name in that namespace *)
    let ns = !(s.ns_stack) in
    let already =
      match ns, segs with
      | n0 :: _, s0 :: _ -> n0 = s0
      | _ -> true in
    if ns = [] || already then List.map (fun n -> (n, [])) segs
    else (List.map (fun n -> (n, [])) ns) @ (List.map (fun n -> (n, [])) segs)
  else (List.map (fun n -> (n, [])) !(s.ns_stack)) @ [ (name, []) ]

and finish_free_function s ~start ~flags ~fname ~fqual ~fclass ~ret ~params ~tp =
  let _tr = parse_func_trailing s flags in
  let (body, finit) =
    (if accept s "=" then begin
      if accept s "default" then begin expect s ";"; flags.fl_defaulted <- true; (None, []) end
      else if accept s "delete" then begin expect s ";"; flags.fl_deleted <- true; (None, []) end
      else if accept s "0" then begin expect s ";"; flags.fl_pure <- true; (None, []) end
      else begin skip_to_semi s; (None, []) end
    end else if accept s ":" then begin
      let items = parse_init_list_items s in
      let body = parse_stmt s in
      (Some body, items)
    end else if is s "{" then (Some (parse_stmt s), [])
    else if accept s ";" then (None, [])
    else if is_id_tok s "try" then begin
      ignore (take s);
      let b = parse_stmt s in ignore (try_catch_skip s);
      (Some b, [])
    end else fail (at s) "Expected function body or ';'") in
  { fname; fclass; fqual; fret = ret; fparams = params; fbody = body;
    finit; fflags = flags; fat = start; ftu = s.tu; ftparams = tp; faccess = `Public }

(* state fields added for class parsing *)

(* ---------- program entry ---------- *)

let () = parse_stmt_fwd := parse_stmt
let () = parse_class_body_fwd := parse_class_body

let parse_program ~tu ~filename tokens =
  let s = {
    tokens; pos = 0; tu; filename;
    ns_stack = ref []; typedefs = Hashtbl.create 64; aliases = Hashtbl.create 32;
    class_names = Hashtbl.create 64; enum_names = Hashtbl.create 32;
    template_names = Hashtbl.create 32; tparam_scopes = [];
    using_ns = ref []; using_decls = ref []; anon_ctr = 0; c_linkage = false;
    last_params = []; class_is_struct = false; class_is_union = false; pending_vars = []; last_fn_consumed_semi = false; tmpl_arg_depth = 0;
    pending_classes = []; pending_enums = []; anon_fields = Hashtbl.create 16;
  } in
  (* Predeclare std:: names used by freestanding headers in scope guesses:
     std::size_t etc resolve through parse_basetype's std:: path. *)
  let decls = ref [] in
  (try
     while (peek s).L.kind <> L.Eof_tok do
       let ds = parse_top_decl s in
       let extra =
         List.map (fun cd -> TClass cd) s.pending_classes
         @ List.map (fun ed -> TEnum ed) s.pending_enums in
       s.pending_classes <- []; s.pending_enums <- [];
       decls := List.rev_append (ds @ extra) !decls
     done;
     (* trailing pending types from the last declaration *)
     let extra =
       List.map (fun cd -> TClass cd) s.pending_classes
       @ List.map (fun ed -> TEnum ed) s.pending_enums in
     s.pending_classes <- []; s.pending_enums <- [];
     decls := List.rev_append extra !decls
   with Parse_error d -> raise (Parse_error d));
  { tus = [ { tu_index = tu; tu_file = filename; tu_decls = List.rev !decls } ] }

let parse ~tu ~filename ~include_dirs ~cpp ?(defines = []) source =
  match (try Ok (L.lex_source ~filename ~include_dirs ~cpp ~defines source)
         with L.Error d -> Error d) with
  | Error d -> Error d
  | Ok tokens ->
      (try Ok (parse_program ~tu ~filename tokens)
       with Parse_error d -> Error d)
