(** reg_H2_set88_writes_bytestring — 2026-09-12 review H2.

    Original repro: [SET <88> TO TRUE] wrote [VString] while the condition
    reader matches only [VInt]/[VByteString] — a guaranteed runtime fault on
    every branch test of the condition name. The writer must emit the
    representation the reader accepts. *)

open OUnit2
open Cabol_cps.Cps_ast

let parse source =
  match Cabol_parser.Parse.parse_string ~filename:"reg-h2.cabol" source with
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

let contains_vstring term =
  let hit = ref false in
  walk (function TValue (VString _) -> hit := true | _ -> ()) term;
  !hit

let contains_vbytestring term =
  let hit = ref false in
  walk (function TValue (VByteString _) -> hit := true | _ -> ()) term;
  !hit

let set88_source =
  {|
IDENTIFICATION DIVISION.
CONTRACT-ID. review-set88.

ENVIRONMENT DIVISION.
CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.

DATA DIVISION.
WORKING-STORAGE SECTION.
01 WS-FLAG PIC X VALUE SPACE.
88 IS-OK VALUE "Y".

PROCEDURE DIVISION.
    MAIN.
        SET IS-OK TO TRUE.
        GO-BACK.

END CONTRACT review-set88.
|}

let test_h2_set88_not_vstring _ =
  let cps = transform set88_source in
  assert_bool "SET 88 TO TRUE must not write VString"
    (not (contains_vstring cps.body));
  assert_bool "SET 88 TO TRUE writes VByteString (or VInt) for the reader"
    (contains_vbytestring cps.body)

let () =
  run_test_tt_main
    ("reg-h2-set88-writes-bytestring"
    >::: [ "H2 SET 88 not VString" >:: test_h2_set88_not_vstring ])
