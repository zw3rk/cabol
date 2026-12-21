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
let peek_at st n =
  let i = !(st.pos) + n in
  if i < Array.length st.toks then Some st.toks.(i) else None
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
    | BarTok ->
        (* Modern block temporaries: [ | tx | ... ] *)
        bump st;
        let rec temps acc =
          match kind_of st with
          | Ident n -> bump st; temps (acc @ [ n ])
          | BarTok -> bump st; acc
          | _ -> fail st "TALK-E-PARSE01" "expected '|' after block temporaries"
        in
        ignore (temps []);
        []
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

(** Legacy Smalltalk-80 class header after [Super subclass: Name]:
    keyword arguments up to the closing [!]. The name may already have
    been consumed by the caller (modern-bracket dispatch). *)
let parse_class_def_rest st super_name sp name =
  let ivars = ref [] and uses = ref [] and cat = ref "" in
  let rec go () =
    match kind_of st with
    | BangTok -> bump st
    | KwPart part ->
        bump st;
        let arg = parse_header_arg st part in
        (match part, arg with
        | "instanceVariableNames:", `Str s -> ivars := split_words s
        | "uses:", `Sym n -> uses := !uses @ [ n ]
        | "uses:", `Ident n -> uses := !uses @ [ n ]
        | "category:", `Str s -> cat := s
        | ("subclass:" | "classVariableNames:" | "poolDictionaries:"
          | "package:"), _ -> ()
        | _ ->
            fail st "TALK-E-PARSE01"
              (Printf.sprintf "unknown class-header keyword %s" part));
        go ()
    | _ -> fail st "TALK-E-PARSE01" "expected keyword or '!' in class definition"
  in
  go ();
  ignore cat;
  Class { c_super = super_name; c_name = name; c_ivars = !ivars;
          c_uses = !uses; c_span = sp }

let parse_class_def st super_name sp =
  (* Legacy entry: current token is KwPart "subclass:". *)
  bump st;
  let name =
    match kind_of st with
    | SymTok n -> bump st; n
    | Ident n -> bump st; n
    | _ -> fail st "TALK-E-PARSE01" "class definition needs subclass: #Name"
  in
  parse_class_def_rest st super_name sp name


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

(* ---- Modern Smalltalk (Option A) class blocks -------------------- *)

let mk_e node sp = { e_node = node; e_span = sp; e_paren = false }
let sym_e s sp = mk_e (ESym s) sp
let int_e n sp = mk_e (EInt n) sp
let var_e n sp = mk_e (EVar n) sp
let send_e recv sel args sp = mk_e (ESend { recv; sel; args }) sp

let spec_method ~cls ~sel ~expr ~span =
  mk_method ~cls ~category:"datum" ~sel ~params:[] ~temps:[]
    ~body:[ mk_e (EReturn expr) span ] ~span

let cascade_msgs_expr head msgs sp =
  match msgs with
  | [] -> head
  | (sel, args, _msp) :: rest ->
      mk_e (ECascade { recv = head; first_sel = sel; first_args = args;
                       rest = rest @ [ ("yourself", [], sp) ] }) sp

let record_spec_expr name tag fields sp =
  let head0 =
    send_e (var_e "RecordSpec" sp) "named:tag:"
      [ sym_e name sp; int_e (Z.of_int tag) sp ] sp
  in
  let head = { head0 with e_paren = true } in
  cascade_msgs_expr head
    (List.map (fun (fn, ft) -> ("field:type:", [ sym_e fn sp; ft ], sp)) fields)
    sp

let variant_spec_expr name arms sp =
  let head = send_e (var_e "VariantSpec" sp) "named:" [ sym_e name sp ] sp in
  let arm_msgs (an, tag, fields) =
    match fields with
    | [] -> [ ("arm:tag:", [ sym_e an sp; int_e (Z.of_int tag) sp ], sp) ]
    | (fn, ft) :: rest ->
        ("arm:tag:field:type:",
          [ sym_e an sp; int_e (Z.of_int tag) sp; sym_e fn sp; ft ], sp)
        :: List.map (fun (fn, ft) -> ("field:type:", [ sym_e fn sp; ft ], sp)) rest
  in
  cascade_msgs_expr head (List.concat_map arm_msgs arms) sp

let opaque_spec_expr name sp =
  cascade_msgs_expr (var_e "OpaqueSpec" sp)
    [ ("named:", [ sym_e name sp ], sp) ] sp

let params_spec_expr cls_name fields sp =
  let head = send_e (var_e "ParamSpec" sp) "named:" [ sym_e cls_name sp ] sp in
  cascade_msgs_expr head
    (List.map (fun (fn, ft) -> ("param:type:", [ sym_e fn sp; ft ], sp)) fields)
    sp

let parse_spec_type st =
  let sp = span_of st in
  match kind_of st with
  | LParenTok ->
      bump st;
      let e = parse_expr st in
      expect st RParenTok "')' after parenthesised spec type";
      { e with e_paren = true }
  | SymTok s -> bump st; sym_e s sp
  | Ident n -> (
      bump st;
      match n, kind_of st with
      | ("ListSpec" | "OptionSpec" | "MapSpec"), KwPart _ ->
          st.pos := !(st.pos) - 1;
          parse_expr st
      | _ -> sym_e n sp)
  | _ -> fail st "TALK-E-PARSE01" "expected a spec type name"

let parse_one_typed_field st =
  let sp = span_of st in
  match kind_of st with
  | KwPart kw ->
      bump st;
      let ty = parse_spec_type st in
      let kw' = String.sub kw 0 (String.length kw - 1) in
      (kw', ty, sp)
  | Ident n ->
      bump st;
      (match kind_of st with
      | ColonTok ->
          bump st;
          let ty = parse_spec_type st in
          (n, ty, sp)
      | _ ->
          fail st "TALK-E-PARSE01"
            "expected ':' after field name in spec declaration")
  | SymTok n ->
      bump st;
      (match kind_of st with
      | ColonTok ->
          bump st;
          let ty = parse_spec_type st in
          (n, ty, sp)
      | _ ->
          fail st "TALK-E-PARSE01"
            "expected ':' after field name in spec declaration")
  | _ -> fail st "TALK-E-PARSE01" "expected a field name in spec declaration"

let parse_typed_fields st closer =
  let rec go acc =
    match kind_of st with
    | k when k = closer -> bump st; List.rev acc
    | DotTok -> bump st; go acc
    | Binop "," -> bump st; go acc
    | Ident _ | SymTok _ | KwPart _ ->
        let (fn, ft, _fsp) = parse_one_typed_field st in
        go ((fn, ft) :: acc)
    | _ ->
        fail st "TALK-E-PARSE01"
          "expected a field declaration or closing bracket in spec declaration"
  in
  go []

let parse_decl_name st what =
  match kind_of st with
  | Ident n -> bump st; n
  | SymTok n -> bump st; n
  | _ -> fail st "TALK-E-PARSE01" ("expected " ^ what)

let parse_opt_tag st default =
  match kind_of st with
  | KwPart "tag:" ->
      bump st;
      (match kind_of st with
      | IntTok n ->
          bump st;
          if Z.gt n (Z.of_int 1000000) || Z.lt n (Z.of_int (-1000000)) then
            fail st "TALK-E-PARSE01" "tag: value out of range";
          Z.to_int n
      | _ -> fail st "TALK-E-PARSE01" "expected an integer after tag:")
  | _ -> default

let expect_dot st what =
  match kind_of st with
  | DotTok -> bump st
  | _ -> fail st "TALK-E-PARSE01" ("expected '.' after " ^ what)

let parse_datum_decl st cls_name =
  let sp = span_of st in
  bump st;
  (* datum *)
  let (name, opaque_first) =
    match kind_of st with
    | Ident "opaque" ->
        bump st;
        let n =
          match kind_of st with
          | Ident n -> bump st; n
          | SymTok n -> bump st; n
          | _ -> cls_name ^ "Datum"
        in
        (n, true)
    | Ident n -> bump st; (n, false)
    | SymTok n -> bump st; (n, false)
    | _ -> fail st "TALK-E-PARSE01" "expected datum name or 'opaque' after datum"
  in
  let opaque_method () =
    spec_method ~cls:cls_name ~sel:"datumSpec"
      ~expr:(opaque_spec_expr name sp) ~span:sp
  in
  if opaque_first then (
    expect_dot st "opaque datum";
    opaque_method ())
  else
    match kind_of st with
    | Ident "opaque" ->
        bump st;
        expect_dot st "opaque datum";
        opaque_method ()
    | DotTok ->
        bump st;
        opaque_method ()
    | LBrackTok | KwPart "tag:" ->
        let tag = parse_opt_tag st 0 in
        expect st LBrackTok "'[' after datum tag:";
        let fields = parse_typed_fields st RBrackTok in
        (match kind_of st with DotTok -> bump st | _ -> ());
        spec_method ~cls:cls_name ~sel:"datumSpec"
          ~expr:(record_spec_expr name tag fields sp) ~span:sp
    | _ ->
        fail st "TALK-E-PARSE01"
          "expected fields '[ ... ]', tag:, or opaque after datum name"

let parse_redeemer_decl st cls_name =
  let sp = span_of st in
  bump st;
  (* redeemer *)
  let (name, opaque_first) =
    match kind_of st with
    | Ident "opaque" ->
        bump st;
        let n =
          match kind_of st with
          | Ident n -> bump st; n
          | SymTok n -> bump st; n
          | _ -> cls_name ^ "Redeemer"
        in
        (n, true)
    | Ident n -> bump st; (n, false)
    | SymTok n -> bump st; (n, false)
    | _ ->
        fail st "TALK-E-PARSE01" "expected redeemer name or 'opaque' after redeemer"
  in
  let opaque_method () =
    spec_method ~cls:cls_name ~sel:"redeemerSpec"
      ~expr:(opaque_spec_expr name sp) ~span:sp
  in
  if opaque_first then (
    expect_dot st "opaque redeemer";
    opaque_method ())
  else
    match kind_of st with
    | Ident "opaque" ->
        bump st;
        expect_dot st "opaque redeemer";
        opaque_method ()
    | DotTok ->
        bump st;
        opaque_method ()
    | LBrackTok ->
        bump st;
        let arms = ref [] in
        let rec go () =
          match kind_of st with
          | RBrackTok -> bump st
          | DotTok -> bump st; go ()
          | Binop "," -> bump st; go ()
          | Ident _ | SymTok _ ->
              let an = parse_decl_name st "redeemer arm name" in
              let tag = parse_opt_tag st (List.length !arms) in
              let fields = ref [] in
              let rec field_clauses () =
                match kind_of st with
                | KwPart ("field:" | "fields:") ->
                    bump st;
                    (match kind_of st with
                    | LBrackTok ->
                        bump st;
                        fields := !fields @ parse_typed_fields st RBrackTok
                    | LParenTok ->
                        bump st;
                        fields := !fields @ parse_typed_fields st RParenTok
                    | Ident _ | SymTok _ | KwPart _ ->
                        let (fn, ft, _fsp) = parse_one_typed_field st in
                        fields := !fields @ [ (fn, ft) ]
                    | _ ->
                        fail st "TALK-E-PARSE01"
                          "expected '( field : Type )' after field:/fields:");
                    field_clauses ()
                | LBrackTok ->
                    bump st;
                    fields := !fields @ parse_typed_fields st RBrackTok;
                    field_clauses ()
                | _ -> ()
              in
              field_clauses ();
              arms := !arms @ [ (an, tag, !fields) ];
              go ()
          | _ ->
              fail st "TALK-E-PARSE01"
                "expected a redeemer arm name or ']' in redeemer declaration"
        in
        go ();
        if !arms = [] then
          fail st "TALK-E-PARSE01" "redeemer declaration needs at least one arm";
        (match kind_of st with DotTok -> bump st | _ -> ());
        spec_method ~cls:cls_name ~sel:"redeemerSpec"
          ~expr:(variant_spec_expr name !arms sp) ~span:sp
    | _ ->
        fail st "TALK-E-PARSE01"
          "expected arms '[ ... ]' or opaque after redeemer name"

let parse_params_decl st cls_name ivars =
  let sp = span_of st in
  bump st;
  (* params *)
  let fields =
    match kind_of st with
    | LBrackTok -> bump st; parse_typed_fields st RBrackTok
    | LParenTok -> bump st; parse_typed_fields st RParenTok
    | _ -> fail st "TALK-E-PARSE01" "expected '[ ... ]' after params"
  in
  (match kind_of st with DotTok -> bump st | _ -> ());
  ivars := List.map fst fields;
  spec_method ~cls:cls_name ~sel:"paramsSpec"
    ~expr:(params_spec_expr cls_name fields sp) ~span:sp

let parse_method_header st =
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

let parse_modern_method st class_name =
  let sp = span_of st in
  let (sel, params) = parse_method_header st in
  let temps0 = parse_temps st in
  expect st LBrackTok "'[' after method header";
  let temps1 = parse_temps st in
  let body = parse_stmt_list st RBrackTok sp in
  expect st RBrackTok "']' after method body";
  mk_method ~cls:class_name ~category:"" ~sel ~params
    ~temps:(temps0 @ temps1) ~body ~span:sp

let is_test_annotation st =
  (match kind_of st with Binop "@" -> (
      match peek2 st with Some t -> t.kind = Ident "test" | None -> false)
  | _ -> false)

let skip_test_annotation st =
  (* Inline [@test] / @test [ ... ] blocks are accepted and skipped:
     executable @test vectors live in test/adatalk/ (see examples). *)
  bump st;
  bump st;
  (* consume @ and test *)
  match kind_of st with
  | LBrackTok ->
      let opener = span_of st in
      let depth = ref 0 in
      let rec go () =
        match kind_of st with
        | LBrackTok -> incr depth; bump st; go ()
        | RBrackTok ->
            bump st;
            decr depth;
            if !depth > 0 then go ()
        | EofTok ->
            fail_ex st "TALK-E-PARSE01" "unclosed '@test' block"
              ~related:[ { Cabol_backend.Diagnostic.loc = opener;
                           message = "opened here" } ]
              ~help:"add a closing ']'"
        | _ -> bump st; go ()
      in
      go ()
  | StrTok _ -> bump st
  | _ -> ();
  match kind_of st with DotTok -> bump st | _ -> ()

let parse_modern_class st super_name sp class_name =
  let ivars = ref [] and uses = ref [] in
  let methods = ref [] in
  let rec go () =
    match kind_of st with
    | RBrackTok -> bump st
    | EofTok ->
        fail_ex st "TALK-E-PARSE01" "unclosed '[' class block"
          ~related:[ { Cabol_backend.Diagnostic.loc = sp;
                       message = "opened here" } ]
          ~help:"add a closing ']'"
    | DotTok -> bump st; go ()
    | Binop "@" when is_test_annotation st -> skip_test_annotation st; go ()
    | Ident "params" ->
        let m = parse_params_decl st class_name ivars in
        methods := m :: !methods;
        go ()
    | Ident "datum" ->
        let m = parse_datum_decl st class_name in
        methods := m :: !methods;
        go ()
    | Ident "redeemer" ->
        let m = parse_redeemer_decl st class_name in
        methods := m :: !methods;
        go ()
    | KwPart "uses:" ->
        bump st;
        uses := parse_decl_name st "trait name after uses:" :: !uses;
        go ()
    | KwPart "category:" ->
        bump st;
        (match kind_of st with StrTok _ -> bump st | _ -> ());
        go ()
    | Ident _ | Binop _ | KwPart _ ->
        let m = parse_modern_method st class_name in
        methods := m :: !methods;
        go ()
    | _ ->
        fail st "TALK-E-PARSE01"
          "expected datum, redeemer, params, a method, or ']' in class block"
  in
  go ();
  (Class { c_super = super_name; c_name = class_name; c_ivars = !ivars;
           c_uses = !uses; c_span = sp },
   List.rev !methods)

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
    | Binop "@" when is_test_annotation st ->
        skip_test_annotation st; go ()
    | Ident super_name ->
        let sp = span_of st in
        bump st;
        (match kind_of st with
        | KwPart "subclass:" -> (
            (* Modern block form when the token after the class
               name is '['; otherwise the legacy chunk header. *)
            let name_tok =
              match peek_at st 1 with Some t -> Some t.kind | None -> None
            in
            let after =
              match peek_at st 2 with Some t -> Some t.kind | None -> None
            in
            (match name_tok, after with
            | (Some (Ident _) | Some (SymTok _)), Some LBrackTok ->
                bump st;
                let class_name = parse_decl_name st "class name after subclass:" in
                expect st LBrackTok "'[' after class name";
                let (item, ms) = parse_modern_class st super_name sp class_name in
                classes :=
                  (match item with
                  | Class c -> c
                  | Protocol _ -> fail st "TALK-E-PARSE01" "internal")
                  :: !classes;
                if ms <> [] then groups := ms :: !groups;
                go ()
            | _ ->
                let item = parse_class_def st super_name sp in
                classes :=
                  (match item with
                  | Class c -> c
                  | Protocol _ -> fail st "TALK-E-PARSE01" "internal")
                  :: !classes;
                go ()))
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
