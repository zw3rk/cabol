// Public-data oracle: calls exact pinned upstream AlignedValue::field_vec.
// No field packing or transcript encoding algorithm is implemented here.
use base_crypto::fab::{AlignedValue, Alignment, AlignmentAtom, AlignmentSegment, Value, ValueAtom};
use transient_crypto::{curve::Fr, repr::FieldRepr};
use serde_json::{json, Value as Json};
fn hex(fr: Fr) -> String {
    let text = fr.as_le_bytes().iter().rev().map(|b| format!("{b:02x}")).collect::<String>();
    format!("0x{}", if text.trim_start_matches('0').is_empty() { "0" } else { text.trim_start_matches('0') })
}
fn aligned(parts: Vec<(Vec<u8>, u32)>) -> AlignedValue {
    let value = Value(parts.iter().map(|(v,_)| ValueAtom(v.clone()).normalize()).collect());
    let alignment = Alignment(parts.iter().map(|(_,width)| AlignmentSegment::Atom(AlignmentAtom::Bytes { length: *width })).collect());
    AlignedValue::new(value, alignment).expect("public fixture must fit pinned upstream alignment")
}
fn row(name: &str, v: AlignedValue) -> Json {
    json!({"name":name,"alignedValue":v,"fieldsHex":v.field_vec().into_iter().map(hex).collect::<Vec<_>>()})
}
fn aligned_cases_main() {
    let asc = (0u8..32).collect::<Vec<_>>();
    let mut desc = asc.clone(); desc.reverse();
    let values = vec![
      row("cell-zero",aligned(vec![(vec![],1)])),
      row("ascending-key",aligned(vec![(asc.clone(),32)])),
      row("descending-key",aligned(vec![(desc.clone(),32)])),
      row("uint64-max",aligned(vec![(u64::MAX.to_le_bytes().to_vec(),8)])),
      row("uint64-171205",aligned(vec![(171205u64.to_le_bytes().to_vec(),8)])),
      row("boolean-false",aligned(vec![(vec![],1)])),
      row("boolean-true",aligned(vec![(vec![1],1)])),
      row("two-atom-1-and-32-ascending",aligned(vec![(vec![1],1),(asc,32)])),
      row("two-atom-1-and-32-descending",aligned(vec![(vec![],1),(desc,32)])),
      row("two-atom-high-zero-chunk",aligned(vec![(vec![1],1),(vec![0xc5,0x9c,2],32)])),
      row("width-zero",aligned(vec![(vec![],0)])),
      row("empty-alignment",aligned(vec![])),
    ];
    println!("{}", serde_json::to_string_pretty(&json!({
      "oracle":"upstream AlignedValue::field_vec (not reconstructed encoding)",
      "ledgerRevision":"b3551952593f44e82308ca4802bfb849453ea199",
      "rustc":"1.95.0 (59807616e 2026-04-14)",
      "fieldEncoding":"canonical hexadecimal unsigned field elements",
      "limits":"Op/StateValue rlibs absent from existing proof-adapter build; this executable tests upstream aligned values only",
      "negativeOneField":hex(Fr::from(-1i32)),
      "cases":values
    })).unwrap());
}

// Full operation oracle: compile only when pinned VM/state/storage crates
// are available. It uses upstream operation/state constructors and field_vec.
use onchain_vm::{ops::{Op, Key}, result_mode::ResultModeVerify};
use runtime_state::state::StateValue;
use storage::{arena::Sp, db::InMemoryDB, storage::{Array, HashMap}};
type Operation = Op<ResultModeVerify, InMemoryDB>;
fn cell(v: AlignedValue) -> StateValue<InMemoryDB> { StateValue::Cell(Sp::new(v)) }
fn index(key: Key, push_path: bool) -> Operation {
    Operation::Idx { cached:false, push_path, path:Array::new().push(key) }
}
fn read(key: AlignedValue, claim: AlignedValue) -> Vec<Operation> {
    vec![Operation::Dup{n:0},index(Key::Value(aligned(vec![(vec![],1)])),false),
      index(Key::Value(key),false),Operation::Popeq{cached:false,result:claim}]
}
fn member(key: AlignedValue, claim: bool) -> Vec<Operation> {
    vec![Operation::Dup{n:0},index(Key::Value(aligned(vec![(vec![],1)])),false),
      Operation::Push{storage:false,value:cell(key)},Operation::Member,
      Operation::Popeq{cached:true,result:aligned(vec![(vec![claim as u8],1)])}]
}
fn op_row(name: &str, ops: Vec<Operation>) -> Json {
    json!({"name":name,"operations":ops,
      "fieldsHex":ops.field_vec().into_iter().map(hex).collect::<Vec<_>>()})
}
fn main() {
    let asc=aligned(vec![((0u8..32).collect(),32)]);
    let desc=aligned(vec![((0u8..32).rev().collect(),32)]);
    let max=aligned(vec![(u64::MAX.to_le_bytes().to_vec(),8)]);
    let wide=aligned(vec![(171205u64.to_le_bytes().to_vec(),8)]);
    let operations=vec![
      op_row("read-cell0-ascending-max",read(asc.clone(),max.clone())),
      op_row("read-cell0-descending-171205",read(desc.clone(),wide.clone())),
      op_row("member-false",member(asc.clone(),false)),
      op_row("member-true",member(asc.clone(),true)),
      op_row("insert-cell0-descending-171205",vec![
        index(Key::Value(aligned(vec![(vec![],1)])),true),
        Operation::Push{storage:false,value:cell(desc)},
        Operation::Push{storage:true,value:cell(wide)},
        Operation::Ins{cached:false,n:1},Operation::Ins{cached:true,n:1}]),
      op_row("map-init-cell0",vec![
        Operation::Push{storage:false,value:cell(aligned(vec![(vec![],1)]))},
        Operation::Push{storage:true,value:StateValue::Map(HashMap::new())},
        Operation::Ins{cached:false,n:1}]),
      op_row("idx-stack",vec![index(Key::Stack,false)]),
      op_row("push-empty-cell",vec![Operation::Push{storage:false,value:cell(aligned(vec![]))}]),
      op_row("push-empty-map",vec![Operation::Push{storage:false,value:StateValue::Map(HashMap::new())}]),
      op_row("push-two-atom",vec![Operation::Push{storage:false,value:cell(aligned(vec![(vec![1],1),(vec![0xc5,0x9c,2],32)]))}]),
    ];
    println!("{}",serde_json::to_string_pretty(&json!({
      "oracle":"upstream Op<ResultModeVerify,InMemoryDB>::field_vec",
      "ledgerRevision":"b3551952593f44e82308ca4802bfb849453ea199",
      "fieldEncoding":"canonical hexadecimal unsigned field elements",
      "cases":operations
    })).unwrap());
}
