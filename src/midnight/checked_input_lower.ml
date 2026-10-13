(* The only renderer from typed frontend input into the legacy Midnight IR.
   No frontend may supply expression strings to this adapter. *)
open Checked_input
module M = Midnight_ir

let loc (s:span) : Cabol_common.Ast.loc = {
  filename=s.filename; line_start=s.line_start; line_end=s.line_end;
  col_start=s.col_start; col_end=s.col_end }

let lower checked =
  let c = contract checked in
  let generated = ref [] in
  let declaration id = List.find (fun (d:declaration) -> d.id=id) (c.declarations @ !generated) in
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
  let ledger = List.find (fun (d:declaration) -> d.storage=Public_ledger) c.declarations in
  let next_ordinal = ref (1 + List.fold_left max 0
    (List.map (fun (d:declaration) -> d.id.ordinal) c.declarations @
     List.map (fun (e:entry) -> e.id.ordinal) c.entries)) in
  let rec ledger_uses = function
    | Reference (id,_) -> if id=ledger.id then 1 else 0
    | Boolean_literal _ -> 0
    | Not (e,_) -> ledger_uses e
    | Equal (a,b,_) | And (a,b,_) | Or (a,b,_) -> ledger_uses a + ledger_uses b in
  let snapshot e span =
    if ledger_uses e < 2 then [],expr e else
    let rec fresh () =
      let ordinal = !next_ordinal in incr next_ordinal;
      let name = "CABOL-BOOL-SNAPSHOT-" ^ string_of_int ordinal in
      let native = compact_name name in
      if List.exists (fun (d:declaration) -> compact_name d.name=native) (c.declarations @ !generated)
         || List.exists (fun (entry:entry) -> compact_name entry.name=native) c.entries
      then fresh () else ordinal,name in
    let ordinal,name = fresh () in
    let d : declaration = {id={frontend=c.frontend;ordinal};name;value_type=Boolean;
      storage=Local;initial_value=None;span} in
    generated := !generated @ [d];
    let rec substitute = function
      | Reference (id,at) when id=ledger.id -> Reference(d.id,at)
      | Equal(a,b,at) -> Equal(substitute a,substitute b,at)
      | And(a,b,at) -> And(substitute a,substitute b,at)
      | Or(a,b,at) -> Or(substitute a,substitute b,at)
      | Not(e,at) -> Not(substitute e,at)
      | e -> e in
    (* A pure source expression observes one ledger value. Bind it immediately
       before this expression, preserving refresh after any earlier write.
       The legacy shared-ledger-use refusal stays unchanged. *)
    let captured = expr (substitute e) in
    let captured = { captured with M.source=(expr e).source } in
    [M.Assign {target=M.expression name (compact_name name);
      source=M.expression ledger.name (compact_name ledger.name);
      disclosure=false;loc=loc span}],captured
  in
  let reject code message span = M.Reject {code;reason=Some message;loc=loc span} in
  let rec body = function
    | If {condition;then_body=[Reject rejection];else_body;span} :: rest ->
        (* A singleton rejecting arm terminates before the other arm. Hoist
           only that guard; keep the other arm's ordered effects exactly once. *)
        let reads,condition = snapshot condition span in
        reads @ (M.If {condition;
          then_body=[reject rejection.code rejection.message rejection.span];
          else_body=[];loc=loc span} :: body (else_body @ rest))
    | If {condition;then_body;else_body=[Reject rejection];span} :: rest ->
        let reads,condition = snapshot (Not(condition,span)) span in
        reads @ (M.If {condition;
          then_body=[reject rejection.code rejection.message rejection.span];
          else_body=[];loc=loc span} :: body (then_body @ rest))
    | first :: rest -> statement first @ body rest
    | [] -> []
  and statement = function
    | Require e -> let reads,condition=snapshot (Not(e.condition,e.span)) e.span in
        reads @ [M.If {condition;then_body=[reject e.code e.message e.span];else_body=[];loc=loc e.span}]
    | Reject_if e -> let reads,condition=snapshot e.condition e.span in
        reads @ [M.If {condition;then_body=[reject e.code e.message e.span];else_body=[];loc=loc e.span}]
    | Reject e -> [reject e.code e.message e.span]
    | If e -> let reads,condition=snapshot e.condition e.span in
        reads @ [M.If {condition;then_body=body e.then_body;else_body=body e.else_body;loc=loc e.span}]
    | Write_public e -> let reads,source=snapshot e.value e.span in
        let d=declaration e.target in reads @ [M.Assign {
          target=M.expression d.name (compact_name d.name);source;disclosure=true;loc=loc e.span}]
    | Return_unit span -> [M.ExitCircuit (loc span)] in
  let circuits = List.map (fun (entry:entry) -> {
      M.source_name=entry.name;compact_name=compact_name entry.name;
      public_args=List.map (fun id->mdecl(declaration id)) entry.arguments;
      return_type="[]";body=body entry.effects;loc=loc entry.span }) c.entries in
  { M.contract_name=c.name;compact_name=compact_name c.name;
    declarations=List.map mdecl (c.declarations @ !generated);synthetic_values=[];conditions=[];
    diagnostics=[];circuits }
