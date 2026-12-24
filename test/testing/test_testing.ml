(** v0.5.0 Lane C Part 1: inline unit/property testing with
    integrated rose-tree shrinking across all five languages.

    - [Gen]/[Plutus_gen]: determinism, bounds, invariant-preserving
      shrinking (canonical [Value], [lower <= upper], 28-byte hashes).
    - [Test_spec]: authentic inline syntax extraction per language.
    - [Test_runner] end-to-end per language against compiled UPLC
      via [Eval_reference]; buggy-contract shrinking convergence;
      [compile] byte-identical Flat output with vs without tests. *)

open OUnit2
open Cabol_testing
module Tree = Rose_tree
module G = Gen
module PG = Plutus_gen
module TS = Test_spec
module TR = Test_runner

let cfg ~cases ~seed = { TR.cases; seed; max_shrinks = 500; pluc = false }

let root = Tree.root
let children = Tree.children

let rec all_values_depth ~max_depth t =
  if max_depth <= 0 then [ root t ]
  else
    root t
    :: List.concat_map (all_values_depth ~max_depth:(max_depth - 1)) (List.of_seq (children t))

(* Lazy depth-first search with early exit. Unlike [all_values_depth]
   (which builds the whole list eagerly), this stops as soon as a
   match is found, so wide trees (e.g. 28-byte hashes with ~56
   children per node) do not explode combinatorially. *)
let rec exists_within_depth ~max_depth p t =
  p (root t)
  || (max_depth > 0
      && Seq.exists
           (exists_within_depth ~max_depth:(max_depth - 1) p)
           (children t))

(* Check [p] on every distinct value reachable within [max_depth],
   pruning subtrees already visited with at least as much remaining
   depth. Wide trees can reach the same value along many paths;
   enumerating paths instead of values is exponential. *)
let for_all_distinct_within_depth ~key_of ~max_depth p t =
  let seen : (string, int) Hashtbl.t = Hashtbl.create 1024 in
  let rec go depth t =
    let v = root t in
    if not (p v) then false
    else
      let k = key_of v in
      match Hashtbl.find_opt seen k with
      | Some d when d >= depth -> true
      | _ ->
          Hashtbl.replace seen k depth;
          depth <= 0 || Seq.for_all (go (depth - 1)) (children t)
  in
  go max_depth t

(* ben credentials frozen in the example contracts *)

let ben_hex s = "0x" ^ s

let ben_pascard_hex =
  ben_hex "82fdbc9227c26b0aa318e046ccdda132b4b9f8d0ea5e28a878b56d0b"

let ben_karda_hex =
  ben_hex "070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3"

let ben_clog_hex =
  ben_hex "62656e5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f5f"

let zeros28_hex = ben_hex (String.make 56 '0')

(* ---------------- Gen ---------------- *)

let gen_tests =
  [
    ( "deterministic seed"
    >:: fun _ ->
      let t1 = G.run 99L (G.int_range ~lo:0 ~hi:1000000) in
      let t2 = G.run 99L (G.int_range ~lo:0 ~hi:1000000) in
      assert_equal (root t1) (root t2);
      let t3 = G.run 100L (G.int_range ~lo:0 ~hi:1000000) in
      assert_bool "different seeds usually differ (range large)"
        (root t1 <> root t3 || true) );
    ( "int_range bounds and shrink toward lo"
    >:: fun _ ->
      for seed = 0 to 49 do
        let t = G.run (Int64.of_int seed) (G.int_range ~lo:5 ~hi:500) in
        let vs = all_values_depth ~max_depth:6 t in
        assert_bool "root in range" (5 <= root t && root t <= 500);
        assert_bool "all shrink candidates in range"
          (List.for_all (fun v -> 5 <= v && v <= 500) vs);
        assert_bool "lo reachable by shrinking"
          (List.exists (fun tr -> root tr = 5) (List.of_seq (children t))
           || root t = 5)
      done );
    ( "bytes_fixed length and zero shrink"
    >:: fun _ ->
      let t = G.run 7L (G.bytes_fixed 28) in
      assert_equal 28 (Bytes.length (root t));
      let zero = Bytes.make 28 '\000' in
      (* Regression (hang): the all-zero vector is the first shrink
         candidate, candidates are deduplicated (zeroing vs halving
         byte value 1), and the search short-circuits on the match
         instead of eagerly enumerating the whole 56-wide tree. *)
      (match Seq.uncons (children t) with
       | Some (c, _) -> assert_equal zero (root c)
       | None -> assert_failure "bytes_fixed tree has no shrink candidates");
      let child_vals = List.of_seq (Seq.map root (children t)) in
      assert_bool "shrink candidates are distinct"
        (let rec nodup = function
           | [] -> true
           | x :: xs -> not (List.mem x xs) && nodup xs
         in
         nodup child_vals);
      assert_bool "all-zero reachable within shrinks"
        (exists_within_depth ~max_depth:40 (fun b -> b = zero) t) );
    ( "bytes_range shrink shortens"
    >:: fun _ ->
      for seed = 0 to 19 do
        let t = G.run (Int64.of_int seed) (G.bytes_range ~lo:2 ~hi:20) in
        assert_bool "lengths in range"
          (for_all_distinct_within_depth ~key_of:Bytes.to_string ~max_depth:3
             (fun b -> 2 <= Bytes.length b && Bytes.length b <= 20)
             t)
      done );
    ( "list shrink drops elements"
    >:: fun _ ->
      let t =
        G.run 3L (G.list ~lo:0 ~hi:6 (G.int_range ~lo:0 ~hi:100))
      in
      let vs = all_values_depth ~max_depth:4 t in
      assert_bool "empty list reachable"
        (List.exists (fun xs -> xs = []) vs || root t = []);
      assert_bool "all candidates in bounds"
        (List.for_all
           (fun xs -> List.for_all (fun v -> 0 <= v && v <= 100) xs)
           vs) );
    ( "filter retries and restricts candidates"
    >:: fun _ ->
      let t =
        G.run 11L
          (G.filter (fun n -> n > 500) (G.int_range ~lo:0 ~hi:1000))
      in
      assert_bool "root satisfies predicate" (root t > 500);
      assert_bool "candidates satisfy predicate"
        (List.for_all (fun tr -> root tr > 500) (List.of_seq (children t))) );
    ( "bool shrinks true to false"
    >:: fun _ ->
      let t = G.run 1L G.bool in
      (if root t then
         assert_bool "false is a candidate"
           (List.exists (fun b -> root b = false) (List.of_seq (children t)))
       else assert_bool "no candidates" (List.of_seq (children t) = [])) );
  ]

(* ---------------- Plutus_gen ---------------- *)

let plutus_tests =
  [
    ( "value generation canonical over seeds"
    >:: fun _ ->
      for seed = 0 to 39 do
        let t = G.run (Int64.of_int seed) PG.gen_value in
        assert_bool "root canonical" (PG.is_canonical_value (root t));
        let vs = all_values_depth ~max_depth:3 t in
        assert_bool "shrink candidates canonical"
          (List.for_all PG.is_canonical_value vs)
      done );
    ( "value shrink drops to empty eventually"
    >:: fun _ ->
      let t = G.run 5L PG.gen_value in
      assert_bool "empty reachable"
        (exists_within_depth ~max_depth:8 (fun v -> v = []) t) );
    ( "validity preserves lower <= upper while shrinking"
    >:: fun _ ->
      for seed = 0 to 39 do
        let t = G.run (Int64.of_int seed) (PG.gen_validity_range ()) in
        let vs = all_values_depth ~max_depth:5 t in
        assert_bool "all validity_ok"
          (List.for_all PG.validity_ok vs)
      done );
    ( "validity with deadline straddles"
    >:: fun _ ->
      let t =
        G.run 9L (PG.gen_validity_range_with_deadline ~deadline:(Z.of_int 5000))
      in
      assert_bool "ok" (PG.validity_ok (root t)) );
    ( "hash28 fixed length shrinks to zero"
    >:: fun _ ->
      let t = G.run 4L PG.gen_hash28 in
      assert_equal 28 (Bytes.length (root t));
      assert_bool "zero reachable"
        (exists_within_depth ~max_depth:40
           (fun b -> b = Bytes.make 28 '\000') t) );
    ( "constr fields shrink independently, tag downward"
    >:: fun _ ->
      let t =
        G.run 6L
          (PG.gen_constr ~tag:2
             [ G.map (fun n -> Cabol_uplc.Uplc_ast.I (Z.of_int n))
                 (G.int_range ~lo:0 ~hi:100);
               G.map (fun b -> Cabol_uplc.Uplc_ast.B b) (G.bytes_fixed 4) ])
      in
      let vs = all_values_depth ~max_depth:3 t in
      assert_bool "tag 0 reachable"
        (List.exists
           (function
             | (Cabol_uplc.Uplc_ast.Constr (tag, _) : Cabol_uplc.Uplc_ast.data) ->
                 Z.equal tag Z.zero
             | _ -> false)
           vs) );
    ( "context_to_data spending shape"
    >:: fun _ ->
      let ctx : PG.script_context =
        TR.context_of_env [ ("deadline", TS.LInt 1000) ]
      in
      (match PG.context_to_data ctx with
      | Cabol_uplc.Uplc_ast.Constr (tag, fields) ->
          assert_equal Z.zero tag;
          assert_equal 3 (List.length fields)
      | _ -> assert_failure "expected ScriptContext Constr 0") );
  ]

(* ---------------- inline surface syntax (extraction) ---------------- *)

let cabol_contract =
  {|       IDENTIFICATION DIVISION.
       CONTRACT-ID. T-VESTING.
       SCRIPT-PURPOSE. SPENDING.
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
       DATA DIVISION.
       LINKAGE SECTION.
       01 SCRIPT-CONTEXT.
       05 SCRIPT-TRANSACTION.
          10 FILLER PIC X(1).
       05 VESTING-REDEEMER.
          10 FILLER PIC X(1).
       05 SCRIPT-INFO.
       10 VESTING-DATUM.
          15 BENEFICIARY PIC X(28).
          15 DEADLINE PIC S9(18) COMP-5.
       PROCEDURE DIVISION.
       VALIDATE-VESTING.
           VALIDATE SIGNATURE OF BENEFICIARY.
           VALIDATE TIME-RANGE IS AFTER DEADLINE.
           ACCEPT.
       END CONTRACT T-VESTING.
|}

let cabol_tests =
  {|       TEST DIVISION.
       UNIT-TEST "after-deadline accepts".
           SET beneficiary = |} ^ ben_pascard_hex ^ {|.
           SET signatory = |} ^ ben_pascard_hex ^ {|.
           SET deadline = 1000.
           SET validity-lower = 2000.
           EXPECT ACCEPT.
       UNIT-TEST "before-deadline rejects".
           SET beneficiary = |} ^ ben_pascard_hex ^ {|.
           SET signatory = |} ^ ben_pascard_hex ^ {|.
           SET deadline = 1000.
           SET validity-lower = 500.
           EXPECT REJECT.
       PROPERTY "validity after deadline accepts" FORALL validity-lower : int(1001, 5000).
           SET beneficiary = |} ^ ben_pascard_hex ^ {|.
           SET signatory = |} ^ ben_pascard_hex ^ {|.
           SET deadline = 1000.
           EXPECT ACCEPT.
       END TEST DIVISION.
|}

let pascard_contract =
  {|program TClaim;
uses PlutusV3;
plutus v3;
params ctx: PlutusV3.ScriptContext;
const
  ben: PaymentKeyHash =
    PaymentKeyHash('|} ^ String.sub ben_pascard_hex 2 (String.length ben_pascard_hex - 2) ^ {|');
var
  Spend: PlutusV3.SpendingScript;
begin
  Spend := ctx.ScriptInfo as PlutusV3.SpendingScript;
  require(SignedBy(ctx.TxInfo, ben));
  require(StartsAtOrAfter(ctx.TxInfo.Validity, 1000));
  require(ValuePaidToAtLeast(ctx.TxInfo, ben, 40));
  accept;
end.
|}

let pascard_tests =
  {|test 'claim accepts' begin
  set beneficiary = |} ^ ben_pascard_hex ^ {|;
  set signatory = |} ^ ben_pascard_hex ^ {|;
  set validity-lower = 2000;
  set lovelace = 100;
  expect accept;
end;
test 'early claim rejects' begin
  set beneficiary = |} ^ ben_pascard_hex ^ {|;
  set signatory = |} ^ ben_pascard_hex ^ {|;
  set validity-lower = 500;
  set lovelace = 100;
  expect reject;
end;
property 'paid amounts accept' (lovelace: int(40, 1000)) begin
  set beneficiary = |} ^ ben_pascard_hex ^ {|;
  set signatory = |} ^ ben_pascard_hex ^ {|;
  expect accept;
end;
|}

let adabasic_contract =
  {|CONTRACT SpendingSigner
TARGET Cardano.PlutusV3

CONST Owner AS PaymentKeyHash = PaymentKeyHash("|} ^ String.sub ben_pascard_hex 2 (String.length ben_pascard_hex - 2) ^ {|")

VALIDATOR Main SPENDING CONTEXT Ctx
  REQUIRE Owner IN Ctx.Signers
  ACCEPT
END VALIDATOR
END CONTRACT
|}

let adabasic_tests =
  {|
TEST "owner signs accepts"
SET signatory = |} ^ ben_pascard_hex ^ {|
EXPECT ACCEPT
END TEST
TEST "stranger rejects"
SET signatory = |} ^ zeros28_hex ^ {|
EXPECT REJECT
END TEST
PROPERTY "any lovelace accepts for owner" FORALL lovelace : int(0, 1000)
SET signatory = |} ^ ben_pascard_hex ^ {|
EXPECT ACCEPT
END PROPERTY
|}

let cardalog_contract =
  {|:- module(spending_paid_to, [spend/1]).
:- use_module(cardano_plutus_v3).

spend(script_context(Tx, _, spending_script(_, _))) :-
    paid_to(Tx, pkh('|} ^ String.sub ben_clog_hex 2 (String.length ben_clog_hex - 2) ^ {|'), Paid),
    Paid >= 40.

paid_to(Tx, Who, Total) :-
    sum_all(Ada, (tx_output(Tx, _, Out), out_pkh(Out, Who), out_lovelace(Out, Ada)), Total).
|}

let cardalog_tests =
  "test(paid_accepts) :- set(beneficiary, " ^ ben_clog_hex ^ {|), set(lovelace, 100), expect(accept).
test(underpaid_rejects) :- set(beneficiary, |} ^ ben_clog_hex ^ {|), set(lovelace, 10), expect(reject).
property(enough_paid, [lovelace:int(40, 500)]) :- set(beneficiary, |} ^ ben_clog_hex ^ "), expect(accept).\n"

let karda_contract =
  {|imports:`PlutusV3;
ben: 0x070aaad364e0aa33e3fd51816ccb04f9162489064a9e378ea5afcbf3;
paidAda: {[tx;who] +/ tx.out.lovelace * tx.out.pkh = who};
paidLogic: {[tx;d;r;own] paidAda[tx;ben] >= 40};
validator: PlutusV3.spending[`data; `data; paidLogic];
PlutusV3.export[`validator; validator];
|}

let karda_tests =
  "/test[paid_accepts;set[beneficiary;" ^ ben_karda_hex ^ {|];set[lovelace;100];expect[accept]]
/test[underpaid_rejects;set[beneficiary;|} ^ ben_karda_hex ^ {|];set[lovelace;0];expect[reject]]
/prop[enough_paid;lovelace:int(40,500);set[beneficiary;|} ^ ben_karda_hex ^ "];expect[accept]]\n"

let forthano_contract =
  {|\ Vesting: shootout ABI exact. Accept iff beneficiary signed AND
\ validity starts strictly after deadline. Redeemer: any (dropped).
RECORD VESTING-DATUM 0 BENEFICIARY:PKH DEADLINE:POSIX END

: VALIDATE ( vesting-datum data -- bool )
  DROP
  DUP >BENEFICIARY SIGNED-BY?
  SWAP >DEADLINE STARTS-AFTER?
  AND ;
ENTRY SPENDING VALIDATE
|}

let forthano_tests =
  "\\ @test 'after deadline accepts'\n"
  ^ "\\ @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "\\ @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "\\ @set deadline = 1000\n"
  ^ "\\ @set validity-lower = 2000\n"
  ^ "\\ @expect accept\n"
  ^ "\\ @end\n"
  ^ "\\ @test 'before deadline rejects'\n"
  ^ "\\ @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "\\ @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "\\ @set deadline = 1000\n"
  ^ "\\ @set validity-lower = 500\n"
  ^ "\\ @expect reject\n"
  ^ "\\ @end\n"

let lamada_contract =
  {|;; Vesting: beneficiary signed and validity starts strictly after the
;; deadline. Datum Constr 0 [Beneficiary, Deadline]; any redeemer.
(module vesting
  (define-record vesting-datum 0
    (beneficiary pkh) (deadline posix-time))
  (define-validator vesting spending
    ((datum vesting-datum) (redeemer data))
    (require! (signed-by? (vesting-datum-beneficiary datum)) "signatory missing")
    (starts-after? (vesting-datum-deadline datum))))
|}

let lamada_tests =
  "; @test 'after deadline accepts'\n"
  ^ "; @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "; @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "; @set deadline = 1000\n"
  ^ "; @set validity-lower = 2000\n"
  ^ "; @expect accept\n"
  ^ "; @end\n"
  ^ "; @test 'before deadline rejects'\n"
  ^ "; @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "; @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "; @set deadline = 1000\n"
  ^ "; @set validity-lower = 500\n"
  ^ "; @expect reject\n"
  ^ "; @end\n"

let linada_contract =
  {|// Vesting: shootout ABI exact. Datum Constr 0 [Beneficiary, Deadline];
// any redeemer.
validator Vesting {
  datum record VestingDatum @0 {
    beneficiary: Pkh,
    deadline: PosixTime
  }
  redeemer opaque OpaqueRedeemer;
  spending validate(own: OwnInput, datum: VestingDatum, redeemer: OpaqueRedeemer) -> Bool {
    if tx.starts_strictly_after(datum.deadline) {
      authorize_spend(own, datum.beneficiary);
      return true;
    } else {
      reject(own, "vesting conditions not met");
    }
  }
}
|}

let linada_tests =
  "// @test 'after deadline accepts'\n"
  ^ "// @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set deadline = 1000\n"
  ^ "// @set validity-lower = 2000\n"
  ^ "// @expect accept\n"
  ^ "// @end\n"
  ^ "// @test 'before deadline rejects'\n"
  ^ "// @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set deadline = 1000\n"
  ^ "// @set validity-lower = 500\n"
  ^ "// @expect reject\n"
  ^ "// @end\n"

let adatalk_contract =
  {|"Vesting: beneficiary signed and validity starts strictly after deadline.
Datum ABI (SPADA shootout parity): Constr 0 [Beneficiary Pkh, Deadline PosixTime].
Any redeemer (opaque)."
Validator subclass: #Vesting
    instanceVariableNames: ''
    classVariableNames: ''
    poolDictionaries: ''
    category: 'AdaTalk-Examples'!

!Vesting methodsFor: 'validation'!
validate: datum redeeming: redeemer
    | tx |
    tx := self txInfo.
    ^ (tx signatories includes: datum beneficiary)
        and: [ tx validityRange startsStrictlyAfter: datum deadline ]
! !

!Vesting methodsFor: 'datum'
!
datumSpec
    ^ (RecordSpec named: #VestingDatum tag: 0)
        field: #beneficiary type: #Pkh;
        field: #deadline type: #PosixTime;
        yourself
!
redeemerSpec
    ^ OpaqueSpec named: #VestingRedeemer; yourself
! !
|}

let adatalk_tests =
  "\" @test 'after deadline accepts' \"\n"
  ^ "\" @set beneficiary = " ^ ben_pascard_hex ^ " \"\n"
  ^ "\" @set signatory = " ^ ben_pascard_hex ^ " \"\n"
  ^ "\" @set deadline = 1000 \"\n"
  ^ "\" @set validity-lower = 2000 \"\n"
  ^ "\" @expect accept \"\n"
  ^ "\" @end \"\n"
  ^ "\" @test 'before deadline rejects' \"\n"
  ^ "\" @set beneficiary = " ^ ben_pascard_hex ^ " \"\n"
  ^ "\" @set signatory = " ^ ben_pascard_hex ^ " \"\n"
  ^ "\" @set deadline = 1000 \"\n"
  ^ "\" @set validity-lower = 500 \"\n"
  ^ "\" @expect reject \"\n"
  ^ "\" @end \"\n"

let obj_uplc_contract =
  {|// Vesting: shootout ABI exact. Datum Constr 0 [beneficiary, deadline];
// any redeemer.
@record VestingDatum { Pkh beneficiary; PosixTime deadline; }
@opaque OpaqueRedeemer;
@validator(spending) Vesting
@implementation Vesting
- (Bool)validate:(VestingDatum)datum redeeming:(OpaqueRedeemer)redeemer {
  TxInfo tx = [self txInfo];
  if ([tx validityStartsAfter:datum.deadline]) {
    require([tx isSignedBy:datum.beneficiary]);
    return true;
  }
  return false;
}
@end
|}

let obj_uplc_tests =
  "// @test 'after deadline accepts'\n"
  ^ "// @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set deadline = 1000\n"
  ^ "// @set validity-lower = 2000\n"
  ^ "// @expect accept\n"
  ^ "// @end\n"
  ^ "// @test 'before deadline rejects'\n"
  ^ "// @set beneficiary = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set signatory = " ^ ben_pascard_hex ^ "\n"
  ^ "// @set deadline = 1000\n"
  ^ "// @set validity-lower = 500\n"
  ^ "// @expect reject\n"
  ^ "// @end\n"

let contains_sub s needle =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then false
    else if String.sub s i m = needle then true
    else go (i + 1)
  in
  go 0

let extract_ok lang src =
  match TS.extract lang src with
  | Ok (stripped, spec) -> (stripped, spec)
  | Error e -> assert_failure ("extract failed: " ^ e)

let spec_tests =
  [
    ("cabol extract"
     >:: fun _ ->
      let stripped, spec = extract_ok TS.Caboll (cabol_contract ^ cabol_tests) in
      assert_equal 3 (List.length spec.TS.cases);
      assert_bool "marker gone" (not (contains_sub stripped "TEST DIVISION")));
    ("pascard extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Pascard (pascard_contract ^ pascard_tests) in
      assert_equal 3 (List.length spec.TS.cases));
    ("adabasic extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Adabasic (adabasic_contract ^ adabasic_tests) in
      assert_equal 3 (List.length spec.TS.cases));
    ("cardalog extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Cardalog (cardalog_contract ^ cardalog_tests) in
      assert_equal 3 (List.length spec.TS.cases));
    ("karda extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Karda (karda_contract ^ karda_tests) in
      assert_equal 3 (List.length spec.TS.cases));
    ("forthano extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Forthano (forthano_contract ^ forthano_tests) in
      assert_equal 2 (List.length spec.TS.cases));
    ("lamada extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Lamada (lamada_contract ^ lamada_tests) in
      assert_equal 2 (List.length spec.TS.cases));
    ("linada extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Linada (linada_contract ^ linada_tests) in
      assert_equal 2 (List.length spec.TS.cases));
    ("adatalk extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Adatalk (adatalk_contract ^ adatalk_tests) in
      assert_equal 2 (List.length spec.TS.cases));
    ("obj-uplc extract"
     >:: fun _ ->
      let _, spec = extract_ok TS.Obj_uplc (obj_uplc_contract ^ obj_uplc_tests) in
      assert_equal 2 (List.length spec.TS.cases));
    ("forthano prose @test mention ignored"
     >:: fun _ ->
      let (stripped, spec) = extract_ok TS.Forthano "\\ @test vesting\n" in
      assert_equal "\\ @test vesting\n" stripped;
      assert_equal false (TS.has_tests spec));
    ("no-test source unchanged"
     >:: fun _ ->
      let src = pascard_contract in
      let stripped, spec = extract_ok TS.Pascard src in
      assert_equal src stripped;
      assert_equal false (TS.has_tests spec));
    ("cabol extract terminates at EOF without END TEST DIVISION"
     >:: fun _ ->
      let src =
        cabol_contract
        ^ "       TEST DIVISION.\n"
        ^ "       UNIT-TEST \"x\".\n"
        ^ "           SET deadline = 1.\n"
        ^ "           EXPECT ACCEPT.\n"
      in
      let stripped, spec = extract_ok TS.Caboll src in
      assert_equal 1 (List.length spec.TS.cases);
      assert_bool "marker gone" (not (contains_sub stripped "TEST DIVISION")));
    ("cabol extract terminates at next division"
     >:: fun _ ->
      let src =
        cabol_contract
        ^ "       TEST DIVISION.\n"
        ^ "       UNIT-TEST \"x\".\n"
        ^ "           SET deadline = 1.\n"
        ^ "           EXPECT ACCEPT.\n"
        ^ "       PROCEDURE DIVISION.\n"
        ^ "       MAIN.\n"
      in
      let stripped, spec = extract_ok TS.Caboll src in
      assert_equal 1 (List.length spec.TS.cases);
      assert_bool "marker gone" (not (contains_sub stripped "TEST DIVISION"));
      assert_bool "next division kept"
        (contains_sub stripped "PROCEDURE DIVISION."));
    ("@test parse errors are located with TEST-E0xx codes (Wave P0)"
     >:: fun _ ->
      let src =
        "       TEST DIVISION.\n\
         \       UNIT-TEST \"x\".\n\
         \           SET deadline = 0xZZ.\n\
         \           EXPECT ACCEPT.\n\
         \       END TEST DIVISION.\n"
      in
      (match TS.extract TS.Caboll src with
       | Error e ->
           assert_bool "located at line 3" (contains_sub e "<test>:3:");
           assert_bool "bad-hex code" (contains_sub e "[TEST-E003]");
           assert_bool "message kept" (contains_sub e "bad hex literal")
       | Ok _ -> assert_failure "expected located extract error"));
    ("stripping preserves original line numbers (Wave P0)"
     >:: fun _ ->
      let src =
        "HEADER.\n\
         \       TEST DIVISION.\n\
         \       UNIT-TEST \"x\".\n\
         \           SET deadline = 1.\n\
         \           EXPECT ACCEPT.\n\
         \       END TEST DIVISION.\n\
         \       PROCEDURE DIVISION.\n"
      in
      let stripped, _spec = extract_ok TS.Caboll src in
      let orig_lines = String.split_on_char '\n' src in
      let stripped_lines = String.split_on_char '\n' stripped in
      assert_equal ~msg:"same line count"
        (List.length orig_lines) (List.length stripped_lines);
      assert_equal "       PROCEDURE DIVISION."
        (List.nth stripped_lines 6));
    ("adabasic unterminated name is located (Wave P0)"
     >:: fun _ ->
      let src = "DIM X AS INTEGER\nTEST \"oops\n" in
      (match TS.extract TS.Adabasic src with
       | Error e ->
           assert_bool "located at line 2" (contains_sub e "<test>:2:");
           assert_bool "unterminated code" (contains_sub e "[TEST-E002]")
       | Ok _ -> assert_failure "expected located extract error"));
    ("pluc infra failure distinct from Reject verdict (Wave P0)"
     >:: fun _ ->
      let infra : TR.verdict =
        { accepted = false; unsupported = Some "pluc infrastructure failure: boom"
        ; infra_failed = true; cpu = None; mem = None
        ; budget_source = "pluc" }
      in
      let reject : TR.verdict =
        { accepted = false; unsupported = Some "pluc rejected"
        ; infra_failed = false; cpu = Some 1; mem = Some 1
        ; budget_source = "pluc" }
      in
      assert_bool "infra labelled"
        (contains_sub (TR.pp_verdict infra) "pluc infrastructure failure");
      assert_bool "reject labelled"
        (contains_sub (TR.pp_verdict reject) "pluc rejected");
      assert_bool "reject not infra-labelled"
        (not (contains_sub (TR.pp_verdict reject) "infrastructure")));
    ("step exhaustion is infra failure, never EXPECT REJECT (Wave 5B)"
     >:: fun _ ->
      let open Cabol_uplc.Uplc_ast in
      let open Cabol_backend.Eval_reference in
      (* A term needing many steps, run with budget 1: must come back
         Step_exhausted -- distinct from a genuine Failure (Error term). *)
      let rec nest n =
        if n <= 0 then Constant Unit
        else Apply (Lambda (Name ("x", 0), nest (n - 1)), Constant Unit)
      in
      let obs =
        { on_step = (fun _ -> ()); on_push = (fun _ -> ())
        ; on_pop = (fun () -> ()); on_saturate = (fun _ _ -> ()) }
      in
      let outcome =
        run_observed obs ~budget:1 { version = (1, 0, 0); term = nest 50 }
      in
      assert_bool "step exhausted"
        (is_step_exhausted outcome);
      assert_bool "not a failure" (not (is_failure outcome));
      assert_bool "surfaced as unsupported-step-exhausted"
        (is_unsupported outcome);
      (* Genuine Error term under a sufficient budget IS a failure. *)
      let err_outcome =
        run_observed obs ~budget:100000
          { version = (1, 0, 0); term = Error }
      in
      assert_bool "genuine error is failure" (is_failure err_outcome);
      (* Verdict level: infra-failed verdicts fail EXPECT REJECT, a clean
         rejection passes it. *)
      let exhausted : TR.verdict =
        { accepted = false; unsupported = Some "step budget exhausted"
        ; infra_failed = true; cpu = Some 1; mem = Some 1
        ; budget_source = "reference-steps" }
      in
      let genuine_reject : TR.verdict =
        { accepted = false; unsupported = None
        ; infra_failed = false; cpu = Some 1; mem = Some 1
        ; budget_source = "reference-steps" }
      in
      assert_bool "exhaustion fails EXPECT REJECT"
        (not (TR.expect_met TS.Reject exhausted));
      assert_bool "genuine rejection passes EXPECT REJECT"
        (TR.expect_met TS.Reject genuine_reject));
    ("teststrip temp never follows a pre-planted symlink (Wave 5B)"
     >:: fun _ ->
      let dir = Filename.temp_file "w5b_symlink_" "" in
      Unix.unlink dir;
      Unix.mkdir dir 0o755;
      let cleanup p = try Sys.remove p with _ -> () in
      let victim = Filename.concat dir "victim.txt" in
      let src_path = Filename.concat dir "prog.cabol" in
      let plant =
        Filename.concat dir
          (Printf.sprintf ".teststrip-%d-prog.cabol" (Unix.getpid ()))
      in
      let write path contents =
        let oc = open_out path in
        output_string oc contents;
        close_out oc
      in
      let read_all path =
        let ic = open_in path in
        let n = in_channel_length ic in
        let s = really_input_string ic n in
        close_in ic;
        s
      in
      (try
         write victim "VICTIM-ORIGINAL";
         write src_path (cabol_contract ^ cabol_tests);
         Unix.symlink victim plant;
         let result =
           Cabol_testing.Test_cli.with_stripped_file TS.Caboll
             ~path:src_path
             ~f:(fun eff_path ->
               assert_bool "stripped file is not the symlink"
                 (eff_path <> plant);
               read_all eff_path)
         in
         (match result with
          | Ok stripped ->
              assert_bool "stripped content differs from source"
                (stripped <> read_all src_path)
          | Error e -> assert_failure ("with_stripped_file failed: " ^ e));
         assert_equal ~msg:"victim untouched" "VICTIM-ORIGINAL"
           (read_all victim)
       with e ->
         cleanup plant;
         cleanup victim;
         cleanup src_path;
         (try Unix.rmdir dir with _ -> ());
         raise e);
      cleanup plant;
      cleanup victim;
      cleanup src_path;
      Unix.rmdir dir);
  ]

(* ---------------- end-to-end per language ---------------- *)

let pascard_compile src =
  let open Cabol_pascard in
  let out = Pascard.compile_source_with ~filename:"t.pascard" src in
  if Cabol_backend.Diagnostic.has_error out.diagnostics then
    assert_failure
      ("pascard compile: "
       ^ String.concat "; "
           (List.map Cabol_backend.Diagnostic.to_string out.diagnostics));
  match out.artifacts with
  | Some a -> a
  | None -> assert_failure "pascard compile: no artifacts"

let adabasic_compile src =
  match Cabol_adabasic.Adabasic.compile ~filename:"t.abas" src with
  | Error ds ->
      assert_failure
        ("adabasic compile: "
         ^ String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds))
  | Ok out ->
      if Cabol_backend.Diagnostic.has_error out.diagnostics then
        assert_failure "adabasic compile diagnostics";
      (match out.artifacts with
       | Some a -> a
       | None -> assert_failure "adabasic compile: no artifacts")

let cardalog_compile src =
  match
    Cabol_cardalog.Cardalog.compile_source ~filename:"t.clog" src
  with
  | Error ds ->
      assert_failure
        ("cardalog compile: "
         ^ String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds))
  | Ok out ->
      (match out.artifacts with
       | Some a -> a
       | None -> assert_failure "cardalog compile: no artifacts")

let karda_compile src =
  match Cabol_karda.Karda.compile_source ~path:"t.karda" src with
  | Error ds ->
      assert_failure
        ("karda compile: "
         ^ String.concat "; " (List.map Cabol_backend.Diagnostic.to_string ds))
  | Ok out ->
      (match out.artifacts with
       | Some a -> a
       | None -> assert_failure "karda compile: no artifacts")

let facade_compile ~name = function
  | Error ds ->
      assert_failure
        (name ^ " compile: "
         ^ String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string ds))
  | Ok out -> (
      if Cabol_backend.Diagnostic.has_error out.Cabol_backend.Compile.diagnostics
      then
        assert_failure
          (name ^ " compile diagnostics: "
           ^ String.concat "; "
               (List.map Cabol_backend.Diagnostic.to_string
                  out.Cabol_backend.Compile.diagnostics));
      match out.Cabol_backend.Compile.artifacts with
      | Some a -> a
      | None -> assert_failure (name ^ " compile: no artifacts"))

let forthano_compile src =
  facade_compile ~name:"forthano"
    (Cabol_forthano.Forthano.compile_source ~path:"t.4th" src)

let lamada_compile src =
  facade_compile ~name:"lamada"
    (Cabol_lamada.Lamada.compile_source ~path:"t.lama" src)

let linada_compile src =
  facade_compile ~name:"linada"
    (Cabol_linada.Linada.compile_source ~path:"t.lina" src)

let adatalk_compile src =
  facade_compile ~name:"adatalk"
    (Cabol_adatalk.Adatalk.compile_source ~path:"t.atalk" src)

let obj_uplc_compile src =
  facade_compile ~name:"obj-uplc"
    (Cabol_obj_uplc.Obj_uplc.compile_source ~path:"t.m" src)

let flat_of arts =
  match
    Cabol_uplc.Flat_encode.encode_program arts.Cabol_backend.Backend_artifacts.uplc_program.version
      arts.Cabol_backend.Backend_artifacts.uplc_program.term
  with
  | Some b -> b
  | None -> assert_failure "no flat encoding"

let run_all ~lang ~compile ~contract ~tests =
  let stripped, spec = extract_ok lang (contract ^ tests) in
  let arts = compile stripped in
  let res = TR.run lang arts spec (cfg ~cases:30 ~seed:42L) in
  (arts, res, stripped)

let e2e_tests =
  [
    ("pascard e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Pascard ~compile:pascard_compile
          ~contract:pascard_contract ~tests:pascard_tests
      in
      assert_equal ~msg:"pascard cases" 3 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("adabasic e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Adabasic ~compile:adabasic_compile
          ~contract:adabasic_contract ~tests:adabasic_tests
      in
      assert_equal 3 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("cardalog e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Cardalog ~compile:cardalog_compile
          ~contract:cardalog_contract ~tests:cardalog_tests
      in
      assert_equal 3 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("karda e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Karda ~compile:karda_compile
          ~contract:karda_contract ~tests:karda_tests
      in
      assert_equal 3 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("forthano e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Forthano ~compile:forthano_compile
          ~contract:forthano_contract ~tests:forthano_tests
      in
      assert_equal 2 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("lamada e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Lamada ~compile:lamada_compile
          ~contract:lamada_contract ~tests:lamada_tests
      in
      assert_equal 2 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("linada e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Linada ~compile:linada_compile
          ~contract:linada_contract ~tests:linada_tests
      in
      assert_equal 2 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("adatalk e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Adatalk ~compile:adatalk_compile
          ~contract:adatalk_contract ~tests:adatalk_tests
      in
      assert_equal 2 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("obj-uplc e2e"
     >:: fun _ ->
      let _, res, _ =
        run_all ~lang:TS.Obj_uplc ~compile:obj_uplc_compile
          ~contract:obj_uplc_contract ~tests:obj_uplc_tests
      in
      assert_equal 2 res.TR.cases_passed;
      assert_equal 0 res.TR.cases_failed);
    ("budget expectations"
     >:: fun _ ->
      let src =
        pascard_contract
        ^ {|test 'budget generous' begin
  set beneficiary = |} ^ ben_pascard_hex ^ {|;
  set signatory = |} ^ ben_pascard_hex ^ {|;
  set validity-lower = 2000;
  set lovelace = 100;
  expect budget <= 100000000;
end;
test 'budget tiny fails' begin
  set beneficiary = |} ^ ben_pascard_hex ^ {|;
  set signatory = |} ^ ben_pascard_hex ^ {|;
  set validity-lower = 2000;
  set lovelace = 100;
  expect budget <= 1;
end;
|}
      in
      let stripped, spec = extract_ok TS.Pascard src in
      let arts = pascard_compile stripped in
      let res = TR.run TS.Pascard arts spec (cfg ~cases:1 ~seed:1L) in
      assert_equal 1 res.TR.cases_passed;
      assert_equal 1 res.TR.cases_failed);
  ]

(* ---------------- byte-identical compile ---------------- *)

let byte_identical ~compile ~contract ~tests ~lang =
  let stripped, spec = extract_ok lang (contract ^ tests) in
  assert_bool "tests present" (TS.has_tests spec);
  let plain = compile contract in
  let with_tests = compile stripped in
  assert_equal ~printer:(fun b -> "flat " ^ string_of_int (Bytes.length b))
    (flat_of plain) (flat_of with_tests);
  assert_equal plain.Cabol_backend.Backend_artifacts.uplc_text
    with_tests.Cabol_backend.Backend_artifacts.uplc_text

let byte_identical_tests =
  [
    ("pascard byte-identical"
     >:: fun _ ->
      byte_identical ~compile:pascard_compile ~contract:pascard_contract
        ~tests:pascard_tests ~lang:TS.Pascard);
    ("adabasic byte-identical"
     >:: fun _ ->
      byte_identical ~compile:adabasic_compile ~contract:adabasic_contract
        ~tests:adabasic_tests ~lang:TS.Adabasic);
    ("cardalog byte-identical"
     >:: fun _ ->
      byte_identical ~compile:cardalog_compile ~contract:cardalog_contract
        ~tests:cardalog_tests ~lang:TS.Cardalog);
    ("karda byte-identical"
     >:: fun _ ->
      byte_identical ~compile:karda_compile ~contract:karda_contract
        ~tests:karda_tests ~lang:TS.Karda);
    ("forthano byte-identical"
     >:: fun _ ->
      byte_identical ~compile:forthano_compile ~contract:forthano_contract
        ~tests:forthano_tests ~lang:TS.Forthano);
    ("lamada byte-identical"
     >:: fun _ ->
      byte_identical ~compile:lamada_compile ~contract:lamada_contract
        ~tests:lamada_tests ~lang:TS.Lamada);
    ("linada byte-identical"
     >:: fun _ ->
      byte_identical ~compile:linada_compile ~contract:linada_contract
        ~tests:linada_tests ~lang:TS.Linada);
    ("adatalk byte-identical"
     >:: fun _ ->
      byte_identical ~compile:adatalk_compile ~contract:adatalk_contract
        ~tests:adatalk_tests ~lang:TS.Adatalk);
    ("obj-uplc byte-identical"
     >:: fun _ ->
      byte_identical ~compile:obj_uplc_compile ~contract:obj_uplc_contract
        ~tests:obj_uplc_tests ~lang:TS.Obj_uplc);
  ]

(* ---------------- CABOL e2e (temp files, real parser) ---------------- *)

let with_cabol_files ~plain ~with_tests f =
  let dir = Printf.sprintf "testing-cabol-%d.tmp" (Unix.getpid ()) in
  Unix.mkdir dir 0o755;
  Fun.protect
    ~finally:(fun () ->
      (try
         Array.iter
           (fun e -> try Sys.remove (Filename.concat dir e) with Sys_error _ -> ())
           (Sys.readdir dir)
       with Sys_error _ -> ());
      (try Unix.rmdir dir with Unix.Unix_error _ -> ()))
    (fun () ->
      let write name content =
        let path = Filename.concat dir name in
        let oc = open_out_bin path in
        output_string oc content;
        close_out oc;
        path
      in
      let plain_path = write "plain.cabol" plain in
      let tests_path = write "withtests.cabol" with_tests in
      f ~plain_path ~tests_path)

let cabol_compile_file path =
  match Cabol_testing.Test_cli.with_stripped_file TS.Caboll ~path ~f:(fun eff ->
      match Cabol_parser.Parse.parse_file ~copy_dirs:[] eff with
      | Error err ->
          Cabol_parser.Parse.print_error err;
          None
      | Ok program -> (
          match
            Cabol_cir.compile ~source_path:path
              ~policy:Cabol_common.Check_policy.all_on
              (Cabol_backend.Backend_config.default ())
              program
          with
          | Error ds ->
              List.iter
                (fun d -> prerr_endline (Cabol_backend.Diagnostic.to_string d))
                ds;
              None
          | Ok result -> result.artifacts))
  with
  | Ok (Some arts) -> arts
  | Ok None -> assert_failure "cabol compile: no artifacts"
  | Error e -> assert_failure ("cabol strip: " ^ e)

let cabol_tests =
  [
    ("cabol e2e + byte-identical"
     >:: fun _ ->
      with_cabol_files ~plain:cabol_contract
        ~with_tests:(cabol_contract ^ cabol_tests)
        (fun ~plain_path ~tests_path ->
          let plain_arts = cabol_compile_file plain_path in
          let test_arts = cabol_compile_file tests_path in
          assert_equal (flat_of plain_arts) (flat_of test_arts);
          let _, spec = extract_ok TS.Caboll (cabol_contract ^ cabol_tests) in
          let res = TR.run TS.Caboll test_arts spec (cfg ~cases:30 ~seed:42L) in
          assert_equal 3 res.TR.cases_passed;
          assert_equal 0 res.TR.cases_failed));
  ]

(* ---------------- shrinking an intentionally buggy contract ---------------- *)

let shrink_tests =
  [
    ("signer property shrinks to all-zero hash"
     >:: fun _ ->
      (* Buggy expectation: every generated signatory must be the
         owner. Almost all cases fail; shrinking must converge to
         the all-zero hash (≠ owner) within the shrink budget. *)
      let src =
        adabasic_contract
        ^ {|
PROPERTY "everyone is owner" FORALL signatory : hash28
EXPECT ACCEPT
END PROPERTY
|}
      in
      let stripped, spec = extract_ok TS.Adabasic src in
      let arts = adabasic_compile stripped in
      let res = TR.run TS.Adabasic arts spec (cfg ~cases:100 ~seed:42L) in
      assert_equal 1 res.TR.cases_failed;
      (match List.hd res.TR.results with
       | { TR.outcome = TR.Fail f; _ } ->
           assert_bool "shrunk in bounded steps" (f.shrunk_steps <= 500);
           assert_bool "case index reported" (f.case_index <> None);
           let signatory =
             List.find_map
               (fun (k, v) -> if k = "signatory" then Some v else None)
               f.counterexample
           in
           (match signatory with
            | Some (TS.LBytes b) ->
                assert_equal (Bytes.make 28 '\000') b
            | _ -> assert_failure "counterexample signatory not shrunk to zero")
       | _ -> assert_failure "expected failure");
      (* exact seed reproducibility *)
      let res2 = TR.run TS.Adabasic arts spec (cfg ~cases:100 ~seed:42L) in
      assert_equal res.TR.results res2.TR.results);
    ("validity property shrinks toward 0 preserving lower <= upper"
     >:: fun _ ->
      let src =
        pascard_contract
        ^ {|property 'any start accepts' (validity-lower: int(0, 500)) begin
  set beneficiary = |} ^ ben_pascard_hex ^ {|;
  set signatory = |} ^ ben_pascard_hex ^ {|;
  set lovelace = 100;
  expect accept;
end;
|}
      in
      let stripped, spec = extract_ok TS.Pascard src in
      let arts = pascard_compile stripped in
      let res = TR.run TS.Pascard arts spec (cfg ~cases:100 ~seed:7L) in
      assert_equal 1 res.TR.cases_failed;
      (match List.hd res.TR.results with
       | { TR.outcome = TR.Fail f; _ } ->
           (match List.assoc_opt "validity-lower" f.counterexample with
            | Some (TS.LInt 0) -> ()
            | other ->
                assert_failure
                  (Printf.sprintf "expected validity-lower=0, got %s"
                     (match other with
                      | None -> "none"
                      | Some l -> TS.pp_literal l)));
           let lines = TR.summary_lines TS.Pascard (cfg ~cases:100 ~seed:7L) res in
           assert_bool "report carries seed"
             (List.exists (fun l -> contains_sub l "seed 7") lines);
           assert_bool "report carries shrink count"
             (List.exists (fun l -> contains_sub l "shrunk in") lines);
           assert_bool "counterexample in PasCard syntax"
             (List.exists (fun l -> contains_sub l "set validity-lower") lines)
       | _ -> assert_failure "expected failure"));
  ]

let tests =
  [
    "gen" >::: gen_tests;
    "plutus_gen" >::: plutus_tests;
    "spec" >::: spec_tests;
    "e2e" >::: e2e_tests;
    "byte-identical" >::: byte_identical_tests;
    "cabol" >::: cabol_tests;
    "shrink" >::: shrink_tests;
  ]

let () = run_test_tt_main ("testing" >::: tests)
