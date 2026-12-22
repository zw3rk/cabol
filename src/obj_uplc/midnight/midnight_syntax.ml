(** Obj-uplC Midnight ZKIR surface:
    [@target(midnight-zkir-v1)]
    [@ledger Bool enabled = false;]
    [@argument Bool flag;]
    [- (void)counter { require(flag); [self write:enabled value:flag]; return; }] *)
type span = Cabol_midnight.Checked_input.span

type expression =
  | Boolean of bool * span
  | Integer of string * span
  | Reference of string * span
  | Not of expression * span
  | And of expression * expression * span
  | Or of expression * expression * span
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span
  | Other of span

type declaration = {
  name : string;
  value_type : string;
  initial_value : bool option;
  initial_nonbool : bool;
  span : span;
}

type statement =
  | Require of expression * span
  | Write of { target : string; value : expression; span : span }
  | Return_unit of span

type program = {
  name : string;
  target : string;
  circuit : string;
  ledger : declaration;
  parameter : declaration;
  body : statement list;
  span : span;
}

type diagnostic = Cabol_midnight.Checked_input.diagnostic

exception Parse_failure of diagnostic

let mk_span filename line_start col_start line_end col_end =
  {
    Cabol_midnight.Checked_input.filename;
    line_start;
    col_start;
    line_end;
    col_end;
  }

type tok_kind =
  | Ident of string
  | Number of string
  | Str of string
  | Punct of string
  | Eof

type tok = { kind : tok_kind; span : span }

let tokenize ~filename source =
  let n = String.length source in
  let i = ref 0 and line = ref 1 and col = ref 0 in
  let acc = ref [] in
  let peek_at k = if !i + k < n then Some source.[!i + k] else None in
  let cur_span l1 c1 = mk_span filename l1 c1 !line !col in
  let fail_diag code msg span =
    raise
      (Parse_failure
         { Cabol_midnight.Checked_input.code; message = msg; span })
  in
  let advance () =
    if !i < n then (
      let c = source.[!i] in
      incr i;
      if c = '\n' then (incr line; col := 0) else incr col)
  in
  let is_alpha c =
    (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c = '_'
  in
  let is_alnum c = is_alpha c || (c >= '0' && c <= '9') in
  let is_digit c = c >= '0' && c <= '9' in
  let rec loop () =
    match peek_at 0 with
    | None ->
        let sp = cur_span !line !col in
        List.rev ({ kind = Eof; span = sp } :: !acc)
    | Some (' ' | '\t' | '\r' | '\n') -> advance (); loop ()
    | Some '/' when peek_at 1 = Some '/' ->
        while !i < n && source.[!i] <> '\n' do
          advance ()
        done;
        loop ()
    | Some '/' when peek_at 1 = Some '*' ->
        advance (); advance ();
        let rec body () =
          match peek_at 0, peek_at 1 with
          | Some '*', Some '/' -> advance (); advance ()
          | Some _, _ -> advance (); body ()
          | None, _ ->
              fail_diag "OU-MIDNIGHT-LEX" "unterminated block comment"
                (cur_span !line !col)
        in
        body (); loop ()
    | Some c when is_alpha c ->
        let l1 = !line and c1 = !col in
        let buf = Buffer.create 16 in
        while !i < n && is_alnum source.[!i] do
          Buffer.add_char buf source.[!i]; advance ()
        done;
        let sp = cur_span l1 c1 in
        acc := { kind = Ident (Buffer.contents buf); span = sp } :: !acc;
        loop ()
    | Some c when is_digit c ->
        let l1 = !line and c1 = !col in
        let buf = Buffer.create 16 in
        while !i < n && is_digit source.[!i] do
          Buffer.add_char buf source.[!i]; advance ()
        done;
        let sp = cur_span l1 c1 in
        acc := { kind = Number (Buffer.contents buf); span = sp } :: !acc;
        loop ()
    | Some '"' ->
        let l1 = !line and c1 = !col in
        advance ();
        let buf = Buffer.create 16 in
        let rec body () =
          match peek_at 0 with
          | None ->
              fail_diag "OU-MIDNIGHT-LEX" "unterminated string"
                (cur_span l1 c1)
          | Some '"' -> advance ()
          | Some '\\' -> (
              advance ();
              match peek_at 0 with
              | Some ch -> Buffer.add_char buf ch; advance (); body ()
              | None ->
                  fail_diag "OU-MIDNIGHT-LEX" "unterminated string"
                    (cur_span l1 c1))
          | Some ch -> Buffer.add_char buf ch; advance (); body ()
        in
        body ();
        let sp = cur_span l1 c1 in
        acc := { kind = Str (Buffer.contents buf); span = sp } :: !acc;
        loop ()
    | Some c ->
        let l1 = !line and c1 = !col in
        let two =
          match peek_at 1 with
          | Some c2 ->
              let s = Bytes.make 2 c in
              Bytes.set s 1 c2;
              Bytes.to_string s
          | None -> String.make 1 c
        in
        let sp = cur_span l1 c1 in
        if List.mem two [ "=="; "!="; "&&"; "||" ] then begin
          advance (); advance ();
          acc := { kind = Punct two; span = sp } :: !acc;
          loop ()
        end else if
          List.mem c
            [
              '('; ')'; '{'; '}'; '['; ']'; ';'; ','; ':'; '='; '<'; '>';
              '!'; '-'; '+'; '*'; '/'; '%'; '@'; '#';
            ]
        then begin
          advance ();
          acc := { kind = Punct (String.make 1 c); span = sp } :: !acc;
          loop ()
        end else
          fail_diag "OU-MIDNIGHT-LEX"
            (Printf.sprintf "unexpected character %S" (String.make 1 c))
            (cur_span l1 c1)
  in
  loop ()

type parser = {
  toks : tok array;
  idx : int ref;
  filename : string;
}

let peek p =
  if !(p.idx) < Array.length p.toks then p.toks.(!(p.idx))
  else
    let sp = mk_span p.filename 1 0 1 0 in
    { kind = Eof; span = sp }

let bump p = incr p.idx

let fail_at span msg =
  raise
    (Parse_failure
       {
         Cabol_midnight.Checked_input.code = "OU-MIDNIGHT-PARSE";
         message = msg;
         span;
       })

let is_punct p s =
  match (peek p).kind with Punct s' -> String.equal s s' | _ -> false

let is_ident p s =
  match (peek p).kind with Ident s' -> String.equal s s' | _ -> false

let eat_punct p s = if is_punct p s then (bump p; true) else false
let eat_ident p s = if is_ident p s then (bump p; true) else false

let expect_punct p s =
  if eat_punct p s then ()
  else fail_at (peek p).span (Printf.sprintf "expected '%s'" s)

let expect_ident p =
  match (peek p).kind with
  | Ident name -> bump p; (name, (peek p).span)
  | _ -> fail_at (peek p).span "expected identifier"

let rec parse_expr p = parse_or p

and parse_or p =
  let lhs = parse_and p in
  let rec go lhs =
    if eat_punct p "||" then
      let sp = (peek p).span in
      let rhs = parse_and p in
      go (Or (lhs, rhs, sp))
    else lhs
  in
  go lhs

and parse_and p =
  let lhs = parse_eq p in
  let rec go lhs =
    if eat_punct p "&&" then
      let sp = (peek p).span in
      let rhs = parse_eq p in
      go (And (lhs, rhs, sp))
    else lhs
  in
  go lhs

and parse_eq p =
  let lhs = parse_unary p in
  let rec go lhs =
    if eat_punct p "==" then
      let sp = (peek p).span in
      let rhs = parse_unary p in
      go (Equal (lhs, rhs, sp))
    else if eat_punct p "!=" then
      let sp = (peek p).span in
      let rhs = parse_unary p in
      go (Not_equal (lhs, rhs, sp))
    else lhs
  in
  go lhs

and parse_unary p =
  let sp = (peek p).span in
  if eat_punct p "!" then Not (parse_unary p, sp)
  else if eat_punct p "-" then (
    bump p;
    ignore sp;
    Other sp)
  else parse_atom p

and parse_atom p =
  let tk = peek p in
  match tk.kind with
  | Ident "true" -> bump p; Boolean (true, tk.span)
  | Ident "false" -> bump p; Boolean (false, tk.span)
  | Ident name -> bump p; Reference (name, tk.span)
  | Number n -> bump p; Integer (n, tk.span)
  | Str _ -> bump p; Other tk.span
  | Punct "(" ->
      bump p;
      let e = parse_expr p in
      expect_punct p ")";
      e
  | Punct "[" ->
      (* message send as an expression is outside the Boolean subset *)
      bump p;
      let rec skip depth =
        if depth <= 0 then ()
        else begin
          match (peek p).kind with
          | Punct "[" -> bump p; skip (depth + 1)
          | Punct "]" -> bump p; skip (depth - 1)
          | Eof -> ()
          | _ -> bump p; skip depth
        end
      in
      skip 1;
      Other tk.span
  | _ -> fail_at tk.span "expected a Boolean expression"

let reference_name = function
  | Reference (name, _) -> Some name
  | _ -> None

let parse_statements p =
  let rec go acc =
    if eat_punct p "}" then List.rev acc
    else
      match (peek p).kind with
      | Eof -> fail_at (peek p).span "unterminated circuit body"
      | Ident "require" ->
          let sp = (peek p).span in
          bump p; expect_punct p "(";
          let e = parse_expr p in
          expect_punct p ")"; expect_punct p ";";
          go (Require (e, sp) :: acc)
      | Ident "return" ->
          let sp = (peek p).span in
          bump p;
          if not (is_punct p ";") then ignore (parse_expr p);
          expect_punct p ";";
          go (Return_unit sp :: acc)
      | Ident "write" ->
          let sp = (peek p).span in
          bump p; expect_punct p "(";
          let target_e = parse_expr p in
          expect_punct p ",";
          let value_e = parse_expr p in
          expect_punct p ")"; expect_punct p ";";
          (match reference_name target_e with
           | Some target -> go (Write { target; value = value_e; span = sp } :: acc)
           | None -> fail_at sp "write target must be the ledger cell name")
      | Punct "[" -> (
          let sp = (peek p).span in
          bump p;
          let (_recv, _rsp) = expect_ident p in
          if is_ident p "write" then begin
            bump p; expect_punct p ":";
            let target_e = parse_expr p in
            if not (eat_ident p "value") then
              fail_at (peek p).span "expected 'value:' in write message";
            expect_punct p ":";
            let value_e = parse_expr p in
            expect_punct p "]"; expect_punct p ";";
            match reference_name target_e with
            | Some target ->
                go (Write { target; value = value_e; span = sp } :: acc)
            | None -> fail_at sp "write target must be the ledger cell name"
          end else begin
            (* other message sends: consume to ']' then ';' *)
            let rec skip () =
              if eat_punct p "]" then ()
              else if (peek p).kind = Eof then
                fail_at (peek p).span "unterminated message send"
              else begin
                bump p;
                skip ()
              end
            in
            skip ();
            expect_punct p ";";
            go acc
          end)
      | _ ->
          let sp = (peek p).span in
          fail_at sp "expected require(...), [self write:value:], or return; in circuit"
  in
  go []

let parse ~filename source =
  try
    let toks = tokenize ~filename source in
    let p = { toks = Array.of_list toks; idx = ref 0; filename } in
    let prog_span =
      match toks with [] -> mk_span filename 1 0 1 0 | tk :: _ -> tk.span
    in
    let target = ref "" in
    let ledger = ref None in
    let parameter = ref None in
    let circuit = ref "" in
    let body = ref [] in
    let vname = ref "Counter" in
    let rec top () =
      match (peek p).kind with
      | Eof -> ()
      | Punct "@" -> (
          let sp = (peek p).span in
          bump p;
          let (kw, _ksp) = expect_ident p in
          match kw with
          | "target" ->
              expect_punct p "(";
              let rec name_parts acc =
                if eat_punct p ")" then List.rev acc
                else
                  match (peek p).kind with
                  | Ident s -> bump p; name_parts (s :: acc)
                  | Number s -> bump p; name_parts (s :: acc)
                  | Punct "-" -> bump p; name_parts ("-" :: acc)
                  | _ -> fail_at (peek p).span "expected a target name"
              in
              let target_parts = name_parts [] in
              ignore target_parts;
              ignore (eat_punct p ";");
              target := String.concat "" target_parts;
              top ()
          | "ledger" ->
              (* rewind: parse_decl expects '@' at head; emulate inline *)
              let (tyname, _tsp) =
                match (peek p).kind with
                | Ident t -> bump p; (t, sp)
                | _ -> fail_at (peek p).span "expected a type name"
              in
              let (name, _nsp) = expect_ident p in
              let (initial_value, initial_nonbool) =
                if eat_punct p "=" then
                  match (peek p).kind with
                  | Ident "true" -> bump p; (Some true, false)
                  | Ident "false" -> bump p; (Some false, false)
                  | Number _ -> bump p; (None, true)
                  | Ident _ -> bump p; (None, true)
                  | _ -> fail_at (peek p).span "expected a Boolean initializer"
                else (None, false)
              in
              expect_punct p ";";
              ledger :=
                Some
                  {
                    name;
                    value_type = tyname;
                    initial_value;
                    initial_nonbool;
                    span = sp;
                  };
              top ()
          | "argument" ->
              let (tyname, _tsp) =
                match (peek p).kind with
                | Ident t -> bump p; (t, sp)
                | _ -> fail_at (peek p).span "expected a type name"
              in
              let (name, _nsp) = expect_ident p in
              let (initial_value, initial_nonbool) =
                if eat_punct p "=" then
                  match (peek p).kind with
                  | Ident "true" -> bump p; (Some true, false)
                  | Ident "false" -> bump p; (Some false, false)
                  | Number _ -> bump p; (None, true)
                  | Ident _ -> bump p; (None, true)
                  | _ -> fail_at (peek p).span "expected a Boolean initializer"
                else (None, false)
              in
              expect_punct p ";";
              parameter :=
                Some
                  {
                    name;
                    value_type = tyname;
                    initial_value;
                    initial_nonbool;
                    span = sp;
                  };
              top ()
          | "validator" ->
              if eat_punct p "(" then begin
                let (_pur, _psp) = expect_ident p in
                expect_punct p ")"
              end;
              let (name, _nsp) = expect_ident p in
              vname := name;
              ignore (eat_punct p "{");
              ignore (eat_punct p ";");
              top ()
          | "implementation" ->
              let (name, _nsp) = expect_ident p in
              vname := name;
              ignore (eat_punct p "{");
              top ()
          | "end" ->
              ignore (eat_punct p "}");
              top ()
          | other ->
              fail_at sp (Printf.sprintf "unknown directive '@%s'" other))
      | Punct "-" -> (
          (* circuit method: - (Ret)name { ... } *)
          bump p;
          expect_punct p "(";
          let (_ret, _rsp) = expect_ident p in
          expect_punct p ")";
          let (cname, _csp) = expect_ident p in
          if is_punct p ":" then
            fail_at (peek p).span "Midnight circuit takes no parameters";
          expect_punct p "{";
          circuit := cname;
          body := parse_statements p;
          ignore (eat_punct p "}");
          top ())
      | Punct "}" -> bump p; top ()
      | _ ->
          fail_at (peek p).span
            "expected @target, @ledger, @argument, or a circuit method"
    in
    top ();
    let need decl what =
      match !decl with
      | Some d -> d
      | None ->
          raise
            (Parse_failure
               {
                 Cabol_midnight.Checked_input.code = "OU-MIDNIGHT-PARSE";
                 message = "missing '@" ^ what ^ "' declaration";
                 span = prog_span;
               })
    in
    let ledger_d = need ledger "ledger" in
    let param_d = need parameter "argument" in
    if !circuit = "" then
      raise
        (Parse_failure
           {
             Cabol_midnight.Checked_input.code = "OU-MIDNIGHT-PARSE";
             message = "missing circuit method '- (void)name { ... }'";
             span = prog_span;
           });
    Ok
      {
        name = !vname;
        target = !target;
        circuit = !circuit;
        ledger = ledger_d;
        parameter = param_d;
        body = !body;
        span = prog_span;
      }
  with Parse_failure d -> Error [ d ]

let normalize_target s =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
       if c <> '-' && c <> '_' && c <> '#' && c <> ' ' then Buffer.add_char b c)
    s;
  String.uppercase_ascii (Buffer.contents b)

let claims_source ~filename:_ ~source =
  let has pat =
    let n = String.length pat and m = String.length source in
    let rec go i =
      if i + n > m then false
      else if String.sub source i n = pat then true
      else go (i + 1)
    in
    go 0
  in
  has "@target"
  && (let flat = normalize_target source in
      let needle = "MIDNIGHTZKIRV1" in
      let nlen = String.length needle in
      let rec find i =
        if i + nlen > String.length flat then false
        else if String.sub flat i nlen = needle then true
        else find (i + 1)
      in
      find 0)
