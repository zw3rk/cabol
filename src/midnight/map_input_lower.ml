open Map_input
module M = Midnight_ir
let compact_name = M.compact_name_of_identifier
let loc s : Cabol_common.Ast.loc = { filename=s.filename; line_start=s.line_start; line_end=s.line_end; col_start=s.col_start; col_end=s.col_end }
let lower checked =
 let c=contract checked in
 let decl id = List.find(fun d->d.id=id)c.declarations in
 let compact id = compact_name (decl id).name in
 let native_type = function
 | Bytes32 -> {M.picture=Some "X(32)";usage=Some Cabol_common.Ast.OctetVector;compact_type="Bytes<32>"}
 | Uint64 -> {M.picture=None;usage=None;compact_type="Uint<64>"}
 | Map_bytes32_uint64 -> {M.picture=None;usage=None;compact_type="Map<Bytes<32>, Uint<64>>"}
 | Unit -> {M.picture=None;usage=None;compact_type="[]"} in
 let mdecl d = {M.source_name=d.name;compact_name=compact_name d.name;group_path=[];
   storage=(match d.storage with Public_ledger->M.Ledger|Public_argument->M.Linkage);
   value_type=native_type d.value_type;
   map_of=(if d.storage=Public_ledger then Some {Cabol_common.Ast.key_type=MapBytestring;value_type=MapInteger} else None);
   occurs=None;value=(match d.initial_value with Empty_map->None|No_initial_value->None);loc=loc d.span} in
 let rec render = function
 | Reference(i,_) -> let d=decl i in M.expression d.name (compact i)
 | Uint64_literal(n,_) -> M.expression n n
 | Map_read {map;key;_} -> let d=decl map in let k=render key in M.expression (d.name^"("^k.source^")") (compact map^"("^k.compact^")") in
 let circuits=List.map(fun e ->
   let body=List.map(function
   | Insert_disclosed {map;key;value;span} ->
       let k=render key and v=render value in
       M.MapInsert {map_name=compact map;key=k;value=v;operation=M.Map_insert;disclosure=true;loc=loc span}
   | Return_uint64 {value;span} -> M.Return {value=render value;value_type="Uint<64>";loc=loc span}) e.effects in
   {M.source_name=e.name;compact_name=compact_name e.name;
    public_args=List.map(fun i->mdecl(decl i))e.arguments;
    return_type="Uint<64>";body;loc=loc e.span}) c.entries in
 {M.contract_name=c.name;compact_name=compact_name c.name;
  declarations=List.map mdecl c.declarations;synthetic_values=[];conditions=[];circuits;diagnostics=[]}
