(** Wave 3f — bounded folds over the K surface.

    [PlutusV3.forRange] (bounded index loop, [EForRange]), [PlutusV3.mapFold]
    (fold over a decoded map, [EMapFold]), [PlutusV3.valueQty] and
    [PlutusV3.valueLovelace] (Data-level probes over a raw Value map,
    [EValueQty]/[EValueLovelace]). Behaviour runs under pluc at [-O3] and
    the labelled [-O1] build; misuse is a located checker refusal. *)

open OUnit2
open Karda_test_support

let prelude = "imports:`PlutusV3;\n"

(** A validator-level program (no datum/redeemer) whose logic is [body]. *)
let vsrc body =
  prelude ^ "p:{[tx]\n  " ^ body ^ "\n };\n"
  ^ "validator: PlutusV3.validator[p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let body_line = 3

let pay who n = txout (addr_pkh who) n [] None

let ctx ?(outputs = []) ?(inputs = [ spent_input ]) ?(sigs = [])
    ?(range = range_all) ?(redeemer = uI 0) () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer
    ~scriptinfo:(script_info ~datum:(uI 0) SC.Spending 2) ()

let probe body ~accept ~reject =
  let p = progs ~path:"range_fold.karda" (vsrc body) in
  List.iteri
    (fun i c -> check_accept ~label:(Printf.sprintf "range-fold [accept %d]" i) p c)
    accept;
  List.iteri
    (fun i c ->
      check_reject ~expect:[ req_fail ]
        ~label:(Printf.sprintf "range-fold [reject %d]" i) p c)
    reject

let test_for_range_sum _ =
  probe "PlutusV3.forRange[0; 5; 8; 0; {[a;i] a + i}] = 10"
    ~accept:[ ctx () ] ~reject:[];
  (* A non-zero base and an empty range (lo >= hi yields the init). *)
  probe "PlutusV3.forRange[3; 6; 8; 0; {[a;i] a + i}] = 12"
    ~accept:[ ctx () ] ~reject:[];
  probe "PlutusV3.forRange[5; 5; 8; 7; {[a;i] a + i}] = 7"
    ~accept:[ ctx () ] ~reject:[]

let test_for_range_indexed_lovelace _ =
  (* The index-carrying fold the packed-word installments needed: the
     first two outputs summed by position. *)
  let outputs = [ pay seller_b 3; pay seller_b 4; pay seller_b 9 ] in
  let p =
    progs ~path:"range_fold_idx.karda"
      (vsrc
         "PlutusV3.forRange[0; 2; 8; 0; {[a;i] a + (tx.out.lovelace @ i)}] = 7")
  in
  check_accept ~label:"range-fold/indexed" p (ctx ~outputs ());

  let q =
    progs ~path:"range_fold_idx2.karda"
      (vsrc
         "PlutusV3.forRange[0; 3; 8; 0; {[a;i] a + (tx.out.lovelace @ i)}] = 7")
  in
  check_reject ~expect:[ req_fail ] ~label:"range-fold/indexed-three" q
    (ctx ~outputs ())

let test_map_fold _ =
  let m =
    uM [ (uB (Bytes.of_string "a"), uI 3); (uB (Bytes.of_string "b"), uI 4) ]
  in
  let src =
    prelude ^ "M: PlutusV3.map[`bytes; `int];\n"
    ^ "p:{[tx;r;own]\n  (PlutusV3.mapFold[0; {[a;k;v] a + v}; M $ r] = 7) & ((PlutusV3.mapFold[1; {[a;k;v] a * v}; M $ r]) = 12)\n };\n"
    ^ "validator: PlutusV3.spending[`data; p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  let p = progs ~path:"map_fold.karda" src in
  let c = ctx ~redeemer:m () in
  check_accept ~label:"map-fold/sum-prod" p c

let test_value_probes _ =
  let pol = key28 'P' and tok = Bytes.of_string "TKN" in
  let outputs = [ txout (addr_pkh seller_b) 9 [ (pol, tok, 5) ] None ] in
  let src =
    prelude ^ "pol: 0x" ^ hex_of_bytes pol ^ ";\n"
    ^ "p:{[tx]\n  ((PlutusV3.valueQty[tx.out.val @ 0; pol; \"TKN\"]) = 5) & ((PlutusV3.valueQty[tx.out.val @ 0; pol; \"NOPE\"]) = 0) & ((PlutusV3.valueLovelace[tx.out.val @ 0]) = 9)\n };\n"
    ^ "validator: PlutusV3.validator[p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  let p = progs ~path:"value_probes.karda" src in
  check_accept ~label:"value/qty-lovelace" p (ctx ~outputs ());
  (* An output carrying no assets reads zero quantity and its lovelace. *)
  let bare = [ pay seller_b 9 ] in
  let q =
    progs ~path:"value_probes_bare.karda"
      (prelude ^ "pol: 0x" ^ hex_of_bytes pol ^ ";\n" ^ "p:{[tx]\n  ((PlutusV3.valueQty[tx.out.val @ 0; pol; \"TKN\"]) = 0) & ((PlutusV3.valueLovelace[tx.out.val @ 0]) = 9)\n };\n"
     ^ "validator: PlutusV3.validator[p];\n"
     ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"value/bare" q (ctx ~outputs:bare ())

(* ---- located refusals ---------------------------------------------- *)

let refuses ?(line = body_line) ~code ~contains label source =
  let d = compile_error ~path:(label ^ ".karda") source in
  assert_equal ~msg:(label ^ ": code (" ^ d.D.message ^ ")") ~printer:Fun.id
    code d.D.code;
  (match d.D.primary with
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int line
        loc.D.line_start
  | None -> assert_failure (label ^ ": no location"));
  assert_bool (label ^ ": message mentions " ^ contains ^ ": " ^ d.D.message)
    (includes (d.D.message ^ Option.value ~default:"" d.D.help) contains)

let test_refusals _ =
  refuses ~code:"KARD-E1014" ~contains:"bound" "forrange-bound-zero"
    (vsrc "PlutusV3.forRange[0; 5; 0; 0; {[a;i] a + i}] = 10");
  refuses ~code:"KARD-E1014" ~contains:"bound" "forrange-bound-huge"
    (vsrc "PlutusV3.forRange[0; 5; 4097; 0; {[a;i] a + i}] = 10");
  refuses ~code:"KARD-E1014" ~contains:"literal" "forrange-bound-computed"
    (vsrc "x: 8; PlutusV3.forRange[0; 5; x; 0; {[a;i] a + i}] = 10");
  refuses ~code:"KARD-E1014" ~contains:"two-parameter" "forrange-arity"
    (vsrc "PlutusV3.forRange[0; 5; 8; 0; {[a] a}] = 10");
  refuses ~code:"KARD-E1020" ~contains:"accumulator" "forrange-acc"
    (vsrc "PlutusV3.forRange[0; 5; 8; 0; {[a;i] 1b}] = 10");
  refuses ~line:4 ~code:"KARD-E1014" ~contains:"three-parameter" "mapfold-arity"
    (prelude
   ^ "M: PlutusV3.map[`bytes; `int];\n"
     ^ "p:{[tx;r;own]\n  PlutusV3.mapFold[0; {[a;k] a}; M $ r] = 0\n };\n"
     ^ "validator: PlutusV3.spending[`data; p];\n"
     ^ "PlutusV3.export[`validator; validator];\n");
  refuses ~code:"KARD-E1020" ~contains:"map" "mapfold-nomap"
    (vsrc "PlutusV3.mapFold[0; {[a;k;v] a + v}; 0] = 0");
  refuses ~code:"KARD-E1014" ~contains:"value" "valueqty-arity"
    (vsrc "PlutusV3.valueQty[tx.out.val @ 0; 0x] = 0")

let suite =
  "range_fold"
  >::: [
         "for-range-sum" >:: test_for_range_sum;
         "for-range-indexed-lovelace" >:: test_for_range_indexed_lovelace;
         "map-fold" >:: test_map_fold;
         "value-probes" >:: test_value_probes;
         "refusals" >:: test_refusals;
       ]

let () = run_test_tt_main suite
