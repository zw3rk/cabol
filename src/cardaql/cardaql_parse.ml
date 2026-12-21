(** A recursive descent SQL parser with precedence climbing for scalar
    expressions. Query nodes remain compositional; no policy shape is recognised. *)
open Cardaql_ast
module L = Cardaql_lex

type state = { tokens : L.token array; mutable at : int }
let current p = p.tokens.(p.at)
let kind p = (current p).L.kind
let span p = (current p).L.span
let advance p = let t = current p in if t.L.kind <> L.Eof then p.at <- p.at + 1; t
let is p s = match kind p with L.Ident x | L.Symbol x -> x = s | _ -> false
let accept p s = if is p s then (ignore (advance p); true) else false
let refuse ?help p code message = raise (Refuse (code, span p, message, help))
let syntax ?help p message = refuse ?help p "CQL-E3001" message
(* Wave P1: render the found token so [expect] shows both sides. *)
let found_token p = match kind p with
  | L.Ident s -> "'" ^ s ^ "'"
  | L.Symbol s -> "'" ^ s ^ "'"
  | L.Number n -> "'" ^ Z.to_string n ^ "'"
  | L.Text s -> "\"" ^ s ^ "\""
  | L.Blob _ -> "a byte literal"
  | L.Eof -> "end of input"
let expect p s =
  if not (accept p s) then
    syntax ~help:("found " ^ found_token p ^ "; expected '" ^ String.uppercase_ascii s ^ "'")
      p ("expected '" ^ String.uppercase_ascii s ^ "', found " ^ found_token p)
let ident p = match kind p with
  | L.Ident n -> ignore (advance p); n
  | _ -> syntax p "expected an identifier"
let int_literal p = match kind p with
  | L.Number n when Z.fits_int n -> ignore (advance p); Z.to_int n
  | _ -> syntax p "expected a machine-sized nonnegative integer literal"
let merge (a : span) (b : span) = { a with line_end = b.line_end; col_end = b.col_end }
let previous_span p = p.tokens.(max 0 (p.at - 1)).L.span
let finish p start = merge start (previous_span p)
let expr_node p start node = {node; span = finish p start}
let banned_statement p =
  match kind p with
  | L.Ident ("insert" | "update" | "delete" | "drop" | "alter" | "truncate" as word) ->
      refuse p "CQL-E3020" (String.uppercase_ascii word ^ " is not allowed in a read-only validator")
  | _ -> ()
let separated p close parse =
  if accept p close then [] else
  let rec loop acc =
    let x = parse p in
    if accept p "," then loop (x :: acc)
    else (expect p close; List.rev (x :: acc))
  in loop []

let rec typ p =
  let n = ident p in
  match n with
  | "bytes" ->
      let width = if accept p "(" then let n = int_literal p in expect p ")"; Some n else None in
      BytesTy width
  | "list" | "option" | "maybe" ->
      expect p "("; let t = typ p in expect p ")";
      if n = "list" then ListTy t else OptionTy t
  | "map" ->
      expect p "("; let k = typ p in expect p ","; let v = typ p in expect p ")";
      MapTy (k,v)
  | _ -> Named n
let field p = let n = ident p in let t = typ p in (n,t)

let reserved = ["from"; "where"; "join"; "inner"; "left"; "right"; "full";
  "cross"; "on"; "group"; "order"; "limit"; "offset"; "having"; "union";
  "intersect"; "except"; "then"; "else"; "end"; "when"; "as"; "and"; "or";
  "is"; "not"; "assert"; "blaster"; "asc"; "desc"]
let alias p fallback =
  if accept p "as" then ident p
  else match kind p with
    | L.Ident n when not (List.mem n reserved) -> ignore (advance p); n
    | _ -> fallback

let binary = function
  | L.Ident "or" -> Some (1,"or")
  | L.Ident "and" -> Some (2,"and")
  | L.Symbol ("=" | "<>" | "!=" | "<" | "<=" | ">" | ">=" as op) -> Some (3,op)
  | L.Symbol ("+" | "-" | "||" as op) -> Some (4,op)
  | L.Symbol ("*" | "/" | "%" as op) -> Some (5,op)
  | _ -> None

let rec expression p = precedence p 1
and precedence p minimum =
  let lhs = prefix p in
  let rec more lhs =
    if minimum <= 3 && accept p "is" then (
      let negate = accept p "not" in
      if accept p "null" then more (expr_node p lhs.span (IsNull (lhs,negate)))
      else if negate then syntax p "IS NOT must be followed by NULL"
      else (
        let arm = ident p in expect p "(";
        let bindings = separated p ")" ident in
        more (expr_node p lhs.span (IsArm (lhs,arm,bindings)))))
    else match binary (kind p) with
      | Some (priority, op) when priority >= minimum ->
          ignore (advance p);
          let rhs = precedence p (priority + 1) in
          more (expr_node p lhs.span (Binary (op,lhs,rhs)))
      | _ -> lhs
  in more lhs
and prefix p =
  let start = span p in
  banned_statement p;
  match kind p with
  | L.Number n -> ignore (advance p); expr_node p start (Int n)
  | L.Text s -> ignore (advance p); expr_node p start (String s)
  | L.Blob b -> ignore (advance p); expr_node p start (Bytes b)
  | L.Ident "true" -> ignore (advance p); expr_node p start (Bool true)
  | L.Ident "false" -> ignore (advance p); expr_node p start (Bool false)
  | L.Ident "null" -> ignore (advance p); expr_node p start Null
  | L.Ident "not" -> ignore (advance p); let x = precedence p 3 in expr_node p start (Unary ("not",x))
  | L.Symbol ("-" | "+" as op) -> ignore (advance p); let x = precedence p 6 in expr_node p start (Unary (op,x))
  | L.Symbol "*" -> ignore (advance p); expr_node p start Star
  | L.Ident "exists" ->
      ignore (advance p); expect p "("; let q = query p in expect p ")";
      expr_node p start (Exists q)
  | L.Ident "case" -> case p
  | L.Ident ("select" | "with") -> expr_node p start (ScalarQuery (query p))
  | L.Symbol "(" ->
      ignore (advance p);
      let result = if is p "select" || is p "with" then expr_node p start (ScalarQuery (query p))
        else expression p in
      expect p ")"; {result with span = finish p start}
  | L.Ident _ ->
      let name = ident p in
      if accept p "(" then
        let args = separated p ")" expression in expr_node p start (Call (name,args))
      else
        let rec path acc =
          if accept p "." then (
            if accept p "*" then List.rev ("*" :: acc)
            else path (ident p :: acc))
          else List.rev acc
        in expr_node p start (Name (path [name]))
  | _ -> syntax p "expected a scalar expression, EXISTS query, or CASE"
and case p =
  let start = span p in expect p "case";
  let subject = if is p "when" then None else Some (expression p) in
  let rec arms acc =
    if accept p "when" then (
      let condition = expression p in expect p "then";
      let value = expression p in
      let condition = match subject with None -> condition | Some s ->
        {node = Binary ("=",s,condition); span = merge s.span condition.span} in
      arms ((condition,value) :: acc))
    else List.rev acc
  in
  let choices = arms [] in
  if choices = [] then syntax p "CASE requires at least one WHEN arm";
  let default = if accept p "else" then Some (expression p) else None in
  expect p "end"; expr_node p start (Case (choices,default))
and ctes p =
  expect p "with";
  if is p "recursive" then refuse p "CQL-E3023" "WITH RECURSIVE is not statically bounded";
  let rec loop acc =
    let n = ident p in expect p "as"; expect p "(";
    let q = query p in expect p ")";
    if accept p "," then loop ((n,q) :: acc) else List.rev ((n,q) :: acc)
  in loop []
and query p =
  let start = span p in
  let bindings = if is p "with" then ctes p else [] in
  expect p "select";
  if is p "distinct" then syntax p "DISTINCT is not supported; CardaQL preserves bag multiplicity";
  let rec selection acc =
    let e = expression p in
    let name = if accept p "as" then Some (ident p)
      else match kind p with
        | L.Ident n when not (List.mem n reserved) -> ignore (advance p); Some n
        | _ -> None in
    if accept p "," then selection ((e,name) :: acc) else List.rev ((e,name) :: acc)
  in
  let select = selection [] in
  let relation p =
    let start = span p in let table = ident p in
    let alias = alias p table in {table; alias; relation_span = finish p start}
  in
  let from = if accept p "from" then Some (relation p) else None in
  let rec joins acc =
    let start = span p in
    if is p "," || is p "cross" then
      refuse p "CQL-E3021" "unbounded cross joins are forbidden; use an indexed parent/asset JOIN"
    else if is p "left" || is p "right" || is p "full" then
      syntax p "only inner JOIN is supported"
    else if is p "join" || is p "inner" then (
      ignore (accept p "inner"); expect p "join";
      let rel = relation p in expect p "on"; let on = expression p in
      joins ({relation = rel; on = Some on; join_span = finish p start} :: acc))
    else List.rev acc
  in
  let joins = joins [] in
  let where = if accept p "where" then Some (expression p) else None in
  let expressions () =
    let rec loop acc =
      let x = expression p in
      ignore (accept p "asc" || accept p "desc");
      if accept p "," then loop (x :: acc) else List.rev (x :: acc)
    in loop []
  in
  let clause keyword parse =
    if accept p keyword then
      let cstart = previous_span p in
      let v = parse () in Some (v, merge cstart (previous_span p))
    else None in
  let group = clause "group" (fun () -> expect p "by"; expressions ()) in
  let ord = clause "order" (fun () -> expect p "by"; expressions ()) in
  let lim = clause "limit" (fun () -> expression p) in
  let off = clause "offset" (fun () -> expression p) in
  let group_by, group_span = match group with Some (v, sp) -> (v, Some sp) | None -> ([], None) in
  let order_by, order_span = match ord with Some (v, sp) -> (v, Some sp) | None -> ([], None) in
  let limit, limit_span = match lim with Some (v, sp) -> (Some v, Some sp) | None -> (None, None) in
  let offset, offset_span = match off with Some (v, sp) -> (Some v, Some sp) | None -> (None, None) in
  {ctes = bindings; select; from; joins; where; group_by; order_by; limit; offset;
   group_span; order_span; limit_span; offset_span;
   query_span = finish p start}

let declaration p =
  let start = span p in expect p "create";
  let variant = accept p "variant" in
  if not variant then expect p "type";
  let type_name = ident p in expect p "as"; expect p "(";
  let type_body = if variant then (
    let next_tag = ref 0 in
    let arm p =
      let start = span p in let arm_name = ident p in
      let arm_tag = if accept p "tag" || accept p "=" then int_literal p else !next_tag in
      next_tag := arm_tag + 1;
      let arm_fields = if accept p "(" then separated p ")" field else [] in
      {arm_name; arm_tag; arm_fields; arm_span = finish p start}
    in Variant (separated p ")" arm))
    else Record (separated p ")" field)
  in
  expect p ";"; {type_name; type_body; type_span = finish p start}

let purpose p =
  let module S = Cabol_kernel.Script_context in
  match ident p with
  | "spending" -> S.Spending | "minting" -> S.Minting
  | "certifying" -> S.Certifying | "rewarding" -> S.Rewarding
  | "voting" -> S.Voting | "proposing" -> S.Proposing
  | other -> raise (Refuse ("CQL-E3002", previous_span p,
      Printf.sprintf "expected a Plutus V3 script purpose (spending, minting, certifying, rewarding, voting, proposing), found '%s'" other, None))

let assertion p =
  let start = span p in
  let label = match kind p with
    | L.Ident n when p.at + 1 < Array.length p.tokens && p.tokens.(p.at+1).L.kind = L.Symbol ":" ->
        ignore (advance p); expect p ":"; n
    | _ -> Printf.sprintf "assert_%d_%d" start.line_start start.col_start
  in
  let predicate = expression p in expect p ";";
  {label; predicate; assertion_span = finish p start}

let parse_module ~path source =
  let p = {tokens = L.tokenize ~path source; at = 0} in
  if accept p "target" then (
    let loc = span p in
    if ident p <> "cardano_uplc_v3" then
      raise (Refuse ("CQL-E3003",loc,"CardaQL supports TARGET CARDANO_UPLC_V3 only",None));
    expect p ";");
  let rec types acc =
    banned_statement p;
    if is p "create" && p.at + 1 < Array.length p.tokens &&
       (match p.tokens.(p.at+1).L.kind with L.Ident ("type" | "variant") -> true | _ -> false)
    then let t = declaration p in types (t :: acc)
    else List.rev acc
  in
  let types = types [] in
  let start = span p in expect p "create"; expect p "validator";
  let validator_name = ident p in expect p "(";
  let purpose = purpose p in expect p ")";
  let rec parameters datum redeemer =
    if accept p "datum" then (
      if datum <> None then syntax p "DATUM may only be declared once";
      let alias = ident p in let t = typ p in parameters (Some (alias,t)) redeemer)
    else if accept p "redeemer" then (
      if redeemer <> None then syntax p "REDEEMER may only be declared once";
      let alias = ident p in let t = typ p in parameters datum (Some (alias,t)))
    else datum,redeemer
  in
  let datum,redeemer = parameters None None in expect p "as";
  let ctes = if is p "with" then ctes p else [] in
  let rec body assertions invariants =
    banned_statement p;
    if accept p "assert" then
      let a = assertion p in body (a :: assertions) invariants
    else if accept p "blaster" then (
      expect p "invariant"; let i = assertion p in body assertions (i :: invariants))
    else if kind p = L.Eof then List.rev assertions,List.rev invariants
    else syntax p "expected ASSERT, BLASTER INVARIANT, or end of file"
  in
  let assertions,invariants = body [] [] in
  if assertions = [] then syntax p "a validator requires at least one ASSERT";
  {path; types; validator = {validator_name; purpose; datum; redeemer; ctes;
    assertions; invariants; validator_span = finish p start}}
