(** Wave 4b-2d — Karda frontend surfaces for the Wave 4b IR.

    Every test compiles pure-K source (zero SQL / zero q words) through
    the real [Karda] route and runs the produced UPLC under pinned pluc
    at [-O3] and the labelled [-O1] build:

    - IR-0 [EFoldTree]: [PlutusV3.foldTree] tag-indexed lambda arms
      over a recursive [Data] tree (leaf / child / children), including
      the fused [TfChildList]+[EFold] boolean arm;
    - IR-1 byte comparisons: [<] [<=] [>] [>=] directly over byte-like
      scalars and ledger vectors, beyond the old 64-byte key limit;
    - IR-2 ledger collections & lists: the whole-field views
      [tx.inputs]/[tx.refinputs]/[tx.outputs]/[tx.withdrawals]/
      [tx.signatories]/[tx.redeemers]/[tx.datums], total
      [PlutusV3.listAt]/[PlutusV3.mapAt] (ledger-order map index),
      [|:] reverse, [,] cons/join, typed nil, [PlutusV3.matchList];
    - static higher-order lambda specialization: a named or anonymous
      callback passed to a helper monomorphises into an
      [H__spec_<n>] first-order [Cardano_ir.fn_decl];
    - the permanent SQL ban ([KARD-E1008]) and located refusals. *)

open OUnit2
open Karda_test_support

module D = Cabol_backend.Diagnostic

let hx b = hex_of_bytes b

let prelude = "imports:`PlutusV3;\n"

let spend_src ?(dty = "`data") ?(rty = "`data") body =
  prelude
  ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[" ^ dty ^ "; " ^ rty ^ "; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let spend_ctx ?votes ?wdrl ?mint ?dats ?red ?certs ?props ?(datum = uI 0)
    ?(redeemer = uI 0) ?(outputs = []) ?(inputs = [ spent_input ])
    ?(sigs = []) ?(range = range_all) () =
  ctx_of ~inputs ~outputs ~range ~sigs ~redeemer ?votes ?wdrl ?mint ?dats
    ?red ?certs ?props ~scriptinfo:(script_info ~datum SC.Spending 2) ()

let pay who n = txout (addr_pkh who) n [] None

let body_line = 3

(* ------------------------------------------------------------------ *)
(* IR-1: byte comparisons                                              *)
(* ------------------------------------------------------------------ *)

let test_byte_cmp _ =
  let a80 = Bytes.make 80 '\x61' and b80 = Bytes.make 80 '\x62' in
  let lit_a = "0x" ^ hx a80 and lit_b = "0x" ^ hx b80 in
  let p =
    progs ~path:"byte_cmp.karda"
      (spend_src ~rty:"`bytes"
         (Printf.sprintf
            "((r < %s) & (r <= %s) & (%s > r) & (r >= %s))" lit_b lit_a
            lit_b lit_a))
  in
  check_accept ~label:"byte-cmp/equal-limits" p
    (spend_ctx ~redeemer:(uB a80) ());
  check_reject ~label:"byte-cmp/above" p (spend_ctx ~redeemer:(uB (Bytes.make 80 '\x63')) ());
  (* Prefix order past 64 bytes: [a] < [a*80] and [a] <= [a]. *)
  let q =
    progs ~path:"byte_cmp_prefix.karda"
      (spend_src ~rty:"`bytes"
         (Printf.sprintf "((r < %s) & (r <= \"a\"))" lit_a))
  in
  check_accept ~label:"byte-cmp/prefix" q
    (spend_ctx ~redeemer:(uB (Bytes.of_string "a")) ());
  check_reject ~label:"byte-cmp/prefix-long-reject" q
    (spend_ctx ~redeemer:(uB a80) ());
  (* Vector byte order: every output pkh below the bound. *)
  let v =
    progs ~path:"byte_cmp_vec.karda"
      (spend_src
         (Printf.sprintf "&/ tx.out.pkh < %s" ("0x" ^ hx (Bytes.make 28 '\xff'))))
  in
  check_accept ~label:"byte-cmp/vector" v
    (spend_ctx ~outputs:[ pay seller_b 1; pay (key28 'Z') 2 ] ());
  check_reject ~label:"byte-cmp/vector-bound" v
    (spend_ctx ~outputs:[ pay (Bytes.make 28 '\xff') 1 ] ())

(* ------------------------------------------------------------------ *)
(* IR-2: whole ledger views + total indices                            *)
(* ------------------------------------------------------------------ *)

let test_ledger_views _ =
  (* tx.inputs: total index 0 is Some, index 9 is None. *)
  let p =
    progs ~path:"tx_inputs.karda"
      (spend_src
         "o: PlutusV3.listAt[tx.inputs; 0]; $[o.tag ~ `Some; 1b; 0b]")
  in
  check_accept ~label:"ledger/inputs0-some" p (spend_ctx ());
  check_reject ~label:"ledger/inputs0-none" p (spend_ctx ~inputs:[] ());
  let p9 =
    progs ~path:"tx_inputs9.karda"
      (spend_src
         "o: PlutusV3.listAt[tx.inputs; 9]; $[o.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"ledger/inputs9-none" p9 (spend_ctx ());
  (* tx.refinputs and tx.outputs whole views. *)
  let pr =
    progs ~path:"tx_refinputs.karda"
      (spend_src
         "o: PlutusV3.listAt[tx.refinputs; 0]; $[o.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"ledger/refinputs-none" pr (spend_ctx ());
  let po =
    progs ~path:"tx_outputs.karda"
      (spend_src
         "o: PlutusV3.listAt[tx.outputs; 0]; $[o.tag ~ `Some; 1b; 0b]")
  in
  check_accept ~label:"ledger/outputs0-some" po
    (spend_ctx ~outputs:[ pay seller_b 4 ] ());
  check_reject ~label:"ledger/outputs0-none" po (spend_ctx ~outputs:[] ());
  (* tx.signatories: the i-th signatory bytes, total-order checked. *)
  let ps =
    progs ~path:"tx_signatories.karda"
      (spend_src ~rty:"`pkh"
         "o: PlutusV3.listAt[tx.signatories; 0]; $[o.tag ~ `Some; o.v = r; 0b]")
  in
  check_accept ~label:"ledger/signatories-hit" ps
    (spend_ctx ~redeemer:(uB seller_b) ~sigs:[ seller_b ] ());
  check_reject ~label:"ledger/signatories-miss" ps
    (spend_ctx ~redeemer:(uB (key28 'Q')) ~sigs:[ seller_b ] ());
  (* tx.withdrawals: mapAt in ledger order (5 first, then 7). *)
  let cred a = uC 0 [ uB (key28 a) ] in
  let pw =
    progs ~path:"tx_withdrawals.karda"
      (spend_src
         "o0: PlutusV3.mapAt[tx.withdrawals; 0]; o1: PlutusV3.mapAt[tx.withdrawals; 1]; \
          $[o0.tag ~ `Some; (o0.v.v = 5) & $[o1.tag ~ `Some; o1.v.v = 7; 0b]; 0b]")
  in
  check_accept ~label:"ledger/withdrawals-order" pw
    (spend_ctx ~wdrl:[ (cred 'a', uI 5); (cred 'b', uI 7) ] ());
  check_reject ~label:"ledger/withdrawals-reversed" pw
    (spend_ctx ~wdrl:[ (cred 'b', uI 7); (cred 'a', uI 5) ] ());
  (* tx.redeemers: index 0 is the ledger-first entry, never the
     reversed last one. *)
  let pp =
    progs ~path:"tx_redeemers_map.karda"
      (spend_src
         "o: PlutusV3.mapAt[tx.redeemers; 0]; $[o.tag ~ `Some; o.v.v = PlutusV3.iData[11]; 0b]")
  in
  let red = uM [ (uI 1, uI 11); (uI 2, uI 22) ] in
  check_accept ~label:"ledger/redeemers-first" pp (spend_ctx ~red ());
  check_reject ~label:"ledger/redeemers-reversed" pp
    (spend_ctx ~red:(uM [ (uI 2, uI 22); (uI 1, uI 11) ]) ());
  (* tx.datums: index 0 key/value in ledger order. *)
  let h1 = Bytes.make 32 'D' and h2 = Bytes.make 32 'E' in
  let pd =
    progs ~path:"tx_datums_map.karda"
      (spend_src ~rty:"`bytes32"
         "o: PlutusV3.mapAt[tx.datums; 0]; $[o.tag ~ `Some; (o.v.k = r) & (o.v.v = PlutusV3.iData[31]); 0b]")
  in
  let dats = uM [ (uB h1, uI 31); (uB h2, uI 32) ] in
  check_accept ~label:"ledger/datums-first" pd
    (spend_ctx ~redeemer:(uB h1) ~dats ());
  check_reject ~label:"ledger/datums-key" pd
    (spend_ctx ~redeemer:(uB h2) ~dats ())

(* ------------------------------------------------------------------ *)
(* IR-2: pure list ops                                                 *)
(* ------------------------------------------------------------------ *)

let ints xs = U.DataList (List.map uI xs)

let test_list_ops _ =
  let dty = "PlutusV3.list[`int]" in
  (* Total index: in-range hits, out-of-range (and -1) are None. *)
  let at1 =
    progs ~path:"listat.karda"
      (spend_src ~dty
         "o: PlutusV3.listAt[d; 1]; $[o.tag ~ `Some; o.v = 20; 0b]")
  in
  check_accept ~label:"list/at1" at1 (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  check_reject ~label:"list/at1-wrong" at1
    (spend_ctx ~datum:(ints [ 10; 21; 30 ]) ());
  let at9 =
    progs ~path:"listat9.karda"
      (spend_src ~dty
         "o: PlutusV3.listAt[d; 9]; $[o.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"list/at9-none" at9
    (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  let atm =
    progs ~path:"listatneg.karda"
      (spend_src ~dty
         "o: PlutusV3.listAt[d; 0 - 1]; $[o.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"list/atneg-none" atm
    (spend_ctx ~datum:(ints [ 10 ]) ());
  (* Reverse: the |: verb and the listRev builtin agree. *)
  let rev =
    progs ~path:"listrev.karda"
      (spend_src ~dty "((|: d) @ 0) = 30")
  in
  check_accept ~label:"list/rev-head" rev (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  check_reject ~label:"list/rev-wrong" rev (spend_ctx ~datum:(ints [ 10; 20; 31 ]) ());
  let rev2 =
    progs ~path:"listrev2.karda"
      (spend_src ~dty "((PlutusV3.listRev[d]) @ 2) = 10")
  in
  check_accept ~label:"list/rev-builtin" rev2
    (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  (* Cons / append / join with the dyadic , verb. *)
  let cons =
    progs ~path:"listcons.karda"
      (spend_src ~dty "(((9 , d) @ 0) = 9) & (((d , 99) @ 3) = 99)")
  in
  check_accept ~label:"list/cons-append" cons
    (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  let join =
    progs ~path:"listjoin.karda"
      (spend_src ~dty
         "(((d , (7 , PlutusV3.nil[`int])) @ 3) = 7) & (((d , (7 , PlutusV3.nil[`int])) @ 0) = 10)")
  in
  check_accept ~label:"list/join" join (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  check_reject ~label:"list/join-wrong-len" join
    (spend_ctx ~datum:(ints [ 10; 20 ]) ());
  (* Typed nil: indexing it is None. *)
  let nil =
    progs ~path:"listnil.karda"
      (spend_src ~dty
         "o: PlutusV3.listAt[PlutusV3.nil[`int]; 0]; $[o.tag ~ `Some; 0b; 1b]")
  in
  check_accept ~label:"list/nil-none" nil (spend_ctx ~datum:(ints []) ());
  (* matchList: head-plus-sum on cons, the nil arm on empty. *)
  let ml =
    progs ~path:"matchlist.karda"
      (spend_src ~dty
         "PlutusV3.matchList[d; 0; {[h;t] h + (+/ t)}] = 60")
  in
  check_accept ~label:"list/match-cons" ml
    (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  check_reject ~label:"list/match-nil" ml (spend_ctx ~datum:(ints []) ());
  let mln =
    progs ~path:"matchlistnil.karda"
      (spend_src ~dty
         "PlutusV3.matchList[d; 0; {[h;t] h}] = 0")
  in
  check_accept ~label:"list/match-nil-arm" mln (spend_ctx ~datum:(ints []) ());
  check_reject ~label:"list/match-cons-arm" mln
    (spend_ctx ~datum:(ints [ 5 ]) ());
  (* Review #6: the nil arm must elaborate once, inside its own scope.
     A helper call whose argument atomizes ([myId[d @ 99]]) used to leak
     its hoisted let into the enclosing frame, so the unused nil arm was
     evaluated even on a nonempty list and rejected at index 99. *)
  let ml_src helper nil_arm =
    prelude ^ helper
    ^ "p:{[tx;d;r;own]\n  PlutusV3.matchList[d; " ^ nil_arm
    ^ "; {[h;t] h}] = 1 };\n"
    ^ "validator: PlutusV3.spending[PlutusV3.list[`int]; `data; p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  let ml_id =
    progs ~path:"matchlist_nil_helper.karda"
      (ml_src "myId:{[x] x};\n" "myId[d @ 99]")
  in
  check_accept ~label:"list/match-nil-helper-cons" ml_id
    (spend_ctx ~datum:(ints [ 1 ]) ());
  check_reject ~label:"list/match-nil-helper-other" ml_id
    (spend_ctx ~datum:(ints [ 2 ]) ());
  check_reject ~label:"list/match-nil-helper-nil" ml_id
    (spend_ctx ~datum:(ints []) ());
  (* Controls: the zero-parameter lambda and the plain index nil arms. *)
  let ml_lam =
    progs ~path:"matchlist_nil_lambda.karda"
      (ml_src "myId:{[x] x};\n" "{[] myId[d @ 99]}")
  in
  check_accept ~label:"list/match-nil-lambda-cons" ml_lam
    (spend_ctx ~datum:(ints [ 1 ]) ());
  check_reject ~label:"list/match-nil-lambda-nil" ml_lam
    (spend_ctx ~datum:(ints []) ());
  let ml_plain =
    progs ~path:"matchlist_nil_plain.karda" (ml_src "" "d @ 99")
  in
  check_accept ~label:"list/match-nil-plain-cons" ml_plain
    (spend_ctx ~datum:(ints [ 1 ]) ());
  check_reject ~label:"list/match-nil-plain-nil" ml_plain
    (spend_ctx ~datum:(ints []) ());
  (* A named zero-parameter lambda as the nil arm. *)
  let ml_named =
    progs ~path:"matchlist_named_nil.karda"
      (prelude
       ^ "z:{[] 0};\n"
       ^ "p:{[tx;d;r;own]\n  PlutusV3.matchList[d; z; {[h;t] h}] = 0 };\n"
       ^ "validator: PlutusV3.spending[PlutusV3.list[`int]; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"list/match-named-nil-arm" ml_named
    (spend_ctx ~datum:(ints []) ());
  check_reject ~label:"list/match-named-nil-cons" ml_named
    (spend_ctx ~datum:(ints [ 5 ]) ());
  (* Cons-arm analogue: an expression producing the cons lambda must
     elaborate once, inside the cons arm. [mkCons[d @ 99]] atomizes its
     argument while producing the lambda; that let must not escape and
     fire on the empty list, where the cons arm is unused. *)
  let ml_cons =
    progs ~path:"matchlist_cons_helper.karda"
      (prelude
       ^ "mkCons:{[xs] {[h;t] h}};\n"
       ^ "p:{[tx;d;r;own]\n  PlutusV3.matchList[d; 0; mkCons[d @ 99]] = 0 };\n"
       ^ "validator: PlutusV3.spending[PlutusV3.list[`int]; `data; p];\n"
       ^ "PlutusV3.export[`validator; validator];\n")
  in
  check_accept ~label:"list/match-cons-helper-nil" ml_cons
    (spend_ctx ~datum:(ints []) ());
  check_reject ~label:"list/match-cons-helper-cons" ml_cons
    (spend_ctx ~datum:(ints [ 5 ]) ())

(* ------------------------------------------------------------------ *)
(* IR-0: EFoldTree                                                     *)
(* ------------------------------------------------------------------ *)

let leaf n = uC 1 [ uI n ]
let wrap x = uC 2 [ x ]
let sum xs = uC 0 [ U.DataList xs ]

let tree_int = sum [ leaf 1; wrap (leaf 2); sum [ leaf 3; leaf 4 ] ]

let foldtree_src rty_ty arms body =
  spend_src
    (Printf.sprintf
       "PlutusV3.foldTree[d; `%s; %s] %s" rty_ty arms body)

let test_foldtree _ =
  let arms =
    "(1; (`leaf; v; `int); {[v] v}); \
     (2; (`child; s); {[s] s + 1}); \
     (0; (`children; children); {[children] +/ children})"
  in
  let p =
    progs ~path:"foldtree_int.karda" (foldtree_src "int" arms "= 11")
  in
  check_accept ~label:"foldtree/sum" p (spend_ctx ~datum:tree_int ());
  check_reject ~label:"foldtree/sum-wrong-total" p
    (spend_ctx ~datum:(sum [ leaf 1; leaf 2 ]) ());
  (* An unmatched tag fails closed at runtime. *)
  check_reject ~label:"foldtree/unknown-tag" p
    (spend_ctx ~datum:(uC 9 []) ());
  (* Boolean fusion: the children arm folds directly (&/ children). *)
  let barms =
    "(1; (`leaf; v; `int); {[v] v > 0}); \
     (2; (`child; s); {[s] s}); \
     (0; (`children; children); {[children] &/ children})"
  in
  let b =
    progs ~path:"foldtree_bool.karda" (foldtree_src "bool" barms "= 1b")
  in
  check_accept ~label:"foldtree/all-positive" b (spend_ctx ~datum:tree_int ());
  check_reject ~label:"foldtree/zero-leaf" b
    (spend_ctx ~datum:(sum [ leaf 1; leaf 0 ]) ())

(* ------------------------------------------------------------------ *)
(* Static higher-order lambda specialization                           *)
(* ------------------------------------------------------------------ *)

let ho_src extra body =
  prelude ^ extra
  ^ "p:{[tx;d;r;own]\n  " ^ body ^ " };\n"
  ^ "validator: PlutusV3.spending[`data; `data; p];\n"
  ^ "PlutusV3.export[`validator; validator];\n"

let spec_names src =
  match Cabol_karda.Karda.program_of_source ~path:"ho.karda" src with
  | Error ds -> assert_failure ("program_of_source failed: " ^ diag_text ds)
  | Ok prog ->
      List.map (fun (f : Cabol_backend.Cardano_ir.fn_decl) -> f.fn_name) prog.fns

let test_specialization _ =
  let defs =
    "apply2: {[x;f] f[f[x]]};\n"
    ^ "bump: {[x] x + 1};\n"
  in
  let src = ho_src defs "apply2[40; bump] = 42" in
  let names = spec_names src in
  assert_bool
    (Printf.sprintf "specialization emits H__spec_<n> (got [%s])"
       (String.concat "; " names))
    (List.exists
       (fun n ->
         String.length n > 8 && String.sub n 0 8 = "H__spec_")
       names);
  let p = progs ~path:"ho_apply2.karda" src in
  check_accept ~label:"spec/named-callback" p (spend_ctx ());
  let q =
    progs ~path:"ho_apply2_bad.karda" (ho_src defs "apply2[40; bump] = 43")
  in
  check_reject ~label:"spec/named-callback-wrong" q (spend_ctx ());
  (* An anonymous {[x] ...} callback specializes the same way. *)
  let anon = ho_src defs "apply2[40; {[x] x + 2}] = 44" in
  assert_bool "specialization emits H__spec_<n> for anonymous callbacks"
    (List.exists
       (fun n -> String.length n > 8 && String.sub n 0 8 = "H__spec_")
       (spec_names anon));
  check_accept ~label:"spec/anon-callback"
    (progs ~path:"ho_anon.karda" anon) (spend_ctx ());
  (* A helper over a decoded list with a per-element callback. *)
  let sumdefs =
    "sumWith: {[xs;f] +/ ({[e] f[e]}' xs)};\n"
    ^ "bump: {[x] x + 1};\n"
  in
  let ssrc =
    prelude ^ sumdefs
    ^ "p:{[tx;d;r;own]\n  sumWith[PlutusV3.list[`int] $ d; bump] = 63 };\n"
    ^ "validator: PlutusV3.spending[`data; `data; p];\n"
    ^ "PlutusV3.export[`validator; validator];\n"
  in
  assert_bool "specialization emits H__spec_<n> for the list helper"
    (List.exists
       (fun n -> String.length n > 8 && String.sub n 0 8 = "H__spec_")
       (spec_names ssrc));
  check_accept ~label:"spec/list-helper"
    (progs ~path:"ho_sumwith.karda" ssrc)
    (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ());
  check_reject ~label:"spec/list-helper-wrong"
    (progs ~path:"ho_sumwith_bad.karda"
       (prelude ^ sumdefs
        ^ "p:{[tx;d;r;own]\n  sumWith[PlutusV3.list[`int] $ d; bump] = 62 };\n"
        ^ "validator: PlutusV3.spending[`data; `data; p];\n"
        ^ "PlutusV3.export[`validator; validator];\n"))
    (spend_ctx ~datum:(ints [ 10; 20; 30 ]) ())

(* ------------------------------------------------------------------ *)
(* SQL ban + located refusals                                          *)
(* ------------------------------------------------------------------ *)

let refuses ~code ~contains label source =
  let d = compile_error ~path:(label ^ ".karda") source in
  assert_equal ~msg:(label ^ ": code (" ^ d.D.message ^ ")")
    ~printer:Fun.id code d.D.code;
  (match d.D.primary with
  | Some loc ->
      assert_equal ~msg:(label ^ ": line") ~printer:string_of_int body_line
        loc.D.line_start
  | None -> assert_failure (label ^ ": no location"));
  assert_bool
    (label ^ ": message mentions " ^ contains ^ ": " ^ d.D.message)
    (includes (d.D.message ^ Option.value ~default:"" d.D.help) contains)

let test_sql_ban _ =
  List.iteri
    (fun i w ->
      let d =
        compile_error ~path:"ban.karda" (spend_src (w ^ " = 1"))
      in
      assert_equal ~msg:(w ^ " banned") ~printer:Fun.id "KARD-E1008" d.D.code;
      ignore i)
    [ "SELECT"; "FROM"; "WHERE"; "BY"; "GROUP"; "ORDER"; "JOIN"; "TABLE";
      "ROW"; "SCHEMA"; "where" ]

let test_refusals _ =
  refuses ~code:"KARD-E1014" ~contains:"distinct" "foldtree-dup-tag"
    (spend_src
       "PlutusV3.foldTree[d; `int; (1; (`leaf; v; `int); {[v] v}); (1; (`leaf; v; `int); {[v] v})] = 0");
  refuses ~code:"KARD-E1020" ~contains:"must return" "foldtree-arm-type"
    (spend_src "PlutusV3.foldTree[d; `int; (1; (`leaf; v; `int); {[v] 1b})] = 0");
  refuses ~code:"KARD-E1014" ~contains:"binds" "foldtree-field-count"
    (spend_src
       "PlutusV3.foldTree[d; `int; (1; (`leaf; v; `int; `int); {[v] v})] = 0");
  refuses ~code:"KARD-E1014" ~contains:"two-parameter" "matchlist-arity"
    (spend_src ~dty:"PlutusV3.list[`int]"
       "PlutusV3.matchList[d; 0; {[h] h}] = 0");
  refuses ~code:"KARD-E1014" ~contains:"no parameters" "matchlist-nil-arity"
    (spend_src ~dty:"PlutusV3.list[`int]"
       "PlutusV3.matchList[d; {[x] x}; {[h;t] h}] = 0");
  refuses ~code:"KARD-E1020" ~contains:"needs a list" "listat-nonlist"
    (spend_src ~dty:"`int" "PlutusV3.listAt[d; 0] = d");
  refuses ~code:"KARD-E1020" ~contains:"needs a map" "mapat-nonmap"
    (spend_src "PlutusV3.mapAt[d; 0] = d");
  refuses ~code:"KARD-E1020" ~contains:"comparison needs" "bytecmp-mixed"
    (spend_src ~rty:"`bytes" "r < 1");
  refuses ~code:"KARD-E1024" ~contains:"reverse" "rev-nonlist"
    (spend_src ~dty:"`int" "(|: d) = 0")

(* BF-3: [xs , ys] concat order ([1;2] , [3;4] = [1;2;3;4]).        *)
let test_list_concat_order _ =
  let dty = "PlutusV3.list[`int]" in
  let ys = "(3 , (4 , PlutusV3.nil[`int]))" in
  let body =
    Printf.sprintf
      "(((d , %s) @ 0) = 1) & (((d , %s) @ 1) = 2) & (((d , %s) @ 2) = 3) \
       & (((d , %s) @ 3) = 4)"
      ys ys ys ys
  in
  let join = progs ~path:"listjoin_order.karda" (spend_src ~dty body) in
  check_accept ~label:"BF3 join order [1;2;3;4]" join
    (spend_ctx ~datum:(ints [ 1; 2 ]) ());
  check_reject ~label:"BF3 join order swapped left" join
    (spend_ctx ~datum:(ints [ 2; 1 ]) ());
  check_reject ~label:"BF3 join order reversed right" join
    (spend_ctx ~datum:(ints [ 1; 2; 4; 3 ]) ());
  (* Empty-operand edges of the same fold. *)
  let nil_r =
    progs ~path:"listjoin_nilr.karda"
      (spend_src ~dty "(((d , PlutusV3.nil[`int]) @ 1) = 2)")
  in
  check_accept ~label:"BF3 join with empty right" nil_r
    (spend_ctx ~datum:(ints [ 1; 2 ]) ());
  let nil_l =
    progs ~path:"listjoin_nill.karda"
      (spend_src ~dty "(((PlutusV3.nil[`int] , d) @ 0) = 1)")
  in
  check_accept ~label:"BF3 join with empty left" nil_l
    (spend_ctx ~datum:(ints [ 1; 2 ]) ())

(* BF-4: dispatch arms share one specialization registry.            *)
let dispatch_spec_src mint_body =
  prelude
  ^ "apply2: {[x;f] f[f[x]]};\n"
  ^ "bump: {[x] x + 1};\n"
  ^ "spendLogic: {[tx;d;r;own] apply2[40; bump] = 42};\n"
  ^ "mintLogic: {[tx;r;own] " ^ mint_body ^ "};\n"
  ^ "v: PlutusV3.dispatch[PlutusV3.spending[`data; `data; spendLogic]; \
     PlutusV3.minting[`data; mintLogic]];\n"
  ^ "PlutusV3.export[`v; v];\n"

let mint_ctx () =
  ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[] ~redeemer:(uI 0)
    ~scriptinfo:(script_info SC.Minting 1) ()

let spec_fn_names src =
  List.filter
    (fun n -> String.length n > 8 && String.sub n 0 8 = "H__spec_")
    (spec_names src)

let test_dispatch_specialization _ =
  (* Distinct callbacks per arm: two distinct [H__spec_<n>] decls, no
     [H__spec_1] collision (CIR-E-DUP). *)
  let src = dispatch_spec_src "apply2[40; {[x] x + 2}] = 44" in
  let names = spec_fn_names src in
  assert_equal ~msg:"BF4 distinct arm callbacks give 2 spec fns"
    ~printer:string_of_int 2 (List.length names);
  assert_equal ~msg:"BF4 spec fn names are distinct"
    ~printer:string_of_int 2
    (List.length (List.sort_uniq compare names));
  let p = progs ~path:"bf4_dispatch.karda" src in
  check_accept ~label:"BF4 dispatch spending arm" p (spend_ctx ());
  check_accept ~label:"BF4 dispatch minting arm" p (mint_ctx ());
  check_reject ~label:"BF4 dispatch minting wrong purpose datum" p
    (ctx_of ~inputs:[] ~outputs:[] ~range:range_all ~sigs:[]
       ~redeemer:(uI 0) ~scriptinfo:(script_info SC.Rewarding 1) ());
  (* Identical (helper, callback) in both arms: one shared decl. *)
  let src2 = dispatch_spec_src "apply2[40; bump] = 42" in
  let names2 = spec_fn_names src2 in
  assert_equal ~msg:"BF4 identical arm callbacks deduplicate to 1 spec fn"
    ~printer:string_of_int 1 (List.length names2);
  let p2 = progs ~path:"bf4_dispatch_same.karda" src2 in
  check_accept ~label:"BF4 dispatch same spending arm" p2 (spend_ctx ());
  check_accept ~label:"BF4 dispatch same minting arm" p2 (mint_ctx ())

let suite =
  "karda_wave4b2"
  >::: [
         "byte-cmp" >:: test_byte_cmp;
         "ledger-views" >:: test_ledger_views;
         "list-ops" >:: test_list_ops;
         "foldtree" >:: test_foldtree;
         "specialization" >:: test_specialization;
         "bf3-list-concat-order" >:: test_list_concat_order;
         "bf4-dispatch-specialization" >:: test_dispatch_specialization;
         "sql-ban" >:: test_sql_ban;
         "refusals" >:: test_refusals;
       ]

let () = run_test_tt_main suite
