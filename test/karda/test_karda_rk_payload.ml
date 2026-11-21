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

let artifacts_of ?(name = path) src =
  let out = M.compile_located ~path:name src in
  match out.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error out.diagnostics) -> arts
  | _ ->
      assert_failure
        ("expected a check-positive compile, got: "
        ^ String.concat "; "
            (List.map Diagnostic.to_string out.diagnostics))

(* Rejects surface as the residual's error term; which leg rejected is
   proven by the vector's behavior (each vector isolates one leg), the same
   way test_fc05_dispatch proves dispatch arms. The arm messages live in the
   CPS [TError] and are dropped at the UPLC boundary, so they are not
   observable here. *)

let test_check_positive_two_arm_dispatch _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program
  ) else (

    let arts = artifacts_of vault_program in
    assert_bool "uplc text present" (String.length arts.uplc_text > 0)
  )


let test_check_positive_payload_literal_program _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface"
      ~name:"karda-rk-payload-literal.karda" literal_program

  (* {1 Semantics: the concrete two-arm Constr redeemer} *)
  ) else (

    let arts = artifacts_of ~name:"karda-rk-payload-literal.karda" literal_program in
    (* The lowered comparisons are the UPLC equality builtins, residual over
       the redeemer fields. *)
    assert_bool "equalsInteger in residual" (contains arts.uplc_text "equalsInteger");
    assert_bool "equalsByteString in residual"
      (contains arts.uplc_text "equalsByteString")

  (* {1 Semantics: the concrete two-arm Constr redeemer} *)
  )


let data_i n = U.I (Z.of_int n)

let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let pkh_string label =
  let raw = Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label) in
  String.sub raw 0 28

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

let with_redeemer_and_script_info ~redeemer ~script_info = function
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_outputs outputs = function
  | U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
    when List.length fields = 16 ->
      let fields =
        List.mapi
          (fun index field ->
            if index = P.TxInfo.outputs then U.DataList outputs else field)
          fields
      in
      U.Constr (tag, [ U.Constr (ti_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext with 16-field TxInfo"

let ctx ~redeemer ~datum ~signatories ~lower ~outputs =
  let base =
    Fixture.to_script_context_data ~signatories ~validity_lower:lower
      (Fixture.Spending
         { tx_id = "rk-payload";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  base
  |> with_outputs outputs
  |> with_redeemer_and_script_info ~redeemer
       ~script_info:(spending_script_info datum)

let accepts arts ctx_data =
  let outcome = Eval.evaluate_validator_with_data arts ctx_data in
  assert_bool
    (Printf.sprintf "expected accept, got: %s" (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let vault_datum ~ben ~expected_index =
  data_constr 0
    [ U.B (Bytes.of_string ben); data_i expected_index; data_i 50 ]

let vault_ctx ~redeemer ~ben ~expected_index ~signatories =
  ctx ~redeemer ~datum:(vault_datum ~ben ~expected_index) ~signatories
    ~lower:1000 ~outputs:[]

let claim_redeemer ~index ~approver =
  data_constr 0 [ data_i index; U.B (Bytes.of_string approver) ]

let test_claim_payload_matches_accepts _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program
  ) else (

    let arts = artifacts_of vault_program in
    let ben = pkh_string "ben" in
    accepts arts
      (vault_ctx ~redeemer:(claim_redeemer ~index:7 ~approver:ben) ~ben
         ~expected_index:7 ~signatories:[ ben ])
  )


let rejects arts ctx_data =
  let outcome = Eval.evaluate_validator_with_data arts ctx_data in
  assert_bool
    (Printf.sprintf "expected reject, got: %s" (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let test_claim_payload_differs_rejects _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program
  ) else (

    let arts = artifacts_of vault_program in
    let ben = pkh_string "ben" in
    (* Everything else holds; only the redeemer index misses the datum's
       expected index — proves the payload comparison is live, not folded. *)
    rejects arts
      (vault_ctx ~redeemer:(claim_redeemer ~index:8 ~approver:ben) ~ben
         ~expected_index:7 ~signatories:[ ben ])
  )


let test_claim_approver_differs_rejects _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program
  ) else (

    let arts = artifacts_of vault_program in
    let ben = pkh_string "ben" in
    rejects arts
      (vault_ctx
         ~redeemer:(claim_redeemer ~index:7 ~approver:(pkh_string "evil"))
         ~ben ~expected_index:7 ~signatories:[ ben ])
  )


let test_integer_literal_and_bytes_literal_gate _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface"
      ~name:"karda-rk-payload-literal.karda" literal_program
  ) else (

    let ben = pkh_string "ben" in
    let datum = data_constr 0 [ U.B (Bytes.of_string ben) ] in
    let redeemer ~choice ~token =
      data_constr 0 [ data_i choice; U.B (Bytes.of_string token) ]
    in
    let arts = artifacts_of ~name:"karda-rk-payload-literal.karda" literal_program in
    accepts arts
      (ctx ~redeemer:(redeemer ~choice:2 ~token:"pol") ~datum
         ~signatories:[ ben ] ~lower:0 ~outputs:[]);
    rejects arts
      (ctx ~redeemer:(redeemer ~choice:1 ~token:"pol") ~datum
         ~signatories:[ ben ] ~lower:0 ~outputs:[]);
    rejects arts
      (ctx ~redeemer:(redeemer ~choice:2 ~token:"pox") ~datum
         ~signatories:[ ben ] ~lower:0 ~outputs:[])
  )


let cancel_redeemer = data_constr 1 []

let test_cancel_arm_dispatch_and_fallback _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program
  ) else (

    let arts = artifacts_of vault_program in
    let ben = pkh_string "ben" in
    let cust = pkh_string "cust" in
    (* The Cancel arm must not inherit Claim's payload requirements. *)
    accepts arts
      (vault_ctx ~redeemer:cancel_redeemer ~ben ~expected_index:7
         ~signatories:[ ben ]);
    rejects arts
      (vault_ctx ~redeemer:cancel_redeemer ~ben ~expected_index:7
         ~signatories:[ cust ]);
    (* Unknown tag → the sanctioned fallback rejects, with its own message,
       even though a Claim-shaped payload would satisfy the claim arm. *)
    rejects arts
      (vault_ctx
         ~redeemer:(data_constr 99 [ data_i 7; U.B (Bytes.of_string ben) ])
         ~ben ~expected_index:7 ~signatories:[ ben ])
  )


let test_fail_closed_redeemer_shapes _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program

  (* {1 Located diagnostics for malformed payload comparisons} *)
  ) else (

    let arts = artifacts_of vault_program in
    let ben = pkh_string "ben" in
    (* Non-Constr redeemer: fail closed at the dispatch. *)
    rejects arts
      (vault_ctx ~redeemer:(data_i 1) ~ben ~expected_index:7 ~signatories:[ ben ]);
    (* Field index out of range: one field short of the declared arity. *)
    rejects arts
      (vault_ctx ~redeemer:(data_constr 0 [ data_i 7 ]) ~ben ~expected_index:7
         ~signatories:[ ben ]);
    (* Type mismatch: the index slot carries bytes where the decl says Integer. *)
    rejects arts
      (vault_ctx
         ~redeemer:
           (data_constr 0
              [ U.B (Bytes.of_string "x"); U.B (Bytes.of_string ben) ])
         ~ben ~expected_index:7 ~signatories:[ ben ])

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
let refused ?(line = None) ~code ~message src =
  let out = M.compile_located ~path src in
  match out.Compile.artifacts with
  | Some _ -> assert_failure (Printf.sprintf "%s: unexpectedly produced an artifact" code)
  | None -> (
      match out.diagnostics with
      | [] -> assert_failure (code ^ ": expected a diagnostic")
      | d :: _ ->
          assert_equal ~msg:"diagnostic code" ~printer:(fun s -> s) code d.code;
          assert_equal ~msg:"diagnostic message" ~printer:(fun s -> s)
            message d.message;
          match (line, d.primary) with
          | Some l, Some loc ->
              assert_equal ~msg:"line" ~printer:string_of_int l loc.line_start
          | Some _, None -> assert_failure "expected primary location"
          | None, _ -> ())

(* ---------- the flagship: two arms, payload binds on the Claim arm ---------- *)

let test_cross_type_comparison_located _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "index = d`beneficiary")

  (* Literal-kind mismatch: retired before the KARD-E2627 leg diagnostic. *)
  ) else (

    refused ~code:"KARD-E2627"
      ~message:"payload equality compares Integer with PubKeyHash" ~line:(Some 11)
      (diag_program "index = d`beneficiary")

  (* Literal-kind mismatch: Integer field against a byte-string literal. *)
  )

let test_literal_kind_mismatch_located _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "index = \"nope\"")

  (* Redeemer-vs-redeemer: retired before the KARD-E2628 leg diagnostic. *)
  ) else (

    refused ~code:"KARD-E2627"
      ~message:"payload equality compares Integer with a byte-string literal"
      ~line:(Some 11)
      (diag_program "index = \"nope\"")

  (* Redeemer-vs-redeemer: not the sanctioned exactly-one-payload shape. *)
  )

let test_redeemer_vs_redeemer_located _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "index = approver")

  (* Datum-datum equality: retired before the historical KARD-E2626 refusal. *)
  ) else (

    refused ~code:"KARD-E2628"
      ~message:
        "payload equality must bind exactly one redeemer field; both sides \
         are redeemer fields"
      ~line:(Some 11)
      (diag_program "index = approver")

  (* Datum-datum equality keeps the pre-lane refusal verbatim. *)
  )

let test_datum_datum_equality_keeps_historical_refusal _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface"
      (diag_program "d`expected_index = d`minimum")

  (* A declared Constr without an arm is still refused, at the declaration. *)
  ) else (

    refused ~code:"KARD-E2626"
      ~message:
        "unsupported equality conjunct in Constr arm (only sha256 preimage = \
         datum digest is lowered)"
      ~line:(Some 11)
      (diag_program "d`expected_index = d`minimum")

  (* A declared Constr without an arm is still refused, at the declaration. *)
  )

let test_declared_constr_without_arm_still_refused _ =
  if !Surface.retirement_enabled then (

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
  ) else (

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
    refused ~code:"KARD-E2626" ~message:"declared Constr `Audit` has no `on` arm"
      ~line:(Some 6) src

  (* {1 Regression: redeemer-blind shapes are untouched} *)
  )


let test_plain_dispatch_unchanged _ =
  if !Surface.retirement_enabled then (

    assert_retired ~shape:"retired constr-case surface" vault_program
  ) else (

    let ben = pkh_string "ben" in
    let cust = pkh_string "cust" in
    let arts = artifacts_of vault_program in
    (* The Claim arm still honours the datum-side signer leg and rejects on
       it alone — the pre-existing op shapes must not have moved. *)
    rejects arts
      (vault_ctx ~redeemer:(claim_redeemer ~index:7 ~approver:ben) ~ben
         ~expected_index:7 ~signatories:[ cust ]);
    ignore cust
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
