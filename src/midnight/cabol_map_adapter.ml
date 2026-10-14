open Map_input
module M = Midnight_ir
let frontend = "cabol"
let span (l:Cabol_common.Ast.loc) = {filename=l.filename;line_start=l.line_start;col_start=l.col_start;line_end=l.line_end;col_end=l.col_end}
let id ordinal = {frontend;ordinal}
exception Outside
exception Invalid_source of diagnostic list
let invalid l code message = raise(Invalid_source[{code;message;span=span l}])
let by_compact decls compact = List.find_opt(fun (d:M.declaration)->d.compact_name=compact)decls
let type_of_decl (d:M.declaration) =
 match d.map_of,d.value_type.compact_type,d.value_type.usage with
 | Some {key_type=Cabol_common.Ast.MapBytestring;value_type=Cabol_common.Ast.MapInteger},_,_ -> Some Map_bytes32_uint64
 | None,"Bytes<32>",Some Cabol_common.Ast.OctetVector -> Some Bytes32
 | None,"Uint<64>",_ -> Some Uint64
 | _ -> None
let of_ir ir =
 let errors=List.filter_map(fun (d:M.diagnostic)->if d.severity=M.Error then Some {code=d.code;message=d.message;span=span d.loc} else None)ir.diagnostics in
 if errors<>[] then Invalid errors else
 try
  if ir.synthetic_values<>[] || ir.circuits=[] then raise Outside;
  let maps=List.filter(fun (d:M.declaration)->d.storage=M.Ledger && d.map_of<>None)ir.declarations in
  let map=match maps with [m]->m|_->raise Outside in
  if map.value_type.compact_type<>"Map<Bytes<32>, Uint<64>>" then raise Outside;
  let decls=List.map(fun (d:M.declaration)->
    let typ=match type_of_decl d with Some t->t|None->raise Outside in
    let storage,initial=match d.storage,d.map_of with
      | M.Ledger,Some _->Public_ledger,Empty_map
      | M.Linkage,None->Public_argument,No_initial_value
      | _->raise Outside in
    {id=id (let rec find n=function []->raise Outside|x::xs->if x==d then n else find(n+1)xs in find 0 ir.declarations);
     name=d.source_name;value_type=typ;storage;initial_value=initial;span=span d.loc})ir.declarations in
  let id_for d = match by_compact ir.declarations d.M.compact_name with
    | None->raise Outside
    | Some found -> let rec find n=function []->raise Outside|x::xs->if x==found then id n else find(n+1)xs in find 0 ir.declarations in
  let map_id=id_for map in
  let expr_from_ir l e =
    let raw=String.trim e.M.compact in
    match by_compact ir.declarations raw with
    | Some d when d.map_of=None -> Reference(id_for d,span l)
    | _ ->
      let prefix=map.compact_name^"(" in
      if String.length raw>String.length prefix && String.sub raw 0 (String.length prefix)=prefix && raw.[String.length raw-1]=')' then
        let key=String.sub raw (String.length prefix) (String.length raw-String.length prefix-1) in
        (match by_compact ir.declarations key with Some k when k.map_of=None -> Map_read{map=map_id;key=Reference(id_for k,span l);span=span l}|_->raise Outside)
      else raise Outside in
  let entries=List.mapi(fun ix (c:M.circuit)->
    let args=List.map(fun a->id_for a)c.public_args in
    let effects=List.map(function
      | M.MapInsert{map_name;key;value;operation=M.Map_insert;disclosure=true;loc} when map_name=map.compact_name ->
          Insert_disclosed{map=map_id;key=expr_from_ir loc key;value=expr_from_ir loc value;span=span loc}
      | M.Return{value;value_type="Uint<64>";loc}->Return_uint64{value=expr_from_ir loc value;span=span loc}
      | _->raise Outside)c.body in
    {id=id(List.length decls+ix);name=c.source_name;arguments=args;effects;result_type=Uint64;span=span c.loc})ir.circuits in
  let contract={frontend;name=ir.contract_name;map=map_id;declarations=decls;entries;span=span (List.hd ir.circuits).loc} in
  (match check contract with Ok checked->Checked checked|Error errors->Invalid errors)
 with Outside->Outside_subset|Invalid_source errors->Invalid errors
