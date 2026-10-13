(* The only renderer from typed frontend input into the legacy Midnight IR.
   No frontend may supply expression strings to this adapter. *)
open Checked_input
module M = Midnight_ir

let loc (s:span) : Cabol_common.Ast.loc = {
  filename=s.filename; line_start=s.line_start; line_end=s.line_end;
  col_start=s.col_start; col_end=s.col_end }

let lower checked =
  let c = contract checked in
  let declaration id = List.find (fun (d:declaration) -> d.id=id) c.declarations in
  let mdecl (d:declaration) : M.declaration = {
    source_name=d.name; compact_name=compact_name d.name; group_path=[];
    storage=(match d.storage with Public_ledger->M.Ledger | Public_argument->M.Linkage | Local->M.Working);
    value_type={picture=Some "BOOLEAN";usage=None;compact_type="Boolean"};
    map_of=None;occurs=None;value=Option.map (fun b -> Cabol_common.Ast.OpBool b) d.initial_value;
    loc=loc d.span } in
  let pair op (a_source,a_compact) (b_source,b_compact) =
    (* Nonliteral operands are protected from the legacy greedy unary parser
       below. Its literal recognizer requires bare true/false tokens. *)
    ("("^a_source^" "^op^" "^b_source^")",
     "("^a_compact^" "^op^" "^b_compact^")") in
  let rec render = function
    | Boolean_literal (b,_) -> let s=string_of_bool b in s,s
    | Reference (id,_) -> let d=declaration id in d.name,compact_name d.name
    | Equal (a,b,_) -> pair "==" (operand a) (operand b)
    | And (a,b,_) -> pair "&&" (operand a) (operand b)
    | Not (a,_) -> let source,compact=render a in "!("^source^")","!("^compact^")"
    | Or (a,b,span) ->
        (* Executor admission currently supports AND/NOT but not OR. Boolean
           expressions have no effects, so De Morgan preserves this value. *)
        render (Not (And (Not(a,span),Not(b,span),span),span))
  and operand e =
    let source, compact = render e in
    match e with
    | Boolean_literal _ -> source, compact
    | _ -> "("^source^")", "("^compact^")"
  in
  let expr e = let source,compact=render e in M.expression source compact in
  let reject code message span = M.Reject {code;reason=Some message;loc=loc span} in
  let rec body = function
    | If {condition;then_body=[Reject rejection];else_body;span} :: rest ->
        (* A singleton rejecting arm terminates before the other arm. Hoist
           only that guard; keep the other arm's ordered effects exactly once. *)
        M.If {condition=expr condition;
          then_body=[reject rejection.code rejection.message rejection.span];
          else_body=[];loc=loc span} :: body (else_body @ rest)
    | If {condition;then_body;else_body=[Reject rejection];span} :: rest ->
        M.If {condition=expr(Not(condition,span));
          then_body=[reject rejection.code rejection.message rejection.span];
          else_body=[];loc=loc span} :: body (then_body @ rest)
    | first :: rest -> statement first :: body rest
    | [] -> []
  and statement = function
    | Require e -> M.If {condition=expr (Not(e.condition,e.span));then_body=[reject e.code e.message e.span];else_body=[];loc=loc e.span}
    | Reject_if e -> M.If {condition=expr e.condition;then_body=[reject e.code e.message e.span];else_body=[];loc=loc e.span}
    | Reject e -> reject e.code e.message e.span
    | If e -> M.If {condition=expr e.condition;then_body=body e.then_body;else_body=body e.else_body;loc=loc e.span}
    | Write_public e -> let d=declaration e.target in M.Assign {
        target=M.expression d.name (compact_name d.name);source=expr e.value;disclosure=true;loc=loc e.span}
    | Return_unit span -> M.ExitCircuit (loc span) in
  { M.contract_name=c.name;compact_name=compact_name c.name;
    declarations=List.map mdecl c.declarations;synthetic_values=[];conditions=[];
    diagnostics=[];circuits=List.map (fun (entry:entry) -> {
      M.source_name=entry.name;compact_name=compact_name entry.name;
      public_args=List.map (fun id->mdecl(declaration id)) entry.arguments;
      return_type="[]";body=body entry.effects;loc=loc entry.span }) c.entries }
