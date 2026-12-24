(** Wave 4b-2c battery: CardaLog surfaces for the Wave 4b IR.

    Coverage: IR-0 structurally decreasing tree predicates
    ([EFoldTree] via declared recursive functor schemas, direct-child
    and child-list recursion through [foldl_list] steps/list helpers,
    static descent refusal), IR-1 byte comparisons ([@<] family and
    [bytes_lt/2] family), IR-2 ledger collections and pure list ops
    ([tx_redeemers/2], [tx_datums/4] generators, [[]]/[[H|T]] terms and
    patterns, [reverse/2], [nth0/3]/[list_at/3], [map_at/4] in exact
    ledger order), and static meta-predicate specialization
    ([call/…] clones [H__spec_<n>]). Every positive case runs at -O3
    and labelled -O1 through pinned pluc. *)

open OUnit2
open Clog_support

let prelude name =
  Printf.sprintf ":- module(%s, [spend/1]).\n:- use_module(cardano_plutus_v3).\n" name

let spend_head_r =
  "spend(script_context(Tx, Redeemer, spending_script(_, just(Datum))))"

let owner_b = Bytes.make 28 'S'
let any_range = interval (bound neginf true) (bound posinf true)

let ctx ?(inputs = []) ?(outputs = []) ?(sigs = []) ?(redeemers = [])
    ?(datums = []) ?(wdrl = []) ?(datum = uC 0 []) ?(redeemer = uC 0 []) () =
  ctx_of ~inputs ~outputs ~range:any_range ~sigs ~redeemer ~datums ~redeemers
    ~wdrl ~scriptinfo:(scriptinfo_spending spent_ref datum) ()

let hexrep c n =
  let b = Buffer.create (2 * n) in
  for _ = 1 to n do
    Buffer.add_string b (Printf.sprintf "%02x" c)
  done;
  Buffer.contents b

let refused ~code body =
  let ds = compile_errors ~filename:"w4b.clog" (prelude "neg" ^ body) in
  assert_bool
    (Printf.sprintf "expected %s for %S, got %s" code body (diag_text ds))
    (has_code code ds)

(* ------------------------------------------------------------------ *)
(* IR-1: byte comparisons.                                            *)
(* ------------------------------------------------------------------ *)

let test_bytes_compare _ =
  let src =
    prelude "bcmp" ^ spend_head_r ^ " :-\n"
    ^ "    tx_output(Tx, _, O),\n    out_pkh(O, W),\n"
    ^ "    W @< pkh('" ^ hexrep 0x54 28 ^ "').\n"
  in
  let p = progs ~filename:"bcmp.clog" src in
  let out who = txout (addr_pkh who) 100 [] None in
  check_accept ~label:"S.. < T.. (@<)" p (ctx ~outputs:[ out owner_b ] ());
  check_reject ~label:"T.. not < T.. (@<)" p (ctx ~outputs:[ out (Bytes.make 28 'T') ] ());
  (* Named forms, both directions and the inclusive bound. *)
  let src2 =
    prelude "bcmp2" ^ spend_head_r ^ " :-\n"
    ^ "    tx_output(Tx, _, O),\n    out_pkh(O, W),\n"
    ^ "    bytes_gte(W, pkh('" ^ hexrep 0x53 28 ^ "')),\n"
    ^ "    bytes_lt(W, pkh('" ^ hexrep 0x54 28 ^ "')).\n"
  in
  let p2 = progs ~filename:"bcmp2.clog" src2 in
  check_accept ~label:"S.. in [S.., T..) (named)" p2
    (ctx ~outputs:[ out owner_b ] ());
  check_reject ~label:"R.. below S.. (named)" p2
    (ctx ~outputs:[ out (Bytes.make 28 'R') ] ());
  check_reject ~label:"T.. not below T.. (named)" p2
    (ctx ~outputs:[ out (Bytes.make 28 'T') ] ());
  (* Symmetric operand order and the @>= / @=< spellings. *)
  let src3 =
    prelude "bcmp3" ^ spend_head_r ^ " :-\n"
    ^ "    tx_output(Tx, _, O),\n    out_pkh(O, W),\n"
    ^ "    pkh('" ^ hexrep 0x52 28 ^ "') @=< W,\n"
    ^ "    W @> pkh('" ^ hexrep 0x52 28 ^ "'),\n"
    ^ "    bytes_lte(W, bytes('" ^ hexrep 0x53 28 ^ "')).\n"
  in
  let p3 = progs ~filename:"bcmp3.clog" src3 in
  check_accept ~label:"R.. @=< S.. @> R.., S.. bytes_lte" p3
    (ctx ~outputs:[ out owner_b ] ());
  check_reject ~label:"R.. not > R.." p3
    (ctx ~outputs:[ out (Bytes.make 28 'R') ] ());
  (* Static refusals: integer operands are not byte comparisons. *)
  refused ~code:"CLOG-E3204"
    (spend_head_r ^ " :- X is 1, Y is 2, X @< Y.\n");
  refused ~code:"CLOG-E3204"
    (spend_head_r ^ " :- X is 1, bytes_lt(X, X).\n")

(* ------------------------------------------------------------------ *)
(* IR-2: ledger collections, generators, list terms and pure ops.     *)
(* ------------------------------------------------------------------ *)

let lock_decl = ":- data lock/1 = [lock(integer) -> constr(0)].\n"

let test_ledger_collections _ =
  let purp_a = uC 7 [ uI 1 ] and purp_b = uC 8 [ uI 2 ] in
  let red_a = uC 0 [ uI 11 ] and red_b = uC 0 [ uI 22 ] in
  (* tx_redeemers/2 + map_at/4 in exact ledger order. *)
  let src =
    prelude "lred" ^ lock_decl ^ spend_head_r ^ " :-\n"
    ^ "    tx_redeemers(Tx, Reds),\n    map_at(Reds, 1, _, R1),\n"
    ^ "    decode_data(R1, lock(N)),\n    N =:= 22.\n"
  in
  let p = progs ~filename:"lred.clog" src in
  let both = [ (purp_a, red_a); (purp_b, red_b) ] in
  check_accept ~label:"map_at index 1 is second ledger redeemer" p
    (ctx ~redeemers:both ());
  check_reject ~label:"map_at index 1 with one redeemer" p
    (ctx ~redeemers:[ (purp_a, red_a) ] ());
  let src0 =
    prelude "lred0" ^ lock_decl ^ spend_head_r ^ " :-\n"
    ^ "    tx_redeemers(Tx, Reds),\n    map_nth0(Reds, 0, _, R0),\n"
    ^ "    decode_data(R0, lock(N)),\n    N =:= 11.\n"
  in
  let p0 = progs ~filename:"lred0.clog" src0 in
  check_accept ~label:"map_nth0 index 0 is first ledger redeemer" p0
    (ctx ~redeemers:both ());
  check_reject ~label:"ledger order is not reversed" p0
    (ctx ~redeemers:[ (purp_b, red_b); (purp_a, red_a) ] ());
  (* tx_redeemer/4 generator fold over the redeemer map. *)
  let srcg =
    prelude "lredg" ^ lock_decl ^ spend_head_r ^ " :-\n"
    ^ "    sum_all(N, (tx_redeemer(Tx, _, _, R), decode_data(R, lock(N))), T),\n"
    ^ "    T =:= 33.\n"
  in
  let pg = progs ~filename:"lredg.clog" srcg in
  check_accept ~label:"tx_redeemer sum 11+22" pg (ctx ~redeemers:both ());
  check_reject ~label:"tx_redeemer sum wrong" pg
    (ctx ~redeemers:[ (purp_a, red_a) ] ());
  (* tx_datums/2 bind + tx_datum/4 generator. *)
  let hash_b = Bytes.make 32 'D' in
  let datum = uC 0 [ uI 5 ] in
  let srcd =
    prelude "ldat" ^ lock_decl ^ spend_head_r ^ " :-\n"
    ^ "    tx_datums(Tx, Ds),\n    map_at(Ds, 0, _, D0),\n"
    ^ "    decode_data(D0, lock(N)),\n    N =:= 5.\n"
  in
  let pd = progs ~filename:"ldat.clog" srcd in
  check_accept ~label:"tx_datums map_at 0" pd
    (ctx ~datums:[ (uB hash_b, datum) ] ());
  check_reject ~label:"tx_datums empty" pd (ctx ());
  let srcdg =
    prelude "ldatg" ^ lock_decl ^ spend_head_r ^ " :-\n"
    ^ "    count_all(I, tx_datum(Tx, I, _, _), C),\n    C =:= 1.\n"
  in
  let pdg = progs ~filename:"ldatg.clog" srcdg in
  check_accept ~label:"tx_datum count 1" pdg
    (ctx ~datums:[ (uB hash_b, datum) ] ());
  check_reject ~label:"tx_datum count 0" pdg (ctx ());
  (* tx_withdrawals/2 + map_at/4 value. *)
  let cred = uC 0 [ uC 0 [ uB owner_b ] ] in
  let srcw =
    prelude "lwdr" ^ spend_head_r ^ " :-\n"
    ^ "    tx_withdrawals(Tx, Ws),\n    map_at(Ws, 0, _, Amt),\n"
    ^ "    Amt =:= 777.\n"
  in
  let pw = progs ~filename:"lwdr.clog" srcw in
  check_accept ~label:"tx_withdrawals map_at value" pw
    (ctx ~wdrl:[ (cred, uI 777) ] ());
  check_reject ~label:"tx_withdrawals wrong amount" pw
    (ctx ~wdrl:[ (cred, uI 1) ] ());
  (* tx_inputs/2 + nth0/3, tx_outputs/2 + list_at/3, tx_signatories/2. *)
  let inp7 = txin 7 (txout (addr_pkh owner_b) 1 [] None) in
  let srcin =
    prelude "linp" ^ spend_head_r ^ " :-\n"
    ^ "    tx_inputs(Tx, Ins),\n    nth0(Ins, 1, In),\n"
    ^ "    in_out_ref_idx(In, Ix),\n    Ix =:= 7.\n"
  in
  let pin = progs ~filename:"linp.clog" srcin in
  check_accept ~label:"tx_inputs nth0 second input idx 7" pin
    (ctx ~inputs:[ txin 3 (txout (addr_pkh owner_b) 1 [] None); inp7 ] ());
  check_reject ~label:"tx_inputs nth0 out of range" pin
    (ctx ~inputs:[ inp7 ] ());
  let srcout =
    prelude "lout" ^ spend_head_r ^ " :-\n"
    ^ "    tx_outputs(Tx, Outs),\n    list_at(Outs, 0, O),\n"
    ^ "    out_lovelace(O, L),\n    L =:= 42.\n"
  in
  let pout = progs ~filename:"lout.clog" srcout in
  check_accept ~label:"tx_outputs list_at 0 lovelace" pout
    (ctx ~outputs:[ txout (addr_pkh owner_b) 42 [] None ] ());
  check_reject ~label:"tx_outputs list_at wrong lovelace" pout
    (ctx ~outputs:[ txout (addr_pkh owner_b) 1 [] None ] ());
  let srcsig =
    prelude "lsig" ^ spend_head_r ^ " :-\n"
    ^ "    tx_signatories(Tx, Sigs),\n    nth0(Sigs, 0, K),\n"
    ^ "    K = pkh('" ^ hexrep 0x53 28 ^ "').\n"
  in
  let psig = progs ~filename:"lsig.clog" srcsig in
  check_accept ~label:"tx_signatories nth0 signer" psig
    (ctx ~sigs:[ owner_b ] ());
  check_reject ~label:"tx_signatories other signer" psig
    (ctx ~sigs:[ Bytes.make 28 'Z' ] ());
  (* map_at/3 pair form binds the whole entry (here discarded). *)
  let srcp3 =
    prelude "lred3" ^ spend_head_r ^ " :-\n"
    ^ "    tx_redeemers(Tx, Reds),\n    map_at(Reds, 0, _).\n"
  in
  let pp3 = progs ~filename:"lred3.clog" srcp3 in
  check_accept ~label:"map_at/3 on nonempty redeemers" pp3
    (ctx ~redeemers:[ (uC 7 [], uC 0 []) ] ());
  check_reject ~label:"map_at/3 on empty redeemers" pp3 (ctx ());
  (* tx_ref_inputs/2 whole-list bind (fixture has none). *)
  let srcref =
    prelude "lref" ^ spend_head_r ^ " :-\n"
    ^ "    tx_ref_inputs(Tx, Refs),\n    length(Refs, 0).\n"
  in
  let pref = progs ~filename:"lref.clog" srcref in
  check_accept ~label:"tx_ref_inputs length 0" pref (ctx ())

let test_list_terms _ =
  (* Construction, cons pattern destructure, reverse, nth0. *)
  let src =
    prelude "lists" ^ spend_head_r ^ " :-\n"
    ^ "    Xs = [3, 1, 2],\n    reverse(Xs, Rs),\n"
    ^ "    Rs = [H|T], H =:= 2,\n"
    ^ "    nth0(T, 0, V), V =:= 1,\n"
    ^ "    list_at(Xs, 2, W), W =:= 2,\n"
    ^ "    length(Xs, 3).\n"
  in
  let p = progs ~filename:"lists.clog" src in
  check_accept ~label:"list construction/cons/reverse/nth0" p (ctx ());
  let src_bad =
    prelude "listsb" ^ spend_head_r ^ " :-\n"
    ^ "    Xs = [3, 1, 2],\n    reverse(Xs, Rs),\n"
    ^ "    Rs = [H|_], H =:= 3.\n"
  in
  let pb = progs ~filename:"listsb.clog" src_bad in
  check_reject ~label:"reverse head is not original head" pb (ctx ());
  (* [] and [O|_] patterns over a ledger list. *)
  let srcp =
    prelude "lpat" ^ spend_head_r ^ " :-\n"
    ^ "    tx_outputs(Tx, [O|Rest]),\n    out_lovelace(O, L),\n    L =:= 9,\n"
    ^ "    length(Rest, 1).\n"
  in
  let pp = progs ~filename:"lpat.clog" srcp in
  let o9 = txout (addr_pkh owner_b) 9 [] None in
  let o1 = txout (addr_pkh owner_b) 1 [] None in
  check_accept ~label:"[O|Rest] pattern, rest length 1" pp
    (ctx ~outputs:[ o9; o1 ] ());
  check_reject ~label:"[O|Rest] on empty" pp (ctx ~outputs:[] ());
  check_reject ~label:"[O|Rest] rest length wrong" pp
    (ctx ~outputs:[ o9 ] ());
  let srcn =
    prelude "lnil" ^ spend_head_r ^ " :-\n    tx_outputs(Tx, []).\n"
  in
  let pn = progs ~filename:"lnil.clog" srcn in
  check_accept ~label:"[] pattern on empty outputs" pn (ctx ~outputs:[] ());
  check_reject ~label:"[] pattern on nonempty outputs" pn
    (ctx ~outputs:[ o1 ] ());
  (* Cons construction over a bound tail variable. *)
  let srcc =
    prelude "lcons" ^ spend_head_r ^ " :-\n"
    ^ "    K = pkh('" ^ hexrep 0x53 28 ^ "'),\n"
    ^ "    tx_signatories(Tx, Sigs),\n    All = [K|Sigs],\n"
    ^ "    nth0(All, 0, First),\n"
    ^ "    First = pkh('" ^ hexrep 0x53 28 ^ "'),\n"
    ^ "    length(All, 2).\n"
  in
  let pc = progs ~filename:"lcons.clog" srcc in
  check_accept ~label:"[K|Sigs] cons over bound tail" pc
    (ctx ~sigs:[ owner_b ] ());
  check_reject ~label:"[K|Sigs] length wrong with no signatories" pc
    (ctx ~sigs:[] ())

(* ------------------------------------------------------------------ *)
(* IR-0: EFoldTree tree predicates.                                   *)
(* ------------------------------------------------------------------ *)

let tree_decl =
  ":- data tree/0 = [leaf(integer) -> constr(0), \
   node(list(tree)) -> constr(1)].\n"

let leaf n = uC 0 [ uI n ]
let node children = uC 1 [ uL children ]

let test_tree_det _ =
  let src =
    prelude "tsum" ^ tree_decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T),\n    sum_tree(T, S),\n    S =:= 16.\n"
    ^ "sum_tree(leaf(N), S) :- S is N.\n"
    ^ "sum_tree(node(Children), S) :- sum_children(Children, S).\n"
    ^ "sum_children(Children, S) :-\n"
    ^ "    foldl_list(add_child, Children, 0, S).\n"
    ^ "add_child(_, Elem, Acc0, Acc) :-\n"
    ^ "    sum_tree(Elem, R),\n    Acc is Acc0 + R.\n"
  in
  let p = progs ~filename:"tsum.clog" src in
  let tree = node [ leaf 1; node [ leaf 2; leaf 30 ]; leaf 4 ] in
  (* 1 + 2 + 30 + 4 = 37; use a tree summing to the required 16 too. *)
  check_accept ~label:"tree sum nested = 16" p
    (ctx ~datum:(node [ leaf 1; node [ leaf 2 ]; leaf 13 ]) ());
  check_reject ~label:"tree sum 37 <> 16" p (ctx ~datum:tree ());
  check_reject ~label:"unmatched tree tag fails closed" p
    (ctx ~datum:(uC 5 []) ());
  check_accept ~label:"single leaf tree" p (ctx ~datum:(leaf 16) ())

let test_tree_bool _ =
  (* Bool tree predicate: existential descent over a child list
     (list_elem/3 over the TfChildList binder). *)
  let src =
    prelude "tany" ^ tree_decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T),\\+ any_neg(T).\n"
    ^ "any_neg(leaf(N)) :- N < 0.\n"
    ^ "any_neg(node(Children)) :-\n"
    ^ "    list_elem(Children, _, C), any_neg(C).\n"
  in
  let p = progs ~filename:"tany.clog" src in
  check_accept ~label:"no negative leaf" p
    (ctx ~datum:(node [ leaf 1; node [ leaf 2 ] ]) ());
  check_reject ~label:"deep negative leaf" p
    (ctx ~datum:(node [ leaf 1; node [ leaf 0; leaf (-2) ] ]) ());
  check_reject ~label:"negative leaf root" p (ctx ~datum:(leaf (-3)) ())

let test_tree_direct_child _ =
  (* Direct-child recursion (TfChild) through a bare recursive field. *)
  let decl =
    ":- data dtree/0 = [dleaf(integer) -> constr(0), \
     dfork(integer, dtree) -> constr(1)].\n"
  in
  let src =
    prelude "tdir" ^ decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T),\n    dsum(T, S),\n    S =:= 12.\n"
    ^ "dsum(dleaf(N), S) :- S is N.\n"
    ^ "dsum(dfork(N, Child), S) :- dsum(Child, R), S is N + R.\n"
  in
  let p = progs ~filename:"tdir.clog" src in
  let tree = uC 1 [ uI 5; uC 1 [ uI 4; uC 0 [ uI 3 ] ] ] in
  check_accept ~label:"direct-child chain sum 5+4+3" p
    (ctx ~datum:tree ());
  check_reject ~label:"direct-child chain wrong sum" p
    (ctx ~datum:(uC 1 [ uI 5; uC 0 [ uI 3 ] ]) ())

let test_tree_direct_foldl _ =
  let src =
    prelude "tcnt" ^ tree_decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T),\n    count_leaves(T, C),\n    C =:= 3.\n"
    ^ "count_leaves(leaf(_), 1).\n"
    ^ "count_leaves(node(Children), C) :-\n"
    ^ "    foldl_list(count_step, Children, 0, C).\n"
    ^ "count_step(_, Elem, Acc0, Acc) :-\n"
    ^ "    count_leaves(Elem, R),\n    Acc is Acc0 + R.\n"
  in
  let p = progs ~filename:"tcnt.clog" src in
  check_accept ~label:"direct foldl count leaves = 3" p
    (ctx ~datum:(node [ leaf 0; node [ leaf 0; leaf 0 ] ]) ());
  check_reject ~label:"direct foldl count leaves <> 3" p
    (ctx ~datum:(node [ leaf 0 ]) ())

let test_tree_negatives _ =
  (* Child list passed whole as the recursive argument: not descent. *)
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), sum_tree(T, _).\n"
    ^ "sum_tree(leaf(N), S) :- S is N.\n"
    ^ "sum_tree(node(Children), S) :- sum_tree(Children, S).\n");
  (* Leaf payload passed as the recursive argument: not descent. *)
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), sum_tree(T, _).\n"
    ^ "sum_tree(leaf(N), S) :- S is N.\n"
    ^ "sum_tree(node(Children), S) :- sum_tree(leaf(S), S).\n");
  (* Recursion under negation is non-stratified (E3201 precedes the
     descent check). *)
  refused ~code:"CLOG-E3201"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), all_pos(T).\n"
    ^ "all_pos(leaf(N)) :- N > 0.\n"
    ^ "all_pos(node(Children)) :- \\+ all_pos(node(Children)).\n");
  (* Ordinary unbounded recursion keeps CLOG-E2815. *)
  refused ~code:"CLOG-E2815"
    (spend_head_r ^ " :- a(Tx).\na(Tx) :- a(Tx).\n")

(* ------------------------------------------------------------------ *)
(* Static meta-predicate specialization.                              *)
(* ------------------------------------------------------------------ *)

let test_meta _ =
  (* Direct static call. *)
  let k1 = Bytes.make 28 'K' in
  let src =
    prelude "meta1" ^ spend_head_r ^ " :-\n"
    ^ "    call(pays_big, Tx, pkh('" ^ hexrep 0x4b 28 ^ "')).\n"
    ^ "pays_big(Tx, Who) :-\n"
    ^ "    tx_output(Tx, _, O), out_pkh(O, Who), out_lovelace(O, A), A >= 10.\n"
  in
  let p = progs ~filename:"meta1.clog" src in
  let out who n = txout (addr_pkh who) n [] None in
  let _ = k1 in
  check_accept ~label:"call(pays_big) direct" p
    (ctx ~outputs:[ out owner_b 3; out (Bytes.make 28 'K') 10 ] ());
  check_reject ~label:"call(pays_big) none big enough" p
    (ctx ~outputs:[ out (Bytes.make 28 'K') 9 ] ());
  (* Helper meta-predicate with a closure argument (specialized clone). *)
  let src2 =
    prelude "meta2"
    ^ ":- data own/1 = [own(pkh) -> constr(0)].\n"
    ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, own(Who)),\n"
    ^ "    sum_over(total_paid(Who), Tx, T),\n    T >= 100.\n"
    ^ "sum_over(Pred, Tx, Total) :- call(Pred, Tx, Total).\n"
    ^ "total_paid(Base, Tx, Total) :-\n"
    ^ "    sum_all(A, (tx_output(Tx, _, O), out_pkh(O, Base), \
       out_lovelace(O, A)), Total).\n"
  in
  let p2 = progs ~filename:"meta2.clog" src2 in
  let datum = uC 0 [ uB owner_b ] in
  check_accept ~label:"sum_over(total_paid(Who)) closure" p2
    (ctx ~datum ~outputs:[ out owner_b 60; out owner_b 50 ] ());
  check_reject ~label:"sum_over closure below threshold" p2
    (ctx ~datum ~outputs:[ out owner_b 60 ] ());
  (* Bool meta helper used under negation inside the helper. *)
  let src3 =
    prelude "meta3" ^ spend_head_r ^ " :-\n"
    ^ "    must_not_hold(pays_big, Tx, pkh('" ^ hexrep 0x4b 28 ^ "')).\n"
    ^ "must_not_hold(Pred, Tx, Who) :- \\+ call(Pred, Tx, Who).\n"
    ^ "pays_big(Tx, Who) :-\n"
    ^ "    tx_output(Tx, _, O), out_pkh(O, Who), out_lovelace(O, A), A >= 10.\n"
  in
  let p3 = progs ~filename:"meta3.clog" src3 in
  check_accept ~label:"must_not_hold accepts when absent" p3
    (ctx ~outputs:[ out (Bytes.make 28 'K') 9 ] ());
  check_reject ~label:"must_not_hold rejects when present" p3
    (ctx ~outputs:[ out (Bytes.make 28 'K') 10 ] ());
  (* Dynamic goals and variable meta arguments are refused. *)
  refused ~code:"CLOG-E2813" (spend_head_r ^ " :- call(G).\n");
  refused ~code:"CLOG-E2813"
    (spend_head_r ^ " :- run(G, Tx).\n"
    ^ "run(Pred, Tx) :- call(Pred, Tx).\n")

(* ------------------------------------------------------------------ *)

(* BF-5: a recursive EFoldTree call cannot modify a non-tree `in`
   argument (the fold would silently substitute the root value). *)
let test_tree_non_tree_in_arg _ =
  let decl =
    ":- data dtree/0 = [dleaf(integer) -> constr(0), \
     dfork(integer, dtree) -> constr(1)].\n"
  in
  let entry = spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n" in
  (* Direct-child recursion with a modified non-tree argument. *)
  refused ~code:"CLOG-E3202"
    (decl ^ entry
    ^ "eval(N, dleaf(M), R) :- R is N + M.\n"
    ^ "eval(N, dfork(_, Child), R) :- N1 is N - 1, eval(N1, Child, R).\n");
  (* Step-mediated recursion (foldl_list step) with a modified
     non-tree argument threaded through the closure. *)
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- foldl_list(step(N), Children, 0, R).\n"
    ^ "step(N, _, Elem, Acc0, Acc) :-\n"
    ^ "    N1 is N - 1, eval(N1, Elem, X), Acc is Acc0 + X.\n");
  (* BF-5 bypass shape 1: a derived (or literal) closure extra at the
     foldl_list call site, even though the step passes its own closure
     parameter unchanged to the recursive call. *)
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :-\n"
    ^ "    N1 is N - 1, foldl_list(step(N1), Children, 0, R).\n"
    ^ "step(X, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(X, Elem, V), Acc is Acc0 + V.\n");
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- foldl_list(step(0), Children, 0, R).\n"
    ^ "step(X, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(X, Elem, V), Acc is Acc0 + V.\n");
  (* Shape 1 through a list helper: the tree clause passes a derived
     value to the helper, and a second variant where the helper's own
     fold supplies a literal instead of its parameter. *)
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :-\n"
    ^ "    N1 is N - 1, sum_kids(N1, Children, R).\n"
    ^ "sum_kids(K, Children, R) :- foldl_list(step(K), Children, 0, R).\n"
    ^ "step(X, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(X, Elem, V), Acc is Acc0 + V.\n");
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- sum_kids(N, Children, R).\n"
    ^ "sum_kids(K, Children, R) :- foldl_list(step(0), Children, 0, R).\n"
    ^ "step(X, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(X, Elem, V), Acc is Acc0 + V.\n");
  (* BF-5 bypass shape 2: the step substitutes its accumulator (or
     index) head parameter for the tree predicate's non-tree `in`
     argument instead of its closure extra. *)
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- foldl_list(step(N), Children, 0, R).\n"
    ^ "step(_, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(Acc0, Elem, V), Acc is Acc0 + V.\n");
  refused ~code:"CLOG-E3202"
    (tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 8.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- foldl_list(step(N), Children, 0, R).\n"
    ^ "step(_, I, Elem, Acc0, Acc) :-\n"
    ^ "    eval(I, Elem, V), Acc is Acc0 + V.\n");
  (* BF-5 bypass shape 3: a direct self-call where the non-tree `in`
     head parameter is a compound pattern, so a tree field variable
     was accepted by the old head-variable fallback. *)
  refused ~code:"CLOG-E3202"
    (":- data pair/2 = [p(integer, integer) -> constr(0)].\n"
    ^ ":- data dtree/0 = [dleaf(integer) -> constr(0), dfork(pair, dtree) -> constr(1)].\n"
    ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), eval(p(3, 0), T, R), R =:= 8.\n"
    ^ "eval(p(A, _), dleaf(M), R) :- R is A + M.\n"
    ^ "eval(p(_, _), dfork(P, Child), R) :- eval(P, Child, R).\n");
  (* A literal in the non-tree `in` position is likewise not the
     exact head parameter variable. *)
  refused ~code:"CLOG-E3202"
    (decl ^ entry
    ^ "eval(N, dleaf(M), R) :- R is N + M.\n"
    ^ "eval(_, dfork(_, Child), R) :- eval(0, Child, R).\n");
  (* Unchanged non-tree argument: admitted, evaluates normally. *)
  let src =
    prelude "tbf5" ^ decl ^ entry
    ^ "eval(N, dleaf(M), R) :- R is N + M.\n"
    ^ "eval(N, dfork(_, Child), R) :- eval(N, Child, R).\n"
  in
  let p = progs ~filename:"tbf5.clog" src in
  check_accept ~label:"BF5 unchanged N through direct child" p
    (ctx ~datum:(uC 1 [ uI 0; uC 0 [ uI 5 ] ]) ());
  check_reject ~label:"BF5 unchanged N wrong leaf" p
    (ctx ~datum:(uC 1 [ uI 0; uC 0 [ uI 6 ] ]) ());
  (* Unchanged non-tree argument through a foldl_list step closure and
     through a list helper: admitted, evaluates normally. With the
     entry's N = 3, the node [leaf(1), leaf(2)] sums (3+1) + (3+2) = 9. *)
  let src_fold =
    prelude "tbf5f" ^ tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 9.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- foldl_list(step(N), Children, 0, R).\n"
    ^ "step(X, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(X, Elem, V), Acc is Acc0 + V.\n"
  in
  let pf = progs ~filename:"tbf5f.clog" src_fold in
  check_accept ~label:"BF5 unchanged N through foldl_list step" pf
    (ctx ~datum:(node [ leaf 1; leaf 2 ]) ());
  check_reject ~label:"BF5 unchanged N foldl_list wrong sum" pf
    (ctx ~datum:(node [ leaf 1 ]) ());
  let src_helper =
    prelude "tbf5h" ^ tree_decl
    ^ spend_head_r ^ " :-\n    decode_data(Datum, T), eval(3, T, R), R =:= 9.\n"
    ^ "eval(N, leaf(M), R) :- R is N + M.\n"
    ^ "eval(N, node(Children), R) :- sum_kids(N, Children, R).\n"
    ^ "sum_kids(K, Children, R) :- foldl_list(step(K), Children, 0, R).\n"
    ^ "step(X, _, Elem, Acc0, Acc) :-\n"
    ^ "    eval(X, Elem, V), Acc is Acc0 + V.\n"
  in
  let ph = progs ~filename:"tbf5h.clog" src_helper in
  check_accept ~label:"BF5 unchanged N through list helper" ph
    (ctx ~datum:(node [ leaf 1; leaf 2 ]) ());
  check_reject ~label:"BF5 unchanged N list helper wrong sum" ph
    (ctx ~datum:(node [ leaf 1 ]) ())

(* Review #2: tree fields go through ordinary head unification, so a
   repeated field variable (or a field variable already bound by another
   head parameter) is an equality test, never a shadowing rebind. *)
let test_tree_field_unification _ =
  let src =
    prelude "trep" ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), valid(T, R), R =:= 1.\n"
    ^ ":- data rtree/0 = [rleaf(integer,integer) -> constr(0), \
       rnode(rtree) -> constr(1)].\n"
    ^ "valid(rleaf(X,X), 1).\n"
    ^ "valid(rnode(C), R) :- valid(C, R).\n"
  in
  let p = progs ~filename:"trep.clog" src in
  let rleaf a b = uC 0 [ uI a; uI b ] in
  let rnode c = uC 1 [ c ] in
  check_accept ~label:"repeat-field equal" p (ctx ~datum:(rleaf 1 1) ());
  check_reject ~label:"repeat-field unequal" p (ctx ~datum:(rleaf 1 2) ());
  check_reject ~label:"repeat-field nested unequal" p
    (ctx ~datum:(rnode (rleaf 1 2)) ());
  check_accept ~label:"repeat-field nested equal" p
    (ctx ~datum:(rnode (rleaf 2 2)) ());
  check_reject ~label:"repeat-field arity mismatch" p
    (ctx ~datum:(uC 0 [ uI 1 ]) ());
  (* Field variable already bound by an earlier head parameter. *)
  let src2 =
    prelude "trep2" ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), valid2(1, T, R), R =:= 1.\n"
    ^ ":- data ptree/0 = [pleaf(integer) -> constr(0), \
       pnode(ptree) -> constr(1)].\n"
    ^ "valid2(N, pleaf(N), 1).\n"
    ^ "valid2(N, pnode(C), R) :- valid2(N, C, R).\n"
  in
  let p2 = progs ~filename:"trep2.clog" src2 in
  let pleaf n = uC 0 [ uI n ] in
  let pnode c = uC 1 [ c ] in
  check_accept ~label:"repeat-parameter equal" p2 (ctx ~datum:(pleaf 1) ());
  check_reject ~label:"repeat-parameter unequal" p2 (ctx ~datum:(pleaf 2) ());
  check_reject ~label:"repeat-parameter nested unequal" p2
    (ctx ~datum:(pnode (pleaf 2)) ());
  check_accept ~label:"repeat-parameter nested equal" p2
    (ctx ~datum:(pnode (pleaf 1)) ());
  (* Repeated direct-child field variable. *)
  let src3 =
    prelude "trep3" ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), valid3(T, R), R =:= 3.\n"
    ^ ":- data ctree/0 = [cleaf(integer) -> constr(0), \
       cpair(ctree,ctree) -> constr(1)].\n"
    ^ "valid3(cleaf(X), X).\n"
    ^ "valid3(cpair(C,C), R) :- valid3(C, R).\n"
  in
  let p3 = progs ~filename:"trep3.clog" src3 in
  let cleaf n = uC 0 [ uI n ] in
  let cpair a b = uC 1 [ a; b ] in
  check_accept ~label:"repeat-child equal" p3
    (ctx ~datum:(cpair (cleaf 3) (cleaf 3)) ());
  check_reject ~label:"repeat-child unequal" p3
    (ctx ~datum:(cpair (cleaf 3) (cleaf 4)) ());
  (* Boolean tree mode: the same unification test fails closed. *)
  let src4 =
    prelude "trep4" ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), validb(T).\n"
    ^ ":- data btree/0 = [bleaf(integer,integer) -> constr(0), \
       bnode(btree) -> constr(1)].\n"
    ^ "validb(bleaf(X,X)) :- X > 0.\n"
    ^ "validb(bnode(C)) :- validb(C).\n"
  in
  let p4 = progs ~filename:"trep4.clog" src4 in
  let bleaf a b = uC 0 [ uI a; uI b ] in
  let bnode c = uC 1 [ c ] in
  check_accept ~label:"repeat-field bool equal" p4 (ctx ~datum:(bleaf 1 1) ());
  check_reject ~label:"repeat-field bool unequal" p4
    (ctx ~datum:(bleaf 1 2) ());
  check_accept ~label:"repeat-field bool nested equal" p4
    (ctx ~datum:(bnode (bleaf 2 2)) ())

(* Review #2: a tree fold step runs in a fresh clause scope and its index
   argument matches the fold's real zero-based index (not a same-named
   caller variable, and not absent). Closure extras still pass through. *)
let test_tree_fold_index _ =
  (* No caller variable named I: the step index must still be bound. *)
  let src =
    prelude "tix" ^ tree_decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), sumtree(T, S), S =:= 6.\n"
    ^ "sumtree(leaf(X), X).\n"
    ^ "sumtree(node(Children), S) :- foldl_list(step, Children, 0, S).\n"
    ^ "step(I, Elem, A, B) :- sumtree(Elem, N), B is A + N + I.\n"
  in
  let p = progs ~filename:"tix.clog" src in
  check_accept ~label:"fold index bound without caller I" p
    (ctx ~datum:(node [ leaf 2; leaf 3 ]) ());
  check_reject ~label:"fold index counted (2+0 <> 6)" p
    (ctx ~datum:(node [ leaf 2 ]) ());
  check_reject ~label:"fold index plain sum 5 <> 6" p
    (ctx ~datum:(node [ leaf 2; leaf 2 ]) ());
  (* Caller field named I must not leak into the step scope. *)
  let decl =
    ":- data itree/0 = [ileaf(integer) -> constr(0), \
     inode(integer, list(itree)) -> constr(1)].\n"
  in
  let src2 =
    prelude "tix2b" ^ decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), sumtree2(T, S), S =:= 6.\n"
    ^ "sumtree2(ileaf(X), X).\n"
    ^ "sumtree2(inode(I, Children), S) :-\n"
    ^ "    foldl_list(step2, Children, 0, S).\n"
    ^ "step2(I, Elem, A, B) :- sumtree2(Elem, N), B is A + N + I.\n"
  in
  let p2 = progs ~filename:"tix2.clog" src2 in
  let inode n cs = uC 1 [ uI n; uL cs ] in
  let ileaf n = uC 0 [ uI n ] in
  check_accept ~label:"captured index ignored, real 0+2+0+3+1=6" p2
    (ctx ~datum:(inode 0 [ ileaf 2; ileaf 3 ]) ());
  check_reject ~label:"captured index would give 6, real 5" p2
    (ctx ~datum:(inode 1 [ ileaf 2; ileaf 2 ]) ());
  check_accept ~label:"large caller I still ignored" p2
    (ctx ~datum:(inode 7 [ ileaf 2; ileaf 3 ]) ());
  (* Closure extra + index together, in a fresh step scope. *)
  let src3 =
    prelude "tix3" ^ tree_decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), sumtree3(T, S), S =:= 26.\n"
    ^ "sumtree3(leaf(X), X).\n"
    ^ "sumtree3(node(Children), S) :-\n"
    ^ "    foldl_list(step3(10), Children, 0, S).\n"
    ^ "step3(K, I, Elem, A, B) :-\n"
    ^ "    sumtree3(Elem, N), B is A + N + I + K.\n"
  in
  let p3 = progs ~filename:"tix3.clog" src3 in
  check_accept ~label:"fold extra+index 10+2+0+10+3+1=26" p3
    (ctx ~datum:(node [ leaf 2; leaf 3 ]) ());
  check_reject ~label:"fold extra+index 25 <> 26" p3
    (ctx ~datum:(node [ leaf 2; leaf 2 ]) ());
  (* List-helper route: index matched in the helper's step scope too. *)
  let src4 =
    prelude "tix4" ^ tree_decl ^ spend_head_r ^ " :-\n"
    ^ "    decode_data(Datum, T), sumtree4(T, S), S =:= 6.\n"
    ^ "sumtree4(leaf(X), X).\n"
    ^ "sumtree4(node(Children), S) :- sum_kids4(Children, S).\n"
    ^ "sum_kids4(Children, S) :- foldl_list(step4, Children, 0, S).\n"
    ^ "step4(I, Elem, A, B) :- sumtree4(Elem, N), B is A + N + I.\n"
  in
  let p4 = progs ~filename:"tix4.clog" src4 in
  check_accept ~label:"helper fold index 2+0+3+1=6" p4
    (ctx ~datum:(node [ leaf 2; leaf 3 ]) ());
  check_reject ~label:"helper fold index plain sum 5 <> 6" p4
    (ctx ~datum:(node [ leaf 2; leaf 2 ]) ())

(* Wave-5A 5d: inline (exclusive, Req) predicate calls bind arguments
   at the declared parameter type with coercion — a [pkh(...)] literal
   (term type bytes) for a THash28 parameter must round-trip, not feed
   a bytes value at the hash type. *)
let test_inline_coercion _ =
  let src =
    prelude "inlco"
    ^ ":- data mode/0 = [strict -> constr(0), lax -> constr(1)].\n"
    ^ spend_head_r ^ " :-\n"
    ^ "    gate(strict, Tx, pkh('" ^ hexrep 0x53 28 ^ "')).\n"
    ^ "gate(strict, Tx, Who) :- tx_signed_by(Tx, Who).\n"
    ^ "gate(lax, Tx, _) :- tx_output(Tx, _, _).\n"
  in
  let p = progs ~filename:"inlco.clog" src in
  check_accept ~label:"inline pkh coerced to THash28 signed"
    p (ctx ~sigs:[ owner_b ] ());
  check_reject ~label:"inline pkh coerced unsigned rejects"
    p (ctx ~sigs:[] ());
  (* -: a wrong-length pkh literal still refuses at compile time. *)
  let bad =
    prelude "inlco-bad"
    ^ ":- data mode/0 = [strict -> constr(0), lax -> constr(1)].\n"
    ^ spend_head_r ^ " :-\n"
    ^ "    gate(strict, Tx, pkh('abcd')).\n"
    ^ "gate(strict, Tx, Who) :- tx_signed_by(Tx, Who).\n"
    ^ "gate(lax, Tx, _) :- tx_output(Tx, _, _).\n"
  in
  let ds = compile_errors ~filename:"inlco-bad.clog" bad in
  assert_bool
    (Printf.sprintf "short pkh literal must refuse, got %s" (diag_text ds))
    (ds <> [])

let suite =
  "clog_wave4b"
  >::: [
         "bytes-compare" >:: test_bytes_compare;
         "ledger-collections" >:: test_ledger_collections;
         "list-terms" >:: test_list_terms;
         "tree-det" >:: test_tree_det;
         "tree-bool" >:: test_tree_bool;
         "tree-direct-child" >:: test_tree_direct_child;
         "tree-direct-foldl" >:: test_tree_direct_foldl;
         "tree-negatives" >:: test_tree_negatives;
         "tree-non-tree-in-arg" >:: test_tree_non_tree_in_arg;
         "tree-field-unification" >:: test_tree_field_unification;
         "tree-fold-index" >:: test_tree_fold_index;
         "meta-specialization" >:: test_meta;
         "inline-predicate coercion" >:: test_inline_coercion;
       ]

let () = run_test_tt_main suite
