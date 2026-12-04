(** LD-D3 (lane 91): check declared determinism on the locked route.

    A det/semidet user predicate whose clauses can both succeed is a
    located refusal (CLOG-E3077): two clauses can both succeed unless
    their heads are provably disjoint (different constructors, or a
    differing ground integer/string/atom at some argument position).
    Variables and cross-kind patterns may overlap. Library relations
    are trusted (the library's own overlapping semidet predicates,
    e.g. own_script_hash/1 over the three purposes, are reviewed with
    the schema); only module clauses are checked.

    Cells: det/semidet overlap refused (E3077, including the
    own_script_hash triple shape); disjoint integer-literal and
    disjoint pkh-compound heads accepted; negation-complementary
    identical-head pairs accepted (the p3_twoclause ledgershape
    shape); same-head non-complementary and renamed-variable
    complementary pairs still refused; multi/nondet overlap and
    single-clause det accepted. *)

open OUnit2

module LL = Cabol_cardalog.Locked_lower

let header =
  {|:- module(det_overlap_probe, [go/1]).
:- use_module(cardano_plutus_v3).
:- plutus(v3).
:- export_validator(go/1).
|}

let refusal_code ~label source =
  match LL.compile_with ~filename:"<locked-determinism>" source with
  | Ok _ -> assert_failure (label ^ ": expected a refusal, compiled instead")
  | Error error -> error.LL.code

let accept_code ~label source =
  match LL.compile_with ~filename:"<locked-determinism>" source with
  | Ok _ -> ()
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: expected acceptance, refused %s: %s" label
           error.LL.code error.LL.message)

let go_det decl det =
  header
  ^ Printf.sprintf
      {|:- predicate(level/1).
:- argument(level/1, 1, integer, in).
:- determinism(level/1, %s).
%s
go(script_context(_Tx, _, _)) :-
    level(0).
|}
      det decl

let test_det_overlap_refused _ =
  assert_equal ~msg:"det overlap" "CLOG-E3077"
    (refusal_code ~label:"det"
       (go_det "level(0).\nlevel(X)." "det"))

let test_semidet_overlap_refused _ =
  assert_equal ~msg:"semidet overlap" "CLOG-E3077"
    (refusal_code ~label:"semidet"
       (go_det "level(X).\nlevel(0)." "semidet"))

let test_semidet_triple_refused _ =
  (* The own_script_hash/1 shape (identical heads, three clauses) is an
     error in user code even though the library's own triple is
     trusted: purpose-disjointness lives in the bodies, which the
     head check cannot see. *)
  assert_equal ~msg:"semidet triple" "CLOG-E3077"
    (refusal_code ~label:"triple"
       (go_det "level(X).\nlevel(Y).\nlevel(0)." "semidet"))

let test_det_disjoint_integers_accepted _ =
  accept_code ~label:"disjoint integers"
    (go_det "level(0).\nlevel(1)." "det")

let test_det_disjoint_pkh_accepted _ =
  (* Different validated key literals under the same constructor are
     disjoint (recursed structurally). *)
  let source =
    header
    ^ {|:- predicate(owner/1).
:- argument(owner/1, 1, payment_key_hash, in).
:- determinism(owner/1, det).
owner(pkh('0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898')).
owner(pkh('11111111111111111111111111111111111111111111111111111111')).
go(script_context(_Tx, _, _)) :-
    owner(pkh('0ee8ca78eff349572602f0a40c7937d8e4f8af60d8d039aeb3dcf898')).
|}
  in
  accept_code ~label:"disjoint pkh" source

let test_multi_overlap_accepted _ =
  accept_code ~label:"multi overlap" (go_det "level(X).\nlevel(0)." "multi")

let test_nondet_overlap_accepted _ =
  accept_code ~label:"nondet overlap"
    (go_det "level(X).\nlevel(0)." "nondet")

let negation_base =
  header
  ^ {|:- predicate(pos/1).
:- argument(pos/1, 1, integer, in).
:- determinism(pos/1, semidet).
pos(0).
:- predicate(ok/1).
:- argument(ok/1, 1, integer, in).
:- determinism(ok/1, semidet).
|}

let test_negation_complement_accepted _ =
  (* The p3_twoclause ledgershape shape: identical heads, one clause
     requires pos(X) and the other requires not(pos(X)). Under
     identical head bindings both cannot succeed, so no E3077. *)
  accept_code ~label:"negation complement"
    (negation_base
   ^ {|ok(X) :- pos(X).
ok(X) :- not(pos(X)).
go(script_context(_Tx, _, _)) :-
    ok(0).
|})

let test_negation_complement_reversed_accepted _ =
  (* Order independence: the negated clause may come first. *)
  accept_code ~label:"negation complement reversed"
    (negation_base
   ^ {|ok(X) :- not(pos(X)).
ok(X) :- pos(X).
go(script_context(_Tx, _, _)) :-
    ok(0).
|})

let test_same_head_other_calls_refused _ =
  (* Identical heads with two different positive goals can both
     succeed: still E3077. *)
  let source =
    header
    ^ {|:- predicate(pos/1).
:- argument(pos/1, 1, integer, in).
:- determinism(pos/1, semidet).
pos(0).
:- predicate(zero/1).
:- argument(zero/1, 1, integer, in).
:- determinism(zero/1, semidet).
zero(0).
:- predicate(ok/1).
:- argument(ok/1, 1, integer, in).
:- determinism(ok/1, semidet).
ok(X) :- pos(X).
ok(X) :- zero(X).
go(script_context(_Tx, _, _)) :-
    ok(0).
|}
  in
  assert_equal ~msg:"same-head other calls" "CLOG-E3077"
    (refusal_code ~label:"same-head" source)

let test_renamed_complement_refused _ =
  (* Documented limitation: alpha-variants (same shape, renamed
     variables) still refuse — only syntactically identical heads
     earn the negation exemption. *)
  assert_equal ~msg:"renamed complement" "CLOG-E3077"
    (refusal_code ~label:"renamed complement"
       (negation_base
      ^ {|ok(X) :- pos(X).
ok(Y) :- not(pos(Y)).
go(script_context(_Tx, _, _)) :-
    ok(0).
|}))

let suite =
  "locked-determinism"
  >::: [
         "det overlap refused E3077" >:: test_det_overlap_refused;
         "semidet overlap refused E3077" >:: test_semidet_overlap_refused;
         "semidet triple refused E3077" >:: test_semidet_triple_refused;
         "det disjoint integers accepted" >:: test_det_disjoint_integers_accepted;
         "det disjoint pkh accepted" >:: test_det_disjoint_pkh_accepted;
         "negation complement accepted"
         >:: test_negation_complement_accepted;
         "negation complement reversed accepted"
         >:: test_negation_complement_reversed_accepted;
         "same-head other calls refused E3077"
         >:: test_same_head_other_calls_refused;
         "renamed complement refused E3077"
         >:: test_renamed_complement_refused;
         "multi overlap accepted" >:: test_multi_overlap_accepted;
         "nondet overlap accepted" >:: test_nondet_overlap_accepted;
       ]

let () = run_test_tt_main suite
