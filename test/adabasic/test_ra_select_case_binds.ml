(* R-A (gap-closure 2026-10-03): SELECT CASE REDEEMER payload binds.

   Value-level evidence for [CASE Label (Name AS Type, …)]: the arm binds
   decode-and-bind a concrete Constr redeemer positionally through the real
   compiler (Surface.parse_and_compile → residual UPLC →
   Eval_reference on concrete ScriptContext Data) — never a structural
   parse-only smoke. Also pins the located check/parse diagnostics and the
   no-bind ABA-12 regression (undefined REDEEMER, byte-for-byte as before
   the lane). *)

open OUnit2
open Cabol_adabasic
open Cabol_backend

module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast

let data_i n = U.I (Z.of_int n)

let data_constr tag fields = U.Constr (Z.of_int tag, fields)

let just_datum datum = data_constr P.Maybe.just_tag [ datum ]

let pkh_string label =
  let raw = Digestif.SHA256.to_raw_string (Digestif.SHA256.digest_string label) in
  String.sub raw 0 28

let spending_script_info datum =
  data_constr P.ScriptInfo.spending_tag
    [ data_constr 0 [ U.B (Bytes.of_string (String.make 32 't')); data_i 0 ];
      just_datum datum ]

(* Build the Spending fixture ScriptContext, then replace both the redeemer
   and the script-info fields of [Constr [TxInfo; Redeemer; ScriptInfo]] with
   concrete values. *)
let script_context ~redeemer ~signatories ~lower ~datum =
  let base =
    Cabol_kernel.Sc_fixture.to_script_context_data ~signatories
      ~validity_lower:lower
      (Cabol_kernel.Sc_fixture.Spending
         { tx_id = "ra-bind-tx";
           out_index = 0;
           redeemer_int = 0;
           deadline_posix_ms = lower;
           lovelace_have = 0;
           lovelace_need = 0;
           datum_beneficiary = "" })
  in
  let script_info = spending_script_info datum in
  match base with
  | U.Constr (tag, [ txinfo; _; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

(* ---------- sources ---------- *)

(* Two-field Claim arm: the legs read the BOUND redeemer fields, so the
   verdicts below prove decode-and-bind on concrete values. The binds are
   deliberately renamed relative to the CONSTR declaration's field names:
   identity comes from the zero-based position, not the spelling. *)
let binds_source =
  {|CONTRACT FamilySelectBinds
TARGET Cardano.PlutusV3
TYPE Claim AS CONSTR 0 (who AS PaymentKeyHash, until AS PosixTime)
TYPE Ping AS CONSTR 1 ()
TYPE VaultDatum AS RECORD
  beneficiary AS PaymentKeyHash
END TYPE
VALIDATOR Vault SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
WITH Ctx.SCRIPT AS SPENDING
  WITH DATUM AS VaultDatum
    SELECT CASE REDEEMER
        CASE Claim (Who AS PaymentKeyHash, Until AS PosixTime)
            REQUIRE TRANSACTION_SIGNED_BY(Who)
            REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(Until)
            ACCEPT
        CASE Ping
            ACCEPT
        CASE ELSE
            REJECT "unsupported redeemer"
    END SELECT
  END WITH
END WITH
END VALIDATOR
END CONTRACT
|}

(* Partial bind: only field 0 is bound. The suffix field stays unread — a
   redeemer whose second field is not a decodable PosixTime must still
   reach the arm (bounded MATCH opens every field and would reject). *)
let partial_bind_source =
  {|CONTRACT FamilySelectBindsPartial
TARGET Cardano.PlutusV3
TYPE Claim AS CONSTR 0 (who AS PaymentKeyHash, until AS PosixTime)
TYPE VaultDatum AS RECORD
  beneficiary AS PaymentKeyHash
END TYPE
VALIDATOR Vault SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
WITH Ctx.SCRIPT AS SPENDING
  WITH DATUM AS VaultDatum
    SELECT CASE REDEEMER
        CASE Claim (Who AS PaymentKeyHash)
            REQUIRE TRANSACTION_SIGNED_BY(Who)
            ACCEPT
        CASE ELSE
            REJECT "unsupported redeemer"
    END SELECT
  END WITH
END WITH
END VALIDATOR
END CONTRACT
|}

(* DoD (d): the no-bind ABA-12 form. Its parse/check behavior is pinned
   byte-for-byte to the pre-R-A route (recorded at the lane base:
   parse OK; check fails [ABAS-E2204] undefined name "REDEEMER" at 5:13). *)
let no_bind_source =
  {|CONTRACT Probe
TARGET Cardano.PlutusV3
VALIDATOR Claim SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
SELECT CASE REDEEMER
    CASE Ping
        ACCEPT
    CASE Stop
        REJECT "stop"
    CASE ELSE
        REJECT "unsupported redeemer"
END SELECT
END VALIDATOR
END CONTRACT
|}

(* ---------- compile + evaluate ---------- *)

let compile_source source =
  match Surface.parse_and_compile source with
  | out when out.Compile.artifacts <> None -> Option.get out.Compile.artifacts
  | out ->
      assert_failure
        (Printf.sprintf "no artifact: %s"
           (String.concat "; "
              (List.map Diagnostic.to_string out.diagnostics)))

let verdict arts ctx = Eval_reference.evaluate_validator_with_data arts ctx

let assert_accept ~msg arts ctx =
  assert_bool
    (Printf.sprintf "%s: expected ACCEPT, got %s" msg
       (Eval_reference.string_of_outcome (verdict arts ctx)))
    (Eval_reference.is_unit_success (verdict arts ctx))

let assert_reject ~msg arts ctx =
  assert_bool
    (Printf.sprintf "%s: expected REJECT, got %s" msg
       (Eval_reference.string_of_outcome (verdict arts ctx)))
    (Eval_reference.is_failure (verdict arts ctx))

(* ---------- semantic: decode-and-bind on concrete Constr redeemers ---------- *)

let test_binds_claim_value_reads _ =
  let arts = compile_source binds_source in
  let who = pkh_string "ra-bind-who" in
  let other = pkh_string "ra-bind-other" in
  let datum = data_constr 0 [ U.B (Bytes.of_string who) ] in
  let claim who_bytes until = data_constr 0 [ U.B who_bytes; data_i until ] in
  (* The bound field values decide the verdict: signer must be the
     redeemer's field 0, validity lower must pass the redeemer's field 1. *)
  assert_accept ~msg:"Claim accepts signer=field0 and lower>=field1" arts
    (script_context ~redeemer:(claim (Bytes.of_string who) 4000)
       ~signatories:[ who ] ~lower:4000 ~datum);
  assert_reject ~msg:"Claim rejects when field0 is not a signatory" arts
    (script_context ~redeemer:(claim (Bytes.of_string who) 4000)
       ~signatories:[ other ] ~lower:4000 ~datum);
  assert_reject ~msg:"Claim rejects when lower < field1" arts
    (script_context ~redeemer:(claim (Bytes.of_string who) 4000)
       ~signatories:[ who ] ~lower:3999 ~datum);
  (* The no-bind arm matches on tag alone. *)
  assert_accept ~msg:"Ping (no-bind arm) accepts on tag" arts
    (script_context ~redeemer:(data_constr 1 []) ~signatories:[] ~lower:0
       ~datum);
  (* CASE ELSE is the unmatched-label fallback. *)
  assert_reject ~msg:"unknown tag hits CASE ELSE" arts
    (script_context ~redeemer:(data_constr 7 []) ~signatories:[ who ]
       ~lower:4000 ~datum);
  (* A Constr of the right tag but short field count fails closed. *)
  assert_reject ~msg:"Claim with wrong field arity rejects" arts
    (script_context ~redeemer:(data_constr 0 [ U.B (Bytes.of_string who) ])
       ~signatories:[ who ] ~lower:4000 ~datum);
  (* A non-Constr redeemer fails closed. *)
  assert_reject ~msg:"non-Constr redeemer rejects" arts
    (script_context ~redeemer:(data_i 5) ~signatories:[ who ] ~lower:4000
       ~datum)

let test_binds_partial_bind_leaves_suffix_unread _ =
  let arts = compile_source partial_bind_source in
  let who = pkh_string "ra-partial-who" in
  let datum = data_constr 0 [ U.B (Bytes.of_string who) ] in
  (* Field 1 is garbage for its declared PosixTime type, but the arm never
     binds it: acceptance proves the suffix is not decoded. *)
  assert_accept ~msg:"partial bind accepts with undecodable suffix field" arts
    (script_context
       ~redeemer:
         (data_constr 0
            [ U.B (Bytes.of_string who);
              U.B (Bytes.of_string "not-a-posix-time") ])
       ~signatories:[ who ] ~lower:0 ~datum)

(* ---------- parse positives (DoD a: one per bind shape) ---------- *)

let assert_parses ~label source =
  match Syntax_parser.parse ~filename:(label ^ ".abas") source with
  | Error error ->
      assert_failure
        (Printf.sprintf "%s: expected parse OK, got %s" label
           (Syntax.error_to_string error))
  | Ok _ -> ()

let parse_source source =
  Syntax_parser.parse ~filename:"probe.abas" source

let test_binds_parse_positive_per_shape _ =
  assert_parses ~label:"integer-bind"
    {|CONTRACT Probe
TARGET Cardano.PlutusV3
TYPE Claim AS CONSTR 0 (Choice AS Integer)
VALIDATOR Claim SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
SELECT CASE REDEEMER
    CASE Claim (Choice AS Integer)
        ACCEPT
    CASE ELSE
        REJECT "no"
END SELECT
END VALIDATOR
END CONTRACT
|};
  assert_parses ~label:"paymentkeyhash-bind"
    {|CONTRACT Probe
TARGET Cardano.PlutusV3
TYPE Cancel AS CONSTR 1 (RefundTo AS PaymentKeyHash)
VALIDATOR Claim SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
SELECT CASE REDEEMER
    CASE Cancel (RefundTo AS PaymentKeyHash)
        REJECT "refund"
    CASE ELSE
        REJECT "no"
END SELECT
END VALIDATOR
END CONTRACT
|}

let test_binds_format_round_trip _ =
  match parse_source binds_source with
  | Error error ->
      assert_failure (Syntax.error_to_string error)
  | Ok program ->
      let formatted = Syntax_format.format_program program in
      assert_bool
        "CASE Claim binds round-trip"
        (let needle = "CASE Claim (Who AS PaymentKeyHash, Until AS PosixTime)" in
         let rec contains i =
           String.length formatted - i >= String.length needle
           && (String.sub formatted i (String.length needle) = needle
               || contains (i + 1))
         in
         contains 0)

(* ---------- located diagnostics (DoD c) ---------- *)

let assert_check_error ~label ~code ~line ~col ~message source =
  match Basic_check.check_source ~filename:(label ^ ".abas") source with
  | Ok _ ->
      assert_failure (Printf.sprintf "%s: expected a check error" label)
  | Error error ->
      assert_equal ~msg:(label ^ " code") code error.Syntax.code;
      assert_equal ~msg:(label ^ " line") line error.Syntax.span.start.line;
      assert_equal ~msg:(label ^ " col") col error.Syntax.span.start.column;
      assert_bool
        (Printf.sprintf "%s: message %S does not contain %S" label
           error.Syntax.message message)
        (let n = String.length message in
         let m = String.length error.Syntax.message in
         let rec contains i =
           m - i >= n
           && (String.sub error.Syntax.message i n = message || contains (i + 1))
         in
         contains 0)

let binds_program case_line =
  Printf.sprintf
    {|CONTRACT Probe
TARGET Cardano.PlutusV3
TYPE Claim AS CONSTR 0 (Choice AS Integer)
VALIDATOR V SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
SELECT CASE REDEEMER
%s
    CASE ELSE
        REJECT "no"
END SELECT
END VALIDATOR
END CONTRACT
|}
    case_line

(* CASE Claim (Choice AS Integer, Extra AS Integer) — line 7, second bind
   starts at column 36. *)
let test_binds_arity_mismatch_is_located _ =
  assert_check_error ~label:"arity-mismatch" ~code:"ABAS-E2254" ~line:7
    ~col:36 ~message:"declares 2 bind(s) but CONSTR Claim has 1 field(s)"
    (binds_program "    CASE Claim (Choice AS Integer, Extra AS Integer)\n        ACCEPT")

(* CASE Claim (Choice AS PaymentKeyHash) — line 7, bind starts at column 17. *)
let test_binds_type_mismatch_is_located _ =
  assert_check_error ~label:"type-mismatch" ~code:"ABAS-E2206" ~line:7
    ~col:17
    ~message:
      "bind \"Choice\" declares PaymentKeyHash but CONSTR Claim field 0 is \
       Integer"
    (binds_program "    CASE Claim (Choice AS PaymentKeyHash)\n        ACCEPT")

(* Two arms on the same CONSTR share tag 0 — reported at the second arm. *)
let test_binds_duplicate_tag_is_located _ =
  assert_check_error ~label:"duplicate-tag" ~code:"ABAS-E2255" ~line:9
    ~col:5 ~message:"share CONSTR tag 0"
    (binds_program
       "    CASE Claim (Choice AS Integer)\n        ACCEPT\n    CASE Claim \
        (Copy AS Integer)\n        ACCEPT")

(* A literal arm cannot dispatch a redeemer. *)
let test_binds_non_label_arm_is_located _ =
  assert_check_error ~label:"non-label-arm" ~code:"ABAS-E2253" ~line:9
    ~col:5 ~message:"must be constructor labels"
    (binds_program "    CASE Claim (Choice AS Integer)\n        ACCEPT\n    CASE 1\n        ACCEPT")

(* CASE ELSE is the required unmatched-redeemer fallback. *)
let test_binds_missing_case_else_is_located _ =
  let source =
    {|CONTRACT Probe
TARGET Cardano.PlutusV3
TYPE Claim AS CONSTR 0 (Choice AS Integer)
VALIDATOR V SPENDING
CONTEXT Ctx AS SCRIPTCONTEXT
SELECT CASE REDEEMER
    CASE Claim (Choice AS Integer)
        ACCEPT
END SELECT
END VALIDATOR
END CONTRACT
|}
  in
  assert_check_error ~label:"missing-case-else" ~code:"ABAS-E2211" ~line:6
    ~col:1 ~message:"requires CASE ELSE" source

(* A bind arm label must resolve to a declared CONSTR type. *)
let test_binds_unknown_label_is_located _ =
  assert_check_error ~label:"unknown-label" ~code:"ABAS-E2201" ~line:7
    ~col:10 ~message:"unknown CONSTR type \"Nope\""
    (binds_program "    CASE Nope (Choice AS Integer)\n        ACCEPT")

(* Malformed bind lists keep exact parse positions. *)
let test_binds_malformed_lists_are_located _ =
  let check_parse_error ~label ~line ~col source =
    match parse_source source with
    | Ok _ -> assert_failure (Printf.sprintf "%s: expected a parse error" label)
    | Error error ->
        assert_equal ~msg:(label ^ " line") line error.Syntax.span.start.line;
        assert_equal ~msg:(label ^ " col") col
          error.Syntax.span.start.column
  in
  (* Missing AS: reported at the first bind token ("Choice", col 17). *)
  check_parse_error ~label:"missing-as" ~line:7 ~col:17
    (binds_program "    CASE Claim (Choice Integer)\n        ACCEPT");
  (* Empty bind list: a label-only arm is spelled without parentheses. *)
  check_parse_error ~label:"empty-binds" ~line:7 ~col:16
    (binds_program "    CASE Claim ()\n        ACCEPT")

(* ---------- no-bind ABA-12 regression (DoD d) ---------- *)

let test_no_bind_form_behavior_unchanged _ =
  (* Parse: still accepted (the scrutinee is an ordinary expression and the
     arms are ordinary constructor literals). *)
  assert_parses ~label:"no-bind" no_bind_source;
  (* Check: byte-for-byte the pre-R-A diagnostic — recorded at the lane base
     before any change: 5:13 [ABAS-E2204] undefined name "REDEEMER". *)
  match Basic_check.check_source ~filename:"no-bind.abas" no_bind_source with
  | Ok _ ->
      assert_failure "no-bind: expected the pre-R-A undefined-name error"
  | Error error ->
      assert_equal ~msg:"no-bind code" "ABAS-E2204" error.Syntax.code;
      assert_equal ~msg:"no-bind line" 5 error.Syntax.span.start.line;
      assert_equal ~msg:"no-bind col" 13 error.Syntax.span.start.column;
      assert_equal ~msg:"no-bind message" (Some "undefined name \"REDEEMER\"")
        (Some error.Syntax.message)

let suite =
  "ra-select-case-binds"
  >::: [
         "claim value reads decide the verdict (decode-and-bind)"
         >:: test_binds_claim_value_reads;
         "partial bind leaves the suffix field unread"
         >:: test_binds_partial_bind_leaves_suffix_unread;
         "parse positive per bind shape"
         >:: test_binds_parse_positive_per_shape;
         "format round-trips the bind list"
         >:: test_binds_format_round_trip;
         "arity mismatch is located"
         >:: test_binds_arity_mismatch_is_located;
         "type mismatch is located"
         >:: test_binds_type_mismatch_is_located;
         "duplicate tag is located"
         >:: test_binds_duplicate_tag_is_located;
         "non-label arm is located"
         >:: test_binds_non_label_arm_is_located;
         "missing CASE ELSE is located"
         >:: test_binds_missing_case_else_is_located;
         "unknown label is located"
         >:: test_binds_unknown_label_is_located;
         "malformed bind lists are located"
         >:: test_binds_malformed_lists_are_located;
         "no-bind ABA-12 form unchanged"
         >:: test_no_bind_form_behavior_unchanged;
       ]

let () = run_test_tt_main suite
