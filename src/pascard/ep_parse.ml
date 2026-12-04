(* EP-PASCARD — locked-surface parser (M1).

   Recursive descent over [Ep_lex] tokens. All state is local to one
   [parse] call (an explicit cursor); there is no global state.

   Main program grammar (M1):
     program := 'program' IDENT ';' uses? header var?
                'begin' stmt* 'end' '.' EOF
     uses    := 'uses' dotted (',' dotted)* ';'
     header  := plutus params? | params plutus
                (* ruling of 2026-10-13: after 'uses' the 'plutus' line
                   and the 'params' line stand in either order; the
                   'plutus' line is required and each line stands once *)
     plutus  := 'plutus' IDENT ';'            (* vN *)
     params  := 'params' IDENT ':' dotted ';' (IDENT ':' dotted ';')*
                (* the context parameter, then PAS-26 script parameters *)
     var     := 'var' (IDENT ':' dotted ';')+
     stmt    := IDENT ':=' expr 'as' dotted ';'   (* checked cast *)
              | 'require' '(' expr ')' ';'
              | 'accept' ';'?
     expr    := or-expr   (M1 uses paths, integers and calls; the checker
                restricts each position. M2 opens the operators.)

   Unit grammar ([parse_unit], for .pasunit files):
     unit := 'unit' IDENT ';' 'interface' 'type' typedecl+
            routinedecl* 'implementation' 'end' '.' EOF
     typedecl := IDENT '=' (record | variant | subrange | array) ';'
     record   := 'record' ('constr' INT)? (IDENT ':' typename ';')+ 'end'
     variant  := 'variant' ('case' IDENT ':' 'constr' INT payload ';')+
                'end'
     payload  := '(' ')' | '(' IDENT ':' typename [';' IDENT ':'
                typename] ')'     (* trailing ';' tolerated *)
     subrange := INT '..' INT
     array    := 'array' '[' IDENT ']' 'of' typename
     typename := dotted | INT '..' INT | 'list' 'of' typename
     routinedecl := 'function' IDENT params ':' dotted ';'
                    'primitive' IDENT '(' [IDENT [',' IDENT]] ')' ';'
   The M4 forms (constr tags, variants, lists, routines) are
   provisional: the design fixes no library text. *)

open Ep_syntax
open Ep_lex

type error = { message : string; at : span }

exception Parse_failure of error

type cursor = { tokens : token array; mutable pos : int }

let cursor_of tokens = { tokens = Array.of_list tokens; pos = 0 }

let peek c =
  if c.pos < Array.length c.tokens then c.tokens.(c.pos)
  else { kind = K_eof; span = dummy_span }

let at_end c = c.pos >= Array.length c.tokens

let fail tok message = raise (Parse_failure { message; at = tok.span })

let advance c =
  let t = peek c in
  if not (at_end c) then c.pos <- c.pos + 1;
  t

let kind_name_of t = Ep_lex.kind_name t.kind

let expect c want p =
  let t = peek c in
  if p t.kind then advance c
  else fail t (Printf.sprintf "expected %s, found %s" want (kind_name_of t))

let accept_kind c kind =
  let t = peek c in
  if t.kind = kind then (ignore (advance c); true) else false

(* --- Small readers. --- *)

let read_ident c what =
  match (peek c).kind with
  | K_ident s -> { text = s; at = (advance c).span }
  | _ -> fail (peek c) (Printf.sprintf "expected %s, found %s" what (kind_name_of (peek c)))

let read_int c what =
  match (peek c).kind with
  | K_int s -> (
      (try Z.of_string s
       with Invalid_argument _ ->
         fail (peek c) (Printf.sprintf "bad integer %s" s)),
      (advance c).span)
  | _ -> fail (peek c) (Printf.sprintf "expected %s, found %s" what (kind_name_of (peek c)))

let read_dotted c what =
  let first = read_ident c what in
  let segments = ref [ first.text ] in
  let end_span = ref first.at in
  while accept_kind c K_dot do
    let seg = read_ident c "dotted name segment" in
    segments := !segments @ [ seg.text ];
    end_span := seg.at
  done;
  {
    segments = !segments;
    at =
      span first.at.file first.at.start_p (!end_span).end_p;
  }

(* --- Expressions (parsed generally; the checker restricts). --- *)

let rec parse_expr c = parse_or c

and parse_or c =
  let start = parse_and c in
  match (peek c).kind with
  | K_or ->
      let op = advance c in
      let rhs = parse_or c in
      let span =
        span_of_pair (expr_span start) rhs
      in
      let _ = op in
      Call
        { name = { text = "or"; at = op.span }; args = [ start; rhs ]; at = span }
  | _ -> start

and parse_and c =
  let start = parse_comparison c in
  match (peek c).kind with
  | K_and ->
      let op = advance c in
      let rhs = parse_and c in
      let span = span_of_pair (expr_span start) rhs in
      let _ = op in
      Call
        { name = { text = "and"; at = op.span }; args = [ start; rhs ]; at = span }
  | _ -> start

and parse_comparison c =
  let start = parse_additive c in
  let op_name =
    match (peek c).kind with
    | K_eq -> Some "=" | K_ne -> Some "<>" | K_lt -> Some "<"
    | K_le -> Some "<=" | K_gt -> Some ">" | K_ge -> Some ">="
    | _ -> None
  in
  match op_name with
  | None -> start
  | Some text ->
      let op = advance c in
      let rhs = parse_additive c in
      let span = span_of_pair (expr_span start) rhs in
      Call
        { name = { text; at = op.span }; args = [ start; rhs ]; at = span }

and parse_additive c =
  let start = parse_unary c in
  let rec loop acc =
    let op_name =
      match (peek c).kind with
      | K_plus -> Some "+" | K_minus -> Some "-" | _ -> None
    in
    match op_name with
    | None -> acc
    | Some text ->
        let op = advance c in
        let rhs = parse_unary c in
        let span = span_of_pair (expr_span acc) rhs in
        loop
          (Call
             { name = { text; at = op.span }; args = [ acc; rhs ]; at = span })
  in
  loop start

and parse_unary c =
  match (peek c).kind with
  | K_not ->
      let op = advance c in
      let rhs = parse_unary c in
      Call
        {
          name = { text = "not"; at = op.span };
          args = [ rhs ];
          at = span op.span.file op.span.start_p (expr_end rhs);
        }
  | K_minus ->
      let op = advance c in
      let rhs = parse_unary c in
      Call
        {
          name = { text = "neg"; at = op.span };
          args = [ rhs ];
          at = span op.span.file op.span.start_p (expr_end rhs);
        }
  | _ -> parse_primary c

and parse_primary c =
  match (peek c).kind with
  | K_int _ ->
      let value, tok_span = read_int c "integer" in
      Int { value; at = tok_span }
  | K_string _ ->
      let tok = advance c in
      let value =
        match tok.kind with
        | K_string s -> s
        | _ -> failwith "ep_parse: string token lost its text"
      in
      Str { value; at = tok.span }
  | K_ident _ ->
      let root = read_ident c "expression" in
      parse_path_or_call c root
  | K_lparen ->
      ignore (advance c);
      let e = parse_expr c in
      (match (peek c).kind with
      | K_rparen -> ignore (advance c); e
      | _ -> fail (peek c) "expected ')'")
  | _ -> fail (peek c) "expected an expression"

and parse_path_or_call c root =
  match (peek c).kind with
  | K_lparen ->
      ignore (advance c);
      let args = parse_call_args c in
      let close = expect c "')'" (function K_rparen -> true | _ -> false) in
      Call
        {
          name = root;
          args;
          at = span root.at.file root.at.start_p close.span.end_p;
        }
  | _ ->
      let selectors = ref [] in
      while accept_kind c K_dot do
        selectors := !selectors @ [ read_ident c "path selector" ]
      done;
      let end_p =
        match List.rev !selectors with
        | [] -> root.at.end_p
        | last :: _ -> last.at.end_p
      in
      Path
        {
          root;
          selectors = !selectors;
          at = span root.at.file root.at.start_p end_p;
        }

and parse_call_args c =
  match (peek c).kind with
  | K_rparen -> []
  | _ ->
      let first = parse_expr c in
      let rest = ref [] in
      while accept_kind c K_comma do
        rest := !rest @ [ parse_expr c ]
      done;
      first :: !rest

and expr_span = function
  | Path p -> p.at
  | Int i -> i.at
  | Str s -> s.at
  | Call c -> c.at

and expr_end e = (expr_span e).end_p

and span_of_pair (a : span) (eb : expr) =
  span a.file a.start_p (expr_end eb)

(* --- Statements. --- *)

let rec parse_stmt ~in_routine c =
  match (peek c).kind with
  | K_accept ->
      let t = advance c in
      ignore (accept_kind c K_semi);
      Accept t.span
  | K_if ->
      let if_tok = advance c in
      let cond = parse_expr c in
      (match (peek c).kind with
      | K_then -> ignore (advance c)
      | _ -> fail (peek c) "expected 'then' after the if condition");
      let then_branch = parse_stmt ~in_routine c in
      let else_branch =
        match (peek c).kind with
        | K_else ->
            ignore (advance c);
            Some (parse_stmt ~in_routine c)
        | _ -> None
      in
      ignore (accept_kind c K_semi);
      let end_p =
        match else_branch with
        | Some s -> (stmt_end s).end_p
        | None -> (stmt_end then_branch).end_p
      in
      If
        {
          cond;
          then_branch;
          else_branch;
          at = span if_tok.span.file if_tok.span.start_p end_p;
        }
  | K_reject ->
      let t = advance c in
      ignore (accept_kind c K_semi);
      Reject t.span
  | K_case -> parse_case ~in_routine c
  | K_require ->
      let req = advance c in
      (match (peek c).kind with
      | K_lparen -> ignore (advance c)
      | _ -> fail (peek c) "expected '(' after 'require'");
      let arg = parse_expr c in
      let close =
        match (peek c).kind with
        | K_rparen -> advance c
        | _ -> fail (peek c) "expected ')' to close 'require'"
      in
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false)
          : token);
      (* M1 requires have exactly one call argument; keep the general
         parse and let the checker place the located refusal. *)
      let span = span req.span.file req.span.start_p close.span.end_p in
      (match arg with
      | Call call ->
          Require
            { name = call.name; args = call.args; at = span }
      | _ ->
          Require
            {
              name = { text = "require"; at = req.span };
              args = [ arg ];
              at = span;
            })
  | K_ident _ ->
      let target = read_ident c "statement start" in
      (match (peek c).kind with
      | K_lparen ->
          (* A call with arguments: [Name(expr, …);]. *)
          ignore (advance c);
          let args = ref [] in
          let rec rest () =
            match (peek c).kind with
            | K_rparen -> ignore (advance c)
            | _ ->
                args := !args @ [ parse_expr c ];
                (match (peek c).kind with
                | K_comma ->
                    ignore (advance c);
                    rest ()
                | K_rparen -> ignore (advance c)
                | _ -> fail (peek c) "expected ',' or ')' in the call")
          in
          rest ();
          let semi =
            expect c "';'" (function K_semi -> true | _ -> false)
          in
          CallStmt
            {
              name = target;
              args = !args;
              at = span target.at.file target.at.start_p semi.span.end_p;
            }
      | K_semi ->
          (* A zero-argument call: [Name;]. *)
          let semi = advance c in
          CallStmt
            {
              name = target;
              args = [];
              at = span target.at.file target.at.start_p semi.span.end_p;
            }
      | K_assign -> (
          ignore (advance c);
          let rhs = parse_expr c in
          match (peek c).kind with
          | K_as ->
              ignore (advance c);
              let as_type = read_dotted c "narrowed type" in
              ignore
                (expect c "';'" (function K_semi -> true | _ -> false)
                  : token);
              (match rhs with
              | Path { root; selectors = [ sel ]; _ } ->
                  Assign
                    {
                      target;
                      subject = root;
                      selector = sel;
                      as_type;
                      at =
                        span target.at.file target.at.start_p as_type.at.end_p;
                    }
              | Call { name; args = [ subject; index ]; _ }
                when String.lowercase_ascii name.text = "outputdatum" -> (
                  let output, output_at =
                    match (subject, index) with
                    | ( Path { root; selectors = [ sel ]; _ },
                        Int { value; at } )
                      when String.lowercase_ascii root.text = "ctx"
                           && String.lowercase_ascii sel.text = "txinfo" ->
                        (value, at)
                    | _ ->
                        fail (peek c)
                          "an output cast reads OutputDatum(ctx.TxInfo, \
                           <non-negative integer literal>)"
                  in
                  Assign_output
                    {
                      target;
                      output;
                      output_at;
                      as_type;
                      at =
                        span target.at.file target.at.start_p as_type.at.end_p;
                    })
              | _ ->
                  fail (peek c)
                    "a checked cast narrows one dotted projection \
                     (<subject>.<Selector> as <Module>.<Type>) or one \
                     output datum (X := OutputDatum(ctx.TxInfo, <output>) \
                     as <Module>.<Type>)")
          | _ ->
              if not in_routine then
                fail (peek c) "expected 'as' with the narrowed type"
              else
                (* A function result assignment ([F := <expr>;]); the
                   validator confines it to function bodies. *)
                let semi =
                  expect c "';'" (function K_semi -> true | _ -> false)
                in
                ResultAssign
                  {
                    target;
                    value = rhs;
                    at =
                      span target.at.file target.at.start_p semi.span.end_p;
                  })
      | _ -> fail (peek c) "expected ':=' or a call after the identifier")
  | _ ->
      fail (peek c)
        "expected a statement ('require', 'if', 'case', 'accept', \
         'reject', assignment or call)"

and stmt_end : stmt -> span = function
  | Assign a -> a.at
  | Assign_output a -> a.at
  | Require r -> r.at
  | If i -> i.at
  | Reject s -> s
  | Accept s -> s
  | Case c -> c.at
  | CallStmt c -> c.at
  | ResultAssign r -> r.at

(* Redeemer dispatch: [case ctx.Redeemer of constr <tag>: <stmts>; …
   end;] or [case ctx.Redeemer of <tag>: <stmts>; … end;] (capability
   12 integer tags, exactly two bare-int arms, no fields). Arm tags
   are plain ints here; the checker places the located refusal for
   negative or duplicate tags. *)
and parse_case ~in_routine c =
  let _ = in_routine in
  let case_tok = advance c in
  let scrutinee = parse_expr c in
  (match (peek c).kind with
  | K_of -> ignore (advance c)
  | _ -> fail (peek c) "expected 'of' after the case scrutinee");
  let arms = ref [] in
  let rec arm_body () =
    match (peek c).kind with
    | K_constr | K_int _ | K_end | K_eof -> []
    | _ ->
        let s = parse_stmt ~in_routine c in
        s :: arm_body ()
  in
  let rec arm_loop () =
    match (peek c).kind with
    | K_constr ->
        let constr_tok = advance c in
        let tag =
          match (peek c).kind with
          | K_int _ ->
              let value, _ = read_int c "constructor tag" in
              if not (Z.fits_int value) then
                fail (peek c) "constructor tag out of range"
              else Z.to_int value
          | _ -> fail (peek c) "expected a constructor tag after 'constr'"
        in
        (* Capability 10: an arm may bind its constructor fields
           positionally ([constr 0 (preimage: Bytes):] binds field 0;
           the count is the arm's exact arity). *)
        let fields =
          match (peek c).kind with
          | K_lparen -> (
              ignore (advance c);
              let one () =
                let name =
                  match (peek c).kind with
                  | K_ident s ->
                      let t = (peek c).span in
                      ignore (advance c);
                      { text = s; at = t }
                  | _ -> fail (peek c) "expected a field name"
                in
                (match (peek c).kind with
                | K_colon -> ignore (advance c)
                | _ -> fail (peek c) "expected ':' after the field name");
                let ty =
                  match (peek c).kind with
                  | K_ident s ->
                      let t = (peek c).span in
                      ignore (advance c);
                      { text = s; at = t }
                  | _ -> fail (peek c) "expected a field type (Bytes, Integer)"
                in
                (name, ty)
              in
              let rec loop acc =
                let f = one () in
                match (peek c).kind with
                | K_comma ->
                    ignore (advance c);
                    loop (f :: acc)
                | K_rparen ->
                    ignore (advance c);
                    List.rev (f :: acc)
                | _ -> fail (peek c) "expected ',' or ')' in the field list"
              in
              loop [])
          | _ -> []
        in
        (match (peek c).kind with
        | K_colon -> ignore (advance c)
        | _ -> fail (peek c) "expected ':' after the constr tag");
        let body = arm_body () in
        let at =
          span constr_tok.span.file constr_tok.span.start_p
            (match List.rev body with
            | [] -> (peek c).span.end_p
            | last :: _ -> (stmt_end last).end_p)
        in
        arms := !arms @ [ { arm_tag = tag; arm_kind = ConstrArm; arm_fields = fields; arm_body = body; at } ];
        arm_loop ()
    | K_int _ ->
        let tag_tok_span = (peek c).span in
        let value, _ = read_int c "integer tag" in
        if not (Z.fits_int value) then
          fail (peek c) "integer tag out of range"
        else
          let tag = Z.to_int value in
          (match (peek c).kind with
          | K_lparen ->
              fail (peek c) "integer-tag arms bind no fields"
          | _ -> ());
          (match (peek c).kind with
          | K_colon -> ignore (advance c)
          | _ -> fail (peek c) "expected ':' after the integer tag");
          let body = arm_body () in
          let at =
            span tag_tok_span.file tag_tok_span.start_p
              (match List.rev body with
              | [] -> (peek c).span.end_p
              | last :: _ -> (stmt_end last).end_p)
          in
          arms := !arms @ [ { arm_tag = tag; arm_kind = IntArm; arm_fields = []; arm_body = body; at } ];
          arm_loop ()
    | _ -> ()
  in
  arm_loop ();
  if !arms = [] then fail (peek c) "a case needs at least one arm";
  let end_tok = expect c "'end' to close 'case'" (function K_end -> true | _ -> false) in
  ignore (accept_kind c K_semi);
  Case
    {
      scrutinee;
      arms = !arms;
      at = span case_tok.span.file case_tok.span.start_p end_tok.span.end_p;
    }

(* --- Headers. --- *)

let parse_uses c =
  match (peek c).kind with
  | K_uses ->
      ignore (advance c);
      let first = read_dotted c "unit name" in
      let rest = ref [] in
      while accept_kind c K_comma do
        rest := !rest @ [ read_dotted c "unit name" ]
      done;
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false)
          : token);
      List.map
        (fun (d : dotted) ->
          {
            text = String.concat "." d.segments;
            at = d.at;
          })
        (first :: !rest)
  | _ -> []

let parse_plutus c =
  match (peek c).kind with
  | K_plutus ->
      let kw = advance c in
      let ver =
        match (peek c).kind with
        | K_ident s -> (s, (advance c).span)
        | _ -> fail (peek c) "expected a plutus version such as 'v3'"
      in
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false)
          : token);
      let major =
        let text, vspan = ver in
        let fail_ver () =
          raise
            (Parse_failure
               {
                 message =
                   Printf.sprintf
                     "expected a plutus version such as 'v3', found '%s'"
                     text;
                 at = vspan;
               })
        in
        if String.length text < 2 then fail_ver ()
        else if text.[0] <> 'v' && text.[0] <> 'V' then fail_ver ()
        else
          match int_of_string_opt (String.sub text 1 (String.length text - 1)) with
          | Some n -> n
          | None -> fail_ver ()
      in
      (major, span kw.span.file kw.span.start_p (peek c).span.start_p)
  | _ -> fail (peek c) "expected 'plutus vN;'"

(* The params line: the context parameter, then PAS-26 script
   parameters ([name: Type;], each with its own ';'). A script parameter
   starts with an identifier; every section keyword that may follow the
   line is a keyword token, so the loop ends there. *)
let parse_params c =
  match (peek c).kind with
  | K_params ->
      ignore (advance c);
      let name = read_ident c "context parameter name" in
      (match (peek c).kind with
      | K_colon -> ignore (advance c)
      | _ -> fail (peek c) "expected ':' after the parameter name");
      let typ = read_dotted c "parameter type" in
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false)
          : token);
      let rec script_params acc =
        match (peek c).kind with
        | K_ident _ ->
            let sp_name = read_ident c "script parameter name" in
            (match (peek c).kind with
            | K_colon -> ignore (advance c)
            | _ ->
                fail (peek c)
                  (Printf.sprintf
                     "expected ':' after the script parameter '%s', found %s"
                     sp_name.text (kind_name_of (peek c))));
            let sp_type = read_dotted c "script parameter type" in
            let semi =
              expect c "';' after the script parameter type"
                (function K_semi -> true | _ -> false)
            in
            let sp_at = span sp_name.at.file sp_name.at.start_p semi.span.end_p in
            script_params ({ sp_name; sp_type; sp_at } :: acc)
        | _ -> List.rev acc
      in
      Some ((name, typ), script_params [])
  | _ -> None

(* --- Program. --- *)

(* --- LD-P2 type declarations (shared by unit sources and the
   in-file type section). --- *)

let rec typename_end = function
  | Nominal d -> d.at.end_p
  | Inline_subrange s -> s.at.end_p
  | T_array a -> a.at.end_p
  | T_list l -> l.at.end_p

and parse_typename c =
  match (peek c).kind with
  | K_int _ ->
      let lower, lower_span = read_int c "subrange bound" in
      (match (peek c).kind with
      | K_dotdot -> ignore (advance c)
      | _ -> fail (peek c) "expected '..' in the subrange");
      let upper, upper_span = read_int c "subrange bound" in
      Inline_subrange
        {
          lower;
          upper;
          at = span lower_span.file lower_span.start_p upper_span.end_p;
        }
  | K_ident _ -> Nominal (read_dotted c "type name")
  | K_array -> parse_array_typename c
  | K_list -> parse_list_typename c
  | _ -> fail (peek c) "expected a type name"

and parse_list_typename c =
  let list_tok = advance c in
  (match (peek c).kind with
  | K_of -> ignore (advance c)
  | _ -> fail (peek c) "expected 'of' after 'list'");
  let element = parse_typename c in
  T_list
    {
      element;
      at = span list_tok.span.file list_tok.span.start_p (typename_end element);
    }

and parse_array_typename c =
  let array_tok = advance c in
  (match (peek c).kind with
  | K_lbracket -> ignore (advance c)
  | _ -> fail (peek c) "expected '[' after 'array'");
  let index_type = read_ident c "array index type" in
  (match (peek c).kind with
  | K_rbracket -> ignore (advance c)
  | _ -> fail (peek c) "expected ']' after the array index type");
  (match (peek c).kind with
  | K_of -> ignore (advance c)
  | _ -> fail (peek c) "expected 'of' after the array index");
  let element = parse_typename c in
  T_array
    {
      index = index_type;
      element;
      at =
        span array_tok.span.file array_tok.span.start_p (typename_end element);
    }

and parse_constr_tag c what =
  (match (peek c).kind with
  | K_constr -> ignore (advance c)
  | _ -> fail (peek c) ("expected 'constr' " ^ what));
  match (peek c).kind with
  | K_int _ ->
      let value, at = read_int c "constructor tag" in
      if not (Z.fits_int value) then
        raise
          (Parse_failure
             { message = "constructor tag out of range"; at });
      Z.to_int value
  | _ -> fail (peek c) "expected a constructor tag after 'constr'"

and parse_optional_constr c =
  match (peek c).kind with
  | K_constr -> parse_constr_tag c "after 'record'"
  | _ -> 0

and parse_required_constr c = parse_constr_tag c "after the case name"

and parse_ctor_payload c =
  (match (peek c).kind with
  | K_lparen -> ignore (advance c)
  | _ -> fail (peek c) "expected '(' with the case payload");
  let fields = ref [] in
  let rec loop () =
    match (peek c).kind with
    | K_rparen -> ()
    | K_ident _ ->
        let fname = read_ident c "payload field name" in
        (match (peek c).kind with
        | K_colon -> ignore (advance c)
        | _ -> fail (peek c) "expected ':' after the payload field name");
        let ftype = parse_typename c in
        fields := !fields @ [ (fname, ftype) ];
        (match (peek c).kind with
        | K_semi ->
            ignore (advance c);
            loop ()
        | K_rparen -> ()
        | _ -> fail (peek c) "expected ';' or ')' in the case payload")
    | _ -> fail (peek c) "expected a payload field or ')'"
  in
  loop ();
  ignore (advance c);
  !fields

(* The one-line spelling [type X record f:T g:U] (no [=], no [end]) is
   retired. Refuse it at the [type] keyword and name the replacement. *)
and refuse_retired_record c (type_tok : token) =
  let after_name =
    if c.pos + 1 < Array.length c.tokens then Some c.tokens.(c.pos + 1).kind
    else None
  in
  match after_name with
  | Some K_record ->
      fail type_tok
        "the one-line record spelling 'type X record f:T …' is retired; \
         write a Pascal record 'type X = record f: T; … end;' in the \
         program, or declare the record in a unit"
  | _ -> ()

and parse_type_decl c =
  let name = read_ident c "type name" in
  (match (peek c).kind with
  | K_eq -> ignore (advance c)
  | _ -> fail (peek c) "expected '=' after the type name");
  match (peek c).kind with
  | K_record ->
      ignore (advance c);
      let constr_tag = parse_optional_constr c in
      let fields = ref [] in
      let rec loop () =
        match (peek c).kind with
        | K_end -> ()
        | K_ident _ ->
            let fname = read_ident c "field name" in
            (match (peek c).kind with
            | K_colon -> ignore (advance c)
            | _ -> fail (peek c) "expected ':' after the field name");
            let ftype = parse_typename c in
            ignore
              (expect c "';'" (function K_semi -> true | _ -> false)
                : token);
            fields := !fields @ [ (fname, ftype) ];
            loop ()
        | _ -> fail (peek c) "expected a field declaration or 'end'"
      in
      loop ();
      ignore (advance c);
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false) : token);
      Record { name; constr_tag; fields = !fields }
  | K_variant ->
      ignore (advance c);
      let cases = ref [] in
      let rec loop () =
        match (peek c).kind with
        | K_end -> ()
        | K_case ->
            let case_tok = advance c in
            let case_name = read_ident c "case name" in
            (match (peek c).kind with
            | K_colon -> ignore (advance c)
            | _ -> fail (peek c) "expected ':' after the case name");
            let constr_tag = parse_required_constr c in
            let payload = parse_ctor_payload c in
            let semi =
              expect c "';'" (function K_semi -> true | _ -> false)
            in
            cases :=
              !cases
              @ [
                  {
                    case_name;
                    constr_tag;
                    payload;
                    at =
                      span case_tok.span.file case_tok.span.start_p
                        semi.span.end_p;
                  };
                ];
            loop ()
        | _ -> fail (peek c) "expected a case or 'end'"
      in
      loop ();
      let end_tok = advance c in
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false) : token);
      Variant
        {
          name;
          cases = !cases;
          at = span name.at.file name.at.start_p end_tok.span.end_p;
        }
  | K_int _ ->
      let lower, lower_span = read_int c "subrange bound" in
      (match (peek c).kind with
      | K_dotdot -> ignore (advance c)
      | _ -> fail (peek c) "expected '..' in the subrange");
      let upper, upper_span = read_int c "subrange bound" in
      ignore
        (expect c "';'" (function K_semi -> true | _ -> false) : token);
      Subrange
        {
          name;
          lower;
          upper;
          at = span lower_span.file lower_span.start_p upper_span.end_p;
        }
  | K_array ->
      ignore (advance c);
      (match (peek c).kind with
      | K_lbracket -> ignore (advance c)
      | _ -> fail (peek c) "expected '[' after 'array'");
      let index_type = read_ident c "array index type" in
      (match (peek c).kind with
      | K_rbracket -> ignore (advance c)
      | _ -> fail (peek c) "expected ']' after the array index type");
      (match (peek c).kind with
      | K_of -> ignore (advance c)
      | _ -> fail (peek c) "expected 'of' after the array index");
      let element_type = parse_typename c in
      let semi =
        expect c "';'" (function K_semi -> true | _ -> false)
      in
      Array
        {
          name;
          index_type;
          element_type;
          at =
            span name.at.file name.at.start_p semi.span.end_p;
        }
  | _ -> fail (peek c) "expected 'record', 'variant', a subrange or 'array'"
(* --- Program const/type sections (M2). --- *)

let hex_bytes (s : string) : string option =
  let n = String.length s in
  if n <> 56 then None
  else
    let value c =
      match c with
      | '0' .. '9' -> Some (Char.code c - Char.code '0')
      | 'a' .. 'f' -> Some (Char.code c - Char.code 'a' + 10)
      | 'A' .. 'F' -> Some (Char.code c - Char.code 'A' + 10)
      | _ -> None
    in
    let bytes = Bytes.create 28 in
    let rec go i =
      if i = 28 then Some (Bytes.to_string bytes)
      else
        match (value s.[2 * i], value s.[(2 * i) + 1]) with
        | Some hi, Some lo ->
            Bytes.set bytes i (Char.chr ((hi lsl 4) + lo));
            go (i + 1)
        | _ -> None
    in
    go 0

let parse_const_value c : const_value =
  match (peek c).kind with
  | K_int _ ->
      let value, at = read_int c "constant value" in
      C_int { value; at }
  | K_minus -> (
      let minus = advance c in
      match (peek c).kind with
      | K_int _ ->
          let value, int_at = read_int c "constant value" in
          C_int
            {
              value = Z.neg value;
              at = span minus.span.file minus.span.start_p int_at.end_p;
            }
      | _ -> fail (peek c) "expected an integer after '-'")
  | K_ident _ ->
      let name = read_ident c "constructor name" in
      (match (peek c).kind with
      | K_lparen -> ignore (advance c)
      | _ ->
          fail (peek c)
            "expected PaymentKeyHash('<56 hex digits>') as the constant value");
      let hex, hex_at =
        match (peek c).kind with
        | K_string s -> (s, (advance c).span)
        | _ -> fail (peek c) "expected a quoted hex string"
      in
      (match (peek c).kind with
      | K_rparen -> ignore (advance c)
      | _ -> fail (peek c) "expected ')' after the hex string");
      if not (String.equal (String.lowercase_ascii name.text) "paymentkeyhash")
      then
        fail (peek c)
          (Printf.sprintf
             "unknown identity constructor '%s': the locked surface knows \
              PaymentKeyHash('<56 hex digits>')"
             name.text)
      else (
        match hex_bytes hex with
        | None ->
            raise
              (Parse_failure
                 {
                   message =
                     "PaymentKeyHash needs exactly 56 hexadecimal digits";
                   at = hex_at;
                 })
        | Some bytes -> C_pkh { bytes; at = hex_at })
  | _ ->
      fail (peek c)
        "expected a constant value (an integer or \
         PaymentKeyHash('<56 hex digits>'))"

let parse_const_decl c : const_decl =
  let name = read_ident c "constant name" in
  (match (peek c).kind with
  | K_colon -> ignore (advance c)
  | _ -> fail (peek c) "expected ':' after the constant name");
  let typ = read_dotted c "constant type" in
  (match (peek c).kind with
  | K_eq -> ignore (advance c)
  | _ -> fail (peek c) "expected '=' after the constant type");
  let value = parse_const_value c in
  let semi = expect c "';'" (function K_semi -> true | _ -> false) in
  {
    const_name = name;
    const_type = typ;
    const_value = value;
    at = span name.at.file name.at.start_p semi.span.end_p;
  }

let parse_program_sections c =
  let consts = ref [] in
  let types = ref [] in
  let vars = ref [] in
  let seen_const = ref false in
  let seen_type = ref false in
  let seen_var = ref false in
  let rec loop () =
    match (peek c).kind with
    | K_const ->
        if !seen_const then fail (peek c) "duplicate 'const' section";
        seen_const := true;
        ignore (advance c);
        let rec decls () =
          match (peek c).kind with
          | K_ident _ ->
              consts := !consts @ [ parse_const_decl c ];
              decls ()
          | _ -> ()
        in
        decls ();
        loop ()
    | K_type ->
        if !seen_type then fail (peek c) "duplicate 'type' section";
        seen_type := true;
        let type_tok = peek c in
        ignore (advance c);
        let rec decls () =
          match (peek c).kind with
          | K_ident _ ->
              refuse_retired_record c type_tok;
              types := !types @ [ parse_type_decl c ];
              decls ()
          | _ -> ()
        in
        decls ();
        loop ()
    | K_var ->
        if !seen_var then fail (peek c) "duplicate 'var' section";
        seen_var := true;
        ignore (advance c);
        let rec decls () =
          match (peek c).kind with
          | K_ident _ ->
              let name = read_ident c "variable name" in
              (match (peek c).kind with
              | K_colon -> ignore (advance c)
              | _ -> fail (peek c) "expected ':' after the variable name");
              let typ = read_dotted c "variable type" in
              ignore
                (expect c "';'" (function K_semi -> true | _ -> false)
                  : token);
              vars := !vars @ [ { var_name = name; var_type = typ } ];
              decls ()
          | _ -> ()
        in
        decls ();
        loop ()
    | _ -> ()
  in
  loop ();
  (!consts, !types, !vars)

(* --- M3 routines. --- *)

(* One [(name: Type; …)] list; each parameter names its type (the grouped
   Pascal shorthand is refused). *)
let parse_routine_params c =
  match (peek c).kind with
  | K_lparen ->
      ignore (advance c);
      let params = ref [] in
      let rec rest () =
        match (peek c).kind with
        | K_rparen -> ignore (advance c)
        | K_ident _ ->
            let name = read_ident c "parameter name" in
            (match (peek c).kind with
            | K_colon -> ignore (advance c)
            | _ -> fail (peek c) "expected ':' after the parameter name");
            let typ = read_dotted c "parameter type" in
            params := !params @ [ (name, typ) ];
            (match (peek c).kind with
            | K_semi | K_comma ->
                ignore (advance c);
                rest ()
            | K_rparen -> ignore (advance c)
            | _ -> fail (peek c) "expected ';' or ')' after the parameter")
        | _ -> fail (peek c) "expected a parameter or ')'"
      in
      rest ();
      !params
  | _ -> []

let parse_routine c =
  let kw = advance c in
  let is_function =
    match kw.kind with
    | K_function -> true
    | K_procedure -> false
    | _ -> fail kw "expected 'function' or 'procedure'"
  in
  let name = read_ident c "routine name" in
  let params = parse_routine_params c in
  let return_type =
    if is_function then
      match (peek c).kind with
      | K_colon ->
          ignore (advance c);
          read_dotted c "return type"
      | _ -> fail (peek c) "expected ':' with the return type"
    else { segments = []; at = name.at }
  in
  ignore
    (expect c "';'" (function K_semi -> true | _ -> false) : token);
  (match (peek c).kind with
  | K_begin -> ignore (advance c)
  | _ -> fail (peek c) "expected 'begin' for the routine body");
  let stmts = ref [] in
  let rec body () =
    match (peek c).kind with
    | K_end | K_eof -> ()
    | _ ->
        stmts := !stmts @ [ parse_stmt ~in_routine:true c ];
        body ()
  in
  body ();
  let end_tok = expect c "'end'" (function K_end -> true | _ -> false) in
  ignore
    (expect c "';'" (function K_semi -> true | _ -> false) : token);
  let at = span kw.span.file kw.span.start_p end_tok.span.end_p in
  if is_function then
    Function { name; params; return_type; body = !stmts; at }
  else Procedure { name; params; body = !stmts; at }

let parse_routines c =
  let routines = ref [] in
  let rec loop () =
    match (peek c).kind with
    | K_procedure | K_function ->
        routines := !routines @ [ parse_routine c ];
        loop ()
    | _ -> ()
  in
  loop ();
  !routines

let parse_program_tokens ~file:_ ~checks (tokens : token list) :
    (program, error) result =
  let c = cursor_of tokens in
  try
    let prog_tok =
      expect c "'program'" (function K_program -> true | _ -> false)
    in
    let name = read_ident c "program name" in
    ignore
      (expect c "';'" (function K_semi -> true | _ -> false) : token);
    let uses = parse_uses c in
    let (plutus_major, plutus_span), params, script_params =
      match (peek c).kind with
      | K_params -> (
          (* params first, then the required plutus line *)
          match parse_params c with
          | Some (p, sps) -> (parse_plutus c, Some p, sps)
          | None -> fail (peek c) "expected 'plutus vN;'")
      | _ ->
          let pl = parse_plutus c in
          (match parse_params c with
          | Some (p, sps) -> (pl, Some p, sps)
          | None -> (pl, None, []))
    in
    let consts, types, vars = parse_program_sections c in
    let routines = parse_routines c in
    (match (peek c).kind with
    | K_begin -> ignore (advance c)
    (* Header lines out of place: say what is wrong. *)
    | K_plutus ->
        fail (peek c)
          "expected 'begin': the 'plutus' line stands once, and this is a \
           second one"
    | K_params ->
        fail (peek c)
          "expected 'begin': all parameters go on one 'params' line, and \
           this is a second one"
    | K_uses ->
        fail (peek c)
          "expected 'begin': 'uses' stands before 'plutus' and 'params'"
    | _ -> fail (peek c) "expected 'begin'");
    let stmts = ref [] in
    let rec body () =
      match (peek c).kind with
      | K_end | K_eof -> ()
      | _ ->
          stmts := !stmts @ [ parse_stmt ~in_routine:false c ];
          body ()
    in
    body ();
    let end_tok =
      expect c "'end'" (function K_end -> true | _ -> false)
    in
    ignore
      (expect c "'.'" (function K_dot -> true | _ -> false) : token);
    ignore
      (expect c "end of input" (function K_eof -> true | _ -> false)
        : token);
    Ok
      {
        name;
        uses;
        plutus_major;
        plutus_span;
        params;
        script_params;
        consts;
        types;
        vars;
        routines;
        body = !stmts;
        checks;
        at =
          span prog_tok.span.file prog_tok.span.start_p end_tok.span.end_p;
      }
  with Parse_failure err -> Error err

let parse_program ~file (src : string) : (program, error) result =
  match Ep_lex.compiler_switches ~file src with
  | Error lex -> Error { message = lex.message; at = lex.at }
  | Ok checks -> (
      match Ep_lex.tokenize ~file src with
      | Error lex -> Error { message = lex.message; at = lex.at }
      | Ok tokens -> parse_program_tokens ~checks ~file tokens)


let rec parse_unit ~file (src : string) : (unit_source, error) result =
  match Ep_lex.tokenize ~file src with
  | Error lex -> Error { message = lex.message; at = lex.at }
  | Ok tokens -> (
      let c = cursor_of tokens in
      try
        let unit_tok =
          expect c "'unit'" (function K_unit -> true | _ -> false)
        in
        let unit_name = read_ident c "unit name" in
        ignore
          (expect c "';'" (function K_semi -> true | _ -> false)
            : token);
        ignore
          (expect c "'interface'"
             (function K_interface -> true | _ -> false)
            : token);
        ignore
          (expect c "'type'" (function K_type -> true | _ -> false)
            : token);
        let decls = ref [] in
        let rec loop () =
          match (peek c).kind with
          | K_implementation | K_eof | K_function -> ()
          | K_procedure ->
              fail (peek c) "a unit declares functions, not procedures"
          | K_ident _ ->
              decls := !decls @ [ parse_type_decl c ];
              loop ()
          | _ -> fail (peek c) "expected a type declaration"
        in
        loop ();
        let routines = parse_unit_routines c in
        ignore
          (expect c "'implementation'"
             (function K_implementation -> true | _ -> false)
            : token);
        let end_tok =
          expect c "'end'" (function K_end -> true | _ -> false)
        in
        ignore
          (expect c "'.'" (function K_dot -> true | _ -> false)
            : token);
        ignore
          (expect c "end of input"
             (function K_eof -> true | _ -> false)
            : token);
        Ok
          {
            unit_name;
            type_decls = !decls;
            routines;
            at =
              span unit_tok.span.file unit_tok.span.start_p end_tok.span.end_p;
          }
      with Parse_failure err -> Error err)

(* M4 provisional unit routines: signatures with primitive linkage,
   between the type section and 'implementation'. *)
and parse_unit_routines c =
  let routines = ref [] in
  let rec loop () =
    match (peek c).kind with
    | K_function ->
        routines := !routines @ [ parse_unit_routine c ];
        loop ()
    | K_implementation | K_eof -> ()
    | _ -> fail (peek c) "expected a function declaration"
  in
  loop ();
  !routines

and parse_unit_routine c =
  let kw = expect c "'function'" (function K_function -> true | _ -> false) in
  let name = read_ident c "routine name" in
  let params = parse_routine_params c in
  (match (peek c).kind with
  | K_colon -> ignore (advance c)
  | _ -> fail (peek c) "expected ':' with the return type");
  let return_type = read_dotted c "return type" in
  ignore
    (expect c "';'" (function K_semi -> true | _ -> false) : token);
  (match (peek c).kind with
  | K_primitive -> ignore (advance c)
  | _ -> fail (peek c) "expected 'primitive' with the prim linkage");
  let prim_name = read_ident c "primitive name" in
  (match (peek c).kind with
  | K_lparen -> ignore (advance c)
  | _ -> fail (peek c) "expected '(' with the linkage arguments");
  let args = ref [] in
  let rec rest () =
    match (peek c).kind with
    | K_rparen -> ignore (advance c)
    | K_ident _ ->
        args := !args @ [ read_ident c "linkage argument" ];
        (match (peek c).kind with
        | K_comma ->
            ignore (advance c);
            rest ()
        | K_rparen -> ignore (advance c)
        | _ -> fail (peek c) "expected ',' or ')' in the linkage")
    | _ -> fail (peek c) "expected a linkage argument or ')'"
  in
  rest ();
  let semi = expect c "';'" (function K_semi -> true | _ -> false) in
  {
    routine_name = name;
    routine_params = params;
    routine_return = return_type;
    prim_name;
    prim_args = !args;
    at = span kw.span.file kw.span.start_p semi.span.end_p;
  }
