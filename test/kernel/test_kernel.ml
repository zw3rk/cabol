(** cabol.kernel unit tests: KERN-001 nominal types + KERN-009a rejection. *)

open OUnit2
open Cabol_kernel

module T = Kernel.Types
module R = Kernel.Rejection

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
       ]

let () = run_test_tt_main suite
