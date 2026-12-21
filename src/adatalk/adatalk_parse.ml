(** AdaTalk parser: textbook Smalltalk-80 precedence
    (unary > binary, strictly left-to-right > keyword > cascade),
    cascades per the review grammar
    [cascade ::= send { ";" message_tail }], blocks, symbols,
    radix literals (lexer), and the Pharo class/method-set headers.
    Terminators: [.], method sets [! ... ! !], class headers [!]. *)
open Adatalk_ast
open Adatalk_lex

type pstate = { toks : token array; pos : int ref; path : string }

let peek st = st.toks.(!(st.pos))
let peek2 st =
  let n = Array.length st.toks in
  if !(st.pos) + 1 < n then Some st.toks.(!(st.pos) + 1) else None
let bump st = incr st.pos
let span_of st = (peek st).span
let kind_of st = (peek st).kind

let fail st code msg = raise (Refuse (code, span_of st, msg, None, []))
let fail_ex st code msg ?help ?related =
  raise (Refuse (code, span_of st, msg, help, Option.value related ~default:[]))

let expect st k what =
  if kind_of st = k then bump st else fail st "TALK-E-PARSE01" ("expected " ^ what)

let rec parse_expr st = parse_assign_or_cascade st

and parse_assign_or_cascade st =
  match kind_of st, peek2 st with
  | Ident name, Some t2 when t2.kind = AssignTok ->
      let sp = span_of st in
      bump st; bump st;
      let rhs = parse_expr st in
      { e_paren = false; e_node = EAssign (name, rhs); e_span = sp }
  | _ -> parse_cascade st

and spec_builder_root e =
  match e.e_node with
  | EVar ("RecordSpec" | "VariantSpec" | "OpaqueSpec" | "ParamSpec") -> true
  | ESend { recv; _ } -> spec_builder_root recv
  | _ -> false

and parse_cascade st =
  let first = parse_keyword_expr st in
  match kind_of st with
  | SemiTok ->
      (* Cascades need a first SEND; parenthesised primaries and bare
         primaries are refused (except spec-builder cascades). *)
      (match first.e_node with
      | ESend { recv; _ } ->
          (* N3: no `; yourself` carve-out — a parenthesised first send
             unwraps to its inner receiver, silently misbinding every
             cascaded message. Refuse unconditionally (spec-builder
             cascades excepted). *)
          if first.e_paren && not (spec_builder_root recv) then
            fail st "TALK-E-PARSE01"
              "cascade on a parenthesised receiver is refused; \
               parenthesise the whole cascade instead"
      | _ ->
          if not (spec_builder_root first) then
            fail st "TALK-E-PARSE01"
              "cascade needs a first message send before ';'");
      let (recv, fsel, fargs) =
        match first.e_node with
        | ESend { recv; sel; args } -> (recv, sel, args)
        | _ -> (first, "", [])
      in
      let sp = first.e_span in
      let rec more acc =
        match kind_of st with
        | SemiTok ->
            bump st;
            let msp = span_of st in
            let (sel, args) = parse_message_tail st in
            more ((sel, args, msp) :: acc)
        | _ -> List.rev acc
      in
      let rest = more [] in
      (match fsel with
      | "" ->
          (* [primary ; msg ...]: first message is among rest sends to
             the primary itself; encode with empty first selector. *)
          { e_paren = false; e_node = ECascade { recv; first_sel = ""; first_args = [];
                                rest }; e_span = sp }
      | _ ->
          { e_paren = false; e_node = ECascade { recv; first_sel = fsel; first_args = fargs;
                                rest }; e_span = sp })
  | _ -> first

and parse_message_tail st =
  match kind_of st with
  | Ident name ->
      let sp = span_of st in
      bump st;
      ignore sp;
      (name, [])
  | Binop op ->
      bump st;
      let arg = parse_unary_expr st in
      (op, [ arg ])
  | KwPart _ ->
      let (sel, args) = parse_keyword_tail st in
      (sel, args)
  | _ -> fail st "TALK-E-PARSE01" "expected a message after ';' in cascade"

and parse_keyword_tail st =
  let rec go sel args =
    match kind_of st with
    | KwPart part ->
        bump st;
        let arg = parse_binary_expr st in
        go (sel ^ part) (args @ [ arg ])
    | _ -> (sel, args)
  in
  go "" []

and parse_keyword_expr st =
  let recv = parse_binary_expr st in
  match kind_of st with
  | KwPart _ ->
      let sp = recv.e_span in
      let (sel, args) = parse_keyword_tail st in
      { e_paren = false; e_node = ESend { recv; sel; args }; e_span = sp }
  | _ -> recv

and parse_binary_expr st =
  let rec go lhs =
    match kind_of st with
    | Binop op ->
        let sp = span_of st in
        bump st;
        let rhs = parse_unary_expr st in
        go { e_paren = false; e_node = ESend { recv = lhs; sel = op; args = [ rhs ] };
             e_span = sp }
    | _ -> lhs
  in
  go (parse_unary_expr st)

and parse_unary_expr st =
  let rec go base =
    match kind_of st with
    | Ident name ->
        let sp = span_of st in
        bump st;
        go { e_paren = false; e_node = ESend { recv = base; sel = name; args = [] };
             e_span = sp }
    | _ -> base
  in
  go (parse_primary st)

and parse_primary st =
  let sp = span_of st in
  match kind_of st with
  | IntTok n -> bump st; { e_paren = false; e_node = EInt n; e_span = sp }
  | StrTok s -> bump st; { e_paren = false; e_node = EStr s; e_span = sp }
  | SymTok s -> bump st; { e_paren = false; e_node = ESym s; e_span = sp }
  | CharTok n -> bump st; { e_paren = false; e_node = EChar n; e_span = sp }
  | Ident "true" -> bump st; { e_paren = false; e_node = EBool true; e_span = sp }
  | Ident "false" -> bump st; { e_paren = false; e_node = EBool false; e_span = sp }
  | Ident "nil" -> bump st; { e_paren = false; e_node = ENil; e_span = sp }
  | Ident "self" -> bump st; { e_paren = false; e_node = ESelf; e_span = sp }
  | Ident "super" -> bump st; { e_paren = false; e_node = ESuper; e_span = sp }
  | Ident name -> bump st; { e_paren = false; e_node = EVar name; e_span = sp }
  | LBrackTok -> bump st; parse_block st sp
  | LParenTok ->
      bump st;
      let e = parse_expr st in
      expect st RParenTok "')'";
      { e with e_paren = true }
  | LBraceTok ->
      bump st;
      let rec elems acc =
        match kind_of st with
        | RBraceTok -> bump st; List.rev acc
        | _ ->
            let e = parse_expr st in
            (match kind_of st with
            | DotTok -> bump st; elems (e :: acc)
            | RBraceTok -> elems (e :: acc)
            | _ -> fail st "TALK-E-PARSE01" "expected '.' or '}' in { } literal")
      in
      { e_paren = false; e_node = EArrayLit (elems []); e_span = sp }
  | _ -> fail st "TALK-E-PARSE01" "expected an expression"

and parse_block st sp =
  let params =
    let rec go acc =
      match kind_of st with
      | ColonTok ->
          bump st;
          (match kind_of st with
          | Ident n -> bump st; go (acc @ [ n ])
          | _ -> fail st "TALK-E-PARSE01" "expected block parameter name")
      | BarTok -> bump st; acc
      | _ ->
          fail st "TALK-E-PARSE01"
            "expected '|' after block parameters"
    in
    match kind_of st with
    | ColonTok -> go []
    | _ -> []
  in
  let body = parse_stmt_list st RBrackTok sp in
  expect st RBrackTok "']'";
  { e_paren = false; e_node = EBlockLit { blk_params = params; blk_body = body; blk_span = sp };
    e_span = sp }

and parse_stmt st =
  match kind_of st with
  | CaretTok ->
      let sp = span_of st in
      bump st;
      let e = parse_expr st in
      { e_paren = false; e_node = EReturn e; e_span = sp }
  | _ -> parse_expr st

and parse_stmt_list st terminator opener =
  (* Wave P1: EOF inside a block/method body reports the unclosed
     opener instead of silently swallowing the body. *)
  let unclosed () =
    let what, closer =
      match terminator with
      | RBrackTok -> ("unclosed '[' block", "add a closing ']'")
      | _ -> ("unclosed '!' method body", "add a closing '!'") in
    fail_ex st "TALK-E-PARSE01" what
      ~related:[ { Cabol_backend.Diagnostic.loc = opener;
                   message = "opened here" } ]
      ~help:closer in
  let rec go acc =
    match kind_of st with
    | k when k = terminator -> List.rev acc
    | BangTok when terminator <> BangTok ->
        if terminator = RBrackTok then unclosed () else List.rev acc
    | EofTok -> unclosed ()
    | DotTok -> bump st; go acc
    | _ ->
        let s = parse_stmt st in
        (match kind_of st with
        | k when k = terminator -> List.rev (s :: acc)
        | BangTok when terminator <> BangTok ->
            if terminator = RBrackTok then unclosed () else List.rev (s :: acc)
        | EofTok -> unclosed ()
        | DotTok -> bump st; go (s :: acc)
        | _ ->
            fail st "TALK-E-PARSE01"
              "expected '.' between statements")
  in
  go []

type top_item =
  | Class of class_def
  | Protocol of protocol_def

let parse_temps st =
  match kind_of st with
  | BarTok ->
      bump st;
      let rec go acc =
        match kind_of st with
        | Ident n -> bump st; go (acc @ [ n ])
        | BarTok -> bump st; acc
        | _ -> fail st "TALK-E-PARSE01" "expected '|' after temporaries"
      in
      go []
  | _ -> []

let split_words s =
  let is_ws = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false in
  let words = ref [] and cur = Buffer.create 16 in
  String.iter
    (fun c ->
      if is_ws c then begin
        if Buffer.length cur > 0 then begin
          words := Buffer.contents cur :: !words;
          Buffer.clear cur
        end
      end
      else Buffer.add_char cur c)
    s;
  if Buffer.length cur > 0 then words := Buffer.contents cur :: !words;
  List.rev !words

let parse_header_arg st what =
  match kind_of st with
  | StrTok s -> bump st; `Str s
  | SymTok s -> bump st; `Sym s
  | Ident n -> bump st; `Ident n
  | IntTok n -> bump st; `Int n
  | _ -> fail st "TALK-E-PARSE01" ("expected " ^ what ^ " in class header")

let parse_class_def st super_name sp =
  let ivars = ref [] and uses = ref [] and cat = ref "" in
  let class_name_holder : string option ref = ref None in
  let rec go () =
    match kind_of st with
    | BangTok -> bump st
    | KwPart part ->
        bump st;
        let arg = parse_header_arg st part in
        (match part, arg with
        | "subclass:", `Sym n ->
            (match !class_name_holder with
            | Some _ -> fail st "TALK-E-PARSE01" "duplicate subclass:"
            | None -> class_name_holder := Some n)
        | "instanceVariableNames:", `Str s -> ivars := split_words s
        | "uses:", `Sym n -> uses := !uses @ [ n ]
        | "uses:", `Ident n -> uses := !uses @ [ n ]
        | "category:", `Str s -> cat := s
        | ("classVariableNames:" | "poolDictionaries:" | "package:"), _ -> ()
        | _ ->
            fail st "TALK-E-PARSE01"
              (Printf.sprintf "unknown class-header keyword %s" part));
        go ()
    | _ -> fail st "TALK-E-PARSE01" "expected keyword or '!' in class definition"
  in
  go ();
  let name =
    match !class_name_holder with
    | Some n -> n
    | None -> fail st "TALK-E-PARSE01" "class definition needs subclass: #Name"
  in
  ignore cat;
  Class { c_super = super_name; c_name = name; c_ivars = !ivars;
          c_uses = !uses; c_span = sp }


let parse_trait_def st sp =
  (* Trait Name protocol: #Proto requires: { #sel:. ... } ! *)
  bump st; (* Trait *)
  let name =
    match kind_of st with
    | Ident n -> bump st; n
    | _ -> fail st "TALK-E-PARSE01" "expected trait name after Trait"
  in
  let sels = ref [] in
  let rec go () =
    match kind_of st with
    | BangTok -> bump st
    | KwPart "requires:" ->
        bump st; expect st LBraceTok "'{'";
        let rec elems () =
          match kind_of st with
          | RBraceTok -> bump st
          | SymTok s -> bump st; sels := !sels @ [ s ]; elems ()
          | Ident n -> bump st; sels := !sels @ [ n ]; elems ()
          | DotTok -> bump st; elems ()
          | _ -> fail st "TALK-E-PARSE01" "expected selector symbol in requires:"
        in
        elems (); go ()
    | KwPart _ -> bump st; ignore (parse_header_arg st "trait header"); go ()
    | _ -> fail st "TALK-E-PARSE01" "expected keyword or '!' in trait definition"
  in
  go ();
  Protocol { p_name = name; p_selectors = !sels; p_span = sp }

let parse_method st class_name category =
  let sp = span_of st in
  let (sel, params) =
    match kind_of st with
    | Ident n -> bump st; (n, [])
    | Binop op ->
        bump st;
        (match kind_of st with
        | Ident a -> bump st; (op, [ a ])
        | _ -> fail st "TALK-E-PARSE01" "binary method needs a parameter")
    | KwPart _ ->
        let rec go sel params =
          match kind_of st with
          | KwPart part ->
              bump st;
              (match kind_of st with
              | Ident a -> bump st; go (sel ^ part) (params @ [ a ])
              | _ ->
                  fail st "TALK-E-PARSE01"
                    "keyword method header needs a parameter name")
          | _ -> (sel, params)
        in
        go "" []
    | _ -> fail st "TALK-E-PARSE01" "expected method selector"
  in
  let temps = parse_temps st in
  let body = parse_stmt_list st BangTok sp in
  mk_method ~cls:class_name ~category ~sel ~params ~temps ~body ~span:sp

let parse_method_set st =
  let sp = span_of st in
  expect st BangTok "'!'";
  let class_name =
    match kind_of st with
    | Ident n -> bump st; n
    | _ -> fail st "TALK-E-PARSE01" "expected class name after '!'"
  in
  (match kind_of st with
  | KwPart "methodsFor:" -> bump st
  | _ -> fail st "TALK-E-PARSE01" "expected methodsFor:");
  let category =
    match kind_of st with
    | StrTok s -> bump st; s
    | _ -> fail st "TALK-E-PARSE01" "expected category string after methodsFor:"
  in
  expect st BangTok "'!'";
  let rec methods acc =
    match kind_of st with
    | BangTok ->
        (* '!' either separates two methods or, doubled ('! !'), closes
           the set. *)
        bump st;
        (match kind_of st with
        | BangTok -> bump st; List.rev acc
        | _ -> methods acc)
    | EofTok -> fail st "TALK-E-PARSE01" "unterminated method set"
    | _ ->
        let m = parse_method st class_name category in
        methods (m :: acc)
  in
  let ms = methods [] in
  ignore sp;
  ms

let parse_source ~path source =
  let toks = Array.of_list (tokenize ~path source) in
  let st = { toks; pos = ref 0; path } in
  let prog_span =
    if Array.length toks > 0 then toks.(0).span else dummy_span ~path
  in
  let classes = ref [] and protocols = ref [] and groups = ref [] in
  let rec go () =
    match kind_of st with
    | EofTok -> ()
    | Ident "Trait" -> protocols := (match parse_trait_def st (span_of st) with Protocol p -> p | Class _ -> fail st "TALK-E-PARSE01" "internal") :: !protocols; go ()
    | Ident super_name ->
        let sp = span_of st in
        bump st;
        (match kind_of st with
        | KwPart "subclass:" ->
            let item = parse_class_def st super_name sp in
            classes := (match item with Class c -> c | Protocol _ -> fail st "TALK-E-PARSE01" "internal") :: !classes; go ()
        | _ -> fail st "TALK-E-PARSE01" "expected subclass: after superclass name")
    | BangTok ->
        let ms = parse_method_set st in
        groups := ms :: !groups; go ()
    | _ -> fail st "TALK-E-PARSE01" "expected class definition or method set"
  in
  go ();
  { prog_classes = List.rev !classes;
    prog_protocols = List.rev !protocols;
    prog_methods = List.rev !groups;
    prog_span }
