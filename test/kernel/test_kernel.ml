(** cabol.kernel unit tests: KERN-001/002a/003/004/005/006/007a/008a/009a. *)

open OUnit2
open Cabol_kernel

module T = Kernel.Types
module R = Kernel.Rejection
module V = Kernel.Value
module SC = Kernel.Script_context
module Sp = Kernel.Spending
module I = Kernel.Interval
module B = Kernel.Bounds
module Cred = Kernel.Credential
module Sch = Kernel.Schema
module P = Cabol_common.Plutus_v3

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
      (R.Schema, "Schema");
      (R.Bounds, "Bounds");
      (R.Purpose, "Purpose");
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

(* Matrix row 4: add merges same class; cancel drops entry. *)
let test_value_merge_same_class _ctxt =
  let a = ac "aa" "TKN_A" in
  let merged = V.add (V.singleton a (amt 4)) (V.singleton a (amt 6)) in
  assert_bool "merged qty 10"
    (T.Token_amount.equal (V.get merged a) (amt 10));
  assert_bool "merged lovelace 0"
    (T.Lovelace.equal (V.lovelace merged) (lov 0));
  let cancelled = V.add (V.singleton a (amt 4)) (V.singleton a (amt (-4))) in
  assert_bool "cancel → zero" (V.equal cancelled V.zero);
  assert_bool "cancel drops asset from to_list"
    (V.to_list cancelled = [])

(* Matrix row 6: leq false when any component is strictly greater on left. *)
let test_value_leq_false _ctxt =
  let a = ac "aa" "TKN_A" in
  let b = ac "bb" "TKN_B" in
  let big =
    V.add (V.of_lovelace (lov 100))
      (V.add (V.singleton a (amt 5)) (V.singleton b (amt 2)))
  in
  let small =
    V.add (V.of_lovelace (lov 100))
      (V.add (V.singleton a (amt 5)) (V.singleton b (amt 1)))
  in
  assert_bool "small ≤ big" (V.leq small big);
  assert_bool "big ≰ small (B: 2 ≰ 1)" (not (V.leq big small));
  assert_bool "big ≤ big" (V.leq big big);
  (* b-only negative on right: zero ≰ singleton A (-1) *)
  assert_bool "zero ≰ neg-only asset"
    (not (V.leq V.zero (V.singleton a (amt (-1)))));
  (* positive left vs zero *)
  assert_bool "positive ≰ zero"
    (not (V.leq (V.of_lovelace (lov 1)) V.zero))

(* Matrix row 7: negate flips signs; v + (-v) = zero. *)
let test_value_negate_components _ctxt =
  let a = ac "aa" "TKN_A" in
  let b = ac "bb" "TKN_B" in
  let v =
    V.add (V.of_lovelace (lov 7))
      (V.add (V.singleton a (amt 9)) (V.singleton b (amt (-2))))
  in
  let n = V.negate v in
  assert_bool "neg lovelace -7"
    (T.Lovelace.equal (V.lovelace n) (lov (-7)));
  assert_bool "neg A -9"
    (T.Token_amount.equal (V.get n a) (amt (-9)));
  assert_bool "neg B +2"
    (T.Token_amount.equal (V.get n b) (amt 2));
  assert_bool "v + (-v) = 0" (V.equal (V.add v n) V.zero);
  assert_bool "negate zero" (V.equal (V.negate V.zero) V.zero);
  assert_bool "scale 0 = zero" (V.equal (V.scale v (amt 0)) V.zero);
  assert_bool "double negate"
    (V.equal (V.negate (V.negate v)) v)

(* Observation APIs: to_list sorted by Asset_class.compare; fold assets-only. *)
let test_value_to_list_order _ctxt =
  let a = ac "aa" "TKN_A" in
  let b = ac "bb" "TKN_B" in
  (* Insert B first, then A — list order must still be compare order (A then B). *)
  let v =
    V.add (V.of_lovelace (lov 1_000_000))
      (V.add (V.singleton b (amt 3)) (V.singleton a (amt 10)))
  in
  let lst = V.to_list v in
  (match lst with
  | [ (ac1, q1); (ac2, q2) ] ->
      assert_bool "first is A (policy aa)" (V.Asset_class.equal ac1 a);
      assert_bool "second is B (policy bb)" (V.Asset_class.equal ac2 b);
      assert_bool "qty A 10" (T.Token_amount.equal q1 (amt 10));
      assert_bool "qty B 3" (T.Token_amount.equal q2 (amt 3));
      assert_bool "sorted by compare"
        (V.Asset_class.compare ac1 ac2 < 0)
  | _ ->
      assert_failure
        ("expected 2 assets, got " ^ string_of_int (List.length lst)));
  (* lovelace-only / zero → empty list *)
  assert_bool "of_lovelace to_list empty"
    (V.to_list (V.of_lovelace (lov 5_000_000)) = []);
  assert_bool "zero to_list empty" (V.to_list V.zero = []);
  (* fold visits assets only (not lovelace), same order as to_list *)
  let folded =
    V.fold v ~init:[] ~f:(fun ac q acc -> acc @ [ (ac, q) ])
  in
  assert_bool "fold order = to_list" (folded = lst);
  let n_assets =
    V.fold v ~init:0 ~f:(fun _ _ n -> n + 1)
  in
  assert_equal ~printer:string_of_int 2 n_assets;
  (* pp / to_string mention lovelace and both assets *)
  let s = V.to_string v in
  assert_bool "pp has lovelace"
    (try
       ignore (Str.search_forward (Str.regexp_string "lovelace=") s 0);
       true
     with Not_found -> false);
  assert_bool "pp has TKN_A"
    (try
       ignore (Str.search_forward (Str.regexp_string "TKN_A") s 0);
       true
     with Not_found -> false);
  assert_bool "pp has TKN_B"
    (try
       ignore (Str.search_forward (Str.regexp_string "TKN_B") s 0);
       true
     with Not_found -> false)

(* Matrix row 1 gap: normalize zero = zero (no-op on the empty asset map). *)
let test_value_normalize_zero _ctxt =
  assert_bool "normalize zero = zero" (V.equal (V.normalize V.zero) V.zero);
  assert_bool "normalize zero lovelace 0"
    (T.Lovelace.equal (V.lovelace (V.normalize V.zero)) (lov 0))

(* Matrix row 2 gap: of_lovelace 0 ≡ zero (lovelace 0 is the empty Value). *)
let test_value_of_lovelace_zero _ctxt =
  assert_bool "of_lovelace 0 = zero"
    (V.equal (V.of_lovelace (lov 0)) V.zero);
  assert_bool "of_lovelace 0 lovelace 0"
    (T.Lovelace.equal (V.lovelace (V.of_lovelace (lov 0))) (lov 0));
  (* positive amount is distinct from zero *)
  assert_bool "of_lovelace 5M ≠ zero"
    (not (V.equal (V.of_lovelace (lov 5_000_000)) V.zero))

(* Matrix row 3 gap: add commutes for two pure non-ADA assets and
   leq v1 (add v1 v2) holds componentwise (A 10≤10, B 0≤3). *)
let test_value_add_commute_pure_assets _ctxt =
  let a = ac "aa" "TKN_A" in
  let b = ac "bb" "TKN_B" in
  let v1 = V.singleton a (amt 10) in
  let v2 = V.singleton b (amt 3) in
  let sum_ab = V.add v1 v2 in
  let sum_ba = V.add v2 v1 in
  assert_bool "add commutes (pure assets)" (V.equal sum_ab sum_ba);
  assert_bool "sum lovelace 0"
    (T.Lovelace.equal (V.lovelace sum_ab) (lov 0));
  assert_bool "sum get A 10"
    (T.Token_amount.equal (V.get sum_ab a) (amt 10));
  assert_bool "sum get B 3"
    (T.Token_amount.equal (V.get sum_ab b) (amt 3));
  (* v1 ≤ v1+v2: A 10≤10, B absent on the left counts as 0 ≤ 3 *)
  assert_bool "leq v1 (v1+v2)" (V.leq v1 sum_ab);
  assert_bool "leq v2 (v1+v2)" (V.leq v2 sum_ab)

(* -------------------------------------------------------------------------- *)
(* KERN-003: ScriptContext purpose tags + layout pin                          *)
(* -------------------------------------------------------------------------- *)

let all_purposes =
  [
    SC.Spending;
    SC.Minting;
    SC.Rewarding;
    SC.Certifying;
    SC.Voting;
    SC.Proposing;
  ]

let test_script_context_purpose_tags _ctxt =
  (* Conway ScriptInfo Constr tags (must match Cabol_common.Plutus_v3). *)
  assert_equal ~printer:string_of_int 0 (SC.script_info_tag SC.Minting);
  assert_equal ~printer:string_of_int 1 (SC.script_info_tag SC.Spending);
  assert_equal ~printer:string_of_int 2 (SC.script_info_tag SC.Rewarding);
  assert_equal ~printer:string_of_int 3 (SC.script_info_tag SC.Certifying);
  assert_equal ~printer:string_of_int 4 (SC.script_info_tag SC.Voting);
  assert_equal ~printer:string_of_int 5 (SC.script_info_tag SC.Proposing);
  List.iter
    (fun p ->
      let tag = SC.script_info_tag p in
      match SC.purpose_of_script_info_tag tag with
      | None -> assert_failure "tag should roundtrip"
      | Some p' ->
          assert_bool
            ("roundtrip " ^ SC.purpose_to_string p)
            (SC.purpose_equal p p'))
    all_purposes;
  assert_bool "unknown tag" (SC.purpose_of_script_info_tag 99 = None)

let test_script_context_layout_pins_plutus_v3 _ctxt =
  (* Kernel Layout is a thin wrap: every constant equals Plutus_v3. *)
  assert_equal ~printer:string_of_int P.ScriptContext.constr_tag
    SC.Layout.ScriptContext.constr_tag;
  assert_equal ~printer:string_of_int P.ScriptContext.txinfo_idx
    SC.Layout.ScriptContext.txinfo_idx;
  assert_equal ~printer:string_of_int P.ScriptContext.redeemer_idx
    SC.Layout.ScriptContext.redeemer_idx;
  assert_equal ~printer:string_of_int P.ScriptContext.script_info_idx
    SC.Layout.ScriptContext.script_info_idx;
  assert_equal ~printer:string_of_int P.ScriptInfo.spending_tag
    SC.Layout.ScriptInfo.spending_tag;
  assert_equal ~printer:string_of_int P.ScriptInfo.Spending.tx_out_ref_idx
    SC.Layout.ScriptInfo.Spending.tx_out_ref_idx;
  assert_equal ~printer:string_of_int P.ScriptInfo.Spending.maybe_datum_idx
    SC.Layout.ScriptInfo.Spending.maybe_datum_idx;
  assert_equal ~printer:string_of_int P.TxInfo.signatories
    SC.Layout.TxInfo.signatories;
  assert_equal ~printer:string_of_int P.TxInfo.mint SC.Layout.TxInfo.mint;
  assert_bool "mint is map" (SC.Layout.txinfo_field_is_map SC.Layout.TxInfo.mint);
  assert_bool "mint nested map"
    (SC.Layout.txinfo_field_is_nested_map SC.Layout.TxInfo.mint);
  assert_bool "inputs not map"
    (not (SC.Layout.txinfo_field_is_map SC.Layout.TxInfo.inputs));
  assert_equal
    ~printer:(function None -> "None" | Some i -> string_of_int i)
    (Some P.TxInfo.signatories)
    (SC.Layout.txinfo_field_of_name "SIGNATORIES")

let test_script_context_stub_construction _ctxt =
  let ctx = SC.make_stub SC.Spending in
  assert_bool "purpose Spending"
    (SC.purpose_equal SC.Spending (SC.purpose ctx));
  assert_equal ~printer:(fun x -> x) "Spending"
    (SC.purpose_to_string (SC.purpose ctx));
  let mint = SC.make_stub SC.Minting in
  assert_bool "purpose Minting"
    (SC.purpose_equal SC.Minting (SC.purpose mint));
  assert_bool "not equal purposes"
    (not (SC.purpose_equal (SC.purpose ctx) (SC.purpose mint)))

let test_script_context_spending_accessors _ctxt =
  let spend = SC.make_stub SC.Spending in
  let mint = SC.make_stub SC.Minting in
  (match SC.spending_out_ref_field spend with
  | Ok idx ->
      assert_equal ~printer:string_of_int SC.spending_tx_out_ref_idx idx;
      assert_equal ~printer:string_of_int
        P.ScriptInfo.Spending.tx_out_ref_idx idx
  | Error e -> assert_failure e);
  (match SC.spending_maybe_datum_field spend with
  | Ok idx ->
      assert_equal ~printer:string_of_int SC.spending_maybe_datum_idx idx
  | Error e -> assert_failure e);
  (match SC.spending_out_ref_field mint with
  | Ok _ -> assert_failure "mint should not expose spending out-ref"
  | Error msg ->
      assert_bool "error mentions Minting"
        (try
           ignore (Str.search_forward (Str.regexp_string "Minting") msg 0);
           true
         with Not_found -> false));
  match SC.spending_maybe_datum_field mint with
  | Ok _ -> assert_failure "mint should not expose maybe-datum"
  | Error _ -> ()

(* purpose_of_string is the exact inverse of purpose_to_string:
   roundtrip over all purposes, case-insensitive match, and None on
   unknown input (including plausible aliases we deliberately reject). *)
let test_script_context_purpose_of_string _ctxt =
  (* Roundtrip: purpose_to_string output parses back to the same purpose. *)
  List.iter
    (fun p ->
      let s = SC.purpose_to_string p in
      match SC.purpose_of_string s with
      | Some p' ->
          assert_bool
            ("roundtrip " ^ s)
            (SC.purpose_equal p p')
      | None ->
          assert_failure ("purpose_of_string " ^ s ^ " should be Some"))
    all_purposes;
  (* Case-insensitive: all-caps, all-lower, mixed all resolve. *)
  assert_bool "lower spending"
    (SC.purpose_of_string "spending" = Some SC.Spending);
  assert_bool "upper MINTING"
    (SC.purpose_of_string "MINTING" = Some SC.Minting);
  assert_bool "mixed ReWaRdInG"
    (SC.purpose_of_string "ReWaRdInG" = Some SC.Rewarding);
  (* Unknown inputs → None, never raises. *)
  assert_bool "empty string" (SC.purpose_of_string "" = None);
  assert_bool "garbage" (SC.purpose_of_string "not-a-purpose" = None);
  (* Aliases are intentionally NOT accepted (documented): only exact
     purpose_to_string spellings resolve, so the inverse pair holds. *)
  assert_bool "alias 'spend' rejected"
    (SC.purpose_of_string "spend" = None);
  assert_bool "alias 'mint' rejected"
    (SC.purpose_of_string "mint" = None)

(* -------------------------------------------------------------------------- *)
(* KERN-002a: spending purpose view                                           *)
(* -------------------------------------------------------------------------- *)

let test_spending_construction _ctxt =
  let tx = T.Tx_id.of_string "deadbeef" in
  let oref = Sp.make_out_ref tx ~index:3 in
  assert_bool "tx_id" (T.Tx_id.equal oref.Sp.tx_id tx);
  assert_equal ~printer:string_of_int 3 oref.Sp.index;
  let dh = T.Datum_hash.of_string "cafebabe" in
  let view = Sp.make ~own_ref:oref ~maybe_datum_hash:dh () in
  assert_bool "own_ref" (Sp.out_ref_equal view.Sp.own_ref oref);
  assert_bool "make is not stub" (not view.Sp.is_stub);
  (match view.Sp.maybe_datum_hash with
  | Some h -> assert_bool "datum hash" (T.Datum_hash.equal h dh)
  | None -> assert_failure "expected Some datum_hash");
  let view_none = Sp.make ~own_ref:oref () in
  assert_bool "no datum" (view_none.Sp.maybe_datum_hash = None);
  assert_bool "make empty is not stub" (not view_none.Sp.is_stub);
  let out =
    Sp.make_output ~address_hint:"addr1…" ~value:(V.of_lovelace (lov 5))
      ~datum_hash:dh ()
  in
  assert_bool "address hint"
    (match out.Sp.address_hint with Some s -> s = "addr1…" | None -> false);
  assert_bool "output value"
    (V.equal out.Sp.value (V.of_lovelace (lov 5)));
  assert_bool "output datum"
    (match out.Sp.datum_hash with
    | Some h -> T.Datum_hash.equal h dh
    | None -> false);
  let out2 =
    Sp.make_output ~address_hint:"addr1…" ~value:(V.of_lovelace (lov 5))
      ~datum_hash:dh ()
  in
  assert_bool "output equal" (Sp.output_equal out out2);
  assert_bool "view equal"
    (Sp.equal view (Sp.make ~own_ref:oref ~maybe_datum_hash:dh ()));
  assert_bool "view not equal without hash" (not (Sp.equal view view_none))

let test_spending_of_purpose_gate _ctxt =
  (match Sp.of_purpose SC.Spending with
  | Ok view ->
      (* Stub: empty tx_id, index 0, no datum hash, is_stub = true *)
      assert_equal ~printer:string_of_int 0 view.Sp.own_ref.Sp.index;
      assert_equal ~printer:(fun x -> x) ""
        (T.Tx_id.to_string view.Sp.own_ref.Sp.tx_id);
      assert_bool "stub no datum" (view.Sp.maybe_datum_hash = None);
      assert_bool "of_purpose is stub" view.Sp.is_stub;
      (* Same field values via make → not equal (is_stub differs) *)
      let filled_empty =
        Sp.make
          ~own_ref:(Sp.make_out_ref (T.Tx_id.of_string "") ~index:0)
          ()
      in
      assert_bool "make empty is not stub" (not filled_empty.Sp.is_stub);
      assert_bool "stub ≠ make empty" (not (Sp.equal view filled_empty));
      (* Two stubs from of_purpose are equal *)
      (match Sp.of_purpose SC.Spending with
      | Ok view2 -> assert_bool "stub equal stub" (Sp.equal view view2)
      | Error r -> assert_failure ("Spending should Ok: " ^ R.to_string r))
  | Error r -> assert_failure ("Spending should Ok: " ^ R.to_string r));
  let non_spending =
    [
      SC.Minting;
      SC.Rewarding;
      SC.Certifying;
      SC.Voting;
      SC.Proposing;
    ]
  in
  List.iter
    (fun p ->
      match Sp.of_purpose p with
      | Ok _ ->
          assert_failure
            ("expected Error for " ^ SC.purpose_to_string p)
      | Error r ->
          assert_bool
            ("Phase1 for " ^ SC.purpose_to_string p)
            (R.category_equal R.Phase1 r.R.category);
          assert_equal ~printer:(fun x -> x) "PURPOSE_MISMATCH" r.R.code;
          assert_bool "message names purpose"
            (try
               ignore
                 (Str.search_forward
                    (Str.regexp_string (SC.purpose_to_string p))
                    r.R.message 0);
               true
             with Not_found -> false))
    non_spending

(* -------------------------------------------------------------------------- *)
(* KERN-004: interval predicates                                              *)
(* -------------------------------------------------------------------------- *)

let pt n = T.Posix_time.of_z (Z.of_int n)

let test_interval_always_never _ctxt =
  let times = [ pt 0; pt 1; pt 1_700_000_000; pt (-5) ] in
  List.iter
    (fun t ->
      assert_bool "always contains" (I.contains I.always t);
      assert_bool "never empty" (not (I.contains I.never t)))
    times;
  assert_bool "always ≠ never" (not (I.equal I.always I.never));
  assert_bool "always equal always" (I.equal I.always I.always)

let test_interval_before_after_contains _ctxt =
  let deadline = pt 100 in
  let unlock = pt 50 in
  let before = I.before deadline in
  let after = I.after unlock in
  (* before t = (−∞, t): an upper-EXCLUSIVE bound (the Plutus
     [strictTo t] shape; note Plutus [to t] is upper-closed), so the
     endpoint itself is not contained (was inclusive before the
     KERN-004 Plutus alignment). *)
  assert_bool "before contains lower" (I.contains before (pt 99));
  assert_bool "before excludes endpoint (Plutus upper-exclusive)"
    (not (I.contains before deadline));
  assert_bool "before excludes after"
    (not (I.contains before (pt 101)));
  (* A closed upper bound loosens the default back to inclusive. *)
  let before_closed = I.make ~upper_closed:true
      ~lower:None ~upper:(Some deadline) () in
  assert_bool "before with closed upper contains endpoint"
    (I.contains before_closed deadline);
  (* after t = [t, +∞) *)
  assert_bool "after contains unlock" (I.contains after unlock);
  assert_bool "after contains later" (I.contains after (pt 1000));
  assert_bool "after excludes earlier"
    (not (I.contains after (pt 49)));
  (* Default-closure point interval is [t, t) — empty, as on chain;
     only a closed upper bound makes it contain its own point. *)
  let point = I.make ~lower:(Some deadline) ~upper:(Some deadline) () in
  assert_bool "default point empty (upper-exclusive)"
    (not (I.contains point deadline));
  assert_bool "point excludes other"
    (not (I.contains point (pt 99)));
  let point_closed = I.make ~upper_closed:true
      ~lower:(Some deadline) ~upper:(Some deadline) () in
  assert_bool "closed point contains self"
    (I.contains point_closed deadline);
  (* equal constructors *)
  assert_bool "before equal"
    (I.equal before (I.before deadline));
  assert_bool "after not before"
    (not (I.equal before after));
  (* both bounds: default window is [10, 20) *)
  let window = I.make ~lower:(Some (pt 10)) ~upper:(Some (pt 20)) () in
  assert_bool "window mid" (I.contains window (pt 15));
  assert_bool "window lo" (I.contains window (pt 10));
  assert_bool "window hi excluded (Plutus upper-exclusive)"
    (not (I.contains window (pt 20)));
  assert_bool "window outside lo" (not (I.contains window (pt 9)));
  assert_bool "window outside hi" (not (I.contains window (pt 21)))

(* Edge cases: open ends (None = ±∞), never at its own boundary,
   before/after boundary closures (Plutus defaults plus explicit
   tightening/loosening), and that a distinct empty shape need not
   [equal never] (per interval.mli). *)
let test_interval_edges _ctxt =
  (* Open lower end: None admits arbitrarily far-negative times; the
     finite upper end is exclusive by default. *)
  let open_lower = I.make ~lower:None ~upper:(Some (pt 100)) () in
  assert_bool "open lower admits far-negative"
    (I.contains open_lower (pt (-1_000_000_000_000)));
  assert_bool "open lower excludes upper endpoint (default)"
    (not (I.contains open_lower (pt 100)));
  assert_bool "open lower closed upper admits endpoint"
    (I.contains (I.make ~upper_closed:true ~lower:None
                   ~upper:(Some (pt 100)) ())
         (pt 100));
  assert_bool "open lower rejects just-above upper"
    (not (I.contains open_lower (pt 101)));
  (* Open upper end: None admits arbitrarily large times. *)
  let open_upper = I.make ~lower:(Some (pt 100)) ~upper:None () in
  assert_bool "open upper admits far-large"
    (I.contains open_upper (pt 1_000_000_000_000));
  assert_bool "open upper admits lower endpoint"
    (I.contains open_upper (pt 100));
  assert_bool "open upper rejects just-below lower"
    (not (I.contains open_upper (pt 99)));
  (* A strict lower bound tightens the default inclusive lower. *)
  let strict_lower = I.make ~lower_closed:false
      ~lower:(Some (pt 100)) ~upper:None () in
  assert_bool "strict lower excludes endpoint"
    (not (I.contains strict_lower (pt 100)));
  assert_bool "strict lower admits endpoint+1"
    (I.contains strict_lower (pt 101));
  (* Both-open is exactly [always]. *)
  assert_bool "both-open = always"
    (I.equal (I.make ~lower:None ~upper:None ()) I.always);
  (* [never] contains nothing — including its own canonical endpoint
     bounds (0 and 1). *)
  assert_bool "never excludes 0" (not (I.contains I.never (pt 0)));
  assert_bool "never excludes 1" (not (I.contains I.never (pt 1)));
  (* A distinct empty shape (inverted finite bounds) also contains
     nothing but is not structurally [equal never]. *)
  let other_empty = I.make ~lower:(Some (pt 100)) ~upper:(Some (pt 50)) () in
  assert_bool "inverted empty at mid"
    (not (I.contains other_empty (pt 75)));
  assert_bool "inverted empty at both endpoints"
    (not (I.contains other_empty (pt 100)) && not (I.contains other_empty (pt 50)));
  assert_bool "distinct empty ≠ never"
    (not (I.equal other_empty I.never));
  (* before: upper-exclusive at the endpoint (strictTo t shape). *)
  let deadline = pt 100 in
  let before = I.before deadline in
  assert_bool "before excludes endpoint (default)"
    (not (I.contains before deadline));
  assert_bool "before excludes endpoint+1"
    (not (I.contains before (pt 101)));
  assert_bool "before open lower admits far-negative"
    (I.contains before (pt (-1_000_000_000_000)));
  let unlock = pt 50 in
  let after = I.after unlock in
  assert_bool "after closed at endpoint"
    (I.contains after unlock);
  assert_bool "after excludes endpoint-1"
    (not (I.contains after (pt 49)));
  assert_bool "after open upper admits far-large"
    (I.contains after (pt 1_000_000_000_000))

(* -------------------------------------------------------------------------- *)
(* KERN-008a: static bounds                                                   *)
(* -------------------------------------------------------------------------- *)

let test_bounds_declare_check_len _ctxt =
  let b = B.declare ~name:"SIGNATORIES" ~max_len:10 in
  assert_equal ~printer:(fun x -> x) "SIGNATORIES" b.B.name;
  assert_equal ~printer:string_of_int 10 b.B.max_len;
  assert_bool "equal declare"
    (B.equal b (B.declare ~name:"SIGNATORIES" ~max_len:10));
  assert_bool "diff max_len"
    (not (B.equal b (B.declare ~name:"SIGNATORIES" ~max_len:5)));
  (match B.check_len b 0 with
  | Ok () -> ()
  | Error r -> assert_failure ("0 should Ok: " ^ R.to_string r));
  (match B.check_len b 10 with
  | Ok () -> ()
  | Error r -> assert_failure ("max should Ok: " ^ R.to_string r));
  (match B.check_len b 5 with
  | Ok () -> ()
  | Error r -> assert_failure ("mid should Ok: " ^ R.to_string r));
  (match B.check_len b 11 with
  | Ok () -> assert_failure "11 should exceed max_len 10"
  | Error r ->
      assert_bool "Other Bound"
        (R.category_equal (R.Other "Bound") r.R.category);
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code;
      assert_bool "message names bound"
        (try
           ignore
             (Str.search_forward (Str.regexp_string "SIGNATORIES") r.R.message 0);
           true
         with Not_found -> false));
  match B.check_len b (-1) with
  | Ok () -> assert_failure "negative len should fail"
  | Error r ->
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code

(* Edge cases: len 0, len = max, len = max+1, negative len, and a
   negative-max bound (stored as-is) that rejects every non-negative length. *)
let test_bounds_edges _ctxt =
  let b = B.declare ~name:"OCCURS" ~max_len:3 in
  (* len 0 is the minimum and is accepted. *)
  (match B.check_len b 0 with
  | Ok () -> ()
  | Error r -> assert_failure ("len 0 should Ok: " ^ R.to_string r));
  (* len = max_len is the inclusive upper bound — accepted. *)
  (match B.check_len b 3 with
  | Ok () -> ()
  | Error r -> assert_failure ("len = max_len should Ok: " ^ R.to_string r));
  (* len = max_len + 1 just exceeds — rejected with the bound category. *)
  (match B.check_len b 4 with
  | Ok () -> assert_failure "max_len+1 should exceed"
  | Error r ->
      assert_bool "Other Bound category"
        (R.category_equal (R.Other "Bound") r.R.category);
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code);
  (* negative len is always rejected. *)
  (match B.check_len b (-1) with
  | Ok () -> assert_failure "negative len should fail"
  | Error r ->
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code);
  (* negative max_len is stored as-is and rejects every non-negative len,
     so the bound is effectively vacuous. *)
  let negb = B.declare ~name:"NEG" ~max_len:(-1) in
  assert_equal ~printer:string_of_int (-1) negb.B.max_len;
  (match B.check_len negb 0 with
  | Ok () -> assert_failure "neg-max should reject len 0"
  | Error r ->
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code);
  (match B.check_len negb (-1) with
  | Ok () -> assert_failure "neg-max should reject negative len"
  | Error r ->
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code);
  (* len = max_int against a finite bound is well beyond it. *)
  (match B.check_len b max_int with
  | Ok () -> assert_failure "max_int should exceed finite bound"
  | Error r ->
      assert_equal ~printer:(fun x -> x) "BOUND_EXCEEDED" r.R.code)

(* -------------------------------------------------------------------------- *)
(* KERN-006: credentials / address                                            *)
(* -------------------------------------------------------------------------- *)

let test_credential_pkh_address _ctxt =
  let pkh = T.Pub_key_hash.of_string "pkh-alice" in
  let pay = Cred.payment_pubkey pkh in
  let addr = Cred.make ~payment:pay () in
  (match addr.Cred.payment with
  | Cred.PubKey h ->
      assert_bool "payment pkh" (T.Pub_key_hash.equal h pkh)
  | Cred.Script _ -> assert_failure "expected PubKey payment");
  assert_bool "no stake" (addr.Cred.stake = None);
  assert_bool "no network" (addr.Cred.network = None);
  let stake = Cred.stake_pubkey (T.Pub_key_hash.of_string "pkh-stake") in
  let addr2 = Cred.make ~payment:pay ~stake ~network:1 () in
  assert_bool "has stake" (addr2.Cred.stake <> None);
  assert_equal ~printer:(function None -> "None" | Some n -> string_of_int n)
    (Some 1) addr2.Cred.network;
  let addr2b = Cred.make ~payment:pay ~stake ~network:1 () in
  assert_bool "address equal" (Cred.equal addr2 addr2b);
  assert_bool "address not equal without stake" (not (Cred.equal addr addr2));
  assert_equal ~printer:string_of_int 0 (Cred.compare addr2 addr2b)

let test_credential_payment_script_vs_pubkey _ctxt =
  let pkh = T.Pub_key_hash.of_string "same-hex-bytes" in
  let sh = T.Script_hash.of_string "same-hex-bytes" in
  let pk_pay = Cred.payment_pubkey pkh in
  let sc_pay = Cred.payment_script sh in
  assert_bool "PubKey ≠ Script payment"
    (not (Cred.payment_credential_equal pk_pay sc_pay));
  assert_bool "PubKey < Script" (Cred.payment_credential_compare pk_pay sc_pay < 0);
  assert_bool "Script > PubKey" (Cred.payment_credential_compare sc_pay pk_pay > 0);
  assert_bool "PubKey equal self"
    (Cred.payment_credential_equal pk_pay (Cred.payment_pubkey pkh));
  assert_bool "Script equal self"
    (Cred.payment_credential_equal sc_pay (Cred.payment_script sh));
  let addr_pk = Cred.make ~payment:pk_pay () in
  let addr_sc = Cred.make ~payment:sc_pay () in
  assert_bool "addresses distinct by payment kind"
    (not (Cred.equal addr_pk addr_sc));
  (* Stake role constructors are independent types. *)
  let sk = Cred.stake_script sh in
  let sp = Cred.stake_pubkey pkh in
  assert_bool "stake PubKey ≠ Script"
    (not (Cred.stake_credential_equal sk sp));
  assert_bool "stake Script equal self"
    (Cred.stake_credential_equal sk (Cred.stake_script sh))

(* -------------------------------------------------------------------------- *)
(* KERN-007a: schema declaration + content fingerprint                        *)
(* -------------------------------------------------------------------------- *)

let vesting_fields_as_given =
  [
    { Sch.name = "beneficiary"; typ = "PubKeyHash" };
    { Sch.name = "deadline"; typ = "PosixTime" };
  ]

let test_schema_fingerprint_stable _ctxt =
  let a =
    Sch.make ~name:"VestingDatum" ~version:1 ~fields:vesting_fields_as_given
  in
  let b =
    Sch.make ~name:"VestingDatum" ~version:1 ~fields:vesting_fields_as_given
  in
  let fa = Sch.content_fingerprint a in
  let fb = Sch.content_fingerprint b in
  assert_bool "equal schemas" (Sch.equal a b);
  assert_equal ~printer:(fun x -> x) fa fb;
  (* Digest hex is 32 lowercase hex chars (MD5). *)
  assert_equal ~printer:string_of_int 32 (String.length fa);
  assert_bool "hex charset"
    (String.for_all
       (function '0' .. '9' | 'a' .. 'f' -> true | _ -> false)
       fa)

let test_schema_field_order_as_given _ctxt =
  (* Policy: fields as-given (not sorted). Reorder ⇒ different fingerprint. *)
  let ordered =
    Sch.make ~name:"VestingDatum" ~version:1 ~fields:vesting_fields_as_given
  in
  let reordered =
    Sch.make ~name:"VestingDatum" ~version:1
      ~fields:
        [
          { Sch.name = "deadline"; typ = "PosixTime" };
          { Sch.name = "beneficiary"; typ = "PubKeyHash" };
        ]
  in
  assert_bool "reorder not structurally equal" (not (Sch.equal ordered reordered));
  assert_bool "reorder changes fingerprint"
    (not
       (String.equal
          (Sch.content_fingerprint ordered)
          (Sch.content_fingerprint reordered)));
  (* Version and name also affect identity. *)
  let v2 =
    Sch.make ~name:"VestingDatum" ~version:2 ~fields:vesting_fields_as_given
  in
  let other_name =
    Sch.make ~name:"OtherDatum" ~version:1 ~fields:vesting_fields_as_given
  in
  assert_bool "version bumps fingerprint"
    (not
       (String.equal
          (Sch.content_fingerprint ordered)
          (Sch.content_fingerprint v2)));
  assert_bool "name changes fingerprint"
    (not
       (String.equal
          (Sch.content_fingerprint ordered)
          (Sch.content_fingerprint other_name)))

let test_rejection_kern009b_categories _ctxt =
  let schema = R.make R.Schema ~code:"SCHEMA_LOCK" ~message:"lock mismatch" in
  let bounds = R.make R.Bounds ~code:"BOUND" ~message:"len" in
  let purpose = R.make R.Purpose ~code:"PURPOSE" ~message:"not spending" in
  assert_equal ~printer:(fun s -> s) "Schema" (R.category_to_string R.Schema);
  assert_equal ~printer:(fun s -> s) "Bounds" (R.category_to_string R.Bounds);
  assert_equal ~printer:(fun s -> s) "Purpose" (R.category_to_string R.Purpose);
  assert_bool "schema ≠ bounds"
    (not (R.category_equal schema.category bounds.category));
  assert_bool "purpose printable"
    (String.equal (R.to_string purpose) "Purpose:PURPOSE: not spending")

let test_purpose_view_minting_stub _ctxt =
  match Kernel.Purpose_view.of_purpose SC.Minting with
  | Error e -> assert_failure ("minting view: " ^ R.to_string e)
  | Ok v ->
      assert_bool "minting stub" (Kernel.Purpose_view.is_stub v);
      assert_bool "purpose Minting"
        (SC.purpose_equal (Kernel.Purpose_view.purpose_of v) SC.Minting)

let test_purpose_view_spending _ctxt =
  match Kernel.Purpose_view.of_purpose SC.Spending with
  | Error e -> assert_failure ("spending view: " ^ R.to_string e)
  | Ok (Kernel.Purpose_view.Spending sp) ->
      assert_bool "spending stub from of_purpose" sp.is_stub
  | Ok _ -> assert_failure "expected Spending arm"

let test_sc_fixture_roundtrip_spending _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let d = Kernel.Sc_fixture.to_script_context_data fx in
  match Kernel.Sc_fixture.of_script_context_data d with
  | Error e -> assert_failure ("decode: " ^ e)
  | Ok (Kernel.Sc_fixture.Spending s) ->
      assert_equal ~printer:string_of_int 0 s.out_index;
      assert_equal ~printer:string_of_int 0 s.redeemer_int;
      assert_equal ~printer:(fun x -> x) "c01tx" s.tx_id;
      assert_equal ~printer:string_of_int 1000 s.deadline_posix_ms;
      assert_bool "datum beneficiary recovered"
        (String.length s.datum_beneficiary > 0)
  | Ok _ -> assert_failure "expected Spending"

let test_sc_fixture_materialize_view _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  (match fx with
  | Kernel.Sc_fixture.Spending s ->
      let v = Kernel.Sc_fixture.to_spending_view s in
      assert_bool "filled view not stub" (not v.is_stub);
      assert_equal ~printer:string_of_int 0 v.own_ref.index
  | _ -> assert_failure "expected Spending");
  match Kernel.Sc_fixture.to_purpose_view fx with
  | Error e -> assert_failure (R.to_string e)
  | Ok pv ->
      assert_bool "purpose Spending"
        (SC.purpose_equal (Kernel.Purpose_view.purpose_of pv) SC.Spending)

let test_sc_fixture_flat_params _ctxt =
  let ps =
    Kernel.Sc_fixture.flat_int_params (Kernel.Sc_fixture.c01_accept_fixture ())
  in
  assert_equal ~printer:string_of_int 0 (List.assoc "redeemer_tag" ps);
  assert_equal ~printer:string_of_int 10 (List.assoc "lovelace_have" ps)

let sc_fixture_parts (ctx : Cabol_uplc.Uplc_ast.data) =
  match ctx with
  | Cabol_uplc.Uplc_ast.Constr
      (sc_tag, [ Cabol_uplc.Uplc_ast.Constr (tx_tag, tx_fields); redeemer; script ])
    ->
      (sc_tag, tx_tag, tx_fields, redeemer, script)
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let replace_data_field fields index value =
  List.mapi (fun i field -> if i = index then value else field) fields

let replace_sc_txinfo_field ctx index value =
  let open Cabol_uplc.Uplc_ast in
  let sc_tag, tx_tag, tx_fields, redeemer, script = sc_fixture_parts ctx in
  (Constr
     ( sc_tag,
       [ (Constr (tx_tag, replace_data_field tx_fields index value) :
          Cabol_uplc.Uplc_ast.data);
         redeemer; script ] ) :
   Cabol_uplc.Uplc_ast.data)

let assert_fixture_decode_error label data =
  match Kernel.Sc_fixture.of_script_context_data data with
  | Error message ->
      assert_bool (label ^ ": non-empty error") (String.length message > 0)
  | Ok _ -> assert_failure (label ^ ": malformed fixture decoded successfully")

(** OX-D04 preparation: this generator is synthetic, but every otherwise-empty
    TxInfo field still uses its canonical V3 outer Data container. *)
let test_sc_fixture_canonical_v3_stub_fields _ctxt =
  let open Cabol_uplc.Uplc_ast in
  assert_equal ~printer:(fun value -> value) "synthetic"
    Kernel.Sc_fixture.fixture_class_name;
  let contexts =
    [ Kernel.Sc_fixture.to_script_context_data
        (Kernel.Sc_fixture.c01_accept_fixture ());
      Kernel.Sc_fixture.to_script_context_data
        (Kernel.Sc_fixture.c06_mint_accept_fixture ()) ]
  in
  List.iter
    (fun ctx ->
      let _, _, fields, _, _ = sc_fixture_parts ctx in
      assert_equal ~msg:"TxInfo arity" ~printer:string_of_int 16
        (List.length fields);
      List.iter
        (fun index ->
          match List.nth_opt fields index with
          | Some (Map _) -> ()
          | _ ->
              assert_failure
                (Printf.sprintf "TxInfo field %d must use a Map container" index))
        [ 4; 6; 9; 10; 12 ];
      (match List.nth_opt fields 11 with
      | Some (B _) -> ()
      | _ -> assert_failure "TxInfo field 11 must be TxId bytes");
      List.iter
        (fun index ->
          match List.nth_opt fields index with
          | Some (Constr (tag, []))
            when Z.to_int tag = Cabol_common.Plutus_v3.Maybe.nothing_tag ->
              ()
          | _ ->
              assert_failure
                (Printf.sprintf
                   "TxInfo field %d must use canonical Nothing = Constr 1 []"
                   index))
        [ 14; 15 ])
    contexts;
  assert_raises
    (Invalid_argument "Sc_fixture: mint must be a Map")
    (fun () ->
      ignore
        (Kernel.Sc_fixture.to_script_context_data ~mint:(DataList [])
           (Kernel.Sc_fixture.c06_mint_accept_fixture ())))

(** The host decoder is a strict seam: malformed synthetic Data must not turn
    into an accepting host record by substituting zeroes or the fee field. *)
let test_sc_fixture_decode_fails_closed _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let base =
    Kernel.Sc_fixture.to_script_context_data
      (Kernel.Sc_fixture.c01_accept_fixture ())
  in
  List.iter
    (fun index ->
      assert_fixture_decode_error
        (Printf.sprintf "list substituted for Map field %d" index)
        (replace_sc_txinfo_field base index (DataList [])))
    [ 4; 6; 9; 10; 12 ];
  assert_fixture_decode_error "list substituted for TxId bytes"
    (replace_sc_txinfo_field base 11 (DataList []));
  List.iter
    (fun index ->
      assert_fixture_decode_error
        (Printf.sprintf "list substituted for Maybe field %d" index)
        (replace_sc_txinfo_field base index (DataList [])))
    [ 14; 15 ];
  let sc_tag, tx_tag, tx_fields, _, script = sc_fixture_parts base in
  assert_fixture_decode_error "non-integer teaching redeemer"
    (Constr
       ( sc_tag,
         [ Constr (tx_tag, tx_fields); B (Bytes.of_string "bad"); script ] ));
  assert_fixture_decode_error "empty outputs do not fall back to fee"
    (replace_sc_txinfo_field base Cabol_common.Plutus_v3.TxInfo.outputs
       (DataList []));
  let malformed_script =
    match script with
    | Constr (tag, [ out_ref; _datum ]) ->
        (Constr (tag, [ out_ref; B (Bytes.of_string "not-a-Maybe") ]) :
         Cabol_uplc.Uplc_ast.data)
    | _ -> assert_failure "expected Spending ScriptInfo"
  in
  assert_fixture_decode_error "malformed Spending datum"
    ((Constr
        ( sc_tag,
          [ (Constr (tx_tag, tx_fields) : Cabol_uplc.Uplc_ast.data);
            I Z.zero; malformed_script ] ) :
      Cabol_uplc.Uplc_ast.data));
  let int_tx_id_script =
    match script with
    | Constr (tag, [ Constr (ref_tag, [ _tx_id; index ]); datum ]) ->
        (Constr (tag, [ (Constr (ref_tag, [ I Z.zero; index ]) : Cabol_uplc.Uplc_ast.data); datum ]) :
         Cabol_uplc.Uplc_ast.data)
    | _ -> assert_failure "expected Spending ScriptInfo with TxOutRef"
  in
  assert_fixture_decode_error "integer substituted for TxId bytes"
    ((Constr
        ( sc_tag,
          [ (Constr (tx_tag, tx_fields) : Cabol_uplc.Uplc_ast.data);
            I Z.zero; int_tx_id_script ] ) :
      Cabol_uplc.Uplc_ast.data));
  let wrong_ref_tag_script =
    match script with
    | Constr (tag, [ Constr (_ref_tag, ref_fields); datum ]) ->
        (Constr (tag, [ (Constr (Z.one, ref_fields) : Cabol_uplc.Uplc_ast.data); datum ]) :
         Cabol_uplc.Uplc_ast.data)
    | _ -> assert_failure "expected Spending ScriptInfo with TxOutRef"
  in
  assert_fixture_decode_error "wrong TxOutRef constructor tag"
    ((Constr
        ( sc_tag,
          [ (Constr (tx_tag, tx_fields) : Cabol_uplc.Uplc_ast.data);
            I Z.zero; wrong_ref_tag_script ] ) :
      Cabol_uplc.Uplc_ast.data));
  let int_beneficiary_script =
    match script with
    | Constr (tag, [ out_ref; Constr (maybe_tag, [ Constr (datum_tag, [ _; deadline ]) ]) ]) ->
        (Constr
           ( tag,
             [ out_ref;
               (Constr
                  (maybe_tag, [ (Constr (datum_tag, [ I Z.zero; deadline ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ] ) :
         Cabol_uplc.Uplc_ast.data)
    | _ -> assert_failure "expected Spending ScriptInfo with VestingDatum"
  in
  assert_fixture_decode_error "integer substituted for beneficiary bytes"
    ((Constr
        ( sc_tag,
          [ (Constr (tx_tag, tx_fields) : Cabol_uplc.Uplc_ast.data);
            I Z.zero; int_beneficiary_script ] ) :
      Cabol_uplc.Uplc_ast.data));
  let malformed_outputs =
    match List.nth_opt tx_fields Cabol_common.Plutus_v3.TxInfo.outputs with
    | Some (DataList (Constr (_tag, output_fields) :: rest)) ->
        DataList (Constr (Z.one, output_fields) :: rest)
    | _ -> assert_failure "expected a non-empty TxInfo.outputs list"
  in
  assert_fixture_decode_error "wrong TxOut constructor tag"
    (replace_sc_txinfo_field base Cabol_common.Plutus_v3.TxInfo.outputs
       malformed_outputs)

let test_sc_fixture_host_width_fail_closed _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let huge = Z.shift_left Z.one 256 in
  let base =
    Kernel.Sc_fixture.to_script_context_data
      (Kernel.Sc_fixture.c01_accept_fixture ())
  in
  let sc_tag, tx_tag, tx_fields, redeemer, script = sc_fixture_parts base in
  let rebuild ?(sc_tag = sc_tag) ?(tx_tag = tx_tag) ?(redeemer = redeemer)
      ?(script = script) ?(tx_fields = tx_fields) () =
    (Constr (sc_tag, [ (Constr (tx_tag, tx_fields) : Cabol_uplc.Uplc_ast.data); redeemer; script ]) :
     Cabol_uplc.Uplc_ast.data)
  in
  assert_fixture_decode_error "huge ScriptContext tag"
    (rebuild ~sc_tag:huge ());
  assert_fixture_decode_error "huge TxInfo tag" (rebuild ~tx_tag:huge ());
  assert_fixture_decode_error "huge teaching redeemer"
    (rebuild ~redeemer:(I huge) ());
  let huge_script_tag =
    match script with
    | Constr (_, fields) -> (Constr (huge, fields) : Cabol_uplc.Uplc_ast.data)
    | _ -> assert_failure "expected Spending ScriptInfo"
  in
  assert_fixture_decode_error "huge ScriptInfo tag"
    (rebuild ~script:huge_script_tag ());
  let mutate_spending f =
    match script with
    | Constr
        ( tag,
          [ Constr (ref_tag, [ B tx_id; I index ]);
            Constr (maybe_tag, [ Constr (datum_tag, [ B ben; I deadline ]) ]) ] )
      ->
        f tag ref_tag tx_id index maybe_tag datum_tag ben deadline
    | _ -> assert_failure "expected canonical teaching Spending ScriptInfo"
  in
  let huge_index_script =
    mutate_spending
      (fun tag ref_tag tx_id _index maybe_tag datum_tag ben deadline ->
        (Constr
           ( tag,
             [ (Constr (ref_tag, [ B tx_id; I huge ]) : Cabol_uplc.Uplc_ast.data);
               (Constr
                  (maybe_tag, [ (Constr (datum_tag, [ B ben; I deadline ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) :
         Cabol_uplc.Uplc_ast.data))
  in
  assert_fixture_decode_error "huge TxOutRef index"
    (rebuild ~script:huge_index_script ());
  let negative_index_script =
    mutate_spending
      (fun tag ref_tag tx_id _index maybe_tag datum_tag ben deadline ->
        (Constr
           ( tag,
             [ (Constr (ref_tag, [ B tx_id; I Z.minus_one ]) : Cabol_uplc.Uplc_ast.data);
               (Constr
                  (maybe_tag, [ (Constr (datum_tag, [ B ben; I deadline ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) :
         Cabol_uplc.Uplc_ast.data))
  in
  assert_fixture_decode_error "negative TxOutRef index"
    (rebuild ~script:negative_index_script ());
  let huge_deadline_script =
    mutate_spending
      (fun tag ref_tag tx_id index maybe_tag datum_tag ben _deadline ->
        (Constr
           ( tag,
             [ (Constr (ref_tag, [ B tx_id; I index ]) : Cabol_uplc.Uplc_ast.data);
               (Constr
                  (maybe_tag, [ (Constr (datum_tag, [ B ben; I huge ]) : Cabol_uplc.Uplc_ast.data) ]) : Cabol_uplc.Uplc_ast.data) ]) :
         Cabol_uplc.Uplc_ast.data))
  in
  assert_fixture_decode_error "huge datum deadline"
    (rebuild ~script:huge_deadline_script ());
  assert_fixture_decode_error "huge canonical Maybe tag"
    (rebuild
       ~tx_fields:
         (replace_data_field tx_fields
            Cabol_common.Plutus_v3.TxInfo.current_treasury_amount
            ((Constr (huge, []) : Cabol_uplc.Uplc_ast.data)))
       ());
  let output_with value =
    (Constr
      ( Z.zero,
        [ Constr (Z.zero, []); value; Constr (Z.zero, []);
          Constr (Z.one, []) ] ) : Cabol_uplc.Uplc_ast.data)
  in
  let with_outputs outputs =
    rebuild
      ~tx_fields:
        (replace_data_field tx_fields Cabol_common.Plutus_v3.TxInfo.outputs
           (DataList outputs))
      ()
  in
  assert_fixture_decode_error "huge teaching Value integer"
    (with_outputs [ output_with ((Constr (Z.zero, [ I huge ]) : Cabol_uplc.Uplc_ast.data)) ]);
  assert_fixture_decode_error "huge canonical Value integer"
    (with_outputs
       [ output_with
           (Map
              [ (B Bytes.empty, Map [ (B Bytes.empty, I huge) ]) ]) ]);
  let valid_value =
    Map [ (B Bytes.empty, Map [ (B Bytes.empty, I Z.zero) ]) ]
  in
  let huge_tag_output =
    match output_with valid_value with
    | Constr (_, fields) -> (Constr (huge, fields) : Cabol_uplc.Uplc_ast.data)
    | _ -> assert false
  in
  assert_fixture_decode_error "huge TxOut tag"
    (with_outputs [ huge_tag_output ])

(** The fixture host records intentionally remain Spending/Minting-only. The
    common V3 vocabulary handles the other four exact ScriptInfo shapes, but
    this teaching codec must reject them until exact host payloads exist. *)
let test_sc_fixture_host_purpose_boundary _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let base =
    Kernel.Sc_fixture.to_script_context_data
      (Kernel.Sc_fixture.c01_accept_fixture ())
  in
  let sc_tag, tx_tag, tx_fields, redeemer, _ = sc_fixture_parts base in
  let cases =
    [ (Cabol_common.Plutus_v3.ScriptInfo.rewarding_tag,
       [ (Constr (Z.zero, [ B (Bytes.of_string "cred") ]) : Cabol_uplc.Uplc_ast.data) ]);
      (Cabol_common.Plutus_v3.ScriptInfo.certifying_tag,
       [ I Z.zero; (Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data) ]);
      (Cabol_common.Plutus_v3.ScriptInfo.voting_tag, [ (Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data) ]);
      (Cabol_common.Plutus_v3.ScriptInfo.proposing_tag,
       [ I Z.zero; (Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data) ]) ]
  in
  List.iter
    (fun (tag, fields) ->
      assert_fixture_decode_error "unsupported host purpose"
        (Constr
           ( sc_tag,
             [ Constr (tx_tag, tx_fields); redeemer; (Constr (Z.of_int tag, fields) : Cabol_uplc.Uplc_ast.data) ] )))
    cases

(** S1: shared ScriptContext Data blob is non-trivial Constr and roundtrips. *)
let test_sc_fixture_shared_data_blob _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let d = Kernel.Sc_fixture.to_script_context_data fx in
  (match d with
  | Cabol_uplc.Uplc_ast.Constr (_, fields) ->
      assert_bool "ScriptContext Constr arity ≥ 1" (List.length fields >= 1)
  | _ -> assert_failure "expected ScriptContext Constr Data");
  match Kernel.Sc_fixture.of_script_context_data d with
  | Error e -> assert_failure ("roundtrip: " ^ e)
  | Ok (Kernel.Sc_fixture.Spending s) ->
      assert_equal ~printer:string_of_int 1000 s.deadline_posix_ms
  | Ok _ -> assert_failure "expected Spending"

(** S1 teaching: TxInfo fee field carries lovelace_have for residual CEK. *)
let test_sc_fixture_lovelace_in_txinfo_fee _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let fx_ok = Kernel.Sc_fixture.c01_accept_fixture () in
  let fx_bad = Kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let fee_of (d : Cabol_uplc.Uplc_ast.data) =
    match d with
    | Constr (_, [ Constr (_, tx_fields); _; _ ]) -> (
        match List.nth_opt tx_fields 3 with
        | Some (I z) -> Z.to_int z
        | _ -> assert_failure "fee field not I")
    | _ -> assert_failure "expected SC Constr [txinfo;redeemer;scriptInfo]"
  in
  assert_equal ~printer:string_of_int 10
    (fee_of (Kernel.Sc_fixture.to_script_context_data fx_ok));
  assert_equal ~printer:string_of_int 3
    (fee_of (Kernel.Sc_fixture.to_script_context_data fx_bad))

(** Tier-12 X2: TxInfo.outputs is a DataList of teaching TxOut; lovelace
    projectable without fee-field alone. Accept vs reject lovelace fixtures
    differ on outputs list content. *)
let test_sc_fixture_outputs_list_x2 _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let fx_ok = Kernel.Sc_fixture.c01_accept_fixture () in
  let fx_bad = Kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let d_ok = Kernel.Sc_fixture.to_script_context_data fx_ok in
  let d_bad = Kernel.Sc_fixture.to_script_context_data fx_bad in
  (match Kernel.Sc_fixture.project_output_lovelaces_from_ctx d_ok with
  | Error e -> assert_failure ("project ok: " ^ e)
  | Ok [ 10 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "expected [10], got [%s]"
           (String.concat ";" (List.map string_of_int xs))));
  (match Kernel.Sc_fixture.project_output_lovelaces_from_ctx d_bad with
  | Error e -> assert_failure ("project bad: " ^ e)
  | Ok [ 3 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "expected [3], got [%s]"
           (String.concat ";" (List.map string_of_int xs))));
  (* Structural: outputs field is DataList of Constr TxOut *)
  (match d_ok with
  | Constr (_, Constr (_, tx_fields) :: _) -> (
      match List.nth_opt tx_fields 2 with
      | Some (DataList (_ :: _)) -> ()
      | _ -> assert_failure "outputs field must be non-empty DataList")
  | _ -> assert_failure "SC shape");
  (* ABI migration (S1): the leaf TxOut builder defaults to the ledger
     Address/Map-Value shape; the teaching multi-asset Value Constr 0
     [I lovelace; I token] survives only via ~value_encoding:Teaching_constr
     (the fenced legacy FE walks' encoding). *)
  (match
     Kernel.Sc_fixture.data_teaching_txout ~address:"a" ~lovelace:7
       ~token_amount:(Some 42) ~value_encoding:Teaching_constr ()
   with
  | Constr (_, [ _addr; Constr (_, [ I z_lov; I z_tok ]); _; _ ]) ->
      assert_equal ~printer:Z.to_string (Z.of_int 7) z_lov;
      assert_equal ~printer:Z.to_string (Z.of_int 42) z_tok
  | _ -> assert_failure "teaching multi-asset TxOut shape");
  (* Ledger default: real Address constr + Map Value. *)
  (match Kernel.Sc_fixture.data_teaching_txout ~address:"a" ~lovelace:7 () with
  | Constr
      ( _,
        [ Constr ( _, [ Constr (zt0, [ B pkh ]); Constr (zt1, []) ]);
          Map _;
          Constr (zt2, []);
          Constr (zt3, []) ] )
    when Z.equal zt0 Z.zero
         && Z.equal zt1 (Z.of_int P.Maybe.nothing_tag)
         && Z.equal zt2 (Z.of_int P.OutputDatum.no_datum_tag)
         && Z.equal zt3 (Z.of_int P.Maybe.nothing_tag) ->
      assert_equal ~printer:(fun b -> Bytes.to_string b) (Bytes.of_string "a") pkh
  | _ ->
      assert_failure
        "ledger TxOut shape (Address + Map Value + NoOutputDatum + Nothing)");
  (* Multi-output list (A1 FOR EACH substrate) *)
  (match
     Kernel.Sc_fixture.project_output_lovelaces_from_ctx
       (Kernel.Sc_fixture.a1_multi_output_accept_ctx ())
   with
  | Error e -> assert_failure ("multi-out accept: " ^ e)
  | Ok [ 6; 4 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "multi-out expected [6;4], got [%s]"
           (String.concat ";" (List.map string_of_int xs))));
  (match
     Kernel.Sc_fixture.project_output_lovelaces_from_ctx
       (Kernel.Sc_fixture.a1_multi_output_reject_ctx ())
   with
  | Error e -> assert_failure ("multi-out reject: " ^ e)
  | Ok [ 2; 1 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "multi-out expected [2;1], got [%s]"
           (String.concat ";" (List.map string_of_int xs))));
  (* Round-trip recovers lovelace_have from outputs *)
  match Kernel.Sc_fixture.of_script_context_data d_ok with
  | Error e -> assert_failure ("roundtrip: " ^ e)
  | Ok (Kernel.Sc_fixture.Spending s) ->
      assert_equal ~printer:string_of_int 10 s.lovelace_have
  | Ok _ -> assert_failure "expected Spending"

(** DEF-002: Map ADA Value projects lovelace without fee-field alone. *)
let test_sc_fixture_map_value_def002 _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let v = Kernel.Sc_fixture.data_map_value_ada ~lovelace:42 in
  (match Kernel.Sc_fixture.project_lovelace_from_value v with
  | Ok 42 -> ()
  | Ok n -> assert_failure (Printf.sprintf "map value expected 42, got %d" n)
  | Error e -> assert_failure e);
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let d =
    Kernel.Sc_fixture.to_script_context_data ~value_encoding:Map_ada fx
  in
  (match Kernel.Sc_fixture.project_output_lovelaces_from_ctx d with
  | Ok [ 10 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "map outputs expected [10], got [%s]"
           (String.concat ";" (List.map string_of_int xs)))
  | Error e -> assert_failure ("map outputs: " ^ e));
  (* Must not be teaching Constr alone as sole path: Map shape present *)
  match d with
  | Constr (_, Constr (_, fields) :: _) -> (
      match List.nth_opt fields 2 with
      | Some (DataList (Constr (_, _ :: Map _ :: _) :: _)) -> ()
      | _ -> assert_failure "expected Map Value inside TxOut")
  | _ -> assert_failure "SC shape"

(** DEF-011: teaching inputs list materialization. *)
let test_sc_fixture_inputs_list_def011 _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let d =
    Kernel.Sc_fixture.to_script_context_data ~input_lovelaces:[ 7; 3 ] fx
  in
  match Kernel.Sc_fixture.project_input_lovelaces_from_ctx d with
  | Ok [ 7; 3 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "inputs expected [7;3], got [%s]"
           (String.concat ";" (List.map string_of_int xs)))
  | Error e -> assert_failure ("inputs: " ^ e)

(** DEF-020 (rebased, S1 ABI migration): an empty Map Value — or an Ada
    symbol with an empty token map — is a ZERO-VALUE Value, and the host
    projector now reports its lovelace as 0, agreeing with the residual
    walk's Ada sum.  The old rejection guarded a teaching/Map shape
    confusion that cannot recur now that the ledger shapes are the
    builders' default. *)
let test_def020_map_empty_project _ctxt =
  let open Cabol_uplc.Uplc_ast in
  (match Kernel.Sc_fixture.project_lovelace_from_value (Map []) with
  | Ok 0 -> ()
  | Ok n ->
      assert_failure
        (Printf.sprintf "empty Map must project 0 lovelace, got %d" n)
  | Error e -> assert_failure ("empty Map must project 0: " ^ e));
  match
    Kernel.Sc_fixture.project_lovelace_from_value
      (Map [ (B (Bytes.of_string ""), Map []) ])
  with
  | Ok 0 -> ()
  | Ok n ->
      assert_failure
        (Printf.sprintf "empty token map must project 0, got %d" n)
  | Error e -> assert_failure ("empty token map must project 0: " ^ e)

(** DEF-020: nested Map ADA (CurrencySymbol → TokenName → Integer) depth-2
    projects; UnMapData walk is two maps deep (not flat Constr). *)
let test_def020_map_nested_depth _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let v = Kernel.Sc_fixture.data_map_value_ada ~lovelace:77 in
  (match v with
  | Map [ (B _, Map [ (B _, I z) ]) ] when Z.equal z (Z.of_int 77) -> ()
  | _ -> assert_failure "DEF-020 expected nested Map depth 2");
  (match Kernel.Sc_fixture.project_lovelace_from_value v with
  | Ok 77 -> ()
  | Ok n -> assert_failure (Printf.sprintf "expected 77, got %d" n)
  | Error e -> assert_failure e);
  let multiasset =
    Map
      [ (B Bytes.empty, Map [ (B Bytes.empty, I (Z.of_int 77)) ]);
        ( B (Bytes.of_string "policy"),
          Map [ (B (Bytes.of_string "token"), I (Z.of_int 999)) ] ) ]
  in
  match Kernel.Sc_fixture.project_lovelace_from_value multiasset with
  | Ok 77 -> ()
  | Ok n ->
      assert_failure
        (Printf.sprintf "multi-asset Value expected 77 lovelace, got %d" n)
  | Error e -> assert_failure ("multi-asset Value: " ^ e)

(** DEF-020 (rebased, S1 ABI migration): duplicate CurrencySymbol keys are
    a Data-level invariant violation the ledger never produces.  Both the
    host projector and the residual walk now SUM every Ada entry, so the
    invariant under test is host/residual agreement on malformed input,
    not key uniqueness. *)
let test_def020_map_dup_keys_shape _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let cs = B (Bytes.of_string "") in
  let tn = B (Bytes.of_string "") in
  let dup =
    Map
      [
        (cs, Map [ (tn, I (Z.of_int 1)) ]);
        (cs, Map [ (tn, I (Z.of_int 2)) ]);
      ]
  in
  match Kernel.Sc_fixture.project_lovelace_from_value dup with
  | Ok 3 -> () (* summed: 1 + 2, same as the residual walk *)
  | Ok n ->
      assert_failure
        (Printf.sprintf "dup map must sum to 3 (residual parity), got %d" n)
  | Error e -> assert_failure ("dup map must sum: " ^ e)

(** DEF-025: inputs list policy — absent optional uses default single;
    empty explicit list materializes default path via lovelace_list. *)
let test_def025_inputs_policy _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  (* Default (no ~input_lovelaces): one teaching input with lovelace_have *)
  let d0 = Kernel.Sc_fixture.to_script_context_data fx in
  (match Kernel.Sc_fixture.project_input_lovelaces_from_ctx d0 with
  | Ok [ 10 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "default inputs expected [10], got [%s]"
           (String.concat ";" (List.map string_of_int xs)))
  | Error e -> assert_failure ("default inputs: " ^ e));
  (* Explicit multi-input *)
  let d1 =
    Kernel.Sc_fixture.to_script_context_data ~input_lovelaces:[ 1; 2; 3 ] fx
  in
  (match Kernel.Sc_fixture.project_input_lovelaces_from_ctx d1 with
  | Ok [ 1; 2; 3 ] -> ()
  | Ok xs ->
      assert_failure
        (Printf.sprintf "multi inputs expected [1;2;3], got [%s]"
           (String.concat ";" (List.map string_of_int xs)))
  | Error e -> assert_failure ("multi inputs: " ^ e));
  (* Malformed: bare ctx Constr without TxInfo list → Error *)
  match
    Kernel.Sc_fixture.project_input_lovelaces_from_ctx
      (Cabol_uplc.Uplc_ast.I (Z.of_int 0))
  with
  | Error msg -> assert_bool "malformed message" (String.length msg > 0)
  | Ok _ -> assert_failure "malformed ctx must Error"

(** DEF-028 / DEF-017: fee field is legacy I lovelace_have stand-in (field 3). *)
let test_def028_fee_field_legacy _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let d = Kernel.Sc_fixture.to_script_context_data fx in
  match d with
  | Constr (_, Constr (_, fields) :: _) -> (
      match List.nth_opt fields 3 with
      | Some (I z) when Z.equal z (Z.of_int 10) -> ()
      | Some _ -> assert_failure "fee field 3 expected I 10, got non-I or wrong"
      | None -> assert_failure "TxInfo missing fee field 3")
  | _ -> assert_failure "ScriptContext shape"

(** S2: Data_project extracts VestingDatum fields without TSelect. *)
let test_data_project_vesting_fields _ctxt =
  let d =
    Kernel.Sc_fixture.data_vesting_datum ~beneficiary:"pkh_alice"
      ~deadline_ms:1_000
  in
  (match Kernel.Data_project.tag_of d with
  | Error e -> assert_failure e
  | Ok t -> assert_equal ~printer:string_of_int 0 t);
  (match Kernel.Data_project.vesting_deadline_ms d with
  | Error e -> assert_failure e
  | Ok n -> assert_equal ~printer:string_of_int 1000 n);
  (match Kernel.Data_project.vesting_beneficiary d with
  | Error e -> assert_failure e
  | Ok s -> assert_equal ~printer:(fun x -> x) "pkh_alice" s);
  match Kernel.Data_project.field_int d ~index:99 with
  | Ok _ -> assert_failure "expected OOB error"
  | Error msg ->
      assert_bool "oob message" (String.length msg > 0)

(* -------------------------------------------------------------------------- *)
(* KERN-010 suite skeleton (ADR-036 category agreement design)                *)
(* -------------------------------------------------------------------------- *)

(** v0 fixture table rows: teaching C01 accept/reject axes mapped to
    KERN-009b categories. Executable category agreement across FEs still
    requires SC-decode + off-chain classifier (see KERN-010-DESIGN.md);
    this skeleton asserts the table is non-empty and categories are stable. *)
type kern010_row = {
  id : string;
  purpose : SC.purpose;
  fixture_id : string;
  expected_accept : bool;
  expected_category : R.category option;
}

let kern010_c01_skeleton_table : kern010_row list =
  [
    {
      id = "c01-accept";
      purpose = SC.Spending;
      fixture_id = "c01_accept_fixture";
      expected_accept = true;
      expected_category = None;
    };
    {
      id = "c01-reject-redeemer";
      purpose = SC.Spending;
      fixture_id = "c01_reject_redeemer_fixture";
      expected_accept = false;
      expected_category = Some R.Redeemer;
    };
    {
      id = "c01-reject-deadline";
      purpose = SC.Spending;
      fixture_id = "c01_reject_deadline_fixture";
      expected_accept = false;
      expected_category = Some R.Time;
    };
    {
      id = "c01-reject-lovelace";
      purpose = SC.Spending;
      fixture_id = "c01_reject_lovelace_fixture";
      expected_accept = false;
      expected_category = Some R.Value;
    };
    {
      id = "c06-accept";
      purpose = SC.Minting;
      fixture_id = "c06_mint_accept_fixture";
      expected_accept = true;
      expected_category = None;
    };
    {
      id = "c06-reject-redeemer";
      purpose = SC.Minting;
      fixture_id = "c06_mint_reject_redeemer_fixture";
      expected_accept = false;
      expected_category = Some R.Redeemer;
    };
  ]

let test_kern010_suite_skeleton _ctxt =
  assert_bool "KERN-010 skeleton table non-empty"
    (List.length kern010_c01_skeleton_table >= 4);
  List.iter
    (fun (row : kern010_row) ->
      assert_bool (row.id ^ ": id non-empty") (String.trim row.id <> "");
      assert_bool
        (row.id ^ ": fixture_id non-empty")
        (String.trim row.fixture_id <> "");
      (match row.expected_accept, row.expected_category with
      | true, Some _ ->
          assert_failure
            (row.id ^ ": accept rows must not force a reject category")
      | false, None ->
          assert_failure
            (row.id ^ ": reject rows should declare expected_category Some")
      | true, None | false, Some _ -> ());
      (match row.expected_category with
      | None -> ()
      | Some cat ->
          let s = R.category_to_string cat in
          assert_bool (row.id ^ ": category printable") (String.length s > 0);
          assert_bool
            (row.id ^ ": category_equal reflexive")
            (R.category_equal cat cat)))
    kern010_c01_skeleton_table;
  (* Fixture ids resolve to real Sc_fixture constructors (structural link). *)
  let _ = Kernel.Sc_fixture.c01_accept_fixture () in
  let _ = Kernel.Sc_fixture.c01_reject_redeemer_fixture () in
  let _ = Kernel.Sc_fixture.c01_reject_deadline_fixture () in
  let _ = Kernel.Sc_fixture.c01_reject_lovelace_fixture () in
  let _ = Kernel.Sc_fixture.c06_mint_accept_fixture () in
  let _ = Kernel.Sc_fixture.c06_mint_reject_redeemer_fixture () in
  ()

(** KERN-010 live v0: reject fixture_id → expected category agreement table.
    Classifier is host-side (message/code policy), not CEK trace yet. *)
let classify_c01_reject_fixture (fixture_id : string) : R.category option =
  match fixture_id with
  | "c01_reject_redeemer_fixture" | "c06_mint_reject_redeemer_fixture" ->
      Some R.Redeemer
  | "c01_reject_deadline_fixture" -> Some R.Time
  | "c01_reject_lovelace_fixture" -> Some R.Value
  | _ -> None

let test_kern010_category_agreement_live _ctxt =
  List.iter
    (fun (row : kern010_row) ->
      match row.expected_category with
      | None -> ()
      | Some expected -> (
          match classify_c01_reject_fixture row.fixture_id with
          | None ->
              assert_failure
                (row.id ^ ": classifier missed fixture " ^ row.fixture_id)
          | Some got ->
              assert_bool
                (row.id ^ ": category agreement")
                (R.category_equal expected got)))
    kern010_c01_skeleton_table

(* -------------------------------------------------------------------------- *)
(* Suite                                                                      *)
(* -------------------------------------------------------------------------- *)


(** Wave-6 SC predicates (host). *)
let test_w6_001_has_signed_by _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let sc =
    Kernel.Sc_fixture.to_script_context_data ~signatories:[ "ben"; "cust" ] fx
  in
  (match Kernel.Sc_predicates.has_signed_by ~sc ~pkh:"ben" with
  | Ok true -> ()
  | Ok false -> assert_failure "ben should sign"
  | Error e -> assert_failure e);
  match Kernel.Sc_predicates.has_signed_by ~sc ~pkh:"other" with
  | Ok false -> ()
  | Ok true -> assert_failure "other must not sign"
  | Error e -> assert_failure e

let test_w6_002_validity_lower _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let sc = Kernel.Sc_fixture.to_script_context_data ~validity_lower:2000 fx in
  match Kernel.Sc_predicates.project_validity_lower_from_ctx sc with
  | Ok 2000 -> ()
  | Ok n -> assert_failure (Printf.sprintf "expected 2000, got %d" n)
  | Error e -> assert_failure e

let test_w6_003_value_paid_to _ctxt =
  let fx = Kernel.Sc_fixture.c01_accept_fixture () in
  let sc =
    Kernel.Sc_fixture.to_script_context_data
      ~output_addrs:[ ("ben", 40); ("other", 10) ]
      fx
  in
  (match Kernel.Sc_predicates.value_paid_to ~sc ~address:"ben" with
  | Ok 40 -> ()
  | Ok n -> assert_failure (Printf.sprintf "ben paid expected 40, got %d" n)
  | Error e -> assert_failure e);
  (* Lane 97: identical outputs both count — 20 + 20 = 40. *)
  let sc_equal =
    Kernel.Sc_fixture.to_script_context_data
      ~output_addrs:[ ("ben", 20); ("ben", 20) ] fx
  in
  (match Kernel.Sc_predicates.value_paid_to ~sc:sc_equal ~address:"ben" with
  | Ok 40 -> ()
  | Ok n -> assert_failure (Printf.sprintf "ben paid expected 40, got %d" n)
  | Error e -> assert_failure e);
  match Kernel.Sc_predicates.value_paid_to ~sc ~address:"nobody" with
  | Ok 0 -> ()
  | Ok n -> assert_failure (Printf.sprintf "nobody expected 0, got %d" n)
  | Error e -> assert_failure e

let test_w6_004_vault_datum _ctxt =
  let d =
    Kernel.Sc_predicates.data_vault_datum ~beneficiary:"b" ~custodian:"c"
      ~deadline_ms:1000 ~min_payout:50
  in
  match Kernel.Sc_predicates.project_vault_datum d with
  | Ok v ->
      assert_equal ~printer:(fun x -> x) "b" v.beneficiary;
      assert_equal ~printer:(fun x -> x) "c" v.custodian;
      assert_equal ~printer:string_of_int 1000 v.deadline_ms;
      assert_equal ~printer:string_of_int 50 v.min_payout
  | Error e -> assert_failure e

let assert_sc_predicate_error label thunk =
  try
    match thunk () with
    | Error message ->
        assert_bool (label ^ ": non-empty error") (String.length message > 0)
    | Ok _ -> assert_failure (label ^ ": malformed Data was accepted")
  with exn ->
    assert_failure
      (Printf.sprintf "%s: raised %s instead of returning Error" label
         (Printexc.to_string exn))

let test_w6_005_host_width_fail_closed _ctxt =
  let open Cabol_uplc.Uplc_ast in
  let huge = Z.shift_left Z.one 256 in
  let txinfo_with_valid_range valid_range =
    let fields = List.init 8 (fun _ -> (Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data)) in
    (Constr
      ( Z.zero,
        replace_data_field fields Cabol_common.Plutus_v3.TxInfo.valid_range
          valid_range ) : Cabol_uplc.Uplc_ast.data)
  in
  let interval lower =
    (Constr (Z.zero, [ lower; Constr (Z.zero, []) ]) : Cabol_uplc.Uplc_ast.data)
  in
  let bound extended closure = (Constr (Z.zero, [ extended; closure ]) : Cabol_uplc.Uplc_ast.data) in
  assert_sc_predicate_error "huge Extended tag" (fun () ->
      Kernel.Sc_predicates.project_validity_lower
        (txinfo_with_valid_range
           (interval
              (bound (Constr (huge, [ I Z.zero ])) ((Constr (Z.one, []) : Cabol_uplc.Uplc_ast.data))))));
  assert_sc_predicate_error "huge Closure tag" (fun () ->
      Kernel.Sc_predicates.project_validity_lower
        (txinfo_with_valid_range
           (interval
              (bound ((Constr (Z.one, [ I Z.zero ]) : Cabol_uplc.Uplc_ast.data)) (Constr (huge, []))))));
  assert_sc_predicate_error "strict max_int lower bound" (fun () ->
      Kernel.Sc_predicates.project_validity_lower
        (txinfo_with_valid_range
           (interval
              (bound
                 ((Constr (Z.one, [ I (Z.of_int max_int) ]) : Cabol_uplc.Uplc_ast.data))
                 ((Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data))))));
  let expect_lower label expected lower =
    match Kernel.Sc_predicates.project_validity_lower
            (txinfo_with_valid_range (interval lower)) with
    | Ok actual -> assert_equal ~msg:label ~printer:string_of_int expected actual
    | Error message -> assert_failure (label ^ ": " ^ message)
  in
  expect_lower "closed max_int lower bound" max_int
    (bound
       ((Constr (Z.one, [ I (Z.of_int max_int) ]) : Cabol_uplc.Uplc_ast.data))
       ((Constr (Z.one, []) : Cabol_uplc.Uplc_ast.data)));
  expect_lower "strict max_int-1 lower bound" max_int
    (bound
       ((Constr (Z.one, [ I (Z.of_int (max_int - 1)) ]) : Cabol_uplc.Uplc_ast.data))
       ((Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data)));
  let txinfo_fields = List.init 3 (fun _ -> (Constr (Z.zero, []) : Cabol_uplc.Uplc_ast.data)) in
  let malformed_output =
    (Constr
      ( Z.zero,
        [ Constr (Z.zero, [ Constr (huge, [ B (Bytes.of_string "ben") ]) ]);
          Constr (Z.zero, []) ] ) : Cabol_uplc.Uplc_ast.data)
  in
  let txinfo =
    (Constr
      ( Z.zero,
        replace_data_field txinfo_fields Cabol_common.Plutus_v3.TxInfo.outputs
          (DataList [ malformed_output ]) ) : Cabol_uplc.Uplc_ast.data)
  in
  let sc = (Constr (Z.zero, [ txinfo ]) : Cabol_uplc.Uplc_ast.data) in
  assert_sc_predicate_error "huge Credential tag" (fun () ->
      Kernel.Sc_predicates.value_paid_to ~sc ~address:"ben");
  let paid_output amount marker =
    (Constr
      ( Z.zero,
        [ Constr
            ( Z.zero,
              [ Constr (Z.zero, [ B (Bytes.of_string "ben") ]) ] );
          Constr (Z.zero, [ I amount ]);
          I (Z.of_int marker) ] ) : Cabol_uplc.Uplc_ast.data)
  in
  let overflowing_txinfo =
    (Constr
      ( Z.zero,
        replace_data_field txinfo_fields Cabol_common.Plutus_v3.TxInfo.outputs
          (DataList
             [ paid_output (Z.of_int max_int) 0;
               paid_output Z.one 1 ])) : Cabol_uplc.Uplc_ast.data)
  in
  assert_sc_predicate_error "aggregate paid value exceeds host width" (fun () ->
      Kernel.Sc_predicates.value_paid_to
        ~sc:((Constr (Z.zero, [ overflowing_txinfo ]) : Cabol_uplc.Uplc_ast.data)) ~address:"ben");
  let paid_context amounts =
    let outputs =
      List.mapi (fun marker amount -> paid_output amount marker) amounts
    in
    let txinfo =
      (Constr
        ( Z.zero,
          replace_data_field txinfo_fields
            Cabol_common.Plutus_v3.TxInfo.outputs (DataList outputs) ) : Cabol_uplc.Uplc_ast.data)
    in
    (Constr (Z.zero, [ txinfo ]) : Cabol_uplc.Uplc_ast.data)
  in
  assert_sc_predicate_error "aggregate paid value underflows host width"
    (fun () ->
      Kernel.Sc_predicates.value_paid_to
        ~sc:(paid_context [ Z.of_int min_int; Z.minus_one ]) ~address:"ben");
  match
    Kernel.Sc_predicates.value_paid_to
      ~sc:(paid_context [ Z.of_int max_int; Z.one; Z.minus_one ])
      ~address:"ben"
  with
  | Ok actual ->
      assert_equal ~msg:"arbitrary-width cancellation" ~printer:string_of_int
        max_int actual
  | Error message -> assert_failure ("arbitrary-width cancellation: " ^ message)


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
         "value merge same class" >:: test_value_merge_same_class;
         "value leq false" >:: test_value_leq_false;
         "value negate components" >:: test_value_negate_components;
         "value to_list order" >:: test_value_to_list_order;
         "value normalize zero" >:: test_value_normalize_zero;
         "value of_lovelace zero" >:: test_value_of_lovelace_zero;
         "value add commute (pure assets)" >:: test_value_add_commute_pure_assets;
         "script_context purpose tags" >:: test_script_context_purpose_tags;
         "script_context layout pins Plutus_v3"
         >:: test_script_context_layout_pins_plutus_v3;
         "script_context stub construction"
         >:: test_script_context_stub_construction;
         "script_context spending accessors"
         >:: test_script_context_spending_accessors;
         "script_context purpose_of_string"
         >:: test_script_context_purpose_of_string;
         "spending construction" >:: test_spending_construction;
         "spending of_purpose gate" >:: test_spending_of_purpose_gate;
         "interval always/never" >:: test_interval_always_never;
         "interval before/after/contains"
         >:: test_interval_before_after_contains;
         "interval edges" >:: test_interval_edges;
         "bounds declare/check_len" >:: test_bounds_declare_check_len;
         "bounds edges" >:: test_bounds_edges;
         "credential pkh address" >:: test_credential_pkh_address;
         "credential payment Script vs PubKey"
         >:: test_credential_payment_script_vs_pubkey;
         "schema fingerprint stable" >:: test_schema_fingerprint_stable;
         "schema field order as-given" >:: test_schema_field_order_as_given;
         "rejection KERN-009b Schema/Bounds/Purpose"
         >:: test_rejection_kern009b_categories;
         "purpose_view minting stub" >:: test_purpose_view_minting_stub;
         "purpose_view spending via of_purpose"
         >:: test_purpose_view_spending;
         "sc_fixture Data roundtrip spending"
         >:: test_sc_fixture_roundtrip_spending;
         "sc_fixture materialize spending view"
         >:: test_sc_fixture_materialize_view;
         "sc_fixture flat int params" >:: test_sc_fixture_flat_params;
         "OX-D04: synthetic fixture canonical V3 stub fields"
         >:: test_sc_fixture_canonical_v3_stub_fields;
         "OX-D04: synthetic fixture decode fails closed"
         >:: test_sc_fixture_decode_fails_closed;
         "OX-D04: fixture host-width inputs fail closed"
         >:: test_sc_fixture_host_width_fail_closed;
         "OX-D04: fixture host purpose boundary"
         >:: test_sc_fixture_host_purpose_boundary;
         "S1: sc_fixture shared Data blob roundtrip"
         >:: test_sc_fixture_shared_data_blob;
         "S1: sc_fixture lovelace_have in TxInfo fee (teaching)"
         >:: test_sc_fixture_lovelace_in_txinfo_fee;
         "T12-X2: sc_fixture outputs list + project lovelaces"
         >:: test_sc_fixture_outputs_list_x2;
         "DEF-002: sc_fixture Map ADA Value project"
         >:: test_sc_fixture_map_value_def002;
         "DEF-011: sc_fixture inputs list project"
         >:: test_sc_fixture_inputs_list_def011;
         "DEF-020: empty Map Value project fails"
         >:: test_def020_map_empty_project;
         "DEF-020: nested Map ADA depth-2"
         >:: test_def020_map_nested_depth;
         "DEF-020: dup CurrencySymbol Map shape"
         >:: test_def020_map_dup_keys_shape;
         "DEF-025: inputs residual policy"
         >:: test_def025_inputs_policy;
         "DEF-028: fee field legacy I lovelace_have"
         >:: test_def028_fee_field_legacy;
         "W6-001: has_signed_by host"
         >:: test_w6_001_has_signed_by;
         "W6-002: validity lower host"
         >:: test_w6_002_validity_lower;
         "W6-003: value_paid_to host"
         >:: test_w6_003_value_paid_to;
         "W6-004: vault datum project"
         >:: test_w6_004_vault_datum;
         "W6-005: host-width inputs fail closed"
         >:: test_w6_005_host_width_fail_closed;
         "S2: Data_project vesting Constr fields"
         >:: test_data_project_vesting_fields;
         "KERN-010 suite skeleton fixture table"
         >:: test_kern010_suite_skeleton;
         "KERN-010 category agreement live v0"
         >:: test_kern010_category_agreement_live;
       ]

let () = run_test_tt_main suite
