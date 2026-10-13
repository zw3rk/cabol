(* External installed-library client for approved PC-03.
   Built against [cabol.pascard] after [dune build @install] with
   [-w +8 -warn-error +8]. Constructs and exhaustively matches
   [Lower.bound_operand] including [Op_datum_record] and
   [Lower.datum_record_shape]. The public facade redeclares the same
   constructors, so both surfaces are exercised independently. *)

module L = Cabol_pascard.Lower
module P = Cabol_pascard.Pascard
module Midnight_syntax = Cabol_pascard.Midnight_syntax
module Midnight_check = Cabol_pascard.Midnight_check

let classify_lower (op : L.bound_operand) =
  match op with
  | L.Op_none -> "none"
  | L.Op_datum (field, index) -> Printf.sprintf "datum:%s:%d" field index
  | L.Op_datum_subrange (field, index, _) ->
      Printf.sprintf "subrange:%s:%d" field index
  | L.Op_datum_record { field; index; record_shape; subrange } ->
      let subrange_tag = match subrange with None -> "none" | Some _ -> "some" in
      Printf.sprintf "record:%s:%d:%s:%d:%d:%s" field index
        record_shape.record_name record_shape.constr_tag record_shape.field_count
        subrange_tag
  | L.Op_redeemer -> "redeemer"

let classify_facade (op : P.Lower.bound_operand) =
  match op with
  | P.Lower.Op_none -> "none"
  | P.Lower.Op_datum (field, index) -> Printf.sprintf "datum:%s:%d" field index
  | P.Lower.Op_datum_subrange (field, index, _) ->
      Printf.sprintf "subrange:%s:%d" field index
  | P.Lower.Op_datum_record { field; index; record_shape; subrange } ->
      let subrange_tag = match subrange with None -> "none" | Some _ -> "some" in
      Printf.sprintf "record:%s:%d:%s:%d:%d:%s" field index
        record_shape.record_name record_shape.constr_tag record_shape.field_count
        subrange_tag
  | P.Lower.Op_redeemer -> "redeemer"

let () =
  (* These additive aliases expose the installed Midnight source frontend
     without changing the established Cardano Lower/Pascard client surface. *)
  ignore Midnight_syntax.parse;
  ignore Midnight_check.check;
  let shape : L.datum_record_shape =
    { record_name = "GiftDatum"; constr_tag = 0; field_count = 1 }
  in
  let record_op : L.bound_operand =
    L.Op_datum_record
      { field = "beneficiary"; index = 0; record_shape = shape; subrange = None }
  in
  let facade_shape : P.Lower.datum_record_shape =
    { record_name = "GiftDatum"; constr_tag = 0; field_count = 1 }
  in
  let facade_op : P.Lower.bound_operand =
    P.Lower.Op_datum_record
      {
        field = "beneficiary";
        index = 0;
        record_shape = facade_shape;
        subrange = None;
      }
  in
  let want = "record:beneficiary:0:GiftDatum:0:1:none" in
  if not (String.equal (classify_lower record_op) want) then (
    prerr_endline "pc03_installed: Lower.Op_datum_record shape drift";
    exit 1);
  if not (String.equal (classify_facade facade_op) want) then (
    prerr_endline "pc03_installed: Pascard.Lower.Op_datum_record shape drift";
    exit 1);
  List.iter
    (fun op -> ignore (classify_lower op))
    [ L.Op_none; L.Op_datum ("deadline", 1); L.Op_redeemer ];
  List.iter
    (fun op -> ignore (classify_facade op))
    [ P.Lower.Op_none; P.Lower.Op_datum ("deadline", 1); P.Lower.Op_redeemer ];
  print_endline "pc03 bound_operand install client ok"
