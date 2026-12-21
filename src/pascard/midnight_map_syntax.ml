type span = Pascard_ast.span

type pascal_type =
  | Named of string * span
  | Applied of string * pascal_type list * span

type init = Init of string * span

type ledger_decl = {
  ledger_name : string;
  ledger_type : pascal_type;
  ledger_init : init option;
  span : span;
}

type param_decl = {
  param_name : string;
  param_type : pascal_type;
  param_init : init option;
  span : span;
}

type expression =
  | Ref of string * span
  | Int_lit of string * span
  | Call of {
      module_name : string;
      func_name : string;
      args : expression list;
      span : span;
    }
  | Equal of expression * expression * span
  | Not_equal of expression * expression * span

type call_stmt = {
  module_name : string;
  func_name : string;
  args : expression list;
  disclosed : bool;
  span : span;
}

type assign_stmt = {
  assign_target : string;
  target_span : span;
  assign_value : expression;
  span : span;
}

type statement =
  | Call of call_stmt
  | Assign of assign_stmt
  | Require of expression * span
  | Return of expression * span

type const_decl = { const_name : string; const_value : string; span : span }
type witness_decl = { witness_name : string; witness_type : pascal_type; span : span }
type local_decl = { local_name : string; local_type : pascal_type; span : span }

type circuit = {
  circuit_name : string;
  params : param_decl list;
  locals : local_decl list;
  body : statement list;
  span : span;
}

type program = {
  program_name : string;
  target : string;
  target_span : span;
  ledger : ledger_decl;
  additional_ledgers : ledger_decl list;
  consts : const_decl list;
  witnesses : witness_decl list;
  circuits : circuit list;
  span : span;
}

type diagnostic = { code : string; message : string; span : span }

let pos0 (pos : Pascard_ast.pos) = pos (* columns are stored 0-based since Wave P0 *)
let zero_span (span : Pascard_ast.span) =
  { span with start_p = pos0 span.start_p; end_p = pos0 span.end_p }

let diagnostic code message span = { code; message; span = zero_span span }

exception Parse_failure of diagnostic

let lower word = String.lowercase_ascii word

let parse ~filename source =
  match Pascard_lex.tokenize ~file:filename source with
  | Error error ->
      Error [ diagnostic "PASCARD-MAP-LEX" error.message error.at ]
  | Ok tokens ->
      let tokens = Array.of_list tokens in
      let count = Array.length tokens in
      let index = ref 0 in
      let current () = tokens.(!index) in
      let peek offset =
        if !index + offset < count then Some tokens.(!index + offset).Pascard_lex.kind
        else None
      in
      let take () = let token = current () in incr index; token in
      let fail token message =
        raise
          (Parse_failure
             (diagnostic "PASCARD-MAP-SYNTAX" message token.Pascard_lex.span))
      in
      let is_word token word =
        match token.Pascard_lex.kind with
        | Pascard_lex.K_ident actual -> String.equal (lower actual) (lower word)
        | _ -> false
      in
      let expect kind =
        let token = take () in
        if token.Pascard_lex.kind <> kind then
          fail token
            (Printf.sprintf "Expected %s, found %s"
               (Pascard_lex.kind_name kind) (Pascard_lex.kind_name token.kind));
        token
      in
      let expect_word word =
        let token = take () in
        if not (is_word token word) then fail token ("Expected '" ^ word ^ "'");
        token
      in
      let identifier () =
        let token = take () in
        match token.Pascard_lex.kind with
        | Pascard_lex.K_ident name -> name, token
        | _ -> fail token "Expected an identifier"
      in
      let join first last =
        let first = zero_span first.Pascard_lex.span in
        let last = zero_span last.Pascard_lex.span in
        { first with end_p = last.end_p }
      in
      (* A bare argument: a parameter reference or an integer literal
         carried as verbatim text. Computed keys/values ([div], [mod],
         nested calls, operators) stop here with a located syntax
         error; the lexer keeps [div]/[mod] as plain identifiers. *)
      let rec parse_simple_expression () =
        let token = take () in
        match token.Pascard_lex.kind with
        | Pascard_lex.K_ident name when (current ()).Pascard_lex.kind = Pascard_lex.K_lparen ->
            ignore (take ());
            let args = parse_call_args () in
            let closing = expect Pascard_lex.K_rparen in
            (Call { module_name = ""; func_name = name; args; span = join token closing }
             : expression)
        | Pascard_lex.K_ident name -> Ref (name, zero_span token.Pascard_lex.span)
        | Pascard_lex.K_unit -> Ref ("unit", zero_span token.Pascard_lex.span)
        | Pascard_lex.K_int digits -> Int_lit (digits, zero_span token.Pascard_lex.span)
        | _ -> fail token "Expected a key or value argument"
      and parse_call_args () =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_rparen -> []
        | _ ->
            let first = parse_simple_expression () in
            let rec loop acc =
              match (current ()).Pascard_lex.kind with
              | Pascard_lex.K_comma ->
                  ignore (take ());
                  loop (parse_simple_expression () :: acc)
              | _ -> List.rev acc
            in
            loop [ first ]
      and parse_dotted_call first =
        ignore (expect Pascard_lex.K_dot);
        let func_name, _ = identifier () in
        ignore (expect Pascard_lex.K_lparen);
        let args = parse_call_args () in
        let closing = expect Pascard_lex.K_rparen in
        func_name, args, join first closing
      in
      let parse_atom () =
        match (current ()).Pascard_lex.kind, peek 1 with
        | Pascard_lex.K_ident module_name, Some Pascard_lex.K_dot ->
            let first = take () in
            let func_name, args, span = parse_dotted_call first in
            (Call { module_name; func_name; args; span } : expression)
        | _ -> parse_simple_expression ()
      in
      let parse_return_value () =
        let left = parse_atom () in
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_eq | Pascard_lex.K_ne as operator ->
            ignore (take ());
            let right = parse_atom () in
            let start_span = match left with Ref (_, span) | Int_lit (_, span) -> span
              | Call { span; _ } | Equal (_, _, span) | Not_equal (_, _, span) -> span in
            let end_span = match right with Ref (_, span) | Int_lit (_, span) -> span.end_p
              | Call { span; _ } | Equal (_, _, span) | Not_equal (_, _, span) -> span.end_p in
            let span = { start_span with end_p = end_span } in
            if operator = Pascard_lex.K_eq then Equal (left, right, span)
            else Not_equal (left, right, span)
        | _ -> left
      in
      let rec parse_type () =
        let name, token = identifier () in
        let head = zero_span token.Pascard_lex.span in
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_lt ->
            ignore (take ());
            let first = parse_type () in
            let rec rest acc =
              match (current ()).Pascard_lex.kind with
              | Pascard_lex.K_comma ->
                  ignore (take ());
                  rest (parse_type () :: acc)
              | _ -> List.rev acc
            in
            let args = rest [ first ] in
            let closing = expect Pascard_lex.K_gt in
            Applied (name, args, join token closing)
        | _ -> Named (name, head)
      in
      let parse_init () =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_assign ->
            ignore (take ());
            let token = take () in
            let text =
              match token.Pascard_lex.kind with
              | Pascard_lex.K_ident name | Pascard_lex.K_int name | Pascard_lex.K_string name ->
                  name
              | _ -> fail token "Expected an initializer after :="
            in
            Some (Init (text, zero_span token.Pascard_lex.span))
        | _ -> None
      in
      let rec parse_statement () =
        match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_ident word when lower word = "return" ->
            let first = take () in
            let value = parse_return_value () in
            let last =
              match (current ()).Pascard_lex.kind with
              | Pascard_lex.K_semi -> take ()
              | _ -> take_last_token ()
            in
            Return (value, join first last)
        | Pascard_lex.K_require ->
            let first = take () in
            let condition = parse_return_value () in
            let last = expect Pascard_lex.K_semi in
            Require (condition, join first last)
        | Pascard_lex.K_ident _ -> (
            let name, first = identifier () in
            match (current ()).Pascard_lex.kind with
            | Pascard_lex.K_dot ->
                let func_name, args, span = parse_dotted_call first in
                let disclosed =
                  match (current ()).Pascard_lex.kind with
                  | Pascard_lex.K_with ->
                      ignore (take ());
                      ignore (expect_word "disclosure");
                      true
                  | _ -> false
                in
                ignore (expect Pascard_lex.K_semi);
                Call
                  {
                    module_name = name;
                    func_name;
                    args;
                    disclosed;
                    span;
                  }
            | Pascard_lex.K_assign ->
                ignore (take ());
                let value = parse_return_value () in
                let last = expect Pascard_lex.K_semi in
                Assign
                  {
                    assign_target = name;
                    target_span = zero_span first.Pascard_lex.span;
                    assign_value = value;
                    span = join first last;
                  }
            | _ -> fail (current ()) "Unsupported statement in map circuit")
        | _ -> fail (current ()) "Unsupported statement in map circuit"
      and take_last_token () =
        (* Rewind one token: the span ends at the previously consumed
           token. The token array always holds at least the leading
           [program] token, so [!index - 1] is in bounds whenever an
           expression was parsed. *)
        tokens.(!index - 1)
      in
      let parse_circuit () =
        let first = expect_word "circuit" in
        let name, _ = identifier () in
        ignore (expect Pascard_lex.K_semi);
        (* [params] lexes as a keyword token, never [K_ident]. *)
        (match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_params -> ignore (take ())
        | _ -> fail (current ()) "Expected 'params'");
        let params = ref [] in
        let locals = ref [] in
        (match (current ()).Pascard_lex.kind with
        | Pascard_lex.K_begin -> ()
        | _ ->
            let rec more () =
              let param_name, first = identifier () in
              ignore (expect Pascard_lex.K_colon);
              let param_type = parse_type () in
              let param_init = parse_init () in
              let last = expect Pascard_lex.K_semi in
              params :=
                {
                  param_name;
                  param_type;
                  param_init;
                  span = join first last;
                }
                :: !params;
              (match (current ()).Pascard_lex.kind with
              | Pascard_lex.K_begin -> ()
              | Pascard_lex.K_var -> ()
              | _ -> more ())
            in
            more ());
        let rec local_declarations () =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_var ->
              let first = take () in
              let local_name, _ = identifier () in
              ignore (expect Pascard_lex.K_colon);
              let local_type = parse_type () in
              let last = expect Pascard_lex.K_semi in
              locals := { local_name; local_type; span = join first last } :: !locals;
              local_declarations ()
          | _ -> ()
        in
        local_declarations ();
        ignore (expect Pascard_lex.K_begin);
        let rec body acc =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_end -> List.rev acc
          | Pascard_lex.K_eof ->
              fail (current ()) "Expected 'end' before end of input"
          | _ -> body (parse_statement () :: acc)
        in
        let statements = body [] in
        let ending = expect Pascard_lex.K_end in
        {
          circuit_name = name;
          params = List.rev !params;
          locals = List.rev !locals;
          body = statements;
          span = join first ending;
        }
      in
      try
        let start = expect Pascard_lex.K_program in
        let name, _ = identifier () in
        ignore (expect Pascard_lex.K_semi);
        ignore (expect_word "target");
        let target, target_token = identifier () in
        let target_span = zero_span target_token.Pascard_lex.span in
        ignore (expect Pascard_lex.K_semi);
        let rec parse_consts acc =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_const ->
              let first = take () in
              let const_name, _ = identifier () in
              ignore (expect Pascard_lex.K_eq);
              let value = take () in
              let const_value = match value.Pascard_lex.kind with
                | Pascard_lex.K_string value -> value
                | _ -> fail value "Expected a string constant"
              in
              let last = expect Pascard_lex.K_semi in
              parse_consts ({ const_name; const_value; span = join first last } :: acc)
          | _ -> List.rev acc
        in
        let consts = parse_consts [] in
        let parse_ledger () =
          let ledger_first = expect_word "ledger" in
          let ledger_name, _ = identifier () in
          ignore (expect Pascard_lex.K_colon);
          let ledger_type = parse_type () in
          let ledger_init = parse_init () in
          let ledger_last = expect Pascard_lex.K_semi in
          { ledger_name; ledger_type; ledger_init; span = join ledger_first ledger_last }
        in
        let ledger = parse_ledger () in
        let rec parse_additional_ledgers acc =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_ident word when lower word = "ledger" ->
              parse_additional_ledgers (parse_ledger () :: acc)
          | _ -> List.rev acc
        in
        let additional_ledgers = parse_additional_ledgers [] in
        let rec parse_witnesses acc =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_ident word when lower word = "witness" ->
              let first = take () in
              let witness_name, _ = identifier () in
              ignore (expect Pascard_lex.K_colon);
              let witness_type = parse_type () in
              let last = expect Pascard_lex.K_semi in
              parse_witnesses ({ witness_name; witness_type; span = join first last } :: acc)
          | _ -> List.rev acc
        in
        let witnesses = parse_witnesses [] in
        let rec many_circuits acc =
          match (current ()).Pascard_lex.kind with
          | Pascard_lex.K_ident word when lower word = "circuit" ->
              let circuit = parse_circuit () in
              let separator = take () in
              (match separator.Pascard_lex.kind with
              | Pascard_lex.K_semi -> many_circuits (circuit :: acc)
              | Pascard_lex.K_dot ->
                  ignore (expect Pascard_lex.K_eof);
                  List.rev (circuit :: acc)
              | _ ->
                  fail separator "Expected ';' or '.' after circuit end")
          | Pascard_lex.K_eof ->
              if acc = [] then fail (current ()) "Expected at least one circuit"
              else fail (current ()) "Expected 'circuit'"
          | _ -> fail (current ()) "Expected 'circuit'"
        in
        let circuits = many_circuits [] in
        let ending = tokens.(Array.length tokens - 1) in
        Ok
          {
            program_name = name;
            target;
            target_span;
            ledger;
            additional_ledgers;
            consts;
            witnesses;
            circuits;
            span = join start ending;
          }
      with Parse_failure diagnostic -> Error [ diagnostic ]

let expression_span = function
  | Ref (_, span) | Int_lit (_, span) -> span
  | Call { span; _ } | Equal (_, _, span) | Not_equal (_, _, span) -> span

let statement_span = function
  | Call call -> call.span
  | Assign assign -> assign.span
  | Require (_, span) -> span
  | Return (_, span) -> span

type dispatch_token =
  | Word of string
  | Semi
  | Colon
  | Dot
  | Lparen
(** Word/punct tokens for the lex-failure fallback scan. *)

let claims_source ~filename ~source =
  let is_ident kind word =
    match kind with
    | Pascard_lex.K_ident actual -> String.equal (lower actual) (lower word)
    | _ -> false
  in
  (* Map grammar in declaration positions over comment/string-free
     tokens: a [circuit] header plus either a [ledger <name> : Map]
     declaration or a [MidnightV1.insert]/[MidnightV1.read] call frame.
     Either marker keeps a malformed map source (wrong target, bad
     types, missing disclosure, unknown calls) on this route so this
     checker reports it instead of falling back to privacy, Boolean or
     legacy admission. Boolean sources call [MidnightV1.write] and
     declare [Boolean] cells; privacy sources call [write] or witness
     callbacks and declare byte/Boolean cells with witnesses. An
     identifier name alone never dispatches. *)
  let map_grammar tokens =
    let tokens = Array.of_list tokens in
    let count = Array.length tokens in
    let kind index =
      if index >= 0 && index < count then Some tokens.(index).Pascard_lex.kind
      else None
    in
    let at_ident index word =
      match kind index with
      | Some found -> is_ident found word
      | None -> false
    in
    let at_any_ident index =
      match kind index with
      | Some (Pascard_lex.K_ident _) -> true
      | _ -> false
    in
    (* [circuit <name> ;]: a real circuit header, not a bare mention. *)
    let has_circuit_header =
      let found = ref false in
      for index = 0 to count - 3 do
        if
          at_ident index "circuit" && at_any_ident (index + 1)
          && kind (index + 2) = Some Pascard_lex.K_semi
        then found := true
      done;
      !found
    in
    (* [ledger <name> : Map]: the typed map declaration head. Only the
       [Map] type marker is inspected so partial declarations still
       route here. *)
    let has_map_ledger =
      let found = ref false in
      for index = 0 to count - 4 do
        if
          at_ident index "ledger" && at_any_ident (index + 1)
          && kind (index + 2) = Some Pascard_lex.K_colon
          && at_ident (index + 3) "map"
        then found := true
      done;
      !found
    in
    (* [MidnightV1.insert(] / [MidnightV1.read(]: the map call grammar.
       Any function name still counts as a Midnight call so unsupported
       calls route here and are refused with a located diagnostic. *)
    let has_midnight_call =
      let found = ref false in
      for index = 0 to count - 4 do
        if
          at_ident index "midnightv1"
          && kind (index + 1) = Some Pascard_lex.K_dot
          && at_any_ident (index + 2)
          && kind (index + 3) = Some Pascard_lex.K_lparen
        then found := true
      done;
      !found
    in
    let has_map_call =
      let found = ref false in
      for index = 0 to count - 4 do
        if
          at_ident index "midnightv1"
          && kind (index + 1) = Some Pascard_lex.K_dot
          && (at_ident (index + 2) "insert" || at_ident (index + 2) "read")
          && kind (index + 3) = Some Pascard_lex.K_lparen
        then found := true
      done;
      !found
    in
    has_circuit_header && has_midnight_call
    && (has_map_ledger || has_map_call)
  in
  (* Best-effort comment/string stripper for lex-broken sources: the
     lexer failed, so no token stream exists. Line ([//], [#]), brace
     ([{...}]) and paren ([(*...*)]) comments and quoted ('...',
     "...") spans become blanks, so keywords mentioned only in
     comments or strings never dispatch. Unterminated spans run to end
     of input. *)
  let strip_broken text =
    let length = String.length text in
    let clean = Bytes.of_string text in
    let blank from upto =
      for index = from to upto - 1 do
        if Bytes.get clean index <> '\n' then Bytes.set clean index ' '
      done
    in
    let rec scan index =
      if index >= length then ()
      else if
        index + 1 < length && text.[index] = '/' && text.[index + 1] = '/'
      then
        let stop = ref (index + 2) in
        while !stop < length && text.[!stop] <> '\n' do incr stop done;
        blank index !stop;
        scan !stop
      else if text.[index] = '#' then
        let stop = ref (index + 1) in
        while !stop < length && text.[!stop] <> '\n' do incr stop done;
        blank index !stop;
        scan !stop
      else if text.[index] = '{' then
        let stop = ref (index + 1) in
        while !stop < length && text.[!stop] <> '}' do incr stop done;
        let stop = if !stop < length then !stop + 1 else !stop in
        blank index stop;
        scan stop
      else if
        index + 1 < length && text.[index] = '(' && text.[index + 1] = '*'
      then
        let stop = ref (index + 2) in
        while
          !stop + 1 < length
          && not (text.[!stop] = '*' && text.[!stop + 1] = ')')
        do
          incr stop
        done;
        let stop =
          if !stop + 1 < length then !stop + 2 else length
        in
        blank index stop;
        scan stop
      else if text.[index] = '\'' || text.[index] = '"' then (
        let quote = text.[index] in
        let stop = ref (index + 1) in
        let closed = ref false in
        while !stop < length && not !closed do
          if text.[!stop] = quote then
            if quote = '\'' && !stop + 1 < length && text.[!stop + 1] = '\''
            then stop := !stop + 2
            else (
              incr stop;
              closed := true)
          else incr stop
        done;
        blank index !stop;
        scan !stop)
      else scan (index + 1)
    in
    scan 0;
    Bytes.to_string clean
  in
  (* Word/punct scan over stripped, lowered text: word boundaries come
     from the scan itself, so [circuits] never matches [circuit]. *)
  let fallback_grammar text =
    let lowered = lower (strip_broken text) in
    let length = String.length lowered in
    let is_word_char = function
      | 'a' .. 'z' | '0' .. '9' | '_' -> true
      | _ -> false
    in
    let is_ident_start = function
      | 'a' .. 'z' | '_' -> true
      | _ -> false
    in
    let rec scan index acc =
      if index >= length then List.rev acc
      else
        let char = lowered.[index] in
        if char = ';' then scan (index + 1) (Semi :: acc)
        else if char = '.' then scan (index + 1) (Dot :: acc)
        else if char = '(' then scan (index + 1) (Lparen :: acc)
        else if char = ':' then
          if index + 1 < length && lowered.[index + 1] = '=' then
            (* [:=] is an assignment, never a declaration colon. *)
            scan (index + 2) acc
          else scan (index + 1) (Colon :: acc)
        else if is_word_char char then
          let stop = ref (index + 1) in
          while !stop < length && is_word_char lowered.[!stop] do
            incr stop
          done;
          scan !stop (Word (String.sub lowered index (!stop - index)) :: acc)
        else scan (index + 1) acc
    in
    let tokens = Array.of_list (scan 0 []) in
    let count = Array.length tokens in
    let word index =
      if index >= 0 && index < count then
        match tokens.(index) with Word text -> Some text | _ -> None
      else None
    in
    let punct index expect =
      index >= 0 && index < count && tokens.(index) = expect
    in
    let is_name index =
      match word index with
      | Some text ->
          String.length text > 0 && is_ident_start text.[0]
      | None -> false
    in
    let scan_window width predicate =
      let found = ref false in
      let last = count - width in
      if last >= 0 then
        for index = 0 to last do
          if predicate index then found := true
        done;
      !found
    in
    let has_circuit_header =
      scan_window 3 (fun index ->
          word index = Some "circuit" && is_name (index + 1)
          && punct (index + 2) Semi)
    in
    let has_map_ledger =
      scan_window 4 (fun index ->
          word index = Some "ledger"
          && is_name (index + 1)
          && punct (index + 2) Colon && word (index + 3) = Some "map")
    in
    let has_midnight_call =
      scan_window 4 (fun index ->
          word index = Some "midnightv1"
          && punct (index + 1) Dot
          && is_name (index + 2)
          && punct (index + 3) Lparen)
    in
    let has_map_call =
      scan_window 4 (fun index ->
          word index = Some "midnightv1"
          && punct (index + 1) Dot
          && (word (index + 2) = Some "insert"
             || word (index + 2) = Some "read")
          && punct (index + 3) Lparen)
    in
    has_circuit_header && has_midnight_call
    && (has_map_ledger || has_map_call)
  in
  match Pascard_lex.tokenize ~file:filename source with
  | Ok tokens -> map_grammar tokens
  | Error _ -> fallback_grammar source
