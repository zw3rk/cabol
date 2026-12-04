(* R-K lane (gap-closure 2026-10-03): payload-bind equality in constr-case
   on-arms.

   KRD-15(4) half of the redeemer-payload-binding gap. Each new arm shape —
   redeemer Integer field = datum field, = integer literal, redeemer
   bytes-shaped field = datum field, = string literal — is proven by
   evaluating the compiled residual on concrete ScriptContext Data vectors
   (accept AND reject on the payload axis), never by "it parses".

   FAM-1 retires the whole constr-case surface (narrowing): every source
   below — check-positive, semantic, and malformed — now refuses with the
   located KARD-SURFACE-RETIRED diagnostic naming the retired constr-case
   shape, before any KARD-E2626 / KARD-E2627 / KARD-E2628 leg diagnostic
   runs. *)

open OUnit2
open Cabol_karda
open Cabol_backend

module M = Karda.Surface
module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let contains : string -> string -> bool =
 fun super sub ->
  let n = String.length sub and m = String.length super in
  let rec go i = i + n <= m && (String.sub super i n = sub || go (i + 1)) in
  if n = 0 then true else go 0

let path = "karda-rk-payload-test.karda"


(** FAM-1: every non-locked route is retired. A retired source produces no
    artifact; the outcome carries the located KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ?(name = path) ?shape src =
  match M.compile_located ~path:name src with
  | { Cabol_backend.Compile.artifacts = Some _; _ } ->
      assert_failure "retired source unexpectedly compiled"
  | outcome -> (
      match outcome.Cabol_backend.Compile.diagnostics with
      | [] -> assert_failure "expected a KARD-SURFACE-RETIRED diagnostic"
      | diagnostic :: _ ->
          assert_equal ~msg:"retirement code" ~printer:(fun s -> s)
            "KARD-SURFACE-RETIRED"
            diagnostic.Cabol_backend.Diagnostic.code;
          match shape with
          | None -> ()
          | Some phrase ->
              assert_bool
                ("retirement names the retired shape (" ^ phrase ^ "): "
                ^ diagnostic.Cabol_backend.Diagnostic.message)
                (contains diagnostic.Cabol_backend.Diagnostic.message phrase))

(* ---------- the flagship: two arms, payload binds on the Claim arm ---------- *)

let vault_program =
  {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; expected_index: Integer; minimum: Lovelace]
Claim: Constr 0 [index: Integer; approver: PubKeyHash]
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  signed: d`beneficiary in ctx`tx`signatories
  index_ok: index = d`expected_index
  approver_ok: approver = d`beneficiary
  ok: signed & index_ok & approver_ok
  require["claim payload mismatch"] ok
on Cancel:
  signed: d`beneficiary in ctx`tx`signatories
  require["cancel unauthorized"] signed
other: reject "unknown vault action"
|}

let literal_program =
  {|plutus: v3
ctx: ScriptContext
Config: [beneficiary: PaymentKeyHash]
Grant: Constr 0 [choice: Integer; token: CurrencySymbol]
Revoke: Constr 1 []

s: Spending $ ctx`script
d: Config $ s`datum

on Grant:
  choice_ok: choice = 2
  token_ok: token = "pol"
  ok: choice_ok & token_ok
  require["grant mismatch"] ok
on Revoke:
  admin_ok: d`beneficiary in ctx`tx`signatories
  require["revoke unauthorized"] admin_ok
other: reject "unknown action"
|}

(* {1 Check-positive per shape} *)



(* Rejects surface as the residual's error term; which leg rejected is
   proven by the vector's behavior (each vector isolates one leg), the same
   way test_fc05_dispatch proves dispatch arms. The arm messages live in the
   CPS [TError] and are dropped at the UPLC boundary, so they are not
   observable here. *)

let test_check_positive_two_arm_dispatch _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program
  )


let test_check_positive_payload_literal_program _ =
  (

    assert_retired ~shape:"retired constr-case surface"
      ~name:"karda-rk-payload-literal.karda" literal_program

  (* {1 Semantics: the concrete two-arm Constr redeemer} *)
  )














let test_claim_payload_matches_accepts _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program
  )




let test_claim_payload_differs_rejects _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program
  )


let test_claim_approver_differs_rejects _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program
  )


let test_integer_literal_and_bytes_literal_gate _ =
  (

    assert_retired ~shape:"retired constr-case surface"
      ~name:"karda-rk-payload-literal.karda" literal_program
  )




let test_cancel_arm_dispatch_and_fallback _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program
  )


let test_fail_closed_redeemer_shapes _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program

  (* {1 Located diagnostics for malformed payload comparisons} *)
  )


let diag_program claim_line =
  Printf.sprintf
    {|plutus: v3
ctx: ScriptContext
VaultDatum: [beneficiary: PaymentKeyHash; expected_index: Integer; minimum: Lovelace]
Claim: Constr 0 [index: Integer; approver: PubKeyHash]
Cancel: Constr 1 []

s: Spending $ ctx`script
d: VaultDatum $ s`datum

on Claim:
  index_ok: %s
  ok: index_ok
  require["claim payload mismatch"] ok
on Cancel:
  signed: d`beneficiary in ctx`tx`signatories
  require["cancel unauthorized"] signed
other: reject "unknown vault action"
|}
    claim_line

(* Cross-type payload equality (Integer field vs PubKeyHash datum field):
   retired before the KARD-E2627 leg diagnostic runs. *)


(* ---------- the flagship: two arms, payload binds on the Claim arm ---------- *)

let test_cross_type_comparison_located _ =
  (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "index = d`beneficiary")

  (* Literal-kind mismatch: retired before the KARD-E2627 leg diagnostic. *)
  )

let test_literal_kind_mismatch_located _ =
  (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "index = \"nope\"")

  (* Redeemer-vs-redeemer: retired before the KARD-E2628 leg diagnostic. *)
  )

let test_redeemer_vs_redeemer_located _ =
  (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "index = approver")

  (* Datum-datum equality: retired before the historical KARD-E2626 refusal. *)
  )

let test_datum_datum_equality_keeps_historical_refusal _ =
  (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "d`expected_index = d`minimum")

  (* A declared Constr without an arm is still refused, at the declaration. *)
  )

let test_declared_constr_without_arm_still_refused _ =
  (

    let src =
      {|plutus: v3
  ctx: ScriptContext
  VaultDatum: [beneficiary: PaymentKeyHash]
  Claim: Constr 0 [index: Integer]
  Cancel: Constr 1 []
  Audit: Constr 2 []

  s: Spending $ ctx`script
  d: VaultDatum $ s`datum

  on Claim:
    index_ok: index = 1
    ok: index_ok
    require["claim payload mismatch"] ok
  on Cancel:
    signed: d`beneficiary in ctx`tx`signatories
    require["cancel unauthorized"] signed
  other: reject "unknown vault action"
  |}
    in
    assert_retired ~shape:"retired constr-case surface" src

  (* {1 Regression: redeemer-blind shapes are retired with the surface} *)
  )


let test_plain_dispatch_unchanged _ =
  (

    assert_retired ~shape:"retired constr-case surface" vault_program
  )


let suite =
  "rk-payload-dispatch"
  >::: [
         "check-positive two-arm dispatch" >:: test_check_positive_two_arm_dispatch;
         "check-positive payload literal program"
         >:: test_check_positive_payload_literal_program;
         "claim payload match accepts" >:: test_claim_payload_matches_accepts;
         "claim payload differs rejects" >:: test_claim_payload_differs_rejects;
         "claim approver differs rejects" >:: test_claim_approver_differs_rejects;
         "integer literal + bytes literal gate"
         >:: test_integer_literal_and_bytes_literal_gate;
         "cancel arm dispatch and fallback"
         >:: test_cancel_arm_dispatch_and_fallback;
         "fail-closed redeemer shapes" >:: test_fail_closed_redeemer_shapes;
         "cross-type comparison located" >:: test_cross_type_comparison_located;
         "literal-kind mismatch located" >:: test_literal_kind_mismatch_located;
         "redeemer-vs-redeemer located" >:: test_redeemer_vs_redeemer_located;
         "datum-datum equality keeps historical refusal"
         >:: test_datum_datum_equality_keeps_historical_refusal;
         "declared Constr without arm still refused"
         >:: test_declared_constr_without_arm_still_refused;
         "plain dispatch unchanged" >:: test_plain_dispatch_unchanged;
       ]

let () = run_test_tt_main suite
