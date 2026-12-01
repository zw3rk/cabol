(* The only renderer from typed privacy input into the legacy Midnight IR.
   No frontend may supply expression strings to this adapter. Disclosure is
   structural: writes through [Write_public] always carry disclosure, local
   assignments never do. *)
open Privacy_input
module M = Midnight_ir

let loc (s:span) : Cabol_common.Ast.loc = {
  filename=s.filename; line_start=s.line_start; line_end=s.line_end;
  col_start=s.col_start; col_end=s.col_end }

let escaped = Midnight_ir.compact_string_escaped

let mdecl native_name (d:declaration) : M.declaration =
  let value_type : M.value_type = match d.value_type with
    | Boolean -> {picture=Some "BOOLEAN";usage=None;compact_type="Boolean"}
    (* Admission pins Uint<64> with a picture-expressible bound (a run of
       9s), so rendering the bound's own digit run as the picture preserves
       the original declaration instead of erasing every range to PIC 9. *)
    | Uint {max; _} -> {picture=Some (String.make (String.length (string_of_int max)) '9');
        usage=None;compact_type="Uint<64>"}
    | Bytes {width; policy} -> {picture=Some (Printf.sprintf "X(%d)" width);
        usage=(match policy with Exact -> Some Cabol_common.Ast.OctetVector | Padded -> None);
        compact_type=Printf.sprintf "Bytes<%d>" width}
    | Unit -> {picture=None;usage=None;compact_type="[]"} in
  let value : Cabol_common.Ast.operand option = match d.initial_value with
    | Absent -> None
    | Bool b -> Some (Cabol_common.Ast.OpBool b)
    | Uint_lit n -> Some (Cabol_common.Ast.OpInteger n)
    | Bytes_lit text when String.for_all (fun ch -> ch='\000') text ->
        Some (Cabol_common.Ast.OpIdentifier "LOW-VALUES")
    (* Keep the source literal length here. The established ABI/exec emitters
       apply the declared width's zero padding; storing an already padded
       literal would pad it a second time. *)
    | Bytes_lit text -> Some (Cabol_common.Ast.OpLiteral text) in
  {
    source_name=d.name; compact_name=native_name; group_path=[];
    storage=(match d.storage with Public_ledger->M.Ledger | Public_argument->M.Linkage
      | Local->M.Working | Witness->M.Witness);
    value_type; map_of=None;occurs=None;value;
    loc=loc d.span }

let lower_contract ?native_name ?(normalize_not_equal = false) c =
  let generated = ref [] in
  let native_by_id = List.map (fun (d:declaration) ->
    d.id, Option.value (Option.map (fun name -> name d.id) native_name)
      ~default:(compact_name d.name)) c.declarations in
  let native_name id = match List.assoc_opt id native_by_id with
    | Some name -> name
    | None ->
        let d = List.find (fun (d:declaration) -> d.id=id) (c.declarations @ !generated) in
        compact_name d.name in
  let declaration id = List.find (fun (d:declaration) -> d.id=id) (c.declarations @ !generated) in
  let compact_type_of = function
    | Boolean -> "Boolean" | Uint _ -> "Uint<64>"
    | Bytes {width; _} -> Printf.sprintf "Bytes<%d>" width | Unit -> "[]" in
  let pair op (a_source,a_compact) (b_source,b_compact) =
    ("("^a_source^" "^op^" "^b_source^")",
     "("^a_compact^" "^op^" "^b_compact^")") in
  let rec render = function
    | Bool_lit (b,_) -> let s=string_of_bool b in s,s
    | Uint_lit (n,_) -> let s=string_of_int n in s,s
    | Bytes_lit (text,_) -> ("\""^escaped text^"\"", "\""^escaped text^"\"")
    | Reference (id,_) -> let d=declaration id in d.name,native_name id
    (* Equality operands are exact-width by admission (short literals are
       refused there), so bare rendering is width-correct; padded
       assignment instead goes through expr_at_width. *)
    | Equal (a,b,_) -> pair "==" (operand a) (operand b)
    | And (a,b,_) -> pair "&&" (operand a) (operand b)
    | Not (Equal (a,b,_),_) when normalize_not_equal ->
        pair "!=" (operand a) (operand b)
    | Not (a,_) -> let source,compact=render a in "!("^source^")","!("^compact^")"
    | Or (a,b,span) ->
        (* Executor admission currently supports AND/NOT but not OR. Boolean
           sub-expressions have no effects, so De Morgan preserves the value. *)
        render (Not (And (Not(a,span),Not(b,span),span),span))
    | Hash {args; _} ->
        (* The canonical CABOL Compact call keeps tuple arguments as direct
           operands; parentheses around each reference are not part of the
           native persistentHash input representation. *)
        let rendered = List.map render args in
        let types = List.map (fun arg -> match arg with
          | Bool_lit _ -> "Boolean" | Uint_lit _ -> "Uint<64>"
          | Bytes_lit (text,_) -> Printf.sprintf "Bytes<%d>" (String.length text)
          | Reference (id,_) -> compact_type_of (declaration id).value_type
          | Equal _ | Not _ | And _ | Or _ -> "Boolean"
          | Hash _ -> "Bytes<32>") args in
        let sources = List.map fst rendered and compacts = List.map snd rendered in
        (match args, types, sources, compacts with
        | [ _ ], [ typ ], [ source ], [ compact ] ->
            (Printf.sprintf "FUNCTION PERSISTENT-HASH(%s)" source,
             Printf.sprintf "persistentHash<%s>(%s)" typ compact)
        | _, _, _, _ ->
            (Printf.sprintf "FUNCTION PERSISTENT-HASH(%s)" (String.concat ", " sources),
             Printf.sprintf "persistentHash<[%s]>([%s])"
               (String.concat ", " types) (String.concat ", " compacts)))
  and operand e =
    let source, compact = render e in
    match e with
    | Bool_lit _ | Uint_lit _ -> source, compact
    | _ -> "("^source^")", "("^compact^")"
  in
  let expr e = let source,compact=render e in M.expression source compact in
  (* Bytes literals render as [pad(width, "text")], exactly like the
     native MOVE rendering: the pad width is the declaration width and the
     native pad owns the fill. Admission already enforced the boundary. *)
  let expr_at_width width e =
    match e with
    | Bytes_lit (text,_) when String.for_all (fun ch -> ch='\000') text ->
        (* LOW-VALUES is the established native spelling for an all-zero
           byte value; the empty pad operand avoids escaping NUL bytes into
           the Compact expression parser. *)
        M.expression "LOW-VALUES" (Printf.sprintf "pad(%d, \"\")" width)
    | Bytes_lit (text,_) ->
        M.expression ("\""^escaped text^"\"") (Printf.sprintf "pad(%d, \"%s\")" width (escaped text))
    | _ -> expr e in
  let ledger_cells = List.filter (fun (d:declaration) -> d.storage=Public_ledger) c.declarations in
  let next_ordinal = ref (1 + List.fold_left max 0
    (List.map (fun (d:declaration) -> d.id.ordinal) c.declarations @
     List.map (fun (e:entry) -> e.id.ordinal) c.entries)) in
  let rec ledger_uses id = function
    | Reference (other,_) -> if other=id then 1 else 0
    | Bool_lit _ | Uint_lit _ | Bytes_lit _ -> 0
    | Not (e,_) -> ledger_uses id e
    | Hash {args; _} -> List.fold_left (fun n e -> n + ledger_uses id e) 0 args
    | Equal (a,b,_) | And (a,b,_) | Or (a,b,_) -> ledger_uses id a + ledger_uses id b in
  let snapshot e span =
    let overused = List.filter (fun (cell:declaration) ->
      ledger_uses cell.id e >= 2) ledger_cells in
    if overused = [] then [],expr e else
    (* The rendered source keeps the original ledger names for readability
       while the compact form observes the captured locals. *)
    let original_source = (expr e).M.source in
    let rec fresh () =
      let ordinal = !next_ordinal in incr next_ordinal;
      let name = "PRIVACY-SNAPSHOT-" ^ string_of_int ordinal in
      let native = compact_name name in
      if List.exists (fun (d:declaration) ->
        (match List.assoc_opt d.id native_by_id with Some name -> name | None -> compact_name d.name)=native)
          (c.declarations @ !generated)
         || List.exists (fun (entry:entry) -> compact_name entry.name=native) c.entries
      then fresh () else ordinal,name in
    (* The fold threads the typed privacy expression through each cell
       substitution; only the final substituted expression is rendered to
       the legacy Midnight IR. The accumulator never changes
       representation mid-fold. *)
    let reads, substituted = List.fold_left (fun (reads, substituted) (cell:declaration) ->
      let ordinal,name = fresh () in
      let d : declaration = {id={frontend=c.frontend;ordinal};name;
        value_type=cell.value_type;storage=Local;initial_value=Absent;span} in
      generated := !generated @ [d];
      let rec substitute = function
        | Reference (id,at) when id=cell.id -> Reference(d.id,at)
        | Equal(a,b,at) -> Equal(substitute a,substitute b,at)
        | And(a,b,at) -> And(substitute a,substitute b,at)
        | Or(a,b,at) -> Or(substitute a,substitute b,at)
        | Not(e,at) -> Not(substitute e,at)
        | Hash {args; span=at} -> Hash {args=List.map substitute args; span=at}
        | e -> e in
      let substituted = substitute substituted in
      (reads @ [M.Assign {target=M.expression name (compact_name name);
        source=M.expression cell.name (native_name cell.id);
        disclosure=false;loc=loc span}], substituted)) ([], e) overused in
    let rendered = expr substituted in
    reads, { rendered with source = original_source }
  in
  let reject code message span = M.Reject {code;reason=Some message;loc=loc span} in
  let rec body = function
    | If {condition;then_body=[Reject rejection];else_body;span} :: rest ->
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
    | Fetch_witness e ->
        let d=declaration e.target in
        [M.HostCall {target=e.callback;compact_target=compact_name e.callback;
        args=[];arg_types=[];returning=Some (M.expression d.name (native_name d.id));
          loc=loc e.span}]
    | Assign_local e ->
        let d=declaration e.target in
        let width = match d.value_type with Bytes {width; _} -> width | _ -> 0 in
        let reads,source=snapshot e.value e.span in
        reads @ [M.Assign {target=M.expression d.name (native_name d.id);
          source=(if width > 0 then expr_at_width width e.value else source);
          disclosure=false;loc=loc e.span}]
    | Write_public e ->
        let d=declaration e.target in
        let width = match d.value_type with Bytes {width; _} -> width | _ -> 0 in
        let reads,source=snapshot e.value e.span in
        reads @ [M.Assign {target=M.expression d.name (native_name d.id);
          source=(if width > 0 then expr_at_width width e.value else source);
          disclosure=true;loc=loc e.span}]
    | Return_unit span -> [M.ExitCircuit (loc span)] in
  let circuits = List.map (fun (entry:entry) -> {
      M.source_name=entry.name;compact_name=compact_name entry.name;
      public_args=List.map (fun id->mdecl (native_name id) (declaration id)) entry.arguments;
      return_type="[]";body=body entry.effects;loc=loc entry.span }) c.entries in
  { M.contract_name=c.name;compact_name=compact_name c.name;
    declarations=List.map (fun (d:declaration) ->
      let native = Option.value (List.assoc_opt d.id native_by_id) ~default:(compact_name d.name) in
      mdecl native d) (c.declarations @ !generated);synthetic_values=[];conditions=[];
    diagnostics=[];circuits }

let lower checked =
  lower_contract ~native_name:(native_name checked) (contract checked)
