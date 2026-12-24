[@@@warning "-26-27-32"]
(* Located Obj-uplC bounded-vector source syntax and admission over the
    shared fixed two-element vector boundary. *)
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

type diagnostic = Cabol_midnight.Checked_input.diagnostic

exception Parse_failure of diagnostic

let mk_span filename line_start col_start line_end col_end =
  { Cabol_midnight.Checked_input.filename; line_start; col_start; line_end; col_end }

type tok_kind =
  | Ident of string
  | Number of string
  | Str of string
  | Punct of string
  | Eof

type tok = { kind : tok_kind; span : span }

let is_alpha c = (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c = '_'
let is_alnum c = is_alpha c || (c >= '0' && c <= '9')
let is_digit c = c >= '0' && c <= '9'

let tokenize ~filename source =
  let n = String.length source in
  let i = ref 0 and line = ref 1 and col = ref 0 in
  let acc = ref [] in
  let peek_at k = if !i + k < n then Some source.[!i + k] else None in
  let cur_span l1 c1 = mk_span filename l1 c1 !line !col in
  let advance () =
    if !i < n then begin
      let c = source.[!i] in
      incr i;
      if c = '\n' then (incr line; col := 0) else incr col
    end
  in
  let starts_with pat =
    let m = String.length pat in
    !i + m <= n && String.sub source !i m = pat
  in
  let skip_to_eol () = while !i < n && source.[!i] <> '\n' do advance () done in
  let skip_block close =
    advance (); advance ();
    while !i < n && not (starts_with close) do advance () done;
    if !i < n then (advance (); advance ())
  in
  let at_target_comment_line () =
    (* current position is just after "--"; look at rest of line *)
    let j = ref !i in
    while !j < n && (source.[!j] = ' ' || source.[!j] = '\t') do incr j done;
    let avail = n - !j in
    (avail >= 6 && String.lowercase_ascii (String.sub source !j 6) = "target")
    || (avail >= 1 && source.[!j] = ')')
  in
  let push kind l1 c1 = acc := { kind; span = cur_span l1 c1 } :: !acc in
  let rec loop () =
    if !i < n then begin
      let c = source.[!i] in
      if c = ' ' || c = '\t' || c = '\r' || c = '\n' then (advance (); loop ())
      else if starts_with "//" || starts_with ";;" then (skip_to_eol (); loop ())
      else if starts_with "(*" then (skip_block "*)"; loop ())
      else if starts_with "/*" then (skip_block "*/"; loop ())
      else if starts_with "--" then begin
        let l1 = !line and c1 = !col in
        advance (); advance ();
        if at_target_comment_line () then begin
          push (Punct "-") l1 c1; push (Punct "-") l1 (c1 + 1); loop ()
        end else (skip_to_eol (); loop ())
      end
      else if c = '\\' && (peek_at 1 = Some ' ' || peek_at 1 = Some '\t') then
        (skip_to_eol (); loop ())
      else begin
        let l1 = !line and c1 = !col in
        if is_alpha c then begin
          let buf = Buffer.create 16 in
          Buffer.add_char buf c; advance ();
          let cont = ref true in
          while !cont do
            match peek_at 0 with
            | Some ch when is_alnum ch -> Buffer.add_char buf ch; advance ()
            | Some '-' -> begin
                match peek_at 1 with
                | Some nx when is_alnum nx ->
                    Buffer.add_char buf '-'; advance ();
                    Buffer.add_char buf nx; advance ()
                | _ -> cont := false
              end
            | _ -> cont := false
          done;
          push (Ident (Buffer.contents buf)) l1 c1; loop ()
        end else if is_digit c then begin
          let buf = Buffer.create 8 in
          while !i < n && is_digit source.[!i] do
            Buffer.add_char buf source.[!i]; advance ()
          done;
          push (Number (Buffer.contents buf)) l1 c1; loop ()
        end else if c = '"' then begin
          advance ();
          let buf = Buffer.create 8 in
          while !i < n && source.[!i] <> '"' do
            if source.[!i] = '\\' && !i + 1 < n then advance ();
            if !i < n then (Buffer.add_char buf source.[!i]; advance ())
          done;
          if !i < n then advance ();
          push (Str (Buffer.contents buf)) l1 c1; loop ()
        end else begin
          let two =
            if !i + 1 < n then String.sub source !i 2 else ""
          in
          if List.mem two [ ":="; "=="; "<="; ">="; "<>"; "!="; "->"; "=>"; "&&"; "||" ] then begin
            advance (); advance (); push (Punct two) l1 c1; loop ()
          end else begin
            advance (); push (Punct (String.make 1 c)) l1 c1; loop ()
          end
        end
      end
    end
  in
  loop ();
  let eof_span = mk_span filename !line !col !line !col in
  List.rev ({ kind = Eof; span = eof_span } :: !acc)

module B = Cabol_midnight.Bounded_vector_input

let norm_type_name typ =
  let b = Buffer.create (String.length typ) in
  String.iter (fun c ->
    if c <> ' ' && c <> '\t' && c <> '\n' && c <> '\r' then Buffer.add_char b c) typ;
  String.lowercase_ascii (Buffer.contents b)

let frontend = "obj-uplc"
let prefix = "OBJUPLC-MIDNIGHT-VECTOR"
let index_base = 0

type operation =
  | Read_ledger of string
  | Set_local of { write_target : string; operand : string; index_text : string; return_name : string }
  | Set_direct of { write_target : string; operand : string; index_text : string; return_name : string }

type entry = { name : string; operation : operation; vector_typ : string; span : span }

type program = {
  name : string;
  target : string;
  ledger_name : string;
  ledger_span : span;
  ledger_typ : string;
  vector_name : string;
  vector_span : span;
  vector_typ : string;
  entries : entry list;
  span : span;
}

let to_bounded_span (s : span) : B.span =
  { filename = s.filename; line_start = s.line_start; col_start = s.col_start;
    line_end = s.line_end; col_end = s.col_end }


let parse ~filename source =
  let toks = Array.of_list (tokenize ~filename source) in
  let index = ref 0 in
  let last_index = Array.length toks - 1 in
  let current () = toks.(!index) in
  let take () =
    let t = current () in
    if !index < last_index then incr index;
    t
  in
  let fail_at span message =
    raise (Parse_failure { Cabol_midnight.Checked_input.code = "OBJUPLC-MIDNIGHT-VECTOR-SYNTAX"; message; span })
  in
  let fail (tok : tok) message = fail_at tok.span message in
  let kind_name = function
    | Ident s -> "'" ^ s ^ "'"
    | Number s -> s
    | Str _ -> "string literal"
    | Punct p -> "'" ^ p ^ "'"
    | Eof -> "end of input"
  in
  let join_spans (a : span) (b : span) : span =
    { a with line_end = b.line_end; col_end = b.col_end }
  in
  let at_word w =
    match (current ()).kind with
    | Ident s -> String.lowercase_ascii s = w
    | _ -> false
  in
  let at_punct p = match (current ()).kind with Punct q -> q = p | _ -> false in
  let _accept_word w = if at_word w then (ignore (take ()); true) else false in
  let _accept_punct p = if at_punct p then (ignore (take ()); true) else false in
  let expect_punct p =
    let t = take () in
    match t.kind with
    | Punct q when q = p -> t
    | _ -> fail t (Printf.sprintf "Expected '%s', found %s" p (kind_name t.kind))
  in
  let expect_word w =
    let t = take () in
    match t.kind with
    | Ident s when String.lowercase_ascii s = w -> t
    | _ -> fail t (Printf.sprintf "Expected '%s', found %s" w (kind_name t.kind))
  in
  let ident_tok () =
    let t = take () in
    match t.kind with
    | Ident name -> (name, t.span)
    | _ -> fail t (Printf.sprintf "Expected an identifier, found %s" (kind_name t.kind))
  in
  let expr_span (e : expression) : span =
    match e with
    | Boolean (_, s) | Integer (_, s) | Reference (_, s) | Not (_, s)
    | And (_, _, s) | Or (_, _, s) | Equal (_, _, s) | Not_equal (_, _, s)
    | Other s -> s
  in
  let rec parse_expression () = parse_or ()
  and parse_or () =
    let left = parse_and () in
    let rec loop left =
      if at_word "or" || at_punct "||" then begin
        ignore (take ());
        let right = parse_and () in
        loop (Or (left, right, join_spans (expr_span left) (expr_span right)))
      end else left
    in
    loop left
  and parse_and () =
    let left = parse_comparison () in
    let rec loop left =
      if at_word "and" || at_punct "&&" then begin
        ignore (take ());
        let right = parse_comparison () in
        loop (And (left, right, join_spans (expr_span left) (expr_span right)))
      end else left
    in
    loop left
  and parse_comparison () =
    let left = parse_unary () in
    let op =
      match (current ()).kind with
      | Punct ("=" | "==") -> Some `Eq
      | Punct ("<>" | "!=") -> Some `Ne
      | Punct ("<" | ">" | "<=" | ">=") -> Some `Other
      | _ -> None
    in
    match op with
    | None -> left
    | Some which ->
        ignore (take ());
        let right = parse_unary () in
        let sp = join_spans (expr_span left) (expr_span right) in
        (match which with
        | `Eq -> Equal (left, right, sp)
        | `Ne -> Not_equal (left, right, sp)
        | `Other -> Other sp)
  and parse_unary () =
    if at_word "not" || at_punct "!" || at_punct "~" then begin
      let first = take () in
      let operand = parse_unary () in
      Not (operand, join_spans first.span (expr_span operand))
    end else parse_primary ()
  and parse_primary () =
    let t = current () in
    match t.kind with
    | Punct "(" ->
        let open_tok = take () in
        let prefix =
          match (current ()).kind with
          | Ident s ->
              let lw = String.lowercase_ascii s in
              if List.mem lw [ "and"; "or"; "not" ] then Some lw else None
          | Punct ("=" | "==") -> Some "="
          | Punct ("<>" | "!=") -> Some "<>"
          | _ -> None
        in
        (match prefix with
        | Some "and" ->
            ignore (take ());
            let a = parse_expression () in
            let b = parse_expression () in
            let close = expect_punct ")" in
            ignore open_tok;
            And (a, b, join_spans open_tok.span close.span)
        | Some "or" ->
            ignore (take ());
            let a = parse_expression () in
            let b = parse_expression () in
            let close = expect_punct ")" in
            Or (a, b, join_spans open_tok.span close.span)
        | Some "not" ->
            ignore (take ());
            let a = parse_expression () in
            let close = expect_punct ")" in
            Not (a, join_spans open_tok.span close.span)
        | Some ("=" | "==") ->
            ignore (take ());
            let a = parse_expression () in
            let b = parse_expression () in
            let close = expect_punct ")" in
            Equal (a, b, join_spans open_tok.span close.span)
        | Some ("<>" | "!=") ->
            ignore (take ());
            let a = parse_expression () in
            let b = parse_expression () in
            let close = expect_punct ")" in
            Not_equal (a, b, join_spans open_tok.span close.span)
        | _ ->
            let e = parse_expression () in
            let close = expect_punct ")" in
            let sp = join_spans open_tok.span close.span in
            (match e with
            | Boolean (v, _) -> Boolean (v, sp)
            | Integer (v, _) -> Integer (v, sp)
            | Reference (nm, _) -> Reference (nm, sp)
            | Not (x, _) -> Not (x, sp)
            | And (a, b, _) -> And (a, b, sp)
            | Or (a, b, _) -> Or (a, b, sp)
            | Equal (a, b, _) -> Equal (a, b, sp)
            | Not_equal (a, b, _) -> Not_equal (a, b, sp)
            | Other _ -> Other sp))
    | Punct "#" ->
        ignore (take ());
        let t2 = take () in
        (match t2.kind with
        | Ident s when String.lowercase_ascii s = "t" || String.lowercase_ascii s = "true" ->
            Boolean (true, join_spans t.span t2.span)
        | Ident s when String.lowercase_ascii s = "f" || String.lowercase_ascii s = "false" ->
            Boolean (false, join_spans t.span t2.span)
        | _ -> fail t2 "Expected a Boolean literal after '#'")
    | Ident name ->
        let lw = String.lowercase_ascii name in
        ignore (take ());
        if lw = "true" then Boolean (true, t.span)
        else if lw = "false" then Boolean (false, t.span)
        else Reference (name, t.span)
    | Number value ->
        ignore (take ());
        Integer (value, t.span)
    | Str _ -> fail t "String literals are outside the Boolean Midnight subset"
    | _ -> fail t (Printf.sprintf "Expected a Boolean expression, found %s" (kind_name t.kind))
  in

  let expect_eof () =
    let t = current () in
    match t.kind with
    | Eof -> t
    | _ -> fail t (Printf.sprintf "Unexpected %s after Midnight program" (kind_name t.kind))
  in
  let at_eof () = match (current ()).kind with Eof -> true | _ -> false in
  let peek_at k =
    let j = !index + k in
    toks.(if j > last_index then last_index else j)
  in
  let is_ident_tok tok word =
    match tok.kind with Ident s -> String.lowercase_ascii s = word | _ -> false
  in
  let is_punct_tok tok p = match tok.kind with Punct q -> q = p | _ -> false in
  let parse_type_name () =
    let (name, sp) = ident_tok () in
    if at_punct "<" then begin
      ignore (take ());
      let (a, _) = ident_tok () in
      ignore (expect_punct ",");
      let arg2 =
        match (current ()).kind with
        | Ident s -> ignore (take ()); s
        | Number s -> ignore (take ()); s
        | _ -> fail (current ()) "Expected a type argument"
      in
      let close = expect_punct ">" in
      (name ^ "<" ^ a ^ "," ^ arg2 ^ ">", join_spans sp close.span)
    end else (name, sp)
  in
  let zero_bytes_width name =
    let lower = String.lowercase_ascii name in
    let prefix = "zerobytes" in
    let plen = String.length prefix in
    if String.length lower > plen && String.sub lower 0 plen = prefix then
      (try Some (int_of_string (String.sub lower plen (String.length lower - plen)))
       with Failure _ -> None)
    else None
  in

  try
    Ok ((fun () ->

let first = current () in
ignore (expect_punct "@");
ignore (expect_word "target");
ignore (expect_punct "(");
let target =
  let rec parts acc =
    if at_punct ")" then begin ignore (take ()); String.concat "" (List.rev acc) end
    else
      match (current ()).kind with
      | Ident s -> ignore (take ()); parts (s :: acc)
      | Number s -> ignore (take ()); parts (s :: acc)
      | Punct "-" -> ignore (take ()); parts ("-" :: acc)
      | _ -> fail (current ()) "Expected a target name"
  in
  parts []
in
ignore (_accept_punct ";");

let parse_params_obj () =
  ignore (expect_punct "(");
  if at_punct ")" then begin ignore (take ()); [] end
  else begin
    let rec go acc =
      let (typ, _) = parse_type_name () in
      let (n, nspan) = ident_tok () in
      if at_punct "," then begin ignore (take ()); go ((n, typ, nspan) :: acc) end
      else begin ignore (expect_punct ")"); List.rev ((n, typ, nspan) :: acc) end
    in
    go []
  end
in
let parse_validator_head () =
  ignore (expect_punct "@");
  ignore (expect_word "validator");
  ignore (expect_punct "(");
  ignore (expect_word "midnight");
  ignore (expect_punct ")");
  let (name, _) = ident_tok () in
  ignore (expect_punct "@");
  ignore (expect_word "implementation");
  ignore (ident_tok ());
  name
in

ignore (expect_punct "@");
ignore (expect_word "ledger");
let (ltyp, _) = parse_type_name () in
let (lname, lspan) = ident_tok () in
ignore (expect_punct "=");
let (initv, itok) =
  match (current ()).kind with
  | Number s -> ignore (take ()); (s, (current ()).span)
  | _ -> fail (current ()) "Expected a Uint64 ledger initializer"
in
if initv <> "0" then fail_at itok "The scalar ledger must initialize to zero";
ignore (expect_punct ";");
let name = parse_validator_head () in
let vector_name = ref "" in
let vector_span = ref lspan in
let vector_typ = ref "" in
let parse_elem () =
  let (vn, _) = ident_tok () in
  ignore (expect_punct "[");
  let idx =
    match (current ()).kind with
    | Number s -> ignore (take ()); s
    | _ -> fail (current ()) "Expected a static vector index"
  in
  ignore (expect_punct "]");
  (vn, idx)
in
let rec circuits acc =
  if at_punct "@" && is_ident_tok (peek_at 1) "end" then List.rev acc
  else begin
    ignore (expect_punct "-");
    ignore (expect_punct "(");
    ignore (ident_tok ());
    ignore (expect_punct ")");
    let (cname, cspan_tok) = ident_tok () in
    let params_named = parse_params_obj () in
    let has_param, circuit_vector_typ =
      match params_named with
      | [(pn, pty, pspan)] ->
          (match !vector_name with
           | "" -> vector_name := pn; vector_span := pspan; vector_typ := pty
           | existing when String.lowercase_ascii existing <> String.lowercase_ascii pn ->
               fail_at pspan "Vector parameter name must be consistent across circuits"
           | _ -> (if norm_type_name pty <> norm_type_name !vector_typ then fail_at pspan "Vector parameter type must be consistent across circuits"));
          (true, pty)
      | [] -> (false, "")
      | _ -> fail_at cspan_tok "Bounded-vector circuits take at most one vector parameter"
    in
    ignore (expect_punct "{");
    let rec body acc =
      if at_punct "}" then List.rev acc
      else if at_punct "[" then begin
        ignore (take ());
        ignore (expect_word "self");
        ignore (expect_word "write");
        ignore (expect_punct ":");
        let (tgt, _) = ident_tok () in
        ignore (expect_word "value");
        ignore (expect_punct ":");
        let (vn, idx) = parse_elem () in
        ignore (expect_punct "]");
        ignore (expect_punct ";");
        body (Set_local { write_target = tgt; operand = vn; index_text = idx; return_name = "" } :: acc)
      end else if at_word "return" then begin
        ignore (take ());
        let (rn, _) = ident_tok () in
        if is_punct_tok (current ()) "[" then begin
          ignore (take ());
          let idx =
            match (current ()).kind with
            | Number s -> ignore (take ()); s
            | _ -> fail (current ()) "Expected a static vector index"
          in
          ignore (expect_punct "]");
          ignore (expect_punct ";");
          body (Set_direct { write_target = ""; operand = rn; index_text = idx; return_name = rn } :: acc)
        end else begin
          ignore (expect_punct ";");
          body (Read_ledger rn :: acc)
        end
      end else fail (current ()) "Unsupported statement in Obj-uplC Midnight bounded-vector circuit"
    in
    let ops = body [] in
    let operation =
      match has_param, ops with
      | false, [Read_ledger rn] -> Read_ledger rn
      | true, [Set_local w; Read_ledger rn] ->
          if String.lowercase_ascii w.write_target <> String.lowercase_ascii lname then
            fail_at cspan_tok "Write target must be the declared scalar ledger";
          if String.lowercase_ascii w.operand <> String.lowercase_ascii !vector_name then
            fail_at cspan_tok "Vector operand must be the declared vector parameter";
          if String.lowercase_ascii rn <> String.lowercase_ascii lname then
            fail_at cspan_tok "Return after a vector write must name the declared scalar ledger";
          Set_local { w with return_name = rn }
      | true, [Set_local w; Set_direct d] ->
          if String.lowercase_ascii w.write_target <> String.lowercase_ascii lname then
            fail_at cspan_tok "Write target must be the declared scalar ledger";
          if String.lowercase_ascii w.operand <> String.lowercase_ascii !vector_name then
            fail_at cspan_tok "Vector operand must be the declared vector parameter";
          if String.lowercase_ascii d.return_name <> String.lowercase_ascii !vector_name then
            fail_at cspan_tok "Direct return operand must be the declared vector parameter";
          if w.index_text = d.index_text then
            Set_direct { d with write_target = w.write_target; operand = w.operand }
          else fail_at cspan_tok "Direct return must select the written vector element"
      | _ -> fail_at cspan_tok "Circuit body must be one disclosed vector write and a matching return, or a ledger read"
    in
    ignore (expect_punct "}");
    circuits ({ name = cname; operation; vector_typ = circuit_vector_typ; span = cspan_tok } :: acc)
  end
in
let entries = circuits [] in
if !vector_name = "" then fail_at lspan "At least one fixed vector parameter is required";
ignore (expect_punct "@");
ignore (expect_word "end");
let eof = expect_eof () in
{ name; target; ledger_name = lname; ledger_span = lspan; ledger_typ = ltyp;
  vector_name = !vector_name; vector_span = !vector_span; vector_typ = !vector_typ;
  entries; span = join_spans first.span eof.span }

    ) ())
  with Parse_failure d -> Error [ d ]
let check (program : program) =
  let errors = ref [] in
  let fail code message span =
    errors := { Cabol_midnight.Checked_input.code; message; span } :: !errors in
  let norm =
    let b = Buffer.create 16 in
    String.iter (fun c ->
      if c <> '-' && c <> '_' && c <> '#' && c <> ' ' then Buffer.add_char b c) program.target;
    String.uppercase_ascii (Buffer.contents b)
  in
  let target =
    if norm = "MIDNIGHTZKIRV1" then B.Midnight_zkir_v1
    else (fail (prefix ^ "-TARGET") "Obj-uplC Midnight bounded-vector source requires a Midnight ZKIR V1 target" program.span;
          B.Unsupported_target program.target)
  in
  let compact typ =
    let b = Buffer.create (String.length typ) in
    String.iter (fun c -> if c <> ' ' && c <> '\t' then Buffer.add_char b c) typ;
    String.lowercase_ascii (Buffer.contents b)
  in
  if compact program.ledger_typ <> "uint64" then
    fail (prefix ^ "-TYPE") "The scalar ledger must have type Uint64" program.ledger_span;
  if compact program.vector_typ <> "vector<uint64,2>" then
    fail (prefix ^ "-TYPE") "Vector parameters must have type Vector<Uint64, 2>" program.vector_span;
  let index_of text span =
    match index_base, text with
    | 1, "1" -> Some B.First
    | 1, "2" -> Some B.Second
    | 0, "0" -> Some B.First
    | 0, "1" -> Some B.Second
    | _ ->
        fail (prefix ^ "-INDEX") "Only the two static vector elements may be selected" span;
        None
  in
  let vector_length_of typ =
    let t = compact typ in
    let n = String.length t in
    let rec scan i =
      if i >= n then None
      else if t.[i] = ',' then begin
        let j = ref (i + 1) in
        while !j < n && t.[!j] >= '0' && t.[!j] <= '9' do incr j done;
        if !j > i + 1 then
          (try Some (int_of_string (String.sub t (i + 1) (!j - i - 1)))
           with Failure _ -> None)
        else scan (i + 1)
      end else scan (i + 1)
    in
    scan 0
  in
  let entries =
    List.filter_map (fun (e : entry) ->
      match e.operation with
      | Read_ledger rn ->
          Some { B.name = e.name; operation = B.Read_ledger;
                 write_target = None; return_name = rn;
                 vector_operand = None; vector_length = None;
                 span = to_bounded_span e.span }
      | Set_local { write_target; operand; index_text; return_name } ->
          (match index_of index_text e.span with
           | Some index ->
               Some { B.name = e.name;
                      operation = B.Set_from_vector { index; result = B.Selected_local };
                      write_target = Some write_target; return_name;
                      vector_operand = Some operand;
                      vector_length = vector_length_of e.vector_typ;
                      span = to_bounded_span e.span }
           | None -> None)
      | Set_direct { write_target; operand; index_text; return_name } ->
          (match index_of index_text e.span with
           | Some index ->
               Some { B.name = e.name;
                      operation = B.Set_from_vector { index; result = B.Selected_element };
                      write_target = Some write_target; return_name;
                      vector_operand = Some operand;
                      vector_length = vector_length_of e.vector_typ;
                      span = to_bounded_span e.span }
           | None -> None)) program.entries
  in
  if !errors <> [] then Error (List.rev !errors)
  else
    let contract : B.contract =
      { frontend; name = program.name; target;
        ledger_name = program.ledger_name; ledger_span = to_bounded_span program.ledger_span;
        vector_name = program.vector_name; vector_span = to_bounded_span program.vector_span;
        entries; span = to_bounded_span program.span }
    in
    match B.check contract with
    | Ok checked -> Ok checked
    | Error ds ->
        Error (List.map (fun (d : B.diagnostic) ->
          { Cabol_midnight.Checked_input.code = d.code; message = d.message;
            span = { filename = d.span.filename; line_start = d.span.line_start;
                     col_start = d.span.col_start; line_end = d.span.line_end;
                     col_end = d.span.col_end } }) ds)

let check_source ~filename ~source =
  match parse ~filename source with
  | Ok program -> check program
  | Error ds -> Error ds

let contains_sub hay needle =
  let n = String.length hay and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub hay i m = needle then true
    else go (i + 1)
  in
  m = 0 || go 0

let claims_source ~filename:_ ~source =
  let s = String.lowercase_ascii source in
  List.exists (fun p -> contains_sub s p)
    [
    "@target(midnight-zkir-v1)";
    "@target(midnight_zkir_v1)";
    "@target(midnightzkirv1)";
    ]
  && List.exists (fun p -> contains_sub s p)
    [
    "vector<";
    ]
