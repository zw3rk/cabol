(* C directives are recognised by the preprocessor, never by a source-text scan.
   Test execution and proof project generation use the family services. *)
open Uplc_c_ast
module D = Cabol_backend.Diagnostic
module A = Cabol_common.Ast
module B = Cabol_blaster.Blaster_family
module T = Cabol_testing.Test_spec

exception Invalid of D.t
let fail at code message =
  raise (Invalid (D.error ~code ~message ~primary:at ~language_id:"uplc-c" ()))

let tests (ast : program) =
  try
    let cases = List.filter_map (fun (p : pragma) ->
      if p.kind <> "test" then None else
      match T.parse_uplc_pragma p.text with
      | Ok test -> Some test
      | Error message -> fail p.at "UPLC-TEST" message) ast.pragmas in
    Ok { T.cases }
  with Invalid d -> Error d

let cabol_loc (loc : Loc.t) : A.loc =
  { filename = loc.filename; line_start = loc.line_start; line_end = loc.line_end;
    col_start = loc.col_start; col_end = loc.col_end }

let invariant_payload (p : pragma) =
  let text = String.trim p.text in
  let prefix = "invariant" in
  if not (String.starts_with ~prefix text) then
    fail p.at "UPLC-BLASTER" "expected #pragma blaster invariant \"name\": expression";
  let text = String.trim (String.sub text (String.length prefix)
      (String.length text - String.length prefix)) in
  if text = "" || text.[0] <> '"' then
    fail p.at "UPLC-BLASTER" "expected a quoted invariant name";
  let stop = match String.index_from_opt text 1 '"' with
    | Some n -> n | None -> fail p.at "UPLC-BLASTER" "unterminated invariant name" in
  let name = String.sub text 1 (stop - 1) in
  let rest = String.trim (String.sub text (stop + 1) (String.length text - stop - 1)) in
  if rest = "" || rest.[0] <> ':' then
    fail p.at "UPLC-BLASTER" "expected ':' before invariant expression";
  let expression = String.sub rest 1 (String.length rest - 1) in
  let source = "bool __uplc_annotation(void) { return " ^ expression ^ "; }" in
  match Uplc_c_parse.parse ~filename:p.at.filename source with
  | Error d -> raise (Invalid { d with primary = Some p.at })
  | Ok { declarations = [Function {body = Some {stmt = Block [{stmt = Return (Some e); _}]; _}; _}]; _} ->
      (name, e)
  | Ok _ -> fail p.at "UPLC-BLASTER" "expected one C predicate expression"

let validator (ast : program) =
  match List.filter_map (function Function f when f.purpose <> None -> Some f | _ -> None)
      ast.declarations with
  | [fn] -> fn
  | fn :: _ -> fail fn.at "UPLC-BLASTER" "Blaster requires exactly one attributed validator"
  | [] ->
      let at = { D.filename = "<input>"; line_start = 1; line_end = 1; col_start = 0; col_end = 0 } in
      fail at "UPLC-BLASTER" "missing attributed validator"

let blaster (ast : program) =
  try
    let fn = validator ast in
    let purpose = match B.purpose_of_string (Option.get fn.purpose) with
      | Some p -> p | None -> fail fn.at "UPLC-BLASTER" "unknown validator purpose" in
    let aliases = List.filter_map (function Typedef (n,t,_) -> Some (n,t) | _ -> None)
        ast.declarations in
    let enums = List.filter_map (function Enum (n,_,_) -> Some n | _ -> None) ast.declarations in
    let rec resolve seen = function
      | Named n as t ->
          if List.mem n seen then fail fn.at "UPLC-BLASTER" "recursive schema alias";
          (match List.assoc_opt n aliases with None -> t | Some t -> resolve (n::seen) t)
      | Pointer (true,t) | Const t -> resolve seen t
      | t -> t in
    let rec field_type ty = match resolve [] ty with
      | Named ("pkh_t" | "bytes28_t") -> B.Leaf B.PubKeyHash
      | Named "policy_id_t" -> B.Leaf B.PolicyId
      | Named ("bytes_t" | "bytes32_t" | "tx_id_t" | "str_t") -> B.Leaf B.Bytes
      | Named "bool" -> B.Leaf B.Bool
      | Named "data_t" -> B.Leaf B.Data_kind
      | Named ("plutus_int_t" | "int" | "int64_t" | "int32_t" | "uint8_t" | "uint32_t" | "uint64_t" | "size_t") -> B.Leaf B.Integer
      | Named n when List.mem n enums -> B.Leaf B.Integer
      | List t -> B.List_t (field_type t, None)
      | Map _ -> B.Map_t
      | Record (_, fields) -> B.Record_t (List.mapi field fields)
      | _ -> fail fn.at "UPLC-BLASTER" "this schema shape is not supported by the proof carrier"
    and field i (name,ty) = B.typed_field ~index:i name (field_type ty) in
    let params = List.filter (fun (_,t) -> resolve [] t <> Named "ScriptContext") fn.params in
    let roles = match purpose, params with
      | A.Spending, (d,dt)::(r,rt)::_ -> [(d,dt,B.Datum_role);(r,rt,B.Redeemer_role)]
      | A.Spending, [(d,dt)] -> [(d,dt,B.Datum_role)]
      | _, (r,rt)::_ -> [(r,rt,B.Redeemer_role)]
      | _, [] -> [] in
    let records = List.filter_map (fun (name,t,role) -> match resolve [] t with
      | Record (tag,fields) -> Some (B.mk_record ~tag name role (List.mapi field fields))
      | Named "data_t" -> None
      | _ -> fail fn.at "UPLC-BLASTER" "proof payloads must have a declared record schema") roles in
    let rec operand (e : expr) = match e.node with
      | Int n when Z.fits_int n -> A.OpInteger (Z.to_int n)
      | Name n ->
          (match List.find_opt (function Global (_,name,_,_) -> name = n | _ -> false) ast.declarations with
           | Some (Global (_,_,value,_)) -> operand value
           | _ -> fail e.at "UPLC-BLASTER" "proof operands must be literals, constants, or declared integer fields")
      | Member ({node = Name base; _}, name) ->
          if not (List.exists (fun (p,_,_) -> p = base) roles) then
            fail e.at "UPLC-BLASTER" "only declared datum/redeemer fields are proof operands";
          let _, ty, _ = List.find (fun (p,_,_) -> p = base) roles in
          let field_ty = match resolve [] ty with
            | Record (_,fields) -> List.assoc_opt name fields | _ -> None in
          (match field_ty with
           | Some t when field_type t = B.Leaf B.Integer -> ()
           | _ -> fail e.at "UPLC-BLASTER" "integer proof operand requires a declared integer field");
          A.OpQualified (name,base)
      | Unary ("-", x) -> A.OpFunctionCall ("SUBTRACT-INTEGER", [A.OpInteger 0; operand x])
      | Binary (("+" | "-" | "*" | "/" | "%" as op),l,r) ->
          let name = List.assoc op ["+","ADD-INTEGER";"-","SUBTRACT-INTEGER";"*","MULTIPLY-INTEGER";
              "/","QUOTIENT-INTEGER";"%","REMAINDER-INTEGER"] in
          A.OpFunctionCall (name,[operand l;operand r])
      | _ -> fail e.at "UPLC-BLASTER" "unsupported C proof operand" in
    let context_operand (e : expr) = match e.node with
      | Name n when List.exists (fun (name,t) -> name = n && resolve [] t = Named "ScriptContext") fn.params -> ()
      | _ -> fail e.at "UPLC-BLASTER" "interval helper requires the validator's ScriptContext parameter" in
    let rec predicates (e : expr) = match e.node with
      | Binary ("&&",l,r) -> predicates l @ predicates r
      | Call ("plutus_starts_at_or_after",[ctx;deadline]) ->
          context_operand ctx; [B.start_ge (operand deadline)]
      | Call ("plutus_ends_before",[ctx;deadline]) ->
          context_operand ctx; [B.end_before (operand deadline)]
      | Binary (("==" | "!=" | "<" | "<=" | ">" | ">=" as op),l,r) ->
          [B.compare_predicate (operand l) (Option.get (B.comparison_of_string op)) (operand r)]
      | _ -> fail e.at "UPLC-BLASTER" "supported invariant predicates are integer comparisons, interval fences, and &&" in
    let theorems = List.filter_map (fun (p : pragma) ->
      if p.kind <> "blaster" then None else
      let name, e = invariant_payload p in
      Some { A.loc = cabol_loc p.at;
        node = { A.theorem_name = name; theorem_purpose = Some purpose;
          assume_valid_context = true; theorem_parameters = [];
          conclusion = A.BlasterAcceptsImplies (predicates e) } }) ast.pragmas in
    if theorems = [] then fail fn.at "UPLC-BLASTER" "no #pragma blaster invariant declarations";
    Ok (purpose, records, theorems)
  with Invalid d -> Error d
