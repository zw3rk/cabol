(* reg_WOB_hygiene — DEFECT-REMEDIATION-PACKET-2026-09-27 WO-B (low items).

   Structural/value unit tests for the CPS-side hygiene defects:
   - DEF-B-13: pic_length is end-anchored, case-insensitive, and counts
     trailing category characters. *)

open OUnit2

(* ------------------------------------------------------------------ *)
(* DEF-B-13                                                            *)
(* ------------------------------------------------------------------ *)

(* Pre-fix, a single anchored regex matched only an uppercase [9X](n)
   prefix: "9(8)X" reported 8 (trailing X ignored), and a lowercase
   "x(4)" never matched and fell to the length-1 floor — corrupting the
   record-layout offsets build_field_map computes from pic_length. *)
let test_b13_pic_length_cases _ =
  let len = Cabol_cps.Redefines_utils.pic_length in
  let cases =
    [ ("9(8)", 8);       (* plain repeat *)
      ("X(10)", 10);     (* alphanumeric repeat *)
      ("999", 3);        (* expanded run *)
      ("XXX", 3);        (* expanded run, non-numeric *)
      ("99X99", 5);      (* mixed categories sum: 2+1+2 (L12 comment said 4; the picture is 5 positions) *)
      ("9(8)X", 9);      (* trailing category must count (DEF-B-13) *)
      ("9(4)X(2)", 6);   (* two repeat groups *)
      ("x(4)", 4);       (* lowercase (DEF-B-13) *)
      ("9v9", 2);        (* lowercase picture chars *)
      ("S9(4)V99", 6);   (* sign/point occupy no storage *)
      ("A(3)", 3);       (* alphabetic *)
    ]
  in
  List.iter
    (fun (pic, expected) ->
       assert_equal ~printer:string_of_int expected (len pic)
         ~msg:(Printf.sprintf "DEF-B-13: pic_length %S" pic))
    cases

let suite =
  "reg-wob-hygiene" >::: [
    "B-13: pic_length is anchored, case-insensitive, counts trailing cats"
      >:: test_b13_pic_length_cases;
  ]

let () = run_test_tt_main suite
