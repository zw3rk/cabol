(* Test-library client for approved PC-03 (lane 88 r26).
   Built in-tree against the test-only [pascard_legacy_regression] library.
   Constructs and exhaustively matches [Lower.bound_operand] including
   [Op_datum_record] and [Lower.datum_record_shape]. The installed facade
   re-export is gone with the retired host-IR surface (its absence is
   pinned by test_pc03_installed_api.ml); both aliases below name the
   same test-only Lower. *)

module L = Pascard_legacy_regression.Lower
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
  let want = "record:beneficiary:0:GiftDatum:0:1:none" in
  if not (String.equal (classify_lower record_op) want) then (
    prerr_endline "pc03_testlib: Lower.Op_datum_record shape drift";
    exit 1);
  List.iter
    (fun op -> ignore (classify_lower op))
    [ L.Op_none; L.Op_datum ("deadline", 1); L.Op_redeemer ];
  print_endline "pc03 bound_operand test-lib client ok"
