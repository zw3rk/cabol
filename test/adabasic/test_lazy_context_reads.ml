(* Lane 99 r32 B1 (correction of r31 C1): the locked AdaBasic contract
   says "Nothing, a malformed datum ... rejects at the DIM statement",
   so the typed datum DIM and the redeemer tag/int/bytes views decode
   eagerly on every path. ONLY the optional validity lower bound (which
   may be the infinite bound the ledger allows) fires on the path that
   evaluates the read.

   Before the r31 fix, every [Ctx.ValidityStart] read in any SELECT arm
   was evaluated on every path: the hoisted range decode faulted on an
   infinite lower bound, so a Refund signed by the source with no lower
   validity bound was rejected.

   These tests compile a two-arm vesting unit (CU-117 shape: the Claim
   arm reads the validity lower bound, the Refund arm does not) and
   evaluate the artifact over concrete ScriptContext Data at default
   and -O1 levels:

   - Refund signed by the beneficiary with a NegInf lower bound
     accepts (the r31 fix, kept in r32; rejected before r31).
   - Claim still checks its bound (NegInf rejects, finite below the
     deadline rejects, at/above the deadline accepts).
   - A malformed datum still rejects on a path that reads a datum
     field (the eager DIM decode, kept in r32; see
     test_eq_total_decode for the no-read-field paths). *)

open OUnit2

module Canonical = Cabol_adabasic.Adabasic_canonical_cli
module Diagnostic = Cabol_backend.Diagnostic
module Compile = Cabol_backend.Compile
module Eval = Cabol_backend.Eval_reference
module P = Cabol_common.Plutus_v3
module U = Cabol_uplc.Uplc_ast
module Sc = Cabol_kernel.Sc_fixture
module Opt = Cabol_common.Optimization_level

let beneficiary = String.make 28 'B'
let stranger = String.make 28 'X'

let deadline_ms = 9_000

let source =
  String.concat "\n"
    [ "CONTRACT LazyStart";             (*  1 *)
      "TARGET PlutusV3";                (*  2 *)
      "USES VestingDatumV1";            (*  3 *)
      "TYPE Claim AS CONSTR 0 ()";      (*  4 *)
      "TYPE Refund AS CONSTR 1 ()";     (*  5 *)
      "VALIDATOR V";                    (*  6 *)
      "  SPENDING CONTEXT Ctx";         (*  7 *)
      "  DIM D AS VestingDatum = Ctx.Datum"; (*  8 *)
      "  SELECT CASE REDEEMER";         (*  9 *)
      "    CASE Claim";                 (* 10 *)
      "      REQUIRE D.Beneficiary IN Ctx.Signers"; (* 11 *)
      "      REQUIRE Ctx.ValidityStart >= D.Deadline"; (* 12 *)
      "      ACCEPT";                   (* 13 *)
      "    CASE Refund";                (* 14 *)
      "      REQUIRE D.Beneficiary IN Ctx.Signers"; (* 15 *)
      "      ACCEPT";                   (* 16 *)
      "    CASE ELSE";                  (* 17 *)
      "      REJECT \"unsupported redeemer\""; (* 18 *)
      "  END SELECT";                   (* 19 *)
      "END VALIDATOR";                  (* 20 *)
      "END CONTRACT";                   (* 21 *)
      "" ]

(* ------------------------------------------------------------------ *)
(* Concrete ScriptContext Data                                         *)

let d_b s = U.B (Bytes.of_string s)
let d_i n = U.I (Z.of_int n)
let d_constr tag fields = U.Constr (Z.of_int tag, fields)

(* Extended = NegInf (Constr 0 []) | Finite (Constr 1 [POSIXTime])
   | PosInf (Constr 2 []). *)
let ext_finite t = d_constr P.Interval.Extended.finite_tag [ d_i t ]
let ext_neg_inf = d_constr P.Interval.Extended.neg_inf_tag []

(* Bound = Constr 0 [Extended, Closure]; Closure = False (Constr 0 [])
   | True (Constr 1 []). *)
let bound ext ~closed =
  d_constr P.Interval.Bound.constr_tag
    [ ext; d_constr (if closed then 1 else 0) [] ]

(* Interval = Constr 0 [LowerBound, UpperBound]. *)
let interval lower upper =
  d_constr P.Interval.constr_tag [ lower; upper ]

let range since_lower =
  let upper =
    bound (d_constr P.Interval.Extended.pos_inf_tag []) ~closed:true
  in
  interval (bound since_lower ~closed:true) upper

(* The mined VestingDatumV1 shape: Constr 0 [beneficiary : bytes;
   deadline : int]. *)
let datum ~beneficiary ~deadline = d_constr 0 [ d_b beneficiary; d_i deadline ]

let good_datum = datum ~beneficiary ~deadline:deadline_ms

let spending_script_info d =
  d_constr P.ScriptInfo.spending_tag
    [ d_constr 0 [ d_b (String.make 32 't'); d_i 0 ]; d_constr 0 [ d ] ]

let base_context ~signatories =
  Sc.to_script_context_data ~signatories ~validity_lower:0
    (Sc.Spending
       { tx_id = "lazy-start-tx-id";
         out_index = 0;
         redeemer_int = 0;
         deadline_posix_ms = 0;
         lovelace_have = 0;
         lovelace_need = 0;
         datum_beneficiary = "" })

let with_redeemer redeemer ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_datum d ctx =
  match ctx with
  | U.Constr (tag, [ txinfo; redeemer; _ ]) ->
      U.Constr (tag, [ txinfo; redeemer; spending_script_info d ])
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let with_txinfo_field index value ctx =
  match (ctx : U.data) with
  | U.Constr (tag, [ txinfo; redeemer; script_info ]) -> (
      match txinfo with
      | U.Constr (t, fields) when List.length fields = 16 ->
          let fields' =
            List.mapi (fun i f -> if i = index then value else f) fields
          in
          U.Constr (tag, [ U.Constr (t, fields'); redeemer; script_info ])
      | _ -> assert_failure "expected 16-field TxInfo")
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let ctx_of ~signatories ~redeemer ~datum range =
  base_context ~signatories
  |> with_redeemer redeemer
  |> with_txinfo_field P.TxInfo.valid_range range
  |> with_datum datum

(* ------------------------------------------------------------------ *)
(* Compile / evaluate helpers                                          *)

let compile_artifacts ~label ?level source =
  let outcome =
    Canonical.compile_source_with ?requested_optimization:level
      ~filename:"lazy_start.abas" source
  in
  match outcome.Compile.artifacts with
  | Some arts when not (Diagnostic.has_error outcome.diagnostics) -> arts
  | _ ->
      let text =
        String.concat "; "
          (List.map Diagnostic.to_string outcome.diagnostics)
      in
      assert_failure
        (label ^ ": expected compile artifacts; diags=[" ^ text ^ "]")

let assert_accept ~label arts ctx =
  assert_bool (label ^ ": expected accept")
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx))

let assert_reject ~label arts ctx =
  assert_bool (label ^ ": expected reject")
    (Eval.is_failure (Eval.evaluate_validator_with_data arts ctx))

(* ------------------------------------------------------------------ *)
(* The C1 rows, at default and -O1                                     *)

let claim = d_constr 0 []
let refund = d_constr 1 []

let check_level label level =
  let arts = compile_artifacts ~label ?level source in
  let level_name =
    match level with None -> "default" | Some Opt.O1 -> "-O1" | _ -> "other"
  in
  let tag name = label ^ " [" ^ level_name ^ "] " ^ name in
  (* Refund paths never read the lower bound: no invalidBefore is fine. *)
  assert_accept
    ~label:(tag "refund signed, no lower bound")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:refund ~datum:good_datum
       (range ext_neg_inf));
  assert_accept
    ~label:(tag "refund signed, finite lower bound")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:refund ~datum:good_datum
       (range (ext_finite 0)));
  assert_reject
    ~label:(tag "refund unsigned, no lower bound")
    arts
    (ctx_of ~signatories:[ stranger ] ~redeemer:refund ~datum:good_datum
       (range ext_neg_inf));
  (* Claim paths read the lower bound: the bound is still checked. *)
  assert_accept
    ~label:(tag "claim signed, lower bound at deadline")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:claim ~datum:good_datum
       (range (ext_finite deadline_ms)));
  assert_accept
    ~label:(tag "claim signed, lower bound above deadline")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:claim ~datum:good_datum
       (range (ext_finite (deadline_ms + 1))));
  assert_reject
    ~label:(tag "claim signed, no lower bound")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:claim ~datum:good_datum
       (range ext_neg_inf));
  assert_reject
    ~label:(tag "claim signed, lower bound below deadline")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:claim ~datum:good_datum
       (range (ext_finite (deadline_ms - 1))));
  assert_reject
    ~label:(tag "claim unsigned, lower bound at deadline")
    arts
    (ctx_of ~signatories:[ stranger ] ~redeemer:claim ~datum:good_datum
       (range (ext_finite deadline_ms)));
  (* The datum DIM decode is eager (r32 B1): a malformed datum
     rejects on every path, including this reading one. *)
  assert_reject
    ~label:(tag "refund signed, tag-1 datum")
    arts
    (ctx_of ~signatories:[ beneficiary ] ~redeemer:refund
       ~datum:(d_constr 1 [ d_b beneficiary; d_i deadline_ms ])
       (range (ext_finite 0)))

let test_default _ = check_level "lazy-start" None
let test_o1 _ = check_level "lazy-start" (Some Opt.O1)

let suite =
  "lazy_context_reads"
  >::: [ "default level" >:: test_default; "-O1 level" >:: test_o1 ]

let () = run_test_tt_main suite
