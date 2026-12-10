(** reg_H3_dynamic_call_bytestring — 2026-09-12 review H3.

    Original repro: dynamic CALL dispatch compared a bytestring target via
    [PEqualsByteString] against a [VString] (UPLC [String]) literal, so every
    dispatch faulted and GAP-M8 could not work end to end. The comparison
    must use [VByteString]. *)

open OUnit2
open Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-h3.cabol" source with
  | Ok prog -> prog
  | Error err ->
      assert_failure ("parse: " ^ Cabol_parser.Parse.format_error err)

let transform source = Cabol_cps.Transform.transform_program (parse source)

let rec walk f term =
  f term;
  match term with
  | TLocated (_, t) -> walk f t
  | TLet (_, e1, e2) | TLetCont (_, _, e1, e2) -> walk f e1; walk f e2
  | TIf (c, t, e) -> walk f c; walk f t; walk f e
  | TSelect (e, _) | THalt e -> walk f e
  | TApp (fn, args) -> walk f fn; List.iter (walk f) args
  | TContApp (_, args) | TPrimApp (_, args, _) -> List.iter (walk f) args
  | TConstr (_, fields) -> List.iter (walk f) fields
  | TCase (s, branches) -> walk f s; List.iter (walk f) branches
  | TValue _ | TVar _ | TError _ -> ()

let contains_vbytestring term =
  let hit = ref false in
  walk (function TValue (VByteString _) -> hit := true | _ -> ()) term;
  !hit

let equals_bytestring_uses_vstring term =
  let hit = ref false in
  walk
    (function
      | TPrimApp (PEqualsByteString, args, _) ->
          List.iter
            (function TValue (VString _) -> hit := true | _ -> ())
            args
      | _ -> ())
    term;
  !hit

let call_dyn_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-call.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-NAME PIC X(8) VALUE "sha2_256".
01 WS-IN PIC X(8) VALUE "abcdefgh".
01 WS-OUT PIC X(32).

PROCEDURE DIVISION.
    MAIN.
        CALL WS-NAME USING WS-IN RETURNING WS-OUT.
        GO-BACK.

END CONTRACT review-call.
|}

let test_h3_dynamic_call_bytestring _ =
  let cps = transform call_dyn_source in
  assert_bool "dynamic CALL must not compare PEqualsByteString against VString"
    (not (equals_bytestring_uses_vstring cps.body));
  assert_bool "dynamic CALL compares against VByteString"
    (contains_vbytestring cps.body)

let () =
  run_test_tt_main
    ("reg-h3-dynamic-call-bytestring"
    >::: [ "H3 dynamic CALL VByteString" >:: test_h3_dynamic_call_bytestring ])
