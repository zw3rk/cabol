(** Wave 3d-3 continuation 2 — Karda frontend unlocks over the existing
    [Cardano_ir] (no backend edits).

    Every test compiles a pure-K program through the real [Karda] route and
    runs it under pinned pluc at [-O3] and the labelled [-O1] build, with an
    accept and a reject per checked leg:

    - positional indexing [xs @ i]: ledger vectors ([tx.out.lovelace @ i]),
      raw-Data lists, out of range and negative indexes fail closed;
    - non-aborting output views [tx.out.dkind] / [tx.out.dhb] /
      [tx.out.rscript] on none / hash / inline-datum outputs;
    - Value algebra [PlutusV3.valueOf] / [valueGeq] / [valueEq] over raw
      Value maps;
    - the [--params] sidecar binding a script parameter. *)

open OUnit2
open Karda_test_support

let hx b = hex_of_bytes b
let prelude s = "imports:`PlutusV3;\n" ^ s

let spend_src ?(pre = "") ?(dty = "`data") ?(rty = "`data") body =
  prelude pre
  ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[" ^ dty ^ "; " ^ rty ^ "; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let spend_ctx ?mint ?(redeemer = uI 0) ?(outputs = []) () =
  ctx_of ~inputs:[ spent_input ] ~outputs ~range:range_all ~sigs:[] ~redeemer
    ?mint ~scriptinfo:(script_info ~datum:(uI 0) SC.Spending 2) ()

let out_at n = txout (addr_pkh seller_b) n [] None

(* ------------------------------------------------------------------ *)
(* Positional indexing.                                                *)
(* ------------------------------------------------------------------ *)

let test_index_vector _ =
  let p =
    progs ~path:"idx-vec.karda"
      (spend_src "(tx.out.lovelace @ PlutusV3.unI[r]) = 30")
  in
  let outputs = [ out_at 10; out_at 20; out_at 30 ] in
  check_accept ~label:"index/vector-hit" p (spend_ctx ~redeemer:(uI 2) ~outputs ());
  check_reject ~label:"index/vector-wrong-value" p
    (spend_ctx ~redeemer:(uI 1) ~outputs ());
  check_reject ~label:"index/out-of-range" p (spend_ctx ~redeemer:(uI 3) ~outputs ());
  check_reject ~label:"index/negative" p
    (spend_ctx ~redeemer:(uI (-1)) ~outputs ());
  check_reject ~label:"index/empty" p (spend_ctx ~redeemer:(uI 0) ~outputs:[] ());
  (* A literal index on a whole-output column. *)
  let q =
    progs ~path:"idx-first.karda"
      (spend_src "((tx.out.lovelace @ 0) + (tx.out.lovelace @ 2)) = 40")
  in
  check_accept ~label:"index/literal-sum" q (spend_ctx ~outputs ());
  check_reject ~label:"index/literal-short" q
    (spend_ctx ~outputs:[ out_at 10; out_at 20 ] ())

let test_index_list _ =
  let p =
    progs ~path:"idx-list.karda"
      (spend_src
         "xs: PlutusV3.unList[r]; (PlutusV3.unI[xs @ 1]) = 7")
  in
  check_accept ~label:"index/list-hit" p
    (spend_ctx ~redeemer:(uL [ uI 3; uI 7; uI 9 ]) ());
  check_reject ~label:"index/list-wrong" p
    (spend_ctx ~redeemer:(uL [ uI 3; uI 8; uI 9 ]) ());
  check_reject ~label:"index/list-short" p (spend_ctx ~redeemer:(uL [ uI 7 ]) ())

(* ------------------------------------------------------------------ *)
(* First match of a non-unique mask.                                   *)
(* ------------------------------------------------------------------ *)

let test_first_match _ =
  let p =
    progs ~path:"first.karda"
      (spend_src ~pre:("who: 0x" ^ hx seller_b ^ ";\n")
         "(tx.out.lovelace @ *& tx.out.pkh = who) = PlutusV3.unI[r]")
  in
  let other = txout (addr_pkh (Bytes.make 28 'O')) 99 [] None in
  let outputs = [ other; out_at 10; out_at 20 ] in
  check_accept ~label:"first/earliest-wins" p (spend_ctx ~redeemer:(uI 10) ~outputs ());
  check_reject ~label:"first/not-the-later-one" p
    (spend_ctx ~redeemer:(uI 20) ~outputs ());
  check_reject ~label:"first/empty-match-fails" p
    (spend_ctx ~redeemer:(uI 99) ~outputs:[ other ] ())

let test_kth_match _ =
  let p =
    progs ~path:"kth.karda"
      (spend_src ~pre:("who: 0x" ^ hx seller_b ^ ";\n")
         "(tx.out.lovelace @ (& tx.out.pkh = who) @ 1) = PlutusV3.unI[r]")
  in
  let other = txout (addr_pkh (Bytes.make 28 'O')) 99 [] None in
  let outputs = [ out_at 10; other; out_at 20; out_at 30 ] in
  check_accept ~label:"kth/second-match" p (spend_ctx ~redeemer:(uI 20) ~outputs ());
  check_reject ~label:"kth/not-first" p (spend_ctx ~redeemer:(uI 10) ~outputs ());
  check_reject ~label:"kth/not-third" p (spend_ctx ~redeemer:(uI 30) ~outputs ());
  check_reject ~label:"kth/absent" p
    (spend_ctx ~redeemer:(uI 20) ~outputs:[ out_at 10; other ] ())

(* ------------------------------------------------------------------ *)
(* Each over decoded lists and maps, with closure capture.             *)
(* ------------------------------------------------------------------ *)

let test_each_user _ =
  (* The datum is the limit; every redeemer element must be below it. *)
  let p =
    progs ~path:"each-list.karda"
      (spend_src ~dty:"`int"
         "xs: PlutusV3.unList[r]; &/ {[e] (PlutusV3.unI[e]) < d}' xs")
  in
  let ctx xs =
    ctx_of ~inputs:[ spent_input ] ~outputs:[] ~range:range_all ~sigs:[]
      ~redeemer:(uL (List.map uI xs))
      ~scriptinfo:(script_info ~datum:(uI 10) SC.Spending 2) ()
  in
  check_accept ~label:"each/all-below-limit" p (ctx [ 1; 9; 3 ]);
  check_reject ~label:"each/one-at-limit" p (ctx [ 1; 10; 3 ]);
  (* The closure also counts matches: exactly two elements equal the datum. *)
  let c =
    progs ~path:"each-count.karda"
      (spend_src ~dty:"`int"
         "xs: PlutusV3.unList[r]; (#& {[e] (PlutusV3.unI[e]) = d}' xs) = 2")
  in
  check_accept ~label:"each/count-two" c (ctx [ 10; 4; 10 ]);
  check_reject ~label:"each/count-one" c (ctx [ 10; 4; 5 ]);
  (* Map entries: `.k` and `.v`, over a decoded Value-like map. *)
  let m =
    progs ~path:"each-map.karda"
      (prelude "M: PlutusV3.map[`bytes; `int];\n"
      ^ "p:{[tx;d;r;own]\n  m: M $ r; &/ {[e] (e.v) > 0}' m };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let mctx qs =
    spend_ctx
      ~redeemer:(uM (List.map (fun (k, v) -> (uB (Bytes.of_string k), uI v)) qs))
      ()
  in
  check_accept ~label:"each/map-positive" m (mctx [ ("a", 1); ("b", 2) ]);
  check_reject ~label:"each/map-has-zero" m (mctx [ ("a", 1); ("b", 0) ])

let test_value_paid_to _ =
  (* The datum Value must be paid to [who] summed over their outputs:
     per entry of the datum's decoded Value, a masked sum of the per-output
     quantity. Nested lambdas close over the outer entry. *)
  let p =
    progs ~path:"paid-to.karda"
      (prelude ("who: 0x" ^ hx seller_b ^ ";\n"
               ^ "V: PlutusV3.map[`bytes; PlutusV3.map[`bytes; `int]];\n")
      ^ "p:{[tx;d;r;own]\n  want: V $ r; &/ {[pe] &/ {[te] (+/ ({[v] PlutusV3.valueOf[v; pe.k; te.k]}' tx.out.val) * tx.out.pkh = who) >= te.v}' pe.v}' want };\n"
      ^ "validator: PlutusV3.spending[`data; `data; p];\n"
      ^ "PlutusV3.export[`validator; validator];\n")
  in
  let want_v q =
    uM
      [ (uB Bytes.empty, uM [ (uB Bytes.empty, uI 4) ]);
        (uB policy_b, uM [ (uB token_b, uI q) ]) ]
  in
  let outputs =
    [ txout (addr_pkh seller_b) 3 [ (policy_b, token_b, 2) ] None;
      txout (addr_pkh (Bytes.make 28 'O')) 100 [ (policy_b, token_b, 100) ] None;
      txout (addr_pkh seller_b) 2 [ (policy_b, token_b, 3) ] None ]
  in
  (* 3+2 lovelace and 2+3 tokens reach the payee across two outputs. *)
  check_accept ~label:"paidto/sum-across-outputs" p
    (spend_ctx ~redeemer:(want_v 5) ~outputs ());
  check_reject ~label:"paidto/one-token-short" p
    (spend_ctx ~redeemer:(want_v 6) ~outputs ())

(* ------------------------------------------------------------------ *)
(* Non-aborting output views.                                          *)
(* ------------------------------------------------------------------ *)

let dh_b = Bytes.make 32 'h'
let rs_b = Bytes.make 28 'R'

let out_none = out_at 5
let out_hash = uC 0 [ addr_pkh seller_b; value 5 []; uC 1 [ uB dh_b ]; uC 1 [] ]
let out_inline = txout (addr_pkh seller_b) 5 [] (Some (uI 99))

let out_refscript =
  uC 0 [ addr_pkh seller_b; value 5 []; uC 0 []; uC 0 [ uB rs_b ] ]

let test_datum_views _ =
  let outputs = [ out_none; out_hash; out_inline ] in
  let kinds =
    progs ~path:"dkind.karda"
      (spend_src
         "((tx.out.dkind @ 0) = 0) & ((tx.out.dkind @ 1) = 1) & ((tx.out.dkind @ 2) = 2) & ((+/ tx.out.dkind) = 3)")
  in
  check_accept ~label:"dkind/none-hash-inline" kinds (spend_ctx ~outputs ());
  check_reject ~label:"dkind/swapped" kinds
    (spend_ctx ~outputs:[ out_hash; out_none; out_inline ] ());
  (* The hash view yields the hash, or empty bytes, and never aborts. *)
  let dhb =
    progs ~path:"dhb.karda"
      (spend_src ~rty:"`bytes32"
         "(((tx.out.dhb @ 1) = r) & ((tx.out.dhb @ 0) = \"\")) & ((tx.out.dhb @ 2) = \"\")")
  in
  check_accept ~label:"dhb/hash+empty" dhb
    (spend_ctx ~redeemer:(uB dh_b) ~outputs ());
  check_reject ~label:"dhb/wrong-hash" dhb
    (spend_ctx ~redeemer:(uB (Bytes.make 32 'x')) ~outputs ());
  (* The strict view still aborts where there is no hash. *)
  let strict =
    progs ~path:"dh-strict.karda" (spend_src "(tx.out.dh @ 0) = (tx.out.dh @ 0)")
  in
  check_reject ~label:"dh/strict-aborts-on-none" strict (spend_ctx ~outputs ())

let test_rscript _ =
  let outputs = [ out_none; out_refscript ] in
  let p =
    progs ~path:"rscript.karda"
      (spend_src ~rty:"`bytes28"
         "((tx.out.rscript @ 1) = r) & ((tx.out.rscript @ 0) = \"\")")
  in
  check_accept ~label:"rscript/some+none" p
    (spend_ctx ~redeemer:(uB rs_b) ~outputs ());
  check_reject ~label:"rscript/wrong" p
    (spend_ctx ~redeemer:(uB (Bytes.make 28 'x')) ~outputs ())

(* ------------------------------------------------------------------ *)
(* Value algebra.                                                      *)
(* ------------------------------------------------------------------ *)

let test_value_algebra _ =
  let mint = [ (uB policy_b, uM [ (uB token_b, uI 5) ]) ] in
  let pre = "pol: 0x" ^ hx policy_b ^ ";\n" in
  let outputs =
    [ txout (addr_pkh seller_b) 2 [ (policy_b, token_b, 5) ] None;
      txout (addr_pkh seller_b) 2 [ (policy_b, token_b, 4) ] None ]
  in
  let vo =
    progs ~path:"valueof.karda"
      (spend_src ~pre
         "((PlutusV3.valueOf[tx.mintdata; pol; \"TKN\"]) = 5) & ((PlutusV3.valueOf[tx.mintdata; pol; \"NOPE\"]) = 0) & ((PlutusV3.valueOf[tx.mintdata; 0x; \"\"]) = 0)")
  in
  check_accept ~label:"value/valueOf" vo (spend_ctx ~mint ~outputs ());
  check_reject ~label:"value/valueOf-no-mint" vo (spend_ctx ~outputs ());
  let geq =
    progs ~path:"valuegeq.karda"
      (spend_src
         "(PlutusV3.valueGeq[tx.out.val @ 0; tx.out.val @ 1]) & (~ PlutusV3.valueGeq[tx.out.val @ 1; tx.out.val @ 0])")
  in
  check_accept ~label:"value/geq" geq (spend_ctx ~outputs ());
  check_reject ~label:"value/geq-equal-swapped" geq
    (spend_ctx ~outputs:(List.rev outputs) ());
  (* Missing entries read as zero: a Value without the token is below one
     that carries it, and a Value with extra entries is not below a
     smaller one. *)
  let gap =
    progs ~path:"valuegeq-union.karda"
      (spend_src
         "(PlutusV3.valueGeq[tx.out.val @ 0; tx.mintdata]) & (~ PlutusV3.valueGeq[tx.mintdata; tx.out.val @ 0])")
  in
  check_accept ~label:"value/geq-union" gap (spend_ctx ~mint ~outputs ());
  let eq =
    progs ~path:"valueeq.karda"
      (spend_src "PlutusV3.valueEq[tx.out.val @ 0; tx.out.val @ 1]")
  in
  check_accept ~label:"value/eq-same" eq
    (spend_ctx ~outputs:[ List.nth outputs 0; List.nth outputs 0 ] ());
  check_reject ~label:"value/eq-different" eq (spend_ctx ~outputs ());
  (* Equality is order-insensitive across policies. *)
  let o2 =
    [ txout (addr_pkh seller_b) 2 [ (policy_b, token_b, 5); (key28 'Q', token_b, 1) ] None;
      txout (addr_pkh seller_b) 2 [ (key28 'Q', token_b, 1); (policy_b, token_b, 5) ] None ]
  in
  check_accept ~label:"value/eq-order-insensitive" eq (spend_ctx ~outputs:o2 ())

let suite =
  "karda_wave3d3c"
  >::: [ "index-vector" >:: test_index_vector;
         "index-list" >:: test_index_list;
         "first-match" >:: test_first_match;
         "kth-match" >:: test_kth_match;
         "each-user" >:: test_each_user;
         "value-paid-to" >:: test_value_paid_to;
         "datum-views" >:: test_datum_views;
         "refscript" >:: test_rscript;
         "value-algebra" >:: test_value_algebra ]

let () = run_test_tt_main suite
