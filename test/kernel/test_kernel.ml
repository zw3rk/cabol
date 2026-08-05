(** cabol.kernel unit tests: KERN-001 types, KERN-005 Value, KERN-009a rejection. *)

open OUnit2
open Cabol_kernel

module T = Kernel.Types
module R = Kernel.Rejection
module V = Kernel.Value

(* -------------------------------------------------------------------------- *)
(* Helpers                                                                    *)
(* -------------------------------------------------------------------------- *)

(** Accepts only [Policy_id.t] — will not typecheck against other nominals. *)
let only_policy (p : T.Policy_id.t) : string = T.Policy_id.to_string p

(** Accepts only [Pub_key_hash.t]. *)
let only_pkh (h : T.Pub_key_hash.t) : string = T.Pub_key_hash.to_string h

(** Accepts only [Lovelace.t]. *)
let only_lovelace (n : T.Lovelace.t) : string = T.Lovelace.to_string n

(* -------------------------------------------------------------------------- *)
(* KERN-001: Roundtrips                                                       *)
(* -------------------------------------------------------------------------- *)

let test_policy_id_roundtrip _ctxt =
  let s = "aabbccddeeff00112233445566778899aabbccddeeff001122334455" in
  let p = T.Policy_id.of_string s in
  assert_equal ~printer:(fun x -> x) s (T.Policy_id.to_string p)

let test_lovelace_roundtrip _ctxt =
  let s = "1000000" in
  let n = T.Lovelace.of_string s in
  assert_equal ~printer:(fun x -> x) s (T.Lovelace.to_string n);
  let z = T.Lovelace.to_z n in
  assert_equal ~printer:Z.to_string (Z.of_string s) z;
  assert_bool "of_z roundtrip"
    (T.Lovelace.equal n (T.Lovelace.of_z z))

let test_token_name_roundtrip _ctxt =
  let s = "cafe" in
  let t = T.Token_name.of_string s in
  assert_equal ~printer:(fun x -> x) s (T.Token_name.to_string t)

(* -------------------------------------------------------------------------- *)
(* KERN-001: equal / compare                                                  *)
(* -------------------------------------------------------------------------- *)

let test_policy_id_equal_compare _ctxt =
  let a = T.Policy_id.of_string "aa" in
  let b = T.Policy_id.of_string "aa" in
  let c = T.Policy_id.of_string "bb" in
  assert_bool "equal" (T.Policy_id.equal a b);
  assert_bool "not equal" (not (T.Policy_id.equal a c));
  assert_equal ~printer:string_of_int 0 (T.Policy_id.compare a b);
  assert_bool "aa < bb" (T.Policy_id.compare a c < 0)

let test_lovelace_equal_compare _ctxt =
  let a = T.Lovelace.of_string "10" in
  let b = T.Lovelace.of_string "10" in
  let c = T.Lovelace.of_string "20" in
  assert_bool "equal" (T.Lovelace.equal a b);
  assert_bool "not equal" (not (T.Lovelace.equal a c));
  assert_equal ~printer:string_of_int 0 (T.Lovelace.compare a b);
  assert_bool "10 < 20" (T.Lovelace.compare a c < 0)

(* -------------------------------------------------------------------------- *)
(* KERN-001: Nominal separation                                               *)
(* -------------------------------------------------------------------------- *)

let test_distinct_nominal_constructors _ctxt =
  (* Separate constructors: Policy_id.of_string vs Pub_key_hash.of_string.
     The following helpers only accept one nominal type; using the wrong
     value is a type error (verified by this file compiling). *)
  let pid = T.Policy_id.of_string "policy-bytes" in
  let pkh = T.Pub_key_hash.of_string "pkh-bytes" in
  assert_equal ~printer:(fun x -> x) "policy-bytes" (only_policy pid);
  assert_equal ~printer:(fun x -> x) "pkh-bytes" (only_pkh pkh);
  (* Uncommenting either of the next lines must fail to typecheck:
       let _ = only_policy pkh
       let _ = only_pkh pid
  *)
  let lov = T.Lovelace.of_string "42" in
  assert_equal ~printer:(fun x -> x) "42" (only_lovelace lov)

let test_currency_symbol_alias _ctxt =
  (* Currency_symbol is the same type as Policy_id (Plutus synonym). *)
  let p = T.Policy_id.of_string "sym" in
  let c : T.Currency_symbol.t = p in
  assert_equal ~printer:(fun x -> x) "sym" (T.Currency_symbol.to_string c)

(* -------------------------------------------------------------------------- *)
(* KERN-009a: Rejection taxonomy                                              *)
(* -------------------------------------------------------------------------- *)

let test_rejection_make_to_string _ctxt =
  let r =
    R.make R.Auth ~code:"MISSING_SIGNER" ~message:"required signer not present"
  in
  assert_bool "category Auth" (R.category_equal R.Auth r.category);
  assert_equal ~printer:(fun x -> x) "MISSING_SIGNER" r.code;
  assert_equal ~printer:(fun x -> x) "required signer not present" r.message;
  assert_equal ~printer:(fun x -> x)
    "Auth:MISSING_SIGNER: required signer not present" (R.to_string r)

let test_rejection_equal _ctxt =
  let a = R.make R.Time ~code:"BEFORE_DEADLINE" ~message:"too early" in
  let b = R.make R.Time ~code:"BEFORE_DEADLINE" ~message:"too early" in
  let c = R.make R.Time ~code:"AFTER_DEADLINE" ~message:"too early" in
  let d = R.make R.Value ~code:"BEFORE_DEADLINE" ~message:"too early" in
  assert_bool "equal same fields" (R.equal a b);
  assert_bool "diff code" (not (R.equal a c));
  assert_bool "diff category" (not (R.equal a d))

let test_rejection_categories_to_string _ctxt =
  let cases =
    [
      (R.Auth, "Auth");
      (R.Value, "Value");
      (R.Time, "Time");
      (R.Datum, "Datum");
      (R.Redeemer, "Redeemer");
      (R.Phase1, "Phase1");
      (R.Other "StateTransition", "Other(StateTransition)");
    ]
  in
  List.iter
    (fun (cat, expected) ->
      assert_equal ~printer:(fun x -> x) expected (R.category_to_string cat);
      let r = R.make cat ~code:"X" ~message:"m" in
      assert_equal ~printer:(fun x -> x)
        (expected ^ ":X: m") (R.to_string r))
    cases

let test_rejection_other_equal _ctxt =
  let a = R.make (R.Other "Bound") ~code:"OVERFLOW" ~message:"too many" in
  let b = R.make (R.Other "Bound") ~code:"OVERFLOW" ~message:"too many" in
  let c = R.make (R.Other "Internal") ~code:"OVERFLOW" ~message:"too many" in
  assert_bool "Other same tag equal" (R.equal a b);
  assert_bool "Other different tag" (not (R.equal a c));
  assert_bool "category_equal"
    (R.category_equal (R.Other "Bound") (R.Other "Bound"));
  assert_bool "category_not_equal"
    (not (R.category_equal R.Auth R.Phase1))

(* -------------------------------------------------------------------------- *)
(* KERN-005: sparse Value algebra                                             *)
(* -------------------------------------------------------------------------- *)

let lov n = T.Lovelace.of_z (Z.of_int n)
let amt n = T.Token_amount.of_z (Z.of_int n)

let ac policy name : V.asset_class =
  { policy = T.Policy_id.of_string policy; name = T.Token_name.of_string name }

let test_value_zero _ctxt =
  let z = V.zero in
  assert_bool "zero equal zero" (V.equal z V.zero);
  assert_bool "lovelace 0" (T.Lovelace.equal (V.lovelace z) (lov 0));
  let ac0 = ac "p" "n" in
  assert_bool "get missing is 0"
    (T.Token_amount.equal (V.get z ac0) (amt 0))

let test_value_lovelace_only _ctxt =
  let v = V.of_lovelace (lov 2_000_000) in
  assert_bool "lovelace field"
    (T.Lovelace.equal (V.lovelace v) (lov 2_000_000));
  (* empty policy/name is NOT lovelace — explicit field design *)
  let ada_key = ac "" "" in
  assert_bool "empty asset key not lovelace"
    (T.Token_amount.equal (V.get v ada_key) (amt 0));
  assert_bool "equal of_lovelace same"
    (V.equal v (V.of_lovelace (lov 2_000_000)));
  assert_bool "not equal different amount"
    (not (V.equal v (V.of_lovelace (lov 1))))

let test_value_add_commute _ctxt =
  let a = V.add (V.of_lovelace (lov 5)) (V.singleton (ac "pol" "tok") (amt 3)) in
  let b = V.add (V.singleton (ac "pol" "tok") (amt 3)) (V.of_lovelace (lov 5)) in
  assert_bool "add commute" (V.equal a b);
  assert_bool "lovelace 5" (T.Lovelace.equal (V.lovelace a) (lov 5));
  assert_bool "token 3"
    (T.Token_amount.equal (V.get a (ac "pol" "tok")) (amt 3))

let test_value_normalize_drops_zeros _ctxt =
  let ac1 = ac "p1" "n1" in
  (* add equal and opposite → asset cancelled *)
  let v =
    V.add
      (V.singleton ac1 (amt 10))
      (V.singleton ac1 (amt (-10)))
  in
  assert_bool "cancelled asset is zero" (V.equal v V.zero);
  assert_bool "get cancelled is 0"
    (T.Token_amount.equal (V.get v ac1) (amt 0));
  (* singleton zero is zero *)
  assert_bool "singleton 0 = zero" (V.equal (V.singleton ac1 (amt 0)) V.zero);
  (* normalize is idempotent on already-normal values *)
  let w = V.add (V.of_lovelace (lov 1)) (V.singleton ac1 (amt 2)) in
  assert_bool "normalize idempotent" (V.equal (V.normalize w) w)

let test_value_leq _ctxt =
  let small = V.of_lovelace (lov 10) in
  let big = V.of_lovelace (lov 20) in
  assert_bool "10 ≤ 20" (V.leq small big);
  assert_bool "20 ≰ 10" (not (V.leq big small));
  assert_bool "equal ≤" (V.leq small small);
  let with_tok = V.add big (V.singleton (ac "p" "t") (amt 1)) in
  assert_bool "lovelace-only ≰ multi when token required on left"
    (not (V.leq with_tok big));
  assert_bool "big multi ≥ lovelace-only" (V.leq big with_tok);
  (* negative on left is ≤ zero-ish right only if right has enough *)
  let neg = V.singleton (ac "p" "t") (amt (-5)) in
  assert_bool "neg ≤ zero" (V.leq neg V.zero);
  assert_bool "zero ≰ neg" (not (V.leq V.zero neg))

let test_value_contains _ctxt =
  let available =
    V.add (V.of_lovelace (lov 100)) (V.singleton (ac "p" "t") (amt 5))
  in
  let required =
    V.add (V.of_lovelace (lov 50)) (V.singleton (ac "p" "t") (amt 5))
  in
  let too_much_tok =
    V.add (V.of_lovelace (lov 1)) (V.singleton (ac "p" "t") (amt 6))
  in
  assert_bool "covers required" (V.contains available required);
  assert_bool "does not cover excess token"
    (not (V.contains available too_much_tok));
  assert_bool "contains = leq flipped"
    (V.contains available required = V.leq required available)

let test_value_multi_asset _ctxt =
  let a1 = ac "polA" "alpha" in
  let a2 = ac "polB" "beta" in
  let v =
    V.add
      (V.add (V.of_lovelace (lov 1_000_000)) (V.singleton a1 (amt 7)))
      (V.singleton a2 (amt 2))
  in
  assert_bool "lovelace" (T.Lovelace.equal (V.lovelace v) (lov 1_000_000));
  assert_bool "a1" (T.Token_amount.equal (V.get v a1) (amt 7));
  assert_bool "a2" (T.Token_amount.equal (V.get v a2) (amt 2));
  assert_bool "missing" (T.Token_amount.equal (V.get v (ac "x" "y")) (amt 0));
  (* merge same class *)
  let v2 = V.add v (V.singleton a1 (amt 3)) in
  assert_bool "merged a1=10"
    (T.Token_amount.equal (V.get v2 a1) (amt 10))

let test_value_negate_add_zero _ctxt =
  let v =
    V.add
      (V.of_lovelace (lov 42))
      (V.add
         (V.singleton (ac "p" "n") (amt 9))
         (V.singleton (ac "q" "m") (amt (-3))))
  in
  assert_bool "v + (-v) = 0" (V.equal (V.add v (V.negate v)) V.zero);
  assert_bool "(-v) + v = 0" (V.equal (V.add (V.negate v) v) V.zero);
  assert_bool "negate zero" (V.equal (V.negate V.zero) V.zero)

let test_value_scale _ctxt =
  let v =
    V.add (V.of_lovelace (lov 10)) (V.singleton (ac "p" "t") (amt 4))
  in
  let twice = V.scale v (amt 2) in
  assert_bool "scale 2 lovelace"
    (T.Lovelace.equal (V.lovelace twice) (lov 20));
  assert_bool "scale 2 token"
    (T.Token_amount.equal (V.get twice (ac "p" "t")) (amt 8));
  assert_bool "scale 0 = zero" (V.equal (V.scale v (amt 0)) V.zero);
  let neg = V.scale v (amt (-1)) in
  assert_bool "scale -1 = negate" (V.equal neg (V.negate v))

(* -------------------------------------------------------------------------- *)
(* Suite                                                                      *)
(* -------------------------------------------------------------------------- *)

let suite =
  "cabol.kernel"
  >::: [
         "policy_id roundtrip" >:: test_policy_id_roundtrip;
         "lovelace roundtrip" >:: test_lovelace_roundtrip;
         "token_name roundtrip" >:: test_token_name_roundtrip;
         "policy_id equal/compare" >:: test_policy_id_equal_compare;
         "lovelace equal/compare" >:: test_lovelace_equal_compare;
         "distinct nominal constructors" >:: test_distinct_nominal_constructors;
         "currency_symbol alias" >:: test_currency_symbol_alias;
         "rejection make/to_string" >:: test_rejection_make_to_string;
         "rejection equal" >:: test_rejection_equal;
         "rejection categories to_string" >:: test_rejection_categories_to_string;
         "rejection Other equal" >:: test_rejection_other_equal;
         "value zero" >:: test_value_zero;
         "value lovelace-only" >:: test_value_lovelace_only;
         "value add commute" >:: test_value_add_commute;
         "value normalize drops zeros" >:: test_value_normalize_drops_zeros;
         "value leq" >:: test_value_leq;
         "value contains" >:: test_value_contains;
         "value multi-asset" >:: test_value_multi_asset;
         "value negate+add = zero" >:: test_value_negate_add_zero;
         "value scale" >:: test_value_scale;
       ]

let () = run_test_tt_main suite
